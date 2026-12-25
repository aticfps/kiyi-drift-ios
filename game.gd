extends Node3D
const L=preload("res://world/land.gd")
const Flyover=preload("res://world/flyover.gd")
const Genesis=preload("res://world/genesis.gd")
const Ledger=preload("res://world/ledger.gd")
var sim=preload("res://drive/handling.gd").new()
var scene=preload("res://world/world.gd").new()
var car=preload("res://drive/coupe.gd").new()
var dust=preload("res://drive/cloud.gd").new()
var birds=preload("res://world/gulls.gd").new()
var climate=preload("res://world/climate.gd").new()
var weather=preload("res://world/weather.gd").new()
var exposure=preload("res://world/exposure.gd").new()
# The free drive's own date while the snow mode runs on another.
var kept_time:=.35
var kept_felled={}
# Its world, and how the chunks with something felled came out (world/world.gd).
var kept_seed:int=Genesis.HOME
var kept_prints={}
# What the free drive has seen of the world; a survivor has a map of his own.
var kept_atlas=preload("res://drive/atlas.gd").new()
var look_wait:=0.
# Snow settled on the car, 0..1.
# Snow on the car (drive/coat.gd).
var coat=preload("res://drive/coat.gd").new()
var camera=Camera3D.new()
var light=DirectionalLight3D.new()
var aim=Vector3.ZERO
# How far back the camera stands. It makes no picture bigger or smaller; on a slope that
# rises towards it, it has to stand further off to be above the ground.
const BACK:=53.
var back:=BACK
var back_goal:=BACK
var look_ahead:=0.
# Camera positions written by the last two physics steps, and the value last shown.
var eye_from=Vector3.ZERO
var eye_to=Vector3.ZERO
var turn_from:=Vector2.ZERO
var turn_to:=Vector2.ZERO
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
var ambience
var snow_start=false
var walker=preload("res://drive/walker.gd").new()
const Stage=preload("res://drive/stage.gd")
var stage=Stage.new()
var score=preload("res://drive/score.gd").new()
var opening=preload("res://drive/opening.gd").new()
var closing=preload("res://drive/closing.gd").new()
var pixel=ColorRect.new()
var coarse=preload("res://drive/coarse.gd").new()
var pixel_style=true
var total_slide=0.
var skysound
var bolt
var veil=ColorRect.new()
var crackle
var fx=preload("res://drive/effects.gd").new()
var shake=0.
var parts=[]
var lights=preload("res://drive/lights.gd").new()
var life=preload("res://life/life.gd").new()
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
	camera.rotation.x=CAR_PITCH
	camera.current=true
	# The view is interpolated by hand so it can be snapped to the pixel grid afterwards.
	camera.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
	var recorder=EyeRecorder.new()
	recorder.game=self
	recorder.process_physics_priority=1000
	add_child(recorder)
	scene.build(self)
	for m in [scene.coast,scene.sward]:m.set_shader_parameter("tracks",sim.pack.texture)
	sim.surfaces=scene.obstacles
	sim.world=scene
	sim.frail=scene.breakage.frail
	add_child(car)
	car.build(scene.mat)
	add_child(birds)
	birds.build(scene.mat)
	add_child(dust)
	add_child(fx)
	add_child(walker)
	walker.setup(self)
	add_child(life)
	stage.setup(self)
	add_child(stage)
	exposure.setup(self)
	life.setup(self)
	var grade=CanvasLayer.new()
	grade.layer=0
	add_child(grade)
	coarse.setup(self)
	# Their shadows have to be there before the land is drawn.
	coarse.add_child(lights.casts)
	grade.add_child(coarse.sheet)
	coarse.add_child(pixel)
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
	skysound=preload("res://world/skysound.gd").new()
	add_child(skysound)
	ambience=preload("res://world/ambience.gd").new()
	add_child(ambience)
	add_child(score)
	bolt=preload("res://world/bolt.gd").new()
	add_child(bolt)
	crackle=player(preload("res://art/fire_loop.ogg"),-80)
	var batch=preload("res://world/batch.gd")
	for i in 20:
		var b=batch.new()
		b.box(Vector3.ZERO,Vector3(.11,.054,.21),[Color("242228"),Color("c5dfdf"),Color("fff6e7")][i%3])
		var piece=b.put(self,scene.mat,false)
		piece.hide()
		parts.append([piece,Vector3.ZERO,0.])
	if not preview:
		# Checks run headless: they neither read nor write the player's file.
		if DisplayServer.get_name()!="headless":config.load("user://driver.cfg")
		best=config.get_value("driver","best",0.)
		sound=config.get_value("driver","sound",true)
		var layer=CanvasLayer.new()
		add_child(layer)
		hud=preload("res://drive/touch.gd").new()
		hud.game=self
		layer.add_child(hud)
		hud.action.connect(on_action)
		var front=CanvasLayer.new()
		front.layer=20
		add_child(front)
		front.add_child(opening)
		front.add_child(closing)
		opening.land=coarse.show_land
		closing.land=coarse.show_land
		opening.over.connect(seen)
		hud.music=sound
		pixel_style=config.get_value("driver","pixel",true)
		close_view=config.get_value("driver","close",true)
		score.wanted=config.get_value("driver","music",true)
		hud.looks.read(config)
		read_world()
		climate.jump(kept_time)
		AudioServer.set_bus_mute(0,not sound)
	if preview:restart("beach" if "beach" in args else "free")
	else:
		# The menu stands in the world he will most likely go on in.
		hud.waiting=life.waiting()
		Ledger.recall()
		inhabit(life.peek.get("seed",Genesis.HOME) if not life.peek.is_empty() else kept_seed)
		life.arrival.place(life.peek.get("houses",[]))
		on_action("home")
		# The first time the game is opened, and never again unless he asks for it.
		if not config.get_value("driver","opening",false) and DisplayServer.get_name()!="headless":on_action("film")
	print("SCENE_READY ms=",Time.get_ticks_msec()-begin," solids=",sim.surfaces.size())

# The opening is over, or was passed over: the menu comes out of the dark.
func seen():
	hud.title.shown=0.
	score.play("menu")
	if DisplayServer.get_name()!="headless":
		config.set_value("driver","opening",true)
		save_prefs()

# --- Worlds -------------------------------------------------------------------------------

# Goes to the world of another seed. All that was made of this one is dropped first, and
# every thread that asks about the land comes home: from here on it answers otherwise.
func inhabit(code:int):
	if Genesis.fit(code)==L.SEED:return
	cutaway.clear()
	if hud!=null:hud.chart.leave()
	life.still()
	if hud!=null:hud.palette.settle()
	if not snow_search.is_empty():
		snow_halt=true
		WorkerThreadPool.wait_for_task_completion(snow_search[0])
		snow_halt=false
		snow_search=[]
	scene.depart()
	Genesis.use(code)
	Ledger.recall()
	climate.known.clear()
	climate.refresh()
	spawns={}
	felt_at=Vector2.INF
	dust.clear()

# Which world an entry of the menu leads to; 0 if it does not matter.
func world_of(what:String)->int:
	match what:
		"free","snow":return kept_seed
		"life_made":return life.next_seed
		"life":return life.seed_in(life.file)
		"creative":return life.next_seed if life.next_seed>0 else life.seed_in(life.creative.file_of(life.file) if life.file!="" else "")
	return 0

# The free drive moves to another world: its trees and its map begin anew.
func settle_free(code:int):
	if Genesis.fit(code)==kept_seed:return
	kept_seed=Genesis.fit(code)
	kept_felled={}
	kept_prints={}
	kept_atlas.clear()
	save_prefs()

# Shown while the land of another world is made: that takes a few seconds.
var moving_to:=0

# Where a mode starts: a gravel road near the world origin, or the nearest snowy road.
var spawns={}
func spawn(kind:String)->Array:
	if spawns.has(kind):return spawns[kind]
	if kind=="snow" and not snow_search.is_empty():
		WorkerThreadPool.wait_for_task_completion(snow_search[0])
		spawns.snow=snow_search[1].spot
		snow_search=[]
		return spawns.snow
	var spot=first_road()
	if kind=="snow":spot=snowy_road()
	elif kind=="title":
		var found=Stage.road()
		if not found.is_empty():spot=found
	elif kind=="beach":
		var q=L.find(spot[0],24.,60,func(q):
			var d=L.shore_distance(q)
			return d>3. and d<6. and L.alpine(q)<.1)
		if q!=Vector2.INF:spot=[q,L.shore_normal(q).orthogonal()]
	spawns[kind]=spot
	return spot

# The nearest gravel road, or any road at all: other worlds may begin in the sea.
func first_road()->Array:
	for kind in [[L.GRAVEL,3],[-1,3],[L.GRAVEL,9],[-1,14]]:
		var spot=L.road_spot(Vector2.ZERO,kind[0],kind[1])
		if spot[0]!=Vector2.ZERO:return spot
	return [life.Keeper.ashore(Vector2.ZERO),Vector2.UP]

func snowy_road()->Array:
	for ring in 12:
		if snow_halt:return [Vector2.ZERO,Vector2.UP]
		for dx in range(-ring,ring+1):
			for dy in range(-ring,ring+1):
				if maxi(absi(dx),absi(dy))!=ring:continue
				for e in L.edges_of(dx,dy):
					var pts:PackedVector2Array=e.pts
					for k in range(2,pts.size()-2,3):
						# On a level stretch: nobody wants to begin on a steep icy one.
						if L.alpine(pts[k])>.97 and absf(e.hs[k+1]-e.hs[k-1])<.05*pts[k+1].distance_to(pts[k-1]):return [pts[k],(pts[k+1]-pts[k]).normalized()]
	return first_road()

