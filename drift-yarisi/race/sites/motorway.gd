extends RefCounted
# Otoyol: yön levhaları, üst geçitler, dinlenme tesisi, tarlalar, rüzgâr türbinleri.
const Kit=preload("res://world/kit.gd")
const L=preload("res://world/land.gd")
const Flora=preload("res://world/flora.gd")

static func build(c):
	var rng=c.rng
	var track=c.track
	c.lamps(33.,1.,9.)
	# Köprüler ve levhalar düzlüklerde.
	var spots=[]
	var m=60.
	while m<track.last-50.:
		var calm=0.
		for k in 7:calm=maxf(calm,absf(track.bend_at(m+k*4.-12.)))
		if calm<.012 and (spots.is_empty() or m-spots[-1]>82.):spots.append(m)
		m+=6.
	services(c)
	for i in spots.size():
		# Doğu batı giden yolda levha yandan görünür: orada kenara, yüzü güneye konur.
		# Kendi köprüleri olan düğümde başka köprü araya sıkışmaz.
		if i%3==1 and track.bridges.is_empty():bridge(c,spots[i])
		elif absf(track.heading(spots[i]).x)>.75:roadside(c,spots[i],i)
		else:signs(c,spots[i],i)
	var n=[0]
	c.pack([[12.,12.]],5.,34.,.2,func(q,room):
		if room<20. or n[0]>=9 or not c.apart("mill",q.get_center(),55.):return false
		n[0]+=1
		turbine(c,L.xyz(q.get_center(),-.2),minf(room*.72,20.),n[0])
		return true,26.)
	var farms=[0]
	c.pack([[20.,14.]],5.,22.,.2,func(q,room):
		if room<7. or farms[0]>=9 or not c.apart("farm",q.get_center(),60.):return false
		farms[0]+=1
		var o=L.xyz(q.get_center(),-.1)
		var b=c.at(q.get_center())
		Kit.hut(b,o+Vector3(-4.,0.,0.),Basis.IDENTITY,Vector3(9.,3.2,6.),Color("a5402f"),Color("5b5f63"),rng)
		Kit.hut(b,o+Vector3(6.,0.,-1.),Basis.IDENTITY,Vector3(5.6,2.8,5.),Color("dcd2bc"),Color("8a4f3c"),rng)
		if room>9.:Kit.tank(b,o+Vector3(1.6,0.,-3.),1.5,7.,Color("c9c6bb"))
		return true,24.)
	# Balyalı tarlalar.
	c.pack([[34.,24.],[24.,18.]],4.,6.,.4,func(q,_room):
		var b=c.at(q.get_center())
		var had=b.tag
		b.tag=Vector2(0.,.2)
		var crop=[Color("bf9f55"),Color("9c9048"),Color("7f8a45"),Color("8a6f48")][rng.randi()%4]
		var nx=int(q.size.x/4.)
		var nz=int(q.size.y/.75)
		for r in nz:
			for k in nx:
				var a=[]
				for o in [Vector2(k,r),Vector2(k+1,r),Vector2(k+1,r+1),Vector2(k,r+1)]:a.append(L.xyz(q.position+q.size*Vector2(o.x/nx,o.y/nz),.16 if int(o.y)%2==0 else .02))
				b.quad(a[0],a[1],a[2],a[3],crop*rng.randf_range(.93,1.05))
		b.tag=had
		for i in 5:
			var p=q.position+q.size*Vector2(rng.randf_range(.08,.92),rng.randf_range(.1,.9))
			var o=L.xyz(p,.7)
			var x=Vector3(cos(i*2.),0.,sin(i*2.))
			b.rod(o-x*.65,o+x*.65,.72,Color("d2ae5c"),10)
		return true)
	c.sponsors(170.,2.1,true,2.2,1.6)

# Yolun üstünde mavi yön levhaları.
static func signs(c,m:float,i:int):
	var track=c.track
	var t=c.spot(m,0.)
	var w=track.wall_at(m)+1.
	var q=Vector2(t.origin.x,t.origin.z)
	var b=c.at(q)
	var o=t.origin
	for s in [-1.,1.]:
		b.rod(o+t.basis.z*s*w,o+t.basis.z*s*w+Vector3.UP*6.6,.2,Color("8d959c"),7)
		c.busy.append([track.place(m,s*w),1.6])
	Kit.lattice(b,o-t.basis.z*w+Vector3.UP*6.4,o+t.basis.z*w+Vector3.UP*6.4,.7,Color("8d959c"))
	# Yüzü gelen arabalara; yukarıdan okunsun diye arkaya yatık.
	var turn=Basis(t.basis.z,Vector3.UP,-t.basis.x)
	if turn.z.z<0.:turn=turn*Basis(Vector3.UP,PI)
	var tip=turn*Basis(Vector3.RIGHT,-.45)
	var names=NAMES[i%3]
	for k in 2:
		var p=o+turn.x*(-w*.46+k*w*.92)+Vector3.UP*6.7+tip.z*.5
		b.box(p,Vector3(w*.84,2.5,.12),Color("1d5b8f") if k==0 else Color("2a7350"),tip)
		b.box(p+tip.z*.02,Vector3(w*.84-.24,2.26,.12),Color("e9e4d8"),tip)
		b.box(p+tip.z*.04,Vector3(w*.84-.4,2.1,.12),Color("1d5b8f") if k==0 else Color("2a7350"),tip)
		var size=minf(1.05,(w*.84-1.)/Kit.width(names[k],1.))
		Kit.words(b,names[k],p+tip*Vector3(0.,.3,.12),size,Color("f4f1e6"),tip)
		for x in 3:b.box(p+tip*Vector3((x-1)*w*.25,-.72,.12),Vector3(.16,.5,.04),Color("f4f1e6"),tip)

