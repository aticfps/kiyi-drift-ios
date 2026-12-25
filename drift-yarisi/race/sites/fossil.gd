extends RefCounted
# Fosil vadisi: kumdan çıkan dev iskeletler, kazı çukurları, çadırlar, eleme masaları, müze evi,
# iskeleler, kaya kuleleri, ayak izleri.
const Kit=preload("res://world/kit.gd")
const L=preload("res://world/land.gd")
const Mountain=preload("res://race/sites/mountain.gd")
const Resort=preload("res://race/sites/resort.gd")
const BONE:=Color("ece1c6")
const SHADE:=Color("cdbf9f")
const ROCK:=[Color("b5764a"),Color("c98d5a"),Color("a0603c"),Color("d8a878")]
const CANVAS:=[Color("d8cba6"),Color("b9a878"),Color("c98a4a")]
const WOOD:=Color("8f6a45")

static func build(c):
	var rng=c.rng
	var track=c.track
	Mountain.faces(c,Color("b98a58"))
	c.beside([30.,13.],7,3.,func(q,room,k):
		if room<7. or Resort.rise(q)>3.4:return false
		if k%2==0:sauropod(c,q,minf(room,14.))
		else:hunter(c,q,minf(room,11.),k)
		return true,.25,61)
	c.beside([18.,12.],9,2.8,func(q,room,k):
		if room<4. or Resort.rise(q)>3.:return false
		match k%3:
			0:pit(c,q)
			1:horned(c,q)
			_:ribs(c,q,minf(room,8.))
		return true,.6,31)
	c.beside([16.,11.],1,2.6,func(q,room,_k):
		if room<7. or Resort.rise(q)>3.:return false
		museum(c,q,minf(room,9.))
		return true,.45,61)
	c.beside([11.,9.],9,2.4,func(q,room,k):
		if room<3.8 or Resort.rise(q)>3.:return false
		if k%3==2:sieve(c,q)
		else:tents(c,q,k)
		return true,.9)
	var n=[0]
	c.pack([[17.,12.],[9.,8.]],3.4,3.4,.12,func(q,room):
		if track.beyond(q.get_center())>27. or room<4. or n[0]>70:return false
		n[0]+=1
		if q.size.x>12.:
			if Resort.rise(q)>3.:return false
			match rng.randi()%4:
				0:pit(c,q)
				1:ribs(c,q,minf(room,7.))
				2:horned(c,q)
				_:tents(c,q,n[0])
		else:hoodoo(c,q.get_center(),minf(room,rng.randf_range(4.,13.)))
		return true)
	c.lamps(52.,1.4,5.,Color(1.,.8,.52))
	c.along_road(12.,2.,func(p,out,i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,1.3):return
		var b=c.at(q)
		var t=Basis(Vector3.UP.cross(out),Vector3.UP,out)
		match i%5:
			0:skull(b,p,Basis(Vector3.UP,i*1.3),.7)
			1:
				for k in 3:b.box(p+t*Vector3((k%2)*1.-.4,.35+.7*int(k/2.),.1*k),Vector3(.96,.68,.8),WOOD*rng.randf_range(.86,1.1),t)
				b.box(p+t*Vector3(.1,1.5,.2),Vector3(.7,.1,.5),BONE,t)
			2:
				b.rod(p,p+Vector3.UP*2.2,.08,WOOD,5)
				b.box(p+Vector3.UP*2.,Vector3(1.9,.8,.1),Color("e8d8b0"),t)
				skull(b,p+Vector3.UP*2.1-out*.2,t*Basis(Vector3.UP,PI*.5),.18)
			3:
				for k in 5:b.box(p+Vector3(rng.randf_range(-1.3,1.3),.2,rng.randf_range(-1.,1.)),Vector3(.8,.6,.7)*rng.randf_range(.5,1.3),ROCK[k%4],Basis(Vector3(.2,1.,.1).normalized(),k))
			_:bone(b,p+t*Vector3(-1.1,.25,0.),p+t*Vector3(1.1,.4,.3),.17)
		c.busy.append([q,1.5]))
	c.sponsors(140.,1.4)

static func bone(b,a:Vector3,e:Vector3,r:float):
	var d=(e-a).normalized()
	var x=d.cross(Vector3.UP).normalized()
	if x.length()<.5:x=Vector3.RIGHT
	b.rod(a,e,r*.7,BONE,6)
	for p in [a,e]:
		for s in [-1.,1.]:b.box(p+x*s*r*.7,Vector3.ONE*r*1.7,BONE*1.02,Basis(d,s*.6))

