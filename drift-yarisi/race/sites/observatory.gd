extends RefCounted
# Dağ başında gözlemevi: yarığı açık dev kubbeler, içinden görünen teleskoplar, gökyüzüne uzanan
# lazer, radyo çanakları, hava istasyonu, ziyaretçi evi, karlı kayalar.
const Kit=preload("res://world/kit.gd")
const L=preload("res://world/land.gd")
const Mountain=preload("res://race/sites/mountain.gd")
const Resort=preload("res://race/sites/resort.gd")
const Cosmos=preload("res://race/sites/cosmos.gd")
const WHITE:=Color("e8ebee")
const SILVER:=Color("b4bec8")
const STONE:=Color("85817a")
const LASER:=Color("ffb03f")

static func build(c):
	var rng=c.rng
	var track=c.track
	Mountain.faces(c,Color("cfd9e2"))
	c.beside([19.,18.],3,2.8,func(q,room,k):
		if room<11. or Resort.rise(q)>5.:return false
		dome(c,q,minf(room,17.),7.4,k)
		return true,.2,61)
	c.beside([13.,12.],7,2.6,func(q,room,k):
		if room<7. or Resort.rise(q)>5.:return false
		dome(c,q,minf(room,10.5),4.6,k+3)
		return true,.6,31)
	c.beside([13.,13.],6,2.6,func(q,room,_k):
		if room<9. or Resort.rise(q)>4.4:return false
		base(c,q)
		Cosmos.dish(c,q,minf(room*.62,6.4))
		return true,.85,31)
	c.beside([17.,12.],2,2.6,func(q,room,k):
		if room<7. or Resort.rise(q)>4.:return false
		if k==0:centre(c,q,minf(room,9.))
		else:array(c,q)
		return true,.4,41)
	c.beside([9.,8.],9,2.4,func(q,room,k):
		if room<4.4 or Resort.rise(q)>3.6:return false
		match k%3:
			0:weather(c,q,minf(room,8.))
			1:hut(c,q,k)
			_:scopes(c,q)
		return true,.1)
	var n=[0]
	c.pack([[17.,13.],[13.,12.],[9.,8.]],3.2,3.,.13,func(q,room):
		if track.beyond(q.get_center())>28. or room<4.4 or n[0]>44:return false
		if Resort.rise(q)>5.:return false
		n[0]+=1
		if q.size.x>15.:array(c,q)
		elif q.size.x>11. and room>7.:dome(c,q,minf(room,10.),4.4,n[0])
		elif n[0]%2==0:hut(c,q,n[0])
		else:scopes(c,q)
		return true)
	c.lamps(44.,1.2,4.6,Color(1.,.5,.4))
	c.along_road(12.,2.,func(p,out,i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,1.2):return
		var b=c.at(q)
		var t=Basis(Vector3.UP.cross(out),Vector3.UP,out)
		match i%4:
			0:
				# Kar kazığı, kırmızı uçlu.
				b.rod(p,p+Vector3.UP*2.6,.08,Color("e0a92e"),5)
				b.box(p+Vector3.UP*2.5,Vector3(.24,.5,.24),Color("c8372d"))
			1:scope(b,p,t*Basis(Vector3.UP,PI),.8)
			2:
				b.box(p+Vector3.UP*.7,Vector3(1.5,1.4,1.),Color("6f7f8a"),t)
				b.box(p+Vector3.UP*1.46,Vector3(1.6,.16,1.1),WHITE,t)
				Kit.glow(b,p+t*Vector3(.4,1.,-.54),Vector3(.24,.24,.06),Color("6affb0"),t,.9)
			_:
				for k in 4:b.box(p+Vector3(rng.randf_range(-1.,1.),.2,rng.randf_range(-.8,.8)),Vector3(.9,.8,.8)*rng.randf_range(.6,1.2),Color("6f757c") if k%2==0 else WHITE,Basis(Vector3(.2,1.,.1).normalized(),k))
		c.busy.append([q,1.2]))
	c.sponsors(150.,1.3,true)

