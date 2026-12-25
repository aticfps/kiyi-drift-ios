extends RefCounted
# Rafineri: damıtma kuleleri, küre tanklar, alev bacaları, yakıt depoları, boru yolları.
const Kit=preload("res://world/kit.gd")
const L=preload("res://world/land.gd")
const Works=preload("res://race/sites/works.gd")
const PALE:=[Color("c9ccc8"),Color("d8d3c4"),Color("b4bdc0")]

static func build(c):
	var rng=c.rng
	var track=c.track
	c.lamps(26.,1.1,7.2,Color(1.,.82,.5))
	Works.pipes(c)
	var flames=[5]
	c.pack([[9.,9.]],3.4,3.,.3,func(q,room):
		var p=q.get_center()
		if flames[0]<=0:return null
		if room<9. or track.beyond(p)>15. or not c.share("flare",p,5,100.):return false
		flames[0]-=1
		flare(c,L.xyz(p),minf(room-5.,15.))
		return true)
	var units=[9]
	c.pack([[30.,17.]],3.4,3.,.6,func(q,room):
		if units[0]<=0:return null
		if room<11. or track.beyond(q.get_center())>19. or not c.share("unit",q.get_center(),9,52.):return false
		units[0]-=1
		unit(c,q,minf(room-1.,18.))
		return true)
	c.pack([[27.,14.]],3.4,3.,.5,func(q,room):
		if room<7.6 or not c.apart("ball",q.get_center(),70.):return false
		balls(c,q)
		return true)
	c.pack([[19.,18.],[14.,13.]],3.,2.,.8,func(q,room):
		if room<2.6:return false
		depot(c,q,minf(room-.6,6.4))
		return true)
	c.pack([[12.,8.]],2.8,1.6,.6,func(q,room):
		var p=q.get_center()
		var o=L.xyz(p)
		var b=c.at(p)
		if room>5. and rng.randf()<.5:
			Kit.block(b,o,Vector3(11.,3.6,7.),Works.RUST[rng.randi()%5],Kit.TIN,rng,Basis.IDENTITY,Color("66625f"))
			Kit.glow(b,o+Vector3(2.,3.,3.56),Vector3(3.,.3,.1),Color("ffe2a8"),Basis.IDENTITY,.6)
		elif room>4.:
			var m=Kit.MAKERS[rng.randi()%Kit.MAKERS.size()]
			tanker(b,o+Vector3(0.,0.,-1.6),Basis.IDENTITY,m[1])
			tanker(b,o+Vector3(.8,0.,2.),Basis(Vector3.UP,PI),PALE[rng.randi()%3])
		else:valves(b,o,rng)
		return true)
	c.pack([[7.,3.4]],2.4,1.4,.4,func(q,_room):
		valves(c.at(q.get_center()),L.xyz(q.get_center()),rng)
		return true)
	c.sponsors(85.,1.5,true)

# Alev bacası: ince kule, tepesinde ateş; ışığı yola vurur.
static func flare(c,o:Vector3,high:float):
	var b=c.at(Vector2(o.x,o.z))
	b.box(o+Vector3.UP*.4,Vector3(5.,.9,5.),Color("77756f"))
	b.rod(o,o+Vector3.UP*high,.42,Color("b4bdc0"),8,.3)
	for k in 4:
		var a=TAU*k/4.+.6
		b.rod(o+Vector3(cos(a)*4.4,0.,sin(a)*4.4),o+Vector3.UP*high*.8,.05,Kit.STEEL,4)
	for k in 3:b.rod(o+Vector3.UP*high*(.3+.25*k),o+Vector3.UP*(high*(.3+.25*k)+.5),.5,Color("c8372d"),8,-1.,false)
	var t=o+Vector3.UP*high
	b.rod(t,t+Vector3.UP*.7,.55,Kit.DARK,8,.7)
	var had=b.tag
	b.tag=Vector2(Kit.LIGHT,.98)
	for k in 3:
		var s=[1.,.7,.42][k]
		var e=t+Vector3(.5*k,.7+1.2*k,-.1*k)
		b.rod(e,e+Vector3(.35,1.3*s+.5,0.),.95*s,[Color("ff6a1c"),Color("ffa52e"),Color("ffe27a")][k],7,.5*s)
	b.tag=had
	c.vents.append([t+Vector3.UP*4.4,1.2])
	c.light(o+Vector3(0.,5.,5.),Color(1.,.55,.22))

