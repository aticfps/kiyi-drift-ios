extends RefCounted
# Checks of roads above roads and roads over mountains (world/flyover.gd, world/passes.gd),
# run by tests/check.gd (PART=flyover): which junctions there are, that every ramp is even,
# clear and connected, that a car and a body stand on the storey they came to, and that a way
# over the mountains climbs no more than a car can.
const L=preload("res://world/land.gd")
const F=preload("res://world/flyover.gd")
const Passes=preload("res://world/passes.gd")
const Motorway=preload("res://world/motorway.gd")
const Genesis=preload("res://world/genesis.gd")
const Undead=preload("res://life/undead.gd")
const Mechanic=preload("res://drive/mechanic.gd")
const WORLD:=77
var t
var g
var s

func _init(to):
	t=to

func run(tree:SceneTree):
	var t0=Time.get_ticks_msec()
	Genesis.use(WORLD)
	plans()
	even()
	Genesis.use(L.HOME)
	passes()
	print("Planned junctions and passes ",Time.get_ticks_msec()-t0," ms")
	t0=Time.get_ticks_msec()
	var kept=Undead.share
	Undead.share=0.
	g=load("res://coast.tscn").instantiate()
	tree.root.add_child(g)
	await tree.process_frame
	g.set_physics_process(false)
	g.set_process(false)
	await tree.process_frame
	s=g.life
	s.undead.at_once=true
	g.on_action("life")
	g.inhabit(WORLD)
	spiral=around(junction("spiral"))
	clear()
	driven()
	storeys()
	parked()
	Undead.share=kept
	print("Drove and walked on them ",Time.get_ticks_msec()-t0," ms")
	g.hud=null
	g.queue_free()
	await tree.process_frame
	Genesis.use(L.HOME)

# --- Plans --------------------------------------------------------------------------------

var found:=[]
var spiral:=[]

func ways()->Array:
	var out=[]
	for x in range(-1,2):
		for y in range(-1,2):
			var a=Motorway.city(Vector2i(x,y))
			for k in Motorway.from(Vector2i(x,y)).size():
				var w=Motorway.way(Vector3i(a.cell.x,a.cell.y,Motorway.FIRST+k))
				if not w.is_empty():out.append(w)
	return out

func all()->Array:
	var out=[]
	for w in ways():
		for k in range(0,w.pts.size()-1,F.PIECE):
			for j in F.plan(w,k):out.append([w,j])
	return out

func junction(kind:String)->Dictionary:
	for o in found:if o[1].kind==kind:return o[1]
	return {}

# The ribbons of a junction.
func around(j:Dictionary)->Array:
	return j.ribbons if not j.is_empty() else []

func sum(list:Array)->Dictionary:
	var out={}
	for o in list:out[o[1].kind]=out.get(o[1].kind,0)+1
	return out

func plans():
	found=all()
	var kinds=sum(found)
	print("Junctions of world %d: %s"%[WORLD,kinds])
	t.test(kinds.get("spiral",0)>=1 and kinds.get("clover",0)>=2 and kinds.get("bridge",0)>=5,"motorways have spirals, cloverleaves and bridges over them: %s"%[kinds])
	var first=found.map(func(o):return [o[1].kind,o[1].p,o[1].ribbons.map(func(r):return [r.id,hash(r.pts),hash(r.hs)])])
	Genesis.use(WORLD)
	found=all()
	t.test(hash(first)==hash(found.map(func(o):return [o[1].kind,o[1].p,o[1].ribbons.map(func(r):return [r.id,hash(r.pts),hash(r.hs)])])),"the same number builds the same junctions")
	var close=INF
	for a in found:
		for b in found:
			if a==b or a[0].id!=b[0].id:continue
			close=minf(close,absf(a[1].arc-b[1].arc)-(a[1].get("reach",26.)+b[1].get("reach",26.))*.5)
	t.test(close>0.,"and none lies on top of another (%.0f m between)"%close)
	var steep=0.
	var stubs=0
	var joined=0
	for o in found:
		for r in o[1].ribbons:
			if r.name=="feeder":
				joined+=1
				continue
			if r.has("stub"):stubs+=1
			steep=maxf(steep,F.steepest(r))
	t.test(steep>.03 and steep<=F.UPHILL+.001,"nothing climbs more than a loaded lorry can: %.3f"%steep)
	t.test(joined>=found.filter(func(o):return o[1].kind in ["spiral","clover"]).size(),"every large one leads on to another road (%d roads, %d ends never finished)"%[joined,stubs])

