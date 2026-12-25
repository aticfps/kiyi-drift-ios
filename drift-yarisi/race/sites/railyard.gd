extends RefCounted
# Gar ve manevra sahası: sıra sıra raylar, lokomotifler, vagon dizileri, döner köprülü yuvarlak
# depo, peronlar, işaret kulübesi, konteyner vinci, su kulesi.
const Kit=preload("res://world/kit.gd")
const L=preload("res://world/land.gd")
const Harbour=preload("res://race/sites/harbour.gd")
const PAINT:=[Color("8f4a38"),Color("3f6f7a"),Color("b8862e"),Color("5a6a48"),Color("6b5f7a"),Color("a8a49a"),Color("a5402f")]
const LOCO:=[[Color("c8402c"),Color("f0ece0")],[Color("23557f"),Color("e8b84a")],[Color("2f6a4a"),Color("e8d9a0")],[Color("d8922c"),Color("2b3038")]]
const BRICK:=[Color("a0604a"),Color("8f5646"),Color("ab7056")]

static func build(c):
	var rng=c.rng
	var track=c.track
	c.beside([30.,26.],1,2.8,func(q,room,_k):
		if room<9.:return false
		roundhouse(c,q,minf(room,9.6))
		return true,.45)
	c.beside([34.,18.],2,2.6,func(q,room,k):
		if room<7.4:return false
		station(c,q,minf(room,11.),k)
		return true,.12)
	c.lamps(29.,1.2,7.4)
	c.sponsors(95.,1.5,true)
	lines(c)
	c.beside([22.,12.],3,2.6,func(q,room,_k):
		if room<11.:return false
		gantry(c,q,minf(room,13.))
		return true,.8)
	c.beside([7.,6.],5,2.4,func(q,room,k):
		if room<7.4:return false
		if k%2==0:cabin(c,q,minf(room,9.))
		else:water(c,q,minf(room,12.))
		return true)
	c.pack([[20.,13.],[14.,10.]],3.,1.8,.5,func(q,room):
		if room<6. or track.beyond(q.get_center())>44.:return false
		shed(c,q,minf(room,rng.randf_range(6.5,10.)))
		return true)
	c.pack([[8.,5.]],2.4,1.4,.4,func(q,_room):
		if track.beyond(q.get_center())>24.:return false
		stock(c,q,rng.randi()%5)
		return true)

# Raylar doğu batı uzanır; yolun üstünden geçerken gömülür. Boş yerlerinde vagon dizileri durur.
static func lines(c):
	var rng=c.rng
	var track=c.track
	var box=track.box.grow(40.)
	var z=box.position.y+5.
	var row=0
	while z<box.end.y-4.:
		var x=box.position.x
		var free=0.
		var from=x
		while x<=box.end.x:
			var p=Vector2(x,z)
			var clear=x<box.end.x and track.beyond(p)>2.7 and c.empty(p,1.7)
			if clear:
				if free==0.:from=x
				free+=1.
			else:
				if free>0.:bed(c,from,x,z)
				if free>13.:string(c,from,x-1.,z,row)
				elif x<box.end.x and track.beyond(p)<=2.7 and track.overhead(p)<0 and row%3==0 and track.nearest(p)>=0 and track.tall[track.nearest(p)]<.2:
					# Hemzemin geçit: yolun içinde iki parlak çizgi.
					for s in [-.75,.75]:c.at(p).box(L.xyz(p+Vector2(0.,s),.045),Vector3(1.02,.03,.13),Color("aeb2b2"))
				free=0.
			x+=1.
		row+=1
		z+=4.6 if row%4!=0 else 8.4

