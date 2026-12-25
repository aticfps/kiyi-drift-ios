extends RefCounted
# Cadılar gecesi çiftliği: oyulmuş dev balkabakları, çarpık perili köşk, mezarlık, korkuluklar,
# mısır labirenti, saman arabaları, kaynayan kazan, dev örümcek ağları.
const Kit=preload("res://world/kit.gd")
const L=preload("res://world/land.gd")
const Resort=preload("res://race/sites/resort.gd")
const Balloons=preload("res://race/sites/balloons.gd")
const Toybox=preload("res://race/sites/toybox.gd")
const ORANGE:=[Color("e8741e"),Color("d85f18"),Color("f08a2e"),Color("e0a040")]
const FIRE:=Color("ffc040")
const WOOD:=[Color("6a4a34"),Color("7d5a3e"),Color("54392a")]
const GLOOM:=Color("4a4358")
const MOSS:=Color("7ee05a")

static func build(c):
	var rng=c.rng
	var track=c.track
	c.beside([19.,16.],2,2.8,func(q,room,k):
		if room<11. or Resort.rise(q)>3.4:return false
		manor(c,q,minf(room,19.),k)
		return true,.3,61)
	c.beside([13.,12.],5,2.8,func(q,room,k):
		if room<7. or Resort.rise(q)>3.4:return false
		giant(c,q.get_center(),minf(minf(room,11.)*.52,5.),k)
		return true,.1,41)
	c.beside([18.,14.],2,2.6,func(q,room,k):
		if Resort.rise(q)>3.:return false
		graves(c,q,minf(room,6.),k)
		return true,.65,41)
	c.beside([20.,15.],3,2.6,func(q,room,k):
		if room<2.8 or Resort.rise(q)>3.2:return false
		maze(c,q,k)
		return true,.85,41)
	c.beside([14.,11.],3,2.6,func(q,room,k):
		if room<7.6 or Resort.rise(q)>3.4:return false
		barn(c,q,minf(room,10.),k)
		return true,.5,31)
	c.beside([10.,9.],6,2.6,func(q,room,k):
		if room<4.4 or Resort.rise(q)>3.:return false
		if k%3==0:cauldron(c,q)
		elif k%3==1:wagon(c,q,k)
		else:web(c,q,minf(room,8.))
		return true,.2)
	var n=[0]
	c.pack([[13.,10.],[8.,7.]],2.8,2.6,.15,func(q,room):
		if room<2.6 or track.beyond(q.get_center())>27. or n[0]>120 or Resort.rise(q)>4.:return false
		n[0]+=1
		if q.size.x>12.:
			if n[0]%3==0 and room>6.:giant(c,q.get_center(),minf(room*.5,3.8),n[0])
			else:patch(c,q,n[0])
		elif n[0]%4==0 and room>4.:scarecrow(c,q.get_center(),n[0])
		elif n[0]%4==1 and room>4.:web(c,q,minf(room,7.))
		else:patch(c,q,n[0])
		return true)
	c.along_road(17.,1.5,func(p,out,i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,.7):return
		var b=c.at(q)
		b.box(p+Vector3.UP*1.9,Vector3(.26,4.,.26),WOOD[2],Basis(Vector3.BACK,.08*sin(i)))
		b.box(p-out*.6+Vector3.UP*3.7,Vector3(.18,.18,.18)+Vector3(absf(out.x),0.,absf(out.z))*1.5,WOOD[2])
		var e=p-out*1.3+Vector3.UP*2.9
		b.rod(e+Vector3.UP*.5,e+Vector3.UP*.8,.03,Kit.DARK,3)
		pumpkin(b,e,.52,Basis(Vector3.UP.cross(-out),Vector3.UP,-out) if out.z<0. else Basis.IDENTITY,i,true)
		c.light(e,Color(1.,.62,.26))
		c.busy.append([q,.8]))
	c.along_road(8.,2.1,func(p,out,i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,1.2):return
		var b=c.at(q)
		var t=Basis(Vector3.UP.cross(out),Vector3.UP,out)
		match i%5:
			0,3:
				for k in 3:pumpkin(b,p+t*Vector3(k*1.1-1.1,.36-.08*k,.3*(k%2)),.5-.08*k,Basis(Vector3.UP,.3*(k-1)),i+k,k==0)
			1:
				for k in 3:
					var h=p+t*Vector3(k*1.2-1.2 if k<2 else -.6,.45+(.86 if k==2 else 0.),0.)
					b.box(h,Vector3(1.1,.84,.8),Color("d8b05a")*(1.-.05*k),t)
					b.box(h,Vector3(.1,.88,.84),Color("8a6a3a"),t)
				pumpkin(b,p+t*Vector3(1.3,.4,.2),.46,Basis.IDENTITY,i,true)
			2:
				for k in 5:stalk(b,p+t*Vector3(k*.4-.8,0.,.2*(k%2)),2.4+.3*(k%3),k+i)
			_:tomb(b,p,t,i)
		c.busy.append([q,1.4]))
	c.sponsors(140.,1.3)

