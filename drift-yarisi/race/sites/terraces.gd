extends RefCounted
# Denize inen beyaz kasaba: üst üste küp evler, tonoz damlar, mavi kubbeli kiliseler, yel
# değirmenleri, begonviller, sahilde kafeler.
const Kit=preload("res://world/kit.gd")
const L=preload("res://world/land.gd")
const Resort=preload("res://race/sites/resort.gd")
const Island=preload("res://race/sites/island.gd")
const WHITE:=[Color("f1eee6"),Color("ece6da"),Color("f4f1ea"),Color("eadfcb")]
const SOFT:=[Color("e6b99a"),Color("ecd39a"),Color("d99a86")]
const BLUE:=[Color("2f6fb0"),Color("3f86c4"),Color("2b5f98"),Color("3a9aa0")]
const PINK:=[Color("d8488f"),Color("e06aa8"),Color("c23a7c")]

static func build(c):
	var rng=c.rng
	var track=c.track
	c.beside([11.,11.],5,2.4,func(q,room,k):
		if room<10. or Resort.rise(q)>5. or track.shore(q.get_center())<8.:return false
		mill(c,q,minf(room,12.),k)
		return true,.35)
	c.beside([15.,12.],5,2.4,func(q,room,k):
		if room<8.6 or Resort.rise(q)>5. or track.shore(q.get_center())<8.:return false
		church(c,q,minf(room,13.),k)
		return true,.75)
	c.beside([16.,9.],6,2.2,func(q,room,k):
		if room<4. or Resort.rise(q)>2.6 or track.shore(q.get_center())<5.:return false
		cafe(c,q,k)
		return true,.1)
	var make=func(q,room,_k):
		if room<4.4 or Resort.rise(q)>5.6 or track.shore(q.get_center())<7.:return false
		house(c,q,minf(room,rng.randf_range(5.4,10.5)))
		return true
	c.beside([12.,10.],38,2.2,make)
	c.beside([8.,8.],26,2.2,make,.2)
	c.pack([[11.,9.],[8.,7.]],2.6,.9,.55,func(q,room):
		return track.beyond(q.get_center())<34. and make.call(q,room,0))
	for i in 4:Island.yacht(c,Vector2(lerpf(track.box.position.x+20.,track.box.end.x-20.,i/3.),c.data.sea-20.-5.*(i%2)),1-i%2)
	# Küçük iskeleler ve renkli sandallar.
	for i in 7:
		var x=lerpf(track.box.position.x,track.box.end.x,(i+.5)/7.)
		var b=c.at(Vector2(x,c.data.sea))
		for k in 7:b.box(Vector3(x,.72,c.data.sea+3.-k*1.3),Vector3(1.8,.14,1.1),Color("a5825a")*(1. if k%2==0 else .9))
		for k in 3:
			for s in [-.8,.8]:b.rod(Vector3(x+s,-1.,c.data.sea+1.-k*3.),Vector3(x+s,1.1,c.data.sea+1.-k*3.),.1,Color("7d5b3f"),5)
		for s in [-1.,1.]:
			var o=Vector3(x+s*2.4,.15,c.data.sea-3.6-s)
			b.box(o,Vector3(1.2,.55,3.4),[BLUE[0],Color("d8482f"),Color("f0b63e"),WHITE[0]][(i+int(s>0.))%4])
			b.box(o+Vector3.UP*.26,Vector3(.8,.1,2.8),Color("8a6846"))
	# Saksılar, taş merdivenler, lambalar.
	c.along_road(11.,1.3,func(p,out,i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,.4):return
		var b=c.at(q)
		if i%3==0:
			c.light(Kit.lamp(b,p,-out,4.6,1.,Color("2f4a66"),Color("ffdca0")),Color(1.,.82,.55))
		else:
			b.rod(p,p+Vector3.UP*.7,.34,[Color("c4694a"),WHITE[0],BLUE[1]][i%3],8,.48)
			bloom(b,p+Vector3.UP*.95,.62,PINK[i%3],rng)
		c.busy.append([q,.6]))
	c.sponsors(150.,1.3)

static func bloom(b,o:Vector3,r:float,col:Color,rng):
	for i in 7:
		var a=i*2.4
		var d=Vector3(cos(a)*r*.55,sin(i*1.7)*r*.4,sin(a)*r*.45)
		b.box(o+d,Vector3.ONE*r*rng.randf_range(.55,.8),(col if i%3!=0 else Color("4f7a45"))*rng.randf_range(.9,1.1),Basis(Vector3(1.,1.,0.).normalized(),a))

