extends RefCounted
# Okyanus parkı: camlı dev akvaryumlar, tribünlü yunus havuzu, ahtapot heykeli, köpekbalığı
# ağızlı giriş, fıskiyeli balina, penguen adası, deniz kabuğu büfeler.
const Kit=preload("res://world/kit.gd")
const L=preload("res://world/land.gd")
const Balloons=preload("res://race/sites/balloons.gd")
const Toybox=preload("res://race/sites/toybox.gd")
const Liner=preload("res://race/sites/liner.gd")
const Beach=preload("res://race/sites/beach.gd")
const WHITE:=Color("f2f0e8")
const DEEP:=Color("1f5f8a")
const TEAL:=Color("2fa8b8")
const CORAL:=[Color("ff7a5a"),Color("ffc24a"),Color("e85a9a"),Color("8ad06a"),Color("b07ae8")]
const PAVE:=Color("cfc6b4")

static func build(c):
	var rng=c.rng
	var track=c.track
	c.beside([26.,20.],2,2.6,func(q,room,k):
		if track.shore(q.get_center())<22. or room<7.:return false
		show(c,q,minf(room,9.),k)
		return true,.3,61)
	c.beside([16.,14.],2,2.6,func(q,room,k):
		if track.shore(q.get_center())<22. or room<9.:return false
		octopus(c,q,minf(room,14.),k)
		return true,.7,61)
	c.beside([18.,13.],2,2.6,func(q,room,k):
		if track.shore(q.get_center())<22. or room<9.:return false
		if k==0:shark(c,q,minf(room,13.))
		else:whale(c,q,minf(room,11.))
		return true,.1,61)
	c.beside([19.,11.],6,2.6,func(q,room,k):
		if track.shore(q.get_center())<22. or room<6.6:return false
		tank(c,q,minf(room,11.),k)
		return true,.5,31)
	c.beside([14.,12.],3,2.6,func(q,room,k):
		if track.shore(q.get_center())<22. or room<4.4:return false
		penguins(c,q,minf(room,7.),k)
		return true,.85,31)
	c.beside([10.,8.],10,2.4,func(q,room,k):
		if track.shore(q.get_center())<22. or room<4.6:return false
		shell(c,q,minf(room,7.),k)
		return true,.2)
	c.pack([[19.,11.],[12.,11.],[9.,8.]],2.8,2.6,.34,func(q,room):
		if room<4. or track.shore(q.get_center())<22. or track.beyond(q.get_center())>32.:return false
		var k=rng.randi()%20
		if q.size.x>16. and room>7.:tank(c,q,minf(room,10.),k)
		elif q.size.x>10.:
			if k%3==0:penguins(c,q,minf(room,6.),k)
			elif k%3==1 and room>6.:column(c,q,minf(room,11.),k)
			else:reef(c,q,minf(room,6.),k)
		elif k%2==0 and room>4.6:shell(c,q,minf(room,7.),k)
		else:garden(c,q,k)
		return true)
	c.lamps(34.,1.3,6.)
	c.along_road(8.,2.,func(p,out,i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,1.1):return
		var b=c.at(q)
		var t=Basis(Vector3.UP.cross(out),Vector3.UP,out)
		match i%6:
			0,3:Liner.palm(b,p,i)
			1:
				for k in 2:c.person(p+t*Vector3(k-.5,0.,.2),Basis(t.x,Vector3.UP,-out))
			2:
				# Şamandıra.
				b.rod(p,p+Vector3.UP*1.1,.8,CORAL[i%2],10,.6)
				b.rod(p+Vector3.UP*1.1,p+Vector3.UP*2.2,.22,WHITE,6)
				Kit.glow(b,p+Vector3.UP*2.4,Vector3(.36,.4,.36),Color("fff0b0"),Basis.IDENTITY,.8)
			4:star(b,p+Vector3.UP*.1,1.1,CORAL[(i/4)%5],i)
			_:Kit.bench(b,p,Basis(t.x,Vector3.UP,-out))
		c.busy.append([q,1.4]))
	c.sponsors(120.,1.5)

