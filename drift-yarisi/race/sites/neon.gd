extends RefCounted
# Neon semti: ışıklı tabelalarla kaplı bloklar, dev ekranlar, gece pazarı, oyun salonları, yolun
# üstünde ışıklı kemerler, sokak satıcıları, scooterlar.
const Kit=preload("res://world/kit.gd")
const L=preload("res://world/land.gd")
const GLOW:=[Color("ff3f9b"),Color("3fd6e8"),Color("ffd23f"),Color("b26bff"),Color("ff6a3a"),Color("5ff0b0")]
const WALL:=[Color("3a4152"),Color("4a4458"),Color("35505a"),Color("5a4550"),Color("41495c")]
const NAMES:=["NOVA","PIXEL","LUMEN","RAMEN","ARCADE","ORBIT","VIPER","NEKO","ZERO","GLITCH","KARAOKE","HOTEL","DISCO","CYBER"]

static func build(c):
	var rng=c.rng
	var track=c.track
	arches(c)
	c.beside([17.,12.],5,2.4,func(q,room,k):
		if room<12.:return false
		screen(c,q,minf(room,22.),k)
		return true,.2)
	c.beside([18.,12.],3,2.4,func(q,room,k):
		if room<5.:return false
		arcade(c,q,minf(room,9.),k)
		return true,.7)
	c.beside([16.,9.],8,2.2,func(q,room,k):
		if room<3.4:return false
		market(c,q,k)
		return true,.45)
	c.beside([12.,10.],24,2.4,func(q,room,k):
		if room<5.4:return false
		block(c,q,minf(room,rng.randf_range(10.,20.)),k)
		return true)
	c.pack([[14.,12.],[10.,9.],[8.,7.]],2.6,1.2,.8,func(q,room):
		if room<5. or track.beyond(q.get_center())>34.:return false
		block(c,q,minf(room,rng.randf_range(8.,22.)),rng.randi()%20)
		return true)
	# Kaldırım: fenerler, satıcı arabaları, scooterlar, su otomatları.
	c.along_road(6.2,1.5,func(p,out,i):
		var q=Vector2(p.x,p.z)
		var b=c.at(q)
		var t=Basis(Vector3.UP.cross(-out),Vector3.UP,-out)
		if i%5==0:
			if not c.empty(q,.4):return
			b.rod(p,p+Vector3.UP*4.6,.09,Kit.DARK,6)
			var col=GLOW[int(i/5.)%6]
			b.rod(p+Vector3.UP*4.5,p+Vector3.UP*4.7-out*1.5,.06,Kit.DARK,5)
			Kit.glow(b,p+Vector3.UP*4.5-out*1.3,Vector3(1.4,.14,.24),Color("fff0dc"),t,.9)
			for k in 2:Kit.glow(b,p+Vector3.UP*(2.6+.8*k)+t.x*.3,Vector3(.5,.62,.08),GLOW[(i+k*2)%6],t,.9)
			c.light(p+Vector3.UP*4.2-out*1.6,Color(.55+.45*col.r,.55+.45*col.g,.55+.45*col.b)*1.1)
			c.busy.append([q,.5])
		elif i%5==2:
			if not c.empty(q,.9):return
			vending(b,p,t,i)
			c.busy.append([q,1.])
		elif i%5==3:
			if not c.empty(q,1.):return
			for k in 3:scooter(b,p+t.x*(k-1)*.9,t*Basis(Vector3.UP,PI*.5+.2),GLOW[(i+k)%6],rng)
			c.busy.append([q,1.5])
		elif out.z<.3 and c.empty(q,1.2):
			for k in 1+rng.randi()%3:c.person(p+t.x*(k-1)*.8+out*rng.randf()*.6,t),true)

# Yolun üstünde ışıklı kemer.
static func arches(c):
	var track=c.track
	var m=60.
	var last=-999.
	var n=0
	while m<track.last-30.:
		if m-last>210. and absf(track.bend_at(m))<.01 and absf(track.bend_at(m+8.))<.01:
			last=m
			var t=c.spot(m,0.)
			var w=track.wall_at(m)+1.1
			var b=c.batch()
			for r in 2:
				var had=null
				for i in 13:
					var a=PI*i/12.
					var p=t.origin+t.basis.z*-cos(a)*(w-r*.0)+Vector3.UP*(1.6+sin(a)*5.6)+t.basis.x*(r-.5)*.9
					if i==0 or i==12:b.rod(Vector3(p.x,t.origin.y,p.z),p,.16,Kit.DARK,6)
					if had!=null:
						b.rod(had,p,.13,Kit.DARK,5,-1.,false)
						var z=(p-had).normalized()
						Kit.glow(b,(had+p)*.5+t.basis.x*(r-.5)*.3,Vector3(.12,.16,had.distance_to(p)+.03),GLOW[(n+r)%6],Basis(z.cross(t.basis.x),t.basis.x,z).orthonormalized(),1.)
					had=p
			for s in [-1.,1.]:c.busy.append([track.place(m,s*w),1.6])
			c.light(t.origin+Vector3.UP*5.,Color(1.,.6,.86) if n%2==0 else Color(.6,.92,1.))
			b.put(c,c.objects)
			n+=1
		m+=4.

