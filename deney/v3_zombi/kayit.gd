extends SceneTree
const F=preload("res://life/figure.gd")
const C=preload("res://yeni.gd")
func _init():
	for n in [["LayToIdle","kalk"],["Death01","olum"],["Hit_Knockback","savrul"]]:
		var c=C.clip(n[0]);var fr=[]
		for i in c.q.size():fr.append([c.q[i],F.JOINT[0]+c.hip[i]])
		var f=FileAccess.open("/tmp/claude-0/s/988608902158/scratchpad/v6/dusus/%s.dat"%n[1],FileAccess.WRITE);f.store_var({n[1]:{"fps":60.,"frames":fr}});f.close()
	quit()
