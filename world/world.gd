extends RefCounted
# Streams 64 m chunks around a point. Chunks are generated on worker threads
# (world/chunk.gd) and turned into nodes here, a few per frame. Far chunks are freed.
# obstacles is shared with the car (sim.surfaces) and the walker; it is edited in place.
const L=preload("res://world/land.gd")
const Flyover=preload("res://world/flyover.gd")
const Batch=preload("res://world/batch.gd")
const Chunk=preload("res://world/chunk.gd")
const Landmark=preload("res://world/landmark.gd")
const Meadow=preload("res://world/meadow.gd")
const Ledger=preload("res://world/ledger.gd")
const LOAD:=150.
const KEEP:=215.
# Main-thread time per frame for putting finished chunks into the scene.
const BUDGET:=1000
# Ground this close must not wait for the budget.
const URGENT:=70.

var root:Node3D
var coast=ShaderMaterial.new()
var mat=ShaderMaterial.new()
# The grass (world/meadow.gd) and how much of it is drawn, 0..1: less from high up.
var sward=ShaderMaterial.new()
var lush:=1.
# What the sun sees of the shadow batches.
var shade=ShaderMaterial.new()
var settlement=preload("res://world/settlement.gd").new()
var windfall=preload("res://world/windfall.gd").new()
var breakage=preload("res://world/breakage.gd").new()
var stoops=preload("res://world/stoop.gd").new()
var obstacles:Array[Vector3]=[]
# Raised when obstacles change near the camera, so the car and the walker look again.
# Chunks come and go far outside that range during a normal drive.
var version:=0
const NEAR:=125.
# Solids of broken poles and log piles, until they are repaired.
# Height of the solids a lamp shines over.
var tops={}
# Solid -> [from, to] height, where it does not stand on the ground (world/decks.gd).
var levels={}
var broken={}
var chunks={}
var pending={}
var ready_list=[]
# Chunks being added to the scene a piece at a time: [data, next step, entry].
var jobs=[]
var scanned:=Vector2.INF
var lock=Mutex.new()
var tasks=[]
var center:=Vector2.ZERO
var built_count:=0
# The look ahead for the surroundings of cities: where it was last done, and its task.
var scouted:=Vector2.INF
var scout:=-1
var gen_usec:=0

func build(parent:Node3D):
	root=parent
	L.fetch()
	coast.shader=preload("res://world/coast.gdshader")
	coast.set_shader_parameter("grains",preload("res://art/grains.png"))
	mat.shader=preload("res://world/objects.gdshader")
	sward.shader=preload("res://world/meadow.gdshader")
	shade.shader=preload("res://world/shade.gdshader")
	settlement.init(root,mat)
	windfall.world=self
	breakage.world=self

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

# Call often with the camera target. `now` builds the nearest chunks at once
# (start, restart), the rest go to worker threads.
func update(p:Vector2,now:=0.):
	center=p
	if untried:practise(p,now>0.)
	look_ahead(p)
	unload_behind(p,now>0.)
	if now>0. or scanned.distance_squared_to(p)>9.:
		scanned=p
		# Several at once: every core takes one.
		if now>0.:prefetch(p,minf(now-.01,LOAD))
		for k in wanted(p,LOAD):
			if chunks.has(k):
				if distance_to(k,p)<now:complete(k)
				continue
			# What is needed at once is not waited for, even if a worker has it in hand: that
			# one is thrown away when it comes.
			if distance_to(k,p)<now:
				apply(take(k))
				continue
			if pending.has(k):continue
			pending[k]=true
			tasks.append(WorkerThreadPool.add_task(work.bind(k),false,"chunk"))
	if Engine.get_process_frames()!=collected_frame:collect()

# The first chunk since the game was opened is made alone, before any other core has work: the
# same reason as in ranks.gd, survey().
static var untried:=true
func practise(p:Vector2,now:bool):
	untried=false
	var k=key_of(p)
	if chunks.has(k) or pending.has(k) or stock.has(k):return
	if now:
		stock[k]=[-1,{"data":generate(k)}]
		return
	pending[k]=true
	work(k)

