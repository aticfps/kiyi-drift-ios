extends SceneTree
# Headless: bodies hit at many speeds and places; how far, how high, how long, do they shake.
const L=preload("res://world/land.gd")
func _init():go()
func go():
	var g=load("res://coast.tscn").instantiate();root.add_child(g)
	for k in 4:await process_frame
	g.opening.end()
	g.set_physics_process(false);g.set_process(false);g.life.file="";g.on_action("life_new")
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
	var c=load("res://drive/mechanic.gd").blank(p+Vector2(3.,0.),0.)
	l.cars.list=[c];l.cars.fresh.clear()
	g.board_car(c)
	g.doorway.stop(g)
	var u=l.undead
	var ms=0.
	var steps=0
	for kind in ["coupe","pickup","van"]:
		g.sim.make(kind);g.car.become(kind)
		for v in [9.,12.,16.,24.]:
			for side in [-.8,0.,.75]:
				u.list.clear();u.bodies.clear();u.loose.clear();l.stains.clear();g.grime.clear()
				g.sim.reset(p,0.);g.sim.v=Vector2(0.,-v)
				var z=u.rise(p+Vector2(side,-7.),0,40+int(v))
				z.yaw=PI;z.aim=PI;z.clip="reach";z.hp=.9
				var high=0.;var way=[];var rest=-1.;var worst=0.;var low=9.
				var from=z.p
				var body=null
				for i in 900:
					g.sim.p+=g.sim.v/120.
					if i>200:g.sim.v=g.sim.v.move_toward(Vector2.ZERO,8./120.)
					u.run_over()
					if body==null and not u.loose.is_empty():body=u.loose[0].limp
					var t=Time.get_ticks_usec()
					u.fall_on(1./120.)
					ms+=Time.get_ticks_usec()-t;steps+=1
					if body!=null and not body.rest_:
						var h=body.hips().y-L.y(body.middle())
						high=maxf(high,h);
						for k in body.N:
							low=minf(low,body.base.y+body.p[k].y-L.y(body.middle()))
							worst=maxf(worst,body.p[k].distance_to(body.q[k])*60.)
						for s in body.STICKS.size():
							var a=body.STICKS[s];way.append(absf(body.p[a[0]].distance_to(body.p[a[1]])-body.long_[s]))
					elif body!=null:
						rest=body.age;break
				var o=u.bodies[0] if not u.bodies.is_empty() else z
				way.sort()
				print("SON %s v=%.0f yan=%.2f | %s hp %.2f yol %.1f yuk %.2f alt %.2f sure %.2f hizli %.1f kemik %.3f kan %d leke %d cam %.2f araba %.1f sirt %s"%[kind,v,side,"ayakta" if body==null else ("olu" if not u.bodies.is_empty() else "diri"),z.hp,o.p.distance_to(from),high,low,rest,worst,way[int(way.size()*.98)] if way.size()>0 else 0.,g.grime.blood.size(),l.stains.list.size(),g.grime.screen.z,g.sim.v.length(),o.clip])
	print("SON us/step ",ms/steps)
	quit()
