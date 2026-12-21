extends SceneTree
const Handling=preload("res://drive/handling.gd")
const L=preload("res://world/land.gd")
var faults:=0
func test(ok:bool,label:String):
	print("PASS " if ok else "FAIL ",label)
	if not ok:faults+=1

func touch(h,id:int,p:Vector2,pressed:bool):
	var e=InputEventScreenTouch.new()
	e.index=id
	e.position=p
	e.pressed=pressed
	h._input(e)

func drag(h,id:int,p:Vector2):
	var e=InputEventScreenDrag.new()
	e.index=id
	e.position=p
	h._input(e)

func _initialize():
	run.call_deferred()

func run():
	var sim=Handling.new()
	var dt=1./120.
	sim.reset(Vector2(0,70),.1)
	for i in 340:sim.step(dt,1.,0.,false)
	test(sim.v.length()>15.,"acceleration")
	for i in 90:sim.step(dt,1.,1.,false)
	test(sim.slip>.65 and abs(sim.v.dot(Vector2.RIGHT.rotated(sim.yaw)))>3.,"lateral slide")
	var before=sim.v.length()
	for i in 60:sim.step(dt,0.,.75,true)
	test(sim.v.length()<before-2.5,"handbrake")
	sim.reset(Vector2(0,5),0.)
	var low=5.
	var recovery=false
	for i in 720:
		sim.step(dt,1.,0.,false)
		low=minf(low,L.dist(sim.p))
		if low< -1. and L.dist(sim.p)>1.:recovery=true
	test(low>=-2.46 and recovery,"water edge recovery")
	sim.reset(Vector2(0,70),0.)
	sim.surfaces=[Vector3(0,63.,1.)]
	var impact=0.
	for i in 160:
		sim.step(dt,1.,0.,false)
		impact=maxf(impact,sim.hit)
	test(sim.p.y>66. and impact>5.,"obstacle collision")
	root.size=Vector2i(896,414)
	var g=load("res://coast.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.set_process(false)
	await process_frame
	var h=g.hud
	print("Menu ",h.mode," ",h.size," ",g.paused)
	test(h.mode=="home" and g.paused and h.size.x>h.size.y,"landscape menu")
	touch(h,9,h.menu_rect(1).get_center(),true)
	test(not g.paused and not g.story,"free drive")
	touch(h,0,h.positions().gas,true)
	touch(h,1,h.positions().right,true)
	g.controls()
	test(g.steer==1. and g.gas==1.,"steering with throttle")
	touch(h,2,h.positions().brake,true)
	g.controls()
	test(g.braking,"three finger handbrake")
	touch(h,2,Vector2.ZERO,false)
	drag(h,0,h.positions().reverse)
	g.controls()
	test(g.gas== -1. and not g.braking,"reverse")
	touch(h,0,Vector2.ZERO,false)
	touch(h,1,Vector2.ZERO,false)
	g.controls()
	test(g.gas==0. and g.steer==0.,"release")
	touch(h,2,Vector2(83,43),true)
	test(g.paused and g.camera.size<10.,"inspection")
	touch(h,3,h.menu_rect(0).get_center(),true)
	test(not g.paused and g.camera.size>=22.,"resume")
	g.sim.reset(Vector2(0,49),0.)
	g.sim.v=Vector2(0,-18.)
	for i in 12:g._physics_process(dt)
	test(g.sim.damage>.3 and g.sim.engine>.6 and g.car.panels.skin.mesh!=g.car.panels.original,"impact deforms nose and harms engine")
	test(g.car.panels.dents.size()==1,"no repeated damage at rest")
	g.on_action("restart")
	test(g.sim.damage==0 and g.car.panels.skin.mesh==g.car.panels.original,"repair")
	var settlement=g.scene.settlement
	var pole=settlement.entries[Vector3(0,46,.18)]
	g.sim.reset(Vector2(0,50),0.)
	g.sim.v=Vector2(0,-19.)
	for i in 240:g._physics_process(dt)
	test(pole.angle>1. and not g.sim.surfaces.has(pole.solid) and not pole.wires[0].visible,"pole breaks and disconnects")
	g.on_action("restart")
	test(pole.angle==0. and g.sim.surfaces.has(pole.solid) and pole.wires[0].visible,"line restored")
	g.sim.reset(Vector2(-5,64),-PI*.5)
	g.sim.v=Vector2(-19,0)
	for i in 98:g._physics_process(dt)
	var house=settlement.structures[0]
	test(house.node.mesh!=house.mesh and house.marks.size()>0,"impact changes wall mesh")
	g.on_action("restart")
	test(house.node.mesh==house.mesh and house.marks.is_empty(),"repair restores house")
	g.cycle=.999
	g.season=1
	g.sky(1.)
	test(g.season==2 and g.sim.winter==1. and L.snow(Vector2(0,220),g.sim.winter)>.9,"winter advances down valley")
	g.cycle=.74
	g.sky(0.)
	test(g.scene.coast.get_shader_parameter("daylight").x<.4,"night")
	g.cycle=.24
	g.season=0
	g.chapter=0
	g.on_action("story")
	test(h.mode=="note" and g.paused and g.stage==0,"opening story")
	g.on_action("play")
	for i in 11400:g._physics_process(dt)
	test(g.stage==0 and not g.paused,"no timeout after 95 seconds")
	for i in 12000:
		if g.paused:
			print("Chapter ",g.stage," ",g.sim.p)
			if g.stage==4:break
			g.on_action("play")
		var z=g.sim.p.y+9.
		var v=Vector2(L.road(z),z)-g.sim.p
		var angle=Vector2.UP.rotated(g.sim.yaw).angle_to(v)
		h.fingers={0:"gas" if g.sim.v.length()<13. else "",1:("right" if angle>0. else "left") if abs(angle-g.sim.turn*.15)>.09 else ""}
		h.read()
		g._physics_process(dt)
	test(g.stage==4 and g.chapter==4 and h.mode=="note","continuous story drive across all regions")
	g.on_action("play")
	test(not g.paused and g.sim.p.y>415.,"free exploration after story")
	g.chapter=2
	g.on_action("story")
	test(g.stage==2 and g.sim.p==g.route[1],"resume chapter")
	test(g.sea.stream.loop and g.gull.stream.get_length()>10. and g.distant.stream.get_length()>10.,"recorded coastal ambience")
	test(ProjectSettings.get_setting("display/window/handheld/orientation")==2,"opposite landscape")
	g.on_action("free")
	g.preview=true
	g.restart()
	for i in 1680:
		g._physics_process(dt)
		if i%4==0:g.dust.draw_puffs()
	test(g.dust.made>400 and g.dust.mark_count>380,"tyre and dust emission")
	test(g.dust.clouds.size()<=496 and g.dust.retired.size()<=54,"bounded particle and trail counts")
	test(g.distance>167 and g.best>5.,"drift and distance tracking")
	g.restart()
	test(g.dust.retired.is_empty() and g.dust.clouds.is_empty() and g.distance==0,"clean reset")
	g.hud=null
	g.queue_free()
	await process_frame
	print("FAILURES=",faults)
	quit(1 if faults>0 else 0)
