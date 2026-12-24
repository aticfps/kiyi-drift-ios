extends RefCounted
# Dağ yolu: kayalıklar, ahşap evler, teleferik, tomruk yığınları.
const Kit=preload("res://world/kit.gd")
const L=preload("res://world/land.gd")
const Flora=preload("res://world/flora.gd")

static func build(c):
	var rng=c.rng
	var track=c.track
	# Teleferik: iki uçta istasyon, arada direkler ve kabinler.
	var a=track.box.position+Vector2(-20.,track.box.size.y+16.)
	var z=track.box.position+Vector2(track.box.size.x*.62,-26.)
	var tops=[]
	for i in 7:
		var p=a.lerp(z,i/6.)
		for k in 9:
			if track.beyond(p)>2.5 and c.empty(p,2.):break
			p+=Vector2(4.,-2.)
		var o=L.xyz(p,-.5)
		var b=c.at(p)
		var high:float=c.data.get("mast",11.)
		Kit.lattice(b,o,o+Vector3.UP*high,1.1,Color("8d3a30"))
		b.box(o+Vector3.UP*(high+.2),Vector3(4.6,.4,.6),Color("59626b"))
		tops.append(o+Vector3.UP*high)
		c.busy.append([p,2.2])
	for i in tops.size()-1:
		for s in [-2.,2.]:
			var from=tops[i]+Vector3(s,0.,0.)
			var to=tops[i+1]+Vector3(s,0.,0.)
			for k in 6:
				var u=from.lerp(to,k/6.)-Vector3.UP*sin(PI*k/6.)*1.6
				var w=from.lerp(to,(k+1)/6.)-Vector3.UP*sin(PI*(k+1)/6.)*1.6
				c.at(Vector2(u.x,u.z)).rod(u,w,.075,Color("23262b"),4,-1.,false)
		var mid=tops[i].lerp(tops[i+1],rng.randf_range(.3,.7))-Vector3.UP*3.4
		var b=c.at(Vector2(mid.x,mid.z))
		var side=Vector3(2. if i%2==0 else -2.,0.,0.)
		b.box(mid+side,Vector3(1.5,1.7,2.2),[Color("d9483b"),Color("f0b63e"),Color("3f7fb0")][i%3])
		b.box(mid+side+Vector3.UP*.25,Vector3(1.54,.7,2.24),Color("26313a"))
		b.rod(mid+side+Vector3.UP*.8,mid+side+Vector3.UP*2.2,.06,Color("23262b"),4)
	faces(c)
	# Evler: düz sayılan yerlerde.
	var left=[9]
	c.pack([[9.,7.]],5.,3.,.35,func(q,room):
		var p=q.get_center()
		if left[0]<=0 or room<7. or track.beyond(p)>26.:return false
		var low=1e9
		var high=-1e9
		for o in [q.position,q.end,Vector2(q.end.x,q.position.y),Vector2(q.position.x,q.end.y)]:
			low=minf(low,L.y(o))
			high=maxf(high,L.y(o))
		if high-low>2.6 or not c.apart("hut",p,30.):return false
		left[0]-=1
		var b=c.at(p)
		b.box(Vector3(p.x,(low+high)*.5-.8,p.y),Vector3(8.4,high-low+1.8,6.4),Color("85817a"))
		Kit.hut(b,Vector3(p.x,high+.1,p.y),Basis.IDENTITY,Vector3(7.4,3.,5.4),[Color("8a5f3f"),Color("9c7048"),Color("7a5540")][left[0]%3],[Color("7a3f34"),Color("4f5a60"),Color("6a4a3a")][left[0]%3],rng)
		c.vents.append([Vector3(p.x-1.8,high+7.2,p.y-.8),.55])
		return true)
	# Büyük kayalar ve tomruklar.
	var rocks=[]
	for look in 4:rocks.append([c.mesh_of(func(b,d):Flora.rock(b,d,Vector3.ZERO,1.,.8,[0,2][look%2]),look+140),[],true])
	for i in 420:
		var p=track.box.position+Vector2(rng.randf_range(-40.,track.box.size.x+40.),rng.randf_range(-40.,track.box.size.y+40.))
		var k=rng.randf_range(1.1,3.4)
		if track.beyond(p)<k+1. or not c.empty(p,k) or not c.clear_of(p,k*1.3):continue
		if absf(L.y(p+Vector2(1.,0.))-L.y(p))+absf(L.y(p+Vector2(0.,1.))-L.y(p))<.16 and rng.randf()<.8:continue
		rocks[rng.randi()%4][1].append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU)*Basis.from_scale(Vector3.ONE*k),L.xyz(p,-.25*k)))
		c.busy.append([p,k])
	c.plant(rocks)
	c.along_road(74.,3.2,func(p,out,i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,3.) or i%3==2:return
		var b=c.at(q)
		var x=Vector3.UP.cross(out)
		for r in 3:
			for k in 4-r:b.rod(p-x*3.+out*(k-1.5+r*.5)*.66+Vector3.UP*(.3+r*.56),p+x*3.+out*(k-1.5+r*.5)*.66+Vector3.UP*(.3+r*.56),.33,Color("8a6846")*rng.randf_range(.88,1.08),7)
		c.busy.append([q,3.4]))
	c.sponsors(130.)

