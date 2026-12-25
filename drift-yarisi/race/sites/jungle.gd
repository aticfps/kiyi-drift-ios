extends RefCounted
# Cangıl: sarmaşık bürümüş basamaklı tapınaklar, taş başlar, çağlayanlar, dev gövdeli ağaçlar,
# ip köprüler, keşif kampı, kocaman yapraklar, papağanlar.
const Kit=preload("res://world/kit.gd")
const L=preload("res://world/land.gd")
const Island=preload("res://race/sites/island.gd")
const Resort=preload("res://race/sites/resort.gd")
const Mountain=preload("res://race/sites/mountain.gd")
const Flora=preload("res://world/flora.gd")
const STONE:=[Color("8f8d78"),Color("7f8069"),Color("9c967f")]
const MOSS:=Color("5f7a3c")
const LEAF:=[Color("4f8a3a"),Color("5f9a44"),Color("3f7a3a"),Color("76a24a")]
const WOOD:=Color("7d5b3f")

static func build(c):
	var rng=c.rng
	Mountain.faces(c,Color("5f7040"))
	c.beside([25.,20.],2,2.8,func(q,room,k):
		if room<11. or Resort.rise(q)>7.:return false
		temple(c,q,minf(room,19.),k)
		return true,.4,41)
	c.beside([16.,10.],4,2.6,func(q,room,k):
		if room<6.4:return false
		falls(c,q,minf(room,13.),k)
		return true,.15,25)
	c.beside([9.,8.],5,2.4,func(q,room,k):
		if room<5. or Resort.rise(q)>4.:return false
		head(c,q,k)
		return true,.75)
	c.beside([15.,11.],3,2.6,func(q,room,k):
		if room<4. or Resort.rise(q)>3.6:return false
		camp(c,q,k)
		return true,.9,25)
	c.beside([13.,8.],7,2.4,func(q,room,k):
		if room<4. or Resort.rise(q)>5.:return false
		ruin(c,q,minf(room,6.),k)
		return true,.55)
	giants(c)
	Island.palms(c,.3)
	leaves(c)
	# Taş mangallar ve bayraklı kazıklar.
	c.along_road(14.,1.6,func(p,out,i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,.6) or c.track.on_deck(i*14.,8.):return
		var b=c.at(q)
		if i%2==0:
			b.box(p+Vector3.UP*.6,Vector3(.8,1.4,.8),STONE[0],Basis(Vector3.UP,i))
			b.box(p+Vector3.UP*1.36,Vector3(1.1,.24,1.1),STONE[2],Basis(Vector3.UP,i))
			for k in 2:Kit.glow(b,p+Vector3.UP*(1.6+.2*k),Vector3(.44-.14*k,.5,.44-.14*k),[Color("ff7a2a"),Color("ffd070")][k],Basis(Vector3.UP,k*.8),.85)
			c.light(p+Vector3.UP*2.4-out,Color(1.,.66,.34))
		else:
			b.rod(p,p+Vector3(.1,2.4,0.),.09,WOOD,5)
			b.box(p+Vector3(.1,2.1,.1),Vector3(.7,.8,.16),[Color("c8543a"),Color("d9a63c"),Color("2f8f8a")][i%3])
			for s in [-1.,1.]:b.box(p+Vector3(.1+s*.18,2.24,.2),Vector3(.14,.14,.06),Color("f3efe4"))
			b.box(p+Vector3(.1,1.9,.2),Vector3(.4,.12,.06),Color("f3efe4"))
		c.busy.append([q,.8]))
	c.sponsors(170.)
	for i in 14:
		# Papağanlar yol kıyısındaki dallara konmuş gibi alçakta uçar.
		var p=c.track.place(rng.randf()*c.track.length,(c.track.wall+4.+rng.randf()*6.)*(1. if i%2==0 else -1.))
		if c.track.beyond(p)<2.:continue
		var o=L.xyz(p,rng.randf_range(2.5,3.6))
		var b=c.at(p)
		var col=[Color("d8432f"),Color("2f76b8"),Color("e8b03a")][i%3]
		b.box(o,Vector3(.5,.18,.18),col)
		b.box(o+Vector3(-.5,0.,0.),Vector3(.6,.06,.14),Color("2f76b8"))
		for s in [-1.,1.]:b.quad(o+Vector3(.15,.05,s*.05),o+Vector3(-.2,.05,s*.05),o+Vector3(-.35,.4,s*.75),o+Vector3(.05,.4,s*.7),col*.92)

