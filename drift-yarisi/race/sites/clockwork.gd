extends RefCounted
# Saat fabrikası: dönen dev çarklar, saat kuleleri, sarkaçlar, pirinç borular, bakır kazanlar, kum
# saati, kurmalı fil, buhar bacaları, gaz lambaları.
const Kit=preload("res://world/kit.gd")
const L=preload("res://world/land.gd")
const Balloons=preload("res://race/sites/balloons.gd")
const BRASS:=Color("c89a40")
const GOLD:=Color("e8c05a")
const COPPER:=Color("b8643a")
const IRON:=Color("4a4c54")
const BRICK:=Color("8a4a3a")
const GREEN:=Color("2f5a4c")
const CREAM:=Color("f0e4c4")

static func build(c):
	var track=c.track
	c.beside([18.,13.],4,2.6,func(q,room,k):
		if room<9.:return false
		works(c,q,minf(room,17.),k)
		return true,.15,61)
	c.beside([11.,11.],4,2.6,func(q,room,k):
		if room<13.:return false
		tower(c,q,minf(room,28.),k)
		return true,.4,61)
	c.beside([16.,11.],2,2.6,func(q,room,k):
		if room<8.:return false
		elephant(c,q,minf(room,11.),k)
		return true,.65,61)
	c.beside([15.,9.],4,2.6,func(q,room,k):
		if room<8.:return false
		gears(c,q,minf(room,13.),k)
		return true,.85,61)
	c.beside([12.,10.],2,2.6,func(q,room,k):
		if room<9.:return false
		glass(c,q,minf(room,13.),k)
		return true,.05,61)
	var n=[0]
	c.pack([[18.,13.],[13.,10.],[8.,7.]],2.6,2.4,.3,func(q,room):
		if room<3. or track.beyond(q.get_center())>32.:return false
		n[0]+=1
		var k=n[0]
		if q.size.x>17.:
			if room<8.:return false
			works(c,q,minf(room,14.),k)
		elif q.size.x>12.:
			if k%4==0 and room>12.:tower(c,q,minf(room,22.),k)
			elif k%2==0 and room>7.:gears(c,q,minf(room,11.),k)
			elif room>6.:boilers(c,q,minf(room,9.),k)
			else:return false
		elif k%3==0 and room>6.:pendulum(c,q,minf(room,9.),k)
		elif k%3==1 and room>5.:valve(c,q,minf(room,7.),k)
		else:crates(c,q,k)
		return true)
	c.along_road(17.,1.3,func(p,out,_i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,.6):return
		var b=c.at(q)
		b.rod(p,p+Vector3.UP*.5,.36,IRON,8)
		b.rod(p+Vector3.UP*.5,p+Vector3.UP*4.2,.12,GREEN,7)
		b.rod(p+Vector3.UP*2.8,p+Vector3.UP*3.,.24,BRASS,8)
		var t=Basis(Vector3.UP.cross(out),Vector3.UP,out)
		for s in [-.8,.8]:
			b.rod(p+Vector3.UP*3.7,p+t.x*s+Vector3.UP*4.,.07,GREEN,5)
			Kit.glow(b,p+t.x*s+Vector3.UP*4.3,Vector3(.46,.6,.46),Color("ffd68a"),Basis.IDENTITY,.6)
			b.rod(p+t.x*s+Vector3.UP*4.6,p+t.x*s+Vector3.UP*4.9,.36,BRASS,6,.06)
		c.light(p+Vector3.UP*3.9-out*.5,Color(1.,.8,.48))
		c.busy.append([q,1.]))
	c.along_road(9.,2.,func(p,out,i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,1.3):return
		var b=c.at(q)
		var t=Basis(Vector3.UP.cross(out),Vector3.UP,out)
		match i%5:
			0:
				# Yere yaslanmış iki çark.
				for k in 2:wheel(b,p+t*Vector3(k*1.3-.7,.12+.16*k,.2),.8-.2*k,.18,9,[BRASS,COPPER][k],Basis(Vector3.RIGHT,-PI*.5))
			1:
				pipe(b,[p-t.x*2.,p-t.x*2.+Vector3.UP*1.1,p+t.x*2.+Vector3.UP*1.1,p+t.x*2.],.2,COPPER)
				wheel(b,p+Vector3.UP*1.5,.5,.12,0,Color("c83a30"),Basis(Vector3.RIGHT,-1.1))
				c.vents.append([p+Vector3.UP*1.4,.25])
			2:
				for k in 3:
					b.rod(p+t.x*(k*.9-.9),p+t.x*(k*.9-.9)+Vector3.UP*1.1,.4,COPPER,10)
					for y in [.2,.8]:b.rod(p+t.x*(k*.9-.9)+Vector3.UP*y,p+t.x*(k*.9-.9)+Vector3.UP*(y+.12),.44,GOLD,10,-1.,false)
			3:
				for k in 2:c.person(p+t*Vector3(k*1.1-.5,0.,.2),Basis(t.x,Vector3.UP,-out))
			_:
				b.box(p+Vector3.UP*.5,Vector3(1.6,1.,1.),Color("7a5638"),t)
				b.rod(p+Vector3.UP*1.,p+Vector3.UP*1.9,.05,IRON,4)
				face(b,p+Vector3.UP*2.1,.62,Basis(Vector3.RIGHT,-.9),i)
		c.busy.append([q,1.6]))
	c.sponsors(110.,1.6,true)

