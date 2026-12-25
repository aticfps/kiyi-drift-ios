extends RefCounted
# Alp yaylası: teleferik, taş temelli dağ evleri, samanlıklar, soğan kubbeli kilise, çıngıraklı
# inekler, çiçekli çayırlar, dağ lokantası, alp boruları.
const Kit=preload("res://world/kit.gd")
const L=preload("res://world/land.gd")
const Mountain=preload("res://race/sites/mountain.gd")
const Resort=preload("res://race/sites/resort.gd")
const Windfarm=preload("res://race/sites/windfarm.gd")
const WOOD:=[Color("7a4d30"),Color("8f6040"),Color("68402a"),Color("9c7048")]
const LIME:=Color("efe7d6")
const SLATE:=[Color("6a5a50"),Color("7d4a3a"),Color("59606a")]
const FLOWERS:=[Color("d8432f"),Color("f0b63e"),Color("e8e4f0"),Color("9a6fd0"),Color("e87ab0")]

static func build(c):
	var rng=c.rng
	var track=c.track
	var box=track.box
	Resort.lift(c,box.position+Vector2(box.size.x*.08,box.size.y+4.),box.position+Vector2(box.size.x*.5,-14.),Color("c8372d"))
	Resort.lift(c,box.position+Vector2(box.size.x+10.,box.size.y*.9),box.position+Vector2(box.size.x*.7,-10.),Color("e0a92e"))
	Mountain.faces(c,Color("6f8a48"))
	c.beside([15.,13.],1,2.6,func(q,room,_k):
		if room<11. or Resort.rise(q)>4.4:return false
		church(c,q,minf(room,17.))
		return true,.35,61)
	c.beside([20.,14.],3,2.6,func(q,room,k):
		if room<7.6 or Resort.rise(q)>4.:return false
		inn(c,q,minf(room,10.4),k)
		return true,.6,31)
	var home=func(q,room,k):
		if room<6. or Resort.rise(q)>4.2:return false
		chalet(c,q,minf(room,rng.randf_range(6.6,9.)),k)
		return true
	c.beside([12.,10.],20,2.6,home,.2)
	c.beside([10.,8.],10,2.4,func(q,room,k):
		if room<4.4 or Resort.rise(q)>3.6:return false
		barn(c,q,k)
		return true,.7)
	c.beside([13.,9.],14,2.2,func(q,_room,_k):
		if Resort.rise(q)>6.:return false
		pasture(c,q)
		return true,.45)
	var n=[0]
	c.pack([[12.,10.],[13.,9.]],3.4,3.,.14,func(q,room):
		if track.beyond(q.get_center())>28. or n[0]>50:return false
		n[0]+=1
		if rng.randf()<.4 and home.call(q,room,n[0]):return true
		if Resort.rise(q)>6.:return false
		pasture(c,q)
		return true)
	c.lamps(46.,1.2,5.,Color(1.,.82,.54))
	c.along_road(13.,2.2,func(p,out,i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,1.6):return
		var b=c.at(q)
		var t=Basis(Vector3.UP.cross(out),Vector3.UP,out)
		match i%5:
			0:
				# Oyma yalak, içinde su.
				b.box(p+Vector3.UP*.45,Vector3(2.8,.7,1.1),WOOD[1],t)
				b.box(p+Vector3.UP*.8,Vector3(2.4,.04,.7),Color("6fb4c8"),t)
				b.rod(p+t*Vector3(-1.2,0.,.5),p+t*Vector3(-1.2,1.5,.5),.14,WOOD[2],6)
				b.rod(p+t*Vector3(-1.2,1.3,.5),p+t*Vector3(-.6,1.25,.1),.06,Color("8b8f94"),5)
			1:
				for k in 3:hay(b,p+t*Vector3((k-1)*1.3,0.,.2*(k%2)),rng)
			2:
				# Yön levhaları.
				b.rod(p,p+Vector3.UP*2.4,.09,WOOD[2],5)
				for k in 3:b.box(p+Vector3.UP*(2.2-.42*k),Vector3(1.4,.3,.08),Color("e8c23a"),t*Basis(Vector3.UP,[.3,-.5,.9][k]))
			3:
				for k in 14:
					var d=p+t*Vector3(rng.randf_range(-1.8,1.8),.18,rng.randf_range(-.6,1.4))
					b.box(d,Vector3(.2,.24,.2),FLOWERS[(i+k)%5],Basis(Vector3.UP,k))
			_:
				for r in 3:
					for k in 4-r:b.rod(p+t*Vector3(-1.4,.24+r*.42,(k-1.5+r*.5)*.48),p+t*Vector3(1.4,.24+r*.42,(k-1.5+r*.5)*.48),.23,WOOD[(k+r)%4]*1.1,6)
		c.busy.append([q,1.7]))
	c.sponsors(130.,1.3)

