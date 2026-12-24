extends RefCounted
# Oyuncak parkı: harfli dev bloklar, kurmalı robotlar, halka kulesi, topaçlar, rayında dönen
# oyuncak tren, boya kalemleri, oyuncak ayı, kutudan çıkan palyaço, tuğladan kale.
const Kit=preload("res://world/kit.gd")
const L=preload("res://world/land.gd")
const Balloons=preload("res://race/sites/balloons.gd")
const HUES:=[Color("d93a2e"),Color("f2b52a"),Color("2f7fc4"),Color("3f9e58"),Color("e8743a"),Color("8a55b8")]
const CREAM:=Color("f3ead6")
const PINE:=Color("d8b07a")

static func build(c):
	var rng=c.rng
	var track=c.track
	c.beside([14.,12.],2,2.6,func(q,room,k):
		if room<9.:return false
		castle(c,q,minf(room,14.),k)
		return true,.2,41)
	c.beside([26.,16.],2,2.6,func(q,room,k):
		if room<4.6:return false
		train(c,q,k)
		return true,.55,41)
	c.beside([11.,10.],18,2.6,func(q,room,k):
		if room<5.:return false
		var h=minf(room,13.)
		match k%6:
			0:robot(c,q,h,k)
			1:rings(c,q,h)
			2:cubes(c,q,h,k)
			3:bear(c,q,h)
			4:jack(c,q,h)
			_:duck(c,q,h,k)
		return true,.3)
	c.beside([10.,8.],10,2.4,func(q,room,k):
		if room<3.4:return false
		if k%3==0:pencils(c,q,minf(room,9.),k)
		elif k%3==1:tops(c,q)
		else:soldiers(c,q,minf(room,5.6))
		return true,.8)
	c.pack([[12.,11.],[8.,8.]],3.,3.,.4,func(q,room):
		if room<4. or track.beyond(q.get_center())>34.:return false
		var h=minf(room,rng.randf_range(6.,12.))
		if q.size.x<10.:
			if rng.randf()<.5:cubes(c,q,minf(h,7.),rng.randi()%6)
			else:tops(c,q)
			return true
		match rng.randi()%6:
			0:robot(c,q,h,rng.randi()%6)
			1:rings(c,q,h)
			2:cubes(c,q,h,rng.randi()%6)
			3:duck(c,q,h,rng.randi()%6)
			4:pencils(c,q,h,rng.randi()%6)
			_:marbles(c,q)
		return true)
	c.lamps(40.,1.5,6.)
	c.along_road(8.,1.9,func(p,out,i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,1.):return
		var b=c.at(q)
		var t=Basis(Vector3.UP.cross(out),Vector3.UP,out)
		var col=HUES[i%6]
		if i%3==0:brick(b,p,t,col,2 if i%2==0 else 3)
		elif i%3==1:
			ball(b,p+Vector3.UP*.7,.7,col,CREAM)
		else:
			for k in 2:block(b,p+t*Vector3(k*1.1-.55,.5,0.),1.,HUES[(i+k)%6],"ABCDEFGHKLMNOPRSTUVYZ"[(i+k*5)%21],t*Basis(Vector3.UP,.2*k-.1))
		c.busy.append([q,1.4]))
	c.sponsors(120.,1.6)

# Harfli tahta blok.
static func block(b,p:Vector3,s:float,col:Color,letter:String,t:Basis):
	b.box(p,Vector3.ONE*s,PINE,t)
	for d in [t.z,t.x,-t.x,t.y]:
		var z:Vector3=d
		var y=Vector3.UP if absf(z.y)<.5 else -t.z
		var x=y.cross(z).normalized()
		var f=Basis(x,y,z)
		b.box(p+z*s*.5,Vector3(s*.92,s*.92,s*.04),col,f)
		b.box(p+z*s*.52,Vector3(s*.74,s*.74,s*.04),CREAM,f)
		Kit.words(b,letter,p+z*s*.55,s*.56,col,f)

