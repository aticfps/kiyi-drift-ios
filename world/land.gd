extends RefCounted
# The world is generated without limits from a fixed seed. Every place is a function
# of its position, so chunks can be built in any order, on any thread, and match.
#
# Three slow fields decide the land: elevation (sea, plains, hills, mountains),
# temperature (snow) and moisture (steppe, farmland, forest, swamp). Settlements sit
# on a jittered 1100 m grid; roads join neighbouring settlements.
const SEED:=1453
const CELL:=1100.
# Cities: a grid of streets BLOCK apart inside CITY_RADIUS, on flat dry ground.
const CITY_RADIUS:=330.
const BLOCK:=72.
const CITY_BLOCKS:=4
const BUCKET:=32.

# Ground kinds the car feels. Snow is laid over them separately.
const GROUND_NAMES=["KUM","TOPRAK","ÇAKIL","PARKE","ÇİM","ÇAMUR"]
# grip, extra rolling drag, drive traction. Sand is the reference the handling was tuned on.
const GROUND=[Vector3(1.,0.,1.),Vector3(1.06,-.15,1.04),Vector3(.94,.08,.97),Vector3(1.25,-.3,1.1),Vector3(.86,.38,.88),Vector3(.74,.62,.72)]
const SAND:=0
const DIRT:=1
const GRAVEL:=2
const PAVING:=3
const GRASS:=4
const MUD:=5
# Fresh snow from a storm brings the line this far down.
const FRESH_REACH:=75.

static var n_cont:=_noise(1,1./7000.,4)
static var n_lake:=_noise(2,1./1500.,2)
static var n_lift:=_noise(3,1./3200.,2)
static var n_hill:=_noise(4,1./240.,3)
static var n_mtn:=_noise(5,1./6500.,3)
static var n_ridge:=_noise(6,1./650.,4,true)
static var n_temp:=_noise(7,1./9000.,2)
static var n_moist:=_noise(8,1./4500.,3)
static var n_pool:=_noise(9,1./38.,2)
static var n_wiggle:=_noise(10,1./260.,2)

static var lock:=Mutex.new()
static var nodes:={}
static var buckets:={}
static var built:={}
static var edges_done:={}
static var edge_cache:={}
static var cities:={}

static func _noise(k:int,f:float,octaves:int,ridged:=false)->FastNoiseLite:
	var n=FastNoiseLite.new()
	n.seed=SEED*31+k
	n.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency=f
	n.fractal_type=FastNoiseLite.FRACTAL_RIDGED if ridged else FastNoiseLite.FRACTAL_FBM
	n.fractal_octaves=octaves
	return n

static func hash2(i:int,j:int,k:int)->float:
	var h=(i*73856093)^(j*19349663)^(k*83492791)^SEED
	h=(h^(h>>13))*1274126177
	h=h^(h>>16)
	return float(h&0xffffff)/16777216.

# --- Natural ground ---------------------------------------------------------------

# Distance-like value to the sea or a lake, in metres; negative in water.
static func shore_distance(p:Vector2)->float:
	var sea=(n_cont.get_noise_2dv(p)+.2)*3600.
	var lake=(.62-n_lake.get_noise_2dv(p))*1500.+maxf(0.,n_mtn.get_noise_2dv(p))*900.
	return minf(sea,lake)

static func mountains(p:Vector2)->float:
	return smoothstep(.1,.45,n_mtn.get_noise_2dv(p))

# Elevation of the land before roads and settlements level it, plus the fields it uses.
# Returns [height, shore distance, mountain, swamp, moisture].
static func natural(p:Vector2)->PackedFloat32Array:
	var d=shore_distance(p)
	var m=n_moist.get_noise_2dv(p)
	var mtn=mountains(p)
	var lift=(n_lift.get_noise_2dv(p)+1.)*14.
	var swamp=smoothstep(.18,.42,m)*(1.-mtn)*(1.-smoothstep(12.,20.,lift))*smoothstep(25.,90.,d)
	var ridge=(n_ridge.get_noise_2dv(p)+1.)*.5
	ridge=ridge*ridge*95.*mtn
	var inland=smoothstep(0.,160.,d)
	var h=.075*clampf(d,-.12,11.)+inland*(lift*(1.-.6*swamp)+n_hill.get_noise_2dv(p)*7.*(1.-.85*swamp)+ridge)
	return PackedFloat32Array([h,d,mtn,swamp,m])

