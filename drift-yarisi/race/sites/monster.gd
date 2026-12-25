extends RefCounted
# Canavar kamyon arenası: dev tekerlekli kamyonlar, ezilmiş araba sıraları, okul otobüsü rampası,
# lastik kuleleri, alev makineleri, tribünler, vinçte sallanan hurda.
const Kit=preload("res://world/kit.gd")
const L=preload("res://world/land.gd")
const Stadium=preload("res://race/sites/stadium.gd")
const PAINT:=[Color("6fd03a"),Color("d8322c"),Color("f0a828"),Color("7a4ad0"),Color("2f8fd8"),Color("e85a9a")]
const MUD:=[Color("6e4e34"),Color("7d5a3c"),Color("5e4230")]
const TYRE:=Color("1d1d21")

static func build(c):
	var rng=c.rng
	var track=c.track
	c.beside([26.,14.],3,2.8,func(q,room,k):
		if room<7.:return false
		Stadium.bowl(c,q,minf(room,9.),k)
		return true,.2,61)
	c.beside([20.,12.],1,2.8,func(q,room,_k):
		if room<9.:return false
		board(c,q,minf(room,13.))
		return true,.05,61)
	c.beside([24.,12.],5,2.8,func(q,room,k):
		if room<7.:return false
		jump(c,q,minf(room,10.),k)
		return true,.5,41)
	c.beside([13.,10.],8,2.6,func(q,room,k):
		if room<5.4:return false
		stand(c,q,k)
		return true,.8,31)
	c.beside([12.,12.],2,2.6,func(q,room,k):
		if room<11.:return false
		crane(c,q,minf(room,16.),k)
		return true,.35,41)
	c.beside([9.,9.],7,2.6,func(q,room,k):
		if room<5.:return false
		tower(c,q,minf(room,9.),k)
		return true,.1)
	c.pack([[20.,11.],[13.,10.],[9.,8.]],3.,2.4,.36,func(q,room):
		if track.beyond(q.get_center())>34.:return false
		var k=rng.randi()%24
		if q.size.x>18.:
			if room>7. and k%2==0:jump(c,q,minf(room,9.),k)
			else:wrecks(c,q,k)
		elif q.size.x>11.:
			if room>5.4 and k%3!=0:stand(c,q,k)
			else:pit(c,q,k)
		elif k%3==0 and room>4.:tower(c,q,minf(room,8.),k)
		elif k%3==1:heap(c,q)
		else:wrecks(c,q,k)
		return true)
	# Projektör direkleri.
	c.along_road(46.,3.4,func(p,out,_i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,1.4) or not c.clear_of(q,13.):return
		c.light(Kit.mast(c.at(q),p,p-out*10.,13.),Color(1.3,1.3,1.35))
		c.busy.append([q,1.4]))
	c.along_road(30.,1.6,func(p,out,i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,.8):return
		if i%2==0:Stadium.flame(c,p)
		else:c.light(Kit.lamp(c.at(q),p,-out,7.),Color(1.1,1.05,1.))
		c.busy.append([q,.9]))
	c.along_road(8.,2.,func(p,out,i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,1.3):return
		var b=c.at(q)
		var t=Basis(Vector3.UP.cross(out),Vector3.UP,out)
		match i%5:
			0:
				for k in 3:b.rod(p+Vector3.UP*k*.62,p+Vector3.UP*(k+1)*.6,1.,TYRE*(1.+.24*(k%2)),11)
				b.rod(p+Vector3.UP*1.8,p+Vector3.UP*1.86,.5,PAINT[i%6],10)
			1:
				for k in 5:b.box(p+t*Vector3(rng.randf_range(-1.6,1.6),.3,rng.randf_range(-.6,.8)),Vector3(1.5,.9,1.3)*rng.randf_range(.6,1.1),MUD[k%3],Basis(Vector3(.2,1.,.1).normalized(),k*1.3))
			2:c.flag(p,4.4,PAINT[(i/5)%6])
			3:
				for k in 3:c.person(p+t*Vector3(k-1.,0.,.2*(k%2)),Basis(t.x,Vector3.UP,-out))
			_:
				b.box(p+Vector3.UP*.7,Vector3(2.6,1.2,.24),PAINT[(i/5)%6],t)
				for k in 3:b.box(p+t*Vector3(k*.8-.8,.7,-.14),Vector3(.3,1.2,.06),Color("20242a"),t*Basis(Vector3.BACK,.5))
		c.busy.append([q,1.5]))
	c.sponsors(90.,1.7,true)

