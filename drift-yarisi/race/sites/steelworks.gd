extends RefCounted
# Çelik fabrikası: yüksek fırınlar, pota ve erimiş çelik olukları, kok fırını bataryası, açık
# haddehane, akkor kütükler, gaz tankları, cüruf tepeleri.
const Kit=preload("res://world/kit.gd")
const L=preload("res://world/land.gd")
const Works=preload("res://race/sites/works.gd")
const STEEL:=Color("5f666e")
const RUST:=[Color("7d4a35"),Color("8c5a3e"),Color("5f4a44")]
const MOLTEN:=[Color("ff6a1f"),Color("ff9a2f"),Color("ffd35a"),Color("ff4a1a")]
const EMBER:=Color(1.5,.72,.3)

static func build(c):
	var rng=c.rng
	var track=c.track
	c.beside([18.,15.],5,2.6,func(q,room,k):
		if room<17.:return false
		furnace(c,q,minf(room,26.),k)
		return true,.3,31)
	c.beside([24.,11.],4,2.6,func(q,room,k):
		if room<7.:return false
		if k%2==0:mill(c,q,minf(room,10.5),k)
		else:ovens(c,q,minf(room,9.))
		return true,.75,25)
	c.beside([15.,10.],7,2.4,func(q,room,k):
		if room<4.4:return false
		if k%3==2 and room>9.:holder(c,q,minf(room,13.))
		else:ladle(c,q,minf(room,9.),k)
		return true,.1)
	c.beside([13.,9.],8,2.4,func(q,room,k):
		if room<3.:return false
		if k%2==0:slabs(c,q,k)
		else:slag(c,q,room)
		return true,.55)
	Works.pipes(c)
	c.pack([[22.,15.],[15.,11.],[9.,8.]],3.,2.,.6,func(q,room):
		if room<4. or track.beyond(q.get_center())>38.:return false
		if room>17. and q.size.x>14. and rng.randf()<.3:
			var o=L.xyz(q.get_center())
			Kit.chimney(c.at(q.get_center()),o,minf(room-1.,24.),1.6,Color("8a6050"))
			c.vents.append([o+Vector3.UP*minf(room-1.,24.),1.])
		elif q.size.x>20. and room>7.:mill(c,q,minf(room,11.),rng.randi()%6)
		elif q.size.x>14. and room>6.:Works.hall(c,q,minf(room-2.4,rng.randf_range(5.,9.)))
		elif rng.randf()<.5:slabs(c,q,rng.randi())
		else:slag(c,q,room)
		return true)
	c.lamps(27.,1.2,7.,Color(1.35,1.04,.7))
	runners(c)
	c.along_road(11.,1.6,func(p,out,i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,.8):return
		var b=c.at(q)
		var t=Basis(Vector3.UP.cross(out),Vector3.UP,out)
		if i%3==0:
			for k in 3:
				b.rod(p+t.x*(k-1)*1.1-out*0.,p+t.x*(k-1)*1.1+Vector3.UP*.9,.5,STEEL*(1.-.1*k),10)
				b.rod(p+t.x*(k-1)*1.1+Vector3.UP*.9,p+t.x*(k-1)*1.1+Vector3.UP*.92,.24,Kit.DARK,8)
		elif i%3==1:
			b.box(p+Vector3.UP*.7,Vector3(2.4,1.4,1.),Color("3f4a50"),t)
			b.box(p+Vector3.UP*1.45,Vector3(2.5,.16,1.1),Color("e0a92e"),t)
			Kit.glow(b,p+Vector3.UP*1.66,Vector3(.24,.26,.24),Color("ffa53a"),t,.9)
		else:return
		c.busy.append([q,1.5]))
	c.sponsors(110.,1.5,true)
	rails(c)

