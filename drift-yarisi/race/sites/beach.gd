extends RefCounted
# Plaj kenti: pastel basamaklı oteller, ahşap gezi yolu, şemsiyeli kumsal, cankurtaran kuleleri,
# iskele gazinosu, kaykay havuzu, dondurma arabaları, palmiyeler.
const Kit=preload("res://world/kit.gd")
const L=preload("res://world/land.gd")
const Island=preload("res://race/sites/island.gd")
const Marina=preload("res://race/sites/marina.gd")
const PASTEL:=[Color("f2a9a0"),Color("9fd0c4"),Color("f3d79a"),Color("b8b4dc"),Color("f0c0c8"),Color("a8cfe0")]
const SHADE:=[Color("e8613a"),Color("2fa6a8"),Color("f3c04a"),Color("e0588a"),Color("f3efe4"),Color("4f7fc0")]
const NEON:=[Color("ff5fa8"),Color("4fd8e8"),Color("ffb84a")]
const WOOD:=Color("b58a5c")

static func build(c):
	var rng=c.rng
	var track=c.track
	pier(c)
	sand(c)
	c.beside([19.,13.],14,2.6,func(q,room,k):
		if room<7. or track.shore(q.get_center())<34.:return false
		hotel(c,q,minf(room,rng.randf_range(12.,17.)),k)
		return true,.3)
	c.beside([16.,13.],3,2.4,func(q,room,k):
		if track.shore(q.get_center())<30. or room<3.:return false
		if k==1:Marina.pool(c,q)
		else:bowl(c,q)
		return true,.65)
	c.beside([10.,8.],10,2.4,func(q,room,k):
		if room<4. or track.shore(q.get_center())<20.:return false
		if k%3==0:scoops(c,q)
		else:surf(c,q,k)
		return true,.1)
	c.pack([[19.,13.],[14.,11.]],3.,2.,.6,func(q,room):
		if room<6.4 or track.shore(q.get_center())<34. or track.beyond(q.get_center())>34.:return false
		hotel(c,q,minf(room,rng.randf_range(8.,18.)),rng.randi()%12)
		return true)
	c.pack([[12.,6.]],2.6,3.,.35,func(q,_room):
		if track.shore(q.get_center())<30. or track.beyond(q.get_center())>16.:return false
		var b=c.at(q.get_center())
		for i in 4:Kit.car(b,L.xyz(q.position+Vector2(1.6+i*2.9,3.)),Basis(Vector3.UP,PI*.5),[Color("e8613a"),Color("9fd0c4"),Color("f3d79a"),Color("f3efe4"),Color("4f7fc0")][rng.randi()%5],rng)
		return true,99.,false)
	# Yol boyunca dizili palmiyeler.
	var kinds=[]
	for i in 3:kinds.append([c.mesh_of(func(b,d):Island.palm(b,d,[6.6,5.6,7.4][i],[Color("5f9440"),Color("6fa046"),Color("57883c")][i]),i+700),[],true])
	c.along_road(9.,1.7,func(p,_out,i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,1.) or not c.clear_of(q,6.6):return
		kinds[i%3][1].append(Transform3D(Basis(Vector3.UP,i*1.7),p-Vector3.UP*.1))
		c.busy.append([q,.9]),true)
	c.plant(kinds)
	Island.palms(c,.55)
	# Oteller arasında havuz başları, şemsiye kümeleri.
	c.pack([[11.,8.]],2.4,1.6,.7,func(q,_room):
		if track.beyond(q.get_center())>24. or track.shore(q.get_center())<27.:return false
		var b=c.at(q.get_center())
		for k in 5:parasol(b,L.xyz(q.position+Vector2(1.7+(k%3)*3.7,2.+int(k/3.)*3.8+.6*(k%2)),.05),rng)
		for k in 3:c.person(L.xyz(q.position+Vector2(3.4+k*2.8,7.2)),Basis.IDENTITY)
		return true,99.,false)
	c.lamps(27.,1.3,5.2,Color(1.,.82,.6))
	c.sponsors(110.,1.5,true)

