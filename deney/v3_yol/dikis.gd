extends SceneTree
const L=preload("res://world/land.gd")
func _init():
	load("res://world/genesis.gd").use(777)
	var n=0;var bad=0;var spots=[]
	for i in range(-4,5):for j in range(-4,5):for e in L.trunks_of(i,j):for s in 2:
		var c=Vector2i(e.id.x+(e.id.z&1)*s,e.id.y+(e.id.z>>1)*s)
		var a=L.node(c.x,c.y)
		if a.size==0:continue
		n+=1
		var p:Vector2=e.pts[0 if s==0 else -1];var dir=p.direction_to(e.pts[1 if s==0 else -2])
		var last=null;var line="";var jump=0.
		for k in range(-14,15,2):
			var x=p+dir*k;var r=L.road_at(x)
			line+="%.2f/%.1f/%.0f%s "%[r[10],r[0],r[1],"*" if absf(Vector2(r[4],r[5]).dot(dir))<.97 else ""]
			if last!=null and absf(r[0])<2.:jump=maxf(jump,absf(r[10]-last))
			last=r[10]
		if jump>.35:
			bad+=1
			if bad<9:print("OUT ",e.id," rank ",e.rank," s",s," size ",a.size," tip ",L.tips_of(e)[s]," ",p," ",line)
	print("OUT bad ",bad," of ",n)
	quit()
