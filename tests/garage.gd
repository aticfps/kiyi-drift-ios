extends RefCounted
# Checks of the kinds of car (PART=garage): their size, how they go, what they carry, the
# bed of the van, and one pulling another on a rope.
const L=preload("res://world/land.gd")
const Chunk=preload("res://world/chunk.gd")
const Items=preload("res://life/items.gd")
const Mechanic=preload("res://drive/mechanic.gd")
const Handling=preload("res://drive/handling.gd")
const Makes=preload("res://drive/makes.gd")
const Tow=preload("res://life/tow.gd")
const FILE:="user://check_garage.save"
var t
var by
var g
var h
var s
var lane:=PackedVector2Array()
var road:=Vector2.ZERO
var way:=Vector2.UP

func _init(to):
	t=to
	by=load("res://tests/life.gd").new(to)

func run(tree:SceneTree):
	var t0=Time.get_ticks_msec()
	tree.root.size=Vector2i(896,414)
	g=load("res://coast.tscn").instantiate()
	tree.root.add_child(g)
	g.set_physics_process(false)
	g.set_process(false)
	await tree.process_frame
	h=g.hud
	s=g.life
	for name in [FILE,FILE+".old"]:DirAccess.remove_absolute(name)
	s.file=FILE
	s.dice.seed=5
	going()
	g.on_action("life")
	g.climate.jump(2.45)
	s.time=g.climate.time
	place()
	shapes()
	found()
	carrying()
	lying()
	towing()
	caught()
	kept()
	toppled()
	back_to_free()
	set_right()
	signals()
	for name in [FILE,FILE+".old"]:DirAccess.remove_absolute(name)
	print("Played garage ",Time.get_ticks_msec()-t0," ms")
	g.hud=null
	g.queue_free()
	await tree.process_frame

func whole(kind:String,p:Vector2,yaw:float)->Dictionary:
	var c=load("res://tests/cars.gd").whole()
	c.p=p
	c.yaw=yaw
	c.kind=kind
	c.seen=s.time
	return c

func going():
	var flat=L.find(Vector2.ZERO,9.,160,func(q):return t.flat(q) and L.dist(q)>30.)
	var far={}
	var most={}
	for kind in Makes.KINDS:
		var sim=Handling.new()
		sim.make(kind)
		sim.reset(flat,0.)
		for i in 240:sim.step(1./60.,1.,0.,false)
		far[kind]=sim.p.distance_to(flat)
		var fast=Handling.new()
		fast.make(kind)
		fast.reset(flat,0.)
		fast.v=Vector2(0,-40.)
		fast.step(1./60.,1.,0.,false)
		most[kind]=fast.v.length()
	print("Four seconds of throttle: ",far," top speeds: ",most)
	t.test(far.coupe>far.pickup*1.03 and far.pickup>far.van*1.03 and far.van>8.,"a van is slower than a pickup, a pickup than a car")
	t.test(most.coupe>most.pickup and most.pickup>most.van and most.van>14.,"and so are their top speeds")
	# On soft ground: mud, or the grass of the plain.
	var field=L.find(Vector2(2212,-1549),20.,90,func(q):return L.ground(q).y>.36 and absf(L.road_at(q)[0])>30. and L.slope(q).length()<.12 and L.dist(q)>30.)
	var kept_={}
	for kind in ["coupe","pickup"]:
		var sim=Handling.new()
		sim.make(kind)
		sim.reset(field,0.)
		# How fast it rolls out from the same speed.
		sim.v=Vector2(0,-12.)
		for i in 60:sim.step(1./60.,0.,0.,false)
		kept_[kind]=sim.v.length()/12.
	print("Speed left after a second of rolling on grass: ",kept_)
	t.test(kept_.pickup>kept_.coupe,"a pickup loses less on soft ground")
	var plain=Handling.new()
	var made=Handling.new()
	made.make("van")
	made.make("coupe")
	for sim in [plain,made]:
		sim.reset(flat,.4)
		for i in 200:sim.step(1./60.,1.,.5*sin(i*.05),i>150)
	t.test(plain.p==made.p and plain.yaw==made.yaw,"the car of the free drive goes as it always did")

