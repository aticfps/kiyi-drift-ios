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
	var g=load("res://coast.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.set_process(false)
	await process_frame
	var h=g.hud
	touch(h,0,Vector2(133,610),true)
	drag(h,0,Vector2(214,615))
	g.controls()
	test(g.steer>.98 and g.gas==1. and not h.intro,"steering from touch")
	touch(h,1,Vector2(330,628),true)
	g.controls()
	test(g.braking,"two finger brake")
	touch(h,1,Vector2(330,628),false)
	drag(h,0,Vector2(133,725))
	g.controls()
	test(g.gas== -1. and not g.braking,"reverse")
	touch(h,0,Vector2(133,725),false)
	g.controls()
	test(g.gas==0. and g.steer==0.,"release")
	touch(h,2,h.pause_center(),true)
	test(g.paused,"pause")
	touch(h,3,h.menu_rect(1).get_center(),true)
	test(not g.paused and abs(L.dist(g.sim.p)-10.)<.1,"beach option")
	touch(h,4,h.pause_center(),true)
	touch(h,5,h.menu_rect(2).get_center(),true)
	test(not g.paused and g.sim.p==Vector2(-1,68),"restart option")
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
