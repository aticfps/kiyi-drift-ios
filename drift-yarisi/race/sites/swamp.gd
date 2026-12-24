extends RefCounted
# Bataklık: kazıklı kulübeler, tahta yollar, sazlıklar, nilüferler, fenerler, batmış kamyon.
const Kit=preload("res://world/kit.gd")
const L=preload("res://world/land.gd")
const PLANK:=[Color("7d6a55"),Color("8a7660"),Color("6a5a49"),Color("93806a")]
const TIN:=[Color("7a4a38"),Color("5f6a62"),Color("6f5a4a")]

static func build(c):
	var rng=c.rng
	var track=c.track
	var cabins=0
	for i in track.pools.size():
		var l=track.pools[i]
		reeds(c,l)
		# Kıyıda kulübe: göle uzanan iskelesiyle.
		for k in 40:
			var a=rng.randf()*TAU
			var p=Vector2(l[0],l[1])+Vector2(cos(a)*l[2],sin(a)*l[3])
			var q=Rect2(p-Vector2(4.6,4.),Vector2(9.2,8.))
			if not c.room(q,2.6) or c.headroom(q)<6.4 or track.overhead(p)>=0 or not c.apart("cabin",p,24.):continue
			c.take(q)
			cabin(c,p,(Vector2(l[0],l[1])-p).normalized(),l[4])
			cabins+=1
			if cabins%3==0 or k>30:break
	c.beside([13.,8.],6,2.6,func(q,room,k):
		if room<6. or track.shore(q.get_center())<7.:return false
		shed(c,q,k+1)
		return true)
	# Eski su depoları.
	c.beside([6.,6.],4,2.4,func(q,room,_k):
		var p=q.get_center()
		if room<10. or track.shore(p)<6.:return false
		var o=L.xyz(p,-.2)
		var b=c.at(p)
		for x in [-1.,1.]:
			for z in [-1.,1.]:b.rod(o+Vector3(x*1.8,0.,z*1.8),o+Vector3(x*1.3,5.4,z*1.3),.16,PLANK[0],6)
		for y in [1.6,3.6]:
			for s in [-1.,1.]:
				b.rod(o+Vector3(-1.6,y,s*1.6),o+Vector3(1.6,y+1.4,s*1.5),.07,PLANK[2],5)
				b.rod(o+Vector3(s*1.6,y+1.4,-1.6),o+Vector3(s*1.6,y,1.5),.07,PLANK[2],5)
		b.box(o+Vector3.UP*5.45,Vector3(3.8,.2,3.8),PLANK[1])
		b.rod(o+Vector3.UP*5.5,o+Vector3.UP*8.1,1.7,PLANK[3],12)
		for y in 3:b.rod(o+Vector3.UP*(5.9+y*.8),o+Vector3.UP*(6.+y*.8),1.75,Color("5a4a40"),12,-1.,false)
		b.rod(o+Vector3.UP*8.1,o+Vector3.UP*9.4,1.95,TIN[0],12,.08)
		return true,.15)
	# Yol kenarında direğe asılı fenerler; sisin içinde sarı ve yeşil.
	c.along_road(24.,1.3,func(p,out,i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,.4):return
		var b=c.at(q)
		b.rod(p,p+Vector3.UP*3.6,.1,PLANK[2],5)
		b.rod(p+Vector3.UP*3.4,p+Vector3.UP*3.5-out*1.1,.06,PLANK[2],5)
		var t=p+Vector3.UP*2.95-out*1.05
		b.rod(t+Vector3.UP*.5,t+Vector3.UP*.2,.02,Kit.DARK,4)
		Kit.glow(b,t,Vector3(.32,.46,.32),Color("ffc35a") if i%3!=0 else Color("9fe08a"),Basis.IDENTITY,.8)
		b.box(t+Vector3.UP*.28,Vector3(.42,.1,.42),Kit.DARK)
		c.light(t,Color(1.,.76,.4) if i%3!=0 else Color(.62,.95,.55))
		c.busy.append([q,.6]))
	# Devrilmiş kütükler, mantarlı gövdeler, uyarı tabelaları.
	c.along_road(19.,3.2,func(p,out,i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,2.2) or track.shore(q)<1.:return
		var b=c.at(q)
		var turn=Basis(Vector3.UP.cross(out),Vector3.UP,out)*Basis(Vector3.UP,rng.randf_range(-.5,.5))
		if i%4==0:
			b.rod(p,p+Vector3.UP*1.9,.08,PLANK[2],5)
			b.box(p+Vector3.UP*1.7,Vector3(1.7,.8,.08),Color("c9a23a"),Basis(turn.x,Vector3.UP,turn.z) if out.z<0. else turn*Basis(Vector3.UP,PI))
			b.box(p+Vector3.UP*1.7+out*-.06,Vector3(.9,.12,.05),Kit.DARK,turn)
		else:
			var h=rng.randf_range(.3,.5)
			b.rod(p-turn.x*2.2+Vector3.UP*h,p+turn.x*2.2+Vector3.UP*h*.8,h,Color("5f5443"),7,h*.8)
			for k in 4:b.rod(p+turn.x*(k*.9-1.4)+Vector3.UP*h*1.7,p+turn.x*(k*.9-1.4)+Vector3.UP*(h*1.7+.16),.24,Color("c98a52") if k%2==0 else Color("7f8f52"),7,.1)
		c.busy.append([q,2.3]))
	wreck(c)