func look_ahead(p:Vector2):
	if scout>=0:
		if not WorkerThreadPool.is_task_completed(scout):return
		WorkerThreadPool.wait_for_task_completion(scout)
		scout=-1
	if scouted.distance_squared_to(p)<40000.:return
	scouted=p
	var due=Landmark.due(p)
	# Finding motorways with their junctions, railways and ways over the mountains takes a
	# second or two in a new stretch of country: done long before he gets there.
	scout=WorkerThreadPool.add_task(func():
		for m in due:if not halt:Landmark.of_city(m)
		for k in 8:if not halt:L.y(p+Vector2.from_angle(k*TAU/8.)*AHEAD)
		if not halt:Ledger.keep(),false,"scout")
const AHEAD:=950.

# Chunks just out of range leave one per call; after a jump everything far goes at once.
func unload_behind(p:Vector2,all:bool):
	var worst=null
	var far=KEEP
	var gone=[]
	for k in chunks:
		var d=distance_to(k,p)
		if d<=KEEP:continue
		if all or d>KEEP*1.6:gone.append(k)
		elif d>far:
			far=d
			worst=k
	if gone.is_empty() and worst!=null:gone.append(worst)
	if not gone.is_empty():unload_all(gone)

var collected_frame:=-1

func generate(k:Vector2i)->Dictionary:
	if halt:return {}
	var t=Time.get_ticks_usec()
	var data=Chunk.new().build(k)
	# Vertex work belongs here: on the main thread it is a visible hitch.
	var g=data.ground
	var a=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=g.verts
	a[Mesh.ARRAY_NORMAL]=g.normals
	a[Mesh.ARRAY_TEX_UV]=g.uv
	a[Mesh.ARRAY_TEX_UV2]=g.uv2
	a[Mesh.ARRAY_COLOR]=g.colors
	a[Mesh.ARRAY_CUSTOM0]=g.lane
	a[Mesh.ARRAY_CUSTOM1]=g.way
	a[Mesh.ARRAY_INDEX]=g.idx
	data.land=a
	data.pieces=slices(data.shadow,true)+slices(data.flat,false)
	for spec in data.props:settlement.prepare(spec)
	data.usec=Time.get_ticks_usec()-t
	return data

# A town chunk may hold 100 000 vertices, too many to upload in one frame.
# Each is a patch about 16 m wide where the woods are thick (Chunk.winding).
const SLICE:=6000
func slices(b,shadow:bool)->Array:
	var out=[]
	var whole=b.arrays()
	var count=b.verts.size()
	for from in range(0,count,SLICE):
		var a=whole
		if count>SLICE:
			a=whole.duplicate()
			for i in a.size():
				if a[i]!=null:a[i]=a[i].slice(from,mini(from+SLICE,count))
		out.append([a,shadow])
	return out

# Chunks around places the player can start from, generated while the menu is open.
# key -> [task, holder]; the holder is filled by the worker, or already full if the task is -1.
var stock={}
func prefetch(p:Vector2,radius:float):
	for k in wanted(p,radius):
		if stock.has(k) or chunks.has(k):continue
		var holder={}
		stock[k]=[WorkerThreadPool.add_task(func():holder.data=generate(k),false,"prefetch"),holder]

func take(k:Vector2i)->Dictionary:
	if not stock.has(k):return generate(k)
	var item=stock[k]
	stock.erase(k)
	if item[0]>=0:WorkerThreadPool.wait_for_task_completion(item[0])
	return item[1].data

# Unused ones finish on their own; collect() reaps the tasks without waiting.
func drop_stock():
	for k in stock:if stock[k][0]>=0:tasks.append(stock[k][0])
	stock.clear()

func work(k:Vector2i):
	var data=generate(k)
	if data.is_empty():return
	lock.lock()
	ready_list.append(data)
	lock.unlock()

func collect(everything:=false):
	var begin=Time.get_ticks_usec()
	collected_frame=Engine.get_process_frames()
	for i in range(tasks.size()-1,-1,-1):
		if WorkerThreadPool.is_task_completed(tasks[i]):
			WorkerThreadPool.wait_for_task_completion(tasks[i])
			tasks.remove_at(i)
	lock.lock()
	var fresh=ready_list
	ready_list=[]
	lock.unlock()
	for data in fresh:
		pending.erase(data.key)
		if distance_to(data.key,center)>KEEP or chunks.has(data.key):
			# Asked for again if the camera is still nearby.
			scanned=Vector2.INF
			continue
		start(data)
	while not jobs.is_empty():
		advance(jobs[0])
		if everything:continue
		if Time.get_ticks_usec()-begin>BUDGET and (jobs.is_empty() or distance_to(jobs[0][0].key,center)>URGENT):break