# Dev tekerlek.
static func wheel(b,p:Vector3,r:float,w:float,t:Basis,col:Color):
	b.rod(p-t.z*w*.5,p+t.z*w*.5,r,TYRE,14)
	for i in 14:
		var a=TAU*i/14.
		b.box(p+t*Vector3(cos(a)*r,sin(a)*r,0.),Vector3(.22*r,.24*r,w*1.02),TYRE*1.5,t*Basis(Vector3.BACK,a))
	b.rod(p-t.z*(w*.5+.04),p+t.z*(w*.5+.04),r*.52,Color("c9ced2"),10)
	b.rod(p-t.z*(w*.5+.1),p+t.z*(w*.5+.1),r*.24,col,8)

# Kamyon; boyu 6 metre kadar, k rengi ve süsü.
static func truck(b,p:Vector3,t:Basis,s:float,k:int):
	var col=PAINT[k%6]
	var two=PAINT[(k+2)%6]
	for x in [-1.9,1.9]:
		for z in [-1.7,1.7]:
			wheel(b,p+t*Vector3(x,1.35,z)*s,1.35*s,1.1*s,t,col)
			b.rod(p+t*Vector3(x,1.35,z*.6)*s,p+t*Vector3(x*.7,2.5,z*.4)*s,.13*s,Color("f0d23a"),5)
		b.rod(p+t*Vector3(x,1.35,-1.2)*s,p+t*Vector3(x,1.35,1.2)*s,.2*s,Color("8b9298"),6)
	b.box(p+t*Vector3(0.,2.4,0.)*s,Vector3(4.8,.34,1.5)*s,Color("34383e"),t)
	b.box(p+t*Vector3(0.,3.1,0.)*s,Vector3(6.,1.,2.5)*s,col,t)
	b.box(p+t*Vector3(1.9,3.66,0.)*s,Vector3(2.,.2,2.3)*s,col*1.12,t)
	b.box(p+t*Vector3(.1,4.05,0.)*s,Vector3(1.9,1.,2.1)*s,Color("20303a"),t)
	b.box(p+t*Vector3(0.,4.6,0.)*s,Vector3(1.6,.16,2.1)*s,col*1.1,t)
	b.box(p+t*Vector3(-1.9,3.7,0.)*s,Vector3(1.9,.3,2.)*s,Color("20242a"),t)
	for z in [-1.1,1.1]:b.box(p+t*Vector3(-1.9,3.8,z)*s,Vector3(2.,.5,.16)*s,col,t)
	# Alev süsü.
	for z in [-1.27,1.27]:
		for i in 4:b.box(p+t*Vector3(2.4-i*.8,3.1+.12*(i%2),z)*s,Vector3(.9-.12*i,.5-.09*i,.05)*s,two if i%2==0 else Color("fff0b0"),t*Basis(Vector3.BACK,.3))
	for z in [-.7,.7]:
		Kit.glow(b,p+t*Vector3(3.02,3.2,z)*s,Vector3(.1,.36,.5)*s,Color("fff1cf"),t,.9)
		b.rod(p+t*Vector3(-.9,4.,z)*s,p+t*Vector3(-1.3,5.6,z*1.2)*s,.13*s,Color("c9ced2"),6)
	for i in 4:Kit.glow(b,p+t*Vector3(.1,4.8,-.75+i*.5)*s,Vector3(.2,.24,.34)*s,Color("ffe6a0"),t,.95)

# Ezilmiş araba: alçak, yamuk.
static func wreck(b,p:Vector3,t:Basis,col:Color,rng):
	b.box(p+Vector3.UP*.44,Vector3(4.,.54,1.8),col,t*Basis(Vector3.BACK,rng.randf_range(-.07,.07)))
	b.box(p+t*Vector3(-.2,.82,0.),Vector3(2.,.3,1.6),Color("28323a"),t*Basis(Vector3.BACK,rng.randf_range(-.16,.16)))
	b.box(p+t*Vector3(-.2,1.,0.),Vector3(1.7,.1,1.5),col*.8,t*Basis(Vector3.BACK,rng.randf_range(-.2,.2)))
	for x in [-1.3,1.3]:
		for z in [-.85,.85]:b.rod(p+t*Vector3(x,.3,z-.1),p+t*Vector3(x,.3,z+.1),.3,TYRE,8)

static func mound(b,o:Vector3,w:float,h:float,d:float):
	for i in 5:
		var u=(i+.5)/5.
		b.box(o+Vector3(0.,h*u*.5,0.),Vector3(w*(1.-u*.72),h*u,d*(1.-u*.12)),MUD[i%3])

