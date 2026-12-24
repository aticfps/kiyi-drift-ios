extends RefCounted
# Sahil kasabası: badanalı evler, deniz feneri, iskele, şemsiyeler, pazar tenteleri.
const Kit=preload("res://world/kit.gd")
const L=preload("res://world/land.gd")
const LIME:=[Color("ece5d6"),Color("e3d6bd"),Color("f0e9dc"),Color("e6cdb0"),Color("dfe0da")]
const DOORS:=[Color("2f6f9c"),Color("2f8f8a"),Color("b8573a"),Color("3f6f4a"),Color("c58a32")]
const TILE:=[Color("b8603f"),Color("a8523a"),Color("c4714a")]

static func build(c):
	var rng=c.rng
	var track=c.track
	var sea:float=c.data.sea
	beacon(c)
	var piers=[0]
	for i in 7:
		var x=lerpf(track.box.position.x,track.box.end.x,(i+.7)/7.4)
		if piers[0]<3 and i%2==1:
			piers[0]+=1
			pier(c,x)
	# Kumsal: şemsiyeler, havlular, kayıklar.
	for i in 220:
		var p=Vector2(rng.randf_range(track.box.position.x-40.,track.box.end.x+40.),0.)
		p.y=sea+rng.randf_range(3.,15.)
		var shore=track.shore(p)
		if shore<3. or shore>11. or track.beyond(p)<1.8 or not c.empty(p,2.2) or not c.clear_of(p,2.4):continue
		var o=L.xyz(p)
		var b=c.at(p)
		c.busy.append([p,2.1])
		if i%9==0:
			boat(b,o+Vector3.UP*.35,Basis(Vector3.UP,rng.randf()*TAU),DOORS[rng.randi()%5])
			continue
		var col=[Color("e0523a"),Color("2f8fa8"),Color("f0b63e"),Color("e8e4da")][rng.randi()%4]
		b.rod(o,o+Vector3.UP*2.1,.05,Color("e8e4da"),5)
		for k in 8:
			var a=TAU*k/8.
			var e=TAU*(k+1)/8.
			b.tri(o+Vector3(cos(a)*1.5,1.75,sin(a)*1.5),o+Vector3.UP*2.3,o+Vector3(cos(e)*1.5,1.75,sin(e)*1.5),col if k%2==0 else Color("f3efe4"))
		for s in [-1.,1.]:b.box(o+Vector3(s*1.,.06,1.),Vector3(.7,.08,1.7),[Color("d98a9c"),Color("7fb0c4"),Color("e9c46a")][rng.randi()%3],Basis(Vector3.UP,rng.randf_range(-.2,.2)))
	# Meydan ve çan kulesi.
	var square=[false]
	c.pack([[24.,20.]],3.6,3.,.7,func(q,room):
		if square[0]:return null
		if room<8. or track.beyond(q.get_center())>20.:return false
		square[0]=true
		plaza(c,q)
		return true)
	c.pack([[16.,11.],[11.,9.],[8.,8.]],3.4,2.6,.8,func(q,room):
		var p=q.get_center()
		if room<3.8 or track.shore(p)<17.:return false
		if sin(p.x*.041+.6)*sin(p.y*.052+2.)<-.35:return false
		house(c,q,minf(room,rng.randf_range(4.,8.2)))
		return true,34.)
	c.lamps(31.,1.2,5.6)
	# Taş saksılar ve banklar.
	c.along_road(17.,1.9,func(p,out,i):
		var q=Vector2(p.x,p.z)
		if track.shore(q)<8. or not c.empty(q,1.):return
		var b=c.at(q)
		var turn=Basis(Vector3.UP.cross(out),Vector3.UP,out)
		if i%3==0:Kit.bench(b,p,turn*Basis(Vector3.UP,PI))
		else:
			b.rod(p,p+Vector3.UP*.7,.38,Color("b8603f"),8,.5)
			for k in 3:b.rod(p+Vector3(cos(k*2.1)*.2,.6,sin(k*2.1)*.2),p+Vector3(cos(k*2.1)*.4,1.15,sin(k*2.1)*.4),.24,Color("4f7a3f") if k>0 else Color("d9577a"),6,.1)
		c.busy.append([q,.8]))
	c.sponsors(95.,1.3)