# Wait for every queued chunk; for tests and loading screens.
func finish():
	for t in tasks:WorkerThreadPool.wait_for_task_completion(t)
	tasks.clear()
	collect(true)

func apply(data:Dictionary):
	start(data)
	complete(data.key)

# Chunk -> how it came out last time. outdated: told of one that is different now.
var prints={}
var outdated:=Callable()
func check(k:Vector2i,mark:int):
	if prints.get(k,mark)!=mark:
		windfall.felled.erase(k)
		breakage.wrecks.erase(k)
		if outdated.is_valid():outdated.call(k)
	prints[k]=mark

func start(data:Dictionary)->Array:
	check(data.key,data.print)
	# meshes: the shadow batch's slices, so a tree in them can be taken out later.
	var entry={"print":data.print,"nodes":[],"solids":[],"items":[],"trees":data.trees,"shrubs":data.shrubs,"meshes":[],"places":data.places,"rocks":data.rocks,"finds":data.finds,"parts":data.parts,"stems":data.stems,"heaps":{},"down":{},"grass":[],"done":false}
	chunks[data.key]=entry
	windfall.patch(data,SLICE)
	breakage.patch(data,SLICE)
	var job=[data,0,entry]
	jobs.append(job)
	return job

func thin(grass:MultiMesh):
	grass.visible_instance_count=ceili(grass.instance_count*lush)

# How much of the grass is drawn.
func set_lush(share:float):
	if absf(share-lush)<.04:return
	lush=share
	for k in chunks:
		for grass in chunks[k].grass:thin(grass)

func complete(k:Vector2i):
	for job in jobs.duplicate():
		if job[0].key!=k:continue
		while not advance(job):pass

# One step: the ground, then each slice of the batches, then one house or pole at a time,
# then one fallen tree at a time. The solids come last and together, so the car re-indexes
# once per chunk. True when done.
func advance(job:Array)->bool:
	var data=job[0]
	var entry=job[2]
	var step=job[1]
	job[1]+=1
	var first=data.swards.size()+data.pieces.size()
	if step==0:
		var mesh=ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data.land,[],{},Mesh.ARRAY_CUSTOM_RGBA_FLOAT<<Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT|Mesh.ARRAY_CUSTOM_RGBA_FLOAT<<Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
		var land=MeshInstance3D.new()
		land.mesh=mesh
		land.material_override=coast
		land.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(land)
		entry.nodes.append(land)
	elif step<=data.swards.size():
		var grass=Meadow.stand(data.swards[step-1],sward)
		root.add_child(grass)
		entry.nodes.append(grass)
		entry.grass.append(grass.multimesh)
		thin(grass.multimesh)
	elif step<=first:
		var piece=data.pieces[step-1-data.swards.size()]
		var node=MeshInstance3D.new()
		node.mesh=ArrayMesh.new()
		node.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,piece[0])
		node.material_override=mat
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if piece[1]:
			entry.meshes.append(node.mesh)
			# The same corners once more for the shadow map alone.
			var dim=MeshInstance3D.new()
			dim.mesh=node.mesh
			dim.material_override=shade
			dim.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			root.add_child(dim)
			entry.nodes.append(dim)
		root.add_child(node)
		entry.nodes.append(node)
	elif step<=first+data.props.size():
		var item=settlement.place(data.props[step-1-first])
		entry.items.append(item)
		if item.build!=null:stoops.add(item.build)
	else:
		var fallen=data.fallen[step-1-first-data.props.size()]
		data.solids.append_array(windfall.lay(data.key,entry,fallen[0],fallen[1],true,fallen[2],fallen[3]).solids)
	if step<first+data.props.size()+data.fallen.size():return false
	entry.solids.append_array(data.solids)
	tops.merge(data.tops)
	levels.merge(data.levels)
	for item in entry.items:entry.solids.append_array(item.solids)
	for s in entry.solids:obstacles.append(s)
	for i in data.wrecked:breakage.fall(data.key,entry,i,true)
	breakage.learn(data.key,entry)
	entry.done=true
	jobs=jobs.filter(func(j):return not is_same(j,job))
	if distance_to(data.key,center)<NEAR:version+=1
	built_count+=1
	gen_usec+=data.usec
	return true

