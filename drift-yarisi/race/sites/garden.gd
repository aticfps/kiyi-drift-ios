extends RefCounted
# Dev bahçe: araba bir böcek kadar kalır. Dev papatyalar, laleler, ayçiçekleri, salyangozlar, uğur
# böcekleri, sulama kabı, saksılar, bahçe cüceleri, kürek, çit, kanat çırpan kelebekler.
const Kit=preload("res://world/kit.gd")
const L=preload("res://world/land.gd")
const Resort=preload("res://race/sites/resort.gd")
const Balloons=preload("res://race/sites/balloons.gd")
const LEAF:=[Color("5f9a3e"),Color("4c8440"),Color("7ab04a")]
const PETAL:=[Color("f6f0e4"),Color("e8506a"),Color("f0a03a"),Color("b06ad8"),Color("f28ab8"),Color("f4d040")]
const CLAY:=Color("c0683e")
const STEEL:=Color("8fb0b8")
const WOOD:=Color("a87a4c")

static func build(c):
	var rng=c.rng
	var track=c.track
	c.beside([16.,12.],2,2.8,func(q,room,k):
		if room<8. or Resort.rise(q)>3.4:return false
		can(c,q,minf(room,12.),k)
		return true,.2,61)
	c.beside([15.,11.],3,2.8,func(q,room,k):
		if room<7. or Resort.rise(q)>3.4:return false
		snail(c,q,minf(room,10.),k)
		return true,.55,61)
	c.beside([12.,11.],4,2.8,func(q,room,k):
		if room<9. or Resort.rise(q)>3.4:return false
		gnome(c,q,minf(room,13.),k)
		return true,.35,41)
	c.beside([14.,11.],3,2.8,func(q,room,k):
		if room<7. or Resort.rise(q)>3.4:return false
		pots(c,q,minf(room,11.),k)
		return true,.8,41)
	c.beside([11.,9.],3,2.6,func(q,room,k):
		if room<5. or Resort.rise(q)>3.2:return false
		ladybug(c,q,minf(room,6.),k)
		return true,.1,41)
	c.beside([12.,10.],2,2.8,func(q,room,k):
		if room<10. or Resort.rise(q)>3.4:return false
		tools(c,q,minf(room,14.),k)
		return true,.65,41)
	c.beside([13.,8.],2,2.6,func(q,room,k):
		if room<4.6 or Resort.rise(q)>3.:return false
		caterpillar(c,q,k)
		return true,.95,41)
	var n=[0]
	c.pack([[12.,11.],[8.,7.]],2.6,2.4,.17,func(q,room):
		if room<3.4 or track.beyond(q.get_center())>27. or n[0]>330 or Resort.rise(q)>4.:return false
		n[0]+=1
		var k=n[0]
		if q.size.x>11.:
			if k%5==0 and room>9.:gnome(c,q,minf(room,12.),k)
			elif k%5==1:berries(c,q,k)
			else:bed(c,q,minf(room,13.),k)
		elif room>5. and k%3!=0:flower(c,q.get_center(),minf(room,11.),k)
		elif k%2==0 and room>4.6:ladybug(c,q,4.6,k)
		else:grass(c,q)
		return true)
	c.along_road(15.,1.5,func(p,out,i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,.7):return
		# Beyaz bahçe çiti parçası; bazısının üstünde ışıklı kavanoz.
		var b=c.at(q)
		var t=Basis(Vector3.UP.cross(out),Vector3.UP,out)
		for k in 5:
			var o=p+t*Vector3(k*.7-1.4,0.,0.)
			b.box(o+Vector3.UP*.9,Vector3(.42,1.8,.14),Color("f4efe2"),t)
			b.box(o+Vector3.UP*1.8,Vector3(.3,.3,.14),Color("f4efe2"),t*Basis(Vector3.BACK,.785))
		for y in [.6,1.3]:b.box(p+Vector3.UP*y+out*.1,Vector3(3.6,.2,.1),Color("dcd5c4"),t)
		if i%2==0:
			b.rod(p+t.x*2.1,p+t.x*2.1+Vector3.UP*2.4,.12,WOOD,5)
			Kit.glow(b,p+t.x*2.1+Vector3.UP*2.8,Vector3(.6,.8,.6),Color("ffe08a"),Basis.IDENTITY,.7)
			b.rod(p+t.x*2.1+Vector3.UP*3.2,p+t.x*2.1+Vector3.UP*3.36,.42,STEEL,8)
			c.light(p+t.x*2.1+Vector3.UP*2.8,Color(1.,.86,.5))
		c.busy.append([q,2.]))
	c.along_road(8.,2.4,func(p,out,i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,1.2):return
		match i%4:
			0,2:flower(c,q,rng.randf_range(2.6,3.8),i,true)
			1:blades(c.at(q),p,i,3.)
			_:
				for k in 3:
					var o=p+Vector3(k*.9-.9,0.,.3*(k%2))
					c.at(q).box(o+Vector3.UP*.4,Vector3(1.2,.9,1.)*(1.-.12*k),Color("9a9488")*(1.+.05*k),Basis(Vector3(.1,1.,.1).normalized(),k+i))
		c.busy.append([q,1.4]))
	# Kelebekler: iki kanat ayrı düğüm, sallanınca çırpar.
	for i in 14:
		var m=track.length*(i+.4)/14.
		var s=1. if i%2==0 else -1.
		var p=track.place(m,s*(track.wall_at(m)+rng.randf_range(4.,8.)))
		if track.beyond(p)<3.:continue
		var at=L.xyz(p,rng.randf_range(3.4,5.))
		if not c.clear_of(p,at.y-L.y(p)):continue
		var col=PETAL[1+i%5]
		var body=c.at(p)
		body.box(at,Vector3(.16,.2,1.),Kit.DARK,Basis(Vector3.RIGHT,-.4))
		for e in [-1.,1.]:
			body.rod(at+Vector3(0.,.2,-.5),at+Vector3(e*.3,.5,-1.),.03,Kit.DARK,3)
			var node=Node3D.new()
			node.position=at
			c.add_child(node)
			var g=c.batch()
			var top=[Vector3(0.,0.,.1),Vector3(0.,0.,-.4),Vector3(e*1.3,.0,-1.),Vector3(e*1.5,.0,-.1)]
			var low=[Vector3(0.,0.,.5),Vector3(0.,0.,.1),Vector3(e*1.1,.0,.1),Vector3(e*.9,.0,1.)]
			for w in [[top,col],[low,col.lerp(Color.WHITE,.3)]]:
				g.quad(w[0][0],w[0][1],w[0][2],w[0][3],w[1])
				g.quad(w[0][3],w[0][2],w[0][1],w[0][0],w[1])
			g.box(Vector3(e*.9,.02,-.5),Vector3(.36,.05,.36),Color("26222a"))
			g.put(node,c.objects)
			c.waves.append([node,(0. if e>0. else PI)+i,.5,at.y])
	c.sponsors(140.,1.4)

