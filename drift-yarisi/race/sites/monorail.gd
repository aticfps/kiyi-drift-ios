extends RefCounted
# Yarının beyaz şehri: burgulu ve yelken biçimli kuleler, bahçeli balkonlar, cam kubbeler, ayaklar
# üstünde havaray, duraklar, güneş ağaçları, fıskiyeler, yumurta taksiler.
const Kit=preload("res://world/kit.gd")
const L=preload("res://world/land.gd")
const Balloons=preload("res://race/sites/balloons.gd")
const WHITE:=Color("eef0ee")
const PEARL:=Color("cfd8dc")
const GLASS:=Color("4f9ab8")
const TEAL:=Color("2fc0c0")
const LEAF:=[Color("5f9a4a"),Color("78b050"),Color("4a8448"),Color("9ac05a")]
const LINE:=[Color("2fc0c0"),Color("ff7a5a"),Color("8a78e8")]

static func build(c):
	var track=c.track
	c.beside([40.,11.],5,2.4,func(q,room,k):
		if room<8.:return false
		line(c,q,minf(room,10.),k)
		return true,.1,61)
	c.beside([22.,17.],2,2.6,func(q,room,k):
		if room<8.:return false
		dome(c,q,minf(room,12.),k)
		return true,.4,61)
	c.beside([17.,14.],8,2.6,func(q,room,k):
		if room<10.:return false
		tower(c,q,minf(room,30.),k)
		return true,.3,41)
	c.beside([14.,12.],4,2.6,func(q,room,k):
		if room<4.:return false
		fountain(c,q,minf(room,6.),k)
		return true,.75,31)
	c.beside([10.,9.],5,2.4,func(q,room,k):
		if room<6.4:return false
		trees(c,q,minf(room,9.),k)
		return true,.6)
	var n=[0]
	c.pack([[17.,14.],[12.,10.],[9.,8.]],2.6,2.2,.3,func(q,room):
		if room<3. or track.beyond(q.get_center())>34.:return false
		n[0]+=1
		var k=n[0]
		if q.size.x>16.:
			if room>9.:tower(c,q,minf(room,c.rng.randf_range(14.,32.)),k)
			else:return false
		elif q.size.x>11.:
			if room>8. and k%2==0:villa(c,q,minf(room,11.),k)
			elif k%3==0:fountain(c,q,minf(room,5.),k)
			else:pods(c,q,k)
		elif room>6.4 and k%2==0:trees(c,q,minf(room,8.),k)
		else:planter(c,q,k)
		return true)
	c.along_road(26.,1.2,func(p,out,_i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,.5):return
		# Kavisli beyaz lamba.
		var b=c.at(q)
		var had=p
		for i in 6:
			var u=(i+1)/6.
			var e=p+Vector3.UP*6.4*sin(u*1.5)-out*2.6*(1.-cos(u*1.5))
			b.rod(had,e,.16-.015*i,WHITE,6)
			had=e
		Kit.glow(b,had-out*.4,Vector3(1.1,.16,.5),Color("e8fbff"),Basis(Vector3.UP.cross(out),Vector3.UP,out)*Basis(Vector3.UP,PI*.5),.8)
		c.light(had-Vector3.UP*1.6,Color(.9,1.,1.05))
		c.busy.append([q,.6]))
	c.along_road(8.,1.8,func(p,out,i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,1.2):return
		var b=c.at(q)
		var t=Basis(Vector3.UP.cross(out),Vector3.UP,out)
		match i%5:
			0,2:
				b.box(p+Vector3.UP*.4,Vector3(3.,.8,1.),WHITE,t)
				Kit.glow(b,p+Vector3.UP*.12-out*.52,Vector3(2.8,.1,.06),TEAL,Basis(t.x,Vector3.UP,out),.9)
				for k in 6:b.box(p+t*Vector3(-1.2+k*.48,1.+.1*(k%2),.1*(k%3-1)),Vector3(.52,.6+.2*(k%3),.6),LEAF[(k+i)%4],Basis(Vector3.UP,k))
			1:
				for k in 2:c.person(p+t*Vector3(k-.5,0.,.2),Basis(t.x,Vector3.UP,-out))
			3:pod(b,p+out*.3,Basis(t.x,Vector3.UP,out),i)
			_:
				# Bilgi totemi.
				var f=Basis(Vector3.UP.cross(-out),Vector3.UP,-out)
				b.box(p+Vector3.UP*1.4,Vector3(1.,2.8,.3),WHITE,f)
				Kit.glow(b,p+Vector3.UP*1.7+f.z*.17,Vector3(.8,1.8,.04),Color("7fd8ee"),f,.6)
				for k in 4:b.box(p+Vector3.UP*(1.2+.36*k)+f.z*.2,Vector3(.5-.08*k,.1,.03),Color("1f4a5a"),f)
		c.busy.append([q,1.5]))
	c.sponsors(110.,1.6,true)

