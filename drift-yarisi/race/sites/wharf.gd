extends RefCounted
# Balıkçı limanı: sivri çatılı renkli ambarlar, trol tekneleri, balık hali, kurutma sırıkları.
const Kit=preload("res://world/kit.gd")
const L=preload("res://world/land.gd")
const PAINT:=[Color("a63d2c"),Color("d0a03a"),Color("e6dfcf"),Color("3f6f86"),Color("7a4a34"),Color("c4693a"),Color("4f7a5c"),Color("8f3a3a")]
const SLATE:=[Color("66717d"),Color("9a5642"),Color("5f7f78"),Color("a8794a"),Color("7a828a"),Color("864a44")]
const WHITE:=Color("ece8dc")

static func build(c):
	var rng=c.rng
	var track=c.track
	var sea:float=c.data.sea
	quay(c,sea)
	c.beside([28.,14.],3,2.6,func(q,room,k):
		if room<6. or track.shore(q.get_center())<9.:return false
		hall(c,q,k+1)
		return true,.35)
	c.beside([18.,14.],2,2.6,func(q,room,_k):
		if room<11. or track.shore(q.get_center())<9.:return false
		icehouse(c,q,minf(room,13.))
		return true,.8)
	# Ambarların arasında açık avlular: kurutma sırıkları, kızakta tekneler, ağlar.
	c.beside([10.,8.],17,2.4,func(q,room,k):
		if room<3.5 or track.shore(q.get_center())<8.:return false
		if k%3==0:racks(c,q)
		elif k%3==1:cradle(c,q)
		else:gear(c,q)
		return true,.5)
	# Yan yana dizilen ambarlar: dar, sivri, her biri başka renk.
	c.pack([[21.,12.],[14.,11.],[7.,10.]],3.2,1.,.72,func(q,room):
		if room<5. or track.shore(q.get_center())<12.:return false
		var n=int(q.size.x/7.)
		for i in n:gable(c,Rect2(q.position+Vector2(i*7.,0.),Vector2(7.,q.size.y)),minf(room,rng.randf_range(7.5,11.)))
		return true)
	c.pack([[9.,7.],[7.,5.]],3.,1.6,.6,func(q,room):
		if track.shore(q.get_center())<9. or track.beyond(q.get_center())>22.:return false
		var k=rng.randi()%4
		if k==0 and room>3.4:racks(c,q)
		elif k==1 and room>3.:cradle(c,q)
		else:gear(c,q)
		return true)
	c.lamps(27.,1.,5.8)
	c.along_road(7.4,2.1,func(p,out,i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,1.) or track.shore(q)<6.:return
		var b=c.at(q)
		var turn=Basis(Vector3.UP.cross(out),Vector3.UP,out)
		var roll=rng.randf()
		if roll<.28:crates(b,p,turn,rng)
		elif roll<.5:pots(b,p,turn)
		elif roll<.62:
			for k in 3:b.rod(p+turn*Vector3(k*.8-.8,.32,0.),p+turn*Vector3(k*.8-.8,.78,0.),.34,[Color("e0642c"),Color("e8c23a"),Color("d9d5c8")][k],8,.2)
		elif roll<.7:Kit.bench(b,p,turn*Basis(Vector3.UP,PI))
		elif roll<.8 and c.empty(q,2.4):
			Kit.car(b,p,turn,Kit.COATS[rng.randi()%Kit.COATS.size()],rng)
			c.busy.append([q,1.6])
		else:return
		c.busy.append([q,1.1]),true)
	c.sponsors(130.,1.25)

