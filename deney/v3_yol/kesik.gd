extends SceneTree
# Where the asphalt of a town ended with a cut before.
const L=preload("res://world/land.gd")
func _init():
	var n=0
	for i in range(-6,7):for j in range(-6,7):
		for e in L.trunks_of(i,j):
			for s in 2:
				var c=L.node(e.id.x+(e.id.z&1)*s,e.id.y+(e.id.z>>1)*s)
				if c.size!=3:continue
				var at:Vector2=e.pts[0 if s==0 else -1]
				for q in range(2,e.pts.size()-2):
					var k=q if s==0 else e.pts.size()-1-q
					if e.pts[k].distance_to(at)<112.:continue
					var u=(e.pts[k+1]-e.pts[k]).normalized()
					if absf(u.dot(Vector2.RIGHT.rotated(.55)))>.75 and L.sample(e.pts[k])[1]>20.:
						print("OUT kesik %d %.1f %.1f %d"%[n,e.pts[k].x,e.pts[k].y,e.rank]);n+=1
					break
	quit()