# Dilimli balkabağı; face doğruysa yüzü oyuktur ve içinden ışık gelir.
static func pumpkin(b,o:Vector3,r:float,t:Basis,k:int,face:bool):
	var col=ORANGE[k%4]
	var rings=[[-.74*r,.3*r],[-.6*r,.8*r],[-.1*r,1.1*r],[.4*r,.94*r],[.66*r,.56*r],[.6*r,.08*r]]
	Balloons.lathe(b,o,rings,16,func(i,_r):return col if i%2==0 else col*.8,t)
	b.rod(o+Vector3.UP*r*.56,o+t*Vector3(.14*r,1.06*r,0.),.13*r,Color("5f7038"),6,.09*r)
	if not face:return
	var g=func(x:float,y:float,w:float,h:float,a:float):
		var z=sqrt(maxf(.05,1.-x*x*.8-y*y*.5))*1.1
		Kit.glow(b,o+t*Vector3(x*r,y*r,z*r),Vector3(w,h,.16)*r,FIRE,t*Basis(Vector3.UP,x*.9)*Basis(Vector3.BACK,a),1.)
	for s in [-1.,1.]:
		g.call(s*.36,.28,.3,.3,.785)
		g.call(s*.36,.14,.36,.1,0.)
	g.call(0.,0.,.14,.16,.785)
	for i in 5:g.call(-.44+i*.22,-.3-.1*(1.-absf(i-2)*.5)+(.07 if i%2==0 else -.03),.24,.16,0.)

static func giant(c,p:Vector2,r:float,k:int):
	var b=c.at(p)
	var o=L.xyz(p)
	pumpkin(b,o+Vector3.UP*r*.7,r,Basis(Vector3.UP,.16*sin(k)),k,true)
	# Sarmaşık ve yanında küçükler.
	var had=o+Vector3(-r*.9,.3,r*.3)
	for i in 8:
		var q=p+Vector2(-r*.9-i*.5,r*.3+sin(i*1.1+k)*.8)
		var e=L.xyz(q,.2)
		b.rod(had,e,.12,Color("5f7038"),5,-1.,false)
		b.box(e+Vector3.UP*.2,Vector3(.8,.08,.6),Color("6f8a3e"),Basis(Vector3(.3,1.,.1).normalized(),i))
		had=e
	for i in 3:
		var q=p+Vector2(r*1.2+.5*i,r*.5+.7*(i%2))
		pumpkin(b,L.xyz(q,.4),.5,Basis.IDENTITY,k+i,i==0)
	c.light(o+Vector3(0.,r*.7,r+1.8),Color(1.,.6,.22)*1.2)

static func patch(c,q:Rect2,k:int):
	var rng=c.rng
	var b=c.at(q.get_center())
	for i in int(q.size.x*q.size.y*.14):
		var p=q.position+q.size*Vector2(rng.randf_range(.08,.92),rng.randf_range(.08,.92))
		var r=rng.randf_range(.36,.95)
		pumpkin(b,L.xyz(p,r*.68),r,Basis(Vector3.UP,rng.randf_range(-.6,.6)),i+k,i%4==0)
		for e in 2:b.box(L.xyz(p+Vector2(cos(e*3.+i),sin(e*3.+i))*r*1.3,.16),Vector3(.8,.08,.6),Color("6f8a3e")*rng.randf_range(.8,1.1),Basis(Vector3(.2,1.,.3).normalized(),i+e))
	var m=q.get_center()
	c.light(L.xyz(m,1.6),Color(1.,.6,.24)*.8)

