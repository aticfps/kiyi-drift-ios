extends RefCounted
# How the body of a car stands on its four wheels: a spring, a damper and a rubber stop at
# each, the weight high above them. Everything for one kilogram of car, metres and seconds.
# drive/handling.gd steps it and takes the load of each wheel for the grip; drive/coupe.gd
# only shows it. Wheels in the order used everywhere: front left, rear left, front right,
# rear right.
const L=preload("res://world/land.gd")
const Surface=preload("res://world/surface.gd")
const Flyover=preload("res://world/flyover.gd")
const G:=9.81
# How far a wheel goes up into its arch, where the rubber stop begins, and how far it hangs.
const UP:=.1
const STOP:=.055
const DOWN:=.13
# How fast a wheel can go up over something: a round tyre of this size rolls up it, so that
# depends on how fast it goes. Anything steeper stops the car, it does not throw it.
const CLIMB:=.62
const CLIMB_LEAST:=.8
# What the rubber stop gives back of what it took.
const GIVE_BACK:=.4
# How much of the blow of an edge the tyre takes when the spring has no way left.
const TYRE:=.7
# How far it leans over from the ground before it is held back.
const LEAN:=.3

# What it does once it has left its wheels.
var spill=preload("res://drive/tumble.gd").new()
var wheels:=[Vector2.ZERO,Vector2.ZERO,Vector2.ZERO,Vector2.ZERO]
var share:=[.25,.25,.25,.25]
var stiff:=114.
var damp:=8.
var tall:=.5
var pitch_mass:=2.
var roll_mass:=.45
# Height of the body over the sea as if the wheels hung at rest, nose up, right side up.
var y:=0.
var rise:=0.
var tilt:=0.
var tilt_rate:=0.
var roll:=0.
var roll_rate:=0.
# Under each wheel: the ground, what lies on it, the spring's travel (up is positive), how
# much of its share of the weight it carries.
var ground:=[0.,0.,0.,0.]
var bumps:=[0.,0.,0.,0.]
var travel:=[0.,0.,0.,0.]
var load:=[1.,1.,1.,1.]
# How much lower a wheel stands on a flat tyre or in snow.
var low:=[0.,0.,0.,0.]
# A step met this time: which wheel, how high, or -1.
var kicked:=-1
var kick:=0.
var clear:=0.
var bumped=[0.,0.,0.,0.]
var last=[0.,0.,0.,0.]
var fresh:=true
# Put down just now: if it is moving already, it moves along the ground.
var young:=true
# The fall of the ground under the wheels, as L.slope() has it.
var fall:=Vector2.ZERO

func _init():
	fit(preload("res://drive/makes.gd").KINDS.coupe)

func fit(m:Dictionary):
	wheels=[Vector2(-m.track,-m.fore),Vector2(-m.track,m.aft),Vector2(m.track,-m.fore),Vector2(m.track,m.aft)]
	var base=m.fore+m.aft
	share=[m.aft/base*.5,m.fore/base*.5,m.aft/base*.5,m.fore/base*.5]
	var w=TAU*m.bounce
	stiff=w*w
	damp=2.*m.damper*w
	tall=m.cg
	pitch_mass=m.fore*m.aft*.92
	roll_mass=m.track*m.track*.62
	spill.fit(m)

# At rest on the ground as it is, or on a deck that lies no higher than this.
func settle(p:Vector2,yaw:float,from:=-INF):
	var mean=0.
	for i in 4:
		ground[i]=Flyover.y(p+wheels[i].rotated(yaw),from)-low[i]
		bumps[i]=0.
		last[i]=ground[i]
		mean+=ground[i]*.25
	y=mean
	rise=0.
	tilt_rate=0.
	roll_rate=0.
	tilt=atan((ground[0]+ground[2]-ground[1]-ground[3])/(2.*(wheels[1].y-wheels[0].y)))
	roll=atan((ground[2]+ground[3]-ground[0]-ground[1])/(4.*wheels[2].x))
	for i in 4:
		travel[i]=clampf(ground[i]-over(i),-DOWN,UP)
		load[i]=1.
	spill.clear()
	fresh=false
	young=true
	clear=0.
	kicked=-1

# Where the body holds wheel i, as high as it would stand at rest.
func over(i:int)->float:
	return y-wheels[i].y*sin(tilt)+wheels[i].x*sin(roll)

