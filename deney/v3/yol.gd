extends SceneTree
# One place on a road between towns as it is (KIP=0), as asphalt (1), asphalt to gravel (2)
# and gravel to earth (3).
const L=preload("res://world/land.gd")
func _init():go()
func go():
	var kip=int(OS.get_environment("KIP"))
	var best=[]
	for i in range(-5,6):
		for j in range(-5,6):
			for e in L.trunks_of(i,j):
				if e.kind!=L.GRAVEL or e.pts.size()<8:continue
				for k in range(3,e.pts.size()-3):
					var p:Vector2=e.pts[k]
					var u=(e.pts[k+1]-p).normalized()
					var bend=absf(u.angle_to((e.pts[k+3]-e.pts[k+2]).normalized()))+absf(u.angle_to((e.pts[k-2]-e.pts[k-3]).normalized()))
					var side=absf(u.dot(Vector2.RIGHT.rotated(.55)))
					var t=L.nearest_node(p)
					if side<.72 or bend>.35 or (not t.is_empty() and p.distance_to(t.p)<t.radius+140.):continue
					var v=L.sample(p+u.orthogonal()*12.)
					if v[3]>.3 or v[4]>.05 or v[1]<40.:continue
					best.append([bend+absf(L.sample(p)[0]-L.sample(p+u*20.)[0])*.05,p,u])
	best.sort_custom(func(a,b):return a[0]<b[0])
	print("OUT yer ",best.size())
	var pick=best[int(OS.get_environment("YER"))]
	var p:Vector2=pick[1];var u:Vector2=pick[2]
	L.forget()
	if kip==1:L.hard=func(_q):return 2.
	if kip==2:L.hard=func(q):return clampf(2.-(q-p).dot(u)*signf(u.x)/34.-.5,1.,2.)
	if kip==3:L.hard=func(q):return clampf(1.-(q-p).dot(u)*signf(u.x)/34.-.5,0.,1.)
	var g=load("res://coast.tscn").instantiate();root.add_child(g)
	for k in 4:await process_frame
	g.opening.end()
	g.set_physics_process(false);g.life.file="";g.on_action("life_new")
	g.climate.jump(4.45);g.life.time=4.45
	g.scene.update(p,999.);g.scene.finish()
	g.walker.start(g,p);g.life.at=p;g.hud.hide()
	g.view_on_foot(0.,true)
	g.pixel.material.set_shader_parameter("lines",330.);g.fit_resolution()
	for z in 4:await process_frame
	g.camera.size=19.;g.aim=L.xyz(p,.5);g.camera.position=g.aim+g.camera.basis.z*g.back;g.jump_camera();g.place_camera(1.)
	for z in 2:await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_environment("OUT"))
	print("OUT ok")
	quit()
