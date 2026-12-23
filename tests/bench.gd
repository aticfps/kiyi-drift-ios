extends SceneTree
# Main-thread cost of streaming along a fixed drive, without rendering time.
#   godot --headless --path . --script res://tests/bench.gd
# With a window (xvfb, opengl3) the mesh uploads are included as well.
# Desktop numbers compare versions of the code; they are not phone frame times.
const L=preload("res://world/land.gd")
const Chunk=preload("res://world/chunk.gd")
const World=preload("res://world/world.gd")
const Handling=preload("res://drive/handling.gd")
const SPEED:=30.
const FRAME:=1./60.
# Frames per pass; long enough to cross two towns.
const LENGTH:=1500

func _initialize():
	run.call_deferred()

# Roads out of Karasu through the next towns.
func line()->PackedVector2Array:
	var pts=PackedVector2Array()
	for cell in [Vector2i(1,0),Vector2i(2,0),Vector2i(3,0)]:
		for e in L.edges_of(cell.x,cell.y):
			if e.id.z!=1:continue
			pts.append_array(e.pts)
	return pts

func pct(a:Array,q:float)->float:
	var s=a.duplicate()
	s.sort()
	return s[mini(s.size()-1,int(s.size()*q))]/1000.

func report(label:String,a:Array):
	print("%-10s median %.2f  p95 %.2f  p99 %.2f  max %.2f ms  over 4 ms: %d of %d" % [label,pct(a,.5),pct(a,.95),pct(a,.99),pct(a,1.),a.filter(func(v):return v>4000).size(),a.size()])

func pass_over(world,sim,pts:PackedVector2Array,label:String):
	var parts={"update":[],"collect":[],"index":[],"frame":[]}
	var gap=INF
	var arc=0.
	var seg=0
	var peak=0
	var n=0
	while seg<pts.size()-1 and n<LENGTH:
		var begin=Time.get_ticks_usec()
		var p=pts[seg].move_toward(pts[seg+1],arc)
		var a=Time.get_ticks_usec()
		if n%3==0:world.update(p)
		var b=Time.get_ticks_usec()
		if world.collected_frame!=Engine.get_process_frames():world.collect()
		var c=Time.get_ticks_usec()
		sim.p=p
		sim.solids_version=world.version
		if ("world" not in sim and sim.indexed!=sim.surfaces.size()) or sim.indexed_version!=sim.solids_version or ("indexed_at" in sim and sim.p.distance_to(sim.indexed_at)>sim.INDEX_MOVE):sim.index_solids()
		var d=Time.get_ticks_usec()
		parts.update.append(b-a)
		parts.collect.append(c-b)
		parts.index.append(d-c)
		parts.frame.append(d-a)
		# Nearest missing ground: the view reaches about 35 m.
		if n>60:
			for k in world.wanted(p,World.LOAD):
				if not world.chunks.has(k):
					gap=minf(gap,world.distance_to(k,p))
					break
		if n%30==0:peak=maxi(peak,OS.get_static_memory_usage())
		arc+=SPEED*FRAME
		while seg<pts.size()-1 and arc>=pts[seg].distance_to(pts[seg+1]):
			arc-=pts[seg].distance_to(pts[seg+1])
			seg+=1
		n+=1
		await process_frame
		var left=FRAME*1000000.-(Time.get_ticks_usec()-begin)
		if left>0:OS.delay_usec(int(left))
	print(label,": ",n," frames, nearest missing chunk ",snappedf(gap,.1)," m, static memory peak ",peak/1048576," MB")
	for k in parts:report(k,parts[k])

# Everything a set of chunks contains. Equal numbers mean an identical world.
func fingerprint():
	var sum=0
	var times=[]
	var town=L.node(2,0)
	for dx in range(-3,4):
		for dy in range(-3,4):
			var key=Vector2i((town.p/64.).floor())+Vector2i(dx,dy)
			var t=Time.get_ticks_usec()
			var d=Chunk.new().build(key)
			times.append(Time.get_ticks_usec()-t)
			var all=[d.ground.verts,d.ground.normals,d.ground.uv,d.ground.uv2,d.ground.colors,d.shadow.verts,d.shadow.colors,d.flat.verts,d.flat.colors,d.solids]
			for s in d.props:
				all.append([s.p,s.kind,s.solids,s.batch.verts.size(),s.batch.colors])
			sum=hash([sum,hash(all)])
	print("world fingerprint ",sum)
	report("build",times)

func run():
	root.size=Vector2i(896,414)
	Engine.max_fps=0
	fingerprint()
	var world=World.new()
	var holder=Node3D.new()
	root.add_child(holder)
	world.build(holder)
	var sim=Handling.new()
	sim.surfaces=world.obstacles
	if "world" in sim:sim.world=world
	var pts=line()
	world.update(pts[0],999.)
	await pass_over(world,sim,pts,"first pass")
	# Turn round where the first pass stopped.
	var back=PackedVector2Array()
	var run_out=0.
	for i in pts.size():
		if i>0:run_out+=pts[i].distance_to(pts[i-1])
		if run_out>LENGTH*FRAME*SPEED:break
		back.append(pts[i])
	back.reverse()
	pts=back
	await pass_over(world,sim,pts,"way back")
	# The worst there is: along the avenue through the middle of a city.
	var town=L.city_of(0,0)
	pts=PackedVector2Array()
	for x in range(-620,621,20):pts.append(town.p+Vector2(x,0).rotated(town.angle))
	world.update(pts[0],999.)
	await pass_over(world,sim,pts,"through the city")
	# From a city past the toll plaza and on along the motorway.
	var ways=load("res://world/motorway.gd")
	for way in ways.near(Rect2(town.p-Vector2.ONE*1500.,Vector2.ONE*3000.)) if not town.is_empty() else []:
		pts=way.pts.duplicate()
		if way.to.cell==town.cell:pts.reverse()
		world.update(pts[0],999.)
		await pass_over(world,sim,pts,"motorway")
		break
	world.shutdown()
	print("nodes ",L.nodes.size()," regions ",L.built.size()," buckets ",L.buckets.size())
	quit()
