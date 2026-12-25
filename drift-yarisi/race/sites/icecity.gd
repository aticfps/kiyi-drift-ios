extends RefCounted
# Buz şehri: içinden ışık veren buz sarayları ve kuleler, yolun üstünde buz kapılar, heykeller,
# kaydıraklar, buz pateni pisti, sıcak içecek kulübeleri, fener dizileri.
const Kit=preload("res://world/kit.gd")
const L=preload("res://world/land.gd")
const Resort=preload("res://race/sites/resort.gd")
const Polar=preload("res://race/sites/polar.gd")
const Village=preload("res://race/sites/village.gd")
const ICE:=[Color("4fa8f0"),Color("7fcaff"),Color("3f8fe0"),Color("b8e2ff")]
const TINT:=[Color("5cb8ff"),Color("ff6fae"),Color("b07cff"),Color("ffb04a"),Color("4fd8d0"),Color("ff6a4a")]
const SNOW:=Color("eef4fa")

# Kar beyazdır: ışık kısık ve renkli olmalı, yoksa her yer bembeyaz olur.
static func glint(col:Color,k:float)->Color:
	return Color(k*(.16+.84*col.r*col.r),k*(.16+.84*col.g*col.g),k*(.16+.84*col.b*col.b))

static func build(c):
	var rng=c.rng
	var track=c.track
	gates(c)
	c.beside([26.,17.],3,2.8,func(q,room,k):
		if room<14. or Resort.rise(q)>5.:return false
		palace(c,q,minf(room,24.),k)
		return true,.3,41)
	c.beside([12.,11.],9,2.6,func(q,room,k):
		if room<9. or Resort.rise(q)>4.:return false
		tower(c,q,minf(room,19.),k)
		return true,.1)
	c.beside([12.,10.],9,2.4,func(q,room,k):
		if room<4.4 or Resort.rise(q)>3.6:return false
		sculpture(c,q,k)
		return true,.6)
	c.beside([24.,15.],2,2.8,func(q,room,_k):
		if room<4. or Resort.rise(q)>3.:return false
		rink(c,q)
		return true,.85,33)
	c.beside([20.,9.],4,2.6,func(q,room,k):
		if room<7. or Resort.rise(q)>4.:return false
		slide(c,q,minf(room,9.),k)
		return true,.45)
	c.beside([13.,8.],7,2.4,func(q,room,k):
		if room<4. or Resort.rise(q)>3.4:return false
		stalls(c,q,k)
		return true,.75)
	c.pack([[12.,11.],[9.,8.]],2.8,4.,.4,func(q,room):
		var p=q.get_center()
		if track.beyond(p)>36. or Resort.rise(q)>4. or not c.apart("ice",p,20.):return false
		if room>9. and q.size.x>10.:tower(c,q,minf(room,18.),rng.randi()%12)
		elif room>4.4:sculpture(c,q,rng.randi()%12)
		else:return false
		return true)
	# Renkli buz fenerleri ve lamba dizileri.
	c.along_road(8.,1.5,func(p,out,i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,.6):return
		var b=c.at(q)
		var col=TINT[int(i/2.)%6]
		if i%2==0:
			b.box(p+Vector3.UP*.3,Vector3(1.1,.8,1.1),SNOW)
			Kit.glow(b,p+Vector3.UP*1.2,Vector3(.7,1.1,.7),col,Basis(Vector3.UP,.4*i),.8)
			Polar.crystal(b,p+Vector3.UP*2.2,Vector3.UP,.34,1.1,col.lerp(Color.WHITE,.3))
			c.light(p+Vector3.UP*2.6-out,glint(col,.62))
			c.busy.append([q,.9])
		elif i%8==3:
			Village.snowman(b,p,-out,rng)
			c.busy.append([q,1.])
		elif out.z<.3 and c.empty(q,1.4):
			for k in 1+rng.randi()%3:c.person(p+Vector3.UP.cross(out)*(k-.5)*.9,Basis(Vector3.UP.cross(-out),Vector3.UP,-out)),true)
	c.sponsors(120.,1.5,true)

