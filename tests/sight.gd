extends RefCounted
# PART=sight: what he sees of a house from inside it (life/sight.gd).
const Plans=preload("res://world/plans.gd")
const Rooms=preload("res://world/rooms.gd")
const Sight=preload("res://life/sight.gd")
const L=preload("res://world/land.gd")
var t
var g
var s

# A house as far as the sight asks for it, for plans that stand nowhere.
class Stand:
	const WIN:=100
	var s={}
	var floor_:=0
	var inside:=true
	var storeys={}
	var ways=[]
	var shut={}
	var game
	func key_of(_b):return Vector2i.ZERO
	func gap(id):return {"id":id}
	func covered(id):return shut.get(id,shut.get("all",false))

func _init(to):t=to

func run(tree:SceneTree):
	load("res://life/undead.gd").share=0.
	g=load("res://coast.tscn").instantiate()
	tree.root.add_child(g)
	await tree.process_frame
	g.set_physics_process(false)
	s=g.life
	s.file=""
	g.on_action("life")
	plans(preload("res://tests/homes.gd").new(t).made())
	var town=L.node(8,-8)
	g.aim=L.xyz(town.p)
	g.scene.update(town.p,110.)
	g.scene.finish()
	var it=null
	for k in g.scene.chunks:
		for q in g.scene.chunks[k].items:
			if it==null and q.get("build")!=null and q.build.use=="house":it=q
	t.test(it!=null,"a house in the test town")
	if it!=null:
		s.house.take(it)
		living()
	g.queue_free()
	await tree.process_frame

func sight_of(b:Dictionary,f:int,shut:={})->Sight:
	var h=Stand.new()
	h.s=b.merged({"p":Vector2.ZERO,"yaw":0.})
	h.floor_=f
	h.ways=Plans.outs(b)
	h.shut=shut
	h.game=g
	h.storeys[f]={"plan":Plans.plan(b,f)}
	var o=Sight.new()
	o.setup(h)
	o.enter()
	return o

# The ray itself, step by step, against the walls and closed openings: what look() has to say too.
func walked(o:Sight,to:Vector2)->bool:
	for w in o.walls:if Geometry2D.segment_intersects_segment(o.eye,to,w[0],w[1])!=null:return false
	for w in o.ways:if w[2]<.5 and Geometry2D.segment_intersects_segment(o.eye,to,w[0],w[1])!=null:return false
	return true

# Every plan there is: the quick reckoning says what the slow one does, a closed house lets no
# look out, and the wall behind which he stands comes down whole.
func plans(builds:Array):
	var asked=0
	var wrong=0
	var out_=0
	var blind=0
	var hiding=0
	var most=0
	var longest=0
	var rooms_=0
	var r=RandomNumberGenerator.new()
	r.seed=11
	for b in builds:
		for f in mini(b.floors,2):
			var o=sight_of(b,f)
			var p=o.house.storeys[f].plan
			most=maxi(most,o.rows.size())
			for k in mini(p.rooms.size(),5):
				rooms_+=1
				var room:Rect2=p.rooms[k].r
				# The best of three: what the rest of the machine does is not to count.
				var best=1<<30
				for i in 3:
					var from=Time.get_ticks_usec()
					o.look(room.get_center()+Vector2(.013,.007))
					best=mini(best,Time.get_ticks_usec()-from)
				longest=maxi(longest,best)
				for i in 24:
					var q=Vector2(r.randf_range(-.5,.5)*(b.w+6.),r.randf_range(-.5,.5)*(b.d+6.))
					# Not right at a wall or at the edge of an opening, where either may be right.
					if o.walls.any(func(w):return Geometry2D.get_closest_point_to_segment(q,w[0],w[1]).distance_to(q)<.25):continue
					var side=(q-o.eye).normalized().orthogonal()*.14
					var a=walked(o,q)
					if walked(o,q+side)!=a or walked(o,q-side)!=a:continue
					asked+=1
					if o.open_to(q)!=a:wrong+=1
				if not o.open_to(room.get_center()+room.size*.3):blind+=1
				# With the camera looking down over a wall: nothing that stands before him is high.
				for i in o.low.size():
					o.low[i]=0
					if o.behind[i].any(func(q):return q.distance_to(o.eye)<.9) and not o.hides(i):hiding+=1
			var c=sight_of(b,f,{"all":true})
			if f>0:for w in c.ways:w[2]=0.
			c.look(p.rooms[0].r.get_center()+Vector2(.013,.007))
			for i in 32:
				if c.open_to(Vector2.from_angle(i*TAU/32.)*(b.w+b.d)):out_+=1
	t.test(asked>1500 and wrong<=asked/200,"%d looks through %d rooms: %d are not what a straight line says"%[asked,rooms_,wrong])
	t.test(blind==0,"he sees across every room he stands in")
	t.test(out_==0,"doors shut and windows covered, nobody looks out")
	t.test(hiding==0 and most<255,"no wall is left standing before him, and a floor has at most %d stretches of it"%most)
	t.test(longest<12000,"one look round takes %.2f ms at most"%(longest/1000.))

