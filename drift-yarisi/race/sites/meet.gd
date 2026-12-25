extends RefCounted
# Gece buluşması: alışveriş merkezinin otoparkında altı ışıklı arabalar, DJ kürsüsü, yemek
# kamyonları, neon kapılar, market arabaları, benzinlik.
const Kit=preload("res://world/kit.gd")
const L=preload("res://world/land.gd")
const NEON:=[Color("ff3f8e"),Color("3fd6ff"),Color("9a5cff"),Color("5dff9a"),Color("ffb13b"),Color("ff4a3a")]

static func build(c):
	var rng=c.rng
	var track=c.track
	c.beside([44.,20.],2,2.6,func(q,room,k):
		if room<9.:return false
		mall(c,q,minf(room,13.),k)
		return true,.05)
	c.beside([18.,12.],2,2.6,func(q,room,k):
		if room<6.4:return false
		stage(c,q,minf(room,8.),k)
		return true,.55)
	c.beside([20.,12.],1,2.6,func(q,room,_k):
		if room<6.:return false
		fuel(c,q)
		return true,.35)
	c.beside([18.,11.],16,2.2,func(q,room,k):
		if room<1.8:return false
		rows(c,q,k)
		return true)
	c.beside([9.,6.],8,2.2,func(q,room,k):
		if room<3.8:return false
		wagon(c,q,k)
		return true,.25)
	c.pack([[44.,20.],[30.,16.]],3.,3.,.4,func(q,room):
		if room<8. or track.beyond(q.get_center())<14.:return false
		mall(c,q,minf(room,rng.randf_range(8.,13.)),rng.randi()%4)
		return true)
	c.pack([[18.,11.],[12.,11.]],2.2,1.,.92,func(q,room):
		if room<1.8:return false
		rows(c,q,rng.randi()%9)
		return true)
	# Işık direkleri: neon halkalı.
	c.along_road(17.,1.3,func(p,out,i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,.5) or not c.clear_of(q,1.):return
		var b=c.at(q)
		var col=NEON[i%6]
		b.rod(p,p+Vector3.UP*4.6,.1,Kit.DARK,6)
		for k in 8:
			var a=TAU*k/8.
			Kit.glow(b,p+Vector3(cos(a)*.7,4.9+sin(a)*.7,0.),Vector3(.12,.6,.12),col,Basis(Vector3.BACK,a),.9)
		c.light(p+Vector3.UP*4.-out*1.6,col.lerp(Color(1.,.9,.8),.3))
		c.busy.append([q,.6]))
	c.sponsors(50.,1.5,true)

# Altı ışıklı, bazen kaputu açık araba.
static func ride(b,p:Vector3,turn:Basis,col:Color,neon:Color,rng,look:int):
	Kit.glow(b,p+Vector3.UP*.06,Vector3(4.9,.05,2.4),neon,turn,.85)
	Kit.car(b,p,turn,col,rng)
	match look%4:
		0:
			b.box(p+turn*Vector3(-2.05,1.3,0.),Vector3(.4,.08,1.8),Kit.DARK,turn)
			for s in [-.6,.6]:b.box(p+turn*Vector3(-2.,1.05,s),Vector3(.12,.5,.08),Kit.DARK,turn)
		1:
			b.box(p+turn*Vector3(1.05,1.42,0.),Vector3(1.3,.06,1.5),col,turn*Basis(Vector3.BACK,.9))
			b.box(p+turn*Vector3(1.5,.86,0.),Vector3(1.1,.16,1.2),Color("c9cdd0"),turn)
			Kit.glow(b,p+turn*Vector3(1.5,.96,0.),Vector3(.8,.06,.7),neon.lerp(Color.WHITE,.4),turn,.9)
		2:
			for s in [-.34,.34]:b.box(p+turn*Vector3(1.4,.83,s),Vector3(1.7,.03,.24),Color("f0ece0"),turn)
	for s in [-1.,1.]:Kit.glow(b,p+turn*Vector3(2.25,.62,s*.6),Vector3(.12,.16,.34),Color("fff1cf"),turn,.9)

