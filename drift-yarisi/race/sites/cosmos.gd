extends RefCounted
# Fırlatma üssü: rampada roket ve servis kulesi, dev montaj hangarı, küre yakıt depoları, çanak
# antenler, paletli taşıyıcı, sergilenen eski roketler.
const Kit=preload("res://world/kit.gd")
const L=preload("res://world/land.gd")
const WHITE:=Color("e8e8e4")
const ORANGE:=Color("d8632c")

static func build(c):
	var rng=c.rng
	var track=c.track
	c.beside([30.,24.],4,3.4,func(q,room,k):
		if room<17. or track.shore(q.get_center())<18.:return false
		pad(c,q,minf(room,30.),k+1)
		return true,.15)
	c.beside([30.,22.],3,3.4,func(q,room,k):
		if room<12. or track.shore(q.get_center())<14.:return false
		assembly(c,q,minf(room,22.),k+1)
		return true,.55)
	c.beside([24.,15.],5,3.,func(q,room,k):
		if room<6.4 or track.shore(q.get_center())<10.:return false
		if k%3==0:control(c,q,minf(room,8.))
		elif k%3==1:crawler(c,q,room)
		else:spheres(c,q)
		return true,.8)
	c.beside([13.,12.],12,2.8,func(q,room,k):
		if room<7. or track.shore(q.get_center())<8.:return false
		if k%3==0:dish(c,q,5.4)
		elif k%3==1:exhibit(c,q,minf(room,13.),k)
		else:spheres_small(c,q)
		return true,.4)
	c.beside([10.,7.],14,2.8,func(q,room,_k):
		if room<3.4 or track.shore(q.get_center())<8.:return false
		Kit.block(c.at(q.get_center()),L.xyz(q.get_center(),-.1),Vector3(q.size.x-1.,minf(room,rng.randf_range(3.2,5.)),q.size.y-1.),[Color("c9cbc6"),Color("a9b4bb"),Color("b9ad98")][rng.randi()%3],Kit.TIN,rng)
		return true,.6)
	pipes(c)
	c.beside([4.,4.],9,2.4,func(q,room,_k):
		if room<8.5 or track.shore(q.get_center())<5.:return false
		var p=q.get_center()
		var to=track.pts[maxi(0,track.nearest(p))]-p
		c.light(Kit.mast(c.at(p),L.xyz(p,-.2),Vector3(to.x,0.,to.y),minf(room,12.)),Color(.9,.95,1.))
		return true,.1)
	c.lamps(36.,1.4,7.4,Color(.86,.93,1.))
	# Yol boyunca alçak ışıklar ve uyarı levhaları.
	c.along_road(11.,1.2,func(p,out,i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,.2):return
		var b=c.at(q)
		b.rod(p,p+Vector3.UP*.4,.1,ORANGE,6)
		Kit.glow(b,p+Vector3.UP*.5,Vector3(.3,.24,.3),[Color("ff5a3a"),Color("5fb8ff")][i%2],Basis.IDENTITY,.9),true)
	for i in 4:
		var x=lerpf(track.box.position.x,track.box.end.x,(i+.5)/4.)
		for k in 20:
			var p=Vector2(x+(k%5)*5.-10.,track.box.position.y-16.-k*1.4)
			if track.beyond(p)>5. and c.empty(p,5.):
				lightning(c,p)
				break
	c.sponsors(150.,1.8,true)

# Yolun kıyısından giden soğuk yakıt hattı: iki boru, ayaklar, vanalar, buğu.
static func pipes(c):
	var track=c.track
	var m:float=track.first
	var had={}
	while m<track.last-2.:
		for s in [-1.,1.]:
			var on=sin(m*.013+s*1.3)*s>.15
			var t=c.spot(m,s*(track.wall_at(m)+2.2))
			var p=Vector2(t.origin.x,t.origin.z)
			if not on or track.beyond(p)<2. or not c.empty(p,.9) or track.shore(p)<2.:
				had.erase(s)
				continue
			var o=t.origin
			var b=c.at(p)
			for z in [-.4,.4]:b.rod(o+t.basis.z*z,o+t.basis.z*z+Vector3.UP*.8,.08,Color("8f949a"),4)
			b.box(o+Vector3.UP*.8,Vector3(.16,.12,1.2),Color("8f949a"),t.basis)
			if had.has(s):
				for z in [-.3,.3]:b.rod(had[s][0]+had[s][1]*z+Vector3.UP*1.08,o+t.basis.z*z+Vector3.UP*1.08,.22,WHITE if z<0. else ORANGE,7,-1.,false)
				had[s][2]+=1
				if had[s][2]%6==0:
					b.rod(o+Vector3.UP*1.1,o+Vector3.UP*1.9,.1,Color("8f949a"),5)
					b.rod(o+Vector3.UP*1.9,o+Vector3.UP*1.98,.4,Color("c23a2c"),8)
					if had[s][2]%12==0:c.vents.append([o+Vector3.UP*1.5,.3])
				had[s]=[o,t.basis.z,had[s][2]]
				c.busy.append([p,1.2])
			else:had[s]=[o,t.basis.z,0]
		m+=3.4