# In the house he is in: what he knows, and whom he sees.
func living():
	var house=s.house
	var o=house.sight
	house.collect(0,true)
	var p=house.storeys[0].plan
	house.inside=true
	house.floor_=0
	o.known={}
	o.of=null
	o.power=0.
	var a=0
	for k in p.rooms.size():if p.rooms[k].r.get_area()>p.rooms[a].r.get_area():a=k
	var at=house.to_world(p.rooms[a].r.get_center())
	for k in 90:o.tick(1./60.,at)
	var key=house.key_of(house.s)
	t.test(o.power==1. and o.bits(key,0)>>a&1==1 and o.shade[a]==1.,"a look round a room and he knows it")
	var hid=-1
	for k in p.rooms.size():
		if not o.sees(house.to_world(p.rooms[k].r.get_center())) and o.share[k]<Sight.ENOUGH:hid=k
	t.test(hid>=0 and o.bits(key,0)>>hid&1==0 and o.shade[hid]==0.,"one he has not looked into stays dark")
	if hid<0:return
	# Two of the dead, one here and one there.
	var u=s.undead
	u.list.clear()
	for k in [a,hid]:
		var z=u.rise(house.to_world(p.rooms[k].r.get_center()+Vector2(.5,.2)),0,3)
		z.floor=0
		z.home=key
	var many=func():return u.sheets.reduce(func(n,m):return n+m.visible_instance_count,0)
	g.walker.hero.p=at
	s.at=at
	u.draw(.016)
	var with=many.call()
	o.power=0.
	u.draw(.016)
	t.test(with==1 and many.call()==2,"the one behind the wall is not drawn, outdoors the camera shows both")
	o.power=1.
	u.list.clear()
	# The front door: open it lets him see the street.
	var way=house.ways[0]
	house.set_door(0,false)
	var stand_=house.to_world(Vector2(way.x,way.z-.9))
	for k in 40:o.tick(1./60.,stand_)
	var street=house.to_world(Vector2(way.x,way.z+5.))
	var shut=o.sees(street)
	house.set_door(0,true)
	o.tick(1./60.,stand_)
	var half=o.ways.back()[2] if o.ways.back()[3]<100 else -1.
	for k in 40:o.tick(1./60.,stand_)
	t.test(not shut and o.sees(street),"a shut door ends his view, an open one does not")
	t.test(half>0. and half<1.,"and it opens little by little")
	house.set_door(0,false)
	# Walls stand or lie, none is cut aslant for good.
	for k in 90:o.tick(1./60.,at)
	t.test(range(o.low.size()).all(func(k):return o.high[k]==1.-o.low[k]) and o.low.count(1)>0 and o.low.count(0)>0,"%d stretches of wall lie, %d stand"%[o.low.count(1),o.low.count(0)])
	var before=o.high.duplicate()
	var moved=0
	for k in 240:
		o.tick(1./60.,at+Vector2.from_angle(k*.4)*.05)
		if o.high!=before:moved+=1
	t.test(moved<40,"they do not flicker while he turns on the spot (%d of 240)"%moved)
	# Somebody he sees is not hidden by a wall that stands.
	var bare=0
	for k in o.behind.size():
		for q in o.behind[k]:
			if not o.open_to(q):continue
			u.list.clear()
			var z=u.rise(house.to_world(q),0,1)
			z.floor=0
			z.home=key
			for i in 6:o.lift(1./60.)
			if o.low[k]!=1:bare+=1
			break
	u.list.clear()
	t.test(bare==0,"a wall before somebody he sees comes down")
	# Saved and read again.
	var kept=str_to_var(var_to_str(o.known))
	t.test(kept==o.known and not kept.is_empty(),"what he knows of houses is kept")
	var seen=o.recall(house.s,p).get_image()
	var dark=0
	var lit=0
	for k in p.rooms.size():
		var c=(p.rooms[k].r.get_center()+Vector2(house.s.w,house.s.d)*.5)/Sight.CELL
		if seen.get_pixelv(Vector2i(c)).r>.5:lit+=1
		else:dark+=1
	t.test(lit>0 and dark>0,"from outside over the sawn walls: %d rooms he knows, %d dark"%[lit,dark])
	# Out again: nothing of it is left.
	o.feed(g,g.lit())
	var veil=g.scene.mat.get_shader_parameter("sight").z
	house.inside=false
	for k in 30:o.tick(1./60.,at)
	o.feed(g,g.lit())
	t.test(veil==1. and o.power==0. and g.scene.mat.get_shader_parameter("sight").z==0.,"outdoors nothing is veiled")
	house.inside=true
