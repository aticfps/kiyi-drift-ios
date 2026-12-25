extends RefCounted
# Zeplin limanı: demirleme kulelerine bağlı dev zeplinler, yarım yuvarlak hangarlar, art deco
# yolcu binası, gaz tankları, yükleme arabaları, seyirciler, ışıldaklar.
const Kit=preload("res://world/kit.gd")
const L=preload("res://world/land.gd")
const Balloons=preload("res://race/sites/balloons.gd")
const Autodrome=preload("res://race/sites/autodrome.gd")
const SILVER:=Color("c3cad0")
const BRASS:=Color("c9973c")
const LIVERY:=[Color("b8322a"),Color("23507a"),Color("d99a2c"),Color("3f7a5c"),Color("5a3f6a")]
const NAMES:=["ZEPHYR","AURORA","ATLAS","ORION","COMET"]

static func build(c):
	var rng=c.rng
	var track=c.track
	c.beside([40.,15.],9,2.6,func(q,room,k):
		if room<12.:return false
		ship(c,q.get_center()+Vector2(-2.,0.),minf(room,22.),k)
		return true,.25,61)
	c.beside([30.,20.],3,2.8,func(q,room,k):
		if room<11.:return false
		shed(c,q,minf(room,15.),k)
		return true,.6,61)
	c.beside([26.,14.],1,2.8,func(q,room,_k):
		if room<9.:return false
		terminal(c,q,minf(room,17.))
		return true,.45,61)
	c.beside([14.,10.],10,2.6,func(q,room,k):
		if room<4.:return false
		match k%4:
			0:gas(c,q)
			1:wagons(c,q,k)
			2:model(c,q,k)
			_:Autodrome.tents(c,q,k)
		return true,.8)
	c.pack([[14.,10.]],3.,3.,.4,func(q,room):
		if track.beyond(q.get_center())>30. or room<4.:return false
		match rng.randi()%4:
			0:gas(c,q)
			1:wagons(c,q,rng.randi()%5)
			2:model(c,q,rng.randi()%5)
			_:Balloons.picnic(c,q)
		return true)
	c.lamps(40.,1.4,6.4)
	c.along_road(64.,3.,func(p,out,_i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,2.):return
		c.light(Kit.mast(c.at(q),p,-out,13.),Color(1.,.94,.8))
		c.busy.append([q,1.8]))
	c.along_road(12.,1.9,func(p,out,i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,1.2):return
		var b=c.at(q)
		var t=Basis(Vector3.UP.cross(out),Vector3.UP,out)
		if i%3==0:
			# Safra torbaları.
			for k in 6:b.rod(p+t*Vector3((k%3)*.7-.7,.05+.5*int(k/3.),.2*(k%2)),p+t*Vector3((k%3)*.7-.7,.55+.5*int(k/3.),.2*(k%2)),.3,Color("c2a878")*rng.randf_range(.9,1.06),7,.24)
		elif i%3==1:
			for k in 3:b.rod(p+Vector3.UP*.16*k,p+Vector3.UP*(.16*k+.14),.7-.07*k,Color("c7a878")*(1. if k%2==0 else .88),10)
		else:
			b.rod(p,p+Vector3.UP*3.,.06,SILVER,5)
			b.tri(p+Vector3.UP*3.,p+Vector3.UP*2.1,p+Vector3(1.5,2.55,0.),LIVERY[i%5])
		c.busy.append([q,1.2]))
	c.sponsors(110.,1.5)