func unload(k:Vector2i):
	unload_all([k])

func unload_all(keys:Array):
	var gone={}
	var items=[]
	for k in keys:
		var c=chunks[k]
		chunks.erase(k)
		for n in c.nodes:n.queue_free()
		items.append_array(c.items)
		breakage.unlearn(c)
		for s in c.solids:
			gone[s]=true
			broken.erase(s)
			tops.erase(s)
			levels.erase(s)
		if distance_to(k,center)<NEAR:version+=1
	jobs=jobs.filter(func(j):return chunks.has(j[0].key))
	for item in items:
		if item.build!=null:stoops.drop(item.build)
	settlement.forget(items)
	var keep=obstacles.filter(func(s):return not gone.has(s))
	obstacles.clear()
	obstacles.append_array(keep)

# Whether the ground around a place stands already.
func ready_at(p:Vector2,reach:float)->bool:
	return wanted(p,reach).all(func(k):return chunks.has(k))

# How far above the bare ground one stands: on the steps before a door.
# Whose feet are at a height, in metres over the sea: on the deck of a road above the ground.
func raised(p:Vector2,feet:=-INF)->float:
	var up=stoops.raised(p)
	if feet==-INF:return up
	var deck=Flyover.top(p,feet+Flyover.STEP_UP)
	return up if deck==-INF else maxf(up,deck-L.y(p))

# Standing solids of every chunk within reach. Some reach past their chunk's edge.
func solids_near(p:Vector2,reach:float)->Array:
	var out=[]
	for k in chunks:
		if distance_to(k,p)>reach+24.:continue
		for s in chunks[k].solids:
			if absf(s.x-p.x)<=reach and absf(s.y-p.y)<=reach and not broken.has(s):out.append(s)
	return out

# Folds vertices of the shadow batch into one point, which draws nothing. Positions come
# first in a surface's vertex buffer, 12 bytes each.
func collapse(entry:Dictionary,from:int,count:int,point:Vector3):
	var folded=PackedVector3Array()
	folded.resize(count)
	folded.fill(point)
	unfold(entry,from,folded)

# Puts vertices of the shadow batch where they are told to be.
func unfold(entry:Dictionary,from:int,verts:PackedVector3Array):
	var count=verts.size()
	for j in entry.meshes.size():
		var a=maxi(from-j*SLICE,0)
		var b=mini(from+count-j*SLICE,SLICE)
		if a>=b:continue
		entry.meshes[j].surface_update_vertex_region(0,a*12,verts.slice(a+j*SLICE-from,b+j*SLICE-from).to_byte_array())

func add_solids(entry:Dictionary,list:Array):
	entry.solids.append_array(list)
	for s in list:obstacles.append(s)
	version+=1

func break_solids(list:Array):
	for s in list:
		broken[s]=true
		obstacles.erase(s)
	version+=1

func mend_solids(list:Array):
	for s in list:
		if broken.erase(s):obstacles.append(s)
	version+=1

func clear():
	finish()
	unload_all(chunks.keys())
	pending.clear()
	scanned=Vector2.INF

# Before the land changes to another world: nothing of this one stays, and no thread still
# asks about it. What has not begun yet comes back at once with nothing.
var halt:=false
func depart():
	halt=true
	shutdown()
	halt=false
	lock.lock()
	ready_list=[]
	lock.unlock()
	unload_all(chunks.keys())
	jobs=[]
	pending.clear()
	scanned=Vector2.INF
	scouted=Vector2.INF
	collected_frame=-1

# After the land has changed its time (world/era.gd): the ground is drawn by it as well.
func era():
	coast.set_shader_parameter("whole",preload("res://world/era.gd").whole)

func shutdown():
	drop_stock()
	if scout>=0:WorkerThreadPool.wait_for_task_completion(scout)
	scout=-1
	for t in tasks:WorkerThreadPool.wait_for_task_completion(t)
	tasks.clear()
