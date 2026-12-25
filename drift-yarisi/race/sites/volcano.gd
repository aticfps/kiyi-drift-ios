extends RefCounted
# Yanardağ otoyolu: tüten koniler, yamaçlarından inen lav, lav gölleri ve dereleri, bazalt
# sütunlar, buhar bacaları, jeotermal santral, seyir terası, gözlemevi.
const Kit=preload("res://world/kit.gd")
const L=preload("res://world/land.gd")
const Mountain=preload("res://race/sites/mountain.gd")
const Resort=preload("res://race/sites/resort.gd")
const Motorway=preload("res://race/sites/motorway.gd")
const ROCK:=[Color("6a5e66"),Color("544c56"),Color("7a6a6c"),Color("86604f")]
const LAVA:=[Color("ff5a1a"),Color("ff8a2a"),Color("ffc04a"),Color("e8381a")]
const PIPE:=Color("c9ced2")

static func build(c):
	var rng=c.rng
	var track=c.track
	cones(c)
	Mountain.faces(c,Color("4a4246"))
	c.lamps(34.,1.,9.)
	var m=70.
	var i=0
	while m<track.lap-60.:
		if absf(track.bend_at(m))<.004 and absf(track.heading(m).x)>.8:
			Motorway.roadside(c,m,i)
			i+=1
			m+=130.
		m+=8.
	c.beside([28.,17.],2,3.2,func(q,room,k):
		if room<7. or Resort.rise(q)>6.:return false
		plant(c,q,minf(room,14.),k)
		return true,.45,41)
	c.beside([22.,14.],2,3.,func(q,room,_k):
		if room<4.4 or Resort.rise(q)>4.6:return false
		lookout(c,q)
		return true,.8,33)
	c.beside([13.,12.],1,3.,func(q,room,_k):
		if room<9. or Resort.rise(q)>6.:return false
		dome(c,q,minf(room,12.))
		return true,.2,41)
	c.beside([18.,13.],14,2.4,func(q,room,k):
		if Resort.rise(q)>4.4:return false
		pool(c,q,k)
		return true,.15)
	c.beside([13.,10.],12,2.4,func(q,room,k):
		if room<4.:return false
		columns(c,q,minf(room,12.),k)
		return true,.6)
	c.pack([[18.,13.],[11.,9.]],2.8,4.,.5,func(q,room):
		var p=q.get_center()
		if track.beyond(p)>42.:return false
		if q.size.x>15.:
			if Resort.rise(q)>5.:return false
			pool(c,q,rng.randi()%8)
		elif room>4. and rng.randf()<.7:columns(c,q,minf(room,rng.randf_range(4.,13.)),rng.randi()%8)
		else:steam(c,q)
		return true)
	c.sponsors(190.,2.,true,2.2,1.2)

# Koniler yolun dibinde, çoğu güneyindedir: kamera tepeleri yola doğru gösterir, krater sürerken görünür.
# Yamaç geriye yattığı için yükseklik sınırı kenardan değil, kraterden ölçülür.
static func cones(c):
	var track=c.track
	c.beside([25.,23.],10,2.2,func(q,_room,k):
		var p=q.get_center()
		var r=[12.4,11.4,12.][k%3]
		if Resort.rise(q)>7. or (k%4!=3 and track.pts[track.nearest(p)].y>p.y):return false
		var high=minf(c.headroom(Rect2(p-Vector2(r,r)*.34,Vector2(r,r)*.68),40.)-1.5,[11.5,10.,12.][k%3])
		if high<8.:return false
		cone(c,p,r,high)
		return true,.3,41)