# While the menu is up, get both starting places ready and draw every effect once, too
# small to see. Otherwise the first second of driving pays for all of it.
var warmed:=false
func prepare_start():
	if DisplayServer.get_name()=="headless":return
	# The living one goes on where he stood.
	if life.peek.get("seed",0)==L.SEED and life.peek.yard.is_empty():scene.prefetch(life.peek.at,70.)
	var own=L.SEED==kept_seed
	if own:scene.prefetch(spawn("free")[0],70.)
	if own and spawns.has("snow"):scene.prefetch(spawns.snow[0],70.)
	elif own and snow_search.is_empty():
		var found={}
		snow_search=[WorkerThreadPool.add_task(func():
			found.spot=snowy_road()
			snow_found.call_deferred(found)),found]
	if warmed:return
	warmed=true
	# After on_action has set up the menu's own view.
	warm_up.call_deferred()

# The search for a snowy road takes most of a second, so it runs on a worker: [task, result].
var snow_search=[]
var snow_halt:=false
func snow_found(which):
	if hud.mode=="home" and not snow_search.is_empty() and is_same(snow_search[1],which):scene.prefetch(spawn("snow")[0],70.)

func warm_up():
	var tiny=Node3D.new()
	add_child(tiny)
	tiny.position=aim
	var speck=preload("res://world/batch.gd").new()
	speck.box(Vector3.ZERO,Vector3.ONE*.0005,Color.BLACK)
	speck.put(tiny,scene.settlement.intact)
	speck.put(tiny,dust.ruts,false)
	speck.put(tiny,life.house.mat)
	speck.put(tiny,bolt.material_override,false)
	dust.warm(tiny)
	life.warm(aim)
	walker.show()
	walker.hero.body.position=aim
	walker.hero.body.scale=Vector3.ONE*.001
	# Graphics drivers prepare each material per kind of target, and driving in pixel view
	# draws without antialiasing at another size. Show that for a few covered frames.
	var cover=CanvasLayer.new()
	cover.layer=10
	add_child(cover)
	for m in hud.chart.materials()+[veil.material]:
		var dot=ColorRect.new()
		dot.material=m
		dot.size=Vector2.ONE
		cover.add_child(dot)
	var sheet=ColorRect.new()
	sheet.color=ProjectSettings.get_setting("application/boot_splash/bg_color")
	sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cover.add_child(sheet)
	pixel.visible=true
	veil.show()
	fit_resolution()
	lights.casts.warm(walker.figure)
	for i in 3:await get_tree().process_frame
	tiny.queue_free()
	cover.queue_free()
	walker.hero.body.scale=Vector3.ONE
	if not walker.active:walker.hide()
	life.cool()
	if hud.mode=="maker":veil.hide()
	show_pixels()

func place_car(spot:Array):
	sim.reset(spot[0],Vector2.UP.angle_to(spot[1]))
	scene.update(spot[0],70.)

# Where the person is, on foot or at the wheel.
func here()->Vector2:
	if life.on:return life.here()
	return walker.hero.p if walker.active else sim.p

func atlas():
	return life.atlas if not at_large() else kept_atlas

# The free drive, whether anybody lives in it or not (life/creative.gd, ride).
func at_large()->bool:
	return not life.on or life.creative.ride!=""

func has_lamp()->bool:
	return not life.on or life.has("flashlight") or life.fight.lamp()

# Survival: on foot, without a car, with its own date and its own fallen trees.
# The free drive with all that lives: around the car that restart() has put on the road.
func drive_out(way:String):
	life.creative.begin(way)
	life.enter(false)
	life.time=climate.time
	life.began=life.time
	if way=="free":life.felled=kept_felled
	scene.windfall.use(life.felled,life.yard,kept_prints if way=="free" else {})
	scene.breakage.use(life.wrecked)
	scene.settlement.use(life.scars)
	life.creative.seat()
	life.cars.look_out()
	life.dress()
	walker.exit()
	hud.mode="drive"
	view_on_car(0.,true)
	car.reset_physics_interpolation()

func start_life(fresh:bool):
	fx.reset()
	skysound.quiet()
	shake=0.
	for part in parts:
		part[0].hide()
		part[2]=0.
	scene.settlement.restore(scene)
	dust.clear()
	hud.reset_input()
	var p=life.enter(fresh)
	var high:float=life.high
	set_date(life.time)
	scene.windfall.use(life.felled,life.yard,life.keeper.prints,life.keeper.beside)
	scene.breakage.use(life.wrecked)
	scene.settlement.use(life.scars)
	weather.reset(climate)
	exposure.clear()
	sim.pack.clear()
	stand_at(p,high)
	if life.keeper.set_free():
		p=life.at
		stand_at(p)
	life.settle_in()
	if life.body.asleep:life.body.asleep=false
	view_on_foot(0.,true)
	life.save()

# On his feet at this place, with the land around it ready.
# high: how high, if that is on a deck.
func stand_at(p:Vector2,high:=-INF):
	sim.reset(p,0.)
	scene.update(p,70.)
	car.hide()
	life.cars.shown=null
	life.cars.look_out()
	life.cars.show_near(p)
	walker.extra.append_array(life.cars.discs(p))
	life.go_in(p)
	walker.start(self,p,high)
	walker.dusted=0.
	life.dress()
	walker.hero.body.visible=not life.hidden()

# The creative mode: somewhere else at once, on foot or with the car he sits in.
func move_to(p:Vector2):
	hud.reset_input()
	fx.reset()
	dust.clear()
	if life.driving():
		var spot=L.find(p,3.,30,func(q):return L.dist(q)>3. and L.slope(q).length()<.4 and not scene.solids_near(q,5.).any(func(o):return q.distance_to(Vector2(o.x,o.y))<o.z+2.8))
		if spot!=Vector2.INF:p=spot
		scene.update(p,70.)
		sim.reset(p,sim.yaw)
		sim.pack.clear()
		life.cars.from=p
		life.cars.look_out()
		car.pose(p,sim.yaw,0.,0.,0.,0.,.01,true)
		car.reset_physics_interpolation()
		view_on_car(0.,true)
	else:
		life.stop()
		if not life.home.is_empty():life.step_out()
		life.low=false
		life.swimming=false
		life.house.drop()
		life.builds.leave_off()
		walker.lift=0.
		life.at=p
		stand_at(p)
		view_on_foot(0.,true)
	feel(p)
	life.look=0.
	life.sense=0.
	life.save()

func restart(where:="free"):
	walker.exit()
	car.show()
	fx.reset()
	scene.settlement.restore(scene)
	total_slide=0.
	shake=0.
	car.panels.repair()
	car.sag=[0.,0.,0.,0.]
	skysound.quiet()
	# Snow mode is a morning in the middle of winter; the free drive keeps its own date.
	set_date(WINTER_DRIVE if snow_start else kept_time)
	# What lies felled belongs to its own world; the menu may stand in another.
	var own=L.SEED==kept_seed and not snow_start
	scene.windfall.use(kept_felled if own else {},{},kept_prints if own else {})
	scene.breakage.use({})
	weather.reset(climate)
	exposure.clear()
	coat.clear()
	for part in parts:
		part[0].hide()
		part[2]=0.
	drift_length=0.
	distance=0.
	grace=0.
	if hud:hud.reset_input()
	place_car(spawn("snow" if snow_start else where))
	car.pose(sim.p,sim.yaw,0.,0.,0.,0.,.01,true)
	sky(0.)
	dust.clear()
	for m in [scene.coast,scene.sward]:m.set_shader_parameter("track_corner",Vector2(9999.,9999.))
	view_on_car(0.,true)
	car.reset_physics_interpolation()

