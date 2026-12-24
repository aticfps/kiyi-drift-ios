extends SceneTree
# The roads of a country from above, by what they are made of, as they are really laid.
const L=preload("res://world/land.gd")
func _init():
	var code=int(OS.get_environment("TOHUM"))
	if code!=0:load("res://world/genesis.gd").use(code)
	var new_=OS.get_environment("YENI")!=""
	var W=940
	var C=Vector2(num("MX"),num("MZ"))
	var wide=9900.
	var s=W/wide
	var img=Image.create(W,W,false,Image.FORMAT_RGB8)
	for x in W/4:for y in W/4:
		var f=L.natural(Vector2(x+.5,y+.5)*4./s-Vector2.ONE*wide*.5+C)
		var c=Color("8f9a68").lerp(Color("5d7048"),smoothstep(-.12,.14,f[4]))
		if f[1]<0.:c=Color("5f86a0")
		else:c=c.lerp(Color("8d877c"),smoothstep(.15,.6,f[2]))
		img.fill_rect(Rect2i(x*4,y*4,4,4),c)
	var at=func(p):return (p-C+Vector2.ONE*wide*.5)*s
	var m=Vector2i((C/L.CELL).floor())
	var lines=[]
	for i in range(m.x-6,m.x+6):for j in range(m.y-6,m.y+6):for e in L.trunks_of(i,j):
		var arc=0.
		var whole=L.run_of(e).arcs[-1] if new_ else 0.
		for k in e.pts.size()-1:
			var d=e.pts[k].distance_to(e.pts[k+1])
			var rank=e.kind-1
			if new_:rank=clampi(roundi(hard(e,arc+d*.5,whole)),0,3)
			else:
				var mid=(e.pts[k]+e.pts[k+1])*.5
				for q in 2:
					var n=L.node(e.id.x+(e.id.z&1)*q,e.id.y+(e.id.z>>1)*q)
					if mid.distance_to(e.pts[0 if q==0 else -1])<[0.,0.,0.,120.,300.][n.size]:rank=3
			arc+=d
			lines.append([rank,at.call(e.pts[k]),at.call(e.pts[k+1])])
	for w in L.ways().near(Rect2(C-Vector2.ONE*wide*.5,Vector2.ONE*wide)):
		for k in w.pts.size()-1:lines.append([4,at.call(w.pts[k]),at.call(w.pts[k+1])])
	lines.sort_custom(func(a,b):return a[0]<b[0])
	for l in lines:
		var w=[2,2,3,5,7][l[0]]
		var n=maxi(1,int(l[1].distance_to(l[2])*1.5))
		for q in n+1:
			var p=l[1].lerp(l[2],q/float(n))
			img.fill_rect(Rect2i(int(p.x)-w/2,int(p.y)-w/2,w,w),[Color("9c6a3a"),Color("e9dcb0"),Color("2c2c34"),Color("15151b"),Color("e0862e")][l[0]])
	for i in range(m.x-6,m.x+7):for j in range(m.y-6,m.y+7):
		var a=L.node(i,j)
		if a.is_empty() or a.size==0:continue
		var p=at.call(a.p);var w=[0,8,13,20,44][a.size]
		img.fill_rect(Rect2i(int(p.x)-w/2-1,int(p.y)-w/2-1,w+2,w+2),Color("2a1d1d"))
		img.fill_rect(Rect2i(int(p.x)-w/2,int(p.y)-w/2,w,w),Color("c9483a"))
	img.save_png(OS.get_environment("OUT"))
	quit()
func num(k):return float(OS.get_environment(k)) if OS.get_environment(k)!="" else 0.
func hard(e,a,w):return L.new().get_script().call("hardness",e,a,w).x