# Sarmaşık: duvardan sarkan yeşil şeritler.
static func vines(b,a:Vector3,c:Vector3,drop:float,n:int,rng):
	for i in n:
		var p=a.lerp(c,rng.randf())
		var long_=drop*rng.randf_range(.4,1.)
		var w=rng.randf_range(.24,.6)
		b.quad(p+Vector3(-w,0.,0.),p+Vector3(w,0.,0.),p+Vector3(w*.5,-long_,.06),p+Vector3(-w*.4,-long_*.9,.06),LEAF[rng.randi()%4])

# Basamaklı tapınak: ortada dik merdiven, tepede sunak odası, basamaklarda yosun.
static func temple(c,q:Rect2,high:float,k:int):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=c.pad(q)-Vector3.UP*.4
	var rows=5
	var h=(high-4.6)/rows
	var w=q.size.x-3.
	var d=q.size.y-3.
	b.box(o-Vector3.UP*2.,Vector3(w+1.,4.4,d+1.),STONE[1]*.9)
	for i in rows:
		var u=i/float(rows)
		var sx=w*(1.-u*.72)
		var sz=d*(1.-u*.72)
		b.box(o+Vector3.UP*(i+.5)*h,Vector3(sx,h,sz),STONE[i%3])
		b.box(o+Vector3.UP*((i+1)*h-.12),Vector3(sx+.4,.26,sz+.4),STONE[2]*1.06)
		# Taş dizileri ve yosun.
		var n=int(sx/2.6)
		for j in n:
			var x=-sx*.5+sx*(j+.5)/n
			if absf(x)<2.3:continue
			b.box(o+Vector3(x,(i+.45)*h,sz*.5+.03),Vector3(1.2,h*.44,.1),STONE[(j+i)%3]*.82)
			if rng.randf()<.5:b.box(o+Vector3(x+.6,(i+1)*h+.04,sz*.5-rng.randf()*.8),Vector3(rng.randf_range(1.,2.2),.12,rng.randf_range(.6,1.2)),MOSS*rng.randf_range(.9,1.2))
		vines(b,o+Vector3(-sx*.5,(i+1)*h,sz*.5+.24),o+Vector3(-2.4,(i+1)*h,sz*.5+.24),h*1.2,3,rng)
		vines(b,o+Vector3(2.4,(i+1)*h,sz*.5+.24),o+Vector3(sx*.5,(i+1)*h,sz*.5+.24),h*1.2,3,rng)
	var steps=rows*4
	var top=rows*h
	for i in steps:
		var u=(i+.5)/steps
		b.box(o+Vector3(0.,top*u,lerpf(d*.5+1.,d*.5*.28+.8,u)),Vector3(3.6,top/steps+.12,d*.36/steps*1.9),STONE[2]*(1.05 if i%2==0 else .96))
	for s in [-1.,1.]:b.quad(o+Vector3(s*2.1,.6,d*.5+1.4),o+Vector3(s*2.1,top+.5,d*.14+1.),o+Vector3(s*2.1+s*.5,top+.5,d*.14+1.),o+Vector3(s*2.1+s*.5,.6,d*.5+1.4),STONE[1])
	var t=o+Vector3.UP*top
	b.box(t+Vector3.UP*1.4,Vector3(6.4,2.8,4.6),STONE[0]*1.04)
	for i in 3:b.box(t+Vector3(-1.9+1.9*i,1.1,2.32),Vector3(1.1,2.,.1),Kit.DARK)
	Kit.glow(b,t+Vector3(0.,1.,2.4),Vector3(.7,1.5,.06),Color("ff9a3f"),Basis.IDENTITY,.7)
	b.box(t+Vector3.UP*3.,Vector3(7.2,.5,5.4),STONE[2]*1.06)
	b.box(t+Vector3(0.,3.9,-.6),Vector3(5.,1.5,.8),STONE[1])
	for i in 4:b.box(t+Vector3(-1.8+1.2*i,3.9,-.16),Vector3(.7,.9,.1),[Color("c8543a"),Color("2f8f8a")][i%2])
	vines(b,t+Vector3(-3.5,3.,2.75),t+Vector3(3.5,3.,2.75),1.8,5,rng)
	for s in [-1.,1.]:serpent(b,o+Vector3(s*2.9,0.,d*.5+2.),k)
	c.light(t+Vector3(0.,1.4,5.),Color(1.,.64,.34))

