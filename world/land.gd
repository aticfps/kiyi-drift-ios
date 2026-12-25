extends RefCounted
# The world is generated without limits from one number, its seed. Every place is a function
# of its position, so chunks can be built in any order, on any thread, and match.
#
# Three slow fields decide the land: elevation (sea, plains, hills, mountains),
# temperature (snow) and moisture (steppe, farmland, forest, swamp). Settlements sit
# on a jittered 1100 m grid; roads join neighbouring settlements.
const Cityplan=preload("res://world/cityplan.gd")
const Townplan=preload("res://world/townplan.gd")
const Landmark=preload("res://world/landmark.gd")
const Ranks=preload("res://world/ranks.gd")
# The world everybody began in; others are sown by world/genesis.gd.
const HOME:=1453
static var SEED:=HOME
const CELL:=1100.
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

# How high the crests of the mountains stand above their valleys.
const WALLS:=210.
# From one shelf of a cliffy mountain side to the next.
const STEP_HIGH:=19.

static var n_cont:=_noise(1,1./2600.,3)
static var n_lake:=_noise(2,1./650.,2)
static var n_lift:=_noise(3,1./1900.,2)
static var n_hill:=_noise(4,1./240.,3)
static var n_mtn:=_noise(5,1./2300.,2)
static var n_ridge:=_noise(6,1./1700.,3,false,.35)
static var n_temp:=_noise(7,1./3400.,2)
static var n_moist:=_noise(8,1./1500.,3)
static var n_pool:=_noise(9,1./38.,2)
static var n_wiggle:=_noise(10,1./260.,2)
static var n_river:=_noise(11,1./1500.,2,false,.3)
static var n_form:=_noise(12,1./1700.,2)
static var n_rise:=_noise(13,1./720.,2,false,.42)
static var n_gully:=_noise(14,1./640.,3,false,.45)

static var region_lock:=Mutex.new()
static var lock:=Mutex.new()
static var nodes:={}
static var buckets:={}
static var built:={}
static var edges_done:={}
static var edge_cache:={}

# How far nature has taken the roads back here, 0..1. The same sum as in coast.gdshader.
static func forsaken(p:Vector2)->float:
	return smoothstep(-.7,1.5,sin(p.x*.021+1.7*sin(p.y*.0131))+sin(p.y*.0243-1.3*sin(p.x*.0117)+2.1))

# Another world: the fields are drawn anew and nothing found out about the old one is kept.
# Only through Genesis.use(), while no thread asks about the land.
static func sow(code:int):
	SEED=code
	n_cont=_noise(1,1./2600.,3)
	n_lake=_noise(2,1./650.,2)
	n_lift=_noise(3,1./1900.,2)
	n_hill=_noise(4,1./240.,3)
	n_mtn=_noise(5,1./2300.,2)
	n_ridge=_noise(6,1./1700.,3,false,.35)
	n_temp=_noise(7,1./3400.,2)
	n_moist=_noise(8,1./1500.,3)
	n_pool=_noise(9,1./38.,2)
	n_wiggle=_noise(10,1./260.,2)
	n_river=_noise(11,1./1500.,2,false,.3)
	n_form=_noise(12,1./1700.,2)
	n_rise=_noise(13,1./720.,2,false,.42)
	n_gully=_noise(14,1./640.,3,false,.45)
	forget()
	camps=HOME_CAMPS if code==HOME else find_camps()
	camp_squares=squares_of(camps)
	forget()

static func forget():
	for known in [nodes,buckets,built,edges_done,edge_cache,cities,places,pads,trunk_cache,straights,climbs,arm_cache,banks,runs,asked,stood,tips]:known.clear()
	if over_mountains!=null:over_mountains.climbs.clear()
	Ranks.forget()

static func _noise(k:int,f:float,octaves:int,ridged:=false,gain:=.5)->FastNoiseLite:
	var n=FastNoiseLite.new()
	n.seed=SEED*31+k
	n.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency=f
	n.fractal_type=FastNoiseLite.FRACTAL_RIDGED if ridged else FastNoiseLite.FRACTAL_FBM
	n.fractal_octaves=octaves
	n.fractal_gain=gain
	return n

static func hash2(i:int,j:int,k:int)->float:
	var h=(i*73856093)^(j*19349663)^(k*83492791)^SEED
	h=(h^(h>>13))*1274126177
	h=h^(h>>16)
	return float(h&0xffffff)/16777216.

# The same dice for a world that is not in use (world/genesis.gd).
static func hash_of(i:int,j:int,k:int,code:int)->float:
	var h=(i*73856093)^(j*19349663)^(k*83492791)^code
	h=(h^(h>>13))*1274126177
	h=h^(h>>16)
	return float(h&0xffffff)/16777216.

# --- Natural ground ---------------------------------------------------------------

# Distance-like value to open water, in metres; negative in it.
static func shore_distance(p:Vector2)->float:
	return minf(still_distance(p),river(p))

static func sea_distance(p:Vector2)->float:
	return (n_cont.get_noise_2dv(p)+.2)*1500.

# To the sea or a lake, whatever runs into them.
static func still_distance(p:Vector2)->float:
	var lake=(.62-n_lake.get_noise_2dv(p))*700.+maxf(0.,n_mtn.get_noise_2dv(p))*400.
	return minf(sea_distance(p),lake)

# Where the game begins the land has no rivers and no cliffs: people have built there.
# The camps are where a survivor's life can start (life/life.gd).
const OLD_LAND:=650.
const HOME_CAMPS:=[Vector2(2461,-2142),Vector2(-1785,-5643),Vector2(-4576,916),Vector2(-3298,-3426),Vector2(3862,-1319),
	Vector2(-5514,5700),Vector2(3440,5654),Vector2(-6524,3806),Vector2(-4419,2070),Vector2(2212,-1549),
	Vector2(-6728,-163),Vector2(-3397,-6741),Vector2(-2540,1687),Vector2(-2017,-1042),Vector2(6670,-260)]
static func wilds(p:Vector2)->float:
	var out=smoothstep(OLD_LAND,OLD_LAND+350.,p.length())
	# Camps by squares of 1000 m, each listed in all it reaches into.
	for c in camp_squares.get(Vector2i((p*.001).floor()),[]):out=minf(out,smoothstep(240.,460.,c.distance_to(p)))
	return out
static var camps:Array=HOME_CAMPS
static var camp_squares:=squares_of(HOME_CAMPS)

# Where a life can begin in another world: deep woods on gentle land with room around, far
# from every city. Places, roads and motorways keep away from them as in the first world.
const CAMP_COUNT:=15
static func find_camps()->Array:
	camp_squares={}
	var out=[]
	# Each round asks for less, so that even a world of steppes and islands has a few.
	for easy in 4:
		for k in 420:
			if out.size()>=CAMP_COUNT:break
			var p=Vector2.from_angle(TAU*hash2(k,easy,3001))*lerpf(1700.,7200.+1500.*easy,sqrt(hash2(k,easy,3002)))
			p=p.round()
			if out.any(func(c):return c.distance_to(p)<1500.-200.*easy):continue
			if not wooded(p,.14-.045*easy):continue
			var lonely=true
			for i in [-1,1]:
				for j in [-1,1]:
					var c=city_of(floori((p.x+i*1900.)/CELL),floori((p.y+j*1900.)/CELL))
					if not c.is_empty() and c.p.distance_to(p)<c.radius+760.:lonely=false
			if lonely:out.append(p)
		if out.size()>=CAMP_COUNT-5*easy:break
	if out.is_empty():out.append(Vector2(1900,0))
	return out

static func wooded(p:Vector2,moist:float)->bool:
	for q in [Vector2.ZERO,Vector2(150,0),Vector2(-150,0),Vector2(0,150),Vector2(0,-150),Vector2(290,0),Vector2(-290,0),Vector2(0,290),Vector2(0,-290)]:
		var f=natural(p+q,false)
		var near=q.length()<200.
		if f[1]<(90. if near else 40.) or f[2]>.25 or f[3]>(.25 if near else .6):return false
		if near and f[4]<(moist if q==Vector2.ZERO else moist-.1):return false
	return chill_at(p,natural(p,false)[0],natural(p,false)[5])<262.
static func squares_of(list:Array)->Dictionary:
	var out={}
	for c in list:
		for x in [-460.,460.]:
			for y in [-460.,460.]:
				var k=Vector2i(((c+Vector2(x,y))*.001).floor())
				if not out.has(k):out[k]=[]
				if not out[k].has(c):out[k].append(c)
	return out

# To the bank of a river. They follow the line where a slow field is zero, so they never
# end but in the sea, a lake, or as a brook among the mountains. Cities have none.
static func river(p:Vector2)->float:
	var v=absf(n_river.get_noise_2dv(p))
	var far=v*1150.
	if v<.085:
		# Close by, the true distance: the banks run even.
		var fall=Vector2(n_river.get_noise_2d(p.x+4.,p.y)-n_river.get_noise_2d(p.x-4.,p.y),n_river.get_noise_2d(p.x,p.y+4.)-n_river.get_noise_2d(p.x,p.y-4.)).length()/8.
		far=lerpf(minf(v/maxf(fall,.00025),200.),far,smoothstep(.045,.085,v))
	if far>420.:return far
	var width=4.6+4.4*n_wiggle.get_noise_2dv(p*.42)
	width-=230.*smoothstep(-.02,.3,n_mtn.get_noise_2dv(p))+500.*(1.-wilds(p))
	var city=city_of(floori(p.x/CELL),floori(p.y/CELL))
	if not city.is_empty():width-=500.*(1.-smoothstep(city.radius+60.,city.radius+420.,p.distance_to(city.p)))
	return far-width

# 1 where the nearest water is a lake or a river, 0 at the sea.
static func fresh(p:Vector2)->float:
	return smoothstep(4.,45.,sea_distance(p)-shore_distance(p))

# Which way the water of a river runs here and how much of a river it is: length 0..1.
static func stream(p:Vector2)->Vector2:
	var d=river(p)
	if d>9. or still_distance(p)<d:return Vector2.ZERO
	var fall=Vector2(n_river.get_noise_2d(p.x+3.,p.y)-n_river.get_noise_2d(p.x-3.,p.y),n_river.get_noise_2d(p.x,p.y+3.)-n_river.get_noise_2d(p.x,p.y-3.))
	return fall.orthogonal().normalized()*(1.-smoothstep(4.,9.,d))*smoothstep(-6.,18.,still_distance(p)-d)

# Whether the nearest open water is the sea.
static func salty(p:Vector2)->bool:
	var sea=sea_distance(p)
	return sea<8. and sea<=shore_distance(p)+.01

