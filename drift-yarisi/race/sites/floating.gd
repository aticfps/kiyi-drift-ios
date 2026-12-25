extends RefCounted
# Yüzen pazar: kızıl yelpaze yelkenli tekneler, meyve yüklü kayıklar, su havuzlarında pazar, kazıklı
# evler, iplikte kuruyan kumaşlar, baharat sepetleri, ejder kayığı, fener dizileri.
const Kit=preload("res://world/kit.gd")
const L=preload("res://world/land.gd")
const Temple=preload("res://race/sites/temple.gd")
const Lantern=preload("res://race/sites/lantern.gd")
const RED:=Color("b8382c")
const WOOD:=[Color("7a5338"),Color("8f6646"),Color("634430")]
const THATCH:=Color("c0a060")
const FRUIT:=[Color("f0a030"),Color("d83a3a"),Color("7ab83e"),Color("f0d048"),Color("8a4a9a"),Color("e87048")]
const SILK:=[Color("d8406a"),Color("e8902e"),Color("3a8ab0"),Color("e8c84a"),Color("4a9a6a"),Color("8a5ab8")]
const WATER:=Color("2f6f72")

static func build(c):
	var track=c.track
	var dry=func(q)->bool:return track.shore(q.get_center())>15.
	bay(c)
	c.beside([22.,14.],9,2.6,func(q,room,k):
		if room<4.6 or not dry.call(q):return false
		basin(c,q,minf(room,7.),k)
		return true,.2,61)
	c.beside([14.,12.],7,2.6,func(q,room,k):
		if room<7. or not dry.call(q):return false
		stilt(c,q,minf(room,10.),k)
		return true,.35,41)
	c.beside([18.,9.],2,2.6,func(q,room,k):
		if room<4.6 or not dry.call(q):return false
		dragon(c,q,k)
		return true,.6,61)
	c.beside([13.,11.],2,2.6,func(q,room,k):
		if room<9. or not dry.call(q):return false
		gate(c,q,minf(room,14.),k)
		return true,.85,61)
	c.beside([13.,9.],4,2.6,func(q,room,k):
		if room<5.4 or not dry.call(q):return false
		silks(c,q,minf(room,7.),k)
		return true,.5,31)
	c.pack([[14.,12.],[10.,8.],[7.,6.]],2.6,2.4,.3,func(q,room):
		if room<3. or not dry.call(q) or track.beyond(q.get_center())>31.:return false
		var k=c.rng.randi()%30
		if q.size.x>13.:
			if room>7.:stilt(c,q,minf(room,9.4),k)
			else:return false
		elif q.size.x>9.:
			if k%3==0 and room>5.4:silks(c,q,minf(room,6.6),k)
			else:stall(c,q,k)
		elif k%2==0:baskets(c,q,k)
		else:pots(c,q,k)
		return true)
	# İki direk arasında fenerler.
	c.along_road(17.,1.3,func(p,out,i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,.6):return
		var b=c.at(q)
		var t=Basis(Vector3.UP.cross(out),Vector3.UP,out)
		b.rod(p,p+Vector3.UP*4.6,.13,WOOD[0],6)
		b.box(p+Vector3.UP*4.4,Vector3(2.6,.14,.14),WOOD[0],t)
		for s in [-1.1,1.1]:
			b.rod(p+t.x*s+Vector3.UP*4.4,p+t.x*s+Vector3.UP*3.9,.03,Kit.DARK,3)
			Lantern.lamp(b,p+t.x*s+Vector3.UP*3.4,.42,[Color("ff7a3a"),Color("ffc24a"),Color("ff5a5a")][i%3])
		c.light(p-out*.7+Vector3.UP*3.4,Color(1.,.68,.38))
		c.busy.append([q,1.2]))
	c.along_road(8.,2.,func(p,out,i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,1.2):return
		var b=c.at(q)
		var t=Basis(Vector3.UP.cross(out),Vector3.UP,out)
		match i%5:
			0,3:
				for k in 3:heap(b,p+t*Vector3(k*1.2-1.2,0.,.2*(k%2)),.56,FRUIT[(i+k)%6])
			1:
				for k in 2:trader(c,p+t*Vector3(k*1.2-.6,0.,.2),Basis(t.x,Vector3.UP,-out),i+k)
			2:
				for k in 4:b.rod(p+t*Vector3(k*.7-1.05,0.,.2*(k%2)),p+t*Vector3(k*.7-1.05,1.+.3*(k%2),.2*(k%2)),.32,Color("9a5a3a")*(1.+.1*(k%2)),9,.2)
			_:
				b.box(p+Vector3.UP*.5,Vector3(2.8,1.,1.),WOOD[1],t)
				for k in 4:b.box(p+t*Vector3(-1.+k*.66,1.1,0.),Vector3(.56,.3,.8),SILK[(i+k)%6],t)
		c.busy.append([q,1.5]))
	c.sponsors(120.,1.4,true)

