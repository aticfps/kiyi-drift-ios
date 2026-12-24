extends RefCounted
# Hayalet kasaba: sahte cepheli ahşap binalar, tahta kaldırım, kilise, maden kulesi, su kulesi,
# at arabaları, kuyu tulumbaları, kaktüsler.
const Kit=preload("res://world/kit.gd")
const L=preload("res://world/land.gd")
const Flora=preload("res://world/flora.gd")
const Desert=preload("res://race/sites/desert.gd")
const Resort=preload("res://race/sites/resort.gd")
const WOOD:=[Color("9c7350"),Color("86603f"),Color("ab8560"),Color("74543a")]
const PAINT:=[Color("a5402f"),Color("3f7a78"),Color("d2a24a"),Color("e0d3b4"),Color("5d7a9a"),Color("7a8a52")]
const NAMES:=["SALOON","BANK","HOTEL","SHERIFF","GOLD ASSAY","STABLE","GENERAL STORE","BARBER","UNDERTAKER"]

static func build(c):
	var rng=c.rng
	var track=c.track
	c.beside([20.,15.],2,3.,func(q,room,_k):
		if room<11. or Resort.rise(q)>4.6:return false
		headframe(c,q,minf(room,15.))
		return true,.2)
	c.beside([12.,18.],1,2.8,func(q,room,_k):
		if room<10. or Resort.rise(q)>3.6:return false
		church(c,q,minf(room,13.))
		return true,.55)
	c.beside([22.,12.],9,2.4,func(q,room,k):
		if room<6. or Resort.rise(q)>3.2:return false
		street(c,q,minf(room,9.),k)
		return true)
	c.beside([7.,7.],6,2.4,func(q,room,k):
		if room<7.6 or Resort.rise(q)>2.4:return false
		if k%2==0:Desert.pump(c,L.xyz(q.get_center()))
		else:water(c,q,minf(room,11.),k)
		return true,.3)
	c.pack([[22.,12.],[10.,8.]],3.,2.,.5,func(q,room):
		if track.beyond(q.get_center())>38. or Resort.rise(q)>3.:return false
		if q.size.x>20.:
			if room<6.:return false
			street(c,q,minf(room,9.),rng.randi()%9)
		elif room>4.:shack(c,q)
		else:return false
		return true)
	c.pack([[24.,18.],[15.,12.]],4.,6.,.4,func(q,room):
		if room<4. or track.beyond(q.get_center())<22.:return false
		Desert.mesa(c,q,minf(room,rng.randf_range(6.,14.)))
		return true)
	# Yol kıyısı: arabalar, fıçılar, çitler, kemikler, bağlama direkleri.
	c.along_road(13.,2.,func(p,out,i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,1.8):return
		var b=c.at(q)
		var t=Basis(Vector3.UP.cross(out),Vector3.UP,out)
		match i%6:
			0:wagon(b,p+out*.8,t*Basis(Vector3.UP,.3),i%4==0)
			1:barrels(b,p,t,rng)
			2:
				for x in [-1.4,1.4]:b.rod(p+t.x*x,p+t.x*x+Vector3.UP*1.1,.09,WOOD[3],5)
				b.rod(p-t.x*1.8+Vector3.UP*1.,p+t.x*1.8+Vector3.UP*1.,.08,WOOD[1],5)
				b.box(p+out*1.+Vector3.UP*.35,Vector3(2.6,.7,.8),WOOD[0],t)
				b.box(p+out*1.+Vector3.UP*.66,Vector3(2.3,.06,.56),Color("4a8a90"),t)
			3:Desert.bones(b,p+out*.8,rng)
			4:cart(b,p+out*.6,t,i%12==4)
			_:barrels(b,p,t,rng)
		c.busy.append([q,2.4]))
	c.lamps(40.,1.2,4.4,Color(1.,.76,.42))
	# Kaktüsler, kayalar, kuru çalılar.
	var molds=[]
	for look in 4:molds.append([c.mesh_of(func(b,d):Desert.cactus(b,d,look),look+7),[],true])
	for look in 2:molds.append([c.mesh_of(func(b,d):Flora.shape(b,d,Flora.GROWN,Flora.DEAD,Flora.USUAL),look+77),[],true])
	for look in 3:molds.append([c.mesh_of(func(b,d):Flora.rock(b,d,Vector3.ZERO,1.,.7,3),look+55),[],true])
	for look in 2:molds.append([c.mesh_of(func(b,d):weed(b,d),look+19),[],true])
	for i in 1300:
		var p=track.box.position+Vector2(rng.randf_range(-44.,track.box.size.x+44.),rng.randf_range(-44.,track.box.size.y+44.))
		if sin(p.x*.06+2.)*sin(p.y*.077)<rng.randf_range(-1.,.5):continue
		var kind=[0,1,2,3,4,5,6,7,8,9,10,9,10,2][rng.randi()%14]
		var k=rng.randf_range(.7,1.2) if kind<4 or kind>8 else (rng.randf_range(.36,.55) if kind<6 else rng.randf_range(.4,1.6))
		if not c.empty(p,.9) or not c.clear_of(p,3.4*k if kind<6 else k) or kind>5 and track.beyond(p)<k+1.:continue
		molds[kind][1].append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU)*Basis.from_scale(Vector3.ONE*k),L.xyz(p,-.08)))
		c.busy.append([p,.7])
	c.plant(molds)
	Desert.poles(c)
	c.sponsors(170.,1.6,false,1.6,1.)