# Dikey tabela: koyu kutu, ışıklı çerçeve, yukarıdan aşağı yazı.
static func pillar(b,o:Vector3,text:String,high:float,col:Color,two:Color):
	var each=minf(1.3,high/text.length())
	var tall=each*text.length()
	b.box(o+Vector3.UP*tall*.5,Vector3(1.35,tall+.5,.4),Color("191c24"))
	for s in [-1.,1.]:Kit.glow(b,o+Vector3(s*.68,tall*.5,.1),Vector3(.1,tall+.5,.36),two,Basis.IDENTITY,1.)
	for i in text.length():Kit.words(b,text[i],o+Vector3(0.,tall-(i+.5)*each,.24),each*.72,col,Basis.IDENTITY,1.)

static func block(c,q:Rect2,high:float,k:int):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var s=Vector3(q.size.x-1.6,high-1.4,q.size.y-2.4)
	Kit.block(b,o,s,WALL[k%5],[Kit.FLATS,Kit.OFFICE,Kit.GLASS,Kit.FLATS][k%4],rng)
	var f=o+Vector3(0.,0.,s.z*.5)
	# Dükkân katı: aydınlık vitrin, ışıklı saçak.
	var a=GLOW[k%6]
	var e=GLOW[(k+2)%6]
	b.box(f+Vector3(0.,1.5,.1),Vector3(s.x-.3,3.,.24),Color("20242e"))
	var n=maxi(2,int(s.x/2.8))
	for i in n:Kit.glow(b,f+Vector3(-s.x*.5+s.x*(i+.5)/n,1.2,.24),Vector3(s.x/n-.6,1.9,.06),[Color("ffe2b0"),Color("c8ecff"),Color("ffc8dc")][(i+k)%3],Basis.IDENTITY,.7)
	b.box(f+Vector3(0.,2.9,.7),Vector3(s.x,.16,1.4),a*.55)
	Kit.glow(b,f+Vector3(0.,2.9,1.42),Vector3(s.x,.16,.08),a,Basis.IDENTITY,1.)
	var name_=NAMES[(k*5+int(q.position.x))%NAMES.size()]
	if Kit.width(name_,1.1)<s.x-.6 and s.y>4.6:Kit.words(b,name_,f+Vector3(0.,3.9,.3),1.1,e,Basis.IDENTITY,1.)
	# Üst katlar: dikey tabela, çerçeveler, yatay şeritler.
	if s.y>8.:
		pillar(b,f+Vector3(s.x*.5-1.1,5.1,.7),NAMES[(k*3+2)%NAMES.size()],minf(s.y-5.4,7.4),e,a)
		if k%2==0:
			for y in range(5,int(s.y),4):Kit.glow(b,f+Vector3(-.9,y,.08),Vector3(s.x-2.6,.14,.1),a,Basis.IDENTITY,1.)
		else:
			var w=minf(s.x-3.4,4.6)
			var p=f+Vector3(-s.x*.5+w*.5+.5,minf(s.y-2.4,8.),.2)
			b.box(p,Vector3(w+.3,3.,.3),Color("14161c"))
			for i in 4:Kit.glow(b,p+Vector3(0.,-1.05+.7*i,.17),Vector3(w,.66,.05),GLOW[(k+i)%6].lerp(Color.WHITE,.12*i),Basis.IDENTITY,1.)
	# Damın kenarında ışık, antenler.
	if s.y>5.:Kit.glow(b,f+Vector3(0.,s.y+.2,.1),Vector3(s.x+.2,.14,.12),a if k%3!=0 else e,Basis.IDENTITY,1.)
	if high>14.:
		b.rod(o+Vector3(s.x*.2,s.y,-1.),o+Vector3(s.x*.2,s.y+1.3,-1.),.07,Kit.DARK,4)
		Kit.glow(b,o+Vector3(s.x*.2,s.y+1.3,-1.),Vector3(.24,.24,.24),Color("ff4632"),Basis.IDENTITY,.9)

