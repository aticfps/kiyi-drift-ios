extends RefCounted
# Havaalanı: yolcu uçakları, hangarlar, kule, terminal, pist ışıkları, yer araçları.
const Kit=preload("res://world/kit.gd")
const L=preload("res://world/land.gd")
const TAILS:=[Color("c8372d"),Color("1f5f8f"),Color("e0a02e"),Color("2f8f7a"),Color("6a4a8c")]

static func build(c):
	var rng=c.rng
	var track=c.track
	# Pist ışıkları: kenarlarda beyaz, dar taksi yolunda mavi.
	c.along_road(7.5,-1.6,func(p,_out,i):
		var q=Vector2(p.x,p.z)
		var wide=track.halves[maxi(0,track.nearest(q))]>9.
		var b=c.at(q)
		b.box(p+Vector3.UP*.04,Vector3(.34,.1,.34),Color("5b6066"))
		Kit.glow(b,p+Vector3.UP*.12,Vector3(.22,.1,.22),(Color("fff0c8") if i%4!=0 else Color("ff5a3c")) if wide else Color("4f8dff"),Basis.IDENTITY,.8),true)
	var done=[0,0,0]
	# Önce terminal ve hangarlar, sonra uçaklar.
	c.pack([[58.,18.]],4.,4.,1.,func(q,room):
		if done[0]>0 or room<11.:return false
		done[0]=1
		terminal(c,q)
		return true,17.)
	c.pack([[28.,22.]],3.4,4.,.22,func(q,room):
		if done[1]>=8 or room<9.5 or not c.apart("hangar",q.get_center(),46.):return false
		done[1]+=1
		hangar(c,q,done[1])
		return true,20.)
	c.pack([[30.,29.],[23.,22.]],1.6,1.5,.5,func(q,room):
		var big=q.size.x>25.
		var k=1. if big else .74
		if room<9.*k or done[2]>=26:return false
		done[2]+=1
		var p=q.get_center()
		var o=L.xyz(p)
		var b=c.at(p)
		b.box(o+Vector3.UP*.02,Vector3(q.size.x-1.,.14,q.size.y-1.),Color("6f7277"))
		for z in int(q.size.y/5.):b.box(o+Vector3(0.,.1,-q.size.y*.5+2.5+z*5.),Vector3(q.size.x-1.,.02,.1),Color("5d6066"))
		b.box(o+Vector3.UP*.1,Vector3(q.size.x-3.,.03,.26),Color("e0a92e"))
		var turn=Basis(Vector3.UP,(0. if rng.randf()<.5 else PI)+rng.randf_range(-.16,.16))
		Kit.plane(b,o+Vector3.UP*.1+turn.x*1.6*k,turn,k,TAILS[done[2]%TAILS.size()],not big and done[2]%2==0)
		service(c,o,q.size,turn)
		return true,24.)
	# Küçük alanlar: yakıt depoları, rüzgâr tulumu, radar, araçlar.
	c.pack([[11.,9.]],2.6,8.,.3,func(q,room):
		var p=q.get_center()
		if room<4.:return false
		var o=L.xyz(p)
		var b=c.at(p)
		var roll=rng.randf()
		if roll<.35:
			b.box(o,Vector3(11.,.16,9.),Color("6f7277"))
			for x in [-1.,1.]:b.rod(o+Vector3(x*2.8,1.6,-3.4),o+Vector3(x*2.8,1.6,3.4),1.3,Color("e6e2d8"),10)
		elif roll<.7:
			b.rod(o,o+Vector3.UP*4.6,.07,Color("e6e2d8"),5)
			for i in 5:b.rod(o+Vector3(i*.62,4.5-i*.08,0.),o+Vector3((i+1)*.62,4.42-i*.08,0.),.42-i*.05,Color("ff6a2c") if i%2==0 else Color("f1ece0"),7,.37-i*.05,false)
		else:
			b.box(o+Vector3.UP*1.1,Vector3(3.,2.2,3.),Color("d8d3c4"))
			for x in 4:b.box(o+Vector3(-1.2+x*.8,1.1,1.52),Vector3(.4,2.2,.05),Color("d9542f"))
			b.rod(o+Vector3.UP*2.2,o+Vector3.UP*3.2,.2,Kit.STEEL,6)
			var dish=Node3D.new()
			dish.position=o+Vector3.UP*3.4
			dish.rotation.x=PI*.5
			c.add_child(dish)
			var d=c.batch()
			d.box(Vector3(0.,0.,0.),Vector3(3.6,.3,1.1),Color("d9542f"))
			d.put(dish,c.objects)
			c.spinners.append([dish,1.3])
		return true)
	c.lamps(58.,1.2,8.)
	c.sponsors(70.,1.3)