static func star(b,p:Vector3,r:float,col:Color,k:int):
	for i in 5:
		var a=TAU*i/5.+k*.4
		var d=Vector3(cos(a),0.,sin(a))
		var e=Vector3(cos(a+.63),0.,sin(a+.63))*.42
		var f=Vector3(cos(a-.63),0.,sin(a-.63))*.42
		b.tri(p+Vector3.UP*r*.4,p+e*r,p+d*r,col*1.05)
		b.tri(p+Vector3.UP*r*.4,p+d*r,p+f*r,col*.9)
	Toybox.ball(b,p+Vector3.UP*r*.3,r*.3,col,col*1.1)

# Balık: yandan görünen, ince.
static func fish(b,p:Vector3,s:float,col:Color,way:float,look:int):
	var g=func(at:Vector3,size:Vector3,k:Color):Kit.glow(b,p+Vector3(at.x*way,at.y,at.z)*s,size*s,k,Basis.IDENTITY,.7)
	if look==0:
		g.call(Vector3.ZERO,Vector3(1.4,.7,.08),col)
		g.call(Vector3(.8,0.,0.),Vector3(.4,.44,.08),col*1.1)
		g.call(Vector3(-.95,0.,0.),Vector3(.4,.9,.07),col*.8)
		g.call(Vector3(.1,0.,.03),Vector3(.24,.7,.08),WHITE)
	elif look==1:
		g.call(Vector3.ZERO,Vector3(1.,1.2,.08),col)
		g.call(Vector3(0.,.8,0.),Vector3(.5,.5,.07),col*.8)
		g.call(Vector3(0.,-.8,0.),Vector3(.5,.5,.07),col*.8)
		g.call(Vector3(-.7,0.,0.),Vector3(.4,.7,.07),WHITE)
	else:
		# Vatoz.
		g.call(Vector3.ZERO,Vector3(1.5,.9,.08),col*.8)
		g.call(Vector3(0.,.6,0.),Vector3(.8,.5,.07),col*.7)
		g.call(Vector3(0.,-.6,0.),Vector3(.8,.5,.07),col*.7)
		g.call(Vector3(-1.4,0.,0.),Vector3(1.4,.1,.07),col*.7)
	g.call(Vector3(.6,.14,.05),Vector3(.14,.14,.08),Color("16202a"))

# Önü camlı akvaryum binası.
static func tank(c,q:Rect2,high:float,k:int):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var w=q.size.x-1.6
	var d=q.size.y-3.6
	var h=high-.8
	b.box(o+Vector3(0.,h*.5,-.8),Vector3(w,h,d),WHITE*.94)
	b.box(o+Vector3(0.,.1,d*.5+.6),Vector3(w,.2,2.6),PAVE)
	var z=d*.5-.8
	var y=h*.52
	var tall=h*.78
	b.box(o+Vector3(0.,y,z+.06),Vector3(w-1.,tall+.4,.3),Color("2c4a5c"))
	for r in 4:Kit.glow(b,o+Vector3(0.,y-tall*.5+tall*(r+.5)/4.,z+.24),Vector3(w-1.4,tall/4.,.06),DEEP.lerp(Color("5fd0e8"),r*.24),Basis.IDENTITY,.6)
	for i in 3:Kit.glow(b,o+Vector3(-w*.34+i*w*.33,y+tall*.16,z+.28),Vector3(.5,tall*.6,.03),Color("8fe4f0"),Basis(Vector3.BACK,-.24),.66)
	# Dipte mercanlar, kum, yosun.
	Kit.glow(b,o+Vector3(0.,y-tall*.5+.2,z+.3),Vector3(w-1.4,.5,.06),Color("e0c890"),Basis.IDENTITY,.5)
	for i in int(w/1.3):
		var x=-w*.5+1.2+i*1.3
		var s=rng.randf_range(.6,tall*.38)
		var col=CORAL[(i+k)%5]
		if i%3==0:
			for e in 3:Kit.glow(b,o+Vector3(x+(e-1)*.28,y-tall*.5+.3+s*.4,z+.34),Vector3(.16,s*(.7+.3*(e%2)),.05),col,Basis(Vector3.BACK,(1-e)*.3),.6)
		elif i%3==1:Kit.glow(b,o+Vector3(x,y-tall*.5+.5,z+.34),Vector3(.9,.7,.05),col,Basis(Vector3.BACK,.7),.6)
		else:Kit.glow(b,o+Vector3(x,y-tall*.5+.3+s*.5,z+.33),Vector3(.18,s,.04),Color("4fa86a"),Basis(Vector3.BACK,.16),.5)
	for i in int(w*.55):
		var p=o+Vector3(rng.randf_range(-.42,.42)*w,y+rng.randf_range(-.24,.4)*tall,z+.4)
		fish(b,p,rng.randf_range(.5,1.)*tall*.13,CORAL[(i+k)%5],1. if i%2==0 else -1.,2 if i==1 else i%2)
	for i in 7:Kit.glow(b,o+Vector3(w*.3+.2*sin(i*2.),y-tall*.3+i*tall*.1,z+.38),Vector3(.18,.18,.04),Color("d8f6ff"),Basis.IDENTITY,.8)
	for i in int(w/4.)+1:b.box(o+Vector3(-w*.5+.5+i*(w-1.)/int(w/4.),y,z+.36),Vector3(.24,tall+.4,.2),WHITE)
	b.box(o+Vector3(0.,h+.3,-.6),Vector3(w+.8,.6,d+.8),TEAL)
	# Damda dalga saçağı ve yazı.
	for i in int(w/1.5):b.rod(o+Vector3(-w*.5+.9+i*1.5,h+.3,z-.2),o+Vector3(-w*.5+.9+i*1.5,h+.3,z+.7),.72,DEEP if i%2==0 else TEAL,10)
	Kit.words(b,["REEF","SHARKS","AQUARIUM","LAGOON","JELLIES"][k%5],o+Vector3(0.,h+1.3,z-.2),1.1,Color("ffe27a"),Basis.IDENTITY,.8)
	c.light(o+Vector3(0.,2.8,z+3.),Color(.5,.85,1.))

