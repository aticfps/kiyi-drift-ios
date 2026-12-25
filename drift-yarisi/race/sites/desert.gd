extends RefCounted
# Çöl: katmanlı kızıl tepeler, kaktüsler, yol üstü moteli, su kulesi, telgraf direkleri.
const Kit=preload("res://world/kit.gd")
const L=preload("res://world/land.gd")
const Flora=preload("res://world/flora.gd")
const BEDS:=[Color("8f4630"),Color("b8693f"),Color("d08a58"),Color("a3563a"),Color("c97c4c"),Color("e0a673")]

static func build(c):
	var rng=c.rng
	var track=c.track
	if c.data.get("canyon",false):canyon(c)
	else:motel(c)
	c.pack([[30.,22.],[22.,16.],[15.,12.]],5.,4.,.5,func(q,room):
		if room<4. or rng.randf()<.3:return false
		mesa(c,q,minf(room,rng.randf_range(6.,15.)))
		return true)
	var seen=[0,0,0]
	c.pack([[8.,7.]],3.,16.,.3,func(q,room):
		var p=q.get_center()
		var o=L.xyz(p)
		var b=c.at(p)
		var kind=seen[0]%5
		if room<[9.,7.,1.6,4.,1.6][kind]:return false
		seen[0]+=1
		if kind==0:pump(c,o)
		elif kind==1:
			# Tahta su kulesi.
			for x in [-1.,1.]:
				for z in [-1.,1.]:b.rod(o+Vector3(x*1.7,-.3,z*1.7),o+Vector3(x*1.2,3.6,z*1.2),.13,Color("6a4a34"),5)
			b.rod(o+Vector3.UP*3.6,o+Vector3.UP*6.,1.8,Color("8a6243"),10)
			for h in [3.9,4.7,5.5]:b.rod(o+Vector3.UP*h,o+Vector3.UP*(h+.12),1.84,Color("4f4a48"),10,-1.,false)
			b.rod(o+Vector3.UP*6.,o+Vector3.UP*7.,2.,Color("6a4a34"),10,.1)
		elif kind==2:
			# Paslı hurda, tekerlekleri yok.
			Kit.car(b,o-Vector3.UP*.32,Basis(Vector3.UP,rng.randf()*TAU),Color("8a4f36"),rng)
		elif kind==3:Kit.hut(b,o,Basis(Vector3.UP,rng.randf_range(-.2,.2)),Vector3(5.6,2.5,4.4),Color("a5815c"),Color("7a6a5c"),rng)
		else:bones(b,o,rng)
		return true)
	# Kaktüsler ve kuru ağaçlar.
	var molds=[]
	for look in 4:molds.append([c.mesh_of(func(b,d):cactus(b,d,look),look+7),[],true])
	for look in 2:molds.append([c.mesh_of(func(b,d):Flora.shape(b,d,Flora.GROWN,Flora.DEAD,Flora.USUAL),look+77),[],true])
	for look in 3:molds.append([c.mesh_of(func(b,d):Flora.rock(b,d,Vector3.ZERO,1.,.7,3),look+55),[],true])
	for i in 1500:
		var p=track.box.position+Vector2(rng.randf_range(-46.,track.box.size.x+46.),rng.randf_range(-46.,track.box.size.y+46.))
		if sin(p.x*.07+1.)*sin(p.y*.083)<rng.randf_range(-1.,.5):continue
		var pick=rng.randi()%12
		var kind=pick if pick<4 else (4+pick%2 if pick<6 else 6+pick%3)
		var k=rng.randf_range(.75,1.25) if kind<4 else (rng.randf_range(.36,.55) if kind<6 else rng.randf_range(.4,2.1))
		if not c.empty(p,.9) or not c.clear_of(p,3.4*k if kind<6 else k) or kind>5 and track.beyond(p)<k+1.:continue
		molds[kind][1].append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU)*Basis.from_scale(Vector3.ONE*k),L.xyz(p,-.08)))
		c.busy.append([p,.7])
	c.plant(molds)
	poles(c)
	c.sponsors(120.,1.7,false,1.6,1.1)

