extends SceneTree
# What stands around in the world as it is now: NE = sehir | kasaba | koy | orman.
const L=preload("res://world/land.gd")
func _init():go()
func go():
	var ne=OS.get_environment("NE")
	var p=Vector2.INF
	var want={"sehir":4,"kasaba":3,"koy":1}
	if want.has(ne):
		for r in range(0,9):
			for i in range(-r,r+1):
				for j in range(-r,r+1):
					var n=L.node(i,j)
					if p==Vector2.INF and not n.is_empty() and n.size==want[ne]:p=n.p+Vector2(30,18)
		for k in 40:
			if absf(L.road_at(p)[0])<2.5:break
			p+=Vector2(2.3,1.1).rotated(k)
	else:
		for i in 5000:
			var q=Vector2(sin(i*1.3),cos(i*2.1))*(1500.+i*1.7)
			var v=L.sample(q)
			if v[1]>60. and v[3]>.9 and v[4]<.05 and absf(v[7])>40.:
				p=q;break
	var g=load("res://coast.tscn").instantiate();root.add_child(g)
	for k in 4:await process_frame
	g.opening.end()
	g.set_physics_process(false);g.life.file="";g.on_action("life_new")
	g.climate.jump(4.45);g.life.time=4.45
	g.scene.update(p,999.);g.scene.finish()
	g.walker.start(g,p);g.life.at=p;g.hud.hide()
	g.view_on_foot(0.,true)
	for z in 4:await process_frame
	g.camera.size=17.;g.pixel.material.set_shader_parameter("lines",440.);g.fit_resolution()
	g.aim=L.xyz(p,1.);g.camera.position=g.aim+g.camera.basis.z*g.back;g.jump_camera();g.place_camera(1.)
	for z in 2:await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_environment("OUT"))
	print("OUT ok ",p)
	quit()
