extends RefCounted
# Yolcu gemisinin üst güvertesi: bacalar, kaydıraklı havuzlar, kaptan köşkü, yelkenli bar, tenis
# kortu, filikalar, saksıda palmiyeler; çevrede beyaz gövde, sivri burun, DEEP metre aşağıda deniz.
const Kit=preload("res://world/kit.gd")
const L=preload("res://world/land.gd")
const Deck=preload("res://race/sites/deck.gd")
const DEEP:=15.
const WHITE:=Color("f0eee6")
const NAVY:=Color("1f3350")
const RED:=Color("c8372d")
const TEAK:=Color("b98a5a")
const TOWEL:=[Color("e0523a"),Color("2f8fa8"),Color("f0b63e"),WHITE]

static func build(c):
	var rng=c.rng
	var track=c.track
	var deck:Rect2=c.floor_
	sea(c,deck)
	hull(c,deck)
	boats(c,deck)
	c.beside([15.,12.],4,2.4,func(q,room,k):
		if room<10. or not deck.grow(-1.5).encloses(q):return false
		funnel(c,q,minf(room,19.),k)
		return true,.3,61)
	c.beside([24.,13.],1,2.4,func(q,room,_k):
		if room<9. or not deck.grow(-1.5).encloses(q):return false
		bridge(c,q,minf(room,16.))
		return true,.1,61)
	c.beside([19.,14.],3,2.2,func(q,room,k):
		if room<4. or not deck.grow(-1.5).encloses(q):return false
		pool(c,q,minf(room,8.),k)
		return true,.7,31)
	c.beside([16.,12.],3,2.2,func(q,room,k):
		if room<4.4 or not deck.grow(-1.5).encloses(q):return false
		match k:
			0:court(c,q)
			1:Deck.heli(c,c.at(q.get_center()),L.xyz(q.get_center()),5.6)
			_:stage(c,q,minf(room,8.))
		return true,.5,31)
	c.beside([11.,8.],8,2.2,func(q,room,k):
		if room<4.4 or not deck.grow(-1.5).encloses(q):return false
		cabin(c,q,minf(room,7.),k)
		return true,.9)
	var n=[0]
	c.pack([[19.,14.],[11.,8.],[7.,6.]],2.4,1.8,.6,func(q,room):
		if room<4. or not deck.grow(-1.5).encloses(q):return false
		n[0]+=1
		if q.size.x>16.:
			if n[0]%2==0:pool(c,q,minf(room,8.),n[0])
			elif room>10.:funnel(c,q,minf(room,17.),n[0])
			else:court(c,q)
		elif q.size.x>9.:
			if room>4.4 and n[0]%3!=0:cabin(c,q,minf(room,7.),n[0])
			else:loungers(c,q,n[0])
		elif n[0]%2==0:cowl(c,q)
		else:loungers(c,q,n[0])
		return true)
	c.along_road(24.,1.2,func(p,out,_i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,.4) or not deck.has_point(q):return
		c.light(Kit.lamp(c.at(q),p,-out,5.4,1.6,WHITE,Color("ffe6b8")),Color(1.,.86,.62))
		c.busy.append([q,.5]))
	c.along_road(9.,1.9,func(p,out,i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,1.1) or not deck.grow(-1.).has_point(q):return
		var b=c.at(q)
		var t=Basis(Vector3.UP.cross(out),Vector3.UP,out)
		match i%4:
			0:palm(b,p,i)
			1:
				# Can simidi askısı.
				for s in [-.7,.7]:b.rod(p+t*Vector3(s,0.,0.),p+t*Vector3(s,1.7,0.),.07,WHITE,5)
				for k in 10:
					var a=TAU*k/10.
					b.box(p+t*Vector3(cos(a)*.5,1.05+sin(a)*.5,0.),Vector3(.24,.34,.2),RED if k%5<2 else WHITE,t*Basis(Vector3.BACK,a))
			2:
				for k in 2:c.person(p+t*Vector3(k-.5,0.,.2),Basis(t.x,Vector3.UP,-out))
			_:
				b.rod(p,p+Vector3.UP*1.1,.4,WHITE,9)
				b.rod(p+Vector3.UP*.86,p+Vector3.UP*1.12,.43,NAVY,9)
		c.busy.append([q,1.2]),true)
	c.sponsors(70.,1.3)