# Yırtıcı kafatası; burnu +x'te, s=1 iken 2,6 m.
static func skull(b,o:Vector3,t:Basis,s:float):
	var at=func(x:float,y:float,z:float)->Vector3:return o+t*Vector3(x,y,z)*s
	b.box(at.call(-.6,1.1,0.),Vector3(1.2,1.2,1.2)*s,BONE,t)
	b.box(at.call(.7,1.,0.),Vector3(1.7,.8,.86)*s,BONE*.97,t)
	b.box(at.call(1.5,.9,0.),Vector3(.5,.6,.6)*s,BONE*1.02,t)
	b.box(at.call(.3,.26,0.),Vector3(2.4,.24,.8)*s,SHADE,t*Basis(Vector3.BACK,-.08))
	for e in [-1.,1.]:
		b.box(at.call(-.3,1.3,e*.56),Vector3(.44,.44,.2)*s,Color("3a2c20"),t)
		b.box(at.call(.6,1.15,e*.4),Vector3(.5,.26,.12)*s,Color("3a2c20"),t)
		for i in 5:
			b.box(at.call(.1+i*.36,.56,e*.36),Vector3(.12,.3,.1)*s,Color("fff8e4"),t)
			b.box(at.call(.1+i*.34,.42,e*.32),Vector3(.1,.2,.1)*s,Color("fff8e4"),t)

static func spine(b,pts:Array,r:Array,every:=1):
	for i in pts.size()-1:
		var a:Vector3=pts[i]
		var e:Vector3=pts[i+1]
		var n=maxi(1,int(a.distance_to(e)/.62))
		for k in n:
			var u=(k+.5)/n
			var p=a.lerp(e,u)
			var w=lerpf(r[i],r[i+1],u)
			var d=(e-a).normalized()
			b.rod(p-d*.2,p+d*.2,w,BONE*(1. if k%2==0 else .94),6)
			if w>.16 and k%every==0:b.box(p+Vector3.UP*w*1.5,Vector3(.14,w*1.8,.12),SHADE)

static func cage(b,o:Vector3,w:float,h:float,n:int,run:float):
	for i in n:
		var u=(i+.5)/n
		var k=sin(PI*(.16+.7*u))
		var x=-run*.5+run*u
		for s in [-1.,1.]:
			var had=o+Vector3(x,0.,s*.2)
			for j in 4:
				var a=(j+1)/4.*2.3
				var p=o+Vector3(x-.14*j,-(1.-cos(a))*h*.56*k,s*sin(a)*w*k)
				b.rod(had,p,.12-.015*j,BONE*(1. if i%2==0 else .94),5)
				had=p

# Uzun boyunlu.
static func sauropod(c,q:Rect2,high:float):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var h=minf(high*.44,5.4)
	var body=o+Vector3(-1.,h,0.)
	spine(b,[body+Vector3(-13.,-h+.5,2.6),body+Vector3(-9.,-h*.5,1.4),body+Vector3(-4.,.1,0.),body+Vector3(0.,.4,0.),body+Vector3(4.,.2,0.),body+Vector3(7.,high*.2,0.),body+Vector3(9.8,high*.42,.6),body+Vector3(11.6,high*.5,1.)],[.1,.24,.46,.5,.46,.36,.26,.2])
	cage(b,body,2.6,h*1.1,9,7.)
	skull(b,body+Vector3(11.8,high*.5-.7,1.),Basis(Vector3.UP,-.3),.62)
	for x in [-3.6,3.8]:
		b.box(body+Vector3(x,-.1,0.),Vector3(1.6,.7,2.),SHADE)
		for s in [-1.,1.]:
			var k=body+Vector3(x+.5,-h*.48,s*1.8)
			bone(b,body+Vector3(x,-.3,s*1.2),k,.34)
			bone(b,k,Vector3(k.x-.4,o.y+.3,k.z),.28)
			for t in 3:b.box(Vector3(k.x-.1+t*.2,o.y+.16,k.z-.36+t*.36),Vector3(.8,.24,.24),BONE)
	# Destek direkleri, ip korkuluk.
	for x in [-6.,0.,6.]:
		b.rod(o+Vector3(x,0.,0.),o+Vector3(x,h-.3 if x<5. else h+high*.12,0.),.09,Color("4a4640"),5)
	rope(b,o,14.4,5.8)
	c.person(o+Vector3(-5.,0.,5.),Basis(Vector3.UP,PI))
	c.person(o+Vector3(3.,0.,4.6),Basis(Vector3.UP,2.6))
	c.light(o+Vector3(2.,2.4,5.),Color(1.,.84,.56))

