extends RefCounted
# Şantiye: yarım gökdelenler, kule vinçler, iskeleler, kazıklar, beton mikserleri, demir ve boru
# istifleri, barakalar.
const Kit=preload("res://world/kit.gd")
const L=preload("res://world/land.gd")
const Harbour=preload("res://race/sites/harbour.gd")
const Quarry=preload("res://race/sites/quarry.gd")
const CONCRETE:=[Color("a7a49c"),Color("999790"),Color("b4b0a6")]
const NET:=[Color("e2722e"),Color("3f8f6a"),Color("2f7fae")]
const RUST:=Color("8f4f34")
const AMBER:=Color("e6a52c")

static func build(c):
	var rng=c.rng
	var track=c.track
	c.beside([9.,9.],6,2.4,func(q,room,k):
		if room<17.:return false
		crane(c,q,minf(room*.8,22.),k)
		return true,.3)
	c.beside([18.,14.],9,2.6,func(q,room,k):
		if room<9.:return false
		if k%4==3:finished(c,q,minf(room,22.))
		else:frame(c,q,minf(room,rng.randf_range(14.,23.)),k)
		return true)
	c.beside([15.,12.],4,2.4,func(q,room,_k):
		if room<4.5:return false
		pit(c,q)
		return true,.85)
	c.lamps(31.,1.2,7.5,Color(1.,.9,.7))
	c.pack([[16.,13.]],3.,2.,.5,func(q,room):
		if room<9. or track.beyond(q.get_center())>46.:return false
		frame(c,q,minf(room,rng.randf_range(10.,20.)),rng.randi()%7)
		return true)
	c.pack([[9.,5.],[6.,4.]],2.4,1.3,.6,func(q,room):
		if track.beyond(q.get_center())>30.:return false
		yard(c,q,room,rng.randi()%9)
		return true)
	# Koniler ve perde levhaları.
	c.along_road(7.,1.,func(p,out,i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,.2):return
		var b=c.at(q)
		if i%4==0:
			b.box(p+Vector3.UP*.75,Vector3(.1,1.5,.1),Kit.STEEL)
			b.box(p+Vector3.UP*1.25,Vector3(.9,.9,.08),AMBER,Basis(Vector3.UP.cross(-out),Vector3.UP,-out)*Basis(Vector3.BACK,PI*.25))
			Kit.glow(b,p+Vector3.UP*2.,Vector3(.24,.24,.24),Color("ffa53a"),Basis.IDENTITY,.8)
		else:
			b.box(p+Vector3.UP*.05,Vector3(.5,.08,.5),Color("d8562c"))
			b.rod(p,p+Vector3.UP*.8,.2,Color("e2602e"),7,.05)
			b.rod(p+Vector3.UP*.34,p+Vector3.UP*.52,.165,Color("f0ece0"),7,.12,false)
		c.busy.append([q,.4]))
	c.sponsors(90.,1.5,true)