# Kumsal: şemsiyeler, havlular, voleybol, cankurtaran kuleleri; önünde ahşap yol.
static func sand(c):
	var rng=c.rng
	var track=c.track
	var sea:float=c.data.sea
	var x=track.box.position.x-24.
	var i=0
	while x<track.box.end.x+24.:
		var walk=Vector2(x,sea+27.)
		if track.beyond(walk)>2.4 and c.empty(walk,.4):
			var b=c.at(walk)
			for k in 3:b.box(L.xyz(walk+Vector2(k-1.,0.),.12),Vector3(.94,.12,4.),WOOD*(1. if k%2==0 else .93))
			if i%3==0:b.box(L.xyz(walk+Vector2(0.,-2.),.6),Vector3(.12,1.,.12),Color("f3efe4"))
			b.box(L.xyz(walk+Vector2(0.,-2.),1.05),Vector3(3.,.08,.1),Color("f3efe4"))
			if i%9==4:Kit.bench(b,L.xyz(walk+Vector2(0.,1.4),.2),Basis(Vector3.UP,PI))
		x+=3.
		i+=1
	x=track.box.position.x-22.
	i=0
	while x<track.box.end.x+22.:
		if i%7==3:tower(c,Vector2(x,sea+13.),i)
		for r in 3:
			var p=Vector2(x+rng.randf_range(-1.2,1.2)+(r%2)*2.,sea+10.+r*4.7+rng.randf_range(-.6,.6))
			if track.beyond(p)<3. or not c.empty(p,1.3) or rng.randf()<.16:continue
			parasol(c.at(p),L.xyz(p,.05),rng)
			c.busy.append([p,1.5])
			if rng.randf()<.5:c.person(L.xyz(p+Vector2(1.5,.9)),Basis(Vector3.UP,rng.randf()*TAU))
		x+=5.2
		i+=1
	# Dalgaların köpüğünde yüzenler ve sörfçüler.
	for k in 16:
		var p=Vector2(lerpf(track.box.position.x,track.box.end.x,(k+.5)/16.),sea-rng.randf_range(3.,11.))
		var b=c.at(p)
		var o=Vector3(p.x,.05,p.y)
		if k%3==0:
			b.box(o,Vector3(2.2,.1,.6),SHADE[k%6],Basis(Vector3.UP,rng.randf()))
			b.box(o+Vector3.UP*.7,Vector3(.36,1.1,.3),Color("c98f68"))
			b.box(o+Vector3.UP*1.4,Vector3(.24,.26,.24),Color("8c5a3c"))
		else:
			b.rod(o-Vector3.UP*.1,o+Vector3.UP*.12,.5,SHADE[k%6],9)
			b.box(o+Vector3.UP*.3,Vector3(.36,.4,.3),Color("c98f68"))

static func parasol(b,o:Vector3,rng):
	var col=SHADE[rng.randi()%6]
	var tip=o+Vector3(.25,2.,-.15)
	b.rod(o,tip,.05,Color("f3efe4"),5)
	var n=8
	for i in n:
		var a=TAU*i/n
		var e=TAU*(i+1)/n
		b.tri(tip+Vector3.UP*.45,tip+Vector3(cos(a)*1.45,-.1,sin(a)*1.45),tip+Vector3(cos(e)*1.45,-.1,sin(e)*1.45),col if i%2==0 else Color("f6f1e6"))
	var towel=SHADE[rng.randi()%6]
	b.box(o+Vector3(1.5,.03,.3),Vector3(.8,.05,1.8),towel)
	b.box(o+Vector3(1.5,.06,.3),Vector3(.8,.03,.3),Color("f6f1e6"))
	if rng.randf()<.5:
		b.box(o+Vector3(-1.3,.3,.3),Vector3(.7,.12,1.3),Color("f6f1e6"))
		b.box(o+Vector3(-1.3,.55,-.5),Vector3(.7,.12,.7),Color("f6f1e6"),Basis(Vector3.RIGHT,.9))

