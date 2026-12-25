extends RefCounted
# Göl kıyısında kar köyü: ahşap balkonlu evler, sivri kuleli kilise, ışıklı ağaç, pazar, iskelede
# balıkçı kulübeleri, kızaklar ve kardan adamlar.
const Kit=preload("res://world/kit.gd")
const L=preload("res://world/land.gd")
const Resort=preload("res://race/sites/resort.gd")
const LIME:=[Color("e8dcc4"),Color("d9b98c"),Color("cf9a74"),Color("e2cfa6"),Color("b9c4bc"),Color("d8a88c")]
const TIMBER:=[Color("6b4630"),Color("5a3a28"),Color("7d5437")]
const BULB:=[Color("ffd070"),Color("ff6a4a"),Color("6fd68a"),Color("6fb8ff")]

static func build(c):
	var rng=c.rng
	var track=c.track
	c.beside([18.,16.],2,2.8,func(q,room,_k):
		if room<12. or Resort.rise(q)>3.6 or track.bank(q.get_center())<34.:return false
		church(c,q,minf(room,19.))
		return true,.6)
	c.beside([20.,15.],3,2.6,func(q,room,_k):
		if room<7. or Resort.rise(q)>2.8 or track.bank(q.get_center())<34.:return false
		square(c,q,minf(room,10.))
		return true,.2)
	var make=func(q,room,_k):
		if room<5.6 or Resort.rise(q)>3. or track.bank(q.get_center())<28.:return false
		house(c,q,minf(room,rng.randf_range(6.4,9.4)))
		return true
	c.beside([12.,10.],34,2.8,make)
	c.beside([9.,8.],16,2.8,make,.2)
	var n=[0]
	c.pack([[10.,9.],[8.,7.]],3.4,2.2,.12,func(q,room):
		if track.beyond(q.get_center())>30. or n[0]>=22 or not make.call(q,room,0):return false
		n[0]+=1
		return true)
	jetties(c)
	c.lamps(29.,1.1,5.2,Color(1.,.8,.5))
	c.along_road(12.,2.2,func(p,out,i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,1.) or track.bank(q)<8.:return
		var b=c.at(q)
		var turn=Basis(Vector3.UP.cross(out),Vector3.UP,out)
		if i%4==0:snowman(b,p,-out,rng)
		elif i%4==1:sled(b,p,turn,rng)
		elif i%4==2:
			for k in 9:b.rod(p+turn*Vector3(-.7,.24+.42*int(k/3.),-.6+(k%3)*.5),p+turn*Vector3(.7,.24+.42*int(k/3.),-.6+(k%3)*.5),.21,TIMBER[k%3]*1.15,6)
			b.box(p+Vector3.UP*1.42,Vector3(1.6,.16,1.7),Color("e6edf5"),turn)
		else:Kit.bench(b,p,turn*Basis(Vector3.UP,PI))
		c.busy.append([q,1.1]))
	c.sponsors(140.,1.4)