# Silindir akvaryum, çevresinde bekleyenler.
static func column(c,q:Rect2,high:float,k:int):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var r=minf(q.size.x*.3,3.6)
	var h=high-1.2
	b.rod(o,o+Vector3.UP*.8,r+.7,WHITE,16)
	var had=b.tag
	b.tag=Vector2(Kit.LIGHT,.6)
	for i in 4:b.rod(o+Vector3.UP*(.8+(h-1.4)*i/4.),o+Vector3.UP*(.8+(h-1.4)*(i+1)/4.),r,DEEP.lerp(Color("5fd0e8"),i*.24),16,-1.,false)
	b.tag=had
	b.rod(o+Vector3.UP*(h-.6),o+Vector3.UP*(h+.4),r+.5,TEAL,16)
	b.rod(o+Vector3.UP*(h+.4),o+Vector3.UP*(h+.9),r+.1,WHITE,16,r*.4)
	for i in 14:
		var a=rng.randf_range(.3,PI-.3)
		var t=Basis(Vector3.UP,PI*.5-a)
		var p=o+Vector3(cos(a)*(r+.06),1.6+rng.randf()*(h-3.),sin(a)*(r+.06))
		Kit.glow(b,p,Vector3(.9,.5,.08),CORAL[(i+k)%5],t,.75)
		Kit.glow(b,p-t.x*.6,Vector3(.3,.6,.07),CORAL[(i+k)%5]*.8,t,.7)
	for i in 6:
		var a=PI*(.1+.16*i)
		c.person(o+Vector3(cos(a)*(r+1.5),0.,sin(a)*(r+1.5)),Basis(Vector3.UP,PI*1.5-a))
	c.light(o+Vector3(0.,2.8,r+2.),Color(.5,.85,1.))

static func dolphin(b,p:Vector3,t:Basis,s:float,col:=Color("7f97a8")):
	var had=null
	for i in 7:
		var u=i/6.
		var q=p+t*Vector3((u-.5)*3.2,sin(PI*u)*1.1,0.)*s
		if had!=null:b.rod(had,q,[.16,.34,.44,.46,.38,.2][i-1]*s,col,8,[.34,.44,.46,.38,.2,.08][i-1]*s)
		had=q
	b.tri(p+t*Vector3(-.1,1.4,0.)*s,p+t*Vector3(.6,1.4,0.)*s,p+t*Vector3(-.2,2.2,0.)*s,col*.8)
	b.tri(p+t*Vector3(.6,1.4,0.)*s,p+t*Vector3(-.1,1.4,0.)*s,p+t*Vector3(-.2,2.2,0.)*s,col*.8)
	b.box(p+t*Vector3(-1.7,.0,0.)*s,Vector3(.4,.1,1.2)*s,col*.86,t)
	b.rod(p+t*Vector3(1.6,0.,0.)*s,p+t*Vector3(2.1,-.4,0.)*s,.14*s,col*1.1,6,.06*s)