# Hasır şapkalı satıcı.
static func trader(c,p:Vector3,t:Basis,k:int):
	var b=c.at(Vector2(p.x,p.z))
	b.rod(p,p+Vector3.UP*1.1,.3,SILK[k%6],7,.22)
	b.box(p+Vector3.UP*1.2,Vector3(.5,.5,.3),SILK[k%6]*1.08,t)
	b.box(p+Vector3.UP*1.56,Vector3(.26,.26,.26),Color("c98f68"),t)
	b.rod(p+Vector3.UP*1.64,p+Vector3.UP*2.,.62,Color("e0c480"),10,.03)

static func heap(b,p:Vector3,r:float,col:Color):
	b.rod(p,p+Vector3.UP*.5,r*.8,Color("b88a54"),9,r)
	b.rod(p+Vector3.UP*.5,p+Vector3.UP*.56,r*1.06,Color("94683c"),9)
	b.rod(p+Vector3.UP*.54,p+Vector3.UP*.96,r*.94,col,8,r*.24)
	for i in 5:b.box(p+Vector3(cos(i*1.26)*r*.5,.8,sin(i*1.26)*r*.5),Vector3(.24,.24,.24),col*(1.12 if i%2==0 else .9),Basis(Vector3.UP,i))

# Uzun kayık: kalkık uçlar, içinde sepetler, kürekçi. Kendi düğümünde ya da yerde.
static func canoe(b,o:Vector3,t:Basis,k:int):
	for i in 7:
		var u=i/6.*2.-1.
		var y=.36+.6*pow(absf(u),3.)
		var w=1.5*(1.-.62*pow(absf(u),2.))
		for s in [-1.,1.]:b.box(o+t*Vector3(u*3.4,y,s*w*.5),Vector3(1.24,.56,.12),WOOD[(k+i)%2] if s>0. else WOOD[2],t*Basis(Vector3.BACK,.5*pow(u,3.)))
		if absf(u)<.9:b.box(o+t*Vector3(u*3.4,y-.2,0.),Vector3(1.2,.12,w),WOOD[2],t)
	for i in 4:heap(b,o+t*Vector3(-2.+i*1.05,.24,0.),.46,FRUIT[(k+i)%6])
	var p=o+t*Vector3(2.4,.6,0.)
	b.rod(p,p+Vector3.UP*.8,.28,SILK[k%6],7,.2)
	b.box(p+Vector3.UP*1.04,Vector3(.24,.26,.24),Color("c98f68"),t)
	b.rod(p+Vector3.UP*1.12,p+Vector3.UP*1.46,.6,Color("e0c480"),10,.03)
	b.rod(p+t*Vector3(-.2,.6,.3),p+t*Vector3(.7,-.5,1.5),.05,WOOD[1],4)
	if k%3==0:
		# Hasır tente.
		for i in 5:
			var a=PI*(i+.5)/5.
			b.box(o+t*Vector3(-2.7,.7+.9*sin(a),cos(a)*.7),Vector3(1.8,.08,.56),THATCH*(1. if i%2==0 else .9),t*Basis(Vector3.RIGHT,PI*.5-a))