# Dağın kendisi: krateri ve yamacındaki lav ışır.
static func cone(c,best:Vector2,r:float,high:float):
	var rng=c.rng
	var o=L.xyz(best)
	var b=c.at(best)
	var rows=7
	var n=18
	var rim=r*.3
	var pts=[]
	for i in rows+1:
		var u=i/float(rows)
		var row=[]
		for j in n:
			var a=TAU*j/n
			var rad=lerpf(r,rim,pow(u,.72))*(1.+(.07*sin(j*2.7+i*1.3)+.05*sin(j*5.1))*(1.-u*.6))
			var flat=best+Vector2(cos(a),sin(a))*rad
			var y=lerpf(L.y(flat)-1.2,o.y+high,pow(u,1.25)) if i>0 else L.y(flat)-1.
			row.append(Vector3(flat.x,y+(.45*sin(j*1.9)+.35*sin(j*3.7) if i==rows else 0.),flat.y))
		pts.append(row)
	# Lav dereleri: birkaç dilim, aşağı doğru yana kayar.
	var streams={3:0,4:0,7:1,12:1,16:2}
	for i in rows:
		for j in n:
			var e=(j+1)%n
			var col=ROCK[(i*3+j)%4]*rng.randf_range(.86,1.12)
			if i>rows-3:col=col.lerp(Color("7a4438"),.4)
			b.quad(pts[i+1][j],pts[i+1][e],pts[i][e],pts[i][j],col)
	for j in streams:
		var k=j
		for i in range(rows-1,int(streams[j]),-1):
			var e=(k+1)%n
			var up=Vector3.UP*.3
			var had=b.tag
			b.tag=Vector2(Kit.LIGHT,1.)
			var a=pts[i+1][k].lerp(pts[i+1][e],.24)+up
			var z=pts[i+1][k].lerp(pts[i+1][e],.76)+up
			var kk=k if (i+j)%3!=0 else (k+1)%n
			var f=pts[i][kk].lerp(pts[i][(kk+1)%n],.24)+up
			var g=pts[i][kk].lerp(pts[i][(kk+1)%n],.76)+up
			b.quad(a,z,g,f,LAVA[(i+j)%2])
			b.quad(a.lerp(z,.32)+up*.3,a.lerp(z,.68)+up*.3,f.lerp(g,.68)+up*.3,f.lerp(g,.32)+up*.3,LAVA[2])
			b.tag=had
			k=kk
	# Krater: içi köz, çevresinde sivri kayalar, fışkıran parçalar.
	var top=o+Vector3.UP*(high-1.2)
	Kit.glow(b,top,Vector3(rim*1.5,.3,rim*1.5),LAVA[1],Basis(Vector3.UP,.3),1.)
	Kit.glow(b,top+Vector3.UP*.2,Vector3(rim*.9,.3,rim*.9),LAVA[2],Basis(Vector3.UP,.9),1.)
	for i in 12:
		var a=TAU*i/12.
		b.rod(top+Vector3(cos(a)*rim,-1.,sin(a)*rim),top+Vector3(cos(a)*rim*1.05,rng.randf_range(.6,1.5),sin(a)*rim*1.05),.9,ROCK[i%4],6,.3)
	for i in 14:
		var a=rng.randf()*TAU
		Kit.glow(b,top+Vector3(cos(a)*rng.randf()*rim,rng.randf_range(.8,4.),sin(a)*rng.randf()*rim),Vector3.ONE*rng.randf_range(.18,.46),LAVA[i%4],Basis(Vector3(.3,1.,.2).normalized(),i),1.)
	c.vents.append([top+Vector3(0.,1.4,0.),1.7])
	for i in 2:c.light(best_at(best,r,i*3.+1.5),Color(1.6,.66,.3))
	c.light(top+Vector3.UP*2.,Color(1.4,.6,.25))

static func best_at(p:Vector2,r:float,i:float)->Vector3:
	var a=TAU*i/6.
	return L.xyz(p+Vector2(cos(a),sin(a))*r*1.02,3.)

# Lav gölü: kıyısı kara kabuk, üstünde yüzen soğumuş levhalar, bir ucundan dere.
static func pool(c,q:Rect2,k:int):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=c.pad(q)-Vector3.UP*.5
	var rx=q.size.x*.44
	var rz=q.size.y*.42
	var n=16
	var had=b.tag
	for i in n:
		var a=TAU*i/n
		var e=TAU*(i+1)/n
		var f=func(w:float,s:float,y:float)->Vector3:
			var j=1.+.12*sin(w*3.+k)+.07*sin(w*5.)
			return o+Vector3(cos(w)*rx*s*j,y,sin(w)*rz*s*j)
		b.quad(f.call(a,1.14,-1.6),f.call(e,1.14,-1.6),f.call(e,1.,.55),f.call(a,1.,.55),ROCK[i%3])
		b.quad(f.call(a,1.,.55),f.call(e,1.,.55),f.call(e,.86,.2),f.call(a,.86,.2),ROCK[(i+1)%3]*1.2)
		b.tag=Vector2(Kit.LIGHT,1.)
		b.quad(f.call(a,.88,.22),f.call(e,.88,.22),f.call(e,.62,.24),f.call(a,.62,.24),LAVA[3] if i%3!=1 else LAVA[0])
		b.quad(f.call(a,.62,.24),f.call(e,.62,.24),f.call(e,.3,.25),f.call(a,.3,.25),LAVA[1] if i%4!=2 else LAVA[0])
		b.tri(f.call(a,.3,.25),f.call(e,.3,.25),o+Vector3.UP*.26,LAVA[2])
		b.tag=had
	for i in 22:
		var a=rng.randf()*TAU
		var s=sqrt(rng.randf())*.84
		b.box(o+Vector3(cos(a)*rx*s,.3,sin(a)*rz*s),Vector3(rng.randf_range(.7,2.),.16,rng.randf_range(.5,1.3)),ROCK[i%4]*.9,Basis(Vector3.UP,rng.randf()*3.))
	for i in 6:
		var a=TAU*i/6.+k
		b.rod(o+Vector3(cos(a)*rx*1.06,-.4,sin(a)*rz*1.06),o+Vector3(cos(a)*rx*1.1,rng.randf_range(.8,1.9),sin(a)*rz*1.1),rng.randf_range(.6,1.1),ROCK[i%4],6,.2)
	if k%2==0:c.vents.append([o+Vector3(0.,.6,0.),.7])
	c.light(o+Vector3(0.,2.6,rz*.6),Color(1.7,.7,.3))

