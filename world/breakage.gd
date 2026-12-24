extends RefCounted
# What gives way when a car runs into it: fences, garden walls, benches, stalls, hedges,
# bins, young trees, signs and poles. How it breaks is a matter of what it is made of, how
# fast and heavy the car is and how it was hit.
#
# The makers of the scenery mark such a thing in their batch (Batch.part). It is drawn with
# the rest of its chunk until something hits it; then its triangles are folded away in the
# big mesh (world.collapse) and it comes back in pieces of its own, which fly, fall and
# stay lying there. `wrecks` remembers it, so it still lies there when the chunk returns.
const L=preload("res://world/land.gd")
# need: how fast a car of a ton must be to go through, m/s. That much of its motion the
# breaking takes; mass is what it then has to carry along, kg.
# way: how it goes. "boards": it comes apart. "over": it goes down in one piece. "along": it is
# shoved ahead. "press": it is flattened. bits: into how many pieces at most.
# heavy: it stays in the way where it comes to rest, and can be shoved again.
const STUFF:={
	"picket":{"need":.8,"mass":9.,"way":"boards","bits":5,"sound":"wood"},
	"rail":{"need":2.2,"mass":26.,"way":"boards","bits":5,"sound":"wood"},
	# The sides of bridges.
	"balustrade":{"need":4.2,"mass":60.,"way":"boards","bits":3,"sound":"wood"},
	"railing":{"need":6.2,"mass":105.,"way":"boards","bits":4,"sound":"iron"},
	"parapet":{"need":9.5,"mass":1100.,"way":"boards","bits":5,"sound":"stone"},
	"wire":{"need":3.,"mass":55.,"way":"over","bits":1,"sound":"iron"},
	"block":{"need":5.5,"mass":330.,"way":"boards","bits":10,"sound":"stone"},
	"stone":{"need":8.5,"mass":700.,"way":"boards","bits":9,"sound":"stone"},
	"sandbags":{"need":2.,"mass":240.,"way":"boards","bits":3,"sound":"stone"},
	"hedge":{"need":1.4,"mass":60.,"way":"press","bits":1,"sound":"leaves"},
	"seat":{"need":1.2,"mass":42.,"way":"along","bits":1,"sound":"wood"},
	"bag":{"need":.3,"mass":6.,"way":"along","bits":1,"sound":"leaves"},
	"light":{"need":.4,"mass":14.,"way":"boards","bits":9,"sound":"wood"},
	"crate":{"need":.6,"mass":18.,"way":"boards","bits":4,"sound":"wood"},
	"stall":{"need":1.5,"mass":70.,"way":"boards","bits":9,"sound":"wood"},
	"frame":{"need":4.2,"mass":90.,"way":"over","bits":1,"sound":"iron"},
	"shelter":{"need":5.,"mass":240.,"way":"over","bits":1,"sound":"iron"},
	# Bus stops of the villages, and the sign beside every stop.
	"booth":{"need":5.2,"mass":900.,"way":"boards","bits":40,"sound":"stone","pad":Rect2(-2.6,-1.2,5.2,2.8)},
	"post":{"need":1.6,"mass":28.,"way":"over","bits":1,"sound":"iron"},
	"shed":{"need":4.4,"mass":230.,"way":"boards","bits":14,"sound":"wood"},
	"drum":{"need":.8,"mass":34.,"way":"along","bits":1,"sound":"iron"},
	"log":{"need":1.6,"mass":95.,"way":"boards","bits":10,"sound":"wood"},
	"trunk":{"need":7.5,"mass":420.,"way":"boards","bits":6,"sound":"wood"},
	"tyres":{"need":.8,"mass":40.,"way":"boards","bits":5,"sound":"leaves"},
	"barrier":{"need":.8,"mass":48.,"way":"along","bits":1,"sound":"leaves","heavy":true},
	"bin":{"need":1.1,"mass":170.,"way":"along","bits":1,"sound":"iron","heavy":true},
	"hay":{"need":1.1,"mass":260.,"way":"along","bits":1,"sound":"leaves","heavy":true},
	"fruit":{"need":4.4,"mass":85.,"way":"over","bits":1,"sound":"wood"}}
