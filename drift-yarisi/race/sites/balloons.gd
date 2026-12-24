extends RefCounted
# Balon şenliği: salınan renk renk sıcak hava balonları, yere serilmiş şişenler, çift kanatlı
# uçaklar, saman balyaları, çadırlar, yemek arabaları, rüzgâr tulumu, piknikçiler.
const Kit=preload("res://world/kit.gd")
const L=preload("res://world/land.gd")
const Airfield=preload("res://race/sites/airfield.gd")
const HUES:=[[Color("d8432f"),Color("f3efe4"),Color("f0b63e")],[Color("2f76b8"),Color("f0d24a"),Color("e8613a")],[Color("e0588a"),Color("f3efe4"),Color("7a4f9c")],[Color("f07a2c"),Color("2f8f9a"),Color("f3d79a")],[Color("3f9a6a"),Color("f3efe4"),Color("d8432f")],[Color("7a4f9c"),Color("f0b63e"),Color("4fb0c8")],[Color("23344d"),Color("e8b03a"),Color("d8432f")]]
const WICKER:=Color("a5794e")

static func build(c):
	var rng=c.rng
	var track=c.track
	var n=[0]
	c.beside([11.,11.],30,3.,func(q,room,k):
		if room<11.:return false
		var r=clampf((room-3.)/3.4,2.8,4.4)
		balloon(c,q.get_center(),r,minf(room-2.4*r-1.6,1.5+(k%4)*1.6),k)
		n[0]+=1
		return true,.3,25)
	c.beside([18.,12.],5,2.8,func(q,room,k):
		if room<4.:return false
		flat(c,q,minf(room,6.),k)
		return true,.6)
	c.beside([15.,12.],5,2.8,func(q,room,k):
		if room<4.4:return false
		apron(c,q,k)
		return true,.1)
	c.beside([24.,16.],2,3.,func(q,room,k):
		if room<9.:return false
		Airfield.hangar(c,q,k)
		return true,.85,33)
	c.beside([14.,9.],10,2.4,func(q,room,k):
		if room<4.:return false
		if k%3==0:food(c,q,k)
		elif k%3==1:tents(c,q,k)
		else:picnic(c,q)
		return true,.45)
	c.pack([[12.,12.]],2.6,3.,.7,func(q,room):
		if room<13. or n[0]>62 or not c.apart("float",q.get_center(),19.):return false
		var r=clampf((room-4.)/4.,3.,4.8)
		balloon(c,q.get_center(),r,minf(room-2.4*r-1.6,rng.randf_range(3.,9.)),n[0]+3)
		n[0]+=1
		return true)
	c.pack([[18.,12.],[14.,9.]],2.6,2.,.5,func(q,room):
		var p=q.get_center()
		if track.beyond(p)>32.:return false
		var roll=rng.randf()
		if q.size.x>16.:
			if room<4.4:return false
			if roll<.5:flat(c,q,minf(room,6.),rng.randi()%7)
			else:apron(c,q,rng.randi()%7)
		elif room<4. or roll<.5:picnic(c,q)
		elif roll<.75:tents(c,q,rng.randi()%7)
		else:food(c,q,rng.randi()%7)
		return true,99.,false)
	# Saman balyaları, direkler arası flamalar.
	c.along_road(10.,1.8,func(p,out,i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,1.):return
		var b=c.at(q)
		var x=Vector3.UP.cross(out)
		if i%3==0:
			var t=Basis(x,Vector3.UP,out)
			for k in 3:b.box(p+t*Vector3((k%2)*1.3-.6,.36+.7*int(k/2.),0.),Vector3(1.26,.68,.8),Color("d2ae5c")*rng.randf_range(.88,1.08),t)
			c.busy.append([q,1.5])
		elif out.z<.2 and c.empty(q,3.):
			for s in [-1.,1.]:b.rod(p+x*s*3.,p+x*s*3.+Vector3.UP*3.,.06,Color("f3efe4"),5)
			for k in 9:
				var u=(k+.5)/9.
				var o=p+x*(u*6.-3.)+Vector3.UP*(2.9-1.8*u*(1.-u))
				b.tri(o-x*.26,o+x*.26,o-Vector3.UP*.62,HUES[k%7][0])
			c.busy.append([q,3.2]),true)
	c.lamps(44.,1.4,5.2)
	c.sponsors(110.)
	# Rüzgâr tulumu.
	for k in 3:
		for tries in 40:
			var p=track.place((k+.3+tries*.02)*track.length/3.,-(track.wall+4.))
			if track.beyond(p)<2.6 or not c.empty(p,1.5):continue
			var o=L.xyz(p)
			var b=c.at(p)
			b.rod(o,o+Vector3.UP*5.6,.08,Color("f3efe4"),5)
			for j in 5:b.rod(o+Vector3(.2+j*.6,5.4-.05*j*j,.1*j),o+Vector3(.8+j*.6,5.4-.05*(j+1)*(j+1),.1*(j+1)),.42-.05*j,Color("e0602a") if j%2==0 else Color("f3efe4"),8,.37-.05*j)
			c.busy.append([p,1.])
			break