# Zeplin: kaburgalı gövde, kuyruk kanatları, gondol, pervaneli motorlar. Kendi düğümünde salınır.
static func hull(b,o:Vector3,t:Basis,s:float,k:int):
	var col=LIVERY[k%5]
	var z=[[-15.4,.12],[-13.,1.3],[-9.6,2.5],[-5.,3.5],[0.,3.9],[5.,3.7],[9.4,2.9],[12.6,1.8],[14.6,.7],[15.2,.08]]
	var rings=z.map(func(a):return [a[0]*s,a[1]*s])
	Balloons.lathe(b,o,rings,16,func(i,r):return col if (r==0 or r==8) else (SILVER*(1.03 if (i+r)%2==0 else .96) if i%16 in [0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15] and r!=4 else SILVER),t*Basis(Vector3.BACK,-PI*.5))
	var at=func(x:float,y:float,e:float)->Vector3:return o+t*Vector3(x,y,e)*s
	for i in 4:
		var a=Basis(Vector3.RIGHT,i*PI*.5+PI*.25)
		var up=func(x:float,y:float)->Vector3:return o+t*(a*Vector3(0.,y,0.)+Vector3(x,0.,0.))*s
		for e in [0.,.14]:b.quad(up.call(-9.4,2.2),up.call(-11.6,4.9)+t*(a*Vector3(0.,0.,e)),up.call(-14.2,4.7)+t*(a*Vector3(0.,0.,e)),up.call(-14.4,.5),col if e==0. else col*.88)
	# Yanında ad.
	for e in [-1.,1.]:
		var f=t if e>0. else t*Basis(Vector3.UP,PI)
		Kit.words(b,NAMES[k%5],o+t*Vector3(0.,.6,e*3.98)*s,2.3*s,col,f*Basis(Vector3.RIGHT,-.16))
	# Gondol.
	b.box(at.call(2.4,-4.2,0.),Vector3(8.4,1.3,2.)*s,Color("6a4a34"),t)
	b.box(at.call(2.4,-4.9,0.),Vector3(7.6,.3,1.7)*s,BRASS,t)
	b.rod(at.call(6.6,-4.2,0.),at.call(7.6,-4.1,0.),.64*s,Color("26313a"),8,.4*s)
	for e in [-1.,1.]:
		for i in 6:Kit.glow(b,at.call(-1.+i*1.3,-4.1,e*1.02),Vector3(.8,.6,.06)*s,Color("ffd27a"),t,.6)
		for x in [-5.,-1.]:
			b.rod(at.call(x-.9,-3.6,e*2.9),at.call(x+.9,-3.6,e*2.9),.5*s,SILVER*.8,8,.4*s)
			b.rod(at.call(x,-3.4,e*2.7),at.call(x,-2.6,e*2.2),.1*s,Kit.STEEL,4)
			for j in 2:b.box(at.call(x-1.05,-3.6,e*2.9),Vector3(.08,2.3,.24)*s,Color("6a4d33"),t*Basis(Vector3.RIGHT,j*PI*.5+x))

static func ship(c,p:Vector2,high:float,k:int):
	var ground=L.xyz(p)
	var s=clampf((high-1.5)/9.6,1.,1.24)
	var way=1. if k%2==0 else -1.
	var lift=high-4.6*s
	var node=Node3D.new()
	node.position=Vector3(p.x,ground.y+lift,p.y)
	c.add_child(node)
	var b=c.batch()
	hull(b,Vector3.ZERO,Basis.IDENTITY if way>0. else Basis(Vector3.UP,PI),s,k)
	b.put(node,c.objects)
	c.waves.append([node,c.rng.randf()*TAU,.012,ground.y+lift])
	# Demirleme kulesi burunda.
	var g=c.at(p)
	var m=L.xyz(p+Vector2(way*(15.6*s+1.),0.))
	Kit.lattice(g,m,Vector3(m.x,ground.y+lift-.4,m.z),2.2,LIVERY[k%5])
	g.box(Vector3(m.x,ground.y+lift-.3,m.z),Vector3(3.,.3,3.),Kit.STEEL)
	g.rod(Vector3(m.x,ground.y+lift-.2,m.z),Vector3(m.x-way*.9,ground.y+lift,m.z),.3,BRASS,7)
	Kit.glow(g,Vector3(m.x,ground.y+lift+.7,m.z),Vector3(.5,.7,.5),Color("ff5a3a"),Basis.IDENTITY,.9)
	# Merdiven, halatlar, yolcular.
	var o=ground+Vector3(way*2.4*s,0.,3.4)
	for i in 6:g.box(o+Vector3(i*.5-1.4,.3+i*.5,0.),Vector3(.6,.2,1.6),Kit.STEEL)
	for e in [-1.,1.]:
		for x in [-9.,6.]:g.rod(Vector3(p.x+x*s,ground.y+lift-1.6*s,p.y+e*1.4*s),L.xyz(p+Vector2(x*s*1.05,e*5.6)),.05,Color("c7a878"),3,-1.,false)
	for i in 5:c.person(ground+Vector3(-5.+i*1.7,0.,5.4),Basis.IDENTITY)
	c.light(ground+Vector3(0.,3.4,5.6),Color(1.,.84,.58))

