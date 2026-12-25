extends RefCounted
# Eski kent: surlar ve kapılar, ahşap karkaslı evler, katedral, pazar meydanı, fenerler.
const Kit=preload("res://world/kit.gd")
const L=preload("res://world/land.gd")
const Flora=preload("res://world/flora.gd")
const PLASTER:=[Color("e6dac0"),Color("d9b98a"),Color("e9e1cf"),Color("c99a72"),Color("d8c4a4"),Color("b9c2b0"),Color("d6a08a")]
const BEAM:=[Color("4a3527"),Color("5a4030"),Color("3d3029")]
const TILE:=[Color("a4503a"),Color("8f4636"),Color("b8623f"),Color("6f4a42"),Color("5f6068")]
const STONE:=Color("a89f8e")

static func build(c):
	var rng=c.rng
	var track=c.track
	var town:=Rect2(-70.,-76.,136.,140.)
	walls(c,town)
	# Katedral ve pazar meydanı surların içinde.
	var done={}
	c.pack([[22.,18.]],3.4,2.,.8,func(q,room):
		if done.has("dom"):return null
		if room<13. or not town.encloses(q):return false
		done.dom=true
		cathedral(c,q,room)
		return true)
	c.pack([[22.,16.],[18.,13.]],3.2,2.,.7,func(q,room):
		if done.get("square",0)>=2:return null
		if track.beyond(q.get_center())>17. or done.get("square",0)==0 and not town.encloses(q):return false
		done.square=done.get("square",0)+1
		market(c,q,room,done.square==1)
		return true)
	# Önce yola bakan sıra evler, sonra arkaları.
	var row=func(q,room,_k):
		if room<4.4:return false
		house(c,q,minf(room,rng.randf_range(6.4,11.5)))
		return true
	c.beside([13.,9.],46,3.2,row)
	c.beside([9.,8.],40,3.2,row,.1)
	c.pack([[14.,10.],[11.,9.],[8.,8.],[7.,6.]],3.1,.9,.92,func(q,room):
		var p=q.get_center()
		if town.has_point(p):
			if room<4.:return false
			house(c,q,minf(room,rng.randf_range(7.,12.5)))
			return true
		# Surların dışında seyrek kır evleri, bahçeler.
		if room<4. or rng.randf()<.45 or track.beyond(p)>30.:return false
		if q.size.x>12. and rng.randf()<.16:garden(c,q)
		else:house(c,q,minf(room,rng.randf_range(4.6,8.)))
		return true)
	c.along_road(17.,1.,func(p,out,i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,.5):return
		c.light(lantern(c.at(q),p,-out),Color(1.,.72,.38))
		c.busy.append([q,.7]))
	# Yol kenarı: fıçılar, çiçeklikler, el arabaları, ağaçlar.
	c.along_road(6.6,2.1,func(p,out,_i):
		var q=Vector2(p.x,p.z)
		var b=c.at(q)
		var turn=Basis(Vector3.UP.cross(out),Vector3.UP,out)
		var roll=rng.randf()
		if roll<.3:
			if not c.empty(q,.9):return
			for k in 1+rng.randi()%3:barrel(b,p+turn*Vector3(k*.9-.9,0.,(k%2)*.3),rng)
			c.busy.append([q,1.2])
		elif roll<.5:
			if not c.empty(q,.9):return
			b.box(p+Vector3.UP*.3,Vector3(1.8,.6,.7),Color("7d5b3f"),turn)
			for k in 5:b.rod(p+turn*Vector3(-.7+k*.35,.55,0.),p+turn*Vector3(-.7+k*.35,.95,0.),.2,[Color("c8433a"),Color("4f7a3f"),Color("e0a93a"),Color("5f8a45"),Color("b85a8a")][k],5,.08)
			c.busy.append([q,1.1])
		elif roll<.62:
			if not c.empty(q,1.5):return
			cart(b,p,turn,rng)
			c.busy.append([q,1.7])
		elif roll<.78:
			if not c.empty(q,.9) or not c.clear_of(q,4.8):return
			c.grove.append(q)
			c.busy.append([q,1.1]),true)
	c.grow([[Flora.BROAD,Flora.PLANE],[Flora.BROAD,Flora.USUAL]],4.,5.4)