# Rampa, araba sırası, üstünden uçan kamyon.
static func jump(c,q:Rect2,high:float,k:int):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var w=q.size.x*.5
	for s in [-1.,1.]:
		var m=o+Vector3(s*(w-2.8),0.,0.)
		b.box(m+Vector3(s*.4,.9,0.),Vector3(5.2,.3,5.),MUD[1],Basis(Vector3.BACK,-s*.42))
		b.box(m+Vector3(-s*1.2,.8,0.),Vector3(1.4,1.7,4.8),MUD[0])
		b.box(m+Vector3(s*.6,.4,0.),Vector3(2.6,.8,4.8),MUD[2])
	if k%3==2:
		# Okul otobüsü.
		b.box(o+Vector3(0.,1.5,0.),Vector3(9.,1.9,2.6),Color("f0b428"))
		b.box(o+Vector3(0.,.5,0.),Vector3(9.,.4,2.4),Kit.DARK)
		for i in 7:b.box(o+Vector3(-3.6+i*1.2,1.9,1.32),Vector3(.9,.7,.06),Color("2a3a46"))
		b.box(o+Vector3(0.,1.2,1.33),Vector3(9.,.12,.04),Kit.DARK)
		for x in [-3.,3.]:b.rod(o+Vector3(x,.5,1.1),o+Vector3(x,.5,1.4),.5,TYRE,10)
	else:
		for i in 4:wreck(b,o+Vector3(-3.3+i*2.2,0.,0.),Basis(Vector3.UP,PI*.5+rng.randf_range(-.1,.1)),Kit.COATS[rng.randi()%9],rng)
	# Havadaki kamyon hafifçe sallanır.
	var s=minf((high-2.6)/5.6,1.)
	var node=Node3D.new()
	node.position=o+Vector3(-.4,2.4,0.)
	c.add_child(node)
	var g=c.batch()
	truck(g,Vector3.ZERO,Basis(Vector3.BACK,.24),s,k)
	g.put(node,c.objects)
	c.waves.append([node,rng.randf()*TAU,.05,node.position.y])
	for i in 6:b.box(o+Vector3(-w+3.+i*.7,2.+.3*(i%2),-1.4+.6*i),Vector3.ONE*rng.randf_range(.3,.8),MUD[i%3]*1.2,Basis(Vector3.UP,i))
	c.light(o+Vector3(0.,4.,5.),Color(1.1,1.,.9))