# Bazalt sütunlar: altıgen, basamak basamak.
static func columns(c,q:Rect2,high:float,k:int):
	var rng=c.rng
	var b=c.at(q.get_center())
	var r=1.05
	var nx=int(q.size.x/(r*1.8))
	var nz=int(q.size.y/(r*1.6))
	for j in nz:
		for i in nx:
			var p=q.position+Vector2((i+.5+(j%2)*.5)*r*1.76,(j+.6)*r*1.55)
			if p.x>q.end.x-.4:continue
			var u=(p-q.get_center())/q.size
			var h=high*(1.-1.5*absf(u.x+.1*sin(k)))*(1.-(j/float(nz))*.72)*rng.randf_range(.72,1.)
			if h<.5:continue
			var o=L.xyz(p,-.8)
			b.rod(o,o+Vector3.UP*(h+.8),r,ROCK[(i+j*2)%4]*rng.randf_range(.92,1.14),6)
			b.rod(o+Vector3.UP*(h+.8),o+Vector3.UP*(h+.86),r*.9,Color("7a7074")*rng.randf_range(.9,1.1),6)

static func steam(c,q:Rect2):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center(),-.1)
	for i in 3:
		var r=2.6-.7*i
		b.rod(o+Vector3.UP*.12*i,o+Vector3.UP*(.12*i+.14),r,[Color("d9b04a"),Color("e8d9a0"),Color("5fb0b8")][i],11)
	for i in 8:
		var a=TAU*i/8.
		b.box(o+Vector3(cos(a)*2.9,.2,sin(a)*2.7),Vector3(1.,.7,.8)*rng.randf_range(.7,1.2),ROCK[i%4],Basis(Vector3.UP,a))
	c.vents.append([o+Vector3.UP*.6,.8])

