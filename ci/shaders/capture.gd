extends SceneTree
# Starts the game so that every shader is built once (game.warm_up); Mesa writes them down.
func _init():go()
func go():
	var g=load("res://coast.tscn").instantiate()
	root.add_child(g)
	for i in 6:await process_frame
	g.on_action("free")
	for i in 6:await process_frame
	quit()
