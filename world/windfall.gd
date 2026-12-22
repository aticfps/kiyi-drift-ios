extends RefCounted
# Trees and poles brought down by a severe storm. A tree is taken out of its chunk's
# merged mesh and comes back as its own node, snapped above a stump; the trunk then lies
# in the way. `felled` remembers them, so they are still down when the chunk returns.
const L=preload("res://world/land.gd")
const Batch=preload("res://world/batch.gd")
const Flora=preload("res://world/flora.gd")
# Days until another tree stands in the gap (seen when the chunk is next built).
const REGROW:=8.
const LIMIT:=200
const BREAK:=.42
# Share of a tree's height that lies on the ground as a trunk.
const SPAN:=.74
const WOOD:=Color("c79a63")

var world
# chunk -> {number in chunk.trees: [direction it fell, day]}
var felled={}
var today:=0.
var falling=[]
var rng=RandomNumberGenerator.new()
var wait:=6.

func _init():
	rng.seed=9051

# The tree again, just as the chunk built it, in the frame of the break: [top, stump].
static func model(tree:Array)->Array:
	var pivot=L.xyz(tree[0],BREAK)
	var b=Batch.new()
	b.chill=tree[6]
	var dice=RandomNumberGenerator.new()
	dice.state=tree[4]
	Flora.tree(b,dice,tree[0],tree[3],tree[5])
	for i in b.verts.size():
		var v=b.verts[i]-pivot
		v.y=maxf(v.y,0.)
		b.verts[i]=v
	var thick=.17+tree[3]*.013
	b.tag=Vector2.ZERO
	b.rod(Vector3(0,-.03,0),Vector3(0,.05,0),thick*.8,WOOD,6)
	b.tri(Vector3(-thick*.7,0,0),Vector3(thick*.2,0,.05),Vector3(-thick*.2,-.34,0),WOOD*.9)
	var s=Batch.new()
	s.chill=tree[6]
	s.rod(Vector3(0,-BREAK-.3,0),Vector3(0,-.04,0),thick*1.15,Color("4d3322"),6,thick)
	s.rod(Vector3(0,-.04,0),Vector3(0,.02,0),thick*.86,WOOD,6)
	s.tri(Vector3(-thick*.6,0,.04),Vector3(thick*.3,0,-.05),Vector3(thick*.1,.3,0),WOOD*.92)
	return [b,s]

# Builds the broken tree as nodes of the chunk; upright, or already on the ground.
func lay(key:Vector2i,entry:Dictionary,tree:Array,dir:Vector2,down:bool)->Dictionary:
	var parts=model(tree)
	var pivot=L.xyz(tree[0],BREAK)
	var span=tree[3]*SPAN
	var end=tree[0]+dir*span
	var target=acos(clampf((L.y(end)+.32-pivot.y)/span,-.5,.5))
	var node=parts[0].put(world.root,world.mat)
	var stump=parts[1].put(world.root,world.mat)
	for n in [node,stump]:
		n.position=pivot
		entry.nodes.append(n)
	var axis=Vector3.UP.cross(Vector3(dir.x,0,dir.y)).normalized()
	var solids=[]
	var reach=.95
	while reach<span:
		var q=tree[0]+dir*reach*sin(target)
		solids.append(Vector3(q.x,q.y,.22))
		reach+=.7
	if down:node.basis=Basis(axis,target)
	for n in [node,stump]:n.reset_physics_interpolation()
	return {"key":key,"entry":entry,"node":node,"axis":axis,"angle":0.,"speed":.1,"target":target,"solids":solids,"from":tree[0],"to":end,"height":tree[3]}

# Called on a finished chunk before it is uploaded: takes the fallen trees out of its mesh
# and lists them in data.fallen, to be laid down one at a time.
func patch(data:Dictionary,slice:int):
	data.fallen=[]
	var gone=felled.get(data.key)
	if gone==null:return
	for i in gone.keys():
		if today-gone[i][1]>REGROW or i>=data.trees.size():
			gone.erase(i)
			continue
		var tree=data.trees[i]
		var root=L.xyz(tree[0])
		var j=0
		for piece in data.pieces:
			if not piece[1]:continue
			var a=maxi(tree[1]-j*slice,0)
			var b=mini(tree[1]+tree[2]-j*slice,slice)
			j+=1
			if a>=b:continue
			var verts=piece[0][Mesh.ARRAY_VERTEX]
			for k in range(a,b):verts[k]=root
			piece[0][Mesh.ARRAY_VERTEX]=verts
		data.fallen.append([tree,Vector2.from_angle(gone[i][0])])
	if gone.is_empty():felled.erase(data.key)

