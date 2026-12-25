extends RefCounted
# Vaha: kerpiç kaleler, göl kıyısında hurmalıklar, çizgili göçebe çadırları, deve kervanı,
# çarşı, kuyular, kubbeli türbeler, kemerli kapılar.
const Kit=preload("res://world/kit.gd")
const L=preload("res://world/land.gd")
const Island=preload("res://race/sites/island.gd")
const Resort=preload("res://race/sites/resort.gd")
const Desert=preload("res://race/sites/desert.gd")
const MUD:=[Color("c98a5a"),Color("b8784c"),Color("d69c6c"),Color("a96c46")]
const TRIM:=Color("f0dcb8")
const CLOTH:=[Color("a5302b"),Color("2f6f8a"),Color("d9a03c"),Color("6a3f6f"),Color("3f7f5f")]
const WOOD:=Color("6a4a32")

static func build(c):
	var rng=c.rng
	var track=c.track
	gates(c)
	c.beside([26.,17.],3,2.8,func(q,room,k):
		if room<11. or Resort.rise(q)>5. or track.shore(q.get_center())<16.:return false
		kasbah(c,q,minf(room,18.),k)
		return true,.3,41)
	c.beside([20.,13.],5,2.6,func(q,room,k):
		if room<4.4 or Resort.rise(q)>3. or track.shore(q.get_center())<11.:return false
		if k%2==0:nomads(c,q,k)
		else:souk(c,q,k)
		return true,.65,25)
	c.beside([13.,11.],7,2.6,func(q,room,k):
		if room<5.4 or Resort.rise(q)>3.4 or track.shore(q.get_center())<11.:return false
		if k%3==0:shrine(c,q,minf(room,9.))
		else:house(c,q,minf(room,7.),k)
		return true,.1)
	c.beside([17.,6.],5,2.6,func(q,_room,k):
		if Resort.rise(q)>3.4 or track.shore(q.get_center())<8.:return false
		caravan(c,q,k)
		return true,.85)
	c.beside([9.,8.],4,2.4,func(q,room,_k):
		if room<3.6 or Resort.rise(q)>2.6 or track.shore(q.get_center())<8.:return false
		well(c,q)
		return true,.5)
	c.pack([[26.,17.],[13.,11.]],3.2,3.,.4,func(q,room):
		var p=q.get_center()
		if track.beyond(p)>38. or track.shore(p)<12. or Resort.rise(q)>4. or not c.apart("mud",p,24.):return false
		if q.size.x>20.:
			if room<11. or rng.randf()<.5:return false
			kasbah(c,q,minf(room,17.),rng.randi()%6)
		elif room>5.:house(c,q,minf(room,8.),rng.randi()%6)
		else:return false
		return true)
	Island.palms(c,.92,30.)
	Island.palms(c,.1)
	reeds(c)
	# Yol kıyısı: küpler, meşaleler, kilimler.
	c.along_road(10.,1.8,func(p,out,i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,.8) or track.shore(q)<1.:return
		var b=c.at(q)
		if i%3==0:
			b.rod(p,p+Vector3.UP*2.4,.09,WOOD,5)
			b.rod(p+Vector3.UP*2.3,p+Vector3.UP*2.6,.14,Kit.DARK,6,.3)
			Kit.glow(b,p+Vector3.UP*2.8,Vector3(.32,.5,.32),Color("ff9a3f"),Basis(Vector3.UP,i),.85)
			c.light(p+Vector3.UP*2.7-out,Color(1.,.68,.36))
			c.busy.append([q,.6])
		elif i%3==1:
			for k in 3:jar(b,p+Vector3(k*.8-.8,0.,.2*(k%2)),.8+.2*(k%2),MUD[(k+i)%4])
			c.busy.append([q,1.4]),true)
	c.sponsors(150.)

static func jar(b,o:Vector3,k:float,col:Color):
	b.rod(o,o+Vector3.UP*.4*k,.2*k,col,8,.4*k,false)
	b.rod(o+Vector3.UP*.4*k,o+Vector3.UP*.86*k,.4*k,col*1.05,8,.18*k,false)
	b.rod(o+Vector3.UP*.86*k,o+Vector3.UP*k,.18*k,col*.9,8,.26*k)

