extends RefCounted
# Denizaltı üssü: rıhtımda yatan denizaltılar, beton korunaklar, torpido vagonları, havuzdaki
# tekne, radar direkleri, nöbet kuleleri, cephane sığınakları, ışıldaklar.
const Kit=preload("res://world/kit.gd")
const L=preload("res://world/land.gd")
const Shipyard=preload("res://race/sites/shipyard.gd")
const Airbase=preload("res://race/sites/airbase.gd")
const HULL:=Color("2f353c")
const RUST:=Color("8f3a2c")
const GREY:=Color("7d858b")
const CONCRETE:=Color("9a9a94")
const OLIVE:=[Color("5d6650"),Color("6b7058"),Color("4f5a4c")]

static func build(c):
	var rng=c.rng
	var track=c.track
	quay(c)
	c.beside([34.,18.],1,2.8,func(q,room,_k):
		if room<9. or q.position.y<c.data.sea+9.:return false
		pen(c,q,minf(room,12.))
		return true,.2,61)
	c.beside([32.,13.],2,2.8,func(q,room,k):
		if room<7. or q.position.y<c.data.sea+9.:return false
		dock(c,q,k)
		return true,.6,41)
	c.beside([12.,11.],3,2.6,func(q,room,k):
		if room<12. or q.position.y<c.data.sea+7.:return false
		mast(c,q,minf(room,22.),k)
		return true,.35,31)
	c.beside([14.,10.],14,2.4,func(q,room,k):
		if room<4.4 or q.position.y<c.data.sea+7.:return false
		match k%4:
			0:barracks(c,q,minf(room,6.4),k)
			1:torpedoes(c,q)
			2:magazine(c,q,k)
			_:trucks(c,q,k)
		return true,.8)
	c.pack([[18.,12.],[14.,10.],[9.,7.]],2.8,1.8,.55,func(q,room):
		if room<4. or track.beyond(q.get_center())>40. or q.position.y<c.data.sea+7.:return false
		if q.size.x>16. and room>8.:Kit.block(c.at(q.get_center()),L.xyz(q.get_center()),Vector3(16.,minf(room-1.,rng.randf_range(6.,10.)),10.),[CONCRETE,GREY,Color("8a8f8a")][rng.randi()%3],Kit.TIN,rng)
		elif q.size.x<10.:stores(c,q,rng.randi())
		else:
			match rng.randi()%4:
				0:barracks(c,q,minf(room,6.4),rng.randi()%5)
				1:torpedoes(c,q)
				2:magazine(c,q,rng.randi()%5)
				_:trucks(c,q,rng.randi()%5)
		return true)
	c.lamps(28.,1.2,7.,Color(1.,.9,.72))
	c.along_road(58.,3.,func(p,out,i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,2.4) or q.y<c.data.sea+5.:return
		if i%2==0:tower(c,p)
		else:c.light(Kit.mast(c.at(q),p,-out,13.),Color(.88,.94,1.))
		c.busy.append([q,2.2]))
	c.along_road(12.,1.9,func(p,out,i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,1.3):return
		var b=c.at(q)
		var t=Basis(Vector3.UP.cross(out),Vector3.UP,out)
		match i%4:
			0:Airbase.bags(b,p,t,3)
			1:
				for k in 5:b.rod(p+t*Vector3((k%3)*.8-.8,.02+.92*int(k/3.),.3*(k%2)),p+t*Vector3((k%3)*.8-.8,.9+.92*int(k/3.),.3*(k%2)),.36,[OLIVE[0],RUST,GREY][(k+i)%3],9)
			2:mine(b,p)
			_:
				b.box(p+Vector3.UP*.5,Vector3(1.9,1.,1.),OLIVE[1],t)
				for s in [-.6,.6]:b.box(p+t*Vector3(s,.5,0.),Vector3(.1,1.04,1.04),OLIVE[2],t)
		c.busy.append([q,1.4]))
	c.sponsors(130.,1.3)

# Dikenli deniz mayını.
static func mine(b,o:Vector3):
	var p=o+Vector3.UP*1.1
	for k in 4:
		var y=[-.9,-.5,.5,.9]
		if k<3:b.rod(p+Vector3.UP*y[k],p+Vector3.UP*y[k+1],[.3,.84,.84][k],HULL*1.1,10,[.84,.84,.3][k])
	for i in 10:
		var a=TAU*i/5.
		var d=Vector3(cos(a),.5 if i<5 else -.4,sin(a)).normalized()
		b.rod(p+d*.8,p+d*1.14,.09,RUST,5)
	b.box(o+Vector3.UP*.12,Vector3(1.4,.24,1.4),GREY)

