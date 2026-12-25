extends RefCounted
# Kanallar şehri: dar cepheli, basamak çatılı evler, önlerinde su, kayık evler, kemer köprüler,
# açılan ak köprü, yel değirmeni, lale tezgâhları, bisikletler, sararmış kıyı ağaçları.
const Kit=preload("res://world/kit.gd")
const L=preload("res://world/land.gd")
const Oldtown=preload("res://race/sites/oldtown.gd")
const WALL:=[Color("9c4a3a"),Color("7a3f34"),Color("c9a070"),Color("4f5f5a"),Color("d8c8a8"),Color("6a4a3c"),Color("a8603c"),Color("3f4a58")]
const TRIM:=Color("f0ebe0")
const WATER:=Color("3a5f66")
const STONE:=Color("8f8a82")
const LEAF:=[Color("d89a2e"),Color("c8702a"),Color("b8502a"),Color("e0b84a")]
const TULIP:=[Color("d8322f"),Color("f0b63e"),Color("e87ab0"),Color("f4efe6"),Color("8a55b8")]

static func build(c):
	var rng=c.rng
	var track=c.track
	c.beside([16.,15.],2,2.6,func(q,room,k):
		if room<13.:return false
		if k==0:mill(c,q,minf(room,19.))
		else:clock(c,q,minf(room,24.))
		return true,.3,61)
	c.beside([30.,19.],7,2.4,func(q,room,k):
		if room<9.:return false
		canal(c,q,minf(room,14.),k)
		return true,.2,31)
	c.beside([20.,19.],6,2.4,func(q,room,k):
		if room<9.:return false
		canal(c,q,minf(room,13.),k+3)
		return true,.7,31)
	c.beside([15.,9.],12,2.2,func(q,room,_k):
		if room<7.:return false
		row(c,L.xyz(q.get_center()),q.size.x-.6,q.size.y-1.4,minf(room,13.))
		return true,.45)
	c.beside([9.,7.],8,2.2,func(q,room,k):
		if room<3.2:return false
		tulips(c,q,k)
		return true,.9)
	c.pack([[30.,19.],[20.,19.],[15.,9.],[10.,8.]],2.6,1.1,.72,func(q,room):
		if room<3.4 or track.beyond(q.get_center())>40.:return false
		if q.size.y>18.:
			if room<8.:return false
			canal(c,q,minf(room,14.),rng.randi()%9)
		elif room>7.:row(c,L.xyz(q.get_center()),q.size.x-.6,q.size.y-1.4,minf(room,13.))
		elif q.size.x<12.:tulips(c,q,rng.randi()%6)
		else:return false
		return true)
	c.along_road(17.,1.3,func(p,out,_i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,.5):return
		c.light(Oldtown.lantern(c.at(q),p,-out),Color(1.,.76,.44))
		c.busy.append([q,.7]))
	c.along_road(9.,2.1,func(p,out,i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,1.1):return
		var b=c.at(q)
		var t=Basis(Vector3.UP.cross(out),Vector3.UP,out)
		match i%5:
			0,3:
				if track.beyond(q+Vector2(0.,1.4))>1.8 and track.beyond(q-Vector2(0.,3.))>-.4:tree(b,p,rng.randf_range(4.2,5.6),i,rng)
				else:tub(b,p,i)
			1:
				for k in 3:bike(b,p+t*Vector3(k*.6-.6,0.,.1),t*Basis(Vector3.UP,PI*.5+.1),[Color("2b2f36"),Color("c8372d"),Color("2f6f8f")][(i+k)%3])
			2:tub(b,p,i)
			_:
				for k in 2:c.person(p+t*Vector3(k-.5,0.,.2),Basis(t.x,Vector3.UP,-out))
		c.busy.append([q,1.3]),true)
	c.sponsors(120.,1.3)

static func tub(b,p:Vector3,k:int):
	b.rod(p,p+Vector3.UP*.6,.7,Color("7a5236"),9,.8)
	for i in 9:
		var a=i*2.4
		var q=p+Vector3(cos(a)*.5*sqrt(i/9.),.6,sin(a)*.5*sqrt(i/9.))
		b.rod(q,q+Vector3.UP*.4,.03,Color("4f8a4a"),3)
		b.box(q+Vector3.UP*.5,Vector3(.18,.26,.18),TULIP[(k+int(i/3.))%5],Basis(Vector3.UP,a))

