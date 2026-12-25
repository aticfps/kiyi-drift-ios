extends RefCounted
# Kar kaplıcası: buharı tüten turkuaz havuzlar, renkli mineral konileri, gayzer, çim damlı
# kulübeler, fıçı saunalar, ahşap yürüyüş yolları, meşaleler, kuzey ışığının vurduğu kar.
const Kit=preload("res://world/kit.gd")
const L=preload("res://world/land.gd")
const Resort=preload("res://race/sites/resort.gd")
const Balloons=preload("res://race/sites/balloons.gd")
const WATER:=Color("36c8c4")
# Işık gibi, ama üstünde kar durmaz (objects.gdshader).
const WARM:=Vector2(8.35,.5)
const STONE:=[Color("6a7078"),Color("7c828a"),Color("585e68")]
const WOOD:=[Color("7d5234"),Color("946442"),Color("66422c")]
const WALL:=[Color("2c3438"),Color("9c3a2e"),Color("c89a4a"),Color("3f5f6a")]
const SNOW:=Color("e8eef2")

static func build(c):
	var rng=c.rng
	var track=c.track
	c.beside([20.,16.],4,2.6,func(q,room,k):
		if Resort.rise(q)>2.6:return false
		pool(c,q,k,true)
		return true,.2,61)
	c.beside([22.,15.],2,2.6,func(q,room,k):
		if room<8. or Resort.rise(q)>2.8:return false
		bathhouse(c,q,minf(room,12.),k)
		return true,.6,61)
	c.beside([13.,12.],2,2.6,func(q,room,k):
		if room<6. or Resort.rise(q)>3.4:return false
		geyser(c,q,minf(room,13.),k)
		return true,.05,61)
	c.beside([13.,11.],9,2.6,func(q,room,k):
		if room<5.4 or Resort.rise(q)>3.:return false
		turf(c,q,minf(room,8.),k)
		return true,.4)
	c.beside([10.,8.],6,2.4,func(q,room,k):
		if room<4. or Resort.rise(q)>2.6:return false
		barrels(c,q,k)
		return true,.8)
	var n=[0]
	c.pack([[13.,11.],[9.,8.]],2.8,2.6,.15,func(q,room):
		if track.beyond(q.get_center())>27. or n[0]>80 or Resort.rise(q)>3.:return false
		n[0]+=1
		if q.size.x>11. and room>5.4 and n[0]%2==0:turf(c,q,minf(room,8.),n[0])
		elif n[0]%3==0 and room>4.:barrels(c,q,n[0])
		else:pool(c,q,n[0],false)
		return true)
	# Kuzey ışığı: karın üstünde yeşil ve mor parıltı.
	for i in 70:
		var p=track.box.position-Vector2(24.,24.)+(track.box.size+Vector2(48.,48.))*Vector2(rng.randf(),rng.randf())
		if track.beyond(p)<9. or not c.apart("ışık",p,24.):continue
		c.light(L.xyz(p,5.),[Color(.2,1.,.62),Color(.55,.35,1.),Color(.2,.8,1.)][i%3]*.9)
	c.along_road(17.,1.5,func(p,_out,_i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,.7):return
		torch(c,p)
		c.busy.append([q,.7]))
	c.along_road(8.,2.1,func(p,out,i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,1.2):return
		var b=c.at(q)
		var t=Basis(Vector3.UP.cross(out),Vector3.UP,out)
		match i%5:
			0,3:
				for k in 5:rock(b,p+t*Vector3(rng.randf_range(-1.5,1.5),.1,rng.randf_range(-.5,.7)),rng.randf_range(.5,1.),k)
			1:
				for k in 6:b.rod(p+t*Vector3(-.9,.24+.4*(k/3),(k%3-1)*.44),p+t*Vector3(.9,.24+.4*(k/3),(k%3-1)*.44),.2,WOOD[k%3],6)
				b.box(p+Vector3.UP*.94,Vector3(1.8,.16,1.4),SNOW,t)
			2:
				for k in 2:c.person(p+t*Vector3(k-.5,0.,.2),Basis(t.x,Vector3.UP,-out))
			_:
				# Havlu askısı.
				for s in [-.9,.9]:b.rod(p+t*Vector3(s,0.,0.),p+t*Vector3(s,1.6,0.),.07,WOOD[0],5)
				b.rod(p+t*Vector3(-.9,1.5,0.),p+t*Vector3(.9,1.5,0.),.06,WOOD[0],5)
				for k in 3:b.box(p+t*Vector3(k*.5-.5,1.06,0.),Vector3(.4,.9,.1),[Color("e8e4da"),Color("d8694a"),Color("3f8f9a")][k],t)
		c.busy.append([q,1.4]))
	c.sponsors(140.,1.3)