# Rüzgâr çalısı: dolaşık kuru top.
static func weed(b,rng):
	for i in 9:
		var x=Vector3(rng.randf_range(-1.,1.),rng.randf_range(-.6,1.),rng.randf_range(-1.,1.)).normalized()*.55
		var y=x.cross(Vector3(.3,1.,.2)).normalized()*.55
		var o=Vector3.UP*.5
		b.rod(o+x,o+y,.04,Color("b08a52"),3)
		b.rod(o+y,o-x,.04,Color("c49a5c"),3)

static func barrels(b,p:Vector3,t:Basis,rng):
	for i in 3:
		var o=p+t*Vector3(-1.+i*.95,0.,.2*(i%2))
		b.rod(o,o+Vector3.UP*1.,.38,WOOD[(i+1)%4],9)
		for h in [.2,.75]:b.rod(o+Vector3.UP*h,o+Vector3.UP*(h+.08),.41,Color("4a4644"),9,-1.,false)
	b.box(p+t*Vector3(0.,.4,1.1),Vector3(.9,.8,.9),WOOD[2],t*Basis(Vector3.UP,rng.randf()))

# At arabası; hooped tenteli ya da açık.
static func wagon(b,o:Vector3,t:Basis,cloth:bool):
	for x in [-1.4,1.4]:
		for s in [-1.,1.]:
			var h=o+t*Vector3(x,.75,s*.95)
			for k in 8:
				var a=TAU*k/8.
				var e=TAU*(k+1)/8.
				b.rod(h+t*Vector3(cos(a),sin(a),0.)*.74,h+t*Vector3(cos(e),sin(e),0.)*.74,.07,WOOD[3],4)
				if k%2==0:b.rod(h,h+t*Vector3(cos(a),sin(a),0.)*.74,.05,WOOD[0],4)
	b.box(o+t*Vector3(0.,1.05,0.),Vector3(4.,.16,1.5),WOOD[1],t)
	for s in [-1.,1.]:b.box(o+t*Vector3(0.,1.4,s*.75),Vector3(4.,.6,.1),WOOD[0],t)
	b.rod(o+t*Vector3(2.,.9,0.),o+t*Vector3(4.2,.4,0.),.07,WOOD[3],4)
	if cloth:
		for j in 6:
			var a=PI*j/6.
			var e=PI*(j+1)/6.
			b.quad(o+t*Vector3(-2.1,1.6+sin(a)*1.3,cos(a)*.9),o+t*Vector3(-2.1,1.6+sin(e)*1.3,cos(e)*.9),o+t*Vector3(2.1,1.6+sin(e)*1.3,cos(e)*.9),o+t*Vector3(2.1,1.6+sin(a)*1.3,cos(a)*.9),Color("e6dabd")*(1. if j%2==0 else .92))
			b.quad(o+t*Vector3(2.1,1.6+sin(a)*1.3,cos(a)*.9),o+t*Vector3(2.1,1.6+sin(e)*1.3,cos(e)*.9),o+t*Vector3(-2.1,1.6+sin(e)*1.3,cos(e)*.9),o+t*Vector3(-2.1,1.6+sin(a)*1.3,cos(a)*.9),Color("c9bb98"))
	else:
		for i in 3:b.rod(o+t*Vector3(-1.2+i*1.1,1.1,0.),o+t*Vector3(-1.2+i*1.1,2.,0.),.42,WOOD[i],9)