# Saksıda küçük palmiye.
static func palm(b,o:Vector3,k:int):
	b.box(o+Vector3.UP*.4,Vector3(1.1,.8,1.1),WHITE)
	var had=o+Vector3.UP*.7
	for i in 4:
		var p=had+Vector3(.12*sin(k),.72,.1*cos(k*2.))
		b.rod(had,p,.16,Color("8f6c48")*(1. if i%2==0 else .88),6,.14)
		had=p
	for i in 8:
		var a=TAU*i/8.+k
		var d=Vector3(cos(a),0.,sin(a))
		var x=Vector3(-d.z,0.,d.x)*.3
		var m=had+d*.95+Vector3.UP*.34
		var e=had+d*1.8-Vector3.UP*.3
		b.quad(had-x*.4,had+x*.4,m+x,m-x,Color("4f8f3f")*(1.06 if i%2==0 else .92))
		b.tri(m-x,m+x,e,Color("5f9f48")*(1. if i%2==0 else .9))

static func sea(c,deck:Rect2):
	var all=deck.grow(130.)
	var nx=ceili(all.size.x/16.)+1
	var ny=ceili(all.size.y/16.)+1
	var v=PackedVector3Array()
	var nor=PackedVector3Array()
	var col=PackedColorArray()
	var uv=PackedVector2Array()
	var uv2=PackedVector2Array()
	var extra=PackedFloat32Array()
	for j in ny:
		for i in nx:
			v.append(Vector3(all.position.x+i*16.,-DEEP,all.position.y+j*16.))
			nor.append(Vector3.UP)
			col.append(Color(0,0,0,0))
			uv.append(Vector2(-60.,99.))
			uv2.append(Vector2(c.data.chill,0.))
			extra.append_array([99.,0.,0.,0.])
	var at=PackedInt32Array()
	for j in ny-1:
		for i in nx-1:
			var k=j*nx+i
			at.append_array([k,k+1,k+nx,k+1,k+nx+1,k+nx])
	var a=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=v
	a[Mesh.ARRAY_NORMAL]=nor
	a[Mesh.ARRAY_COLOR]=col
	a[Mesh.ARRAY_TEX_UV]=uv
	a[Mesh.ARRAY_TEX_UV2]=uv2
	a[Mesh.ARRAY_CUSTOM0]=extra
	a[Mesh.ARRAY_INDEX]=at
	c.add_child(c.surface(a,c.coast,c.CUSTOM))

# Güvertenin dış hattı: +x'te sivri burun, -x'te yuvarlak kıç.
static func line(deck:Rect2)->Array:
	var out=[]
	var m=deck.get_center().y
	var h=deck.size.y*.5
	for i in 9:
		var u=-1.+i*.25
		out.append(Vector2(deck.position.x-22.*sqrt(maxf(0.,1.-u*u*.98)),m-u*h))
	for i in 9:out.append(Vector2(lerpf(deck.position.x,deck.end.x,(i+1)/9.),deck.position.y))
	for i in 13:
		var u=-1.+(i+.5)/6.5
		if i==6:out.append(Vector2(deck.end.x+78.,m))
		else:out.append(Vector2(deck.end.x+78.*(1.-pow(absf(u),1.7)),m+u*h))
	for i in 9:out.append(Vector2(lerpf(deck.end.x,deck.position.x,i/9.),deck.end.y))
	return out

