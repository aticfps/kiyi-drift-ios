extends RefCounted
# Çöl harabeleri: piramitler, sütunlu yol, dikilitaşlar, oturan heykeller, vaha, kazı kampı.
const Kit=preload("res://world/kit.gd")
const L=preload("res://world/land.gd")
const Flora=preload("res://world/flora.gd")
const Island=preload("res://race/sites/island.gd")
const Desert=preload("res://race/sites/desert.gd")
const SANDSTONE:=[Color("cda66c"),Color("bf955c"),Color("d8b57c"),Color("b0854f")]
const PAINT:=[Color("2f7f8a"),Color("b8452f"),Color("e0b040")]

static func build(c):
	var rng=c.rng
	var track=c.track
	avenue(c)
	c.beside([28.,25.],8,3.,func(q,room,k):
		if room<9. or track.shore(q.get_center())<22.:return false
		pyramid(c,q,minf(room,q.size.x*.62),k%2==1)
		return true,.25)
	c.beside([26.,17.],4,3.,func(q,room,_k):
		if room<8. or track.shore(q.get_center())<16.:return false
		temple(c,q,minf(room,12.))
		return true,.75)
	c.beside([22.,10.],3,2.6,func(q,room,_k):
		if room<7.6 or track.shore(q.get_center())<14.:return false
		sphinx(c,q)
		return true,.55)
	c.beside([13.,10.],4,2.6,func(q,room,_k):
		if room<4. or track.shore(q.get_center())<9.:return false
		dig(c,q)
		return true,.1)
	c.beside([10.,8.],24,2.4,func(q,room,_k):
		if room<2.4 or track.shore(q.get_center())<8.:return false
		rubble(c,q,room)
		return true)
	var n=[0]
	c.pack([[11.,9.],[8.,6.]],2.8,2.,.05,func(q,room):
		if track.beyond(q.get_center())>40. or n[0]>=26 or room<2.4:return false
		n[0]+=1
		rubble(c,q,room)
		return true)
	# Küçük vahalar: birkaç palmiye, otlar, su kabı.
	var kinds=[]
	for i in 3:kinds.append([c.mesh_of(func(b,d):Island.palm(b,d,[5.2,4.,6.2][i],[Color("6f9440"),Color("7fa046"),Color("5f883c")][i]),i+540),[],true])
	c.beside([8.,7.],20,2.6,func(q,room,k):
		if room<4.6:return false
		var p=q.get_center()
		for j in 3+k%2:
			var e=p+Vector2(cos(j*1.9+k)*2.4,sin(j*1.9+k)*2.)
			var t=1 if room<7. else (j+k)%3
			if c.clear_of(e,[5.2,4.,6.2][t]+1.):kinds[t][1].append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU),L.xyz(e,-.1)))
		var b=c.at(p)
		for j in 16:
			var o=L.xyz(p+Vector2(rng.randf_range(-3.2,3.2),rng.randf_range(-2.6,2.6)),-.05)
			for s in 3:b.tri(o+Vector3(-.08,0.,0.),o+Vector3((s-1)*.3,.7+.12*s,.12),o+Vector3(.08,0.,0.),Color("7d9a48")*rng.randf_range(.85,1.1))
		return true,.35)
	c.plant(kinds)
	# Kazı yolunun boyalı bez sancakları.
	c.along_road(19.,1.5,func(p,out,i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,.6):return
		var b=c.at(q)
		var turn=Basis(Vector3.UP.cross(-out),Vector3.UP,-out)
		b.rod(p,p+Vector3.UP*4.2,.08,Color("8a6846"),5)
		b.rod(p+Vector3.UP*4.1-turn.x*.1,p+Vector3.UP*4.1+turn.x*1.2,.05,Color("8a6846"),4)
		b.box(p+Vector3.UP*2.9+turn.x*.65,Vector3(1.,2.2,.05),PAINT[i%3],turn)
		b.box(p+Vector3.UP*3.1+turn.x*.65,Vector3(.5,.5,.08),PAINT[(i+2)%3],turn)
		c.busy.append([q,.8]),true)
	Island.palms(c,1.5,19.)
	# Rüzgârın yığdığı kum tepecikleri ve kayalar.
	for i in 240:
		var p=track.box.position-Vector2(34.,34.)+Vector2(rng.randf()*(track.box.size.x+68.),rng.randf()*(track.box.size.y+68.))
		if track.beyond(p)<1.4 or not c.empty(p,1.2) or track.shore(p)<2.:continue
		if i%4==0:Flora.rock(c.at(p),rng,L.xyz(p,-.15),rng.randf_range(.4,1.3),.6,3)
		else:
			var b=c.at(p)
			for k in 3:
				var o=L.xyz(p+Vector2(k*.7,k*.3),-.05)
				for s in 3:b.tri(o+Vector3(-.06,0.,0.),o+Vector3((s-1)*.22,.5+.1*s,.1),o+Vector3(.06,0.,0.),Color("b9a35c"))
	c.along_road(34.,1.6,func(p,out,i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,.8):return
		brazier(c,p,out,i)
		c.busy.append([q,.9]))
	c.sponsors(160.,1.4)

