extends SceneTree
# The car drives through some of the dead; the camera goes along or stands. DIZIN, HALLER
const L=preload("res://world/land.gd")
const F=preload("res://life/figure.gd")
const LimpS=preload("res://life/limp.gd")
const C:=.05
const AT:=[[F.HEAD,Vector3(0,1.62,0)],[F.HEAD,Vector3(0,1.72,.02)],[F.CHEST,Vector3(0,1.4,0)],[F.CHEST,Vector3(0,1.25,0)],[F.WAIST,Vector3(0,1.08,0)],[F.HIP,Vector3(0,.95,0)],
	[F.ARM_L,Vector3(-.195,1.29,.01)],[F.ARM_R,Vector3(.195,1.29,.01)],[F.FORE_L,Vector3(-.21,1.1,.0)],[F.FORE_R,Vector3(.21,1.1,.0)],[F.FORE_L,Vector3(-.22,.96,0)],[F.FORE_R,Vector3(.22,.96,0)],[F.HAND_L,Vector3(-.23,.82,0)],[F.HAND_R,Vector3(.23,.82,0)],
	[F.THIGH_L,Vector3(-.09,.8,0)],[F.THIGH_R,Vector3(.09,.8,0)],[F.THIGH_L,Vector3(-.093,.62,0)],[F.THIGH_R,Vector3(.093,.62,0)],[F.SHIN_L,Vector3(-.097,.4,0)],[F.SHIN_R,Vector3(.097,.4,0)],[F.SHIN_L,Vector3(-.1,.22,0)],[F.SHIN_R,Vector3(.1,.22,0)],[F.FOOT_L,Vector3(-.1,.06,0)],[F.FOOT_R,Vector3(.1,.06,0)]]
var top:PackedFloat32Array
var W:int
var H:int
func field(v:PackedVector3Array,half:Vector2):
	W=int(ceil((half.x+.3)*2./C));H=int(ceil((half.y+.3)*2./C))
	top=PackedFloat32Array();top.resize(W*H);top.fill(-9.)
	for t in range(0,v.size(),3):
		var a=v[t];var b=v[t+1];var c=v[t+2]
		# No mirrors.
		if maxf(absf(a.x),maxf(absf(b.x),absf(c.x)))>half.x+.03:continue
		var A=Vector2(a.x,a.z);var B=Vector2(b.x,b.z);var D=Vector2(c.x,c.z)
		var area=(B-A).cross(D-A)
		if absf(area)<1e-7:continue
		var x0=int((minf(A.x,minf(B.x,D.x)))/C+W*.5);var x1=int((maxf(A.x,maxf(B.x,D.x)))/C+W*.5)
		var z0=int((minf(A.y,minf(B.y,D.y)))/C+H*.5);var z1=int((maxf(A.y,maxf(B.y,D.y)))/C+H*.5)
		for i in range(maxi(0,x0),mini(W-1,x1)+1):for j in range(maxi(0,z0),mini(H-1,z1)+1):
			var q=Vector2((i+.5-W*.5)*C,(j+.5-H*.5)*C)
			var u=(B-A).cross(q-A)/area;var w=(q-A).cross(D-A)/area
			if u<0. or w<0. or u+w>1.:continue
			top[i+j*W]=maxf(top[i+j*W],a.y*(1.-u-w)+c.y*u+b.y*w)
func deep(q:Vector3)->float:
	var i=int(floor(q.x/C+W*.5));var j=int(floor(q.z/C+H*.5))
	if i<0 or j<0 or i>=W or j>=H or q.y<.36:return 0.
	var d=top[i+j*W]-q.y
	if d<=0.:return 0.
	var r=mini(8,int(ceil(d/C)))
	for x in range(-r,r+1):for z in range(-r,r+1):
		var m=i+x;var n=j+z
		if m<0 or n<0 or m>=W or n>=H or top[m+n*W]<q.y:d=minf(d,Vector2(x,z).length()*C)
	return d
