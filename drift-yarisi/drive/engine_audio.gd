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
# Yeni arabaların motor aileleri (cars/engines.gd). Üç döngü: rölanti, orta ve yüksek devir;
# "at" her birinin alındığı devir. Perde gerçek devirle yürür.
const FAMILIES:={
	"i4":{"idle":preload("res://art/motor_i4_idle.ogg"),"drive":preload("res://art/motor_i4_low.ogg"),"high":preload("res://art/motor_i4_high.ogg"),"at":[900.,2600.,5800.],"loud":0.8,"dull":1500.,"open":5200.,"heavy":1.0,"revs":1.,"whine":.5,"squeak":.1},
	"i4s":{"idle":preload("res://art/motor_i4s_idle.ogg"),"drive":preload("res://art/motor_i4s_low.ogg"),"high":preload("res://art/motor_i4s_high.ogg"),"at":[880.,2300.,4800.],"loud":0.88,"dull":1000.,"open":3400.,"heavy":0.95,"revs":1.,"whine":.5,"squeak":.1},
	"i5t":{"idle":preload("res://art/motor_i5t_idle.ogg"),"drive":preload("res://art/motor_i5t_low.ogg"),"high":preload("res://art/motor_i5t_high.ogg"),"at":[920.,2500.,5400.],"loud":0.86,"dull":1200.,"open":4400.,"heavy":0.95,"revs":1.,"whine":.5,"squeak":.1},
	"i6t":{"idle":preload("res://art/motor_i6t_idle.ogg"),"drive":preload("res://art/motor_i6t_low.ogg"),"high":preload("res://art/motor_i6t_high.ogg"),"at":[800.,2500.,5300.],"loud":0.86,"dull":1100.,"open":4300.,"heavy":0.95,"revs":1.,"whine":.5,"squeak":.1},
	"flat6":{"idle":preload("res://art/motor_flat6_idle.ogg"),"drive":preload("res://art/motor_flat6_low.ogg"),"high":preload("res://art/motor_flat6_high.ogg"),"at":[920.,2600.,5700.],"loud":0.78,"dull":1500.,"open":6000.,"heavy":1.0,"revs":1.,"whine":.5,"squeak":.1},
	"rotary":{"idle":preload("res://art/motor_rotary_idle.ogg"),"drive":preload("res://art/motor_rotary_low.ogg"),"high":preload("res://art/motor_rotary_high.ogg"),"at":[980.,3000.,6600.],"loud":0.74,"dull":1700.,"open":6500.,"heavy":1.05,"revs":1.,"whine":.5,"squeak":.1},
	"v6tt":{"idle":preload("res://art/motor_v6tt_idle.ogg"),"drive":preload("res://art/motor_v6tt_low.ogg"),"high":preload("res://art/motor_v6tt_high.ogg"),"at":[800.,2500.,5300.],"loud":0.9,"dull":1100.,"open":4000.,"heavy":0.9,"revs":1.,"whine":.5,"squeak":.1},
	"v8":{"idle":preload("res://art/motor_v8_idle.ogg"),"drive":preload("res://art/motor_v8_low.ogg"),"high":preload("res://art/motor_v8_high.ogg"),"at":[760.,2000.,4300.],"loud":1.1,"dull":900.,"open":3200.,"heavy":0.85,"revs":1.,"whine":.5,"squeak":.1},
	"v8r":{"idle":preload("res://art/motor_v8r_idle.ogg"),"drive":preload("res://art/motor_v8r_low.ogg"),"high":preload("res://art/motor_v8r_high.ogg"),"at":[1150.,3000.,6700.],"loud":0.76,"dull":1700.,"open":6500.,"heavy":1.0,"revs":1.,"whine":2.2,"squeak":.1},
	"v10":{"idle":preload("res://art/motor_v10_idle.ogg"),"drive":preload("res://art/motor_v10_low.ogg"),"high":preload("res://art/motor_v10_high.ogg"),"at":[1000.,3000.,6800.],"loud":0.76,"dull":1600.,"open":6200.,"heavy":1.05,"revs":1.,"whine":.5,"squeak":.1},
	"i4t":{"idle":preload("res://art/motor_i4t_idle.ogg"),"drive":preload("res://art/motor_i4t_low.ogg"),"high":preload("res://art/motor_i4t_high.ogg"),"at":[870., 2500., 5400.],"loud":0.84,"dull":1200.,"open":4600.,"heavy":0.98,"revs":1.,"whine":0.5,"squeak":.1},
	"i6c":{"idle":preload("res://art/motor_i6c_idle.ogg"),"drive":preload("res://art/motor_i6c_low.ogg"),"high":preload("res://art/motor_i6c_high.ogg"),"at":[740., 2100., 4500.],"loud":0.9,"dull":950.,"open":3400.,"heavy":0.9,"revs":1.,"whine":0.5,"squeak":.1},
	"i6r":{"idle":preload("res://art/motor_i6r_idle.ogg"),"drive":preload("res://art/motor_i6r_low.ogg"),"high":preload("res://art/motor_i6r_high.ogg"),"at":[1200., 3100., 6900.],"loud":0.76,"dull":1800.,"open":6800.,"heavy":1.05,"revs":1.,"whine":1.6,"squeak":.1},
	"flat4a":{"idle":preload("res://art/motor_flat4a_idle.ogg"),"drive":preload("res://art/motor_flat4a_low.ogg"),"high":preload("res://art/motor_flat4a_high.ogg"),"at":[940., 2000., 4100.],"loud":0.8,"dull":1100.,"open":3600.,"heavy":1.08,"revs":1.,"whine":0.5,"squeak":.1},
	"flat4t":{"idle":preload("res://art/motor_flat4t_idle.ogg"),"drive":preload("res://art/motor_flat4t_low.ogg"),"high":preload("res://art/motor_flat4t_high.ogg"),"at":[870., 2600., 5600.],"loud":0.92,"dull":1050.,"open":4000.,"heavy":0.95,"revs":1.,"whine":0.5,"squeak":.1},
	"v6":{"idle":preload("res://art/motor_v6_idle.ogg"),"drive":preload("res://art/motor_v6_low.ogg"),"high":preload("res://art/motor_v6_high.ogg"),"at":[880., 2600., 5500.],"loud":0.82,"dull":1350.,"open":5200.,"heavy":1.0,"revs":1.,"whine":0.5,"squeak":.1},
	"v8t":{"idle":preload("res://art/motor_v8t_idle.ogg"),"drive":preload("res://art/motor_v8t_low.ogg"),"high":preload("res://art/motor_v8t_high.ogg"),"at":[700., 2200., 4900.],"loud":1.02,"dull":850.,"open":3200.,"heavy":0.85,"revs":1.,"whine":0.5,"squeak":.1},
	"v8s":{"idle":preload("res://art/motor_v8s_idle.ogg"),"drive":preload("res://art/motor_v8s_low.ogg"),"high":preload("res://art/motor_v8s_high.ogg"),"at":[870., 2300., 5000.],"loud":1.0,"dull":1100.,"open":4300.,"heavy":0.88,"revs":1.,"whine":0.5,"squeak":.1,"blow":1.},
	"i3t":{"idle":preload("res://art/motor_i3t_idle.ogg"),"drive":preload("res://art/motor_i3t_low.ogg"),"high":preload("res://art/motor_i3t_high.ogg"),"at":[900.,2700.,5700.],"loud":0.86,"dull":1150.,"open":4300.,"heavy":.98,"revs":1.,"whine":.5,"squeak":.1},
	"flat6t":{"idle":preload("res://art/motor_flat6t_idle.ogg"),"drive":preload("res://art/motor_flat6t_low.ogg"),"high":preload("res://art/motor_flat6t_high.ogg"),"at":[860.,2600.,5700.],"loud":0.88,"dull":1150.,"open":4500.,"heavy":.93,"revs":1.,"whine":.5,"squeak":.1},
	"rotary4":{"idle":preload("res://art/motor_rotary4_idle.ogg"),"drive":preload("res://art/motor_rotary4_low.ogg"),"high":preload("res://art/motor_rotary4_high.ogg"),"at":[1250.,3400.,7600.],"loud":0.7,"dull":1900.,"open":7200.,"heavy":1.08,"revs":1.,"whine":1.4,"squeak":.1},
	"v8f":{"idle":preload("res://art/motor_v8f_idle.ogg"),"drive":preload("res://art/motor_v8f_low.ogg"),"high":preload("res://art/motor_v8f_high.ogg"),"at":[950.,2900.,6400.],"loud":0.82,"dull":1350.,"open":5400.,"heavy":1.,"revs":1.,"whine":.5,"squeak":.1},
	"i6d":{"idle":preload("res://art/motor_i6d_idle.ogg"),"drive":preload("res://art/motor_i6d_low.ogg"),"high":preload("res://art/motor_i6d_high.ogg"),"at":[700.,1700.,3200.],"loud":1.02,"dull":1500.,"open":3000.,"heavy":.72,"revs":1.,"whine":1.3,"squeak":.6},
	"i4d":{"idle":preload("res://art/motor_i4d_idle.ogg"),"drive":preload("res://art/motor_i4d_low.ogg"),"high":preload("res://art/motor_i4d_high.ogg"),"at":[780.,1900.,3600.],"loud":.92,"dull":1700.,"open":3600.,"heavy":.82,"revs":1.,"whine":1.,"squeak":.5},
	"i3z":{"idle":preload("res://art/motor_i3z_idle.ogg"),"drive":preload("res://art/motor_i3z_low.ogg"),"high":preload("res://art/motor_i3z_high.ogg"),"at":[1000.,2500.,5000.],"loud":.8,"dull":1500.,"open":4600.,"heavy":1.08,"revs":1.,"whine":.6,"squeak":.2},
	"i8s":{"idle":preload("res://art/motor_i8s_idle.ogg"),"drive":preload("res://art/motor_i8s_low.ogg"),"high":preload("res://art/motor_i8s_high.ogg"),"at":[650.,1900.,4000.],"loud":.95,"dull":1000.,"open":3600.,"heavy":.86,"revs":1.,"whine":1.2,"squeak":.3,"blow":.8},
	"i4r":{"idle":preload("res://art/motor_i4r_idle.ogg"),"drive":preload("res://art/motor_i4r_low.ogg"),"high":preload("res://art/motor_i4r_high.ogg"),"at":[1100.,3300.,7400.],"loud":.74,"dull":1800.,"open":7000.,"heavy":1.08,"revs":1.,"whine":.9,"squeak":.1},
	"v8a":{"idle":preload("res://art/motor_v8a_idle.ogg"),"drive":preload("res://art/motor_v8a_low.ogg"),"high":preload("res://art/motor_v8a_high.ogg"),"at":[780.,2100.,4300.],"loud":.92,"dull":1150.,"open":4000.,"heavy":.95,"revs":1.,"whine":.6,"squeak":.1},
	"w16":{"idle":preload("res://art/motor_w16_idle.ogg"),"drive":preload("res://art/motor_w16_low.ogg"),"high":preload("res://art/motor_w16_high.ogg"),"at":[740.,2300.,5200.],"loud":1.02,"dull":950.,"open":3900.,"heavy":.84,"revs":1.,"whine":.6,"squeak":.1},
	"f12":{"idle":preload("res://art/motor_f12_idle.ogg"),"drive":preload("res://art/motor_f12_low.ogg"),"high":preload("res://art/motor_f12_high.ogg"),"at":[930.,2800.,6100.],"loud":.82,"dull":1400.,"open":5400.,"heavy":1.,"revs":1.,"whine":.6,"squeak":.1},
	"ev":{"idle":preload("res://art/motor_ev_idle.ogg"),"drive":preload("res://art/motor_ev_low.ogg"),"high":preload("res://art/motor_ev_high.ogg"),"at":[700.,4500.,10500.],"loud":.5,"dull":2600.,"open":6000.,"heavy":1.1,"revs":1.,"whine":0.,"squeak":.0},
	"v12":{"idle":preload("res://art/motor_v12_idle.ogg"),"drive":preload("res://art/motor_v12_low.ogg"),"high":preload("res://art/motor_v12_high.ogg"),"at":[880., 2900., 6500.],"loud":0.78,"dull":1450.,"open":6000.,"heavy":1.05,"revs":1.,"whine":0.5,"squeak":.1}}
