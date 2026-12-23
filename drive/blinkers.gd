extends RefCounted
# Turn signals and hazard lights. A relay closes and opens the circuit ninety times a minute,
# as the rules for cars ask (60 to 120); the filaments need a moment to glow and to die down.
# With a bulb gone on that side the relay hurries, which is how a driver learns of it.
# The signal goes out by itself once the turn is over: the ring on the steering column does
# that when the wheel comes back. Its light is laid over the land by drive/lights.gd.
const PERIOD:=60./90.
const HURRIED:=.45
const SHARE:=.5
# How fast a 21 watt filament comes up and dies away, seconds.
const RISE:=.062
const FALL:=.05
const AMBER:=Vector3(1.,.5,.07)

# -1 left, 0 none, 1 right.
var turn:=0
var hazard:=false
# Front left, front right, rear left, rear right: 0..1 as they glow, -1 a broken glass.
var glow:=Vector4.ZERO
var closed:=false
var phase:=0.
# What the relay did just now, for the ear: "", "tick" or "tock".
var heard:=""
var _yaw:=0.
var _turned:=0.
var _most:=0.
var _calm:=0.
var _way:=0.
var _from:=Vector2.ZERO

func reset():
	turn=0
	hazard=false
	glow=Vector4.ZERO
	closed=false
	phase=0.
	heard=""

func on()->bool:return hazard or turn!=0

# Its share of what the headlights take from the battery.
func drain()->float:return .4 if hazard else (.2 if turn!=0 else 0.)

# The stalk: the same side again puts it back.
func stalk(side:int,sim):
	turn=0 if turn==side else side
	_begin(sim)

func warn():
	hazard=not hazard
	phase=0.
	closed=false

func _begin(sim):
	if not hazard:
		phase=0.
		closed=false
	_yaw=sim.yaw
	_from=sim.p
	_turned=0.
	_most=0.
	_calm=0.
	_way=0.

func side_lit(i:int)->bool:
	return hazard or turn!=0 and (i%2==0)==(turn<0)

# current: what the battery gives, 0..1. key: the ignition is on; hazards work without it.
func tick(dt:float,sim,current:float,key:bool,driven:bool):
	heard=""
	if turn!=0:
		if not driven or not key:turn=0
		elif dt>0.:follow(dt,sim)
	var alive=[sim.lamps[0]>.25,sim.lamps[1]>.25,sim.tails[0]>.25,sim.tails[1]>.25]
	var lit=false
	if on() and current>.02:
		var hurt=not hazard and not (alive[0] and alive[2] if turn<0 else alive[1] and alive[3])
		phase+=dt/(PERIOD*(HURRIED if hurt else 1.)*lerpf(1.35,1.,current))
		phase=fmod(phase,1.)
		lit=phase<SHARE
	if lit!=closed:
		closed=lit
		# Without current nothing moves the relay any more.
		heard=("tick" if lit else "tock") if current>.02 else ""
	for i in 4:
		if not alive[i]:
			glow[i]=-1.
			continue
		var goal=current if lit and side_lit(i) else 0.
		var had=maxf(glow[i],0.)
		glow[i]=lerpf(had,goal,1.-exp(-dt/(RISE if goal>had else FALL)))
		if glow[i]<.002:glow[i]=0.

# Notices when the turn it was set for has been made.
func follow(dt:float,sim):
	var step=wrapf(sim.yaw-_yaw,-PI,PI)
	_yaw=sim.yaw
	_turned+=step*turn
	_most=maxf(_most,_turned)
	_way+=sim.p.distance_to(_from)
	_from=sim.p
	var steady=absf(step)/dt<.16 and absf(sim.steering)<.2
	_calm=_calm+dt if steady else 0.
	if sim.v.length()<.6:return
	# Round a corner; or out to the next lane and straight again; or simply forgotten.
	if _most>.55 and _calm>.3 or _most>.07 and _turned<_most*.45 and _calm>.7 or _way>420.:turn=0
