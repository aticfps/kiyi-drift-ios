extends RefCounted
# Kale: burçlu iç kale, sur parçaları, yolun üstünde demir kafesli kapılar, turnuva alanı,
# mancınıklar, taş ejderha, ahşap karkaslı köy evleri, sancaklar ve mangallar.
const Kit=preload("res://world/kit.gd")
const L=preload("res://world/land.gd")
const Mountain=preload("res://race/sites/mountain.gd")
const Resort=preload("res://race/sites/resort.gd")
const Oldtown=preload("res://race/sites/oldtown.gd")
const STONE:=Color("9b968c")
const SLATE:=Color("4c5a6e")
const WOOD:=Color("6f4f38")
const CLOTH:=[Color("a5302b"),Color("2f4f8a"),Color("d9a63c"),Color("3f6f4c")]

static func build(c):
	var track=c.track
	Mountain.faces(c,Color("6f7450"))
	gates(c)
	c.beside([24.,17.],2,2.6,func(q,room,_k):
		if track.shore(q.get_center())<q.size.x*.6 or room<17. or Resort.rise(q)>6.5:return false
		keep(c,q,minf(room,25.))
		return true,.62,41)
	c.beside([15.,12.],2,2.6,func(q,room,_k):
		if track.shore(q.get_center())<q.size.x*.6 or room<9. or Resort.rise(q)>5.:return false
		dragon(c,q)
		return true,.35,25)
	c.beside([32.,7.],8,2.4,func(q,room,k):
		if track.shore(q.get_center())<q.size.x*.6 or room<6. or Resort.rise(q)>7.:return false
		wall(c,q,minf(room,11.),k)
		return true,.2)
	c.beside([22.,14.],2,2.6,func(q,room,k):
		if track.shore(q.get_center())<q.size.x*.6 or room<4.4 or Resort.rise(q)>3.6:return false
		joust(c,q,k)
		return true,.1,25)
	c.beside([11.,9.],15,2.6,func(q,room,k):
		if track.shore(q.get_center())<q.size.x*.6 or room<5. or Resort.rise(q)>4.2:return false
		if k%3==2:siege(c,q,k)
		else:Oldtown.house(c,q,minf(room,8.4))
		return true,.8)
	c.beside([8.,8.],9,2.2,func(q,room,_k):
		if track.shore(q.get_center())<q.size.x*.6 or room<9. or Resort.rise(q)>5.5:return false
		round_(c,q.get_center(),minf(room-4.6,10.),2.7)
		return true,.45)
	# Sancaklar ve ateş mangalları.
	c.along_road(12.,1.5,func(p,out,i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,.6) or track.on_deck(i*12.,8.):return
		var b=c.at(q)
		if i%3==0:
			brazier(b,p)
			c.light(p+Vector3.UP*2.4-out*1.2,Color(1.,.62,.3))
			c.busy.append([q,.8])
		elif out.z<.4:
			banner(b,p,CLOTH[i%4],CLOTH[(i+2)%4],4.6)
			c.busy.append([q,1.]))
	c.sponsors(170.)

static func brazier(b,p:Vector3):
	for i in 3:
		var a=TAU*i/3.
		b.rod(p+Vector3(cos(a)*.42,0.,sin(a)*.42),p+Vector3(cos(a)*.12,1.2,sin(a)*.12),.05,Kit.DARK,5)
	b.rod(p+Vector3.UP*1.1,p+Vector3.UP*1.5,.22,Kit.DARK,8,.44)
	for i in 3:Kit.glow(b,p+Vector3(.16*cos(i*2.1),1.62+.14*i,.16*sin(i*2.1)),Vector3(.34,.5,.34),[Color("ff7a2a"),Color("ffb347"),Color("ffe08a")][i],Basis(Vector3.UP,i*.8),.85)

