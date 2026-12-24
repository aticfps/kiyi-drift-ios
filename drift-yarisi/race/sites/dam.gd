extends RefCounted
# Baraj: beton set ve dolu savağı, kule ve kapaklar, dipte santral, yüksek gerilim direkleri.
const Kit=preload("res://world/kit.gd")
const L=preload("res://world/land.gd")
const Mountain=preload("res://race/sites/mountain.gd")
const CEMENT:=Color("b3afa4")

static func build(c):
	var rng=c.rng
	var track=c.track
	wall(c)
	plant_(c)
	pylons(c)
	Mountain.faces(c)
	# Seyir yerleri ve bekçi kulübeleri.
	var left=[8]
	c.pack([[10.,7.]],4.4,3.,.35,func(q,room):
		var p=q.get_center()
		if left[0]<=0:return null
		if room<6. or track.beyond(p)>20. or track.bank(p)<16.:return false
		var low=1e9
		var high=-1e9
		for o in [q.position,q.end,Vector2(q.end.x,q.position.y),Vector2(q.position.x,q.end.y)]:
			low=minf(low,L.y(o))
			high=maxf(high,L.y(o))
		if high-low>2.6 or not c.apart("post",p,46.):return false
		left[0]-=1
		var b=c.at(p)
		b.box(Vector3(p.x,(low+high)*.5-.8,p.y),Vector3(9.6,high-low+1.8,6.6),Color("85817a"))
		var o=Vector3(p.x,high+.1,p.y)
		if left[0]%3==0:
			# Seyir terası: dürbün, bank, bilgi levhası.
			for i in 7:b.rod(o+Vector3(-4.5+i*1.5,0.,3.),o+Vector3(-4.5+i*1.5,1.,3.),.05,Color("8b8f94"),5)
			b.box(o+Vector3(0.,1.,3.),Vector3(9.2,.08,.1),Color("b9bec3"))
			b.rod(o+Vector3(2.,0.,2.),o+Vector3(2.,1.1,2.),.09,Kit.DARK,6)
			b.box(o+Vector3(2.,1.3,2.),Vector3(.4,.3,.7),Color("2f6f9c"))
			b.box(o+Vector3(-2.4,1.1,1.6),Vector3(2.,1.1,.1),Color("3f6f4a"),Basis(Vector3.RIGHT,-.4))
			for s in [-1.,1.]:Kit.bench(b,o+Vector3(s*2.,0.,-1.4),Basis.IDENTITY)
		else:Kit.hut(b,o,Basis.IDENTITY,Vector3(7.4,2.9,5.),[Color("c9bfa8"),Color("8a5f3f")][left[0]%2],[Color("4f5a60"),Color("7a3f34")][left[0]%2],rng)
		return true)
	c.lamps(34.,1.1,6.)
	c.sponsors(150.)