# --- Settlements --------------------------------------------------------------------

const PREFIX=["Kara","Ak","Yeşil","Kızıl","Gök","Sarı","Değirmen","Çam","Kavak","Pınar","Taş","Göl","Demir","Ilıca","Soğuk","Yazı","Ceviz","Elma","Kuş","Ayı","Söğüt","Meşe","Kuru","Yıldız"]
const SUFFIX=["köy","ova","dere","tepe","pınar","yurt","bel","kaya","alan","bük","yaka","çay","ören","dağ","su","yayla"]

const CITY_SUFFIX=["kent","şehir","kale","abad","ova"]

# A few cells hold a city instead of a village: never two side by side, and only on
# flat, dry ground well away from water and mountains. Empty when the cell has none.
static func city(i:int,j:int)->Dictionary:
	var key=Vector2i(i,j)
	lock.lock()
	var known=cities.get(key)
	lock.unlock()
	if known!=null:return known
	var found={}
	var mine=hash2(i,j,43)
	var alone=mine<.14
	for dx in range(-1,2):
		for dy in range(-1,2):
			if (dx!=0 or dy!=0) and hash2(i+dx,j+dy,43)<mine:alone=false
	if alone:
		var p=Vector2(i+.4+.2*hash2(i,j,44),j+.4+.2*hash2(i,j,45))*CELL
		var f=natural(p)
		var ok=f[1]>CITY_RADIUS+80. and f[2]<.2 and f[3]<.25
		var lo=f[0]
		var hi=f[0]
		for k in 12:
			if not ok:break
			var q=p+Vector2.from_angle(k*TAU/12.)*CITY_RADIUS
			var g=natural(q)
			lo=minf(lo,g[0])
			hi=maxf(hi,g[0])
			ok=g[1]>40. and g[2]<.3 and g[3]<.35
		if ok and hi-lo<26.:
			var name=PREFIX[int(hash2(i,j,41)*PREFIX.size())]+CITY_SUFFIX[int(hash2(i,j,46)*CITY_SUFFIX.size())]
			found={"p":p,"h":maxf(f[0],2.),"size":4,"name":name,"cell":key,"radius":CITY_RADIUS,"angle":hash2(i,j,47)*PI*.5,"blocks":CITY_BLOCKS}
	lock.lock()
	cities[key]=found
	lock.unlock()
	return found

# Node of a grid cell: a settlement or a plain junction. Empty when the cell has no dry,
# gentle ground for one. size: 0 junction, 1 hamlet, 2 village, 3 town, 4 city.
static func node(i:int,j:int)->Dictionary:
	var key=Vector2i(i,j)
	lock.lock()
	var known=nodes.get(key)
	lock.unlock()
	if known!=null:return known
	var found=city(i,j)
	if not found.is_empty():
		lock.lock()
		nodes[key]=found
		lock.unlock()
		return found
	# Villages keep clear of a neighbouring city's streets.
	var crowded=[]
	for dx in range(-1,2):
		for dy in range(-1,2):
			var c=city(i+dx,j+dy)
			if not c.is_empty():crowded.append(c.p)
	for k in 8:
		var p=Vector2(i+.2+.6*hash2(i,j,k*2+1),j+.2+.6*hash2(i,j,k*2+2))*CELL
		var f=natural(p)
		if f[1]<60. or f[2]>.45 or f[3]>.55:continue
		if crowded.any(func(c):return c.distance_to(p)<CITY_RADIUS+300.):continue
		var size=int(hash2(i,j,40)*4.)
		if f[1]<220. and size<3:size=maxi(size,1)
		var name=PREFIX[int(hash2(i,j,41)*PREFIX.size())]+SUFFIX[int(hash2(i,j,42)*SUFFIX.size())]
		found={"p":p,"h":f[0],"size":size,"name":name,"cell":key,"radius":50.+45.*size}
		# Towns are laid out on a small street grid like the cities.
		if size==3:
			found.blocks=2
			found.angle=hash2(i,j,47)*PI*.5
		break
	lock.lock()
	nodes[key]=found
	lock.unlock()
	return found

static func settlement_pad(p:Vector2,h:float)->float:
	return settle(p,h).x

