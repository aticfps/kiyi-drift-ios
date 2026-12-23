extends Node
# What the sky is heard doing. Rain is what it falls on: leaves, soil, a street, water, the
# car's roof and glass, tiles or sheet iron overhead. Snow hushes, a blizzard hisses, and wind
# sounds of what it blows through. mix() only counts, so that the checks can ask it about any
# weather and place. All that is outside shares one bus, dulled by walls or a car.
# Thunder: the farther the flash, the later, the duller and the longer it rolls; every clap
# is put together anew from two recordings.
const L=preload("res://world/land.gd")
const Ambience=preload("res://world/ambience.gd")
const BEDS:={
	"soft":preload("res://art/rain_soft.ogg"),
	"hard":preload("res://art/rain_hard.ogg"),
	"soil":preload("res://art/rain_soil.ogg"),
	"leaves":preload("res://art/rain_leaves.ogg"),
	"water":preload("res://art/rain_water.ogg"),
	"car":preload("res://art/rain_car.ogg"),
	"glass":preload("res://art/rain_glass.ogg"),
	"tin":preload("res://art/rain_tin.ogg"),
	"house":preload("res://art/rain_house.ogg"),
	"hail":preload("res://art/hail_ground.ogg"),
	"stones":preload("res://art/hail_car.ogg"),
	"tiles":preload("res://art/hail_roof.ogg"),
	"hush":preload("res://art/snow_hush.ogg"),
	"blizzard":preload("res://art/blizzard.ogg"),
	"gale":preload("res://art/wind_storm.ogg"),
	"open":preload("res://art/wind_open.ogg"),
	"trees":preload("res://art/wind_trees.ogg"),
	"town":preload("res://art/wind_town.ogg"),
	"inside":preload("res://art/wind_inside.ogg")}
# Heard from within, so walls do not dull them.
const WITHIN:=["stones","tiles","car","glass","tin","house","inside"]
const WINDS:=["gale","open","trees","town","inside","blizzard"]
const TIN:=["barn","mill","garage","depot","shed"]
const TOP:=1.15
const SILENT:=.012
const OUTSIDE:="KiyiOutside"
const NEAR:=[preload("res://art/thunder_near0.ogg"),preload("res://art/thunder_near1.ogg"),preload("res://art/thunder_near2.ogg")]
const MIDDLE:=[preload("res://art/thunder_mid0.ogg"),preload("res://art/thunder_mid1.ogg"),preload("res://art/thunder_mid2.ogg")]
const FAR:=[preload("res://art/thunder_far0.ogg"),preload("res://art/thunder_far1.ogg"),preload("res://art/thunder_far2.ogg")]
const VOICES:=4
var mouths:=[]
var live:=false
var dice:=RandomNumberGenerator.new()
var last:={}
var beds:={}
var level:={}
var want:={}
var place:={}
var look:=0.
var clock:=0.
var next:=0.
var phase:={}
# How shut off the player is from outside, 0..1, and the filter that dulls it.
var shut:=0.
var dull:AudioEffectLowPassFilter
# Counts up when the sky falls silent: claps that were still to come are dropped.
var turn:=0
# What was played last, for the checks: [set, number, gain, cutoff].
var said:=[]

func _ready():
	live=DisplayServer.get_name()!="headless"
	dice.randomize()
	var out=AudioServer.bus_count
	AudioServer.add_bus()
	AudioServer.set_bus_name(out,OUTSIDE)
	dull=AudioEffectLowPassFilter.new()
	dull.cutoff_hz=20000.
	AudioServer.add_bus_effect(out,dull)
	AudioServer.set_bus_effect_enabled(out,0,false)
	for key in BEDS:
		var p=AudioStreamPlayer.new()
		p.stream=BEDS[key]
		p.volume_db=-80.
		if not key in WITHIN:p.bus=OUTSIDE
		add_child(p)
		if live:
			p.play(dice.randf()*12.)
			p.stream_paused=true
		beds[key]=p
		level[key]=0.
		phase[key]=dice.randf()*TAU
	for i in VOICES:
		var bus=AudioServer.bus_count
		AudioServer.add_bus()
		AudioServer.set_bus_name(bus,"KiyiSky%d"%i)
		var pan=AudioEffectPanner.new()
		var dull=AudioEffectLowPassFilter.new()
		AudioServer.add_bus_effect(bus,pan)
		AudioServer.add_bus_effect(bus,dull)
		var p=AudioStreamPlayer.new()
		p.bus="KiyiSky%d"%i
		add_child(p)
		mouths.append([p,pan,dull])

func _exit_tree():
	for i in VOICES:
		var bus=AudioServer.get_bus_index("KiyiSky%d"%i)
		if bus>=0:AudioServer.remove_bus(bus)
	var out=AudioServer.get_bus_index(OUTSIDE)
	if out>=0:AudioServer.remove_bus(out)

