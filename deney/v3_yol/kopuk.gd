extends SceneTree
const L=preload("res://world/land.gd")
const R=preload("res://world/ranks.gd")
func _init():
	var code=int(OS.get_environment("TOHUM"))
	if code!=0:load("res://world/genesis.gd").use(code)
	var why={}
	var times=[]
	for i in range(-6,7):for j in range(-6,7):
		var s=L.straight(i,j)
		for k in 3:
			var c=R.cost(i,j,k)
			if c==INF:continue
			var id=Vector3i(i,j,k+1)
			var w=""
			if s[0].any(func(e):return e.id==id):w="var"
			else:
				var o=s[1].filter(func(e):return e.id==id)
				if o.is_empty():w="hic"
				else:
					var t=Time.get_ticks_usec()
					var e=L.climb_of(o[0])
					times.append((Time.get_ticks_usec()-t)/1000.)
					w="dag yok" if e.is_empty() else "dag var"
			var key="%s %d"%[w,R.of(id)]
			why[key]=why.get(key,0)+1
	times.sort()
	print("OUT ",why," climb ms medyan ",times[times.size()/2]," en cok ",times[-1])
	quit()
