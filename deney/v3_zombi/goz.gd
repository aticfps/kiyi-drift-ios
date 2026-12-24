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
	var spots=[[2,-4.6,-1.6,"run"],[2,-2.2,-3.6,"idle"],[2,.9,-4.4,"run"],[2,4.2,-2.6,"reach"],[2,5.9,-.4,"run"],[0,-1.,-2.5,"drag"],[0,2.6,-1.2,"reach"],[1,-3.6,.9,"limp"]]
	for i in spots.size():
		var s=spots[i]
		var z={"p":p+right*s[1]+near*s[2],"yaw":0.,"look":[1,4,6,7,8,0,14,2][i],"who":41+i*7,"kind":s[0],"gore":0.,"clip":s[3],"t":fposmod(.12+i*.27,1.),"size":1.,"y":0.,"floor":-1,"home":Vector2i.ZERO,"fade":1.,"climb":{},"row":0,"from":0.}
		z.was=z.p;z.y=L.xyz(z.p).y
		var d=p-z.p
		z.yaw=atan2(d.x,-d.y)
		u.list.append(z)
	g.lights.torch=env.call("FENER","0")=="1"
	if g.lights.torch:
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
	for z in 6:
		g.lights.update(1./60.) if g.lights.has_method("update") else null
		await process_frame
	print("OUT kutu ",g.lights.casts.box[2]," ",g.lights.casts.drawn," mat ",u.mat.get_shader_parameter("beam_at")," ",u.mat.get_shader_parameter("cast_box"))
	var c=g.lights.casts
	await RenderingServer.frame_post_draw
	var im=c.get_texture().get_image()
	var z0=u.list[2]
	var way=c.way[2];var fr=c.from[2]
	var ahead=(z0.p.x-fr.x)*way.x+(z0.p.y-fr.z)*way.y
	var seen={}
	for y in range(256,512):for x in range(0,256):
		var q=im.get_pixel(x,y)
		if q.r+q.g>0.:
			var far=snappedf((q.r*255.+q.g)/254.*fr.w,.2);seen[far]=seen.get(far,0)+1
	print("OUT uzak ",ahead," reach ",fr.w," fmt ",im.get_format()," ",seen)
	if env.call("GOLGE","1")=="0":
		var b=PackedVector4Array();b.resize(5);u.mat.set_shader_parameter("cast_box",b)
	if env.call("GOLGE","1")=="2":u.mat.set_shader_parameter("beam_stop",null)
	g.set_process(false)
	var wide=float(env.call("GENIS","11.6"))
	g.pixel.material.set_shader_parameter("lines",300.*wide/11.6);g.fit_resolution()
	g.camera.size=wide;g.aim=L.xyz(p-near*float(env.call("ILERI","0")),.8);g.camera.position=g.aim+g.camera.basis.z*g.back;g.jump_camera();g.place_camera(1.)
	for z in 3:
		u.draw(0.);await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_environment("OUT"))
	print("OUT ok ",g.lights.dark)
	quit()
