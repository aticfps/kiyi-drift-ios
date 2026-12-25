extends SceneTree
# Every reaction on a person, frame by frame: how far feet on the ground slide, the biggest jump of a joint, where it ends.
const F=preload("res://life/figure.gd")
const H=preload("res://life/hurts.gd")
const Husk=preload("res://life/husk.gd")
const M=preload("res://life/motion.gd")
func _init():
	var t0=Time.get_ticks_usec()
	Husk.make()
	print("OUT film ms ",(Time.get_ticks_usec()-t0)/1000," rows ",Husk.long_*Husk.WAYS)
	var n=Node3D.new();root.add_child(n)
	var f=F.new();f.build(n,{})
	var m=M.new(f)
	for name in H.ALL:
		var o=[]
		for s in [1.,-1.]:
			var p=Vector2.ZERO
			var was=[];var last=[];var slid=0.;var on=0.;var jump=0.;var low=9.
			var dt=1./60.
			var t=0.
			while t<=H.ALL[name][0]+.05:
				var q=F.stand()
				q[F.WIDE_L]=.05;q[F.WIDE_R]=.05;q[F.KNEE_L]=.07;q[F.KNEE_R]=.07
				H.put(q,name,s,t)
				f.settle(q)
				var now=[]
				for side in 2:
					for z in [.07,-.13]:
						var a=f.place(F.FOOT_L+side,Vector3(-.1+.2*side,0.,z))
						now.append(Vector3(a.x+p.x,a.y,a.z+p.y))
				if was.size():
					var best=9.
					for k in 4:
						if now[k].y<.012 and was[k].y<.012:best=minf(best,Vector2(now[k].x-was[k].x,now[k].z-was[k].z).length())
					if best<9.:slid+=best
				for b in F.BONES:
					if last.size():jump=maxf(jump,(f.at[b]-last[b]).length()/dt)
				last=f.at.duplicate()
				was=now
				low=minf(low,f.at[F.HIP].y)
				p+=H.travel(name,s,t)*dt
				t+=dt
			o.append("gitti %.2f m kaydi %.0f cm hiz %.1f kalca %.2f"%[p.length(),slid*100.,jump,low])
		print("OUT ",name," | ",o[0]," | ",o[1])
	quit()