# Betonarme iskelet: kolonlar, döşemeler, filizler, renkli ağ, cephe asansörü.
static func frame(c,q:Rect2,high:float,k:int):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var s=Vector2(q.size.x-2.,q.size.y-2.4)
	var each=3.1
	var n=maxi(2,int((high-1.6)/each))
	var col=CONCRETE[k%3]
	var nx=3 if s.x<15. else 4
	b.box(o+Vector3.UP*.1,Vector3(s.x+1.,.4,s.y+1.),Color("7f7b74"))
	for f in n+1:
		var y=f*each
		var part=1. if f<n else .55
		if f>0:
			b.box(o+Vector3(-s.x*.5*(1.-part),y,0.),Vector3(s.x*part+.7,.3,s.y+.7),col)
			b.box(o+Vector3(-s.x*.5*(1.-part),y+.2,s.y*.5+.3),Vector3(s.x*part+.7,.1,.1),AMBER)
		if f==n:continue
		for i in nx:
			for z in [-1.,0.,1.]:
				if f==n-1 and i>nx*.6:continue
				b.box(o+Vector3(-s.x*.5+.4+(s.x-.8)*i/(nx-1.),y+each*.5,z*(s.y*.5-.4)),Vector3(.5,each,.5),col*.93)
		# Duvarı örülen katlar, katta duran malzeme, çalışma lambası.
		if f<n-2:
			for i in nx-1:
				if rng.randf()<.4:b.box(o+Vector3(-s.x*.5+.4+(s.x-.8)*(i+.5)/(nx-1.),y+each*.4,s.y*.5-.5),Vector3((s.x-.8)/(nx-1.)-.5,each*.72,.24),Color("b8694a"))
		if rng.randf()<.8:b.box(o+Vector3(rng.randf_range(-.36,.36)*s.x,y+.6,rng.randf_range(0.,.3)*s.y),Vector3(1.6,.8,1.1),[Color("c9a56a"),Color("8f4f34"),Color("6f8a94")][rng.randi()%3])
		if f%2==0:Kit.glow(b,o+Vector3(rng.randf_range(-.3,.3)*s.x,y+each-.4,s.y*.3),Vector3(1.6,.12,.24),Color("fff0c4"),Basis.IDENTITY,.6)
	var top=o+Vector3.UP*(n*each)
	for i in nx:
		for z in [-1.,0.,1.]:
			for r in 3:b.box(top+Vector3(-s.x*.5+.3+(s.x-.8)*i/(nx-1.)+.16*r,.2+(.5 if i>nx*.6 else 0.)-(each if i>nx*.6 else 0.)*0.,z*(s.y*.5-.4)),Vector3(.05,1.5,.05),RUST)
	deck(b,top+Vector3(-s.x*.24,.15,0.),Vector2(s.x*.5,s.y),rng,c)
	deck(b,top+Vector3(s.x*.3,.15-each,0.),Vector2(s.x*.36,s.y),rng,c)
	# Ağ: iki katı boydan boya kaplar.
	var net=NET[k%3]
	var from=maxi(1,n-3)
	for i in 5:
		var x=-s.x*.5+s.x*(i+.5)/5.
		if (i+k)%4==3:continue
		b.box(o+Vector3(x,from*each+each,s.y*.5+.5),Vector3(s.x/5.-.08,each*1.9,.05),net*rng.randf_range(.88,1.08))
	if k%2==0:scaffold(b,o+Vector3(0.,0.,s.y*.5+.9),s.x*.96,minf(from*each,7.),rng)
	# Dışarıdan çıkan yük asansörü.
	var h=o+Vector3(s.x*.5+.5,0.,-s.y*.15)
	Kit.lattice(b,h,h+Vector3.UP*(n*each+1.),.8,AMBER)
	b.box(h+Vector3(.9,each*(1+k%maxi(1,n-1))+1.1,0.),Vector3(1.2,2.2,1.8),NET[(k+1)%3])

# Açık kat: demir hasır, kalıp tahtaları, malzeme, baretli işçiler.
static func deck(b,o:Vector3,s:Vector2,rng,c):
	var k=rng.randi()%3
	if k==0:
		b.box(o+Vector3.UP*.02,Vector3(s.x*.8,.05,s.y*.8),Color("c79a56"))
		for i in int(s.x*.8/.7):b.box(o+Vector3(-s.x*.4+.35+i*.7,.12,0.),Vector3(.07,.06,s.y*.8),RUST)
		for i in int(s.y*.8/.7):b.box(o+Vector3(0.,.16,-s.y*.4+.35+i*.7),Vector3(s.x*.8,.06,.07),RUST)
	elif k==1:
		for i in 4:b.box(o+Vector3(-s.x*.2+(i%2)*s.x*.42,.06,-s.y*.2+int(i/2.)*s.y*.42),Vector3(s.x*.38,.1,s.y*.36),[Color("d9a84e"),Color("c08f42")][(i+int(i/2.))%2])
		b.box(o+Vector3(0.,.5,s.y*.3),Vector3(1.8,.9,1.),NET[rng.randi()%3])
	else:
		b.box(o+Vector3(-s.x*.18,.4,-s.y*.2),Vector3(2.2,.8,1.2),Color("d9d2c0"))
		b.box(o+Vector3(s.x*.18,.16,s.y*.1),Vector3(1.4,.3,3.4),Color("c9a56a"))
		b.box(o+Vector3(-s.x*.2,.1,s.y*.26),Vector3(s.x*.4,.06,2.2),Color("2f7fae"),Basis(Vector3.UP,.1))
	for i in 2+rng.randi()%3:
		var p=o+Vector3(rng.randf_range(-.4,.4)*s.x,0.,rng.randf_range(-.4,.4)*s.y)
		b.box(p+Vector3.UP*.4,Vector3(.32,.8,.26),Color("34506e"))
		b.box(p+Vector3.UP*1.05,Vector3(.46,.56,.3),Color("e8702c") if i%2==0 else Color("cfd83a"))
		b.box(p+Vector3.UP*1.5,Vector3(.24,.24,.24),Color("d8a583"))
		b.box(p+Vector3.UP*1.68,Vector3(.32,.18,.32),[Color("f0c832"),Color("f0ece0")][i%2])

