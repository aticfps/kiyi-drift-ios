extends RefCounted
# Dev kızıl ağaçlar ve ağaç evleri: gövdeye dolanan merdivenler, halka sahanlıklar, asma köprüler,
# içi oyuk kütükler, baykuş heykeli, korucu kulübesi, dallarda fenerler.
const Kit=preload("res://world/kit.gd")
const L=preload("res://world/land.gd")
const Flora=preload("res://world/flora.gd")
const Resort=preload("res://race/sites/resort.gd")
const BARK:=[Color("8a4f34"),Color("7a4530"),Color("9a5a3c")]
const WOOD:=[Color("a37c50"),Color("8f6a44"),Color("b58c5e")]
const ROOF:=[Color("d0803a"),Color("b0523a"),Color("3f6f86"),Color("c89a3e")]
const LEAF:=[Color("3f6e3a"),Color("4a7c40"),Color("376436")]
const MOSS:=Color("6f9a4a")

static func build(c):
	var rng=c.rng
	var track=c.track
	c.beside([24.,12.],5,2.6,func(q,room,k):
		if room<9. or Resort.rise(q)>5.:return false
		bridge(c,q,minf(room,17.),k)
		return true,.25,61)
	c.beside([13.,12.],9,2.6,func(q,room,k):
		if room<8. or Resort.rise(q)>4.5:return false
		home(c,q,minf(room,17.),k)
		return true,.6,41)
	c.beside([12.,11.],2,2.6,func(q,room,k):
		if room<6. or Resort.rise(q)>3.6:return false
		owl(c,q,minf(room,10.),k)
		return true,.1,61)
	c.beside([15.,11.],3,2.6,func(q,room,k):
		if room<5. or Resort.rise(q)>3.:return false
		cabin(c,q,minf(room,8.),k)
		return true,.85,41)
	c.beside([11.,8.],6,2.6,func(q,room,k):
		if room<3.4 or Resort.rise(q)>3.:return false
		if k%2==0:log_(c,q,k)
		else:stump(c,q,k)
		return true,.4)
	var n=[0]
	c.pack([[13.,12.],[8.,8.],[10.,7.]],2.4,2.4,.085,func(q,room):
		if track.beyond(q.get_center())>32. or n[0]>190 or Resort.rise(q)>4.5:return false
		n[0]+=1
		if q.size.x>12.:
			if room<8.:return false
			home(c,q,minf(room,16.),n[0])
		elif q.size.x<9.:
			if room<7.:return false
			giant(c,q.get_center(),minf(room,20.),1.3+.3*(n[0]%3),n[0])
		elif n[0]%2==0:log_(c,q,n[0])
		else:stump(c,q,n[0])
		return true)
	c.along_road(20.,1.4,func(p,out,_i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,.6):return
		var b=c.at(q)
		b.rod(p-Vector3.UP*.2,p+Vector3.UP*3.2,.14,WOOD[1],6,.1)
		b.rod(p+Vector3.UP*3.,p+Vector3.UP*3.3-out*1.1,.08,WOOD[1],5)
		lantern(b,p+Vector3.UP*2.8-out*1.1)
		c.light(p+Vector3.UP*2.6-out*1.1,Color(1.,.76,.42))
		c.busy.append([q,.7]))
	c.along_road(9.,2.1,func(p,out,i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,1.2):return
		var b=c.at(q)
		var t=Basis(Vector3.UP.cross(out),Vector3.UP,out)
		match i%5:
			0:
				# Üç mantar.
				for k in 3:
					var m=p+t*Vector3(k*.9-.9,0.,.3*(k%2))
					b.rod(m,m+Vector3.UP*(.5+.2*k),.14,Color("efe4cc"),6)
					b.rod(m+Vector3.UP*(.46+.2*k),m+Vector3.UP*(.8+.2*k),.5,Color("c8472e"),9,.1)
			1,3:
				for k in 5:b.box(p+t*Vector3(rng.randf_range(-1.4,1.4),.24,rng.randf_range(-.5,.6)),Vector3(1.1,.8,.9)*rng.randf_range(.6,1.1),[Color("7c7a72"),MOSS*.8,Color("8c8a80")][k%3],Basis(Vector3(.2,1.,.1).normalized(),k*1.4))
			2:
				for k in 2:c.person(p+t*Vector3(k-.5,0.,.2),Basis(t.x,Vector3.UP,-out))
			_:
				b.rod(p,p+Vector3.UP*2.2,.12,WOOD[1],6)
				for k in 2:b.box(p+Vector3.UP*(1.9-.5*k),Vector3(1.5,.4,.1),WOOD[2],Basis(Vector3.UP.cross(-out),Vector3.UP,-out)*Basis(Vector3.BACK,.1-.2*k))
		c.busy.append([q,1.3]))
	c.sponsors(150.,1.3)