# Aracı toparla: the car is mended and set straight where it stands; the world stays.
func recover():
	fx.reset()
	car.panels.repair()
	car.sag=[0.,0.,0.,0.]
	coat.clear()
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
	if closing.running:return
	if paused:
		if hud and opening.running:return
		if hud and hud.mode in ["home","maker","worlds"]:
			birds.tick(dt,sim.p)
			if hud.mode!="maker":stage.tick(dt)
			hud.title.tick(dt)
			hud.refresh()
		return
	advance(dt)
	look_wait-=dt
	if look_wait<=0. and hud!=null:
		look_wait=.3
		atlas().look(self)
	scene.settlement.tick(dt)
	scene.breakage.tick(dt)
	fx.tick(dt)
	stream()
	storm_damage(dt)
	tread_snow()
	if walker.active:
		step_on_foot(dt)
		return
	controls()
	var velocity=sim.v
	if life.on and sim.power<=0. and gas>0. and life.cars.driving.on==false and sim.forward_speed<.5:gas=0.
	sim.step(dt,gas,steer,braking)
	if sim.sunk>0.:
		sinking(dt)
		if walker.active:return
	if life.on:
		life.cars.drive(dt,gas,velocity)
		life.ride(dt)
		if walker.active:return
	engine_audio.tick(dt,sim,gas,false,braking)
	for b in sim.broke:
		var sound=scene.breakage.strike(b[0],b[1],b[2])
		if sound!="":fx.give_way(sound,b[2])
		if b[2]>4.:scatter_parts(Vector3(b[0].x,Flyover.y(Vector2(b[0].x,b[0].y),Flyover.level)+.5,b[0].y),mini(8,int(b[2]*.5)))
	if sim.hit>.45:
		var object=scene.settlement.entries.get(sim.struck)
		var kind=object.kind if object!=null else ("wood" if sim.struck.z<.25 else "solid")
		fx.collide(sim.hit,absf(velocity.cross(sim.inward.rotated(sim.yaw))),kind)
	if sim.energy>0.:
		scene.settlement.strike(sim,scene)
		car.panels.crush(sim.point,sim.inward,sim.energy,car.axles)
		shake=.26*sqrt(sim.energy)
		if sim.hit>6.:
			var impact=Flyover.xyz(sim.p+sim.point.rotated(sim.yaw),.83)
			scatter_parts(impact,mini(20,int(sim.hit*1.15)))
		for lamp in sim.smashed:
			scatter_parts(Flyover.xyz(sim.p+lamp.rotated(sim.yaw),.8),7)
			fx.play_sound("shards",.2,1.35)
	for part in parts:
		if part[2]<=0.:continue
		part[2]-=dt
		var node=part[0]
		part[1].y-=dt*12.
		node.position+=dt*part[1]
		node.rotate_x(dt*9.)
		var floor_y=Flyover.y(Vector2(node.position.x,node.position.z),node.position.y+.5)+.06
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
	car.pose(sim.p,sim.yaw,sim.steering,sim.forward_speed,sim.longitudinal,sim.side_acc,dt,false,sim.powder,sim.spin,braking,sim.springs)
	if sim.burst>=0:blow_out(sim.burst)
	if sim.springs.spill.over():rolling(dt)
	if sim.landed>3.5:shake=maxf(shake,.05*minf(sim.landed-2.5,4.))
	if sim.springs.spill.over() or sim.sunk>0.:pass
	elif sim.frost>.01 and not sim.flying:
		sim.pack.print_wheels(car.marks,sim.slip,L.snow_depth(sim.p,climate.depth))
	elif not sim.flying and not sim.on_deck and L.ground_kind(sim.p)==L.GRASS:
		# Wheels lay the grass flat.
		sim.pack.print_wheels(car.marks,sim.slip)
	elif not sim.pack.last.is_empty():sim.pack.last.clear()
	dust.damp=weather.wetness
	dust.tick(dt,car,sim,gas)
	dust.exhaust(dt,car,sim,gas,climate.air_at(felt_chill))
	car.wipe(dt,sim.power>0. and weather.rain+weather.snowfall>.06)
	doorway.tick(dt,self)
	birds.tick(dt,sim.p)
	view_on_car(dt)
	shake=move_toward(shake,0.,dt*.91)
	camera.position+=Vector3(sin(sim.elapsed*78.),0,cos(sim.elapsed*97.))*shake
	if hud:hud.refresh()
	if preview and "trace" in args and Engine.get_physics_frames()%60==0:
		print("%.2f | %6.2f,%6.2f | %.2f speed %.1f angle %.2f slip %.2f" % [sim.elapsed,sim.p.x,sim.p.y,L.dist(sim.p),sim.v.length(),sim.yaw,sim.slip])
	

# On its side, on its roof: every corner that comes down is heard, seen and felt.
var scrape:=0.
func rolling(dt:float):
	var o=sim.springs.spill
	scrape-=dt
	if o.blow>1.4:
		var hard=clampf((o.blow*o.blow-2.)/45.,0.,1.)
		# Not always the same place along the car: where it is in its turn decides.
		var along=lerpf(car.Makes.KINDS[car.kind].seams[1],car.Makes.KINDS[car.kind].seams[2],.5+.5*sin(o.turned*17.+o.time*5.)) if o.spot.y>1.2 else 1.5*sin(o.turned*11.+o.time*3.)
		car.panels.bash(Vector3(o.spot.x,o.spot.y,along),.12+.4*hard)
		fx.collide(4.5+o.blow*1.5,0.,"solid")
		shake=maxf(shake,.05+.16*hard)
		var at=Vector2(0.,along).rotated(sim.yaw)
		scatter_parts(Flyover.xyz(sim.p+at,.25),2+int(hard*9.))
		if hard>.25 and o.spot.y>1.2 and scrape<=0.:fx.play_sound("shards",.25,.95)
		if life.on:life.jolted(clampf(o.blow*o.blow/62.,0.,1.))
	if o.rub>2.5 and scrape<=0.:
		scrape=.32
		fx.layer("grind",.1+.2*smoothstep(2.,12.,o.rub),randf_range(.85,1.05))
		if (sim.on_deck or L.ground_kind(sim.p)!=L.GRASS) and sim.frost<.3:scatter_parts(Flyover.xyz(sim.p,.1),2)
	if o.lies and life.on:life.cars.toppled()

# Back on its wheels, with a groan and a thud.
func set_right():
	if not sim.springs.spill.lies:return
	sim.set_right()
	fx.play_sound("grind",.2,.7)

# A car in deep water: the splash, what bubbles up, and how it ends. Survivors get out through
# the window, whoever drives freely stands on the road again.
func sinking(dt:float):
	var was=sim.sunk-dt
	var side=Vector2.RIGHT.rotated(sim.yaw)
	if was<=.002:
		engine_audio.shut()
		sim.power=0.
		fx.play_sound("splash",.9,.55)
		fx.layer("splash",.7,.8,.12)
		fx.layer("panel",.35,.6)
		shake=.12+.02*minf(8.,sim.plunged)
		for i in 34:
			var way=Vector2.from_angle(TAU*i/34.+randf()*.3)
			var from=sim.p+Vector2(way.x*sim.body.x,way.y*sim.body.y).rotated(sim.yaw)
			way=way.rotated(sim.yaw)
			dust.puff(Vector3(from.x,.1,from.y),Vector3(way.x,0,way.y)*randf_range(1.,4.4)+Vector3.UP*randf_range(1.2,4.8),randf_range(.45,1.),randf_range(.16,.42),.8)
		if life.on:life.cars.plunged()
	if int(was*7.)!=int(sim.sunk*7.) and sim.sunk<8.5:
		# The air goes out of it.
		var at=sim.p+side*randf_range(-.9,.9)+Vector2.UP.rotated(sim.yaw)*randf_range(-1.9,1.9)
		dust.puff(Vector3(at.x,.05,at.y),Vector3(0,.5,0),.7,randf_range(.2,.45),.7*smoothstep(9.,5.,sim.sunk))
	if int(was*1.1)!=int(sim.sunk*1.1) and sim.sunk>1. and sim.sunk<8.:fx.play_sound("splash",.12,randf_range(.5,.7))
	if life.on and not life.creative.on:
		if walker.active:
			if sim.sunk>8.5:
				sim.sunk=0.
				life.cars.drowned()
		elif sim.sunk>4.6 and life.over=="":change_seat(false)
	elif sim.sunk>5.2:
		sim.haul()
		if at_large():sim.power=1.
		if life.driving():life.creative.dry()
		if walker.active:return
		dust.leave()
		car.pose(sim.p,sim.yaw,0.,0.,0.,0.,0.,true)
		car.reset_physics_interpolation()
		car.body.reset_physics_interpolation()

func settle_car(dt:float):
	if sim.sunk>0.:
		sim.step(dt,0.,0.,true)
		car.pose(sim.p,sim.yaw,0.,0.,0.,0.,dt,false,0.,0.,true,sim.springs)
		sinking(dt)
		return
	if not sim.springs.spill.righting>0.:return
	sim.step(dt,0.,0.,true)
	car.pose(sim.p,sim.yaw,0.,0.,0.,0.,dt,false,0.,0.,true,sim.springs)
	if not sim.springs.spill.over():
		fx.play_sound("panel",.4,.8)
		dust.settle(sim.p)

# A tyre goes: a bang, rags of rubber, and the car limps from here on.
func blow_out(i:int):
	if life.on:
		if not life.cars.puncture(i):return
	else:
		sim.flats[i]=1.
		car.sag[i]=.1
	fx.play_sound("report_soft",.7,.62)
	fx.layer("panel",.5,1.3,.03)
	fx.layer("grind",.2,.8,.12)
	scatter_parts(Flyover.xyz(car.marks[i],.3),6)
	sim.turn+=(.5 if i>1 else -.5)*smoothstep(4.,16.,absf(sim.forward_speed))

# What a severe storm breaks near the player, with its noise.
func storm_damage(dt:float):
	var eye=here()
	# A survivor out in the storm is not spared, and hears it crack first.
	var keep=[] if life.on else [sim.p,eye]
	for e in scene.windfall.tick(dt,climate,weather.shove,eye,keep):
		var near=1.-smoothstep(6.,58.,eye.distance_to(e[1]))
		match e[0]:
			"crack","pole":
				fx.play_sound("wood",.12+.6*near,.62)
			"land":
				fx.play_sound("wood",.1+.55*near,.44)
				fx.play_sound("panel",.05+.4*near*near,.42)
				shake=maxf(shake,.1*near*near)
				if walker.active:
					if life.on:life.struck(e[1],e[3])
				else:crushed(e[1],e[3])

# A trunk that comes down on the car. It cannot be aimed there, only driven under.
func crushed(from:Vector2,to:Vector2):
	var at=Geometry2D.get_closest_point_to_segment(sim.p,from,to)
	if at.distance_to(sim.p)>1.5:return
	sim.damage=minf(1.,sim.damage+.16)
	car.panels.crush((at-sim.p).rotated(-sim.yaw),-(to-from).normalized().rotated(-sim.yaw),.3,car.axles)
	scatter_parts(Flyover.xyz(sim.p,1.),9)
	fx.play_sound("crush",.5,.9)
	shake=.22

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
	if hud!=null and hud.mode=="wand":hud.palette.tick()
	if paused:meter.pause()
	else:meter.frame()
	place_camera()
	# Walls keep some of it out.
	var muffled=outside()
	crackle.volume_db=linear_to_db(maxf(.00001,maxf(life.fire_near()*.8,life.blaze.loud(here())*1.5 if life.on else 0.)*muffled))
	var alive=not paused and not closing.running or hud.mode=="home" and not opening.running
	if alive:skysound.tick(dt,self)
	if fx.bang:
		fx.bang=false
		ambience.hush=dt+24.
	score.tick(dt)
	ambience.tick(dt,here(),climate,weather,muffled,alive)
	if not paused:
		lights.casts.begin()
		walker.draw(dt,self)
		life.draw(dt)
	if not paused or staged():paint()
	if not paused:scene.collect()
	if not sim.pack.tiles.is_empty():sim.pack.upload([scene.coast,scene.sward],here(),dt)
	if not paused:dust.draw_puffs()
	if paused or walker.active:
		engine_audio.silence()
		return

	if preview and sim.elapsed>13.9:
		var gain=linear_to_db(maxf(.0001,(14.12-sim.elapsed)/.22))
		for stream in engine_audio.players()+ambience.beds.values()+skysound.beds.values():
			stream.volume_db+=gain
			if sim.elapsed>=14.12 and stream.playing:stream.stop()
	if preview and sim.elapsed>=14.4:get_tree().quit()

