extends RefCounted
# Uçak mezarlığı: çölde sıra sıra emekli uçaklar, kesilmiş gövdeler, motorlar, kuyruklar.
const Kit=preload("res://world/kit.gd")
const L=preload("res://world/land.gd")
const Field=preload("res://race/sites/airfield.gd")
const Desert=preload("res://race/sites/desert.gd")
const Flora=preload("res://world/flora.gd")
const FADED:=[Color("a85a4a"),Color("5a7f98"),Color("b89a5a"),Color("6a8f84"),Color("7a6f8c"),Color("8d8f92")]

static func build(c):
	var rng=c.rng
	var track=c.track
	var done=[0,0,0]
	c.pack([[28.,22.]],3.4,4.,.25,func(q,room):
		if done[0]>=4:return null
		if room<9.5 or track.beyond(q.get_center())>20. or not c.share("hangar",q.get_center(),4,120.):return false
		done[0]+=1
		Field.hangar(c,q,done[0]+3)
		return true,20.)
	# Uçaklar: aynı yöne bakan sıralar; kimi motorsuz, kimi kanatsız.
	c.pack([[30.,28.],[22.,21.]],1.6,1.,.66,func(q,room):
		var big=q.size.x>25.
		var k=1. if big else .72
		if room<8.8*k or done[1]>=30:return false
		done[1]+=1
		wreck(c,q,k,done[1])
		return true,30.)
	c.pack([[13.,8.],[9.,6.]],2.4,1.4,.7,func(q,room):
		var p=q.get_center()
		var o=L.xyz(p)
		var b=c.at(p)
		var kind=done[2]%6
		done[2]+=1
		if kind==0 and room>4.6:section(b,o,rng)
		elif kind==1:engines(b,o,rng)
		elif kind==2 and room>5.5:fin(b,o,rng)
		elif kind==3 and room>3.4:nose(b,o,rng)
		elif kind==4:heap(b,o,rng)
		elif room>2.:
			for i in 3:Kit.car(b,o+Vector3(-3.+i*3.,-.1,0.),Basis(Vector3.UP,PI*.5+rng.randf_range(-.2,.2)),FADED[rng.randi()%6]*.8,rng)
		else:return false
		return true)
	# Kuru çalılar ve taşlar.
	var molds=[]
	for look in 3:molds.append([c.mesh_of(func(b,d):Desert.cactus(b,d,[0,1,2][look]),look+7),[],true])
	for look in 3:molds.append([c.mesh_of(func(b,d):Flora.rock(b,d,Vector3.ZERO,1.,.7,3),look+55),[],true])
	for look in 2:molds.append([c.mesh_of(func(b,d):Flora.thicket(b,d,Flora.THORN),look+31),[],true])
	for i in 900:
		var p=track.box.position+Vector2(rng.randf_range(-46.,track.box.size.x+46.),rng.randf_range(-46.,track.box.size.y+46.))
		var kind=[0,1,2,3,4,5,6,7,6,7][i%10]
		var k=rng.randf_range(.5,1.) if kind<3 else (rng.randf_range(.4,1.6) if kind<6 else rng.randf_range(.5,1.))
		if not c.empty(p,.9) or not c.clear_of(p,3.*k if kind<3 else k) or track.beyond(p)<k+1.:continue
		molds[kind][1].append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU)*Basis.from_scale(Vector3.ONE*k),L.xyz(p,-.08)))
		c.busy.append([p,.7])
	c.plant(molds)
	c.lamps(66.,1.2,7.)
	c.sponsors(85.,1.4,false,1.4,.8)

static func wreck(c,q:Rect2,k:float,i:int):
	var rng=c.rng
	var p=q.get_center()
	var o=L.xyz(p)
	var b=c.at(p)
	b.box(o+Vector3.UP*.02,Vector3(q.size.x-2.,.1,q.size.y-2.),Color("a08a68"))
	var turn=Basis(Vector3.UP,(0. if int(p.y/40.)%2==0 else PI)+rng.randf_range(-.08,.08))
	var from=b.verts.size()
	Kit.plane(b,o+Vector3.UP*.1+turn.x*1.6*k,turn,k,FADED[i%6],i%4==3)
	# Güneşte solmuş: her üçgenin rengi biraz başka, bazıları sökülmüş sac.
	var dust=[Color("cfc0a0"),Color("b9ab90"),Color("a89a84")][i%3]
	for v in range(from,b.verts.size(),3):
		var worn=.22+.2*rng.randf()
		for e in 3:b.colors[v+e]=Color(b.colors[v+e].lerp(dust,worn),b.colors[v+e].a)
	# Motor kapaklarında kırmızı örtü, tekerleğin altında takoz, altında gölge gibi yağ.
	if i%4!=3:
		for s in [-1.,1.]:b.rod(o+turn*Vector3((1.6+1.6)*k+1.3*k,1.45*k,s*4.9*k),o+turn*Vector3((1.6+1.6)*k+1.42*k,1.45*k,s*4.9*k),.7*k,Color("c8372d"),8)
	if i%3==0:
		for n in 5:b.box(o+turn*Vector3(rng.randf_range(-9.,9.)*k,.14,rng.randf_range(-7.,7.)*k),Vector3(rng.randf_range(.6,2.),.08,rng.randf_range(.4,1.2)),Color("b4b7b8")*rng.randf_range(.7,1.),Basis(Vector3.UP,rng.randf()*TAU))
	if i%5==1:
		for s in 6:b.box(o+turn*Vector3(6.*k,.3+s*.36*k,(2.+s*.34)*k),Vector3(1.4,.1,.5),Color("d8a13a"),turn)