static func rows(c,q:Rect2,k:int):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var n=int((q.size.x-1.)/3.1)
	for i in n+1:b.box(o+Vector3(-n*1.55+i*3.1,.03,0.),Vector3(.14,.04,q.size.y-1.4),Color("d8d3c4"))
	b.box(o+Vector3.UP*.03,Vector3(n*3.1,.04,.14),Color("d8d3c4"))
	for i in n:
		for s in [-1.,1.]:
			if rng.randf()>.78:continue
			var p=o+Vector3(-n*1.55+1.55+i*3.1,0.,s*2.6)
			var hue=NEON[(k+i+(3 if s>0. else 0))%6]
			ride(b,p,Basis(Vector3.UP,(PI*.5 if s<0. else -PI*.5)+rng.randf_range(-.04,.04)),Kit.COATS[rng.randi()%9] if rng.randf()<.6 else hue.lerp(Color("6a6a70"),.25),hue,rng,rng.randi())
			if rng.randf()<.4:c.person(p+Vector3(1.5,0.,s*.6),Basis(Vector3.UP,rng.randf()*TAU))
	c.light(o+Vector3(0.,2.,0.),NEON[k%6].lerp(Color.WHITE,.25))

# Alışveriş merkezi: neon yazılı cephe, cam giriş, damda klimalar ve levhalar.
static func mall(c,q:Rect2,high:float,k:int):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var s=Vector3(q.size.x-2.4,high-2.4,q.size.y-4.)
	o.z-=.8
	var col=[Color("b8ab96"),Color("8f98a0"),Color("a88c78")][k%3]
	var hue=NEON[(k*2)%6]
	var alt=NEON[(k*2+1)%6]
	Kit.block(b,o,s,col,Kit.TIN,rng,Basis.IDENTITY,Color("5b5e66"),false)
	var f=o+Vector3(0.,0.,s.z*.5)
	# Giriş kulesi ve cam cephe.
	b.box(f+Vector3(0.,(high-.6)*.5,.3),Vector3(10.,high-.6,1.6),col*1.12)
	Kit.glow(b,f+Vector3(0.,2.1,1.14),Vector3(7.6,3.6,.08),Color("ffe6b4"),Basis.IDENTITY,.5)
	for i in 5:b.box(f+Vector3(-3.8+i*1.9,2.1,1.2),Vector3(.12,3.7,.08),Kit.DARK)
	for e in [-1.,1.]:Kit.glow(b,f+Vector3(e*5.,(high-.6)*.5,1.12),Vector3(.18,high-.8,.12),alt,Basis.IDENTITY,.9)
	Kit.glow(b,f+Vector3(0.,high-.7,1.12),Vector3(10.,.18,.12),alt,Basis.IDENTITY,.9)
	var tip=Basis(Vector3.RIGHT,-.3)
	Kit.words(b,["MEGAMALL","REDLINE","CITY PLAZA","NIGHT MART"][k%4],f+Vector3(0.,high-2.1,1.3),1.3 if k%4!=2 else 1.05,hue.lerp(Color.WHITE,.25),tip,.95)
	var n=int((s.x*.5-6.)/4.)
	for e in [-1.,1.]:
		for i in n:
			var p=f+Vector3(e*(7.4+i*4.),0.,.1)
			var tone=NEON[(i+k+int(e>0.)*3)%6]
			Kit.glow(b,p+Vector3.UP*1.5,Vector3(3.2,2.2,.08),Color("ffe6b4") if i%2==0 else Color("cfe8ff"),Basis.IDENTITY,.4)
			b.box(p+Vector3(0.,2.9,.7),Vector3(3.6,.14,1.6),tone.lerp(Color("2b3038"),.35),Basis(Vector3.RIGHT,.2))
			Kit.words(b,["SUSHI","DONER","ARCADE","SHOES","PIZZA","VINYL","BOOKS","CAFE"][(i*3+k+int(e>0.))%8],p+Vector3(0.,3.7,.1),.8,tone.lerp(Color.WHITE,.2),Basis.IDENTITY,.95)
	# Dam.
	for i in 7:
		var p=o+Vector3(rng.randf_range(-.44,.44)*s.x,s.y,rng.randf_range(-.36,.16)*s.z)
		b.box(p+Vector3.UP*.6,Vector3(2.4,1.2,1.8),Color("a9adaf"))
		b.rod(p+Vector3.UP*1.2,p+Vector3.UP*1.26,.7,Kit.DARK,9)
	for i in 3:
		var p=o+Vector3((i-1)*s.x*.3,s.y+.1,-s.z*.12)
		Kit.glow(b,p+Vector3.UP*.4,Vector3(4.4,.6,2.2),Color("bfe4f0"),Basis.IDENTITY,.4)
		for x in 4:b.box(p+Vector3(-1.6+x*1.1,.74,0.),Vector3(.1,.1,2.3),Kit.DARK)
	c.light(f+Vector3(0.,3.,4.),hue.lerp(Color(1.,.9,.7),.5))
	for e in [-1.,1.]:c.light(f+Vector3(e*(8.+n*1.5),2.6,2.6),Color(1.,.88,.66))
	# Market arabaları.
	for i in 6:
		var p=f+Vector3(5.8+i*.5,0.,1.9)
		b.box(p+Vector3.UP*.7,Vector3(.4,.5,.9),Color("c3c8cc"))
		b.box(p+Vector3(0.,1.05,.5),Vector3(.44,.08,.1),NEON[5])