# Yolun yanında uzanan erimiş çelik oluğu; aralıklı köprücükleri ve kıvılcımları var.
static func runners(c):
	var rng=c.rng
	var track=c.track
	var m:float=track.first+20.
	while m<track.last-40.:
		var s=1. if rng.randf()<.5 else -1.
		var had=null
		var n=0
		for k in 9:
			var at=m+k*4.
			var p=track.place(at,s*(track.wall_at(at)+3.))
			if track.on_deck(at,6.) or track.beyond(p)<2.2 or not c.empty(p,1.2):break
			var o=L.xyz(p)
			if had!=null:
				var z=(o-had).normalized()
				var t=Basis(Vector3.UP.cross(z),Vector3.UP,z)
				var b=c.at(p)
				var d=had.distance_to(o)+.12
				for e in [-1.,1.]:b.box((o+had)*.5+t.x*e*.86+Vector3.UP*.3,Vector3(.4,.7,d),Color("5f5650"),t)
				Kit.glow(b,(o+had)*.5+Vector3.UP*.34,Vector3(1.4,.1,d),MOLTEN[(k%2)*3],t,1.)
				Kit.glow(b,(o+had)*.5+Vector3.UP*.4+t.x*.2*sin(k*2.),Vector3(.6,.08,d*.8),MOLTEN[1],t,1.)
				Kit.glow(b,(o+had)*.5+Vector3.UP*.45+t.x*.2*sin(k*2.),Vector3(.24,.06,d*.5),MOLTEN[2],t,1.)
				if k%4==2:b.box(o+Vector3.UP*.7,Vector3(2.6,.12,1.2),STEEL,t)
				if k%4==0:c.light(o+Vector3.UP*1.6,Color(1.3,.6,.25))
				c.busy.append([p,1.6])
				n+=1
			had=o
		m+=40. if n>2 else 14.

# Yüksek fırın: karnı şişkin gövde, kuşaklar, eğik yükleyici, sıcak hava kuleleri, dibinde oluk.
static func furnace(c,q:Rect2,high:float,k:int):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())+Vector3(1.4,0.,-1.6)
	b.box(o+Vector3.UP*1.2,Vector3(10.,2.6,8.),Color("57504c"))
	var h=high-1.4
	var rings=[[2.4,2.6],[4.6,3.3],[h*.42,3.2],[h*.62,2.3],[h*.74,1.7],[h*.8,1.7]]
	for i in 5:b.rod(o+Vector3.UP*rings[i][0],o+Vector3.UP*rings[i+1][0],rings[i][1],RUST[(i+k)%3]*(1. if i%2==0 else .92),12,rings[i+1][1],false)
	for i in 6:b.rod(o+Vector3.UP*(rings[i][0]-.12),o+Vector3.UP*(rings[i][0]+.16),rings[i][1]+.24,STEEL,12)
	# Bakır üfleçler ve halka boru.
	for i in 9:
		var a=TAU*i/9.
		var d=Vector3(cos(a),0.,sin(a))
		b.rod(o+d*4.2+Vector3.UP*4.2,o+d*2.9+Vector3.UP*3.,.18,Color("a8683f"),5)
		b.rod(o+d*4.2+Vector3.UP*4.2,o+Vector3(cos(a+TAU/9.),0.,sin(a+TAU/9.))*4.2+Vector3.UP*4.2,.42,STEEL*.86,6)
		if sin(a)>-.2:Kit.glow(b,o+d*2.75+Vector3.UP*2.9,Vector3(.44,.44,.44),MOLTEN[2],Basis(Vector3.UP,-a),.9)
	# Tepede dört boru ve tahliye.
	for s in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
		b.rod(o+Vector3(s.x*1.2,h*.78,s.y*1.2),o+Vector3(s.x*.7,h*.95,s.y*.7),.34,STEEL,6)
	b.rod(o+Vector3.UP*h*.92,o+Vector3.UP*h,1.,STEEL*1.1,9)
	b.rod(o+Vector3(0.,h*.96,0.),o+Vector3(-6.6,h*.6,-1.4),.6,STEEL*.92,8)
	Kit.glow(b,o+Vector3.UP*(h+.4),Vector3(.9,1.,.9),MOLTEN[1],Basis(Vector3.UP,.6),.9)
	c.vents.append([o+Vector3.UP*(h+1.),1.1])
	# Sahanlıklar ve lambalar.
	for y in [h*.42,h*.62]:
		b.rod(o+Vector3.UP*y,o+Vector3.UP*(y+.14),3.7,STEEL*.9,12)
		for i in 10:
			var a=TAU*i/10.
			b.rod(o+Vector3(cos(a)*3.6,y,sin(a)*3.6),o+Vector3(cos(a)*3.6,y+1.,sin(a)*3.6),.04,Color("e0a92e"),3)
			if i%3==0:Kit.glow(b,o+Vector3(cos(a)*3.7,y+.6,sin(a)*3.7),Vector3(.3,.24,.3),Color("ffe0a0"),Basis.IDENTITY,.8)
	# Sıcak hava sobaları.
	for i in 3:
		var p=o+Vector3(-7.4,0.,-2.8+i*2.9)
		var t=h*.56
		b.rod(p,p+Vector3.UP*t,1.25,STEEL*(1.04-.05*i),11)
		b.rod(p+Vector3.UP*t,p+Vector3.UP*(t+.9),1.25,STEEL*1.1,11,.3)
		for y in range(2,int(t),3):b.rod(p+Vector3.UP*y,p+Vector3.UP*(y+.16),1.32,STEEL*.8,11,-1.,false)
	b.rod(o+Vector3(-7.4,4.,-2.8),o+Vector3(-7.4,4.,3.),.4,Color("a8683f"),7)
	# Eğik yükleyici köprü.
	Kit.lattice(b,o+Vector3(6.4,.6,-3.),o+Vector3(1.2,h*.86,-.8),1.1,Color("a5443a"))
	# Akış: oluk, kıvılcım, pota.
	var had=null
	for i in 6:
		var p=o+Vector3(1.4+.5*i,2.3-.36*i,4.2+.5*i)
		if had!=null:
			var z=(p-had).normalized()
			var t=Basis(Vector3.UP.cross(z).normalized(),z.cross(Vector3.UP.cross(z).normalized()),z).orthonormalized()
			b.box((p+had)*.5-Vector3.UP*.24,Vector3(1.5,.4,had.distance_to(p)+.1),Color("4a4340"),t)
			Kit.glow(b,(p+had)*.5,Vector3(.9,.2,had.distance_to(p)+.1),MOLTEN[i%3],t,1.)
		had=p
	for i in 9:Kit.glow(b,o+Vector3(1.4+rng.randf_range(-1.4,2.6),rng.randf_range(2.2,4.6),4.2+rng.randf_range(-.4,2.)),Vector3.ONE*rng.randf_range(.1,.22),MOLTEN[i%4],Basis(Vector3.UP,i),1.)
	c.light(o+Vector3(1.8,3.6,7.4),EMBER)