# The shape of the country between the mountains, metres to add. Plains, rolling hills and
# table lands with steep edges take turns over a kilometre or two. Hills stand between
# valleys that branch and join like those that water cuts, and get steeper towards the top
# of a valley than at its floor.
static func relief(p:Vector2,shore:float)->float:
	var form=n_form.get_noise_2dv(p)
	var hilly=smoothstep(-.3,.2,form)
	# Bent a little: straight noise has no spurs and no hollows.
	var bend=Vector2(n_wiggle.get_noise_2dv(p*.6),n_wiggle.get_noise_2dv(p*.6+Vector2(431.,-977.)))*52.
	var old=wilds(p)
	var q=p+bend
	var rise=n_rise.get_noise_2dv(q)
	var out=n_hill.get_noise_2dv(p)*lerpf(3.,6.,hilly)
	var side=minf(absf(n_gully.get_noise_2dv(q))*2.6,1.)
	side=side*(1.6-.6*side)
	var hill=smoothstep(-.5,.6,rise)
	out+=side*(.25+.75*hill)*lerpf(6.,46.,hilly)*lerpf(.5,1.,old)
	# Table lands: flat above, a scarp of soft rock around them.
	var table=smoothstep(.12,.32,n_form.get_noise_2dv(p*1.3+Vector2(-5200.,3100.)))*old
	if table>.01:
		var edge=rise+.1*n_hill.get_noise_2dv(p*1.7)
		out=lerpf(out,(17.*smoothstep(.04,.12,edge)+12.*smoothstep(-.26,-.18,edge)+out*.3),(table-.01)/.99)
	return out

static func mountains(p:Vector2)->float:
	return smoothstep(.1,.45,n_mtn.get_noise_2dv(p))

# Elevation of the land before roads and settlements level it, plus the fields it uses.
# Returns [height, shore distance, mountain, swamp, moisture, distance to sea or lake].
static func natural(p:Vector2,rivers:=true)->PackedFloat32Array:
	var still=still_distance(p)
	var d=minf(still,river(p)) if rivers else still
	var m=n_moist.get_noise_2dv(p)
	var mtn=mountains(p)
	var lift=(n_lift.get_noise_2dv(p)+1.)*14.
	var swamp=smoothstep(.18,.42,m)*(1.-mtn)*(1.-smoothstep(12.,20.,lift))*smoothstep(25.,90.,d)
	# The mountains rise over a wider belt than the one that counts as mountain land.
	var tall=smoothstep(.03,.72,n_mtn.get_noise_2dv(p))
	# Rounded crests with valleys between them, so that most sides can still be climbed.
	var ridge=1.-smoothstep(0.,.5,absf(n_ridge.get_noise_2dv(p)))
	ridge=(ridge*WALLS+30.)*tall*smoothstep(-40.,520.,d)
	var inland=smoothstep(0.,160.,d)
	var h=.075*clampf(d,-.12,11.)+inland*(lift*(1.-.6*swamp)+ridge)
	if inland>0. and swamp<1.:h+=inland*relief(p,d)*(1.-.88*swamp)*(1.-.55*tall)
	# Mountain sides break into steps: a cliff, then a shelf, then the next cliff.
	if mtn>.12 and rivers:
		# Not at the water: there it lies as flat as before.
		var broken=mtn*smoothstep(.12,.24,mtn)*wilds(p)*smoothstep(12.,110.,d)*smoothstep(-.32,.02,n_wiggle.get_noise_2dv(p*.5+Vector2(1900.,-700.)))
		if broken>.01:
			var step=h/STEP_HIGH+n_pool.get_noise_2dv(p*.3)*.7
			var part=step-floorf(step)
			h+=STEP_HIGH*(broken-.01)*((part*3. if part<.2 else .6+(part-.2)*.5)-part)
	return PackedFloat32Array([h,d,mtn,swamp,m,still])

# --- Settlements --------------------------------------------------------------------

# Names of places are foreign, by the player's wish; as many as before, so that no world moves.
const PREFIX=["Ash","Black","Brook","Cold","Copper","Elm","Fair","Fox","Glen","Grey","Hart","High","Iron","Lake","Long","Marsh","Mill","Oak","Raven","Red","Stone","West","White","Winter"]
const SUFFIX=["ford","field","wood","ton","bury","dale","haven","mere","well","port","ridge","vale","ham","wick","ley","cross"]
# A city takes one of these.
const CITY=["burgh","chester","minster"]

# Cities are rare: at most one in every 7 x 7 grid cells, near the middle of those, where
# there is room for two kilometres of streets. Empty where the land has none.
const CITY_GRID:=7
static var cities:={}
static var places:={}
static func city_of(i:int,j:int)->Dictionary:
	var m=Vector2i(floori(i/float(CITY_GRID)),floori(j/float(CITY_GRID)))
	lock.lock()
	var known=cities.get(m)
	lock.unlock()
	if known!=null:return known
	var found=find_city(m)
	lock.lock()
	cities[m]=found
	lock.unlock()
	return found

static func find_city(m:Vector2i)->Dictionary:
	for k in 16:
		var c=m*CITY_GRID+Vector2i(1+int(hash2(m.x,m.y,700+k)*5.),1+int(hash2(m.x,m.y,720+k)*5.))
		var p=(Vector2(c)+Vector2(.4+.2*hash2(m.x,m.y,740+k),.4+.2*hash2(m.x,m.y,760+k)))*CELL
		# Rivers keep away from cities, so they must not ask where one is.
		var f=natural(p,false)
		if f[1]<150. or f[2]>.2 or f[3]>.3:continue
		var wet=0
		var steep=0
		var sum=f[0]
		for a in 8:
			for r in [.35,.7,1.]:
				var g=natural(p+Vector2.from_angle(a*TAU/8.+r)*Cityplan.RADIUS*r,false)
				sum+=maxf(g[0],0.)
				if g[1]<20. or g[3]>.6:wet+=1
				if g[2]>.4:steep+=1
		if wet>3 or steep>2:continue
		var h=lerpf(f[0],sum/25.,.7)
		var style="coast" if f[1]<450. else ("highland" if chill_at(p,h,f[1])>268. else ("timber" if f[4]>.05 else "plain"))
		var name=PREFIX[int(hash2(c.x,c.y,41)*PREFIX.size())]+CITY[int(hash2(c.x,c.y,42)*3.)]
		return {"style":style,"angle":(hash2(c.x,c.y,91)-.5)*.7,"layout":0,"p":p,"h":h,"size":4,"name":name,"cell":c,"radius":Cityplan.RADIUS}
	return {}

# Node of a grid cell: a settlement or a plain junction. Empty when the cell has no dry,
# gentle ground for one. size: 0 junction, 1 hamlet, 2 village, 3 town, 4 city.
static func place(i:int,j:int)->Dictionary:
	var key=Vector2i(i,j)
	lock.lock()
	var known=places.get(key)
	lock.unlock()
	if known!=null:return known
	var found={}
	var city=city_of(i,j)
	if not city.is_empty() and city.cell==key:found=city
	var beside=not city.is_empty() and maxi(absi(city.cell.x-i),absi(city.cell.y-j))==1
	for k in 14:
		if not found.is_empty():break
		var p=Vector2(i+.2+.6*hash2(i,j,k*2+1),j+.2+.6*hash2(i,j,k*2+2))*CELL
		var draw=hash2(i,j,40)
		var size=0 if draw<.58 else (1 if draw<.81 else (2 if draw<.94 else 3))
		if beside:
			# Room for the city: only hamlets and junctions right outside it.
			size=mini(size,1)
			var off=p-city.p
			var least=city.radius+300.+45.*size
			if off.length()<least:p=city.p+off.normalized()*least
		var f=natural(p)
		if f[1]<60. or f[2]>.45 or f[3]>.55:continue
		# A town stands beside a river, not across it, if there is room.
		if k<10 and river(p)<65.+45.*size:continue
		# And far from where a survivor starts alone in the woods.
		if camps.any(func(c):return c.distance_to(p)<620.+45.*size):continue
		if f[5]<220. and size==0 and hash2(i,j,43)<.25:size=1
		# No two places near each other share a name.
		var word=posmod(i*157+j*211+SEED,PREFIX.size()*SUFFIX.size())
		var name=PREFIX[word%PREFIX.size()]+SUFFIX[word/PREFIX.size()]
		var style="coast" if f[5]<225. else ("highland" if chill_at(p,f[0],f[5])>268. else ("timber" if f[4]>.05 else "plain"))
		found={"style":style,"angle":hash2(i,j,91)*PI,"layout":int(hash2(i,j,92)*3.),"p":p,"h":f[0],"size":size,"name":name,"cell":key,"radius":50.+45.*size}
		break
	lock.lock()
	places[key]=found
	lock.unlock()
	return found

# The same place, turned so that its streets point to where its roads go.
static func node(i:int,j:int)->Dictionary:
	var key=Vector2i(i,j)
	lock.lock()
	var known=nodes.get(key)
	lock.unlock()
	if known!=null:return known
	var found=place(i,j).duplicate()
	if not found.is_empty() and found.size>0 and found.size<4:found.angle=bearing(found)
	lock.lock()
	nodes[key]=found
	lock.unlock()
	return found

static func bearing(n:Dictionary)->float:
	var arms=Townplan.arm_angles(n)
	var goals=[]
	for d in [Vector2i(1,0),Vector2i(0,1),Vector2i(1,1),Vector2i(-1,0),Vector2i(0,-1),Vector2i(-1,-1)]:
		var o=n.cell+d
		var first=n.cell.min(o)
		var step=(o-n.cell).abs()
		# As in make_trunks.
		if step==Vector2i(1,1) and hash2(first.x,first.y,50)>.3:continue
		var other=place(o.x,o.y)
		if other.is_empty() or hash2(first.x,first.y,51+step.x+step.y*2)<.12 and other.size<4:continue
		goals.append([(other.p-n.p).angle(),1.+.4*other.size])
	if goals.is_empty():return n.angle
	var best=n.angle
	var most=-INF
	for k in 72:
		var a=k*TAU/72.
		var sum=0.
		var used={}
		for g in goals:
			var near=-1.
			var which=0
			for m in arms.size():
				var c=cos(g[0]-a-arms[m])
				if c>near:
					near=c
					which=m
			sum+=g[1]*(near-(.35 if used.has(which) else 0.))
			used[which]=true
		if sum>most:
			most=sum
			best=a
	return best

# The levelled ground around: [centre x, centre y, height, where it ends, where it is even,
# radius if it is a city].
static var pads:={}
static func pads_near(c:Vector2i)->Array:
	lock.lock()
	var known=pads.get(c)
	lock.unlock()
	if known!=null:return known
	var out=[]
	for dx in range(-1,2):
		for dy in range(-1,2):
			var n=node(c.x+dx,c.y+dy)
			if n.is_empty():continue
			var r=n.radius+(30. if n.size<4 else 190.)
			out.append(PackedFloat32Array([n.p.x,n.p.y,n.h,r,r*(.55 if n.size<4 else .8),n.radius if n.size==4 else 0.]))
	lock.lock()
	pads[c]=out
	lock.unlock()
	return out

# 1 inside a city, 0 in the country. No fields and no woods between its houses.
static func urban(p:Vector2)->float:
	for n in pads_near(Vector2i(floori(p.x/CELL),floori(p.y/CELL))):
		if n[5]>0.:return 1.-smoothstep(n[5]*.93,n[5]*1.03,p.distance_to(Vector2(n[0],n[1])))
	return 0.

