extends RefCounted
# Kızıl üs: beyaz yaşam kubbeleri, körüklü geçitler, sera, iniş aracı, gezgin araçlar, çanak antenler,
# güneş tarlaları, kızıl kayalar, astronotlar.
const Kit=preload("res://world/kit.gd")
const L=preload("res://world/land.gd")
const Balloons=preload("res://race/sites/balloons.gd")
const WHITE:=Color("e8e6e2")
const GREY:=Color("8a8c92")
const DARK:=Color("33343c")
const ORANGE:=Color("e8762c")
const FOIL:=Color("d8a840")
const PANEL:=Color("26407a")
const ROCK:=[Color("a04c2c"),Color("8a3e26"),Color("b85c34")]
const CYAN:=Color("7ae8ff")

static func build(c):
	var track=c.track
	c.beside([26.,17.],4,2.6,func(q,room,k):
		if room<6.:return false
		habitat(c,q,minf(room,10.),k)
		return true,.12,61)
	c.beside([15.,15.],3,2.6,func(q,room,k):
		if room<9.:return false
		lander(c,q,minf(room,15.),k)
		return true,.35,61)
	c.beside([20.,12.],2,2.6,func(q,room,k):
		if room<5.:return false
		greenhouse(c,q,minf(room,7.),k)
		return true,.6,61)
	c.beside([12.,11.],3,2.6,func(q,room,k):
		if room<8.:return false
		dish(c,q,minf(room,12.),k)
		return true,.8,61)
	c.beside([13.,9.],4,2.6,func(q,room,k):
		if room<4.6:return false
		rover(c,q,k)
		return true,.25,41)
	c.beside([18.,13.],4,2.6,func(q,room,k):
		if room<9.:return false
		mesa(c,q,minf(room,17.),k)
		return true,.5,61)
	var n=[0]
	c.pack([[18.,12.],[12.,9.],[8.,7.]],2.6,2.4,.2,func(q,room):
		if room<2.6 or track.beyond(q.get_center())>33.:return false
		n[0]+=1
		var k=n[0]
		if q.size.x>17.:
			if k%3==0 and room>9.:mesa(c,q,minf(room,15.),k)
			else:solar(c,q,k)
		elif q.size.x>11.:
			if k%3==0 and room>4.6:rover(c,q,k)
			elif k%3==1 and room>5.:pods(c,q,k)
			else:boulders(c,q,minf(room,7.),k)
		elif k%2==0:boulders(c,q,minf(room,4.6),k)
		else:cargo(c,q,k)
		return true)
	c.along_road(18.,1.3,func(p,out,i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,.6):return
		var b=c.at(q)
		b.box(p+Vector3.UP*.2,Vector3(1.,.4,1.),GREY)
		b.rod(p,p+Vector3.UP*3.8,.11,WHITE,6)
		b.box(p+Vector3.UP*3.8-out*.4,Vector3(1.3,.2,1.),DARK,Basis(Vector3.UP.cross(out),Vector3.UP,out))
		Kit.glow(b,p+Vector3.UP*3.68-out*.4,Vector3(1.,.08,.7),Color("fff4e0"),Basis(Vector3.UP.cross(out),Vector3.UP,out),1.4)
		Kit.glow(b,p+Vector3.UP*4.1,Vector3(.24,.3,.24),[Color("ff5a4a"),CYAN][i%2],Basis.IDENTITY,1.6)
		c.light(p-out*1.+Vector3.UP*3.2,Color(1.1,1.,.88))
		c.busy.append([q,1.]))
	c.along_road(9.,2.,func(p,out,i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,1.3):return
		var b=c.at(q)
		var t=Basis(Vector3.UP.cross(out),Vector3.UP,out)
		match i%5:
			0,3:
				for k in 3:rock(b,p+t*Vector3(k*1.1-1.1,.2,.3*(k%2)),.5+.2*((i+k)%3),i+k)
			1:
				for k in 2:astronaut(b,p+t*Vector3(k*1.5-.7,0.,.2),Basis(t.x,Vector3.UP,-out),i+k)
			2:
				b.rod(p,p+Vector3.UP*2.4,.05,GREY,4)
				b.box(p+t*Vector3(.6,2.,0.),Vector3(1.2,.7,.05),ORANGE,t)
				b.box(p+t*Vector3(.6,2.,.03)-out*.06,Vector3(1.2,.2,.05),WHITE,t)
			_:
				for k in 2:b.box(p+t*Vector3(k*1.3-.6,.45,0.),Vector3(1.1,.9,.9),[WHITE,ORANGE][k],t)
				Kit.glow(b,p+t*Vector3(-.6,.95,0.),Vector3(.5,.1,.5),CYAN,t,1.)
		c.busy.append([q,1.6]))
	c.sponsors(130.,1.6,true)

