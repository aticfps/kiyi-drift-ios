extends RefCounted
# Arabalı sinema: dev perdeler, yan yana duran arabalar, hoparlör direkleri, büfe, neon lokanta.
const Kit=preload("res://world/kit.gd")
const L=preload("res://world/land.gd")
const NEON:=[Color("ff4f6e"),Color("3fe0e8"),Color("ffc84a"),Color("a98bff"),Color("5df0a0")]
# Perdedeki görüntü: 16x9 piksel, renk harfleri.
const FILMS:=[["nnnnnnnnnnnnnnnn","nnnnnoooonnnnnnn","nnnnoyyyyonnnnnn","ppppoyyyyopppppp","ppppoyyyyopppppp","kkkppoooopppkkkk","kkkkkpppprrrkkkk","ggggggggrccrrggg","ggggggggkrrkgggg"],["bbbbbbbbbbbbbbbb","bbbwbbbbbbbbbwbb","bbbbbbrrrrbbbbbb","bwbbrrrwwrrrbbbb","bbbbbccccccbbbwb","bbbbbbtbbtbbbbbb","kkbbbbtttbbbbkkk","kkkkbtttttbbkkkk","gggggtttttgggggg"],["ooooooooooooyyoo","ooooooooooooyyoo","oookooooooooooko","ookkkooooookkkko","kkkkkkoookkkkkkk","rrrrrrrrrrrrrrrr","rrkwrrrrrrkkrrrr","rkkkkrrrrkkkkrrr","kkkkkkkkkkkkkkkk"]]
const INK:={"n":Color("27305f"),"o":Color("f08a3a"),"y":Color("ffd85a"),"p":Color("c04a7a"),"k":Color("1c1a2c"),"r":Color("d03a34"),"c":Color("8fd8e8"),"g":Color("3a5a4a"),"b":Color("1f2f5a"),"w":Color("f4f0e0"),"t":Color("c9e07a")}

static func build(c):
	var rng=c.rng
	var track=c.track
	# Perde kuzeyde, önünde ona bakan arabalar.
	for size in [[34.,24.],[25.,19.]]:
		c.beside(size,4,2.6,func(q,room,k):
			if room<7.5 or not c.apart("film",q.get_center(),46.):return false
			screen(c,q,room,k)
			return true,.3)
	c.beside([22.,13.],4,2.4,func(q,room,k):
		if room<5.4:return false
		diner(c,q,1+k%2)
		return true,.75)
	c.beside([9.,8.],8,2.2,func(q,room,k):
		if room<4.2:return false
		snack(c,q,k)
		return true)
	# Boş kalan yerlerde sıra sıra park etmiş arabalar.
	c.pack([[17.,11.],[11.,11.],[8.5,5.4]],2.8,1.6,.72,func(q,room):
		if room<1.7:return false
		rows(c,q,room)
		return true)
	c.lamps(30.,1.,6.8)
	fence(c)
	c.along_road(8.,1.9,func(p,out,i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,.7):return
		var b=c.at(q)
		if i%3==0:
			b.rod(p,p+Vector3.UP*.9,.2,Color("e8642c"),7,.05)
			b.rod(p+Vector3.UP*.4,p+Vector3.UP*.56,.16,Color("f0ece0"),7,.12)
		elif i%5==1:Kit.bin_(b,p,Color("a63d2c"))
		else:return
		c.busy.append([q,.7]),true)
	c.sponsors(85.,1.4,true)

