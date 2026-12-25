extends RefCounted
# Şeker fabrikası: çizgili bacalar, köpüren çikolata kazanları, sakız makinesi, dev lolipoplar,
# katlı pastalar, dondurma külahları, çörek kuleleri, jöle tepeleri, bonbon bandı.
const Kit=preload("res://world/kit.gd")
const L=preload("res://world/land.gd")
const Balloons=preload("res://race/sites/balloons.gd")
const Toybox=preload("res://race/sites/toybox.gd")
const Yule=preload("res://race/sites/yule.gd")
const PINK:=Color("f08ab0")
const CREAM:=Color("fff2dc")
const CHOC:=Color("5f3622")
const MINT:=Color("8adcc0")
const SWEET:=[Color("f0567a"),Color("ffc23a"),Color("5ac8e0"),Color("8ad05a"),Color("b07ae8"),Color("ff8a4a")]
const CRUST:=Color("d89a58")

static func build(c):
	var rng=c.rng
	var track=c.track
	c.beside([24.,16.],2,2.6,func(q,room,k):
		if room<11.:return false
		plant(c,q,minf(room,18.),k)
		return true,.25,61)
	c.beside([18.,13.],3,2.6,func(q,room,k):
		if room<8.:return false
		vats(c,q,minf(room,12.),k)
		return true,.7,61)
	c.beside([10.,10.],3,2.6,func(q,room,k):
		if room<9.:return false
		gumball(c,q,minf(room,14.),k)
		return true,.45,41)
	c.beside([12.,11.],5,2.6,func(q,room,k):
		if room<7.:return false
		cake(c,q,minf(room,12.),k)
		return true,.1,31)
	c.beside([18.,9.],3,2.6,func(q,room,k):
		if room<5.:return false
		belt(c,q,minf(room,7.),k)
		return true,.9,31)
	c.beside([9.,8.],10,2.4,func(q,room,k):
		if room<5.:return false
		if k%3==0:donuts(c,q,minf(room,8.),k)
		elif k%3==1:cones(c,q,minf(room,9.),k)
		else:lollies(c,q,minf(room,10.),k)
		return true,.35)
	c.pack([[17.,12.],[12.,11.],[9.,8.]],2.8,2.,.56,func(q,room):
		if room<3.2 or track.beyond(q.get_center())>40.:return false
		var k=rng.randi()%24
		if q.size.x>16.:
			if room>10. and k%2==0:plant(c,q,minf(room,15.),k)
			elif room>7.:vats(c,q,minf(room,11.),k)
			elif room>5.:belt(c,q,minf(room,7.),k)
			else:return false
		elif q.size.x>11.:
			if room>8. and k%3==0:gumball(c,q,minf(room,13.),k)
			elif room>6.:cake(c,q,minf(room,11.),k)
			else:drops(c,q,k)
		else:
			match k%5:
				0:drops(c,q,k)
				1:donuts(c,q,minf(room,8.),k)
				2:
					if room<5.:return false
					cones(c,q,minf(room,9.),k)
				_:
					if room<4.6:return false
					lollies(c,q,minf(room,10.),k)
		return true)
	c.along_road(18.,1.3,func(p,out,_i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,.6):return
		var b=c.at(q)
		Yule.cane(b,p,-out,4.8)
		var e=p-out*1.5+Vector3.UP*3.4
		var had=b.tag
		b.tag=Vector2(Kit.LIGHT,.9)
		Toybox.ball(b,e,.44,Color("fff0c0"),PINK)
		b.tag=had
		c.light(e,Color(1.,.86,.72))
		c.busy.append([q,.7]))
	c.along_road(7.,2.,func(p,out,i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,1.1):return
		var b=c.at(q)
		var t=Basis(Vector3.UP.cross(out),Vector3.UP,out)
		match i%6:
			0,3:
				for k in 3:drop(b,p+t*Vector3(k*1.1-1.1,0.,.2*(k%2)),.56,SWEET[(i+k)%6])
			1:wrapped(b,p+Vector3.UP*.7,t,.8,SWEET[i%6])
			2:lolly(b,p,2.8+.4*(i%3),.8,SWEET[i%6],CREAM,.3)
			4:
				for k in 2:c.person(p+t*Vector3(k-.5,0.,.2),Basis(t.x,Vector3.UP,-out))
			_:
				# Üç küp şeker.
				for k in 3:b.box(p+t*Vector3(k*.9-.5 if k<2 else 0.,.4+(.8 if k==2 else 0.),0.),Vector3.ONE*.8,Color("fdfaf4")*(1.-.04*k),t*Basis(Vector3.UP,.2*k))
		c.busy.append([q,1.3]))
	c.sponsors(120.,1.5)