func save_prefs():
	if DisplayServer.get_name()=="headless":return
	config.set_value("driver","best",best)
	config.set_value("driver","sound",sound)
	config.set_value("driver","pixel",pixel_style)
	config.set_value("driver","close",close_view)
	config.set_value("driver","music",score.wanted)
	if hud:hud.looks.write(config)
	write_world()
	config.save("user://driver.cfg")

# What the free drive remembers of its world: the date and the trees that are down.
func write_world():
	config.set_value("driver","time",kept_time)
	config.set_value("world","felled",kept_felled)
	config.set_value("world","seed",kept_seed)
	var marks={}
	for k in kept_felled:if kept_prints.has(k):marks[k]=kept_prints[k]
	config.set_value("world","prints",marks)
	config.set_value("world","map",kept_atlas.pack())

func read_world():
	# Builds before 17 stored a season and a five-minute day that began at sunrise.
	var old=clampi(config.get_value("driver","season",0),0,3)*climate.SEASON_DAYS+fposmod(config.get_value("driver","cycle",.1)+.25,1.)
	kept_time=maxf(0.,float(config.get_value("driver","time",old)))
	var down=config.get_value("world","felled",{})
	if down is Dictionary:kept_felled=down
	kept_seed=Genesis.fit(int(config.get_value("world","seed",Genesis.HOME)))
	var marks=config.get_value("world","prints",{})
	if marks is Dictionary:kept_prints=marks
	var map=config.get_value("world","map",{})
	if map is Dictionary:kept_atlas.unpack(map)

func sky(dt):
	advance(dt)
	paint()

# A morning with deep snow on the ground.
const WINTER_DRIVE:=20.42
func set_date(t:float):
	if absf(climate.time-t)>.0001:climate.jump(t)
	scene.windfall.today=climate.time

# Skip ahead from the pause screen, or to the next season's fourth day, or to just before
# the next severe storm. The weather there is the weather that would have come anyway.
func skip(what:String):
	if not at_large():return
	var t=climate.time
	match what:
		"later":t+=.25
		"season":t=(floorf(t/climate.SEASON_DAYS)+1.)*climate.SEASON_DAYS+3.+fposmod(t,1.)
		"storm":t=climate.next_wild(t+.04)-.035
	if life.on:life.creative.jump_to(t)
	else:set_date(t)
	if not snow_start:kept_time=climate.time
	weather.reset(climate)
	exposure.clear()
	sim.pack.clear()
	coat.clear()

# How cold and how damp it is where the camera looks; asked again after a few metres.
var felt_at:=Vector2.INF
var felt_chill:=225.
var felt_damp:=.5
# How freely the wind gets there, 0..1: coasts, ridges and bare plains.
var felt_open:=.5
func feel(where:Vector2):
	if where.distance_squared_to(felt_at)<9.:return
	felt_at=where
	felt_chill=L.cold(where)
	felt_damp=maxf(smoothstep(-.29,.29,L.n_moist.get_noise_2dv(where)),1.-smoothstep(8.,156.,L.shore_distance(where)))
	var s=L.sample(where)
	felt_open=clampf(.38+.45*(1.-smoothstep(10.,260.,L.shore_distance(where)))+.5*s[9]+.35*smoothstep(20.,90.,s[0])-.38*s[3]-.22*L.urban(where),0.,1.)

# Looks along the lower edge of the picture for ground, and rocks on it, higher than the
# line of sight.
func stand_off(dt:float,at_once:=false):
	look_ahead-=dt
	if look_ahead<=0. or at_once:
		look_ahead=.3
		back_goal=BACK
		# There are hills everywhere: none may come between the camera and the ground it shows.
		var z=camera.basis.z
		var side=camera.basis.x
		for edge in [-1.05,-.5,0.,.5,1.05]:
			var from=aim+side*edge*camera.size-camera.basis.y*camera.size*.5
			for t in range(24,120,8):
				var q=from+z*t
				if L.base_height(Vector2(q.x,q.z))>q.y-7.:back_goal=maxf(back_goal,t+34.)
		# A tall house beside him reaches up toward the camera; none of it may be cut away by that.
		var high=camera.basis.y
		var half=camera.size*.5
		for it in cutaway.tall:
			var s=it.build
			if it.gone or cutaway.down.has(s.p):continue
			var foot=Vector3(s.p.x,s.y,s.p.y)-aim
			var wide=Vector2(s.w,s.d).length()*.5
			if absf(foot.dot(side))>half*2.3+wide:continue
			var up=minf(cutaway.top_of(s)-s.y+cutaway.rise_of(s),(half-foot.dot(high)+wide)/high.y)
			if up>0.:back_goal=maxf(back_goal,foot.dot(z)+up*z.y+wide*Vector2(z.x,z.z).length()+22.)
	back=back_goal if at_once else lerpf(back,back_goal,1.-exp(-dt*(6. if back_goal>back else .7)))
	camera.far=back+71.
	light.directional_shadow_max_distance=back+23.

# A severe storm in its gusts, m/s.
const GALE:=27.
# The clock and the weather feed the tyre model, so they advance with physics.
func advance(dt):
	climate.advance(dt*life.haste*life.creative.sun())
	# The evening behind the menu is nobody's.
	if not snow_start and not stage.on and at_large():kept_time=climate.time
	advance_sky(dt)
	exposure.tick(dt)
	storm_light(dt,Vector2(aim.x,aim.z))
	sim.snow=climate.depth
	sim.gale=weather.shove*GALE
	var falling=weather.snowfall
	# New snow fills the tracks, the sooner the shallower they are; when it is gone so are they.
	var lying=climate.snow_over(felt_chill)
	walker.in_snow=.27*smoothstep(8.,50.,lying)*(1.-.6*float(life.on and life.has("snowshoes")))
	# Grass that was trodden down needs about half a day to stand up again.
	if lying<.3 and not sim.pack.tiles.is_empty():sim.pack.fill(.0006,dt)
	elif falling>.02:sim.pack.fill(falling*(.024+.05*climate.severe)/clampf(lying,3.,30.)*3.,dt)
	wear_snow(dt)

# The air over the place in view: also what the menu needs of it (drive/stage.gd).
func advance_sky(dt:float):
	var where=Vector2(aim.x,aim.z)
	feel(where)
	weather.follow(where,camera.size,camera.rotation.y)
	weather.tick(dt,climate,felt_chill,felt_damp,felt_open)

# The menu is up, over a living scene.
func staged()->bool:
	return hud!=null and stage.on and not opening.running and hud.mode in ["home","worlds"]

# Lightning that comes down close by finds the tallest thing there, and thunder arrives.
var split:=[]
func storm_light(dt:float,where:Vector2):
	var sky=weather.sky
	for f in sky.fresh:
		var goal=scene.windfall.tallest(in_view(f.seed),where)
		f.p=goal[0]
		f.side=(f.p-where).angle()
		f.far=f.p.distance_to(where)
		bolt.strike(f,L.xyz(f.p,goal[1]),camera.basis.z)
		ambience.hush=30.
		# Half of the trees it hits do not stand that.
		if goal.size()>2 and f.seed%2==0:split=[.25,goal[2],goal[3]]
		if life.on:
			life.sound(f.p,70.)
			life.deeds.lightning(f.p)
	sky.fresh.clear()
	if not split.is_empty():
		split[0]-=dt
		if split[0]<=0.:
			var key=split[1]
			var entry=scene.chunks.get(key)
			var i=split[2]
			split=[]
			if entry!=null and entry.trees.size()>i and not entry.down.has(i):
				var tree=entry.trees[i]
				var away=(tree[0]-where).normalized()
				if scene.windfall.fits(tree,away,[here(),sim.p]):
					scene.windfall.bring_down(key,i,away)
					fx.play_sound("wood",.6,.6)
	for f in sky.heard:
		if f.far<60.:shake=maxf(shake,.12)
		life.hush.thunder(f.far)
		if sound:skysound.thunder(f,outside(),Vector2.from_angle(f.side).dot(Vector2(camera.basis.x.x,camera.basis.x.z)))

# Somewhere on the ground in view, but not at his feet.
func in_view(seed_:int)->Vector2:
	var dice=RandomNumberGenerator.new()
	dice.seed=seed_
	var screen=get_viewport().get_visible_rect().size
	var right=Vector2(camera.basis.x.x,camera.basis.x.z)
	var up=Vector2(-camera.basis.z.x,-camera.basis.z.z).normalized()
	var tilt=maxf(.3,absf(camera.basis.z.y))
	var middle=Vector2(aim.x,aim.z)
	var p=middle
	for i in 12:
		p=middle+(right*dice.randf_range(-.43,.43)*screen.x/maxf(1.,screen.y)+up*dice.randf_range(-.34,.2)/tilt)*camera.size
		if p.distance_to(here())>8.:break
	return p

