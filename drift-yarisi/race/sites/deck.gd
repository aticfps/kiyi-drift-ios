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