# Sur dikdörtgeni; yolun geçtiği yerde iki kuleli kapı.
static func walls(c,r:Rect2):
	var track=c.track
	var gates=[]
	var was=r.has_point(track.place(track.first))
	var m:float=track.first
	while m<track.last:
		var now=r.has_point(track.place(m))
		if now!=was:gates.append(m)
		was=now
		m+=1.
	for g in gates:gate(c,g)
	var corners=[r.position,Vector2(r.end.x,r.position.y),r.end,Vector2(r.position.x,r.end.y)]
	for i in 4:
		var a:Vector2=corners[i]
		var z:Vector2=corners[(i+1)%4]
		var n=int(a.distance_to(z)/3.)
		var way=(z-a).normalized()
		var turn=Basis(Vector3(way.x,0.,way.y),Vector3.UP,Vector3(-way.y,0.,way.x))
		for k in n:
			var p=a.lerp(z,(k+.5)/n)
			if track.beyond(p)<1. or not c.empty(p,.2):continue
			var q=Rect2(p-Vector2(1.6,1.6),Vector2(3.2,3.2))
			var high=minf(5.4,c.headroom(q))
			if high<1.5:continue
			var b=c.at(p)
			var o=L.xyz(p,-.1)
			var tone=STONE*c.rng.randf_range(.9,1.06)
			b.box(o+Vector3.UP*high*.5,Vector3(3.02,high,1.5),tone,turn)
			for s in [-.75,.75]:b.box(o+Vector3.UP*(high+.35)+turn*Vector3(s,0.,.55),Vector3(.8,.7,.4),tone*1.05,turn)
			for y in 3:b.box(o+Vector3.UP*high*(.2+.3*y)+turn*Vector3((y%2)*.9-.5,0.,0.),Vector3(1.1,.36,1.56),tone*.88,turn)
			c.take(q.grow(-.4))
		tower(c,a,minf(8.5,c.headroom(Rect2(a-Vector2(2.6,2.6),Vector2(5.2,5.2)))),2.6)

static func tower(c,p:Vector2,high:float,r:float):
	if high<3. or c.track.beyond(p)<r+.4:return
	var b=c.at(p)
	var o=L.xyz(p,-.1)
	b.rod(o,o+Vector3.UP*high,r,STONE*.97,12)
	for y in int(high/1.6):b.rod(o+Vector3.UP*(y*1.6+.5),o+Vector3.UP*(y*1.6+.75),r+.05,STONE*.84,12,-1.,false)
	b.rod(o+Vector3.UP*high,o+Vector3.UP*(high+.9),r+.35,STONE*1.05,12)
	b.rod(o+Vector3.UP*(high+.9),o+Vector3.UP*(high+4.2),r+.5,TILE[0],12,.1)
	for a in [.3,1.6,2.8]:Kit.glow(b,o+Vector3(cos(a)*r,high*.62,sin(a)*r),Vector3(.5,.9,.5),Color("ffc673"),Basis(Vector3.UP,-a),.2)
	c.busy.append([p,r+.6])

