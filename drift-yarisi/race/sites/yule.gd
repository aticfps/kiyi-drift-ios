extends RefCounted
# Kış pazarı: ışıklı dev çam, tahta tezgâhlar, kurdeleli hediye yığınları, atlıkarınca, kardan
# adamlar, ışık kemerleri, kızaklar, zencefilli ev, buz pisti.
const Kit=preload("res://world/kit.gd")
const L=preload("res://world/land.gd")
const Resort=preload("res://race/sites/resort.gd")
const Village=preload("res://race/sites/village.gd")
const Fair=preload("res://race/sites/fair.gd")
const Balloons=preload("res://race/sites/balloons.gd")
const RED:=Color("c0302a")
const GREEN:=Color("2f6b45")
const GOLD:=Color("e8b440")
const CREAM:=Color("f4ead6")
const BULB:=[Color("ff5a4a"),Color("ffd86a"),Color("6fe08a"),Color("6fc8ff"),Color("ff9ad0")]
const WOOD:=[Color("7a4d30"),Color("8f6040"),Color("68402a")]

static func build(c):
	var rng=c.rng
	var track=c.track
	arches(c)
	c.beside([15.,15.],2,2.6,func(q,room,_k):
		if room<12. or Resort.rise(q)>2.6:return false
		tree(c,q.get_center(),minf(room,22.),5.6)
		for i in 7:gift(c.at(q.get_center()),L.xyz(q.get_center()+Vector2(cos(i*.9)*6.,sin(i*.9)*6.)),rng.randf_range(1.,2.),i)
		return true,.25,61)
	c.beside([13.,13.],1,2.6,func(q,room,_k):
		if room<8. or Resort.rise(q)>2.:return false
		Fair.carousel(c,q)
		return true,.6,61)
	c.beside([14.,11.],3,2.6,func(q,room,k):
		if room<7. or Resort.rise(q)>3.:return false
		if k%2==0:ginger(c,q,minf(room,9.6))
		else:presents(c,q,minf(room,8.))
		return true,.45,31)
	c.beside([20.,14.],1,2.6,func(q,room,_k):
		if room<4. or Resort.rise(q)>2.:return false
		rink(c,q)
		return true,.9,61)
	c.beside([9.,7.],24,2.2,func(q,room,k):
		if room<4.6 or Resort.rise(q)>2.6:return false
		stall(c,q,k)
		return true,.1)
	c.beside([9.,9.],10,2.4,func(q,room,k):
		if room<5. or Resort.rise(q)>5.:return false
		tree(c,q.get_center(),minf(room,rng.randf_range(6.,11.)),3.)
		return true,.6)
	var n=[0]
	c.pack([[12.,10.],[8.,8.]],2.8,2.2,.15,func(q,room):
		if room<4.6 or track.beyond(q.get_center())>22. or n[0]>90 or Resort.rise(q)>3.:return false
		n[0]+=1
		if q.size.x>10.:
			match n[0]%4:
				0:presents(c,q,minf(room,7.))
				1:chalet(c,q,minf(room,8.),n[0])
				2:reindeer(c,q)
				_:chalet(c,q,minf(room,9.),n[0])
		elif n[0]%3==0:tree(c,q.get_center(),minf(room,rng.randf_range(5.,10.)),2.8)
		else:stall(c,q,n[0])
		return true)
	c.along_road(13.,1.3,func(p,out,i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,.6):return
		var b=c.at(q)
		cane(b,p,-out,4.6)
		var e=p-out*1.5+Vector3.UP*3.4
		Kit.glow(b,e,Vector3(.6,.8,.6),Color("ffd68a"),Basis.IDENTITY,1.)
		b.rod(e+Vector3.UP*.4,e+Vector3.UP*.8,.5,GREEN,6,.05)
		c.light(e,Color(1.,.78,.48))
		c.busy.append([q,.7]))
	c.along_road(8.,2.,func(p,out,i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,1.1):return
		var b=c.at(q)
		var t=Basis(Vector3.UP.cross(out),Vector3.UP,out)
		match i%6:
			0:Village.snowman(b,p,-out,rng)
			1,4:
				for k in 3:gift(b,p+t*Vector3(k*1.1-1.1,0.,.3*(k%2)),.7+.3*(k%2),i+k)
			2:
				for k in 2:c.person(p+t*Vector3(k-.5,0.,.2),Basis(t.x,Vector3.UP,-out))
			3:Village.sled(b,p,t,rng)
			_:
				for s in [-1.,1.]:cane(b,p+t*Vector3(s*.3,0.,0.),t.x*s,2.)
		c.busy.append([q,1.2]),true)
	c.sponsors(130.,1.4,true)