# A city drained the marsh it was built on.
static func marsh(p:Vector2,f:PackedFloat32Array)->float:
	return f[3]*(1.-urban(p)) if f[3]>0. else 0.

# Level ground for a settlement. Water near by keeps its own level: a pad never lifts a lake.
static func settlement_pad(p:Vector2,h:float,shore:float)->float:
	if shore<=0.:return h
	for n in pads_near(Vector2i(floori(p.x/CELL),floori(p.y/CELL))):
		var dist=p.distance_to(Vector2(n[0],n[1]))
		if dist<n[3]:h=lerpf(h,n[2]+clampf((h-n[2])*.12,-1.6,1.6),(1.-smoothstep(n[4],n[3],dist))*smoothstep(0.,36.,shore))
	return h

# Ground before roads: natural land levelled around settlements.
static func base_height(p:Vector2)->float:
	var f=natural(p)
	return settlement_pad(p,f[0],f[1])

# --- Roads --------------------------------------------------------------------------

# Lowest a deck lies above the water, and how much more in the middle of a wide one.
const BRIDGE_DECK:=2.5
const BRIDGE_RISE:=2.1
# A bridge reaches this far over the bank.
const BRIDGE_END:=5.5
const BRIDGE_HALF:=4.3

# Whether a road needs a bridge here: water under or right beside its lanes.
static func wet_road(c:Vector2,dir:Vector2,narrow:=1.)->bool:
	var d=shore_distance(c)
	if d<BRIDGE_END:return true
	if d>16./minf(1.,narrow):return false
	var side=dir.orthogonal()*4.5/minf(1.,narrow)
	return minf(shore_distance(c+side),shore_distance(c-side))<BRIDGE_END

static func by_bridge(c:Vector2,dir:Vector2,narrow:=1.)->bool:
	return wet_road(c,dir,narrow) or wet_road(c+dir*1.6,dir,narrow) or wet_road(c-dir*1.6,dir,narrow)

# How high a road must lie at this point.
static func clear_height(q:Vector2)->float:
	var d=shore_distance(q)
	if d>=BRIDGE_END+3.:return .7
	return minf(natural(q)[0],1.)+BRIDGE_DECK+BRIDGE_RISE*smoothstep(0.,70.,-d)

# out_a, out_b: which way it leaves its two ends, if that is given.
# Polyline of a road with smoothed bed heights and arc length at each point.
static func road_line(a:Vector2,b:Vector2,ha:float,hb:float,salt:int,wiggle:float,out_a:=Vector2.ZERO,out_b:=Vector2.ZERO)->Array:
	var length=a.distance_to(b)
	var n=maxi(2,ceili(length/16.))
	var side=(b-a).normalized().orthogonal()
	var pts=PackedVector2Array()
	var hs=PackedFloat32Array()
	# The further it has to turn, the sooner it does; so two roads from one gate part at once.
	var bow_a=minf(130.,length*.3)*lerpf(1.,.5,smoothstep(.1,1.4,absf(out_a.angle_to(b-a)))) if out_a!=Vector2.ZERO else 0.
	var bow_b=minf(130.,length*.3)*lerpf(1.,.5,smoothstep(.1,1.4,absf(out_b.angle_to(a-b)))) if out_b!=Vector2.ZERO else 0.
	for k in n+1:
		var t=float(k)/n
		# It leaves a street the way the street points, and bends towards its goal.
		var q=a.lerp(b,t)
		if out_a!=Vector2.ZERO or out_b!=Vector2.ZERO:
			var c=a+(out_a*bow_a if out_a!=Vector2.ZERO else (b-a)*.33)
			var d=b+(out_b*bow_b if out_b!=Vector2.ZERO else (a-b)*.33)
			q=a.bezier_interpolate(c,d,b,t)
		pts.append(q+side*sin(PI*t)*wiggle*n_wiggle.get_noise_2d(t*length,float(salt%9973)))
	keep_level(pts,side)
	keep_dry(pts,side)
	loosen(pts,out_a,out_b)
	# Over lakes and the sea the road becomes a bridge, carried above the water.
	var need=PackedFloat32Array()
	for k in n+1:
		var least=clear_height(pts[k])
		if k>0:least=maxf(least,clear_height((pts[k]+pts[k-1])*.5))
		if k<n:least=maxf(least,clear_height((pts[k]+pts[k+1])*.5))
		need.append(least)
		hs.append(maxf(base_height(pts[k]),least))
	hs[0]=ha
	hs[n]=hb
	for pass_i in 3:
		var out=hs.duplicate()
		for k in range(1,n):
			var sum=0.
			var w=0.
			for o in range(-2,3):
				var kk=clampi(k+o,0,n)
				sum+=hs[kk]
				w+=1.
			out[k]=maxf(sum/w,need[k])
		hs=out
	# Bridge ramps next to a low town end keep the grade drivable.
	for k in range(1,n):hs[k]=clampf(hs[k],hs[k-1]-.22*pts[k].distance_to(pts[k-1]),hs[k-1]+.22*pts[k].distance_to(pts[k-1]))
	for k in range(n-1,0,-1):hs[k]=clampf(hs[k],hs[k+1]-.22*pts[k].distance_to(pts[k+1]),hs[k+1]+.22*pts[k].distance_to(pts[k+1]))
	return [pts,hs]

# No bend tighter than BEND metres: the points around it move until a car can follow.
const BEND:=24.
static func loosen(pts:PackedVector2Array,out_a:Vector2,out_b:Vector2):
	var n=pts.size()-1
	if n<4:return
	for turn in 360:
		var some=false
		if turn%8==0:spread(pts)
		for k in range(1,n):
			var u=pts[k]-pts[k-1]
			var v=pts[k+1]-pts[k]
			if absf(u.angle_to(v))*BEND*2.<u.length()+v.length():continue
			pts[k]=pts[k]*.5+(pts[k-1]+pts[k+1])*.25
			some=true
		# It goes on the way the street ends.
		for s in 2:
			var way=out_a if s==0 else out_b
			if way==Vector2.ZERO:continue
			var o=0 if s==0 else n
			var i=1 if s==0 else n-1
			var step=pts[i]-pts[o]
			if absf(way.angle_to(step))*BEND*2.<step.length():continue
			pts[i]=pts[i].lerp(pts[o]+way*step.length(),.5)
			some=true
		if not some:return

# The same number of points on the same line, at equal distances.
static func spread(pts:PackedVector2Array):
	var n=pts.size()-1
	var old=pts.duplicate()
	var length=0.
	for k in n:length+=old[k].distance_to(old[k+1])
	var run=0.
	var i=1
	for k in n:
		var d=old[k].distance_to(old[k+1])
		while d>0. and i<n and run+d>=length*i/n:
			pts[i]=old[k].lerp(old[k+1],(length*i/n-run)/d)
			i+=1
		run+=d

# Roads go round a hill rather than over it: where the land beside the line lies closer to
# the height of the road before and after, the line moves there.
static func keep_level(pts:PackedVector2Array,side:Vector2):
	var n=pts.size()-1
	if n<12:return
	var high=PackedFloat32Array()
	for q in pts:high.append(natural(q)[0])
	for turn in 4:
		var off=PackedFloat32Array()
		off.resize(n+1)
		var some=false
		for k in range(4,n-3):
			var mean=0.
			for o in range(-5,6):mean+=high[clampi(k+o,0,n)]
			mean/=11.
			if absf(high[k]-mean)<1.5:continue
			var fall=(natural(pts[k]+side*7.)[0]-natural(pts[k]-side*7.)[0])/14.
			if absf(fall)<.05:continue
			off[k]=clampf((mean-high[k])/fall,-14.,14.)
			some=true
		if not some:return
		var before=pts.duplicate()
		for k in range(1,n):
			var sum=0.
			for o in range(-2,3):sum+=off[clampi(k+o,0,n)]
			pts[k]+=side*sum*.2*minf(1.,minf(k,n-k)/8.)
		# No bend tighter than a cart can take.
		var even=pts.duplicate()
		for k in range(1,n):even[k]=pts[k]*.5+(pts[k-1]+pts[k+1])*.25
		for k in range(1,n):pts[k]=even[k]
		for k in range(1,n):if pts[k]!=before[k]:high[k]=natural(pts[k])[0]

# A road that only brushes the shore moves inland, instead of running along it in the water.
static func keep_dry(pts:PackedVector2Array,side:Vector2):
	var n=pts.size()-1
	var shore=PackedFloat32Array()
	var close=false
	for q in pts:
		shore.append(shore_distance(q))
		close=close or shore[-1]<13.
	if not close:return
	for turn in 4:
		var off=PackedFloat32Array()
		off.resize(n+1)
		for k in range(1,n):
			var d=shore[k]
			if d>13. or d<-14.:continue
			var q=pts[k]
			var away=Vector2(shore_distance(q+Vector2(2,0))-shore_distance(q-Vector2(2,0)),shore_distance(q+Vector2(0,2))-shore_distance(q-Vector2(0,2)))*.25
			var pull=away.dot(side)
			if absf(pull)<.7*maxf(away.length(),.01):continue
			off[k]=clampf((13.-d)/pull,-12.,12.)
		for k in range(1,n):
			var shift=off[k]*.6+(off[k-1]+off[k+1])*.2
			if shift!=0.:pts[k]+=side*shift
		# Over open water it runs as straight as its two ends allow.
		for i in 5:
			var out=pts.duplicate()
			for k in range(1,n):
				if shore[k]<-6.:out[k]=pts[k]*.4+(pts[k-1]+pts[k+1])*.3
			for k in range(1,n):pts[k]=out[k]
		for k in range(1,n):shore[k]=shore_distance(pts[k])
	# No sharp corner where it comes back to its line.
	for i in 2:
		var out=pts.duplicate()
		for k in range(1,n):
			if shore[k]<45.:out[k]=pts[k]*.5+(pts[k-1]+pts[k+1])*.25
		for k in range(1,n):pts[k]=out[k]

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

# Roads from node (i,j) to other nodes, without the streets of the town itself.
static var trunk_cache:={}
static func trunks_of(i:int,j:int)->Array:
	var key=Vector2i(i,j)
	lock.lock()
	var hit=trunk_cache.get(key)
	lock.unlock()
	if hit!=null:return hit
	var out=make_trunks(i,j)
	lock.lock()
	if trunk_cache.size()>4000:trunk_cache.clear()
	trunk_cache[key]=out
	lock.unlock()
	return out

# The four scripts that ask this one about the ground, so it cannot name them itself. All are
# fetched at once and once only, by the main thread before the first task is given out
# (world.gd build, ranks.gd survey): several cores fetching one at the same time is no good.
static var fetching:=Mutex.new()
static func fetch():
	fetching.lock()
	if motorways==null:motorways=load("res://world/motorway.gd")
	if junctions==null:junctions=load("res://world/flyover.gd")
	if railways==null:railways=load("res://world/railway.gd")
	if over_mountains==null:over_mountains=load("res://world/passes.gd")
	fetching.unlock()

# The motorways between cities.
static var motorways:GDScript
static func ways()->GDScript:
	if motorways==null:fetch()
	return motorways