# İki ayaklı yırtıcı, kükrer durumda.
static func hunter(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var h=high*.46
	var hip=o+Vector3(-1.4,h,0.)
	spine(b,[hip+Vector3(-10.,.6,1.6),hip+Vector3(-5.,.1,.5),hip,hip+Vector3(3.4,.8,0.),hip+Vector3(5.6,high*.24,0.),hip+Vector3(6.8,high*.34,0.)],[.08,.24,.5,.44,.34,.3])
	cage(b,hip+Vector3(2.4,.6,0.),1.7,h*.8,7,4.4)
	skull(b,hip+Vector3(7.8,high*.34-1.,0.),Basis(Vector3.UP,-.16),1.22)
	b.box(hip,Vector3(2.,.9,1.9),SHADE)
	for s in [-1.,1.]:
		var n=hip+Vector3(1.6+s*.6,-h*.44,s*1.1)
		var m=hip+Vector3(-.4+s*.6,-h*.74,s*1.2)
		bone(b,hip+Vector3(0.,-.2,s*.9),n,.36)
		bone(b,n,m,.28)
		bone(b,m,Vector3(m.x+.5,o.y+.2,m.z),.2)
		for t in 3:b.box(Vector3(m.x+1.1,o.y+.14,m.z-.4+t*.4),Vector3(1.3,.22,.2),BONE,Basis(Vector3.UP,.3-.3*t))
		bone(b,hip+Vector3(4.4,.5,s*.8),hip+Vector3(5.2,-.3,s*1.),.14)
		bone(b,hip+Vector3(5.2,-.3,s*1.),hip+Vector3(5.8,.1,s*1.),.11)
	for x in [-5.,3.]:b.rod(o+Vector3(x,0.,0.),o+Vector3(x,h,0.),.09,Color("4a4640"),5)
	rope(b,o,13.4,5.6)
	if k==1:
		b.box(o+Vector3(-9.,1.4,5.2),Vector3(4.,1.4,.12),Color("7a3f22"))
		Kit.words(b,"BONEWIND",o+Vector3(-9.,1.4,5.3),.62,BONE)
	c.person(o+Vector3(6.,0.,4.8),Basis(Vector3.UP,PI))
	c.light(o+Vector3(4.,2.6,4.6),Color(1.,.84,.56))

static func rope(b,o:Vector3,x:float,z:float):
	var had=null
	for i in 9:
		var p=o+Vector3(-x+i*x*.25,0.,z)
		b.rod(p,p+Vector3.UP*.9,.06,WOOD,4)
		if had!=null:b.rod(had+Vector3.UP*.84,p+Vector3.UP*.84,.03,Color("c8372d"),3)
		had=p

# Yerde yatan üç boynuzlu: yakalıklı kafa, omurga.
static func horned(c,q:Rect2):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var p=o+Vector3(4.6,0.,0.)
	b.box(p+Vector3(0.,1.3,0.),Vector3(2.4,1.8,1.8),BONE,Basis(Vector3.BACK,-.2))
	b.box(p+Vector3(1.6,.7,0.),Vector3(1.4,1.,1.),SHADE,Basis(Vector3.BACK,-.4))
	for i in 7:
		var a=-1.3+i*.43
		b.box(p+Vector3(-1.2,1.9+cos(a)*1.3,sin(a)*1.9),Vector3(.3,1.1,.9),BONE*(1. if i%2==0 else .92),Basis(Vector3.RIGHT,a))
		b.box(p+Vector3(-1.2,1.9+cos(a)*2.,sin(a)*2.7),Vector3(.26,.4,.3),SHADE,Basis(Vector3.RIGHT,a))
	for s in [-1.,1.]:
		b.rod(p+Vector3(.4,2.1,s*.6),p+Vector3(2.4,3.3,s*.9),.24,BONE,7,.04)
		b.box(p+Vector3(.8,1.6,s*.92),Vector3(.4,.4,.1),Color("3a2c20"))
	b.rod(p+Vector3(1.9,1.1,0.),p+Vector3(2.5,2.,0.),.2,BONE,6,.04)
	var body=o+Vector3(-1.4,2.,0.)
	spine(b,[body+Vector3(-6.,-1.7,1.),body+Vector3(-3.,-.2,.2),body,body+Vector3(4.4,-.4,0.)],[.1,.3,.42,.34])
	cage(b,body,2.,2.4,7,5.)
	for i in 7:b.box(o+Vector3(-6.+i*1.9,.1,3.6+.4*(i%2)),Vector3(1.,.24,.7),ROCK[i%4],Basis(Vector3.UP,i))

# Kumdan çıkan kaburgalar.
static func ribs(c,q:Rect2,high:float):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center(),-.3)
	for i in 7:
		var u=(i+.5)/7.
		var h=high*(.5+.5*sin(PI*u))
		for s in [-1.,1.]:
			var had=o+Vector3(-6.+i*2.,0.,s*3.2)
			for j in 4:
				var a=(j+1)/4.
				var p=o+Vector3(-6.+i*2.+.3*j,h*sin(a*1.5),s*(3.2+.7*sin(a*3.)-a*a*2.6))
				b.rod(had,p,.3-.05*j,BONE*(1. if i%2==0 else .93),6,.25-.05*j)
				had=p
	for i in 6:b.box(o+Vector3(-5.+i*2.,.4,0.),Vector3(1.,.7,.8),SHADE)