static func blades(b,p:Vector3,k:int,h:float):
	for i in 9:
		var a=i*2.4+k
		var o=p+Vector3(cos(a),0.,sin(a))*(.2+.1*i)
		var way=Vector3(cos(a),0.,sin(a))
		var e=o+way*h*.4+Vector3.UP*h*(.7+.3*sin(i*1.3))
		var s=way.cross(Vector3.UP)*.17
		var m=o.lerp(e,.5)+Vector3.UP*h*.14
		for f in [1.,-1.]:
			b.quad(o-s*f,m-s*f,m+s*f,o+s*f,LEAF[i%3])
			b.tri(m-s*f,e,m+s*f,LEAF[i%3]*1.1)

static func grass(c,q:Rect2):
	for i in 4:
		var p=q.position+q.size*Vector2(.24+.52*(i%2),.24+.5*int(i/2.))
		blades(c.at(p),L.xyz(p),i,3.4)

static func leaf(b,o:Vector3,way:Vector3,s:float,col:Color):
	var r=way.cross(Vector3.UP).normalized()*s*.3
	var m=o+way*s*.5+Vector3.UP*s*.34
	var e=o+way*s+Vector3.UP*s*.12
	for f in [1.,-1.]:
		var u=r*f
		b.tri(o,m-u,m,col)
		b.tri(o,m,m+u,col*.88)
		b.tri(m-u,e,m,col*1.06)
		b.tri(m,e,m+u,col*.92)