# Yukarı doğru daralan kerpiç kule: mazgal, delik süsler, tahta uçları.
static func turret(b,o:Vector3,w:float,high:float,col:Color,rng):
	var n=4
	for i in n:
		var a=w*(1.-.05*i)
		var h=high/n
		b.box(o+Vector3.UP*((i+.5)*h-(.8 if i==0 else 0.)),Vector3(a,h+(1.6 if i==0 else .02),a),col*(1. if i%2==0 else .96))
	var top=o+Vector3.UP*high
	var s=w*.84
	for x in [-1.,0.,1.]:
		for z in [-1.,1.]:
			b.box(top+Vector3(x*s*.42,.3,z*s*.42),Vector3(s*.2,.7,s*.18),TRIM*.96)
	# Üst kattaki geometrik oyma ve delikler.
	var f=w*.44
	for i in 3:
		b.box(o+Vector3(-w*.24+w*.24*i,high*.86,f+.02),Vector3(w*.11,high*.09,.06),Color("6f4a32"))
		b.box(o+Vector3(-w*.24+w*.24*i,high*.72,f+.04),Vector3(w*.11,w*.11,.06),TRIM,Basis(Vector3.BACK,.785))
	b.box(o+Vector3(0.,high*.79,f+.04),Vector3(w*.8,.12,.08),TRIM)
	Kit.glow(b,o+Vector3(0.,high*.5,w*.47),Vector3(w*.16,w*.26,.06),Color("ffb95e"),Basis.IDENTITY,.35)
	for i in 4:b.rod(o+Vector3(-w*.3+w*.2*i,high*.62,f),o+Vector3(-w*.3+w*.2*i,high*.62,f+.5),.07,WOOD,4)

# Kerpiç kale: köşe kuleleri, dişli duvarlar, büyük boyalı kapı, içinde kat kat evler.
static func kasbah(c,q:Rect2,high:float,k:int):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=c.pad(q)-Vector3.UP*.3
	var w=q.size.x-5.
	var d=q.size.y-5.
	var col=MUD[k%4]
	var wall=high*.4
	b.box(o-Vector3.UP*1.4,Vector3(w+4.,3.,d+4.),MUD[3])
	for z in [-1.,1.]:b.box(o+Vector3(0.,wall*.5,z*d*.5),Vector3(w,wall,1.),col*(1. if z>0. else .88))
	for x in [-1.,1.]:b.box(o+Vector3(x*w*.5,wall*.5,0.),Vector3(1.,wall,d),col*.94)
	for i in int(w/1.5):b.box(o+Vector3(-w*.5+.75+i*1.5,wall+.26,d*.5),Vector3(.8,.56,.9),TRIM*.95)
	b.box(o+Vector3(0.,.2,0.),Vector3(w-1.,.3,d-1.),MUD[2]*.94)
	for x in [-1.,1.]:
		turret(b,o+Vector3(x*w*.5,0.,d*.5),4.,high*.72,col*1.03,rng)
		turret(b,o+Vector3(x*w*.5,0.,-d*.5),4.,high*.86,col*.97,rng)
	# İçeride kademeli evler.
	for i in 5:
		var x=-w*.32+w*.16*i
		var h=high*[.62,.8,.98,.74,.56][(i+k)%5]
		var s=Vector3(w*.17,h,d*[.42,.5,.44,.52,.4][i])
		var m=o+Vector3(x,0.,-d*.12+(i%2)*1.)
		b.box(m+Vector3.UP*h*.5,s,MUD[(i+k)%4])
		b.box(m+Vector3.UP*(h+.1),Vector3(s.x+.2,.3,s.z+.2),TRIM*.92)
		for y in range(2,int(h/2.2)+1):
			for e in [-1.,1.]:
				var p=m+Vector3(e*s.x*.24,y*2.2-.8,s.z*.5+.03)
				b.box(p,Vector3(.6,.9,.06),Color("5a3a28"))
				if rng.randf()<.5:Kit.glow(b,p+Vector3(0.,0.,.03),Vector3(.44,.7,.05),Color("ffb95e"),Basis.IDENTITY,.4)
	# Kapı: at nalı kemer, mavi kanatlar.
	var g=o+Vector3(0.,0.,d*.5+.4)
	b.box(g+Vector3.UP*(wall*.5+.5),Vector3(6.,wall+1.4,1.2),col*1.08)
	b.box(g+Vector3(0.,wall+1.3,0.),Vector3(6.5,.4,1.5),TRIM)
	b.box(g+Vector3(0.,1.6,.62),Vector3(3.,3.2,.08),Color("2f6f8a"))
	b.rod(g+Vector3(0.,3.2,.56),g+Vector3(0.,3.2,.68),1.5,Color("2f6f8a"),14)
	for i in 12:
		var a=PI*i/11.
		b.box(g+Vector3(cos(a)*1.8,3.2+sin(a)*1.8,.66),Vector3(.44,.5,.1),TRIM if i%2==0 else CLOTH[0],Basis(Vector3.BACK,a))
	for x in [-1.,1.]:Kit.glow(b,g+Vector3(x*2.5,2.6,.9),Vector3(.4,.7,.4),Color("ffb347"),Basis.IDENTITY,.8)
	c.light(g+Vector3(0.,3.,4.),Color(1.,.72,.42))

