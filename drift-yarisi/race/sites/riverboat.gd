extends RefCounted
# Nehir iskelesi: iki bacalı çarklı vapurlar, sütunlu konaklar, dökme demir balkonlu evler, pamuk
# ambarları, caz bandosu, tahta iskele, fıçılar ve balyalar.
const Kit=preload("res://world/kit.gd")
const L=preload("res://world/land.gd")
const WHITE:=Color("f3efe4")
const RED:=Color("b8332c")
const WOOD:=[Color("8f6c4a"),Color("a37c56"),Color("7a5a3e")]
const IRON:=Color("23332e")
const HOUSE:=[Color("d8a05a"),Color("c8705a"),Color("7fae9a"),Color("e0c070"),Color("9a86b0"),Color("d89a90")]
const BRICK:=Color("96503a")

static func build(c):
	var rng=c.rng
	var track=c.track
	quay(c)
	c.beside([20.,15.],3,2.6,func(q,room,k):
		if track.shore(q.get_center())<22. or room<9.:return false
		mansion(c,q,minf(room,13.),k)
		return true,.25,61)
	c.beside([12.,11.],2,2.6,func(q,room,k):
		if track.shore(q.get_center())<22. or room<5.4:return false
		band(c,q,minf(room,8.),k)
		return true,.6,61)
	c.beside([20.,13.],4,2.6,func(q,room,k):
		if track.shore(q.get_center())<22. or room<7.:return false
		store(c,q,minf(room,10.),k)
		return true,.85,41)
	c.beside([16.,11.],10,2.4,func(q,room,k):
		if track.shore(q.get_center())<22. or room<7.6:return false
		townhouse(c,q,minf(room,11.),k)
		return true,.1)
	c.pack([[16.,11.],[12.,10.],[9.,7.]],2.8,2.,.42,func(q,room):
		if track.shore(q.get_center())<22. or track.beyond(q.get_center())>38.:return false
		var k=rng.randi()%24
		if q.size.x>14. and room>7.4:townhouse(c,q,minf(room,11.),k)
		elif q.size.x>11. and room>5.6 and k%3==0:shack(c,q,minf(room,7.),k)
		elif q.size.x<14.:goods(c,q,k)
		else:return false
		return true)
	c.along_road(24.,1.3,func(p,out,_i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,.6):return
		var b=c.at(q)
		b.rod(p,p+Vector3.UP*.7,.26,IRON,8,.16)
		b.rod(p,p+Vector3.UP*4.2,.1,IRON,6)
		for s in [-1.,0.,1.]:
			var e=p+out.cross(Vector3.UP)*s*.7+Vector3.UP*(4. if s!=0. else 4.7)
			b.rod(p+Vector3.UP*3.8,e,.05,IRON,4)
			Kit.glow(b,e+Vector3.UP*.2,Vector3(.36,.44,.36),Color("ffe0a0"),Basis.IDENTITY,.8)
		c.light(p+Vector3.UP*4.2-out*.6,Color(1.,.82,.54))
		c.busy.append([q,.7]))
	c.along_road(9.,2.,func(p,out,i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,1.2):return
		var b=c.at(q)
		var t=Basis(Vector3.UP.cross(out),Vector3.UP,out)
		match i%5:
			0:
				for k in 3:barrel(b,p+t*Vector3(k*.9-.9,0.,.3*(k%2)))
			1,3:
				for k in 3:bale(b,p+t*Vector3(k*1.2-1.2 if k<2 else -.6,.5+(1. if k==2 else 0.),0.),t)
			2:
				for k in 2:c.person(p+t*Vector3(k-.5,0.,.2),Basis(t.x,Vector3.UP,-out))
			_:
				b.box(p+Vector3.UP*.3,Vector3(2.4,.6,.8),WOOD[0],t)
				for k in 6:b.box(p+t*Vector3(-1.+k*.4,.8,.1*(k%2)),Vector3(.36,.5,.4),[Color("d8486a"),WHITE,Color("e8a02e")][k%3],Basis(Vector3.UP,k))
		c.busy.append([q,1.4]))
	c.sponsors(130.,1.4)

