extends SceneTree
const Husk=preload("res://life/husk.gd")
func _init():
	var t=Time.get_ticks_msec();Husk.make();t=Time.get_ticks_msec()-t
	var n=[]
	for m in Husk.meshes:n.append(m.surface_get_array_index_len(0)/3)
	print("OUT adet ",n.size()," ucgen ",n.min(),"-",n.max()," ort ",n.reduce(func(a,b):return a+b)/n.size()," satir ",Husk.film.get_height()," hazirlik ms ",t)
	quit()