# Bir işlem ünitesi: üç kule, eşanjörler, çelik katlar, borular.
static func unit(c,q:Rect2,high:float):
	var rng=c.rng
	var p=q.get_center()
	var o=L.xyz(p)
	var b=c.at(p)
	b.box(o+Vector3.UP*.1,Vector3(29.,.24,16.),Color("8b887f"))
	var x=-11.
	var tops=[]
	for i in 3:
		var r=[1.5,1.1,1.9][(i+rng.randi()%2)%3]
		var h=high*[1.,.72,.86][i]
		var w=o+Vector3(x,0.,-3.)
		x+=6.4
		b.rod(w,w+Vector3.UP*h,r,PALE[i],12,-1.,false)
		b.rod(w+Vector3.UP*h,w+Vector3.UP*(h+r*.6),r,PALE[i]*1.05,12,r*.25)
		var n=int(h/3.)
		for k in range(1,n+1):
			b.rod(w+Vector3.UP*k*3.,w+Vector3.UP*(k*3.+.14),r+.85,Kit.STEEL,12,-1.)
			b.rod(w+Vector3.UP*(k*3.+.9),w+Vector3.UP*(k*3.+.98),r+.87,Color("d8a13a"),12,-1.,false)
			Kit.glow(b,w+Vector3((r+.8)*(1. if k%2==0 else -1.),k*3.+.5,r*.6),Vector3(.26,.26,.26),Color("ffe9b8"),Basis.IDENTITY,.7)
		b.box(w+Vector3(0.,h*.5,r+.2),Vector3(.5,h,.12),Kit.STEEL)
		b.rod(w+Vector3(r+.3,.4,.3),w+Vector3(r+.3,h,.3),.2,Color("c58a32"),7)
		Kit.glow(b,w+Vector3.UP*(h+r*.7),Vector3(.3,.3,.3),Color("ff4632"),Basis.IDENTITY,.7)
		tops.append(w+Vector3(r+.3,h,.3))
	for i in 2:b.rod(tops[i],Vector3(tops[i+1].x,tops[i].y,tops[i+1].z),.2,Color("c58a32"),7)
	# Çelik katlar arasında makineler.
	var f=o+Vector3(9.4,0.,-1.6)
	for e in [-1.,1.]:
		for z in [-1.,1.]:b.box(f+Vector3(e*3.6,3.4,z*3.6),Vector3(.24,6.8,.24),Kit.STEEL)
	for h in [.3,3.3,6.5]:
		b.box(f+Vector3.UP*h,Vector3(7.6,.16,7.6),Color("6b7278"))
		Kit.glow(b,f+Vector3(0.,h+1.9,3.62),Vector3(6.4,.1,.1),Color("ffe2a8"),Basis.IDENTITY,.6)
		for k in 2:b.rod(f+Vector3(-2.6,h+1.,-1.4+k*2.6),f+Vector3(2.6,h+1.,-1.4+k*2.6),.72,[Color("7f9a94"),Color("b9b7ae"),Color("9a6a4a")][(k+int(h))%3],9)
	for k in 4:
		var z=o.z+3.4+k*.9
		b.rod(Vector3(o.x-13.6,.8,z),Vector3(o.x+13.6,.8,z),.26,[Color("b9b7ae"),Color("c58a32"),Color("7f9a94"),Color("9b2f28")][k],8)
	c.vents.append([f+Vector3(1.,8.,0.),.8])
	c.vents.append([tops[0]+Vector3.UP,.6])
	c.light(o+Vector3(0.,4.6,7.),Color(1.,.9,.66))

static func balls(c,q:Rect2):
	var p=q.get_center()
	var o=L.xyz(p)
	var b=c.at(p)
	b.box(o+Vector3.UP*.08,Vector3(26.,.2,13.),Color("8b887f"))
	for i in 2:
		var w=o+Vector3(-6.6+i*13.2,4.,0.)
		var r=3.1
		for k in 8:
			var a=TAU*k/8.+.2
			b.rod(w+Vector3(cos(a)*r*.96,-4.,sin(a)*r*.96),w+Vector3(cos(a)*r*.96,.2,sin(a)*r*.96),.14,Kit.STEEL,5)
		for k in 8:
			var a=-PI*.5+PI*k/8.
			var e=-PI*.5+PI*(k+1)/8.
			b.rod(w+Vector3.UP*sin(a)*r,w+Vector3.UP*sin(e)*r,maxf(.05,cos(a)*r),PALE[i] if k!=4 else Color("c8372d"),16,maxf(.05,cos(e)*r),false)
		b.box(w+Vector3.UP*(r+.1),Vector3(1.6,.2,1.6),Kit.STEEL)
		for k in 9:b.box(w+Vector3(-r*.2+k*.0,-3.6+k*.8,r+.4-.04*k),Vector3(.9,.08,.4),Kit.STEEL)
	b.rod(o+Vector3(-4.,7.4,0.),o+Vector3(4.,7.4,0.),.2,Color("c58a32"),7)

