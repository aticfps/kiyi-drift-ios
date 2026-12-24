extends SceneTree
# One animal in motion with the camera beside it, through wild.draw as in the game. The same
# script runs on the old and on the new animals. KIM: kind[.male], PLAN: what@seconds,...
const L=preload("res://world/land.gd")
const Beasts=preload("res://life/beasts.gd")
func env(k,d):return OS.get_environment(k) if OS.has_environment(k) else d
func _init():go()
func go():
	var g=load("res://coast.tscn").instantiate();root.add_child(g)
	for k in 4:await process_frame
	g.opening.end()
	g.set_physics_process(false);g.life.file="";g.on_action("life_new")
	var l=g.life
	g.climate.jump(4.45);l.time=4.45
	var p=Vector2.ZERO
	var skip=int(env("YER","3"))
	for i in 9000:
		var q=Vector2(sin(i*1.3),cos(i*2.1))*(1500.+i*1.7)
		var v=L.sample(q)
		if v[1]>90. and v[3]<.15 and v[4]<.05 and absf(v[7])>90. and L.slope(q).length()<.05:
			skip-=1
			if skip<0:p=q;break
	g.scene.update(p,999.);g.scene.finish()
	g.walker.start(g,p);l.at=p;g.walker.hero.body.hide();g.hud.hide()
	g.view_on_foot(0.,true)
	var right=Vector2(g.camera.basis.x.x,g.camera.basis.x.z).normalized()
	var high=float(env("EN","2.6"))
	var herd=[]
	var near=Vector2(g.camera.basis.z.x,g.camera.basis.z.z).normalized()
	for w in env("KIM","0").split(","):
		var f=Array(w.split(":"))
		var km=f[0].split(".")
		var kind=int(km[0])
		var at=p+right*(float(f[1]) if f.size()>1 else 0.)+near*(float(f[2]) if f.size()>2 else 0.)
		var tone=.97
		var all=Beasts.COATS.get(kind)
		if all!=null:
			for i in 500:
				tone=.9+i*.0002
				if Beasts.tint(kind,tone)==all[int(env("POST","0"))%all.size()][1]:break
		herd.append({"p":at,"was":at,"y":L.y(at),"air":0.,"kind":kind,"male":km.size()>1 and km[1]=="1","yaw":Vector2.UP.angle_to(right)+(float(f[3]) if f.size()>3 else float(env("DON",".15"))),"size":1.,"tone":tone,"gore":0.,"phase":herd.size()*.37,"gait":0.,"neck":0.,"lie":0.,"spin":0.,"speed":0.,"hp":1.,"mood":"calm"})
	l.wild.herds={"g":{"list":herd}};l.wild.dead=[]
	l.wild.show()
	g.pixel.material.set_shader_parameter("lines",300.*high/11.6);g.fit_resolution()
	g.climate.jump(float(env("ISIK","4.45")))
	for z in 6:await process_frame
	g.set_process(false)
	if env("DENE","")=="ink":
		for m in l.wild.mats:if m!=null:m.next_pass=null
	if env("DENE","")=="hide":l.wild.hide()
	var plan=Array(env("PLAN","walk@2").split(",")).map(func(s):return [s.split("@")[0],float(s.split("@")[1])])
	var at_=0;var gone=0.;var dt=1./30.;var n=0
	var eye=p+(herd[0].p-p)
	l.wild.clock=50.
	while at_<plan.size():
		var what=plan[at_][0]
		l.wild.clock+=dt
		for a in herd:
			var m=Beasts.PACE[a.kind];var w=Beasts.WHAT[a.kind]
			var pace={"walk":w.walk,"trot":m.trot,"run":w.run*.9,"step":w.walk*.35,"fly":w.run*.45}.get(what,0.)
			a.speed=move_toward(a.speed,pace,dt*(m.push if pace>w.walk or a.speed>w.walk else 1.6))
			a.neck=move_toward(a.neck,{"graze":-1.,"step":-1.,"alert":1.}.get(what,0.),dt*1.6)
			a.lie=move_toward(a.lie,1. if what=="lie" else 0.,dt/1.)
			if what=="act":a.act=["act",clampf(gone/1.5,0.,1.),1.5,0.]
			else:a.erase("act")
			if Beasts.flies(a.kind):a.air=clampf(a.air+dt*(1.1 if what=="fly" else -1.4),0.,1.1)
			a.was=a.p
			if what!="fall":a.p+=Vector2.UP.rotated(a.yaw)*a.speed*dt
			a.was=a.p
			var long=Beasts.stride(a.kind,a.speed)
			if a.air>.05:
				a.phase=fposmod(a.phase+dt*(9. if a.kind==Beasts.DUCK else 12.),1.)
				a.gait=move_toward(a.gait,2.,dt*9.)
			else:
				a.phase=fposmod(a.phase+a.speed*dt/long,1.);a.gait=Beasts.gait(a.kind,a.speed)
			a.y=L.y(a.p)
			if what=="fall" and l.wild.dead.size()<herd.size():
				var c={"kind":a.kind,"male":a.male,"p":a.p,"yaw":a.yaw,"size":1.,"tone":a.tone,"y":a.y,"ran":a.gait>1.1}
				if "gones" in l.wild:
					c.how=l.wild.way_down(a.yaw,c.ran,near)
					c.p+=l.wild.gones[a.kind*2+(1 if a.male else 0)][c.how].rotated(a.yaw)
				l.wild.dead.append(c);l.wild.falling[c.p]=[l.wild.clock,Vector2.ZERO]
		if what=="fall":l.wild.herds={}
		eye=herd[0].p if env("SABIT","")=="" else p
		if what=="fall" and l.wild.dead[0].ran:eye=eye.lerp(l.wild.dead[0].p,smoothstep(0.,.6,gone))
		l.at=eye
		if n%8==0:g.scene.update(eye,999.);g.scene.finish()
		g.camera.size=high;g.aim=L.xyz(eye,high*.17+(herd[0].air*.8));g.camera.position=g.aim+g.camera.basis.z*g.back;g.jump_camera();g.place_camera(1.)
		l.wild.draw(dt)
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg("%s/%04d.jpg"%[OS.get_environment("DIZIN"),n],.95)
		n+=1;gone+=dt
		if gone>=plan[at_][1]:at_+=1;gone=0.
	print("OUT ok ",n)
	quit()