# The straightest and flattest hundred metres of country road near where the game begins:
# in a town wrecks stand at the kerbs, and there are streets to turn into.
func place():
	if lane.is_empty():
		var least=INF
		for i in range(-3,4):
			for j in range(-3,4):
				for e in L.trunks_of(i,j):
					for k in range(4,e.pts.size()-12):
						var bad=0.
						var ahead=e.pts[k].direction_to(e.pts[k+1])
						for m in range(-1,8):
							var q=e.pts[k+m]
							var r=L.road_at(q)
							if r[1]!=e.kind or L.shore_distance(q)<30. or in_town(q):bad=INF
							else:bad=maxf(bad,maxf(L.slope(q).length(),absf(ahead.angle_to(q.direction_to(e.pts[k+m+1])))*.6))
							if bad>=least:break
						if bad<least:
							least=bad
							lane=e.pts
							road=e.pts[k]
							way=ahead
		print("Test lane at ",road,", at most ",snappedf(least,.001)," uphill or round")
	s.cars.clear()
	s.builds.clear()
	s.fires.clear()
	stand(road+way.orthogonal()*3.)

func in_town(q:Vector2)->bool:
	return L.pads_near(Vector2i(floori(q.x/L.CELL),floori(q.y/L.CELL))).any(func(n):return q.distance_to(Vector2(n[0],n[1]))<n[3]+30.)

func stand(p:Vector2):
	g.walker.hero.p=p
	s.home={}
	s.doing={}
	g.view_on_foot(0.,true)
	g.scene.update(p,80.)
	g.scene.finish()
	s.cars.seen_version=-1
	s.feel()

# Only what a check puts there.
func alone(list:Array):
	s.cars.clear()
	s.cars.list=list
	s.cars.look_out()
	for k in s.cars.fresh:s.cars.gone[k]=true
	s.cars.fresh={}
	s.feel()

func shapes():
	var yaw=Vector2.UP.angle_to(way)
	for kind in Makes.KINDS:
		alone([whole(kind,road,yaw)])
		var m=Makes.KINDS[kind]
		var box=g.car.panels.original.get_aabb()
		var bodies=g.car.panels.skin.mesh==g.car.shapes[kind].skin
		t.test(bodies and g.car.kind==kind and absf(box.size.z*.5-m.half.y)<.2 and absf(box.size.x*.5-m.half.x)<.25,"%s is as large as it looks: %.2f by %.2f m, %.2f high"%[m.name,box.size.z,box.size.x,box.end.y])
		t.test(g.sim.body==m.half and is_equal_approx(g.car.axles[0].y,-m.fore) and is_equal_approx(g.car.axles[3].y,m.aft),"%s stands on its own axles"%m.name)
		var ends=s.cars.discs(road)
		t.test(ends.size()==5 and absf(Vector2(ends[0].x,ends[0].y).distance_to(road)+ends[0].z-m.half.y)<.08,"and is solid from end to end")
	# Two different ones side by side.
	alone([whole("van",road,yaw),whole("pickup",road+way*9.,yaw)])
	t.test(s.cars.copies.any(func(n):return n.visible and n.kind=="pickup") or g.car.kind=="pickup","a copy is of the right kind")