# Taş kaidede ateş.
static func brazier(c,p:Vector3,out:Vector3,_i:int):
	var b=c.at(Vector2(p.x,p.z))
	b.box(p+Vector3.UP*.5,Vector3(.9,1.,.9),SANDSTONE[0])
	b.box(p+Vector3.UP*1.1,Vector3(1.1,.2,1.1),SANDSTONE[2])
	b.rod(p+Vector3.UP*1.2,p+Vector3.UP*1.6,.3,Color("6a4a30"),8,.55)
	for k in 3:Kit.glow(b,p+Vector3(cos(k*2.1)*.16,1.85+.12*k,sin(k*2.1)*.16),Vector3(.3,.6,.3),[Color("ffb03a"),Color("ff7a2a"),Color("ffd85a")][k],Basis(Vector3.UP,k),.85)
	c.light(p+Vector3.UP*2.4-out*1.2,Color(1.,.62,.28))

# Başlangıç düzlüğünün iki yanında sütunlar; kimi kırık.
static func avenue(c):
	var rng=c.rng
	var track=c.track
	var m:float=track.length-196.
	while m<track.length+40.:
		for s in [-1.,1.]:
			var t=c.spot(m,s*(track.wall_at(m)+2.6))
			var p=Vector2(t.origin.x,t.origin.z)
			if absf(track.bend_at(m))>.01 or track.beyond(p)<2. or not c.empty(p,1.4):continue
			var most=c.headroom(Rect2(p-Vector2(1.2,1.2),Vector2(2.4,2.4)))-.6
			var high=minf(most,7.6 if rng.randf()<.7 else rng.randf_range(2.,4.6))
			if high<1.5:continue
			column(c.at(p),t.origin,high,high>7. or high==most and high>4.,rng)
			c.busy.append([p,1.5])
			if high<5. and s<0.:
				# Devrilen parçalar.
				for k in 2:
					var e=t.origin+t.basis*Vector3(1.8+k*1.6,.7,-1.6)
					if track.beyond(Vector2(e.x,e.z))>1.6:c.at(p).rod(e-t.basis.x*.6,e+t.basis.x*.6,.72,SANDSTONE[k],10)
		m+=8.6

static func column(b,o:Vector3,high:float,crown:bool,rng):
	b.box(o+Vector3.UP*.3,Vector3(2.3,.6,2.3),SANDSTONE[3])
	var n=int(high/1.3)
	for i in n:b.rod(o+Vector3.UP*(.6+i*(high-.6)/n),o+Vector3.UP*(.6+(i+1)*(high-.6)/n),.84-.02*i,SANDSTONE[(i+rng.randi()%2)%3],10,.82-.02*i,i==n-1)
	if not crown:return
	for y in [.5,.62]:b.rod(o+Vector3.UP*high*y,o+Vector3.UP*(high*y+.3),.87,PAINT[0] if y<.6 else PAINT[1],10,-1.,false)
	b.rod(o+Vector3.UP*(high-.8),o+Vector3.UP*high,.74,PAINT[2],10,1.2)
	b.box(o+Vector3.UP*(high+.2),Vector3(2.3,.44,2.3),SANDSTONE[2])

