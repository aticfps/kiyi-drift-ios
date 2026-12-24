extends RefCounted
# Katlı otoparkın çatısı: park etmiş arabalar, rampalar, merdiven kuleleri, neonlar; aşağıda
# ışıklı şehir. Pistin yeri düz bir döşemedir, şehir DEEP metre aşağıda durur.
const Kit=preload("res://world/kit.gd")
const L=preload("res://world/land.gd")
const City=preload("res://race/sites/city.gd")
const DEEP:=15.
const TINTS:=[Color("c46bff"),Color("3fd6e8"),Color("ff5fa8"),Color("ffb546")]

static func build(c):
	var rng=c.rng
	var track=c.track
	var deck:Rect2=c.floor_
	edge(c,deck)
	below(c,deck)
	if c.data.get("roof",false):roof(c,deck)
	# Kuleler ve rampalar.
	c.pack([[10.,8.]],2.6,8.,.35,func(q,room):
		if room<4. or not deck.grow(-1.).encloses(q) or not c.apart("tower",q.get_center(),34.):return false
		var p=q.get_center()
		var b=c.at(p)
		var o=L.xyz(p)
		var high=minf(room,rng.randf_range(4.2,6.4))
		Kit.block(b,o,Vector3(9.,high,7.),Color("a8a29a"),Kit.BRICK,rng)
		var f=o+Vector3(0.,0.,3.55)
		b.box(f+Vector3(-2.2,1.2,.05),Vector3(1.8,2.4,.1),Color("39454d"))
		Kit.glow(b,f+Vector3(-2.2,2.75,.12),Vector3(2.4,.34,.1),TINTS[rng.randi()%4],Basis.IDENTITY,.9)
		Kit.words(b,["P4","EXIT","LIFT"][rng.randi()%3],f+Vector3(1.8,high-1.5,.12),1.3,TINTS[rng.randi()%4],Basis.IDENTITY,1.)
		# İçecek dolapları.
		for i in 2:
			b.box(f+Vector3(1.+i*1.2,.95,.45),Vector3(1.,1.9,.8),[Color("c8372d"),Color("2b6f8f")][i])
			Kit.glow(b,f+Vector3(1.+i*1.2,1.2,.88),Vector3(.74,1.,.05),Color("eafcff"),Basis.IDENTITY,.8)
		return true)
	# Boyanmış park yerlerindeki arabalar: world/road.gdshader ile aynı sıralar.
	var z=floorf(deck.position.y/17.)*17.
	while z<deck.end.y:
		for s in [-2.6,2.6]:
			var x=(floorf(deck.position.x/2.7)+.5)*2.7+1.35
			while x<deck.end.x:
				var p=Vector2(x,z+5.2+s)
				x+=2.7
				if rng.randf()<.46 or not deck.grow(-2.6).has_point(p) or track.beyond(p)<3.8 or not c.empty(p,1.7):continue
				Kit.car(c.at(p),L.xyz(p),Basis(Vector3.UP,PI*.5*signf(s)*(1. if rng.randf()<.8 else -1.)),Kit.COATS[rng.randi()%Kit.COATS.size()],rng)
				c.busy.append([p,1.2])
		z+=17.
	c.along_road(23.,1.2,func(p,out,i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,.4) or not deck.has_point(q):return
		var col=TINTS[i%4]
		c.light(Kit.lamp(c.at(q),p,-out,5.6,1.8,Color("3b3f48"),col.lerp(Color.WHITE,.35)),col.lerp(Color(1.,.9,.75),.45))
		c.busy.append([q,.5]))
	c.sponsors(42.,1.3,true)

# Çatı terası: helikopter pisti, havuz ve şezlonglar, ışık dizili bar, güneş panelleri.
static func roof(c,deck:Rect2):
	var rng=c.rng
	var track=c.track
	var n=[0]
	c.pack([[19.,17.],[15.,14.]],2.6,3.,.7,func(q,room):
		if n[0]>=4:return null
		if room<2.4 or not deck.grow(-1.).encloses(q):return false
		var b=c.at(q.get_center())
		var o=L.xyz(q.get_center())
		var kind=n[0]
		if kind==1 and room<4.2:return false
		n[0]+=1
		if kind==0:heli(c,b,o,minf(q.size.x,q.size.y)*.5-.6)
		elif kind==1:bar(c,b,o,q.size)
		elif kind==2:pool(b,o,q.size,rng)
		else:panels(b,o,q.size)
		return true)
	c.pack([[9.,6.]],2.4,3.,.5,func(q,room):
		if room<1.8 or not deck.grow(-1.).encloses(q) or not c.apart("panel",q.get_center(),24.):return false
		panels(c.at(q.get_center()),L.xyz(q.get_center()),q.size)
		return true)

