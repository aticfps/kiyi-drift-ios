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
var snow_start=false
var story=false
var stage=0
var chapter=0
var total_slide=0.
var cycle=.26
var season=0
var seasons=["Yaz","Sonbahar","Kış","İlkbahar"]
var route=[Vector2(L.road(159.),159.),Vector2(L.road(217.),217.),Vector2(L.road(305.),305.),Vector2(L.road(424.),424.)]
var objectives=["Dereköy’e git","Ormancı evini bul","Akçam rölesini aç","Karakaya’ya ulaş"]
var titles=["SON FREKANS","BOŞ KÖY","ORMANCI EVİ","KARDAKİ SES","KARAKAYA"]
var notes=[
	["Kıyı telsizinde üç gündür sessizlik var.","Sonra kayıp kardeşin Ece’nin sesi geliyor.","“Abi, Dereköy’deki vericiyi bul.”"],
	["Köy boş. Vericinin üstünde Ece’nin","kırmızı atkısı ve bir not var.","“Pili ormancı evine bıraktım.”"],
	["Pili çantana koydun. Masadaki haritada","Akçam Geçidi işaretli. Ece’nin el yazısı…","“Röleyi açarsan beni duyarsın.”"],
	["Röleye pili taktın. Telsiz cızırdıyor.","“Abi, Karakaya istasyonundayım.","Gelirken ana yoldan ayrılma.”"],
	["Kapı açık. Kayıt cihazında Ece’nin sesi","başa sarıyor. Bütün mesajlar eski.","Sonra telsizden bir fısıltı… “Abi?”"]]
var distant
var wind
var timber
var gull
var metal
var glass
var call_timer=.8
var shake=0.
var parts=[]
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
	camera.keep_aspect=Camera3D.KEEP_HEIGHT
	camera.near=.5
	camera.far=124.
	camera.size=22.
	camera.rotation.x=deg_to_rad(-53.)
	camera.current=true
	scene.build(self)
	scene.coast.set_shader_parameter("tracks",sim.pack.texture)
	sim.surfaces=scene.obstacles
	add_child(car)
	car.build(scene.mat)
	add_child(birds)
	birds.build(scene.mat)
	add_child(dust)
	motor=player(preload("res://art/motor.wav"),-24)
	sand=player(preload("res://art/gravel.wav"),-44)
	sea=player(preload("res://art/field_145213.ogg"),-35)
	wind=player(preload("res://art/field_wind.ogg"),-60)
	timber=player(preload("res://art/field_wood.ogg"),0)
	crash=player(preload("res://art/bump.wav"),0)
	distant=player(preload("res://art/field_bird.ogg"),0)
	gull=player(preload("res://art/field_gulls.ogg"),0)
	metal=player(preload("res://art/metal.wav"),0)
	glass=player(preload("res://art/glass.wav"),0)
	var batch=preload("res://world/batch.gd")
	for i in 20:
		var b=batch.new()
		b.box(Vector3.ZERO,Vector3(.11,.054,.21),[Color("242228"),Color("c5dfdf"),Color("fff6e7")][i%3])
		var piece=b.put(self,scene.mat,false)
		piece.hide()
		parts.append([piece,Vector3.ZERO,0.])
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
		hud.game=self
		chapter=clampi(config.get_value("driver","chapter",0),0,route.size())
		cycle=config.get_value("driver","cycle",.26)
		season=clampi(config.get_value("driver","season",0),0,3)
		AudioServer.set_bus_mute(0,not sound)
	if preview:restart("beach" in args)
	else:on_action("home")
	print("SCENE_READY ms=",Time.get_ticks_msec()-begin," solids=",sim.surfaces.size())

func restart(beach=false):
	stage=chapter if story else 0
	scene.settlement.restore(scene)
	total_slide=0.
	shake=0.
	car.panels.repair()
	for part in parts:
		part[0].hide()
		part[2]=0.
	camera.size=22.
	drift_length=0.
	distance=0.
	grace=0.
	if hud:hud.reset_input()
	sim.reset(Vector2(18,L.shore(18)+10) if beach else Vector2(-1,68),-1.48 if beach else .29)
	if snow_start:
		sim.reset(Vector2(33.,370.),-.68)
	if story:
		var z=81. if stage==0 else route[stage-1].y
		var spawn=Vector2(-5,81) if stage==0 else route[stage-1]
		var tangent=Vector2(L.road(z+3.)-L.road(z),3.)
		sim.reset(spawn,Vector2.UP.angle_to(tangent))
	car.pose(sim.p,sim.yaw,0.,0.,0.,0.,.01,true)
	sky(0.)
	dust.clear()
	scene.coast.set_shader_parameter("track_corner",Vector2(9999.,9999.))
	aim=L.xyz(sim.p)
	camera.position=aim+camera.basis.z*53.
	car.reset_physics_interpolation()
	camera.reset_physics_interpolation()