static func warm(b,p:Vector3,s:Vector3):
	var had=b.tag
	b.tag=WARM
	b.box(p,s,WATER)
	b.tag=had

static func rock(b,p:Vector3,s:float,k:int):
	b.box(p+Vector3.UP*s*.24,Vector3(1.3,.8,1.1)*s,STONE[k%3],Basis(Vector3(.5*sin(k),1.,.4*cos(k)).normalized(),k*1.7))

static func torch(c,p:Vector3):
	var b=c.at(Vector2(p.x,p.z))
	b.rod(p-Vector3.UP*.2,p+Vector3.UP*2.2,.12,WOOD[2],6,.09)
	b.rod(p+Vector3.UP*2.1,p+Vector3.UP*2.5,.16,Kit.DARK,7,.3)
	Kit.glow(b,p+Vector3.UP*2.8,Vector3(.34,.7,.34),Color("ff9a3a"),Basis(Vector3.UP,.7),1.)
	Kit.glow(b,p+Vector3.UP*3.2,Vector3(.18,.4,.18),Color("ffe08a"),Basis(Vector3.UP,.2),1.)
	c.light(p+Vector3.UP*2.9,Color(1.,.62,.3))

# Biçimsiz sıcak havuz: taş kenar, basamaklı renk, buhar, içinde yıkananlar.
static func pool(c,q:Rect2,k:int,big:bool):
	var rng=c.rng
	var p=q.get_center()
	var b=c.at(p)
	var o=c.pad(q)-Vector3.UP*.1
	var rx=q.size.x*.5-1.4
	var rz=q.size.y*.5-1.4
	var line=[]
	for i in 22:
		var a=TAU*i/22.
		var s=1.+.16*sin(a*3.+k)+.1*sin(a*2.+k*2.)-.2
		line.append(Vector3(cos(a)*rx*s,0.,sin(a)*rz*s))
	b.box(o-Vector3.UP*.34,Vector3(rx*1.7,.8,rz*1.7),STONE[0])
	var had=b.tag
	b.tag=WARM
	for i in 22:
		var u:Vector3=line[i]
		var v:Vector3=line[(i+1)%22]
		for r in 3:
			var e=[1.,.84,.6,0.]
			var col=[Color("d8a85a"),Color("7fe0b8"),WATER][r]
			var y=Vector3.UP*(.3+.01*r)
			if r<2:b.quad(o+v*e[r]+y,o+u*e[r]+y,o+u*e[r+1]+y,o+v*e[r+1]+y,col*(1. if i%2==0 else .95))
			else:b.tri(o+y,o+v*e[r]+y,o+u*e[r]+y,col*(1. if i%2==0 else 1.05))
	b.tag=had
	for i in 22:
		var u:Vector3=line[i]
		if absf(u.x)<1.6 and u.z>0. and big:continue
		rock(b,o+u*(1.06 if big else 1.14),rng.randf_range(.8,1.2) if big else rng.randf_range(.5,.8),i)
	var n=6 if big else 3
	for i in n:
		var a=TAU*i/n+k
		var m=o+Vector3(cos(a)*rx*.5,.3,sin(a)*rz*.5)
		b.rod(m,m+Vector3.UP*.34,.3,[Color("e8b890"),Color("b8805a"),Color("d8a078")][i%3],7)
		b.box(m+Vector3.UP*.54,Vector3(.36,.4,.36),[Color("e8b890"),Color("b8805a"),Color("d8a078")][i%3])
		b.box(m+Vector3.UP*.78,Vector3(.4,.16,.4),[Color("4a3428"),Color("e8e4da"),Color("c89a4a")][(i+k)%3])
	for i in (3 if big else 1):c.vents.append([o+Vector3((i-1)*rx*.5 if big else 0.,.7,rz*.1),.8])
	c.light(o+Vector3(0.,2.,0.),Color(.4,1.,.94)*1.1)
	if not big:return
	# Tahta merdiven ve üstünde fenerler.
	for i in 4:b.box(o+Vector3(0.,.3+.02*i,rz-.6+i*.6),Vector3(2.6,.14,.54),WOOD[i%3])
	for s in [-1.6,1.6]:
		b.rod(o+Vector3(s,0.,rz+1.),o+Vector3(s,1.8,rz+1.),.1,WOOD[2],5)
		Kit.glow(b,o+Vector3(s,2.,rz+1.),Vector3(.4,.5,.4),Color("ffce7a"),Basis.IDENTITY,1.)