# Baston şekeri.
static func cane(b,o:Vector3,way:Vector3,high:float):
	var r=high*.17
	var had=o
	for i in 9:
		var p=o+Vector3.UP*(high-r)*(i+1)/9.
		b.rod(had,p,high*.035+.04,RED if i%2==0 else CREAM,7)
		had=p
	for i in 6:
		var a=PI*(i+1)/6.*1.05
		var p=o+Vector3.UP*(high-r)+way*(r-cos(a)*r)+Vector3.UP*sin(a)*r
		b.rod(had,p,high*.035+.04,RED if i%2==1 else CREAM,7)
		had=p

static func gift(b,o:Vector3,s:float,k:int):
	var col=[RED,GREEN,Color("2f6fa8"),GOLD,Color("8a55b8")][k%5]
	var tie=[GOLD,CREAM,CREAM,RED,GOLD][k%5]
	var t=Basis(Vector3.UP,k*.7)
	b.box(o+Vector3.UP*s*.46,Vector3(s,s*.92,s),col,t)
	b.box(o+Vector3.UP*s*.9,Vector3(s*1.08,s*.16,s*1.08),col*1.08,t)
	b.box(o+Vector3.UP*s*.5,Vector3(s*.18,s*1.,s*1.1),tie,t)
	b.box(o+Vector3.UP*s*.5,Vector3(s*1.1,s*1.,s*.18),tie,t)
	for e in [-1.,1.]:b.box(o+t*Vector3(e*s*.2,s*1.08,0.),Vector3(s*.36,s*.2,s*.18),tie,t*Basis(Vector3.BACK,e*.5))

# Süslü çam: kat kat, karlı uçlar, sarmal ışıklar, tepede yıldız.
static func tree(c,p:Vector2,high:float,wide:float):
	var b=c.at(p)
	var o=L.xyz(p,-.1)
	var r=minf(wide,high*.32)
	b.rod(o,o+Vector3.UP*high*.16,r*.16,WOOD[2],7)
	var n=6 if high>9. else 4
	for i in n:
		var u=i/float(n)
		var y=high*(.12+.78*u)
		var h=high*.86/n*1.5
		var w=r*(1.-u*.9)
		b.rod(o+Vector3.UP*y,o+Vector3.UP*(y+h),w,GREEN*(.9+.05*i),12,w*.2)
		b.rod(o+Vector3.UP*(y+h*.42),o+Vector3.UP*(y+h*.52),w*.7,Color("e6eef2"),12,w*.6)
	var m=int(high*4.2)
	for i in m:
		var u=(i+.5)/m
		var a=u*TAU*(high*.42)
		var w=r*(1.-u*.94)*.94+.06
		var q=o+Vector3(cos(a)*w,high*(.17+.78*u),sin(a)*w)
		Kit.glow(b,q,Vector3.ONE*(.2+high*.008),BULB[i%5],Basis(Vector3.UP,a),1.)
		if i%4==0 and high>8.:b.rod(q-Vector3.UP*.5,q-Vector3.UP*.14,.26,[RED,GOLD,Color("d8dee2")][i%3],7)
	var t=o+Vector3.UP*(high+.1)
	for i in 5:Kit.glow(b,t+Basis(Vector3.BACK,TAU*i/5.)*Vector3(0.,.4,0.),Vector3(.26,.8,.2),Color("ffe07a"),Basis(Vector3.BACK,TAU*i/5.),1.)
	c.light(o+Vector3(0.,2.6,r+.6),Color(1.,.82,.54))

static func snow(b,o:Vector3,s:Vector3):Resort.blanket(b,o,s)