# DJ kürsüsü: ekran duvarı, hoparlörler, kalabalık.
static func stage(c,q:Rect2,high:float,k:int):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())+Vector3(0.,0.,-2.4)
	b.box(o+Vector3.UP*.6,Vector3(14.,1.2,5.4),Color("23262e"))
	Kit.glow(b,o+Vector3(0.,1.1,2.74),Vector3(14.,.14,.1),NEON[k%6],Basis.IDENTITY,.9)
	var tall=high-2.2
	for x in 8:
		for y in 4:Kit.glow(b,o+Vector3(-4.2+x*1.2,1.5+(y+.5)*tall/4.,-2.2),Vector3(1.12,tall/4.-.08,.2),NEON[(x+y*2+k)%6].lerp(Color("20222c"),.15+.5*float((x*3+y*5)%4==0)),Basis.IDENTITY,.95)
	for s in [-1.,1.]:
		for i in 3:
			b.box(o+Vector3(s*6.,1.9+i*1.35,-1.),Vector3(1.6,1.3,1.4),Color("16181c"))
			b.rod(o+Vector3(s*6.,1.9+i*1.35,-.3),o+Vector3(s*6.,1.9+i*1.35,-.26),.5,Color("4a4f58"),10)
		Kit.lattice(b,o+Vector3(s*6.8,1.2,1.8),o+Vector3(s*6.8,high-.4,1.8),.6,Color("c3c8cc"))
	Kit.lattice(b,o+Vector3(-6.8,high-.5,1.8),o+Vector3(6.8,high-.5,1.8),.6,Color("c3c8cc"))
	for i in 7:Kit.glow(b,o+Vector3(-6.+i*2.,high-1.,1.9),Vector3(.5,.5,.5),NEON[(i+k)%6],Basis(Vector3.RIGHT,.5),.95)
	b.box(o+Vector3(0.,1.8,.4),Vector3(3.4,1.2,1.1),Color("2b3038"))
	Kit.glow(b,o+Vector3(0.,1.8,.98),Vector3(3.,.8,.06),NEON[(k+1)%6],Basis.IDENTITY,.95)
	for x in [-.9,.9]:b.rod(o+Vector3(x,2.42,.4),o+Vector3(x,2.5,.4),.42,Color("16181c"),10)
	c.person(o+Vector3(0.,1.2,-.5),Basis.IDENTITY)
	for i in 34:c.person(o+Vector3(rng.randf_range(-7.4,7.4),0.,rng.randf_range(3.4,7.6)),Basis(Vector3.UP,PI))
	c.light(o+Vector3(-3.,3.4,5.),NEON[k%6])
	c.light(o+Vector3(3.,3.4,5.),NEON[(k+1)%6])

