extends RefCounted
# Şarj parkı: içinde arabaların dizildiği cam oto kuleleri, güneş panelli gölgelikler, ışıklı şarj
# direkleri, küre kafeler, rüzgâr ağaçları, robot arabalar.
const Kit=preload("res://world/kit.gd")
const L=preload("res://world/land.gd")
const Flora=preload("res://world/flora.gd")
const WHITE:=Color("e6eaec")
const DARK:=Color("20262f")
const CYAN:=Color("3fd6e8")
const MINT:=Color("5ff0b0")
const PAINT:=[Color("e0463a"),Color("f0b63e"),Color("e9ecee"),Color("3f86c8"),Color("2b3038"),Color("2f9a86"),Color("9a6ac0"),Color("e8803a")]

static func build(c):
	var rng=c.rng
	var track=c.track
	c.beside([13.,12.],6,2.4,func(q,room,k):
		if room<12.:return false
		tower(c,q,minf(room,22.),k)
		return true,.25,31)
	c.beside([18.,13.],2,2.4,func(q,room,k):
		if room<7.:return false
		hub(c,q,minf(room,11.),k)
		return true,.6,25)
	c.beside([20.,13.],8,2.2,func(q,room,k):
		if room<4.6:return false
		canopy(c,q,k)
		return true,.1)
	c.beside([10.,9.],6,2.2,func(q,room,k):
		if room<6.:return false
		if k%2==0:pod(c,q,k)
		else:trees(c,q,minf(room,9.))
		return true,.85)
	c.pack([[20.,13.],[13.,12.],[10.,7.]],2.6,1.6,.75,func(q,room):
		var p=q.get_center()
		if track.beyond(p)>36.:return false
		if room>13. and q.size.x<14. and q.size.y>10. and c.apart("tower",p,34.):tower(c,q,minf(room,24.),rng.randi()%8)
		elif q.size.x>18. and room>4.6:canopy(c,q,rng.randi()%8)
		elif q.size.x<12.:
			if room>4. and rng.randf()<.4:garden(c,q)
			else:stalls(c,q)
		else:return false
		return true)
	# Yolun kıyısında ışık çubukları, servis robotları.
	c.along_road(8.,1.2,func(p,out,i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,.4):return
		var b=c.at(q)
		var t=Basis(Vector3.UP.cross(out),Vector3.UP,out)
		if i%3==0:
			b.rod(p,p+Vector3.UP*4.4,.12,WHITE,7,.08)
			b.rod(p+Vector3.UP*4.3,p+Vector3.UP*4.7-out*1.7,.09,WHITE,6,.05)
			Kit.glow(b,p+Vector3.UP*4.46-out*1.1,Vector3(.3,.1,1.4),Color("e8fbff"),t*Basis(Vector3.RIGHT,-.2),.9)
			Kit.glow(b,p+Vector3.UP*1.6,Vector3(.28,1.6,.28),CYAN if i%2==0 else MINT,t,.9)
			c.light(p+Vector3.UP*4.-out*1.8,Color(.8,1.04,1.12))
		elif i%3==1:
			b.box(p+Vector3.UP*.4,Vector3(.8,.5,1.1),WHITE,t)
			b.box(p+Vector3.UP*.72,Vector3(.7,.16,1.),DARK,t)
			Kit.glow(b,p+Vector3.UP*.45+t.z*-.56,Vector3(.5,.16,.05),CYAN,t,.9)
			for s in [-1.,1.]:b.rod(p+t.x*s*.36+Vector3.UP*.2,p+t.x*s*.46+Vector3.UP*.2,.2,DARK,7)
		else:return
		c.busy.append([q,.8]))
	c.sponsors(80.,1.4,true)

