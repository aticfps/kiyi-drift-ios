extends RefCounted
# Kristal madeni: yerden fışkıran dev parlak kristaller, içi mor geotlar, ahşap ağızlı tüneller,
# kule, raylı vagon halkası, eleme bandı, madenci kulübeleri.
const Kit=preload("res://world/kit.gd")
const L=preload("res://world/land.gd")
const Resort=preload("res://race/sites/resort.gd")
const Mountain=preload("res://race/sites/mountain.gd")
const Ghosttown=preload("res://race/sites/ghosttown.gd")
const Toybox=preload("res://race/sites/toybox.gd")
const GEM:=[Color("a86bff"),Color("4fd0e8"),Color("ff6fb0"),Color("6fe8a0"),Color("7a8cff")]
const ROCK:=Color("6a6472")
const WOOD:=[Color("7a5638"),Color("8f6a46"),Color("68462e")]

static func build(c):
	var rng=c.rng
	var track=c.track
	Mountain.faces(c,Color("6b6448"))
	c.beside([15.,14.],2,2.6,func(q,room,k):
		if room<11. or Resort.rise(q)>4.4:return false
		cluster(c,q.get_center(),minf(room,20.),k,1.5)
		return true,.25,61)
	c.beside([14.,12.],2,2.6,func(q,room,k):
		if room<10. or Resort.rise(q)>3.6:return false
		Ghosttown.headframe(c,q,minf(room,16.))
		return true,.6,61)
	c.beside([18.,12.],3,2.6,func(q,room,k):
		if room<7. or Resort.rise(q)>5.:return false
		adit(c,q,minf(room,10.),k)
		return true,.1,41)
	c.beside([22.,14.],2,2.6,func(q,room,k):
		if room<4. or Resort.rise(q)>3.:return false
		ring(c,q,k)
		return true,.45,41)
	c.beside([12.,11.],4,2.6,func(q,room,k):
		if room<6. or Resort.rise(q)>4.4:return false
		geode(c,q,minf(room,9.),k)
		return true,.8,31)
	c.beside([17.,9.],3,2.6,func(q,room,k):
		if room<7. or Resort.rise(q)>3.6:return false
		sorter(c,q,minf(room,9.),k)
		return true,.7,31)
	c.beside([9.,8.],7,2.4,func(q,room,k):
		if room<5. or Resort.rise(q)>3.6:return false
		hut(c,q,k)
		return true,.35)
	var n=[0]
	c.pack([[10.,9.],[6.,6.]],2.6,2.6,.13,func(q,room):
		if room<3.4 or track.beyond(q.get_center())>27. or n[0]>120 or Resort.rise(q)>5.:return false
		n[0]+=1
		if q.size.x>9. and room>6. and n[0]%4==0:geode(c,q,minf(room,8.),n[0])
		else:cluster(c,q.get_center(),minf(room,rng.randf_range(3.6,11.)),rng.randi()%5,.8 if q.size.x<9. else 1.1)
		return true)
	c.along_road(20.,1.4,func(p,out,_i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,.6):return
		var b=c.at(q)
		b.box(p+Vector3.UP*1.8,Vector3(.28,3.8,.28),WOOD[0])
		b.box(p-out*.6+Vector3.UP*3.5,Vector3(.2,.2,.2)+Vector3(absf(out.x),0.,absf(out.z))*1.4,WOOD[1])
		var e=p-out*1.2+Vector3.UP*2.9
		b.box(e+Vector3.UP*.42,Vector3(.6,.1,.6),Kit.DARK)
		Kit.glow(b,e,Vector3(.4,.6,.4),Color("ffc46a"),Basis.IDENTITY,1.)
		c.light(e,Color(1.,.72,.4))
		c.busy.append([q,.7]))
	c.along_road(8.,2.,func(p,out,i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,1.2):return
		var b=c.at(q)
		var t=Basis(Vector3.UP.cross(out),Vector3.UP,out)
		match i%5:
			0,2:
				for k in 4:gem(b,p+t*Vector3(k*.7-1.,-.1,.3*(k%2)),rng.randf_range(.7,1.9),.24,GEM[(i/2+k/2)%5],Vector3(rng.randf_range(-.3,.3),0.,rng.randf_range(-.3,.3)))
			1:cart(b,p+Vector3.UP*.1,t,i)
			3:
				Ghosttown.barrels(b,p,t,rng)
			_:
				for k in 5:b.box(p+t*Vector3(rng.randf_range(-1.2,1.2),.3,rng.randf_range(-.5,.6)),Vector3.ONE*rng.randf_range(.5,1.),ROCK*rng.randf_range(.8,1.1),Basis(Vector3(.3,1.,.2).normalized(),k))
		c.busy.append([q,1.5]))
	c.sponsors(140.,1.3)

