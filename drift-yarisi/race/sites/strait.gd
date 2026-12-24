extends RefCounted
# Körfezi geçen asma köprü: kuleler, ana kablolar, askılar; altta gemiler ve fener, sonda gişeler.
const Kit=preload("res://world/kit.gd")
const L=preload("res://world/land.gd")
const Motorway=preload("res://race/sites/motorway.gd")
const Shore=preload("res://race/sites/shore.gd")
const RED:=Color("b8452f")

static func build(c):
	var rng=c.rng
	var track=c.track
	span(c)
	toll(c)
	ships(c)
	c.lamps(33.,1.,9.)
	var spots=[]
	var m=20.
	while m<track.lap-90.:
		var calm=0.
		for k in 7:calm=maxf(calm,absf(track.bend_at(m+k*4.-12.)))
		if calm<.012 and not track.on_deck(m,30.) and (spots.is_empty() or m-spots[-1]>110.):spots.append(m)
		m+=6.
	for i in spots.size():
		if absf(track.heading(spots[i]).x)>.75:Motorway.roadside(c,spots[i],i)
		else:Motorway.signs(c,spots[i],i)
	var n=[0]
	c.pack([[12.,12.]],5.,34.,.2,func(q,room):
		if room<20. or n[0]>=5 or track.shore(q.get_center())<9. or not c.apart("mill",q.get_center(),70.):return false
		n[0]+=1
		Motorway.turbine(c,L.xyz(q.get_center(),-.2),minf(room*.72,20.),n[0])
		return true,30.)
	# Yol kenarında dinlenme yeri, köy evleri ve tarlalar.
	c.beside([44.,22.],2,3.6,func(q,room,_k):
		if room<6.8 or track.shore(q.get_center())<16.:return false
		Motorway.stop(c,q)
		return true,.6)
	c.beside([10.,8.],20,4.,func(q,room,k):
		if room<5. or track.shore(q.get_center())<9.:return false
		var o=c.pad(q)
		var b=c.at(q.get_center())
		b.box(o-Vector3.UP*1.2,Vector3(9.,2.5,7.),Color("85817a"))
		Kit.hut(b,o+Vector3.UP*.05,Basis.IDENTITY,Vector3(7.8,3.,5.6),[Color("e3dccb"),Color("c9d2d4"),Color("d8b48c")][k%3],[Color("8a4a3a"),Color("4f5a60"),Color("6a4a3a")][k%3],rng)
		return true)
	c.beside([18.,11.],14,3.4,func(q,room,k):
		if track.shore(q.get_center())<8.:return false
		field(c,q,k)
		return true,.1)
	# Kıyı köyleri.
	var left=[16]
	c.pack([[10.,8.]],4.6,4.,.3,func(q,room):
		var p=q.get_center()
		if left[0]<=0:return null
		if room<5. or track.shore(p)<9. or track.beyond(p)>34. or not c.apart("home",p,17.):return false
		left[0]-=1
		var o=c.pad(q)
		var b=c.at(p)
		b.box(o-Vector3.UP*1.2,Vector3(9.,2.5,7.),Color("85817a"))
		Kit.hut(b,o+Vector3.UP*.05,Basis.IDENTITY,Vector3(7.8,3.,5.6),[Color("e3dccb"),Color("c9d2d4"),Color("d8b48c")][left[0]%3],[Color("8a4a3a"),Color("4f5a60"),Color("6a4a3a")][left[0]%3],rng)
		return true,34.)
	c.sponsors(170.,2.1,true,2.2,1.6)

# Sürülmüş tarla ya da balyalı çayır, çevresinde çit.
static func field(c,q:Rect2,k:int):
	var rng=c.rng
	for i in int(q.size.y/1.1):
		for j in 6:
			var p=q.position+Vector2((j+.5)*q.size.x/6.,(i+.5)*1.1)
			var o=L.xyz(p)
			var col=[Color("6f8a3f"),Color("c9a24a"),Color("7a5a3c")][k%3]*rng.randf_range(.9,1.08)
			if k%3==1 and i%3==1 and j%2==0:c.at(p).rod(o+Vector3(-.6,.6,0.),o+Vector3(.6,.6,0.),.6,Color("d9b45c"),9)
			else:c.at(p).box(o+Vector3.UP*.1,Vector3(q.size.x/6.+.02,.34 if k%3==0 else .2,.62),col)
	for i in 10:
		for e in [q.position.y,q.end.y]:
			var p=Vector2(q.position.x+(i+.5)*q.size.x/10.,e)
			c.at(p).box(L.xyz(p)+Vector3.UP*.5,Vector3(.14,1.1,.14),Color("8a6846"))
			c.at(p).box(L.xyz(p)+Vector3.UP*.75,Vector3(q.size.x/10.,.1,.07),Color("9a7850"))

