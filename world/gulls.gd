extends Node3D
const L=preload("res://world/land.gd")
const Batch=preload("res://world/batch.gd")
var flock=[]
var time=0.
func build(mat):
	var rng=RandomNumberGenerator.new()
	rng.seed=876
	for x in [-149,-104,-69,-34,-12,4,25,47,76,104,134,167]:
		for j in rng.randi_range(2,5):
			var h=Node3D.new()
			add_child(h)
			var q=Vector2(x+rng.randf_range(-6,6),0)
			q.y=L.shore(q.x)+rng.randf_range(.6,5.)
			h.position=L.xyz(q,.17)
			h.rotation.y=rng.randf_range(0.,TAU)
			var body=Batch.new()
			body.rod(Vector3(0,0,.29),Vector3(0,.05,-.21),.041,Color.WHITE,7,.098)
			body.rod(Vector3(0,.05,-.21),Vector3(0,.046,-.36),.052,Color("e79838"),5,.008)
			body.put(h,mat)
			var wings=[]
			for s in [-1,1]:
				var b=Batch.new()
				b.quad(Vector3(0,0,-.14),Vector3(s*.46,.1,-.12),Vector3(s*.49,.12,.051),Vector3(0,0,.14),Color.WHITE)
				b.tri(Vector3(s*.46,.1,-.12),Vector3(s*.78,0,.205),Vector3(s*.49,.12,.051),Color("433d39"))
				wings.append(b.put(h,mat))
			flock.append([h,wings,q,-1.,rng.randf_range(0.,6.)])

func tick(dt:float,p:Vector2):
	time+=dt
	for g in flock:
		var bird=g[0]
		if g[3]<0:
			if p.distance_squared_to(g[2])>85.:continue
			g[3]=0.
			bird.rotation.y=-(g[2]-p).angle()-PI*.5
		g[3]+=dt
		var t=g[3]
		bird.rotation.y+=dt*.46
		bird.position-=bird.basis.z*dt*6.
		bird.position.y=L.y(g[2])+.17+4.5*(1.-exp(-t*.88))+.16*sin(time*4.)
		for i in 2:g[1][i].rotation.z=(i*2-1)*(.63*sin(t*15.+g[4])+.1)
		if t>10 and p.distance_to(g[2])>32:
			bird.position=L.xyz(g[2],.17)
			g[3]=-1.
