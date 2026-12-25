extends SceneTree
# Bir pisti baştan başa gezip görüntüler: tek açılışta count kare, hepsi tek resimde.
#   xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 896x414 --script tests/tour.gd -- <pist> <dosya.png> [kare] [sky=clear hour=1 season=0 zoom=1.2 nopixel from=0 at=40,120,300]
func _init():run()
func run():
	var spots:=PackedFloat64Array()
	var a=OS.get_cmdline_user_args()
	var set_={"count":8,"zoom":1.,"from":0.}
	var g=load("res://main.tscn").instantiate()
	g.store=load("res://store.gd").new("user://tour%d.json"%OS.get_process_id())
	g.store.d.track=int(a[0])
	g.store.d.mode="free"
	g.store.d.pixel=not "nopixel" in a
	for x in a:
		if x.begins_with("at="):
			spots=x.substr(3).split_floats(",")
			set_.count=spots.size()
			continue
		if not "=" in x:continue
		var k=x.get_slice("=",0)
		var v=x.get_slice("=",1)
		if set_.has(k):set_[k]=float(v)
		else:
			g.store.d.sky.how="manual"
			g.store.d.sky[k]=v if k=="sky" else int(v)
	var t=Time.get_ticks_msec()
	root.add_child(g)
	while g.me==null:await process_frame
	var ready_=Time.get_ticks_msec()-t
	if g.store.d.sky.how=="track":
		var fine=g.Skies.plan(g.track_data(),{"how":"track"},1)
		fine.merge({"sky":"clear","class":"dry"},true)
		g.sky.recipe=fine
	g.to_grid()
	g.mode="drive"
	g.veil=0.
	g.hud.hide()
	g.set_physics_process(false)
	g.set_process(false)
	for c in g.get_children():
		if c.get_script()!=null and "game" in c and c!=g.hud and c is Node:c.set_physics_process(false)
	var shots=[]
	var most=0
	var draws=0
	var n=int(set_.count)
	for i in n:
		g.me.start(spots[i] if not spots.is_empty() else g.L.track.first+set_.from+g.L.track.length*i/n,0.)
		for k in 30:
			g._physics_process(1./120.)
			g.record_eye()
		g.record_eye(true)
		g.over*=set_.zoom
		g.eye_from=g.eye_to
		for k in 3:
			g._process(1./60.)
			for r in g.racers:r.car.reset_physics_interpolation()
			await process_frame
		await RenderingServer.frame_post_draw
		shots.append(root.get_texture().get_image())
		most=maxi(most,RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
		draws=maxi(draws,RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	var s=shots[0].get_size()
	var wide=2 if n<7 else 3
	var all=Image.create(s.x*wide,s.y*ceili(n/float(wide)),false,shots[0].get_format())
	for i in n:all.blit_rect(shots[i],Rect2i(Vector2i.ZERO,s),Vector2i((i%wide)*s.x,int(i/float(wide))*s.y))
	all.save_png(a[1])
	print("%s açılış %d ms, en çok %d çizim %d üçgen, bellek %d MB"%[g.track_data().id,ready_,draws,most,OS.get_static_memory_usage()/1048576])
	DirAccess.remove_absolute(g.store.path)
	quit()
