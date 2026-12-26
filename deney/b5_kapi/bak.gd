extends SceneTree
# One car, he gets in and out; frames of chosen moments. DIZIN, TUR kind
const L=preload("res://world/land.gd")
func _init():go()
func go():
	var env=func(k,d):return OS.get_environment(k) if OS.has_environment(k) else d
	var g=load("res://coast.tscn").instantiate();root.add_child(g)
	for k in 4:await process_frame
	g.opening.end()
	g.set_physics_process(false);g.life.file="";g.on_action("life_new")
	var l=g.life
	g.climate.jump(4.45);l.time=4.45
	var p=Vector2.ZERO
	for i in 9000:
		var q=Vector2(sin(i*1.3),cos(i*2.1))*(1500.+i*1.7)
		var v=L.sample(q)
		if v[1]>90. and v[3]<.15 and v[4]<.05 and absf(v[7])>90. and (L.slope(q).length()<.04 if not OS.has_environment("EGIM") else L.slope(q).length()>.14 and L.slope(q).length()<.24):
			p=q;break
	g.scene.update(p,999.);g.scene.finish()
	g.walker.start(g,p);l.at=p;g.hud.hide()
	var Mechanic=load("res://drive/mechanic.gd")
	var out=OS.get_environment("DIZIN")
	var wide=float(env.call("GENIS","4.6"))
	# kind:how:turn:side
	var h=0
	for one in env.call("HALLER","coupe:leg:0:-1").split(","):
		var a=one.split(":")
		var how=a[1]
		var turned=deg_to_rad(float(a[2]))
		var side=float(a[3])
		DirAccess.make_dir_recursive_absolute(out+"/%d"%h)
		if g.life.driving():g.change_seat(false)
		g.doorway.stop(g)
		var c=Mechanic.blank(p+Vector2(3.,0.),turned)
		c.kind=a[0]
		l.cars.list=[c];l.cars.fresh.clear()
		g.hud.hide();l.body.wounds.clear();l.undead.list.clear()
		var M=load("res://drive/makes.gd").KINDS[a[0]]
		g.walker.hero.p=c.p+Vector2(side*(M.half.x+1.3),1.).rotated(turned)
		g.aim=L.xyz(c.p,.75)
		g.scene.update(c.p,60.);g.scene.finish()
		g.set_physics_process(true)
		for z in 12:await process_frame
		if how=="hurt":l.body.hurt("leg_l","deep",.4);l.body.hurt("leg_l","deep",.4)
		var again=func():
			l.undead.after=1 if how=="haste" else 0
			if "luck" in g.doorway:
				g.doorway.last={"leg":"seat","seat":"leg"}.get(how,"")
				g.doorway.luck.seed=3
		again.call()
		g.board_car(c)
		var n=0
		var off=int(env.call("IN","72"))
		for i in int(env.call("KARE","125")):
			l.undead.list.clear()
			again.call()
			if i==off:g.change_seat(false)
			g.pixel.material.set_shader_parameter("lines",300.*wide/11.6)
			await process_frame
			g.camera.size=wide;g.aim=L.xyz(c.p,.75);g.camera.position=g.aim+g.camera.basis.z*g.back;g.jump_camera();g.place_camera(1.)
			await RenderingServer.frame_post_draw
			print("KARE ",h," ",n)
			if i%int(env.call("HER","1"))==0:root.get_texture().get_image().save_jpg("%s/%d/%04d.jpg"%[out,h,n],.95)
			n+=1
		print("OUT ",one," ",g.doorway.get("chosen"))
		h+=1
	quit()