static func house(c,q:Rect2,high:float):
	var rng=c.rng
	var p=q.get_center()
	var b=c.at(p)
	var o=c.pad(q)
	var col=LIME[rng.randi()%5]
	var door=DOORS[rng.randi()%5]
	var s=Vector3(q.size.x-1.,high,q.size.y-1.)
	b.box(o-Vector3.UP*1.2,Vector3(s.x+.8,2.5,s.z+.8),Color("b0a58e"))
	if high<6. and rng.randf()<.45:
		Kit.hut(b,o+Vector3.UP*.05,Basis.IDENTITY,Vector3(s.x-1.4,minf(3.2,high*.6),s.z-1.2),col,TILE[rng.randi()%3],rng)
		return
	# Kat kat küp evler; üst kat geride.
	var low=high if high<5. else high*.56
	cube(b,o,Vector3(s.x,low,s.z),col,door,rng)
	if high>=5.:
		var w=s.x*rng.randf_range(.5,.66)
		var side=(-1. if rng.randf()<.5 else 1.)*(s.x-w)*.5
		var top=o+Vector3(side,low,-s.z*.16)
		cube(b,top,Vector3(w,high-low,s.z*.66),LIME[rng.randi()%5],door,rng)
		if rng.randf()<.3:
			for k in 3:b.rod(top+Vector3.UP*(high-low+k*.62),top+Vector3.UP*(high-low+k*.62+.62),[1.9,1.6,.95][k],door*1.05,12,[1.6,.95,.1][k])
		# Terasta tente ve çamaşır ipi.
		var t=o+Vector3(-signf(side)*(w*.5)*.98,low,s.z*.1)
		if s.x-w>3.:
			b.box(t+Vector3(0.,1.9,0.),Vector3(s.x-w-.8,.1,s.z*.5),[Color("e0523a"),Color("f0b63e"),Color("e8e4da")][rng.randi()%3],Basis(Vector3.RIGHT,.12))
			for e in [-1.,1.]:b.rod(t+Vector3(e*(s.x-w-1.2)*.5,0.,s.z*.22),t+Vector3(e*(s.x-w-1.2)*.5,1.9,s.z*.22),.05,Color("7d5b3f"),5)

static func cube(b,o:Vector3,s:Vector3,col:Color,door:Color,rng):
	b.box(o+Vector3.UP*s.y*.5,s,col)
	for i in 4:b.box(o+[Vector3(0.,s.y+.18,s.z*.5),Vector3(0.,s.y+.18,-s.z*.5),Vector3(s.x*.5,s.y+.18,0.),Vector3(-s.x*.5,s.y+.18,0.)][i],Vector3(s.x+.2 if i<2 else .3,.4,.3 if i<2 else s.z+.2),col*1.05)
	b.quad(o+Vector3(-s.x*.5,s.y+.02,s.z*.5),o+Vector3(s.x*.5,s.y+.02,s.z*.5),o+Vector3(s.x*.5,s.y+.02,-s.z*.5),o+Vector3(-s.x*.5,s.y+.02,-s.z*.5),col*.86)
	var n=maxi(2,int(s.x/2.6))
	var at=rng.randi()%n
	for i in n:
		var p=o+Vector3((i+.5)*s.x/n-s.x*.5,0.,s.z*.5+.03)
		if i==at:
			b.box(p+Vector3.UP*1.,Vector3(1.,2.,.1),door)
			b.box(p+Vector3(0.,2.3,.5),Vector3(1.7,.1,1.),door*1.1,Basis(Vector3.RIGHT,.25))
		else:
			Kit.glow(b,p+Vector3.UP*1.45,Vector3(.8,.95,.06),Color("ffc673"),Basis.IDENTITY,.2)
			for e in [-1.,1.]:b.box(p+Vector3(e*.62,1.45,.05),Vector3(.36,1.05,.08),door)
	if rng.randf()<.5:b.rod(o+Vector3(s.x*.3,s.y,-s.z*.2),o+Vector3(s.x*.3,s.y+1.,-s.z*.2),.5,Color("b9bdbf"),8)

