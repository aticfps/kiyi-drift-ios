extends RefCounted
# Sörf kasabası: renkli tahta kulübeler, iki renkli minibüsler, dev dalga heykeli, tiki bar, kaykay
# havuzu, ateş başları, hamaklar, sahne ve iskelesinde balık lokantası.
const Kit=preload("res://world/kit.gd")
const L=preload("res://world/land.gd")
const Beach=preload("res://race/sites/beach.gd")
const Island=preload("res://race/sites/island.gd")
const Liner=preload("res://race/sites/liner.gd")
const PAINT:=[Color("f0785a"),Color("3fb0b0"),Color("f4c44a"),Color("5a8fd0"),Color("e8708a"),Color("7ac08a")]
const WHITE:=Color("f6f1e6")
const WOOD:=[Color("b58a5c"),Color("a27a50"),Color("c69a68")]
const SAND:=Color("e6cf9c")

static func build(c):
	var rng=c.rng
	var track=c.track
	var dry=func(q)->bool:return track.shore(q.get_center())>16.
	pier(c)
	c.beside([16.,12.],2,2.6,func(q,room,k):
		if room<7. or not dry.call(q):return false
		wave(c,q,minf(room,11.),k)
		return true,.2,61)
	c.beside([18.,15.],2,2.6,func(q,room,_k):
		if room<5. or not dry.call(q):return false
		Island.bar(c,q)
		return true,.6,61)
	c.beside([17.,13.],2,2.6,func(q,room,_k):
		if room<3. or not dry.call(q):return false
		Beach.bowl(c,q)
		return true,.85,61)
	c.beside([16.,12.],1,2.6,func(q,room,_k):
		if room<6. or not dry.call(q):return false
		stage(c,q,minf(room,9.))
		return true,.4,61)
	c.beside([12.,10.],16,2.4,func(q,room,k):
		if room<5. or not dry.call(q):return false
		shack(c,q,minf(room,9.),k)
		return true,.3)
	c.beside([13.,7.],6,2.4,func(q,room,k):
		if room<3. or not dry.call(q):return false
		vans(c,q,k)
		return true,.1)
	c.pack([[12.,10.],[11.,7.],[9.,7.]],2.4,2.,.5,func(q,room):
		if room<2.6 or not dry.call(q) or track.beyond(q.get_center())>34.:return false
		var k=rng.randi()%24
		if q.size.x>11.5:
			if room>5.:shack(c,q,minf(room,8.6),k)
			else:return false
		elif q.size.x>10.:vans(c,q,k)
		elif k%3==0:fire(c,q,k)
		elif k%3==1 and room>3.:hammock(c,q,k)
		elif room>4.6:Beach.surf(c,q,k)
		else:fire(c,q,k)
		return true)
	# Kumsal: şemsiyeler, dikili tahtalar, cankurtaran kuleleri.
	var sea:float=c.data.sea
	var x=track.box.position.x
	var i=0
	while x<track.box.end.x:
		var p=Vector2(x+rng.randf_range(-2.,2.),sea+rng.randf_range(4.,11.))
		if track.beyond(p)>4. and c.empty(p,1.6):
			var o=L.xyz(p)
			var b=c.at(p)
			match i%4:
				0:
					for k in 3:board(b,o+Vector3(k*.9-.9,0.,.2*(k%2)),2.4,PAINT[(i+k)%6],.12*(k-1))
				3:
					if track.beyond(p)>9.:Beach.tower(c,p,i)
				_:
					Liner.umbrella(b,o,i)
					c.person(o+Vector3(1.4,0.,.8),Basis.IDENTITY)
			c.busy.append([p,1.8])
		x+=8.
		i+=1
	Island.palms(c,.6)
	c.along_road(21.,1.3,func(p,out,_i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,.5):return
		c.light(Kit.lamp(c.at(q),p,-out,4.8,1.2,PAINT[1],Color("ffdca0")),Color(1.,.82,.56))
		c.busy.append([q,.6]))
	c.along_road(8.,1.9,func(p,out,n):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,1.1):return
		var b=c.at(q)
		var t=Basis(Vector3.UP.cross(out),Vector3.UP,out)
		match n%5:
			0,3:
				# Tahtalardan çit.
				for k in 5:board(b,p+t*Vector3(k*.62-1.24,0.,0.),1.5+.24*(k%2),PAINT[(n+k)%6],0.,t)
			1:
				for k in 2:c.person(p+t*Vector3(k-.5,0.,.2),Basis(t.x,Vector3.UP,-out))
			2:
				b.box(p+Vector3.UP*.36,Vector3(2.2,.7,.7),WHITE,t)
				for k in 6:b.box(p+t*Vector3(-.9+k*.36,.86,.1*(k%2)),Vector3(.34,.44,.4),[Color("4f8a4a"),PAINT[4],Color("4f8a4a")][k%3],Basis(Vector3.UP,k))
			_:
				# Ok levhaları.
				b.rod(p,p+Vector3.UP*2.8,.09,WOOD[1],5)
				for k in 3:b.box(p+Vector3.UP*(2.5-.5*k),Vector3(1.4,.36,.08),PAINT[(n+k)%6],Basis(Vector3.UP.cross(-out),Vector3.UP,-out)*Basis(Vector3.BACK,.12*(k-1)))
		c.busy.append([q,1.2]))
	c.sponsors(120.,1.4,true)