static func gate(c,m:float):
	var track=c.track
	var t=c.spot(m,0.)
	var w:float=track.wall_at(m)+2.3
	var b=c.batch()
	for s in [-1.,1.]:
		var o=t.origin+t.basis.z*s*w
		b.rod(o,o+Vector3.UP*7.4,1.9,STONE*.97,10)
		for y in 4:b.rod(o+Vector3.UP*(y*1.7+.6),o+Vector3.UP*(y*1.7+.85),1.95,STONE*.84,10,-1.,false)
		b.rod(o+Vector3.UP*7.4,o+Vector3.UP*8.1,2.2,STONE*1.05,10)
		b.rod(o+Vector3.UP*8.1,o+Vector3.UP*10.6,2.35,TILE[1],10,.1)
		c.busy.append([track.place(m,s*w),3.])
		# Kapının iki yanında meşale.
		Kit.glow(b,o-t.basis.z*s*1.95+Vector3.UP*3.2,Vector3(.3,.6,.3),Color("ffb347"),Basis.IDENTITY,.6)
	# Kemer: uçları kalın, ortası ince.
	for i in 12:
		var z=-1.+(i+.5)/6.
		var low=4.7+1.1*sqrt(maxf(0.,1.-z*z))
		b.box(t.origin+t.basis.z*z*(w-1.4)+Vector3.UP*(low+7.)*.5,Vector3(1.5,7.-low,(w-1.4)/6.+.02),STONE*(1. if i%2==0 else .93),t.basis)
		if i%2==0:b.box(t.origin+t.basis.z*z*(w-1.4)+Vector3.UP*7.35,Vector3(1.6,.7,.9),STONE*1.05,t.basis)
	c.light(t.origin+Vector3.UP*4.6,Color(1.,.7,.36))
	b.put(c,c.objects)

# Taş zemin kat, taşan ahşap karkaslı üst katlar, dik çatı.
static func house(c,q:Rect2,high:float):
	var rng=c.rng
	var p=q.get_center()
	var b=c.at(p)
	var o=L.xyz(p,-.15)
	var s=Vector3(q.size.x-.9,0.,q.size.y-.9)
	var roof=minf(s.z*.62,high*.42)
	var wall=high-roof
	var tile=TILE[rng.randi()%5]
	var col=PLASTER[rng.randi()%7]
	var beam_=BEAM[rng.randi()%3]
	var low=minf(2.7,wall)
	b.box(o+Vector3.UP*low*.5,Vector3(s.x,low,s.z),STONE*rng.randf_range(.82,1.02))
	var f=o+Vector3(0.,0.,s.z*.5)
	var n=maxi(2,int(s.x/2.3))
	var door=rng.randi()%n
	for i in n:
		var x=(i+.5)*s.x/n-s.x*.5
		if i==door:
			b.box(f+Vector3(x,1.,.04),Vector3(1.1,2.,.1),[Color("6b3f2c"),Color("2f4f5a"),Color("5a2f2a")][rng.randi()%3])
			b.box(f+Vector3(x,2.15,.1),Vector3(1.4,.24,.24),STONE*.8)
		elif low>2.2:Kit.glow(b,f+Vector3(x,1.45,.04),Vector3(1.1,1.,.08),Color("ffc06a"),Basis.IDENTITY,.22)
	if rng.randf()<.35:
		var shade=[Color("a8362c"),Color("2f5f52"),Color("c9973a")][rng.randi()%3]
		for i in 5:b.box(f+Vector3((i-2)*s.x*.17,2.45,.6),Vector3(s.x*.17,.09,1.3),shade if i%2==0 else Color("ece6d8"),Basis(Vector3.RIGHT,.35))
	# Üst katlar birer karış taşar.
	var y=low
	var over=.24
	while y<wall-.6:
		var h=minf(2.5,wall-y)
		var z=s.z+over*2.
		b.box(o+Vector3.UP*(y+h*.5),Vector3(s.x+over,h,z),col)
		var g=o+Vector3(0.,y,z*.5+.03)
		for e in [.1,h-.08]:b.box(g+Vector3(0.,e,0.),Vector3(s.x+over+.06,.2,.1),beam_)
		var k=maxi(2,int(s.x/1.9))
		for i in k+1:b.box(g+Vector3(-s.x*.5+s.x*i/k,h*.5,0.),Vector3(.18,h,.1),beam_)
		for i in k:
			var x=-s.x*.5+s.x*(i+.5)/k
			if (i+int(y))%2==0 or k==2:Kit.glow(b,g+Vector3(x,h*.55,0.),Vector3(.8,.95,.07),Color("ffc673"),Basis.IDENTITY,.2)
			else:
				var a=.86*(1. if i%4<2 else -1.)
				b.box(g+Vector3(x,h*.5,0.),Vector3(.15,h*1.15,.08),beam_,Basis(Vector3.BACK,a*.8))
		y+=h
		over+=.2
	# Çatı: sırtı doğu batı; bazılarının önünde üçgen alınlık.
	var e=o+Vector3.UP*wall
	var hx=s.x*.5+over+.2
	var hz=s.z*.5+over+.35
	for z in [-1.,1.]:b.quad(e+Vector3(-hx,-.2,z*hz),e+Vector3(-hx*.94,roof,0.),e+Vector3(hx*.94,roof,0.),e+Vector3(hx,-.2,z*hz),tile*(1. if z>0. else .88))
	for x in [-1.,1.]:b.tri(e+Vector3(x*s.x*.5,0.,s.z*.5),e+Vector3(x*s.x*.47,roof-.1,0.),e+Vector3(x*s.x*.5,0.,-s.z*.5),col*.9)
	for i in 4:b.box(e+Vector3(0.,roof*(i+.5)*.25-.1,hz*(1.-(i+.5)*.25)+.05),Vector3(hx*1.96,.09,.12),tile*.8)
	b.box(e+Vector3.UP*roof,Vector3(hx*1.9,.24,.4),tile*.76)
	if s.x>6.5:
		for i in 2 if s.x>9. else 1:
			var x=0. if s.x<=9. else (i*2-1)*s.x*.24
			var w=1.5
			b.box(e+Vector3(x,roof*.36,hz*.62),Vector3(w,1.4,1.2),col)
			Kit.glow(b,e+Vector3(x,roof*.36+.05,hz*.62+.62),Vector3(.7,.8,.06),Color("ffc673"),Basis.IDENTITY,.2)
			for z in [-1.,1.]:b.quad(e+Vector3(x-z*(w*.5+.25),roof*.36+.6,hz*.62+.8),e+Vector3(x,roof*.36+1.4,hz*.62+.8),e+Vector3(x,roof*.36+1.4,hz*.1),e+Vector3(x-z*(w*.5+.25),roof*.36+.6,hz*.1),tile*1.05)
	b.box(e+Vector3(s.x*.32,roof*.8,-s.z*.16),Vector3(.8,1.7,.8),Color("8a5a48"))
	if rng.randf()<.25:c.vents.append([e+Vector3(s.x*.32,roof*.8+1.,-s.z*.16),.45])

