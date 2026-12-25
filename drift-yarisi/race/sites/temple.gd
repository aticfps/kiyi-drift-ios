extends RefCounted
# Dağ tapınağı: katlı pagoda, kıvrık damlı salonlar, yolun üstünde kızıl kapılar, taş fenerler,
# çay evleri, havuzlu bahçeler, bambular.
const Kit=preload("res://world/kit.gd")
const L=preload("res://world/land.gd")
const Flora=preload("res://world/flora.gd")
const Mountain=preload("res://race/sites/mountain.gd")
const Resort=preload("res://race/sites/resort.gd")
const RED:=Color("c4392a")
const TILE:=[Color("4d5d6b"),Color("3f7a70"),Color("a5402f")]
const WOOD:=Color("6a4632")
const PAPER:=Color("f2ead6")
const GOLD:=Color("e2b04a")
const STONE:=Color("9a978f")

static func build(c):
	var rng=c.rng
	var track=c.track
	gates(c)
	Mountain.faces(c)
	c.beside([13.,13.],2,2.6,func(q,room,_k):
		if room<15. or Resort.rise(q)>4.6:return false
		pagoda(c,q,minf(room,21.))
		return true,.55)
	c.beside([19.,13.],7,2.6,func(q,room,_k):
		if room<7.4 or Resort.rise(q)>5.:return false
		hall(c,q,minf(room,10.5))
		return true,.3)
	c.beside([16.,12.],5,2.4,func(q,room,_k):
		if room<4. or Resort.rise(q)>3.2:return false
		garden(c,q)
		return true,.8)
	c.beside([10.,8.],24,2.4,func(q,room,k):
		if room<5. or Resort.rise(q)>4.4:return false
		if k%4==3:belfry(c,q)
		else:teahouse(c,q,k)
		return true)
	bamboo(c)
	# Taş fenerler ve kâğıt fener dizileri.
	c.along_road(15.,1.5,func(p,out,i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,.4):return
		var b=c.at(q)
		if i%3==2:
			# İki direk arasında kâğıt fenerler.
			var x=Vector3.UP.cross(out)
			if out.z>0. or not c.empty(q,2.4):return
			for s in [-1.,1.]:b.rod(p+x*s*2.6,p+x*s*2.6+Vector3.UP*3.2,.08,RED,5)
			b.rod(p-x*2.7+Vector3.UP*3.1,p+x*2.7+Vector3.UP*3.1,.05,WOOD,4)
			for k in 5:
				var o=p+x*(k-2)*1.02+Vector3.UP*2.6
				Kit.glow(b,o,Vector3(.52,.66,.52),Color("ff8a4a") if k%2==0 else Color("ffe0a0"),Basis(Vector3.UP,.78),.8)
				b.box(o+Vector3.UP*.38,Vector3(.36,.1,.36),Kit.DARK)
			c.light(p+Vector3.UP*2.6-out*1.4,Color(1.,.66,.36))
			c.busy.append([q,2.8])
		else:
			lantern(b,p,1.)
			c.light(p+Vector3.UP*1.9-out*1.2,Color(1.,.76,.44))
			c.busy.append([q,.7]))
	c.sponsors(150.)

# Yolun üstünde kızıl kapılar: iki direk, uçları kalkık iki kiriş.
static func gates(c):
	var track=c.track
	var m=70.
	var last=-999.
	while m<track.last-30.:
		if m-last>118. and absf(track.bend_at(m))<.012 and absf(track.bend_at(m+9.))<.012 and not track.on_deck(m,16.) and absf(track.heading(m).x)>.5:
			last=m
			gate(c,m)
		m+=5.