# Maden arabası: iki ray parçası üstünde, içi altın cevheri.
static func cart(b,o:Vector3,t:Basis,full:bool):
	for s in [-.5,.5]:b.box(o+t*Vector3(0.,.16,s),Vector3(5.,.12,.1),Color("7a6a60"),t)
	for i in 5:b.box(o+t*Vector3(-2.+i,.07,0.),Vector3(.24,.1,1.6),WOOD[3],t)
	for x in [-.6,.6]:
		for s in [-1.,1.]:b.rod(o+t*Vector3(x,.4,s*.44),o+t*Vector3(x,.4,s*.58),.26,Color("3a3634"),7)
	b.box(o+t*Vector3(0.,1.,0.),Vector3(2.,.9,1.1),Color("6a4a3c"),t)
	b.box(o+t*Vector3(0.,1.44,0.),Vector3(1.8,.1,.9),Color("4a3a30"),t)
	for i in 5:b.box(o+t*Vector3(-.6+i*.3,1.55+.08*(i%2),.2*sin(i*2.)),Vector3(.42,.36,.42),Color("e8b83a") if full or i%2==0 else Color("8f6a4a"),t*Basis(Vector3.UP,i))

# Yan yana üç sahte cepheli dükkân, önünde saçaklı kaldırım.
static func street(c,q:Rect2,high:float,k:int):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=c.pad(q)
	b.box(o-Vector3.UP*1.8,Vector3(21.4,3.7,11.4),WOOD[3])
	o+=Vector3.UP*.06
	var x=-10.4
	var i=0
	for w in [[7.4,6.4,6.6],[6.4,7.6,6.4],[9.4,5.2,5.6]][k%3]:
		var tall=high*[.62,.56,.68][(i+k)%3]
		var deep=6.6+.8*((i+k)%2)
		var at=o+Vector3(x+w*.5,0.,-5.4+deep*.5)
		var col=PAINT[(k*2+i*3+i)%6].lerp(WOOD[2],.35)
		b.box(at+Vector3.UP*tall*.5,Vector3(w-.3,tall,deep),WOOD[(i+k)%4])
		# Düşük eğimli dam ve öne dikilen sahte cephe.
		for s in [-1.,1.]:b.quad(at+Vector3(s*(w*.5),tall,deep*.5),at+Vector3(0.,tall+1.,deep*.5),at+Vector3(0.,tall+1.,-deep*.5-.4),at+Vector3(s*(w*.5),tall,-deep*.5-.4),Color("8a5a44")*(1. if s>0. else .86) if (i+k)%2==0 else Color("7b7f7c")*(1. if s>0. else .86))
		var f=at+Vector3(0.,0.,deep*.5+.12)
		var up=tall+1.7
		b.box(f+Vector3.UP*up*.5,Vector3(w-.1,up,.26),col)
		b.box(f+Vector3(0.,up+.1,.06),Vector3(w+.3,.3,.6),col*.75)
		if (i+k)%3==0:b.box(f+Vector3(0.,up+.6,0.),Vector3(w*.5,.8,.26),col)
		for r in int(up/.7):b.box(f+Vector3(0.,.5+r*.7,.14),Vector3(w-.2,.05,.03),col*.84)
		var text=NAMES[(k+i*4)%9]
		var size=minf(1.05,(w-1.)*1.25/text.length())
		b.box(f+Vector3(0.,up-.8,.18),Vector3(Kit.width(text,size)+.7,size+.5,.08),Color("3a2a22"))
		Kit.words(b,text,f+Vector3(0.,up-.8,.24),size,Color("f0dcae"))
		# Kapı, pencereler; bazıları tahtayla kapalı.
		b.box(f+Vector3(0.,1.15,.15),Vector3(1.3,2.3,.06),Color("4a3226"))
		for s in [-1.,1.]:
			var p=f+Vector3(s*w*.3,1.5,.16)
			if rng.randf()<.55:Kit.glow(b,p,Vector3(1.2,1.2,.06),Color("ffc873"),Basis.IDENTITY,.3)
			else:
				b.box(p,Vector3(1.2,1.2,.06),Color("3a2a22"))
				b.box(p+Vector3(0.,0.,.05),Vector3(1.6,.22,.05),WOOD[2],Basis(Vector3.BACK,.5))
				b.box(p+Vector3(0.,0.,.07),Vector3(1.6,.22,.05),WOOD[0],Basis(Vector3.BACK,-.4))
		# Kaldırım ve saçak.
		b.box(f+Vector3(0.,.12,1.4),Vector3(w,.24,2.6),WOOD[(i+1)%4]*1.08)
		b.quad(f+Vector3(-w*.5,2.7,2.7),f+Vector3(-w*.5,3.2,.1),f+Vector3(w*.5,3.2,.1),f+Vector3(w*.5,2.7,2.7),col*.86)
		for s in [-1.,1.]:b.rod(f+Vector3(s*(w*.5-.3),.2,2.5),f+Vector3(s*(w*.5-.3),2.75,2.5),.1,WOOD[3],5)
		if (i+k)%2==0:b.rod(at+Vector3(-w*.25,tall,-1.),at+Vector3(-w*.25,tall+1.8,-1.),.16,Color("4a4644"),6)
		x+=w
		i+=1
	c.light(o+Vector3(-4.,2.4,4.4),Color(1.,.76,.42))
	c.light(o+Vector3(5.,2.4,4.4),Color(1.,.76,.42))
	if k%2==0:wagon(b,o+Vector3(rng.randf_range(-6.,6.),0.,4.9),Basis.IDENTITY,k%4==0)

