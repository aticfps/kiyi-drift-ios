extends RefCounted
# Film stüdyosu: arkasından payandalı dekor cepheler, yeşil perde, dev kamera, film makarası, klaket,
# uçan daire, maket şehirde dev yaratık, kayan karavanlar, ışık askıları.
const Kit=preload("res://world/kit.gd")
const L=preload("res://world/land.gd")
const Balloons=preload("res://race/sites/balloons.gd")
const DARK:=Color("2a2b32")
const STEEL:=Color("8f959c")
const WOOD:=Color("b08a58")
const CREAM:=Color("f2ead8")
const CHROMA:=Color("2fc04a")
const RED:=Color("d03a34")
const GOLD:=Color("e8b83a")

static func build(c):
	var track=c.track
	c.beside([24.,11.],5,2.6,func(q,room,k):
		if room<8.:return false
		street(c,q,minf(room,14.),k)
		return true,.12,61)
	c.beside([20.,13.],2,2.6,func(q,room,k):
		if room<9.:return false
		monster(c,q,minf(room,15.),k)
		return true,.35,61)
	c.beside([18.,12.],2,2.6,func(q,room,k):
		if room<7.:return false
		green(c,q,minf(room,11.),k)
		return true,.6,61)
	c.beside([14.,12.],2,2.6,func(q,room,k):
		if room<8.:return false
		camera(c,q,minf(room,13.),k)
		return true,.8,61)
	c.beside([14.,12.],2,2.6,func(q,room,k):
		if room<7.:return false
		saucer(c,q,minf(room,10.),k)
		return true,.48,61)
	c.beside([13.,9.],2,2.6,func(q,room,k):
		if room<8.:return false
		slate(c,q,minf(room,12.),k)
		return true,.05,61)
	var n=[0]
	c.pack([[24.,18.],[22.,11.],[13.,9.],[9.,8.]],2.8,2.8,.24,func(q,room):
		if room<3. or track.beyond(q.get_center())>35.:return false
		n[0]+=1
		var k=n[0]
		if q.size.y>17.:
			if room>9. and k%2==0:hall(c,q,minf(room,14.),k)
			else:return false
		elif q.size.x>20.:
			if room<8. or k%2==0:return false
			street(c,q,minf(room,12.),k)
		elif q.size.x>12.:
			match k%3:
				0:trailer(c,q,k)
				1:
					if room<6.:return false
					reels(c,q,minf(room,8.),k)
				_:crew(c,q,k)
		elif k%2==0:props(c,q,k)
		else:lights(c,q,minf(room,7.),k)
		return true)
	c.along_road(20.,1.4,func(p,out,_i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,.7):return
		# Ayaklı film ışığı, yola dönük.
		var b=c.at(q)
		var t=Basis(Vector3.UP.cross(out),Vector3.UP,out)
		for i in 3:
			var a=TAU*i/3.
			b.rod(p+Vector3(cos(a),0.,sin(a))*.9,p+Vector3.UP*1.4,.06,DARK,4)
		b.rod(p+Vector3.UP*1.2,p+Vector3.UP*4.4,.08,STEEL,5)
		b.rod(p+Vector3.UP*4.5+out*.5,p+Vector3.UP*4.2-out*.4,.5,DARK,10,.7)
		Kit.glow(b,p+Vector3.UP*4.17-out*.46,Vector3(.9,.9,.1),Color("fff2d0"),t*Basis(Vector3.RIGHT,.3),1.2)
		for s in [-1.,1.]:b.box(p+t*Vector3(s*.8,4.2,-.6),Vector3(.1,.9,.7),DARK,t*Basis(Vector3.UP,s*.5))
		c.light(p+Vector3.UP*3.8-out*1.4,Color(1.2,1.1,.9))
		c.busy.append([q,1.3]))
	c.along_road(9.,2.1,func(p,out,i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,1.3):return
		var b=c.at(q)
		var t=Basis(Vector3.UP.cross(out),Vector3.UP,out)
		match i%5:
			0:
				for k in 3:chair(b,p+t*Vector3(k*1.2-1.2,0.,.2),Basis(t.x,Vector3.UP,-out),i+k)
			1:
				for k in 3:c.person(p+t*Vector3(k*.9-.9,0.,.2*(k%2)),Basis(t.x,Vector3.UP,-out))
			2:
				small(b,p,Basis(t.x,Vector3.UP,-out))
				c.person(p+out*.9,Basis(t.x,Vector3.UP,-out))
			3:
				for k in 2:b.box(p+t*Vector3(k*1.3-.6,.5,0.),Vector3(1.1,1.,.9),DARK,t)
				for k in 2:
					b.box(p+t*Vector3(k*1.3-.6,1.02,0.),Vector3(1.2,.08,1.),STEEL,t)
					Kit.words(b,["CAM","GRIP"][k],p+t*Vector3(k*1.3-.6,1.08,0.),.3,CREAM,Basis(Vector3.RIGHT,-PI*.5))
			_:
				# Tahta palmiye dekoru, arkadan payandalı.
				b.rod(p,p+t*Vector3(.3,3.2,0.),.14,WOOD,6)
				for k in 5:b.box(p+t*Vector3(.3+cos(k*.75+.1)*.8,3.2+sin(k*.75+.1)*.4,0.),Vector3(1.4,.34,.08),CHROMA*.8,t*Basis(Vector3.BACK,k*.75+.1))
				b.rod(p+t*Vector3(.1,1.6,0.),p+out*1.1,.06,WOOD,4)
		c.busy.append([q,1.6]))
	c.sponsors(110.,1.7,true)