func found():
	var many={}
	for i in 600:
		var k=Makes.pick(s.cars.dice(Vector2(i*3.,i*7.),66).randf())
		many[k]=many.get(k,0)+1
	t.test(many.size()==3 and many.coupe>many.pickup and many.pickup>many.van and many.van>70,"all kinds are left behind: %s"%many)
	# Nothing they stand in, however long they are.
	var clear=true
	var seen=0
	for i in range(-6,7):
		for j in range(-6,7):
			var n=L.node(i,j)
			if n.is_empty() or n.get("size",0)<1 or n.size>3 or seen>9:continue
			for x in range(-1,2):
				for y in range(-1,2):
					var key=Vector2i((n.p/Chunk.SIZE).floor())+Vector2i(x,y)
					if L.hash2(key.x,key.y,1730)>.03 or seen>9:continue
					var chunk=Chunk.new().build(key)
					for q in chunk.places:
						if q[0]!="runner":continue
						seen+=1
						var m=Makes.KINDS[Makes.pick(s.cars.dice(q[1],66).randf())]
						var ahead=Vector2.UP.rotated(q[3])
						var reach=Makes.reach(m)
						for o in chunk.solids:
							var at=Vector2(o.x,o.y)
							if at.distance_to(Geometry2D.get_closest_point_to_segment(at,q[1]-ahead*reach,q[1]+ahead*reach))<o.z+m.half.x-.2:clear=false
	t.test(seen>2 and clear,"%d of them stand free"%seen)

func carrying():
	var yaw=Vector2.UP.angle_to(way)
	var c=whole("pickup",road,yaw)
	alone([c])
	stand(road+way.orthogonal()*1.8)
	s.bag=[Items.make("log",2)]
	for i in 7:
		s.bag=[Items.make("log",2)]
		s.stow(s.bag[0])
	t.test(Items.count(c.trunk,"log")==14 and s.bag.is_empty(),"fourteen trunks fit on a pickup")
	s.bag=[Items.make("log",1)]
	s.stow(s.bag[0])
	t.test(s.bag.size()==1 and Items.count(c.trunk,"log")==14,"no more")
	s.feel()
	t.test(g.car.cargo.visible and g.car.cargo.mesh.get_faces().size()>100,"and are seen in its bed")
	c.kind="coupe"
	c.trunk=[]
	alone([c])
	s.stow(s.bag[0])
	t.test(c.trunk.is_empty() and not g.car.cargo.visible,"a car takes none")
	t.test(by.find_offer(s,"boot")>=0 and Makes.of(c).boot<Makes.KINDS.van.boot and Makes.KINDS.van.boot<Makes.KINDS.pickup.boot,"the boot of a car is the smallest")
	by.take_offer(g,h,"boot")
	t.test(h.life_screen.open=="list" and h.life_screen.holds==160. and h.life_screen.holds_logs==0,"its boot opens")
	h.life_screen.close()
	# Tanks differ, the thirst as well.
	var used=[]
	for kind in ["coupe","van"]:
		var q=whole(kind,road,yaw)
		q.on=true
		var had=q.fuel
		load("res://tests/cars.gd").trip(q,.5,5.)
		used.append(had-q.fuel)
	var big=whole("pickup",road,yaw)
	t.test(used[1]>used[0]*1.1 and Mechanic.pour_fuel(big,100.,0.)==45.,"a van drinks more, a pickup holds 65 litres")
	s.bag=[]

func lying():
	var yaw=Vector2.UP.angle_to(way)
	var c=whole("van",road,yaw)
	alone([c])
	stand(road+way.orthogonal()*1.85)
	t.test(by.find_offer(s,"in")>=0,"the back of the van can be entered")
	by.take_offer(g,h,"in")
	t.test(s.hidden() and s.home.kind=="van" and s.sheltered() and s.ROOM.van[2]>s.ROOM.car[2],"he lies there better than on a seat")
	t.test(s.find_offers()[0].name=="Minibüs","and can get out")
	s.step_out()
	t.test(s.home.is_empty(),"and does")

# Both in a row on the road, the first with someone at the wheel.
func hitched(one:String,two:String)->Array:
	var yaw=Vector2.UP.angle_to(way)
	var a=whole(one,road,yaw)
	var c=whole(two,road-way*(Makes.KINDS[one].half.y+Makes.KINDS[two].half.y+2.2),yaw)
	c.battery=null
	c.on=false
	alone([a,c])
	stand(road-way*(Makes.KINDS[one].half.y+.4)+way.orthogonal()*1.5)
	s.bag=[Items.make("tow_rope")]
	s.feel()
	return [a,c]