# Vinçteki pota erimiş çelik döker.
static func ladle(c,q:Rect2,high:float,k:int):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	for s in [-1.,1.]:
		Kit.lattice(b,o+Vector3(s*6.4,0.,-1.4),o+Vector3(s*6.4,high-.8,-1.4),.9,Color("d8942c"))
	b.box(o+Vector3(0.,high-.6,-1.4),Vector3(14.,.9,1.2),Color("d8942c"))
	Kit.words(b,"60 T",o+Vector3(3.6,high-.6,-.76),.6,Kit.DARK)
	var tip=Basis(Vector3.BACK,.5 if k%2==0 else -.5)
	var s=1. if k%2==0 else -1.
	var p=o+Vector3(-1.2*s,high*.42,-1.2)
	for e in [-1.,1.]:b.rod(p+Vector3(0.,.8,e*1.3),o+Vector3(-1.2*s,high-.9,-1.4),.09,Kit.DARK,4)
	b.rod(p-tip.y*1.3,p+tip.y*1.3,1.15,Color("4a4340"),11,1.4)
	b.rod(p+tip.y*.5,p+tip.y*.8,1.42,STEEL,11)
	Kit.glow(b,p+tip.y*1.28,Vector3(1.9,.12,1.9),MOLTEN[2],tip,1.)
	# Akan çelik ve kalıp.
	var lip=p+tip*Vector3(-s*1.3,1.25,0.)
	var fall=lip+Vector3(-s*.5,-(lip.y-o.y)+1.,0.)
	for i in 5:Kit.glow(b,lip.lerp(fall,(i+.5)/5.)+Vector3(-s*.24*sin(i*.7),0.,0.),Vector3(.44,(lip.y-fall.y)/5.+.1,.44),MOLTEN[i%3],Basis.IDENTITY,1.)
	b.box(Vector3(fall.x,o.y+.5,fall.z),Vector3(3.,1.,3.),Color("4a4340"))
	Kit.glow(b,Vector3(fall.x,o.y+1.02,fall.z),Vector3(2.4,.08,2.4),MOLTEN[1],Basis.IDENTITY,1.)
	for i in 10:Kit.glow(b,fall+Vector3(rng.randf_range(-1.6,1.6),rng.randf_range(.2,2.2),rng.randf_range(-1.2,1.6)),Vector3.ONE*rng.randf_range(.1,.2),MOLTEN[i%4],Basis(Vector3.UP,i),1.)
	for i in 3:
		var m=o+Vector3(2.+i*1.9*s,.4,2.6)
		b.box(m,Vector3(1.5,.8,2.),Color("4a4340"))
		Kit.glow(b,m+Vector3.UP*.42,Vector3(1.1,.06,1.6),MOLTEN[(i+k)%4],Basis.IDENTITY,1.)
	c.light(o+Vector3(0.,3.,4.),EMBER)

