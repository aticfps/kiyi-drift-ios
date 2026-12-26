extends Node
const Tread=preload("res://drive/tread.gd")
const BANK={
	"starter":preload("res://art/starter.ogg"),
	"panel":preload("res://art/panel.ogg"),
	"dent":preload("res://art/dent.ogg"),
	"grind":preload("res://art/grind.ogg"),
	"buckling":preload("res://art/buckling.ogg"),
	"crush":preload("res://art/crush.ogg"),
	"shards":preload("res://art/shards.ogg"),
	"wood":preload("res://art/field_wood.ogg"),
	"report_a":preload("res://art/report_a.ogg"),
	"report_b":preload("res://art/report_b.ogg"),
	"report_c":preload("res://art/report_c.ogg"),
	"report_soft":preload("res://art/report_soft.ogg"),
	"blow_blade":preload("res://art/blow_blade.ogg"),
	"blow_fist":preload("res://art/blow_fist.ogg"),
	"blow_iron":preload("res://art/blow_iron.ogg"),
	"blow_kick":preload("res://art/blow_kick.ogg"),
	"blow_point":preload("res://art/blow_point.ogg"),
	"blow_wood":preload("res://art/blow_wood.ogg"),
	"swing0":preload("res://art/swing0.ogg"),
	"swing1":preload("res://art/swing1.ogg"),
	"swing2":preload("res://art/swing2.ogg"),
	"breech":preload("res://art/breech.ogg"),
	"case0":preload("res://art/case0.ogg"),
	"case1":preload("res://art/case1.ogg"),
	"case2":preload("res://art/case2.ogg"),
	"case_hull":preload("res://art/case_hull.ogg"),
	"drum":preload("res://art/drum.ogg"),
	"land_metal":preload("res://art/land_metal.ogg"),
	"land_soft":preload("res://art/land_soft.ogg"),
	"land_stone":preload("res://art/land_stone.ogg"),
	"land_wood":preload("res://art/land_wood.ogg"),
	"mag_in":preload("res://art/mag_in.ogg"),
	"mag_out":preload("res://art/mag_out.ogg"),
	"shot_carbine":preload("res://art/shot_carbine.ogg"),
	"shot_pistol":preload("res://art/shot_pistol.ogg"),
	"shot_revolver":preload("res://art/shot_revolver.ogg"),
	"shot_rifle":preload("res://art/shot_rifle.ogg"),
	"shot_sawn":preload("res://art/shot_sawn.ogg"),
	"shot_shotgun":preload("res://art/shot_shotgun.ogg"),
	"shot_smg":preload("res://art/shot_smg.ogg"),
	"slide":preload("res://art/slide.ogg"),
	"tail_open":preload("res://art/tail_open.ogg"),
	"tail_room":preload("res://art/tail_room.ogg"),
	"tail_town":preload("res://art/tail_town.ogg"),
	"tail_wood":preload("res://art/tail_wood.ogg"),
	"bolt":preload("res://art/bolt.ogg"),
	"click":preload("res://art/click.ogg"),
	"door_handle":preload("res://art/door_handle.ogg"),
	"door_open0":preload("res://art/door_open0.ogg"),
	"door_open1":preload("res://art/door_open1.ogg"),
	"door_shut0":preload("res://art/door_shut0.ogg"),
	"door_shut1":preload("res://art/door_shut1.ogg"),
	"door_shut2":preload("res://art/door_shut2.ogg"),
	"door_slam":preload("res://art/door_slam.ogg"),
	"door_rattle":preload("res://art/door_rattle.ogg"),
	"door_groan":preload("res://art/door_groan.ogg"),
	"door_boom":preload("res://art/door_boom.ogg"),
	"door_slide":preload("res://art/door_slide.ogg"),
	"car_open":preload("res://art/car_open.ogg"),
	"car_shut":preload("res://art/car_shut.ogg"),
	"distant":preload("res://art/distant_shot.ogg"),
	"cough":preload("res://art/cough.ogg"),
	"gulp":preload("res://art/gulp.ogg"),
	"mains_on":preload("res://art/mains_on.ogg"),
	"mains_off":preload("res://art/mains_off.ogg"),
	"breaker0":preload("res://art/breaker0.ogg"),
	"breaker1":preload("res://art/breaker1.ogg"),
	"rope_turn0":preload("res://art/rope_turn0.ogg"),
	"rope_turn1":preload("res://art/rope_turn1.ogg"),
	"rope_turn2":preload("res://art/rope_turn2.ogg"),
	"rope_turn3":preload("res://art/rope_turn3.ogg"),
	"rope_throw":preload("res://art/rope_throw.ogg"),
	"rope_catch":preload("res://art/rope_catch.ogg"),
	"rope_land":preload("res://art/rope_land.ogg"),
	"rope_creak0":preload("res://art/rope_creak0.ogg"),
	"rope_creak1":preload("res://art/rope_creak1.ogg"),
	"rope_creak2":preload("res://art/rope_creak2.ogg"),
	"rope_creak3":preload("res://art/rope_creak3.ogg"),
	"rope_haul0":preload("res://art/rope_haul0.ogg"),
	"rope_haul1":preload("res://art/rope_haul1.ogg"),
	"rope_haul2":preload("res://art/rope_haul2.ogg"),
	"rope_drag":preload("res://art/rope_drag.ogg"),
	"rope_knot":preload("res://art/rope_knot.ogg"),
	"match":preload("res://art/match.ogg"),
	"bite":preload("res://art/bite.ogg"),
	"rustle":preload("res://art/rustle.ogg"),
	"chop0":preload("res://art/chop0.ogg"),
	"chop1":preload("res://art/chop1.ogg"),
	"snap":preload("res://art/snap.ogg"),
	"knap":preload("res://art/knap.ogg"),
	"rub":preload("res://art/rub.ogg"),
	"tree_fall":preload("res://art/tree_fall.ogg"),
	"howl":preload("res://art/howl.ogg"),
	"growl":preload("res://art/growl.ogg"),
	"bow":preload("res://art/bow.ogg"),
	"thud":preload("res://art/thud.ogg"),
	"tool_saw0":preload("res://art/tool_saw0.ogg"),
	"tool_saw1":preload("res://art/tool_saw1.ogg"),
	"tool_spade0":preload("res://art/tool_spade0.ogg"),
	"tool_spade1":preload("res://art/tool_spade1.ogg"),
	"tool_soil":preload("res://art/tool_soil.ogg"),
	"tool_pick0":preload("res://art/tool_pick0.ogg"),
	"tool_pick1":preload("res://art/tool_pick1.ogg"),
	"tool_nail0":preload("res://art/tool_nail0.ogg"),
	"tool_nail1":preload("res://art/tool_nail1.ogg"),
	"tool_ratchet":preload("res://art/tool_ratchet.ogg"),
	"tool_screw":preload("res://art/tool_screw.ogg"),
	"tool_snip":preload("res://art/tool_snip.ogg"),
	"tool_chainsaw_start":preload("res://art/tool_chainsaw_start.ogg"),
	"tool_chainsaw":preload("res://art/tool_chainsaw.ogg"),
	"tool_drill":preload("res://art/tool_drill.ogg"),
	"tool_grinder":preload("res://art/tool_grinder.ogg"),
	"tool_scythe0":preload("res://art/tool_scythe0.ogg"),
	"tool_scythe1":preload("res://art/tool_scythe1.ogg"),
	"tool_rake0":preload("res://art/tool_rake0.ogg"),
	"tool_rake1":preload("res://art/tool_rake1.ogg"),
	"tool_sledge0":preload("res://art/tool_sledge0.ogg"),
	"tool_sledge1":preload("res://art/tool_sledge1.ogg"),
	"splash":preload("res://art/splash.ogg"),
	"swim":preload("res://art/swim.ogg"),
	"reel":preload("res://art/reel.ogg"),
	"hack":preload("res://art/hack.ogg"),
	"pound":preload("res://art/pound.ogg"),
	"bleat":preload("res://art/bleat.ogg"),
	"cluck":preload("res://art/cluck.ogg"),
	"crow":preload("res://art/crow.ogg"),
	"bark":preload("res://art/bark.ogg"),
	"moo":preload("res://art/moo.ogg"),
	"meow":preload("res://art/meow.ogg"),
	"heart":preload("res://art/heart.ogg"),
	"harmonica":preload("res://art/harmonica.ogg"),
	"radio":preload("res://art/radio.ogg"),
	"plane":preload("res://art/plane.ogg")
}
var voices=[]
var pending=[]
var cooldown=0.
var last_force=0.
var window_broken=false
var alternate=false
var bus=-1
var last_event=[]
var impacts=0