# Katedral: iki kuleli batı yüzü güneye, gül pencere, payandalar.
static func cathedral(c,q:Rect2,room:float):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center(),-.1)
	var h=minf(9.,room*.5)
	b.box(o+Vector3.UP*.2,Vector3(21.,.4,17.),STONE*.85)
	b.box(o+Vector3(0.,h*.5,-1.),Vector3(9.,h,14.),STONE)
	for z in [-1.,1.]:b.quad(o+Vector3(z*5.,h,6.4),o+Vector3(0.,h+4.,6.4),o+Vector3(0.,h+4.,-8.4),o+Vector3(z*5.,h,-8.4),TILE[4]*(1. if z>0. else .9))
	b.tri(o+Vector3(-4.5,h,6.),o+Vector3(0.,h+3.7,6.),o+Vector3(4.5,h,6.),STONE*1.04)
	b.box(o+Vector3(0.,h*.32,-1.),Vector3(16.,h*.64,12.),STONE*.95)
	for z in [-1.,1.]:b.quad(o+Vector3(z*8.4,h*.62,5.2),o+Vector3(z*4.4,h*.62+2.,5.2),o+Vector3(z*4.4,h*.62+2.,-7.2),o+Vector3(z*8.4,h*.62,-7.2),TILE[4])
	for s in [-1.,1.]:
		var t=o+Vector3(s*6.4,0.,5.4)
		var tall=minf(room*.72,14.)
		b.box(t+Vector3.UP*tall*.5,Vector3(3.8,tall,3.8),STONE*1.03)
		for y in 3:b.box(t+Vector3.UP*tall*(y+1)/3.6,Vector3(4.1,.3,4.1),STONE*.86)
		for y in 2:Kit.glow(b,t+Vector3(0.,tall*(.42+.3*y),1.92),Vector3(.9,1.9,.08),Color("8fb6e0") if y==0 else Color("ffc673"),Basis.IDENTITY,.3)
		b.rod(t+Vector3.UP*tall,t+Vector3.UP*minf(room,tall+6.),2.5,TILE[4]*.94,4,.1)
	# Gül pencere ve kapı.
	for k in 10:
		var a=TAU*k/10.
		Kit.glow(b,o+Vector3(cos(a)*1.15,h*.78+sin(a)*1.15,6.06),Vector3(.56,.56,.1),[Color("e0523a"),Color("4f8fd0"),Color("f0b63e"),Color("6fbf7a"),Color("b06fd0")][k%5],Basis(Vector3.BACK,a),.55)
	b.box(o+Vector3(0.,1.7,6.1),Vector3(2.6,3.4,.3),STONE*.8)
	b.box(o+Vector3(0.,1.5,6.2),Vector3(1.8,3.,.2),Color("5a3a28"))
	for i in 4:
		for s in [-1.,1.]:b.box(o+Vector3(s*8.3,h*.26,-5.4+i*3.2),Vector3(1.1,h*.52,.8),STONE*.9)
	c.light(o+Vector3(0.,4.,9.),Color(1.,.8,.5))