# Ground levelled around settlements (x) and how far inside a city the point is (y, 0..1).
# Cities are flat right out to their edge and blend back to the land beyond.
static func settle(p:Vector2,h:float)->Vector2:
	var c=Vector2i(floori(p.x/CELL),floori(p.y/CELL))
	var urban=0.
	for dx in range(-1,2):
		for dy in range(-1,2):
			var n=node(c.x+dx,c.y+dy)
			if n.is_empty():continue
			var dist=p.distance_to(n.p)
			if n.size==4:
				if dist<n.radius+110.:
					h=lerpf(h,n.h,1.-smoothstep(n.radius+10.,n.radius+110.,dist))
					urban=1.-smoothstep(n.radius-10.,n.radius+25.,dist)
				continue
			var r=n.radius+30.
			if dist<r:h=lerpf(h,n.h+(h-n.h)*.12,1.-smoothstep(r*.55,r,dist))
			if n.has("blocks"):urban=maxf(urban,1.-smoothstep(n.radius-25.,n.radius+10.,dist))
	return Vector2(h,urban)

# The city a point is in or near, or empty.
static func city_near(p:Vector2,reach:=0.)->Dictionary:
	var c=Vector2i(floori(p.x/CELL),floori(p.y/CELL))
	for dx in range(-1,2):
		for dy in range(-1,2):
			var n=city(c.x+dx,c.y+dy)
			if not n.is_empty() and p.distance_to(n.p)<n.radius+reach:return n
	return {}

# Street grid of a city or town in its own frame: street lines at k*BLOCK, |k|<=n,
# each reaching as far as the circle allows, in whole blocks.
static func street_reach(k:int,n:int)->float:
	var u=absf(k*BLOCK)
	return floorf(sqrt(maxf(0.,n*n*BLOCK*BLOCK+BLOCK*BLOCK*.5-u*u))/BLOCK)*BLOCK

static func to_city(c:Dictionary,p:Vector2)->Vector2:
	return (p-c.p).rotated(-c.angle)

static func from_city(c:Dictionary,q:Vector2)->Vector2:
	return c.p+q.rotated(c.angle)

# Where a road from outside joins a city: the end of the avenue facing it.
static func city_gate(c:Dictionary,toward:Vector2)->Vector2:
	var q=to_city(c,toward)
	var axis=Vector2(signf(q.x),0.) if absf(q.x)>absf(q.y) else Vector2(0.,signf(q.y))
	return from_city(c,axis*street_reach(0,c.blocks))

# Ground before roads: natural land levelled around settlements.
static func base_height(p:Vector2)->float:
	return settlement_pad(p,natural(p)[0])

# --- Roads --------------------------------------------------------------------------

# Polyline of a road with smoothed bed heights and arc length at each point.
static func road_line(a:Vector2,b:Vector2,ha:float,hb:float,salt:int,wiggle:float)->Array:
	var length=a.distance_to(b)
	var n=maxi(2,ceili(length/16.))
	var side=(b-a).normalized().orthogonal()
	var pts=PackedVector2Array()
	var hs=PackedFloat32Array()
	for k in n+1:
		var t=float(k)/n
		var q=a.lerp(b,t)+side*sin(PI*t)*wiggle*n_wiggle.get_noise_2d(t*length,float(salt%9973))
		pts.append(q)
		hs.append(maxf(base_height(q),.7))
	hs[0]=ha
	hs[n]=hb
	for pass_i in 3:
		var out=hs.duplicate()
		for k in range(1,n):
			var sum=0.
			var w=0.
			for o in range(-3,4):
				var kk=clampi(k+o,0,n)
				sum+=hs[kk]
				w+=1.
			out[k]=maxf(sum/w,.7)
		hs=out
	return [pts,hs]

# Roads that leave node (i,j): to the east, north and sometimes north-east neighbour.
static func edges_of(i:int,j:int)->Array:
	var key=Vector2i(i,j)
	lock.lock()
	var hit=edge_cache.get(key)
	lock.unlock()
	if hit!=null:return hit
	var out=make_edges(i,j)
	lock.lock()
	if edge_cache.size()>4000:edge_cache.clear()
	edge_cache[key]=out
	lock.unlock()
	return out

