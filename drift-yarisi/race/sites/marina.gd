extends RefCounted
# Marina: sıra sıra beyaz yatlar, yolcu gemisi, cam terminal, butikler, palmiyeli rıhtım,
# fıskiyeli havuzlar, deniz kulübü.
const Kit=preload("res://world/kit.gd")
const L=preload("res://world/land.gd")
const Island=preload("res://race/sites/island.gd")
const WHITE:=Color("f3f0e8")
const NAVY:=Color("25465f")
const TEAK:=Color("b98d5c")
const CLOTH:=[Color("2f7fae"),Color("d8482f"),Color("e8b84a"),Color("2f9a86"),Color("f3efe4")]

static func build(c):
	var rng=c.rng
	var track=c.track
	var sea:float=c.data.sea
	quay(c,sea)
	c.beside([30.,14.],2,2.6,func(q,room,_k):
		if room<8.:return false
		terminal(c,q,minf(room,12.))
		return true,.25)
	c.beside([17.,14.],3,2.6,func(q,room,_k):
		if room<13.:return false
		hotel(c,q,minf(room,21.))
		return true,.6)
	c.beside([16.,13.],4,2.4,func(q,room,k):
		if room<3.6:return false
		if k%2==0:fountain(c,q)
		else:pool(c,q)
		return true,.85)
	c.beside([15.,10.],12,2.4,func(q,room,k):
		if room<4.4:return false
		if k%3==2:hardstand(c,q,k)
		else:boutique(c,q,minf(room,6.4),k)
		return true)
	c.pack([[17.,14.],[13.,10.]],2.8,1.6,.5,func(q,room):
		if room<4.4 or track.beyond(q.get_center())>44.:return false
		if room>12. and q.size.x>15.:hotel(c,q,minf(room,rng.randf_range(12.,20.)))
		elif rng.randf()<.6:boutique(c,q,minf(room,6.8),rng.randi()%7)
		else:hardstand(c,q,rng.randi())
		return true)
	Island.palms(c,.5)
	c.lamps(25.,1.2,5.4,Color(1.,.86,.62))
	c.along_road(14.,1.5,func(p,out,i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,.6):return
		var b=c.at(q)
		var t=Basis(Vector3.UP.cross(out),Vector3.UP,out)
		b.box(p+Vector3.UP*.35,Vector3(2.4,.7,.9),Color("d8cfbd"),t)
		for k in 5:b.box(p+t*Vector3(-.9+k*.45,.85+.1*sin(k*2.+i),0.),Vector3(.5,.5,.6),[Color("d8488f"),Color("4f8a4a"),Color("e8c04a"),Color("5f9a50")][(i+k)%4],t*Basis(Vector3.UP,k*.7))
		c.busy.append([q,1.4]))
	c.sponsors(95.,1.5,true)

# Rıhtım: iskeleler, iki yanında yatlar; açıkta yolcu gemisi.
static func quay(c,sea:float):
	var rng=c.rng
	var track=c.track
	var x=track.box.position.x-14.
	var i=0
	while x<track.box.end.x+16.:
		var b=c.at(Vector2(x,sea-6.))
		for k in 13:b.box(Vector3(x,.1,sea-.8-k*1.3),Vector3(2.2,.18,1.24),TEAK*(1. if k%2==0 else .92))
		for k in 5:
			for s in [-1.1,1.1]:
				b.rod(Vector3(x+s,-2.,sea-1.-k*3.8),Vector3(x+s,.9,sea-1.-k*3.8),.13,WHITE*.9,6)
			if k%2==1:Kit.glow(b,Vector3(x+1.1,1.05,sea-1.-k*3.8),Vector3(.24,.3,.24),Color("ffd890"),Basis.IDENTITY,.7)
		for s in [-1.,1.]:
			for k in 2:
				if rng.randf()<.88:boat(c,Vector3(x+s*4.7,-1.,sea-6.-k*9.5),(i*3+k*2+int(s))%6)
		x+=17.5
		i+=1
	liner(c,Vector3(lerpf(track.box.position.x,track.box.end.x,.4),-1.,sea-39.))
	# Babalar ve can simitleri.
	x=track.box.position.x-20.
	while x<track.box.end.x+20.:
		var b=c.at(Vector2(x,sea+.8))
		b.rod(Vector3(x,0.,sea+.7),Vector3(x,.6,sea+.7),.24,NAVY,7,.32)
		x+=6.