func _init():go()
func go():
	var env=func(k,d):return OS.get_environment(k) if OS.has_environment(k) else d
	var g=load("res://coast.tscn").instantiate();root.add_child(g)
	for k in 4:await process_frame
	g.opening.end()
	g.set_physics_process(false);g.life.file="";g.on_action("life_new")
	var l=g.life
	g.climate.jump(4.45);l.time=4.45
	var p=Vector2.ZERO
	for i in 9000:
		var q=Vector2(sin(i*1.3),cos(i*2.1))*(1500.+i*1.7)
		var v=L.sample(q)
		if v[1]>90. and v[3]<.15 and v[4]<.05 and absf(v[7])>90. and L.slope(q).length()<.04:
			p=q;break
	g.scene.update(p,999.);g.scene.finish()
	g.walker.start(g,p);l.at=p;g.hud.hide()
	var out=OS.get_environment("DIZIN")
	var u=l.undead
	var h=0
	# kind:speed:way in degrees:who (n standing in a row, c crowd, w walks across):wide:frames:brakes at
	for one in env.call("HALLER","coupe:11:-60:1:7.5:110:40").split(","):
		var a=one.split(":")
		var v=float(a[1]);var yaw=deg_to_rad(float(a[2]));var wide=float(a[4])
		pass
		if l.driving():g.change_seat(false)
		g.doorway.stop(g)
		g.set_physics_process(false)
		var way=Vector2.UP.rotated(yaw)
		var from=p-way*(v*.8+4.)
		var c=load("res://drive/mechanic.gd").blank(from,yaw)
		c.kind=a[0]
		l.cars.list=[c];l.cars.fresh.clear()
		u.list.clear();u.bodies.clear()
		if "loose" in u:u.loose.clear();l.stains.clear();g.grime.clear()
		g.hud.hide()
		g.walker.hero.p=from+way.orthogonal()*2.
		g.board_car(c);g.doorway.stop(g)
		g.sim.p=from;g.sim.v=way*v;g.sim.power=1.;c.on=true
		g.aim=L.xyz(p,.75);g.scene.update(p,60.);g.scene.finish()
		u.dice.seed=7+h
		for k in int(a[3]):
			var off=way.orthogonal()*([.35,-.55,.1,-.8,.7,0.,.5,-.3][k%8])+way*(k*1.9 if int(a[3])<4 else k*.8)
			var z=u.rise(p+off,[0,0,1,0,2][k%5],int(env.call("KIM","40"))+k)
			z.yaw=yaw+PI+[0.,.9,-1.2,2.8,.3][k%5];z.aim=z.yaw;z.clip="reach" if k%2==0 else "drag"
			z.mood="idle";z.wait=99.
		g.set_physics_process(true)
		var n=0;var all=0;var bad=0
		top=PackedFloat32Array()
		var stop=int(a[6])
		var centre=p
		for i in int(a[5]):
			if i>=stop:g.sim.v=g.sim.v.move_toward(Vector2.ZERO,7./30.)
			elif g.sim.v.length()<v:g.sim.v=way*v
			g.pixel.material.set_shader_parameter("lines",300.*wide/11.6)
			await process_frame
			if env.call("TAKIP","1")=="1":centre=centre.lerp(g.sim.p+way*1.,.12) if i>8 else p-way*1.
			g.camera.size=wide;g.aim=L.xyz(centre,.75);g.camera.position=g.aim+g.camera.basis.z*g.back;g.jump_camera();g.place_camera(1.)
			if top.is_empty():field(g.car.body_of(a[0]).verts,g.sim.body)
			u.draw(0.)
			var car=g.car.body.get_global_transform_interpolated().affine_inverse()
			for z in u.loose:
				if not z.has("limp") or z.limp.under:continue
				var row=u.limp_rows.slice(z.slot*204,(z.slot+1)*204)
				var stand=Transform3D(Basis.IDENTITY,Vector3(z.p.x,z.y,z.p.y))
				var most=0.;var what=[]
				for t in AT:
					var d=deep(car*(stand*(LimpS.row(row,t[0])*t[1])))
					all+=1
					if d>.03:what.append("%d:%.0f"%[t[0],d*100.]);most=maxf(most,d);bad+=1
				# And the points themselves, which carry it.
				var raw=0.
				var fr=u.car_now()
				for k in z.limp.N:raw=maxf(raw,LimpS.out_of(fr.shell,fr.frame.affine_inverse()*(z.limp.base+z.limp.p[k]),0.).length())
				if most>0.:print("KARE %d v %.0f an %.2f kesir %.2f nokta %.0f cm  %s"%[n,g.sim.v.length(),z.limp.age,Engine.get_physics_interpolation_fraction(),raw*100.,what])
			n+=1
		print("TOPLAM ",one," icerde %",snappedf(100.*bad/maxi(1,all),.01))
		print("OUT ",one," olu ",u.bodies.size()," diri ",u.list.size())
		h+=1
	quit()