static func make_edges(i:int,j:int)->Array:
	var out=[]
	var a=node(i,j)
	if a.is_empty():return out
	for dir in [Vector2i(1,0),Vector2i(0,1),Vector2i(1,1)]:
		if dir==Vector2i(1,1) and hash2(i,j,50)>.3:continue
		var b=node(i+dir.x,j+dir.y)
		if b.is_empty():continue
		if hash2(i,j,51+dir.x+dir.y*2)<.12:continue
		var salt=i*7919+j*104729+dir.x*31+dir.y*17
		var from=city_gate(a,b.p) if a.has("blocks") else a.p
		var to=city_gate(b,a.p) if b.has("blocks") else b.p
		var line=road_line(from,to,a.h,b.h,salt,minf(70.,from.distance_to(to)*.07))
		var hs:PackedFloat32Array=line[1]
		# Leave out roads that would need deep cuts through mountains.
		var steep=false
		for k in hs.size():
			if absf(base_height(line[0][k])-hs[k])>14.:steep=true
		if steep:continue
		var kind=GRAVEL if a.size+b.size>=3 and hash2(i,j,60+dir.x)>.25 else DIRT
		if a.size==4 or b.size==4:kind=PAVING if hash2(i,j,61+dir.y)<.5 else GRAVEL
		out.append({"id":Vector3i(i,j,dir.x+dir.y*2),"pts":line[0],"hs":hs,"kind":kind})
	# City and town streets: a straight, flat, paved grid.
	if a.has("blocks"):
		var n=a.blocks
		for axis in 2:
			for k in range(-n,n+1):
				var reach=street_reach(k,n)
				if reach<BLOCK:continue
				var pts=PackedVector2Array()
				var hs=PackedFloat32Array()
				var steps=maxi(1,int(reach*2./16.))
				for t in steps+1:
					var v=-reach+reach*2.*t/steps
					var q=Vector2(k*BLOCK,v) if axis==0 else Vector2(v,k*BLOCK)
					var w=from_city(a,q)
					pts.append(w)
					# City streets are level; town streets follow the gently levelled ground.
					hs.append(a.h if a.size==4 else maxf(base_height(w),.7))
				out.append({"id":Vector3i(i,j,100+axis*50+k+n),"pts":pts,"hs":hs,"kind":PAVING})
		return out
	# Short streets inside villages and towns.
	for s in a.size:
		var ang=hash2(i,j,70+s)*TAU
		var end=a.p+Vector2.from_angle(ang)*(55.+40.*a.size)
		var line=road_line(a.p,end,a.h,base_height(end),i*31+j*57+s,8.)
		out.append({"id":Vector3i(i,j,10+s),"pts":line[0],"hs":line[1],"kind":PAVING if a.size==3 else DIRT})
	return out

static func build_region(r:Vector2i):
	for dx in range(-1,2):
		for dy in range(-1,2):
			var c=r+Vector2i(dx,dy)
			for e in edges_of(c.x,c.y):
				lock.lock()
				var fresh=not edges_done.has(e.id)
				edges_done[e.id]=true
				lock.unlock()
				if fresh:add_edge(e)
	lock.lock()
	built[r]=true
	lock.unlock()

static func add_edge(e):
	var pts:PackedVector2Array=e.pts
	var hs:PackedFloat32Array=e.hs
	var arc=0.
	var town=0.
	for k in pts.size()-1:
		var a=pts[k]
		var b=pts[k+1]
		var seg=PackedFloat32Array([a.x,a.y,b.x,b.y,hs[k],hs[k+1],e.kind,arc])
		arc+=a.distance_to(b)
		var lo=(Vector2(minf(a.x,b.x),minf(a.y,b.y))-Vector2(24,24))/BUCKET
		var hi=(Vector2(maxf(a.x,b.x),maxf(a.y,b.y))+Vector2(24,24))/BUCKET
		lock.lock()
		for bx in range(floori(lo.x),floori(hi.x)+1):
			for by in range(floori(lo.y),floori(hi.y)+1):
				var key=Vector2i(bx,by)
				if not buckets.has(key):buckets[key]=[]
				buckets[key].append(seg)
		lock.unlock()

static func segments_near(p:Vector2)->Array:
	var r=Vector2i(floori(p.x/CELL),floori(p.y/CELL))
	lock.lock()
	var ready=built.has(r)
	lock.unlock()
	if not ready:build_region(r)
	lock.lock()
	var list=buckets.get(Vector2i(floori(p.x/BUCKET),floori(p.y/BUCKET)),[])
	lock.unlock()
	return list

