extends RefCounted
# Fırtınalı denizde petrol platformu: sondaj kuleleri, alev bacaları, boru yolları, vinçler,
# helikopter pisti, yatakhane blokları, cankurtaran kapsülleri; altta sarı ayaklar ve köpüren deniz.
const Kit=preload("res://world/kit.gd")
const L=preload("res://world/land.gd")
const Deck=preload("res://race/sites/deck.gd")
const Liner=preload("res://race/sites/liner.gd")
const Harbour=preload("res://race/sites/harbour.gd")
const Refinery=preload("res://race/sites/refinery.gd")
const YELLOW:=Color("e8b02e")
const ORANGE:=Color("e0602a")
const GREY:=Color("8b949a")
const DARK:=Color("3a4046")
const WHITE:=Color("dfe3e2")
const PIPE:=[Color("c8372d"),Color("3f8fb0"),Color("e8b02e"),Color("9aa4a8"),Color("5a8a5e")]

static func build(c):
	var rng=c.rng
	var deck:Rect2=c.floor_
	var safe=deck.grow(-1.5)
	Liner.sea(c,deck)
	hull(c,deck)
	c.beside([14.,14.],3,2.4,func(q,room,k):
		if room<11. or not safe.encloses(q):return false
		derrick(c,q,minf(room,22.),k)
		return true,.25,61)
	c.beside([9.,9.],2,2.4,func(q,room,_k):
		if room<9. or not safe.encloses(q):return false
		Refinery.flare(c,L.xyz(q.get_center()),minf(room-4.6,16.))
		return true,.6,61)
	c.beside([21.,13.],3,2.4,func(q,room,k):
		if room<7. or not safe.encloses(q):return false
		quarters(c,q,minf(room,13.),k)
		return true,.8,61)
	c.beside([14.,14.],2,2.4,func(q,room,_k):
		if room<3. or not safe.encloses(q):return false
		helipad(c,q)
		return true,.45,61)
	c.beside([12.,10.],3,2.4,func(q,room,k):
		if room<9. or not safe.encloses(q):return false
		crane(c,q,minf(room,16.),k)
		return true,.1,41)
	c.beside([30.,17.],1,2.4,func(q,room,_k):
		if room<11. or not safe.encloses(q):return false
		Refinery.unit(c,q,minf(room-1.,16.))
		return true,.05,61)
	var n=[0]
	c.pack([[21.,13.],[14.,10.],[9.,7.],[6.,5.]],2.4,1.8,.62,func(q,room):
		if room<3. or not safe.encloses(q):return false
		n[0]+=1
		var k=n[0]
		if q.size.x>18.:
			if room>8. and k%2==0:quarters(c,q,minf(room,12.),k)
			else:rack(c,q,minf(room,7.),k)
		elif q.size.x>12.:
			if room>9. and k%3==0:crane(c,q,minf(room,15.),k)
			elif room>5. and k%3==1:tanks(c,q,minf(room,9.),k)
			else:boxes(c,q,room,k)
		elif q.size.x>8.:
			match k%3:
				0:drums(c,q,k)
				1:boxes(c,q,room,k)
				_:
					if room>4.6:pod(c,q,k)
					else:drums(c,q,k)
		else:manifold(c,q,k)
		return true)
	c.along_road(23.,1.2,func(p,out,_i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,.4) or not deck.has_point(q):return
		c.light(Kit.lamp(c.at(q),p,-out,6.4,1.8,YELLOW,Color("ffe2a8")),Color(1.,.86,.6))
		c.busy.append([q,.5]))
	c.along_road(8.,1.9,func(p,out,i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,1.2) or not deck.grow(-1.).has_point(q):return
		var b=c.at(q)
		var t=Basis(Vector3.UP.cross(out),Vector3.UP,out)
		match i%6:
			0,3:
				for k in 3:drum(b,p+t*Vector3(k*.84-.84,0.,.2*(k%2)),PIPE[(i+k)%5])
			1:
				# Dev vana.
				b.rod(p,p+Vector3.UP*1.1,.24,PIPE[i%5],8)
				b.rod(p-t.x*1.3+Vector3.UP*.6,p+t.x*1.3+Vector3.UP*.6,.3,PIPE[i%5],9)
				for k in 8:
					var a=TAU*k/8.
					var e=TAU*(k+1)/8.
					b.rod(p+t*Vector3(cos(a)*.6,1.3+sin(a)*.6,0.),p+t*Vector3(cos(e)*.6,1.3+sin(e)*.6,0.),.07,ORANGE,4)
				b.rod(p+t*Vector3(-.6,1.3,0.),p+t*Vector3(.6,1.3,0.),.05,ORANGE,4)
			2:
				for k in 2:worker(c,p+t*Vector3(k-.5,0.,.2),Basis(t.x,Vector3.UP,-out))
			4:
				# Halat makarası.
				b.rod(p-t.x*.8+Vector3.UP*.9,p+t.x*.8+Vector3.UP*.9,.55,Color("8a6a48"),12)
				for s in [-.8,.8]:b.rod(p+t.x*(s-.08)+Vector3.UP*.9,p+t.x*(s+.08)+Vector3.UP*.9,.9,YELLOW,14)
			_:
				b.box(p+Vector3.UP*.6,Vector3(2.2,1.2,1.),ORANGE,t)
				b.box(p+Vector3.UP*1.24,Vector3(2.3,.12,1.1),WHITE,t)
				Kit.words(b,"SOS",p+Vector3.UP*.62-out*.52,.6,WHITE,Basis(Vector3.UP.cross(-out),Vector3.UP,-out),.6)
		c.busy.append([q,1.3]))
	c.sponsors(130.,1.5,true)