# Piramit: basamaklı ya da düz yüzlü, ucu altın.
static func pyramid(c,q:Rect2,high:float,steps:bool):
	var rng=c.rng
	var o=L.xyz(q.get_center(),-1.)
	var b=c.batch()
	var h=high+1.
	var half=minf(q.size.x,q.size.y)*.5
	var rows=maxi(6,int(h/1.15)) if not steps else 6
	for i in rows:
		var u=i/float(rows)
		var w=(half*(1.-u))*2.
		var tall=h/rows
		var col=SANDSTONE[i%3]*rng.randf_range(.95,1.04)
		if i<rows-1 or steps:
			b.box(o+Vector3.UP*(i+.5)*tall,Vector3(w,tall,w),col)
			if not steps or w>4.:
				var n=int(w/2.4)
				for k in n:
					if rng.randf()<.5:b.box(o+Vector3((k+.5)*w/n-w*.5,(i+.5)*tall,w*.5+.01),Vector3(.08,tall*.9,.05),col*.8)
				if rng.randf()<.5:b.box(o+Vector3(rng.randf_range(-.4,.4)*w,(i+.5)*tall,w*.5),Vector3(1.7,tall*.98,.3),SANDSTONE[3]*.95)
		else:b.rod(o+Vector3.UP*i*tall,o+Vector3.UP*(h+.4),w*.76,PAINT[2]*1.05,4,.05)
	if steps:
		# Önünde merdiven ve kapı, tepesinde sunak.
		for i in rows*3:
			var u=i/float(rows*3)
			b.box(o+Vector3(0.,h*(u+.5/(rows*3)),half*(1.-u)+.5),Vector3(3.2,h/(rows*3)+.1,1.6),SANDSTONE[2])
		b.box(o+Vector3.UP*(h+1.),Vector3(3.6,2.,3.),SANDSTONE[0])
		b.box(o+Vector3(0.,h+.9,1.52),Vector3(1.2,1.6,.1),Kit.DARK)
		b.box(o+Vector3.UP*(h+2.1),Vector3(4.4,.4,3.8),PAINT[1])
	else:
		b.box(o+Vector3(0.,2.4,half-1.),Vector3(4.4,3.2,3.4),SANDSTONE[2])
		b.box(o+Vector3(0.,2.2,half+.72),Vector3(1.8,2.6,.1),Kit.DARK)
		b.box(o+Vector3(0.,4.2,half-.8),Vector3(5.2,.5,3.8),PAINT[0])
	b.put(c,c.objects)

# Tapınak kapısı: iki eğik pilon, oturan heykeller, sütunlu avlu.
static func temple(c,q:Rect2,high:float):
	var rng=c.rng
	var o=L.xyz(q.get_center(),-.1)
	var b=c.batch()
	b.box(o+Vector3.UP*.1,Vector3(25.,.5,16.),SANDSTONE[3])
	for s in [-1.,1.]:
		var p=o+Vector3(s*7.,0.,2.)
		for i in 7:
			var u=i/7.
			b.box(p+Vector3.UP*high*(u+.0714),Vector3(8.4*(1.-.16*u),high/7.,3.4*(1.-.3*u)),SANDSTONE[i%2])
		b.box(p+Vector3.UP*(high+.3),Vector3(7.8,.6,3.),PAINT[0])
		# Kabartmalar.
		for i in 3:
			for k in 3:
				var g=p+Vector3((k-1)*2.,high*(.24+.24*i),1.75-.17*high*(.24+.24*i)/high*3.)
				b.box(g,Vector3(.5,1.1,.1),PAINT[(i+k)%3])
				b.box(g+Vector3(0.,.8,0.),Vector3(.36,.36,.1),PAINT[(i+k)%3])
		statue(b,o+Vector3(s*3.6,.3,5.2))
		b.rod(p+Vector3(s*2.6,0.,2.),p+Vector3(s*2.6,high+2.4,1.),.1,Color("8a6846"),5)
		b.box(p+Vector3(s*2.6+.7,high+1.7,1.),Vector3(1.4,1.,.05),PAINT[1])
	b.box(o+Vector3(0.,high*.66,2.),Vector3(6.4,1.4,2.6),SANDSTONE[2])
	b.box(o+Vector3(0.,high*.66,3.34),Vector3(3.,.5,.1),PAINT[2])
	for i in 3:
		for s in [-1.,1.]:column(b,o+Vector3(s*4.,.3,-1.4-i*2.6),minf(5.6,high*.6),i<2,rng)
	b.put(c,c.objects)
	for s in [-1.,1.]:c.light(o+Vector3(s*4.,2.6,8.),Color(1.,.66,.34))

static func statue(b,o:Vector3):
	var col=SANDSTONE[2]
	b.box(o+Vector3(0.,.8,-.3),Vector3(1.9,1.6,2.),SANDSTONE[3])
	b.box(o+Vector3(0.,.9,.8),Vector3(1.4,1.8,.5),col)
	b.box(o+Vector3(0.,1.8,.3),Vector3(1.6,.5,1.5),col)
	b.box(o+Vector3(0.,2.8,-.4),Vector3(1.7,1.7,.9),col)
	b.box(o+Vector3(0.,4.1,-.3),Vector3(.8,.9,.8),col*1.04)
	b.box(o+Vector3(0.,4.2,-.45),Vector3(1.4,1.1,.7),PAINT[0])
	b.box(o+Vector3(0.,4.85,-.3),Vector3(.9,.4,.8),PAINT[2])