# Nearest road: [signed distance, kind, bed height, arc length, direction x, direction y].
# Distance is 999 when no road is within reach.
static func road_at(p:Vector2)->PackedFloat32Array:
	var best=PackedFloat32Array([999.,-1.,0.,0.,1.,0.])
	var best_d=999.
	for s in segments_near(p):
		var a=Vector2(s[0],s[1])
		var b=Vector2(s[2],s[3])
		var ab=b-a
		var t=clampf((p-a).dot(ab)/maxf(ab.length_squared(),.0001),0.,1.)
		var q=a+ab*t
		var dist=p.distance_to(q)
		if dist<best_d:
			best_d=dist
			var dir=ab.normalized()
			var sgn=1. if dir.cross(p-a)>=0. else -1.
			best=PackedFloat32Array([dist*sgn,s[6],lerpf(s[4],s[5],t),s[7]+ab.length()*t,dir.x,dir.y])
	return best

# --- Everything at a point ------------------------------------------------------------

# One call for the ground mesh: [height, shore distance, chill, forest, swamp, farm,
# dry, road distance (signed), road kind, mountain, pool].
static func sample(p:Vector2)->PackedFloat32Array:
	var f=natural(p)
	var settled=settle(p,f[0])
	var h=settled.x
	var urban=settled.y
	var road=road_at(p)
	var dist=absf(road[0])
	if dist<20.:h=lerpf(h,road[2],1.-smoothstep(4.5,17.,dist))
	var d=f[1]
	var m=f[4]
	var wild=1.-urban
	var swamp=f[3]*wild
	var pool=(.22-n_pool.get_noise_2dv(p))*30.+(1.-swamp)*60.
	var forest=smoothstep(-.12,.14,m)*(1.-.75*swamp)*wild
	var farm=smoothstep(-.08,-.3,m)*(1.-f[2])*smoothstep(50.,120.,d)*wild
	var dry=smoothstep(-.3,-.52,m)*wild
	var chill=chill_at(p,h,d)
	return PackedFloat32Array([h,d,chill,forest,swamp,farm,dry,road[0],road[1],f[2],pool,urban])

static func chill_at(p:Vector2,h:float,d:float)->float:
	return 205.-n_temp.get_noise_2dv(p)*135.+maxf(h,0.)*1.5-45.*(1.-smoothstep(0.,250.,d))

static func y(p:Vector2)->float:
	var h=base_height(p)
	var road=road_at(p)
	var dist=absf(road[0])
	if dist<20.:h=lerpf(h,road[2],1.-smoothstep(4.5,17.,dist))
	return h

static func xyz(p:Vector2,lift:=0.)->Vector3:
	return Vector3(p.x,y(p)+lift,p.y)

static func slope(p:Vector2)->Vector2:
	return Vector2(y(p+Vector2(.3,0))-y(p-Vector2(.3,0)),y(p+Vector2(0,.3))-y(p-Vector2(0,.3)))/.6

# Signed distance to open water, metres; negative in the sea, lakes and swamp pools.
# Pools are shallow, so they slow the car but never hold it.
static func dist(p:Vector2)->float:
	var d=shore_distance(p)
	var f=natural(p)
	var swamp=f[3]*(1.-settle(p,f[0]).y) if f[3]>0. else 0.
	var pool=(.22-n_pool.get_noise_2dv(p))*30.+(1.-swamp)*60.
	return minf(d,maxf(pool,-1.8))

# Direction from water towards land.
static func shore_normal(p:Vector2)->Vector2:
	var g=Vector2(dist(p+Vector2(.5,0))-dist(p-Vector2(.5,0)),dist(p+Vector2(0,.5))-dist(p-Vector2(0,.5)))
	return g.normalized() if g.length()>.0001 else Vector2.UP

# --- Snow ---------------------------------------------------------------------------

static func chill(p:Vector2,winter:float)->float:
	return chill_at(p,y(p),shore_distance(p))+winter*117.

static func snow(p:Vector2,winter:float,fresh:=0.)->float:
	return smoothstep(264.,322.,chill(p,winter)+fresh*FRESH_REACH)

# Where a storm falls as snow: a band below the lying snow line.
static func snowing(p:Vector2,winter:float)->float:
	# Summer storms only snow up high; in winter the lowlands get it too.
	return smoothstep(232.,282.,chill(p,winter))

# --- Surfaces -----------------------------------------------------------------------

