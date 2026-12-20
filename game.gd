extends Node3D
const L=preload("res://world/land.gd")
var sim=preload("res://drive/handling.gd").new()
var scene=preload("res://world/scenery.gd").new()
var car=preload("res://drive/coupe.gd").new()
var dust=preload("res://drive/cloud.gd").new()
var birds=preload("res://world/gulls.gd").new()
var camera=Camera3D.new()
var light=DirectionalLight3D.new()
var aim=Vector3.ZERO
var gas=0.
var steer=0.
var braking=false
var args=OS.get_cmdline_user_args()
var preview=false
var paused=false
var sound=true
var hud
var drift_length=0.
var grace=0.
var best=0.
var distance=0.
var config=ConfigFile.new()
var motor:AudioStreamPlayer
var sand:AudioStreamPlayer
var sea:AudioStreamPlayer
var crash:AudioStreamPlayer

func player(sample,vol):
	var stream=AudioStreamPlayer.new()
	stream.stream=sample
	stream.volume_db=vol
	add_child(stream)
	if vol<0 and DisplayServer.get_name()!="headless":stream.play()
	return stream

func _ready():
	var begin=Time.get_ticks_msec()
	get_tree().auto_accept_quit=false
	preview="demo" in args
	light.shadow_enabled=true
	light.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
	light.directional_shadow_max_distance=84.
	light.shadow_bias=.035
	light.shadow_normal_bias=.72
	light.shadow_blur=.76
	add_child(light)
	light.look_at(Vector3(-.29,-.96,.96),Vector3.UP)
	add_child(camera)
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.keep_aspect=Camera3D.KEEP_WIDTH
	camera.near=.5
	camera.far=124.
	camera.size=31.6
	camera.rotation.x=deg_to_rad(-53.)
	camera.current=true
	scene.build(self)
	sim.surfaces=scene.obstacles
	add_child(car)
	car.build(scene.mat)
	add_child(birds)
	birds.build(scene.mat)
	add_child(dust)
	motor=player(preload("res://art/motor.wav"),-24)
	sand=player(preload("res://art/gravel.wav"),-44)
	sea=player(preload("res://art/sea.wav"),-35)
	crash=player(preload("res://art/bump.wav"),0)
	if not preview:
		config.load("user://driver.cfg")
		best=config.get_value("driver","best",0.)
		sound=config.get_value("driver","sound",true)
		var layer=CanvasLayer.new()
		add_child(layer)
		hud=preload("res://drive/touch.gd").new()
		layer.add_child(hud)
		hud.action.connect(on_action)
		hud.music=sound
		hud.buttons[3]="SESİ KAPAT" if sound else "SESİ AÇ"
		AudioServer.set_bus_mute(0,not sound)
	restart("beach" in args)
	print("SCENE_READY ms=",Time.get_ticks_msec()-begin," solids=",sim.surfaces.size())

func restart(beach=false):
	drift_length=0.
	distance=0.
	grace=0.
	if hud:hud.reset_input()
	sim.reset(Vector2(18,L.shore(18)+10) if beach else Vector2(-1,68),-1.48 if beach else .29)
	car.pose(sim.p,sim.yaw,0.,0.,0.,0.,.01,true)
	dust.clear()
	aim=L.xyz(sim.p)
	camera.position=aim+camera.basis.z*53.
	car.reset_physics_interpolation()
	camera.reset_physics_interpolation()

func controls():
	gas=float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))-float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))
	steer=float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))-float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
	braking=Input.is_key_pressed(KEY_SPACE)
	if hud and hud.primary>=0:
		gas=hud.throttle
		steer=hud.steering
		braking=hud.brake or braking
	if preview:
		var t=sim.elapsed
		gas=1.
		steer=0.
		if t<.38:steer=-.56
		elif t>2.6 and t<2.95:steer=.52
		elif t>3.16 and t<4.32:steer=-.89
		elif t>5.19 and t<5.69:steer=.46
		elif t>6.45 and t<8.15:steer=-1.
		elif t>8.4 and t<9.47:steer=-.89
		elif t>9.44 and t<10.22:steer=.855
		elif t>10.43 and t<11.15:steer=.71