static func screen(c,q:Rect2,room:float,i:int):
	var rng=c.rng
	var p=Vector2(q.get_center().x,q.position.y+1.6)
	var o=L.xyz(p)
	var b=c.at(p)
	var wide=minf(q.size.x-3.,20.)
	var high=minf(wide*9./16.,room-2.6)
	var low=2.
	# Arkasındaki kafes ayaklar.
	for k in 4:
		var x=(k-1.5)*wide*.3
		b.box(o+Vector3(x,(low+high)*.5,-.5),Vector3(.36,low+high,.36),Color("8d959c"))
		b.rod(o+Vector3(x,.2,-1.4),o+Vector3(x,low+high*.7,-.5),.13,Color("8d959c"),5)
	b.box(o+Vector3(0.,low+high*.5,-.1),Vector3(wide+1.,high+1.,.4),Color("2b2d38"))
	var film=FILMS[i%3]
	for y in 9:
		for x in 16:
			var col:Color=INK[film[y][x]]
			Kit.glow(b,o+Vector3((x+.5)*wide/16.-wide*.5,low+high-(y+.5)*high/9.,.14),Vector3(wide/16.+.01,high/9.+.01,.06),col.lerp(Color.WHITE,.1),Basis.IDENTITY,.75)
	for k in 14:Kit.glow(b,o+Vector3((k-6.5)*wide/13.,low+high+.72,.2),Vector3(.28,.28,.2),NEON[2] if k%2==0 else NEON[0],Basis.IDENTITY,.9)
	c.light(o+Vector3(-wide*.25,2.6,5.),Color(.72,.72,1.))
	c.light(o+Vector3(wide*.25,2.6,5.),Color(1.,.72,.66))
	# Seyirciler: arabaların burnu perdeye.
	var z=q.position.y+8.6
	while z<q.end.y-2.:
		var n=int((q.size.x-2.)/3.3)
		for k in n:
			var at=Vector2(q.position.x+1.+(k+.5)*(q.size.x-2.)/n,z)
			var e=L.xyz(at)
			var d=c.at(at)
			d.rod(e+Vector3(1.5,0.,0.),e+Vector3(1.5,1.2,0.),.05,Color("c9ccce"),5)
			d.box(e+Vector3(1.5,1.25,0.),Vector3(.3,.34,.2),Color("4a525b"))
			if rng.randf()<.84:Kit.car(d,e,Basis(Vector3.UP,PI*.5+rng.randf_range(-.04,.04)),Kit.COATS[rng.randi()%Kit.COATS.size()],rng)
			elif rng.randf()<.7:
				for j in 2:
					d.box(e+Vector3(j*.9-.45,.4,.4),Vector3(.6,.1,.6),Color("c94f3a"))
					c.person(e+Vector3(j*.9-.45,0.,0.),Basis.IDENTITY)
		z+=6.4

