extends RefCounted
# Fener burnu: kuşaklı ve sarmal boyalı deniz fenerleri, dönen merceği, karaya vurmuş batık,
# foklu kayalar, sis düdüğü, şamandıra parkı, balina kemiği kemer, bekçi evleri.
const Kit=preload("res://world/kit.gd")
const L=preload("res://world/land.gd")
const Balloons=preload("res://race/sites/balloons.gd")
const Resort=preload("res://race/sites/resort.gd")
const WHITE:=Color("f0ece0")
const COATS:=[Color("c23a30"),Color("23406a"),Color("22262c"),Color("d8962e"),Color("2f7a68")]
const STONE:=Color("8f8d88")
const WOOD:=Color("7a5c42")
const LAMP:=Color("fff0b0")

static func build(c):
	var track=c.track
	var dry=func(q)->bool:return track.shore(q.get_center())>17.
	shore(c)
	c.beside([15.,13.],5,2.6,func(q,room,k):
		if room<11. or not dry.call(q):return false
		tower(c,q,minf(room,24.),k)
		return true,.12,61)
	c.beside([23.,12.],2,2.6,func(q,room,k):
		if room<6. or not dry.call(q):return false
		wreck(c,q,minf(room,10.),k)
		return true,.45,61)
	c.beside([14.,11.],5,2.6,func(q,room,k):
		if room<5.6 or not dry.call(q):return false
		cottage(c,q,minf(room,8.),k)
		return true,.3,31)
	c.beside([13.,10.],3,2.6,func(q,room,k):
		if room<5. or not dry.call(q):return false
		horn(c,q,minf(room,8.),k)
		return true,.7,41)
	c.beside([14.,9.],4,2.6,func(q,room,k):
		if room<5. or not dry.call(q):return false
		buoys(c,q,minf(room,7.),k)
		return true,.9,31)
	c.beside([11.,6.],3,2.6,func(q,room,_k):
		if room<6. or not dry.call(q):return false
		whale(c,q,minf(room,7.4))
		return true,.55,31)
	var n=[0]
	c.pack([[15.,13.],[12.,9.],[8.,7.]],2.6,3.,.055,func(q,room):
		if room<3. or not dry.call(q) or track.beyond(q.get_center())>30. or n[0]>120:return false
		n[0]+=1
		var k=n[0]
		if q.size.x>14.:
			if room>12.:tower(c,q,minf(room,20.),k)
			else:return false
		elif q.size.x>10.:
			if room>5.6 and k%2==0:cottage(c,q,minf(room,8.),k)
			elif room>5.:buoys(c,q,minf(room,6.6),k)
			else:return false
		elif k%3==0:boat(c,q,k)
		elif k%3==1 and room>5.:mast(c,q,minf(room,8.),k)
		else:rocks(c,q,k)
		return true)
	c.along_road(24.,1.3,func(p,out,i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,.6):return
		# Küçük fener direkleri.
		var b=c.at(q)
		for k in 3:b.rod(p+Vector3.UP*k*.9,p+Vector3.UP*(k+1)*.9,.46-.07*k,COATS[i%2] if k%2==0 else WHITE,8,.39-.07*k)
		b.rod(p+Vector3.UP*2.7,p+Vector3.UP*2.8,.46,Kit.DARK,8)
		Kit.glow(b,p+Vector3.UP*3.05,Vector3(.4,.5,.4),LAMP,Basis.IDENTITY,.8)
		b.rod(p+Vector3.UP*3.3,p+Vector3.UP*3.7,.4,COATS[i%2],8,.04)
		c.light(p-out*.8+Vector3.UP*3.2,Color(1.,.9,.62))
		c.busy.append([q,.8]))
	c.along_road(9.,2.,func(p,out,i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,1.1):return
		var b=c.at(q)
		var t=Basis(Vector3.UP.cross(out),Vector3.UP,out)
		match i%5:
			0:anchor(b,p,t)
			1:
				for k in 2:c.person(p+t*Vector3(k-.5,0.,.2),Basis(t.x,Vector3.UP,-out))
			2:
				for k in 3:
					b.rod(p+t*Vector3(k*1.-1.,0.,.2*(k%2)),p+t*Vector3(k*1.-1.,1.,.2*(k%2)),.4,WOOD*(1.+.08*k),9)
					b.rod(p+t*Vector3(k*1.-1.,.45,.2*(k%2)),p+t*Vector3(k*1.-1.,.56,.2*(k%2)),.43,Kit.DARK,9,-1.,false)
			3:
				# Can simitli pano.
				for s in [-.8,.8]:b.rod(p+t.x*s,p+t.x*s+Vector3.UP*2.2,.08,WOOD,5)
				var f=Basis(Vector3.UP.cross(-out),Vector3.UP,-out)
				b.box(p+Vector3.UP*1.6,Vector3(2.,1.2,.1),Color("23406a"),f)
				for k in 10:
					var a=TAU*k/10.
					b.box(p+Vector3.UP*1.6+f*Vector3(cos(a)*.42,sin(a)*.42,.1),Vector3(.18,.3,.14),COATS[0] if k%5<2 else WHITE,f*Basis(Vector3.BACK,a))
			_:
				for k in 4:b.box(p+t*Vector3(k*.8-1.2,.3+.08*(k%3),.2*(k%2)),Vector3(1.,.8+.2*(k%2),.9),STONE*(.86+.08*k),Basis(Vector3.UP,k*1.1+i))
		c.busy.append([q,1.4]))
	c.sponsors(130.,1.4)

