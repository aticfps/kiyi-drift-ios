extends Node3D
const L=preload("res://world/land.gd")
var sim=preload("res://drive/handling.gd").new()
var scene=preload("res://world/world.gd").new()
var car=preload("res://drive/coupe.gd").new()
var dust=preload("res://drive/cloud.gd").new()
var birds=preload("res://world/gulls.gd").new()
var weather=preload("res://world/weather.gd").new()
# Snow settled on the car, 0..1.
var car_snow=0.
var camera=Camera3D.new()
var light=DirectionalLight3D.new()
var aim=Vector3.ZERO
# Camera positions written by the last two physics steps, and the value last shown.
var eye_from=Vector3.ZERO
var eye_to=Vector3.ZERO
var eye_shown=Vector3.INF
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
var engine_audio
var sea:AudioStreamPlayer
var snow_start=false
var walker=preload("res://drive/walker.gd").new()
var pixel=ColorRect.new()
var pixel_style=true
var total_slide=0.
var cycle=.26
var season=0
var leaves=0.
var seasons=["Yaz","Sonbahar","Kış","İlkbahar"]
var distant
var wind
var rainfall
var thunder
var veil=ColorRect.new()
var gull
var call_timer=.8
var fx=preload("res://drive/effects.gd").new()
var shake=0.
var parts=[]
var lights=preload("res://drive/lights.gd").new()
var meter=preload("res://drive/meter.gd").new()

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
	light.directional_shadow_max_distance=76.
	light.shadow_bias=.035
	light.shadow_normal_bias=.72
	light.shadow_blur=.76
	add_child(light)
	light.look_at(Vector3(-.29,-.96,.96),Vector3.UP)
	add_child(camera)
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.keep_aspect=Camera3D.KEEP_HEIGHT
	# The camera sits 53 m from the car. Nothing is drawn in the first 20 m,
	# so starting the frustum there also shrinks the shadow volume.
	camera.near=20.
	camera.far=124.
	camera.size=22.
	camera.rotation.x=deg_to_rad(-53.)
	camera.current=true
	# The view is interpolated by hand so it can be snapped to the pixel grid afterwards.
	camera.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
	var recorder=EyeRecorder.new()
	recorder.game=self
	recorder.process_physics_priority=1000
	add_child(recorder)
	scene.build(self)
	scene.coast.set_shader_parameter("tracks",sim.pack.texture)
	sim.surfaces=scene.obstacles
	sim.world=scene
	add_child(car)
	car.build(scene.mat)
	add_child(birds)
	birds.build(scene.mat)
	add_child(dust)
	add_child(fx)
	add_child(walker)
	walker.setup(self)
	var grade=CanvasLayer.new()
	grade.layer=0
	add_child(grade)
	grade.add_child(pixel)
	pixel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pixel.mouse_filter=Control.MOUSE_FILTER_IGNORE
	pixel.material=ShaderMaterial.new()
	pixel.material.shader=preload("res://drive/pixel.gdshader")
	pixel.material.set_shader_parameter("palette",preload("res://art/palette_lut.png"))
	pixel.hide()
	grade.add_child(veil)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter=Control.MOUSE_FILTER_IGNORE
	veil.material=ShaderMaterial.new()
	veil.material.shader=preload("res://world/mist.gdshader")
	veil.material.set_shader_parameter("grains",preload("res://art/grains.png"))
	veil.hide()
	engine_audio=preload("res://drive/engine_audio.gd").new()
	add_child(engine_audio)
	sea=player(preload("res://art/field_145213.ogg"),-35)
	rainfall=player(preload("res://art/field_rain.ogg"),-80)
	thunder=player(preload("res://art/field_thunder.ogg"),0)
	wind=player(preload("res://art/field_wind.ogg"),-60)
	distant=player(preload("res://art/field_bird.ogg"),0)
	gull=player(preload("res://art/field_gulls.ogg"),0)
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
		pixel_style=config.get_value("driver","pixel",true)
		cycle=config.get_value("driver","cycle",.26)
		season=clampi(config.get_value("driver","season",0),0,3)
		AudioServer.set_bus_mute(0,not sound)
	if preview:restart("beach" in args)
	else:on_action("home")
	print("SCENE_READY ms=",Time.get_ticks_msec()-begin," solids=",sim.surfaces.size())

