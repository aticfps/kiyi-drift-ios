extends RefCounted
# Hava üssü: kamuflajlı sığınaklar, savaş jetleri, helikopterler, beyaz radar küreleri, kule,
# nakliye uçağı, askerî kamyonlar, kum torbaları.
const Kit=preload("res://world/kit.gd")
const L=preload("res://world/land.gd")
const CAMO:=[Color("6b7350"),Color("565f42"),Color("8a8262"),Color("4a5240")]
const JET:=[Color("8f9aa3"),Color("6f7b86"),Color("7b8468"),Color("a39a7d")]
const CONCRETE:=Color("a3a096")

static func build(c):
	var rng=c.rng
	var track=c.track
	c.beside([16.,13.],3,2.8,func(q,room,k):
		if room<9.:return false
		if k==0:tower(c,q,minf(room,17.))
		else:radar(c,q,minf(room,12.))
		return true,.3)
	c.beside([30.,28.],2,2.8,func(q,room,_k):
		if room<9.4:return false
		apron(c,q)
		Kit.plane(c.at(q.get_center()),L.xyz(q.get_center(),.1),Basis(Vector3.UP,PI*.5+.2),1.05,CAMO[1],true)
		return true,.7)
	c.beside([22.,17.],8,2.4,func(q,room,k):
		if room<7.6:return false
		shelter(c,q,k)
		return true,.15)
	c.beside([16.,15.],13,2.2,func(q,room,k):
		if room<4.6:return false
		apron(c,q)
		var o=L.xyz(q.get_center(),.1)
		if k%3==2:heli(c,o,Basis(Vector3.UP,.4+k),CAMO[k%4])
		else:
			jet(c.at(q.get_center()),o,Basis(Vector3.UP,-PI*.5+.35*sin(k*2.)),JET[k%4],k)
			service(c,o,rng)
		return true)
	c.beside([13.,10.],9,2.2,func(q,room,k):
		if room<3.6:return false
		camp(c,q,k)
		return true,.85)
	c.pack([[22.,17.],[16.,15.],[12.,9.]],2.6,2.,.7,func(q,room):
		if track.beyond(q.get_center())>40. or not c.apart("base",q.get_center(),14.):return false
		if q.size.x>20. and room>7.6:shelter(c,q,rng.randi()%4)
		elif q.size.x>14. and room>4.6:
			apron(c,q)
			jet(c.at(q.get_center()),L.xyz(q.get_center(),.1),Basis(Vector3.UP,rng.randf()*TAU),JET[rng.randi()%4],rng.randi()%5)
		elif room>3.6:camp(c,q,rng.randi()%3)
		else:return false
		return true)
	c.along_road(6.4,1.2,func(p,out,i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,.2):return
		var b=c.at(q)
		if i%9==4:
			bags(b,p+out*1.,Basis(Vector3.UP.cross(out),Vector3.UP,out),3)
			c.busy.append([q,2.2])
		else:
			b.rod(p,p+Vector3.UP*.36,.1,Kit.DARK,5)
			Kit.glow(b,p+Vector3.UP*.44,Vector3(.24,.2,.24),Color("4fa3ff") if i%2==0 else Color("ffd06a"),Basis.IDENTITY,.9)
			if i%4==0:c.light(p+Vector3.UP*1.2,Color(.5,.7,1.)))
	c.lamps(52.,1.6,8.4)
	c.sponsors(140.,1.7)

static func apron(c,q:Rect2):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	b.box(o,Vector3(q.size.x-.6,.12,q.size.y-.6),Color("8f8e88"))
	var n=int(q.size.x/4.)
	for i in range(1,n):b.box(o+Vector3(-q.size.x*.5+q.size.x*i/n,.07,0.),Vector3(.09,.02,q.size.y-.8),Color("77766f"))
	for i in range(1,int(q.size.y/4.)):b.box(o+Vector3(0.,.07,-q.size.y*.5+i*4.),Vector3(q.size.x-.8,.02,.09),Color("77766f"))
	b.box(o+Vector3(0.,.08,0.),Vector3(.22,.02,q.size.y-2.),Color("e0a82e"))