# Yemek kamyonu: açık tezgâh, ampul dizisi, masalar.
static func wagon(c,q:Rect2,k:int):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())+Vector3(0.,0.,-1.)
	var col=[Color("d8432f"),Color("2f9a86"),Color("e8b03a"),Color("7a4fb0"),Color("e07fa8")][k%5]
	for x in [-2.,2.2]:
		for s in [-1.,1.]:b.rod(o+Vector3(x,.45,s*.9),o+Vector3(x,.45,s*1.15),.45,Color("1c1c1f"),8)
	b.box(o+Vector3(-.4,1.9,0.),Vector3(5.8,2.5,2.3),col)
	b.box(o+Vector3(3.,1.5,0.),Vector3(1.2,1.7,2.2),col*.92)
	b.box(o+Vector3(3.3,1.9,0.),Vector3(.7,.7,2.24),Color("1f2a33"))
	Kit.glow(b,o+Vector3(-.6,2.,1.17),Vector3(3.8,1.1,.06),Color("ffe2ac"),Basis.IDENTITY,.7)
	b.box(o+Vector3(-.6,1.35,1.5),Vector3(4.,.12,.7),Color("e8e4da"))
	for i in 6:b.box(o+Vector3(-2.4+i*.72,2.9,1.8),Vector3(.72,.08,1.4),col if i%2==0 else Color("f0ece0"),Basis(Vector3.RIGHT,.25))
	b.box(o+Vector3(-.4,3.2,0.),Vector3(5.9,.1,2.4),Color("e8e4da"))
	b.box(o+Vector3(1.2,3.5,-.4),Vector3(.9,.6,.9),Color("a9adaf"))
	var text=["TACO","BURGER","KEBAP","RAMEN","WAFFLE"][k%5]
	Kit.board(b,o+Vector3(-1.2,3.3,-.2),[text,Color("20262e"),NEON[k%6].lerp(Color.WHITE,.3)],1.3,Basis.IDENTITY,0.,.5,true)
	for i in 3:
		var p=o+Vector3(-3.+i*2.6,0.,3.1)
		b.rod(p,p+Vector3.UP*.9,.4,Color("c3c8cc"),8)
		if rng.randf()<.8:c.person(p+Vector3(.9,0.,0.),Basis(Vector3.UP,rng.randf()*TAU))
	c.light(o+Vector3(0.,2.4,3.),Color(1.,.84,.56))

static func fuel(c,q:Rect2):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	for x in [-1.,1.]:
		for z in [-1.,1.]:b.rod(o+Vector3(x*6.,0.,z*2.8),o+Vector3(x*6.,4.8,z*2.8),.2,Color("e8e4da"),6)
	b.box(o+Vector3.UP*5.,Vector3(17.,.7,9.6),Color("e8e4da"))
	for i in 4:Kit.glow(b,o+[Vector3(0.,5.,4.84),Vector3(0.,5.,-4.84),Vector3(8.54,5.,0.),Vector3(-8.54,5.,0.)][i],Vector3(17.1 if i<2 else .1,.3,.1 if i<2 else 9.7),NEON[1],Basis.IDENTITY,.95)
	Kit.words(b,"FUEL 24",o+Vector3(0.,5.38,0.),2.4,Color("d8432f"),Basis(Vector3.RIGHT,-PI*.5+.02),.8)
	for x in 3:
		b.box(o+Vector3((x-1)*5.,.8,0.),Vector3(.9,1.7,.8),Color("d8432f"))
		Kit.glow(b,o+Vector3((x-1)*5.,1.3,.42),Vector3(.6,.4,.04),Color("eafcff"),Basis.IDENTITY,.9)
	for i in 2:ride(b,o+Vector3(-2.6+i*5.,0.,2.2),Basis.IDENTITY,Kit.COATS[rng.randi()%9],NEON[i*2],rng,i)
	for x in [-5.,5.]:c.light(o+Vector3(x,3.8,1.),Color(.9,.96,1.))
