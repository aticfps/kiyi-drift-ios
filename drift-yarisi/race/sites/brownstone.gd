extends RefCounted
# Tuğla mahalle: merdivenli sıra evler, yangın merdivenleri, damda ahşap su depoları, demir ayaklar
# üstünde yüksek tren, basket sahası, köşe dükkânı, sarı taksiler, tüten rögarlar.
const Kit=preload("res://world/kit.gd")
const L=preload("res://world/land.gd")
const BRICK:=[Color("8f4632"),Color("a0583c"),Color("74382c"),Color("b07048"),Color("7e4a3e"),Color("5f3a34")]
const STONE:=Color("c9b89c")
const IRON:=Color("2c3634")
const GREEN:=Color("3f5f4e")
const CAB:=Color("f0b52a")

static func build(c):
	var rng=c.rng
	var track=c.track
	c.beside([44.,11.],4,2.6,func(q,room,k):
		if room<11.6:return false
		viaduct(c,q,k)
		return true,.2,61)
	c.beside([30.,11.],3,2.6,func(q,room,k):
		if room<11.6:return false
		viaduct(c,q,k+4)
		return true,.7,61)
	c.beside([18.,13.],3,2.4,func(q,room,k):
		if room<4.:return false
		court(c,q,k)
		return true,.45,41)
	c.beside([18.,12.],12,2.2,func(q,room,k):
		if room<9.:return false
		row(c,q,minf(room,rng.randf_range(11.,15.)),k)
		return true)
	c.beside([14.,13.],8,2.2,func(q,room,k):
		if room<11.:return false
		block(c,q,minf(room,rng.randf_range(15.,25.)),k)
		return true,.1)
	c.pack([[18.,12.],[14.,13.],[12.,11.],[9.,8.]],2.6,1.5,.74,func(q,room):
		if room<4. or track.beyond(q.get_center())>52.:return false
		var k=rng.randi()%24
		if q.size.x>16. and room>9.:row(c,q,minf(room,rng.randf_range(10.,15.)),k)
		elif q.size.x>11. and room>10.:block(c,q,minf(room,rng.randf_range(13.,28.)),k)
		elif q.size.x<10. and k%3==0:lot(c,q,k)
		elif room>5. and q.size.x<13.:deli(c,q,minf(room,7.),k)
		else:lot(c,q,k)
		return true)
	c.along_road(24.,1.2,func(p,out,_i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,.5):return
		var b=c.at(q)
		b.rod(p,p+Vector3.UP*.8,.3,IRON,8,.18)
		b.rod(p+Vector3.UP*.8,p+Vector3.UP*5.2,.12,IRON,6)
		b.rod(p+Vector3.UP*5.2,p-out*1.3+Vector3.UP*5.6,.08,IRON,5)
		b.rod(p-out*1.3+Vector3.UP*5.6,p-out*1.3+Vector3.UP*5.2,.46,IRON,8,.1)
		Kit.glow(b,p-out*1.3+Vector3.UP*5.06,Vector3(.5,.3,.5),Color("ffd68a"),Basis.IDENTITY,.8)
		c.light(p-out*1.3+Vector3.UP*4.8,Color(1.,.8,.52))
		c.busy.append([q,.6]))
	c.along_road(8.,2.1,func(p,out,i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,1.2):return
		var b=c.at(q)
		var t=Basis(Vector3.UP.cross(out),Vector3.UP,out)
		match i%8:
			0:
				# Yangın musluğu.
				b.rod(p,p+Vector3.UP*.8,.26,Color("d8382c"),8)
				b.rod(p+Vector3.UP*.8,p+Vector3.UP*1.06,.3,Color("d8382c"),8,.1)
				b.rod(p+t*Vector3(-.44,.56,0.),p+t*Vector3(.44,.56,0.),.13,Color("e8e2d4"),6)
			1,5:tree(c,b,p,i)
			2:
				for k in 3:b.box(p+t*Vector3(k*.8-.8,.6,0.),Vector3(.7,1.2,.6),[Color("3a5f9a"),Color("c8372d"),CAB][k],t)
			3:
				for k in 5:b.rod(p+t*Vector3(k*.6-1.2,0.,.3*(k%2)),p+t*Vector3(k*.6-1.2,.7,.3*(k%2)),.4,Color("23262b")*(1.+.2*(k%2)),7,.14)
			4:
				b.rod(p+Vector3.UP*.02,p+Vector3.UP*.06,.6,IRON,10)
				c.vents.append([p+Vector3.UP*.2,.5])
			6:
				for k in 2:c.person(p+t*Vector3(k-.5,0.,.2),Basis(t.x,Vector3.UP,-out))
			_:
				b.rod(p,p+Vector3.UP*2.5,.06,IRON,5)
				b.box(p+Vector3.UP*2.5,Vector3(1.4,.34,.06),GREEN,t)
				Kit.words(b,["ELM ST","5TH AV","OAK ST"][(i/8)%3],p+Vector3.UP*2.5-out*.06,.22,Color("f4efe2"),Basis(-t.x,Vector3.UP,-out))
		c.busy.append([q,1.2]))
	c.sponsors(110.,1.4,false,1.2,.6)

