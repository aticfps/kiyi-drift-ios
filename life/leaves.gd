extends Node3D
# The doors of the house at hand, each leaf a thing of its own that turns on its hinge. From
# outside a shut door is part of the house (world/building.gd); once it moves, or he is inside,
# the leaf here takes its place, and the opening behind it shows the room.
# life/indoors.gd knows which doors are open, life/grip.gd how he works them.
const Batch=preload("res://world/batch.gd")
const Plans=preload("res://world/plans.gd")
const Rooms=preload("res://world/rooms.gd")
const Building=preload("res://world/building.gd")
const Leaf=preload("res://life/leaf.gd")
const HIGH:=2.05
const THICK:=.045
const STEEL:=Color("77828a")
const DARK:=Color("4a5257")
# After this long nobody waits for a leaf any more.
const PATIENCE:=1.1
var house
var mat:ShaderMaterial=null
# Way in -> its leaves; what they looked like when they were made.
var all:=[]
var made:=[]
var since:=[]

func setup(to):
	house=to
	mat=ShaderMaterial.new()
	mat.shader=house.mat.shader
	mat.set_shader_parameter("weathering",preload("res://art/grains.png"))

func clear():
	for list in all:for o in list:o.node.queue_free()
	all=[]
	made=[]
	since=[]
	eaves=PORCH
	under=-1

# The leaves of every way in, as they stand.
func build():
	clear()
	for k in house.ways.size():
		all.append(hang(k))
		made.append(look_of(k))
		since.append(9.)
		snap(k)
	mat.set_shader_parameter("ground",house.s.y+Plans.FLOOR)

func look_of(k:int)->Array:return [house.state(k).get("plate",false),house.is_broken(k)]

# Which way it opens and how far: into the room where there is place for it, out of a shop.
func hang(k:int)->Array:
	var o=house.ways[k]
	var s=house.s
	var n=2 if o.w>1.4 else 1
	var wide=o.w/n-.01
	var slides:bool=o.k=="market"
	var outward:bool=o.k in ["shop","show","public"]
	var list=[]
	var z:float=o.z-(.075 if outward else (.05 if slides else .15))
	var first=1. if (int(s.seed)+k)%2==0 else -1.
	if n==1 and not outward and room_for(o,first,wide)<room_for(o,-first,wide):first=-first
	for i in n:
		var side=first if n==1 else (-1. if i==0 else 1.)
		var leaf=Leaf.new()
		leaf.hinge=house.to_world(Vector2(o.x+side*o.w*.5,z))
		leaf.along=Vector2(-side,0.).rotated(s.yaw)
		leaf.out=(Vector2.DOWN if outward else Vector2.UP).rotated(s.yaw)
		leaf.wide=wide
		leaf.low=s.y+Plans.FLOOR
		leaf.slides=slides
		leaf.most=1.62 if outward else clampf(room_for(o,side,wide),.9,1.72)
		leaf.heavy=o.k in ["core","public","side","market"] or house.state(k).get("plate",false)
		leaf.sag=.045*side if house.is_broken(k) else 0.
		var node=MeshInstance3D.new()
		node.mesh=shape(k,wide,side)
		node.material_override=mat
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.visible=false
		add_child(node)
		leaf.node=node
		list.append(leaf)
	return list

# How far it turns before it meets a wall or a cupboard. side: where its hinge is.
func room_for(o:Dictionary,side:float,wide:float)->float:
	var from=Vector2(o.x+side*o.w*.5,o.z-Plans.OUTER)
	var free=0.
	for i in range(3,18):
		var a=i*.1
		var d=Vector2(-side*cos(a),-sin(a))
		for f in [.45,.75,1.]:
			var q=from+d*wide*f
			for r in house.storeys[0].rects:
				if r.grow(.02).has_point(q) and q.y<o.z-Plans.OUTER-.02:return free
		free=a
	return free