static func worker(c,p:Vector3,t:Basis):
	c.person(p,t)
	var b=c.at(Vector2(p.x,p.z))
	b.box(p+Vector3.UP*1.72,Vector3(.42,.2,.44),YELLOW,t)

static func drum(b,p:Vector3,col:Color):
	b.rod(p,p+Vector3.UP*1.05,.36,col,9)
	for y in [.34,.7]:b.rod(p+Vector3.UP*y,p+Vector3.UP*(y+.06),.39,col*.8,9,-1.,false)

# Kenar kirişi, ayaklar, çapraz borular, denizde köpük.
static func hull(c,deck:Rect2):
	var pts=[deck.position,Vector2(deck.end.x,deck.position.y),deck.end,Vector2(deck.position.x,deck.end.y)]
	var low=-Liner.DEEP
	for s in 4:
		var a:Vector2=pts[s]
		var e:Vector2=pts[(s+1)%4]
		var run=a.distance_to(e)
		var way=(e-a)/run
		var out=Vector2(way.y,-way.x)
		var t=Basis(Vector3(way.x,0.,way.y),Vector3.UP,Vector3(-out.x,0.,-out.y))
		var n=ceili(run/12.)
		var w=run/n
		for i in n:
			var m=a+way*(i+.5)*w
			var b=c.at(m)
			var o=Vector3(m.x,0.,m.y)
			b.box(o-Vector3.UP*.9,Vector3(w,1.9,.9),YELLOW*(1. if i%2==0 else .94),t)
			if i%4==0:
				for k in 6:b.box(o+t*Vector3((k-2.5)*w/6.,-.9,0.),Vector3(w/14.,1.92,.96),DARK,t)
			b.box(o-Vector3.UP*4.2,Vector3(w,.8,.8),GREY*.8,t)
			for k in 2:
				var x=(k-.5)*w*.5
				b.rod(o+t*Vector3(x-w*.25*(1. if k==0 else -1.),-1.8,0.),o+t*Vector3(x+w*.25*(1. if k==0 else -1.),-4.,0.),.16,GREY*.7,5)
			# Korkuluk.
			for y in [.6,1.1]:b.box(o+Vector3.UP*y,Vector3(w,.08,.08),YELLOW,t)
			for k in 4:b.box(o+t*Vector3((k-1.5)*w*.25,.55,0.),Vector3(.1,1.1,.1),YELLOW,t)
			if i%3!=1:continue
			# Kalın ayak ve dibinde köpük.
			var f=o-Vector3(out.x,0.,out.y)*3.
			b.rod(f+Vector3.UP*(low-1.),f-Vector3.UP*1.6,1.9,YELLOW*.9,12)
			b.rod(f+Vector3.UP*(low-1.),f+Vector3.UP*(low+1.6),1.96,ORANGE*.7,12)
			b.rod(f+Vector3.UP*(low+.05),f+Vector3.UP*(low+.16),3.3,Color("dfeaec"),12)
			var g=f+t.x*w*3.
			if i+3<n:
				b.rod(f+Vector3.UP*(low+2.),g-Vector3.UP*4.6,.34,GREY,6)
				b.rod(g+Vector3.UP*(low+2.),f-Vector3.UP*4.6,.34,GREY,6)
			Kit.glow(b,o+t*Vector3(0.,-1.,-.7),Vector3(.5,.3,.3),Color("ffd28a"),t,.8)
	# Yanaşmış ikmal gemisi, güneyde.
	var node=Node3D.new()
	node.position=Vector3(deck.get_center().x+20.,low,deck.end.y+13.)
	c.add_child(node)
	var g=c.batch()
	g.box(Vector3(0.,1.,0.),Vector3(32.,3.,8.),ORANGE)
	for i in 4:g.box(Vector3(16.6+i,1.2+.1*i,0.),Vector3(1.2,3.,7.-1.8*i),ORANGE)
	g.box(Vector3(-4.,2.6,0.),Vector3(24.,.3,7.),Color("5f7a6a"))
	g.box(Vector3(10.,4.8,0.),Vector3(6.,4.6,6.4),WHITE)
	g.box(Vector3(10.6,8.,0.),Vector3(4.6,2.,5.6),WHITE)
	Kit.glow(g,Vector3(10.6,8.2,2.84),Vector3(4.2,.8,.06),Color("ffe2a0"),Basis.IDENTITY,.6)
	for i in 5:Harbour.container(g,Vector3(-13.+i*3.6,2.7,.4*(i%2)-.2),Basis(Vector3.UP,PI*.5),PIPE[i])
	g.rod(Vector3(9.,9.,0.),Vector3(9.,12.6,0.),.12,YELLOW,5)
	g.put(node,c.objects)
	c.waves.append([node,.7,.05,low])