static func anchor(b,p:Vector3,t:Basis):
	var u=t*Basis(Vector3.BACK,.35)
	var m=p+Vector3.UP*1.4
	b.rod(m-u.y*1.2,m+u.y*1.3,.13,Kit.DARK,6)
	b.rod(m+u.y*.9-u.z*.8,m+u.y*.9+u.z*.8,.1,Kit.DARK,5)
	for s in [-1.,1.]:
		b.rod(m-u.y*1.2,m-u.y*.6+u.x*s*.9,.12,Kit.DARK,5)
		b.rod(m-u.y*.6+u.x*s*.9,m-u.y*.2+u.x*s*.8,.26,Kit.DARK,4,.03)
	b.rod(m+u.y*1.3,m+u.y*1.6,.24,Kit.DARK,7)

# Fener: kule, galeri, camlı mercek odası, yavaşça dönen iki ışık.
static func tower(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=c.pad(q)-Vector3.UP*.2
	var h=high-4.4
	var r=clampf(h*.16,1.7,2.7)
	var col=COATS[k%5]
	var at=o+Vector3(-q.size.x*.16,0.,-.8)
	b.box(o-Vector3.UP*.9,Vector3(q.size.x-1.4,2.2,q.size.y-1.6),STONE)
	for i in 10:b.box(o+Vector3(-q.size.x*.5+1.3+i*(q.size.x-2.6)/9.,.4,q.size.y*.5-1.),Vector3(.9,.7,.4),WHITE*(1. if i%2==0 else .92))
	b.rod(at,at+Vector3.UP*.9,r*1.3,STONE*1.1,12,r*1.2)
	var rows=maxi(6,int(h/1.6))
	var sides=12 if k%3!=2 else 6
	for i in rows:
		var u=i/float(rows)
		var v=(i+1)/float(rows)
		var a=at+Vector3.UP*(.9+(h-.9)*u)
		var e=at+Vector3.UP*(.9+(h-.9)*v)
		var ra=r*(1.1-.42*u)
		var re=r*(1.1-.42*v)
		match k%3:
			0,2:b.rod(a,e,ra,col if int(i*5./rows)%2==0 else WHITE,sides,re,false)
			_:
				# Sarmal şerit.
				for j in sides:
					var x=TAU*j/sides
					var y=TAU*(j+1)/sides
					b.quad(e+Vector3(cos(x),0.,sin(x))*re,e+Vector3(cos(y),0.,sin(y))*re,a+Vector3(cos(y),0.,sin(y))*ra,a+Vector3(cos(x),0.,sin(x))*ra,col if (j+i*2)%sides<int(sides*.5) else WHITE)
		if i%3==1:
			b.box(a+Vector3(0.,.5,ra+.0),Vector3(.6,.9,.3),Kit.DARK)
			Kit.glow(b,a+Vector3(0.,.5,ra+.17),Vector3(.4,.7,.05),Color("ffd68a"),Basis.IDENTITY,.4)
	b.box(at+Vector3(0.,1.5,r*1.16),Vector3(1.1,2.2,.4),COATS[(k+1)%5])
	var top=at+Vector3.UP*h
	b.rod(top,top+Vector3.UP*.3,r*1.12,Kit.DARK,12)
	for i in 12:
		var a=TAU*i/12.
		var e=TAU*(i+1)/12.
		var p=top+Vector3(cos(a),0.,sin(a))*r*1.06
		b.rod(p+Vector3.UP*.3,p+Vector3.UP*1.1,.05,WHITE,4)
		b.rod(p+Vector3.UP*1.1,top+Vector3(cos(e),0.,sin(e))*r*1.06+Vector3.UP*1.1,.05,WHITE,4,-1.,false)
	Kit.glow(b,top+Vector3.UP*1.3,Vector3(r*.8,1.6,r*.8),LAMP,Basis(Vector3.UP,.4),.9)
	for i in 6:
		var a=TAU*i/6.
		b.rod(top+Vector3(cos(a)*r*.62,.3,sin(a)*r*.62),top+Vector3(cos(a)*r*.62,2.4,sin(a)*r*.62),.07,Kit.DARK,4)
	b.rod(top+Vector3.UP*2.4,top+Vector3.UP*3.6,r*.86,col,12,.2)
	b.rod(top+Vector3.UP*3.6,top+Vector3.UP*4.3,.09,Color("e2b448"),5)
	var node=Node3D.new()
	node.position=top+Vector3.UP*1.4
	node.basis=Basis(Vector3.RIGHT,-PI*.5)
	c.add_child(node)
	var g=c.batch()
	var had=g.tag
	g.tag=Vector2(Kit.LIGHT,1.)
	for s in [-1.,1.]:
		var z=r*.7
		for d in [.34,-.34]:g.tri(Vector3(s*z,-.3,0.),Vector3(s*(z+3.4),-.9 if d>0. else .9,0.),Vector3(s*z,.3,0.),LAMP) if s*d>0. else g.tri(Vector3(s*z,.3,0.),Vector3(s*(z+3.4),.9 if d>0. else -.9,0.),Vector3(s*z,-.3,0.),LAMP)
		g.box(Vector3(s*z*1.02,0.,0.),Vector3(.3,.9,1.1),LAMP)
		g.box(Vector3(s*(z+1.5),0.,0.),Vector3(2.8,.5,.16),LAMP)
	g.tag=had
	g.put(node,c.objects,false)
	c.spinners.append([node,.8+.2*(k%3)])
	# Bekçi kulübesi.
	Kit.hut(b,o+Vector3(q.size.x*.24,.1,.4),Basis.IDENTITY,Vector3(4.6,2.3,4.),WHITE,col,c.rng)
	c.light(top+Vector3(0.,1.4,r+1.),Color(1.3,1.2,.8))
	c.light(o+Vector3(2.,2.4,q.size.y*.5),Color(1.,.84,.56)*.8)

static func cottage(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=c.pad(q)-Vector3.UP*.2
	var col=[WHITE,Color("d8cfb8"),Color("c8d4d4")][k%3]
	b.box(o-Vector3.UP*.8,Vector3(q.size.x-1.,2.,q.size.y-1.),STONE)
	var s=Vector3(8.4,minf(high*.44,3.2),5.)
	Kit.hut(b,o+Vector3(-1.,.2,-1.4),Basis.IDENTITY,s,col,COATS[k%5]*.9,c.rng)
	for x in [-3.6,1.6]:
		b.box(o+Vector3(-1.+x*.8,s.y*1.04+.6,1.1),Vector3(1.3,1.1,1.),col)
		Kit.glow(b,o+Vector3(-1.+x*.8,s.y*1.04+.6,1.62),Vector3(.9,.7,.05),Color("ffd68a"),Basis.IDENTITY,.4)
		b.box(o+Vector3(-1.+x*.8,s.y*1.04+1.26,1.),Vector3(1.6,.18,1.5),COATS[k%5],Basis(Vector3.RIGHT,.2))
	# Çit, çamaşır ipi, ağ askısı.
	for i in 11:
		var x=-q.size.x*.5+.9+i*(q.size.x-1.8)/10.
		if i==5:continue
		b.box(o+Vector3(x,.6,q.size.y*.5-.9),Vector3(.3,1.1,.1),WHITE)
	for s2 in [-1.,1.]:b.box(o+Vector3(s2*q.size.x*.25,.7,q.size.y*.5-.94),Vector3(q.size.x*.38,.12,.08),WHITE*.94)
	var a=o+Vector3(4.4,1.8,-.6)
	for e in [0.,2.6]:b.rod(a+Vector3(e*.0,-1.8,e),a+Vector3(0.,0.,e),.06,WOOD,4)
	for i in 4:b.box(a+Vector3(0.,-.5,.4+i*.6),Vector3(.05,.9,.5),[COATS[1],WHITE,COATS[3],COATS[0]][i])
	c.person(o+Vector3(2.6,.2,2.4),Basis.IDENTITY)
	c.vents.append([o+Vector3(-3.4,s.y+3.,-2.),.24])
	c.light(o+Vector3(0.,2.4,3.6),Color(1.,.82,.54))

# Karaya oturmuş paslı şilep: kırık gövde, açıkta kaburgalar, eğik baca.
static func wreck(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=c.pad(q)-Vector3.UP*.5
	var s=minf(high/8.,1.1)
	var way=1. if k%2==0 else -1.
	var rust=[Color("8a4a30"),Color("70402c"),Color("9c5a38")]
	var t=Basis(Vector3.BACK,.09*way)*Basis(Vector3.RIGHT,.2)
	var at=func(x:float,y:float,z:float)->Vector3:return o+t*Vector3(x*way,y,z)*s
	# Kesitler: burun sivri, ortası kırık.
	var w=[.2,1.4,2.3,2.7,2.8,2.8]
	for i in 5:
		var x0=10.-i*2.6
		var x1=x0-2.6
		for z in [-1.,1.]:
			for r in 2:
				var y0=r*1.7
				var y1=y0+1.7
				var f=[.62+.2*r,.62+.2*(r+1)]
				if i==4 and r==1:continue
				var a=at.call(x0,y0,z*w[i]*f[0])
				var e=at.call(x1,y0,z*w[i+1]*f[0])
				var u=at.call(x1,y1,z*w[i+1]*f[1])
				var v=at.call(x0,y1+(.5 if i==0 else 0.),z*w[i]*f[1])
				var col=(rust[(i+r)%3] if r==0 else COATS[(k+1)%3].lerp(rust[i%3],.45))
				if (z>0.)==(way>0.):b.quad(v,a,e,u,col)
				else:b.quad(u,e,a,v,col)
				if (z>0.)==(way>0.):b.quad(u,e,a,v,col*.6)
				else:b.quad(v,a,e,u,col*.6)
		if i<4:b.box(at.call((x0+x1)*.5,3.1,0.),Vector3(2.7,.16,w[i]*1.7)*s,WOOD*.9,t)
	# Açıkta kalan kaburgalar.
	for i in 5:
		for z in [-1.,1.]:
			var x=-4.2-i*1.5
			b.rod(at.call(x,0.,z*.6),at.call(x,1.2,z*2.),.2*s,rust[i%3],5)
			b.rod(at.call(x,1.2,z*2.),at.call(x,2.9-.3*(i%3),z*2.4),.17*s,rust[(i+1)%3],5)
	b.rod(at.call(-3.,.1,0.),at.call(-11.,.1,0.),.26*s,rust[1],5)
	b.box(at.call(1.6,4.3,0.),Vector3(3.4,2.4,3.4)*s,WHITE.lerp(rust[0],.24),t)
	for i in 3:b.box(at.call(.6+i*1.,4.6,1.74),Vector3(.6,.6,.08)*s,Kit.DARK,t)
	b.rod(at.call(-.8,3.2,0.),at.call(-1.4,7.4,0.),.8*s,COATS[0].lerp(rust[1],.3),10)
	b.rod(at.call(-1.2,6.,0.),at.call(-1.3,6.6,0.),.84*s,WHITE,10)
	b.rod(at.call(6.,3.2,0.),at.call(5.2,7.,0.),.14*s,rust[1],5)
	b.rod(at.call(5.3,6.6,0.),at.call(8.6,4.4,.6),.05*s,Kit.DARK,3)
	for i in 5:gull(b,at.call(8.-i*2.7,3.6 if i%2==0 else 3.4,.5*(i%3)),i)
	rocks(c,Rect2(q.position+Vector2(2.,q.size.y-4.),Vector2(8.,3.)),k)
	c.light(o+Vector3(0.,4.,5.),Color(.9,.86,.8)*.7)

static func gull(b,p:Vector3,k:int):
	b.box(p+Vector3.UP*.2,Vector3(.5,.26,.26),WHITE,Basis(Vector3.UP,k*1.3))
	b.box(p+Vector3.UP*.42+Basis(Vector3.UP,k*1.3).x*.24,Vector3(.2,.22,.2),WHITE,Basis(Vector3.UP,k*1.3))
	b.box(p+Vector3.UP*.3-Basis(Vector3.UP,k*1.3).x*.2,Vector3(.4,.08,.3),Color("7f8a92"),Basis(Vector3.UP,k*1.3))

# Sis düdüğü: dev kırmızı hunili ev.
static func horn(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=c.pad(q)-Vector3.UP*.2
	var h=high*.5
	b.box(o-Vector3.UP*.8,Vector3(11.6,2.,8.4),STONE)
	b.box(o+Vector3(-1.,h*.5+.2,-1.2),Vector3(7.4,h,4.6),WHITE)
	b.box(o+Vector3(-1.,h+.3,-1.2),Vector3(8.,.3,5.2),COATS[0])
	for i in 2:
		var p=o+Vector3(-2.8+i*3.6,h+.4,-.6)
		var d=Vector3(0.,.5,.87)
		b.rod(p,p+d*1.4,.34,COATS[0],9,.5)
		b.rod(p+d*1.4,p+d*2.6,.5,COATS[0]*1.1,10,1.25,false)
		b.rod(p+d*2.4,p+d*2.44,1.05,Color("3a1a16"),10)
	for i in 3:Kit.glow(b,o+Vector3(-3.6+i*2.2,h*.55,1.12),Vector3(1.2,1.1,.06),Color("ffd68a"),Basis.IDENTITY,.4)
	Kit.words(b,"FOG",o+Vector3(1.9,h*.6,1.14),.9,COATS[1])
	for i in 2:Kit.tank(b,o+Vector3(4.2,0.,-2.+i*2.6),1.,h*.8,COATS[3])
	b.rod(o+Vector3(3.,1.,0.),o+Vector3(4.2,1.,0.),.14,Kit.STEEL,5)
	c.vents.append([o+Vector3(-1.,h+2.,1.4),.3])
	c.light(o+Vector3(0.,3.,3.6),Color(1.,.84,.6))

# Bakımdaki seyir şamandıraları: kırmızı, yeşil, sarı.
static func buoys(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=c.pad(q)-Vector3.UP*.2
	b.box(o-Vector3.UP*.5,Vector3(q.size.x-.8,1.2,q.size.y-.8),STONE*.94)
	for i in 4:
		var p=o+Vector3(-4.8+i*3.1,.1,-.6+.8*(i%2))
		var col=[Color("d0342c"),Color("2f8a4a"),Color("f0b52e"),Color("d0342c")][(i+k)%4]
		var s=minf(high/5.6,1.1)*(1.-.12*(i%2))
		b.rod(p,p+Vector3.UP*1.*s,1.3*s,col,10)
		b.rod(p+Vector3.UP*s,p+Vector3.UP*1.3*s,1.3*s,col*.8,10,.8*s)
		for j in 4:
			var a=TAU*j/4.+.5
			b.rod(p+Vector3(cos(a)*.8,1.3,sin(a)*.8)*s,p+Vector3(cos(a)*.34,3.9,sin(a)*.34)*s,.08,col,4)
		b.rod(p+Vector3.UP*2.4*s,p+Vector3.UP*2.5*s,.62*s,col*.8,8)
		Kit.glow(b,p+Vector3.UP*4.2*s,Vector3.ONE*.5*s,Color("ff5a4a") if (i+k)%4 in [0,3] else (Color("6affa0") if (i+k)%4==1 else LAMP),Basis.IDENTITY,.9)
		b.box(p+Vector3(0.,.6*s,1.28*s),Vector3(.9,.6,.1)*s,WHITE)
		Kit.words(b,str(i+1+k%5),p+Vector3(0.,.6*s,1.35*s),.5*s,Kit.DARK)
	for i in 14:b.rod(o+Vector3(-4.6+i*.62,.24,2.9+.14*(i%2)),o+Vector3(-4.1+i*.62,.24,2.9+.14*((i+1)%2)),.15,Color("6a4a38"),5)
	c.person(o+Vector3(5.4,.1,2.),Basis.IDENTITY)
	c.light(o+Vector3(0.,3.4,3.),Color(1.,.8,.6)*.8)

# Balina çenesinden kemer, yanında banklar.
static func whale(c,q:Rect2,high:float):
	var b=c.at(q.get_center())
	var o=c.pad(q)-Vector3.UP*.1
	var bone=Color("e8e2d0")
	for s in [-1.,1.]:
		var had=o+Vector3(s*2.8,-.3,0.)
		for i in 7:
			var u=(i+1)/7.
			var p=o+Vector3(s*(2.8*cos(u*1.5)+.1),high*sin(u*1.5),0.)
			b.rod(had,p,.42-.24*u,bone*(1. if i%2==0 else .95),7,.39-.24*u)
			had=p
	b.box(o+Vector3.UP*.1,Vector3(5.2,.3,2.6),STONE*1.1)
	b.box(o+Vector3(0.,.7,-.4),Vector3(1.6,1.,.5),STONE*.8)
	for s in [-1.,1.]:Kit.bench(b,o+Vector3(s*3.9,0.,1.2),Basis.IDENTITY)
	for i in 2:c.person(o+Vector3(-.6+i*1.2,.2,1.),Basis.IDENTITY)

static func mast(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=c.pad(q)-Vector3.UP*.2
	b.box(o-Vector3.UP*.2,Vector3(4.,1.,3.6),STONE)
	b.rod(o,o+Vector3.UP*high,.16,WHITE,6,.09)
	b.rod(o+Vector3(-2.4,high*.72,0.),o+Vector3(2.4,high*.72,0.),.09,WHITE,5)
	for s in [-1.,1.]:
		b.rod(o+Vector3(s*2.4,high*.72,0.),o+Vector3(s*1.6,.3,.6),.03,Kit.DARK,3)
		for i in 4:b.box(o+Vector3(s*(2.4-.18*i),high*.72-.5-i*.95,.12*i),Vector3(.9,.7,.04),[COATS[0],WHITE,COATS[3],COATS[1]][(i+k+int(s))%4],Basis(Vector3.UP,.24*sin(i+k)))
	b.rod(o+Vector3(1.4,0.,1.6),o+Vector3(1.4,1.1,1.6),.1,WOOD,5)
	b.rod(o+Vector3(1.4,1.,1.6),o+Vector3(1.4,1.5,1.6),.36,Color("e2b448"),9,.12)

static func boat(c,q:Rect2,k:int):
	var b=c.at(q.get_center())
	var o=c.pad(q)-Vector3.UP*.1
	var t=Basis(Vector3.UP,.4*sin(k*2.))
	var col=COATS[k%5]
	for i in 5:
		var x=-2.2+i*1.1
		var w=[.8,1.3,1.4,1.2,.6][i]
		for s in [-1.,1.]:b.box(o+t*Vector3(x,.7,s*w*.5),Vector3(1.14,.7,.14),col if i%2==0 else col*.94,t*Basis(Vector3.RIGHT,s*.22))
		b.box(o+t*Vector3(x,.4,0.),Vector3(1.14,.14,w),WOOD,t)
	for x in [-1.,.6]:b.box(o+t*Vector3(x,.84,0.),Vector3(.3,.1,1.3),WOOD*1.3,t)
	b.rod(o+t*Vector3(-2.4,1.1,-.3),o+t*Vector3(1.8,1.,.9),.06,WHITE,4)
	rocks(c,Rect2(q.get_center()+Vector2(-3.4,1.6),Vector2(6.,1.6)),k)

static func rocks(c,q:Rect2,k:int):
	var rng=c.rng
	for i in 6:
		var p=q.position+q.size*Vector2(rng.randf_range(.1,.9),rng.randf_range(.2,.9))
		var r=rng.randf_range(.5,1.2)
		var b=c.at(p)
		var had=b.tag
		b.tag=Vector2(3.,.3)
		b.box(L.xyz(p,r*.3),Vector3(r*1.8,r*1.1,r*1.4),STONE*rng.randf_range(.8,1.),Basis(Vector3(.2,1.,.1*k).normalized(),rng.randf()*3.))
		b.tag=had

static func seal(b,p:Vector3,t:Basis,s:float,col:Color):
	b.rod(p+t*Vector3(-1.2,.3,0.)*s,p+t*Vector3(.2,.55,0.)*s,.3*s,col,8,.52*s)
	b.rod(p+t*Vector3(.2,.55,0.)*s,p+t*Vector3(.95,1.15,0.)*s,.52*s,col,8,.3*s)
	b.box(p+t*Vector3(1.1,1.32,0.)*s,Vector3(.52,.44,.42)*s,col*1.1,t)
	b.box(p+t*Vector3(1.38,1.26,0.)*s,Vector3(.14,.14,.2)*s,Kit.DARK,t)
	for e in [-1.,1.]:
		b.box(p+t*Vector3(.4,.16,e*.5)*s,Vector3(.5,.1,.44)*s,col*.8,t)
		b.box(p+t*Vector3(-1.4,.24,e*.2)*s,Vector3(.5,.1,.3)*s,col*.8,t*Basis(Vector3.UP,e*.4))

# Denizde: foklu kayalıklar, kaya üstünde uzak bir fener, sallanan şamandıralar, tekneler.
static func shore(c):
	var rng=c.rng
	var track=c.track
	var sea:float=c.data.sea
	var x0:float=track.box.position.x
	var x1:float=track.box.end.x
	for i in 10:
		var p=Vector2(lerpf(x0,x1,(i+.5)/10.)+rng.randf_range(-5.,5.),sea-rng.randf_range(4.,17.))
		var b=c.at(p)
		var had=b.tag
		b.tag=Vector2(3.,.3)
		for k in 6:
			var r=rng.randf_range(1.2,2.8)
			b.box(Vector3(p.x+rng.randf_range(-3.6,3.6),-.6+r*.1,p.y+rng.randf_range(-1.8,1.8)),Vector3(r*1.8,r*1.1,r*1.4),STONE*rng.randf_range(.66,.86),Basis(Vector3(.16,1.,.1).normalized(),rng.randf()*3.))
		b.tag=had
		b.rod(Vector3(p.x,-.98,p.y),Vector3(p.x,-.84,p.y),4.8,Color("dfeaec"),12)
		if i%2==0:
			for k in 3:seal(b,Vector3(p.x-2.+k*2.,.5,p.y+.6*(k%2)),Basis(Vector3.UP,k*2.1+i),1.,[Color("5a5650"),Color("7a7266"),Color("8f8474")][k])
		else:
			for k in 3:gull(b,Vector3(p.x-1.6+k*1.6,.8,p.y),k+i)
	for i in 7:
		var node=Node3D.new()
		node.position=Vector3(lerpf(x0,x1,(i+.2)/7.),-.9,sea-rng.randf_range(20.,34.))
		c.add_child(node)
		var g=c.batch()
		var col=[Color("d0342c"),Color("2f8a4a"),Color("f0b52e")][i%3]
		g.rod(Vector3(0.,-.2,0.),Vector3(0.,.8,0.),1.1,col,10,.8)
		for j in 3:g.rod(Vector3(cos(j*2.1)*.7,.8,sin(j*2.1)*.7),Vector3(cos(j*2.1)*.24,3.,sin(j*2.1)*.24),.08,col,4)
		Kit.glow(g,Vector3(0.,3.3,0.),Vector3.ONE*.5,LAMP if i%3==2 else col.lerp(Color.WHITE,.3),Basis.IDENTITY,1.)
		g.put(node,c.objects)
		c.waves.append([node,i*1.3,.16,-.9])
