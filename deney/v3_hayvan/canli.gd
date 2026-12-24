extends SceneTree
# The new animals in the game itself: SAHNE says what happens; frames are cut out round the animal.
const L=preload("res://world/land.gd")
const Beasts=preload("res://life/beasts.gd")
func env(k,d):return OS.get_environment(k) if OS.has_environment(k) else d
func _init():go()
func go():
	var g=load("res://coast.tscn").instantiate();root.add_child(g)
	for k in 4:await process_frame
	g.opening.end()
	g.set_physics_process(false);g.life.file="";g.on_action("life_new")
	var s=g.life;var what=env("SAHNE","ayi")
	var time={"kurt":4.45,"gunduz":4.45}.get(what,4.45)
	g.climate.jump(time);s.time=time
	var p=Vector2.ZERO
	for i in 9000:
		var q=Vector2(sin(i*1.3),cos(i*2.1))*(1500.+i*1.7)
		var v=L.sample(q)
		if v[1]>90. and v[3]<.15 and v[4]<.05 and absf(v[7])>90. and L.slope(q).length()<(.05 if what!="yamac" else .4) and L.slope(q).length()>(0. if what!="yamac" else .22):p=q;break
	g.scene.update(p,999.);g.scene.finish()
	g.walker.start(g,p);s.at=p;g.walker.hero.p=p;g.hud.hide()
	g.view_on_foot(0.,true)
	g.set_process(false)
	var w=s.wild
	w.show()
	var kind={"ayi":Beasts.BEAR,"kurt":Beasts.WOLF,"domuz":Beasts.BOAR,"kopek":Beasts.DOG,"geyik":Beasts.DEER,"yamac":Beasts.COW,"ordek":Beasts.DUCK}[what]
	var right=Vector2(g.camera.basis.x.x,g.camera.basis.x.z).normalized()
	var at=p+right*{"ayi":5.,"kurt":14.,"domuz":5.}.get(what,3.)
	var q={"kind":kind,"n":1,"points":[at,at,at,at,at,at],"seed":5}
	w.herds.clear();w.plans[Vector2i(7000,kind)]=q
	var h=w.raise(Vector2i(7000,kind),q,2 if what=="kurt" else 1,at)
	for a in h.list:a.size=1.;a.yaw=Vector2.UP.angle_to(p-a.p);a.aim=a.yaw
	var a=h.list[0]
	var out=[]
	var fell=false
	for i in 150:
		var c=i/30.
		if what=="ayi" and i<8:a.fear=.9;a.think=0.;w.dice.seed=i
		if what=="domuz" and i==3:a.mood="charge";a.wait=5.
		if what=="kurt" and i==6:w.howls(h)
		if what=="kurt":
			for b in h.list:b.mood="stalk";b.goal=b.p;b.think=9.
		if what=="kopek":a.mood="calm";a.goal=a.p;a.think=9.;a.look=8. if i<100 else 0.
		if what=="geyik" and not fell:a.mood="flee";a.think=9.
		if what in ["geyik","yamac"] and i==40:w.fell(h,a);fell=true
		w.clock+=0.
		w.step(1./30.)
		g.walker.hero.p=p if what!="geyik" or not fell else p
		w.draw(1./30.)
		var eye=a.p if not (fell and not w.dead.is_empty()) else w.dead[0].p
		if what in ["ayi","domuz"]:eye=p.lerp(a.p,.5)
		if what=="kurt":eye=(h.list[0].p+h.list[1].p)*.5
		g.camera.size=float(env("EN","4"));g.pixel.material.set_shader_parameter("lines",300.*g.camera.size/11.6)
		if i==0:g.fit_resolution()
		g.aim=L.xyz(eye,.5);g.camera.position=g.aim+g.camera.basis.z*g.back;g.jump_camera();g.place_camera(1.)
		if i<4 or what=="yamac":g._process(1./30.)
		await process_frame
		if i%6==5:
			await RenderingServer.frame_post_draw
			var im=root.get_texture().get_image()
			im.resize(480,240,Image.INTERPOLATE_NEAREST)
			out.append(im)
	var all=Image.create(480*5,240*5,false,out[0].get_format())
	for i in out.size():all.blit_rect(out[i],Rect2i(0,0,480,240),Vector2i(i%5*480,i/5*240))
	all.save_png(OS.get_environment("OUT"))
	print("OUT ok ",a.mood," ",s.body.wounds.size())
	quit()
