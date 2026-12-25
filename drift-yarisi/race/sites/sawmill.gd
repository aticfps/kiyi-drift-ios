extends RefCounted
# Bıçkıhane: tomruk havuzu ve yüzen tomruklar, bantlı bıçkı salonu, talaş yakan koni fırın,
# kereste istifleri, tomruk kamyonları, su çarkı, kesim yerleri.
const Kit=preload("res://world/kit.gd")
const L=preload("res://world/land.gd")
const Camp=preload("res://race/sites/camp.gd")
const Mountain=preload("res://race/sites/mountain.gd")
const Resort=preload("res://race/sites/resort.gd")
const BARK:=[Color("7a5a40"),Color("6b4d38"),Color("8a6846"),Color("70543f")]
const PLANK:=[Color("dcb270"),Color("cda05a"),Color("e4c088"),Color("c08f4c")]
const TIN:=[Color("8a4a38"),Color("5f7a70"),Color("7b838a")]

static func build(c):
	var rng=c.rng
	var track=c.track
	pond(c,track.pools[0])
	Mountain.faces(c)
	c.beside([26.,17.],3,2.6,func(q,room,k):
		if room<7.4 or Resort.rise(q)>4.6 or track.bank(q.get_center())<20.:return false
		hall(c,q,minf(room,11.),k)
		return true,.2)
	c.beside([11.,11.],3,2.6,func(q,room,_k):
		if room<11. or Resort.rise(q)>4. or track.bank(q.get_center())<20.:return false
		burner(c,q,minf(room,14.))
		return true,.6)
	c.beside([14.,10.],11,2.4,func(q,room,k):
		if room<4. or Resort.rise(q)>3.4 or track.bank(q.get_center())<16.:return false
		lumber(c,q,k)
		return true)
	c.beside([10.,8.],9,2.4,func(q,room,k):
		if room<5.4 or Resort.rise(q)>3.2 or track.bank(q.get_center())<16.:return false
		if k%3==2:wheelhouse(c,q)
		else:cabin(c,q,k)
		return true,.35)
	# Kesim yerleri: kütükler, tomruk yığını, yükleyici.
	c.beside([15.,12.],6,2.6,func(q,_room,k):
		if Resort.rise(q)>5. or track.bank(q.get_center())<16.:return false
		clearing(c,q,k)
		return true,.75)
	c.along_road(23.,2.4,func(p,out,i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,3.) or track.bank(q)<9. or not c.clear_of(q,2.2):return
		var turn=Basis(Vector3.UP.cross(out),Vector3.UP,out)
		var b=c.at(q)
		if i%3==0:Camp.stack(b,p+out*.8,turn,rng,2+i%2)
		elif i%3==1:planks(b,p+out*.6,turn,3.6,1.5,4)
		else:
			for k in 6:
				var o=p+turn*Vector3(rng.randf_range(-2.4,2.4),0.,rng.randf_range(0.,1.8))
				stump(b,o,rng)
		c.busy.append([q,3.4]))
	c.lamps(44.,1.2,5.6,Color(1.,.82,.52))
	c.sponsors(150.,1.4)

static func stump(b,o:Vector3,rng):
	var r=rng.randf_range(.3,.55)
	b.rod(o-Vector3.UP*.3,o+Vector3.UP*.5,r*1.2,BARK[rng.randi()%4],8,r)
	b.rod(o+Vector3.UP*.5,o+Vector3.UP*.53,r*.86,PLANK[2],8)

static func planks(b,o:Vector3,turn:Basis,long_:float,wide:float,rows:int):
	for r in rows:
		b.box(o+Vector3.UP*(.16+r*.42),Vector3(long_,.3,wide),PLANK[r%4],turn)
		if r<rows-1:
			for s in [-1.,1.]:b.box(o+turn*Vector3(s*long_*.36,.37+r*.42,0.),Vector3(.14,.12,wide),BARK[2],turn)
	for i in 4:b.box(o+turn*Vector3(-long_*.5-.01,.16+(rows-1)*.42,(i-1.5)*wide*.24),Vector3(.02,.26,.04),BARK[2],turn)