# Dev çiçek: k%4 papatya, lale, ayçiçeği, gül. Yüzü yukarı ve kameraya bakar.
static func flower(c,p:Vector2,high:float,k:int,small:=false):
	var b=c.at(p)
	var o=L.xyz(p,-.2)
	var kind=k%4
	var s=clampf(high*.24,.7,2.3)
	var h=maxf(1.2,high-s*1.1)
	var bend=Vector3(.3*sin(k*2.),0.,.24)*h*.3
	var had=o
	for i in 4:
		var u=(i+1)/4.
		var e=o+Vector3.UP*h*u+bend*u*u
		b.rod(had,e,.09*s+.08,LEAF[1],6,-1.,false)
		had=e
	for i in 2:
		var a=k*1.3+i*2.6
		leaf(b,o+Vector3.UP*h*(.2+.2*i),Vector3(cos(a),0.,sin(a)),s*1.5,LEAF[(k+i)%3])
	var t=Basis(Vector3.UP,.3*sin(k))*Basis(Vector3.RIGHT,.5)
	var col=PETAL[k%6]
	match kind:
		0,2:
			var gold=Color("f2c230") if kind==0 else Color("6a4426")
			if kind==2:col=Color("f4be2c")
			var n=11 if kind==0 else 16
			for r in 2:
				for i in n:
					var a=TAU*(i+.5*r)/n
					var d=t*Vector3(cos(a),.1+.14*r,sin(a))
					var x=t*Vector3(-sin(a),0.,cos(a))*s*(.2 if kind==0 else .16)
					var m=had+d*s*.8
					b.quad(had+d*s*.3-x*.6,m-x,m+x,had+d*s*.3+x*.6,col*(1.-.08*r))
					b.tri(m-x,had+d*s*1.24,m+x,col*(.96-.08*r))
			b.rod(had-t.y*.1*s,had+t.y*.24*s,s*.42,gold,12,s*.34)
			for i in (0 if small else 9):b.box(had+t*Vector3(cos(i*2.4)*.07*i*s*.45,.26*s,sin(i*2.4)*.07*i*s*.45),Vector3.ONE*.1*s,gold*1.24,t)
		1:
			Balloons.lathe(b,had-Vector3.UP*.1*s,[[0.,.12*s],[.24*s,.64*s],[.9*s,.72*s],[1.3*s,.56*s]],12,func(i,r):return col*(1. if int(i/2.)%2==0 else .84)*(1.+.06*r),t)
			for i in 6:
				var a=TAU*i/6.
				var e=TAU*(i+.5)/6.
				var f=TAU*(i+1)/6.
				b.tri(had+t*Vector3(cos(f)*.56,1.2,sin(f)*.56)*s,had+t*Vector3(cos(a)*.56,1.2,sin(a)*.56)*s,had+t*Vector3(cos(e)*.6,1.75,sin(e)*.6)*s,col*(1.08 if i%2==0 else .94))
				b.tri(had+t*Vector3(cos(a)*.56,1.2,sin(a)*.56)*s,had+t*Vector3(cos(f)*.56,1.2,sin(f)*.56)*s,had+t*Vector3(cos(e)*.6,1.75,sin(e)*.6)*s,col*.7)
		_:
			for r in 3:
				var n=7-r*2
				for i in n:
					var a=TAU*i/n+r*.7
					var d=t*Vector3(cos(a),0.,sin(a))
					var x=t*Vector3(-sin(a),0.,cos(a))*s*(.42-.08*r)
					var w=s*(.84-.27*r)
					var y=t.y*s*(.1+.26*r)
					b.quad(had+y*.4-x*.4,had+d*w+y-x,had+d*w+y+x,had+y*.4+x*.4,col*(1.-.1*r+.06*(i%2)))
					b.quad(had+d*w+y-x,had+y*.4-x*.4,had+y*.4+x*.4,had+d*w+y+x,col*.72)
			b.rod(had,had+t.y*s*.8,s*.3,col*.78,7,s*.16)