# Kanyon: doğal kemerler, dengede duran kayalar, eski maden.
static func canyon(c):
	var rng=c.rng
	var track=c.track
	var n=[0,0]
	c.pack([[17.,8.]],3.,3.,.4,func(q,room):
		if n[0]>=9:return null
		if room<7. or not c.share("arch",q.get_center(),9,60.):return false
		n[0]+=1
		arch(c.at(q.get_center()),L.xyz(q.get_center(),-.6),rng,minf(room,11.))
		return true,20.)
	c.pack([[14.,11.]],3.2,3.,.5,func(q,room):
		if n[1]>=5:return null
		if room<8. or not c.share("mine",q.get_center(),5,100.):return false
		n[1]+=1
		mine(c,q)
		return true,18.)
	c.pack([[6.,6.],[4.,4.]],2.6,5.,.35,func(q,room):
		if room<4. or not c.apart("pillar",q.get_center(),17.):return false
		pillar(c.at(q.get_center()),L.xyz(q.get_center(),-.5),rng,q.size.x*.32,minf(room,rng.randf_range(5.,11.)))
		return true,26.)

static func pillar(b,o:Vector3,rng,r:float,high:float):
	var had=b.tag
	b.tag=Vector2(3.,.3)
	var n=maxi(4,int(high/1.3))
	var w=r
	for k in n:
		var t=(k+1.)/n
		var next=r*(lerpf(1.,.5,minf(1.,t*1.3)) if k<n-2 else [1.15,.7][k-n+2])*rng.randf_range(.9,1.08)
		b.rod(o+Vector3.UP*high*k/n,o+Vector3.UP*high*(k+1)/n,w,BEDS[(k+int(absf(o.x)))%6],9,next,k==n-1)
		w=next
	b.tag=had

static func arch(b,o:Vector3,rng,high:float):
	var had=b.tag
	b.tag=Vector2(3.,.3)
	var n=9
	var last=null
	for k in n+1:
		var a=PI*k/n
		var p=o+Vector3(-cos(a)*6.2,sin(a)*high*.8,sin(a*2.)*.5)
		var r=lerpf(2.3,1.25,sin(a))*rng.randf_range(.92,1.1)
		if last!=null:b.rod(last[0],p,last[1],BEDS[(k+2)%6],8,r)
		last=[p,r]
	b.tag=had

# Maden: kuyu başı iskelesi, vagonlar, cevher yığını.
static func mine(c,q:Rect2):
	var rng=c.rng
	var o=c.pad(q)
	var b=c.at(q.get_center())
	b.box(o-Vector3.UP*.9,Vector3(14.,2.,11.),Color("9a6a4a"))
	o+=Vector3.UP*.1
	var wood=Color("6a4a34")
	for x in [-1.,1.]:
		for z in [-1.,1.]:b.rod(o+Vector3(-3.+x*1.9,0.,-2.+z*1.9),o+Vector3(-3.+x*.8,6.6,-2.+z*.8),.17,wood,6)
	for h in [2.2,4.4]:
		for s in [-1.,1.]:
			b.rod(o+Vector3(-4.6,h,-2.+s*1.4),o+Vector3(-1.4,h,-2.+s*1.4),.1,wood,5)
			b.rod(o+Vector3(-3.+s*1.4,h,-3.6),o+Vector3(-3.+s*1.4,h,-.4),.1,wood,5)
	b.rod(o+Vector3(-3.,6.8,-2.2),o+Vector3(-3.,6.8,-1.8),1.1,Color("59626b"),12)
	b.rod(o+Vector3(-3.,6.8,-1.),o+Vector3(1.4,1.2,-1.),.05,Color("23262b"),4)
	Kit.hut(b,o+Vector3(3.4,0.,-2.4),Basis.IDENTITY,Vector3(5.2,2.6,4.2),Color("8a6243"),Color("7a6a5c"),rng)
	for x in 13:b.box(o+Vector3(-6.4+x*1.05,.06,2.6),Vector3(.24,.1,1.7),wood)
	for s in [-.5,.5]:b.box(o+Vector3(0.,.16,2.6+s),Vector3(13.4,.1,.09),Color("8f8578"))
	for k in 3:
		var w=o+Vector3(-4.+k*2.6,.8,2.6)
		b.box(w,Vector3(1.8,.9,1.3),Color("7d4a36"))
		b.box(w+Vector3.UP*.5,Vector3(1.5,.3,1.),BEDS[k])
		for e in [-.5,.5]:b.rod(w+Vector3(e,-.5,-.6),w+Vector3(e,-.5,.6),.26,Color("2b2a2c"),7)
	b.rod(o+Vector3(5.2,-.1,3.4),o+Vector3(5.2,1.6,3.4),1.7,BEDS[0],9,.2)
	c.light(o+Vector3(2.,2.8,1.))