# Gösteri havuzu: arkada kavisli tribün, suda yunuslar, asılı halka ve top.
static func show(c,q:Rect2,high:float,k:int):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var w=q.size.x*.5-1.
	var d=q.size.y*.5-1.
	b.box(o+Vector3.UP*.06,Vector3(w*2.,.12,d*2.),PAVE)
	var rows=mini(6,int((high-2.)/.8))
	for r in rows:
		var h=.8+.8*r
		var z=-d+rows*1.2-r*1.2-.4
		b.box(o+Vector3(0.,h*.5,z),Vector3(w*2.-1.,h,1.2),WHITE*(1. if r%2==0 else .92))
		b.box(o+Vector3(0.,h+.12,z-.2),Vector3(w*2.-1.4,.24,.5),TEAL if r%2==0 else DEEP)
		var x=-w+1.
		while x<w-1.:
			if rng.randf()<.7:c.person(o+Vector3(x,h,z+.1),Basis.IDENTITY)
			x+=rng.randf_range(1.,1.5)
	var m=o+Vector3(0.,0.,d*.5-.6)
	var rx=w-1.4
	var rz=d*.52
	for i in 28:
		var a=TAU*i/28.
		var e=TAU*(i+1)/28.
		var u=m+Vector3(cos(a)*rx,0.,sin(a)*rz)
		var v=m+Vector3(cos(e)*rx,0.,sin(e)*rz)
		b.box((u+v)*.5+Vector3.UP*.6,Vector3(u.distance_to(v)+.1,1.2,.5),WHITE if i%4<2 else TEAL,Basis(Vector3.UP,-atan2(v.z-u.z,v.x-u.x)))
		b.tri(m+Vector3.UP*.9,v+Vector3.UP*.9,u+Vector3.UP*.9,Color("3fa8cc")*(1. if i%3!=0 else 1.1))
	for i in 16:Kit.glow(b,m+Vector3(rng.randf_range(-.7,.7)*rx,.94,rng.randf_range(-.7,.7)*rz),Vector3(rng.randf_range(.6,1.8),.02,.14),Color("bff0fa"),Basis.IDENTITY,.6)
	# Yunuslar ağır ağır yükselip alçalır.
	for i in 3:
		var node=Node3D.new()
		node.position=m+Vector3(-rx*.5+i*rx*.5,1.3+.7*(i%2),-.4+.5*(i%2))
		c.add_child(node)
		var g=c.batch()
		dolphin(g,Vector3.ZERO,Basis(Vector3.UP,.3*(i-1)+PI*(i%2)),1.)
		g.put(node,c.objects)
		c.waves.append([node,i*2.1,.16,node.position.y])
		for j in 5:b.box(m+Vector3(-rx*.5+i*rx*.5-1.4+j*.2,1.1+.2*(j%2),.2*(j-2)),Vector3(.3,.4,.3),Color("e8f8fc"),Basis(Vector3.UP,j))
	b.rod(m+Vector3(rx-.6,0.,-rz-.6),m+Vector3(rx-.6,high-1.,-rz-.6),.14,WHITE,6)
	b.rod(m+Vector3(rx-.6,high-1.,-rz-.6),m+Vector3(rx-3.6,high-1.,-rz+1.),.1,WHITE,5)
	Toybox.ball(b,m+Vector3(rx-3.6,high-2.,-rz+1.),.8,CORAL[0],WHITE)
	b.box(o+Vector3(-w+1.2,1.6,d-1.),Vector3(1.6,.2,1.6),WHITE)
	c.person(o+Vector3(-w+1.2,1.7,d-1.),Basis(Vector3.UP,PI*.5))
	c.light(m+Vector3(0.,3.4,2.),Color(.6,.9,1.))