static func banner(b,p:Vector3,col:Color,two:Color,tall:float):
	b.rod(p,p+Vector3.UP*tall,.07,WOOD,6)
	b.box(p+Vector3(.6,tall-.12,0.),Vector3(1.4,.09,.09),WOOD)
	b.box(p+Vector3(.65,tall-1.3,0.),Vector3(1.1,2.2,.06),col)
	b.box(p+Vector3(.65,tall-1.2,.04),Vector3(.5,.7,.05),two)
	for s in [-1.,1.]:b.tri(p+Vector3(.65+s*.55,tall-2.4,0.),p+Vector3(.65,tall-2.4,0.),p+Vector3(.65+s*.4,tall-2.9,0.),col)

# Mazgal dişleri: a'dan c'ye.
static func teeth(b,a:Vector3,c:Vector3,col:Color,size:=.62):
	var n=maxi(2,roundi(a.distance_to(c)/(size*1.9)))
	var x=(c-a).normalized()
	for i in n:b.box(a.lerp(c,(i+.5)/n)+Vector3.UP*size*.5,Vector3(size,size,.42),col,Basis(x,Vector3.UP,x.cross(Vector3.UP)))

# Yuvarlak burç: konik damlı ya da mazgallı.
static func drum(b,o:Vector3,high:float,r:float,cone:=true,col:=CLOTH[0]):
	b.rod(o-Vector3.UP*3.,o+Vector3.UP*high,r*1.08,STONE*.97,12,r)
	for y in int(high/1.9):b.rod(o+Vector3.UP*(y*1.9+.8),o+Vector3.UP*(y*1.9+1.),r*1.07,STONE*.85,12,-1.,false)
	b.rod(o+Vector3.UP*high,o+Vector3.UP*(high+.5),r,STONE*.92,12,r*1.24)
	b.rod(o+Vector3.UP*(high+.5),o+Vector3.UP*(high+1.1),r*1.24,STONE*1.05,12)
	for i in 3:
		var a=.5+i*1.05
		Kit.glow(b,o+Vector3(cos(a)*r,high*(.4+.18*i),sin(a)*r),Vector3(.34,1.,.34),Color("ffbe66"),Basis(Vector3.UP,-a),.25)
	if cone:
		b.rod(o+Vector3.UP*(high+1.1),o+Vector3.UP*(high+1.1+r*1.7),r*1.36,SLATE,12,.06)
		var t=o+Vector3.UP*(high+1.1+r*1.7)
		b.rod(t,t+Vector3.UP*1.4,.05,Kit.DARK,4)
		b.tri(t+Vector3.UP*1.4,t+Vector3.UP*.7,t+Vector3(1.3,1.05,.1),col)
	else:
		for i in 10:
			var a=TAU*i/10.
			b.box(o+Vector3(cos(a)*r*1.12,high+1.4,sin(a)*r*1.12),Vector3(.4,.7,.62),STONE*1.05,Basis(Vector3.UP,-a))

static func round_(c,p:Vector2,high:float,r:float):
	drum(c.at(p),L.xyz(p),high,r,true,CLOTH[c.rng.randi()%4])

