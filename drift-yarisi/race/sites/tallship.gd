extends RefCounted
# Eski rıhtım: üç direkli yelkenliler, tuğla ambarlar, tahta vinçler, meyhaneler, fıçı ve sandık
# yığınları, toplar, gaz lambaları.
const Kit=preload("res://world/kit.gd")
const L=preload("res://world/land.gd")
const Oldtown=preload("res://race/sites/oldtown.gd")
const BRICK:=[Color("9c5440"),Color("8a4a3c"),Color("a9674c"),Color("7d5148")]
const WOOD:=Color("7d5b3f")
const SAIL:=Color("eae0c8")
const ROOF:=Color("4f5563")

static func build(c):
	var rng=c.rng
	var track=c.track
	quay(c)
	c.beside([18.,12.],11,2.6,func(q,room,k):
		if q.position.y<c.data.sea+7.:return false
		if room<7.:return false
		warehouse(c,q,minf(room,rng.randf_range(10.,15.)),k)
		return true,.2)
	c.beside([12.,10.],8,2.4,func(q,room,k):
		if q.position.y<c.data.sea+7.:return false
		if room<5.4:return false
		tavern(c,q,minf(room,9.),k)
		return true,.6)
	c.beside([26.,11.],1,2.8,func(q,room,_k):
		if q.position.y<c.data.sea+7.:return false
		if room<8.:return false
		dock(c,q,minf(room,17.))
		return true,.5,61)
	c.beside([10.,8.],7,2.2,func(q,room,k):
		if q.position.y<c.data.sea+7.:return false
		if room<4.4:return false
		if k%2==0:crane(c,q,minf(room,9.))
		else:goods(c,q,k)
		return true,.85)
	c.pack([[18.,12.],[13.,10.],[9.,7.]],2.8,1.4,.62,func(q,room):
		if q.position.y<c.data.sea+7.:return false
		if room<4. or track.beyond(q.get_center())>34.:return false
		if q.size.x<10.:goods(c,q,rng.randi())
		elif room>8. and q.size.x>15.:warehouse(c,q,minf(room,rng.randf_range(9.,15.)),rng.randi()%12)
		elif room>5.4:tavern(c,q,minf(room,8.6),rng.randi()%12)
		else:goods(c,q,rng.randi())
		return true)
	c.along_road(16.,1.3,func(p,out,_i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,.5):return
		c.light(Oldtown.lantern(c.at(q),p,-out),Color(1.,.72,.4))
		c.busy.append([q,.7]))
	c.along_road(7.,2.2,func(p,out,i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,1.2):return
		var b=c.at(q)
		var t=Basis(Vector3.UP.cross(out),Vector3.UP,out)
		var roll=rng.randf()
		if roll<.3:
			for k in 3:Oldtown.barrel(b,p+t*Vector3(k*.9-.9,0.,(k%2)*.3),rng)
			Oldtown.barrel(b,p+t*Vector3(-.45,.9,.1),rng)
		elif roll<.5:
			for k in 3:b.box(p+t*Vector3((k%2)*1.1-.5,.45+.88*int(k/2.),0.),Vector3(1.,.86,.9),WOOD*rng.randf_range(.86,1.2),t*Basis(Vector3.UP,rng.randf_range(-.2,.2)))
		elif roll<.62:cannon(b,p,t)
		elif roll<.74:
			# Halat kangalı.
			for k in 4:b.rod(p+Vector3.UP*(.16*k),p+Vector3.UP*(.16*k+.14),.7-.06*k,Color("c7a878")*(1. if k%2==0 else .88),10)
		elif roll<.9 and out.z<.3:
			for k in 2:c.person(p+t*Vector3(k-.5,0.,.2),Basis(t.x,Vector3.UP,-out))
		else:return
		c.busy.append([q,1.4]),true)
	c.sponsors(130.,1.3)