# What walls or the car leave of the sounds outside.
func outside()->float:
	if life.depths.below:return 0.
	if hud.mode!="home" and not walker.active:return .5
	return .4 if life.hidden() else (1.-.55*life.indoors if life.on else 1.)

# What the weather, the warmth of the car and the wind of driving do to the snow on it.
var last_v:=Vector2.ZERO
func wear_snow(dt:float):
	var drives=not walker.active
	var hours=dt*life.haste*life.creative.sun()*24./climate.DAY_SECONDS
	var out=not drives and life.on and life.cars.roofed
	var around={"fall":0. if out else climate.snow_rate()*climate.snow_share(climate.air_at(felt_chill)),"air":climate.air_at(felt_chill),"rain":0. if out else weather.rain,"sun":0. if out else maxf(0.,climate.sun)*(1.-climate.cloud),"gale":0. if out else weather.shove.length()*GALE}
	# Slowing down pushes the slab on the roof forward.
	var push=(sim.v-last_v).dot(Vector2.UP.rotated(sim.yaw))/maxf(dt,.001) if drives else 0.
	last_v=sim.v
	coat.step(dt,hours,around,sim.v.length() if drives else 0.,push if absf(push)<30. else 0.,drives and sim.power>0.,sim.powder if drives else 0.)
	if sim.hit>2. and drives:coat.jolt(sim.hit*.05)
	elif sim.landed>2.5 and drives:coat.jolt(sim.landed*.06)
	if coat.blown<=0. and coat.slid.is_empty():return
	var along=Vector2.UP.rotated(sim.yaw)
	var high=car.Makes.KINDS[car.kind].high[1]
	if coat.blown>.012 and randf()<minf(.6,coat.blown*9.):
		var from=sim.p-along*randf_range(-.4,1.6)+along.orthogonal()*randf_range(-.7,.7)
		dust.cast_off(Flyover.xyz(from,high),Vector3(sim.v.x,0.,sim.v.y)*.45,coat.blown*20.,1 if randf()<.4 else 0)
	for s in coat.slid:
		var from=sim.p+along*(1.3 if s[2]>0. else (-1.6 if s[2]<0. else 0.))
		var way=sim.v+along*s[2]*1.5
		for i in clampi(int(s[1]*.4),1,4):dust.cast_off(Flyover.xyz(from+along.orthogonal()*randf_range(-.8,.8),high*.8),Vector3(way.x,0.,way.y),s[1],clampi(int(s[1]*.7),2,8))
		if s[1]>4.:fx.play_sound("thud",.16,1.5)

# Everyone afoot near the camera leaves tracks in the snow.
func tread_snow():
	if climate.snow_over(felt_chill)<1.:
		if walker.active and not life.hidden() and not (walker.room!=null and walker.room.inside) and walker.lift>-.05 and not walker.on_deck() and L.ground_kind(walker.hero.p)==L.GRASS:
			sim.pack.tread(walker.trod,walker.hero.p,.13,Vector2(.16,.24),.36,0.,110,90)
		return
	var eye=here()
	if walker.active and not life.hidden() and not (walker.room!=null and walker.room.inside) and walker.lift>-.05 and not walker.on_deck():
		sim.pack.tread(walker.trod,walker.hero.p,.11,Vector2(.075,.16),.38 if walker.going<3. else .62,L.snow_depth(walker.hero.p,climate.depth))
	if not life.on:return
	for z in life.undead.list+life.folk.list:
		if z.p.distance_squared_to(eye)>700. or z.get("floor",-1)>=0:continue
		sim.pack.tread(z.get_or_add("trod",[]),z.p,.12,Vector2(.08,.17),.36,climate.snow_over(felt_chill))
	for h in life.wild.herds.values():
		for a in h.list:
			if a.p.distance_squared_to(eye)>700. or a.air>.05 or a.speed<.05:continue
			var wide=life.wild.Beasts.WHAT[a.kind].body.x*a.size
			sim.pack.tread(a.get_or_add("trod",[]),a.p,wide*.22,Vector2.ONE*(.05+.05*wide),clampf(wide*.45,.16,.55),climate.snow_over(felt_chill),170)

# Who stands in the grass near the middle of the view: x, z, reach. The car counts twice.
func in_the_grass()->PackedVector4Array:
	var out=PackedVector4Array()
	var eye=here()
	if car.visible:
		var way=Vector2.UP.rotated(sim.yaw)
		for k in [1.15,-1.15]:out.append(Vector4(sim.p.x+way.x*k,sim.p.y+way.y*k,1.25,0.))
	if walker.active and not life.hidden():out.append(Vector4(walker.hero.p.x,walker.hero.p.y,.42,0.))
	if life.on:
		for z in life.undead.list+life.folk.list:
			if out.size()>=8:break
			if z.p.distance_squared_to(eye)<300. and z.get("floor",-1)<0:out.append(Vector4(z.p.x,z.p.y,.42,0.))
		for h in life.wild.herds.values():
			for a in h.list:
				if out.size()>=8:break
				if a.p.distance_squared_to(eye)<300. and a.air<.05:out.append(Vector4(a.p.x,a.p.y,.3+.45*life.wild.Beasts.WHAT[a.kind].body.x*a.size,0.))
	while out.size()<8:out.append(Vector4.ZERO)
	return out

# Strength of falling snow where the camera looks.
func snowfall()->float:
	return weather.snowfall

# What the sky is doing, in words, for the pause screen.
func outlook()->String:
	var sky="Açık"
	if climate.severe>.3:sky=climate.title(weather.snowfall>weather.rain)
	elif climate.omen>.12:sky="Fırtına yaklaşıyor"
	elif climate.storm>.08:sky="Kar yağıyor" if weather.snowfall>weather.rain else "Yağmur"
	elif climate.fog>.4:sky="Yoğun sis"
	elif climate.heat>.4:sky="Sıcak hava dalgası"
	elif climate.bitter>.4:sky="Ayaz"
	elif climate.cloud>.3:sky="Bulutlu"
	elif weather.mist>.3:sky="Sisli"
	var lying=climate.snow_over(felt_chill)
	return "%d°   %s%s"%[temperature(),sky,"   Yerde %d cm kar"%roundi(lying) if lying>=1. else ""]

func temperature()->int:
	# Down there it is the same all the year.
	return 18 if life.depths.below else roundi(climate.air_at(felt_chill))

func night()->float:
	return 1.-smoothstep(-.14,.03,climate.sun)

# 0 until dusk has gone, 1 at night when nothing can be made out.
func pitch()->float:
	return 1.-smoothstep(-.26,-.1,climate.sun)

# The sun crosses from the right of the view to the left. It never drops so low that a
# shadow would leave the drawn area; clouds and dusk fade the shadows out before that.
var sun_from:=Vector3.ZERO
func turn_sun():
	var half=acos(clampf(-tan(climate.LATITUDE)*tan(.4091*cos(TAU*(climate.time-3.)/climate.YEAR)),-1.,1.))/TAU*24.
	var across=clampf((climate.hour()-12.)/maxf(half,1.),-1.,1.)
	# Morning and evening shadows are longer than those of noon, but nothing throws one much
	# longer than it is tall: seen from this near, longer ones only cover the ground with stripes.
	var tall=lerpf(.66,.98,smoothstep(0.,.96,asin(clampf(climate.sun,0.,1.))))
	var flat=Vector3(-across*1.25,0.,-.96).normalized()
	var to=flat*cos(tall)+Vector3.UP*sin(tall)
	# Small steps: a sun that turns every frame would make shadow edges crawl.
	if to.angle_to(sun_from)<.006:return
	sun_from=to
	light.look_at(light.global_position-to,Vector3.UP)

func jump_camera():
	eye_from=camera.position
	eye_to=camera.position
	eye_shown=camera.position
	turn_from=Vector2(camera.rotation.x,camera.rotation.y)
	turn_to=turn_from

# Runs after every other physics callback, so it sees the camera each step wrote.
class EyeRecorder extends Node:
	var game
	func _physics_process(_dt):game.record_eye()

# Called once per physics step. Recording here, not per frame, keeps the blend correct
# when a slow frame runs two or three steps at once (first effects, shader warm-up).
func record_eye():
	var written=camera.position!=eye_shown
	eye_from=eye_to
	turn_from=turn_to
	if written:
		eye_to=camera.position
		turn_to=Vector2(camera.rotation.x,camera.rotation.y)
	if eye_from.distance_to(eye_to)>4.:eye_from=eye_to

# Physics writes camera.position at 120 Hz. Each frame it is blended between the last two
# steps, then in pixel view snapped to whole texels so still scenery does not shimmer.
# The leftover fraction slides the filtered image instead, keeping motion smooth.
func place_camera(fraction:=-1.):
	if fraction<0.:fraction=Engine.get_physics_interpolation_fraction()
	var eye=eye_from.lerp(eye_to,fraction)
	if life.on:eye+=Vector3(life.blast.push.x,0.,life.blast.push.y)
	if turn_from!=turn_to:
		var look=turn_from.lerp(turn_to,fraction)
		camera.rotation=Vector3(look.x,look.y,0.)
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
	coarse.sheet.material.set_shader_parameter("shift",shift)
	camera.position=eye
	eye_shown=eye

# Whatever is sent to a material makes the graphics driver copy all of its values anew. Most of
# them hardly change from one frame to the next, so only what is new goes out.
var told:={}
func tell(m:ShaderMaterial,what:StringName,value):
	var of=told.get(m.get_instance_id())
	if of==null:
		if told.size()>400:told.clear()
		of={}
		told[m.get_instance_id()]=of
	if of.has(what) and of[what]==value:return
	# Lists may be changed in place: keep a copy.
	of[what]=value.duplicate() if value is PackedFloat32Array else value
	m.set_shader_parameter(what,value)