# Is this the number of a motorway.
static func fast(z:int)->bool:
	return z>=4 and z<10

# Is it a railway: they are numbered below nought.
static func rail(z:int)->bool:
	return z<0

# Is it an ordinary road from place to place.
static func plain(z:int)->bool:
	return z>=0 and z<4

# Slip roads and loops of the junctions (world/flyover.gd) carry numbers from here on.
const RAMP:=1000000
# Roads that lead to a large junction, from here on. They are like any road between places.
const FEED:=3000000
static var junctions:GDScript
static func flyovers()->GDScript:
	if junctions==null:fetch()
	return junctions

# Ribbons of road that shape the ground around them: cell -> pieces (world/flyover.gd).
static var banks:={}

static var railways:GDScript
static func tracks()->GDScript:
	if railways==null:fetch()
	return railways

# A road between places by its number, motorways included; empty if there is none.
static func road_of(id:Vector3i)->Dictionary:
	if fast(id.z):return ways().way(id)
	if rail(id.z):return tracks().way(id)
	if id.z>=RAMP:return flyovers().line_of(id)
	for e in trunks_of(id.x,id.y):
		if e.id==id:return e
	return {}

# Roads that reach node (i,j) but belong to a neighbour.
static func incoming(i:int,j:int)->Array:
	var out=[]
	for d in [Vector2i(1,0),Vector2i(0,1),Vector2i(1,1)]:
		for e in trunks_of(i-d.x,j-d.y):
			if e.id.z==d.x+d.y*2:out.append(e)
	return out

# Where a road from another place reaches a settlement, and which way it leads out there:
# the end of the street or the avenue that points that way.
static func gate(n:Dictionary,to:Vector2)->Array:
	if n.size==0:return [n.p,Vector2.ZERO]
	if n.size<4:
		var found=[n.p,Vector2.ZERO]
		# Nobody drives out at the far side to come back around the houses.
		var off=1.9
		for arm in arms_of(n):
			var k=arm.pts.size()-1
			if k<2 or arm.pts[k].distance_to(n.p)<44.:continue
			var turn=absf(angle_difference((arm.pts[k]-n.p).angle(),(to-n.p).angle()))
			if turn<off:
				off=turn
				found=[arm.pts[k],arm.pts[k-1].direction_to(arm.pts[k])]
		return found
	var way=(to-n.p).rotated(-n.angle).angle()
	var best=[Vector2.INF,Vector2.ZERO]
	var least=1.1
	for g in Cityplan.gates(n):
		var turn=absf(angle_difference(g[0].angle(),way))
		if turn>=least:continue
		# The avenue behind it has to be there.
		var dry=true
		for k in 14:dry=dry and wet(Cityplan.behind(n,g,k))>=8.
		if dry:
			least=turn
			best=[n.p+g[0].rotated(n.angle),-g[1].rotated(n.angle)]
	return best

# All of them: those that run straight, and those that climb over the mountains.
static func make_trunks(i:int,j:int)->Array:
	var found=straight(i,j)
	var out=found[0].map(ranked)
	for o in found[1]:
		var e=climb_of(o)
		if not e.is_empty():out.append(ranked(e))
	return out

# With what it is for. The lines come first: which of them can be laid decides over the rest.
static func ranked(e:Dictionary)->Dictionary:
	var out=e.duplicate()
	out.rank=Ranks.of(e.id)
	out.kind=surface(out.rank)
	return out

# The way over the mountains for one of them, looked for once.
static var climbs:={}
static func climb_of(o:Dictionary)->Dictionary:
	lock.lock()
	var hit=climbs.get(o.id)
	lock.unlock()
	if hit!=null:return hit
	hit=passes().lay(o)
	lock.lock()
	if climbs.size()>4000:climbs.clear()
	climbs[o.id]=hit
	lock.unlock()
	return hit

# The roads of a node as far as they matter inside an area. Ways over mountains that cannot
# get there are not looked for, which takes longer than everything else about a road. Only
# their lines: what they are for may not be known yet, and is a long story of its own.
static func trunks_in(i:int,j:int,area:Rect2)->Array:
	lock.lock()
	var hit=trunk_cache.get(Vector2i(i,j))
	lock.unlock()
	if hit!=null:return hit
	var found=straight(i,j)
	var out=found[0].duplicate()
	for o in found[1]:
		if not passes().reach(o).intersects(area):continue
		var e=climb_of(o)
		if not e.is_empty():out.append(e)
	return out

static var over_mountains:GDScript
static func passes()->GDScript:
	if over_mountains==null:fetch()
	return over_mountains

# [the roads of a node, what the land was too steep for: {"id","from","to","ha","hb","out_a",
# "out_b","kind"}].
static var straights:={}
static func straight(i:int,j:int)->Array:
	var key=Vector2i(i,j)
	lock.lock()
	var hit=straights.get(key)
	lock.unlock()
	if hit!=null:return hit
	hit=make_straight(i,j)
	lock.lock()
	if straights.size()>4000:straights.clear()
	straights[key]=hit
	lock.unlock()
	return hit

static func make_straight(i:int,j:int)->Array:
	var out=[]
	var hard=[]
	var a=node(i,j)
	if a.is_empty():return [out,hard]
	for dir in [Vector2i(1,0),Vector2i(0,1),Vector2i(1,1)]:
		if dir==Vector2i(1,1) and hash2(i,j,50)>.3:continue
		var b=node(i+dir.x,j+dir.y)
		if b.is_empty():continue
		if hash2(i,j,51+dir.x+dir.y*2)<.12 and a.size<4 and b.size<4:continue
		var salt=i*7919+j*104729+dir.x*31+dir.y*17
		var way_a=gate(a,b.p)
		var way_b=gate(b,a.p)
		var from:Vector2=way_a[0]
		var to:Vector2=way_b[0]
		if from==Vector2.INF or to==Vector2.INF:continue
		# Roads between other places go round a city.
		var city=city_of(i,j)
		if not city.is_empty() and a.size<4 and b.size<4 and Geometry2D.get_closest_point_to_segment(city.p,from,to).distance_to(city.p)<city.radius+90.:continue
		# Nobody ever needed a road where a survivor wakes.
		if camps.any(func(c):return Geometry2D.get_closest_point_to_segment(c,from,to).distance_to(c)<590.):continue
		var line=road_line(from,to,a.h if a.size==0 else base_height(from),b.h if b.size==0 else base_height(to),salt,minf(70.,from.distance_to(to)*.07),way_a[1],way_b[1])
		var hs:PackedFloat32Array=line[1]
		# Leave out roads that would need deep cuts through mountains.
		var steep=false
		for k in hs.size():
			if absf(base_height(line[0][k])-hs[k])>16.:steep=true
		var id=Vector3i(i,j,dir.x+dir.y*2)
		if steep:hard.append({"id":id,"from":from,"to":to,"ha":hs[0],"hb":hs[-1],"out_a":way_a[1],"out_b":way_b[1]})
		else:out.append({"id":id,"pts":line[0],"hs":hs})
	return [out,hard]

# What a road of a rank is made of, and how hard that is: 0 earth, 1 gravel, 2 thin asphalt
# of the villages, 3 that of the main roads. Between them one frays out into the other.
static func surface(rank:int)->int:
	return SAND if rank<0 else [DIRT,GRAVEL,PAVING,PAVING][rank]

static func hard_of(kind:int)->float:
	return [0.,0.,1.,3.][clampi(kind,0,3)]

static func made_of(hard:float)->int:
	return PAVING if hard>=1.5 else (GRAVEL if hard>=.5 else DIRT)

# What a road between places meets at both ends: [[how hard it is there, how many metres it
# takes to become its own, metres its pavements still run on]].
static var tips:={}
static func tips_of(e:Dictionary)->Array:
	lock.lock()
	var hit=tips.get(e.id)
	lock.unlock()
	if hit!=null:return hit
	hit=[]
	var own=float(e.rank)
	for end in 2:
		var c=Vector2i(e.id.x,e.id.y)+(Vector2i(e.id.z&1,e.id.z>>1) if end==1 else Vector2i.ZERO)
		var n=node(c.x,c.y)
		var there=own
		var walk=0.
		if n.size==4:
			there=3.
			walk=70.
		elif n.size>0:
			var at:Vector2=e.pts[0 if end==0 else -1]
			var arms=arms_of(n)
			var hards=raised(n)
			for k in arms.size():
				if arms[k].pts.size()>1 and meets(arms[k],n,at,k):
					there=maxf(there,hards[k])
					if n.size>1 and arms[k].kind==PAVING:walk=24.
		else:
			for k in 3:
				var d=Ranks.STEPS[k]
				for o in [c,c-d]:
					var id=Vector3i(o.x,o.y,k+1)
					if id==e.id:continue
					var had=straight(o.x,o.y)
					if (had[0]+had[1]).any(func(w):return w.id==id):there=maxf(there,Ranks.of(id))
		var h=hash2(e.id.x*5+end,e.id.y,1200+e.id.z)
		# The mouth of a track in a main road was laid with it; the rest ends where the money did.
		var long=(16.+16.*h if n.size==0 else 40.+90.*h)*(there-own) if there>own else 0.
		hit.append([there,long,walk])
	lock.lock()
	if tips.size()>4000:tips.clear()
	tips[e.id]=hit
	lock.unlock()
	return hit

# Whether a road that ends there goes on in this arm of the main streets.
static func meets(arm:Dictionary,n:Dictionary,at:Vector2,k:int)->bool:
	return arm.pts[-1].distance_to(at)<1. or k<2 and n.p.distance_to(at)<1.

# How hard the main streets of a settlement are: as hard as the best road that comes in by
# them, which does not end at the first house. The first two are one street.
static func raised(n:Dictionary)->Array:
	var out=[]
	var arms=arms_of(n)
	var through=trunks_of(n.cell.x,n.cell.y)+incoming(n.cell.x,n.cell.y)
	for k in arms.size():
		var most=hard_of(arms[k].kind)
		for e in through:
			if arms[k].pts.size()>1 and (meets(arms[k],n,e.pts[0],k) or meets(arms[k],n,e.pts[-1],k)):most=maxf(most,e.rank)
		out.append(most)
	if out.size()>1 and arms[0].pts.size()>1 and arms[1].pts.size()>1:
		out[0]=maxf(out[0],out[1])
		out[1]=out[0]
	return out

# [how hard, how much of a pavement] at a metre of a road that is so long.
static func hardness(e:Dictionary,arc:float,length:float)->Vector2:
	var out=Vector2(e.rank,0.)
	var ends=tips_of(e)
	for k in 2:
		var x=arc if k==0 else length-arc
		var tip=ends[k]
		if tip[1]>0.:out.x=maxf(out.x,lerpf(tip[0],e.rank,clampf((x-7.)/tip[1],0.,1.)))
		if tip[2]>0.:out.y=maxf(out.y,1.-smoothstep(tip[2],tip[2]+10.,x))
	return out