static func cannon(b,p:Vector3,t:Basis):
	b.box(p+t*Vector3(0.,.45,0.),Vector3(1.3,.36,.8),WOOD,t)
	for x in [-.4,.4]:
		for z in [-.44,.44]:b.rod(p+t*Vector3(x,.26,z-.06),p+t*Vector3(x,.26,z+.06),.26,Color("5a4030"),8)
	b.rod(p+t*Vector3(-.8,.78,0.),p+t*Vector3(1.2,1.,0.),.26,Color("2f3238"),9,.18)

# Yelkenli: karinası kavisli tekne, kıç kasarası, üç direk, serenler, sarılı ya da açık yelken.
static func ship(b,o:Vector3,turn:Basis,k:float,col:Color,band:Color,open:bool,rng):
	var at=func(x:float,y:float,z:float)->Vector3:return o+turn*Vector3(x,y,z)*k
	var n=12
	var ring=func(i:int)->Array:
		var u=i/float(n)
		var x=lerpf(-11.,11.,u)
		var w=2.9*(.72+.6*sin(minf(u*2.4,1.57)) -.32)*(1.-pow(maxf(0.,(u-.6)/.4),2.))+.06
		var y=2.6+1.5*pow(maxf(0.,.36-u)/.36,1.2)+1.1*pow(maxf(0.,u-.6)/.4,1.5)
		return [x,w,y]
	for i in n:
		var a=ring.call(i)
		var e=ring.call(i+1)
		for s in [-1.,1.]:
			var rows=[[-.9,.55],[.7,.96],[1.5,1.],[2.,1.]]
			for r in 4:
				var y0=rows[r][0] if r<3 else a[2]-.9
				var lo_a=at.call(a[0],rows[r][0] if r<3 else 2.,s*a[1]*rows[r][1])
				var lo_e=at.call(e[0],rows[r][0] if r<3 else 2.,s*e[1]*rows[r][1])
				var hi_a=at.call(a[0],rows[r+1][0] if r<3 else a[2],s*a[1]*(rows[r+1][1] if r<3 else .94))
				var hi_e=at.call(e[0],rows[r+1][0] if r<3 else e[2],s*e[1]*(rows[r+1][1] if r<3 else .94))
				b.quad(lo_a,lo_e,hi_e,hi_a,[Color("5a3f33"),col,band,col*1.08][r])
			if i>1 and i<n-2:b.box(at.call((a[0]+e[0])*.5,1.76,s*(a[1]+e[1])*.5),Vector3(.5,.42,.1)*k,Kit.DARK,turn)
		b.quad(at.call(a[0],a[2]-.7,-a[1]*.93),at.call(e[0],e[2]-.7,-e[1]*.93),at.call(e[0],e[2]-.7,e[1]*.93),at.call(a[0],a[2]-.7,a[1]*.93),Color("b08a5c")*(1. if i%2==0 else .94))
	# Kıç: pencereler, fener.
	var a0=ring.call(0)
	b.quad(at.call(-11.,-.9,-a0[1]*.5),at.call(-11.,a0[2],-a0[1]),at.call(-11.,a0[2],a0[1]),at.call(-11.,-.9,a0[1]*.5),col*.92)
	for i in 3:Kit.glow(b,at.call(-11.06,3.,(i-1)*1.),Vector3(.08,.6,.6)*k,Color("ffcf86"),turn,.6)
	b.box(at.call(-8.8,4.,0.),Vector3(3.6,1.2,3.6)*k,col*1.05,turn)
	Kit.glow(b,at.call(-11.2,5.1,0.),Vector3(.4,.6,.4)*k,Color("ffcf86"),turn,.8)
	b.rod(at.call(10.4,3.2,0.),at.call(16.,5.6,0.),.2*k,WOOD,6,.08*k)
	var masts=[[-6.4,11.5,.78],[-.4,15.,1.],[5.4,13.,.9]]
	for m in masts:
		var h:float=m[1]
		b.rod(at.call(m[0],1.6,0.),at.call(m[0],h,0.),.24*k,WOOD*1.05,7,.1*k)
		for y in 3:
			var hy=h*(.44+.2*y)
			var wide=(4.6-.9*y)*m[2]
			b.rod(at.call(m[0]+.2,hy,-wide),at.call(m[0]+.2,hy,wide),.12*k,WOOD,5)
			if open:
				var low=hy-h*.17
				for j in 4:
					var z0=-wide*.94+wide*1.88*j/4.
					var z1=z0+wide*.47
					var bow=func(z:float)->float:return .9*(1.-pow(z/wide,2.))
					b.quad(at.call(m[0]+.3,hy,z0),at.call(m[0]+.3,hy,z1),at.call(m[0]+.3+bow.call(z1),low,z1*1.05),at.call(m[0]+.3+bow.call(z0),low,z0*1.05),SAIL*(1. if j%2==0 else .95))
			else:
				for j in 5:b.rod(at.call(m[0]+.2,hy-.24,-wide*.9+wide*.36*j),at.call(m[0]+.2,hy-.24,-wide*.9+wide*.36*(j+1)),.24*k,SAIL*(1. if j%2==0 else .92),6)
		b.rod(at.call(m[0],h*.66,0.),at.call(m[0],h*.66+.5,0.),.6*k,WOOD,8)
		for s in [-1.,1.]:
			for j in 2:b.rod(at.call(m[0]-1.+j*1.4,2.6,s*2.3),at.call(m[0],h*.68,s*.2),.035*k,Color("4a3c30"),3,-1.,false)
		b.tri(at.call(m[0],h,0.),at.call(m[0],h-.8,0.),at.call(m[0]-2.,h-.4,.2),band)
	# Pruva yelkenleri ve baş halatları.
	b.rod(at.call(5.4,12.6,0.),at.call(15.6,5.5,0.),.035*k,Color("4a3c30"),3,-1.,false)
	b.rod(at.call(-.4,14.4,0.),at.call(5.4,8.6,0.),.035*k,Color("4a3c30"),3,-1.,false)
	if open:
		for j in 2:b.tri(at.call(6.+j*2.2,11.-j*2.4,0.),at.call(7.2+j*2.,5.,.3),at.call(12.+j*2.4,5.8-j*.2,0.),SAIL*(1.-.05*j))