func shape(k:int,wide:float,side:float)->ArrayMesh:
	var b=Batch.new()
	var o=house.ways[k]
	var look=Building.door_look(house.s,o)
	var col:Color=look[0]
	b.tag=Vector2(10.,0.)
	b.chill=.45
	var glazed:bool=look[2]
	var mid=Vector3(wide*.5,HIGH*.5,0)
	var stile=.11
	if glazed:
		# A frame round a pane, a plate to push below.
		for x in [stile*.5,wide-stile*.5]:b.box(Vector3(x,HIGH*.5,0),Vector3(stile,HIGH,THICK),col)
		for y in [[.16,.32],[HIGH-.07,.14],[1.02,.1]]:b.box(Vector3(wide*.5,y[0],0),Vector3(wide-stile*2.,y[1],THICK),col*.95)
		b.box(Vector3(wide*.5,(1.02+HIGH)*.5-.02,0),Vector3(wide-stile*2.,HIGH-1.24,.012),Color("3b4c51"))
		b.box(Vector3(wide*.5,.65,0),Vector3(wide-stile*2.,.66,.012),Color("3b4c51"))
	else:
		b.box(mid,Vector3(wide,HIGH,THICK),col)
		for y in [.3,.7]:
			for z in [-1.,1.]:b.box(Vector3(wide*.5,HIGH*y,z*(THICK*.5+.004)),Vector3(wide*.68,HIGH*.3,.01),col*.82)
	var brass=Color("b9a878")
	for z in [-1.,1.]:
		if o.k=="market" or o.k=="public":b.box(Vector3(wide-.07,1.08,z*.055),Vector3(.035,.5,.035),brass*.9)
		else:
			b.box(Vector3(wide-.07,1.02,z*.03),Vector3(.05,.2,.02),brass*.8)
			b.box(Vector3(wide-.12,1.03,z*.06),Vector3(.13,.03,.03),brass)
	for y in [.28,1.02,1.78]:b.box(Vector3(.015,y,0),Vector3(.035,.11,THICK+.02),DARK)
	if house.state(k).get("plate",false):
		for z in [-1.,1.]:
			b.box(Vector3(wide*.5,HIGH*.5,z*.04),Vector3(wide-.1,HIGH-.22,.02),STEEL)
			for y in [.18,1.04,1.86]:b.box(Vector3(wide*.5,y,z*.056),Vector3(wide-.05,.07,.02),DARK)
	if house.is_broken(k):
		# Split along the lock, a board gone.
		for z in [-1.,1.]:
			b.box(Vector3(wide-.2,1.12,z*(THICK*.5+.012)),Vector3(.09,.62,.008),Color("14120f"),Basis(Vector3.BACK,.22))
			b.box(Vector3(wide*.42,.62,z*(THICK*.5+.012)),Vector3(.05,.5,.008),Color("1d1812"),Basis(Vector3.BACK,-.4))
	Rooms.mark(b,0,house.sight.rows_of([[house.shape(house.gap(k))]])[0])
	return b.mesh()

# As the house says it is, at once.
func snap(k:int):
	if k>=all.size():return
	for o in all[k]:
		o.least=0.
		o.far=1.
		o.jump(1. if house.is_open(k) else 0.)
	since[k]=9.

# Towards what the house says, in a manner.
func work(k:int,delay:float,secs:float,how:String):
	if k>=all.size():return
	var open=house.is_open(k)
	for i in all[k].size():all[k][i].work(1. if open else 0.,delay+.05*i,secs,how)
	since[k]=-delay

# Burst open from outside.
func fly(k:int):
	if k>=all.size():return
	for o in all[k]:
		o.jump(0.)
		o.work(1.,0.,.34,"haste")

func shake(k:int,much:=1.):
	if k<all.size():
		for o in all[k]:o.shaken=maxf(o.shaken,much)

# Is there a way through? Not before the leaf is well out of it.
func clear_of(k:int)->bool:
	if k>=all.size():return house.is_open(k)
	# While it falls shut there is still room, as long as it stands wide.
	if not house.is_open(k):return all[k].all(func(o):return o.moving() and o.turn>.3 and not o.slides)
	return since[k]>PATIENCE or all[k].all(func(o):return o.turn>.55)

func any()->bool:return all.any(func(list):return list.any(func(o):return o.turn>.002 or o.moving()))

func tick(dt:float):
	if all.size()!=house.ways.size():return
	for k in all.size():
		since[k]+=dt
		if made[k]!=look_of(k):
			var was=all[k]
			all[k]=hang(k)
			for i in was.size():
				all[k][i].jump(was[i].turn)
				if was[i].moving():all[k][i].work(was[i].goal,was[i].wait,was[i].secs*(1.-was[i].t),was[i].how)
				was[i].node.queue_free()
			made[k]=look_of(k)
		var here=[]
		if all[k].any(func(o):return o.turn>.02 or o.moving()):here=bodies(k)
		for o in all[k]:
			o.least=0.
			o.far=1.
			if not o.slides:o.give_way(here,dt,push)
			var word=o.tick(dt)
			if word!="" and o==all[k][0]:sounds(o,word)

# --- Those in the way ----------------------------------------------------------------------

# [place, the one it is] near this door; null for him.
func bodies(k:int)->Array:return those_near(house.to_world(Vector2(house.ways[k].x,house.ways[k].z)),2.4)

func those_near(at:Vector2,far:float)->Array:
	var out=[]
	var walker=house.game.walker
	if walker.active and walker.hero.p.distance_to(at)<far:out.append([walker.hero.p,null])
	for q in house.life.undead.list+house.life.folk.list:
		if q.get("floor",-1)<=0 and q.p.distance_to(at)<far:out.append([q.p,q])
	return out

# Moves one of them out of the way, if there is room.
func push(b:Array,step:Vector2)->bool:
	var walker=house.game.walker
	if b[1]==null:
		var was:Vector2=walker.hero.p
		walker.move(step)
		return walker.hero.p.distance_to(was)>step.length()*.5
	if house.hits_on(0,b[1].p+step,.2):return false
	b[1].p+=step
	return true