# Yarım yuvarlak hangar; kapısından zeplin burnu görünür.
static func shed(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var w=q.size.x*.5-1.
	var d=q.size.y-4.
	var h=high-.8
	var n=12
	var pt=func(i:float,z:float)->Vector3:return o+Vector3(-cos(PI*i/n)*w,pow(sin(PI*i/n),.8)*h,z)
	for i in n:
		for j in 5:
			var z0=-d*.5+d*j/5.
			b.quad(pt.call(i,z0+d/5.),pt.call(i,z0),pt.call(i+1,z0),pt.call(i+1,z0+d/5.),Color("8d979c")*(1.04 if (i+j)%2==0 else .94))
		b.tri(o+Vector3(0.,0.,-d*.5),pt.call(i,-d*.5),pt.call(i+1,-d*.5),Color("4a5058"))
		var a=pt.call(i,d*.5)
		var e=pt.call(i+1,d*.5)
		b.rod(a,e,.4,LIVERY[k%5],6)
		if i<3 or i>8:
			b.quad(Vector3(a.x,o.y,a.z),a,e,Vector3(e.x,o.y,e.z),SILVER*(.94 if i%2==0 else .88))
	b.tri(pt.call(3,d*.5),pt.call(6,d*.5),pt.call(9,d*.5),SILVER)
	b.box(o+Vector3(0.,.04,0.),Vector3(w*1.9,.1,d),Color("4a4a4c"))
	Balloons.lathe(b,o+Vector3(0.,h*.42,d*.1),[[-6.,3.8],[0.,3.6],[3.4,2.6],[5.4,1.2],[6.2,.1]].map(func(r):return [r[0],r[1]*h/12.]),14,func(_i,r):return LIVERY[(k+2)%5] if r==3 else SILVER,Basis(Vector3.RIGHT,PI*.5))
	Kit.words(b,"HANGAR %d"%(k+1),o+Vector3(0.,h*.88,d*.5+.5),1.4,LIVERY[k%5])
	for s in [-1.,1.]:Kit.glow(b,o+Vector3(s*w*.6,h*.52,d*.5+.3),Vector3(1.2,.5,.2),Color("fff1cf"),Basis.IDENTITY,.8)
	c.light(o+Vector3(0.,4.,d*.5+2.),Color(1.,.9,.7))

# Art deco yolcu binası.
static func terminal(c,q:Rect2,high:float):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var sand=Color("e6d9bc")
	for i in 3:
		var w=24.-7.*i
		var h=[high*.34,high*.5,high*.66][i]
		b.box(o+Vector3(0.,h*.5,-1.+.5*i),Vector3(w,h,9.),sand*(1.-.03*i))
		b.box(o+Vector3(0.,h+.1,-1.+.5*i),Vector3(w+.5,.3,9.4),BRASS)
		for s in [-1.,1.]:
			for j in 3:Kit.glow(b,o+Vector3(s*(w*.5-1.2-j*1.1),h*.5,3.56+.5*i),Vector3(.6,h*.6,.08),Color("ffdc98"),Basis.IDENTITY,.4)
	b.box(o+Vector3(0.,high*.4,0.),Vector3(4.,high*.8,8.6),sand*1.03)
	for r in 3:b.box(o+Vector3(0.,high*(.8+.05*r),0.),Vector3(3.4-.8*r,high*.06,5.-r),BRASS if r%2==0 else sand)
	b.rod(o+Vector3.UP*high*.93,o+Vector3.UP*high,.14,BRASS,5,.02)
	b.rod(o+Vector3(0.,high*.66,4.3),o+Vector3(0.,high*.66,4.4),1.2,Color("f6f0de"),16)
	b.box(o+Vector3(0.,high*.66+.36,4.46),Vector3(.14,.8,.06),Kit.DARK)
	b.box(o+Vector3(.3,high*.66,4.46),Vector3(.7,.14,.06),Kit.DARK)
	Kit.words(b,"ZEPHYRHALL",o+Vector3(0.,high*.42,4.66),1.,Color("7a2f22"),Basis.IDENTITY,.6)
	b.box(o+Vector3(0.,3.1,5.4),Vector3(9.,.3,2.4),BRASS)
	for i in 8:c.person(o+Vector3(-6.+i*1.7,0.,6.2),Basis.IDENTITY)
	c.light(o+Vector3(0.,2.8,6.6),Color(1.,.86,.6))

static func gas(c,q:Rect2):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	for i in 3:
		var p=o+Vector3(-4.2+i*4.2,0.,-.4)
		for s in [-1.,1.]:b.box(p+Vector3(0.,.6,s*2.),Vector3(2.4,1.2,.4),Color("8b8b88"))
		b.rod(p+Vector3(0.,2.,-3.),p+Vector3(0.,2.,3.),1.5,SILVER,12)
		b.rod(p+Vector3(0.,2.,3.),p+Vector3(0.,2.,3.7),1.5,LIVERY[i],12,.5)
		b.rod(p+Vector3(0.,3.4,0.),p+Vector3(0.,4.1,0.),.2,BRASS,6)
	b.rod(o+Vector3(-4.2,4.1,0.),o+Vector3(4.2,4.1,0.),.16,BRASS,6)
	b.box(o+Vector3(0.,1.2,4.3),Vector3(3.,.8,.1),Color("e8e4da"))
	Kit.words(b,"HELIUM",o+Vector3(0.,1.2,4.38),.5,LIVERY[0])

# Eski tip kamyonetler, sandıklar.
static func wagons(c,q:Rect2,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	for i in 2:
		var p=o+Vector3(-3.4+i*6.6,0.,-.6+i*1.2)
		var col=LIVERY[(k+i)%5]
		for x in [-1.6,1.5]:
			for s in [-1.,1.]:b.rod(p+Vector3(x,.5,s*.9-.1),p+Vector3(x,.5,s*.9+.1),.5,Kit.DARK,10)
		b.box(p+Vector3(1.6,1.,0.),Vector3(1.6,.9,1.3),col)
		b.box(p+Vector3(.4,1.5,0.),Vector3(1.2,1.7,1.7),col*.94)
		b.box(p+Vector3(.4,2.,0.),Vector3(1.24,.6,1.74),Color("26313a"))
		b.box(p+Vector3(-1.5,1.,0.),Vector3(2.8,.24,1.8),Color("7d5b3f"))
		for j in 3:b.box(p+Vector3(-2.3+j*.8,1.5+.2*(j%2),0.),Vector3(.74,.8+.4*(j%2),1.4),Color("a5794e")*(.9+.08*j))
		for s in [-1.,1.]:b.rod(p+Vector3(2.4,1.1,s*.5),p+Vector3(2.5,1.1,s*.5),.2,BRASS,8)

# Kaide üstünde küçük zeplin; ziyaretçiler.
static func model(c,q:Rect2,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	b.rod(o,o+Vector3.UP*.5,3.2,Color("b9b2a2"),16)
	b.rod(o+Vector3.UP*.5,o+Vector3.UP*2.1,.3,BRASS,7)
	hull(b,o+Vector3.UP*3.2,Basis(Vector3.BACK,.12),.27,k)
	for i in 8:
		var a=TAU*i/8.
		b.box(o+Vector3(cos(a)*2.7,.62,sin(a)*2.7),Vector3(.6,.4,.6),[Color("d8432f"),Color("f0b63e"),Color("e8e4f0")][i%3],Basis(Vector3.UP,a))
	for i in 5:c.person(o+Vector3(-4.+i*2.,0.,4.),Basis(Vector3.UP,PI))