func _ready():
	Tread.bank()
	# Leave ambience and music levels alone. Limit overlapping fast transients.
	bus=AudioServer.bus_count
	AudioServer.add_bus()
	AudioServer.set_bus_name(bus,"KiyiFX")
	var limiter=AudioEffectLimiter.new()
	limiter.ceiling_db=-2.8
	limiter.threshold_db=-2.8
	AudioServer.add_bus_effect(bus,limiter)
	for i in 12:
		var player=AudioStreamPlayer.new()
		add_child(player)
		player.bus="KiyiFX"
		voices.append(player)

func _exit_tree():
	if bus>=0 and AudioServer.get_bus_index("KiyiFX")==bus:AudioServer.remove_bus(bus)

func reset():
	for voice in voices:voice.stop()
	pending.clear()
	last_event.clear()
	cooldown=0.
	impacts=0
	last_force=0.
	window_broken=false

# Set by a shot; the birds near by fall silent.
var bang:=false
func play_sound(key:String,gain:float,rate:=1.):
	if (key.begins_with("report") or key.begins_with("shot_")) and key!="report_soft" and gain>.2:bang=true
	var sound=BANK.get(key)
	if sound==null:sound=Tread.bank().get(key)
	# Heard of in the checks, where nothing is played; on the phone it is only silent.
	if sound==null:push_error("no such sound: "+key)
	if sound==null or DisplayServer.get_name()=="headless":return
	var free_voice=voices[0]
	for voice in voices:
		if not voice.playing:
			free_voice=voice
			break
		if voice.volume_db<free_voice.volume_db:free_voice=voice
	free_voice.stream=sound
	free_voice.volume_db=linear_to_db(gain)
	# One gun has one voice.
	free_voice.pitch_scale=rate*(randf_range(.992,1.008) if key.begins_with("shot_") else randf_range(.966,1.034))
	free_voice.play()

