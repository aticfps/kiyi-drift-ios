extends RefCounted
# Cars in survival: how each part ages, bringing one back from nothing, driving it, what
# lamps left on do, driving into what somebody built, and the save.
const L=preload("res://world/land.gd")
const Chunk=preload("res://world/chunk.gd")
const Items=preload("res://life/items.gd")
const Mechanic=preload("res://drive/mechanic.gd")
const Handling=preload("res://drive/handling.gd")
const Cars=preload("res://life/cars.gd")
const Builds=preload("res://life/builds.gd")
var t
var by
var g
var h
var s

func _init(checks,player,game):
	t=checks
	by=player
	g=game
	h=g.hud
	s=g.life

static func whole()->Dictionary:
	var c=Mechanic.blank(Vector2.ZERO,0.)
	c.battery={"health":.9,"charge":.9}
	c.belt=.8
	c.oil=3.5
	c.water=4.5
	c.glycol=.5
	c.fuel=20.
	c.wired=true
	for i in 4:c.tyres[i]={"wear":.8,"air":1.}
	return c

# Drives so many hours at a steady pace; returns all it had to say.
static func trip(c:Dictionary,hours:float,km:float,air:=20.,lamps:=0.)->Array:
	var said=[]
	for i in 200:said.append_array(Mechanic.run(c,hours/200.,km/200.,.6,.1,air,lamps))
	return said

static func parts(t):
	# Finding.
	var r=RandomNumberGenerator.new()
	var ready=0
	var lack=0
	for i in 400:
		r.seed=i
		var c=Mechanic.find(r,Vector2.ZERO,0.)
		if Mechanic.missing(c,20.)=="" or not c.tyres.has(null):ready+=1
		for bad in [c.battery==null,c.belt<=0.,c.tyres.has(null),c.fuel<.5,c.oil<.9,c.water<2.,not c.wired]:lack+=int(bad)
	t.test(ready==0 and lack/400.>2.5,"no car is found ready to go: %.1f things lack"%(lack/400.))
	# Starting.
	var c=whole()
	t.test(Mechanic.missing(c,20.)=="" and Mechanic.crank(c,20.,.5)=="on" and c.on,"a whole car starts")
	var got={}
	for what in ["key","none","click","dry"]:
		var q=whole()
		match what:
			"key":q.wired=false
			"none":q.battery=null
			"click":q.battery.charge=.05
			"dry":q.fuel=0.
		got[what]=Mechanic.crank(q,20.,0.)==what and not q.on and Mechanic.missing(q,20.)!=""
	t.test(not got.values().has(false),"without key, battery, charge or fuel it does not: %s"%[got])
	var tired=whole()
	tired.battery={"health":.6,"charge":.5}
	tired.engine=.3
	var warm=Mechanic.chance(tired,22.)
	var frost=Mechanic.chance(tired,-14.)
	tired.heat=80.
	print("A tired car starts at 22: ",snappedf(warm,.01)," at -14: ",snappedf(frost,.01)," still warm at -14: ",snappedf(Mechanic.chance(tired,-14.),.01))
	t.test(warm>.4 and frost<warm*.35 and Mechanic.chance(tired,-14.)>frost,"cold makes starting hard, a warm engine helps")
	var push=whole()
	push.battery.charge=.06
	t.test(Mechanic.crank(push,20.,0.)=="click" and not Mechanic.bump(push,1.,0.) and Mechanic.bump(push,4.,.2),"with a weak battery a rolling start works")
	# Running.
	c=whole()
	c.on=true
	t.test(trip(c,.5,6.).is_empty() and c.on and c.heat>70. and c.heat<105. and c.fuel<16. and c.fuel>10. and c.battery.charge>.9,"half an hour and 6 km: warm, fuel down to %.1f"%c.fuel)
	c=whole()
	c.on=true
	c.belt=.03
	var said=trip(c,1.6,14.)
	t.test(said.has("belt") and said.has("hot") and c.engine>0. and c.water<4.5,"a torn belt boils the water: %s"%[said])
	c=whole()
	c.on=true
	c.oil=.2
	trip(c,1.,8.)
	t.test(c.engine>.12,"without oil the engine wears itself out")
	c=whole()
	c.on=true
	c.fuel=1.
	t.test(trip(c,.4,4.).has("dry") and not c.on,"it stops when the tank is empty")
	# Standing.
	c=whole()
	var hours=0.
	while c.battery.charge>.1 and hours<40.:
		Mechanic.run(c,.1,0.,0.,0.,20.,1.)
		hours+=.1
	t.test(hours>3. and hours<7. and Mechanic.crank(c,20.,0.)=="click","lamps left on empty the battery in %.1f h"%hours)
	c=whole()
	c.glycol=0.
	Mechanic.sit(c,3.,-6.,-14.)
	var safe=whole()
	Mechanic.sit(safe,3.,-6.,-14.)
	t.test(c.leak and c.water==0. and not safe.leak and safe.water>4.,"plain water bursts the radiator in frost, antifreeze does not")
	c=whole()
	Mechanic.sit(c,32.,15.,5.)
	t.test(c.battery.charge<.62 and c.tyres[0].air<.85 and c.stale>.1,"a year of standing: battery, air and fuel suffer")
	t.test(Mechanic.strike(whole(),0,.9,.1) and not Mechanic.strike(whole(),0,.1,.5),"a hard blow bursts a tyre")
	# How it drives.
	var far=[]
	for k in 3:
		var sim=Handling.new()
		var road=L.find(Vector2.ZERO,9.,160,func(q):return t.flat(q) and L.dist(q)>30.)
		sim.reset(road,0.)
		if k==1:sim.power=0.
		if k==2:sim.flats=[7.,0.,0.,0.]
		for i in 240:sim.step(1./60.,1.,0.,false)
		far.append(sim.p.distance_to(road))
	print("Four seconds of throttle: ",far," m, whole, engine off, no front wheel")
	t.test(far[0]>12. and far[1]<.6 and far[2]<far[0]*.55,"no engine no drive, a missing wheel drags")