static func quay(c):
	var rng=c.rng
	var track=c.track
	var sea:float=c.data.sea
	var x=track.box.position.x-4.
	var i=0
	while x<track.box.end.x+20.:
		var b=c.at(Vector2(x,sea-6.))
		ship(b,Vector3(x,-1.,sea-5.4),Basis(Vector3.UP,PI if i%2==0 else 0.),.92+.08*(i%3),[Color("6b4a36"),Color("3a3f4c"),Color("7d3f33"),Color("4a5a4c")][i%4],[Color("d9a63c"),Color("e8e0cc"),Color("e8e0cc"),Color("d9a63c")][i%4],false,rng)
		# İskele tahtası.
		b.quad(Vector3(x-1.,.2,sea+1.4),Vector3(x+1.,.2,sea+1.4),Vector3(x+1.,1.6,sea-2.8),Vector3(x-1.,1.6,sea-2.8),WOOD*1.2)
		x+=33.
		i+=1
	# Açıkta yelkeni dolu gemiler.
	for k in 2:
		var p=Vector2(lerpf(track.box.position.x,track.box.end.x,.24+.5*k),sea-29.)
		ship(c.at(p),Vector3(p.x,-1.,p.y),Basis(Vector3.UP,.3-.5*k),1.05,[Color("7d3f33"),Color("3a4f63")][k],Color("e8e0cc"),true,rng)
	x=track.box.position.x-20.
	i=0
	while x<track.box.end.x+20.:
		var p=Vector2(x,sea+2.4)
		var b=c.at(p)
		b.rod(Vector3(x,-.1,sea+.9),Vector3(x,.8,sea+.9),.24,Color("2f3238"),8,.18)
		b.rod(Vector3(x,.8,sea+.9),Vector3(x,.95,sea+.9),.32,Color("2f3238"),8)
		if track.beyond(p)>1.8 and c.empty(p,1.):
			if i%3==1:for k in 4:Oldtown.barrel(b,Vector3(x+(k%2)*.9,.0+.9*int(k/3.),sea+2.4+.8*int(k/2.)*float(k<3)),rng)
			elif i%5==2:cannon(b,Vector3(x,0.,sea+2.6),Basis(Vector3.UP,PI*.5))
			if i%3==1 or i%5==2:c.busy.append([p,1.4])
		x+=6.6
		i+=1