static func serpent(b,o:Vector3,_k:int):
	b.box(o+Vector3.UP*.5,Vector3(1.,1.2,1.4),STONE[1])
	b.box(o+Vector3(0.,1.3,.3),Vector3(.9,.7,1.5),STONE[2]*1.06)
	b.box(o+Vector3(0.,1.05,1.1),Vector3(.8,.2,.6),Color("c8543a"))
	for s in [-1.,1.]:b.box(o+Vector3(s*.47,1.5,.5),Vector3(.08,.24,.3),Color("e8d9a0"))

# Dev taş baş; yarısı otların içinde.
static func head(c,q:Rect2,k:int):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center(),-.6)
	var t=Basis(Vector3.UP,[-.3,.25,0.][k%3])*Basis(Vector3.BACK,[.1,-.08,0.][k%3])
	var col=STONE[k%3]
	b.box(o+t*Vector3(0.,2.,0.),Vector3(3.6,4.4,3.2),col,t)
	b.box(o+t*Vector3(0.,4.4,0.),Vector3(4.,.9,3.6),col*1.08,t)
	b.box(o+t*Vector3(0.,5.,0.),Vector3(3.,.6,2.8),col*.92,t)
	b.box(o+t*Vector3(0.,2.5,1.8),Vector3(.9,1.5,.7),col*1.05,t)
	for s in [-1.,1.]:
		b.box(o+t*Vector3(s*.95,3.3,1.62),Vector3(1.1,.3,.24),col*1.1,t)
		b.box(o+t*Vector3(s*.95,2.8,1.6),Vector3(.8,.5,.12),Kit.DARK,t)
		b.box(o+t*Vector3(s*2.,2.4,0.),Vector3(.5,1.7,1.),col*.9,t)
		b.rod(o+t*Vector3(s*2.1,1.4,.1),o+t*Vector3(s*2.1,1.,.1),.36,Color("2f8f8a"),7)
	b.box(o+t*Vector3(0.,1.3,1.66),Vector3(1.9,.5,.3),col*1.08,t)
	b.box(o+t*Vector3(0.,1.3,1.84),Vector3(1.6,.12,.06),Kit.DARK,t)
	vines(b,o+Vector3(-2.,4.9,1.9),o+Vector3(2.,4.9,1.9),2.4,5,rng)
	b.box(o+t*Vector3(-.8,5.36,.2),Vector3(1.6,.16,1.6),MOSS,t)

# Kayadan dökülen su ve gölcüğü.
static func falls(c,q:Rect2,high:float,_k:int):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center(),-.2)
	for i in 11:
		var x=-7.+i*1.4
		var h=high*(.62+.36*cos((x)/7.*1.1))*rng.randf_range(.82,1.)
		b.box(o+Vector3(x,h*.5-1.,-2.2+rng.randf_range(-.4,.4)),Vector3(rng.randf_range(1.6,2.4),h+2.,rng.randf_range(2.4,3.4)),Color("77705f")*rng.randf_range(.8,1.06),Basis(Vector3.UP,rng.randf_range(-.24,.24)))
		b.box(o+Vector3(x,h+.02,-2.2),Vector3(2.2,.3,3.),MOSS*rng.randf_range(.9,1.25),Basis(Vector3.UP,rng.randf_range(-.24,.24)))
		if absf(x)>2.4:vines(b,o+Vector3(x-.8,h,-.5),o+Vector3(x+.8,h,-.5),h*.6,2,rng)
	var top=high*.84
	var had=b.tag
	b.tag=Vector2(Kit.LIGHT,.75)
	for i in 9:
		var x=-1.6+i*.4
		var drop=top*rng.randf_range(.94,1.)
		b.quad(o+Vector3(x-.21,drop,-.5),o+Vector3(x+.21,drop,-.5),o+Vector3(x+.26,.2,.5),o+Vector3(x-.26,.2,.5),[Color("cfe8f2"),Color("9fcfe6"),Color("e9f6fa")][i%3])
	for i in 10:b.box(o+Vector3(rng.randf_range(-2.2,2.2),.3,rng.randf_range(.3,1.4)),Vector3(.7,.4,.5),Color("e9f6fa"),Basis(Vector3.UP,rng.randf()*3.))
	b.tag=had
	b.rod(o+Vector3(0.,-.4,2.4),o+Vector3(0.,.12,2.4),3.6,Color("7f7a68"),14)
	b.rod(o+Vector3(0.,.1,2.4),o+Vector3(0.,.18,2.4),3.1,Color("4f9aa8"),14)
	for i in 8:
		var a=TAU*i/8.
		b.box(o+Vector3(cos(a)*3.5,.2,2.4+sin(a)*3.2),Vector3(1.1,.7,.9),Color("77705f")*rng.randf_range(.8,1.1),Basis(Vector3.UP,a))
	c.vents.append([o+Vector3(0.,.6,1.4),.35])

