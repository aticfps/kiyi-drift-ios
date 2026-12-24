extends RefCounted
# Stadyum: pisti saran dolu tribünler, dev ekranlar, projektör kuleleri, takım tırları, şişme
# kemerler, alev makineleri, dev lastikli kamyonlar.
const Kit=preload("res://world/kit.gd")
const L=preload("res://world/land.gd")
const SEATS:=[Color("d8432f"),Color("2f76b8"),Color("e8b03a"),Color("2f9a86")]
const CONCRETE:=Color("8f9092")

static func build(c):
	var rng=c.rng
	var track=c.track
	c.beside([30.,15.],15,2.6,func(q,room,k):
		if room<3.4:return false
		bowl(c,q,room,k)
		return true,.1)
	c.beside([19.,6.],5,2.6,func(q,room,k):
		if room<10.5:return false
		screen(c,q,minf(room,14.),k)
		return true,.35)
	c.beside([13.,28.],6,2.6,func(q,room,k):
		if room<4.:return false
		wing(c,q,room,k)
		return true,.7)
	c.beside([15.,11.],5,2.6,func(q,room,k):
		if room<4.6:return false
		paddock(c,q,k)
		return true,.6)
	c.beside([14.,10.],5,2.6,func(q,_room,k):
		show(c,q,k)
		return true,.9)
	c.pack([[30.,15.],[20.,12.]],3.,3.,.5,func(q,room):
		if room<4. or track.beyond(q.get_center())>40.:return false
		if q.size.x>25.:bowl(c,q,room,rng.randi())
		else:paddock(c,q,rng.randi()%4)
		return true)
	# Projektör kuleleri: geniş ışık.
	c.along_road(20.,2.4,func(p,out,_i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,1.2) or not c.clear_of(q,2.):return
		var tall=clampf(c.headroom(Rect2(q-Vector2(2.,.6),Vector2(4.,1.2)))-.6,7.,15.)
		c.light(Kit.mast(c.at(q),p,-out,tall),Color(1.9,1.84,1.66))
		c.busy.append([q,1.4]))
	c.along_road(9.,1.5,func(p,out,i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,.4):return
		var b=c.at(q)
		if i%8==3:flame(c,p)
		elif i%2==0:
			b.box(p+Vector3.UP*.5,Vector3(.9,1.,.9),SEATS[i%4],Basis(Vector3.UP.cross(out),Vector3.UP,out))
			Kit.glow(b,p+Vector3.UP*1.06,Vector3(.94,.1,.94),SEATS[(i+1)%4].lerp(Color.WHITE,.35),Basis(Vector3.UP.cross(out),Vector3.UP,out),.7)
		else:return
		c.busy.append([q,.7]))
	c.sponsors(42.,1.7,true)

# Sıkışık seyirci: iki kutu, yakındaki kişiler c.person'la zıplar.
static func fan(b,p:Vector3,rng,out:Vector3):
	var col=[Color("d9483b"),Color("f0b63e"),Color("3f7fb0"),Color("e9e4d8"),Color("4f8a58"),Color("7a4f8c"),Color("e07f3a"),Color("d06ab0")][rng.randi()%8]
	b.box(p+Vector3.UP*.45,Vector3(.46,.9,.36),col)
	b.box(p+Vector3.UP*1.06,Vector3(.25,.3,.25),[Color("e3b48f"),Color("c98f68"),Color("8c5a3c"),Color("3a2a20")][rng.randi()%4])
	if rng.randf()<.16:b.box(p+Vector3.UP*1.5+out*.1,Vector3(.8,.4,.06),SEATS[rng.randi()%4].lerp(Color.WHITE,.3))

