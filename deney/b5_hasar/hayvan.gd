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
	var dt=1./60.;var n=0
	l.wild.clock=50.
	var each=int(env("ADIM","84"))
	l.wild.dice.seed=3
	if "luck" in l.wild:l.wild.luck.seed=int(env("TOHUM","2"))
	var homes=herd.map(func(a):return [a.p,a.yaw])
	# where from (degrees round it), how hard, running
	for h in Array(env("VURUS","0:.3:0,90:.5:0,180:.4:0,0:.9:0,-90:.9:0,180:.6:1,90:.6:1").split(",")).map(func(s):return Array(s.split(":")).map(func(x):return float(x))):
		for i in herd.size():
			var a=herd[i]
			a.p=homes[i][0];a.yaw=homes[i][1];a.speed=0.;a.gait=0.;a.neck=.6;a.gore=0.;a.erase("act");a.phase=i*.37
			if h[2]>0.:
				a.yaw=Vector2.UP.angle_to(right);a.speed=Beasts.WHAT[a.kind].run*.8
				a.p-=right*a.speed*.5
		for i in each:
			l.wild.clock+=dt
			for a in herd:
				if i==14:
					var ahead=Vector2.UP.rotated(a.yaw)
					a.gore=.35
					if l.wild.has_method("flinch"):l.wild.flinch(a,h[1],-ahead.rotated(deg_to_rad(h[0])))
				if a.has("act"):
					a.act[1]+=dt/a.act[2]
					if a.act[1]>=1.:a.erase("act")
				var pace=Beasts.WHAT[a.kind].run*.8 if h[2]>0. or i>58 else 0.
				a.speed=move_toward(a.speed,pace,dt*Beasts.PACE[a.kind].push)
				if i>58 and h[2]==0.:a.neck=.2
				a.was=a.p
				a.p+=Vector2.UP.rotated(a.yaw)*a.speed*dt
				a.was=a.p
				a.phase=fposmod(a.phase+a.speed*dt/Beasts.stride(a.kind,a.speed),1.);a.gait=Beasts.gait(a.kind,a.speed)
				a.y=L.y(a.p)
			if i%2==0:
				g.camera.size=high;g.aim=L.xyz(p,.5);g.camera.position=g.aim+g.camera.basis.z*g.back;g.jump_camera();g.place_camera(1.)
				l.wild.draw(dt*2.)
				await process_frame
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_jpg("%s/%04d.jpg"%[OS.get_environment("DIZIN"),n],.95)
				n+=1
	print("OUT ok ",n)
	quit()