# Yat ya da yelkenli; burnu kıyıdan dışa.
static func boat(c,o:Vector3,look:int):
	var node=Node3D.new()
	node.position=o
	node.rotation.y=PI*.5
	c.add_child(node)
	var b=c.batch()
	var k=[1.,.8,.9,1.05,.75,.95][look%6]
	var hull=[WHITE,NAVY,WHITE,Color("e6ded0"),Color("a83a2e"),WHITE][look%6]
	var rings=[[-3.8,1.25],[-1.4,1.5],[1.6,1.3],[3.6,.7],[4.8,.05]]
	for i in 4:
		var a=rings[i]
		var z=rings[i+1]
		var ya=1.05+.05*i*i
		var yz=1.05+.05*(i+1)*(i+1)
		for s in [-1.,1.]:b.quad(Vector3(a[0],ya,s*a[1])*k,Vector3(z[0],yz,s*z[1])*k,Vector3(z[0]-.4,-.3,s*z[1]*.6)*k,Vector3(a[0],-.3,s*a[1]*.7)*k,hull*(1. if s>0. else .92))
		b.quad(Vector3(a[0],ya-.06,-a[1])*k,Vector3(z[0],yz-.06,-z[1])*k,Vector3(z[0],yz-.06,z[1])*k,Vector3(a[0],ya-.06,a[1])*k,TEAK)
	b.quad(Vector3(-3.8,1.05,-1.25)*k,Vector3(-3.8,1.05,1.25)*k,Vector3(-3.8,-.3,.9)*k,Vector3(-3.8,-.3,-.9)*k,hull*.88)
	if look%6 in [1,4]:
		b.box(Vector3(.2,1.4,0.)*k,Vector3(2.8,.6,1.3)*k,WHITE)
		b.rod(Vector3(.8,1.,0.)*k,Vector3(.8,9.,0.)*k,.07,Color("d8d3c6"),5)
		b.rod(Vector3(.8,2.2,0.)*k,Vector3(-3.,2.1,0.)*k,.16,CLOTH[look%5],6)
		for s in [-1.,1.]:b.rod(Vector3(.8,8.8,0.)*k,Vector3(.8,1.,s*1.3)*k,.02,Kit.DARK,3)
	else:
		b.box(Vector3(-.2,1.6,0.)*k,Vector3(4.,1.1,2.1)*k,WHITE)
		b.box(Vector3(-.1,1.72,0.)*k,Vector3(4.06,.46,2.14)*k,Color("22303a"))
		b.box(Vector3(-.8,2.5,0.)*k,Vector3(2.4,.8,1.7)*k,WHITE)
		b.box(Vector3(-.7,2.56,0.)*k,Vector3(2.44,.36,1.74)*k,Color("22303a"))
		b.box(Vector3(-1.,2.96,0.)*k,Vector3(2.8,.1,1.9)*k,CLOTH[(look*2)%5] if look%6==3 else WHITE)
		b.box(Vector3(-3.,1.2,0.)*k,Vector3(1.,.3,1.7)*k,CLOTH[look%5])
		b.box(Vector3(2.7,1.2,0.)*k,Vector3(1.2,.16,.9)*k,CLOTH[4])
	b.put(node,c.objects)
	c.waves.append([node,look*1.3])