# Yere dikili sörf tahtası: sivri uç, orta çizgi.
static func board(b,p:Vector3,h:float,col:Color,lean:=0.,t:=Basis.IDENTITY):
	var e=t*Basis(Vector3.BACK,lean)
	var y=[0.,.3,.72,.92,1.]
	var w=[.34,.5,.44,.24,.02]
	for i in 4:
		var a=p+e.y*h*y[i]
		var d=p+e.y*h*y[i+1]
		b.quad(a-e.x*w[i]*.5+e.z*.06,a+e.x*w[i]*.5+e.z*.06,d+e.x*w[i+1]*.5+e.z*.06,d-e.x*w[i+1]*.5+e.z*.06,col if i!=1 else col.lerp(WHITE,.6))
		b.quad(a+e.x*w[i]*.5-e.z*.06,a-e.x*w[i]*.5-e.z*.06,d-e.x*w[i+1]*.5-e.z*.06,d+e.x*w[i+1]*.5-e.z*.06,col*.86)
	b.box(p+e.y*h*.5+e.z*.07,Vector3(.05,h*.84,.03),WHITE,e)

# Minibüs: iki renk, damda tahtalar.
static func van(b,p:Vector3,t:Basis,col:Color,k:int):
	b.box(p+Vector3.UP*.86,Vector3(4.4,.84,1.84),col,t)
	b.box(p+Vector3.UP*1.58,Vector3(4.2,.74,1.7),WHITE,t)
	b.box(p+Vector3.UP*2.,Vector3(3.9,.14,1.6),WHITE,t)
	b.box(p+Vector3.UP*1.24,Vector3(4.44,.08,1.88),Color("d8dde0"),t)
	for z in [-1.,1.]:
		for i in 4:b.box(p+t*Vector3(-1.5+i*.98,1.6,z*.86),Vector3(.8,.5,.04),Color("35505e"),t)
		for x in [-1.4,1.4]:
			b.rod(p+t*Vector3(x,.4,z*.74),p+t*Vector3(x,.4,z*.95),.4,Kit.DARK,10)
			b.rod(p+t*Vector3(x,.4,z*.94),p+t*Vector3(x,.4,z*.98),.2,WHITE,8)
	b.box(p+t*Vector3(2.13,1.62,0.),Vector3(.05,.6,1.5),Color("35505e"),t)
	for z in [-.6,.6]:b.rod(p+t*Vector3(2.2,.9,z),p+t*Vector3(2.26,.9,z),.2,Color("fff1cf"),8)
	for i in 2:
		b.box(p+t*Vector3(-.1,2.24+.14*i,-.3+.6*i),Vector3(3.,.1,.5),PAINT[(k+2+i)%6],t)
		b.box(p+t*Vector3(1.6,2.24+.14*i,-.3+.6*i),Vector3(.5,.1,.28),PAINT[(k+2+i)%6],t)

