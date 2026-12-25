extends RefCounted
# Kaya kulelerinin tepesindeki manastırlar: ip köprüler, sepetli makaralar, çan kuleleri, altın
# tepeli kümbetler, dua bayrakları, dua çarkları, taş basamaklar, keçiler.
const Kit=preload("res://world/kit.gd")
const L=preload("res://world/land.gd")
const Resort=preload("res://race/sites/resort.gd")
const Balloons=preload("res://race/sites/balloons.gd")
const ROCK:=[Color("8f7a66"),Color("a18a70"),Color("7d6c60")]
const CREAM:=Color("e6dcc4")
const TILE:=Color("b2543a")
const GOLD:=Color("e2b448")
const WOOD:=Color("6a4a34")
const FLAGS:=[Color("3f78b8"),Color("f0ece0"),Color("c8402f"),Color("4f9a58"),Color("e8b83a")]

static func build(c):
	var track=c.track
	# Yol kenarında alçak kuleler: keşiş hücreleri yarış kadrajında kalır.
	c.beside([9.,8.],14,1.8,func(q,room,k):
		if room<5.4 or Resort.rise(q)>4.:return false
		hermit(c,q,minf(room,10.5),k)
		return true,.22,41)
	c.beside([28.,15.],3,3.,func(q,room,k):
		if room<12. or Resort.rise(q)>7.:return false
		twins(c,q,minf(room,24.),k)
		return true,.35,61)
	c.beside([15.,14.],6,3.,func(q,room,k):
		if room<11. or Resort.rise(q)>6.:return false
		pillar(c,q,minf(room,25.),k)
		return true,.1,61)
	c.beside([14.,13.],3,2.8,func(q,room,k):
		if room<8. or Resort.rise(q)>3.6:return false
		stupa(c,q,minf(room,14.),k)
		return true,.7,41)
	c.beside([17.,12.],3,2.8,func(q,room,k):
		if room<7. or Resort.rise(q)>3.6:return false
		chapel(c,q,minf(room,12.),k)
		return true,.9,41)
	c.beside([9.,8.],5,2.6,func(q,room,k):
		if room<4.6 or Resort.rise(q)>3.:return false
		if k%2==0:bell(c,q,minf(room,7.))
		else:garden(c,q,k)
		return true,.5)
	var n=[0]
	c.pack([[14.,13.],[9.,8.]],2.8,3.,.06,func(q,room):
		if room<3. or track.beyond(q.get_center())>30. or n[0]>90 or Resort.rise(q)>4.6:return false
		n[0]+=1
		if q.size.x>12.:
			if room>13.:pillar(c,q,minf(room,24.),n[0])
			elif room>8. and Resort.rise(q)<3.4:stupa(c,q,minf(room,12.),n[0])
			else:return false
		elif n[0]%3==0:goats(c,q)
		elif n[0]%3==1 and room>4.6:bell(c,q,minf(room,7.))
		else:garden(c,q,n[0])
		return true)
	c.along_road(24.,1.3,func(p,out,_i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,.6):return
		var b=c.at(q)
		b.box(p+Vector3.UP*.5,Vector3(.9,1.6,.9),ROCK[1])
		b.box(p+Vector3.UP*1.4,Vector3(1.1,.2,1.1),ROCK[2])
		Kit.glow(b,p+Vector3.UP*1.9,Vector3(.56,.8,.56),Color("ffc870"),Basis.IDENTITY,.6)
		b.rod(p+Vector3.UP*2.3,p+Vector3.UP*2.9,.7,TILE,4,.05)
		c.light(p-out*.8+Vector3.UP*2.4,Color(1.,.76,.44))
		c.busy.append([q,.8]))
	c.along_road(9.,2.1,func(p,out,i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,1.2):return
		var b=c.at(q)
		var t=Basis(Vector3.UP.cross(out),Vector3.UP,out)
		match i%4:
			0,2:
				# Dua bayrakları: iki direk arası ip.
				var a=p-t.x*3.2
				var e=p+t.x*3.2
				if not c.empty(Vector2(a.x,a.z),.4) or not c.empty(Vector2(e.x,e.z),.4):return
				strings(b,L.xyz(Vector2(a.x,a.z),3.2),L.xyz(Vector2(e.x,e.z),3.2),i,true)
				c.busy.append([Vector2(a.x,a.z),.4])
				c.busy.append([Vector2(e.x,e.z),.4])
			1:wheels(b,p,t)
			_:
				for k in 2:monk(b,p+t*Vector3(k*1.1-.5,0.,.2*k),i+k)
		c.busy.append([q,1.5]))
	c.sponsors(140.,1.3)