const NAMES:=[["MIDLAND N","THORNWICK"],["EXIT 14","WESTBRIDGE"],["ASHFORD","A 7 WEST"]]
static func roadside(c,m:float,i:int):
	var track=c.track
	var s=1. if track.heading(m).x>0. else -1.
	var p=track.place(m,-s*(track.wall_at(m)+2.4))
	# Yol çapraz gidiyorsa levhanın köşeleri de duvarın dışında kalsın.
	for k in 12:
		if minf(track.beyond(p-Vector2(6.3,0.)),track.beyond(p+Vector2(6.3,0.)))>.6:break
		p-=Vector2(-track.heading(m).y,track.heading(m).x)*s*.7
	if not c.empty(p,6.):return
	var o=L.xyz(p)
	var b=c.at(p)
	var tip=Basis(Vector3.RIGHT,-.45)
	for x in [-4.6,4.6]:b.rod(o+Vector3(x,0.,-.3),o+Vector3(x,3.6,-.6),.16,Color("8d959c"),6)
	var n=o+Vector3.UP*3.
	var col=Color("1d5b8f") if i%2==0 else Color("2a7350")
	b.box(n,Vector3(12.4,4.2,.12),Color("e9e4d8"),tip)
	b.box(n+tip.z*.03,Vector3(12.,3.8,.12),col,tip)
	Kit.words(b,NAMES[i%3][0],n+tip*Vector3(-.6,.95,.12),minf(1.25,9.6/Kit.width(NAMES[i%3][0],1.)),Color("f4f1e6"),tip)
	Kit.words(b,NAMES[i%3][1],n+tip*Vector3(-.6,-.85,.12),minf(1.25,9.6/Kit.width(NAMES[i%3][1],1.)),Color("f4f1e6"),tip)
	c.busy.append([p,7.])

# Üst geçit: altından geçilir; arabanın çevresinde kendiliğinden açılır.
static func bridge(c,m:float):
	var track=c.track
	var rng=c.rng
	var t=c.spot(m,0.)
	var w=track.wall_at(m)+1.2
	var o=t.origin
	var x=t.basis.x
	var z=t.basis.z
	var grey=Color("a9a59c")
	var b=c.at(Vector2(o.x,o.z))
	var y=6.2
	b.box(o+Vector3.UP*y,Vector3(8.,.8,w*2.+1.),grey,t.basis)
	b.box(o+Vector3.UP*(y+.42),Vector3(6.6,.06,w*2.+1.),Color("4a4d54"),t.basis)
	for k in 7:b.box(o+Vector3.UP*(y+.46)+z*(-w+w*2.*(k+.5)/7.),Vector3(.16,.04,1.6),Color("d8d3c4"),t.basis)
	for s in [-1.,1.]:
		b.box(o+x*s*3.8+Vector3.UP*(y+.8),Vector3(.3,.9,w*2.+1.),Color("c4c0b6"),t.basis)
		b.box(o+z*s*w+Vector3.UP*y*.5,Vector3(6.,y,.9),grey*.94,t.basis)
		c.busy.append([track.place(m,s*w),5.])
		# Rampalar iki yana iner.
		var run=17.
		var a=o+z*s*(w+.5)
		var e=a+z*s*run
		var foot=Vector2(e.x,e.z)
		if track.beyond(foot)>5. and track.beyond(foot.lerp(Vector2(a.x,a.z),.5))>3.:
			var side=x*4.
			var top=Vector3.UP*(y+.4)
			var low=Vector3(e.x,L.y(foot)+.05,e.z)
			b.quad(a-side+top,a+side+top,low+side,low-side,Color("4a4d54"))
			for h in [-1.,1.]:
				b.tri(a+side*h+top,a+side*h-Vector3.UP*.4,low+side*h,Color("6f7a4c"))
				var u=a+side*h*.95+top+Vector3.UP*.4
				b.quad(u,low+side*h*.95+Vector3.UP*.7,low+side*h*.95,u-Vector3.UP*.8,Color("c4c0b6"))
			for d in [6.,13.]:c.busy.append([Vector2(a.x,a.z)+Vector2(z.x,z.z)*s*d,6.])
	Kit.truck(b,o+Vector3.UP*(y+.45)+x*1.5,Basis(z,Vector3.UP,-x),Color("d8d3c4"),Kit.MAKERS[rng.randi()%6][1])

