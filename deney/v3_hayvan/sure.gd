extends SceneTree
const Beasts=preload("res://life/beasts.gd")
const Limbs=preload("res://life/limbs.gd")
func _init():
	for z in 3:
		var t=Time.get_ticks_usec()
		var f=Limbs.ready_made()
		var t1=Time.get_ticks_usec()
		for kind in 14:Beasts.body(kind,false);Beasts.body(kind,true)
		var t2=Time.get_ticks_usec()
		var keep=[]
		for k in f.get_meta_list():keep.append(ImageTexture.create_from_image(Limbs.picture(f,k)))
		print("load ",(t1-t)/1000," meshes ",(t2-t1)/1000," pictures ",(Time.get_ticks_usec()-t2)/1000," ms ",keep.size())
	quit()