# Çark: dişler, kollar, göbek. n=0 ise vana gibi dişsiz. Ekseni t.z.
static func wheel(b,p:Vector3,r:float,w:float,n:int,col:Color,t:=Basis.IDENTITY):
	var seg=maxi(12,mini(24,int(r*8.)))
	for i in seg:
		var a=TAU*i/seg
		var e=TAU*(i+1)/seg
		var u=Vector3(cos(a),sin(a),0.)
		var v=Vector3(cos(e),sin(e),0.)
		var z=Vector3(0.,0.,w*.5)
		var i0=r*.72
		b.quad(p+t*(u*i0+z),p+t*(u*r+z),p+t*(v*r+z),p+t*(v*i0+z),col*(1. if i%2==0 else .95))
		b.quad(p+t*(v*i0-z),p+t*(v*r-z),p+t*(u*r-z),p+t*(u*i0-z),col*.7)
		b.quad(p+t*(u*r+z),p+t*(u*r-z),p+t*(v*r-z),p+t*(v*r+z),col*.84)
		b.quad(p+t*(v*i0+z),p+t*(v*i0-z),p+t*(u*i0-z),p+t*(u*i0+z),col*.66)
	for i in n:
		var a=TAU*i/n
		b.box(p+t*(Vector3(cos(a),sin(a),0.)*r*1.07),Vector3(r*.2,TAU*r/n*.5,w),col,t*Basis(Vector3.BACK,a))
	var arms=4 if r<1.4 else 6
	for i in arms:
		var a=TAU*i/arms
		b.box(p+t*(Vector3(cos(a),sin(a),0.)*r*.44),Vector3(r*.66,r*.14,w*.7),col*.9,t*Basis(Vector3.BACK,a))
	b.rod(p-t.z*w*.7,p+t.z*w*.7,r*.24,GOLD,10)
	b.rod(p+t.z*w*.7,p+t.z*w*.9,r*.1,IRON,7)

# Dönen çark, kendi düğümünde.
static func turning(c,p:Vector3,r:float,w:float,n:int,col:Color,t:Basis,speed:float):
	var node=Node3D.new()
	node.position=p
	node.basis=t
	c.add_child(node)
	var g=c.batch()
	wheel(g,Vector3.ZERO,r,w,n,col)
	g.put(node,c.objects)
	c.spinners.append([node,speed])

static func pipe(b,at:Array,r:float,col:Color):
	for i in at.size()-1:
		b.rod(at[i],at[i+1],r,col,8)
		if i>0:
			b.box(at[i],Vector3.ONE*r*2.2,col*.92)
			b.rod(at[i],at[i].move_toward(at[i+1],r*2.),r*1.4,GOLD,8)

