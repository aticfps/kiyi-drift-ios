extends RefCounted
# Taş ocağı: ekskavatörler, dev kamyonlar, kırma tesisi ve bantlar, taş yığınları, kesme bloklar.
const Kit=preload("res://world/kit.gd")
const L=preload("res://world/land.gd")
const Flora=preload("res://world/flora.gd")
const Mountain=preload("res://race/sites/mountain.gd")
const AMBER:=Color("dba02c")
const GREY:=[Color("8f8c86"),Color("7d7a76"),Color("a39f96"),Color("6f6d6b")]

static func build(c):
	var rng=c.rng
	var track=c.track
	Mountain.faces(c,Color("9a958b"))
	c.beside([28.,17.],3,3.,func(q,room,_k):
		if room<8. or rise(q)>5.:return false
		crusher(c,q,minf(room,14.))
		return true,.4)
	c.beside([13.,8.],12,2.6,func(q,room,k):
		if room<5.2 or rise(q)>2.:return false
		if k%2==0:digger(c,L.xyz(q.get_center()),Basis(Vector3.UP,rng.randf_range(-.6,.6)+(PI if k%4==0 else 0.)))
		else:hauler(c,L.xyz(q.get_center()),Basis(Vector3.UP,rng.randf_range(-.3,.3)+(PI if k%4==1 else 0.)))
		return true)
	c.beside([10.,6.],4,2.6,func(q,room,_k):
		if room<4. or rise(q)>1.8:return false
		office(c,q)
		return true,.8)
	c.beside([4.,4.],7,2.2,func(q,room,_k):
		if room<8.:return false
		var p=q.get_center()
		var to=track.pts[maxi(0,track.nearest(p))]-p
		c.light(Kit.mast(c.at(p),L.xyz(p,-.2),Vector3(to.x,0.,to.y),minf(room,12.)))
		return true,.2)
	var heap=func(q,room,k):
		if room<2.6 or rise(q)>3.:return false
		if k%3==2:blocks(c,q,room)
		else:pile(c,q,minf(room,q.size.x*.4))
		return true
	c.beside([9.,9.],22,2.4,heap,.3)
	var n=[0]
	c.pack([[12.,12.],[9.,9.],[7.,7.]],2.8,1.6,.2,func(q,room):
		if track.beyond(q.get_center())>40.:return false
		n[0]+=1
		return heap.call(q,room,n[0]))
	c.lamps(48.,1.4,6.4)
	# Yol kenarına yuvarlanmış kayalar.
	for i in 420:
		var p=track.box.position-Vector2(30.,30.)+Vector2(rng.randf()*(track.box.size.x+60.),rng.randf()*(track.box.size.y+60.))
		if track.beyond(p)<1.4 or track.beyond(p)>30. or not c.empty(p,.8):continue
		var r=rng.randf_range(.3,1.1)
		Flora.rock(c.at(p),rng,L.xyz(p,-.1),r,.7,0 if rng.randf()<.6 else 2)
	c.sponsors(150.,1.4)

static func rise(q:Rect2)->float:
	var low=1e9
	var high=-1e9
	for o in [q.position,q.end,q.get_center(),Vector2(q.end.x,q.position.y),Vector2(q.position.x,q.end.y)]:
		low=minf(low,L.y(o))
		high=maxf(high,L.y(o))
	return high-low

static func tracks_(b,o:Vector3,t:Basis,long_:float,wide:float):
	for s in [-1.,1.]:
		b.box(o+t*Vector3(0.,.5,s*wide),Vector3(long_,.7,.8),Color("33353a"),t)
		for e in [-1.,1.]:b.rod(o+t*Vector3(e*long_*.5,.5,s*wide-.4),o+t*Vector3(e*long_*.5,.5,s*wide+.4),.5,Color("33353a"),9)
		for i in 7:b.box(o+t*Vector3((i-3)*long_*.15,.88,s*wide),Vector3(.12,.08,.84),Color("55575c"),t)

static func digger(c,o:Vector3,t:Basis):
	var b=c.at(Vector2(o.x,o.z))
	tracks_(b,o,t,4.4,1.5)
	b.rod(o+Vector3.UP*.9,o+Vector3.UP*1.2,1.3,Kit.DARK,10)
	b.box(o+t*Vector3(-.6,2.,0.),Vector3(4.2,1.6,3.),AMBER,t)
	b.box(o+t*Vector3(-2.4,2.,0.),Vector3(.9,1.8,3.1),Kit.DARK,t)
	b.box(o+t*Vector3(.9,2.9,-.9),Vector3(1.5,1.7,1.3),AMBER*1.05,t)
	b.box(o+t*Vector3(1.,3.1,-.9),Vector3(1.6,1.,1.36),Color("22303a"),t)
	# Bom, kol ve kepçe.
	var a=o+t*Vector3(1.2,2.4,.4)
	var e=o+t*Vector3(4.,5.2,.4)
	var z=o+t*Vector3(6.2,2.6,.4)
	for k in [[a,e,.36],[e,z,.28]]:b.rod(k[0],k[1],k[2],AMBER,5)
	b.rod(o+t*Vector3(1.8,2.2,.4),a.lerp(e,.55),.11,Color("c9ccce"),6)
	b.rod(a.lerp(e,.7)+Vector3.UP*.4,e.lerp(z,.3)+Vector3.UP*.3,.1,Color("c9ccce"),6)
	b.box(z+t*Vector3(-.2,-.7,0.),Vector3(1.4,1.3,1.6),Color("4a4c50"),t*Basis(Vector3.BACK,.4))
	for k in 4:b.box(z+t*Vector3(-.8,-1.4,-.6+k*.4),Vector3(.4,.16,.16),Color("b9bdbf"),t)

