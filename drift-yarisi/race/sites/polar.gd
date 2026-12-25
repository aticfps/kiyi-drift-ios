extends RefCounted
# Kutup: buz kuleleri ve kemerleri, ayaklı araştırma modülleri, radar küresi, kayaklı uçak, kar
# araçları, iglolar, penguenler, rota bayrakları.
const Kit=preload("res://world/kit.gd")
const L=preload("res://world/land.gd")
const Resort=preload("res://race/sites/resort.gd")
const Airbase=preload("res://race/sites/airbase.gd")
const ICE:=[Color("68c4ff"),Color("90dcff"),Color("50b0f4"),Color("b0ecff")]
const RED:=Color("d8432f")
const CASE:=[Color("d8432f"),Color("e8a02c"),Color("2f6fa8"),Color("e8e4da")]

static func build(c):
	var rng=c.rng
	var track=c.track
	c.beside([32.,17.],4,2.6,func(q,room,k):
		if room<7.6 or Resort.rise(q)>7.:return false
		station(c,q,k)
		return true,.2)
	c.beside([16.,13.],1,3.,func(q,room,_k):
		if room<10. or Resort.rise(q)>4.:return false
		Airbase.radar(c,q,minf(room,12.))
		return true,.5)
	c.beside([18.,15.],2,3.,func(q,room,_k):
		if room<6. or Resort.rise(q)>3.6:return false
		var p=L.xyz(q.get_center(),.2)
		ski(c.at(q.get_center()),p,Basis(Vector3.UP,.5))
		return true,.75)
	c.beside([15.,11.],8,2.4,func(q,room,k):
		if room<4. or Resort.rise(q)>4.6:return false
		if k%2==0:igloos(c,q)
		else:tents(c,q,k)
		return true,.4)
	c.beside([12.,9.],9,2.2,func(q,_room,k):
		if Resort.rise(q)>4.4 or track.bank(q.get_center())<13.:return false
		if k%3==2:rig(c,q,_room) if _room>8. else colony(c,q)
		elif k%3==1:colony(c,q)
		else:vehicles(c,q,k)
		return true,.65)
	c.beside([17.,12.],14,2.4,func(q,room,k):
		if room<5.:return false
		if k%4==1 and room>9.:arch(c,q,minf(room,13.))
		else:spires(c,q,minf(room,14.))
		return true,.9)
	c.pack([[17.,12.],[9.,7.]],2.6,3.,.55,func(q,room):
		if room<4. or track.beyond(q.get_center())>48.:return false
		spires(c,q,minf(room,rng.randf_range(5.,13.)))
		return true)
	# Rota bayrakları ve kar blokları.
	c.along_road(9.,1.4,func(p,out,i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,.6):return
		var b=c.at(q)
		if i%5==3:
			for k in 4:b.box(p+out*.6+Vector3((k%2)*.9-.4,.35+.6*int(k/2.),0.),Vector3(.9,.6,.9),ICE[3].lerp(Color.WHITE,.3),Basis(Vector3.UP,k*.3+i))
			c.busy.append([q,1.4])
		elif i%5==1:
			b.rod(p,p+Vector3.UP*1.1,.4,CASE[i%3],8)
			b.rod(p+Vector3(.9,0.,.2),p+Vector3(.9,1.1,.2),.4,CASE[(i+1)%3],8)
			c.busy.append([q,1.4])
		else:
			b.rod(p,p+Vector3.UP*2.2,.06,Color("2b3038"),5)
			b.tri(p+Vector3(0.,2.2,0.),p+Vector3(0.,1.5,0.),p+Vector3(1.1,1.85,.1),RED if i%2==0 else Color("e8a02c"))
			c.busy.append([q,.5]))
	c.lamps(46.,1.4,5.4,Color(.86,.95,1.))
	c.sponsors(120.,1.5)