# Denizaltı; burnu +x'te, boyu yaklaşık 30 m.
static func boat(b,o:Vector3,t:Basis,k:float,low:Color,num:String,dry:=false):
	var at=func(x:float,y:float,z:float)->Vector3:return o+t*Vector3(x,y,z)*k
	var z=[[-15.,.3],[-11.,1.3],[-6.,2.1],[6.,2.2],[11.,1.9],[14.,1.1],[15.2,.2]]
	var n=14
	for i in 6:
		for j in n:
			var a0=TAU*j/n
			var a1=TAU*(j+1)/n
			var p=func(r:Array,a:float)->Vector3:return at.call(r[0],sin(a)*r[1],cos(a)*r[1])
			var under=sin((a0+a1)*.5)<-.1
			b.quad(p.call(z[i],a0),p.call(z[i+1],a0),p.call(z[i+1],a1),p.call(z[i],a1),(low if under else HULL)*(1. if (i+j)%2==0 else .95))
	b.box(at.call(-1.,2.16,0.),Vector3(19.,.24,2.)*k,HULL*1.3,t)
	# Kule: dümen kanatları, periskoplar.
	for y in 3:b.box(at.call(2.6-.1*y,2.9+y*.8,0.),Vector3(5.-.5*y,.82,1.6-.2*y)*k,HULL*(1.08+.06*y),t)
	b.box(at.call(3.4,4.,0.),Vector3(1.6,.2,6.)*k,HULL*1.15,t)
	for i in 3:
		b.rod(at.call(1.4+i*.9,4.8,.2*(i-1)),at.call(1.4+i*.9,6.6+.7*(i%2),.2*(i-1)),.13*k,GREY,6)
	b.box(at.call(2.3,7.2,0.),Vector3(.5,.3,.3)*k,GREY,t)
	Kit.words(b,num,at.call(2.6,3.4,.86),1.*k,Color("e8e4da"),t)
	for x in range(-9,-1,3):b.rod(at.call(x,2.28,0.),at.call(x,2.36,0.),.7*k,HULL*1.5,10)
	for e in [-1.,1.]:
		b.box(at.call(-12.4,0.,e*2.),Vector3(1.8,.2,3.)*k,HULL*1.1,t)
		b.rod(at.call(-8.,2.4,e*.9),at.call(7.6,2.4,e*.9),.04*k,GREY,3)
	b.box(at.call(-12.6,2.2,0.),Vector3(2.,3.2,.24)*k,HULL*1.1,t)
	if dry:
		for i in 5:b.box(at.call(-15.6,0.,0.)+t*Basis(Vector3.RIGHT,TAU*i/5.)*Vector3(0.,1.1,0.)*k,Vector3(.3,2.,.7)*k,Color("c79a3f"),t*Basis(Vector3.RIGHT,TAU*i/5.)*Basis(Vector3.UP,.5))

static func quay(c):
	var track=c.track
	var sea:float=c.data.sea
	var rng=c.rng
	var x=track.box.position.x-46.
	var i=0
	while x<track.box.end.x+46.:
		var b=c.at(Vector2(x,sea+1.))
		b.box(Vector3(x,-.4,sea-.2),Vector3(5.96,1.1,1.2),CONCRETE)
		if i%2==0:b.rod(Vector3(x,.1,sea+1.),Vector3(x,.74,sea+1.),.24,Color("2b2d31"),8,.34)
		if i%4==1:b.rod(Vector3(x,-.5,sea-.6),Vector3(x,-.5,sea-1.1),.5,Color("222226"),9)
		x+=6.
		i+=1
	var at=track.box.position.x+4.
	i=0
	while at<track.box.end.x+10.:
		var node=Node3D.new()
		node.position=Vector3(at,-1.1,sea-5.2-(i%2)*1.4)
		node.rotation.y=0. if i%2==0 else PI
		c.add_child(node)
		var b=c.batch()
		boat(b,Vector3.ZERO,Basis.IDENTITY,1.06,RUST,"K%d"%(17+i*4))
		b.put(node,c.objects)
		c.waves.append([node,rng.randf()*TAU,.012,-1.1])
		if i%2==0:c.light(Vector3(at,4.,sea-1.4),Color(1.,.86,.62))
		var g=c.at(Vector2(at,sea))
		g.box(Vector3(at-3.,.7,sea-1.2),Vector3(1.4,.14,4.4),GREY,Basis(Vector3.RIGHT,-.14))
		at+=rng.randf_range(38.,46.)
		i+=1

