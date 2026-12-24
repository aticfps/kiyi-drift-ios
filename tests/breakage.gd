extends RefCounted
# Checks of what gives way before a car (PART=breakage): world/breakage.gd and the part of
# drive/handling.gd that goes through things.
const L=preload("res://world/land.gd")
const Batch=preload("res://world/batch.gd")
const Breakage=preload("res://world/breakage.gd")
const Handling=preload("res://drive/handling.gd")
const FILE:="user://check_breakage.save"
var t
var g
var s

func _init(to):
	t=to

# A car of this kind meets one thing of this stuff. Returns [share of the speed left, broken,
# damage].
func meet(stuff:String,speed:float,make:="coupe",angle:=0.,times:=1)->Array:
	var kind=Breakage.STUFF[stuff]
	var from=flat
	var dir=Vector2.UP
	var car=Handling.new()
	car.make(make)
	var o=from+dir*(car.body.y+.4)
	var disc=Vector3(o.x,o.y,.3)
	car.surfaces=[disc]
	car.frail={disc:[kind.need,kind.mass,"part",Vector2i.ZERO,0,[disc]]}
	var broken=false
	var left=speed
	for n in times:
		car.reset(from,Vector2.UP.angle_to(dir)+angle)
		car.v=dir*speed
		for i in 60:
			var before=maxf(.01,car.v.dot(dir))
			car.step(1./120.,0.,0.,false)
			if not car.broke.is_empty():broken=true
			if broken or car.hit>0.:
				left=car.v.dot(dir)/before
				break
		if broken:break
	return [left,broken,car.damage]

var flat:=Vector2.ZERO

func run(tree:SceneTree):
	flat=L.find(Vector2(2212,-1549),20.,90,func(q):return absf(L.road_at(q)[0])>20. and L.slope(q).length()<.05 and L.dist(q)>40.)
	forces()
	marks()
	g=load("res://coast.tscn").instantiate()
	tree.root.add_child(g)
	g.set_physics_process(false)
	g.set_process(false)
	await tree.process_frame
	for name in [FILE,FILE+".old"]:DirAccess.remove_absolute(name)
	g.life.file=FILE
	g.on_action("free")
	s=g.scene
	world_tests()
	trees()
	bridges()
	stops()
	walls()
	saving()
	overboard()
	g.hud=null
	g.queue_free()
	await tree.process_frame

func forces():
	var through=meet("picket",10.)
	t.test(through[1] and through[0]>.95 and through[2]<.02,"a picket fence hardly slows a car")
	var wall=meet("block",10.)
	t.test(wall[1] and wall[0]<.76 and wall[0]>.2,"a block wall gives way and takes speed: %.2f of it left"%wall[0])
	var crawl=meet("block",4.)
	t.test(not crawl[1] and crawl[0]<.1,"at a crawl the wall holds")
	t.test(meet("block",5.3,"van")[1] and not meet("block",5.3,"coupe")[1],"a heavy van breaks what a light car does not")
	var slow=meet("stone",12.)[2]
	t.test(slow>0. and meet("stone",24.)[2]>=slow and meet("picket",24.)[2]<slow,"the harder the thing, the more the car suffers")
	t.test(not meet("rail",2.)[1] and meet("rail",2.,"coupe",0.,3)[1],"knocks add up")
	# Along the fence, not into it.
	var car=Handling.new()
	var o=flat+Vector2(car.body.x+.34,-1.)
	var disc=Vector3(o.x,o.y,.3)
	car.surfaces=[disc]
	car.frail={disc:[2.2,26.,"part",Vector2i.ZERO,0,[disc]]}
	car.reset(flat,0.)
	car.v=Vector2(.8,-9.)
	var broke=false
	for i in 100:
		car.step(1./120.,0.,0.,false)
		broke=broke or not car.broke.is_empty()
	t.test(not broke,"scraping along a fence does not break it")
	# Pushing from a standstill.
	car=Handling.new()
	car.reset(flat,0.)
	car.surfaces=[Vector3(flat.x,flat.y-2.7,.3)]
	car.frail={car.surfaces[0]:[.8,9.,"part",Vector2i.ZERO,0,[car.surfaces[0]]]}
	for i in 360:
		car.step(1./120.,1.,0.,false)
		if not car.broke.is_empty():broke=true
	t.test(broke,"a car can lean on a picket until it gives")

