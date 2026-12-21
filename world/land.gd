extends RefCounted

static func shore(x:float) -> float:
	return 5.5 * sin(x * 0.054) + 2.4 * sin(x * 0.112 + 0.7) + 9.0 * sin(x * 0.022)

static func dist(p:Vector2) -> float:
	return p.y - shore(p.x)

static func dune(x:float,z:float) -> float:
	if z>94.:
		var lane=absf(x-road(z))
		var rise=smoothstep(178.,384.,z)
		var hills=(.8+rise*3.)*(sin(x*.071+z*.046)+cos(z*.102-x*.025)+.22*sin(x*.197))
		var shoulder=smoothstep(7.,38.,lane)
		var gap=track_gap(Vector2(x,z))
		# The forest track runs on a smoothed bed: the rolling hills fade out beside it.
		var bed=1.-smoothstep(5.,24.,gap)
		var elevated=1.4+rise*23.+shoulder*(hills*(1.-bed)+rise*minf(14.,lane*.11))+.1*sin(z*.29)+mountain(x,z,gap)
		if z>118.:return elevated
		return lerpf(dune(x,94.),elevated,smoothstep(94.,118.,z))
	var d = z-shore(x)
	var h = 0.075 * clampf(d,-0.12,11.0)
	var k = smoothstep(4.0,27.0,d)
	var t = x*0.119 - z*0.195 + 1.3*sin(z*0.095+x*0.055)
	var crest = pow(0.5+0.5*sin(t+0.43*sin(t)),3.0)
	var hills = 0.4 + 0.35*sin(0.123*x+0.082*z) + 0.27*sin(z*0.23-0.06*x)
	var road = smoothstep(42.0,61.0,z) * (1.0-smoothstep(5.0,13.0,absf(x+0.31*(z-64))))
	var v = (crest*(1.35 + 0.72*sin(z*0.133)) + hills + 0.065*sin(x*0.52+z*0.28))*(1.0-road*0.94)
	return h+k*v

static func y(p:Vector2) -> float:
	return dune(p.x,p.y)

static func xyz(p:Vector2, lift:=0.0) -> Vector3:
	return Vector3(p.x,y(p)+lift,p.y)

static func slope(p:Vector2) -> Vector2:
	return Vector2(dune(p.x+0.3,p.y)-dune(p.x-0.3,p.y),dune(p.x,p.y+0.3)-dune(p.x,p.y-0.3))/0.6

static func road(z:float)->float:
	return -9.-28.*sin((z-94.)*.022)+.10*(z-94.)

# Fresh snow from a storm brings the line this far down the valley.
const FRESH_REACH:=75.

static func chill(p:Vector2,winter:float)->float:
	return p.y+9.*sin(p.x*.07)+winter*117.+alpine(p.x,y(p))

static func snow(p:Vector2,winter:float,fresh:=0.)->float:
	return smoothstep(264.,322.,chill(p,winter)+fresh*FRESH_REACH)

# Where a storm falls as snow: a band below the lying snow line, the ground it can whiten.
static func snowing(p:Vector2,winter:float)->float:
	return smoothstep(180.,240.,chill(p,winter))

# High ground in the western mountains holds snow further south. The ground and object
# shaders use the same term from the drawn height.
static func alpine(x:float,height:float)->float:
	return smoothstep(-150.,-215.,x)*maxf(0.,height-20.)*3.2

static func region(p:Vector2)->String:
	if p.x< -178. and p.y>176.:return "BOZTEPE DAĞLARI"
	if p.y>188. and p.x<road(p.y)-24. and p.y<400.:return "KARAÇAM ORMANI"
	if p.y>376.:return "KARAKAYA"
	if p.y>285.:return "AKÇAM GEÇİDİ"
	if p.y>205.:return "ÇAM VADİSİ"
	if p.y>119.:return "DEREKÖY"
	return "KIYI"

# Ground under a point, matching what world/coast.gdshader paints.
# Kinds: 0 sand, 1 packed dirt track, 2 gravel road, 3 paving, 4 grass verge.
const GROUND_NAMES=["KUM","TOPRAK","ÇAKIL","PARKE","ÇİM"]
# grip, extra rolling drag, drive traction. Sand is the reference the handling was tuned on.
const GROUND=[Vector3(1.,0.,1.),Vector3(1.06,-.15,1.04),Vector3(.94,.08,.97),Vector3(1.25,-.3,1.1),Vector3(.86,.38,.88)]