# Tuğla ambar: yola dönük üçgen alınlıklar, demir kepenkli kapılar, makaralı kiriş, badana yazı.
static func warehouse(c,q:Rect2,high:float,k:int):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var w=q.size.x-1.6
	var d=q.size.y-2.4
	var bays=2
	var bw=w/bays
	var rise=bw*.36
	var wall=high-rise-.4
	var col=BRICK[k%4]
	for e in bays:
		var p=o+Vector3(-w*.5+bw*(e+.5),0.,0.)
		var tone=col*(1. if (e+k)%2==0 else .92)
		b.box(p+Vector3.UP*wall*.5,Vector3(bw,wall,d),tone)
		var ridge=wall+rise
		for z in [-1.,1.]:b.tri(p+Vector3(-bw*.5,wall,z*d*.5),p+Vector3(0.,ridge,z*d*.5),p+Vector3(bw*.5,wall,z*d*.5),tone*(1.04 if z>0. else .85))
		for s in [-1.,1.]:b.quad(p+Vector3(s*(bw*.5+.2),wall-.12,d*.5+.3),p+Vector3(0.,ridge+.12,d*.5+.3),p+Vector3(0.,ridge+.12,-d*.5-.2),p+Vector3(s*(bw*.5+.2),wall-.12,-d*.5-.2),ROOF*(1. if s<0. else .86))
		var f=p+Vector3(0.,0.,d*.5)
		# Taş silmeler ve köşe taşları.
		for y in range(1,int(wall/3.)+1):b.box(f+Vector3(0.,y*3.,.06),Vector3(bw,.18,.2),Color("c9bda6"))
		var floors=maxi(1,int(wall/3.))
		for y in floors:
			# Ortada yük kapısı, yanlarda kemerli pencereler.
			b.box(f+Vector3(0.,y*3.+1.3,.05),Vector3(1.7,2.1,.12),[Color("35505a"),Color("5a3a30"),Color("3f5a44")][(k+e)%3])
			b.box(f+Vector3(0.,y*3.+1.3,.12),Vector3(.1,2.1,.06),Kit.DARK)
			for s in [-1.,1.]:
				b.box(f+Vector3(s*bw*.32,y*3.+1.5,.05),Vector3(1.2,1.5,.12),Color("2c343c"))
				if rng.randf()<.55:Kit.glow(b,f+Vector3(s*bw*.32,y*3.+1.5,.1),Vector3(.94,1.2,.06),Color("ffc673"),Basis.IDENTITY,.4)
				b.box(f+Vector3(s*bw*.32,y*3.+2.4,.08),Vector3(1.5,.22,.16),Color("c9bda6"))
		b.rod(f+Vector3(0.,ridge-1.1,-.2),f+Vector3(0.,ridge-1.1,1.7),.14,WOOD,5)
		b.rod(f+Vector3(0.,ridge-1.1,1.5),f+Vector3(0.,wall*.5+.8,1.5),.04,Color("c7a878"),3)
		b.box(f+Vector3(0.,wall*.5+.3,1.5),Vector3(.9,.9,.9),WOOD*1.1)
		b.rod(f+Vector3(0.,ridge-1.,-.02),f+Vector3(0.,ridge-1.,.1),.62,Color("c9bda6"),10)
	var name_=["EAST INDIA","RUM","TEA","SPICES","COTTON","KINGSQUAY"][k%6]
	if wall>5.6 and Kit.width(name_,.9)<w-1.:Kit.words(b,name_,o+Vector3(0.,wall-.56,d*.5+.14),.8,Color("ece2cc"))