static func gate(c,m:float):
	var track=c.track
	var t=c.spot(m,0.)
	var w=track.wall_at(m)+1.1
	var b=c.at(Vector2(t.origin.x,t.origin.z))
	var o=t.origin
	var high=6.4
	for s in [-1.,1.]:
		var p=o+t.basis.z*s*w
		var foot=L.xyz(Vector2(p.x,p.z),-.4)
		b.rod(foot,o+t.basis.z*s*(w-.5)+Vector3.UP*high,.42,RED,9,.34)
		b.rod(foot,foot+Vector3.UP*1.1,.56,Kit.DARK,9)
		c.busy.append([track.place(m,s*w),1.6])
	var beam=func(y:float,reach:float,h:float,d:float,col:Color):
		var n=6
		for i in n:
			var a=-reach+2.*reach*i/n
			var e=-reach+2.*reach*(i+1)/n
			var up=func(z:float)->float:return y+.5*pow(absf(z)/reach,3.)
			var u=o+t.basis.z*a+Vector3.UP*up.call(a)
			var v=o+t.basis.z*e+Vector3.UP*up.call(e)
			var z=(v-u).normalized()
			b.box((u+v)*.5,Vector3(d,h,u.distance_to(v)+.05),col,Basis(z.cross(Vector3.UP).normalized()*-1.,Vector3.UP,z).orthonormalized())
	beam.call(high-1.1,w+.5,.4,.36,RED)
	beam.call(high,w+1.5,.5,.6,RED)
	beam.call(high+.34,w+1.9,.2,.5,RED*1.12)
	beam.call(high+.5,w+2.,.12,.3,Kit.DARK)
	b.box(o+Vector3.UP*(high-.5),Vector3(.3,.9,.9),GOLD)

static func lantern(b,p:Vector3,k:float):
	b.box(p+Vector3.UP*.12*k,Vector3(.8,.3,.8)*k,STONE)
	b.rod(p+Vector3.UP*.2*k,p+Vector3.UP*1.1*k,.17*k,STONE*.94,6)
	b.box(p+Vector3.UP*1.16*k,Vector3(.66,.16,.66)*k,STONE)
	Kit.glow(b,p+Vector3.UP*1.42*k,Vector3(.42,.4,.42)*k,Color("ffcf7a"),Basis.IDENTITY,.6)
	b.rod(p+Vector3.UP*1.62*k,p+Vector3.UP*2.*k,.62*k,STONE*.86,4,.1*k)
	b.box(p+Vector3.UP*2.06*k,Vector3(.16,.2,.16)*k,STONE)

# Kıvrık dam: saçağın köşeleri kalkık, tepeye doğru dikleşir. o saçağın ortası.
static func roof(b,o:Vector3,hx:float,hz:float,rise:float,col:Color,ridge:=.5,lift:=.55):
	var ring=func(k:float,y:float,up:float)->Array:
		var x=lerpf(hx,hx*ridge,k)
		var z=lerpf(hz,.08,k)
		var out=[]
		for s in [[-1,1],[-.55,1],[.55,1],[1,1],[1,.4],[1,-.4],[1,-1],[.55,-1],[-.55,-1],[-1,-1],[-1,-.4],[-1,.4]]:
			var corner=absf(s[0])==1. and absf(s[1])==1.
			out.append(o+Vector3(s[0]*x*(1. if not corner else 1.05),y+(up if corner else 0.),s[1]*z*(1. if not corner else 1.05)))
		return out
	var rings=[ring.call(0.,0.,lift),ring.call(.42,rise*.24,lift*.3),ring.call(.74,rise*.56,0.),ring.call(1.,rise,0.)]
	for r in 3:
		for i in 12:
			var e=(i+1)%12
			var south=i<3
			b.quad(rings[r][i],rings[r+1][i],rings[r+1][e],rings[r][e],col*(1.06 if south else (.86 if i>5 and i<9 else .96))*(1. if r%2==0 else 1.05))
	# Saçağın altı ve kızıl kenarı.
	for i in 12:
		var e=(i+1)%12
		b.quad(rings[0][i],rings[0][e],rings[0][e]-Vector3.UP*.22,rings[0][i]-Vector3.UP*.22,RED*.9)
	for i in range(1,int(hx*1.6)):
		var x=lerpf(-hx,hx,i/float(int(hx*1.6)))
		b.box(o+Vector3(x*.86,rise*.3+.1,hz*.55),Vector3(.1,.08,hz*.78),col*.8,Basis(Vector3.RIGHT,atan2(rise*.6,hz*.8)))
	b.box(o+Vector3.UP*(rise+.12),Vector3(hx*2.*ridge+.5,.34,.4),col*.75)
	for s in [-1.,1.]:b.box(o+Vector3(s*(hx*ridge+.2),rise+.4,0.),Vector3(.3,.6,.34),GOLD)