# Jöle damlası.
static func drop(b,p:Vector3,r:float,col:Color):
	Balloons.lathe(b,p,[[0.,r],[r*.7,r*.94],[r*1.3,r*.66],[r*1.6,r*.2],[r*1.64,.02]],9,func(i,e):return (col*(1.+.05*(i%2))).lerp(Color.WHITE,.08*e))

static func wrapped(b,p:Vector3,t:Basis,r:float,col:Color):
	Toybox.ball(b,p,r,col,CREAM)
	for s in [-1.,1.]:b.rod(p+t.x*s*r*.8,p+t.x*s*r*1.9,r*.16,col*1.1,8,r*.7)

# Sarmal desenli lolipop; yüzü hafif yana dönük.
static func lolly(b,p:Vector3,h:float,r:float,a:Color,z:Color,turn:float):
	var t=Basis(Vector3.UP,turn)
	var m=p+Vector3.UP*(h-r)
	b.rod(p,m,.09+r*.05,CREAM,6)
	b.rod(m-t.z*r*.18,m+t.z*r*.18,r,a*.84,18)
	for s in 2:
		var had=[m+t.z*r*.2,m+t.z*r*.2]
		for i in 20:
			var u=(i+1)/20.
			var w=u*TAU*1.5+s*PI
			var d=t*Vector3(cos(w),sin(w),0.)
			var e=t*Vector3(cos(w+.9),sin(w+.9),0.)
			var k=[m+d*r*.94*u+t.z*r*.2,m+e*r*.94*u+t.z*r*.2]
			b.quad(had[0],k[0],k[1],had[1],z if s==0 else a.lerp(Color.WHITE,.3))
			had=k