# acc: along the car and to its right, from the tyres. wobble: how far flat tyres throw it.
func step(dt:float,p:Vector2,yaw:float,speed:float,acc:Vector2,wobble:=0.):
	if fresh:settle(p,yaw)
	if young and rise==0.:rise=speed*sin(tilt)
	young=false
	kicked=-1
	kick=0.
	var plain=[0.,0.,0.,0.]
	for i in 4:
		var at=p+wheels[i].rotated(yaw)
		var deck=Flyover.top(at,y+Flyover.STEP_UP)
		var road=L.road_at(at) if deck==-INF else Flyover.paved_
		plain[i]=L.y(at,road) if deck==-INF else deck
		var bump=Surface.bump(at,road)
		if bump-bumps[i]>.05 and bump-bumps[i]>kick:
			kicked=i
			kick=bump-bumps[i]
		# A round tyre rolls up a step and down into a hole, it does not jump.
		var before=bumps[i]
		bumps[i]=move_toward(before,bump,(.38*absf(speed)+.25)*dt)
		bumped[i]=bumps[i]-before
		ground[i]=plain[i]+bumps[i]-low[i]*(1.-.45*wobble)
	var f=Vector2.UP.rotated(yaw)
	var r=Vector2.RIGHT.rotated(yaw)
	fall=f*((plain[0]+plain[2]-plain[1]-plain[3])*.5/(wheels[1].y-wheels[0].y))+r*((plain[2]+plain[3]-plain[0]-plain[1])*.25/wheels[2].x)
	var h=dt*.5
	var most=CLIMB*absf(speed)+CLIMB_LEAST
	var mean_load=[0.,0.,0.,0.]
	for half in 2:
		var lift=-G
		var nose=acc.x*tall
		# Tyres let go a little before the car would tip over.
		var hold=.86*G*wheels[2].x
		var side=clampf(acc.y*tall,-hold,hold)
		for i in 4:
			var g=lerpf(last[i],ground[i],.5+.5*half)
			var c=g-over(i)
			# The ground's own speed under the wheel against the body's.
			var rate=minf((ground[i]-last[i])/dt,most)-(rise-wheels[i].y*tilt_rate+wheels[i].x*roll_rate)
			var force=0.
			if c>-DOWN:
				force=share[i]*(G+stiff*minf(c,UP)+damp*rate*(1.25 if rate<0. else .8))
				if c>STOP:force+=share[i]*(stiff*9.*(minf(c,UP)-STOP)*(1. if rate>0. else GIVE_BACK)+damp*1.6*maxf(rate,0.))
				force=maxf(force,0.)
			mean_load[i]+=force*.5
			lift+=force
			nose-=force*wheels[i].y
			side+=force*wheels[i].x
		rise+=lift*h
		tilt_rate+=nose/pitch_mass*h
		roll_rate+=side/roll_mass*h
		y+=rise*h
		tilt+=tilt_rate*h
		roll+=roll_rate*h
	# Metal on metal: the body goes up with the wheel, whatever the spring says.
	for round_ in 3:
		var worst=-1
		var much=UP
		for i in 4:
			var c=ground[i]-over(i)
			if c>much:
				much=c
				worst=i
		if worst<0:break
		var e=much-UP
		var w=wheels[worst]
		var give=1.+w.y*w.y/pitch_mass+w.x*w.x/roll_mass
		y+=e/give
		tilt-=e/give*w.y/pitch_mass
		roll+=e/give*w.x/roll_mass
		var rate=minf((ground[worst]-last[worst])/dt,most)-(rise-w.y*tilt_rate+w.x*roll_rate)
		# What the edge of a kerb adds to the slope the tyre has taken in the most part itself.
		rate-=minf(maxf(rate,0.),maxf(bumped[worst],0.)/dt*TYRE)
		if rate>0.:
			rise+=rate/give
			tilt_rate-=rate/give*w.y/pitch_mass
			roll_rate+=rate/give*w.x/roll_mass
	# A little way over it comes back; what takes it farther is in tip().
	var lean=roll-atan((ground[2]+ground[3]-ground[0]-ground[1])/(4.*wheels[2].x))
	if absf(lean)>LEAN:
		if lean*roll_rate>0.:roll_rate*=exp(-14.*dt)
		roll_rate-=signf(lean)*(absf(lean)-LEAN)*55.*dt
	tilt=clampf(tilt,-1.1,1.1)
	roll=clampf(roll,-1.1,1.1)
	clear=9.
	for i in 4:
		var c=ground[i]-over(i)
		clear=minf(clear,-c-DOWN)
		travel[i]=clampf(c,-DOWN,UP)
		load[i]=mean_load[i]/(share[i]*G)
		last[i]=ground[i]
	clear=maxf(clear,0.)

# Turned over the wheels of one side this fast: over it goes, or it only heaves and drops
# back. True when it goes.
func tip(spin:float)->bool:
	if spill.over():return false
	var lean=(roll-atan((ground[2]+ground[3]-ground[0]-ground[1])/(4.*wheels[2].x)))*signf(spin)
	if absf(spin)+maxf(0.,roll_rate*signf(spin))*.4<spill.needed(lean):
		if absf(spin)>.5:roll_rate+=spin*.55
		return false
	return true

# Back from its side or roof onto the wheels.
func land(p:Vector2,yaw:float):
	var lean=wrapf(spill.roll,-PI,PI)
	var spin=spill.rate
	var up=spill.rise
	var at=spill.high-cos(lean)*tall
	settle(p,yaw,at+Flyover.STEP_UP)
	roll=lean
	roll_rate=clampf(spin,-2.,2.)
	rise=clampf(up,-2.,2.)
	y=clampf(at,y-UP*.8,y+.3)

# How much of the weight is on the ground at all.
func held()->float:
	var all=0.
	for i in 4:all+=load[i]*share[i]
	return all