# Cam kule: her katta dört araba, ortada asansör; köşelerde ışık şeritleri.
static func tower(c,q:Rect2,high:float,k:int):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var each=2.5
	var n=maxi(3,int((high-3.4)/each))
	var col=[CYAN,MINT,Color("ff7ab0"),Color("ffc24a")][k%4]
	b.box(o+Vector3.UP*.7,Vector3(10.6,1.4,9.6),DARK)
	Kit.glow(b,o+Vector3(0.,.5,4.84),Vector3(8.,.5,.06),Color("dff4ff"),Basis.IDENTITY,.7)
	var y0=1.5
	b.box(o+Vector3.UP*(y0+n*each*.5),Vector3(2.,n*each,2.),Color("5a6672"))
	for f in n:
		var y=y0+f*each
		b.box(o+Vector3.UP*y,Vector3(9.8,.2,8.8),WHITE)
		Kit.glow(b,o+Vector3(0.,y+.02,4.44),Vector3(9.8,.12,.06),col,Basis.IDENTITY,.95)
		Kit.glow(b,o+Vector3(4.94,y+.02,0.),Vector3(.06,.12,8.8),col,Basis.IDENTITY,.95)
		for i in 3:
			if rng.randf()<.12:continue
			car(b,o+Vector3(-3.1+i*3.1,y+.1,2.5),PAINT[(i*3+f+k)%8])
	var top=o+Vector3.UP*(y0+n*each)
	for x in [-1.,1.]:
		for z in [-1.,1.]:b.box(o+Vector3(x*4.8,y0+n*each*.5,z*4.3),Vector3(.24,n*each,.24),WHITE)
	# Cam: ince ışıltılı çizgiler, içi görünür kalır.
	for i in 4:b.box(o+Vector3(-3.6+i*2.4,y0+n*each*.5,4.42),Vector3(.06,n*each,.06),Color("a9c4d0"))
	b.box(top+Vector3.UP*.2,Vector3(10.4,.5,9.4),WHITE)
	b.box(top+Vector3.UP*1.1,Vector3(4.,1.5,3.6),Color("5a6672"))
	b.box(top+Vector3(0.,1.3,4.),Vector3(7.6,1.8,.3),DARK)
	Kit.words(b,"VOLT %d"%(k%4+1),top+Vector3(0.,1.3,4.2),1.1,col,Basis.IDENTITY,1.)
	c.light(o+Vector3(0.,3.4,7.),Color(.7+.4*col.r,.7+.4*col.g,.7+.4*col.b))

# Kulede ve panelin altında duran sade araba: burnu güneye bakar.
static func car(b,p:Vector3,col:Color):
	b.box(p+Vector3.UP*.5,Vector3(1.7,.56,3.5),col)
	b.box(p+Vector3(0.,.98,-.2),Vector3(1.4,.44,1.8),DARK)
	b.box(p+Vector3(0.,1.21,-.25),Vector3(1.3,.08,1.4),col*1.05)
	for s in [-1.,1.]:
		Kit.glow(b,p+Vector3(s*.6,.56,1.77),Vector3(.36,.12,.05),Color("eaf6ff"),Basis.IDENTITY,.9)
		b.box(p+Vector3(s*.72,.26,1.1),Vector3(.26,.5,.6),Kit.DARK)
		b.box(p+Vector3(s*.72,.26,-1.1),Vector3(.26,.5,.6),Kit.DARK)