# Sergilenen kamyon, önünde halat ve hayranlar.
static func stand(c,q:Rect2,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	b.box(o+Vector3.UP*.1,Vector3(q.size.x-1.,.2,q.size.y-2.4),Color("34383e"))
	Kit.glow(b,o+Vector3(0.,.16,q.size.y*.5-1.2),Vector3(q.size.x-1.,.1,.12),PAINT[(k+1)%6],Basis.IDENTITY,.9)
	truck(b,o+Vector3(0.,.2,-.5),Basis(Vector3.UP,.34*(1. if k%2==0 else -1.)),.94,k)
	for i in 5:
		var p=o+Vector3(-4.4+i*2.2,0.,q.size.y*.5-.7)
		b.rod(p,p+Vector3.UP,.08,Color("d8b04a"),5)
		if i<4:b.rod(p+Vector3.UP*.9,p+Vector3(2.2,.9,0.),.05,Color("b0302a"),4)
	for i in 4:c.person(o+Vector3(-3.6+i*2.3,0.,q.size.y*.5+.3),Basis(Vector3.UP,PI))
	c.light(o+Vector3(0.,4.,4.6),Color(1.1,1.05,1.))

static func wrecks(c,q:Rect2,k:int):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var n=int((q.size.x-1.)/4.6)
	for i in n:
		for j in 1+(i+k)%3:wreck(b,o+Vector3(-(n-1)*2.3+i*4.6,j*1.02,rng.randf_range(-.4,.4)),Basis(Vector3.UP,rng.randf_range(-.3,.3)+PI*(j%2)),Kit.COATS[rng.randi()%9],rng)

static func heap(c,q:Rect2):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	mound(b,o,q.size.x-1.,2.2,q.size.y-2.)
	for i in 3:b.box(o+Vector3(-1.+i,2.2,.4*(i-1)),Vector3(.9,.5,.8),MUD[i],Basis(Vector3.UP,i))
	c.flag(o+Vector3.UP*2.2,2.6,PAINT[int(absf(o.x))%6])
	c.light(o+Vector3(0.,4.4,2.6),Color(1.1,.95,.76))

# Lastik kulesi: üst üste, tepesinde bayrak.
static func tower(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var n=int((high-1.2)/.72)
	for i in n:
		var r=2.4-1.5*i/float(n)
		var p=o+Vector3(.14*sin(i*2.),i*.72,.1*cos(i*3.))
		b.rod(p,p+Vector3.UP*.66,r,TYRE*(1.+.3*(i%2)),14)
		if i%3==2:b.rod(p+Vector3.UP*.3,p+Vector3.UP*.44,r+.03,PAINT[(i+k)%6],14)
	for i in 4:
		var a=TAU*i/4.+.6
		var p=o+Vector3(cos(a)*3.3,0.,sin(a)*3.)
		b.rod(p,p+Vector3.UP*.7,.9,TYRE,10)
	c.flag(o+Vector3.UP*n*.72,2.,PAINT[k%6])

# Atölye çadırı: krikoya alınmış kamyon, yedek tekerlekler.
static func pit(c,q:Rect2,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	Kit.tent(b,o+Vector3(-2.,0.,-1.6),Basis.IDENTITY,Vector3(7.4,3.2,5.),PAINT[k%6])
	for i in 3:wheel(b,o+Vector3(3.2+.5*(i%2),1.3,-2.+i*1.4),1.3,.9,Basis(Vector3.UP,PI*.5),PAINT[(k+i)%6])
	b.box(o+Vector3(-3.6,.6,2.2),Vector3(2.,1.2,.9),Color("b0302a"))
	for y in 3:b.box(o+Vector3(-3.6,.3+y*.34,2.67),Vector3(1.8,.05,.04),Kit.DARK)
	for i in 3:c.person(o+Vector3(-1.+i*1.3,0.,2.4),Basis(Vector3.UP,PI+i))
	for i in 3:b.rod(o+Vector3(.6+i*.7,0.,3.4),o+Vector3(.6+i*.7,1.,3.4),.32,[Color("d8322c"),Color("2f8fd8"),Color("f0a828")][i],8)
	c.light(o+Vector3(0.,3.,4.),Color(1.1,1.,.86))

# Hurda vinci: mıknatısında sallanan araba.
static func crane(c,q:Rect2,high:float,k:int):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	for s in [-1.,1.]:
		b.box(o+Vector3(-2.6,.6,s*1.6),Vector3(5.4,1.2,1.1),TYRE*1.3)
		for i in 5:b.rod(o+Vector3(-4.6+i,.6,s*2.16),o+Vector3(-4.6+i,.6,s*2.2),.4,Color("6b7278"),8)
	b.box(o+Vector3(-3.,2.2,0.),Vector3(4.,2.,3.2),Color("f0a828"))
	b.box(o+Vector3(-1.6,3.4,.9),Vector3(1.8,1.8,1.4),Color("22303a"))
	b.box(o+Vector3(-4.6,2.4,0.),Vector3(1.2,2.2,3.),Color("4a4e54"))
	var tip=o+Vector3(3.2,high-.4,0.)
	Kit.lattice(b,o+Vector3(-1.6,3.,-.6),tip,.9,Color("f0a828"))
	b.rod(tip,tip-Vector3.UP*(high*.4),.06,Kit.DARK,4)
	var node=Node3D.new()
	node.position=tip-Vector3.UP*high*.4
	c.add_child(node)
	var g=c.batch()
	g.rod(Vector3(0.,-.4,0.),Vector3.ZERO,1.3,Color("3a3e44"),12)
	wreck(g,Vector3(0.,-1.7,0.),Basis.IDENTITY,PAINT[k%6],rng)
	g.put(node,c.objects)
	c.waves.append([node,0.,.12,node.position.y])
	for i in 4:wreck(b,o+Vector3(2.6+.4*(i%2),i*1.02 if i<3 else 0.,2.4 if i<3 else -3.),Basis(Vector3.UP,.2*i),Kit.COATS[rng.randi()%9],rng)
	c.light(o+Vector3(0.,4.,5.),Color(1.1,1.,.86))

static func board(c,q:Rect2,high:float):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	for s in [-1.,1.]:Kit.lattice(b,o+Vector3(s*7.6,0.,-1.),o+Vector3(s*7.6,high-.6,-1.),1.1,Kit.STEEL)
	var t=Basis(Vector3.RIGHT,-.3)
	var m=o+Vector3(0.,high-3.2,0.)
	b.box(m,Vector3(18.4,5.4,.5),Color("16181d"),t)
	Kit.glow(b,m+t*Vector3(0.,0.,.28),Vector3(17.6,4.7,.06),Color("2a1a3a"),t,.8)
	Kit.words(b,"MUDHAMMER",m+t*Vector3(0.,.9,.38),1.8,Color("8af04a"),t,1.)
	Kit.words(b,"SMASH NIGHT",m+t*Vector3(0.,-1.2,.38),1.1,Color("ff7a3a"),t,1.)
	for i in 18:
		for s in [-1.,1.]:Kit.glow(b,m+t*Vector3(-8.9+i*1.05,s*2.5,.34),Vector3(.3,.3,.2),Color("ffe07a"),t,1.)
	c.light(o+Vector3(0.,4.,7.),Color(.7,1.,.6))
	for s in [-1.,1.]:Stadium.flame(c,o+Vector3(s*8.8,0.,4.))