# Döndürülmüş gövde: [y, r] halkaları; renkler dilim dilim.
static func lathe(b,o:Vector3,rings:Array,n:int,paint:Callable,turn:=Basis.IDENTITY):
	for r in rings.size()-1:
		for i in n:
			var a=TAU*i/n
			var e=TAU*(i+1)/n
			var p=func(k:int,w:float)->Vector3:return o+turn*Vector3(cos(w)*rings[k][1],rings[k][0],sin(w)*rings[k][1])
			b.quad(p.call(r+1,a),p.call(r+1,e),p.call(r,e),p.call(r,a),paint.call(i,r))

static func paint(k:int)->Callable:
	var h=HUES[k%7]
	match k%5:
		0:return func(i,_r):return h[int(i/2.)%2]
		1:return func(i,r):return h[2] if r in [4,5] else h[i%2]
		2:return func(i,r):return h[(i+r*2)%3]
		3:return func(i,r):return h[0] if r%3==0 else (h[1] if r%3==1 else h[2])
	return func(i,r):return h[1] if (int(i/2.)+int(r/2.))%2==0 else h[0]

const SHAPE:=[[0.,.2],[.22,.36],[.52,.62],[.86,.86],[1.2,.98],[1.5,1.],[1.8,.93],[2.06,.74],[2.24,.46],[2.32,.1]]

# Balon kendi düğümündedir: c.waves ile hafifçe salınır.
static func balloon(c,p:Vector2,r:float,lift:float,k:int):
	var ground=L.xyz(p)
	var node=Node3D.new()
	node.position=Vector3(p.x,0.,p.y)
	c.add_child(node)
	var b=c.batch()
	lift=maxf(lift,.5)
	var o=Vector3(0.,ground.y+lift,0.)
	# Sepet, halatlar, ocak.
	b.box(o+Vector3.UP*.55,Vector3(1.3,1.,1.3),WICKER)
	for y in 3:b.box(o+Vector3.UP*(.2+.34*y),Vector3(1.36,.08,1.36),WICKER*.8)
	b.box(o+Vector3.UP*1.08,Vector3(1.5,.14,1.5),Color("6a4d33"))
	for x in [-1.,1.]:
		for z in [-1.,1.]:
			b.rod(o+Vector3(x*.6,1.1,z*.6),o+Vector3(x*r*.2,2.6,z*r*.2),.03,Kit.DARK,3)
			b.rod(o+Vector3(x*.72,.5,z*.72),o+Vector3(x*.72,.9,z*.72),.16,Color("d6c29a"),6)
	Kit.glow(b,o+Vector3.UP*2.1,Vector3(.34,.8,.34),Color("ffb347"),Basis(Vector3.UP,.6),.9)
	for i in 2:
		b.box(o+Vector3(-.3+i*.6,1.4,0.),Vector3(.36,.7,.3),[Color("d9483b"),Color("3f7fb0"),Color("f0b63e")][(i+k)%3])
		b.box(o+Vector3(-.3+i*.6,1.88,0.),Vector3(.24,.26,.24),Color("c98f68"))
	var rings=SHAPE.map(func(a):return [a[0]*r,a[1]*r])
	var had=b.tag
	b.tag=Vector2(Kit.LIGHT,1.)
	lathe(b,o+Vector3.UP*2.5,rings,16,paint(k))
	b.tag=had
	if lift>1.:
		for s in [-1.,1.]:b.rod(o+Vector3(s*.6,0.,.5),Vector3(s*2.6,ground.y,1.8),.03,Color("d6c29a"),3)
	b.put(node,c.objects)
	c.waves.append([node,c.rng.randf()*TAU,.022])
	c.light(ground+Vector3(0.,2.8,r+1.6),Color(1.,.72,.42))
	c.busy.append([p,2.6])

