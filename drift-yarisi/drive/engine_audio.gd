extends Node
# Engine, gearbox, brake and tyre sounds driven by the handling model.
# Every kind of car has an engine of its own: an idle loop and a running loop, both long
# recordings so the repeat is not heard. Pitch follows rpm and a low-pass filter opens with
# throttle, which carries the load instead of a harsher sample.
# "revs": how far this engine turns when the saloon turns once; "at": the rpm each loop was
# taken at; "bend": how closely pitch follows; "dull","open": filter at rest and flat out;
# "loud": level; "whine": gears that sing in reverse; "squeak": how often the brakes do.
const VOICES:={
	"coupe":{"idle":preload("res://art/engine_idle.ogg"),"drive":preload("res://art/engine_drive.ogg"),
		"revs":1.,"at":[800.,2000.],"bend":.62,"dull":700.,"open":2300.,"loud":1.,"whine":.8,"squeak":.25,"heavy":1.},
	"pickup":{"idle":preload("res://art/pickup_idle.ogg"),"drive":preload("res://art/pickup_drive.ogg"),
		"revs":.8,"at":[900.,1750.],"bend":.7,"dull":520.,"open":1900.,"loud":1.12,"whine":1.2,"squeak":.5,"heavy":.88},
	"van":{"idle":preload("res://art/van_idle.ogg"),"drive":preload("res://art/van_drive.ogg"),
		"revs":.66,"at":[880.,1900.],"bend":.75,"dull":1150.,"open":2100.,"loud":.95,"whine":1.35,"squeak":.75,"heavy":.8}}
const SHOTS:={"gear0":preload("res://art/gear0.ogg"),"gear1":preload("res://art/gear1.ogg"),"gear2":preload("res://art/gear2.ogg"),
	"handbrake":preload("res://art/handbrake.ogg"),"squeak":preload("res://art/brake_squeak.ogg"),"off":preload("res://art/engine_off.ogg"),"stalk":preload("res://art/stalk.ogg")}
# The relay of the turn signals, closing and opening.
const RELAY:=[preload("res://art/relay_tock.ogg"),preload("res://art/relay_tick.ogg")]
# Per ground kind (sand, dirt, gravel, paving, grass): rolling level and pitch.
const ROLL_GAIN=[.62,.8,1.,.22,.42,.55]
const ROLL_PITCH=[.68,.84,1.,1.18,.78,.62]
var loops={}
var roll:AudioStreamPlayer
var squeal:AudioStreamPlayer
var whine:AudioStreamPlayer
var rub:AudioStreamPlayer
var shots:=[]
var clicker:AudioStreamPlayer
# What was heard last, for the checks.
var said:=[]
var kind:="coupe"
var pedal:=0.
var pulled:=false
# Until the next change of gear may be heard.
var lever:=0.
var astern:=false
# Fastest since it last stood, and the wait until the brakes may squeak again.
var pace:=0.
var quiet:=0.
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
	loops={"idle":make(VOICES.coupe.idle,"KiyiEngine"),"drive":make(VOICES.coupe.drive,"KiyiEngine")}
	roll=make(preload("res://art/tyre_gravel.ogg"))
	squeal=make(preload("res://art/tyre_squeal.ogg"))
	whine=make(preload("res://art/gear_whine.ogg"),"KiyiEngine")
	rub=make(preload("res://art/brake_rub.ogg"))
	for i in 2:
		var p=AudioStreamPlayer.new()
		add_child(p)
		shots.append(p)
	clicker=AudioStreamPlayer.new()
	add_child(clicker)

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
	return loops.values()+[roll,squeal,whine,rub]

# The engine under the bonnet changes with the car.
func become(what:String):
	if what==kind or not VOICES.has(what):return
	kind=what
	for key in loops:
		loops[key].stream=VOICES[kind][key]
		if live:loops[key].play()

func once(key:String,gain:float,rate:=1.):
	said.append(key)
	if said.size()>12:said.pop_front()
	if not live:return
	var p=shots[0] if not shots[0].playing else shots[1]
	p.stream=SHOTS[key]
	p.volume_db=linear_to_db(maxf(gain,.00001))
	p.pitch_scale=rate*randf_range(.95,1.05)
	p.play()