# Rampa: beton kaide, alev çukuru, roket, kırmızı servis kulesi ve kolları.
static func pad(c,q:Rect2,high:float,i:int):
	var o=L.xyz(q.get_center(),-.1)
	var b=c.batch()
	b.box(o+Vector3.UP*.06,Vector3(29.4,.3,23.4),Color("8f8d86"))
	b.box(o+Vector3.UP*.7,Vector3(24.,1.4,18.),Color("a9a69c"))
	for s in [-1.,1.]:b.quad(o+Vector3(s*12.,1.4,7.),o+Vector3(s*15.,0.,7.),o+Vector3(s*15.,0.,-7.),o+Vector3(s*12.,1.4,-7.),Color("9a978e"))
	b.box(o+Vector3(0.,1.45,3.4),Vector3(6.,.1,10.),Color("35322f"))
	for k in 9:b.box(o+Vector3(-11.2+k*2.8,1.46,8.4),Vector3(1.4,.06,.8),Color("e0a92e"))
	var r=o+Vector3(-1.6,2.6,0.)
	var tall=high-3.4
	rocket(b,r,tall,i-1)
	# Bırakma kolları ve kule.
	var t=o+Vector3(5.4,1.4,-1.)
	var top=high*.92-1.4
	Kit.lattice(b,t,t+Vector3.UP*top,3.,ORANGE)
	for y in int(top/3.2):
		b.box(t+Vector3.UP*(y*3.2+1.6),Vector3(3.6,.18,3.6),Color("8f8c86"))
		if y%2==1:
			b.box(t+Vector3(-3.2,y*3.2+1.8,.6),Vector3(4.6,.5,.7),ORANGE)
			b.box(t+Vector3(-5.1,y*3.2+1.8,.6),Vector3(.8,1.,1.1),WHITE)
		Kit.glow(b,t+Vector3(1.6,y*3.2+2.2,1.8),Vector3(.3,.3,.2),Color("fff0c8"),Basis.IDENTITY,.8)
	b.rod(t+Vector3.UP*top,t+Vector3.UP*(top+3.),.12,WHITE,5,.03)
	Kit.glow(b,t+Vector3.UP*(top+.4),Vector3(.5,.5,.5),Color("ff4632"),Basis.IDENTITY,.9)
	for s in [-1.,1.]:
		b.rod(r+Vector3(s*2.6,-1.2,1.6),r+Vector3(s*1.6,1.2,.6),.2,Color("5a5d62"),6)
		for k in 2:c.vents.append([r+Vector3(s*(2.+k),-.8,2.2),.8])
	b.put(c,c.objects)
	c.light(o+Vector3(-5.,5.,9.),Color(1.,.95,.86))
	c.light(o+Vector3(4.,5.,9.),Color(1.,.95,.86))