# Havuz: tel halatla çevrili tomruklar, iskele, iki itici tekne, sudan çıkan bant.
static func pond(c,l:Array):
	var rng=c.rng
	var track=c.track
	var y:float=l[4]
	for i in 190:
		var a=rng.randf()*TAU
		var r=sqrt(rng.randf())*.86
		var p=Vector2(l[0]+cos(a)*l[2]*r,l[1]+sin(a)*l[3]*r)
		if track.shore(p)>-2.6 or sin(p.x*.13)*cos(p.y*.21)>.45:continue
		var b=c.at(p)
		var turn=Basis(Vector3.UP,.3*sin(p.x*.08)+rng.randf_range(-.16,.16)+(PI*.5 if p.x>l[0]+l[2]*.25 else 0.))
		var o=Vector3(p.x,y+.12,p.y)
		var long_=rng.randf_range(1.9,3.1)
		b.rod(o-turn.x*long_,o+turn.x*long_,rng.randf_range(.3,.44),BARK[rng.randi()%4]*rng.randf_range(.95,1.15),7)
		for s in [-1.,1.]:b.rod(o+turn.x*s*long_,o+turn.x*s*(long_+.02),.28,PLANK[1],7)
	for k in 2:
		var p=Vector2(l[0]+l[2]*(.45-1.*k),l[1]+l[3]*(.4-.7*k))
		if track.shore(p)>-3.:continue
		var b=c.at(p)
		var t=Basis(Vector3.UP,1.2*k+.4)
		var o=Vector3(p.x,y+.4,p.y)
		b.box(o,Vector3(4.2,1.,2.2),[Color("d8482f"),Color("e6a52c")][k],t)
		b.box(o+t*Vector3(-.5,1.2,0.),Vector3(1.5,1.5,1.5),Color("e8e4da"),t)
		b.box(o+t*Vector3(-.4,1.4,0.),Vector3(1.5,.6,1.54),Kit.DARK,t)
		b.rod(o+t*Vector3(-1.5,.4,0.),o+t*Vector3(-1.5,2.3,0.),.12,Kit.DARK,6)
	# Kıyıdaki iskeleler.
	for i in 9:
		var a=TAU*i/9.+.2
		var d=Vector2(cos(a),sin(a))
		var p=Vector2(l[0],l[1])+d*Vector2(l[2],l[3])*.95
		if track.beyond(p)<5.:continue
		var b=c.at(p)
		var x=Vector3(d.x,0.,d.y)
		var t=Basis(x,Vector3.UP,x.cross(Vector3.UP))
		for k in 6:b.box(Vector3(p.x,y+.7,p.y)+x*(1.4-k*1.1),Vector3(1.,.14,2.4),BARK[2]*(1. if k%2==0 else .9),t)
		for k in 2:
			for s in [-1.,1.]:b.rod(Vector3(p.x,y-1.,p.y)+t*Vector3(-.6-k*3.,0.,s*1.),Vector3(p.x,y+1.3,p.y)+t*Vector3(-.6-k*3.,0.,s*1.),.13,BARK[1],6)
		c.busy.append([p,4.])