# Broken things remembered, those of the chunks far away go first.
const LIMIT:=600
# A tree up to this height goes down before a car.
const SLIM:=7.4

var world
# chunk -> {number of the part: [direction, force, room]}, room being how far it can fly before
# a wall stops it. Of a heavy one also where it was and how it was turned when it was last
# hit: [direction, force, room, x, z, turn].
var wrecks:={}
var moving:=[]
# Solids that give way: disc -> [need, mass, kind, chunk, number, all discs of the same thing].
# The car reads it too (drive/handling.gd), and lowers `need` where a knock was not enough.
var frail:={}
var count:=0

# What a disc belongs to: [stuff, all its discs], or [] for what cannot break.
func sort_of(disc)->Array:
	var row=frail.get(disc)
	if row==null or not row[2] is String or row[2]!="part" or not world.chunks.has(row[3]):return []
	return [world.chunks[row[3]].parts[row[4]].stuff,row[5]]

static func tree_need(height:float)->float:
	return 5.2*pow(height/4.,2.)

# --- In the worker: what the chunk keeps of its parts ---------------------------------

# Corners, one colour for three of them, one tag, relative to its foot and unturned.
static func pack(b,part:Dictionary)->Dictionary:
	var back:Basis=part.basis.inverse()
	var from:int=part.from
	var n:int=part.count
	var verts=PackedVector3Array()
	verts.resize(n)
	var colors=PackedColorArray()
	var tags=PackedVector2Array()
	for i in n:verts[i]=back*(b.verts[from+i]-part.at)
	for i in range(0,n,3):
		colors.append(b.colors[from+i])
		tags.append(b.uvs[from+i])
	return {"from":from,"count":n,"at":part.at,"basis":part.basis,"stuff":part.stuff,"solids":part.solids,"joints":part.joints,"verts":verts,"colors":colors,"tags":tags,"chill":b.uv2s[from].x if n>0 else 0.}

# Takes what is broken out of a chunk that is about to be shown again, and lists it in
# data.wrecked to be laid down.
func patch(data:Dictionary,slice:int):
	data.wrecked=[]
	var gone=wrecks.get(data.key)
	if gone==null:return
	for i in gone.keys():
		if i>=data.parts.size():
			gone.erase(i)
			continue
		var part=data.parts[i]
		var j=0
		for piece in data.pieces:
			if not piece[1]:continue
			var a=maxi(part.from-j*slice,0)
			var b=mini(part.from+part.count-j*slice,slice)
			j+=1
			if a>=b:continue
			var verts=piece[0][Mesh.ARRAY_VERTEX]
			for k in range(a,b):verts[k]=part.at
			piece[0][Mesh.ARRAY_VERTEX]=verts
		for s in part.solids:data.solids.erase(s)
		data.wrecked.append(i)

# --- What stands in the world ---------------------------------------------------------

func learn(key:Vector2i,entry:Dictionary):
	for i in entry.parts.size():
		var part=entry.parts[i]
		if wrecks.has(key) and wrecks[key].has(i):continue
		var kind=STUFF[part.stuff]
		for s in part.solids:frail[s]=[kind.need,kind.mass,"part",key,i,part.solids]
	for stem in entry.stems:
		if entry.down.has(stem[1]):continue
		var need=tree_need(entry.trees[stem[1]][3])
		frail[stem[0]]=[need,maxf(8.,1.5*pow(entry.trees[stem[1]][3],2.4)),"tree",key,stem[1],[stem[0]]]
	for item in entry.items:
		if item.kind=="pole":frail[item.solid]=[item.strength*9.,item.strength*item.strength*190.,"pole",key,0,[item.solid]]
		elif item.kind=="pile":
			for s in item.solids:frail[s]=[7.5,900.,"pile",key,0,item.solids]

func unlearn(entry:Dictionary):
	for s in entry.solids:frail.erase(s)