static func tower(c,p:Vector2,k:int):
	if c.track.beyond(p)<4. or not c.empty(p,2.2):return
	var b=c.at(p)
	var o=L.xyz(p)
	var col=PASTEL[k%6]
	for x in [-1.,1.]:
		for z in [-1.,1.]:b.rod(o+Vector3(x*1.2,-.3,z*1.),o+Vector3(x*.9,1.9,z*.8),.1,Color("f3efe4"),5)
	b.box(o+Vector3.UP*1.95,Vector3(3.2,.16,2.8),WOOD)
	b.box(o+Vector3.UP*2.9,Vector3(2.1,1.8,1.7),col)
	b.box(o+Vector3(0.,3.1,.86),Vector3(1.4,.8,.06),Color("2c3640"))
	b.box(o+Vector3.UP*3.95,Vector3(2.9,.2,2.6),SHADE[k%6],Basis(Vector3.RIGHT,.08))
	b.box(o+Vector3(0.,2.3,.88),Vector3(2.1,.3,.06),SHADE[(k+1)%6])
	for i in 5:b.box(o+Vector3(0.,.2+.4*i,2.3-.2*i),Vector3(1.,.08,.3),WOOD)
	b.rod(o+Vector3(1.4,2.,-1.),o+Vector3(1.4,5.6,-1.),.05,Color("d9dcde"),4)
	b.box(o+Vector3(1.9,5.2,-1.),Vector3(1.,.7,.05),Color("d8432f"))
	c.busy.append([p,2.6])

# İskele: denize uzanan tahta yol, ucunda kubbeli gazino.
static func pier(c):
	var track=c.track
	var sea:float=c.data.sea
	var x=lerpf(track.box.position.x,track.box.end.x,.68)
	var b=c.at(Vector2(x,sea-12.))
	for i in 28:
		var z=sea+20.-i*1.5
		b.box(Vector3(x,2.,z),Vector3(6.,.24,1.42),WOOD*(1. if i%2==0 else .93))
		if i%3==0:
			for s in [-1.,1.]:
				b.rod(Vector3(x+s*2.6,-2.,z),Vector3(x+s*2.6,3.,z),.16,Color("8a6846"),6)
				if i%6==0:Kit.glow(b,Vector3(x+s*2.6,3.3,z),Vector3(.36,.44,.36),Color("ffe0a0"),Basis.IDENTITY,.8)
	for s in [-1.,1.]:b.box(Vector3(x+s*2.9,2.9,sea-.5),Vector3(.1,.1,41.),Color("f3efe4"))
	var o=Vector3(x,2.,sea-27.)
	b.box(o,Vector3(20.,.4,13.),WOOD*.95)
	for i in 5:
		for z in [-1.,1.]:b.rod(o+Vector3(-9.+i*4.5,-4.,z*5.6),o+Vector3(-9.+i*4.5,0.,z*5.6),.24,Color("8a6846"),6)
	b.box(o+Vector3.UP*2.,Vector3(15.,3.8,8.),PASTEL[1])
	for i in 6:Kit.glow(b,o+Vector3(-6.2+i*2.5,1.9,4.04),Vector3(1.5,2.1,.08),Color("ffe6b0"),Basis.IDENTITY,.5)
	b.box(o+Vector3.UP*4.1,Vector3(16.4,.5,9.4),Color("f3efe4"))
	b.rod(o+Vector3.UP*4.3,o+Vector3.UP*6.2,3.6,PASTEL[0],14)
	b.rod(o+Vector3.UP*6.2,o+Vector3.UP*8.6,3.9,Color("f3efe4"),14,.6)
	for s in [-1.,1.]:
		b.rod(o+Vector3(s*6.4,4.3,2.4),o+Vector3(s*6.4,7.,2.4),1.2,PASTEL[2],10)
		b.rod(o+Vector3(s*6.4,7.,2.4),o+Vector3(s*6.4,8.8,2.4),1.5,SHADE[1],10,.1)
	Kit.words(b,"PALMERA",o+Vector3(0.,5.1,4.4),1.1,NEON[0],Basis.IDENTITY,.9)
	c.light(o+Vector3(0.,4.,8.),Color(1.,.8,.6))
	c.busy.append([Vector2(x,sea+20.),4.])