# Alt katı sıvalı, üstü ahşap; geniş saçak, balkon, bacadan duman.
static func house(c,q:Rect2,high:float):
	var rng=c.rng
	var p=q.get_center()
	var b=c.at(p)
	var o=c.pad(q)-Vector3.UP*.1
	var s=Vector3(q.size.x-1.6,0.,q.size.y-1.8)
	var rise=minf(3.,high*.36)
	var wall=high-rise
	var low=minf(2.8,wall*.55)
	var col=LIME[rng.randi()%6]
	var wood=TIMBER[rng.randi()%3]
	b.box(o-Vector3.UP*1.4,Vector3(s.x+.4,3.,s.z+.4),Color("8d8a83"))
	b.box(o+Vector3.UP*low*.5,Vector3(s.x,low,s.z),col)
	b.box(o+Vector3.UP*(low+wall)*.5,Vector3(s.x+.1,wall-low,s.z+.1),wood*1.12)
	for i in int(s.x/.7):b.box(o+Vector3(-s.x*.5+.35+i*.7,(low+wall)*.5,s.z*.5+.07),Vector3(.07,wall-low,.05),wood*.8)
	var f=o+Vector3(0.,0.,s.z*.5)
	var n=maxi(2,int(s.x/2.4))
	var door=rng.randi()%n
	for i in n:
		var x=(i+.5)*s.x/n-s.x*.5
		if i==door:b.box(f+Vector3(x,1.05,.05),Vector3(1.1,2.1,.1),[Color("4f6a4a"),Color("8a3a2c"),Color("3f5a78")][rng.randi()%3])
		else:Kit.glow(b,f+Vector3(x,1.5,.04),Vector3(1.,1.,.08),Color("ffc266"),Basis.IDENTITY,.42)
		if wall-low>1.8:
			Kit.glow(b,f+Vector3(x,low+1.1,.1),Vector3(.9,1.,.08),Color("ffc266"),Basis.IDENTITY,.42)
			for e in [-1.,1.]:b.box(f+Vector3(x+e*.68,low+1.1,.12),Vector3(.36,1.1,.08),[Color("4f7a5a"),Color("a8402c")][i%2])
	# Balkon ve çiçek yerine kar.
	if wall-low>2.:
		b.box(f+Vector3(0.,low-.02,.6),Vector3(s.x*.9,.16,1.2),wood)
		b.box(f+Vector3(0.,low+.8,1.16),Vector3(s.x*.9,.12,.1),wood*.9)
		for i in int(s.x*.9/.45):b.box(f+Vector3(-s.x*.45+.22+i*.45,low+.4,1.16),Vector3(.12,.7,.05),wood*1.2)
	var e=o+Vector3.UP*wall
	var hx=s.x*.5+.9
	var hz=s.z*.5+1.
	# Beşik çatı, sırtı doğu batı; üstünde kalın kar.
	for z in [-1.,1.]:
		b.quad(e+Vector3(-hx,-.5,z*hz),e+Vector3(-hx,rise,0.),e+Vector3(hx,rise,0.),e+Vector3(hx,-.5,z*hz),wood*.8)
		b.quad(e+Vector3(-hx+.1,-.12,z*(hz-.2)),e+Vector3(-hx+.1,rise+.34,0.),e+Vector3(hx-.1,rise+.34,0.),e+Vector3(hx-.1,-.12,z*(hz-.2)),Color("e6edf5")*(1. if z>0. else .93))
		b.quad(e+Vector3(-hx+.1,-.42,z*(hz-.1)),e+Vector3(-hx+.1,-.12,z*(hz-.2)),e+Vector3(hx-.1,-.12,z*(hz-.2)),e+Vector3(hx-.1,-.42,z*(hz-.1)),Color("d3dfec"))
	for x in [-1.,1.]:
		b.tri(e+Vector3(x*s.x*.5,-.02,s.z*.5),e+Vector3(x*s.x*.5,rise-.1,0.),e+Vector3(x*s.x*.5,-.02,-s.z*.5),wood)
		b.quad(e+Vector3(x*(hx-.1),-.42,hz-.1),e+Vector3(x*(hx-.1),rise,0.),e+Vector3(x*(hx-.1),rise+.34,0.),e+Vector3(x*(hx-.1),-.12,hz-.2),Color("d3dfec"))
	# Çatı pencereleri, karın kaydığı koyu şeritler, saçakta buz.
	var slope=Basis(Vector3.RIGHT,atan2(rise+.46,hz-.2))
	for i in n:
		if i%2==door%2:
			var g=e+Vector3((i+.5)*s.x/n-s.x*.5,rise*.5+.12,hz*.5)
			b.box(g,Vector3(1.3,.16,1.2),wood,slope)
			Kit.glow(b,g+Vector3(0.,.05,.03),Vector3(1.,.16,.9),Color("ffc266"),slope,.5)
		else:b.box(e+Vector3((i+.5)*s.x/n-s.x*.5,rise*.3+.06,hz*.68),Vector3(1.2,.06,1.4),wood*.95,slope)
	for i in int(hx*2./.6):b.box(e+Vector3(-hx+.4+i*.6,-.52-.08*(i%3),hz-.12),Vector3(.09,.26+.16*(i%3),.08),Color("cfe2f0"))
	b.box(e+Vector3(0.,rise+.36,0.),Vector3(hx*2.-.2,.14,.5),Color("f4f8fc"))
	var ch=e+Vector3(s.x*.28,rise*.7,-s.z*.14)
	b.box(ch+Vector3.UP*.5,Vector3(.9,2.,.9),Color("8d8a83"))
	b.box(ch+Vector3.UP*1.56,Vector3(1.1,.2,1.1),Color("e6edf5"))
	if rng.randf()<.5:c.vents.append([ch+Vector3.UP*1.9,.55])
	if rng.randf()<.55:
		for i in int(s.x/.8):Kit.glow(b,f+Vector3(-s.x*.5+.4+i*.8,wall-.62-.12*(i%2),1.),Vector3(.16,.18,.16),BULB[i%4],Basis.IDENTITY,.9)

