extends SceneTree
# How much he shakes on flat ground and on slopes: figures in texels of the picture (300 rows on 11.6 m).
const L=preload("res://world/land.gd")
const F=preload("res://life/figure.gd")
var g
func _init():go()
func drawn(p:Vector2)->float:
	var o=(p/2.).floor()
	var f=p/2.-o
	var a=L.y(o*2.);var d=L.y((o+Vector2.ONE)*2.)
	if f.x>f.y:
		var b=L.y((o+Vector2(1,0))*2.)
		return a+(b-a)*f.x+(d-b)*f.y
	var c=L.y((o+Vector2(0,1))*2.)
	return a+(c-a)*f.y+(d-c)*f.x
func steep(p:Vector2,dir:Vector2)->Array:
	var lo=9.;var hi=-9.
	for k in range(-2,34,2):
		var v=(L.y(p+dir*(k+1.))-L.y(p+dir*(k-1.)))/2.
		lo=minf(lo,v);hi=maxf(hi,v)
	return [lo,hi]
func rms(a):
	var s=0.
	for x in a:s+=x*x
	return sqrt(s/maxi(1,a.size()))
func go():
	load("res://life/folk.gd").share=0.;load("res://life/undead.gd").share=0.
	root.size=Vector2i(896,414)
	g=load("res://coast.tscn").instantiate();root.add_child(g)
	g.set_physics_process(false);g.set_process(false)
	await process_frame
	g.on_action("life")
	var w=g.walker
	var rng=RandomNumberGenerator.new();rng.seed=11
	var want={"duz":[-.03,.03],"hafif":[.08,.2],"dik":[.22,.45]}
	var base=w.hero.p
	for name in want:
		var spot=null
		for t in 60000:
			var p=base+Vector2(rng.randf_range(-3500,3500),rng.randf_range(-3500,3500))
			var dir=Vector2.from_angle(rng.randf()*TAU)
			var v=(L.y(p+dir*16.)-L.y(p))/16.
			if v<want[name][0] or v>want[name][1]:continue
			if L.dist(p)<25. or L.dist(p+dir*32.)<25. or absf(L.road_at(p)[9])<40.:continue
			var e=steep(p,dir)
			if e[0]<want[name][0]-.02 or e[1]>want[name][1]+.05:continue
			spot=[p,dir];break
		if spot==null:print(name," yer yok");continue
		for way in ["yokus yukari","yokus asagi","yandan"]:
			var dir=spot[1];var p=spot[0]
			if way=="yokus asagi":p+=dir*30.;dir=-dir
			if way=="yandan":dir=dir.orthogonal();p+=spot[1]*8.
			for quick in [false,true]:
				w.world_solids=[];w.blocks.clear();w.extra.clear();w.world=null
				w.hero.p=p;w.velocity=Vector2.ZERO;w.pose();w.face(dir)
				w.has_car=false
				g.view_on_foot(0.,true)
				var tx=11.6/300.
				var ys=[];var pace=[];var sink=[];var slip=[];var hover=[]
				var last=[null,null]
				var n=int(120*(6. if not quick else 4.))
				for i in n:
					w.gathered=w.hero.p;w.gathered_version=g.scene.version;w.blocks.clear()
					w.step(1./120.,g,dir.rotated(w.YAW),quick,1.)
					g.view_on_foot(1./120.)
					if i%2==1:
						w.hero.body.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
						w.motion.ground=w.under()
						w.motion.tick(1./60.)
						if i<150:continue
						var b=w.hero.body.position
						if i==301:print("FARK ",w.hero.body.get_global_transform_interpolated().origin-b," ",w.hero.body.is_physics_interpolated_and_enabled()," kar ",w.in_snow," lift ",w.lift)
						var d=b-g.camera.position
						ys.append(d.dot(g.camera.basis.y)/tx)
						pace.append(w.motion.speed)
						sink.append((b.y-drawn(w.hero.p))/tx)
						var least=INF
						for s in 2:
							var best=INF;var pt=null;var k=0
							for z in 2:
								var q=b+Basis(Vector3.UP,w.heading)*w.figure.place(F.FOOT_L+s,Vector3(-.1+.2*s,0,[.07,-.13][z]))
								var o=q.y-drawn(Vector2(q.x,q.z))
								if o<best:best=o;pt=q;k=z
							least=minf(least,best)
							if best<.012:
								if last[s]!=null and last[s][1]==k:slip.append((pt-last[s][0]).length()/tx)
								last[s]=[pt,k]
							else:last[s]=null
						hover.append(least/tx)
				var jerk=[];var dp=[]
				for i in range(2,ys.size()):jerk.append(ys[i]-2.*ys[i-1]+ys[i-2])
				for i in range(1,pace.size()):dp.append(pace[i]-pace[i-1])
				var lo=pace.min();var hi=pace.max()
				print("%-6s %-13s %-5s | ekranda titreme %.3f en cok %.2f | hiz %.2f-%.2f | zeminden sapma %.2f..%.2f | basan ayak: ort yukseklik sapmasi %.2f en cok %.2f, kayma/kare %.3f"%[name,way,"kosma" if quick else "yurume",rms(jerk),jerk.map(func(x):return absf(x)).max(),lo,hi,sink.min(),sink.max(),rms(hover),hover.map(func(x):return absf(x)).max(),rms(slip)])
	quit()