# Basamaklı, yatay şeritli otel; ortasında dikey ışıklı tabela.
static func hotel(c,q:Rect2,high:float,k:int):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=c.pad(q)-Vector3.UP*.3
	var w=q.size.x-3.
	var d=q.size.y-4.
	var col=PASTEL[k%6]
	var trim=Color("fbf5ea")
	var floors=maxi(2,int((high-1.8)/2.9))
	var neon=NEON[k%3]
	b.box(o+Vector3(0.,-.8,.6),Vector3(w+1.6,2.2,d+2.4),Color("d8cfbd"))
	for f in floors:
		var s=1. if f<floors-1 or floors<3 else .62
		var y=.3+f*2.9
		b.box(o+Vector3(0.,y+1.45,0.),Vector3(w*s-1.6,2.9,d),col)
		# Yuvarlatılmış köşeler.
		for e in [-1.,1.]:b.rod(o+Vector3(e*(w*s*.5-1.),y,d*.5-1.),o+Vector3(e*(w*s*.5-1.),y+2.9,d*.5-1.),1.,col*.97,10)
		for e in [-1.,1.]:b.box(o+Vector3(e*(w*s*.5-.45),y+1.45,-.5),Vector3(.9,2.9,d-1.),col*.94)
		b.box(o+Vector3(0.,y+2.75,.35),Vector3(w*s+.5,.2,d+.5),trim)
		var n=maxi(3,int(w*s/2.6))
		for i in n:
			var x=-w*s*.5+w*s*(i+.5)/n
			if absf(x)<1.3 and f>0:continue
			if f==0:
				b.box(o+Vector3(x,y+1.2,d*.5+.04),Vector3(w*s/n-.4,2.1,.08),Color("2f4a58"))
				Kit.glow(b,o+Vector3(x,y+1.,d*.5+.1),Vector3(w*s/n-.8,1.4,.06),Color("ffe2a8"),Basis.IDENTITY,.35)
			else:
				b.box(o+Vector3(x,y+1.5,d*.5+.04),Vector3(1.5,1.3,.08),Color("2f4a58"))
				if rng.randf()<.55:Kit.glow(b,o+Vector3(x,y+1.5,d*.5+.09),Vector3(1.2,1.,.05),Color("ffd890"),Basis.IDENTITY,.3)
				# Pencerenin üstünde kaş.
				b.box(o+Vector3(x,y+2.3,d*.5+.4),Vector3(1.8,.12,.8),trim)
	var top=.3+floors*2.9
	# Ön yüzün ortasında yükselen kanat ve ad.
	b.box(o+Vector3(0.,top*.5+.7,d*.5+.35),Vector3(2.,top+1.8,.9),trim)
	for s in [-1.,1.]:Kit.glow(b,o+Vector3(s*.96,top*.5+1.1,d*.5+.84),Vector3(.12,top+.6,.1),neon,Basis.IDENTITY,.8)
	var name_=["TIDE","CORAL","SOLEA","PLAYA","OCEAN","BREEZE"][k%6]
	for i in name_.length():
		if 1.9+i*1.05>top-.6:break
		Kit.words(b,name_[i],o+Vector3(0.,top+.5-i*1.05,d*.5+.86),.84,neon,Basis.IDENTITY,.9)
	# Saçaklı giriş, tenteli masalar.
	b.box(o+Vector3(0.,2.9,d*.5+1.3),Vector3(w*.8,.18,2.),SHADE[k%6])
	Kit.glow(b,o+Vector3(0.,2.8,d*.5+2.3),Vector3(w*.8,.1,.08),neon,Basis.IDENTITY,.8)
	if k%2==0:
		b.box(o+Vector3(0.,top+.5,-d*.2),Vector3(w*.3,1.,d*.4),trim*.94)
		for i in 3:b.rod(o+Vector3(-w*.3+i*w*.3,top,-d*.1),o+Vector3(-w*.3+i*w*.3,top+1.9,-d*.1),.04,trim,4)
	c.light(o+Vector3(0.,2.6,d*.5+4.),Color(1.,.72,.62) if k%3==0 else Color(.7,.92,1.))

# Kaykay havuzu: beton çanak, rampalar.
static func bowl(c,q:Rect2):
	var b=c.at(q.get_center())
	var o=c.pad(q)-Vector3.UP*.1
	b.box(o-Vector3.UP*1.4,Vector3(q.size.x-.6,3.,q.size.y-.6),Color("c9c6bd"))
	o.y+=.14
	for r in 5:
		b.rod(o+Vector3(-2.6,.02*r,0.),o+Vector3(-2.6,.03+.02*r,0.),4.4-.75*r,Color("b7c3c6")*(1.-.09*r),16)
		b.rod(o+Vector3(1.6,.02*r,1.4),o+Vector3(1.6,.03+.02*r,1.4),3.2-.6*r,Color("b7c3c6")*(1.-.09*r),16)
	for i in 22:
		var a=TAU*i/22.
		b.box(o+Vector3(-2.6+cos(a)*4.5,.12,sin(a)*4.5),Vector3(.3,.16,1.3),SHADE[1],Basis(Vector3.UP,-a))
	for i in 6:b.quad(o+Vector3(4.6,.05,-4.+i*.7),o+Vector3(4.6,.05,-3.3+i*.7),o+Vector3(6.8,1.8,-3.3+i*.7),o+Vector3(6.8,1.8,-4.+i*.7),SHADE[(i/2)%6])
	b.box(o+Vector3(6.9,.9,-1.9),Vector3(.3,1.8,4.2),Color("a9a59c"))
	for i in 7:c.person(o+Vector3(-6.+i*1.9,.05,5.),Basis(Vector3.UP,PI))