# Season, weather and hour, the same for everything that is lit, and which materials know it.
var air_of:=[]
var knows:={}
# Fine enough that no step is seen.
static func fine(v:float,steps:=512.)->float:return roundf(v*steps)/steps

# Shader inputs only change what is drawn, so they are sent once per rendered frame.
const NIGHT:=Vector3(.012,.017,.03)
const FAINT:=.06
const AIR:=[&"daylight",&"soft",&"level",&"gain",&"winter",&"fall",&"spring",&"snow_depth",&"snow_crown",&"thaw_line"]
# How he sees just now: life/kit.gd PLAIN, NIGHT, WARM.
var sight:=0
const SAND:=Color(.93,.76,.54)
var backdrop:=Vector3.INF
func paint():
	var high=climate.sun
	var bright=smoothstep(-.12,.24,high)
	# Dusk is blue; after it only shapes against the sky are left.
	# Behind the menu the shapes of the wood can still be made out.
	var black=pitch()*(.66 if staged() else 1.)
	var sun=Vector3(.22,.31,.53).lerp(NIGHT,black).lerp(Vector3(.95,.97,1.01).lerp(Vector3.ONE,smoothstep(.35,.75,high)),bright)
	sun+=Vector3(.26,.055,-.075)*(1.-smoothstep(.0,.24,absf(high-.02)))*(1.-.7*climate.cloud)
	# A menu: nobody has to be seen in the view. And the page on which he makes himself up is
	# lit plainly.
	var home=hud!=null and hud.mode in ["home","maker","worlds"]
	var plain=home and not stage.on or hud!=null and hud.mode=="maker"
	var front=0. if plain else maxf(weather.storm,climate.cloud*.6)
	sun*=Vector3.ONE.lerp(Vector3(.6,.665,.745),front)
	if not plain:
		# A sick yellow-green light before a severe storm, then the day goes dark.
		sun*=Vector3.ONE.lerp(Vector3(.87,.87,.68),climate.omen)
		sun*=Vector3.ONE.lerp([Vector3(.66,.67,.69),Vector3(.7,.74,.72),Vector3(.9,.88,.84),Vector3(.6,.64,.7)][climate.kind],climate.severe)
		# Dust turns the light brown, great heat bleaches it, fog and hard frost pale it.
		sun*=Vector3.ONE.lerp(Vector3(.97,.86,.66),.8*weather.dust)
		sun*=Vector3.ONE.lerp(Vector3(1.06,1.,.87),climate.heat*smoothstep(0.,.3,high))
		sun*=Vector3.ONE.lerp(Vector3(.95,1.,1.06),climate.bitter)
	var flare=0. if plain else weather.sky.light
	sun+=weather.sky.tint*flare
	bolt.draw(weather.sky.now,flare)
	# Under the ground there is neither day nor lightning.
	var low=0. if home else life.kit.shade(0. if paused else get_process_delta_time())
	if low>0.:
		sun=sun.lerp(NIGHT,low)
		black=lerpf(black,1.,low)
	# But in PROJE EDEN there are lamps.
	var deep=life.depths.below and not home
	if deep:
		sun=life.depths.light()
		black=.3
		low=1.
	var hard=0. if plain or low>.5 else weather.sky.hard()
	if hard>0.:
		# For this moment the shadows fall away from the bolt.
		light.look_at(light.global_position-weather.sky.way(),Vector3.UP)
		sun_from=weather.sky.way()
	else:turn_sun()
	if plain:
		sun=Vector3.ONE
		black=0.
		var show=Vector3(.29,.96,-.96)
		light.look_at(light.global_position-show,Vector3.UP)
		sun_from=show.normalized()
	sun=(sun*4096.).round()/4096.
	if deep:
		# Also when he comes back down from the menu.
		if backdrop!=Vector3.INF:RenderingServer.set_default_clear_color(life.depths.VOID)
		backdrop=Vector3.INF
	elif not backdrop.is_equal_approx(sun):
		# Behind everything lies sand, and no more light falls on it than on the rest.
		backdrop=sun
		RenderingServer.set_default_clear_color(Color(SAND.r*sun.x,SAND.g*sun.y,SAND.b*sun.z).clamp())
	# Half of the day is a little less than fully bright; no lamp is seen in that, and working
	# them out for every dot of the picture has to stop.
	lights.dark=clampf((1.-maxf(sun.x,sun.y)-FAINT)/(1.-FAINT),0.,1.)
	lights.tick(0. if paused and not staged() else get_process_delta_time(),self)
	var seen=0 if home or not walker.active else life.kit.sight()
	if seen!=sight:
		sight=seen
		show_pixels()
	tell(pixel.material,&"sight",sight)
	if sight>0:
		tell(pixel.material,&"clock",fposmod(weather.clock,60.))
		# The tubes make much of the little light there is; warmth needs none at all.
		sun=sun.max(Vector3.ONE*(.58 if sight==1 else .3)) if sight==1 else Vector3.ONE*.3
	var hot=1. if sight==2 else 0.
	for m in life.warm_ones():
		tell(m,&"warm",hot)
		if m.next_pass!=null:tell(m.next_pass,&"warm",hot)
	# The relay sits under the dashboard: only who is in the car hears it.
	if lights.blinkers.heard!="" and not walker.active and not paused:
		hud.queue_redraw()
		if sound:engine_audio.relay(lights.blinkers.heard=="tick")
	veil.visible=not plain and not deep and sight!=2 and maxf(maxf(weather.mist,weather.blind),maxf(weather.dust,weather.swelter))>.018
	if veil.visible:
		veil.material.set_shader_parameter("anchor",Vector2(aim.x,aim.z))
		var screen=get_viewport().get_visible_rect().size
		veil.material.set_shader_parameter("span",Vector2(screen.x/maxf(1.,screen.y),1.25)*camera.size)
		# Fog and a severe storm together still leave the road ahead visible.
		veil.material.set_shader_parameter("density",maxf(weather.mist*(1.-.5*weather.blind),maxf(.5*weather.dust,.2*weather.swelter)))
		veil.material.set_shader_parameter("blind",weather.blind)
		veil.material.set_shader_parameter("drift",weather.drift)
		var shining=not walker.active
		veil.material.set_shader_parameter("low_lamp",lights.fog_power if shining else 0.)
		veil.material.set_shader_parameter("glare",clampf(maxf(lights.at[0].w,lights.at[1].w),0.,1.)*lights.dark*(1. if lights.state==lights.HIGH_BEAM else .3) if shining else 0.)
		if shining:
			var tip=sim.p+Vector2.UP.rotated(sim.yaw)*2.4
			var from=camera.unproject_position(Flyover.xyz(tip,.4))/screen
			var further=camera.unproject_position(Flyover.xyz(tip+Vector2.UP.rotated(sim.yaw),.4))/screen
			var reach=Vector2(screen.x/maxf(1.,screen.y),1.25)*camera.size
			veil.material.set_shader_parameter("nose",from)
			veil.material.set_shader_parameter("way",((further-from)*reach).normalized())
		# Mist is grey rather than sky blue; driven snow makes it white.
		var grey=Vector3.ONE*(sun.x*.3+sun.y*.5+sun.z*.2)
		var pale=sun.lerp(grey,.45)*Vector3(.8,.86,.91)*(1.+.42*climate.severe*minf(1.,weather.snowfall))
		pale=pale.lerp(sun*Vector3(.86,.71,.47),smoothstep(0.,.5,weather.dust))
		pale=pale.lerp(sun*Vector3(1.02,.95,.8),smoothstep(0.,.6,weather.swelter)*(1.-weather.mist))
		veil.material.set_shader_parameter("tint",pale+Vector3(.035,.047,.055)*(1.-.85*black))
	var breeze=Vector2(weather.clock,weather.wind.x*(.18+weather.gust))
	for m in [scene.mat,scene.sward,scene.shade]:m.set_shader_parameter("breeze",breeze)
	tell(scene.shade,&"winter",fine(climate.bare))
	tell(scene.sward,&"parched",fine(climate.parched))
	scene.sward.set_shader_parameter("bodies",in_the_grass())
	scene.set_lush(1.-.6*smoothstep(26.,60.,camera.size))
	tell(scene.coast,&"rain",fine(weather.rain))
	tell(scene.coast,&"wetness",fine(weather.wetness))
	car.panels.snow(coat)
	dust.set_light(sun,lights)
	tell(pixel.material,&"lift",fine(1.-.8*black))
	# Also not while it lightens: then all of it is lit.
	tell(pixel.material,&"still",fine(0. if home else smoothstep(.12,.05,maxf(sun.x,sun.y))))
	tell(pixel.material,&"haze",Vector3(.78,.83,.92)*sun)
	tell(scene.coast,&"parched",fine(climate.parched))
	tell(scene.coast,&"ice_line",fine(climate.ice))
	# A closed cover of clouds leaves no shadows at all.
	var soft=0. if plain else maxf(climate.cloud*lerpf(.85,1.,smoothstep(.7,.95,climate.cloud)),1.-smoothstep(-.02,.17,high))
	soft=minf(soft,1.-hard) if not deep else 1.
	# At night and under heavy clouds nobody sees a shadow of the sun, so nothing is drawn for one. Not by switching the
	# shadows off: that would have every shader made anew at dusk and at dawn.
	light.shadow_caster_mask=0 if soft>.95 else 0xffffffff
	var level=sun_from.y
	var air=[sun,fine(soft),level,clampf(.692/level,.85,1.4),fine(climate.bare),fine(climate.fall),fine(climate.spring),climate.white(snappedf(weather.pellets,.01)),climate.crown.duplicate(),fine(climate.thaw_line(),16.)]
	var frosted=climate.rime[0]+climate.rime[climate.BANDS-1]>.02
	if air!=air_of:
		air_of=air
		knows.clear()
		told.get(car.panels.material.get_instance_id(),{}).erase(&"daylight")
	for m in lit():
		lights.feed(m)
		if knows.has(m.get_instance_id()):continue
		knows[m.get_instance_id()]=true
		for i in AIR.size():m.set_shader_parameter(AIR[i],air[i])
		if m.next_pass!=null:m.next_pass.set_shader_parameter(AIR[0],air[0])
		if frosted and m in [scene.sward,scene.mat]:m.set_shader_parameter(&"snow_depth",climate.white(snappedf(weather.pellets,.01),3.))
	# Crowns, walls and roofs between the walker and the camera open up around him.
	var seek=Vector4.ZERO
	if walker.active and not life.hidden():
		var chest=L.xyz(walker.hero.p,1.+walker.lift)
		seek=Vector4(chest.x,chest.y,chest.z,1.9)
	elif not walker.active and not home:
		# Round the car too, wider and a little ahead of where it goes.
		var roof=Flyover.xyz(sim.p+sim.v*.08,1.)
		seek=Vector4(roof.x,roof.y,roof.z,3.1)
	# The walls of the room he is in are cut low before him (world/rooms.gdshader).
	life.house.sight.feed(self,lit())
	for m in [scene.mat,life.builds.mat,life.house.mat]+life.house.fittings.lit():
		tell(m,&"seek",seek)
		tell(m,&"toward",camera.basis.z)
	# Buildings come down as a whole, and only those that hide him.
	var houses=[scene.settlement.intact]+scene.settlement.damaged+life.house.lit()
	if home:cutaway.clear()
	else:cutaway.tick(0. if paused else get_process_delta_time(),scene,him(),around_him(),camera.basis.z,life.house.item if life.house.inside else null,camera.size)
	cutaway.feed(houses)
	# Canopies open round him or the car like a crown does.
	var wide=seek
	if walker.active:wide.w=minf(wide.w*2.,2.6)
	elif not home:
		var roof=Flyover.xyz(sim.p,.8)
		wide=Vector4(roof.x,roof.y,roof.z,4.5)
	tell(scene.settlement.shelter,&"seek",wide)
	for m in scene.settlement.damaged:
		if m.get_meta("open",false):tell(m,&"seek",wide)
	for m in houses+[scene.settlement.shelter]:
		tell(m,&"toward",camera.basis.z)
		tell(m,&"roof_shed",climate.shed)
		tell(m,&"ice_hang",climate.hang)
		tell(m,&"damp",fine(weather.wetness))
		tell(m,&"parched",fine(climate.parched))
	# The driver knows where the car is: its body keeps a hint of light of its own.
	var hint=.42 if paused and not home else .1
	tell(car.panels.material,&"daylight",sun.max(Vector3(.86,.93,1.1)*hint))
	tell(car.panels.material,&"lens",lights.lens)
	tell(car.panels.material,&"fog_lens",lights.fog_power)
	tell(car.panels.material,&"blink",lights.blinkers.glow)