static func monk(b,p:Vector3,k:int):
	b.rod(p,p+Vector3.UP*1.3,.36,[Color("a03a2c"),Color("d88a2e")][k%2],7,.2)
	b.box(p+Vector3(0.,1.,.2),Vector3(.5,.2,.2),Color("e0a83e"))
	b.box(p+Vector3.UP*1.5,Vector3(.28,.32,.28),Color("c98f68"))

# İki uç arası sarkan ip, üstünde beş renk bayrak.
static func strings(b,a:Vector3,e:Vector3,k:int,poles:=false):
	if poles:
		for p in [a,e]:b.rod(p-Vector3.UP*3.4,p+Vector3.UP*.2,.09,WOOD,5)
	var n=maxi(5,int(a.distance_to(e)/.62))
	var side=(e-a).normalized()
	var t=Basis(side,Vector3.UP,side.cross(Vector3.UP)).orthonormalized()
	var had=a
	for i in n:
		var u=(i+1.)/n
		var p=a.lerp(e,u)-Vector3.UP*a.distance_to(e)*.13*sin(PI*u)
		b.rod(had,p,.025,Color("e8e0d0"),3,-1.,false)
		b.box((had+p)*.5-Vector3.UP*.3,Vector3(.42,.5,.03),FLAGS[(i+k)%5],t*Basis(Vector3.RIGHT,.25*sin(i*1.7)))
		had=p

# Dönen dua çarkları: tahta çatının altında dizili pirinç silindirler.
static func wheels(b,p:Vector3,t:Basis):
	b.box(p+Vector3.UP*.3,Vector3(4.,.6,.9),ROCK[1],t)
	for s in [-1.9,1.9]:b.box(p+t*Vector3(s,1.4,0.),Vector3(.2,2.4,.2),Color("a03a2c"),t)
	for i in 5:
		var o=p+t*Vector3(-1.4+i*.7,.7,0.)
		b.rod(o,o+Vector3.UP*1.1,.27,GOLD if i%2==0 else Color("c8842e"),9)
		for y in [.3,.75]:b.rod(o+Vector3.UP*y,o+Vector3.UP*(y+.1),.29,Color("8a3a2c"),9,-1.,false)
	for s in [-1.,1.]:b.box(p+t*Vector3(0.,2.8,s*.4),Vector3(4.6,.12,1.1),TILE*(1. if s>0. else .86),t*Basis(Vector3.RIGHT,s*.5))