# Pazar: tezgâhlar, ortada kuyu ya da saatli dikilitaş.
static func market(c,q:Rect2,room:float,clock:bool):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	b.box(o,Vector3(q.size.x,.12,q.size.y),Color("b9a98c"))
	for i in 5:b.box(o+Vector3(0.,.07,(i-2)*q.size.y*.2),Vector3(q.size.x-.4,.02,.14),Color("a39479"))
	if clock and room>7.:
		b.box(o+Vector3.UP*.5,Vector3(3.4,1.,3.4),STONE)
		b.box(o+Vector3.UP*3.4,Vector3(1.7,5.8,1.7),STONE*1.05)
		for s in [Vector3(0.,0.,.88),Vector3(.88,0.,0.),Vector3(-.88,0.,0.)]:Kit.glow(b,o+s+Vector3.UP*5.5,Vector3(1.2,1.2,.1) if s.z>0. else Vector3(.1,1.2,1.2),Color("fff0c8"),Basis.IDENTITY,.8)
		b.box(o+Vector3(.12,5.6,.95),Vector3(.1,.5,.04),Kit.DARK)
		b.box(o+Vector3(.2,5.5,.95),Vector3(.44,.1,.04),Kit.DARK)
		b.rod(o+Vector3.UP*6.3,o+Vector3.UP*7.9,1.4,TILE[2],4,.05)
	else:
		b.rod(o,o+Vector3.UP*.9,1.4,STONE,12)
		b.rod(o+Vector3.UP*.9,o+Vector3.UP*.93,1.1,Color("2f5a68"),12)
		for s in [-1.,1.]:b.rod(o+Vector3(s*1.2,.9,0.),o+Vector3(s*1.2,2.5,0.),.09,BEAM[1],5)
		for z in [-1.,1.]:b.quad(o+Vector3(-1.7,2.4,z*1.2),o+Vector3(-1.7,3.2,0.),o+Vector3(1.7,3.2,0.),o+Vector3(1.7,2.4,z*1.2),TILE[0])
	var n=int(q.size.x/4.2)
	for row in [-1.,1.]:
		for i in n:
			var p=o+Vector3((i+.5)*q.size.x/n-q.size.x*.5,.06,row*q.size.y*.34)
			if rng.randf()<.12:continue
			var col=[Color("b83a2e"),Color("2f6f62"),Color("d8a13a"),Color("34567a"),Color("8a4a6a")][rng.randi()%5]
			b.box(p+Vector3(0.,.5,0.),Vector3(2.9,1.,1.2),Color("9a7550"))
			for k in 6:b.box(p+Vector3(-1.2+k*.48,1.1,.1),Vector3(.38,.24,.9),[Color("d9483b"),Color("e8b23a"),Color("6f9a3f"),Color("e07f3a"),Color("8a5a8a")][(k+i)%5])
			for k in 6:b.box(p+Vector3(-1.4+k*.56,2.3,.1),Vector3(.56,.08,2.),col if k%2==0 else Color("f3efe4"),Basis(Vector3.RIGHT,.3))
			for s in [-1.,1.]:b.rod(p+Vector3(s*1.45,0.,-.6),p+Vector3(s*1.45,2.5,-.6),.05,Color("7d5b3f"),5)
	c.light(o+Vector3(0.,3.6,3.),Color(1.,.76,.44))