static func tree(b,p:Vector3,high:float,k:int,rng):
	b.rod(p,p+Vector3.UP*high*.55,.16,Color("4a3a30"),6,.1)
	for i in 6:
		var a=i*2.1
		var r=high*rng.randf_range(.15,.22)
		var o=p+Vector3(cos(a)*r*.9,high*(.62+.07*(i%3)),sin(a)*r*.9)
		b.rod(o-Vector3.UP*r*.8,o,r*.6,LEAF[(k+i)%4]*.9,7,r,false)
		b.rod(o,o+Vector3.UP*r*.9,r,LEAF[(k+i)%4],7,r*.3)
	for i in 7:b.box(p+Vector3(rng.randf_range(-1.4,1.4),.04,rng.randf_range(-1.2,1.2)),Vector3(.3,.04,.24),LEAF[i%4],Basis(Vector3.UP,i))

static func bike(b,p:Vector3,t:Basis,col:Color):
	for x in [-.5,.5]:
		for i in 8:
			var a=TAU*i/8.
			var e=TAU*(i+1)/8.
			b.rod(p+t*Vector3(x+cos(a)*.32,.34+sin(a)*.32,0.),p+t*Vector3(x+cos(e)*.32,.34+sin(e)*.32,0.),.03,Kit.DARK,3,-1.,false)
	for s in [[-.5,.34,-.1,.74],[-.1,.74,.36,.8],[.36,.8,-.04,.34],[-.5,.34,-.04,.34],[.5,.34,.34,1.]]:b.rod(p+t*Vector3(s[0],s[1],0.),p+t*Vector3(s[2],s[3],0.),.035,col,3)
	b.box(p+t*Vector3(-.12,.84,0.),Vector3(.26,.07,.14),Kit.DARK,t)
	b.box(p+t*Vector3(.32,1.02,0.),Vector3(.07,.06,.5),Kit.DARK,t)

# Bitişik dar evler; her birinin tepesi başka.
static func row(c,o:Vector3,w:float,d:float,high:float):
	var rng=c.rng
	var b=c.at(Vector2(o.x,o.z))
	var n=maxi(2,roundi(w/4.6))
	var s=w/n
	for i in n:
		var p=o+Vector3(-w*.5+s*(i+.5),0.,0.)
		var top=high*rng.randf_range(.8,1.)
		var gable=s*rng.randf_range(.5,.66)
		var h=top-gable
		var col=WALL[rng.randi()%8]*rng.randf_range(.94,1.05)
		b.box(p+Vector3.UP*h*.5,Vector3(s-.06,h,d),col)
		# Arkaya uzanan dik dam.
		for e in [-1.,1.]:b.quad(p+Vector3(e*s*.5,h,-d*.5),p+Vector3(0.,h+gable*.86,-d*.5),p+Vector3(0.,h+gable*.86,d*.5-.2),p+Vector3(e*s*.5,h,d*.5-.2),Color("8a4a38")*(1. if e>0. else .86)*rng.randf_range(.92,1.05))
		b.tri(p+Vector3(-s*.5,h,-d*.5),p+Vector3(0.,h+gable*.86,-d*.5),p+Vector3(s*.5,h,-d*.5),col*.9)
		var f=p+Vector3(0.,0.,d*.5)
		match rng.randi()%3:
			0:
				for k in 5:
					b.box(f+Vector3(0.,h+gable*(k+.5)/5.,-.16),Vector3((s-.1)*(1.-k/5.),gable/5.,.4),col)
					b.box(f+Vector3(0.,h+gable*(k+1)/5.,-.14),Vector3((s-.1)*(1.-k/5.)+.1,.12,.5),TRIM)
			1:
				for k in 6:b.box(f+Vector3(0.,h+gable*(k+.5)/6.,-.16),Vector3((s-.1)*[1.,.78,.56,.48,.44,.4][k],gable/6.+.01,.4),col)
				b.rod(f+Vector3(0.,h+gable,-.36),f+Vector3(0.,h+gable,.06),s*.22,TRIM,10)
				for e in [-1.,1.]:b.rod(f+Vector3(e*s*.36,h+.3,-.3),f+Vector3(e*s*.36,h+.3,.08),.34,TRIM,9)
			_:
				b.tri(f+Vector3(-s*.48,h,.02),f+Vector3(0.,h+gable,.02),f+Vector3(s*.48,h,.02),col)
				for e in [-1.,1.]:b.rod(f+Vector3(e*s*.5,h,0.),f+Vector3(0.,h+gable,0.),.12,TRIM,4)
		# Kaldırma kancası.
		b.box(f+Vector3(0.,h+gable*.62,.4),Vector3(.12,.12,.9),Color("4a3a30"))
		var rows=maxi(1,int((h-2.6)/1.9))
		for r in rows:
			for k in 3 if s>4.4 else 2:
				var x=(k-(1. if s>4.4 else .5))*s*.29
				var q=f+Vector3(x,3.5+r*1.9,.03)
				b.box(q,Vector3(.86,1.36,.06),TRIM)
				Kit.glow(b,q+Vector3(0.,0.,.04),Vector3(.64,1.14,.05),Color("ffd08a") if rng.randf()<.6 else Color("4a5f6a"),Basis.IDENTITY,.35)
				b.box(q+Vector3(0.,0.,.08),Vector3(.07,1.14,.03),TRIM)
		b.box(f+Vector3(0.,2.5,.04),Vector3(s-.1,.14,.14),TRIM)
		var door=1. if i%2==0 else -1.
		b.box(f+Vector3(door*s*.26,1.05,.05),Vector3(1.,2.1,.08),[Color("23503f"),Color("8a2f2a"),Color("23407a"),Color("c9a24a")][rng.randi()%4])
		for k in 2:b.box(f+Vector3(door*s*.26,.12+.0*k,.34-.2*k),Vector3(1.3,.16+.16*k,.5),STONE)
		Kit.glow(b,f+Vector3(-door*s*.16,1.4,.05),Vector3(s*.42,1.4,.07),Color("ffd89a"),Basis.IDENTITY,.4)
		if rng.randf()<.5:
			for k in 5:b.box(f+Vector3(-door*s*.16-s*.2+k*s*.1,.62,.24),Vector3(.3,.3,.3),TULIP[(i+k)%5],Basis(Vector3.UP,k))

