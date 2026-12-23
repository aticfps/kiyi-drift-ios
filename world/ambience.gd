extends Node
# What the land around is heard doing. Beds run on without end and swell and fade with the
# place, the hour, the season and the wind; calls come one at a time from some side, near
# or far. mix() and voices() only count, so that the checks can ask them about any place.
const L=preload("res://world/land.gd")
const BEDS:={
	"sea":preload("res://art/field_145213.ogg"),
	"lap":preload("res://art/amb_lap.ogg"),
	"brook":preload("res://art/amb_brook.ogg"),
	"leaves":preload("res://art/amb_leaves.ogg"),
	"frogs":preload("res://art/amb_frogs.ogg"),
	"crickets":preload("res://art/night_crickets.ogg"),
	"cicadas":preload("res://art/amb_cicadas.ogg"),
	"dawn":preload("res://art/amb_dawn.ogg"),
	"howl":preload("res://art/amb_howl.ogg"),
	"scrap":preload("res://art/amb_scrap.ogg")}
# Every call: its recordings and how loud it is close by.
const CALLS:={
	"gull":[[preload("res://art/field_gulls.ogg"),preload("res://art/field_bird.ogg")],.55],
	"blackbird":[[preload("res://art/call_blackbird0.ogg"),preload("res://art/call_blackbird1.ogg"),preload("res://art/call_blackbird2.ogg")],.34],
	"sparrow":[[preload("res://art/call_sparrow0.ogg"),preload("res://art/call_sparrow1.ogg")],.24],
	"cuckoo":[[preload("res://art/call_cuckoo.ogg")],.26],
	"magpie":[[preload("res://art/call_magpie0.ogg"),preload("res://art/call_magpie1.ogg")],.24],
	"crow":[[preload("res://art/call_crow0.ogg"),preload("res://art/call_crow1.ogg")],.32],
	"hawk":[[preload("res://art/call_hawk0.ogg"),preload("res://art/call_hawk1.ogg")],.26],
	"duck":[[preload("res://art/call_duck.ogg")],.28],
	"peck":[[preload("res://art/call_peck0.ogg"),preload("res://art/call_peck1.ogg")],.3],
	"owl":[[preload("res://art/call_owl.ogg")],.36],
	"nightingale":[[preload("res://art/call_nightingale0.ogg"),preload("res://art/call_nightingale1.ogg")],.28],
	"dog":[[preload("res://art/call_dog0.ogg"),preload("res://art/call_dog1.ogg")],.26],
	"creak":[[preload("res://art/call_creak0.ogg"),preload("res://art/call_creak1.ogg")],.3]}
# Season order everywhere: summer, autumn, winter, spring.
const FOLIAGE:=[1.,.6,.06,.8]
const SONG:=[.7,.12,0.,1.]
var beds:={}
var want:={}
var level:={}
var mouths:=[]
var place:={}
var look:=0.
var wait:=3.
# After a shot the birds keep quiet for a while.
var hush:=0.
# What was heard last, for the checks.
var said:=[]
var live:=false
var dice:=RandomNumberGenerator.new()

func _ready():
	live=DisplayServer.get_name()!="headless"
	dice.randomize()
	for key in BEDS:
		var p=AudioStreamPlayer.new()
		p.stream=BEDS[key]
		p.volume_db=-80.
		p.bus="KiyiOutside"
		add_child(p)
		if live:
			p.play(dice.randf()*8.)
			p.stream_paused=true
		beds[key]=p
		want[key]=0.
		level[key]=0.
	for i in 3:
		var bus=AudioServer.bus_count
		AudioServer.add_bus()
		AudioServer.set_bus_name(bus,"KiyiCall%d"%i)
		AudioServer.set_bus_send(bus,"KiyiOutside")
		var pan=AudioEffectPanner.new()
		var far=AudioEffectLowPassFilter.new()
		AudioServer.add_bus_effect(bus,pan)
		AudioServer.add_bus_effect(bus,far)
		var p=AudioStreamPlayer.new()
		p.bus="KiyiCall%d"%i
		add_child(p)
		mouths.append([p,pan,far])