static func church(c,q:Rect2,high:float):
	var b=c.at(q.get_center())
	var o=c.pad(q)-Vector3.UP*.1
	var white=Color("e9e2d2")
	b.box(o-Vector3.UP*1.4,Vector3(17.,3.,13.),Color("8d8a83"))
	b.box(o+Vector3(2.,2.4,0.),Vector3(11.,4.8,7.),white)
	for z in [-1.,1.]:
		b.quad(o+Vector3(-3.8,4.5,z*4.2),o+Vector3(-3.8,8.6,0.),o+Vector3(8.,8.6,0.),o+Vector3(8.,4.5,z*4.2),Color("e6edf5")*(1. if z>0. else .93))
	b.tri(o+Vector3(7.5,4.8,3.5),o+Vector3(7.5,8.3,0.),o+Vector3(7.5,4.8,-3.5),white*.95)
	for i in 4:
		Kit.glow(b,o+Vector3(-1.6+i*2.6,2.8,3.54),Vector3(1.,2.4,.08),BULB[i%4].lerp(Color("ffd070"),.5),Basis.IDENTITY,.55)
		b.rod(o+Vector3(-1.6+i*2.6,4.,3.5),o+Vector3(-1.6+i*2.6,4.,3.58),.5,Color("ffd070"),10)
	var t=o+Vector3(-5.4,0.,0.)
	var tall=high*.56
	b.box(t+Vector3.UP*tall*.5,Vector3(4.2,tall,4.2),white)
	for y in [.45,.8]:b.box(t+Vector3.UP*tall*y,Vector3(4.5,.3,4.5),Color("a8a49a"))
	Kit.glow(b,t+Vector3(0.,tall*.63,2.14),Vector3(1.8,1.8,.08),Color("fff0c8"),Basis.IDENTITY,.7)
	b.box(t+Vector3(0.,tall*.67,2.2),Vector3(.14,.7,.04),Kit.DARK)
	b.box(t+Vector3(.3,tall*.63,2.2),Vector3(.6,.14,.04),Kit.DARK)
	b.box(t+Vector3(0.,tall*.9,2.14),Vector3(1.4,1.2,.08),Kit.DARK)
	b.box(t+Vector3(0.,1.3,2.14),Vector3(1.6,2.6,.1),Color("5a3a28"))
	b.rod(t+Vector3.UP*tall,t+Vector3.UP*(high-1.),3.2,Color("3f6a62"),4,.08)
	b.rod(t+Vector3.UP*tall,t+Vector3.UP*(tall+1.6),3.24,Color("e6edf5"),4,2.62,false)
	b.rod(t+Vector3.UP*(high-1.1),t+Vector3.UP*high,.07,Color("e0b040"),5)
	b.box(t+Vector3.UP*(high-.4),Vector3(.7,.1,.1),Color("e0b040"))
	c.light(o+Vector3(-3.,3.,6.),Color(1.,.82,.54))

