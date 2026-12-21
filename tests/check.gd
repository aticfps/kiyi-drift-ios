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
	test(not g.paused and not g.racing,"free drive")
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
	g.on_action("race")
	g.clock=.001
	g._physics_process(dt)
	test(h.mode=="lost" and g.paused,"timeout")
	g.on_action("restart")
	g.sim.damage=1.
	g._physics_process(dt)
	test(h.mode=="wreck" and g.paused,"wreck ends run")
	g.on_action("restart")
	for i in 10800:
		if g.paused:break
		var v=g.route[g.stage]-g.sim.p
		var angle=Vector2.UP.rotated(g.sim.yaw).angle_to(v)
		var target_speed=9. if abs(angle)>.5 or v.length()<14 else 14.
		h.fingers={0:"gas" if g.sim.v.length()<target_speed else "",1:("right" if angle>0. else "left") if abs(angle-g.sim.turn*.15)>.1 else ""}
		h.read()
		g._physics_process(dt)
	print("Route ",g.stage," left ",g.clock," position ",g.sim.p)
	test(h.mode=="won" and g.record>2000,"complete rally with digital controls")
	g.on_action("free")
	g.preview=true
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