func marks():
	var b=Batch.new()
	b.box(Vector3(9,0,0),Vector3.ONE,Color.RED)
	var from=b.verts.size()
	b.box(Vector3(1,.5,0),Vector3(1,1,.1),Color.RED)
	b.part(from,"picket",Vector3(1,0,0),[[1.,0.,.3]])
	b.place(0,Vector3.ZERO,Basis(Vector3.UP,PI*.5),Vector3(10,2,20))
	var part=b.parts[0]
	t.test(part.at.distance_to(Vector3(10,2,19))<.001 and part.solids[0][0].distance_to(Vector3(10,2,19))<.001,"a part moves with what it is built in")
	part.solids=[]
	var kept=Breakage.pack(b,part)
	t.test(kept.count==36 and Array(kept.verts).all(func(v):return absf(v.x)<.51 and absf(v.z)<.06 and v.y>-.01 and v.y<1.01),"it is kept upright and unturned, around its foot")
	b.cut(from)
	t.test(b.parts.is_empty(),"what is cut off takes its mark along")

# The nearest standing thing of this stuff that has room before it: [key, entry, number, direction].
# room: how far it must be able to go before it meets something.
func seek(stuffs:Array,room:=0.)->Array:
	var towns=[]
	for i in range(-3,4):
		for j in range(-3,4):
			var n=L.node(i,j)
			if not n.is_empty() and n.size>0:towns.append(n.p)
	towns.sort_custom(func(a,b):return a.length()<b.length())
	for p in towns:
		t.teleport(g,p)
		for k in s.chunks:
			var e=s.chunks[k]
			for i in e.parts.size():
				var part=e.parts[i]
				if not part.stuff in stuffs or part.solids.size()<2 or s.breakage.wrecks.get(k,{}).has(i):continue
				var q=Vector2(part.at.x,part.at.z)
				if L.slope(q).length()>.15 or s.distance_to(k,p)>90.:continue
				var about=s.solids_near(q,9.)
				for a in 24:
					var d=Vector2.from_angle(a*TAU/24.)
					var clear=L.dist(q-d*7.)>4.
					# Across the fence, not along it.
					var line=Vector2(part.solids.back().x-part.solids[0].x,part.solids.back().y-part.solids[0].y)
					if line.length()>.2 and absf(line.normalized().cross(d))<.7:clear=false
					for o in about:
						var rel=Vector2(o.x,o.y)-(q-d*3.)
						if not s.breakage.frail.has(o) and absf(rel.cross(d))<o.z+1.2 and rel.dot(d)>-6. and rel.dot(d)<3.6+o.z:
							clear=false
							break
					if clear and (room<=0. or s.breakage.space(q,d,part.solids)>=room):return [k,e,i,d]
	return []

func drive_at(q:Vector2,d:Vector2,speed:float,frames:=200):
	g.sim.reset(q-d*7.,Vector2.UP.angle_to(d))
	g.sim.v=d*speed
	g.aim=L.xyz(q)
	for i in frames:g._physics_process(1./120.)

