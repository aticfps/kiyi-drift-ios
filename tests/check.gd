extends SceneTree
# Headless checks for the generated world, the handling model and the game loop.
# Places are found with generator queries, never fixed coordinates.
const Handling=preload("res://drive/handling.gd")
const L=preload("res://world/land.gd")
const Chunk=preload("res://world/chunk.gd")
const Flyover=preload("res://world/flyover.gd")
const Identity=preload("res://world/identity.gd")
const Meadow=preload("res://world/meadow.gd")
const Roads=preload("res://world/roads.gd")
const Climate=preload("res://world/climate.gd")
var faults:=0
# Every error of a script or of the engine, on whatever thread, is a failure of the part.
class Ear extends Logger:
	var heard:=[]
	var lock:=Mutex.new()
	func _log_error(function:String,file:String,line:int,code:String,rationale:String,_editor:bool,type:int,traces:Array):
		if type==ERROR_TYPE_WARNING:return
		lock.lock()
		var at="%s:%d %s"%[file.get_file(),line,function]
		if not traces.is_empty() and traces[0].get_frame_count()>0:at="%s:%d %s"%[traces[0].get_frame_file(0).get_file(),traces[0].get_frame_line(0),traces[0].get_frame_function(0)]
		heard.append("%s (%s)"%[rationale if rationale!="" else code,at])
		lock.unlock()
var ear:=Ear.new()
var dt:=1./120.
func test(ok:bool,label:String):
	print("PASS " if ok else "FAIL ",label)
	if not ok:faults+=1

func touch(h,id:int,p:Vector2,pressed:bool):
	var e=InputEventScreenTouch.new()
	e.index=id
	e.position=p
	e.pressed=pressed
	h._input(e)

# Where the menu shows this choice.
func line_of(h,what:String)->Vector2:
	# Some lines of the menu stand on a page behind it.
	if h.mode=="home" and what in ["free","snow","creative","worlds"] and h.title.page!="modes":h.title.go("modes")
	for i in h.options().size():
		if h.options()[i][0]==what:return h.menu_rect(i).get_center()
	return Vector2.ZERO

func drag(h,id:int,p:Vector2):
	var e=InputEventScreenDrag.new()
	e.index=id
	e.position=p
	h._input(e)

func _initialize():
	OS.add_logger(ear)
	run.call_deferred()

# --- Places ---------------------------------------------------------------------------

func spot(test_fn:Callable,around:=Vector2.ZERO,step:=9.,rings:=160)->Vector2:
	return L.find(around,step,rings,test_fn)

func flat(q:Vector2)->bool:
	return L.slope(q).length()<.06 and L.alpine(q)<.01

func kind_spot(kind:int)->Vector2:
	if kind==L.MUD:
		return spot(func(q):return L.slope(q).length()<.08 and L.ground_weights(q)[kind]>.85 and L.dist(q)>.5 and L.alpine(q)<.01,Vector2.ZERO,20.,260)
	return spot(func(q):return flat(q) and L.ground_weights(q)[kind]>.97 and L.dist(q)>3.)

# Along the shore, so a run on the beach stays on sand.
func beach_dir(q:Vector2)->Vector2:
	return L.shore_normal(q).orthogonal()

# A long gravel road near the origin, as a polyline to follow.
func route()->PackedVector2Array:
	var best=PackedVector2Array()
	for i in range(-2,3):
		for j in range(-2,3):
			for e in L.edges_of(i,j):
				if e.kind==L.GRAVEL and e.pts.size()>best.size():best=e.pts
	return best

func follow(sim,pts:PackedVector2Array,speed:float)->Array:
	var i=0
	var near=INF
	for k in pts.size():
		var d=pts[k].distance_to(sim.p)
		if d<near:
			near=d
			i=k
	var goal=pts[mini(i+2,pts.size()-1)]
	var steer=clampf(Vector2.UP.rotated(sim.yaw).angle_to(goal-sim.p)*2.2,-1.,1.)
	return [1. if sim.v.length()<speed else 0.,steer,i>=pts.size()-3]

func start_on(sim,pts:PackedVector2Array,at:=2):
	sim.reset(pts[at],Vector2.UP.angle_to(pts[at+1]-pts[at]))
	sim.surfaces=[]
	sim.indexed=-1

# --- Run ------------------------------------------------------------------------------

# PART=world, places, game, sky, life, wild, undead, farm, craft, map, person, folk, events, garage, arsenal, living, creative or breakage runs one part, so that
# they can run at the same time; several with commas between them run one after the other,
# as all of them do on the build machine.
func run():
	var part=OS.get_environment("PART")
	# Only tests/undead.gd wants the dead to interfere.
	load("res://life/errand.gd").aside=false
	load("res://life/undead.gd").share=0.
	# Nor anybody to come by, but in tests/folk.gd.
	load("res://life/folk.gd").share=0.
	# Fires that start by themselves, helicopters and the great horde: tests/events.gd.
	load("res://life/blaze.gd").share=0.
	load("res://life/events.gd").share=0.
	load("res://life/surge.gd").share=0.
	# Nor does anybody live around the bare free drive; that is in tests/free.gd.
	load("res://life/creative.gd").rides=false
	# Animals that moved into houses: tests/living.gd.
	load("res://life/ties.gd").share=0.
	var parts=part.split(",",false)
	if part=="" or "world" in parts:world_part()
	if part=="" or "places" in parts:landmark_tests()
	if part=="" or "game" in parts:await game_part(true,false)
	if part=="" or "sky" in parts:await game_part(false,true)
	for name in ["life","wild","undead","farm","craft","map","person","folk","events","surge","lasso","garage","arsenal","living","creative","breakage","doors","over","worlds","shelf","flyover","streets","army","tools","stead","haven","skies","fog","bodies","homes","sight","free","tale","title","arrival","radio","papers","people","eden","ends","journey","soak","ranks","feats","once"]:
		if part!="" and not name in parts:continue
		# A script that does not load would leave the run hanging.
		var set=load("res://tests/%s.gd"%name)
		if set!=null and set.can_instantiate():await set.new(self).run(self)
		else:test(false,"tests/%s.gd loads"%name)
	test(ear.heard.is_empty(),"no script and nothing in the engine complained: %d %s"%[ear.heard.size(),ear.heard.slice(0,4)])
	print("FAILURES=",faults)
	quit(1 if faults>0 else 0)

# What a shader hands from corners to pixels. A phone has room for about fifteen, the engine
# takes six; with one too many a building stands there, is solid, and is not drawn. The walls
# got by with eleven of their own in Build 19 and vanished with sixteen in Build 20.
func shader_room():
	var most=[0,""]
	var lists=[]
	for dir in ["drive","life","world"]:
		for f in DirAccess.get_files_at("res://"+dir):
			if not f.ends_with(".gdshader"):continue
			var text=whole_shader("res://%s/%s"%[dir,f],{})
			var n=0
			for line in text.split("\n"):
				line=line.strip_edges()
				if line.begins_with("varying "):n+=1
				# An array of uniforms handed to a function is copied corner by corner.
				if line.ends_with("{") and "[" in line.get_slice("{",0) and "(" in line and not line.begins_with("for") and not line.begins_with("if") and not ";" in line and not "=" in line and line.get_slice("(",0).count(" ")==1 and not line.get_slice("(",0) in ["else if ","if "]:lists.append(f)
			if n>most[0]:most=[n,f]
	test(most[0]>4 and most[0]<=10 and lists.is_empty(),"no shader asks more of a phone than it has: %d in %s %s"%[most[0],most[1],lists])

# What was found to cost the most on Apple's graphics chip (tests/cost.gd) stays away.
func light_load(g):
	# Round and slanted shapes of the HUD come from one sheet, never each on its own.
	var bare=[]
	for d in ["drive","life"]:
		for f in DirAccess.get_files_at("res://"+d):
			if not f.ends_with(".gd") or f=="pen.gd":continue
			for line in FileAccess.get_file_as_string("res://%s/%s"%[d,f]).split("\n"):
				for w in ["draw_circle(","draw_arc(","draw_polyline(","draw_colored_polygon("]:
					if w in line:bare.append(f)
	test(bare.is_empty(),"every shape of the HUD goes through the pen %s"%[bare])
	var pen=g.hud.pen
	pen.fine=g.hud.get_viewport().get_final_transform()*g.hud.get_global_transform_with_canvas()
	pen.restart()
	var key=func(k):return [pen.CIRCLE,Vector2(30.+k,40.),6.,-1.]
	var box=Rect2(20,30,20,20)
	var early=[pen.find(key.call(0),box),pen.find(key.call(0),box)]
	var e=pen.find(key.call(0),box)
	test(not early[0] and not early[1] and e and e[0].encloses(box) and e[1].size.x<pen.LARGEST and is_same(pen.find(key.call(0),box),e),"what is drawn a third time in one place lies on the sheet")
	for k in 3:pen.find([pen.CIRCLE,Vector2(400,200),380.,-1.],Rect2(0,0,800,800))
	test(pen.known.values().has(false) and pen.known.size()==2,"nothing huge does")
	var apart=true
	for i in range(1,400):
		for k in 3:pen.find(key.call(i),Rect2(20+i%7,30,20+i%30,20+i%50))
	var all=pen.known.values().filter(func(q):return q)
	for i in all.size():
		if not Rect2(0,0,pen.SIDE,pen.SIDE).encloses(all[i][1]):apart=false
		for j in range(maxi(0,i-60),i):if all[i][1].intersects(all[j][1]):apart=false
	test(all.size()>150 and apart,"pieces on the sheet do not touch: %d"%all.size())
	var big=0
	while not pen.full and big<300:
		big+=1
		for k in 3:pen.find([pen.CIRCLE,Vector2(big,0.),150.,-1.],Rect2(0,0,300,300))
	var before=pen.restarts
	pen.begin()
	test(pen.restarts==before+1 and pen.known.is_empty() and not pen.full,"a full sheet is begun anew")
	# Come back from the background, what was on the sheet is not trusted.
	for k in 3:pen.find(key.call(0),box)
	before=pen.restarts
	g.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	pen.begin()
	test(pen.restarts==before+1 and pen.known.is_empty(),"back in the game its shapes are laid out anew")
	# Materials hear what is new, and all of it.
	var had=g.climate.time
	g.set_date(4.5)
	g.paint()
	var noon=g.scene.mat.get_shader_parameter("daylight")
	var behind=RenderingServer.get_default_clear_color()
	g.climate.depth[g.climate.depth.size()/2]+=3.
	g.set_date(4.02)
	g.paint()
	var right=true
	for m in g.lit():
		if m==g.car.panels.material:continue
		right=right and m.get_shader_parameter("daylight")==g.air_of[0] and m.get_shader_parameter("snow_depth")==g.climate.depth and m.get_shader_parameter("dark")==g.lights.dark
	test(right and g.scene.mat.get_shader_parameter("daylight")!=noon and g.lights.dark>.8,"hour and snow reach everything that is lit")
	test(behind.get_luminance()>.4 and RenderingServer.get_default_clear_color().get_luminance()<.06,"what lies behind everything is sand by day and dark at night: %s, %s"%[behind,RenderingServer.get_default_clear_color()])
	var on=0
	for i in 40:
		g.set_date(4.3+i*.01)
		g.weather.reset(g.climate)
		g.climate.forced=[0.,0.,0.,0.]
		g.climate.refresh()
		g.paint()
		if g.lights.dark>0. or g.scene.mat.get_shader_parameter("dark")>0.:on+=1
	test(on==0,"no lamp is worked out on a clear day: %d of 40"%on)
	g.climate.forced=[]
	# Puffs are written down once and end on their own.
	var d=g.dust
	d.clear()
	for i in d.MAX_PUFF+20:d.puff(Vector3(i,1.,2.),Vector3.UP,1.,.5,.4,.5)
	d.draw_puffs()
	test(d.clouds.size()==d.MAX_PUFF and d.used==d.MAX_PUFF and d.smoke.visible_instance_count==d.MAX_PUFF and d.smoke_buf[19*12]==d.MAX_PUFF+19. and d.smoke_buf[20*12]==20.,"the oldest puffs give way")
	d.elapsed+=1.1
	d.draw_puffs()
	test(d.clouds.is_empty() and d.smoke.visible_instance_count==0,"when all are gone nothing is drawn")
	d.clear()
	# So are lumps of snow, with the moment they land worked out beforehand.
	var right_time=true
	for i in 30:
		var at=Vector3(g.sim.p.x+i*.3,0.,g.sim.p.y)
		at.y=L.y(Vector2(at.x,at.z))+.1+i*.03
		var way=Vector3(2.,1.+i*.05,-1.)
		var t=d.fall_time(at,way)
		var land=at+way*t
		land.y-=4.905*t*t
		if t<d.AIRTIME and absf(land.y-L.y(Vector2(land.x,land.z)))>.06:right_time=false
	test(right_time,"lumps of snow end where the ground is")
	for i in d.MAX_ICE+5:d.chip(Vector3(i,9.,0.),Vector3.UP,.1)
	d.draw_puffs()
	test(d.flakes.size()==d.MAX_ICE and d.ice.visible_instance_count==d.MAX_ICE and d.ice_buf[4*12]==d.MAX_ICE+4. and d.ice_buf[5*12]==5.,"the oldest lumps give way")
	d.elapsed+=1.
	d.draw_puffs()
	test(d.flakes.is_empty() and d.ice.visible_instance_count==0,"no lump stays in the air")
	d.clear()
	g.set_date(had)

func whole_shader(path:String,had:Dictionary)->String:
	had[path]=true
	var out=[]
	for line in FileAccess.get_file_as_string(path).split("\n"):
		if line.begins_with("#include"):
			var q=line.get_slice("\"",1)
			if not had.has(q):out.append(whole_shader(q,had))
		else:out.append(line)
	return "\n".join(out)

func world_part():
	shader_room()
	var t0=Time.get_ticks_msec()
	generator_tests()
	bridge_tests()
	nature_tests()
	ground_tests()
	plan_tests()
	relic_tests()
	climate_tests()
	wildwood_tests()
	roof_tests()
	motorway_tests()
	railway_tests()
	aftermath_tests()
	rural_tests()
	fleet_tests()
	var town=load("res://tests/town.gd")
	if town!=null and town.can_instantiate():town.new(self).run()
	else:test(false,"tests/town.gd loads")
	handling_tests()
	print("Generator and handling checks ",Time.get_ticks_msec()-t0," ms")

# Woods of different age, clearings, windfall; marshes with reeds, wet ground and dead trees.
func wildwood_tests():
	var W=load("res://world/wildwood.gd")
	var Chunk=load("res://world/chunk.gd")
	var raise=func(want:Callable):
		var q=spot(want,Vector2.ZERO,47.,190)
		var c=Chunk.new()
		c.build(Vector2i((q/c.SIZE).floor()))
		return c
	var wood=func(q):
		var s=L.sample(q)
		return s[3]>.9 and s[4]<.05 and s[9]<.1 and absf(s[7])>60. and s[1]>80.
	var middle=func(q,want):return wood.call(q) and want.call(W.stand(q)) and [Vector2(24,0),Vector2(0,24),Vector2(-24,0),Vector2(0,-24)].all(func(o):return want.call(W.stand(q+o)))
	var old=raise.call(func(q):return middle.call(q,func(k):return k[0]>.8 and k[1]<.2 and k[2]<.2))
	var young=raise.call(func(q):return middle.call(q,func(k):return k[0]<.2 and k[1]<.2))
	var open=raise.call(func(q):return middle.call(q,func(k):return k[1]>.5))
	var blown=raise.call(func(q):return middle.call(q,func(k):return k[2]>.6 and k[1]<.2))
	var high=func(c):return c.trees.filter(func(t):return t[3]>10.5).size()
	test(old.trees.size()>8 and high.call(old)>=3 and high.call(young)==0 and young.trees.size()>8,"old woods have giants, young ones none")
	test(open.trees.size()<old.trees.size()*.8,"a clearing is open")
	var ways=blown.logs.filter(func(o):return o[2]>5.45).map(func(o):return o[1])
	var alike=true
	for w in ways:alike=alike and w.dot(ways[0])>.5
	test(ways.size()>=2 and alike,"a storm threw the trunks side by side")
	var barred=true
	for o in blown.logs:
		var m=o[0]+o[1]*o[2]*.5
		barred=barred and blown.solids.any(func(d):return Vector2(d.x,d.y).distance_to(m)<.6)
	test(barred,"a thrown trunk is in the way")
	var again=Chunk.new()
	again.build(blown.key)
	test(again.trees==blown.trees and again.solids==blown.solids and again.flat.verts==blown.flat.verts,"the same wood every time")
	var bog=raise.call(func(q):return L.sample(q)[4]>.95 and absf(L.sample(q)[10])<3. and absf(L.sample(q)[7])>60.)
	var marsh_trees=bog.trees.filter(func(t):return bog.near(t[0])[4]>.4)
	test(marsh_trees.size()>0 and marsh_trees.all(func(t):return t[5]==load("res://world/flora.gd").DEAD or t[7] in [3,4,9]),"wet woodland is alder, willow, birch and what drowned")
	var wet=spot(func(q):return L.bog(q)>.9,Vector2.ZERO,20.,260)
	test(L.bog(wet)>.9 and L.bog(old.origin+Vector2(32,32))<.01,"only the marsh is boggy")
	# Rare, but there.
	var n=0
	var many=0
	for i in 3000:
		var s=L.natural(Vector2.from_angle(i*2.4)*sqrt(i)*70.)
		if s[1]<0.:continue
		many+=1
		if s[3]>.4:n+=1
	test(n>many*.01 and n<many*.12,"marshes are rare: %.1f %%"%(n*100./many))

# Snow on the roofs: by pitch and sun, banks clear of the doors, ice that comes and goes.
# Motorways: where they run, how they lie, and that one can still drive on them.
# The large and rare places: world/sights.gd in the cities, world/landmark.gd outside them.
func landmark_tests():
	var K=load("res://world/landmark.gd")
	var P=L.Cityplan
	var City=load("res://world/city.gd")
	var sets={}
	var cities=[]
	var count={}
	var fairs=0
	var small=0
	for x in range(-12,12):
		for y in range(-12,12):
			var town=L.city_of(x*7,y*7)
			if town.is_empty():continue
			var g=P.grand(town)
			var uses=[]
			for q in g:
				uses.append_array(g[q])
				test(P.quarter(town,q.x,q.y).nx==2,"a large place has a block of its own") if P.quarter(town,q.x,q.y).nx!=2 else null
			if "stadium" in uses and not P.metro(town):small+=1
			if "fair" in uses:fairs+=1
			for u in ["stadium","fair","zoo","otogar"]:if u in uses:count[u]=count.get(u,0)+1
			cities.append(town)
	var metros=cities.filter(func(t):return P.metro(t))
	test(count.stadium>=metros.size()*.8 and small<(cities.size()-metros.size())*.35,"the largest cities have a stadium, few others do (%d of %d cities, %d large)"%[count.stadium,cities.size(),metros.size()])
	test(fairs>0 and fairs<cities.size()*.3 and count.zoo<cities.size()*.5,"fairs are rare (%d) and so are zoos (%d of %d)"%[fairs,count.zoo,cities.size()])
	test(metros.all(func(t):return Identity.of(t).population>=46000) and cities.all(func(t):return P.metro(t) or Identity.of(t).population<46000),"the largest cities are the ones with the most people")
	# What stands around the cities near the start.
	var all=[]
	for x in range(-2,3):
		for y in range(-2,3):
			var town=L.city_of(x*7,y*7)
			if town.is_empty():continue
			var here=K.of_city(Vector2i(x,y))
			all.append_array(here)
			var key=here.map(func(s):return s.kind)
			for q in P.grand(town):for u in P.grand(town)[q]:if u in ["stadium","fair","zoo"]:key.append(u)
			key.append(P.h(town,0,0,25)<.55)
			sets[str(key)]=true
			for s in here:
				if s.kind=="airport":test(P.metro(town),"an airfield belongs to a large city")
				if s.kind=="port":test(L.salty(s.p+Vector2(0,-s.half.y-20.).rotated(s.yaw)) and L.dist(s.p+Vector2(0,-s.half.y-20.).rotated(s.yaw))<-4.,"a harbour lies on the open sea")
	test(sets.size()>=6,"cities differ in what they have (%d kinds of city)"%sets.size())
	for x in range(-8,9):
		for y in range(-8,9):
			all.append_array(K.of_square(Vector2i(x,y)))
			all.append_array(K.of_town(Vector2i(x,y)))
	var kinds={}
	for s in all:kinds[s.kind]=kinds.get(s.kind,0)+1
	test(["airport","base","port","depot","pier","mill","tower","bunker","vault"].all(func(k):return kinds.has(k)),"every kind is found somewhere: %s"%str(kinds))
	var rough=0.
	var roads=0
	var overlap=0
	var wet=0
	for s in all:
		if s.kind in ["pier","tower"]:continue
		for i in 9:
			for j in 5:
				var p=s.p+Vector2(lerpf(-1.,1.,i/8.)*(s.half.x-5.),lerpf(-1.,1.,j/4.)*(s.half.y-5.)).rotated(s.yaw)
				if absf(L.road_at(p)[0])<5.:roads+=1
				if L.dist(p)<.5:wet+=1
				if s.kind in ["airport","base","port"]:rough=maxf(rough,absf(L.y(p)-s.h))
		for o in all:if not is_same(o,s) and o.kind in ["airport","base","port","depot"] and o.box.intersects(s.box) and o.p.distance_to(s.p)<(o.half.length()+s.half.length())*.7:overlap+=1
	test(rough<.35,"airfields, camps and quays are level (%.2f m)"%rough)
	test(roads==0 and wet==0 and overlap==0,"none of them lies on a road, in water or on another (%d, %d, %d)"%[roads,wet,overlap])
	var pier=all.filter(func(s):return s.kind=="pier")[0]
	var end=pier.p+Vector2(0,-pier.half.y+1.).rotated(pier.yaw)
	test(L.drive_dist(end)>0. and L.dist(end)<=1.5 and L.wet(end)<-3. and absf(L.y(end)-1.05)<.1,"one can walk to the end of a jetty and fish from it")
	var bunker=all.filter(func(s):return s.kind=="bunker")[0]
	var deep=L.y(bunker.p+Vector2(0,-6.).rotated(bunker.yaw))
	var door=L.y(bunker.p+Vector2(0,.6).rotated(bunker.yaw))
	var gate=L.y(bunker.p+Vector2(0,19.).rotated(bunker.yaw))
	test(gate-deep>1.6 and absf(door-deep)<.25,"a ramp leads down to a shelter under the ground (%.1f m)"%(gate-deep))
	var worst=0.
	for k in 36:worst=maxf(worst,absf(L.y(bunker.p+Vector2(0,17.5-k*.5).rotated(bunker.yaw))-L.y(bunker.p+Vector2(0,17.-k*.5).rotated(bunker.yaw)))*2.)
	test(worst<.62,"the ramp can be walked (%.2f)"%worst)
	# Build them: how heavy, how full, how solid.
	var heavy=0
	var slow=0.
	var loot={}
	var plans={}
	for kind in ["airport","base","port","depot","mill","bunker","vault","tower"]:
		var s=all.filter(func(o):return o.kind==kind)[0]
		var from=Vector2i(((s.p-Vector2.ONE*(s.half.length()+14.))/64.).floor())
		var to=Vector2i(((s.p+Vector2.ONE*(s.half.length()+14.))/64.).floor())
		if kind=="airport":
			from=Vector2i(((s.p-Vector2(120.,120.))/64.).floor())
			to=Vector2i(((s.p+Vector2(120.,120.))/64.).floor())
		for x in range(from.x,to.x+1):
			for y in range(from.y,to.y+1):
				var c=Chunk.new()
				var t=Time.get_ticks_usec()
				c.build(Vector2i(x,y))
				slow=maxf(slow,(Time.get_ticks_usec()-t)/1000.)
				heavy=maxi(heavy,c.shadow.verts.size()/3)
				for q in c.places:loot[q[0]]=loot.get(q[0],0)+1
				for q in c.props:if q.kind=="house":plans[q.plan]=true
				var again=Chunk.new()
				if x==from.x and y==from.y:
					again.build(Vector2i(x,y))
					test(again.shadow.verts==c.shadow.verts,"%s is the same every time"%kind)
	test(["plane","hangar","control","army_truck","army_tent","army_box","container","ship","water","mill_tower","copter"].all(func(k):return loot.has(k)),"there is something to search: %s"%str(loot.keys()))
	test(["airport","barracks","hq","depot","bunker","vault"].all(func(k):return plans.has(k)),"their buildings can be entered: %s"%str(plans.keys()))
	test(heavy<90000,"no piece of them is too heavy to draw (%d triangles at most)"%heavy)
	print("Landmarks: slowest chunk ",snappedf(slow,.1)," ms, heaviest ",heavy," triangles")
	# Inside a city.
	var seen={}
	heavy=0
	var wanted=["stand","pitch","goal","wheel","carousel","dipper","pen","cage","coach","bay","arcade","well"]
	for town in cities.slice(0,cities.size()):
		if absf(town.p.x)>27000. or absf(town.p.y)>27000.:continue
		for q in P.grand(town):
			for o in City.pieces(town,q.x,q.y):if o.k=="sight":seen[o.kind]=seen.get(o.kind,0)+1
			if wanted.all(func(k):return seen.has(k)):break
		for o in City.pieces(town,-1,-1):if o.k=="sight":seen[o.kind]=seen.get(o.kind,0)+1
	test(wanted.all(func(k):return seen.has(k)),"stadium, fair, zoo, coach station and caravanserai are laid out: %s"%str(seen.keys()))
	for town in metros:
		if absf(town.p.x)>27000. or absf(town.p.y)>27000.:continue
		var walls=0
		var dry=true
		for q in P.grand(town):
			if not P.grand(town)[q][0] in ["stadium","zoo","fair"]:continue
			var at=town.p+((Vector2(q)+Vector2(.25,.25))*P.PITCH).rotated(town.angle)
			dry=dry and L.dist(at)>4.
			var c=Chunk.new()
			c.build(Vector2i((at/64.).floor()))
			heavy=maxi(heavy,c.shadow.verts.size()/3)
			walls+=c.solids.size()
		test(dry and walls>12,"they stand on dry ground and are solid (%d)"%walls)
		break
	test(heavy<90000,"a piece of a stadium is light enough (%d triangles)"%heavy)
	for id in ["ARMY","RATIONS"]:
		var Loot=load("res://life/loot.gd")
		for k in Loot.get_script_constant_map()[id]:if not load("res://life/items.gd").DEF.has(k):test(false,"loot %s exists"%k)
	for k in load("res://life/loot.gd").PLACE:
		for id in load("res://life/loot.gd").PLACE[k][5]:if not load("res://life/items.gd").DEF.has(id):test(false,"%s in %s exists"%[id,k])

