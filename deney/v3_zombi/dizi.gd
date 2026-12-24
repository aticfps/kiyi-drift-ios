extends SceneTree
# A row of the dead as undead.gd draws them. NE=yuru|saldir|kos|gece  ; works on old and new.
const L=preload("res://world/land.gd")
const Husk=preload("res://life/husk.gd")
func _init():go()
func go():
	var env=func(k,d):return OS.get_environment(k) if OS.has_environment(k) else d
	var neu="RUNS" in Husk.new().get_script().get_script_constant_map()
	var g=load("res://coast.tscn").instantiate();root.add_child(g)
	for k in 4:await process_frame
	g.opening.end()
	g.set_physics_process(false);g.life.file="";g.on_action("life_new")
	var l=g.life
	var hour=float(env.call("SAAT","4.45"))
	g.climate.jump(hour);l.time=hour
	var p=Vector2.ZERO
	for i in 9000:
		var q=Vector2(sin(i*1.3),cos(i*2.1))*(1500.+i*1.7)
		var v=L.sample(q)
		if v[1]>90. and v[3]<.15 and v[4]<.05 and absf(v[7])>90. and L.slope(q).length()<.04:
			p=q;break
	g.scene.update(p,999.);g.scene.finish()
	g.walker.start(g,p);l.at=p;g.hud.hide()
	g.view_on_foot(0.,true)
	var u=l.undead if "undead" in l else l.dead
	var right=Vector2(g.camera.basis.x.x,g.camera.basis.x.z).normalized()
	var near=Vector2(g.camera.basis.z.x,g.camera.basis.z.z).normalized()
	if env.call("BEN","0")=="0":g.walker.hero.body.hide()
	u.show();u.list.clear();u.bodies.clear()
	var kinds=env.call("TUR","0,0,0,0,0,0,0").split(",")
	var looks=env.call("KIM","0,2,3,5,12,10,14").split(",")
	var clips=env.call("NE","drag").split(",")
	var gap=float(env.call("ARA","1.3"))
	for i in kinds.size():
		var z=u.rise(p,int(kinds[i])) if false else null
		z={"p":p,"yaw":0.,"look":int(looks[i%looks.size()]),"who":int(env.call("ILK","40"))+i*7,"kind":int(kinds[i]),"gore":0.,"clip":clips[i%clips.size()],"t":fposmod(.12+i*.27,1.),"size":1.,"y":0.,"floor":-1,"home":Vector2i.ZERO,"fade":1.,"climb":{},"row":0,"from":0.}
		z.p=p+right*((i-(kinds.size()-1)*.5)*gap)+near*(.45 if i%2 else -.3)
		z.was=z.p
		z.y=L.xyz(z.p).y
		z.yaw=-(g.walker.YAW+PI+[.45,-.4,.25,-.3,.4,-.5,.3,-.2][i%8])
		if env.call("YON","")!="":z.yaw=-(g.walker.YAW+PI+deg_to_rad(float(env.call("YON","0"))))
		u.list.append(z)
	var wide=float(env.call("GENIS","4.67"))
	g.pixel.material.set_shader_parameter("lines",300.*wide/11.6);g.fit_resolution()
	for m in u.lit() if u.has_method("lit") else [u.mat]:g.lights.feed(m)
	for z in 6:await process_frame
	g.camera.size=wide;g.aim=L.xyz(p+near*.3,.85);g.camera.position=g.aim+g.camera.basis.z*g.back;g.jump_camera();g.place_camera(1.)
	g.set_process(false)
	for z in 3:
		u.draw(0.);await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_environment("OUT"))
	print("OUT ok ",g.lights.dark)
	quit()
