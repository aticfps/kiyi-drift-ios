extends SceneTree
# The real walker in the real picture: EGIM slope, plan of [seconds, stick, quick] in KIP.
const L=preload("res://world/land.gd")
func _init():go()
func go():
	load("res://life/folk.gd").share=0.;load("res://life/undead.gd").share=0.
	var g=load("res://coast.tscn").instantiate()
	root.add_child(g)
	for k in 4:await process_frame
	g.opening.end()
	g.set_physics_process(false);g.set_process(false)
	g.life.file="";g.on_action("life_new")
	var l=g.life
	g.climate.jump(4.47);l.time=4.47
	var want=float(OS.get_environment("EGIM"))
	var across=Vector2.RIGHT.rotated(-g.walker.YAW)
	var rng=RandomNumberGenerator.new();rng.seed=5
	var p=Vector2.INF
	for i in 60000:
		var q=Vector2(rng.randf_range(-4000,4000),rng.randf_range(-4000,4000))
		var s=(L.y(q+across*22.)-L.y(q-across*4.))/26.
		if absf(s-want)>.04:continue
		var bad=false
		for k in range(-4,24,2):
			var e=(L.y(q+across*(k+1))-L.y(q+across*(k-1)))/2.
			if absf(e-want)>.09:bad=true
		if bad:continue
		var z=L.sample(q);var z2=L.sample(q+across*16.)
		if z[1]>60. and z[3]<.25 and z[4]<.1 and z2[3]<.25 and absf(z[7])>60.:
			p=q;break
	if p==Vector2.INF:print("OUT yer yok");quit();return
	g.scene.update(p,999.);g.scene.finish()
	var w=g.walker
	w.start(g,p);l.at=p;w.world=null;w.world_solids=[];g.hud.hide()
	w.face(across)
	g.pixel.material.set_shader_parameter("lines",float(OS.get_environment("SATIR")));g.fit_resolution()
	var plan=str_to_var(OS.get_environment("KIP"))
	var out=FileAccess.open(OS.get_environment("OUT"),FileAccess.WRITE)
	var n=0
	for part in plan:
		for i in int(part[0]*60):
			for k in 2:
				w.gathered=w.hero.p;w.gathered_version=g.scene.version;w.blocks.clear();w.extra.clear()
				w.step(1./120.,g,Vector2.RIGHT*part[1],part[2],1.)
			w.hero.body.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
			if OS.has_environment("SET"):
				var o=str_to_var(OS.get_environment("SET"))
				for key in o:
					if key=="carry":w.carry=o[key]
					elif key=="sunk":w.sunk=o[key]
					else:w.motion.set(key,o[key])
			w.draw(1./60.,g)
			g.view_on_foot(1./60.,n==0)
			g.camera.size=float(OS.get_environment("BOYUT"))
			g.aim=L.xyz(w.hero.p,.86);g.camera.position=g.aim+g.camera.basis.z*g.back
			g.jump_camera();g.place_camera(1.)
			if n==0:
				for z in 3:await process_frame
			await RenderingServer.frame_post_draw
			var im=root.get_texture().get_image();im.convert(Image.FORMAT_RGB8);out.store_buffer(im.get_data())
			n+=1
	out.close()
	print("OUT ",root.size," ",n," yer ",p)
	quit()