# Yıkık duvar ve sütunlar.
static func ruin(c,q:Rect2,high:float,k:int):
	var rng=c.rng
	var b=c.at(q.get_center())
	for i in 5:
		var p=q.position+Vector2(1.6+i*2.4,2.6)
		var o=L.xyz(p,-.5)
		var h=high*[.9,.5,1.,.3,.7][(i+k)%5]
		b.box(o+Vector3.UP*h*.5,Vector3(1.2,h,1.2),STONE[i%3])
		b.box(o+Vector3.UP*h,Vector3(1.6,.4,1.6),STONE[2]*1.06)
		vines(b,o+Vector3(-.7,h,.82),o+Vector3(.7,h,.82),h*.7,2,rng)
		if i<4 and (i+k)%5 in [0,2]:b.box(L.xyz(p+Vector2(1.2,0.),high*.9-.2),Vector3(3.6,.5,1.3),STONE[1])
	for i in 6:b.box(L.xyz(q.position+q.size*Vector2(rng.randf_range(.1,.9),rng.randf_range(.55,.9)),.2),Vector3(1.4,.8,1.)*rng.randf_range(.6,1.2),STONE[i%3]*rng.randf_range(.85,1.05),Basis(Vector3(.2,1.,.1).normalized(),rng.randf()*3.))

# Keşif kampı: çadırlar, sandıklar, harita masası, arazi arabası.
static func camp(c,q:Rect2,k:int):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=c.pad(q)-Vector3.UP*.1
	b.box(o-Vector3.UP*1.4,Vector3(q.size.x-1.,2.9,q.size.y-1.),Color("7a6748"))
	o.y+=.05
	for s in [-1.,1.]:
		var p=o+Vector3(s*4.,0.,-2.2)
		var col=[Color("b8a06a"),Color("7f8a5a")][int(s+1.)/2]
		for z in [-1.,1.]:b.quad(p+Vector3(-2.2,0.,z*1.8),p+Vector3(-2.2,2.4,0.),p+Vector3(2.2,2.4,0.),p+Vector3(2.2,0.,z*1.8),col*(1. if z>0. else .86))
		b.tri(p+Vector3(2.2,0.,1.8),p+Vector3(2.2,2.4,0.),p+Vector3(2.2,0.,-1.8),col*.8)
		b.box(p+Vector3(0.,.8,1.24),Vector3(.9,1.5,.1),Kit.DARK,Basis(Vector3.RIGHT,-.64))
	Kit.tent(b,o+Vector3(.4,0.,2.),Basis.IDENTITY,Vector3(4.,2.1,3.),Color("d8cba0"))
	b.box(o+Vector3(.4,.9,2.),Vector3(2.4,.12,1.4),WOOD)
	b.box(o+Vector3(.4,.98,2.),Vector3(1.6,.04,.9),Color("efe4c0"))
	for i in 7:b.box(o+Vector3(4.6+(i%3)*.95,.45+.8*int(i/3.),2.6),Vector3(.86,.76,.86),WOOD*rng.randf_range(.86,1.16),Basis(Vector3.UP,rng.randf_range(-.2,.2)))
	Kit.car(b,o+Vector3(-4.6,.1,2.6),Basis(Vector3.UP,.3+k),Color("7d8a4f"),rng)
	for i in 5:b.rod(o+Vector3(-.8+.3*cos(i*1.26),.1,-.2+.3*sin(i*1.26)),o+Vector3(-.8,.6,-.2),.08,WOOD,5)
	Kit.glow(b,o+Vector3(-.8,.5,-.2),Vector3(.36,.6,.36),Color("ff9a3f"),Basis(Vector3.UP,.7),.9)
	c.light(o+Vector3(0.,2.,1.),Color(1.,.74,.44))

