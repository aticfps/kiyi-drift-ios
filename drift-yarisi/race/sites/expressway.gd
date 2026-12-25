extends RefCounted
# Gece ekspres yolu: ışık tünelleri, gökdelenler, dev ekranlar, yön levhaları, gişeler, yolun
# yanında akan ışıklı havaray, katlı otoparklar.
const Kit=preload("res://world/kit.gd")
const L=preload("res://world/land.gd")
const Motorway=preload("res://race/sites/motorway.gd")
const Neon=preload("res://race/sites/neon.gd")
const TONE:=[Color("3fd6e8"),Color("ff5fa8"),Color("8a6bff"),Color("ffb546"),Color("6affb0")]
const GLASS:=[Color("26354a"),Color("2f3550"),Color("20303c"),Color("3a3548"),Color("2a3f48")]

static func build(c):
	var rng=c.rng
	var track=c.track
	tolls(c)
	tunnels(c)
	c.lamps(30.,1.,9.,Color(1.,.84,.6))
	var m=150.
	var i=0
	while m<track.last-70.:
		var calm=0.
		for k in 7:calm=maxf(calm,absf(track.bend_at(m+k*4.-12.)))
		if calm<.016 and c.empty(track.place(m,track.wall_at(m)+1.),3.):
			if absf(track.heading(m).x)>.75:Motorway.roadside(c,m,i)
			else:Motorway.signs(c,m,i)
			i+=1
			m+=130.
		m+=6.
	c.beside([18.,15.],9,2.6,func(q,room,k):
		if room<11.:return false
		Neon.screen(c,q,minf(room,24.),k)
		return true,.35,31)
	c.beside([16.,14.],30,2.4,func(q,room,k):
		if room<9.:return false
		if k%5==4:garage(c,q,minf(room,14.),k)
		else:tower(c,q,minf(room,rng.randf_range(18.,46.)),k)
		return true)
	c.pack([[18.,16.],[14.,13.],[10.,9.]],2.8,1.6,.72,func(q,room):
		if room<7. or track.beyond(q.get_center())>64.:return false
		var k=rng.randi()%20
		if q.size.x>12. and room>14.:tower(c,q,minf(room,rng.randf_range(18.,52.)),k)
		elif q.size.x>12.:garage(c,q,minf(room,11.),k)
		else:Neon.block(c,q,minf(room,rng.randf_range(8.,18.)),k)
		return true)
	# Duvarın dibinde kesintisiz ışık şeridi.
	c.along_road(6.,.9,func(p,out,n):
		var q=Vector2(p.x,p.z)
		var b=c.at(q)
		var t=Basis(Vector3.UP.cross(out),Vector3.UP,out)
		Kit.glow(b,p+Vector3.UP*.3,Vector3(4.6,.14,.14),TONE[int(n/10.)%5],t,1.),true)
	c.sponsors(120.,2.1,true,2.2,1.6)