# Where a mode starts: a gravel road near the world origin, or the nearest snowy road.
var spawns={}
func spawn(kind:String)->Array:
	if spawns.has(kind):return spawns[kind]
	if kind=="snow" and not snow_search.is_empty():
		WorkerThreadPool.wait_for_task_completion(snow_search[0])
		spawns.snow=snow_search[1].spot
		snow_search=[]
		return spawns.snow
	var spot=L.road_spot(Vector2.ZERO,L.GRAVEL)
	if kind=="snow":spot=snowy_road()
	elif kind=="beach":
		var q=L.find(spot[0],24.,60,func(q):
			var d=L.shore_distance(q)
			return d>3. and d<6. and L.snow(q,0.)<.1)
		if q!=Vector2.INF:spot=[q,L.shore_normal(q).orthogonal()]
	spawns[kind]=spot
	return spot

func snowy_road()->Array:
	for ring in 12:
		for dx in range(-ring,ring+1):
			for dy in range(-ring,ring+1):
				if maxi(absi(dx),absi(dy))!=ring:continue
				for e in L.edges_of(dx,dy):
					var pts:PackedVector2Array=e.pts
					for k in range(2,pts.size()-2,3):
						if L.snow(pts[k],0.)>.97:return [pts[k],(pts[k+1]-pts[k]).normalized()]
	return L.road_spot(Vector2.ZERO)

# While the menu is up, get both starting places ready and draw every effect once, too
# small to see. Otherwise the first second of driving pays for all of it.
var warmed:=false
func prepare_start():
	if DisplayServer.get_name()=="headless":return
	scene.prefetch(spawn("free")[0],70.)
	if spawns.has("snow"):scene.prefetch(spawns.snow[0],70.)
	elif snow_search.is_empty():
		var found={}
		snow_search=[WorkerThreadPool.add_task(func():
			found.spot=snowy_road()
			snow_found.call_deferred()),found]
	if warmed:return
	warmed=true
	# After on_action has set up the menu's own view.
	warm_up.call_deferred()

# The search for a snowy road takes most of a second, so it runs on a worker: [task, result].
var snow_search=[]
func snow_found():
	if hud.mode=="home":scene.prefetch(spawn("snow")[0],70.)

func warm_up():
	var tiny=Node3D.new()
	add_child(tiny)
	tiny.position=aim
	var speck=preload("res://world/batch.gd").new()
	speck.box(Vector3.ZERO,Vector3.ONE*.0005,Color.BLACK)
	speck.put(tiny,scene.settlement.intact)
	speck.put(tiny,dust.ruts,false)
	dust.warm(tiny)
	# Graphics drivers prepare each material per kind of target, and driving in pixel view
	# draws without antialiasing at another size. Show that for a few covered frames.
	var cover=CanvasLayer.new()
	cover.layer=10
	add_child(cover)
	var sheet=ColorRect.new()
	sheet.color=ProjectSettings.get_setting("application/boot_splash/bg_color")
	sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cover.add_child(sheet)
	pixel.visible=pixel_style
	veil.show()
	fit_resolution()
	for i in 3:await get_tree().process_frame
	tiny.queue_free()
	cover.queue_free()
	if hud.mode=="home":veil.hide()
	pixel.visible=pixel_style and hud.mode!="home"
	fit_resolution()

func place_car(spot:Array):
	sim.reset(spot[0],Vector2.UP.angle_to(spot[1]))
	scene.update(spot[0],70.)

func restart(beach=false):
	walker.exit()
	camera.rotation=Vector3(deg_to_rad(-53.),0.,0.)
	fx.reset()
	scene.settlement.restore(scene)
	total_slide=0.
	shake=0.
	car.panels.repair()
	thunder.stop()
	weather.reset(snow_start)
	car_snow=0.
	for part in parts:
		part[0].hide()
		part[2]=0.
	camera.size=22.
	drift_length=0.
	distance=0.
	grace=0.
	if hud:hud.reset_input()
	place_car(spawn("snow" if snow_start else ("beach" if beach else "free")))
	car.pose(sim.p,sim.yaw,0.,0.,0.,0.,.01,true)
	sky(0.)
	dust.clear()
	scene.coast.set_shader_parameter("track_corner",Vector2(9999.,9999.))
	aim=L.xyz(sim.p)
	camera.position=aim+camera.basis.z*53.
	car.reset_physics_interpolation()
	jump_camera()