func world_tests():
	var tops=0
	for stuff in ["picket","rail"]:
		var found=seek([stuff])
		t.test(not found.is_empty(),"there is a %s to be found"%stuff)
		if found.is_empty():continue
		var part=found[1].parts[found[2]]
		var q=Vector2(part.at.x,part.at.z)
		t.test(part.solids.all(func(o):return s.breakage.frail.has(o)),"its discs can give way")
		drive_at(q,found[3],12.)
		t.test(s.breakage.wrecks.get(found[0],{}).has(found[2]),"the %s breaks"%stuff)
		if not s.breakage.wrecks.get(found[0],{}).has(found[2]):
			print(part.at," ",part.solids," ",g.sim.p," ",g.sim.v," ",found[3]," ",s.breakage.wrecks," ",g.paused," ",g.hud.mode)
			continue
		t.test(part.solids.all(func(o):return s.broken.has(o) and not s.obstacles.has(o)),"and is no longer in the way")
		t.test(found[1].heaps.has(found[2]) and s.breakage.moving.is_empty(),"its pieces lie on the ground")
		var node=found[1].heaps.get(found[2])
		if node!=null:
			var box=node.mesh.get_aabb()
			t.test(box.size.y<.9 and box.position.y>-.4,"flat, not in the air: %.2f m"%box.size.y)
		# Away and back.
		var before=s.breakage.wrecks[found[0]][found[2]].duplicate()
		s.unload(found[0])
		t.test(part.solids.all(func(o):return not s.breakage.frail.has(o)),"a chunk takes its entries along")
		var data=s.generate(found[0])
		s.apply(data)
		var verts=data.pieces[part.from/s.SLICE][0][Mesh.ARRAY_VERTEX]
		t.test(verts[part.from%s.SLICE].distance_to(part.at)<.01,"the chunk no longer draws it")
		var again=s.chunks[found[0]]
		t.test(again.heaps.has(found[2]) and s.breakage.wrecks[found[0]][found[2]]==before and part.solids.all(func(o):return not s.obstacles.has(o)),"it still lies there when the chunk returns")
		if node!=null and again.heaps.has(found[2]):t.test(again.heaps[found[2]].position.is_equal_approx(part.at),"in the same place")
		s.breakage.use({})
		t.test(s.breakage.wrecks.is_empty() and part.solids.all(func(o):return s.obstacles.has(o)) and again.heaps.is_empty(),"ARACI TOPARLA puts it up again")
	# Something heavy is pushed along and stays in the way.
	var bin=seek(["bin","hay"],2.)
	t.test(not bin.is_empty(),"a bin or a bale stands somewhere")
	if bin.is_empty():return
	var part=bin[1].parts[bin[2]]
	var at=Vector2(part.at.x,part.at.z)
	var first=s.breakage.strike(part.solids[0],bin[3],6.)
	for i in 240:s.breakage.tick(1./120.)
	var lies=s.breakage.frail.keys().filter(func(o):return s.breakage.frail[o][3]==bin[0] and s.breakage.frail[o][4]==bin[2] and s.breakage.frail[o][2]=="part")
	t.test(first!="" and lies.size()==part.solids.size() and lies.all(func(o):return s.obstacles.has(o)),"what is heavy is shoved and stays an obstacle")
	var gone=Vector2(lies[0].x,lies[0].y).distance_to(Vector2(part.solids[0].x,part.solids[0].y))
	t.test(gone>.2 and gone<3.,"by %.1f m"%gone)
	# Forgotten once: a barrier a car had touched kept the headlights off everything behind it.
	var high=part.solids.map(func(o):return s.tops.get(o,-1.))
	t.test(lies.all(func(o):return s.tops.get(o,99.)<2.4 and high.any(func(h):return is_equal_approx(h,s.tops[o]))),"it is as high as before, so that lamps shine over it: %s"%[lies.map(func(o):return s.tops.get(o,99.))])
	t.test(bin[1].items.filter(func(o):return o.kind=="pile").all(func(o):return o.solids.all(func(q):return s.tops.get(q,99.)<2.4)),"a wood pile tells its height as well")
	s.breakage.strike(lies[0],bin[3],6.)
	for i in 240:s.breakage.tick(1./120.)
	var later=s.breakage.frail.keys().filter(func(o):return s.breakage.frail[o][3]==bin[0] and s.breakage.frail[o][4]==bin[2] and s.breakage.frail[o][2]=="part")
	t.test(later.size()==lies.size() and Vector2(later[0].x,later[0].y).distance_to(at)>gone and not s.obstacles.has(lies[0]),"and can be shoved again")

