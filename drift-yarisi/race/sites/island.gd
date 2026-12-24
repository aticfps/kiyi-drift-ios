extends RefCounted
# Tropik ada: palmiyeler, kazıklı saz evler, plaj barı, yatlar, sörf tahtaları, voleybol sahası.
const Kit=preload("res://world/kit.gd")
const L=preload("res://world/land.gd")
const Shore=preload("res://race/sites/shore.gd")
const THATCH:=[Color("c9a262"),Color("b58f52"),Color("d3b075")]
const WOOD:=[Color("8a6846"),Color("a07c54"),Color("73563c")]
const CLOTH:=[Color("e8613a"),Color("2fa6a8"),Color("f3c04a"),Color("e98aa8"),Color("f3efe4")]

static func build(c):
	var rng=c.rng
	var track=c.track
	var sea:float=c.data.sea
	# Suyun üstündeki evler: lagünde ve kıyıda, tahta yolla karaya bağlı.
	var lagoon=track.pools[0]
	for i in 9:
		var a=TAU*i/9.+.3
		var p=Vector2(lagoon[0],lagoon[1])+Vector2(cos(a)*lagoon[2],sin(a)*lagoon[3])*.78
		villa(c,p,(p-Vector2(lagoon[0],lagoon[1])).normalized(),lagoon[4])
	var x=track.box.position.x-10.
	while x<track.box.end.x+20.:
		villa(c,Vector2(x,sea-11.-3.*sin(x)),Vector2.DOWN,0.)
		x+=34. if int(x)%2==0 else 19.
	for k in 2:yacht(c,Vector2(lerpf(track.box.position.x,track.box.end.x,.32+.42*k),sea-24.),k)
	c.beside([18.,13.],3,2.6,func(q,room,_k):
		if room<6. or track.shore(q.get_center())<8.:return false
		bar(c,q)
		return true,.1)
	c.beside([17.,10.],2,2.6,func(q,_room,_k):
		if track.shore(q.get_center())<6.:return false
		court(c,q)
		return true,.4)
	c.beside([9.,8.],15,2.8,func(q,room,_k):
		var p=q.get_center()
		if room<5.4 or track.shore(p)<9.:return false
		hut(c,L.xyz(p),3.1)
		return true)
	# Kumsal: şemsiye ve şezlong, sörf tahtaları, kanolar.
	for i in 260:
		var p=Vector2(rng.randf_range(track.box.position.x-30.,track.box.end.x+30.),sea+rng.randf_range(3.,18.))
		if i%3==0:
			var a=rng.randf()*TAU
			p=Vector2(lagoon[0],lagoon[1])+Vector2(cos(a)*(lagoon[2]+5.),sin(a)*(lagoon[3]+5.))
		var d=track.shore(p)
		if d<1.6 or d>12. or track.beyond(p)<1.8 or not c.empty(p,2.) or not c.clear_of(p,2.6):continue
		var o=L.xyz(p)
		var b=c.at(p)
		c.busy.append([p,2.])
		if i%5==0:
			for k in 3:
				var t=Basis(Vector3.RIGHT,-.18)*Basis(Vector3.BACK,(k-1)*.12)
				b.box(o+Vector3((k-1)*.7,1.1,0.),Vector3(.5,2.3,.09),CLOTH[(k+i)%5],t)
				b.box(o+Vector3((k-1)*.7,1.1,.06),Vector3(.1,2.2,.04),CLOTH[(k+i+2)%5],t)
		elif i%5==1:Shore.boat(b,o+Vector3.UP*.3,Basis(Vector3.UP,rng.randf()*TAU),CLOTH[rng.randi()%4])
		else:
			b.rod(o,o+Vector3.UP*2.2,.07,WOOD[1],5)
			b.rod(o+Vector3.UP*1.8,o+Vector3.UP*2.7,1.7,THATCH[i%3],9,.1)
			for s in [-1.,1.]:b.box(o+Vector3(s*1.,.2,.9),Vector3(.7,.12,1.7),CLOTH[rng.randi()%5],Basis(Vector3.RIGHT,-.1))
	palms(c,.62)
	# Yol kenarında meşaleler; gece ışık verir.
	c.along_road(15.,1.5,func(p,out,i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,.4) or track.shore(q)<1.:return
		var b=c.at(q)
		b.rod(p,p+Vector3.UP*2.6,.07,WOOD[2],5)
		b.rod(p+Vector3.UP*2.4,p+Vector3.UP*2.8,.12,THATCH[0],6,.2)
		Kit.glow(b,p+Vector3.UP*3.,Vector3(.24,.42,.24),Color("ffa63a"),Basis(Vector3.UP,i*.7),.75)
		if i%2==0:c.light(p+Vector3.UP*2.8-out,Color(1.,.68,.34))
		c.busy.append([q,.5]),true)
	c.sponsors(120.,1.3)

