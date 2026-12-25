extends RefCounted
# Çay terasları: yamacı izleyen budanmış çay sıraları, taş duvarlı basamaklar, kazıklı bambu evler,
# kurutma tepsileri, hasır şapkalı toplayıcılar, mandalar, su çarkı, dev çaydanlık.
const Kit=preload("res://world/kit.gd")
const L=preload("res://world/land.gd")
const Resort=preload("res://race/sites/resort.gd")
const Lantern=preload("res://race/sites/lantern.gd")
const Temple=preload("res://race/sites/temple.gd")
const LEAF:=[Color("5f9a3e"),Color("6daa46"),Color("528a38"),Color("7ab64e")]
const WOOD:=[Color("a37c4c"),Color("8d6a40"),Color("b99058")]
const STRAW:=Color("d8bc78")
const JADE:=Color("5fb89a")
const STONE:=[Color("8a8a80"),Color("7a7c74"),Color("98968a")]
const CLOTH:=[Color("c8403a"),Color("3f6fa0"),Color("e0a03a"),Color("8a4a8a"),Color("e8e2d2")]

static func build(c):
	var rng=c.rng
	var track=c.track
	c.beside([14.,13.],2,2.6,func(q,room,k):
		if room<7. or Resort.rise(q)>4.:return false
		teapot(c,q,minf(room,12.),k)
		return true,.2,61)
	c.beside([15.,12.],7,2.6,func(q,room,k):
		if room<6. or Resort.rise(q)>4.5:return false
		house(c,q,minf(room,9.),k)
		return true,.5,31)
	c.beside([12.,11.],2,2.6,func(q,room,k):
		if room<6. or Resort.rise(q)>4.:return false
		wheel(c,q,minf(room,8.),k)
		return true,.8,61)
	c.beside([13.,9.],4,2.6,func(q,room,k):
		if room<3. or Resort.rise(q)>3.:return false
		trays(c,q,k)
		return true,.05,31)
	c.beside([20.,14.],16,2.4,func(q,room,k):
		if room<1.6 or Resort.rise(q)>9.:return false
		rows(c,q,k)
		return true,.35,31)
	var n=[0]
	c.pack([[18.,13.],[11.,9.],[9.,7.]],1.6,2.2,.5,func(q,room):
		if room<1.6 or track.beyond(q.get_center())>40. or Resort.rise(q)>9.:return false
		n[0]+=1
		if q.size.x<10. and room>2.6 and n[0]%6==0 and Resort.rise(q)<2.6:buffalo(c,q,n[0])
		elif q.size.x<12. and room>5. and n[0]%5==0 and Resort.rise(q)<3.6:hut(c,q,n[0])
		else:rows(c,q,n[0])
		return true)
	Temple.bamboo(c)
	c.along_road(24.,1.4,func(p,out,_i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,.6):return
		var b=c.at(q)
		b.rod(p-Vector3.UP*.2,p+Vector3.UP*3.6,.1,WOOD[1],6)
		b.rod(p+Vector3.UP*3.4,p+Vector3.UP*3.6-out*1.1,.07,WOOD[1],5)
		Lantern.lamp(b,p+Vector3.UP*2.9-out*1.1,.4,Color("ffd27a"))
		c.light(p+Vector3.UP*2.8-out*1.1,Color(1.,.8,.48))
		c.busy.append([q,.7]))
	c.along_road(9.,2.,func(p,out,i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,1.2):return
		var b=c.at(q)
		var t=Basis(Vector3.UP.cross(out),Vector3.UP,out)
		match i%5:
			0,3:
				for k in 3:basket(b,p+t*Vector3(k*1.-1.,0.,.2*(k%2)),k==1)
			1:
				for k in 2:picker(c,p+t*Vector3(k*1.2-.6,0.,.2),Basis(t.x,Vector3.UP,-out),i+k)
			2:
				for k in 5:b.box(p+t*Vector3(rng.randf_range(-1.4,1.4),.24,rng.randf_range(-.5,.6)),Vector3(1.1,.8,.9)*rng.randf_range(.6,1.1),STONE[k%3],Basis(Vector3(.2,1.,.1).normalized(),k*1.4))
			_:
				# Bez flamalar.
				b.rod(p,p+Vector3.UP*3.6,.07,WOOD[0],5)
				b.box(p+t.x*.36+Vector3.UP*2.4,Vector3(.66,2.2,.05),CLOTH[i%4],t)
				Kit.words(b,"TEA",p+t.x*.36+Vector3.UP*2.8-out*.05,.24,CLOTH[4],Basis(Vector3.UP.cross(-out),Vector3.UP,-out))
		c.busy.append([q,1.3]))
	c.sponsors(140.,1.3)