static func scaffold(b,o:Vector3,wide:float,high:float,rng):
	var n=maxi(3,int(wide/2.4))
	for i in n+1:b.rod(o+Vector3(-wide*.5+wide*i/n,0.,.3),o+Vector3(-wide*.5+wide*i/n,high+.8,.3),.05,Color("c3c8cc"),4)
	for f in range(1,int(high/2.)+1):
		b.box(o+Vector3(0.,f*2.,0.),Vector3(wide,.1,.8),Color("c79a56"))
		b.rod(o+Vector3(-wide*.5,f*2.+.8,.32),o+Vector3(wide*.5,f*2.+.8,.32),.04,Color("c3c8cc"),4)
		var x=rng.randi()%n
		b.rod(o+Vector3(-wide*.5+wide*x/n,f*2.-2.,.34),o+Vector3(-wide*.5+wide*(x+1)/n,f*2.,.34),.04,Color("c3c8cc"),4)

static func finished(c,q:Rect2,high:float):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	Kit.block(b,o,Vector3(q.size.x-2.,high,q.size.y-2.4),[Color("5f7f92"),Color("71858c")][rng.randi()%2],Kit.GLASS,rng)
	b.box(o+Vector3.UP*2.4,Vector3(q.size.x-1.4,.4,q.size.y-1.8),Color("d8d3c6"))
	Kit.board(b,o+Vector3(0.,high*.55,q.size.y*.5-1.1),["FOR SALE",Color("c23a2c"),Color("f4f1e6")],2.2,Basis.IDENTITY,0.,.2,true)