static func make_edges(i:int,j:int)->Array:
	var out=trunks_of(i,j).duplicate()
	var a=node(i,j)
	if a.is_empty():return out
	# Local streets share one frame with building lots. Leave intercity edges untouched.
	if a.size==0:return out
	if a.size==4:
		for s in Cityplan.streets(a):lay(out,a,s)
		return out
	var laid=arms_of(a)
	var ends=[]
	var hards=raised(a)
	for k in laid.size():
		var arm=laid[k]
		ends.append(arm)
		# The two halves of the main street are one street.
		if k==1 and laid[0].pts.size()>1 and arm.pts.size()>1:
			var pts=laid[0].pts.duplicate()
			var hs=laid[0].hs.duplicate()
			pts.reverse()
			hs.reverse()
			pts.append_array(arm.pts.slice(1))
			hs.append_array(arm.hs.slice(1))
			out[-1].pts=pts
			out[-1].hs=hs
			continue
		if arm.pts.size()>1:
			add_street(out,a,arm.pts.duplicate(),arm.hs.duplicate(),arm)
			out[-1].hard=hards[k]
			out[-1].kind=made_of(hards[k])
			# A hamlet has no pavements.
			if a.size==1:out[-1].walk=0.
	for w in Townplan.plan(a).streets:line_of(out,a,w,trunks_of(i,j)+incoming(i,j))
	var kind=PAVING if a.size==3 else (GRAVEL if Townplan.h(a,2)<.5 else DIRT)
	var passing=incoming(i,j)
	trim(out,a,passing+trunks_of(i,j))
	dead_ends(out,a,kind,passing)
	alleys(out,a,passing)
	return out

static func add_street(out:Array,town:Dictionary,pts:PackedVector2Array,hs:PackedFloat32Array,w:Dictionary):
	out.append({"id":Vector3i(town.cell.x,town.cell.y,10+out.size()),"pts":pts,"hs":hs,"kind":w.kind,"narrow":w.narrow,"bent":w.bent,"hard":hard_of(w.kind),"walk":1. if w.kind==PAVING else 0.})

# A street of the plan on the ground: as far from its beginning as water, steep ground and
# the roads that come in from outside leave it.
static func line_of(out:Array,town:Dictionary,w:Dictionary,passing:Array):
	var pts=PackedVector2Array()
	var hs=PackedFloat32Array()
	var run=0.
	for k in w.pts.size():
		var p=town.p+w.pts[k].rotated(town.angle)
		if wet(p)<8.:break
		var h=base_height(p)
		if k>0:
			run+=p.distance_to(pts[-1])
			if absf(h-hs[-1])>.2*p.distance_to(pts[-1]):break
			if run>16. and w.bent and not roomy(passing,p):break
		pts.append(p)
		hs.append(h)
	if run<30. or pts.size()<3:return
	# What does not come out where it was meant to is a dead end.
	add_street(out,town,pts,hs,w)

# The streets a road from outside can join, from the centre outwards, as far as there is
# firm ground: [{"pts","hs","kind","narrow","bent"}].
static var arm_cache:={}
static func arms_of(town:Dictionary)->Array:
	lock.lock()
	var hit=arm_cache.get(town.cell)
	lock.unlock()
	if hit!=null:return hit
	var out=[]
	for w in Townplan.plan(town).arms:
		var arm={"pts":PackedVector2Array(),"hs":PackedFloat32Array(),"kind":w.kind,"narrow":w.narrow,"bent":w.bent}
		for q in w.pts:
			var p=town.p+q.rotated(town.angle)
			if wet(p)<9.:break
			var h=base_height(p)
			if not arm.pts.is_empty() and absf(h-arm.hs[-1])>.2*p.distance_to(arm.pts[-1]):break
			arm.pts.append(p)
			arm.hs.append(h)
		out.append(arm)
	lock.lock()
	if arm_cache.size()>400:arm_cache.clear()
	arm_cache[town.cell]=out
	lock.unlock()
	return out

# A street whose loose end would brush a road between towns is cut back, lot by lot, to
# where it has room, to its last junction or to where it runs into that road. Ends that
# meet the road squarely stay.
static func trim(out:Array,town:Dictionary,passing:Array):
	var streets=out.filter(func(e):return e.id.z>=10)
	for e in streets:
		if e.get("bent",false):continue
		for flip in [false,true]:
			var pts:PackedVector2Array=e.pts
			var hs:PackedFloat32Array=e.hs
			if flip:
				pts.reverse()
				hs.reverse()
			var tip=pts[-1]
			var back=tip.direction_to(pts[0])
			var length=tip.distance_to(pts[0])
			if joins(streets,e,tip) or not brushes(passing,tip,back):continue
			var cut=0.
			for k in range(1,floori((length-26.)/13.)+1):
				var q=tip+back*13.*k
				if joins(streets,e,q) or joins(passing,e,q) or (roomy(passing,q) and not joins(streets,e,q+back*13.)):
					cut=13.*k
					break
			if cut==0.:continue
			while pts.size()>2 and tip.distance_to(pts[-2])<=cut+.01:
				pts.remove_at(pts.size()-1)
				hs.remove_at(hs.size()-1)
			var last=pts[-1]
			var q=tip+back*cut
			if last.distance_to(q)>.02:
				hs[-1]=lerpf(hs[-1],hs[-2],last.distance_to(q)/last.distance_to(pts[-2]))
				pts[-1]=q
			if flip:
				pts.reverse()
				hs.reverse()
			e.pts=pts
			e.hs=hs

static func joins(streets:Array,own:Dictionary,p:Vector2)->bool:
	for e in streets:
		if e!=own and polyline_distance(e.pts,p)<2.:return true
	return false

static func roomy(roads:Array,p:Vector2)->bool:
	for e in roads:
		if polyline_distance(e.pts,p)<19.:return false
	return true

# True for an end beside a road without reaching it. On its centre line it is a junction.
static func brushes(roads:Array,p:Vector2,along:Vector2)->bool:
	var beside=false
	for e in roads:
		for k in e.pts.size()-1:
			var d=p.distance_to(Geometry2D.get_closest_point_to_segment(p,e.pts[k],e.pts[k+1]))
			if d<2.:return false
			if d<13. and (d>5.5 or absf(along.dot(e.pts[k].direction_to(e.pts[k+1])))>.64):beside=true
	return beside

const ALLEY:=1.75

# Alleys: narrow lanes through a block from one grid street to the parallel one, in the
# built-up part of larger towns. They take one column of lots; the lots on either side
# still face their streets, and the lane runs between garden walls.
static func alleys(out:Array,town:Dictionary,passing:Array):
	if town.size<2:return
	var wanted=[0,0,2,5][town.size]
	var kind=GRAVEL if town.style in ["coast","timber"] else DIRT
	var made=0
	var streets=out.filter(func(e):return e.id.z>=10 and e.get("narrow",1.)==1. and not e.get("bent",false))
	for e in streets:
		if made>=wanted:return
		var pts:PackedVector2Array=e.pts
		var a=(pts[0]-town.p).rotated(-town.angle)/13.
		var b=(pts[-1]-town.p).rotated(-town.angle)/13.
		var along=0 if absf(b.x-a.x)>absf(b.y-a.y) else 1
		if absf(a[1-along]-b[1-along])>.02:continue
		var line=a[1-along]
		if absf(line-roundf(line))>.02:continue
		for n in range(ceili(minf(a[along],b[along]))+1,floori(maxf(a[along],b[along]))):
			if made>=wanted:return
			if hash2(town.cell.x*61+n,town.cell.y*61+int(line),e.id.z+410)>.3:continue
			for side in [-1.,1.]:
				var start=Vector2.ZERO
				start[along]=n
				start[1-along]=line
				var step=Vector2.ZERO
				step[1-along]=side
				var end=start+step*3.
				var tip=town.p+(end*13.).rotated(town.angle)
				if (end*13.).length()>town.radius*.75:continue
				# The far end must land on another street.
				var target=null
				for other in streets:
					if other!=e and polyline_distance(other.pts,tip)<.5:target=other
				if target==null:continue
				var clear=true
				for k in range(1,6):
					var q=town.p+((start+step*k*.5)*13.).rotated(town.angle)
					for other in out+passing:
						if other!=e and other!=target and polyline_distance(other.pts,q)<19.:
							clear=false
							break
					if not clear:break
				if not clear:continue
				var before=out.size()
				street(out,town,(start*13.).rotated(town.angle),(end*13.).rotated(town.angle),kind,ALLEY)
				if out.size()>before:
					made+=1
					break

# Short dead-end streets from a grid street into the open side of a block, the way
# later plots were reached. They run on lot grid lines, so the lots beside them face
# the new street and the lot it replaces is left out. Each keeps 19 m from every
# other street, leaving a row of lots on each side.
static func dead_ends(out:Array,town:Dictionary,kind:int,passing:Array):
	var wanted=[0,3,8,14][town.size]
	var made=0
	var streets=out.filter(func(e):return e.id.z>=10 and not e.get("bent",false))
	for e in streets:
		if made>=wanted:return
		var pts:PackedVector2Array=e.pts
		var a=(pts[0]-town.p).rotated(-town.angle)/13.
		var b=(pts[-1]-town.p).rotated(-town.angle)/13.
		var along=0 if absf(b.x-a.x)>absf(b.y-a.y) else 1
		# Grid streets only: the ring segments of radial towns are left alone.
		if absf(a[1-along]-b[1-along])>.02:continue
		var line=a[1-along]
		if absf(line-roundf(line))>.02:continue
		# At the edge of town a grid street runs on as a dead end into the fields.
		for tip in [[a,b],[b,a]]:
			if made>=wanted:return
			var end0:Vector2=tip[0]
			if hash2(town.cell.x*59+int(end0.x),town.cell.y*59+int(end0.y),403)>.55:continue
			var ahead=Vector2.ZERO
			ahead[along]=signf(tip[0][along]-tip[1][along])
			if spur(out,town,e,end0,ahead,2+int(hash2(int(end0.x),int(end0.y),404)*3.),1,kind,passing):made+=1
		for n in range(ceili(minf(a[along],b[along]))+1,floori(maxf(a[along],b[along]))):
			if made>=wanted:return
			if hash2(town.cell.x*53+n,town.cell.y*53+int(line),e.id.z+400)>.3:continue
			var out_side=signf(line) if absf(line)>.01 else (1. if hash2(n,int(line),401)<.5 else -1.)
			var start=Vector2.ZERO
			start[along]=n
			start[1-along]=line
			var step=Vector2.ZERO
			step[1-along]=out_side
			if spur(out,town,e,start,step,2+int(hash2(n,int(line),402)*3.),1,kind,passing):made+=1

# Lays the longest spur that fits, from `length` lots down to two. Samples every half
# lot from `first` on must keep 19 m from every street but the one it leaves, and from
# the roads that come in from neighbouring towns (`passing`).
static func spur(out:Array,town:Dictionary,from:Dictionary,start:Vector2,step:Vector2,length:int,first:int,kind:int,passing:Array)->bool:
	while length>=2:
		var end=start+step*length
		var clear=(end*13.).length()<=town.radius-14.
		for k in range(first,length*2+1):
			if not clear:break
			var q=town.p+((start+step*k*.5)*13.).rotated(town.angle)
			for other in out+passing:
				if other!=from and polyline_distance(other.pts,q)<19.:
					clear=false
					break
		if clear:
			var before=out.size()
			street(out,town,(start*13.).rotated(town.angle),(end*13.).rotated(town.angle),kind)
			if out.size()==before:return false
			out[-1].spur=true
			return true
		length-=1
	return false

