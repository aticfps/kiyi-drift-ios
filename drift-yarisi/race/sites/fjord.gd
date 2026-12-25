extends RefCounted
# Kuzey fiyordu: denize inen kazıklı kızıl kulübeler, balık kurutma askıları, çatısı otlu evler,
# direkli kilise, kayıkhaneler, balıkçı tekneleri, yamaçtan dökülen çağlayanlar.
const Kit=preload("res://world/kit.gd")
const L=preload("res://world/land.gd")
const Mountain=preload("res://race/sites/mountain.gd")
const Resort=preload("res://race/sites/resort.gd")
const Alpine=preload("res://race/sites/alpine.gd")
const Wharf=preload("res://race/sites/wharf.gd")
const RED:=Color("a8382c")
const HOMES:=[Color("a8382c"),Color("a8382c"),Color("d9a23a"),Color("e8e2d2"),Color("a8382c"),Color("3f6a7a")]
const TRIM:=Color("f0ebe0")
const PLANK:=Color("8f7a62")
const TURF:=[Color("6f8a48"),Color("7d9450"),Color("5f7d42")]
const ROOF:=[Color("4a4f58"),Color("5b4a42"),Color("3d434c")]

static func build(c):
	var rng=c.rng
	var track=c.track
	huts(c)
	Mountain.faces(c,Color("71864e"))
	c.beside([14.,13.],1,2.8,func(q,room,_k):
		if room<11. or Resort.rise(q)>3.4 or track.shore(q.get_center())<26.:return false
		stave(c,q,minf(room,16.))
		return true,.5,61)
	c.beside([16.,10.],8,2.4,func(q,room,_k):
		if room<4.6 or Resort.rise(q)>3.6 or track.shore(q.get_center())<16.:return false
		racks(c,q)
		return true,.35)
	var home=func(q,room,k):
		if room<5.4 or Resort.rise(q)>3.8 or track.shore(q.get_center())<16.:return false
		house(c,q,minf(room,rng.randf_range(5.6,7.6)),k)
		return true
	c.beside([10.,9.],24,2.4,home,.1)
	c.beside([12.,8.],7,2.4,func(q,room,k):
		if room<4. or Resort.rise(q)>3. or track.shore(q.get_center())<14.:return false
		if k%2==0:boatyard(c,q,k)
		else:nets(c,q)
		return true,.8)
	var n=[0]
	c.pack([[10.,9.],[16.,10.]],3.2,2.6,.1,func(q,room):
		if track.beyond(q.get_center())>26. or n[0]>46:return false
		if q.size.x>12.:
			if room<4.6 or Resort.rise(q)>3.6 or track.shore(q.get_center())<16.:return false
			racks(c,q)
		elif not home.call(q,room,rng.randi()%6):return false
		n[0]+=1
		return true)
	falls(c)
	# Kıyı kum değil kayalıktır.
	for i in 170:
		var p=Vector2(rng.randf_range(track.box.position.x-34.,track.box.end.x+34.),c.data.sea+rng.randf_range(-1.,1.)*rng.randf_range(1.,11.)+2.)
		if track.beyond(p)<2.6 or not c.empty(p,1.):continue
		var s=rng.randf_range(.8,2.8)
		var b=c.at(p)
		for k in 3:b.box(L.xyz(p,s*.16)+Vector3(rng.randf_range(-1.,1.)*s,0.,rng.randf_range(-.8,.8)*s),Vector3(1.3,.9,1.1)*s*rng.randf_range(.5,1.),Color("6f7478")*rng.randf_range(.82,1.12),Basis(Vector3(rng.randf_range(-.3,.3),1.,rng.randf_range(-.3,.3)).normalized(),rng.randf()*TAU))
	c.lamps(31.,1.2,5.2,Color(1.,.84,.58))
	c.along_road(11.,2.1,func(p,out,i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,1.4) or track.shore(q)<9.:return
		var b=c.at(q)
		var t=Basis(Vector3.UP.cross(out),Vector3.UP,out)
		match i%4:
			0:Wharf.crates(b,p,t,rng)
			1:
				for k in 5:b.rod(p+t*Vector3((k%3)*.7-.7,.3+.5*int(k/3.),.1),p+t*Vector3((k%3)*.7-.7,.3+.5*int(k/3.),.6),.3,[Color("e8743a"),TRIM,Color("d8b23a")][k%3],8)
			2:
				b.rod(p,p+Vector3.UP*1.1,.1,PLANK,5)
				b.box(p+Vector3.UP*1.3,Vector3(.7,.5,.5),RED,t)
			_:
				for r in 3:
					for k in 4-r:b.rod(p+t*Vector3(-1.1,.22+r*.4,(k-1.5+r*.5)*.44),p+t*Vector3(1.1,.22+r*.4,(k-1.5+r*.5)*.44),.21,PLANK*rng.randf_range(.86,1.1),6)
		c.busy.append([q,1.4]))
	c.sponsors(130.,1.3)