# Kule vinç: kolu doğu batı ya da çapraz, ucunda dönen yük.
static func crane(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var col=[Color("e6a52c"),Color("d8482f"),Color("e6e2d6")][k%3]
	b.box(o+Vector3.UP*.5,Vector3(5.,1.,5.),CONCRETE[1])
	for s in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:b.box(o+Vector3(s.x*1.7,1.3,s.y*1.7),Vector3(1.3,.7,1.3),CONCRETE[2])
	Kit.lattice(b,o+Vector3.UP,o+Vector3.UP*high,1.5,col)
	var a=[.0,2.9,.35,3.3][k%4]
	var x=Vector3(cos(a),0.,sin(a))
	var turn=Basis(x,Vector3.UP,x.cross(Vector3.UP))
	var y=o+Vector3.UP*high
	b.box(y+Vector3.UP*.3,Vector3(2.,.5,2.),Kit.DARK,turn)
	b.box(y+turn*Vector3(1.4,-.4,1.2),Vector3(1.4,1.5,1.2),Color("e6e2d6"),turn)
	b.box(y+turn*Vector3(1.6,-.3,1.24),Vector3(1.3,.8,1.24),Kit.DARK,turn)
	Kit.lattice(b,y+Vector3.UP*.9-x*6.,y+Vector3.UP*.9+x*15.,.9,col)
	Kit.lattice(b,y+Vector3.UP*.6,y+Vector3.UP*4.6,.9,col)
	for e in [-5.6,9.,14.]:b.rod(y+Vector3.UP*4.6,y+Vector3.UP*1.3+x*e,.045,Kit.DARK,4)
	for i in 3:b.box(y+Vector3.UP*.1-x*(4.+i*.8),Vector3(.7,1.8,1.4),CONCRETE[i],turn)
	var hook=y+x*11.+Vector3.UP*.5
	b.rod(hook,hook-Vector3.UP*high*.4,.05,Kit.DARK,4)
	b.box(hook-Vector3.UP*high*.4,Vector3(3.,.35,.7),RUST,turn)
	Kit.glow(b,y+Vector3.UP*4.8,Vector3(.34,.34,.34),Color("ff4632"),Basis.IDENTITY,.8)
	Kit.glow(b,y+Vector3.UP*1.5+x*15.,Vector3(.3,.3,.3),Color("ff4632"),Basis.IDENTITY,.8)

# Temel çukuru: kenarı kazıklı, içinde demir hasır ve iş makinesi.
static func pit(c,q:Rect2):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var s=q.size-Vector2(1.6,1.6)
	b.box(o+Vector3.UP*.06,Vector3(s.x,.1,s.y),Color("6b5138"))
	for i in int(s.x/.8):
		for z in [-1.,1.]:b.rod(o+Vector3(-s.x*.5+.4+i*.8,0.,z*s.y*.5),o+Vector3(-s.x*.5+.4+i*.8,1.1+.12*(i%2),z*s.y*.5),.36,CONCRETE[i%3],6)
	for i in int(s.y/.8):
		for x in [-1.,1.]:b.rod(o+Vector3(x*s.x*.5,0.,-s.y*.5+.4+i*.8),o+Vector3(x*s.x*.5,1.1+.12*(i%2),-s.y*.5+.4+i*.8),.36,CONCRETE[i%3],6)
	for i in 8:b.box(o+Vector3(-s.x*.24,.34,-s.y*.36+i*s.y*.1),Vector3(s.x*.44,.06,.06),RUST)
	for i in 9:b.box(o+Vector3(-s.x*.45+i*s.x*.052,.4,0.),Vector3(.06,.06,s.y*.76),RUST)
	Quarry.digger(c,o+Vector3(s.x*.2,.1,0.),Basis(Vector3.UP,rng.randf_range(2.4,3.6)))

static func yard(c,q:Rect2,room:float,k:int):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var x=q.size.x*.5-.5
	match k:
		0,1:
			# Üst üste barakalar.
			for h in (2 if room>6. else 1):
				Harbour.container(b,o+Vector3(0.,h*2.62,0.),Basis.IDENTITY,[Color("e8e4da"),Color("3f7fa8"),Color("d8b03a")][(k+h)%3])
				for i in 2:Kit.glow(b,o+Vector3(-1.4+i*2.6,h*2.62+1.6,1.26),Vector3(1.,.8,.06),Color("ffe6ae"),Basis.IDENTITY,.4)
		2:
			for r in 3:
				for i in 5-r:b.rod(o+Vector3(-x,.45+r*.78,(i-(4-r)*.5)*.9),o+Vector3(x,.45+r*.78,(i-(4-r)*.5)*.9),.44,CONCRETE[(i+r)%3],9)
		3:
			for r in 4:b.box(o+Vector3(0.,.2+r*.3,0.),Vector3(x*2.,.18,1.6-.2*(r%2)),RUST*(1. if r%2==0 else 1.2))
			for r in 3:b.box(o+Vector3(-x*.4,.3+r*.4,1.5),Vector3(x,.3,.7),Color("c9a56a"))
		4:mixer(b,o,Basis(Vector3.UP,rng.randf_range(-.2,.2)),NET[rng.randi()%3])
		5:Quarry.pile(c,q,minf(room,2.4))
		6:
			for i in 6:b.box(o+Vector3(-x+.8+(i%3)*1.5,.55+.9*int(i/3.),0.),Vector3(1.3,.85,1.1),[Color("b8694a"),Color("c9c5ba"),Color("d9b06c")][(i+k)%3])
		7:
			for i in 3:
				var p=o+Vector3(-1.8+i*1.5,0.,-.4)
				b.box(p+Vector3.UP*1.15,Vector3(1.2,2.3,1.2),[Color("2f8f7a"),Color("2f6fa8")][i%2])
				b.box(p+Vector3(0.,2.38,0.),Vector3(1.3,.16,1.3),Color("e8e4da"))
				b.box(p+Vector3(0.,1.1,.62),Vector3(.8,1.8,.05),Color("e8e4da")*.92)
		_:Quarry.digger(c,o,Basis(Vector3.UP,rng.randf()*TAU))

static func mixer(b,o:Vector3,turn:Basis,col:Color):
	for x in [3.,-1.4,-2.6]:
		for s in [-1.,1.]:b.rod(o+turn*Vector3(x,.5,s*.85),o+turn*Vector3(x,.5,s*1.15),.5,Color("1c1c1f"),8)
	b.box(o+turn*Vector3(-.2,.9,0.),Vector3(7.6,.34,1.1),Kit.DARK,turn)
	b.box(o+turn*Vector3(3.,1.8,0.),Vector3(1.8,1.9,2.2),col,turn)
	b.box(o+turn*Vector3(3.4,2.2,0.),Vector3(1.04,.7,2.24),Color("1f2a33"),turn)
	var a=o+turn*Vector3(1.4,2.,0.)
	var m=o+turn*Vector3(-.8,2.5,0.)
	var z=o+turn*Vector3(-3.4,3.,0.)
	b.rod(a,m,.8,Color("e8e4da"),10,1.35)
	b.rod(m,z,1.35,col,10,.6)
	b.rod(m-turn.x*.2,m+turn.x*.2,1.4,Color("e8e4da"),10)
	b.box(o+turn*Vector3(-3.8,1.6,0.),Vector3(.5,1.8,.8),Kit.STEEL,turn)