static func polyline_distance(pts:PackedVector2Array,p:Vector2)->float:
	var best=INF
	for k in pts.size()-1:
		var ab=pts[k+1]-pts[k]
		var t=clampf((p-pts[k]).dot(ab)/maxf(ab.length_squared(),.0001),0.,1.)
		best=minf(best,p.distance_to(pts[k]+ab*t))
	return best

# narrow > 1 makes an alley: distances across it are stretched by that factor, so the
# ground paint, the car's grip, lot setbacks and clearances all see a narrower lane.
static func street(out:Array,town:Dictionary,start:Vector2,end:Vector2,kind:int,narrow:=1.):
	var n=ceili(start.distance_to(end)/15.)
	var points=PackedVector2Array()
	var heights=PackedFloat32Array()
	for k in n+1:
		var p=town.p+start.lerp(end,float(k)/n)
		if wet(p)<6.:return
		var h=base_height(p)
		if k>0 and absf(h-heights[k-1])>.22*p.distance_to(points[k-1]):return
		points.append(p)
		heights.append(h)
	out.append({"id":Vector3i(town.cell.x,town.cell.y,10+out.size()),"pts":points,"hs":heights,"kind":kind,"narrow":narrow})

# A long city street, in as many parts as water and steep ground leave of it.
static func lay(out:Array,town:Dictionary,s:Array):
	var n=ceili(s[0].distance_to(s[1])/18.)
	var run=0.
	var last=Vector2.INF
	var points=PackedVector2Array()
	var heights=PackedFloat32Array()
	var arc=0.
	for k in n+2:
		var p=Cityplan.world(town,s[0].lerp(s[1],minf(1.,float(k)/n)))
		if k>0 and k<=n:run+=p.distance_to(last)
		last=p
		var h=base_height(p) if k<=n else 0.
		var ok=k<=n and wet(p)>=8. and (points.is_empty() or absf(h-heights[-1])<.2*p.distance_to(points[-1]))
		if not ok:
			# Nobody paved twenty metres between two banks.
			if points.size()>1 and (points.size()>2 or n<3):out.append({"id":Vector3i(town.cell.x,town.cell.y,10+out.size()),"pts":points,"hs":heights,"kind":s[2],"narrow":s[3],"arc":arc})
			points=PackedVector2Array()
			heights=PackedFloat32Array()
			arc=run
			if k>n or wet(p)<8.:continue
		points.append(p)
		heights.append(h)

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
	for e in ways().pieces(r)+tracks().pieces(r):
		lock.lock()
		var fresh=not edges_done.has(e.part)
		edges_done[e.part]=true
		lock.unlock()
		if fresh:add_edge(e)
	flyovers().enter(r)
	lock.lock()
	built[r]=true
	lock.unlock()

# The heights of a road between places, on ramps to every motorway and railway it crosses:
# {"hs","arcs","at"}, at: what it meets and its two ends, [metre, how far it rises there, over
# what length, number of the other road, metre on that].
static var runs:={}
static func run_of(e:Dictionary)->Dictionary:
	lock.lock()
	var hit=runs.get(e.id)
	lock.unlock()
	if hit!=null:return hit
	hit=ramped(e)
	lock.lock()
	if runs.size()>3000:runs.clear()
	runs[e.id]=hit
	lock.unlock()
	return hit

static func ramped(e:Dictionary)->Dictionary:
	var pts:PackedVector2Array=e.pts
	var box=Rect2(pts[0],Vector2.ZERO)
	var arcs=PackedFloat32Array([0.])
	for k in range(1,pts.size()):
		box=box.expand(pts[k])
		arcs.append(arcs[-1]+pts[k].distance_to(pts[k-1]))
	# [metre, how far the road has to rise there, over what length]
	var hs:PackedFloat32Array=e.hs.duplicate()
	var at=[]
	for k in [0,pts.size()-1]:
		var rise=lifted(pts[k],hs[k])
		at.append([arcs[k],rise,clampf(absf(rise)*15.,50.,260.) if rise!=0. else 0.])
	for w in ways().near(box)+tracks().near(box):
		var bridged=not w.get("aloft",[]).is_empty()
		for k in pts.size()-1:
			if not w.box.has_point(pts[k]):continue
			var j=0
			while j<w.pts.size()-1:
				# Its points lie 16 m apart.
				var d=w.pts[j].distance_to(pts[k])
				if d>42.:
					j+=maxi(1,int((d-38.)/17.))
					continue
				var c=Geometry2D.segment_intersects_segment(pts[k],pts[k+1],w.pts[j],w.pts[j+1])
				if c!=null:
					var t=(arcs[k+1]-arcs[k])
					var f=pts[k].distance_to(c)/maxf(t,.01)
					var rise=lerpf(w.hs[j],w.hs[j+1],w.pts[j].distance_to(c)/w.pts[j].distance_to(w.pts[j+1]))-lerpf(hs[k],hs[k+1],f)
					# Under a viaduct it goes through, as low as it has to.
					if bridged and flyovers().aloft(w,w.arcs[j]+w.pts[j].distance_to(c)):rise=minf(0.,rise-6.2)
					at.append([arcs[k]+f*t,rise,clampf(absf(rise)*15.,50.,260.) if rise!=0. else 0.,w.id,w.arcs[j]+w.pts[j].distance_to(c)])
				j+=1
	if at.size()==2 and at[0][1]==0. and at[1][1]==0.:return {"hs":hs,"arcs":arcs,"at":at}
	at.sort_custom(func(a,b):return a[0]<b[0])
	var i=0
	for k in pts.size():
		while i<at.size()-2 and at[i+1][0]<arcs[k]:i+=1
		var a=at[i]
		var b=at[i+1]
		var x=arcs[k]-a[0]
		var span=b[0]-a[0]
		if span>a[2]+b[2]:
			if a[2]>0.:hs[k]+=a[1]*(1.-smoothstep(0.,a[2],x))
			if b[2]>0.:hs[k]+=b[1]*(1.-smoothstep(0.,b[2],span-x))
		else:hs[k]+=lerpf(a[1],b[1],smoothstep(0.,1.,x/maxf(span,.01)))
	return {"hs":hs,"arcs":arcs,"at":at}

# Where roads meet right beside a motorway or a railway all of them have to come to its
# height together: how far the place moves that lay at height h.
static func lifted(p:Vector2,h:float)->float:
	var least=45.
	var rise=0.
	for w in ways().near(Rect2(p,Vector2.ZERO).grow(45.))+tracks().near(Rect2(p,Vector2.ZERO).grow(45.)):
		var j=0
		while j<w.pts.size()-1:
			var d=w.pts[j].distance_to(p)
			if d>64.:
				j+=maxi(1,int((d-60.)/17.))
				continue
			var c=Geometry2D.get_closest_point_to_segment(p,w.pts[j],w.pts[j+1])
			d=c.distance_to(p)
			if d<least and not flyovers().aloft(w,w.arcs[j]):
				least=d
				rise=lerpf(w.hs[j],w.hs[j+1],w.pts[j].distance_to(c)/maxf(w.pts[j].distance_to(w.pts[j+1]),.01))-h
			j+=1
	if rise==0.:return 0.
	# Streets of a place keep their own height.
	var n=nearest_node(p)
	if not n.is_empty() and n.p.distance_to(p)<n.radius+20.:return 0.
	return rise*(1.-smoothstep(14.,45.,least))

static func add_edge(e):
	var pts:PackedVector2Array=e.pts
	var hs:PackedFloat32Array=run_of(e).hs if plain(e.id.z) else e.hs
	var arc=e.get("arc",0.)
	# Where it runs on piers it is no road on the ground.
	var gone=flyovers().cuts(e) if plain(e.id.z) else flyovers().gaps(road_of(e.id),e.part.w) if fast(e.id.z) else []
	var open=e.has("rank") and plain(e.id.z)
	var whole=run_of(e).arcs[-1] if open else 0.
	# How far gone it is: some were mended to the last, some given up long before.
	var age=hash2(e.id.x*13+e.id.z,e.id.y*7,1210) if open else .5
	for k in pts.size()-1:
		var a=pts[k]
		var b=pts[k+1]
		var kind=e.kind
		var from_=Vector2(e.get("hard",hard_of(kind)),e.get("walk",-1. if rail(e.id.z) else 0.))
		var to_=from_
		if open:
			from_=hardness(e,arc,whole)
			to_=hardness(e,arc+a.distance_to(b),whole)
			kind=made_of((from_.x+to_.x)*.5)
		var seg=PackedFloat32Array([a.x,a.y,b.x,b.y,hs[k],hs[k+1],kind,arc,float(e.id.z>=10 and e.id.z<RAMP),e.id.x,e.id.y,e.id.z,e.get("narrow",1.),from_.x,to_.x,from_.y,to_.y,age])
		# Out of the avenue it widens little by little.
		if e.has("taper"):seg[12]=lerpf(Cityplan.WIDE,e.narrow,smoothstep(0.,220.,minf(arc,e.taper-arc)))
		var length=a.distance_to(b)
		arc+=length
		if not gone.is_empty():
			var from=arc-length
			var to=arc
			for g in gone:
				if g[0]<=from and g[1]>=to:to=from
				elif g[0]>from and g[0]<to:to=g[0]
				elif g[1]>from and g[1]<to:from=g[1]
			if to-from<.05:continue
			if from>arc-length or to<arc:
				var t0=(from-arc+length)/length
				var t1=(to-arc+length)/length
				var ends=[a.lerp(b,t0),a.lerp(b,t1)]
				var h0=seg[4]
				var h1=seg[5]
				a=ends[0]
				b=ends[1]
				for i in 4:seg[i]=[a.x,a.y,b.x,b.y][i]
				seg[4]=lerpf(h0,h1,t0)
				seg[5]=lerpf(h0,h1,t1)
				seg[7]=from
				for n in [13,15]:
					var q0=seg[n]
					var q1=seg[n+1]
					seg[n]=lerpf(q0,q1,t0)
					seg[n+1]=lerpf(q0,q1,t1)
		# As far as it shapes the ground; a boulevard does so farther out.
		var margin=Vector2.ONE*33./minf(1.,seg[12])
		var lo=(Vector2(minf(a.x,b.x),minf(a.y,b.y))-margin)/BUCKET
		var hi=(Vector2(maxf(a.x,b.x),maxf(a.y,b.y))+margin)/BUCKET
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
	if not ready:
		# Finish shared edges before the next worker marks its region ready.
		region_lock.lock()
		lock.lock()
		ready=built.has(r)
		lock.unlock()
		if not ready:build_region(r)
		region_lock.unlock()
	lock.lock()
	var list=buckets.get(Vector2i(floori(p.x/BUCKET),floori(p.y/BUCKET)),[])
	lock.unlock()
	return list