# Dev ekranlı köşe binası.
static func screen(c,q:Rect2,high:float,k:int):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var s=Vector3(q.size.x-2.,high-1.6,q.size.y-3.)
	Kit.block(b,o,s,WALL[(k+1)%5]*.9,Kit.GLASS,rng)
	var f=o+Vector3(0.,0.,s.z*.5)
	var w=s.x-1.6
	var h=minf(s.y*.46,8.)
	var p=f+Vector3(0.,s.y-h*.5-1.,.3)
	b.box(p,Vector3(w+.6,h+.6,.6),Color("14161c"))
	var a=GLOW[k%6]
	var e=GLOW[(k+1)%6]
	Kit.glow(b,p+Vector3(0.,0.,.32),Vector3(w,h,.05),a*.42,Basis.IDENTITY,1.)
	# Ekrandaki resim: gün batımı, araba, güneş, göz.
	if k%2==0:
		for i in 6:Kit.glow(b,p+Vector3(0.,-h*.5+h*.09*(i+.5),.36),Vector3(w,h*.05,.05),e.lerp(Color("ffd23f"),i/6.),Basis.IDENTITY,1.)
		for i in 9:
			var x=(i-4)/4.*h*.3
			var y=sqrt(maxf(0.,h*h*.09-x*x))
			Kit.glow(b,p+Vector3(x,h*.08+y*.5,.37),Vector3(h*.08,y,.05),Color("ffe08a"),Basis.IDENTITY,1.)
		b.box(p+Vector3(0.,-h*.18,.42),Vector3(w*.5,h*.14,.05),Color("14161c"))
		b.box(p+Vector3(-w*.03,-h*.07,.42),Vector3(w*.26,h*.12,.05),Color("14161c"))
		for x in [-1.,1.]:Kit.glow(b,p+Vector3(x*w*.15,-h*.26,.45),Vector3(h*.13,h*.13,.05),Color("fff0dc"),Basis(Vector3.BACK,.78),1.)
	else:
		Kit.words(b,"DRIFT",p+Vector3(0.,h*.2,.37),h*.3,Color("fff0dc"),Basis.IDENTITY,1.)
		Kit.words(b,"NIGHT",p+Vector3(0.,-h*.22,.37),h*.3,e,Basis.IDENTITY,1.)
	for i in 7:Kit.glow(b,f+Vector3(-s.x*.5+.5+i*(s.x-1.)/6.,2.8,.12),Vector3(.16,3.6,.08),GLOW[(k+i)%6],Basis.IDENTITY,.9)
	b.box(f+Vector3(0.,.9,.2),Vector3(s.x*.5,1.8,.3),Color("20242e"))
	Kit.glow(b,f+Vector3(0.,.9,.37),Vector3(s.x*.44,1.4,.05),Color("ffe2b0"),Basis.IDENTITY,.7)
	c.light(f+Vector3(0.,4.6,5.),Color(1.2,.8,1.1) if k%2==0 else Color(.8,1.1,1.3))