# Gökdelen: kademeli gövde, ışıklı kenarlar, sivri tepe; türüne göre dilimli ya da eğik damlı.
static func tower(c,q:Rect2,high:float,k:int):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var w=q.size.x-2.4
	var d=q.size.y-3.
	var col=GLASS[k%5]
	var tone=TONE[k%5]
	var kind=k%4
	var h=high-2.
	b.box(o+Vector3.UP*1.6,Vector3(w+1.,3.2,d+1.),Color("1c2028"))
	var n=maxi(3,int(w/2.6))
	for i in n:Kit.glow(b,o+Vector3(-w*.5+w*(i+.5)/n,1.4,d*.5+.54),Vector3(w/n-.5,2.,.06),Color("ffe2b0") if (i+k)%3!=0 else tone,Basis.IDENTITY,.6)
	Kit.glow(b,o+Vector3(0.,3.3,d*.5+.56),Vector3(w+1.,.16,.12),tone,Basis.IDENTITY,1.)
	if kind==0:
		var y=3.
		for r in 3:
			var s=1.-.2*r
			var e=(h-3.)*[.5,.3,.2][r]
			Kit.block(b,o+Vector3.UP*y,Vector3(w*s,e,d*s),col,Kit.GLASS,rng)
			y+=e
			for z in [-1.,1.]:Kit.glow(b,o+Vector3(z*w*s*.5,y-e*.5,d*s*.5+.06),Vector3(.16,e,.16),tone,Basis.IDENTITY,1.)
			Kit.glow(b,o+Vector3(0.,y,d*s*.5+.06),Vector3(w*s,.16,.16),tone,Basis.IDENTITY,1.)
		b.rod(o+Vector3.UP*y,o+Vector3.UP*high,.2,Kit.STEEL,6,.04)
	elif kind==1:
		Kit.block(b,o+Vector3.UP*3.,Vector3(w,h-6.,d),col,Kit.OFFICE,rng)
		# Eğik cam dam.
		var y=o.y+h-3.
		var x0=o.x-w*.5
		var x1=o.x+w*.5
		var z0=o.z-d*.5
		var z1=o.z+d*.5
		b.quad(Vector3(x0,y,z1),Vector3(x1,y,z1),Vector3(x1,y+4.,z0),Vector3(x0,y+4.,z0),tone*.5)
		for x in [x0,x1]:b.tri(Vector3(x,y,z1),Vector3(x,y+4.,z0),Vector3(x,y,z0),col)
		for i in 5:Kit.glow(b,Vector3(lerpf(x0,x1,(i+.5)/5.),y+2.1,(z0+z1)*.5),Vector3(.2,.12,Vector2(d,4.).length()*.96),tone,Basis(Vector3.RIGHT,atan2(4.,d)),1.)
	elif kind==2:
		var r=minf(w,d)*.5
		var s=int((h-3.)/2.2)
		for i in s:
			b.rod(o+Vector3.UP*(3.+i*2.2),o+Vector3.UP*(4.5+i*2.2),r,col*(1. if i%2==0 else 1.12),14,-1.,false)
			var had=b.tag
			b.tag=Vector2(Kit.LIGHT,.5)
			b.rod(o+Vector3.UP*(4.5+i*2.2),o+Vector3.UP*(5.2+i*2.2),r*.97,Color("ffdca0") if (i*7+k)%5<3 else col*1.5,14,-1.,false)
			b.tag=had
		var top=3.+s*2.2
		b.rod(o+Vector3.UP*top,o+Vector3.UP*(top+.5),r*1.1,tone*.7,14)
		Kit.glow(b,o+Vector3.UP*(top+1.1),Vector3(1.2,1.2,1.2),tone,Basis(Vector3.UP,.78),1.)
	else:
		for s in [-1.,1.]:Kit.block(b,o+Vector3(s*w*.27,3.,0.),Vector3(w*.44,h-3.-(3. if s>0. else 0.),d),col*(1. if s>0. else 1.14),Kit.GLASS,rng)
		for y in range(8,int(h-4.),7):
			b.box(o+Vector3(0.,y,0.),Vector3(w*.2,1.6,d*.5),Color("8fc4d8")*.6)
			Kit.glow(b,o+Vector3(0.,y+.9,d*.25),Vector3(w*.2,.14,.14),tone,Basis.IDENTITY,1.)
		for s in [-1.,1.]:Kit.glow(b,o+Vector3(s*w*.05,h*.5,d*.5+.06),Vector3(.16,h-6.,.12),tone,Basis.IDENTITY,1.)
	Kit.glow(b,o+Vector3(0.,high+.2,0.),Vector3(.4,.4,.4),Color("ff4632"),Basis.IDENTITY,.9)
	if k%3==0:c.light(o+Vector3(0.,2.6,d*.5+3.),tone.lerp(Color.WHITE,.4))