# Nearest road: [signed distance, kind, bed height, arc length, direction x, direction y, what
# the distance was multiplied with, 1 if it is a motorway and 2 if a railway, distance to the
# nearest motorway, to the nearest road that is no ramp of a junction: those lie on ribbons of
# their own, and the ground without them is shaped by the others, how hard it is (hard_of), how
# much of a pavement it has (-1 for rails), how far gone it is].
# Distance is 999 when no road is within reach.
static func road_at(p:Vector2)->PackedFloat32Array:
	# Within one frame the same few places are asked for again and again: where he stands,
	# where the car is, where a lamp hangs. Only the main thread remembers; nobody writes into
	# what is handed out.
	if OS.get_thread_caller_id()!=MAIN:return seek_road(p)
	var had=asked.get(p)
	if had!=null:return had
	if asked.size()>=ASKED:asked.clear()
	had=seek_road(p)
	asked[p]=had
	return had

static var MAIN:=OS.get_main_thread_id()
const ASKED:=400
static var asked:={}
static var stood:={}

static func seek_road(p:Vector2)->PackedFloat32Array:
	# This is the busiest query in the game: the winner is only written out at the end.
	var best_d=999.
	var main_d=999.
	var main_h=0.
	var hit=null
	var hit_t=0.
	var lane=null
	var lane_t=0.
	var lane_d=999.
	var fast_d=999.
	var fast_=null
	var fast_t=0.
	var rail_d=999.
	var ramp_d=999.
	var ramp=null
	var ramp_t=0.
	var list=segments_near(p)
	var ways=PackedVector2Array()
	ways.resize(list.size())
	var n=0
	for s in list:
		var a=Vector2(s[0],s[1])
		var ab=Vector2(s[2],s[3])-a
		var t=clampf((p-a).dot(ab)/maxf(ab.length_squared(),.0001),0.,1.)
		var dist=p.distance_to(a+ab*t)*s[12]
		if s[11]>=RAMP and s[11]<FEED:
			ways[n]=Vector2(999.,t)
			n+=1
			if dist<ramp_d:
				ramp_d=dist
				ramp=s
				ramp_t=t
			continue
		ways[n]=Vector2(dist,t)
		n+=1
		if dist<main_d and s[8]==0.:
			main_d=dist
			main_h=lerpf(s[4],s[5],t)
		if s[11]<0. and dist<rail_d:rail_d=dist
		if s[12]<1. and s[8]==0. and dist<fast_d:
			fast_d=dist
			fast_=s
			fast_t=t
		if s[12]>1.:
			if dist<lane_d:
				lane_d=dist
				lane=s
				lane_t=t
		elif dist<best_d:
			best_d=dist
			hit=s
			hit_t=t
	# An alley starts on the centre line of its street, but its dirt stops at the kerb.
	var nearest=minf(best_d,lane_d)
	if lane_d<best_d and best_d>5.5:
		best_d=lane_d
		hit=lane
		hit_t=lane_t
	# The asphalt of a motorway goes through where a track crosses it.
	if fast_d<4.7 and hit!=fast_ and hit[8]==0.:
		best_d=fast_d
		hit=fast_
		hit_t=fast_t
	if hit==null and ramp==null:return PackedFloat32Array([999.,-1.,0.,0.,1.,0.,1.,0.,999.,999.,0.,0.,.5])
	var plain_d=best_d
	if ramp!=null and ramp_d<best_d and fast_d>=4.7:
		best_d=ramp_d
		hit=ramp
		hit_t=ramp_t
	var from=Vector2(hit[0],hit[1])
	var span=Vector2(hit[2],hit[3])-from
	var dir=span.normalized()
	var best=PackedFloat32Array([best_d if dir.cross(p-from)>=0. else -best_d,hit[6],lerpf(hit[4],hit[5],hit_t),hit[7]+span.length()*hit_t,dir.x,dir.y,hit[12],1. if hit==fast_ else (2. if hit[11]<0. else 0.),fast_d,plain_d,lerpf(hit[13],hit[14],hit_t),lerpf(hit[15],hit[16],hit_t),hit[17]])
	# Local streets follow the levelled town pad. The through road keeps
	# its continuous bed across every crossing, even at a change of surface.
	if nearest<28.:
		best[2]=meet(p,list,ways,nearest,main_d,main_h,fast_d,rail_d)
	return best

# Where roads come together the ground belongs to all of them: each counts the more the
# nearer it is to being the nearest. So there is no step where one takes over from another.
const MEET:=18.
static func meet(p:Vector2,list:Array,ways:PackedVector2Array,best_d:float,main_d:float,main_h:float,fast_d:=999.,rail_d:=999.)->float:
	# What of every road comes nearest: id -> [distance, is a street, [distance, height] of its parts].
	var each={}
	var reach=minf(33.,maxf(best_d,main_d if main_d<32. else 0.)+MEET)
	# A motorway keeps its bed: other roads climb or sink to it over fifty metres.
	if fast_d<30. or rail_d<26.:reach=33.
	# On the flat they all agree anyway.
	var low=INF
	var high=-INF
	for n in ways.size():
		if ways[n].x<reach:
			var h=lerpf(list[n][4],list[n][5],ways[n].y)
			low=minf(low,h)
			high=maxf(high,h)
	if high-low<.02 and main_d>=32.:return (low+high)*.5
	for n in ways.size():
		var dist=ways[n].x
		if dist>=reach:continue
		var s=list[n]
		var t=ways[n].y
		var id=Vector3i(int(s[9]),int(s[10]),int(s[11]))
		var had=each.get(id)
		if had==null:each[id]=[dist,s[8]>0.,[Vector2(dist,lerpf(s[4],s[5],t))]]
		else:
			had[0]=minf(had[0],dist)
			had[2].append(Vector2(dist,lerpf(s[4],s[5],t)))
	# Inside a bend two parts of one road are equally near.
	for id in each:
		var e=each[id]
		var h=e[2][0].y
		if e[2].size()>1:
			# No wider than what was gathered, or a part would drop out while it still counts.
			var wide=minf(.5+e[0]*.8,reach-e[0]+.001)
			var all=0.
			h=0.
			for part in e[2]:
				var w=maxf(0.,1.-(part.x-e[0])/wide)
				all+=w*w
				h+=w*w*part.y
			h/=all
		e[2]=h
	if fast_d<30.:
		var bed=0.
		for id in each:if fast(id.z) and each[id][0]<=fast_d+.001:bed=each[id][2]
		for id in each:if id.z<4:each[id][2]=lerpf(bed,each[id][2],smoothstep(5.,30.,fast_d))
	# And so do rails, but for a motorway.
	if rail_d<26.:
		var bed=0.
		for id in each:if id.z<0 and each[id][0]<=rail_d+.001:bed=each[id][2]
		for id in each:if plain(id.z):each[id][2]=lerpf(bed,each[id][2],smoothstep(3.,26.,rail_d))
	var mains=0.
	var sum=0.
	if main_d<32.:
		for id in each:
			var e=each[id]
			if e[1] or e[0]>=main_d+MEET:continue
			var w=1.-(e[0]-main_d)/MEET
			w*=w*(1.0001-smoothstep(25.,33.,e[0]))
			mains+=w
			sum+=w*e[2]
	if mains>0.:main_h=sum/mains
	var total=0.
	sum=0.
	var pad=0.
	var known=false
	for id in each:
		var e=each[id]
		if e[0]>=best_d+MEET:continue
		var h=e[2]
		if e[1] and main_d<32.:
			if not known:
				known=true
				pad=base_height(p)
			h=lerpf(main_h,pad,smoothstep(4.5,17.,main_d)) if main_d<17. else lerpf(pad,h,smoothstep(17.,32.,main_d))
		var w=1.-(e[0]-best_d)/MEET
		w*=w*(1.0001-smoothstep(25.,33.,e[0]))
		total+=w
		sum+=w*h
	return sum/total

# --- Everything at a point ------------------------------------------------------------

# One call for the ground mesh: [height, shore distance, chill, forest, swamp, farm,
# dry, road distance (signed), road kind, mountain, pool].
static func sample(p:Vector2)->PackedFloat32Array:
	var f=natural(p)
	var h=settlement_pad(p,f[0],f[1])
	var road=road_at(p)
	var dist=road[9]
	# Under a bridge the ground stays at the water; the embankment rises behind its end.
	if dist<28.:
		var bed=road[2]
		if f[1]<18. and dist<8. and road[6]<=1. and by_bridge(on_axis(p,road),Vector2(road[4],road[5]),road[6]):bed-=.3 if road[7]==1. or road[8]>32. else .8
		h=lerpf(h,bed,shoulder(h-bed,dist)*bank(f[1]))
	h=heaped(p,h,road)
	h=Landmark.height(p,h,dist,true)
	var d=Landmark.shore(p,f[1],true)
	var m=f[4]
	var swamp=marsh(p,f)
	var pool=(.12-n_pool.get_noise_2dv(p))*30.+(1.-swamp)*60.
	# Roads through a marsh lie on a dam.
	if pool<4. and dist<9.:pool=maxf(pool,dam(dist))
	var forest=smoothstep(-.12,.14,m)*(1.-.75*swamp)
	var dry=smoothstep(-.29,-.43,m)
	var farm=smoothstep(-.08,-.24,m)*(1.-f[2])*smoothstep(50.,120.,f[5])*smoothstep(14.,40.,d)*(1.-dry)
	var chill=chill_at(p,h,f[5])
	var town=urban(p)
	if town>0.:
		forest*=1.-town*.85
		farm*=1.-town
		dry=lerpf(dry,.35+.5*smoothstep(-.3,.3,n_pool.get_noise_2dv(p*.4)),town)
	elif farm>0.:
		# The fields begin behind the last houses of a village.
		for n in pads_near(Vector2i(floori(p.x/CELL),floori(p.y/CELL))):
			if n[5]==0.:farm*=smoothstep(n[3]-40.,n[3]-8.,p.distance_to(Vector2(n[0],n[1])))
	var built=Landmark.cover(p)
	if built>0.:
		forest*=1.-.9*built
		farm*=1.-built
	return PackedFloat32Array([h,d,chill,forest,swamp,farm,dry,road[0],road[1]+[0.,.45,.25][int(road[7])],f[2],pool,road[10],road[11],road[12],road[3]])

# Hills are hardly colder than the plain; real cold begins on the mountains.
static func chill_at(p:Vector2,h:float,d:float)->float:
	return 205.-n_temp.get_noise_2dv(p)*135.+maxf(h,0.)*1.5*lerpf(.45,1.,smoothstep(20.,110.,h))-45.*(1.-smoothstep(0.,250.,d))

# Callers that need several answers about one point pass its road_at() along.
static func y(p:Vector2,road:=PackedFloat32Array())->float:
	if not road.is_empty() or OS.get_thread_caller_id()!=MAIN:return height(p,road)
	var had=stood.get(p)
	if had!=null:return had
	if stood.size()>=ASKED:stood.clear()
	had=height(p,road)
	stood[p]=had
	return had

