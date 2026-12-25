extends RefCounted
# Orman: tomrukçu kampı, hızarhane, çadırlar ve kamp ateşleri, yangın gözetleme kuleleri.
const Kit=preload("res://world/kit.gd")
const L=preload("res://world/land.gd")
const BARK:=[Color("7d5b3f"),Color("8a6846"),Color("6a4d33"),Color("946f4b")]
const CLOTH:=[Color("d98a2c"),Color("2f7f8a"),Color("b8412f"),Color("8a9a3f"),Color("c9b27a")]

static func build(c):
	var rng=c.rng
	var track=c.track
	var saw=[-1]
	c.pack([[30.,17.]],3.6,3.,.5,func(q,room):
		if saw[0]>=2:return null
		if room<6.5 or track.beyond(q.get_center())>19. or rise(q)>2.6 or not c.share("saw",q.get_center(),3,150.):return false
		saw[0]+=1
		mill(c,q)
		return true)
	var left=[10]
	c.pack([[16.,13.]],3.4,3.,.4,func(q,room):
		var p=q.get_center()
		if left[0]<=0:return null
		if room<2.8 or track.beyond(p)>17. or rise(q)>1.8 or not c.share("camp",p,10,50.):return false
		left[0]-=1
		pitch(c,q)
		return true)
	var towers=[5]
	c.pack([[7.,7.]],3.,3.,.2,func(q,room):
		var p=q.get_center()
		if towers[0]<=0:return null
		if room<11. or track.beyond(p)>14. or rise(q)>1.6 or not c.share("tower",p,5,90.):return false
		towers[0]-=1
		lookout(c,L.xyz(p))
		return true)
	left[0]=13
	c.pack([[9.,7.]],3.6,3.,.3,func(q,room):
		var p=q.get_center()
		if left[0]<=0:return null
		if room<6.5 or track.beyond(p)>20. or rise(q)>2.2 or not c.share("hut",p,13,36.):return false
		left[0]-=1
		var b=c.at(p)
		var o=c.pad(q)
		b.box(o-Vector3.UP*.9,Vector3(8.4,2.,6.4),Color("77736a"))
		Kit.hut(b,o+Vector3.UP*.1,Basis.IDENTITY,Vector3(7.2,2.8,5.2),BARK[left[0]%4],[Color("4d5a45"),Color("5a4638"),Color("4f5a60")][left[0]%3],rng)
		for k in 6:b.rod(o+Vector3(4.4,.35+.5*int(k/3.),-1.5+(k%3)*.55),o+Vector3(5.6,.35+.5*int(k/3.),-1.5+(k%3)*.55),.24,BARK[k%4],6)
		c.vents.append([o+Vector3(-1.8,5.6,-.8),.5])
		return true)
	# Yol kenarında istiflenmiş tomruklar ve kesilmiş kütükler.
	c.along_road(38.,3.6,func(p,out,i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,3.6) or not c.clear_of(q,2.4):return
		stack(c.at(q),p,Basis(Vector3.UP.cross(out),Vector3.UP,out),rng,4 if i%2==0 else 3)
		c.busy.append([q,3.8]))
	for i in 160:
		var p=track.box.position+Vector2(rng.randf()*track.box.size.x,rng.randf()*track.box.size.y)
		if track.beyond(p)<1.6 or not c.empty(p,.8):continue
		var o=L.xyz(p,-.1)
		var b=c.at(p)
		var r=rng.randf_range(.3,.55)
		b.rod(o,o+Vector3.UP*rng.randf_range(.45,.8),r*1.1,BARK[i%4],8,r)
		b.rod(o+Vector3.UP*.8,o+Vector3.UP*.82,r*.8,Color("d9b782"),8)
		c.busy.append([p,.8])
	c.sponsors(150.)

static func rise(q:Rect2)->float:
	var low=1e9
	var high=-1e9
	for o in [q.position,q.end,Vector2(q.end.x,q.position.y),Vector2(q.position.x,q.end.y),q.get_center()]:
		low=minf(low,L.y(o))
		high=maxf(high,L.y(o))
	return high-low

