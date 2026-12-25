extends RefCounted
# Buildings that hide the player come down to waist height in one clean cut, the way an
# architect draws a floor. Only those that really stand between him and the camera: a wall
# he merely stands before or beside is left alone. house.gdshader draws the cut.
const L=preload("res://world/land.gd")
const Plans=preload("res://world/plans.gd")
const Rooms=preload("res://world/rooms.gd")
const Facade=preload("res://world/facade.gd")
const MOST:=6
# What stays of the walls, above the ground floor.
const STUB:=1.15
# How far off a building can still be tall enough to matter.
const REACH:=46.
# And the tallest there are.
const FAR:=100.
# Once he is in the clear a building waits this long before it rises again.
const PATIENCE:=.35

var near=[]
# Houses of many storeys that may show in the picture, whether they hide him or not:
# game.gd keeps the camera clear of them.
var tall=[]
var scan:=0.
# What he remembers of houses (life/sight.gd), null without it.
var memory=null
# The house he has just gone into and how high it still stood.
var handed:=Vector3.ZERO
# Where a building stands -> {"it": its item, "cut": height left, "wait", "fill", "task",
# "box", "node"}. Not by the item: that is a dictionary, and it changes when it is unloaded.
var down={}
# Rooms still being made for a building that is up again.
var stale=[]

func clear():
	near.clear()
	tall.clear()
	for k in down.keys():raise(k)
	for v in stale:WorkerThreadPool.wait_for_task_completion(v.task)
	stale.clear()
	scan=0.

func lower(it):
	var s=it.build
	var box={}
	var v={"it":it,"cut":top_of(s)+maxf(2.5,rise_of(s)),"wait":PATIENCE,"fill":1.,"box":box,"node":null}
	# He comes out of it: it is open already, and its rooms are still drawn.
	if memory!=null and is_same(memory.house.item,it) and memory.house.cut<v.cut:
		v.cut=memory.house.cut
		v.fill=0.
	v.task=WorkerThreadPool.add_task(func():
		box.plan=Plans.plan(s,0)
		box.arrays=Rooms.build(s,box.plan).arrays()
		,false,"rooms")
	down[s.p]=v

func raise(key:Vector2):
	var v=down[key]
	if v.node!=null:v.node.queue_free()
	elif v.task>=0:stale.append(v)
	down.erase(key)

# The ground floor, seen over the sawn walls.
func furnish(it,v,root):
	if v.node!=null or not WorkerThreadPool.is_task_completed(v.task):return
	WorkerThreadPool.wait_for_task_completion(v.task)
	v.task=-1
	var s=it.build
	var node=MeshInstance3D.new()
	node.mesh=ArrayMesh.new()
	node.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,v.box.arrays)
	var m=ShaderMaterial.new()
	m.shader=preload("res://world/rooms.gdshader")
	m.set_shader_parameter("weathering",preload("res://art/grains.png"))
	m.set_shader_parameter("ground",s.y+Plans.level(s,0))
	m.set_shader_parameter("stub",STUB-Plans.level(s,0))
	if memory!=null:memory.recollect(m,s,v.box.plan)
	v.box.clear()
	node.material_override=m
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.transform=Transform3D(Basis(Vector3.UP,-s.yaw),Vector3(s.p.x,s.y,s.p.y))
	node.visible=false
	root.add_child(node)
	v.node=node

func lit()->Array:
	var out=[]
	for v in down.values():
		if v.node!=null:out.append(v.node.material_override)
	return out

static func top_of(s:Dictionary)->float:
	return s.y+Plans.level(s,s.floors)

# Does this building stand between p, at a height, and the camera? wide: how much bigger
# than it is it counts.
static func hides(s:Dictionary,p:Vector3,toward:Vector3,wide:=0.)->bool:
	var o=Vector2(p.x,p.z)-s.p
	o=o.rotated(-s.yaw)
	var d=Vector2(toward.x,toward.z).rotated(-s.yaw)
	if s.use=="public" and under_porch(s,p,o,d,toward.y,wide):return true
	var half=Vector2(s.w,s.d)*.5+Vector2.ONE*wide
	# Already inside its outline: he stands in it, not behind it.
	if absf(o.x)<half.x and absf(o.y)<half.y:return false
	var from=0.
	var eave=.45 if s.top!="flat" else 0.
	half+=Vector2.ONE*eave
	var top=top_of(s)
	var to=(top+rise_of(s)+wide-p.y)/toward.y
	for k in 2:
		if absf(d[k])<.0001:
			if absf(o[k])>half[k]:return false
			continue
		var a=(-half[k]-o[k])/d[k]
		var b=(half[k]-o[k])/d[k]
		from=maxf(from,minf(a,b))
		to=minf(to,maxf(a,b))
	if to<=from+.05:return false
	var body=(top+wide-p.y)/toward.y
	if minf(to,body)>from+eave+.05:return true
	# Over the walls, but perhaps not over the roof: follow the look up through it.
	var t=maxf(from,body)
	while t<to:
		if p.y+t*toward.y<top+roof_at(s,o+d*t)+wide*.5:return true
		t+=.35
	return false

