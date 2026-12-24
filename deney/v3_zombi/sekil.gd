extends SceneTree
# Numbers of a fall as points, for a picture from the side.
const F=preload("res://life/figure.gd")
func _init():
	var d=FileAccess.open(OS.get_environment("GIR"),FileAccess.READ).get_var()
	var o={}
	for n in d:
		var all=[]
		for fr in d[n].frames:
			var at=[];at.resize(13)
			at[0]=fr[1]
			for b in range(1,13):at[b]=at[F.PARENT[b]]+Basis(fr[0][F.PARENT[b]])*(F.JOINT[b]-F.JOINT[F.PARENT[b]])
			var pts=[]
			for b in 13:pts.append([at[b].x,at[b].y,at[b].z])
			for e in [[2,Vector3(0,1.72,-.01)],[5,Vector3(-.222,.74,-.03)],[6,Vector3(.222,.74,-.03)],[11,Vector3(-.1,.02,-.13)],[12,Vector3(.1,.02,-.13)]]:
				var v=at[e[0]]+Basis(fr[0][e[0]])*(e[1]-F.JOINT[e[0]])
				pts.append([v.x,v.y,v.z])
			all.append(pts)
		o[n]=all
	var f=FileAccess.open(OS.get_environment("GIR")+".json",FileAccess.WRITE);f.store_string(JSON.stringify(o));f.close()
	quit()