# Balast ve ray düz yerde tek parça, eğimde kısa kısa; traversler ayrı.
static func bed(c,from:float,to:float,z:float):
	var x=from
	while x<to:
		var n=minf(12.,to-x)
		var y=L.y(Vector2(x,z))
		while n>2. and (absf(L.y(Vector2(x+n-1.,z))-y)>.03 or absf(L.y(Vector2(x+n*.5,z))-y)>.03):n=ceilf(n*.5)
		var p=Vector2(x+(n-1.)*.5,z)
		var b=c.at(p)
		var o=L.xyz(p)
		b.box(o+Vector3.UP*.05,Vector3(n+.02,.1,3.1),Color("726a63"))
		for s in [-.75,.75]:b.box(o+Vector3(0.,.22,s),Vector3(n+.02,.14,.11),Color("a89a90"))
		for i in int(n/1.3):
			var e=o+Vector3(-n*.5+.6+i*1.3,.171,0.)
			b.quad(e+Vector3(-.17,0.,1.25),e+Vector3(-.17,0.,-1.25),e+Vector3(.17,0.,-1.25),e+Vector3(.17,0.,1.25),Color("54402f"))
		x+=n

# from ile to arasına vagonlar dizilir; ucunda bazen lokomotif.
static func string(c,from:float,to:float,z:float,row:int):
	var rng=c.rng
	var x=from+2.+rng.randf()*3.
	var i=0
	while x+12.<to:
		if rng.randf()<.2:
			x+=rng.randf_range(4.,12.)
			i=0
			continue
		var p=Vector2(x+6.,z)
		var q=Rect2(p-Vector2(6.,1.6),Vector2(12.,3.2))
		if c.headroom(q)<4.9:
			x+=4.
			continue
		var o=L.xyz(p,.28)
		if i==0 and rng.randf()<.45:loco(c,o,LOCO[(row+rng.randi())%4],rng.randf()<.5)
		else:wagon(c.at(p),o,(row*2+i/3)%5,PAINT[(row+i/2+rng.randi()%2)%7],rng)
		c.take(q)
		i+=1
		x+=12.5

static func wheels(b,o:Vector3,at:Array):
	for x in at:
		for s in [-1.,1.]:b.rod(o+Vector3(x,.42,s*.72),o+Vector3(x,.42,s*.92),.42,Color("2a282a"),8)