# The roof on columns before a bank or a museum lies outside the walls.
static func under_porch(s:Dictionary,p:Vector3,o:Vector2,d:Vector2,up:float,wide:float)->bool:
	var posts=Facade.columns(s)
	if posts.is_empty():return false
	var high=s.y+minf(Plans.level(s,s.floors)-.2,Facade.PORCH)
	for h in [-.3,.9,2.]:
		if high+h<p.y:continue
		var q=o+d*((high+h-p.y)/up)
		if absf(q.x)<absf(posts[0].x)+.7+wide and q.y>s.d*.5-.1 and q.y<s.d*.5+3.2+wide:return true
	return false

# What the roof adds to the walls: at most, and over a point of the plan. As in
# world/building.gd, roof() and the heads of the stairs.
const TILT:={"hip":.52,"ridge":.5,"gable":.62,"tin":.16,"sheet":.24}
static func rise_of(s:Dictionary)->float:
	if s.has("rise") and s.top in ["flat","sheet"]:return s.rise
	if s.top=="tin":return TILT.tin*(s.d+.45)
	if TILT.has(s.top):return TILT[s.top]*((s.d if s.w>=s.d or s.top=="ridge" else s.w)*.5+.45)
	return 2.75 if s.has("hut") else .7

static func roof_at(s:Dictionary,q:Vector2)->float:
	if s.has("rise") and s.top in ["flat","sheet"]:
		# What stands up there keeps off the edge.
		return s.rise if absf(q.x)<s.w*.5-1.6 and absf(q.y)<s.d*.5-1.4 or s.use=="hall" else .7
	if s.top=="tin":return TILT.tin*(q.y+s.d*.5+.45)
	if TILT.has(s.top):
		var along=s.w>=s.d or s.top=="ridge"
		var across=(s.d if along else s.w)*.5+.45-absf(q.y if along else q.x)
		if s.top=="hip":across=minf(across,(s.w if along else s.d)*.5+.45-absf(q.x if along else q.y))
		return TILT[s.top]*across
	if s.has("hut") and s.hut.has_point(q):return 2.75
	return .7

func gather(scene,p:Vector2,toward:Vector3,size:float):
	tall.clear()
	var lean=Vector2(toward.x,toward.z).length()/toward.y
	near.clear()
	for k in scene.chunks:
		if scene.distance_to(k,p)>FAR:continue
		for it in scene.chunks[k].items:
			if it.get("build")==null or it.gone:continue
			var s=it.build
			var d=s.p.distance_to(p)
			var high=Plans.level(s,s.floors)+rise_of(s)
			var over=high*lean+maxf(s.w,s.d)*.7
			if d<REACH or d<over:near.append(it)
			if high>12. and d<over+size*1.3:tall.append(it)

# must_see: points that open a building when it hides one of them; spots: then those that
# hide one of these open too. but: the building he is in.
func tick(dt:float,scene,must_see:Array,spots:Array,toward:Vector3,but=null,size:=30.):
	scan-=dt
	var p=Vector2(must_see[0].x,must_see[0].z)
	if scan<=0.:
		scan=.2
		gather(scene,p,toward,size)
	var must=[]
	var hidden=false
	for it in near:
		if it.gone or is_same(it,but):continue
		for q in must_see:
			if hides(it.build,q,toward,.25 if down.has(it.build.p) else 0.):
				hidden=true
				must.append(it)
				break
	if hidden:
		for it in near:
			if it.gone or is_same(it,but) or must.has(it):continue
			for q in spots:
				if hides(it.build,q,toward):
					must.append(it)
					break
	for it in must:
		if not down.has(it.build.p):
			if down.size()>=MOST:continue
			lower(it)
		down[it.build.p].wait=PATIENCE
	for k in range(stale.size()-1,-1,-1):
		if WorkerThreadPool.is_task_completed(stale[k].task):
			WorkerThreadPool.wait_for_task_completion(stale[k].task)
			stale.remove_at(k)
	for key in down.keys():
		var v=down[key]
		var it=v.it
		if it.gone or is_same(it,but):
			if not it.gone:handed=Vector3(key.x,key.y,v.cut)
			raise(key)
			continue
		furnish(it,v,scene.settlement.root)
		var low=it.build.y+STUB
		var high=top_of(it.build)+maxf(2.5,rise_of(it.build))
		if v.wait>0.:
			v.wait-=dt
			v.cut=maxf(low,v.cut-dt*maxf(5.,(v.cut-low)*11.)) if v.cut>=low else minf(low,v.cut+dt*6.)
		else:
			v.cut+=dt*maxf(6.,(v.cut-low)*7.)
			if v.cut>=high:
				raise(key)
				continue
		if v.node==null and memory!=null and is_same(memory.house.item,it) and v.fill==0.:continue
		v.fill=move_toward(v.fill,0. if v.node!=null and v.wait>0. and v.cut<low+.4 else 1.,dt*(7. if v.wait>0. else 14.))
		if v.node!=null:v.node.visible=v.fill<1.

func feed(materials:Array):
	var at=PackedVector4Array()
	var half=PackedVector2Array()
	var fill=PackedFloat32Array()
	for v in down.values():
		if at.size()>=MOST:break
		var s=v.it.build
		at.append(Vector4(s.p.x,s.p.y,v.cut,s.yaw))
		half.append(Vector2(s.w,s.d)*.5)
		fill.append(v.fill)
	var n=at.size()
	at.resize(MOST)
	half.resize(MOST)
	fill.resize(MOST)
	for m in materials:
		m.set_shader_parameter("veils",n)
		if n==0:continue
		m.set_shader_parameter("veil",at)
		m.set_shader_parameter("veil_half",half)
		m.set_shader_parameter("veil_fill",fill)