# Buz bloklarından duvar: derzleri görünür, içinden renkli ışır.
static func bricks(b,o:Vector3,s:Vector3,col:Color,rng):
	var rows=maxi(1,roundi(s.y/1.5))
	var n=maxi(1,roundi(s.x/2.4))
	b.box(o+Vector3.UP*s.y*.5,s-Vector3(.2,.1,.2),ICE[2]*.9)
	for r in rows:
		for i in n:
			var tone=ICE[(i+r*3)%4].lerp(col,.78-.4*r/rows)*rng.randf_range(.9,1.06)
			Kit.glow(b,o+Vector3(-s.x*.5+s.x*(i+.5)/n,s.y*(r+.5)/rows,s.z*.5),Vector3(s.x/n-.1,s.y/rows-.1,.16),tone,Basis.IDENTITY,.6)
	for e in [-1.,1.]:
		for r in rows:Kit.glow(b,o+Vector3(e*s.x*.5,s.y*(r+.5)/rows,0.),Vector3(.16,s.y/rows-.1,s.z-.2),ICE[(r+1)%4].lerp(col,.66)*.86,Basis.IDENTITY,.6)
	b.box(o+Vector3.UP*(s.y+.08),Vector3(s.x+.2,.26,s.z+.2),SNOW)

static func teeth(b,a:Vector3,wide:float,col:Color):
	var n=maxi(2,int(wide/1.4))
	for i in n:Kit.glow(b,a+Vector3(-wide*.5+wide*(i+.5)/n,.4,0.),Vector3(.7,.7,.5),col,Basis.IDENTITY,.7)

# Sivri külahlı yuvarlak buz kule.
static func spire(b,o:Vector3,r:float,high:float,col:Color):
	var had=b.tag
	b.tag=Vector2(Kit.LIGHT,.6)
	var n=maxi(2,int(high/2.))
	for i in n:b.rod(o+Vector3.UP*high*i/n,o+Vector3.UP*(high*(i+1)/n-.1),r,ICE[i%4].lerp(col,.8-.3*i/n),9)
	b.rod(o+Vector3.UP*high,o+Vector3.UP*(high+r*2.6),r*1.24,col.lerp(Color.WHITE,.24),9,.05)
	b.tag=had
	b.rod(o+Vector3.UP*(high-.1),o+Vector3.UP*(high+.2),r*1.3,SNOW,9)

static func palace(c,q:Rect2,high:float,k:int):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=c.pad(q)-Vector3.UP*.4
	var w=q.size.x-5.
	var d=q.size.y-6.
	var col=TINT[k%6]
	var two=TINT[(k+2)%6]
	b.box(o-Vector3.UP*1.,Vector3(w+4.,2.8,d+5.),SNOW)
	o.y+=.4
	var h1=high*.3
	bricks(b,o,Vector3(w,h1,d),col,rng)
	teeth(b,o+Vector3(0.,h1,d*.5),w,ICE[3])
	bricks(b,o+Vector3(0.,h1,-d*.1),Vector3(w*.6,high*.24,d*.62),two,rng)
	teeth(b,o+Vector3(0.,h1+high*.24,d*.21),w*.6,ICE[3])
	for x in [-1.,1.]:
		spire(b,o+Vector3(x*w*.5,0.,d*.5),1.5,high*.46,col)
		spire(b,o+Vector3(x*w*.3,h1,-d*.1),1.2,high*.4,two)
		spire(b,o+Vector3(x*w*.46,0.,-d*.4),1.3,high*.58,col)
	spire(b,o+Vector3(0.,h1+high*.24,-d*.1),1.9,high*.24,col.lerp(two,.5))
	# Kemerli kapı, önünde buz basamaklar.
	var g=o+Vector3(0.,0.,d*.5+.14)
	Kit.glow(b,g+Vector3(0.,h1*.3,.1),Vector3(3.2,h1*.6,.1),Color("fff0c8"),Basis.IDENTITY,.8)
	for i in 9:
		var a=PI*i/8.
		Kit.glow(b,g+Vector3(cos(a)*2.,h1*.56+sin(a)*1.6,.2),Vector3(.6,.6,.3),two,Basis(Vector3.BACK,a),.9)
	for i in 4:Kit.glow(b,g+Vector3(0.,.2-.2*i,.9+.5*i),Vector3(5.-.0*i,.3,.6),ICE[i],Basis.IDENTITY,.6)
	for i in 8:c.person(L.xyz(q.get_center()+Vector2(-w*.4+w*.114*i,q.size.y*.5-.6)),Basis(Vector3.UP,PI))
	c.light(o+Vector3(0.,4.,d*.5+4.),glint(col,1.))