# Yolun üstünde dişli kerpiç kapı.
static func gates(c):
	var track=c.track
	var m=70.
	var last=-999.
	while m<track.last-40.:
		if m-last>420. and absf(track.bend_at(m))<.008 and absf(track.bend_at(m+9.))<.008:
			last=m
			var t=c.spot(m,0.)
			var w=track.wall_at(m)+2.2
			var b=c.batch()
			for s in [-1.,1.]:
				var p=track.place(m,s*w)
				turret(b,L.xyz(p),3.6,8.4,MUD[0],c.rng)
				c.busy.append([p,3.])
			for i in 10:
				var z=-1.+(i+.5)/5.
				var low=4.9+1.3*sqrt(maxf(0.,1.-z*z))
				b.box(t.origin+t.basis.z*z*(w-1.6)+Vector3.UP*(low+7.)*.5,Vector3(1.4,7.-low,(w-1.6)*.2+.02),MUD[i%2],t.basis)
				if i%2==0:b.box(t.origin+t.basis.z*z*(w-1.6)+Vector3.UP*7.3,Vector3(1.3,.6,.8),TRIM,t.basis)
			c.light(t.origin+Vector3.UP*4.6,Color(1.,.7,.4))
			b.put(c,c.objects)
		m+=5.

# Göçebe kampı: siyah beyaz çizgili geniş çadırlar, kilimler, ateş, minderler.
static func nomads(c,q:Rect2,k:int):
	var b=c.at(q.get_center())
	var o=c.pad(q)-Vector3.UP*.2
	for i in 2:
		var p=o+Vector3(-4.6+i*9.2,0.,-2.)
		var col=[Color("3a2c28"),CLOTH[k%5]][i]
		var n=8
		for s in [-1.,1.]:
			for j in n:
				var x0=-3.9+7.8*j/n
				var x1=x0+7.8/n
				var y=func(x:float)->float:return 2.5+.5*absf(cos(x*.8))
				b.quad(p+Vector3(x0,.7,s*2.9),p+Vector3(x0,y.call(x0),0.),p+Vector3(x1,y.call(x1),0.),p+Vector3(x1,.7,s*2.9),(col if j%2==0 else TRIM)*(1. if s>0. else .86))
		for x in [-3.8,0.,3.8]:
			for z in [-2.9,2.9]:
				b.rod(p+Vector3(x,0.,z),p+Vector3(x,.8,z),.06,WOOD,4)
				b.rod(p+Vector3(x,.7,z),p+Vector3(x*1.06,0.,z*1.35),.03,Color("d6c29a"),3)
		b.box(p+Vector3(0.,.12,1.6),Vector3(6.,.08,2.6),CLOTH[(k+i+1)%5])
		for j in 5:b.box(p+Vector3(-2.4+j*1.2,.3,1.8),Vector3(.7,.3,.6),CLOTH[(j+k)%5]*1.1)
	b.box(o+Vector3(0.,.1,3.4),Vector3(4.4,.06,2.4),CLOTH[0])
	for i in 3:b.box(o+Vector3(-1.4+1.4*i,.14,3.4),Vector3(.6,.05,1.8),CLOTH[2])
	for i in 6:b.rod(o+Vector3(.5*cos(i*1.05),.05,1.2+.5*sin(i*1.05)),o+Vector3(0.,.6,1.2),.07,WOOD,4)
	Kit.glow(b,o+Vector3(0.,.6,1.2),Vector3(.44,.7,.44),Color("ff8a2f"),Basis(Vector3.UP,.6),.9)
	c.vents.append([o+Vector3(0.,1.2,1.2),.3])
	c.light(o+Vector3(0.,1.8,2.6),Color(1.,.66,.36))
	for i in 5:c.person(o+Vector3(-3.+i*1.5,.1,4.4+.3*(i%2)),Basis.IDENTITY)