# A place on the deck of a real bridge over deep water: [point, way of the road, out over the
# rail]. Where one starts is written down here; the rest is followed along the road.
func on_deck(from:Vector2,dir:Vector2)->Array:
	var q=from
	for i in 80:
		var r=L.road_at(q)
		var way=Vector2(r[4],r[5])
		if way.dot(dir)<0.:way=-way
		dir=way
		q=L.on_axis(q,r)+way*2.
		if L.on_bridge(q) and L.dist(q)<-14.:return [q,dir,dir.orthogonal()]
	return []

const STEEL:=[Vector2(-9240.5,9626.655),Vector2(.939198,-.343375)]
const ARCHES:=[Vector2(-5166.798,1704.384),Vector2(.966394,-.257064)]

# How hard it hit anything on the way.
func over_rail(at:Array,speed:float,steep:=.6,frames:=130,out:=-2.)->float:
	var aim=(at[1]*.8+at[2]*steep).normalized()
	g.sim.reset(at[0]-at[1]*2.+at[2]*out,Vector2.UP.angle_to(aim))
	g.sim.power=1.
	g.sim.v=aim*speed
	g.aim=L.xyz(at[0])
	var met=0.
	for i in frames:
		g._physics_process(1./120.)
		met=maxf(met,g.sim.hit)
		if g.sim.sunk>0.:break
	return met

func bridges():
	s.breakage.use({})
	var holds=meet("railing",5.)
	var gives=meet("railing",9.)
	t.test(not holds[1] and gives[1],"a steel railing holds a slow car and not a fast one")
	t.test(not meet("parapet",8.)[1] and meet("parapet",14.)[1] and meet("balustrade",6.)[1],"a stone parapet takes more than that, a wooden rail less")
	for one in [[STEEL,"railing"],[ARCHES,"parapet"]]:
		var at=on_deck(one[0][0],one[0][1])
		t.test(not at.is_empty(),"there is a bridge over deep water")
		if at.is_empty():continue
		t.teleport(g,at[0])
		var there=0
		for k in s.chunks:
			for part in s.chunks[k].parts:
				if part.stuff!=one[1]:continue
				there+=1
				if not part.solids.all(func(o):return s.breakage.frail.has(o) and s.obstacles.has(o)):there=-9999
		t.test(there>8,"its sides stand in pieces that can break: %d"%there)
		# Slowly along the edge nobody falls.
		var met=over_rail(at,7.,.5,240,1.6)
		t.test(met>1. and s.breakage.wrecks.is_empty() and L.on_bridge(g.sim.p) and g.sim.sunk==0.,"the %s keeps a slow car on the bridge"%one[1])
		over_rail(at,20.,1.3,420)
		t.test(not s.breakage.wrecks.is_empty() and g.sim.sunk>0. and L.drive_dist(g.sim.p)<-2.45,"a fast one goes through the %s and into the water"%one[1])
		if g.sim.sunk<=0.:continue
		t.test(g.sim.plunged>3. and g.sim.springs.y<.6 and g.sim.p.distance_to(at[0])<30.,"it fell there, at %.1f m/s"%g.sim.plunged)
		t.test(not g.can_walk() or g.sim.sunk<=0.,"in the free drive nobody gets out into the river")
		for i in 300:g._physics_process(1./120.)
		t.test(g.sim.sunk>2. and g.sim.springs.y<-.4 and absf(L.road_at(g.sim.p)[0])>5.,"it floats low beside the bridge")
		for i in 420:g._physics_process(1./120.)
		t.test(g.sim.sunk==0. and L.on_bridge(g.sim.p) and g.sim.power==1. and g.sim.springs.y>1.5,"and stands on the bridge again")
		s.breakage.use({})
	# A stream under a small bridge is waded, by a man and by a car.
	var brook=Vector2(-185.693,-3823.131)
	var way=Vector2(.868105,-.496381)
	t.test(L.on_bridge(brook) and L.dist(brook)>-Handling.DEEP and L.dist(brook)<-2.45,"a small bridge crosses a stream")
	t.teleport(g,brook)
	for side in [1.,-1.]:
		var car=Handling.new()
		car.reset(brook+way.orthogonal()*side*6.,Vector2.UP.angle_to(way))
		car.springs.y=2.6
		car.springs.fresh=false
		var least=0.
		var before=car.p
		for i in 500:
			car.step(1./120.,1. if i>200 else 0.,0.,false)
			least=maxf(least,car.p.distance_to(before))
			before=car.p
		t.test(car.sunk==0. and least<.3 and L.drive_dist(car.p)>-2.6,"what falls into it stands in the water and drives out")
	# Boards that fall into the water swim, iron and stone do not stay on it.
	var at=on_deck(STEEL[0],STEEL[1])
	if not at.is_empty():
		var out=at[2]
		var foot=L.xyz(at[0]+out*4.55,.03)
		for stuff in ["railing","balustrade"]:
			var b=Batch.new()
			b.box(foot+Vector3(0,.5,0),Vector3(.1,1.,.1),Color.RED)
			b.part(0,stuff,foot,[[foot.x,foot.z,.28]])
			b.parts[0].solids=[]
			var ends=Breakage.plan(Breakage.pack(b,b.parts[0]),[out.angle(),14.,9.],3)
			var y=ends[0].end.origin.y
			t.test(y<-1. if stuff=="railing" else y>-.1 and y<.3,"a piece of a %s ends at %.1f m"%[stuff,y])