static func base(c,q:Rect2)->Vector3:
	var o=c.pad(q)
	c.at(q.get_center()).box(o-Vector3.UP*2.,Vector3(q.size.x-1.,4.1,q.size.y-1.),STONE)
	return o

static func scope(b,o:Vector3,t:Basis,s:float):
	for a in 3:b.rod(o+t*Vector3(cos(a*2.1+.5)*.8,0.,sin(a*2.1+.5)*.8)*s,o+Vector3.UP*1.5*s,.07*s,Kit.DARK,4)
	var d=t*Vector3(0.,.75,.66)
	b.rod(o+Vector3.UP*1.6*s-d*.7*s,o+Vector3.UP*1.6*s+d*1.1*s,.2*s,WHITE,8,.28*s)
	b.rod(o+Vector3.UP*1.6*s+d*1.1*s,o+Vector3.UP*1.6*s+d*1.2*s,.3*s,Color("c8372d"),8)

# Kubbe: kürenin bir dilimi açık, içinde teleskop. Büyüklerin biri lazerlidir.
static func dome(c,q:Rect2,high:float,r:float,k:int):
	var b=c.at(q.get_center())
	var o=base(c,q)+Vector3.UP*.05
	r=minf(r,high*.62)
	var h=maxf(2.4,high-r)
	b.rod(o,o+Vector3.UP*h,r*1.02,WHITE,20)
	b.rod(o+Vector3.UP*(h-.3),o+Vector3.UP*(h+.2),r*1.1,SILVER,20)
	var n=20
	var gap=[4,6,5][k%3]
	# Yarık güneye, kameraya bakar.
	for i in n:
		var a=TAU*i/n
		var e=TAU*(i+1)/n
		if i==gap:continue
		for j in 5:
			var u=PI*.5*j/5.
			var v=PI*.5*(j+1)/5.
			b.quad(o+Vector3(cos(a)*cos(u)*r,h+.2+sin(u)*r,sin(a)*cos(u)*r),o+Vector3(cos(e)*cos(u)*r,h+.2+sin(u)*r,sin(e)*cos(u)*r),o+Vector3(cos(e)*cos(v)*r,h+.2+sin(v)*r,sin(e)*cos(v)*r),o+Vector3(cos(a)*cos(v)*r,h+.2+sin(v)*r,sin(a)*cos(v)*r),(WHITE if k%4!=2 else Color("c9a24a"))*(1. if (i+j)%2==0 else .95))
	var mid=TAU*(gap+.5)/n
	var out=Vector3(cos(mid),0.,sin(mid))
	var side=Vector3(-out.z,0.,out.x)
	# Yarığın içi karanlık, kenarları raylı.
	for j in 5:
		var u=PI*.5*j/5.
		var v=PI*.5*(j+1)/5.
		var w0=cos(u)*r*sin(PI/n)
		var w1=cos(v)*r*sin(PI/n)
		var p0=o+Vector3.UP*(h+.2+sin(u)*r*.9)+out*cos(u)*r*.9
		var p1=o+Vector3.UP*(h+.2+sin(v)*r*.9)+out*cos(v)*r*.9
		Kit.glow(b,(p0+p1)*.5,Vector3.ONE*.02,Color.BLACK)
		b.quad(p0-side*w0,p0+side*w0,p1+side*w1,p1-side*w1,Color("3a1c1c"))
		for s in [-1.,1.]:b.rod(o+Vector3.UP*(h+.2+sin(u)*r)+out*cos(u)*r+side*s*(w0+.1),o+Vector3.UP*(h+.2+sin(v)*r)+out*cos(v)*r+side*s*(w1+.1),.16,SILVER*.8,5)
	var d=(out*.7+Vector3.UP*.72).normalized()
	var c0=o+Vector3.UP*(h+.4)
	b.rod(c0+d*r*.4,c0+d*r*1.16,r*.14,SILVER,10,r*.16)
	b.rod(c0+d*r*1.16,c0+d*r*1.18,r*.13,Color("6fa8d8"),10)
	if k==0 or k==4:
		var had=b.tag
		b.tag=Vector2(Kit.LIGHT,.2)
		b.rod(c0+d*r*1.2,c0+(d+Vector3.UP*.6).normalized()*46.,.1,LASER,5,.05,false)
		b.tag=had
	# Kapı, pencereler, kedi merdiveni.
	b.box(o+Vector3(0.,1.1,r*1.02),Vector3(1.5,2.2,.24),Color("3a5f8a"))
	for i in 7:
		var a=PI*(.12+.76*i/6.)
		if i!=3:Kit.glow(b,o+Vector3(cos(a)*r*1.03,h*.56,sin(a)*r*1.03),Vector3(.9,.8,.12),Color("ff9a6a"),Basis(Vector3.UP,PI*.5-a),.6)
	if r>6.:
		b.box(o+Vector3(r*.9,1.5,2.),Vector3(6.,3.,5.),WHITE*.94)
		for i in 2:Kit.glow(b,o+Vector3(r*.9-1.+i*2.4,1.6,4.54),Vector3(1.4,1.2,.08),Color("ff9a6a"),Basis.IDENTITY,.6)
	c.light(o+Vector3(0.,2.2,r+2.4),Color(1.,.56,.42))