static func tree(c,b,p:Vector3,k:int):
	var rng=c.rng
	b.box(p+Vector3.UP*.06,Vector3(1.6,.14,1.6),Color("4a4038"))
	var top=p+Vector3(.1,2.6,0.)
	b.rod(p,top,.14,Color("5a4636"),6,.1)
	var had=b.tag
	b.tag=Vector2.ZERO
	var leaf=[Color("d8902e"),Color("c8602a"),Color("e0b040")][k%3]
	for i in 9:
		var a=i*2.4
		var r=1.1*sqrt(i/9.)
		b.box(top+Vector3(cos(a)*r,.5+rng.randf_range(-.4,.7),sin(a)*r),Vector3.ONE*rng.randf_range(.7,1.1),leaf*rng.randf_range(.84,1.1),Basis(Vector3(1.,1.,.4).normalized(),a))
	b.tag=had

# Sıra evler: her biri başka tuğla, önünde taş merdiven, cumba, saçak.
static func row(c,q:Rect2,high:float,k:int):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var w=q.size.x-.8
	var n=int(w/5.6)
	var u=w/n
	var d=q.size.y-4.
	for i in n:
		var x=-w*.5+u*(i+.5)
		var col=BRICK[(k+i*2)%6]
		var h=high-1.4-(.8 if (i+k)%3==0 else 0.)
		var z=d*.5-1.6
		var m=o+Vector3(x,0.,-1.6)
		b.box(m+Vector3.UP*h*.5,Vector3(u-.06,h,d),col)
		b.box(m+Vector3.UP*(h+.02),Vector3(u-.6,.1,d-.6),Color("5a5652"))
		# Kat sayısı kadar pencere sırası; ikisi ışıklı.
		var floors=int((h-1.6)/2.7)
		for f in floors:
			var y=2.4+f*2.7
			for e in 3:
				if e==0 and i%2==0 and f<2:continue
				var px=o+Vector3(x+(e-1)*u*.3,y+.6,z)
				b.box(px+Vector3(0.,.86,.04),Vector3(1.1,.24,.24),STONE)
				b.box(px+Vector3(0.,-.86,.06),Vector3(1.1,.18,.3),STONE)
				if rng.randf()<.34:Kit.glow(b,px+Vector3(0.,0.,.04),Vector3(.86,1.5,.08),Color("ffd68a"),Basis.IDENTITY,.4)
				else:b.box(px+Vector3(0.,0.,.03),Vector3(.86,1.5,.08),Color("2b3640"))
				b.box(px+Vector3(0.,0.,.08),Vector3(.9,.08,.06),STONE)
		if i%2==0:
			# Cumba.
			b.box(o+Vector3(x-u*.3,h*.42,z+.5),Vector3(1.8,h*.56,1.),col*1.1)
			for f in 2:
				Kit.glow(b,o+Vector3(x-u*.3,h*.28+f*2.7,z+1.03),Vector3(1.2,1.6,.06),Color("ffd68a") if f==0 else Color("4a5a66"),Basis.IDENTITY,.4)
			b.box(o+Vector3(x-u*.3,h*.7+.1,z+.55),Vector3(2.1,.24,1.3),STONE)
		# Saçak.
		b.box(m+Vector3(0.,h-.1,d*.5+.2),Vector3(u-.1,.5,.7),[STONE,GREEN,Color("6a4a3c")][(k+i)%3])
		for e in 5:b.box(m+Vector3(-u*.4+e*u*.2,h-.5,d*.5+.16),Vector3(.2,.5,.4),[STONE,GREEN,Color("6a4a3c")][(k+i)%3]*.9)
		# Taş merdiven ve kapı.
		var door=x+u*.26
		b.box(o+Vector3(door,2.2,z+.06),Vector3(1.3,2.4,.1),[Color("2f4a3a"),Color("7a2a24"),Color("23344d")][(k+i)%3])
		Kit.glow(b,o+Vector3(door,3.6,z+.1),Vector3(1.1,.3,.06),Color("ffe0a0"),Basis.IDENTITY,.6)
		b.box(o+Vector3(door,3.9,z+.2),Vector3(1.8,.24,.6),STONE)
		for s in 5:b.box(o+Vector3(door,.1+s*.11,z+2.3-s*.44),Vector3(1.7,.2+s*.22,.46),STONE*(1. if s%2==0 else .92))
		for s in [-1.,1.]:b.rod(o+Vector3(door+s*.9,1.,z+2.4),o+Vector3(door+s*.9,2.1,z+.2),.06,IRON,4)
		b.box(o+Vector3(x-u*.24,.5,z+1.8),Vector3(u*.4,.1,.08),IRON)
		for s in 5:b.box(o+Vector3(x-u*.42+s*u*.09,.4,z+1.8),Vector3(.06,.8,.06),IRON)
		if (i+k)%3==1:tank(b,m+Vector3(0.,h,-1.),1.1)
		else:
			b.box(m+Vector3(u*.2,h+.6,-1.2),Vector3(.9,1.2,.7),col*.86)
			if (i+k)%4==0:c.vents.append([m+Vector3(u*.2,h+1.4,-1.2),.35])
	c.light(o+Vector3(0.,3.,q.size.y*.5),Color(1.,.82,.56))

