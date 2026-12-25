extends RefCounted
# What the climate (world/climate.gd) does right where the player is: rain or snow, wet
# ground, fog, gusts, lightning and the push of a storm. Runs in real seconds.
var storm:=0.
var clock:=0.
var wind:=Vector2(.3,0.)
var rain:=0.
var snowfall:=0.
var wetness:=0.
var mist:=0.
var gust:=0.
# Hail as it falls, and what of it lies on the ground, each 0..1.
var hail:=0.
var pellets:=0.
# Dust and dry leaves in the air of a dry gale, 0..1.
var dust:=0.
# A thin skin of ice where wet ground freezes over, 0..1, and frost on it.
var glaze:=0.
# Air shimmering over hot ground, 0..1.
var swelter:=0.
# Fog that lies on the ground, 0..1: clear calm nights over damp land, gone soon after sunrise.
var low:=0.
# Of that, what rises from wet ground after rain.
var steam:=0.
# No two nights are alike: how much of it this one brings, and which night that is.
var share_:=1.
var night:=-1
# How far the air has moved, metres.
var flow:=Vector2.ZERO
# How damp the air is, 0..1, and how fast it moves, km/h: for the eye that reads it.
var moist:=.5
var speed:=0.
# How far a severe storm shuts the view, 0..1, and how hard it shoves right now, on the map.
var blind:=0.
var shove:=Vector2.ZERO
var drift:=0.
var travel:=Vector2.ZERO
var last_eye:=Vector2.INF
# Flashes and their thunder.
var sky=preload("res://world/lightning.gd").new()

# The ground starts as wet as the sky suggests; everything else builds up from calm.
func reset(climate=null):
	last_eye=Vector2.INF
	travel=Vector2.ZERO
	storm=0.
	rain=0.
	snowfall=0.
	wetness=0.
	mist=0.
	low=0.
	steam=0.
	gust=0.
	blind=0.
	shove=Vector2.ZERO
	hail=0.
	pellets=0.
	dust=0.
	glaze=0.
	swelter=0.
	sky.clear()
	if climate!=null:mist=.6*climate.fog
	if climate!=null and climate.storm>.1:
		wetness=climate.storm*(1.-climate.snow_share(climate.air))
		mist=maxf(mist,.3*climate.storm)

