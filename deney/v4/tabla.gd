extends SceneTree
# HOW: temiz | cizimsiz (frames that are not rendered) | cift (drawn twice in a frame) ; the HUD against the same drawn directly
var g
func _init():go()
func kare(n):
	for k in n:await process_frame
func shot()->Image:
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()
func go():
	seed(7)
	g=load("res://coast.tscn").instantiate();root.add_child(g)
	await kare(4)
	g.opening.end();g.life.file="";g.hud.feats.file="";g.on_action("life_new")
	await kare(40)
	var h=g.hud
	var how=OS.get_environment("HOW")
	print("OUT ",how," başta ",h.pen.known.size()," ",h.pen.restarts)
	var other=load("res://drive/touch.gd")
	match how:
		"cizimsiz":
			RenderingServer.render_loop_enabled=false
			h.pen.full=true;h.queue_redraw()
			await kare(3)
			g.on_action("bag") if g.has_method("on_action") else null
			for k in 8:h.queue_redraw();await process_frame
			RenderingServer.render_loop_enabled=true
		"cift":
			h.pen.full=true;h.queue_redraw();h.queue_redraw()
			h.draw.connect(func():h.pen.full=true;h.pen.begin(),CONNECT_ONE_SHOT)
			await kare(1)
	await kare(6)
	if g.life!=null:g.life.bag.append({"id":"axe","n":1});g.life.hunt.arm="axe"
	for k in 30:h.queue_redraw();await process_frame
	g.set_process(false);g.set_physics_process(false)
	var a=await shot()
	var tex=h.pen.get_texture().get_image()
	tex.save_png(OS.get_environment("OUT")+"/tabla_"+how+".png")
	h.pen.direct=true;h.queue_redraw()
	await kare(2)
	var b=await shot()
	a.save_png(OS.get_environment("OUT")+"/hud_"+how+".png")
	var bad=0
	for y in range(0,a.get_height(),2):for x in range(0,a.get_width(),2):
		var d=a.get_pixel(x,y)-b.get_pixel(x,y)
		if absf(d.r)+absf(d.g)+absf(d.b)>.35:bad+=1
	print("OUT ",how," farklı nokta ",bad," yeniden başlama ",h.pen.restarts)
	quit()