# Damda ahşap su deposu.
static func tank(b,p:Vector3,s:float):
	for i in 4:b.rod(p+Vector3([-.8,.8,.8,-.8][i],0.,[-.8,-.8,.8,.8][i])*s,p+Vector3([-.7,.7,.7,-.7][i],1.6,[-.7,-.7,.7,.7][i])*s,.1,IRON,4)
	b.rod(p+Vector3.UP*1.6*s,p+Vector3.UP*3.6*s,1.2*s,Color("8a6a48"),10,1.1*s)
	for y in [2.,3.]:b.rod(p+Vector3.UP*y*s,p+Vector3.UP*(y+.1)*s,1.24*s,IRON,10)
	b.rod(p+Vector3.UP*3.6*s,p+Vector3.UP*4.5*s,1.3*s,Color("5e4a3a"),10,.06)

# Apartman: ön yüzünde zikzak yangın merdiveni.
static func block(c,q:Rect2,high:float,k:int):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var w=q.size.x-1.6
	var d=q.size.y-3.4
	var h=high-(4.6 if high>14. else 1.4)
	var col=BRICK[(k+3)%6]
	Kit.block(b,o,Vector3(w,h,d),col,Kit.FLATS if k%2==0 else Kit.BRICK,rng,Basis.IDENTITY,Color("5f5a56"),false)
	b.box(o+Vector3(0.,h+.1,d*.5+.24),Vector3(w+.6,.7,.7),STONE)
	b.box(o+Vector3(0.,3.4,d*.5+.1),Vector3(w+.1,.3,.24),STONE)
	# Dükkân katı.
	for i in 3:
		var x=-w*.33+i*w*.33
		Kit.glow(b,o+Vector3(x,1.5,d*.5+.08),Vector3(w*.27,2.,.1),[Color("ffe0a0"),Color("ffd0a8"),Color("d8f0e0")][(i+k)%3],Basis.IDENTITY,.5)
		var tone=[Color("b8332c"),GREEN,Color("2c4a78"),Color("c88a2e")][(i+k)%4]
		for s in 6:b.box(o+Vector3(x-w*.12+s*w*.048,2.9,d*.5+.7),Vector3(w*.048,.1,1.4),tone if s%2==0 else Color("efe6d4"),Basis(Vector3.RIGHT,.4))
	# Yangın merdiveni.
	var fx=w*.24*(1. if k%2==0 else -1.)
	var floors=int((h-4.)/2.9)
	for f in floors:
		var y=4.4+f*2.9
		var p=o+Vector3(fx,y,d*.5+.75)
		b.box(p,Vector3(3.6,.1,1.2),IRON)
		b.box(p+Vector3(0.,.9,.56),Vector3(3.6,.08,.08),IRON)
		for s in 5:b.box(p+Vector3(-1.7+s*.85,.45,.56),Vector3(.06,.9,.06),IRON)
		if f<floors-1:
			var way=1. if f%2==0 else -1.
			for z in [0.,.4]:b.rod(p+Vector3(-1.4*way,0.,z),p+Vector3(1.4*way,2.9,z),.07,IRON,4)
			for s in 6:b.box(p+Vector3((-1.2+s*.46)*way,.2+s*.47,.2),Vector3(.3,.06,.5),IRON)
	if high>14.:tank(b,o+Vector3(-w*.2,h,-d*.1),1.)
	b.box(o+Vector3(w*.26,h+1.1,-d*.2),Vector3(2.6,2.2,2.4),col*.88)
	if k%3==0:
		# Boyalı duvar ilanı yan yüzde değil, damda.
		for s in [-2.,2.]:b.box(o+Vector3(s,h+1.,d*.3),Vector3(.2,2.,.2),IRON)
		b.box(o+Vector3(0.,h+2.4,d*.3),Vector3(7.4,2.2,.2),Color("20242a"))
		Kit.words(b,["BRICKHAVEN","HOTEL","JAZZ CLUB"][(k/3)%3],o+Vector3(0.,h+2.4,d*.3+.16),1.,Color("ff8a5a"),Basis.IDENTITY,.8)
	c.light(o+Vector3(0.,3.2,d*.5+3.),Color(1.,.8,.52))

