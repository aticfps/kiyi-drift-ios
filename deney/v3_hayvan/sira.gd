extends SceneTree
# The animals side by side, in the game's own picture, through wild.draw. KIM: which kinds, ISIK: hour.
const L=preload("res://world/land.gd")
const Beasts=preload("res://life/beasts.gd")
func env(k,d):return OS.get_environment(k) if OS.has_environment(k) else d
func _init():go()
func go():
	var g=load("res://coast.tscn").instantiate();root.add_child(g)
	for k in 4:await process_frame
	g.opening.end()
	g.set_physics_process(false);g.life.file="";g.on_action("life_new")
	var l=g.life
	g.climate.jump(4.45);l.time=4.45
	var p=Vector2.ZERO
	var skip=int(env("YER","0"))
	for i in 9000:
		var q=Vector2(sin(i*1.3),cos(i*2.1))*(1500.+i*1.7)
		var v=L.sample(q)
		if v[1]>90. and v[3]<.15 and v[4]<.05 and absf(v[7])>90. and L.slope(q).length()<.05:
			skip-=1
			if skip<0:p=q;break
	g.scene.update(p,999.);g.scene.finish()
	g.walker.start(g,p);l.at=p;g.walker.hero.body.hide();g.hud.hide()
	g.view_on_foot(0.,true)
	var right=Vector2(g.camera.basis.x.x,g.camera.basis.x.z).normalized()
	var near=Vector2(g.camera.basis.z.x,g.camera.basis.z.z).normalized()
	var wide=float(env("EN","11"))
	var list=[]
	# kind.male:x:y:turn:phase:gait:neck:lie
	for w in env("KIM","0:-3:0:0,0.1:0:0:0").split(","):
		var f=Array(w.split(":")).map(func(s):return float(s))
		while f.size()<8:f.append(0.)
		var km=str(w.split(":")[0]).split(".")
		var at=p+right*f[1]+near*f[2]
		list.append({"p":at,"was":at,"y":L.y(at),"air":0.,"kind":int(km[0]),"male":km.size()>1 and km[1]=="1","yaw":Vector2.UP.angle_to(right)+f[3],"size":1.,"tone":.97,"gore":0.,"phase":f[4],"gait":f[5],"neck":f[6],"lie":f[7],"spin":0.,"speed":0.,"hp":1.,"mood":"calm"})
		if f.size()>8:list[-1].act=f[8]
	for a in list:
		# The coat it is known by.
		var all=Beasts.COATS.get(a.kind)
		if all!=null:
			var n=int(env("POST","0"))%all.size()
			for i in 500:
				a.tone=.9+i*.0002
				if Beasts.tint(a.kind,a.tone)==all[n][1]:break
	l.wild.herds={"g":{"list":list}};l.wild.dead=[]
	l.wild.show()
	g.pixel.material.set_shader_parameter("lines",300.*wide/11.6);g.fit_resolution()
	var hour=float(env("ISIK","4.45"))
	g.climate.jump(hour)
	for z in 4:await process_frame
	g.camera.size=wide;g.aim=L.xyz(p,.5);g.camera.position=g.aim+g.camera.basis.z*g.back;g.jump_camera();g.place_camera(1.)
	l.wild.draw(.1)
	for z in 3:await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_environment("OUT"))
	print("OUT ok")
	quit()
