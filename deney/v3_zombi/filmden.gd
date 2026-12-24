extends SceneTree
# Each fall and rise as it stands in the film, for the picture from the side.
const F=preload("res://life/figure.gd")
const H=preload("res://life/husk.gd")
func _init():
	H.make()
	var im=H.film.get_image();var o={}
	for e in [["rise",0],["rise",3],["rise_back",1],["front",0],["run",3]]:
		var all=[]
		for i in 43:
			var t=i/42.;var r=int(H.frame(e[0],t,e[1]).x) if i<42 else int(H.frame(e[0],1.,e[1]).y)
			var g=H.gone[r];var pts=[]
			var pl=func(b,p):
				var v=[]
				for k in 3:
					var c=im.get_pixel(b*3+k,r);v.append(c.r*p.x+c.g*p.y+c.b*p.z+c.a)
				return [v[0]+g.x,v[1],v[2]+g.y]
			for b in 13:pts.append(pl.call(b,F.JOINT[b]))
			for q in [[2,Vector3(0,1.72,-.01)],[5,Vector3(-.222,.74,-.03)],[6,Vector3(.222,.74,-.03)],[11,Vector3(-.1,.02,-.13)],[12,Vector3(.1,.02,-.13)]]:pts.append(pl.call(q[0],q[1]))
			all.append(pts)
		o[e[0]+str(e[1])]=all
	print("OUT satir ",im.get_height()," drift ",H.drift("rise",1.,0)," ",H.drift("rise",1.,3)," ",H.drift("rise_back",1.,1))
	var f=FileAccess.open("/tmp/claude-0/s/988608902158/scratchpad/v6/dusus/f.json",FileAccess.WRITE);f.store_string(JSON.stringify(o));f.close();quit()