# Tek bir buz kristali: altıgen gövde, eğik tepe.
static func crystal(b,o:Vector3,up:Vector3,r:float,high:float,col:Color):
	# Buz kendi içinden ışır; üstünde kar tutmaz. Yüzleri tek tek renklenir.
	var u=up.normalized()
	var x=u.cross(Vector3(.2,.1,1.)).normalized()
	var z=x.cross(u)
	var had=b.tag
	b.tag=Vector2(Kit.LIGHT,1.)
	for i in 6:
		var a=TAU*i/6.
		var e=TAU*(i+1)/6.
		var d=x*cos(a)+z*sin(a)
		var f=x*cos(e)+z*sin(e)
		var lit=.84+.3*clampf((d+f).normalized().dot(Vector3(-.5,.3,.8)),-.6,1.)
		var low=o-u*.8
		var mid=o+u*high*(.6+.1*(i%2))
		var mid2=o+u*high*(.6+.1*((i+1)%2))
		b.quad(low+f*r,mid2+f*r*.74,mid+d*r*.74,low+d*r,col*lit)
		b.tri(mid2+f*r*.74,o+u*high,mid+d*r*.74,col.lerp(Color.WHITE,.45)*(lit+.12))
	b.tag=had

static func spires(c,q:Rect2,high:float):
	var rng=c.rng
	var b=c.at(q.get_center())
	var n=int(q.size.x*q.size.y/18.)+3
	for i in n:
		var off=Vector2(rng.randf_range(-.4,.4),rng.randf_range(-.38,.38))
		var p=q.get_center()+off*q.size
		var k=1.-off.length()*1.3
		var tall=high*rng.randf_range(.45,.95)*maxf(.35,k)
		crystal(b,L.xyz(p),Vector3(off.x*.9,1.,off.y*.6),rng.randf_range(.7,1.5)*(.7+k*.6),tall,ICE[rng.randi()%4])
	for i in 5:
		var p=q.position+q.size*Vector2(rng.randf(),rng.randf_range(.6,1.))
		b.box(L.xyz(p,.2),Vector3(1.3,.8,1.1)*rng.randf_range(.5,1.1),ICE[i%4],Basis(Vector3(.3,1.,.2).normalized(),rng.randf()*3.))

# Buz kemeri.
static func arch(c,q:Rect2,high:float):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var n=9
	var r=q.size.x*.36
	var had=b.tag
	b.tag=Vector2(Kit.LIGHT,1.)
	for i in n:
		var a=PI*i/n
		var e=PI*(i+1)/n
		var u=o+Vector3(-cos(a)*r,sin(a)*(high-2.4),0.)
		var v=o+Vector3(-cos(e)*r,sin(e)*(high-2.4),0.)
		b.rod(u,v,lerpf(2.4,1.3,sin(a)),ICE[i%2],7,lerpf(2.4,1.3,sin(e)))
		if i>0 and i<n-1:b.box(v+Vector3.UP*1.1,Vector3(r*.42,.5,1.7),Color("f0f8fb"),Basis(Vector3.BACK,(PI*.5-e)))
	for i in 7:
		var x=rng.randf_range(-.7,.7)*r
		var y=sqrt(1.-x*x/r/r)*(high-2.4)-1.1
		b.rod(o+Vector3(x,y,.3),o+Vector3(x,y-rng.randf_range(1.,2.4),.3),.2,ICE[3],5,.02)
	b.tag=had