# Bir küp: bazen tonoz damlı; mavi kapı ve kepenkler.
static func cube(b,o:Vector3,s:Vector3,col:Color,door:Color,rng,vault:=false):
	b.box(o+Vector3.UP*(s.y*.5-.6),Vector3(s.x,s.y+1.2,s.z),col)
	if vault:
		var n=7
		var r=s.x*.5
		for i in n:
			var a=PI*i/n
			var e=PI*(i+1)/n
			var u=Vector3(-cos(a)*r,s.y+sin(a)*r*.5,0.)
			var v=Vector3(-cos(e)*r,s.y+sin(e)*r*.5,0.)
			var z=Vector3(0.,0.,s.z*.5)
			b.quad(o+u+z,o+u-z,o+v-z,o+v+z,col*(1.03 if i<n/2 else .95))
			b.tri(o+Vector3(0.,s.y,0.)+z,o+u+z,o+v+z,col)
		Kit.glow(b,o+Vector3(0.,s.y+r*.2,s.z*.5+.03),Vector3(r*.5,r*.24,.05),Color("ffd28a"),Basis.IDENTITY,.3)
	else:
		for i in 4:b.box(o+[Vector3(0.,s.y+.2,s.z*.5-.12),Vector3(0.,s.y+.2,-s.z*.5+.12),Vector3(s.x*.5-.12,s.y+.2,0.),Vector3(-s.x*.5+.12,s.y+.2,0.)][i],Vector3(s.x if i<2 else .26,.44,.26 if i<2 else s.z),col*1.04)
		b.box(o+Vector3.UP*(s.y+.02),Vector3(s.x-.5,.05,s.z-.5),Color("d8c9ae"))
		attic(b,o+Vector3.UP*(s.y+.05),s,door,rng)
	var n=maxi(1,int(s.x/2.5))
	var at=rng.randi()%n
	for i in n:
		var p=o+Vector3((i+.5)*s.x/n-s.x*.5,0.,s.z*.5+.03)
		if i==at:
			b.box(p+Vector3.UP*1.02,Vector3(1.05,2.04,.1),door)
			b.rod(p+Vector3(0.,2.04,-.02),p+Vector3(0.,2.04,.06),.52,door*1.08,10)
		elif s.y>2.2:
			Kit.glow(b,p+Vector3.UP*1.5,Vector3(.76,1.,.06),Color("ffc673"),Basis.IDENTITY,.2)
			for e in [-1.,1.]:b.box(p+Vector3(e*.58,1.5,.05),Vector3(.34,1.1,.08),door)

# Düz damın üstü: çamaşır ipi, su deposu, saksılar, şezlong.
static func attic(b,o:Vector3,s:Vector3,door:Color,rng):
	if s.x<3. or s.z<2.6:return
	var k=rng.randi()%4
	if k==0:
		for e in [-1.,1.]:b.rod(o+Vector3(e*s.x*.34,0.,-.3),o+Vector3(e*s.x*.34,1.5,-.3),.06,Color("8a6846"),5)
		b.rod(o+Vector3(-s.x*.34,1.45,-.3),o+Vector3(s.x*.34,1.45,-.3),.025,Kit.DARK,3)
		for i in int(s.x*.68/.8):b.box(o+Vector3(-s.x*.34+.5+i*.8,1.08,-.3),Vector3(.6,.7,.05),[WHITE[0],Color("d8482f"),BLUE[1],Color("e8c04a")][(i*3+rng.randi()%2)%4],Basis(Vector3.RIGHT,.25))
	elif k==1:
		b.rod(o+Vector3(s.x*.2,.5,-s.z*.2),o+Vector3(s.x*.2+1.3,.5,-s.z*.2),.42,Color("b9bdbf"),8)
		b.box(o+Vector3(s.x*.2+.6,.35,-s.z*.2+.8),Vector3(1.6,.08,1.1),Color("2c4a6a"),Basis(Vector3.RIGHT,.5))
	elif k==2:
		for i in 2:b.box(o+Vector3(-s.x*.2+i*1.1,.25,0.),Vector3(.7,.14,1.7),[door,Color("e8c04a")][i])
		b.rod(o+Vector3(s.x*.22,0.,0.),o+Vector3(s.x*.22,1.9,0.),.05,Color("8a6846"),4)
		b.rod(o+Vector3(s.x*.22,1.6,0.),o+Vector3(s.x*.22,2.1,0.),1.1,[Color("d8482f"),WHITE[0],door][rng.randi()%3],9,.05)
	for i in 3:
		var p=o+Vector3((-1. if i%2==0 else 1.)*(s.x*.5-.6),.25,s.z*.5-.7-i*.7)
		b.rod(p-Vector3.UP*.25,p+Vector3.UP*.15,.22,Color("c4694a"),6)
		b.box(p+Vector3.UP*.4,Vector3(.5,.45,.5),PINK[i] if i<2 else Color("5f8a4a"),Basis(Vector3.UP,.6))

