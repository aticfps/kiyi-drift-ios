extends SceneTree
# Where the time of one body goes, a single process. 
const L=preload("res://world/land.gd")
const Limp=preload("res://life/limp.gd")
const Makes=preload("res://drive/makes.gd")
const Husk=preload("res://life/husk.gd")
func _init():
	Husk.make()
	var shell=Limp.shell_of(Makes.KINDS.van.rings)
	var p=Vector2(2000,300)
	var tot=0.;var n=0;var air=0.;var m=0;var most=0.;var rowt=0.
	for run in 40:
		var b=Limp.new()
		var row=Husk.held(int(Husk.frame("reach",.3,0).x),0,0.)
		b.begin(row,Transform3D(Basis(Vector3.UP,PI),L.xyz(p,0.)),1.,1.,Vector3.ZERO)
		var v=6.+run*.4;var c=p+Vector2(run%5*.3-.6,3.1)
		var into=PackedFloat32Array();into.resize(204)
		for i in 500:
			c.y-=v/120.
			if i>40:v=maxf(0.,v-8./120.)
			var low=L.y(c)
			var car={"p":c,"yaw":0.,"v":Vector2(0,-v),"half":Vector2(1.04,2.72),"low":low,"shell":shell,"box":AABB(Vector3(-1.04,0.,-2.72),Vector3(2.08,2.2,5.44)).grow(.2),"frame":Transform3D(Basis.IDENTITY,Vector3(c.x,low,c.y))}
			var t=Time.get_ticks_usec()
			b.step(1./120.,car,Callable())
			t=Time.get_ticks_usec()-t
			if b.rest_:break
			if b.on_car:tot+=t;n+=1;most=maxf(most,t)
			else:air+=t;m+=1
			t=Time.get_ticks_usec();b.rows(Transform3D(Basis.IDENTITY,b.base),into,0);rowt+=Time.get_ticks_usec()-t
	print("SURE arabada %.0f us (%d adim, en cok %.0f)  baska %.0f us (%d)  cizim %.0f us"%[tot/n,n,most,air/m,m,rowt/(n+m)])
	quit()