static func terminal(c,q:Rect2):
	var rng=c.rng
	var p=q.get_center()
	var b=c.at(p)
	var o=L.xyz(p,-.1)
	Kit.block(b,o,Vector3(q.size.x,6.6,13.),Color("cfcabf"),Kit.GLASS,rng,Basis.IDENTITY,Color("8a8f92"))
	b.box(o+Vector3(0.,6.9,2.),Vector3(q.size.x+2.,.4,18.),Color("e4e0d4"))
	for i in 9:b.rod(o+Vector3(-q.size.x*.5+2.+i*6.7,0.,9.),o+Vector3(-q.size.x*.5+2.+i*6.7,6.8,9.),.2,Color("e4e0d4"),6)
	Kit.board(b,o+Vector3(-8.,7.,6.),["LARKMOOR",Color("1c2a34"),Color("ffe2a8")],2.2,Basis.IDENTITY,.6,.6,true)
	# Kule.
	var t=o+Vector3(q.size.x*.5-5.,0.,-2.)
	b.rod(t,t+Vector3.UP*14.,2.1,Color("d8d3c4"),8,1.6)
	b.rod(t+Vector3.UP*14.,t+Vector3.UP*15.,2.2,Color("8f959a"),8,3.2)
	var had=b.tag
	b.tag=Vector2(Kit.LIGHT,.4)
	b.rod(t+Vector3.UP*15.,t+Vector3.UP*17.2,3.1,Color("9fd0c4"),8,3.5,false)
	b.tag=had
	b.rod(t+Vector3.UP*17.2,t+Vector3.UP*17.7,3.8,Color("e4e0d4"),8)
	b.rod(t+Vector3.UP*17.7,t+Vector3.UP*21.,.09,Color("d9542f"),5)

static func hangar(c,q:Rect2,i:int):
	var p=q.get_center()
	var b=c.at(p)
	var o=L.xyz(p,-.1)
	var col=[Color("8fa0a8"),Color("a3785a"),Color("7d8f78"),Color("b0a894"),Color("6f8290")][i%5]
	var w=q.size.x-2.
	var d=q.size.y-6.
	b.box(o+Vector3(0.,.1,0.),Vector3(q.size.x,.16,q.size.y),Color("6f7277"))
	# Beşik dam.
	var n=9
	var last=Vector3.ZERO
	for k in n+1:
		var a=PI*k/n
		var v=Vector3(-cos(a)*w*.5,sin(a)*7.6,0.)
		if k>0:
			b.quad(o+last+Vector3(0.,0.,d*.5),o+v+Vector3(0.,0.,d*.5),o+v-Vector3(0.,0.,d*.5),o+last-Vector3(0.,0.,d*.5),col*(1. if k%2==0 else .93))
			for s in [-1.,1.]:b.tri(o+last+Vector3(0.,0.,s*d*.5),o+v+Vector3(0.,0.,s*d*.5),o+Vector3(0.,0.,s*d*.5),col*.82)
		last=v
	var f=o+Vector3(0.,0.,d*.5+.1)
	b.box(f+Vector3.UP*2.4,Vector3(w*.62,4.8,.1),Color("22262b"))
	Kit.glow(b,f+Vector3(0.,4.5,.1),Vector3(w*.58,.16,.08),Color("ffe2a8"),Basis.IDENTITY,.6)
	for s in [-1.,1.]:b.box(f+Vector3(s*w*.39,2.4,.12),Vector3(w*.16,4.8,.12),col*1.1)
	Kit.words(b,str(i),f+Vector3(0.,6.1,.1),1.4,Color("efece2"))
	Kit.plane(b,f+Vector3(0.,.1,1.6),Basis(Vector3.UP,-PI*.5),.36,TAILS[i%5],true)

# Uçağın yanındaki araçlar: merdiven, yakıt kamyonu, bagaj katarı.
static func service(c,o:Vector3,s:Vector2,turn:Basis):
	var rng=c.rng
	var b=c.at(Vector2(o.x,o.z))
	var side=-1. if rng.randf()<.5 else 1.
	var at=o+turn*Vector3(4.,.1,side*4.2)
	for i in 6:b.box(at+turn*Vector3(0.,.25+i*.36,-side*i*.42),Vector3(1.4,.12,.5),Color("e6e2d8"),turn)
	b.box(at+turn*Vector3(0.,.5,side*.6),Vector3(1.6,.7,2.),Color("d8a13a"),turn)
	at=o+turn*Vector3(-3.,.1,-side*minf(s.y*.36,8.))
	b.box(at+turn*Vector3(2.2,1.,0.),Vector3(1.5,1.5,1.9),Color("d9542f"),turn)
	b.rod(at+turn*Vector3(-2.6,1.4,0.),at+turn*Vector3(1.2,1.4,0.),.85,Color("e6e2d8"),9)
	for x in [2.2,-.4,-1.8]:
		for z in [-.8,.8]:b.rod(at+turn*Vector3(x,.36,z-.1),at+turn*Vector3(x,.36,z+.1),.36,Color("1c1c1f"),7)
	for i in 4:
		var p=o+turn*Vector3(-6.+i*2.1,.1,side*minf(s.y*.4,9.))
		b.box(p+Vector3.UP*.5,Vector3(1.6,.2,1.1),Color("5b6066"),turn)
		b.box(p+Vector3.UP*.85,Vector3(1.2,.5,.8),Kit.COATS[rng.randi()%Kit.COATS.size()],turn)