static func vans(c,q:Rect2,k:int):
	var b=c.at(q.get_center())
	var o=c.pad(q)-Vector3.UP*.1
	b.box(o-Vector3.UP*.4,Vector3(q.size.x-.6,.96,q.size.y-.6),SAND*.9)
	for i in 2:van(b,o+Vector3(-2.7+i*5.4,.08,-1.),Basis(Vector3.UP,.12-.3*i+(PI if (i+k)%2==0 else 0.)),PAINT[(k+i*2)%6],k+i)
	# Yan tente, şezlonglar.
	for i in 5:b.box(o+Vector3(-3.9+i*.6,2.1,.9),Vector3(.6,.07,1.8),PAINT[k%6] if i%2==0 else WHITE,Basis(Vector3.RIGHT,.14))
	for x in [-4.1,-1.3]:b.rod(o+Vector3(x,0.,1.7),o+Vector3(x,2.,1.7),.05,WOOD[1],4)
	for i in 3:c.person(o+Vector3(-3.6+i*2.8,.1,1.9),Basis.IDENTITY)
	board(b,o+Vector3(1.4,0.,1.),2.2,PAINT[(k+1)%6],.1)

# İki katlı renkli kulübe: tahta kaplama, veranda, kabuk tabela, sarkan ampuller.
static func shack(c,q:Rect2,high:float,k:int):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=c.pad(q)-Vector3.UP*.1
	var w=q.size.x-3.4
	var d=q.size.y-4.8
	var col=PAINT[k%6]
	var two=high>7.
	var h=3. if not two else 5.4
	b.box(o-Vector3.UP*.3,Vector3(w+2.4,1.,d+4.),WOOD[0])
	b.box(o+Vector3(0.,.2+h*.5,-.8),Vector3(w,h,d),col)
	var z=-.8+d*.5
	for i in int(h/.42):b.box(o+Vector3(0.,.4+i*.42,z+.02),Vector3(w,.05,.04),col*.84)
	for s in [-1.,1.]:b.box(o+Vector3(s*w*.5,.2+h*.5,z),Vector3(.24,h,.16),WHITE)
	b.box(o+Vector3(-w*.24,1.3,z+.06),Vector3(1.2,2.1,.1),PAINT[(k+2)%6])
	for f in 1+int(two):
		for i in 2:
			if f==0 and i==0:continue
			var p=o+Vector3(-w*.24+i*w*.46,1.8+f*2.6,z+.06)
			b.box(p,Vector3(1.9,1.4,.1),WHITE)
			Kit.glow(b,p+Vector3.BACK*.05,Vector3(1.6,1.1,.06),Color("ffe2a0"),Basis.IDENTITY,.5)
		if f==1:
			Kit.glow(b,o+Vector3(-w*.24,4.4,z+.1),Vector3(1.4,1.1,.06),Color("ffe2a0"),Basis.IDENTITY,.5)
	# Beşik çatı, mahyası öne bakar.
	var y=.2+h
	var rise=minf(high-y-.4,1.9)
	for s in [-1.,1.]:
		var a=o+Vector3(s*(w*.5+.6),y-.24,z+1.)
		var e=o+Vector3(s*(w*.5+.6),y-.24,-.8-d*.5-.4)
		var r0=o+Vector3(0.,y+rise,z+1.)
		var r1=o+Vector3(0.,y+rise,-.8-d*.5-.4)
		if s>0.:b.quad(a,e,r1,r0,[Color("d8d2c0"),Color("7a8a94"),Color("c0714f")][k%3])
		else:b.quad(e,a,r0,r1,[Color("d8d2c0"),Color("7a8a94"),Color("c0714f")][k%3]*.9)
		b.rod(a,r0,.12,WHITE,4)
	b.tri(o+Vector3(-w*.5,y,z+.04),o+Vector3(w*.5,y,z+.04),o+Vector3(0.,y+rise-.2,z+.04),col*1.06)
	board(b,o+Vector3(0.,y+.1,z+.1),rise*.8,PAINT[(k+3)%6])
	# Veranda.
	for i in 5:b.box(o+Vector3(-w*.4+i*w*.2,3.05,z+1.2),Vector3(w*.2,.1,2.4),PAINT[(k+4)%6] if i%2==0 else WHITE,Basis(Vector3.RIGHT,.12))
	for s in [-1.,1.]:b.rod(o+Vector3(s*w*.48,.2,z+2.2),o+Vector3(s*w*.48,3.,z+2.2),.08,WOOD[1],5)
	for i in 7:Kit.glow(b,o+Vector3(-w*.45+i*w*.15,2.72-.16*sin(PI*i/6.),z+2.3),Vector3(.2,.24,.2),[Color("ffd86a"),Color("ff8a6a"),Color("8fe0ff")][i%3],Basis.IDENTITY,.9)
	Kit.words(b,["SURF","TACOS","WAX","POKE","ALOHA","JUICE"][k%6],o+Vector3(w*.18,3.34,z+2.36),.66,WHITE,Basis.IDENTITY,.8)
	for i in 3:board(b,o+Vector3(w*.5+.5,0.,z-.4+i*.7),2.2,PAINT[(k+i)%6],-.1)
	c.person(o+Vector3(w*.2,.2,z+1.6),Basis.IDENTITY)
	if rng.randf()<.5:c.person(o+Vector3(-w*.1,.2,z+1.9),Basis(Vector3.UP,PI))
	c.light(o+Vector3(0.,2.4,z+3.),Color(1.,.8,.5))