# Meydan: çeşme, çan kulesi, pazar tezgâhları.
static func plaza(c,q:Rect2):
	var rng=c.rng
	var o=c.pad(q)
	var b=c.at(q.get_center())
	b.box(o-Vector3.UP*.95,Vector3(24.,2.,20.),Color("cbbd9f"))
	for i in 6:b.box(o+Vector3(0.,.07,-9.+i*3.6),Vector3(23.6,.02,.16),Color("b3a486"))
	o+=Vector3.UP*.06
	b.rod(o+Vector3(2.,0.,2.),o+Vector3(2.,.6,2.),2.6,Color("d8ccb2"),14)
	b.rod(o+Vector3(2.,.6,2.),o+Vector3(2.,.64,2.),2.2,Color("4f9fb4"),14)
	b.rod(o+Vector3(2.,.6,2.),o+Vector3(2.,2.,2.),.3,Color("d8ccb2"),8)
	b.rod(o+Vector3(2.,2.,2.),o+Vector3(2.,2.3,2.),.9,Color("d8ccb2"),10,.5)
	# Kilise ve kulesi.
	var h=o+Vector3(-5.,0.,-5.6)
	cube(b,h,Vector3(11.,4.6,6.6),LIME[2],DOORS[0],rng)
	for k in 3:b.rod(h+Vector3(1.,4.6+k*.8,0.),h+Vector3(1.,5.4+k*.8,0.),[2.7,2.3,1.4][k],DOORS[0],14,[2.3,1.4,.1][k])
	var t=h+Vector3(-7.2,0.,.6)
	b.box(t+Vector3.UP*4.2,Vector3(2.7,8.4,2.7),LIME[0])
	for s in [Vector3(0.,0.,1.36),Vector3(1.36,0.,0.)]:b.box(t+s+Vector3.UP*7.1,Vector3(1.1,1.7,.06) if s.z>0. else Vector3(.06,1.7,1.1),Kit.DARK)
	b.rod(t+Vector3.UP*8.4,t+Vector3.UP*10.,2.1,TILE[0],4,.1)
	for i in 5:
		var p=o+Vector3(-9.6+i*4.6,0.,7.2)
		if absf(p.x-o.x-2.)<2.4:continue
		var col=[Color("e0523a"),Color("2f8f8a"),Color("f0b63e"),Color("3f6f9c"),Color("b8573a")][i]
		b.box(p+Vector3(0.,.5,0.),Vector3(3.2,1.,1.3),Color("9a7550"))
		for k in 7:b.box(p+Vector3(-1.35+k*.45,1.08,.1),Vector3(.36,.24,.9),[Color("d9483b"),Color("e8b23a"),Color("6f9a3f"),Color("e07f3a")][(k+i)%4])
		for k in 6:b.box(p+Vector3(-1.5+k*.6,2.3,.1),Vector3(.6,.08,2.1),col if k%2==0 else Color("f3efe4"),Basis(Vector3.RIGHT,.3))
		for s in [-1.,1.]:b.rod(p+Vector3(s*1.6,0.,-.6),p+Vector3(s*1.6,2.5,-.6),.05,Color("7d5b3f"),5)
	c.light(o+Vector3(2.,3.2,4.))