static func barrel(b,p:Vector3):
	b.rod(p,p+Vector3.UP*.55,.36,WOOD[0],9,.44)
	b.rod(p+Vector3.UP*.55,p+Vector3.UP*1.1,.44,WOOD[0]*1.06,9,.36)
	for y in [.2,.86]:b.rod(p+Vector3.UP*y,p+Vector3.UP*(y+.08),.42,IRON,9)

static func bale(b,p:Vector3,t:Basis):
	b.box(p,Vector3(1.1,1.,.9),Color("e4d8bc")*(.94+.1*absf(sin(p.x*3.1+p.y*5.))),t)
	for x in [-.3,.3]:b.box(p+t*Vector3(x,0.,0.),Vector3(.08,1.04,.94),Color("8a6a48"),t)

# Ahşap iskele ve bağlı vapurlar.
static func quay(c):
	var track=c.track
	var sea:float=c.data.sea
	var rng=c.rng
	var x=track.box.position.x-40.
	var i=0
	while x<track.box.end.x+40.:
		var b=c.at(Vector2(x,sea+1.))
		b.box(Vector3(x,.12,sea+.4),Vector3(3.96,.3,4.4),WOOD[i%3])
		if i%2==0:
			for z in [-1.6,2.4]:b.rod(Vector3(x,-1.8,sea+z),Vector3(x,.9 if z<0. else .2,sea+z),.22,WOOD[2],6)
			if i%6==0:b.rod(Vector3(x,.9,sea-1.6),Vector3(x,1.1,sea-1.6),.32,WHITE,7)
		x+=4.
		i+=1
	var at=track.box.position.x+16.
	i=0
	while at<track.box.end.x+6.:
		var node=Node3D.new()
		node.position=Vector3(at,-1.,sea-7.4)
		if i%2==1:node.rotation.y=PI
		c.add_child(node)
		var g=c.batch()
		steamer(c,g,node,i)
		g.put(node,c.objects)
		c.waves.append([node,rng.randf()*TAU,.008,-1.])
		c.light(Vector3(at-7.,4.,sea-1.),Color(1.,.84,.58))
		c.light(Vector3(at+7.,4.,sea-1.),Color(1.,.84,.58))
		var b=c.at(Vector2(at,sea))
		b.box(Vector3(at+2.,.5,sea-2.6),Vector3(1.6,.14,3.4),WOOD[1],Basis(Vector3.RIGHT,-.1))
		at+=rng.randf_range(54.,62.)
		i+=1