# Tribün: basamakları yola iner. Yolun kuzeyindekinin yüzü, güneyindekinin sırtı görünür.
static func bowl(c,q:Rect2,room:float,k:int):
	var rng=c.rng
	var track=c.track
	var p=q.get_center()
	var b=c.at(p)
	var o=L.xyz(p)
	var near=track.pts[maxi(0,track.nearest(p))]
	var s=1. if near.y>p.y else -1.
	var wide=q.size.x-1.4
	var rows=mini(9,int((room-1.6)/.8))
	var deep=1.35
	var from=s*(q.size.y*.5-1.1)
	var seat=SEATS[k%4]
	for r in rows:
		var h=.7+.72*r
		var z=from-s*r*deep
		b.box(o+Vector3(0.,h*.5,z),Vector3(wide,h,deep),CONCRETE*(1. if r%2==0 else .94))
		b.box(o+Vector3(0.,h+.14,z-s*.3),Vector3(wide,.28,.5),seat if (r/2)%2==0 else seat.lerp(Color.WHITE,.55))
		var x=-wide*.5+.5
		while x<wide*.5-.3:
			# Merdiven boşlukları.
			if absf(fposmod(x+wide*.5,wide/3.)-.4)>.7 and rng.randf()<.72:fan(b,o+Vector3(x,h,z+s*.12),rng,Vector3(0.,0.,s))
			x+=rng.randf_range(.66,.95)
	for i in 4:b.box(o+Vector3(-wide*.5+wide*i/3.+(.4 if i<3 else -.2),.4+.36*rows,from-s*(rows-1)*deep*.5),Vector3(.7,.2,rows*deep*1.05),Color("d8d4c8"),Basis(Vector3.RIGHT,s*atan(.72/deep)))
	# Ön parapet: ışıklı şerit yazı.
	var f=o+Vector3(0.,.55,from+s*.8)
	b.box(f,Vector3(wide,1.1,.24),Color("20262e"))
	Kit.glow(b,f+Vector3(0.,.6,0.),Vector3(wide,.12,.3),seat.lerp(Color.WHITE,.3),Basis.IDENTITY,.8)
	if s>0.:
		var text=["APEX","DRIFT KINGS","SIDEWAYS","IRONBOWL"][k%4]
		Kit.words(b,text,f+Vector3(0.,-.02,.14),.7,Color("ffd66a"),Basis.IDENTITY,.8)
	# Arka duvar, tente ve bayraklar.
	var back=o+Vector3(0.,0.,from-s*(rows*deep-.2))
	var high=.7+.72*rows
	b.box(back+Vector3.UP*high*.5,Vector3(wide,high+.6,.4),Color("4a525b"))
	if rows>=6 and room>high+3.:
		for i in 5:b.rod(back+Vector3(-wide*.5+wide*i/4.,high,0.),back+Vector3(-wide*.5+wide*i/4.,high+2.6,s*.3),.12,Color("d8d4c8"),5)
		b.box(back+Vector3(0.,high+2.7,s*1.5),Vector3(wide+.8,.16,3.6),seat.lerp(Color.WHITE,.15),Basis(Vector3.RIGHT,-s*.12))
		for i in 6:Kit.glow(b,back+Vector3(-wide*.42+wide*.168*i,high+2.5,s*2.6),Vector3(1.4,.1,.3),Color("fff1cf"),Basis.IDENTITY,.7)
	c.light(o+Vector3(0.,4.2,from-s*3.),Color(1.3,1.3,1.4))

# Doğuda ve batıda duran tribün: basamaklar x boyunca.
static func wing(c,q:Rect2,room:float,k:int):
	var rng=c.rng
	var p=q.get_center()
	var b=c.at(p)
	var o=L.xyz(p)
	var s=1. if c.track.pts[maxi(0,c.track.nearest(p))].x>p.x else -1.
	var long_=q.size.y-1.4
	var rows=mini(7,int((room-1.)/.75))
	var seat=SEATS[(k+1)%4]
	for r in rows:
		var h=.7+.72*r
		var x=s*(q.size.x*.5-1.1-r*1.35)
		b.box(o+Vector3(x,h*.5,0.),Vector3(1.35,h,long_),CONCRETE*(1. if r%2==0 else .94))
		b.box(o+Vector3(x-s*.3,h+.14,0.),Vector3(.5,.28,long_),seat if (r/2)%2==0 else seat.lerp(Color.WHITE,.55))
		var z=-long_*.5+.5
		while z<long_*.5-.3:
			if rng.randf()<.7:fan(b,o+Vector3(x+s*.12,h,z),rng,Vector3(s,0.,0.))
			z+=rng.randf_range(.7,1.)
	var f=o+Vector3(s*(q.size.x*.5-.3),.55,0.)
	b.box(f,Vector3(.24,1.1,long_),Color("20262e"))
	Kit.glow(b,f+Vector3.UP*.6,Vector3(.3,.12,long_),seat.lerp(Color.WHITE,.3),Basis.IDENTITY,.8)
	b.box(o+Vector3(s*(q.size.x*.5-1.1-rows*1.35+.4),(.72*rows+1.)*.5,0.),Vector3(.4,.72*rows+1.,long_),Color("4a525b"))
	c.light(o+Vector3(s*2.,4.2,0.),Color(1.3,1.3,1.4))