# Aracı toparla: the car is mended and set straight where it stands; the world stays.
func recover():
	fx.reset()
	car.panels.repair()
	car_snow=0.
	scene.settlement.restore(scene)
	var here=sim.p
	var road=L.road_at(here)
	var dir=Vector2(road[4],road[5]) if absf(road[0])<30. else Vector2.UP.rotated(sim.yaw)
	if L.dist(here)<1.:here=L.road_spot(here)[0]
	sim.reset(here,Vector2.UP.angle_to(dir))
	car.pose(sim.p,sim.yaw,0.,0.,0.,0.,.01,true)
	dust.clear()
	car.reset_physics_interpolation()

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
	advance(dt)
	scene.settlement.tick(dt)
	fx.tick(dt)
	stream()
	if walker.active:
		step_on_foot(dt)
		return
	controls()
	var velocity=sim.v
	sim.step(dt,gas,steer,braking)
	engine_audio.tick(dt,sim,gas,night(),false)
	if sim.hit>.45:
		var object=scene.settlement.entries.get(sim.struck)
		var kind=object.kind if object!=null else ("wood" if sim.struck.z<.25 else "solid")
		fx.collide(sim.hit,absf(velocity.cross(sim.inward.rotated(sim.yaw))),kind)
	if sim.energy>0.:
		scene.settlement.strike(sim,scene)
		car.panels.crush(sim.point,sim.inward,sim.energy,car.axles)
		shake=.26*sqrt(sim.energy)
		if sim.hit>6.:
			var impact=L.xyz(sim.p+sim.point.rotated(sim.yaw),.83)
			scatter_parts(impact,mini(20,int(sim.hit*1.15)))
		for lamp in sim.smashed:
			scatter_parts(L.xyz(sim.p+lamp.rotated(sim.yaw),.8),7)
			fx.play_sound("shards",.2,1.35)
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
	car.pose(sim.p,sim.yaw,sim.steering,sim.forward_speed,sim.longitudinal,sim.side_acc,dt,false,sim.powder,sim.spin,braking,sim.air,sim.landed)
	if sim.landed>3.5:shake=maxf(shake,.05*minf(sim.landed-2.5,4.))
	if sim.frost>.01 and not sim.flying:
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
	if hud:hud.queue_redraw()
	if preview and "trace" in args and Engine.get_physics_frames()%60==0:
		print("%.2f | %6.2f,%6.2f | %.2f speed %.1f angle %.2f slip %.2f" % [sim.elapsed,sim.p.x,sim.p.y,L.dist(sim.p),sim.v.length(),sim.yaw,sim.slip])
	

var next_part:=0
func scatter_parts(from:Vector3,count:int):
	for i in count:
		var part=parts[next_part]
		next_part=(next_part+1)%parts.size()
		part[0].position=from
		part[0].show()
		part[0].reset_physics_interpolation()
		part[1]=Vector3(randf_range(-4,4),randf_range(1.,5.),randf_range(-4,4))+Vector3(sim.v.x,0,sim.v.y)*.3
		part[2]=randf_range(.65,1.45)

func _process(dt):
	if paused:meter.pause()
	else:meter.frame()
	place_camera()
	var near=1.-smoothstep(2.,43.,L.dist(sim.p))
	rainfall.stream_paused=weather.rain<.005
	rainfall.volume_db=linear_to_db(.00001+.49*weather.rain)
	wind.volume_db=linear_to_db(.00001+.29*weather.gust+.59*maxf(smoothstep(12.,55.,aim.y),smoothstep(230.,300.,L.chill(sim.p,sim.winter))))
	sea.volume_db=linear_to_db(maxf(.00001,.66*near))
	gull.volume_db=linear_to_db(maxf(.00001,.62*near))
	distant.volume_db=linear_to_db(maxf(.00001,.49*near))
	call_timer-=dt
	if call_timer<=0. and weather.storm<.42 and near>.25 and (not paused or hud.mode=="home"):
		var birdsound=gull if randf()<.50 else distant
		if DisplayServer.get_name()!="headless":birdsound.play()
		call_timer=randf_range(23.,38.)
	if not paused:paint()
	if not paused:scene.collect()
	if paused or walker.active:
		engine_audio.silence()
		return
	if sim.frost>.01 or not sim.pack.tiles.is_empty():sim.pack.upload(scene.coast,sim.p,dt)
	dust.draw_puffs()

	if preview and sim.elapsed>13.9:
		var gain=linear_to_db(maxf(.0001,(14.12-sim.elapsed)/.22))
		for stream in engine_audio.players()+[sea]:
			stream.volume_db+=gain
			if sim.elapsed>=14.12 and stream.playing:stream.stop()
	if preview and sim.elapsed>=14.4:get_tree().quit()