# Kızıl direkli kat: kâğıt panolar, geceleyin içi aydınlık.
static func storey(b,o:Vector3,s:Vector3,lit:=.4):
	b.box(o+Vector3.UP*s.y*.5,s-Vector3(.3,0.,.3),PAPER*.94)
	var n=maxi(2,roundi(s.x/2.2))
	for i in n+1:
		for z in [-1.,1.]:b.box(o+Vector3(-s.x*.5+s.x*i/n,s.y*.5,z*s.z*.5),Vector3(.26,s.y,.26),RED)
	for e in [-1.,1.]:b.box(o+Vector3(e*s.x*.5,s.y*.5,0.),Vector3(.24,s.y,.26),RED)
	b.box(o+Vector3(0.,s.y-.2,s.z*.5),Vector3(s.x,.3,.2),RED*.92)
	for i in n:
		var p=o+Vector3(-s.x*.5+s.x*(i+.5)/n,s.y*.45,s.z*.5-.12)
		var w=s.x/n-.5
		if i==n/2:b.box(p,Vector3(w,s.y*.8,.1),WOOD)
		else:
			Kit.glow(b,p,Vector3(w,s.y*.66,.08),Color("ffd890"),Basis.IDENTITY,lit)
			for k in 3:b.box(p+Vector3((k-1)*w*.33,0.,.06),Vector3(.06,s.y*.66,.04),WOOD)

static func base(b,o:Vector3,s:Vector2,high:=1.1):
	b.box(o+Vector3.UP*(high*.5-1.4),Vector3(s.x,high+2.8,s.y),STONE)
	b.box(o+Vector3.UP*high,Vector3(s.x+.3,.18,s.y+.3),STONE*1.12)
	for i in 3:b.box(o+Vector3(0.,high*(.84-.3*i),s.y*.5+.3+.42*i),Vector3(3.2,.34,.6),STONE*(1.06-.05*i))

static func pagoda(c,q:Rect2,high:float):
	var b=c.at(q.get_center())
	var o=c.pad(q)
	base(b,o,Vector2(11.6,10.4),1.1)
	var tiers=5 if high>17. else 4
	var y=1.15
	var each=(high-3.4-y)/tiers
	for i in tiers:
		var w=8.-1.05*i
		storey(b,o+Vector3.UP*y,Vector3(w,each*.62,w*.94),.5)
		roof(b,o+Vector3.UP*(y+each*.6),w*.5+1.7-.1*i,w*.47+1.6-.1*i,each*(.52 if i<tiers-1 else .9),TILE[1],.42,.5)
		y+=each
	b.rod(o+Vector3.UP*(y+.2),o+Vector3.UP*(high),.1,GOLD,6)
	for i in 5:b.rod(o+Vector3.UP*(y+.7+i*.36),o+Vector3.UP*(y+.8+i*.36),.42-.05*i,GOLD,8)
	c.light(o+Vector3(0.,3.2,8.),Color(1.,.76,.44))
	for s in [-1.,1.]:lantern(b,L.xyz(q.get_center()+Vector2(s*4.6,6.1)),1.25)

