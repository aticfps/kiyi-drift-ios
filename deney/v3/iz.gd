extends SceneTree
# One stride across and along a plane slope: goal, hip, and how far each stance foot is off.
func _initialize():go.call_deferred()
func go():
	await process_frame
	var F=load("res://life/figure.gd");var M=load("res://life/motion.gd")
	var n=Node3D.new();root.add_child(n);var f=F.new();f.build(n,{});var m=M.new(f)
	for c in [Vector2(0,-.2),Vector2(.2,0),Vector2(-.3,0),Vector2(0,.3),Vector2(0,-.4)]:
		m.ground=func(p:Vector2)->float:return p.dot(c)
		for v in [1.4,5.2]:
			n.position=Vector3.ZERO;m.speed=v;m.snap()
			var off=[];var slip=[];var hip=[];var last=[null,null];var dr=[]
			for i in 300:
				m.travel(v,1/60.);n.position.z-=v/60.;n.position.y=m.ground.call(Vector2(0,n.position.z));m.tick(1/60.)
				if i<100:continue
				var least=INF
				for s in 2:
					var b=INF;var pt;var k
					for z in 2:
						var q=n.position+f.place(F.FOOT_L+s,Vector3(-.1+.2*s,0,[.07,-.13][z]))
						var o=q.y-m.ground.call(Vector2(q.x,q.z))
						if o<b:b=o;pt=q;k=z
					least=minf(least,b)
					if b<.012:
						if last[s]!=null and last[s][1]==k:slip.append((pt-last[s][0]).length())
						last[s]=[pt,k]
					else:last[s]=null
				off.append(least);hip.append(f.at[0].y);dr.append(m.drop)
			var j=0.
			for i in range(2,hip.size()):j=maxf(j,absf(hip[i]-2*hip[i-1]+hip[i-2]))
			print("egim ",c," v ",v," bosluk %.3f..%.3f kayma %.4f (hiz/kare %.3f) kalca jerk %.4f %.3f..%.3f drop %.3f..%.3f"%[off.min(),off.max(),slip.reduce(func(a,b):return a+b,0.)/maxi(1,slip.size()),v/60.,j,hip.min(),hip.max(),dr.min(),dr.max()])
	quit()