# Sazlar, kedi kuyrukları ve su yüzünde nilüfer yaprakları.
static func reeds(c,l:Array):
	var rng=c.rng
	var track=c.track
	var kinds=[]
	for look in 3:kinds.append([c.mesh_of(func(b,d):
		for i in 13:
			var a=d.randf()*TAU
			var r=d.randf_range(0.,.62)
			var o=Vector3(cos(a)*r,0.,sin(a)*r)
			var h=d.randf_range(1.,1.9)
			var lean=Vector3(d.randf_range(-.24,.24),h,d.randf_range(-.24,.24))
			var side=Vector3(cos(a+1.6),0.,sin(a+1.6))*.05
			var col=Color("7f8a45").lerp(Color("a8955a"),d.randf())
			b.tri(o-side,o+lean,o+side,col)
			if i%4==0:b.rod(o+lean*.82,o+lean*1.02,.07,Color("5a3a28"),5),look+300),[],false])
	for look in 2:kinds.append([c.mesh_of(func(b,d):
		b.tag=Vector2(5.,.2)
		for i in 5:
			var p=Vector3(d.randf_range(-1.1,1.1),.05+.01*i,d.randf_range(-1.1,1.1))
			var r=d.randf_range(.26,.46)
			for k in 6:
				var a=TAU*k/7.+i
				b.tri(p,p+Vector3(cos(a),0.,sin(a))*r,p+Vector3(cos(a+TAU/7.),0.,sin(a+TAU/7.))*r,Color("5f8a45")*(1.+.05*(k%2)))
			if i==look:
				for k in 5:b.tri(p+Vector3.UP*.06,p+Vector3(cos(k*1.25)*.2,.2,sin(k*1.25)*.2),p+Vector3(cos(k*1.25+.8)*.2,.2,sin(k*1.25+.8)*.2),Color("f0d6e0")),look+310),[],false])
	var n=int((l[2]+l[3])*4.2)
	for i in n:
		var a=rng.randf()*TAU
		var r=rng.randf_range(.72,1.06)
		var p=Vector2(l[0],l[1])+Vector2(cos(a)*l[2],sin(a)*l[3])*r
		var d=track.shore(p)
		if track.beyond(p)<1.2 or d>1.6 or d<-9. or track.overhead(p)>=0:continue
		var t=Transform3D(Basis(Vector3.UP,rng.randf()*TAU)*Basis.from_scale(Vector3.ONE*rng.randf_range(.8,1.25)),Vector3(p.x,maxf(l[4],L.y(p)),p.y))
		if d>-2.6 or rng.randf()<.35:
			if c.empty(p,.3):kinds[rng.randi()%3][1].append(t)
		else:kinds[3+rng.randi()%2][1].append(t)
	c.plant(kinds)

# Kazıkların üstünde kulübe; suya uzanan iskele ve sandal.
static func cabin(c,p:Vector2,way:Vector2,level:float):
	var rng=c.rng
	var b=c.at(p)
	var o=Vector3(p.x,maxf(L.y(p),level)+1.1,p.y)
	for x in [-1.,0.,1.]:
		for z in [-1.,1.]:b.rod(o+Vector3(x*3.6,-2.4,z*2.9),o+Vector3(x*3.6,.1,z*2.9),.16,PLANK[2],6)
	b.box(o,Vector3(8.2,.22,6.8),PLANK[1])
	for i in 8:b.box(o+Vector3(-3.6+i*1.03,.13,0.),Vector3(.06,.03,6.8),PLANK[2])
	var h=o+Vector3(-.6,.1,-.9)
	Kit.hut(b,h,Basis.IDENTITY,Vector3(5.6,2.4,4.),PLANK[rng.randi()%4],TIN[rng.randi()%3],rng)
	Kit.glow(b,h+Vector3(-1.3,1.4,2.03),Vector3(.9,.8,.08),Color("ffbf5e"),Basis.IDENTITY,.5)
	b.box(h+Vector3(.9,1.,2.03),Vector3(1.,2.,.1),Color("4f6a5a"))
	# Korkuluk ve sallanan sandalye.
	for i in 6:b.rod(o+Vector3(-4.+i*1.6,.1,3.3),o+Vector3(-4.+i*1.6,1.,3.3),.06,PLANK[2],5)
	b.box(o+Vector3(0.,1.,3.3),Vector3(8.2,.09,.12),PLANK[3])
	c.vents.append([h+Vector3(1.8,4.6,-.8),.35])
	c.light(o+Vector3(0.,1.8,5.),Color(1.,.74,.38))
	var x=Vector3(way.x,0.,way.y)
	var turn=Basis(x,Vector3.UP,x.cross(Vector3.UP))
	for k in 8:
		var s=o+x*(4.4+k*.95)-Vector3.UP*.3
		if c.track.beyond(Vector2(s.x,s.z))<1.4:break
		b.box(s,Vector3(.86,.12,1.7),PLANK[k%4]*rng.randf_range(.92,1.06),turn)
		if k%3==1:
			for z in [-1.,1.]:b.rod(s+turn.z*z*.85-Vector3.UP*2.,s+turn.z*z*.85+Vector3.UP*.5,.1,PLANK[2],5)
	var at=o+x*9.+turn.z*2.
	if c.track.shore(Vector2(at.x,at.z))<-1.:
		var node=Node3D.new()
		node.position=Vector3(at.x,level+.1,at.z)
		node.rotation.y=rng.randf()*TAU
		c.add_child(node)
		var w=c.batch()
		for s in [-1.,1.]:w.box(Vector3(0.,.2,s*.52),Vector3(3.2,.42,.1),Color("5a6a4c"))
		for s in [-1.,1.]:w.box(Vector3(s*1.6,.22,0.),Vector3(.1,.42,1.1),Color("5a6a4c"))
		w.box(Vector3(0.,.06,0.),Vector3(3.2,.08,1.04),PLANK[1])
		for s in [-.6,.6]:w.box(Vector3(s,.32,0.),Vector3(.3,.07,1.),PLANK[3])
		w.put(node,c.objects)