func _exit_tree():
	for i in 3:
		var bus=AudioServer.get_bus_index("KiyiCall%d"%i)
		if bus>=0:AudioServer.remove_bus(bus)

func stop():
	for key in beds:beds[key].stop()
	for m in mouths:m[0].stop()

# What the sounds depend on, at a point of the land.
static func survey(p:Vector2,climate,weather)->Dictionary:
	var s=L.sample(p)
	return {"woods":s[3],"marsh":s[4],"farm":s[5],"dry":s[6],"mountain":s[9],"height":s[0],
		"shore":s[1],"pool":s[10],"salty":L.salty(p),"river":L.river(p) if s[1]<60. else 999.,"town":L.urban(p),
		"sun":climate.sun,"morning":climate.hour()<12.,"season":climate.season(),"air":climate.air_at(s[2]),
		"wind":clampf(.18+.75*weather.gust+.35*weather.storm+.3*weather.wind.length(),0.,1.3),"rain":weather.rain,"storm":maxf(weather.storm,climate.severe)}

static func day(e:Dictionary)->float:
	return smoothstep(-.06,.12,e.sun)

# Everything that sings waits for the rain and the storm to pass.
static func calm(e:Dictionary)->float:
	return (1.-smoothstep(.12,.5,e.rain))*(1.-smoothstep(.45,.8,e.storm))

# How loud each bed is.
static func mix(e:Dictionary)->Dictionary:
	var near=1.-smoothstep(2.,43.,minf(e.shore,e.pool+4.))
	var fresh=near*float(not e.salty)
	var light=day(e)
	var dark=1.-light
	var still=calm(e)
	var leafy=e.woods*FOLIAGE[e.season]
	var out={}
	out.sea=.66*(1.-smoothstep(2.,60.,e.shore))*float(e.salty)
	# Running water is heard further than a lake that only laps, until it freezes.
	out.brook=.5*(1.-smoothstep(3.,46.,e.get("river",999.)))*smoothstep(-12.,-3.,e.air)
	out.lap=.42*fresh*(1.-.8*smoothstep(0.,.3,out.brook))*(.45+.55*minf(1.,e.wind))*smoothstep(-9.,-1.,e.air)
	out.leaves=.8*(.08+.92*smoothstep(.12,1.,e.wind))*maxf(leafy,.22*FOLIAGE[e.season]*(1.-e.dry)*(1.-e.town*.6))
	out.frogs=.34*maxf(smoothstep(.25,.7,e.marsh),.45*fresh)*dark*[.75,.15,0.,1.][e.season]*smoothstep(7.,14.,e.air)*(1.-smoothstep(.5,.9,e.storm))
	out.crickets=.36*dark*smoothstep(5.,13.,e.air)*[1.,.55,0.,.7][e.season]*(1.-.7*smoothstep(.2,.7,e.rain))*(1.-smoothstep(.6,.95,e.storm))
	out.cicadas=.2*light*smoothstep(20.,29.,e.air)*smoothstep(.15,.5,e.sun)*[1.,.2,0.,.1][e.season]*(1.-.55*e.town)*(1.-e.mountain)*still*(.35+.65*maxf(e.dry,e.woods))
	# The chorus: loudest as the light comes, gone by the middle of the morning.
	out.dawn=.5*float(e.morning)*smoothstep(-.16,-.02,e.sun)*(1.-smoothstep(.12,.5,e.sun))*SONG[e.season]*(.3+.7*e.woods)*(1.-.6*e.town)*still
	out.howl=.42*smoothstep(.3,1.1,e.wind)*maxf(maxf(smoothstep(25.,90.,e.height),.8*smoothstep(3.,-8.,e.air)),.55*e.town)
	out.scrap=.34*e.town*smoothstep(.25,.9,e.wind)
	return out