# Bıçkı salonu: teneke damlı, bir yanı açık; içeride dönen testereler, dışa çıkan bant, talaş tepesi.
static func hall(c,q:Rect2,high:float,k:int):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=c.pad(q)
	b.box(o-Vector3.UP*2.1,Vector3(25.,4.3,16.),Color("8b7a5c"))
	o+=Vector3.UP*.06
	var h=o+Vector3(-4.,0.,-3.2)
	var wall=high*.52
	var col=TIN[k%3]
	b.box(h+Vector3(0.,wall*.5,-3.6),Vector3(15.,wall,.3),BARK[2])
	b.box(h+Vector3(-5.6,wall*.5,0.),Vector3(3.8,wall,7.4),BARK[2]*1.1)
	for i in 6:b.box(h+Vector3(-7.4+i*.72,wall*.5,3.74),Vector3(.08,wall,.05),BARK[1])
	Kit.glow(b,h+Vector3(-5.6,wall*.55,3.74),Vector3(1.6,1.1,.08),Color("ffc673"),Basis.IDENTITY,.3)
	for x in 4:b.box(h+Vector3(-3.6+x*3.65,wall*.5,3.6),Vector3(.34,wall,.34),BARK[0])
	# İki kademeli dam; arasında camlı şerit.
	for z in [-1.,1.]:
		b.quad(h+Vector3(-8.2,wall-.1,z*4.6),h+Vector3(-8.2,wall+1.5,z*1.5),h+Vector3(8.2,wall+1.5,z*1.5),h+Vector3(8.2,wall-.1,z*4.6),col*(1. if z>0. else .86))
		b.quad(h+Vector3(-6.4,wall+2.2,z*2.),h+Vector3(-6.4,wall+3.,0.),h+Vector3(6.4,wall+3.,0.),h+Vector3(6.4,wall+2.2,z*2.),col*(1.08 if z>0. else .92))
	Kit.glow(b,h+Vector3(0.,wall+1.8,1.6),Vector3(12.,.7,.1),Color("ffdf9a"),Basis.IDENTITY,.4)
	b.box(h+Vector3(0.,wall+1.8,0.),Vector3(12.2,.8,3.1),BARK[1])
	for x in 11:b.box(h+Vector3(-7.6+x*1.52,wall+.76,3.06),Vector3(.1,.08,3.5),col*.82,Basis(Vector3.RIGHT,.477))
	for i in 2:
		var s=h+Vector3(-1.4+i*4.4,1.5,2.2)
		b.box(s-Vector3.UP*.7,Vector3(3.,.5,1.6),Kit.STEEL)
		b.rod(s+Vector3(-1.8,-.1,0.),s+Vector3(.4,-.1,0.),.4,BARK[i],8)
		b.rod(s+Vector3(.8,.1,-.05),s+Vector3(.8,.1,.05),1.,Color("c9cdd0"),14)
	c.light(h+Vector3(1.,2.8,3.6),Color(1.,.84,.55))
	# Bant ve talaş tepesi.
	var t=o+Vector3(8.2,0.,-3.6)
	b.rod(t,t+Vector3.UP*3.4,3.6,Color("dcb46c"),12,.3)
	b.rod(t+Vector3(-1.6,0.,1.8),t+Vector3(-1.6,1.6,1.8),2.,Color("cfa45c"),10,.2)
	for r in [-.4,.4]:b.rod(h+Vector3(6.4,wall*.6,-1.4+r),t+Vector3(0.,4.4,r),.08,Kit.STEEL,4)
	b.quad(h+Vector3(6.4,wall*.6+.1,-1.8),h+Vector3(6.4,wall*.6+.1,-1.),t+Vector3(0.,4.5,.4),t+Vector3(0.,4.5,-.4),Color("b08a4c"))
	b.rod(t+Vector3(-1.4,0.,.6),t+Vector3(-1.4,3.9,.6),.12,Kit.STEEL,5)
	# Önde istifler ve tomruk kamyonu.
	for i in 3:planks(b,o+Vector3(-9.6+i*4.6,0.,4.9),Basis.IDENTITY,3.9,2.4,3+(i+k)%3)
	truck(b,o+Vector3(7.,0.,4.8),Basis(Vector3.UP,PI*float(k%2)),[Color("c23a2c"),Color("2f6f8f"),Color("e0a030")][k%3],rng)
	Kit.board(b,h+Vector3(1.4,wall-.5,4.2),[["SAWMILL",Color("3f5a45"),Color("f1ece0")],["TIMBER",Color("7d3a2c"),Color("f1e6c8")],["PLANKS",Color("2f4f6a"),Color("f1ece0")]][k%3],1.4,Basis.IDENTITY,0.,.5)