static func lantern(b,p:Vector3):
	b.box(p+Vector3.UP*.34,Vector3(.44,.1,.44),Kit.DARK)
	Kit.glow(b,p+Vector3.UP*.08,Vector3(.32,.4,.32),Color("ffc25a"),Basis.IDENTITY,1.)
	b.box(p-Vector3.UP*.16,Vector3(.4,.08,.4),Kit.DARK)

# Dev gövde: kabuk olukları, yayılan kökler, tepede seyrek kat kat iğne yaprak. Gövde yarıçapını döndürür.
static func giant(c,at:Vector2,high:float,r:float,k:int,leaves:=true):
	var rng=c.rng
	var b=c.at(at)
	var o=L.xyz(at)
	var col=BARK[k%3]
	var top=high*(.84 if leaves else 1.)
	b.rod(o-Vector3.UP*.6,o+Vector3.UP*1.4,r*1.36,col*.86,12,r)
	b.rod(o+Vector3.UP*1.4,o+Vector3.UP*top,r,col,12,r*.4)
	for i in 10:
		var a=TAU*i/10.+k
		var d=Vector3(cos(a),0.,sin(a))
		b.rod(o+d*r*1.06+Vector3.UP*.8,o+d*r*.42+Vector3.UP*top*.98,.16*r,col*(.76 if i%2==0 else 1.14),4,.1*r)
		if i%2==0:b.rod(o+d*r*.9+Vector3.UP*1.3,o+d*r*2.1-Vector3.UP*.3,.36*r,col*.9,6,.12*r)
	if not leaves:return
	var had=b.tag
	b.tag=Vector2(5.,.24)
	for i in 6:
		var u=i/5.
		var y=lerpf(high*.55,high-1.3,u)
		var e=lerpf(3.3,2.1,u)*clampf(high/13.,.72,1.1)
		var a=i*2.4+k
		var m=o+Vector3(cos(a)*e*.62*(1.-u),y,sin(a)*e*.56*(1.-u))
		if i<5:b.rod(o+Vector3.UP*(y-.8),m,.2,col*.8,5,.1)
		Flora.crown(b,rng,m,Vector3(e,e*.42,e*.86),LEAF[(i+k)%3],14,.35)
	b.tag=had

# Halka sahanlık; içinden gövde geçer.
static func ring(b,o:Vector3,r:float,edge:=true):
	for i in 12:
		var a=TAU*i/12.
		var e=TAU*(i+1)/12.
		var u=Vector3(cos(a),0.,sin(a))
		var v=Vector3(cos(e),0.,sin(e))
		var col=WOOD[i%3]
		b.tri(o,o+v*r,o+u*r,col)
		b.quad(o+u*r-Vector3.UP*.24,o+u*r,o+v*r,o+v*r-Vector3.UP*.24,col*.8)
		b.tri(o-Vector3.UP*.24,o+u*r-Vector3.UP*.24,o+v*r-Vector3.UP*.24,col*.5)
		if i%2==0:b.rod(o+u*r*.92-Vector3.UP*.2,o+u*r*.2-Vector3.UP*2.,.1,WOOD[1],5)
		if edge:
			b.rod(o+u*r*.96,o+u*r*.96+Vector3.UP*.9,.06,WOOD[1],4)
			b.rod(o+u*r*.96+Vector3.UP*.86,o+v*r*.96+Vector3.UP*.86,.05,WOOD[2],4)

# Gövdeye yaslı küçük ev.
static func nest(b,o:Vector3,s:float,k:int):
	b.box(o+Vector3.UP*1.1*s,Vector3(3.2,2.2,2.6)*s,WOOD[k%3]*1.06)
	for i in 6:b.box(o+Vector3(-1.4+i*.56,1.1,1.32)*s,Vector3(.06,2.2,.04)*s,WOOD[1]*.7)
	b.box(o+Vector3(-.8,.9,1.34)*s,Vector3(.8,1.6,.08)*s,ROOF[(k+1)%4])
	b.rod(o+Vector3(.7,1.3,1.3)*s,o+Vector3(.7,1.3,1.4)*s,.52*s,WOOD[2],10)
	Kit.glow(b,o+Vector3(.7,1.3,1.42)*s,Vector3(.66,.66,.06)*s,Color("ffd27a"),Basis(Vector3.BACK,.785),.8)
	b.rod(o+Vector3.UP*2.1*s,o+Vector3.UP*4.*s,2.5*s,ROOF[k%4],7,.1)
	b.rod(o+Vector3.UP*2.*s,o+Vector3.UP*2.14*s,2.56*s,ROOF[k%4]*.7,7)
	b.rod(o+Vector3(1.1,2.8,-.6)*s,o+Vector3(1.1,4.,-.6)*s,.2*s,Color("7a7470"),6)