static func wagon(b,o:Vector3,look:int,col:Color,rng):
	wheels(b,o,[-4.6,-3.4,3.4,4.6])
	b.box(o+Vector3.UP*.9,Vector3(11.4,.3,2.1),Kit.DARK)
	for e in [-1.,1.]:b.box(o+Vector3(e*5.9,.9,0.),Vector3(.5,.3,.4),Kit.STEEL)
	match look:
		0:
			# Kapalı vagon.
			b.box(o+Vector3.UP*2.4,Vector3(11.,2.8,2.6),col)
			b.quad(o+Vector3(-5.7,3.75,1.4),o+Vector3(-5.7,4.25,0.),o+Vector3(5.7,4.25,0.),o+Vector3(5.7,3.75,1.4),Color("8c8f90"))
			b.quad(o+Vector3(-5.7,4.25,0.),o+Vector3(-5.7,3.75,-1.4),o+Vector3(5.7,3.75,-1.4),o+Vector3(5.7,4.25,0.),Color("777a7c"))
			b.box(o+Vector3(0.,2.3,1.34),Vector3(2.4,2.5,.08),col*.82)
			for i in 10:b.box(o+Vector3(-5.1+i*1.13,2.4,1.32),Vector3(.09,2.7,.05),col*.86)
		1:
			# Cevher vagonu.
			b.quad(o+Vector3(-5.2,3.4,1.4),o+Vector3(5.2,3.4,1.4),o+Vector3(4.4,1.1,1.1),o+Vector3(-4.4,1.1,1.1),col)
			b.quad(o+Vector3(5.2,3.4,-1.4),o+Vector3(-5.2,3.4,-1.4),o+Vector3(-4.4,1.1,-1.1),o+Vector3(4.4,1.1,-1.1),col*.86)
			for e in [-1.,1.]:b.box(o+Vector3(e*4.9,2.3,0.),Vector3(.2,2.3,2.7),col*.92)
			b.box(o+Vector3.UP*3.1,Vector3(10.1,.4,2.5),Color("2b2829"))
			for i in 7:b.box(o+Vector3(-4.2+i*1.4,3.35+.1*sin(i*2.),.3*sin(i*3.)),Vector3(1.5,.5,1.6),[Color("36302f"),Color("7d5138"),Color("b3a07a")][int(col.r*10.)%3],Basis(Vector3.UP,i))
			for i in 7:b.box(o+Vector3(-4.5+i*1.5,2.3,1.32),Vector3(.12,2.3,.12),col*.8)
		2:
			# Sarnıç.
			b.rod(o+Vector3(-5.2,2.3,0.),o+Vector3(5.2,2.3,0.),1.35,Color("d2cfc6") if col.r<.6 else Color("2f3338"),12)
			for x in [-3.4,0.,3.4]:b.rod(o+Vector3(x-.1,2.3,0.),o+Vector3(x+.1,2.3,0.),1.4,col,12)
			b.rod(o+Vector3(0.,3.5,0.),o+Vector3(0.,4.1,0.),.5,col,8)
			b.box(o+Vector3(0.,3.75,0.),Vector3(5.,.08,.7),Kit.STEEL)
		3:
			# Konteyner taşıyan platform.
			for e in [-1.,1.]:
				if rng.randf()<.85:
					var at=o+Vector3(e*2.8,2.3,0.)
					var tone=PAINT[rng.randi()%7]
					b.box(at,Vector3(5.4,2.5,2.4),tone)
					for i in 7:b.box(at+Vector3(-2.4+i*.8,1.27,0.),Vector3(.1,.06,2.3),tone*.84)
					for i in 7:b.box(at+Vector3(-2.4+i*.8,0.,1.22),Vector3(.1,2.4,.06),tone*.84)
		_:
			# Üstü açık: tomruk, boru, yeni arabalar.
			b.box(o+Vector3.UP*1.2,Vector3(11.,.3,2.5),Color("6f5a45"))
			if rng.randf()<.5:
				for r in 3:
					for i in 4-r:b.rod(o+Vector3(-5.,1.7+r*.6,(i-(3-r)*.5)*.66),o+Vector3(5.,1.7+r*.6,(i-(3-r)*.5)*.66),.33,Color("7a5a40")*rng.randf_range(.9,1.15),7)
			else:
				for i in 2:Kit.car(b,o+Vector3(-2.7+i*5.4,1.35,0.),Basis.IDENTITY,Kit.COATS[rng.randi()%9],rng)
			for i in 5:
				for s in [-1.,1.]:b.box(o+Vector3(-5.+i*2.5,2.,s*1.25),Vector3(.1,1.6,.1),Kit.STEEL)

static func loco(c,o:Vector3,col:Array,back:bool):
	var b=c.at(Vector2(o.x,o.z))
	var s=-1. if back else 1.
	wheels(b,o,[-4.4,-3.2,-2.,2.,3.2,4.4])
	b.box(o+Vector3.UP*.95,Vector3(12.,.4,2.5),Kit.DARK)
	b.box(o+Vector3.UP*1.3,Vector3(12.,.3,2.7),col[1])
	b.box(o+Vector3(-s*1.6,2.4,0.),Vector3(7.6,2.,1.9),col[0])
	b.box(o+Vector3(-s*1.6,2.1,0.),Vector3(7.7,.36,1.96),col[1])
	b.box(o+Vector3(s*3.4,2.9,0.),Vector3(2.4,3.,2.6),col[0])
	b.box(o+Vector3(s*3.5,3.5,0.),Vector3(2.44,.9,2.64),Color("1f2a33"))
	b.box(o+Vector3(s*3.4,4.5,0.),Vector3(2.8,.2,2.8),col[0]*.8)
	b.box(o+Vector3(s*5.2,2.,0.),Vector3(1.4,1.4,2.),col[0])
	for i in 3:
		b.rod(o+Vector3(-s*(.2+i*1.7),3.4,0.),o+Vector3(-s*(.2+i*1.7),3.55,0.),.56,Kit.DARK,9)
		b.box(o+Vector3(-s*(.2+i*1.7),3.58,0.),Vector3(1.,.05,.1),Kit.STEEL)
	b.rod(o+Vector3(-s*4.6,3.4,0.),o+Vector3(-s*4.6,3.9,0.),.24,Kit.DARK,7)
	for z in [-.6,.6]:Kit.glow(b,o+Vector3(s*5.92,2.2,z),Vector3(.08,.36,.36),Color("fff1cf"),Basis.IDENTITY,.9)
	for i in 9:
		for z in [-1.3,1.3]:b.box(o+Vector3(-5.8+i*1.45,1.9,z),Vector3(.05,1.,.05),col[1])
	c.vents.append([o+Vector3(-s*4.6,4.2,0.),.5])
	c.light(o+Vector3(s*8.,2.4,0.),Color(1.,.94,.78))

