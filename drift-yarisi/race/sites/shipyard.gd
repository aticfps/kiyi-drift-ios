extends RefCounted
# Tersane: kuru havuzdaki gemi, kızakta yarım tekneler, vinçler, sac istifleri, kaynak ışıkları.
const Kit=preload("res://world/kit.gd")
const L=preload("res://world/land.gd")
const Harbour=preload("res://race/sites/harbour.gd")
const Works=preload("res://race/sites/works.gd")
const HULLS:=[Color("a8402c"),Color("2f5a78"),Color("3f5a4a"),Color("6a6f74")]

static func build(c):
	var rng=c.rng
	var track=c.track
	var data=c.data
	quay(c)
	c.lamps(25.,1.1,7.4)
	# Büyük gemi: yolun iki kolu arasındaki havuz ("dock": orta x, z'nin başı ve sonu, eni).
	if data.has("dock"):drydock(c,data.dock)
	c.pack([[38.,17.]],3.4,2.,.7,func(q,room):
		if room<8. or track.beyond(q.get_center())>24. or not c.apart("slip",q.get_center(),60.):return false
		slip(c,q,minf(room-1.5,8.))
		return true)
	c.pack([[30.,18.],[22.,14.]],4.,3.,.45,func(q,room):
		if room<6.5:return false
		Works.hall(c,q,minf(room-1.9,rng.randf_range(7.,11.)))
		return true)
	var arms=[9]
	c.pack([[7.,7.]],2.6,2.,.3,func(q,room):
		var p=q.get_center()
		if arms[0]<=0:return null
		if room<14. or track.beyond(p)>14. or not c.share("crane",p,9,46.):return false
		arms[0]-=1
		jib(c,L.xyz(p),minf(room-3.,17.),arms[0])
		return true)
	c.pack([[9.,6.],[6.4,3.4]],2.4,1.4,.6,func(q,room):
		var p=q.get_center()
		var b=c.at(p)
		var o=L.xyz(p)
		var roll=rng.randf()
		if q.size.x>8.:
			if roll<.3 and room>3.:propeller(b,o,rng)
			elif roll<.65:
				# Sac istifi.
				for r in rng.randi_range(3,6):b.box(o+Vector3(rng.randf_range(-.2,.2),.14+r*.22,rng.randf_range(-.15,.15)),Vector3(7.,.16,3.8),[Color("8a5a42"),Color("6f777d"),Color("9a6a4a")][r%3],Basis(Vector3.UP,rng.randf_range(-.04,.04)))
			elif roll<.85:
				# Gemi kaburgaları.
				for k in 4:
					var x=-3.+k*2.
					for s in [-1.,1.]:
						b.rod(o+Vector3(x,.2,s*.3),o+Vector3(x,.9,s*2.),.14,HULLS[0],5)
						b.rod(o+Vector3(x,.9,s*2.),o+Vector3(x,minf(room-.4,3.),s*2.4),.14,HULLS[0],5)
				b.box(o+Vector3.UP*.2,Vector3(7.6,.3,.5),HULLS[0]*.8)
			else:anchor(b,o)
		elif room>3.:
			for h in (2 if room>5.6 and roll<.4 else 1):Harbour.container(b,o+Vector3.UP*2.62*h,Basis(Vector3.UP,rng.randf_range(-.05,.05)),[HULLS[0],HULLS[1],Color("d08a2c"),Color("8d8f92")][rng.randi()%4])
		else:
			for k in 5:
				var w=o+Vector3((k%3-1)*.9,0.,(int(k/3.)-.5)*.9)
				b.rod(w,w+Vector3.UP*.95,.34,[Color("2f6a8f"),Color("c58a32"),Color("9b2f28")][rng.randi()%3],8)
		return true)
	c.sponsors(80.,1.4,true)

