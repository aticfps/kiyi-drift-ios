extends RefCounted
# What a foot comes down on, and how that sounds. Four recorded steps for each ground
# (README.md names them), never the same one twice in a row.
const Bridge=preload("res://world/bridge.gd")
const L=preload("res://world/land.gd")
const Rooms=preload("res://world/rooms.gd")
const Cityplan=preload("res://world/cityplan.gd")
const TAKES:=4
# How loud each is beside the others.
const LOUD:={"hard":.8,"wood":.95,"gravel":1.,"earth":.9,"sand":.85,"grass":.75,"leaf":.95,"mud":1.,"snow":1.1}
# From the middle of a street to the outer edge of its pavement.
const PAVED:=7.4

static var steps:={}
static func bank()->Dictionary:
	if steps.is_empty():
		for k in LOUD:
			for n in TAKES:steps["step_%s%d"%[k,n]]=load("res://art/step_%s%d.ogg"%[k,n])
	return steps

var take:=0
# The last ground, for the checks.
var on:="earth"

# room: life/indoors.gd when he is in a house, null outside.
static func ground(p:Vector2,game,room=null)->String:
	if room!=null and room.inside:return floor_at(p,room)
	if game.walker.on_deck():return "snow" if L.covered(game.climate.snow_over(L.cold(p)))>.45 else "hard"
	var road=L.road_at(p)
	var over=L.on_bridge(p)
	var c=game.climate
	var laid=game.life.builds.underfoot(p) if game.life.on else ""
	if laid!="" and (game.life.builds.cover_at(p)>.5 or L.covered(L.snow_depth(p,c.depth,road))<=.45):return laid
	if not over and L.dist(p)<0. and game.felt_chill>c.ice and not L.salty(p):return "hard"
	if L.covered(L.snow_depth(p,c.depth,road))>.45:return "snow"
	if over:return "wood" if Bridge.way_at(p) in [Bridge.TIMBER,Bridge.TRUSS] else "hard"
	var gap=absf(road[0])
	var paved=int(road[1])==L.PAVING
	# The asphalt of the villages is narrower, and its rim has crumbled.
	if paved and gap<(4.2 if road[10]>2.5 or road[11]>.5 else 3.):return "hard"
	if paved and gap<PAVED and in_town(p):return "hard"
	if yard(p):return "hard"
	var kind=L.ground_kind(p)
	var wet=game.weather.wetness>.5
	match kind:
		L.PAVING:return "hard"
		L.GRAVEL:return "gravel"
		L.SAND:return "sand"
		L.MUD:return "mud"
		L.DIRT:return "mud" if wet else "earth"
	# Under trees lie leaves and needles; a hard frost or a dry summer leaves bare earth.
	var s=L.sample(p)
	if s[3]>.45:return "leaf"
	if s[6]>.55 or c.parched>.6:return "earth" if not wet else "mud"
	return "grass"

static func in_town(p:Vector2)->bool:
	var n=L.nearest_node(p)
	return not n.is_empty() and n.size>=2 and p.distance_to(n.p)<n.radius

# The blocks of a city centre and of its works are paved from wall to wall.
static func yard(p:Vector2)->bool:
	var n=L.nearest_node(p)
	if n.is_empty() or n.size!=4 or p.distance_to(n.p)>n.radius:return false
	var q=(Cityplan.plan(n,p)/Cityplan.PITCH).floor()
	return Cityplan.quarter(n,int(q.x),int(q.y)).get("kind","") in ["cbd","old","core","trade","works"]

static func floor_at(p:Vector2,room)->String:
	if room.flight>=0:return "hard"
	var q=room.to_own(p)
	if room.storeys.has(room.floor_):
		for r in room.storeys[room.floor_].plan.rooms:
			if r.r.grow(.1).has_point(q):
				match int(Rooms.FLOORS.get(r.k,[2.])[0]):
					0:return "earth"
					1:return "wood"
				break
	return "hard"

func step(p:Vector2,game,going:float,sunk:float,room=null):
	on=ground(p,game,room)
	take=(take+1+randi()%(TAKES-1))%TAKES
	var gain=(.1+.13*smoothstep(1.,4.6,going))*LOUD[on]
	var rate=1.04 if room!=null and room.inside else 1.
	game.fx.play_sound("step_%s%d"%[on,take],gain,rate-.1*sunk)
	# In rain every sole also meets water.
	if on=="hard" and game.weather.wetness>.6 and not (room!=null and room.inside):game.fx.play_sound("splash",.035+.03*smoothstep(1.,4.6,going),1.7)
