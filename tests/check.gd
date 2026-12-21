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
	sim.reset(Vector2(0,70),0.)
	sim.surfaces=[Vector3(1.05,60.,.25)]
	sim.indexed=-1
	var corner=Vector2.ZERO
	impact=0.
	for i in 240:
		sim.step(dt,.6,0.,false)
		if sim.hit>impact:
			impact=sim.hit
			corner=sim.point
	test(impact>3. and corner.y< -2. and corner.x>.6 and sim.yaw<0.,"front corner clips a post and turns the car")
	test(sim.corners[1]>0. and sim.corners[0]==0. and sim.corners[2]==0. and sim.corners[3]==0.,"corner hit bends that corner only")
	var tops=[]
	var stumbles=0
	for hurt in [0.,.8]:
		sim.reset(Vector2(-150,L.shore(-150)+6.),PI/2)
		sim.surfaces=[]
		sim.indexed=-1
		sim.engine=hurt
		for i in 960:
			var ahead=sim.p.x+12.
			sim.step(dt,1.,clampf(Vector2.UP.rotated(sim.yaw).angle_to(Vector2(ahead,L.shore(ahead)+6.)-sim.p)*1.6,-1,1),false)
			stumbles+=int(sim.misfire)
		tops.append(sim.v.length())
	test(tops[1]<tops[0]*.86 and stumbles>20,"engine damage caps speed and stutters")
	var tails=[]
	for bent in [0.,1.]:
		sim.reset(Vector2(20,40),0.)
		sim.v=Vector2(0,-14.)
		sim.corners=[0.,0.,bent,bent]
		var peak=0.
		for i in 90:
			sim.step(dt,1.,1.,false)
			peak=maxf(peak,absf(sim.v.dot(Vector2.RIGHT.rotated(sim.yaw))))
		tails.append(peak)
	test(tails[1]>tails[0]*1.08,"bent rear corners loosen the tail")
	sim.reset(Vector2(20,40),0.)
	sim.height=sim.base+.6
	sim.air=.6
	sim.flying=true
	sim.climb=-12.
	for i in 30:sim.step(dt,0.,0.,false)
	test(sim.damage>0. and sim.corners[0]>0. and sim.corners[3]>0.,"hard landing bends the suspension")
	sim.reset(Vector2(20,40),0.)
	test(sim.corners==[0.,0.,0.,0.] and not sim.misfire,"reset straightens the car")
	sim.reset(Vector2(0,70),.1)
	sim.surfaces=[]
	var ups=0
	var peak=0.
	for i in 480:
		sim.step(dt,1.,0.,false)
		ups+=int(sim.shifted>0)
		peak=maxf(peak,sim.rpm)
	test(sim.gear>=3 and ups==sim.gear and peak<=sim.REDLINE and sim.v.length()>18.,"automatic gearbox climbs through the gears")
	sim.reset(Vector2(20,40),0.)
	sim.v=Vector2(0,-14.)
	var start_gear=-1
	for i in 90:
		sim.step(dt,1.,1.,false)
		if i==0:start_gear=sim.gear
	test(sim.gear==start_gear,"gear held through a drift")
	var flights=[]
	for offset in [6.,24.]:
		sim.reset(Vector2(-150,L.shore(-150)+offset),PI/2)
		var hops=0
		var longest=0.
		var touchdown=0.
		var was=false
		for i in 2160:
			var ahead=sim.p.x+12.
			var aim=Vector2(ahead,L.shore(ahead)+offset)-sim.p
			sim.step(dt,1.,clampf(Vector2.UP.rotated(sim.yaw).angle_to(aim)*1.6,-1,1),false)
			if sim.flying and not was:hops+=1
			was=sim.flying
			longest=maxf(longest,sim.airtime)
			touchdown=maxf(touchdown,sim.landed)
		flights.append([hops,longest,touchdown])
	test(flights[0][0]==0,"beach line stays planted")
	var audio=preload("res://drive/engine_audio.gd").new()
	root.add_child(audio)
	var probe=Handling.new()
	probe.reset(Vector2(0,70),0.)
	probe.rpm=800.
	audio.tick(dt,probe,0.,0.,false)
	var idling=audio.level[audio.loops["idle"]]>audio.level[audio.loops["drive"]]
	probe.rpm=3000.
	for i in 60:audio.tick(dt,probe,1.,0.,false)
	var pulling=[audio.level[audio.loops["drive"]],audio.filter.cutoff_hz,audio.loops["drive"].pitch_scale]
	for i in 60:audio.tick(dt,probe,0.,0.,false)
	probe.rpm=4500.
	audio.tick(dt,probe,0.,0.,false)
	var follows=idling and pulling[0]>audio.level[audio.loops["drive"]] and pulling[1]>audio.filter.cutoff_hz+800. and audio.loops["drive"].pitch_scale>pulling[2] and audio.loops["drive"].pitch_scale<1.7
	test(follows and pulling[0]<.4,"engine idles, opens up on throttle and follows rpm gently")
	probe.v=Vector2(0,-12.)
	probe.slip=.7
	probe.ground_kind=3
	for i in 120:audio.tick(dt,probe,1.,0.,false)
	var squealing=audio.level[audio.squeal]
	probe.ground_kind=0
	for i in 120:audio.tick(dt,probe,1.,0.,false)
	test(squealing>.2 and audio.level[audio.squeal]<.02 and audio.level[audio.roll]>.1,"tyres squeal on paving and scrub on sand")
	probe.air=.5
	probe.contact=0.
	audio.tick(dt,probe,1.,1.,false)
	test(audio.level[audio.roll]<.001 and audio.level[audio.crickets]>.3,"airborne wheels fall silent, crickets at night")
	audio.queue_free()
	test(flights[1][0]>=1 and flights[1][1]<1. and flights[1][2]>0.,"dune crests throw the car briefly")
	var paved=Vector2(L.road(150.),150.)
	var verge=Vector2(L.road(235.)+14.,235.)
	test(L.ground_kind(Vector2(20,40))==0 and L.ground_kind(Vector2(0,70))==1 and L.ground_kind(Vector2(L.road(235.),235.))==2 and L.ground_kind(paved)==3 and L.ground_kind(verge)==4,"ground types follow painted surfaces")
	test(pinned_slide(paved)<pinned_slide(verge)-1.5 and pinned_speed(paved)>pinned_speed(verge)+3.,"paving grips and grass drags")
	root.size=Vector2i(896,414)
	forest_region()
	var g=load("res://coast.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.set_process(false)
	await process_frame
	var h=g.hud
	print("Menu ",h.mode," ",h.size," ",g.paused)
	impact_tests(g)
	tyre_tests(g,dt)
	test(h.mode=="home" and g.paused and h.size.x>h.size.y,"landscape menu")
	test(h.options().size()==2 and h.options()[0][0]=="free","story hidden from sandbox menu")
	touch(h,9,h.menu_rect(0).get_center(),true)
	test(not g.paused and not g.story,"free drive")
	sandbox_walk(g,h,dt)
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
	test(g.sim.damage>.3 and g.sim.engine>.6 and g.car.panels.deformed() and g.car.panels.material.get_shader_parameter("dents")>0,"impact deforms nose and harms engine")
	test(g.car.panels.dents.size()==1,"no repeated damage at rest")
	g.on_action("restart")
	test(g.sim.damage==0 and not g.car.panels.deformed() and g.car.panels.material.get_shader_parameter("dents")==0,"repair")
	var settlement=g.scene.settlement
	var pole=settlement.entries[Vector3(0,46,.18)]
	g.sim.reset(Vector2(0,50),0.)
	g.sim.v=Vector2(0,-19.)
	for i in 240:g._physics_process(dt)
	test(pole.angle>1. and not g.sim.surfaces.has(pole.solid) and not pole.wires[0].visible,"pole breaks and disconnects")
	g.on_action("restart")
	test(pole.angle==0. and g.sim.surfaces.has(pole.solid) and pole.wires[0].visible,"line restored")
	forest_objects(g,dt)
	g.sim.reset(Vector2(-5,64),-PI*.5)
	g.sim.v=Vector2(-19,0)
	for i in 98:g._physics_process(dt)
	var house=settlement.structures[0]
	test(house.node.material_override==house.paint and house.paint.get_shader_parameter("marks")>0 and house.marks.size()>0,"impact changes wall mesh")
	g.on_action("restart")
	test(house.node.material_override==settlement.intact and settlement.damaged.is_empty() and house.marks.is_empty(),"repair restores house")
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
			if g.stage==1:
				complete_encounter(g,h,dt)
				if faults>0:break
		var z=g.sim.p.y+9.
		var v=Vector2(L.road(z),z)-g.sim.p
		var angle=Vector2.UP.rotated(g.sim.yaw).angle_to(v)
		h.fingers={0:"gas" if g.sim.v.length()<13. else "",1:("right" if angle>0. else "left") if abs(angle-g.sim.turn*.15)>.09 else ""}
		h.read()
		g._physics_process(dt)
	test(g.stage==4 and g.chapter==4 and h.mode=="note","continuous story drive across all regions")
	g.on_action("play")
	test(not g.paused and g.sim.p.y>415.,"free exploration after story")
	g.chapter=1
	g.on_action("story")
	g.on_action("play")
	test(not g.ambush.active and not g.paused and g.secured,"recovered radio persists on story resume")
	g.secured=false
	g.on_action("story")
	touch(h,10,h.menu_rect(0).get_center(),true)
	g.on_action("board")
	test(g.ambush.active and h.mode=="foot" and not g.secured,"no early departure")
	for i in 2400:
		g._physics_process(dt)
		if g.paused:break
	test(h.mode=="down" and g.paused,"enemy fire can stop player")
	touch(h,10,h.menu_rect(0).get_center(),true)
	test(h.mode=="foot" and g.ambush.hero.hp==6 and g.ambush.remaining()==2,"retry resets encounter")
	g.on_action("pause")
	g.pixel_style=true
	touch(h,11,Vector2(h.size.x-230,42),true)
	test(not g.pixel.visible and g.paused,"disable pixel style")
	touch(h,11,Vector2(h.size.x-230,42),true)
	test(g.pixel.visible,"restore pixel style")
	var shown=g.pixel.visible
	g.pixel.visible=false
	var base=g.camera.position
	g.jump_camera()
	# One slow frame runs three physics steps; the view must sit between the last two.
	for k in range(1,4):
		g.camera.position=base+Vector3(k,0,0)
		g.record_eye()
	g.place_camera(.5)
	var blended=g.camera.position.x-base.x
	g.camera.position=base+Vector3(4,0,0)
	g.record_eye()
	g.place_camera(.25)
	test(is_equal_approx(blended,2.5) and is_equal_approx(g.camera.position.x-base.x,3.25),"camera blends the last two physics steps after a slow frame")
	g.camera.position=base
	g.jump_camera()
	g.pixel.visible=shown
	root.size=Vector2i(2688,1242)
	g.fit_resolution()
	var grid=g.pixel.material.get_shader_parameter("grid")
	var scaled=absf(root.scaling_3d_scale-234./1242.)<.01 and grid.y==234. and root.msaa_3d==Viewport.MSAA_DISABLED
	g.on_action("pixel")
	test(scaled and root.scaling_3d_scale==1. and root.msaa_3d==Viewport.MSAA_2X,"pixel view renders 3D at filter resolution")
	root.size=Vector2i(896,414)
	g.on_action("pixel")
	g.on_action("home")
	test(not g.ambush.active and not g.ambush.visible and not g.pixel.visible,"clean return from ambush")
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
	test(g.dust.clouds.size()<=g.dust.MAX_PUFF and g.dust.retired.size()<=54,"bounded particle and trail counts")
	test(not g.dust.retired.is_empty() and g.dust.retired.all(func(m):return m.mesh.get_surface_count()==1),"one draw call per trail stretch")
	test(g.distance>167 and g.best>5.,"drift and distance tracking")
	g.restart()
	test(g.dust.retired.is_empty() and g.dust.clouds.is_empty() and g.distance==0,"clean reset")
	g.hud=null
	g.queue_free()
	await process_frame
	print("FAILURES=",faults)
	quit(1 if faults>0 else 0)

# Hold the car on one spot so only the ground under it changes the result.
func pinned_slide(pos:Vector2)->float:
	var s=Handling.new()
	s.reset(pos,PI)
	s.v=Vector2(0,14)
	for i in 60:
		s.step(1./120.,1.,1.,false)
		s.p=pos
	return rad_to_deg(absf(Vector2.UP.rotated(s.yaw).angle_to(s.v)))

func pinned_speed(pos:Vector2)->float:
	var s=Handling.new()
	s.reset(pos,PI)
	for i in 480:
		s.step(1./120.,1.,0.,false)
		s.p=pos
	return s.v.length()

func stop_distance(pos:Vector2)->float:
	var car=Handling.new()
	car.reset(pos,0.)
	car.v=Vector2(0,-14.)
	for i in 360:
		car.step(1./120.,-1.,0.,false)
		if car.forward_speed<=0.:return car.p.distance_to(pos)
	return INF

func hit_from(g,dt:float,center:Vector2,target:Vector2,frames:=90):
	var dir=(target-center).normalized()
	g.sim.reset(target-dir*5.,Vector2.UP.angle_to(dir))
	g.sim.v=dir*19.
	for i in frames:g._physics_process(dt)

func forest_objects(g,dt:float):
	var settlement=g.scene.settlement
	var sapling=null
	var pile=null
	var tower=null
	for obj in settlement.structures:
		if obj.kind=="pile" and pile==null:pile=obj
		if obj.kind=="pole" and obj.strength>2.:tower=obj
		if obj.kind=="pole" and is_equal_approx(obj.strength,.55) and sapling==null:sapling=obj
	test(sapling!=null and pile!=null and tower!=null,"forest breakables placed")
	var s2=Vector2(sapling.base.x,sapling.base.z)
	hit_from(g,dt,Vector2(s2.x,L.trail(s2.x)),s2)
	test(sapling.angle>1. and not g.sim.surfaces.has(sapling.solid),"sapling topples")
	var p2=Vector2(pile.base.x,pile.base.z)
	g.on_action("restart")
	hit_from(g,dt,Vector2(p2.x,L.trail(p2.x)) if absf(L.trail_offset(p2))<12. else L.camp(),p2)
	test(pile.health<=0. and pile.broken.visible and not pile.node.visible and not g.sim.surfaces.has(pile.solids[0]),"log pile collapses")
	var t2=Vector2(tower.base.x,tower.base.z)
	g.on_action("restart")
	test(pile.node.visible and not pile.broken.visible and g.sim.surfaces.has(pile.solids[0]) and sapling.angle==0.,"forest restored")
	hit_from(g,dt,Vector2(t2.x,L.trail(t2.x)),t2,30)
	test(tower.health>0. and tower.health<tower.strength and g.sim.surfaces.has(tower.solid),"fire tower takes more than one hit")
	g.on_action("restart")
	test(tower.health==tower.strength and tower.angle==0.,"fire tower restored")

func forest_region():
	var steep=0.
	var dirt=true
	var x=-14.
	while x>-366.:
		var a=Vector2(x,L.trail(x))
		var b=Vector2(x-6.,L.trail(x-6.))
		steep=maxf(steep,absf(L.y(b)-L.y(a))/a.distance_to(b))
		dirt=dirt and L.ground_kind(a)==1
		x-=6.
	test(dirt and steep<.22,"forest track is packed dirt and climbable")
	var trail=Vector2(-280.,L.trail(-280.))
	test(L.y(trail+Vector2(0,85))>L.y(trail)+18.,"mountains rise beside the track")
	test(L.region(Vector2(-90,L.trail(-90.)))=="KARAÇAM ORMANI" and L.region(trail)=="BOZTEPE DAĞLARI","forest and mountain region names")
	var peak=Vector2.ZERO
	for i in 60:
		for j in 16:
			var q=Vector2(-400.+i*3.,200.+j*4.)
			if L.y(q)>L.y(peak):peak=q
	test(L.snow(peak,0.)>.7 and L.snow(Vector2(-60,250),0.)<.01,"snow holds on high ground in summer")
	var sim=Handling.new()
	var dt=1./120.
	sim.reset(Vector2(-8.,L.trail(-8.)),Vector2.UP.angle_to(Vector2(-4.,L.trail(-12.)-L.trail(-8.))))
	var t=0.
	var slowest=99.
	while t<45. and sim.p.x>-355.:
		var goal=Vector2(sim.p.x-9.,L.trail(sim.p.x-9.))
		var steer=clampf(Vector2.UP.rotated(sim.yaw).angle_to(goal-sim.p)*2.5,-1.,1.)
		sim.step(dt,1. if sim.v.length()<14. else 0.,steer,false)
		t+=dt
		if t>3.:slowest=minf(slowest,sim.v.length())
	test(sim.p.x<=-355. and slowest>9.,"drive the forest track to the logging camp")
	var held=true
	for start in [[Vector2(-300.,L.trail(-300.)),-PI*.5],[Vector2(-200.,182.),0.]]:
		sim.reset(start[0],start[1])
		for i in 900:
			sim.step(dt,1.,0.,false)
			held=held and not L.outside(sim.p)
	test(held,"western region is walled in")

func weather_tests(g,dt:float):
	var w=preload("res://world/weather.gd").new()
	var valley=Vector2(L.road(240.),240.)
	w.reset(true)
	w.timer=999.
	for i in 1200:w.tick(.1,0.)
	test(w.fresh>.9 and L.snow(valley,0.,w.fresh)>.6 and L.snow(valley,0.)<.01,"storm snow builds up down the valley")
	w.target=0.
	w.timer=999.
	for i in 2400:w.tick(.1,0.)
	test(w.fresh==0. and w.storm==0.,"fresh snow melts after the storm")
	var turns=0
	var was=w.target>0.
	for i in 30000:
		w.tick(.1,1.)
		if (w.target>0.)!=was:
			turns+=1
			was=w.target>0.
	test(turns>8,"storms come and go")
	var pack=g.sim.pack
	pack.clear()
	pack.press(Vector2i(800,1600),250)
	var at=Vector2(100.06,200.06)
	var deep=pack.packed_at(at)
	for i in 6000:pack.fill(.03,dt)
	test(deep>.9 and pack.packed_at(at)<deep*.6,"falling snow fills the ruts")
	pack.clear()
	g.weather.reset(true)
	g.sim.reset(Vector2(L.road(330.),330.),0.)
	g.aim=L.xyz(g.sim.p)
	g.car_snow=0.
	for i in 6000:g.advance(dt)
	var coat=g.car_snow
	g.sim.v=Vector2(0,-22.)
	for i in 600:g.advance(dt)
	test(coat>.6 and g.car_snow<coat-.3,"snow settles on the parked car and blows off")
	g.paint()
	test(g.car.panels.material.get_shader_parameter("snow_on")==g.car_snow and g.scene.coast.get_shader_parameter("fresh")==g.weather.fresh,"weather reaches the shaders")
	g.on_action("restart")
	test(g.car_snow==0.,"restart clears the car")

func yaw_test(pos:Vector2,counter:bool)->float:
	var car=Handling.new()
	car.reset(pos,0.)
	car.v=Vector2(0,-14.)
	for i in 150:
		var steer=1. if i<90 else (-1. if counter and i<124 else 0.)
		car.step(1./120.,1.,steer,false)
	return absf(rad_to_deg(Vector2.UP.rotated(car.yaw).angle_to(car.v)))

func tyre_tests(g,dt):
	var sand=Vector2(20.,40.)
	var snow=Vector2(L.road(360.),360.)
	var dry_stop=stop_distance(sand)
	var snow_stop=stop_distance(snow)
	print("Braking from 14 m/s, sand %.2f m, snow %.2f m"%[dry_stop,snow_stop])
	test(snow_stop>dry_stop*1.3 and snow_stop<10.,"snow braking")
	var slide=yaw_test(snow,false)
	var dry=yaw_test(sand,false)
	var catch_angle=yaw_test(snow,true)
	print("Slip 0.5 s after steering, sand %.2f, snow %.2f, snow with countersteer %.2f"%[dry,slide,catch_angle])
	test(slide>dry+5. and dry>4.,"progressive rear breakaway on sand and snow")
	test(catch_angle<slide*.7,"opposite lock arrests slide")
	var h=g.hud
	g.on_action("home")
	var saved=g.chapter
	touch(h,4,h.menu_rect(1).get_center(),true)
	test(g.snow_start and not g.paused and not g.story and g.chapter==saved and L.snow(g.sim.p,0.)>.99,"snow shortcut leaves story untouched")
	g._process(1./60.)
	test(h.snow_flakes()>100,"snow falls in the pass")
	var in_pass=g.aim
	g.aim=L.xyz(Vector2(0,60))
	test(h.snow_flakes()==0,"no snow on the coast")
	g.aim=in_pass
	var start=g.sim.p
	var at=Vector2.ZERO
	var wheel=Vector2.ZERO
	h.fingers={0:"gas"}
	h.read()
	for i in 370:
		g._physics_process(dt)
		if i==280:
			at=(g.car.marks[0]+g.car.marks[2])*.5
			wheel=g.car.marks[2]
		if i%4==0:g.dust.draw_puffs()
	test(g.sim.damage==0. and g.sim.v.length()>10. and g.sim.frost>.99,"clear run into powder")
	test(g.dust.mark_count==0 and g.dust.ice.visible_instance_count>0 and g.dust.flakes.size()<=160,"snow chunks replace beach spray")
	var pack=g.sim.pack
	var track=pack.packed_at(wheel)
	var loose=g.sim.loose_depth(at,1.)
	print("Printed depth ",track," center ",pack.packed_at(at)," residual ",loose)
	test(track>.45 and pack.packed_at(at)<.1 and loose<.64 and absf(at.x-L.road(at.y))>7.,"four wheels compress snow and reduce resistance on retrace")
	pack.upload(g.scene.coast,g.sim.p,dt)
	var pixel=Vector2i((wheel*8.).floor())-pack.origin*256
	test(absf(pack.atlas.get_pixelv(pixel).r-track)<.01,"track texture aligned with physics")
	g.on_action("restart")
	test(g.sim.p==start and pack.tiles.is_empty() and g.dust.ice.visible_instance_count==0,"restart restores fresh powder")
	weather_tests(g,dt)
	g.on_action("home")

func sandbox_walk(g,h,dt):
	var chapter=g.chapter
	var secured=g.secured
	var a=g.ambush
	g.sim.v=Vector2(0,8.)
	test(not g.can_walk() and h.at(h.exit_rect().get_center())!="leave","no stepping out at speed")
	g.sim.v=Vector2.ZERO
	var parked=g.sim.p
	touch(h,5,h.exit_rect().get_center(),true)
	touch(h,5,Vector2.ZERO,false)
	test(a.active and a.roam and h.mode=="foot" and a.remaining()==0 and not a.case_node.visible and a.hero.p.distance_to(parked)>1.28,"step out anywhere without combat")
	h.stick=Vector2(0,1)
	h.firing=true
	for i in 240:g._physics_process(dt)
	h.stick=Vector2.ZERO
	h.firing=false
	test(a.hero.p.distance_to(parked)>6. and a.shots==0 and a.hero.hp==6 and g.sim.p==parked,"sandbox walk, no weapons")
	a.hero.p=Vector2(L.road(240.)+6.,240.)
	g._physics_process(dt)
	test(a.gathered.distance_to(a.hero.p)<.5 and a.blocks.size()<a.world_solids.size(),"walk anywhere with nearby solids only")
	a.hero.p=Vector2(0.,L.shore(0.)-4.)
	test(a.inside(a.hero.p,.32),"sea stops the walker")
	a.hero.p=parked+Vector2(2.2,0)
	test(a.can_board(),"car waits where it was left")
	g.on_action("board")
	test(not a.active and h.mode=="drive" and not g.paused and g.chapter==chapter and g.secured==secured,"boarding keeps story save untouched")

func complete_encounter(g,h,dt):
	var a=g.ambush
	var parked=g.sim.p
	test(a.active and h.mode=="foot" and a.hero.p.distance_to(parked)>1.28,"left driver seat at relay")
	test(not a.clear_path(parked+Vector2.RIGHT*4.,parked-Vector2.RIGHT*4.),"parked car blocks gunfire")
	var rng=RandomNumberGenerator.new()
	rng.seed=5
	var agree=true
	var blocked=0
	for i in 400:
		var p0=a.center+Vector2(rng.randf_range(-10,10),rng.randf_range(-14,14))
		var p1=a.center+Vector2(rng.randf_range(-10,10),rng.randf_range(-14,14))
		var n=ceili(p0.distance_to(p1)*4.)
		var sampled=true
		for k in range(1,n):
			if a.inside(p0.lerp(p1,float(k)/n),.06):sampled=false
		if not sampled:blocked+=1
		if sampled!=a.clear_path(p0,p1):agree=false
	test(agree and blocked>50 and blocked<350,"line of sight matches full sampling")
	var pad=Vector2(136,h.size.y-91)
	var trigger=Vector2(h.size.x-119,h.size.y-89)
	touch(h,8,pad,true)
	drag(h,8,pad+Vector2(0,39))
	touch(h,6,trigger,true)
	test(h.firing and h.stick.y>.7,"mobile simultaneous walk and shoot")
	touch(h,6,trigger,false)
	touch(h,8,pad,false)
	g.on_action("pause")
	g.on_action("play")
	test(h.mode=="foot" and not h.firing and h.stick==Vector2.ZERO,"resume on foot without ghost input")
	touch(h,6,trigger,true)
	for i in 2900:
		if g.paused:break
		if a.remaining()==0:
			if h.firing:touch(h,6,trigger,false)
			if a.can_board():
				touch(h,6,trigger,true)
				break
			var dir=(a.waypoint()-a.hero.p).normalized().rotated(a.YAW)
			if h.stick_id<0:touch(h,8,pad,true)
			drag(h,8,pad+dir*44.)
		elif a.marked==null and i>40:
			h.stick=Vector2.RIGHT.rotated(a.YAW)
		else:h.stick=Vector2.ZERO
		g._physics_process(dt)
		if i%360==0:print("foot ",a.hero.p," hp ",a.hero.hp," foes ",a.remaining()," goal ",a.waypoint()," ammo ",a.shots)
	test(a.hits==6 and a.remaining()==0 and a.taken,"shooters defeated and radio recovered")
	test(not a.active and h.mode=="drive" and g.secured and g.sim.p==parked and g.stage==1,"same car and chapter after reboarding")

func impact_tests(g):
	var f=g.fx
	f.reset()
	f.collide(2.5,0.,"solid")
	test(f.last_event==["panel"],"minor bump uses single recorded panel impact")
	f.collide(2.8,0.,"solid")
	test(f.impacts==1,"chatter suppressed")
	f.collide(17.,1.,"pole")
	test(f.window_broken and "wood" in f.last_event and "buckling" in f.last_event and f.pending.size()==4,"pole break with crunch and delayed glass")
	f.tick(.6)
	f.collide(18.,1.,"house")
	test("shards" not in f.last_event and "crush" not in f.last_event and "wood" in f.last_event,"broken glass stays broken")
	f.tick(.6)
	f.collide(1.,9.,"solid")
	test(f.last_event==["grind"],"glancing contact uses metal friction")
	f.reset()
	test(not f.window_broken and f.pending.is_empty(),"reset cancels audio tails")
