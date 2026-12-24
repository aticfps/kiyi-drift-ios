extends RefCounted
# Fabrika: testere damlı holler, bacalar, silolar, borular, demiryolu, hurda yığınları.
const Kit=preload("res://world/kit.gd")
const L=preload("res://world/land.gd")
const Harbour=preload("res://race/sites/harbour.gd")
const Flora=preload("res://world/flora.gd")
const RUST:=[Color("8f5a48"),Color("7d6a5c"),Color("6f7a80"),Color("93796a"),Color("5f6d70")]

static func build(c):
	var rng=c.rng
	var track=c.track
	c.lamps(27.,1.1,7.)
	pipes(c)
	c.pack([[12.,12.]],3.2,1.5,.1,func(q,room):
		if room<9.:return false
		tower(c,q,room)
		return true,24.)
	c.pack([[34.,20.],[24.,18.],[20.,12.]],4.,3.,.75,func(q,room):
		if room<6.:return false
		hall(c,q,minf(room,rng.randf_range(7.,11.)))
		return true)
	# Depolar, bacalar, silolar.
	c.pack([[12.,12.]],3.,1.5,.8,func(q,room):
		var p=q.get_center()
		var b=c.at(p)
		var o=L.xyz(p)
		if room>9.:tower(c,q,room)
		elif room>2.8:
			Kit.tank(b,o,4.4,minf(room-.4,4.),Color("c0b9a6"),false)
			for k in 8:
				var a=Vector2.from_angle(k*TAU/8.)*5.4
				b.box(o+Vector3(a.x,.4,a.y),Vector3(.12,.8,.12),Color("d8a13a"))
		else:heap(c,q)
		return true)
	c.pack([[7.,3.4]],2.4,1.2,.55,func(q,room):
		var p=q.get_center()
		var b=c.at(p)
		var roll=rng.randf()
		if roll<.45 and room>3.:
			for h in (2 if room>5.6 and rng.randf()<.5 else 1):Harbour.container(b,L.xyz(p,h*2.62),Basis(Vector3.UP,rng.randf_range(-.06,.06)),RUST[rng.randi()%RUST.size()])
		elif roll<.7:
			# Boru ve kiriş istifi.
			for r in 3:
				for k in 5-r:b.rod(L.xyz(p,.3+r*.5)+Vector3(-3.2,0.,(k-2.+r*.5)*.6),L.xyz(p,.3+r*.5)+Vector3(3.2,0.,(k-2.+r*.5)*.6),.28,RUST[(r+k)%3]*1.1,7)
		else:
			for k in 6:
				var w=L.xyz(p)+Vector3((k%3-1)*.9+rng.randf()*.2,0.,(int(k/3.)-.5)*.9)
				b.rod(w,w+Vector3.UP*.95,.34,[Color("2f6a8f"),Color("c58a32"),Color("9b2f28")][rng.randi()%3],8)
		return true)
	rails(c)

# Baca ya da dörtlü silo.
static func tower(c,q:Rect2,room:float):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	if room>15. and rng.randf()<.6:
		b.box(o+Vector3.UP*.6,Vector3(6.,1.6,6.),Color("7d7a76"))
		var high=minf(room-1.,rng.randf_range(16.,24.))
		Kit.chimney(b,o,high,1.7,[Color("9a6a55"),Color("a39a90")][rng.randi()%2])
		c.vents.append([o+Vector3.UP*high,1.])
		return
	var col=[Color("c9c5b8"),Color("a8b4b8"),Color("c79a5a")][rng.randi()%3]
	for x in [-1.,1.]:
		for z in [-1.,1.]:Kit.tank(b,o+Vector3(x*2.8,0.,z*2.8),2.5,minf(room-2.,rng.randf_range(6.,10.)),col)
	b.box(o+Vector3.UP*minf(room-.8,9.),Vector3(9.,.15,1.2),Kit.STEEL)

static func hall(c,q:Rect2,high:float):
	var rng=c.rng
	var p=q.get_center()
	var b=c.at(p)
	var o=L.xyz(p,-.2)
	var s=Vector3(q.size.x,high,q.size.y)
	var col=RUST[rng.randi()%RUST.size()]
	Kit.block(b,o,s,col,[Kit.WORKS,Kit.TIN,Kit.WORKS][rng.randi()%3],rng,Basis.IDENTITY,Color("66625f"),false)
	# Testere dam: cam yüzleri güneye bakar.
	var tin=[Color("7d8186"),Color("8a5444"),Color("5f7a74"),Color("8c8578"),Color("5c6a7a")][rng.randi()%5]
	var n=int(s.z/4.4)
	for i in n:
		var z=-s.z*.5+s.z*(i+.5)/n
		var d=s.z/n
		var y=o+Vector3(0.,high,z)
		var a=y+Vector3(-s.x*.5,1.9,d*.35)
		var w=Vector3(s.x,0.,0.)
		b.quad(a,a+w,a+w+Vector3(0.,-1.9,-d*.85),a+Vector3(0.,-1.9,-d*.85),tin)
		for k in 3:b.box(a+Vector3((k+.5)*s.x/3.,-.95,-d*.42),Vector3(.16,.12,d*.8),tin*.8,Basis(Vector3.RIGHT,-atan2(1.9,d*.85)))
		if i%2==1:b.box(a+Vector3(rng.randf_range(.2,.8)*s.x,-.5,-d*.4),Vector3(1.3,1.1,1.3),Color("a9adad"))
		b.quad(a,a+w,a+w-Vector3.UP*1.9,a-Vector3.UP*1.9,Color("5b5a5c"))
		var m=int(s.x/3.4)
		for k in m:Kit.glow(b,a+Vector3((k+.5)*s.x/m,-.95,.04),Vector3(s.x/m-.5,1.3,.06),Color("e0b26a") if (k+i)%3!=0 else Color("5f7f8c"),Basis.IDENTITY,.42)
	# Büyük kapı ve numara.
	var f=o+Vector3(rng.randf_range(-.25,.25)*s.x,0.,s.z*.5+.05)
	b.box(f+Vector3.UP*2.4,Vector3(5.2,4.6,.2),Color("3f4a50"))
	for k in 4:b.box(f+Vector3(0.,.8+k*1.1,.12),Vector3(5.2,.1,.06),Color("2f383d"))
	for x in [-1.,1.]:b.box(f+Vector3(x*2.8,1.2,.4),Vector3(.3,2.4,.3),Color("e0a92e"))
	Kit.words(b,"%02d"%(rng.randi()%40+1),f+Vector3(0.,high*.5+3.,.1).min(Vector3(1e9,o.y+high-1.2,1e9)),1.3,Color("ded9cd"))