# Fener: denize en yakın, yoldan uzak burunda. Lambası döner.
static func beacon(c):
	var track=c.track
	var best=Vector2.ZERO
	var most=-1e9
	for i in 60:
		var p=Vector2(lerpf(track.box.position.x-20.,track.box.end.x+20.,i/59.),0.)
		p.y=c.data.sea+13.
		for k in 8:
			if track.shore(p)>7.:break
			p.y+=1.
		var off=track.beyond(p)
		if off<5. or off>26.:continue
		var worth=-absf(off-9.)+.02*p.x
		if worth>most:
			most=worth
			best=p
	if most<-1e8:return
	var o=L.xyz(best,-.4)
	var b=c.at(best)
	c.busy.append([best,6.])
	b.rod(o,o+Vector3.UP*1.4,4.4,Color("8d8a83"),12,4.)
	var n=7
	for k in n:b.rod(o+Vector3.UP*(1.4+k*2.),o+Vector3.UP*(3.4+k*2.),lerpf(2.2,1.45,k/float(n)),Color("c8372d") if k%2==1 else Color("f0ece0"),14,lerpf(2.2,1.45,(k+1.)/n),false)
	var t=o+Vector3.UP*15.4
	b.rod(t,t+Vector3.UP*.3,2.3,Kit.DARK,14)
	for k in 10:b.rod(t+Vector3(cos(TAU*k/10.)*2.1,.3,sin(TAU*k/10.)*2.1),t+Vector3(cos(TAU*k/10.)*2.1,1.2,sin(TAU*k/10.)*2.1),.05,Color("e8e4da"),4)
	Kit.glow(b,t+Vector3.UP*1.3,Vector3(1.5,1.9,1.5),Color("fff0b0"),Basis(Vector3.UP,.6),.9)
	b.rod(t+Vector3.UP*2.4,t+Vector3.UP*3.8,1.7,Color("c8372d"),12,.12)
	Kit.hut(b,o+Vector3(-6.4,1.,1.),Basis.IDENTITY,Vector3(6.,2.8,4.6),LIME[2],TILE[1],c.rng)
	c.light(t+Vector3(0.,-9.,5.),Color(1.,.92,.66))
	var lamp=Node3D.new()
	lamp.position=t+Vector3.UP*1.3
	lamp.rotation.x=-PI*.5
	c.add_child(lamp)
	var w=c.batch()
	for s in [-1.,1.]:Kit.glow(w,Vector3(s*1.3,0.,0.),Vector3(1.,1.,.8),Color("fff8d8"),Basis.IDENTITY,1.)
	w.put(lamp,c.objects)
	c.spinners.append([lamp,1.6])

static func pier(c,x:float):
	var track=c.track
	var rng=c.rng
	var z:float=c.data.sea+9.
	if track.beyond(Vector2(x,z))<3.:return
	var y=L.y(Vector2(x,z))+.5
	var plank=Color("a08058")
	for k in 26:
		var p=Vector3(x,maxf(.7,y-k*.1),z-k*1.)
		c.at(Vector2(p.x,p.z)).box(p,Vector3(2.8,.14,.92),plank*rng.randf_range(.9,1.08))
		if k%4==1:
			for s in [-1.,1.]:c.at(Vector2(p.x,p.z)).rod(p+Vector3(s*1.4,-2.6,0.),p+Vector3(s*1.4,.7,0.),.15,Color("6a4d33"),6)
	var e=Vector3(x,.7,z-25.)
	var b=c.at(Vector2(e.x,e.z))
	b.box(e,Vector3(8.,.16,3.),plank)
	for s in [-1.,1.]:
		b.rod(e+Vector3(s*3.8,-2.6,1.2),e+Vector3(s*3.8,.9,1.2),.17,Color("6a4d33"),6)
		boat(b,e+Vector3(s*6.4,-.5,.4),Basis(Vector3.UP,PI*.5+s*.1),DOORS[rng.randi()%5])
	c.light(Kit.lamp(b,e+Vector3(-3.4,.1,-.8),Vector3.RIGHT,3.6,.8))

static func boat(b,o:Vector3,turn:Basis,col:Color):
	var rings=[[-2.,.62],[-.8,.86],[.8,.82],[2.2,.08]]
	for k in 3:
		var a=rings[k]
		var c=rings[k+1]
		for s in [-1.,1.]:b.quad(o+turn*Vector3(a[0],.5,s*a[1]),o+turn*Vector3(c[0],.6,s*c[1]),o+turn*Vector3(c[0],-.2,s*c[1]*.5),o+turn*Vector3(a[0],-.2,s*a[1]*.5),col if k!=1 else Color("f0ece0"))
		b.quad(o+turn*Vector3(a[0],.2,-a[1]*.9),o+turn*Vector3(c[0],.25,-c[1]*.9),o+turn*Vector3(c[0],.25,c[1]*.9),o+turn*Vector3(a[0],.2,a[1]*.9),Color("b98d5c"))
	for x in [-1.,.3]:b.box(o+turn*Vector3(x,.42,0.),Vector3(.3,.08,1.5),Color("d8b07a"),turn)