# Another set of fallen trees: the snow mode has its own. Changed chunks are built again.
func use(other:Dictionary):
	if is_same(other,felled):return
	var redo=[]
	for k in world.chunks:
		if felled.has(k) or other.has(k):redo.append(k)
	felled=other
	falling.clear()
	if redo.is_empty():return
	world.unload_all(redo)
	world.scanned=Vector2.INF

func bring_down(key:Vector2i,index:int,dir:Vector2):
	var entry=world.chunks[key]
	var tree=entry.trees[index]
	world.collapse(entry,tree[1],tree[2],L.xyz(tree[0]))
	if not felled.has(key):felled[key]={}
	# Rounded, so the save file is short and reads back the same.
	felled[key][index]=[snappedf(dir.angle(),.001),snappedf(today,.001)]
	falling.append(lay(key,entry,tree,dir,false))
	trim()

func trim():
	var count=0
	for k in felled:count+=felled[k].size()
	for k in felled.keys():
		if count<=LIMIT:return
		if world.chunks.has(k):continue
		count-=felled[k].size()
		felled.erase(k)

static func gap(p:Vector2,a:Vector2,b:Vector2)->float:
	return p.distance_to(Geometry2D.get_closest_point_to_segment(p,a,b))

# A standing tree near the eye that would land clear of the people and of buildings:
# [chunk, number, direction]. Now and then one beside a road: those lean towards the open
# side, so it comes down across the lane and leaves a way round its tip.
const ACROSS:=.45
func pick(eye:Vector2,dir:Vector2,keep:Array)->Array:
	var near=[]
	for k in world.chunks:
		var entry=world.chunks[k]
		if entry.done and not entry.trees.is_empty() and world.distance_to(k,eye)<48.:near.append(k)
	if near.is_empty():return []
	var across=rng.randf()<ACROSS
	var best=[]
	for tries in (60 if across else 18):
		var k=near[rng.randi()%near.size()]
		var entry=world.chunks[k]
		var i=rng.randi()%entry.trees.size()
		var tree=entry.trees[i]
		if eye.distance_to(tree[0])>56. or (felled.has(k) and felled[k].has(i)):continue
		var way=dir
		if across:
			var road=L.road_at(tree[0])
			var toward=Vector2(road[4],road[5]).orthogonal()*signf(road[0])
			if toward.dot(dir)>-.2:way=(dir+toward*1.4).normalized()
			var blocks=absf(road[0])-way.dot(toward)*tree[3]*SPAN<1.4
			if not blocks and not best.is_empty():continue
			if not blocks:way=dir
			if fits(tree,way,keep):
				best=[k,i,way]
				if blocks:break
		elif fits(tree,way,keep):return [k,i,way]
	return best

func fits(tree:Array,way:Vector2,keep:Array)->bool:
	var end=tree[0]+way*tree[3]
	for p in keep:
		if gap(p,tree[0],end)<3.6:return false
	for s in world.solids_near((tree[0]+end)*.5,tree[3]*.5+2.):
		if s.z>.5 and gap(Vector2(s.x,s.y),tree[0],end)<s.z+.6:return false
	return true

# Runs with physics. keep: the car and the walker. Returns what happened, for sound and
# damage: [kind, where, height] with kind "crack", "land" or "pole".
func tick(dt:float,climate,shove:Vector2,eye:Vector2,keep:Array)->Array:
	today=climate.time
	var events=[]
	for i in range(falling.size()-1,-1,-1):
		var f=falling[i]
		if world.chunks.get(f.key)!=f.entry:
			falling.remove_at(i)
			continue
		if f.angle<f.target:
			f.speed+=dt*1.7*sin(f.angle+.06)
			f.angle=minf(f.angle+f.speed*dt,f.target)
			f.node.basis=Basis(f.axis,f.angle)
			if f.angle>=f.target:events.append(["land",f.from,f.height,f.to])
			continue
		# The trunk becomes solid once nobody stands in it.
		var free=true
		for p in keep:
			if gap(p,f.from,f.to)<2.7:free=false
		if free:
			world.add_solids(f.entry,f.solids)
			falling.remove_at(i)
	if climate.severe<.5:return events
	wait-=dt*shove.length()
	if wait>0.:return events
	wait=rng.randf_range(6.,15.)
	var dir=climate.gale.rotated(rng.randf_range(-.3,.3))
	if rng.randf()<.22:
		var pole=world.settlement.loose_pole(eye,dir,keep)
		if pole!=null:
			world.settlement.topple(pole,Vector3(dir.x,0,dir.y),.35,world)
			events.append(["pole",Vector2(pole.base.x,pole.base.z),6.])
			return events
	var choice=pick(eye,dir,keep)
	if choice.is_empty():return events
	var tree=world.chunks[choice[0]].trees[choice[1]]
	bring_down(choice[0],choice[1],choice[2])
	events.append(["crack",tree[0],tree[3]])
	return events
