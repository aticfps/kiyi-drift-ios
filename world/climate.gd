extends RefCounted
# Time, seasons and weather. Everything here follows from `time` (days since the start of
# the first summer) and the world seed: fronts are drawn per day, never rolled live. So a
# save only needs the time, skipping ahead gives the weather that would have come anyway,
# and a severe storm can announce itself before it arrives.
const L=preload("res://world/land.gd")

const DAY_SECONDS:=3600.
const SEASON_DAYS:=8.
const YEAR:=32.
const SEASONS:=["Yaz","Sonbahar","Kış","İlkbahar"]
const LATITUDE:=.68
# Temperatures are kept for a place this cold (land.gd chill_at); others differ by a
# degree for every DEGREE of chill.
const MIDDLE:=225.
const DEGREE:=26.
# Snow depth is kept for this many bands of chill, every STEP from FIRST up. Colder
# ground gets more of its precipitation as snow and loses it later.
const BANDS:=13
const FIRST:=75.
const STEP:=50.
# Chance of a front in each quarter of a day, and of a severe storm in each half season.
const WET:=[.08,.27,.27,.25]
const WILD:=[.45,.8,.8,.55]
# What a severe one is: thunder and rain (a blizzard where it is cold), hail, a dry gale, a
# downpour. One of a kind never follows itself within a year.
enum {STORM,HAIL,GALE,FLOOD}
const KINDS:=[[STORM,HAIL,HAIL,FLOOD],[STORM,GALE,FLOOD],[STORM,STORM,GALE],[HAIL,FLOOD,STORM,GALE]]
# How hard each blows and how much falls, against a thunderstorm.
const BLOWS:=[1.,.6,1.2,.3]
const FALLS:=[1.,.75,.1,1.]
# Spells that last for days: heat in summer, bitter cold in winter, thick fog between.
enum {HEAT,COLD,FOG}
const SPELL:=[[HEAT,.75],[FOG,.7],[COLD,.8],[FOG,.45]]
const HOTTER:=6.
const COLDER:=6.5

var time:=.35
# Sine of the sun's height: 1 overhead, 0 on the horizon.
var sun:=1.
var storm:=0.
var cloud:=0.
var severe:=0.
# Rises through the hour and a half before a severe storm.
var omen:=0.
# Which severe storm it is, and the spell of these days, each 0..1.
var kind:=STORM
var heat:=0.
var bitter:=0.
var fog:=0.
# White frost on what lies open, per band of cold, 0..1.
var rime:=PackedFloat32Array()
# Direction a severe storm blows, on the map.
var gale:=Vector2.RIGHT
var air:=20.
# Snow lying in each band, cm.
var depth:=PackedFloat32Array()
# Snow held by the crowns of trees, cm: it goes sooner than what lies on the ground.
var crown:=PackedFloat32Array()
# What a roof has let go of its snow since it last fell, 0..1, and how long the ice hangs
# from the eaves, 0..1 (world/roofsnow.gd).
var shed:=PackedFloat32Array()
var hang:=PackedFloat32Array()
const CROWN:=12.
# Still water freezes where chill is above this.
var ice:=999.
# Autumn colour, bare branches, spring green and late summer drought, each 0..1.
var fall:=0.
var bare:=0.
# Weather that was asked for instead (life/creative.gd): [falling, cloud, severe, omen] and,
# if wanted, kind, heat, bitter, fog.
var forced=[]
var spring:=0.
var parched:=0.

func _init():
	depth.resize(BANDS)
	crown.resize(BANDS)
	shed.resize(BANDS)
	hang.resize(BANDS)
	rime.resize(BANDS)
	refresh()

# --- Calendar ---------------------------------------------------------------------------

static func year_day(t:float)->float:
	return fposmod(t,YEAR)

static func season_of(t:float)->int:
	return int(year_day(t)/SEASON_DAYS)%4

static func hour_of(t:float)->float:
	return (t-floorf(t))*24.

# Height of the sun for the latitude, so summer nights are short and winter nights long.
static func sun_at(t:float)->float:
	var tilt=.4091*cos(TAU*(t-3.)/YEAR)
	return sin(LATITUDE)*sin(tilt)+cos(LATITUDE)*cos(tilt)*cos((t-floorf(t)-.5)*TAU)