# Kazı çukuru: kademeli, ip ızgaralı, tabanda gömülü iskelet.
static func pit(c,q:Rect2):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var w=q.size.x-2.
	var d=q.size.y-2.
	b.box(o+Vector3.UP*.02,Vector3(w,.1,d),Color("a87244"))
	b.box(o+Vector3.UP*.06,Vector3(w-2.,.1,d-2.),Color("8f5c36"))
	b.box(o+Vector3.UP*.1,Vector3(w-4.4,.1,d-4.4),Color("77492a"))
	for x in 6:b.rod(o+Vector3(-w*.5+w*x/5.,.34,-d*.5),o+Vector3(-w*.5+w*x/5.,.34,d*.5),.025,Color("f3ead0"),3)
	for z in 4:b.rod(o+Vector3(-w*.5,.34,-d*.5+d*z/3.),o+Vector3(w*.5,.34,-d*.5+d*z/3.),.025,Color("f3ead0"),3)
	spine(b,[o+Vector3(-5.,.2,1.4),o+Vector3(-2.,.24,-.3),o+Vector3(1.6,.24,-.2),o+Vector3(3.6,.24,.9)],[.1,.26,.26,.18],9)
	for i in 6:
		for s in [-1.,1.]:b.rod(o+Vector3(-2.+i*.66,.24,-.3),o+Vector3(-2.3+i*.66,.24,-.3+s*1.5),.09,BONE,5)
	skull(b,o+Vector3(4.4,-.1,1.3),Basis(Vector3.UP,-.5),.8)
	for i in 3:
		c.person(o+Vector3(-5.6+i*5.,.1,-2.6+(i%2)*5.),Basis(Vector3.UP,i*2.))
	b.box(o+Vector3(w*.5-.2,.5,-d*.5+.6),Vector3(1.3,.5,.8),Color("c8372d"))
	b.rod(o+Vector3(w*.5+.6,.3,-d*.5+.5),o+Vector3(w*.5+.6,.3,-d*.5+.7),.3,Kit.DARK,8)