# Demir ayaklı yüksek hat; üstünde tren ya da istasyon.
static func viaduct(c,q:Rect2,k:int):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var w=q.size.x-.6
	var y=5.8
	var n=int(w/7.)
	for i in n+1:
		var x=-w*.5+w*i/n
		for z in [-2.6,2.6]:
			b.box(o+Vector3(x,y*.5,z),Vector3(.5,y,.5),GREEN)
			b.box(o+Vector3(x,.3,z),Vector3(1.,.6,1.),STONE*.8)
			for s in [-1.,1.]:
				if absf(x+s*1.2)<w*.5:b.box(o+Vector3(x+s*.7,y-.8,z),Vector3(.2,1.8,.3),GREEN*.9,Basis(Vector3.BACK,s*-.8))
		b.box(o+Vector3(x,y,0.),Vector3(.5,.7,6.),GREEN*.94)
	for z in [-2.9,2.9]:
		b.box(o+Vector3(0.,y+.3,z),Vector3(w,1.,.3),GREEN)
		for i in int(w/1.6):b.box(o+Vector3(-w*.5+.8+i*1.6,y+.3,z+.18),Vector3(.12,.9,.06),GREEN*1.2)
	b.box(o+Vector3(0.,y+.5,0.),Vector3(w,.24,5.8),Color("5a4a3c"))
	for i in int(w/.9):b.box(o+Vector3(-w*.5+.45+i*.9,y+.66,0.),Vector3(.34,.12,3.4),Color("7a6248"))
	for z in [-.9,.9]:b.box(o+Vector3(0.,y+.8,z),Vector3(w,.16,.14),Color("a8b0b4"))
	if k%3!=2:
		var cars=int((w-1.)/10.2)
		for i in cars:train(b,o+Vector3(-(cars-1)*5.1+i*10.2,y+.86,0.),i,k,i==cars-1)
	else:
		# İstasyon: sundurma, bilet kulübesi, merdiven.
		var roof=y+4.
		b.box(o+Vector3(0.,y+.9,1.9),Vector3(w*.7,.5,1.7),Color("8f8a80"))
		b.box(o+Vector3(0.,roof,1.6),Vector3(w*.72,.24,3.),Color("8a3a2e"),Basis(Vector3.RIGHT,.16))
		for i in 5:b.box(o+Vector3(-w*.3+i*w*.15,(roof+y+1.)*.5,2.3),Vector3(.16,roof-y-1.,.16),GREEN)
		b.box(o+Vector3(0.,y+2.,.9),Vector3(5.,2.,1.2),BRICK[0])
		Kit.glow(b,o+Vector3(0.,y+2.2,1.54),Vector3(3.6,1.,.08),Color("ffe0a0"),Basis.IDENTITY,.6)
		b.box(o+Vector3(0.,y+.2,3.12),Vector3(8.,1.1,.12),Color("1f2a38"))
		Kit.words(b,"BRICKHAVEN",o+Vector3(0.,y+.2,3.24),.7,Color("f4efe2"),Basis.IDENTITY,.7)
		for i in 5:c.person(o+Vector3(-w*.26+i*w*.13,y+1.15,2.),Basis.IDENTITY)
		for s in 9:b.box(o+Vector3(w*.5-1.2-s*.7,y-.2-s*.62,4.),Vector3(.7,.14,1.4),STONE*.9)
		b.rod(o+Vector3(w*.5-1.,y+.8,4.7),o+Vector3(w*.5-7.,y-4.4,4.7),.07,IRON,4)
	# Altında park etmiş taksiler.
	for i in int(w/9.):Kit.car(b,o+Vector3(-w*.5+4.6+i*9.,0.,.4),Basis(Vector3.UP,PI*.5+.05*(i%3)),CAB if (i+k)%2==0 else Kit.COATS[rng.randi()%9],rng)
	c.light(o+Vector3(0.,y-1.4,4.),Color(1.,.8,.54))