func _physics_process(dt):
	if paused:return
	controls()
	sim.step(dt,gas,steer,braking)
	var meters=dt*sim.v.length()
	distance+=meters
	if sim.hit>2.:
		grace=0.
		drift_length=0.
	elif sim.slip>.45 and sim.forward_speed>3.5 and sim.wet<.8:
		grace=.32
		drift_length+=meters
		best=maxf(best,drift_length)
	else:
		grace-=dt
		if grace<=0:drift_length=0.
	car.pose(sim.p,sim.yaw,sim.steering,sim.forward_speed,sim.longitudinal,sim.side_acc,dt)
	dust.tick(dt,car,sim,gas)
	birds.tick(dt,sim.p)
	var target=L.xyz(sim.p+sim.v*.11)
	aim=aim.lerp(target,1.-exp(-dt*8.))
	camera.position=aim+camera.basis.z*53.
	camera.size=lerpf(camera.size,31.6+sim.v.length()*.116,1.-exp(-dt*2.7))
	if sim.hit>2 and DisplayServer.get_name()!="headless":
		crash.volume_db=linear_to_db(minf(1.,sim.hit/13.))
		crash.play()
	if preview and "trace" in args and Engine.get_physics_frames()%60==0:
		print("%.2f | %6.2f,%6.2f | %.2f speed %.1f angle %.2f slip %.2f" % [sim.elapsed,sim.p.x,sim.p.y,L.dist(sim.p),sim.v.length(),sim.yaw,sim.slip])
	

func _process(dt):
	if paused:return
	dust.draw_puffs()
	var v=sim.v.length()
	motor.pitch_scale=lerpf(motor.pitch_scale,.55+abs(gas)*.42+v*.067+sim.slip*.48,1.-exp(-dt*6))
	motor.volume_db=linear_to_db(.05+.14*abs(gas)+v*.006)
	sand.volume_db=linear_to_db(clampf(v*.008+sim.slip*.21+sim.wet*v*.017,.001,.64))
	sand.pitch_scale=.58+sim.slip*.33+sim.wet*.86
	sea.volume_db=linear_to_db(.012+.228*(1.-smoothstep(1.,31.,L.dist(sim.p))))
	if preview and sim.elapsed>13.9:
		var gain=linear_to_db(maxf(.0001,(14.12-sim.elapsed)/.22))
		for stream in [motor,sand,sea]:
			stream.volume_db+=gain
			if sim.elapsed>=14.12 and stream.playing:stream.stop()
	if preview and sim.elapsed>=14.4:get_tree().quit()

func save_prefs():
	config.set_value("driver","best",best)
	config.set_value("driver","sound",sound)
	config.save("user://driver.cfg")

func on_action(what:String):
	match what:
		"pause":
			paused=true
			hud.best=best
			hud.distance=distance
			save_prefs()
		"play":paused=false
		"restart":restart(false)
		"beach":restart(true)
		"sound":
			sound=hud.music
			save_prefs()
	AudioServer.set_bus_mute(0,paused or not sound)

func _notification(what):
	if what==NOTIFICATION_WM_CLOSE_REQUEST:
		shutdown()
	if what==NOTIFICATION_APPLICATION_PAUSED or what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		if is_instance_valid(hud) and is_node_ready():hud.change_pause(true)

func shutdown():
	paused=true
	for stream in [motor,sand,sea,crash]:
		if is_instance_valid(stream):stream.stop()
	await get_tree().create_timer(.12).timeout
	get_tree().quit()

func _exit_tree():
	if hud!=null:save_prefs()
	for s in [motor,sand,sea,crash]:
		if is_instance_valid(s):s.stop()