func controls():
	gas=float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))-float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))
	steer=float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))-float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
	braking=Input.is_key_pressed(KEY_SPACE)
	if hud and not hud.fingers.is_empty():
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
	if paused:
		if hud and hud.mode=="home":birds.tick(dt,sim.p)
		return
	sky(dt)
	scene.settlement.tick(dt)
	controls()
	sim.step(dt,gas,steer,braking)
	if sim.energy>0.:
		if sim.hit>5. and scene.settlement.entries.has(sim.struck):play_once(timber,.62)
		scene.settlement.strike(sim,scene)
		car.panels.crush(sim.point,sim.inward,sim.energy,car.axles)
		shake=.26*sqrt(sim.energy)
		if sim.hit>6.:
			play_once(metal,.32+sim.energy*.52)
			if sim.hit>12.:play_once(glass,.48)
			var impact=L.xyz(sim.p+sim.point.rotated(sim.yaw),.83)
			for i in mini(20,int(sim.hit*1.15)):
				var part=parts[i]
				part[0].position=impact
				part[0].show()
				part[0].reset_physics_interpolation()
				part[1]=Vector3(randf_range(-4,4),randf_range(1.,5.),randf_range(-4,4))+Vector3(sim.v.x,0,sim.v.y)*.3
				part[2]=randf_range(.65,1.45)
	for part in parts:
		if part[2]<=0.:continue
		part[2]-=dt
		var node=part[0]
		part[1].y-=dt*12.
		node.position+=dt*part[1]
		node.rotate_x(dt*9.)
		var floor_y=L.y(Vector2(node.position.x,node.position.z))+.06
		if node.position.y<floor_y:
			node.position.y=floor_y
			part[1]*=Vector3(.73,-.36,.73)
		if part[2]<=0.:node.hide()
	var meters=dt*sim.v.length()
	distance+=meters
	if sim.hit>2.:
		grace=0.
		drift_length=0.
	elif sim.slip>.45 and sim.forward_speed>3.5 and sim.wet<.8:
		grace=.32
		drift_length+=meters
		total_slide+=meters
		best=maxf(best,drift_length)
	else:
		grace-=dt
		if grace<=0:drift_length=0.
	car.pose(sim.p,sim.yaw,sim.steering,sim.forward_speed,sim.longitudinal,sim.side_acc,dt,false,sim.powder,sim.spin,braking)
	if sim.frost>.01:
		sim.pack.print_wheels(car.marks,sim.slip)
	elif not sim.pack.last.is_empty():sim.pack.last.clear()
	dust.tick(dt,car,sim,gas)
	birds.tick(dt,sim.p)
	var target=L.xyz(sim.p+sim.v*.11)
	aim=aim.lerp(target,1.-exp(-dt*8.))
	camera.position=aim+camera.basis.z*53.
	shake=move_toward(shake,0.,dt*.91)
	camera.position+=Vector3(sin(sim.elapsed*78.),0,cos(sim.elapsed*97.))*shake
	camera.size=lerpf(camera.size,22.+sim.v.length()*.116,1.-exp(-dt*2.7))
	if sim.hit>2 and DisplayServer.get_name()!="headless":
		crash.volume_db=linear_to_db(minf(1.,sim.hit/13.))
		crash.play()
	if story and stage<route.size() and sim.p.distance_to(route[stage])<6.:
		stage+=1
		chapter=stage
		present_note()
	if hud:hud.queue_redraw()
	if preview and "trace" in args and Engine.get_physics_frames()%60==0:
		print("%.2f | %6.2f,%6.2f | %.2f speed %.1f angle %.2f slip %.2f" % [sim.elapsed,sim.p.x,sim.p.y,L.dist(sim.p),sim.v.length(),sim.yaw,sim.slip])
	

func play_once(s,volume):
	if DisplayServer.get_name()=="headless":return
	s.pitch_scale=randf_range(.91,1.09)
	s.volume_db=linear_to_db(volume)
	s.play()