# Set: yolun güney kenarından dibe inen eğik beton yüz; ortasında savak.
static func wall(c):
	var track=c.track
	var pool=track.pools[1]
	var b=c.batch()
	var x0=-86.
	var n=43
	var step=4.
	var foot=func(x:float)->Vector3:
		# Yanlarda yamaca yaslanır.
		var k=clampf(1.-absf(x)/88.,0.,1.)
		return Vector3(x,pool[4]-1.+(track.tall[0]-4.)*(1.-smoothstep(0.,.42,k)),lerpf(-66.,-46.,smoothstep(0.,.5,k)))
	var brow=func(x:float)->Vector3:
		var m=track.nearest(Vector2(x,-70.))
		var y=track.tall[m] if m>=0 else track.tall[0]
		var z=track.pts[m].y+track.walls[m]+1. if m>=0 else -67.
		return Vector3(x,y+.2,z)
	var levels=6
	for i in n:
		var x=x0+i*step
		var spill=absf(x+step*.5)<26.
		for j in levels:
			var u0=j/float(levels)
			var u1=(j+1)/float(levels)
			var q=[]
			for e in [[x,u0],[x+step,u0],[x+step,u1],[x,u1]]:
				var t:Vector3=brow.call(e[0])
				var f:Vector3=foot.call(e[0])
				# Yüz aşağıda dışarı doğru kavislenir.
				q.append(Vector3(e[0],lerpf(t.y,f.y,e[1]),lerpf(t.z,f.z,pow(e[1],1.5))))
			var tone=CEMENT*(1.02-.035*j)*(1. if (i+j)%2==0 else .965)
			b.quad(q[3],q[2],q[1],q[0],tone)
			b.box((q[0]+q[1])*.5+Vector3(0.,-.05,.06),Vector3(step,.12,.14),CEMENT*.8)
		if i%4==0:
			for j in levels:
				var t:Vector3=brow.call(x)
				var f:Vector3=foot.call(x)
				var a=Vector3(x,lerpf(t.y,f.y,j/6.),lerpf(t.z,f.z,pow(j/6.,1.5)))
				var z=Vector3(x,lerpf(t.y,f.y,(j+1)/6.),lerpf(t.z,f.z,pow((j+1)/6.,1.5)))
				b.rod(a,z,.34 if spill else .2,CEMENT*(.9 if spill else .78),5,-1.,false)
	b.put(c,c.objects)
	# Dolu savak: beş gözün üçünden su iner.
	b=c.batch()
	for g in 5:
		var x=-20.+g*10.
		var t:Vector3=brow.call(x)
		var f:Vector3=foot.call(x)
		b.box(t+Vector3(0.,-2.2,.3),Vector3(7.,3.,.7),Color("3a3f46"))
		b.box(t+Vector3(0.,-1.4,.7),Vector3(7.4,.5,.5),Color("c9973a"))
		for s in [-1.,1.]:b.box(t+Vector3(s*3.9,-2.,.9),Vector3(.8,3.6,2.),CEMENT)
		if g in [1,2,3]:
			var had=b.tag
			b.tag=Vector2(Kit.LIGHT,.55)
			for k in 14:
				var u=k/14.
				var e=(k+1)/14.
				var a=Vector3(x,lerpf(t.y-3.4,f.y,u),lerpf(t.z,f.z,pow(lerpf(.13,1.,u),1.5))+.5)
				var z=Vector3(x,lerpf(t.y-3.4,f.y,e),lerpf(t.z,f.z,pow(lerpf(.13,1.,e),1.5))+.5)
				for r in 6:
					var wide=3.1/3.
					var x2=-3.1+r*wide
					var col=Color("9fb9c4").lerp(Color("dfeaee"),c.rng.randf())
					b.quad(z+Vector3(x2,0.,.2*((r+k)%2)),z+Vector3(x2+wide,0.,.2*((r+k)%2)),a+Vector3(x2+wide,0.,.2*((r+k)%2)),a+Vector3(x2,0.,.2*((r+k)%2)),col)
			b.tag=had
			for k in 3:c.vents.append([Vector3(x-2.6+k*2.6,f.y+1.,f.z+1.5),.7])
	b.put(c,c.objects)
	# Su tarafında kapak kuleleri.
	for x in [-30.,0.,30.]:
		var p=Vector2(x,-92.)
		if track.beyond(p)<4.:continue
		b=c.at(p)
		var o=Vector3(x,track.pools[0][4]-2.,p.y)
		b.box(o+Vector3.UP*3.4,Vector3(4.6,7.,4.6),CEMENT)
		b.box(o+Vector3.UP*8.,Vector3(5.4,2.6,5.4),Color("8f5a48") if x==0. else Color("9aa3a8"))
		b.box(o+Vector3.UP*9.5,Vector3(6.,.5,6.),Color("4f5a60"))
		Kit.glow(b,o+Vector3(0.,8.1,2.74),Vector3(3.2,1.,.08),Color("ffd58a"),Basis.IDENTITY,.3)
		b.box(o+Vector3(0.,5.6,5.),Vector3(1.6,.3,6.),Color("8b8f94"))
		Kit.glow(b,o+Vector3(0.,10.2,0.),Vector3(.4,.5,.4),Color("ff4632"),Basis.IDENTITY,.7)

