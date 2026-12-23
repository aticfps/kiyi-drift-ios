extends RefCounted
# Checks of what stands and lies along the streets (world/kerbside.gd), run by tests/check.gd
# (PART=streets): that there is much of it and of many kinds, that every chunk agrees, that
# nothing blocks a door, a wall or the whole road, and what it costs.
const L=preload("res://world/land.gd")
const Chunk=preload("res://world/chunk.gd")
const Kerbside=preload("res://world/kerbside.gd")
const Cityplan=preload("res://world/cityplan.gd")
const Stoop=preload("res://world/stoop.gd")
const Loot=preload("res://life/loot.gd")
const Life=preload("res://life/life.gd")
var t

func _init(to):
	t=to

func chunk_at(p:Vector2):
	var c=Chunk.new()
	c.build(Vector2i((p/64.).floor()))
	return c

func run(_tree:SceneTree):
	var town=L.city_of(0,0)
	var chunks=[]
	var middle=Vector2i((town.p/64.).floor())
	for k in 24:chunks.append(chunk_at((Vector2(middle+Vector2i(k%6-3,k/6-2)*3)+Vector2(.5,.5))*64.))
	var works=[]
	for x in range(-3,3):
		for y in range(-3,3):
			if works.size()<2 and Cityplan.kind(town,x,y)=="works":
				works.append(1)
				chunks.append(chunk_at(Cityplan.world(town,(Vector2(x,y)+Vector2(.5,1./3.))*Cityplan.PITCH)))
	var kinds={}
	var all=0
	for c in chunks:
		for o in c.kerbside:
			kinds[o[0]]=kinds.get(o[0],0)+1
			all+=1
	t.test(kinds.size()>=26 and all>chunks.size()*11,"the streets of a city are full of what people left: %d things of %d kinds in %d chunks"%[all,kinds.size(),chunks.size()])
	doors(chunks)
	lanes(chunks)
	t.test(range(3).all(func(k):
		var again=Chunk.new()
		again.build(chunks[k*7].key)
		return again.kerbside==chunks[k*7].kerbside and again.shadow.verts==chunks[k*7].shadow.verts),"and the same street has the same things every time")
	towns()
	var worst=0.
	for k in 8:
		var c=chunks[k*3]
		var t0=Time.get_ticks_usec()
		var more=Chunk.new()
		more.build(c.key)
		var before=more.shadow.verts.size()
		more.kerbside=[]
		t0=Time.get_ticks_usec()
		Kerbside.along(more)
		worst=maxf(worst,(Time.get_ticks_usec()-t0)/1000.)
		if more.shadow.verts.size()-before>22000:worst=INF
	t.test(worst<150.,"and they cost a chunk little: %.0f ms at most in the background"%worst)
	t.test(["vending","toolbox"].all(func(k):return Loot.PLACE.has(k) and Life.SMALL.has(k)) and Life.SMALL.has("luggage"),"a machine or a case can be searched, but nobody climbs into it")

func doors(chunks:Array):
	var blocked=[]
	var inside=[]
	for c in chunks:
		var houses=c.props.filter(func(s):return s.kind=="house")
		for o in c.kerbside:
			var flat=Kerbside.ROAD.has(o[0]) or o[0]=="washing"
			if flat:continue
			for s in houses:
				if s.has("build") and not Stoop.clear(s.build,o[1],.25,.2,.3):blocked.append([o[0],o[1]])
				for d in s.solids:if Vector2(d.x,d.y).distance_to(o[1])<d.z:inside.append([o[0],o[1]])
	t.test(blocked.is_empty(),"no door is blocked by them %s"%[blocked.slice(0,3) if not blocked.is_empty() else ""])
	t.test(inside.is_empty(),"and none stands in a wall %s"%[inside.slice(0,3) if not inside.is_empty() else ""])

# Across the street at everything that lies on it: the widest way through.
func lanes(chunks:Array):
	var least=INF
	var where=null
	var n=0
	for c in chunks:
		var discs=c.solids.duplicate()
		for s in c.props:discs.append_array(s.solids)
		for o in c.kerbside:
			if o[0] not in ["works","cones","lamp","rubble","branch","lost","tyres_"]:continue
			n+=1
			var road=L.road_at(o[1])
			var dir=Vector2(road[4],road[5])
			var side=dir.orthogonal()
			var foot=o[1]+side*absf(road[0])/road[6]
			if absf(L.road_at(foot)[0])>.5:foot=o[1]-side*absf(road[0])/road[6]
			var half=4.6/road[6]
			for along in [-2.,0.,2.]:
				var cuts=[[-half-1.,-half],[half,half+1.]]
				for d in discs:
					var q=(Vector2(d.x,d.y)-foot)
					if absf(q.dot(dir)-along)<d.z+.9 and absf(q.dot(side))<half+d.z:cuts.append([q.dot(side)-d.z,q.dot(side)+d.z])
				cuts.sort_custom(func(a,b):return a[0]<b[0])
				var end=-half
				var wide=0.
				for k in cuts:
					wide=maxf(wide,k[0]-end)
					end=maxf(end,k[1])
				if wide<least:
					least=wide
					where=[o[0],o[1]]
	t.test(n>4 and least>2.3,"and a car always finds a way past: %.1f m at the narrowest of %d places %s"%[least,n,where if least<=2.3 else ""])

# Villages and small towns have fewer, and those with a paved street some.
func towns():
	var found={1:0,2:0,3:0}
	var seen={1:0,2:0,3:0}
	for x in range(-9,10):
		for y in range(-9,10):
			var town=L.node(x,y)
			if town.is_empty() or not found.has(town.size) or seen[town.size]>=3:continue
			var c=chunk_at(town.p+Vector2(20,0))
			if not c.road_segments().any(func(s):return int(s[6])==L.PAVING and s[8]!=0.):continue
			seen[town.size]+=1
			found[town.size]+=c.kerbside.size()
	t.test(found[3]>=9 and found[2]>=3,"towns have their share: %s things in %s of them"%[found,seen])