# The car went through `s`. dir: the way it drove, force: how fast it hit. Returns the sound.
func strike(s:Vector3,dir:Vector2,force:float)->String:
	var row=frail.get(s)
	if row==null:return ""
	match row[2]:
		"trunk":
			# A thin stem on the ground: the wheels go over it, and it is no hindrance after that.
			forget([s])
			world.break_solids([s])
			return "wood"
		"tree":
			world.windfall.bring_down(row[3],row[4],dir)
			forget([s])
			return "tree"
		"pole":
			var item=world.settlement.entries.get(s)
			if item==null or item.health<=0.:return ""
			item.health=0.
			world.settlement.topple(item,Vector3(dir.x,0,dir.y),clampf(force*.16,.5,2.6),world)
			return "iron" if item.strength>.6 else "wood"
		"pile":
			var item=world.settlement.entries.get(s)
			if item==null or item.health<=0.:return ""
			item.health=0.
			item.node.hide()
			item.broken.show()
			world.break_solids(item.solids)
			return "wood"
	var entry=world.chunks.get(row[3])
	if entry==null:return ""
	var part=entry.parts[row[4]]
	var before=wrecks.get(row[3],{}).get(row[4])
	var heavy=STUFF[part.stuff].get("heavy",false)
	if before!=null and not heavy:return ""
	var from=Transform3D(part.basis,part.at)
	if heavy and before!=null:from=plan(part,before,seed_of(row[3],row[4]))[0].end
	var room=space(Vector2(from.origin.x,from.origin.z),dir,row[5])
	wrecks.get_or_add(row[3],{})[row[4]]=[snappedf(dir.angle(),.01),snappedf(force,.1),snappedf(room,.1)]
	if heavy:
		wrecks[row[3]][row[4]].append_array([snappedf(from.origin.x,.01),snappedf(from.origin.z,.01),snappedf(from.basis.get_euler().y,.01)])
	if before==null:
		count+=1
		world.collapse(entry,part.from,part.count,part.at)
	elif entry.heaps.has(row[4]):
		entry.nodes.erase(entry.heaps[row[4]])
		entry.heaps[row[4]].queue_free()
		entry.heaps.erase(row[4])
	else:
		# Struck again while it was still sliding.
		for m in moving:
			if m.key==row[3] and m.index==row[4]:
				for n in m.nodes:n.queue_free()
		moving=moving.filter(func(m):return m.key!=row[3] or m.index!=row[4])
	forget(row[5])
	world.break_solids(row[5].filter(func(q):return entry.solids.has(q)))
	fall(row[3],entry,row[4],false)
	trim()
	return STUFF[part.stuff].sound

# How far something can go from p before it meets a wall.
func space(p:Vector2,dir:Vector2,own:Array)->float:
	var free=8.
	for s in world.solids_near(p,9.):
		if frail.has(s) or own.has(s):continue
		var rel=Vector2(s.x,s.y)-p
		var along=rel.dot(dir)
		if along>0. and absf(rel.cross(dir))<s.z+.35:free=minf(free,maxf(.1,along-s.z-.5))
	return free

func forget(list:Array):
	for s in list:frail.erase(s)

static func seed_of(key:Vector2i,i:int)->int:
	return hash(Vector3i(key.x,key.y,i))