# Yolcu gemisi: beş kat güverte, sarı baca, cankurtaran sandalları, havuz.
static func liner(c,o:Vector3):
	var node=Node3D.new()
	node.position=o
	c.add_child(node)
	var b=c.batch()
	var rings=[[-46.,5.4],[-40.,7.],[26.,7.],[40.,4.4],[50.,.2]]
	for i in 4:
		var a=rings[i]
		var z=rings[i+1]
		for s in [-1.,1.]:
			b.quad(Vector3(a[0],5.,s*a[1]),Vector3(z[0],5.+(1. if i==3 else 0.),s*z[1]),Vector3(z[0]-(3. if i==3 else 0.),-.4,s*z[1]*.8),Vector3(a[0],-.4,s*a[1]*.86),WHITE*(1. if s>0. else .9))
			b.quad(Vector3(a[0],1.2,s*(a[1]*.92+.06)),Vector3(z[0],1.2,s*(z[1]*.92+.1)),Vector3(z[0],-.3,s*(z[1]*.84+.1)),Vector3(a[0],-.3,s*(a[1]*.87+.06)),NAVY)
		b.quad(Vector3(a[0],5.,-a[1]),Vector3(z[0],5.+(1. if i==3 else 0.),-z[1]),Vector3(z[0],5.+(1. if i==3 else 0.),z[1]),Vector3(a[0],5.,a[1]),TEAK)
	b.quad(Vector3(-46.,5.,-5.4),Vector3(-46.,5.,5.4),Vector3(-46.,-.4,4.6),Vector3(-46.,-.4,-4.6),WHITE*.86)
	for f in 4:
		var long_=70.-9.*f
		var m=Vector3(-7.-f*2.,6.3+f*2.4,0.)
		b.box(m,Vector3(long_,2.4,12.-1.1*f),WHITE*(1.-.02*f))
		for i in int(long_/2.2):Kit.glow(b,m+Vector3(-long_*.5+1.2+i*2.2,.1,6.05-.55*f),Vector3(1.3,.9,.1),Color("ffdf9a"),Basis.IDENTITY,.35)
		b.box(m+Vector3(0.,1.2,0.),Vector3(long_+.8,.16,12.8-1.1*f),Color("dcd6c8"))
	for i in 7:
		b.box(Vector3(-34.+i*8.,6.1,7.),Vector3(4.6,1.,1.1),Color("e8702c"))
		b.box(Vector3(-34.+i*8.,6.8,7.),Vector3(4.2,.5,.9),WHITE)
	b.box(Vector3(-2.,15.95,0.),Vector3(11.,.12,5.),Color("3fb0c8"))
	for i in 8:b.box(Vector3(-9.+i*2.,16.,3.6),Vector3(.7,.2,1.7),CLOTH[i%5])
	b.rod(Vector3(-22.,15.,0.),Vector3(-24.5,22.,0.),2.8,Color("e8a02c"),12,2.3)
	b.rod(Vector3(-23.8,20.2,0.),Vector3(-24.5,22.05,0.),2.42,NAVY,12,2.32)
	c.vents.append([o+Vector3(-24.5,23.,0.),.8])
	b.box(Vector3(21.,14.2,0.),Vector3(6.,2.,10.),WHITE)
	b.box(Vector3(21.3,14.5,0.),Vector3(6.,.8,10.1),Color("22303a"))
	b.rod(Vector3(20.,15.,0.),Vector3(20.,20.,0.),.16,WHITE,5)
	b.put(node,c.objects)

