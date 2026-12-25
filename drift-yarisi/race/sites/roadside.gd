extends RefCounted
# Yol lokantası şeridi: neon tabelalı moteller, krom lokanta, eski benzinci, dev çörek, dinozor ve
# çizme heykelleri, parlak karavanlar, tel direkler, kaktüsler.
const Kit=preload("res://world/kit.gd")
const L=preload("res://world/land.gd")
const Desert=preload("res://race/sites/desert.gd")
const Resort=preload("res://race/sites/resort.gd")
const Candy=preload("res://race/sites/candy.gd")
const CHROME:=Color("c8d0d4")
const CREAM:=Color("f0e6d0")
const NEON:=[Color("ff4f7a"),Color("4fe0e8"),Color("ffd23f"),Color("7aff9a"),Color("ff8a3a")]
const RED:=Color("c8372d")
const TEAL:=Color("3f9a9a")

static func build(c):
	var rng=c.rng
	var track=c.track
	Desert.poles(c)
	c.beside([20.,13.],5,2.6,func(q,room,k):
		if room<7. or Resort.rise(q)>3.6:return false
		diner(c,q,minf(room,10.),k)
		return true,.2,61)
	c.beside([26.,16.],5,2.6,func(q,room,k):
		if room<7. or Resort.rise(q)>4.2:return false
		motel(c,q,minf(room,12.),k)
		return true,.55,61)
	c.beside([20.,14.],3,2.6,func(q,room,k):
		if room<7. or Resort.rise(q)>3.6:return false
		fuel(c,q,minf(room,10.),k)
		return true,.85,61)
	c.beside([14.,11.],9,2.6,func(q,room,k):
		if room<7. or Resort.rise(q)>4.:return false
		match k%4:
			0:dinosaur(c,q,minf(room,12.),k)
			1:boot(c,q,minf(room,11.))
			2:donut(c,q,minf(room,10.))
			_:hotdog(c,q,minf(room,9.))
		return true,.05,41)
	c.beside([15.,10.],10,2.6,func(q,room,k):
		if room<3.6 or Resort.rise(q)>3.6:return false
		camp(c,q,k)
		return true,.4,31)
	c.beside([6.,5.],14,2.6,func(q,room,k):
		if room<6.4:return false
		sign_(c,q.get_center(),minf(room,12.),k)
		return true,.7,31)
	c.beside([18.,16.],3,9.,func(q,room,_k):
		if room<8.:return false
		Desert.mesa(c,q,minf(room,14.))
		return true,.3)
	var m0=[0]
	c.pack([[20.,13.],[14.,11.],[15.,10.],[11.,8.]],3.,3.,.13,func(q,room):
		if track.beyond(q.get_center())>30. or Resort.rise(q)>3.6 or room<3.6:return false
		m0[0]+=1
		var k=m0[0]
		if q.size.x>18.:
			if room<7.:return false
			if k%2==0:diner(c,q,minf(room,10.),k)
			else:fuel(c,q,minf(room,10.),k)
		elif q.size.x>14.5:camp(c,q,k)
		elif q.size.x>12.:
			if room<7.:return false
			match k%4:
				0:dinosaur(c,q,minf(room,12.),k)
				1:boot(c,q,minf(room,11.))
				2:donut(c,q,minf(room,10.))
				_:hotdog(c,q,minf(room,9.))
		elif k%2==0:junk(c,q,k)
		else:
			if room<6.4:return false
			sign_(c,q.get_center(),minf(room,12.),k)
		return true)
	var looks=[]
	for i in 3:looks.append(c.mesh_of(func(b,r):Desert.cactus(b,r,i),900+i))
	var n=[0]
	c.pack([[4.,4.]],2.6,3.,.2,func(q,room):
		if room<3. or track.beyond(q.get_center())>40. or n[0]>260:return false
		n[0]+=1
		var m=MeshInstance3D.new()
		m.mesh=looks[rng.randi()%3]
		m.material_override=c.objects
		m.transform=Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*rng.randf_range(.7,1.2)),L.xyz(q.get_center()))
		c.add_child(m)
		return true)
	c.along_road(9.,2.1,func(p,out,i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,1.2):return
		var b=c.at(q)
		var t=Basis(Vector3.UP.cross(out),Vector3.UP,out)
		match i%6:
			0:
				# Sınır taşı gibi yol levhası.
				b.rod(p,p+Vector3.UP*2.2,.08,CHROME,5)
				b.box(p+Vector3.UP*2.,Vector3(1.2,1.3,.08),CREAM,Basis(Vector3.UP.cross(-out),Vector3.UP,-out))
				Kit.words(b,"77",p+Vector3.UP*2.-out*.08,.7,Kit.DARK,Basis(Vector3.UP.cross(-out),Vector3.UP,-out))
			1,4:
				for k in 4:b.box(p+t*Vector3(rng.randf_range(-1.4,1.4),.24,rng.randf_range(-.5,.6)),Vector3.ONE*rng.randf_range(.4,1.),Color("a87650")*rng.randf_range(.84,1.1),Basis(Vector3(.3,1.,.1).normalized(),k*1.4))
			2:
				for k in 3:b.rod(p+Vector3.UP*k*.4,p+Vector3.UP*(k+1)*.38,.56,Color("26262a")*(1.+.2*(k%2)),10)
			3:
				# Ok biçimli ampullü tabela.
				var f=Basis(Vector3.UP.cross(-out),Vector3.UP,-out)
				b.rod(p,p+Vector3.UP*2.6,.1,CHROME,5)
				b.box(p+Vector3.UP*2.4,Vector3(2.4,.8,.2),RED,f)
				b.tri(p+f*Vector3(1.2,3.1,.1),p+f*Vector3(1.2,1.7,.1),p+f*Vector3(2.2,2.4,.1),RED)
				for k in 6:Kit.glow(b,p+f*Vector3(-1.+k*.44,2.4,.14),Vector3(.18,.18,.1),NEON[2],f,1.)
				c.light(p+Vector3.UP*2.4-out,Color(1.,.8,.5)*.7)
			_:
				b.box(p+Vector3.UP*.6,Vector3(.7,1.2,.6),RED,t)
				b.box(p+Vector3.UP*1.3,Vector3(.8,.2,.7),CREAM,t)
		c.busy.append([q,1.3]))
	c.lamps(42.,1.4,6.,Color(1.,.84,.6))
	c.sponsors(110.,1.6,true)