# What should not disappear behind a building: him, then the ground around him.
var cutaway=preload("res://world/cutaway.gd").new()
func him()->Array:
	if walker.active:return [L.xyz(walker.hero.p,1.+walker.lift)]
	# The whole car, where it will be in a moment.
	var at=sim.p+sim.v*.3
	var nose=Vector2.UP.rotated(sim.yaw)*1.9
	var flank=Vector2.RIGHT.rotated(sim.yaw)*.8
	return [Flyover.xyz(at,.8),Flyover.xyz(at+nose,.7),Flyover.xyz(at-nose,.7),Flyover.xyz(at+flank,.6),Flyover.xyz(at-flank,.6)]

func around_him()->Array:
	var out=[]
	var far=2. if walker.active else 3.4
	var at=him()[0]
	for d in [camera.basis.x,-camera.basis.x,-Vector3(camera.basis.z.x,0.,camera.basis.z.z).normalized()]:out.append(at+d*far)
	return out

func lit():
	return [scene.mat,scene.sward,life.builds.mat,scene.coast,car.panels.material,scene.settlement.intact,scene.settlement.shelter]+cutaway.lit()+[walker.figure.material]+scene.settlement.damaged+life.lit()

# Outside survival it is always the same man in the orange jacket.
func dress_driver():
	life.Person.plain(walker.figure)
	walker.worn={}
	walker.wear(walker.DRIVER)

# The nearest place on which one can be seen: nothing grows between it and the camera.
func open_view(p:Vector2)->Vector2:
	var tall=[]
	for k in scene.chunks:
		var c=scene.chunks[k]
		if ((Vector2(k)+Vector2.ONE*.5)*scene.Chunk.SIZE).distance_to(p)>150.:continue
		for q in c.shrubs:tall.append([Vector2(q.x,q.y),q.z*.9])
		for q in c.trees:tall.append([q[0],clampf(q[3]*.24,.8,2.6)])
	for i in 40:
		var q=p+Vector2.RIGHT.rotated(i*2.4)*sqrt(float(i))*.9
		if L.dist(q)<2. or not scene.solids_near(q,2.).is_empty():continue
		var free_=true
		for o in tall:
			var d=o[0]-q
			if absf(d.x)<o[1]+.7 and d.y>-o[1]-.4 and d.y<o[1]+3.2:
				free_=false
				break
		if free_:return q
	return p

# On the page before a new life: the person himself in the place of the car.
func show_person():
	car.hide()
	# Season and trade decide what he wears.
	var worn=life.first_clothes()
	life.person.paint(walker.figure)
	walker.worn={}
	walker.wear(life.Items.outfit(worn))
	var p=open_view(sim.p)
	walker.hero.p=p
	walker.heading=PI*1.06
	walker.lift=0.
	walker.show()
	walker.hero.body.show()
	walker.motion.stance=""
	walker.pose()
	walker.motion.snap()
	walker.motion.tick(0.)
	walker.hero.body.reset_physics_interpolation()
	camera.size=3.3
	camera.position=L.xyz(p,.86)+camera.basis.z*back-camera.basis.x*2.12
	jump_camera()

func inspect_car():
	camera.rotation=Vector3(CAR_PITCH,0.,0.)
	camera.size=8.2
	# To the right of the menu, below the calendar.
	camera.position=Flyover.xyz(sim.p,.8)+camera.basis.z*back-Vector3(2.8,0,.55)
	jump_camera()
func on_action(what:String):
	if moving_to!=0:return
	var world=world_of(what)
	if world!=0 and world!=L.SEED and DisplayServer.get_name()!="headless":
		# Said first, then done: nothing else is drawn meanwhile.
		moving_to=world
		hud.queue_redraw()
		for i in 3:await get_tree().process_frame
		inhabit(world)
		moving_to=0
	# Switches that must not lift the fingers off the pedals.
	if what=="view":
		if hud.mode!="drive" or paused:return
		close_view=not close_view
		fx.play_sound("panel",.04,2.2)
		save_prefs()
		hud.queue_redraw()
		return
	if what in ["turn_left","turn_right","hazard"]:
		if hud.mode!="drive" or paused:return
		if what=="hazard":lights.blinkers.warn()
		else:lights.blinkers.stalk(-1 if what=="turn_left" else 1,sim)
		engine_audio.once("stalk",.2,.8 if what=="hazard" else 1.)
		hud.queue_redraw()
		return
	if what=="lights" or what=="torch" or what=="fog":
		if what=="lights":lights.cycle()
		elif what=="fog":lights.fog=not lights.fog
		else:lights.torch=not lights.torch
		fx.play_sound("panel",.05,2.6)
		hud.queue_redraw()
		return
	if what=="goggles" or what=="glass":
		if hud.mode=="foot" and not paused:
			if what=="glass":life.start("kit","gaze")
			else:life.kit.toggle()
		hud.queue_redraw()
		return
	if what=="key":
		if life.driving():life.cars.turn_key()
		return
	if what=="map" and (paused or not hud.mode in ["drive","foot"] or life.on and (life.over!="" or life.body.asleep)):return
	hud.reset_input()
	if not what in ["home","worlds","maker","maker_new","sound","music","pixel","film"]:
		stage.close()
		score.play("")
	if what=="restart" and walker.active and not life.on:what="board"
	match what:
		"later","season","storm":skip(what)
		"pixel":
			pixel_style=not pixel_style
			save_prefs()
		"leave":
			if can_walk():change_seat(false)
		"board":
			if walker.active and walker.can_board():
				if sim.springs.spill.over():set_right()
				else:change_seat(true)
		"right":
			if not walker.active and at_large():set_right()
		"maker","maker_new":
			life.person.clear()
			paused=true
			hud.mode="maker"
			hud.maker.open(what=="maker_new")
		"worlds":
			paused=true
			hud.mode="worlds"
			hud.worlds.open(hud.worlds.tab)
			car.hide()
		"life","life_new","life_made":
			snow_start=false
			paused=false
			hud.mode="foot"
			life.arrival.wanted=what=="life_made" and hud.maker.tale
			start_life(what!="life")
			if what=="life_made" and hud.maker.teach:
				# Not while the voices speak.
				if life.arrival.running():life.lesson.waits=true
				else:life.lesson.begin()
			scene.drop_stock.call_deferred()
		"creative","creative_new":
			life.leave()
			if what=="creative_new" and life.file!="":
				life.shelf.drop("creative",0)
				life.next_seed=L.SEED
			life.creative.begin()
			snow_start=false
			paused=false
			hud.mode="foot"
			start_life(false)
			scene.drop_stock.call_deferred()
		"wand":
			if not life.creative.on or paused or not hud.mode in ["drive","foot"]:return
			if life.body.asleep:life.wake()
			paused=true
			hud.mode="wand"
			hud.palette.open()
		"jump":
			if not life.creative.on or atlas().pin==Vector2.INF:return
			if life.creative.go_to(atlas().pin):on_action("play")
		"home":
			life.leave()
			hud.waiting=life.waiting()
			snow_start=false
			paused=true
			hud.mode="home"
			restart("title")
			dress_driver()
			car.reset_physics_interpolation()
			hud.title.open()
			stage.open()
			score.play("menu")
			prepare_start()
		"pause":
			paused=true
			hud.mode="pause"
			if not walker.active:inspect_car()
			life.save()
			save_prefs()
		"feats":
			hud.honours.open(hud.mode)
			hud.mode="feats"
		"feats_back":
			if hud.honours.from=="home":hud.mode="home"
			else:hud.mode="pause"
		"records":
			paused=true
			hud.mode="records"
			hud.records.open()
		"tune":
			paused=true
			hud.mode="tune"
			view_on_car(0.,true)
			if walker.active:view_on_foot(0.,true)
		"tuned":
			save_prefs()
			hud.mode="pause"
			if not walker.active:inspect_car()
		"map":
			paused=true
			hud.mode="map"
			life.lesson.looked=true
			atlas().look(self)
			hud.chart.open()
			# The app may be put away while he reads.
			life.save()
			save_prefs()
		"play":
			view_on_car(0.,true)
			paused=false
			hud.mode="drive"
			if walker.active:
				hud.mode="foot"
				view_on_foot(0.,true)
		"free","snow":
			life.leave()
			inhabit(kept_seed)
			snow_start=what=="snow"
			paused=false
			hud.mode="drive"
			restart()
			if life.creative.rides:drive_out(what)
			scene.drop_stock.call_deferred()
		"restart":
			paused=false
			hud.mode="drive"
			if life.on:life.creative.tidy()
			else:recover()
			view_on_car(0.,true)
		"film":
			opening.begin(score)
		"music":
			score.wanted=not score.wanted
			save_prefs()
		"sound":
			sound=not sound
			hud.music=sound
			save_prefs()
	pixel.material.set_shader_parameter("lines",300. if walker.active else 307.)
	show_pixels()
	pixel.material.set_shader_parameter("hurt",0.)
	sky(0.)
	AudioServer.set_bus_mute(0,not sound or hud.mode=="pause")
	hud.queue_redraw()