static func heli(c,b,o:Vector3,r:float):
	b.rod(o,o+Vector3.UP*.5,r,Color("5b6066"),20)
	b.rod(o+Vector3.UP*.5,o+Vector3.UP*.54,r*.9,Color("e0a92e"),20)
	b.rod(o+Vector3.UP*.54,o+Vector3.UP*.57,r*.82,Color("474b52"),20)
	for s in [-1.,1.]:b.box(o+Vector3(s*r*.3,.6,r*.1),Vector3(.6,.04,r*.95),Color("f1ece0"))
	b.box(o+Vector3(0.,.6,r*.1),Vector3(r*.6,.04,.6),Color("f1ece0"))
	for k in 10:Kit.glow(b,o+Vector3(cos(TAU*k/10.)*r*.95,.62,sin(TAU*k/10.)*r*.95),Vector3(.26,.2,.26),Color("6affb0") if k%2==0 else Color("fff1cf"),Basis.IDENTITY,.9)
	# Helikopter.
	var t=Basis(Vector3.UP,.5)
	var m=o+Vector3.UP*2.1
	var col=Color("c8372d")
	b.rod(m-t.x*1.6,m+t.x*1.,1.05,col,10,1.)
	b.rod(m+t.x*1.,m+t.x*2.3,1.,Color("1f2a33"),10,.35)
	b.rod(m-t.x*1.6,m-t.x*5.6+Vector3.UP*.5,.8,col,8,.18)
	b.box(m-t.x*5.6+Vector3.UP*1.,Vector3(.7,1.5,.12),Color("f1ece0"),t)
	for s in [-1.,1.]:
		b.rod(m+t*Vector3(-1.6,-1.45,s*1.05),m+t*Vector3(1.8,-1.45,s*1.05),.09,Kit.DARK,5)
		for x in [-.9,.9]:b.rod(m+t*Vector3(x,-1.4,s*1.05),m+t*Vector3(x,-.6,s*.6),.06,Kit.DARK,4)
	b.rod(m+Vector3.UP*.9,m+Vector3.UP*1.5,.14,Kit.DARK,6)
	var hub=Node3D.new()
	hub.position=m+Vector3.UP*1.55
	hub.rotation.x=-PI*.5
	c.add_child(hub)
	var w=c.batch()
	for k in 4:w.box(Basis(Vector3.BACK,TAU*k/4.)*Vector3(0.,2.2,0.),Vector3(.3,4.4,.05),Color("33383f"),Basis(Vector3.BACK,TAU*k/4.))
	w.put(hub,c.objects)
	c.spinners.append([hub,.7])

