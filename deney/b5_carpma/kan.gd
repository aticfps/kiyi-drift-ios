extends SceneTree
# On foot: one of the dead is cut down, the ground takes it. Then a car: dirt and rain. DIZIN, SAHNE=yer|yikama
const L=preload("res://world/land.gd")
func _init():go()
func go():
	var env=func(k,d):return OS.get_environment(k) if OS.has_environment(k) else d
	var g=load("res://coast.tscn").instantiate();root.add_child(g)
	for k in 4:await process_frame
	g.opening.end()
	g.set_physics_process(false);g.life.file="";g.on_action("life_new")
	var l=g.life
	g.climate.jump(4.45);l.time=4.45
	var p=Vector2.ZERO
	for i in 9000:
		var q=Vector2(sin(i*1.3),cos(i*2.1))*(1500.+i*1.7)
		var v=L.sample(q)
		if v[1]>90. and v[3]<.15 and v[4]<.05 and absf(v[7])>90. and L.slope(q).length()<.04:
			p=q;break
	g.scene.update(p,999.);g.scene.finish()
	g.walker.start(g,p);l.at=p;g.hud.hide()
	var u=l.undead
	var out=OS.get_environment("DIZIN")+"/0"
	DirAccess.make_dir_recursive_absolute(out)
	var wide=float(env.call("GENIS","4.2"))
	var right=Vector2(g.camera.basis.x.x,g.camera.basis.x.z).normalized()
	var washing=env.call("SAHNE","yer")=="yikama"
	u.list.clear();u.bodies.clear()
	u.dice.seed=9
	var z=null
	var centre=p+right*1.5
	if washing:
		var c=load("res://drive/mechanic.gd").blank(p,-1.0)
		l.cars.list=[c];l.cars.fresh.clear()
		g.walker.hero.p=p+Vector2(2.,1.)
		g.board_car(c);g.doorway.stop(g)
		centre=p
	else:
		z=u.rise(p+right*1.35,0,44)
		z.yaw=Vector2.UP.angle_to(-right);z.aim=z.yaw;z.clip="reach";z.hp=1.;z.wait=99.
		g.walker.face(right) if g.walker.has_method("face") else null
	g.aim=L.xyz(centre,.6);g.scene.update(p,60.);g.scene.finish()
	g.set_physics_process(true)
	for k in 10:await process_frame
	for i in int(env.call("KARE","120")):
		if washing:
			# Every frame half a minute of the game: what happens slowly there, seen fast.
			var G=g.grime
			if i==6:
				G.splash(Vector3(-.4,.8,-2.3),.24,.6);G.splash(Vector3(.5,1.02,-1.6),.2,.5);G.splash(Vector3(.95,.8,-.4),.2,.5)
			if i<50:G.step(1.,0.,{"rain":0.,"wet":1.,"soft":true,"ford":0.},14.)
			elif i>62:G.step(.1,.028,{"rain":1.,"wet":1.,"soft":false,"ford":0.},0.)
		elif i in [18,42,66]:
			if u.list.has(z):u.wound(z,.38,right,0.,{"force":2.2,"kind":"blade","side":[-1.,1.,0.][int(i/24)%3]})
			l.blast.spatter(Vector3(z.p.x,z.y+1.3,z.p.y),right,1.)
		g.pixel.material.set_shader_parameter("lines",300.*wide/11.6)
		await process_frame
		g.camera.size=wide;g.aim=L.xyz(centre,.6);g.camera.position=g.aim+g.camera.basis.z*g.back;g.jump_camera();g.place_camera(1.)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg("%s/%04d.jpg"%[out,i],.95)
	print("OUT bitti")
	quit()