func save_prefs():
	if DisplayServer.get_name()=="headless":return
	config.set_value("driver","best",best)
	config.set_value("driver","sound",sound)
	config.set_value("driver","pixel",pixel_style)
	config.set_value("driver","season",season)
	config.set_value("driver","cycle",cycle)
	config.save("user://driver.cfg")

func sky(dt):
	advance(dt)
	paint()

# Time of day and season feed the tyre model, so they advance with physics.
func advance(dt):
	cycle+=dt/300.
	if cycle>=1.:
		cycle-=1.
		season=(season+1)%4
	var frozen=[0.,0.,1.,0.]
	var autumn=[0.,1.,0.,0.]
	var blend=smoothstep(.73,1.,cycle)
	sim.winter=lerpf(frozen[season],frozen[(season+1)%4],blend)
	leaves=lerpf(autumn[season],autumn[(season+1)%4],blend)
	weather.tick(dt,sim.winter)
	sim.fresh=weather.fresh
	var where=Vector2(aim.x,aim.z)
	weather.follow(where,camera.size)
	var snow_share=L.snowing(where,sim.winter)
	var falling=weather.storm*snow_share
	var humidity=maxf(smoothstep(-.29,.29,L.n_moist.get_noise_2dv(where)),1.-smoothstep(8.,156.,L.shore_distance(where)))
	if weather.local_air(dt,snow_share,humidity,cycle) and DisplayServer.get_name()!="headless" and sound:
		thunder.volume_db=-4.
		thunder.play()
	if falling>.02:sim.pack.fill(falling*.022,dt)
	# Snow settles on the parked car and blows off once it gets going.
	var speed=sim.v.length()
	car_snow=clampf(car_snow+dt*(falling/55.-maxf(0.,speed-5.)*.012-(1./240. if falling<.02 else 0.)),0.,1.)

# Strength of falling snow where the camera looks.
func snowfall()->float:
	return weather.storm*L.snowing(Vector2(aim.x,aim.z),sim.winter)

func night()->float:
	return 1.-smoothstep(-.3,.05,sin(cycle*TAU))

# 0 until dusk has gone, 1 in the middle of the night when nothing can be made out.
func pitch()->float:
	return 1.-smoothstep(-.56,-.2,sin(cycle*TAU))

func jump_camera():
	eye_from=camera.position
	eye_to=camera.position
	eye_shown=camera.position

# Runs after every other physics callback, so it sees the camera each step wrote.
class EyeRecorder extends Node:
	var game
	func _physics_process(_dt):game.record_eye()

# Called once per physics step. Recording here, not per frame, keeps the blend correct
# when a slow frame runs two or three steps at once (first effects, shader warm-up).
func record_eye():
	var written=camera.position!=eye_shown
	eye_from=eye_to
	if written:eye_to=camera.position
	if eye_from.distance_to(eye_to)>4.:eye_from=eye_to

# Physics writes camera.position at 120 Hz. Each frame it is blended between the last two
# steps, then in pixel view snapped to whole texels so still scenery does not shimmer.
# The leftover fraction slides the filtered image instead, keeping motion smooth.
func place_camera(fraction:=-1.):
	if fraction<0.:fraction=Engine.get_physics_interpolation_fraction()
	var eye=eye_from.lerp(eye_to,fraction)
	var shift=Vector2.ZERO
	if pixel.visible:
		var texel=camera.size/pixel.material.get_shader_parameter("grid").y
		var right=camera.basis.x
		var up=camera.basis.y
		var x=eye.dot(right)/texel
		var y=eye.dot(up)/texel
		shift=Vector2(x-roundf(x),y-roundf(y))
		pixel.material.set_shader_parameter("origin",Vector2(posmod(roundi(x),4),posmod(roundi(y),4)))
		eye-=(right*shift.x+up*shift.y)*texel
	pixel.material.set_shader_parameter("shift",shift)
	camera.position=eye
	eye_shown=eye