# The pieces of a broken part: on their way, or already where they come to rest.
func fall(key:Vector2i,entry:Dictionary,i:int,down:bool):
	var part=entry.parts[i]
	var row=wrecks[key][i]
	var kind=STUFF[part.stuff]
	var pieces=plan(part,row,seed_of(key,i))
	if kind.get("heavy",false):
		# The same discs, where it is now.
		var end=pieces[0].end
		var turn=end.basis*part.basis.inverse()
		var lies=[]
		for s in part.solids:
			var q=end.origin+turn*(Vector3(s.x,part.at.y,s.y)-part.at)
			lies.append(Vector3(q.x,q.z,s.z))
		# As high as before. What tells no height counts as a house: lamps would throw a shadow
		# without an end from it, and nobody could climb over.
		var high=0.
		for v in part.verts:high=maxf(high,v.y)
		for k in lies.size():world.tops[lies[k]]=world.tops.get(part.solids[k],high)
		for s in lies:frail[s]=[kind.need,kind.mass,"part",key,i,lies]
		world.add_solids(entry,lies)
		# Whoever wants to look through the bin finds it here now.
		for place in entry.places:
			if place[0]=="bin" and place[1].distance_to(Vector2(part.at.x,part.at.z))<.6:place[2]=[Vector3(end.origin.x,end.origin.z,.7)]
	if down:
		rest(entry,i,pieces)
		return
	var nodes=[]
	for piece in pieces:
		var node=MeshInstance3D.new()
		node.mesh=mesh_of(part,[[piece,Transform3D.IDENTITY]])
		node.material_override=world.mat
		node.transform=piece.start
		world.root.add_child(node)
		node.reset_physics_interpolation()
		nodes.append(node)
	moving.append({"key":key,"index":i,"part":part,"pieces":pieces,"nodes":nodes,"t":0.})

