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
	u.list.clear();u.bodies.clear();u.coming.clear()
	g.climate.jump(4.45);l.time=4.45
	var who=[]
	for q in [[0,-2.4,-.3],[2,2.6,-.6],[0,1.,-2.2]]:
		var z=u.rise(p+right*q[1]+near*q[2],q[0],40+who.size())
		z.yaw=Vector2.UP.angle_to(p-z.p);z.think=99.;who.append(z)
	for z in 10:await process_frame
	u.topple(who[0],-right);u.topple(who[1],-right);u.fell(who[2],-near);u.list.erase(who[2])
	for z in who:z.stay=1.2
	for n in 28:
		for k in 16:
			for z in u.list:u.go(z,1./120.,p+near*50.)
		u.draw(16./120.)
		await process_frame;await RenderingServer.frame_post_draw
		if n%2==0:root.get_texture().get_image().save_jpg("%s/%02d.jpg"%[OS.get_environment("DIZIN"),n/2],.95)
	print("OUT ",u.list.map(func(z):return [z.mood,z.clip]))
	quit()