# Jeotermal santral: soğutma kuleleri, türbin salonu, gümüş borular.
static func plant(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=c.pad(q)-Vector3.UP*.4
	b.box(o-Vector3.UP*2.,Vector3(q.size.x-1.,4.8,q.size.y-1.),Color("6d6a6c"))
	o.y+=.4
	for i in 2:
		var p=o+Vector3(-9.6+i*7.4,0.,-2.6)
		var h=high-1.4
		var rings=[[0.,3.2],[.4,2.5],[.7,2.2],[1.,2.5]]
		for r in 3:b.rod(p+Vector3.UP*h*rings[r][0],p+Vector3.UP*h*rings[r+1][0],rings[r][1],Color("d9d6cf")*(1.-.04*r),14,rings[r+1][1],false)
		b.rod(p+Vector3.UP*h*.86,p+Vector3.UP*h*.92,2.5,Color("c8402f"),14,-1.,false)
		b.rod(p+Vector3.UP*(h-.3),p+Vector3.UP*(h-.2),2.2,Kit.DARK,12)
		c.vents.append([p+Vector3.UP*h,1.6])
	b.box(o+Vector3(7.,2.2,-2.),Vector3(11.,4.4,8.),Color("4f6a78"))
	b.box(o+Vector3(7.,4.6,-2.),Vector3(11.6,.5,8.6),Color("d9d6cf"))
	for i in 5:Kit.glow(b,o+Vector3(2.8+i*2.1,2.6,2.04),Vector3(1.6,1.6,.06),Color("ffe2b0"),Basis.IDENTITY,.6)
	Kit.words(b,"GEO %d"%(k+1),o+Vector3(7.,5.6,1.6),1.1,Color("ffb84a"),Basis.IDENTITY,.9)
	for j in 3:
		var z=2.8+j*1.5
		b.rod(o+Vector3(-12.6,1.2,z),o+Vector3(12.6,1.2,z),.42,PIPE,9)
		for i in 6:b.box(o+Vector3(-11.+i*4.4,.5,z),Vector3(.3,1.2,.6),Kit.STEEL)
	for i in 3:
		b.rod(o+Vector3(-3.+i*4.,1.2,2.8),o+Vector3(-3.+i*4.,3.6,1.),.36,PIPE*.96,8)
		b.rod(o+Vector3(-8.+i*7.,1.5,4.3),o+Vector3(-8.+i*7.,2.4,4.3),.1,Color("d8432f"),5)
		b.rod(o+Vector3(-8.+i*7.,2.4,4.3),o+Vector3(-8.+i*7.,2.5,4.3),.5,Color("d8432f"),9)
	c.light(o+Vector3(0.,4.,7.),Color(1.,.9,.7))

# Seyir terası: camlı köşk, dürbünler, tur otobüsü.
static func lookout(c,q:Rect2):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=c.pad(q)-Vector3.UP*.3
	b.box(o-Vector3.UP*2.,Vector3(q.size.x-1.,4.6,q.size.y-1.),Color("7d7a7c"))
	o.y+=.3
	b.box(o+Vector3(-5.,1.6,-2.4),Vector3(8.,3.2,5.4),Color("8a5a44"))
	for i in 4:Kit.glow(b,o+Vector3(-8.+i*2.,1.6,.34),Vector3(1.6,2.2,.06),Color("ffe2b0"),Basis.IDENTITY,.5)
	b.box(o+Vector3(-5.,3.4,-2.),Vector3(9.4,.36,7.),Color("d9d2c4"))
	Kit.words(b,"CINDERPEAK VIEW",o+Vector3(-5.,4.1,1.2),.8,Color("ffb84a"),Basis.IDENTITY,.9)
	for i in 8:b.box(o+Vector3(-9.6+i*2.74,.5,5.6),Vector3(.1,1.,.1),Kit.STEEL)
	b.box(o+Vector3(0.,1.,5.6),Vector3(19.4,.1,.12),Kit.STEEL)
	for i in 3:
		var p=o+Vector3(-6.+i*3.,0.,4.8)
		b.rod(p,p+Vector3.UP*1.2,.07,Kit.DARK,5)
		b.box(p+Vector3(0.,1.35,.1),Vector3(.36,.3,.7),Color("3f7fb0"))
	# Tur otobüsü.
	var t=o+Vector3(5.4,0.,-1.6)
	for x in [-2.8,2.8]:
		for s in [-1.,1.]:b.rod(t+Vector3(x,.5,s*1.),t+Vector3(x,.5,s*1.24),.5,Kit.DARK,8)
	b.box(t+Vector3.UP*1.75,Vector3(8.8,2.5,2.4),Color("e8a82c"))
	b.box(t+Vector3.UP*2.2,Vector3(8.86,.9,2.46),Color("2c343c"))
	b.box(t+Vector3.UP*1.1,Vector3(8.84,.3,2.44),Color("d8432f"))
	for i in 3:Kit.car(b,o+Vector3(2.4+i*2.8,.02,3.),Basis(Vector3.UP,PI*.5),Kit.COATS[rng.randi()%9],rng)
	for i in 9:c.person(o+Vector3(-9.+i*1.3,0.,4.2+.4*(i%2)),Basis.IDENTITY)
	c.light(o+Vector3(0.,3.4,5.),Color(1.,.84,.6))

# Gözlemevi kubbesi ve sismograf direği.
static func dome(c,q:Rect2,high:float):
	var b=c.at(q.get_center())
	var o=c.pad(q)-Vector3.UP*.3
	b.rod(o-Vector3.UP*2.,o+Vector3.UP*3.4,4.,Color("e6e3da"),16)
	b.rod(o+Vector3.UP*3.4,o+Vector3.UP*3.8,4.3,Color("8d959c"),16)
	var had=null
	for i in 6:
		var a=PI*.5*i/5.
		var r=[cos(a)*3.9,sin(a)*3.9]
		if had!=null:b.rod(o+Vector3.UP*(3.8+had[1]),o+Vector3.UP*(3.8+r[1]),had[0],Color("d9dde0")*(1. if i%2==0 else .95),16,maxf(.05,r[0]),false)
		had=r
	b.box(o+Vector3(1.2,6.2,2.4),Vector3(1.4,4.,2.2),Kit.DARK,Basis(Vector3.RIGHT,-.7))
	b.rod(o+Vector3(1.2,5.8,2.2),o+Vector3(1.2,7.6,4.2),.5,Color("e8a82c"),9)
	for i in 5:Kit.glow(b,o+Vector3(cos(.5+i*.5)*4.,1.6,sin(.5+i*.5)*4.),Vector3(1.,1.3,.4),Color("ffe2b0"),Basis(Vector3.UP,PI*.5-(.5+i*.5)),.6)
	Kit.lattice(b,o+Vector3(-5.,-.4,1.6),o+Vector3(-5.,high-.6,1.6),.7,Color("d8432f"))
	Kit.glow(b,o+Vector3(-5.,high-.4,1.6),Vector3(.3,.3,.3),Color("ff4632"),Basis.IDENTITY,1.)
	c.light(o+Vector3(0.,3.,6.),Color(1.,.88,.64))