# Roket: kuşaklı gövde, yan iticiler, kanatçıklar, sivri burun.
static func rocket(b,o:Vector3,tall:float,look:int):
	var r=tall*.062
	var body=[WHITE,ORANGE][look%2]
	b.rod(o+Vector3.UP*tall*.03,o+Vector3.UP*tall*.5,r,body,14,-1.,false)
	b.rod(o+Vector3.UP*tall*.5,o+Vector3.UP*tall*.54,r,Kit.DARK,14,r*.86,false)
	b.rod(o+Vector3.UP*tall*.54,o+Vector3.UP*tall*.78,r*.86,WHITE,14,-1.,false)
	b.rod(o+Vector3.UP*tall*.78,o+Vector3.UP*tall*.84,r*.86,Color("3a5f8a"),14,r*1.,false)
	b.rod(o+Vector3.UP*tall*.84,o+Vector3.UP*tall*.92,r,WHITE,14,r*.6,false)
	b.rod(o+Vector3.UP*tall*.92,o+Vector3.UP*tall,r*.6,Color("c23a2c") if look==0 else WHITE,14,.06)
	for y in [.12,.3,.46,.7]:b.rod(o+Vector3.UP*tall*y,o+Vector3.UP*tall*(y+.016),r*1.02,Kit.DARK,14,-1.,false)
	for y in 6:b.box(o+Vector3(0.,tall*(.42-y*.026),r*1.),Vector3(r*.5,tall*.018,.06),Color("23344d"))
	for s in [-1.,1.]:
		var p=o+Vector3(s*r*1.62,0.,0.)
		b.rod(p+Vector3.UP*tall*.02,p+Vector3.UP*tall*.44,r*.58,WHITE,10,-1.,false)
		b.rod(p+Vector3.UP*tall*.44,p+Vector3.UP*tall*.53,r*.58,Color("c23a2c") if look==0 else Color("8f949a"),10,.05)
		b.rod(p-Vector3.UP*tall*.02,p+Vector3.UP*tall*.02,r*.66,Color("4a4c50"),10,r*.4)
	for a in 4:b.box(o+Vector3(cos(a*PI*.5+.78)*r*1.2,tall*.05,sin(a*PI*.5+.78)*r*1.2),Vector3(r*.9,tall*.08,.16),Color("c23a2c"),Basis(Vector3.UP,-a*PI*.5-.78))
	for a in 3:b.rod(o+Vector3(cos(a*2.1)*r*.5,-tall*.02,sin(a*2.1)*r*.5),o+Vector3(cos(a*2.1)*r*.5,tall*.03,sin(a*2.1)*r*.5),r*.44,Color("4a4c50"),8,r*.24)

# Montaj hangarı: boydan boya kapı, bayrak gibi şeritler.
static func assembly(c,q:Rect2,high:float,i:int):
	var o=L.xyz(q.get_center(),-.1)
	var b=c.batch()
	var w=q.size.x-4.
	var d=q.size.y-5.
	var col=Color("d5d6d0")
	Kit.block(b,o,Vector3(w,high,d),col,Kit.TIN,c.rng,Basis.IDENTITY,Color("8f949a"))
	var f=o+Vector3(0.,0.,d*.5+.06)
	for s in [-1.,1.]:
		b.box(f+Vector3(s*w*.22,high*.44,0.),Vector3(w*.26,high*.86,.2),Color("6a7178"))
		for k in 7:b.box(f+Vector3(s*w*.22,high*(.06+k*.12),.12),Vector3(w*.26,.14,.08),Color("4f565d"))
		Kit.glow(b,f+Vector3(s*w*.22,high*.9,.1),Vector3(w*.2,.3,.1),Color("fff0c8"),Basis.IDENTITY,.7)
	b.box(f+Vector3(0.,high*.5,.02),Vector3(w*.1,high*.96,.16),Color("28507f"))
	for s in [-1.,1.]:b.box(f+Vector3(s*w*.43,high*.5,.02),Vector3(w*.07,high*.96,.16),Color("c23a2c") if i==1 else ORANGE)
	b.box(f+Vector3(0.,high*.76,.16),Vector3(minf(w*.7,16.),2.4,.2),Color("16243c"))
	Kit.words(b,"STARFALL" if i==1 else "HANGAR 2",f+Vector3(0.,high*.76,.3),minf(1.5,w*.6/Kit.width("STARFALL",1.)),Color("ffd36a"),Basis.IDENTITY,.95)
	b.box(o+Vector3(0.,.05,d*.5+1.4),Vector3(w,.14,2.6),Color("9a978e"))
	for s in [-1.,1.]:Kit.glow(b,o+Vector3(s*w*.48,high+.8,-d*.4),Vector3(.5,.5,.5),Color("ff4632"),Basis.IDENTITY,.9)
	b.put(c,c.objects)
	c.light(o+Vector3(-w*.22,4.,d*.5+4.),Color(.95,.96,1.))
	c.light(o+Vector3(w*.22,4.,d*.5+4.),Color(.95,.96,1.))