# İç kale: basamaklı kaya kaide, dört köşe burcu, ortada yüksek ana kule.
static func keep(c,q:Rect2,high:float):
	var b=c.at(q.get_center())
	var o=c.pad(q)
	var w=q.size.x-7.
	var d=q.size.y-6.5
	var wall_=high*.36
	b.box(o-Vector3.UP*2.6,Vector3(w+3.4,6.6,d+3.),Color("7d776d"))
	o.y+=.7
	for s in [Vector2(0,1),Vector2(0,-1),Vector2(1,0),Vector2(-1,0)]:
		var along=w if s.x==0. else d
		var t=Basis.IDENTITY if s.x==0. else Basis(Vector3.UP,PI*.5)
		var m=o+Vector3(s.x*w*.5,0.,s.y*d*.5)
		b.box(m+Vector3.UP*wall_*.5,Vector3(along,wall_,.9),STONE*(1. if s.y>0. else .9),t)
		b.box(m+Vector3.UP*(wall_-.7),Vector3(along,.3,1.1),STONE*.84,t)
		var e=t.x*along*.5
		teeth(b,m-e+Vector3.UP*wall_,m+e+Vector3.UP*wall_,STONE*1.05)
	# Ön duvarda mazgal ışıkları, sancaklar, kapı.
	for i in 5:
		var x=-w*.4+w*.2*i
		if i==2:continue
		Kit.glow(b,o+Vector3(x,wall_*.62,d*.5+.46),Vector3(.32,1.1,.08),Color("ffbe66"),Basis.IDENTITY,.25)
		b.box(o+Vector3(x+w*.1*(1. if i<2 else -1.),wall_*.52,d*.5+.5),Vector3(1.1,2.4,.08),CLOTH[i%2])
	b.box(o+Vector3(0.,2.,d*.5+.3),Vector3(4.4,4.6,1.2),STONE*1.06)
	b.box(o+Vector3(0.,1.5,d*.5+.94),Vector3(2.6,3.2,.1),Color("4a3426"))
	for k in 4:b.box(o+Vector3(0.,.4+k*.8,d*.5+1.),Vector3(2.6,.1,.06),Kit.DARK)
	for k in 4:b.box(o+Vector3(0.,-.1-.42*k,d*.5+1.5+.5*k),Vector3(4.,.4,.6),STONE*(1.05-.04*k))
	b.box(o+Vector3.UP*.1,Vector3(w-1.,.3,d-1.),Color("8a7f6c"))
	for x in [-1.,1.]:
		for z in [-1.,1.]:drum(b,o+Vector3(x*w*.5,0.,z*d*.5),wall_+(1.8 if z>0. else 3.4),1.7,true,CLOTH[1])
	# Ana kule: iki kademe, köşe payandaları, sivri dam.
	var t1=high*.66
	b.box(o+Vector3(0.,t1*.5,-d*.12),Vector3(w*.44,t1,d*.56),STONE*1.03)
	for x in [-1.,1.]:
		b.box(o+Vector3(x*w*.22,t1*.5,-d*.12+d*.28),Vector3(.8,t1,.6),STONE*.92)
		for y in 3:Kit.glow(b,o+Vector3(x*w*.1,wall_+1.4+y*(t1-wall_-2.)/3.,d*.16+.03),Vector3(.62,1.3,.08),Color("ffc673"),Basis.IDENTITY,.35)
	b.box(o+Vector3(0.,t1-.9,-d*.12),Vector3(w*.44+.7,.6,d*.56+.7),STONE*.86)
	var up=o+Vector3(0.,t1,-d*.12)
	for s in [-1.,1.]:
		teeth(b,up+Vector3(-w*.23,0.,s*d*.29),up+Vector3(w*.23,0.,s*d*.29),STONE*1.06,.7)
		teeth(b,up+Vector3(s*w*.23,0.,-d*.28),up+Vector3(s*w*.23,0.,d*.28),STONE,.7)
	drum(b,up+Vector3(-w*.08,0.,0.),high-t1-5.4,1.9,true,CLOTH[0])
	b.box(up+Vector3(w*.13,1.4,0.),Vector3(2.4,2.8,2.4),STONE*.96)
	b.box(up+Vector3(w*.13,3.,0.),Vector3(2.8,.4,2.8),SLATE)
	b.box(o+Vector3(w*.1,t1*.72,d*.18),Vector3(1.6,3.4,.08),CLOTH[0])
	b.box(o+Vector3(w*.1,t1*.72,d*.18+.05),Vector3(.7,1.,.06),CLOTH[2])
	c.light(o+Vector3(0.,3.4,d*.5+4.),Color(1.,.68,.36))

