extends SceneTree
const L=preload("res://world/land.gd")
const Relics=preload("res://world/relics.gd")
func _init():
	var n={}
	for i in range(-5,6):for j in range(-5,6):for e in L.trunks_of(i,j):
		var arc=0.
		var arcs=L.run_of(e).arcs
		if e.rank<2:continue
		for k in e.pts.size()-1:
			var t=ceilf(arcs[k]/Relics.EVERY)*Relics.EVERY
			if t>=arcs[k+1]:continue
			var d=(e.pts[k+1]-e.pts[k]).normalized()
			var h=L.hardness(e,t,arcs[-1])
			var o=Relics.choose(e.pts[k]+d*(t-arcs[k]),d,L.made_of(h.x),Vector4i(e.id.x,e.id.y,e.id.z,roundi(t/Relics.EVERY)))
			if o.is_empty():continue
			n[o[2]]=n.get(o[2],0)+1
			if o[2] in ["works","slide","trunk","stall","bus","crash"] and n[o[2]]<4:print("OUT s_%s %d %.1f %.1f"%[o[2],n[o[2]]-1,o[0].x,o[0].y])
	print("OUT ",n)
	quit()