static func stall(c,q:Rect2,k:int):
	var b=c.at(q.get_center())
	var o=c.pad(q)
	var w=q.size.x-2.
	b.box(o-Vector3.UP*.8,Vector3(w+1.,1.8,q.size.y-1.4),Color("8d8a83"))
	o+=Vector3.UP*.1
	var col=[RED,GREEN,Color("2f5f86"),Color("a8642e")][k%4]
	b.box(o+Vector3(0.,1.2,-1.2),Vector3(w,2.4,1.6),WOOD[k%3])
	for s in [-1.,1.]:b.box(o+Vector3(s*w*.5,1.2,.2),Vector3(.16,2.4,3.6),WOOD[(k+1)%3])
	b.box(o+Vector3(0.,.55,1.6),Vector3(w,1.1,.6),WOOD[(k+1)%3])
	Kit.glow(b,o+Vector3(0.,1.7,-.36),Vector3(w-.4,1.1,.06),Color("ffc873"),Basis.IDENTITY,.8)
	Kit.hut(b,o+Vector3(0.,1.1,.2),Basis.IDENTITY,Vector3(w,1.4,3.6),WOOD[k%3],col,c.rng)
	snow(b,o+Vector3(0.,1.1,.2),Vector3(w,1.4,3.6))
	for i in 8:b.box(o+Vector3(-w*.42+i*w*.12,1.28,1.6),Vector3(.44,.36,.4),[RED,GOLD,CREAM,GREEN,Color("a8642e")][(i+k)%5],Basis(Vector3.UP,i))
	for i in 9:Kit.glow(b,o+Vector3(-w*.5+i*w/8.,2.44-.16*(i%2),2.2),Vector3(.18,.2,.18),BULB[(i+k)%5],Basis.IDENTITY,1.)
	var name=["COCOA","TOYS","CANDLES","GINGER","WAFFLE","GIFTS"][k%6]
	b.box(o+Vector3(0.,3.1,2.3),Vector3(minf(w,Kit.width(name,.56)+.7),.84,.12),col)
	Kit.words(b,name,o+Vector3(0.,3.1,2.4),minf(.56,(w-.6)/Kit.width(name,1.)),CREAM,Basis.IDENTITY,.9)
	c.person(o+Vector3(-.6,0.,.6),Basis.IDENTITY)
	if k%2==0:c.person(o+Vector3(1.,-.1,2.7),Basis(Vector3.UP,PI))
	c.light(o+Vector3(0.,2.,2.8),Color(1.,.76,.44))