static func faces(c,top:=Color("857049")):
	# Yol yamaca oyulmuştur: yukarı yanında kaya duvar yükselir.
	var rng=c.rng
	var track=c.track
	var walls=[]
	for look in 5:walls.append([c.mesh_of(func(b,d):cliff(b,d,top),look+90),[],true])
	var m:float=track.first
	while m<track.last:
		for s in [-1.,1.]:
			var off=track.wall_at(m)
			var here=track.place(m,s*off)
			var t=c.spot(m,s*(off+2.6))
			var p=Vector2(t.origin.x,t.origin.z)
			if track.on_deck(m,2.):continue
			var up=L.y(track.place(m,s*(off+9.)))-L.y(here)
			if up<1.5 or track.beyond(p)<1.9 or not c.empty(p,1.6):continue
			# Güney yanındaki duvar yolu örtmesin.
			var high=minf(up*1.15+.6,c.headroom(Rect2(p-Vector2(2.6,1.4),Vector2(5.2,2.8)))-.4)
			if high<1.2:continue
			var out=t.basis.z*s
			var turn=Basis(Vector3.UP.cross(out),Vector3.UP,out)
			walls[rng.randi()%5][1].append(Transform3D(turn*Basis.from_scale(Vector3(rng.randf_range(.95,1.2),high,rng.randf_range(.9,1.25))),Vector3(p.x,L.y(here)-.3,p.y)))
			c.busy.append([p,2.4])
		m+=4.4
	c.plant(walls)

# Bir boy kaya duvar: 5 m en, 1 birim yükseklik (yerine göre uzatılır), basamaklı yüz.
static func cliff(b,rng,top:=Color("857049")):
	var n=4
	var rows=4
	var face=[]
	for j in rows+1:
		var line=[]
		for i in n+1:
			var h=j/float(rows)
			line.append(Vector3(lerpf(-2.9,2.9,i/float(n))+(0. if i==0 or i==n else rng.randf_range(-.4,.4)),h*(1.+(rng.randf_range(-.12,.1) if j==rows else 0.)),-1.2+h*1.5+rng.randf_range(-.28,.28)))
		face.append(line)
	b.tag=Vector2(3.,rng.randf())
	for j in rows:
		for i in n:
			var col=[Color("6d6a68"),Color("7f7a74"),Color("625f61"),Color("8a837a")][(j+rng.randi()%2)%4]*rng.randf_range(.9,1.08)
			b.quad(face[j][i],face[j+1][i],face[j+1][i+1],face[j][i+1],col)
	for i in n:
		var a=face[rows][i]
		var e=face[rows][i+1]
		b.quad(a,Vector3(a.x,a.y*.96,2.6),Vector3(e.x,e.y*.96,2.6),e,top*rng.randf_range(.92,1.06))
	for s in [0,n]:
		for j in rows:
			var a=face[j][s]
			var e=face[j+1][s]
			b.quad(a,Vector3(a.x,a.y,2.6),Vector3(e.x,e.y,2.6),e,Color("5f5c5e"))