# Meydan: ışıklı büyük çam, tezgâhlar, buz pisti.
static func square(c,q:Rect2,high:float):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=c.pad(q)
	b.box(o-Vector3.UP*.9,Vector3(19.,2.,14.),Color("9a958a"))
	o+=Vector3.UP*.12
	var t=o+Vector3(-5.,0.,-1.)
	b.rod(t,t+Vector3.UP*1.2,.4,TIMBER[0],7)
	for k in 5:
		var y=.9+k*(high-1.6)/5.
		var r=3.2*(1.-k*.18)
		b.rod(t+Vector3.UP*y,t+Vector3.UP*(y+(high-1.6)*.34),r,Color("2f5a40")*(1.+.05*(k%2)),10,r*.3)
		for i in 9-k:
			var a=TAU*i/(9.-k)+k*.4
			Kit.glow(b,t+Vector3(cos(a)*r*.98,y+.1,sin(a)*r*.98),Vector3(.26,.28,.26),BULB[(i+k)%4],Basis.IDENTITY,.95)
	Kit.glow(b,t+Vector3.UP*(high-.2),Vector3(.8,.8,.2),Color("ffe070"),Basis(Vector3.BACK,PI*.25),.95)
	Kit.glow(b,t+Vector3.UP*(high-.2),Vector3(.8,.8,.2),Color("ffe070"),Basis.IDENTITY,.95)
	# Buz pisti.
	var r_=o+Vector3(4.4,0.,1.6)
	b.box(r_+Vector3.UP*.06,Vector3(8.6,.12,7.),Color("bcd6e6"))
	for i in 4:b.box(r_+[Vector3(0,.4,3.6),Vector3(0,.4,-3.6),Vector3(4.4,.4,0),Vector3(-4.4,.4,0)][i],Vector3(8.8 if i<2 else .16,.7,.16 if i<2 else 7.3),Color("a8402c") if i%2==0 else Color("e8e4da"))
	for i in 6:c.person(r_+Vector3(rng.randf_range(-3.6,3.6),.1,rng.randf_range(-2.8,2.8)),Basis(Vector3.UP,rng.randf()*TAU))
	for i in 4:
		var p=o+Vector3(-7.4+i*3.4,0.,5.4 if i<2 else -5.2)
		b.box(p+Vector3(0.,.5,0.),Vector3(2.6,1.,1.4),TIMBER[i%3]*1.2)
		Kit.glow(b,p+Vector3(0.,1.6,-.5),Vector3(2.3,.9,.08),Color("ffc266"),Basis.IDENTITY,.6)
		for s in [-1.,1.]:b.rod(p+Vector3(s*1.2,0.,.6),p+Vector3(s*1.2,2.3,.6),.07,TIMBER[1],5)
		for z in [-1.,1.]:b.quad(p+Vector3(-1.6,2.2,z*1.1),p+Vector3(-1.6,3.,0.),p+Vector3(1.6,3.,0.),p+Vector3(1.6,2.2,z*1.1),Color("e6edf5") if i%2==0 else Color("c94a34"))
	c.light(o+Vector3(-5.,3.,3.),Color(1.,.76,.44))
	c.light(o+Vector3(5.,3.,5.),Color(.8,.9,1.))

