extends SceneTree
# Where one surface turns into another, and where towns end.
const L=preload("res://world/land.gd")
func _init():
	var out={"g_asf_cak":[],"g_asf_top":[],"g_cak_top":[],"g_ana_koy":[],"g_kasaba":[],"g_mezra":[]}
	for i in range(-5,6):for j in range(-5,6):
		for e in L.trunks_of(i,j):
			var arcs=L.run_of(e).arcs
			var length=arcs[-1]
			var ends=L.tips_of(e)
			for s in 2:
				var tip=ends[s]
				var want=[]
				if tip[1]>0.:
					for w in [[1.5,"g_asf_cak",1],[1.5,"g_asf_top",0],[.5,"g_cak_top",0],[2.5,"g_ana_koy",2]]:
						if e.rank==w[2] and tip[0]>w[0]:want.append([7.+tip[1]*(tip[0]-w[0])/(tip[0]-e.rank),w[1]])
				if tip[2]>0. and e.rank>=2:want.append([tip[2]+5.,"g_kasaba"])
				for w in want:
					var arc=w[0] if s==0 else length-w[0]
					if arc<20. or arc>length-20.:continue
					var k=clampi(arcs.bsearch(arc)-1,0,e.pts.size()-2)
					var u=(e.pts[k+1]-e.pts[k]).normalized()
					var p=e.pts[k]+u*(arc-arcs[k])
					var v=L.sample(p+u.orthogonal()*12.)
					if v[1]<9. or L.on_bridge(p):continue
					var side=absf(u.dot(Vector2.RIGHT.rotated(.55)))
					out[w[1]].append([-side+v[3]*.4,p,u,"%s boy %.0f"%[e.id,tip[1]]])
	var f=FileAccess.open(OS.get_environment("OUT"),FileAccess.WRITE)
	for k in out:
		out[k].sort_custom(func(a,b):return a[0]<b[0])
		for n in mini(8,out[k].size()):
			var o=out[k][n]
			f.store_line("%s %d %.1f %.1f %.4f %.4f %s"%[k,n,o[1].x,o[1].y,o[2].x,o[2].y,o[3]])
		print("OUT ",k," ",out[k].size())
	quit()