# Arkada evler, önünde rıhtım ve su; üstünde köprü, içinde kayıklar.
static func canal(c,q:Rect2,high:float,k:int):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var w=q.size.x-1.
	row(c,o+Vector3(0.,0.,-q.size.y*.5+4.4),w,7.6,high)
	var z=q.size.y*.5-4.6
	# Yer düz olduğundan kanal alçak bir taş kenarla çevrilir.
	b.box(o+Vector3(0.,.2,z),Vector3(w,.4,8.4),STONE)
	b.box(o+Vector3(0.,.24,z),Vector3(w-1.,.36,7.4),Color("5f5a54"))
	var had=b.tag
	b.tag=Vector2(0.,.0)
	var nx=int(w/1.4)
	for i in nx:
		for j in 5:
			b.box(o+Vector3(-w*.5+.5+(w-1.)*(i+.5)/nx,.44,z-2.9+j*1.45),Vector3((w-1.)/nx+.01,.02,1.46),WATER*rng.randf_range(.9,1.14))
	b.tag=had
	for i in int(w/2.2):
		var p=o+Vector3(-w*.5+1.+i*2.2+rng.randf(),.47,z+rng.randf_range(-2.8,2.8))
		Kit.glow(b,p,Vector3(rng.randf_range(.5,1.4),.02,.12),Color("e8b46a") if i%2==0 else Color("8fb4b8"),Basis.IDENTITY,.25)
	# Kemer köprü.
	var x=o.x+(-w*.5+4. if k%2==0 else w*.5-4.)
	var last=null
	for i in 11:
		var u=i/10.
		var p=Vector3(x,o.y+.4+1.7*sin(PI*u),o.z+z-4.6+9.2*u)
		if last!=null:
			var d=(p-last).normalized()
			b.box((p+last)*.5,Vector3(2.8,.3,last.distance_to(p)+.05),Color("9c5a44"),Basis(Vector3.RIGHT,d.cross(Vector3.RIGHT),d))
			for s in [-1.4,1.4]:b.rod(last+Vector3(s,.95,0.),p+Vector3(s,.95,0.),.06,Color("26302e"),4)
		for s in [-1.4,1.4]:
			b.rod(p+Vector3(s,0.,0.),p+Vector3(s,.95,0.),.05,Color("26302e"),4)
			if i%2==0:Kit.glow(b,p+Vector3(s,-.3,0.),Vector3(.14,.16,.14),Color("ffd68a"),Basis.IDENTITY,1.)
		last=p
	# Kayık ev ve küçük kayık.
	var way=1. if k%2==0 else -1.
	var h=o+Vector3(way*(w*.5-6.2),.42,z-1.7)
	var col=[Color("2f5f4a"),Color("8a2f2a"),Color("23405f"),Color("5a4030")][k%4]
	b.box(h+Vector3(0.,.4,0.),Vector3(9.4,.8,2.7),col)
	b.box(h+Vector3(way*-5.,.44,0.),Vector3(1.2,.7,1.7),col*.92)
	b.box(h+Vector3(0.,.84,0.),Vector3(9.5,.1,2.8),TRIM)
	b.box(h+Vector3(-.3,1.5,0.),Vector3(6.6,1.3,2.),TRIM*.96)
	b.box(h+Vector3(-.3,2.2,0.),Vector3(7.,.16,2.4),col*1.1)
	for i in 4:Kit.glow(b,h+Vector3(-2.7+i*1.6,1.5,1.02),Vector3(1.,.7,.06),Color("ffd08a"),Basis.IDENTITY,.4)
	for i in 5:b.box(h+Vector3(-2.8+i*1.3,2.44,.5),Vector3(.5,.34,.4),TULIP[(i+k)%5])
	var s=o+Vector3(way*(w*.1),.42,z+2.)
	b.box(s+Vector3(0.,.2,0.),Vector3(3.4,.4,1.2),[Color("c8702a"),Color("e8e0cc")][k%2])
	b.box(s+Vector3(0.,.42,0.),Vector3(2.9,.06,.9),Color("7a5236"))
	for i in 2:b.box(s+Vector3(-.7+i*1.3,.5,0.),Vector3(.3,.12,1.),Color("a8764a"))
	# Rıhtımda ağaçlar, bisikletler.
	for i in int(w/8.):
		var p=o+Vector3(-w*.5+5.+i*8.,0.,z-5.1)
		if absf(p.x-x)<3.:continue
		tree(b,p,minf(high*.5,5.4),k+i,rng)
	c.light(o+Vector3(0.,2.4,z-4.),Color(1.,.78,.48))