static func service(c,o:Vector3,rng):
	var b=c.at(Vector2(o.x,o.z))
	b.box(o+Vector3(5.4,.6,3.),Vector3(1.4,.9,2.4),Color("e0b03a"))
	for z in [-.7,.7]:b.rod(o+Vector3(4.6,.3,3.+z),o+Vector3(6.2,.3,3.+z),.3,Color("1c1c1f"),7)
	for i in 3:b.rod(o+Vector3(-5.4,.4+.1*i,2.+i*.7),o+Vector3(-3.4,.4+.1*i,2.+i*.7),.16,[Color("e8e4da"),CAMO[0],Color("e8e4da")][i],7)
	for i in 2:c.person(o+Vector3(rng.randf_range(-4.,4.),0.,5.4),Basis(Vector3.UP,rng.randf()*TAU))

# Savaş jeti: iğne burun, üçgen kanat, çift dikey kuyruk. x öne.
static func jet(b,o:Vector3,turn:Basis,col:Color,look:int):
	var at=func(x:float,y:float,z:float)->Vector3:return o+turn*Vector3(x,y,z)
	var dark=col*.82
	var y=1.75
	b.rod(at.call(1.6,y,0.),at.call(6.,y-.1,0.),.85,col,9,.5)
	b.rod(at.call(6.,y-.1,0.),at.call(8.4,y-.25,0.),.5,Color("4a4f55"),9,.03)
	b.box(at.call(-1.8,y,0.),Vector3(7.4,1.1,2.3),col,turn)
	b.quad(at.call(1.9,y+.56,-1.1),at.call(1.9,y+.56,1.1),at.call(3.4,y+.5,.5),at.call(3.4,y+.5,-.5),col*1.05)
	# Kokpit.
	b.rod(at.call(1.4,y+.75,0.),at.call(3.,y+.85,0.),.5,Color("22303a"),8,.52)
	b.rod(at.call(3.,y+.85,0.),at.call(4.8,y+.3,0.),.52,Color("3a5568"),8,.1)
	for s in [-1.,1.]:
		b.box(at.call(1.4,y-.1,s*1.25),Vector3(2.2,1.,.7),dark,turn)
		b.box(at.call(2.52,y-.1,s*1.25),Vector3(.06,.8,.56),Color("16181c"),turn)
		for h in [0.,.16]:b.quad(at.call(1.6,y+h,s*1.1),at.call(-3.4,y+h,s*5.6),at.call(-4.8,y+h,s*5.6),at.call(-4.4,y+h,s*1.1),(col if h>0. else dark)*(1. if look%2==0 else .96))
		b.quad(at.call(-.4,y+.17,s*2.6),at.call(-2.4,y+.17,s*4.4),at.call(-3.8,y+.17,s*4.2),at.call(-2.6,y+.17,s*2.2),CAMO[look%4] if look%3==0 else col*1.08)
		b.quad(at.call(-4.6,y+.05,s*1.1),at.call(-6.6,y+.05,s*3.1),at.call(-7.5,y+.05,s*3.1),at.call(-6.6,y+.05,s*1.),col)
		var fin=[at.call(-3.6,y+.5,s*.95),at.call(-5.4,y+2.9,s*1.5),at.call(-6.6,y+2.9,s*1.5),at.call(-6.2,y+.5,s*.95)]
		b.quad(fin[0],fin[1],fin[2],fin[3],col)
		b.quad(fin[3],fin[2],fin[1],fin[0],col)
		b.box(at.call(-5.9,y+2.7,s*1.46),Vector3(1.4,.34,.14),[Color("c8372d"),Color("e0a82e"),Color("2f76b8")][look%3],turn)
		b.rod(at.call(-5.4,y,s*.6),at.call(-7.,y,s*.6),.58,Color("4a4f55"),9,.44)
		b.rod(at.call(-3.8,y-.1,s*5.7),at.call(-1.2,y-.1,s*5.7),.13,Color("e8e4da"),6,.05)
		b.rod(at.call(-3.4,y-.42,s*3.4),at.call(-.6,y-.42,s*3.4),.18,Color("e8e4da"),6,.05)
		b.box(at.call(-2.8,y+.18,s*3.6),Vector3(.8,.02,.8),Color("c8372d") if look%3!=1 else Color("e8e4da"),turn)
	for w in [[4.4,0.],[-2.2,1.2],[-2.2,-1.2]]:
		b.rod(at.call(w[0],.3,w[1]),at.call(w[0],y-.4,w[1]),.08,Kit.STEEL,5)
		b.rod(at.call(w[0],.34,w[1]-.12),at.call(w[0],.34,w[1]+.12),.34,Color("1c1c1f"),8)