func towing():
	var two=hitched("pickup","coupe")
	s.bag=[]
	s.feel()
	t.test(by.find_offer(s,"hitch")<0,"no rope, no towing")
	s.bag=[Items.make("tow_rope")]
	s.feel()
	t.test(by.find_offer(s,"hitch")>=0,"a rope can be tied")
	by.take_offer(g,h,"hitch")
	by.wait_done(g)
	var tow=s.cars.tow
	t.test(tow.tied() and is_same(tow.first,two[0]) and is_same(tow.second,two[1]) and not s.has("tow_rope"),"the one in front pulls")
	s.feel()
	t.test(by.find_offer(s,"unhitch")>=0 and tow.rope.visible,"the rope is seen and can be untied")
	stand(two[1].p+way.orthogonal()*1.6-way)
	t.test(by.find_offer(s,"board")<0 and by.find_offer(s,"boot")>=0,"nobody drives the one behind")
	g.board_car(two[0])
	two[0].on=true
	g.sim.power=1.
	t.test(g.sim.kind=="pickup" and s.cars.copies.any(func(n):return n.visible and is_same(n.stands_for,two[1])),"at the wheel, the other one still stands there")
	var least=1e9
	var most=0.
	var off=0.
	var pts=lane
	var from=two[1].p
	var worst=0
	for i in 8*60:
		var d=t.follow(g.sim,pts,8.)
		g.sim.step(1./60.,d[0],d[1],false)
		var t1=Time.get_ticks_usec()
		s.cars.tow.pull(1./60.)
		worst=maxi(worst,Time.get_ticks_usec()-t1)
		var gap=(g.sim.p-Vector2.UP.rotated(g.sim.yaw)*g.sim.body.y).distance_to(Tow.eye(two[1]))
		least=minf(least,gap)
		most=maxf(most,gap)
		if i>120:off=maxf(off,absf(L.road_at(two[1].p)[0]))
	print("Towed ",two[1].p.distance_to(from)," m, rope ",least," to ",most," m, off the middle of the road by ",off,", rope left ",tow.wear,", worst step ",worst," us")
	t.test(tow.tied() and two[1].p.distance_to(from)>22. and most<Tow.LONG+.06 and least>Tow.NEAR-.06,"it comes along at the length of the rope")
	t.test(off<5. and absf(angle_difference(two[1].yaw,g.sim.yaw))<.9,"and keeps to the road behind him")
	var node=s.cars.copies.filter(func(n):return is_same(n.stands_for,two[1]))[0]
	t.test(Vector2(node.position.x,node.position.z).distance_to(two[1].p)<.01 and not s.cars.discs(g.sim.p,two[0]).any(func(o):return Vector2(o.x,o.y).distance_to(two[1].p)<1.),"it is drawn where it is, and is not in his own way")
	# He gets out and unties it.
	g.sim.v=Vector2.ZERO
	g.change_seat(false)
	t.test(tow.tied() and g.sim.power==0. and s.cars.all().size()>=2,"stopped, they stay tied")
	stand(Tow.hook(two[0])+Vector2.RIGHT.rotated(two[0].yaw)*1.45)
	by.take_offer(g,h,"unhitch")
	by.wait_done(g)
	t.test(not tow.tied() and s.has("tow_rope") and s.bag.any(func(i):return i.id=="tow_rope" and i.wear<1. and i.wear>.5),"untied, the rope is back, a little worn")
	# The weight behind.
	var far={}
	for job in [["pickup","",0],["pickup","coupe",0],["coupe","van",0],["pickup","coupe",1],["pickup","coupe",4]]:
		two=hitched(job[0],job[1] if job[1]!="" else "coupe")
		if job[1]!="":tow.tie([two[0],two[1]])
		for i in job[2]:two[1].tyres[i]=null
		s.cars.board(two[0])
		two[0].on=true
		g.sim.power=1.
		for i in 300:
			g.sim.step(1./60.,1.,0.,false)
			tow.pull(1./60.)
		far[job]=g.sim.p.distance_to(road)
		s.cars.driving=null
		tow.clear()
	print("Five seconds of throttle: ",far)
	var f=far.values()
	t.test(f[0]>f[1]*1.12 and f[1]>f[2]*1.1 and f[1]>f[3]*1.1 and f[3]>f[4]*1.4 and f[2]>4.,"what hangs on the rope costs speed, more without wheels")