# Dev ağaç: payanda köklü kalın gövde, asılı sarmaşıklar, kat kat geniş taç.
static func giant(b,rng):
	var bark=Color("8a7a62")
	b.tag=Vector2(5.,.2)
	for i in 7:
		var a=TAU*i/7.+.2
		var d=Vector3(cos(a),0.,sin(a))
		b.quad(d*2.6-Vector3.UP*.6,d*.7+Vector3.UP*3.4,d*.7+d.cross(Vector3.UP)*.35,d*2.4+d.cross(Vector3.UP)*.3-Vector3.UP*.6,bark*(1. if i%2==0 else .84))
	b.rod(Vector3.UP*-.6,Vector3.UP*5.,1.15,bark,9,.8,false)
	b.rod(Vector3.UP*5.,Vector3.UP*9.,.8,bark*.96,8,.5,false)
	for i in 5:
		var a=TAU*i/5.
		b.rod(Vector3.UP*(6.6+i*.4),Vector3(cos(a)*3.,8.6+i*.3,sin(a)*3.),.3,bark*.9,5,.12,false)
	b.tag=Vector2.ZERO
	for i in 6:
		var a=TAU*i/6.+.5
		var p=Vector3(cos(a)*2.7,8.4+(i%2)*.7,sin(a)*2.7)
		b.quad(p,p+Vector3(.3,0.,.1),p+Vector3(.2,-3.4-(i%3),.1),p+Vector3(.05,-3.2-(i%3),0.),LEAF[i%4]*.9)
	Flora.crown(b,rng,Vector3(0.,10.2,0.),Vector3(3.6,1.6,3.6),LEAF[0],46)
	for i in 4:
		var a=TAU*i/4.+.3
		Flora.crown(b,rng,Vector3(cos(a)*2.9,9.+.3*(i%2),sin(a)*2.9),Vector3(2.1,1.,2.1),LEAF[i],22)

static func giants(c):
	var rng=c.rng
	var track=c.track
	var kinds=[]
	for i in 3:kinds.append([c.mesh_of(giant,i+811),[],true])
	for i in 900:
		var p=track.box.position-Vector2(26.,26.)+Vector2(rng.randf(),rng.randf())*(track.box.size+Vector2(52.,52.))
		if track.beyond(p)<4. or not c.empty(p,3.) or track.bank(p)<6. or not c.apart("giant",p,17.) or not c.clear_of(p,12.):continue
		kinds[i%3][1].append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU)*Basis.from_scale(Vector3.ONE*rng.randf_range(.86,1.1)),L.xyz(p,-.2)))
		c.busy.append([p,2.6])
	c.plant(kinds)

# Dizin dizin büyük yapraklar: muz, fil kulağı, kırmızı çiçekler.
static func plant_(b,rng):
	var n=8
	for i in n:
		var a=TAU*i/n+rng.randf_range(-.2,.2)
		var d=Vector3(cos(a),0.,sin(a))
		var e=d.cross(Vector3.UP)
		var long_=rng.randf_range(1.,1.6)
		var col=LEAF[rng.randi()%4]*rng.randf_range(.9,1.15)
		var mid=d*long_*.55+Vector3.UP*rng.randf_range(.8,1.3)
		var tip=d*long_*1.2+Vector3.UP*rng.randf_range(.3,.7)
		b.quad(Vector3.ZERO,mid+e*.34,tip,mid,col)
		b.quad(Vector3.ZERO,mid,tip,mid-e*.34,col*.84)
	if rng.randf()<.5:
		for i in 3:b.rod(Vector3(i*.14-.14,.2,0.),Vector3(i*.3-.3,1.5+.2*i,.1),.05,Color("c8543a"),4,.14)

static func leaves(c):
	var rng=c.rng
	var track=c.track
	var kinds=[]
	for i in 4:kinds.append([c.mesh_of(plant_,i+830),[],false])
	var m=track.first
	while m<track.last:
		for s in [-1.,1.]:
			if rng.randf()<.3 or track.on_deck(m,3.):continue
			var p=track.place(m,s*(track.wall_at(m)+rng.randf_range(1.6,7.)))
			if track.beyond(p)<1.4 or not c.empty(p,.5) or track.bank(p)<3.:continue
			kinds[rng.randi()%4][1].append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU)*Basis.from_scale(Vector3.ONE*rng.randf_range(.8,1.4)),L.xyz(p)))
		m+=2.6
	c.plant(kinds)