static func turbine(c,o:Vector3,high:float,i:int):
	var b=c.at(Vector2(o.x,o.z))
	var white=Color("e6e4dc")
	b.rod(o,o+Vector3.UP*high,.75,white,9,.36)
	b.box(o+Vector3(0.,high+.2,-.4),Vector3(1.1,1.1,2.8),white)
	Kit.glow(b,o+Vector3(0.,high+.9,-1.),Vector3(.3,.3,.3),Color("ff4632"),Basis.IDENTITY,.6)
	var hub=Node3D.new()
	hub.position=o+Vector3(0.,high+.2,1.3)
	hub.rotation.x=-.22
	c.add_child(hub)
	hub.rotate_object_local(Vector3.BACK,i*.8)
	var w=c.batch()
	w.rod(Vector3(0,0,-.4),Vector3(0,0,.5),.5,white,8,.2)
	for k in 3:
		var t=Basis(Vector3.BACK,TAU*k/3.)
		var r=high*.36
		w.quad(t*Vector3(-.3,.4,0.),t*Vector3(.5,.4,.1),t*Vector3(.12,r,.05),t*Vector3(-.1,r,0.),white)
		w.box(t*Vector3(.02,r*.94,.03),Vector3(.3,r*.1,.06),Color("d9542f"),t)
	w.put(hub,c.objects)
	c.spinners.append([hub,1.1+.12*i])

static func services(c):
	var done=[0]
	c.pack([[44.,22.]],3.6,3.,.5,func(q,room):
		if done[0]>=3 or room<6.8 or c.track.beyond(q.get_center())>19. or not c.apart("stop",q.get_center(),150.):return false
		done[0]+=1
		stop(c,q)
		return true)

static func stop(c,q:Rect2):
	var rng=c.rng
	var p=q.get_center()
	var o=c.pad(q)
	var b=c.at(p)
	b.box(o-Vector3.UP*.9,Vector3(44.,2.,22.),Color("4f525a"))
	o+=Vector3.UP*.1
	var h=o+Vector3(-12.,0.,-6.4)
	Kit.block(b,h,Vector3(18.,4.6,8.),Color("cfc6b4"),Kit.SHOPS,rng,Basis.IDENTITY,Color("6d7278"))
	Kit.board(b,h+Vector3(0.,4.6,2.),["DINER 24",Color("b8322a"),Color("fff0c8")],1.9,Basis.IDENTITY,.5,.5,true)
	var g=o+Vector3(9.,0.,-3.)
	for x in [-1.,1.]:
		for z in [-1.,1.]:b.rod(g+Vector3(x*6.,0.,z*2.6),g+Vector3(x*6.,4.8,z*2.6),.18,Color("e8e4da"),6)
	b.box(g+Vector3.UP*5.,Vector3(17.,.6,9.),Color("e8e4da"))
	b.box(g+Vector3.UP*5.,Vector3(17.2,.26,9.2),Color("1f7f86"))
	for x in 3:
		b.box(g+Vector3((x-1)*4.6,.8,0.),Vector3(.8,1.7,.7),Color("1f7f86"))
		Kit.glow(b,g+Vector3((x-1)*4.6,1.3,.38),Vector3(.56,.4,.04),Color("eafcff"),Basis.IDENTITY,.8)
		Kit.glow(b,g+Vector3((x-1)*4.6,4.66,2.),Vector3(2.4,.08,.6),Color("fff6dc"),Basis.IDENTITY,.7)
	c.light(g+Vector3(0.,4.,3.))
	c.light(h+Vector3(0.,3.2,6.))
	for i in 9:
		if rng.randf()<.75:Kit.car(b,o+Vector3(-20.+i*3.,0.,2.2),Basis(Vector3.UP,PI*.5),Kit.COATS[rng.randi()%Kit.COATS.size()],rng)
		b.box(o+Vector3(-21.5+i*3.,.03,2.2),Vector3(.14,.04,5.),Color("d8d3c4"))
	for i in 3:
		var m=Kit.MAKERS[rng.randi()%Kit.MAKERS.size()]
		Kit.truck(b,o+Vector3(-14.+i*13.4,0.,8.2),Basis.IDENTITY,m[2],m[1],m)