# Kule: katlı pagoda, soğan kubbe ya da dikilitaş.
static func tower(c,q:Rect2,high:float,k:int):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=c.pad(q)-Vector3.UP*.3
	var col=TINT[k%6]
	b.box(o-Vector3.UP*1.,Vector3(9.4,2.6,8.6),SNOW)
	o.y+=.3
	match k%3:
		0:
			var y=0.
			for i in 4:
				var s=6.-1.2*i
				var h=high*.2
				bricks(b,o+Vector3.UP*y,Vector3(s,h,s*.9),col if i%2==0 else TINT[(k+1)%6],rng)
				b.box(o+Vector3.UP*(y+h),Vector3(s+1.4,.3,s*.9+1.4),SNOW)
				Kit.glow(b,o+Vector3(0.,y+h-.2,s*.45+.7),Vector3(s+1.4,.16,.1),TINT[(k+3)%6],Basis.IDENTITY,.9)
				y+=h
			spire(b,o+Vector3.UP*y,.6,high*.06,col)
		1:
			bricks(b,o,Vector3(5.6,high*.4,5.),col,rng)
			spire(b,o+Vector3.UP*high*.4,1.7,high*.2,col)
			for x in [-1.,1.]:
				spire(b,o+Vector3(x*2.4,high*.4,1.8),.8,high*.1,TINT[(k+2)%6])
			# Soğan kubbe.
			var t=o+Vector3.UP*high*.62
			var had=b.tag
			b.tag=Vector2(Kit.LIGHT,.7)
			var rings=[[0.,1.7],[.8,2.3],[1.7,1.9],[2.6,.8],[3.6,.08]]
			for r in 4:b.rod(t+Vector3.UP*rings[r][0],t+Vector3.UP*rings[r+1][0],rings[r][1],TINT[(k+r)%2+k%4].lerp(Color.WHITE,.2*(r%2)),12,rings[r+1][1],false)
			b.tag=had
		2:
			for i in 5:
				var s=4.6-.62*i
				bricks(b,o+Vector3.UP*high*.17*i,Vector3(s,high*.17,s),col.lerp(TINT[(k+1)%6],i/5.),rng)
			Polar.crystal(b,o+Vector3.UP*high*.84,Vector3.UP,1.1,high*.16,ICE[3])
	c.light(o+Vector3(0.,3.4,6.6),glint(col,.9))

# Yolun üstünde buz kapı.
static func gates(c):
	var track=c.track
	var m=60.
	var last=-999.
	var n=0
	while m<track.last-30.:
		if m-last>330. and absf(track.bend_at(m))<.008 and absf(track.bend_at(m+9.))<.008:
			last=m
			var t=c.spot(m,0.)
			var w=track.wall_at(m)+1.7
			var b=c.batch()
			var col=TINT[n%6]
			for s in [-1.,1.]:
				var p=track.place(m,s*w)
				var o=L.xyz(p,-.3)
				spire(b,o,1.4,7.4,col)
				c.busy.append([p,2.4])
			for i in 11:
				var z=-1.+(i+.5)*2./11.
				var low=4.9+1.2*sqrt(maxf(0.,1.-z*z))
				Kit.glow(b,t.origin+t.basis.z*z*(w-1.2)+Vector3.UP*(low+7.)*.5,Vector3(1.1,7.-low,(w-1.2)*2./11.-.06),ICE[i%4].lerp(col,.4),t.basis,.6)
			b.box(t.origin+Vector3.UP*7.1,Vector3(1.4,.26,(w-1.2)*2.),SNOW,t.basis)
			c.light(t.origin+Vector3.UP*4.8,glint(col,.7))
			b.put(c,c.objects)
			n+=1
		m+=5.