# Dalgalı damlı cam terminal.
static func terminal(c,q:Rect2,high:float):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var s=Vector3(q.size.x-2.,high*.62,q.size.y-4.)
	b.box(o+Vector3.UP*.15,Vector3(s.x+1.6,.3,s.z+3.4),Color("d8cfbd"))
	Kit.block(b,o-Vector3(0.,0.,1.),s,Color("8fb4c4"),Kit.GLASS,rng,Basis.IDENTITY,WHITE,false)
	var n=10
	for i in n:
		var u=-s.x*.5-1.+(s.x+2.)*i/n
		var v=-s.x*.5-1.+(s.x+2.)*(i+1)/n
		var yu=s.y+.6+.9*sin(i*.9)
		var yv=s.y+.6+.9*sin((i+1)*.9)
		for h in [0.,.24]:b.quad(o+Vector3(u,yu+h,s.z*.5+.8),o+Vector3(u,yu+h,-s.z*.5-1.6),o+Vector3(v,yv+h,-s.z*.5-1.6),o+Vector3(v,yv+h,s.z*.5+.8),WHITE*(1. if h>0. else .8)*(1. if i%2==0 else .96))
		b.quad(o+Vector3(u,yu,s.z*.5+.8),o+Vector3(u,yu+.24,s.z*.5+.8),o+Vector3(v,yv+.24,s.z*.5+.8),o+Vector3(v,yv,s.z*.5+.8),WHITE*.92)
	for i in 7:b.rod(o+Vector3(-s.x*.5+s.x*i/6.,0.,s.z*.5+.4),o+Vector3(-s.x*.5+s.x*i/6.,s.y+.3,s.z*.5+.4),.18,WHITE,7)
	Kit.words(b,"PEARLGATE CRUISES",o+Vector3(0.,2.8,s.z*.5-.9),1.3,Color("ffe2a0"),Basis.IDENTITY,.8)
	for i in 4:Kit.car(b,o+Vector3(-10.+i*6.4,0.,s.z*.5+1.9),Basis.IDENTITY,[Color("e8c04a"),Kit.COATS[1],Color("e8c04a"),Kit.COATS[2]][i],rng)
	c.light(o+Vector3(0.,3.,s.z*.5+3.),Color(1.,.9,.7))

# Balkonlu otel; kat kat beyaz şeritler, damında havuz.
static func hotel(c,q:Rect2,high:float):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var s=Vector2(q.size.x-3.,q.size.y-4.)
	var n=maxi(3,int((high-1.4)/2.7))
	var hue=CLOTH[rng.randi()%4]
	for f in n:
		var y=f*2.7
		var in_=.5*sin(f*.9)
		b.box(o+Vector3(in_,y+1.25,0.),Vector3(s.x,2.5,s.y),Color("3a5568") if f>0 else Color("d8c8a8"))
		for i in int(s.x/1.9):Kit.glow(b,o+Vector3(in_-s.x*.5+1.+i*1.9,y+1.2,s.y*.5+.04),Vector3(1.3,1.6,.06),Color("ffd28a") if rng.randf()<.55 else Color("5f8aa0"),Basis.IDENTITY,.4)
		b.box(o+Vector3(in_,y+2.6,.5),Vector3(s.x+1.4,.28,s.y+2.2),WHITE)
		b.box(o+Vector3(in_,y+3.,s.y*.5+1.5),Vector3(s.x+1.4,.6,.08),Color("a8c4cc"))
		if f>0:
			for i in 3:b.box(o+Vector3(in_+rng.randf_range(-.4,.4)*s.x,y+.3,s.y*.5+.9),Vector3(.9,.3,.7),CLOTH[rng.randi()%5])
	var top=o+Vector3.UP*(n*2.7+.1)
	b.box(top+Vector3(-s.x*.12,.06,0.),Vector3(s.x*.5,.1,s.y*.44),Color("3fb0c8"))
	b.box(top+Vector3(s.x*.34,.9,-s.y*.2),Vector3(s.x*.2,1.8,s.y*.4),WHITE*.96)
	for i in 5:b.box(top+Vector3(-s.x*.36+i*1.5,.18,s.y*.34),Vector3(.6,.2,1.6),CLOTH[i%5])
	for i in 2:
		var p=top+Vector3(s.x*.3,0.,s.y*(.1+.22*i))
		b.rod(p,p+Vector3.UP*1.9,.05,WHITE,4)
		b.rod(p+Vector3.UP*1.7,p+Vector3.UP*2.2,1.1,hue,9,.05)
	b.box(o+Vector3(0.,2.4,s.y*.5+1.4),Vector3(5.,.24,2.6),hue)
	c.light(o+Vector3(0.,2.4,s.y*.5+2.6),Color(1.,.84,.55))