func caught():
	var two=hitched("pickup","coupe")
	var tow=s.cars.tow
	tow.tie(two)
	s.cars.board(two[0])
	two[0].on=true
	g.sim.power=1.
	# A post right in front of the one behind.
	var post=Tow.eye(two[1])+way*1.6
	g.sim.extra=[Vector3(post.x,post.y,.3)]
	var said=0
	for i in 60*9:
		if not tow.tied():break
		g.sim.step(1./60.,1. if i%150<110 else -1.,0.,false)
		tow.pull(1./60.)
		said=i
	var held=two[1].p.distance_to(Vector2(post.x,post.y))
	print("Rope after pulling against a post for ",said/60.," s: tied ",tow.tied()," wear ",tow.wear," at ",held," m, he at ",g.sim.p.distance_to(road))
	t.test(held>1.2 and (not tow.tied() or tow.wear<.95),"what it catches on holds it and strains the rope")
	g.sim.extra=[]
	if tow.tied():
		tow.wear=.0001
		g.sim.v=way*5.
		for i in 120:
			g.sim.step(1./60.,1.,0.,false)
			tow.pull(1./60.)
	t.test(not tow.tied() and g.sim.load_share==0. and g.sim.load_drag==0. and not tow.rope.visible,"a worn rope tears")
	s.cars.driving=null

func kept():
	var two=hitched("van","pickup")
	s.cars.tow.tie(two)
	s.cars.tow.wear=.7
	var data=bytes_to_var(var_to_bytes(s.cars.pack()))
	s.cars.unpack(data)
	var tow=s.cars.tow
	t.test(tow.tied() and is_same(tow.first,s.cars.list[0]) and is_same(tow.second,s.cars.list[1]) and is_equal_approx(tow.wear,.7) and tow.first.kind=="van","rope and kinds are kept")
	data.erase("tow")
	for c in data.list:c.erase("kind")
	s.cars.unpack(data)
	s.feel()
	t.test(not tow.tied() and s.cars.list.size()==2 and g.car.kind=="coupe","cars of old lives are still what they were")

# Caught by the wheels at this much sideways: [how it lies, turned, damage, seconds].
func thrown(kind:String,p:Vector2,side:float)->Array:
	var sim=Handling.new()
	sim.make(kind)
	sim.reset(p,0.)
	for i in 30:sim.step(1./120.,0.,0.,false)
	sim.v=Vector2(side,-6.)
	var o=sim.springs.spill
	var spin=-o.caught(side)
	if not sim.springs.tip(spin):
		for i in 200:sim.step(1./120.,0.,0.,false)
		return [0,0.,sim.damage,0.]
	sim.go_over(Vector2.RIGHT,spin)
	var most=0.
	for i in 1300:
		sim.step(1./120.,0.,0.,false)
		most=maxf(most,o.turned)
		if not o.on:return [o.how(),maxf(most,absf(o.roll)/TAU),sim.damage,i/120.]
	return [-1,most,sim.damage,11.]

