extends RefCounted
# Otomobil fabrikası: robot kollu açık montaj hatları, pres, boya fırını, sıra sıra yeni araba,
# araba taşıyan tırlar, çarpma testi, lastik kuleleri, logolu kule.
const Kit=preload("res://world/kit.gd")
const L=preload("res://world/land.gd")
const Works=preload("res://race/sites/works.gd")
const WHITE:=Color("dfe2e0")
const ORANGE:=Color("f07a1e")
const BLUE:=Color("2f6fa8")
const PAINTS:=[Color("c8372d"),Color("2f6fa8"),Color("f0b63e"),Color("e6e2d8"),Color("3f8a6a"),Color("2b3038"),Color("8a55b8")]

static func build(c):
	var rng=c.rng
	var track=c.track
	c.beside([30.,13.],5,2.6,func(q,room,k):
		if room<6.4:return false
		line(c,q,minf(room,9.),k)
		return true,.3,31)
	c.beside([13.,12.],1,2.6,func(q,room,_k):
		if room<13.:return false
		sign_(c,q,minf(room,25.))
		return true,.5,61)
	c.beside([18.,13.],3,2.6,func(q,room,k):
		if room<7.:return false
		if k%2==0:press(c,q,minf(room,11.))
		else:booth(c,q,minf(room,8.))
		return true,.75,31)
	c.beside([22.,11.],2,2.4,func(q,room,_k):
		if room<4.:return false
		crash(c,q)
		return true,.1,31)
	c.beside([20.,14.],8,2.4,func(q,_room,k):
		lot(c,q,k)
		return true,.6)
	c.beside([14.,7.],6,2.2,func(q,room,k):
		if room<4.2:return false
		if k%2==0:carrier(c,q,k)
		else:shells(c,q,k)
		return true,.9)
	c.pack([[24.,15.],[20.,14.],[14.,8.],[9.,7.]],2.8,1.8,.6,func(q,room):
		if track.beyond(q.get_center())>44.:return false
		if q.size.x>22. and room>7.:Works.hall(c,q,minf(room-2.4,rng.randf_range(6.,9.)))
		elif q.size.x>18.:lot(c,q,rng.randi()%7)
		elif room<4.2:return false
		elif q.size.x>12.:
			if rng.randf()<.5:carrier(c,q,rng.randi()%7)
			else:shells(c,q,rng.randi()%7)
		else:tyres(c,q)
		return true)
	c.lamps(27.,1.2,7.,Color(.96,.98,1.))
	c.along_road(13.,1.8,func(p,out,i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,1.2):return
		var b=c.at(q)
		var t=Basis(Vector3.UP.cross(out),Vector3.UP,out)
		match i%3:
			0:arm(b,p,t,.62,i)
			1:
				for k in 3:
					for j in 3:b.rod(p+t*Vector3(k*1.1-1.1,.02+.34*j,0.),p+t*Vector3(k*1.1-1.1,.32+.34*j,0.),.48,Color("26262a") if j!=1 else Color("313136"),10)
			_:
				b.box(p+Vector3.UP*.8,Vector3(2.2,1.6,1.),WHITE,t)
				b.box(p+Vector3.UP*1.66,Vector3(2.3,.14,1.1),ORANGE,t)
				Kit.glow(b,p+t*Vector3(0.,1.,-.52),Vector3(1.2,.6,.06),Color("6fe0ff"),t,.8)
		c.busy.append([q,1.3]))
	c.sponsors(95.,1.5,true)

# Robot kol: döner taban, iki boğum, kıskaç; ucunda kıvılcım.
static func arm(b,o:Vector3,t:Basis,s:float,k:int):
	var at=func(x:float,y:float,z:float)->Vector3:return o+t*Vector3(x,y,z)*s
	b.rod(at.call(0.,0.,0.),at.call(0.,.6,0.),1.,Kit.DARK,10)
	b.rod(at.call(0.,.6,0.),at.call(0.,1.5,0.),.7,ORANGE,9)
	var e=[at.call(-.9,3.8,0.),at.call(-.3,4.1,0.),at.call(-1.2,3.4,0.)][k%3]
	var w=[at.call(1.7,3.9,.2),at.call(2.1,3.,0.),at.call(1.3,4.5,.3)][k%3]
	b.rod(at.call(0.,1.5,0.),e,.42*s,ORANGE,8,.34*s)
	b.rod(e-t.z*.5*s,e+t.z*.5*s,.5*s,Kit.DARK,9)
	b.rod(e,w,.34*s,ORANGE*1.06,8,.22*s)
	b.rod(w-t.z*.3*s,w+t.z*.3*s,.32*s,Kit.DARK,8)
	var tip=w+Vector3.DOWN*1.*s
	b.rod(w,tip,.16*s,Kit.STEEL,6)
	for z in [-1.,1.]:b.box(tip+t.z*z*.24*s,Vector3(.16,.5,.12)*s,Kit.DARK,t)
	if k%2==0:
		for i in 5:Kit.glow(b,tip-Vector3.UP*.3*s+Vector3(sin(i*2.4)*.5,-.2*(i%3),cos(i*2.4)*.5)*s,Vector3.ONE*.16*s,Color("fff0b0") if i%2==0 else Color("bfe6ff"),Basis(Vector3.UP,i),1.)