func _process(dt):
	var near=1.-smoothstep(2.,43.,L.dist(sim.p))
	wind.volume_db=linear_to_db(.00001+.59*smoothstep(112.,252.,sim.p.y))
	sea.volume_db=linear_to_db(maxf(.00001,.66*near))
	gull.volume_db=linear_to_db(maxf(.00001,.62*near))
	distant.volume_db=linear_to_db(maxf(.00001,.49*near))
	call_timer-=dt
	if call_timer<=0. and near>.25 and (not paused or hud.mode=="home"):
		var birdsound=gull if randf()<.50 else distant
		if DisplayServer.get_name()!="headless":birdsound.play()
		call_timer=randf_range(23.,38.)
	if paused:
		motor.volume_db=-80.
		sand.volume_db=-80.
		return
	if sim.p.y>125.:sim.pack.upload(scene.coast,sim.p,dt)
	dust.draw_puffs()
	var v=sim.v.length()
	motor.pitch_scale=lerpf(motor.pitch_scale,.55+abs(gas)*.42+v*.067+sim.slip*.39+sim.spin*.29,1.-exp(-dt*6))
	motor.volume_db=linear_to_db(.05+.14*abs(gas)+v*.006)
	sand.volume_db=linear_to_db(clampf(v*.008+sim.slip*.21+sim.wet*v*.017,.001,.64))
	sand.pitch_scale=.58+sim.slip*.33+sim.wet*.86-.18*sim.frost

	if preview and sim.elapsed>13.9:
		var gain=linear_to_db(maxf(.0001,(14.12-sim.elapsed)/.22))
		for stream in [motor,sand,sea]:
			stream.volume_db+=gain
			if sim.elapsed>=14.12 and stream.playing:stream.stop()
	if preview and sim.elapsed>=14.4:get_tree().quit()

func save_prefs():
	if DisplayServer.get_name()=="headless":return
	config.set_value("driver","best",best)
	config.set_value("driver","sound",sound)
	config.set_value("driver","chapter",chapter)
	config.set_value("driver","season",season)
	config.set_value("driver","cycle",cycle)
	config.save("user://driver.cfg")

func sky(dt):
	cycle+=dt/300.
	if cycle>=1.:
		cycle-=1.
		season=(season+1)%4
	var noon=sin(cycle*TAU)
	var bright=smoothstep(-.38,.34,noon)
	var sun=Vector3(.22,.31,.53).lerp(Vector3(1.,1.,1.),bright)
	sun+=Vector3(.26,.055,-.075)*(1.-smoothstep(.0,.4,absf(noon)))
	var frozen=[0.,0.,1.,0.]
	var autumn=[0.,1.,0.,0.]
	var blend=smoothstep(.73,1.,cycle)
	sim.winter=lerpf(frozen[season],frozen[(season+1)%4],blend)
	var leaves=lerpf(autumn[season],autumn[(season+1)%4],blend)
	if hud and hud.mode=="home":sun=Vector3.ONE
	dust.set_light(sun)
	for m in [scene.mat,scene.coast]:
		m.set_shader_parameter("daylight",sun)
		m.set_shader_parameter("lamp",L.xyz(sim.p))
		m.set_shader_parameter("heading",Vector2.UP.rotated(sim.yaw))
		m.set_shader_parameter("winter",sim.winter)
		m.set_shader_parameter("fall",leaves)

func present_note():
	paused=true
	hud.reset_input()
	hud.mode="note"
	inspect_car()
	save_prefs()
	hud.queue_redraw()

func inspect_car():
	camera.size=8.2
	camera.position=L.xyz(sim.p,.8)+camera.basis.z*53.-Vector3(2.8,0,0)
	camera.reset_physics_interpolation()
func on_action(what:String):
	hud.reset_input()
	match what:
		"home":
			snow_start=false
			story=false
			paused=true
			hud.mode="home"
			restart()
			sim.reset(Vector2(48,L.shore(48)+3.6),-2.18)
			car.pose(sim.p,sim.yaw,.42,0.,0.,0.,.01,true)
			camera.size=7.6
			camera.position=L.xyz(sim.p,.82)+camera.basis.z*53.-Vector3(2.65,0,.35)
			camera.reset_physics_interpolation()
			car.reset_physics_interpolation()
		"pause":
			paused=true
			hud.mode="pause"
			inspect_car()
			save_prefs()
		"play":
			camera.size=22.+sim.v.length()*.116
			camera.position=aim+camera.basis.z*53.
			camera.reset_physics_interpolation()
			paused=false
			hud.mode="drive"
		"story","free","snow","restart":
			if what!="restart":snow_start=what=="snow"
			if what!="restart":story=what=="story"
			if what=="story" and chapter>=route.size():chapter=0
			paused=false
			hud.mode="drive"
			restart()
			if what=="story":present_note()
		"sound":
			sound=not sound
			hud.music=sound
			save_prefs()
	sky(0.)
	AudioServer.set_bus_mute(0,not sound or hud.mode=="pause")
	hud.queue_redraw()

func _notification(what):
	if what==NOTIFICATION_WM_CLOSE_REQUEST:
		shutdown()
	if what==NOTIFICATION_APPLICATION_PAUSED or what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		if is_instance_valid(hud) and is_node_ready() and not paused:on_action("pause")

func shutdown():
	paused=true
	for stream in [motor,sand,sea,crash,wind,timber,distant,gull,metal,glass]:
		if is_instance_valid(stream):stream.stop()
	await get_tree().create_timer(.12).timeout
	get_tree().quit()

func _exit_tree():
	if hud!=null:save_prefs()
	for s in [motor,sand,sea,crash,wind,timber,distant,gull,metal,glass]:
		if is_instance_valid(s):s.stop()