static func basket(b,p:Vector3,full:bool):
	b.rod(p,p+Vector3.UP*.8,.32,STRAW*.86,9,.5)
	for y in [.24,.52]:b.rod(p+Vector3.UP*y,p+Vector3.UP*(y+.07),.48,WOOD[1],9,-1.,false)
	b.rod(p+Vector3.UP*.76,p+Vector3.UP*(1.1 if full else .84),.46,LEAF[0],8,.16)

static func hat(b,p:Vector3):b.rod(p+Vector3.UP*1.6,p+Vector3.UP*2.02,.56,STRAW,10,.03)

static func picker(c,p:Vector3,t:Basis,k:int):
	var b=c.at(Vector2(p.x,p.z))
	c.person(p,t)
	hat(b,p)
	b.rod(p-t.z*.42+Vector3.UP*.6,p-t.z*.42+Vector3.UP*1.2,.2,STRAW*.8,7,.3)
	b.rod(p-t.z*.42+Vector3.UP*1.16,p-t.z*.42+Vector3.UP*1.32,.28,LEAF[k%4],6,.1)

# Budanmış çay sıraları: her sıra yamacı izler; aralarda toprak yol, alt kıyıda taş duvar.
static func rows(c,q:Rect2,k:int):
	var rng=c.rng
	var b=c.at(q.get_center())
	var n=int((q.size.y-.6)/1.75)
	var m=ceili(q.size.x/2.4)
	var w=(q.size.x-.6)/m
	for j in n:
		var z=q.position.y+1.+j*1.75
		var skip=rng.randi()%m if j%3==1 else -1
		for i in m:
			if i==skip:
				picker(c,L.xyz(Vector2(q.position.x+.3+(i+.5)*w,z)),Basis(Vector3.UP,PI*(j%2)),i+j)
				continue
			var x0=q.position.x+.3+i*w
			var a=L.xyz(Vector2(x0,z))
			var e=L.xyz(Vector2(x0+w,z))
			var d=(e-a).normalized()
			var t=Basis(d,Vector3.BACK.cross(d).normalized(),Vector3.BACK)
			var g=LEAF[(j+k)%4]*(1.+.07*((i+j)%2))
			var run=a.distance_to(e)+.04
			b.box((a+e)*.5+Vector3.UP*.4,Vector3(run,1.,1.05),g*.72,t)
			b.box((a+e)*.5+Vector3.UP*.94,Vector3(run,.26,.8),g,t)
			for h in 2:b.box(a.lerp(e,.25+.5*h)+Vector3(0.,1.08,.16*(h*2-1)),Vector3(.5,.16,.4),LEAF[3]*1.08,t*Basis(Vector3.UP,.6*h+i))
	for i in m:
		var x=q.position.x+.3+(i+.5)*w
		var p=L.xyz(Vector2(x,q.end.y-.1))
		b.box(p+Vector3.UP*.1,Vector3(w,.9,.4),STONE[i%3])
		b.box(p+Vector3(.3*((i%2)*2-1),.5,.02),Vector3(w*.5,.16,.46),STONE[(i+1)%3]*1.1)

static func legs(b,o:Vector3,w:float,d:float,y:float):
	for x in [-1.,0.,1.]:
		for z in [-1.,1.]:
			var p=o+Vector3(x*w*.5,0.,z*d*.5)
			var g=L.y(Vector2(p.x,p.z))-.4
			b.rod(Vector3(p.x,g,p.z),Vector3(p.x,o.y+y,p.z),.16,WOOD[1],6)

