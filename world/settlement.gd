extends RefCounted
const L=preload("res://world/land.gd")
const Batch=preload("res://world/batch.gd")
const Flora=preload("res://world/flora.gd")
var root
var mat
var entries={}
var structures=[]
var wires=[]
var fragments=[]
var moving=[]
var rng=RandomNumberGenerator.new()

func init(parent,material):
	root=parent
	mat=material
	intact.shader=preload("res://world/house.gdshader")
	intact.set_shader_parameter("weathering",preload("res://art/grains.png"))
	shelter=intact.duplicate()
	rng.seed=7162
	for i in 44:
		var b=Batch.new()
		b.box(Vector3.ZERO,Vector3(.13,.09,.23+.089*(i%6)),[Color("784024"),Color("ceab76"),Color("553522")][i%3])
		var piece=b.put(root,mat,false)
		piece.hide()
		fragments.append([piece,Vector3.ZERO,0.])

# Per-vertex work of one object, done on the chunk's worker thread. Geometry is stored
# in its own frame so poles pivot about their roots.
static func prepare(spec:Dictionary):
	spec.base=L.xyz(spec.p)
	var b=spec.batch
	for i in b.verts.size():b.verts[i]-=spec.base
	spec.arrays=b.arrays()
	# Houses carry each triangle's centre so house.gdshader can dent them in place.
	if spec.kind=="house":
		var centres=PackedFloat32Array()
		centres.resize(b.verts.size()*4)
		for i in range(0,b.verts.size(),3):
			var c=(b.verts[i]+b.verts[i+1]+b.verts[i+2])/3.
			for k in 3:
				var at=(i+k)*4
				centres[at]=c.x
				centres[at+1]=c.y
				centres[at+2]=c.z
				centres[at+3]=b.wear
		spec.arrays[Mesh.ARRAY_CUSTOM0]=centres
	if spec.has("loose"):
		var loose=spec.loose
		for i in loose.verts.size():loose.verts[i]-=spec.base

func register(spec:Dictionary)->Dictionary:
	var kind=spec.kind
	var m=ArrayMesh.new()
	if kind=="house":
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,spec.arrays,[],{},Mesh.ARRAY_CUSTOM_RGBA_FLOAT<<Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		m.custom_aabb=m.get_aabb().grow(.8)
	elif not spec.batch.verts.is_empty():m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,spec.arrays)
	var node=MeshInstance3D.new()
	node.mesh=m
	node.material_override=(intact if spec.has("build") else shelter) if kind=="house" else mat
	node.position=spec.base
	root.add_child(node)
	var item={"node":node,"base":spec.base,"kind":kind,"mesh":m,"marks":[],"wires":[],"health":1.,"axis":Vector3.RIGHT,"speed":0.,"angle":0.,"target":0.,"solid":Vector3.ZERO,"paint":null,"strength":1.,"broken":null,"solids":[],"gone":false}
	structures.append(item)
	return item

# Undamaged houses share one material with the dent shader, so the shader is
# compiled at load rather than on the first crash. Damaged houses get their own.
var intact=ShaderMaterial.new()
# Roofs without a building under them: bus stops, station canopies, the clock.
var shelter:ShaderMaterial
# Lit materials of houses that are currently damaged. game.gd feeds them daylight.
var damaged=[]

func dent(obj):
	if obj.paint==null:
		obj.paint=(intact if obj.build!=null else shelter).duplicate()
		obj.paint.set_meta("open",obj.build==null)
	if obj.node.material_override!=obj.paint:
		obj.node.material_override=obj.paint
		damaged.append(obj.paint)
	var at=PackedVector4Array()
	var dir=PackedVector4Array()
	at.resize(10)
	dir.resize(10)
	for i in obj.marks.size():
		var m=obj.marks[i]
		at[i]=Vector4(m[0].x,m[0].y,m[0].z,m[2])
		dir[i]=Vector4(m[1].x,m[1].y,m[1].z,0.)
	obj.paint.set_shader_parameter("mark_at",at)
	obj.paint.set_shader_parameter("mark_dir",dir)
	obj.paint.set_shader_parameter("marks",obj.marks.size())

# Breakables arrive from chunk generation as specs (world/props.gd) and are made here,
# on the main thread. forget() removes them when their chunk unloads.
# Join consecutive stations on the same road even if chunks arrive in reverse.
# Store keys, not references to neighbours, so unloading cannot retain a tile.
var poles={}
func connect_pole(item,spec):
	var key=spec.station
	item.station=key
	item.arm=spec.arm
	item.high=spec.high
	poles[key]=item
	for step in [-1,1]:
		var next=key+Vector4i(0,0,0,step)
		if not poles.has(next):continue
		var other=poles[next]
		if item.high!=other.high:continue
		var batch=Batch.new()
		for side in ([-1.,1.] if item.high else [0.]):
			var up=Vector3.UP*(6.14 if item.high else 4.01)
			var a=item.base+up+item.arm*side
			var b=other.base+up+other.arm*side
			var prev=a
			for j in range(1,9):
				var t=j/8.
				var point=a.lerp(b,t)-Vector3.UP*(4.*t*(1.-t)*(.83 if item.high else .39))
				batch.rod(prev,point,.037,Color("272525"),4,-1.,false)
				prev=point
		var wire=batch.put(root,mat,false)
		wire.set_meta("ends",[key,next])
		item.wires.append(wire)
		other.wires.append(wire)
		wires.append(wire)
		if other.health<other.strength:wire.hide()

func disconnect_pole(item):
	poles.erase(item.station)
	for wire in item.wires:
		for end in wire.get_meta("ends"):
			if poles.has(end):poles[end].wires.erase(wire)
		wires.erase(wire)
		wire.queue_free()
	item.wires.clear()