# Rıhtım, babalar, bağlı tekneler, ucunda fener olan mendirek.
static func quay(c,sea:float):
	var track=c.track
	var rng=c.rng
	var from_x=track.box.position.x-50.
	var to_x=track.box.end.x+50.
	var x=from_x
	var i=0
	while x<to_x:
		var b=c.at(Vector2(x,sea+1.))
		b.box(Vector3(x,-.35,sea-.1),Vector3(5.96,1.,1.),Color("8f8a80"))
		b.box(Vector3(x,-1.3,sea-.5),Vector3(.5,1.8,.3),Color("5a4636"))
		if i%2==0:b.rod(Vector3(x,.1,sea+1.),Vector3(x,.7,sea+1.),.2,Color("2b2d31"),8,.3)
		if i%5==2:
			for y in 3:b.rod(Vector3(x+1.6,-.4-.5*y,sea-.66),Vector3(x+1.6,-.4-.5*y,sea-.9),.42,Color("222226"),8)
		x+=6.
		i+=1
	var hulls=[Color("2f5f86"),Color("a63d2c"),Color("3f7a5c"),Color("d8d2c2"),Color("2b3a4c"),Color("c98a2c")]
	x=from_x+16.
	i=0
	while x<to_x-14.:
		var node=Node3D.new()
		node.position=Vector3(x,-1.,sea-4.4-(i%3)*.8)
		node.rotation.y=(0. if i%2==0 else PI)+rng.randf_range(-.05,.05)
		c.add_child(node)
		var w=c.batch()
		trawler(w,hulls[i%6],rng,i%3)
		w.put(node,c.objects)
		c.waves.append([node,rng.randf()*TAU])
		if i%2==0:c.light(Vector3(x,3.6,sea-1.),Color(1.,.86,.6))
		x+=rng.randf_range(16.,21.)
		i+=1

# Trol teknesi, burnu +x'te: kamara, direk, vinç kolları, ağ makarası.
static func trawler(b,col:Color,rng,look:int):
	var rings=[[-5.4,1.7,1.2],[-3.,2.05,1.1],[1.5,2.1,1.2],[4.2,1.5,1.7],[6.2,.12,2.3]]
	for k in 4:
		var a=rings[k]
		var z=rings[k+1]
		for s in [-1.,1.]:
			b.quad(Vector3(a[0],a[2],s*a[1]),Vector3(z[0],z[2],s*z[1]),Vector3(z[0],.3,s*z[1]*.86),Vector3(a[0],.3,s*a[1]*.86),col*(1. if s>0. else .9))
			b.quad(Vector3(a[0],.3,s*a[1]*.86),Vector3(z[0],.3,s*z[1]*.86),Vector3(z[0],-.5,s*z[1]*.6),Vector3(a[0],-.5,s*a[1]*.6),Color("8a3428"))
			b.quad(Vector3(a[0],a[2]+.04,s*a[1]),Vector3(z[0],z[2]+.04,s*z[1]),Vector3(z[0],z[2]-.2,s*z[1]*1.02),Vector3(a[0],a[2]-.2,s*a[1]*1.02),WHITE)
		b.quad(Vector3(a[0],a[2]-.35,-a[1]*.97),Vector3(z[0],z[2]-.35,-z[1]*.97),Vector3(z[0],z[2]-.35,z[1]*.97),Vector3(a[0],a[2]-.35,a[1]*.97),Color("a08058"))
	b.quad(Vector3(-5.4,1.2,-1.7),Vector3(-5.4,1.2,1.7),Vector3(-5.4,-.5,1.),Vector3(-5.4,-.5,-1.),col*.9)
	var h=1.6 if look!=1 else -2.8
	b.box(Vector3(h,2.1,0.),Vector3(2.8,2.2,2.5),WHITE)
	b.box(Vector3(h+.1,2.6,0.),Vector3(2.86,.7,2.56),Color("26343f"))
	Kit.glow(b,Vector3(h,2.6,1.3),Vector3(1.2,.5,.04),Color("ffd58a"),Basis.IDENTITY,.3)
	b.box(Vector3(h,3.28,0.),Vector3(3.3,.18,2.9),col)
	b.rod(Vector3(h,3.3,0.),Vector3(h,7.4,0.),.1,Color("d8d3c6"),6)
	Kit.glow(b,Vector3(h,7.5,0.),Vector3(.24,.24,.24),Color("ff5a3a"),Basis.IDENTITY,.8)
	for s in [-1.,1.]:
		b.rod(Vector3(h-.2,3.4,s*.4),Vector3(h-1.,6.2,s*3.),.06,Color("d98a2c"),5)
		b.rod(Vector3(h,7.2,0.),Vector3(h-1.,6.2,s*3.),.025,Kit.DARK,3)
	b.rod(Vector3(h,7.2,0.),Vector3(6.,2.5,0.),.025,Kit.DARK,3)
	b.rod(Vector3(h,7.2,0.),Vector3(-5.2,1.6,0.),.025,Kit.DARK,3)
	var d=-3.4 if look!=1 else 1.6
	b.rod(Vector3(d,1.5,-1.2),Vector3(d,1.5,1.2),.55,[Color("2f8f8a"),Color("c9682c"),Color("6f8a3f")][look],9)
	for k in 5:b.box(Vector3(d+1.4+(k%2)*.7,1.2+.4*int(k/3.),-.9+(k%3)*.8),Vector3(.62,.4,.7),[Color("3f7fb0"),Color("d9a32e"),Color("d8d3c6")][k%3])
	for k in 4:b.rod(Vector3(-4.+k*2.2,.5,2.08),Vector3(-4.+k*2.2,.5,2.3),.3,Color("222226"),7)