# Along every ramp the floor is where it was planned, and where two lie over each other
# there is room for a lorry between them.
func even():
	var worst=0.
	var jump=0.
	var least=INF
	var most=0
	var points=0
	for kind in ["spiral","clover","diamond"]:
		var j=junction(kind)
		if j.is_empty():continue
		for x in range(-1,2):
			for y in range(-1,2):L.y(j.p+Vector2(x,y)*600.)
		for r in j.ribbons:
			if r.name=="feeder":continue
			for off in ([-2.2,2.2] if r.way!="one" else [0.]):
				var last=NAN
				var at=4.
				while at<r.arcs[-1]-4.:
					var q=F.spot(r,at)
					var p:Vector2=q[0]+F.right(q[1])*off
					var want=F.high(r,at)
					var h=F.y(p,want+F.STEP_UP)
					worst=maxf(worst,absf(h-want))
					if not is_nan(last):jump=maxf(jump,absf(h-last))
					last=h
					points+=1
					at+=1.
			# What is above: the next deck over this road.
			for k in range(0,r.pts.size(),2):
				var over=F.roof(r.pts[k],r.hs[k]+1.2)
				if over<INF:
					least=minf(least,over-r.hs[k])
					most+=1
	t.test(points>4000 and worst<.2 and jump<.24,"the floor of every ramp is even: %.2f m off its plan, %.2f m from metre to metre, %d places"%[worst,jump,points])
	t.test(most>40 and least>4.6,"and a lorry passes below (%.1f m, %d places)"%[least,most])

# --- Over the mountains -------------------------------------------------------------------

func passes():
	var hard=0
	var made=[]
	for i in range(-4,5):
		for j in range(-4,5):
			var got=L.straight(i,j)
			hard+=got[1].size()
			for e in L.trunks_of(i,j):if e.has("pass"):made.append(e)
	var steep=0.
	var sharp=0.
	var deep=0.
	var longer=0.
	var crossed=0
	for e in made:
		var length=0.
		for k in e.pts.size()-1:
			var d=e.pts[k].distance_to(e.pts[k+1])
			length+=d
			steep=maxf(steep,absf(e.hs[k+1]-e.hs[k])/d)
			deep=maxf(deep,absf(e.hs[k]-L.base_height(e.pts[k])))
			if k>0:sharp=maxf(sharp,absf((e.pts[k]-e.pts[k-1]).angle_to(e.pts[k+1]-e.pts[k]))/d)
		longer=maxf(longer,length/e.pts[0].distance_to(e.pts[-1]))
		for x in range(-1,2):
			for y in range(-1,2):
				for o in L.trunks_of(e.id.x+x,e.id.y+y):
					if o.id==e.id:continue
					for k in range(4,e.pts.size()-5):
						for m in range(4,o.pts.size()-5):
							if e.pts[k].distance_squared_to(o.pts[m])<400. and Geometry2D.segment_intersects_segment(e.pts[k],e.pts[k+1],o.pts[m],o.pts[m+1])!=null:crossed+=1
	t.test(hard>12 and made.size()>=3,"where no straight road was possible, one winds over the mountains (%d of %d)"%[made.size(),hard])
	t.test(steep<=.185 and deep<=Passes.CUT and longer>1.1,"it climbs along the slopes: %.0f%% at most, cut %.0f m at most, up to %.2f times as long"%[steep*100.,deep,longer])
	t.test(sharp<1./9.5,"no bend is tighter than a car can turn: %.0f m"%(1./maxf(sharp,.0001)))
	t.test(crossed==0,"and it crosses no other road where there is no junction")
	# Rails where it falls away.
	if made.is_empty():return
	var rails=0
	var falls=0
	var e=made[0]
	for o in made:if o.pts.size()>e.pts.size():e=o
	var done={}
	for k in range(4,e.pts.size()-4,3):
		var key=Vector2i((e.pts[k]/64.).floor())
		if done.has(key) or done.size()>7:continue
		var h=L.y(e.pts[k])
		var side=(e.pts[k+1]-e.pts[k]).normalized().orthogonal()*15.
		if h-minf(L.y(e.pts[k]+side),L.y(e.pts[k]-side))<4.2:continue
		done[key]=true
		falls+=1
		var c=load("res://world/chunk.gd").new().build(key)
		for q in c.solids:if absf(absf(L.road_at(Vector2(q.x,q.y))[0])-5.05)<.4 and q.z<.3:rails+=1
	t.test(falls==0 or rails>falls,"rails stand where it falls away (%d posts in %d places)"%[rails,falls])