# chill and humidity describe the place; open: how freely the wind comes, 0 in the shelter of
# a valley inland, 1 on a coast or a ridge.
func tick(dt:float,climate,chill:float,humidity:float,open:=.5):
	clock+=dt
	# Dry steppe gets less out of the same cloud.
	storm=minf(1.,climate.storm*lerpf(.76,1.,smoothstep(0.,.3,humidity)))
	var severe=climate.severe
	var kind=climate.kind
	var gale=severe*float(kind==climate.GALE)
	var degrees=climate.air_at(chill)
	var share=climate.snow_share(degrees)
	rain=storm*(1.-share)
	snowfall=storm*share
	# Hail comes in bouts within its storm, and only out of air that is not freezing.
	var bout=smoothstep(-.35,.35,sin(clock*.021)+.5*sin(clock*.057+1.3))
	hail=severe*float(kind==climate.HAIL)*(1.-share)*bout
	rain*=1.-.45*hail
	pellets=clampf(pellets+dt*(hail*.035-(.0011+.0022*smoothstep(4.,24.,degrees)+.004*rain*(1.-hail))),0.,1.)
	# Gusts come in pulses a driver can feel and answer.
	var pulse=smoothstep(-.25,.85,sin(clock*.71)*sin(clock*.29+1.)+.35*sin(clock*1.9))
	var blow=severe*(.42+.58*pulse)*climate.BLOWS[kind]*lerpf(.85,1.15,open)
	shove=climate.gale*blow
	gust=storm*(.72+.21*sin(clock*.83)+.07*sin(clock*2.4))+blow*1.25+climate.omen*(.25+.45*pulse)
	# Light wind swings from side to side; a storm wind keeps its direction.
	var breeze=(.35+.55*sin(clock*.047)+.25*sin(clock*.13))*(.6+.4*storm)
	breeze*=lerpf(.6,1.35,open)*(1.-.75*climate.fog)
	wind=Vector2(lerpf(breeze,signf(climate.gale.x)*1.25,maxf(severe,climate.omen*.8)),0.)
	drift+=dt*wind.x*(1.+gust*2.6)
	# Morning fog where the air is damp, thickest in the cold half of the year.
	var morning=1.-smoothstep(.03,.34,absf(climate.sun-.06)) if climate.hour()<12. else 0.
	var fog=humidity*morning*lerpf(.78,.5,smoothstep(8.,20.,degrees))+storm*(.29+.24*humidity+.32*share)
	fog=maxf(fog,climate.fog*lerpf(.62,.92,humidity)*lerpf(1.,.72,smoothstep(.1,.6,climate.sun)))*(1.-.85*climate.heat)
	if kind==climate.FLOOD:fog+=.16*severe
	mist=move_toward(mist,clampf(fog,0.,.96),dt*.05)
	var calm=1.-smoothstep(9.,30.,speed)
	var after=smoothstep(.3,.75,wetness)*(1.-smoothstep(.02,.12,storm))*smoothstep(2.,10.,degrees)*smoothstep(-.05,.1,climate.sun)
	steam=move_toward(steam,after*smoothstep(.2,.6,humidity),dt*.02)
	# From noon to noon it is one night.
	if floori(climate.time-.5)!=night:
		night=floori(climate.time-.5)
		share_=lerpf(.3,1.,climate.chance(61,night))
	var settled=share_*smoothstep(.2,.7,humidity+.15*wetness)*calm*(1.-smoothstep(.1,.42,climate.sun))*(1.-storm)*(1.-.6*climate.cloud)
	low=move_toward(low,maxf(settled*.85,steam*.7)*(1.-climate.heat),dt*.02)
	flow+=dt*Vector2(wind.x,.12)*(.45+3.2*gust)
	blind=move_toward(blind,severe*(.62+.38*pulse)*(.72+.28*share)*[1.,.8,.5,.75][kind],dt*.22)
	# A shower darkens the ground quickly. Clear dry air takes longer to dry it, frost longest.
	var drying=lerpf(.013,.005,humidity)*lerpf(.35,1.,smoothstep(0.,14.,degrees))*lerpf(.35,1.,smoothstep(-3.,0.,degrees))
	wetness=clampf(wetness+dt*(rain*.05-(1.-minf(1.,rain*3.))*drying),0.,1.)
	# Wet ground that freezes; salt and snow are for the tyres to judge.
	glaze=move_toward(glaze,wetness*smoothstep(.5,-2.5,degrees),dt*.02)
	dust=move_toward(dust,gale*(1.-smoothstep(.1,.45,wetness))*smoothstep(-2.,6.,degrees)*lerpf(1.,.45,humidity)*(.55+.45*pulse),dt*.3)
	swelter=smoothstep(29.,36.,degrees)*smoothstep(.3,.7,climate.sun)*(1.-climate.cloud)
	moist=clampf(.22+.5*humidity+.32*storm+.24*climate.fog+.2*mist-.018*(degrees-14.)*(1.-storm)-.12*gale,.12,1.)
	speed=(5.+18.*absf(breeze)+26.*gust)*lerpf(.8,1.2,open)
	sky.tick(dt,climate,rain,snowfall)

# Integrate displacement, not absolute coordinates multiplied by live zoom.
# At distant towns even a small zoom change would fling drops across the view.
# turn: how far the view is turned.
func follow(eye:Vector2,zoom:float,turn:=0.):
	if last_eye!=Vector2.INF:
		var delta=(eye-last_eye).rotated(turn)
		travel+=Vector2(delta.x,delta.y*.8)/maxf(zoom,1.)
	last_eye=eye