static func truck(b,o:Vector3,turn:Basis,col:Color,rng):
	for x in [3.6,-1.6,-2.8]:
		for s in [-1.,1.]:b.rod(o+turn*Vector3(x,.5,s*.85),o+turn*Vector3(x,.5,s*1.15),.5,Color("1c1c1f"),8)
	b.box(o+turn*Vector3(-.2,.9,0.),Vector3(8.6,.3,1.),Kit.DARK,turn)
	b.box(o+turn*Vector3(4.,1.3,0.),Vector3(1.6,1.,2.),col,turn)
	b.box(o+turn*Vector3(2.6,1.9,0.),Vector3(1.7,2.,2.2),col,turn)
	b.box(o+turn*Vector3(3.,2.3,0.),Vector3(1.1,.8,2.24),Color("1f2a33"),turn)
	for s in [-1.,1.]:
		b.rod(o+turn*Vector3(1.6,1.,s*1.1),o+turn*Vector3(1.6,3.6,s*1.1),.11,Color("c9cdd0"),6)
		for x in [.8,-3.6]:b.rod(o+turn*Vector3(x,1.,s*1.2),o+turn*Vector3(x,2.8,s*1.2),.08,Kit.STEEL,5)
	for r in 3:
		for i in 4-r:
			var p=o+turn*Vector3(-1.4,1.44+r*.6,(i-(3-r)*.5)*.7)
			b.rod(p-turn.x*2.9,p+turn.x*2.9,.35,BARK[(i+r)%4]*rng.randf_range(.95,1.1),7)
			b.rod(p-turn.x*2.9,p-turn.x*2.92,.27,PLANK[1],7)

# Talaş fırını: paslı koni, tepesi tel kubbeli, içi kızıl.
static func burner(c,q:Rect2,high:float):
	var b=c.at(q.get_center())
	var o=c.pad(q)-Vector3.UP*.2
	b.rod(o-Vector3.UP*2.,o+Vector3.UP*.4,5.,Color("7d7568"),14)
	var n=5
	for i in n:
		var a=lerpf(4.4,1.9,i/float(n))
		var e=lerpf(4.4,1.9,(i+1)/float(n))
		b.rod(o+Vector3.UP*(.3+(high-2.)*i/n),o+Vector3.UP*(.3+(high-2.)*(i+1)/n),a,[Color("9c5a3a"),Color("a86a44"),Color("8a4f36")][i%3],14,e,false)
	for i in 7:
		var x=Vector3(cos(TAU*i/7.),0.,sin(TAU*i/7.))
		b.rod(o+x*4.45+Vector3.UP*.3,o+x*1.95+Vector3.UP*(high-1.7),.09,Color("6b3f2e"),4)
	var top=o+Vector3.UP*(high-1.7)
	Kit.glow(b,top-Vector3.UP*.1,Vector3(2.6,.2,2.6),Color("ff7a2c"),Basis(Vector3.UP,.4),.8)
	for i in 6:
		var x=Vector3(cos(TAU*i/6.),0.,sin(TAU*i/6.))
		b.rod(top+x*1.9,top+Vector3.UP*1.3,.06,Kit.STEEL,4)
	Kit.glow(b,o+Vector3(0.,1.3,4.2),Vector3(1.6,1.6,.3),Color("ff9a3c"),Basis(Vector3.RIGHT,-.16),.8)
	c.vents.append([top+Vector3.UP*1.4,.9])
	c.light(o+Vector3(0.,2.,7.),Color(1.,.55,.25))

# Kereste sahası: istif sokakları, çatal kaldırıcı.
static func lumber(c,q:Rect2,k:int):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=c.pad(q)
	b.box(o-Vector3.UP*1.6,Vector3(13.4,3.3,9.4),Color("8b7a5c"))
	o+=Vector3.UP*.06
	for i in 6:
		if (i+k)%6==4:continue
		planks(b,o+Vector3(-4.3+(i%3)*4.3,0.,-2.4+4.4*int(i/3.)),Basis.IDENTITY,3.8,2.9,2+rng.randi()%4)
	var p=o+Vector3(-4.3+((4-k)%6+6)%6%3*4.3,0.,-2.4+4.4*int((((4-k)%6+6)%6)/3.))
	b.box(p+Vector3(0.,.9,0.),Vector3(2.,1.1,1.3),Color("e6a52c"))
	b.box(p+Vector3(-.2,2.2,0.),Vector3(1.2,.1,1.2),Kit.DARK)
	for x in [-.7,.3]:
		for z in [-.5,.5]:b.box(p+Vector3(x,1.8,z),Vector3(.08,.9,.08),Kit.DARK)
	for z in [-.4,.4]:
		b.box(p+Vector3(1.1,1.4,z),Vector3(.12,2.8,.12),Kit.STEEL)
		b.box(p+Vector3(1.7,.3,z),Vector3(1.2,.08,.16),Kit.STEEL)
	for x in [-.7,.7]:
		for z in [-.7,.7]:b.rod(p+Vector3(x,.4,z-.1),p+Vector3(x,.4,z+.1),.4,Color("1c1c1f"),7)