func stops():
	for stuff in ["booth","shelter"]:
		t.test(Breakage.STUFF[stuff].need>4.,"a bus stop is no picket fence")
	var found=seek(["booth"])
	t.test(not found.is_empty(),"a bus stop stands at a village")
	if found.is_empty():return
	var part=found[1].parts[found[2]]
	var q=Vector2(part.at.x,part.at.z)
	drive_at(q,found[3],17.)
	t.test(s.breakage.wrecks.get(found[0],{}).has(found[2]) and part.solids.all(func(o):return not s.obstacles.has(o)),"a car brings it down")
	for i in 200:s.breakage.tick(1./120.)
	var node=found[1].heaps.get(found[2])
	t.test(node!=null and node.mesh.get_aabb().size.y<1.6,"it lies there in blocks")
	var ends=Breakage.plan(part,s.breakage.wrecks[found[0]][found[2]],Breakage.seed_of(found[0],found[2]))
	var pad=Breakage.STUFF.booth.pad
	t.test(ends.size()>15 and ends.all(func(o):
		var on=part.basis.inverse()*(o.end.origin-part.at)
		return not pad.has_point(Vector2(on.x,on.z)) or on.y>.07),"on its slab, not in it")
	s.breakage.use({})

func walls():
	var house=null
	for obj in s.settlement.structures:
		if obj.kind=="house" and obj.build!=null and obj.health>0.:house=obj
	t.test(house!=null,"a house stands near")
	if house==null:return
	var spot=s.settlement.spot_of(house)
	var at=Vector3(house.build.w*.5,.8,0.)
	s.settlement.mark(house,at,Vector3(-1,0,0),.3)
	var one=house.marks[0][2]
	t.test(house.heap!=null and house.heap.mesh.get_faces().size()>0 and house.node.material_override==house.paint,"what falls out of a wall lies at its foot")
	s.settlement.mark(house,at+Vector3(0,0,.3),Vector3(-1,0,0),.3)
	t.test(house.marks.size()==1 and house.marks[0][2]>one,"a second blow on the same spot goes deeper")
	s.settlement.mark(house,at+Vector3(0,0,3.),Vector3(-1,0,0),.3)
	t.test(house.marks.size()==2,"elsewhere it makes a hole of its own")
	# Away and back.
	var key=null
	for k in s.chunks:
		if s.chunks[k].items.any(func(o):return is_same(o,house)):key=k
	var deep=house.marks[0][2]
	s.unload(key)
	s.apply(s.generate(key))
	var again=s.settlement.structures.filter(func(o):return o.kind=="house" and s.settlement.spot_of(o)==spot)
	t.test(again.size()==1 and again[0].marks.size()==2 and absf(again[0].marks[0][2]-deep)<.02 and again[0].heap!=null,"the hole is still there when the house returns")
	s.settlement.restore(s)
	t.test(again[0].marks.is_empty() and again[0].heap==null and s.settlement.scars.is_empty(),"ARACI TOPARLA mends the wall")