# --- Played -----------------------------------------------------------------------------

func press_line(text:String,button:String)->bool:
	if h.life_screen.open!="car":return false
	if not by.tap_line(h,text,button):return false
	by.wait_done(g)
	return h.life_screen.open=="car"

func on_road()->Vector2:
	var pts=t.route()
	for i in range(4,pts.size()-8):
		if L.slope(pts[i]).length()<.05 and L.slope(pts[i+3]).length()<.05:return pts[i]
	return pts[4]

func stand(p:Vector2):
	g.walker.hero.p=p
	s.home={}
	g.view_on_foot(0.,true)
	g.scene.update(p,70.)
	s.feel()

func run():
	found()
	var p=on_road()
	var way=Vector2.UP
	var pts=t.route()
	for i in pts.size()-1:
		if pts[i]==p:way=(pts[i+1]-p).normalized()
	s.cars.clear()
	s.builds.clear()
	s.fires.clear()
	g.climate.jump(ceilf(g.climate.time)+.5)
	s.time=g.climate.time
	var c=Mechanic.blank(p,Vector2.UP.angle_to(way))
	c.oil=.4
	c.seen=s.time
	c.engine=.1
	for i in 3:c.tyres[i]={"wear":.6,"air":.8}
	s.cars.list.append(c)
	s.bag=[]
	stand(p+way.orthogonal()*1.7)
	t.test(g.car.visible and is_same(s.cars.shown,c) and not g.car.wheels[3][0].visible and g.car.wheels[0][0].visible,"the car stands there, one wheel short")
	t.test(g.walker.extra.size()>=5 and by.find_offer(s,"bonnet")>=0 and by.find_offer(s,"board")>=0,"it is solid and offers bonnet and seat")
	by.take_offer(g,h,"bonnet")
	t.test(h.life_screen.open=="car" and not s.cars.rows(c).any(func(q):return not q.acts.is_empty()),"without tools and parts nothing can be done")
	for id in ["wrench","jack","pump"]:s.bag.append(Items.make(id))
	var had=s.time
	s.bag.append(Items.make("battery",1,{"health":.8,"charge":.7}))
	t.test(s.works.in_hand()=="battery" and Items.burden(s.bag)>.9,"a battery is carried in both arms")
	var steps=[press_line("Akü yok","TAK")]
	t.test(steps[0] and c.battery!=null and not s.has("battery") and s.time>had,"the battery goes in and takes time")
	s.bag.append(Items.make("tyre",1,{"wear":.7,"air":.1}))
	s.bag.append(Items.make("belt",1,{"wear":.7}))
	s.bag.append(Items.make("oil",1,{"vol":2.}))
	s.bag.append(Items.make("dirty_water",1,{"full":2.}))
	s.bag.append(Items.make("antifreeze",1,{"vol":1.5}))
	s.bag.append(Items.make("canister",1,{"petrol":8.,"stale":.2}))
	steps=[press_line("Sağ arka lastik yok","TAK"),press_line("Sağ arka lastik","ŞİŞİR"),press_line("Kayış yok","TAK"),press_line("Motor yağı","DÖK"),press_line("Radyatör","SU KOY"),press_line("Radyatör","ANTİFRİZ"),press_line("Yakıt","DOLDUR"),press_line("Kontak","DÜZ KONTAK")]
	print("Putting it together: ",steps," now lacks: ",Mechanic.missing(c,20.)," after ",snappedf((s.time-had)*24.,.1)," h")
	t.test(not steps.has(false) and Mechanic.missing(c,20.)=="","every part goes in through the bonnet")
	t.test(g.car.wheels[3][0].visible and c.tyres[3].air>.9 and c.fuel>7.5 and c.water>3. and c.wired and s.has("canister") and not s.has("tyre") and not s.has("oil"),"parts are used up, the empty canister stays")
	h.life_screen.close()
	# Off and on again gives the same part back.
	var was=c.battery.duplicate()
	by.take_offer(g,h,"bonnet")
	press_line("Akü","SÖK")
	var out=s.bag.filter(func(i):return i.id=="battery")
	t.test(c.battery==null and out.size()==1 and absf(out[0].charge-was.charge)<.03 and out[0].health==was.health,"a part taken out keeps its state")
	press_line("Akü yok","TAK")
	h.life_screen.close()
	s.bag=[Items.make("matches"),Items.make("bottle")]
	s.start("stow",s.bag[1])
	t.test(c.trunk.size()==1 and s.bag.size()==1,"things go into the boot")
	# At the wheel.
	by.take_offer(g,h,"board")
	t.test(h.mode=="drive" and s.driving() and not g.walker.active and s.sheltered() and not g.car.visible==false,"he sits at the wheel")
	var from=g.sim.p
	g.sim.v=Vector2.ZERO
	t.touch(h,3,h.positions().gas,true)
	by.play(g,.6)
	t.test(g.sim.p.distance_to(from)<.4,"with the engine off it goes nowhere")
	t.touch(h,3,Vector2.ZERO,false)
	for i in 12:
		if c.on:break
		s.cars.key_wait=0.
		by.press(h,7,h.key_rect().get_center())
	t.test(c.on,"the starter button starts it")
	var fuel=c.fuel
	for i in 6*60:
		var d=t.follow(g.sim,pts,9.)
		g.sim.step(1./60.,d[0],d[1],false)
		s.cars.drive(1./60.,d[0],g.sim.v)
		s.ride(1./60.)
	t.test(g.sim.p.distance_to(from)>14. and c.fuel<fuel and s.here()==g.sim.p,"it drives, burns fuel and takes him along")
	# Lamps.
	g.lights.state=1
	g.climate.jump(floorf(g.climate.time)+1.03)
	s.time=g.climate.time
	c.seen=s.time
	g.paint()
	var lit=g.lights.at[0].w+g.lights.to[0].w+g.lights.tint[0].length()
	t.test(s.cars.current()>.9 and lit>0.,"the lamps have current")
	# What somebody built.
	var k=Builds.cell_of(g.sim.p+Vector2.UP.rotated(g.sim.yaw)*6.)
	var fence=Vector3i(k.x,k.y,Builds.ALONG)
	for kind in ["fence","palisade"]:
		s.builds.clear()
		s.builds.pieces[fence]={"kind":kind,"at":fence,"n":Builds.steps(kind),"hp":1.,"daub":0,"level":snappedf(s.builds.level_at(fence),.01),"open":false,"turn":0,"day":s.time}
		s.builds.touch(fence)
		s.builds.rammed(Vector2(k)*2.+Vector2(1.,0.),.8)
		t.test(s.builds.pieces.has(fence)==(kind=="palisade"),"a car breaks a fence" if kind=="fence" else "a palisade stands")
	s.builds.clear()
	s.sense=0.
	var health=s.body.wounds.size()
	for i in 40:s.jolted(.9)
	t.test(s.body.wounds.size()>health and s.body.dead=="" or s.body.health<1.,"crashes hurt")
	s.body.wounds.clear()
	s.body.health=1.
	# Saving while driving, and out.
	c.dents=[]
	var kept=str_to_var(var_to_str(s.cars.pack()))
	t.test(kept.list.size()==1 and kept.list[0].p.distance_to(g.sim.p)<.1 and kept.list[0].trunk.size()==1,"the save knows where the car is")
	g.sim.v=Vector2.ZERO
	by.press(h,7,h.exit_rect().get_center())
	t.test(h.mode=="foot" and g.walker.active and not g.walker.has_car and not s.driving() and not c.on and g.walker.hero.p.distance_to(c.p)>1.2 and g.walker.hero.p.distance_to(c.p)<6. and g.car.visible,"he gets out beside it")
	by.play(g,.5)
	var charge=c.battery.charge
	for i in 60:s.cars.rest(.1)
	t.test(c.battery.charge<.05 and charge>.3 and s.cars.current()<.5,"lamps left on overnight: the battery is empty")
	s.cars.unpack(kept)
	t.test(s.cars.list.size()==1 and not s.cars.list[0].on and s.cars.driving==null,"a loaded car stands with its engine off")
	g.lights.state=0
	s.cars.clear()
	stand(p)