# Kok fırınları: sıra sıra dar kapı, aralıklardan ateş; damında yükleme arabası.
static func ovens(c,q:Rect2,high:float):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var w=q.size.x-2.
	var h=minf(high-2.4,6.)
	b.box(o+Vector3(0.,h*.5,-1.),Vector3(w,h,6.),Color("6b4a40"))
	var n=int(w/1.3)
	for i in n:
		var x=-w*.5+w*(i+.5)/n
		b.box(o+Vector3(x,h*.48,2.06),Vector3(w/n-.3,h*.8,.16),Color("4a4442") if i%4!=1 else Color("7a4a38"))
		if i%4==1:Kit.glow(b,o+Vector3(x,h*.48,2.18),Vector3(w/n-.44,h*.74,.06),MOLTEN[0],Basis.IDENTITY,1.)
		else:Kit.glow(b,o+Vector3(x+w/n*.42,h*.48,2.14),Vector3(.09,h*.76,.05),MOLTEN[1],Basis.IDENTITY,1.)
		b.rod(o+Vector3(x,h,-2.6),o+Vector3(x,h+1.,-2.6),.2,STEEL,5)
	b.box(o+Vector3(0.,h+.1,-1.),Vector3(w+.4,.3,6.4),Color("57504c"))
	b.rod(o+Vector3(-w*.5,h+1.1,-2.6),o+Vector3(w*.5,h+1.1,-2.6),.34,STEEL*.9,7)
	b.box(o+Vector3(w*.16,h+1.3,-.4),Vector3(3.2,2.,3.),Color("d8942c"))
	b.box(o+Vector3(w*.16,h+1.6,1.14),Vector3(2.4,.8,.08),Color("2c343c"))
	# Söndürme vagonunda akkor kok.
	b.box(o+Vector3(-w*.2,.9,3.8),Vector3(7.,1.2,1.7),STEEL*.8)
	Kit.glow(b,o+Vector3(-w*.2,1.56,3.8),Vector3(6.4,.24,1.3),MOLTEN[0],Basis.IDENTITY,1.)
	c.vents.append([o+Vector3(-w*.2,2.,3.8),.8])
	c.light(o+Vector3(0.,2.6,6.),EMBER)