# Yamaçları kat kat, damı düz tepe.
static func mesa(c,q:Rect2,high:float):
	var rng=c.rng
	var p=q.get_center()
	var b=c.at(p)
	var o=L.xyz(p,-1.2)
	var n=14
	var r=[]
	for i in n:r.append(rng.randf_range(.82,1.))
	var beds=maxi(3,roundi(high/1.7))
	var had=b.tag
	b.tag=Vector2(3.,.3)
	var ring=func(t:float,i:int)->Vector3:
		var a=TAU*i/n
		var in_=1.-.42*pow(t,.7)-.05*float(int(t*beds)%2)
		return o+Vector3(cos(a)*q.size.x*.5*r[i%n]*in_,t*(high+1.2),sin(a)*q.size.y*.5*r[i%n]*in_)
	for j in beds:
		var col=BEDS[(j+int(absf(p.x)))%BEDS.size()]
		for i in n:b.quad(ring.call(j/float(beds),i),ring.call((j+1)/float(beds),i),ring.call((j+1)/float(beds),i+1),ring.call(j/float(beds),i+1),col*(1.+.05*(i%2)))
	var top=o+Vector3.UP*(high+1.2)
	for i in n:b.tri(ring.call(1.,i),ring.call(1.,i+1),top,Color("d39a68"))
	b.tag=had

static func cactus(b,rng,look:int):
	var g=Color("5f7a45").lerp(Color("6f8a55"),rng.randf())
	var tall=[3.4,2.6,1.,4.][look]
	if look==2:
		# Fıçı kaktüsler.
		for i in 3:
			var a=Vector2.from_angle(i*2.1)*.5*i
			b.rod(Vector3(a.x,0.,a.y),Vector3(a.x,.8-.15*i,a.y),.42-.06*i,g,8,.3)
			b.rod(Vector3(a.x,.8-.15*i,a.y),Vector3(a.x,.9-.15*i,a.y),.16,Color("d9577a"),6)
		return
	b.rod(Vector3.ZERO,Vector3.UP*tall,.3,g,8,.24)
	b.rod(Vector3.UP*tall,Vector3.UP*(tall+.24),.24,g*1.06,8,.06)
	for i in ([2,1,0,3][look]):
		var a=i*2.3+look
		var d=Vector3(cos(a),0.,sin(a))
		var y=tall*(.36+.14*i)
		b.rod(Vector3.UP*y,Vector3.UP*(y+.1)+d*.85,.19,g*.95,7)
		b.rod(Vector3.UP*(y+.02)+d*.85,Vector3.UP*(y+1.15)+d*.9,.2,g,7,.15)
	# Dikenlerin açık çizgileri.
	for i in 4:
		var d=Vector3(cos(i*PI*.5+.4),0.,sin(i*PI*.5+.4))*.3
		b.box(d+Vector3.UP*tall*.5,Vector3(.05,tall*.92,.05),g*1.3)

static func bones(b,o:Vector3,rng):
	var bone=Color("e8dcc4")
	for i in 7:
		for s in [-1.,1.]:
			var k=1.-absf(i-3)*.12
			b.rod(o+Vector3(i*.5-1.5,1.*k,0.),o+Vector3(i*.5-1.5,.75*k,s*.65*k),.07,bone,5)
			b.rod(o+Vector3(i*.5-1.5,.75*k,s*.65*k),o+Vector3(i*.5-1.5,-.1,s*.75*k),.06,bone,5)
	b.rod(o+Vector3(-2.,1.,0.),o+Vector3(2.,1.,0.),.11,bone,6)
	b.box(o+Vector3(2.5,.4,.2),Vector3(1.,.5,.55),bone,Basis(Vector3.UP,.3))
	for s in [-1.,1.]:b.rod(o+Vector3(2.5,.6,.2+s*.25),o+Vector3(2.2,1.2,.2+s*1.),.08,bone*.95,5,.02)

# Rüzgârla dönen kuyu tulumbası.
static func pump(c,o:Vector3):
	var b=c.at(Vector2(o.x,o.z))
	Kit.lattice(b,o-Vector3.UP*.3,o+Vector3.UP*7.6,1.3,Color("8f8578"))
	b.rod(o+Vector3(2.6,-.1,0.),o+Vector3(2.6,.7,0.),1.3,Color("8a9298"),10)
	b.rod(o+Vector3(2.6,.62,0.),o+Vector3(2.6,.66,0.),1.15,Color("5f9aa8"),10)
	b.box(o+Vector3(0.,7.8,-1.2),Vector3(.08,1.,1.4),Color("c8573a"))
	var hub=Node3D.new()
	hub.position=o+Vector3(0.,7.8,.7)
	c.add_child(hub)
	var w=c.batch()
	for i in 12:
		var t=Basis(Vector3.BACK,TAU*i/12.)
		w.box(t*Vector3(0.,1.,0.),Vector3(.36,1.5,.05),Color("c9c2b2") if i%2==0 else Color("a89f90"),t*Basis(Vector3.UP,.4))
	w.put(hub,c.objects)
	c.spinners.append([hub,2.2])