# Göle uzanan iskeleler ve uçlarında balıkçı kulübeleri.
static func jetties(c):
	var rng=c.rng
	var track=c.track
	var l=track.pools[0]
	var put=0
	for i in 40:
		var a=TAU*i/40.+rng.randf()*.1
		var rim=Vector2(cos(a)*l[2],sin(a)*l[3])
		var way=-rim.normalized()
		var from=Vector2(l[0],l[1])+rim-way*3.
		var end=from+way*16.
		var good=track.overhead(end)<0 and c.empty(end,6.) and track.beyond(end)>8.
		for k in 9:good=good and track.beyond(from+way*k*2.)>1.6 and track.overhead(from+way*k*2.)<0
		if not good or not c.apart("jetty",end,24.):continue
		var x=Vector3(way.x,0.,way.y)
		var turn=Basis(x,Vector3.UP,x.cross(Vector3.UP))
		var top=l[4]+.9
		for k in 14:
			var p=Vector3(from.x,0.,from.y)+x*k*1.1
			var b=c.at(Vector2(p.x,p.z))
			b.box(Vector3(p.x,maxf(top,L.y(Vector2(p.x,p.z))+.16),p.z),Vector3(1.02,.14,1.8),TIMBER[k%3]*1.25,turn)
			if k%3==1:
				for z in [-1.,1.]:b.rod(Vector3(p.x,top-2.2,p.z)+turn.z*z*.9,Vector3(p.x,top+.8,p.z)+turn.z*z*.9,.11,TIMBER[1],5)
		var o=Vector3(end.x,top,end.y)
		var b=c.at(end)
		for u in [-1.,1.]:
			for z in [-1.,1.]:b.rod(o+Vector3(u*2.4,-2.4,z*2.),o+Vector3(u*2.4,0.,z*2.),.16,TIMBER[1],6)
		b.box(o,Vector3(5.8,.2,5.),TIMBER[2]*1.2)
		Kit.hut(b,o+Vector3(0.,.1,-.5),Basis.IDENTITY,Vector3(3.8,2.1,3.),[Color("a8402c"),Color("4f7a6a"),Color("d0a03a"),Color("5f7f9a")][put%4],Color("e6edf5"),rng)
		Kit.glow(b,o+Vector3(-.8,1.3,1.04),Vector3(.8,.8,.08),Color("ffc266"),Basis.IDENTITY,.6)
		c.vents.append([o+Vector3(1.,4.,-.8),.35])
		c.light(o+Vector3(0.,1.8,3.),Color(1.,.74,.4))
		c.busy.append([end,5.])
		put+=1
		if put>=6:break

static func snowman(b,p:Vector3,way:Vector3,rng):
	var snow=Color("e9f0f7")
	for k in 3:
		var r=[.62,.46,.32][k]
		var y=[.5,1.32,1.94][k]
		b.rod(p+Vector3.UP*(y-r*.86),p+Vector3.UP*y,r*.62,snow,9,r,false)
		b.rod(p+Vector3.UP*y,p+Vector3.UP*(y+r*.86),r,snow,9,r*.62)
	b.rod(p+Vector3.UP*1.95+way*.3,p+Vector3.UP*1.92+way*.7,.07,Color("e07a2a"),5,.01)
	b.rod(p+Vector3.UP*2.2,p+Vector3.UP*2.26,.42,Kit.DARK,9)
	b.rod(p+Vector3.UP*2.26,p+Vector3.UP*2.6,.26,Kit.DARK,9)
	b.rod(p+Vector3.UP*1.62,p+Vector3.UP*1.76,.36,[Color("c23a2c"),Color("2f7f8a"),Color("d0a03a")][rng.randi()%3],9,-1.,false)
	var side=way.cross(Vector3.UP)
	for s in [-1.,1.]:b.rod(p+Vector3.UP*1.4+side*s*.4,p+Vector3.UP*1.8+side*s*1.,.04,TIMBER[1],4)

static func sled(b,p:Vector3,turn:Basis,rng):
	var col=[Color("c23a2c"),Color("2f6f9c"),Color("4f7a5a")][rng.randi()%3]
	for s in [-1.,1.]:
		b.box(p+turn*Vector3(0.,.12,s*.4),Vector3(2.2,.08,.08),Color("8b8f94"),turn)
		b.rod(p+turn*Vector3(1.1,.12,s*.4),p+turn*Vector3(1.45,.5,s*.4),.05,Color("8b8f94"),4)
		for x in [-.7,.6]:b.rod(p+turn*Vector3(x,.12,s*.4),p+turn*Vector3(x,.5,s*.4),.05,TIMBER[1],4)
	for k in 4:b.box(p+turn*Vector3(0.,.54,-.42+k*.28),Vector3(2.,.08,.24),col,turn)
	b.box(p+turn*Vector3(-.3,.85,0.),Vector3(.9,.55,.7),Color("9a7550"),turn)