# The world holds a few that can be repaired, on free ground, always the same.
func found():
	var jobs=[]
	for i in range(-7,8):
		for j in range(-7,8):
			var n=L.node(i,j)
			if n.is_empty() or n.get("size",0)<1 or n.size>3:continue
			for x in range(-2,3):
				for y in range(-2,3):
					var key=Vector2i((n.p/Chunk.SIZE).floor())+Vector2i(x,y)
					var near=L.nearest_node((Vector2(key)+Vector2(.5,.5))*Chunk.SIZE)
					if near.is_empty() or near.size>3 or near.p.distance_to((Vector2(key)+Vector2(.5,.5))*Chunk.SIZE)>near.radius+20.:continue
					if L.hash2(key.x,key.y,1730)<=.03 and not key in jobs:jobs.append(key)
	jobs.resize(mini(jobs.size(),12))
	var seen=[]
	var clear=true
	for key in jobs:
		var chunk=Chunk.new().build(key)
		for q in chunk.places:
			if q[0]!="runner":continue
			seen.append(q[1])
			var way=Vector2.UP.rotated(q[3])
			for o in chunk.solids:
				var at=Vector2(o.x,o.y)
				if at.distance_to(Geometry2D.get_closest_point_to_segment(at,q[1]-way*1.42,q[1]+way*1.42))<o.z+.85:clear=false
	print("Cars worth repairing in ",jobs.size()," village chunks: ",seen.size())
	t.test(jobs.size()>4 and seen.size()>=jobs.size()/2 and clear,"villages hide a few cars that can be repaired")
	if not seen.is_empty():
		stand(seen[0]+Vector2(3.,0.))
		s.cars.seen_version=-1
		s.cars.look_out()
		var a=var_to_str(s.cars.fresh)
		s.cars.fresh={}
		s.cars.seen_version=-1
		s.cars.look_out()
		t.test(not s.cars.fresh.is_empty() and var_to_str(s.cars.fresh)==a,"the same car every time")