# Yuvarlak depo ve döner köprü: gözler çeyrek çember, önünde köprülü çukur.
static func roundhouse(c,q:Rect2,high:float):
	var b=c.at(q.get_center())
	var o=L.xyz(Vector2(q.get_center().x,q.end.y-8.6))
	b.rod(o-Vector3.UP*.2,o+Vector3.UP*.06,7.4,Color("5b5450"),22)
	b.rod(o+Vector3.UP*.02,o+Vector3.UP*.12,6.8,Color("3b3634"),22)
	var t=Basis(Vector3.UP,.5)
	b.box(o+Vector3.UP*.4,Vector3(13.2,.5,2.8),Color("d8922c"),t)
	for z in [-.75,.75]:b.box(o+t*Vector3(0.,.72,z),Vector3(13.2,.14,.12),Color("a89a90"),t)
	b.box(o+t*Vector3(3.,1.5,2.1),Vector3(1.8,2.,1.4),Color("d8922c"),t)
	b.box(o+t*Vector3(3.,2.6,2.1),Vector3(2.1,.16,1.7),Kit.DARK,t)
	loco(c,o+Vector3(-.4,.5,0.),LOCO[1],false)
	var n=7
	for i in n:
		var a=PI+PI*(i+.5)/n
		var e0=PI+PI*i/n
		var e1=PI+PI*(i+1)/n
		var d=Vector3(cos(a),0.,sin(a))
		var u=Vector3(cos(e0),0.,sin(e0))
		var v=Vector3(cos(e1),0.,sin(e1))
		var r0=8.6
		var r1=15.4
		var wall=high*.55
		var col=BRICK[i%3]
		b.quad(o+u*r1,o+u*r1+Vector3.UP*wall,o+v*r1+Vector3.UP*wall,o+v*r1,col*.9)
		b.quad(o+v*r0+Vector3.UP*(wall+.9),o+v*r0,o+u*r0,o+u*r0+Vector3.UP*(wall+.9),col)
		b.quad(o+u*r0,o+u*r1,o+u*r1+Vector3.UP*wall,o+u*r0+Vector3.UP*(wall+.9),col)
		b.quad(o+u*(r0-.6)+Vector3.UP*(wall+1.1),o+v*(r0-.6)+Vector3.UP*(wall+1.1),o+v*(r1+.6)+Vector3.UP*(wall-.1),o+u*(r1+.6)+Vector3.UP*(wall-.1),Color("5c6670") if i%2==0 else Color("66717b"))
		b.quad(o+u*(r1+.6)+Vector3.UP*(wall-.1),o+v*(r1+.6)+Vector3.UP*(wall-.1),o+v*(r0-.6)+Vector3.UP*(wall+1.1),o+u*(r0-.6)+Vector3.UP*(wall+1.1),Color("5c6670"))
		var f=Basis(Vector3.UP.cross(-d),Vector3.UP,-d)
		b.box(o+d*(r0*.97)+Vector3.UP*wall*.44,Vector3(2.8,wall*.88,.2),Color("3f6a52"),f)
		Kit.glow(b,o+d*(r0*.96)+Vector3.UP*wall*.7,Vector3(2.,.8,.1),Color("ffdca0"),f,.4)
		b.rod(o+d*12.+Vector3.UP*(wall+.4),o+d*12.+Vector3.UP*(wall+1.7),.34,Kit.DARK,7)
		for s in [-.75,.75]:b.box(o+d*7.8+f.x*s+Vector3.UP*.14,Vector3(.1,.14,2.4),Color("a89a90"),f)
		if i%3==1:c.vents.append([o+d*12.+Vector3.UP*(wall+2.),.6])
	c.light(o+Vector3(0.,3.4,3.),Color(1.,.86,.6))