# Yanı açık haddehane: içinde akkor levha, merdaneler.
static func mill(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var w=q.size.x-1.6
	var d=q.size.y-1.6
	var h=high-2.2
	b.box(o+Vector3(0.,h*.5,-d*.5+.2),Vector3(w,h,.4),RUST[k%3])
	b.box(o+Vector3(0.,.1,0.),Vector3(w,.24,d),Color("57504c"))
	var n=6
	for i in n:
		var x=-w*.5+.4+(w-.8)*i/(n-1.)
		for z in [-1.,1.]:b.box(o+Vector3(x,h*.5,z*(d*.5-.3)),Vector3(.44,h,.44),STEEL)
		if i<n-1:
			b.rod(o+Vector3(x,h-.2,d*.5-.3),o+Vector3(x+(w-.8)/(n-1.),h-1.3,d*.5-.3),.07,STEEL,4)
			b.rod(o+Vector3(x,h-1.3,d*.5-.3),o+Vector3(x+(w-.8)/(n-1.),h-.2,d*.5-.3),.07,STEEL,4)
	for i in 4:
		var z0=-d*.5-.3+(d+.6)*i/4.
		b.quad(o+Vector3(-w*.5-.3,h+1.9,z0+.2),o+Vector3(w*.5+.3,h+1.9,z0+.2),o+Vector3(w*.5+.3,h,z0+(d+.6)/4.),o+Vector3(-w*.5-.3,h,z0+(d+.6)/4.),Color("6b7076")*(1. if i%2==0 else .92))
		b.quad(o+Vector3(-w*.5-.3,h,z0),o+Vector3(w*.5+.3,h,z0),o+Vector3(w*.5+.3,h+1.9,z0+.2),o+Vector3(-w*.5-.3,h+1.9,z0+.2),Color("4a5058"))
		for e in 5:Kit.glow(b,o+Vector3(-w*.4+w*.2*e,h+1.,z0-.02),Vector3(w*.16,1.1,.06),MOLTEN[1] if (e+i+k)%3==0 else Color("ffc673"),Basis.IDENTITY,.7)
	# Merdaneler ve uzun akkor şerit.
	for i in 12:b.rod(o+Vector3(-w*.44+w*.08*i,.8,.6),o+Vector3(-w*.44+w*.08*i,.8,2.8),.26,STEEL*1.1,7)
	Kit.glow(b,o+Vector3(-w*.06,1.2,1.7),Vector3(w*.72,.22,1.5),MOLTEN[1],Basis.IDENTITY,1.)
	Kit.glow(b,o+Vector3(w*.3,1.22,1.7),Vector3(w*.16,.24,1.3),MOLTEN[2],Basis.IDENTITY,1.)
	b.box(o+Vector3(-w*.1,2.,1.7),Vector3(2.4,3.6,3.4),Color("3f6a7a"))
	b.box(o+Vector3(-w*.1,3.4,3.44),Vector3(1.8,.6,.08),Color("e0a92e"))
	Kit.words(b,"%02d"%(k*3+4),o+Vector3(w*.4,h-1.,d*.5),1.1,Color("ded9cd"))
	c.light(o+Vector3(0.,2.6,d*.5+3.),EMBER)

# Soğumakta olan kütük ve levha istifleri, rulolar.
static func slabs(c,q:Rect2,k:int):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var n=int(q.size.x/3.2)
	for i in n:
		var x=-q.size.x*.5+q.size.x*(i+.5)/n
		var hot=(i+k)%3
		if (i+k)%4==3:
			for j in 3:
				var p=o+Vector3(x-.7+(j%2)*1.4,.7+1.2*int(j/2.),-.6+.0)
				b.rod(p-Vector3(0.,0.,1.),p+Vector3(0.,0.,1.),.7,STEEL*1.25*(1.-.06*j),11)
				b.rod(p+Vector3(0.,0.,1.),p+Vector3(0.,0.,1.03),.28,Kit.DARK,8)
			continue
		for j in 3+rng.randi()%3:
			var p=o+Vector3(x,.26+.44*j,rng.randf_range(-.2,.2))
			if hot==0:Kit.glow(b,p,Vector3(2.4,.36,5.),MOLTEN[3 if j<2 else 0]*(1.-.12*absf(j-1.)),Basis.IDENTITY,1.)
			else:b.box(p,Vector3(2.4,.36,5.),[RUST[1],STEEL][hot-1]*rng.randf_range(.9,1.1))
	if k%3!=1:c.light(o+Vector3(0.,2.,2.),EMBER*.8)

# Cüruf tepesi; bir yanından taze cüruf akar.
static func slag(c,q:Rect2,room:float):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center(),-.2)
	var high=minf(room,3.6)
	for k in 4:
		var p=o+Vector3((k-1.5)*q.size.x*.2,0.,rng.randf_range(-1.,1.))
		b.rod(p,p+Vector3.UP*high*rng.randf_range(.6,1.),q.size.x*.24,[Color("4a4340"),Color("5c5048"),Color("3f3b3c")][k%3],10,.4)
	var had=o+Vector3(-.6,high*.8,.6)
	for i in 5:
		var p=had+Vector3(rng.randf_range(-.4,.5),-high*.17,.62)
		Kit.glow(b,(p+had)*.5+Vector3.UP*.1,Vector3(.6,.2,.9),MOLTEN[i%2*3],Basis(Vector3.RIGHT,.5),1.)
		had=p
	for i in 9:b.box(o+Vector3(rng.randf_range(-.46,.46)*q.size.x,.5,rng.randf_range(.2,.46)*q.size.y),Vector3(.8,.6,.7)*rng.randf_range(.5,1.2),Color("4a4340")*rng.randf_range(.8,1.3),Basis(Vector3(.2,1.,.3).normalized(),rng.randf()*3.))