static func basin(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var w=q.size.x-1.6
	var d=q.size.y-1.6
	b.box(o+Vector3.UP*.2,Vector3(w,.4,d),Color("7f7a70"))
	b.box(o+Vector3.UP*.24,Vector3(w-1.4,.4,d-1.4),WATER)
	for i in 10:b.box(o+Vector3(-w*.4+i*w*.09,.46,sin(i*2.3+k)*d*.32),Vector3(1.5,.02,.12),WATER*1.5)
	for i in 4:
		var p=Vector3(-w*.27+(i%2)*w*.52,.3,-d*.24+int(i/2.)*d*.46)
		var node=Node3D.new()
		node.position=o+p
		c.add_child(node)
		var g=c.batch()
		canoe(g,Vector3.ZERO,Basis(Vector3.UP,.24*sin(i*2.+k)),k+i)
		g.put(node,c.objects)
		c.waves.append([node,i*1.7+k,.025,node.position.y])
	# İskele ve tezgâh tentesi.
	for i in 5:b.box(o+Vector3(-1.+i*.5,.6,d*.5-.6),Vector3(.44,.12,3.),WOOD[i%2+0])
	for i in 6:b.rod(o+Vector3(-w*.5+w*i/5.,0.,-d*.5+.2),o+Vector3(-w*.5+w*i/5.,2.6,-d*.5+.2),.1,WOOD[0],5)
	for i in 10:b.box(o+Vector3(-w*.5+w*(i+.5)/10.,2.5,-d*.5+.7),Vector3(w/10.,.08,2.),SILK[(k+i%2*2)%6],Basis(Vector3.RIGHT,.3))
	for i in 5:heap(b,o+Vector3(-w*.4+i*w*.2,.4,-d*.5+.8),.5,FRUIT[(k+i)%6])
	if high>4.:
		for i in 7:
			var u=i/6.
			var p=o+Vector3(-w*.5+w*u,4.-1.1*sin(PI*u),d*.5-.3)
			Lantern.lamp(b,p,.34,[Color("ff7a3a"),Color("ffc24a"),Color("ff5a5a")][(i+k)%3])
			if i<6:b.rod(p+Vector3.UP*.4,o+Vector3(-w*.5+w*(u+1./6.),4.4-1.1*sin(PI*(u+1./6.)),d*.5-.3),.03,Kit.DARK,3)
		for s in [-1.,1.]:b.rod(o+Vector3(s*w*.5,0.,d*.5-.3),o+Vector3(s*w*.5,4.7,d*.5-.3),.14,WOOD[0],6)
	c.light(o+Vector3(0.,3.,d*.5),Color(1.,.66,.38))

# Kazıklar üstünde ahşap ev: sundurma, saz dam, merdiven, altında kayık.
static func stilt(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=c.pad(q)-Vector3.UP*.3
	var w=q.size.x-4.
	var d=q.size.y-5.
	var up=clampf(high*.24,1.6,2.4)
	var h=minf(2.8,high*.32)
	for x in 4:
		for z in 3:b.rod(o+Vector3(-w*.5-.6+(w+1.2)*x/3.,-.8,-d*.5-.4+(d+2.2)*z/2.),o+Vector3(-w*.5-.6+(w+1.2)*x/3.,up,-d*.5-.4+(d+2.2)*z/2.),.18,WOOD[2],6)
	b.box(o+Vector3(0.,up,.7),Vector3(w+2.,.24,d+3.2),WOOD[1])
	var wall=[WOOD[0]*1.1,Color("3f7a78"),Color("a8503c"),Color("c89a4a")][k%4]
	b.box(o+Vector3(0.,up+h*.5,-.4),Vector3(w,h,d),wall)
	for i in int(w/.7):b.box(o+Vector3(-w*.5+.35+i*.7,up+h*.5,d*.5-.38),Vector3(.06,h,.05),wall*.8)
	b.box(o+Vector3(w*.16,up+1.1,d*.5-.36),Vector3(1.3,2.2,.08),WOOD[2])
	for x in [-.3,.42]:
		b.box(o+Vector3(w*x,up+1.5,d*.5-.36),Vector3(1.5,1.2,.08),WOOD[2])
		Kit.glow(b,o+Vector3(w*x,up+1.5,d*.5-.31),Vector3(1.2,.9,.06),Color("ffc470"),Basis.IDENTITY,.4)
	if k%3==0:Temple.roof(b,o+Vector3(0.,up+h,-.1),w*.5+1.3,d*.5+1.5,minf(2.4,high-up-h-.6),Color("7a4036"))
	else:
		var y=up+h
		var r=minf(2.6,high-up-h-.4)
		var x=w*.5+1.2
		var z=d*.5+1.5
		var e=o+Vector3(0.,y-.2,-.1)
		b.quad(e+Vector3(-x,0.,z),e+Vector3(-x+.8,r,0.),e+Vector3(x-.8,r,0.),e+Vector3(x,0.,z),THATCH)
		b.quad(e+Vector3(x,0.,-z),e+Vector3(x-.8,r,0.),e+Vector3(-x+.8,r,0.),e+Vector3(-x,0.,-z),THATCH*.84)
		b.tri(e+Vector3(x,0.,z),e+Vector3(x-.8,r,0.),e+Vector3(x,0.,-z),THATCH*.92)
		b.tri(e+Vector3(-x,0.,-z),e+Vector3(-x+.8,r,0.),e+Vector3(-x,0.,z),THATCH*.92)
		for i in 5:b.box(e+Vector3(0.,r*(i+.3)/5.+.06,z*(1.-(i+.3)/5.)),Vector3(x*1.9-.3*i,.12,.16),THATCH*(.82 if i%2==0 else 1.1),Basis(Vector3.RIGHT,atan2(r,z)))
		b.box(e+Vector3(0.,r+.08,0.),Vector3(x*2.-1.4,.3,.5),THATCH*.7)
	for i in 7:
		if i==3:continue
		b.rod(o+Vector3(-w*.5-.8+(w+1.6)*i/6.,up,d*.5+2.1),o+Vector3(-w*.5-.8+(w+1.6)*i/6.,up+.9,d*.5+2.1),.07,WOOD[0],4)
	for s in [-1.,1.]:b.box(o+Vector3(s*(w*.27+.4),up+.9,d*.5+2.1),Vector3(w*.42,.1,.1),WOOD[0])
	for i in 4:b.box(o+Vector3(0.,up*(1.-(i+.6)/4.5),d*.5+2.3+i*.36),Vector3(1.4,.1,.36),WOOD[1])
	Lantern.lamp(b,o+Vector3(-w*.3,up+1.8,d*.5+1.8),.4,Color("ff7a3a"))
	Lantern.lamp(b,o+Vector3(w*.4,up+1.8,d*.5+1.8),.4,Color("ffc24a"))
	trader(c,o+Vector3(-w*.2,up+.12,d*.5+1.),Basis.IDENTITY,k)
	c.light(o+Vector3(0.,up+2.,d*.5+2.8),Color(1.,.7,.4))

# Kızağında ejder kayığı.
static func dragon(c,q:Rect2,k:int):
	var b=c.at(q.get_center())
	var o=c.pad(q)-Vector3.UP*.1
	var way=1. if k%2==0 else -1.
	var gold=Color("f0c040")
	for x in [-4.,0.,4.]:b.box(o+Vector3(x,.3,0.),Vector3(.5,.6,3.),WOOD[2])
	for i in 11:
		var u=i/10.*2.-1.
		var y=1.+.5*pow(absf(u),3.)
		var w=1.8*(1.-.5*u*u)
		b.box(o+Vector3(u*6.4*way,y,0.),Vector3(1.4,.8,w),RED if i%2==0 else Color("2f8a6a"),Basis(Vector3.BACK,.3*pow(u,3.)*way))
		b.box(o+Vector3(u*6.4*way,y+.42,0.),Vector3(1.4,.12,w+.16),gold,Basis(Vector3.BACK,.3*pow(u,3.)*way))
		if absf(u)<.7 and i%2==1:
			for z in [-1.,1.]:b.rod(o+Vector3(u*6.4*way,1.5,z*.4),o+Vector3((u*6.4-.8)*way,.5,z*2.6),.06,WOOD[1],4)
	var h=o+Vector3(7.*way,2.4,0.)
	b.rod(o+Vector3(6.2*way,1.4,0.),h,.6,RED,9,.5)
	b.box(h+Vector3(.4*way,.4,0.),Vector3(1.8,1.,1.1),RED)
	b.box(h+Vector3(1.3*way,.1,0.),Vector3(1.1,.4,.9),gold)
	b.box(h+Vector3(1.2*way,-.3,0.),Vector3(.9,.2,.8),RED*.8)
	for z in [-1.,1.]:
		b.box(h+Vector3(.6*way,.9,z*.44),Vector3(.4,.4,.3),Color("f6f2e6"))
		b.box(h+Vector3(.72*way,.94,z*.52),Vector3(.2,.24,.2),Kit.DARK)
		b.rod(h+Vector3(-.1*way,.9,z*.3),h+Vector3(-1.2*way,1.9,z*.7),.13,gold,5,.03)
		b.rod(h+Vector3(1.6*way,.1,z*.4),h+Vector3(2.1*way,.6,z*1.1),.05,gold,4)
	for i in 5:b.box(h+Vector3((-.5-.3*i)*way,.5-.4*i,0.),Vector3(.3,.6,1.2-.1*i),Color("f08a2e"))
	b.rod(o+Vector3(-6.4*way,1.5,0.),o+Vector3(-7.6*way,3.4,0.),.4,RED,7,.1)
	b.rod(o+Vector3(1.6*way,1.6,0.),o+Vector3(1.6*way,2.3,0.),.6,RED,12)
	b.rod(o+Vector3(1.6*way,2.3,0.),o+Vector3(1.6*way,2.36,0.),.62,Color("f0e4c8"),12)
	for i in 2:trader(c,o+Vector3(-2.+i*5.,0.,3.),Basis.IDENTITY,k+i)
	c.light(o+Vector3(0.,3.,3.),Color(1.,.7,.42))

static func gate(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=c.pad(q)-Vector3.UP*.2
	var h=high-4.4
	for x in [-4.6,-1.7,1.7,4.6]:
		b.rod(o+Vector3(x,-.4,0.),o+Vector3(x,h*(1. if absf(x)<2. else .8),0.),.36,RED,9)
		b.box(o+Vector3(x,.3,0.),Vector3(1.2,.8,1.2),Color("8f8b84"))
	b.box(o+Vector3(0.,h*.78,0.),Vector3(11.,.5,.7),RED*.9)
	b.box(o+Vector3(0.,h*.92,.1),Vector3(4.6,1.5,.4),Color("23465a"))
	Kit.words(b,"REDSAIL",o+Vector3(0.,h*.92,.34),.72,Color("f0c040"),Basis.IDENTITY,.9)
	Temple.roof(b,o+Vector3(0.,h+.4,0.),3.8,2.4,2.2,Color("2f6a64"))
	for s in [-1.,1.]:Temple.roof(b,o+Vector3(s*4.2,h*.84,0.),2.1,1.9,1.4,Color("2f6a64"))
	for x in [-3.2,0.,3.2]:Lantern.lamp(b,o+Vector3(x,h*.6,.3),.6,Color("ff6a3a"))
	for s in [-1.,1.]:heap(b,o+Vector3(s*5.8,0.,2.6),.7,FRUIT[(k+int(s)+2)%6])
	for i in 2:trader(c,o+Vector3(-1.+i*2.2,0.,2.6),Basis.IDENTITY,k+i)
	c.light(o+Vector3(0.,h*.6,2.6),Color(1.,.62,.36)*1.2)

# Boyanmış kumaşlar iplerde kurur.
static func silks(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=c.pad(q)-Vector3.UP*.1
	var w=q.size.x-2.
	var h=high-1.6
	for r in 2:
		var z=-2.+r*3.2
		var y=h*(1.-.24*r)
		for i in 4:b.rod(o+Vector3(-w*.5+w*i/3.,0.,z),o+Vector3(-w*.5+w*i/3.,y+.2,z),.11,WOOD[0],5)
		b.rod(o+Vector3(-w*.5-.3,y,z),o+Vector3(w*.5+.3,y,z),.08,WOOD[1],5)
		var n=int(w/1.2)
		for i in n:
			var x=-w*.5+w*(i+.5)/n
			var col=SILK[(i+k+r*2)%6]
			var t=Basis(Vector3.RIGHT,.16+.08*sin(i*1.9))
			b.box(o+Vector3(x,y*.56,z+.3),Vector3(w/n-.16,y*.84,.06),col,t)
			b.box(o+Vector3(x,y*.2,z+.42),Vector3(w/n-.16,.24,.08),col.lerp(Color.WHITE,.4),t)
	for i in 3:
		var p=o+Vector3(-w*.3+i*w*.3,0.,q.size.y*.5-1.1)
		b.rod(p,p+Vector3.UP*.7,.6,WOOD[2],10)
		b.rod(p+Vector3.UP*.7,p+Vector3.UP*.74,.5,SILK[(k+i*2)%6],10)
	trader(c,o+Vector3(w*.44,0.,2.6),Basis.IDENTITY,k)

static func stall(c,q:Rect2,k:int):
	var b=c.at(q.get_center())
	var o=c.pad(q)-Vector3.UP*.1
	var w=q.size.x-2.
	b.box(o+Vector3(0.,.6,.6),Vector3(w,.24,2.2),WOOD[1])
	for x in 3:b.box(o+Vector3((x-1)*w*.44,.3,.6),Vector3(.24,.6,1.8),WOOD[2])
	for i in 5:heap(b,o+Vector3(-w*.4+i*w*.2,.7,.7+.2*(i%2)),.54,FRUIT[(i+k)%6])
	for s in [-1.,1.]:
		b.rod(o+Vector3(s*w*.5,0.,1.8),o+Vector3(s*w*.5,2.5,1.8),.1,WOOD[0],5)
		b.rod(o+Vector3(s*w*.5,0.,-1.6),o+Vector3(s*w*.5,3.1,-1.6),.1,WOOD[0],5)
	for i in 8:b.box(o+Vector3(-w*.5+w*(i+.5)/8.,2.8,.2),Vector3(w/8.,.08,3.9),SILK[k%6] if i%2==0 else Color("f0e4c8"),Basis(Vector3.RIGHT,.17))
	trader(c,o+Vector3(-.6,0.,-.9),Basis.IDENTITY,k)
	trader(c,o+Vector3(1.4,0.,2.8),Basis(Vector3.UP,PI),k+1)
	Lantern.lamp(b,o+Vector3(0.,2.1,2.1),.36,Color("ffb04a"))
	c.light(o+Vector3(0.,2.,2.6),Color(1.,.72,.42)*.8)

static func baskets(c,q:Rect2,k:int):
	var b=c.at(q.get_center())
	var o=c.pad(q)-Vector3.UP*.1
	b.box(o+Vector3.UP*.08,Vector3(5.6,.12,4.6),THATCH*.9)
	for i in 9:heap(b,o+Vector3(-1.7+(i%3)*1.7,.1,-1.3+int(i/3.)*1.3),.56,FRUIT[(i*2+k)%6])

static func pots(c,q:Rect2,k:int):
	var b=c.at(q.get_center())
	var o=c.pad(q)-Vector3.UP*.1
	for i in 8:
		var p=o+Vector3(-2.2+(i%4)*1.45,0.,-1.1+int(i/4.)*1.7)
		var s=.7+.24*((i+k)%3)
		var col=[Color("9a5a3a"),Color("4a6a7a"),Color("b88a54")][(i+k)%3]
		b.rod(p,p+Vector3.UP*.7*s,.4*s,col,9,.66*s)
		b.rod(p+Vector3.UP*.7*s,p+Vector3.UP*1.4*s,.66*s,col*1.06,9,.36*s)
		b.rod(p+Vector3.UP*1.4*s,p+Vector3.UP*1.54*s,.44*s,col*.84,9)

# Kızıl yelpaze yelkenli büyük tekne; kendi düğümünde sallanır.
static func junk(b,s:float,k:int):
	for i in 9:
		var u=i/8.*2.-1.
		var y=.9+1.5*pow(maxf(0.,-u),2.)+.9*pow(maxf(0.,u),3.)
		var w=3.6*(1.-.5*pow(absf(u),3.))
		b.box(Vector3(u*6.6,y*.5-.4,0.)*s,Vector3(1.68,y+.8,w)*s,WOOD[(i+k)%2] if i%3!=0 else WOOD[2])
		b.box(Vector3(u*6.6,y+.08,0.)*s,Vector3(1.7,.2,w+.2)*s,Color("c89a4a"))
	b.box(Vector3(-5.2,3.4,0.)*s,Vector3(3.,1.9,2.6)*s,WOOD[1])
	b.box(Vector3(-5.2,4.5,0.)*s,Vector3(3.8,.3,3.4)*s,Color("2f6a64"))
	Kit.glow(b,Vector3(-5.2,3.5,1.32)*s,Vector3(1.8,.9,.06)*s,Color("ffc470"),Basis.IDENTITY,.6)
	for m in [[-1.6,9.6,4.8],[3.4,7.6,3.8]]:
		var x:float=m[0]
		var h:float=m[1]
		var w:float=m[2]
		b.rod(Vector3(x,.8,0.)*s,Vector3(x,h+.6,0.)*s,.18*s,WOOD[2],6,.1*s)
		var lean=Basis(Vector3.RIGHT,-.36)
		for r in 6:
			var u=r/6.
			var y=lerpf(2.2,h-1.,u)
			var a=w*(1.-.36*u*u)
			var e=w*(1.-.36*pow((r+1)/6.,2.))
			var y1=lerpf(2.2,h-1.,(r+1)/6.)
			var f=func(px:float,py:float)->Vector3:return (Vector3(x,2.2,.2)+lean*Vector3(px,py-2.2,0.))*s
			var col=RED*(1.08 if r%2==0 else .94)
			b.quad(f.call(-a*.36,y),f.call(-e*.36,y1),f.call(e*.64,y1+.5),f.call(a*.64,y+.3),col)
			b.quad(f.call(a*.64,y+.3),f.call(e*.64,y1+.5),f.call(-e*.36,y1),f.call(-a*.36,y),col*.8)
			b.rod(f.call(-a*.36,y),f.call(a*.64,y+.3),.07*s,Color("e0b060"),4)
	b.rod(Vector3(-6.9,3.,0.)*s,Vector3(-7.2,4.8,0.)*s,.06*s,WOOD[2],4)
	for i in 4:heap(b,Vector3(-3.+i*1.9,1.1,.9)*s,.5*s,FRUIT[(i+k)%6])

# Koy: rıhtım, demirli kızıl yelkenliler, kıyıda dizili kayıklar.
static func bay(c):
	var rng=c.rng
	var track=c.track
	var sea:float=c.data.sea
	var x0:float=track.box.position.x
	var x1:float=track.box.end.x
	for i in 6:
		var node=Node3D.new()
		node.position=Vector3(lerpf(x0,x1,(i+.5)/6.)+rng.randf_range(-5.,5.),-.9,sea-rng.randf_range(13.,24.))
		node.basis=Basis(Vector3.UP,rng.randf_range(-.3,.3))
		c.add_child(node)
		var g=c.batch()
		junk(g,rng.randf_range(.86,1.14),i)
		g.put(node,c.objects)
		c.waves.append([node,i*1.3,.035,-.9])
	for i in 16:
		var x=lerpf(x0,x1,(i+.5)/16.)
		var z=sea-rng.randf_range(4.,7.6)
		var node=Node3D.new()
		node.position=Vector3(x,-.9,z)
		c.add_child(node)
		var g=c.batch()
		canoe(g,Vector3.ZERO,Basis(Vector3.UP,rng.randf_range(-.5,.5)),i)
		g.put(node,c.objects)
		c.waves.append([node,i*.9,.06,-.9])
	# Kıyı boyunca parça parça iskeleler.
	for i in 7:
		var x=lerpf(x0,x1,(i+.2)/7.)
		var b=c.at(Vector2(x,sea-3.))
		for j in 8:b.box(Vector3(x,.6,sea+3.-j*1.2),Vector3(2.4,.18,1.1),WOOD[j%2])
		for j in 4:
			for s in [-1.,1.]:b.rod(Vector3(x+s*1.2,-2.,sea+2.-j*2.6),Vector3(x+s*1.2,1.2,sea+2.-j*2.6),.14,WOOD[2],5)
		b.rod(Vector3(x,.6,sea-5.2),Vector3(x,3.6,sea-5.2),.12,WOOD[0],5)
		Lantern.lamp(b,Vector3(x,3.,sea-4.7),.46,[Color("ff7a3a"),Color("ffc24a")][i%2])
		c.light(Vector3(x,2.6,sea-3.),Color(1.,.66,.38))
