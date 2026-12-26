extends SceneTree
# How deep the figure, as it is drawn, sinks into the car as it is drawn. The car is taken from its
# real mesh. KIND, HIZLAR, YANLAR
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
	g.set_physics_process(false);g.set_process(false);g.life.file="";g.on_action("life_new")
	var l=g.life
	g.climate.jump(4.45);l.time=4.45
	var p=Vector2.ZERO
	for i in 9000:
		var q=Vector2(sin(i*1.3),cos(i*2.1))*(1500.+i*1.7)
		var v=L.sample(q)
		if v[1]>90. and v[3]<.15 and v[4]<.05 and absf(v[7])>90. and L.slope(q).length()<.04:
			p=q;break
	g.scene.update(p,999.);g.scene.finish()
	g.walker.start(g,p);l.at=p
	var c=load("res://drive/mechanic.gd").blank(p+Vector2(3.,0.),0.)
	l.cars.list=[c];l.cars.fresh.clear()
	g.board_car(c)
	g.doorway.stop(g)
	var u=l.undead
	var kind=env.call("KIND","coupe")
	g.sim.make(kind);g.car.become(kind)
	field(g.car.body_of(kind).verts,g.sim.body)
	var laggy=LimpS.new().get_method_list().any(func(m):return m.name=="rows" and m.args.size()<4)
	var ms=0.;var steps=0;var all=0;var all_in=0;var all_deep=0.
	for v in env.call("HIZLAR","6,9,11,13,17,22").split_floats(","):
		var bad=0;var seen=0;var worst=0.;var what="";var sum=0.;var far=[];var high=0.;var by={}
		for side in env.call("YANLAR","-.85,-.4,0,.35,.8").split_floats(","):
			u.list.clear();u.bodies.clear();u.loose.clear();l.stains.clear();g.grime.clear()
			g.sim.reset(p,0.);g.sim.v=Vector2(0.,-v)
			var z=u.rise(p+Vector2(side,-7.),0,40+int(v)+int(side*20.))
			z.yaw=PI;z.aim=PI;z.clip="reach";z.hp=.9
			var from=z.p;var body=null
			for i in 700:
				var was=g.sim.p
				g.sim.p+=g.sim.v/120.
				if i>120:g.sim.v=g.sim.v.move_toward(Vector2.ZERO,8./120.)
				u.run_over()
				if body==null and not u.loose.is_empty():body=u.loose[0].limp
				var t=Time.get_ticks_usec()
				u.fall_on(1./120.)
				if body!=null and not body.rest_:ms+=Time.get_ticks_usec()-t;steps+=1
				if i%2==0:continue
				# A picture between this step and the one before.
				var f=.25+.5*float(i%4==1)
				var car=was.lerp(g.sim.p,f)
				var low=g.sim.stand()
				var into=PackedFloat32Array();var stand=u.stand_of(z)
				if body!=null:
					into.resize(204);stand=Transform3D(Basis.IDENTITY,Vector3(z.p.x,z.y,z.p.y))
					if laggy:body.rows(stand,into,0)
					else:body.rows(stand,into,0,(1.-f)/120.)
					high=maxf(high,body.hips().y-L.y(body.middle()))
				else:into=u.Husk.held(int(u.Husk.frame(z.clip,z.t,u.Husk.way(z.who,false)).x),0,0.)
				if Vector2(z.p-car).length()>5.:
					if body!=null and body.rest_:break
					continue
				for a in AT:
					var w=stand*(LimpS.row(into,a[0])*a[1])-Vector3(car.x,low,car.y)
					if body!=null and body.under:continue
					seen+=1
					var d=deep(w)
					if d>.03:
						bad+=1;sum+=d;by[a[0]]=by.get(a[0],0)+1
						if d>worst:worst=d;what="%d kemik yan %.2f an %.2f yer %s"%[a[0],side,body.age if body!=null else -1.,w.snappedf(.01)]
				if body!=null and body.rest_:break
			far.append(snappedf((body.middle() if body!=null else z.p).distance_to(from),.1))
		all+=seen;all_in+=bad;all_deep+=sum
		print("GIR %s v=%.0f icerde %%%.1f ort %.0f cm en derin %.0f cm (%s) yol %s yuk %.1f %s"%[kind,v,100.*bad/maxi(1,seen),100.*sum/maxi(1,bad),worst*100.,what,far,high,by])
	print("TOPLAM %s icerde %%%.2f ort %.1f cm  us/adim %.0f"%[kind,100.*all_in/all,100.*all_deep/maxi(1,all_in),ms/maxi(1,steps)])
	quit()
