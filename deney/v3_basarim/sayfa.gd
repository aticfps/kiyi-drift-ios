extends SceneTree
func shot(n):
	current_scene=current_scene;root.get_child(root.get_child_count()-1).hud.queue_redraw()
	for z in 3:await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_environment("DIR")+"/"+n+".png")
func _init():go()
func go():
	var g=load("res://coast.tscn").instantiate();root.add_child(g)
	for k in 4:await process_frame
	g.opening.end()
	var f=g.hud.feats
	f.file=""
	var t=1766500000
	for id in ["edge","waters","plane","night","wetfire","bite","start","slide","drop","roof","smoke","unheard","runner","crate","static","relay","bolt"]:
		f.win(id);f.got[id].time=t;t+=5000
	f.part={"seasons":["a","b","c"],"bread":["a","b"],"papers":["a","b","c","d"],"patch":["a"],"peace":["a","b","c","d","e","f"],"year":["a","b"]}
	f.queue=[]
	for k in 20:await process_frame
	g.hud.title.shown=1.;g.hud.title.turned=1.;await shot("s_menu")
	g.life.file="";g.on_action("life_new")
	g.climate.jump(4.45);g.life.time=4.45
	for k in 12:await process_frame
	g.on_action("pause");await shot("s_mola")
	g.on_action("feats");await shot("s_hepsi")
	g.hud.honours.pushed=g.hud.honours.ROW*8;await shot("s_hepsi2")
	g.hud.honours.pushed=0.;g.hud.honours.group=2;await shot("s_canli")
	g.hud.honours.group=7;await shot("s_hikaye")
	quit()