# Sur parçası: iki burç arasında yürüyüş yolu; bazıları yıkık.
static func wall(c,q:Rect2,high:float,k:int):
	var rng=c.rng
	var b=c.at(q.get_center())
	var n=5
	var broken=k%3==1
	var tall=high*.52
	for i in n:
		var x=q.position.x+4.+(q.size.x-8.)*(i+.5)/n
		var o=L.xyz(Vector2(x,q.get_center().y))
		var h=tall*(1. if not broken else [1.,.7,.34,.55,.9][i])
		var run=(q.size.x-8.)/n
		b.box(o+Vector3.UP*(h*.5-1.4),Vector3(run+.05,h+2.8,1.9),STONE*(1. if i%2==0 else .95))
		if not broken or i%4==0:
			b.box(o+Vector3.UP*(h-.4),Vector3(run+.05,.26,2.2),STONE*.84)
			teeth(b,o+Vector3(-run*.5,h,.8),o+Vector3(run*.5,h,.8),STONE*1.06)
		else:for j in 4:b.box(o+Vector3(rng.randf_range(-.5,.5)*run,.3,1.6+rng.randf()),Vector3(.9,.7,.8)*rng.randf_range(.6,1.2),STONE*rng.randf_range(.8,1.05),Basis(Vector3(.3,1.,.1).normalized(),rng.randf()*3.))
		if i%2==1 and not broken:b.box(o+Vector3(0.,h*.5,.99),Vector3(1.2,2.2,.08),CLOTH[(k+i)%4])
	for s in [-1.,1.]:drum(b,L.xyz(Vector2(q.get_center().x+s*(q.size.x*.5-3.),q.get_center().y)),maxf(2.4,high-5.4),2.,k%2==0,CLOTH[k%4])

# Yolun üstünde kapı: iki dörtgen kule, kemer, kalkmış demir kafes.
static func gates(c):
	var track=c.track
	var m=90.
	var last=-999.
	while m<track.last-40.:
		if m-last>330. and absf(track.bend_at(m))<.012 and absf(track.bend_at(m+8.))<.012 and not track.on_deck(m,20.):
			last=m
			gate(c,m)
		m+=5.

static func gate(c,m:float):
	var track=c.track
	var t=c.spot(m,0.)
	var b=c.batch()
	var w=track.wall_at(m)+2.
	for s in [-1.,1.]:
		var p=track.place(m,s*w)
		var foot=L.xyz(p,-1.)
		var top=t.origin.y+8.
		b.box(Vector3(p.x,(foot.y+top)*.5,p.y),Vector3(3.6,top-foot.y,3.),STONE*.98,t.basis)
		b.box(Vector3(p.x,top-.5,p.y),Vector3(4.1,.5,3.5),STONE*.84,t.basis)
		var o=Vector3(p.x,top,p.y)
		for e in [-1.,1.]:
			teeth(b,o+t.basis*Vector3(-1.9,0.,e*1.6),o+t.basis*Vector3(1.9,0.,e*1.6),STONE*1.06)
			teeth(b,o+t.basis*Vector3(e*1.9,0.,-1.5),o+t.basis*Vector3(e*1.9,0.,1.5),STONE*1.06)
			b.box(Vector3(p.x,top-3.8,p.y)+t.basis*Vector3(e*1.84,0.,0.),Vector3(.08,3.,1.3),CLOTH[0],t.basis)
			Kit.glow(b,Vector3(p.x,t.origin.y+3.,p.y)+t.basis*Vector3(e*1.9,0.,-s*1.1),Vector3(.3,.6,.3),Color("ffb347"),t.basis,.7)
		c.busy.append([p,3.])
	for i in 10:
		var z=-1.+(i+.5)/5.
		var low=4.9+1.1*sqrt(maxf(0.,1.-z*z))
		b.box(t.origin+t.basis.z*z*(w-1.4)+Vector3.UP*(low+7.2)*.5,Vector3(1.5,7.2-low,(w-1.4)*.2+.02),STONE*(1. if i%2==0 else .94),t.basis)
		if i%2==0:b.box(t.origin+t.basis.z*z*(w-1.4)+Vector3.UP*7.5,Vector3(1.6,.6,.8),STONE*1.06,t.basis)
	# Kafesin dişleri kemerin altından görünür.
	for i in 7:b.rod(t.origin+t.basis.z*(i-3)*1.7+Vector3.UP*6.2,t.origin+t.basis.z*(i-3)*1.7+Vector3.UP*(5.1+.12*absf(i-3)*-1.),.09,Kit.DARK,5,.02)
	c.light(t.origin+Vector3.UP*4.6,Color(1.,.66,.34))
	b.put(c,c.objects)

