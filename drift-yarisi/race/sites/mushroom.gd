extends RefCounted
# Işıklı mantar ormanı: evden büyük parlayan mantarlar, kapısı bacası olan mantar evler, içi oyuk
# kütükler, billur öbekleri, ışıldayan göletler, dönüp duran ateş böcekleri.
const Kit=preload("res://world/kit.gd")
const L=preload("res://world/land.gd")
const Mountain=preload("res://race/sites/mountain.gd")
const Resort=preload("res://race/sites/resort.gd")
const Polar=preload("res://race/sites/polar.gd")
const GLOW:=[Color("3fd8e0"),Color("8a6bff"),Color("ff6ab8"),Color("6fe88a"),Color("ffb14a")]
const DEEP:=[Color("1f8fa0"),Color("5a3fc0"),Color("c03a86"),Color("2f9a5a"),Color("c8702a")]
const STEM:=Color("d9d2c4")
const BARK:=Color("5b4636")

static func build(c):
	var rng=c.rng
	var track=c.track
	Mountain.faces(c,Color("4f6a48"))
	c.beside([13.,13.],12,2.4,func(q,room,k):
		if room<8. or Resort.rise(q)>4.:return false
		giant(c,q.get_center(),minf(room,rng.randf_range(10.,17.)),k)
		return true,.3,25)
	c.beside([10.,9.],9,2.4,func(q,room,k):
		if room<5.6 or Resort.rise(q)>3.:return false
		house(c,q,minf(room,8.4),k)
		return true,.7,25)
	c.beside([12.,9.],6,2.4,func(q,_room,k):
		if Resort.rise(q)>1.8:return false
		pool(c,q,k)
		return true,.1)
	c.beside([11.,9.],6,2.4,func(q,room,k):
		if room<4.6 or Resort.rise(q)>3.4:return false
		if k%2==0:stump(c,q,minf(room,7.),k)
		else:crystals(c,q,minf(room,6.4),k)
		return true,.5)
	var n=[0]
	c.pack([[12.,12.],[8.,8.]],2.8,2.,.13,func(q,room):
		if room<5. or Resort.rise(q)>5. or track.beyond(q.get_center())>26. or n[0]>110:return false
		n[0]+=1
		if q.size.x>10. and rng.randf()<.24:house(c,q,minf(room,8.4),n[0])
		elif rng.randf()<.12:crystals(c,q,minf(room,6.),n[0])
		else:giant(c,q.get_center(),minf(room,rng.randf_range(5.,8.) if q.size.x<10. else rng.randf_range(8.,15.)),n[0])
		return true)
	# Yol boyunca kümeler; lambaların yerini tutar.
	c.along_road(9.,1.9,func(p,out,i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,1.2):return
		var b=c.at(q)
		var x=Vector3.UP.cross(out)
		var k=int(i/5.)%5
		for j in 5:
			var o=p+x*(j-2)*.62+out*(.5*(j%2))
			cap(b,o,[1.5,.8,1.1,2.1,.7][(j+i)%5],[.6,.42,.5,.8,.36][(j+i)%5],k if j%3!=2 else (k+1)%5,rng.randf_range(-.12,.12))
		if i%2==0:c.light(p+Vector3.UP*1.9-out*1.4,tone(k))
		c.busy.append([q,1.5]),true)
	flies(c)
	c.sponsors(150.,1.3,true)

static func tone(k:int)->Color:
	var g=GLOW[k%5]
	return Color(g.r,g.g,g.b).lerp(Color(1.,.94,.84),.62)

# Mantar: eğri sap, altı ışıklı yelpaze, benekli şapka.
static func cap(b,o:Vector3,high:float,r:float,k:int,lean:=0.):
	var stem=clampf(r*.26,.08,1.)
	var top=o+Vector3(lean*high,high*.72,0.)
	var mid=o+Vector3(lean*high*.2,high*.36,0.)
	b.rod(o-Vector3.UP*.4,mid,stem*1.3,STEM*.92,8,stem*.9)
	b.rod(mid,top,stem*.9,STEM,8,stem)
	var n=8 if r<1.4 else 14
	var had=b.tag
	b.tag=Vector2(Kit.LIGHT,.75)
	b.rod(top-Vector3.UP*high*.05,top+Vector3.UP*high*.03,r*.36,GLOW[k]*1.1,n,r*.98,false)
	b.tag=Vector2(Kit.LIGHT,.55)
	var h=high*.28
	var z=[[.03,1.],[.42,.9],[.76,.6],[1.,.16]]
	for i in 3:b.rod(top+Vector3.UP*high*.0+Vector3.UP*h*z[i][0],top+Vector3.UP*h*z[i+1][0],r*z[i][1],DEEP[k]*(1.+.12*i),n,r*z[i+1][1],i==2)
	if r>.7:
		var m=5 if r<1.4 else 11
		for i in m:
			var a=TAU*i/m+k
			var u=.55 if i%2==0 else .82
			b.box(top+Vector3(cos(a)*r*u,h*(.86 if i%2==0 else .56),sin(a)*r*u),Vector3(r*.2,.08+r*.05,r*.2),Color("fff6e0"),Basis(Vector3.UP,-a))
	b.tag=had