static func stairs(b,o:Vector3,r:float,h:float,from:float):
	var n=int(h/.42)
	for i in n:
		var a=from+i*.3
		var d=Vector3(cos(a),0.,sin(a))
		b.box(o+d*(r+.6)+Vector3.UP*(i*.42+.2),Vector3(1.4,.12,.5),WOOD[i%3],Basis(Vector3.UP,-a))
		if i%2==0:b.rod(o+d*(r+1.2)+Vector3.UP*(i*.42+.2),o+d*(r+1.2)+Vector3.UP*(i*.42+1.1),.04,WOOD[1],4)

static func home(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())+Vector3(0.,0.,-1.)
	var r=1.5
	giant(c,Vector2(o.x,o.z),high,r,k)
	var y=minf(high*.4,4.4)
	stairs(b,o,r,y,k*1.3)
	ring(b,o+Vector3.UP*y,4.4)
	var s=clampf((high*.62-y)/3.4,.7,1.)
	nest(b,o+Vector3(-1.5 if k%2==0 else 1.5,y,2.1),s,k)
	lantern(b,o+Vector3(2.9 if k%2==0 else -2.9,y-.9,2.9))
	c.person(o+Vector3(2.7 if k%2==0 else -2.7,y,2.2),Basis.IDENTITY)
	# Lastik salıncak ve ip merdiven.
	var e=o+Vector3(3.6 if k%2==0 else -3.6,0.,1.4)
	b.rod(e+Vector3.UP*y,e+Vector3.UP*1.4,.05,WOOD[2],4)
	b.rod(e+Vector3(0.,.9,-.14),e+Vector3(0.,.9,.14),.6,Color("2a2a2c"),12)
	if high>12.:
		ring(b,o+Vector3.UP*(y+4.6),2.8)
		lantern(b,o+Vector3(1.9,y+4.,1.6))
	c.light(o+Vector3(0.,y+1.8,4.2),Color(1.,.76,.42))
	c.light(o+Vector3(0.,1.8,4.),Color(1.,.76,.42)*.7)

# İki dev ağaç arasında asma köprü ve iki ev.
static func bridge(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())+Vector3(0.,0.,-.6)
	var x=q.size.x*.5-4.6
	var base=maxf(L.y(Vector2(o.x-x,o.z)),L.y(Vector2(o.x+x,o.z)))
	var y=base-o.y+minf(high*.38,5.)
	for s in [-1.,1.]:
		var p=Vector2(o.x+s*x,o.z)
		giant(c,p,high-(1. if s>0. else 0.),1.6,k+int(s>0.))
		var m=Vector3(p.x,o.y+y,p.y)
		ring(b,m,3.9,false)
		nest(b,m+Vector3(-s*.2,0.,1.9),.86,k+int(s>0.)*2)
		lantern(b,m+Vector3(s*3.,-.8,1.8))
		c.light(m+Vector3(0.,1.8,4.),Color(1.,.76,.42))
	stairs(b,L.xyz(Vector2(o.x-x,o.z)),1.6,y-(L.y(Vector2(o.x-x,o.z))-o.y),2.4)
	var a=o+Vector3(-x+3.6,y,0.)
	var e=o+Vector3(x-3.6,y,0.)
	var n=int(a.distance_to(e)/.5)
	var had=a
	for i in n+1:
		var u=i/float(n)
		var p=a.lerp(e,u)-Vector3.UP*1.1*sin(PI*u)
		b.box(p,Vector3(.42,.12,1.7),WOOD[i%3])
		for s in [-.8,.8]:
			var t=Vector3(0.,.95,s)
			if i>0:b.rod(had+t,p+t,.05,WOOD[2]*1.1,4)
			if i%2==0:b.rod(p+Vector3(0.,0.,s),p+t,.03,WOOD[2],3)
		had=p
	c.person(a.lerp(e,.5)-Vector3.UP*1.05,Basis(Vector3.UP,PI*.5))
	c.person(a.lerp(e,.3)-Vector3.UP*.8,Basis(Vector3.UP,-PI*.5))
	for i in 6:Kit.glow(b,a.lerp(e,(i+.5)/6.)+Vector3(0.,.9-1.1*sin(PI*(i+.5)/6.),.86),Vector3(.2,.26,.2),Color("ffd86a"),Basis.IDENTITY,1.)
	c.light(o+Vector3(0.,y,2.4),Color(1.,.8,.5)*.8)