# Körüklü gaz deposu.
static func holder(c,q:Rect2,high:float):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var r=4.4
	b.rod(o,o+Vector3.UP*high*.62,r,Color("4f7a72"),16)
	b.rod(o+Vector3.UP*high*.62,o+Vector3.UP*(high*.62+.8),r,Color("5f8a80"),16,r*.4)
	for i in 8:
		var a=TAU*i/8.
		var p=o+Vector3(cos(a),0.,sin(a))*(r+.5)
		b.rod(p,p+Vector3.UP*(high-.4),.14,Color("a5443a"),5)
		var e=o+Vector3(cos(a+TAU/8.),0.,sin(a+TAU/8.))*(r+.5)
		for y in [.36,.66,.97]:b.rod(p+Vector3.UP*high*y,e+Vector3.UP*high*y,.08,Color("a5443a"),4)
	Kit.words(b,"GAS 2",o+Vector3(0.,high*.36,r+.1),1.2,Color("ded9cd"))

# Fabrika içi demiryolu parçaları, üstünde pota vagonları.
static func rails(c):
	var rng=c.rng
	var n=[0]
	c.pack([[26.,4.4]],2.4,1.,.4,func(q,_room):
		if n[0]>=7 or c.track.beyond(q.get_center())>16.:return false
		var b=c.at(q.get_center())
		var o=L.xyz(q.get_center())
		for i in 26:b.box(o+Vector3(-12.6+i,.08,0.),Vector3(.4,.14,2.6),Color("4a3c34"))
		for z in [-.8,.8]:b.box(o+Vector3(0.,.22,z),Vector3(26.,.16,.12),Color("a08c80"))
		for k in 2:
			var p=o+Vector3(-6.6+k*9.+rng.randf()*2.,0.,0.)
			for x in [-2.2,2.2]:
				for z in [-.8,.8]:b.rod(p+Vector3(x,.6,z-.1),p+Vector3(x,.6,z+.1),.42,Kit.DARK,8)
			b.box(p+Vector3.UP*.9,Vector3(6.4,.3,1.8),STEEL*.8)
			if (n[0]+k)%2==0:
				b.rod(p+Vector3(-2.8,1.9,0.),p+Vector3(0.,1.9,0.),.5,Color("57504c"),9,1.15)
				b.rod(p+Vector3(0.,1.9,0.),p+Vector3(2.8,1.9,0.),1.15,Color("57504c"),9,.5)
				Kit.glow(b,p+Vector3(0.,3.,0.),Vector3(1.,.16,.8),MOLTEN[1],Basis.IDENTITY,1.)
			else:
				b.box(p+Vector3.UP*1.8,Vector3(6.,1.6,1.8),RUST[k])
				for j in 6:b.box(p+Vector3(-2.4+j,2.7,0.),Vector3(.9,.5,1.4)*rng.randf_range(.7,1.1),Color("4a4340"),Basis(Vector3.UP,j))
		n[0]+=1
		return true,99.,false)