# Yerde şişmekte olan balon ve sepeti.
static func flat(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center(),.1)
	var r=minf(high*.36,2.6)
	var rings=SHAPE.map(func(a):return [a[0]*r*1.9,a[1]*r*(1. if a[0]>.4 else .8)])
	var turn=Basis(Vector3.BACK,-PI*.5+.1)
	lathe(b,o+Vector3(-3.6,r*.92,0.),rings,14,paint(k),turn)
	b.box(o+Vector3(-6.,.7,0.),Vector3(1.1,1.4,1.4),WICKER,Basis(Vector3.BACK,.1))
	b.rod(o+Vector3(-7.4,.8,.9),o+Vector3(-6.9,.8,.6),.7,Color("d9a32e"),9)
	for i in 5:c.person(o+Vector3(-5.+i*2.2,-.1,4.4),Basis.IDENTITY)

# Çift kanatlı uçak.
static func biplane(b,o:Vector3,turn:Basis,col:Color,two:Color):
	var at=func(x:float,y:float,z:float)->Vector3:return o+turn*Vector3(x,y,z)
	b.rod(at.call(-3.4,1.7,0.),at.call(1.6,1.5,0.),.24,col,8,.62)
	b.rod(at.call(1.6,1.5,0.),at.call(2.6,1.5,0.),.66,two,9,.56)
	b.rod(at.call(2.6,1.5,0.),at.call(2.9,1.5,0.),.18,Kit.DARK,6)
	b.box(at.call(2.86,1.5,0.),Vector3(.08,2.5,.24),Color("6a4d33"),turn*Basis(Vector3.RIGHT,.5))
	for y in [1.05,2.75]:
		b.box(at.call(.7 if y<2. else 1.,y,0.),Vector3(1.3,.14,8.4),col if y>2. else two,turn)
		for s in [-1.,1.]:b.box(at.call(.7 if y<2. else 1.,y+.08,s*3.4),Vector3(1.3,.04,.9),Color("f3efe4"),turn)
	for s in [-1.,1.]:
		for z in [1.1,3.2]:
			for x in [.3,1.3]:b.rod(at.call(x,1.1,s*z),at.call(x+.2,2.7,s*z),.05,Color("6a4d33"),4)
		b.rod(at.call(.9,.9,s*.4),at.call(1.,.4,s*.9),.06,Kit.DARK,4)
		b.rod(at.call(1.,.36,s*.86),at.call(1.,.36,s*1.02),.36,Kit.DARK,9)
	b.box(at.call(-3.2,1.8,0.),Vector3(.9,.1,2.8),two,turn)
	b.quad(at.call(-2.7,1.8,0.),at.call(-3.1,3.,0.),at.call(-3.8,2.9,0.),at.call(-3.8,1.7,0.),two)
	b.box(at.call(-.5,2.05,0.),Vector3(.7,.2,.6),Kit.DARK,turn)
	b.box(at.call(-.5,2.3,0.),Vector3(.3,.36,.3),Color("6a4d33"),turn)