# Over on its side, on its roof, right round: from how fast it was, not from a die.
func toppled():
	var flat=L.find(Vector2(700,700),6.,300,func(q):return L.slope(q).length()<.02 and L.dist(q)>60. and absf(L.road_at(q)[0])>40. and L.ground_kind(q)==L.GRASS)
	var ways=[]
	for i in 24:ways.append(thrown("coupe",flat,5.+.5*i))
	var ends=[0,0,0]
	for w in ways:
		if w[1]>0. and w[0]>=0:ends[w[0]]+=1
	var turns=[ways.slice(6,12),ways.slice(18,24)].map(func(l):return l.reduce(func(a,b):return a+b[1],0.)/6.)
	print("Caught sideways at 5 to 16.5 m/s: %d stay on their wheels; wheels, side, roof in the end %s; turns %s"%[ways.filter(func(w):return w[1]==0.).size(),ends,turns])
	t.test(ways.slice(0,4).all(func(w):return w[1]==0. and w[2]==0.) and ways.slice(6).all(func(w):return w[1]>.1),"slow it only heaves, faster it goes over")
	t.test(ends.all(func(n):return n>0) and turns[1]>turns[0],"on its side, on its roof or right round, farther the faster it was")
	t.test(ways.all(func(w):return w[0]>=0 and w[3]<10.) and ways.filter(func(w):return w[0]==2).all(func(w):return w[2]>.02),"it always comes to rest, and the roof costs metal")
	t.test(thrown("van",flat,6.)[0]>0 and thrown("coupe",flat,6.)[0]==0,"a tall van goes over where a low car does not")
	# In a life: nobody drives it until it stands again.
	stand(flat+Vector2(3.,0.))
	alone([whole("coupe",flat,0.)])
	var c=s.cars.list[0]
	g.board_car(c)
	c.on=true
	g.sim.power=1.
	g.sim.v=Vector2.RIGHT.rotated(g.sim.yaw)*8.
	g.sim.go_over(Vector2.RIGHT.rotated(g.sim.yaw),-g.sim.springs.spill.caught(8.))
	var health=s.body.health
	for i in 900:
		g._physics_process(1./120.)
		if g.sim.springs.spill.lies:break
	g._physics_process(1./120.)
	var lies=g.sim.springs.spill.lies
	t.test(lies and not c.on and s.body.health<=health and absf(g.car.body.rotation.z)>.9,"it lies there and the engine has stopped")
	var y=0.
	for q in g.sim.springs.spill.points:y=minf(y,(g.car.body.position+g.car.body.basis*Vector3(q[0].x,q[0].y,0.)).y)
	t.test(y>-.12 and g.car.body.position.y>.3,"on the ground, not in it")
	s.cars.turn_key()
	t.test(not c.on,"and does not start like that")
	g.change_seat(false)
	t.test(absf(c.get("roll",0.))>.9,"how it lies is remembered")
	stand(c.p+Vector2(1.9,0.).rotated(c.yaw))
	s.cars.unpack(bytes_to_var(var_to_bytes(s.cars.pack())))
	s.feel()
	c=s.cars.list[0]
	s.bag=[]
	s.feel()
	t.test(absf(g.car.body.rotation.z)>.9 and by.find_offer(s,"board")<0 and by.find_offer(s,"bonnet")<0 and by.find_offer(s,"boot")>=0,"loaded again it still lies there, and only the boot can be opened")
	by.take_offer(g,h,"mechanic")
	t.test(s.doing.is_empty() and c.has("roll"),"bare hands do not lift it")
	s.bag=[Items.make("crowbar")]
	s.feel()
	by.take_offer(g,h,"mechanic")
	for i in 300:g._physics_process(1./120.)
	s.feel()
	t.test(not c.has("roll") and not g.sim.springs.spill.over() and absf(g.car.body.rotation.z)<.2 and by.find_offer(s,"board")>=0,"with a crowbar it is levered back onto its wheels")