# Cüruf ve hurda yığını.
static func heap(c,q:Rect2):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center(),-.1)
	for k in 5:
		var a=Vector2.from_angle(rng.randf()*TAU)*rng.randf()*2.6
		b.rod(o+Vector3(a.x,0.,a.y),o+Vector3(a.x,rng.randf_range(1.2,2.),a.y),rng.randf_range(1.8,3.),[Color("4a4340"),Color("6b4a38"),Color("55504d")][k%3],9,.2)
	for k in 16:
		var a=Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(.5,4.6)
		b.box(o+Vector3(a.x,1.7-absf(a.length())*.32,a.y),Vector3(rng.randf_range(.3,1.4),.16,rng.randf_range(.2,.7)),[Color("a2583a"),Color("7f8890"),Color("3f6f8a")][k%3],Basis.from_euler(Vector3(rng.randf()*3.,rng.randf()*6.,rng.randf()*3.)))

# Yol boyunca uzanan boru köprüsü.
static func pipes(c):
	var track=c.track
	var from=-1.
	var m:float=track.first
	while m<track.last:
		var good=true
		for k in 9:
			var t=c.spot(m+k*5.,-(track.wall_at(m)+3.4))
			var p=Vector2(t.origin.x,t.origin.z)
			good=good and track.beyond(p)>2.8 and c.clear_of(p,5.) and c.empty(p,1.4) and absf(track.bend_at(m+k*5.))<.02
		if not good or m-from<90. and from>=0.:
			m+=5.
			continue
		from=m
		for k in 8:
			var a=c.spot(m+k*5.,-(track.wall_at(m)+3.4)).origin
			var e=c.spot(m+k*5.+5.,-(track.wall_at(m)+3.4)).origin
			var q=Vector2(a.x,a.z)
			var b=c.at(q)
			var z=(e-a).normalized().cross(Vector3.UP)
			for s in [-1.,1.]:b.box(a+z*s*.9+Vector3.UP*2.,Vector3(.2,4.,.2),Kit.STEEL)
			b.box(a+Vector3.UP*3.95,Vector3(2.4,.18,.2) if absf(z.x)>.5 else Vector3(.2,.18,2.4),Kit.STEEL)
			for i in 3:b.rod(a+z*(i-1)*.7+Vector3.UP*4.3,e+z*(i-1)*.7+Vector3.UP*4.3,[.28,.2,.32][i],[Color("b9b7ae"),Color("c58a32"),Color("7f9a94")][i],8,-1.,false)
			c.busy.append([q,1.8])
		m+=40.

# Çevreyi geçen ray; üstünde duran vagonlar. Yola geldiği yerde kesilir.
static func rails(c):
	var rng=c.rng
	var track=c.track
	var box=track.box.grow(44.)
	var best=0.
	var line=0.
	for i in 40:
		var z=lerpf(box.position.y+6.,box.end.y-6.,i/39.)
		var free=0.
		var x=box.position.x
		while x<box.end.x:
			if track.beyond(Vector2(x,z))>3.5 and c.empty(Vector2(x,z),1.4):free+=4.
			x+=4.
		if free>best:
			best=free
			line=z
	var x=box.position.x
	var run=0
	while x<box.end.x:
		var p=Vector2(x,line)
		x+=1.
		if track.beyond(p)<3. or not c.empty(p,1.2):
			run=0
			continue
		run+=1
		var b=c.at(p)
		var o=L.xyz(p)
		b.box(o+Vector3.UP*.06,Vector3(.28,.12,2.5),Color("5b4738"))
		for s in [-.75,.75]:b.box(o+Vector3(0.,.18,s),Vector3(1.02,.14,.1),Color("9c8f86"))
		if run%13==0 and rng.randf()<.8 and c.headroom(Rect2(p-Vector2(12.,1.3),Vector2(12.,2.6)))>3.6:
			var w=o+Vector3(-6.,0.,0.)
			var col=RUST[rng.randi()%RUST.size()]
			b.box(w+Vector3.UP*1.,Vector3(11.4,.4,2.3),Kit.DARK)
			b.box(w+Vector3.UP*2.1,Vector3(11.,1.9,2.6),col)
			b.box(w+Vector3.UP*2.85,Vector3(10.6,.5,2.2),Color("2f2c2b"))
			for k in 9:b.box(w+Vector3(-5.+k*1.25,2.1,1.33),Vector3(.12,1.9,.08),col*.8)
			for e in [-4.,4.]:
				for s in [-.75,.75]:b.rod(w+Vector3(e,.45,s-.1),w+Vector3(e,.45,s+.1),.42,Color("2b2a2c"),8)