static func hall(c,q:Rect2,high:float):
	var b=c.at(q.get_center())
	var o=c.pad(q)
	base(b,o,Vector2(16.4,9.6),.9)
	var y=.95
	var wall=(high-y)*.42
	storey(b,o+Vector3(0.,y,-.4),Vector3(13.,wall,7.),.45)
	roof(b,o+Vector3(0.,y+wall-.1,-.4),8.9,6.1,high-y-wall-.5,TILE[c.rng.randi()%3],.56,.75)
	# Önünde tütsü kabı ve iki aslan.
	b.rod(o+Vector3(0.,y,4.),o+Vector3(0.,y+.8,4.),.6,Color("6f5a3a"),9,.75)
	c.vents.append([o+Vector3(0.,y+1.,4.),.3])
	for s in [-1.,1.]:
		var p=o+Vector3(s*5.4,y,4.)
		b.box(p+Vector3.UP*.3,Vector3(1.,.6,1.2),STONE*.9)
		b.box(p+Vector3.UP*.95,Vector3(.6,.8,.9),STONE*1.08)
		b.box(p+Vector3(0.,1.5,.25),Vector3(.62,.56,.6),STONE*1.12)
	c.light(o+Vector3(0.,3.,6.),Color(1.,.78,.46))

static func teahouse(c,q:Rect2,k:int):
	var b=c.at(q.get_center())
	var o=c.pad(q)
	b.box(o-Vector3.UP*1.8,Vector3(8.6,4.3,6.4),STONE*.92)
	b.box(o+Vector3.UP*.42,Vector3(8.8,.16,6.6),Color("a5794e"))
	storey(b,o+Vector3(-.4,.5,-.6),Vector3(6.4,2.3,4.4),.6)
	roof(b,o+Vector3(-.4,2.7,-.6),4.6,3.7,1.9,[Color("8a6444"),TILE[1],TILE[0]][k%3],.5,.4)
	# Kapıda bez perde, önünde masa ve sedirler, yanında kâğıt şemsiye.
	for i in 3:b.box(o+Vector3(-1.4+i*.95,2.15,1.74),Vector3(.8,.9,.06),[Color("2f4f7a"),RED,Color("3f6a52")][k%3])
	b.box(o+Vector3(3.,.75,2.2),Vector3(1.1,.12,1.1),WOOD)
	b.rod(o+Vector3(3.,.5,2.2),o+Vector3(3.,2.6,2.2),.05,WOOD,5)
	b.rod(o+Vector3(3.,2.1,2.2),o+Vector3(3.,2.75,2.2),1.6,[RED,Color("e8d9b0"),Color("e0a030")][k%3],10,.06)
	for s in [-1.,1.]:
		b.box(o+Vector3(3.+s*1.1,.62,2.2),Vector3(.5,.2,1.1),RED)
		Kit.glow(b,o+Vector3(-.4+s*3.5,2.2,1.9),Vector3(.44,.6,.44),Color("ff9a55"),Basis.IDENTITY,.8)
	c.light(o+Vector3(0.,2.4,4.4),Color(1.,.7,.4))

# Çan kulesi: dört direk, dam ve büyük tunç çan.
static func belfry(c,q:Rect2):
	var b=c.at(q.get_center())
	var o=c.pad(q)
	base(b,o,Vector2(6.,5.4),.8)
	for x in [-1.,1.]:
		for z in [-1.,1.]:b.rod(o+Vector3(x*2.2,.8,z*1.9),o+Vector3(x*2.,4.,z*1.7),.2,RED,7)
	roof(b,o+Vector3.UP*3.9,3.7,3.3,1.7,TILE[0],.4,.5)
	b.rod(o+Vector3.UP*1.9,o+Vector3.UP*3.2,.85,Color("5f7a66"),10,.6)
	b.rod(o+Vector3.UP*3.2,o+Vector3.UP*3.9,.1,Kit.DARK,5)
	b.rod(o+Vector3(1.2,2.4,0.),o+Vector3(3.2,2.4,0.),.16,WOOD,6)