# Buz heykeller: kuğu, ayı, balık, kalp, at başı.
static func sculpture(c,q:Rect2,k:int):
	var b=c.at(q.get_center())
	var o=c.pad(q)-Vector3.UP*.2
	var col=ICE[k%3].lerp(TINT[k%6],.6)
	b.box(o-Vector3.UP*.8,Vector3(7.6,2.6,5.4),SNOW)
	Kit.glow(b,o+Vector3(0.,.2,2.74),Vector3(6.8,.4,.08),TINT[(k+1)%6],Basis.IDENTITY,.9)
	o.y+=.5
	var had=b.tag
	b.tag=Vector2(Kit.LIGHT,.75)
	match k%5:
		0:
			b.rod(o+Vector3(-1.8,.9,0.),o+Vector3(.8,1.,0.),1.,col,9,1.2)
			b.rod(o+Vector3(.8,1.,0.),o+Vector3(2.,1.2,0.),1.2,col,9,.4)
			var neck=[Vector3(1.7,1.2,0.),Vector3(2.5,2.2,0.),Vector3(2.1,3.4,0.),Vector3(2.6,4.2,0.),Vector3(3.3,4.,0.)]
			for i in 4:b.rod(o+neck[i],o+neck[i+1],.34-.03*i,col*1.05,7)
			b.rod(o+neck[4],o+Vector3(3.9,3.8,0.),.18,TINT[3],5,.03)
			for s in [-1.,1.]:
				for i in 4:b.quad(o+Vector3(1.-.5*i,1.4,s*.9),o+Vector3(.5-.6*i,3.4-.4*i,s*1.6),o+Vector3(-.4-.6*i,3.-.4*i,s*1.6),o+Vector3(.2-.5*i,1.2,s*1.),col.lerp(Color.WHITE,.12*i))
		1:
			b.rod(o,o+Vector3.UP*2.4,1.5,col,10,1.1)
			b.rod(o+Vector3.UP*2.2,o+Vector3(0.,3.6,.2),.95,col*1.06,9,.8)
			b.rod(o+Vector3(0.,2.9,.8),o+Vector3(0.,2.8,1.5),.42,Color.WHITE,7,.3)
			for s in [-1.,1.]:
				b.rod(o+Vector3(s*.6,3.5,.1),o+Vector3(s*.8,4.,.1),.3,col,6)
				b.rod(o+Vector3(s*1.,2.1,.4),o+Vector3(s*1.9,3.2,.9),.4,col*1.03,7,.3)
				b.rod(o+Vector3(s*.9,.1,.5),o+Vector3(s*1.1,.5,1.6),.5,col*.96,7)
		2:
			for i in 7:
				var x=-2.4+i*.8
				b.rod(o+Vector3(x,1.7+.5*sin(i*.9),0.),o+Vector3(x+.8,1.7+.5*sin(i*.9+.9),0.),.3+.8*sin((i+.5)/7.*PI),col.lerp(TINT[k%6],.12*(i%3)),8,.3+.8*sin((i+1.5)/8.*PI))
			b.quad(o+Vector3(-2.2,1.7,0.),o+Vector3(-3.6,3.1,0.),o+Vector3(-3.,1.7,0.),o+Vector3(-3.6,.5,0.),TINT[k%6])
			b.tri(o+Vector3(-.8,2.9,0.),o+Vector3(1.,3.,0.),o+Vector3(-.4,4.,0.),TINT[k%6])
			for i in 5:b.box(o+Vector3(-2.4+i*1.2,.2,.7),Vector3(1.,.8,.8),ICE[i%4],Basis(Vector3.UP,i))
		3:
			for i in 7:
				for j in 6:
					var x=(i-3)/2.6
					var y=(j-1.6)/2.4
					if pow(x*x+y*y-1.,3.)-x*x*y*y*y<=.2:b.box(o+Vector3((i-3)*.66,.9+j*.66,0.),Vector3(.62,.62,.9),TINT[1] if (i+j)%2==0 else TINT[5])
		4:
			b.rod(o,o+Vector3(.5,2.6,0.),1.2,col,8,.8)
			b.rod(o+Vector3(.5,2.6,0.),o+Vector3(1.,3.7,0.),.8,col*1.04,8,.6)
			b.rod(o+Vector3(.9,3.6,0.),o+Vector3(2.4,2.8,0.),.56,col*1.06,7,.34)
			for s in [-1.,1.]:b.rod(o+Vector3(.8,4.,s*.3),o+Vector3(.7,4.8,s*.36),.16,col,5,.02)
			for i in 7:b.box(o+Vector3(.3-.1*i,4.-.5*i,0.),Vector3(.7,.5,.3),TINT[k%6].lerp(Color.WHITE,.3),Basis(Vector3.BACK,.5))
	b.tag=had
	c.light(o+Vector3(0.,2.4,4.4),glint(TINT[k%6],.8))