# Köpüklü dev dalga ve üstündeki sörfçü.
static func wave(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=c.pad(q)-Vector3.UP*.1
	var s=high/9.
	b.box(o-Vector3.UP*.4,Vector3(q.size.x-1.,1.2,q.size.y-1.4),Color("b7bdb8"))
	Kit.glow(b,o+Vector3.UP*.22,Vector3(q.size.x-2.,.05,q.size.y-2.4),Color("3fb0c0"),Basis.IDENTITY,.4)
	var m=o+Vector3(-3.6*s,.2,0.)
	# Kesit: sırttan yükselip öne kıvrılan eğri.
	var pts=[]
	for i in 15:
		var u=i/14.
		if u<.55:pts.append(Vector2(-3.4+u/.55*4.4,pow(u/.55,1.7)*6.4))
		else:
			var a=(u-.55)/.45*3.6
			pts.append(Vector2(1.+sin(a)*2.,6.4-1.8+cos(a)*1.8))
	var hue=[Color("1f6f94"),Color("2f93b4"),Color("55bcd0"),Color("9fe2e6")]
	var deep=q.size.y*.5-1.6
	for i in 14:
		for j in 5:
			var z0=-deep+j*deep*.4
			var z1=z0+deep*.4
			var g0=1.-.06*absf(j-2)
			var g1=1.-.06*absf(j-1)
			var a=m+Vector3(pts[i].x*s,pts[i].y*s*g0,z0)
			var e=m+Vector3(pts[i+1].x*s,pts[i+1].y*s*g0,z0)
			var f=m+Vector3(pts[i+1].x*s,pts[i+1].y*s*g1,z1)
			var h=m+Vector3(pts[i].x*s,pts[i].y*s*g1,z1)
			var col=hue[mini(3,int(i/3.6))]*(1. if (i+j)%2==0 else .94)
			b.quad(a,h,f,e,col)
			b.quad(e,f,h,a,col*.8)
	# Ön yüz dolgusu.
	for i in 7:
		var a=m+Vector3(pts[i].x*s,0.,deep)
		var e=m+Vector3(pts[i+1].x*s,0.,deep)
		b.quad(a,e,m+Vector3(pts[i+1].x*s,pts[i+1].y*s*.88,deep),m+Vector3(pts[i].x*s,pts[i].y*s*.88,deep),hue[1]*(.9+.05*(i%2)))
	for i in 16:
		var u=(i%8)/7.
		var p:Vector2=pts[14-int(i/8.)*2]
		b.box(m+Vector3(p.x*s+.3*sin(i*3.),p.y*s+.2*cos(i*2.),-deep+u*deep*2.),Vector3.ONE*(.6+.24*(i%3))*s,WHITE,Basis(Vector3(1.,1.,0.).normalized(),i))
	var r=m+Vector3(5.4*s,1.7*s,.4)
	for i in 5:b.box(m+Vector3((2.6+i*1.4)*s,(.7-.1*i)*s,.2*(i%2)),Vector3(1.8,1.2-.18*i,deep*1.7),hue[2+i%2],Basis(Vector3.BACK,-.1))
	b.box(r,Vector3(3.4,.14,.8),PAINT[k%6],Basis(Vector3.BACK,.2))
	for e in [-.5,.6]:b.rod(r+Vector3(e,.1,0.),r+Vector3(.1,1.,0.),.16,Color("c88a5a"),5)
	b.box(r+Vector3(.2,1.5,0.),Vector3(.5,1.,.5),PAINT[(k+2)%6],Basis(Vector3.BACK,-.24))
	for e in [-1.,1.]:b.rod(r+Vector3(.2,1.8,0.),r+Vector3(.2+e,2.1,.2*e),.1,Color("c88a5a"),5)
	b.box(r+Vector3(.34,2.3,0.),Vector3(.4,.44,.4),Color("c88a5a"))
	b.box(r+Vector3(.3,2.56,0.),Vector3(.46,.2,.46),Color("e8c060"))
	Kit.words(b,"WAVECREST",o+Vector3(0.,-.12,q.size.y*.5-.68),.6,PAINT[0])
	for i in 4:c.person(o+Vector3(-3.+i*2.2,0.,q.size.y*.5-.1),Basis(Vector3.UP,PI))
	c.light(o+Vector3(2.,3.,deep+1.),Color(.6,.94,1.))

static func fire(c,q:Rect2,k:int):
	var b=c.at(q.get_center())
	var o=c.pad(q)-Vector3.UP*.1
	b.box(o-Vector3.UP*.4,Vector3(q.size.x-.8,.94,q.size.y-.8),SAND)
	for i in 9:b.box(o+Vector3(cos(i*.7)*.9,.2,sin(i*.7)*.9),Vector3(.44,.36,.4),Color("8a8078"),Basis(Vector3.UP,i))
	for i in 3:b.rod(o+Vector3(cos(i*2.1)*.6,.1,sin(i*2.1)*.6),o+Vector3(0.,.9,0.),.1,WOOD[1],5)
	Kit.glow(b,o+Vector3.UP*.7,Vector3(.6,.9,.6),Color("ff9a3a"),Basis(Vector3.UP,.6),1.)
	Kit.glow(b,o+Vector3.UP*1.2,Vector3(.3,.6,.3),Color("ffe08a"),Basis(Vector3.UP,.2),1.)
	for i in 4:
		var a=i*1.57+.5+k
		var p=o+Vector3(cos(a)*2.4,0.,sin(a)*2.)
		b.box(p+Vector3.UP*.2,Vector3(1.7,.36,.44),WOOD[i%3],Basis(Vector3.UP,PI*.5-a))
		c.person(p+Vector3.UP*.1,Basis(Vector3.UP,-a-PI*.5))
	for i in 3:board(b,o+Vector3(2.6+.5*i,0.,-1.9),2.3,PAINT[(k+i)%6],.1*(i-1))
	c.light(o+Vector3(0.,1.8,.6),Color(1.,.62,.3))

static func hammock(c,q:Rect2,k:int):
	var b=c.at(q.get_center())
	var o=c.pad(q)-Vector3.UP*.1
	for i in 3:b.rod(o+Vector3(-3.4+i*3.4,-.3,-.3*(i%2)),o+Vector3(-3.4+i*3.4,2.8,-.3*(i%2)),.14,WOOD[1],6)
	for h in 2:
		for i in 8:
			var u=i/8.
			var v=(i+1)/8.
			var y=func(x:float)->float:return 2.1-1.3*sin(PI*x)
			var a=o+Vector3(-3.4+h*3.4+u*3.4,y.call(u),0.)
			var e=o+Vector3(-3.4+h*3.4+v*3.4,y.call(v),0.)
			var g0=.5*sin(PI*u)+.04
			var g1=.5*sin(PI*v)+.04
			var col=[PAINT[(k+h)%6],WHITE][i%2]
			b.quad(a+Vector3(0.,0.,g0),e+Vector3(0.,0.,g1),e-Vector3(0.,0.,g1),a-Vector3(0.,0.,g0),col)
			b.quad(e+Vector3(0.,0.,g1),a+Vector3(0.,0.,g0),a-Vector3(0.,0.,g0),e-Vector3(0.,0.,g1),col*.8)
	b.box(o+Vector3(-1.7,1.1,0.),Vector3(1.6,.34,.44),PAINT[(k+3)%6])
	b.box(o+Vector3(-.7,1.3,0.),Vector3(.34,.34,.36),Color("d8a078"))
	Liner.umbrella(b,o+Vector3(1.6,0.,2.),k)

# Kum üstünde küçük konser sahnesi.
static func stage(c,q:Rect2,high:float):
	var b=c.at(q.get_center())
	var o=c.pad(q)-Vector3.UP*.1
	b.box(o+Vector3(0.,.3,-2.),Vector3(12.,1.2,6.),WOOD[0])
	for s in [-1.,1.]:
		Kit.lattice(b,o+Vector3(s*5.6,.9,-4.),o+Vector3(s*5.6,high-1.,-4.),.6,WHITE)
		b.box(o+Vector3(s*4.8,2.4,-.4),Vector3(1.4,3.,1.2),Kit.DARK)
		for y in [1.6,2.6,3.5]:b.rod(o+Vector3(s*4.8,y,.2),o+Vector3(s*4.8,y,.26),.4,Color("5a6068"),9)
	b.box(o+Vector3(0.,(high+.6)*.5,-4.5),Vector3(10.6,high-1.8,.3),Color("2a4a6a"))
	# Arkada batan güneş panosu.
	for i in 5:Kit.glow(b,o+Vector3(0.,1.6+i*.62,-4.3),Vector3(6.4-i*1.1,.44,.08),[PAINT[4],PAINT[0],Color("ff9a4a"),PAINT[2],Color("ffe08a")][i],Basis.IDENTITY,.9)
	b.box(o+Vector3(0.,high-.8,-2.4),Vector3(12.4,.3,5.),WHITE,Basis(Vector3.RIGHT,.1))
	for i in 5:Kit.glow(b,o+Vector3(-4.4+i*2.2,high-1.2,-.1),Vector3(.5,.4,.4),PAINT[i],Basis.IDENTITY,1.)
	for i in 3:
		var p=o+Vector3(-2.4+i*2.4,.9,-1.4)
		c.person(p,Basis.IDENTITY)
		b.box(p+Vector3(.1,.9,.34),Vector3(1.1,.34,.12),PAINT[i*2],Basis(Vector3.BACK,.5))
	b.rod(o+Vector3(1.2,1.4,-3.),o+Vector3(1.2,1.4,-2.4),.6,PAINT[0],12)
	for i in 14:c.person(o+Vector3(-5.+(i%7)*1.6+.4*(i/7),0.,2.4+1.4*(i/7)),Basis(Vector3.UP,PI))
	c.light(o+Vector3(-3.,3.,1.),Color(1.,.6,.5))
	c.light(o+Vector3(3.,3.,1.),Color(.5,.8,1.))

# Balık lokantalı iskele, yanında demirli tekneler ve dalga bekleyenler.
static func pier(c):
	var rng=c.rng
	var track=c.track
	var sea:float=c.data.sea
	var x=lerpf(track.box.position.x,track.box.end.x,.3)
	var b=c.at(Vector2(x,sea-12.))
	for i in 30:
		var z=sea+18.-i*1.5
		b.box(Vector3(x,1.9,z),Vector3(5.4,.24,1.42),WOOD[i%3])
		if i%3==0:
			for s in [-1.,1.]:
				b.rod(Vector3(x+s*2.4,-2.,z),Vector3(x+s*2.4,2.9,z),.17,WOOD[1]*.8,6)
				if i%6==0:Kit.glow(b,Vector3(x+s*2.4,3.2,z),Vector3(.34,.42,.34),Color("ffe0a0"),Basis.IDENTITY,.8)
	for s in [-1.,1.]:b.box(Vector3(x+s*2.6,2.8,sea-3.6),Vector3(.1,.1,43.),WHITE)
	var o=Vector3(x,1.9,sea-30.)
	b.box(o,Vector3(18.,.4,13.),WOOD[0])
	for i in 5:
		for z in [-1.,1.]:b.rod(o+Vector3(-8.+i*4.,-4.,z*5.4),o+Vector3(-8.+i*4.,0.,z*5.4),.24,WOOD[1]*.8,6)
	b.box(o+Vector3(-2.,1.9,-1.),Vector3(11.,3.6,7.),PAINT[3])
	for i in 8:b.box(o+Vector3(-2.,.4+i*.44,2.52),Vector3(11.,.05,.04),PAINT[3]*.84)
	for i in 4:Kit.glow(b,o+Vector3(-6.+i*2.7,2.,2.55),Vector3(1.8,1.6,.08),Color("ffe2a0"),Basis.IDENTITY,.5)
	b.quad(o+Vector3(-8.2,3.5,3.2),o+Vector3(4.2,3.5,3.2),o+Vector3(4.2,5.6,-1.),o+Vector3(-8.2,5.6,-1.),PAINT[0])
	b.quad(o+Vector3(4.2,3.5,-5.2),o+Vector3(-8.2,3.5,-5.2),o+Vector3(-8.2,5.6,-1.),o+Vector3(4.2,5.6,-1.),PAINT[0]*.84)
	Kit.words(b,"FISH SHACK",o+Vector3(-2.,4.5,2.4),1.,WHITE,Basis.IDENTITY,.9)
	for i in 3:
		Liner.umbrella(b,o+Vector3(5.+1.6*(i%2),.2,-4.+i*3.6),i)
		c.person(o+Vector3(6.6,.2,-3.+i*3.6),Basis.IDENTITY)
	c.light(o+Vector3(0.,4.,6.),Color(1.,.8,.56))
	c.busy.append([Vector2(x,sea+18.),4.])
	for i in 9:
		var p=Vector3(lerpf(track.box.position.x,track.box.end.x,(i+.5)/9.)+rng.randf_range(-5.,5.),-.9,sea-rng.randf_range(15.,27.))
		if absf(p.x-x)<14.:continue
		var node=Node3D.new()
		node.position=p
		c.add_child(node)
		var g=c.batch()
		g.box(Vector3(0.,1.,0.),Vector3(2.8,.16,.7),PAINT[i%6])
		g.box(Vector3(1.6,1.04,0.),Vector3(.6,.14,.4),PAINT[i%6])
		g.box(Vector3(-.2,1.4,0.),Vector3(.44,.7,.44),PAINT[(i+3)%6])
		g.box(Vector3(-.2,1.92,0.),Vector3(.34,.36,.34),Color("c88a5a"))
		g.put(node,c.objects)
		c.waves.append([node,i*1.3,.1,-.9])
