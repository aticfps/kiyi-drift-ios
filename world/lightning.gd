extends RefCounted
# Lightning: when it comes, how far off, in how many strokes, and when its thunder arrives.
# It belongs to the weather: a severe storm brings a flash now and then, heavy rain a rare
# one, a storm that is still coming only flickers far away, and a blizzard almost never.
# world/bolt.gd draws the few that come down close by, world/skysound.gd plays the thunder.
const SOUND:=343.
# Seconds between two flashes on average.
const SEVERE:=48.
const SHOWER:=170.
const COMING:=62.
const BLIZZARD:=460.
# At most this many strokes in one flash: they fuse to one flicker and do not strobe.
const STROKES:=3
var dice:=RandomNumberGenerator.new()
# Until the next, counted in shares of the average wait.
var wait:=.5
# The present flash: "kind" ("near": a bolt within sight, "ground", "cloud"), "far" in metres,
# "side" it comes from, "strokes": [when, how strong], "seed", "p": where a near one went.
var now:={}
var age:=0.
# How bright it is this moment, 0..1.2, and its colour: bluish close by, warm from afar.
var light:=0.
var tint:=Vector3(.62,.71,.87)
# Thunder on its way: [seconds left, flash]. What arrives in this step stands in heard.
var claps:=[]
var heard:=[]
# Near flashes to be drawn, taken by the game.
var fresh:=[]
var count:=0

func _init():
	dice.seed=7477

func clear():
	now={}
	age=0.
	light=0.
	claps.clear()
	heard.clear()
	fresh.clear()
	wait=dice.randf_range(.25,.8)

# The average wait in this weather, 0 when there is none.
static func pace(climate,rain:float,snowfall:float)->float:
	if climate.severe>.5 and climate.kind==climate.GALE:return 0.
	if climate.severe>.5 and rain>.25:return SEVERE if climate.kind!=climate.FLOOD else SHOWER
	if climate.severe>.6 and snowfall>.6:return BLIZZARD
	if rain>.62 and climate.air>8.:return SHOWER/smoothstep(.45,1.,rain)
	if climate.omen>.25 and climate.air>3.:return COMING
	return 0.

func tick(dt:float,climate,rain:float,snowfall:float):
	heard.clear()
	for i in range(claps.size()-1,-1,-1):
		claps[i][0]-=dt
		if claps[i][0]<=0.:
			heard.append(claps[i][1])
			claps.remove_at(i)
	if not now.is_empty():
		age+=dt
		light=glare(now,age)
		if age>1.6:
			now={}
			light=0.
	var mean=pace(climate,rain,snowfall)
	if mean<=0.:return
	wait-=dt/mean
	if wait<=0.:
		# Chance has no beat: two may follow close, and then it is quiet for long.
		wait=clampf(-log(maxf(dice.randf(),.0001)),.22,2.8)
		strike(climate,snowfall)

func strike(climate,snowfall:=0.):
	var coming=climate.severe<=.5 and climate.omen>.25
	var roll=dice.randf()
	var f={"seed":dice.randi(),"side":dice.randf()*TAU,"p":Vector2.INF}
	if coming:
		f.kind="cloud" if roll<.7 else "ground"
		f.far=dice.randf_range(3200.,7000.)
	elif climate.severe>.5 and snowfall<.3 and roll<.17 or roll<.05:
		f.kind="near"
		f.far=dice.randf_range(12.,30.)
	else:
		f.kind="ground" if dice.randf()<.55 else "cloud"
		f.far=pow(dice.randf(),1.5)*5200.+(260. if f.kind=="ground" else 900.)
	flash(f)

# One that comes down close by, whatever the weather (the free modes).
func call_down():
	flash({"seed":dice.randi(),"side":0.,"p":Vector2.INF,"kind":"near","far":18.})

func flash(f:Dictionary):
	var strokes=[]
	var at=0.
	var n=1 if f.kind=="near" and dice.randf()<.35 else dice.randi_range(1,STROKES)
	for i in n:
		strokes.append([at,1. if i==0 else dice.randf_range(.35,.85)])
		at+=dice.randf_range(.055,.16) if f.kind!="cloud" else dice.randf_range(.16,.34)
	f.strokes=strokes
	# Afar less light arrives, and what does has lost its blue.
	f.power=1.45 if f.kind=="near" else lerpf(.74,.1,smoothstep(300.,5600.,f.far))*(.75 if f.kind=="cloud" else 1.)
	now=f
	age=0.
	count+=1
	light=glare(f,0.)
	tint=Vector3(.66,.75,.95).lerp(Vector3(.86,.74,.7),smoothstep(1500.,6500.,f.far))
	claps.append([f.far/SOUND,f])
	if f.kind=="near":fresh.append(f)

# A stroke is there at once and dies away within a tenth of a second, and the channel glows on
# a little; inside a cloud the light swells and sinks.
static func glare(f:Dictionary,t:float)->float:
	var sum=0.
	for s in f.strokes:
		var a=t-s[0]
		if a<0.:continue
		if f.kind=="cloud":sum=maxf(sum,s[1]*smoothstep(0.,.07,a)*exp(-maxf(0.,a-.07)/.13))
		else:sum=maxf(sum,s[1]*(.82*exp(-a/.06)+.18*exp(-a/.24)))
	return 0. if sum<.012 else f.power*sum

# How plainly it throws shadows: only a bolt does, a lit cloud is a lamp of its own size.
func hard()->float:
	if now.is_empty() or now.kind=="cloud":return 0.
	return smoothstep(.05,.3,light)*(1.-smoothstep(1800.,4500.,now.far))

# Towards the flash.
func way()->Vector3:
	var flat=Vector2.from_angle(now.side)
	return Vector3(flat.x*.71,.704,flat.y*.71).normalized()