static func span(c):
	var track=c.track
	var one=track.bridges[0]
	var from:float=track.first+one[0]*track.step
	var to:float=track.first+one[1]*track.step
	var run=to-from
	var at_=[from+run*.2,from+run*.8]
	var high=17.
	var w=func(m:float)->float:return track.wall_at(m)+1.6
	# Kule: iki ayak, aralarında üç kiriş; suya kadar iner.
	for m in at_:
		var b=c.batch()
		var t=c.spot(m,0.)
		var z:float=w.call(m)
		for s in [-1.,1.]:
			var p=t.origin+t.basis.z*s*z
			var base=L.xyz(track.place(m,s*z)).y
			b.box(Vector3(p.x,(base+p.y)*.5-1.,p.z),Vector3(2.,p.y-base+2.,1.7),RED,t.basis)
			b.box(p+Vector3.UP*high*.5,Vector3(1.7,high,1.4),RED,t.basis)
			b.box(p+Vector3.UP*high,Vector3(2.2,.6,1.9),RED*1.08,t.basis)
			b.box(Vector3(p.x,base+.6,p.z),Vector3(5.,2.4,4.6),Color("9a978e"),t.basis)
			Kit.glow(b,p+Vector3.UP*(high+.7),Vector3(.5,.6,.5),Color("ff4632"),Basis.IDENTITY,.9)
			for y in 5:b.box(p+Vector3.UP*(2.+y*3.)+t.basis.x*.86,Vector3(.06,1.8,.8),RED*.86,t.basis)
		for y in [.52,.94]:b.box(t.origin+Vector3.UP*high*y,Vector3(1.1,1.2,z*2.),RED,t.basis)
		b.box(t.origin-Vector3.UP*2.4,Vector3(1.6,1.6,z*2.),RED*.94,t.basis)
		b.put(c,c.objects)
	# Ana kablo: kulelerin arasında çukurlaşır, uçlarda kaya bloğuna iner.
	var sag=func(m:float)->float:
		if m<at_[0]:return lerpf(-1.,high,pow((m-from+14.)/(at_[0]-from+14.),1.25))
		if m>at_[1]:return lerpf(-1.,high,pow((to+14.-m)/(to+14.-at_[1]),1.25))
		var u=(m-at_[0])/(at_[1]-at_[0])*2.-1.
		return lerpf(2.2,high,u*u)
	var step=3.6
	var n=int((run+28.)/step)
	var b=c.batch()
	for i in n:
		if i%14==13:
			b.put(c,c.objects)
			b=c.batch()
		var a=from-14.+i*step
		var e=a+step
		for s in [-1.,1.]:
			var p=c.spot(a,s*w.call(a)).origin
			var q=c.spot(e,s*w.call(e)).origin
			b.rod(p+Vector3.UP*sag.call(a),q+Vector3.UP*sag.call(e),.22,RED*1.05,6,-1.,false)
			if a>from and a<to and sag.call(a)>1.6:b.rod(p,p+Vector3.UP*sag.call(a),.055,Color("d8cfc4"),4,-1.,false)
			if i%3==0:Kit.glow(b,p+Vector3.UP*(sag.call(a)+.3),Vector3(.26,.26,.26),Color("ffe2a0"),Basis.IDENTITY,.7)
	b.put(c,c.objects)
	for m in [from-15.,to+15.]:
		for s in [-1.,1.]:
			var t=c.spot(m,s*(w.call(m)+.4))
			var p=Vector2(t.origin.x,t.origin.z)
			c.at(p).box(t.origin+Vector3.UP*.3,Vector3(7.,3.4,2.4),Color("a9a59c"),t.basis)
			c.busy.append([p,4.])
	# Yan yol ayakları: kulelerden kıyıya.
	for m in [from+run*.07,from+run*.93]:c.pier(c.at(track.place(m)),m,track.wall_at(m),"concrete",Color("a9a59c"))
	for k in 6:c.light(c.spot(lerpf(from,to,(k+.5)/6.),0.).origin+Vector3.UP*5.,Color(1.,.86,.6))

