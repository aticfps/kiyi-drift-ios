extends SceneTree
# Kataloğu denetler: her arabanın gövdesi kurulur, üçgen bütçesi, tekerleklerin yeri, lambalar
# ve ikişer ikişer siluet farkı (yandan ve üstten).
#   godot --headless --path . --script tests/shapes.gd
const N:=48
var bad:=0
func ok(what:String,good:bool,more:=""):
	if not good:bad+=1
	if not good or more!="":print(("tamam  " if good else "HATA   ")+what+"  "+more)
func _init():
	var c=load("res://drive/coupe.gd").new()
	var Cars=load("res://cars/list.gd")
	var ids=["coupe","pickup","van"]+Cars.CARS.map(func(x):return x.id)
	var seen={}
	var forms={}
	for id in ids:
		ok(id+": ad iki kez",not seen.has(id))
		seen[id]=1
		var m=c.Makes.kind(id)
		var b=c.body_of(id)
		var fine=c.panels.fine(b)
		var tris=fine.surface_get_array_len(0)/3
		var low=Vector3.INF
		var high=-Vector3.INF
		var lamps={"front":0,"rear":0,"signal":0}
		var side=[]
		var top=[]
		side.resize(N)
		side.fill(0.)
		top.resize(N)
		top.fill(0.)
		for i in b.verts.size():
			var v=b.verts[i]
			if not b.colors[i].is_equal_approx(Color("0f0e10")):low=low.min(v)
			high=high.max(v)
			var col=b.colors[i]
			if col.is_equal_approx(Color("fff5ce")) and v.z<0.:lamps.front+=1
			if col.is_equal_approx(Color("dc3623")) and v.z>1.2:lamps.rear+=1
			if col.is_equal_approx(Color(.925,.51,.11)):lamps.signal+=1
		# Üçgenlerin kapladığı sütunlarda en yüksek ve en geniş yer.
		for i in range(0,b.verts.size(),3):
			for k in 7:
				var u=[Vector3(1,0,0),Vector3(0,1,0),Vector3(0,0,1),Vector3(.5,.5,0),Vector3(0,.5,.5),Vector3(.5,0,.5),Vector3(.34,.33,.33)][k]
				var p=b.verts[i]*u.x+b.verts[i+1]*u.y+b.verts[i+2]*u.z
				var j=clampi(int((p.z+2.8)/5.6*N),0,N-1)
				side[j]=maxf(side[j],p.y)
				top[j]=maxf(top[j],absf(p.x))
		forms[id]=[side,top]
		var bound=m.half.y*2.
		ok(id,tris<(9000 if m.has("spec") else 12500),"%d üçgen, %.2f×%.2f×%.2f m"%[tris,high.z-low.z,high.x-low.x,high.y])
		ok(id+": lambalar",lamps.front>0 and lamps.rear>0 and lamps.signal>0)
		ok(id+": boyu ölçüsüne uyuyor",absf(high.z-low.z-bound)<.45)
		if m.has("stance"):
			for k in 2:
				var out=m.stance[k]+m.spec.wheel.w[k]*.5
				ok(id+": tekerlek gövdede",out<m.half.x+.13 and m.stance[k]-m.spec.wheel.w[k]*.5>.35)
			ok(id+": burun yerden yüksek",low.y>.08)
	var near=[]
	for i in ids.size():
		for j in range(i+1,ids.size()):
			var a=forms[ids[i]]
			var d=forms[ids[j]]
			var sum=0.
			for k in N:sum+=absf(a[0][k]-d[0][k])+absf(a[1][k]-d[1][k])*.7
			near.append([sum/N,ids[i],ids[j]])
	near.sort_custom(func(x,y):return x[0]<y[0])
	for k in 4:print("en yakın siluetler: %s ile %s, ortalama fark %.1f cm"%[near[k][1],near[k][2],near[k][0]*100.])
	ok("siluetler birbirinden ayrı",near[0][0]>.045)
	print("%d hata"%bad)
	quit(bad)