# How likely each call is; together they say how much is going on.
static func voices(e:Dictionary)->Dictionary:
	var light=day(e)
	var dark=1.-smoothstep(-.3,-.04,e.sun)
	var still=calm(e)
	var low=light*(1.-smoothstep(.35,.7,e.sun))
	var song=SONG[e.season]
	var near=1.-smoothstep(4.,60.,e.shore)
	var open=maxf(e.farm,e.dry)
	var out={}
	out.gull=1.3*near*float(e.salty)*light*still
	out.blackbird=1.2*song*(.35+.65*low)*light*maxf(e.woods,.5*e.town)*still
	out.sparrow=light*maxf(e.town,.6*e.farm)*(.4 if e.season==2 else .9)*still
	out.cuckoo=.6*float(e.season==3)*light*e.woods*still
	out.magpie=.35*light*maxf(maxf(e.farm,.6*e.town),.4*e.woods)*still
	out.crow=[.15,.7,.9,.2][e.season]*light*maxf(maxf(e.farm,e.town),.35)*still
	out.hawk=.4*light*maxf(e.mountain,.8*e.dry*(1.-e.town))*still*float(e.season!=2)
	out.duck=.7*light*maxf(near*float(not e.salty),.7*smoothstep(.3,.7,e.marsh))*still*(.3 if e.season==2 else 1.)
	out.peck=[.3,.35,.25,.8][e.season]*light*e.woods*still
	out.owl=.8*dark*maxf(e.woods,.25*open)*still
	out.nightingale=.9*dark*float(e.season==3 or e.season==0)*(1. if e.season==3 else .35)*maxf(e.woods,smoothstep(.3,.7,e.marsh))*still
	out.dog=.45*dark*maxf(e.town,.35*e.farm)*still
	out.creak=.8*e.woods*smoothstep(.45,1.1,e.wind)
	return out

# The next call: which, and how long until the one after.
static func choose(e:Dictionary,dice:RandomNumberGenerator)->Array:
	var all=voices(e)
	var sum=0.
	for key in all:sum+=all[key]
	var pause=dice.randf_range(.6,1.5)*clampf(13./maxf(sum,.05),6.,45.)
	if sum<.06:return ["",pause]
	var roll=dice.randf()*sum
	for key in all:
		roll-=all[key]
		if roll<=0.:return [key,pause]
	return ["",pause]

func tick(dt:float,at:Vector2,climate,weather,muffled:float,calling:bool):
	look-=dt
	if look<=0. or place.is_empty():
		look=.5
		place=survey(at,climate,weather)
		want=mix(place)
	hush=maxf(0.,hush-dt)
	var k=1.-exp(-dt*.9)
	for key in beds:
		var to=want[key]*(1. if hush<=0. or not key in ["dawn","frogs","cicadas","crickets"] else .12)
		level[key]=lerpf(level[key],to,k)
		var heard=level[key]*muffled
		beds[key].stream_paused=heard<.002
		beds[key].volume_db=linear_to_db(maxf(heard,.00001))
	if not calling:return
	wait-=dt
	if wait>0.:return
	var next=choose(place,dice)
	wait=next[1]
	if next[0]=="" or (hush>0. and next[0]!="creak"):return
	call_out(next[0],muffled)

func call_out(key:String,muffled:float):
	said.append(key)
	if said.size()>24:said.pop_front()
	if not live:return
	for m in mouths:
		if m[0].playing:continue
		# Far calls are softer, duller and closer to the middle.
		var far=dice.randf()
		m[1].pan=dice.randf_range(-.75,.75)*(1.-.4*far)
		m[2].cutoff_hz=lerpf(13000.,2600.,far)
		m[0].stream=CALLS[key][0][dice.randi()%CALLS[key][0].size()]
		m[0].pitch_scale=dice.randf_range(.94,1.06)
		m[0].volume_db=linear_to_db(maxf(CALLS[key][1]*lerpf(1.,.3,far)*muffled,.00001))
		m[0].play()
		return