# Shader inputs only change what is drawn, so they are sent once per rendered frame.
const NIGHT:=Vector3(.012,.017,.03)
func paint():
	var noon=sin(cycle*TAU)
	var bright=smoothstep(-.38,.34,noon)
	# Dusk is blue; after it only shapes against the sky are left.
	var black=pitch()
	var sun=Vector3(.22,.31,.53).lerp(NIGHT,black).lerp(Vector3(1.,1.,1.),bright)
	sun+=Vector3(.26,.055,-.075)*(1.-smoothstep(.0,.4,absf(noon)))
	var home=hud!=null and hud.mode=="home"
	var front=0. if home else weather.storm
	sun*=Vector3.ONE.lerp(Vector3(.57,.67,.8),front)
	sun+=Vector3(.62,.71,.87)*weather.lightning
	if home:
		sun=Vector3.ONE
		black=0.
	lights.dark=clampf(1.-maxf(sun.x,sun.y),0.,1.)
	lights.tick(0. if paused else get_process_delta_time(),self)
	veil.visible=not home and weather.mist>.018
	if veil.visible:
		veil.material.set_shader_parameter("anchor",Vector2(aim.x,aim.z))
		var screen=get_viewport().get_visible_rect().size
		veil.material.set_shader_parameter("span",Vector2(screen.x/maxf(1.,screen.y),1.25)*camera.size)
		veil.material.set_shader_parameter("density",weather.mist)
		veil.material.set_shader_parameter("drift",weather.drift)
		veil.material.set_shader_parameter("tint",Vector3(.79,.86,.91)*sun+Vector3(.035,.047,.055)*(1.-.85*black))
	scene.mat.set_shader_parameter("breeze",Vector2(weather.clock,weather.wind.x*(.18+weather.gust)))
	scene.coast.set_shader_parameter("rain",weather.rain)
	scene.coast.set_shader_parameter("wetness",weather.wetness)
	car.panels.material.set_shader_parameter("snow_on",car_snow)
	dust.set_light(sun,lights)
	pixel.material.set_shader_parameter("lift",1.-.8*black)
	pixel.material.set_shader_parameter("haze",Vector3(.78,.83,.92)*sun)
	for m in lit():
		m.set_shader_parameter("daylight",sun)
		lights.feed(m)
		m.set_shader_parameter("winter",sim.winter)
		m.set_shader_parameter("fresh",weather.fresh)
		m.set_shader_parameter("fall",leaves)
	# The driver knows where the car is: its body keeps a hint of light of its own.
	var hint=.42 if paused and not home else .1
	car.panels.material.set_shader_parameter("daylight",sun.max(Vector3(.86,.93,1.1)*hint))
	car.panels.material.set_shader_parameter("lens",lights.lens)

func lit():
	return [scene.mat,scene.coast,car.panels.material,scene.settlement.intact]+scene.settlement.damaged

func inspect_car():
	camera.size=8.2
	camera.position=L.xyz(sim.p,.8)+camera.basis.z*53.-Vector3(2.8,0,0)
	jump_camera()
func on_action(what:String):
	# Switches that must not lift the fingers off the pedals.
	if what=="lights" or what=="torch":
		if what=="lights":lights.cycle()
		else:lights.torch=not lights.torch
		fx.play_sound("panel",.05,2.6)
		hud.queue_redraw()
		return
	hud.reset_input()
	if what=="restart" and walker.active:what="board"
	match what:
		"pixel":
			pixel_style=not pixel_style
			save_prefs()
		"leave":
			if can_walk():change_seat(false)
		"board":
			if walker.active and walker.can_board():change_seat(true)
		"home":
			snow_start=false
			paused=true
			hud.mode="home"
			restart(true)
			car.pose(sim.p,sim.yaw,.42,0.,0.,0.,.01,true)
			camera.size=7.6
			camera.position=L.xyz(sim.p,.82)+camera.basis.z*53.-Vector3(2.65,0,.35)
			jump_camera()
			car.reset_physics_interpolation()
			prepare_start()
		"pause":
			paused=true
			hud.mode="pause"
			if not walker.active:inspect_car()
			save_prefs()
		"play":
			camera.size=22.+sim.v.length()*.116
			camera.position=aim+camera.basis.z*53.
			jump_camera()
			paused=false
			hud.mode="drive"
			if walker.active:
				hud.mode="foot"
				view_on_foot(0.,true)
		"free","snow":
			snow_start=what=="snow"
			paused=false
			hud.mode="drive"
			restart()
			scene.drop_stock.call_deferred()
		"restart":
			paused=false
			hud.mode="drive"
			recover()
			camera.size=22.
			aim=L.xyz(sim.p)
			camera.position=aim+camera.basis.z*53.
			jump_camera()
		"sound":
			sound=not sound
			hud.music=sound
			save_prefs()
	pixel.visible=pixel_style and hud.mode!="home"
	pixel.material.set_shader_parameter("lines",234. if walker.active else 307.)
	fit_resolution()
	pixel.material.set_shader_parameter("hurt",0.)
	sky(0.)
	AudioServer.set_bus_mute(0,not sound or hud.mode=="pause")
	hud.queue_redraw()