# Kadran: çizgiler, akrep ve yelkovan.
static func face(b,p:Vector3,r:float,t:Basis,k:int):
	b.rod(p-t.z*.16,p+t.z*.04,r*1.14,BRASS,18)
	b.rod(p+t.z*.04,p+t.z*.08,r,CREAM,18)
	Kit.glow(b,p+t.z*.085,Vector3(r*1.1,r*1.1,.02),CREAM,t,.95)
	for i in 12:
		var a=TAU*i/12.
		b.box(p+t*Vector3(cos(a)*r*.82,sin(a)*r*.82,.11),Vector3(r*(.22 if i%3==0 else .12),r*.07,.04),IRON,t*Basis(Vector3.BACK,a))
	for h in [[.52,.1,.7+k*1.1],[.76,.065,2.2+k*.9]]:b.box(p+t*Vector3(cos(h[2])*r*h[0]*.45,sin(h[2])*r*h[0]*.45,.15),Vector3(r*h[0],r*h[1],.05),Color("26242a"),t*Basis(Vector3.BACK,h[2]))
	b.rod(p+t.z*.1,p+t.z*.2,r*.1,Color("c83a30"),7)

static func gears(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var s=high/13.
	var t=Basis(Vector3.RIGHT,-.62)
	b.box(o+Vector3(0.,.5,-1.),Vector3(q.size.x-1.6,1.,q.size.y-3.),Color("6a5a50"))
	for r in [[-3.3,5.6,3.6,18,BRASS,.35],[2.1,4.7,2.02,10,COPPER,-.63],[4.9,7.6,1.8,9,GOLD,.7]]:
		var p=o+Vector3(0.,.6,-.6)+t*Vector3(r[0]*s,r[1]*s-.6,.4)
		b.rod(p-t.z*2.4*s,p,.34*s,IRON,8)
		b.rod(Vector3(p.x,o.y+.9,p.z-1.4),p-t.z*1.2*s,.3*s,IRON*1.2,6)
		turning(c,p,r[2]*s,.7*s,r[3],r[4],t,r[5]*(1. if k%2==0 else -1.))
	pipe(b,[o+Vector3(-q.size.x*.42,.9,1.6),o+Vector3(-q.size.x*.42,2.,1.6),o+Vector3(q.size.x*.4,2.,1.6),o+Vector3(q.size.x*.4,.9,1.6)],.22,COPPER)
	for i in 3:b.box(o+Vector3(-3.+i*3.,1.5,2.),Vector3(1.4,1.,.7),GREEN if i%2==0 else IRON)
	for i in 3:Kit.glow(b,o+Vector3(-3.+i*3.,1.6,2.37),Vector3(.8,.4,.05),[Color("ffb84a"),Color("8af0a0"),Color("ff7a5a")][i],Basis.IDENTITY,1.)
	c.vents.append([o+Vector3(q.size.x*.4,2.4,1.6),.3])
	c.light(o+Vector3(0.,4.,4.),Color(1.,.8,.5))

# Saat kulesi: tuğla gövde, dört yüzünde kadran, bakır külah, tepesinde çark.
static func tower(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var w=5.4
	var h=high*.62
	b.box(o+Vector3.UP*.7,Vector3(w+1.8,1.4,w+1.8),Color("6a5a50"))
	b.box(o+Vector3.UP*h*.5,Vector3(w,h,w),BRICK)
	for x in [-1.,1.]:
		for z in [-1.,1.]:b.rod(o+Vector3(x*w*.5,0.,z*w*.5),o+Vector3(x*w*.5,h+.4,z*w*.5),.4,BRASS*.9,8)
	for y in [h*.3,h*.62]:b.box(o+Vector3.UP*y,Vector3(w+.5,.34,w+.5),BRASS)
	for i in 3:
		for x in [-1.1,1.1]:Kit.glow(b,o+Vector3(x,h*(.16+.2*i),w*.5+.04),Vector3(.8,1.4,.06),Color("ffcf7a"),Basis.IDENTITY,.4)
	var y=h+2.4
	b.box(o+Vector3.UP*(h+.2),Vector3(w+1.4,.6,w+1.4),GOLD)
	b.box(o+Vector3.UP*y,Vector3(w+.7,4.4,w+.7),GREEN)
	face(b,o+Vector3(0.,y,w*.5+.62),2.,Basis(Vector3.RIGHT,-.24),k)
	for s in [-1.,1.]:face(b,o+Vector3(s*(w*.5+.5),y,0.),1.8,Basis(Vector3.UP,s*PI*.5),k+1)
	b.box(o+Vector3.UP*(y+2.4),Vector3(w+1.6,.5,w+1.6),GOLD)
	var r=w*.5+.7
	var top=o+Vector3.UP*high
	var e=[]
	for d in [[-1.,1.],[1.,1.],[1.,-1.],[-1.,-1.]]:e.append(o+Vector3(d[0]*r,y+2.6,d[1]*r))
	for i in 4:
		b.tri(e[i],e[(i+1)%4],top,COPPER*[1.1,.95,.8,.9][i])
		b.rod(e[i],top,.14,GOLD,5,.05)
	b.rod(top,top+Vector3.UP*1.2,.12,GOLD,5)
	b.box(o+Vector3(0.,1.7,w*.5+.1),Vector3(1.8,2.8,.2),Color("5a3a28"))
	c.vents.append([o+Vector3(w*.5+.6,h*.5,1.),.25])
	c.light(o+Vector3(0.,3.,w*.5+2.6),Color(1.,.8,.48))
	c.light(o+Vector3(0.,y,w*.5+3.),Color(1.,.88,.6)*.8)

# Atölye: testere dişli dam, ön yüzünde dönen çark, bacalar, borular.
static func works(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var w=q.size.x-3.
	var d=q.size.y-4.4
	var h=clampf(high*.36,3.4,5.4)
	b.box(o+Vector3(0.,h*.5,-.6),Vector3(w,h,d),BRICK*(1. if k%2==0 else 1.14))
	b.box(o+Vector3(0.,.4,-.6),Vector3(w+.4,.8,d+.4),Color("6a5a50"))
	b.box(o+Vector3(0.,h,-.6),Vector3(w+.5,.4,d+.5),BRASS)
	var n=4
	for i in n:
		var x0=-w*.5+w*i/n
		var x1=x0+w/n
		var z0=-.6-d*.5
		var z1=-.6+d*.5
		var a=o+Vector3(x0,h+.2,z1)
		var e=o+Vector3(x1,h+.2,z1)
		var top=o+Vector3(x0,h+1.9,z1)
		var back=Vector3(0.,0.,z0-z1)
		b.tri(a,e,top,BRICK*.9)
		b.quad(top,e,e+back,top+back,GREEN*1.3 if i%2==0 else COPPER)
		b.quad(a,top,top+back,a+back,Color("ffdf9a")*.8)
	for i in 4:
		var x=-w*.38+i*w*.253
		if i==1:continue
		b.box(o+Vector3(x,h*.5,d*.5-.56),Vector3(1.7,h*.56,.1),IRON)
		Kit.glow(b,o+Vector3(x,h*.5,d*.5-.5),Vector3(1.4,h*.48,.06),Color("ffcf7a"),Basis.IDENTITY,.45)
	var t=Basis(Vector3.RIGHT,-.5)
	turning(c,o+Vector3(-w*.127,h*.62,d*.5+.5),minf(1.7,h*.4),.4,12,GOLD if k%2==0 else COPPER,t,.4 if k%2==0 else -.4)
	var p=o+Vector3(w*.36,0.,-d*.5+.6)
	b.rod(p,p+Vector3.UP*(high-.6),.75,BRICK*.8,10,.55)
	b.rod(p+Vector3.UP*(high-1.2),p+Vector3.UP*(high-.4),.8,BRASS,10)
	c.vents.append([p+Vector3.UP*high,.6])
	pipe(b,[o+Vector3(-w*.5-.5,0.,1.),o+Vector3(-w*.5-.5,h+1.2,1.),o+Vector3(-w*.2,h+2.2,1.),o+Vector3(-w*.2,h+.6,1.)],.24,COPPER)
	for i in 3:b.rod(o+Vector3(w*.2+i*1.1,0.,d*.5+.9),o+Vector3(w*.2+i*1.1,1.2,d*.5+.9),.46,[COPPER,BRASS][i%2],10)
	for i in 2:c.person(o+Vector3(-w*.4+i*1.4,0.,d*.5+1.),Basis.IDENTITY)
	c.light(o+Vector3(0.,h*.7,d*.5+2.4),Color(1.,.8,.5))

static func boilers(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	b.box(o+Vector3.UP*.3,Vector3(q.size.x-1.,.6,q.size.y-1.6),Color("6a5a50"))
	for i in 3:
		var p=o+Vector3(-3.9+i*3.9,.6,-.6+.7*(i%2))
		var h=(high-2.)*(.8+.1*((i+k)%3))
		var col=[COPPER,BRASS,GREEN*1.2][(i+k)%3]
		Balloons.lathe(b,p,[[0.,1.5],[h*.8,1.5],[h*.93,1.1],[h,.4]],14,func(j,r):return col*(1. if j%2==0 else .93)*(1.+.05*r))
		for y in [.2,.5,.78]:b.rod(p+Vector3.UP*h*y,p+Vector3.UP*(h*y+.2),1.58,GOLD,14,-1.,false)
		b.rod(p+Vector3.UP*h,p+Vector3.UP*(h+.9),.24,IRON,7)
		face(b,p+Vector3(0.,h*.62,1.56),.6,Basis(Vector3.RIGHT,-.3),i+k)
		b.box(p+Vector3(0.,.8,1.45),Vector3(1.1,.9,.2),IRON)
		Kit.glow(b,p+Vector3(0.,.8,1.57),Vector3(.8,.5,.05),Color("ff8a3a"),Basis.IDENTITY,1.4)
		if i<2:pipe(b,[p+Vector3(0.,h*.7,-1.3),p+Vector3(0.,h+.6,-1.3),p+Vector3(3.9,h+.6,-1.3),p+Vector3(3.9,h*.6,-1.3)],.2,COPPER)
	c.vents.append([o+Vector3(0.,high-.6,-.2),.5])
	c.light(o+Vector3(0.,1.6,3.6),Color(1.,.6,.3))

# Çerçevede sallanan sarkaç.
static func pendulum(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var h=high-1.2
	b.box(o+Vector3.UP*.3,Vector3(6.4,.6,4.),Color("6a5a50"))
	for s in [-1.,1.]:
		b.rod(o+Vector3(s*2.6,.5,1.),o+Vector3(s*1.8,h,-1.4),.22,GREEN,7)
		b.rod(o+Vector3(s*2.6,.5,-1.6),o+Vector3(s*1.8,h,-1.4),.22,GREEN,7)
	b.box(o+Vector3(0.,h,-1.4),Vector3(4.8,.6,.8),BRASS)
	face(b,o+Vector3(0.,h+.2,-.8),1.1,Basis(Vector3.RIGHT,-.6),k)
	var node=Node3D.new()
	node.position=o+Vector3(0.,h-.4,-1.)
	c.add_child(node)
	var g=c.batch()
	var l=h-1.9
	var way=Vector3(0.,-1.,.3).normalized()
	g.rod(Vector3.ZERO,way*l,.1,GOLD,6)
	g.rod(way*l-Vector3(0.,.1,.16),way*l+Vector3(0.,.1,.24),1.1,GOLD,16)
	g.rod(way*l+Vector3(0.,.1,.24),way*l+Vector3(0.,.12,.3),.6,COPPER,12)
	g.put(node,c.objects)
	c.waves.append([node,k*.8,.34,node.position.y])
	c.light(o+Vector3(0.,2.4,3.),Color(1.,.82,.5)*.8)

static func valve(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var h=high*.5
	for i in 3:
		var z=-1.8+i*1.3
		var y=h-.5*i
		pipe(b,[o+Vector3(-3.,0.,z),o+Vector3(-3.,y,z),o+Vector3(2.6-.8*i,y,z),o+Vector3(2.6-.8*i,0.,z)],.3,[COPPER,BRASS,COPPER*.8][i])
	wheel(b,o+Vector3(-.6,h+1.,-.4),.9,.18,0,Color("c83a30"),Basis(Vector3.RIGHT,-.9))
	b.rod(o+Vector3(-.6,h-.3,-.9),o+Vector3(-.6,h+1.,-.4),.12,IRON,6)
	face(b,o+Vector3(1.2,h+.5,.2),.6,Basis(Vector3.RIGHT,-.7),k)
	c.vents.append([o+Vector3(2.6,h+.4,-1.8),.35])
	c.person(o+Vector3(-1.4,0.,2.6),Basis.IDENTITY)

static func crates(c,q:Rect2,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	for i in 4:
		var p=o+Vector3(-2.1+(i%2)*2.4,.7,-1.2+int(i/2.)*2.1)
		b.box(p,Vector3(1.7,1.4,1.5),Color("7a5638")*(1.+.1*(i%2)),Basis(Vector3.UP,.1*sin(i*2.+k)))
		b.box(p+Vector3.UP*.72,Vector3(1.8,.1,.24),BRASS,Basis(Vector3.UP,.1*sin(i*2.+k)))
		if i%2==0:wheel(b,p+Vector3.UP*.9,.6,.16,8,[GOLD,COPPER][int(i/2.)],Basis(Vector3.RIGHT,-PI*.5))
	for i in 3:wheel(b,o+Vector3(2.8,.2+i*.24,-.6+.1*i),1.1-.16*i,.2,10,[BRASS,IRON*1.4,COPPER][i],Basis(Vector3.UP,i*.4)*Basis(Vector3.RIGHT,-PI*.5))

# Kum saati: pirinç çerçeve, cam boğum, akan kum.
static func glass(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var h=high-1.
	var r=2.7
	for y in [0.,h-1.]:
		b.rod(o+Vector3.UP*y,o+Vector3.UP*(y+.6),r+1.1,BRASS,18)
		b.rod(o+Vector3.UP*(y+.6),o+Vector3.UP*(y+.9),r+.7,GOLD,18)
	for i in 4:
		var a=TAU*(i+.5)/4.
		b.rod(o+Vector3(cos(a)*(r+.7),.6,sin(a)*(r+.7)),o+Vector3(cos(a)*(r+.7),h-.8,sin(a)*(r+.7)),.2,COPPER,7)
	var m=h*.5
	var sand=Color("f0c468")
	var pane=Color("9ac4c4")
	Balloons.lathe(b,o+Vector3.UP*.9,[[0.,r],[m*.42,r*.86],[m*.62,r*.5]],16,func(i,_r):return sand*(1. if i%2==0 else .95))
	Balloons.lathe(b,o+Vector3.UP*(.9+m*.62),[[0.,r*.62],[m*.2,.3],[m*.42,.5]],16,func(i,_r):return pane*(1. if i%2==0 else .9))
	Balloons.lathe(b,o+Vector3.UP*(m+.6),[[0.,.4],[m*.36,r*.7]],16,func(i,_r):return sand*(1. if i%2==0 else .95))
	Balloons.lathe(b,o+Vector3.UP*(m+.6+m*.36),[[0.,r*.7],[m*.24,r],[m*.42,r]],16,func(i,_r):return pane*(1. if i%2==0 else .9))
	for i in 3:b.box(o+Vector3(-1.4+.5*i,m*1.62,r*.94),Vector3(.24,1.4-.3*i,.1),Color("e8f6f4"),Basis(Vector3.BACK,-.1))
	for i in 2:c.person(o+Vector3(-3.+i*5.6,0.,4.2),Basis.IDENTITY)
	c.light(o+Vector3(0.,3.,5.),Color(1.,.84,.54)*1.1)

# Kurmalı pirinç fil, sırtında anahtar.
static func elephant(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var s=high/11.
	var way=1. if k%2==0 else -1.
	var at=func(x:float,y:float,z:float)->Vector3:return o+Vector3(x*way,y,z)*s
	b.box(o+Vector3.UP*.3,Vector3(15.,.6,8.)*s,Color("6a5a50"))
	for x in [-2.8,1.8]:
		for z in [-1.4,1.6]:
			b.rod(at.call(x,.4,z),at.call(x,3.8,z),.85*s,COPPER,10,1.*s)
			b.rod(at.call(x,.4,z),at.call(x,1.,z),1.05*s,IRON,10)
			b.rod(at.call(x,2.2,z),at.call(x,2.5,z),1.*s,GOLD,10)
	var t=Basis(Vector3.BACK,-PI*.5*way)
	Balloons.lathe(b,at.call(-4.8,5.4,0.),[[0.,1.4*s],[1.2*s,2.5*s],[4.*s,2.8*s],[6.4*s,2.4*s],[7.8*s,1.6*s]],16,func(i,r):return (BRASS if r%2==0 else BRASS*1.1)*(1. if i%2==0 else .94),t)
	for x in [-3.2,.4]:b.rod(at.call(x,5.4,0.),at.call(x+.4,5.4,0.),2.92*s,COPPER,16,-1.,false)
	# Baş, kulaklar, hortum, dişler.
	var h=at.call(4.6,6.6,.3)
	Balloons.lathe(b,h-Vector3.UP*1.8*s,[[0.,.8*s],[.8*s,1.7*s],[2.2*s,1.9*s],[3.2*s,1.2*s],[3.5*s,.1]],14,func(i,_r):return BRASS*(1.06 if i%2==0 else .98))
	for e in [-1.,1.]:
		b.rod(h+Vector3(-.4*way,.3,e*1.6)*s,h+Vector3(-.7*way,.3,e*2.)*s,1.7*s,COPPER,12)
		wheel(b,h+Vector3(-.7*way,.3,e*2.1)*s,1.2*s,.16*s,10,GOLD,Basis(Vector3.UP,0. if e>0. else PI))
		b.rod(h+Vector3(1.4*way,.5,e*1.)*s,h+Vector3(1.8*way,.5,e*1.2)*s,.34*s,IRON,8)
		Kit.glow(b,h+Vector3(1.8*way,.5,e*1.22)*s,Vector3(.3,.3,.3)*s,Color("8af0ff"),Basis.IDENTITY,1.4)
		b.rod(h+Vector3(1.3*way,-.9,e*.8)*s,h+Vector3(3.*way,-1.,e*1.2)*s,.22*s,CREAM,6,.05)
	var had=h+Vector3(1.6*way,-.3,0.)*s
	for i in 7:
		var a=i/6.
		var e=h+Vector3((1.8+1.3*sin(a*2.6))*way,-.5-3.6*a+1.1*a*a,.3*a)*s
		b.rod(had,e,(.66-.06*i)*s,[COPPER,GOLD][i%2],9)
		had=e
	c.vents.append([had+Vector3.UP*.3,.3])
	b.rod(at.call(-1.,8.1,0.),at.call(-1.,9.2,0.),.24*s,IRON,7)
	turning(c,at.call(-1.,9.4,0.),1.3*s,.3*s,0,GOLD,Basis(Vector3.RIGHT,-PI*.5),.8)
	for i in 2:c.person(o+Vector3(-4.+i*7.,.0,4.8*s),Basis.IDENTITY)
	c.light(o+Vector3(0.,4.,5.5),Color(1.,.82,.5)*1.1)
