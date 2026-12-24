extends RefCounted
# Fener şenliği: gökte ışık dizileri, yolun üstünde süslü kapılar, dev ışıklı ejderha ve balıklar,
# kıvrık damlı dükkânlar, çay evleri, tezgâhlar, davul sahnesi, nilüferli havuzda yüzen fenerler.
const Kit=preload("res://world/kit.gd")
const L=preload("res://world/land.gd")
const Temple=preload("res://race/sites/temple.gd")
const RED:=Color("b5281e")
const GOLD:=Color("e8b440")
const JADE:=Color("2f7f6a")
const PAPER:=[Color("ff5a34"),Color("ffb13b"),Color("ff7a9a"),Color("ffd86a"),Color("6fe0c8"),Color("ff4a4a")]
const TILE:=[Color("33514f"),Color("3a4a66"),Color("4a3a40"),Color("6a4a30")]
const SIGNS:=["TEA","NOODLE","SILK","LUCK","DUMPLING","JADE","MOON","PAPER","WOK"]

static func build(c):
	var rng=c.rng
	var track=c.track
	gates(c)
	c.beside([22.,12.],4,2.4,func(q,room,k):
		if room<6.:return false
		if k%2==0:dragon(c,q,minf(room,9.))
		else:beasts(c,q,k)
		return true,.35,31)
	c.beside([14.,12.],3,2.4,func(q,room,k):
		if room<11.:return false
		tower(c,q,minf(room,19.),k)
		return true,.8,31)
	c.beside([18.,13.],3,2.2,func(q,room,k):
		if room<4.:return false
		if k==1:drums(c,q,room)
		else:pond(c,q)
		return true,.1,31)
	c.beside([12.,9.],34,2.2,func(q,room,k):
		if room<5.6:return false
		shop(c,q,minf(room,rng.randf_range(6.4,10.4)),k)
		return true)
	c.beside([8.,6.],16,2.2,func(q,room,k):
		if room<3.4:return false
		stall(c,q,k)
		return true,.25)
	c.pack([[16.,11.],[12.,9.],[8.,6.]],2.6,1.1,.72,func(q,room):
		if room<3.4 or track.beyond(q.get_center())>40.:return false
		if q.size.x<9.:stall(c,q,rng.randi()%12)
		elif room>12. and rng.randf()<.35:tower(c,q,minf(room,rng.randf_range(12.,20.)),rng.randi()%6)
		elif room>5.6:shop(c,q,minf(room,rng.randf_range(6.4,12.)),rng.randi()%18)
		else:pond(c,q)
		return true)
	strings(c)
	c.along_road(12.,1.3,func(p,out,i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,.6):return
		var b=c.at(q)
		var x=Vector3.UP.cross(out)
		b.rod(p,p+Vector3.UP*4.4,.13,RED,7)
		b.box(p+Vector3.UP*.3,Vector3(.6,.6,.6),Color("8f8b84"))
		b.rod(p+Vector3.UP*4.2-x*.9,p+Vector3.UP*4.2+x*.9,.08,RED,5)
		for s in [-1.,1.]:lamp(b,p+x*s*.8+Vector3.UP*3.4,.42,PAPER[(i+(0 if s<0. else 1))%6])
		c.light(p+Vector3.UP*3.4-out*1.6,Color(1.,.62,.36) if i%3!=2 else Color(1.,.78,.5))
		c.busy.append([q,.8]))
	c.along_road(7.4,2.,func(p,out,i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,1.):return
		var b=c.at(q)
		var t=Basis(Vector3.UP.cross(out),Vector3.UP,out)
		match i%4:
			0:
				b.rod(p,p+Vector3.UP*.8,.55,Color("3a6a8a"),9,.62)
				for k in 5:b.box(p+Vector3(cos(k*1.3)*.4,1.1+.2*(k%2),sin(k*1.3)*.4),Vector3(.5,.5,.5),[Color("4f8a4a"),Color("e87ab0"),GOLD][k%3],Basis(Vector3.UP,k))
			1:lion(b,p,Basis(t.x,Vector3.UP,-out))
			2:
				for k in 2:c.person(p+t*Vector3(k-.5,0.,.2),Basis(t.x,Vector3.UP,-out))
			_:lamp(b,p+Vector3.UP*.7,.6,PAPER[i%6])
		c.busy.append([q,1.1]),true)
	c.sponsors(120.,1.4,true)

