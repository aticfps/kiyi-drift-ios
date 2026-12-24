extends SceneTree
# How long the films take, how far the feet miss, how many triangles.
const Beasts=preload("res://life/beasts.gd")
const Limbs=preload("res://life/limbs.gd")
func _init():
	var all=Time.get_ticks_msec()
	for kind in Beasts.WHAT.size():
		var t=Time.get_ticks_msec()
		var b=Beasts.body(kind,true)
		var t1=Time.get_ticks_msec()
		var f=b.form
		f.stride=Beasts.PACE[kind].stride
		Limbs.ready_(f)
		var out=[]
		for n in ["stand","graze","walk","step","trot","run","lay","rest","fall","act"]:
			f.miss=0.
			for i in 24:Limbs.moment(f,n,i/24.)
			out.append("%s %.0f"%[n,f.miss/f.hip*1000.])
		var t2=Time.get_ticks_msec()
		var im=Limbs.film(f)
		print(Beasts.FORMS[kind]," mesh ",t1-t," film ",Time.get_ticks_msec()-t2," tri ",b.mesh.surface_get_array_index_len(0)/3," miss/hip‰ ",out," box ",b.mesh.get_aabb())
	print("all ",Time.get_ticks_msec()-all)
	quit()