static func height(p:Vector2,road:PackedFloat32Array)->float:
	var f=natural(p)
	var h=settlement_pad(p,f[0],f[1])
	if road.is_empty():road=road_at(p)
	var dist=road[9]
	if dist<28.:h=lerpf(h,road[2],shoulder(h-road[2],dist)*(1. if dist<4.9 else bank(f[1])))
	return Landmark.height(p,heaped(p,h,road),dist)

# With the embankments of the junctions.
static func heaped(p:Vector2,h:float,road:PackedFloat32Array)->float:
	if banks.is_empty():return h
	lock.lock()
	var list=banks.get(Vector2i(floori(p.x/BUCKET),floori(p.y/BUCKET)))
	lock.unlock()
	return h if list==null else flyovers().land(p,h,road[8]*2.,list)

# How much of the land beside a road is shaped by it: a deep cutting has wider sides.
static func shoulder(off:float,dist:float)->float:
	return 1.-smoothstep(4.5,17.+clampf(absf(off)-3.,0.,9.)*1.1,dist)

# How much of a road's embankment there is, by the distance to the water.
static func bank(shore:float)->float:
	return smoothstep(1.4,BRIDGE_END,shore)

# The point of the centre line beside p.
static func on_axis(p:Vector2,road:PackedFloat32Array)->Vector2:
	return p-Vector2(-road[5],road[4])*(road[0]/road[6])

static func xyz(p:Vector2,lift:=0.)->Vector3:
	return Vector3(p.x,y(p)+lift,p.y)

static func slope(p:Vector2)->Vector2:
	return Vector2(y(p+Vector2(.3,0))-y(p-Vector2(.3,0)),y(p+Vector2(0,.3))-y(p-Vector2(0,.3)))/.6

# Height of the ground as the chunks draw it, in triangles over two metres (chunk.gd).
static func drawn(p:Vector2)->float:
	var o=(p*.5).floor()
	var f=p*.5-o
	o*=2.
	var a=y(o)
	var d=y(o+Vector2(2.,2.))
	if f.x>f.y:
		var b=y(o+Vector2(2.,0.))
		return a+(b-a)*f.x+(d-b)*f.y
	var c=y(o+Vector2(0.,2.))
	return a+(c-a)*f.y+(d-c)*f.x

# Signed distance to open water, metres; negative in the sea, lakes and swamp pools.
# Pools are shallow, so they slow the car but never hold it.
static func dist(p:Vector2)->float:
	return Landmark.shore(p,wet(p))

# The same before anybody built out into the sea: roads are laid by this.
static func wet(p:Vector2)->float:
	var d=shore_distance(p)
	var f=natural(p)
	var pool=(.12-n_pool.get_noise_2dv(p))*30.+(1.-marsh(p,f))*60.
	return minf(d,maxf(pool,-1.8))

# How far the pools of a marsh stay from who is this far from the middle of a road.
static func dam(road:float)->float:
	return lerpf(4.,-2.,smoothstep(5.,8.5,road))

# Water as the car and the walker meet it: a bridge deck is dry.
static func drive_dist(p:Vector2)->float:
	var d=dist(p)
	if d>=2.:return d
	if shore_distance(p)>=12.:return maxf(d,dam(absf(road_at(p)[0])))
	return maxf(d,2.) if on_bridge(p) else d

static func on_bridge(p:Vector2)->bool:
	var road=road_at(p)
	return absf(road[0])<BRIDGE_HALF and road[6]<=1. and wet_road(on_axis(p,road),Vector2(road[4],road[5]),road[6])

# Direction from water towards land.
static func shore_normal(p:Vector2)->Vector2:
	var g=Vector2(dist(p+Vector2(.5,0))-dist(p-Vector2(.5,0)),dist(p+Vector2(0,.5))-dist(p-Vector2(0,.5)))
	return g.normalized() if g.length()>.0001 else Vector2.UP

# --- Snow ---------------------------------------------------------------------------

# How cold a place is, whatever the season: higher, further inland and further north.
static func cold(p:Vector2,road:=PackedFloat32Array())->float:
	return chill_at(p,y(p,road),still_distance(p))

# The heights: bare rock, highland villages, the first and the last snow.
static func alpine(p:Vector2)->float:
	return smoothstep(264.,322.,cold(p))

# A value kept per band of cold (world/climate.gd FIRST, STEP). Same as snow.gdshaderinc.
static func banded(bands:PackedFloat32Array,chill:float)->float:
	if bands.is_empty():return 0.
	var x=clampf((chill-75.)/50.,0.,bands.size()-1.)
	var i=mini(int(x),bands.size()-2)
	return lerpf(bands[i],bands[i+1],x-i)

# Snow lying at a point, cm.
static func snow_depth(p:Vector2,bands:PackedFloat32Array,road:=PackedFloat32Array())->float:
	return banded(bands,cold(p,road))

# Share of the ground hidden by this much snow.
static func covered(depth:float)->float:
	return smoothstep(.25,.75,minf(depth*.25,1.))

# --- Fields -------------------------------------------------------------------------

# Which field a place belongs to: [what grew there (0 wheat, 1 clover, 2 ploughed, 3 fallow,
# 4 stubble), metres to its edge, the way its rows run x, y, its own die, whether a hedge
# stands along that edge]. The land was parted in districts, each with its own direction and
# its own size of plots. coast.gdshader plot() does the same sum.
const DISTRICT:=390.
static func toss(x:int,y:int,k:int)->float:
	var h=((x*374761393)&0xffffffff)^((y*668265263)&0xffffffff)^((k*2246822519)&0xffffffff)
	h=((h^(h>>13))*1274126177)&0xffffffff
	h=h^(h>>16)
	return float(h&65535)/65536.

static func plot(p:Vector2)->PackedFloat32Array:
	var base=Vector2i((p/DISTRICT-Vector2(.5,.5)).floor())
	var best=INF
	var second=INF
	var c=Vector2i.ZERO
	var mid=Vector2.ZERO
	var other=Vector2.ZERO
	for n in 4:
		var q=base+Vector2i(n&1,n>>1)
		var m=(Vector2(q)+Vector2(.3+.4*toss(q.x,q.y,1),.3+.4*toss(q.x,q.y,2)))*DISTRICT
		var d=p.distance_squared_to(m)
		if d<best:
			second=best
			other=mid
			best=d
			c=q
			mid=m
		elif d<second:
			second=d
			other=m
	var edge=(second-best)/(2.*mid.distance_to(other))
	var a=toss(c.x,c.y,3)*PI
	var way=Vector2(cos(a),sin(a))
	var q=Vector2((p-mid).dot(way),(p-mid).dot(Vector2(-way.y,way.x)))
	q+=Vector2(6.*sin(q.y*.017+a*7.),5.*sin(q.x*.013+a*5.))
	var wide=30.+30.*toss(c.x,c.y,4)
	var long=88.+86.*toss(c.x,c.y,5)
	var row=floori(q.y/wide)
	var side=q.y-row*wide
	q.x+=toss(row,c.x*31+c.y,6)*long
	var col=floori(q.x/long)
	var end=q.x-col*long
	var hedge=toss(c.x,c.y,7)>.6
	var near=minf(side,wide-side)
	if near<edge:
		edge=near
		hedge=toss(row+int(side>wide*.5),c.x*31+c.y,8)>.62
	near=minf(end,long-end)
	if near<edge:
		edge=near
		hedge=toss(col+int(end>long*.5),row*17+c.x*31+c.y,9)>.72
	var own=toss(col*57+row,c.x*31+c.y,10)
	return PackedFloat32Array([0. if own<.27 else (1. if own<.47 else (2. if own<.6 else (3. if own<.83 else 4.))),edge,way.x,way.y,fposmod(own*37.,1.),float(hedge)])

# --- Surfaces -----------------------------------------------------------------------

static func ground_weights(p:Vector2,road:=PackedFloat32Array())->PackedFloat32Array:
	var w=PackedFloat32Array([0.,0.,0.,0.,0.,0.])
	if road.is_empty():road=road_at(p)
	var lane=1.-smoothstep(3.4,4.6,absf(road[0]))
	if lane>0.:
		if road[7]==0. and road.size()>10 and road[10]<2.:
			# One surface turns into the next little by little.
			var part=clampf(road[10],0.,2.)
			w[DIRT+int(part)]+=lane*(1.-fposmod(part,1.))
			if fposmod(part,1.)>0.:w[DIRT+int(part)+1]+=lane*fposmod(part,1.)
		else:w[int(road[1])]+=lane
	var off=1.-lane
	if off<=0.:return w
	var d=shore_distance(p)
	# The sea has beaches; the banks of lakes and rivers are green almost to the water.
	var soft=fresh(p) if d<26. else 1.
	var beach=1.-smoothstep(lerpf(14.,1.2,soft),lerpf(26.,5.,soft),d)
	if Landmark.paved(p):
		w[PAVING]+=off
		return w
	w[SAND]+=off*beach
	var f=natural(p)
	var pool=(.12-n_pool.get_noise_2dv(p))*30.+(1.-marsh(p,f))*60.
	var mud=marsh(p,f)*(1.-smoothstep(2.,9.,pool))
	w[MUD]+=off*(1.-beach)*mud
	w[GRASS]+=off*(1.-beach)*(1.-mud)
	return w

static func ground(p:Vector2,road:=PackedFloat32Array())->Vector3:
	var w=ground_weights(p,road)
	var g=Vector3.ZERO
	for i in w.size():g+=GROUND[i]*w[i]
	return g

# How boggy the ground is under a foot, 0..1. Roads and pavements are firm.
static func bog(p:Vector2)->float:
	return ground_weights(p)[MUD]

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

# For Turkish words. Names of places take to_upper(): their i has no dot above.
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
			# From its last houses: one near a city is still closer to its own hamlet.
			var dd=p.distance_to(n.p)-n.radius
			if dd<best_d:
				best_d=dd
				best=n
	return best

static func biome(p:Vector2)->String:
	var s=sample(p)
	var high=smoothstep(264.,322.,s[2])>.6
	if s[1]<26.:return "kıyı"
	if high and s[9]>.3:return "dağ"
	if s[9]>.35:return "dağ"
	if high:return "yayla"
	if s[4]>.5:return "bataklık"
	if s[3]>.4:return "orman"
	if s[6]>.5:return "bozkır"
	return "ova"

const BIOME_NAMES={"kıyı":" Coast","dağ":" Mountains","yayla":" Highlands","bataklık":" Marshes","orman":" Forest","bozkır":" Moors","ova":" Plains"}

static func region(p:Vector2)->String:
	var built=Landmark.at(p)
	if not built.is_empty():return (built.town.name.to_upper()+" " if built.has("town") else "")+(built.name if built.has("name") else upper(Landmark.called(built)))
	var n=nearest_node(p)
	if n.is_empty():return ("The"+BIOME_NAMES[biome(p)]).to_upper()
	if p.distance_to(n.p)<n.radius:return n.name.to_upper()
	return (n.name+BIOME_NAMES[biome(p)]).to_upper()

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