# Palmiye kalıpları: eğri gövde, sarkan yapraklar, hindistan cevizleri.
static func palm(b,d,high:float,green:Color):
	b.tag=Vector2(5.,.2)
	var lean=Vector3(d.randf_range(-.22,.22),0.,d.randf_range(-.2,.2))*high
	var at=Vector3.ZERO
	var n=7
	for i in n:
		var t=(i+1)/float(n)
		var to=Vector3(lean.x*t*t,high*t,lean.z*t*t)
		b.rod(at,to,.24-.02*i,Color("a08763")*(1. if i%2==0 else .88),6,.2-.02*i,false)
		at=to
	for i in 4:b.rod(at+Vector3(cos(i*1.6)*.26,-.3,sin(i*1.6)*.26),at+Vector3(cos(i*1.6)*.26,-.02,sin(i*1.6)*.26),.17,Color("7a5a36"),6,.1)
	b.tag=Vector2.ZERO
	var fronds=11
	for i in fronds:
		var a=TAU*i/fronds+d.randf_range(-.2,.2)
		var out=Vector3(cos(a),0.,sin(a))
		var side=Vector3(-sin(a),0.,cos(a))
		var rise=d.randf_range(.5,1.05)
		var long_=d.randf_range(2.5,3.2)
		var tone=green*d.randf_range(.86,1.12)
		var had=[at,at]
		var mid=at
		for k in 5:
			var t=(k+1)/5.
			var p=at+out*long_*t+Vector3.UP*(rise*sin(t*2.2)-1.9*t*t*(1.25-rise*.4))
			var w=[.42,.62,.6,.42,.02][k]
			var l=p+side*w-Vector3.UP*w*.5
			var r=p-side*w-Vector3.UP*w*.5
			b.quad(mid,had[0],l,p,tone)
			b.quad(mid,p,r,had[1],tone*.86)
			had=[l,r]
			mid=p

static func palms(c,share:float,near:=99.):
	var rng=c.rng
	var track=c.track
	var kinds=[]
	for i in 5:kinds.append([c.mesh_of(func(b,d):palm(b,d,[6.4,5.2,7.6,4.2,6.8][i],[Color("5f9440"),Color("6fa046"),Color("57883c"),Color("7aa84c"),Color("639a48")][i]),i+500),[],true])
	var area=track.box.grow(44.)
	var gap=6.2
	var y=area.position.y
	while y<area.end.y:
		var x=area.position.x
		while x<area.end.x:
			var p=Vector2(x,y)+Vector2(rng.randf(),rng.randf())*gap*.9
			x+=gap
			var d=track.shore(p)
			if d<4. or d>near or rng.randf()>share*(.45+.55*sin(p.x*.05+1.)*sin(p.y*.06)+(.35 if d<16. else 0.)):continue
			var k=rng.randi()%5
			var s=rng.randf_range(.85,1.12)
			if not c.empty(p,1.3) or not c.clear_of(p,[6.4,5.2,7.6,4.2,6.8][k]*s+1.):continue
			c.busy.append([p,.8])
			kinds[k][1].append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU)*Basis.from_scale(Vector3(s,s,s)),L.xyz(p,-.1)))
		y+=gap
	c.plant(kinds)

# Saz çatılı yuvarlak kulübe.
static func hut(c,o:Vector3,r:float):
	var rng=c.rng
	var b=c.at(Vector2(o.x,o.z))
	b.rod(o-Vector3.UP*.8,o+Vector3.UP*.3,r+.7,WOOD[1],10)
	b.rod(o+Vector3.UP*.3,o+Vector3.UP*2.4,r,Color("e3d3ac") if rng.randf()<.5 else WOOD[1]*1.1,10)
	b.box(o+Vector3(0.,1.3,r-.1),Vector3(1.1,2.,.3),CLOTH[rng.randi()%5])
	Kit.glow(b,o+Vector3(r*.62,1.5,r*.72),Vector3(.8,.8,.2),Color("ffc673"),Basis(Vector3.UP,.7),.25)
	roof(b,o+Vector3.UP*2.3,r+1.,2.7,THATCH[rng.randi()%3])

static func roof(b,o:Vector3,r:float,high:float,col:Color):
	for k in 3:b.rod(o+Vector3.UP*high*k*.3,o+Vector3.UP*high*(k*.3+.44),r*(1.-k*.3),col*(1.-.07*(k%2)),12,r*(.58-k*.26) if k<2 else .08)
	b.rod(o+Vector3.UP*high*.98,o+Vector3.UP*(high+.4),.14,col*.7,5)