# Boyasız kaporta.
static func shell(b,p:Vector3,t:Basis,col:Color):
	b.box(p+Vector3.UP*.42,Vector3(4.2,.5,1.7),col,t)
	for x in [-1.3,1.3]:
		for s in [-1.,1.]:b.rod(p+t*Vector3(x,.24,s*.8),p+t*Vector3(x,.24,s*.88),.4,Kit.DARK,8)
	for s in [-1.,1.]:
		for x in [[1.,.45],[-.2,-.2],[-1.5,-1.]]:b.rod(p+t*Vector3(x[0],.66,s*.78),p+t*Vector3(x[1],1.26,s*.6),.07,col*1.08,4)
		b.rod(p+t*Vector3(.45,1.26,s*.6),p+t*Vector3(-1.,1.26,s*.6),.07,col*1.08,4)
	b.box(p+t*Vector3(-.3,1.28,0.),Vector3(1.5,.08,1.2),col*1.05,t)

# Montaj hattı: açık yanlı hal, bantta ilerleyen kaportalar, iki sıra robot.
static func line(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var w=q.size.x-2.
	var d=q.size.y-2.
	var h=high-1.4
	b.box(o+Vector3.UP*.06,Vector3(w,.14,d),Color("b9bdb8"))
	b.box(o+Vector3(0.,h*.5,-d*.5+.2),Vector3(w,h,.4),WHITE)
	b.box(o+Vector3(0.,h*.8,-d*.5+.42),Vector3(w,.6,.06),BLUE)
	for i in 5:
		var x=-w*.5+.4+(w-.8)*i/4.
		for z in [-1.,1.]:b.box(o+Vector3(x,h*.5,z*(d*.5-.3)),Vector3(.4,h,.4),BLUE)
		b.box(o+Vector3(x,h,0.),Vector3(.4,.5,d),BLUE)
	# Dam yarım: içi yukarıdan görünür.
	b.box(o+Vector3(0.,h+.4,-d*.5+1.4),Vector3(w+.6,.3,3.4),WHITE*.94)
	for i in 6:Kit.glow(b,o+Vector3(-w*.42+i*w*.168,h+.2,-d*.5+3.3),Vector3(w*.12,.14,.4),Color("f4fbff"),Basis.IDENTITY,.8)
	b.box(o+Vector3(0.,h+.3,d*.5-.3),Vector3(w+.6,.7,.4),BLUE)
	Kit.words(b,["LINE %d"%(k+1),"ASSEMBLY","GEARFORD"][k%3],o+Vector3(-w*.3,h+.3,d*.5-.08),.5,WHITE)
	b.box(o+Vector3(0.,.4,.6),Vector3(w-1.,.5,2.4),Color("4a5058"))
	for i in 14:b.box(o+Vector3(-w*.46+i*w*.07,.67,.6),Vector3(.12,.04,2.4),Color("e0a92e"))
	for i in 5:
		var p=o+Vector3(-w*.38+i*w*.19,.68,.6)
		if i<3:shell(b,p,Basis.IDENTITY,Color("aab0b4"))
		else:Kit.car(b,p-Vector3.UP*.02,Basis.IDENTITY,PAINTS[(k+i)%7],c.rng)
	for i in 4:
		arm(b,o+Vector3(-w*.29+i*w*.19,.1,-1.9),Basis(Vector3.UP,-PI*.5+.5*(i%2)),.86,i+k)
		if i%2==0:arm(b,o+Vector3(-w*.29+i*w*.19,.1,3.),Basis(Vector3.UP,PI*.5-.3),.7,i+k+1)
	c.light(o+Vector3(0.,3.,d*.5),Color(.94,.98,1.))

static func sign_(c,q:Rect2,high:float):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	Kit.block(b,o,Vector3(11.,4.4,10.),WHITE,Kit.OFFICE,c.rng)
	b.box(o+Vector3.UP*high*.5,Vector3(3.,high,3.),WHITE)
	for s in [-1.,1.]:Kit.glow(b,o+Vector3(s*1.54,high*.5,1.54),Vector3(.14,high-1.,.14),ORANGE,Basis.IDENTITY,.8)
	# Dönen dişli.
	var hub=Node3D.new()
	hub.position=o+Vector3(0.,high-2.6,1.9)
	c.add_child(hub)
	var w=c.batch()
	w.rod(Vector3(0.,0.,-.3),Vector3(0.,0.,.3),2.3,ORANGE,16)
	w.rod(Vector3(0.,0.,.3),Vector3(0.,0.,.36),1.2,WHITE,14)
	for i in 10:w.box(Basis(Vector3.BACK,TAU*i/10.)*Vector3(0.,2.6,0.),Vector3(.8,.9,.5),ORANGE,Basis(Vector3.BACK,TAU*i/10.))
	w.put(hub,c.objects)
	c.spinners.append([hub,.06])
	Kit.words(b,"GEARFORD",o+Vector3(0.,5.6,5.1),1.4,ORANGE,Basis.IDENTITY,1.)

# Sac presi: iki sütun arasında inen koca kafa, rulolar, damgalı kapılar.
static func press(c,q:Rect2,high:float):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var h=high-1.
	b.box(o+Vector3(-2.,.6,-1.),Vector3(9.,1.2,7.),Kit.DARK)
	for s in [-1.,1.]:b.box(o+Vector3(-2.+s*3.8,h*.5,-1.),Vector3(1.4,h,5.),Color("3f7a6a"))
	b.box(o+Vector3(-2.,h-.9,-1.),Vector3(9.,1.8,5.4),Color("3f7a6a")*1.08)
	b.box(o+Vector3(-2.,h*.56,-1.),Vector3(5.8,1.6,4.4),Color("e0a92e"))
	for s in [-1.,1.]:b.rod(o+Vector3(-2.+s*1.8,h*.56,-1.),o+Vector3(-2.+s*1.8,h-1.,-1.),.4,Color("c9d2d6"),8)
	b.box(o+Vector3(-2.,1.3,-1.),Vector3(4.6,.2,3.2),Color("c9d2d6"))
	Kit.words(b,"800 T",o+Vector3(-2.,h-.9,1.76),1.1,WHITE)
	for i in 3:
		var p=o+Vector3(5.4,1.+1.7*(i/2),-3.+(i%2)*2.4+1.2*(i/2))
		b.rod(p-Vector3(.9,0.,0.),p+Vector3(.9,0.,0.),1.,Color("b9c2c6"),13)
		b.rod(p+Vector3(.9,0.,0.),p+Vector3(.94,0.,0.),.4,Kit.DARK,9)
	for i in 8:b.box(o+Vector3(-6.+i*.36,1.1,4.2),Vector3(.12,1.7,2.2),Color("c9d2d6")*(1. if i%2==0 else .9),Basis(Vector3.BACK,.14))
	c.light(o+Vector3(-2.,3.,4.),Color(1.,.9,.7))

# Boya fırını: cam tünel, içinden renk renk çıkan arabalar.
static func booth(c,q:Rect2,high:float):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var h=minf(high-2.4,4.6)
	b.box(o+Vector3(-3.,h*.5,-2.4),Vector3(10.,h,5.),WHITE)
	for i in 5:Kit.glow(b,o+Vector3(-7.+i*2.,h*.52,.14),Vector3(1.7,h*.66,.08),PAINTS[i]*1.15,Basis.IDENTITY,.7)
	b.box(o+Vector3(-3.,h+.15,-2.4),Vector3(10.6,.3,5.6),BLUE)
	for i in 3:
		b.rod(o+Vector3(-6.+i*3.,h,-3.),o+Vector3(-6.+i*3.,h+1.9,-3.),.5,Kit.STEEL,9)
		b.rod(o+Vector3(-6.+i*3.,h+1.9,-3.),o+Vector3(-6.+i*3.,h+2.2,-3.),.7,Kit.STEEL*.8,9)
	c.vents.append([o+Vector3(-3.,h+2.6,-3.),.5])
	b.box(o+Vector3(4.6,.3,-2.4),Vector3(5.4,.4,2.8),Color("4a5058"))
	Kit.car(b,o+Vector3(4.6,.5,-2.4),Basis.IDENTITY,PAINTS[1],c.rng)
	for i in 3:Kit.car(b,o+Vector3(-5.4+i*5.2,0.,3.4),Basis.IDENTITY,PAINTS[(i+2)%7],c.rng)
	Kit.words(b,"PAINT",o+Vector3(-3.,h+.2,.5),.9,ORANGE,Basis(Vector3.RIGHT,-.4),1.)
	c.light(o+Vector3(-3.,2.6,3.),Color(1.,.95,.9))

# Çarpma testi: burnu ezik araba, mankenler, sarı siyah duvar, projektörler.
static func crash(c,q:Rect2):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	b.box(o+Vector3(0.,.05,0.),Vector3(20.,.1,8.),Color("c9ccc6"))
	for i in 10:b.box(o+Vector3(-9.+i*2.,.11,0.),Vector3(1.,.02,.24),ORANGE)
	b.box(o+Vector3(8.4,1.6,0.),Vector3(2.,3.2,6.),Color("8b8b88"))
	for i in 6:b.box(o+Vector3(7.36,.3+.5*i,0.),Vector3(.1,.5,6.),Color("f0c02e") if i%2==0 else Color("26272b"))
	Kit.car(b,o+Vector3(4.8,0.,0.),Basis(Vector3.BACK,-.06),PAINTS[2],c.rng)
	for i in 9:b.box(o+Vector3(6.6+.3*sin(i*2.),.3+.12*i,-1.4+i*.34),Vector3(.6,.2,.5),PAINTS[2]*(.8+.05*i),Basis(Vector3(.3,1.,.6).normalized(),i))
	Kit.car(b,o+Vector3(-5.,0.,0.),Basis.IDENTITY,WHITE,c.rng)
	for i in 3:
		var p=o+Vector3(-1.6+i*1.2,0.,3.)
		b.box(p+Vector3.UP*.5,Vector3(.4,1.,.34),Color("e8b83a"))
		b.box(p+Vector3.UP*1.24,Vector3(.32,.36,.32),Color("e8b83a"))
		b.box(p+Vector3(.09,1.32,.17),Vector3(.14,.14,.02),Kit.DARK)
	for x in [-8.,2.]:
		b.rod(o+Vector3(x,0.,-3.6),o+Vector3(x,3.6,-3.6),.09,Kit.STEEL,5)
		Kit.glow(b,o+Vector3(x,3.7,-3.4),Vector3(1.4,.7,.2),Color("f4fbff"),Basis(Vector3.RIGHT,.5),.9)
		c.light(o+Vector3(x,3.,0.),Color(.94,.98,1.))

# Bitmiş arabaların beklediği saha: sıra sıra, sırası tek renk.
static func lot(c,q:Rect2,k:int):
	var b=c.at(q.get_center())
	var rows=int(q.size.y/5.2)
	var n=int((q.size.x-1.)/2.7)
	for r in rows:
		for i in n:
			var p=q.position+Vector2(1.8+i*2.7,q.size.y*(r+.5)/rows)
			if (i*7+r*3+k)%11==0:continue
			Kit.car(b,L.xyz(p),Basis(Vector3.UP,PI*.5),PAINTS[(k+r*2+int(i/4.))%7],c.rng)

# İki katlı araba tırı.
static func carrier(c,q:Rect2,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	for x in [5.,-1.4,-2.7,-4.]:
		for s in [-1.,1.]:b.rod(o+Vector3(x,.5,s*1.02-.18),o+Vector3(x,.5,s*1.02+.18),.5,Color("1c1c1f"),8)
	b.box(o+Vector3(5.2,1.7,0.),Vector3(2.1,2.2,2.4),[ORANGE,BLUE,Color("c8372d")][k%3])
	b.box(o+Vector3(5.7,2.2,0.),Vector3(1.2,.76,2.44),Color("1f2a33"))
	for y in [.95,2.75]:b.box(o+Vector3(-1.,y,0.),Vector3(10.4,.18,2.4),Kit.STEEL)
	for x in [-6.,-2.6,.8,4.]:
		for s in [-1.,1.]:b.rod(o+Vector3(x,.9,s*1.16),o+Vector3(x,3.5,s*1.16),.08,Kit.STEEL*1.2,4)
	for i in 4:Kit.car(b,o+Vector3(-3.8+(i%2)*4.9,1.05 if i<2 else 2.85,0.),Basis.IDENTITY,PAINTS[(k*2+i)%7],c.rng)

# Kaporta rafları ve kapı askıları.
static func shells(c,q:Rect2,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	for x in [-5.6,0.,5.6]:
		for z in [-1.3,1.3]:b.rod(o+Vector3(x,0.,z),o+Vector3(x,3.8,z),.1,BLUE,4)
	for r in 2:
		b.box(o+Vector3(0.,.16+1.8*r,0.),Vector3(11.4,.16,2.8),BLUE)
		for i in 2:shell(b,o+Vector3(-2.8+i*5.6,.24+1.8*r,0.),Basis.IDENTITY,Color("aab0b4") if (i+r+k)%3!=0 else PAINTS[k%7])

static func tyres(c,q:Rect2):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	for i in 9:
		var p=o+Vector3(-2.8+(i%3)*2.6,0.,-1.6+int(i/3.)*1.7)
		for j in 4+(i*5)%4:b.rod(p+Vector3.UP*(j*.36),p+Vector3.UP*(j*.36+.32),.72,Color("27272b") if j%2==0 else Color("313136"),10)
