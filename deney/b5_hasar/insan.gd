extends SceneTree
# Five of the dead struck the same way, again and again. DIZIN: where the frames go.
const L=preload("res://world/land.gd")
const Husk=preload("res://life/husk.gd")
const Figure=preload("res://life/figure.gd")
const Person=preload("res://life/person.gd")
const Items=preload("res://life/items.gd")
const Motion=preload("res://life/motion.gd")
# seconds, where from (degrees round it, 0 from ahead, 180 from behind, 90 from its right), harm, with
# where from (degrees round him), hard, kind, where, half, speed he walks at
const HITS=[[0.,.32,"claw","arm",1.,0.],[15.,.85,"bite","arm",-1.,0.],[180.,.5,"claw","chest",0.,0.],[80.,.6,"wood","arm",-1.,0.],[0.,.7,"blade","chest",0.,0.],
	[0.,.45,"low","leg",1.,0.],[10.,.85,"ram","leg",-1.,0.],[-20.,1.,"paw","chest",0.,0.],[180.,.95,"wood","chest",0.,0.],[90.,.6,"claw","chest",0.,4.4]]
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
	var men=[]
	for k in 4:
		var w=l.folk.who("deneme1",k,"camp")
		var node=Node3D.new();g.add_child(node)
		var f=Figure.new();Person.colour(f,w.look);f.build(node,Items.outfit(l.folk.dressed(w)))
		var a=deg_to_rad([62.,50.,66.,54.][k])
		var d=right*cos(a)+near*sin(a)
		var m=Motion.new(f)
		if "luck" in m:m.luck.seed=int(env.call("TOHUM","4"))+k*7
		l.set_meta("m%d"%k,m);l.heaps[Vector2(-9999-k,0)]=node;node.set_meta("figure",f)
		men.append({"node":node,"f":f,"m":m,"at":p+right*(k-1.5)*2.1,"d":d})
	var wide=float(env.call("GENIS","4.2"))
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
		for q in men:
			q.p=q.at
			var d=q.d if h[5]==0. else right
			q.yaw=atan2(-d.x,-d.y)
			if h[5]>0.:q.p-=right*h[5]*.55
			q.m.speed=h[5];q.m.snap()
			q.node.rotation.y=q.yaw;q.node.position=L.xyz(q.p)
			for z in 30:
				if h[5]>0.:q.m.travel(h[5],dt)
				q.m.tick(dt)
			if "struck_by" in q.m:q.m.struck_by.clear();q.m.sore=0.
		for i in each:
			for q in men:
				var ahead=Vector2(-sin(q.yaw),-cos(q.yaw))
				if i==16 or OS.has_environment("SIK") and i>16 and (i-16)%30==0:
					var from=q.p+ahead.rotated(deg_to_rad(h[0]))
					if "blows" in q.m:q.m.struck(from,h[1],h[2],h[3],h[4])
					else:q.m.struck(from)
				if h[5]>0.:
					q.p+=ahead*h[5]*dt
					q.m.travel(h[5],dt)
				if q.m.has_method("carried"):q.p+=q.m.carried()*dt
				q.node.position=L.xyz(q.p)
				q.m.tick(dt)
			if i%2==0:
				await process_frame
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_jpg("%s/%04d.jpg"%[OS.get_environment("DIZIN"),n],.95)
				n+=1
	print("OUT ok ",n)
	quit()