# Butik: cam vitrin, çizgili tente, damda teras.
static func boutique(c,q:Rect2,high:float,k:int):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var s=Vector2(q.size.x-1.6,q.size.y-3.6)
	var h=minf(high-1.,4.2)
	var col=[Color("f0e6d2"),Color("e8c4a0"),Color("d0dcd8"),Color("f3f0e8")][k%4]
	o.z-=.9
	b.box(o+Vector3.UP*h*.5,Vector3(s.x,h,s.y),col)
	b.box(o+Vector3.UP*(h+.02),Vector3(s.x-.6,.06,s.y-.6),TEAK*1.05)
	for i in 4:b.box(o+[Vector3(0.,h+.3,s.y*.5),Vector3(0.,h+.3,-s.y*.5),Vector3(s.x*.5,h+.3,0.),Vector3(-s.x*.5,h+.3,0.)][i],Vector3(s.x+.3 if i<2 else .26,.6,.26 if i<2 else s.y+.3),WHITE)
	var n=int(s.x/2.6)
	var hue=CLOTH[(k*2+1)%5]
	for i in n:
		var x=(i+.5)*s.x/n-s.x*.5
		Kit.glow(b,o+Vector3(x,1.25,s.y*.5+.04),Vector3(s.x/n-.5,1.9,.06),Color("ffe2ac"),Basis.IDENTITY,.5)
		b.box(o+Vector3(x,.8,s.y*.5+.1),Vector3(.5,1.,.06),CLOTH[(k+i)%5])
	var m=int(s.x/.8)
	for i in m:b.box(o+Vector3(-s.x*.5+(i+.5)*s.x/m,2.55,s.y*.5+.9),Vector3(s.x/m,.08,2.),hue if i%2==0 else WHITE,Basis(Vector3.RIGHT,.3))
	Kit.words(b,["YACHT CLUB","CORAL","OPTICA","SAIL SHOP","GELATO","PERLA","NAUTICA"][k%7],o+Vector3(0.,h-.5,s.y*.5+.06),.75,NAVY)
	# Damdaki teras.
	for i in int(s.x/3.6):
		var p=o+Vector3(-s.x*.5+1.8+i*3.4,h+.05,-.2+.6*(i%2))
		b.rod(p,p+Vector3.UP*.7,.5,WHITE,8)
		for e in [-.8,.8]:b.box(p+Vector3(e,.3,0.),Vector3(.45,.6,.45),hue)
		if (i+k)%2==0:
			b.rod(p,p+Vector3.UP*2.,.05,TEAK,4)
			b.rod(p+Vector3.UP*1.7,p+Vector3.UP*2.25,1.3,hue if i%4==0 else WHITE,10,.05)
	for i in 2:
		if rng.randf()<.8:c.person(o+Vector3(rng.randf_range(-.4,.4)*s.x,0.,s.y*.5+2.2),Basis(Vector3.UP,rng.randf()*TAU))
	c.light(o+Vector3(0.,2.2,s.y*.5+2.),Color(1.,.86,.6))