static func shack(c,q:Rect2):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=c.pad(q)
	b.box(o-Vector3.UP*1.5,Vector3(8.6,3.1,6.6),Color("c99a62"))
	Kit.hut(b,o,Basis(Vector3.UP,rng.randf_range(-.12,.12)),Vector3(5.6,2.4,4.),WOOD[rng.randi()%4],[Color("7b7f7c"),Color("8a5a44"),Color("5f6a66")][rng.randi()%3],rng)
	barrels(b,o+Vector3(2.,0.,2.7),Basis.IDENTITY,rng)

# Maden: üçgen kule, dönen makara, galeri ağzı, cevher oluğu, atık tepesi.
static func headframe(c,q:Rect2,high:float):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=c.pad(q)
	b.box(o-Vector3.UP*2.4,Vector3(19.,4.9,14.),Color("a06a46"))
	var t=o+Vector3(-4.,0.,-1.)
	var top=high-1.6
	for x in [-1.,1.]:
		for z in [-1.,1.]:b.rod(t+Vector3(x*2.6,0.,z*2.2),t+Vector3(x*.9,top,z*.9),.24,WOOD[3],6)
	for i in 4:
		var y=top*(i+.5)/4.5
		var k=lerpf(2.6,.9,y/top)
		for z in [-1.,1.]:
			b.box(t+Vector3(0.,y,z*k*.86),Vector3(k*2.,.2,.2),WOOD[1])
			b.rod(t+Vector3(-k,y,z*k*.86),t+Vector3(k*.8,y+top/4.5,z*k*.74),.09,WOOD[0],4)
		for x in [-1.,1.]:b.box(t+Vector3(x*k,y,0.),Vector3(.2,.2,k*1.7),WOOD[1])
	b.rod(t+Vector3(8.,0.,0.),t+Vector3(.6,top-.4,0.),.26,WOOD[3],6)
	b.box(t+Vector3(0.,top+.1,0.),Vector3(3.,.24,3.),WOOD[2])
	b.quad(t+Vector3(-2.,top+1.9,1.7),t+Vector3(-2.,top+2.7,0.),t+Vector3(2.,top+2.7,0.),t+Vector3(2.,top+1.9,1.7),Color("8a5a44"))
	b.quad(t+Vector3(-2.,top+2.7,0.),t+Vector3(-2.,top+1.9,-1.7),t+Vector3(2.,top+1.9,-1.7),t+Vector3(2.,top+2.7,0.),Color("734a38"))
	for x in [-1.6,1.6]:
		for z in [-1.4,1.4]:b.rod(t+Vector3(x,top,z),t+Vector3(x,top+2.,z),.1,WOOD[3],4)
	var hub=Node3D.new()
	hub.position=t+Vector3(0.,top+.9,1.9)
	c.add_child(hub)
	var w=c.batch()
	for k in 10:
		var a=TAU*k/10.
		var e=TAU*(k+1)/10.
		w.rod(Vector3(cos(a),sin(a),0.)*1.3,Vector3(cos(e),sin(e),0.)*1.3,.12,Color("4a4644"),5)
		if k%2==0:w.rod(Vector3.ZERO,Vector3(cos(a),sin(a),0.)*1.3,.07,Color("6a625c"),4)
	w.put(hub,c.objects)
	c.spinners.append([hub,.9])
	# Makine dairesi, atık ve altın tepesi.
	Kit.hut(b,o+Vector3(5.4,0.,-3.),Basis.IDENTITY,Vector3(6.6,3.2,5.),WOOD[0],Color("7b7f7c"),rng)
	b.rod(o+Vector3(7.6,3.,-4.),o+Vector3(7.6,7.,-4.),.4,Color("6a4a3c"),8,.3)
	b.rod(o+Vector3(-5.,0.,4.6),o+Vector3(-5.,2.4,4.6),2.8,Color("9a7a58"),9,.3)
	b.rod(o+Vector3(1.4,0.,4.8),o+Vector3(1.4,1.5,4.8),1.9,Color("d8a83a"),9,.2)
	cart(b,o+Vector3(6.,.05,4.2),Basis.IDENTITY,true)
	Kit.board(b,o+Vector3(1.,1.6,-6.2),["GOLD MINE",Color("3a2a22"),Color("f0c85a")],1.3)
	c.light(o+Vector3(2.,3.,3.),Color(1.,.76,.42))