# Kâğıt fener: karnı şişkin, altı üstü altın bilezikli, püsküllü.
static func lamp(b,p:Vector3,r:float,col:Color,day:=.85):
	var had=b.tag
	b.tag=Vector2(Kit.LIGHT,day)
	var z=[[-.8,.5],[-.35,.96],[.35,.96],[.8,.5]]
	for i in 3:b.rod(p+Vector3.UP*z[i][0]*r,p+Vector3.UP*z[i+1][0]*r,z[i][1]*r,col*(1.12 if i==1 else .92),8,z[i+1][1]*r,false)
	b.tag=had
	for s in [-1.,1.]:b.rod(p+Vector3.UP*s*.8*r,p+Vector3.UP*s*.98*r,.5*r,GOLD,8)
	b.box(p-Vector3.UP*1.4*r,Vector3(.12*r,.8*r,.12*r),RED)

static func lion(b,o:Vector3,t:Basis):
	var s=Color("b9b2a4")
	b.box(o+Vector3.UP*.35,Vector3(1.1,.7,1.1),s*.86,t)
	b.box(o+t*Vector3(0.,1.05,-.1),Vector3(.7,.8,.8),s,t)
	b.box(o+t*Vector3(0.,1.7,.15),Vector3(.8,.7,.7),s*1.06,t)
	for k in 5:b.box(o+t*Vector3(-.4+k*.2,2.05,-.05),Vector3(.24,.24,.6),s*.9,t)
	b.box(o+t*Vector3(0.,1.55,.54),Vector3(.44,.24,.1),RED,t)

# Yolu aşan üç damlı kapı.
static func gates(c):
	var track=c.track
	var m=70.
	var last=-999.
	var n=0
	while m<track.last-40.:
		if m-last>190. and absf(track.bend_at(m))<.012 and absf(track.bend_at(m+8.))<.012 and absf(track.bend_at(m-8.))<.012:
			last=m
			var t=c.spot(m,0.)
			var w=track.wall_at(m)+1.3
			var b=c.batch()
			var from=0
			for s in [-1.,1.]:
				b.box(Vector3(0.,.6,s*w),Vector3(1.4,1.2,1.4),Color("a8a294"))
				b.rod(Vector3(0.,1.2,s*w),Vector3(0.,6.6,s*w),.4,RED,9)
				b.rod(Vector3(0.,5.2,s*w),Vector3(0.,5.5,s*w),.5,GOLD,9)
				lamp(b,Vector3(0.,4.6,s*(w-1.2)),.66,PAPER[0])
				c.busy.append([track.place(m,s*w),1.8])
			b.box(Vector3(0.,6.2,0.),Vector3(.7,.9,w*2.),RED)
			b.box(Vector3(0.,7.4,0.),Vector3(.5,1.2,w*1.4),JADE)
			for s in [-1.,1.]:Kit.words(b,["LANTERN FESTIVAL","GOOD LUCK","MOONRISE GATE"][n%3],Vector3(s*.3,7.4,0.),.9,GOLD,Basis(Vector3.UP,s*PI*.5),1.)
			for k in 9:b.box(Vector3(0.,6.2,-w*.8+w*.2*k),Vector3(.8,.5,.5),GOLD if k%2==0 else JADE)
			roof(b,Vector3(0.,8.,0.),w*.86,1.7,TILE[0])
			for s in [-1.,1.]:roof(b,Vector3(0.,6.7,s*(w*.86)),w*.3,1.4,TILE[0])
			b.place(from,Vector3.ZERO,t.basis,t.origin)
			c.light(t.origin+Vector3.UP*4.6,Color(1.,.6,.36))
			b.put(c,c.objects)
			n+=1
		m+=4.