static func tents(c,q:Rect2,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	for i in 2:
		var p=o+Vector3(-q.size.x*.24+i*q.size.x*.48,0.,-1.)
		var col=CANVAS[(k+i)%3]
		for s in [-1.,1.]:b.quad(p+Vector3(s*2.2,0.,-2.2),p+Vector3(0.,2.7,-2.2),p+Vector3(0.,2.7,2.2),p+Vector3(s*2.2,0.,2.2),col*(1. if s>0. else .88))
		b.tri(p+Vector3(-2.2,0.,-2.2),p+Vector3(0.,2.7,-2.2),p+Vector3(2.2,0.,-2.2),col*.7)
		b.tri(p+Vector3(-2.2,0.,2.),p+Vector3(0.,2.7,2.),p+Vector3(-.5,0.,2.2),col*.94)
		b.tri(p+Vector3(2.2,0.,2.),p+Vector3(0.,2.7,2.),p+Vector3(.5,0.,2.2),col*.94)
		b.box(p+Vector3(0.,.6,1.),Vector3(1.2,1.2,.1),Color("4a3a2a"))
	b.box(o+Vector3(0.,.8,2.8),Vector3(3.,.12,1.2),WOOD)
	for s in [-1.2,1.2]:b.box(o+Vector3(s,.4,2.8),Vector3(.1,.8,1.),WOOD)
	for i in 4:b.box(o+Vector3(-1.1+i*.7,.96,2.8),Vector3(.4,.2,.3),BONE,Basis(Vector3.UP,i))
	c.person(o+Vector3(0.,0.,3.9),Basis(Vector3.UP,PI))
	c.light(o+Vector3(0.,2.,2.),Color(1.,.76,.46))

static func sieve(c,q:Rect2):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	for i in 2:
		var p=o+Vector3(-2.4+i*4.8,0.,0.)
		for a in 3:b.rod(p+Vector3(cos(a*2.1)*1.4,0.,sin(a*2.1)*1.4),p+Vector3.UP*3.2,.08,WOOD,4)
		for s in [-.7,.7]:b.rod(p+Vector3.UP*3.1,p+Vector3(s,1.4,0.),.03,Kit.DARK,3)
		b.box(p+Vector3.UP*1.4,Vector3(1.8,.3,1.4),WOOD)
		b.box(p+Vector3.UP*1.5,Vector3(1.6,.16,1.2),ROCK[1])
		b.rod(p,p+Vector3.UP*.7,1.2,ROCK[3],9,.2)
		c.person(p+Vector3(1.5,0.,.8),Basis(Vector3.UP,-1.6))
	Kit.car(b,o+Vector3(0.,0.,3.2),Basis.IDENTITY,Color("b9a878"),c.rng)

static func museum(c,q:Rect2,high:float):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var h=high-3.4
	b.box(o+Vector3(0.,h*.5,-1.6),Vector3(14.,h,6.4),Color("cfa878"))
	b.box(o+Vector3(0.,h+.1,-1.4),Vector3(15.,.3,7.6),Color("8a4a2c"))
	for i in 5:b.rod(o+Vector3(-6.4+i*3.2,0.,2.2),o+Vector3(-6.4+i*3.2,h,2.2),.2,WOOD,7)
	for i in 4:Kit.glow(b,o+Vector3(-4.8+i*3.2,h*.52,1.64),Vector3(1.8,1.9,.08),Color("ffd89a"),Basis.IDENTITY,.4)
	b.box(o+Vector3(0.,h+1.,2.3),Vector3(11.,1.5,.2),Color("7a3f22"))
	Kit.words(b,"FOSSIL MUSEUM",o+Vector3(0.,h+1.,2.44),.8,BONE,Basis.IDENTITY,.8)
	skull(b,o+Vector3(-3.4,h+.2,-1.6),Basis(Vector3.UP,-.6),1.9)
	for i in 4:c.person(o+Vector3(-4.+i*2.4,0.,3.6),Basis.IDENTITY)
	c.light(o+Vector3(0.,2.6,4.),Color(1.,.84,.56))

# Katman katman kaya kulesi, tepesinde kapak taşı.
static func hoodoo(c,p:Vector2,high:float):
	var rng=c.rng
	var b=c.at(p)
	var o=L.xyz(p,-.5)
	var y=0.
	var i=0
	var r=clampf(high*.24,1.,2.7)
	while y<high*.84:
		var h=rng.randf_range(.5,1.3)
		var w=r*(1.-.5*y/high)*rng.randf_range(.8,1.1)
		b.rod(o+Vector3.UP*y,o+Vector3.UP*(y+h),w,ROCK[i%4],8,w*.94)
		y+=h
		i+=1
	b.rod(o+Vector3.UP*y,o+Vector3.UP*(y+high*.14),r*1.05,ROCK[2]*.86,8,r*.7)
	for k in 5:b.box(o+Vector3(cos(k*1.3)*r*1.5,.6,sin(k*1.3)*r*1.5),Vector3(1.,.8,.9)*rng.randf_range(.5,1.2),ROCK[k%4],Basis(Vector3(.2,1.,.2).normalized(),k))