# Suyun üstünde kazıklı ev.
static func villa(c,p:Vector2,way:Vector2,level:float):
	var track=c.track
	var q=Rect2(p-Vector2(4.4,4.4),Vector2(8.8,8.8))
	if track.shore(p)>-1.5 or track.beyond(p)<7. or track.overhead(p)>=0 or not c.empty(p,4.6) or c.headroom(q)<6.4:return
	c.busy.append([p,5.])
	var b=c.at(p)
	var o=Vector3(p.x,level+1.1,p.y)
	for i in 7:b.rod(o+Vector3(cos(TAU*i/7.)*3.4,-2.6,sin(TAU*i/7.)*3.4),o+Vector3(cos(TAU*i/7.)*3.4,0.,sin(TAU*i/7.)*3.4),.17,WOOD[2],6)
	b.box(o,Vector3(8.4,.22,8.),WOOD[1])
	for i in 9:b.box(o+Vector3(-3.9+i*.98,.12,0.),Vector3(.06,.03,8.),WOOD[2])
	hut(c,o+Vector3(0.,.5,-.8),2.5)
	b.box(o+Vector3(-2.8,.4,2.9),Vector3(.8,.14,1.8),CLOTH[int(p.x)%2])
	c.light(o+Vector3(0.,1.6,4.6),Color(1.,.76,.44))
	var x=Vector3(way.x,0.,way.y)
	var turn=Basis(x,Vector3.UP,x.cross(Vector3.UP))
	for k in 16:
		var s=o+x*(4.4+k)
		var at=Vector2(s.x,s.z)
		if track.beyond(at)<1.6 or not c.empty(at,.6) and k>1:break
		if track.shore(at)>3.:break
		c.at(at).box(s-Vector3.UP*.1*minf(k,6.),Vector3(.9,.12,1.5),WOOD[k%2],turn)
		if k%3==0:
			for z in [-1.,1.]:c.at(at).rod(s+turn.z*z*.75-Vector3.UP*2.4,s+turn.z*z*.75+Vector3.UP*.5,.09,WOOD[2],5)

static func bar(c,q:Rect2):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	b.box(o-Vector3.UP*.3,Vector3(q.size.x-1.,.9,q.size.y-1.),WOOD[1])
	for i in 9:b.box(o+Vector3(0.,.16,-5.4+i*1.35),Vector3(q.size.x-1.,.02,.07),WOOD[2])
	var h=o+Vector3(-2.,.15,-1.4)
	for x in [-1.,1.]:
		for z in [-1.,1.]:b.rod(h+Vector3(x*3.4,0.,z*2.),h+Vector3(x*3.4,2.7,z*2.),.14,WOOD[2],6)
	b.box(h+Vector3(0.,.6,2.),Vector3(7.,1.2,.6),WOOD[0])
	b.box(h+Vector3(0.,1.24,2.),Vector3(7.4,.1,.9),THATCH[2])
	b.box(h+Vector3(0.,1.4,-1.8),Vector3(6.4,2.4,.3),WOOD[2])
	for i in 14:b.rod(h+Vector3(-2.7+(i%7)*.9,1.2+.8*int(i/7.),-1.5),h+Vector3(-2.7+(i%7)*.9,1.7+.8*int(i/7.),-1.5),.12,[Color("4f8a5a"),Color("c9682c"),Color("e8e0c8"),Color("a63d5a")][i%4],6,.05)
	for z in [-1.,1.]:b.quad(h+Vector3(-4.6,2.4,z*3.4),h+Vector3(-3.8,4.6,0.),h+Vector3(3.8,4.6,0.),h+Vector3(4.6,2.4,z*3.4),THATCH[0]*(1. if z>0. else .86))
	for x in [-1.,1.]:b.tri(h+Vector3(x*4.6,2.4,3.4),h+Vector3(x*3.8,4.6,0.),h+Vector3(x*4.6,2.4,-3.4),THATCH[1])
	b.box(h+Vector3(0.,2.3,3.3),Vector3(4.6,.9,.12),Color("23424a"))
	Kit.words(b,"TIKI BAR",h+Vector3(0.,2.3,3.4),.56,Color("ffd34d"),Basis.IDENTITY,.95)
	for i in 5:
		b.rod(h+Vector3(-2.8+i*1.4,0.,3.2),h+Vector3(-2.8+i*1.4,.8,3.2),.07,WOOD[2],5)
		b.rod(h+Vector3(-2.8+i*1.4,.8,3.2),h+Vector3(-2.8+i*1.4,.9,3.2),.3,CLOTH[i%5],8)
	for i in 2:
		var p=o+Vector3(5.4,.15,-2.6+i*4.4)
		b.rod(p,p+Vector3.UP*2.4,.06,WOOD[2],5)
		b.rod(p+Vector3.UP*2.,p+Vector3.UP*2.9,1.7,THATCH[i],9,.1)
		b.rod(p+Vector3.UP*.7,p+Vector3.UP*.8,.8,WOOD[0],10)
		for k in 2:c.person(p+Vector3(k*2.-1.,0.,.6),Basis(Vector3.UP,k*PI))
	for i in 10:Kit.glow(b,h+Vector3(-4.4+i,2.2-.24*sin(PI*fmod(i*.25,1.)),3.5),Vector3(.18,.2,.18),CLOTH[i%4].lerp(Color.WHITE,.25),Basis.IDENTITY,.85)
	c.light(h+Vector3(0.,2.4,5.),Color(1.,.74,.42))