# Where each piece starts and ends. Everything follows from the hit, so that it lies the
# same way when it is built again.
static func plan(part:Dictionary,row:Array,seed_:int)->Array:
	var kind=STUFF[part.stuff]
	var dir=Vector2.from_angle(row[0])
	var force:float=row[1]
	var room:float=row[2]
	# What it stands on: a slab lies higher than the land under it.
	var rise=clampf(part.at.y-L.y(Vector2(part.at.x,part.at.z)),0.,1.6)
	var dice=RandomNumberGenerator.new()
	dice.seed=seed_
	var n:int=part.verts.size()
	var ahead=Vector3(dir.x,0,dir.y)
	var out=[]
	var strong=clampf(force/maxf(kind.need,1.),1.,5.)
	if kind.way!="boards":
		var whole=Transform3D(part.basis,part.at)
		if row.size()>5:
			whole=Transform3D(Basis(Vector3.UP,row[5]),Vector3(row[3],0,row[4]))
			whole.origin.y=L.y(Vector2(row[3],row[4]))+rise
		var box=AABB(part.verts[0],Vector3.ZERO)
		for v in part.verts:box=box.expand(v)
		var end=whole
		var time=.7
		var hop=0.
		match kind.way:
			"over":
				# Round its foot until it lies on the ground in front.
				var tall=box.end.y
				var to=part.at+ahead*tall
				var angle=acos(clampf((L.y(Vector2(to.x,to.z))+rise+.07-part.at.y)/maxf(tall,.3),-.6,.6))*(.94 if part.stuff=="wire" else .985)
				var slip=ahead*minf(1.4,.12*force)*(.4 if part.stuff in ["wire","fruit"] else 1.)
				var foot=part.at+slip
				foot.y=L.y(Vector2(foot.x,foot.z))+rise+.03
				end=Transform3D(Basis(Vector3.UP.cross(ahead).normalized(),angle)*part.basis,foot)
				time=clampf(1.5-.08*force,.45,1.3)*(1.4 if part.stuff=="fruit" else 1.)
			"along":
				var far=clampf(force*force*(.02 if kind.get("heavy",false) else .045),.25,5.5)
				far=minf(far,room)
				var foot=whole.origin+ahead*far+ahead.cross(Vector3.UP)*dice.randf_range(-.18,.18)*far
				var turned=Basis(Vector3.UP,dice.randf_range(-.9,.9)*minf(1.,far*.5))*whole.basis
				foot.y=L.y(Vector2(foot.x,foot.z))+rise
				if force>7. and not kind.get("heavy",false):
					# Knocked on its back.
					turned=Basis(Vector3.UP.cross(ahead).normalized(),PI*.5)*turned
					foot.y+=maxf(.05,box.size.z*.5)
					hop=.35
				end=Transform3D(turned,foot)
				time=clampf(far/maxf(2.,force*.5),.3,1.4)
			"press":
				var flat=part.basis*Basis.from_scale(Vector3(1.04,.2,1.35))
				end=Transform3D(flat,part.at+ahead*.35)
				time=.22
		out.append({"from":0,"count":n,"mid":Vector3.ZERO,"start":whole,"end":end,"time":time,"hop":hop,"wait":0.,"spin":0.})
		return out
	# Where one board ends and the next begins; as many pieces as that, or some together.
	var cuts=part.joints.duplicate()
	if cuts.is_empty():
		for k in ceili(n/36.):cuts.append(k*36)
	var boxes=cuts.size()
	cuts.append(n)
	var bits=mini(boxes,maxi(1,roundi(kind.bits*lerpf(.6,1.,(strong-1.)/4.))))
	for k in bits:
		var a=cuts[boxes*k/bits]
		var b=cuts[boxes*(k+1)/bits]
		if a>=b:continue
		var box=AABB(part.verts[a],Vector3.ZERO)
		for q in range(a,b):box=box.expand(part.verts[q])
		var mid=box.get_center()
		var start=Transform3D(part.basis,part.at+part.basis*mid)
		# Masonry drops where it stood, boards go further.
		var throw=(.08 if kind.sound=="stone" else .17)*force*dice.randf_range(.35,1.25)*(.55+mid.y*.6)
		throw=minf(throw,room)
		var foot=start.origin+(ahead*throw+ahead.cross(Vector3.UP)*dice.randf_range(-.4,.4)*throw)
		# On its thinnest side, turned any way.
		var size=box.size
		var lie=Basis.IDENTITY
		var thick=size.y
		if size.x<=size.y and size.x<=size.z:
			lie=Basis(Vector3.BACK,PI*.5)
			thick=size.x
		elif size.z<=size.y:
			lie=Basis(Vector3.RIGHT,PI*.5)
			thick=size.z
		var tip=Basis(Vector3(dice.randf_range(-1.,1.),0,dice.randf_range(-1.,1.)).normalized(),dice.randf_range(0.,.16)) if absf(size.x)+absf(size.z)>0. else Basis.IDENTITY
		foot.y=L.y(Vector2(foot.x,foot.z))+rise+thick*.5
		# What comes down on the slab it stood on lies on that.
		if kind.has("pad"):
			var on=part.basis.inverse()*(foot-part.at)
			if kind.pad.has_point(Vector2(on.x,on.z)):foot.y=maxf(foot.y,part.at.y+.07+thick*.5)
		# Off a bridge: wood swims, everything else goes to the bottom.
		if foot.y<part.at.y-1. and L.dist(Vector2(foot.x,foot.z))<-.6:foot.y=thick*.2 if kind.sound=="wood" else -1.5
		var time=clampf(sqrt(2.*maxf(.1,start.origin.y-foot.y)/9.81)+.05*throw+dice.randf_range(0.,.14),.22,1.2)
		out.append({"from":a,"count":b-a,"mid":mid,"start":start,"end":Transform3D(tip*Basis(Vector3.UP,dice.randf()*TAU)*lie,foot),"time":time,"hop":.05*throw+.03*force*dice.randf(),"wait":0.,"spin":dice.randf_range(-1.,1.)*2.5})
	return out

# One mesh of these pieces, each under its transform.
static func mesh_of(part:Dictionary,list:Array)->ArrayMesh:
	var verts=PackedVector3Array()
	var normals=PackedVector3Array()
	var colors=PackedColorArray()
	var tags=PackedVector2Array()
	var cold=PackedVector2Array()
	for row in list:
		var piece=row[0]
		var to:Transform3D=row[1]
		for i in range(piece.from,piece.from+piece.count,3):
			var a=to*(part.verts[i]-piece.mid)
			var b=to*(part.verts[i+1]-piece.mid)
			var c=to*(part.verts[i+2]-piece.mid)
			var normal=(c-a).cross(b-a).normalized()
			for v in [a,b,c]:
				verts.append(v)
				normals.append(normal)
				colors.append(part.colors[i/3])
				tags.append(part.tags[i/3])
				cold.append(Vector2(part.chill,0.))
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=verts
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_COLOR]=colors
	arrays[Mesh.ARRAY_TEX_UV]=tags
	arrays[Mesh.ARRAY_TEX_UV2]=cold
	var m=ArrayMesh.new()
	if not verts.is_empty():m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return m

