extends SceneTree
# The car drives through some of the dead; the camera goes along or stands. DIZIN, HALLER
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
	var out=OS.get_environment("DIZIN")
	var u=l.undead
	var h=0
	# kind:speed:way in degrees:who (n standing in a row, c crowd, w walks across):wide:frames:brakes at
	for one in env.call("HALLER","coupe:11:-60:1:7.5:110:40").split(","):
		var a=one.split(":")
		var v=float(a[1]);var yaw=deg_to_rad(float(a[2]));var wide=float(a[4])
		DirAccess.make_dir_recursive_absolute(out+"/%d"%h)
		if l.driving():g.change_seat(false)
		g.doorway.stop(g)
		g.set_physics_process(false)
		var way=Vector2.UP.rotated(yaw)
		var from=p-way*(v*.8+4.)
		var c=load("res://drive/mechanic.gd").blank(from,yaw)
		c.kind=a[0]
		l.cars.list=[c];l.cars.fresh.clear()
		u.list.clear();u.bodies.clear()
		if "loose" in u:u.loose.clear();l.stains.clear();g.grime.clear()
		g.hud.hide()
		g.walker.hero.p=from+way.orthogonal()*2.
		g.board_car(c);g.doorway.stop(g)
		g.sim.p=from;g.sim.v=way*v;g.sim.power=1.;c.on=true
		g.aim=L.xyz(p,.75);g.scene.update(p,60.);g.scene.finish()
		u.dice.seed=7+h
		for k in int(a[3]):
			var off=way.orthogonal()*([.35,-.55,.1,-.8,.7,0.,.5,-.3][k%8])+way*(k*1.9 if int(a[3])<4 else k*.8)
			var z=u.rise(p+off,[0,0,1,0,2][k%5],int(env.call("KIM","40"))+k)
			z.yaw=yaw+PI+[0.,.9,-1.2,2.8,.3][k%5];z.aim=z.yaw;z.clip="reach" if k%2==0 else "drag"
			z.mood="idle";z.wait=99.
		g.set_physics_process(true)
		var n=0
		var stop=int(a[6])
		var centre=p
		for i in int(a[5]):
			if i>=stop:g.sim.v=g.sim.v.move_toward(Vector2.ZERO,7./30.)
			elif g.sim.v.length()<v:g.sim.v=way*v
			g.pixel.material.set_shader_parameter("lines",300.*wide/11.6)
			await process_frame
			if env.call("TAKIP","1")=="1":centre=centre.lerp(g.sim.p+way*1.,.12) if i>8 else p-way*1.
			g.camera.size=wide;g.aim=L.xyz(centre,.75);g.camera.position=g.aim+g.camera.basis.z*g.back;g.jump_camera();g.place_camera(1.)
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg("%s/%d/%04d.jpg"%[out,h,n],.95)
			n+=1
		print("OUT ",one," olu ",u.bodies.size()," diri ",u.list.size())
		h+=1
	quit()