# The free drive has a button for it.
func set_right():
	g.on_action("free")
	for i in 20:g._physics_process(1./120.)
	g.sim.springs.spill.lay(g.sim.p,g.sim.yaw,PI)
	g.sim.v=Vector2.ZERO
	g._physics_process(1./120.)
	t.test(g.car.body.rotation.z>3. and h.at(h.right_rect().get_center())=="right","on its roof the button is there")
	h.action.emit("right")
	for i in 260:g._physics_process(1./120.)
	t.test(not g.sim.springs.spill.over() and absf(g.car.body.rotation.z)<.2 and h.at(h.right_rect().get_center())!="right","and it stands again")
	g.on_action("home")

func back_to_free():
	alone([whole("van",road,0.)])
	fog_and_flats()
	g.on_action("home")
	t.test(g.sim.kind=="coupe" and g.car.kind=="coupe" and g.sim.top==1. and not g.car.cargo.visible,"the free drive has its own car back")


# Fog lamps where the car has them, and a tyre that goes on the road.
func fog_and_flats():
	var kinds=[]
	for kind in ["coupe","pickup","van"]:
		g.sim.make(kind)
		if h.has_fog():kinds.append(kind)
	t.test(kinds==["coupe","pickup"],"fog lamps on the car and the pickup, not on the van")
	g.lights.fog=false
	g.on_action("fog")
	t.test(g.lights.fog,"with a switch of their own")
	g.on_action("fog")
	var c={"tyres":[{"wear":.6,"air":.9},{"wear":.6,"air":.9},{"wear":.6,"air":.9},{"wear":.6,"air":.9}]}
	var kept_=s.cars.driving
	s.cars.driving=c
	g.blow_out(3)
	t.test(c.tyres[3].air==0. and c.tyres[0].air==.9 and g.sim.flats[3]>.7 and g.sim.flats[0]<.1,"the tyre that burst is the one to change")
	s.cars.driving=kept_
	g.sim.make("coupe")
	g.sim.flats=[0.,0.,0.,0.]

# Runs the relay for some seconds; yaw(t) turns the car on its way at 8 m/s. Returns the
# changes heard, the brightest and the darkest each lamp got after the first second.
func blinking(secs:float,yaw:=Callable(),current:=1.)->Array:
	var b=g.lights.blinkers
	var heard=[]
	var most=Vector4.ZERO
	var least=Vector4.ONE
	for i in int(secs*60.):
		if yaw.is_valid():
			g.sim.yaw=yaw.call(i/60.)
			g.sim.v=Vector2.UP.rotated(g.sim.yaw)*8.
			g.sim.p+=g.sim.v/60.
		b.tick(1./60.,g.sim,current,true,true)
		if b.heard!="":heard.append([b.heard,i/60.])
		if i<60:continue
		for k in 4:
			most[k]=maxf(most[k],b.glow[k])
			least[k]=minf(least[k],b.glow[k])
	return [heard,most,least]