# Gar: tuğla bina, saat kulesi, demir kemerli peron damı.
static func station(c,q:Rect2,high:float,k:int):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var h=o+Vector3(0.,0.,-4.8)
	var wall=high*.55
	Kit.block(b,h,Vector3(24.,wall,6.4),BRICK[k],Kit.BRICK,rng,Basis.IDENTITY,Color("5c6670"),false)
	for i in 5:
		var p=h+Vector3(-9.6+i*4.8,0.,3.24)
		Kit.glow(b,p+Vector3.UP*1.6,Vector3(2.,2.6,.08),Color("ffdca0"),Basis.IDENTITY,.4)
		b.rod(p+Vector3(0.,2.9,-.04),p+Vector3(0.,2.9,.06),1.,Color("ffdca0")*.9,12)
		b.box(p+Vector3(0.,1.6,.06),Vector3(.1,3.2,.06),Color("e8e0cc"))
	for z in [-1.,1.]:b.quad(h+Vector3(-12.6,wall+.2,z*3.7),h+Vector3(-12.6,wall+2.,0.),h+Vector3(12.6,wall+2.,0.),h+Vector3(12.6,wall+.2,z*3.7),Color("5f6d76")*(1. if z>0. else .85))
	b.box(h+Vector3(0.,high*.5,.6),Vector3(3.6,high,3.6),BRICK[k]*1.06)
	b.rod(h+Vector3(0.,high-1.4,2.42),h+Vector3(0.,high-1.4,2.5),1.2,Color("f3efe2"),14)
	b.box(h+Vector3(0.,high-1.05,2.54),Vector3(.12,.8,.04),Kit.DARK)
	b.box(h+Vector3(.25,high-1.4,2.54),Vector3(.6,.12,.04),Kit.DARK)
	b.rod(h+Vector3(0.,high,.6),h+Vector3(0.,high+1.8,.6),2.9,Color("3f6a5a"),4,.1)
	Kit.words(b,"SPARROWFIELD",h+Vector3(0.,wall-.6,3.3) if high<8. else h+Vector3(-7.,wall-.6,3.3),.8,Color("f3efe2"),Basis.IDENTITY,.7)
	# Peron, damı ve yolcu treni.
	var f=o+Vector3(0.,0.,1.2)
	b.box(f+Vector3.UP*.4,Vector3(32.,.8,4.),Color("a9a59c"))
	b.box(f+Vector3(0.,.82,1.8),Vector3(32.,.05,.3),Color("e8c04a"))
	for i in 7:
		var p=f+Vector3(-13.5+i*4.5,.8,-.4)
		b.rod(p,p+Vector3.UP*2.8,.12,Color("3f6a5a"),6)
		for s in [-1.,1.]:b.rod(p+Vector3.UP*2.,p+Vector3(s*1.2,2.8,0.),.06,Color("3f6a5a"),4)
		if i%2==1:Kit.bench(b,p+Vector3(1.8,0.,-.4),Basis.IDENTITY)
	for i in 14:b.quad(f+Vector3(-14.7+i*2.1,3.6,1.),f+Vector3(-14.7+i*2.1,4.,-2.),f+Vector3(-12.6+i*2.1,4.,-2.),f+Vector3(-12.6+i*2.1,3.6,1.),Color("8fb4bc") if i%2==0 else Color("7fa4ae"))
	for i in 9:c.person(f+Vector3(rng.randf_range(-14.,14.),.8,1.),Basis(Vector3.UP,rng.randf()*TAU))
	for i in 3:
		var p=o+Vector3(-11.2+i*11.2,.24,5.4)
		wheels(b,p,[-4.4,-3.2,3.2,4.4])
		b.box(p+Vector3.UP*2.1,Vector3(10.8,2.5,2.6),LOCO[(k+2)%4][0])
		b.box(p+Vector3.UP*1.6,Vector3(10.9,.3,2.66),LOCO[(k+2)%4][1])
		b.box(p+Vector3.UP*3.45,Vector3(10.6,.3,2.2),Color("b9bdbf"))
		for w in 6:Kit.glow(b,p+Vector3(-4.4+w*1.76,2.6,1.33),Vector3(1.1,.8,.06),Color("ffe2ac"),Basis.IDENTITY,.4)
	for i in 34:
		for s in [-.75,.75]:b.box(o+Vector3(-16.5+i,.2,5.4+s),Vector3(1.02,.12,.1),Color("a89a90"))
	c.light(f+Vector3(-7.,2.8,2.),Color(1.,.86,.6))
	c.light(f+Vector3(7.,2.8,2.),Color(1.,.86,.6))