static func bed(c,q:Rect2,high:float,k:int):
	for i in 4:
		var p=q.position+q.size*Vector2(.24+.52*(i%2),.26+.5*int(i/2.))
		flower(c,p,high*(.62 if i<2 else .42)+1.2*sin(i*2.+k),k*4+i+k)
	blades(c.at(q.get_center()),L.xyz(q.get_center()),k,2.6)

# Salyangoz: sarmal kabuk, antenli gövde.
static func snail(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var s=minf(high/8.6,1.1)
	var way=1. if k%2==0 else -1.
	var skin=Color("d8b890")
	var had=o+Vector3(-5.6*way,.4,1.)*s
	for i in 7:
		var u=(i+1)/7.
		var e=o+Vector3((-5.6+9.4*u)*way,.4+.8*u*u,1.+.5*sin(u*3.))*s
		b.rod(had,e,(.3+1.*sin(u*2.4))*s,skin*(1. if i%2==0 else .95),9,(.3+1.*sin(minf(1.,u+.14)*2.4))*s)
		had=e
	b.rod(had,had+Vector3(1.*way,1.9,.2)*s,.9*s,skin,9,.7*s)
	var h=had+Vector3(1.*way,1.9,.2)*s
	b.box(h+Vector3(.2*way,.3,0.)*s,Vector3(1.4,1.2,1.3)*s,skin)
	for z in [-.4,.4]:
		b.rod(h+Vector3(.3*way,.7,z)*s,h+Vector3(1.1*way,2.3,z*1.6)*s,.13*s,skin,5)
		b.box(h+Vector3(1.1*way,2.5,z*1.6)*s,Vector3(.5,.5,.5)*s,Color("f6f2e6"))
		b.box(h+Vector3(1.2*way,2.52,z*1.6+.22)*s,Vector3(.24,.26,.14)*s,Color("1c1a22"))
	b.box(h+Vector3(.6*way,.1,.66)*s,Vector3(.6,.12,.08)*s,Color("8a5a44"))
	# Kabuk: küçülen halkalar, yan yüzünde sarmal.
	var m=o+Vector3(-1.4*way,4.,.3)*s
	var col=[Color("c8643a"),Color("9a6ab8"),Color("4f9a8a")][k%3]
	for z in 5:
		var r=(3.4-.52*z)*s
		for e in [-1.,1.]:
			if e<0. and z>1:continue
			b.rod(m+Vector3(0.,0.,e*z*.42*s),m+Vector3(0.,0.,e*(z+1)*.42*s),r,col*(1.-.07*z),18,r-.4*s)
	for i in 34:
		var a=i*.42
		var r=(3.1-.085*i)*s
		b.box(m+Vector3(cos(a)*r,sin(a)*r,(.75+.055*i)*s),Vector3(.95,.5,.4)*s,Color("f0dcb4"),Basis(Vector3.BACK,a+PI*.5))
	for i in 5:b.box(o+Vector3((-6.4-i*.8)*way,.06,1.2+.3*(i%2))*s,Vector3(.9,.05,1.2)*s,Color("cfe0c0"),Basis(Vector3.UP,.2*i))

static func ladybug(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var s=minf(high/4.2,1.2)
	var t=Basis(Vector3.UP,[.3,-.4,2.6][k%3])
	var red=[Color("d8322c"),Color("f0a02c"),Color("d8322c")][k%3]
	var ink=Color("1e1c24")
	for i in 6:
		var x=-1.6+(i%3)*1.6
		var e=1. if i<3 else -1.
		b.rod(o+t*Vector3(x,1.,e*2.)*s,o+t*Vector3(x*1.2,1.2,e*3.1)*s,.16*s,ink,5)
		b.rod(o+t*Vector3(x*1.2,1.2,e*3.1)*s,o+t*Vector3(x*1.4,0.,e*3.7)*s,.13*s,ink,5)
	Balloons.lathe(b,o+Vector3.UP*.8*s,[[0.,2.8*s],[.7*s,3.*s],[1.7*s,2.5*s],[2.5*s,1.5*s],[2.8*s,.06]],18,func(i,_r):return red*(1. if i%2==0 else .94),t)
	b.box(o+t*Vector3(-.2,2.3,0.)*s,Vector3(5.6,.0,.0)+Vector3(0.,.1,.12)*s,ink,t)
	for i in 8:
		var a=.5+int(i/2.)*.72
		var e=1. if i%2==0 else -1.
		var d=Vector3(cos(a),0.,sin(a)*e)
		var r=[2.1,1.5,2.,1.6][int(i/2.)]
		var y=.8+2.8*sqrt(maxf(.0,1.-(r/3.05)*(r/3.05)))
		b.rod(o+t*(d*r+Vector3.UP*(y-.2))*s,o+t*(d*(r+.12)+Vector3.UP*(y+.06))*s,.55*s,ink,9)
	for i in 5:b.box(o+t*Vector3(1.9-i*.95,3.66-.24*absf(i-2.)-.12*(i-2)*(i-2),0.)*s,Vector3(1.,.12,.14)*s,ink,t)
	b.rod(o+t*Vector3(2.4,1.3,0.)*s,o+t*Vector3(3.7,1.4,0.)*s,1.5*s,ink,11,1.*s)
	for e in [-1.,1.]:
		b.box(o+t*Vector3(3.3,2.1,e*.8)*s,Vector3(.7,.5,.6)*s,Color("f6f2e6"),t)
		b.rod(o+t*Vector3(3.6,2.1,e*.4)*s,o+t*Vector3(4.6,3.1,e*.9)*s,.08*s,ink,4)
		b.box(o+t*Vector3(4.6,3.1,e*.9)*s,Vector3(.3,.3,.3)*s,ink,t)

# Yan yatmış ya da dik dev sulama kabı, ağzından su akar.
static func can(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center(),-.2)
	var s=minf(high/9.6,1.2)
	var col=[Color("4f9ab0"),Color("d8604a"),Color("5aa860")][k%3]
	var way=1. if k%2==0 else -1.
	var m=o+Vector3(-1.6*way,0.,0.)*s
	b.rod(m,m+Vector3.UP*5.6*s,3.*s,col,18,2.6*s)
	for y in [.2,2.7,5.2]:b.rod(m+Vector3.UP*y*s,m+Vector3.UP*(y+.3)*s,(3.1-.07*y)*s,col*.84,18,-1.,false)
	b.rod(m+Vector3.UP*5.6*s,m+Vector3.UP*5.8*s,2.4*s,Color("2c5a6a"),16)
	b.quad(m+Vector3(-2.4,5.6,1.)*s,m+Vector3(.3,5.6,2.4)*s,m+Vector3(.3,7.2,1.8)*s,m+Vector3(-1.8,6.9,.6)*s,col*1.06)
	# Sap ve emzik.
	var had=m+Vector3(-2.2*way,5.,0.)*s
	for i in 8:
		var a=PI*(1.15-1.1*(i+1)/8.)
		var e=m+Vector3(cos(a)*2.9*way,6.+3.*sin(a),0.)*s
		b.rod(had,e,.32*s,col*.9,7)
		had=e
	var tip=m+Vector3(7.2*way,6.8,.6)*s
	b.rod(m+Vector3(2.3*way,1.6,0.)*s,tip,.8*s,col*.95,10,.46*s)
	b.rod(m+Vector3(2.5*way,4.8,0.)*s,m+Vector3(5.*way,4.7,.3)*s,.18*s,col*.8,5)
	var d=Vector3(way*.8,.2,.4).normalized()
	b.rod(tip,tip+d*1.1*s,.5*s,col*.9,12,1.3*s)
	b.rod(tip+d*1.1*s,tip+d*1.2*s,1.3*s,Color("e8c860"),12)
	for i in 9:
		var f=tip+d*1.2*s+Vector3(.3*sin(i*2.),.3*cos(i*2.),.4*sin(i*3.))
		var g=f+Vector3(way*(.8+.12*i),-6.4*s,.6+.1*i)
		for j in 3:Kit.glow(b,f.lerp(g,(j+.2+.1*(i%3))/3.)+Vector3(0.,.5*sin(j*1.1),0.),Vector3(.12,1.1,.12),Color("9adcf4"),Basis(Vector3.BACK,.14*way),.6)
	b.rod(o+Vector3(6.*way,.24,1.6)*s,o+Vector3(6.*way,.3,1.6)*s,2.4*s,Color("4a90b0"),14)
	Kit.words(b,"BLOOM",m+Vector3(0.,3.2,2.86)*s,1.1*s,Color("f6f2e6"))

# Bahçe cücesi: sivri külah, ak sakal, fener ya da olta.
static func gnome(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center(),-.1)
	var s=minf(high/10.4,1.15)
	var coat=[Color("3f6ab0"),Color("4f8a4a"),Color("8a4a9a")][k%3]
	var hat=[Color("d8382e"),Color("e8a02c"),Color("d8382e")][k%3]
	var skin=Color("eebc98")
	b.rod(o,o+Vector3.UP*.5*s,3.*s,Color("8a9a5a"),14)
	for e in [-1.,1.]:
		b.box(o+Vector3(e*.9,1.,.6)*s,Vector3(1.3,1.,2.)*s,Color("5a3a28"))
		b.rod(o+Vector3(e*.8,1.2,0.)*s,o+Vector3(e*.7,2.4,0.)*s,.7*s,Color("7a6a54"),8)
	Balloons.lathe(b,o+Vector3.UP*2.*s,[[0.,1.9*s],[.8*s,2.*s],[2.*s,1.7*s],[2.9*s,1.*s]],14,func(i,_r):return coat*(1. if i%2==0 else .93))
	b.rod(o+Vector3.UP*2.8*s,o+Vector3.UP*3.2*s,2.02*s,Color("3a2a20"),14,-1.,false)
	b.box(o+Vector3(0.,3.,2.)*s,Vector3(.8,.6,.2)*s,Color("e8c040"))
	var h=o+Vector3.UP*5.6*s
	Balloons.lathe(b,h,[[-1.*s,.8*s],[-.3*s,1.3*s],[.5*s,1.3*s],[1.*s,.9*s]],12,func(_i,_r):return skin)
	b.box(h+Vector3(0.,-.05,1.4)*s,Vector3(.6,.5,.6)*s,Color("e8a084"))
	for e in [-1.,1.]:
		b.box(h+Vector3(e*.5,.3,1.2)*s,Vector3(.26,.32,.16)*s,Color("1e1c24"))
		b.box(h+Vector3(e*.5,.62,1.2)*s,Vector3(.6,.18,.2)*s,Color("f4f0e8"))
	for i in 7:
		var x=(i-3)*.42
		b.rod(h+Vector3(x,-.3,1.15-.06*absf(i-3.))*s,h+Vector3(x*.6,-2.3+.34*absf(i-3.),1.7)*s,.34*s,Color("f4f0e8")*(1. if i%2==0 else .93),6,.1*s)
	b.rod(h+Vector3.UP*.8*s,h+Vector3(.3*sin(k),4.4,-.4)*s,1.5*s,hat,14,.08*s)
	b.rod(h+Vector3.UP*.7*s,h+Vector3.UP*1.*s,1.56*s,hat*.8,14)
	var a=h+Vector3(1.7,-1.2,0.)*s
	var f=a+Vector3(1.3,-.9,1.2)*s
	b.rod(a,f,.5*s,coat*1.08,7,.4*s)
	b.box(f,Vector3(.8,.8,.8)*s,skin)
	b.rod(h+Vector3(-1.7,-1.2,0.)*s,h+Vector3(-2.2,-2.8,.8)*s,.5*s,coat*1.08,7,.4*s)
	if k%2==0:
		b.rod(f+Vector3.UP*.2*s,f+Vector3(.2,1.2,.6)*s,.09*s,WOOD,5)
		Kit.glow(b,f+Vector3(.3,.4,.8)*s,Vector3(.8,1.,.8)*s,Color("ffd070"),Basis.IDENTITY,.9)
		b.rod(f+Vector3(.3,.9,.8)*s,f+Vector3(.3,1.4,.8)*s,.6*s,Kit.DARK,6,.1*s)
		c.light(f+Vector3(.3,.6,1.8),Color(1.,.8,.46))
	else:
		b.rod(f-Vector3.UP*.6*s,f+Vector3(1.4,3.6,.6)*s,.1*s,WOOD,5)
		b.rod(f+Vector3(1.4,3.6,.6)*s,f+Vector3(1.8,-1.4,.8)*s,.03,Color("f4f0e8"),3)
		b.box(f+Vector3(1.8,-1.6,.8)*s,Vector3(.9,.4,.2)*s,Color("e8804a"))

# Toprak saksılar: biri devrik, içinden sarmaşık; dik olanda kaktüs ya da sardunya.
static func pots(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center(),-.1)
	var s=minf(high/9.,1.1)
	var p=o+Vector3(-3.,0.,-.4)*s
	b.rod(p,p+Vector3.UP*4.*s,1.9*s,CLAY,16,2.8*s)
	b.rod(p+Vector3.UP*3.4*s,p+Vector3.UP*4.6*s,3.*s,CLAY*1.1,16)
	b.rod(p+Vector3.UP*4.6*s,p+Vector3.UP*4.66*s,2.6*s,Color("4a3426"),14)
	if k%2==0:
		Balloons.lathe(b,p+Vector3.UP*4.4*s,[[0.,1.3*s],[1.2*s,1.7*s],[2.6*s,1.5*s],[3.6*s,.8*s],[3.9*s,.05]],14,func(i,_r):return LEAF[1]*(1.1 if i%2==0 else .82))
		for i in 3:b.box(p+Vector3(cos(i*2.1)*.7,8.2-.1*i,sin(i*2.1)*.7+.3)*s,Vector3(.9,.7,.9)*s,PETAL[4],Basis(Vector3.UP,i))
	else:
		for i in 9:
			var a=i*2.4
			var e=p+Vector3(cos(a)*(.5+.24*i),5.6+.9*(i%3),sin(a)*(.5+.2*i))*s
			b.rod(p+Vector3.UP*4.6*s,e,.1*s,LEAF[1],4)
			b.box(e,Vector3(1.5,1.1,1.5)*s,PETAL[1] if i%3!=0 else LEAF[2],Basis(Vector3(.2,1.,.1).normalized(),a))
	# Devrik saksı.
	var d=o+Vector3(3.2,1.9,1.)*s
	var t=Basis(Vector3.UP,-.5)
	b.rod(d-t.x*1.8*s,d+t.x*1.6*s,1.3*s,CLAY*.94,14,2.*s)
	b.rod(d+t.x*1.3*s,d+t.x*2.2*s,2.1*s,CLAY*1.06,14)
	b.rod(d+t.x*2.2*s,d+t.x*2.24*s,1.8*s,Color("3a281e"),14)
	b.rod(d+t*Vector3(3.6,-1.9,0.)*s,d+t*Vector3(3.6,-1.3,0.)*s,1.8*s,Color("4a3426"),10,.7*s)
	for i in 3:flower(c,q.get_center()+Vector2(4.4+i*.9,2.2-i*1.1)*s,2.4,k+i*5+1,true)

# Toprağa saplanmış kürek ile tırmık, yanda hortum halkası.
static func tools(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center(),-.1)
	var s=minf(high/12.,1.1)
	var grip=[Color("d8382e"),Color("3f8a5a")][k%2]
	var t=Basis(Vector3.BACK,.14)
	b.quad(o+t*Vector3(-3.8,4.4,.1)*s,o+t*Vector3(-3.4,-.2,.2)*s,o+t*Vector3(-1.4,-.2,.2)*s,o+t*Vector3(-1.,4.4,.1)*s,STEEL)
	b.box(o+t*Vector3(-2.4,2.2,.3)*s,Vector3(.4,4.4,.3)*s,STEEL*1.2,t)
	b.rod(o+t*Vector3(-2.4,4.,0.)*s,o+t*Vector3(-2.4,6.6,0.)*s,.3*s,STEEL*.8,8)
	b.rod(o+t*Vector3(-2.4,6.4,0.)*s,o+t*Vector3(-2.4,10.8,0.)*s,.62*s,grip,10)
	b.rod(o+t*Vector3(-2.4,10.8,0.)*s,o+t*Vector3(-2.4,11.3,0.)*s,.62*s,grip*.8,10,.2*s)
	var u=Basis(Vector3.BACK,-.1)
	for i in 3:
		var x=2.+(i-1)*.9
		b.rod(o+u*Vector3(x,0.,0.)*s,o+u*Vector3(x,3.4,0.)*s,.16*s,STEEL,6)
	b.box(o+u*Vector3(2.,3.4,0.)*s,Vector3(2.2,.34,.34)*s,STEEL,u)
	b.rod(o+u*Vector3(2.,3.4,0.)*s,o+u*Vector3(2.,5.4,0.)*s,.26*s,STEEL*.8,7)
	b.rod(o+u*Vector3(2.,5.2,0.)*s,o+u*Vector3(2.,9.,0.)*s,.52*s,grip,10,.6*s)
	for r in 3:
		for i in 16:
			var a=TAU*i/16.
			var e=TAU*(i+1)/16.
			var w=(2.2-.12*r)*s
			var m=o+Vector3(.4,.35+.44*r,3.)*s
			b.rod(m+Vector3(cos(a),0.,sin(a)*.7)*w,m+Vector3(cos(e),0.,sin(e)*.7)*w,.26*s,Color("58a84a")*(1.-.08*r),6,-1.,false)

static func caterpillar(c,q:Rect2,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var way=1. if k%2==0 else -1.
	for i in 8:
		var u=i/7.
		var p=o+Vector3((-5.+9.6*u)*way,1.2+.9*sin(u*7.),.4*sin(u*5.))
		var r=1.15-.06*absf(i-4.)
		Balloons.lathe(b,p,[[-r,.1],[-.7*r,.72*r],[0.,r],[.7*r,.72*r],[r,.1]],10,func(_i,_r):return [Color("8ac04a"),Color("f0d050")][i%2])
		for e in [-.5,.5]:b.box(p+Vector3(0.,-r+.0,e*1.2),Vector3(.3,.6,.3),Color("d8604a"))
		if i==7:
			var h=p+Vector3(.9*way,.9,0.)
			Balloons.lathe(b,h,[[-1.2,.1],[-.8,1.],[0.,1.3],[.8,1.],[1.2,.1]],10,func(_i,_r):return Color("e0604a"))
			for e in [-.45,.45]:
				b.box(h+Vector3(e+.2*way,.3,1.15),Vector3(.44,.56,.2),Color("f6f2e6"))
				b.box(h+Vector3(e+.28*way,.28,1.26),Vector3(.2,.3,.1),Color("1c1a22"))
				b.rod(h+Vector3(e,1.,0.),h+Vector3(e*1.8,2.1,0.),.07,Color("2c2a32"),4)
				b.box(h+Vector3(e*1.8,2.2,0.),Vector3(.3,.3,.3),Color("f0d050"))
	blades(b,o+Vector3(-5.8*way,0.,-1.6),k,3.)

# Çilek tarlası: tohumlu dev çilekler, yaprakların altında.
static func berries(c,q:Rect2,k:int):
	for i in 5:
		var p=q.position+q.size*Vector2(.16+.17*i,.3+.42*((i+k)%2))
		var b=c.at(p)
		var o=L.xyz(p)
		var s=.9+.25*((i+k)%3)
		var t=Basis(Vector3.BACK,.5*sin(i*2.+k))
		Balloons.lathe(b,o+Vector3.UP*.1,[[0.,.12*s],[.5*s,.7*s],[1.3*s,1.1*s],[1.8*s,.8*s],[1.9*s,.1]],12,func(j,_r):return Color("e0343a")*(1. if j%2==0 else .92),t)
		for j in 12:
			var a=j*2.4
			var y=.5+.09*j
			var r=lerpf(.72,1.1,clampf((y-.5)/.8,0.,1.))
			b.box(o+t*Vector3(cos(a)*r,y+.1,sin(a)*r)*s,Vector3(.13,.2,.13)*s,Color("f4d868"),t)
		for j in 6:
			var a=j*1.05
			leaf(b,o+t*Vector3(0.,1.95*s,0.),Vector3(cos(a),0.,sin(a)),1.1*s,LEAF[j%3])