# The caller adds item.solids to the obstacles.
func place(spec:Dictionary)->Dictionary:
	var item=register(spec)
	item.build=spec.get("build")
	item.strength=spec.get("strength",1.)
	item.health=item.strength
	for s in spec.solids:
		entries[s]=item
		item.solids.append(s)
	if spec.kind=="pole":item.solid=spec.solids[0]
	if spec.has("station"):connect_pole(item,spec)
	if spec.has("loose"):
		var node=MeshInstance3D.new()
		node.mesh=spec.loose.mesh()
		node.material_override=mat
		node.position=item.base
		node.hide()
		root.add_child(node)
		item.broken=node
	return item

func forget(items:Array):
	for item in items:
		if item.has("station"):disconnect_pole(item)
		item.gone=true
		if item.speed!=0. or item.angle!=0.:moving=moving.filter(func(o):return not o.gone)
		if item.paint!=null:damaged.erase(item.paint)
		for s in item.solids:entries.erase(s)
		item.node.queue_free()
		if item.broken!=null:item.broken.queue_free()
	# One sweep: erasing one by one compares whole dictionaries each time.
	if not items.is_empty():structures=structures.filter(func(o):return not o.gone)

func strike(sim,scene):
	if not entries.has(sim.struck) or sim.hit<3.5:return
	var obj=entries[sim.struck]
	var normal=sim.inward.rotated(sim.yaw)
	var dir=Vector3(-normal.x,0,-normal.y)
	var pt=L.xyz(sim.p+sim.point.rotated(sim.yaw),.89)
	if obj.kind=="pile":
		if obj.health<=0.:return
		obj.health-=sim.energy*2.6
		if obj.health<=0.:
			obj.node.hide()
			obj.broken.show()
			scene.break_solids(obj.solids)
	elif obj.kind=="pole":
		if obj.health<=0.:return
		obj.health-=sim.energy*1.85
		obj.axis=Vector3.UP.cross(dir).normalized()
		obj.speed=sim.hit*.136
		obj.target=(1.-obj.health/obj.strength)*.29
		if obj.health<=0.:topple(obj,dir,obj.speed,scene)
		elif not moving.has(obj):moving.append(obj)
		for wire in obj.wires:wire.hide()
	else:
		if obj.marks.size()>=10:return
		obj.marks.append([pt-obj.base,dir,sim.energy])
		dent(obj)
	for i in mini(44,4+int(sim.energy*40)):
		var f=fragments[i]
		f[0].position=pt
		f[0].show()
		f[0].reset_physics_interpolation()
		f[1]=Vector3(rng.randf_range(-3,3),rng.randf_range(1.,5.),rng.randf_range(-3,3))-dir*2.
		f[2]=rng.randf_range(2.,5.)

# A pole goes down along dir and takes its wires with it.
func topple(obj,dir:Vector3,speed:float,scene):
	var end=obj.base+dir*6.
	obj.health=minf(obj.health,0.)
	obj.axis=Vector3.UP.cross(dir).normalized()
	obj.speed=speed
	obj.target=acos(clampf((L.y(Vector2(end.x,end.z))+.18-obj.base.y)/6.,-.35,.35))
	scene.break_solids([obj.solid])
	if not moving.has(obj):moving.append(obj)
	for wire in obj.wires:wire.hide()

# A standing pole near the eye that would fall clear of the people, or null.
func loose_pole(eye:Vector2,dir:Vector2,keep:Array):
	var found=[]
	for obj in structures:
		if obj.kind!="pole" or obj.health<=0. or not obj.has("station"):continue
		var p=Vector2(obj.base.x,obj.base.z)
		if p.distance_to(eye)>55.:continue
		var clear=true
		for k in keep:
			if k.distance_to(Geometry2D.get_closest_point_to_segment(k,p,p+dir*6.5))<3.:clear=false
		if clear:found.append(obj)
	return found[rng.randi()%found.size()] if not found.is_empty() else null

func tick(dt):
	for i in range(moving.size()-1,-1,-1):
		var obj=moving[i]
		obj.speed+=dt*2.3*sin(obj.angle)
		obj.angle+=obj.speed*dt
		if obj.angle>=obj.target:
			obj.angle=obj.target
			obj.speed*=-.14
			if absf(obj.speed)<.17 or obj.health>0.:moving.remove_at(i)
		obj.node.basis=Basis(obj.axis,obj.angle)
	for f in fragments:
		if f[2]<=0.:continue
		f[2]-=dt
		var node=f[0]
		f[1].y-=dt*11.
		node.position+=dt*f[1]
		var h=L.y(Vector2(node.position.x,node.position.z))+.09
		if node.position.y<h:
			node.position.y=h
			f[1]*=Vector3(.62,-.29,.62)
		else:node.rotate_x(6.*dt)
		if f[2]<=0.:node.hide()

func restore(scene):
	for obj in structures:
		if obj.kind=="pole" and obj.health<=0.:scene.mend_solids([obj.solid])
		if obj.kind=="pile" and obj.health<=0.:
			scene.mend_solids(obj.solids)
			obj.node.show()
			obj.broken.hide()
		obj.health=obj.strength
		obj.angle=0.
		obj.node.basis=Basis.IDENTITY
		if obj.kind=="house":obj.node.material_override=intact if obj.build!=null else shelter
		obj.marks.clear()
	for wire in wires:wire.show()
	damaged.clear()
	moving.clear()
	for f in fragments:
		f[2]=0.
		f[0].hide()

# A stack of logs that collapses into loose logs on a hard hit.