static func train(b,p:Vector3,i:int,k:int,head:bool):
	var silver=Color("b9c0c2")
	var band=[Color("c8372d"),Color("2f5fa0"),Color("3f8a5a")][k%3]
	for x in [-3.2,3.2]:
		for e in [-.6,.6]:
			for z in [-1.,1.]:b.rod(p+Vector3(x+e,.36,z-.08),p+Vector3(x+e,.36,z+.08),.36,Kit.DARK,8)
	b.box(p+Vector3.UP*.8,Vector3(9.8,.4,2.7),Kit.DARK)
	b.box(p+Vector3.UP*2.1,Vector3(9.8,2.3,2.8),silver)
	for y in [1.2,1.5]:b.box(p+Vector3(0.,y,1.42),Vector3(9.8,.1,.06),silver*.84)
	b.box(p+Vector3(0.,2.9,1.42),Vector3(9.8,.24,.06),band)
	for e in 5:
		var x=-3.9+e*1.95
		if e in [1,3]:
			b.box(p+Vector3(x,2.,1.42),Vector3(1.3,1.9,.06),silver*.9)
			for s in [-.32,.32]:Kit.glow(b,p+Vector3(x+s,2.3,1.46),Vector3(.44,.9,.04),Color("ffe6b0"),Basis.IDENTITY,.5)
		else:Kit.glow(b,p+Vector3(x,2.25,1.44),Vector3(1.5,.9,.06),Color("ffe6b0"),Basis.IDENTITY,.5)
	b.box(p+Vector3.UP*3.36,Vector3(9.6,.24,2.3),silver*.8)
	for e in 3:b.box(p+Vector3(-3.+e*3.,3.56,0.),Vector3(1.4,.2,1.2),silver*.7)
	if head:
		b.box(p+Vector3(4.94,2.4,0.),Vector3(.1,1.,2.2),Color("1f2a33"))
		for z in [-.9,.9]:Kit.glow(b,p+Vector3(4.98,1.3,z),Vector3(.1,.3,.4),Color("fff1cf"),Basis.IDENTITY,.9)