static func hauler(c,o:Vector3,t:Basis):
	var b=c.at(Vector2(o.x,o.z))
	for x in [2.4,-1.9]:
		for s in [-1.,1.]:
			b.rod(o+t*Vector3(x,1.1,s*1.3),o+t*Vector3(x,1.1,s*2.2),1.1,Color("26272b"),12)
			b.rod(o+t*Vector3(x,1.1,s*2.2),o+t*Vector3(x,1.1,s*2.26),.5,AMBER,8)
	b.box(o+t*Vector3(.2,1.6,0.),Vector3(7.4,.6,2.2),Kit.DARK,t)
	b.box(o+t*Vector3(3.,2.4,0.),Vector3(2.2,1.4,3.6),AMBER,t)
	b.box(o+t*Vector3(2.7,3.7,-.8),Vector3(1.6,1.3,1.6),AMBER*1.05,t)
	b.box(o+t*Vector3(2.8,3.8,-.8),Vector3(1.66,.7,1.5),Color("22303a"),t)
	for s in [-1.,1.]:Kit.glow(b,o+t*Vector3(4.12,2.1,s*1.3),Vector3(.08,.3,.5),Color("fff0c8"),t,.7)
	# Kasa: arkası açık, öne siper.
	var bed=t*Basis(Vector3.BACK,.08)
	b.box(o+t*Vector3(-1.2,2.5,0.),Vector3(5.2,.3,3.8),AMBER*.95,bed)
	for s in [-1.,1.]:b.box(o+t*Vector3(-1.2,3.3,s*1.9),Vector3(5.2,1.5,.24),AMBER,bed)
	b.box(o+t*Vector3(1.5,3.7,0.),Vector3(.3,2.,3.9),AMBER,bed)
	b.box(o+t*Vector3(2.4,4.7,0.),Vector3(2.2,.2,3.9),AMBER*.95,bed)
	for i in 9:b.box(o+t*Vector3(-2.8+(i%3)*1.4,3.5+.35*(i%2),-1.+int(i/3.)),Vector3(1.2,1.,1.1),GREY[i%4],Basis(Vector3(.3,1.,.2).normalized(),i*1.1))

# Kırma tesisi: huni, kırıcı, elek kulesi, üç bant ve uçlarında koni yığınlar.
static func crusher(c,q:Rect2,high:float):
	var o=c.pad(q)-Vector3.UP*.3
	var b=c.batch()
	var steel=Color("7f868c")
	var tower=o+Vector3(-2.,0.,-1.)
	for x in [-1.,1.]:
		for z in [-1.,1.]:b.rod(tower+Vector3(x*2.6,-2.,z*2.6),tower+Vector3(x*2.6,high*.62,z*2.6),.2,steel,6)
	for y in [.3,.62]:b.box(tower+Vector3.UP*high*y,Vector3(6.4,.24,6.4),steel*.9)
	b.box(tower+Vector3.UP*(high*.46),Vector3(4.6,high*.28,4.6),Color("4f6f86"))
	b.box(tower+Vector3.UP*(high*.72),Vector3(5.6,high*.2,5.),Color("b9b2a0"))
	for i in 6:b.box(tower+Vector3(-2.4+i*.96,high*.72,2.54),Vector3(.12,high*.2,.08),Color("9a9384"))
	b.box(tower+Vector3.UP*(high*.84),Vector3(6.2,.3,5.6),Color("6a5a4a"))
	Kit.glow(b,tower+Vector3(0.,high*.72,2.6),Vector3(1.6,.7,.06),Color("ffd58a"),Basis.IDENTITY,.4)
	var h=o+Vector3(q.size.x*.5-6.,0.,1.)
	b.rod(h+Vector3.UP*2.6,h+Vector3.UP*4.6,1.1,AMBER,4,3.4)
	for x in [-1.,1.]:
		for z in [-1.,1.]:b.rod(h+Vector3(x*1.6,-2.,z*1.6),h+Vector3(x*1.6,3.2,z*1.6),.18,steel,5)
	for i in 6:b.box(h+Vector3(sin(i*2.)*1.5,4.6,cos(i*2.)*1.5),Vector3(1.1,.8,1.),GREY[i%4],Basis(Vector3.UP,i))
	belt(b,h+Vector3(-1.,2.2,0.),tower+Vector3(2.6,high*.7,0.),steel)
	c.vents.append([tower+Vector3(0.,high*.5,3.),.6])
	for k in 2:
		var tip=o+Vector3(-q.size.x*.5+5.,high*.42-k,(k*2-1)*q.size.y*.28)
		belt(b,tower+Vector3(-2.,high*.3,(k*2-1)*1.4),tip,steel)
		b.rod(Vector3(tip.x,o.y-.4,tip.z),Vector3(tip.x,tip.y-.8,tip.z),4.4,GREY[k*2],12,.2)
		c.vents.append([tip-Vector3.UP*.4,.35])
	b.put(c,c.objects)
	c.light(tower+Vector3(0.,4.,6.),Color(1.,.86,.6))