static func mill(c,q:Rect2,high:float):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var h=high*.62
	b.rod(o,o+Vector3.UP*h*.34,4.6,Color("8a4a38"),8,4.)
	b.rod(o+Vector3.UP*h*.34,o+Vector3.UP*(h*.34+.24),6.,Color("a8764a"),12)
	for i in 12:
		var a=TAU*i/12.
		b.rod(o+Vector3(cos(a)*5.8,h*.34,sin(a)*5.8),o+Vector3(cos(a)*5.8,h*.34+1.,sin(a)*5.8),.07,TRIM,4)
		b.rod(o+Vector3(cos(a)*5.8,h*.34+1.,sin(a)*5.8),o+Vector3(cos(a+TAU/12.)*5.8,h*.34+1.,sin(a+TAU/12.)*5.8),.06,TRIM,4)
	b.rod(o+Vector3.UP*(h*.34+.2),o+Vector3.UP*h,3.7,Color("4a5a4c"),8,2.4)
	b.rod(o+Vector3.UP*h,o+Vector3.UP*(h+1.9),2.7,Color("6a4a30"),8,.6)
	for i in 4:Kit.glow(b,o+Vector3((i%2)*1.6-.8,h*(.16 if i<2 else .62),4.3 if i<2 else 3.1),Vector3(.8,1.,.2),Color("ffd08a"),Basis.IDENTITY,.4)
	var hub=Node3D.new()
	hub.position=o+Vector3(0.,h+.6,3.3)
	c.add_child(hub)
	var w=c.batch()
	var r=minf(high-h-.8,h*.62)
	w.rod(Vector3(0.,0.,-1.4),Vector3(0.,0.,.3),.34,Color("4a3a30"),7)
	for i in 4:
		var t=Basis(Vector3.BACK,TAU*i/4.)
		w.rod(Vector3.ZERO,t*Vector3(0.,r,0.),.13,Color("5a4636"),5)
		for k in 6:w.box(t*Vector3(.62,r*(.24+.13*k),.02),Vector3(1.24,r*.03+.04,.07),Color("5a4636"),t)
		w.box(t*Vector3(.62,r*.58,-.03),Vector3(1.1,r*.76,.03),Color("e8dcc0") if i%2==0 else Color("c8503a"),t)
		w.rod(t*Vector3(1.24,r*.2,0.),t*Vector3(1.24,r*.96,0.),.05,Color("5a4636"),4)
	w.put(hub,c.objects)
	c.spinners.append([hub,.4])
	for i in 6:tub(b,o+Vector3(-6.+i*2.4,0.,6.4),i)
	c.light(o+Vector3(0.,2.6,6.),Color(1.,.8,.5))