static func quay(c):
	var track=c.track
	var data=c.data
	var b=c.batch()
	var x=track.box.position.x-40.
	while x<track.box.end.x+40.:
		b.box(Vector3(x,-.3,data.sea-.1),Vector3(5.96,.9,.9),Color("a5a39b"))
		if int(x/6.)%2==0:b.rod(Vector3(x,.1,data.sea+1.1),Vector3(x,.62,data.sea+1.1),.22,Color("2b2d31"),8,.3)
		x+=6.
	b.put(c,c.objects)
	for x0 in [track.box.position.x+16.,track.box.end.x-34.]:
		for k in 14:
			var at=x0+ceilf(k*.5)*4.*(1. if k%2==0 else -1.)
			if minf(track.beyond(Vector2(at-4.,data.sea+5.6)),track.beyond(Vector2(at+4.,data.sea+5.6)))<.8:continue
			Harbour.crane(c,Vector3(at,0.,data.sea+2.6))
			break

# Teknenin gövdesi: x boyunca kesitler, burnu +x'te. up: su kesiminin üstü başka renk.
static func hull(b,o:Vector3,turn:Basis,long_:float,wide:float,high:float,col:Color,low:Color,ribs:=0.):
	var n=12
	var ring=func(k:int)->Array:
		var t=k/float(n)
		var w=wide*.5*minf(1.,.62+t*3.)*(1.-pow(maxf(0.,(t-.62)/.38),2.2))
		var x=lerpf(-long_*.5,long_*.5,t)
		var lift=high*(.98+.16*pow(maxf(0.,t-.6)/.4,2.))
		return [Vector3(x-(long_*.06 if t>.9 else 0.),.5,w*.35),Vector3(x,high*.42,w*.92),Vector3(x+long_*.012*(1. if t>.9 else 0.),lift,w)]
	for k in n:
		var a=ring.call(k)
		var e=ring.call(k+1)
		var bare=ribs>0. and k>=n*(1.-ribs)
		for s in [-1.,1.]:
			var f=func(v:Vector3)->Vector3:return o+turn*Vector3(v.x,v.y,v.z*s)
			if bare:
				# Sacı daha takılmamış: kaburgalar.
				for j in 2:b.rod(f.call(a[j]),f.call(a[j+1]),.2,HULLS[0]*.9,5)
				b.rod(f.call(a[2]),f.call(e[2]),.14,HULLS[0]*.8,4)
				b.rod(f.call(a[1]),f.call(e[1]),.14,HULLS[0]*.8,4)
			else:
				b.quad(f.call(a[0]),f.call(e[0]),f.call(e[1]),f.call(a[1]),low)
				b.quad(f.call(a[1]),f.call(e[1]),f.call(e[2]),f.call(a[2]),col*(1.+.03*(k%2)))
		if not bare:
			b.quad(o+turn*Vector3(a[2].x,a[2].y-.5,-a[2].z),o+turn*Vector3(e[2].x,e[2].y-.5,-e[2].z),o+turn*Vector3(e[2].x,e[2].y-.5,e[2].z),o+turn*Vector3(a[2].x,a[2].y-.5,a[2].z),Color("8a7a62"))
	var a=ring.call(0)
	b.quad(o+turn*Vector3(a[1].x,a[1].y,-a[1].z),o+turn*Vector3(a[2].x,a[2].y,-a[2].z),o+turn*Vector3(a[2].x,a[2].y,a[2].z),o+turn*Vector3(a[1].x,a[1].y,a[1].z),col*.9)