func railway_tests():
	var M=load("res://world/motorway.gd")
	var R=load("res://world/railway.gd")
	var T=load("res://world/trackside.gd")
	var all=[]
	var wanted=0
	var cities={}
	var served={}
	for x in range(-3,3):
		for y in range(-3,3):
			var c=M.city(Vector2i(x,y))
			if c.is_empty():continue
			var to=M.from(Vector2i(x,y))
			for k in to.size():
				if not R.has_line(Vector2i(x,y),k):continue
				wanted+=1
				cities[Vector2i(x,y)]=true
				cities[to[k]]=true
				var w=R.way(Vector3i(c.cell.x,c.cell.y,-1-k))
				if w.is_empty():continue
				all.append(w)
				served[Vector2i(x,y)]=true
				served[to[k]]=true
	test(all.size()>=wanted*.7 and all.size()>=6,"railways join the cities (%d of %d lines found a way)"%[all.size(),wanted])
	test(served.size()>=cities.size()*.75,"most cities have a station (%d of %d)"%[served.size(),cities.size()])
	var grade=0.
	var tight=INF
	var ends=[]
	var apart=INF
	for w in all:
		for i in range(1,w.pts.size()):
			grade=maxf(grade,absf(w.hs[i]-w.hs[i-1])/w.pts[i].distance_to(w.pts[i-1]))
			if i>1 and i<w.pts.size()-1:
				var turn=absf((w.pts[i]-w.pts[i-1]).angle_to(w.pts[i+1]-w.pts[i]))
				if turn>.001:tight=minf(tight,w.pts[i].distance_to(w.pts[i+1])/turn)
		for q in [w.pts[0],w.pts[-1]]:
			for o in ends:apart=minf(apart,o.distance_to(q))
			ends.append(q)
	test(grade<.075,"no line is steeper than an engine can take (%.3f)"%grade)
	test(tight>140.,"their bends are wider than those of a motorway (%d m at least)"%tight)
	test(apart>120.,"every line ends in a station of its own (%d m apart)"%apart)
	var w=all.filter(func(o):return o.length>9000. and not o.meets.is_empty())[0]
	R.ways.erase(w.id)
	R.heads.clear()
	test(R.way(w.id).pts==w.pts and R.way(w.id).hs==w.hs,"a railway found again is the same one")
	# Where it crosses a motorway both beds agree, and the ground is the bed of the line elsewhere.
	var gap=0.
	for m in w.meets:gap=maxf(gap,absf(L.y(T.spot(w,m[2])[0])-L.y(T.spot(M.way(m[0]),m[1])[0])))
	test(gap<.2,"rails and motorway cross on the level (%.2f m)"%gap)
	var step=0.
	var off=0
	var arc=0.
	while arc<w.length:
		var at=T.spot(w,arc)
		step=maxf(step,absf(L.y(at[0]+at[1])-L.y(at[0])))
		if L.road_at(at[0])[7]==0.:off+=1
		arc+=7.
	test(step<.13 and off==0,"the track runs on an even bed all the way (%.2f m)"%step)
	test(L.sample(T.spot(w,w.length*.5)[0])[8]<3.6,"which is no asphalt")
	# Roads climb to it on ramps.
	var crossings=T.exits(w,0.,w.length)
	var climb=0.
	for x in crossings:
		var a=T.spot(w,x[0])[0]
		for s in L.segments_near(a):
			if not L.plain(int(s[11])) or s[8]!=0.:continue
			var p=Vector2(s[0],s[1])
			var d=(Vector2(s[2],s[3])-p).normalized()
			var o=Geometry2D.get_closest_point_to_segment(a,p,Vector2(s[2],s[3]))
			if o.distance_to(a)>1.5:continue
			for u in range(-14,14):climb=maxf(climb,absf(L.y(o+d*(u+1))-L.y(o+d*u)))
	test(crossings.size()>=4 and climb<.55,"roads cross it without a cliff (%d crossings, %.2f m a metre)"%[crossings.size(),climb])
	# Trains: some stand on the rails, some left them; none on a crossing or in water.
	var stood=0
	var fallen=0
	var blocked=0
	var sunk=0
	var kinds={}
	for o in all.slice(0,8):
		for k in int(o.length/T.STRETCH)+1:
			var t=T.train_of(o,k)
			if t.is_empty():continue
			if t.off>0.:fallen+=1
			else:stood+=1
			if not T.all_gaps(o,t.at-8.,t.at+t.n*T.PITCH_+8.).is_empty():blocked+=1
			for i in t.n:
				var c=T.car_of(o,t,i)
				kinds[c[3]]=true
				if L.dist(c[0])<2.:sunk+=1
				if t.off==0. and L.road_at(c[0])[0]>.6:sunk+=1
	test(stood>=5 and fallen>=5,"trains stand on the line, others have left the rails (%d, %d)"%[stood,fallen])
	test(blocked==0 and sunk==0,"none blocks a crossing or lies in the water")
	test(kinds.size()>=6,"engines, coaches and wagons of many kinds (%d)"%kinds.size())
	# Built: the terminus, a train, a crossing and a halt.
	var stop=[]
	var line=null
	for o in all:
		for leg in int(o.length/2600.)+1:
			var h=T.halts(o,leg)
			if stop.is_empty() and not h.is_empty():
				stop=h
				line=o
	test(not stop.is_empty(),"villages by the line have a halt")
	var train={}
	for k in int(w.length/T.STRETCH)+1:if train.is_empty() or train.n<4:train=T.train_of(w,k)
	var spots=[T.spot(w,0.),T.spot(w,20.),T.spot(w,45.),T.spot(line,stop[0]),T.spot(w,crossings[1][0])]
	for i in train.n:spots.append([T.car_of(w,train,i)[0]])
	var seen={"house":0,"coach":0,"post":0,"seat":0,"rolling":0}
	var built={}
	var slowest=0
	for at in spots:
		for o in [Vector2.ZERO,T.right(Vector2.RIGHT)*14.,Vector2(-14,0),Vector2(0,-14)]:
			var key=Vector2i(((at[0]+o)/64.).floor())
			if built.has(key):continue
			var t=Time.get_ticks_msec()
			var c=Chunk.new().build(key)
			slowest=maxi(slowest,Time.get_ticks_msec()-t)
			built[key]=c
			for p in c.shadow.parts:if seen.has(p.stuff):seen[p.stuff]+=1
			for q in c.props:if q.kind=="house":seen.house+=1
			for q in c.places:if q[0] in ["engine","coach","wagon","tank_car"]:seen.rolling+=1
	test(seen.house>=2 and seen.seat>=2 and seen.post>=2,"a station has its hall and benches, a crossing its posts (%s)"%str(seen))
	test(seen.rolling>=train.n,"every car of a train can be searched (%d)"%seen.rolling)
	var middle:Vector2=T.car_of(w,train,1)[0]
	var hold_=built[Vector2i((middle/64.).floor())]
	test(hold_.solids.any(func(d):return Vector2(d.x,d.y).distance_to(middle)<3.),"and is solid")
	test(slowest<2500,"no piece of railway takes long to build (%d ms)"%slowest)
	for kind in ["engine","coach","wagon","tank_car","station_hall"]:
		test(load("res://life/loot.gd").PLACE.has(kind),"there is something to find in: "+kind)

func motorway_tests():
	var M=load("res://world/motorway.gd")
	var W=load("res://world/wayside.gd")
	var all=[]
	var joined=0
	var towns=0
	for x in range(-3,3):
		for y in range(-3,3):
			var c=M.city(Vector2i(x,y))
			if c.is_empty():continue
			towns+=1
			for k in M.from(Vector2i(x,y)).size():
				joined+=1
				var w=M.way(Vector3i(c.cell.x,c.cell.y,M.FIRST+k))
				if not w.is_empty():all.append(w)
	test(all.size()>=8 and all.size()==joined,"every pair of neighbouring cities has its motorway (%d for %d cities)"%[all.size(),towns])
	var grade=0.
	var tight=INF
	var close=INF
	var camps=INF
	for w in all:
		for i in range(1,w.pts.size()):
			grade=maxf(grade,absf(w.hs[i]-w.hs[i-1])/w.pts[i].distance_to(w.pts[i-1]))
			if i>1 and i<w.pts.size()-1:
				var turn=absf((w.pts[i]-w.pts[i-1]).angle_to(w.pts[i+1]-w.pts[i]))
				if turn>.001:tight=minf(tight,w.pts[i].distance_to(w.pts[i+1])/turn)
			if i%4:continue
			var c=(w.pts[i]/L.CELL).floor()
			for a in range(-1,2):
				for b in range(-1,2):
					var n=L.place(int(c.x)+a,int(c.y)+b)
					if not n.is_empty() and n.size>0 and n.size<4:close=minf(close,n.p.distance_to(w.pts[i])-n.radius)
			for camp in L.camps:camps=minf(camps,camp.distance_to(w.pts[i]))
	test(grade<.08,"no motorway is steeper than lorries can take (%.3f)"%grade)
	test(tight>80.,"their bends are wide (%d m at least)"%tight)
	test(close>40.,"they pass the villages by (%d m at least)"%close)
	test(camps>300.,"and stay away from where a survivor wakes (%d m)"%camps)
	var w=all.filter(func(o):return o.length>12000.)[0]
	M.ways.erase(w.id)
	test(M.way(w.id).pts==w.pts and M.way(w.id).hs==w.hs,"a motorway found again is the same one")
	# The ground under the lanes is the bed, also where other roads cross.
	var bed=0.
	var step=0.
	var crossings=W.exits(w,0.,w.length)
	for x in crossings.slice(0,6):
		var arc=x[0]-60.
		while arc<x[0]+60.:
			var at=W.spot(w,arc)
			for z in [-7.,-3.,3.,7.]:
				var q=at[0]+W.right(at[1])*z
				var from=Flyover.high(w,arc)+Flyover.STEP_UP
				step=maxf(step,absf(Flyover.y(q+at[1],from)-Flyover.y(q,from)))
				var road=Flyover.road(q,from)
				if road[7]<1. and Flyover.top(q,from)==-INF or int(road[1])!=L.PAVING:bed+=1.
			arc+=2.
	test(crossings.size()>=5 and step<.2,"other roads cross it without a step (%d crossings, %.2f m)"%[crossings.size(),step])
	test(bed==0.,"and its asphalt goes through")
	test(crossings.any(func(x):return x[2].size()>0 and x[2][0][1]>0.),"exits know which village they lead to")
	test(W.tolls(w).size()==2,"a toll plaza stands before both cities")
	var rests=[]
	for leg in int(w.length/W.LEG)+1:
		var r=W.service(w,leg)
		if not r.is_empty():rests.append(r)
	test(rests.size()>=1,"and a service area on the way (%d)"%rests.size())
	# From before the toll plaza past the first service area, chunk by chunk.
	var free=0
	var shut=[]
	var solids={}
	var seen={"rail":0,"house":0,"car":0,"post":0}
	var slowest=0
	var stretch=[[W.tolls(w)[0]-120.,W.tolls(w)[0]+160.],[rests[0][2]-140.,rests[0][2]+140.],[60.,420.]]
	for s in stretch:
		var arc=s[0]
		while arc<s[1]:
			var at=W.spot(w,arc)[0]
			for o in [Vector2.ZERO,Vector2(20,20),Vector2(-20,20),Vector2(20,-20),Vector2(-20,-20)]:
				var key=Vector2i(((at+o)/64.).floor())
				if solids.has(key):continue
				var t=Time.get_ticks_msec()
				var c=Chunk.new().build(key)
				slowest=maxi(slowest,Time.get_ticks_msec()-t)
				var light=[]
				for p in c.shadow.parts:
					if p.stuff=="light":light.append_array(p.solids)
					if p.stuff=="railing":seen.rail+=1
					if p.stuff=="post":seen.post+=1
				solids[key]=c.solids.filter(func(d):return not light.has(d))
				for q in c.props:
					if q.kind=="house":
						seen.house+=1
						solids[key].append_array(q.solids)
				for q in c.places:if q[0]=="car":seen.car+=1
			arc+=20.
		for dir in [1.,-1.]:
			# What a car can reach, half a metre to the side for every two along the road.
			var open=[]
			for k in 16:open.append(true)
			arc=s[0]+30.
			while arc<s[1]-30.:
				var at=W.spot(w,arc)
				var next=[]
				for k in 16:
					var q=at[0]+W.right(at[1])*dir*(1.4+k*.5)
					var ok=open[k] or (k>0 and open[k-1]) or (k<15 and open[k+1])
					if ok:
						for a in [-10.,0.,10.]:
							for d in solids.get(Vector2i(((q+Vector2(a,a))/64.).floor()),[]):
								if Vector2(d.x,d.y).distance_to(q)<d.z+1.:
									ok=false
									break
							if not ok:break
					next.append(ok)
				if not next.has(true):
					shut.append([roundi(arc),dir])
					next.fill(true)
				open=next
				free+=1
				arc+=2.
	test(shut.is_empty(),"one lane stays open in each direction (%d places looked at, shut at %s)"%[free,str(shut)])
	test(seen.rail>40 and seen.house>=3 and seen.car>8 and seen.post>0,"rails, buildings, vehicles and signs stand there %s"%str(seen))
	print("Slowest chunk of the motorway %d ms"%slowest)
	# Marshes: a road lies on a dam, a pool beside it does not.
	var damp=0
	var pools=0
	for x in range(-3000,3000,37):
		var p=Vector2(x,x*.7)
		var s=L.sample(p)
		if s[4]<.5 or s[1]<20.:continue
		if absf(s[7])<4.5 and s[10]<1.:damp+=1
		if absf(s[7])>9. and s[10]<0.:pools+=1
	test(damp==0 and L.dam(0.)>=2. and L.dam(20.)<0.,"no pool lies across a road")
	test(L.fast(4) and not L.fast(3) and not L.fast(10),"motorways are told from other roads by their number")

func roof_tests():
	var B=load("res://world/building.gd")
	var R=load("res://world/roofsnow.gd")
	var Batch=load("res://world/batch.gd")
	test(R.holds(0.)>R.holds(.3) and R.holds(.3)>R.holds(.62) and R.across(.05,.6)>R.across(.95,.6),"steep roofs hold less, and more of it by the eaves")
	var lies=func(sun):
		var b=Batch.new()
		var rng=RandomNumberGenerator.new()
		rng.seed=3
		R.slope(b,rng,Vector3(-4,5,4),Vector3(4,5,4),Vector3(4,7,0),Vector3(-4,7,0),sun,.5)
		var sum=0.
		for c in b.colors:sum+=c.r
		return [sum/b.colors.size(),b]
	test(lies.call(0.)[0]>lies.call(1.)[0]*1.15,"the shaded side keeps more snow than the sunny one")
	var flat_=true
	for v in lies.call(.5)[1].verts:flat_=flat_ and v.y<=7.001 and v.y>=4.9 and absf(v.x)<4.01
	test(flat_,"without snow all of it lies on the tiles")
	var rng=RandomNumberGenerator.new()
	rng.seed=4
	var good=true
	var most=0
	var kinds={}
	for i in 24:
		var s=B.hall(rng,["garage","barn"][i%2],12.,9.) if i<4 else (B.house(rng,B.STYLE.keys()[i%B.STYLE.size()],.5,10.,8.5) if i%3>0 else B.flats(rng,19.5,13.,3,.5,false,false))
		var o=B.raise(s,Vector2(-80,538),.4*i,200.)
		var n={}
		var b=o.batch
		var doors=load("res://world/plans.gd").outs(s).map(func(q):return Vector2(q.x,q.z).rotated(.4*i)+Vector2(-80,538))
		for k in b.uv2s.size():
			var u=b.uv2s[k].y
			n[u]=n.get(u,0)+1
			if u==R.SNOW and b.colors[k].b>.5 and b.colors[k].r>.1:
				for d in doors:good=good and Vector2(b.verts[k].x,b.verts[k].z).distance_to(d)>.9
		kinds[s.top]=true
		most=maxi(most,n.get(R.SNOW,0)+n.get(R.ICE,0)+n.get(R.DROP,0))
		good=good and n.get(R.SNOW,0)>30 and n.get(R.ICE,0)>0
	print("Snow and ice of a house: at most ",most/3," triangles; roofs ",kinds.keys())
	test(good and most/3<1300,"every roof can carry snow and ice, no bank lies before a door")
	# A year of it.
	var c=load("res://world/climate.gd").new()
	var i=4
	c.jump(4.5)
	test(c.hang[i]==0. and c.shed[i]==0.,"no ice in summer")
	var ice=0.
	var slid=0.
	var fresh=true
	c.jump(14.)
	var steps=0
	while c.time<27.:
		var before=c.shed[8]
		var d=c.depth[8]
		c.time+=1./24.
		c.refresh()
		c.settle(1.)
		ice=maxf(ice,c.hang[8])
		if d>4.:slid=maxf(slid,c.shed[8])
		if c.depth[8]>d+1.5 and before>.3 and c.shed[8]>=before:fresh=false
		steps+=1
	c.jump(30.)
	print("Longest ice of the winter ",snappedf(ice,.01),", most a snowy roof let go ",snappedf(slid,.01))
	test(ice>.3 and slid>.3 and fresh and c.hang[4]==0.,"ice grows in winter, a thaw loosens the roofs, new snow covers them again")

# Loads the game; then driving and the streets, or the weather and the lamps.
# Trees, stones, rivers and cliffs.
func nature_tests():
	var Flora=load("res://world/flora.gd")
	var Batch=load("res://world/batch.gd")
	var Chunk=load("res://world/chunk.gd")
	# Every kind of tree: as tall as asked, not too heavy, and no two alike.
	var good=true
	var shapes={}
	for sort in Flora.ROWAN+1:
		var b=Batch.new()
		var dice=RandomNumberGenerator.new()
		dice.seed=7
		var p=Vector2(-80,538)
		Flora.tree(b,dice,p,7.,Flora.PINE if sort in Flora.EVERGREEN else Flora.BROAD,sort)
		var top=0.
		var wide=0.
		for v in b.verts:
			top=maxf(top,v.y-L.y(p))
			wide=maxf(wide,Vector2(v.x,v.z).distance_to(p))
		good=good and top>4.8 and top<9. and b.verts.size()/3<900 and b.uv2s.size()==b.verts.size() and b.normals.size()==b.verts.size()
		shapes[Vector2i(roundi(wide*10.),b.verts.size())]=true
	test(good and shapes.size()==Flora.ROWAN+1,"eighteen kinds of trees, each with a shape of its own")
	var stones=true
	for sort in 4:
		for r in [.3,1.,2.6]:
			var b=Batch.new()
			var dice=RandomNumberGenerator.new()
			dice.seed=11+sort
			var p=Vector2(-80,538)
			Flora.rock(b,dice,L.xyz(p),r,.8,sort)
			var top=0.
			var low=9.
			for v in b.verts:
				top=maxf(top,v.y-L.y(p))
				low=minf(low,v.y-L.y(p))
			stones=stones and top>r*.4 and top<r*2.1 and low<0. and b.verts.size()/3<260
	test(stones,"four sorts of stone stand in the ground, none too heavy")
	# What grows where. Two chunks of the same place are the same.
	var kinds=func(p:Vector2):
		var made={}
		for d in [Vector2.ZERO,Vector2(64,0),Vector2(0,64),Vector2(-64,0)]:
			for t in Chunk.new().build(Vector2i(((p+d)/Chunk.SIZE).floor())).trees:made[t[7] if t[5]!=Flora.DEAD else -1]=made.get(t[7] if t[5]!=Flora.DEAD else -1,0)+1
		return made
	var mixed=kinds.call(Vector2(37,-425))
	var cold=kinds.call(Vector2(91,-802))
	var warm=kinds.call(Vector2(134,-482))
	test(mixed.size()>7 and warm.has(Flora.RED_PINE) and cold.get(Flora.USUAL,0)+cold.get(Flora.FIR,0)>cold.get(Flora.OAK,0)+cold.get(Flora.OLIVE,0),"a mixed wood has many kinds, the cold one mostly spruce and fir")
	var one=Chunk.new().build(Vector2i(0,-7))
	var two=Chunk.new().build(Vector2i(0,-7))
	test(one.shadow.verts==two.shadow.verts and one.flat.verts==two.flat.verts,"the same place grows the same twice")
	# What a survivor built long ago is not overgrown.
	var t=one.trees[0][0]
	Chunk.yard={Vector2i((t/4.).floor()):true}
	var kept=Chunk.new().build(Vector2i(0,-7))
	Chunk.yard={}
	test(kept.trees.all(func(o):return Vector2i((o[0]/4.).floor())!=Vector2i((t/4.).floor())),"nothing grows in a yard that was there before")
	# Rivers: level, fresh, unbroken from bank to bank, none at the old start or in a city.
	var found=[]
	for i in 40000:
		var q=Vector2.from_angle(i*2.39996)*(700.+20.*sqrt(i))
		if L.river(q)<-2.5 and L.still_distance(q)>60. and found.all(func(o):return o.distance_to(q)>500.):found.append(q)
		if found.size()>=12:break
	var level=true
	var runs=0
	for q in found:
		level=level and L.natural(q)[0]<.2 and not L.salty(q) and L.dist(q)<-2.
		# Follow the current for 300 m.
		var at=q
		for k in 150:
			var way=L.stream(at)
			if way==Vector2.ZERO:break
			at+=way.normalized()*2.
			var side=way.orthogonal().normalized()
			at+=side*(L.river(at-side*2.)-L.river(at+side*2.))*.25
		if at.distance_to(q)>150. or L.still_distance(at)<20.:runs+=1
	test(found.size()>=8 and level,"rivers of fresh water run level through the country")
	test(runs>=found.size()*.8,"and go on until they reach a lake, the sea or the mountains")
	var dry=true
	for i in 2000:
		dry=dry and L.river(Vector2.from_angle(i*2.4)*14.*sqrt(i))>0.
	var town=L.node(8,-8)
	for i in 1500:dry=dry and L.river(town.p+Vector2.from_angle(i*2.4)*town.radius*sqrt(i/1500.))>0.
	test(dry,"none where the game begins nor through a city")
	# Mountain sides break off in cliffs with shelves between them.
	var sheer=0
	var shelf=0
	var some=0
	for i in 30000:
		var q=Vector2.from_angle(i*2.39996)*(1100.+26.*sqrt(i))
		if L.mountains(q)<.8 or L.river(q)<40. or L.still_distance(q)<200.:continue
		var g=Vector2(L.natural(q+Vector2(1,0))[0]-L.natural(q-Vector2(1,0))[0],L.natural(q+Vector2(0,1))[0]-L.natural(q-Vector2(0,1))[0]).length()*.5
		some+=1
		if g>1.:sheer+=1
		elif g<.3:shelf+=1
		if some>1500:break
	print("Mountain sides: %d looked at, %d sheer, %d gentle"%[some,sheer,shelf])
	test(some>500 and sheer>some*.03 and sheer<some*.3 and shelf>some*.3,"mountains have cliffs, and shelves to walk on")