# Saat kulesi: tuğla gövde, açık çan katı, soğan tepe.
static func clock(c,q:Rect2,high:float):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	row(c,o+Vector3(0.,0.,-3.),15.,7.,minf(9.,high*.5))
	var t=o+Vector3(0.,0.,2.)
	var h=high*.6
	b.box(t+Vector3.UP*h*.5,Vector3(4.4,h,4.4),Color("8a4a38"))
	for i in 5:b.box(t+Vector3.UP*h*(i+1)/5.,Vector3(4.7,.24,4.7),TRIM)
	b.rod(t+Vector3(0.,h*.84,2.2),t+Vector3(0.,h*.84,2.36),1.4,TRIM,16)
	b.rod(t+Vector3(0.,h*.84,2.36),t+Vector3(0.,h*.84,2.4),1.2,Color("23344d"),16)
	b.box(t+Vector3(0.,h*.84+.4,2.44),Vector3(.14,.9,.06),Color("f0c850"))
	b.box(t+Vector3(.3,h*.84,2.44),Vector3(.7,.14,.06),Color("f0c850"))
	for x in [-1.,1.]:
		for z in [-1.,1.]:b.rod(t+Vector3(x*1.6,h,z*1.6),t+Vector3(x*1.6,h+high*.12,z*1.6),.2,TRIM,6)
	b.rod(t+Vector3.UP*(h+.3),t+Vector3.UP*(h+high*.08),.8,Color("c9973c"),9,.4)
	var y=h+high*.12
	var z=[[0.,2.6],[.05,2.2],[.1,1.2],[.14,1.5],[.18,1.],[.22,.3],[.28,.05]]
	for i in 6:b.rod(t+Vector3.UP*(y+z[i][0]*high),t+Vector3.UP*(y+z[i+1][0]*high),z[i][1],Color("4f7f72")*(1.-.06*(i%2)),8,z[i+1][1],false)
	b.box(t+Vector3(0.,1.4,2.24),Vector3(1.8,2.8,.1),Color("3a2a20"))
	Kit.glow(b,t+Vector3(0.,h*.5,2.24),Vector3(1.,2.,.1),Color("ffd08a"),Basis.IDENTITY,.4)
	c.light(t+Vector3(0.,2.6,4.),Color(1.,.8,.5))

# Lale tezgâhı.
static func tulips(c,q:Rect2,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	for r in 3:
		b.box(o+Vector3(0.,.3+.34*r,1.6-r*1.),Vector3(6.4,.5,.9),Color("7a5236")*(1.+.1*r))
		for i in 13:
			var p=o+Vector3(-3.+i*.5,.56+.34*r,1.6-r)
			b.box(p+Vector3.UP*.12,Vector3(.3,.24,.6),Color("4f8a4a"))
			b.box(p+Vector3.UP*.34,Vector3(.32,.26,.6),TULIP[(int(i/3.)+r+k)%5],Basis(Vector3.UP,.1*(i%3)))
	for x in [-3.3,3.3]:
		for z in [-1.6,2.]:b.rod(o+Vector3(x,0.,z),o+Vector3(x,2.5+(.5 if z<0. else 0.),z),.08,TRIM,4)
	for i in 8:b.quad(o+Vector3(-3.6+i*.9,3.1,-1.9),o+Vector3(-2.7+i*.9,3.1,-1.9),o+Vector3(-2.7+i*.9,2.5,2.5),o+Vector3(-3.6+i*.9,2.5,2.5),[Color("2f6b45"),Color("c8372d"),Color("e0a92e")][k%3] if i%2==0 else TRIM)
	c.person(o+Vector3(1.,0.,-1.1),Basis.IDENTITY)
	c.person(o+Vector3(-1.4,0.,2.9),Basis(Vector3.UP,PI))
	c.light(o+Vector3(0.,2.2,3.),Color(1.,.82,.56))