func signals():
	var b=g.lights.blinkers
	var sim=g.sim
	sim.make("coupe")
	sim.reset(sim.p,0.)
	g.paused=false
	h.mode="drive"
	b.reset()
	g.on_action("turn_left")
	t.test(b.turn==-1 and "stalk" in g.engine_audio.said,"the stalk sets the left signal")
	var r=blinking(20.)
	var rate=0
	for q in r[0]:rate+=int(q[0]=="tick")
	t.test(rate>=29 and rate<=31,"the relay closes ninety times a minute: %d in 20 s"%rate)
	t.test(r[1][0]>.95 and r[1][2]>.95 and r[2][0]<.05 and r[1][1]==0. and r[1][3]==0.,"both lamps on the left glow up and go dark, the right ones stay out")
	var order=true
	for i in r[0].size():order=order and r[0][i][0]==("tick" if i%2==0 else "tock")
	t.test(order,"it ticks as it closes and tocks as it opens")
	t.test(b.turn==-1,"waiting at the junction it goes on")
	g.on_action("turn_left")
	t.test(b.turn==0,"the same side again puts the stalk back")
	# A corner to the left, then straight on; then one the wrong way.
	g.on_action("turn_left")
	blinking(3.,func(at):return -PI*.5*smoothstep(1.,2.9,at))
	var during=b.turn
	blinking(1.5,func(_at):return -PI*.5)
	t.test(during==-1 and b.turn==0,"after the turn it goes out by itself, not before")
	sim.yaw=0.
	g.on_action("turn_right")
	blinking(4.,func(at):return -.5*smoothstep(0.,2.,at))
	t.test(b.turn==1,"a bend to the other side does not put it out")
	b.reset()
	sim.yaw=0.
	g.on_action("turn_right")
	blinking(5.,func(at):return .2*sin(clampf(at/2.5,0.,1.)*PI))
	t.test(b.turn==0,"nor does it stay on after changing lanes")
	# A bulb gone: the relay hurries.
	b.reset()
	sim.tails=[1.,0.]
	g.on_action("turn_right")
	r=blinking(10.)
	t.test(r[0].size()>50 and b.glow[3]==-1. and r[1][1]>.8,"with a broken lamp on that side it flashes twice as fast")
	b.reset()
	g.on_action("hazard")
	r=blinking(10.)
	t.test(r[0].size()<33 and minf(r[1][0],minf(r[1][1],r[1][2]))>.95,"the hazards flash all together at the usual pace")
	sim.tails=[1.,1.]
	b.tick(1./60.,sim,1.,false,false)
	t.test(b.hazard,"and go on with the key out and nobody inside")
	r=blinking(5.,Callable(),0.)
	t.test(r[0].is_empty() and r[1].length()<.01,"an empty battery neither lights nor clicks")
	b.reset()
	g.on_action("turn_left")
	b.tick(1./60.,sim,1.,true,false)
	t.test(b.turn==0,"getting out ends the turn signal")
	# On the ground at night, and what the fires still get.
	g.set_date(4.)
	g.weather.reset(g.climate)
	g.on_action("hazard")
	for i in 12:b.tick(1./60.,sim,1.,true,true)
	g.lights.tick(0.,g)
	var at=g.lights.glow_at
	t.test(at[4].w>1. and at[5].w>1. and at[4].x<sim.p.x and at[5].x>sim.p.x and at[4].z<sim.p.y and g.lights.glow_tint[4].y>.4,"at night each front corner throws amber light to its side")
	t.test(g.lights.FIRES==6 and g.lights.stops.size()==g.lights.BINS*g.lights.ROWS*g.lights.LAYERS,"fires keep lamps and shadows of their own")
	# The buttons.
	b.reset()
	h.size=Vector2(896,414)
	h.looks.defaults()
	var hits=[]
	for i in 3:hits.append(h.at(h.stalk_at(i)))
	t.test(hits==h.STALK,"three buttons over the steering: %s"%[hits])
	var clash=[]
	for k in ["left","right"]:
		if h.at(h.positions()[k])!=k:clash.append(k)
	t.test(clash.is_empty(),"which leave the steering free")
	h.looks.set_.signal=0
	h.looks.until.clear()
	t.test(h.at(h.stalk_at(0))=="","and can be switched off")
	h.looks.defaults()
	# Which car it was, and the battery.
	b.hazard=true
	var c={}
	s.cars.mark_lights(c)
	b.hazard=false
	var d={"hazard":true}
	s.cars.mark_lights(d)
	t.test(c.get("hazard",false) and not d.has("hazard"),"a parked car keeps its hazards on, and no other")
	for what in ["coupe","pickup","van"]:
		g.car.ready_shape(what)
		var colours=g.car.shapes[what].skin.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
		var points=g.car.shapes[what].skin.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var corners=[0,0,0,0]
		for i in colours.size():
			if absf(colours[i].r-.925)+absf(colours[i].g-.51)+absf(colours[i].b-.11)<.03:corners[int(points[i].x>0.)+2*int(points[i].z>0.)]+=1
		t.test(corners.min()>20,"%s has amber glass on all four corners %s"%[what,corners])
	b.reset()
	g.set_date(2.45)