# Paslı eski araba ile yakıt pompası, kaktüs dibinde.
static func junk(c,q:Rect2,k:int):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var rust=[Color("9a5a38"),Color("7f8f86"),Color("b08a5a")][k%3]
	Kit.car(b,o+Vector3(-1.8,-.1,0.),Basis(Vector3.UP,.5+k),rust,rng)
	Kit.car(b,o+Vector3(2.6,-.1,-1.6),Basis(Vector3.UP,-.7+k),rust*.86,rng)
	b.box(o+Vector3(2.8,.9,2.),Vector3(.9,1.8,.7),RED)
	b.box(o+Vector3(2.8,1.3,2.37),Vector3(.6,.6,.05),CREAM)
	b.rod(o+Vector3(2.8,1.8,2.),o+Vector3(2.8,2.3,2.),.4,CREAM,10)
	for i in 4:b.rod(o+Vector3(-3.6+i*.5,.3*(i%2),2.4),o+Vector3(-3.6+i*.5,.3*(i%2)+.3,2.4),.5,Color("26262a")*(1.+.2*(i%2)),10)

# Neon çerçeve: ışıklı kenar çizgisi.
static func frame(b,m:Vector3,w:float,h:float,col:Color,t:=Basis.IDENTITY):
	for s in [-1.,1.]:
		Kit.glow(b,m+t*Vector3(0.,s*h*.5,0.),Vector3(w,.14,.14),col,t,1.)
		Kit.glow(b,m+t*Vector3(s*w*.5,0.,0.),Vector3(.14,h,.14),col,t,1.)