# No more thunder from the sky of before.
func quiet():
	turn+=1
	for m in mouths:m[0].stop()

func stop():
	quiet()
	for key in beds:beds[key].stop()

# What the ground around does with rain and wind. Season order: see world/ambience.gd.
static func survey(p:Vector2,climate)->Dictionary:
	var s=L.sample(p)
	var road=L.road_at(p)
	var town=L.urban(p)
	return {"woods":s[3]*(1.-.7*town),"marsh":s[4],"mountain":s[9],"height":s[0],"water":1.-smoothstep(1.,26.,minf(s[1],s[10]+2.)),
		"town":town,"paved":maxf(.75*town,1.-smoothstep(3.,16.,absf(road[0])) if road[7]!=2. else 0.),
		"season":climate.season(),"air":climate.air_at(s[2])}

# How loud each bed is. e: the place from survey(), with rain, snow, severe, gust and wind,
# and where he is: "car" and "roof" 0..1, "tin" and "drafty" true or false.
static func mix(e:Dictionary)->Dictionary:
	var out={}
	var rain=e.rain
	var car=e.car
	var roof=e.roof
	var shell=maxf(car,roof)
	# Light rain is drops one by one; a downpour drowns them in a roar.
	var light=smoothstep(.01,.22,rain)
	var heavy=smoothstep(.36,.95,rain)
	var leafy=clampf(e.woods*Ambience.FOLIAGE[e.season]*1.2,0.,1.)
	var bare=(1.-leafy)*(1.-e.paved)
	out.soft=.36*light*(1.-.8*heavy)*(1.-.55*leafy)
	out.hard=heavy*(.28+.34*e.paved)*(1.-.45*leafy)*(1.+.25*e.severe)
	out.soil=(.2*light+.3*heavy)*bare
	out.leaves=(.24*light+.42*heavy)*leafy
	out.water=(.16*light+.26*heavy)*maxf(e.water,maxf(.6*e.marsh,.45*e.paved*heavy))
	# Within: drops on the skin of the car and its glass, on tiles or iron overhead.
	out.car=car*(.26*light+.5*heavy)
	out.glass=car*(.16*light+.2*heavy)+roof*(.1*light+.14*heavy)
	out.tin=roof*float(e.tin)*(.2*light+.42*heavy)+car*.14*heavy
	out.house=roof*(1. if not e.tin else .3)*(.2*light+.34*heavy)
	# Hail rattles on whatever is hard, and hisses in grass and leaves.
	var hail=smoothstep(.04,.7,e.get("hail",0.))
	out.hail=hail*(.3+.3*e.paved)*(1.-.3*leafy)
	out.stones=car*.95*hail
	out.tiles=roof*(.75 if e.tin else .5)*hail
	# Falling snow is all but silent, it takes the sound of the land away; a blizzard is not.
	var flurry=smoothstep(.05,.5,e.snow)
	var drive=smoothstep(.15,.8,e.severe)*smoothstep(.2,.7,e.snow)
	out.hush=.26*flurry*(1.-drive)
	out.blizzard=.62*drive*(.6+.4*minf(1.,e.gust))
	# Wind: what it blows through gives it its voice, high and cold places have more of it.
	var high=maxf(smoothstep(12.,60.,e.height),.8*e.mountain)
	var cold=smoothstep(6.,-6.,e.air)
	var blow=clampf(.1+.62*e.gust+.3*e.wind+.28*high+.14*cold,0.,1.35)
	var hard=smoothstep(.12,1.1,blow)
	out.open=(.1*blow+.46*hard)*clampf(1.-.75*e.woods-.7*e.town,.12,1.)
	out.trees=(.05*blow+.5*hard)*e.woods*lerpf(.55,1.,Ambience.FOLIAGE[e.season])
	out.town=(.05*blow+.46*hard)*e.town
	out.gale=.66*smoothstep(.25,.9,e.severe)*smoothstep(.35,1.2,blow)*(1.-.35*drive)
	# It finds the gaps of a house and hums around a car.
	out.inside=shell*(.4 if e.drafty or car>0. else .22)*smoothstep(.3,1.1,blow)
	# Together they stay below what a speaker can take, however wild it gets.
	var power=0.
	for key in out:power+=pow(out[key]*(1. if key in WITHIN else through(e.car,e.roof)),2.)
	var ease=minf(1.,TOP/sqrt(maxf(power,.0001)))
	for key in out:out[key]*=ease
	return out

# What of the sounds outside comes through.
static func through(car:float,roof:float)->float:
	return 1.-.62*maxf(car*.8,roof)