static func chair(b,p:Vector3,t:Basis,k:int):
	var col=[DARK,RED,Color("2a5a9a")][k%3]
	for s in [-1.,1.]:
		b.rod(p+t*Vector3(s*.36,0.,-.3),p+t*Vector3(s*.36,.8,.3),.04,WOOD,4)
		b.rod(p+t*Vector3(s*.36,0.,.3),p+t*Vector3(s*.36,.8,-.3),.04,WOOD,4)
		b.rod(p+t*Vector3(s*.36,.8,-.3),p+t*Vector3(s*.36,1.5,-.36),.04,WOOD,4)
	b.box(p+t*Vector3(0.,.8,0.),Vector3(.76,.08,.62),col,t)
	b.box(p+t*Vector3(0.,1.36,-.36),Vector3(.8,.34,.06),col,t)

static func small(b,p:Vector3,t:Basis):
	for i in 3:
		var a=TAU*i/3.+.5
		b.rod(p+Vector3(cos(a),0.,sin(a))*.6,p+Vector3.UP*1.3,.05,DARK,4)
	b.box(p+t*Vector3(0.,1.6,0.),Vector3(.5,.6,1.),DARK,t)
	b.rod(p+t*Vector3(0.,1.6,.5),p+t*Vector3(0.,1.6,.9),.2,STEEL,8)
	for z in [-.3,.3]:b.rod(p+t*Vector3(-.12,2.1,z),p+t*Vector3(.12,2.1,z),.32,DARK,10)