# Çarşı: gölgelikli tezgâhlar, baharat tepeleri, halılar, bakırlar.
static func souk(c,q:Rect2,k:int):
	var b=c.at(q.get_center())
	var o=c.pad(q)-Vector3.UP*.15
	for i in 5:
		var p=o+Vector3(-7.6+i*3.8,0.,-1.4+.8*(i%2))
		var col=CLOTH[(i+k)%5]
		for x in [-1.5,1.5]:
			for z in [-1.2,1.2]:b.rod(p+Vector3(x,0.,z),p+Vector3(x,2.5+(.3 if z<0. else 0.),z),.06,WOOD,4)
		for j in 5:b.box(p+Vector3(-1.4+j*.7,2.72,0.),Vector3(.7,.06,3.),col if j%2==0 else TRIM,Basis(Vector3.RIGHT,.12))
		b.box(p+Vector3(0.,.45,.3),Vector3(3.,.9,1.6),WOOD*1.2)
		match i%3:
			0:for j in 5:b.rod(p+Vector3(-1.2+j*.6,.9,.3),p+Vector3(-1.2+j*.6,1.34,.3),.3,[Color("d9702c"),Color("e8b83a"),Color("a5302b"),Color("7f8a3a"),Color("c9a070")][j],7,.04)
			1:for j in 4:b.box(p+Vector3(-1.1+j*.74,1.2,.8),Vector3(.6,1.3,.08),CLOTH[(j+k)%5],Basis(Vector3.RIGHT,-.2))
			2:for j in 4:jar(b,p+Vector3(-1.1+j*.74,.9,.3),.6,[Color("d9943c"),Color("b8683a")][j%2])
		c.person(p+Vector3(.4,0.,2.2),Basis.IDENTITY)
	for i in 3:jar(b,o+Vector3(-8.+i*8.,0.,3.8),1.2,MUD[i])

static func house(c,q:Rect2,high:float,k:int):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=c.pad(q)-Vector3.UP*.3
	var col=MUD[k%4]
	for i in 3:
		var h=high*[.56,.86,.44][(i+k)%3]
		var s=Vector3(4.,h,[6.,5.,4.4][i])
		var m=o+Vector3(-3.7+i*3.7,0.,[-.6,-1.2,.2][i])
		b.box(m+Vector3.UP*(h*.5-.6),Vector3(s.x,h+1.2,s.z),col*(1.-.05*i))
		b.box(m+Vector3.UP*(h+.12),Vector3(s.x+.16,.3,s.z+.16),TRIM*.92)
		for j in 4:b.rod(m+Vector3(-1.4+j*.94,h-.5,s.z*.5),m+Vector3(-1.4+j*.94,h-.5,s.z*.5+.4),.07,WOOD,4)
		if i==1:
			b.box(m+Vector3(0.,1.1,s.z*.5+.03),Vector3(1.2,2.2,.08),Color("2f6f8a"))
			b.rod(m+Vector3(0.,2.2,s.z*.5),m+Vector3(0.,2.2,s.z*.5+.08),.6,Color("2f6f8a"),10)
		Kit.glow(b,m+Vector3(.9 if i==1 else 0.,h*.6,s.z*.5+.05),Vector3(.5,.7,.06),Color("ffb95e"),Basis.IDENTITY,.35)
	b.rod(o+Vector3(3.6,high*.5,1.),o+Vector3(3.6,high*.5+1.6,1.),.06,WOOD,4)
	b.box(o+Vector3(2.6,high*.5+1.,2.),Vector3(2.4,.06,1.8),CLOTH[k%5],Basis(Vector3.RIGHT,.2))
	for i in 1+rng.randi()%3:jar(b,o+Vector3(-3.4+i*.9,.2,4.4),1.,MUD[(i+k)%4])