# Pencereli ahşap ev; k'ye göre damı ot ya da arduvaz.
static func cabin(b,o:Vector3,s:Vector3,rise:float,wall:Color,roof:Color,rng):
	b.box(o+Vector3.UP*s.y*.5,s,wall)
	for i in int(s.x/.62):b.box(o+Vector3(-s.x*.5+.31+i*.62,s.y*.5,s.z*.5+.02),Vector3(.08,s.y,.05),wall*.86)
	Alpine.gable(b,o,s,rise,wall*.95,roof,.5)
	for e in [-1.,1.]:b.box(o+Vector3(e*s.x*.5,s.y*.5,s.z*.5+.02),Vector3(.22,s.y,.16),TRIM)
	b.box(o+Vector3(0.,.98,s.z*.5+.05),Vector3(1.,1.96,.08),TRIM*.96)
	b.box(o+Vector3(0.,.94,s.z*.5+.1),Vector3(.74,1.8,.06),Color("37505a"))
	for x in [-.32,.32]:
		b.box(o+Vector3(x*s.x,s.y*.56,s.z*.5+.05),Vector3(1.24,1.2,.08),TRIM)
		Kit.glow(b,o+Vector3(x*s.x,s.y*.56,s.z*.5+.1),Vector3(.94,.9,.06),Color("ffd69a"),Basis.IDENTITY,.35)
		b.box(o+Vector3(x*s.x,s.y*.56,s.z*.5+.14),Vector3(.08,.9,.04),TRIM)
	Kit.glow(b,o+Vector3(0.,s.y+rise*.36,s.z*.5+.06),Vector3(.7,.7,.08),Color("ffd69a"),Basis.IDENTITY,.35)