# Havuz, küçük kızıl köprü, taranmış kum, taşlar, süs çamı.
static func garden(c,q:Rect2):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=c.pad(q)
	b.box(o-Vector3.UP*2.,Vector3(q.size.x-1.,4.2,q.size.y-1.),Color("d6cfbd"))
	o+=Vector3.UP*.1
	for i in 9:b.box(o+Vector3(0.,.03,-4.6+i*1.1),Vector3(q.size.x-1.6,.04,.12),Color("bdb5a1"))
	for i in 3:
		var p=o+Vector3(-2.6+i*2.6,.05,.4+sin(i*2.)*.8)
		b.rod(p,p+Vector3.UP*.06,2.5,STONE*.9,11)
		b.rod(p+Vector3.UP*.02,p+Vector3.UP*.1,2.2,Color("3f8a98"),11)
	for i in 6:b.box(o+Vector3(-3.6+i*1.3,.17,.4+sin(i*2.4)*1.2),Vector3(.5,.03,.2),[Color("f08a3a"),PAPER][i%2],Basis(Vector3.UP,i*1.3))
	for i in 7:
		var x=-1.8+i*.6
		b.box(o+Vector3(1.4+x*.1,.35+.85*(1.-pow(x/2.1,2.)),.4+x),Vector3(1.5,.16,.62),RED)
		for s in [-.72,.72]:b.box(o+Vector3(1.4+x*.1+s,.9+.85*(1.-pow(x/2.1,2.)),.4+x),Vector3(.1,.8,.1),RED*.9)
	for i in 5:
		var a=rng.randf()*TAU
		b.rod(o+Vector3(cos(a)*6.4,0.,sin(a)*4.4),o+Vector3(cos(a)*6.3,rng.randf_range(.5,1.3),sin(a)*4.3),rng.randf_range(.5,.9),STONE*rng.randf_range(.75,.95),6,.25)
	# Bulut gibi budanmış çam.
	var t=o+Vector3(-5.4,0.,-2.8)
	b.rod(t,t+Vector3(.7,1.6,0.),.2,WOOD,6)
	b.rod(t+Vector3(.7,1.6,0.),t+Vector3(.1,3.,.2),.14,WOOD,6)
	for p in [Vector3(1.4,1.9,.2),Vector3(-.6,2.5,0.),Vector3(.4,3.2,.2)]:
		b.rod(t+p-Vector3.UP*.3,t+p+Vector3.UP*.3,1.1,Color("3f6b45"),9,.6)
	lantern(b,o+Vector3(5.6,.1,3.2),1.3)

static func stalk(b,rng):
	b.tag=Vector2(5.,.2)
	for i in 7:
		var a=rng.randf()*TAU
		var r=rng.randf_range(.1,1.1)
		var foot=Vector3(cos(a)*r,0.,sin(a)*r)
		var high=rng.randf_range(4.2,6.6)
		var tip=foot*1.5+Vector3(0.,high,0.)
		var g=Color("8aa05a").lerp(Color("6f9a4e"),rng.randf())
		b.rod(foot,tip,.09,g,5,.05,false)
		b.tag=Vector2.ZERO
		for k in 7:
			var p=foot.lerp(tip,.45+.55*k/6.)
			var d=Vector3(cos(k*2.4+i),0.,sin(k*2.4+i))
			b.quad(p,p+d*.5+Vector3(0.,.12,0.)+d.cross(Vector3.UP)*.2,p+d*1.1-Vector3.UP*.3,p+d*.5+Vector3(0.,.12,0.)-d.cross(Vector3.UP)*.2,g*rng.randf_range(.8,1.1))
		b.tag=Vector2(5.,.2)

static func bamboo(c):
	var rng=c.rng
	var track=c.track
	var kinds=[]
	for i in 4:kinds.append([c.mesh_of(stalk,i+640),[],true])
	for i in 26:
		var o=track.box.position+Vector2(rng.randf()*track.box.size.x,rng.randf()*track.box.size.y)
		if track.beyond(o)>16. or track.beyond(o)<3.:continue
		for k in 13:
			var p=o+Vector2.from_angle(k*2.4)*1.5*sqrt(k)
			if track.beyond(p)<2.2 or not c.empty(p,1.) or not c.clear_of(p,6.4):continue
			kinds[rng.randi()%4][1].append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU)*Basis.from_scale(Vector3.ONE*rng.randf_range(.8,1.1)),L.xyz(p,-.1)))
			c.busy.append([p,.9])
	c.plant(kinds)