# Yol kenarının uzun direkli neon tabelası.
static func sign_(c,p:Vector2,high:float,k:int):
	var b=c.at(p)
	var o=L.xyz(p)
	var a=NEON[k%5]
	var z=NEON[(k+2)%5]
	for s in [-.7,.7]:b.box(o+Vector3(s,high*.4,0.),Vector3(.24,high*.8,.24),CHROME)
	var text=["MOTEL","EATS","GAS","COLD BEER","SUNSTRIP","POOL"][k%6]
	var w=maxf(3.6,Kit.width(text,1.)+1.2)
	b.box(o+Vector3(0.,high*.62,.1),Vector3(w,1.9,.5),[TEAL,RED,Color("2a3a5a")][k%3])
	Kit.words(b,text,o+Vector3(0.,high*.62,.42),1.,a,Basis.IDENTITY,1.)
	frame(b,o+Vector3(0.,high*.62,.4),w-.2,1.7,z)
	b.rod(o+Vector3(0.,high*.62+2.1,-.1),o+Vector3(0.,high*.62+2.1,.2),1.1,[RED,CREAM,TEAL][k%3],14)
	# Yıldız patlaması.
	for i in 8:
		var e=TAU*i/8.
		Kit.glow(b,o+Vector3(cos(e)*1.4,high*.62+2.1+sin(e)*1.4,.2),Vector3(1.,.16,.12),z if i%2==0 else a,Basis(Vector3.BACK,e),1.)
	b.box(o+Vector3(0.,high*.36,.1),Vector3(w*.8,.8,.3),CREAM)
	Kit.words(b,["VACANCY","OPEN 24","ICE COLD"][k%3],o+Vector3(0.,high*.36,.3),.42,RED,Basis.IDENTITY,.8)
	c.light(o+Vector3(0.,high*.5,2.),Color(a.r,a.g,a.b)*1.1)

# Krom yemek vagonu lokanta.
static func diner(c,q:Rect2,high:float,k:int):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=c.pad(q)
	var w=q.size.x-3.
	var h=4.
	b.box(o+Vector3(0.,-.2,0.),Vector3(q.size.x-.6,.6,q.size.y-.6),Color("6a625c"))
	b.box(o+Vector3(0.,h*.5+.2,-1.8),Vector3(w,h,5.4),CHROME)
	var z=.92
	for s in [-1.,1.]:
		b.rod(o+Vector3(s*w*.5,.2,-1.8),o+Vector3(s*w*.5,h+.2,-1.8),2.7,CHROME,14)
		b.rod(o+Vector3(s*w*.5,1.7,-1.8),o+Vector3(s*w*.5,3.1,-1.8),2.74,Color("ffe2a0"),14,-1.,false)
	for y in [.6,1.,3.5]:b.box(o+Vector3(0.,y,z),Vector3(w,.2,.06),[RED,TEAL,Color("d8902e")][k%3])
	Kit.glow(b,o+Vector3(0.,2.4,z),Vector3(w-.6,1.4,.08),Color("ffe2a0"),Basis.IDENTITY,.7)
	for i in int(w/1.8)+1:b.box(o+Vector3(-w*.5+i*1.8,2.4,z+.05),Vector3(.14,1.5,.08),CHROME)
	for i in 5:c.person(o+Vector3(-w*.36+i*w*.17,.7,z-.3),Basis.IDENTITY)
	b.box(o+Vector3(w*.2,1.6,z+.3),Vector3(2.2,2.8,.8),CHROME*.9)
	Kit.glow(b,o+Vector3(w*.2,1.6,z+.74),Vector3(1.4,2.2,.06),Color("fff0c8"),Basis.IDENTITY,.7)
	b.box(o+Vector3(0.,h+.4,-1.8),Vector3(w+1.,.4,6.),[RED,TEAL,Color("d8902e")][k%3])
	Kit.glow(b,o+Vector3(0.,h+.3,1.24),Vector3(w+2.,.16,.12),NEON[k%5],Basis.IDENTITY,1.)
	Kit.glow(b,o+Vector3(0.,h+.7,1.24),Vector3(w+1.,.12,.12),NEON[(k+1)%5],Basis.IDENTITY,1.)
	# Damda kocaman yazı.
	var name=["DINER","MILKSHAKES","BURGERS"][k%3]
	var tall=minf(high-h-1.6,2.2)
	var wide=minf(Kit.width(name,tall),w)
	for s in [-1.,1.]:b.box(o+Vector3(s*wide*.4,h+1.,-.6),Vector3(.16,1.4,.16),CHROME)
	b.box(o+Vector3(0.,h+1.3+tall*.5,-.6),Vector3(wide+1.2,tall+.8,.24),Color("20262e"))
	Kit.words(b,name,o+Vector3(0.,h+1.3+tall*.5,-.42),tall,NEON[(k+3)%5],Basis.IDENTITY,1.)
	frame(b,o+Vector3(0.,h+1.3+tall*.5,-.44),wide+1.,tall+.6,NEON[(k+1)%5])
	for i in 4:
		if (i+k)%4!=3:Kit.car(b,o+Vector3(-w*.36+i*w*.25,.1,q.size.y*.5-2.4),Basis(Vector3.UP,.14),[RED,TEAL,CREAM,Color("8ab0c8")][(i+k)%4],rng)
	c.light(o+Vector3(-3.,2.6,3.4),Color(1.,.84,.6))
	c.light(o+Vector3(4.,4.6,2.4),Color(1.,.5,.6))