static func dome(b,o:Vector3,r:float,col:Color):
	var n=12
	for j in 4:
		var a=PI*.5*j/4.
		var e=PI*.5*(j+1)/4.
		b.rod(o+Vector3.UP*sin(a)*r,o+Vector3.UP*sin(e)*r,cos(a)*r,col*(1.+.05*j),n,maxf(.02,cos(e)*r),false)
	b.box(o+Vector3.UP*(r+.5),Vector3(.12,1.,.12),WHITE[0])
	b.box(o+Vector3.UP*(r+.62),Vector3(.56,.12,.12),WHITE[0])

static func house(c,q:Rect2,high:float):
	var rng=c.rng
	var p=q.get_center()
	var b=c.at(p)
	var o=c.pad(q)
	var col=WHITE[rng.randi()%4] if rng.randf()<.8 else SOFT[rng.randi()%3]
	var door=BLUE[rng.randi()%4]
	var s=Vector2(q.size.x-1.,q.size.y-1.)
	b.box(o-Vector3.UP*1.9,Vector3(s.x+.4,3.9,s.y+.4),Color("d9cdb6"))
	var low=minf(high,rng.randf_range(2.8,3.4))
	cube(b,o,Vector3(s.x,low,s.y),col,door,rng,high<4.4)
	if high<4.8:return
	# Üst katlar geriye ve yana kayar; önde teras kalır.
	var side=-1. if rng.randf()<.5 else 1.
	var w=s.x*rng.randf_range(.52,.68)
	var top=o+Vector3(side*(s.x-w)*.5,low,-s.y*.18)
	var mid=minf(high-low-(1. if high>7. else 0.),3.)
	var had=WHITE[rng.randi()%4]
	cube(b,top,Vector3(w,mid,s.y*.6),had,door,rng,rng.randf()<.45 and high<8.)
	if high-low-mid>2.4:
		var w2=w*.62
		var up=top+Vector3(-side*(w-w2)*.5,mid,-s.y*.06)
		cube(b,up,Vector3(w2,minf(2.6,high-low-mid),s.y*.42),col,door,rng,rng.randf()<.5)
	# Teras: tente, masa, begonvil.
	var t=o+Vector3(-side*(w*.5+.1),low,s.y*.06)
	var free=s.x-w
	if free>2.4:
		if rng.randf()<.6:
			b.box(t+Vector3(0.,2.,0.),Vector3(free-.5,.09,s.y*.5),[WHITE[0],BLUE[1],Color("e8c04a")][rng.randi()%3],Basis(Vector3.RIGHT,.1))
			for e in [-1.,1.]:b.rod(t+Vector3(e*(free-.9)*.5,0.,s.y*.22),t+Vector3(e*(free-.9)*.5,2.,s.y*.22),.05,Color("b08a5c"),5)
		b.rod(t+Vector3.UP*.02,t+Vector3.UP*.7,.42,BLUE[1],8)
	if rng.randf()<.6:
		var f=o+Vector3(side*(s.x*.5-.9),low*.75,s.y*.5+.2)
		for i in 4:bloom(b,f+Vector3(-side*i*.8,-.25*i+.3*sin(i*2.),0.),.75,PINK[rng.randi()%3],rng)

static func church(c,q:Rect2,high:float,k:int):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=c.pad(q)
	b.box(o-Vector3.UP*1.9,Vector3(14.,4.,10.8),Color("d9cdb6"))
	var blue=BLUE[k%3]
	var wall=high*.38
	cube(b,o+Vector3(-1.4,0.,-.8),Vector3(8.4,wall,7.),WHITE[2],blue,rng)
	b.rod(o+Vector3(-1.4,wall,-.8),o+Vector3(-1.4,wall+high*.14,-.8),3.,WHITE[0],12)
	for i in 6:Kit.glow(b,o+Vector3(-1.4+cos(PI*i/5.)*3.02,wall+high*.07,-.8+sin(PI*i/5.)*3.02),Vector3(.4,.7,.4),Color("ffd28a"),Basis.IDENTITY,.3)
	dome(b,o+Vector3(-1.4,wall+high*.14,-.8),3.1,blue)
	# Çan duvarı: kemerli gözler ve çanlar.
	var t=o+Vector3(4.6,0.,1.6)
	b.box(t+Vector3.UP*high*.3,Vector3(3.2,high*.6,1.2),WHITE[0])
	for i in 3:
		var h=high*.6+(0. if i<2 else 1.9)
		var x=[-.9,.9,0.][i]
		for s in [-.62,.62]:b.box(t+Vector3(x+s,h+.8,0.),Vector3(.3,1.6,.9),WHITE[0])
		b.box(t+Vector3(x,h+1.75,0.),Vector3(1.6,.34,1.),WHITE[0])
		b.rod(t+Vector3(x,h+.5,0.),t+Vector3(x,h+1.2,0.),.36,Color("c08a3a"),8,.16)
	b.box(t+Vector3.UP*(high*.6+4.2),Vector3(.1,.9,.1),blue)
	b.box(t+Vector3.UP*(high*.6+4.3),Vector3(.5,.1,.1),blue)
	bloom(b,o+Vector3(2.6,1.2,3.),1.1,PINK[k%3],rng)
	c.light(o+Vector3(0.,3.,6.6),Color(1.,.84,.58))

