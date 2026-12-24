extends SceneTree
# A place on a road: X, Z (m), BOYUT metres high, SAAT, KAR, YAGMUR.
const L=preload("res://world/land.gd")
func num(k,d):return float(OS.get_environment(k)) if OS.get_environment(k)!="" else d
func _init():go()
func go():
	var p=Vector2(num("X",0.),num("Z",0.))
	var g=load("res://coast.tscn").instantiate();root.add_child(g)
	for k in 4:await process_frame
	g.opening.end()
	g.set_physics_process(false);g.life.file="";g.on_action("life_new")
	var when=num("SAAT",4.45)
	g.climate.jump(when);g.life.time=when
	g.scene.update(p,999.);g.scene.finish()
	g.walker.start(g,p+Vector2(num("YANX",0.),num("YANZ",0.)));g.life.at=p;g.hud.hide()
	g.view_on_foot(0.,true)
	var size=num("BOYUT",15.)
	g.pixel.material.set_shader_parameter("lines",300.);g.fit_resolution()
	for z in 5:await process_frame
	g.camera.size=size;g.aim=L.xyz(p,.5);g.camera.position=g.aim+g.camera.basis.z*g.back;g.jump_camera();g.place_camera(1.)
	if num("YAGMUR",0.)>0.:
		g.weather.wetness=.95
		g.scene.coast.set_shader_parameter("wetness",.95)
		g.scene.coast.set_shader_parameter("rain",1.)
	for z in 3:await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_environment("OUT"))
	var r=L.road_at(p)
	print("OUT ok ",r)
	quit()