static func bar(c,b,o:Vector3,s:Vector2):
	b.box(o+Vector3.UP*.1,Vector3(s.x-1.,.2,s.y-1.),Color("9a7550"))
	for i in int(s.y-1.):b.box(o+Vector3(0.,.21,-s.y*.5+1.+i),Vector3(s.x-1.,.01,.07),Color("7d5b3f"))
	var h=o+Vector3(0.,.2,-s.y*.5+3.)
	b.box(h+Vector3.UP*.6,Vector3(s.x*.6,1.2,1.),Color("39454d"))
	Kit.glow(b,h+Vector3(0.,.6,.54),Vector3(s.x*.58,.14,.06),TINTS[1],Basis.IDENTITY,.9)
	b.box(h+Vector3(0.,1.6,-1.3),Vector3(s.x*.6,2.6,.3),Color("5b4638"))
	for k in 9:Kit.glow(b,h+Vector3(-s.x*.27+k*s.x*.068,1.9,-1.1),Vector3(.24,.5,.12),TINTS[k%4],Basis.IDENTITY,.8)
	b.box(h+Vector3(0.,3.,-.3),Vector3(s.x*.66,.16,3.),Color("c8553c"))
	Kit.words(b,"SKY BAR",h+Vector3(0.,3.6,1.),1.2,TINTS[2],Basis(Vector3.RIGHT,-.4),1.)
	for i in 5:
		var p=o+Vector3(-s.x*.34+(i%3)*s.x*.34,.2,1.6+int(i/3.)*3.4)
		b.rod(p,p+Vector3.UP*.8,.08,Kit.DARK,5)
		b.rod(p+Vector3.UP*.8,p+Vector3.UP*.88,.62,Color("e8e4da"),9)
		for a in 3:b.box(p+Vector3(cos(a*2.1)*1.1,.3,sin(a*2.1)*1.1),Vector3(.44,.6,.44),[Color("d9572f"),Color("2f8f8a"),Color("f0b63e")][a])
	# Işık dizisi.
	for e in [-1.,1.]:
		var a=o+Vector3(e*(s.x*.5-1.),0.,-s.y*.5+1.2)
		var z=o+Vector3(e*(s.x*.5-1.),0.,s.y*.5-1.2)
		for p in [a,z]:b.rod(p,p+Vector3.UP*3.6,.06,Kit.DARK,5)
		for k in 9:Kit.glow(b,a.lerp(z,k/8.)+Vector3.UP*(3.5-sin(PI*k/8.)*.7),Vector3(.2,.2,.2),Color("ffdf9a"),Basis.IDENTITY,.95)
	c.light(o+Vector3(0.,3.,2.),Color(1.,.8,.56))

static func pool(b,o:Vector3,s:Vector2,rng):
	b.box(o+Vector3.UP*.12,Vector3(s.x-1.,.25,s.y-1.),Color("d8ccb2"))
	var w=Vector3(s.x*.56,.02,s.y*.46)
	b.box(o+Vector3(0.,.26,-s.y*.12),w+Vector3(.8,.06,.8),Color("f1ece0"))
	Kit.glow(b,o+Vector3(0.,.31,-s.y*.12),w,Color("3fb4c8"),Basis.IDENTITY,.25)
	for i in 3:b.box(o+Vector3(0.,.33,-s.y*.12+(i-1)*s.y*.13),Vector3(w.x*.94,.01,.12),Color("8fdce4"))
	for i in 6:
		var p=o+Vector3(-s.x*.38+i*s.x*.15,.4,s.y*.32)
		b.box(p,Vector3(.8,.18,2.),[Color("f1ece0"),Color("e0523a"),Color("2f8fa8")][i%3])
		b.box(p+Vector3(0.,.3,-.8),Vector3(.8,.14,.8),[Color("f1ece0"),Color("e0523a"),Color("2f8fa8")][i%3],Basis(Vector3.RIGHT,.7))

static func panels(b,o:Vector3,s:Vector2):
	for r in int(s.y/2.8):
		for k in int(s.x/2.3):
			var p=o+Vector3(-s.x*.5+1.4+k*2.3,.8,-s.y*.5+1.5+r*2.8)
			b.box(p,Vector3(2.1,.08,1.7),Color("24405f"),Basis(Vector3.RIGHT,.5))
			for x in [-.5,.5]:b.box(p+Vector3(x,.05,.03),Vector3(.04,.08,1.7),Color("8fa8b8"),Basis(Vector3.RIGHT,.5))
			b.box(p-Vector3(0.,.4,.3),Vector3(1.7,.7,.08),Kit.STEEL)

static func edge(c,deck:Rect2):
	var q=[Vector2(deck.position.x,deck.end.y),deck.end,Vector2(deck.end.x,deck.position.y),deck.position]
	for i in 4:
		var a=q[i]
		var e=q[(i+1)%4]
		var n=ceili(a.distance_to(e)/24.)
		for k in n:
			var u=a.lerp(e,k/float(n))
			var w=a.lerp(e,(k+1)/float(n))
			var b=c.at((u+w)*.5)
			Kit.face(b,Vector3(u.x,-DEEP,u.y),Vector3(w.x,-DEEP,w.y),DEEP,Color("9c968e"),Kit.DECKS,i)
			var m=(u+w)*.5
			var size=Vector3(u.distance_to(w),1.1,.4)
			var turn=Basis.IDENTITY if i%2==0 else Basis(Vector3.UP,PI*.5)
			b.box(Vector3(m.x,.5,m.y),size,Color("aaa59d"),turn)
			Kit.glow(b,Vector3(m.x,1.12,m.y),Vector3(size.x,.1,.16),Color("c46bff") if i%2==0 else Color("3fd6e8"),turn,.5)