static func house(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=c.pad(q)-Vector3.UP*.1
	var w=q.size.x-2.8
	var d=q.size.y-3.
	var rise=w*.4
	b.box(o-Vector3.UP*1.1,Vector3(w+.4,2.8,d+.4),Color("7f7d7a"))
	var turf=k%4==1
	cabin(b,o+Vector3.UP*.25,Vector3(w,high-rise-.6,d),rise,HOMES[k%6],TURF[k%3] if turf else ROOF[k%3],c.rng)
	if turf:
		for i in 16:b.box(o+Vector3(c.rng.randf_range(-.4,.4)*w,0.,c.rng.randf_range(-.4,.4)*d)+Vector3.UP*(high+.05-rise*.4),Vector3(.2,.3,.2),TURF[i%3]*1.15,Basis(Vector3.UP,i))
	b.box(o+Vector3(w*.24,high-rise*.3,-d*.2),Vector3(.7,1.8,.7),Color("8d5a4a"))
	c.vents.append([o+Vector3(w*.24,high+.8,-d*.2),.5])

# Kıyıda kazıkların üstünde kulübeler, önlerinde iskele ve tekneler.
static func huts(c):
	var rng=c.rng
	var track=c.track
	var sea:float=c.data.sea
	var x=track.box.position.x-30.
	var i=0
	while x<track.box.end.x+30.:
		var p=Vector2(x,sea-3.2+1.2*sin(i*2.1))
		x+=rng.randf_range(10.5,14.)
		i+=1
		if track.beyond(p+Vector2(0.,5.))<1.4 or track.beyond(p)<3.:continue
		var b=c.at(p)
		var o=Vector3(p.x,1.5,p.y)
		b.box(o-Vector3.UP*.12,Vector3(8.4,.26,8.8),PLANK)
		for k in 9:b.box(o+Vector3(-4.+k,.03,0.),Vector3(.06,.02,8.8),PLANK*.8)
		for e in [-3.8,0.,3.8]:
			for z in [-4.,0.,4.]:b.rod(o+Vector3(e,-3.4,z),o+Vector3(e,-.1,z),.2,Color("5f4c3e"),6)
		cabin(b,o+Vector3(0.,0.,-1.),Vector3(6.2,2.9,5.),2.1,HOMES[(i*5+i/3)%6],ROOF[i%3],rng)
		b.box(o+Vector3(0.,-.1,6.6),Vector3(1.8,.2,5.),PLANK*1.05)
		if i%3==0:
			for k in 4:b.box(o+Vector3(-3.+k*.5,.9,3.4),Vector3(.08,1.5,.5),Color("c9d2d4"),Basis(Vector3.BACK,.2))
		else:Wharf.crates(b,o+Vector3(2.8,0.,3.),Basis.IDENTITY,rng)
		c.light(o+Vector3(0.,2.4,3.6),Color(1.,.82,.54))
		c.busy.append([p,6.])
		var node=Node3D.new()
		node.position=Vector3(p.x+6.4,-.5,p.y-7.5-(i%2)*4.)
		node.rotation.y=rng.randf_range(-.5,.5)+(0. if i%2==0 else PI)
		c.add_child(node)
		var w=c.batch()
		if i%2==0:Wharf.trawler(w,[RED,Color("2f5f86"),TRIM,Color("3f7a5c")][i%4],rng,i%3)
		else:longboat(w,rng)
		w.put(node,c.objects)
		c.waves.append([node,rng.randf()*TAU,.05,-.5])

# Ejder başlı eski tekne.
static func longboat(b,rng):
	var wood=Color("7a5638")
	var had=null
	for i in 13:
		var u=i/12.*2.-1.
		var w=1.5*sqrt(maxf(0.,1.-u*u*.96))
		var y=.7+1.5*pow(absf(u),4.)
		var row=[Vector3(u*6.,y,w),Vector3(u*6.,-.4,w*.5),Vector3(u*6.,y,-w),Vector3(u*6.,-.4,-w*.5)]
		if had!=null:
			for s in [0,2]:b.quad(had[s+1],row[s+1],row[s],had[s],wood*(1. if i%2==0 else .9))
			b.quad(had[0]-Vector3.UP*.4,row[0]-Vector3.UP*.4,row[2]-Vector3.UP*.4,had[2]-Vector3.UP*.4,wood*1.25)
		if i>2 and i<10:
			for s in [0,2]:b.rod(row[s]+Vector3(0.,-.1,0.),row[s]+Vector3(0.,-.1,.12 if s==0 else -.12),.42,[RED,TRIM,Color("d9a23a")][i%3],9)
		had=row
	for s in [-1.,1.]:
		b.rod(Vector3(s*5.9,2.1,0.),Vector3(s*6.8,3.5,0.),.2,wood,6,.14)
		b.box(Vector3(s*7.1,3.6,0.),Vector3(.8,.34,.3),Color("d9a23a"))
	b.rod(Vector3(0.,.4,0.),Vector3(0.,6.4,0.),.12,wood,6)
	b.rod(Vector3(0.,5.8,-2.6),Vector3(0.,5.8,2.6),.09,wood,5)
	for k in 6:b.quad(Vector3(.1,5.8,-2.4+k*.8),Vector3(.1,5.8,-1.6+k*.8),Vector3(.7,2.4,-1.6+k*.8),Vector3(.7,2.4,-2.4+k*.8),RED if k%2==0 else TRIM)

# Balık kurutma askısı: üçgen ayaklar, sırıklarda sıra sıra balık.
static func racks(c,q:Rect2):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center(),-.1)
	var w=q.size.x-2.
	for i in 5:
		var x=-w*.5+w*i/4.
		for s in [-1.,1.]:b.rod(o+Vector3(x,-.6,s*2.9),o+Vector3(x,4.2,-s*.2),.1,PLANK,5)
		b.rod(o+Vector3(x,1.9,-1.5),o+Vector3(x,1.9,1.5),.08,PLANK,4)
	for r in [[4.1,0.],[3.,-.85],[3.,.85],[1.9,-1.6],[1.9,1.6]]:
		b.rod(o+Vector3(-w*.5-.3,r[0],r[1]),o+Vector3(w*.5+.3,r[0],r[1]),.07,PLANK*1.1,4)
		for k in int(w/.55):
			if rng.randf()<.12:continue
			var p=o+Vector3(-w*.5+.3+k*.55,r[0]-.42,r[1])
			b.box(p,Vector3(.2,.74,.12),Color("d8cdb4")*rng.randf_range(.84,1.06),Basis(Vector3.UP,rng.randf_range(-.6,.6)))
	Wharf.crates(b,o+Vector3(w*.3,0.,q.size.y*.5-1.2),Basis.IDENTITY,rng)

static func boatyard(c,q:Rect2,k:int):
	var b=c.at(q.get_center())
	var o=c.pad(q)-Vector3.UP*.1
	b.box(o+Vector3(-2.8,1.6,-1.),Vector3(5.6,3.2,5.),RED*.9)
	Alpine.gable(b,o+Vector3(-2.8,0.,-1.),Vector3(5.6,3.2,5.),2.,RED*.84,ROOF[k%3],.4)
	b.box(o+Vector3(-2.8,1.4,1.53),Vector3(3.8,2.8,.06),Color("2c2a2a"))
	for z in [-.7,.7]:b.rod(o+Vector3(-4.,.14,2.+z),o+Vector3(5.6,.14,2.+z),.09,PLANK,4)
	var from=b.verts.size()
	longboat(b,c.rng)
	b.place(from,Vector3.ZERO,Basis.from_scale(Vector3.ONE*.62),o+Vector3(1.8,.7,2.))