# Kubbeli türbe.
static func shrine(c,q:Rect2,high:float):
	var b=c.at(q.get_center())
	var o=c.pad(q)-Vector3.UP*.3
	var w=6.
	var h=high*.44
	var white=Color("f3ead8")
	b.box(o+Vector3.UP*.2,Vector3(9.,.9,8.6),MUD[2])
	b.box(o+Vector3.UP*(h*.5+.5),Vector3(w,h,w),white)
	b.box(o+Vector3.UP*(h+.6),Vector3(w+.4,.36,w+.4),white*.94)
	var had=null
	for i in 6:
		var a=PI*.5*i/5.
		var r=[cos(a)*w*.42,sin(a)*w*.46]
		if had!=null:b.rod(o+Vector3.UP*(h+.7+had[1]),o+Vector3.UP*(h+.7+r[1]),had[0],Color("2f8f8a")*(1. if i%2==0 else 1.08),14,maxf(.04,r[0]),false)
		had=r
	b.rod(o+Vector3.UP*(h+w*.46+.6),o+Vector3.UP*(h+w*.46+1.6),.08,Color("e2b04a"),5)
	b.rod(o+Vector3.UP*(h+w*.46+1.2),o+Vector3.UP*(h+w*.46+1.5),.2,Color("e2b04a"),7)
	for x in [-1.,0.,1.]:
		b.box(o+Vector3(x*1.9,h*.36+.5,w*.5+.03),Vector3(1.1,h*.6,.08),Color("5a3a28") if x==0. else Color("2f6f8a"))
		b.rod(o+Vector3(x*1.9,h*.66+.5,w*.5),o+Vector3(x*1.9,h*.66+.5,w*.5+.09),.55,Color("5a3a28") if x==0. else Color("2f6f8a"),10)
	for x in [-1.,1.]:
		for z in [-1.,1.]:b.rod(o+Vector3(x*w*.5,h+.7,z*w*.5),o+Vector3(x*w*.5,h+1.5,z*w*.5),.34,white,6,.05)

# Deve: hörgüç, uzun boyun, heybe.
static func camel(b,o:Vector3,t:Basis,col:Color,load_:Color,sits:bool):
	var y=-.95 if sits else 0.
	for x in [-.8,.8]:
		for z in [-.3,.3]:
			if sits:b.box(o+t*Vector3(x,.2,z),Vector3(.8,.3,.24),col*.9,t)
			else:b.rod(o+t*Vector3(x,0.,z),o+t*Vector3(x*.95,1.5,z),.1,col*.9,5,.17)
	b.box(o+t*Vector3(0.,1.75+y,0.),Vector3(2.3,.9,.9),col,t)
	b.rod(o+t*Vector3(-.1,2.1+y,0.),o+t*Vector3(-.1,2.9+y,0.),.6,col*1.05,8,.16)
	b.rod(o+t*Vector3(1.1,1.8+y,0.),o+t*Vector3(1.9,2.3+y,0.),.27,col,6,.2)
	b.rod(o+t*Vector3(1.9,2.3+y,0.),o+t*Vector3(2.1,3.3+y,0.),.2,col,6,.17)
	b.box(o+t*Vector3(2.4,3.35+y,0.),Vector3(.9,.36,.34),col*1.04,t)
	b.box(o+t*Vector3(-.1,2.2+y,0.),Vector3(1.3,.5,1.1),load_,t)
	for s in [-1.,1.]:
		b.box(o+t*Vector3(-.1,1.7+y,s*.56),Vector3(1.,.8,.22),load_*.86,t)
		b.box(o+t*Vector3(-.1,1.4+y,s*.68),Vector3(1.,.14,.05),TRIM,t)

