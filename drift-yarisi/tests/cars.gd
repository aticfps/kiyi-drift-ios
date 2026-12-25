extends SceneTree
# Arabaları garajdaki ışıkta tek tek çeker ve yan yana koyar.
#   xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1792x828 --script tests/cars.gd -- <dosya.png> <açı,açı,...> [pixel] [zoom=5.4] [id id ...]
func _init():go()
func go():
	var a=Array(OS.get_cmdline_user_args())
	var file=a[0]
	var turns=Array(a[1].split(",")).map(func(v):return float(v))
	a=a.slice(2)
	var g=load("res://main.tscn").instantiate()
	g.store=load("res://store.gd").new("user://cars%d.json"%OS.get_process_id())
	g.store.d.pixel="pixel" in a
	var zoom=5.6
	for x in a:if x.begins_with("zoom="):zoom=float(x.substr(5))
	var ids=a.filter(func(x):return x!="pixel" and not "=" in x)
	if ids.is_empty():ids=load("res://cars/list.gd").CARS.map(func(c):return c.id)
	root.add_child(g)
	while g.me==null:await process_frame
	g.to_garage()
	g.veil=0.
	g.set_physics_process(false)
	g.set_process(false)
	g.hud.hide()
	var out:Image=null
	var w=0
	var h=0
	for i in ids.size():
		var t=Time.get_ticks_usec()
		var spec=load("res://cars/list.gd").of(ids[i])
		g.me.dress(ids[i],Color(spec.own) if not spec.is_empty() else Color.WHITE)
		t=Time.get_ticks_usec()-t
		var tris=0
		for m in [g.me.car.shapes[ids[i]].skin]+g.me.car.shapes[ids[i]].wheels:tris+=m.surface_get_array_len(0)/3
		print("%s: %d üçgen, kurulum %d ms"%[ids[i],tris,t/1000])
		for j in turns.size():
			g.me.sim.yaw=turns[j]
			for k in 3:g.me.pose(.02,true)
			g.record_eye(true)
			g.over=zoom
			g.eye_from=g.eye_to
			g._process(.001)
			g.over=zoom
			g._process(.001)
			g.me.car.reset_physics_interpolation()
			for c in g.me.car.get_children():c.reset_physics_interpolation()
			await process_frame
			await process_frame
			await RenderingServer.frame_post_draw
			var shot=root.get_texture().get_image()
			if out==null:
				h=shot.get_height()
				w=int(h*1.12)
				out=Image.create(w*turns.size(),h*ids.size(),false,shot.get_format())
			out.blit_rect(shot,Rect2i((shot.get_width()-w)/2,0,w,h),Vector2i(j*w,i*h))
	out.save_png(file)
	quit()