static func cabin(c,q:Rect2,k:int):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=c.pad(q)
	b.box(o-Vector3.UP*1.6,Vector3(8.4,3.3,6.6),Color("85817a"))
	Kit.hut(b,o+Vector3(-.6,.1,-.6),Basis.IDENTITY,Vector3(6.4,2.6,4.6),BARK[k%4]*1.12,TIN[k%3],rng)
	for i in 5:b.rod(o+Vector3(3.2,.3+.4*int(i/3.),-1.6+(i%3)*.5),o+Vector3(4.1,.3+.4*int(i/3.),-1.6+(i%3)*.5),.2,PLANK[i%4],6)
	c.vents.append([o+Vector3(-2.2,5.6,-1.2),.4])

# Su çarkı evi: çark döner.
static func wheelhouse(c,q:Rect2):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=c.pad(q)
	b.box(o-Vector3.UP*1.4,Vector3(9.,3.4,7.),Color("85817a"))
	Kit.hut(b,o+Vector3(-1.4,.3,-1.),Basis.IDENTITY,Vector3(5.6,2.8,4.4),Color("b9a88a"),Color("6a4a3a"),rng)
	b.box(o+Vector3(1.8,.36,2.5),Vector3(4.8,.1,1.8),Color("3f8a98"))
	b.box(o+Vector3(1.8,3.7,2.6),Vector3(5.,.3,1.1),BARK[2])
	for x in [.2,4.]:b.rod(o+Vector3(x,.2,3.2),o+Vector3(x,3.6,3.2),.12,BARK[1],5)
	var hub=Node3D.new()
	hub.position=o+Vector3(2.,1.9,2.5)
	c.add_child(hub)
	var w=c.batch()
	for i in 10:
		var t=Basis(Vector3.BACK,TAU*i/10.)
		w.box(t*Vector3(0.,.8,0.),Vector3(.12,1.6,.1),BARK[1],t)
		w.box(t*Vector3(0.,1.5,0.),Vector3(.7,.12,1.2),BARK[2],t)
		w.box(t*Vector3(0.,1.62,-.55),Vector3(1.06,.14,.1),BARK[0],t)
		w.box(t*Vector3(0.,1.62,.55),Vector3(1.06,.14,.1),BARK[0],t)
	w.put(hub,c.objects)
	c.spinners.append([hub,-.7])

static func clearing(c,q:Rect2,k:int):
	var rng=c.rng
	var b=c.at(q.get_center())
	for i in 17:
		var p=q.position+q.size*Vector2(rng.randf_range(.04,.96),rng.randf_range(.04,.96))
		if p.distance_to(q.get_center())>3.6:stump(b,L.xyz(p),rng)
	var o=L.xyz(q.get_center())
	if k%2==0:Camp.stack(b,o,Basis(Vector3.UP,.3),rng,3)
	else:
		# Tomruk kıskacı: lastik tekerlekli yükleyici.
		var t=Basis(Vector3.UP,-.5)
		for x in [-1.4,1.4]:
			for s in [-1.,1.]:b.rod(o+t*Vector3(x,.8,s*1.05),o+t*Vector3(x,.8,s*1.55),.8,Color("1c1c1f"),9)
		b.box(o+t*Vector3(-.4,1.6,0.),Vector3(3.6,1.2,1.8),Color("e6a52c"),t)
		b.box(o+t*Vector3(.1,2.8,0.),Vector3(1.5,1.4,1.6),Kit.DARK,t)
		b.box(o+t*Vector3(.1,3.55,0.),Vector3(1.7,.14,1.8),Color("e6a52c"),t)
		for s in [-.6,.6]:b.rod(o+t*Vector3(1.2,1.8,s),o+t*Vector3(3.4,1.4,s),.14,Color("e6a52c"),5)
		for i in 3:b.rod(o+t*Vector3(3.7+.2*(i%2),1.3+.4*i,-2.4),o+t*Vector3(3.7+.2*(i%2),1.3+.4*i,2.4),.34,BARK[i],7)
