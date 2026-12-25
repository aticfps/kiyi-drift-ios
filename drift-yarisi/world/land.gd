extends RefCounted
# Zemin. Oyundaki world/land.gd ile aynı sorulara aynı biçimde yanıt verir, ama sınırsız bir
# dünya yerine tek bir pistten (race/track.gd). Arabanın kodu ikisini ayırt etmez.
const SAND:=0
const DIRT:=1
const GRAVEL:=2
const PAVING:=3
const GRASS:=4
const MUD:=5
# Tutuş, fazladan yuvarlanma direnci, çekiş; oyundaki sayılar.
const GROUND=[Vector3(1.,0.,1.),Vector3(1.06,-.15,1.04),Vector3(.94,.08,.97),Vector3(1.25,-.3,1.1),Vector3(.86,.38,.88),Vector3(.74,.62,.72)]
static var track=null
# Hava bundan kurulur (race/sky.gd).
static var SEED:=1
static var n_wiggle:=FastNoiseLite.new()
static var asked:={}
# Köprünün üstündekilerin yanıtları ayrı durur: aynı yerin altında da yol vardır.
static var asked_up:={}

static func use(what):
	track=what
	asked.clear()
	asked_up.clear()

static func road_at(p:Vector2)->PackedFloat32Array:
	var known=asked_up if track.deck else asked
	var had=known.get(p)
	if had!=null:return had
	if known.size()>=600:known.clear()
	had=track.seek(p)
	known[p]=had
	return had

static func y(p:Vector2,_road=null)->float:return track.height(p)
static func xyz(p:Vector2,lift:=0.)->Vector3:return Vector3(p.x,track.height(p)+lift,p.y)
static func shore_distance(p:Vector2)->float:return track.shore(p)

# Yolun payı: 1 asfaltta, bordürün dışında 0'a iner.
static func lane(road:PackedFloat32Array)->float:return 1.-smoothstep(3.95,4.5,absf(road[0]))

static func off_road()->int:return int(track.data.get("off",PAVING if track.data.get("yard",false) else GRASS))

static func ground_weights(p:Vector2,road:=PackedFloat32Array())->PackedFloat32Array:
	var w=PackedFloat32Array([0.,0.,0.,0.,0.,0.])
	if road.is_empty():road=road_at(p)
	var on=lane(road)
	w[int(road[1])]+=on
	w[off_road()]+=1.-on
	return w

static func ground(p:Vector2,road:=PackedFloat32Array())->Vector3:
	if road.is_empty():road=road_at(p)
	return GROUND[off_road()].lerp(GROUND[int(road[1])],lane(road))

static func ground_kind(p:Vector2)->int:
	var road=road_at(p)
	return int(road[1]) if lane(road)>=.5 else off_road()

# Bir soğukluktaki kar, world/climate.gd'nin on üç kuşağından.
static func banded(bands:PackedFloat32Array,chill:float)->float:
	if bands.is_empty():return 0.
	var x=clampf((chill-75.)/50.,0.,bands.size()-1.)
	var i=mini(int(x),bands.size()-2)
	return lerpf(bands[i],bands[i+1],x-i)

static func snow_depth(_p:Vector2,bands:PackedFloat32Array,_road=null)->float:
	return 0. if bands.is_empty() else bands[0]
static func covered(depth:float)->float:return smoothstep(.25,.75,minf(depth*.25,1.))