# Buz pateni pisti: çevresinde ışık dizileri, patenciler, ortada ağaç.
static func rink(c,q:Rect2):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=c.pad(q)-Vector3.UP*.1
	var w=q.size.x-2.
	var d=q.size.y-2.
	b.box(o-Vector3.UP*1.,Vector3(w+1.4,2.3,d+1.4),SNOW)
	Kit.glow(b,o+Vector3.UP*.18,Vector3(w,.08,d),Color("a8d4f0"),Basis.IDENTITY,.5)
	for i in 14:b.box(o+Vector3(rng.randf_range(-.4,.4)*w,.24,rng.randf_range(-.4,.4)*d),Vector3(rng.randf_range(1.,3.),.02,.07),Color.WHITE,Basis(Vector3.UP,rng.randf()*3.))
	for z in [-1.,1.]:
		b.box(o+Vector3(0.,.6,z*d*.5),Vector3(w,.9,.2),Color("f3efe4"))
		b.box(o+Vector3(0.,1.05,z*d*.5),Vector3(w,.12,.26),Color("d8432f"))
	for x in [-1.,1.]:b.box(o+Vector3(x*w*.5,.6,0.),Vector3(.2,.9,d),Color("f3efe4"))
	for i in 7:
		for z in [-1.,1.]:
			var x=-w*.5+w*i/6.
			b.rod(o+Vector3(x,0.,z*d*.5),o+Vector3(x,3.4,z*d*.5),.06,Kit.DARK,4)
			if i<6:for j in 4:Kit.glow(b,o+Vector3(x+w/6.*(j+.5)/4.,3.3-.5*sin((j+.5)/4.*PI),z*d*.5),Vector3(.2,.24,.2),TINT[(i+j)%6],Basis.IDENTITY,1.)
	# Ortada kat kat ışıklı çam.
	for i in 5:
		b.rod(o+Vector3.UP*(.4+i*.86),o+Vector3.UP*(1.9+i*.86),1.9-.34*i,Color("4f7a5a")*(1.+.05*i),9,.2)
		for j in 6:
			var a=TAU*j/6.+i*.5
			Kit.glow(b,o+Vector3(cos(a)*(1.7-.32*i),.6+i*.86,sin(a)*(1.7-.32*i)),Vector3(.2,.2,.2),TINT[(i+j)%6],Basis.IDENTITY,1.)
	Kit.glow(b,o+Vector3.UP*5.6,Vector3(.6,.6,.2),Color("ffd23f"),Basis(Vector3.BACK,.78),1.)
	for i in 11:
		var a=TAU*i/11.+rng.randf()*.3
		c.person(o+Vector3(cos(a)*w*.34,.22,sin(a)*d*.34),Basis(Vector3.UP,-a))
	c.light(o+Vector3(0.,4.,2.),Color(1.,.96,1.2))