# Kaya kulesi: üst üste düzensiz halkalar, yatık katmanlar, çatlaklarda çalılar. Tepesini döndürür.
static func stack(c,p:Vector2,r:float,high:float,k:int)->Vector3:
	var b=c.at(p)
	var o=L.xyz(p,-1.2)
	var n=11
	var rows=maxi(5,int(high/1.7))
	var seam=[]
	for i in n:seam.append([.86+.2*sin(i*2.3+k*1.9)+.08*sin(i*4.1+k),sin(i*1.7+k)*.5])
	var had=[]
	var col=ROCK[k%3]
	var was=b.tag
	b.tag=Vector2(3.,.4)
	for j in rows+1:
		var u=j/float(rows)
		var w=r*(1.3-.42*u+.1*sin(j*1.9+k)+(.12 if j==rows else 0.))
		var ring=[]
		for i in n:
			var a=TAU*i/n
			ring.append(o+Vector3(cos(a)*w*seam[i][0],(high+1.2)*u+(.0 if j==rows else seam[i][1]*.5),sin(a)*w*seam[i][0]*.9))
		if j>0:
			for i in n:b.quad(ring[i],ring[(i+1)%n],had[(i+1)%n],had[i],col*(.84+.1*((j*2+i)%4)+(.08 if j%3==0 else 0.)))
		had=ring
	var top=o+Vector3.UP*(high+1.2)
	b.tag=was
	for i in n:b.tri(had[(i+1)%n],had[i],top,Color("7f9150")*(1. if i%2==0 else .92))
	for i in 7:
		var a=PI*.1+i*.42
		var y=high*(.2+.09*i)
		var e=o+Vector3(cos(a)*r*1.08,y+1.2,sin(a)*r)
		for m in 2:b.box(e+Vector3(m*.4,.1*m,0.),Vector3(.8,.5,.7),Color("6f8a48")*(1.-.12*m),Basis(Vector3.UP,i+m))
	return top

# Tek hücreli alçak kule: tahta balkon, merdiven, tepeden inen bayrak ipi.
static func hermit(c,q:Rect2,high:float,k:int):
	var p=q.get_center()+Vector2(0.,-.4)
	var h=high-3.6
	var top=stack(c,p,2.7,h,k)
	var b=c.at(p)
	var s=Vector3(3.,2.,2.5)
	cell(b,top+Vector3(0.,.1,-.2),s,k,k%3==0)
	if k%3!=0:
		for e in [-1.,1.]:b.box(top+Vector3(0.,2.7,-.2+e*.75),Vector3(3.8,.16,1.9),TILE*(1. if e>0. else .84),Basis(Vector3.RIGHT,e*.5))
		b.box(top+Vector3(0.,3.12,-.2),Vector3(3.9,.2,.24),TILE*.7)
	for x in [-.8,.7]:Kit.glow(b,top+Vector3(x,1.1,1.08),Vector3(.5,.8,.06),Color("ffce80"),Basis.IDENTITY,.6)
	b.box(top+Vector3(0.,.1,1.9),Vector3(4.2,.16,1.5),WOOD)
	for i in 5:b.rod(top+Vector3(-2.+i,.1,2.6),top+Vector3(-2.+i,.9,2.6),.05,WOOD,4)
	b.rod(top+Vector3(-2.1,.9,2.6),top+Vector3(2.1,.9,2.6),.05,WOOD,4)
	var foot=L.xyz(p+Vector2(1.2,4.1))
	var up=top+Vector3(1.2,.1,2.7)
	for e in [-.3,.3]:b.rod(foot+Vector3(e,0.,0.),up+Vector3(e,0.,0.),.06,WOOD,4)
	for i in 9:b.box(foot.lerp(up,(i+.5)/9.),Vector3(.6,.07,.1),WOOD*1.2)
	var way=-1. if k%2==0 else 1.
	strings(b,top+Vector3(way*1.6,2.4,.8),L.xyz(p+Vector2(way*4.1,3.4),.4),k)
	monk(b,foot+Vector3(-1.4,0.,.2),k)
	c.light(top+Vector3(0.,1.,3.6),Color(1.,.8,.5))