# İki kollu motel: kapılar, pencereler, ortada havuz, çatıda neon.
static func motel(c,q:Rect2,high:float,k:int):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=c.pad(q)
	var w=q.size.x-1.6
	var wall=[Color("e8c8a0"),Color("d89a8a"),Color("a8c8b8")][k%3]
	var door=[TEAL,RED,Color("d8902e")][k%3]
	b.box(o+Vector3(0.,-.2,0.),Vector3(w+1.,.6,q.size.y-.8),Color("6a625c"))
	var z=-q.size.y*.5+5.
	b.box(o+Vector3(0.,1.7,z-2.),Vector3(w,3.2,4.),wall)
	for i in int(w/3.2):
		var x=-w*.5+1.6+i*3.2
		b.box(o+Vector3(x-.7,1.3,z+.04),Vector3(1.,2.2,.08),door)
		Kit.glow(b,o+Vector3(x+.7,1.7,z+.04),Vector3(1.2,1.,.08),Color("ffdc98") if (i+k)%3!=0 else Color("4a5a66"),Basis.IDENTITY,.5)
		b.box(o+Vector3(x+1.6,1.5,z+1.6),Vector3(.14,3.,.14),CREAM)
		Kit.glow(b,o+Vector3(x-.7,2.7,z+.1),Vector3(.2,.24,.2),Color("ffd06a"),Basis.IDENTITY,.9)
		if i%2==0:Kit.car(b,o+Vector3(x,.1,z+4.),Basis(Vector3.UP,.04*i),Kit.COATS[rng.randi()%9],rng)
	b.box(o+Vector3(0.,3.4,z-1.),Vector3(w+1.,.3,6.4),door*.9)
	Kit.glow(b,o+Vector3(0.,3.4,z+2.24),Vector3(w+1.,.14,.1),NEON[k%5],Basis.IDENTITY,1.)
	# Büro ve tabela.
	b.box(o+Vector3(w*.5-3.,2.4,z+1.),Vector3(5.,4.6,4.4),wall*1.08)
	Kit.glow(b,o+Vector3(w*.5-3.,1.7,z+3.24),Vector3(4.,2.4,.08),Color("ffe6b0"),Basis.IDENTITY,.6)
	b.box(o+Vector3(w*.5-3.,4.9,z+1.),Vector3(6.4,.4,6.),door)
	var tall=high-5.4
	if tall>1.4:
		b.box(o+Vector3(w*.5-3.,5.+tall*.5,z+2.),Vector3(6.6,minf(tall,3.),.4),Color("20262e"))
		Kit.words(b,"MOTEL",o+Vector3(w*.5-3.,5.2+tall*.5,z+2.26),minf(1.3,tall*.5),NEON[(k+2)%5],Basis.IDENTITY,1.)
		frame(b,o+Vector3(w*.5-3.,5.+tall*.5,z+2.24),6.3,minf(tall,3.)-.3,NEON[k%5])
	# Böbrek havuz, şezlonglar.
	var m=o+Vector3(-w*.2,.12,q.size.y*.5-3.4)
	for e in 2:
		b.rod(m+Vector3(-1.6+e*3.2,0.,.3*e),m+Vector3(-1.6+e*3.2,.24,.3*e),2.5,CREAM,14)
		Kit.glow(b,m+Vector3(-1.6+e*3.2,.26,.3*e),Vector3(3.4,.04,3.),Color("3fc8e0"),Basis(Vector3.UP,.4*e),.7)
	for i in 3:
		b.box(m+Vector3(4.8+i*1.4,.4,-.4),Vector3(.7,.16,1.7),NEON[(i+k)%5]*.8)
		b.box(m+Vector3(4.8+i*1.4,.7,-1.2),Vector3(.7,.8,.12),NEON[(i+k)%5]*.8,Basis(Vector3.RIGHT,-.4))
	c.light(o+Vector3(0.,3.,z+3.6),Color(1.,.8,.54))
	c.light(m+Vector3(0.,2.,1.),Color(.4,.9,1.)*.9)