# Mineral konisi ve fışkıran su.
static func geyser(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var tone=[Color("e8d0a0"),Color("d8904a"),Color("c8603a"),Color("e8dcc0"),Color("7fd8c8")]
	for i in 5:
		var r=q.size.y*(.46-.08*i)
		b.rod(o+Vector3.UP*(i*.34-.2),o+Vector3.UP*(i*.34+.24),r,tone[(i+k)%5],18,r*.9)
	var had=b.tag
	b.tag=WARM
	b.rod(o+Vector3.UP*1.5,o+Vector3.UP*1.66,q.size.y*.1,WATER,12)
	b.tag=had
	for i in 9:
		var u=i/8.
		var h=1.6+(high-2.4)*u
		b.rod(o+Vector3(.16*sin(i*2.),h,.1*cos(i*2.)),o+Vector3(.16*sin(i*2.+2.),h+(high-2.4)/8.,.1*cos(i*2.+2.)),.24+.5*u,Color("e8f6fa")*(1. if i%2==0 else .94),8,.3+.6*u)
	for i in 10:
		var a=TAU*i/10.
		b.box(o+Vector3(cos(a)*(1.2+.3*(i%3)),high-1.4-.5*(i%3),sin(a)*1.2),Vector3.ONE*(.5+.2*(i%2)),Color("eef8fb"),Basis(Vector3(1.,1.,.3).normalized(),a))
	for i in 3:c.vents.append([o+Vector3(.4*(i-1),high*(.4+.3*i),0.),1.])
	for i in 9:rock(b,o+Vector3(cos(i*.7)*q.size.y*.48,0.,sin(i*.7)*q.size.y*.46),.8,i)
	c.light(o+Vector3(0.,3.,3.),Color(.7,1.,1.))

static func ridge(b,o:Vector3,w:float,d:float,y:float,rise:float,col:Color,edge:Color):
	# Mahyası öne bakan beşik çatı, kalın çim ve kar tabakasıyla.
	for s in [-1.,1.]:
		var n=Vector3(s*rise,w*.5,0.).normalized()
		var run=Vector2(w*.5,rise).length()
		var t=Basis(Vector3(s*w*.5,-rise,0.).normalized(),n,Vector3(0.,0.,1.)*s)
		b.box(o+Vector3(s*w*.25,y+rise*.5+.1,0.),Vector3(run+.7,.44,d),col,t)
		b.box(o+Vector3(s*w*.25,y+rise*.5+.4,-.1),Vector3(run*.8,.16,d*.86),SNOW,t)
		b.box(o+Vector3(s*w*.25,y+rise*.5+.02,d*.5+.06),Vector3(run+.8,.5,.14),edge,t)

# Çim damlı kulübe.
static func turf(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=c.pad(q)-Vector3.UP*.1
	var n=2 if q.size.x>12. else 1
	var u=(q.size.x-1.8)/n
	var d=q.size.y-4.
	for i in n:
		var m=o+Vector3((i-(n-1)*.5)*u,0.,-.8)
		var h=high*.44
		var col=WALL[(k+i)%4]
		b.box(m+Vector3.UP*h*.5,Vector3(u-1.,h,d),col)
		b.tri(m+Vector3(-u*.5+.5,h,d*.5),m+Vector3(u*.5-.5,h,d*.5),m+Vector3(0.,high-1.4,d*.5),col)
		for e in int((u-1.)/.5):b.box(m+Vector3(-u*.5+.75+e*.5,h*.5,d*.5+.02),Vector3(.05,h,.04),col*.8)
		b.box(m+Vector3(0.,h*.45,d*.5+.06),Vector3(1.1,h*.86,.1),Color("e8e4da"))
		for s in [-1.,1.]:
			b.box(m+Vector3(s*u*.27,h*.56,d*.5+.05),Vector3(1.2,1.2,.08),Color("e8e4da"))
			Kit.glow(b,m+Vector3(s*u*.27,h*.56,d*.5+.1),Vector3(.94,.94,.06),Color("ffce7a"),Basis.IDENTITY,.8)
			# Yandan yere inen çim yığını.
			b.box(m+Vector3(s*(u*.5-.2),h*.36,0.),Vector3(1.1,h*.9,d*.94),Color("5f6a44"),Basis(Vector3.BACK,s*.3))
		ridge(b,m,u-.4,d+.8,h,high-1.4-h,Color("6a7a4a"),Color("e8e4da"))
	c.vents.append([o+Vector3(1.,high,-1.4),.4])
	c.light(o+Vector3(0.,2.4,q.size.y*.5),Color(1.,.76,.44))

# Büyük hamam: kütük salon, buhar bacaları, önünde teras havuzu.
static func bathhouse(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=c.pad(q)-Vector3.UP*.1
	var w=q.size.x-3.
	var d=7.
	var h=high*.42
	var m=o+Vector3(0.,0.,-q.size.y*.5+4.6)
	for y in int(h/.6):
		b.box(m+Vector3(0.,.3+y*.6,0.),Vector3(w+(.5 if y%2==0 else 0.),.54,d),WOOD[y%2])
	for i in 5:
		var x=-w*.38+i*w*.19
		if i==2:
			b.box(m+Vector3(x,h*.42,d*.5+.1),Vector3(2.,h*.8,.14),WOOD[2])
			Kit.glow(b,m+Vector3(x,h*.42,d*.5+.18),Vector3(1.4,h*.6,.06),Color("ffbe6a"),Basis.IDENTITY,.8)
		else:Kit.glow(b,m+Vector3(x,h*.55,d*.5+.06),Vector3(1.6,1.4,.1),Color("ffce7a"),Basis.IDENTITY,.8)
	# Uzunlamasına çatı.
	var hz=d*.5+1.
	var top=high-1.2
	for s in [-1.,1.]:
		var a=m+Vector3(-w*.5-.8,h,s*hz)
		var e=m+Vector3(w*.5+.8,h,s*hz)
		var r0=m+Vector3(-w*.5-.8,top,0.)
		var r1=m+Vector3(w*.5+.8,top,0.)
		if s>0.:b.quad(a,e,r1,r0,SNOW)
		else:b.quad(e,a,r0,r1,SNOW*.84)
		b.box((a+e)*.5,Vector3(w+1.7,.4,.3),WOOD[0])
	for s in [-1.,1.]:
		b.tri(m+Vector3(s*w*.5,h,-hz*.9*s),m+Vector3(s*w*.5,h,hz*.9*-s+hz*1.8*s),m+Vector3(s*w*.5,top-.2,0.),WOOD[1])
		b.box(m+Vector3(s*w*.3,top+.2,0.),Vector3(1.6,1.6,1.6),WOOD[2])
		b.box(m+Vector3(s*w*.3,top+1.1,0.),Vector3(2.2,.2,2.2),SNOW)
		c.vents.append([m+Vector3(s*w*.3,top+1.6,0.),1.])
	b.box(m+Vector3(0.,h+.7,hz+.1),Vector3(8.,1.2,.2),WOOD[2])
	Kit.words(b,"STEAMHOLT",m+Vector3(0.,h+.7,hz+.24),.8,Color("ffd890"),Basis.IDENTITY,.9)
	var t=o+Vector3(0.,0.,q.size.y*.5-3.2)
	b.box(t+Vector3.UP*.3,Vector3(w,.6,5.),WOOD[1])
	warm(b,t+Vector3.UP*.62,Vector3(w-3.,.06,3.4))
	for i in 5:
		var p=t+Vector3(-w*.32+i*w*.16,.6,.4*sin(i*2.))
		b.box(p+Vector3.UP*.3,Vector3(.36,.4,.36),Color("d8a078"))
		b.box(p+Vector3.UP*.54,Vector3(.4,.16,.4),[Color("4a3428"),Color("e8e4da")][i%2])
	for i in 2:c.vents.append([t+Vector3(-3.+i*6.,1.,0.),.8])
	c.light(t+Vector3(0.,2.,1.),Color(.5,1.,.9))
	c.light(m+Vector3(0.,3.,d*.5+2.),Color(1.,.76,.44))

# Fıçı sauna ve sıcak küvetler.
static func barrels(c,q:Rect2,k:int):
	var b=c.at(q.get_center())
	var o=c.pad(q)-Vector3.UP*.1
	var p=o+Vector3(-1.8,1.7,-1.2)
	var t=Basis(Vector3.UP,.24)
	b.rod(p-t.z*2.4,p+t.z*2.4,1.6,WOOD[k%3],14)
	for e in [-1.7,0.,1.7]:b.rod(p+t.z*(e-.1),p+t.z*(e+.1),1.65,Kit.DARK,14,-1.,false)
	b.box(p+t*Vector3(0.,-.2,2.44),Vector3(1.,1.9,.1),WOOD[2],t)
	Kit.glow(b,p+t*Vector3(0.,.3,2.5),Vector3(.6,.6,.06),Color("ffb85a"),t,1.)
	b.box(p+Vector3.UP*1.6,Vector3(1.6,.24,4.4),SNOW,t)
	b.rod(p+t*Vector3(.4,1.4,-1.4),p+t*Vector3(.4,2.4,-1.4),.18,Kit.DARK,7)
	for x in [-.9,.9]:
		for z in [-1.6,1.6]:b.box(p+t*Vector3(x,-1.5,z),Vector3(.4,.7,.5),WOOD[2],t)
	c.vents.append([p+t*Vector3(.4,2.8,-1.4),.5])
	var m=o+Vector3(2.2,0.,1.2)
	b.rod(m,m+Vector3.UP*1.1,1.5,WOOD[1],14)
	for y in [.2,.8]:b.rod(m+Vector3.UP*y,m+Vector3.UP*(y+.12),1.55,Kit.DARK,14)
	warm(b,m+Vector3.UP*1.12,Vector3(2.1,.06,2.1))
	for s in [-.6,.6]:
		b.box(m+Vector3(s,1.4,.1),Vector3(.36,.4,.36),Color("d8a078"))
		b.box(m+Vector3(s,1.64,.1),Vector3(.4,.16,.4),Color("4a3428") if s<0. else Color("c89a4a"))
	c.vents.append([m+Vector3.UP*1.5,.6])
	c.light(m+Vector3(0.,2.2,1.),Color(.9,.94,.7))
