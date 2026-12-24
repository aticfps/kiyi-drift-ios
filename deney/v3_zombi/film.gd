extends SceneTree
# Moving pictures of the dead. SAHNE: number of the scene; DIZIN: where the frames go.
const L=preload("res://world/land.gd")
const Husk=preload("res://life/husk.gd")
const HIZ:={"drag":.62,"limp":.5,"reach":1.28,"claw":.95,"run":3.2,"crawl":.34}
const SURE:={"idle":4.,"grab":1.1,"bang":.8,"feed":1.7,"reel":.55,"back":Husk.FALLS,"front":Husk.FALLS,"rise":2.5,"rise_back":2.5,"over":1.5}
# kind, look, who, x, near, angle (0 to the right, 90 to the viewer), [[clip, seconds]..]
var scenes=[
	[[0,1,40,-4.2,.1,12.,[["drag",9]]],[0,5,41,-1.9,-.5,18.,[["drag",9]]],[0,6,45,.6,.2,8.,[["drag",9]]],[1,4,43,2.6,-.4,14.,[["limp",9]]]],
	[[0,0,40,-5.,.1,6.,[["reach",9]]],[0,8,45,-3.2,-.5,10.,[["reach",9]]],[1,7,43,-1.6,.3,6.,[["claw",9]]],[1,14,41,.6,-.4,8.,[["claw",9]]]],
	[[2,0,40,-5.5,.1,4.,[["run",9]]],[2,4,45,-9.,-.5,6.,[["run",9]]],[2,15,42,-12.,.3,2.,[["run",9]]]],
	[[2,0,40,-2.7,.2,70.,[["idle",9]]],[2,4,41,-.6,-.5,40.,[["idle",1.6],["drag",9]]],[2,15,43,2.2,.3,160.,[["drag",3.2],["idle",.7],["run",9]]]],
	[[0,16,40,-3.4,.3,50.,[["grab",9]]],[2,4,41,-1.2,.2,30.,[["grab",9]]],[0,11,42,1.,.1,130.,[["bang",9]]],[1,2,46,3.2,.2,120.,[["feed",9]]]],
	[[0,3,40,-1.7,-.2,35.,[["reach",.6],["back",1.1],["back_",.5],["rise_back",2.5],["reach",9]]],[0,1,45,.1,.3,12.,[["reach",.9],["front",1.1],["front_",.6],["rise",2.5],["drag",9]]]],
	[[2,6,41,2.6,-.1,176.,[["run",.75],["front",1.1],["front_",.3],["rise",1.35],["run",9]]]],
	[[2,4,41,-3.2,.1,14.,[["run",9]]]]]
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
	var u=l.undead if "undead" in l else l.dead
	var right=Vector2(g.camera.basis.x.x,g.camera.basis.x.z).normalized()
	var near=Vector2(g.camera.basis.z.x,g.camera.basis.z.z).normalized()
	for z in 2:await process_frame
	u.show();u.list.clear();u.bodies.clear()
	var plan=scenes[int(env.call("SAHNE","0"))]
	for s in plan:
		var a=deg_to_rad(s[5])
		var d=right*cos(a)+near*sin(a)
		var z={"p":p+right*s[3]+near*s[4],"yaw":atan2(d.x,-d.y),"look":s[1],"who":s[2],"kind":s[0],"gore":0.,"clip":s[6][0][0],"t":fposmod(s[2]*.37,1.) if s[6][0][0] in HIZ else 0.,"size":1.,"y":0.,"floor":-1,"home":Vector2i.ZERO,"fade":1.,"climb":{},"row":0,"from":0.,"d":d,"plan":s[6],"at":0,"gone":0.,"x0":s[3]}
		u.list.append(z)
	var wide=float(env.call("GENIS","3.4"))
	g.pixel.material.set_shader_parameter("lines",300.*wide/11.6);g.fit_resolution()
	for z in 6:await process_frame
	g.camera.size=wide;g.aim=L.xyz(p+near*.3,.75);g.camera.position=g.aim+g.camera.basis.z*g.back;g.jump_camera();g.place_camera(1.)
	g.set_process(false)
	var dt=1./30.
	for n in int(env.call("KARE","165")):
		for z in u.list:
			var step=z.plan[z.at]
			z.gone+=dt
			if z.gone>step[1] and z.at<z.plan.size()-1:
				z.at+=1;z.gone=0.;step=z.plan[z.at]
				if not step[0].ends_with("_"):
					z.from=z.row;z.fade=0. if not step[0] in ["rise","rise_back"] else 1.
					z.clip=step[0]
					if not z.clip in HIZ:z.t=0.
			z.fade=minf(1.,z.fade+dt/.22)
			if step[0] in HIZ:
				var v=HIZ[step[0]]
				z.p+=z.d*v*dt
				z.t=fposmod(z.t+v*dt/Husk.STRIDE[z.clip],1.)
				if (z.p-p).dot(right)*signf(z.d.dot(right))>7.5:z.p-=z.d*15.
			elif not step[0].ends_with("_"):
				var way=Husk.way(z.who,z.kind==2)
				var was=Husk.drift(z.clip,z.t,way)
				z.t+=dt/(1.35 if z.kind==2 and z.clip.begins_with("rise") else SURE[z.clip])
				if Husk.CLIPS[z.clip][1]:z.t=fposmod(z.t,1.)
				else:
					z.t=minf(z.t,1.)
					z.p+=(Husk.drift(z.clip,z.t,way)-was).rotated(z.yaw)
			z.was=z.p;z.y=L.xyz(z.p).y
		u.draw(dt)
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg("%s/%04d.jpg"%[OS.get_environment("DIZIN"),n],.95)
	print("OUT ok")
	quit()