# Mahyası z boyunca, uçları kalkık dam.
static func roof(b,o:Vector3,hz:float,hx:float,col:Color):
	for e in [-1.,1.]:
		for i in 8:
			var a=-1.+i*.25
			var z=a+.25
			var up=func(u:float)->float:return .7*pow(absf(u),3.)
			var m0=o+Vector3(0.,1.1+up.call(a)*.5,a*hz)
			var m1=o+Vector3(0.,1.1+up.call(z)*.5,z*hz)
			var h0=o+Vector3(e*hx*.5,.42+up.call(a)*.7,a*hz)
			var h1=o+Vector3(e*hx*.5,.42+up.call(z)*.7,z*hz)
			var l0=o+Vector3(e*hx,up.call(a),a*hz)
			var l1=o+Vector3(e*hx,up.call(z),z*hz)
			b.quad(m0,h0,h1,m1,col*(1. if i%2==0 else .92))
			b.quad(h0,l0,l1,h1,col*(.94 if i%2==0 else 1.02))
			b.quad(l0,l0-Vector3.UP*.2,l1-Vector3.UP*.2,l1,RED)
	b.box(o+Vector3.UP*1.2,Vector3(.3,.3,hz*1.7),GOLD*.8)

static func shop(c,q:Rect2,high:float,k:int):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var w=q.size.x-2.4
	var d=q.size.y-2.6
	var floors=2 if high>8.4 else 1
	var y=0.
	b.box(o+Vector3.UP*.15,Vector3(w+1.,.3,d+1.),Color("8f8b84"))
	for f in floors:
		var h=3. if f==0 else 2.6
		var r=1.-.12*f
		Temple.storey(b,o+Vector3.UP*(y+.3),Vector3(w*r,h,d*r),.7)
		Temple.roof(b,o+Vector3.UP*(y+h+.2),w*r*.5+1.,d*r*.5+1.,1.9 if f==floors-1 else 1.2,TILE[(k+f)%4],.5,.7)
		for s in [-1.,1.]:lamp(b,o+Vector3(s*(w*r*.5+.6),y+h-.5,d*r*.5+.7),.42,PAPER[(k+f)%6])
		y+=h+(1. if f<floors-1 else 0.)
	var name=SIGNS[k%9]
	var tall=minf(1.,(w-1.)/Kit.width(name,1.))
	b.box(o+Vector3(0.,2.95,d*.5+1.),Vector3(Kit.width(name,tall)+.8,tall+.5,.16),Color("2a1c1a"))
	Kit.words(b,name,o+Vector3(0.,2.95,d*.5+1.1),tall,GOLD,Basis.IDENTITY,1.)
	if k%3==0:Pillar(b,o+Vector3(-w*.5-.3,1.2,d*.5+.9),SIGNS[(k+4)%9],3.4)

static func Pillar(b,o:Vector3,text:String,high:float):
	var n=mini(4,text.length())
	b.box(o+Vector3.UP*high*.5,Vector3(.9,high,.2),RED)
	for i in n:Kit.words(b,text[i],o+Vector3(0.,high-(i+.5)*high/n,.12),high/n*.6,GOLD,Basis.IDENTITY,1.)

