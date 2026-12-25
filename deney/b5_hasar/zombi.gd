extends SceneTree
# Five of the dead struck the same way, again and again. DIZIN: where the frames go.
const L=preload("res://world/land.gd")
const Husk=preload("res://life/husk.gd")
# seconds, where from (degrees round it, 0 from ahead, 180 from behind, 90 from its right), harm, with
const HITS=[
	[0.,.12,{"force":.7,"kind":"fist","side":0.}],[0.,.3,{"force":2.5,"kind":"wood","side":-1.}],[0.,.3,{"force":2.5,"kind":"wood","side":1.}],
	[0.,.45,{"force":2.2,"kind":"blade","side":0.,"over":true}],[0.,.2,{"force":3.1,"kind":"kick","side":0.}],[0.,.5,{"force":2.,"kind":"shot","side":0.}],
	[180.,.3,{"force":1.6,"kind":"wood","side":0.}],[180.,.6,{"force":3.,"kind":"shot","side":0.}],[80.,.4,{"force":2.,"kind":"arrow","side":0.}],[0.,.7,{"force":3.6,"kind":"iron","side":0.}]]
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
	g.walker.start(g,p);l.at=p;g.hud.hide()
	g.view_on_foot(0.,true);g.walker.hero.body.hide()
	for z in 6:await process_frame
	g.set_process(false)
	var u=l.undead
	u.show();u.list.clear();u.bodies.clear()
	u.dice.seed=5
	if "luck" in u:u.luck.seed=int(env.call("TOHUM","4"))
	var right=Vector2(g.camera.basis.x.x,g.camera.basis.x.z).normalized()
	var near=Vector2(g.camera.basis.z.x,g.camera.basis.z.z).normalized()
	var homes=[]
	var kinds=[0,0,0,1,2]
	for k in 5:
		var at=p+right*(k-2)*1.75
		var z=u.rise(at,kinds[k],40+k)
		z.look=[0,4,6,13,20][k]
		var a=deg_to_rad([62.,50.,66.,54.,60.][k])
		var d=right*cos(a)+near*sin(a)
		z.yaw=Vector2.UP.angle_to(d)
		homes.append([at,z.yaw])
	var wide=float(env.call("GENIS","4.6"))
	g.pixel.material.set_shader_parameter("lines",300.*wide/11.6);g.fit_resolution()
	for z in 6:await process_frame
	g.camera.size=wide;g.aim=L.xyz(p+near*.2,.85);g.camera.position=g.aim+g.camera.basis.z*g.back;g.jump_camera();g.place_camera(1.)
	g.set_process(false)
	var dt=1./60.
	var each=int(env.call("ADIM","100"))
	var hits=HITS
	if OS.has_environment("VURUS"):hits=Array(OS.get_environment("VURUS").split(",")).map(func(x):return HITS[int(x)])
	var n=0
	for h in hits:
		for k in 5:
			var z=u.list[k]
			z.p=homes[k][0];z.was=z.p;z.yaw=homes[k][1];z.mood="idle";z.clip="";u.play(z,"idle",.1);z.fade=1.;z.turned=0.
		for i in each:
			if i==14:
				for k in 5:
					var z=u.list[k]
					z.hp=5.
					var w=h[2].duplicate()
					var ahead=Vector2.UP.rotated(z.yaw)
					var way=(-ahead).rotated(deg_to_rad(h[0]))
					w.seen=way
					way=(way*maxf(.55,1.-absf(w.side)*.65)+Vector2(-way.y,way.x)*w.side*.6).normalized()
					u.wound(z,h[1],way,0.,w)
					z.gore=.1
			for z in u.list:
				if z.mood=="reel":
					u.go(z,dt,p)
					z.beat=u.beat_now();z.every=1
				else:
					u.play(z,"idle");z.t=fposmod(z.t+dt/5.,1.);z.fade=minf(1.,z.fade+dt*5.);z.was=z.p
				z.y=L.xyz(z.p).y
				z.was=z.p
			if l.wild.blood.size()>0:l.wild.blood.clear()
			if i%2==0:
				u.draw(dt*2.)
				await process_frame
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_jpg("%s/%04d.jpg"%[OS.get_environment("DIZIN"),n],.95)
				n+=1
	print("OUT ok ",n)
	quit()