static func ground_weights(p:Vector2)->PackedFloat32Array:
	var w=PackedFloat32Array([0.,0.,0.,0.,0.,0.])
	var road=road_at(p)
	var lane=1.-smoothstep(3.4,4.6,absf(road[0]))
	if lane>0.:w[int(road[1])]+=lane
	var off=1.-lane
	if off<=0.:return w
	var d=shore_distance(p)
	var beach=1.-smoothstep(14.,26.,d)
	w[SAND]+=off*beach
	var f=natural(p)
	var swamp=f[3]*(1.-settle(p,f[0]).y) if f[3]>0. else 0.
	var pool=(.22-n_pool.get_noise_2dv(p))*30.+(1.-swamp)*60.
	var mud=swamp*(1.-smoothstep(2.,9.,pool))
	w[MUD]+=off*(1.-beach)*mud
	w[GRASS]+=off*(1.-beach)*(1.-mud)
	return w

static func ground(p:Vector2)->Vector3:
	var w=ground_weights(p)
	var g=Vector3.ZERO
	for i in w.size():g+=GROUND[i]*w[i]
	return g

static func ground_kind(p:Vector2)->int:
	var w=ground_weights(p)
	var best=0
	for i in w.size():
		if w[i]>w[best]:best=i
	return best

# Distance to the nearest drivable lane, in road half-widths.
static func lane_gap(p:Vector2)->float:
	return absf(road_at(p)[0])

# --- Names --------------------------------------------------------------------------

static func upper(s:String)->String:
	return s.replace("i","İ").replace("ı","I").to_upper()

static func nearest_node(p:Vector2)->Dictionary:
	var c=Vector2i(floori(p.x/CELL),floori(p.y/CELL))
	var best={}
	var best_d=INF
	for dx in range(-1,2):
		for dy in range(-1,2):
			var n=node(c.x+dx,c.y+dy)
			if n.is_empty() or n.size==0:continue
			var dd=p.distance_to(n.p)
			if dd<best_d:
				best_d=dd
				best=n
	return best

static func biome(p:Vector2,winter:=0.)->String:
	var s=sample(p)
	if s[11]>.5:return "şehir"
	if s[1]<26.:return "kıyı"
	if snow(p,winter)>.6 and s[9]>.3:return "dağ"
	if s[9]>.35:return "dağ"
	if snow(p,winter)>.6:return "yayla"
	if s[4]>.5:return "bataklık"
	if s[3]>.4:return "orman"
	if s[6]>.5:return "bozkır"
	return "ova"

const BIOME_NAMES={"şehir":"","kıyı":" Sahili","dağ":" Dağları","yayla":" Yaylası","bataklık":" Bataklığı","orman":" Ormanı","bozkır":" Bozkırı","ova":" Ovası"}

static func region(p:Vector2)->String:
	var n=nearest_node(p)
	if n.is_empty():return upper(BIOME_NAMES[biome(p)].strip_edges())
	if p.distance_to(n.p)<n.radius:return upper(n.name)
	return upper(n.name+BIOME_NAMES[biome(p)])

# Never true: the world has no edge.
static func outside(_p:Vector2,_margin:=0.)->bool:
	return false

# --- Finding places -------------------------------------------------------------------

# A point on a road near `around`, with the road direction: [point, direction].
static func road_spot(around:Vector2,want_kind:=-1,max_cells:=3)->Array:
	for ring in max_cells+1:
		for dx in range(-ring,ring+1):
			for dy in range(-ring,ring+1):
				if maxi(absi(dx),absi(dy))!=ring:continue
				var c=Vector2i(floori(around.x/CELL)+dx,floori(around.y/CELL)+dy)
				for e in edges_of(c.x,c.y):
					if want_kind>=0 and e.kind!=want_kind:continue
					var pts:PackedVector2Array=e.pts
					var k=pts.size()/3
					return [pts[k],(pts[k+1]-pts[k]).normalized()]
	return [around,Vector2.UP]

# Nearest point with the given test true, searched on a spiral of rings.
static func find(around:Vector2,step:float,rings:int,test:Callable)->Vector2:
	if test.call(around):return around
	for r in range(1,rings+1):
		var n=r*8
		for k in n:
			var q=around+Vector2.from_angle(k*TAU/n)*r*step
			if test.call(q):return q
	return Vector2.INF