# Tel örgülü basket sahası.
static func court(c,q:Rect2,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var w=q.size.x*.5-1.
	var d=q.size.y*.5-1.
	var col=[Color("4a6a58"),Color("8a4a3a"),Color("3f5a78")][k%3]
	b.box(o+Vector3.UP*.04,Vector3(w*2.,.1,d*2.),col)
	b.box(o+Vector3.UP*.06,Vector3(w*2.-3.,.1,d*2.-2.6),col*1.18)
	b.box(o+Vector3.UP*.12,Vector3(.12,.02,d*2.-2.6),Color("efe6d4"))
	for i in 20:
		var a=TAU*i/20.
		b.box(o+Vector3(cos(a)*1.6,.12,sin(a)*1.6),Vector3(.5,.02,.12),Color("efe6d4"),Basis(Vector3.UP,PI*.5-a))
	for s in [-1.,1.]:
		b.box(o+Vector3(s*(w-3.),.12,0.),Vector3(3.2,.02,3.),Color("d8602e"))
		b.rod(o+Vector3(s*(w-.8),0.,0.),o+Vector3(s*(w-.8),3.,0.),.12,IRON,6)
		b.box(o+Vector3(s*(w-1.4),3.3,0.),Vector3(.1,1.3,2.),Color("efe6d4"))
		b.rod(o+Vector3(s*(w-1.8),2.9,0.),o+Vector3(s*(w-1.8),2.96,0.),.4,Color("e8622e"),9)
	for i in int(w)+1:
		b.box(o+Vector3(-w+i*2.,1.5,-d),Vector3(.1,3.,.1),IRON)
	for y in [.6,1.2,1.8,2.4,3.]:b.box(o+Vector3(0.,y,-d),Vector3(w*2.,.04,.04),IRON*1.4)
	for i in 5:c.person(o+Vector3(-w*.5+i*w*.26,.1,sin(i*2.)*d*.5),Basis(Vector3.UP,i*1.4))
	var g=o+Vector3(1.2,1.8,.4)
	b.rod(g,g+Vector3.UP*.4,.24,Color("e8722e"),8)
	for i in 3:b.box(o+Vector3(-w*.6+i*w*.5,.4,-d+1.),Vector3(2.4,.14,.6),Color("8a6a48"))
	c.light(o+Vector3(0.,4.6,0.),Color(1.,.9,.72))

static func deli(c,q:Rect2,high:float,k:int):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var w=q.size.x-2.
	var d=q.size.y-4.
	var h=high-1.6
	Kit.block(b,o+Vector3(0.,0.,-1.),Vector3(w,h,d),BRICK[k%6],Kit.BRICK,rng)
	var z=d*.5-1.
	Kit.glow(b,o+Vector3(0.,1.4,z+.06),Vector3(w-1.4,1.9,.1),Color("ffe2a8"),Basis.IDENTITY,.6)
	var tone=[Color("2f6b45"),Color("b8332c"),Color("d89a2e")][k%3]
	for s in int(w/.7):b.box(o+Vector3(-w*.5+.4+s*.7,2.7,z+.8),Vector3(.7,.1,1.7),tone if s%2==0 else Color("efe6d4"),Basis(Vector3.RIGHT,.36))
	b.box(o+Vector3(0.,h-.6,z+.12),Vector3(w-1.,1.,.16),Kit.DARK)
	Kit.words(b,["DELI","PIZZA","BAGELS","RECORDS","BARBER"][k%5],o+Vector3(0.,h-.6,z+.26),.7,[Color("ffd66a"),Color("ff8a5a"),Color("8fe0c0")][k%3],Basis.IDENTITY,.85)
	for i in 3:
		b.box(o+Vector3(-w*.3+i*1.5,.5,z+1.6),Vector3(1.3,.8,.8),Color("8a6a48"))
		for e in 6:b.box(o+Vector3(-w*.3+i*1.5-.4+(e%3)*.4,1.,z+1.4+(e/3)*.4),Vector3(.3,.3,.3),[Color("d8382c"),Color("f0a02e"),Color("6fae4a")][i],Basis(Vector3.UP,e))
	c.person(o+Vector3(w*.34,0.,z+1.8),Basis.IDENTITY)
	c.light(o+Vector3(0.,2.4,z+2.6),Color(1.,.84,.56))

# Park yeri: taksiler, çöp konteyneri.
static func lot(c,q:Rect2,k:int):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var n=int((q.size.x-1.)/3.)
	for i in n:
		var x=-(n-1)*1.5+i*3.
		if (i+k)%4==3:
			b.box(o+Vector3(x,.8,0.),Vector3(2.2,1.5,1.6),GREEN)
			b.box(o+Vector3(x,1.66,-.2),Vector3(2.3,.14,1.4),Kit.DARK,Basis(Vector3.RIGHT,-.16))
		else:Kit.car(b,o+Vector3(x,0.,0.),Basis(Vector3.UP,.05*(i%3)),CAB if (i+k)%2==0 else Kit.COATS[rng.randi()%9],rng)