# Gişeler: bitişten sonra yolun üstünde uzun saçak ve kulübeler.
static func toll(c):
	var track=c.track
	var m:float=track.lap+54.
	var t=c.spot(m,0.)
	var w:float=track.wall_at(m)+3.
	var b=c.batch()
	var s=Basis(t.basis.x,Vector3.UP,t.basis.z)
	for z in [-1.,1.]:
		b.box(t.origin+s*Vector3(0.,2.8,z*(w-.6)),Vector3(1.2,5.8,.8),Color("c9c6ba"),s)
		var p=t.origin+s*Vector3(0.,0.,z*(w+2.4))
		b.box(p+Vector3.UP*1.4,Vector3(2.6,2.8,2.2),Color("e8e4da"),s)
		b.box(p+Vector3.UP*1.8,Vector3(2.66,1.,2.26),Color("26343f"),s)
		b.box(p+Vector3.UP*2.9,Vector3(3.2,.24,2.8),Color("c23a2c"),s)
		c.busy.append([Vector2(p.x,p.z),3.6])
	b.box(t.origin+Vector3.UP*5.9,Vector3(2.8,.7,w*2.+7.),Color("e8e4da"),s)
	b.box(t.origin+Vector3.UP*6.35,Vector3(3.2,.24,w*2.+7.6),Color("c23a2c"),s)
	for k in 3:
		for e in [-1.,1.]:Kit.glow(b,t.origin+s*Vector3(e*1.44,5.9,(k-1)*5.4),Vector3(.08,.5,1.6),Color("5df08a") if k!=1 else Color("ffd34d"),s,.95)
	b.box(t.origin+Vector3.UP*7.5,Vector3(.24,1.6,7.6),Color("1d5b8f"),s)
	for e in [-1.,1.]:Kit.words(b,"TOLL",t.origin+s*Vector3(e*.16,7.5,0.),1.1,Color("f1ece0"),s*Basis(Vector3.UP,PI*.5*e),.9)
	b.put(c,c.objects)
	c.light(t.origin+Vector3.UP*5.,Color(1.,.92,.74))

# Körfezde yük gemisi, römorkör, yelkenliler; kayalıkta fener.
static func ships(c):
	var track=c.track
	var rng=c.rng
	var l=track.pools[0]
	var put=0
	for i in 60:
		var p=Vector2(l[0]+rng.randf_range(-.72,.72)*l[2],l[1]+rng.randf_range(-.74,.74)*l[3])
		var big=put==0
		if track.shore(p)>(-15. if big else -7.) or track.beyond(p)<(15. if big else 7.) or not c.apart("ship",p,27.):continue
		var node=Node3D.new()
		node.position=Vector3(p.x,l[4],p.y)
		node.rotation.y=rng.randf_range(-.25,.25)+(PI if rng.randf()<.5 else 0.)
		c.add_child(node)
		var b=c.batch()
		if big:freighter(b,rng)
		elif put%2==1:sail(b,rng)
		else:tug(b)
		b.put(node,c.objects)
		c.waves.append([node,rng.randf()*TAU])
		put+=1
		if put>=7:break
	for i in 60:
		var a=TAU*i/60.
		var p=Vector2(l[0]+cos(a)*l[2]*.9,l[1]+sin(a)*l[3]*.9)
		if track.beyond(p)<8. or track.beyond(p)>26. or not c.empty(p,4.):continue
		var o=Vector3(p.x,l[4]-.6,p.y)
		var b=c.at(p)
		for k in 5:b.rod(o+Vector3(cos(k*1.3)*1.8,-.4,sin(k*1.3)*1.8),o+Vector3(cos(k*1.3)*1.6,1.2+.2*(k%2),sin(k*1.3)*1.6),1.9,Color("6f6d6b"),7,1.1)
		for k in 5:b.rod(o+Vector3.UP*(1.2+k*1.5),o+Vector3.UP*(2.7+k*1.5),1.15-.08*k,Color("c8372d") if k%2==0 else Color("f0ece0"),10,1.07-.08*k,false)
		b.rod(o+Vector3.UP*8.7,o+Vector3.UP*8.9,1.3,Kit.DARK,10)
		Kit.glow(b,o+Vector3.UP*9.4,Vector3(.8,1.,.8),Color("fff0b0"),Basis.IDENTITY,.9)
		b.rod(o+Vector3.UP*9.9,o+Vector3.UP*10.8,1.1,Color("c8372d"),10,.08)
		c.busy.append([p,4.])
		break