static func garden(c,q:Rect2):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var had=b.tag
	b.tag=Vector2(6.,rng.randf())
	b.box(o+Vector3.UP*.04,Vector3(q.size.x,.12,q.size.y),Color("5f7a43"))
	b.tag=had
	for i in 4:b.box(o+Vector3(0.,.22,(i-1.5)*2.),Vector3(q.size.x-2.,.3,.8),[Color("6f9a3f"),Color("8a6f3f"),Color("b8573a"),Color("7f9a52")][i])
	for i in 4:b.box(o+[Vector3(0,.4,q.size.y*.5),Vector3(0,.4,-q.size.y*.5),Vector3(q.size.x*.5,.4,0),Vector3(-q.size.x*.5,.4,0)][i],Vector3(q.size.x+.3 if i<2 else .4,.8,.4 if i<2 else q.size.y+.3),STONE*.9)

static func lantern(b,p:Vector3,arm:Vector3)->Vector3:
	b.rod(p,p+Vector3.UP*.7,.16,Color("2b2d33"),7,.1)
	b.rod(p,p+Vector3.UP*3.9,.07,Color("2b2d33"),6)
	var t=p+Vector3.UP*4.1
	Kit.glow(b,t,Vector3(.42,.62,.42),Color("ffcf86"),Basis.IDENTITY,.7)
	b.rod(t+Vector3.UP*.34,t+Vector3.UP*.7,.38,Color("2b2d33"),4,.04)
	return t+arm*1.4

static func barrel(b,p:Vector3,rng):
	var col=Color("8a6846")*rng.randf_range(.86,1.1)
	b.rod(p,p+Vector3.UP*.45,.3,col,8,.38,false)
	b.rod(p+Vector3.UP*.45,p+Vector3.UP*.9,.38,col,8,.3)
	for y in [.2,.66]:b.rod(p+Vector3.UP*y,p+Vector3.UP*(y+.07),.37,Color("4a4a4e"),8,-1.,false)

static func cart(b,p:Vector3,turn:Basis,rng):
	b.box(p+Vector3.UP*.85,Vector3(2.2,.5,1.1),Color("7d5b3f"),turn)
	for s in [-1.,1.]:
		b.rod(p+turn*Vector3(-.2,.55,s*.62),p+turn*Vector3(-.2,.55,s*.72),.55,Color("5a4030"),10)
		b.rod(p+turn*Vector3(1.,.8,s*.4),p+turn*Vector3(2.1,.45,s*.4),.05,Color("5a4030"),5)
	for k in 5:b.rod(p+turn*Vector3(-.8+k*.4,1.05,0.),p+turn*Vector3(-.8+k*.4,1.45,0.),.34,[Color("d2ae5c"),Color("c98a3a"),Color("7f9a45")][(k+rng.randi())%3],6,.12)