# Kumanda merkezi: eğik camlı, damında radar kubbeleri.
static func control(c,q:Rect2,room:float):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center(),-.1)
	b.box(o+Vector3.UP*1.8,Vector3(21.,3.6,10.),Color("c9c6ba"))
	b.box(o+Vector3(0.,4.,1.2),Vector3(19.,.5,8.6),Color("8f949a"))
	var h=minf(room-3.8,3.)
	b.box(o+Vector3(0.,4.2+h*.5,-1.),Vector3(16.,h,7.),Color("b9bdbf"))
	for k in 8:
		Kit.glow(b,o+Vector3(-6.6+k*1.9,4.2+h*.5,2.9),Vector3(1.6,h*.7,.08),Color("8fd0ff"),Basis(Vector3.RIGHT,-.24),.5)
		Kit.glow(b,o+Vector3(-8.4+k*2.4,2.,5.04),Vector3(1.6,1.2,.06),Color("ffd58a"),Basis.IDENTITY,.4)
	b.box(o+Vector3(0.,4.3+h,-1.),Vector3(17.,.3,8.),Color("5a6470"))
	for s in [-1.,1.]:
		var p=o+Vector3(s*5.4,4.4+h,-1.4)
		b.rod(p,p+Vector3.UP*.9,1.3,WHITE,10,1.7,false)
		b.rod(p+Vector3.UP*.9,p+Vector3.UP*2.1,1.7,WHITE,10,.7)
	c.light(o+Vector3(0.,3.,8.),Color(.8,.9,1.))

# Paletli taşıyıcı.
static func crawler(c,q:Rect2,room:float):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	for x in [-1.,1.]:
		for z in [-1.,1.]:
			var p=o+Vector3(x*6.4,1.,z*3.8)
			b.box(p,Vector3(5.,1.5,1.6),Color("33353a"))
			for e in [-1.,1.]:b.rod(p+Vector3(e*2.5,0.,-.8),p+Vector3(e*2.5,0.,.8),.75,Color("33353a"),9)
			for k in 7:b.box(p+Vector3(-2.4+k*.8,.8,0.),Vector3(.2,.12,1.7),Color("5a5d62"))
	b.box(o+Vector3.UP*2.9,Vector3(17.,1.8,10.),Color("b9b5a8"))
	for k in 6:b.box(o+Vector3(-7.+k*2.8,2.9,5.04),Vector3(1.8,1.,.08),Color("8f8c80"))
	b.box(o+Vector3.UP*3.95,Vector3(18.,.3,11.),Color("e0a92e"))
	for s in [-1.,1.]:
		b.box(o+Vector3(s*8.,4.9,4.6),Vector3(1.8,1.7,1.6),WHITE)
		b.box(o+Vector3(s*8.,5.1,4.64),Vector3(1.86,.8,1.64),Color("22303a"))
		Kit.glow(b,o+Vector3(s*8.,2.4,5.1),Vector3(.7,.4,.1),Color("fff0c8"),Basis.IDENTITY,.8)
	for k in 5:b.box(o+Vector3(-4.+k*2.,4.6,-1.),Vector3(1.4,1.,4.),Color("6a7178") if k%2==0 else Color("8f949a"))

static func ball(b,p:Vector3,r:float,col:Color):
	var had=0.
	for k in 6:
		var a=-PI*.5+PI*k/6.
		var z=-PI*.5+PI*(k+1)/6.
		b.rod(p+Vector3.UP*sin(a)*r,p+Vector3.UP*sin(z)*r,maxf(.02,cos(a)*r),col*(1.-.03*(k%2)),14,maxf(.02,cos(z)*r),false)
	for i in 6:b.rod(p+Vector3(cos(TAU*i/6.)*r*.94,-r*1.35,sin(TAU*i/6.)*r*.94),p+Vector3(cos(TAU*i/6.)*r*.94,0.,sin(TAU*i/6.)*r*.94),.14,Color("8d959c"),5)