static func ground_weights(p:Vector2)->PackedFloat32Array:
	var w=PackedFloat32Array([0.,0.,0.,0.,0.])
	var inland=smoothstep(94.,124.,p.y)
	if inland<1.:
		var lane=minf(absf(p.x+.31*(p.y-64.)),absf(p.y-70.-.28*p.x))
		var path=(1.-smoothstep(3.2,6.8,lane))*smoothstep(43.,66.,p.y)
		w[1]=path*(1.-inland)
		w[0]=(1.-path)*(1.-inland)
	if inland>0.:
		var dist=absf(p.x-road(p.y))
		# Packed dirt on the forest track, the main road keeps its gravel at the junction.
		var dirt=(1.-smoothstep(2.6,3.8,track_gap(p)))*smoothstep(4.,6.,dist)
		var verge=smoothstep(4.2,5.7,dist)
		var paving=0.
		if absf(p.y-159.)<20. and dist<5.85:paving=1.-smoothstep(12.,19.,absf(p.y-159.))
		var lane=(1.-verge)*inland
		w[4]+=verge*inland*(1.-dirt)
		w[3]+=lane*paving*(1.-dirt)
		w[2]+=lane*(1.-paving)*(1.-dirt)
		w[1]+=dirt*inland
	return w

static func ground(p:Vector2)->Vector3:
	var w=ground_weights(p)
	var g=Vector3.ZERO
	for i in 5:g+=GROUND[i]*w[i]
	return g

static func ground_kind(p:Vector2)->int:
	var w=ground_weights(p)
	var best=0
	for i in 5:
		if w[i]>w[best]:best=i
	return best

# Western region: Karaçam forest along a dirt track that leaves the main road in
# Çam Vadisi, climbing into the Boztepe mountains to a logging camp.
const WEST:=-418.
const SOUTH_WEST:=176.
const TRAIL_END:=-366.

static func trail(x:float)->float:
	return 226.+22.*sin(x*.021)-.38*x

static func camp()->Vector2:
	return Vector2(-374.,trail(-374.))

# Signed distance across the track, ignoring where it starts and ends.
static func trail_offset(p:Vector2)->float:
	var k=.462*cos(p.x*.021)-.38
	return (p.y-trail(p.x))/sqrt(1.+k*k)

# Distance to the track or the camp clearing; grows quickly east of the main road
# and past the end of the track.
static func track_gap(p:Vector2)->float:
	var beyond=maxf(0.,p.x-road(p.y)-1.)+maxf(0.,TRAIL_END-p.x)
	var gap=absf(trail_offset(p))+beyond*2.
	return minf(gap,maxf(0.,p.distance_to(camp())-15.))

static func ridges(x:float,z:float)->float:
	var a=1.-absf(sin(x*.031+z*.017+1.3*sin(z*.011)))
	var b=1.-absf(sin(z*.043-x*.022+.8*sin(x*.019)))
	return a*a*.62+b*b*.38+.12*(.5+.5*sin(x*.09+z*.07))

# Peaks stay low within 10 m of the track so the overhead camera never meets them.
# Ridges along the south and west edges close the region.
static func mountain(x:float,z:float,gap:float)->float:
	var wild=smoothstep(-150.,-215.,x)
	if wild<=0.:return 0.
	var walls=1.-smoothstep(178.,212.,z)+smoothstep(-392.,-418.,x)+smoothstep(432.,462.,z)
	var open=smoothstep(10.,62.,gap)
	return wild*(9.*smoothstep(-160.,-330.,x)+open*(ridges(x,z)*38.+walls*30.))

# Where the car and the walker may go.
static func outside(p:Vector2,margin:=0.)->bool:
	if p.x>179.-margin or p.y>462.-margin or p.y< -462.+margin or p.x<WEST+margin:return true
	return p.x< -179.+margin and p.y<SOUTH_WEST+margin

# Nearest allowed position, and which axes were pushed back.
static func keep_in(p:Vector2)->Array:
	var q=p.clamp(Vector2(WEST,-462.),Vector2(179.,462.))
	var hit=Vector2(float(q.x!=p.x),float(q.y!=p.y))
	if q.x< -179. and q.y<SOUTH_WEST:
		if SOUTH_WEST-q.y< -179.-q.x:
			q.y=SOUTH_WEST
			hit.y=1.
		else:
			q.x=-179.
			hit.x=1.
	return [q,hit]

# Distance to the nearest drivable lane, main road or forest track, in main-road widths.
static func lane_gap(p:Vector2)->float:
	return minf(absf(p.x-road(p.y)),track_gap(p)+1.4)