# Katlı otopark: açık katlarda arabalar, dolanan rampa.
static func garage(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var w=q.size.x-2.4
	var d=q.size.y-3.
	var n=clampi(int((high-1.)/2.8),2,4)
	for r in n+1:
		b.box(o+Vector3.UP*(r*2.8+.15),Vector3(w,.4,d),Color("7d8288"))
		if r<n:
			b.box(o+Vector3(0.,r*2.8+1.4,-d*.5+.3),Vector3(w,2.6,.4),Color("565b62"))
			Kit.glow(b,o+Vector3(0.,r*2.8+2.5,0.),Vector3(w-1.,.1,.3),Color("dff4ff"),Basis.IDENTITY,.7)
			for s in [-1.,0.,1.]:b.box(o+Vector3(s*(w*.5-.3),r*2.8+1.4,d*.5-.4),Vector3(.5,2.6,.5),Color("8b9096"))
		b.box(o+Vector3(0.,r*2.8+.7,d*.5),Vector3(w,.7,.16),Color("8b9096"))
		if r<n+1:
			for i in int(w/3.):
				if (i*3+r*5+k)%4!=0:Kit.car(b,o+Vector3(-w*.5+1.7+i*3.,r*2.8+.36,d*.5-2.8),Basis(Vector3.UP,PI*.5),Kit.COATS[(i+r+k)%Kit.COATS.size()],c.rng)
	b.box(o+Vector3(w*.5-1.,n*1.4+1.8,d*.5+.3),Vector3(1.6,3.4,.3),Color("1d5b8f"))
	Kit.words(b,"P",o+Vector3(w*.5-1.,n*1.4+2.2,d*.5+.48),1.6,Color("fff4dc"),Basis.IDENTITY,1.)

# Başlangıçta gişeler.
static func tolls(c):
	var track=c.track
	var m:float=track.first+(78. if track.open_ else 40.)
	for k in 30:
		if absf(track.bend_at(m))<.012:break
		m+=4.
	var t=c.spot(m,0.)
	var w=track.wall_at(m)+1.2
	var b=c.batch()
	for s in [-1.,1.]:
		b.box(Vector3(0.,3.4,s*w),Vector3(1.4,6.8,1.4),Color("3a4048"))
		c.busy.append([track.place(m,s*w),2.])
		Kit.glow(b,Vector3(-.76,3.4,s*w),Vector3(.1,6.,.3),TONE[0],Basis.IDENTITY,1.)
	b.box(Vector3(0.,7.2,0.),Vector3(5.,.5,w*2.+3.),Color("4a525c"))
	b.box(Vector3(0.,7.5,0.),Vector3(4.,.2,w*2.+2.),Color("5c6670"))
	for i in 3:
		var z=(i-1)*w*.6
		b.box(Vector3(-2.6,6.9,z),Vector3(.2,1.2,3.),Color("14161c"))
		Kit.glow(b,Vector3(-2.72,6.9,z),Vector3(.06,.8,.8),Color("6affb0") if i!=2 else Color("ff5a4a"),Basis(Vector3.RIGHT,PI*.25),1.)
		Kit.glow(b,Vector3(0.,6.9,z),Vector3(3.,.1,.4),Color("f4fbff"),Basis.IDENTITY,1.)
	b.place(0,Vector3.ZERO,t.basis,t.origin)
	b.put(c,c.objects)
	c.light(t.origin+Vector3.UP*5.6,Color(.86,.95,1.))

# Işık tünelleri: peş peşe kaburgalar.
static func tunnels(c):
	var track=c.track
	var m:float=track.first+170.
	var last=-999.
	var n=0
	while m<track.last-90.:
		var calm=0.
		for k in 8:calm=maxf(calm,absf(track.bend_at(m+k*6.)))
		if m-last>230. and calm<.02:
			last=m
			for r in 7:
				var at=m+r*6.5
				var t=c.spot(at,0.)
				var w=track.wall_at(at)+1.
				var b=c.at(Vector2(t.origin.x,t.origin.z))
				var from=b.verts.size()
				var col=TONE[(n+int(r/3.))%5]
				var shape=[Vector2(-w,0.),Vector2(-w-.5,3.4),Vector2(-w*.72,6.8),Vector2(w*.72,6.8),Vector2(w+.5,3.4),Vector2(w,0.)]
				for i in 5:
					var a=Vector3(0.,shape[i].y,shape[i].x)
					var e=Vector3(0.,shape[i+1].y,shape[i+1].x)
					b.rod(a,e,.2,Color("3a4048"),5)
					var z=(e-a).normalized()
					Kit.glow(b,(a+e)*.5+Vector3(-.22,0.,0.),Vector3(.1,.18,a.distance_to(e)),col,Basis(Vector3.RIGHT,z.cross(Vector3.RIGHT),z).orthonormalized(),1.)
				b.place(from,Vector3.ZERO,t.basis,t.origin)
				for s in [-1.,1.]:c.busy.append([track.place(at,s*w),1.])
				if r%2==0:c.light(t.origin+Vector3.UP*5.,col.lerp(Color.WHITE,.35))
			n+=1
			m+=60.
		m+=5.