# Sivri kiremit damlı küçük yapı; bütün manastır bunlardan kurulur.
static func cell(b,o:Vector3,s:Vector3,k:int,dome:=false):
	b.box(o+Vector3.UP*(s.y*.5-.4),Vector3(s.x,s.y+.8,s.z),CREAM*(1.-.05*(k%3)))
	b.box(o+Vector3(0.,s.y-.16,0.),Vector3(s.x+.24,.24,s.z+.24),Color("c98a5a"))
	if dome:
		b.rod(o+Vector3.UP*s.y,o+Vector3.UP*(s.y+s.x*.24),s.x*.4,CREAM,10)
		Balloons.lathe(b,o+Vector3.UP*(s.y+s.x*.24),[[0.,s.x*.48],[s.x*.2,s.x*.44],[s.x*.38,s.x*.28],[s.x*.46,.04]],10,func(i,_r):return TILE*(1. if i%2==0 else .88))
		b.rod(o+Vector3.UP*(s.y+s.x*.68),o+Vector3.UP*(s.y+s.x*.68+1.),.07,GOLD,4)
		b.box(o+Vector3.UP*(s.y+s.x*.68+.7),Vector3(.5,.1,.1),GOLD)
	else:
		var h=Vector2(s.x*.5+.35,s.z*.5+.35)
		var peak=s.y+minf(s.x,s.z)*.36
		var e=[o+Vector3(-h.x,s.y,h.y),o+Vector3(h.x,s.y,h.y),o+Vector3(h.x,s.y,-h.y),o+Vector3(-h.x,s.y,-h.y)]
		var x=maxf(0.,h.x-h.y)
		var m=[o+Vector3(-x,peak,0.),o+Vector3(x,peak,0.)]
		b.quad(e[0],m[0],m[1],e[1],TILE*1.08)
		b.quad(e[2],m[1],m[0],e[3],TILE*.84)
		b.tri(e[1],m[1],e[2],TILE*.96)
		b.tri(e[3],m[0],e[0],TILE*.9)
	var n=maxi(1,int(s.x/1.5))
	for y in maxi(1,int(s.y/2.1)):
		for i in n:
			var w=o+Vector3(-s.x*.5+s.x*(i+.5)/n,1.2+y*2.,s.z*.5+.03)
			b.box(w,Vector3(.72,1.1,.05),WOOD)
			Kit.glow(b,w+Vector3(0.,0.,.03),Vector3(.5,.86,.04),Color("ffd084"),Basis.IDENTITY,.3)

static func abbey(c,b,o:Vector3,r:float,room:float,k:int):
	var h=clampf(room,3.6,7.)
	cell(b,o+Vector3(-r*.34,0.,-r*.2),Vector3(r*.9,h*.56,r*.8),k)
	cell(b,o+Vector3(r*.4,0.,-r*.24),Vector3(r*.62,h*.44,r*.62),k+1,true)
	cell(b,o+Vector3(r*.06,0.,r*.34),Vector3(r*.66,h*.3,r*.5),k+2)
	# Çan kulesi.
	var t=o+Vector3(-r*.62,0.,r*.3)
	b.box(t+Vector3.UP*h*.38,Vector3(1.3,h*.76+.8,1.3),CREAM)
	for s in [-.45,.45]:
		for z in [-.45,.45]:b.box(t+Vector3(s,h*.76+.5,z),Vector3(.26,1.2,.26),CREAM*.94)
	b.rod(t+Vector3.UP*(h*.76+.3),t+Vector3.UP*(h*.76+.9),.34,GOLD,7,.16)
	b.rod(t+Vector3.UP*(h*.76+1.1),t+Vector3.UP*(h*.76+2.),1.05,TILE,4,.05)
	# Ahşap cumba, kayanın dışına taşar.
	var f=o+Vector3(r*.5,.3,r*.66)
	b.box(f+Vector3.UP*.7,Vector3(1.9,1.5,1.3),WOOD*1.2)
	b.box(f+Vector3(0.,1.6,0.),Vector3(2.3,.16,1.7),TILE)
	Kit.glow(b,f+Vector3(0.,.8,.67),Vector3(1.3,.7,.05),Color("ffd084"),Basis.IDENTITY,.4)
	for s in [-.7,.7]:b.rod(f+Vector3(s,-.05,.5),f+Vector3(s,-1.4,-.5),.09,WOOD,4)
	c.light(o+Vector3(0.,2.4,r+.6),Color(1.,.74,.42))