static func giant(c,p:Vector2,high:float,k:int):
	var rng=c.rng
	var b=c.at(p)
	var o=L.xyz(p,-.2)
	var kind=k%5
	cap(b,o,high,clampf(high*.36,2.,4.8),kind,rng.randf_range(-.08,.08))
	# Sapta halkalar ve sarkan ışıklı ipler.
	var r=clampf(high*.36,2.,4.8)
	b.rod(o+Vector3.UP*high*.44,o+Vector3.UP*high*.48,r*.44,STEM*1.04,10,r*.3)
	for i in 9:
		var a=TAU*i/9.
		var u=o+Vector3(cos(a)*r*.7,high*.7,sin(a)*r*.7)
		var len=rng.randf_range(.1,.24)*high
		b.rod(u,u-Vector3.UP*len,.03,GLOW[kind],3,-1.,false)
		Kit.glow(b,u-Vector3.UP*len,Vector3(.2,.24,.2),GLOW[kind].lerp(Color.WHITE,.3),Basis.IDENTITY,.9)
	for i in 4:
		var a=rng.randf()*TAU
		cap(b,o+Vector3(cos(a)*r*.7,.1,sin(a)*r*.7),rng.randf_range(1.,2.4),rng.randf_range(.4,.8),(kind+i%2)%5)
	c.light(o+Vector3(0.,2.6,r*.6),tone(kind))