static func scarecrow(c,p:Vector2,k:int):
	var b=c.at(p)
	var o=L.xyz(p)
	b.rod(o,o+Vector3.UP*3.6,.1,WOOD[1],5)
	b.rod(o+Vector3(-1.5,2.6,0.),o+Vector3(1.5,2.6,0.),.09,WOOD[1],5)
	var coat=[Color("7a3a34"),Color("3f5a4a"),Color("4a4a78")][k%3]
	b.box(o+Vector3(0.,2.1,0.),Vector3(1.1,1.5,.5),coat)
	b.box(o+Vector3(.2,1.8,.28),Vector3(.4,.4,.06),Color("d8b05a"),Basis(Vector3.BACK,.2))
	for s in [-1.,1.]:
		b.rod(o+Vector3(s*.5,2.6,0.),o+Vector3(s*1.4,2.5,0.),.24,coat*1.1,6)
		for e in 3:b.rod(o+Vector3(s*1.4,2.5,0.),o+Vector3(s*(1.9-.1*e),2.7-.24*e,.2*(e-1)),.04,Color("e0bc62"),3)
		b.rod(o+Vector3(s*.26,1.4,0.),o+Vector3(s*.34,.5,.1),.22,Color("4a4038"),6)
	pumpkin(b,o+Vector3.UP*3.5,.5,Basis(Vector3.UP,.3*sin(k)),k,true)
	b.rod(o+Vector3.UP*3.86,o+Vector3.UP*3.94,.8,Kit.DARK,9)
	b.rod(o+Vector3.UP*3.94,o+Vector3(.2,4.9,0.),.42,Kit.DARK,8,.06)
	for i in 2:crow(b,o+Vector3(-1.1+i*2.4,2.9-.1*i,0.),1. if i==0 else -1.)
	c.light(o+Vector3(0.,3.2,1.6),Color(1.,.6,.24)*.8)

static func crow(b,p:Vector3,way:float):
	b.box(p+Vector3.UP*.1,Vector3(.5,.3,.24),Color("1c1c24"),Basis(Vector3.BACK,way*.4))
	b.box(p+Vector3(way*.26,.34,0.),Vector3(.24,.24,.2),Color("1c1c24"))
	b.box(p+Vector3(way*.46,.32,0.),Vector3(.2,.08,.08),Color("c89a3a"))

static func stalk(b,p:Vector3,h:float,k:int):
	var col=[Color("b89a4a"),Color("a08a3e"),Color("c8a85a")][k%3]
	b.rod(p,p+Vector3(.06*sin(k),h,.05*cos(k)),.07,col*.9,4,.04)
	for i in 4:
		var a=i*2.2+k
		var d=Vector3(cos(a),0.,sin(a))
		var m=p+Vector3.UP*h*(.3+.17*i)
		b.tri(m,m+d*.9+Vector3(0.,.2,0.)+d.cross(Vector3.UP)*.16,m+d*.9+Vector3(0.,.0,0.)-d.cross(Vector3.UP)*.16,col)
		b.tri(m,m+d*.9+Vector3(0.,.0,0.)-d.cross(Vector3.UP)*.16,m+d*.9+Vector3(0.,.2,0.)+d.cross(Vector3.UP)*.16,col*.9)

# Mısır labirenti: aralarında yollar, ağzında kapı.
static func maze(c,q:Rect2,k:int):
	var b=c.at(q.get_center())
	var nx=int(q.size.x/1.1)
	var nz=int(q.size.y/1.5)
	for j in nz:
		for i in nx:
			var hall=(j%3==1 and (i+j*2+k)%9!=0) or (i%6==3 and (j+i+k)%4!=0)
			if hall:continue
			var p=q.position+Vector2((i+.5)*q.size.x/nx,(j+.5)*q.size.y/nz)
			stalk(b,L.xyz(p),2.1+.3*((i*3+j)%3),i+j)
	var f=L.xyz(Vector2(q.get_center().x,q.end.y+.2))
	for s in [-1.8,1.8]:b.box(f+Vector3(s,1.7,0.),Vector3(.3,3.4,.3),WOOD[0])
	b.box(f+Vector3(0.,3.5,0.),Vector3(5.,.9,.2),WOOD[1])
	Kit.words(b,"MAZE",f+Vector3(0.,3.5,.14),.6,Color("ffb04a"),Basis.IDENTITY,.8)
	for s in [-2.4,2.4]:pumpkin(b,f+Vector3(s,.4,.3),.5,Basis.IDENTITY,k,true)
	c.light(f+Vector3(0.,2.4,1.4),Color(1.,.62,.26))