# What one hears of it: the latch, the leaf and the frame, no creaking (it chimed).
func sounds(o,word:String):
	var fx=house.game.fx
	var soft:bool=o.how=="quiet"
	var wild_:bool=o.how=="haste"
	match word:
		"go":
			if o.slides:fx.play_sound("door_slide",.12 if soft else .3,1.2 if wild_ else 1.)
			elif o.opening():
				if soft:fx.play_sound("door_handle",.1,.94)
				elif o.heavy and not wild_:fx.play_sound("door_groan",.36,randf_range(.96,1.04))
				else:fx.play_sound("door_open%d"%(randi()%2),.5 if wild_ else .34,1.15 if wild_ else randf_range(.95,1.05))
		"stop":
			if wild_:fx.play_sound("door_slam",.4,1.15)
		"shut":
			if soft:fx.play_sound("door_handle",.1,.85)
			elif wild_:
				fx.play_sound("door_slam",.75,1.)
				# The dead hear it too.
				house.life.sound(o.hinge,12.)
			elif o.heavy:fx.play_sound("door_boom",.5,randf_range(.96,1.04))
			else:fx.play_sound("door_shut%d"%(randi()%3),.42,randf_range(.94,1.05))

# --- The picture ---------------------------------------------------------------------------

# Height the roof over a door still stands at, and which door that is.
var eaves:=PORCH
var under:=-1
# How much of a leaf stands up over walls cut low, so that one sees what his hand is on.
var handy:=0.
const PORCH:=3.25
func porch()->Vector4:
	var walker=house.game.walker
	var q:Vector2=house.to_own(walker.hero.p)
	var at=-1
	if walker.active and not house.inside:
		for k in house.ways.size():
			var w=house.ways[k]
			var deep={"home":2.1 if house.s.use=="house" else 0.,"core":1.5,"public":2.7}.get(w.k,0.)
			var wide=2.9 if w.k=="public" else w.w*.5+.8
			if deep>0. and absf(q.x-w.x)<wide and q.y>w.z-.4 and q.y<w.z+deep+(.4 if under==k else 0.):at=k
	if at>=0 and (under<0 or eaves>=PORCH):under=at
	eaves=move_toward(eaves,1.05 if at>=0 and at==under else PORCH,house.game.get_process_delta_time()*8.)
	if eaves>=PORCH:
		if at<0:under=-1
		return Vector4.ZERO
	var o=house.ways[under]
	return Vector4(o.x,2.75 if o.k=="public" else o.w*.5+.8,eaves,PORCH+.1)

func draw(stub:float):
	if all.is_empty():return
	var inside=house.inside
	mat.set_shader_parameter("whole",0. if inside else 1.)
	mat.set_shader_parameter("stub",0. if inside else stub)
	mat.set_shader_parameter("indoors",1. if inside else 0.)
	var task=house.life.grip.task
	var busy:bool=inside and not task.is_empty() and all.has(task.leaves)
	handy=move_toward(handy,1.3 if busy else 0.,house.game.get_process_delta_time()*(7. if busy else 3.))
	mat.set_shader_parameter("handy",handy)
	var taken=0
	var holes=[]
	for k in all.size():
		var out_=inside or all[k].any(func(o):return o.turn>.002 or o.moving())
		for o in all[k]:o.node.visible=out_ and (not inside or house.floor_==0)
		if not out_:continue
		taken|=1<<k
		var w=house.ways[k]
		holes.append(Vector4(w.x,w.w*.5,Plans.FLOOR,Plans.FLOOR+HIGH+.04))
	var g=house.game
	# The rooms behind an open door, without the walls the house draws itself.
	var show=not inside and not house.leaving and any()
	var box=Vector4(house.s.p.x,house.s.p.y,house.s.w*.5,house.s.d*.5) if show else Vector4.ZERO
	g.tell(house.mat,&"shell",box)
	g.tell(house.mat,&"shell_way",Vector2.from_angle(house.s.yaw))
	var light=Vector4.ZERO
	var widest=-1.
	if show:
		for k in all.size():
			for o in all[k]:
				if o.turn>widest and (o.turn>.002 or o.moving()):
					widest=o.turn
					var w=house.ways[k]
					var p:Vector2=house.to_world(Vector2(w.x,w.z-.2))
					light=Vector4(p.x,p.y,1.4+2.9*widest,maxf(.6,widest))
					g.tell(house.mat,&"shell_door",Vector2(w.x,w.w*.5+.012))
	g.tell(house.mat,&"door_light",light)
	var skin=house.skin
	if skin==null:return
	skin.set_shader_parameter("porch",porch())
	skin.set_shader_parameter("ajar",taken)
	skin.set_shader_parameter("holes",0 if inside else holes.size())
	while holes.size()<3:holes.append(Vector4.ZERO)
	skin.set_shader_parameter("hole",PackedVector4Array(holes))
	skin.set_shader_parameter("hole_z",house.s.d*.5)
