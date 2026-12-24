extends SceneTree
# Present and proposed people, and deer, in the game's own picture. YENI=1 the proposed ones.
const L=preload("res://world/land.gd")
const Figure=preload("res://life/figure.gd")
const Person=preload("res://life/person.gd")
const Items=preload("res://life/items.gd")
const Pelts=preload("res://life/pelts.gd")
const New=preload("res://life/motion.gd")
const Clip=preload("res://yeni.gd")
func _init():go()
func go():
	var neu=OS.get_environment("YENI")=="1"
	var g=load("res://coast.tscn").instantiate();root.add_child(g)
	for k in 4:await process_frame
	g.opening.end()
	g.set_physics_process(false);g.life.file="";g.on_action("life_new")
	var l=g.life
	g.climate.jump(4.45);l.time=4.45
	var p=Vector2.ZERO
	for i in 5000:
		var q=Vector2(sin(i*1.3),cos(i*2.1))*(1500.+i*1.7)
		var v=L.sample(q)
		if v[1]>90. and v[3]<.15 and v[4]<.05 and absf(v[7])>90. and L.slope(q).length()<.05:
			p=q;break
	g.scene.update(p,999.);g.scene.finish()
	g.walker.start(g,p);l.at=p;g.walker.hero.body.hide();g.hud.hide()
	g.view_on_foot(0.,true)
	var right=Vector2(g.camera.basis.x.x,g.camera.basis.x.z).normalized()
	var near=Vector2(g.camera.basis.z.x,g.camera.basis.z.z).normalized()
	for i in 7:
		var w=l.folk.who("galeri",[0,3,5,9,12,17,21][i],"loner")
		var node=Node3D.new();g.add_child(node)
		var f=Figure.new();Person.colour(f,w.look)
		if f.has_method("shape"):f.shape(w)
		f.build(node,Items.outfit(l.folk.dressed(w)))
		node.position=L.xyz(p+right*(i-3)*1.25+near*(.4 if i%2 else -.2))
		node.rotation.y=g.walker.YAW+PI+[.5,-.6,.2,-1.3,.9,-.2,.6][i]
		if neu:
			f.material.set_shader_parameter("v3",1.)
			var ink=ShaderMaterial.new();ink.shader=load("res://life/ink.gdshader")
			ink.set_shader_parameter("grow",float(OS.get_environment("INK")))
			f.material.next_pass=ink
			var m=Clip.new(f)
			m.phase=i*.21
			if i%3==0:
				var m2=New.new(f);m2.snap();m2.tick(0.)
			else:m.pose(Clip.at_(Clip.clip("Walk_Formal_Loop"),i*.21))
			ink.set_shader_parameter("bones",f.rows)
		else:
			var m=New.new(f)
			if i%3!=0:m.speed=1.45;m.stride=i*.21
			m.snap();m.tick(0.)
	for i in 0:
		var d=(Pelts.deer2 if neu else Pelts.deer).call(load("res://world/batch.gd").new(),i!=1)
		var mm=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.use_custom_data=true;mm.use_colors=true
		mm.mesh=d.mesh;mm.instance_count=1
		var at=p+near*2.9+right*(i-1)*3.
		mm.set_instance_transform(0,Transform3D(Basis(Vector3.UP,[PI*.5+.2,-.9,-PI*.5-.5][i]+g.walker.YAW),L.xyz(at)))
		mm.set_instance_color(0,Color(1,1,1,0))
		mm.set_instance_custom_data(0,Color([.0,.2,.6][i],[0.,1.,1.][i],[.3,.5,-1.][i] if i<2 else 0.,0))
		var n=MultiMeshInstance3D.new();n.multimesh=mm
		var mat=ShaderMaterial.new();mat.shader=load("res://life/beast.gdshader")
		for k in ["high","along","graze","ears","wag","supple"]:mat.set_shader_parameter(k,d[k])
		n.material_override=mat;g.add_child(n)
	g.pixel.material.set_shader_parameter("lines",float(OS.get_environment("SATIR"))*7./11.6);g.fit_resolution()
	g.climate.jump(4.45)
	for z in 4:await process_frame
	g.camera.size=7.;g.aim=L.xyz(p+near*.4,.8);g.camera.position=g.aim+g.camera.basis.z*g.back;g.jump_camera();g.place_camera(1.)
	for z in 2:await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_environment("OUT"))
	print("OUT ok")
	quit()
