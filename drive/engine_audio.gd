extends Node
# Engine, tyre and night sounds driven by the handling model.
# The engine is a saloon: an idle loop and a running loop, both long recordings so the
# repeat is not heard. Pitch follows rpm gently and a low-pass filter opens with throttle,
# which carries the load instead of a harsher sample.
const IDLE_LOOP=preload("res://art/engine_idle.ogg")
const DRIVE_LOOP=preload("res://art/engine_drive.ogg")
# rpm at which each loop plays at its recorded pitch.
const LOOP_RPM={"idle":800.,"drive":2000.}
# Per ground kind (sand, dirt, gravel, paving, grass): rolling level and pitch.
const ROLL_GAIN=[.62,.8,1.,.22,.42,.55]
const ROLL_PITCH=[.68,.84,1.,1.18,.78,.62]
var loops={}
var roll:AudioStreamPlayer
var squeal:AudioStreamPlayer
var crickets:AudioStreamPlayer
var throttle:=0.
var surface:=[1.,0.,0.,0.,0.,0.]
var live:=false
var level:={}
var bus:=-1
var filter:AudioEffectLowPassFilter

func _ready():
	live=DisplayServer.get_name()!="headless"
	bus=AudioServer.bus_count
	AudioServer.add_bus()
	AudioServer.set_bus_name(bus,"KiyiEngine")
	filter=AudioEffectLowPassFilter.new()
	filter.cutoff_hz=900.
	AudioServer.add_bus_effect(bus,filter)
	loops={"idle":make(IDLE_LOOP,"KiyiEngine"),"drive":make(DRIVE_LOOP,"KiyiEngine")}
	roll=make(preload("res://art/tyre_gravel.ogg"))
	squeal=make(preload("res://art/tyre_squeal.ogg"))
	crickets=make(preload("res://art/night_crickets.ogg"))

func _exit_tree():
	if bus>=0 and AudioServer.get_bus_index("KiyiEngine")==bus:AudioServer.remove_bus(bus)

func make(stream,target:="Master")->AudioStreamPlayer:
	var p=AudioStreamPlayer.new()
	p.stream=stream
	p.volume_db=-80.
	p.bus=target
	add_child(p)
	if live:p.play()
	return p

func players()->Array:
	return loops.values()+[roll,squeal,crickets]

func silence():
	for p in loops.values()+[roll,squeal]:p.volume_db=-80.
	throttle=0.

func stop():
	for p in players():p.stop()

func set_gain(p:AudioStreamPlayer,gain:float):
	level[p]=gain
	p.volume_db=linear_to_db(maxf(gain,.00001))

func tick(dt:float,sim,gas:float,night:float,on_foot:bool):
	set_gain(crickets,.36*night)
	if on_foot:
		silence()
		return
	var rpm=sim.rpm
	var pushing=clampf(gas,0.,1.)*sim.contact*(0. if sim.shift_timer>.04 and sim.shifted!=-1 else 1.)
	throttle=lerpf(throttle,pushing,1.-exp(-dt*(9. if pushing>throttle else 5.)))
	var idle=1.-smoothstep(950.,1600.,rpm)
	var master=(0. if sim.power<=0. else 1.)*(.15+.13*throttle+.05*rpm/sim.REDLINE)*(.6 if sim.misfire else 1.)
	set_gain(loops["idle"],master*sqrt(idle))
	set_gain(loops["drive"],master*sqrt(1.-idle))
	# A damaged engine wavers.
	var rough=sim.voice()+sim.engine*.02*sin(sim.elapsed*23.)*sin(sim.elapsed*4.1)
	loops["idle"].pitch_scale=clampf(pow(rpm/LOOP_RPM["idle"],.6),.9,1.5)*rough
	loops["drive"].pitch_scale=clampf(pow(rpm/LOOP_RPM["drive"],.55),.7,1.75)*rough
	filter.cutoff_hz=lerpf(filter.cutoff_hz,700.+2300.*throttle+.35*rpm,1.-exp(-dt*8.))
	var speed=sim.v.length()
	var k=1.-exp(-dt*5.)
	for i in 6:surface[i]=lerpf(surface[i],1. if i==sim.ground_kind else 0.,k)
	var gain=0.
	var pitch=0.
	for i in 6:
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