# Oyun salonu: dama taşı gibi ışıklı cephe, damında dev oyun kolu.
static func arcade(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var s=Vector3(q.size.x-2.,minf(5.4,high-1.),q.size.y-4.)
	b.box(o+Vector3.UP*s.y*.5,s,Color("2a2438"))
	var f=o+Vector3(0.,0.,s.z*.5)
	for i in 10:
		for j in 2:Kit.glow(b,f+Vector3(-s.x*.45+s.x*.1*i,s.y-.5-.8*j,.1),Vector3(s.x*.09,.66,.12),GLOW[(i+j*3+k)%6],Basis.IDENTITY,1.)
	Kit.words(b,"ARCADE",f+Vector3(0.,2.7,.2),1.2,Color("fff0dc"),Basis.IDENTITY,1.)
	for i in 6:
		var p=f+Vector3(-s.x*.42+s.x*.168*i,0.,.6)
		b.box(p+Vector3.UP*.8,Vector3(.9,1.6,.8),WALL[i%5])
		Kit.glow(b,p+Vector3(0.,1.25,.42),Vector3(.64,.5,.05),GLOW[(i+1)%6],Basis(Vector3.RIGHT,-.2),1.)
	# Damda dev kol: gövde, düğmeler, çubuk.
	if high>8.:
		var t=o+Vector3(0.,s.y,0.)
		b.box(t+Vector3.UP*.7,Vector3(7.,1.2,3.2),Color("e9e4d8"))
		b.rod(t+Vector3(-2.,1.3,.2),t+Vector3(-1.7,2.5,.2),.16,Kit.DARK,6)
		Kit.glow(b,t+Vector3(-1.7,2.6,.2),Vector3(.8,.8,.8),Color("ff4a5a"),Basis(Vector3(1,1,0).normalized(),.7),.9)
		for i in 4:b.rod(t+Vector3(1.+(i%2)*1.2,1.3,-.6+int(i/2.)*1.2),t+Vector3(1.+(i%2)*1.2,1.6,-.6+int(i/2.)*1.2),.44,GLOW[i],8)
	c.light(f+Vector3(0.,3.,4.),Color(1.1,.8,1.2))

# Gece pazarı: tenteli tezgâhlar, buhar, asılı fenerler, kalabalık.
static func market(c,q:Rect2,k:int):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var n=4
	for i in n:
		var p=o+Vector3(-q.size.x*.5+q.size.x*(i+.5)/n,0.,-1.6)
		var col=[Color("d8432f"),Color("2f8f9a"),Color("e8a83a"),Color("7a4f9c")][(i+k)%4]
		b.box(p+Vector3.UP*.55,Vector3(3.2,1.1,1.5),Color("6a4d38"))
		for j in 5:b.box(p+Vector3(-1.2+j*.6,1.2,.2),Vector3(.44,.26,.8),[Color("e8613a"),Color("6fa046"),Color("f0c04a"),Color("e9e4d8"),Color("c8483a")][(j+i)%5])
		for x in [-1.5,1.5]:b.rod(p+Vector3(x,0.,-.7),p+Vector3(x,2.9,-.7),.06,Kit.DARK,4)
		for j in 6:b.box(p+Vector3(-1.4+j*.56,2.75,.1),Vector3(.56,.08,2.2),col if j%2==0 else Color("efe8d8"),Basis(Vector3.RIGHT,.22))
		Kit.glow(b,p+Vector3(0.,2.35,.5),Vector3(1.6,.12,.2),Color("ffe2b0"),Basis.IDENTITY,.9)
		if (i+k)%3==0:c.vents.append([p+Vector3(.6,1.5,0.),.22])
	for i in 11:
		var x=-q.size.x*.5+q.size.x*(i+.5)/11.
		Kit.glow(b,o+Vector3(x,3.2-.3*sin(i*PI/2.7),1.6),Vector3(.42,.54,.42),[Color("ff5a3a"),Color("ffc84a")][i%2],Basis(Vector3.UP,.78),.95)
	for i in 14:c.person(o+Vector3(rng.randf_range(-.48,.48)*q.size.x,0.,rng.randf_range(.6,3.4)),Basis(Vector3.UP,rng.randf()*TAU))
	c.light(o+Vector3(0.,3.,2.),Color(1.2,.86,.6))

static func vending(b,p:Vector3,t:Basis,i:int):
	for k in 2:
		var o=p+t.x*(k*1.05-.5)
		var col=[Color("c8372d"),Color("2f6fa8"),Color("e9e4d8")][(i+k)%3]
		b.box(o+Vector3.UP*1.,Vector3(.95,2.,.8),col,t)
		Kit.glow(b,o+t*Vector3(0.,1.35,.41),Vector3(.74,.9,.04),Color("dff4ff"),t,.9)
		for j in 6:b.box(o+t*Vector3(-.24+.24*(j%3),1.16+.4*int(j/3.),.44),Vector3(.14,.26,.05),GLOW[(j+i)%6],t)

static func scooter(b,p:Vector3,t:Basis,col:Color,rng):
	t=t*Basis(Vector3.UP,rng.randf_range(-.1,.1))
	for x in [-.55,.6]:b.rod(p+t*Vector3(x,.26,-.07),p+t*Vector3(x,.26,.07),.26,Kit.DARK,8)
	b.box(p+t*Vector3(0.,.4,0.),Vector3(.9,.14,.34),col*.8,t)
	b.box(p+t*Vector3(-.45,.7,0.),Vector3(.7,.42,.36),col*.8,t)
	b.box(p+t*Vector3(-.4,.95,0.),Vector3(.66,.1,.32),Kit.DARK,t)
	b.box(p+t*Vector3(.46,.75,0.),Vector3(.14,.8,.36),col*.8,t)
	b.box(p+t*Vector3(.4,1.2,0.),Vector3(.08,.08,.66),Kit.DARK,t)
