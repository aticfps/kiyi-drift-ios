extends SceneTree
const Beasts=preload("res://life/beasts.gd")
const Limbs=preload("res://life/limbs.gd")
func _init():
	var films=Limbs.ready_made()
	for kind in Beasts.WHAT.size():
		var im=Limbs.picture(films,Limbs.key(kind,false))
		var b=Beasts.body(kind,false)
		var ar=b.mesh.surface_get_arrays(0)
		var out=Beasts.FORMS[kind]+" "
		for c in ["stand","graze","walk","trot","run","alert","rest","fall","tumble","fall_","act","strike"]:
			var lows=[]
			var count=Limbs.CLIPS[c][1]
			for n in ([0,count/4,count/2,count-1] if not c in ["fall","tumble","fall_","lay"] else [0,count/2,count-1]):
				var rows=[]
				for j in Limbs.JOINTS:
					var m=[]
					for r in 3:m.append(im.get_pixel(j*3+r,Limbs.CLIPS[c][0]+n))
					rows.append(m)
				var low=9.
				for i in ar[0].size():
					var v=ar[0][i];var uv=ar[4][i];var w=ar[5][i].x
					var h=func(j):var q=rows[int(j+.01)][1];return q.r*v.x+q.g*v.y+q.b*v.z+q.a
					low=minf(low,h.call(uv.x)*w+h.call(uv.y)*(1.-w) if w<.999 else h.call(uv.x))
				lows.append(roundi(low*1000))
			out+=" %s %s"%[c,lows]
		print(out)
	quit()
