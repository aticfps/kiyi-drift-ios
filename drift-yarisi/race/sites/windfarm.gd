extends RefCounted
# Rüzgâr çiftliği: dev türbinler, renk renk lale şeritleri, yel değirmenleri, seralar, çiftlikler,
# kanallar, koyunlar ve inekler.
const Kit=preload("res://world/kit.gd")
const L=preload("res://world/land.gd")
const Motorway=preload("res://race/sites/motorway.gd")
const TULIP:=[Color("d8324a"),Color("f0b82e"),Color("e86aa8"),Color("8a4fc0"),Color("f0ece0"),Color("f07a2c")]
const GREEN:=[Color("5f9a48"),Color("6faa50"),Color("558a42")]

static func build(c):
	var rng=c.rng
	var track=c.track
	c.lamps(36.,1.,9.)
	var stops=[0]
	c.pack([[44.,22.]],3.6,3.,.5,func(q,room):
		if stops[0]>=2:return null
		if room<6.8 or not c.apart("stop",q.get_center(),150.):return false
		stops[0]+=1
		Motorway.stop(c,q)
		return true,19.)
	# Yön levhaları düzlüklerde.
	var m=50.
	var i=0
	while m<track.last-40.:
		if absf(track.bend_at(m))<.004 and absf(track.heading(m).x)>.8:
			Motorway.roadside(c,m,i)
			i+=1
			m+=110.
		m+=8.
	var n=[0]
	c.beside([9.,9.],13,3.4,func(q,room,k):
		if room<17.:return false
		Motorway.turbine(c,L.xyz(q.get_center(),-.2),minf(room*.72,20.),k)
		return true,.3)
	c.beside([14.,14.],3,3.4,func(q,room,k):
		if room<11.:return false
		mill(c,q,minf(room,14.),k)
		return true,.1)
	c.beside([26.,17.],5,3.,func(q,room,k):
		if room<6.4:return false
		farm(c,q,minf(room,10.),k)
		return true,.55)
	c.beside([24.,14.],4,3.,func(q,room,_k):
		if room<4.4:return false
		glass(c,q)
		return true,.8)
	c.beside([34.,14.],16,2.2,func(q,_room,k):
		if k%5==4:meadow(c,q)
		else:tulips(c,q)
		return true,.45)
	# Lale tarlaları: önce büyükler; hepsi yola yakın.
	c.pack([[46.,26.],[30.,20.],[20.,13.]],2.4,2.,.9,func(q,_room):
		n[0]+=1
		if n[0]%6==5:meadow(c,q)
		else:tulips(c,q)
		return true,46.,false)
	c.pack([[9.,9.]],4.,20.,.25,func(q,room):
		if room<18. or n[0]>70 or not c.apart("mill",q.get_center(),46.):return false
		Motorway.turbine(c,L.xyz(q.get_center(),-.2),minf(room*.72,20.),rng.randi()%6)
		return true)
	c.sponsors(200.,2.,true,2.2,1.6)