# Buz kaydırağı: basamaklı kule, renkli oluklar.
static func slide(c,q:Rect2,high:float,k:int):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=c.pad(q)-Vector3.UP*.2
	var h=high-3.
	var s=1. if k%2==0 else -1.
	bricks(b,o+Vector3(-s*7.,0.,-.6),Vector3(4.6,h,5.),TINT[k%6],rng)
	teeth(b,o+Vector3(-s*7.,h,1.9),4.6,ICE[3])
	c.flag(o+Vector3(-s*8.4,h,-2.),2.6,TINT[(k+2)%6])
	for lane in 3:
		var had=null
		for i in 9:
			var u=i/8.
			var p=o+Vector3(-s*(4.8-13.*u),.4+(h-.4)*pow(1.-u,1.6),-1.8+lane*1.7)
			if had!=null:
				var x=(p-had).normalized()
				var t=Basis(x,Vector3.BACK.cross(x),Vector3.BACK).orthonormalized()
				Kit.glow(b,(p+had)*.5,Vector3(had.distance_to(p)+.05,.2,1.3),ICE[lane].lerp(TINT[(k+lane)%6],.36),t,.6)
				b.box((p+had)*.5+Vector3(0.,.2,.76),Vector3(had.distance_to(p)+.05,.5,.18),SNOW,t)
			had=p
		if lane!=k%3:c.person(o+Vector3(-s*(4.8-13.*(.3+.2*lane)),.6+(h-.4)*pow(.7-.2*lane,1.6),-1.8+lane*1.7),Basis(Vector3.UP,s*PI*.5))
	for i in 5:c.person(o+Vector3(-s*7.+rng.randf_range(-1.6,1.6),h+.1,rng.randf_range(-2.,1.)),Basis.IDENTITY)

# Ahşap kulübeler: sıcak içecek, kurabiye; damları karlı.
static func stalls(c,q:Rect2,k:int):
	var b=c.at(q.get_center())
	for i in 3:
		var o=L.xyz(q.position+Vector2(2.3+i*4.2,3.))
		var col=[Color("a5392e"),Color("3f6f5a"),Color("8a5a3a")][(i+k)%3]
		b.box(o+Vector3.UP*1.,Vector3(3.4,2.6,2.6),col)
		b.box(o+Vector3(0.,1.35,1.32),Vector3(2.6,1.1,.08),Kit.DARK)
		Kit.glow(b,o+Vector3(0.,1.4,1.37),Vector3(2.4,.9,.05),Color("ffc673"),Basis.IDENTITY,.8)
		b.box(o+Vector3(0.,.8,1.6),Vector3(2.8,.12,.6),Color("8a6846"))
		for z in [-1.,1.]:b.quad(o+Vector3(-2.,2.2,z*1.8),o+Vector3(-2.,3.3,0.),o+Vector3(2.,3.3,0.),o+Vector3(2.,2.2,z*1.8),SNOW*(1. if z>0. else .9))
		for j in 7:Kit.glow(b,o+Vector3(-1.8+j*.6,2.16,1.84),Vector3(.18,.22,.16),TINT[(j+i)%6],Basis.IDENTITY,1.)
		c.person(o+Vector3(-.6,0.,2.6),Basis(Vector3.UP,PI))
		if i==1:c.vents.append([o+Vector3(1.,3.3,0.),.25])
	c.light(L.xyz(q.get_center(),2.4)+Vector3(0.,0.,3.),Color(1.,.8,.54))