static func hull(c,deck:Rect2):
	var pts=line(deck)
	var m=deck.get_center()
	var n=pts.size()
	for i in n:
		var a:Vector2=pts[i]
		var e:Vector2=pts[(i+1)%n]
		if a.distance_to(e)<.05:continue
		var b=c.at((a+e)*.5)
		var way=(e-a).normalized()
		var out=Vector2(-way.y,way.x)
		if out.dot((a+e)*.5-m)<0.:out=-out
		var tuck=out*2.2
		var face=func(y0:float,y1:float,col:Color):
			var d0=out*(-2.2*clampf((-y0-3.)/12.,0.,1.))
			var d1=out*(-2.2*clampf((-y1-3.)/12.,0.,1.))
			b.quad(Vector3(a.x+d0.x,y0,a.y+d0.y),Vector3(e.x+d0.x,y0,e.y+d0.y),Vector3(e.x+d1.x,y1,e.y+d1.y),Vector3(a.x+d1.x,y1,a.y+d1.y),col)
			b.quad(Vector3(e.x+d0.x,y0,e.y+d0.y),Vector3(a.x+d0.x,y0,a.y+d0.y),Vector3(a.x+d1.x,y1,a.y+d1.y),Vector3(e.x+d1.x,y1,e.y+d1.y),col)
		face.call(-DEEP-1.,-DEEP+1.,RED)
		face.call(-DEEP+1.,-7.2,NAVY)
		face.call(-7.2,-6.8,Color("e0a92e"))
		face.call(-6.8,.1,WHITE)
		# Pencere sıraları.
		var run=a.distance_to(e)
		var t=Basis(Vector3(way.x,0.,way.y),Vector3.UP,Vector3(out.x,0.,out.y))
		for r in 3:
			for k in int(run/2.6):
				var p=a.lerp(e,(k+.5)/int(run/2.6))+out*.06
				if r<2:Kit.glow(b,Vector3(p.x,-2.-r*2.1,p.y),Vector3(1.5,1.1,.1),Color("ffdc9a") if (k*5+r*3+i)%4!=0 else Color("3f5a70"),t,.35)
				elif k%2==0:Kit.glow(b,Vector3(p.x,-9.,p.y)-Vector3(out.x,0.,out.y)*1.1,Vector3(.8,.8,.2),Color("ffdc9a"),t,.35)
		# Küpeşte.
		for y in [.55,1.05]:b.rod(Vector3(a.x,y,a.y),Vector3(e.x,y,e.y),.07,WHITE if y<1. else TEAK,4)
		for k in int(run/3.)+1:
			var p=a.lerp(e,k/float(int(run/3.)+1))
			b.rod(Vector3(p.x,0.,p.y),Vector3(p.x,1.05,p.y),.07,WHITE,4)
	# Burun ve kıç döşemesi.
	for side in [1.,-1.]:
		var rows=96
		for r in rows:
			var y0=deck.position.y+deck.size.y*r/rows
			var y1=deck.position.y+deck.size.y*(r+1)/rows
			var reach=func(y:float)->float:
				var u=absf((y-m.y)/(deck.size.y*.5))
				return deck.end.x+78.*(1.-pow(u,1.7)) if side>0. else deck.position.x-22.*sqrt(maxf(0.,1.-u*u*.98))
			var x0=deck.end.x-.3 if side>0. else deck.position.x+.3
			var q=[Vector3(x0,-.02,y0),Vector3(reach.call(y0),-.02,y0),Vector3(reach.call(y1),-.02,y1),Vector3(x0,-.02,y1)]
			var b=c.at(Vector2(x0+side*20.,(y0+y1)*.5))
			b.quad(q[0],q[1],q[2],q[3],Color(.66,.51,.355)*[1.,.93,1.04,.9,.97][r%5])
	# Burunda: demir zinciri, ırgat, direk, yazı.
	var f=Vector3(deck.end.x+34.,0.,m.y)
	var b=c.at(Vector2(f.x,f.z))
	b.box(f+Vector3(0.,.08,0.),Vector3(22.,.12,22.),WHITE*.94)
	b.rod(f,f+Vector3.UP*.14+Vector3.UP*.1,9.,NAVY,22)
	Kit.words(b,"OCEANCREST",f+Vector3(0.,.28,0.),2.2,WHITE,Basis(Vector3.RIGHT,-PI*.5))
	for s in [-1.,1.]:
		b.rod(f+Vector3(20.,.8,s*5.-1.),f+Vector3(20.,.8,s*5.+1.),.8,Color("3f474f"),10)
		for k in 9:b.box(f+Vector3(21.+k*1.1,.14,s*(5.-k*.42)),Vector3(.8,.2,.4 if k%2==0 else .2),Kit.DARK)
	b.rod(f+Vector3(28.,0.,0.),f+Vector3(28.,11.,0.),.3,WHITE,7,.14)
	b.box(f+Vector3(28.,8.4,0.),Vector3(.3,.3,4.),WHITE)
	Kit.glow(b,f+Vector3(28.,11.1,0.),Vector3(.5,.5,.5),Color("fff1cf"),Basis.IDENTITY,.9)
	c.light(f+Vector3(0.,4.,0.),Color(1.,.9,.7))
	# Gövdenin çevresinde köpük.
	for i in 26:
		var p=pts[(i*n/26)%n]
		var o=(p-m).normalized()*2.4
		var g=c.at(p)
		for k in 3:g.box(Vector3(p.x+o.x*(1.+k*.4)+c.rng.randf_range(-3.,3.),-DEEP+.14,p.y+o.y*(1.+k*.4)+c.rng.randf_range(-2.,2.)),Vector3(c.rng.randf_range(2.,6.),.1,c.rng.randf_range(.4,1.)),Color("dcecee"),Basis(Vector3.UP,c.rng.randf_range(-.3,.3)))