static func house(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=c.pad(q)-Vector3.UP*.2
	var h=high*.5
	b.rod(o-Vector3.UP*1.2,o+Vector3.UP*h*.5,2.3,STEM,12,2.6)
	b.rod(o+Vector3.UP*h*.5,o+Vector3.UP*h*1.1,2.6,STEM*1.04,12,1.9)
	var had=b.tag
	b.tag=Vector2(Kit.LIGHT,.4)
	b.rod(o+Vector3.UP*h*.95,o+Vector3.UP*h*1.1,2.,GLOW[k%5],14,4.2,false)
	b.tag=had
	var z=[[1.1,4.2],[1.36,3.9],[1.66,2.8],[1.92,.5]]
	for i in 3:b.rod(o+Vector3.UP*h*z[i][0],o+Vector3.UP*h*z[i+1][0],z[i][1],Color("b8352c") if k%2==0 else Color("c8702a"),14,z[i+1][1],i==2)
	for i in 10:
		var a=TAU*i/10.
		b.rod(o+Vector3(cos(a)*3.3,h*1.46,sin(a)*3.3),o+Vector3(cos(a)*3.36,h*1.56,sin(a)*3.36),.44,Color("f6efe0"),7)
	b.box(o+Vector3(0.,1.,2.4),Vector3(1.4,2.3,.4),BARK)
	b.rod(o+Vector3(0.,2.1,2.3),o+Vector3(0.,2.1,2.62),.7,BARK,10)
	b.box(o+Vector3(.4,1.,2.64),Vector3(.14,.14,.1),GLOW[4])
	for s in [-1.,1.]:
		b.rod(o+Vector3(s*1.7,2.1,1.7),o+Vector3(s*1.86,2.1,1.9),.52,BARK,9)
		Kit.glow(b,o+Vector3(s*1.86,2.1,1.92),Vector3(.7,.7,.12),Color("ffd07a"),Basis(Vector3.UP,s*.75),.8)
	b.rod(o+Vector3(1.8,h*1.4,-.6),o+Vector3(2.1,h*2.,-.6),.34,Color("8d8a83"),7)
	c.vents.append([o+Vector3(2.1,h*2.+.4,-.6),.4])
	for i in 4:b.rod(o+Vector3(-.4+.3*i,.02,3.4+i*.7),o+Vector3(-.4+.3*i,.12,3.4+i*.7),.44,Color("8d8a83"),7)
	c.light(o+Vector3(0.,2.2,4.4),Color(1.,.78,.46))

# İçinde ışık yanan dev kütük, üstünde basamak basamak raf mantarları.
static func stump(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=c.pad(q)-Vector3.UP*.2
	var h=high*.6
	b.rod(o-Vector3.UP*1.2,o+Vector3.UP*h,3.2,BARK,11,2.6)
	b.rod(o+Vector3.UP*h,o+Vector3.UP*(h+.06),2.4,Color("a8845c"),11)
	b.rod(o+Vector3.UP*(h+.06),o+Vector3.UP*(h+.1),1.5,Color("8f6c48"),11)
	for i in 6:
		var a=TAU*i/6.+.3
		b.rod(o+Vector3(cos(a)*2.4,.9,sin(a)*2.4),o+Vector3(cos(a)*4.4,-.5,sin(a)*4.4),.6,BARK*.9,6,.24)
	Kit.glow(b,o+Vector3(0.,1.2,2.86),Vector3(1.4,2.,.3),Color("ffc25a"),Basis.IDENTITY,.8)
	for i in 5:
		var a=.3+i*.5
		var had=b.tag
		b.tag=Vector2(Kit.LIGHT,.7)
		b.rod(o+Vector3(cos(a)*2.9,1.+i*.62,sin(a)*2.9),o+Vector3(cos(a)*2.9,1.16+i*.62,sin(a)*2.9),.8,GLOW[(k+i)%5],8,.6)
		b.tag=had
	for i in 3:cap(b,o+Vector3(-1.2+i*1.2,h,-.4+.5*(i%2)),1.3+.5*(i%2),.6,(k+i)%5)
	c.light(o+Vector3(0.,1.6,4.6),Color(1.,.76,.44))

static func crystals(c,q:Rect2,high:float,k:int):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=c.pad(q)-Vector3.UP*.2
	for i in 9:
		var a=TAU*i/9.
		var up=Vector3(cos(a)*.5,1.,sin(a)*.4).normalized()
		var had=b.tag
		b.tag=Vector2(Kit.LIGHT,.7)
		Polar.crystal(b,o+Vector3(cos(a)*1.8,0.,sin(a)*1.4),up,rng.randf_range(.3,.56),high*rng.randf_range(.34,.7),GLOW[(k+i%2)%5])
		b.tag=had
	var tag=b.tag
	b.tag=Vector2(Kit.LIGHT,.7)
	Polar.crystal(b,o,Vector3.UP,.8,high*.94,GLOW[k%5].lerp(Color.WHITE,.2))
	b.tag=tag
	for i in 8:b.box(o+Vector3(rng.randf_range(-3.6,3.6),.2,rng.randf_range(-2.6,3.)),Vector3(.9,.7,.8)*rng.randf_range(.5,1.1),Color("5a5f63"),Basis(Vector3(.2,1.,.1).normalized(),i))
	c.light(o+Vector3(0.,2.,2.6),tone(k))

# Işıldayan gölet.
static func pool(c,q:Rect2,k:int):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=c.pad(q)
	b.rod(o-Vector3.UP*.8,o+Vector3.UP*.08,4.6,Color("4a5048"),14)
	Kit.glow(b,o+Vector3.UP*.02,Vector3.ONE*.01,GLOW[k%5])
	var had=b.tag
	b.tag=Vector2(Kit.LIGHT,.5)
	b.rod(o+Vector3.UP*.08,o+Vector3.UP*.12,4.,DEEP[k%5],14)
	b.rod(o+Vector3.UP*.12,o+Vector3.UP*.15,2.4,GLOW[k%5],12)
	b.tag=had
	for i in 13:
		var a=TAU*i/13.
		b.box(o+Vector3(cos(a)*4.4,.1,sin(a)*4.4),Vector3(1.,.6,.8)*rng.randf_range(.7,1.2),Color("666b66")*rng.randf_range(.85,1.1),Basis(Vector3.UP,-a))
	for i in 4:cap(b,o+Vector3(cos(i*1.7)*4.6,0.,sin(i*1.7)*3.8),rng.randf_range(1.,2.),.6,(k+1)%5)
	c.light(o+Vector3.UP*1.6,tone(k))

# Ateş böcekleri: hafifçe salınan kümeler.
static func flies(c):
	var rng=c.rng
	var track=c.track
	for i in 26:
		var m=track.first+track.length*(i+.5)/26.
		var s=1. if i%2==0 else -1.
		var p=track.place(m,s*(track.wall_at(m)+rng.randf_range(3.,7.)))
		if track.beyond(p)<2.:continue
		var node=Node3D.new()
		node.position=L.xyz(p,1.6)
		c.add_child(node)
		var b=c.batch()
		for k in 9:Kit.glow(b,Vector3(rng.randf_range(-3.,3.),rng.randf_range(-.8,2.2),rng.randf_range(-2.,2.)),Vector3.ONE*rng.randf_range(.1,.17),Color("f4ff8a") if k%3!=0 else GLOW[k%5],Basis.IDENTITY,.7)
		b.put(node,c.objects,false)
		c.waves.append([node,rng.randf()*TAU,.14,node.position.y])
