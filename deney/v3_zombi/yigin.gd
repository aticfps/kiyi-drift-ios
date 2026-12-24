extends SceneTree
# Runner eyes in the game as it is played: SAAT, FENER=1 torch, DUVAR=1 trees and a wall between.
const L=preload("res://world/land.gd")
const Husk=preload("res://life/husk.gd")
func _init():go()
func go():
	var env=func(k,d):return OS.get_environment(k) if OS.has_environment(k) else d
	var g=load("res://coast.tscn").instantiate();root.add_child(g)
	for k in 4:await process_frame
	g.opening.end()
	g.set_physics_process(false);g.life.file="";g.on_action("life_new")
	var l=g.life
	var hour=float(env.call("SAAT","4.99"))
	g.climate.jump(hour);l.time=hour
	var p=Vector2.ZERO
	for i in 9000:
		var q=Vector2(sin(i*1.3),cos(i*2.1))*(1500.+i*1.7)
		var v=L.sample(q)
		if v[1]>90. and v[3]<.15 and v[4]<.05 and absf(v[7])>90. and L.slope(q).length()<.04:
			p=q;break
	g.scene.update(p,999.);g.scene.finish()
	g.walker.start(g,p);l.at=p;g.hud.hide()
	g.view_on_foot(0.,true)
	var u=l.undead if "undead" in l else l.dead
	var right=Vector2(g.camera.basis.x.x,g.camera.basis.x.z).normalized()
	var near=Vector2(g.camera.basis.z.x,g.camera.basis.z.z).normalized()
	u.show();u.list.clear();u.bodies.clear()
	var spots=[]
	for i in 50:spots.append([[0,0,1,2][i%4],-5.4+(i%10)*1.2,-3.6+(i/10)*1.5,["reach","drag","limp","run"][i%4]])
	for i in spots.size():
		var s=spots[i]
		var z={"p":p+right*s[1]+near*s[2],"yaw":0.,"look":i%19,"who":41+i*7,"kind":s[0],"gore":0.,"clip":s[3],"t":fposmod(.12+i*.27,1.),"size":1.,"y":0.,"floor":-1,"home":Vector2i.ZERO,"fade":1.,"climb":{},"row":0,"from":0.}
		z.was=z.p;z.y=L.xyz(z.p).y
		var d=p-z.p
		z.yaw=atan2(d.x,-d.y)
		u.list.append(z)
	for z in 12:await process_frame
	g.set_process(false)
	for dark in [4.45]:
		l.time=dark;g.climate.jump(dark)
		for k in 2:
			var all=u.list.duplicate()
			if k==0:u.list.clear()
			for z in 20:
				u.draw(1./60.);await process_frame
			var t=[]
			for n in 60:
				u.draw(1./60.)
				var a=Time.get_ticks_usec()
				await RenderingServer.frame_post_draw
				t.append(Time.get_ticks_usec()-a)
				await process_frame
			t.sort()
			print("OUT saat %.2f zombi %d kare ms %.1f cizim %d ucgen %d"%[dark,u.list.size(),t[30]/1000.,Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])
			u.list=all
	quit()