# Meyhane: ahşap karkas, cumbalı kat, asılı tabela, önünde fıçı masalar.
static func tavern(c,q:Rect2,high:float,k:int):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var s=Vector3(q.size.x-2.2,high,q.size.y-4.)
	var y1=2.7
	var y2=clampf(high-2.6,3.4,5.6)
	b.box(o+Vector3(0.,y1*.5,-.7),Vector3(s.x,y1,s.z),BRICK[(k+1)%4]*.92)
	b.box(o+Vector3(0.,(y1+y2)*.5,-.4),Vector3(s.x+.4,y2-y1,s.z+.6),Color("e6dac0"))
	var f=o+Vector3(0.,0.,s.z*.5-.1)
	for i in 6:b.box(f+Vector3(-s.x*.5+s.x*i/5.,(y1+y2)*.5,.04),Vector3(.2,y2-y1,.12),Color("4a3528"))
	for y in [y1,y2-.1]:b.box(f+Vector3(0.,y,.05),Vector3(s.x+.4,.24,.16),Color("4a3528"))
	var ridge=high-.2
	for z in [-1.,1.]:b.quad(o+Vector3(-s.x*.5-.5,y2-.2,-.4+z*(s.z*.5+.8)),o+Vector3(-s.x*.5-.5,ridge,-.4),o+Vector3(s.x*.5+.5,ridge,-.4),o+Vector3(s.x*.5+.5,y2-.2,-.4+z*(s.z*.5+.8)),Color("7a4a3a")*(1. if z>0. else .86))
	for e in [-1.,1.]:b.tri(o+Vector3(e*s.x*.5,y2-.1,-.4+s.z*.5),o+Vector3(e*s.x*.5,ridge,-.4),o+Vector3(e*s.x*.5,y2-.1,-.4-s.z*.5),Color("e6dac0")*.9)
	for i in 3:
		var x=-s.x*.33+s.x*.33*i
		b.box(f+Vector3(x,1.2,-.36),Vector3(1.4,1.9 if i==1 else 1.3,.1),Color("4f3626") if i==1 else Color("2c343c"))
		if i!=1:Kit.glow(b,f+Vector3(x,1.2,-.28),Vector3(1.1,1.,.06),Color("ffb95e"),Basis.IDENTITY,.6)
		if y2>4.4:Kit.glow(b,f+Vector3(x+.7,(y1+y2)*.5+.1,.12),Vector3(.8,.8,.05),Color("ffc673"),Basis.IDENTITY,.4)
	b.box(o+Vector3(s.x*.3,ridge+.2,-1.),Vector3(.9,1.8,.9),BRICK[k%4])
	if k%2==0:c.vents.append([o+Vector3(s.x*.3,ridge+1.2,-1.),.3])
	# Tabela: çapa, balina, kadeh.
	var t=f+Vector3(-s.x*.5+.7,y1+.5,1.)
	b.box(t+Vector3(0.,.8,-.5),Vector3(.1,.1,1.4),Kit.DARK)
	b.box(t,Vector3(1.4,1.1,.12),[Color("2f4f6a"),Color("7d3f33"),Color("3f5a44")][k%3])
	Kit.words(b,["ANCHOR","WHALE","PARROT","KRAKEN"][k%4],t+Vector3(0.,-.1,.08),.24,Color("f0d890"))
	for i in 2:
		var p=f+Vector3(-1.6+i*3.4,0.,1.6)
		Oldtown.barrel(b,p,rng)
		for j in 2:c.person(p+Vector3(-.8+j*1.6,0.,.1),Basis(Vector3.UP,PI*.5*(1. if j==0 else -1.)))
	c.light(f+Vector3(0.,2.2,2.6),Color(1.,.7,.4))