# Ayaklar üstünde birbirine bağlı kırmızı modüller; damında güneş panelleri.
static func station(c,q:Rect2,k:int):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=c.pad(q)
	for i in 4:
		var p=o+Vector3(-11.4+i*7.6,2.2,-1.6+1.2*sin(i*2.+k))
		var col=RED if (i+k)%3!=1 else Color("e8a02c")
		var hub=i==(k%2)+1
		for x in [-2.,2.]:
			for z in [-1.6,1.6]:
				b.rod(p+Vector3(x,-5.,z),p+Vector3(x,.2,z),.18,Color("8d959c"),6)
				b.box(p+Vector3(x,-2.3,z),Vector3(1.1,.2,1.1),Color("6b7278"))
		if hub:
			b.rod(p,p+Vector3.UP*3.2,3.5,Color("2f6fa8"),8)
			b.rod(p+Vector3.UP*3.2,p+Vector3.UP*4.4,3.5,Color("e8eef0"),8,1.6)
			for j in 8:
				var a=TAU*(j+.5)/8.
				Kit.glow(b,p+Vector3(cos(a)*3.3,2.1,sin(a)*3.3),Vector3(1.8,1.,.1),Color("ffe2ac"),Basis(Vector3.UP,PI*.5-a),.5)
		else:
			# Köşeleri kırık kutu: aerodinamik modül.
			b.box(p+Vector3.UP*1.4,Vector3(6.4,1.7,5.),col)
			for s in [-1.,1.]:
				b.quad(p+Vector3(-3.2,2.25,s*2.5),p+Vector3(-3.2,3.1,s*1.6),p+Vector3(3.2,3.1,s*1.6),p+Vector3(3.2,2.25,s*2.5),col*1.08)
				b.quad(p+Vector3(3.2,.55,s*2.5),p+Vector3(3.2,0.,s*1.8),p+Vector3(-3.2,0.,s*1.8),p+Vector3(-3.2,.55,s*2.5),col*.8)
				b.quad(p+Vector3(-3.2,.55,s*2.5),p+Vector3(-3.2,0.,s*1.8),p+Vector3(3.2,0.,s*1.8),p+Vector3(3.2,.55,s*2.5),col*.8)
			b.box(p+Vector3.UP*1.6,Vector3(6.3,3.,3.2),col*.95)
			b.box(p+Vector3.UP*3.12,Vector3(6.3,.08,3.1),Color("eef4f6"))
			for w in 4:Kit.glow(b,p+Vector3(-2.2+w*1.5,1.5,2.52),Vector3(.9,.8,.08),Color("ffe2ac"),Basis.IDENTITY,.5)
			b.box(p+Vector3(0.,.8,2.53),Vector3(6.4,.24,.06),Color("f0ece0"))
			for s in 2:
				b.box(p+Vector3(-1.5+s*3.,3.6,0.),Vector3(2.5,.1,1.8),Color("1f3f68"),Basis(Vector3.RIGHT,.4))
				for g in 3:b.box(p+Vector3(-2.2+s*3.+g*.7,3.67,0.),Vector3(.06,.06,1.8),Color("a8c4dc"),Basis(Vector3.RIGHT,.4))
		if i<3:b.rod(p+Vector3(3.,1.5,0.),o+Vector3(-11.4+(i+1)*7.6-3.,3.7,-1.6+1.2*sin((i+1)*2.+k)),1.05,Color("c3ccd2"),8)
	# Merdiven, direk, yazı, ekip.
	for i in 7:b.box(o+Vector3(-11.4,2.1-i*.3,2.2+i*.4),Vector3(1.4,.12,.4),Color("8d959c"))
	var m=o+Vector3(13.4,0.,-4.)
	Kit.lattice(b,m,m+Vector3.UP*7.,.7,RED)
	Kit.glow(b,m+Vector3.UP*7.3,Vector3(.3,.3,.3),Color("ff4632"),Basis.IDENTITY,.9)
	Kit.board(b,o+Vector3(4.,.4,5.2),["POLAR BASE "+str(k+1),Color("1d3f5b"),Color("eef4f6")],1.2)
	for i in 4:c.person(L.xyz(q.get_center()+Vector2(rng.randf_range(-9.,9.),rng.randf_range(5.6,7.))),Basis(Vector3.UP,rng.randf()*TAU))
	Resort.groomer(b,L.xyz(q.get_center()+Vector2(-4.,5.6),.05),Basis(Vector3.UP,.1))
	c.vents.append([o+Vector3(-11.4,6.,-2.),.5])
	c.light(o+Vector3(-6.,2.4,4.),Color(1.,.88,.64))
	c.light(o+Vector3(7.,2.4,4.),Color(1.,.88,.64))