# Kum voleybolu.
static func court(c,q:Rect2):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	b.box(o+Vector3.UP*.03,Vector3(15.,.1,8.),Color("ead7a8"))
	for s in [-1.,1.]:
		b.box(o+Vector3(0.,.1,s*3.8),Vector3(14.6,.03,.14),CLOTH[1])
		b.box(o+Vector3(s*7.2,.1,0.),Vector3(.14,.03,7.7),CLOTH[1])
		b.rod(o+Vector3(0.,0.,s*4.2),o+Vector3(0.,2.7,s*4.2),.09,WOOD[2],6)
		for k in 2:c.person(o+Vector3(s*(2.6+k*2.4),0.,(k*2-1)*1.8),Basis(Vector3.UP,s*PI*.5))
	for y in [1.7,2.1,2.5]:b.rod(o+Vector3(0.,y,-4.2),o+Vector3(0.,y,4.2),.035,Color("f3efe4"),4)
	for k in 9:b.rod(o+Vector3(0.,1.7,-4.+k),o+Vector3(0.,2.5,-4.+k),.025,Color("f3efe4"),3)
	b.rod(o+Vector3(1.2,3.,.8),o+Vector3(1.2,3.35,.8),.2,Color("f3c04a"),8)

# Açıkta demirli yat; dalgada salınır.
static func yacht(c,p:Vector2,k:int):
	var node=Node3D.new()
	node.position=Vector3(p.x,0.,p.y)
	node.rotation.y=.2-.5*k
	c.add_child(node)
	var b=c.batch()
	var white=Color("f3f0e8")
	var rings=[[-7.,2.],[-3.,2.5],[3.,2.3],[7.4,1.2],[10.,.08]]
	for i in 4:
		var a=rings[i]
		var z=rings[i+1]
		var ya=1.7+.06*i*i
		var yz=1.7+.06*(i+1)*(i+1)
		for s in [-1.,1.]:
			b.quad(Vector3(a[0],ya,s*a[1]),Vector3(z[0],yz,s*z[1]),Vector3(z[0]-.6,-.4,s*z[1]*.7),Vector3(a[0]-(.6 if i>0 else 0.),-.4,s*a[1]*.7),white*(1. if s>0. else .93))
			b.quad(Vector3(a[0],ya-.5,s*a[1]*1.005),Vector3(z[0],yz-.5,s*z[1]*1.005),Vector3(z[0],yz-.75,s*z[1]),Vector3(a[0],ya-.75,s*a[1]),Color("25465f"))
		b.quad(Vector3(a[0],ya-.1,-a[1]),Vector3(z[0],yz-.1,-z[1]),Vector3(z[0],yz-.1,z[1]),Vector3(a[0],ya-.1,a[1]),Color("b98d5c"))
	b.quad(Vector3(-7.,1.7,-2.),Vector3(-7.,1.7,2.),Vector3(-7.,-.4,1.4),Vector3(-7.,-.4,-1.4),white*.9)
	if k==0:
		b.box(Vector3(-.4,2.5,0.),Vector3(8.,1.6,3.6),white)
		b.box(Vector3(-.2,2.6,0.),Vector3(8.06,.7,3.66),Color("22303a"))
		b.box(Vector3(-1.4,4.,0.),Vector3(5.,1.3,3.),white)
		b.box(Vector3(-1.2,4.1,0.),Vector3(5.06,.6,3.06),Color("22303a"))
		b.box(Vector3(-1.6,4.8,0.),Vector3(5.6,.16,3.4),white)
		b.rod(Vector3(-2.4,4.8,0.),Vector3(-2.8,7.,0.),.09,white,5)
	else:
		b.box(Vector3(.4,2.2,0.),Vector3(4.6,.9,2.2),white)
		b.rod(Vector3(1.2,1.6,0.),Vector3(1.2,14.,0.),.12,Color("d8d3c6"),6)
		b.tri(Vector3(1.,13.4,0.),Vector3(1.,2.8,0.),Vector3(-6.2,2.8,.8),Color("f3efe4"))
		b.tri(Vector3(1.4,12.4,0.),Vector3(9.4,2.2,.1),Vector3(1.4,2.6,.4),CLOTH[1])
	b.put(node,c.objects)
	c.waves.append([node,k*2.])