# Lying still: all pieces of it in one mesh again.
func rest(entry:Dictionary,i:int,pieces:Array):
	var part=entry.parts[i]
	var node=MeshInstance3D.new()
	var back=Transform3D(Basis.IDENTITY,-part.at)
	node.mesh=mesh_of(part,pieces.map(func(o):return [o,back*o.end]))
	node.material_override=world.mat
	node.position=part.at
	world.root.add_child(node)
	node.reset_physics_interpolation()
	entry.nodes.append(node)
	entry.heaps[i]=node

func tick(dt:float):
	for m in moving.duplicate():
		m.t+=dt
		var done=true
		for i in m.pieces.size():
			var o=m.pieces[i]
			var t=clampf(m.t/o.time,0.,1.)
			if t<1.:done=false
			# Over the ground it slows down, down it speeds up.
			var way=1.-(1.-t)*(1.-t)
			var p=o.start.origin.lerp(o.end.origin,way)
			p.y=lerpf(o.start.origin.y,o.end.origin.y,t*t)+o.hop*4.*t*(1.-t)
			var turn=o.start.basis
			if STUFF[m.part.stuff].way=="press":turn=Basis(o.start.basis.x.lerp(o.end.basis.x,t),o.start.basis.y.lerp(o.end.basis.y,t),o.start.basis.z.lerp(o.end.basis.z,t))
			else:
				turn=Basis(o.start.basis.get_rotation_quaternion().slerp(o.end.basis.get_rotation_quaternion(),t*t if o.count==m.part.count else way))
				if o.spin!=0.:turn=turn*Basis(Vector3.RIGHT,o.spin*sin(t*PI))
			m.nodes[i].transform=Transform3D(turn,p)
		if not done:continue
		for n in m.nodes:n.queue_free()
		if world.chunks.has(m.key):rest(world.chunks[m.key],m.index,m.pieces)
		moving=moving.filter(func(o):return not is_same(o,m))

func trim():
	if count<=LIMIT:return
	for k in wrecks.keys():
		if count<=LIMIT:return
		if world.chunks.has(k):continue
		count-=wrecks[k].size()
		wrecks.erase(k)

# Another set of broken things, or none. What is broken here is put up again; chunks in
# which the other set has something are built anew.
func use(other:Dictionary):
	if is_same(other,wrecks):return
	for m in moving:
		for n in m.nodes:n.queue_free()
	moving.clear()
	var redo=world.chunks.keys().filter(func(k):return other.has(k))
	for k in wrecks:
		if world.chunks.has(k) and not redo.has(k):
			var entry=world.chunks[k]
			if not entry.done:
				redo.append(k)
				continue
			for i in wrecks[k]:mend(k,entry,i)
	wrecks=other
	count=0
	for k in wrecks:count+=wrecks[k].size()
	if redo.is_empty():return
	world.unload_all(redo)
	world.scanned=Vector2.INF

func mend(key:Vector2i,entry:Dictionary,i:int):
	var part=entry.parts[i]
	var kind=STUFF[part.stuff]
	world.unfold(entry,part.from,Transform3D(part.basis,part.at)*part.verts)
	if entry.heaps.has(i):
		entry.nodes.erase(entry.heaps[i])
		entry.heaps[i].queue_free()
		entry.heaps.erase(i)
	var lies=frail.keys().filter(func(s):return frail[s][2]=="part" and frail[s][3]==key and frail[s][4]==i)
	forget(lies)
	world.break_solids(lies)
	for s in part.solids:
		if entry.solids.has(s):world.mend_solids([s])
		else:world.add_solids(entry,[s])
		frail[s]=[kind.need,kind.mass,"part",key,i,part.solids]