# Sondaj kulesi: kafes, taç makarası, boru rafı, flama ışıkları.
static func derrick(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var r=q.size.x*.32
	var top=high-1.4
	var col=[YELLOW,ORANGE,WHITE][k%3]
	b.box(o+Vector3.UP*1.1,Vector3(q.size.x-1.,.5,q.size.y-1.),GREY)
	for s in [-1.,1.]:
		for z in [-1.,1.]:b.box(o+Vector3(s*r,.5,z*r),Vector3(1.,1.,1.),DARK)
	var had=[]
	var n=6
	for i in n+1:
		var u=i/float(n)
		var e=lerpf(r,r*.26,u)
		var y=1.3+(top-1.3)*u
		var ring=[o+Vector3(-e,y,e),o+Vector3(e,y,e),o+Vector3(e,y,-e),o+Vector3(-e,y,-e)]
		for j in 4:
			b.rod(ring[j],ring[(j+1)%4],.12,col,4)
			if had.size()>0:
				b.rod(had[j],ring[j],.2,col,5)
				b.rod(had[j],ring[(j+1)%4],.08,col*.9,4)
				b.rod(had[(j+1)%4],ring[j],.08,col*.9,4)
		had=ring
		if i%2==0:Kit.glow(b,ring[1],Vector3(.36,.36,.36),Color("ff5a3a"),Basis.IDENTITY,1.)
	b.box(o+Vector3.UP*(top+.4),Vector3(r*.8,.8,r*.8),DARK)
	b.rod(o+Vector3.UP*1.3,o+Vector3.UP*top,.2,GREY*1.2,7)
	b.box(o+Vector3.UP*top*.55,Vector3(1.3,1.9,1.3),ORANGE)
	b.box(o+Vector3(0.,2.7,-1.2),Vector3(r*2.1,2.6,2.6),WHITE*.9)
	Kit.glow(b,o+Vector3(0.,2.9,.12),Vector3(r*1.7,.9,.06),Color("ffe2a0"),Basis.IDENTITY,.7)
	for i in 9:b.rod(o+Vector3(-r*.8+i*.24,1.4,1.6),o+Vector3(-r*.56+i*.13,top*.62,.7),.09,GREY*(1.+.1*(i%2)),4)
	for i in 6:b.rod(o+Vector3(-q.size.x*.4,1.5+.3*(i/3),r+.7+(i%3)*.5),o+Vector3(q.size.x*.4,1.5+.3*(i/3),r+.7+(i%3)*.5),.2,PIPE[3]*(1.-.08*(i%2)),6)
	for i in 2:worker(c,o+Vector3(1.+i*1.4,1.35,2.4),Basis.IDENTITY)
	c.light(o+Vector3(0.,4.,4.),Color(1.,.88,.66)*1.2)
	c.light(o+Vector3(0.,top*.7,1.),Color(1.,.5,.36)*.7)

# Yatakhane: üst üste beyaz modüller, dış merdiven, damda çanak.
static func quarters(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var n=int((high-1.6)/2.8)
	var w=q.size.x-3.
	var d=q.size.y-4.
	for f in n:
		var y=.5+f*2.8
		var e=w-(3. if f==n-1 and n>1 else 0.)
		var x=(w-e)*-.5
		b.box(o+Vector3(x,y+1.3,-.6),Vector3(e,2.5,d),WHITE*(1.-.04*(f%2)))
		b.box(o+Vector3(0.,y-.02,-.2),Vector3(w+1.4,.22,d+2.),GREY)
		b.box(o+Vector3(x,y+2.3,-.6+d*.5+.03),Vector3(e,.3,.05),ORANGE if f%2==0 else YELLOW)
		for i in int(e/2.):
			var p=o+Vector3(x-e*.5+1.+i*2.,y+1.4,-.6+d*.5+.05)
			if (i+f*3+k)%7==3:b.box(p-Vector3.UP*.3,Vector3(1.,1.9,.08),ORANGE)
			else:Kit.glow(b,p,Vector3(1.,.9,.08),Color("ffe2a0") if (i*3+f+k)%4!=0 else Color("4a5a66"),Basis.IDENTITY,.5)
		for h in [.6,1.1]:b.box(o+Vector3(0.,y+h,-.2+d*.5+1.),Vector3(w+1.4,.07,.07),YELLOW)
		if f<n-1:
			var s=1. if f%2==0 else -1.
			b.box(o+Vector3(w*.5-3.,y+1.4,-.2+d*.5+.6),Vector3(4.6,.16,.8),YELLOW,Basis(Vector3.BACK,s*.62))
	var t=o+Vector3(0.,.5+n*2.8,-.6)
	b.rod(t+Vector3(-w*.3,0.,0.),t+Vector3(-w*.3,.9,0.),.2,GREY,6)
	b.rod(t+Vector3(-w*.3,.8,0.),t+Vector3(-w*.3+.4,1.4,.4),.3,WHITE,12,1.2)
	b.rod(t+Vector3(w*.1,0.,0.),t+Vector3(w*.1,2.4,0.),.08,ORANGE,4)
	Kit.glow(b,t+Vector3(w*.1,2.5,0.),Vector3.ONE*.3,Color("ff5a3a"),Basis.IDENTITY,1.)
	Kit.words(b,"STORMRIG",o+Vector3(-w*.12,.5+(n-1)*2.8+.54,-.6+d*.5+.1),.8,Color("3a4a5a"))
	c.light(o+Vector3(0.,3.,q.size.y*.5),Color(1.,.86,.6))

static func helipad(c,q:Rect2):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	Deck.heli(c,b,o,5.4)
	for i in 3:worker(c,o+Vector3(-4.+i*.9,0.,6.2),Basis(Vector3.UP,PI))

# Kaideli vinç: kabin, kafes bom, kancada yük.
static func crane(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var way=1. if k%2==0 else -1.
	b.rod(o,o+Vector3.UP*high*.4,1.2,YELLOW,12)
	b.rod(o+Vector3.UP*high*.38,o+Vector3.UP*high*.42,1.8,GREY,12)
	var h=o+Vector3.UP*high*.42
	b.box(h+Vector3(-.6*way,1.2,0.),Vector3(4.,2.4,2.6),ORANGE)
	b.box(h+Vector3(1.6*way,1.3,1.2),Vector3(1.4,1.8,1.2),Color("2c3a44"))
	b.box(h+Vector3(-3.*way,1.,0.),Vector3(1.4,1.8,2.4),DARK)
	var tip=o+Vector3(way*q.size.x*.44,high-.5,1.)
	Kit.lattice(b,h+Vector3(way*.8,1.8,0.),tip,1.,YELLOW)
	b.rod(h+Vector3(-1.6*way,2.4,0.),h+Vector3(-1.*way,5.,0.),.16,YELLOW,5)
	b.rod(h+Vector3(-1.*way,5.,0.),tip,.05,DARK,3)
	var y=high*.3
	b.rod(tip,Vector3(tip.x,o.y+y+2.8,tip.z),.05,DARK,3)
	var m=Vector3(tip.x,o.y+y,tip.z)
	for s in [-1.,1.]:b.rod(m+Vector3(s*1.8,2.,0.),m+Vector3(0.,2.8,0.),.04,DARK,3)
	b.box(m+Vector3.UP,Vector3(4.,2.,2.),PIPE[k%5])
	for i in 7:b.box(m+Vector3(-1.7+i*.56,1.,1.02),Vector3(.12,1.8,.06),PIPE[k%5]*.8)
	Kit.glow(b,tip+Vector3.UP*.3,Vector3.ONE*.34,Color("ff5a3a"),Basis.IDENTITY,1.)
	for i in 4:drum(b,o+Vector3(-way*(2.6+.8*(i%2)),0.,2.4+.8*(i/2)),PIPE[(i+k)%5])
	worker(c,o+Vector3(way*2.,0.,3.8),Basis.IDENTITY)
	c.light(o+Vector3(0.,3.,4.),Color(1.,.86,.6))

# Katlı boru rafı.
static func rack(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var w=q.size.x-1.
	var n=2 if high>4.6 else 1
	for i in 5:
		var x=-w*.5+.4+i*(w-.8)/4.
		for z in [-3.,3.]:b.box(o+Vector3(x,(n*2.+.6)*.5,z),Vector3(.34,n*2.+.6,.34),GREY)
		for f in n:b.box(o+Vector3(x,2.+f*2.,0.),Vector3(.3,.3,6.4),GREY)
	for f in n:
		for j in 6:
			var z=-2.5+j
			var col=PIPE[(j+f*2+k)%5]
			var r=.24+.12*((j+f)%3)
			b.rod(o+Vector3(-w*.5,2.2+f*2.+r,z),o+Vector3(w*.5,2.2+f*2.+r,z),r,col,8)
			if j%2==0:
				b.rod(o+Vector3(-w*.2+j,2.2+f*2.+r,z),o+Vector3(-w*.2+j,0.,z),r*.8,col,7)
				for e in 3:b.rod(o+Vector3(-w*.4+e*w*.36,2.2+f*2.+r,z),o+Vector3(-w*.4+e*w*.36+.24,2.2+f*2.+r,z),r*1.4,col*.8,8)
	for i in 3:
		b.rod(o+Vector3(-w*.3+i*w*.3,0.,4.6),o+Vector3(-w*.3+i*w*.3,1.6,4.6),.7,WHITE,10,.6)
		b.rod(o+Vector3(-w*.3+i*w*.3,1.6,4.6),o+Vector3(-w*.3+i*w*.3,2.,4.6),.16,ORANGE,6)
	worker(c,o+Vector3(w*.2,0.,5.2),Basis.IDENTITY)
	c.light(o+Vector3(0.,3.4,4.),Color(1.,.86,.6)*.9)

static func tanks(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	for i in 2:
		var p=o+Vector3(-3.4+i*6.6,0.,-.6)
		var h=high-1.8-.9*i
		Kit.tank(b,p,2.6,h,[WHITE,ORANGE,Color("b4bdc0")][(i+k)%3])
		for y in 3:b.rod(p+Vector3.UP*(1.+y*h*.3),p+Vector3.UP*(1.2+y*h*.3),2.68,GREY,16,-1.,false)
		for y in int(h/.5):b.box(p+Vector3(.4,.4+y*.5,2.66),Vector3(.6,.08,.1),YELLOW)
	b.rod(o+Vector3(-.9,1.2,-.6),o+Vector3(.8,1.2,-.6),.34,PIPE[k%5],8)
	b.rod(o+Vector3(-3.4,.8,2.),o+Vector3(-3.4,.8,4.),.3,PIPE[(k+1)%5],8)
	c.light(o+Vector3(0.,3.,4.4),Color(1.,.86,.6)*.8)

static func boxes(c,q:Rect2,room:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var n=int((q.size.x-1.)/3.)
	for i in n:
		for f in 1+int((i+k)%2==0 and room>5.6):
			Harbour.container(b,o+Vector3(-(n-1)*1.5+i*3.,f*2.6,0.),Basis(Vector3.UP,PI*.5),PIPE[(i*2+f+k)%5])

static func drums(c,q:Rect2,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	for i in 12:
		if (i+k)%7==6:continue
		drum(b,o+Vector3(-3.+(i%6)*1.04,0.,-1.4+int(i/6.)*1.1),PIPE[(i/2+k)%5])
	b.box(o+Vector3(0.,.12,1.7),Vector3(6.,.24,1.8),Color("8a6a48"))
	for i in 5:b.rod(o+Vector3(-2.6,.5+.36*(i/3),1.2+(i%3)*.44),o+Vector3(2.8,.5+.36*(i/3),1.2+(i%3)*.44),.2,GREY*(1.+.1*(i%2)),7)

# Turuncu cankurtaran kapsülü, kızakta.
static func pod(c,q:Rect2,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var t=Basis(Vector3.BACK,-.3 if k%2==0 else .3)
	for z in [-1.1,1.1]:
		b.box(o+t*Vector3(0.,1.5,z),Vector3(8.,.24,.24),GREY,t)
		for x in [-2.8,2.8]:
			var y=(o+t*Vector3(x,1.4,z)).y
			b.box(Vector3(o.x+x,(o.y+y)*.5,o.z+z),Vector3(.24,y-o.y,.24),GREY)
	var m=o+t*Vector3(0.,2.8,0.)
	b.rod(m-t.x*1.9,m+t.x*1.9,1.15,ORANGE,12)
	b.rod(m+t.x*1.9,m+t.x*3.2,1.15,ORANGE*1.05,12,.3)
	b.rod(m-t.x*1.9,m-t.x*2.7,1.15,ORANGE*.94,12,.6)
	b.box(m-t.x*1.1+t.y*1.1,Vector3(1.4,.8,1.3),ORANGE,t)
	Kit.glow(b,m-t.x*1.1+t.y*1.16+Vector3(0.,0.,.67),Vector3(1.1,.4,.05),Color("ffe2a0"),t,.5)
	b.box(m+Vector3(0.,0.,1.12),Vector3(3.4,.16,.1),WHITE,t)
	worker(c,o+Vector3(-3.2,0.,2.6),Basis.IDENTITY)

static func manifold(c,q:Rect2,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	for i in 3:
		var x=-1.7+i*1.7
		var col=PIPE[(i+k)%5]
		b.rod(o+Vector3(x,0.,-.6),o+Vector3(x,1.7,-.6),.26,col,8)
		b.rod(o+Vector3(x,1.7,-.6),o+Vector3(x,1.7,1.2),.26,col,8)
		b.rod(o+Vector3(x,1.7,1.2),o+Vector3(x,0.,1.2),.26,col,8)
		b.rod(o+Vector3(x,1.9,.3),o+Vector3(x,2.4,.3),.07,DARK,5)
		b.rod(o+Vector3(x,2.4,.3),o+Vector3(x,2.5,.3),.44,ORANGE,9)
	b.box(o+Vector3(0.,.9,-1.),Vector3(4.6,.12,.12),GREY)
