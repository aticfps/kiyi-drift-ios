extends SceneTree
# Runner eyes in the game as it is played: SAAT, FENER=1 torch, DUVAR=1 trees and a wall between.
const L=preload("res://world/land.gd")
const Husk=preload("res://life/husk.gd")
func _init():go()
func go():
	var env=func(k,d):return OS.get_environment(k) if OS.has_environment(k) else d
	var g=load("res://coast.tscn").instantiate();root.add_child(g)
	for k in 4:await process_frame
	g.opening.end()
	g.set_physics_process(false);g.life.file="";g.on_action("life_new")
	var l=g.life
	var hour=float(env.call("SAAT","4.99"))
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
	u.show();u.list.clear();u.bodies.clear()
	var spots=[[2,-4.4,-2.6,"run"],[2,-1.6,-6.2,"run"],[2,1.2,-7.6,"run"],[2,4.6,-4.2,"run"],[0,2.4,-4.4,"reach"]]
	for i in spots.size():
		var s=spots[i]
		var z={"p":p+right*s[1]+near*s[2],"yaw":0.,"look":[1,4,6,7,8,0,14,2][i],"who":41+i*7,"kind":s[0],"gore":0.,"clip":s[3],"t":fposmod(.12+i*.27,1.),"size":1.,"y":0.,"floor":-1,"home":Vector2i.ZERO,"fade":1.,"climb":{},"row":0,"from":0.}
		z.was=z.p;z.y=L.xyz(z.p).y
		var d=p-z.p
		z.yaw=atan2(d.x,-d.y)
		u.list.append(z)
	g.lights.torch=false
	if true:
		l.bag.append(load("res://life/items.gd").make("flashlight"))
		g.walker.hero.aim=(right*float(env.call("YAN",".22"))-near).normalized()
	if env.call("DUVAR","0")=="1":
		var mat=g.scene.mat
		for w in [[Vector2(-2.2,-2.9),Vector3(1.9,2.2,.25)],[Vector2(.9,-3.8),Vector3(.45,4.5,.45)]]:
			var box=BoxMesh.new();box.size=w[1]
			var m=MeshInstance3D.new();m.mesh=box
			var c=ShaderMaterial.new();c.shader=mat.shader
			var plain=ShaderMaterial.new();plain.shader=Shader.new();plain.shader.code="shader_type spatial;\nrender_mode unshaded;\nuniform vec3 day=vec3(1.);\nvoid fragment(){ALBEDO=vec3(.45,.4,.34)*day;}"
			plain.set_shader_parameter("day",Vector3.ONE*float(env.call("DUVARISIK",".06")))
			m.material_override=plain
			g.add_child(m)
			m.position=L.xyz(p+right*w[0].x+near*w[0].y)+Vector3(0,w[1].y*.5,0)
			m.rotation.y=g.walker.YAW
	for z in 6:await process_frame
	g.pixel.material.set_shader_parameter("lines",300.*7.4/11.6);g.fit_resolution()
	var dt=1./30.
	for n in 195:
		if n==96:g.lights.torch=true
		for i in u.list.size():
			var z=u.list[i]
			var d=(p-z.p)
			var far=d.length()
			# They listen, come on, and stop where the light catches them.
			var v=0.
			if z.kind==2:v=1.5 if n<96 else (0. if n<150 else (3.2 if far>1.3 else 0.))
			else:v=.5 if far>1.2 else 0.
			var clip="reach" if v>0. and v<3. else ("run" if v>=3. else ("idle" if z.kind==2 else "grab"))
			if n<20+i*9:
				v=0.;clip="idle"
			if clip!=z.clip:
				z.from=z.row;z.fade=0.;z.clip=clip
			z.fade=minf(1.,z.fade+dt/.22)
			z.yaw=atan2(d.x,-d.y)
			z.p+=d.normalized()*v*dt
			z.was=z.p;z.y=L.xyz(z.p).y
			z.t=fposmod(z.t+(v*dt/Husk.STRIDE[clip] if v>0. else dt/4.),1.)
		g.camera.size=7.4;g.aim=L.xyz(p-near*1.7,.8);g.camera.position=g.aim+g.camera.basis.z*g.back;g.jump_camera();g.place_camera(1.)
		u.draw(0.)
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg("%s/%04d.jpg"%[OS.get_environment("DIZIN"),n],.95)
	print("OUT ok ",g.lights.dark)
	quit()