# Dev ekran: canlı yarış görüntüsü gibi, altında puan şeridi.
static func screen(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	for s in [-1.,1.]:Kit.lattice(b,o+Vector3(s*6.6,0.,-.8),o+Vector3(s*6.6,high-.4,-.8),1.1,Kit.STEEL)
	var tall=minf(high-4.4,7.)
	var m=o+Vector3(0.,high-tall*.5-.2,0.)
	var tip=Basis(Vector3.RIGHT,-.35)
	b.box(m,Vector3(16.6,tall+.7,.6),Color("15181d"),tip)
	var on=func(x:float,y:float,w:float,h:float,col:Color):Kit.glow(b,m+tip*Vector3(x,y,.34),Vector3(w,h,.08),col,tip,.95)
	if k%2==0:
		# Ekranda virajda bir araba ve dumanı.
		on.call(0.,tall*.28,15.8,tall*.42,Color("3f6fa8"))
		on.call(0.,-tall*.2,15.8,tall*.54,Color("4a4f58"))
		on.call(0.,tall*.06,15.8,tall*.06,Color("d8432f"))
		for i in 5:Kit.glow(b,m+tip*Vector3(-5.6+i*1.4,-tall*.16+.14*sin(i*2.),.4),Vector3(1.9,1.1+.14*i,.06),Color("d9dde0")*(1.-.05*i),tip,.95)
		Kit.glow(b,m+tip*Vector3(2.4,-tall*.14,.44),Vector3(4.4,1.1,.06),Color("f0b63e"),tip*Basis(Vector3.BACK,.12),.95)
		Kit.glow(b,m+tip*Vector3(2.2,-tall*.14+.9,.44),Vector3(2.2,.8,.06),Color("20262e"),tip*Basis(Vector3.BACK,.12),.95)
		for x in [1.,3.8]:Kit.glow(b,m+tip*Vector3(x,-tall*.14-.6+.12*x,.5),Vector3(.8,.8,.05),Color("16181c"),tip,.9)
	else:
		on.call(0.,0.,15.8,tall,Color("16304a"))
		Kit.words(b,["ANGLE 47","LAP 2-3","SCORE 9840"][k%3],m+tip*Vector3(0.,tall*.2,.42),1.7,Color("ffd66a"),tip,.95)
		for i in 9:Kit.glow(b,m+tip*Vector3(-6.4+i*1.6,-tall*.42+(.5+.5*absf(sin(i*1.7)))*tall*.2,.42),Vector3(1.,(.5+.5*absf(sin(i*1.7)))*tall*.4,.05),SEATS[i%4].lerp(Color.WHITE,.2),tip,.95)
	b.box(m-Vector3.UP*(tall*.5+1.),Vector3(16.6,1.1,.5),Color("15181d"),tip)
	Kit.words(b,"IRONBOWL LIVE",m-Vector3.UP*(tall*.5+1.)+tip.z*.3,.8,Color("ff6a4a"),tip,.95)
	c.light(o+Vector3(0.,4.,6.),Color(.6,.8,1.))

static func flame(c,p:Vector3):
	var b=c.at(Vector2(p.x,p.z))
	b.box(p+Vector3.UP*.4,Vector3(1.,.8,1.),Kit.DARK)
	Kit.glow(b,p+Vector3.UP*1.2,Vector3(.6,1.,.6),Color("ff7a2c"),Basis(Vector3.UP,.5),.9)
	Kit.glow(b,p+Vector3.UP*2.,Vector3(.36,1.,.36),Color("ffc84a"),Basis(Vector3.UP,1.),.95)
	c.light(p+Vector3.UP*2.4,Color(1.,.55,.22))

# Takım alanı: tır, tente, sökülmüş araba, lastikler.
static func paddock(c,q:Rect2,k:int):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var m=Kit.MAKERS[(k*3+1)%7]
	Kit.truck(b,o+Vector3(0.,0.,-3.),Basis(Vector3.UP,PI*float(k%2)),m[1],m[1],m)
	for i in 2:
		var p=o+Vector3(-3.6+i*7.,0.,2.2)
		Kit.tent(b,p,Basis.IDENTITY,Vector3(5.6,2.4,4.6),m[1] if i==0 else m[2])
		Kit.car(b,p+Vector3(0.,.1,.3),Basis(Vector3.UP,.1),Kit.COATS[rng.randi()%9],rng)
	for i in 4:
		var p=o+Vector3(-.4+(i%2)*.9,0.,1.6+int(i/2.)*.9)
		b.rod(p,p+Vector3.UP*(.6+.3*(i%3)),.4,Color("1c1c1f"),8)

# Orta alan gösterisi: dev lastikli kamyon, rampa, ezik arabalar ya da şişme kemer.
static func show(c,q:Rect2,k:int):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	if k%2==0:
		for i in 3:
			b.box(o+Vector3(-3.+i*2.3,.42,2.4),Vector3(2.,.8,4.2),Kit.COATS[(k+i*2)%9])
			b.box(o+Vector3(-3.+i*2.3,.9,2.4),Vector3(1.6,.3,2.2),Kit.DARK,Basis(Vector3.BACK,.1))
		var t=Basis(Vector3.UP,.25)
		var p=o+Vector3(0.,0.,-1.8)
		var col=[Color("3fae4a"),Color("8a4fd0"),Color("e0602c")][(k/2)%3]
		for x in [-1.9,1.9]:
			for s in [-1.,1.]:
				b.rod(p+t*Vector3(x,1.25,s*1.1),p+t*Vector3(x,1.25,s*2.),1.25,Color("1c1c1f"),12)
				b.rod(p+t*Vector3(x,1.25,s*2.),p+t*Vector3(x,1.25,s*2.05),.6,Color("d8d4c8"),8)
		b.box(p+t*Vector3(0.,2.,0.),Vector3(4.,.4,1.4),Kit.DARK,t)
		b.box(p+t*Vector3(0.,2.8,0.),Vector3(5.4,1.,2.2),col,t)
		b.box(p+t*Vector3(.3,3.7,0.),Vector3(1.9,1.,2.),Kit.DARK,t)
		b.box(p+t*Vector3(.3,4.25,0.),Vector3(1.8,.12,2.),col,t)
		for i in 3:b.box(p+t*Vector3(1.4-i*.5,2.9,1.12),Vector3(1.1,.3,.04),Color("ffd66a"),t*Basis(Vector3.BACK,.6))
	else:
		# Şişme kemer ve kürsü.
		for i in 9:
			var a=PI*i/9.
			var e=PI*(i+1)/9.
			b.rod(o+Vector3(-cos(a)*5.4,sin(a)*4.4,-2.),o+Vector3(-cos(e)*5.4,sin(e)*4.4,-2.),.7,SEATS[k%4] if i%2==0 else Color("f0ece0"),9)
		for i in 3:
			b.box(o+Vector3((i-1)*2.2,[.35,.6,.25][i],1.6),Vector3(2.,[.7,1.2,.5][i],1.6),Color("e8e4da"))
			Kit.words(b,["2","1","3"][i],o+Vector3((i-1)*2.2,[.35,.6,.25][i],2.42),.5,Color("d8432f"))
			c.person(o+Vector3((i-1)*2.2,[.7,1.2,.5][i],1.6),Basis.IDENTITY)
		b.box(o+Vector3(0.,2.,-.2),Vector3(8.,2.6,.2),Color("20262e"))
		Kit.words(b,"WINNERS",o+Vector3(0.,2.2,-.08),1.2,Color("ffd66a"),Basis.IDENTITY,.8)
	c.light(o+Vector3(0.,3.,3.),Color(1.,.9,.75))