# Turnuva alanı: ortada çit, iki atlı mankeni, çizgili çadırlar, localar.
static func joust(c,q:Rect2,k:int):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=c.pad(q)
	b.box(o-Vector3.UP*1.9,Vector3(q.size.x-1.,4.,q.size.y-1.),Color("a98a5e"))
	o.y+=.12
	b.box(o+Vector3(0.,.6,1.4),Vector3(15.,.9,.16),Color("e6dcc6"))
	for i in 8:b.box(o+Vector3(-7.+i*2.,.6,1.5),Vector3(1.,.92,.06),CLOTH[i%2])
	for s in [-1.,1.]:
		var h=o+Vector3(s*4.2,0.,1.4+s*1.5)
		var coat=CLOTH[0] if s>0. else CLOTH[1]
		for x in [-.7,.7]:
			for z in [-.25,.25]:b.rod(h+Vector3(x,0.,z),h+Vector3(x,1.1,z),.11,Color("4a3528"),5)
		b.box(h+Vector3.UP*1.3,Vector3(2.,.8,.72),coat)
		b.box(h+Vector3(-s*1.2,1.95,0.),Vector3(.5,1.1,.4),Color("5a4030"),Basis(Vector3.BACK,s*.5))
		b.box(h+Vector3(-s*1.6,2.4,0.),Vector3(.8,.36,.34),Color("5a4030"))
		b.box(h+Vector3.UP*2.2,Vector3(.5,1.,.6),Color("b9bec3"))
		b.box(h+Vector3.UP*2.9,Vector3(.4,.44,.4),Color("9aa1a8"))
		b.rod(h+Vector3(0.,2.2,.4),h+Vector3(-s*3.6,2.1,.1),.07,Color("e6dcc6"),5)
	for i in 3:
		var p=o+Vector3(-7.+i*7.,0.,-3.6)
		var col=CLOTH[(i+k)%4]
		b.rod(p,p+Vector3.UP*2.2,1.9,col,10,-1.,false)
		for j in 5:
			var a=TAU*j/5.+.2
			b.box(p+Vector3(cos(a)*1.86,1.1,sin(a)*1.86),Vector3(.12,2.2,1.),Color("ece4d2"),Basis(Vector3.UP,-a))
		b.rod(p+Vector3.UP*2.2,p+Vector3.UP*4.2,2.3,col*.94,10,.05)
		b.rod(p+Vector3.UP*4.2,p+Vector3.UP*5.,.05,WOOD,4)
		b.tri(p+Vector3.UP*5.,p+Vector3.UP*4.5,p+Vector3(1.,4.75,0.),CLOTH[(i+k+1)%4])
	for i in 12:c.person(o+Vector3(-8.+rng.randf()*16.,0.,4.6+rng.randf()*.8),Basis.IDENTITY)

# Mancınık ve taş gülleler.
static func siege(c,q:Rect2,k:int):
	var b=c.at(q.get_center())
	var o=c.pad(q)-Vector3.UP*.2
	var t=Basis(Vector3.UP,.4+k*.9)
	for s in [-1.,1.]:
		b.box(o+t*Vector3(0.,.5,s*1.1),Vector3(5.,.34,.34),WOOD,t)
		for e in [-1.,1.]:b.rod(o+t*Vector3(e*1.8,.6,s*1.1),o+t*Vector3(0.,3.6,s*.9),.16,WOOD*1.1,5)
		for e in [-1.9,1.9]:b.rod(o+t*Vector3(e,.5,s*1.3),o+t*Vector3(e,.5,s*1.55),.55,Color("5a4030"),9)
	b.rod(o+t*Vector3(0.,3.6,-1.1),o+t*Vector3(0.,3.6,1.1),.18,Kit.DARK,6)
	b.rod(o+t*Vector3(-1.4,2.2,0.),o+t*Vector3(3.6,7.,0.),.2,WOOD*1.15,6,.1)
	b.box(o+t*Vector3(-1.8,1.7,0.),Vector3(1.5,1.4,1.4),STONE*.86,t)
	b.rod(o+t*Vector3(3.6,7.,0.),o+t*Vector3(2.8,4.9,0.),.05,Color("c7a878"),4)
	for i in 6:
		var p=o+Vector3(-3.6+(i%3)*.8,.4+.6*int(i/3.),3.4-.3*int(i/3.))
		b.rod(p-Vector3.UP*.35,p+Vector3.UP*.35,.42,STONE*.8,7,.26)