# Ziyaretçi evi: içinde ışıklı gezegenler.
static func centre(c,q:Rect2,high:float):
	var b=c.at(q.get_center())
	var o=base(c,q)
	var h=high-3.4
	b.box(o+Vector3(0.,h*.5,-1.),Vector3(14.,h,7.),Color("4a5a6a"))
	b.box(o+Vector3(0.,h+.15,-.6),Vector3(15.,.4,8.4),WHITE)
	for i in 5:Kit.glow(b,o+Vector3(-5.6+i*2.8,h*.5,2.54),Vector3(2.4,h-1.,.08),Color("ffd8a0"),Basis.IDENTITY,.5)
	b.box(o+Vector3(0.,h+1.1,2.9),Vector3(10.,1.4,.2),Color("16243c"))
	Kit.words(b,"STARPEAK",o+Vector3(0.,h+1.1,3.04),.9,Color("ffd36a"),Basis.IDENTITY,1.)
	# Damda gezegenler.
	var x=-5.
	for i in 5:
		var r=[.9,.5,.7,1.2,.6][i]
		Cosmos.ball(b,o+Vector3(x,h+1.6+r,-2.),r,[Color("e8b440"),Color("b8683a"),Color("4f8fd0"),Color("d8a878"),Color("6fc8c0")][i])
		if i==3:b.rod(o+Vector3(x,h+1.55+r,-2.),o+Vector3(x,h+1.65+r,-2.),2.,Color("e8d8b0"),16)
		x+=2.5
	for i in 4:c.person(o+Vector3(-4.+i*2.4,.05,4.2),Basis.IDENTITY)
	c.light(o+Vector3(0.,2.4,4.6),Color(1.,.82,.6))

# Yan yana küçük çanaklar: hepsi aynı yana bakar.
static func array(c,q:Rect2):
	var b=c.at(q.get_center())
	var o=base(c,q)
	b.box(o+Vector3(0.,.12,0.),Vector3(15.,.16,1.4),Color("6f757c"))
	for i in 3:
		var p=o+Vector3(-5.+i*5.,0.,0.)
		b.rod(p,p+Vector3.UP*2.2,.5,SILVER,8,.3)
		var t=Basis(Vector3.RIGHT,.7)
		var at=p+Vector3.UP*2.8
		for r in 2:
			for j in 12:
				var a=TAU*j/12.
				var e=TAU*(j+1)/12.
				var ra=1.15*r
				var rz=1.15*(r+1)
				b.quad(at+t*Vector3(cos(a)*ra,ra*ra*.16,sin(a)*ra),at+t*Vector3(cos(e)*ra,ra*ra*.16,sin(e)*ra),at+t*Vector3(cos(e)*rz,rz*rz*.16,sin(e)*rz),at+t*Vector3(cos(a)*rz,rz*rz*.16,sin(a)*rz),WHITE*(1. if j%2==0 else .94))
		for j in 3:b.rod(at+t*Vector3(cos(j*2.1)*1.6,.5,sin(j*2.1)*1.6),at+t*Vector3(0.,1.9,0.),.05,Kit.STEEL,4)
		Kit.glow(b,at+t*Vector3(0.,1.95,0.),Vector3(.3,.3,.3),Color("ff4632"),Basis.IDENTITY,.9)