func season()->int:return season_of(time)
func hour()->float:return hour_of(time)

func date()->String:
	return "%s %d. gün"%[SEASONS[season()],int(fmod(year_day(time),SEASON_DAYS))+1]

func clock()->String:
	var minutes=int(hour()*60.)
	return "%02d:%02d"%[minutes/60,minutes%60]

# --- Temperature ------------------------------------------------------------------------

static func chance(kind:int,i:int)->float:
	var r=RandomNumberGenerator.new()
	r.seed=hash(Vector3i(i,kind,L.SEED))
	return r.randf()

# Warm and cold spells of a few days, smaller in summer.
static func spell(t:float)->float:
	var x=t/2.5
	var i=floori(x)
	return (lerpf(chance(11,i),chance(11,i+1),smoothstep(0.,1.,x-i))*2.-1.)*4.2

static func mean_air(t:float)->float:
	return 11.5+12.5*cos(TAU*(t-4.5)/YEAR)

# The spell of days at this moment: [heat, cold, fog], each 0..1. One at most in a season; it
# comes over a day and goes the same way.
static func spell_of(season_:int)->Array:
	var r=RandomNumberGenerator.new()
	r.seed=hash(Vector3i(season_,51,L.SEED))
	var s=SPELL[posmod(season_,4)]
	var roll=r.randf()
	var start=season_*SEASON_DAYS+r.randf_range(1.4,5.2)
	var length=r.randf_range(1.,2.2)
	return [start,length,s[0],roll<s[1]]

static func days_at(t:float)->Array:
	var out=[0.,0.,0.]
	var s=spell_of(floori(t/SEASON_DAYS))
	if s[3]:out[s[2]]=smoothstep(s[0],s[0]+.4,t)*(1.-smoothstep(s[0]+s[1]-.35,s[0]+s[1],t))
	return out

static func air_now(t:float,clouds:float,falling:float,wild:float,days:=[])->float:
	var mean=mean_air(t)
	var warm=clampf((mean+1.)/25.,0.,1.)
	var daily=lerpf(3.4,6.4,warm)*(1.-.55*clouds)*cos((hour_of(t)-15.)/24.*TAU)
	if days.is_empty():days=days_at(t)
	# Under fog day and night are much the same.
	daily*=1.-.6*days[FOG]
	return mean+spell(t)*(1.-.45*warm)+daily-(2.4+1.6*wild)*falling+HOTTER*days[HEAT]-COLDER*days[COLD]

func air_at(chill:float)->float:
	return air-(chill-MIDDLE)/DEGREE

# Share of precipitation that falls as snow at this temperature.
static func snow_share(degrees:float)->float:
	return 1.-smoothstep(-.3,2.4,degrees)

# --- Fronts -----------------------------------------------------------------------------

static func by_season(values:Array,t:float)->float:
	var x=year_day(t)/SEASON_DAYS-.5
	var i=floori(x)
	return lerpf(values[posmod(i,4)],values[posmod(i+1,4)],smoothstep(.2,.8,x-i))

# Fronts that begin on a day: [start, length, strength, severe, kind], in days.
var known={}
func fronts(day:int)->Array:
	if known.has(day):return known[day]
	if known.size()>90:known.clear()
	var out=[]
	var r=RandomNumberGenerator.new()
	r.seed=hash(Vector3i(day,21,L.SEED))
	for quarter in 4:
		var roll=r.randf()
		var start=day+(quarter+r.randf()*.7)/4.
		var length=r.randf_range(2.,6.5)/24.
		var force=r.randf_range(.35,.85)
		if roll<by_season(WET,start):out.append([start,length,force,0.,STORM])
	var wild=wild_start(floori(day/4.))
	if floori(wild[0])==day:out.append(wild)
	known[day]=out
	return out

# The severe storm of a half season, or one that never comes.
static func wild_start(half:int)->Array:
	var r=RandomNumberGenerator.new()
	r.seed=hash(Vector3i(half,31,L.SEED))
	var roll=r.randf()
	var start=half*4.+r.randf_range(.5,3.7)
	var length=r.randf_range(3.5,5.5)/24.
	if roll>=by_season(WILD,start):return [-99.,0.,0.,0.,STORM]
	var what=kind_of(half)
	if what==HAIL:length*=.45
	elif what==FLOOD:length*=1.5
	return [start,length,FALLS[what],1.,what]

