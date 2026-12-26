extends SceneTree
# The lasso filmed: SAHNE=geyik|agac|zombi|yuk|surek, SON seconds, KAC=every n frames, TEK=close camera.
const L=preload("res://world/land.gd")
const Items=preload("res://life/items.gd")
const Beasts=preload("res://life/beasts.gd")
func _init():go()
func go():
	var env=func(k,d):return OS.get_environment(k) if OS.has_environment(k) else d
	var g=load("res://coast.tscn").instantiate();root.add_child(g)
	for k in 4:await process_frame
	g.opening.end()
	g.set_physics_process(false);g.life.file="";g.on_action("life_new")
	g.life.saga.clear()
	var l=g.life
	l.lesson.at=-1
	l.deeds.feats=null
	l.events.share=0.
	var what=env.call("SAHNE","geyik")
	var p=Vector2(float(env.call("X","1169.8")),float(env.call("Y","-613.6")))
	g.scene.update(p,999.);g.scene.finish();g.walker.start(g,p);l.at=p;g.walker.hero.p=p
	g.aim=L.xyz(p)
	g.climate.jump(floorf(l.time)+float(env.call("SAAT","16"))/24.);l.time=g.climate.time
	g.climate.cloud=.2;g.weather.rain=0.;g.weather.snowfall=0.
	l.undead.clear();l.wild.clear();l.undead.share=0.;l.wild.show();l.undead.show()
	l.bag=[Items.make("lasso")]
	l.hunt.arm="lasso"
	l.body.breath=1.
	g.set_physics_process(true)
	for k in 40:await process_frame
	seed(3)
	l.notes.clear()
	g.camera.size=float(env.call("GENIS","9.5"))
	var r=l.lasso
	r.dice.seed=int(env.call("ZAR","5"))
	var kind={"geyik":Beasts.DEER,"agac":Beasts.DEER,"surek":Beasts.SHEEP,"domuz":Beasts.BOAR}.get(what,-1)
	var a=null
	var z=null
	var dir=Vector2.from_angle(float(env.call("YON","-.5")))
	p=l.here()
	if kind>=0:
		var at=p+dir*5.5
		var plan_={"kind":kind,"n":1,"points":[at,at,at,at,at,at],"seed":5}
		l.wild.plans[Vector2i(7000,kind)]=plan_
		var h=l.wild.raise(Vector2i(7000,kind),plan_,1,at)
		a=h.list[0];a.size=1.;a.male=kind==Beasts.DEER;a.yaw=Vector2.UP.angle_to(dir.orthogonal());a.aim=a.yaw
	elif what=="zombi":
		z=l.undead.rise(p+dir*6.,0,31);z.heat=0.;z.yaw=Vector2.UP.angle_to(-dir)
	else:
		l.wild.lay(Beasts.DEER,true,p+dir*3.5,1.,1.)
	print("OUT BASLA ",Engine.get_process_frames())
	var to=float(env.call("SON","14"));var n=int(env.call("KAC","0"));var i=0;var j=0
	var stick=Vector2.ZERO
	if what=="agac":
		var near=g.scene.solids_near(p,9.)
		print("OUT agaclar ",near)
	while i/30.<to:
		var t=i/30.
		l.wild.look=99.
		if z==null and not l.undead.list.is_empty():
			print('OUT zombi vardi ',l.undead.list.size())
			l.undead.clear();l.undead.show()
		if i==20:
			l.hunt.hold();l.hunt.point(dir)
		if i==72:l.hunt.loose()
		if a!=null and i<110 and r.got.is_empty():a.fear=-9.;a.mood="calm";a.goal=a.p;a.wait=2.;a.look=0.
		stick=Vector2.ZERO
		if r.state=="held":
			match what:
				"geyik","domuz":
					if t>7. and i%60==0:l.hunt.hold()
					if t>7. and i%60==44:l.hunt.loose()
				"zombi":
					if r.age>.25 and t<6.:r.hauling=true
					elif t>=6.:
						r.hauling=false;stick=(-dir).rotated(g.walker.YAW)*.6
				"yuk":stick=(-dir).rotated(g.walker.YAW)*.75
				"surek":
					if r.got.left<=0.:stick=Vector2.from_angle(2.6+.8*sin(t*.5))*.7
				"agac":
					if r.age>float(env.call("BAGLA","1.2")):
						var o=r.post_near(l.here())
						if not l.doing.is_empty():pass
						elif not o.is_empty():
							l.start("rope_tie",o)
						else:
							var near=g.scene.solids_near(l.here(),9.).filter(func(q):return q.z>.1 and q.z<.6)
							if not near.is_empty():stick=(Vector2(near[0].x,near[0].y)-l.here()).normalized().rotated(g.walker.YAW)*.8
		elif r.state=="tied" and what=="agac":stick=Vector2.from_angle(-.1)*.55 if t<9.2 else Vector2.ZERO
		g.hud.stick=stick
		await RenderingServer.frame_post_draw
		if n>0 and i%n==0:
			root.get_texture().get_image().save_png("%s/%04d.png"%[env.call("DIZIN","."),j]);j+=1
		if i==-50:print("OUT cizim ",r.sheet.is_visible_in_tree()," ",r.sheet.multimesh.get_instance_transform(3)," ",r.sheet.multimesh.mesh.get_aabb()," ",r.sheet.multimesh.visible_instance_count," el ",r.palm()," ",l.here())
		if i%30==0:print("KARE %.1f %s ip %.1f gergin %.2f surukle %.2f kalan %.2f nefes %.2f bukum %d suru %s"%[t,r.state,r.long,r.strain,r.drag,r.got.get("left",-1.),l.body.breath,r.bends.size(),l.wild.herds.values().map(func(q):return [q.kind,q.list.size(),q.list.map(func(b):return snappedf(b.p.distance_to(l.here()),.1))])])
		i+=1
		await process_frame
	print("OUT kare ",j)
	quit()