# Kayaklı turuncu uçak.
static func ski(b,o:Vector3,t:Basis):
	var col=Color("e8702c")
	var white=Color("eef2f2")
	var at=func(x:float,y:float,z:float)->Vector3:return o+t*Vector3(x,y,z)
	b.rod(at.call(-1.6,1.9,0.),at.call(3.4,1.8,0.),1.05,col,10,.95)
	b.rod(at.call(3.4,1.8,0.),at.call(4.6,1.7,0.),.95,Kit.DARK,10,.4)
	b.rod(at.call(-1.6,1.9,0.),at.call(-7.4,2.4,0.),1.05,col,10,.26)
	b.box(at.call(1.9,2.7,0.),Vector3(1.6,.7,1.5),Color("22303a"),t)
	b.box(at.call(.4,3.1,0.),Vector3(2.4,.26,15.),white,t)
	for s in [-1.,1.]:
		b.box(at.call(.4,3.14,s*6.4),Vector3(2.44,.28,1.8),col,t)
		b.rod(at.call(.6,1.2,s*.8),at.call(.6,3.,s*3.6),.09,Kit.STEEL,4)
		b.rod(at.call(1.2,1.,s*.6),at.call(1.2,.3,s*1.5),.1,Kit.STEEL,4)
		b.box(at.call(1.2,.16,s*1.5),Vector3(3.,.14,.6),white,t)
		for i in 3:b.box(at.call(-1.2+i*1.,2.2,s*1.02),Vector3(.6,.5,.06),Color("22303a"),t)
	b.box(at.call(-6.9,2.6,0.),Vector3(1.4,.16,4.8),white,t)
	b.box(at.call(-7.,3.6,0.),Vector3(1.4,2.2,.18),col,t)
	b.box(at.call(4.7,1.7,0.),Vector3(.1,3.2,.26),Kit.DARK,t*Basis(Vector3.RIGHT,.6))

static func igloos(c,q:Rect2):
	var b=c.at(q.get_center())
	for i in 3:
		var r=[2.6,1.9,2.2][i]
		var o=L.xyz(q.get_center()+Vector2(-4.6+i*4.7,[-1.,1.4,-1.6][i]))
		for j in 4:
			var a=PI*.5*j/4.
			var e=PI*.5*(j+1)/4.
			for k in 10:
				var u=TAU*(k+.5*(j%2))/10.
				var v=TAU*(k+1+.5*(j%2))/10.
				b.quad(o+Vector3(cos(u)*cos(a),sin(a),sin(u)*cos(a))*r,o+Vector3(cos(u)*cos(e),sin(e),sin(u)*cos(e))*r,o+Vector3(cos(v)*cos(e),sin(e),sin(v)*cos(e))*r,o+Vector3(cos(v)*cos(a),sin(a),sin(v)*cos(a))*r,ICE[3].lerp(Color.WHITE,.5) if (k+j)%2==0 else ICE[1].lerp(Color.WHITE,.2))
		b.rod(o+Vector3(0.,.5,r*.7),o+Vector3(0.,.5,r+1.1),.95,ICE[1],8)
		b.box(o+Vector3(0.,.6,r+1.12),Vector3(1.,1.1,.06),Color("1f3040"))
		Kit.glow(b,o+Vector3(0.,.6,r+1.16),Vector3(.5,.5,.04),Color("ffc873"),Basis.IDENTITY,.5)
	c.light(L.xyz(q.get_center()+Vector2(0.,4.),1.8),Color(1.,.84,.56))