static func drydock(c,d:Array):
	var b=c.batch()
	var rng=c.rng
	var from:float=d[1]
	var to:float=d[2]
	var w:float=d[3]
	var mid=Vector3(d[0],0.,(from+to)*.5)
	var long_=to-from
	c.take(Rect2(d[0]-w*.5-1.2,from-2.,w+2.4,long_+4.))
	# Havuz: koyu taban, basamaklı taş kenarlar.
	b.box(mid+Vector3.UP*.03,Vector3(w,.06,long_),Color("33363a"))
	for s in [-1.,1.]:
		for k in 2:b.box(mid+Vector3(s*(w*.5-.35-k*.7),.35-.12*k,0.),Vector3(.7,.7-.24*k,long_),Color("8b887f")*(1.-.12*k))
	b.box(Vector3(mid.x,.35,to-.3),Vector3(w,.7,.7),Color("8b887f"))
	b.box(Vector3(mid.x,.7,from+.4),Vector3(w,1.4,1.2),Color("a8402c"))
	var turn=Basis(Vector3.UP,PI*.5)
	var high=5.4
	hull(b,mid+Vector3(0.,.3,0.),turn,long_-9.,w-6.4,high,Color("2b3a48"),Color("a8402c"))
	# Güverte: köşk kıçta, ambar kapakları, direk.
	var stern=mid+Vector3(0.,high,long_*.5-15.)
	for r in 3:
		b.box(stern+Vector3(0.,1.+r*1.9,0.),Vector3((w-8.)*(1.-.12*r),1.9,8.-1.4*r),Color("e4e0d4")*(1.-.03*r))
		Kit.glow(b,stern+Vector3(0.,1.3+r*1.9,4.03-.7*r),Vector3((w-9.)*(1.-.12*r),.5,.06),Color("ffd9a0") if r<2 else Color("9fd0dc"),Basis.IDENTITY,.4)
	b.rod(stern+Vector3(0.,5.6,1.),stern+Vector3(0.,8.4,1.),.95,Color("c8372d"),10,.85)
	b.rod(stern+Vector3(0.,7.2,1.),stern+Vector3(0.,7.8,1.),.97,Color("e8e4da"),10,.95)
	c.vents.append([stern+Vector3(0.,8.6,1.),.5])
	for k in 4:
		var h=mid+Vector3(0.,high+.2,-long_*.5+16.+k*(long_-42.)/3.5)
		b.box(h,Vector3(w-10.5,.7,(long_-42.)/4.6),[Color("8d5a42"),Color("7f868a")][k%2])
		b.box(h+Vector3.UP*.4,Vector3(w-11.5,.1,.3),Kit.DARK)
	b.rod(mid+Vector3(0.,high,-long_*.5+9.),mid+Vector3(0.,high+5.,-long_*.5+9.),.16,Color("e0b03a"),6)
	# İskeleler ve kaynakçılar.
	for s in [-1.,1.]:
		for k in 5:
			var p=mid+Vector3(s*(w*.5-2.2),0.,-long_*.5+9.+k*(long_-18.)/4.)
			for z in [-1.4,1.4]:
				for x in [-.5,.5]:b.rod(p+Vector3(x,0.,z),p+Vector3(x,5.6,z),.06,Color("c58a32"),4)
			for h in [1.8,3.6,5.4]:b.box(p+Vector3.UP*h,Vector3(1.2,.1,3.),Color("a08058"))
			if k%2==0:Kit.glow(b,p+Vector3(-s*.7,2.3+k*.5,.3),Vector3(.28,.28,.28),Color("cfeaff"),Basis(Vector3.UP,.7),1.)
	c.light(mid+Vector3(0.,3.4,long_*.5+1.),Color(.8,.92,1.))
	b.put(c,c.objects)

# Kızakta yapılan tekne: önü saclı, arkası kaburga.
static func slip(c,q:Rect2,high:float):
	var rng=c.rng
	var p=q.get_center()
	var o=L.xyz(p)
	var b=c.at(p)
	b.box(o+Vector3.UP*.12,Vector3(37.,.3,16.),Color("6d6a64"))
	for x in 9:b.box(o+Vector3(-14.+x*3.5,.6,0.),Vector3(.8,.9,2.4),Color("7d5b3f"))
	var turn=Basis.IDENTITY if rng.randf()<.5 else Basis(Vector3.UP,PI)
	var col=HULLS[1+rng.randi()%3]
	hull(b,o+Vector3.UP*.7,turn,31.,9.4,maxf(3.,high*.62),col,HULLS[0],.42)
	for s in [-1.,1.]:
		for k in 4:
			var w=o+Vector3(-12.+k*8.,0.,s*6.4)
			for x in [-1.3,1.3]:b.rod(w+Vector3(x,0.,0.),w+Vector3(x,maxf(3.4,high*.7),0.),.06,Color("c58a32"),4)
			for h in [1.6,3.2]:b.box(w+Vector3.UP*h,Vector3(3.,.1,1.1),Color("a08058"))
	Kit.glow(b,o+turn*Vector3(6.,2.6,5.),Vector3(.3,.3,.3),Color("cfeaff"),Basis(Vector3.UP,.7),1.)
	b.box(o+Vector3(16.,1.2,6.6),Vector3(3.4,2.2,2.4),Color("d8a13a"))