static func tomb(b,p:Vector3,t:Basis,k:int):
	var col=Color("8b8a92")*(.9+.06*(k%4))
	var lean=t*Basis(Vector3.BACK,.12*sin(k*2.))
	match k%3:
		0:
			b.box(p+Vector3.UP*.6,Vector3(1.,1.2,.26),col,lean)
			b.rod(p+Vector3.UP*1.2-t.z*.13,p+Vector3.UP*1.2+t.z*.13,.5,col,10)
		1:
			b.box(p+Vector3.UP*.9,Vector3(.3,1.8,.24),col,lean)
			b.box(p+Vector3.UP*1.3,Vector3(1.,.3,.24),col,lean)
		_:
			b.box(p+Vector3.UP*.2,Vector3(1.2,.4,.8),col*.9,t)
			b.box(p+Vector3.UP*1.1,Vector3(.7,1.6,.5),col,lean)
			b.rod(p+Vector3.UP*1.9,p+Vector3.UP*2.5,.44,col,4,.03)
	b.box(p+Vector3.UP*.1,Vector3(1.2,.2,2.),Color("4a4030"),t)

static func graves(c,q:Rect2,high:float,k:int):
	var rng=c.rng
	var p=q.get_center()
	var b=c.at(p)
	for j in 3:
		for i in 6:
			if rng.randf()<.16:continue
			var g=q.position+Vector2(2.+i*(q.size.x-4.)/5.,3.+j*(q.size.y-5.)/2.)
			tomb(b,L.xyz(g),Basis(Vector3.UP,rng.randf_range(-.2,.2)),rng.randi()%30)
	# Demir çit.
	var n=int(q.size.x/1.1)
	for z in [q.position.y+.6,q.end.y-.4]:
		for i in n+1:
			var x=q.position.x+q.size.x*i/n
			if z>p.y and absf(x-p.x)<1.6:continue
			var o=L.xyz(Vector2(x,z))
			b.box(o+Vector3.UP*.7,Vector3(.09,1.4,.09),Color("23232b"))
			b.rod(o+Vector3.UP*1.4,o+Vector3.UP*1.7,.1,Color("23232b"),4,.01)
			if i<n and not(z>p.y and absf(x+.6-p.x)<1.9):
				var e=L.xyz(Vector2(q.position.x+q.size.x*(i+1)/n,z))
				for y in [.5,1.2]:b.rod(o+Vector3.UP*y,e+Vector3.UP*y,.05,Color("23232b"),4,-1.,false)
	# Kemer kapı, uçuşan hayalet.
	var f=L.xyz(Vector2(p.x,q.end.y-.4))
	for s in [-1.7,1.7]:
		b.box(f+Vector3(s,1.3,0.),Vector3(.8,2.6,.8),Color("6f6c78"))
		Kit.glow(b,f+Vector3(s,2.9,0.),Vector3(.4,.6,.4),MOSS,Basis(Vector3.UP,.6),1.)
	c.light(f+Vector3(0.,2.6,1.6),Color(.5,1.,.4))
	if high>3.6:
		for i in 2:
			var g=q.position+q.size*Vector2(.3+.4*i,.45)
			var node=Node3D.new()
			node.position=L.xyz(g,1.9)
			c.add_child(node)
			var w=c.batch()
			var had=w.tag
			w.tag=Vector2(Kit.LIGHT,.8)
			Balloons.lathe(w,Vector3.ZERO,[[-.9,.62],[-.2,.56],[.5,.5],[.9,.3],[1.,.04]],9,func(e,_r):return Color("dfe8f4")*(1. if e%2==0 else .9))
			for s in [-1.,1.]:w.box(Vector3(s*.2,.5,.46),Vector3(.18,.28,.1),Color("16161e"))
			w.tag=had
			w.put(node,c.objects,false)
			c.waves.append([node,i*2.4,.14,node.position.y])