const PLAIN:={"tune":1.,"eq":[0.,0.,0.,0.],"pop":1.}
const SHOTS:={"sigh":preload("res://art/turbo_sigh.ogg"),"pop0":preload("res://art/exhaust_pop0.ogg"),"pop1":preload("res://art/exhaust_pop1.ogg"),"pop2":preload("res://art/exhaust_pop2.ogg"),
	"gear0":preload("res://art/gear0.ogg"),"gear1":preload("res://art/gear1.ogg"),"gear2":preload("res://art/gear2.ogg"),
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
var whistle:AudioStreamPlayer
# O arabanın sesleri: eskilerde türün, yenilerde motor ailesinin.
var voice:Dictionary=VOICES.coupe
# Aynı aileden iki motoru ayıran egzoz: cars/list.gd "voice".
var throat:Dictionary=PLAIN
var tone:AudioEffectEQ6
var charge:=0.
var popped:=0.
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
	tone=AudioEffectEQ6.new()
	AudioServer.add_bus_effect(bus,tone)
	AudioServer.set_bus_effect_enabled(bus,1,false)
	loops={"idle":make(VOICES.coupe.idle,"KiyiEngine"),"drive":make(VOICES.coupe.drive,"KiyiEngine"),"high":make(FAMILIES.i4.high,"KiyiEngine")}
	whistle=make(preload("res://art/turbo_whistle.ogg"))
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
	return loops.values()+[roll,squeal,whine,rub,whistle]

# The engine under the bonnet changes with the car.
func become(what:String):
	if what==kind:return
	kind=what
	var m=preload("res://drive/makes.gd").kind(what)
	what=what.get_slice("#",0)
	voice=VOICES[what] if VOICES.has(what) else FAMILIES.get(m.get("engine",""),VOICES.coupe)
	throat=m.get("voice",PLAIN)
	for i in 4:tone.set_band_gain_db(i+1,throat.eq[i])
	AudioServer.set_bus_effect_enabled(bus,1,throat!=PLAIN)
	charge=0.
	for key in loops:
		if not voice.has(key):
			set_gain(loops[key],0.)
			continue
		loops[key].stream=voice[key]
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
	clicker.volume_db=linear_to_db(.3*randf_range(.92,1.05)*(.85 if kind.begins_with("van") else 1.))
	clicker.pitch_scale={"coupe":1.,"pickup":.9,"van":.84}.get(kind.get_slice("#",0),1.)*randf_range(.99,1.01)
	clicker.play()

func silence():
	for p in players():p.volume_db=-80.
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
	var its=voice
	var rpm=sim.rpm*its.revs+(1.-its.revs)*minf(sim.rpm,sim.IDLE)
	var pushing=clampf(gas,0.,1.)*sim.contact*(0. if sim.shift_timer>.04 and sim.shifted!=-1 else 1.)
	throttle=lerpf(throttle,pushing,1.-exp(-dt*(9. if pushing>throttle else 5.)))
	var idle=1.-smoothstep(950.,1600.,rpm)
	var master=(0. if sim.power<=0. else 1.)*its.loud*(.14+.14*throttle+.07*sim.rpm/sim.REDLINE)*(.6 if sim.misfire else 1.)
	set_gain(loops["idle"],master*sqrt(idle))
	var over=smoothstep(its.at[1]*1.2,its.at[2]*.9,rpm) if its.has("high") else 0.
	set_gain(loops["drive"],master*sqrt((1.-idle)*(1.-over)))
	set_gain(loops["high"],master*sqrt((1.-idle)*over))
	# A damaged engine wavers.
	var rough=1.+sim.engine*.02*sin(sim.elapsed*23.)*sin(sim.elapsed*4.1)
	loops["idle"].pitch_scale=clampf(pow(rpm/its.at[0],.6),.82,1.5)*rough
	if its.has("high"):
		rough*=throat.tune
		loops["idle"].pitch_scale=clampf(rpm/its.at[0],.7,2.)*rough
		loops["drive"].pitch_scale=clampf(rpm/its.at[1],.4,2.4)*rough
		loops["high"].pitch_scale=clampf(rpm/its.at[2],.4,1.8)*rough
	else:loops["drive"].pitch_scale=clampf(pow(rpm/its.at[1],its.bend),.62,2.05)*rough
	breath(dt,sim,gas)
	# Kompresör kayışla döner: devirle birlikte uğuldar.
	if its.has("blow"):
		var turn=rpm/sim.REDLINE
		set_gain(whistle,.06*its.blow*(.25+.75*throttle)*smoothstep(.2,.8,turn))
		whistle.pitch_scale=.3+.62*turn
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

# Turbonun ıslığı ve gaz kesilince iç çekişi, egzozun patlaması.
func breath(dt:float,sim,gas:float):
	popped=maxf(0.,popped-dt)
	set_gain(whistle,.085*sim.lag/.3*sim.spool*sim.spool*(.4+.6*throttle))
	whistle.pitch_scale=.55+.75*sim.spool
	charge=maxf(charge-dt*.8,sim.spool*float(sim.lag>0. and gas>.3))
	if sim.lag>0. and charge>.55 and (gas<.1 or sim.shifted>0) and popped<=0.:
		once("sigh",.16+.6*sim.lag*charge,1.25-.6*sim.lag)
		charge=0.
		popped=.5
	elif sim.family!="" and sim.lift_pop and popped<=0.:
		once("pop%d"%(randi()%3),{"rotary":.5,"i5t":.42,"v8r":.42,"v8":.34,"i4t":.32,"flat4t":.38,"i6r":.4,"v8s":.42,"v8t":.3}.get(sim.family,.24)*throat.pop,1.05*lerpf(1.,throat.tune,.5))
		popped=.3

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
	once("off",.55,voice.heavy)