static func pillar(c,q:Rect2,high:float,k:int):
	var p=q.get_center()
	var b=c.at(p)
	var r=minf(q.size.x,q.size.y)*.4
	var h=high*.66
	var top=stack(c,p,r,h,k)
	abbey(c,b,top-Vector3.UP*.1,r*.96,high-h-1.4,k)
	# Kayaya oyulmuş zikzak merdiven ve sepetli makara.
	var had=L.xyz(p+Vector2(r*1.2,r*1.05),.2)
	for i in 5:
		var u=(i+1)/5.
		var e=top+Vector3((r*.9 if i%2==1 else -r*.2)*(1.-.1*i),-h*(1.-u),r*(1.24-.26*u))
		var d=(e-had).normalized()
		b.box((had+e)*.5,Vector3(.7,.22,had.distance_to(e)+.3),ROCK[1]*1.2,Basis(Vector3.UP.cross(d).normalized(),d.cross(Vector3.UP.cross(d).normalized()),d))
		b.rod(had+Vector3.UP*.8,e+Vector3.UP*.8,.05,WOOD,4)
		had=e
	var a=top+Vector3(-r*.9,1.6,r*.5)
	b.rod(a+Vector3(1.2,-1.4,0.),a,.12,WOOD,5)
	b.rod(a,a-Vector3.UP*h*.5,.04,Color("d8c8a0"),3)
	b.rod(a-Vector3.UP*(h*.5+.7),a-Vector3.UP*h*.5,.4,Color("a8804a"),8,.55)

# İki kule, arasında ip köprü ve bayraklar.
static func twins(c,q:Rect2,high:float,k:int):
	var p=q.get_center()
	var b=c.at(p)
	var r=minf(q.size.y*.42,5.4)
	var tops=[]
	for s in [-1.,1.]:
		var at=p+Vector2(s*(q.size.x*.5-r*1.1),0.)
		var h=high*(.68 if s<0. else .5)
		var top=stack(c,at,r*(1. if s<0. else .86),h,k+int(s)+2)
		abbey(c,b,top-Vector3.UP*.1,r*(.94 if s<0. else .8),high-h-1.4,k+int(s)+1)
		tops.append(top)
	var a:Vector3=tops[0]+Vector3(r*.8,-.2,r*.3)
	var e:Vector3=tops[1]+Vector3(-r*.7,-.2,r*.3)
	var had=a
	for i in 12:
		var u=(i+1)/12.
		var o=a.lerp(e,u)-Vector3.UP*1.2*sin(PI*u)
		var d=(o-had).normalized()
		b.box((had+o)*.5,Vector3(had.distance_to(o)*.8,.12,1.3),WOOD*(1.2 if i%2==0 else 1.36),Basis(d,Vector3.BACK.cross(d),Vector3.BACK))
		for z in [-.65,.65]:
			b.rod(had+Vector3(0.,.9,z),o+Vector3(0.,.9,z),.05,Color("d8c8a0"),4)
			b.rod(o+Vector3(0.,0.,z),o+Vector3(0.,.9,z),.03,Color("d8c8a0"),3)
		had=o
	strings(b,a+Vector3(0.,3.,.4),e+Vector3(0.,3.,.4),k)