# The pixel filter keeps about 300 rows. 3D is drawn at exactly that size, one render
# pixel per texel, instead of the full panel height (1242 rows on iPhone XS Max). With the
# camera snapped to that grid, still scenery rasterises identically from frame to frame.
# Menus and the plain view stay sharp.
# The coarse picture: by choice, and always through goggles, whose colours it makes.
func show_pixels():
	pixel.visible=pixel_style or sight>0
	fit_resolution()

func fit_resolution():
	var view=get_viewport()
	var size=Vector2(get_window().size)
	var lines=pixel.material.get_shader_parameter("lines")
	view.msaa_3d=Viewport.MSAA_2X
	var grid=size.max(Vector2.ONE)
	if pixel.visible and size.y>0.:grid=Vector2(maxf(1.,floorf(size.x*minf(1.,lines/size.y))),minf(lines,size.y))
	pixel.material.set_shader_parameter("grid",grid)
	coarse.use(pixel.visible,grid)
	scene.coast.set_shader_parameter("sparkle",.1*(1.-minf(1.,grid.y/maxf(1.,size.y))))

func _notification(what):
	if what==NOTIFICATION_WM_CLOSE_REQUEST:
		shutdown()
	if what==NOTIFICATION_APPLICATION_PAUSED or what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		if is_instance_valid(hud) and is_node_ready() and not paused:on_action("pause")
	if what==NOTIFICATION_APPLICATION_RESUMED or what==NOTIFICATION_APPLICATION_FOCUS_IN:
		if is_instance_valid(hud) and is_node_ready():hud.pen.renew()

func shutdown():
	if not snow_search.is_empty():spawn("snow")
	scene.shutdown()
	fx.reset()
	cutaway.clear()
	paused=true
	engine_audio.stop()
	ambience.stop()
	skysound.stop()
	for stream in [crackle]:
		if is_instance_valid(stream):stream.stop()
	await get_tree().create_timer(.12).timeout
	get_tree().quit()

func _exit_tree():
	scene.shutdown()
	if hud!=null:
		life.saga.give_up()
		life.save()
		save_prefs()
	# Its parts hold on to each other; what they hold must not stay behind with them.
	scene.depart()
	if is_instance_valid(engine_audio):engine_audio.stop()
	if is_instance_valid(ambience):ambience.stop()
	if is_instance_valid(skysound):skysound.stop()
	for s in [crackle]:
		if is_instance_valid(s):s.stop()

# Two views: the close one, the same on foot and at the wheel, and the high one for driving.
# The way from one to the other is taken in a second or so.
const FOOT_VIEW:=11.6
const FOOT_PITCH:=-.768
const CAR_VIEW:=22.
const CAR_PITCH:=-.925
var close_view:=true
var nearness:=1.
func turn_view(goal:float,dt:float,instant:bool):
	nearness=goal if instant else move_toward(nearness,goal,dt*1.25)
	var k=smoothstep(0.,1.,nearness)
	camera.rotation=Vector3(lerpf(CAR_PITCH,FOOT_PITCH,k),walker.YAW*k,0.)

# At speed the view draws back and looks further ahead; the close one more so, as it
# shows less of the road.
func view_on_car(dt:float,instant:=false):
	turn_view(1. if close_view else 0.,dt,instant)
	var k=smoothstep(0.,1.,nearness)
	var speed=sim.v.length()
	var size=lerpf(CAR_VIEW+speed*.116,FOOT_VIEW*(life.creative.view() if life.on else 1.)+maxf(0.,speed-2.)*.32,k)
	var lead=sim.v*lerpf(.11,.36*smoothstep(2.,12.,speed),k)
	var target=Flyover.xyz(sim.p,.4*k)+Vector3(lead.x,0.,lead.y)
	aim=target if instant else aim.lerp(target,1.-exp(-dt*lerpf(8.,5.,k)))
	camera.size=size if instant else lerpf(camera.size,size,1.-exp(-dt*2.7))
	stand_off(dt,instant)
	camera.position=aim+camera.basis.z*back
	if instant:jump_camera()

func view_on_foot(dt,instant=false):
	var target=L.xyz(here(),.81+walker.lift*(1. if life.house.inside else .8))
	if life.on and not instant:
		var lead=life.fight.look_ahead(dt)
		target+=Vector3(lead.x,0.,lead.y)
	aim=target if instant else aim.lerp(target,1.-exp(-dt*8.))
	turn_view(1.,dt,instant)
	camera.size=FOOT_VIEW if instant else lerpf(camera.size,FOOT_VIEW*life.outlook(),1.-exp(-dt*3.))
	stand_off(dt,instant)
	camera.position=aim+camera.basis.z*back
	if instant:jump_camera()

func step_on_foot(dt):
	var move=hud.stick
	var keys=Input.get_vector("ui_left","ui_right","ui_up","ui_down")
	keys+=Vector2(float(Input.is_key_pressed(KEY_D))-float(Input.is_key_pressed(KEY_A)),float(Input.is_key_pressed(KEY_S))-float(Input.is_key_pressed(KEY_W)))
	var quick=hud.sprint
	if keys.length()>.01:
		move=keys.limit_length(1.)
		quick=not Input.is_key_pressed(KEY_SHIFT)
	walker.weather(dt,self)
	settle_car(dt)
	if life.on:life.step(dt,move,quick)
	else:
		walker.step(dt,self,move,quick)
		walker.shrug_off(self)
	birds.tick(dt,walker.hero.p)
	dust.breathe(dt,self,climate.air_at(felt_chill))
	doorway.tick(dt,self)
	view_on_foot(dt)
	hud.refresh()

# How he gets in and out is only seen.
var doorway=preload("res://drive/doorway.gd").new()
# Survival: into this very car.
func board_car(c:Dictionary):
	life.cars.board(c)
	change_seat(true)

func change_seat(boarding):
	hud.reset_input()
	fx.reset()
	paused=false
	var was=walker.hero.p
	doorway.stop(self)
	if boarding:
		# The view goes over from him to the car by itself.
		walker.exit()
		hud.mode="drive"
		doorway.start(self,true,was)
	else:
		dust.leave()
		hud.mode="foot"
		if life.on:
			life.cars.get_out()
			life.time=climate.time
			walker.extra.assign(life.builds.discs(sim.p)+life.cars.discs(sim.p))
			walker.start(self,sim.p+Vector2(-1.3-sim.body.x,.2).rotated(sim.yaw),sim.stand())
			engine_audio.silence()
			life.dress()
			life.sense=0.
		else:walker.start(self)
		doorway.start(self,false,walker.hero.p)

# Step out anywhere once the car has nearly stopped.
func can_walk():
	return not walker.active and not paused and hud!=null and hud.mode=="drive" and (sim.v.length()<2.5 if sim.sunk<=0. else life.on and not life.creative.on)

# Chunks follow the camera target; the car sees the solids they bring.
var stream_tick:=0
func stream():
	stream_tick+=1
	if stream_tick%6==0:scene.update(Vector2(aim.x,aim.z))
	sim.solids_version=scene.version
