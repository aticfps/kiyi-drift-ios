extends SceneTree
# Kilometres of road between places by what they are made of; and how far one gets on asphalt.
const L=preload("res://world/land.gd")
func _init():
	var code=int(OS.get_environment("TOHUM"))
	if code!=0:load("res://world/genesis.gd").use(code)
	var new_=OS.get_environment("YENI")!=""
	var km={"asfalt":0.,"cakil":0.,"toprak":0.}
	var ana=0.
	var edges=[]
	var R=6
	for i in range(-R,R+1):for j in range(-R,R+1):
		for e in L.trunks_of(i,j):
			var paved=0.
			var s=0.
			var whole=L.run_of(e).arcs[-1]
			var ends=[]
			for q in [e.id.x*0,1]:ends.append(L.node(e.id.x+(e.id.z&1)*q,e.id.y+(e.id.z>>1)*q))
			for k in e.pts.size()-1:
				var d=e.pts[k].distance_to(e.pts[k+1])
				var mid=(e.pts[k]+e.pts[k+1])*.5
				var kind=e.kind
				kind=L.made_of(L.hardness(e,s+d*.5,whole).x)
				if e.rank==3:ana+=d/1000.
				s+=d
				if kind==L.PAVING:paved+=d
				km[["","toprak","cakil","asfalt"][kind]]+=d/1000.
			edges.append([ends[0].cell,ends[1].cell,paved>s*.8])
	# Settlements of a village and up from which another one can be reached on asphalt alone.
	var part={}
	var root=func(c,me):
		while part.get(c,c)!=c:c=part[c]
		return c
	for e in edges:
		if e[2]:
			var a=root.call(e[0],root);var b=root.call(e[1],root)
			if a!=b:part[a]=b
	var groups={};var all=0;var sum={}
	for i in range(-R+1,R):for j in range(-R+1,R):
		var n=L.node(i,j)
		if n.is_empty() or n.size<2:continue
		all+=1
		var r=root.call(n.cell,root)
		groups[r]=groups.get(r,0)+1
	var joined=0
	for g in groups:if groups[g]>1:joined+=groups[g]
	var total=km.asfalt+km.cakil+km.toprak
	print("OUT tohum %d toplam %.0f km asfalt %.1f%% (ana %.0f km) cakil %.1f%% toprak %.1f%% | koy ve ustu %d, asfaltla bir baskasina bagli %d, en buyuk ag %d"%[code,total,km.asfalt/total*100.,ana,km.cakil/total*100.,km.toprak/total*100.,all,joined,groups.values().max()])
	quit()