static func apron(c,q:Rect2,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	biplane(b,o+Vector3(-3.,0.,0.),Basis(Vector3.UP,.5+.4*(k%3)),HUES[k%7][0],HUES[k%7][1])
	if k%2==0:
		for i in 3:b.rod(o+Vector3(4.2+(i%2)*.8,0.,-2.+i*.7),o+Vector3(4.2+(i%2)*.8,.95,-2.+i*.7),.32,[Color("c8372d"),Color("2f6fa8")][i%2],8)
	Kit.tent(b,o+Vector3(5.,0.,2.4),Basis.IDENTITY,Vector3(3.2,2.2,3.),HUES[(k+2)%7][0])
	for i in 4:c.person(o+Vector3(1.6+i*1.3,0.,4.6),Basis.IDENTITY)

static func food(c,q:Rect2,k:int):
	var b=c.at(q.get_center())
	for i in 2:
		var o=L.xyz(q.position+Vector2(3.6+i*6.6,4.))
		var h=HUES[(k+i)%7]
		b.box(o+Vector3.UP*1.55,Vector3(4.6,2.3,2.2),h[0])
		b.box(o+Vector3.UP*2.8,Vector3(4.8,.2,2.4),h[1])
		for s in [-1.2,1.2]:b.rod(o+Vector3(s,.42,1.),o+Vector3(s,.42,1.2),.42,Kit.DARK,8)
		b.box(o+Vector3(0.,1.8,1.12),Vector3(3.,1.,.08),Color("2c343c"))
		Kit.glow(b,o+Vector3(0.,1.8,1.18),Vector3(2.6,.7,.05),Color("ffe2b0"),Basis.IDENTITY,.6)
		for j in 6:b.box(o+Vector3(-1.5+j*.6,2.5,1.6),Vector3(.6,.08,1.),h[j%2],Basis(Vector3.RIGHT,.35))
		for j in 3:c.person(o+Vector3(-1.+j,0.,2.8),Basis.IDENTITY)

static func tents(c,q:Rect2,k:int):
	var b=c.at(q.get_center())
	for i in 3:
		var o=L.xyz(q.position+Vector2(2.6+i*4.4,3.6+(i%2)*1.4))
		var h=HUES[(k+i)%7]
		b.rod(o,o+Vector3.UP*2.,1.7,h[1],10,-1.,false)
		b.rod(o+Vector3.UP*2.,o+Vector3.UP*3.6,2.1,h[0],10,.06)
		b.tri(o+Vector3.UP*4.4,o+Vector3.UP*3.7,o+Vector3(.9,4.05,0.),h[2])
		b.rod(o+Vector3.UP*3.5,o+Vector3.UP*4.4,.04,Color("f3efe4"),3)

static func picnic(c,q:Rect2):
	var rng=c.rng
	var b=c.at(q.get_center())
	for i in 4:
		var p=q.position+q.size*Vector2(rng.randf_range(.1,.9),rng.randf_range(.15,.85))
		var o=L.xyz(p,.05)
		var t=Basis(Vector3.UP,rng.randf()*TAU)
		var col=HUES[rng.randi()%7][0]
		b.box(o,Vector3(2.,.07,1.6),col,t)
		for j in 2:b.box(o+t*Vector3(-.5+j,.04,0.),Vector3(.24,.05,1.6),Color("f3efe4"),t)
		b.box(o+t*Vector3(.2,.24,.1),Vector3(.5,.36,.4),WICKER,t)
		for s in [-1.,1.]:
			b.box(o+t*Vector3(s*.6,.36,-.3),Vector3(.4,.6,.36),[Color("d9483b"),Color("3f7fb0"),Color("f0b63e"),Color("e9e4d8")][rng.randi()%4],t)
			b.box(o+t*Vector3(s*.6,.8,-.3),Vector3(.25,.27,.25),Color("d8a583"),t)