# The pixel filter keeps about 300 rows. 3D is drawn at exactly that size, one render
# pixel per texel, instead of the full panel height (1242 rows on iPhone XS Max). With the
# camera snapped to that grid, still scenery rasterises identically from frame to frame.
# Menus and the plain view stay sharp.
func fit_resolution():
	var view=get_viewport()
	var size=Vector2(get_window().size)
	var lines=pixel.material.get_shader_parameter("lines")
	if pixel.visible and size.y>0.:
		# A hair over, so the renderer's truncation lands on exactly `lines` rows.
		view.scaling_3d_scale=clampf((lines+.02)/size.y,.05,1.)
		view.msaa_3d=Viewport.MSAA_DISABLED
	else:
		view.scaling_3d_scale=1.
		view.msaa_3d=Viewport.MSAA_2X
	# Same rounding as the renderer uses for the 3D buffer.
	pixel.material.set_shader_parameter("grid",(size*view.scaling_3d_scale).floor().max(Vector2.ONE))
	scene.coast.set_shader_parameter("sparkle",.1*(1.-view.scaling_3d_scale))

func _notification(what):
	if what==NOTIFICATION_WM_CLOSE_REQUEST:
		shutdown()
	if what==NOTIFICATION_APPLICATION_PAUSED or what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		if is_instance_valid(hud) and is_node_ready() and not paused:on_action("pause")

func shutdown():
	if not snow_search.is_empty():spawn("snow")
	scene.shutdown()
	fx.reset()
	paused=true
	engine_audio.stop()
	for stream in [sea,wind,distant,gull,rainfall,thunder]:
		if is_instance_valid(stream):stream.stop()
	await get_tree().create_timer(.12).timeout
	get_tree().quit()

func _exit_tree():
	scene.shutdown()
	if hud!=null:save_prefs()
	if is_instance_valid(engine_audio):engine_audio.stop()
	for s in [sea,wind,distant,gull,rainfall,thunder]:
		if is_instance_valid(s):s.stop()

func view_on_foot(dt,instant=false):
	var target=L.xyz(walker.hero.p,.81)
	aim=target if instant else aim.lerp(target,1.-exp(-dt*8.))
	camera.rotation=Vector3(deg_to_rad(-44.),walker.YAW,0.)
	camera.size=13.2
	camera.position=aim+camera.basis.z*53.
	if instant:jump_camera()

func step_on_foot(dt):
	var move=hud.stick
	var keys=Input.get_vector("ui_left","ui_right","ui_up","ui_down")
	keys+=Vector2(float(Input.is_key_pressed(KEY_D))-float(Input.is_key_pressed(KEY_A)),float(Input.is_key_pressed(KEY_S))-float(Input.is_key_pressed(KEY_W)))
	if keys.length()>.01:move=keys
	walker.step(dt,self,move)
	view_on_foot(dt)
	hud.queue_redraw()

func change_seat(boarding):
	hud.reset_input()
	fx.reset()
	paused=false
	if boarding:
		walker.exit()
		camera.rotation=Vector3(deg_to_rad(-53.),0.,0.)
		camera.size=22.
		aim=L.xyz(sim.p)
		camera.position=aim+camera.basis.z*53.
		jump_camera()
		hud.mode="drive"
	else:
		dust.clear()
		hud.mode="foot"
		walker.start(self)
		view_on_foot(0.,true)

# Step out anywhere once the car has nearly stopped.
func can_walk():
	return not walker.active and not paused and hud!=null and hud.mode=="drive" and sim.v.length()<2.5

# Chunks follow the camera target; the car sees the solids they bring.
var stream_tick:=0
func stream():
	stream_tick+=1
	if stream_tick%6==0:scene.update(Vector2(aim.x,aim.z))
	sim.solids_version=scene.version
