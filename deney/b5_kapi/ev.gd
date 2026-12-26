extends SceneTree
# He works the door of a house. HALLER: use:side:how:what, e.g. house:out:plain:open
const L=preload("res://world/land.gd")
func _init():go()
func go():
	var env=func(k,d):return OS.get_environment(k) if OS.has_environment(k) else d
	var g=load("res://coast.tscn").instantiate();root.add_child(g)
	for k in 4:await process_frame
	g.opening.end()
	g.set_physics_process(false);g.life.file="";g.on_action(OS.get_environment("MOD") if OS.has_environment("MOD") else "life")
	var l=g.life
	g.climate.jump(4.45);l.time=4.45
	var out=OS.get_environment("DIZIN")
	var wide=float(env.call("GENIS","5.2"))
	var cam=Vector2(g.camera.basis.z.x,g.camera.basis.z.z).normalized()
	var AT={"house":Vector2(-464.8751,696.5186),"hut":Vector2(-633.8751,735.5186),"flat":Vector2(-503.8751,735.5186),"hall":Vector2(-412.8751,735.5186),"public":Vector2(-542.8751,696.5186),"flat2":Vector2(-568.8751,735.5186)}
	var h=0
	for one in env.call("HALLER","house:out:plain:open").split(","):
		var a=one.split(":")
		DirAccess.make_dir_recursive_absolute(out+"/%d"%h)
		var way_=int(a[0].get_slice("#",1)) if "#" in a[0] else 0
		var p:Vector2=AT[a[0].get_slice("#",0)]
		g.scene.update(p,45.);g.scene.finish()
		var it=null
		for k in g.scene.chunks:
			for j in g.scene.chunks[k].items:
				if j.get("build")!=null and j.build.p.distance_to(p)<1.:it=j
		var s=it.build
		var hs=l.house
		l.undead.list.clear();l.folk.list.clear();l.wild.herds.clear()
		hs.drop();hs.take(it);hs.collect(0,true)
		var w=hs.ways[way_]
		print("OUT ways ",hs.ways)
		hs.set_door(way_,a[3]=="shut")
		var q=Vector2(w.x+.1,w.z+(.75 if a[1]=="out" else -.95))
		g.walker.start(g,hs.to_world(q));g.walker.hero.p=hs.to_world(q);l.at=g.walker.hero.p
		g.walker.face(Vector2.UP.rotated(s.yaw)*(1. if a[1]=="out" else -1.))
		g.hud.hide()
		g.aim=Vector3(g.walker.hero.p.x,s.y+1.,g.walker.hero.p.y);g.camera.position=g.aim+g.camera.basis.z*g.back;g.jump_camera()
		g.set_physics_process(true)
		for z in 14:
			l.undead.list.clear();l.folk.list.clear();l.undead.after=0
			await process_frame
		l.low=a[2]=="quiet"
		if "grip" in l:l.grip.last={"plain":"palm","palm":"plain"}.get(a[2],"");l.grip.luck.seed=(4 if a[2]=="palm" else 1)
		var n=0
		print("OUT here ",g.walker.hero.p," house ",hs.s.is_empty()," chunks ",g.scene.chunks.size()," seed ",g.sim.p)
		for i in int(env.call("KARE","60")):
			l.undead.list.clear();l.folk.list.clear()
			l.undead.after=1 if a[2]=="haste" else 0
			if i==6:
				if a[3]=="ram":l.grip.ram(hs.leaves.all[way_],4.)
				elif a[3]=="rattle":l.grip.rattle(hs.leaves.all[way_]);hs.leaves.shake(way_)
				else:hs.use_door(way_)
				print("OUT ",one," ",l.grip.task.get("how") if "grip" in l else ""," hand ",l.grip.task.get("hand") if "grip" in l else ""," open ",hs.is_open(way_)," most ",hs.leaves.all[way_][0].most if "leaves" in hs else 0)
			if a.size()>4 and i==int(env.call("SONRA","34")):
				var walk=(hs.to_world(Vector2(w.x,w.z-2.5))-g.walker.hero.p).normalized().rotated(g.walker.YAW)
				g.hud.stick=walk*.8
			g.pixel.material.set_shader_parameter("lines",300.*wide/11.6)
			await process_frame
			var c=hs.to_world(Vector2(w.x,w.z))
			g.camera.size=wide;g.aim=Vector3(c.x,s.y+1.,c.y);g.camera.position=g.aim+g.camera.basis.z*g.back;g.jump_camera();g.place_camera(1.)
			await RenderingServer.frame_post_draw
			print("KARE ",h," ",n)
			if i%int(env.call("HER","1"))==0:root.get_texture().get_image().save_jpg("%s/%d/%04d.jpg"%[out,h,n],.95)
			n+=1
		g.hud.stick=Vector2.ZERO
		h+=1
	print("OUT ok")
	quit()
