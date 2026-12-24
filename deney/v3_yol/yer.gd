extends SceneTree
# Finds good places for the pictures, by the new network, and writes them down.
const L=preload("res://world/land.gd")
func _init():
	var out={"ana":[],"koy":[],"cakil":[],"toprak":[],"asfalt_cakil":[],"asfalt_toprak":[],"cakil_toprak":[],"kavsak":[],"kasaba":[],"dag":[],"orman":[],"kiyi":[]}
	for i in range(-5,6):for j in range(-5,6):
		var n=L.node(i,j)
		var all=L.trunks_of(i,j)+L.incoming(i,j)
		if not n.is_empty() and n.size==0:
			var ranks=all.map(func(e):return e.rank)
			ranks.sort()
			if ranks.size()>=3:out.kavsak.append([-ranks[-1]*3.+(ranks[0] if ranks[-1]==3 else 9),n.p,Vector2.RIGHT,str(ranks)])
		for e in L.trunks_of(i,j):
			var arcs=L.run_of(e).arcs
			var length=arcs[-1]
			for k in range(2,e.pts.size()-3,2):
				var p:Vector2=e.pts[k]
				var u=(e.pts[k+1]-p).normalized()
				var bend=absf(u.angle_to((e.pts[k+3]-e.pts[k+2]).normalized()))+absf(u.angle_to((e.pts[k-1]-e.pts[k-2]).normalized()))
				var h=L.hardness(e,arcs[k],length)
				var t=L.nearest_node(p)
				if not t.is_empty() and p.distance_to(t.p)<t.radius+10. or h.y>0.:continue
				var v=L.sample(p+u.orthogonal()*12.)
				if v[4]>.1 or v[1]<9. or L.on_bridge(p):continue
				var flat=absf(L.y(p)-L.y(p+u*20.))+absf(L.y(p+u.orthogonal()*14.)-L.y(p))
				var side=absf(u.dot(Vector2.RIGHT.rotated(.55)))
				var score=bend+.1*flat-side*1.5
				var tag=""
				if h.x!=float(e.rank):
					if absf(h.x-1.5)<.12 and e.rank==1:tag="asfalt_cakil"
					elif absf(h.x-1.2)<.15 and e.rank==0:tag="asfalt_toprak"
					elif absf(h.x-.5)<.12 and e.rank==0 and L.tips_of(e).any(func(q):return q[0]==1.):tag="cakil_toprak"
				else:
					tag=["toprak","cakil","koy","ana"][e.rank]
					if e.rank>=2 and v[3]>.85:out.orman.append([score,p,u,str(e.id)])
					if e.rank>=2 and e.has("pass"):out.dag.append([-bend,p,u,str(e.id)])
					if e.rank>=2:
						for s in [-1.,1.]:
							var q=p+u.orthogonal()*28.*s
							if L.sea_distance(q)<0.:out.kiyi.append([score,p,u,str(e.id)])
				if tag!="":out[tag].append([score,p,u,str(e.id)])
	var f=FileAccess.open(OS.get_environment("OUT"),FileAccess.WRITE)
	for k in out:
		out[k].sort_custom(func(a,b):return a[0]<b[0])
		var had=[];var n=0
		for o in out[k]:
			if had.any(func(q):return q.distance_to(o[1])<300.):continue
			had.append(o[1]);n+=1
			f.store_line("%s %d %.1f %.1f %.4f %.4f %s"%[k,n-1,o[1].x,o[1].y,o[2].x,o[2].y,o[3]])
			if n>=6:break
		print("OUT ",k," ",out[k].size())
	quit()