# Where he is at this moment, from the game: how much of a car, of a roof, and what kind.
static func shelter(game)->Dictionary:
	var life=game.life
	var out={"car":0.,"roof":0.,"tin":false,"drafty":false}
	if game.hud.mode=="home":return out
	if not game.walker.active or life.hidden() and life.home.get("kind","") in ["car","van"]:
		out.car=1.
	elif life.on:
		out.roof=maxf(life.indoors,1. if life.house.inside else 0.) if not life.hidden() else 1.
		if life.house.inside:
			out.tin=life.house.s.get("kind","") in TIN
			out.drafty=life.house.drafty()
		else:out.drafty=life.indoors<.9
	return out

func tick(dt:float,game):
	clock+=dt
	look-=dt
	var w=game.weather
	if look<=0. or place.is_empty():
		look=.12
		if place.is_empty() or clock>=next:
			next=clock+.5
			place=survey(game.here(),game.climate)
		place.merge(shelter(game),true)
		place.rain=w.rain
		place.snow=w.snowfall
		place.hail=w.hail
		place.severe=game.climate.severe*game.climate.BLOWS[game.climate.kind]
		place.gust=w.gust
		place.wind=absf(w.wind.x)
		want=mix(place)
	shut=lerpf(shut,maxf(place.car*.8,place.roof),1.-exp(-dt*5.))
	var k=1.-exp(-dt*1.6)
	var near=1.-exp(-dt*5.)
	for key in beds:
		var within=key in WITHIN
		level[key]=lerpf(level[key],want[key],near if within else k)
		# It never stays the same for long: every bed swells and sinks in its own time.
		var swell=1.+.16*sin(clock*.23+phase[key])+.1*sin(clock*.61+phase[key]*2.3)
		var heard=level[key]*swell*(1. if within else lerpf(1.,.38,shut))
		var p=beds[key]
		var silent=heard<SILENT
		if p.stream_paused!=silent:p.stream_paused=silent
		if silent:continue
		p.volume_db=linear_to_db(heard)
		p.pitch_scale=1.+.025*sin(clock*.17+phase[key])+(.09*minf(1.2,w.gust)*sin(clock*.9+phase[key]) if key in WINDS else 0.)
	var out=AudioServer.get_bus_index(OUTSIDE)
	if out<0:return
	AudioServer.set_bus_effect_enabled(out,0,shut>.02)
	dull.cutoff_hz=lerpf(16000.,900.,sqrt(shut))

# Which recordings a clap from this far is made of: [set, gain, cutoff in Hz, pitch, delay].
static func clap(far:float,dice:RandomNumberGenerator)->Array:
	var gain=lerpf(1.,.16,pow(clampf(far/6500.,0.,1.),.55))
	var cut=clampf(15000.*exp(-far/900.),420.,15000.)
	var out=[]
	if far<420.:
		out.append(["near",gain,cut,dice.randf_range(.92,1.06),0.])
		out.append(["mid",gain*.6,cut*.5,dice.randf_range(.78,.94),dice.randf_range(.5,1.1)])
	elif far<2600.:
		out.append(["mid",gain,cut,dice.randf_range(.84,1.1),0.])
		if dice.randf()<.6:out.append(["far",gain*.75,cut*.6,dice.randf_range(.8,1.),dice.randf_range(1.2,3.2)])
	else:
		out.append(["far",gain,cut,dice.randf_range(.78,1.08),0.])
		if dice.randf()<.35:out.append(["far",gain*.6,cut*.8,dice.randf_range(.7,.85),dice.randf_range(2.5,5.)])
	return out

# muffled: what walls or the car leave of it. side: where in the view it comes from, -1..1.
func thunder(f:Dictionary,muffled:float,side:float):
	for c in clap(f.far,dice):
		var set={"near":NEAR,"mid":MIDDLE,"far":FAR}[c[0]]
		# Never the same one twice running.
		var k=dice.randi()%set.size()
		if last.get(c[0],-1)==k:k=(k+1)%set.size()
		last[c[0]]=k
		var cut=minf(c[2],lerpf(700.,20000.,pow(muffled,2.)))
		said.append([c[0],k,c[1]*muffled,cut])
		if said.size()>16:said.pop_front()
		if not live:continue
		if c[4]>0.:get_tree().create_timer(c[4]).timeout.connect(late.bind(turn,set[k],c[1]*lerpf(muffled,1.,.35),cut,c[3],side))
		else:play(set[k],c[1]*lerpf(muffled,1.,.35),cut,c[3],side)

func late(when:int,stream,gain:float,cut:float,pitch:float,side:float):
	if when==turn:play(stream,gain,cut,pitch,side)

func play(stream,gain:float,cut:float,pitch:float,side:float):
	var best=mouths[0]
	for m in mouths:
		if not m[0].playing:
			best=m
			break
		if m[0].get_playback_position()>best[0].get_playback_position():best=m
	best[1].pan=side*.6
	best[2].cutoff_hz=cut
	best[0].stream=stream
	best[0].volume_db=linear_to_db(maxf(gain,.0001))
	best[0].pitch_scale=pitch
	best[0].play()
