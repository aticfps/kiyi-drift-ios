extends Node
# Engine, tyre, gear and exhaust sounds driven by the handling model.
# Engine loops were cut from one recording at steady revs; each is pitched from its own rpm.
const IDLE_LOOP=preload("res://art/engine_idle.ogg")
const CRUISE_LOOP=preload("res://art/engine_cruise.ogg")
const LOAD_LOOP=preload("res://art/engine_load.ogg")
const HIGH_LOOP=preload("res://art/engine_high.ogg")
const LOOP_RPM={"idle":810.,"cruise":2460.,"load":3550.,"high":6800.}
# Per ground kind (sand, dirt, gravel, paving, grass): rolling level and pitch.
const ROLL_GAIN=[.62,.8,1.,.22,.42]
const ROLL_PITCH=[.68,.84,1.,1.18,.78]
var loops={}
var roll:AudioStreamPlayer
var squeal:AudioStreamPlayer
var crickets:AudioStreamPlayer
var shots=[]
var throttle:=0.
var dip:=0.
var surface:=[1.,0.,0.,0.,0.]
var live:=false
var level:={}

func _ready():
	live=DisplayServer.get_name()!="headless"
	loops={"idle":make(IDLE_LOOP),"cruise":make(CRUISE_LOOP),"load":make(LOAD_LOOP),"high":make(HIGH_LOOP)}
	roll=make(preload("res://art/tyre_gravel.ogg"))
	squeal=make(preload("res://art/tyre_squeal.ogg"))
	crickets=make(preload("res://art/night_crickets.ogg"))
	for i in 3:
		var one=AudioStreamPlayer.new()
		add_child(one)
		shots.append(one)

func make(stream)->AudioStreamPlayer:
	var p=AudioStreamPlayer.new()
	p.stream=stream
	p.volume_db=-80.
	add_child(p)
	if live:p.play()
	return p

func players()->Array:
	return loops.values()+[roll,squeal,crickets]

func silence():
	for p in loops.values()+[roll,squeal]:p.volume_db=-80.
	throttle=0.

func stop():
	for p in players()+shots:p.stop()

func shot(stream,gain:float,rate:float):
	if not live:return
	var free=shots[0]
	for s in shots:
		if not s.playing:
			free=s
			break
	free.stream=stream
	free.volume_db=linear_to_db(gain)
	free.pitch_scale=rate
	free.play()

func set_gain(p:AudioStreamPlayer,gain:float):
	level[p]=gain
	p.volume_db=linear_to_db(maxf(gain,.00001))

func tick(dt:float,sim,gas:float,night:float,on_foot:bool):
	set_gain(crickets,.36*night)
	if on_foot:
		silence()
		return
	var rpm=sim.rpm
	# On load the intake roars; lifting off leaves the smoother overrun note.
	var pushing=clampf(gas,0.,1.)*sim.contact*(0. if sim.shift_timer>.04 and sim.shifted!=-1 else 1.)
	throttle=lerpf(throttle,pushing,1.-exp(-dt*(14. if pushing>throttle else 7.)))
	if sim.shifted>0:
		shot(preload("res://art/gear_shift.ogg"),.3,randf_range(.94,1.06))
		dip=1.
	if sim.lift_pop:
		shot(preload("res://art/exhaust_pop.ogg"),.55,randf_range(.85,1.15))
	dip=move_toward(dip,0.,dt*7.)
	var idle=1.-smoothstep(1000.,1900.,rpm)
	var high=smoothstep(4300.,6100.,rpm)
	var mid=maxf(0.,1.-idle-high)
	var weights={"idle":idle,"cruise":mid*(1.-throttle),"load":mid*throttle,"high":high*(.55+.45*throttle)}
	var master=(.34+.3*throttle+.12*rpm/sim.REDLINE)*(1.-.45*dip)*(.5 if sim.misfire else 1.)
	# A damaged engine wavers.
	var rough=1.+sim.engine*.035*sin(sim.elapsed*37.)*sin(sim.elapsed*5.3)
	for key in loops:
		var p=loops[key]
		set_gain(p,master*sqrt(weights[key]))
		p.pitch_scale=clampf(rpm/LOOP_RPM[key]*rough,.45,2.4)
	var speed=sim.v.length()
	var k=1.-exp(-dt*5.)
	for i in 5:surface[i]=lerpf(surface[i],1. if i==sim.ground_kind else 0.,k)
	var gain=0.
	var pitch=0.
	for i in 5:
		gain+=surface[i]*ROLL_GAIN[i]
		pitch+=surface[i]*ROLL_PITCH[i]
	# Snow muffles the gravel crunch; sliding scrubs louder than rolling.
	gain*=1.-.45*sim.frost
	pitch*=1.-.22*sim.frost
	var scrub=sim.slip*(1.-surface[3])
	set_gain(roll,clampf((speed*.018+scrub*.34+sim.wet*speed*.012)*gain,0.,.7)*sim.contact)
	roll.pitch_scale=clampf(pitch*(.82+speed*.014+sim.slip*.18+sim.wet*.4),.4,2.)
	# Only a hard surface squeals.
	var hard=surface[3]*(1.-sim.frost)
	set_gain(squeal,.42*hard*smoothstep(.22,.62,sim.slip)*smoothstep(3.,9.,speed)*sim.contact)
	squeal.pitch_scale=.9+.2*sim.slip