# Dev ahtapot heykeli.
static func octopus(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var s=high/11.
	var col=[Color("e8623a"),Color("9a5ac0")][k%2]
	b.rod(o,o+Vector3.UP*.5,q.size.y*.46,PAVE,20)
	b.rod(o+Vector3.UP*.5,o+Vector3.UP*.56,q.size.y*.42,Color("3fa8cc"),20)
	Balloons.lathe(b,o+Vector3.UP*3.*s,[[0.,1.7*s],[1.2*s,2.2*s],[3.2*s,2.9*s],[5.4*s,2.7*s],[7.2*s,1.6*s],[8.*s,.1]],14,func(i,r):return col*(1. if (i+r)%2==0 else 1.07))
	for i in 8:
		var a=TAU*i/8.+.2
		var d=Vector3(cos(a),0.,sin(a)*.8)
		var side=Vector3(-d.z,0.,d.x)
		var had=o+(d*1.4+Vector3.UP*3.4)*s
		for j in 9:
			var u=(j+1)/9.
			var p=o+(d*(1.4+4.6*u)+Vector3.UP*(3.4*(1.-u)*(1.-u)+.5+1.5*maxf(0.,sin(u*7.+i))*u)+side*sin(u*4.+i)*.9*u)*s
			b.rod(had,p,.84*s*(1.-.72*(j/9.)),col*(1. if j%2==0 else .92),8,.84*s*(1.-.72*u))
			if j>1 and j%2==0:Toybox.ball(b,p+Vector3(0.,-.1,.5*(1.-u)*s),.22*s,Color("ffd8c0"),Color("ffd8c0"))
			had=p
	for e in [-1.,1.]:
		Toybox.ball(b,o+Vector3(e*1.2,5.4,2.3)*s,.95*s,WHITE,WHITE)
		Toybox.ball(b,o+Vector3(e*1.25,5.3,3.0)*s,.46*s,Kit.DARK,Kit.DARK)
	b.box(o+Vector3(0.,4.,2.4)*s,Vector3(1.5,.24,.4)*s,col*.6)
	c.light(o+Vector3(0.,3.,5.),Color(1.,.84,.7))

# Köpekbalığı ağzından girilen bina.
static func shark(c,q:Rect2,high:float):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var s=high/12.
	var grey=Color("6d8796")
	b.box(o+Vector3(0.,.08,4.*s),Vector3(9.,.16,4.),PAVE)
	Balloons.lathe(b,o+Vector3(0.,4.6*s,1.6*s),[[-8.*s,.6*s],[-6.*s,2.4*s],[-3.*s,4.4*s],[0.,5.*s],[1.6*s,4.7*s]],14,func(i,_r):return grey if i in [7,8,9,10,11,12,13] else WHITE,Basis(Vector3.RIGHT,PI*.5))
	var f=o+Vector3(0.,4.4*s,3.4*s)
	b.rod(f+Vector3(0.,0.,-.3),f,4.*s,Color("b0383a"),16)
	b.rod(f+Vector3(0.,-1.2*s,.02),f+Vector3(0.,-1.2*s,.14),2.4*s,Color("241418"),14)
	Kit.glow(b,f+Vector3(0.,-2.4*s,.2),Vector3(2.6*s,2.4*s,.06),Color("ffc47a"),Basis.IDENTITY,.7)
	for i in 14:
		var a=TAU*i/14.
		if sin(a)<-.72:continue
		var d=Vector3(cos(a),sin(a),0.)
		var x=Vector3(-d.y,d.x,0.)*.62*s
		b.tri(f+d*4.2*s+x+Vector3(0.,0.,.3),f+d*2.9*s+Vector3(0.,0.,.8),f+d*4.2*s-x+Vector3(0.,0.,.3),WHITE)
		b.tri(f+d*4.2*s-x+Vector3(0.,0.,.3),f+d*2.9*s+Vector3(0.,0.,.8),f+d*4.2*s+x+Vector3(0.,0.,.3),WHITE)
	for e in [-1.,1.]:
		Toybox.ball(b,o+Vector3(e*3.4*s,8.4*s,2.4*s),.7*s,Kit.DARK,WHITE)
		b.quad(o+Vector3(e*4.8,4.,0.)*s,o+Vector3(e*8.4,2.2,-1.)*s,o+Vector3(e*8.,2.2,-2.6)*s,o+Vector3(e*4.8,4.,-3.)*s,grey*(1.1 if e<0. else .9))
		b.quad(o+Vector3(e*4.8,4.,-3.)*s,o+Vector3(e*8.,2.2,-2.6)*s,o+Vector3(e*8.4,2.2,-1.)*s,o+Vector3(e*4.8,4.,0.)*s,grey*(1.1 if e>0. else .9))
	for e in [0,1]:
		var fin=[o+Vector3(.3,9.2,.4)*s,o+Vector3(.3,12.,-3.)*s,o+Vector3(.3,8.6,-3.6)*s]
		if e==0:b.tri(fin[0],fin[1],fin[2],grey*.9)
		else:b.tri(fin[2],fin[1],fin[0],grey*1.1)
	for i in 5:c.person(o+Vector3(-2.4+i*1.2,.1,5.6*s+.3*(i%2)),Basis(Vector3.UP,PI))
	c.light(o+Vector3(0.,2.8,7.*s),Color(1.,.78,.5))

# Su fışkırtan mavi balina, küçük havuzda.
static func whale(c,q:Rect2,high:float):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var s=high/10.
	b.box(o+Vector3.UP*.3,Vector3(q.size.x-1.4,.6,q.size.y-1.4),WHITE)
	b.box(o+Vector3.UP*.34,Vector3(q.size.x-2.4,.6,q.size.y-2.4),Color("3fa8cc"))
	var col=Color("3f6f9a")
	Balloons.lathe(b,o+Vector3(-.4,2.4*s,0.),[[-6.*s,.3*s],[-4.4*s,1.2*s],[-1.6*s,2.5*s],[1.6*s,3.2*s],[4.2*s,2.9*s],[5.8*s,1.6*s],[6.3*s,.1]],14,func(i,_r):return Color("dfe6e8") if i in [0,1,12,13] else col*(1. if i%2==0 else 1.06),Basis(Vector3.BACK,-PI*.5))
	for e in [-1.,1.]:
		b.box(o+Vector3(-6.6*s,3.4*s,e*1.3*s),Vector3(1.6,.3,2.6)*s,col,Basis(Vector3.UP,e*.5)*Basis(Vector3.BACK,.5))
		Toybox.ball(b,o+Vector3(3.6*s,2.8*s,e*2.9*s),.34*s,Kit.DARK,Kit.DARK)
	b.box(o+Vector3(1.,1.4*s,3.4*s),Vector3(2.4,.3,1.4)*s,col*.86,Basis(Vector3.RIGHT,.5))
	for i in 9:
		var a=TAU*i/9.
		var had=o+Vector3(1.8*s,5.4*s,0.)
		for j in 5:
			var u=(j+1)/5.
			var p=o+Vector3(1.8*s+cos(a)*2.2*s*u,5.4*s+(4.4*u-4.*u*u*.86)*s*1.4,sin(a)*2.2*s*u)
			b.rod(had,p,.14*s,Color("d8f2fa"),4,-1.,false)
			had=p
	c.light(o+Vector3(0.,3.,q.size.y*.5+1.),Color(.7,.9,1.))

static func penguins(c,q:Rect2,high:float,k:int):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var w=q.size.x*.5-.8
	var d=q.size.y*.5-.8
	b.box(o+Vector3.UP*.4,Vector3(w*2.,.8,d*2.),WHITE*.96)
	b.box(o+Vector3.UP*.44,Vector3(w*2.-.8,.8,d*2.-.8),Color("4fb8d4"))
	for i in 7:
		var x=-w*.6+i*w*.2
		var h=(high-1.4)*(.4+.6*absf(sin(i*1.4+k)))*.8
		b.box(o+Vector3(x,.8+h*.5,-d*.4+.6*(i%2)),Vector3(w*.36,h,d*.7),Color("e4f0f4")*(1. if i%2==0 else .94),Basis(Vector3.UP,i*.7))
	b.box(o+Vector3(0.,1.,d*.34),Vector3(w*1.5,.4,d*.6),Color("eef6f8"))
	for i in 9:
		var p=o+Vector3(rng.randf_range(-.66,.66)*w,1.2,rng.randf_range(.12,.54)*d)
		var t=Basis(Vector3.UP,rng.randf_range(-.7,.7))
		b.rod(p,p+Vector3.UP*.9,.3,Color("20242c"),7,.24)
		b.box(p+t*Vector3(0.,.45,.2),Vector3(.36,.7,.2),WHITE,t)
		b.rod(p+Vector3.UP*.9,p+Vector3.UP*1.24,.24,Color("20242c"),7,.12)
		b.box(p+t*Vector3(0.,1.04,.28),Vector3(.12,.1,.24),Color("f0a02e"),t)
	for i in 5:c.person(o+Vector3(-w*.7+i*w*.34,0.,d+.6),Basis(Vector3.UP,PI))

# İstiridye damlı büfe.
static func shell(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var w=q.size.x*.5-1.4
	var h=minf(high*.42,2.8)
	b.box(o+Vector3(0.,h*.5,-.6),Vector3(w*2.,h,3.),[TEAL,WHITE,DEEP][k%3])
	Kit.glow(b,o+Vector3(0.,h*.62,.94),Vector3(w*1.6,h*.42,.08),Color("ffe6b0"),Basis.IDENTITY,.6)
	b.box(o+Vector3(0.,h*.34,1.2),Vector3(w*1.8,.16,.7),WHITE)
	var col=[Color("ffb09a"),Color("ffe0a0"),Color("e8a8d0")][k%3]
	var m=o+Vector3(0.,h+.1,1.2)
	var r=minf(high-h,w*1.3)
	for i in 9:
		var a=PI*(i+.0)/9.
		var e=PI*(i+1.)/9.
		var u=m+Vector3(cos(a)*r*1.1,sin(a)*r*.7,-sin(a)*r*.9)
		var v=m+Vector3(cos(e)*r*1.1,sin(e)*r*.7,-sin(e)*r*.9)
		b.tri(m,u,v,col*(1.06 if i%2==0 else .88))
		b.tri(m,v,u,col*.7)
		b.rod(m,(u+v)*.5,.1,WHITE,4)
	Kit.words(b,["ICE POP","SNACKS","JUICE","SOUVENIR"][k%4],o+Vector3(0.,h*.98,1.02),.56,Color("fff3d8"),Basis.IDENTITY,.7)
	for i in 2:c.person(o+Vector3(-1.+i*2.,0.,2.4),Basis(Vector3.UP,PI))
	Liner.umbrella(b,o+Vector3(w+.3,0.,2.2),k)
	c.light(o+Vector3(0.,2.4,3.),Color(1.,.86,.6))

# Taş kayalık ve küçük şelaleli mercan bahçesi.
static func reef(c,q:Rect2,high:float,k:int):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	b.rod(o,o+Vector3.UP*.5,q.size.y*.44,WHITE*.95,18)
	b.rod(o+Vector3.UP*.5,o+Vector3.UP*.56,q.size.y*.4,Color("3fa8cc"),18)
	for i in 9:
		var a=i*2.4
		var r=sqrt(i/9.)*q.size.y*.3
		var col=CORAL[(i+k)%5]
		var p=o+Vector3(cos(a)*r,.5,sin(a)*r)
		var h=(high-1.)*rng.randf_range(.3,.8)
		if i%3==0:
			for e in 5:b.rod(p,p+Vector3(cos(e*1.3)*.8,h*.8,sin(e*1.3)*.6),.2,col,6,.14)
		elif i%3==1:Toybox.ball(b,p+Vector3.UP*.5,.9,col,col*1.1)
		else:
			b.rod(p,p+Vector3.UP*h*.5,.24,col*.9,7,.7)
			b.rod(p+Vector3.UP*h*.5,p+Vector3.UP*(h*.5+.2),.95,col,9)
	star(b,o+Vector3(q.size.y*.3,.6,q.size.y*.14),.7,CORAL[k%5],k)

static func garden(c,q:Rect2,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	for i in 2:
		var p=o+Vector3(-1.8+i*3.6,0.,.5-i)
		Liner.umbrella(b,p,k+i)
		b.rod(p,p+Vector3.UP*.9,.7,WHITE,9)
		for e in 3:b.box(p+Vector3(cos(e*2.1)*1.3,.3,sin(e*2.1)*1.3),Vector3(.5,.6,.5),TEAL)
	c.person(o+Vector3(.2,0.,1.4),Basis.IDENTITY)