# Eski benzinci: yuvarlak sundurma, küre başlı pompalar.
static func fuel(c,q:Rect2,high:float,k:int):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=c.pad(q)
	b.box(o+Vector3(0.,-.2,0.),Vector3(q.size.x-1.,.6,q.size.y-1.),Color("716a62"))
	b.box(o+Vector3(-3.6,1.9,-3.),Vector3(9.,3.6,5.),CREAM)
	b.box(o+Vector3(-3.6,3.9,-3.),Vector3(9.6,.4,5.6),RED)
	for i in 3:Kit.glow(b,o+Vector3(-6.6+i*3.,1.7,-.46),Vector3(2.4,2.4,.08),Color("ffe6b0") if i>0 else Color("35424a"),Basis.IDENTITY,.6)
	b.box(o+Vector3(3.8,1.6,-3.),Vector3(5.,3.,4.4),CREAM*.94)
	b.box(o+Vector3(3.8,1.4,-.78),Vector3(3.6,2.4,.08),TEAL)
	var m=o+Vector3(1.,0.,3.2)
	b.rod(m,m+Vector3.UP*4.6,.5,CREAM,10)
	b.rod(m+Vector3.UP*4.6,m+Vector3.UP*5.1,4.2,CREAM,20)
	b.rod(m+Vector3.UP*4.72,m+Vector3.UP*4.98,4.26,RED,20,-1.,false)
	for i in 20:
		var a=TAU*i/20.
		Kit.glow(b,m+Vector3(cos(a)*4.3,4.56,sin(a)*4.3),Vector3(.3,.12,.3),NEON[(i+k)%2],Basis.IDENTITY,1.)
	for s in [-1.,1.]:
		var p=m+Vector3(s*1.8,.1,.4)
		b.box(p+Vector3.UP*.9,Vector3(.9,1.7,.7),RED if s<0. else TEAL)
		b.box(p+Vector3(0.,1.2,.37),Vector3(.6,.5,.05),CREAM)
		var had=b.tag
		b.tag=Vector2(Kit.LIGHT,.9)
		b.rod(p+Vector3.UP*1.8,p+Vector3.UP*2.4,.4,Color("fff2d0"),10)
		b.tag=had
		b.rod(p+Vector3(.5,1.4,0.),p+Vector3(.7,.4,.3),.06,Kit.DARK,4)
	Kit.car(b,m+Vector3(-3.8,.1,.6),Basis.IDENTITY,TEAL,rng)
	var h=minf(high-5.4,3.)
	if h>1.4:
		b.box(m+Vector3(0.,5.1+h*.5,0.),Vector3(4.6,h,.4),RED)
		Kit.words(b,"GAS",m+Vector3(0.,5.1+h*.5,.26),h*.6,NEON[2],Basis.IDENTITY,1.)
		frame(b,m+Vector3(0.,5.1+h*.5,.24),4.4,h-.2,CREAM)
	for i in 4:b.rod(o+Vector3(-7.4+i*.7,.1,.6),o+Vector3(-7.4+i*.7,1.1,.6),.3,[RED,TEAL,CREAM][i%3],8)
	c.light(m+Vector3(0.,4.,1.6),Color(1.,.88,.7)*1.2)