# Santral: göletin kıyısında, borular yamaçtan iner.
static func plant_(c):
	var track=c.track
	var best=null
	for i in 60:
		var q=Rect2(Vector2(-78.+i*2.6-10.,4.-(i%5)*4.),Vector2(20.,11.))
		var r=c.headroom(q)
		if c.room(q,3.) and r>7. and track.shore(q.get_center())>-8. and (best==null or absf(q.get_center().x)-(4. if r>10. else 0.)<absf(best.get_center().x)):best=q
	if best==null:return
	c.take(best.grow(2.))
	var p=best.get_center()
	var b=c.at(p)
	var o=Vector3(p.x,maxf(L.y(p),track.pools[1][4])+.6,p.y)
	b.box(o-Vector3.UP*2.,Vector3(21.,4.2,12.),CEMENT*.9)
	Kit.block(b,o,Vector3(19.,minf(7.,c.headroom(best)-1.),9.),Color("c0b49c"),Kit.OFFICE,c.rng,Basis.IDENTITY,Color("6d6a68"))
	for k in 4:
		var x=o+Vector3(-7.2+k*4.8,0.,5.4)
		b.box(x+Vector3.UP*1.1,Vector3(2.4,2.2,1.6),Color("5f7f8a"))
		for j in 3:b.rod(x+Vector3(-.7+j*.7,2.2,0.),x+Vector3(-.7+j*.7,3.1,0.),.12,Color("8a5a3a"),6)
	c.light(o+Vector3(0.,4.,8.),Color(1.,.9,.7))

# Yüksek gerilim direkleri ve sarkan teller; vadiyi boydan boya geçer.
static func pylons(c):
	var track=c.track
	var tops=[]
	var box=track.box
	for i in 9:
		var p=Vector2(lerpf(box.position.x-34.,box.end.x+34.,i/8.),lerpf(-20.,64.,.5+.5*sin(i*.9+.4)))
		var put=null
		for k in 40:
			var e=p+Vector2(cos(k*2.4),sin(k*2.4))*k*.8
			if track.beyond(e)>4. and track.bank(e)>4. and c.empty(e,3.) and c.headroom(Rect2(e-Vector2(2.,2.),Vector2(4.,4.)))>14.:
				put=e
				break
		if put==null:continue
		c.busy.append([put,3.])
		var o=L.xyz(put,-.4)
		var b=c.at(put)
		var high=minf(18.,c.headroom(Rect2(put-Vector2(2.,2.),Vector2(4.,4.)))-1.)
		Kit.lattice(b,o,o+Vector3.UP*high*.6,2.2,Color("8d959c"))
		Kit.lattice(b,o+Vector3.UP*high*.6,o+Vector3.UP*high,1.,Color("8d959c"))
		var arms=[]
		for y in [.7,.84]:
			b.box(o+Vector3.UP*high*y,Vector3(.3,.3,7.4 if y<.8 else 5.),Color("8d959c"))
			for s in [-1.,1.]:arms.append(o+Vector3(0.,high*y-.6,s*(3.6 if y<.8 else 2.4)))
		Kit.glow(b,o+Vector3.UP*(high+.2),Vector3(.36,.36,.36),Color("ff4632"),Basis.IDENTITY,.7)
		tops.append(arms)
	for i in tops.size()-1:
		for k in 4:
			var a=tops[i][k]
			var z=tops[i+1][k]
			for j in 10:
				var u=a.lerp(z,j/10.)-Vector3.UP*sin(PI*j/10.)*2.2
				var w=a.lerp(z,(j+1)/10.)-Vector3.UP*sin(PI*(j+1)/10.)*2.2
				c.at(Vector2(u.x,u.z)).rod(u,w,.045,Color("2b2f36"),3,-1.,false)