# Bordada filikalar ve mataforalar; açıkta yelkenliler.
static func boats(c,deck:Rect2):
	for z in [deck.end.y+1.7,deck.position.y-1.7]:
		var x=deck.position.x+14.
		while x<deck.end.x-8.:
			var b=c.at(Vector2(x,z))
			var o=Vector3(x,-1.1,z)
			for i in 6:
				var u=-1.+i/3.
				var e=u+1./3.
				var w=func(v:float)->float:return 1.3*sqrt(maxf(0.,1.-v*v*.9))
				for s in [-1.,1.]:b.quad(o+Vector3(u*3.4,0.,s*w.call(u)),o+Vector3(e*3.4,0.,s*w.call(e)),o+Vector3(e*3.,-1.2,s*w.call(e)*.4),o+Vector3(u*3.,-1.2,s*w.call(u)*.4),WHITE*(1. if s>0. else .92))
				b.quad(o+Vector3(u*3.4,0.,w.call(u)),o+Vector3(e*3.4,0.,w.call(e)),o+Vector3(e*3.1,1.,0.),o+Vector3(u*3.1,1.,0.),Color("e8743a"))
				b.quad(o+Vector3(u*3.4,0.,-w.call(u)),o+Vector3(e*3.4,0.,-w.call(e)),o+Vector3(e*3.1,1.,0.),o+Vector3(u*3.1,1.,0.),Color("d8642e"))
			var back=signf(deck.get_center().y-z)
			for s in [-2.4,2.4]:
				b.rod(o+Vector3(s,1.,back*2.),o+Vector3(s,2.6,back*1.4),.12,WHITE,5)
				b.rod(o+Vector3(s,2.6,back*1.4),o+Vector3(s,2.5,0.),.12,WHITE,5)
				b.rod(o+Vector3(s,2.5,0.),o+Vector3(s,.8,0.),.04,Kit.DARK,3)
			x+=11.
	for i in 7:
		var p=[Vector2(-.7,.86),Vector2(-.2,1.1),Vector2(.32,.9),Vector2(.8,1.1),Vector2(-.5,-1.),Vector2(.1,-.86),Vector2(.62,-1.05)][i]
		var node=Node3D.new()
		node.position=Vector3(deck.get_center().x+p.x*deck.size.x*.5,-DEEP,deck.get_center().y+p.y*(deck.size.y*.5+34.))
		node.rotation.y=c.rng.randf_range(-.6,.6)
		c.add_child(node)
		var b=c.batch()
		for k in 5:
			var u=[-1.,-.5,.1,.6,1.][k]
			if k<4:
				var e=[-1.,-.5,.1,.6,1.][k+1]
				var w=[.8,1.1,1.1,.7,.05]
				for s in [-1.,1.]:b.quad(Vector3(u*4.,1.,s*w[k]),Vector3(e*4.,1.1,s*w[k+1]),Vector3(e*4.,-.3,s*w[k+1]*.5),Vector3(u*4.,-.3,s*w[k]*.5),TOWEL[i%4])
				b.quad(Vector3(u*4.,.95,-w[k]),Vector3(e*4.,1.05,-w[k+1]),Vector3(e*4.,1.05,w[k+1]),Vector3(u*4.,.95,w[k]),TEAK)
		b.rod(Vector3(.4,1.,0.),Vector3(.4,8.,0.),.08,WHITE,5)
		b.tri(Vector3(.3,7.8,0.),Vector3(.3,1.8,0.),Vector3(-3.6,1.8,.5),Color("f6f2e6"))
		b.tri(Vector3(.6,7.2,0.),Vector3(4.,1.4,.1),Vector3(.6,1.7,.2),TOWEL[(i+1)%4])
		b.put(node,c.objects)
		c.waves.append([node,c.rng.randf()*TAU,.05,-DEEP])