# Beton korunak: üç ağızlı kalın damlı yapı, birinin içinde denizaltı.
static func pen(c,q:Rect2,high:float):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var h=high-1.6
	for i in 4:b.box(o+Vector3(-15.6+i*10.4,h*.5,-1.),Vector3(1.8,h,15.),CONCRETE*(1.-.03*(i%2)))
	b.box(o+Vector3(0.,h*.5,-8.2),Vector3(33.,h,1.),CONCRETE*.8)
	for r in 3:b.box(o+Vector3(0.,h+.4+r*.5,-1.-.5*r),Vector3(33.6-1.4*r,.56,15.6-1.2*r),CONCRETE*(1.04-.05*r))
	for i in 12:b.box(o+Vector3(-14.+i*2.5,h+1.8,-3.+2.*(i%3)),Vector3(1.6,.3,1.4),OLIVE[i%3])
	for i in 3:
		var x=-10.4+i*10.4
		b.box(o+Vector3(x,.06,-1.),Vector3(8.6,.12,14.),Color("22343c"))
		b.box(o+Vector3(x,h-.7,6.6),Vector3(8.6,1.4,.4),CONCRETE*.92)
		Kit.words(b,"%d"%(i+1),o+Vector3(x,h-.65,6.84),1.1,Color("e8e4da"))
		for s in [-1.,1.]:Kit.glow(b,o+Vector3(x+s*3.8,h*.6,6.4),Vector3(.3,.5,.3),Color("ffb04a") if s<0. else Color("ff4a3a"),Basis.IDENTITY,.9)
		if i!=1:boat(b,o+Vector3(x,1.4,-2.2),Basis(Vector3.UP,-PI*.5),.62,RUST,"S%d"%(2+i))
	for i in 11:b.box(o+Vector3(-15.+i*3.,.7,7.4),Vector3(1.5,.24,.2),Color("e0a92e") if i%2==0 else Color("26272b"))
	c.light(o+Vector3(0.,3.4,8.4),Color(1.,.84,.56))