# Yatan aslan heykeli.
static func sphinx(c,q:Rect2):
	var o=L.xyz(q.get_center(),-.2)
	var b=c.at(q.get_center())
	var col=SANDSTONE[0]
	b.box(o+Vector3.UP*.4,Vector3(20.,.9,7.),SANDSTONE[3])
	b.box(o+Vector3(-1.6,2.4,0.),Vector3(12.,3.2,4.),col)
	b.box(o+Vector3(-6.6,2.2,0.),Vector3(3.6,3.,5.),col*.96)
	for s in [-1.,1.]:
		b.box(o+Vector3(6.4,1.4,s*1.6),Vector3(6.,1.1,1.3),col*1.03)
		b.box(o+Vector3(-7.,1.4,s*2.6),Vector3(4.,1.1,1.1),col)
	b.box(o+Vector3(4.,3.4,0.),Vector3(2.8,3.4,3.6),col)
	b.box(o+Vector3(4.6,6.,0.),Vector3(2.,2.2,1.9),col*1.06)
	b.box(o+Vector3(4.,5.9,0.),Vector3(1.8,2.8,3.4),PAINT[2])
	for i in 4:b.box(o+Vector3(4.,4.9+i*.6,0.),Vector3(1.86,.2,3.46),PAINT[0])
	for s in [-1.,1.]:b.box(o+Vector3(5.62,6.3,s*.45),Vector3(.06,.24,.4),Kit.DARK)
	b.box(o+Vector3(5.7,5.7,0.),Vector3(.3,.6,.3),col*.9)
	for i in 5:b.box(o+Vector3(-6.+i*2.2,2.6,2.02),Vector3(.1,2.4,.05),col*.8)

# Kazı yeri: ip çevrili çukur, çadırlar, sandıklar, arazi arabası.
static func dig(c,q:Rect2):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	for i in 2:Kit.tent(b,o+Vector3(-3.6+i*4.4,0.,-2.6),Basis.IDENTITY,Vector3(3.8,2.,3.4),Color("e3d3a8") if i==0 else Color("c9b27a"))
	b.box(o+Vector3(-1.6,.04,2.4),Vector3(6.4,.08,3.6),Color("8a6540"))
	for i in 3:b.box(o+Vector3(-3.6+i*2.,.2,2.2),Vector3(1.1,.34,.8),SANDSTONE[i],Basis(Vector3.UP,i*.6))
	for x in [-1.,1.]:
		for z in [-1.,1.]:b.rod(o+Vector3(-1.6+x*3.3,0.,2.4+z*1.9),o+Vector3(-1.6+x*3.3,.9,2.4+z*1.9),.05,Color("7d5b3f"),5)
		b.rod(o+Vector3(-1.6+x*3.3,.8,.5),o+Vector3(-1.6+x*3.3,.8,4.3),.025,Color("e8e4da"),3)
		b.rod(o+Vector3(-4.9,.8,2.4+x*1.9),o+Vector3(1.7,.8,2.4+x*1.9),.025,Color("e8e4da"),3)
	Kit.car(b,o+Vector3(4.6,0.,1.6),Basis(Vector3.UP,1.3),Color("b9a878"),rng)
	for i in 4:b.box(o+Vector3(4.+(i%2)*.9,.32+.6*int(i/2.),-2.4),Vector3(.8,.56,.7),Color("9a7550"))
	for i in 3:c.person(o+Vector3(-4.+i*2.4,0.,4.9),Basis(Vector3.UP,i))
	c.light(o+Vector3(0.,2.4,1.),Color(1.,.76,.44))

# Yıkık duvarlar, dikilitaş, devrik sütunlar.
static func rubble(c,q:Rect2,room:float):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center(),-.2)
	var roll=rng.randf()
	if roll<.3 and room>7.:
		var high=minf(room-1.,9.)
		b.box(o+Vector3.UP*.5,Vector3(2.8,1.,2.8),SANDSTONE[3])
		b.rod(o+Vector3.UP*1.,o+Vector3.UP*high,1.05,SANDSTONE[2],4,.66)
		b.rod(o+Vector3.UP*high,o+Vector3.UP*(high+.9),.66,PAINT[2],4,.04)
		for i in 4:b.box(o+Vector3(0.,2.+i*1.4,.74-.05*i),Vector3(.5,.7,.06),PAINT[i%2])
	elif roll<.7:
		var n=int(q.size.x/1.5)
		var high=minf(room,3.6)
		for i in n:
			var h=high*clampf(.3+.7*absf(sin(i*1.3+q.position.x)),.2,1.)
			for y in ceili(h/.7):b.box(o+Vector3((i+.5)*1.5-q.size.x*.5+.3*(y%2),y*.7+.35,0.),Vector3(1.44,.66,1.1),SANDSTONE[(i+y)%4])
	else:
		for i in 3:
			var p=o+Vector3(rng.randf_range(-.3,.3)*q.size.x,.8,(i-1)*2.)
			var x=Vector3(cos(i*.8),0.,sin(i*.8))
			b.rod(p-x*1.4,p+x*1.4,.76,SANDSTONE[i],10)
		if room>4.:column(b,o+Vector3(q.size.x*.3,0.,-q.size.y*.2),minf(room-1.,4.),false,rng)
