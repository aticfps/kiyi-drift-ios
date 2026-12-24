extends SceneTree
func _init():go()
func go():
	var g=load("res://coast.tscn").instantiate();root.add_child(g)
	for k in 4:await process_frame
	g.opening.end()
	g.life.file=""
	for z in 5:await process_frame
	g.on_action("maker")
	for z in 3:await process_frame
	print("OUT mode ",g.hud.mode)
	g.hud.maker.tab="look"
	var i=int(OS.get_environment("KIM"))
	var worn=[["shirt","jeans","boots"],["tee","jeans","sneakers"],["shirt","jacket","cargo","boots"]]
	g.life.person.look.merge([{"build":2,"beard":2,"skin":1,"style":0,"hair":1},{"build":1,"woman":true,"style":2,"beard":0,"skin":0,"hair":3,"top":3}][i],true)
	g.show_person()
	for z in 14:await process_frame
	if OS.has_environment("GIY"):
		var o={}
		for id in worn[int(OS.get_environment("GIY"))]:o[g.life.Items.DEF[id].slot]=g.life.Items.make(id)
		g.walker.figure.dress(g.life.Items.outfit(o))
		for z in 2:await process_frame
	if OS.has_environment("SATIR"):
		g.pixel.visible=true
		g.pixel.material.set_shader_parameter("lines",float(OS.get_environment("SATIR")))
		g.fit_resolution()
		for z in 4:await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_environment("OUT"))
	quit()