# Balıkçı barakası: sundurma, ağlar, sandıklar.
static func shed(c,q:Rect2,i:int):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=c.pad(q)
	b.box(o-Vector3.UP*.3,Vector3(12.4,.9,7.4),PLANK[2])
	o+=Vector3.UP*.16
	Kit.hut(b,o+Vector3(-2.6,0.,-.8),Basis.IDENTITY,Vector3(6.4,2.6,4.6),PLANK[i%4],TIN[i%3],rng)
	Kit.glow(b,o+Vector3(-3.6,1.4,1.54),Vector3(1.,.9,.08),Color("ffbf5e"),Basis.IDENTITY,.5)
	b.box(o+Vector3(-1.4,1.,1.54),Vector3(1.,2.,.1),Color("7a4a38"))
	b.box(o+Vector3(3.6,2.5,-.4),Vector3(4.6,.1,4.4),TIN[(i+1)%3],Basis(Vector3.RIGHT,.1))
	for x in [1.6,5.6]:b.rod(o+Vector3(x,0.,1.6),o+Vector3(x,2.4,1.6),.09,PLANK[0],5)
	for k in 5:b.box(o+Vector3(2.2+(k%3)*1.1,.36+.7*int(k/3.),-1.2),Vector3(1.,.66,.9),[Color("8a7048"),Color("5f7a6a"),Color("9a5a3a")][k%3])
	# Kurutulan ağlar.
	for k in 7:b.rod(o+Vector3(1.8+k*.6,2.3,1.6),o+Vector3(1.9+k*.55,.5,1.8),.03,Color("b9b090"),4)
	for y in 3:b.rod(o+Vector3(1.8,1.8-y*.5,1.65),o+Vector3(5.4,1.8-y*.5,1.65),.03,Color("b9b090"),4)
	c.light(o+Vector3(0.,2.4,4.),Color(1.,.74,.38))

# Suya yarı gömülmüş eski kamyon.
static func wreck(c):
	var track=c.track
	for l in track.pools:
		for k in 24:
			var a=TAU*k/24.
			var p=Vector2(l[0],l[1])+Vector2(cos(a)*l[2],sin(a)*l[3])*.86
			if track.beyond(p)<5. or track.beyond(p)>14. or not c.empty(p,3.6) or track.overhead(p)>=0:continue
			var b=c.at(p)
			var t=Basis(Vector3.UP,a+.6)*Basis(Vector3.BACK,-.2)*Basis(Vector3.RIGHT,.14)
			var o=Vector3(p.x,l[4]-.2,p.y)
			b.box(o+t*Vector3(1.6,1.1,0.),Vector3(1.8,1.5,2.),Color("8a5a3a"),t)
			b.box(o+t*Vector3(1.7,1.45,0.),Vector3(1.86,.6,1.8),Color("2a3230"),t)
			b.box(o+t*Vector3(2.9,.8,0.),Vector3(1.2,.8,1.8),Color("7a4f36"),t)
			b.box(o+t*Vector3(-1.4,.7,0.),Vector3(3.8,.3,2.1),Color("6a5a49"),t)
			for s in [-1.,1.]:b.box(o+t*Vector3(-1.4,1.1,s*1.),Vector3(3.8,.6,.1),Color("7d5b3f"),t)
			c.busy.append([p,4.])
			return