# Altı yüzlü, ucu sivri kristal: açık ve koyu yüzleri vardır, kendi ışığıyla parlar.
static func gem(b,p:Vector3,h:float,r:float,col:Color,lean:=Vector3.ZERO):
	var up=(Vector3.UP+lean).normalized()
	var x=up.cross(Vector3.FORWARD).normalized()
	var z=x.cross(up)
	var had=b.tag
	b.tag=Vector2(Kit.LIGHT,.62)
	for i in 6:
		var a=TAU*i/6.
		var e=TAU*(i+1)/6.
		var d=(x*cos(a)+z*sin(a))*r
		var f=(x*cos(e)+z*sin(e))*r
		var tone=col*[.72,1.,1.16,.94,.66,.58][i]
		b.quad(p+f,p+d,p+d*1.08+up*h*.7,p+f*1.08+up*h*.7,tone)
		b.tri(p+f*1.08+up*h*.7,p+d*1.08+up*h*.7,p+up*h,tone.lerp(Color.WHITE,.24))
	b.tag=had

static func cluster(c,p:Vector2,high:float,k:int,wide:=1.):
	var rng=c.rng
	var b=c.at(p)
	var o=L.xyz(p,-.4)
	var col=GEM[k%5]
	gem(b,o,high,high*.13*wide,col,Vector3(.06,0.,.05))
	var n=5+int(3.*wide)
	for i in n:
		var a=TAU*i/n+k
		var d=Vector3(cos(a),0.,sin(a))
		var h=high*rng.randf_range(.28,.68)
		var q=p+Vector2(d.x,d.z)*high*.15*wide
		gem(b,L.xyz(q,-.4),h,h*.14*wide,col if i%3!=0 else GEM[(k+1)%5],d*rng.randf_range(.3,.62))
	for i in 5:
		var a=TAU*i/5.+.4
		var q=p+Vector2(cos(a),sin(a))*high*.24*wide
		b.box(L.xyz(q,.1),Vector3(1.4,.9,1.2)*rng.randf_range(.6,1.3),ROCK*rng.randf_range(.8,1.1),Basis(Vector3.UP,i))
	c.light(o+Vector3(0.,2.4,2.),Color(col.r,col.g,col.b)*1.1)