# Kuru havuzda omurgası çatılan gemi.
static func dock(c,q:Rect2,high:float):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	b.box(o+Vector3.UP*.12,Vector3(q.size.x-1.,.3,q.size.y-1.),Color("8a7a62"))
	for i in 7:
		var x=-9.+i*3.
		b.box(o+Vector3(x,.7,0.),Vector3(.7,1.,3.),WOOD)
		for s in [-1.,1.]:b.rod(o+Vector3(x,.2,s*4.6),o+Vector3(x,3.6,s*2.8),.12,WOOD*1.15,5)
	ship(b,o+Vector3(0.,2.,0.),Basis.IDENTITY,minf(.86,(high-2.4)/15.),Color("a5794e"),Color("8a6846"),false,c.rng)

# Tekerlekli tahta liman vinci.
static func crane(c,q:Rect2,high:float):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	b.box(o+Vector3.UP*.4,Vector3(6.6,.8,4.6),Color("8d867c"))
	b.box(o+Vector3(-.8,2.2,0.),Vector3(3.4,3.,3.),WOOD)
	for z in [-1.,1.]:b.quad(o+Vector3(-2.8,3.6,z*1.9),o+Vector3(-2.8,4.8,0.),o+Vector3(1.2,4.8,0.),o+Vector3(1.2,3.6,z*1.9),ROOF*(1. if z>0. else .86))
	b.rod(o+Vector3(-.8,2.,1.52),o+Vector3(-.8,2.,2.),1.5,WOOD*1.2,14)
	b.rod(o+Vector3(-.8,2.,2.),o+Vector3(-.8,2.,2.04),1.1,Color("4a3528"),14)
	var tip=o+Vector3(4.,high-.6,.4)
	for s in [-.5,.5]:b.rod(o+Vector3(.4,2.4,s),tip+Vector3(0.,0.,s*.3),.17,WOOD*1.1,5)
	b.rod(tip,tip-Vector3.UP*(high-3.4),.04,Color("c7a878"),3)
	b.box(tip-Vector3.UP*(high-3.),Vector3(1.2,.9,1.),WOOD*1.3)
	for i in 3:Oldtown.barrel(b,o+Vector3(2.4+i*.8,.8,-1.2),c.rng)

# Yük meydanı: sandık yığınları, çuvallar, çapa, ağlar.
static func goods(c,q:Rect2,k:int):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	for i in 9:
		var p=o+Vector3(-2.6+(i%4)*1.25,.5+.98*(int(i/4.)),-1.4+.3*(i%2))
		if i==7:continue
		b.box(p,Vector3(1.15,.95,1.1),WOOD*rng.randf_range(.86,1.25),Basis(Vector3.UP,rng.randf_range(-.12,.12)))
		b.box(p+Vector3(0.,0.,.56),Vector3(1.15,.12,.05),Color("5a4030"))
	for i in 6:b.box(o+Vector3(2.4+(i%3)*.7,.22+.36*int(i/3.),-.6),Vector3(.9,.4,1.2),Color("d6c29a")*rng.randf_range(.9,1.06),Basis(Vector3.UP,rng.randf_range(-.3,.3)))
	if k%2==0:
		# Yaslanmış çapa.
		var a=o+Vector3(-1.4,.3,1.6)
		b.rod(a,a+Vector3(1.,2.4,-.4),.13,Color("2f3238"),6)
		for s in [-1.,1.]:b.rod(a,a+Vector3(s*1.1+.2,.9,.3),.16,Color("2f3238"),6,.05)
		b.rod(a+Vector3(.4,2.,-.9),a+Vector3(1.3,2.,.3),.09,WOOD,5)
	else:for i in 3:Oldtown.barrel(b,o+Vector3(-2.+i*.9,0.,1.6),rng)