# Yuvarlak köşeli, neon çerçeveli lokanta.
static func diner(c,q:Rect2,i:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var trim=NEON[0] if i==1 else NEON[1]
	var steel=Color("c9d0d4")
	var w=15.
	var h=o+Vector3(-2.,0.,-1.4)
	b.box(h+Vector3.UP*1.5,Vector3(w,3.,6.4),steel)
	for s in [-1.,1.]:b.rod(h+Vector3(s*w*.5,0.,0.),h+Vector3(s*w*.5,3.,0.),3.2,steel,14)
	b.box(h+Vector3.UP*.7,Vector3(w+.06,.5,6.5),Color("a63d3a") if i==1 else Color("2f7f86"))
	Kit.glow(b,h+Vector3(0.,1.85,3.24),Vector3(w-1.,1.1,.06),Color("ffe2a0"),Basis.IDENTITY,.55)
	for k in 8:b.box(h+Vector3((k-3.5)*w/8.,1.85,3.28),Vector3(.12,1.2,.08),steel)
	b.box(h+Vector3.UP*3.15,Vector3(w+1.,.4,7.4),Color("e8e4da"))
	for s in [-1.,1.]:b.rod(h+Vector3(s*w*.5,3.,0.),h+Vector3(s*w*.5,3.35,0.),3.7,Color("e8e4da"),14)
	Kit.glow(b,h+Vector3(0.,3.15,3.74),Vector3(w+.6,.16,.08),trim,Basis.IDENTITY,.95)
	Kit.glow(b,h+Vector3(0.,2.8,3.4),Vector3(w,.12,.08),NEON[2],Basis.IDENTITY,.95)
	b.box(h+Vector3(-4.4,1.,3.3),Vector3(1.3,2.,.12),Kit.DARK)
	b.box(h+Vector3(1.6,4.5,1.),Vector3(8.6,2.1,.3),Color("20232a"))
	Kit.words(b,"DINER" if i==1 else "BURGER",h+Vector3(1.6,4.5,1.2),1.35,trim,Basis.IDENTITY,.95)
	# Direkte dönen yıldız.
	var t=o+Vector3(9.,0.,2.)
	b.rod(t,t+Vector3.UP*5.2,.14,steel,6)
	var node=Node3D.new()
	node.position=t+Vector3(0.,5.8,0.)
	c.add_child(node)
	var s=c.batch()
	for k in 5:Kit.glow(s,Vector3(cos(TAU*k/5.+PI*.5),sin(TAU*k/5.+PI*.5),0.)*.7,Vector3(.4,1.1,.2),NEON[2],Basis(Vector3.BACK,TAU*k/5.),.95)
	s.put(node,c.objects)
	c.spinners.append([node,.8])
	for k in 4:
		var p=o+Vector3(-8.+k*4.,0.,4.6)
		b.rod(p,p+Vector3.UP*.8,.08,Color("8d959c"),5)
		b.rod(p+Vector3.UP*.8,p+Vector3.UP*.88,.7,Color("e8e4da"),10)
		b.rod(p,p+Vector3.UP*2.2,.04,Color("c9ccce"),4)
		b.rod(p+Vector3.UP*2.,p+Vector3.UP*2.6,1.2,Color("c94f3a") if k%2==0 else Color("e8e4da"),8,.08)
	c.light(o+Vector3(-4.,2.6,5.),Color(1.,.66,.62) if i==1 else Color(.6,.95,1.))
	c.light(o+Vector3(4.,2.6,5.),Color(1.,.82,.5))

# Patlamış mısır karavanı ya da gösterici kulübesi.
static func snack(c,q:Rect2,i:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	if i%3==0:
		b.box(o+Vector3.UP*1.6,Vector3(4.4,3.2,4.),Color("b9b2a4"))
		b.box(o+Vector3.UP*3.3,Vector3(5.,.3,4.6),Color("5a4a5a"))
		Kit.glow(b,o+Vector3(0.,2.3,-2.04),Vector3(1.,.6,.1),Color("dfe8ff"),Basis.IDENTITY,.9)
		b.box(o+Vector3(-1.,1.,2.04),Vector3(1.,2.,.1),Color("4a5a6a"))
		Kit.glow(b,o+Vector3(1.,1.9,2.04),Vector3(1.4,.8,.08),Color("ffd58a"),Basis.IDENTITY,.5)
		return
	var col=[Color("d8583a"),Color("3f9fa8")][i%2]
	b.box(o+Vector3(0.,1.7,0.),Vector3(5.2,2.2,2.6),Color("f0ebdc"))
	b.box(o+Vector3(0.,1.,0.),Vector3(5.24,.8,2.64),col)
	for x in [-1.4,1.4]:b.rod(o+Vector3(x,.45,-1.4),o+Vector3(x,.45,1.4),.45,Color("222226"),8)
	Kit.glow(b,o+Vector3(0.,2.1,1.32),Vector3(3.4,.9,.06),Color("ffd58a"),Basis.IDENTITY,.6)
	b.box(o+Vector3(0.,1.55,1.6),Vector3(3.6,.1,.7),col)
	for k in 6:b.box(o+Vector3((k-2.5)*.66,2.9,1.7),Vector3(.66,.08,1.1),col if k%2==0 else Color("f0ebdc"),Basis(Vector3.RIGHT,.3))
	b.box(o+Vector3(0.,3.5,.4),Vector3(4.,.95,.14),Color("20232a"))
	Kit.words(b,"SODA" if i%2==0 else "CORN",o+Vector3(0.,3.5,.5),.62,NEON[(i+2)%5],Basis.IDENTITY,.95)
	for k in 3:c.person(o+Vector3(-1.+k*.8,0.,3.),Basis(Vector3.UP,PI))
	c.light(o+Vector3(0.,2.2,3.6),Color(1.,.8,.5))

static func rows(c,q:Rect2,room:float):
	var rng=c.rng
	var n=int(q.size.x/2.8)
	var deep=maxi(1,int(q.size.y/5.4))
	for r in deep:
		for k in n:
			if rng.randf()<.22:continue
			var at=q.position+Vector2((k+.5)*q.size.x/n,(r+.5)*q.size.y/deep)
			Kit.car(c.at(at),L.xyz(at),Basis(Vector3.UP,PI*.5 if rng.randf()<.8 else -PI*.5),Kit.COATS[rng.randi()%Kit.COATS.size()],rng)

# Sahanın dış çiti ve ardında kasaba evleri.
static func fence(c):
	var rng=c.rng
	var r=c.track.box.grow(27.)
	for i in int(r.size.x/4.):
		for z in [r.position.y,r.end.y]:
			var p=Vector2(r.position.x+i*4.+2.,z)
			if c.track.beyond(p)<2. or not c.empty(p,.3):continue
			var o=L.xyz(p)
			var b=c.at(p)
			b.box(o+Vector3.UP*.9,Vector3(3.96,1.8,.12),Color("8a7a92") if int(i/3.)%2==0 else Color("6f8a92"))
			b.box(o+Vector3(-1.96,1.,0.),Vector3(.2,2.,.24),Color("4a4654"))
	var x=r.position.x-10.
	while x<r.end.x+14.:
		var w=rng.randf_range(9.,16.)
		var p=Vector2(x+w*.5,r.position.y-9.)
		Kit.block(c.at(p),L.xyz(p),Vector3(w-1.,rng.randf_range(5.,13.),10.),[Color("7d6a7a"),Color("8a6f5e"),Color("5f6f82"),Color("94806a")][rng.randi()%4],[Kit.SHOPS,Kit.FLATS,Kit.BRICK][rng.randi()%3],rng)
		x+=w
