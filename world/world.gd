extends RefCounted
# Streams 64 m chunks around a point. Chunks are generated on worker threads
# (world/chunk.gd) and turned into nodes here, a few per frame. Far chunks are freed.
# obstacles is shared with the car (sim.surfaces) and the walker; it is edited in place.
const L=preload("res://world/land.gd")
const Batch=preload("res://world/batch.gd")
const Chunk=preload("res://world/chunk.gd")
const LOAD:=150.
const KEEP:=215.
const PER_FRAME:=2

var root:Node3D
var coast=ShaderMaterial.new()
var mat=ShaderMaterial.new()
var settlement=preload("res://world/settlement.gd").new()
var obstacles:Array[Vector3]=[]
# Raised whenever obstacles change, so the car re-indexes its collision grid.
var version:=0
var chunks={}
var pending={}
var ready_list=[]
var lock=Mutex.new()
var tasks=[]
var center:=Vector2.ZERO
var built_count:=0
var gen_usec:=0

func build(parent:Node3D):
	root=parent
	coast.shader=preload("res://world/coast.gdshader")
	coast.set_shader_parameter("grains",preload("res://art/grains.png"))
	mat.shader=preload("res://world/objects.gdshader")
	settlement.init(root,mat)

func key_of(p:Vector2)->Vector2i:
	return Vector2i(floori(p.x/Chunk.SIZE),floori(p.y/Chunk.SIZE))

func distance_to(k:Vector2i,p:Vector2)->float:
	var lo=Vector2(k)*Chunk.SIZE
	var q=p.clamp(lo,lo+Vector2.ONE*Chunk.SIZE)
	return q.distance_to(p)

func wanted(p:Vector2,radius:float)->Array:
	var out=[]
	var c=key_of(p)
	var span=ceili(radius/Chunk.SIZE)+1
	for dx in range(-span,span+1):
		for dy in range(-span,span+1):
			var k=c+Vector2i(dx,dy)
			if distance_to(k,p)<radius:out.append(k)
	out.sort_custom(func(a,b):return distance_to(a,p)<distance_to(b,p))
	return out

# Call every frame with the camera target. `now` builds the nearest chunks at once
# (start, restart), the rest go to worker threads.
func update(p:Vector2,now:=0.):
	center=p
	for k in chunks.keys():
		if distance_to(k,p)>KEEP:unload(k)
	for k in wanted(p,LOAD):
		if chunks.has(k) or pending.has(k):continue
		if distance_to(k,p)<now:
			apply(generate(k))
			continue
		pending[k]=true
		tasks.append(WorkerThreadPool.add_task(work.bind(k),false,"chunk"))
	if Engine.get_process_frames()!=collected_frame:collect()

var collected_frame:=-1

func generate(k:Vector2i)->Dictionary:
	var t=Time.get_ticks_usec()
	var data=Chunk.new().build(k)
	data.usec=Time.get_ticks_usec()-t
	return data

func work(k:Vector2i):
	var data=generate(k)
	lock.lock()
	ready_list.append(data)
	lock.unlock()

func collect(limit:=PER_FRAME):
	collected_frame=Engine.get_process_frames()
	for i in range(tasks.size()-1,-1,-1):
		if WorkerThreadPool.is_task_completed(tasks[i]):
			WorkerThreadPool.wait_for_task_completion(tasks[i])
			tasks.remove_at(i)
	lock.lock()
	var take=ready_list.slice(0,limit)
	ready_list=ready_list.slice(limit)
	lock.unlock()
	for data in take:
		pending.erase(data.key)
		if distance_to(data.key,center)>KEEP or chunks.has(data.key):continue
		apply(data)

# Wait for every queued chunk; for tests and loading screens.
func finish():
	for t in tasks:WorkerThreadPool.wait_for_task_completion(t)
	tasks.clear()
	collect(9999)

func apply(data:Dictionary):
	var g=data.ground
	var a=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=g.verts
	a[Mesh.ARRAY_NORMAL]=g.normals
	a[Mesh.ARRAY_TEX_UV]=g.uv
	a[Mesh.ARRAY_TEX_UV2]=g.uv2
	a[Mesh.ARRAY_COLOR]=g.colors
	a[Mesh.ARRAY_INDEX]=g.idx
	a[Mesh.ARRAY_CUSTOM0]=g.custom
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,[],{},Mesh.ARRAY_CUSTOM_RGBA_FLOAT<<Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	var land=MeshInstance3D.new()
	land.mesh=mesh
	land.material_override=coast
	land.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(land)
	var nodes=[land]
	if not data.shadow.verts.is_empty():nodes.append(data.shadow.put(root,mat))
	if not data.flat.verts.is_empty():nodes.append(data.flat.put(root,mat,false))
	var own=[]
	for s in data.solids:
		obstacles.append(s)
		own.append(s)
	var items=[]
	for spec in data.props:
		var item=settlement.place(spec,self)
		items.append(item)
		own.append_array(item.solids)
	chunks[data.key]={"nodes":nodes,"solids":own,"items":items}
	version+=1
	built_count+=1
	gen_usec+=data.usec

func unload(k:Vector2i):
	var c=chunks[k]
	chunks.erase(k)
	for n in c.nodes:n.queue_free()
	settlement.forget(c.items)
	var gone={}
	for s in c.solids:gone[s]=true
	var keep=obstacles.filter(func(s):return not gone.has(s))
	obstacles.clear()
	obstacles.append_array(keep)
	version+=1

func clear():
	for k in chunks.keys():unload(k)
	finish()
	for k in chunks.keys():unload(k)
	pending.clear()

func shutdown():
	for t in tasks:WorkerThreadPool.wait_for_task_completion(t)
	tasks.clear()