# Karada bekleyen tekneler: ayaklar üstünde gövdeler.
static func hardstand(c,q:Rect2,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var n=int(q.size.x/4.4)
	for i in n:
		var p=o+Vector3(-q.size.x*.5+2.2+i*4.4,0.,0.)
		var hull=[WHITE,NAVY,Color("a83a2e"),Color("e6ded0")][(i+k)%4]
		var rings=[[-3.6,1.1],[-1.,1.35],[1.6,1.1],[3.9,.05]]
		for r in 3:
			var a=rings[r]
			var z=rings[r+1]
			for s in [-1.,1.]:
				b.quad(p+Vector3(s*a[1],2.5,a[0]),p+Vector3(s*z[1],2.6,z[0]),p+Vector3(0.,.9,z[0]*.85),p+Vector3(0.,.9,a[0]),hull*(1. if s>0. else .9))
				b.quad(p+Vector3(s*z[1],2.6,z[0]),p+Vector3(s*a[1],2.5,a[0]),p+Vector3(0.,.9,a[0]),p+Vector3(0.,.9,z[0]*.85),hull*(1. if s<0. else .9))
			b.quad(p+Vector3(-a[1],2.48,a[0]),p+Vector3(-z[1],2.58,z[0]),p+Vector3(z[1],2.58,z[0]),p+Vector3(a[1],2.48,a[0]),CLOTH[(i+k)%4] if (i+k)%3==0 else TEAK)
		if (i+k)%3!=0:b.box(p+Vector3(0.,3.,-.6),Vector3(1.5,1.,2.4),WHITE)
		for z in [-2.,1.4]:
			for s in [-1.,1.]:b.rod(p+Vector3(s*1.5,0.,z),p+Vector3(s*.8,2.,z),.07,Kit.STEEL,4)

static func fountain(c,q:Rect2):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	b.rod(o,o+Vector3.UP*.12,6.2,Color("e2d8c4"),18)
	b.rod(o,o+Vector3.UP*.7,4.2,Color("d0c6b2"),16)
	b.rod(o+Vector3.UP*.7,o+Vector3.UP*.74,3.8,Color("3fa8c0"),16)
	b.rod(o+Vector3.UP*.7,o+Vector3.UP*2.2,.5,Color("d0c6b2"),9,.36)
	b.rod(o+Vector3.UP*2.1,o+Vector3.UP*2.4,.4,Color("d0c6b2"),12,1.5)
	b.rod(o+Vector3.UP*2.4,o+Vector3.UP*3.8,.16,Color("dff0f4"),6,.05)
	for i in 10:
		var x=Vector3(cos(TAU*i/10.),0.,sin(TAU*i/10.))
		b.rod(o+x*3.2+Vector3.UP*.7,o+x*2.4+Vector3.UP*1.9,.07,Color("dff0f4"),4)
		b.rod(o+x*2.4+Vector3.UP*1.9,o+x*1.4+Vector3.UP*.9,.06,Color("cfe6ee"),4)
		if i%2==0:Kit.glow(b,o+x*4.5+Vector3.UP*.3,Vector3(.4,.24,.4),Color("8fe0ff"),Basis.IDENTITY,.7)
		if i%3==0:Kit.bench(b,o+x*5.6,Basis(Vector3.UP,PI*.5-TAU*i/10.))
	c.light(o+Vector3(0.,2.,2.),Color(.5,.85,1.))

static func pool(c,q:Rect2):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	b.box(o+Vector3.UP*.1,Vector3(q.size.x-1.,.2,q.size.y-1.),Color("e2d8c4"))
	b.box(o+Vector3(-1.,.22,-.6),Vector3(9.4,.06,5.6),Color("f3f0e8"))
	b.box(o+Vector3(-1.,.25,-.6),Vector3(8.8,.06,5.),Color("3fb0c8"))
	for i in 4:b.box(o+Vector3(-4.4+i*2.3,.29,-.6),Vector3(.1,.02,5.),Color("2f8fae"))
	for i in 6:
		var p=o+Vector3(-5.8+i*2.1,.2,4.2)
		b.box(p+Vector3.UP*.3,Vector3(.75,.14,1.8),CLOTH[i%5])
		if i%2==0:
			b.rod(p+Vector3(1.,0.,0.),p+Vector3(1.,2.2,0.),.05,TEAK,4)
			b.rod(p+Vector3(1.,1.9,0.),p+Vector3(1.,2.5,0.),1.3,CLOTH[(i/2+1)%5],10,.05)
	b.box(o+Vector3(5.8,1.2,-1.),Vector3(2.,2.4,3.),WHITE)
	b.box(o+Vector3(5.8,2.5,-1.),Vector3(2.8,.16,3.8),CLOTH[1])
	for i in 3:c.person(o+Vector3(rng.randf_range(-6.,4.),.2,2.9),Basis(Vector3.UP,rng.randf()*TAU))
	c.light(o+Vector3(0.,2.,2.),Color(.6,.9,1.))