# Çarklı vapur: üç kat beyaz güverte, çift baca, kıçta dönen kızıl çark. Boyu 34 metre, burun +x.
static func steamer(c,b,node:Node3D,k:int):
	var trim=[RED,Color("2f5f8a"),Color("2f6b4a")][k%3]
	b.box(Vector3(0.,.6,0.),Vector3(30.,1.4,8.),WHITE*.94)
	b.box(Vector3(0.,.2,0.),Vector3(30.1,.5,8.1),trim)
	for i in 4:b.box(Vector3(15.6+i*.9,.6,0.),Vector3(1.,1.4,7.-1.7*i),WHITE*.94)
	b.box(Vector3(1.,1.4,0.),Vector3(31.,.2,8.4),WOOD[1])
	for f in 3:
		var y=1.5+f*2.5
		var w=[25.,22.,12.][f]
		var d=[6.,5.2,4.][f]
		b.box(Vector3(-1.,y+1.1,0.),Vector3(w,2.2,d),WHITE)
		b.box(Vector3(-1.+(0. if f<2 else 1.),y+2.34,0.),Vector3(w+3.4,.2,d+2.4),WHITE*1.03)
		b.box(Vector3(-1.+(0. if f<2 else 1.),y+2.4,0.),Vector3(w+3.5,.1,d+2.5),trim)
		for i in int(w/1.7):
			var x=-1.-w*.5+.9+i*1.7
			if i%4==3:b.box(Vector3(x,y+1.,d*.5+.04),Vector3(.9,1.9,.06),trim*.9)
			else:Kit.glow(b,Vector3(x,y+1.3,d*.5+.04),Vector3(.8,1.1,.06),Color("ffe2a0"),Basis.IDENTITY,.5)
		for i in int((w+3.)/2.1)+1:
			b.box(Vector3(-1.-(w+3.)*.5+i*2.1,y+1.2,d*.5+1.05),Vector3(.12,2.3,.12),WHITE)
		b.box(Vector3(-1.,y+.9,d*.5+1.08),Vector3(w+3.,.08,.06),trim)
		for i in int((w+3.)/.7):b.box(Vector3(-1.-(w+3.)*.5+.3+i*.7,y+.5,d*.5+1.08),Vector3(.07,.8,.05),WHITE*.96)
	b.box(Vector3(4.,10.2,0.),Vector3(3.4,2.2,3.),WHITE)
	Kit.glow(b,Vector3(4.,10.5,1.54),Vector3(2.8,1.,.06),Color("ffe2a0"),Basis.IDENTITY,.5)
	b.box(Vector3(4.,11.4,0.),Vector3(4.2,.24,3.8),trim)
	b.rod(Vector3(4.,11.5,0.),Vector3(4.,12.4,0.),1.4,trim,8,.1)
	for z in [-1.7,1.7]:
		b.rod(Vector3(8.4,6.4,z),Vector3(8.4,14.,z),.56,Color("26282c"),10)
		b.rod(Vector3(8.4,13.6,z),Vector3(8.4,14.6,z),.56,Color("d8a83a"),10,1.05)
		b.rod(Vector3(8.4,11.,z),Vector3(8.4,11.3,z),.62,trim,10)
	b.rod(Vector3(8.4,12.,-1.7),Vector3(8.4,12.,1.7),.08,Color("d8a83a"),4)
	Kit.words(b,["BELLE ROSE","RIVER QUEEN","MAGNOLIA"][k%3],Vector3(-3.,8.9,2.7),1.,trim)
	for i in 14:Kit.glow(b,Vector3(-13.+i*2.,4.2+.1*(i%2),4.4),Vector3(.24,.28,.24),[Color("ffd86a"),Color("ff8a6a"),Color("8fe0ff")][i%3],Basis.IDENTITY,.9)
	for z in [-1.7,1.7]:c.vents.append([node.transform*Vector3(8.4,15.2,z),.9])
	# Çark kendi ekseninde döner.
	for z in [-3.2,3.2]:b.box(Vector3(-15.4,2.4,z),Vector3(5.6,.4,.4),WHITE,Basis(Vector3.BACK,.16))
	var hub=Node3D.new()
	hub.position=Vector3(-17.6,1.9,0.)
	node.add_child(hub)
	var g=c.batch()
	for i in 10:
		var a=TAU*i/10.
		var d=Vector3(cos(a),sin(a),0.)
		g.box(d*2.7,Vector3(.9,.14,6.),RED if i%2==0 else RED*1.16,Basis(Vector3.BACK,a))
		for z in [-2.8,0.,2.8]:
			g.rod(Vector3(0.,0.,z),d*2.9+Vector3(0.,0.,z),.09,RED*.9,4)
			g.rod(d*2.4+Vector3(0.,0.,z),Vector3(cos(a+.63),sin(a+.63),0.)*2.4+Vector3(0.,0.,z),.08,WHITE,4)
	g.rod(Vector3(0.,0.,-3.1),Vector3(0.,0.,3.1),.3,IRON,8)
	g.put(hub,c.objects)
	c.spinners.append([hub,.5])

static func gable(b,o:Vector3,w:float,d:float,y:float,rise:float,col:Color):
	var e=[o+Vector3(-w*.5,y,d*.5),o+Vector3(w*.5,y,d*.5),o+Vector3(w*.5,y,-d*.5),o+Vector3(-w*.5,y,-d*.5)]
	var r=[o+Vector3(-w*.5+d*.36,y+rise,0.),o+Vector3(w*.5-d*.36,y+rise,0.)]
	b.quad(e[0],e[1],r[1],r[0],col*1.1)
	b.quad(e[2],e[3],r[0],r[1],col*.8)
	b.tri(e[1],e[2],r[1],col*.96)
	b.tri(e[3],e[0],r[0],col*.96)

