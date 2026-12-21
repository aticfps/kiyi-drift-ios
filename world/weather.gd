extends RefCounted
# Snow storms come and go. While it snows, fresh snow builds up: the snow line creeps
# down the valley (land.gd snow, fresh), tyre ruts fill in and the car gets a white coat.
# When it stops the fresh snow melts back, slowly in winter.
var rng=RandomNumberGenerator.new()
var storm:=0.
var target:=0.
var timer:=30.
var fresh:=0.
var clock:=0.
var wind:=Vector2(.3,0.)

# Rain and snow share a front. The local snow fraction comes from the same
# elevation and temperature band as the existing tyre and snowfall model.
var rain:=0.
var wetness:=0.
var mist:=0.
var gust:=0.
var drift:=0.
var travel:=Vector2.ZERO
var last_eye:=Vector2.INF
var lightning:=0.
var thunder_due:=-1.
var strike_in:=9.
var thunder_rng=RandomNumberGenerator.new()

func _init():
	rng.seed=5213
	thunder_rng.seed=7477

func reset(snowing:bool):
	last_eye=Vector2.INF
	travel=Vector2.ZERO
	rain=0.
	wetness=0.
	mist=0.
	gust=0.
	lightning=0.
	thunder_due=-1.
	strike_in=thunder_rng.randf_range(6.,13.)
	fresh=0.
	storm=.85 if snowing else 0.
	target=storm
	timer=rng.randf_range(90.,150.) if snowing else rng.randf_range(25.,60.)

func tick(dt:float,winter:float):
	clock+=dt
	timer-=dt
	if timer<=0.:
		if target>0.:
			target=0.
			timer=rng.randf_range(45.,100.)*(1.-.4*winter)
		else:
			target=rng.randf_range(.55,1.)*lerpf(.8,1.,winter)
			timer=rng.randf_range(70.,150.)
	storm=move_toward(storm,target,dt/12.)
	if storm>.05:fresh=minf(1.,fresh+dt*storm/110.)
	else:fresh=maxf(0.,fresh-dt*lerpf(1./90.,1./600.,winter))
	# Gusts swing the drift slowly from side to side.
	wind=Vector2(.35+.55*sin(clock*.047)+.25*sin(clock*.13),0.)*(.6+.4*storm)

func local_air(dt:float,snow_fraction:float,humidity:float,cycle:float)->bool:
	rain=storm*(1.-snow_fraction)
	var dawn=1.-smoothstep(.015,.155,minf(cycle,1.-cycle))
	var fog=humidity*dawn*.78+storm*(.29+.24*humidity+.32*snow_fraction)
	mist=move_toward(mist,clampf(fog,0.,.96),dt*.108)
	# A shower darkens the ground quickly. Clear dry air takes longer to dry it.
	wetness=clampf(wetness+dt*(rain*.11-(1.-rain)*lerpf(.023,.008,humidity)),0.,1.)
	gust=storm*(.72+.21*sin(clock*.83)+.07*sin(clock*2.4))
	drift+=dt*wind.x*(1.+gust*2.6)
	lightning=move_toward(lightning,0.,dt*2.3)
	if thunder_due>=0.:
		thunder_due-=dt
		if thunder_due<=0.:
			thunder_due=-1.
			return true
	if rain>.59:
		strike_in-=dt
		if strike_in<=0.:
			lightning=.63
			strike_in=thunder_rng.randf_range(19.,42.)
			thunder_due=thunder_rng.randf_range(1.3,4.8)
	return false

# Integrate displacement, not absolute coordinates multiplied by live zoom.
# At distant towns even a small zoom change would fling drops across the view.
func follow(eye:Vector2,zoom:float):
	if last_eye!=Vector2.INF:
		var delta=eye-last_eye
		travel+=Vector2(delta.x,delta.y*.8)/maxf(zoom,1.)
	last_eye=eye
