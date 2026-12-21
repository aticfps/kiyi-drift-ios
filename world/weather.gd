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

func _init():
	rng.seed=5213

func reset(snowing:bool):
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
