extends SceneTree
# A runner standing in the dark: eyes only as bright as the light that reaches them.
const L=preload("res://world/land.gd")
const Figure=preload("res://life/figure.gd")
const Husk=preload("res://life/husk.gd")
const F=Figure
const Clip=preload("res://yeni.gd")
func _init():go()
func go():
	var g=load("res://coast.tscn").instantiate();root.add_child(g)
	for k in 4:await process_frame
	g.opening.end()
	g.set_physics_process(false);g.life.file="";g.on_action("life_new")
	var l=g.life
	var hour=float(OS.get_environment("SAAT"))
	g.climate.jump(hour);l.time=hour
	var p=Vector2.ZERO
	for i in 5000:
		var q=Vector2(sin(i*1.3),cos(i*2.1))*(1500.+i*1.7)
		var v=L.sample(q)
		if v[1]>90. and v[3]<.15 and v[4]<.05 and absf(v[7])>90. and L.slope(q).length()<.05:
			p=q;break
	g.scene.update(p,999.);g.scene.finish()
	g.walker.start(g,p);l.at=p;g.hud.hide()
	g.view_on_foot(0.,true)
	var right=Vector2(g.camera.basis.x.x,g.camera.basis.x.z).normalized()
	var near=Vector2(g.camera.basis.z.x,g.camera.basis.z.z).normalized()
	var mats=[]
	for i in 5:
		var node=Node3D.new();g.add_child(node)
		var f=Figure.new();var look=Husk.LOOKS[[1,15,4,0,1][i]]
		f.tone=Color(.6,.62,.5);f.woman=false;f.style=0
		var o={}
		for k in look:
			if look[k] is Array and k!="lacks" and not k in ["coat","hat","feet"]:o[k]={"cut":look[k][0],"col":Color(look[k][1]),"weave":0}
		f.build(node,o)
		node.position=L.xyz(p+right*[-3.2,-1.9,1.7,3.1,.3][i]-near*[1.2,2.5,2.2,.7,3.3][i])
		node.rotation.y=g.walker.YAW+PI+[.5,.25,-.25,-.5,0.][i]
		f.material.set_shader_parameter("v3",1.);f.material.set_shader_parameter("dead",2.)
		mats.append(f.material)
		var m=Clip.new(f)
		var c=Clip.at_(Clip.clip("Sprint_Loop"),i*.23)
		var tip=Quaternion(Vector3.RIGHT,-.25)
		for b in [F.CHEST,F.ARM_L,F.ARM_R,F.FORE_L,F.FORE_R]:c[0][b]=tip*c[0][b]
		c[0][F.HEAD]=Quaternion(Vector3.RIGHT,.3)
		c[1].y-=.05
		m.pose(c)
	g.pixel.material.set_shader_parameter("lines",300.*8./11.6);g.fit_resolution()
	for z in 4:await process_frame
	g.camera.size=8.;g.aim=L.xyz(p-near*.8,.8);g.camera.position=g.aim+g.camera.basis.z*g.back;g.jump_camera();g.place_camera(1.)
	for z in 2:await process_frame
	var like=g.walker.figure.material
	print("OUT ornek ",like)
	for m in mats:
		g.lights.feed(m)
		if like!=null:
			for k in g.AIR:m.set_shader_parameter(k,like.get_shader_parameter(k))
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_environment("OUT"))
	print("OUT dark ",g.lights.dark)
	quit()