# Perili köşk: çarpık kuleler, sivri damlar, turuncu pencereler.
static func manor(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var s=minf(high/17.,1.1)
	var wall=[Color("5c5468"),Color("54606a")][k%2]
	var roof=Color("332e40")
	b.box(o+Vector3.UP*.3,Vector3(15.,.6,10.)*s,Color("5a564e"))
	var house=func(at:Vector3,size:Vector3,rise:float,lean:float):
		var t=Basis(Vector3.BACK,lean)
		var m=o+at*s
		b.box(m+t*Vector3(0.,size.y*.5*s,0.),size*s,wall,t)
		for y in int(size.y/.8):b.box(m+t*Vector3(0.,(.4+y*.8)*s,size.z*.5*s+.02),Vector3(size.x*s,.06,.04),wall*.84,t)
		var top=m+t*Vector3(0.,size.y*s,0.)
		var hx=(size.x*.5+.5)*s
		var hz=(size.z*.5+.5)*s
		var peak=top+t*Vector3(0.,rise*s,0.)
		var e=[top+t*Vector3(-hx,0.,hz),top+t*Vector3(hx,0.,hz),top+t*Vector3(hx,0.,-hz),top+t*Vector3(-hx,0.,-hz)]
		for i in 4:b.tri(e[i],e[(i+1)%4],peak,roof*[1.24,1.,.9,1.1][i])
		b.rod(peak-Vector3.UP*.3,peak+Vector3.UP*1.1*s,.06,Kit.DARK,4)
		for y in int((size.y-1.)/3.):
			for x in ([0.] if size.x<4. else [-.28,.28]):
				var w=m+t*Vector3(x*size.x*s,(2.2+y*3.)*s,size.z*.5*s+.05)
				b.box(w,Vector3(1.4,2.,.08)*s,Color("26222e"),t)
				Kit.glow(b,w+Vector3(0.,0.,.05),Vector3(1.,1.6,.06)*s,Color("ff9a3a") if (y+int(x*4.))%2==0 else MOSS,t,.9)
				b.box(w+Vector3(0.,0.,.1),Vector3(.1,1.6,.05)*s,Color("26222e"),t)
	house.call(Vector3(0.,.5,-1.),Vector3(8.,6.6,6.),3.8,0.)
	house.call(Vector3(-4.8,.5,.4),Vector3(3.6,9.4,3.6),5.,.05)
	house.call(Vector3(4.4,.5,0.),Vector3(3.4,7.4,3.4),4.2,-.06)
	house.call(Vector3(1.,6.6,-1.),Vector3(2.8,4.6,2.8),3.8,-.04)
	# Kapı, veranda, basamaklar.
	b.box(o+Vector3(.4,1.6,2.1)*s,Vector3(1.6,2.8,.1)*s,Color("2a1d1a"))
	b.box(o+Vector3(.4,3.4,3.2)*s,Vector3(5.6,.3,2.6)*s,roof,Basis(Vector3.RIGHT,.16))
	for e in [-1.,1.]:b.box(o+Vector3(.4+e*2.4,1.9,4.2)*s,Vector3(.24,3.,.24)*s,wall*1.2)
	for i in 3:b.box(o+Vector3(.4,.5-.16*i,5.+.4*i)*s,Vector3(3.2,.2,.5)*s,Color("6a665c"))
	for e in [-1.,1.]:pumpkin(b,o+Vector3(.4+e*2.2,.7,5.6)*s,.6*s,Basis.IDENTITY,k+int(e),true)
	b.box(o+Vector3(2.6,10.4,-2.6)*s,Vector3(1.,3.4,1.)*s,Color("6a4a44"))
	c.vents.append([o+Vector3(2.6,12.4,-2.6)*s,.5])
	c.light(o+Vector3(0.,3.,8.)*s,Color(1.,.58,.24)*1.2)
	c.light(o+Vector3(-5.,6.,4.)*s,Color(.5,1.,.4)*.7)

static func barn(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var w=q.size.x-3.
	var d=q.size.y-4.
	var h=high*.5
	var red=[Color("7e2f28"),Color("6a4a34"),Color("8a3a2a")][k%3]
	b.box(o+Vector3(0.,h*.5,-1.),Vector3(w,h,d),red)
	for i in int(w/.9):b.box(o+Vector3(-w*.5+.45+i*.9,h*.5,d*.5-.98),Vector3(.06,h,.05),red*.8)
	# Kırık çatı: iki eğimli dam.
	var z0=o.z-1.-d*.5-.5
	var z1=o.z-1.+d*.5+.5
	var prof=[Vector2(-w*.5-.5,h),Vector2(-w*.34,h+high*.24),Vector2(0.,h+high*.4),Vector2(w*.34,h+high*.24),Vector2(w*.5+.5,h)]
	for i in 4:
		var u=prof[i]
		var v=prof[i+1]
		b.quad(Vector3(o.x+u.x,o.y+u.y,z1),Vector3(o.x+v.x,o.y+v.y,z1),Vector3(o.x+v.x,o.y+v.y,z0),Vector3(o.x+u.x,o.y+u.y,z0),Color("4a4048")*[1.2,1.3,1.,.86][i])
		b.quad(Vector3(o.x+u.x,o.y+h,z1-.5),Vector3(o.x+v.x,o.y+h,z1-.5),Vector3(o.x+v.x,o.y+v.y,z1-.5),Vector3(o.x+u.x,o.y+u.y,z1-.5),red*1.06)
	var f=o+Vector3(0.,0.,d*.5-.94)
	for s in [-1.,1.]:
		b.box(f+Vector3(s*1.2,1.7,.06),Vector3(2.2,3.2,.1),red*1.24)
		b.box(f+Vector3(s*1.2,1.7,.12),Vector3(.2,3.6,.06),Color("d8ccb4"),Basis(Vector3.BACK,s*.58))
	Kit.glow(b,f+Vector3(0.,h+high*.16,.1),Vector3(1.4,1.2,.08),FIRE,Basis.IDENTITY,.9)
	for i in 5:pumpkin(b,f+Vector3(-w*.42+i*.9 if i<3 else w*.3+(i-3)*.9,.4,1.2+.4*(i%2)),.46,Basis.IDENTITY,k+i,i%2==0)
	wheel(b,f+Vector3(w*.42,1.,.5),1.)
	c.light(f+Vector3(0.,3.,2.6),Color(1.,.64,.3))

static func wheel(b,p:Vector3,r:float):
	for i in 12:
		var a=TAU*i/12.
		b.box(p+Vector3(cos(a),sin(a),0.)*r,Vector3(.2,.56*r,.16),WOOD[1],Basis(Vector3.BACK,a))
		if i%2==0:b.rod(p,p+Vector3(cos(a),sin(a),0.)*r,.05,WOOD[0],4)
	b.rod(p-Vector3(0.,0.,.16),p+Vector3(0.,0.,.2),.2,Kit.DARK,8)

# Kabak yüklü araba.
static func wagon(c,q:Rect2,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	b.box(o+Vector3.UP*1.3,Vector3(5.,.24,2.6),WOOD[1])
	for z in [-1.3,1.3]:
		b.box(o+Vector3(0.,1.8,z),Vector3(5.2,.7,.14),WOOD[0])
		for x in [-1.7,1.7]:wheel(b,o+Vector3(x,.9,z+.2*signf(z)),.9)
	for i in 11:pumpkin(b,o+Vector3(-1.9+(i%5)*.95,1.9+(.6 if i>8 else 0.),-.6+int(i/5.)*.7),.56,Basis(Vector3.UP,sin(i)*.4),i+k,i%3==0)
	b.rod(o+Vector3(2.5,1.2,0.),o+Vector3(4.2,.3,0.),.1,WOOD[2],5)
	c.light(o+Vector3(0.,2.6,2.4),Color(1.,.6,.26))

static func cauldron(c,q:Rect2):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	for i in 5:b.rod(o+Vector3(cos(i*1.26)*1.6,.1,sin(i*1.26)*1.6),o+Vector3(0.,.6,0.),.2,WOOD[i%3],5)
	for i in 3:Kit.glow(b,o+Vector3(-.5+i*.5,.5,.4),Vector3(.4,.8,.4),Color("ff8a2e"),Basis(Vector3.UP,i),1.)
	Balloons.lathe(b,o+Vector3.UP*2.1,[[-1.2,.5],[-.8,1.3],[0.,1.7],[.7,1.4],[.9,1.6],[1.,1.3]],14,func(i,_r):return Color("2a2a32")*(1. if i%2==0 else 1.2))
	var had=b.tag
	b.tag=Vector2(Kit.LIGHT,1.)
	b.rod(o+Vector3.UP*2.9,o+Vector3.UP*3.,1.3,MOSS,14)
	b.tag=had
	for i in 5:Kit.glow(b,o+Vector3(cos(i*1.9)*.7,3.1+.16*(i%3),sin(i*1.9)*.7),Vector3.ONE*(.24+.1*(i%2)),MOSS.lerp(Color.WHITE,.3),Basis(Vector3.UP,i),1.)
	c.vents.append([o+Vector3.UP*3.4,.7])
	c.light(o+Vector3(0.,3.4,1.6),Color(.5,1.,.36)*1.2)
	# Cadı: pelerin ve sivri şapka.
	for s in [-1.,1.]:
		var p=o+Vector3(s*2.8,0.,.2)
		b.rod(p,p+Vector3.UP*1.5,.6,[GLOOM,Color("3a4a40")][0 if s<0. else 1],8,.26)
		b.rod(p+Vector3.UP*1.5,p+Vector3.UP*1.9,.24,Color("9ac07a"),7)
		b.rod(p+Vector3.UP*1.9,p+Vector3.UP*1.96,.62,Color("22202a"),9)
		b.rod(p+Vector3.UP*1.96,p+Vector3(.16,2.9,0.),.34,Color("22202a"),7,.04)
	b.rod(o+Vector3(-2.4,.2,1.4),o+Vector3(-3.6,1.9,.8),.06,WOOD[1],5)

# İki kuru ağaç arasında dev ağ, ortasında örümcek.
static func web(c,q:Rect2,high:float):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var w=q.size.x*.5-1.
	var h=high-1.4
	for s in [-1.,1.]:
		var had=o+Vector3(s*w,-.3,0.)
		for i in 5:
			var p=o+Vector3(s*(w-.3*sin(i*1.4)),h*(i+1)/5.,.2*cos(i))
			b.rod(had,p,.34-.05*i,Color("4a4038"),6,.29-.05*i)
			if i>1:b.rod(p,p+Vector3(s*(1.1-.1*i),1.,.4*cos(i*2.)),.12,Color("4a4038"),4,.03)
			had=p
	var m=o+Vector3(0.,h*.56,0.)
	var r=minf(w-.4,h*.5)
	for i in 10:
		var a=TAU*i/10.
		var e=TAU*(i+1)/10.
		b.rod(m,m+Vector3(cos(a),sin(a),0.)*r,.035,Color("e4e4ee"),3,-1.,false)
		for k in 4:b.rod(m+Vector3(cos(a),sin(a),0.)*r*(k+1)*.24,m+Vector3(cos(e),sin(e),0.)*r*(k+1)*.24,.03,Color("e4e4ee"),3,-1.,false)
	Toybox.ball(b,m+Vector3(.4,-.2,.3),.62,Color("2a2430"),Color("8a3ac0"))
	Toybox.ball(b,m+Vector3(.4,.5,.4),.36,Color("2a2430"),Color("2a2430"))
	for s in [-1.,1.]:
		Kit.glow(b,m+Vector3(.4+s*.14,.56,.76),Vector3(.12,.12,.06),Color("ff4a3a"),Basis.IDENTITY,1.)
		for i in 4:
			var p=m+Vector3(.4+s*1.3,.7-.5*i,.6)
			b.rod(m+Vector3(.4+s*.4,-.1,.4),p,.06,Color("2a2430"),4)
			b.rod(p,p+Vector3(s*.5,-.6,-.4),.05,Color("2a2430"),4)