static func stack(b,p:Vector3,turn:Basis,rng,rows:int):
	for r in rows:
		for k in rows+1-r:
			var z=(k-(rows-r)*.5)*.74
			var o=p+turn*Vector3(rng.randf_range(-.25,.25),.36+r*.62,z)
			b.rod(o-turn.x*3.2,o+turn.x*3.2,.37,BARK[rng.randi()%4]*rng.randf_range(.9,1.08),8)
			for s in [-1.,1.]:b.rod(o+turn.x*s*3.2,o+turn.x*s*3.23,.28,Color("d9b782"),8)
	for s in [-1.,1.]:b.rod(p+turn*Vector3(s*2.,-.2,rows*.42+.5),p+turn*Vector3(s*2.,1.5,rows*.42+.6),.09,BARK[2],5)

# Hızarhane: yanları açık uzun sundurma, bant, talaş yığını, kereste istifleri, yükleyici.
static func mill(c,q:Rect2):
	var rng=c.rng
	var o=c.pad(q)
	var b=c.at(q.get_center())
	b.box(o-Vector3.UP*.9,Vector3(30.,2.,17.),Color("8b7a5c"))
	o+=Vector3.UP*.1
	var h=o+Vector3(-6.,0.,-4.)
	for x in 5:
		for z in [-1.,1.]:b.box(h+Vector3(-7.+x*3.5,1.9,z*3.),Vector3(.3,3.8,.3),BARK[2])
	for z in [-1.,1.]:b.quad(h+Vector3(-8.,3.7,z*3.9),h+Vector3(-8.,5.8,0.),h+Vector3(8.,5.8,0.),h+Vector3(8.,3.7,z*3.9),Color("8a4a38")*(1. if z>0. else .86))
	for x in 8:b.box(h+Vector3(-7.+x*2.,4.86,1.95),Vector3(.12,.1,4.3),Color("6d382b"),Basis(Vector3.RIGHT,.49))
	b.box(h+Vector3(0.,.8,1.6),Vector3(13.,.3,1.6),Color("6b7278"))
	b.rod(h+Vector3(-5.5,1.35,1.6),h+Vector3(2.,1.35,1.6),.42,BARK[1],8)
	b.rod(h+Vector3(3.,1.2,1.55),h+Vector3(3.,1.2,1.65),1.,Color("c9cdd0"),14)
	# Talaş konisi ve bandı.
	b.rod(o+Vector3(11.,0.,-4.),o+Vector3(11.,2.8,-4.),3.2,Color("d8b06a"),11,.25)
	b.box(o+Vector3(6.4,2.6,-4.),Vector3(8.4,.18,.8),Color("59626b"),Basis(Vector3.BACK,.24))
	# Kereste istifleri.
	for i in 3:
		var p=o+Vector3(-11.+i*5.2,0.,4.6)
		for r in 5:b.box(p+Vector3(0.,.2+r*.36,0.),Vector3(4.2,.28,2.2-.1*(r%2)),Color("d9b06c") if r%2==0 else Color("c79a56"))
	stack(b,o+Vector3(7.5,0.,4.8),Basis.IDENTITY,rng,4)
	Kit.truck(b,o+Vector3(-7.,0.,1.2),Basis.IDENTITY,Color("c23a2c"),BARK[0])
	Kit.board(b,o+Vector3(-6.,0.,-.2),["TIMBER",Color("3f5a45"),Color("f1ece0")],1.5,Basis.IDENTITY,3.4,.5)
	c.light(o+Vector3(2.,3.6,2.))