# Dar cepheli ambar: üçgen alın, vinç kirişi, kapaklı kapılar.
static func gable(c,q:Rect2,high:float):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center(),-.15)
	var col=PAINT[rng.randi()%8]*rng.randf_range(.92,1.05)
	var roof=SLATE[rng.randi()%6]*rng.randf_range(.92,1.06)
	var w=q.size.x-.3
	var d=q.size.y-1.
	var rise=minf(3.2,high*.36)
	var h=high-rise
	var sky=[0,2,3,0][rng.randi()%4]
	b.box(o+Vector3.UP*(h*.5+.3),Vector3(w,h-.6,d),col)
	b.box(o+Vector3.UP*.4,Vector3(w+.1,.8,d+.1),Color("8f8a80"))
	for i in int(w/.6):b.box(o+Vector3(-w*.5+.3+i*.6,h*.5+.4,d*.5+.02),Vector3(.07,h-.8,.04),col*.84)
	var e=o+Vector3.UP*h
	for z in [-1.,1.]:
		b.tri(e+Vector3(-w*.5,-.02,z*d*.5),e+Vector3(0.,rise,z*d*.5),e+Vector3(w*.5,-.02,z*d*.5),col*1.03)
		b.quad(e+Vector3(z*(w*.5+.2),-.15,d*.5+.35),e+Vector3(0.,rise+.12,d*.5+.35),e+Vector3(0.,rise+.12,-d*.5-.35),e+Vector3(z*(w*.5+.2),-.15,-d*.5-.35),roof*(1.04 if z<0. else .74))
		var slope=Basis(Vector3.BACK,-atan2(rise+.27,w*.5+.2)*z)
		for i in int(d/1.3):b.box(e+Vector3(z*(w*.25+.1),rise*.5+.02,-d*.5+.6+i*1.3),Vector3(Vector2(w*.5+.2,rise+.27).length(),.05,.09),roof*(.9 if z<0. else .62),slope)
		if sky>0 and z<0.:
			for i in sky:Kit.glow(b,e+Vector3(z*w*.26,rise*.5+.06,(i-(sky-1)*.5)*2.8),Vector3(1.3,.07,1.1),Color("cfe0dc"),slope,.14)
		var way=Vector3(z*(w*.5+.2),-rise-.27,0.)
		b.box(e+Vector3(z*(w*.25+.1),rise*.5,d*.5+.36),Vector3(way.length(),.24,.1),WHITE,Basis(Vector3.BACK,-atan2(rise+.27,w*.5+.2)*z))
	b.box(e+Vector3(0.,rise+.16,0.),Vector3(.4,.16,d+.74),roof*1.2)
	if rng.randf()<.35:
		b.box(e+Vector3(w*.22,rise*.8,-d*.2),Vector3(.7,1.7,.7),Color("8a5a48"))
		b.box(e+Vector3(w*.22,rise*.8+.9,-d*.2),Vector3(.9,.16,.9),Color("6d6a68"))
	for s in [-1.,1.]:b.box(o+Vector3(s*(w*.5-.08),h*.5+.3,d*.5+.04),Vector3(.2,h-.6,.08),WHITE)
	var f=o+Vector3(0.,0.,d*.5+.04)
	var door=[Color("2f4f5a"),Color("e0d8c4"),Color("5a2f2a")][rng.randi()%3]
	b.box(f+Vector3(0.,1.6,0.),Vector3(2.5,2.5,.08),WHITE)
	b.box(f+Vector3(0.,1.55,.03),Vector3(2.2,2.3,.08),door)
	for i in range(1,maxi(1,int((h-.6)/2.7))):
		var y=.9+i*2.7
		b.box(f+Vector3(0.,y+.2,.02),Vector3(1.2,1.6,.08),door)
		for s in [-1.,1.]:
			b.box(f+Vector3(s*2.1,y+.2,.0),Vector3(1.1,1.2,.08),WHITE)
			Kit.glow(b,f+Vector3(s*2.1,y+.2,.04),Vector3(.8,.9,.06),Color("ffc673"),Basis.IDENTITY,.22)
	# Alında vinç kirişi ve kancası.
	b.box(e+Vector3(0.,rise*.62,d*.5+.7),Vector3(.24,.26,1.6),Color("5a4636"))
	b.rod(e+Vector3(0.,rise*.6,d*.5+1.3),e+Vector3(0.,-1.4,d*.5+1.3),.03,Kit.DARK,4)
	b.box(e+Vector3(0.,-1.6,d*.5+1.3),Vector3(.7,.6,.7),Color("9a7550"))