# Drawn along the year, so that none is the same as the one before it.
static func kind_of(half:int)->int:
	var first=floori(half/8.)*8
	var last=-1
	for h in range(first,half+1):
		var r=RandomNumberGenerator.new()
		r.seed=hash(Vector3i(h,33,L.SEED))
		var from=KINDS[posmod(floori(h/2.),4)].filter(func(k):return k!=last)
		last=from[r.randi_range(0,from.size()-1)]
	return last

# Start of the next severe storm after `t`.
static func next_wild(t:float)->float:
	for half in range(floori(t/4.),floori(t/4.)+24):
		var s=wild_start(half)[0]
		if s>t:return s
	return t

static func hump(t:float,start:float,length:float,lead:float,tail:float)->float:
	return smoothstep(start-lead,start+.028,t)*(1.-smoothstep(start+length-.03,start+length+tail,t))

# [falling, cloud, severe, omen, day the severe storm began, its kind]
func sky_at(t:float)->Array:
	var out=[0.,0.,0.,0.,0,STORM]
	var today=floori(t)
	var days=days_at(t)
	# Rain stays away from a heat wave and from bitter cold; both end in a storm if one comes.
	var clear=1.-maxf(days[HEAT],maxf(.8*days[COLD],.6*days[FOG]))
	for day in range(today-1,today+2):
		for f in fronts(day):
			if t<f[0]-.09 or t>f[0]+f[1]+.09:continue
			var may=clear if f[3]<=0. else 1.
			out[0]=maxf(out[0],may*f[2]*hump(t,f[0],f[1],0.,.02))
			out[1]=maxf(out[1],may*(minf(1.,f[2]+.3) if f[4]!=GALE else .5)*hump(t,f[0],f[1],.08 if f[3]>0. else .05,.06))
			if f[3]>0.:
				out[2]=maxf(out[2],hump(t,f[0],f[1],0.,.02))
				out[3]=maxf(out[3],smoothstep(f[0]-.068,f[0]-.01,t)*(1.-smoothstep(f[0],f[0]+.02,t)))
				out[4]=day
				out[5]=f[4]
	out[1]=maxf(out[1],.55*days[FOG])
	return out

# --- Running ----------------------------------------------------------------------------

func refresh():
	sun=sun_at(time)
	var sky=sky_at(time) if forced.is_empty() else forced.slice(0,4)+[floori(time),forced[4] if forced.size()>4 else STORM]
	var days=days_at(time) if forced.is_empty() else ([0.,0.,0.] if forced.size()<8 else forced.slice(5,8))
	storm=sky[0]
	cloud=sky[1]
	severe=sky[2]
	omen=sky[3]
	kind=sky[5]
	heat=days[HEAT]
	bitter=days[COLD]
	fog=days[FOG]
	if severe+omen>0.:
		var side=1. if chance(41,sky[4])<.5 else -1.
		gale=Vector2(side,lerpf(-.5,.5,chance(42,sky[4]))).normalized()
	air=air_now(time,cloud,storm,severe,days)
	var y=year_day(time)
	fall=smoothstep(8.7,12.,y)*(1.-smoothstep(17.,20.,y))
	bare=smoothstep(12.5,16.3,y)*(1.-smoothstep(25.,28.,y))
	spring=smoothstep(25.,27.5,y)*(1.-smoothstep(29.5,32.,y))
	parched=smoothstep(1.5,6.,y)*(1.-smoothstep(9.,11.5,y))
	ice=MIDDLE+(mean_air(time)+spell(time)+2.5)*DEGREE