# İçinden geçilen oyuk kütük.
static func log_(c,q:Rect2,k:int):
	var b=c.at(q.get_center())
	var o=c.pad(q)-Vector3.UP*.3
	var r=1.7
	var w=q.size.x*.5-1.
	var col=BARK[k%3]
	var t=Basis(Vector3.UP,.16*(1. if k%2==0 else -1.))
	for i in 12:
		var a=TAU*i/12.
		var e=TAU*(i+1)/12.
		var u=t*Vector3(0.,sin(a),cos(a))
		var v=t*Vector3(0.,sin(e),cos(e))
		var m=o+Vector3.UP*r*.9
		b.quad(m-t.x*w+u*r,m+t.x*w+u*r,m+t.x*w+v*r,m-t.x*w+v*r,col*(1. if i%2==0 else .9))
		b.quad(m+t.x*w+u*r*.74,m-t.x*w+u*r*.74,m-t.x*w+v*r*.74,m+t.x*w+v*r*.74,Color("4a2f22"))
		for s in [-1.,1.]:
			if s>0.:b.quad(m+t.x*w+u*r*.74,m+t.x*w+v*r*.74,m+t.x*w+v*r,m+t.x*w+u*r,Color("d0a070"))
			else:b.quad(m-t.x*w+v*r*.74,m-t.x*w+u*r*.74,m-t.x*w+u*r,m-t.x*w+v*r,Color("d0a070"))
	for i in 5:
		var p=o+t*Vector3(-w*.7+i*w*.34,r*1.84,.3*sin(i*2.))
		b.box(p,Vector3(1.1,.24,.9),MOSS*(.8+.1*(i%2)),t*Basis(Vector3.UP,i))
	b.rod(o+t*Vector3(w*.3,r*1.7,0.),o+t*Vector3(w*.44,r*2.4,.2),.2,col,5,.08)
	c.person(o+t*Vector3(-w*.3,r*1.9,0.),Basis.IDENTITY)
	c.light(o+Vector3(0.,1.6,2.6),Color(1.,.8,.5)*.5)

# Kocaman kütük üstünde sofra.
static func stump(c,q:Rect2,k:int):
	var b=c.at(q.get_center())
	var o=c.pad(q)-Vector3.UP*.3
	var r=q.size.y*.34
	b.rod(o,o+Vector3.UP*1.4,r*1.12,BARK[k%3],14,r)
	for i in 4:b.rod(o+Vector3.UP*(1.4+.02*i),o+Vector3.UP*(1.43+.02*i),r*(.96-.24*i),[Color("d0a070"),Color("bf8d5e")][i%2],14)
	for i in 7:
		var a=TAU*i/7.
		b.rod(o+Vector3(cos(a)*r*.9,.7,sin(a)*r*.9),o+Vector3(cos(a)*r*1.7,-.1,sin(a)*r*1.5),.4,BARK[k%3]*.88,6,.14)
	b.box(o+Vector3(0.,1.9,0.),Vector3(1.7,.12,1.),WOOD[2])
	lantern(b,o+Vector3(0.,2.16,0.))
	for s in [-1.,1.]:c.person(o+Vector3(s*1.3,1.46,.1),Basis(Vector3.UP,-s*PI*.5))
	c.light(o+Vector3(0.,2.8,1.6),Color(1.,.76,.42)*.8)