# Yakıt depoları, çevresinde set.
static func depot(c,q:Rect2,high:float):
	var rng=c.rng
	var p=q.get_center()
	var o=L.xyz(p)
	var b=c.at(p)
	var s=q.size
	for i in 4:b.box(o+[Vector3(0.,.4,s.y*.5-.5),Vector3(0.,.4,-s.y*.5+.5),Vector3(s.x*.5-.5,.4,0.),Vector3(-s.x*.5+.5,.4,0.)][i],Vector3(s.x-.6 if i<2 else .5,.9,.5 if i<2 else s.y-.6),Color("8b887f"))
	var r=minf(s.x,s.y)*.5-2.
	var col=PALE[rng.randi()%3]
	Kit.tank(b,o,r,high,col,false)
	b.rod(o+Vector3.UP*high,o+Vector3.UP*(high+.5),r*.98,col*.94,16,r*.2)
	b.rod(o+Vector3.UP*high*.62,o+Vector3.UP*(high*.62+.5),r+.04,[Color("c8372d"),Color("2f6a8f"),Color("d8a13a")][rng.randi()%3],12,-1.,false)
	# Dışından dolanan merdiven.
	for k in 10:
		var a=PI*.15+k*.13
		b.box(o+Vector3(cos(a)*(r+.5),high*(k+1)/10.,sin(a)*(r+.5)),Vector3(.8,.1,.7),Kit.STEEL,Basis(Vector3.UP,-a))
	Kit.words(b,"%d"%(rng.randi()%89+10),o+Vector3(-r*.2,high*.36,r+.12),minf(1.4,high*.4),Kit.DARK)

static func tanker(b,p:Vector3,turn:Basis,col:Color):
	for x in [4.2,-1.6,-2.8,-4.]:
		for s in [-1.,1.]:
			var w=p+turn*Vector3(x,.5,s*1.)
			b.rod(w-turn.z*.18,w+turn.z*.18,.5,Color("1c1c1f"),7)
	b.box(p+turn*Vector3(-.4,.85,0.),Vector3(10.4,.3,1.),Kit.DARK,turn)
	b.box(p+turn*Vector3(4.4,1.75,0.),Vector3(2.1,2.1,2.4),col,turn)
	b.box(p+turn*Vector3(4.9,2.2,0.),Vector3(1.2,.75,2.44),Color("1f2a33"),turn)
	b.rod(p+turn*Vector3(-5.2,2.2,0.),p+turn*Vector3(2.9,2.2,0.),1.2,Color("d4d6d4"),12)
	b.rod(p+turn*Vector3(-1.6,2.2,0.),p+turn*Vector3(-.8,2.2,0.),1.23,Color("d8573a"),12)
	for x in [-3.6,-1.2,1.2]:b.rod(p+turn*Vector3(x,3.3,0.),p+turn*Vector3(x,3.6,0.),.36,Kit.STEEL,8)

static func valves(b,o:Vector3,rng):
	for k in 3:
		var col=[Color("b9b7ae"),Color("c58a32"),Color("9b2f28")][k]
		var z=(k-1)*.9
		b.rod(o+Vector3(-3.2,.5,z),o+Vector3(3.2,.5,z),.24,col,8)
		var x=rng.randf_range(-2.,2.)
		b.rod(o+Vector3(x,.5,z),o+Vector3(x,1.3,z),.1,Kit.STEEL,6)
		b.rod(o+Vector3(x,1.3,z),o+Vector3(x,1.38,z),.4,Color("c8372d"),9)
	for s in [-1.,1.]:b.box(o+Vector3(s*2.6,.25,0.),Vector3(.3,.5,2.6),Color("77756f"))