# Şerit şerit laleler: her şeritte yeşil yatak, üstünde benekli renk; kıyısında kanal.
static func tulips(c,q:Rect2):
	var rng=c.rng
	var b=c.at(q.get_center())
	var had=b.tag
	b.tag=Vector2(0.,.16)
	var nz=int(q.size.y/1.7)
	var step=4.
	var nx=int(q.size.x/step)
	var tone=rng.randi()%6
	for r in nz:
		if r%4==0 and r>0:tone=(tone+1+rng.randi()%4)%6
		var z0=q.position.y+r*1.7+.2
		for k in nx:
			var x0=q.position.x+q.size.x*k/nx
			var x1=q.position.x+q.size.x*(k+1)/nx
			var a=L.xyz(Vector2(x0,z0+1.2),.05)
			var d=L.xyz(Vector2(x0,z0+.6),.55)
			var e=L.xyz(Vector2(x1,z0+.6),.55)
			var f=L.xyz(Vector2(x1,z0+1.2),.05)
			var g=L.xyz(Vector2(x0,z0),.05)
			var h=L.xyz(Vector2(x1,z0),.05)
			b.quad(f,e,d,a,GREEN[r%3])
			b.quad(a,d,e,f,GREEN[r%3])
			b.quad(g,d,e,h,GREEN[(r+1)%3])
			var col=TULIP[tone]*rng.randf_range(.9,1.06)
			var up=Vector3(0.,.1,0.)
			var wide=Vector3(0.,0.,.5)
			b.quad(d+up+wide,d+up-wide,e+up-wide,e+up+wide,col)
			for s in 4:
				var p=d.lerp(e,rng.randf())+Vector3(0.,.2,rng.randf_range(-.4,.4))
				b.box(p,Vector3(.5,.2,.3),col.lerp(Color.WHITE,.25) if s%2==0 else col*.8)
	b.tag=had
	# Kanal.
	var y=q.end.y-.6
	for k in nx:
		var x0=q.position.x+q.size.x*k/nx
		var x1=q.position.x+q.size.x*(k+1)/nx
		b.quad(L.xyz(Vector2(x0,y+1.),.09),L.xyz(Vector2(x0,y),.09),L.xyz(Vector2(x1,y),.09),L.xyz(Vector2(x1,y+1.),.09),Color("4f8fb0"))

# Çayır: koyunlar, inekler, çit.
static func meadow(c,q:Rect2):
	var rng=c.rng
	var b=c.at(q.get_center())
	for i in int(q.size.x*q.size.y/42.):
		var p=q.position+q.size*Vector2(rng.randf_range(.08,.92),rng.randf_range(.1,.9))
		beast(b,L.xyz(p),Basis(Vector3.UP,rng.randf()*TAU),i%3==0,rng)
	for z in [q.position.y+.5,q.end.y-.5]:
		var x=q.position.x+.5
		while x<q.end.x-3.:
			var u=L.xyz(Vector2(x,z))
			var v=L.xyz(Vector2(x+3.,z))
			b.rod(u,u+Vector3.UP*1.1,.09,Color("e8e4da"),4)
			for h in [.5,.95]:b.rod(u+Vector3.UP*h,v+Vector3.UP*h,.05,Color("e8e4da"),4)
			x+=3.

static func beast(b,o:Vector3,t:Basis,cow:bool,rng):
	if cow:
		var hide=[Color("f0ece0"),Color("8a5438"),Color("2b2829")][rng.randi()%3]
		b.box(o+Vector3.UP*1.15,Vector3(2.1,.95,.95),hide,t)
		b.box(o+t*Vector3(.3,1.4,0.),Vector3(.8,.5,1.),Color("2b2829") if hide.r>.8 else Color("f0ece0"),t)
		b.box(o+t*Vector3(1.4,1.5,0.),Vector3(.7,.5,.5),hide,t)
		for x in [-.8,.8]:
			for s in [-.3,.3]:b.box(o+t*Vector3(x,.35,s),Vector3(.2,.7,.2),hide*.8,t)
	else:
		b.rod(o+t*Vector3(-.5,.75,0.),o+t*Vector3(.5,.75,0.),.46,Color("f0ece0"),7,.42)
		b.box(o+t*Vector3(.85,.95,0.),Vector3(.44,.36,.32),Color("2b2829"),t)
		for x in [-.35,.35]:
			for s in [-.2,.2]:b.box(o+t*Vector3(x,.2,s),Vector3(.12,.4,.12),Color("2b2829"),t)

