extends SceneTree
# Close pictures of the noose on what it holds. DIZIN
const L=preload("res://world/land.gd")
const Items=preload("res://life/items.gd")
const Beasts=preload("res://life/beasts.gd")
func _init():go()
func go():
	var g=load("res://coast.tscn").instantiate();root.add_child(g)
	for k in 4:await process_frame
	g.opening.end();g.set_physics_process(false);g.life.file="";g.on_action("life_new");g.life.saga.clear()
	var l=g.life
	l.lesson.at=-1;l.deeds.feats=null;l.events.share=0.
	var p=Vector2(1169.8,-613.6)
	g.scene.update(p,999.);g.scene.finish();g.walker.start(g,p);l.at=p;g.walker.hero.p=p;g.aim=L.xyz(p)
	g.climate.jump(floorf(l.time)+15./24.);l.time=g.climate.time
	g.climate.cloud=.2;g.weather.rain=0.;g.weather.snowfall=0.
	l.undead.clear();l.wild.clear();l.undead.share=0.;l.wild.show();l.undead.show()
	l.bag=[Items.make("lasso")];l.hunt.arm="lasso"
	g.set_physics_process(true)
	for k in 30:await process_frame
	var r=l.lasso
	p=l.here()
	var d=OS.get_environment("DIZIN")
	var only=OS.get_environment("NE").split(",")
	g.hud.hide()
	for what in only:
		var zw=null
		l.wild.clear();l.undead.clear();l.wild.show();l.undead.show()
		var bits=what.split("-")
		var kind=int(bits[0]);var pose=bits[1];var side=float(bits[2])
		var at=p+Vector2(.4,-3.)
		var a=null
		if kind<90:
			var plan_={"kind":kind,"n":1,"points":[at,at,at,at,at,at],"seed":5}
			l.wild.plans[Vector2i(7000,kind)]=plan_
			var h=l.wild.raise(Vector2i(7000,kind),plan_,1,at)
			a=h.list[0]
			if pose=="dead":
				a.yaw=side;h.list.erase(a)
				var c=l.wild.lay(kind,a.male,at,side,1.);r.got={"what":"thing","it":c,"kg":80.}
			else:r.got={"what":"beast","it":a,"herd":h,"left":1.}
		else:
			var z=l.undead.rise(at,0,31);z.heat=0.;z.yaw=side
			r.got={"what":"dead","it":z,"leg":1}
			if pose=="dead":
				l.undead.fell(z,Vector2(0,-1)) if l.undead.has_method("fell") else null
				print("OUT govde ",l.undead.bodies.size())
				for w_ in 60:await process_frame
				if not l.undead.bodies.is_empty():r.got={"what":"thing","body":true,"it":l.undead.bodies[-1],"kg":72.,"leg":1}
			if pose=="walk":zw=z
		r.state="held";r.age=1.;r.item=null;r.long=4.
		g.camera.size=5.
		for i in 40:
			l.wild.look=99.;r.age=1.
			if a!=null and pose!="dead":
				a.yaw=side;a.aim=side;a.p=at;a.goal=at;a.fear=-9.;a.size=1.
				if pose=="run":a.mood="flee";a.gait=2.;a.speed=6.;a.phase=fposmod(i*.05,1.);a.neck=.3
				else:a.mood="calm";a.gait=0.;a.speed=0.;a.neck=-1. if pose=="eat" else .1
			if i==2:r.lay_out(r.hand(),r.holds(r.got))
			g.camera.size=5.
			if zw!=null:zw.p=at;zw.yaw=side;l.undead.play(zw,"drag",i*.02)
			await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(d+"/"+what+".png")
		print("OUT ",what," ",r.state)
	print("BITTI");quit()