# Konteyner vinci: dört ayak, kiriş, asılı kutu; altında istifler.
static func gantry(c,q:Rect2,high:float):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var col=Color("e0a030")
	for x in [-9.6,9.6]:
		for z in [-4.6,4.6]:b.rod(o+Vector3(x,0.,z),o+Vector3(x,high-1.6,z*.7),.34,col,6)
		b.box(o+Vector3(x,high-1.6,0.),Vector3(.8,.7,8.),col)
		b.box(o+Vector3(x,.5,0.),Vector3(1.,.7,10.4),col*.9)
	for z in [-1.4,1.4]:
		b.box(o+Vector3(0.,high-.9,z),Vector3(21.4,1.,.5),col)
		for i in 10:b.box(o+Vector3(-9.+i*2.,high-.9,z+.27),Vector3(.12,.9,.05),col*.8)
	var t=o+Vector3(rng.randf_range(-4.,4.),0.,0.)
	b.box(t+Vector3.UP*(high-.2),Vector3(2.4,.8,3.6),Color("e8e4da"))
	b.box(t+Vector3(0.,high-2.2,2.4),Vector3(1.6,1.6,1.4),Color("1f2a33"))
	for x in [-1.,1.]:b.rod(t+Vector3(x,high-.8,0.),t+Vector3(x,6.,0.),.05,Kit.DARK,4)
	Harbour.container(b,t+Vector3.UP*3.4,Basis.IDENTITY,PAINT[2])
	for i in 6:
		for h in (1 if i%2==0 or high<8. else 2):Harbour.container(b,o+Vector3(-6.4+(i%3)*6.4,h*2.62,-2.9+5.8*int(i/3.)),Basis.IDENTITY,PAINT[(i*2+h*3)%7])
	c.light(o+Vector3(0.,4.4,4.))

static func cabin(c,q:Rect2,high:float):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var wall=high*.45
	b.box(o+Vector3.UP*wall*.5,Vector3(4.6,wall,3.8),BRICK[rng.randi()%3])
	b.box(o+Vector3.UP*(wall+1.),Vector3(5.6,2.,4.6),Color("e8dfc8"))
	Kit.glow(b,o+Vector3(0.,wall+1.2,2.32),Vector3(5.,1.1,.06),Color("ffe2ac"),Basis.IDENTITY,.5)
	for i in 6:b.box(o+Vector3(-2.5+i,wall+1.2,2.36),Vector3(.1,1.2,.05),Color("3f6a5a"))
	b.rod(o+Vector3.UP*(wall+2.),o+Vector3.UP*(wall+3.2),3.9,Color("5f6d76"),4,.3)
	for i in 6:b.box(o+Vector3(2.7,wall*(i+.5)/6.,2.4-i*.6),Vector3(1.,.12,.6),Color("8a6846"))
	# Semafor.
	b.rod(o+Vector3(-3.1,0.,1.6),o+Vector3(-3.1,high-.6,1.6),.1,Color("e8e4da"),6)
	b.box(o+Vector3(-2.4,high-1.2,1.7),Vector3(1.6,.34,.08),Color("d8402c"),Basis(Vector3.BACK,.3))
	Kit.glow(b,o+Vector3(-3.1,high-1.6,1.75),Vector3(.3,.3,.1),Color("5fe08a"),Basis.IDENTITY,.9)