# Güneş panelli gölgelik: eğik paneller, altında şarj olan arabalar.
static func canopy(c,q:Rect2,k:int):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var w=q.size.x-1.6
	var n=5
	for i in n:
		var x=-w*.5+w*(i+.5)/n
		var p=o+Vector3(x,0.,0.)
		if i<n-1:
			var m=p+Vector3(w*.5/n,0.,-1.)
			b.rod(m,m+Vector3.UP*3.1,.14,WHITE,7)
			b.rod(m+Vector3.UP*2.2,m+Vector3(0.,3.3,2.6),.09,WHITE,5)
		# Arabalar damın önünde açıkta kalır, renkleri görünür.
		if rng.randf()<.8:car(b,p+Vector3(0.,.05,3.3),PAINT[(i*3+k)%8])
		if rng.randf()<.7:car(b,p+Vector3(0.,.05,-3.6),PAINT[(i*5+k+2)%8])
		var post=p+Vector3(w*.3/n,0.,.9)
		b.box(post+Vector3.UP*.8,Vector3(.44,1.6,.36),WHITE)
		Kit.glow(b,post+Vector3(0.,1.2,.2),Vector3(.3,.46,.05),MINT if (i+k)%3!=0 else Color("ffc24a"),Basis.IDENTITY,1.)
		b.rod(post+Vector3(.1,.9,.2),post+Vector3(-.3,.5,1.),.04,Kit.DARK,4)
	var tip=Basis(Vector3.RIGHT,.2)
	var s=o+Vector3(0.,3.5,-.9)
	b.box(s,Vector3(w,.18,5.),WHITE,tip)
	for i in 9:
		for j in 3:
			var at=s+tip*Vector3(-w*.5+w*(i+.5)/9.,.12,-1.6+j*1.6)
			b.box(at,Vector3(w/9.-.14,.06,1.46),Color("2f5a96")*(1. if (i+j)%2==0 else 1.12),tip)
			b.box(at+tip.y*.04,Vector3(.06,.03,1.46),Color("8fb4d8"),tip)
	Kit.glow(b,s+tip*Vector3(0.,-.02,2.54),Vector3(w,.14,.06),CYAN,tip,1.)
	c.light(o+Vector3(0.,2.8,4.),Color(.76,1.02,1.1))