# Oyma baykuş.
static func owl(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=c.pad(q)-Vector3.UP*.1
	var s=high/9.
	b.rod(o-Vector3.UP*.4,o+Vector3.UP*.6,4.*s,Color("7c7a72"),12)
	var body=Color("9a6a42")
	b.rod(o+Vector3.UP*.6,o+Vector3.UP*2.4*s,1.7*s,body,12,2.5*s)
	b.rod(o+Vector3.UP*2.4*s,o+Vector3.UP*5.4*s,2.5*s,body,12,2.1*s)
	b.rod(o+Vector3.UP*5.4*s,o+Vector3.UP*7.6*s,2.3*s,body*1.08,12,1.7*s)
	for y in 4:
		for x in 5-y%2:b.box(o+Vector3((x-(4-y%2)*.5)*.66,2.+y*.76,2.2-.1*absf(x-2.))*s,Vector3(.5,.5,.24)*s,Color("e2c08a") if y%2==0 else Color("caa070"),Basis(Vector3.BACK,.785))
	for e in [-1.,1.]:
		b.box(o+Vector3(e*2.3,3.6,.3)*s,Vector3(.7,3.4,2.2)*s,body*.74,Basis(Vector3.BACK,e*.14))
		b.rod(o+Vector3(e*.86,6.5,1.84)*s,o+Vector3(e*.86,6.5,2.2)*s,.84*s,Color("efe0bc"),14)
		Kit.glow(b,o+Vector3(e*.86,6.5,2.24)*s,Vector3(.72,.72,.1)*s,Color("ffc23a"),Basis(Vector3.BACK,.785),.9)
		b.box(o+Vector3(e*.86,6.5,2.32)*s,Vector3(.3,.3,.08)*s,Kit.DARK)
		b.rod(o+Vector3(e*1.2,7.3,.2)*s,o+Vector3(e*1.7,8.8,.2)*s,.6*s,body*.9,6,.05)
		for i in 3:b.rod(o+Vector3(e*.9+(i-1)*.34,.7,1.8)*s,o+Vector3(e*.9+(i-1)*.34,.7,2.5)*s,.18*s,Color("e0a83a"),5)
	b.rod(o+Vector3(0.,6.1,2.1)*s,o+Vector3(0.,5.6,2.7)*s,.34*s,Color("e0a83a"),6,.04)
	for i in 3:c.person(o+Vector3(-2.+i*2.,0.,q.size.y*.5-.6),Basis(Vector3.UP,PI))
	c.light(o+Vector3(0.,3.4,q.size.y*.5),Color(1.,.8,.46))

# Korucu kulübesi, önünde kamp masası.
static func cabin(c,q:Rect2,high:float,k:int):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=c.pad(q)-Vector3.UP*.1
	var w=9.
	b.box(o+Vector3(-1.,-.2,-1.),Vector3(w+2.,1.,8.),Color("7c7a72"))
	for y in 6:b.box(o+Vector3(-1.,.6+y*.5,-1.8),Vector3(w+(.6 if y%2==0 else 0.),.46,5.4),WOOD[y%2])
	var z=.92
	for s in [-1.,1.]:Kit.glow(b,o+Vector3(-1.+s*2.8,2.,z),Vector3(1.5,1.2,.08),Color("ffd27a"),Basis.IDENTITY,.7)
	b.box(o+Vector3(-1.,1.6,z),Vector3(1.3,2.3,.1),ROOF[0])
	var top=minf(high,6.6)
	for s in [-1.,1.]:
		var a=o+Vector3(-1.-w*.5-.7,3.4,-1.8+s*3.6)
		var e=o+Vector3(-1.+w*.5+.7,3.4,-1.8+s*3.6)
		var r0=o+Vector3(-1.-w*.5-.7,top,-1.8)
		var r1=o+Vector3(-1.+w*.5+.7,top,-1.8)
		if s>0.:b.quad(a,e,r1,r0,ROOF[0])
		else:b.quad(e,a,r0,r1,ROOF[0]*.8)
		b.tri(o+Vector3(-1.+s*w*.5,3.4,-1.8+s*2.7),o+Vector3(-1.+s*w*.5,3.4,-1.8-s*2.7),o+Vector3(-1.+s*w*.5,top-.2,-1.8),WOOD[1])
	b.box(o+Vector3(1.8,top-.3,-3.),Vector3(1.,2.,1.),Color("7c7a72"))
	c.vents.append([o+Vector3(1.8,top+1.,-3.),.5])
	b.box(o+Vector3(-1.,3.2,z+1.3),Vector3(4.4,.8,.14),WOOD[2])
	Kit.words(b,"RANGER",o+Vector3(-1.,3.2,z+1.4),.56,Color("ffe08a"),Basis.IDENTITY,.8)
	for s in [-1.,1.]:b.rod(o+Vector3(-1.+s*2.,.3,z+1.2),o+Vector3(-1.+s*2.,3.4,z+1.2),.12,WOOD[1],6)
	Kit.car(b,o+Vector3(4.4,0.,3.),Basis(Vector3.UP,.3),Color("4f7a4a"),rng)
	c.person(o+Vector3(-2.4,.3,z+.9),Basis.IDENTITY)
	for i in 8:b.rod(o+Vector3(-6.4,.3+.36*(i/4),1.+(i%4)*.4),o+Vector3(-5.,.3+.36*(i/4),1.+(i%4)*.4),.18,BARK[i%3],6)
	c.light(o+Vector3(-1.,2.6,z+2.6),Color(1.,.78,.44))