static func hull(b,rings:Array,high:float,col:Color):
	for k in rings.size()-1:
		var a=rings[k]
		var z=rings[k+1]
		for s in [-1.,1.]:
			b.quad(Vector3(a[0],high+a[2],s*a[1]),Vector3(z[0],high+z[2],s*z[1]),Vector3(z[0]*.97,.5,s*z[1]*.9),Vector3(a[0],.5,s*a[1]*.9),col*(1. if s>0. else .92))
			b.quad(Vector3(a[0],.5,s*a[1]*.9),Vector3(z[0]*.97,.5,s*z[1]*.9),Vector3(z[0]*.95,-.5,s*z[1]*.8),Vector3(a[0],-.5,s*a[1]*.8),Color("8a3428"))
		b.quad(Vector3(a[0],high+a[2]-.3,-a[1]),Vector3(z[0],high+z[2]-.3,-z[1]),Vector3(z[0],high+z[2]-.3,z[1]),Vector3(a[0],high+a[2]-.3,a[1]),Color("7d6a58"))
	var a=rings[0]
	b.quad(Vector3(a[0],high+a[2],-a[1]),Vector3(a[0],high+a[2],a[1]),Vector3(a[0],-.5,a[1]*.8),Vector3(a[0],-.5,-a[1]*.8),col*.9)

static func freighter(b,rng):
	hull(b,[[-15.,3.,.6],[-9.,3.7,0.],[8.,3.7,0.],[13.,2.4,.7],[17.,.1,1.5]],2.6,Color("2b4a63"))
	for i in 5:
		for r in 1+(i+1)%2+int(i%3==0):
			for s in 3:b.box(Vector3(-5.4+i*3.4,3.2+r*1.5,-2.2+s*2.2),Vector3(3.2,1.44,2.1),[Color("b8412f"),Color("d08a2c"),Color("3f7f5f"),Color("c9c4b4"),Color("2f6a8f")][rng.randi()%5])
	b.box(Vector3(-11.4,5.,0.),Vector3(3.8,5.,6.4),Color("ece8dc"))
	b.box(Vector3(-11.2,6.6,0.),Vector3(3.86,.8,6.46),Color("22303a"))
	b.rod(Vector3(-13.4,6.,0.),Vector3(-13.4,9.4,0.),.8,Color("c23a2c"),9)
	b.rod(Vector3(-11.4,7.5,0.),Vector3(-11.4,10.4,0.),.1,Color("d8d3c6"),5)
	Kit.glow(b,Vector3(-11.4,10.5,0.),Vector3(.3,.3,.3),Color("ff5a3a"),Basis.IDENTITY,.9)

static func tug(b):
	hull(b,[[-4.,1.5,0.],[-1.,1.8,0.],[2.4,1.5,.4],[4.4,.1,1.]],1.2,Color("a63d2c"))
	b.box(Vector3(.4,2.2,0.),Vector3(2.8,2.,2.2),Color("ece8dc"))
	b.box(Vector3(.5,2.6,0.),Vector3(2.86,.7,2.26),Color("22303a"))
	b.rod(Vector3(-1.4,2.,0.),Vector3(-1.4,4.4,0.),.4,Color("e0a92e"),8)

static func sail(b,rng):
	hull(b,[[-3.,.9,0.],[0.,1.15,0.],[2.4,.7,.2],[4.,.05,.5]],.8,Color("f0ece0"))
	b.rod(Vector3(.4,.6,0.),Vector3(.4,7.6,0.),.07,Color("d8d3c6"),5)
	var col=[Color("f3efe4"),Color("e8613a"),Color("3f8fa8")][rng.randi()%3]
	b.tri(Vector3(.3,7.4,0.),Vector3(.3,1.4,0.),Vector3(-3.,1.4,.5),Color("f3efe4"))
	b.tri(Vector3(.5,6.8,0.),Vector3(3.8,1.3,.1),Vector3(.5,1.4,.2),col)