# Beyaz kümbet: basamaklı kaide, boyalı gözler, altın külah.
static func stupa(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=c.pad(q)-Vector3.UP*.3
	var s=minf(high/12.,1.15)
	var white=Color("f2eee2")
	b.box(o-Vector3.UP*1.,Vector3(11.,2.4,10.)*Vector3(s,1.,s),ROCK[1])
	for i in 3:b.box(o+Vector3.UP*(.5+.7*i)*s,Vector3(9.6-1.5*i,.7,8.8-1.4*i)*s,white*(1.-.05*(i%2)))
	Balloons.lathe(b,o+Vector3.UP*2.2*s,[[0.,2.9*s],[1.2*s,3.1*s],[2.4*s,2.5*s],[3.1*s,1.3*s],[3.2*s,.1]],16,func(i,_r):return white*(1. if i%2==0 else .95))
	for i in 16:
		var a=TAU*i/16.
		b.box(o+Vector3(cos(a)*3.1*s,3.2*s,sin(a)*3.1*s),Vector3(.5,.5,.5)*s,FLAGS[i%5],Basis(Vector3.UP,-a))
	var h=o+Vector3.UP*6.*s
	b.box(h,Vector3(2.,1.7,2.)*s,GOLD)
	for x in [-.46,.46]:
		b.box(h+Vector3(x*s,.12*s,1.02*s),Vector3(.62,.34,.06)*s,Color("f6f2e8"))
		b.box(h+Vector3(x*s,.12*s,1.05*s),Vector3(.24,.3,.06)*s,Color("26303c"))
		b.box(h+Vector3(x*s,.44*s,1.04*s),Vector3(.7,.1,.06)*s,Color("a03a2c"))
	for i in 7:b.rod(h+Vector3.UP*(.85+i*.4)*s,h+Vector3.UP*(1.25+i*.4)*s,(1.1-.13*i)*s,GOLD*(1. if i%2==0 else .82),10,(1.-.13*i)*s)
	b.rod(h+Vector3.UP*3.7*s,h+Vector3.UP*4.9*s,.14*s,GOLD,5,.03)
	var tip=h+Vector3.UP*4.*s
	for e in [Vector2(-5.2,4.4),Vector2(5.2,4.4),Vector2(-5.2,-3.6),Vector2(5.2,-3.6)]:strings(b,tip,o+Vector3(e.x*s,.9,e.y*s),k)
	for i in 3:monk(b,o+Vector3(-2.+i*1.7,.3,5.1*s),i+k)
	c.light(o+Vector3(0.,3.,5.6*s),Color(1.,.82,.56))

# Yol kenarı kilisesi: avlu duvarı, kubbeler, sütunlu revak.
static func chapel(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=c.pad(q)-Vector3.UP*.2
	var s=minf(high/9.,1.2)
	b.box(o-Vector3.UP*1.2,Vector3(q.size.x-1.,2.5,q.size.y-1.),ROCK[1])
	cell(b,o+Vector3(-1.6,0.,-1.6),Vector3(6.4*s,4.4*s,5.*s),k,true)
	cell(b,o+Vector3(4.,0.,-1.8),Vector3(4.4*s,3.*s,4.2*s),k+1)
	cell(b,o+Vector3(-6.2,0.,-1.6),Vector3(2.4,5.8*s,2.4),k+2,true)
	for i in 5:
		var x=-4.+i*2.
		b.box(o+Vector3(x,1.1,2.),Vector3(.34,2.3,.34),CREAM)
		if i<4:b.box(o+Vector3(x+1.,2.1,2.),Vector3(1.7,.3,.3),CREAM*.94)
	b.box(o+Vector3(0.,2.6,1.5),Vector3(9.,.18,1.9),TILE,Basis(Vector3.RIGHT,.24))
	for i in 9:
		if i==4:continue
		b.box(o+Vector3(-6.4+i*1.6,.5,4.6),Vector3(1.5,1.1+.12*(i%2),.5),ROCK[(i+k)%3]*1.1)
	Kit.lamp(b,o+Vector3(5.6,0.,3.),Vector3.LEFT,3.6,.8,WOOD)
	for e in [Vector2(3.2,3.),Vector2(-4.4,3.)]:
		b.rod(o+Vector3(e.x,0.,e.y),o+Vector3(e.x,1.6,e.y),.14,WOOD,5)
		b.rod(o+Vector3(e.x,.8,e.y),o+Vector3(e.x,4.4,e.y),.7,Color("44603a"),7,.06)
	c.light(o+Vector3(0.,2.6,4.),Color(1.,.76,.46))

static func bell(c,q:Rect2,high:float):
	var b=c.at(q.get_center())
	var o=c.pad(q)-Vector3.UP*.2
	var h=high-2.
	b.box(o-Vector3.UP*.8,Vector3(6.4,2.,5.2),ROCK[0])
	for x in [-2.1,2.1]:
		for z in [-1.5,1.5]:b.box(o+Vector3(x,h*.5,z),Vector3(.36,h,.36),Color("a03a2c"))
	b.box(o+Vector3(0.,h,0.),Vector3(5.2,.36,.4),WOOD)
	b.rod(o+Vector3.UP*(h*.3),o+Vector3.UP*(h*.72),1.1,Color("b88a3a"),12,.86)
	b.rod(o+Vector3.UP*(h*.72),o+Vector3.UP*(h*.86),.86,Color("c89a48"),12,.3)
	for y in [.34,.6]:b.rod(o+Vector3.UP*h*y,o+Vector3.UP*(h*y+.12),1.13,Color("8a6428"),12,-1.,false)
	b.rod(o+Vector3(2.8,h*.5,1.2),o+Vector3(.9,h*.46,.6),.2,WOOD,6)
	cell(b,o+Vector3.UP*(h+.1),Vector3(4.6,.2,3.6),0)
	b.quad(o+Vector3(-3.,h+.2,2.4),o+Vector3(0.,h+1.9,0.),o+Vector3(0.,h+1.9,0.),o+Vector3(3.,h+.2,2.4),TILE*1.1)
	monk(b,o+Vector3(2.9,.2,2.2),1)
	c.light(o+Vector3(0.,1.6,2.8),Color(1.,.8,.5)*.8)

# Taş bahçesi: istiflenmiş çakıl kuleleri, buhurdan, selviler.
static func garden(c,q:Rect2,k:int):
	var rng=c.rng
	for i in 5:
		var p=q.position+q.size*Vector2(.16+.17*i,.3+.4*((i+k)%2))
		var b=c.at(p)
		var y=0.
		var o=L.xyz(p)
		for j in 4+(i+k)%3:
			var r=.74-.12*j
			if r<.14:break
			b.box(o+Vector3(rng.randf_range(-.07,.07),y+r*.36,0.),Vector3(r*1.7,r*.72,r*1.4),ROCK[(i+j)%3]*1.16,Basis(Vector3.UP,i+j*1.3))
			y+=r*.7
	var m=q.get_center()
	var b=c.at(m)
	var o=L.xyz(m)
	b.rod(o,o+Vector3.UP*.8,.7,Color("7a5a3a"),8,.5)
	b.rod(o+Vector3.UP*.8,o+Vector3.UP*1.4,.5,GOLD,9,1.)
	Kit.glow(b,o+Vector3.UP*1.44,Vector3(.9,.12,.9),Color("ff9a4a"),Basis.IDENTITY,.8)
	c.vents.append([o+Vector3.UP*1.6,.22])
	c.light(o+Vector3(0.,2.,1.),Color(1.,.66,.36)*.6)

static func goats(c,q:Rect2):
	var rng=c.rng
	for i in 5:
		var p=q.position+q.size*Vector2(rng.randf_range(.1,.9),rng.randf_range(.1,.9))
		var b=c.at(p)
		var o=L.xyz(p)
		var t=Basis(Vector3.UP,rng.randf()*TAU)
		var col=[Color("ece6d8"),Color("7a5a44"),Color("3a3432")][i%3]
		b.box(o+Vector3.UP*.75,Vector3(1.1,.5,.44),col,t)
		b.box(o+t*Vector3(.68,1.12,0.),Vector3(.42,.34,.26),col,t)
		for s in [-.09,.09]:b.rod(o+t*Vector3(.6,1.28,s),o+t*Vector3(.3,1.66,s*1.8),.05,Color("c8b890"),4,.02)
		for x in [-.4,.4]:
			for z in [-.15,.15]:b.box(o+t*Vector3(x,.26,z),Vector3(.11,.54,.11),col*.8,t)