# Snow falls, settles and melts for this many hours of the present weather.
func settle(hours:float):
	for i in BANDS:
		var degrees=air_at(FIRST+i*STEP)
		var share=snow_share(degrees)
		var d=depth[i]+snow_rate()*share*hours
		if d>0.:
			d=(d-thaw_at(degrees)*hours)*(1.-.0035*hours)
		depth[i]=clampf(d,0.,90.)
		# Trees catch the first of it, and sun, wind and mild air shake it off again.
		var c=crown[i]+.85*snow_rate()*share*hours*(1.-crown[i]/CROWN)
		if c>0.:c=(c-(2.5*thaw_at(degrees)+.12*maxf(0.,sun)*(1.-cloud))*hours)*exp(-hours*(.03+.22*severe+.05*storm*(1.-share)))
		crown[i]=clampf(c,0.,minf(CROWN,d*1.5))
		roofs(i,degrees,share,hours)
		# Clear cold nights whiten the ground; the sun, wind and rain take it off again.
		var grows=smoothstep(1.,-3.,degrees)*smoothstep(.05,-.1,sun)*(1.-.7*cloud+.7*fog)*(1.-severe)
		var goes=maxf(0.,sun)*(1.-.6*cloud)*smoothstep(-9.,2.,degrees)+smoothstep(.5,4.,degrees)*.8+storm+severe
		rime[i]=clampf(rime[i]+(grows*.24-goes*.55)*hours,0.,1.)

# What whitens the ground: snow, and the thin white of a frosty morning or of hail, as cm.
# Frost sits on blades and twigs and hardly on bare earth. frost: how much, at the most.
func white(hail:=0.,frost:=1.2)->PackedFloat32Array:
	var out=depth.duplicate()
	for i in BANDS:out[i]+=snappedf(frost*rime[i]+1.65*hail,.02)
	return out

# What the severe storm of now is called, for a sign and for a sentence.
func title(snowing:bool)->String:
	if snowing and kind!=GALE:return "Tipi"
	return ["Şiddetli fırtına","Dolu fırtınası","Kuru fırtına","Sağanak"][kind]

# Roofs: the sun and a mild hour loosen what lies there, new snow covers it again. Ice grows
# when snow melts above and the air below it freezes: by the day's sun, and on from there.
func roofs(i:int,degrees:float,share:float,hours:float):
	var light=maxf(0.,sun)*(1.-cloud)
	var soft=maxf(0.,degrees)*.028+.09*light*smoothstep(-5.,1.,degrees)
	shed[i]=clampf(shed[i]+(soft-snow_rate()*share*.16)*hours,0.,1.) if depth[i]>.5 else 0.
	var frost=smoothstep(1.,-2.,degrees)
	var grow=(.012+.1*light*smoothstep(-14.,-3.,degrees))*frost*smoothstep(3.,9.,depth[i])*(1.-hang[i])
	hang[i]=clampf(hang[i]+(grow-.045*maxf(0.,degrees-.3)-.0015)*hours,0.,1.)

# What falls in an hour as snow, cm: a blizzard brings far more than a flurry.
func snow_rate()->float:
	return 3.6*storm*(1.+.7*severe)

# What melts in an hour, cm: mild air, rain, and strong sun even in a light frost.
func thaw_at(degrees:float)->float:
	var share=snow_share(degrees)
	return maxf(0.,degrees)*.3+storm*(1.-share)*(.5+.25*maxf(0.,degrees))+.07*maxf(0.,sun)*(1.-cloud)*smoothstep(-6.,1.,degrees)

# The cold at which it just freezes.
func thaw_line()->float:
	return MIDDLE+air*DEGREE

var owed:=0.
func advance(dt:float):
	if dt<=0.:return
	time+=dt/DAY_SECONDS
	owed+=dt
	# Weather moves slowly: a tenth of a second is fifteen game seconds at most.
	if owed<.1:return
	refresh()
	settle(owed*24./DAY_SECONDS)
	owed=0.

# Go to another moment. The snow lying then is worked out from the weeks before it.
func jump(t:float):
	depth.fill(0.)
	crown.fill(0.)
	shed.fill(0.)
	hang.fill(0.)
	rime.fill(0.)
	owed=0.
	# The snow that lies is that of the calendar.
	var held=forced
	forced=[]
	var step=1./24.
	time=maxf(0.,t)-20.
	while time<maxf(0.,t)-step*.5:
		refresh()
		settle(1.)
		time+=step
	time=maxf(0.,t)
	forced=held
	refresh()

# Snow over a place this cold, cm.
func snow_over(chill:float)->float:
	return L.banded(depth,chill)