# Dekor sokağı: yalnız cephe; arkada tahta payandalar.
static func street(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var w=(q.size.x-1.6)/4.
	var t=Basis(Vector3.RIGHT,-.16)
	b.box(o+Vector3(0.,.12,1.4),Vector3(q.size.x-1.,.24,6.),WOOD*.9)
	for i in 4:
		var h=(high-1.)*[.7,.95,.62,.84][(i+k)%4]
		var p=o+Vector3(-q.size.x*.5+.8+w*(i+.5),0.,-1.6)
		var kind=(i+k)%4
		var col=[Color("c86a4a"),Color("6a7a94"),Color("e0b05a"),Color("7aa88a")][kind]
		b.box(p+t*Vector3(0.,h*.5,0.),Vector3(w-.1,h,.4),col,t)
		match kind:
			0:
				# Kasaba salonu.
				b.box(p+t*Vector3(0.,h*.88,.24),Vector3(w-.6,h*.18,.1),CREAM,t)
				Kit.words(b,"SALOON",p+t*Vector3(0.,h*.88,.32),minf(h*.12,w*.17),RED,t)
				for y in int(h/.6):b.box(p+t*Vector3(0.,y*.6+.3,.21),Vector3(w-.1,.05,.04),col*.8,t)
				b.box(p+t*Vector3(0.,h*.42,1.),Vector3(w,.16,1.8),WOOD,t)
				for s in [-1.,1.]:
					b.rod(p+Vector3(s*(w*.5-.3),0.,1.8),p+t*Vector3(s*(w*.5-.3),h*.42,1.8),.1,WOOD,5)
					b.box(p+t*Vector3(s*.5,1.3,.26),Vector3(.9,1.3,.1),WOOD*.7,t)
			1:
				# Büyük şehir binası.
				for y in 5:
					for x in 3:Kit.glow(b,p+t*Vector3((x-1)*w*.28,h*(.24+.155*y),.22),Vector3(w*.17,h*.09,.06),[Color("ffd890"),Color("8ab0c8")][(x+y+k)%2],t,.6)
				b.box(p+t*Vector3(0.,h,.1),Vector3(w+.3,.4,.8),CREAM,t)
				b.box(p+t*Vector3(0.,.9,.24),Vector3(1.6,1.8,.1),DARK,t)
			2:
				# Eski tapınak.
				for x in 4:b.rod(p+t*Vector3((x-1.5)*w*.26,.3,.5),p+t*Vector3((x-1.5)*w*.26,h*.72,.5),.28,CREAM,8)
				b.box(p+t*Vector3(0.,h*.76,.4),Vector3(w,.5,1.2),CREAM,t)
				b.tri(p+t*Vector3(-w*.5,h*.8,.9),p+t*Vector3(w*.5,h*.8,.9),p+t*Vector3(0.,h*1.1,.9),CREAM*.95)
				b.tri(p+t*Vector3(w*.5,h*.8,.2),p+t*Vector3(-w*.5,h*.8,.2),p+t*Vector3(0.,h*1.1,.2),CREAM*.7)
			_:
				# Şato burcu.
				for x in 5:
					if x%2==0:b.box(p+t*Vector3((x-2)*w*.2,h+.3,0.),Vector3(w*.2,.7,.5),col,t)
				for x in [-1.,1.]:Kit.glow(b,p+t*Vector3(x*w*.24,h*.62,.22),Vector3(.5,1.4,.06),Color("ffcf7a"),t,.6)
				b.box(p+t*Vector3(0.,1.3,.24),Vector3(2.,2.6,.12),WOOD*.6,t)
				for y in 8:b.box(p+t*Vector3((y%3-1)*w*.3,h*(.2+.09*y),.22),Vector3(.8,.3,.05),col*.86,t)
		# Payandalar.
		for s in [-1.,1.]:
			b.rod(p+t*Vector3(s*w*.3,h*.8,-.2),p+Vector3(s*w*.3,0.,-2.6),.1,WOOD,4)
			b.rod(p+t*Vector3(s*w*.3,h*.3,-.2),p+Vector3(s*w*.3,.4,-1.8),.08,WOOD,4)
	small(b,o+Vector3(2.,.24,3.8),Basis(Vector3.UP,PI))
	for i in 3:c.person(o+Vector3(-5.+i*3.,.24,2.+.6*(i%2)),Basis.IDENTITY)
	c.light(o+Vector3(-5.,4.,3.6),Color(1.,.9,.7)*1.1)
	c.light(o+Vector3(5.,4.,3.6),Color(1.,.9,.7)*1.1)

# Yeşil perde: önünde rüzgâr makinesi, askıda uçan kahraman.
static func green(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var w=q.size.x-3.
	var h=high-2.
	var pts=[Vector2(h,-4.4),Vector2(1.6,-3.6),Vector2(.5,-2.9),Vector2(.12,-1.8),Vector2(.1,3.4)]
	for i in 4:
		var a=pts[i]
		var e=pts[i+1]
		b.quad(o+Vector3(-w*.5,e.x,e.y),o+Vector3(w*.5,e.x,e.y),o+Vector3(w*.5,a.x,a.y),o+Vector3(-w*.5,a.x,a.y),CHROMA*(1.+.05*i))
		b.quad(o+Vector3(w*.5,e.x,e.y-.05),o+Vector3(-w*.5,e.x,e.y-.05),o+Vector3(-w*.5,a.x,a.y-.05),o+Vector3(w*.5,a.x,a.y-.05),CHROMA*.6)
	b.rod(o+Vector3(-w*.5-.3,h,-4.4),o+Vector3(w*.5+.3,h,-4.4),.14,STEEL,6)
	for s in [-1.,1.]:
		b.rod(o+Vector3(s*(w*.5+.2),0.,-4.4),o+Vector3(s*(w*.5+.2),h+.2,-4.4),.14,STEEL,6)
		b.rod(o+Vector3(s*(w*.5+.2),h*.8,-4.4),o+Vector3(s*(w*.5+.2),0.,-5.6),.1,STEEL,5)
	for x in 5:
		for y in 3:b.box(o+Vector3(-w*.4+x*w*.2,1.9+y*(h-2.4)/2.6,-3.52-.6*(y*(h-2.4)/2.6+.3)/(h-1.6)),Vector3(.4,.1,.06),CREAM,Basis(Vector3.BACK,.785))
	# Uçan kahraman, pelerinli, ince telde.
	var p=o+Vector3(-1.,h*.55,-1.)
	b.rod(p+Vector3(0.,0.,0.),o+Vector3(-1.,h,-4.2),.03,DARK,3)
	b.box(p,Vector3(1.4,.5,.5),Color("2a5ab0"),Basis(Vector3.BACK,.3))
	b.box(p+Vector3(1.,.36,0.),Vector3(.4,.4,.4),Color("e0b08c"))
	b.rod(p+Vector3(.6,.3,.3),p+Vector3(1.8,.8,.4),.12,Color("2a5ab0"),5)
	b.rod(p-Vector3(.6,.2,0.),p-Vector3(1.8,.5,0.),.16,RED,5)
	b.quad(p+Vector3(.5,.5,-.3),p+Vector3(.5,.5,.3),p+Vector3(-1.9,.2,.8),p+Vector3(-1.9,.3,-.8),RED)
	b.quad(p+Vector3(.5,.48,.3),p+Vector3(.5,.48,-.3),p+Vector3(-1.9,.28,-.8),p+Vector3(-1.9,.18,.8),RED*.7)
	# Rüzgâr makinesi.
	var f=o+Vector3(w*.36,1.8,1.6)
	b.rod(f-Vector3.UP*1.8,f,.16,DARK,6)
	b.rod(f+Vector3(.4,0.,0.),f-Vector3(.4,0.,0.),1.3,GOLD,16,-1.,false)
	for i in 4:b.box(f,Vector3(.12,2.3,.4),STEEL,Basis(Vector3.RIGHT,i*.785))
	small(b,o+Vector3(-3.4,0.,4.6),Basis(Vector3.UP,PI))
	for i in 3:c.person(o+Vector3(-1.4+i*1.8,0.,4.6),Basis(Vector3.UP,PI))
	c.light(o+Vector3(0.,4.,2.),Color(.9,1.2,.9)*1.2)

# Dev kamera: iki makara, uzun objektif, üç ayak.
static func camera(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var s=high/12.5
	var way=1. if k%2==0 else -1.
	var m=o+Vector3(0.,5.6,0.)*s
	for e in [[-3.4,2.6],[3.4,2.6],[0.,-3.6]]:b.rod(m+Vector3(e[0]*.2,-1.4,e[1]*.2)*s,o+Vector3(e[0],0.,e[1])*s,.3*s,WOOD,6)
	b.box(m-Vector3.UP*1.4*s,Vector3(3.,.5,2.4)*s,STEEL)
	b.box(m+Vector3(0.,.6,0.)*s,Vector3(5.4,3.4,2.6)*s,DARK)
	b.box(m+Vector3(0.,.6,1.34)*s,Vector3(4.8,2.8,.1)*s,DARK*1.5)
	Kit.words(b,"SILVERLOT",m+Vector3(0.,1.4,1.42)*s,.6*s,GOLD)
	Kit.glow(b,m+Vector3(-1.8*way,-.2,1.42)*s,Vector3(.5,.5,.1)*s,Color("ff4a3a"),Basis.IDENTITY,1.6)
	b.rod(m+Vector3(2.6*way,.8,0.)*s,m+Vector3(4.6*way,.8,0.)*s,1.*s,STEEL,14)
	b.rod(m+Vector3(4.6*way,.8,0.)*s,m+Vector3(5.8*way,.8,0.)*s,1.*s,DARK,14,1.5*s)
	b.rod(m+Vector3(5.7*way,.8,0.)*s,m+Vector3(5.84*way,.8,0.)*s,1.2*s,Color("6a9ac8"),14)
	for e in [[-1.6,2.3],[1.7,1.9]]:reel(b,m+Vector3(e[0]*way,2.4+e[1],0.)*s,e[1]*s,.8*s,Basis.IDENTITY)
	for i in 2:c.person(o+Vector3(-4.*way+i*1.2,0.,3.6),Basis.IDENTITY)
	c.light(o+Vector3(0.,4.,5.),Color(1.,.92,.76)*1.1)

static func reel(b,p:Vector3,r:float,w:float,t:Basis):
	for z in [-1.,1.]:
		b.rod(p+t.z*w*.5*z-t.z*.06,p+t.z*w*.5*z+t.z*.06,r,STEEL,18)
	b.rod(p-t.z*w*.45,p+t.z*w*.45,r*.86,DARK*.8,16)
	for i in 5:
		var a=TAU*i/5.+.3
		b.rod(p+t*Vector3(cos(a)*r*.58,sin(a)*r*.58,w*.5+.05),p+t*Vector3(cos(a)*r*.58,sin(a)*r*.58,w*.5+.1),r*.24,DARK,9)
	b.rod(p+t.z*(w*.5+.05),p+t.z*(w*.5+.16),r*.16,GOLD,8)

# Üst üste film makaraları, açılmış film şeridi.
static func reels(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var flat=Basis(Vector3.RIGHT,-PI*.5)
	for i in 3:reel(b,o+Vector3(-3.2+.2*(i%2),.5+i*1.,-.6),2.2-.2*i,.8,flat)
	reel(b,o+Vector3(2.4,2.4,-1.4),2.3,.8,Basis(Vector3.RIGHT,-.4))
	var had=o+Vector3(2.4,.3,0.)
	for i in 14:
		var u=(i+1)/14.
		var e=o+Vector3(2.4+3.*sin(u*5.)*(1.-u*.3)-u*5.,.12+.5*absf(sin(u*9.)),u*3.4)
		var x=Vector3(0.,0.,.6)
		b.quad(had-x,had+x,e+x,e-x,DARK) if e.x>had.x else b.quad(had+x,had-x,e-x,e+x,DARK)
		b.box(had.lerp(e,.5)+Vector3.UP*.05,Vector3(.36,.05,.6),Color("8ab0c8"),Basis(Vector3.UP,atan2(-(e.z-had.z),e.x-had.x)))
		had=e
	for i in 2:c.person(o+Vector3(-.6+i*1.2,0.,-2.6),Basis.IDENTITY)
	c.light(o+Vector3(0.,3.,3.),Color(1.,.92,.76)*.8)

# Dev klaket.
static func slate(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var s=high/11.
	var t=Basis(Vector3.RIGHT,-.4)
	var m=o+Vector3(0.,3.4,0.)*s
	b.box(m,Vector3(11.,6.,.6)*s,DARK,t)
	for i in 2:b.box(m+t*Vector3(0.,.9-i*1.9,.33)*s,Vector3(10.2,.08,.04)*s,CREAM,t)
	for i in 2:b.box(m+t*Vector3(-1.8+i*3.6,-1.9,.33)*s,Vector3(.08,1.8,.04)*s,CREAM,t)
	Kit.words(b,"SILVERLOT",m+t*Vector3(0.,1.9,.36)*s,1.2*s,CREAM,t)
	Kit.words(b,"DRIFT: THE MOVIE",m+t*Vector3(0.,0.,.36)*s,.68*s,GOLD,t)
	for i in 3:Kit.words(b,["7","APEX","24"][i],m+t*Vector3(-3.6+i*3.6,-2.,.36)*s,.9*s,CREAM,t)
	for j in 2:
		var u=t*Basis(Vector3.BACK,.3*j)
		var p=m+t*Vector3(-5.5,3.4+.1*j,0.)*s
		for i in 9:b.box(p+u*Vector3(.6+i*1.22,.5+.0*j,0.)*s,Vector3(1.24,1.,.6)*s,[CREAM,DARK][(i+j)%2],u)
	b.rod(m+t*Vector3(-5.4,3.7,-.4)*s,m+t*Vector3(-5.4,3.7,.4)*s,.4*s,GOLD,9)
	for x in [-3.6,3.6]:b.rod(m+t*Vector3(x,1.,-.3)*s,o+Vector3(x,0.,-3.4)*s,.2*s,WOOD,5)
	for i in 3:c.person(o+Vector3(-3.+i*2.6,0.,3.4*s),Basis.IDENTITY)
	c.light(o+Vector3(0.,4.,5.),Color(1.,.92,.76)*1.1)

# Uçan daire: eğik saplanmış, altından yeşil ışık, küçük uzaylılar.
static func saucer(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var s=high/9.4
	var t=Basis(Vector3.BACK,.2 if k%2==0 else -.2)*Basis(Vector3.RIGHT,.12)
	var m=o+Vector3.UP*3.2*s
	b.rod(o+Vector3.UP*.02,o+Vector3.UP*.1,5.4*s,Color("5a4a3a"),18)
	Balloons.lathe(b,m-t.y*1.4*s,[[0.,1.6*s],[.7*s,4.*s],[1.4*s,5.8*s],[1.7*s,5.8*s],[2.6*s,3.4*s],[3.*s,2.4*s]],22,func(i,r):return STEEL*(1.12 if (i+r)%2==0 else 1.),t)
	Balloons.lathe(b,m+t.y*1.5*s,[[0.,2.3*s],[1.*s,2.*s],[1.8*s,1.1*s],[2.1*s,.1]],14,func(i,_r):return Color("7ae0b0")*(1. if i%2==0 else .88),t)
	for i in 14:
		var a=TAU*i/14.
		Kit.glow(b,m+t*Vector3(cos(a)*5.75,.16,sin(a)*5.75)*s,Vector3(.5,.4,.5)*s,[Color("ff5a4a"),GOLD,Color("5af0a0")][i%3],t,1.4)
	for i in 3:
		var a=TAU*i/3.+.4
		b.rod(m+t*Vector3(cos(a)*3.,-1.,sin(a)*3.)*s,Vector3(m.x+cos(a)*4.,o.y,m.z+sin(a)*4.),.2*s,STEEL*.7,6)
	for i in 4:b.box(o+Vector3(0.,.3+.44*i,(5.6-.5*i))*s,Vector3(1.6,.14,.6)*s,STEEL)
	for i in 3:
		var p=o+Vector3(-3.+i*2.6,0.,6.*s-.2*i)
		b.rod(p,p+Vector3.UP*.9,.18,Color("5ac06a"),6)
		b.rod(p+Vector3.UP*.9,p+Vector3.UP*1.5,.3,Color("5ac06a"),8,.42)
		for e in [-.16,.16]:b.box(p+Vector3(e,1.26,.36),Vector3(.2,.26,.08),DARK,Basis(Vector3.BACK,e*2.))
	c.light(o+Vector3(0.,1.6,5.),Color(.5,1.2,.7)*1.4)

# Maket şehri ezen dev kertenkele.
static func monster(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var s=high/14.
	var hide_=Color("3f7a52") if k%2==0 else Color("6a4a8a")
	var belly=Color("c8c07a")
	b.box(o+Vector3.UP*.3,Vector3(q.size.x-1.6,.6,q.size.y-1.8),WOOD)
	b.box(o+Vector3.UP*.62,Vector3(q.size.x-2.,.06,q.size.y-2.2),Color("4a4d54"))
	for i in 12:
		var x=-8.+(i%6)*3.2
		var z=-3.6 if i<6 else 3.2
		if i>=6 and absf(x)<2.5:continue
		var h=1.6+1.5*((i*5+k)%4)*(1. if i<6 else .4)
		b.box(o+Vector3(x,.6+h*.5,z),Vector3(2.,h,1.8),[Color("a8a49a"),Color("8a6a5a"),Color("6a7a94"),Color("c0a878")][(i+k)%4])
		for y in int(h/.7):
			for u in 3:Kit.glow(b,o+Vector3(x-.6+u*.6,1.1+y*.7,z+.92),Vector3(.32,.34,.04),Color("ffd890"),Basis.IDENTITY,.7)
	var m=o+Vector3(0.,.6,-.2)
	for e in [-1.,1.]:
		b.rod(m+Vector3(e*1.5,0.,.6)*s,m+Vector3(e*1.3,3.4,0.)*s,1.*s,hide_,9,1.3*s)
		b.box(m+Vector3(e*1.6,.3,1.3)*s,Vector3(1.8,.6,2.4)*s,hide_)
		for i in 3:b.box(m+Vector3(e*1.6-.6+i*.6,.2,2.6)*s,Vector3(.3,.4,.5)*s,Color("f2ead8"))
	Balloons.lathe(b,m+Vector3.UP*2.4*s,[[0.,1.6*s],[1.6*s,2.5*s],[3.6*s,2.2*s],[5.4*s,1.4*s],[6.2*s,1.1*s]],14,func(i,_r):return hide_*(1. if i%2==0 else .9))
	for i in 5:b.box(m+Vector3(0.,3.+i*.95,(2.36-.0*i-.18*maxf(0.,i-1.)*1.1))*s,Vector3(2.4-.24*i,.8,.4)*s,belly*(1. if i%2==0 else .92),Basis(Vector3.RIGHT,-.12*i))
	var h=m+Vector3(0.,9.2,.8)*s
	b.box(h,Vector3(2.2,1.6,2.4)*s,hide_)
	b.box(h+Vector3(0.,-.1,1.7)*s,Vector3(1.7,.8,1.4)*s,hide_*1.08)
	b.box(h+Vector3(0.,-.95,1.4)*s,Vector3(1.6,.4,1.6)*s,hide_*.8)
	b.box(h+Vector3(0.,-.6,1.6)*s,Vector3(1.4,.3,1.3)*s,RED)
	for i in 5:b.box(h+Vector3(-.6+i*.3,-.46,2.3)*s,Vector3(.16,.34,.14)*s,CREAM)
	for e in [-1.,1.]:Kit.glow(b,h+Vector3(e*.7,.7,1.)*s,Vector3(.5,.4,.4)*s,Color("ffe04a"),Basis.IDENTITY,1.2)
	for e in [-1.,1.]:
		b.rod(m+Vector3(e*1.8,6.6,.6)*s,m+Vector3(e*3.4,5.8+e*.8,2.2)*s,.56*s,hide_,8,.4*s)
		for i in 3:b.rod(m+Vector3(e*3.4+(i-1)*.3,5.8+e*.8,2.2)*s,m+Vector3(e*3.6+(i-1)*.4,5.5+e*.8,2.9)*s,.12*s,CREAM,4,.02)
	for i in 8:
		# Sırt levhaları ve kuyruk.
		var y=9.8-i*.95
		b.box(m+Vector3(0.,y,-1.2-.26*i*(1. if i<4 else .7))*s,Vector3(.3,1.1,1.1)*s,Color("e07a4a"),Basis(Vector3.RIGHT,.785))
	var had=m+Vector3(0.,2.8,-1.2)*s
	for i in 6:
		var u=(i+1)/6.
		var e=m+Vector3(-6.4*sin(u*1.6),2.8-2.*u,-1.2-1.*sin(u*3.))*s
		b.rod(had,e,(1.3-.2*i)*s,hide_*(1. if i%2==0 else .9),8,(1.1-.2*i)*s)
		had=e
	# Oyuncak helikopter.
	var p=o+Vector3(5.*s,8.*s,2.)
	b.box(p,Vector3(1.4,.7,.7),RED)
	b.box(p-Vector3(1.2,-.1,0.),Vector3(1.4,.2,.2),RED)
	b.box(p+Vector3.UP*.5,Vector3(3.,.06,.24),DARK,Basis(Vector3.UP,.5))
	b.rod(p+Vector3.UP*.5,Vector3(p.x,o.y+.6,p.z-1.),.03,STEEL,3)
	c.vents.append([o+Vector3(-4.,2.,3.),.35])
	small(b,o+Vector3(-3.,0.,q.size.y*.5+.2),Basis(Vector3.UP,PI))
	c.light(o+Vector3(0.,4.,5.),Color(1.,.86,.66)*1.2)

# Plato binası: yuvarlak çatı, dev kapı, numara.
static func hall(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var w=q.size.x-2.
	var d=q.size.y-4.
	var h=high*.62
	b.box(o+Vector3(0.,h*.5,-.8),Vector3(w,h,d),Color("d8c8a4"))
	var n=10
	for i in n:
		var a=PI*i/n
		var e=PI*(i+1)/n
		var f=func(x,z):return o+Vector3(-cos(x)*w*.5,h+sin(x)*(high-h),z)
		var z0=-.8-d*.5
		var z1=-.8+d*.5
		b.quad(f.call(a,z1),f.call(e,z1),f.call(e,z0),f.call(a,z0),Color("b8bcbc")*(1. if i%2==0 else .92))
		b.tri(f.call(a,z1),o+Vector3(0.,h,z1),f.call(e,z1),Color("d8c8a4")*1.04) if false else b.tri(o+Vector3(0.,h,z1),f.call(e,z1),f.call(a,z1),Color("d8c8a4")*1.04)
	var z=-.8+d*.5
	b.box(o+Vector3(-w*.12,h*.42,z+.1),Vector3(w*.5,h*.84,.2),Color("7a4a3a"))
	for i in 5:b.box(o+Vector3(-w*.12-w*.2+i*w*.1,h*.42,z+.22),Vector3(.12,h*.8,.06),Color("5a342a"))
	Kit.words(b,str(k%9+1),o+Vector3(w*.36,h*.6,z+.06),h*.5,RED)
	Kit.words(b,"STAGE",o+Vector3(w*.36,h*.22,z+.06),h*.12,DARK)
	Kit.glow(b,o+Vector3(-w*.12,h*.9,z+.3),Vector3(.5,.5,.4),Color("ff4a3a"),Basis.IDENTITY,1.6)
	for i in 3:b.box(o+Vector3(-w*.3+i*w*.3,high+.1,-.8),Vector3(1.2,1.,1.2),STEEL)
	for i in 2:c.person(o+Vector3(w*.2+i*1.3,0.,z+1.),Basis.IDENTITY)
	c.light(o+Vector3(0.,h*.7,z+2.4),Color(1.,.9,.7))

static func trailer(c,q:Rect2,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var col=[Color("d8dcde"),Color("c8a070"),Color("7aa8b8")][int(k/3.)%3]
	b.rod(o+Vector3(-4.2,1.9,-.8),o+Vector3(4.2,1.9,-.8),1.5,col,14)
	b.box(o+Vector3(0.,1.1,-.8),Vector3(8.6,1.1,2.8),col*.92)
	for x in [-1.,1.]:b.rod(o+Vector3(x,.45,.6),o+Vector3(x,.45,.8),.45,DARK,10)
	for x in [-2.8,2.6]:Kit.glow(b,o+Vector3(x,2.1,.72),Vector3(1.4,.7,.06),Color("ffe0a0"),Basis(Vector3.RIGHT,-.14),.8)
	b.box(o+Vector3(0.,1.6,.72),Vector3(1.,1.9,.08),RED)
	b.box(o+Vector3(0.,2.2,.78),Vector3(.5,.5,.04),GOLD,Basis(Vector3.BACK,.785))
	b.box(o+Vector3(0.,.3,1.3),Vector3(1.4,.3,.9),WOOD)
	for i in 6:b.box(o+Vector3(1.8+i*.5,2.9,1.4),Vector3(.5,.08,1.9),[RED,CREAM][i%2],Basis(Vector3.RIGHT,.24))
	chair(b,o+Vector3(2.6,0.,2.4),Basis.IDENTITY,k)
	c.person(o+Vector3(-1.6,0.,2.2),Basis.IDENTITY)
	c.light(o+Vector3(0.,2.4,2.6),Color(1.,.88,.62)*.8)

# Çekim ekibi: raylı kamera, araba, boom mikrofon.
static func crew(c,q:Rect2,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	for z in [2.,2.9]:b.rod(o+Vector3(-5.,.12,z),o+Vector3(5.,.12,z),.07,STEEL,5)
	for i in 10:b.box(o+Vector3(-4.8+i*1.06,.05,2.45),Vector3(.2,.08,1.5),WOOD)
	b.box(o+Vector3(-1.,.4,2.45),Vector3(1.8,.24,1.4),DARK)
	small(b,o+Vector3(-1.,.5,2.45),Basis(Vector3.UP,PI))
	c.person(o+Vector3(.2,.5,2.8),Basis(Vector3.UP,PI))
	Kit.car(b,o+Vector3(0.,0.,-1.2),Basis(Vector3.UP,.2),[RED,GOLD,Color("2a5a9a")][k%3],c.rng)
	b.rod(o+Vector3(4.2,1.4,1.),o+Vector3(1.6,3.,-.6),.05,DARK,4)
	b.rod(o+Vector3(1.6,3.,-.6),o+Vector3(1.,2.9,-.8),.18,STEEL,6)
	c.person(o+Vector3(4.3,0.,1.),Basis(Vector3.UP,PI*.5))
	for s in [-1.,1.]:
		b.rod(o+Vector3(s*4.8,0.,-2.6),o+Vector3(s*4.8,3.4,-2.6),.08,DARK,4)
		Kit.glow(b,o+Vector3(s*4.7,3.5,-2.4),Vector3(1.6,1.,.1),Color("fff4d8"),Basis(Vector3.UP,-s*.5)*Basis(Vector3.RIGHT,.3),1.2)
	c.light(o+Vector3(0.,3.4,-.4),Color(1.2,1.1,.9))

static func props(c,q:Rect2,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	match int(k/2.)%3:
		0:
			# Sahte gezegen ve roket.
			Balloons.lathe(b,o+Vector3(-1.6,.6,0.),[[0.,.4],[.5,1.3],[1.5,1.7],[2.5,1.3],[3.,.1]],14,func(i,r):return Color("d89a5a")*(1. if r%2==0 else .84))
			b.rod(o+Vector3(-1.6,1.9,0.),o+Vector3(-1.6,2.02,0.),2.6,GOLD,18,-1.,true)
			b.rod(o+Vector3(2.2,0.,.4),o+Vector3(2.2,2.8,.4),.7,CREAM,10)
			b.rod(o+Vector3(2.2,2.8,.4),o+Vector3(2.2,4.2,.4),.7,RED,10,.05)
			for i in 3:b.box(o+Vector3(2.2+cos(i*2.1)*.8,.6,.4+sin(i*2.1)*.8),Vector3(.7,1.2,.14),RED,Basis(Vector3.UP,-i*2.1))
		1:
			# Hazine sandığı ve sütunlar.
			b.box(o+Vector3(0.,.7,.6),Vector3(2.6,1.4,1.6),WOOD*.8)
			b.box(o+Vector3(0.,1.5,.6),Vector3(2.2,.3,1.3),GOLD)
			b.box(o+Vector3(0.,2.1,-.3),Vector3(2.6,1.2,.4),WOOD*.8,Basis(Vector3.RIGHT,-.4))
			for s in [-2.6,2.6]:
				b.rod(o+Vector3(s,0.,-.6),o+Vector3(s,2.6+.6*signf(s),-.6),.5,CREAM,10)
				b.box(o+Vector3(s,2.7+.6*signf(s),-.6),Vector3(1.4,.3,1.4),CREAM)
		_:
			# Zırh ve kostüm askısı.
			b.rod(o+Vector3(-3.,2.4,0.),o+Vector3(3.,2.4,0.),.07,STEEL,5)
			for s in [-3.,3.]:b.rod(o+Vector3(s,0.,0.),o+Vector3(s,2.4,0.),.07,STEEL,5)
			for i in 9:b.box(o+Vector3(-2.6+i*.65,1.6,.1),Vector3(.44,1.4,.5),[RED,Color("2a5a9a"),GOLD,CHROMA*.8,Color("8a4a9a")][i%5],Basis(Vector3.UP,.1*(i%3)))
	c.person(o+Vector3(.6,0.,2.6),Basis.IDENTITY)

static func lights(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var h=high-1.4
	for s in [-1.,1.]:Kit.lattice(b,o+Vector3(s*3.2,0.,-1.),o+Vector3(s*3.2,h,-1.),.5,DARK)
	Kit.lattice(b,o+Vector3(-3.2,h,-1.),o+Vector3(3.2,h,-1.),.5,DARK)
	for i in 4:
		var x=-2.4+i*1.6
		b.rod(o+Vector3(x,h-.2,-1.),o+Vector3(x,h-1.,-.3),.3,STEEL,9,.44)
		Kit.glow(b,o+Vector3(x,h-1.05,-.26),Vector3(.6,.1,.6),[Color("fff2d0"),Color("ff9a5a"),Color("7ac8ff")][(i+k)%3],Basis(Vector3.RIGHT,-.7),1.4)
	chair(b,o+Vector3(-1.,0.,1.6),Basis.IDENTITY,1)
	c.person(o+Vector3(1.,0.,1.8),Basis.IDENTITY)
	c.light(o+Vector3(0.,h-2.,1.),[Color(1.2,1.1,.9),Color(1.2,.9,.7),Color(.8,1.,1.2)][k%3])