# Yel değirmeni: yuvarlak beyaz gövde, saz külah, dönen bezli kanatlar.
static func mill(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=c.pad(q)
	b.rod(o-Vector3.UP*2.4,o+Vector3.UP*.5,4.6,Color("d9cdb6"),14)
	var wall=high*.56
	b.rod(o+Vector3.UP*.4,o+Vector3.UP*wall,3.,WHITE[0],14,2.6)
	b.rod(o+Vector3.UP*wall,o+Vector3.UP*(wall+2.4),3.2,Color("a8804c"),14,.12)
	b.rod(o+Vector3.UP*(wall+.02),o+Vector3.UP*(wall+.4),3.26,Color("8d6a3e"),14)
	b.box(o+Vector3(.4,1.5,2.9),Vector3(1.1,2.1,.3),BLUE[k%4])
	for x in [-1.3,1.7]:Kit.glow(b,o+Vector3(x,wall*.72,2.55),Vector3(.6,.7,.2),Color("ffd28a"),Basis.IDENTITY,.3)
	var hub=Node3D.new()
	hub.position=o+Vector3(0.,wall+.4,3.6)
	hub.rotation.x=-.12
	c.add_child(hub)
	var w=c.batch()
	w.rod(Vector3(0.,0.,-1.4),Vector3(0.,0.,.3),.2,Color("6a4d33"),7)
	var r=minf(4.6,wall-.4)
	for i in 8:
		var t=Basis(Vector3.BACK,TAU*i/8.)
		w.rod(Vector3.ZERO,t*Vector3(0.,r,0.),.07,Color("6a4d33"),5)
		w.tri(t*Vector3(0.,r*.95,.04),t*Vector3(0.,r*.3,.04),t*Basis(Vector3.BACK,-.5)*Vector3(0.,r*.72,.1),WHITE[i%2])
		w.tri(t*Vector3(0.,r*.95,.03),t*Basis(Vector3.BACK,-.5)*Vector3(0.,r*.72,.09),t*Vector3(0.,r*.3,.03),WHITE[i%2]*.86)
	w.put(hub,c.objects)
	c.spinners.append([hub,-.5-.08*k])

# Kafe: hasır tenteler, mavi iskemleler, tezgâh.
static func cafe(c,q:Rect2,k:int):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=c.pad(q)
	b.box(o-Vector3.UP*1.4,Vector3(q.size.x-.6,3.,q.size.y-.6),Color("e2d5bb"))
	o+=Vector3.UP*.1
	for i in 7:b.box(o+Vector3(-6.9+i*2.3,.03,0.),Vector3(.08,.03,q.size.y-.8),Color("c4b695"))
	b.box(o+Vector3(-4.6,1.3,-3.),Vector3(5.4,2.6,1.8),WHITE[0])
	b.box(o+Vector3(-4.6,.6,-1.9),Vector3(5.,1.2,.6),BLUE[k%4])
	b.box(o+Vector3(-4.6,2.7,-2.),Vector3(6.,.14,3.8),Color("caa568"),Basis(Vector3.RIGHT,.12))
	Kit.words(b,["CAFE","GELATO","OUZO"][k%3],o+Vector3(-4.6,2.05,-2.06),.8,BLUE[0])
	for i in 6:
		var p=o+Vector3(-.4+(i%3)*2.9,0.,-1.9+4.*int(i/3.))
		b.rod(p,p+Vector3.UP*.75,.07,Kit.DARK,5)
		b.rod(p+Vector3.UP*.72,p+Vector3.UP*.8,.62,WHITE[0],9)
		for a in 3:b.box(p+Vector3(cos(a*2.1+i),.4,sin(a*2.1+i))*Vector3(1.,1.,1.),Vector3(.44,.8,.44),BLUE[(k+a)%2])
		if i%2==0:
			b.rod(p,p+Vector3.UP*2.4,.06,Color("b08a5c"),5)
			b.rod(p+Vector3.UP*2.1,p+Vector3.UP*2.75,1.5,[Color("caa568"),WHITE[0]][i/2%2],9,.05)
		elif rng.randf()<.8:c.person(p+Vector3(.9,0.,.4),Basis(Vector3.UP,rng.randf()*TAU))
	c.light(o+Vector3(0.,2.6,1.),Color(1.,.82,.52))
