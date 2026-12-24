extends SceneTree
# Bir ekran görüntüsü alır; sürücünün yerine race/brain.gd geçer.
#   xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1792x828 --script tests/shot.gd -- <pist> <race|drift|free|menu|tracks|sky|garage|cars|settings> <saniye> <dosya.png> [sky=storm hour=4 season=1 grid|pause|end|nopixel|win|wild|bare|bolt|at<metre>|rich|hundred|roll=<nokta>|show=<araba>|class=<sınıf>|env=<çevre>]
var g
func _init():
	go()
func go():
	var a=OS.get_cmdline_user_args()
	var St=load("res://store.gd")
	g=load("res://main.tscn").instantiate()
	g.store=St.new("user://shot%d.json"%OS.get_process_id())
	g.store.d.track=int(a[0])
	g.store.d.mode=a[1] if a[1] in ["race","drift","free"] else "race"
	g.store.d.pixel=not "nopixel" in a
	g.store.d.money=5200
	for x in a:if x.begins_with("car="):
		g.store.d.car=x.substr(4)
		g.store.d.cars=["coupe",x.substr(4)]
	# Hava: sky=storm hour=4 season=1 ya da how=random.
	for x in a:
		if not "=" in x or x.get_slice("=",0) in ["car","show","env","class","roll"]:continue
		var of=x.split("=")
		if of[0]!="how" and of[0]!="seed":g.store.d.sky.how="manual"
		if of[0]!="seed":g.store.d.sky[of[0]]=of[1] if of[0] in ["sky","how"] else int(of[1])
	# Biraz ilerlemiş bir kayıt.
	if "rich" in a:
		g.store.d.places={"ashford":1,"holloway":2,"blackmoor":3,"crosswind":1}
		g.store.d.stars={"ashford":3,"holloway":1,"ravenhill":2,"crosswind":2}
		g.store.d.laps={"ashford":38.4,"holloway":41.27,"crosswind":32.9}
		g.store.d.cars=["coupe","kite","vesper"]
		g.store.d.car="vesper"
		g.store.d.money=11250
	# Yüz araba varmış gibi: rafın dolu hali.
	if "hundred" in a:
		var shop=load("res://race/shop.gd")
		var one=shop.CARS.duplicate()
		while shop.CARS.size()<100:shop.CARS.append(one[shop.CARS.size()%one.size()])
	if "tester" in a:
		g.store.tester=true
		g.store.d.all=true
	root.add_child(g)
	while g.me==null:await process_frame
	var t=Time.get_ticks_msec()
	if a[1] in ["race","drift","free"]:
		g.to_grid()
		g.count=float(3.) if not "grid" in a else .5
		g.veil=0.
		# Oyuncu yerine sürücü.
		if not "grid" in a:
			g.mode="drive"

	elif a[1] in ["garage","cars"]:
		g.to_garage()
		if a[1]=="cars":g.turn_to("cars")
	elif a[1]=="settings":g.act("settings")
	elif a[1]=="tracks":g.turn_to("tracks")
	elif a[1]=="sky":g.turn_to("sky")
	for x in a:
		if x.begins_with("show="):g.act("car_"+x.substr(5))
		if x.begins_with("env=") or x.begins_with("class="):g.act(x.replace("=","_"))
		if x.begins_with("roll="):
			await process_frame
			await process_frame
			for k in g.hud.panes:if not "sieve" in k:g.hud.panes[k].at=float(x.substr(5))
	print("hava ",g.sky.recipe)
	var brain=load("res://race/brain.gd").new()
	brain.setup(4,.6,0.)
	brain.wild="wild" in a
	g.set_physics_process(false)
	for x in a:
		if x.begins_with("at"):
			for i in g.racers.size():g.racers[i].start(float(x.substr(2))+[0.,9.,16.,-8.][i],[-1.,1.5,-1.5,1.][i])
	g.set_process(false)
	var steps=int(float(a[2])*120.)
	var rec=null
	for c in g.get_children():
		if c is Node and c.get_script()!=null and "game" in c and c!=g.hud:rec=c
	rec.set_physics_process(false)
	for i in steps:
		if g.mode=="drive" and a[1]!="garage":
			if i%2==0:brain.think(1./60.,g.me.sim)
			g.hud.fingers={}
			for k in [["gas",brain.gas>0.],["reverse",brain.gas<0.],["left",brain.steer<-.25],["right",brain.steer>.25],["brake",brain.brake],["turbo",brain.turbo and g.me.tank>.2]]:
				if k[1]:g.hud.fingers[k[0]]=k[0]
		g._physics_process(1./120.)
		g.record_eye()
		if i%4==0:
			g.cloud.advance(0.)
			for r in g.racers:r.trail.flush()
	g.veil=0.
	g.hud.opened=9.
	if "pause" in a:g.mode="pause"
	if "end" in a:
		if "win" in a:
			g.me.travel=1e6
			g.score.total=12500
			g.rank()
		for r in g.racers:
			if r.finish<=0.:r.finish=100.+r.place
		g.me.done=true
		g.me.laps=[61.2,58.44]
		g.finish()
	if "toast" in a:g.act("track11")
	if "bolt" in a:
		g.sky.weather.sky.call_down()
		g.day.thunder()
	if "bare" in a:g.hud.hide()
	print("sim ",Time.get_ticks_msec()-t," ms")
	g.eye_from=g.eye_to
	for i in 4:
		g._process(1./60.)
		for r in g.racers:
			r.car.reset_physics_interpolation()
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(a[3])
	print("saved cizim=",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)," ucgen=",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	quit()