# Merkez: geniş kavisli dam, cam cephe, dev pil göstergesi.
static func hub(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var h=minf(high-3.,5.4)
	b.box(o+Vector3(0.,.2,0.),Vector3(16.6,.5,11.),Color("c9ced2"))
	b.box(o+Vector3(0.,h*.5,-.8),Vector3(13.,h,7.),Color("3f5a68"))
	for i in 7:Kit.glow(b,o+Vector3(-5.6+i*1.87,h*.44,2.74),Vector3(1.6,h*.7,.06),[Color("dff4ff"),Color("ffe9c0")][i%2],Basis.IDENTITY,.55)
	var had=null
	for i in 13:
		var u=i/12.
		var p=Vector3(-8.4+16.8*u,h+1.6*sin(u*PI)-.2,0.)
		if had!=null:
			b.quad(o+had+Vector3(0.,.3,4.4),o+p+Vector3(0.,.3,4.4),o+p+Vector3(0.,.3,-5.),o+had+Vector3(0.,.3,-5.),WHITE*(1. if i%2==0 else .95))
			b.quad(o+had+Vector3(0.,-.1,4.4),o+p+Vector3(0.,-.1,4.4),o+p+Vector3(0.,.3,4.4),o+had+Vector3(0.,.3,4.4),WHITE*.9)
			Kit.glow(b,o+(had+p)*.5+Vector3(0.,.1,4.46),Vector3(1.42,.12,.05),MINT,Basis(Vector3.BACK,atan2(p.y-had.y,p.x-had.x)),1.)
		had=p
	# Dev pil: dolan dilimler.
	var t=o+Vector3(6.6,0.,4.6)
	b.box(t+Vector3.UP*2.1,Vector3(2.2,4.2,1.),DARK)
	b.box(t+Vector3.UP*4.4,Vector3(1.,.4,.7),DARK)
	for i in 5:Kit.glow(b,t+Vector3(0.,.6+i*.76,.52),Vector3(1.7,.56,.05),MINT if i<4-k%2 else Color("3a4a4a"),Basis.IDENTITY,1.)
	Kit.words(b,"VOLTERRA",o+Vector3(-1.4,h+.9,3.),1.1,DARK if false else CYAN,Basis.IDENTITY,1.)
	for i in 8:c.person(o+Vector3(-6.4+i*1.5,.45,4.2+.4*(i%2)),Basis.IDENTITY)
	c.light(o+Vector3(0.,3.4,7.),Color(.8,1.1,1.1))

# Küre kafe.
static func pod(c,q:Rect2,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	b.rod(o,o+Vector3.UP*.4,4.,WHITE*.94,16)
	var rings=[[.4,2.5],[1.4,3.1],[2.6,3.],[3.7,2.4],[4.5,1.3],[4.8,.1]]
	for r in 5:
		for i in 14:
			var a=TAU*i/14.
			var e=TAU*(i+1)/14.
			var glass=(r in [1,2]) and i%7!=6
			var had=b.tag
			if glass:b.tag=Vector2(Kit.LIGHT,.4)
			b.quad(o+Vector3(cos(a)*rings[r+1][1],rings[r+1][0],sin(a)*rings[r+1][1]),o+Vector3(cos(e)*rings[r+1][1],rings[r+1][0],sin(e)*rings[r+1][1]),o+Vector3(cos(e)*rings[r][1],rings[r][0],sin(e)*rings[r][1]),o+Vector3(cos(a)*rings[r][1],rings[r][0],sin(a)*rings[r][1]),(Color("ffe2b0") if i%2==0 else Color("ffd08a")) if glass else WHITE*(1. if i%2==0 else .94))
			b.tag=had
	b.rod(o+Vector3.UP*2.55,o+Vector3.UP*2.7,3.1,WHITE,16)
	for i in 3:
		var p=o+Vector3(-2.6+i*2.6,.4,3.6)
		b.rod(p,p+Vector3.UP*.8,.08,Kit.DARK,5)
		b.rod(p+Vector3.UP*.8,p+Vector3.UP*.9,.5,[CYAN,Color("ffc24a"),Color("ff7ab0")][(i+k)%3]*.9,9)
		c.person(p+Vector3(.8,-.3,.1),Basis(Vector3.UP,-PI*.5))
	c.light(o+Vector3(0.,2.6,5.),Color(1.,.84,.6))

# Rüzgâr ağaçları: dallarında dönen küçük yapraklar.
static func trees(c,q:Rect2,high:float):
	var b=c.at(q.get_center())
	for t in 2:
		var o=L.xyz(q.get_center()+Vector2(-2.4+t*4.8,-.6+t))
		var h=high*(.94-.14*t)
		b.rod(o,o+Vector3.UP*h*.6,.24,WHITE,8,.14)
		for i in 9:
			var a=TAU*i/9.*1.6
			var from=o+Vector3.UP*h*(.34+.028*i)
			var tip=from+Vector3(cos(a)*(1.5+.1*(i%3)),h*.24,sin(a)*(1.5+.1*(i%3)))
			b.rod(from,tip,.07,WHITE,5,.04)
			b.rod(tip-Vector3.UP*.4,tip+Vector3.UP*.4,.12,[MINT,CYAN,WHITE][i%3]*.94,6,.4)
		b.rod(o,o+Vector3.UP*.3,1.5,Color("8d959c"),12)
		Kit.glow(b,o+Vector3.UP*.34,Vector3(1.7,.06,1.7),MINT,Basis(Vector3.UP,.78),.8)
	Kit.bench(b,L.xyz(q.get_center()+Vector2(0.,3.)),Basis.IDENTITY)

static func stalls(c,q:Rect2):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	for i in 3:
		var p=o+Vector3(-3.1+i*3.1,0.,.4)
		if rng.randf()<.8:car(b,p+Vector3.UP*.05,PAINT[rng.randi()%8])
		b.box(p+Vector3(1.5,.7,-2.4),Vector3(.4,1.4,.34),WHITE)
		Kit.glow(b,p+Vector3(1.5,1.05,-2.22),Vector3(.28,.4,.05),MINT if rng.randf()<.7 else Color("ffc24a"),Basis.IDENTITY,1.)

static func garden(c,q:Rect2):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	b.box(o+Vector3.UP*.3,Vector3(q.size.x-1.,.7,q.size.y-1.6),WHITE*.92)
	b.box(o+Vector3.UP*.66,Vector3(q.size.x-1.6,.1,q.size.y-2.2),Color("5f7a45"))
	for i in 7:
		var p=o+Vector3(-3.4+i*1.1,.7,.5*sin(i*2.))
		b.rod(p,p+Vector3.UP*(1.2+.5*(i%2)),.6,Color("5f8a4a")*(1.+.08*(i%3)),7,.12)
	Kit.glow(b,o+Vector3(0.,.4,q.size.y*.5-.76),Vector3(q.size.x-1.4,.1,.06),MINT,Basis.IDENTITY,.9)