static func rock(b,p:Vector3,r:float,k:int):
	# Çokyüzlü taş: iki halka ve tepe.
	var n=7
	for i in n:
		var a=TAU*i/n+k
		var e=TAU*(i+1)/n+k
		var f=func(x,j,y,w):return p+Vector3(cos(x)*w*r*(1.+.2*sin(j*2.7+k)),y*r,sin(x)*w*r*(1.+.2*sin(j*2.7+k)))
		var j1=(i+1)%n
		var u=f.call(a,i,.7,.86)
		var v=f.call(e,j1,.7,.86)
		b.quad(f.call(a,i,-.4,1.05),u,v,f.call(e,j1,-.4,1.05),ROCK[(i+k)%3])
		b.tri(u,p+Vector3(.1*sin(k),1.15,0.)*r,v,ROCK[2]*1.12 if i%2==0 else ROCK[2])

static func boulders(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var r=minf(high*.56,q.size.y*.27)
	rock(b,o+Vector3(-q.size.x*.12,r*.3,-q.size.y*.1),r,k)
	rock(b,o+Vector3(q.size.x*.22,r*.2,.6),r*.62,k+3)
	for i in 5:rock(b,o+Vector3(q.size.x*.36*cos(i*1.9+k),.1,q.size.y*.36*sin(i*1.9+k)),.4+.1*(i%3),k+i)

# Katmanlı kızıl masa kaya.
static func mesa(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center(),-.4)
	b.tag=Vector2(3.,.4)
	var y=0.
	var rx=q.size.x*.46
	var rz=q.size.y*.44
	var n=13
	for l in 5:
		var h=high/5.3
		var rx1=rx*(.9 if l%2==0 else .8)
		var rz1=rz*(.9 if l%2==0 else .8)
		for i in n:
			var a=TAU*i/n
			var e=TAU*(i+1)/n
			var f=func(x,j,w,d,up):
				var s=1.+.12*sin(j*2.3+k+l*.4)
				return o+Vector3(cos(x)*w*s+.5*sin(k+l)*l*.4,up,sin(x)*d*s)
			var j1=(i+1)%n
			var col=[ROCK[1],ROCK[2],ROCK[0],Color("c87a4a"),ROCK[1]][l]
			b.quad(f.call(a,i,rx,rz,y),f.call(a,i,rx1,rz1,y+h),f.call(e,j1,rx1,rz1,y+h),f.call(e,j1,rx,rz,y),col*(1. if i%2==0 else .93))
			b.tri(f.call(a,i,rx1,rz1,y+h),o+Vector3(.5*sin(k+l)*l*.4,y+h+.2,0.),f.call(e,j1,rx1,rz1,y+h),ROCK[2]*1.1)
		y+=h
		rx=rx1*(.95 if l%2==0 else .84)
		rz=rz1*(.95 if l%2==0 else .84)
	b.tag=Vector2.ZERO
	for i in 4:rock(b,o+Vector3(q.size.x*.43*cos(i*1.4+.4),.3,q.size.y*.44*absf(sin(i*1.4+.4))),.8+.2*(i%3),k+i)
	if k%2==0:
		b.rod(o+Vector3.UP*high*.94,o+Vector3.UP*(high+1.6),.08,GREY,5)
		Kit.glow(b,o+Vector3.UP*(high+1.7),Vector3(.34,.34,.34),Color("ff5a4a"),Basis.IDENTITY,1.8)

static func astronaut(b,p:Vector3,t:Basis,k:int):
	for s in [-1.,1.]:
		b.rod(p+t*Vector3(s*.24,0.,0.),p+t*Vector3(s*.2,.9,0.),.2,WHITE,7)
		b.box(p+t*Vector3(s*.24,.1,.08),Vector3(.36,.2,.54),GREY,t)
		b.rod(p+t*Vector3(s*.42,1.5,0.),p+t*Vector3(s*.76,.94+.4*float((k+int(s))%2),.2),.16,WHITE,6)
	b.box(p+t*Vector3(0.,1.24,0.),Vector3(.76,.86,.5),WHITE,t)
	b.box(p+t*Vector3(0.,1.3,-.4),Vector3(.7,.9,.34),GREY,t)
	b.box(p+t*Vector3(0.,1.2,.27),Vector3(.4,.24,.06),[ORANGE,Color("3a8ae0")][k%2],t)
	b.rod(p+Vector3.UP*1.66,p+Vector3.UP*2.2,.36,WHITE,10,.24)
	b.box(p+t*Vector3(0.,1.94,.26),Vector3(.5,.34,.24),FOIL,t)

static func ball(b,p:Vector3,r:float,col:Color,n:=20):
	Balloons.lathe(b,p,[[0.,r],[r*.36,r*.94],[r*.66,r*.76],[r*.88,r*.48],[r,.06]],n,func(i,k):return col*(1. if (i/2+k)%2==0 else .93))

# İki kubbe ve tüp modüller; aralarında körüklü geçitler, hava kilidi, çatı ışıkları.
static func habitat(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var r=minf(5.4,high-1.4)
	var at=[[-6.6,-1.4,r],[6.2,-2.4,r*.78]]
	for e in at:
		var p=o+Vector3(e[0],0.,e[1])
		var w:float=e[2]
		b.rod(p,p+Vector3.UP*.9,w+.3,GREY,20)
		ball(b,p+Vector3.UP*.9,w,WHITE)
		b.rod(p+Vector3.UP*1.7,p+Vector3.UP*2.1,w*.985,ORANGE,20,w*.965)
		for i in 7:
			var a=PI*(.08+.14*i)
			Kit.glow(b,p+Vector3(cos(a)*w*.97,2.7,sin(a)*w*.97),Vector3(1.,.7,.2),Color("ffe6a8"),Basis(Vector3.UP,PI*.5-a)*Basis(Vector3.RIGHT,-.4),.8)
		b.rod(p+Vector3.UP*(w+.8),p+Vector3.UP*(w+1.1),1.1,DARK,12)
		Kit.glow(b,p+Vector3.UP*(w+1.14),Vector3(1.2,.1,1.2),CYAN,Basis.IDENTITY,1.)
	# Geçit.
	var a=o+Vector3(-6.6+r*.8,1.4,-1.8)
	var z=o+Vector3(6.2-r*.6,1.4,-2.4)
	for i in 9:b.rod(a.lerp(z,i/9.),a.lerp(z,(i+.86)/9.),1.3+.14*(i%2),[WHITE,GREY][i%2],12)
	# Öndeki yatık modül ve hava kilidi.
	var m=o+Vector3(1.8,1.7,4.)
	b.rod(m-Vector3.RIGHT*4.6,m+Vector3.RIGHT*4.6,1.6,WHITE,14)
	for x in [-4.6,-1.6,1.4,4.4]:b.rod(m+Vector3.RIGHT*x,m+Vector3.RIGHT*(x+.4),1.72,ORANGE if x<-4. or x>4. else GREY,14,-1.,false)
	for x in [-3.,0.,2.9]:Kit.glow(b,m+Vector3(x,.6,1.36),Vector3(1.3,.6,.2),Color("ffe6a8"),Basis(Vector3.RIGHT,-.4),.8)
	Kit.words(b,"ARES %d"%(k%9+1),m+Vector3(0.,1.5,.6),.9,DARK,Basis(Vector3.RIGHT,-1.1))
	b.box(m+Vector3(-5.6,-.3,0.),Vector3(1.8,2.6,2.4),GREY)
	b.box(m+Vector3(-5.6,-.4,1.24),Vector3(1.2,1.9,.1),ORANGE)
	b.rod(o+Vector3(0.,0.,-5.6),o+Vector3(0.,high,-5.6),.12,GREY,5)
	Kit.glow(b,o+Vector3(0.,high,-5.6),Vector3(.4,.4,.4),Color("ff5a4a"),Basis.IDENTITY,1.8)
	for i in 2:astronaut(b,o+Vector3(-7.+i*1.8,0.,5.4+.6*i),Basis(Vector3.UP,.4*i),i+k)
	c.light(m+Vector3(0.,1.4,3.4),Color(1.,.88,.66))
	c.light(o+Vector3(-6.6,2.6,r+1.6),Color(1.,.88,.66))

# İniş aracı: dört ayak, yaldızlı gövde, beyaz kabin; altında yanık daire.
static func lander(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var s=high/14.
	b.rod(o+Vector3.UP*.02,o+Vector3.UP*.1,6.4,Color("6a6460"),22)
	b.rod(o+Vector3.UP*.1,o+Vector3.UP*.12,3.4,Color("4a3a34"),18)
	for i in 12:
		var a=TAU*i/12.
		Kit.glow(b,o+Vector3(cos(a)*5.9,.16,sin(a)*5.9),Vector3(.5,.1,.5),[ORANGE,Color("fff0d0")][i%2],Basis.IDENTITY,1.4)
	for i in 4:
		var a=TAU*(i+.5)/4.
		var d=Vector3(cos(a),0.,sin(a))
		b.rod(o+(d*2.2+Vector3.UP*4.6)*s,o+(d*5.2+Vector3.UP*.4)*s,.2*s,FOIL,7)
		b.rod(o+(d*2.4+Vector3.UP*2.6)*s,o+(d*4.4+Vector3.UP*1.6)*s,.13*s,GREY,5)
		b.rod(o+d*5.2*s+Vector3.UP*.1,o+(d*5.2+Vector3.UP*.5)*s,.8*s,GREY,10)
	b.rod(o+Vector3.UP*1.2*s,o+Vector3.UP*2.6*s,1.5*s,DARK,12,.7*s)
	b.rod(o+Vector3.UP*2.4*s,o+Vector3.UP*5.2*s,2.9*s,FOIL,8)
	for i in 8:
		var a=TAU*i/8.
		b.box(o+Vector3(cos(a)*2.76,3.8,sin(a)*2.76)*s,Vector3(.2,2.,1.2)*s,FOIL*(1.2 if i%2==0 else .8),Basis(Vector3.UP,-a))
	b.rod(o+Vector3.UP*5.2*s,o+Vector3.UP*5.6*s,3.1*s,GREY,8)
	b.rod(o+Vector3.UP*5.6*s,o+Vector3.UP*9.6*s,2.6*s,WHITE,14,2.*s)
	b.rod(o+Vector3.UP*7.*s,o+Vector3.UP*7.5*s,2.46*s,ORANGE,14,2.4*s)
	b.rod(o+Vector3.UP*9.6*s,o+Vector3.UP*11.6*s,2.*s,WHITE*.95,14,.9*s)
	for x in [-1.,1.]:Kit.glow(b,o+Vector3(x*.9,8.5,2.05)*s,Vector3(.9,1.,.2)*s,Color("ffe6a8"),Basis(Vector3.RIGHT,-.15),1.)
	b.rod(o+Vector3.UP*11.6*s,o+Vector3.UP*12.2*s,.9*s,DARK,10)
	b.rod(o+Vector3(1.6,10.,0.)*s,o+Vector3(2.8,12.6,0.)*s,.07,GREY,4)
	b.rod(o+Vector3(2.8,12.6,0.)*s,o+Vector3(3.,13.,.1)*s,.2*s,WHITE,10,.9*s)
	for i in 6:b.box(o+Vector3(0.,.6+.7*i,4.8-.36*i)*s,Vector3(1.1,.1,.2)*s,GREY)
	for i in 2:astronaut(b,o+Vector3(-2.+i*4.4,0.,6.2),Basis(Vector3.UP,.5-i),i+k)
	c.light(o+Vector3(0.,3.4,5.),Color(1.,.84,.6)*1.1)

# Uzun cam sera: içi yemyeşil, mor ışıklı.
static func greenhouse(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var w=q.size.x-3.4
	var r=minf(4.2,high-1.)
	b.box(o+Vector3.UP*.3,Vector3(w+.8,.6,r*2.+.8),GREY)
	for z in 4:
		b.box(o+Vector3(0.,.8,-r+1.+z*(r*2.-2.)/3.),Vector3(w-.8,.5,.9),Color("5a4030"))
		for i in 11:
			var p=o+Vector3(-w*.46+i*w*.092,1.4,-r+1.+z*(r*2.-2.)/3.)
			b.box(p,Vector3(.8,.8,.7),[Color("58a840"),Color("7ac84a"),Color("3f8a3c")][(i+z)%3],Basis(Vector3.UP,i))
			if (i+z)%4==0:b.box(p+Vector3(.2,.5,.2),Vector3(.34,.34,.34),[Color("e83a3a"),Color("f0b030")][z%2])
	for i in 8:
		var x=-w*.5+w*i/7.
		var had=o+Vector3(x,.6,r)
		for j in 8:
			var a=PI*(j+1)/8.
			var e=o+Vector3(x,.6+r*.9*sin(a),r*cos(a))
			b.rod(had,e,.12,WHITE,5)
			had=e
	for a in [.18,.36,.5,.64,.82]:b.rod(o+Vector3(-w*.5,.6+r*.9*sin(PI*a),r*cos(PI*a)),o+Vector3(w*.5,.6+r*.9*sin(PI*a),r*cos(PI*a)),.09,WHITE,5)
	for i in 4:Kit.glow(b,o+Vector3(-w*.36+i*w*.24,r*.9+.3,0.),Vector3(2.,.12,.24),Color("e88aff"),Basis.IDENTITY,1.6)
	for s in [-1.,1.]:
		b.rod(o+Vector3(s*w*.5,.6,0.)+Vector3.RIGHT*s*.1,o+Vector3(s*(w*.5+.1),.6,0.),.1,WHITE,4)
		b.box(o+Vector3(s*(w*.5+.8),1.4,0.),Vector3(1.6,2.8,2.6),WHITE)
		b.box(o+Vector3(s*(w*.5+.8),2.84,0.),Vector3(1.8,.2,2.8),ORANGE)
	astronaut(b,o+Vector3(w*.3,0.,r+1.2),Basis.IDENTITY,k)
	c.light(o+Vector3(0.,2.6,1.),Color(1.,.6,1.)*1.1)

static func dish(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var s=high/11.
	b.box(o+Vector3.UP*.5,Vector3(5.,1.,5.)*s,GREY)
	b.rod(o+Vector3.UP*1.*s,o+Vector3.UP*5.*s,1.2*s,WHITE,12,.8*s)
	b.box(o+Vector3.UP*5.2*s,Vector3(2.,1.4,1.6)*s,DARK)
	var t=Basis(Vector3.UP,[.5,-.6,.1][k%3])*Basis(Vector3.RIGHT,.7)
	var m=o+Vector3.UP*5.8*s
	var n=20
	var ring=[[0.,.5],[.5,2.4],[1.3,3.9],[2.3,5.]]
	for r in 3:
		for i in n:
			var a=TAU*i/n
			var e=TAU*(i+1)/n
			var f=func(x,v):return m+t*(Vector3(cos(x)*v[1],v[0],sin(x)*v[1])*s)
			b.quad(f.call(a,ring[r]),f.call(a,ring[r+1]),f.call(e,ring[r+1]),f.call(e,ring[r]),WHITE*(.8 if i%2==0 else .72))
			b.quad(f.call(e,ring[r]),f.call(e,ring[r+1]),f.call(a,ring[r+1]),f.call(a,ring[r]),WHITE*(1. if (i+r)%2==0 else .94))
			if r==2:b.rod(f.call(a,ring[3]),f.call(e,ring[3]),.12*s,ORANGE,4)
	for i in 3:
		var a=TAU*i/3.
		b.rod(m+t*(Vector3(cos(a)*3.6,1.2,sin(a)*3.6)*s),m+t*(Vector3(0.,4.6,0.)*s),.08*s,GREY,4)
	b.box(m+t*(Vector3(0.,4.6,0.)*s),Vector3(.8,.8,.8)*s,DARK,t)
	Kit.glow(b,m+t*(Vector3(0.,5.1,0.)*s),Vector3(.3,.3,.3)*s,Color("ff5a4a"),t,1.8)
	b.box(o+Vector3(3.6,.8,3.2)*s,Vector3(1.8,1.6,1.4)*s,WHITE)
	c.light(o+Vector3(0.,2.6,4.6),Color(1.,.9,.72))

# Altı tekerli gezgin.
static func rover(c,q:Rect2,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var t=Basis(Vector3.UP,[.15,-.2,2.9][k%3])
	var col=[WHITE,ORANGE][k%2]
	for x in [-3.2,0.,3.2]:
		for z in [-1.7,1.7]:
			b.rod(o+t*Vector3(x,.9,z-.45),o+t*Vector3(x,.9,z+.45),.9,DARK,12)
			b.rod(o+t*Vector3(x,.9,z-.5),o+t*Vector3(x,.9,z+.5),.44,GREY,8)
	b.box(o+t*Vector3(0.,1.5,0.),Vector3(8.,.5,2.4),GREY,t)
	b.box(o+t*Vector3(1.8,2.8,0.),Vector3(4.,2.2,2.9),col,t)
	b.box(o+t*Vector3(3.9,2.9,0.),Vector3(.3,1.3,2.5),Color("2a4a5a"),t)
	b.box(o+t*Vector3(1.8,2.95,1.47),Vector3(2.,.9,.06),Color("2a4a5a"),t)
	b.box(o+t*Vector3(1.8,3.98,0.),Vector3(3.6,.16,2.6),[ORANGE,WHITE][k%2],t)
	b.box(o+t*Vector3(-2.2,2.,0.),Vector3(3.4,.5,2.8),DARK,t)
	for i in 3:rock(b,o+t*Vector3(-3.+i*.9,2.3,.3*(i%2)),.5,k+i)
	for z in [-1.,1.]:Kit.glow(b,o+t*Vector3(4.05,2.,z),Vector3(.12,.3,.5),Color("fff4d8"),t,1.6)
	b.rod(o+t*Vector3(.6,4.,-.8),o+t*Vector3(.6,5.4,-.8),.06,GREY,4)
	b.rod(o+t*Vector3(.6,5.4,-.8),o+t*Vector3(.7,5.7,-.6),.12,WHITE,10,.6)
	for i in 7:
		for z in [-1.7,1.7]:b.box(o+t*Vector3(-5.-i*.7,.03,z),Vector3(.36,.04,.8),ROCK[1]*.8,t)
	astronaut(b,o+Vector3(-1.4,0.,3.6),Basis.IDENTITY,k)
	c.light(o+t*Vector3(5.6,1.8,0.),Color(1.,.94,.8))

static func solar(c,q:Rect2,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var t=Basis(Vector3.RIGHT,.5)
	for r in 2:
		for i in 3:
			var p=o+Vector3(-5.4+i*5.4,1.7,-2.6+r*5.2)
			b.rod(p-Vector3.UP*1.7,p,.16,GREY,6)
			b.box(p,Vector3(4.8,.14,3.2),WHITE,t)
			b.box(p+t.y*.09,Vector3(4.6,.06,3.),PANEL,t)
			for x in 4:b.box(p+t*Vector3(-1.4+x*.94,.13,0.),Vector3(.07,.02,3.),Color("7a9ad0"),t)
			for z in 2:b.box(p+t*Vector3(0.,.13,-.5+z),Vector3(4.6,.02,.07),Color("7a9ad0"),t)
	b.box(o+Vector3(q.size.x*.44,.7,0.),Vector3(1.2,1.4,1.2),WHITE)
	Kit.glow(b,o+Vector3(q.size.x*.44,1.45,0.),Vector3(.6,.1,.6),Color("8af0a0"),Basis.IDENTITY,1.4)
	if k%2==0:astronaut(b,o+Vector3(-2.7,0.,0.),Basis.IDENTITY,k)

static func pods(c,q:Rect2,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	for i in 3:
		var p=o+Vector3(-3.6+i*3.6,0.,.5*(i%2)-.6)
		b.rod(p,p+Vector3.UP*3.4,1.5,[WHITE,ORANGE,WHITE][(i+k)%3],14)
		b.rod(p+Vector3.UP*3.4,p+Vector3.UP*4.2,1.5,WHITE*.95,14,.5)
		for y in [.6,2.4]:b.rod(p+Vector3.UP*y,p+Vector3.UP*(y+.24),1.58,GREY,14,-1.,false)
		b.rod(p+Vector3.UP*4.2,p+Vector3.UP*4.6,.3,DARK,8)
		if i<2:b.rod(p+Vector3(0.,.8,1.3),p+Vector3(3.6,.8,1.3),.16,FOIL,6)
	b.box(o+Vector3(3.8,.6,3.),Vector3(1.6,1.2,1.),GREY)
	Kit.glow(b,o+Vector3(3.8,.8,3.52),Vector3(1.,.4,.05),CYAN,Basis.IDENTITY,1.)
	c.vents.append([o+Vector3(0.,4.8,-.6),.2])

static func cargo(c,q:Rect2,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	for i in 4:
		var p=o+Vector3(-1.5+(i%2)*2.5,.8 if i<3 else 2.3,(-.9 if i<2 else 1.1) if i<3 else -.9)
		if i==3:p.x=o.x-1.5
		b.box(p,Vector3(2.1,1.5,1.7),[WHITE,ORANGE,GREY,WHITE][(i+k)%4])
		b.box(p+Vector3.UP*.76,Vector3(2.2,.08,.3),DARK)
		Kit.glow(b,p+Vector3(.6,.3,.88),Vector3(.3,.2,.05),[CYAN,Color("8af0a0")][i%2],Basis.IDENTITY,1.)
	astronaut(b,o+Vector3(1.4,0.,1.8),Basis.IDENTITY,k)