static func hay(b,o:Vector3,rng):
	b.rod(o+Vector3(-.5,.55,0.),o+Vector3(.5,.55,0.),.55,Color("d8b45c")*rng.randf_range(.9,1.06),9)
	for s in [-1.,1.]:b.rod(o+Vector3(s*.5,.55,0.),o+Vector3(s*.52,.55,0.),.3,Color("b89344"),7)

# Beşik çatı; mahyası z boyunca, cephesi yola ve kameraya bakar.
static func gable(b,o:Vector3,s:Vector3,rise:float,wall:Color,roof:Color,out:=1.1):
	var hx=s.x*.5
	var hz=s.z*.5
	for z in [-1.,1.]:b.tri(o+Vector3(-hx,s.y,z*hz),o+Vector3(0.,s.y+rise,z*hz),o+Vector3(hx,s.y,z*hz),wall)
	var k=rise/hx
	for e in [-1.,1.]:
		for r in 4:
			var x0=(hx+out)*r/4.
			var x1=(hx+out)*(r+1)/4.
			b.quad(o+Vector3(e*x1,s.y+rise-k*x1+.12,-hz-.7),o+Vector3(e*x0,s.y+rise-k*x0+.12,-hz-.7),o+Vector3(e*x0,s.y+rise-k*x0+.12,hz+out),o+Vector3(e*x1,s.y+rise-k*x1+.12,hz+out),roof*(1.-.05*(r%2))*(1. if e>0. else .9))
		var d=Vector3(e*(hx+out),-k*(hx+out),0.)
		var m=o+Vector3(0.,s.y+rise,hz+out)+d*.5
		b.box(m,Vector3(d.length(),.26,.14),roof*.7,Basis(Vector3.BACK,atan2(d.y,d.x)))

static func chalet(c,q:Rect2,high:float,k:int):
	var rng=c.rng
	var p=q.get_center()
	var b=c.at(p)
	var o=c.pad(q)-Vector3.UP*.1
	var w=q.size.x-3.
	var d=q.size.y-3.
	var rise=w*.24
	var wall=high-rise-.3
	var low=wall*.46
	var wood=WOOD[k%4]
	b.box(o+Vector3(0.,low*.5-1.5,0.),Vector3(w,low+3.,d),LIME)
	b.box(o+Vector3(0.,-.9,0.),Vector3(w+.3,2.4,d+.3),Color("8d8a83"))
	b.box(o+Vector3(0.,(low+wall)*.5,.15),Vector3(w+.2,wall-low,d+.5),wood)
	gable(b,o+Vector3(0.,0.,.15),Vector3(w+.2,wall,d+.5),rise,wood*.94,SLATE[k%3])
	var f=d*.5+.42
	# Balkon, sardunyalar.
	b.box(o+Vector3(0.,low+.05,f+.4),Vector3(w+.4,.16,1.1),wood*.8)
	for i in int(w/.7):b.box(o+Vector3(-w*.5+.35+i*.7,low+.5,f+.88),Vector3(.12,.72,.08),wood*1.2)
	for i in int(w/.55):b.box(o+Vector3(-w*.5+.3+i*.55,low+.92,f+.95),Vector3(.4,.34,.34),FLOWERS[0] if i%3!=1 else FLOWERS[4],Basis(Vector3.UP,i*.6))
	for i in 3:
		var x=(i-1)*w*.32
		Kit.glow(b,o+Vector3(x,low+1.1,f+.04),Vector3(.9,1.2,.08),Color("ffcf86"),Basis.IDENTITY,.3)
		for s in [-1.,1.]:b.box(o+Vector3(x+s*.66,low+1.1,f+.06),Vector3(.34,1.3,.08),[Color("3f7a4a"),Color("b8412f"),Color("3a5f8a")][k%3])
		if i!=1:Kit.glow(b,o+Vector3(x,low*.5,d*.5+.06),Vector3(1.,1.1,.08),Color("ffcf86"),Basis.IDENTITY,.3)
	b.box(o+Vector3(0.,1.05,d*.5+.06),Vector3(1.1,2.1,.1),wood*.7)
	b.rod(o+Vector3(0.,wall+rise*.45,f+.05),o+Vector3(0.,wall+rise*.45,f+.1),.36,LIME,10)
	b.box(o+Vector3(w*.26,wall+rise*.9,-d*.2),Vector3(.8,1.5,.8),Color("a89f92"))
	c.vents.append([o+Vector3(w*.26,wall+rise+1.,-d*.2),.5])
	for i in 9:b.rod(o+Vector3(w*.5+.2,.2+.34*int(i/3.),-d*.3+(i%3)*.36),o+Vector3(w*.5+1.,.2+.34*int(i/3.),-d*.3+(i%3)*.36),.17,WOOD[(i+k)%4]*1.2,6)
	if rng.randf()<.5:c.person(o+Vector3(-w*.3,low+.12,f+.5),Basis.IDENTITY)