# Balık hali: yanları açık, uzun çatı, tezgâhlar, tabela.
static func hall(c,q:Rect2,i:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var w=q.size.x-1.4
	var d=q.size.y-2.
	b.box(o+Vector3.UP*.08,Vector3(w+1.,.16,d+1.),Color("b9b6ae"))
	for k in 6:
		for s in [-1.,1.]:b.box(o+Vector3(-w*.5+.4+k*(w-.8)/5.,1.8,s*(d*.5-.3)),Vector3(.3,3.6,.3),WHITE)
	var green=Color("2f6f62") if i==1 else Color("a63d2c")
	for z in [-1.,1.]:b.quad(o+Vector3(-w*.5-.4,3.4,z*(d*.5+.5)),o+Vector3(-w*.5-.4,5.2,0.),o+Vector3(w*.5+.4,5.2,0.),o+Vector3(w*.5+.4,3.4,z*(d*.5+.5)),green*(1. if z>0. else .86))
	for k in 9:b.box(o+Vector3(-w*.5+w*k/8.,4.38,d*.25+.2),Vector3(.12,.1,d*.56),green*.8,Basis(Vector3.RIGHT,atan2(1.8,d*.5+.5)))
	b.box(o+Vector3(0.,1.8,-d*.5+.6),Vector3(w-1.,3.4,.2),Color("d8d2c2"))
	for k in 7:
		var p=o+Vector3(-w*.5+2.+k*(w-4.)/6.,.16,d*.2)
		b.box(p+Vector3.UP*.45,Vector3(2.6,.9,1.5),Color("dfe3e4"))
		b.box(p+Vector3.UP*.95,Vector3(2.5,.12,1.4),Color("c4dbe4"))
		for j in 5:b.box(p+Vector3(-1.+j*.5,1.05,(j%2)*.4-.2),Vector3(.18,.12,.8),[Color("8fa6b4"),Color("d98a72"),Color("b9c4c8")][(j+k)%3])
	for k in 4:Kit.glow(b,o+Vector3(-w*.36+k*w*.24,3.2,d*.3),Vector3(1.2,.12,.3),Color("ffe6b0"),Basis.IDENTITY,.6)
	b.box(o+Vector3(0.,5.9,.4),Vector3(9.6,1.7,.2),Color("16323c"))
	Kit.words(b,"FISH HALL",o+Vector3(0.,5.9,.54),1.05,Color("ffe08a"),Basis.IDENTITY,.9)
	c.light(o+Vector3(-w*.24,3.,d*.5),Color(1.,.88,.62))
	c.light(o+Vector3(w*.24,3.,d*.5),Color(1.,.88,.62))

# Buzhane: yüksek beyaz bina, oluk ve yükleme kulesi.
static func icehouse(c,q:Rect2,high:float):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center(),-.1)
	Kit.block(b,o+Vector3(-2.,0.,0.),Vector3(12.,high*.62,11.),Color("d5d8d6"),Kit.TIN,c.rng)
	Kit.block(b,o+Vector3(6.4,0.,-1.),Vector3(4.6,high,5.6),Color("b8c6cc"),Kit.TIN,c.rng,Basis.IDENTITY,Color("6d6a68"),false)
	b.box(o+Vector3(-2.,high*.44,5.6),Vector3(8.,2.2,.14),Color("2b5f86"))
	Kit.words(b,"ICE",o+Vector3(-2.,high*.44,5.72),1.5,Color("eaf4f8"),Basis.IDENTITY,.85)
	b.box(o+Vector3(6.4,high*.42,4.6),Vector3(1.4,.5,7.),Color("8d959c"),Basis(Vector3.RIGHT,.5))
	for k in 3:b.box(o+Vector3(-5.6+k*3.6,1.5,5.55),Vector3(2.6,2.8,.12),Color("5f6a72"))
	c.vents.append([o+Vector3(6.4,high+.4,-1.),.6])