# Kazıklar üstünde bambu ev: örgü duvar, kıvrık dam, veranda, merdiven.
static func house(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=c.pad(q)-Vector3.UP*.2
	var w=q.size.x-4.
	var d=q.size.y-4.6
	legs(b,o,w+1.,d+1.6,1.2)
	b.box(o+Vector3(0.,1.2,.2),Vector3(w+2.,.24,d+3.),WOOD[0])
	var h=minf(high-3.4,3.2)
	b.box(o+Vector3(0.,1.3+h*.5,-.6),Vector3(w,h,d),STRAW)
	var z=-.6+d*.5
	for i in int(w/.5):b.box(o+Vector3(-w*.5+.25+i*.5,1.3+h*.5,z+.03),Vector3(.1,h,.05),WOOD[2] if i%2==0 else WOOD[0])
	for y in [1.5,1.3+h*.62]:b.box(o+Vector3(0.,y,z+.06),Vector3(w,.12,.06),WOOD[1])
	for i in 3:
		var x=(i-1)*w*.32
		b.box(o+Vector3(x,1.3+h*.46,z+.08),Vector3(1.5,h*.84 if i==1 else h*.5,.08),WOOD[1])
		Kit.glow(b,o+Vector3(x,1.3+h*.48,z+.13),Vector3(1.2,h*.7 if i==1 else h*.38,.06),Color("ffd68a"),Basis.IDENTITY,.6)
	# Enine kıvrık çatı.
	Temple.roof(b,o+Vector3(0.,1.3+h,-.3),w*.5+1.4,d*.5+1.8,minf(high-h-1.8,2.4),[Color("4f6a5a"),Color("6a5a4a"),Color("3f6a78")][k%3])
	for i in 5:b.rod(o+Vector3(-w*.5-.6+i*(w+1.2)*.25,1.3,z+1.9),o+Vector3(-w*.5-.6+i*(w+1.2)*.25,1.3+h+.2,z+1.9),.09,WOOD[1],5)
	b.box(o+Vector3(0.,2.1,z+1.94),Vector3(w+1.2,.1,.1),WOOD[1])
	for s in [-1.,1.]:Lantern.lamp(b,o+Vector3(s*w*.34,1.+h,z+2.),.36,Color("ff8a4a") if k%2==0 else Color("ffd27a"))
	for i in 4:b.box(o+Vector3(w*.5+.2,1.-.32*i,z+2.4+.45*i),Vector3(1.8,.14,.5),WOOD[2])
	basket(b,o+Vector3(-w*.3,1.32,z+1.2),true)
	picker(c,o+Vector3(-w*.1,1.32,z+1.3),Basis.IDENTITY,k)
	c.light(o+Vector3(0.,2.8,z+3.),Color(1.,.76,.44))

static func hut(c,q:Rect2,k:int):
	# Çay molası çardağı.
	var b=c.at(q.get_center())
	var o=c.pad(q)-Vector3.UP*.1
	legs(b,o,5.,4.,.4)
	b.box(o+Vector3.UP*.4,Vector3(6.4,.2,5.4),WOOD[0])
	for x in [-2.6,2.6]:
		for z in [-2.,2.]:b.rod(o+Vector3(x,.4,z),o+Vector3(x,3.,z),.1,WOOD[1],6)
	b.rod(o+Vector3.UP*2.9,o+Vector3.UP*4.6,4.2,STRAW,8,.2)
	b.rod(o+Vector3.UP*2.76,o+Vector3.UP*2.94,4.3,STRAW*.7,8)
	b.box(o+Vector3.UP*.9,Vector3(2.4,.14,1.4),WOOD[1])
	small_pot(b,o+Vector3(-.3,1.,0.),.34,JADE)
	for s in 3:b.rod(o+Vector3(.4+.3*s,.98,.3-.3*s),o+Vector3(.4+.3*s,1.12,.3-.3*s),.1,CLOTH[4],6)
	for s in [-1.,1.]:c.person(o+Vector3(s*1.7,.5,.2),Basis(Vector3.UP,-s*PI*.5))
	c.light(o+Vector3(0.,2.4,2.4),Color(1.,.8,.5)*.8)

static func small_pot(b,p:Vector3,r:float,col:Color):
	b.rod(p,p+Vector3.UP*r,r*.7,col,9,r)
	b.rod(p+Vector3.UP*r,p+Vector3.UP*r*1.6,r,col,9,r*.4)
	b.rod(p+Vector3(r*.8,r*.7,0.),p+Vector3(r*1.7,r*1.6,0.),r*.24,col,5,r*.12)

# Dev çaydanlık: yeşim gövde, bambu sap, fincana akan çay, ağzında buhar.
static func teapot(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=c.pad(q)-Vector3.UP*.2
	var s=high/10.
	var col=[JADE,Color("3f6fa0")][k%2]
	b.box(o-Vector3.UP*.6,Vector3(q.size.x-1.4,1.8,q.size.y-2.),STONE[0])
	b.box(o+Vector3.UP*.34,Vector3(q.size.x-1.,.2,q.size.y-1.6),STONE[2])
	var m=o+Vector3(-1.6*s,.4,-.6)
	var had=[1.6,0.]
	for e in [[2.6,.7],[3.2,1.9],[3.2,3.],[2.5,4.2],[1.5,4.8]]:
		b.rod(m+Vector3.UP*had[1]*s,m+Vector3.UP*e[1]*s,had[0]*s,col*(1.+.03*e[1]),18,e[0]*s,false)
		had=e
	b.rod(m+Vector3.UP*4.7*s,m+Vector3.UP*5.3*s,1.6*s,col*.86,16,.7*s)
	b.rod(m+Vector3.UP*5.3*s,m+Vector3.UP*5.9*s,.36*s,Color("e8c060"),9)
	b.rod(m+Vector3.UP*2.3*s,m+Vector3.UP*2.6*s,3.24*s,CLOTH[4],18,-1.,false)
	for i in 9:
		var a=.2+i*.33
		b.box(m+Vector3(cos(a)*3.22,1.7+.2*sin(i*2.),sin(a)*3.22)*s,Vector3(.7,.5,.12)*s,LEAF[i%4],Basis(Vector3.UP,PI*.5-a)*Basis(Vector3.BACK,.5*sin(i)))
	b.rod(m+Vector3(2.7,2.,0.)*s,m+Vector3(4.2,3.4,0.)*s,.7*s,col,9,.46*s)
	b.rod(m+Vector3(4.2,3.4,0.)*s,m+Vector3(5.1,4.7,0.)*s,.46*s,col*1.05,9,.34*s)
	var from=m+Vector3(2.2,4.2,0.)*s
	for i in 9:
		var a=.4+(PI-.8)*(i+1)/9.
		var e=m+Vector3(cos(a)*2.5,4.2+sin(a)*4.6,0.)*s
		if i==0:from=m+Vector3(cos(.4)*2.5,4.2+sin(.4)*4.6,0.)*s
		b.rod(from,e,.26*s,WOOD[2] if i%2==0 else WOOD[0],7)
		from=e
	# Çay akıntısı ve fincan.
	var cup=m+Vector3(6.,0.,1.)*s
	b.rod(m+Vector3(5.1,4.6,0.)*s,m+Vector3(5.8,3.4,.6)*s,.16*s,Color("a8702a"),6)
	b.rod(m+Vector3(5.8,3.4,.6)*s,cup+Vector3.UP*1.2*s,.14*s,Color("b87c30"),6)
	b.rod(cup,cup+Vector3.UP*1.7*s,.8*s,CLOTH[4],14,1.5*s)
	b.rod(cup+Vector3.UP*1.62*s,cup+Vector3.UP*1.72*s,1.36*s,Color("a8702a"),14)
	c.vents.append([cup+Vector3.UP*2.2*s,.5])
	c.vents.append([m+Vector3.UP*6.4*s,.3])
	for i in 4:c.person(o+Vector3(-4.+i*2.4,.4,q.size.y*.5-1.6),Basis(Vector3.UP,PI))
	c.light(o+Vector3(0.,3.,q.size.y*.5),Color(1.,.86,.6))

# Dere kenarında su çarkı ve değirmen kulübesi.
static func wheel(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=c.pad(q)-Vector3.UP*.1
	b.box(o-Vector3.UP*.7,Vector3(q.size.x-.8,1.6,q.size.y-.8),STONE[1])
	b.box(o+Vector3(-2.8,1.8,-1.6),Vector3(4.6,3.4,4.6),STRAW)
	for y in 4:b.box(o+Vector3(-2.8,.8+y*.9,.72),Vector3(4.7,.12,.06),WOOD[1])
	b.box(o+Vector3(-3.4,1.4,.74),Vector3(1.3,2.4,.08),WOOD[1])
	Kit.glow(b,o+Vector3(-1.6,2.2,.76),Vector3(1.,1.,.06),Color("ffd68a"),Basis.IDENTITY,.6)
	Temple.roof(b,o+Vector3(-2.8,3.5,-1.6),3.4,3.4,minf(high-4.,2.),Color("5a5a4a"))
	Kit.glow(b,o+Vector3(2.4,.14,1.2),Vector3(5.2,.06,7.6),Color("5fb0b8"),Basis.IDENTITY,.3)
	b.box(o+Vector3(1.6,5.,-3.2),Vector3(.9,.3,4.),WOOD[0],Basis(Vector3.RIGHT,.1))
	for z in [-4.4,-2.4]:b.rod(o+Vector3(1.6,0.,z),o+Vector3(1.6,4.9,z),.1,WOOD[1],5)
	b.rod(o+Vector3(2.6,4.8,-1.2),o+Vector3(3.4,1.4,-1.),.3,Color("bfe4ea"),6)
	var hub=Node3D.new()
	hub.position=o+Vector3(2.4,2.6,.6)
	c.add_child(hub)
	var g=c.batch()
	for i in 12:
		var a=TAU*i/12.
		var e=TAU*(i+1)/12.
		for z in [-.6,.6]:
			g.rod(Vector3(0.,0.,z),Vector3(cos(a)*2.4,sin(a)*2.4,z),.08,WOOD[0],4)
			g.rod(Vector3(cos(a)*2.4,sin(a)*2.4,z),Vector3(cos(e)*2.4,sin(e)*2.4,z),.12,WOOD[1],5)
		g.box(Vector3(cos(a)*2.3,sin(a)*2.3,0.),Vector3(.5,.12,1.3),WOOD[2],Basis(Vector3.BACK,a+.3))
	g.rod(Vector3(0.,0.,-1.),Vector3(0.,0.,1.),.2,WOOD[1],7)
	g.put(hub,c.objects)
	c.spinners.append([hub,-.6])
	for s in [-1.1,1.6]:b.rod(o+Vector3(2.4,0.,.6+s),o+Vector3(2.4,2.7,.6+s*.8),.16,WOOD[1],5)
	picker(c,o+Vector3(-4.6,0.,2.6),Basis.IDENTITY,k)
	c.light(o+Vector3(-1.,2.6,3.6),Color(1.,.82,.54))

# Kurutma tepsileri: raflarda yuvarlak hasırlar, yeşilden kızıla çay.
static func trays(c,q:Rect2,k:int):
	var b=c.at(q.get_center())
	var o=c.pad(q)-Vector3.UP*.1
	var tone=[LEAF[0],Color("8a9a3e"),Color("a8803a"),Color("7a4a2a")]
	for j in 2:
		for i in 4:
			var p=o+Vector3(-4.2+i*2.8,0.,-2.+j*2.9)
			for x in [-.9,.9]:b.rod(p+Vector3(x,-.3,0.),p+Vector3(x,.8,0.),.07,WOOD[1],5)
			b.rod(p+Vector3.UP*.8,p+Vector3.UP*.96,1.24,STRAW,14)
			b.rod(p+Vector3.UP*.94,p+Vector3.UP*1.04,1.06,tone[(i+j+k)%4],12,.8)
	for i in 3:picker(c,o+Vector3(-3.+i*3.2,0.,3.2),Basis(Vector3.UP,PI),i)
	basket(b,o+Vector3(5.6,0.,1.),true)

# Çamurda manda, sırtında çocuk.
static func buffalo(c,q:Rect2,k:int):
	var b=c.at(q.get_center())
	var o=c.pad(q)-Vector3.UP*.1
	b.box(o-Vector3.UP*.4,Vector3(q.size.x-1.,.9,q.size.y-1.),Color("6a5238"))
	Kit.glow(b,o+Vector3(.4,.07,.4),Vector3(q.size.x-3.,.04,q.size.y-3.),Color("8a9a8a"),Basis.IDENTITY,.12)
	var col=Color("4a4648")
	for i in 2:
		var t=Basis(Vector3.UP,.5-1.1*i+k)
		var p=o+Vector3(-1.8+i*3.8,0.,-.5+i)
		b.box(p+t*Vector3(0.,1.05,0.),Vector3(2.3,1.1,1.1),col,t)
		b.box(p+t*Vector3(1.4,1.2,0.),Vector3(.9,.7,.7),col*1.1,t)
		b.box(p+t*Vector3(1.9,1.04,0.),Vector3(.3,.44,.5),col*.7,t)
		for z in [-1.,1.]:
			b.rod(p+t*Vector3(1.2,1.5,z*.3),p+t*Vector3(1.,1.7,z*.9),.1,Color("c8bca0"),5,.07)
			b.rod(p+t*Vector3(1.,1.7,z*.9),p+t*Vector3(.6,2.,z*.9),.07,Color("c8bca0"),5,.02)
			for x in [-.8,.8]:b.box(p+t*Vector3(x,.35,z*.38),Vector3(.3,.8,.3),col*.86,t)
		if i==k%2:
			b.box(p+t*Vector3(-.1,1.9,0.),Vector3(.4,.7,.4),CLOTH[k%4],t)
			b.box(p+t*Vector3(-.1,2.4,0.),Vector3(.3,.3,.3),Color("d8a078"),t)
			hat(b,p+Vector3.UP*.84)