# Döner kollu vinç.
static func jib(c,o:Vector3,high:float,i:int):
	var b=c.at(Vector2(o.x,o.z))
	var col=[Color("d9772b"),Color("3f7fa0"),Color("d8b03a")][i%3]
	b.box(o+Vector3.UP*.4,Vector3(5.,.8,5.),Color("77756f"))
	Kit.lattice(b,o+Vector3.UP*.8,o+Vector3.UP*high,1.9,col)
	b.box(o+Vector3.UP*(high+.9),Vector3(3.,1.8,2.4),Color("e4e0d4"))
	b.box(o+Vector3.UP*(high+1.1),Vector3(3.04,.7,2.44),Kit.DARK)
	var a=[0.,PI,.5,2.7][i%4]
	var x=Vector3(cos(a),0.,sin(a))
	var tip=o+Vector3.UP*(high+4.4)+x*11.
	Kit.lattice(b,o+Vector3.UP*(high+1.4)+x*1.,tip,.9,col)
	b.rod(o+Vector3.UP*(high+4.8),tip,.05,Kit.DARK,4)
	b.rod(o+Vector3.UP*(high+1.6),o+Vector3.UP*(high+4.8),.16,col,5)
	b.box(o+Vector3.UP*(high+1.)-x*2.6,Vector3(2.,1.6,2.),Color("5b6066"))
	b.rod(tip,tip-Vector3.UP*(high*.5),.04,Kit.DARK,4)
	b.box(tip-Vector3.UP*(high*.5),Vector3(2.6,.5,1.2),HULLS[0])
	Kit.glow(b,tip+Vector3.UP*.4,Vector3(.3,.3,.3),Color("ff4632"),Basis.IDENTITY,.7)

static func propeller(b,o:Vector3,rng):
	var gold=Color("c79a3f")
	var turn=Basis(Vector3.UP,rng.randf_range(-.5,.5))*Basis(Vector3.RIGHT,-.7)
	var m=o+Vector3.UP*1.9
	b.rod(m-turn.z*.5,m+turn.z*.6,.55,gold,10,.4)
	for k in 5:
		var t=turn*Basis(Vector3.BACK,TAU*k/5.)
		b.quad(m+t*Vector3(-.2,.4,-.2),m+t*Vector3(-.9,1.7,-.3),m+t*Vector3(.3,2.3,0.),m+t*Vector3(.6,.6,.25),gold*(1. if k%2==0 else .9))
	for s in [-1.,1.]:b.box(o+Vector3(s*1.4,.3,0.),Vector3(.5,.6,2.6),Color("7d5b3f"))

static func anchor(b,o:Vector3):
	var col=Color("4a4d52")
	var t=Basis(Vector3.RIGHT,-1.1)
	var m=o+Vector3.UP*.8
	b.box(m,Vector3(.45,4.4,.4),col,t)
	b.box(m+t*Vector3(0.,1.7,0.),Vector3(2.6,.4,.35),col,t)
	for s in [-1.,1.]:
		b.box(m+t*Vector3(s*.9,-1.8,0.),Vector3(2.1,.5,.5),col,t*Basis(Vector3.BACK,s*.55))
		b.box(m+t*Vector3(s*1.8,-1.1,0.),Vector3(.8,.8,.3),col,t*Basis(Vector3.BACK,.78))
	for k in 6:b.rod(o+Vector3(1.4+k*.42,.16,1.5+.1*(k%2)),o+Vector3(1.75+k*.42,.16,1.5-.1*(k%2)),.13,col*1.2,5)