# Yarılmış geot: dışı kaya, içi kristal dolu.
static func geode(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var r=minf(high*.62,q.size.x*.42)
	var col=GEM[(k*2)%5]
	var m=o+Vector3.UP*r*.8
	# Yüzü kameraya bakan yarım küre.
	var t=Basis(Vector3.RIGHT,-.5)
	for ring in 4:
		var a=PI*.5*ring/4.
		var e=PI*.5*(ring+1)/4.
		for i in 14:
			var u=TAU*i/14.
			var w=TAU*(i+1)/14.
			var f=func(v:float,s:float,rr:float)->Vector3:return m+t*Vector3(cos(v)*cos(s)*rr,sin(v)*cos(s)*rr,-sin(s)*rr)
			b.quad(f.call(w,a,r),f.call(u,a,r),f.call(u,e,r),f.call(w,e,r),ROCK*(.86+.2*((i+ring)%3)*.5))
	for i in 14:
		var u=TAU*i/14.
		var w=TAU*(i+1)/14.
		var g=func(v:float,rr:float)->Vector3:return m+t*Vector3(cos(v)*rr,sin(v)*rr,0.)
		b.quad(g.call(u,r*.8),g.call(u,r),g.call(w,r),g.call(w,r*.8),Color("d8d0dc"))
		var had=b.tag
		b.tag=Vector2(Kit.LIGHT,.5)
		b.quad(g.call(u,r*.5),g.call(u,r*.8),g.call(w,r*.8),g.call(w,r*.5),col*(.7 if i%2==0 else .84))
		b.tri(m-t.z*.1,g.call(u,r*.5),g.call(w,r*.5),col*(.46 if i%2==0 else .54))
		b.tag=had
	for i in 9:
		var a=i*2.4
		var s=r*.62*sqrt(i/9.)
		gem(b,m+t*Vector3(cos(a)*s,sin(a)*s,-.1),r*(.62-.3*sqrt(i/9.)),r*.1,col.lerp(Color.WHITE,.15),t.z*3.+Vector3(cos(a),0.,0.)*.6)
	for i in 6:b.box(o+Vector3(-r+i*r*.4,.3,r*.5+.4*(i%2)),Vector3.ONE*(.7+.4*(i%3)),ROCK*.92,Basis(Vector3.UP,i*1.3))
	c.light(o+Vector3(0.,2.,r+2.),Color(col.r,col.g,col.b))

# Kayadaki ahşap ağızlı tünel; içeriden ışık gelir, ray dışarı uzar.
static func adit(c,q:Rect2,high:float,k:int):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var w=q.size.x*.5-1.
	for i in 24:
		var x=rng.randf_range(-1.,1.)
		var h=high*(1.-.55*absf(x))*rng.randf_range(.5,1.)
		b.box(o+Vector3(x*w*.86,h*.4,-q.size.y*.2+rng.randf_range(-2.4,1.2)*(1. if absf(x)>.36 else .5)-.8),Vector3(rng.randf_range(3.,4.6),h,rng.randf_range(3.,4.6)),ROCK*rng.randf_range(.76,1.06),Basis(Vector3(rng.randf_range(-.1,.1),1.,0.).normalized(),rng.randf()*TAU))
	var f=o+Vector3(0.,0.,2.4)
	var col=GEM[k%5]
	b.box(f+Vector3(0.,2.,-1.2),Vector3(5.,4.4,2.6),ROCK*.8)
	b.box(f+Vector3(0.,1.7,.12),Vector3(3.6,3.4,.1),Color("17131f"))
	Kit.glow(b,f+Vector3(0.,1.3,.2),Vector3(2.2,2.4,.06),col*.5,Basis.IDENTITY,.6)
	for i in 5:gem(b,f+Vector3(-1.4+i*.7,.1,.24),.7+.5*(i%3),.2,col,Vector3(.1*(i-2),0.,.3))
	for s in [-1.,1.]:
		b.box(f+Vector3(s*2.,1.8,.4),Vector3(.5,3.8,.6),WOOD[0])
		b.box(f+Vector3(s*1.5,3.3,.4),Vector3(.3,1.5,.4),WOOD[2],Basis(Vector3.BACK,s*.8))
		Kit.glow(b,f+Vector3(s*2.6,3.,.8),Vector3(.4,.54,.4),Color("ffc46a"),Basis.IDENTITY,1.)
	b.box(f+Vector3(0.,3.9,.4),Vector3(5.4,.6,.7),WOOD[1])
	Kit.words(b,["GEMHOLLOW","SHAFT 7","KEEP OUT"][k%3],f+Vector3(0.,4.8,.5),.8,Color("f0dfc0"))
	b.box(f+Vector3(0.,4.8,.4),Vector3(6.4,1.2,.12),WOOD[2])
	for s in [-.6,.6]:b.box(f+Vector3(s,.14,2.4),Vector3(.12,.12,4.2),Color("7c848a"))
	for i in 6:b.box(f+Vector3(0.,.05,.6+i*.7),Vector3(1.9,.1,.3),WOOD[2])
	cart(b,f+Vector3(0.,.2,2.8),Basis(Vector3.UP,PI*.5),k)
	c.light(f+Vector3(0.,2.8,2.6),Color(1.,.8,.62))

# Kristal yüklü maden vagonu.
static func cart(b,p:Vector3,t:Basis,k:int):
	for x in [-.6,.6]:
		for z in [-.55,.55]:b.rod(p+t*Vector3(x,.26,z-.06),p+t*Vector3(x,.26,z+.06),.26,Kit.DARK,8)
	b.box(p+t*Vector3(0.,.8,0.),Vector3(2.,.8,1.2),Color("5b4a44"),t)
	b.box(p+t*Vector3(0.,1.18,0.),Vector3(2.16,.12,1.36),Color("8a5a3a"),t)
	for i in 5:gem(b,p+t*Vector3(-.7+i*.35,1.,.2*(i%2)-.1),.7+.3*(i%3),.18,GEM[(k+i/2)%5],Vector3(.2*(i-2),0.,.1))

# Oval ray üstünde vagon dizisi, ortada kristal öbeği.
static func ring(c,q:Rect2,k:int):
	var p=q.get_center()
	var b=c.at(p)
	var rx=q.size.x*.5-2.
	var rz=q.size.y*.5-2.
	var spot=func(a:float)->Vector3:return L.xyz(p+Vector2(cos(a)*rx,sin(a)*rz),.16)
	for i in 40:
		var a=TAU*i/40.
		var e=TAU*(i+1)/40.
		var u:Vector3=spot.call(a)
		var v:Vector3=spot.call(e)
		var way=(v-u).normalized()
		var n=Vector3(way.z,0.,-way.x)
		for s in [-.55,.55]:b.rod(u+n*s,v+n*s,.08,Color("8b9298"),4,-1.,false)
		b.box(u-Vector3.UP*.08,Vector3(1.9,.12,.4),WOOD[i%3],Basis(n,Vector3.UP,way))
	for i in 5:
		var a=1.5-i*.28
		var u:Vector3=spot.call(a)
		var w:Vector3=spot.call(a+.05)-u
		w=Vector3(w.x,0.,w.z).normalized()
		cart(b,u,Basis(w,Vector3.UP,w.cross(Vector3.UP)),k+i)
	cluster(c,p,5.6,k+2,1.2)

# Eleme bandı: eğik bant, kovalar, altında yığınlar.
static func sorter(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var w=q.size.x*.5-1.
	var h=high-2.
	b.box(o+Vector3(-w+2.2,h*.5,-1.),Vector3(4.2,h,4.6),WOOD[1])
	for i in int(h/1.1):b.box(o+Vector3(-w+2.2,.6+i*1.1,1.34),Vector3(4.2,.1,.08),WOOD[2])
	for s in [-1.,1.]:b.box(o+Vector3(-w+2.2+s*1.3,h+.6,-1.),Vector3(3.2,.2,5.4),Color("7c4a3a"),Basis(Vector3.BACK,-s*.6))
	Kit.glow(b,o+Vector3(-w+2.2,h*.6,1.4),Vector3(1.4,1.2,.08),Color("ffcf7a"),Basis.IDENTITY,.8)
	var from=o+Vector3(-w+4.,h*.86,.2)
	var to=o+Vector3(w-.6,1.2,.6)
	var way=(to-from).normalized()
	var t=Basis(way,Vector3.BACK.cross(way).normalized(),Vector3.BACK)
	b.box((from+to)*.5,Vector3(from.distance_to(to),.24,1.4),Color("3a3436"),t)
	for s in [-.8,.8]:b.box((from+to)*.5+Vector3(0.,.2,s),Vector3(from.distance_to(to),.4,.12),WOOD[0],t)
	for i in 4:
		var m=from.lerp(to,.15+i*.25)
		b.box(Vector3(m.x,(m.y+o.y)*.5,m.z-.7),Vector3(.24,m.y-o.y,.24),WOOD[2])
		b.box(Vector3(m.x,(m.y+o.y)*.5,m.z+.7),Vector3(.24,m.y-o.y,.24),WOOD[2])
	for i in 9:gem(b,from.lerp(to,.08+i*.1)+Vector3(0.,.1,.3*(i%2)-.15),.9,.22,GEM[(k+i)%5],Vector3(.3,0.,.2))
	for i in 3:
		for j in 6:gem(b,o+Vector3(w-3.4+i*1.6+.4*cos(j),-.1,2.6+.4*sin(j)),.6+.3*(j%3),.24,GEM[i%5],Vector3(cos(j),0.,sin(j))*.4)
	c.light(o+Vector3(0.,3.4,3.),Color(1.,.76,.5))

static func hut(c,q:Rect2,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	Kit.hut(b,o,Basis.IDENTITY,Vector3(q.size.x-2.4,3.,q.size.y-3.),WOOD[k%3]*1.1,[Color("6a5a66"),Color("5a4a40"),Color("7a4a3a")][k%3],c.rng)
	for i in 3:gem(b,o+Vector3(q.size.x*.36,0.,2.6)+Vector3(.4*i,0.,.3*(i%2)),1.+.5*(i%2),.24,GEM[(k+i)%5],Vector3(.2*(i-1),0.,.1))
	for i in 3:b.rod(o+Vector3(-q.size.x*.36,.24+.4*(i/2),2.6+.5*(i%2)),o+Vector3(-q.size.x*.36+1.6,.24+.4*(i/2),2.6+.5*(i%2)),.22,WOOD[(k+i)%3],6)
	c.light(o+Vector3(0.,2.6,q.size.y*.5),Color(1.,.76,.46))
	c.vents.append([o+Vector3(1.4,4.8,-1.),.35])
