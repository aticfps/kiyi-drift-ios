extends SceneTree
# A town at night when the current comes. YER=k-th place, SAAT, WHY, BAS=first second, SON, KAC=every n frames,
# DIZIN, GIY=1 indoors, YUR=walk. Runs on the old tree too (nothing happens there).
const L=preload("res://world/land.gd")
func _init():go()
func go():
	var env=func(k,d):return OS.get_environment(k) if OS.has_environment(k) else d
	var g=load("res://coast.tscn").instantiate();root.add_child(g)
	for k in 4:await process_frame
	if "opening" in g:g.opening.end()
	g.set_physics_process(false);g.life.file="";g.on_action("life_new")
	g.life.saga.clear()
	var l=g.life
	l.lesson.at=-1
	l.deeds.feats=null
	l.events.share=0.
	var size=int(env.call("BOYUT","3"))
	var want=int(env.call("YER","0"))
	var town={}
	var seen=0
	for r in range(0,40):
		for x in range(-r,r+1):
			for y in range(-r,r+1):
				if maxi(absi(x),absi(y))!=r or not town.is_empty():continue
				var n=L.node(x,y)
				if n.is_empty() or n.size!=size:continue
				if seen==want:town=n
				seen+=1
	var p=town.p+Vector2(float(env.call("DX","0")),float(env.call("DY","0")))
	if not OS.has_environment("X"):
		g.aim=L.xyz(p);g.scene.update(p,999.);g.scene.finish()
	# Beside a street lamp.
	var lamps=g.scene.settlement.structures.filter(func(o):return o.kind=="pole" and not o.has("station")==false and o.get("health",1.)>0. and Vector2(o.base.x-p.x,o.base.z-p.y).length()<90. and not o.get("wires",[]).size()>0)
	print("OUT kasaba ",town.name," ",town.size," lamba ",lamps.size())
	if "surge" in l:
		var best=null;var most=-1
		for o in l.surge.poles(p):
			if env.call("ISIK","")=="1" and not o.has("heads"):continue
			var q=Vector2(o.base.x,o.base.z)
			var n=l.surge.poles(p).filter(func(k):return k.base.distance_to(o.base)<38.).size()
			if n>most:most=n;best=q
		if best!=null:
			print("OUT nokta %.1f,%.1f cevre %d"%[best.x,best.y,most])
			var homes=g.scene.settlement.structures.filter(func(o):return o.kind=="house" and o.build!=null)
			var good=[]
			for k in 200:
				var q=best+Vector2.from_angle(k*2.4)*(2.5+k*.05)
				if homes.any(func(o):return (q-o.build.p).rotated(o.build.yaw).abs().x<o.build.w*.5+2. and (q-o.build.p).rotated(o.build.yaw).abs().y<o.build.d*.5+2.) or homes.any(func(o):return (q-o.build.p).length()<minf(o.build.w,o.build.d)*.5+3.):continue
				good.append(q)
			p=good[0] if not good.is_empty() else best+Vector2(1.6,2.4)
			print("OUT yer ",p)
	if OS.has_environment("TV"):
		var Plans=load("res://world/plans.gd")
		var skip=int(env.call("TV","1"))
		for o in g.scene.settlement.structures.filter(func(o):return o.kind=="house" and o.build!=null and not o.build.get("sealed",false)):
			var b=o.build
			var pl=Plans.plan(b,0)
			for k in pl.things.size():
				var t_=pl.things[k]
				if t_.k!="tv" or l.surge.jump(k*5.+b.p.y,b.p.x)>.7:continue
				skip-=1
				if skip!=0:continue
				for r in pl.rooms:
					if r.r.grow(.2).has_point(t_.p):p=b.p+(t_.p+(r.r.get_center()-t_.p)*.8).rotated(b.yaw)
				print("OUT tv ",b.p," ",t_.p," durak ",p)
	if OS.has_environment("X"):p=Vector2(float(env.call("X","0")),float(env.call("Y","0")))
	g.scene.update(p,999.);g.scene.finish();g.walker.start(g,p);l.at=p;g.walker.hero.p=p
	g.aim=L.xyz(p)
	g.climate.jump(floorf(l.time)+float(env.call("SAAT","23"))/24.);l.time=g.climate.time
	g.climate.cloud=.2;g.weather.rain=0.;g.weather.snowfall=0.
	if env.call("SIS","1")=="0":pass
	g.set_physics_process(true)
	for k in 40:await process_frame
	seed(3)
	l.notes.clear()
	if "feats" in l and "queue" in l.feats:l.feats.queue.clear()
	if "surge" in l:
		l.surge.dice.seed=int(env.call("ZAR","4"))
		l.surge.begin({"key":"x"},env.call("NEDEN","grid"))
		print("OUT sure %.1f devreler %s benim %d"%[l.surge.now.long,l.surge.now.runs,l.surge.circuit(p)])
	if "surge" in l and OS.has_environment("ILERI"):
		l.surge.now.t=float(env.call("ILERI","0"))
		if OS.has_environment("HEPSI"):
			for c in 6:l.surge.now.runs[c]=[[0.,99.]]
			l.surge.now.long=99.
		l.surge.heat.fill(5.)
	if OS.has_environment("GENIS"):g.camera.size=float(env.call("GENIS","0"))
	for k in int(env.call("ZOMBI","0")):
		var q=p+Vector2.from_angle(k*2.4+.6)*(5.5+k*1.3)
		var z=l.undead.rise(q,0,31+k*7)
		z.heat=0.;z.sees=false;z.yaw=k*1.7
	print("OUT BASLA ",Engine.get_process_frames())
	var from=float(env.call("BAS","0"));var to=float(env.call("SON","20"));var n=int(env.call("KAC","1"))
	var i=0;var j=0
	if OS.has_environment("HUD"):g.hud.visible=env.call("HUD","1")=="1"
	while i/30.<to:
		if env.call("YUR","")!="":
			var a=float(env.call("YUR","0"))
			g.hud.stick=Vector2.from_angle(a)*.62 if "stick" in g.hud else Vector2.ZERO
		await RenderingServer.frame_post_draw
		if n>0 and i/30.>=from and i%maxi(n,1)==0:
			root.get_texture().get_image().save_png("%s/%04d.png"%[env.call("DIZIN","."),j]);j+=1
		if n>0 and i%30==0 and "surge" in l:print("KARE %.1f %s lamba %d isik %d"%[i/30.,l.surge.level,l.surge.lamps.size(),l.surge.halos.multimesh.visible_instance_count])
		i+=1
		await process_frame
	if "surge" in l and OS.has_environment("TV"):
		print("OUT ekran ",l.surge.screen.visible," ",l.surge.screen.global_transform," guc ",l.surge.screen.material_override.get_shader_parameter("power")," ben ",l.here()," ",L.y(l.here()))
		if l.house.storeys.has(l.house.floor_):print("OUT esya ",l.house.storeys[l.house.floor_].plan.things.filter(func(t):return t.k=="tv"))
	print("OUT kare ",j)
	quit()