# Dağ lokantası: uzun ev, teras, kırmızı şemsiyeler, levha.
static func inn(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=c.pad(q)-Vector3.UP*.1
	var h=high-2.6
	b.box(o-Vector3.UP*1.4,Vector3(19.,2.9,13.),Color("8d8a83"))
	var m=o+Vector3(0.,0.,-2.6)
	b.box(m+Vector3.UP*h*.5,Vector3(16.,h,6.4),LIME)
	b.box(m+Vector3.UP*h*.76,Vector3(16.2,h*.48,6.7),WOOD[k%4])
	Kit.hut(b,m+Vector3.UP*(h-1.4),Basis.IDENTITY,Vector3(16.2,1.4,6.6),WOOD[k%4],SLATE[(k+1)%3],c.rng)
	for i in 6:
		Kit.glow(b,m+Vector3(-6.5+i*2.6,h*.72,3.42),Vector3(1.3,1.2,.08),Color("ffcf86"),Basis.IDENTITY,.3)
		b.box(m+Vector3(-6.5+i*2.6,h*.72-.8,3.6),Vector3(1.6,.34,.4),FLOWERS[0])
		if i!=2:Kit.glow(b,m+Vector3(-6.5+i*2.6,h*.24,3.26),Vector3(1.3,1.3,.08),Color("ffcf86"),Basis.IDENTITY,.3)
	b.box(m+Vector3(0.,h*.46,3.5),Vector3(8.6,1.1,.2),WOOD[2])
	Kit.words(b,["EDELMOOR","ALPENROSE","SONNENHOF"][k%3],m+Vector3(0.,h*.46,3.64),.7,Color("f3e6c0"))
	for i in 5:
		var p=o+Vector3(-7.2+i*3.6,.05,3.6+.8*(i%2))
		b.rod(p,p+Vector3.UP*2.3,.05,LIME,4)
		b.rod(p+Vector3.UP*2.,p+Vector3.UP*2.7,1.5,FLOWERS[0] if i%2==0 else LIME,8,.1)
		b.rod(p+Vector3.UP*.7,p+Vector3.UP*.8,.7,WOOD[3],8)
		c.person(p+Vector3(.9,0.,.2),Basis(Vector3.UP,PI*.5))
	for i in 18:b.box(o+Vector3(-9.2+i*1.08,.55,6.3),Vector3(.12,1.,.12),WOOD[1])
	b.box(o+Vector3(0.,1.05,6.3),Vector3(19.,.14,.18),WOOD[1])
	c.light(o+Vector3(0.,2.6,5.),Color(1.,.8,.54))

static func barn(c,q:Rect2,k:int):
	var b=c.at(q.get_center())
	var o=c.pad(q)-Vector3.UP*.1
	b.box(o-Vector3.UP*1.2,Vector3(7.6,2.6,5.6),Color("8d8a83"))
	b.box(o+Vector3.UP*1.3,Vector3(7.,2.4,5.),WOOD[2])
	gable(b,o+Vector3.UP*.1,Vector3(7.,2.4,5.),1.7,WOOD[2]*.92,SLATE[k%3],.7)
	for i in 8:b.box(o+Vector3(-3.1+i*.88,1.3,2.53),Vector3(.1,2.4,.06),WOOD[1]*.8)
	b.box(o+Vector3(0.,1.1,2.56),Vector3(2.4,2.1,.06),Color("2c2420"))
	for i in 3:hay(b,o+Vector3(-.8+i*.8,.1,3.),c.rng)
	Windfarm.beast(b,o+Vector3(2.9,-.1,4.2),Basis(Vector3.UP,-.4),true,c.rng)

# Çayır: inekler, çit parçaları, çiçek öbekleri.
static func pasture(c,q:Rect2):
	var rng=c.rng
	var b=c.at(q.get_center())
	for i in 3+rng.randi()%3:
		var p=q.position+q.size*Vector2(rng.randf_range(.12,.88),rng.randf_range(.15,.85))
		var t=Basis(Vector3.UP,rng.randf()*TAU)
		Windfarm.beast(b,L.xyz(p),t,true,rng)
		b.box(L.xyz(p)+t*Vector3(1.15,1.12,0.),Vector3(.2,.24,.24),Color("e0b03a"),t)
	for i in 46:
		var p=q.position+q.size*Vector2(rng.randf(),rng.randf())
		b.box(L.xyz(p,.16),Vector3(.24,.26,.24)*rng.randf_range(.7,1.2),FLOWERS[rng.randi()%5],Basis(Vector3.UP,i))
	var had=null
	for i in 8:
		var o=L.xyz(q.position+Vector2(q.size.x*i/7.,.3))
		b.rod(o,o+Vector3.UP*1.1,.09,WOOD[3],5)
		if had!=null:
			for y in [.5,.92]:b.rod(had+Vector3.UP*y,o+Vector3.UP*y,.06,WOOD[3]*1.1,4)
		had=o

static func church(c,q:Rect2,high:float):
	var b=c.at(q.get_center())
	var o=c.pad(q)-Vector3.UP*.1
	b.box(o-Vector3.UP*1.4,Vector3(14.,3.,11.),Color("8d8a83"))
	var m=o+Vector3(1.6,0.,-1.)
	b.box(m+Vector3.UP*2.2,Vector3(9.,4.6,6.),LIME)
	Kit.hut(b,m+Vector3.UP*3.,Basis.IDENTITY,Vector3(9.,1.4,6.),LIME,SLATE[1],c.rng)
	for i in 3:Kit.glow(b,m+Vector3(-2.6+i*2.6,2.4,3.04),Vector3(.8,2.2,.08),Color("ffcf6a"),Basis.IDENTITY,.4)
	var t=o+Vector3(-4.6,0.,0.)
	var h=high*.6
	b.box(t+Vector3.UP*h*.5,Vector3(3.4,h,3.4),LIME*1.03)
	b.box(t+Vector3.UP*(h+.1),Vector3(3.9,.3,3.9),SLATE[1])
	b.rod(t+Vector3(0.,h*.74,1.7),t+Vector3(0.,h*.74,1.78),.9,Color("23344d"),12)
	b.box(t+Vector3(0.,h*.74+.26,1.84),Vector3(.12,.6,.06),Color("f0c850"))
	b.box(t+Vector3(.2,h*.74,1.84),Vector3(.5,.12,.06),Color("f0c850"))
	var y=h+.2
	var z=[[0.,1.1],[.7,1.5],[1.5,1.35],[2.2,.7],[2.8,.36],[high-h-1.,.06]]
	for i in 5:b.rod(t+Vector3.UP*(y+z[i][0]),t+Vector3.UP*(y+z[i+1][0]),z[i][1]*1.3,Color("4f7f72")*(1.-.05*(i%2)),10,z[i+1][1]*1.3,false)
	b.rod(t+Vector3.UP*(high-.8),t+Vector3.UP*high,.05,Color("f0c850"),4)