static func ball(b,p:Vector3,r:float,col:Color,two:Color):
	Balloons.lathe(b,p,[[-r,.02],[-r*.7,r*.71],[-r*.26,r*.97],[r*.26,r*.97],[r*.7,r*.71],[r,.02]],12,func(i,k):return two if k==2 else (col if i%4<2 or k==0 or k==4 else col*1.12))

# Birbirine geçen oyuncak tuğla.
static func brick(b,p:Vector3,t:Basis,col:Color,n:int):
	b.box(p+Vector3.UP*.4,Vector3(n*.7,.8,1.4),col,t)
	for i in n:
		for z in [-.35,.35]:b.rod(p+t*Vector3((i-(n-1)*.5)*.7,.8,z),p+t*Vector3((i-(n-1)*.5)*.7,.96,z),.22,col*1.08,8)

static func cubes(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var s=minf(q.size.x*.3,3.4)
	var word=["APEX","PLAY","TOYS","DRIFT","JOY","BLOCK"][k%6]
	var i=0
	for r in 3:
		if (r+1)*s>high:break
		for x in 3-r:
			var p=o+Vector3((x-(2-r)*.5)*s*1.06,s*(r+.5),.3*((x+r)%2))
			block(b,p,s,HUES[(k+i)%6],word[i%word.length()],Basis(Vector3.UP,[.12,-.1,.2,-.22,.05,.3][i%6]))
			i+=1

# Halka kulesi.
static func rings(c,q:Rect2,high:float):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	b.rod(o,o+Vector3.UP*.7,4.2,PINE,18)
	b.rod(o,o+Vector3.UP*(high-1.4),.6,CREAM,9)
	var h=(high-2.4)/5.
	for i in 5:
		var r=3.9-.52*i
		var y=.7+h*i
		b.rod(o+Vector3.UP*y,o+Vector3.UP*(y+h*.5),r*.86,HUES[i],18,r,false)
		b.rod(o+Vector3.UP*(y+h*.5),o+Vector3.UP*(y+h),r,HUES[i]*1.06,18,r*.8)
	ball(b,o+Vector3.UP*(high-1.2),1.1,HUES[5],HUES[5])

# Teneke robot; sırtındaki kurma kolu döner.
static func robot(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var s=high/9.4
	var col=[Color("8fa3ad"),HUES[0],HUES[2]][k%3]
	var two=HUES[(k+1)%6]
	for e in [-1.,1.]:
		b.box(o+Vector3(e*1.1,.4,.3)*s,Vector3(1.6,.8,2.4)*s,two)
		b.box(o+Vector3(e*1.1,1.6,0.)*s,Vector3(1.,1.8,1.1)*s,col*.8)
		b.rod(o+Vector3(e*2.2,5.,0.)*s,o+Vector3(e*2.7,5.,0.)*s,.5*s,Kit.STEEL,9)
		b.box(o+Vector3(e*2.9,3.8,.5)*s,Vector3(.8,2.6,.9)*s,col*.9,Basis(Vector3.RIGHT,-.35))
		for z in [-1.,1.]:b.box(o+Vector3(e*2.9+z*.3,2.4,1.1)*s,Vector3(.24,.8,.5)*s,two)
	b.box(o+Vector3(0.,4.1,0.)*s,Vector3(4.2,3.4,2.8)*s,col)
	b.box(o+Vector3(0.,4.3,1.44)*s,Vector3(3.2,2.2,.1)*s,two)
	for i in 3:
		b.rod(o+Vector3((i-1)*.9,4.8,1.46)*s,o+Vector3((i-1)*.9,4.8,1.6)*s,.34*s,CREAM,10)
		Kit.glow(b,o+Vector3((i-1)*.9,3.8,1.54)*s,Vector3(.5,.5,.1)*s,HUES[i],Basis.IDENTITY,.8)
	b.box(o+Vector3(0.,7.,0.)*s,Vector3(2.8,2.,2.2)*s,col*1.06)
	for e in [-1.,1.]:
		b.rod(o+Vector3(e*.66,7.3,1.1)*s,o+Vector3(e*.66,7.3,1.3)*s,.44*s,Kit.DARK,10)
		Kit.glow(b,o+Vector3(e*.66,7.3,1.34)*s,Vector3(.44,.44,.1)*s,Color("ffe27a"),Basis.IDENTITY,.9)
		b.rod(o+Vector3(e*1.4,7.,0.)*s,o+Vector3(e*1.8,7.,0.)*s,.4*s,two,8)
	for i in 5:b.box(o+Vector3(-.8+.4*i,6.4,1.12)*s,Vector3(.26,.4,.08)*s,CREAM)
	b.rod(o+Vector3(0.,8.,0.)*s,o+Vector3(0.,8.9,0.)*s,.1*s,Kit.STEEL,5)
	Kit.glow(b,o+Vector3(0.,9.1,0.)*s,Vector3(.5,.5,.5)*s,HUES[0],Basis.IDENTITY,.9)
	var hub=Node3D.new()
	hub.position=o+Vector3(2.4,5.8,-1.9)*s
	c.add_child(hub)
	var w=c.batch()
	w.rod(Vector3.ZERO,Vector3(0.,0.,-.8)*s,.16*s,HUES[1],6)
	for e in [-1.,1.]:
		w.box(Vector3(e*.8,0.,-.8)*s,Vector3(1.1,1.4,.2)*s,HUES[1])
	w.put(hub,c.objects)
	c.spinners.append([hub,.25])

static func bear(c,q:Rect2,high:float):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var s=high/8.6
	var fur=Color("a5713f")
	var pale=Color("e0bc8a")
	ball(b,o+Vector3(0.,2.6,0.)*s,2.6*s,fur,fur*1.04)
	ball(b,o+Vector3(0.,2.5,.9)*s,1.9*s,pale,pale)
	ball(b,o+Vector3(0.,6.1,.2)*s,1.9*s,fur,fur*1.04)
	ball(b,o+Vector3(0.,5.7,1.6)*s,.8*s,pale,pale)
	b.box(o+Vector3(0.,6.,2.4)*s,Vector3(.5,.34,.3)*s,Kit.DARK)
	for e in [-1.,1.]:
		ball(b,o+Vector3(e*1.5,7.5,0.)*s,.74*s,fur,pale)
		b.box(o+Vector3(e*.7,6.6,1.8)*s,Vector3(.34,.4,.24)*s,Kit.DARK)
		b.rod(o+Vector3(e*1.8,4.2,.4)*s,o+Vector3(e*2.9,2.4,1.6)*s,.8*s,fur,9,.7*s)
		b.rod(o+Vector3(e*1.3,.9,1.)*s,o+Vector3(e*2.,.9,3.2)*s,.95*s,fur,10,.9*s)
		b.rod(o+Vector3(e*2.,.9,3.2)*s,o+Vector3(e*2.02,.9,3.26)*s,.7*s,pale,10)
	for e in [-1.,1.]:b.tri(o+Vector3(0.,4.6,2.)*s,o+Vector3(e*1.5,5.2,1.9)*s,o+Vector3(e*1.5,4.,1.9)*s,HUES[0])
	b.box(o+Vector3(0.,4.6,2.1)*s,Vector3(.5,.5,.4)*s,HUES[0]*.8)

static func jack(c,q:Rect2,high:float):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var s=high/9.6
	b.box(o+Vector3(0.,1.9,0.)*s,Vector3(4.,3.8,4.)*s,HUES[2])
	for e in [-1.,1.]:
		for z in [-1.,1.]:b.box(o+Vector3(e*2.,1.9,z*2.)*s,Vector3(.3,4.,.3)*s,HUES[1])
	for i in 4:
		var a=i*PI*.5
		var d=Vector3(sin(a),0.,cos(a))
		var x=Vector3(d.z,0.,-d.x)
		b.quad(o+(d*2.05+Vector3.UP*.5)*s,o+(d*2.05+Vector3.UP*1.9-x*1.4)*s,o+(d*2.05+Vector3.UP*3.3)*s,o+(d*2.05+Vector3.UP*1.9+x*1.4)*s,HUES[(i+3)%6])
	b.box(o+Vector3(0.,5.,-2.6)*s,Vector3(4.,.3,3.4)*s,HUES[2]*.9,Basis(Vector3.RIGHT,1.1))
	var had=null
	for i in 41:
		var a=i*.8
		var p=o+Vector3(cos(a)*.8,3.6+i*.065,sin(a)*.8)*s
		if had!=null:b.rod(had,p,.12*s,Color("c9d2d6"),4,-1.,false)
		had=p
	ball(b,o+Vector3(0.,7.2,0.)*s,1.2*s,Color("f3d2b0"),Color("f3d2b0"))
	b.box(o+Vector3(0.,7.1,1.2)*s,Vector3(.5,.5,.5)*s,HUES[0])
	for e in [-1.,1.]:
		b.box(o+Vector3(e*.5,7.6,1.05)*s,Vector3(.3,.4,.2)*s,Kit.DARK)
		ball(b,o+Vector3(e*1.3,7.4,0.)*s,.6*s,HUES[4],HUES[4])
		b.rod(o+Vector3(e*.8,6.2,.1)*s,o+Vector3(e*2.4,6.8,.8)*s,.3*s,HUES[5],6)
	b.rod(o+Vector3(0.,8.1,0.)*s,o+Vector3(.4,9.6,0.)*s,.9*s,HUES[3],9,.06)

static func duck(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var s=minf(high,8.)/7.
	var y=Color("f6c92e")
	b.box(o+Vector3(0.,.9,0.)*s,Vector3(6.6,.5,3.4)*s,HUES[0])
	for x in [-2.2,2.2]:
		for z in [-1.8,1.8]:b.rod(o+Vector3(x,.8,z-.2)*s,o+Vector3(x,.8,z+.2)*s,.8*s,HUES[2],12)
	Balloons.lathe(b,o+Vector3(-.4,2.9,0.)*s,[[-2.7*s,.1],[-1.9*s,1.1*s],[-.4*s,1.8*s],[1.2*s,1.5*s],[2.2*s,.5*s]],12,func(i,r):return y*(1. if (i+r)%2==0 else .96),Basis(Vector3.BACK,-PI*.5))
	ball(b,o+Vector3(1.5,5.2,0.)*s,1.35*s,y,y)
	b.box(o+Vector3(3.,5.,0.)*s,Vector3(1.2,.4,1.1)*s,HUES[4])
	for e in [-1.,1.]:
		b.box(o+Vector3(2.2,5.6,e*.9)*s,Vector3(.36,.44,.3)*s,Kit.DARK)
		b.box(o+Vector3(-.6,3.2,e*1.75)*s,Vector3(2.2,1.2,.3)*s,y*.88,Basis(Vector3.BACK,.2))
	for i in 5:b.rod(o+Vector3(3.3+i*.6,.9-.1*i,.2*sin(i*2.))*s,o+Vector3(3.9+i*.6,.8-.1*i,.2*sin(i*2.+2.))*s,.08*s,CREAM,4)

static func pencils(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	for i in 5:
		var p=o+Vector3(-3.4+i*1.7,0.,.5*(i%2))
		var h=high*[.8,.94,.7,.88,.76][(i+k)%5]
		var col=HUES[(i+k)%6]
		var lean=Vector3(.06*(i-2),0.,-.05)*h
		var top=p+lean+Vector3.UP*h
		b.rod(p-Vector3.UP*.4,p+(top-p)*.8,.72,col,6)
		b.rod(p+(top-p)*.8,p+(top-p)*.95,.72,Color("ecd2a4"),6,.2)
		b.rod(p+(top-p)*.95,top,.2,col,6,.02)
	b.box(o+Vector3(0.,.8,1.7),Vector3(8.,1.6,.5),HUES[(k+2)%6])
	Kit.words(b,"COLORS",o+Vector3(0.,.85,1.98),.9,CREAM)

# Topaçlar: ortadaki döner.
static func tops(c,q:Rect2):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	for i in 2:
		var p=o+Vector3(-2.+i*4.2,1.7,.6-i)
		var node=Node3D.new()
		node.position=p
		c.add_child(node)
		var w=c.batch()
		var z=[[-1.6,.06],[-.6,.9],[0.,1.7],[.5,1.5],[.8,.4],[1.9,.14]]
		Balloons.lathe(w,Vector3.ZERO,z,12,func(n,r):return HUES[(int(n/2.)+r+i)%6])
		w.rod(Vector3(0.,1.8,0.),Vector3(0.,2.1,0.),.3,HUES[0],8)
		node.rotation=Vector3(.12,0.,.14)
		w.put(node,c.objects)
		c.waves.append([node,c.rng.randf()*TAU,.09,p.y])
		b.rod(o+Vector3(-2.+i*4.2,.02,.6-i),o+Vector3(-2.+i*4.2,.08,.6-i),1.3,Color("6b6a66"),12)

static func soldiers(c,q:Rect2,high:float):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var s=high/5.2
	for i in 4:
		var p=o+Vector3(-3.4+i*2.3,0.,.6*(i%2))
		b.rod(p,p+Vector3.UP*.3*s,.8*s,HUES[3],10)
		for e in [-1.,1.]:b.rod(p+Vector3(e*.24,.3,0.)*s,p+Vector3(e*.24,1.5,0.)*s,.22*s,CREAM,6)
		b.rod(p+Vector3(0.,1.5,0.)*s,p+Vector3(0.,2.9,0.)*s,.5*s,HUES[0],9,.56*s)
		for e in [-1.,1.]:b.box(p+Vector3(e*.2,2.2,.5)*s,Vector3(.12,1.3,.14)*s,CREAM,Basis(Vector3.BACK,e*.3))
		b.rod(p+Vector3(0.,2.9,0.)*s,p+Vector3(0.,3.5,0.)*s,.34*s,Color("f3d2b0"),8)
		b.rod(p+Vector3(0.,3.5,0.)*s,p+Vector3(0.,4.6,0.)*s,.42*s,Kit.DARK,9,.48*s)
		b.box(p+Vector3(0.,3.9,.46)*s,Vector3(.3,.3,.08)*s,HUES[1])
		b.rod(p+Vector3(.64,.6,.2)*s,p+Vector3(.64,4.4,.2)*s,.07*s,Color("6b4a30"),4)

static func marbles(c,q:Rect2):
	var rng=c.rng
	var b=c.at(q.get_center())
	for i in 8:
		var p=q.position+q.size*Vector2(rng.randf_range(.14,.86),rng.randf_range(.14,.86))
		var r=rng.randf_range(.5,1.3)
		ball(b,L.xyz(p,r),r,HUES[i%6],[CREAM,HUES[(i+2)%6]][i%2])

# Tuğladan kale.
static func castle(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var w=q.size.x*.5-2.
	var d=q.size.y*.5-2.
	for i in 4:
		var s=[Vector2(-1,1),Vector2(1,1),Vector2(1,-1),Vector2(-1,-1)][i]
		var p=o+Vector3(s.x*w,0.,s.y*d)
		var h=high*(.62 if s.y>0. else .74)
		var n=int(h/1.1)
		for r in n:b.box(p+Vector3.UP*(r+.5)*1.1,Vector3(3.,1.04,3.),HUES[(r+i+k)%4])
		for x in [-1.,0.,1.]:
			for z in [-1.,0.,1.]:b.rod(p+Vector3(x,n*1.1,z),p+Vector3(x,n*1.1+.26,z),.34,HUES[(n-1+i+k)%4]*1.08,8)
		b.rod(p+Vector3.UP*(n*1.1+.2),p+Vector3.UP*(n*1.1+high*.2),1.3,HUES[(i+k+1)%4],10,.06)
		b.tri(p+Vector3.UP*(n*1.1+high*.2+1.2),p+Vector3.UP*(n*1.1+high*.2),p+Vector3(1.5,n*1.1+high*.2+.6,0.),HUES[4])
		b.rod(p+Vector3.UP*(n*1.1+high*.2-.2),p+Vector3.UP*(n*1.1+high*.2+1.2),.06,CREAM,4)
	for r in int(high*.38/1.1):
		for x in int(w*2./2.2):
			if r<2 and absf(x-(int(w*2./2.2)-1)*.5)<.9:continue
			b.box(o+Vector3(-w+1.1+x*2.2+(1.1 if r%2==0 else 0.)-.55,(r+.5)*1.1,d),Vector3(2.1,1.04,1.2),HUES[(r*2+x+k)%4])
	b.box(o+Vector3(0.,high*.24,-d),Vector3(w*2.,high*.48,1.4),HUES[2])
	c.light(o+Vector3(0.,2.,d+3.),Color(1.,.86,.62))

# Oval ray üstünde dönen oyuncak tren.
static func train(c,q:Rect2,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var rx=q.size.x*.5-3.
	var rz=q.size.y*.5-3.
	var had=null
	for i in 37:
		var a=TAU*i/36.
		var p=o+Vector3(cos(a)*rx,.24,sin(a)*rz)
		var t=Vector3(-sin(a)*rx,0.,cos(a)*rz).normalized()
		var n=Vector3(t.z,0.,-t.x)
		b.box(p-Vector3.UP*.1,Vector3(2.4,.18,.5),PINE,Basis(n,Vector3.UP,t))
		if had!=null:
			for s in [-.7,.7]:b.rod(had[0]+had[1]*s+Vector3.UP*.12,p+n*s+Vector3.UP*.12,.1,HUES[2],4)
		had=[p,n]
	for i in 5:
		var a=.4-i*.36
		var p=o+Vector3(cos(a+1.2)*rx,.5,sin(a+1.2)*rz)
		var t=Vector3(-sin(a+1.2)*rx,0.,cos(a+1.2)*rz).normalized()
		var f=Basis(t,Vector3.UP,t.cross(Vector3.UP))
		for x in [-1.,1.]:
			for z in [-.8,.8]:b.rod(p+f*Vector3(x*.9,.2,z-.1),p+f*Vector3(x*.9,.2,z+.1),.46,HUES[1],10)
		if i==0:
			b.box(p+f*Vector3(-.9,1.7,0.),Vector3(1.4,2.4,1.9),HUES[0],f)
			b.box(p+f*Vector3(-.9,3.,0.),Vector3(1.8,.24,2.2),HUES[2],f)
			b.rod(p+f*Vector3(-.4,1.2,0.),p+f*Vector3(1.8,1.2,0.),.78,HUES[3],11)
			b.rod(p+f*Vector3(1.2,1.8,0.),p+f*Vector3(1.2,3.,0.),.26,Kit.DARK,8,.42)
			b.box(p+f*Vector3(2.,.5,0.),Vector3(.6,.6,1.6),HUES[1],f)
			c.vents.append([p+Vector3.UP*3.4,.4])
		else:
			b.box(p+Vector3.UP*.9,Vector3(3.,1.1,1.8),HUES[(i+k)%6],f)
			for j in 3:ball(b,p+f*Vector3(-.9+j*.9,1.6,0.),.5,HUES[(i+j)%6],CREAM)
	# Ortada: tünel tepesi ve istasyon.
	b.rod(o,o+Vector3.UP*2.4,3.2,Color("6fa04a"),11,1.2)
	b.box(o+Vector3(-4.6,1.,.4),Vector3(2.6,2.,2.),HUES[1])
	b.box(o+Vector3(-4.6,2.2,.4),Vector3(3.2,.4,2.6),HUES[0])
	for i in 4:
		var p=o+Vector3(3.6+i*.9,0.,-1.+(i%2)*1.6)
		b.rod(p,p+Vector3.UP*.6,.14,PINE,5)
		b.rod(p+Vector3.UP*.5,p+Vector3.UP*2.,.7,HUES[3],8,.05)