# --- On them ------------------------------------------------------------------------------

func settle(p:Vector2,r:=110.):
	g.scene.update(p,r)
	g.scene.finish()

func clear():
	var bad=[]
	var n=0
	for r in spiral:
		if r.name=="feeder":continue
		for k in range(0,r.pts.size(),20):
			settle(r.pts[k],90.)
			for m in range(maxi(1,k-10),mini(r.pts.size()-1,k+11)):
				n+=1
				for o in g.scene.solids_near(r.pts[m],5.):
					if r.pts[m].distance_to(Vector2(o.x,o.y))-o.z>2.9:continue
					if F.misses(o,g.scene.levels,r.hs[m],1.5,F.top(r.pts[m],r.hs[m]+.5)>-INF):continue
					bad.append([r.name,m,o])
	t.test(n>500 and bad.is_empty(),"nothing stands in the lanes of the spiral (%d places) %s"%[n,bad.slice(0,3)])

func along(r:Dictionary,at:float)->Array:
	var q=F.spot(r,clampf(at,0.,r.arcs[-1]))
	return [q[0],F.high(r,clampf(at,0.,r.arcs[-1])),q[1]]

# Follows a ribbon by itself: [done, hits, furthest off its height, seconds in the air].
func follow(r:Dictionary,pace:float,back:=false)->Array:
	var sim=g.sim
	var total=r.arcs[-1]
	var way=-1. if back else 1.
	var at=total-6. if back else 6.
	var lane=r.half*.45 if r.way!="one" else 0.
	var q=along(r,at)
	var dir=q[2]*way
	settle(q[0])
	sim.reset(q[0]+Vector2(-dir.y,dir.x)*lane,Vector2.UP.angle_to(dir),q[1])
	var hits=0
	var off=0.
	var air=0.
	var n=0
	var h=1./120.
	while n<120*110 and (at<total-10. if not back else at>10.):
		var best=INF
		var here=at
		for k in 45:
			var u=clampf(at+way*(k*.25-3.),0.,total)
			var d=along(r,u)[0].distance_to(sim.p)
			if d<best:
				best=d
				here=u
		at=here
		var ahead=along(r,at+way*(4.+sim.v.length()*.55))
		var aim=ahead[2]*way
		var turn=angle_difference(sim.yaw,Vector2.UP.angle_to(ahead[0]+Vector2(-aim.y,aim.x)*lane-sim.p))
		sim.step(h,clampf((pace-sim.forward_speed)*.4,-.4,.8),clampf(turn*2.6,-1.,1.),false)
		off=maxf(off,absf(sim.stand()-along(r,at)[1]))
		if sim.hit>.45:hits+=1
		if sim.flying:air+=h
		n+=1
		if n%60==0:settle(sim.p,90.)
	return [n<120*110,hits,snappedf(off,.01),snappedf(air,.01)]

func driven():
	var loop=spiral.filter(func(r):return r.name=="loop")[0]
	var own=spiral.filter(func(r):return r.name=="own")[0]
	var got=[follow(loop,10.),follow(own,16.),follow(own,16.,true)]
	t.test(got.all(func(o):return o[0] and o[1]==0 and o[2]<.35 and o[3]<.1),"a car drives up the spiral and over the top without a knock: %s"%[got])
	t.test(own.hs[own.hs.size()/2]-L.y(own.pts[own.pts.size()/2])>10.,"which lies as high as a house of four floors (%.1f m)"%(own.hs[own.hs.size()/2]-L.y(own.pts[own.pts.size()/2])))