# Kaidenin üstünde kanatlarını açmış taş ejderha.
static func dragon(c,q:Rect2):
	var b=c.at(q.get_center())
	var o=c.pad(q)
	b.box(o-Vector3.UP*1.2,Vector3(9.,4.4,7.),STONE*.8)
	b.box(o+Vector3.UP*1.1,Vector3(9.6,.4,7.6),STONE*1.05)
	Kit.words(b,"DRAKENFELL",o+Vector3(0.,.2,3.54),.8,Color("e2b04a"),Basis.IDENTITY,.4)
	o.y+=1.3
	var col=Color("5f7a70")
	var spine=[Vector3(-4.4,.3,1.2),Vector3(-3.4,.5,-.8),Vector3(-1.6,1.4,-1.),Vector3(.2,2.4,-.2),Vector3(1.4,3.8,.2),Vector3(1.6,5.4,.8),Vector3(2.4,6.4,1.8)]
	var fat=[.1,.4,.85,1.05,.7,.48,.4]
	for i in 6:b.rod(o+spine[i],o+spine[i+1],fat[i],col*(1. if i%2==0 else .93),8,fat[i+1])
	for i in 6:b.rod(o+spine[i]+Vector3.UP*fat[i],o+spine[i]+Vector3.UP*(fat[i]+.6),.2,Color("d9a63c")*.9,4,.02)
	# Kafa, boynuzlar, ağızda ateş.
	var h=o+spine[6]
	b.box(h+Vector3(.2,.1,.5),Vector3(.9,.7,1.3),col*1.08)
	b.box(h+Vector3(.25,-.35,.8),Vector3(.7,.2,1.1),col*.9)
	for s in [-1.,1.]:
		b.rod(h+Vector3(.2+s*.35,.4,0.),h+Vector3(.2+s*.7,1.2,-.7),.14,Color("e0d9c8"),5,.02)
		Kit.glow(b,h+Vector3(.2+s*.42,.24,.9),Vector3(.1,.18,.24),Color("ffb347"),Basis.IDENTITY,.9)
	Kit.glow(b,h+Vector3(.25,-.12,1.3),Vector3(.44,.24,.3),Color("ff7a2a"),Basis.IDENTITY,.9)
	c.light(h+Vector3(.4,-1.,3.),Color(1.,.6,.3))
	for s in [-1.,1.]:
		var root=o+Vector3(.1,3.2,-.4)
		var wrist=root+Vector3(s*2.8,3.,-.8)
		b.rod(root,wrist,.2,col*.9,5,.14)
		var tips=[Vector3(s*5.6,1.8,-.4),Vector3(s*5.,-.2,-.2),Vector3(s*3.4,-1.2,0.),Vector3(s*1.4,-1.,0.)]
		var had=wrist
		for i in 4:
			var tip=root+tips[i]
			b.rod(wrist,tip,.09,col*.85,4,.03)
			b.quad(wrist,had,tip,wrist.lerp(tip,.5),Color("8a4f42")*(1. if i%2==0 else .9))
			had=tip
		b.quad(wrist,had,root,wrist.lerp(root,.5),Color("8a4f42")*.94)
	for p in [Vector3(1.,0.,1.),Vector3(1.4,0.,-1.),Vector3(-1.4,0.,.6),Vector3(-1.4,0.,-1.8)]:
		b.rod(o+p,o+p+Vector3(-.3,1.8,-.2),.24,col*.95,6,.42)
		b.box(o+p+Vector3(.2,.1,.2),Vector3(.8,.24,.6),col*.8)
