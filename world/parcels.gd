extends RefCounted
# Where the lots of a village or a town lie. Along straight streets they stand on a grid of
# 13 m squares, so that houses can share walls. Along bent lanes they follow the lane, a
# house every fifteen metres or so, facing it. Every lot keeps the name of a grid square,
# whether it lies on it or not.
const L=preload("res://world/land.gd")
const NO:=Vector2i(99,99)
# From the middle of a lane to the middle of a lot, as road_at() measures it.
const FRONT:=13.
static var lock:=Mutex.new()
static var cache:={}

# Vector2i -> {"p","yaw","set": distance to its street,"row": on the grid of a straight
# street,"next": [the lots beside it],"green": 0 for the
# middle of a green, 1 for the rest of it}. Alleys and the insides of blocks are lots as well.
static func of(town:Dictionary)->Dictionary:
	if town.is_empty() or town.size<1 or town.size>3:return {}
	lock.lock()
	var hit=cache.get(town.cell)
	lock.unlock()
	if hit!=null:return hit
	var out=make(town)
	lock.lock()
	if cache.size()>200:cache.clear()
	cache[town.cell]=out
	lock.unlock()
	return out

static func at(town:Dictionary,g:Vector2i)->Vector2:
	var o=of(town).get(g)
	return o.p if o!=null else grid(town,g)

static func grid(town:Dictionary,g:Vector2i)->Vector2:
	return town.p+Vector2(g).rotated(town.angle)*13.

static func facing(road:PackedFloat32Array)->float:
	return atan2(road[5],road[4])+(PI if road[0]>0. else 0.)

static func make(town:Dictionary)->Dictionary:
	var out={}
	var inner=[]
	var reach=int((town.radius-8.)/13.)
	for i in range(-reach,reach+1):
		for j in range(-reach,reach+1):
			var g=Vector2i(i,j)
			var p=grid(town,g)
			if p.distance_to(town.p)>town.radius-8.:continue
			var road=L.road_at(p)
			var off=absf(road[0])
			if off>34.:continue
			var yaw=facing(road)
			var row=absf(sin(2.*(yaw-town.angle)))<.001 and road[6]<=1.
			if row and off>10.6 and off<18.5:
				# Behind the end of a street a house looks at that end; past its corner stands none.
				var best=off-3.
				var turn=-1
				for k in 4:
					var there=absf(L.road_at(p+Vector2.DOWN.rotated(yaw+k*PI*.5)*6.)[0])
					if there<best-(.5 if k>0 else 0.):
						best=there
						turn=k
				if turn<0:continue
				yaw=wrapf(yaw+turn*PI*.5,-PI,PI)
			if road[6]>1.5 or row:out[g]={"p":p,"yaw":yaw,"set":off,"row":row,"next":[g+Vector2i(Vector2.from_angle(yaw-town.angle).round()),g-Vector2i(Vector2.from_angle(yaw-town.angle).round())]}
			elif off>21.:inner.append([g,p,yaw,off])
	# Along the bends.
	var taken=[]
	for g in out:taken.append(out[g].p)
	var rng=RandomNumberGenerator.new()
	rng.seed=hash(Vector3i(town.cell.x,town.cell.y,L.SEED+34))
	var roads=L.edges_of(town.cell.x,town.cell.y).filter(func(e):return e.id.z<10 or e.get("bent",false))
	roads.append_array(L.incoming(town.cell.x,town.cell.y))
	for e in roads:
		var narrow=e.get("narrow",1.)
		for side in [-1.,1.]:
			var last=NO
			var last_t=-99.
			var t=9.
			var run=0.
			for k in e.pts.size()-1:
				var a:Vector2=e.pts[k]
				var b:Vector2=e.pts[k+1]
				var d=a.distance_to(b)
				while t<run+d:
					var dir=(b-a)/d
					var p=a.lerp(b,(t-run)/d)+dir.orthogonal()*side*(FRONT+.2)/narrow
					var g=NO
					if p.distance_to(town.p)<town.radius-8.:g=place(town,out,taken,p)
					if g==NO:
						t+=2.5
						continue
					var road=L.road_at(p)
					var lot={"p":p,"yaw":facing(road),"set":absf(road[0]),"row":false,"next":[]}
					if t-last_t<21. and last!=NO:
						lot.next.append(last)
						out[last].next.append(g)
					out[g]=lot
					taken.append(p)
					last=g
					last_t=t
					t+=rng.randf_range(13.6,17.5)
				run+=d
	for o in inner:
		if out.has(o[0]) or taken.any(func(q):return q.distance_squared_to(o[1])<182.):continue
		out[o[0]]={"p":o[1],"yaw":o[2],"set":o[3],"row":false,"next":[]}
	# Nobody builds on the green.
	var open=L.Townplan.plan(town).get("green",PackedVector2Array())
	if open.size()>2:
		var middle=Vector2.ZERO
		for q in open:middle+=q/open.size()
		var first=NO
		var least=INF
		for g in out:
			var q=(out[g].p-town.p).rotated(-town.angle)
			if not Geometry2D.is_point_in_polygon(q,open):continue
			out[g].green=1
			if q.distance_to(middle)<least and out[g].set>10.6:
				least=q.distance_to(middle)
				first=g
		if first!=NO:out[first].green=0
	return out

# The grid square a lot at p is called after, or NO if there is no room for it.
static func place(town:Dictionary,out:Dictionary,taken:Array,p:Vector2)->Vector2i:
	for q in taken:if q.distance_squared_to(p)<169.:return NO
	var road=L.road_at(p)
	if absf(absf(road[0])-FRONT)>1.6 or L.dist(p)<7.:return NO
	var h=L.y(p)
	for x in [-4.5,4.5]:
		for z in [-4.5,4.5]:if absf(L.y(p+Vector2(x,z))-h)>1.1:return NO
	var v=(p-town.p).rotated(-town.angle)/13.
	var best=NO
	var least=1.2
	for dx in range(-1,2):
		for dy in range(-1,2):
			var g=Vector2i(v.round())+Vector2i(dx,dy)
			if out.has(g):continue
			var d=v.distance_to(Vector2(g))
			if d<least:
				least=d
				best=g
	return best