static func weather(c,q:Rect2,high:float):
	var b=c.at(q.get_center())
	var o=base(c,q)
	Kit.lattice(b,o+Vector3(1.8,0.,0.),o+Vector3(1.8,high-1.,0.),1.,Color("c8372d"))
	b.box(o+Vector3(1.8,high-.9,0.),Vector3(3.,.12,.12),Kit.STEEL)
	for i in 3:b.rod(o+Vector3(.4+cos(i*2.1)*.5,high-.6,sin(i*2.1)*.5),o+Vector3(.4+cos(i*2.1)*.5,high-.4,sin(i*2.1)*.5),.16,WHITE,6)
	b.tri(o+Vector3(3.2,high-.8,0.),o+Vector3(4.2,high-.2,0.),o+Vector3(4.2,high-1.2,0.),Color("e0a92e"))
	b.box(o+Vector3(-1.8,1.5,0.),Vector3(1.4,1.4,1.2),WHITE)
	for i in 4:b.box(o+Vector3(-1.8,1.+i*.32,.64),Vector3(1.3,.1,.1),SILVER)
	for x in [-.5,.5]:b.rod(o+Vector3(-1.8+x,0.,0.),o+Vector3(-1.8+x,.9,0.),.07,WHITE,4)
	for i in 3:
		b.rod(o+Vector3(-2.+i*1.4,0.,2.2),o+Vector3(-2.+i*1.4,.8,2.2),.24,SILVER,8,.3)

static func hut(c,q:Rect2,k:int):
	var b=c.at(q.get_center())
	var o=base(c,q)
	var s=Vector3(q.size.x-2.6,2.3,q.size.y-3.4)
	Kit.hut(b,o,Basis.IDENTITY,s,[Color("b8412f"),Color("4a5a6a"),Color("7a5638")][k%3],WHITE,c.rng)
	Resort.blanket(b,o,s)
	for i in 2:Kit.glow(b,o+Vector3(-1.2+i*2.4,1.3,s.z*.5+.05),Vector3(1.,.9,.08),Color("ff9a6a"),Basis.IDENTITY,.6)
	c.vents.append([o+Vector3(-1.4,4.,-.4),.4])
	c.light(o+Vector3(0.,2.,s.z*.5+1.4),Color(1.,.62,.44))

# Yıldız seyri: teleskoplu insanlar, battaniyeli banklar.
static func scopes(c,q:Rect2):
	var b=c.at(q.get_center())
	var o=base(c,q)
	for i in 3:
		scope(b,o+Vector3(-2.6+i*2.6,.05,-.6+.8*(i%2)),Basis(Vector3.UP,.5-.5*i),1.2)
		c.person(o+Vector3(-2.6+i*2.6,.05,1.3),Basis(Vector3.UP,PI))
	Kit.bench(b,o+Vector3(0.,.05,2.7),Basis.IDENTITY)
	for s in [-1.,1.]:Kit.glow(b,o+Vector3(s*3.6,.3,2.8),Vector3(.24,.5,.24),Color("ff5a4a"),Basis.IDENTITY,.9)
	c.light(o+Vector3(0.,1.6,2.),Color(1.,.46,.36))