# Yumurta biçimli sürücüsüz taksi.
static func pod(b,p:Vector3,t:Basis,k:int):
	var col=[WHITE,LINE[0],LINE[1],Color("f0c84a")][k%4]
	b.box(p+Vector3.UP*.16,Vector3(2.,.2,1.1),Kit.DARK,t)
	Balloons.lathe(b,p+Vector3.UP*.3,[[0.,1.1],[.5,1.25],[.6,1.2],[1.2,.95],[1.6,.45],[1.7,.05]],12,func(_i,r):return col if r<2 else (GLASS if r<3 else col),t)
	Kit.glow(b,p+Vector3.UP*.42,Vector3(2.5,.1,.3),Color("e8fbff"),t,.7)

static func pods(c,q:Rect2,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	b.rod(o,o+Vector3.UP*.14,4.6,PEARL,18)
	b.rod(o+Vector3.UP*.14,o+Vector3.UP*.18,3.2,WHITE,18)
	for i in 5:
		var a=PI*(.05+.225*i)
		pod(b,o+Vector3(cos(a)*3.4,.16,sin(a)*2.9),Basis(Vector3.UP,-a),i+k)
	b.rod(o,o+Vector3.UP*2.8,.16,WHITE,7)
	b.rod(o+Vector3.UP*2.8,o+Vector3.UP*3.1,.2,WHITE,16,2.6)
	b.rod(o+Vector3.UP*3.1,o+Vector3.UP*3.2,2.6,LINE[k%3],16)
	Kit.glow(b,o+Vector3.UP*2.74,Vector3(1.6,.08,1.6),Color("e8fbff"),Basis.IDENTITY,.8)
	c.light(o+Vector3(0.,2.4,2.),Color(.9,1.,1.05))

static func planter(c,q:Rect2,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	b.rod(o,o+Vector3.UP*.7,3.,WHITE,16,3.4)
	b.rod(o+Vector3.UP*.7,o+Vector3.UP*.76,3.1,LEAF[2],16)
	for i in 9:
		var a=i*2.4
		var r=.7+.24*i
		var h=1.+.5*((i+k)%3)
		b.box(o+Vector3(cos(a)*r,.7+h*.5,sin(a)*r),Vector3(1.1,h,1.),LEAF[(i+k)%4],Basis(Vector3.UP,a))
		if i%3==0:b.box(o+Vector3(cos(a)*r,.9+h,sin(a)*r),Vector3(.5,.3,.5),[Color("ff8ab0"),Color("ffe07a"),WHITE][(i+k)%3],Basis(Vector3.UP,a))
	Kit.glow(b,o+Vector3(0.,.3,3.24),Vector3(3.,.1,.06),TEAL,Basis.IDENTITY,.9)

# Güneş ağaçları: beyaz gövdeden açılan taç, üstünde paneller.
static func trees(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	for i in 2:
		var p=o+Vector3(-2.2+i*4.4,0.,-.8+1.4*(i%2))
		var h=high*(1.-.24*i)-.6
		var had=0.5
		for j in 4:b.rod(p+Vector3.UP*h*.2*j,p+Vector3.UP*h*.2*(j+1),had*(1.-.12*j),WHITE,9,had*(1.-.12*(j+1)))
		for j in 10:
			var a=TAU*j/10.
			var e=TAU*(j+1)/10.
			var u=p+Vector3.UP*h*.7
			var r=2.5
			var x=Vector3(cos(a)*r,h*.3,sin(a)*r)
			var y=Vector3(cos(e)*r,h*.3,sin(e)*r)
			b.rod(u,u+x,.1,WHITE,4,.05)
			b.tri(u+x*.98,u+y*.98,u+Vector3.UP*h*.22,(Color("2f5a9a") if j%2==0 else Color("3f74b8")))
			b.tri(u+y,u+x,u+Vector3.UP*.1,PEARL*.8)
		for y in [.3,.44]:Kit.glow(b,p+Vector3.UP*h*y,Vector3(1.,.1,1.),LINE[(k+i)%3],Basis(Vector3.UP,.78),1.)
		for j in 5:b.box(p+Vector3(cos(j*1.26)*.9,.3,sin(j*1.26)*.9),Vector3(.8,.7,.8),LEAF[j%4],Basis(Vector3.UP,j))
	c.light(o+Vector3(0.,2.6,2.4),Color(.7,1.,1.))

static func ellipse(b,o:Vector3,rx:float,rz:float,y:float,h:float,turn:float,col:Color,top:=1.,n:=18,cap:=true):
	var t=Basis(Vector3.UP,turn)
	for i in n:
		var a=TAU*i/n
		var e=TAU*(i+1)/n
		var p=t*Vector3(cos(a)*rx,0.,sin(a)*rz)
		var q=t*Vector3(cos(e)*rx,0.,sin(e)*rz)
		var up=o+Vector3.UP*(y+h)
		var lo=o+Vector3.UP*y
		b.quad(up+p*top,up+q*top,lo+q,lo+p,col)
		if cap:b.tri(up+q*top,up+p*top,up,col*1.04)

# Kule: k%4 burgulu, yelken, disk yığını, delikli ikiz.
static func tower(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var rx=q.size.x*.5-2.2
	var rz=q.size.y*.5-2.4
	var h=high-1.6
	var tone=LINE[k%3]
	var kind=k%4
	b.rod(o,o+Vector3.UP*.5,minf(rx,rz)+1.6,PEARL,18)
	var n=maxi(3,int(h/2.))
	match kind:
		0:
			for i in n:
				var u=i/float(n)
				var s=1.-.34*u
				ellipse(b,o,rx*s*.9,rz*s*.8,.5+i*2.,1.3,u*1.5,GLASS*(1.1-.1*(i%2)),1.,18,false)
				ellipse(b,o,rx*s,rz*s*.9,1.8+i*2.,.6,u*1.5,WHITE)
			b.rod(o+Vector3.UP*h*.98,o+Vector3.UP*(high+1.),.3,WHITE,6,.04)
		1:
			# Yelken: düz ön yüz, geriye doğru daralan sırt.
			for i in n:
				var u=i/float(n)
				var s=sqrt(maxf(.05,1.-pow(u,1.6)))
				var x=(-rx+rx*s)*.9
				ellipse(b,o+Vector3(x,0.,0.),rx*s*.94,rz*.8*(1.-.3*u),.5+i*2.,1.4,0.,GLASS*(1.14-.12*(i%2)),1.,16,false)
				ellipse(b,o+Vector3(x,0.,0.),rx*s,rz*.88*(1.-.3*u),1.9+i*2.,.5,0.,WHITE)
			for i in n:b.box(o+Vector3(-rx*.92,1.5+i*2.,0.),Vector3(.7,2.05,2.),WHITE)
			b.rod(o+Vector3(-rx*.92,h*.94,0.),o+Vector3(-rx*.92,high+1.4,0.),.24,WHITE,6,.04)
		2:
			b.rod(o,o+Vector3.UP*h,1.5,WHITE,12)
			for i in int(h/3.4):
				var r=minf(rx,rz)*(1.-.09*i)*(1.1 if i%2==0 else .86)
				var x=.9*sin(i*1.8+k)
				var p=o+Vector3(x,2.6+i*3.4,.5*cos(i*1.8))
				b.rod(p,p+Vector3.UP*1.4,r*.86,GLASS*1.1,18)
				b.rod(p-Vector3.UP*.3,p,r*.8,WHITE,18,r)
				b.rod(p+Vector3.UP*1.4,p+Vector3.UP*1.7,r,WHITE,18)
				for j in 9:
					var a=TAU*j/9.+i
					b.box(p+Vector3(cos(a)*r*.82,2.1,sin(a)*r*.82),Vector3(1.1,.8,1.),LEAF[(i+j)%4],Basis(Vector3.UP,a))
			b.rod(o+Vector3.UP*h,o+Vector3.UP*(high+.8),.2,tone,6,.04)
		_:
			for s in [-1.,1.]:
				var e=h*(1. if s*(1. if k%8<4 else -1.)>0. else .8)
				for i in int(e/2.):
					ellipse(b,o+Vector3(s*rx*.52,0.,0.),rx*.42,rz*.78,.5+i*2.,1.4,0.,GLASS*(1.12-.1*(i%2)),1.,14,false)
					ellipse(b,o+Vector3(s*rx*.52,0.,0.),rx*.47,rz*.86,1.9+i*2.,.5,0.,WHITE)
				for i in 5:b.box(o+Vector3(s*rx*.52+cos(i*1.26)*1.4,int(e/2.)*2.+.9,sin(i*1.26)*1.4),Vector3(1.3,1.,1.2),LEAF[i%4],Basis(Vector3.UP,i))
			for y in [.36,.62]:
				b.box(o+Vector3.UP*h*y,Vector3(rx*.6,1.8,rz*.7),WHITE)
				Kit.glow(b,o+Vector3(0.,h*y,rz*.36),Vector3(rx*.5,1.,.06),Color("bff0ff"),Basis.IDENTITY,.6)
	# Bahçeli balkonlar ve gece çizgileri.
	for i in int(h/4.):
		var y=3.+i*4.
		for s in [-1.,1.]:
			if kind==2:continue
			var x=s*rx*(.6-.08*i)
			b.box(o+Vector3(x,y,rz*.74),Vector3(1.8,.24,1.3),WHITE)
			for j in 3:b.box(o+Vector3(x-.6+j*.6,y+.4,rz*.8),Vector3(.7,.7+.2*(j%2),.8),LEAF[(i+j+k)%4],Basis(Vector3.UP,j))
			b.box(o+Vector3(x,y-.5,rz*.84),Vector3(1.2,.9,.24),LEAF[(i+k)%4]*.9)
	Kit.glow(b,o+Vector3(0.,1.3,rz+.1),Vector3(3.4,1.6,.2),Color("d8f8ff"),Basis.IDENTITY,.6)
	b.rod(o+Vector3(0.,2.4,rz+.6),o+Vector3(0.,2.6,rz+.6),2.2,WHITE,14)
	Kit.glow(b,o+Vector3(0.,2.36,rz+1.4),Vector3(3.,.1,.3),tone,Basis.IDENTITY,1.)
	if k%2==0:c.light(o+Vector3(0.,2.4,rz+2.6),tone.lerp(Color.WHITE,.6))

# Alçak villa: üst üste kaymış beyaz tepsiler.
static func villa(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var n=clampi(int((high-1.)/2.8),2,3)
	for i in n:
		var p=o+Vector3(1.*sin(i*2.+k),i*2.8,.3*cos(i*2.))
		var s=1.-.14*i
		ellipse(b,p,4.4*s,3.2*s,.3,2.,0.,GLASS*1.1,1.,16,false)
		ellipse(b,p,5.2*s,4.*s,2.3,.6,0.,WHITE)
		for j in 7:b.box(p+Vector3(cos(j*.9+k)*4.4*s,3.2,sin(j*.9+k)*3.2*s),Vector3(1.,.7,.9),LEAF[(i+j)%4],Basis(Vector3.UP,j))
	Kit.glow(b,o+Vector3(0.,1.2,3.3),Vector3(3.4,1.5,.1),Color("ffe8c0"),Basis.IDENTITY,.5)
	c.light(o+Vector3(0.,2.,4.4),Color(1.,.92,.8)*.8)

# Cam kubbe: üçgen çıtalar, içinde palmiyeler ve çağlayan.
static func dome(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var r=minf(q.size.x*.5,q.size.y*.5)-1.
	var h=minf(high-.8,r*1.1)
	b.rod(o,o+Vector3.UP*.8,r+.5,WHITE,24)
	b.rod(o+Vector3.UP*.8,o+Vector3.UP*.9,r-.3,LEAF[2],24)
	for i in 16:
		var a=i*2.4
		var w=r*.8*sqrt((i+.5)/16.)
		var p=o+Vector3(cos(a)*w,.9,sin(a)*w)
		if i%3==0:
			b.rod(p,p+Vector3.UP*h*.5,.16,Color("8a6a48"),5)
			for j in 6:b.box(p+Vector3(cos(j*1.05)*.8,h*.5-.1,sin(j*1.05)*.8),Vector3(1.6,.1,.5),LEAF[j%4],Basis(Vector3.UP,-j*1.05)*Basis(Vector3.BACK,-.3))
		else:b.box(p+Vector3.UP*.5,Vector3(1.2,1.+.4*(i%2),1.1),LEAF[i%4],Basis(Vector3.UP,a))
	b.box(o+Vector3(0.,h*.3,-r*.2),Vector3(2.2,h*.56,1.6),Color("9a948a"))
	for j in 3:Kit.glow(b,o+Vector3(-.6+j*.6,h*.3,-r*.2+.86),Vector3(.44,h*.54,.1),Color("bfeaf4"),Basis.IDENTITY,.5)
	var ring=func(j:int,i:int)->Vector3:
		var f=j/4.*1.45
		var a=TAU*(i+.5*(j%2))/14.
		return o+Vector3(cos(a)*r*cos(f),.8+h*sin(f),sin(a)*r*cos(f))
	for j in 4:
		for i in 14:
			b.rod(ring.call(j,i),ring.call(j,i+1),.09,WHITE,4,-1.,false)
			b.rod(ring.call(j,i),ring.call(j+1,i),.09,WHITE,4,-1.,false)
			b.rod(ring.call(j,i+1),ring.call(j+1,i),.09,WHITE,4,-1.,false) if j%2==0 else b.rod(ring.call(j,i),ring.call(j+1,i+1),.09,WHITE,4,-1.,false)
	b.rod(o+Vector3.UP*(.6+h),o+Vector3.UP*(1.+h),.9,WHITE,14)
	b.box(o+Vector3(0.,1.5,r+.6),Vector3(3.6,3.,1.6),WHITE)
	Kit.glow(b,o+Vector3(0.,1.4,r+1.42),Vector3(2.4,2.2,.06),Color("bff0ff"),Basis.IDENTITY,.7)
	c.light(o+Vector3(0.,3.,r*.4),Color(.9,1.,.9)*1.2)
	c.light(o+Vector3(0.,2.4,r+3.),Color(.8,1.,1.))

static func fountain(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var r=minf(q.size.x,q.size.y)*.5-.8
	b.rod(o,o+Vector3.UP*.5,r,WHITE,22)
	b.rod(o+Vector3.UP*.5,o+Vector3.UP*.56,r-.5,Color("3fa8c0"),22)
	for i in 8:
		var a=TAU*i/8.
		var had=o+Vector3(cos(a)*r*.8,.6,sin(a)*r*.8)
		for j in 5:
			var u=(j+1)/5.
			var e=o+Vector3(cos(a)*r*.8*(1.-u),.6+high*.5*sin(u*PI*.62),sin(a)*r*.8*(1.-u))
			Kit.glow(b,(had+e)*.5,Vector3(.16,.16,had.distance_to(e)+.06),Color("c8f4ff"),Basis.looking_at((e-had).normalized(),Vector3.UP if absf((e-had).normalized().y)<.98 else Vector3.RIGHT),.7)
			had=e
	# Ortada cilalı halka heykel.
	for i in 16:
		var a=TAU*i/16.
		var e=TAU*(i+1)/16.
		var m=o+Vector3.UP*(high*.56+.6)
		b.rod(m+Vector3(cos(a),sin(a),.3*sin(a*2.+k))*high*.4,m+Vector3(cos(e),sin(e),.3*sin(e*2.+k))*high*.4,.24,PEARL*1.1,6)
	c.light(o+Vector3(0.,1.6,2.),Color(.6,1.,1.1))
	c.person(o+Vector3(r*.8,0.,r+.2),Basis.IDENTITY)

# Havaray: tek raylı kiriş, Y ayaklar, vagonlar; bazılarında durak.
static func line(c,q:Rect2,high:float,k:int):
	var p=q.get_center()
	var o=L.xyz(p)
	var w=q.size.x
	var y=clampf(high-3.8,3.6,5.8)
	var tone=LINE[k%3]
	for i in 5:
		var x=-w*.5+w*(i+.5)/5.
		var b=c.at(p+Vector2(x,0.))
		var f=o+Vector3(x,0.,0.)
		b.rod(f,f+Vector3.UP*(y-1.2),.55,WHITE,9,.42)
		b.box(f+Vector3.UP*(y-.8),Vector3(1.2,.9,1.7),WHITE)
		b.box(f+Vector3.UP*y,Vector3(w/5.+.02,.8,.9),PEARL)
		Kit.glow(b,f+Vector3(0.,y-.3,.47),Vector3(w/5.,.12,.05),tone,Basis.IDENTITY,1.)
		for j in 4:b.box(f+Vector3(cos(j*1.57)*1.,.3,sin(j*1.57)*1.),Vector3(.9,.7,.9),LEAF[(i+j)%4],Basis(Vector3.UP,j))
	# Dört vagonlu tren.
	var from=-w*.5+4.+(k%3)*4.
	for i in 4:
		var m=o+Vector3(from+i*6.,y+.4,0.)
		var b=c.at(p+Vector2(from+i*6.,0.))
		b.box(m+Vector3.UP*1.1,Vector3(5.7,1.8,2.2),WHITE)
		b.box(m+Vector3.UP*2.1,Vector3(5.3,.3,1.8),PEARL)
		for s in [-1.,1.]:b.box(m+Vector3(0.,.1,s*.8),Vector3(5.4,.9,.5),WHITE*.94)
		Kit.glow(b,m+Vector3(0.,1.4,1.12),Vector3(5.1,.8,.05),Color("7fd0ea"),Basis.IDENTITY,.5)
		b.box(m+Vector3(0.,.6,1.12),Vector3(5.7,.24,.06),tone)
		if i in [0,3]:
			var s=-1. if i==0 else 1.
			b.quad(m+Vector3(s*2.85,2.,1.1),m+Vector3(s*2.85,.2,1.1),m+Vector3(s*4.4,.2,.7),m+Vector3(s*3.4,2.,.7),WHITE*.97) if s>0. else b.quad(m+Vector3(s*3.4,2.,.7),m+Vector3(s*4.4,.2,.7),m+Vector3(s*2.85,.2,1.1),m+Vector3(s*2.85,2.,1.1),WHITE*.97)
			b.box(m+Vector3(s*3.3,1.,0.),Vector3(1.6,1.5,1.5),WHITE)
			Kit.glow(b,m+Vector3(s*4.1,.8,0.),Vector3(.14,.3,1.2),Color("fff6d8"),Basis.IDENTITY,1.)
	if k%2==0:
		var m=o+Vector3(w*.26,0.,3.4)
		var b=c.at(p+Vector2(w*.26,3.4))
		b.box(m+Vector3.UP*(y+.1),Vector3(11.,.3,2.6),WHITE)
		for s in [-1.,1.]:b.rod(m+Vector3(s*4.4,0.,.4),m+Vector3(s*4.4,y,.4),.3,WHITE,8)
		for i in 9:b.box(m+Vector3(-5.6+i*.0,0.,0.)+Vector3(-.6-i*.5,y-.3-i*y/9.,0.),Vector3(.6,.16,1.8),PEARL)
		b.box(m+Vector3(0.,y+.7,1.2),Vector3(11.,1.,.06),GLASS*1.2)
		for i in 3:c.person(m+Vector3(-3.+i*2.6,y+.26,.2),Basis.IDENTITY)
	c.light(o+Vector3(0.,y+.6,3.4),tone.lerp(Color.WHITE,.6))
