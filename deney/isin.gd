extends SceneTree
# Temporary: how long the first piece of the world takes when the game opens.
func _init():
	var t=Time.get_ticks_msec()
	var w=load("res://world/world.gd").new()
	var n=Node3D.new()
	root.add_child(n)
	w.build(n)
	var L=load("res://world/land.gd")
	var spot=L.road_spot(Vector2.ZERO,L.GRAVEL,3)[0]
	var a=Time.get_ticks_msec()
	w.update(spot,70.)
	print("OPEN roads ",a-t," land ",Time.get_ticks_msec()-a," chunks ",w.chunks.size())
	w.shutdown()
	quit()
