extends SceneTree
func _init():
	var H=load("res://life/husk.gd")
	H.make()
	var out=[]
	for m in H.meshes:out.append(hash(m.surface_get_arrays(0)))
	print("HASH ",hash(out)," film ",hash(H.film.get_image().get_data()))
	quit()