static func water(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var y=high-4.6
	for x in [-1.,1.]:
		for z in [-1.,1.]:b.rod(o+Vector3(x*2.2,-.4,z*2.2),o+Vector3(x*1.7,y,z*1.7),.2,WOOD[3],5)
		b.rod(o+Vector3(x*2.1,.4,2.1),o+Vector3(-x*1.8,y-.2,1.7),.09,WOOD[1],4)
	b.box(o+Vector3.UP*y,Vector3(4.4,.24,4.4),WOOD[1])
	b.rod(o+Vector3.UP*y,o+Vector3.UP*(y+3.),2.1,WOOD[2],13)
	for h in [.4,1.4,2.5]:b.rod(o+Vector3.UP*(y+h),o+Vector3.UP*(y+h+.12),2.15,Color("4a4644"),13,-1.,false)
	b.rod(o+Vector3.UP*(y+3.),o+Vector3.UP*(y+4.5),2.4,PAINT[k%2],13,.1)
	Kit.words(b,"GOLDHOLLOW",o+Vector3(0.,y+1.95,2.16),.5,Color("3a2a22"))

static func church(c,q:Rect2,high:float):
	var b=c.at(q.get_center())
	var o=c.pad(q)
	var white=Color("e6dcc6")
	b.box(o-Vector3.UP*1.8,Vector3(11.,3.7,17.),Color("a06a46"))
	o+=Vector3.UP*.06
	b.box(o+Vector3(0.,2.,-1.6),Vector3(6.6,4.,11.),white)
	for s in [-1.,1.]:
		b.quad(o+Vector3(s*3.9,3.7,4.2),o+Vector3(0.,6.6,4.2),o+Vector3(0.,6.6,-7.4),o+Vector3(s*3.9,3.7,-7.4),Color("6f4a3c")*(1. if s>0. else .85))
		b.quad(o+Vector3(0.,6.6,4.2),o+Vector3(s*3.9,3.7,4.2),o+Vector3(s*3.9,3.7,-7.4),o+Vector3(0.,6.6,-7.4),Color("5a3c30"))
		for i in 3:Kit.glow(b,o+Vector3(s*3.32,2.2,-5.+i*3.4),Vector3(.06,2.,.9),Color("ffc873"),Basis.IDENTITY,.3)
	b.tri(o+Vector3(-3.3,4.,3.92),o+Vector3(0.,6.5,3.92),o+Vector3(3.3,4.,3.92),white*.96)
	b.box(o+Vector3(0.,(high-3.)*.5,4.6),Vector3(2.8,high-3.,2.8),white)
	b.box(o+Vector3(0.,high-3.8,5.4),Vector3(1.3,1.3,1.4),Color("3a2a22"))
	b.rod(o+Vector3(0.,high-3.6,6.),o+Vector3(0.,high-4.2,6.),.2,Color("d8a83a"),7,.42)
	b.rod(o+Vector3(0.,high-3.,4.6),o+Vector3(0.,high-.4,4.6),2.3,Color("6f4a3c"),4,.06)
	b.box(o+Vector3(0.,high+.2,4.6),Vector3(.14,1.3,.14),white)
	b.box(o+Vector3(0.,high+.4,4.6),Vector3(.8,.14,.14),white)
	b.box(o+Vector3(0.,1.2,6.04),Vector3(1.4,2.4,.06),Color("6f4a3c"))
	for i in 5:
		var p=o+Vector3(-4.6 if i%2==0 else 4.6,0.,-5.+i*2.2)
		b.box(p+Vector3.UP*.6,Vector3(.7,1.1,.18),Color("a8a094"),Basis(Vector3.BACK,.12*sin(i*3.)))
	c.light(o+Vector3(0.,2.6,7.6),Color(1.,.76,.42))