static func nets(c,q:Rect2):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	for i in 4:
		var x=-4.5+i*3.
		b.rod(o+Vector3(x,-.4,0.),o+Vector3(x,2.4,0.),.09,PLANK,5)
		if i<3:
			for k in 5:
				var u=x+k*.6
				b.quad(o+Vector3(u,2.3-.3*sin(PI*k/5.),0.),o+Vector3(u+.6,2.3-.3*sin(PI*(k+1)/5.),0.),o+Vector3(u+.6,.5,.7),o+Vector3(u,.5,.7),[Color("3f7a7a"),Color("c98a3c"),Color("3f7a7a")][i]*(1. if k%2==0 else .88))
			for k in 4:b.rod(o+Vector3(x+.4+k*.7,.4,.8),o+Vector3(x+.4+k*.7,.4,1.),.2,Color("e8743a"),7)

# Direkli kilise: kat kat dik çatılar, ejder uçlu mahyalar.
static func stave(c,q:Rect2,high:float):
	var b=c.at(q.get_center())
	var o=c.pad(q)-Vector3.UP*.1
	var wood=Color("5a3d2a")
	b.box(o-Vector3.UP*1.,Vector3(12.,2.4,11.),Color("7f7d7a"))
	var y=.2
	var h=high-.6
	for r in 4:
		var w=[9.6,6.6,4.2,2.2][r]
		var d=[8.2,6.,4.2,2.2][r]
		var wall=h*[.13,.12,.1,.09][r]
		var rise=h*[.17,.15,.12,.12][r]
		b.box(o+Vector3.UP*(y+wall*.5),Vector3(w,wall,d),wood*(1.+.06*r))
		Alpine.gable(b,o+Vector3.UP*y,Vector3(w,wall,d),rise,wood,Color("3d322c")*(1.+.05*r),.5)
		for e in [-1.,1.]:
			var p=o+Vector3(0.,y+wall+rise+.1,e*(d*.5+.5))
			b.box(p+Vector3(0.,.4,e*.2),Vector3(.18,.9,.7),Color("c9973c"),Basis(Vector3.RIGHT,-e*.6))
		for i in int(w/.9):b.box(o+Vector3(-w*.5+.45+i*.9,y+wall*.5,d*.5+.03),Vector3(.12,wall,.1),wood*1.4)
		y+=wall+rise*.72
	b.rod(o+Vector3.UP*y,o+Vector3.UP*high,.5,Color("3d322c"),6,.04)
	Kit.glow(b,o+Vector3(0.,1.1,4.2),Vector3(1.3,1.9,.1),Color("ffc673"),Basis.IDENTITY,.4)
	for i in 7:
		var p=L.xyz(q.position+Vector2(1.6+i*1.8,q.size.y-.8))
		b.box(p+Vector3.UP*.5,Vector3(.6,1.1,.2),Color("9a9892"))

# Kaya duvardan dökülen çağlayan.
static func falls(c):
	var track=c.track
	var n=0
	var m:float=track.first+30.
	while m<track.last and n<7:
		for s in [-1.,1.]:
			var off=track.wall_at(m)
			var up=L.y(track.place(m,s*(off+9.)))-L.y(track.place(m,s*off))
			var t=c.spot(m,s*(off+1.9))
			if up<3. or track.on_deck(m,6.) or t.basis.z.z*s>-.3:continue
			var out=t.basis.z*s
			var b=c.at(Vector2(t.origin.x,t.origin.z))
			for k in 5:
				for r in 4:
					var x=(k-2)*.62
					var a=t.origin+t.basis.x*x+out*(2.6-r*.55)+Vector3.UP*up*(1.05-r*.25)
					var e=t.origin+t.basis.x*x*1.08+out*(2.05-r*.55)+Vector3.UP*up*(.8-r*.25)
					b.quad(a-t.basis.x*.32,a+t.basis.x*.32,e+t.basis.x*.34,e-t.basis.x*.34,[Color("d9eef2"),Color("b8dbe4"),Color("eaf6f8")][(k+r)%3])
			for k in 9:b.box(t.origin+t.basis.x*(k-4)*.5+Vector3.UP*.2-out*.1*(k%2),Vector3(.6,.5,.6),Color("eaf6f8"),Basis(Vector3.UP,k))
			n+=1
			m+=70.
			break
		m+=5.