# Yel değirmeni: sekizgen gövde, sazdan şapka, dört kafesli kanat.
static func mill(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var body=[Color("a5583f"),Color("3f6a52"),Color("e6dcc6")][k%3]
	var tall=high*.62
	b.rod(o,o+Vector3.UP*tall*.36,3.7,Color("a5583f"),8,3.4)
	b.rod(o+Vector3.UP*tall*.36,o+Vector3.UP*(tall*.36+.2),4.7,Color("8a6846"),8)
	for i in 8:
		var a=TAU*(i+.5)/8.
		var e=TAU*(i+1.5)/8.
		b.rod(o+Vector3(cos(a)*4.5,tall*.36+1.,sin(a)*4.5),o+Vector3(cos(e)*4.5,tall*.36+1.,sin(e)*4.5),.06,Color("f0ece0"),4)
		b.rod(o+Vector3(cos(a)*4.5,tall*.36,sin(a)*4.5),o+Vector3(cos(a)*4.5,tall*.36+1.,sin(a)*4.5),.06,Color("f0ece0"),4)
	b.rod(o+Vector3.UP*tall*.36,o+Vector3.UP*tall,3.2,body,8,2.)
	b.rod(o+Vector3.UP*tall,o+Vector3.UP*(tall+.3),2.3,Color("f0ece0"),8)
	b.rod(o+Vector3.UP*(tall+.3),o+Vector3.UP*(tall+2.1),2.2,Color("6a5240"),8,.5)
	Kit.glow(b,o+Vector3(0.,tall*.2,3.4),Vector3(1.3,1.8,.4),Color("ffd28a"),Basis.IDENTITY,.4)
	Kit.glow(b,o+Vector3(0.,tall*.68,2.5),Vector3(.8,.9,.3),Color("ffd28a"),Basis.IDENTITY,.4)
	var hub=Node3D.new()
	hub.position=o+Vector3(0.,tall+.7,3.)
	hub.rotation.x=-.24
	c.add_child(hub)
	var w=c.batch()
	w.rod(Vector3(0.,0.,-1.2),Vector3(0.,0.,.3),.3,Color("6a4a3a"),7)
	var r=minf(tall*.86,6.6)
	for i in 4:
		var t=Basis(Vector3.BACK,PI*.5*i)
		w.box(t*Vector3(0.,r*.5,0.),Vector3(.2,r,.16),Color("5a3c30"),t)
		w.quad(t*Vector3(.1,r*.2,.04),t*Vector3(1.5,r*.2,.1),t*Vector3(1.5,r,.1),t*Vector3(.1,r,.04),Color("f0e6d0"))
		for j in 6:w.box(t*Vector3(.75,r*(.2+.16*j),.12),Vector3(1.5,.09,.06),Color("8a6246"),t)
		for x in [.55,1.05,1.5]:w.box(t*Vector3(x,r*.6,.12),Vector3(.07,r*.8,.05),Color("8a6246"),t)
	w.put(hub,c.objects)
	c.spinners.append([hub,-.7])
	for i in 3:b.box(o+Vector3(4.4+i*.5,.35,3.4+i*.6),Vector3(.9,.6,.6),Color("e0d3b4"),Basis(Vector3.UP,i))
	c.light(o+Vector3(0.,2.4,5.6),Color(1.,.84,.56))

# Çiftlik: kırmızı ambar, ev, silolar, traktör, balyalar.
static func farm(c,q:Rect2,high:float,k:int):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var barn=[Color("b03a2c"),Color("3f6f8a"),Color("a5402f")][k%3]
	var h=o+Vector3(-6.,0.,-2.6)
	var wall=minf(high*.42,3.6)
	b.box(h+Vector3.UP*wall*.5,Vector3(12.,wall,8.),barn)
	# Kırık çatı: iki eğim.
	for s in [-1.,1.]:
		b.quad(h+Vector3(-6.4,wall-.2,s*4.4),h+Vector3(-6.4,wall+1.7,s*2.6),h+Vector3(6.4,wall+1.7,s*2.6),h+Vector3(6.4,wall-.2,s*4.4),Color("6f7780")*(1. if s>0. else .85))
		b.quad(h+Vector3(-6.4,wall+1.7,s*2.6),h+Vector3(-6.4,wall+2.5,0.),h+Vector3(6.4,wall+2.5,0.),h+Vector3(6.4,wall+1.7,s*2.6),Color("858d95")*(1. if s>0. else .88))
	for e in [-1.,1.]:
		b.tri(h+Vector3(e*6.,wall,-4.),h+Vector3(e*6.,wall+2.4,0.),h+Vector3(e*6.,wall,4.),barn)
		b.tri(h+Vector3(e*6.,wall,4.),h+Vector3(e*6.,wall+2.4,0.),h+Vector3(e*6.,wall,-4.),barn)
	for x in [-3.4,3.4]:
		b.box(h+Vector3(x,wall*.45,4.04),Vector3(2.8,wall*.9,.1),Color("f0ece0"))
		b.box(h+Vector3(x,wall*.45,4.08),Vector3(2.5,wall*.8,.1),barn*.85)
		for s in [-1.,1.]:b.box(h+Vector3(x,wall*.45,4.14),Vector3(3.2,.16,.05),Color("f0ece0"),Basis(Vector3.BACK,s*.75))
	Kit.hut(b,o+Vector3(7.4,0.,-3.4),Basis.IDENTITY,Vector3(7.,3.2,5.4),Color("f0e6d2"),Color("b0563c"),rng)
	for i in 2:
		var p=o+Vector3(1.6+i*.1,0.,-6.4+i*3.)
		Kit.tank(b,p,1.3,minf(high-1.,7.5),Color("d5d9dc"))
	# Traktör ve balyalar.
	var t=o+Vector3(4.,0.,3.4)
	for s in [-1.,1.]:
		b.rod(t+Vector3(-.9,.95,s*.7),t+Vector3(-.9,.95,s*1.2),.95,Color("1c1c1f"),10)
		b.rod(t+Vector3(-.9,.95,s*1.2),t+Vector3(-.9,.95,s*1.24),.5,Color("f0c83a"),8)
		b.rod(t+Vector3(1.4,.5,s*.6),t+Vector3(1.4,.5,s*.95),.5,Color("1c1c1f"),8)
	b.box(t+Vector3(.8,1.3,0.),Vector3(2.2,.8,1.),Color("3a8a3f"))
	b.box(t+Vector3(-.9,2.,0.),Vector3(1.4,1.4,1.3),Color("22303a"))
	b.box(t+Vector3(-.9,2.8,0.),Vector3(1.7,.14,1.6),Color("3a8a3f"))
	for i in 7:
		var p=o+Vector3(-10.+(i%4)*1.7,.7,5.4+1.5*int(i/4.))
		b.rod(p-Vector3(0.,0.,.6),p+Vector3(0.,0.,.6),.72,Color("d8b45c"),10)
	for i in 3:beast(b,o+Vector3(8.+i*1.7,0.,3.+i%2*2.),Basis(Vector3.UP,i*2.),i==0,rng)
	c.light(h+Vector3(0.,2.6,6.),Color(1.,.84,.56))

# Seralar: camın altında renkli çiçek sıraları.
static func glass(c,q:Rect2):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var n=4
	var w=(q.size.x-2.)/n
	var deep=q.size.y-3.
	for i in n:
		var p=o+Vector3(-q.size.x*.5+1.+w*(i+.5),0.,-.4)
		b.box(p+Vector3.UP*.06,Vector3(w-.2,.12,deep),Color("6a5240"))
		for r in 3:b.box(p+Vector3((r-1)*w*.27,.5,0.),Vector3(w*.17,.7,deep-.8),TULIP[(i*2+r)%6])
		# Cam: açık renkli çıtalar; arası boş ki çiçekler görünsün.
		var k=int(deep/1.6)
		for j in k+1:
			var z=-deep*.5+deep*j/k
			for s in [-1.,1.]:
				b.rod(p+Vector3(s*w*.48,0.,z),p+Vector3(s*w*.48,2.2,z),.05,Color("eef4f4"),4)
				b.rod(p+Vector3(s*w*.48,2.2,z),p+Vector3(0.,3.3,z),.05,Color("eef4f4"),4)
		for s in [-1.,0.,1.]:b.box(p+Vector3(s*w*.48,2.2 if s!=0. else 3.3,0.),Vector3(.12,.12,deep),Color("eef4f4"))
		for s in [-1.,1.]:b.box(p+Vector3(s*w*.25,2.75,0.),Vector3(.07,.07,deep),Color("d0e4e8"))
		Kit.glow(b,p+Vector3(0.,2.,0.),Vector3(.14,.08,deep-1.),Color("ffd6f0"),Basis.IDENTITY,.6)
	c.light(o+Vector3(-5.,2.,0.),Color(1.,.8,.95))
	c.light(o+Vector3(5.,2.,0.),Color(1.,.8,.95))