static func tents(c,q:Rect2,k:int):
	var rng=c.rng
	var b=c.at(q.get_center())
	for i in 4:
		var o=L.xyz(q.get_center()+Vector2(-5.+i*3.4,[-1.4,1.2][i%2]))
		var col=CASE[(i+k)%3]
		var y=o+Vector3.UP*2.9
		for j in 6:
			var u=o+Vector3(cos(TAU*j/6.),0.,sin(TAU*j/6.))*1.7
			var v=o+Vector3(cos(TAU*(j+1)/6.),0.,sin(TAU*(j+1)/6.))*1.7
			b.tri(v,u,y,col*(1. if j%2==0 else .88))
			b.tri(u,v,y,col*(1. if j%2==0 else .88))
		b.tri(o+Vector3(-.5,.05,1.56),o+Vector3(.5,.05,1.56),o+Vector3(0.,1.7,.7),Color("20262e"))
		b.box(o+Vector3(1.9,.3,1.4),Vector3(.9,.6,.6),CASE[(i+1)%4])
	for i in 3:c.person(L.xyz(q.get_center()+Vector2(rng.randf_range(-5.,5.),4.2)),Basis(Vector3.UP,rng.randf()*TAU))
	c.light(L.xyz(q.get_center()+Vector2(0.,2.),2.),Color(1.,.84,.56))

static func vehicles(c,q:Rect2,k:int):
	var b=c.at(q.get_center())
	Resort.groomer(b,L.xyz(q.get_center()+Vector2(-.6,-2.),.04),Basis(Vector3.UP,.2*sin(k)))
	for i in 3:
		# Kar motosikletleri.
		var o=L.xyz(q.get_center()+Vector2(-3.6+i*3.4,2.4))
		var t=Basis(Vector3.UP,-.3+.2*i)
		b.box(o+t*Vector3(-.4,.35,0.),Vector3(1.9,.5,.6),Kit.DARK,t)
		b.box(o+t*Vector3(.6,.75,0.),Vector3(1.2,.5,.8),CASE[i],t)
		b.box(o+t*Vector3(-.5,.85,0.),Vector3(1.2,.24,.44),Color("20262e"),t)
		b.box(o+t*Vector3(.5,1.15,0.),Vector3(.1,.5,.6),Color("9fd8ec"),t*Basis(Vector3.BACK,.5))
		for s in [-.5,.5]:b.box(o+t*Vector3(1.1,.1,s),Vector3(1.2,.1,.22),CASE[3],t)

# Penguen kolonisi.
static func colony(c,q:Rect2):
	var rng=c.rng
	var b=c.at(q.get_center())
	for i in 34:
		var p=q.position+q.size*Vector2(rng.randf_range(.05,.95),rng.randf_range(.05,.95))
		var o=L.xyz(p)
		var k=rng.randf_range(.7,1.1) if rng.randf()<.8 else .5
		var t=Basis(Vector3.UP,rng.randf_range(-1.,1.))
		b.rod(o,o+Vector3.UP*.8*k,.3*k,Color("20262e"),7,.24*k)
		b.box(o+t*Vector3(0.,.42,.17)*k,Vector3(.36,.62,.2)*k,Color("f3f4f0"),t)
		b.box(o+Vector3.UP*.92*k,Vector3(.34,.3,.34)*k,Color("20262e"),t)
		b.box(o+t*Vector3(0.,.9,.24)*k,Vector3(.12,.1,.2)*k,Color("e8a02c"),t)
		for s in [-1.,1.]:b.box(o+t*Vector3(s*.32,.5,0.)*k,Vector3(.08,.5,.2)*k,Color("20262e"),t*Basis(Vector3.BACK,s*.3))

# Karot sondajı.
static func rig(c,q:Rect2,room:float):
	var b=c.at(q.get_center())
	var o=c.pad(q)
	b.box(o-Vector3.UP*.8,Vector3(8.,1.9,6.4),Color("8d959c"))
	Kit.lattice(b,o+Vector3.UP*.1,o+Vector3.UP*(minf(room,11.)-.6),1.5,Color("e8a02c"))
	b.rod(o+Vector3.UP*.1,o+Vector3.UP*(minf(room,11.)-1.),.16,Kit.DARK,6)
	b.box(o+Vector3(2.6,1.3,0.),Vector3(2.,2.2,2.6),RED)
	for i in 5:b.rod(o+Vector3(-3.4,.4+.3*(i%2),-1.4+i*.6),o+Vector3(-1.6,.4+.3*(i%2),-1.4+i*.6),.16,ICE[i%4],6)
	c.light(o+Vector3(0.,3.4,3.),Color(1.,.9,.7))