static func water(c,q:Rect2,high:float):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	for a in 6:
		var x=Vector3(cos(TAU*a/6.),0.,sin(TAU*a/6.))
		b.rod(o+x*2.4,o+x*1.9+Vector3.UP*(high-4.4),.16,Color("54402f"),6)
	b.rod(o+Vector3.UP*(high-4.4),o+Vector3.UP*(high-1.2),2.6,Color("8a5f42"),14)
	for h in [.4,1.6,2.8]:b.rod(o+Vector3.UP*(high-4.4+h),o+Vector3.UP*(high-4.3+h),2.66,Kit.DARK,14,-1.,false)
	b.rod(o+Vector3.UP*(high-1.2),o+Vector3.UP*high,2.9,Color("5f6d76"),14,.1)
	b.rod(o+Vector3(0.,high-4.,2.4),o+Vector3(0.,high-5.,4.),.18,Kit.DARK,6)

static func shed(c,q:Rect2,high:float):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var s=Vector3(q.size.x-2.,high-2.,q.size.y-2.4)
	var col=BRICK[rng.randi()%3] if rng.randf()<.6 else Color("7f8a8c")
	Kit.block(b,o,s,col,Kit.WORKS,rng,Basis.IDENTITY,Color("5c6670"),false)
	var n=int(s.x/4.)
	for i in n:
		# Testere dam: camlı yüzü güneye.
		var x=-s.x*.5+s.x*i/n
		var w=s.x/n
		b.quad(o+Vector3(x,s.y+.1,s.z*.5),o+Vector3(x,s.y+.1,-s.z*.5),o+Vector3(x+w,s.y+1.9,-s.z*.5),o+Vector3(x+w,s.y+1.9,s.z*.5),Color("66717b") if i%2==0 else Color("707b84"))
		b.tri(o+Vector3(x,s.y+.1,s.z*.5),o+Vector3(x+w,s.y+1.9,s.z*.5),o+Vector3(x+w,s.y+.1,s.z*.5),col)
	Kit.words(b,["DEPOT 7","CARGO","WORKSHOP","FREIGHT"][rng.randi()%4],o+Vector3(0.,s.y-.8,s.z*.5+.05),.9,Color("f3efe2"),Basis.IDENTITY,.6)

static func stock(c,q:Rect2,k:int):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	match k:
		0:
			for r in 3:
				for i in 5:b.box(o+Vector3((r%2)*.0,.16+r*.3,-1.4+i*.7),Vector3(6.,.24,.36),Color("54402f")*(1. if r%2==0 else 1.2))
		1:
			for i in 3:
				b.rod(o+Vector3(-2.2+i*2.2,.5,-1.4),o+Vector3(-2.2+i*2.2,.5,1.4),.12,Color("8b8f94"),6)
				for s in [-.8,.8]:b.rod(o+Vector3(-2.2+i*2.2,.5,s-.12),o+Vector3(-2.2+i*2.2,.5,s+.12),.5,Color("6b6f73"),10)
		2:b.rod(o,o+Vector3.UP*1.9,2.4,Color("2b2829"),9,.3)
		3:Harbour.container(b,o,Basis(Vector3.UP,rng.randf_range(-.06,.06)),PAINT[rng.randi()%7])
		_:
			for i in 4:b.box(o+Vector3(-2.4+i*1.6,.5,.3*sin(i*2.)),Vector3(1.2,1.,1.2),[Color("c9a56a"),Color("3f6f7a"),Color("a5402f")][i%3])