static func chalet(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=c.pad(q)
	var w=q.size.x-2.4
	var d=q.size.y-2.6
	var h=high-d*.42-.4
	b.box(o-Vector3.UP*1.,Vector3(w+.6,2.2,d+.6),Color("8d8a83"))
	Kit.hut(b,o+Vector3.UP*.1,Basis.IDENTITY,Vector3(w,h,d),[Color("b8573c"),CREAM,WOOD[1],Color("5f7f6a")][k%4],Color("6a4a3c"),c.rng)
	snow(b,o+Vector3.UP*.1,Vector3(w,h,d))
	for i in int(w/.8):Kit.glow(b,o+Vector3(-w*.5+.4+i*.8,h+.06,d*.5+.66),Vector3(.2,.2,.2),BULB[(i+k)%5],Basis.IDENTITY,1.)
	# Kapı çelengi.
	for i in 9:b.box(o+Vector3(w*.3+cos(TAU*i/9.)*.5,h*.6+sin(TAU*i/9.)*.5,d*.5+.1),Vector3(.3,.3,.16),GREEN if i%3!=0 else RED,Basis(Vector3.BACK,i))
	c.vents.append([o+Vector3(-w*.25,high+.4,-.6),.5])
	c.light(o+Vector3(0.,2.4,d*.5+1.6),Color(1.,.78,.48))

# Dev hediye yığını; tepesinde ayı.
static func presents(c,q:Rect2,high:float):
	var b=c.at(q.get_center())
	var o=c.pad(q)
	b.box(o-Vector3.UP*.8,Vector3(q.size.x-1.,1.7,q.size.y-1.),Color("8d8a83"))
	var s=minf(3.4,high*.42)
	for i in 5:gift(b,o+Vector3(-4.+i*2.1,0.,-1.+2.2*(i%2)),s*[.9,.7,1.,.66,.84][i],i)
	gift(b,o+Vector3(.2,s*.98,-1.),s*.7,3)
	gift(b,o+Vector3(-3.8,s*.88,-1.),s*.5,1)
	c.light(o+Vector3(0.,2.,4.),Color(1.,.84,.6))

# Zencefilli kurabiye ev.
static func ginger(c,q:Rect2,high:float):
	var b=c.at(q.get_center())
	var o=c.pad(q)
	var brown=Color("a8683a")
	b.box(o-Vector3.UP*.9,Vector3(q.size.x-1.,2.,q.size.y-1.),Color("e6eef2"))
	o+=Vector3.UP*.1
	var h=high*.44
	b.box(o+Vector3.UP*h*.5,Vector3(8.4,h,6.),brown)
	var rise=high-h-1.
	for z in [-3.,3.]:b.tri(o+Vector3(-4.2,h,z),o+Vector3(0.,h+rise,z),o+Vector3(4.2,h,z),brown)
	for e in [-1.,1.]:
		b.quad(o+Vector3(e*5.,h-.7*rise/4.2,-3.8),o+Vector3(0.,h+rise+.1,-3.8),o+Vector3(0.,h+rise+.1,3.8),o+Vector3(e*5.,h-.7*rise/4.2,3.8),CREAM*(1. if e>0. else .92))
		for r in 3:
			for i in 5:
				var u=(r+.7)/3.6
				b.rod(o+Vector3(e*5.*u,h+rise*(1.-u*1.14)+.1,-3.+i*1.5),o+Vector3(e*5.*u,h+rise*(1.-u*1.14)+.34,-3.+i*1.5),.34,BULB[(r+i)%5],8,.2)
		cane(b,o+Vector3(e*4.7,0.,3.6),Vector3(-e,0.,0.),h+.8)
		b.box(o+Vector3(e*2.6,h*.55,3.03),Vector3(1.9,1.9,.1),CREAM)
		Kit.glow(b,o+Vector3(e*2.6,h*.55,3.08),Vector3(1.4,1.4,.08),Color("ffd27a"),Basis.IDENTITY,.7)
		b.box(o+Vector3(e*2.6,h*.55,3.14),Vector3(.14,1.4,.06),CREAM)
	b.box(o+Vector3(0.,1.1,3.04),Vector3(1.8,2.3,.1),CREAM)
	b.box(o+Vector3(0.,1.05,3.1),Vector3(1.4,2.1,.1),RED)
	b.rod(o+Vector3(0.,h+rise*.4,3.),o+Vector3(0.,h+rise*.4,3.12),.7,CREAM,12)
	b.rod(o+Vector3(0.,h+rise*.4,3.12),o+Vector3(0.,h+rise*.4,3.16),.5,Color("e87ab0"),12)
	for i in 12:b.rod(o+Vector3(-4.1+i*.75,h-.05,3.1),o+Vector3(-4.1+i*.75,h-.35-.2*(i%2),3.1),.2,CREAM,5,.05)
	c.light(o+Vector3(0.,2.4,5.),Color(1.,.8,.5))

static func reindeer(c,q:Rect2):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	for i in 3:
		var p=o+Vector3(1.4+(i%2)*2.4,0.,-1.6+int(i/2.)*2.6+(i%2)*.4)
		var fur=Color("8f6040")
		for x in [-.7,.7]:
			for z in [-.3,.3]:b.rod(p+Vector3(x,0.,z),p+Vector3(x,1.1,z),.12,fur*.8,5)
		b.box(p+Vector3(0.,1.5,0.),Vector3(2.,.9,.9),fur)
		b.box(p+Vector3(.1,1.66,0.),Vector3(.8,.7,1.),RED)
		b.rod(p+Vector3(.8,1.7,0.),p+Vector3(1.3,2.5,0.),.28,fur,6)
		b.box(p+Vector3(1.6,2.6,0.),Vector3(.9,.46,.44),fur*1.06)
		if i==0:Kit.glow(b,p+Vector3(2.1,2.6,0.),Vector3(.26,.26,.26),Color("ff4632"),Basis.IDENTITY,1.)
		for s in [-1.,1.]:
			b.rod(p+Vector3(1.3,2.8,s*.14),p+Vector3(1.,3.7,s*.7),.06,Color("d8c4a0"),4)
			b.rod(p+Vector3(1.14,3.3,s*.42),p+Vector3(1.6,3.7,s*.5),.05,Color("d8c4a0"),4)
	# Büyük kızak, hediye çuvalı.
	var s=o+Vector3(-3.,0.,0.)
	for z in [-.9,.9]:
		b.rod(s+Vector3(-1.8,.16,z),s+Vector3(1.8,.16,z),.09,GOLD,5)
		b.rod(s+Vector3(1.8,.16,z),s+Vector3(2.4,.8,z),.09,GOLD,5)
		for x in [-1.,1.]:b.rod(s+Vector3(x,.16,z),s+Vector3(x,.6,z),.07,GOLD,4)
	b.box(s+Vector3(0.,.9,0.),Vector3(3.6,.6,2.),RED)
	b.box(s+Vector3(-1.6,1.6,0.),Vector3(.4,1.4,2.),RED)
	b.rod(s+Vector3(-.6,1.1,0.),s+Vector3(-.6,2.5,0.),.9,Color("8a5a3a"),9,.5)
	for i in 3:gift(b,s+Vector3(.7,1.2,-.6+i*.6),.6,i)
	c.light(o+Vector3(0.,2.4,2.6),Color(1.,.82,.54))

static func rink(c,q:Rect2):
	var b=c.at(q.get_center())
	var o=c.pad(q)
	var w=q.size.x-2.
	var d=q.size.y-2.
	b.box(o-Vector3.UP*.8,Vector3(w,1.8,d),WOOD[1])
	Kit.glow(b,o+Vector3.UP*.12,Vector3(w-1.2,.06,d-1.2),Color("b8dcec"),Basis.IDENTITY,.2)
	for i in 6:b.rod(o+Vector3(cos(i)*w*.3,.16,sin(i*1.7)*d*.3),o+Vector3(cos(i+.8)*w*.34,.16,sin(i*1.7+1.)*d*.34),.03,Color("eef8fc"),3)
	for s in [-1.,1.]:
		b.box(o+Vector3(0.,.6,s*(d*.5-.3)),Vector3(w,.9,.2),RED)
		b.box(o+Vector3(s*(w*.5-.3),.6,0.),Vector3(.2,.9,d),RED)
		b.box(o+Vector3(0.,1.06,s*(d*.5-.3)),Vector3(w,.12,.34),CREAM)
	for i in 8:c.person(o+Vector3(cos(i*.8)*w*.32,.16,sin(i*.8)*d*.28),Basis(Vector3.UP,-i*.8))
	for x in [-1.,1.]:
		for z in [-1.,1.]:b.rod(o+Vector3(x*(w*.5-.3),0.,z*(d*.5-.3)),o+Vector3(x*(w*.5-.3),4.4,z*(d*.5-.3)),.1,GREEN,5)
		for i in 9:Kit.glow(b,o+Vector3(x*(w*.5-.3)*(1.-i/4.),4.4-1.1*sin(PI*i/8.),-(d*.5-.3)*x+(d-.6)*x*i/8.),Vector3(.22,.24,.22),BULB[i%5],Basis.IDENTITY,1.)
	c.light(o+Vector3(0.,3.4,0.),Color(1.,.88,.72))

# Yolun üstünde ışıklı kemerler.
static func arches(c):
	var track=c.track
	var m=60.
	var last=-999.
	var n=0
	while m<track.last-30.:
		if m-last>110. and absf(track.bend_at(m))<.014:
			last=m
			var t=c.spot(m,0.)
			var w=track.wall_at(m)+1.2
			var b=c.batch()
			var had=null
			for i in 17:
				var a=PI*i/16.
				var p=Vector3(0.,.2+6.8*pow(sin(a),.7),-cos(a)*w)
				if had!=null:
					b.rod(had,p,.2,RED if (i+n)%2==0 else CREAM,7)
					Kit.glow(b,(had+p)*.5+Vector3(-.3,.1,0.),Vector3(.24,.24,.24),BULB[i%5],Basis.IDENTITY,1.)
				had=p
			for i in 5:Kit.glow(b,Vector3(0.,7.8,0.)+Basis(Vector3.RIGHT,TAU*i/5.)*Vector3(0.,.5,0.),Vector3(.2,1.,.34),Color("ffe07a"),Basis(Vector3.RIGHT,TAU*i/5.),1.)
			b.place(0,Vector3.ZERO,t.basis,t.origin)
			b.put(c,c.objects)
			for s in [-1.,1.]:c.busy.append([track.place(m,s*w),1.])
			c.light(t.origin+Vector3.UP*5.,Color(1.,.8,.5))
			n+=1
		m+=5.