# Yana yatık baca; ışıklı kuşak, armada yıldız.
static func funnel(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	Kit.block(b,o,Vector3(13.,3.2,10.),WHITE,Kit.OFFICE,c.rng)
	b.box(o+Vector3.UP*3.3,Vector3(13.6,.3,10.6),TEAK)
	for s in [-1.,1.]:cowl_at(b,o+Vector3(s*5.4,3.4,3.),1.5)
	var h=high-3.4
	var had=null
	var n=16
	for r in 6:
		var u=r/5.
		var row=[]
		for i in n:
			var a=TAU*i/n
			row.append(o+Vector3(cos(a)*3.8*(1.-.12*u)-u*h*.24,3.4+h*u,sin(a)*2.3*(1.-.12*u)))
		if had!=null:
			for i in n:
				var j=(i+1)%n
				b.quad(had[i],row[i],row[j],had[j],[RED,RED,WHITE,RED,Color("26272b")][r-1]*(1. if i%2==0 else .95))
		had=row
	for i in n:b.tri(had[i],o+Vector3(-h*.24,3.4+h-.3,0.),had[(i+1)%n],Color("17171a"))
	for i in 5:b.box(o+Vector3(-h*.12,3.4+h*.5,2.36)+Basis(Vector3.BACK,TAU*i/5.)*Vector3(0.,.6,0.),Vector3(.44,1.1,.1),Color("e0a92e"),Basis(Vector3.BACK,TAU*i/5.))
	c.vents.append([o+Vector3(-h*.24,high+.6,0.),.8])
	c.light(o+Vector3(0.,2.4,7.),Color(1.,.86,.64))

static func cowl_at(b,o:Vector3,s:float):
	b.rod(o,o+Vector3.UP*s,.34*s,WHITE,9)
	b.rod(o+Vector3.UP*s,o+Vector3(.1,1.4*s,.4*s),.36*s,WHITE,9,.5*s)
	b.rod(o+Vector3(.1,1.4*s,.4*s),o+Vector3(.12,1.44*s,.46*s),.46*s,RED,9)

static func cowl(c,q:Rect2):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	for i in 3:cowl_at(b,o+Vector3(-2.+i*2.,0.,-.8+.8*(i%2)),1.7)
	for i in 2:b.box(o+Vector3(-1.3+i*2.6,.5,1.8),Vector3(2.,1.,1.2),WHITE)

# Kaptan köşkü: kademeli, boydan boya camlı, radarlı direk.
static func bridge(c,q:Rect2,high:float):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var h=high*.62
	var n=int(h/2.7)
	for r in n:
		var w=22.-1.8*r
		b.box(o+Vector3(0.,r*2.7+1.35,-.6*r),Vector3(w,2.6,10.-1.2*r),WHITE)
		b.box(o+Vector3(0.,r*2.7+2.7,-.6*r),Vector3(w+1.2,.24,11.-1.2*r),TEAK if r%2==0 else NAVY)
		for i in int(w/1.6):Kit.glow(b,o+Vector3(-w*.5+.9+i*1.6,r*2.7+1.5,5.04-1.2*r),Vector3(1.2,1.1,.08),Color("ffdc9a") if r<n-1 else Color("8fc4d8"),Basis.IDENTITY,.4)
	b.box(o+Vector3(0.,n*2.7+.1,-1.),Vector3(26.,.4,3.),WHITE)
	Kit.words(b,"OCEANCREST",o+Vector3(0.,n*2.7-3.2,6.2-1.2*(n-2)),1.1,NAVY)
	b.rod(o+Vector3(0.,n*2.7,-1.6),o+Vector3(0.,high,-1.6),.3,WHITE,7,.16)
	for y in [.5,.8]:b.box(o+Vector3(0.,lerpf(n*2.7,high,y),-1.6),Vector3(3.4,.2,.3),WHITE)
	var hub=Node3D.new()
	hub.position=o+Vector3(0.,high-.6,-1.)
	hub.rotation.x=-PI*.5
	c.add_child(hub)
	var w=c.batch()
	w.box(Vector3.ZERO,Vector3(3.4,.3,.5),RED)
	w.put(hub,c.objects)
	c.spinners.append([hub,1.1])
	c.light(o+Vector3(0.,3.,7.4),Color(1.,.88,.66))

static func lounger(b,p:Vector3,t:Basis,k:int):
	b.box(p+Vector3.UP*.34,Vector3(.8,.12,1.4),TOWEL[k%4],t)
	b.box(p+t*Vector3(0.,.6,-.9),Vector3(.8,.12,.9),TOWEL[k%4],t*Basis(Vector3.RIGHT,.7))
	for z in [-.6,.6]:b.box(p+t*Vector3(0.,.15,z),Vector3(.7,.3,.08),TEAK,t)

static func umbrella(b,p:Vector3,k:int):
	b.rod(p,p+Vector3.UP*2.3,.05,WHITE,4)
	for i in 8:
		var a=TAU*i/8.
		var e=TAU*(i+1)/8.
		b.tri(p+Vector3.UP*2.7,p+Vector3(cos(a)*1.5,2.1,sin(a)*1.5),p+Vector3(cos(e)*1.5,2.1,sin(e)*1.5),TOWEL[k%3] if i%2==0 else WHITE)

static func loungers(c,q:Rect2,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var n=int((q.size.x-1.)/1.5)
	for i in n:
		for r in 2 if q.size.y>7. else 1:lounger(b,o+Vector3(-q.size.x*.5+1.2+i*1.5,0.,-1.4+r*3.2),Basis.IDENTITY,k+i)
		if i%3==1:umbrella(b,o+Vector3(-q.size.x*.5+1.9+i*1.5,0.,-1.2),k+i)

# Havuz; dönerek inen kaydırak.
static func pool(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var w=q.size.x-1.
	var d=q.size.y-1.
	b.box(o+Vector3.UP*.12,Vector3(w,.24,d),Color("e6dcc6"))
	b.box(o+Vector3(-1.,.3,-.8),Vector3(w*.6+.8,.3,d*.5+.8),WHITE)
	Kit.glow(b,o+Vector3(-1.,.36,-.8),Vector3(w*.6,.22,d*.5),Color("35b0c8"),Basis.IDENTITY,.25)
	for i in 5:b.box(o+Vector3(-1.-w*.24+i*w*.12,.48,-.8+.7*sin(i*2.)),Vector3(w*.09,.02,.14),Color("bff0f2"))
	for i in 3:b.rod(o+Vector3(-4.+i*2.6,.46,-.8+(i%2)*1.4),o+Vector3(-4.+i*2.6,.62,-.8+(i%2)*1.4),.5,[RED,Color("f0b63e"),Color("e87ab0")][i],10)
	var t=o+Vector3(w*.5-2.6,0.,-d*.5+2.6)
	var h=minf(high-1.8,5.4)
	b.rod(t,t+Vector3.UP*h,.24,NAVY,7)
	b.rod(t+Vector3.UP*h,t+Vector3.UP*(h+.16),1.3,TEAK,10)
	b.rod(t+Vector3.UP*(h+.9),t+Vector3.UP*(h+1.7),1.7,RED,8,.1)
	for i in 4:b.rod(t+Vector3(cos(i*1.57)*1.1,h,sin(i*1.57)*1.1),t+Vector3(cos(i*1.57)*1.1,h+.9,sin(i*1.57)*1.1),.06,WHITE,4)
	var had=null
	for i in 19:
		var a=-.4+i*.44
		var u=i/18.
		var p=t+Vector3(cos(a)*2.-u*2.6,h*(1.-u)+.7*u,sin(a)*2.+u*1.4)
		if had!=null:
			b.rod(had,p,.44,[Color("f0b63e"),Color("e8743a")][i%2],7)
			if i%4==0:b.rod(p,Vector3(p.x,o.y,p.z),.08,WHITE,4)
		had=p
	for i in 6:lounger(b,o+Vector3(-w*.5+1.+i*1.6,.24,d*.5-1.6),Basis.IDENTITY,k+i)
	for i in 2:umbrella(b,o+Vector3(-w*.5+1.8+i*4.8,.24,d*.5-2.),k+i)
	for i in 2:c.person(o+Vector3(w*.3+i*1.2,.24,d*.5-1.4),Basis.IDENTITY)

static func court(c,q:Rect2):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	b.box(o+Vector3.UP*.06,Vector3(15.,.12,10.),Color("3f7f8a"))
	b.box(o+Vector3.UP*.13,Vector3(12.,.02,7.),Color("b8573c"))
	for x in [-5.9,-2.9,2.9,5.9]:b.box(o+Vector3(x,.15,0.),Vector3(.12,.02,7.),WHITE)
	for z in [-3.4,0.,3.4]:b.box(o+Vector3(0.,.15,z),Vector3(12. if z!=0. else 5.8,.02,.12),WHITE)
	b.box(o+Vector3(0.,.6,0.),Vector3(.06,.9,8.),WHITE*.9)
	for z in [-4.,4.]:b.rod(o+Vector3(0.,0.,z),o+Vector3(0.,1.2,z),.08,Kit.DARK,5)
	for s in [-1.,1.]:
		c.person(o+Vector3(s*4.4,.12,s*1.2),Basis(Vector3.UP,s*PI*.5))
		for z in [-4.8,4.8]:b.rod(o+Vector3(s*7.3,0.,z),o+Vector3(s*7.3,3.,z),.07,WHITE,4)
		for y in [1.,2.,3.]:b.rod(o+Vector3(s*7.3,y,-4.8),o+Vector3(s*7.3,y,4.8),.03,WHITE,3)

# Yelken bezli sahne.
static func stage(c,q:Rect2,high:float):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	b.box(o+Vector3(0.,.4,-2.),Vector3(12.,.8,6.),NAVY)
	b.box(o+Vector3(0.,.82,-2.),Vector3(12.,.06,6.),TEAK)
	var h=minf(high,6.5)
	var tip=[o+Vector3(-7.,1.4,1.4),o+Vector3(0.,h,-4.6),o+Vector3(7.,1.4,1.4),o+Vector3(0.,h*.66,2.4)]
	b.tri(tip[0],tip[1],tip[3],WHITE)
	b.tri(tip[1],tip[2],tip[3],WHITE*.92)
	for p in [tip[0],tip[2]]:b.rod(Vector3(p.x,o.y,p.z),p,.12,NAVY,5)
	b.rod(Vector3(tip[1].x,o.y,tip[1].z),tip[1],.16,NAVY,6)
	for i in 3:c.person(o+Vector3(-3.+i*3.,.86,-1.6),Basis.IDENTITY)
	for i in 3:b.box(o+Vector3(-4.6+i*4.6,1.4,-3.8),Vector3(1.2,1.2,.7),Kit.DARK)
	for r in 2:
		for i in 8:c.person(o+Vector3(-5.6+i*1.6,0.,2.4+r*1.5),Basis(Vector3.UP,PI))
	c.light(o+Vector3(0.,3.,0.),Color(1.,.72,.86))

static func cabin(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var h=minf(high-1.4,3.4)
	b.box(o+Vector3(0.,h*.5,-.6),Vector3(9.6,h,5.4),WHITE)
	b.box(o+Vector3(0.,h+.1,-.3),Vector3(10.4,.24,6.8),[NAVY,RED,TEAK,Color("2f8fa8")][k%4])
	for i in 4:
		b.rod(o+Vector3(-3.6+i*2.4,h*.56,2.1),o+Vector3(-3.6+i*2.4,h*.56,2.2),.62,Color("e0a92e"),12)
		Kit.glow(b,o+Vector3(-3.6+i*2.4,h*.56,2.2),Vector3(.8,.8,.08),Color("ffdc9a"),Basis.IDENTITY,.5)
	var name=["CAFE","SPA","GELATO","CASINO","SHOP"][k%5]
	b.box(o+Vector3(0.,h+.8,2.6),Vector3(Kit.width(name,.8)+.9,1.2,.14),NAVY)
	Kit.words(b,name,o+Vector3(0.,h+.8,2.7),.8,Color("ffe6b8"),Basis.IDENTITY,1.)
	for i in 3:
		var p=o+Vector3(-3.+i*3.,0.,3.4)
		b.rod(p,p+Vector3.UP*.76,.07,Kit.DARK,5)
		b.rod(p+Vector3.UP*.76,p+Vector3.UP*.84,.5,WHITE,9)
	c.light(o+Vector3(0.,2.4,4.),Color(1.,.84,.6))
