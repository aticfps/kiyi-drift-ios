extends Node3D
const L=preload("res://world/land.gd")
const Batch=preload("res://world/batch.gd")
var flock=[]
var time=0.
# A pool of gulls. When the car comes near a beach, a few settle on the sand ahead
# and take off as it approaches.
var rng=RandomNumberGenerator.new()
var look:=0.
func build(mat):
	rng.seed=876
	for i in 12:
		var h=Node3D.new()
		add_child(h)
		h.hide()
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
		flock.append([h,wings,Vector2.ZERO,-2.,rng.randf_range(0.,6.)])

# Every few seconds, idle birds land on sand near the car.
func settle(p:Vector2):
	look-=1.
	if look>0.:return
	look=240.
	if L.shore_distance(p)>60.:return
	for g in flock:
		if g[3]!=-2.:continue
		for k in 12:
			var q=p+Vector2.from_angle(rng.randf_range(0.,TAU))*rng.randf_range(14.,28.)
			var d=L.shore_distance(q)
			if d>.6 and d<6. and L.snow(q,0.)<.2:
				g[2]=q
				g[3]=-1.
				g[0].position=L.xyz(q,.17)
				g[0].rotation.y=rng.randf_range(0.,TAU)
				g[0].show()
				break
		if rng.randf()<.45:break

func tick(dt:float,p:Vector2):
	time+=dt
	settle(p)
	for g in flock:
		var bird=g[0]
		if g[3]==-2.:continue
		if g[3]<0:
			if p.distance_to(g[2])>70.:
				bird.hide()
				g[3]=-2.
				continue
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
			bird.hide()
			g[3]=-2.