# Kızakta bakımdaki denizaltı, iskeleler, kaynak ışığı.
static func dock(c,q:Rect2,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	b.box(o+Vector3.UP*.06,Vector3(31.,.14,12.),Color("565b5f"))
	for i in 7:b.box(o+Vector3(-10.+i*3.4,.7,0.),Vector3(1.,1.4,3.4),Color("7d5b3f"))
	boat(b,o+Vector3(.4,3.3,-.6),Basis.IDENTITY if k%2==0 else Basis(Vector3.UP,PI),.9,RUST if k%2==0 else Color("a5442f"),"K%d"%(3+k*8),true)
	for i in 3:
		var p=o+Vector3(-8.+i*8.,0.,3.6)
		for x in [-1.6,1.6]:
			for z in [-.6,.6]:b.rod(p+Vector3(x,0.,z),p+Vector3(x,3.8,z),.06,Color("c58a32"),4)
		for h in [1.8,3.6]:b.box(p+Vector3.UP*h,Vector3(3.6,.1,1.4),Color("a08058"))
		if i!=1:
			c.person(p+Vector3(.4,1.86,0.),Basis.IDENTITY)
			Kit.glow(b,p+Vector3(-.6,2.6,-.9),Vector3(.3,.3,.3),Color("cfeaff"),Basis(Vector3.UP,.7),1.)
	c.light(o+Vector3(0.,2.6,6.),Color(.86,.94,1.))

# Telsiz ve radar kulesi.
static func mast(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	Kit.block(b,o,Vector3(9.,4.2,8.),CONCRETE,Kit.OFFICE,c.rng)
	Kit.lattice(b,o+Vector3.UP*4.2,o+Vector3.UP*(high-2.),2.,Color("b8412f") if k%2==0 else GREY)
	for y in [high*.5,high*.74]:b.box(o+Vector3.UP*y,Vector3(3.6,.2,3.6),GREY)
	Kit.glow(b,o+Vector3.UP*(high-1.4),Vector3(.5,.5,.5),Color("ff3b2c"),Basis.IDENTITY,.9)
	var hub=Node3D.new()
	hub.position=o+Vector3.UP*(high*.74+.8)
	hub.rotation.x=-PI*.5
	c.add_child(hub)
	var w=c.batch()
	for i in 7:
		var u=(i-3)/3.
		w.box(Vector3(u*2.4,.5-.6*u*u,0.),Vector3(.86,.14,1.5),Color("d5d8d6"),Basis(Vector3.BACK,-u*.5))
	w.put(hub,c.objects)
	c.spinners.append([hub,.4])
	for e in [-1.,1.]:b.rod(o+Vector3(e*4.,4.2,0.),o+Vector3(0.,high*.7,0.),.04,Kit.DARK,3,-1.,false)

static func tower(c,p:Vector3):
	var b=c.at(Vector2(p.x,p.z))
	for x in [-1.,1.]:
		for z in [-1.,1.]:b.rod(p+Vector3(x*1.5,-.3,z*1.5),p+Vector3(x*1.1,5.,z*1.1),.14,Color("6a5a44"),5)
	for y in [1.6,3.4]:
		b.rod(p+Vector3(-1.4,y,1.3),p+Vector3(1.3,y+1.4,1.2),.07,Color("6a5a44"),4)
	b.box(p+Vector3.UP*5.1,Vector3(3.2,.24,3.2),Color("7d5b3f"))
	b.box(p+Vector3.UP*5.7,Vector3(3.,1.,3.),OLIVE[0])
	for x in [-1.,1.]:
		for z in [-1.,1.]:b.box(p+Vector3(x*1.4,6.7,z*1.4),Vector3(.16,1.2,.16),Color("6a5a44"))
	b.rod(p+Vector3.UP*7.2,p+Vector3.UP*8.2,2.5,OLIVE[2],4,.2)
	Kit.glow(b,p+Vector3(.9,6.5,1.6),Vector3(.7,.6,.4),Color("fff1cf"),Basis.IDENTITY,.9)
	c.light(p+Vector3(1.,3.4,5.),Color(.92,.96,1.))

# Oluklu saçtan yarım yuvarlak koğuş.
static func barracks(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var r=minf(high-.8,4.)
	var w=q.size.x-2.
	for i in 8:
		var a=PI*i/8.
		var e=PI*(i+1)/8.
		for j in 6:
			var x0=-w*.5+w*j/6.
			b.quad(o+Vector3(x0,sin(a)*r,cos(a)*r*1.05),o+Vector3(x0+w/6.,sin(a)*r,cos(a)*r*1.05),o+Vector3(x0+w/6.,sin(e)*r,cos(e)*r*1.05),o+Vector3(x0,sin(e)*r,cos(e)*r*1.05),OLIVE[k%3]*(1.06 if j%2==0 else .94))
	for s in [-1.,1.]:
		for i in 8:b.tri(o+Vector3(s*w*.5,0.,0.),o+Vector3(s*w*.5,sin(PI*i/8.)*r,cos(PI*i/8.)*r*1.05),o+Vector3(s*w*.5,sin(PI*(i+1)/8.)*r,cos(PI*(i+1)/8.)*r*1.05),OLIVE[(k+1)%3])
	for i in 3:
		b.box(o+Vector3((i-1)*w*.3,r*.5,r*.94),Vector3(1.5,1.3,.8),OLIVE[(k+1)%3])
		Kit.glow(b,o+Vector3((i-1)*w*.3,r*.5,r*.94+.42),Vector3(1.1,.9,.06),Color("ffd890"),Basis.IDENTITY,.5)
	b.rod(o+Vector3(w*.3,r*.9,-1.),o+Vector3(w*.3,r+1.1,-1.),.2,GREY,6)
	c.vents.append([o+Vector3(w*.3,r+1.4,-1.),.4])

static func torpedo(b,p:Vector3,t:Basis,col:Color):
	b.rod(p-t.x*2.4,p+t.x*2.,.3,Color("5f6a5a"),9)
	b.rod(p+t.x*2.,p+t.x*2.6,.3,col,9,.12)
	b.rod(p-t.x*2.4,p-t.x*3.1,.3,GREY,9,.08)
	for i in 4:b.box(p-t.x*2.9+t*Basis(Vector3.RIGHT,i*PI*.5)*Vector3(0.,.3,0.),Vector3(.4,.4,.06),GREY,t*Basis(Vector3.RIGHT,i*PI*.5))

static func torpedoes(c,q:Rect2):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	for r in 2:
		for x in [-2.,2.]:
			b.box(o+Vector3(x-2.6,.5,-1.6+r*3.4),Vector3(.3,1.,2.6),OLIVE[0])
		for i in 5:torpedo(b,o+Vector3(-2.6,1.24+.6*int(i/3.),-2.3+r*3.4+(i%3)*.7+.35*int(i/3.)),Basis.IDENTITY,[Color("d0402c"),Color("e0a92e")][r])
	# Yükleme vinci.
	Kit.lattice(b,o+Vector3(4.4,0.,-1.6),o+Vector3(4.4,3.8,-1.6),.8,Color("e0a92e"))
	b.box(o+Vector3(2.6,3.9,-1.6),Vector3(5.6,.4,.5),Color("e0a92e"))
	b.rod(o+Vector3(1.,3.8,-1.6),o+Vector3(1.,2.7,-1.6),.05,Kit.DARK,4)
	torpedo(b,o+Vector3(1.6,2.5,-1.6),Basis.IDENTITY,Color("d0402c"))
	for i in 3:c.person(o+Vector3(3.+i*1.2,0.,1.6),Basis.IDENTITY)

# Toprak örtülü cephanelik.
static func magazine(c,q:Rect2,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var w=q.size.x*.5-1.
	b.rod(o+Vector3(0.,-.1,-1.),o+Vector3(0.,2.8,-1.),w*.9,Color("66704c"),12,w*.42)
	b.rod(o+Vector3(0.,2.8,-1.),o+Vector3(0.,3.2,-1.),w*.42,Color("727c54"),10,w*.14)
	b.box(o+Vector3(0.,1.5,2.4),Vector3(6.4,3.,2.6),CONCRETE)
	b.box(o+Vector3(0.,3.1,2.4),Vector3(7.,.3,3.),CONCRETE*.9)
	for s in [-1.,1.]:b.box(o+Vector3(s*.95,1.2,3.74),Vector3(1.8,2.3,.12),Color("5d6650"))
	b.box(o+Vector3(0.,2.62,3.78),Vector3(3.8,.34,.1),Color("e0a92e"))
	Kit.words(b,"DANGER",o+Vector3(0.,2.62,3.85),.3,Kit.DARK)
	Kit.glow(b,o+Vector3(2.6,2.4,3.8),Vector3(.3,.4,.2),Color("ff4a3a"),Basis.IDENTITY,.9)
	for s in [-1.,1.]:Airbase.bags(b,o+Vector3(s*4.6,0.,3.4),Basis.IDENTITY,2)

static func trucks(c,q:Rect2,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	for i in 2:
		var p=o+Vector3(-.4,0.,-2.2+i*4.2)
		var col=OLIVE[(k+i)%3]
		for x in [3.,-1.4,-2.8]:
			for s in [-1.,1.]:b.rod(p+Vector3(x,.6,s*1.-.2),p+Vector3(x,.6,s*1.+.2),.6,Color("1c1c1f"),8)
		b.box(p+Vector3(0.,1.,0.),Vector3(8.,.4,1.8),Kit.DARK)
		b.box(p+Vector3(2.7,1.9,0.),Vector3(2.,1.7,2.2),col)
		b.box(p+Vector3(3.,2.3,0.),Vector3(1.4,.6,2.26),Color("1f2a33"))
		b.box(p+Vector3(4.1,1.4,0.),Vector3(1.,.9,2.),col*.95)
		b.box(p+Vector3(-1.4,1.7,0.),Vector3(5.6,1.,2.3),col*.9)
		for j in 5:
			var h=[0.,.8,1.1,.8,0.]
			if j<4:b.quad(p+Vector3(-4.2,2.2+h[j],-1.15+j*.575),p+Vector3(1.4,2.2+h[j],-1.15+j*.575),p+Vector3(1.4,2.2+h[j+1],-1.15+(j+1)*.575),p+Vector3(-4.2,2.2+h[j+1],-1.15+(j+1)*.575),col*1.1)

static func stores(c,q:Rect2,k:int):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	if k%3==0:
		b.rod(o,o+Vector3.UP*3.,3.,GREY,14)
		b.rod(o+Vector3.UP*3.,o+Vector3.UP*3.6,3.,GREY*1.1,14,.4)
		b.rod(o+Vector3.UP*1.6,o+Vector3.UP*2.1,3.04,RUST,14,-1.,false)
		return
	if k%3==1:
		Shipyard.propeller(b,o+Vector3(-1.6,0.,0.),rng)
		Shipyard.anchor(b,o+Vector3(2.,0.,.4))
		return
	for i in 7:b.box(o+Vector3(-2.7+(i%3)*2.6,.6+1.24*int(i/3.),-.6+.8*(i%2)),Vector3(2.4,1.2,1.7),OLIVE[(i+k)%3]*rng.randf_range(.9,1.08))