static func scoops(c,q:Rect2):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	for x in [-1.8,1.6]:
		for s in [-1.,1.]:b.rod(o+Vector3(x,.4,s*.95),o+Vector3(x,.4,s*1.15),.42,Kit.DARK,8)
	b.box(o+Vector3.UP*1.5,Vector3(5.4,2.,2.2),Color("f6f1e6"))
	b.box(o+Vector3.UP*.85,Vector3(5.46,.5,2.26),Color("f0a0b8"))
	b.box(o+Vector3(2.9,1.1,0.),Vector3(1.1,1.2,2.1),Color("f0a0b8"))
	b.box(o+Vector3(2.75,1.95,0.),Vector3(.5,.8,1.9),Color("2c3640"))
	b.box(o+Vector3(-.4,1.75,1.12),Vector3(2.6,.9,.08),Color("2c3640"))
	for i in 5:b.box(o+Vector3(-1.5+i*.55,2.4,1.5),Vector3(.55,.08,.9),[Color("f0a0b8"),Color("f6f1e6")][i%2],Basis(Vector3.RIGHT,.35))
	# Damda külahta dondurma.
	b.rod(o+Vector3(-1.4,2.5,0.),o+Vector3(-1.4,3.8,0.),.06,Color("d9a45c"),8,.52)
	for i in 3:b.rod(o+Vector3(-1.4,3.7+.42*i,0.),o+Vector3(-1.4,4.2+.42*i,0.),.62-.14*i,[Color("f0a0b8"),Color("f6e6c0"),Color("9fd0c4")][i],9,.42-.12*i)
	for i in 4:c.person(o+Vector3(-1.6+i*.9,0.,2.6+.3*(i%2)),Basis.IDENTITY)

# Sörf dükkânı: tahta kulübe, dizili tahtalar, asılı hamak.
static func surf(c,q:Rect2,k:int):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=c.pad(q)-Vector3.UP*.2
	b.box(o+Vector3(-.4,.1,0.),Vector3(8.6,.5,6.2),WOOD)
	b.box(o+Vector3(-1.4,1.7,-.8),Vector3(5.2,2.9,3.6),PASTEL[(k+3)%6])
	b.box(o+Vector3(-1.4,1.8,1.02),Vector3(3.,1.5,.08),Color("2c3640"))
	b.box(o+Vector3(-1.4,1.05,1.2),Vector3(3.2,.14,.6),WOOD)
	for s in [-1.,1.]:b.quad(o+Vector3(-4.4,3.1,-.8+s*2.5),o+Vector3(-4.4,4.3,-.8),o+Vector3(1.6,4.3,-.8),o+Vector3(1.6,3.1,-.8+s*2.5),Color("c9a262")*(1. if s>0. else .88))
	Kit.words(b,"SURF",o+Vector3(-1.4,2.95,1.1),.7,Color("f6f1e6"),Basis.IDENTITY,.7)
	for i in 6:
		var p=o+Vector3(2.2+(i%3)*.75,.3,-1.4+int(i/3.)*2.2)
		var col=SHADE[(i+k)%6]
		b.box(p+Vector3.UP*1.2,Vector3(.52,1.9,.12),col,Basis(Vector3.RIGHT,-.16))
		b.box(p+Vector3(0.,2.3,-.18),Vector3(.32,.4,.11),col,Basis(Vector3.RIGHT,-.16))
		b.box(p+Vector3(0.,1.2,.08),Vector3(.1,1.9,.04),Color("f6f1e6"),Basis(Vector3.RIGHT,-.16))
	for i in 2+rng.randi()%2:c.person(o+Vector3(-2.6+i*1.4,.34,2.3),Basis.IDENTITY)