# Sığınak: toprak örtülü tonoz, içinde jetin burnu; kapıları yana açık.
static func shelter(c,q:Rect2,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var long_=q.size.y-5.
	var r=(q.size.x-3.4)*.5
	var n=10
	var z0=-q.size.y*.5+.8
	b.box(o+Vector3(0.,.04,z0+long_*.5+2.),Vector3(r*2.-.6,.1,long_+4.),Color("8f8e88"))
	for i in n:
		var a=PI*i/n
		var e=PI*(i+1)/n
		var u=Vector3(-cos(a)*r,sin(a)*r*.68,0.)
		var v=Vector3(-cos(e)*r,sin(e)*r*.68,0.)
		for j in 3:
			var za=z0+long_*j/3.
			var zb=z0+long_*(j+1)/3.
			b.quad(o+u+Vector3(0.,0.,zb),o+u+Vector3(0.,0.,za),o+v+Vector3(0.,0.,za),o+v+Vector3(0.,0.,zb),CAMO[int(absf(sin(i*.7+j*1.9+k*2.3)+cos(i*1.9-j*.8))*2.4)%4])
		var f=Vector3(0.,0.,z0+long_)
		b.quad(o+u+f,o+v+f,o+v*.86+f,o+u*.86+f,CONCRETE)
		b.quad(o+u*.86+f,o+v*.86+f,o+v*.86+f-Vector3(0.,0.,long_*.6),o+u*.86+f-Vector3(0.,0.,long_*.6),Color("55564f"))
		b.tri(o+f-Vector3(0.,0.,long_*.6),o+u*.86+f-Vector3(0.,0.,long_*.6),o+v*.86+f-Vector3(0.,0.,long_*.6),Color("23262a"))
	for s in [-1.,1.]:
		b.box(o+Vector3(s*(r-.3),2.2,z0+long_+1.3),Vector3(.5,4.4,2.6),CAMO[(k+1)%4]*1.05)
		b.box(o+Vector3(s*(r-.3),3.6,z0+long_+1.3),Vector3(.56,.4,2.62),Color("e0a82e"))
	Kit.glow(b,o+Vector3(0.,r*.52,z0+long_-1.),Vector3(3.,.14,.4),Color("fff1cf"),Basis.IDENTITY,.7)
	jet(b,o+Vector3(0.,.1,z0+long_-1.6),Basis(Vector3.UP,-PI*.5),JET[k%4],k)
	Kit.words(b,str(k+1),o+Vector3(0.,r*.68+.3,z0+long_+.1),1.2,Color("e8e4da"))
	c.light(o+Vector3(0.,2.8,z0+long_+2.),Color(1.,.92,.74))

static func heli(c,o:Vector3,turn:Basis,col:Color):
	var b=c.at(Vector2(o.x,o.z))
	var at=func(x:float,y:float,z:float)->Vector3:return o+turn*Vector3(x,y,z)
	b.rod(o+Vector3.UP*.08,o+Vector3.UP*.1,5.4,Color("e8e4da"),18)
	b.rod(o+Vector3.UP*.09,o+Vector3.UP*.12,5.,Color("8f8e88"),18)
	b.box(at.call(.4,1.8,0.),Vector3(4.6,2.,2.),col,turn)
	b.rod(at.call(2.6,1.7,0.),at.call(4.4,1.5,0.),1.05,Color("2a3a44"),9,.5)
	b.box(at.call(.4,3.,0.),Vector3(3.2,.7,1.3),col*.9,turn)
	b.rod(at.call(-1.8,2.3,0.),at.call(-7.2,2.7,0.),.6,col,8,.22)
	b.quad(at.call(-6.4,2.8,.05),at.call(-7.6,4.6,.05),at.call(-8.2,4.6,.05),at.call(-7.4,2.6,.05),col)
	b.quad(at.call(-7.4,2.6,-.05),at.call(-8.2,4.6,-.05),at.call(-7.6,4.6,-.05),at.call(-6.4,2.8,-.05),col)
	b.box(at.call(-7.6,3.9,.3),Vector3(.12,2.2,.08),Kit.DARK,turn*Basis(Vector3.BACK,.6))
	for s in [-1.,1.]:
		b.rod(at.call(-1.4,.3,s*1.2),at.call(2.4,.3,s*1.2),.09,Kit.DARK,5)
		for x in [-.8,1.6]:b.rod(at.call(x,.3,s*1.2),at.call(x,1.,s*.8),.07,Kit.DARK,4)
		b.box(at.call(.2,2.,s*1.02),Vector3(1.6,1.2,.05),Color("2a3a44"),turn)
		b.box(at.call(-1.2,1.8,s*1.04),Vector3(.7,.7,.04),Color("e8e4da"),turn)
	b.rod(at.call(.2,3.3,0.),at.call(.2,3.8,0.),.16,Kit.DARK,6)
	var node=Node3D.new()
	node.position=at.call(.2,3.85,0.)
	node.rotation.x=-PI*.5
	c.add_child(node)
	var w=c.batch()
	for k in 4:w.box(Basis(Vector3.BACK,PI*.5*k)*Vector3(2.8,0.,0.),Vector3(5.4,.34,.05),Kit.DARK,Basis(Vector3.BACK,PI*.5*k))
	w.put(node,c.objects)
	c.spinners.append([node,3.4 if int(o.x)%2==0 else 0.])

static func tower(c,q:Rect2,high:float):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	Kit.block(b,o+Vector3(0.,0.,-.6),Vector3(13.,4.,8.6),Color("b9b4a4"),Kit.OFFICE,rng)
	var t=o+Vector3(-2.6,0.,-1.6)
	b.rod(t+Vector3.UP*3.,t+Vector3.UP*(high-3.4),1.9,Color("cfcabb"),8,1.6)
	for i in 3:b.rod(t+Vector3.UP*(5.+i*2.2),t+Vector3.UP*(5.5+i*2.2),1.94,Color("c8402c"),8,-1.,false)
	b.rod(t+Vector3.UP*(high-3.6),t+Vector3.UP*(high-3.1),3.2,Color("cfcabb"),8)
	b.rod(t+Vector3.UP*(high-3.1),t+Vector3.UP*(high-1.2),2.5,Color("2a4654"),8,2.9)
	for i in 8:
		var a=TAU*(i+.5)/8.
		Kit.glow(b,t+Vector3(cos(a)*2.55,high-2.2,sin(a)*2.55),Vector3(1.2,.9,.1),Color("9fd8e0"),Basis(Vector3.UP,PI*.5-a),.4)
	b.rod(t+Vector3.UP*(high-1.2),t+Vector3.UP*(high-.8),3.3,Color("d8d3c4"),8)
	b.rod(t+Vector3.UP*(high-.8),t+Vector3.UP*(high+1.4),.07,Kit.STEEL,4)
	Kit.glow(b,t+Vector3.UP*(high+1.5),Vector3(.3,.3,.3),Color("ff4632"),Basis.IDENTITY,.9)
	Kit.truck(b,o+Vector3(2.,0.,5.),Basis.IDENTITY,CAMO[0],CAMO[1])

# Radar küreleri: çokyüzlü beyaz kubbeler ve dönen çanak.
static func radar(c,q:Rect2,high:float):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	for k in 2:
		var r=[3.4,2.4][k]
		var p=o+[Vector3(-3.4,0.,-1.6),Vector3(4.,0.,-2.6)][k]
		b.rod(p,p+Vector3.UP*(r*.9),r*.8,Color("b9b4a4"),10)
		var m=p+Vector3.UP*(r*1.5)
		for j in 6:
			var a=-PI*.32+PI*.82*j/6.
			var e=-PI*.32+PI*.82*(j+1)/6.
			for i in 12:
				var u=TAU*(i+.5*(j%2))/12.
				var v=TAU*(i+1+.5*(j%2))/12.
				var f=func(h:float,w:float)->Vector3:return m+Vector3(cos(w)*cos(h),sin(h),sin(w)*cos(h))*r
				b.quad(f.call(a,u),f.call(e,u),f.call(e,v),f.call(a,v),Color("f0eee6")*(1. if (i+j)%2==0 else .92))
	var t=o+Vector3(2.4,0.,3.2)
	Kit.lattice(b,t,t+Vector3.UP*(high*.4),1.,Color("c8402c"))
	var node=Node3D.new()
	node.position=t+Vector3.UP*(high*.4+.2)
	node.rotation.x=-PI*.5
	c.add_child(node)
	var w=c.batch()
	for i in 7:
		var x=-2.4+i*.8
		w.box(Vector3(x,-.5+.12*x*x*.3,.9),Vector3(.76,.08,1.5),Color("d8d3c4") if i%2==0 else Color("c8402c"),Basis(Vector3.BACK,.18*x*.5))
	w.rod(Vector3(0.,0.,0.),Vector3(0.,0.,.7),.2,Kit.STEEL,6)
	w.put(node,c.objects)
	c.spinners.append([node,.8])

static func bags(b,o:Vector3,t:Basis,rows:int):
	for r in rows:
		for i in 5-r%2:b.box(o+t*Vector3((i-(4-r%2)*.5)*.82,.18+r*.32,.06*(i%2)),Vector3(.8,.32,.5),Color("b5a27a")*(1.-.05*((i+r)%3)),t)

# Çadırlar, kamyonlar, variller, kum torbalı mevzi.
static func camp(c,q:Rect2,k:int):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	if k%3==0:
		for i in 2:
			var p=o+Vector3(-3.1+i*6.2,0.,-.6)
			var n=8
			for j in n:
				var a=PI*j/n
				var e=PI*(j+1)/n
				for h in 3:b.quad(p+Vector3(-cos(a)*2.6,sin(a)*2.5,-3.4+h*2.2+2.2),p+Vector3(-cos(a)*2.6,sin(a)*2.5,-3.4+h*2.2),p+Vector3(-cos(e)*2.6,sin(e)*2.5,-3.4+h*2.2),p+Vector3(-cos(e)*2.6,sin(e)*2.5,-3.4+h*2.2+2.2),CAMO[int(absf(sin(j*.8+h*2.1+i*3.)+cos(j*1.7-h))*2.4)%4])
				b.tri(p+Vector3(0.,0.,3.2),p+Vector3(-cos(a)*2.6,sin(a)*2.5,3.2),p+Vector3(-cos(e)*2.6,sin(e)*2.5,3.2),CAMO[1])
			b.box(p+Vector3(0.,1.,3.24),Vector3(1.5,2.,.06),Color("23262a"))
		bags(b,o+Vector3(0.,0.,3.9),Basis.IDENTITY,2)
	elif k%3==1:
		for i in 2:
			var p=o+Vector3(0.,0.,-2.4+i*4.4)
			var t=Basis(Vector3.UP,PI*i+.06)
			for x in [2.4,-1.2,-2.4]:
				for s in [-1.,1.]:b.rod(p+t*Vector3(x,.55,s*.9),p+t*Vector3(x,.55,s*1.2),.55,Color("1c1c1f"),8)
			b.box(p+t*Vector3(0.,1.,0.),Vector3(6.8,.4,1.8),CAMO[3],t)
			b.box(p+t*Vector3(2.5,1.9,0.),Vector3(1.7,1.5,2.),CAMO[0],t)
			b.box(p+t*Vector3(2.9,2.2,0.),Vector3(1.,.6,2.04),Color("1f2a33"),t)
			b.box(p+t*Vector3(-1.1,2.1,0.),Vector3(4.2,1.8,2.2),CAMO[2-i],t)
			for r in 4:b.box(p+t*Vector3(-2.7+r*1.05,3.05,0.),Vector3(.1,.12,2.24),CAMO[1],t)
	else:
		for i in 14:
			var p=o+Vector3(-4.4+(i%7)*.85,0.,-1.6+.9*int(i/7.))
			b.rod(p,p+Vector3.UP*1.05,.36,[Color("4a5a42"),Color("a5402f"),Color("4a5a42")][i%3],8)
		for i in 3:
			b.box(o+Vector3(3.4,.4+.75*(i%2),-1.8+i*1.3),Vector3(2.6,.72,1.1),CAMO[(i+1)%4])
			b.box(o+Vector3(3.4,.8+.75*(i%2),-1.8+i*1.3),Vector3(.2,.08,1.14),Color("e0a82e"))
		b.rod(o+Vector3(-4.,0.,2.8),o+Vector3(-4.,5.,2.8),.08,Color("e8e4da"),5)
		c.flag(o+Vector3(-4.,0.,2.8),5.2,Color("c8402c"))
