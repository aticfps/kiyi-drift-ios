extends SceneTree
# Zombies and runners, present (YENI=0) and proposed; three deer below.
const L=preload("res://world/land.gd")
const Figure=preload("res://life/figure.gd")
const Husk=preload("res://life/husk.gd")
const M=preload("res://life/motion.gd")
const F=Figure
const Pelts=preload("res://life/pelts.gd")
const Clip=preload("res://yeni.gd")
func _init():go()
func go():
	var neu=OS.get_environment("YENI")=="1"
	var night=OS.get_environment("GECE")=="1"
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
	var who=[0,2,12,14, 1,15,4]
	for i in 7:
		var runs=i>3
		var node=Node3D.new();g.add_child(node)
		var f=Figure.new();var look=Husk.LOOKS[who[i]]
		f.woman=look.has("woman");f.style=look.get("style",0);f.girth=look.get("fat",0.);f.lacks=look.get("lacks",[]) if not neu else []
		f.tone=Color(.6,.62,.5)
		var o={}
		for k in look:
			if look[k] is Array and k!="lacks":o[k]={"cut":look[k][0],"col":Color(look[k][1]),"weave":look[k][2] if look[k].size()>2 else 0}
		if neu and runs:o.erase("coat");o.erase("hat");o.erase("feet")
		if neu and runs and i==5:o.erase("top")
		f.build(node,o)
		node.position=L.xyz(p+right*((i-3)*1.3+(.25 if runs else -.1))+near*(.35 if i%2 else -.25))
		node.rotation.y=g.walker.YAW+PI+([.5,-.7,.3,-1.2,.9,-.8,1.35][i] if not night else [.2,-.3,.3,-.2,.35,-.45,.6][i])
		var t=i*.23
		if neu:
			f.material.set_shader_parameter("v3",1.)
			f.material.set_shader_parameter("dead",2. if runs else 1.)
			var ink=ShaderMaterial.new();ink.shader=load("res://life/ink.gdshader")
			ink.set_shader_parameter("grow",.012);ink.set_shader_parameter("dead",2. if runs else 1.)
			f.material.next_pass=ink
			var m=Clip.new(f)
			if runs:
				var c=Clip.at_(Clip.clip("Sprint_Loop"),t)
				var tip=Quaternion(Vector3.RIGHT,-.42)
				for b in [F.CHEST,F.ARM_L,F.ARM_R,F.FORE_L,F.FORE_R]:c[0][b]=tip*c[0][b]
				c[0][F.HEAD]=Quaternion(Vector3.UP,[0,0,0,0,.15,-.2,.1][i])*Quaternion(Vector3.RIGHT,.22)
				# One arm reaching, the other thrown back.
				var s=0 if i%2 else 1
				c[0][F.ARM_L+s]=Quaternion(Vector3.RIGHT,1.25)*Quaternion(Vector3.BACK,.15*(1-2*s))
				c[0][F.FORE_L+s]=Quaternion(Vector3.RIGHT,1.65)
				c[1].y-=.05
				m.pose(c)
			else:
				var c=Clip.at_(Clip.clip(Clip.find("Zombie_Walk")),t)
				var up=Quaternion(Vector3.RIGHT,[.3,.42,.22,.36][i])*Quaternion(Vector3.BACK,[.12,-.16,.18,-.1][i])
				for b in [F.CHEST,F.ARM_L,F.ARM_R,F.FORE_L,F.FORE_R]:c[0][b]=up*c[0][b]
				c[0][F.HEAD]=Quaternion(Vector3.BACK,[.3,-.35,.25,.4][i])*Quaternion(Vector3.RIGHT,.5)*c[0][F.HEAD]
				m.pose(c)
			ink.set_shader_parameter("bones",f.rows)
		else:
			f.material.set_shader_parameter("dead",0.)
			var m=M.new(f)
			var pose=Husk.moment(m,"run" if runs else ["drag","limp","reach","claw"][i],t)
			f.settle(pose[0],pose[1]);f.material.set_shader_parameter("bones",f.rows)
	if night:
		g.climate.jump(4.96);l.time=4.96
	for i in 0 if night else 3:
		var d=(Pelts.deer2 if neu else Pelts.deer).call(load("res://world/batch.gd").new(),i!=1)
		var mm=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.use_custom_data=true;mm.use_colors=true
		mm.mesh=d.mesh;mm.instance_count=1
		var at=p+near*3.+right*(i-1)*3.1
		mm.set_instance_transform(0,Transform3D(Basis(Vector3.UP,[PI*.5+.2,PI*.5-.3,-PI*.5-.35][i]+g.walker.YAW),L.xyz(at)))
		mm.set_instance_color(0,Color(1,1,1,0))
		mm.set_instance_custom_data(0,Color([.0,.2,.6][i],[0.,1.,1.4][i],[.5,-.9,.2][i],0))
		var n=MultiMeshInstance3D.new();n.multimesh=mm
		var mat=ShaderMaterial.new();mat.shader=load("res://life/beast.gdshader")
		var mats=[mat]
		if neu:
			var ink=ShaderMaterial.new();ink.shader=load("res://life/inkbeast.gdshader");mat.next_pass=ink;mats.append(ink)
		for w in mats:
			for k in ["high","along","graze","ears","wag","supple"]:w.set_shader_parameter(k,d[k])
		n.material_override=mat;g.add_child(n)
	g.pixel.material.set_shader_parameter("lines",300.*7./11.6*float(OS.get_environment("SIK")));g.fit_resolution()
	for z in 4:await process_frame
	g.camera.size=7.;g.aim=L.xyz(p+near*1.4,.8);g.camera.position=g.aim+g.camera.basis.z*g.back;g.jump_camera();g.place_camera(1.)
	for z in 2:await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_environment("OUT"))
	print("OUT ok")
	quit()
