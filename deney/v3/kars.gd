extends SceneTree
# Old, present and clip-driven walk side by side on real ground, in the game's own picture.
const L=preload("res://world/land.gd")
const Figure=preload("res://life/figure.gd")
const Person=preload("res://life/person.gd")
const Items=preload("res://life/items.gd")
const Old=preload("res://life/motion_old.gd")
const New=preload("res://life/motion.gd")
const Clip=preload("res://yeni.gd")
var E=OS.get_environment
func _init():go()
func go():
	var g=load("res://coast.tscn").instantiate()
	root.add_child(g)
	for k in 4:await process_frame
	g.opening.end()
	g.set_physics_process(false)
	g.life.file="";g.on_action("life_new")
	var l=g.life
	g.climate.jump(4.47);l.time=4.47
	var want=float(OS.get_environment("EGIM"))
	var v0=float(OS.get_environment("HIZ"));var v1=float(OS.get_environment("HIZ2")) if OS.has_environment("HIZ2") else v0
	var secs=float(OS.get_environment("SN"))
	var p=Vector2.INF;var dir=Vector2.RIGHT
	var rng=RandomNumberGenerator.new();rng.seed=5
	var across=Vector2.RIGHT.rotated(-g.walker.YAW)   # to the right on the screen
	for i in 60000:
		var q=Vector2(rng.randf_range(-4000,4000),rng.randf_range(-4000,4000))
		var s=(L.y(q+across*14.)-L.y(q-across*4.))/18.
		if absf(s-want)>.03:continue
		var side=across.orthogonal()
		if absf(L.y(q+side*3.)-L.y(q-side*3.))/6.>.08+absf(want)*.3:continue
		var bad=false
		for k in range(-4,20,2):
			var e=(L.y(q+across*(k+1))-L.y(q+across*(k-1)))/2.
			if absf(e-want)>.07:bad=true
		if bad:continue
		var z=L.sample(q);var z2=L.sample(q+across*12.)
		if z[1]>60. and z[3]<.25 and z[4]<.1 and z2[3]<.25 and absf(z[7])>60.:
			p=q;break
	if p==Vector2.INF:print("OUT yer yok");quit();return
	g.scene.update(p,999.);g.scene.finish()
	g.walker.start(g,p);l.at=p;g.walker.hero.body.hide();g.hud.hide()
	var made=[]
	var w=l.folk.who("galeri",3,"loner")
	for k in 3:
		var node=Node3D.new();g.add_child(node)
		var f=Figure.new()
		Person.colour(f,w.look)
		if f.has_method("shape"):f.shape(w)
		f.build(node,Items.outfit(l.folk.dressed(w)))
		var m=[Old,New,Clip][k].new(f)
		if k==2:m.ground=func(q):return L.y(q)
		made.append([node,f,m])
	var lines=float(OS.get_environment("SATIR"));var size=float(OS.get_environment("BOYUT"))
	g.pixel.material.set_shader_parameter("lines",lines);g.fit_resolution()
	var fps=60;var n=int(secs*fps)
	var out=FileAccess.open(OS.get_environment("OUT"),FileAccess.WRITE)
	var x=0.
	for i in n:
		var v=lerpf(v0,v1,smoothstep(.25,.75,float(i)/n)) if v1!=v0 else v0
		x+=v/fps
		if x>13.:x-=0.
		for k in 3:
			var q=p+across*x+across*(k-1)*1.55
			var m=made[k][2]
			made[k][0].position=L.xyz(q)
			made[k][0].rotation.y=-Vector2.UP.angle_to(across)+float(OS.get_environment("DON") if OS.has_environment("DON") else "0")
			m.speed=v
			if k<2:
				m.stride+=v/fps/[Old,New][k].stride_length(v)
				if i==0:m.snap()
				m.tick(1./fps)
			else:m.tick(1./fps,made[k][0].transform)
		g.walker.hero.p=p+across*x
		g.view_on_foot(1./fps,i==0)
		g.camera.size=size
		g.aim=L.xyz(p+across*x,.86);g.camera.position=g.aim+g.camera.basis.z*g.back
		g.jump_camera();g.place_camera(1.)
		if i==0:
			for z in 3:await process_frame
		await RenderingServer.frame_post_draw
		var im=root.get_texture().get_image();im.convert(Image.FORMAT_RGB8);out.store_buffer(im.get_data())
	out.close()
	print("OUT ",root.size," ",n," adim klip ",made[2][2].stride())
	quit()