# Every crossing within a few kilometres, walked metre by metre.
func bridge_tests():
	var Bridge=preload("res://world/bridge.gd")
	var kinds={}
	var looked=0
	var least=99.
	var buried=0
	var grade=0.
	var unmarked=0
	var place=null
	for i in range(-4,5):
		for j in range(-4,5):
			for e in L.trunks_of(i,j):
				var spans=Bridge.of(e.id)
				for one in spans:kinds[one[2]]=kinds.get(one[2],0)+1
				var arc=0.
				for k in e.pts.size()-1:
					var a:Vector2=e.pts[k]
					var length=a.distance_to(e.pts[k+1])
					var dir=(e.pts[k+1]-a)/length
					for m in 4:
						var at=arc+length*m/4.
						var c=a+dir*length*m/4.
						var inside=spans.any(func(one):return at>one[0]+2. and at<one[1]-2.)
						if L.shore_distance(c)<0.:
							looked+=1
							if not inside:unmarked+=1
							# The road over a motorway may reach out over a river beside it.
							least=minf(least,maxf(L.y(c),Flyover.top(c,INF))-L.base_height(c))
							grade=maxf(grade,absf(e.hs[k+1]-e.hs[k])/length)
							var local=c.posmod(Chunk.SIZE)
							if place==null and L.shore_distance(c)<-25. and minf(local.x,local.y)>18. and maxf(local.x,local.y)<46.:place=[c,dir]
						if not inside:continue
						for w in [-4.,0.,4.]:
							# Beside the middle of a climbing bend the deck itself is a little higher.
							var beside=c+dir.orthogonal()*w
							if L.sample(beside)[0]>maxf(L.y(c),L.road_at(beside)[2])+.12:buried+=1
					arc+=length
	print("Bridges looked at: %d points, lowest %.2f m over the water, steepest %.2f, by kind %s"%[looked,least,grade,kinds])
	test(looked>200 and unmarked==0 and kinds.size()==4,"every road over water is carried by a bridge, and there are four ways of building one")
	test(least>2.2,"every deck lies clear of the water")
	test(buried==0,"no ground or water comes through a deck")
	test(grade<.23,"and all can be driven over")
	# The piece that stands there: rails on both sides, piers in the water, nothing on the lanes.
	var key=Vector2i((place[0]/Chunk.SIZE).floor())
	var built=Chunk.new().build(key)
	var side=place[1].orthogonal()
	var rails=[0,0]
	var lanes=0
	for o in built.solids:
		var road=L.road_at(Vector2(o.x,o.y))
		if absf(road[0])<4.:lanes+=1
		elif absf(road[0])<4.8:rails[0 if road[0]<0. else 1]+=1
	var low=INF
	for v in built.shadow.verts:low=minf(low,v.y)
	test(rails[0]>10 and rails[1]>10 and built.tops.size()>20,"rails stand along both sides")
	test(low<-.5,"its piers go down into the water")
	test(L.on_bridge(place[0]) and L.drive_dist(place[0])>=2. and Bridge.way_at(place[0])>=0 and Bridge.way_at(place[0]+side*9.)==-1,"the deck is dry, the water beside it is not")