# Sırıklarda kuruyan balıklar.
static func racks(c,q:Rect2):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var w=q.size.x-1.2
	for z in [-1.,0.,1.]:
		var p=o+Vector3(0.,0.,z*q.size.y*.28)
		for s in [-1.,1.]:
			b.rod(p+Vector3(s*w*.5,0.,-.6),p+Vector3(s*w*.5,2.6,0.),.07,Color("7d6a55"),5)
			b.rod(p+Vector3(s*w*.5,0.,.6),p+Vector3(s*w*.5,2.6,0.),.07,Color("7d6a55"),5)
		b.rod(p+Vector3(-w*.5,2.5,0.),p+Vector3(w*.5,2.5,0.),.06,Color("8a7660"),5)
		var n=int(w/.5)
		for i in n:b.box(p+Vector3(-w*.5+.3+i*.5,2.05,0.),Vector3(.16,.8,.09),[Color("d8c49a"),Color("c9ae7c"),Color("b99a6a")][i%3])

# Karaya çekilmiş sandal, takozların üstünde.
static func cradle(c,q:Rect2):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center(),.7)
	var col=PAINT[rng.randi()%8]
	var rings=[[-2.8,.8],[-1.,1.1],[1.2,1.],[3.,.06]]
	for k in 3:
		var a=rings[k]
		var z=rings[k+1]
		for s in [-1.,1.]:b.quad(o+Vector3(a[0],.8,s*a[1]),o+Vector3(z[0],.95,s*z[1]),o+Vector3(z[0],-.2,s*z[1]*.4),o+Vector3(a[0],-.2,s*a[1]*.4),col if k!=1 else WHITE)
		b.quad(o+Vector3(a[0],.5,-a[1]*.9),o+Vector3(z[0],.55,-z[1]*.9),o+Vector3(z[0],.55,z[1]*.9),o+Vector3(a[0],.5,a[1]*.9),Color("a08058"))
	b.quad(o+Vector3(-2.8,.8,-.8),o+Vector3(-2.8,.8,.8),o+Vector3(-2.8,-.2,.3),o+Vector3(-2.8,-.2,-.3),col*.9)
	for x in [-1.6,1.2]:
		b.box(o+Vector3(x,-.45,0.),Vector3(.3,.5,2.),Color("6a5a49"))
		for s in [-1.,1.]:b.rod(o+Vector3(x,-.6,s*1.2),o+Vector3(x,.4,s*.8),.08,Color("6a5a49"),5)

static func gear(c,q:Rect2):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var t=Basis.IDENTITY
	for i in 2:crates(b,o+Vector3(-1.8+i*3.4,0.,rng.randf_range(-1.,1.)),t,rng)
	# Yığılmış ağ, mantarları kenarında.
	var p=o+Vector3(0.,0.,q.size.y*.2)
	b.rod(p,p+Vector3.UP*.5,1.3,[Color("2f7f7a"),Color("b8703a"),Color("6f7f4a")][rng.randi()%3],9,.8)
	b.rod(p+Vector3.UP*.5,p+Vector3.UP*.8,.8,Color("3f8f88"),8,.3)
	for i in 6:b.rod(p+Vector3(cos(i)*1.1,.5,sin(i)*1.1),p+Vector3(cos(i)*1.1,.66,sin(i)*1.1),.17,Color("e8a23a"),6)

static func crates(b,p:Vector3,turn:Basis,rng):
	for i in 5:
		var col=[Color("9a7550"),Color("3f7fb0"),Color("d9a32e"),Color("d8d3c6"),Color("8a6846")][rng.randi()%5]
		b.box(p+turn*Vector3((i%3)*.95-.95,.32+.62*int(i/3.),(i%2)*.2),Vector3(.88,.58,.72),col,turn*Basis(Vector3.UP,rng.randf_range(-.12,.12)))

# Istakoz sepetleri.
static func pots(b,p:Vector3,turn:Basis):
	for i in 3:
		var o=p+turn*Vector3((i%2)*1.1-.5,.34+.62*int(i/2.),0.)
		b.box(o,Vector3(1.,.56,.62),Color("6a5a49"),turn)
		for k in 3:b.box(o+turn*Vector3(-.3+k*.3,0.,0.),Vector3(.06,.62,.68),Color("b99a6a"),turn)
	b.rod(p+turn*Vector3(1.2,.1,0.),p+turn*Vector3(1.2,.5,0.),.2,Color("e0642c"),6,.08)