# The middle of the longest deck: [point, height, direction].
func top()->Array:
	var own=spiral.filter(func(r):return r.name=="own")[0]
	var best=own.decks[0]
	for d in own.decks:if d.y-d.x>best.y-best.x:best=d
	var k=(best.x+best.y)/2
	# Off the motorway, so that there is ground below.
	while k<best.y-3 and (absf(L.road_at(own.pts[k])[0])<14. or F.roof(own.pts[k],L.y(own.pts[k])+2.)<own.hs[k]-1.):k+=1
	return [own.pts[k],own.hs[k],(own.pts[k+1]-own.pts[k]).normalized()]

func storeys():
	var at=top()
	settle(at[0])
	s.creative.on=false
	var w=g.walker
	g.stand_at(at[0],at[1])
	s.at=at[0]
	t.test(w.on_deck() and absf(w.feet-at[1])<.1,"he stands on the bridge (%.1f m)"%(w.feet-L.y(at[0])))
	t.test(s.overhead()==0.,"in the rain")
	# Walks against the wall at the side.
	var dt=1./60.
	var side=Vector2(-at[2].y,at[2].x)
	for k in 240:
		w.gather(w.hero.p,g.scene.version)
		w.step(dt,g,side.rotated(w.YAW))
	t.test(w.on_deck() and absf((w.hero.p-at[0]).dot(side))<5.,"and does not fall off its side (%.1f m from the middle)"%absf((w.hero.p-at[0]).dot(side)))
	# Along it he stays on it.
	g.stand_at(at[0],at[1])
	for k in 180:
		w.gather(w.hero.p,g.scene.version)
		w.step(dt,g,at[2].rotated(w.YAW))
	t.test(w.on_deck() and w.hero.p.distance_to(at[0])>4. and absf(w.feet-at[1])<2.,"he walks along it (%.0f m)"%w.hero.p.distance_to(at[0]))
	# Below.
	g.stand_at(at[0],L.y(at[0]))
	s.at=w.hero.p
	t.test(not w.on_deck() and absf(w.feet-L.y(w.hero.p))<.2,"below it he stands on the ground")
	t.test(s.overhead()>.9 and s.cover(at[0])>.9 and s.cover(at[0],at[1])<.1,"where the rain does not reach him")
	var u=s.undead
	u.clear()
	var z=u.rise(w.hero.p+Vector2(.6,0),0,5)
	z.y=at[1]
	t.test(u.apart(z,w.feet),"one of the dead on the bridge does not reach him")
	z.y=L.y(z.p)
	t.test(not u.apart(z,w.feet),"one beside him does")
	u.clear()

func parked():
	var at=top()
	settle(at[0])
	var cars=s.cars
	var sim=g.sim
	cars.look_out()
	var c=Mechanic.blank(at[0],Vector2.UP.angle_to(at[2]))
	c.high=at[1]
	for i in 4:c.tyres[i]={"wear":.9,"air":1.}
	cars.list.append(c)
	cars.board(c)
	sim.power=1.
	for k in 240:sim.step(1./120.,.6,0.,false)
	t.test(sim.on_deck and sim.p.distance_to(at[0])>1.5 and absf(sim.stand()-at[1])<1.5,"a car starts from where it was left on the bridge")
	cars.store()
	cars.driving=null
	var kept=JSON.parse_string(JSON.stringify({"high":c.get("high",-1.)}))
	t.test(absf(kept.high-sim.stand())<.05,"and is kept there")
	var there=[c.p,c.high]
	sim.reset(c.p,c.yaw)
	t.test(not sim.on_deck,"while another could stand below")
	cars.load_sim(c)
	t.test(sim.on_deck and absf(sim.stand()-there[1])<.3,"when he comes back it stands on the bridge again")