static func below(c,deck:Rect2):
	var rng=c.rng
	var all=deck.grow(66.)
	# Caddeler: aynı yol boyası, DEEP metre aşağıda.
	var a=[]
	a.resize(Mesh.ARRAY_MAX)
	var v=PackedVector3Array()
	for p in [all.position,Vector2(all.end.x,all.position.y),all.end,Vector2(all.position.x,all.end.y)]:v.append(Vector3(p.x,-DEEP,p.y))
	a[Mesh.ARRAY_VERTEX]=v
	a[Mesh.ARRAY_NORMAL]=PackedVector3Array([Vector3.UP,Vector3.UP,Vector3.UP,Vector3.UP])
	a[Mesh.ARRAY_COLOR]=PackedColorArray([Color(0,1,0,0),Color(0,1,0,0),Color(0,1,0,0),Color(0,1,0,0)])
	a[Mesh.ARRAY_TEX_UV]=PackedVector2Array([Vector2(99,300),Vector2(99,300),Vector2(99,300),Vector2(99,300)])
	a[Mesh.ARRAY_TEX_UV2]=PackedVector2Array([Vector2(0,c.data.chill),Vector2(0,c.data.chill),Vector2(0,c.data.chill),Vector2(0,c.data.chill)])
	var wide=PackedFloat32Array()
	wide.resize(16)
	wide.fill(5.)
	a[Mesh.ARRAY_CUSTOM0]=wide
	a[Mesh.ARRAY_INDEX]=PackedInt32Array([0,1,2,0,2,3])
	var ground=c.road.duplicate()
	ground.set_shader_parameter("lot",2.)
	ground.set_shader_parameter("pools",1.)
	c.lit.append(ground)
	c.wet.append(ground)
	c.add_child(c.surface(a,ground,c.CUSTOM))
	var hole=deck.grow(7.)
	var y=all.position.y
	var row=0
	while y<all.end.y-10.:
		row+=1
		if row%3==0:
			avenue(c,all,hole,y+4.)
			y+=9.
			continue
		var x=all.position.x
		while x<all.end.x-10.:
			var s=Vector2(rng.randf_range(11.,22.),13.)
			var q=Rect2(Vector2(x,y),s)
			x+=s.x+(1. if rng.randf()<.7 else 8.)
			if q.intersects(hole):continue
			var p=q.get_center()
			# Kuzeyde pistten yüksek, güneyde damları aşağıda.
			var north=p.y<deck.position.y
			var high=rng.randf_range(9.,24.) if north else rng.randf_range(5.,11.5)
			var b=c.at(p)
			var col=City.WALLS[rng.randi()%City.WALLS.size()] if high<14. else City.COOL[rng.randi()%City.COOL.size()]
			var o=Vector3(p.x,-DEEP-.1,p.y)
			Kit.block(b,o,Vector3(s.x,high,s.y),col,[Kit.FLATS,Kit.OFFICE,Kit.SHOPS,Kit.GLASS][rng.randi()%4],rng)
			if rng.randf()<.4:
				var n=City.NEON[rng.randi()%City.NEON.size()]
				var k=minf(1.6,(s.x-1.)/Kit.width(n[0],1.))
				Kit.words(b,n[0],o+Vector3(0.,high*.62,s.y*.5+.2),k,n[1],Basis.IDENTITY,.9)
		y+=14.

static func avenue(c,all:Rect2,hole:Rect2,z:float):
	var rng=c.rng
	var x=all.position.x
	while x<all.end.x:
		var p=Vector2(x,z)
		x+=rng.randf_range(6.,15.)
		if hole.has_point(p):continue
		var b=c.at(p)
		var way=1. if rng.randf()<.5 else -1.
		var o=Vector3(p.x,-DEEP+.02,p.y+way*1.9)
		Kit.car(b,o,Basis.IDENTITY if way>0. else Basis(Vector3.UP,PI),Kit.COATS[rng.randi()%Kit.COATS.size()],rng)
		# Farların önündeki ışık.
		Kit.glow(b,o+Vector3(way*4.4,.03,0.),Vector3(3.6,.02,1.5),Color("8a7650"),Basis.IDENTITY,0.)