static func spheres(c,q:Rect2):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	for i in 3:
		ball(b,o+Vector3(-7.4+i*7.4,4.,0.),2.9,[WHITE,Color("c9dbe4"),WHITE][i])
		b.box(o+Vector3(-7.4+i*7.4,4.,2.92),Vector3(2.4,.8,.1),[Color("3a5f8a"),Color("c23a2c"),Color("3a5f8a")][i])
	b.rod(o+Vector3(-9.,1.,4.4),o+Vector3(9.,1.,4.4),.24,Color("d5d6d0"),8)
	c.vents.append([o+Vector3(0.,7.,0.),.6])

static func spheres_small(c,q:Rect2):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	for s in [-1.,1.]:Kit.tank(b,o+Vector3(s*2.8,0.,-.6),2.,5.6,WHITE if s<0. else Color("c9dbe4"))
	b.rod(o+Vector3(-2.8,4.4,-.6),o+Vector3(2.8,4.4,-.6),.2,ORANGE,6)
	for k in 3:b.box(o+Vector3(-3.+k*3.,.5,3.4),Vector3(1.8,1.,1.2),[Color("e0a92e"),Color("8f949a"),Color("3a5f8a")][k])

# Çanak anten; ağır ağır döner.
static func dish(c,q:Rect2,r:float):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	b.rod(o,o+Vector3.UP*2.6,1.7,Color("b9b5a8"),10,1.2)
	b.rod(o+Vector3.UP*2.6,o+Vector3.UP*3.2,1.5,Color("8f949a"),10)
	var node=Node3D.new()
	node.position=o+Vector3.UP*3.2
	node.rotation.x=-PI*.5
	c.add_child(node)
	var w=c.batch()
	var up=Basis(Vector3.RIGHT,Vector3.BACK,Vector3.DOWN)
	for s in [-1.,1.]:w.box(up*Vector3(s*1.2,.7,0.),Vector3(.4,1.6,1.2),Color("8f949a"),up)
	var tip=up*Basis(Vector3.RIGHT,.75)
	var at=up*Vector3(0.,1.7,0.)
	var n=16
	for k in 3:
		for i in n:
			var a=TAU*i/n
			var e=TAU*(i+1)/n
			var ra=r*.78*k/3.
			var rz=r*.78*(k+1)/3.
			var ya=ra*ra*.09
			var yz=rz*rz*.09
			w.quad(at+tip*Vector3(cos(a)*ra,ya,sin(a)*ra),at+tip*Vector3(cos(e)*ra,ya,sin(e)*ra),at+tip*Vector3(cos(e)*rz,yz,sin(e)*rz),at+tip*Vector3(cos(a)*rz,yz,sin(a)*rz),WHITE*(1. if i%2==0 else .95))
	for i in 3:w.rod(at+tip*Vector3(cos(i*2.1)*r*.6,r*r*.034,sin(i*2.1)*r*.6),at+tip*Vector3(0.,r*.72,0.),.06,Color("8f949a"),4)
	w.rod(at+tip*Vector3(0.,r*.66,0.),at+tip*Vector3(0.,r*.82,0.),.3,Color("c23a2c"),7)
	w.put(node,c.objects)
	c.spinners.append([node,.16 if int(o.x)%2==0 else -.12])

# Bahçede dikili eski roketler.
static func exhibit(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	b.rod(o,o+Vector3.UP*.5,4.4,Color("a9a69c"),14)
	rocket(b,o+Vector3(0.,.9,0.),high-1.,k)
	b.box(o+Vector3(0.,.9,4.3),Vector3(2.6,.9,.12),Color("16243c"),Basis(Vector3.RIGHT,-.4))
	c.light(o+Vector3(0.,2.2,5.4),Color(.9,.95,1.))

# Paratoner direği.
static func lightning(c,p:Vector2):
	var o=L.xyz(p,-.2)
	var b=c.at(p)
	Kit.lattice(b,o,o+Vector3.UP*17.,1.7,WHITE)
	for k in 4:b.box(o+Vector3.UP*(2.+k*4.),Vector3(1.9,1.2,1.9),ORANGE)
	b.rod(o+Vector3.UP*17.,o+Vector3.UP*22.,.16,WHITE,5,.03)
	Kit.glow(b,o+Vector3.UP*17.2,Vector3(.5,.5,.5),Color("ff4632"),Basis.IDENTITY,.9)
	c.busy.append([p,3.])
