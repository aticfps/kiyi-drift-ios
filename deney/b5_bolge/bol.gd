extends SceneTree
# He fights by the game's own rules. HAL=arm:aim:distance:count:kind  KARE GENIS HUD=1 ACI, TOHUM
const L=preload("res://world/land.gd")
const Items=preload("res://life/items.gd")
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
		if v[1]>90. and v[3]<.15 and v[4]<.05 and absf(v[7])>90. and L.slope(q).length()<.04:
			p=q;break
	g.scene.update(p,999.);g.scene.finish()
	g.walker.start(g,p);l.at=p
	if env.call("HUD","")=="":g.hud.hide()
	if "arrival" in l:l.lesson.set("done",true)
	var h=env.call("HAL","axe:2:1.6:1:0").split(":")
	var u=l.undead
	var f=l.fight
	var out=env.call("DIZIN",".")+"/0"
	DirAccess.make_dir_recursive_absolute(out)
	var wide=float(env.call("GENIS","5"))
	var right=Vector2(g.camera.basis.x.x,g.camera.basis.x.z).normalized().rotated(deg_to_rad(float(env.call("ACI","0"))))
	var gun=f.GUN.has(h[0])
	if h[0]!="fist":
		var item=Items.make(h[0])
		l.bag.append(item)
		if gun:
			item.load=f.GUN[h[0]].holds
			l.bag.append(Items.make(f.GUN[h[0]].ammo,40))
		l.hunt.arm=h[0]
	if "aim_" in f:f.aim_=int(h[1])
	u.list.clear();u.bodies.clear()
	var t=int(env.call("TOHUM","9"))
	u.dice.seed=t;l.dice.seed=t
	for i in int(h[3]):
		var z=u.rise(p+right*(float(h[2])+i*.9)+right.orthogonal()*[0.,.7,-.7,.3][i%4],int(h[4]),int(env.call("KIM","44"))+i*7)
		z.yaw=Vector2.UP.angle_to(-right);z.aim=z.yaw;z.heat=30.;z.sees=true;z.goal=p
	g.walker.face(right)
	var c=p+right*float(env.call("ORTA","1.4"))
	g.aim=L.xyz(c,.6);g.scene.update(p,60.);g.scene.finish()
	g.set_physics_process(true)
	for k in 10:await process_frame
	var wait=int(env.call("ILK","8"))
	var most=int(env.call("ATIS","9"))
	for i in int(env.call("KARE","120")):
		l.body.breath=1.;l.body.health=1.
		if gun:
			if i>=wait and not l.hunt.aiming and f.rest<=0. and f.filling<=0. and most>0 and not u.list.is_empty():l.hunt.hold()
			elif l.hunt.aiming and l.hunt.pull>=1.:
				l.hunt.loose();wait=i+int(env.call("ARA","24"));most-=1
		elif i>=wait and f.blow.is_empty() and most>0 and u.list.any(func(z):return z.p.distance_to(l.here())<1.75):
			f.strike();most-=1
		g.pixel.material.set_shader_parameter("lines",300.*wide/11.6)
		await process_frame
		g.camera.size=wide;g.aim=L.xyz(c,.6);g.camera.position=g.aim+g.camera.basis.z*g.back;g.jump_camera();g.place_camera(1.)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg("%s/%04d.jpg"%[out,i],.95)
	print("OUT olu %d diri %s parca %d"%[u.bodies.size(),u.list.map(func(z):return [snappedf(z.hp,.01),z.get("code",0),z.get("parts",{}),z.low]),u.get("pieces").size() if u.get("pieces")!=null else -1])
	quit()