# Sütunlu beyaz konak.
static func mansion(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var s=high/13.
	var w=q.size.x-3.
	var h=7.4*s
	var z=0.
	b.box(o+Vector3(0.,.4,0.),Vector3(w+1.,.8,q.size.y-4.),Color("b8a894"))
	b.box(o+Vector3(0.,.8+h*.5,-1.6),Vector3(w-1.,h,q.size.y-8.),WHITE)
	z=(q.size.y-8.)*.5-1.6
	for f in 2:
		for i in 5:
			var x=-w*.38+i*w*.19
			var p=o+Vector3(x,.8+h*(.25+.5*f),z+.05)
			if f==0 and i==2:
				b.box(p-Vector3.UP*.2,Vector3(1.6,h*.4,.1),Color("5a3a2a"))
				Kit.glow(b,p+Vector3.UP*h*.2,Vector3(1.6,.4,.12),Color("ffe2a0"),Basis.IDENTITY,.5)
				continue
			Kit.glow(b,p,Vector3(1.1,h*.3,.08),Color("ffe6b8") if (i+f+k)%3==0 else Color("6a8494"),Basis.IDENTITY,.4)
			for e in [-1.,1.]:b.box(p+Vector3(e*.86,0.,.04),Vector3(.5,h*.32,.1),[Color("2f5a48"),Color("2f4a6a"),Color("4a4a44")][k%3])
	b.box(o+Vector3(0.,.8+h*.5,z+1.5),Vector3(w-1.,.24,3.),WHITE*.94)
	for i in 7:
		var x=-w*.46+i*w*.92/6.
		b.rod(o+Vector3(x,.8,z+2.8),o+Vector3(x,.8+h,z+2.8),.34*s,WHITE,10,.28*s)
		for y in [.9,.6+h]:b.box(o+Vector3(x,y,z+2.8),Vector3(.9,.24,.9)*s,WHITE)
		if i<6:b.box(o+Vector3(x+w*.077,.8+h*.5+.9,z+2.9),Vector3(w*.15,.08,.08),IRON)
	b.box(o+Vector3(0.,h+1.1,.2),Vector3(w+.6,.7,q.size.y-4.4),WHITE*.97)
	gable(b,o+Vector3(0.,0.,.2),w+1.,q.size.y-4.,h+1.4,high-h-3.,Color("5d6a70"))
	for i in 3:
		var x=-w*.26+i*w*.26
		b.box(o+Vector3(x,h+2.4,q.size.y*.2),Vector3(1.5,1.5,1.6),WHITE)
		Kit.glow(b,o+Vector3(x,h+2.4,q.size.y*.2+.84),Vector3(.9,1.,.06),Color("ffe2a0"),Basis.IDENTITY,.5)
		b.box(o+Vector3(x,h+3.3,q.size.y*.2),Vector3(1.9,.2,2.),Color("5d6a70"))
	for i in 3:b.box(o+Vector3(0.,.66-.2*i,z+3.8+.5*i),Vector3(4.,.2,.6),Color("c8baa6"))
	for e in [-1.,1.]:
		for i in 3:
			var p=o+Vector3(e*(3.+i*1.8),0.,q.size.y*.5-1.)
			b.rod(p,p+Vector3.UP*1.4,.7,Color("3f6a3a"),8,.4)
	c.light(o+Vector3(0.,3.,q.size.y*.5),Color(1.,.84,.58))

# Demir balkonlu renkli ev: altı dükkân.
static func townhouse(c,q:Rect2,high:float,k:int):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var w=q.size.x-1.4
	var n=2
	var u=w/n
	var d=q.size.y-4.4
	var z=d*.5-1.
	for i in n:
		var col=HOUSE[(k+i*3)%6]
		var h=high-1.8-.6*((i+k)%2)
		var m=o+Vector3(-w*.5+u*(i+.5),0.,-1.)
		b.box(m+Vector3.UP*h*.5,Vector3(u-.08,h,d),col)
		b.box(m+Vector3(0.,h+.1,d*.5),Vector3(u+.1,.5,.7),WHITE)
		gable(b,m,u+.4,d+.6,h+.3,1.4,Color("6a5a54"))
		for e in 3:
			var x=(e-1)*u*.3
			Kit.glow(b,m+Vector3(x,1.6,d*.5+.05),Vector3(1.3,2.4,.08),Color("ffe2a8") if e!=1 else Color("5a7a70"),Basis.IDENTITY,.5)
			for f in int((h-3.4)/2.8):
				var y=4.7+f*2.8
				b.box(m+Vector3(x,y,d*.5+.05),Vector3(.9,1.9,.08),Color("2f4048") if (e+f+i)%2==0 else Color("ffd89a"))
				for s in [-1.,1.]:b.box(m+Vector3(x+s*.7,y,d*.5+.08),Vector3(.44,2.,.08),[IRON,Color("3a5a7a"),Color("8a3a30")][(k+i)%3])
		# Balkon ve dantel gibi demir korkuluk.
		b.box(m+Vector3(0.,3.4,d*.5+1.),Vector3(u-.1,.16,2.),WOOD[0])
		b.box(m+Vector3(0.,4.4,d*.5+1.94),Vector3(u-.2,.08,.08),IRON)
		for e in int(u/.44):
			b.box(m+Vector3(-u*.5+.3+e*.44,3.9,d*.5+1.94),Vector3(.05,1.,.05),IRON,Basis(Vector3.BACK,.4 if e%2==0 else -.4))
		for e in 3:
			b.rod(m+Vector3((e-1)*(u*.5-.2),0.,d*.5+1.9),m+Vector3((e-1)*(u*.5-.2),3.4,d*.5+1.9),.09,IRON,5)
			for s in 3:b.box(m+Vector3((e-1)*(u*.34)+s*.3-.3,4.5,d*.5+1.9),Vector3(.4,.44,.4),[Color("d8486a"),Color("5a8a3e"),Color("e8a02e")][s],Basis(Vector3.UP,s))
		Kit.words(b,["CAFE","JAZZ","PRALINES","HATS","OYSTERS","VOODOO"][(k+i)%6],m+Vector3(0.,3.02,d*.5+2.),.6,Color("ffe07a"),Basis.IDENTITY,.7)
	c.person(o+Vector3(1.,0.,z+3.),Basis.IDENTITY)
	c.light(o+Vector3(0.,2.8,q.size.y*.5),Color(1.,.82,.52))
	if rng.randf()<.5:Kit.bench(b,o+Vector3(-3.,0.,z+3.2),Basis.IDENTITY)

# Çardakta caz bandosu.
static func band(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var h=high-2.6
	b.rod(o,o+Vector3.UP*.9,4.2,WHITE*.94,8)
	b.rod(o+Vector3.UP*.9,o+Vector3.UP*.96,4.,WOOD[1],8)
	for i in 8:
		var a=TAU*(i+.5)/8.
		var p=o+Vector3(cos(a)*3.8,.9,sin(a)*3.8)
		b.rod(p,p+Vector3.UP*(h-.9),.1,WHITE,5)
		Kit.glow(b,p+Vector3.UP*(h-1.2),Vector3(.24,.3,.24),Color("ffd86a"),Basis.IDENTITY,.9)
	b.rod(o+Vector3.UP*h,o+Vector3.UP*(h+1.7),4.8,[RED,Color("3f7a5a")][k%2],8,.5)
	b.rod(o+Vector3.UP*(h+1.7),o+Vector3.UP*high,.6,WHITE,8,.05)
	for i in 5:
		var p=o+Vector3(-2.2+i*1.1,.96,2.2+.4*sin(i))
		c.person(p,Basis.IDENTITY)
		b.rod(p+Vector3(.1,1.1,.3),p+Vector3(.4,.8+.4*(i%2),.8),.07,Color("e8b83a"),6,.24)
	b.rod(o+Vector3(1.8,1.,.6),o+Vector3(1.8,1.8,.6),.7,Color("c83a3a"),10)
	for i in 6:c.person(o+Vector3(-3.+i*1.2,0.,5.+.5*(i%2)),Basis(Vector3.UP,PI))
	c.light(o+Vector3(0.,2.8,4.),Color(1.,.82,.5))

# Pamuk ambarı: tuğla, kemerli kapılar, önünde balyalar.
static func store(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var w=q.size.x-1.6
	var d=q.size.y-4.6
	var h=high*.62
	b.box(o+Vector3(0.,h*.5,-1.4),Vector3(w,h,d),BRICK*(1. if k%2==0 else .88))
	gable(b,o+Vector3(0.,0.,-1.4),w+.8,d+.8,h,high-h,Color("5f625f"))
	var z=d*.5-1.36
	for i in 5:
		var x=-w*.4+i*w*.2
		b.rod(o+Vector3(x,2.6,z-.06),o+Vector3(x,2.6,z+.06),1.1,Color("3a2a22"),12)
		b.box(o+Vector3(x,1.3,z),Vector3(2.2,2.6,.12),Color("3a2a22") if i%2==0 else WOOD[2])
		b.box(o+Vector3(x,h-.9,z),Vector3(1.,.8,.1),Color("35424a"))
	b.box(o+Vector3(0.,h*.72,z+.1),Vector3(w*.7,1.1,.1),WHITE*.92)
	Kit.words(b,["COTTON EXCHANGE","RIVER FREIGHT","SUGAR AND RICE"][k%3],o+Vector3(0.,h*.72,z+.2),.66,Color("4a3a30"))
	b.box(o+Vector3(0.,.4,z+1.1),Vector3(w,.8,2.),WOOD[1])
	for i in 7:
		bale(b,o+Vector3(-w*.42+i*1.3,1.3,z+1.1),Basis.IDENTITY)
		if i%2==0:bale(b,o+Vector3(-w*.42+i*1.3+.6,2.3,z+1.1),Basis.IDENTITY)
	for i in 4:barrel(b,o+Vector3(w*.16+i*1.,.8 if i<3 else 0.,z+1.2 if i<3 else z+3.))
	c.person(o+Vector3(w*.44,.8,z+1.4),Basis.IDENTITY)
	c.light(o+Vector3(0.,3.,z+3.4),Color(1.,.82,.54))

# Kazıklı balıkçı kulübesi, verandasında sallanan sandalye.
static func shack(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var col=[Color("7f9a8a"),Color("a8886a"),Color("8a9ab0")][k%3]
	for x in [-3.6,0.,3.6]:
		for z in [-2.4,2.6]:b.rod(o+Vector3(x,-.4,z),o+Vector3(x,1.,z),.18,WOOD[2],5)
	b.box(o+Vector3(0.,1.,0.),Vector3(8.4,.2,6.6),WOOD[1])
	b.box(o+Vector3(0.,2.4,-1.),Vector3(7.,2.6,3.8),col)
	for i in 5:b.box(o+Vector3(0.,1.4+i*.5,.93),Vector3(7.,.05,.04),col*.84)
	for s in [-1.,1.]:Kit.glow(b,o+Vector3(s*2.,2.5,.95),Vector3(1.,1.1,.06),Color("ffe2a0"),Basis.IDENTITY,.5)
	b.box(o+Vector3(0.,2.1,.95),Vector3(1.1,2.,.08),RED*.8)
	gable(b,o+Vector3(0.,0.,0.),8.8,7.,3.7,minf(high-3.8,2.4),Color("9a5a3e") if k%2==0 else Color("7a8084"))
	for x in [-3.8,-1.3,1.3,3.8]:b.rod(o+Vector3(x,1.,3.),o+Vector3(x,3.8,3.),.09,WHITE,5)
	for i in 3:b.box(o+Vector3(0.,.8-.3*i,3.6+.4*i),Vector3(1.8,.16,.5),WOOD[0])
	barrel(b,o+Vector3(3.,1.1,2.2))
	c.person(o+Vector3(-2.6,1.1,2.2),Basis.IDENTITY)
	c.light(o+Vector3(0.,3.2,3.6),Color(1.,.8,.5))

static func goods(c,q:Rect2,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	if k%2==0:
		for y in 3:
			for i in 4-y:
				for j in 2-int(y==2):bale(b,o+Vector3(-2.4+(i+y*.5)*1.24,.5+y*1.02,-1.+(j+.5*int(y==2))*1.1),Basis(Vector3.UP,.05*(i-j)))
	else:
		for i in 9:barrel(b,o+Vector3(-2.4+(i%5)*1.1,0.,-1.+int(i/5.)*1.2))
		for i in 3:barrel(b,o+Vector3(-1.8+i*1.1,1.12,-.6))
	b.box(o+Vector3(q.size.x*.3,.5,2.),Vector3(2.,.2,1.2),WOOD[1])
	for x in [-.8,.8]:b.rod(o+Vector3(q.size.x*.3+x,.3,2.5),o+Vector3(q.size.x*.3+x,.3,2.7),.36,IRON,8)