# Kesilmiş gövde: içi görünür.
static func section(b,o:Vector3,rng):
	var turn=Basis(Vector3.UP,rng.randf_range(-.5,.5))
	var r=1.7
	var m=o+Vector3.UP*(r-.1)
	var col=FADED[rng.randi()%6]
	b.rod(m-turn.x*4.4,m+turn.x*4.4,r,Color("ded8c8"),14,-1.,false)
	for s in [-1.,1.]:
		b.rod(m+turn.x*s*4.4,m+turn.x*s*4.42,r*.93,Color("2b2d31"),14)
		b.rod(m+turn.x*s*4.36,m+turn.x*s*4.5,r+.05,Color("9a9d9c"),14,-1.,false)
		b.box(m+turn*Vector3(0.,.2,s*r*.985),Vector3(8.6,.32,.08),col,turn)
		for k in 7:b.box(m+turn*Vector3(-3.6+k*1.2,.72,s*r*.92),Vector3(.4,.4,.08),Kit.DARK,turn)
	for k in [-3.,3.]:b.box(o+turn*Vector3(k,.3,0.),Vector3(.6,.7,2.8),Color("7d5b3f"),turn)

static func engines(b,o:Vector3,rng):
	for i in 3:
		var p=o+Vector3(-3.4+i*3.2,1.2,rng.randf_range(-.6,.6))
		var t=Basis(Vector3.UP,PI*.5+rng.randf_range(-.3,.3))
		b.rod(p-t.x*1.3,p+t.x*1.1,.95,[Color("c2c0b6"),Color("9a9d9c"),FADED[i]][i],11,.98,false)
		b.rod(p+t.x*1.1,p+t.x*1.2,1.02,Color("d8d6cc"),11)
		b.rod(p+t.x*1.2,p+t.x*1.24,.84,Color("2b2d31"),11)
		b.rod(p+t.x*1.2,p+t.x*1.5,.26,Color("d8d6cc"),7,.05)
		b.rod(p-t.x*1.3,p-t.x*2.1,.6,Color("6b6a66"),9,.3)
		b.box(p-Vector3.UP*.9,Vector3(1.6,.5,1.4),Color("d8a13a"),t)

static func fin(b,o:Vector3,rng):
	for i in 3:
		var p=o+Vector3(-3.6+i*3.6,0.,rng.randf_range(-1.,1.))
		var col=FADED[(i+rng.randi()%3)%6]
		for z in [0.,.3]:b.quad(p+Vector3(-1.6,.1,z),p+Vector3(.4,4.8,z),p+Vector3(1.8,4.8,z),p+Vector3(1.6,.1,z),col*(1. if z>0. else .8))
		b.box(p+Vector3(1.1,4.8,.15),Vector3(1.5,.12,.34),Color("ded8c8"))
		b.box(p+Vector3(1.1,2.9,.32),Vector3(1.1,.7,.06),Color("ded8c8"))
		b.box(p+Vector3(0.,.2,.15),Vector3(3.6,.4,1.6),Color("7d5b3f"))

static func nose(b,o:Vector3,rng):
	var turn=Basis(Vector3.UP,rng.randf_range(-.4,.4)-PI*.4)
	var m=o+Vector3.UP*1.7
	b.rod(m-turn.x*2.6,m+turn.x*.8,1.75,Color("ded8c8"),14,-1.,false)
	b.rod(m+turn.x*.8,m+turn.x*3.4,1.75,Color("ded8c8"),14,.4)
	b.rod(m-turn.x*2.6,m-turn.x*2.62,1.6,Color("2b2d31"),14)
	b.box(m+turn*Vector3(1.6,.95,0.),Vector3(1.1,.5,1.9),Kit.DARK,turn*Basis(Vector3.BACK,-.5))
	b.box(m+turn*Vector3(-1.,.1,1.72),Vector3(1.,1.9,.1),Color("2b2d31"),turn)

static func heap(b,o:Vector3,rng):
	for k in 26:
		var a=Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(.2,3.4)
		b.box(o+Vector3(a.x,maxf(.2,1.7-a.length()*.45),a.y),Vector3(rng.randf_range(.5,2.2),.1,rng.randf_range(.4,1.1)),[Color("c2c0b6"),Color("9a9d9c"),FADED[k%6],Color("7d7a72")][k%4],Basis.from_euler(Vector3(rng.randf()*3.,rng.randf()*6.,rng.randf()*3.)))