# Çok katlı fener kulesi.
static func tower(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var n=clampi(int((high-3.)/3.2),2,5)
	var y=.4
	b.box(o+Vector3.UP*.3,Vector3(q.size.x-1.,.6,q.size.y-1.),Color("8f8b84"))
	for f in n:
		var w=(q.size.x-4.)*(1.-.13*f)
		var d=(q.size.y-4.)*(1.-.13*f)
		Temple.storey(b,o+Vector3.UP*y,Vector3(w,2.3,d),.8)
		Temple.roof(b,o+Vector3.UP*(y+2.1),w*.5+1.2,d*.5+1.2,1.1 if f<n-1 else 2.4,TILE[k%4],.55 if f<n-1 else .1,.8)
		for s in [-1.,1.]:lamp(b,o+Vector3(s*(w*.5+.9),y+1.4,d*.5+.9),.4,PAPER[(f+k)%6])
		y+=3.1
	b.rod(o+Vector3.UP*(y+1.2),o+Vector3.UP*(y+2.6),.2,GOLD,7,.04)
	c.light(o+Vector3(0.,3.,q.size.y*.5+1.),Color(1.,.68,.4))

static func stall(c,q:Rect2,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var col=[RED,JADE,Color("c9822c"),Color("7a4a8a")][k%4]
	for x in [-1.,1.]:
		for z in [-1.,1.]:b.rod(o+Vector3(x*2.6,0.,z*1.5),o+Vector3(x*2.6,2.6,z*1.5),.08,Color("5a3a2a"),5)
	b.box(o+Vector3(0.,.55,.9),Vector3(5.4,1.1,1.2),Color("7a5236"))
	for i in 8:b.quad(o+Vector3(-3.+i*.75,3.4,-1.8),o+Vector3(-3.+(i+1)*.75,3.4,-1.8),o+Vector3(-3.+(i+1)*.75,2.5,2.4),o+Vector3(-3.+i*.75,2.5,2.4),col if i%2==0 else Color("f0e6d2"))
	for i in 5:lamp(b,o+Vector3(-2.4+i*1.2,2.1,2.),.3,PAPER[(k+i)%6])
	for i in 9:b.box(o+Vector3(-2.3+i*.57,1.25,.9+.2*(i%2)),Vector3(.4,.3,.4),[Color("e8c26a"),Color("d8542f"),Color("6fa04a"),Color("f0e6d2")][(i+k)%4],Basis(Vector3.UP,i))
	c.person(o+Vector3(-.6,0.,-.4),Basis.IDENTITY)
	for i in 3:c.person(o+Vector3(-1.4+i*1.4,0.,2.7),Basis(Vector3.UP,PI))
	c.light(o+Vector3(0.,2.2,3.),Color(1.,.74,.44))

# İçi ışıklı dev ejderha: kıvrılan gövde, yeleli baş.
static func dragon(c,q:Rect2,high:float):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var w=q.size.x-4.
	b.box(o+Vector3.UP*.3,Vector3(w+2.,.6,5.),Color("6a2a24"))
	for z in [-2.5,2.5]:b.box(o+Vector3(0.,.62,z),Vector3(w+2.2,.16,.24),GOLD)
	for k in 9:b.box(o+Vector3(-w*.5+k*w/8.,.62,0.),Vector3(.9,.06,3.6),Color("8a3a2e"))
	var n=22
	var had=null
	for i in n+1:
		var u=i/float(n)
		var p=o+Vector3(-w*.5+w*u,1.7+(high-3.6)*(.5+.5*sin(u*TAU*1.5-1.2))*(.45+.55*u),1.3*sin(u*TAU*2.))
		var r=.34+.62*sin(PI*minf(1.,u*.8+.16))
		if had!=null:
			var tag=b.tag
			b.tag=Vector2(Kit.LIGHT,.9)
			b.rod(had,p,r,PAPER[0] if i%3!=0 else PAPER[1],9,r)
			b.tag=tag
			b.box((had+p)*.5+Vector3.UP*(r+.14),Vector3(.3,.6,.16),JADE,Basis(Vector3.BACK,.5))
			if i%3==1:b.rod(Vector3(p.x,o.y+.6,p.z),p-Vector3.UP*r*.8,.07,GOLD,4)
		had=p
	var h=had+Vector3(1.,.5,0.)
	Kit.glow(b,h,Vector3(1.9,1.4,1.6),PAPER[0],Basis.IDENTITY,.9)
	Kit.glow(b,h+Vector3(1.3,-.2,0.),Vector3(1.2,.7,1.2),PAPER[1],Basis.IDENTITY,.9)
	b.box(h+Vector3(1.2,-.75,0.),Vector3(1.2,.24,1.1),RED)
	for s in [-1.,1.]:
		Kit.glow(b,h+Vector3(.6,.5,s*.82),Vector3(.5,.5,.12),Color("fffbe0"),Basis.IDENTITY,1.)
		b.rod(h+Vector3(-.4,.6,s*.5),h+Vector3(-1.5,1.7,s*.9),.14,GOLD,5,.04)
		b.rod(h+Vector3(1.7,-.1,s*.5),h+Vector3(2.4,.8,s*1.3),.05,GOLD,4)
		for k in 4:b.box(h+Vector3(-.9-.2*k,.3-.3*k,s*(.7+.1*k)),Vector3(.8,.24,.3),JADE,Basis(Vector3.BACK,-.4))
	lamp(b,h+Vector3(3.,.6,0.),.6,PAPER[3])
	c.light(o+Vector3(0.,3.4,4.),Color(1.,.58,.32))

# Işıklı balıklar, tavşan ve ay.
static func beasts(c,q:Rect2,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	b.box(o+Vector3.UP*.2,Vector3(q.size.x-2.,.4,q.size.y-2.),Color("22464e"))
	for i in 4:
		var p=o+Vector3(-7.4+i*4.9,1.7+.7*(i%2),-1.4+2.4*(i%2))
		var t=Basis(Vector3.UP,.5-.4*i)*Basis(Vector3.BACK,.3)
		var col=[PAPER[0],Color("fff0dc"),PAPER[1],Color("ff8a6a")][i]
		var tag=b.tag
		b.tag=Vector2(Kit.LIGHT,.9)
		var z=[[-1.7,.2],[-.9,.6],[.2,.86],[1.1,.66],[1.7,.24]]
		for j in 4:b.rod(p+t.x*z[j][0],p+t.x*z[j+1][0],z[j][1],col if (i+j)%2==0 else Color("fff0dc"),9,z[j+1][1])
		for s in [-1.,1.]:b.tri(p-t.x*1.6,p-t.x*2.9+t.y*s*1.,p-t.x*2.1,PAPER[0])
		b.tri(p+t.y*.8,p-t.x*.8+t.y*1.5,p-t.x*.8+t.y*.6,PAPER[1])
		b.tag=tag
		for s in [-1.,1.]:b.box(p+t*Vector3(1.2,.2,s*.56),Vector3(.24,.24,.1),Kit.DARK,t)
		b.rod(Vector3(p.x,o.y,p.z),p-Vector3.UP*.7,.07,JADE,4)
	for i in 8:
		var p=o+Vector3(-8.4+i*2.4,.45,3.6-1.*(i%2))
		Kit.glow(b,p+Vector3.UP*.2,Vector3(.5,.4,.5),PAPER[(i+k)%6],Basis(Vector3.UP,i),.9)
		b.rod(p-Vector3.UP*.02,p+Vector3.UP*.04,.7,Color("e87ab0"),7)
	c.light(o+Vector3(0.,3.,4.),Color(1.,.66,.42))

static func pond(c,q:Rect2):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var w=q.size.x-2.
	var d=q.size.y-2.
	b.box(o+Vector3.UP*.16,Vector3(w,.32,d),Color("8f8b84"))
	b.box(o+Vector3.UP*.18,Vector3(w-1.,.34,d-1.),Color("1c4650"))
	for i in 10:
		var p=o+Vector3(rng.randf_range(-.42,.42)*w,.38,rng.randf_range(-.38,.38)*d)
		b.rod(p,p+Vector3.UP*.04,rng.randf_range(.5,.9),Color("3f7a4a"),8)
		if i%2==0:
			Kit.glow(b,p+Vector3.UP*.3,Vector3(.5,.5,.5),PAPER[i%6],Basis(Vector3.UP,i),.9)
			for k in 4:b.box(p+Vector3(cos(k*1.57)*.44,.16,sin(k*1.57)*.44),Vector3(.3,.24,.3),Color("f3a0c4"),Basis(Vector3.UP,k*1.57))
	# Kambur köprü.
	var had=null
	for i in 9:
		var u=i/8.
		var p=o+Vector3(-w*.5+w*u,.3+1.3*sin(PI*u),0.)
		if had!=null:
			var z=(p-had).normalized()
			b.box((p+had)*.5,Vector3(had.distance_to(p)+.04,.2,1.8),RED,Basis(z,Vector3.BACK.cross(z),Vector3.BACK))
			for s in [-1.,1.]:b.rod(had+Vector3(0.,.9,s*.9),p+Vector3(0.,.9,s*.9),.07,GOLD,4)
		for s in [-1.,1.]:b.rod(p+Vector3(0.,0.,s*.9),p+Vector3(0.,1.,s*.9),.06,RED,4)
		had=p
	c.light(o+Vector3(0.,2.,2.),Color(1.,.72,.5))

static func drums(c,q:Rect2,room:float):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	b.box(o+Vector3.UP*.5,Vector3(16.,1.,9.),Color("6a3a2a"))
	for z in [-4.5,4.5]:b.box(o+Vector3(0.,1.02,z),Vector3(16.2,.12,.26),GOLD)
	for k in 11:b.box(o+Vector3(-7.4+k*1.48,1.01,0.),Vector3(1.36,.05,8.6),Color("8a5236")*(1. if k%2==0 else .9))
	for x in [-1.,1.]:
		b.rod(o+Vector3(x*7.,1.,-3.6),o+Vector3(x*7.,minf(room,6.4),-3.6),.24,RED,7)
	if room>6.4:roof(b,o+Vector3(0.,6.2,-3.6),1.,1.,TILE[0])
	b.box(o+Vector3(0.,3.6,-3.8),Vector3(13.6,4.,.2),Color("7a1f1a"))
	Kit.glow(b,o+Vector3(0.,3.8,-3.66),Vector3(3.2,3.2,.06),GOLD,Basis(Vector3.BACK,PI*.25),.8)
	for i in 5:
		var p=o+Vector3(-5.4+i*2.7,1.,-.6+1.4*(i%2))
		var r=1.1 if i==2 else .8
		b.box(p+Vector3.UP*.5,Vector3(1.4,1.,.6),Color("5a3a2a"))
		b.rod(p+Vector3(0.,1.+r,-.5),p+Vector3(0.,1.+r,.6),r,RED,12)
		b.rod(p+Vector3(0.,1.+r,.6),p+Vector3(0.,1.+r,.64),r*.92,Color("f0e6d2"),12)
		c.person(p+Vector3(.2,0.,1.6),Basis.IDENTITY)
	for i in 9:c.person(o+Vector3(-6.4+i*1.6,0.,5.6),Basis(Vector3.UP,PI))
	c.light(o+Vector3(0.,4.,2.),Color(1.,.7,.42))

# Yolun yanlarında direkler arasında fener dizileri.
static func strings(c):
	var track=c.track
	var m:float=track.first+10.
	var n=0
	while m<track.last-20.:
		var s=1. if n%2==0 else -1.
		var a=track.place(m,s*(track.wall_at(m)+2.4))
		var e=track.place(m+13.,s*(track.wall_at(m+13.)+2.4))
		m+=17.
		n+=1
		if track.beyond(a)<1.6 or track.beyond(e)<1.6 or track.beyond((a+e)*.5)<1.2 or not c.empty(a,.4) or not c.empty(e,.4):continue
		var u=L.xyz(a)
		var v=L.xyz(e)
		var b=c.at((a+e)*.5)
		for p in [u,v]:b.rod(p,p+Vector3.UP*5.4,.1,Color("5a3a2a"),5)
		var had=u+Vector3.UP*5.2
		for k in 7:
			var f=(k+1)/7.
			var p=u.lerp(v,f)+Vector3.UP*(5.2-1.5*4.*f*(1.-f)*.5)
			b.rod(had,p,.03,Kit.DARK,3,-1.,false)
			if k<6:lamp(b,p-Vector3.UP*.5,.38,PAPER[(k+n)%6])
			had=p
		c.busy.append([a,.6])
		c.busy.append([e,.6])
