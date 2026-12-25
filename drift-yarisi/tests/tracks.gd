extends SceneTree
# Pistin çevresi: yolun üstünde bir şey durmasın, kamerayla yol arasına bir şey girmesin.
# Üst geçit ve tabela köprüsü sayılmaz (data "over": yolun kaçta kaçı örtülebilir).
#   godot --headless --path . --script tests/tracks.gd -- <pist> [göster]
func _init():
	var a=OS.get_cmdline_user_args()
	var d=load("res://race/tracks.gd").LIST[int(a[0])]
	var c=load("res://race/circuit.gd").new()
	c.remember=true
	root.add_child(c)
	var ms=Time.get_ticks_msec()
	c.build(d)
	ms=Time.get_ticks_msec()-ms
	var t=c.track
	var high=PackedFloat32Array()
	for p in t.pts:high.append(t.height(p))
	var on={}
	var over={}
	var tris=0
	for n in c.find_children("*","MeshInstance3D",true,false)+c.find_children("*","MultiMeshInstance3D",true,false):
		var many=n is MultiMeshInstance3D
		var mesh=n.multimesh.mesh if many else n.mesh
		if mesh==null:continue
		var places=[]
		if many:
			if not n.has_meta("at"):continue
			places=n.get_meta("at")
		else:
			var at=n.transform
			var up=n.get_parent()
			while up!=c:
				at=up.transform*at
				up=up.get_parent()
			places=[at]
		for s in mesh.get_surface_count():
			if mesh.surface_get_material(s) in [c.road,c.coast] or n.material_override in [c.road,c.coast]:continue
			var arr=mesh.surface_get_arrays(s)
			var v=arr[Mesh.ARRAY_VERTEX]
			var idx=arr[Mesh.ARRAY_INDEX]
			var count=idx.size() if idx!=null and idx.size()>0 else v.size()
			tris+=count/3*places.size()
			# Ağaçların her yaprağı değil, onda biri yeter.
			var skip=3*(maxi(1,count/900) if many else 1)
			for at in places:
				if many and t.beyond(Vector2(at.origin.x,at.origin.z))>14.:continue
				for i in range(0,count-2,skip):
					var p=at*(v[idx[i]] if idx!=null and idx.size()>0 else v[i])
					var q=at*(v[idx[i+1]] if idx!=null and idx.size()>0 else v[i+1])
					var r=at*(v[idx[i+2]] if idx!=null and idx.size()>0 else v[i+2])
					var far=maxf(p.distance_to(q),maxf(q.distance_to(r),p.distance_to(r)))
					if far>60.:continue
					var steps=clampi(ceili(far/1.6),1,24)
					for x in steps+1:
						for y in steps+1-x:
							var w=p+(q-p)*x/steps+(r-p)*y/steps
							var flat=Vector2(w.x,w.z)
							var k=t.nearest(flat)
							if k<0:continue
							var h=w.y-high[k]
							if h<.35:continue
							if t.open_ and (k<5 or k>t.n-6):continue
							var up=t.overhead(flat)
							if up>=0:
								# Köprünün üstünde duran şey; döşemenin kendisi sayılmaz.
								t.deck=true
								var lift=w.y-t.height(flat)
								t.deck=false
								if lift>.35 and lift<4.5 and flat.distance_to(t.pts[up])<t.halves[up]+.3:on[Vector2i(flat.round())]=[n.name,lift]
							if h<4.5 and flat.distance_to(t.pts[k])<t.halves[k]+.3 and (up<0 or h<3.4 and w.y<t.tall[up]-2.2):on[Vector2i(flat.round())]=[n.name,h]
							if h>1.2:
								var seen=flat-Vector2(0.,h*.754)
								var j=t.nearest(seen)
								if j>=0 and seen.distance_to(t.pts[j])<t.halves[j]-.5:over[Vector2i(seen.round())]=[n.name,h]
	var road_=0.
	for i in t.n:road_+=t.halves[i]*2.*t.step
	var share=over.size()/road_
	print("%s: kuruluş %d ms, %d bin üçgen, yolun üstünde %d m2, yolun %%%.1f'i örtülü"%[d.id,ms,tris/1000,on.size(),share*100.])
	if "göster" in a:
		for m in [on,over]:
			var groups={}
			var say={}
			for p in m:
				var g=Vector2i((Vector2(p)/12.).floor()*12.)
				groups[g]=groups.get(g,0)+1
				say[g]=m[p]
			var keys=groups.keys()
			keys.sort_custom(func(x,y):return groups[x]>groups[y])
			for k in keys.slice(0,8):print("    ",k," ",groups[k],"  ",say[k])
	var bad=int(on.size()>0)+int(share>d.get("over",.016))
	print("%d hata"%bad)
	quit(bad)