func game_part(streets:bool,sky:bool):
	var t0=Time.get_ticks_msec()
	root.size=Vector2i(896,414)
	var g=load("res://coast.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.set_process(false)
	await process_frame
	var h=g.hud
	if streets:impact_tests(g)
	test(h.mode=="home" and g.paused and h.size.x>h.size.y,"landscape menu")
	test(h.options().map(func(o):return o[0])==["new","before","modes","feats","tune"],"menu: a new game, the days before, the free modes, achievements and settings")
	touch(h,9,line_of(h,"free"),true)
	test(not g.paused and h.mode=="drive","free drive")
	test(L.ground_kind(g.sim.p)==L.GRAVEL and g.scene.chunks.size()>=9,"start on a gravel road with the ground around it")
	if streets:
		streaming_tests(g)
		budget_tests(g)
		meter_tests()
		controls_tests(g,h)
		looks_tests(g,h)
		walk_tests(g,h)
		doorway_tests(g)
		street_tests(g)
		breakable_tests(g)
		dust_tests(g)
	if sky:
		await snow_tests(g,h)
		weather_tests(g)
		atmosphere_tests(g)
		storm_tests(g,h)
		view_tests(g,h)
		lamp_tests(g,h)
	print("Game checks ",Time.get_ticks_msec()-t0," ms")
	g.hud=null
	g.queue_free()
	await process_frame

# --- Generator ------------------------------------------------------------------------

func generator_tests():
	var counts={}
	var water=0
	var n=0
	for i in 40:
		for j in 40:
			var q=Vector2(i-20,j-20)*310.+Vector2(17,-23)
			n+=1
			if L.shore_distance(q)<0.:
				water+=1
				continue
			var b=L.biome(q)
			counts[b]=counts.get(b,0)+1
	print("Biomes ",counts," water ",water,"/",n)
	var all=true
	for b in L.BIOME_NAMES:all=all and counts.get(b,0)>=8
	test(all,"every biome appears within 6 km")
	test(water>n*.08 and water<n*.33,"sea and lakes cover a fair share, not most")
	# Settlements and the road network.
	var sizes=[0,0,0,0,0]
	for i in range(-5,6):
		for j in range(-5,6):
			var nd=L.node(i,j)
			if not nd.is_empty():sizes[nd.size]+=1
	test(sizes[1]>5 and sizes[2]>5 and sizes[3]>3,"hamlets, villages and towns")
	var links={}
	var steep=0.
	for i in range(-6,7):
		for j in range(-6,7):
			for e in L.edges_of(i,j):
				var id:Vector3i=e.id
				if id.z>=10:continue
				var to=Vector2i(i,j)+[Vector2i.ZERO,Vector2i(1,0),Vector2i(0,1),Vector2i(1,1)][id.z]
				links.get_or_add(Vector2i(i,j),[]).append(to)
				links.get_or_add(to,[]).append(Vector2i(i,j))
				var pts:PackedVector2Array=e.pts
				var hs:PackedFloat32Array=e.hs
				for k in range(1,pts.size()):steep=maxf(steep,absf(hs[k]-hs[k-1])/pts[k].distance_to(pts[k-1]))
	var home=L.nearest_node(Vector2.ZERO).get("cell",Vector2i.ZERO)
	var seen={home:true}
	var queue=[home]
	while not queue.is_empty():
		var c=queue.pop_back()
		for to in links.get(c,[]):
			if not seen.has(to):
				seen[to]=true
				queue.append(to)
	print("Road network: ",seen.size()," of ",links.size()," linked cells reachable, steepest ",snappedf(steep,.01))
	test(seen.size()>60,"roads join settlements into one network")
	test(steep<.3,"road grades stay drivable")
	test(L.edges_of(1,1)==L.edges_of(1,1),"road layout is cached and stable")
	neighbourhood_tests()
	tidy_tests()
	# Determinism: the same chunk twice gives the same world.
	var a=Chunk.new().build(Vector2i(3,-2))
	var b=Chunk.new().build(Vector2i(3,-2))
	test(a.ground.verts==b.ground.verts and a.solids==b.solids and a.props.size()==b.props.size() and a.shadow.verts==b.shadow.verts,"chunks are deterministic")
	# Far away the world still exists.
	var far=Vector2(23000,-17500)
	var c=Chunk.new().build(Vector2i(floori(far.x/64.),floori(far.y/64.)))
	test(c.ground.verts.size()==33*33 and L.region(far)!="","the world goes on 25 km out")
	# Names follow the place.
	var town=Vector2.INF
	for i in range(-4,5):
		for j in range(-4,5):
			var nd=L.node(i,j)
			if not nd.is_empty() and nd.size==3 and town==Vector2.INF:town=nd.p
	var nd=L.nearest_node(town)
	test(L.region(town)==L.upper(nd.name) and L.region(town+Vector2(nd.radius+150.,0))!=L.region(town),"towns and their countryside are named")
	# Winter snow lies deeper on the heights than in the valleys.
	var high=spot(func(q):return L.alpine(q)>.9,Vector2.ZERO,40.,120)
	var valley=spot(func(q):return absf(L.cold(q)-215.)<12. and L.dist(q)>5.,Vector2.ZERO,40.,120)
	var c2=Climate.new()
	c2.jump(20.42)
	print("Snow on winter day 5: heights ",snappedf(L.snow_depth(high,c2.depth),.1)," cm, valley ",snappedf(L.snow_depth(valley,c2.depth),.1)," cm")
	test(L.snow_depth(high,c2.depth)>L.snow_depth(valley,c2.depth)+3. and L.covered(L.snow_depth(valley,c2.depth))>.5,"winter snow lies everywhere, deepest on the heights")

# --- Climate --------------------------------------------------------------------------

func climate_tests():
	var c=Climate.new()
	var summer=0.
	var everywhere=true
	var dark=[0,0,0,0]
	var warmest=-99.
	var coldest=99.
	var lying=[]
	for year in 3:
		var most=PackedFloat32Array()
		most.resize(c.BANDS)
		c.jump(year*c.YEAR)
		for k in int(c.YEAR*24.):
			c.time=year*c.YEAR+k/24.
			c.refresh()
			c.settle(1.)
			var s=c.season()
			if c.sun<0.:dark[s]+=1
			if s==0:
				warmest=maxf(warmest,c.air)
				for i in c.BANDS:
					if c.FIRST+i*c.STEP<520.:summer=maxf(summer,c.depth[i])
			if s==2:
				coldest=minf(coldest,c.air)
				for i in c.BANDS:most[i]=maxf(most[i],c.depth[i])
		lying.append(Array(most).map(func(d):return roundi(d)))
		for d in most:everywhere=everywhere and d>1.
	print("Three years: summer snow ",summer," cm, deepest winter snow by cold ",lying,", ",snappedf(coldest,.1)," to ",snappedf(warmest,.1)," degrees, dark hours a day ",dark.map(func(n):return snappedf(n/24.,.1)))
	test(summer==0.,"in summer snow lies on the highest peaks at most")
	test(everywhere,"every region gets snow in every winter")
	test(warmest>26. and warmest<41. and coldest< -3. and coldest> -21.,"summers are warm and winters freeze, a heat wave or a hard frost on top of it")
	test(dark[2]>dark[0]*1.4 and absf(dark[1]/24.-12.)<1.5,"winter nights are long and summer nights short")
	# Severe storms: a sign first, then the storm, a few each year.
	var storms=0
	var signs=true
	for half in 24:
		var s=c.wild_start(half)
		if s[0]<0.:continue
		storms+=1
		var before=c.sky_at(s[0]-.012)
		var during=c.sky_at(s[0]+.06)
		if before[3]<.9 or before[2]>0. or c.sky_at(s[0]-.09)[3]>0. or during[2]<1. or during[3]>0.:signs=false
		if absf(c.next_wild(s[0]-.5)-s[0])>.0001:signs=false
	print("Severe storms in three years ",storms)
	test(storms>=9 and storms<=24 and signs,"every severe storm announces itself first")
	var fronts=0
	for day in int(c.YEAR*3.):fronts+=c.fronts(day).size()
	test(fronts>50 and fronts<140,"fronts come and go through the year")
	# The same moment is the same world, however it was reached.
	var other=Climate.new()
	other.jump(9.7)
	c.jump(20.42)
	other.jump(20.42)
	test(c.depth==other.depth and c.air==other.air and c.storm==other.storm,"a date always brings the same weather and snow")
	var from=c.time
	for i in 3000:c.advance(.1)
	other.jump(c.time)
	var gap=0.
	for i in c.BANDS:gap=maxf(gap,absf(c.depth[i]-other.depth[i]))
	print("Played five minutes from winter day 5: ",snappedf((c.time-from)*24.,.01)," h, snow differs from the jump by ",snappedf(gap,.01)," cm")
	test(absf(c.time-from-300./3600.)<.0001 and gap<1.,"playing to a moment and skipping to it agree")
	test(c.air_at(300.)<c.air_at(150.)-4. and c.snow_share(-3.)==1. and c.snow_share(6.)==0.,"the heights are colder, and cold decides between rain and snow")
	c.time=16.
	test(c.date()=="Kış 1. gün" and c.clock()=="00:00" and Climate.season_of(33.)==0,"the calendar turns with the days")

# --- Night and lamps ------------------------------------------------------------------

# Drives the car into one obstacle and returns the handling model after the crash.
# side: where the obstacle meets the car, -1 left .. 1 right; gas -1 backs into it.
func crash_into(side:float,speed:float,gas:=1.):
	var sim=Handling.new()
	var start=kind_spot(L.GRASS)
	sim.reset(start,0.)
	var ahead=Vector2.UP*signf(gas)
	sim.v=ahead*speed
	sim.surfaces=[Vector3(start.x+side*.75,start.y+ahead.y*3.6,.35)]
	sim.indexed=-1
	for i in 90:
		sim.step(1./120.,0.,0.,false)
		if sim.energy>0.:break
	return sim

func lamp_tests(g,h):
	var Lights=preload("res://drive/lights.gd")
	var left=crash_into(-1.,9.)
	test(left.lamps[0]<=.25 and left.lamps[1]>.75 and left.smashed.size()==1,"a hit on the left corner breaks the left headlight only")
	var right=crash_into(1.,9.)
	test(right.lamps[1]<=.25 and right.lamps[0]>.75,"a hit on the right corner breaks the right headlight only")
	var hard=crash_into(0.,19.)
	test(hard.lamps[0]<=.25 and hard.lamps[1]<=.25 and hard.tails==[1.,1.],"a hard frontal crash breaks both headlights, not the tail lights")
	var tap=crash_into(0.,4.)
	print("Lamps left ",left.lamps," hard ",hard.lamps," tap ",tap.lamps," ",tap.lamp_bend)
	test(tap.lamps[0]>.25 and tap.lamps[1]>.25,"a light tap leaves both headlights working")
	var back=crash_into(-1.,8.,-1.)
	test(back.tails[0]<=.25 and back.lamps==[1.,1.],"backing into something breaks a tail light")
	hard.reset(hard.p,0.)
	test(hard.lamps==[1.,1.] and hard.lamp_bend==[0.,0.],"mending the car mends its lamps")
	var dips=0
	for i in 600:
		if Lights.output(.4,i/60.,0.)<.1:dips+=1
	test(Lights.output(.2,3.,0.)==0. and Lights.output(1.,3.,0.)==1. and dips>5 and dips<300,"a cracked headlight flickers, a broken one is dark")
	# The view: pitch dark at midnight, one lamp gone, the switch, the torch.
	var kept=[g.climate.time,g.sim.lamps.duplicate(),g.lights.state,g.sim.yaw,h.mode]
	h.mode="drive"
	h.size=Vector2(896,414)
	# No shadow is much longer than what throws it, however low the sun.
	var longest=0.
	for i in 48:
		g.set_date(.5+i/48.)
		g.turn_sun()
		longest=maxf(longest,Vector2(g.sun_from.x,g.sun_from.z).length()/g.sun_from.y)
	print("Longest shadow: %.2f times the height"%longest)
	test(longest<1.4 and longest>1.,"shadows stay short in the morning and the evening")
	# Nothing is drawn for shadows that nobody sees.
	var thrown=[]
	for o in [[4.5,0.],[4.98,0.],[4.5,1.]]:
		g.climate.forced=[0.,o[1],0.,0.]
		g.set_date(o[0])
		g.climate.refresh()
		g.weather.reset(g.climate)
		g.paint()
		thrown.append(g.light.shadow_caster_mask!=0)
	g.climate.forced=[]
	test(thrown==[true,false,false],"the sun throws shadows by day, not at night nor through closed clouds: %s"%[thrown])
	g.set_date(4.)
	g.weather.reset(g.climate)
	g.sim.lamps=[0.,1.]
	g.lights.state=1
	g.paint()
	var day=g.scene.coast.get_shader_parameter("daylight")
	test(day.x<.05 and day.y<.05 and g.lights.dark>.9,"the middle of the night is pitch dark")
	test(g.lights.at[0].w==0. and g.lights.at[1].w>.5 and g.lights.lens.x==-1. and g.lights.lens.y>.5,"only the working headlight shines")
	var ahead=Vector2.UP.rotated(g.sim.yaw)
	g.lights.stops.fill(99.)
	var post=g.sim.p+ahead*12.+ahead.orthogonal()*-.62
	g.lights.block(1,Vector3(post.x,post.y,.5))
	var shaded=0
	for k in range(96,192):
		if g.lights.stops[k*4]<12.:shaded+=1
	test(shaded>2 and shaded<30,"an obstacle shades only its own part of a beam")
	# A knee-high stone before a house: the light goes over the one and not the other.
	g.lights.stops.fill(99.)
	var stone=g.sim.p+ahead*8.
	var house=g.sim.p+ahead*16.
	g.lights.block(1,Vector3(house.x,house.y,2.))
	g.lights.block(1,Vector3(stone.x,stone.y,.5),g.L.y(stone)+.5)
	var both=0
	for k in range(96,192):
		var n=k*4
		if g.lights.stops[n]<7. and g.lights.stops[n+1]<0. and g.lights.stops[n+2]>12. and g.lights.stops[n+3]==99.:both+=1
	test(both>2,"light passes over a low stone and stops at the house behind it")
	# Who stands in a beam is drawn as the lamp sees him.
	var casts=g.lights.casts
	casts.begin()
	var spot=g.sim.p+ahead*9.
	casts.person(g.walker.figure,Transform3D(Basis(),g.L.xyz(spot)))
	casts.flush(g.lights)
	test(casts.drawn==1 and casts.box[1].z==1. and casts.box[0].z==0. and casts.box[1].x<casts.box[1].y,"who stands before a headlight throws an outline")
	test(casts.render_target_update_mode!=SubViewport.UPDATE_DISABLED,"and the sheet of outlines is drawn")
	casts.begin()
	casts.person(g.walker.figure,Transform3D(Basis(),g.L.xyz(g.sim.p-ahead*9.)))
	casts.flush(g.lights)
	test(casts.drawn==0 and casts.box[1].z==0. and casts.render_target_update_mode==SubViewport.UPDATE_DISABLED,"who stands behind the car does not, and nothing is drawn for it")
	casts.begin()
	var same=true
	for turn in 8:
		g.sim.yaw=turn*TAU/8.
		g.sim.lamps=[1.,1.]
		g.lights.gathered=Vector2(1e9,1e9)
		g.lights.tick(0.,g)
		var quick=g.lights.stops.duplicate()
		g.lights.stops.fill(99.)
		for i in 2:
			for disc in g.scene.solids_near(g.sim.p,54.):g.lights.block(i,disc,g.lights.top_of(disc,[g.scene.tops]))
		if quick!=g.lights.stops:same=false
	test(same,"skipping squares outside the beams changes no shadow")
	g.sim.lamps=[0.,1.]
	touch(h,3,h.positions().gas,true)
	h.looks.until.tray=1e9
	touch(h,4,h.lights_rect().get_center(),true)
	touch(h,4,h.lights_rect().get_center(),false)
	test(g.lights.state==2 and h.throttle==1.,"the light switch changes the beam without lifting the throttle")
	touch(h,3,h.positions().gas,false)
	g.lights.cycle()
	g.paint()
	test(g.lights.state==0 and g.lights.at[1].w==0.,"headlights can be switched off")
	g.set_date(4.5)
	g.paint()
	test(g.lights.dark<.05,"no lamp work by day")
	casts.person(g.walker.figure,Transform3D(Basis(),g.L.xyz(spot)))
	test(casts.bodies.is_empty(),"and no outlines either")
	g.set_date(kept[0])
	g.sim.lamps=kept[1]
	g.lights.state=kept[2]
	g.sim.yaw=kept[3]
	h.mode=kept[4]
	g.paint()

# --- Handling -------------------------------------------------------------------------

# Small faults of the generated towns, once found by eye and now kept out by measure.
func tidy_tests():
	# Dead ends and alleys keep clear of the roads that come in from the next town.
	var tips=0
	var clash=0
	for i in range(-6,7):
		for j in range(-6,7):
			var passing=L.incoming(i,j)
			for e in L.edges_of(i,j):
				if e.id.z<10 or not (e.has("spur") or e.get("narrow",1.)>1.):continue
				tips+=1
				var tip:Vector2=e.pts[-1]
				for o in passing:
					for k in o.pts.size()-1:
						if tip.distance_to(Geometry2D.get_closest_point_to_segment(tip,o.pts[k],o.pts[k+1]))<13. and e.get("narrow",1.)==1.:
							clash+=1
	print("Dead ends and alleys ",tips," clashing ",clash)
	test(tips>50 and clash==0,"dead ends stay clear of roads from neighbouring towns")
	# Ordinary streets do not end beside a road between towns, almost parallel to it.
	var loose=0
	var brushing=0
	for i in range(-4,5):
		for j in range(-4,5):
			var roads=L.incoming(i,j)+L.trunks_of(i,j)
			var streets=L.edges_of(i,j).filter(func(e):return e.id.z>=10 and not e.has("spur") and e.get("narrow",1.)==1.)
			for e in streets:
				for tip in [[e.pts[0],e.pts[-1]],[e.pts[-1],e.pts[0]]]:
					if L.joins(streets,e,tip[0]):continue
					loose+=1
					if L.brushes(roads,tip[0],tip[0].direction_to(tip[1])):brushing+=1
	print("Loose street ends ",loose," brushing a road ",brushing)
	test(loose>100 and brushing<=loose*.05,"streets are cut back where they would brush a road between towns")
	# Signs and stops: no trunk in front, seen from the camera in the south.
	var signs=0
	var hidden=0
	for cell in [Vector2i(0,0),Vector2i(-1,0),Vector2i(1,0),Vector2i(0,1),Vector2i(-2,1)]:
		var seen={}
		for e in L.edges_of(cell.x,cell.y):
			if e.id.z>=10:continue
			for p in e.pts:
				for s in L.segments_near(p):
					if s[8]!=0.:continue
					for site in Roads.sites(s):seen[Vector2i(site[1].round())]=site[1]
		for key in seen:
			if signs>=24:break
			signs+=1
			var q:Vector2=seen[key]
			var home=Vector2i((q/64.).floor())
			for dx in [-1,0,1]:
				for dy in [-1,0,1]:
					var k=home+Vector2i(dx,dy)
					if not Rect2(Vector2(k)*64.,Vector2.ONE*64.).grow(8.).has_point(q):continue
					var chunk=Chunk.new()
					chunk.build(k)
					for disc in chunk.solids:
						var d=Vector2(disc.x,disc.y)-q
						if absf(disc.z-.23)<.001 and absf(d.x)<2.8 and d.y>.5 and d.y<8.:hidden+=1
	print("Signs ",signs," hidden ",hidden)
	test(signs>=12 and hidden==0,"no tree stands in front of a sign or a bus stop")
	# A bend of a ring road is not a junction.
	var bend=[[0.,0.,20.,0.],[20.,0.,34.,14.]]
	test(Roads.arms(bend,Vector2(20,0))==2 and Roads.arms(bend+[[20.,0.,20.,-20.]],Vector2(20,0))==3,"bends in a street get no zebra crossings")
	# Leftover paving of the big town is planted, clear of roads and front doors.
	var town=L.node(-1,0)
	var pieces=0
	var clear=true
	var solid=true
	var middle=Vector2i((town.p/64.).floor())
	for dx in range(-1,2):
		for dy in range(-1,2):
			var chunk=Chunk.new()
			chunk.build(middle+Vector2i(dx,dy))
			for piece in chunk.courts:
				pieces+=1
				var at:Vector2=piece[0]
				if absf(L.road_at(at)[0])<6.2+1.2:clear=false
				var touched=false
				for disc in chunk.solids:
					if at.distance_to(Vector2(disc.x,disc.y))<disc.z+.9:touched=true
				if not touched:solid=false
				for p in chunk.houses:
					var o=(at-p).rotated(-chunk.houses[p])
					if o.y>0. and o.y<9. and absf(o.x)<2.:clear=false
	print("Planted pieces ",pieces)
	test(pieces>=12 and solid,"wide leftover paving is planted with solid beds, trees and benches")
	test(clear,"planted pieces leave the road and the front doors open")

func neighbourhood_tests():
	var plans={}
	var styles={}
	var layouts={}
	var positions=[]
	var outlines=[]
	var separated=true
	var clear_road=true
	var repeated=false
	var radius=0.
	var neglected=0
	var preserved=0
	var stable_wear=false
	var surfaces={}
	var cells=[Vector2i(1,0),Vector2i(-1,0),Vector2i(2,0),Vector2i(3,-1),Vector2i(0,0),Vector2i(3,1)]
	for i in 169:
		var n=L.node(i%13-6,i/13-6)
		if not n.is_empty() and n.size>0 and n.style=="timber":
			cells.append(n.cell)
			break
	for cell in cells:
		var town=L.node(cell.x,cell.y)
		var center=Vector2i((town.p/Chunk.SIZE).floor())
		for dx in range(-1,2):
			for dz in range(-1,2):
				var chunk=Chunk.new()
				chunk.origin=Vector2(center+Vector2i(dx,dz))*Chunk.SIZE
				chunk.sample_grid()
				chunk.neighbourhood()
				if chunk.props.is_empty():continue
				styles[town.style]=true
				if town.size>1:layouts[town.layout]=true
				if not repeated:
					var first=chunk.props[0]
					chunk.props.clear()
					chunk.neighbourhood()
					repeated=first.batch.verts==chunk.props[0].batch.verts
					stable_wear=first.batch.wear==chunk.props[0].batch.wear and first.batch.colors==chunk.props[0].batch.colors
				for spec in chunk.props:
					if spec.batch.wear>.68:neglected+=1
					if spec.batch.wear<.42:preserved+=1
					plans[spec.plan]=plans.get(spec.plan,0)+1
					for k in spec.batch.verts.size():
						var v=spec.batch.verts[k]
						var delta=Vector2(v.x,v.z)-spec.p
						radius=maxf(radius,delta.length())
						surfaces[int(spec.batch.uv2s[k].y)]=true
					positions.append(spec.p)
					if spec.has("build"):
						# The walls themselves: no two buildings share ground, none stands on a road.
						var b=spec.build
						var walls=PackedVector2Array()
						for c in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:walls.append(b.p+Vector2(c.x*(b.w*.5-.05),c.y*(b.d*.5-.05)).rotated(b.yaw))
						for old in outlines:
							if old[0].distance_to(walls[0])<60. and not Geometry2D.intersect_polygons(old,walls).is_empty():separated=false
						outlines.append(walls)
						for c in walls:
							if absf(L.road_at(c)[0])<5.:clear_road=false
					for disc in spec.solids:
						if absf(L.road_at(Vector2(disc.x,disc.y))[0])<4.6+disc.z:clear_road=false
	print("Districts ",layouts," ",styles," ",plans)
	test(styles.size()==4 and layouts.size()>=2,"regional architecture and different street layouts")
	test(plans.size()>=9,"varied building types across settlements")
	test(separated and clear_road,"neighbouring buildings are separate and roads are clear")
	print("Widest building ",radius,", with rooms ",outlines.size()," of ",positions.size())
	test(plans.has_all(["flats","villa","school","market"]) and not plans.has("mosque"),"flats, houses, a school and a market are generated")
	test(outlines.size()>=positions.size()*.9 and radius<13.,"nearly every building can be entered")
	test(surfaces.has(1) and surfaces.has(2) and surfaces.has(3) and surfaces.has(4),"stone, tiled roofs, glazing and shutters have material data")
	print("Weathered ",neglected," sheltered ",preserved," total ",positions.size())
	test(neglected>0 and preserved>0,"both heavily weathered and sheltered buildings occur")
	test(stable_wear and surfaces.has(7) and surfaces.has(8),"cracks, ivy and weathering persist on return")
	test(repeated,"revisiting a lot reproduces its geometry")

func handling_tests():
	var sim=Handling.new()
	var open=kind_spot(L.GRASS)
	var sand=kind_spot(L.SAND)
	var dirt=kind_spot(L.DIRT)
	var gravel=kind_spot(L.GRAVEL)
	var paved=kind_spot(L.PAVING)
	var mud=kind_spot(L.MUD)
	print("Ground spots grass ",open," sand ",sand," dirt ",dirt," gravel ",gravel," paving ",paved," mud ",mud)
	test(Vector2.INF not in [open,sand,dirt,gravel,paved,mud],"all six ground types exist")
	var pts=route()
	test(pts.size()>40,"a long gravel road near the start")
	start_on(sim,pts)
	for i in 340:sim.step(dt,1.,follow(sim,pts,99.)[1],false)
	test(sim.v.length()>15.,"acceleration")
	for i in 90:sim.step(dt,1.,1.,false)
	test(sim.slip>.65 and abs(sim.v.dot(Vector2.RIGHT.rotated(sim.yaw)))>3.,"lateral slide")
	var before=sim.v.length()
	for i in 60:sim.step(dt,0.,.75,true)
	test(sim.v.length()<before-2.5,"handbrake")
	# Water pushes the car back out.
	var shore=spot(func(q):var d=L.shore_distance(q);return d>4. and d<6. and L.slope(q).length()<.1 and L.alpine(q)<.1)
	sim.reset(shore,Vector2.UP.angle_to(-L.shore_normal(shore)))
	sim.surfaces=[]
	var low=5.
	var recovery=false
	for i in 720:
		sim.step(dt,1.,0.,false)
		low=minf(low,L.dist(sim.p))
		if low< -1. and L.dist(sim.p)>1.:recovery=true
	test(low>=-2.46 and low< -.5,"water edge holds the car")
	# Collisions.
	var o=open
	sim.reset(o,0.)
	sim.surfaces=[Vector3(o.x,o.y-7.,1.)]
	sim.indexed=-1
	var impact=0.
	for i in 160:
		sim.step(dt,1.,0.,false)
		impact=maxf(impact,sim.hit)
	test(sim.p.y>o.y-4. and impact>5.,"obstacle collision")
	sim.reset(o,0.)
	sim.surfaces=[Vector3(o.x+1.05,o.y-10.,.25)]
	sim.indexed=-1
	var corner=Vector2.ZERO
	impact=0.
	for i in 240:
		sim.step(dt,.6,0.,false)
		if sim.hit>impact:
			impact=sim.hit
			corner=sim.point
	test(impact>3. and corner.y< -2. and corner.x>.6 and sim.yaw<0.,"front corner clips a post and turns the car")
	test(sim.corners[1]>0. and sim.corners[0]==0. and sim.corners[2]==0. and sim.corners[3]==0.,"corner hit bends that corner only")
	var tops=[]
	var stumbles=0
	for hurt in [0.,.8]:
		start_on(sim,pts)
		sim.engine=hurt
		var top=0.
		for i in 960:
			var f=follow(sim,pts,99.)
			sim.step(dt,1.,f[1],false)
			stumbles+=int(sim.misfire)
			top=maxf(top,sim.v.length())
		tops.append(top)
	print("Top speed healthy ",snappedf(tops[0],.1)," hurt ",snappedf(tops[1],.1))
	test(tops[1]<tops[0]*.86 and stumbles>20,"engine damage caps speed and stutters")
	var tails=[]
	for bent in [0.,1.]:
		sim.reset(sand,0.)
		sim.surfaces=[]
		sim.v=Vector2(0,-14.)
		sim.corners=[0.,0.,bent,bent]
		var peak=0.
		for i in 90:
			sim.step(dt,1.,1.,false)
			peak=maxf(peak,absf(sim.v.dot(Vector2.RIGHT.rotated(sim.yaw))))
		tails.append(peak)
	test(tails[1]>tails[0]*1.08,"bent rear corners loosen the tail")
	sim.reset(sand,0.)
	sim.springs.y+=.7
	sim.air=.6
	sim.flying=true
	sim.springs.rise=-12.
	for i in 30:sim.step(dt,0.,0.,false)
	test(sim.damage>0. and sim.corners[0]>0. and sim.corners[3]>0.,"hard landing bends the suspension")
	sim.reset(sand,0.)
	test(sim.corners==[0.,0.,0.,0.] and not sim.misfire,"reset straightens the car")
	spring_tests()
	seam_tests()
	patch_tests()
	start_on(sim,pts)
	var ups=0
	var peak=0.
	var hops=0
	var was=false
	for i in 480:
		sim.step(dt,1.,follow(sim,pts,99.)[1],false)
		ups+=int(sim.shifted>0)
		peak=maxf(peak,sim.rpm)
		if sim.flying and not was:hops+=1
		was=sim.flying
	test(sim.gear>=3 and ups==sim.gear and peak<=sim.REDLINE and sim.v.length()>18.,"automatic gearbox climbs through the gears")
	start_on(sim,pts)
	var far=0.
	for i in 2400:
		var f=follow(sim,pts,15.)
		sim.step(dt,f[0],f[1],false)
		if sim.flying and not was:hops+=1
		was=sim.flying
		far=maxf(far,absf(L.road_at(sim.p)[0]))
		if f[2]:break
	print("Road drive hops ",hops," widest ",snappedf(far,.1)," m")
	test(far<5. and hops<=2,"a gravel road can be driven end to end")
	sim.reset(sand,0.)
	sim.v=Vector2(0,-14.)
	var start_gear=-1
	for i in 90:
		sim.step(dt,1.,1.,false)
		if i==0:start_gear=sim.gear
	test(sim.gear==start_gear,"gear held through a drift")
	print("Ground grip slide/speed: paving ",snappedf(pinned_slide(paved),.1),"/",snappedf(pinned_speed(paved),.1)," grass ",snappedf(pinned_slide(open),.1),"/",snappedf(pinned_speed(open),.1)," mud ",snappedf(pinned_speed(mud),.1))
	test(pinned_slide(paved)<pinned_slide(open)-1.5 and pinned_speed(paved)>pinned_speed(open)+3.,"paving grips and grass drags")
	test(pinned_speed(mud)<pinned_speed(open)-1.,"swamp mud bogs the car down")
	audio_tests()

# What is heard where and when.
func ambience_tests():
	sky_mix_tests()
	var A=preload("res://world/ambience.gd")
	var e={"woods":1.,"marsh":0.,"farm":0.,"dry":0.,"mountain":0.,"height":9.,"shore":400.,"pool":60.,"salty":false,"town":0.,"sun":.7,"morning":false,"season":0,"air":26.,"wind":.4,"rain":0.,"storm":0.}
	var with=func(change:Dictionary)->Dictionary:
		var out=e.duplicate()
		out.merge(change,true)
		return out
	var noon=A.mix(e)
	var bare=A.mix(with.call({"season":2,"air":-4.}))
	test(noon.leaves>.1 and bare.leaves<noon.leaves*.2 and A.mix(with.call({"wind":1.2})).leaves>noon.leaves*2.,"leaves rustle with the wind, bare trees hardly")
	test(noon.cicadas>.05 and bare.cicadas==0. and A.mix(with.call({"sun":-.4,"air":17.})).cicadas<.001,"cicadas sing in the heat of a summer day")
	var dark=A.mix(with.call({"sun":-.5,"season":3,"air":14.,"marsh":.9}))
	test(dark.frogs>.2 and dark.crickets>.2 and A.mix(with.call({"marsh":.9,"season":3})).frogs<.01 and A.mix(with.call({"sun":-.5,"season":2,"air":-3.,"marsh":.9})).frogs==0. and A.mix(with.call({"sun":-.5,"season":2,"air":-3.})).crickets==0.,"frogs and crickets on warm nights, a silent winter")
	var sunrise=with.call({"sun":.05,"morning":true,"season":3,"air":12.})
	test(A.mix(sunrise).dawn>.35 and A.mix(with.call({"sun":.05,"morning":false,"season":3})).dawn==0. and A.mix(with.call({"sun":.05,"morning":true,"season":3,"rain":.7})).dawn<.01,"birds greet the morning unless it rains")
	var lake=A.mix(with.call({"shore":2.}))
	var coast=A.mix(with.call({"shore":2.,"salty":true}))
	test(lake.lap>.2 and lake.sea==0. and coast.sea>.5 and coast.lap==0.,"a lake laps, the sea breaks")
	var brook=A.mix(with.call({"shore":3.,"river":3.}))
	test(brook.brook>.3 and brook.lap<lake.lap*.5 and lake.brook==0. and A.mix(with.call({"shore":3.,"river":3.,"season":2,"air":-14.})).brook==0.,"a river babbles until it freezes")
	test(A.mix(with.call({"town":1.,"woods":0.,"wind":1.})).scrap>.25 and noon.scrap==0. and bare.howl>=0. and A.mix(with.call({"height":120.,"wind":1.1})).howl>.35,"loose iron in a windy town, wind on the heights")
	var v=A.voices(sunrise)
	var n=A.voices(with.call({"sun":-.5,"season":3,"air":12.}))
	test(v.blackbird>.5 and v.cuckoo>.3 and v.owl<.2 and n.owl>.5 and n.nightingale>.5 and n.blackbird<.05,"day birds by day, owls by night")
	test(A.voices(with.call({"season":2,"town":1.,"woods":0.})).crow>.5 and A.voices(with.call({"shore":5.,"salty":true})).gull>1. and A.voices(e).gull==0. and A.voices(with.call({"storm":1.})).blackbird==0.,"crows in winter towns, gulls by the sea, nothing in a storm")
	# A day in the woods: how often something calls.
	var dice=RandomNumberGenerator.new()
	dice.seed=5
	var time=0.
	var calls={}
	while time<1200.:
		var next=A.choose(sunrise,dice)
		time+=next[1]
		calls[next[0]]=calls.get(next[0],0)+1
	print("Calls in twenty minutes of a spring morning in the woods: ",calls)
	test(calls.size()>=4 and calls.values().reduce(func(a,b):return a+b)>60 and calls.values().reduce(func(a,b):return a+b)<200,"many voices, none all the time")

func audio_tests():
	ambience_tests()
	var audio=preload("res://drive/engine_audio.gd").new()
	root.add_child(audio)
	var probe=Handling.new()
	probe.reset(kind_spot(L.SAND),0.)
	probe.rpm=800.
	audio.tick(dt,probe,0.,false)
	var idling=audio.level[audio.loops["idle"]]>audio.level[audio.loops["drive"]]
	probe.rpm=3000.
	for i in 60:audio.tick(dt,probe,1.,false)
	var pulling=[audio.level[audio.loops["drive"]],audio.filter.cutoff_hz,audio.loops["drive"].pitch_scale]
	for i in 60:audio.tick(dt,probe,0.,false)
	probe.rpm=4500.
	audio.tick(dt,probe,0.,false)
	var follows=idling and pulling[0]>audio.level[audio.loops["drive"]] and pulling[1]>audio.filter.cutoff_hz+800. and audio.loops["drive"].pitch_scale>pulling[2] and audio.loops["drive"].pitch_scale<1.7
	test(follows and pulling[0]<.4,"engine idles, opens up on throttle and follows rpm gently")
	probe.v=Vector2(0,-12.)
	probe.slip=.7
	probe.ground_kind=L.PAVING
	for i in 120:audio.tick(dt,probe,1.,false)
	var squealing=audio.level[audio.squeal]
	probe.ground_kind=L.SAND
	for i in 120:audio.tick(dt,probe,1.,false)
	test(squealing>.2 and audio.level[audio.squeal]<.02 and audio.level[audio.roll]>.1,"tyres squeal on paving and scrub on sand")
	probe.ground_kind=L.MUD
	for i in 120:audio.tick(dt,probe,1.,false)
	test(audio.level[audio.squeal]<.02 and audio.level[audio.roll]>.05,"mud has its own rolling sound")
	probe.air=.5
	probe.contact=0.
	audio.tick(dt,probe,1.,false)
	test(audio.level[audio.roll]<.001,"airborne wheels fall silent")
	# Each kind of car: its own recordings, driven off, up through the gears, braked and reversed.
	var heard={}
	var rows=[]
	var good=[true,true,true,true]
	for kind in ["coupe","pickup","van"]:
		probe=Handling.new()
		probe.reset(kind_spot(L.GRASS),0.)
		probe.make(kind)
		audio.said.clear()
		audio.tick(dt,probe,0.,false)
		heard[audio.loops["idle"].stream]=true
		heard[audio.loops["drive"].stream]=true
		var still=audio.loops["idle"].pitch_scale
		var tones=[]
		for i in 420:
			probe.step(dt,1.,0.,false)
			audio.tick(dt,probe,1.,false)
			if i%60==59:tones.append(audio.loops["drive"].pitch_scale)
		var fast=[probe.v.length(),audio.filter.cutoff_hz,audio.said.size()]
		var rub=0.
		var stood=0
		while probe.v.dot(Vector2.UP.rotated(probe.yaw))>.4 and stood<900:
			probe.step(dt,-1.,0.,false)
			audio.tick(dt,probe,-1.,false)
			rub=maxf(rub,audio.level[audio.rub])
			stood+=1
		var before=audio.level[audio.whine]
		for i in 90:
			probe.step(dt,-1.,0.,false)
			audio.tick(dt,probe,-1.,false)
		var astern=[audio.level[audio.whine],audio.whine.pitch_scale,audio.level[audio.rub]]
		rows.append([kind,snappedf(still,.01),snappedf(tones.min(),.01),snappedf(tones.max(),.01),snappedf(fast[0],.1),roundi(fast[1]),snappedf(rub,.01),snappedf(astern[0],.01),snappedf(astern[1],.01),audio.said.size()])
		good[0]=good[0] and tones.max()>tones.min()+.12 and tones.max()<=2.05
		good[1]=good[1] and fast[2]>0 and rub>.12
		good[2]=good[2] and before<.03 and astern[0]>.06 and astern[2]<.06
		audio.said.clear()
		audio.tick(dt,probe,0.,false,true)
		audio.tick(dt,probe,0.,false,true)
		good[3]=good[3] and audio.said.count("handbrake")==1
	print("Cars heard (idle, running low and high, speed, filter, brakes, reverse, its pitch, clunks): ",rows)
	test(heard.size()==6,"every kind of car has an engine of its own")
	test(good[0],"and it rises and falls with the revs")
	test(good[1],"gears change with a clunk and the brakes rub")
	test(good[2],"reverse gear sings, forward gears do not")
	test(good[3],"the hand brake is heard once a pull")
	audio.queue_free()

# Hold the car on one spot so only the ground under it changes the result.
func pinned_slide(pos:Vector2)->float:
	var s=Handling.new()
	s.reset(pos,PI)
	s.v=Vector2(0,14)
	for i in 60:
		s.step(dt,1.,1.,false)
		s.p=pos
	return rad_to_deg(absf(Vector2.UP.rotated(s.yaw).angle_to(s.v)))

func pinned_speed(pos:Vector2)->float:
	var s=Handling.new()
	s.reset(pos,PI)
	for i in 480:
		s.step(dt,1.,0.,false)
		s.p=pos
	return s.v.length()

# The same depth of snow at every height, cm.
func lay_snow(sim,cm:float):
	sim.snow.resize(Climate.BANDS)
	sim.snow.fill(cm)

func stop_distance(pos:Vector2,dir:=Vector2.UP,cm:=0.)->float:
	var car=Handling.new()
	lay_snow(car,cm)
	car.reset(pos,Vector2.UP.angle_to(dir))
	car.v=dir*14.
	for i in 360:
		car.step(dt,-1.,0.,false)
		if car.forward_speed<=0.:return car.p.distance_to(pos)
	return INF

func yaw_test(pos:Vector2,counter:bool,dir:=Vector2.UP,cm:=0.)->float:
	var car=Handling.new()
	lay_snow(car,cm)
	car.reset(pos,Vector2.UP.angle_to(dir))
	car.v=dir*14.
	for i in 150:
		var steer=1. if i<90 else (-1. if counter and i<124 else 0.)
		car.step(dt,1.,steer,false)
	return absf(rad_to_deg(Vector2.UP.rotated(car.yaw).angle_to(car.v)))

# --- Game -----------------------------------------------------------------------------

# Move the car (and the streamed world) to a place, without driving there.
func teleport(g,p:Vector2,dir:=Vector2.UP):
	g.place_car([p,dir])
	g.aim=L.xyz(p)
	g.camera.position=g.aim+g.camera.basis.z*g.back
	g.scene.finish()

# Villages and towns: how they are laid out, and that no two are the same.
func plan_tests():
	var Parcels=load("res://world/parcels.gd")
	var Townplan=load("res://world/townplan.gd")
	var Yard=load("res://world/yard.gd")
	var names={}
	var twins=0
	var close=0
	var odd=0
	var lots=0
	var lanes=0
	var shapes={}
	var few=0
	var towns=[]
	for i in range(-6,7):
		for j in range(-6,7):
			var n=L.node(i,j)
			if n.is_empty() or n.size<1 or n.cell!=Vector2i(i,j):continue
			if names.has(n.name):twins+=1
			names[n.name]=true
			if n.size<4 and towns.size()<26:towns.append(n)
	for n in towns:
		var all=Parcels.of(n)
		var built=all.keys().filter(func(g):return all[g].set>10.6 and all[g].set<18.5)
		if built.size()<14:few+=1
		shapes[str(n.size)+str(Townplan.plan(n).streets.map(func(w):return Vector2i((w.pts[-1]/6.).round())))]=true
		for g in built:
			var o=all[g]
			lots+=1
			if not o.row:lanes+=1
			# The front looks at the street.
			if absf(L.road_at(o.p+Vector2.DOWN.rotated(o.yaw)*6.)[0])>=o.set-3.:odd+=1
			for q in built:
				if q!=g and all[q].p.distance_to(o.p)<12.4:close+=1
	print("Settlements ",towns.size()," lots ",lots," on bends ",lanes," shapes ",shapes.size()," too close ",close," turned away ",odd," small ",few)
	test(names.size()>60 and twins==0,"no two places have the same name")
	test(shapes.size()>=towns.size()*.8,"hardly two places are laid out alike")
	test(close==0 and lanes>lots*.1,"houses stand along bent lanes too, none in another")
	test(odd<=lots*.01 and few<=2,"and look at their street")
	# Roads from outside run into the ends of the streets and bend no tighter than a car can.
	var tight=0
	var loose=0
	var trunks=0
	for i in range(-6,6):
		for j in range(-6,6):
			for e in L.trunks_of(i,j):
				trunks+=1
				for k in range(1,e.pts.size()-1):
					var a=absf((e.pts[k]-e.pts[k-1]).angle_to(e.pts[k+1]-e.pts[k]))
					if a>.001 and e.pts[k-1].distance_to(e.pts[k+1])*.5/a<10.:
						tight+=1
						break
			var n=L.node(i,j)
			if n.is_empty() or n.size<1 or n.size>3:continue
			for e in L.trunks_of(i,j):
				var start:Vector2=e.pts[0]
				if start.distance_to(n.p)>1. and not L.arms_of(n).any(func(arm):return arm.pts[-1].distance_to(start)<.1):loose+=1
	print("Roads between places ",trunks," too tight ",tight," loose ends ",loose)
	test(trunks>100 and tight==0,"no road between places bends tighter than ten metres")
	test(loose==0,"they begin where a street ends")
	# Every way of fencing has solids and gives way.
	var ways={}
	for style in Yard.WAYS:
		for k in Yard.WAYS[style]:ways[k]=true
	var good=true
	for k in ways:
		var c=Chunk.new()
		c.origin=Vector2.ZERO
		var rng=RandomNumberGenerator.new()
		rng.seed=4
		Yard.panel(c,rng,k,2.3,.4,.2)
		if c.shadow.verts.is_empty() or c.shadow.parts.size()!=1 or c.shadow.parts[0].solids.size()!=3 or not load("res://world/breakage.gd").STUFF.has(c.shadow.parts[0].stuff):good=false
	test(ways.size()>=8 and good,"every kind of fence stands in the way and can be run down")
	# A village: yards around its houses.
	var village=towns.filter(func(n):return n.size==1)[0]
	var c=Chunk.new()
	c.build(Vector2i((village.p/64.).floor()))
	var stuffs={}
	for part in c.shadow.parts:stuffs[part.stuff]=stuffs.get(part.stuff,0)+1
	print("Village yards ",village.name," ",stuffs)
	test(stuffs.size()>=2 and c.shadow.parts.size()>=12,"a village has fences and household things")

# What was left along the roads, the line of cars out of a town, and how neglect looks.
func relic_tests():
	var Relics=load("res://world/relics.gd")
	var Identity=load("res://world/identity.gd")
	var kinds={}
	var some=[]
	var blocked=0
	var wet=0
	var near=0
	var km=0.
	var seen={}
	for i in range(-5,6):
		for j in range(-5,6):
			for e in L.trunks_of(i,j):
				if seen.has(e.id):continue
				seen[e.id]=true
				var arc=0.
				for k in e.pts.size()-1:
					var a:Vector2=e.pts[k]
					var d=e.pts[k+1]-a
					var t=ceilf(arc/Relics.EVERY)*Relics.EVERY
					while t<arc+d.length():
						var o=Relics.choose(a+d.normalized()*(t-arc),d.normalized(),e.kind,Vector4i(e.id.x,e.id.y,e.id.z,roundi(t/Relics.EVERY)))
						t+=Relics.EVERY
						if o.is_empty():continue
						if not kinds.has(o[2]):some.append(o)
						kinds[o[2]]=kinds.get(o[2],0)+1
						if L.dist(o[0])<6.:wet+=1
						var town=L.nearest_node(o[0])
						if not town.is_empty() and o[0].distance_to(town.p)<town.radius+15.:near+=1
					arc+=d.length()
				km+=arc*.001
	print("Relics on ",km," km ",kinds)
	test(kinds.size()>=13 and km/maxf(1.,kinds.values().reduce(func(x,y):return x+y,0))<1.,"many kinds of things left by the roads, at least one to a kilometre")
	test(wet==0 and near==0,"none in the water or inside a town")
	var solid=0
	for o in some:
		var c=Chunk.new()
		c.build(Vector2i((o[0]/Chunk.SIZE).floor()))
		var there=c.solids.filter(func(s):return Vector2(s.x,s.y).distance_to(o[0])<Relics.KINDS[o[2]][0]+3.).size()+c.shadow.parts.filter(func(q):return q.solids.any(func(s):return Vector2(s.x,s.y).distance_to(o[0])<Relics.KINDS[o[2]][0]+3.)).size()
		if there>0:solid+=1
		else:print("nothing solid at ",o)
		# Some way past it is always left: a strip 2 m wide along the road.
		var all=c.solids.duplicate()
		for q in c.shadow.parts:all.append_array(q.solids)
		var open=false
		for lane in range(-4,5):
			var free=true
			for m in range(-6,7):
				var at=L.road_at(o[0])
				var q=o[0]-o[1].orthogonal()*o[5]*Relics.KINDS[o[2]][1]+o[1]*m+o[1].orthogonal()*lane
				for s in all:
					if Vector2(s.x,s.y).distance_to(q)<s.z+1.:free=false
			if free:open=true
		if not open:
			blocked+=1
			print("blocked by ",o)
	test(solid==some.size(),"every one of them can be bumped into")
	test(blocked==0,"a car gets past all of them")
	# The road everybody took.
	var lines=0
	var cars=0
	var clear=true
	for r in 9:
		for i in range(-r,r+1):
			for j in range(-r,r+1):
				if maxi(absi(i),absi(j))!=r or lines>=3:continue
				var town=L.node(i,j)
				if town.is_empty() or town.size>3 or town.size<2:continue
				var id=Identity.of(town)
				if id.edge.z==0 or not id.fate in ["panic","siege","flood","fire"]:continue
				lines+=1
				for e in L.trunks_of(id.edge.x,id.edge.y):
					if e.id!=id.edge:continue
					var pts=e.pts.duplicate()
					if pts[0].distance_to(town.p)>pts[-1].distance_to(town.p):pts.reverse()
					var chunks={}
					var run=0.
					for k in pts.size()-1:
						if run>75.:break
						run+=pts[k].distance_to(pts[k+1])
						var key=Vector2i((pts[k]/Chunk.SIZE).floor())
						if not chunks.has(key):
							chunks[key]=Chunk.new()
							chunks[key].build(key)
					run=0.
					for k in pts.size()-1:
						if run>75.:break
						var d=pts[k+1]-pts[k]
						run+=d.length()
						var way=d.normalized()
						for c in chunks.values():
							for q in c.places:
								if q[0]=="car" and q[1].distance_to(pts[k]+d*.5+Vector2(-way.y,way.x)*3.5)<d.length()*.5+1.:cars+=1
							for s in c.solids:
								if Vector2(s.x,s.y).distance_to(pts[k]-Vector2(-way.y,way.x)*1.3)<s.z+.95:clear=false
	print("Lines of cars ",lines," cars ",cars)
	test(lines==3 and cars>=6,"cars stand in line on the way out of towns people fled")
	test(clear,"the other lane is open")
	# Neglect: worn everywhere, not the same everywhere.
	var low=1.
	var high=0.
	for i in 40:
		for j in 40:
			var f=L.forsaken(Vector2(i,j)*47.)
			low=minf(low,f)
			high=maxf(high,f)
	test(low<.1 and high>.9,"roads are overgrown in some stretches and bare in others")
	var worn=[]
	for i in 400:worn.append(load("res://world/decay.gd").condition_at(Vector2(i*31.7,i*-17.3)))
	worn.sort()
	test(worn[0]>.2 and worn[200]>.5 and worn[200]<.85,"no house looks as if somebody still lived there")

func street_tests(g):
	var town=L.node(8,-8)
	var dir=Vector2.from_angle(town.angle)
	var curb=Vector2(-dir.y,dir.x)
	var centre=town.p-curb*39.
	var start=centre-dir*30.
	teleport(g,start,dir)
	var s=g.scene
	var net=s.settlement
	var counts={}
	for solid in s.obstacles:
		var cm=roundi(solid.z*100.)
		if cm in [87,48,21,39]:counts[cm]=counts.get(cm,0)+1
	print("Street collision samples ",counts," spans ",net.wires.size())
	test(counts.size()==4,"cars, bins, garden walls and bus stops have collision shapes")
	var driver=Handling.new()
	driver.surfaces=s.obstacles
	driver.reset(start,Vector2.UP.angle_to(dir))
	driver.v=dir*10.
	var contact=false
	for frame in 600:
		driver.step(dt,.43,0.,false)
		if driver.hit>0.:contact=true
	test(not contact and (driver.p-start).dot(dir)>45.,"drive down a built-up street past parked vehicles")
	var a=g.walker
	a.start(g)
	var walk_start=start-curb*5.79
	a.hero.p=walk_start
	for frame in 1060:
		if a.gathered.distance_to(a.hero.p)>10.:a.gather(a.hero.p,s.version)
		a.move(dir*.05)
	print("Pavement ",(a.hero.p-walk_start).dot(dir))
	# A bus stands with two wheels on it; he has to squeeze past.
	test((a.hero.p-walk_start).dot(dir)>44.,"walk the pavement past the street furniture")
	a.exit()
	test(net.wires.size()>0,"streamed utility poles connect")
	if net.wires.is_empty():return
	var wire=net.wires[0]
	var ends=wire.get_meta("ends")
	var pole=net.poles[ends[0]]
	var owner=s.key_of(Vector2(pole.base.x,pole.base.z))
	var impact={"hit":15.,"energy":2.,"struck":pole.solid,"point":Vector2.ZERO,"p":start,"inward":Vector2.RIGHT,"yaw":0.}
	net.strike(impact,s)
	test(not wire.visible,"a broken pole drops its wires")
	net.restore(s)
	test(wire.visible,"repair restores the power span")
	var total=net.wires.size()
	s.unload(owner)
	test(not net.wires.has(wire) and not net.poles.has(ends[0]),"unloading a pole removes its spans")
	s.apply(s.generate(owner))
	test(net.wires.size()==total,"reloading a tile reconnects wires exactly once")

func streaming_tests(g):
	var s=g.scene
	var origin=g.sim.p
	var t=Time.get_ticks_msec()
	teleport(g,origin+Vector2(2600,1900))
	var loaded_ms=Time.get_ticks_msec()-t
	s.update(g.sim.p)
	s.finish()
	var keys=s.chunks.keys()
	var within=keys.all(func(k):return s.distance_to(k,g.sim.p)<=s.KEEP)
	var solids=0
	var items=0
	for k in keys:
		solids+=s.chunks[k].solids.size()
		items+=s.chunks[k].items.size()
	print("Streaming: ",keys.size()," chunks, ",s.obstacles.size()," solids, ",s.settlement.structures.size()," breakables, jump ",loaded_ms," ms, avg chunk ",s.gen_usec/maxi(1,s.built_count)/1000," ms")
	test(within and keys.size()<80 and keys.size()>20,"chunks load around the car and unload behind")
	test(solids==s.obstacles.size() and items==s.settlement.structures.size(),"unloading removes exactly its solids and objects")
	test(g.sim.surfaces==s.obstacles,"the car collides with streamed solids")
	# A long, continuous drive keeps the world loaded ahead of the car.
	var pts=route()
	start_on(g.sim,pts)
	g.sim.surfaces=s.obstacles
	g.aim=L.xyz(g.sim.p)
	s.update(g.sim.p,70.)
	s.finish()
	var bare=0
	# Four times real speed. Unpaced, this loop outruns the workers by however fast the
	# main thread happens to be, which says nothing about the game.
	var wall=Time.get_ticks_usec()
	for i in 1800:
		var ahead=i*dt*250000.-(Time.get_ticks_usec()-wall)
		if ahead>1000.:OS.delay_usec(int(ahead))
		var f=follow(g.sim,pts,22.)
		g.hud.fingers={0:"gas" if f[0]>0. else ""}
		g.hud.read()
		g.gas=f[0]
		g.sim.step(dt,f[0],f[1],false)
		g.aim=L.xyz(g.sim.p)
		g.stream()
		if i%2==0:s.collect()
		if not s.chunks.has(s.key_of(g.sim.p+g.sim.v.normalized()*60.)):bare+=1
	g.hud.fingers={}
	g.hud.read()
	print("Drove ",snappedf(g.sim.p.distance_to(pts[2]),1.)," m, frames without ground 60 m ahead: ",bare)
	test(bare<60,"ground is ready ahead of the car")
	g.restart()

func meter_tests():
	var m=preload("res://drive/meter.gd").new()
	for i in 3600:m.frame(i*16667)
	m.pause()
	m.frame(900000000)
	for i in range(1,1400):m.frame(900000000+i*33334)
	test(m.minutes==1 and absf(m.first.fps-60.)<.2 and m.last.max<34.,"time in menus is not counted as a frame")
	for i in range(1400,3500):m.frame(900000000+i*33334)
	test(m.minutes==2 and absf(m.first.fps-60.)<.2 and m.last.fps<30.5 and m.last.p99>=33. and m.lines().size()==2,"the meter keeps the first minute beside the latest")

# The car's local index must agree with a search through every obstacle, and spreading
# work over frames must neither lose nor repeat anything.
func budget_tests(g):
	var s=g.scene
	var town=L.node(8,-8)
	var dir=Vector2.from_angle(town.angle)
	teleport(g,town.p,dir)
	var same=true
	for k in 40:
		g.sim.p=town.p+dir*(k-20)*3.1
		var found={}
		for o in g.sim.close_solids():found[o]=true
		for o in s.obstacles:
			if absf(o.x-g.sim.p.x)<16. and absf(o.y-g.sim.p.y)<16. and not found.has(o):same=false
		for o in found:
			if not s.obstacles.has(o):same=false
	test(same,"the car's local solids match the whole world")
	var key=s.key_of(town.p)
	var whole=s.chunks[key].solids.duplicate()
	var total=s.obstacles.size()
	s.unload(key)
	var data=s.generate(key)
	var job=s.start(data)
	for i in 4:s.advance(job)
	test(s.obstacles.size()==total-whole.size() and s.chunks[key].solids.is_empty(),"a half-built chunk adds no solids")
	s.unload(key)
	test(s.jobs.is_empty() and s.settlement.entries.size()<=s.obstacles.size(),"unloading a half-built chunk cancels it")
	s.apply(s.generate(key))
	test(s.chunks[key].solids==whole and s.obstacles.size()==total,"a rebuilt chunk brings back the same solids")
	s.unload(key)
	s.prefetch(town.p,1.)
	test(s.stock.has(key),"the menu can order a chunk ahead")
	s.update(town.p,1.)
	test(s.stock.is_empty() and s.chunks[key].solids==whole and s.obstacles.size()==total,"a chunk prepared in the menu is used once and is the same")
	s.prefetch(town.p+Vector2(5000,0),1.)
	s.drop_stock()
	s.finish()
	test(s.stock.is_empty() and s.tasks.is_empty(),"unused menu chunks are dropped")
	var biggest=0
	for k in s.chunks:
		for n in s.chunks[k].nodes:
			if n is MeshInstance3D and n.mesh.surface_get_array_len(0)>biggest:biggest=n.mesh.surface_get_array_len(0)
	test(biggest>0 and biggest<=s.SLICE,"no mesh upload exceeds one slice")
	g.restart()

# What the player chose of the instruments, and what shows by itself.
func looks_tests(g,h):
	var k=h.looks
	var kept=k.set_.duplicate()
	var old=[g.climate.time,g.lights.state,g.sim.damage]
	k.defaults()
	k.until.clear()
	g.climate.jump(4.5)
	g.paint()
	g.lights.state=0
	g.sim.damage=0.
	h.mode="drive"
	k.clock=1000.
	test(k.row("drive")==["more"] and k.vitals().is_empty(),"by day at the wheel only what is needed: %s"%[k.row("drive")])
	g.lights.state=1
	test(k.row("drive")==["lights","more"],"lamps that burn have their switch")
	g.lights.state=0
	touch(h,9,h.slot("more").get_center(),true)
	touch(h,9,h.slot("more").get_center(),false)
	test(k.tray() and k.row("drive").has("lights") and k.row("drive").has("view"),"the button with the dots opens the others")
	k.clock+=9.
	test(not k.tray(),"and they go by themselves")
	# What breaks shows for a while.
	g.sim.damage=.2
	k.was.hurt=.05
	k.looked=0.
	var held=g.paused
	g.paused=false
	k.tick(.1)
	test(k.vitals().size()==1 and k.vitals()[0][0]=="HASAR","fresh damage shows")
	k.clock+=10.
	test(k.vitals().is_empty(),"and steps back")
	g.sim.damage=.8
	test(k.vitals().size()==1,"a wreck keeps it in view")
	# Advice comes when it is new.
	test(k.advice("Odun topla 3",false) and k.advice("Odun topla 2",false),"advice shows")
	k.clock+=11.
	test(not k.advice("Odun topla 1",false) and k.advice("Peşinde 2 zombi var",true) and k.advice("Ateş yak",false),"until it is known; danger always, something new again")
	# The page.
	g.on_action("pause")
	touch(h,9,line_of(h,"tune"),true)
	test(h.mode=="tune" and g.paused,"the page opens from the pause")
	var fits=true
	for s in 3:
		k.set_.size=s
		h.lay_out()
		fits=fits and h.whole().encloses(k.page()) and absf(h.to_view(Vector2(59,0)).x-59.)<.01 and absf(h.to_view(Vector2(h.size.x-59.,0)).x-(h.view().x-59.))<.01
		var size_to=k.choice(0,(s+1)%3).get_center()
		touch(h,9,h.to_view(size_to),true)
		fits=fits and k.set_.size==(s+1)%3 and absf(h.scale.x-k.SCALE[(s+1)%3])<.001
	test(fits,"every size fits, keeps clear of the notch and is hit where it is drawn")
	k.set_.size=0
	h.lay_out()
	touch(h,9,h.to_view(k.choice(1,2).get_center()),true)
	touch(h,9,h.to_view(k.choice(2,0).get_center()),true)
	test(k.set_.clear==2 and h.self_modulate.a<.6 and k.radius()==0.,"fainter, and no map")
	touch(h,9,h.to_view(k.done().get_center()),true)
	test(h.mode=="pause","and back to the pause")
	g.on_action("play")
	h.lay_out()
	touch(h,8,h.to_view(h.positions().gas),true)
	g.controls()
	test(g.gas==1. and h.scale.x<.9,"small pedals are hit where they are")
	touch(h,8,Vector2.ZERO,false)
	var file=ConfigFile.new()
	k.write(file)
	k.defaults()
	k.read(file)
	test(k.set_.size==0 and k.set_.clear==2 and k.set_.map==0,"and it is remembered")
	file.set_value("hud","size",99)
	k.defaults()
	k.read(file)
	test(k.set_.size==1,"nonsense in the file does no harm")
	k.set_=kept
	k.until.clear()
	h.lay_out()
	test(h.scale==Vector2.ONE and h.size==h.get_viewport_rect().size,"as it was")
	g.climate.jump(old[0])
	g.lights.state=old[1]
	g.sim.damage=old[2]
	g.paused=held

func controls_tests(g,h):
	# No button lies on another, on the road or on foot.
	var u=h.life_screen
	h.looks.until.tray=1e9
	var full=Vector2.ONE*(h.chart.RADIUS+2.)
	var road=[h.PLATE,h.key_rect(),h.exit_rect(),Rect2(h.gauge_at()-Vector2(66,66),Vector2(140,96)),Rect2(h.chart.AT-full,full*2.)]
	for what in h.looks.row("drive"):road.append(h.slot(what,"drive"))
	for k in h.positions():road.append(Rect2(h.positions()[k]-Vector2(39,50 if k=="gas" else (29 if k=="brake" else 37)),Vector2(78,100 if k=="gas" else (58 if k=="brake" else 74))))
	var walk=[h.PLATE,h.slot("torch","foot"),h.slot("more","foot"),u.bag_button(),u.make_button(),u.arm_button(),Rect2(u.main_button()-Vector2(46,46),Vector2(92,92)),Rect2(u.shove_at()-Vector2(32,32),Vector2(64,64)),u.side_button(0),u.side_button(1),u.side_button(2),u.sign_at(6),u.sign_at(0),u.aim_button()]
	var clear=true
	for set in [road,walk]:
		for i in set.size():
			clear=clear and Rect2(Vector2(59,0),h.size-Vector2(118,0)).encloses(set[i])
			for j in i:clear=clear and not set[i].intersects(set[j])
	test(clear,"no button covers another, and all keep clear of the notch")
	touch(h,0,h.positions().gas,true)
	touch(h,1,h.positions().right,true)
	g.controls()
	test(g.steer==1. and g.gas==1.,"steering with throttle")
	touch(h,2,h.positions().brake,true)
	g.controls()
	test(g.braking,"three finger handbrake")
	touch(h,2,Vector2.ZERO,false)
	drag(h,0,h.positions().reverse)
	g.controls()
	test(g.gas== -1. and not g.braking,"reverse")
	touch(h,0,Vector2.ZERO,false)
	touch(h,1,Vector2.ZERO,false)
	g.controls()
	test(g.gas==0. and g.steer==0.,"release")
	touch(h,2,Vector2(83,43),true)
	test(g.paused and g.camera.size<10.,"inspection")
	touch(h,3,h.menu_rect(0).get_center(),true)
	test(not g.paused and g.camera.size<13. and absf(g.camera.rotation.y-g.walker.YAW)<.01,"resume, seen as on foot")
	var before=g.camera.rotation.y
	touch(h,2,h.view_rect().get_center(),true)
	touch(h,2,h.view_rect().get_center(),false)
	var jump=0.
	var last=g.camera.position-g.aim
	for i in 360:
		g._physics_process(1./120.)
		var now=g.camera.position-g.aim
		jump=maxf(jump,now.normalized().angle_to(last.normalized()))
		last=now
	test(not g.close_view and g.camera.size>=21.5 and absf(g.camera.rotation.y)<.001 and jump<.02,"the high view is reached smoothly: %.3f rad a step"%jump)
	touch(h,2,h.view_rect().get_center(),true)
	touch(h,2,h.view_rect().get_center(),false)
	for i in 360:g._physics_process(1./120.)
	test(g.close_view and g.camera.size<13. and is_equal_approx(g.camera.rotation.y,before),"and the close one again")

func walk_tests(g,h):
	var a=g.walker
	g.sim.v=Vector2(0,8.)
	test(not g.can_walk() and h.at(h.exit_rect().get_center())!="leave","no stepping out at speed")
	g.sim.v=Vector2.ZERO
	var parked=g.sim.p
	touch(h,5,h.exit_rect().get_center(),true)
	touch(h,5,Vector2.ZERO,false)
	test(a.active and h.mode=="foot" and a.hero.p.distance_to(parked)>1.28,"step out anywhere")
	var from=a.hero.p
	var walked=0.
	for stick in [Vector2(0,1),Vector2(1,0),Vector2(-1,0),Vector2(0,-1)]:
		a.hero.p=from
		h.stick=stick
		h.sprint=true
		for i in 120:g._physics_process(dt)
		walked=maxf(walked,a.hero.p.distance_to(from))
	h.reset_input()
	print("Walked ",snappedf(walked,.1)," m in 1 s")
	test(walked>4. and g.sim.p==parked,"walk away from the car")
	a.hero.p=parked+Vector2(40,30)
	g._physics_process(dt)
	test(a.gathered.distance_to(a.hero.p)<.5 and a.blocks.size()<=a.world_solids.size(),"walk anywhere with nearby solids only")
	var wet=spot(func(q):return L.drive_dist(q)< -2.,parked,20.,120)
	test(wet!=Vector2.INF and a.inside(wet,.32),"water stops the walker")
	a.hero.p=parked+Vector2(2.2,0)
	test(a.can_board(),"car waits where it was left")
	g.on_action("restart")
	test(not a.active and h.mode=="drive" and not g.paused and g.sim.p==parked,"ARACA DÖN boards the car")

# Find a loaded breakable of a kind, test optional.
func find_item(g,kind:String,test_fn:=Callable())->Dictionary:
	var best={}
	var near=INF
	for obj in g.scene.settlement.structures:
		if obj.kind!=kind:continue
		if test_fn.is_valid() and not test_fn.call(obj):continue
		var d=Vector2(obj.base.x,obj.base.z).distance_to(g.sim.p)
		if d<near:
			near=d
			best=obj
	return best

# Drive the car at an object from a clear run-up, with the world streamed around it.
func ram(g,obj:Dictionary,frames:=90,speed:=19.):
	var target=Vector2(obj.base.x,obj.base.z)
	var dir=run_up(g,obj)
	if dir==Vector2.INF:dir=Vector2.UP
	var at=target-dir*7.
	g.sim.reset(at,Vector2.UP.angle_to(dir))
	g.sim.v=dir*speed
	g.aim=L.xyz(at)
	for i in frames:g._physics_process(dt)

func run_up(g,obj:Dictionary)->Vector2:
	var target=Vector2(obj.base.x,obj.base.z)
	var dir=Vector2.INF
	var best=INF
	# Pick a run-up with nothing else in the way, from the road when there is one.
	for k in 16:
		var d=Vector2.from_angle(k*TAU/16.)
		var clear=true
		for s in g.scene.obstacles:
			if obj.solids.has(s):continue
			var q=Vector2(s.x,s.y)-target
			var back=-q.dot(d)
			if back>-1. and back<9. and absf(q.cross(d))<s.z+1.3:clear=false
		if not clear or L.dist(target-d*7.)<2.:continue
		var score=absf(L.road_at(target-d*7.)[0])
		if score<best:
			best=score
			dir=d
	return dir

# Getting in and out, breath and exhaust in the cold, a car thrown on its side.
func doorway_tests(g):
	var p=L.find(g.sim.p,6.,60,func(q):return L.drive_dist(q)>20. and absf(L.road_at(q)[0])<1. and L.slope(q).length()<.06)
	teleport(g,p)
	var way=g.doorway
	g.change_seat(false)
	var left=(g.walker.hero.p-g.sim.p).rotated(-g.sim.yaw)
	test(left.x<-1. and way.side<0.,"the driver gets out by the left door")
	var widest=0.
	var frames=0
	while way.t>=0. and frames<400:
		g._physics_process(dt)
		widest=maxf(widest,g.car.panels.material.get_shader_parameter("ajar").x)
		frames+=1
	print("Door ",widest," in ",frames*dt," s ",g.car.panels.leaf," ",g.walker.visible," ",g.walker.position)
	test(widest>.75 and frames*dt<2.1 and g.car.panels.leaf==null and g.walker.visible and g.walker.position==Vector3.ZERO,"the door opens wide and shuts within two seconds")
	g.change_seat(true)
	var seen=g.walker.visible and g.walker.passing and not g.walker.active
	var ajar=0.
	for i in int(3./dt):
		g._physics_process(dt)
		ajar=g.car.panels.material.get_shader_parameter("ajar").x
		if ajar>.5:break
	# The pedals wait for him.
	var waits=not way.seated()
	g.sim.v=Vector2.UP.rotated(g.sim.yaw)*6.
	g._physics_process(dt)
	test(seen and waits and ajar>.5 and way.t<0. and not g.walker.visible and not g.walker.passing,"he is seen climbing in; driving off shuts the door at once")
	g.sim.v=Vector2.ZERO
	boarding_tests(g)
	# All three kinds have a door their body fits.
	for kind in g.car.Makes.KINDS:
		var m=g.car.Makes.KINDS[kind]
		test(m.door[0]<m.door[1] and m.door[1]-m.door[0]>.8 and m.door[2]<m.half.x and m.door[3]<=m.high[1]+.1 and m.door[0]>-m.fore-.1,"%s: the door sits behind the front wheel"%kind)
	# Vapour.
	var counts=[]
	for degrees in [25.,-8.]:
		g.dust.clear()
		g.walker.active=true
		for i in int(4./dt):g.dust.breathe(dt,g,degrees)
		counts.append(g.dust.clouds.size())
		g.walker.active=false
		g.dust.clear()
		g.sim.power=1.
		for i in int(4./dt):
			g.dust.elapsed+=dt
			g.dust.exhaust(dt,g.car,g.sim,0.,degrees)
		counts.append(g.dust.clouds.size())
	print("Puffs in four seconds, breath and idling engine: warm ",counts.slice(0,2),", at -8 ",counts.slice(2))
	test(counts[0]==0 and counts[1]==0 and counts[2]>=2 and counts[3]>=10,"breath and exhaust are seen in the cold only")
	g.dust.clear()
	# Thrown over by a step under two wheels, it comes back onto its wheels.
	var s=load("res://drive/springs.gd").new()
	s.settle(p,0.)
	s.y+=1.2
	s.roll_rate=4.
	var most=0.
	for i in int(4./dt):
		s.step(dt,p,0.,0.,Vector2.ZERO)
		most=maxf(most,absf(s.roll))
	test(most<.75 and absf(s.roll)<.1,"a car thrown on its side comes back onto its wheels, %.2f at most"%most)
	var axle=g.car.wheels[0][0].position
	g.car.pose(p,0.,0.,0.,0.,0.,dt,true)
	s.roll=.6
	g.car.pose(p,0.,0.,0.,0.,0.,dt,false,0.,0.,false,s)
	var hub=g.car.body.basis.inverse()*g.car.wheels[0][0].position
	test(absf(hub.x-g.car.axles[0].x)<.01 and absf(hub.z-g.car.axles[0].y)<.01,"wheels stay in their arches however far it leans")
	teleport(g,p)

# Every way in and out of every kind of car, in numbers: what hand, foot and head do.
func boarding_tests(g):
	var way=g.doorway
	var F=g.walker.figure
	var Fig=F.get_script()
	var bad=[]
	var hands=0.
	var held=0
	var slid=0.
	var leapt=0.
	var longest=0.
	var tried=0
	for kind in way.Makes.KINDS:
		var m=way.Makes.KINDS[kind]
		for how in ["leg","seat","hurt","haste"]:
			for side in [-1.,1.]:
				for entering in [true,false]:
					var play=way.getting_in(m,how) if entering else way.getting_out(m,how)
					if side>0.:play=way.mirror(play)
					var name_="%s %s %s %d"%[kind,how,"in" if entering else "out",int(side)]
					tried+=1
					way.side=side
					longest=maxf(longest,play.secs)
					var was=[]
					var hip_was=Vector3.INF
					var spots={}
					var time=0.
					while time<=play.secs:
						var open=way.door(play.door,time)
						way.open_=open
						var a=open*way.ARC
						var long=m.door[1]-m.door[0]
						spots={"grip":way.on_door(m,long-.12,.88,.05),"pull":way.on_door(m,long*.56,.84,-.07),"edge":way.on_door(m,long+.02,1.,.02),"face":way.on_door(m,long*.8,1.02,.05)}
						var hip=way.Staged.at(play.hip,time)
						if hip_was!=Vector3.INF:leapt=maxf(leapt,hip.distance_to(hip_was)*30.)
						hip_was=hip
						# Shut means that all of him is on one side of it.
						for i in 2:
							var foot=way.Staged.step(play.feet[i],time)
							var out=absf(foot.x)>m.half.x+.02
							var mid=absf(foot.x)>.72 and not out
							if open<.08 and time>.4 and mid and foot.y<1.:bad.append("%s: foot in the shut door at %.2f"%[name_,time])
							if open<.08 and time>.4 and out!=(absf(hip.x)>m.half.x):bad.append("%s: a foot left on the other side at %.2f"%[name_,time])
							# A sole on the ground stays where it is.
							if was.size()==2 and foot.y<.005 and was[i].y<.005:slid=maxf(slid,Vector2(foot.x-was[i].x,foot.z-was[i].z).length()*30.)
							if was.size()==2:was[i]=foot
						if was.is_empty():for i in 2:was.append(way.Staged.step(play.feet[i],time))
						# On his feet he has one of them on the ground.
						var stands=time<play.seated-(.5 if how=="seat" else 0.)*(1.3 if how=="hurt" else 1.) if entering else time>=play.stands
						if stands and how!="haste" and absf(hip.x)>m.half.x+.1:
							if way.Staged.step(play.feet[0],time).y>.004 and way.Staged.step(play.feet[1],time).y>.004:bad.append("%s: both feet up at %.2f"%[name_,time])
						for i in 2:
							var h=way.Staged.hand(play.hands[i],time,spots)
							if h[1]>.98:
								held+=1
								hands=maxf(hands,h[0].distance_to(hip+Vector3(0,.45,0)))
						time+=1./30.
					way.open_=0.
	print("Ways in and out ",tried,", hands held ",held,", farthest ",snappedf(hands,.01),", a sole slides ",snappedf(slid,.01)," m/s, hip at most ",snappedf(leapt,.1)," m/s, longest ",snappedf(longest,.01)," s ",bad.slice(0,4))
	test(tried==48 and bad.is_empty(),"nobody is caught in a car door as it shuts: %d ways in and out"%tried)
	test(slid<.25 and leapt<4.5,"nobody slides on his soles or leaps to the seat")
	test(longest<2.8,"none of it takes long")

func breakable_tests(g):
	var s=g.scene.settlement
	var town=Vector2.INF
	for r in 6:
		for i in range(-r,r+1):
			for j in range(-r,r+1):
				var nd=L.node(i,j)
				if town==Vector2.INF and not nd.is_empty() and nd.size>=2:town=nd.p
	teleport(g,L.find(town,5.,30,func(q):return absf(L.road_at(q)[0])<1.))
	var house=find_item(g,"house")
	var pole=find_item(g,"pole",func(o):return o.strength<1.5 and o.strength>.6 and run_up(g,o)!=Vector2.INF)
	test(not house.is_empty() and not pole.is_empty(),"houses and poles stand in a village")
	if house.is_empty() or pole.is_empty():return
	ram(g,house,60)
	test(g.sim.damage>.2 and g.car.panels.deformed() and g.car.panels.material.get_shader_parameter("dents")>0,"impact deforms nose and harms engine")
	test(house.node.material_override==house.paint and house.paint.get_shader_parameter("marks")>0 and house.marks.size()>0,"impact changes wall mesh")
	var dents=g.car.panels.dents.size()
	g.sim.v=Vector2.ZERO
	for i in 60:g._physics_process(dt)
	test(g.car.panels.dents.size()==dents,"no repeated damage at rest")
	g.on_action("pause")
	g.on_action("restart")
	test(g.sim.damage==0 and not g.car.panels.deformed() and house.node.material_override==(s.intact if house.build!=null else s.shelter) and s.damaged.is_empty() and house.marks.is_empty(),"ARACI TOPARLA repairs the car and the house")
	ram(g,pole,240)
	test(pole.angle>1. and not g.sim.surfaces.has(pole.solid),"pole breaks and falls")
	g.on_action("restart")
	test(pole.angle==0. and g.sim.surfaces.has(pole.solid),"pole restored")
	# Forest objects.
	# Most roads around a town are no tracks any more, and not every wood stands thick.
	var wood=town
	var sapling={}
	for tries in 8:
		wood=spot(func(q):return L.sample(q)[3]>.7 and absf(L.road_at(q)[0])<3. and L.road_at(q)[1]==L.DIRT,wood+Vector2(150*tries,0),30.,120)
		if wood==Vector2.INF:break
		teleport(g,wood)
		sapling=find_item(g,"pole",func(o):return is_equal_approx(o.strength,.55))
		if not sapling.is_empty():break
	test(not sapling.is_empty(),"saplings line forest tracks")
	if not sapling.is_empty():
		ram(g,sapling)
		test(sapling.angle>1. and not g.sim.surfaces.has(sapling.solid),"sapling topples")
		g.on_action("restart")
	var piles=spot(func(q):return L.sample(q)[3]>.6 and absf(L.road_at(q)[0])<3. and L.road_at(q)[3]>90.,wood if wood!=Vector2.INF else town,30.,120)
	var pile={}
	for tries in 10:
		pile=find_item(g,"pile")
		if not pile.is_empty() or piles==Vector2.INF:break
		teleport(g,piles)
		piles=spot(func(q):return L.sample(q)[3]>.6 and absf(L.road_at(q)[0])<3. and L.road_at(q)[3]>90.,piles+Vector2(130*(tries+1),0),30.,120)
	test(not pile.is_empty(),"log piles by forest tracks")
	if not pile.is_empty():
		ram(g,pile)
		test(pile.health<=0. and pile.broken.visible and not pile.node.visible and not g.sim.surfaces.has(pile.solids[0]),"log pile collapses")
		g.on_action("restart")
		test(pile.node.visible and not pile.broken.visible and g.sim.surfaces.has(pile.solids[0]),"log pile restored")
	# Breakables leave with their chunk and come back intact.
	var count=s.structures.size()
	teleport(g,g.sim.p+Vector2(3000,0))
	var gone=not s.structures.has(pile) and not s.structures.has(sapling)
	test(gone and s.entries.size()<=g.scene.obstacles.size(),"objects unload with their chunk")
	print("Breakables before jump ",count," after ",s.structures.size())
	g.restart()

func snow_tests(g,h):
	var sand=kind_spot(L.SAND)
	var road=g.spawn("snow")
	var along=beach_dir(sand)
	var dry_stop=stop_distance(sand,along)
	var snow_stop=stop_distance(road[0],road[1],18.)
	print("Braking from 14 m/s, sand %.2f m, snow %.2f m"%[dry_stop,snow_stop])
	test(snow_stop>dry_stop*1.3 and snow_stop<10.,"snow braking")
	var slide=yaw_test(road[0],false,road[1],18.)
	var dry=yaw_test(sand,false,along)
	var catch_angle=yaw_test(road[0],true,road[1],18.)
	print("Slip 0.5 s after steering, sand %.2f, snow %.2f, snow with countersteer %.2f"%[dry,slide,catch_angle])
	test(slide>dry+5. and dry>4.,"progressive rear breakaway on sand and snow")
	test(catch_angle<slide*.7,"opposite lock arrests slide")
	g.on_action("home")
	touch(h,4,line_of(h,"snow"),true)
	print("Snow mode ",g.climate.date()," ",g.climate.clock(),", ",snappedf(L.snow_depth(g.sim.p,g.climate.depth),.1)," cm on the road")
	test(g.snow_start and not g.paused and g.climate.season()==2 and L.covered(L.snow_depth(g.sim.p,g.sim.snow))>.97 and absf(L.road_at(g.sim.p)[0])<3.,"snow mode starts on a snowy road in winter")
	# The same front falls as snow in the cold and as rain where it is warm.
	g.weather.tick(.01,still(-5.,1.),225.,.3)
	var flakes=h.snow_flakes()
	var drops=h.rain_count()
	g.weather.tick(.01,still(12.,1.),225.,.3)
	test(flakes>100 and drops==0 and h.snow_flakes()==0 and h.rain_count()>60,"a front is snow in the cold and rain in the warm")
	g.weather.reset(g.climate)
	# Powder: an open snowfield with no solids ahead.
	var field=Vector2.INF
	var heading=Vector2.UP
	var q0=road[0]
	for tries in 40:
		var q=spot(func(q):return L.cold(q)>334. and absf(L.road_at(q)[0])>14. and L.slope(q).length()<.2 and L.dist(q)>20.,q0,14.,60)
		q0=road[0]+Vector2.from_angle(tries*2.4)*(90.+tries*30.)
		if q==Vector2.INF:continue
		teleport(g,q)
		var clear=false
		for turn in [0.,.4,-.4,.8,-.8]:
			heading=(-L.slope(q).normalized() if L.slope(q).length()>.01 else Vector2.UP).rotated(turn)
			clear=true
			for s in g.scene.obstacles:
				var d=Vector2(s.x,s.y)-q
				if d.length()<38. and d.dot(heading)>-3. and absf(d.cross(heading))<s.z+2.:clear=false
			if clear:break
		if clear and L.cold(q+heading*40.)>330. and L.dist(q+heading*40.)>5.:
			field=q
			break
	print("Snowfield at ",field," last looked ",q0)
	test(field!=Vector2.INF,"an open snowfield to drive into")
	if field==Vector2.INF:return
	g.sim.reset(field,Vector2.UP.angle_to(heading))
	g.sim.pack.clear()
	g.dust.clear()
	var marks=g.dust.mark_count
	var at=Vector2.ZERO
	var wheel=Vector2.ZERO
	h.fingers={0:"gas"}
	h.read()
	for i in 370:
		g._physics_process(dt)
		if i==280:
			at=(g.car.marks[0]+g.car.marks[2])*.5
			wheel=g.car.marks[2]
		if i%4==0:g.dust.draw_puffs()
	h.fingers={}
	h.read()
	print("Powder run ",snappedf(g.sim.v.length(),.1)," m/s frost ",snappedf(g.sim.frost,.01)," damage ",g.sim.damage)
	test(g.sim.damage==0. and g.sim.v.length()>8. and g.sim.frost>.99,"clear run into powder")
	test(g.dust.mark_count==marks and g.dust.ice.visible_instance_count>0 and g.dust.flakes.size()<=160,"snow chunks replace spray")
	var pack=g.sim.pack
	var track=pack.packed_at(wheel)
	var loose=g.sim.loose_depth(at,1.)
	print("Printed depth ",track," center ",pack.packed_at(at)," residual ",loose)
	test(track>.45 and pack.packed_at(at)<track*.6 and loose<.64,"four wheels compress snow and reduce resistance on retrace")
	pack.upload([g.scene.coast,g.scene.sward],g.sim.p,dt)
	var pixel=Vector2i((wheel*8.).floor())-pack.origin*256
	test(absf(pack.atlas.get_pixelv(pixel).r-track)<.01,"track texture aligned with physics")
	g.restart()
	test(g.sim.p==road[0] and pack.tiles.is_empty() and g.dust.ice.visible_instance_count==0,"restart restores fresh powder")
	await process_frame

func weather_tests(g):
	var c=still(-4.,1.)
	for i in 5:c.settle(1.)
	var after=c.snow_over(225.)
	c.storm=0.
	c.air=9.
	for i in 6:c.settle(1.)
	test(after>10. and c.snow_over(225.)<after*.6 and c.snow_over(424.)>c.snow_over(225.),"a front leaves snow that melts from the warm places first")
	var pack=g.sim.pack
	pack.clear()
	pack.press(Vector2i(800,1600),250)
	var at=Vector2(100.06,200.06)
	var deep=pack.packed_at(at)
	for i in 6000:pack.fill(.03,dt)
	test(deep>.9 and pack.packed_at(at)<deep*.6,"falling snow fills the ruts")
	pack.clear()
	# A winter storm on the pass.
	var road=g.spawn("snow")
	g.set_date(g.climate.next_wild(16.)+.05)
	g.weather.reset(g.climate)
	g.sim.reset(road[0],0.)
	g.aim=L.xyz(g.sim.p)
	g.coat.clear()
	for i in 6000:g.advance(dt)
	var coat=g.coat.total()
	var white=g.coat.cm[2]
	var trees=g.climate.crown.duplicate()
	g.sim.v=Vector2(0,-22.)
	for i in 600:g.advance(dt)
	print("Snow on the parked car ",snappedf(coat,.1)," cm, on its roof after a fast stretch ",snappedf(g.coat.cm[2],.1)," of ",snappedf(white,.1))
	test(coat>1. and coat<4.,"snow settles on the parked car as it does on the ground")
	test(g.coat.cm[2]<white and g.coat.cm[2]>white*.3 and g.coat.cm[1]<.1,"driving off does not strip it bare, only the wipers do that")
	test(trees[6]>.5,"the trees are white too")
	coat_tests()
	g.paint()
	test(g.car.panels.material.get_shader_parameter("snow_cm")==g.coat.cm and g.car.panels.cover.visible and g.scene.coast.get_shader_parameter("snow_depth")==g.climate.depth and g.scene.mat.get_shader_parameter("snow_depth")==g.climate.depth,"weather reaches the shaders")
	g.restart()
	test(g.coat.total()==0.,"restart clears the car")
	g.on_action("home")

# The snow on a car by itself: what each cause does to it (drive/coat.gd).
func coat_tests():
	var Coat=load("res://drive/coat.gd")
	var calm={"fall":0.,"air":-8.,"rain":0.,"sun":0.,"gale":0.}
	# Seconds of driving at a speed; an hour of the game is 150 of them.
	var ride=func(c,seconds:float,speed:float,around:Dictionary,runs:=true):
		for i in int(seconds*30.):c.step(1./30.,1./30./150.,around,speed,0.,runs)
	var still=Coat.new()
	still.lay(14.)
	ride.call(still,150.,0.,calm,false)
	test(still.cm[2]>13. and still.cm[0]>12.,"in frost it stays on a car that stands")
	var warm=Coat.new()
	warm.lay(14.)
	ride.call(warm,60.,8.,calm)
	test(warm.cm[1]<.5 and warm.cm[0]>10. and warm.cm[2]>12.,"after a minute only the windscreen is clear")
	ride.call(warm,300.,8.,calm)
	print("Six minutes at 30 km/h: ",Array(warm.cm).map(func(v):return snappedf(v,.1)))
	test(warm.cm[0]<warm.cm[2]-5. and warm.cm[4]>10.,"the engine melts the bonnet long before roof and boot")
	var fast=Coat.new()
	var slow=Coat.new()
	var wet=Coat.new()
	for c in [fast,slow,wet]:
		c.lay(14.)
		c.age=0.
	ride.call(slow,60.,9.,calm)
	ride.call(fast,60.,28.,calm)
	ride.call(wet,20.,28.,calm.merged({"air":0.5},true))
	var dry=Coat.new()
	dry.lay(14.)
	dry.age=0.
	ride.call(dry,20.,28.,calm)
	test(slow.cm[2]>13. and fast.cm[2]<9. and dry.cm[2]<wet.cm[2]-.5,"the wind of driving takes powder, less when it is wet")
	var mild=Coat.new()
	mild.lay(14.)
	ride.call(mild,900.,0.,calm.merged({"air":5.},true),false)
	test(mild.cm[2]<6. and mild.cm[2]>0.,"mild air thaws it over hours")
	var slab=Coat.new()
	slab.lay(14.)
	slab.cabin=.95
	slab.step(1./30.,0.,calm,12.,-7.,true)
	test(slab.slid.size()==1 and slab.cm[2]<4. and slab.cm[0]>14.,"hard braking brings the slab off a warmed roof")
	var kept=Coat.new()
	kept.unpack(slab.pack())
	kept.catch_up(20.,8.,30.,false)
	test(kept.cm[4]<slab.cm[4] and Coat.new().pack()==[0.,0.,0.,0.,0.,0.],"a car left standing loses what the ground lost")
	var pack=load("res://drive/snowpack.gd").new()
	var state=[]
	for i in 60:pack.tread(state,Vector2(100.+i*.1,200.),.11,Vector2(.075,.16),.38,10.)
	var hits=0
	for i in 60:
		if maxf(pack.packed_at(Vector2(100.+i*.1,200.11)),pack.packed_at(Vector2(100.+i*.1,199.89)))>.5:hits+=1
	test(hits>8 and hits<50 and pack.packed_at(Vector2(103.,201.))==0.,"feet leave single prints on both sides")

func view_tests(g,h):
	g.on_action("life")
	g.set_date(15.9999)
	g.sky(1.)
	test(g.climate.season()==2 and h.status()[0].begins_with("Kış 1. gün   00:00"),"winter follows autumn")
	g.set_date(23.)
	g.sky(0.)
	test(g.scene.coast.get_shader_parameter("daylight").x<.4,"night")
	g.set_date(4.5)
	g.sky(0.)
	g.on_action("pause")
	touch(h,11,Vector2(h.size.x-230,42),true)
	test(g.pixel.is_visible_in_tree() and g.coarse.sheet.visible and root.disable_3d and g.paused,"nothing in the pause takes the picture of the game away")
	# The eye stands on whole dots: half of one off at most.
	var dot=g.camera.size/g.pixel.material.get_shader_parameter("grid").y
	var base=g.camera.position
	g.jump_camera()
	# One slow frame runs three physics steps; the view must sit between the last two.
	for k in range(1,4):
		g.camera.position=base+Vector3(k,0,0)
		g.record_eye()
	g.place_camera(.5)
	var blended=g.camera.position.x-base.x
	g.camera.position=base+Vector3(4,0,0)
	g.record_eye()
	g.place_camera(.25)
	test(absf(blended-2.5)<dot and absf(g.camera.position.x-base.x-3.25)<dot and dot<.2,"camera blends the last two physics steps after a slow frame")
	g.camera.position=base
	g.jump_camera()
	root.size=Vector2i(2688,1242)
	g.fit_resolution()
	var grid=g.pixel.material.get_shader_parameter("grid")
	var lines=g.pixel.material.get_shader_parameter("lines")
	var scaled=g.coarse.size==Vector2i(grid) and grid.y==lines and absf(grid.x/grid.y-2688./1242.)<.01 and root.disable_3d and g.coarse.render_target_update_mode==SubViewport.UPDATE_ALWAYS and g.coarse.sheet.visible
	test(scaled and root.scaling_3d_scale==1.,"3D is drawn at the resolution of the picture, and only there")
	root.size=Vector2i(896,414)
	g.fit_resolution()
	g.on_action("home")
	test(not g.walker.active and not g.walker.visible and g.coarse.sheet.visible and h.mode=="home","clean return home")
	test(g.stage.on and g.stage.at.distance_to(g.sim.p)<30. and absf(L.road_at(g.sim.p)[0])<4.,"the menu stands by a road below the mast")
	var Sounds=preload("res://world/ambience.gd")
	test(Sounds.BEDS.values().all(func(s):return s.loop and s.get_length()>8.) and g.ambience.beds.size()==Sounds.BEDS.size(),"every bed of the ambience is a long loop")
	test(Sounds.CALLS.values().all(func(c):return c[0].all(func(s):return not s.loop and s.get_length()>.8)),"and every call plays once")
	test(ProjectSettings.get_setting("display/window/handheld/orientation")==2,"opposite landscape")

# Doughnuts on an open field.
# Hills and valleys, fields with borders of their own, and the grass on them.
func ground_tests():
	var steep=0
	var level=0
	var span=[]
	for i in 24:
		var o=Vector2(3000+i*1370.,-9000+(i*7919)%17000)
		var low=INF
		var high=-INF
		for x in 9:
			for y in 9:
				var h=L.y(o+Vector2(x,y)*70.)
				low=minf(low,h)
				high=maxf(high,h)
		span.append(high-low)
		if high-low>30.:steep+=1
		if high-low<14.:level+=1
	print("Relief per half kilometre ",span.map(func(v):return roundi(v)))
	test(steep>=5 and level>=1,"hill country and plains, not the same everywhere")
	var crops={}
	var edges=0
	for i in 60:
		for j in 60:
			var plot=L.plot(Vector2(i,j)*23.)
			crops[int(plot[0])]=true
			if plot[1]<2.:edges+=1
	test(crops.size()==5 and edges>60 and edges<1100,"five sorts of field with borders between them")
	var meadow=spot(func(q):
		var s=L.sample(q)
		return s[5]<.1 and s[3]<.2 and s[6]<.2 and s[4]<.1 and absf(s[7])>60. and s[1]>60. and s[2]<250. and L.slope(q).length()<.2,Vector2(400,900),60.,120)
	test(meadow!=Vector2.INF,"a meadow away from every road")
	if meadow==Vector2.INF:return
	var one=Chunk.new().build(Vector2i((meadow/Chunk.SIZE).floor()))
	var two=Chunk.new().build(one.key)
	var n=one.meadow.size()/Meadow.STRIDE
	test(n>900 and n<2500 and one.meadow==two.meadow,"a thick sward, the same every time")
	var road=L.road_spot(Vector2.ZERO)[0]
	var by=Chunk.new().build(Vector2i((road/Chunk.SIZE).floor()))
	var clear=true
	for k in by.meadow.size()/Meadow.STRIDE:
		var q=Vector2(by.meadow[k*Meadow.STRIDE+3],by.meadow[k*Meadow.STRIDE+11])
		if q.x<by.key.x*Chunk.SIZE-1.:q+=Vector2(by.key)*Chunk.SIZE
		if L.dist(q)<0. or absf(L.road_at(q)[0])<2.4 and by.meadow[k*Meadow.STRIDE+5]>.5:clear=false
	test(clear,"none in the water, and only low grass on the roads")

func dust_tests(g):
	g.on_action("free")
	var field=Vector2.INF
	var q0=g.sim.p
	for tries in 30:
		var q=spot(func(q):var s=L.sample(q);return maxf(s[5],s[6])>.7 and L.ground_kind(q)==L.GRASS and L.slope(q).length()<.05 and L.dist(q)>40. and L.alpine(q)<.01,q0,20.,120)
		if q==Vector2.INF:break
		teleport(g,q)
		if g.scene.obstacles.all(func(s):return Vector2(s.x,s.y).distance_to(q)>22.):
			field=q
			break
		q0=q+Vector2(120,-80)
	test(field!=Vector2.INF,"an open field for doughnuts")
	if field==Vector2.INF:return
	var h=g.hud
	h.fingers={0:"gas",1:"right"}
	h.read()
	for i in 1680:
		g._physics_process(dt)
		if i%4==0:g.dust.draw_puffs()
	h.fingers={}
	h.read()
	print("Doughnuts: puffs ",g.dust.made," marks ",g.dust.mark_count," distance ",snappedf(g.distance,1.)," best drift ",snappedf(g.best,.1)," damage ",g.sim.damage)
	test(g.dust.made>300 and g.dust.mark_count>300,"tyre and dust emission")
	# The grass he drove over lies flat, and stands up again in time.
	var flat=[]
	for x in range(-60,61):
		for y in range(-60,61):
			var q=g.sim.p+Vector2(x,y)*.4
			if g.sim.pack.packed_at(q)>.3:flat.append(q)
	var pressed=flat.reduce(func(sum,q):return sum+g.sim.pack.packed_at(q),0.)
	g.sim.pack.fill(.2,1.)
	var after=flat.reduce(func(sum,q):return sum+g.sim.pack.packed_at(q),0.)
	test(flat.size()>40 and after<pressed*.9,"wheels lay the grass flat, and it rises again")
	test(g.dust.clouds.size()<=g.dust.MAX_PUFF and g.dust.retired.size()<=54,"bounded particle and trail counts")
	test(not g.dust.retired.is_empty() and g.dust.retired.all(func(m):return m.mesh.get_surface_count()==1),"one draw call per trail stretch")
	test(g.distance>100 and g.best>5.,"drift and distance tracking")
	g.restart()
	test(g.dust.retired.is_empty() and g.dust.clouds.is_empty() and g.distance==0,"clean reset")
	light_load(g)

func impact_tests(g):
	var f=g.fx
	f.reset()
	f.collide(2.5,0.,"solid")
	test(f.last_event==["panel"],"minor bump uses single recorded panel impact")
	f.collide(2.8,0.,"solid")
	test(f.impacts==1,"chatter suppressed")
	f.collide(17.,1.,"pole")
	test(f.window_broken and "wood" in f.last_event and "buckling" in f.last_event and f.pending.size()==4,"pole break with crunch and delayed glass")
	f.tick(.6)
	f.collide(18.,1.,"house")
	test("shards" not in f.last_event and "crush" not in f.last_event and "wood" in f.last_event,"broken glass stays broken")
	f.tick(.6)
	f.collide(1.,9.,"solid")
	test(f.last_event==["grind"],"glancing contact uses metal friction")
	f.reset()
	test(not f.window_broken and f.pending.is_empty(),"reset cancels audio tails")

# The nearest settlement of village size or more, not a city, for which ok(node) holds.
func seek_town(ok:Callable,rings:=14)->Dictionary:
	for ring in rings:
		for i in range(-ring,ring+1):
			for j in range(-ring,ring+1):
				if maxi(absi(i),absi(j))!=ring:continue
				var n=L.node(i,j)
				if not n.is_empty() and n.size in [2,3] and ok.call(n):return n
	return {}

# Walks the escape roads until place(chunk, point, outward, edge) leaves wrecks behind:
# [chunk, point, outward].
func wreck_site(place:Callable)->Array:
	var out=[]
	seek_town(func(n):
		var id=Chunk.Identity.of(n)
		if id.edge.z<=0:return false
		var ground=null
		for e in L.edges_of(id.edge.x,id.edge.y):
			if e.id!=id.edge:continue
			var pts:PackedVector2Array=e.pts
			for k in pts.size()-1:
				var dir=(pts[k+1]-pts[k]).normalized()
				if dir.dot(Vector2.from_angle(id.escape))<0.:dir=-dir
				var steps=maxi(1,int(pts[k].distance_to(pts[k+1])/2.))
				for m in steps:
					var at=pts[k].lerp(pts[k+1],float(m)/steps)
					if L.nearest_node(at)!=n:continue
					var origin=(at/64.).floor()*64.
					if ground==null or ground.origin!=origin:
						ground=Chunk.new()
						ground.origin=origin
						ground.sample_grid()
					place.call(ground,at,dir,id.edge)
					if not ground.solids.is_empty():
						out.append_array([ground,at,dir])
						return true
		return false)
	return out

# Fixed seed 1453 regression sites. Every scene must add both geometry and
# physical obstacles. Compare the rebuilt batch, independent of the chunk RNG.
func aftermath_tests():
	var twice=[]
	var town=seek_town(func(n):
		var unique={}
		var layout=Chunk.Civic.layout(n)
		for lot in layout:
			var entry=layout[lot]
			if entry[1]!="scene":continue
			if unique.has(entry[0]):twice.append(entry[0])
			unique[entry[0]]=true
		return unique.has_all(["health","school","market"]) and Chunk.Identity.of(n).edge.z>0)
	test(twice.is_empty() and not town.is_empty(),"one emergency scene per service per town")
	if town.is_empty():return
	var id=Chunk.Identity.of(town)
	var p=town.p
	var direction=Chunk.Story.forward(town.angle,id.escape)
	test(cos(direction-id.escape)>=0. and id.edge.z>0,"evacuation follows a connected road")
	var chunk=Chunk.new()
	chunk.origin=(p/64.).floor()*64.
	chunk.sample_grid()
	for kind in ["school","market","health","wedding","train","camp","picnic","frame"]:
		var k=chunk.shadow.verts.size()
		var n=chunk.solids.size()
		Chunk.Story.new(chunk,p,direction).yard(kind)
		var mesh=chunk.shadow.verts.slice(k)
		var discs=chunk.solids.slice(n)
		Chunk.Story.new(chunk,p,direction).yard(kind)
		test(mesh.size()>0 and discs.size()>0 and mesh==chunk.shadow.verts.slice(k+mesh.size()) and discs==chunk.solids.slice(n+discs.size()),"persistent geometry and collision for "+kind)
	var panic=L.nearest_node(Vector2(5191,2430))
	var count=chunk.solids.size()
	Chunk.Story.curb(chunk,panic,{"p":panic.p,"plan":"apartments"},p,0.,.1)
	test(chunk.solids.size()>count,"abandoned family car and luggage")
	var filled=seek_town(func(n):
		var sites=Chunk.Station.sites(n)
		var before=chunk.solids.size()
		if not sites.is_empty():Chunk.Story.fuel(chunk,n,sites[0],0.)
		return chunk.solids.size()>before)
	test(not filled.is_empty(),"queue on the selected fuel forecourt")
	var jam=wreck_site(func(c,at,dir,edge):Chunk.Story.jam(c,at,dir,edge))
	var clear=not jam.is_empty() and jam[0].solids.size()==15
	if clear:
		for disc in jam[0].solids:
			if jam[2].cross(Vector2(disc.x,disc.y)-jam[1])<=disc.z:clear=false
	test(clear,"three outbound wrecks leave opposing lane clear")
	var camp_town=seek_town(func(n):return not Chunk.Story.camp(n,Chunk.Estate.site(n),Chunk.Cemetery.site(n),Chunk.Station.sites(n)).is_empty())
	if camp_town.is_empty():
		test(false,"camp beside the exit road")
		return
	var camp=Chunk.Story.camp(camp_town,Chunk.Estate.site(camp_town),Chunk.Cemetery.site(camp_town),Chunk.Station.sites(camp_town))
	test(not camp.is_empty() and cos(camp[1]-Chunk.Identity.of(camp_town).escape)>.5 and absf(L.road_at(camp[0])[0])>8.,"camp beside the exit road")

func rural_tests():
	var c=Chunk.new()
	for k in [Vector2i(1,2),Vector2i(-7,5),Vector2i(1,5),Vector2i(-9,5)]:
		c=Chunk.new()
		c.key=k
		c.origin=Vector2(k)*Chunk.SIZE
		c.sample_grid()
		c.stations()
		var field=Chunk.Rural.field(c)
		test(not field.is_empty() and field==Chunk.Rural.field(c),"deterministic rural parcel "+str(k))
		if field.is_empty():continue
		var count=c.solids.size()
		var start=c.shadow.verts.size()
		Chunk.Rural.plant(c,field)
		var bounded=true
		for v in c.shadow.verts.slice(start):
			if not c.inside(Vector2(v.x,v.z)):bounded=false
		for disc in c.solids.slice(count):
			var q=Vector2(disc.x,disc.y)
			if not c.inside(q) or L.dist(q)<2. or absf(L.road_at(q)[0])<8.:bounded=false
		test(bounded and c.solids.size()>count and c.shadow.verts.size()>start,"farm solids clear roads, water and tile edges "+field[2])
		if field[2]=="wheat":
			var lane=true
			for disc in c.solids.slice(count):
				var delta=(Vector2(disc.x,disc.y)-field[0]).rotated(-field[1])
				if absf(delta.x-5.)<1.3+disc.z:lane=false
			test(lane,"wheat tracks stay driveable")
	for kind in ["pen","vine","coop","garage"]:
		var count=c.solids.size()
		var start=c.shadow.verts.size()
		var mid=c.origin+Vector2.ONE*32.
		Chunk.Rural.new(c,mid,.84).court(kind)
		var valid=true
		for disc in c.solids.slice(count):
			var v=(Vector2(disc.x,disc.y)-mid).rotated(-.84).abs()
			if maxf(v.x,v.y)+disc.z>6.45:valid=false
		test(valid and c.solids.size()>count and c.shadow.verts.size()>start,"court footprint and collision "+kind)

func fleet_tests():
	var c=Chunk.new()
	c.origin=Vector2(64,128)
	c.sample_grid()
	var p=c.origin+Vector2.ONE*32.
	for kind in Chunk.Fleet.SIZE:
		var n=c.solids.size()
		var k=c.shadow.verts.size()
		Chunk.Fleet.new(c,p,.68).build(kind)
		var verts=c.shadow.verts.slice(k)
		var discs=c.solids.slice(n)
		var valid=not discs.is_empty() and not verts.is_empty()
		for v in verts:
			if not v.is_finite() or Vector2(v.x,v.z).distance_to(p)>8.:valid=false
		for d in discs:
			var q=Vector2(d.x,d.y)
			var close=false
			for v in verts:
				if Vector2(v.x,v.z).distance_to(q)<d.z+1.:
					close=true
					break
			if d.z<=0. or not close:valid=false
		Chunk.Fleet.new(c,p,.68).build(kind)
		test(valid and verts==c.shadow.verts.slice(k+verts.size()) and discs==c.solids.slice(n+discs.size()),"stable vehicle geometry and footprint "+kind)
	var found=wreck_site(func(k,at,dir,edge):Chunk.Fleet.queue(k,at,dir,edge))
	test(not found.is_empty(),"a jam on the way out of some town")
	if found.is_empty():return
	var jam=found[0]
	var at=found[1]
	var dir=found[2]
	var clear=jam.solids.size()>=20
	for d in jam.solids:
		if dir.cross(Vector2(d.x,d.y)-at)<=d.z:clear=false
	test(clear,"exit traffic remains on one side of a real road")
	var count=jam.solids.size()
	Chunk.Fleet.queue(jam,at,dir,Vector3i(0,0,0))
	test(count==jam.solids.size(),"unrelated routes never inherit the queue")

# A climate with its weather set by hand, at noon in summer; weather.gd only reads fields.
func still(air:float,storm:=0.,severe:=0.):
	var c=Climate.new()
	c.time=4.5
	c.refresh()
	c.air=air
	c.storm=storm
	c.severe=severe
	c.omen=0.
	return c

# An hour of some weather: [flashes, waits between them, all flashes].
func hour_of(w,storm:float,air:float,severe:float,omen:float)->Array:
	var c=still(air,storm,severe)
	c.omen=omen
	w.reset()
	var waits=[]
	var all=[]
	var since=0.
	var had=w.sky.count
	for i in 7200:
		w.tick(.5,c,225.,.3)
		since+=.5
		if w.sky.count!=had:
			had=w.sky.count
			waits.append(since)
			since=0.
			all.append(w.sky.now)
	return [all.size(),waits,all]

func lightning_tests(w,c):
	var Sky=preload("res://world/lightning.gd")
	var f={"kind":"ground","far":1715.,"side":0.,"seed":3,"p":Vector2.INF}
	c.storm=.2
	w.sky.clear()
	w.sky.flash(f)
	test(w.sky.light>0. and absf(w.sky.claps[0][0]-5.)<.01,"thunder needs five seconds for 1715 metres")
	var at=[]
	for i in 120:
		w.tick(.1,c,225.,.3)
		for h in w.sky.heard:at.append((i+1)*.1)
	test(at.size()==1 and absf(at[0]-5.)<.11 and w.sky.light==0.,"and is heard once, long after the light: %s"%[at])
	var severe=hour_of(w,1.,18.,1.,0.)
	var shower=hour_of(w,1.,18.,0.,0.)
	var drizzle=hour_of(w,.4,18.,0.,0.)
	var coming=hour_of(w,.1,18.,0.,1.)
	var blizzard=hour_of(w,1.,-9.,1.,0.)
	var snow=hour_of(w,1.,-6.,0.,0.)
	print("Flashes an hour: severe %d, heavy rain %d, drizzle %d, before a storm %d, blizzard %d, snow %d"%[severe[0],shower[0],drizzle[0],coming[0],blizzard[0],snow[0]])
	test(severe[0]>45 and severe[0]<110 and shower[0]>8 and shower[0]<35,"lightning stays rare, a severe storm has more of it than heavy rain")
	test(drizzle[0]==0 and snow[0]==0 and blizzard[0]<20,"none in light rain or quiet snow, hardly any in a blizzard")
	var kinds={}
	var fars=[]
	var seeds={}
	for q in severe[2]:
		kinds[q.kind]=kinds.get(q.kind,0)+1
		fars.append(q.far)
		seeds[q.seed]=true
	test(kinds.get("near",0)>2 and kinds.near<severe[0]*.35 and kinds.get("cloud",0)>5 and kinds.get("ground",0)>5,"few come down close by, most light up the clouds or strike far off: %s"%[kinds])
	test(fars.max()-fars.min()>3000. and severe[1].max()>severe[1].min()*4. and seeds.size()==severe[0],"distance, wait and shape differ every time")
	test(coming[2].all(func(q):return q.far>3000.),"a storm still on its way only flickers on the horizon")
	# Light: at once, a few strokes, never a strobe; a far one is weaker.
	var peaks=0
	var steady=true
	for q in severe[2]:
		peaks=maxi(peaks,q.strokes.size())
		steady=steady and Sky.glare(q,1.6)<.02
	test(peaks<=3 and steady,"at most three strokes to a flash, dark again within a second and a half")
	var near=severe[2].filter(func(q):return q.kind=="near")[0]
	var dim=coming[2][0]
	test(near.power>dim.power*4.,"what strikes close by lights the land far more")
	# The drawn channel.
	var Bolt=preload("res://world/bolt.gd")
	var one=Bolt.shape(Vector3.ZERO,11)
	var two=Bolt.shape(Vector3.ZERO,12)
	var foot=one[0][0][one[0][0].size()-1]
	var low=1e9
	for i in range(1,one.size()):
		for v in one[i][0]:low=minf(low,v.y)
	test(foot==Vector3.ZERO and one.size()>3 and low>-.5 and (one.size()!=two.size() or one[0][0][20].distance_to(two[0][0][20])>1.),"every bolt has a shape of its own, reaches the ground, its branches do not")
	# What is played.
	var Sound=preload("res://world/skysound.gd")
	var dice=RandomNumberGenerator.new()
	dice.seed=4
	var close=Sound.clap(20.,dice)
	var away=Sound.clap(5000.,dice)
	test(close[0][0]=="near" and close[0][1]>.9 and away[0][0]=="far" and away[0][1]<.35 and away[0][2]<close[0][2]*.1,"near it cracks, far away it only rumbles dully")

# What rain, snow and wind sound like: by strength, by place and under a roof.
func sky_mix_tests():
	var A=preload("res://world/skysound.gd")
	var e={"woods":0.,"marsh":0.,"mountain":0.,"height":9.,"water":0.,"town":0.,"paved":0.,"season":0,"air":16.,
		"rain":0.,"snow":0.,"severe":0.,"gust":0.,"wind":.4,"car":0.,"roof":0.,"tin":false,"drafty":false}
	var of=func(change:Dictionary)->Dictionary:
		var c=e.duplicate()
		c.merge(change,true)
		return A.mix(c)
	var loud=func(m:Dictionary)->String:
		var best=""
		for key in m:
			if best=="" or m[key]>m[best]:best=key
		return best
	var wet=["soft","hard","soil","leaves","water","car","glass","tin","house"]
	var calm=of.call({})
	test(wet.all(func(k):return calm[k]==0.) and calm.hush==0. and calm.blizzard==0. and calm.gale==0.,"no rain, snow or storm is heard in fair weather")
	# Five kinds of weather, each led by a voice of its own.
	var lead=[loud.call(of.call({"rain":.25})),loud.call(of.call({"rain":1.,"gust":.7,"paved":1.,"town":.3})),loud.call(of.call({"snow":.6,"air":-3.})),
		loud.call(of.call({"snow":1.,"severe":1.,"gust":1.4,"air":-6.})),loud.call(of.call({"rain":.5,"severe":1.,"gust":1.6,"wind":1.2}))]
	test(lead==["soft","hard","hush","blizzard","gale"],"light rain, downpour, snow, blizzard and storm each have their own voice: %s"%[lead])
	# The ground answers.
	var field=of.call({"rain":.9})
	var forest=of.call({"rain":.9,"woods":1.})
	var street=of.call({"rain":.9,"town":1.,"paved":1.})
	var shore=of.call({"rain":.9,"water":1.})
	test(loud.call(forest)=="leaves" and forest.soil<.01 and field.leaves==0. and field.soil>.4 and street.soil==0. and street.hard>field.hard*1.8 and shore.water>.35 and field.water==0.,"rain falls on leaves, on soil, on asphalt and on water")
	test(of.call({"rain":.9,"woods":1.,"season":2}).leaves<.05,"bare trees have no leaves for it to drum on")
	# Wind.
	var breeze=of.call({"gust":.15})
	var blow=of.call({"gust":1.2,"wind":1.})
	var trees=of.call({"gust":1.2,"wind":1.,"woods":1.})
	var town=of.call({"gust":1.2,"wind":1.,"town":1.})
	test(blow.open>breeze.open*4. and trees.trees>trees.open*3. and town.town>town.open*3. and blow.trees==0. and blow.town==0.,"wind grows with its strength and has another voice in the open, in trees and between houses")
	test(of.call({"gust":.4,"mountain":1.,"height":110.}).open>of.call({"gust":.4}).open*1.5,"and more of it on the heights")
	# Shelter.
	var car=of.call({"rain":.9,"car":1.,"gust":.8})
	var tiles=of.call({"rain":.9,"roof":1.})
	var iron=of.call({"rain":.9,"roof":1.,"tin":true})
	test(car.car>.5 and car.glass>.25 and field.car==0. and field.glass==0. and tiles.house>.35 and iron.tin>.5 and iron.house<tiles.house*.4 and tiles.tin==0.,"on the car's roof and glass, on tiles, on sheet iron")
	test(of.call({"gust":1.2,"roof":1.,"drafty":true}).inside>of.call({"gust":1.2,"roof":1.}).inside*1.5 and blow.inside==0.,"wind whistles in through an open house")
	# Never too much at once, wherever.
	var worst=0.
	var most=0
	for rain in [0.,.3,1.]:
		for snow in [0.,1.-rain]:
			for severe in [0.,1.]:
				for woods in [0.,.5,1.]:
					for paved in [0.,1.]:
						for shell in [[0.,0.],[1.,0.],[0.,1.]]:
							var m=of.call({"rain":rain,"snow":snow,"severe":severe,"gust":.7+.9*severe,"wind":1.,"woods":woods,"paved":paved,"town":paved,"water":paved,"car":shell[0],"roof":shell[1]})
							var power=0.
							var n=0
							for key in m:
								var v=m[key]*(1. if key in A.WITHIN else A.through(shell[0],shell[1]))
								power+=v*v
								n+=int(v>A.SILENT)
							worst=maxf(worst,sqrt(power))
							most=maxi(most,n)
	print("Weather beds: loudest together %.2f, most at once %d"%[worst,most])
	test(worst<=A.TOP+.001 and most<=12,"they never add up to a roar that would distort")

# In the game: stepping into the car shuts the rain out and brings it onto the roof.
func shelter_sounds(g):
	var s=g.skysound
	g.on_action("free")
	g.climate.forced=[1.,1.,.0,0.]
	g.set_date(4.5)
	g.climate.refresh()
	g.weather.reset(g.climate)
	for i in 10:g.weather.tick(.1,g.climate,0.,.3)
	g.sim.v=Vector2.ZERO
	for i in 120:s.tick(.05,g)
	var car=s.level.duplicate()
	var shut=s.shut
	var cut=s.dull.cutoff_hz
	g.on_action("leave")
	var walks=g.walker.active
	for i in 120:s.tick(.05,g)
	test(walks and car.car>.3 and s.level.car<.01 and shut>.75 and s.shut<.01 and cut<4000. and s.dull.cutoff_hz>14000.,"in the car the rain drums on the roof and outside is dull; out of it, open")
	var steps=0.
	var had=s.level.duplicate()
	g.climate.forced=[.0,.2,0.,0.]
	g.climate.refresh()
	g.weather.tick(.1,g.climate,0.,.3)
	for i in 60:
		s.tick(1./60.,g)
		for key in had:steps=maxf(steps,absf(s.level[key]-had[key]))
		had=s.level.duplicate()
	test(steps<.04,"weather fades over, it never jumps: %.3f"%steps)
	test(AudioServer.get_bus_send(AudioServer.get_bus_index("KiyiCall0"))==&"KiyiOutside" and g.ambience.beds.leaves.bus==&"KiyiOutside" and s.beds.car.bus==&"Master","birds, leaves and sea go through the same walls, drops on the roof do not")
	g.climate.forced=[]

# A bolt in view: where it lands, the light and the shadows, and that all goes back after.
func near_strike(g):
	g.on_action("free")
	g.climate.forced=[1.,1.,1.,0.]
	g.set_date(4.)
	g.climate.refresh()
	g.weather.reset(g.climate)
	g.paint()
	var night=g.scene.coast.get_shader_parameter("daylight")
	var none=g.light.shadow_caster_mask
	var ok=true
	for k in 12:
		var f={"kind":"near","far":20.,"side":0.,"seed":100+k,"p":Vector2.INF}
		g.weather.sky.flash(f)
		g.storm_light(0.,g.here())
		var d=f.p.distance_to(g.here())
		ok=ok and d>5. and d<g.camera.size*1.6 and g.bolt.visible
	test(ok,"a near bolt comes down in view and never on him")
	g.paint()
	var flare=g.scene.coast.get_shader_parameter("daylight")
	test(night.z<.1 and flare.z>.9 and none==0 and g.light.shadow_caster_mask!=0 and g.sun_from.is_equal_approx(g.weather.sky.way()),"for a moment the night is lit and the shadows fall away from it")
	for i in 20:g.weather.sky.tick(.1,still(15.,.1),0.,0.)
	g.paint()
	test(not g.bolt.visible and g.scene.coast.get_shader_parameter("daylight").is_equal_approx(night) and g.light.shadow_caster_mask==0,"then it is dark again")
	g.skysound.said.clear()
	g.skysound.thunder({"far":30.},1.,0.)
	var open=g.skysound.said[0]
	g.skysound.said.clear()
	g.skysound.thunder({"far":30.},.4,0.)
	test(g.skysound.said[0][2]<open[2]*.5 and g.skysound.said[0][3]<open[3]*.4 and g.skysound.said[0][1]!=open[1],"indoors it is softer and duller, and never the same clap twice running")
	g.split=[]
	g.climate.forced=[]

# The next severe storm that is thunder and rain.
func thunder(from:float)->float:
	var t=Climate.next_wild(from)
	while Climate.kind_of(floori(t/4.))!=Climate.STORM:t=Climate.next_wild(t)
	return t

func atmosphere_tests(g):
	var w=preload("res://world/weather.gd").new()
	var c=still(15.,1.)
	lightning_tests(w,c)
	c=still(15.,1.)
	w=preload("res://world/weather.gd").new()
	for i in 300:w.tick(.1,c,225.,.3)
	test(w.rain==1. and w.wetness>.98,"warm rain soaks the road")
	c.air=1.05
	w.tick(.1,c,225.,.3)
	test(absf(w.rain-.5)<.02 and is_equal_approx(w.rain+w.snowfall,1.),"mixed precipitation shares the same front")
	c.air=-5.
	w.tick(.1,c,225.,.3)
	test(w.rain==0. and w.snowfall==1. and w.wetness>.9,"snow suppresses rain without instant drying")
	c.storm=0.
	c.air=20.
	for i in 900:w.tick(.1,c,225.,0.)
	test(w.wetness==0. and w.mist==0.,"dry air clears puddles and fog")
	c.time=4.25
	c.sun=.06
	c.air=9.
	for i in 200:w.tick(.1,c,225.,0.)
	var parched=w.mist
	for i in 200:w.tick(.1,c,225.,1.)
	test(parched==0. and w.mist>.6,"humid sunrise produces mist even without a storm")
	w.follow(Vector2(8200,-45000),13.)
	w.follow(Vector2(8200,-45000),27.)
	test(w.travel==Vector2.ZERO,"changing zoom alone cannot move precipitation")
	w.reset()
	test(w.wetness==0. and w.mist==0. and w.sky.claps.is_empty() and w.rain==0. and w.blind==0.,"new game clears weather effects")
	var once=true
	for set in [g.skysound.NEAR,g.skysound.MIDDLE,g.skysound.FAR]:
		for s in set:once=once and not s.loop and s.get_length()>5.
	test(once,"every clap of thunder is a recording that plays once")
	test(g.skysound.BEDS.values().all(func(s):return s.loop and s.get_length()>12.) and g.skysound.beds.size()==19,"nineteen beds of rain, hail, snow and wind, each a long loop")
	shelter_sounds(g)
	near_strike(g)
	g.on_action("free")
	g.aim=L.xyz(Vector2(6326.122,-3003.68))
	g.set_date(thunder(8.)+.05)
	g.weather.reset(g.climate)
	for i in 60:g.advance(.1)
	g.paint()
	test(g.hud.rain_count()>0 and g.hud.rain_count()<=g.hud.RAIN_PER_LAYER*1.7 and g.fog.visible and g.scene.coast.get_shader_parameter("wetness")>.4,"rain rendering and wet road follow local weather")
	g.hud.mode="foot"
	test(g.hud.rain_count()>0,"rain on foot")
	g.on_action("home")
	test(g.climate.severe==0. and g.climate.forced==g.stage.sky() and g.weather.sky.claps.is_empty(),"the menu has a shower of its own, and none of the thunder")
	g.kept_time=.35

# --- Severe storms --------------------------------------------------------------------

# Vertices a chunk's merged mesh would draw for one of its trees.
func drawn(data:Dictionary,tree:Array)->PackedVector3Array:
	var all=PackedVector3Array()
	for piece in data.pieces:
		if piece[1]:all.append_array(piece[0][Mesh.ARRAY_VERTEX])
	return all.slice(tree[1],tree[1]+tree[2])

func storm_tests(g,h):
	var c=g.climate
	var w=g.weather
	var s=g.scene
	var fall=s.windfall
	g.on_action("free")
	var start=thunder(8.)
	g.set_date(start-.012)
	w.reset(c)
	var warned=false
	for i in 100:
		g.advance(.1)
		if h.status()[0]=="FIRTINA YAKLAŞIYOR":warned=true
	test(warned and c.omen>.8 and w.shove==Vector2.ZERO and w.gust>.1 and w.blind==0.,"gusts and a warning come before a severe storm, nothing pushes yet")
	g.set_date(start+.06)
	w.reset(c)
	var hardest=0.
	for i in 300:
		g.advance(.1)
		hardest=maxf(hardest,w.shove.length())
	g.paint()
	test(hardest>.8 and hardest<=1.15 and w.blind>.35 and g.fog.visible and g.sim.gale.dot(c.gale)>.5,"a severe storm blows hard and shuts the view")
	# Two cars roll over the same field, one of them in the storm; a third is parked in it.
	var field=kind_spot(L.GRASS)
	var side=[]
	for blow in [0.,27.,27.]:
		var car=Handling.new()
		car.reset(field,0.)
		if side.size()<2:car.v=Vector2(0,-14.)
		car.gale=Vector2(blow,0)
		for i in 240:car.step(dt,.4 if side.size()<2 else 0.,0.,false)
		side.append(car.p.x-field.x)
	print("Two seconds across a storm: ",side.map(func(x):return snappedf(x,.01))," m sideways")
	test(side[1]-side[0]>.4 and side[1]-side[0]<3. and absf(side[2])<.02,"a storm pushes a moving car; a parked one stays")
	# On foot: with the wind, against it, and in deep snow.
	teleport(g,field)
	g.change_seat(false)
	var a=g.walker
	var walked=[]
	for step in [[1.,0.],[-1.,0.],[1.,60.]]:
		w.shove=Vector2.RIGHT if step[1]==0. else Vector2.ZERO
		c.depth.fill(step[1])
		a.hero.p=a.safe(field+Vector2(6,0))
		a.tread=0.
		var from=a.hero.p
		var stick=(Vector2.RIGHT*step[0]).rotated(a.YAW)
		for i in 60:a.step(dt,g,stick)
		a.hero.p=from
		a.velocity=Vector2.RIGHT*step[0]*a.RUN
		for i in 60:a.step(dt,g,stick)
		walked.append((a.hero.p-from).dot(Vector2.RIGHT*step[0]))
	# Every ground has its own steps.
	var Tread=load("res://drive/tread.gd")
	var under=[Tread.ground(field,g)]
	c.depth.fill(0.)
	var damp=w.wetness
	w.wetness=0.
	var spots={"sand":func(q):return L.ground_kind(q)==L.SAND and L.dist(q)>3. and absf(L.road_at(q)[0])>9.,
		"gravel":func(q):var r=L.road_at(q);return absf(r[0])<2. and int(r[1])==L.GRAVEL and not L.on_bridge(q),
		"hard":func(q):var r=L.road_at(q);return absf(r[0])<2. and int(r[1])==L.PAVING,
		"leaf":func(q):return L.sample(q)[3]>.6 and L.ground_kind(q)==L.GRASS and L.dist(q)>5.}
	for kind in spots:
		var q=L.find(field,24.,60,spots[kind])
		under.append(Tread.ground(q,g) if q!=Vector2.INF else "none of "+kind)
	w.wetness=damp
	test(under==["snow"]+spots.keys() and Tread.bank().size()==Tread.LOUD.size()*Tread.TAKES,"snow, sand, gravel, asphalt and leaves each sound their own way %s"%str(under))
	c.jump(c.time)
	print("Half a second on foot: with the wind, against it, in 60 cm of snow ",walked.map(func(x):return snappedf(x,.01)))
	test(walked[0]>walked[1]*2. and walked[1]>.4 and walked[2]<1.6 and walked[2]>.8,"wind and deep snow slow the walker, never to a stop")
	# A marsh holds on to the boots; frozen hard it carries.
	var mire=L.find(field,24.,260,func(q):return L.bog(q)>.95 and L.dist(q)>1. and L.slope(q).length()<.05 and L.bog(q+Vector2(3,0))>.95 and absf(L.road_at(q)[0])>12.)
	var strode=[]
	for cold in [225.,900.]:
		a.hero.p=mire
		a.gathered=Vector2(1e9,1e9)
		a.velocity=Vector2.ZERO
		a.tread=0.
		a.pace=1.
		g.felt_chill=cold
		var was=a.hero.p
		for i in 90:a.step(dt,g,Vector2.RIGHT.rotated(a.YAW))
		strode.append(a.hero.p.distance_to(was))
	print("Three quarters of a second in the marsh, and frozen: ",strode.map(func(x):return snappedf(x,.01)))
	test(mire!=Vector2.INF and strode[0]<strode[1]*.88 and strode[0]>strode[1]*.4,"a marsh slows the walker")
	g.change_seat(true)
	# One tree comes down in the forest.
	var forest=spot(func(q):return L.sample(q)[3]>.85 and L.alpine(q)<.01 and L.dist(q)>12. and L.dist(q)<26.,Vector2.ZERO,30.,120)
	teleport(g,forest)
	s.finish()
	fall.today=c.time
	var choice=[]
	for i in 40:
		if choice.is_empty() or s.chunks[choice[0]].trees[choice[1]][3]<5.:choice=fall.pick(forest,Vector2(.8,.6),[forest])
	test(not choice.is_empty(),"a storm finds a tree to break")
	if choice.is_empty():return
	var key=choice[0]
	var dir=choice[2]
	var tree=s.chunks[key].trees[choice[1]]
	test(fall.gap(forest,tree[0],tree[0]+dir*tree[3])>=3.6,"it would not fall on the player")
	var data=s.generate(key)
	var whole=drawn(data,tree)
	var parts=fall.model(tree)
	var pivot=L.xyz(tree[0],fall.BREAK)
	var twin=whole.size()==tree[2] and tree[2]>40
	for i in whole.size():
		var v=parts[0].verts[i]+pivot
		if v.distance_to(Vector3(whole[i].x,maxf(whole[i].y,pivot.y),whole[i].z))>.002:twin=false
	test(twin,"the broken tree is the tree that stood there")
	var before=s.chunks[key].solids.size()
	fall.bring_down(key,choice[1],dir)
	var middle=tree[0]+dir*tree[3]*.4
	var lies=func():return s.solids_near(middle,.8).any(func(o):return is_equal_approx(o.z,.22))
	var landed=0
	var calm=still(15.)
	for i in 900:
		for e in fall.tick(dt,calm,Vector2.ZERO,forest,[middle]):
			if e[0]=="land":landed+=1
	test(landed==1 and fall.falling.size()==1 and not lies.call(),"it lands once and is not solid while someone stands there")
	fall.tick(dt,calm,Vector2.ZERO,forest,[forest])
	var trunk=s.chunks[key].solids.size()-before
	test(fall.falling.is_empty() and trunk>2 and lies.call(),"the trunk then blocks the way")
	var driver=Handling.new()
	var cross=dir.orthogonal()
	driver.reset(middle-cross*7.,Vector2.UP.angle_to(cross))
	driver.surfaces=s.chunks[key].solids.slice(before)
	driver.v=cross*9.
	var bang=0.
	for i in 150:
		driver.step(dt,.3,0.,false)
		bang=maxf(bang,driver.hit)
	test(bang>1.,"a car hits the fallen trunk")
	# A tree that comes down on a car driven under it.
	g.sim.damage=0.
	g.crushed(g.sim.p+Vector2(8,3),g.sim.p+Vector2(8,-3))
	var spared=g.sim.damage
	g.crushed(g.sim.p+Vector2(-5,.4),g.sim.p+Vector2(4,.4))
	test(spared==0. and g.sim.damage>.1 and g.sim.damage<.3,"a tree hurts only the car it lands on")
	g.on_action("restart")
	# The chunk comes back with the tree still down.
	s.unload(key)
	test(s.solids_near(middle,.8).all(func(o):return not is_equal_approx(o.z,.22)),"the trunk leaves with its chunk")
	data=s.generate(key)
	s.apply(data)
	var root_point=L.xyz(tree[0])
	test(s.chunks[key].solids.size()==before+trunk and lies.call() and Array(drawn(data,tree)).all(func(v):return v==root_point),"the tree is still down when the chunk returns")
	# The snow mode has its own date and its own trees.
	var when=g.kept_time
	g.on_action("snow")
	var apart=fall.felled.is_empty() and g.climate.season()==2
	for i in 20:g.advance(.1)
	g.on_action("home")
	g.on_action("free")
	test(apart and g.kept_time==when and is_equal_approx(c.time,when) and fall.felled.has(key),"snow mode leaves the free drive's date and fallen trees alone")
	# Saved and read back.
	g.write_world()
	var file=ConfigFile.new()
	file.parse(g.config.encode_to_text())
	var mine=g.config
	var trees=g.kept_felled
	g.config=file
	g.kept_time=0.
	g.kept_felled={}
	g.read_world()
	test(is_equal_approx(g.kept_time,when) and g.kept_felled==trees and trees.has(key),"the date and the fallen trees are saved")
	g.config=ConfigFile.new()
	g.config.set_value("driver","season",2)
	g.config.set_value("driver","cycle",.25)
	g.read_world()
	test(is_equal_approx(g.kept_time,16.5) and g.kept_felled.is_empty(),"a save from an older build keeps its season and hour")
	g.config=mine
	g.kept_time=when
	g.kept_felled=trees
	# Eight days later another tree has grown.
	teleport(g,forest)
	s.finish()
	fall.today+=fall.REGROW+.5
	s.unload(key)
	s.apply(s.generate(key))
	test(s.chunks[key].solids.size()==before and not fall.felled.has(key),"another tree grows after eight days")
	# A storm left to itself breaks things, and never remembers more than its limit.
	g.set_date(start+.06)
	var events={}
	for i in 60*60*3:
		for e in fall.tick(1./60.,c,c.gale,forest,[forest]):events[e[0]]=events.get(e[0],0)+1
	print("Three minutes of storm in the forest: ",events)
	test(events.get("crack",0)>=8 and events.get("crack",0)<=30 and events.get("land",0)>=events.crack-2,"a severe storm brings trees down one at a time")
	for i in 260:fall.felled[Vector2i(9000+i,0)]={0:[0.,c.time]}
	fall.trim()
	var count=0
	for k in fall.felled:count+=fall.felled[k].size()
	test(count<=fall.LIMIT,"old fallen trees are forgotten beyond the limit")
	fall.felled.clear()
	s.unload_all(s.chunks.keys())
	# Skipping ahead from the pause screen.
	g.on_action("restart")
	g.on_action("pause")
	var t=c.time
	touch(h,3,h.skip_rect(0).get_center(),true)
	touch(h,3,Vector2.ZERO,false)
	var later=c.time-t
	touch(h,3,h.skip_rect(1).get_center(),true)
	touch(h,3,Vector2.ZERO,false)
	var next=c.season()==(Climate.season_of(t+.25)+1)%4 and is_equal_approx(fposmod(c.time,1.),fposmod(t+.25,1.))
	touch(h,3,h.skip_rect(2).get_center(),true)
	touch(h,3,Vector2.ZERO,false)
	test(is_equal_approx(later,.25) and next and c.omen>.3 and c.next_wild(c.time)-c.time<.04 and g.kept_time==c.time and g.paused,"the pause screen skips to later, to the next season and to the next storm")
	g.kept_time=.35
	g.kept_felled.clear()
	g.on_action("home")

# The body on its springs, the holes in the road, tyres and the wind.
# What the woods cost to draw: compact meshes, and shadows only where there are any.
func patch_tests():
	var seen={}
	var jumps=0
	for k in Chunk.winding.size():
		seen[Chunk.winding[k]]=true
		if k>0 and (Chunk.winding[k]-Chunk.winding[k-1]).length_squared()!=1:jumps+=1
	test(seen.size()==Chunk.CELLS*Chunk.CELLS and jumps==0,"every cell of a chunk once, neighbour after neighbour")
	var wood=spot(func(q):
		var s=L.sample(q)
		return s[3]>.95 and s[4]<.1 and s[9]<.1 and s[1]>120. and absf(s[7])>60.,Vector2.ZERO,64.,900)
	var world=load("res://world/world.gd").new()
	var data=world.generate(Vector2i((wood/Chunk.SIZE).floor()))
	var wide=0.
	var tris=0
	for piece in data.pieces:
		var box=AABB(piece[0][Mesh.ARRAY_VERTEX][0],Vector3.ZERO)
		for v in piece[0][Mesh.ARRAY_VERTEX]:box=box.expand(v)
		var n=piece[0][Mesh.ARRAY_VERTEX].size()
		wide+=box.size.x*box.size.z*n
		tris+=n
	wide=sqrt(wide/tris)
	print("Woods: ",tris/3," triangles in ",data.pieces.size()," pieces, ",snappedf(wide,.1)," m wide")
	test(data.pieces.size()>8 and wide<36.,"what is drawn at once in the woods stands close together")
	var blades=0
	for s in data.swards:
		blades+=s[0].size()
		test(s[1].size.x<36. and s[1].size.z<36.,"a square of grass")
	test(blades==data.meadow.size(),"no tuft is lost")

# Where roads meet the ground has no step, and no car is thrown up there.
func seam_tests():
	var Makes=load("res://drive/makes.gd")
	var most=0.
	var walked=0
	var starts=[]
	for i in range(-7,8):
		for j in range(-7,8):
			var out=L.trunks_of(i,j)+L.incoming(i,j)
			if out.size()<2:continue
			for e in out:
				var n=L.node(i,j)
				var first=e.pts[0].distance_to(n.p)<e.pts[-1].distance_to(n.p)
				var a=e.pts[0] if first else e.pts[-1]
				var b=e.pts[3] if first and e.pts.size()>4 else e.pts[maxi(0,e.pts.size()-4)]
				if L.shore_distance(a)<40. or L.shore_distance(b)<40.:continue
				# Across, between one road and the next.
				var way=a.direction_to(b)
				var last=NAN
				for k in range(-160,161):
					var q=b+way.orthogonal()*k*.1
					var h=L.y(q)
					if not is_nan(last) and absf(h-last)>.05 and L.shore_distance(q)>8.:
						# A bank is steep all the way down to the millimetre, a step is not. By the water it
						# may be the side of a bridge.
						var from=q-way.orthogonal()*.1
						var to=q
						for half in 7:
							var mid=(from+to)*.5
							if absf(L.y(mid)-L.y(from))>absf(L.y(to)-L.y(mid)):to=mid
							else:from=mid
						most=maxf(most,absf(L.y(to)-L.y(from)))
					last=h
					walked+=1
				starts.append([a-way*2.,b])
	print("Seams: ",walked," steps of 10 cm, highest ",snappedf(most,.001)," m; ",starts.size()," ways out")
	test(walked>8000 and most<.03,"no step in the ground where roads meet")
	var up=0.
	var high=0.
	var worst=""
	var runs=0
	for k in starts.size():
		if k%3!=0:continue
		for kind in Makes.KINDS:
			var sim=Handling.new()
			sim.make(kind)
			sim.surfaces=[]
			var way=starts[k][0].direction_to(starts[k][1])
			sim.reset(starts[k][0],way.angle()+PI*.5)
			sim.v=way*14.
			for i in 260:
				sim.step(1./120.,1. if sim.v.length()<14. else 0.,.35 if i>40 and i<130 and k%2==0 else 0.,false)
				if L.drive_dist(sim.p)<6. or L.slope(sim.p).length()>.4:break
				if sim.springs.rise>up:
					up=sim.springs.rise
					worst="%s at %s, way out %d, step %d, slope %.2f"%[kind,sim.p,k,i,L.slope(sim.p).length()]
				high=maxf(high,sim.air)
			runs+=1
	print("Through junctions at 50 km/h: ",runs," runs, up ",snappedf(up,.01)," m/s (",worst,"), highest ",snappedf(high,.01)," m off the ground")
	test(runs>40 and up<6. and high<.8,"no car of any kind is thrown up at a junction")

func spring_tests():
	var Makes=load("res://drive/makes.gd")
	var Surface=load("res://world/surface.gd")
	var Springs=load("res://drive/springs.gd")
	# Rough hills, all three cars: no wheel ever leaves its arch, nothing blows up.
	var hills=[]
	for k in 4:hills.append(spot(func(q):var s=L.slope(q).length();return s>.16+.05*k and s<.24+.05*k and L.dist(q)>40. and absf(L.road_at(q)[0])>20.,Vector2(900*k,-600*k),24.,120))
	var most=0.
	var least=0.
	var lean=0.
	for kind in Makes.KINDS:
		for h in hills:
			if h==Vector2.INF:continue
			var sim=Handling.new()
			sim.make(kind)
			sim.reset(h,h.x*.01)
			sim.surfaces=[]
			for i in 300:
				sim.step(1./120.,1.,.4*sin(i*.03),false)
				most=maxf(most,sim.springs.travel.max())
				least=minf(least,sim.springs.travel.min())
				lean=maxf(lean,absf(sim.springs.roll))
	print("Springs on rough hills: wheels %.3f m up, %.3f m down, %.0f degrees of lean"%[most,-least,rad_to_deg(lean)])
	test(most<=Springs.UP and least>=-Springs.DOWN and most>.03 and lean<1.05,"wheels stay in their arches on the roughest ground")
	# On the flat: it squats, dives and leans, and stands still afterwards.
	var flat=spot(func(q):return L.slope(q).length()<.02 and L.dist(q)>60. and absf(L.road_at(q)[0])>40. and L.ground_kind(q)==L.GRASS)
	var sim=Handling.new()
	sim.reset(flat,0.)
	sim.surfaces=[]
	var still=sim.springs.tilt
	for i in 60:sim.step(1./120.,1.,0.,false)
	var squat=sim.springs.tilt-still
	for i in 200:sim.step(1./120.,1.,0.,false)
	for i in 40:sim.step(1./120.,-1.,0.,false)
	var dive=sim.springs.tilt
	sim.reset(flat,0.)
	sim.v=Vector2(0,-15.)
	for i in 80:sim.step(1./120.,.6,1.,false)
	var out=sim.springs.roll
	test(squat>.008 and dive<-.01 and out>.02,"it squats under the throttle, dives under the brake and leans out of a bend")
	for i in 700:sim.step(1./120.,0.,0.,true)
	var before_=sim.springs.y
	for i in 60:sim.step(1./120.,0.,0.,false)
	test(absf(sim.springs.y-before_)<.002 and sim.v==Vector2.ZERO,"and comes to rest")
	# The heavy ones lean further.
	var leans={}
	for kind in ["coupe","van"]:
		var car=Handling.new()
		car.make(kind)
		car.reset(flat,0.)
		car.v=Vector2(0,-12.)
		var peak=0.
		for i in 90:
			car.step(1./120.,.5,.6,false)
			peak=maxf(peak,car.springs.roll-still*0.)
		leans[kind]=peak
	test(leans.van>leans.coupe*1.2,"a tall van leans more than a low coupe")
	# Holes: deterministic, on roads only, and felt.
	var holes=0
	var deep=0.
	for i in 40:
		for j in 40:
			var q=Surface.pit_of(Vector2i(i-20,j-20))
			if q.z>0.:
				holes+=1
				deep=maxf(deep,Surface.pit(Vector2(q.x,q.y)))
	test(holes>400 and holes<700 and deep>.05 and deep<.1 and Surface.pit_of(Vector2i(3,-7))==Surface.pit_of(Vector2i(3,-7)),"holes in the roads")
	var field=[999.,-1.,0.,0.,1.,0.,1.]
	test(absf(Surface.bump(Vector2(10,10),PackedFloat32Array(field)))<.04 and Surface.bump(Vector2(3,3),PackedFloat32Array([5.6,L.PAVING,0.,0.,1.,0.,1.]))>.08,"a kerb to climb, a rough field")
	# Tyres: a kerb at a crawl does nothing, taken fast it bursts one; then it limps.
	sim.reset(flat,0.)
	sim.wear(2,.4)
	var held_=sim.burst<0
	sim.wear(2,.7)
	test(held_ and sim.burst==2,"a tyre stands some knocks, not all")
	sim.reset(flat,0.)
	var clean=[]
	for flat_tyre in [0.,1.]:
		sim.reset(flat,0.)
		sim.flats=[flat_tyre,0.,0.,0.]
		for i in 360:sim.step(1./120.,1.,0.,false)
		clean.append([sim.p.distance_to(flat),sim.p.x-flat.x,sim.springs.low[0]])
	test(clean[1][0]<clean[0][0]*.95 and clean[1][1]<clean[0][1]-.3 and clean[1][2]>.08,"a burst tyre drags, pulls to its side and lets that corner down")
	# The wind: the van catches more of it than the coupe.
	var pushed={}
	for kind in ["coupe","van"]:
		var car=Handling.new()
		var by=[]
		for wind in [0.,27.]:
			car.make(kind)
			car.reset(flat,0.)
			car.v=Vector2(0,-14.)
			car.gale=Vector2(wind,0)
			for i in 240:car.step(1./120.,.6,0.,false)
			by.append(car.p.x)
		pushed[kind]=by[1]-by[0]
	print("Two seconds at 50 km/h across a severe storm: ",pushed)
	test(pushed.coupe>.2 and pushed.van>pushed.coupe and pushed.van<4.,"wind pushes by size and weight, it does not throw")