# Kamp yeri: üçgen çadırlar, ateş, kütükten oturaklar, kano.
static func pitch(c,q:Rect2):
	var rng=c.rng
	var p=q.get_center()
	var b=c.at(p)
	var n=rng.randi_range(2,4)
	for i in n:
		var a=TAU*(i+.4)/n+.5
		var at=p+Vector2(cos(a)*5.2,sin(a)*4.)
		var o=L.xyz(at,-.05)
		var t=Basis(Vector3.UP,-a+rng.randf_range(-.3,.3))
		var col=CLOTH[rng.randi()%5]
		for s in [-1.,1.]:
			b.quad(o+t*Vector3(-1.7,0.,s*1.35),o+t*Vector3(-1.5,1.75,0.),o+t*Vector3(1.5,1.75,0.),o+t*Vector3(1.7,0.,s*1.35),col*(1. if s>0. else .82))
			b.tri(o+t*Vector3(s*1.7,0.,1.35),o+t*Vector3(s*1.5,1.75,0.),o+t*Vector3(s*1.7,0.,-1.35),Color("33302e") if s<0. else col*.7)
	var o=L.xyz(p)
	for k in 7:
		var a=TAU*k/7.
		b.box(o+Vector3(cos(a)*.75,.1,sin(a)*.75),Vector3(.4,.3,.35),Color("77736e"),Basis(Vector3.UP,-a))
	for k in 3:b.rod(o+Vector3(cos(k*2.1)*.55,.05,sin(k*2.1)*.55),o+Vector3(0.,.75,0.),.09,Color("4a3626"),5)
	Kit.glow(b,o+Vector3.UP*.3,Vector3(.5,.5,.5),Color("ff8a2c"),Basis(Vector3.UP,.7),.95)
	Kit.glow(b,o+Vector3.UP*.68,Vector3(.24,.4,.24),Color("ffd25a"),Basis(Vector3.UP,.2),.95)
	c.vents.append([o+Vector3.UP*.9,.35])
	c.light(o+Vector3.UP*1.6,Color(1.,.6,.26))
	for k in 3:
		var a=k*2.1+1.
		var s=o+Vector3(cos(a)*2.1,.24,sin(a)*2.1)
		var x=Vector3(-sin(a),0.,cos(a))
		b.rod(s-x*.9,s+x*.9,.26,BARK[k],7)
	if rng.randf()<.6:
		var k=L.xyz(p+Vector2(-6.4,3.8),.3)
		b.rod(k-Vector3(1.6,0.,0.),k+Vector3(1.6,0.,0.),.46,Color("a8402c"),8)
		for s in [-1.,1.]:b.rod(k+Vector3(s*1.6,0.,0.),k+Vector3(s*2.6,.12,0.),.46,Color("a8402c"),8,.08)

# Yangın gözetleme kulesi.
static func lookout(c,o:Vector3):
	var b=c.at(Vector2(o.x,o.z))
	for x in [-1.,1.]:
		for z in [-1.,1.]:b.rod(o+Vector3(x*2.2,-.4,z*2.2),o+Vector3(x*1.4,7.,z*1.4),.17,BARK[2],6)
	for r in 3:
		var h=1.2+r*2.
		var w=2.2-.8*h/7.
		for s in [-1.,1.]:
			b.rod(o+Vector3(-w,h,s*w),o+Vector3(w,h+1.7,s*w),.08,BARK[1],5)
			b.rod(o+Vector3(s*w,h,-w),o+Vector3(s*w,h+1.7,w),.08,BARK[1],5)
	b.box(o+Vector3.UP*7.1,Vector3(4.6,.24,4.6),BARK[0])
	b.box(o+Vector3.UP*8.1,Vector3(3.1,1.9,3.1),BARK[3])
	Kit.glow(b,o+Vector3(0.,8.4,1.57),Vector3(2.6,.8,.06),Color("ffd08a"),Basis.IDENTITY,.4)
	for s in [-1.,1.]:
		b.box(o+Vector3(s*2.2,7.7,0.),Vector3(.08,.1,4.6),BARK[2])
		b.box(o+Vector3(0.,7.7,s*2.2),Vector3(4.6,.1,.08),BARK[2])
	b.rod(o+Vector3.UP*9.,o+Vector3.UP*10.3,2.9,Color("7a3f34"),4,.1)
	for k in 8:b.box(o+Vector3(1.9,.5+k*.85,2.1),Vector3(.8,.08,.12),BARK[1])