static func lollies(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	for i in 3:
		var p=o+Vector3(-2.4+i*2.4,0.,.9*(i%2)-.6)
		lolly(b,p,high*[.78,1.,.66][(i+k)%3],high*[.2,.24,.18][(i+k)%3],SWEET[(i*2+k)%6],[CREAM,SWEET[(i+k+3)%6]][i%2],.24*(1-i))
	for i in 4:drop(b,o+Vector3(-2.8+i*1.8,0.,2.2),.6,SWEET[(k+i)%6])

static func drops(c,q:Rect2,k:int):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	for i in 7:
		var a=i*2.4
		var r=sqrt(i/7.)*q.size.y*.36
		drop(b,o+Vector3(cos(a)*r*1.1,0.,sin(a)*r),rng.randf_range(.9,1.7),SWEET[(i+k)%6])

# Pembe beyaz fabrika: dalgalı çatı, çizgili bacalar, boru hattı, vitrin.
static func plant(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var w=q.size.x-1.6
	var d=q.size.y-4.
	var h=minf(high*.56,9.)
	var wall=[PINK,Color("8fd0e0"),Color("ffd690")][k%3]
	b.box(o+Vector3(0.,h*.5,-1.),Vector3(w,h,d),wall)
	var z=d*.5-1.
	for i in int(w/1.6):b.box(o+Vector3(-w*.5+.8+i*1.6,h*.5,z+.03),Vector3(.8,h,.06),CREAM)
	# Krema gibi sarkan saçak.
	b.box(o+Vector3(0.,h+.2,-1.),Vector3(w+1.,.7,d+1.),CREAM)
	for i in int(w/1.2):
		var x=-w*.5+.6+i*1.2
		var e=.5+.6*absf(sin(i*1.7+k))
		b.rod(o+Vector3(x,h+.1,z+.36),o+Vector3(x,h-e,z+.36),.56,CREAM,8,.3)
		b.rod(o+Vector3(x,h-e,z+.36),o+Vector3(x,h-e-.3,z+.36),.3,CREAM,7,.05)
	for i in 4:
		var x=-w*.36+i*w*.24
		Kit.glow(b,o+Vector3(x,1.9,z+.12),Vector3(w*.17,2.4,.1),Color("fff0c0"),Basis.IDENTITY,.6)
		b.rod(o+Vector3(x,3.1,z+.06),o+Vector3(x,3.1,z+.14),w*.085,Color("fff0c0"),14)
		wrapped(b,o+Vector3(x,1.6,z+.4),Basis.IDENTITY,.5,SWEET[(i+k)%6])
	b.box(o+Vector3(0.,h*.76,z+.3),Vector3(minf(w-1.,13.),1.9,.3),CHOC)
	Kit.words(b,["SUGARLOFT","CHOCOLATE","BONBONS"][k%3],o+Vector3(0.,h*.76,z+.5),1.2,Color("ffe08a"),Basis.IDENTITY,.9)
	for i in 2:
		var p=o+Vector3(-w*.3+i*w*.22,h,-d*.2-1.)
		var n=8
		var t=high-h-.4*i
		for e in n:b.rod(p+Vector3.UP*t*e/n,p+Vector3.UP*t*(e+1)/n,1.1-.03*e,SWEET[0] if e%2==0 else CREAM,12,-1.,false)
		b.rod(p+Vector3.UP*t,p+Vector3.UP*(t+.4),1.2,CREAM,12)
		c.vents.append([p+Vector3.UP*(t+1.2),1.])
	for i in 3:
		var p=o+Vector3(w*.12+i*3.,h+.5,-1.)
		drop(b,p,1.3,SWEET[(k+i+1)%6])
	# Yan duvarda çikolata borusu.
	b.rod(o+Vector3(w*.5+.4,0.,1.),o+Vector3(w*.5+.4,h+.8,1.),.4,Color("d8a24a"),9)
	b.rod(o+Vector3(w*.5+.4,h+.8,1.),o+Vector3(w*.2,h+1.4,1.),.4,Color("d8a24a"),9)
	c.light(o+Vector3(0.,3.4,z+3.),Color(1.,.86,.74))

# Çikolata kazanları: bakır gövde, köpüren üst, musluktan akan çikolata.
static func vats(c,q:Rect2,high:float,k:int):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var n=2 if q.size.x<16. else 3
	var h=high*.62
	var copper=Color("d08a5a")
	for i in n:
		var p=o+Vector3((i-(n-1)*.5)*5.4,0.,-1.4)
		var fill=[CHOC,Color("f4e2c0"),PINK][(i+k)%3]
		for e in 4:b.rod(p+Vector3(cos(e*PI*.5+.8)*1.7,0.,sin(e*PI*.5+.8)*1.7),p+Vector3(cos(e*PI*.5+.8)*1.7,1.4,sin(e*PI*.5+.8)*1.7),.2,Kit.STEEL,6)
		Balloons.lathe(b,p+Vector3.UP*1.,[[0.,.8],[.5,1.9],[1.2,2.3],[h-1.4,2.3],[h-1.2,2.5],[h-1.,2.5],[h-1.,2.1]],16,func(e,_r):return copper*(1. if e%2==0 else 1.1))
		b.rod(p+Vector3.UP*(h-.4),p+Vector3.UP*(h-.3),2.1,fill,16)
		for e in 4:Toybox.ball(b,p+Vector3(cos(e*2.4)*1.6*sqrt(e/4.),h-.24,sin(e*2.4)*1.6*sqrt(e/4.)),rng.randf_range(.2,.5),fill*1.16,fill*1.3)
		b.rod(p+Vector3(0.,h-.3,0.),p+Vector3(.4,high-.6,.2),.12,Kit.STEEL,6)
		for e in 3:
			var y=1.6+e*(h-1.8)/3.
			b.rod(p+Vector3.UP*y,p+Vector3.UP*(y+.16),2.36,Color("f0c08a"),16)
		# Musluk ve taşan akıntı.
		b.rod(p+Vector3(0.,1.8,2.2),p+Vector3(0.,1.8,3.),.2,Color("d8a24a"),7)
		b.rod(p+Vector3(0.,1.8,3.),p+Vector3(0.,.5,3.1),.18,fill,7,.26)
		b.box(p+Vector3(0.,.3,3.3),Vector3(3.4,.6,1.8),CREAM)
		b.box(p+Vector3(0.,.36,3.3),Vector3(3.,.6,1.4),fill)
		if i<n-1:b.rod(p+Vector3(2.4,h*.8,0.),p+Vector3(3.2,h*.8,0.),.3,Color("d8a24a"),7)
		c.vents.append([p+Vector3.UP*(h+.4),.4])
	b.box(o+Vector3(0.,h+.6,-4.),Vector3(n*5.4,.2,1.4),Kit.STEEL)
	for i in 2:c.person(o+Vector3(-2.4+i*4.6,h+.7,-4.),Basis.IDENTITY)
	c.light(o+Vector3(0.,3.4,4.6),Color(1.,.84,.66))

static func gumball(c,q:Rect2,high:float,k:int):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var s=high/12.
	var red=SWEET[[0,2,4][k%3]]
	Balloons.lathe(b,o,[[0.,3.4*s],[.6*s,3.4*s],[1.*s,2.4*s],[4.6*s,1.8*s],[5.2*s,2.8*s],[5.6*s,2.8*s]],14,func(i,_r):return red*(1. if i%2==0 else 1.08))
	b.box(o+Vector3(0.,3.,2.1)*s,Vector3(1.9,2.,.6)*s,Color("d8dde0"))
	b.rod(o+Vector3(0.,3.3,2.4)*s,o+Vector3(0.,3.3,2.7)*s,.5*s,Color("f0c040"),9)
	b.box(o+Vector3(0.,2.3,2.44)*s,Vector3(.9,.6,.1)*s,Kit.DARK)
	var m=o+Vector3(0.,8.2,0.)*s
	var r=3.1*s
	Toybox.ball(b,m,r*.94,Color("cfeaf0"),Color("dff4f8"))
	for i in 44:
		var y=-.86+1.36*i/44.
		var a=i*2.4
		var d=Vector3(cos(a)*sqrt(1.-y*y),y,sin(a)*sqrt(1.-y*y))
		if d.z<-.4:continue
		Toybox.ball(b,m+d*r*.94,.5*s,SWEET[(i+k)%6],SWEET[(i+k)%6]*1.14)
	b.rod(m+Vector3.UP*r*.86,m+Vector3.UP*r*1.1,1.9*s,red,14,1.5*s)
	b.rod(m+Vector3.UP*r*1.1,m+Vector3.UP*r*1.24,.4*s,Color("f0c040"),8)
	for i in 3:Toybox.ball(b,o+Vector3(rng.randf_range(-3.,3.),.5,3.4+.4*i)*s,.5*s,SWEET[(k+i*2)%6],CREAM)
	c.light(o+Vector3(0.,3.,5.),Color(1.,.88,.8))

static func cake(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var n=3
	var h=(high-2.)/n
	var ice=[PINK,CREAM,MINT][k%3]
	var body=[Color("f4d8a0"),CHOC,Color("e88a8a")][k%3]
	b.rod(o,o+Vector3.UP*.4,q.size.y*.46,CREAM,20)
	for i in n:
		var r=q.size.y*(.4-.1*i)
		var y=.4+h*i
		b.rod(o+Vector3.UP*y,o+Vector3.UP*(y+h*.5),r,body,20,-1.,false)
		b.rod(o+Vector3.UP*(y+h*.5),o+Vector3.UP*(y+h),r+.1,ice,20)
		for e in 12:
			var a=TAU*e/12.
			var d=Vector3(cos(a),0.,sin(a))
			if d.z>-.3:b.rod(o+d*(r+.06)+Vector3.UP*(y+h*.5),o+d*(r+.06)+Vector3.UP*(y+h*(.5-.14-.2*(e%2))),.3,ice,6,.16)
			b.box(o+d*(r-.3)+Vector3.UP*(y+h+.14),Vector3(.42,.4,.42),SWEET[(e+k)%6] if e%2==0 else CREAM,Basis(Vector3(1.,1.,.3).normalized(),a))
	var top=o+Vector3.UP*(.4+h*n)
	for i in 5:
		var p=top+Vector3(cos(TAU*i/5.),0.,sin(TAU*i/5.))*q.size.y*.12
		b.rod(p,p+Vector3.UP*1.2,.12,SWEET[i],6)
		Kit.glow(b,p+Vector3.UP*1.4,Vector3(.16,.34,.16),Color("ffc84a"),Basis(Vector3.UP,.7),1.)
	Toybox.ball(b,top+Vector3.UP*.5,.5,SWEET[0],SWEET[0]*1.2)
	c.light(o+Vector3(0.,3.,q.size.y*.5),Color(1.,.88,.74))

static func donut(b,m:Vector3,r:float,t:Basis,col:Color,rng):
	for i in 16:
		var a=TAU*i/16.
		var e=TAU*(i+1)/16.
		for j in 8:
			var u=TAU*j/8.
			var w=TAU*(j+1)/8.
			var f=func(x:float,y:float)->Vector3:return m+t*Vector3(cos(x)*(r+cos(y)*r*.42),sin(y)*r*.42,sin(x)*(r+cos(y)*r*.42))
			b.quad(f.call(a,u),f.call(a,w),f.call(e,w),f.call(e,u),(col if j in [0,1,2,3] else CRUST)*(1. if (i+j)%2==0 else 1.05))
	for i in 18:
		var a=i*2.4
		var y=rng.randf_range(.8,2.2)
		b.box(m+t*Vector3(cos(a)*(r+cos(y)*r*.4),sin(y)*r*.45,sin(a)*(r+cos(y)*r*.4)),Vector3(.5,.12,.14)*r*.36,SWEET[i%6],t*Basis(Vector3.UP,i))

static func donuts(c,q:Rect2,high:float,k:int):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var r=1.7
	for i in mini(4,int((high-.6)/1.3)):
		donut(b,o+Vector3(.24*sin(i*2.+k)-.6,.7+i*1.3,-.6),r,Basis.IDENTITY,[PINK,CHOC,CREAM,MINT][(i+k)%4],rng)
	donut(b,o+Vector3(2.6,2.,1.),1.5,Basis(Vector3.UP,-.2)*Basis(Vector3.RIGHT,PI*.5-.2),[CHOC,PINK,MINT][k%3],rng)

static func cones(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	for i in 2:
		var h=high*(1. if (i+k)%2==0 else .8)
		var p=o+Vector3(-2.+i*4.,0.,.8*i-.6)
		b.rod(p,p+Vector3.UP*.3,1.3,CREAM,12)
		b.rod(p+Vector3.UP*.3,p+Vector3.UP*h*.5,.24,CRUST,10,1.3)
		for e in 4:b.rod(p+Vector3.UP*h*(.2+.08*e),p+Vector3.UP*h*(.2+.08*e+.02),.5+.24*e,CRUST*.8,10)
		if i==0:
			for e in 3:Toybox.ball(b,p+Vector3([-.6,.6,0.][e],h*.5+[.6,.6,1.6][e],.2),1.02,[PINK,MINT,CHOC][(e+k)%3],[PINK,MINT,CHOC][(e+k)%3]*1.1)
			b.rod(p+Vector3(.4,h*.5+1.6,-.2),p+Vector3(1.4,h*.5+3.4,-.4),.2,CRUST,6)
		else:
			for e in 6:b.rod(p+Vector3(.12*sin(e*2.),h*.5+e*.42,.1*cos(e*2.)),p+Vector3(.12*sin(e*2.),h*.5+e*.42+.4,.1*cos(e*2.)),1.36-.22*e,CREAM if e%2==0 else CREAM*.93,12,1.2-.22*e)
			Toybox.ball(b,p+Vector3.UP*(h*.5+2.7),.36,SWEET[0],SWEET[0])

# Bonbon bandı.
static func belt(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var w=q.size.x-1.6
	b.box(o+Vector3(0.,1.2,0.),Vector3(w,.3,2.6),Color("4a4e58"))
	for i in int(w/2.4)+1:
		for z in [-1.,1.]:b.rod(o+Vector3(-w*.5+.4+i*2.3,0.,z),o+Vector3(-w*.5+.4+i*2.3,1.1,z),.14,Kit.STEEL,6)
	for z in [-1.4,1.4]:b.box(o+Vector3(0.,1.4,z),Vector3(w,.3,.14),PINK)
	for i in int(w/1.7):
		var p=o+Vector3(-w*.5+1.+i*1.7,1.36,0.)
		match (i+k)%3:
			0:
				b.box(p+Vector3.UP*.4,Vector3(1.1,.8,1.1),CHOC)
				b.box(p+Vector3.UP*.84,Vector3(.9,.1,.2),CREAM,Basis(Vector3.UP,.6))
			1:drop(b,p,.56,SWEET[(i+k)%6])
			_:wrapped(b,p+Vector3.UP*.5,Basis(Vector3.UP,.5),.46,SWEET[(i+k)%6])
	# Üstte krema sıkan makine.
	b.box(o+Vector3(-w*.1,high-1.4,-1.8),Vector3(4.6,2.4,2.2),MINT)
	b.box(o+Vector3(-w*.1,high*.5,-2.4),Vector3(3.6,high,1.),MINT*.9)
	for i in 3:b.rod(o+Vector3(-w*.1-1.3+i*1.3,high-1.8,0.),o+Vector3(-w*.1-1.3+i*1.3,high-3.,0.),.44,Color("d8dde0"),9,.1)
	b.box(o+Vector3(-w*.1,high-1.8,-.4),Vector3(4.4,.8,1.6),Color("d8dde0"))
	for i in 3:Kit.glow(b,o+Vector3(-w*.1-1.+i,high-1.,-.66),Vector3(.4,.4,.1),SWEET[i],Basis.IDENTITY,.9)
	c.person(o+Vector3(w*.3,0.,2.6),Basis(Vector3.UP,PI))
	c.light(o+Vector3(0.,3.4,3.),Color(1.,.88,.76))
