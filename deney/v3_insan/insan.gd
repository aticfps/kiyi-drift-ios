extends SceneTree
# People as the game itself makes them: NE=kamp (who(), dressed()), kaban (winter), alet (tools), gece (torch), ekran (character page).
const L=preload("res://world/land.gd")
const Figure=preload("res://life/figure.gd")
const Person=preload("res://life/person.gd")
const Items=preload("res://life/items.gd")
const Motion=preload("res://life/motion.gd")
func _init():go()
func go():
	var ne=OS.get_environment("NE")
	var hour=float(OS.get_environment("SAAT")) if OS.has_environment("SAAT") else 4.45
	var g=load("res://coast.tscn").instantiate();root.add_child(g)
	for k in 4:await process_frame
	g.opening.end()
	if ne=="ekran":
		g.life.file="";g.on_action("life_new" if OS.get_environment("YENI")!="" else "life_new")
		for z in 3:await process_frame
		g.on_action("life_make") 
		for z in 5:await process_frame
		return
	g.set_physics_process(false);g.life.file="";g.on_action("life_new")
	var l=g.life
	g.climate.jump(hour);l.time=hour
	var p=Vector2.ZERO
	for i in 9000:
		var q=Vector2(sin(i*1.3),cos(i*2.1))*(1500.+i*1.7)
		var v=L.sample(q)
		if v[1]>90. and v[3]<.15 and v[4]<.05 and absf(v[7])>90. and L.slope(q).length()<.04:
			p=q;break
	g.scene.update(p,999.);g.scene.finish()
	g.walker.start(g,p);l.at=p;g.hud.hide()
	if ne!="gece":g.walker.hero.body.hide()
	g.view_on_foot(0.,true)
	var right=Vector2(g.camera.basis.x.x,g.camera.basis.x.z).normalized()
	var near=Vector2(g.camera.basis.z.x,g.camera.basis.z.z).normalized()
	var tools=["axe","shovel","rifle","pistol","torch","pitch_axe","crowbar","log"]
	for i in 8:
		var w=l.folk.who("deneme%s"%OS.get_environment("KAMP"),i,"camp")
		var worn=l.folk.dressed(w)
		if ne=="kaban":worn=Items_winter(w,i)
		var node=Node3D.new();g.add_child(node)
		var f=Figure.new()
		Person.colour(f,w.look)
		f.build(node,Items.outfit(worn))
		if ne=="alet":f.hold(tools[i])
		node.scale=Vector3.ONE*w.size*Figure.BUILDS[Person.SHAPES[w.look.build]][4]
		node.position=L.xyz(p+right*(i-3.5)*1.12+near*(.35 if i%2 else -.2)+(near*1.1 if ne=="gece" else Vector2.ZERO))
		node.rotation.y=g.walker.YAW+PI+[.3,-.3,.2,-.2,.35,-.25,.3,-.3][i]
		var m=Motion.new(f)
		m.manner(hash(w.name),w.old,w.woman)
		if ne=="alet":
			m.holding=1. if i==4 else 0.;m.load=1. if i==7 else 0.
			if i in [0,1,5]:
				m.act("chop" if i!=1 else "dig",9.);m.stroke=.2
		for z in 60*(8+i):m.tick(1./60.)
		l.folk.set_meta("m%d"%i,m)
		l.heaps[Vector2(-9999-i,0)]=node;node.set_meta("figure",f)
		print("OUT ",i," ",w.name," ",Person.SHAPES[w.look.build]," ",m.pose_)
	var wide=float(OS.get_environment("GENIS")) if OS.has_environment("GENIS") else 4.67
	g.pixel.material.set_shader_parameter("lines",300.*wide/11.6);g.fit_resolution()
	if ne=="gece":g.lights.torch=true
	for z in 6:await process_frame
	g.camera.size=wide;g.aim=L.xyz(p+near*.3,.85);g.camera.position=g.aim+g.camera.basis.z*g.back;g.jump_camera();g.place_camera(1.)
	for z in 3:await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_environment("OUT"))
	print("OUT ok ",g.walker.figure.material.get_shader_parameter("daylight"),g.lights.dark)
	quit()
func Items_winter(w,i)->Dictionary:
	var worn={}
	for id in [["sweater","parka","jeans","boots","beanie"],["shirt","long_coat","jeans","boots"],["shirt","jacket","cargo","boots","cap"],["hoodie","leather_jacket","jeans","sneakers"],["sweater","raincoat","jeans","rubber"],["shirt","blazer","jeans","boots"],["sweater","parka","skirt","boots","scarf"],["tee","vest","cargo","boots","flat_cap"]][i]:worn[Items.DEF[id].slot]=Items.make(id)
	return worn