static func belt(b,a:Vector3,z:Vector3,col:Color):
	var d=z-a
	var x=d.normalized()
	var s=x.cross(Vector3.UP).normalized()
	var t=Basis(x,s.cross(x),s)
	b.box((a+z)*.5,Vector3(d.length(),.2,1.2),Color("2b2c30"),t)
	for e in [-1.,1.]:b.box((a+z)*.5+s*e*.7,Vector3(d.length(),.5,.12),col,t)
	var n=int(d.length()/1.4)
	for i in n:
		b.box(a.lerp(z,(i+.5)/n)+Vector3.UP*.28,Vector3(.9,.4,.7),GREY[i%4],Basis(Vector3.UP,i))
		if i%4==2:
			var p=a.lerp(z,(i+.5)/n)
			for e in [-1.,1.]:b.rod(Vector3(p.x,p.y-6.,p.z)+s*e*1.1,p+s*e*.6,.1,col*.86,5)

static func pile(c,q:Rect2,high:float):
	var rng=c.rng
	var p=q.get_center()
	var b=c.at(p)
	var o=L.xyz(p,-.5)
	var col=GREY[rng.randi()%4]
	var r=q.size.x*.46
	var had=b.tag
	b.tag=Vector2(3.,rng.randf())
	var n=11
	var rim=[]
	for i in n:rim.append(Vector3(cos(TAU*i/n)*r*rng.randf_range(.84,1.06),0.,sin(TAU*i/n)*r*rng.randf_range(.84,1.06)))
	for i in n:
		var a=rim[i]
		var z=rim[(i+1)%n]
		var ma=a*.5+Vector3.UP*high*.62
		var mz=z*.5+Vector3.UP*high*.62
		b.quad(o+a,o+ma,o+mz,o+z,col*(.94+.1*(i%2)))
		b.tri(o+ma,o+Vector3.UP*(high+.4),o+mz,col*(1.02+.06*(i%2)))
	b.tag=had

# Kesilmiş bloklar: üst üste, delik izleriyle.
static func blocks(c,q:Rect2,room:float):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center(),-.2)
	for i in 5:
		var up=i>=3
		if up and room<3.6:break
		var s=Vector3(rng.randf_range(2.,2.6),1.4,rng.randf_range(1.6,2.))
		var p=o+Vector3(((i%3)-1.)*2.6 if not up else (i-3.5)*2.4,.7+(1.4 if up else 0.),(i%2)*.9-.4 if not up else 0.)
		var t=Basis(Vector3.UP,rng.randf_range(-.08,.08))
		var col=Color("c4beb0")*rng.randf_range(.88,1.04)
		b.box(p,s,col,t)
		for k in 5:b.box(p+t*Vector3((k-2)*s.x*.2,0.,s.z*.5+.01),Vector3(.09,1.2,.04),col*.78,t)

static func office(c,q:Rect2):
	var b=c.at(q.get_center())
	var o=c.pad(q)
	b.box(o-Vector3.UP*.7,Vector3(10.,1.5,6.),Color("8b867c"))
	for i in 2:
		var p=o+Vector3(0.,1.45+2.7*i,-.4) if i==0 else o+Vector3(0.,1.45,-.4)
		if i==1:break
		b.box(p,Vector3(8.,2.6,2.8),Color("d8d2c0"))
		for k in 9:b.box(p+Vector3(-3.6+k*.9,0.,1.42),Vector3(.1,2.5,.05),Color("bdb6a4"))
		b.box(p+Vector3(0.,1.36,0.),Vector3(8.4,.16,3.2),AMBER)
		for x in [-2.4,2.4]:Kit.glow(b,p+Vector3(x,.2,1.44),Vector3(1.5,.9,.06),Color("ffd58a"),Basis.IDENTITY,.3)
		b.box(p+Vector3(0.,-.3,1.44),Vector3(1.,2.,.08),Color("4f6f86"))
	b.box(o+Vector3(3.6,1.4,2.4),Vector3(1.8,1.2,.1),AMBER)
	b.box(o+Vector3(3.6,1.4,2.46),Vector3(1.4,.2,.04),Kit.DARK)
	b.rod(o+Vector3(3.6,0.,2.36),o+Vector3(3.6,1.,2.36),.07,Kit.DARK,5)