# In a life the car is lost and the driver swims.
func overboard():
	var at=on_deck(STEEL[0],STEEL[1])
	if at.is_empty():return
	g.on_action("life")
	var life=g.life
	t.teleport(g,at[0])
	var c=load("res://tests/cars.gd").whole()
	c.p=at[0]
	c.yaw=0.
	c.kind="coupe"
	c.seen=life.time
	life.cars.list=[c]
	g.board_car(c)
	c.on=true
	over_rail(at,20.,1.3,420)
	t.test(g.sim.sunk>0. and not c.on,"off the bridge the engine drowns")
	if g.sim.sunk<=0.:return
	t.test(g.can_walk(),"the driver can get out at once")
	for i in 700:
		g._physics_process(1./120.)
		if g.walker.active:break
	t.test(g.walker.active and life.cars.driving==null and life.cars.list.is_empty(),"when it fills he is out, and the car is lost")
	for i in 30:g._physics_process(1./120.)
	t.test(life.swimming and life.over=="","he swims")
	for i in 900:
		g._physics_process(1./120.)
		if g.sim.sunk==0.:break
	t.test(g.sim.sunk==0. and not g.car.visible,"until it has gone under")
	for name in [FILE,FILE+".old"]:DirAccess.remove_absolute(name)

func trees():
	var wood=L.find(Vector2(900,400),30.,90,func(q):return L.sample(q)[3]>.6 and L.slope(q).length()<.12 and L.dist(q)>60. and absf(L.road_at(q)[0])>12.)
	t.teleport(g,wood)
	var small=[]
	var large=[]
	for o in s.breakage.frail:
		var row=s.breakage.frail[o]
		if row[2]!="tree":continue
		var tree=s.chunks[row[3]].trees[row[4]]
		if tree[3]<4. and small.is_empty():small=[o,row,tree]
		if tree[3]>6. and large.is_empty():large=[o,row,tree]
	t.test(not small.is_empty() and not large.is_empty(),"young trees can be run down")
	if small.is_empty() or large.is_empty():return
	t.test(small[1][0]<6. and large[1][0]>11.,"the taller the tree, the more it takes: %.1f and %.1f m/s"%[small[1][0],large[1][0]])
	var tall=0
	for k in s.chunks:
		for tree in s.chunks[k].trees:
			if tree[3]>Breakage.SLIM and s.breakage.frail.has(Vector3(tree[0].x,tree[0].y,.3)):tall+=1
	t.test(tall==0,"a grown tree stands")
	var key=small[1][3]
	t.test(s.breakage.strike(small[0],Vector2.RIGHT,8.)=="tree" and s.windfall.felled[key].has(small[1][4]) and s.chunks[key].down.has(small[1][4]),"it comes down as a storm would bring it down")
	for i in 400:s.windfall.tick(1./60.,g.climate,Vector2.ZERO,Vector2.ZERO,[])
	var stem=s.chunks[key].down[small[1][4]].solids
	t.test(stem.all(func(o):return s.breakage.frail.has(o)),"its thin stem does not stop the car")

func saving():
	g.on_action("life")
	t.test(is_same(s.breakage.wrecks,g.life.wrecked),"survival has broken things of its own")
	g.life.wrecked[Vector2i(3,4)]={2:[1.,5.,9.]}
	g.life.scars[Vector2i(1,2)]=[[0.,1.,0.,1.,0.,.5]]
	t.test(is_same(s.settlement.scars,g.life.scars),"and walls with holes of its own")
	var packed=g.life.pack()
	t.test(packed.get("scars",{}).has(Vector2i(1,2)),"holes are saved")
	t.test(packed.get("wrecked",{}).has(Vector2i(3,4)) and packed.get("standing",0)==g.life.STANDING,"they are saved")
	for name in [FILE,FILE+".old"]:DirAccess.remove_absolute(name)