func relay(closing:bool):
	said.append("tick" if closing else "tock")
	if said.size()>12:said.pop_front()
	if not live:return
	clicker.stream=RELAY[int(closing)]
	# It is always the same relay, but no two strokes are quite alike.
	clicker.volume_db=linear_to_db(.3*randf_range(.92,1.05)*(.85 if kind=="van" else 1.))
	clicker.pitch_scale={"coupe":1.,"pickup":.9,"van":.84}.get(kind,1.)*randf_range(.99,1.01)
	clicker.play()

func silence():
	for p in loops.values()+[roll,squeal,whine,rub]:p.volume_db=-80.
	throttle=0.
	pace=0.

func stop():
	for p in players():p.stop()

func set_gain(p:AudioStreamPlayer,gain:float):
	level[p]=gain
	p.volume_db=linear_to_db(maxf(gain,.00001))

func tick(dt:float,sim,gas:float,on_foot:bool,hand:=false):
	if on_foot:
		silence()
		return
	become(sim.kind)
	var its=VOICES[kind]
	var rpm=sim.rpm*its.revs+(1.-its.revs)*minf(sim.rpm,sim.IDLE)
	var pushing=clampf(gas,0.,1.)*sim.contact*(0. if sim.shift_timer>.04 and sim.shifted!=-1 else 1.)
	throttle=lerpf(throttle,pushing,1.-exp(-dt*(9. if pushing>throttle else 5.)))
	var idle=1.-smoothstep(950.,1600.,rpm)
	var master=(0. if sim.power<=0. else 1.)*its.loud*(.14+.14*throttle+.07*sim.rpm/sim.REDLINE)*(.6 if sim.misfire else 1.)
	set_gain(loops["idle"],master*sqrt(idle))
	set_gain(loops["drive"],master*sqrt(1.-idle))
	# A damaged engine wavers.
	var rough=1.+sim.engine*.02*sin(sim.elapsed*23.)*sin(sim.elapsed*4.1)
	loops["idle"].pitch_scale=clampf(pow(rpm/its.at[0],.6),.82,1.5)*rough
	loops["drive"].pitch_scale=clampf(pow(rpm/its.at[1],its.bend),.62,2.05)*rough
	filter.cutoff_hz=lerpf(filter.cutoff_hz,its.dull+its.open*throttle+.4*rpm,1.-exp(-dt*8.))
	var speed=sim.v.length()
	works(dt,sim,gas,hand,its,speed)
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

# Gears and brakes.
func works(dt:float,sim,gas:float,hand:bool,its:Dictionary,speed:float):
	var u=sim.v.dot(Vector2.UP.rotated(sim.yaw))
	var held=sim.contact
	# Straight cut teeth: reverse sings, and the lowest gear hums a little under load.
	var back=smoothstep(.3,2.5,-u)
	set_gain(whine,(.14*back+.035*throttle*float(sim.gear==0)*smoothstep(.8,4.,u)*(1.-smoothstep(7.,11.,u)))*its.whine)
	whine.pitch_scale=clampf((.42+absf(u)*.14)*its.heavy,.3,2.4)
	lever=maxf(0.,lever-dt)
	if sim.shifted!=0 and sim.power>0. and lever<=0.:
		lever=.7
		once("gear%d"%(randi()%3),.16 if sim.shifted>0 else .11,its.heavy)
	var now=u<-.35 if absf(u)>.35 else astern
	if now!=astern:
		astern=now
		once("gear%d"%(randi()%3),.3,its.heavy*.9)
	# The pedal pushes against the way it rolls.
	var press=clampf(-gas*signf(u),0.,1.)*float(absf(u)>.4)
	pedal=lerpf(pedal,press,1.-exp(-dt*10.))
	set_gain(rub,.3*pedal*smoothstep(.4,5.,speed)*(1.-.4*sim.frost)*held)
	rub.pitch_scale=clampf((.6+speed*.035)*its.heavy,.5,1.6)
	if hand and not pulled:once("handbrake",.2,its.heavy)
	pulled=hand
	# Worn pads squeak in the last metre before it stands.
	quiet=maxf(0.,quiet-dt)
	pace=maxf(pace-dt*2.5,speed)
	if speed<1.8 and pace>3.5 and quiet<=0. and (pedal>.35 or hand):
		quiet=2.5
		pace=0.
		if randf()<its.squeak:once("squeak",.17,its.heavy*1.1)

# The key turned back: it shudders to a stand.
func shut():
	once("off",.55,VOICES[kind].heavy)