static func poles(c):
	var last=null
	var track=c.track
	var m=12.
	while m<track.last:
		var t=c.spot(m,track.wall_at(m)+3.6)
		m+=26.
		var p=Vector2(t.origin.x,t.origin.z)
		if track.beyond(p)<2.6 or not c.empty(p,.5) or not c.clear_of(p,1.):
			last=null
			continue
		var b=c.at(p)
		var o=t.origin
		var x=t.basis.z
		b.rod(o-Vector3.UP*.3,o+Vector3.UP*7.,.13,Color("6a4a34"),6,.1)
		b.box(o+Vector3.UP*6.4,Vector3(.14,.14,2.2),Color("6a4a34"),t.basis)
		if last!=null:
			for s in [0.]:
				var from=last[0]+Vector3.UP*6.55+last[1]*s
				var to=o+Vector3.UP*6.55+x*s
				for k in 4:b.rod(from.lerp(to,k/4.)-Vector3.UP*sin(PI*k/4.)*.9,from.lerp(to,(k+1)/4.)-Vector3.UP*sin(PI*(k+1)/4.)*.9,.065,Color("2b2422"),3,-1.,false)
		last=[o,x]
		c.busy.append([p,.5])

# Başlangıcın yanındaki benzinlik ve motel.
static func motel(c):
	var rng=c.rng
	var done=[false]
	c.pack([[34.,15.]],4.5,3.,1.,func(q,room):
		if done[0] or room<6. or c.track.beyond(q.get_center())>19.:return false
		done[0]=true
		var p=q.get_center()
		var o=c.pad(q)
		var b=c.at(p)
		b.box(o-Vector3.UP*.9,Vector3(34.,2.,15.),Color("8f7f70"))
		o+=Vector3.UP*.1
		# Uzun alçak motel, kapıları güneye.
		var h=o+Vector3(-7.,0.,-4.2)
		Kit.block(b,h,Vector3(19.,3.1,5.4),Color("dba878"),Kit.BRICK,rng,Basis.IDENTITY,Color("a86a4e"),true)
		b.box(h+Vector3(0.,2.9,3.6),Vector3(19.4,.16,2.),Color("2f8f8a"))
		for i in 6:
			var d=h+Vector3(-8.+i*3.2,0.,2.75)
			b.box(d+Vector3.UP*1.05,Vector3(.95,2.1,.1),Color("2f6f7a"))
			Kit.glow(b,d+Vector3(1.4,1.4,.03),Vector3(1.1,.9,.08),Color("ffcf80"),Basis.IDENTITY,.3)
			if i%2==0:Kit.car(b,d+Vector3(0.,0.,4.4),Basis(Vector3.UP,PI*.5),Kit.COATS[rng.randi()%Kit.COATS.size()],rng)
		# Benzinlik gölgeliği.
		var g=o+Vector3(10.5,0.,1.)
		for x in [-1.,1.]:b.rod(g+Vector3(x*3.6,0.,0.),g+Vector3(x*3.6,4.2,0.),.16,Color("e8e0cc"),6)
		b.box(g+Vector3.UP*4.4,Vector3(10.6,.5,7.4),Color("e8e0cc"))
		b.box(g+Vector3.UP*4.4,Vector3(10.8,.26,7.6),Color("d9542f"))
		for x in [-1.,1.]:
			b.box(g+Vector3(x*1.6,.8,0.),Vector3(.7,1.6,.6),Color("d9542f"))
			Kit.glow(b,g+Vector3(x*1.6,1.3,.33),Vector3(.5,.4,.04),Color("eafcff"),Basis.IDENTITY,.8)
		Kit.glow(b,g+Vector3(0.,4.1,0.),Vector3(8.,.08,.5),Color("fff0c8"),Basis.IDENTITY,.6)
		c.light(g+Vector3(0.,3.6,2.4))
		c.light(h+Vector3(0.,2.6,4.6))
		# Tabela.
		var s=o+Vector3(1.4,0.,5.6)
		for x in [-1.,1.]:b.rod(s+Vector3(x*1.6,0.,0.),s+Vector3(x*1.6,3.,0.),.1,Color("7d5b3f"),5)
		Kit.board(b,s,["MOTEL",Color("23343c"),Color("ff7a5a")],1.7,Basis.IDENTITY,2.6,.4,true)
		return true)
