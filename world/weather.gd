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
	gust=0.
	blind=0.
	shove=Vector2.ZERO
	sky.clear()
	if climate!=null and climate.storm>.1:
		wetness=climate.storm*(1.-climate.snow_share(climate.air))
		mist=.3*climate.storm

# chill and humidity describe the place.
func tick(dt:float,climate,chill:float,humidity:float):
	clock+=dt
	storm=climate.storm
	var severe=climate.severe
	var degrees=climate.air_at(chill)
	var share=climate.snow_share(degrees)
	rain=storm*(1.-share)
	snowfall=storm*share
	# Gusts come in pulses a driver can feel and answer.
	var pulse=smoothstep(-.25,.85,sin(clock*.71)*sin(clock*.29+1.)+.35*sin(clock*1.9))
	var blow=severe*(.42+.58*pulse)
	shove=climate.gale*blow
	gust=storm*(.72+.21*sin(clock*.83)+.07*sin(clock*2.4))+blow*1.25+climate.omen*(.25+.45*pulse)
	# Light wind swings from side to side; a storm wind keeps its direction.
	var breeze=(.35+.55*sin(clock*.047)+.25*sin(clock*.13))*(.6+.4*storm)
	wind=Vector2(lerpf(breeze,signf(climate.gale.x)*1.25,maxf(severe,climate.omen*.8)),0.)
	drift+=dt*wind.x*(1.+gust*2.6)
	# Morning fog where the air is damp, thickest in the cold half of the year.
	var morning=1.-smoothstep(.03,.34,absf(climate.sun-.06)) if climate.hour()<12. else 0.
	var fog=humidity*morning*lerpf(.78,.5,smoothstep(8.,20.,degrees))+storm*(.29+.24*humidity+.32*share)
	mist=move_toward(mist,clampf(fog,0.,.96),dt*.05)
	blind=move_toward(blind,severe*(.62+.38*pulse)*(.72+.28*share),dt*.22)
	# A shower darkens the ground quickly. Clear dry air takes longer to dry it, frost longest.
	var drying=lerpf(.013,.005,humidity)*lerpf(.35,1.,smoothstep(0.,14.,degrees))
	wetness=clampf(wetness+dt*(rain*.05-(1.-minf(1.,rain*3.))*drying),0.,1.)
	sky.tick(dt,climate,rain,snowfall)

# Integrate displacement, not absolute coordinates multiplied by live zoom.
# At distant towns even a small zoom change would fling drops across the view.
# turn: how far the view is turned.
func follow(eye:Vector2,zoom:float,turn:=0.):
	if last_eye!=Vector2.INF:
		var delta=(eye-last_eye).rotated(turn)
		travel+=Vector2(delta.x,delta.y*.8)/maxf(zoom,1.)
	last_eye=eye