# Yol kenarının yeşil uzunboyunu.
static func dinosaur(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var s=high/11.
	var g=[Color("6faa4a"),Color("4a9a8a")][k%2]
	var way=1. if k%8<4 else -1.
	b.box(o+Vector3.UP*.2,Vector3(13.,.5,6.),Color("a08a70"))
	var line=[[-6.4,1.2,.12],[-5.,1.8,.4],[-3.4,2.8,.9],[-1.6,3.9,1.6],[.4,4.3,1.9],[2.2,4.4,1.5],[3.2,5.4,.95],[3.8,7.2,.7],[4.2,9.,.56],[4.7,10.2,.5]]
	for i in line.size()-1:
		var a=line[i]
		var e=line[i+1]
		b.rod(o+Vector3(a[0]*way,a[1],0.)*s,o+Vector3(e[0]*way,e[1],0.)*s,a[2]*s,g*(1. if i%2==0 else .93),10,e[2]*s)
	b.box(o+Vector3(5.3*way,10.3,0.)*s,Vector3(1.9,.9,1.)*s,g*1.05)
	b.box(o+Vector3(5.7*way,10.,0.)*s,Vector3(1.4,.12,1.04)*s,Color("f0e6d0"))
	for z in [-1.,1.]:
		b.box(o+Vector3(5.1*way,10.6,z*.5)*s,Vector3(.3,.3,.1)*s,Kit.DARK)
		for x in [-1.4,1.7]:
			b.rod(o+Vector3(x*way,3.4,z*1.)*s,o+Vector3(x*way,.4,z*1.3)*s,.66*s,g*.92,8,.6*s)
			b.box(o+Vector3((x+.2)*way,.5,z*1.4)*s,Vector3(1.3,.4,1.1)*s,g*.86)
	for i in 9:
		var u=i/8.
		b.box(o+Vector3((-4.6+u*7.)*way,lerpf(3.2,6.,u)+1.3*sin(PI*u),0.)*s,Vector3(.8,.8,.3)*s,Color("d8c23a"),Basis(Vector3.BACK,.78))
	b.box(o+Vector3(-3.4*way,1.3,3.),Vector3(4.4,1.3,.2),Color("7a5638"))
	Kit.words(b,"REX ROCKS",o+Vector3(-3.4*way,1.3,3.14),.6,NEON[2],Basis.IDENTITY,.9)
	c.light(o+Vector3(0.,2.6,4.),Color(.8,1.,.6))

static func boot(c,q:Rect2,high:float):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var s=high/10.
	var tan_=Color("a85a30")
	b.rod(o+Vector3(-1.4,1.6,0.)*s,o+Vector3(-1.6,9.,0.)*s,1.7*s,tan_,12,2.3*s)
	b.rod(o+Vector3(-1.6,8.7,0.)*s,o+Vector3(-1.6,9.2,0.)*s,2.4*s,CREAM,12)
	b.box(o+Vector3(.6,1.5,0.)*s,Vector3(5.6,2.,2.9)*s,tan_)
	b.rod(o+Vector3(3.2,1.3,0.)*s,o+Vector3(5.4,1.,0.)*s,1.3*s,tan_*1.06,10,.3*s)
	b.box(o+Vector3(1.4,.36,0.)*s,Vector3(7.,.4,3.)*s,Color("3a2a22"))
	b.box(o+Vector3(-1.8,.4,0.)*s,Vector3(1.8,.9,2.7)*s,Color("3a2a22"))
	for i in 5:
		var a=-.8+i*.4
		Kit.glow(b,o+Vector3(-1.5+sin(a)*1.9,5.4+cos(a*2.)*1.4,1.95+cos(a)*.2)*s,Vector3(.3,1.3,.1)*s,NEON[2],Basis(Vector3.UP,a)*Basis(Vector3.BACK,-a),1.)
	Kit.glow(b,o+Vector3(-1.5,4.,2.1)*s,Vector3(1.,1.,.1)*s,NEON[0],Basis(Vector3.BACK,.785),1.)
	for i in 6:b.rod(o+Vector3(-3.4,2.4,0.)*s,o+Vector3(-3.4+cos(i*1.05)*.9,2.4+sin(i*1.05)*.9,0.)*s,.1*s,CHROME,4)
	b.box(o+Vector3(2.6,3.6,1.)*s,Vector3(4.6,1.3,.2)*s,Color("20262e"))
	Kit.words(b,"BOOTS",o+Vector3(2.6,3.6,1.14)*s,.9*s,NEON[1],Basis.IDENTITY,1.)
	c.light(o+Vector3(0.,3.,4.),Color(1.,.84,.6))

static func donut(c,q:Rect2,high:float):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	b.box(o+Vector3(0.,1.5,-.6),Vector3(8.6,3.,5.),CREAM)
	Kit.glow(b,o+Vector3(0.,1.7,1.94),Vector3(6.6,1.6,.08),Color("ffe6b0"),Basis.IDENTITY,.7)
	b.box(o+Vector3(0.,3.2,-.4),Vector3(9.6,.4,6.),Color("f08ab0"))
	var r=(high-3.6)*.34
	Candy.donut(b,o+Vector3(0.,3.6+r*1.42,-.4),r,Basis(Vector3.RIGHT,PI*.5-.2),Color("f08ab0"),c.rng)
	Kit.words(b,"DONUTS",o+Vector3(0.,2.86,2.7),.8,NEON[0],Basis.IDENTITY,1.)
	for i in 3:c.person(o+Vector3(-1.6+i*1.5,0.,3.4),Basis(Vector3.UP,PI))
	c.light(o+Vector3(0.,2.8,4.),Color(1.,.76,.8))

static func hotdog(c,q:Rect2,high:float):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var y=high-2.2
	for s in [-1.,1.]:b.box(o+Vector3(s*3.4,y*.5,0.),Vector3(.5,y,.5),CHROME)
	var t=Basis(Vector3.BACK,.14)
	for z in [-.9,.9]:b.rod(o+Vector3(0.,y,z)-t.x*5.,o+Vector3(0.,y,z)+t.x*5.,1.1,Color("e0a860"),10)
	b.rod(o+Vector3(0.,y+.7,0.)-t.x*5.8,o+Vector3(0.,y+.7,0.)+t.x*5.8,.9,Color("b8452e"),10)
	var had=null
	for i in 15:
		var p=o+t*Vector3(-5.+i*.72,0.,0.)+Vector3(0.,y+1.6,.44*(1. if i%2==0 else -1.))
		if had!=null:b.rod(had,p,.2,Color("f4c62e"),5,-1.,false)
		had=p
	b.box(o+Vector3(0.,1.4,-.4),Vector3(5.,2.8,3.4),RED)
	Kit.glow(b,o+Vector3(0.,1.7,1.34),Vector3(4.,1.2,.08),Color("ffe6b0"),Basis.IDENTITY,.7)
	Kit.words(b,"HOT DOGS",o+Vector3(0.,2.6,1.4),.6,NEON[2],Basis.IDENTITY,1.)
	for i in 2:c.person(o+Vector3(-1.+i*2.,0.,2.6),Basis(Vector3.UP,PI))
	c.light(o+Vector3(0.,2.8,3.6),Color(1.,.84,.6))

# Parlak karavan, ampul dizisi, ateş başı.
static func camp(c,q:Rect2,k:int):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var p=o+Vector3(-1.6,0.,-2.)
	b.box(p+Vector3.UP*1.5,Vector3(6.,1.7,2.6),CHROME)
	for s in [-1.,1.]:b.rod(p+Vector3(s*3.,1.5,-1.3),p+Vector3(s*3.,1.5,1.3),.86,CHROME*.96,12)
	b.rod(p+Vector3(-3.,2.1,0.),p+Vector3(3.,2.1,0.),1.2,CHROME*1.06,12)
	b.box(p+Vector3(0.,.9,1.32),Vector3(6.4,.16,.05),[RED,TEAL,Color("d8902e")][k%3])
	for s in [-1.6,1.8]:Kit.glow(b,p+Vector3(s,1.8,1.34),Vector3(1.2,.7,.06),Color("ffe2a0"),Basis.IDENTITY,.6)
	b.box(p+Vector3(.2,1.4,1.34),Vector3(.8,1.7,.06),CHROME*.8)
	b.rod(p+Vector3(0.,.4,1.1),p+Vector3(0.,.4,1.4),.42,Kit.DARK,9)
	for s in 5:b.box(p+Vector3(.2+(s-2)*.6,2.7,2.),Vector3(.6,.08,1.6),CREAM if s%2==0 else RED,Basis(Vector3.RIGHT,.2))
	var had=p+Vector3(3.,3.2,.6)
	for i in 9:
		var e=p+Vector3(3.+i*.62,3.2-.7*sin(PI*(i+1)/9.),.6+i*.32)
		b.rod(had,e,.03,Kit.DARK,3,-1.,false)
		Kit.glow(b,e-Vector3.UP*.16,Vector3(.18,.24,.18),NEON[(i+k)%5],Basis.IDENTITY,1.)
		had=e
	b.rod(Vector3(had.x,o.y,had.z),had,.07,CHROME,5)
	var f=o+Vector3(3.2,0.,2.2)
	for i in 7:b.box(f+Vector3(cos(i*.9)*.8,.14,sin(i*.9)*.8),Vector3(.4,.3,.36),Color("8a7a6a"),Basis(Vector3.UP,i))
	Kit.glow(b,f+Vector3.UP*.5,Vector3(.5,.8,.5),Color("ff9a3a"),Basis(Vector3.UP,.6),1.)
	for i in 3:c.person(f+Vector3(cos(i*1.6-2.6)*1.8,0.,sin(i*1.6-2.6)*1.6),Basis(Vector3.UP,-i*1.6))
	Kit.car(b,o+Vector3(-3.4,0.,2.6),Basis(Vector3.UP,.1),[TEAL,RED,CREAM][k%3],rng)
	c.light(f+Vector3(0.,1.8,.6),Color(1.,.66,.34))