static func caravan(c,q:Rect2,k:int):
	var b=c.at(q.get_center())
	var s=1. if k%2==0 else -1.
	for i in 4:
		var p=q.get_center()+Vector2((-5.8+i*3.9)*s,.5*sin(i*2.+k))
		camel(b,L.xyz(p),Basis(Vector3.UP,(0. if s>0. else PI)+.12*sin(i*3.)),[Color("c9995f"),Color("b8874f"),Color("dcb27a")][(i+k)%3],CLOTH[(i+k)%5],k%3==2)
		if i<3:
			var e=L.xyz(q.get_center()+Vector2((-5.8+(i+1)*3.9)*s,.5*sin((i+1)*2.+k)),2.)
			b.rod(L.xyz(p,2.)+Vector3(1.2*s,0.,0.),e-Vector3(1.2*s,0.,0.),.03,Color("6a4a32"),3)
	c.person(L.xyz(q.get_center()+Vector2(8.*s,.4)),Basis(Vector3.UP,PI*.5*s))

# Kuyu: taş bilezik, makaralı ağaç çatkı, yalak.
static func well(c,q:Rect2):
	var b=c.at(q.get_center())
	var o=c.pad(q)-Vector3.UP*.1
	for i in 10:
		var a=TAU*i/10.
		b.box(o+Vector3(cos(a)*1.2,.45,sin(a)*1.2),Vector3(.5,.9,.8),MUD[2]*(1. if i%2==0 else .9),Basis(Vector3.UP,-a))
	b.rod(o+Vector3.UP*.3,o+Vector3.UP*.4,1.,Color("2f6f8a"),10)
	for s in [-1.,1.]:b.rod(o+Vector3(s*1.5,0.,0.),o+Vector3(s*.9,2.8,0.),.12,WOOD,5)
	b.rod(o+Vector3(-1.2,2.7,0.),o+Vector3(1.2,2.7,0.),.12,WOOD,5)
	b.rod(o+Vector3(0.,2.7,0.),o+Vector3(0.,1.3,0.),.04,Color("d6c29a"),3)
	b.rod(o+Vector3(0.,.9,0.),o+Vector3(0.,1.3,0.),.2,WOOD*1.3,7,.26)
	b.box(o+Vector3(2.8,.35,1.),Vector3(2.4,.7,1.),MUD[2]*.94)
	b.box(o+Vector3(2.8,.66,1.),Vector3(2.,.1,.6),Color("4f9aa8"))
	camel(b,o+Vector3(-2.8,0.,1.6),Basis(Vector3.UP,.5),Color("c9995f"),CLOTH[2],true)

# Kıyıda sazlar ve nilüferler.
static func reeds(c):
	var rng=c.rng
	for l in c.track.pools:
		for i in 60:
			var a=rng.randf()*TAU
			var p=Vector2(l[0]+cos(a)*l[2]*rng.randf_range(.86,1.),l[1]+sin(a)*l[3]*rng.randf_range(.86,1.))
			if c.track.beyond(p)<2.4 or not c.empty(p,.3):continue
			var b=c.at(p)
			var o=L.xyz(p,-.2)
			if i%4==3:
				var w=Vector3(l[0]+cos(a)*l[2]*.74,l[4]+.06,l[1]+sin(a)*l[3]*.74)
				b.rod(w,w+Vector3.UP*.04,.6,Color("5f8a4a"),8)
				if i%8==3:b.rod(w+Vector3.UP*.04,w+Vector3.UP*.3,.1,Color("f0c0d0"),6,.26)
				continue
			for j in 5:
				var d=Vector3(rng.randf_range(-.5,.5),0.,rng.randf_range(-.4,.4))
				b.rod(o+d,o+d*1.4+Vector3.UP*rng.randf_range(1.,1.9),.05,Color("7f9a55")*rng.randf_range(.86,1.1),3,.02,false)