func layer(key:String,gain:float,rate:float,delay:=0.):
	last_event.append(key)
	if delay<=0.:play_sound(key,gain,rate)
	else:pending.append([key,gain,rate,delay])

func tick(dt:float):
	cooldown=maxf(0.,cooldown-dt)
	gave=maxf(0.,gave-dt)
	for i in range(pending.size()-1,-1,-1):
		var cue=pending[i]
		cue[3]-=dt
		if cue[3]<=0.:
			play_sound(cue[0],cue[1],cue[2])
			pending.remove_at(i)

# Something broke before the car: what it was made of is what one hears.
var gave:=0.
func give_way(kind:String,speed:float):
	if gave>0.:return
	gave=.09
	var weight=clampf(speed/16.,.12,1.)
	last_event=[]
	match kind:
		"wood":
			layer("wood",.22+.5*weight,randf_range(.95,1.25))
			layer("snap",.16+.42*weight,randf_range(.85,1.2),.012)
		"tree":
			layer("snap",.3+.5*weight,.8)
			layer("rustle",.3+.4*weight,.8,.1)
		"iron":
			layer("panel",.25+.45*weight,1.2)
			layer("grind",.1+.2*weight,1.25,.05)
		"stone":
			layer("knap",.3+.5*weight,.62)
			layer("thud",.4+.55*weight,.8,.03)
		_:layer("rustle",.25+.5*weight,.85)

func collide(speed:float,across:float,kind:String):
	# The normal component drives the thump, the tangential component drives the scrape.
	if speed<1.55 and not (speed>.45 and across>4.):return
	if cooldown>0. and speed<last_force+3.:return
	cooldown=.24 if across<6. else .43
	impacts+=1
	alternate=not alternate
	last_force=speed
	last_event=[]
	var weight=smoothstep(1.,17.,speed)
	var rate=1.03-.12*weight
	# Every hit gets the solid body thud; harder ones add a crunch, the hardest a real crash.
	if speed>1.55:
		layer("panel",.38+.55*sqrt(weight),rate)
	if across>4. and across>speed*.5:
		layer("grind",.15+.26*smoothstep(4.,14.,across),1.1,.018)
	if speed<4.:return
	if speed>5.:
		layer("dent",.3+.6*weight,rate,.012)
	if kind=="house" or kind=="pole" or kind=="pile" or kind=="wood":
		layer("wood",.17+.35*weight,.93 if kind=="house" else 1.11,.032)
	if speed>9.5 and across<speed:
		layer("buckling",.35+.6*smoothstep(9.5,17.,speed),.98,.02)
	if speed>12. and not window_broken:
		window_broken=true
		layer("crush" if alternate else "shards",.32+.12*weight,.99,.06)
