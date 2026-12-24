extends RefCounted
# Şehir merkezi: iki yanı bina dolu caddeler, vitrinler, neonlar, park etmiş arabalar.
const Kit=preload("res://world/kit.gd")
const L=preload("res://world/land.gd")
const Flora=preload("res://world/flora.gd")
const WALLS:=[Color("a86a4e"),Color("b98d6a"),Color("8f5a48"),Color("c7b08c"),Color("7d8690"),Color("a59c92"),Color("6e7f86"),Color("c49a7c"),Color("8b7a86")]
const COOL:=[Color("8c98a3"),Color("6f8290"),Color("a7adb0"),Color("5f6f7c"),Color("b3aca2")]
const NEON:=[["HOTEL",Color("ff5b6e")],["BAR",Color("41e0e8")],["CAFE",Color("ffb546")],["CINEMA",Color("ff6bd0")],["JAZZ",Color("a98bff")],["ARCADE",Color("4df0a0")],["DINER",Color("ff7a4a")],["RADIO",Color("ffd34d")],["BOOKS",Color("8fd0ff")],["TAXI",Color("ffcf3f")]]

static func build(c):
	var rng=c.rng
	var tall:float=c.data.get("skyline",24.)
	c.pack([[24.,16.],[18.,14.],[14.,12.],[10.,10.]],3.4,1.2,.9,func(q,room):
		var p=q.get_center()
		var want=lerpf(9.,tall,clampf(.5+.6*sin(p.x*.043+1.)*sin(p.y*.05+.4)+rng.randf_range(-.28,.3),0.,1.))
		var high=minf(want,room)
		if high<4.2:
			lot(c,q,room)
			return true
		house(c,q,high)
		return true)
	c.pack([[8.,8.],[6.,5.]],3.2,1.,.8,func(q,room):
		if room<3.6:return false
		house(c,q,minf(room,rng.randf_range(4.,11.)))
		return true)
	street(c)

static func house(c,q:Rect2,high:float):
	var rng=c.rng
	var p=q.get_center()
	var b=c.at(p)
	var style=Kit.FLATS
	if high>17.:style=[Kit.GLASS,Kit.OFFICE,Kit.FLATS][rng.randi()%3]
	elif rng.randf()<.62:style=Kit.SHOPS
	elif high<8.:style=Kit.BRICK
	var col=COOL[rng.randi()%COOL.size()] if style in [Kit.GLASS,Kit.OFFICE] else WALLS[rng.randi()%WALLS.size()]
	var at=L.xyz(p,-.2)
	var size=Vector3(q.size.x,high,q.size.y)
	var ad=style!=Kit.SHOPS and high>8. and size.x>12. and rng.randf()<.4
	Kit.block(b,at,size,col,style,rng,Basis.IDENTITY,[Color("736f70"),Color("8a8279"),Color("646b73"),Color("7f6358")][rng.randi()%4],not ad)
	if high>19. and not ad and rng.randf()<.7:
		# Kulenin üst kademesi.
		Kit.block(b,at+Vector3.UP*high,Vector3(size.x*.62,minf(6.,high*.25),size.z*.6),col*1.04,style,rng)
	var face=at+Vector3(0.,0.,q.size.y*.5)
	if style==Kit.SHOPS:
		# Tenteler ve tabela.
		var n=int(size.x/5.4)
		for i in n:
			var x=-size.x*.5+2.7+i*5.4
			var shade=[Color("b83a2e"),Color("2f6f62"),Color("d8a13a"),Color("34567a"),Color("e2dccc")][rng.randi()%5]
			b.box(face+Vector3(x,3.05,.55),Vector3(4.7,.1,1.25),shade,Basis(Vector3.RIGHT,.32))
			for k in 4:b.box(face+Vector3(x-1.75+k*1.17,3.09,.56),Vector3(.5,.1,1.27),Color("ece6d8"),Basis(Vector3.RIGHT,.32))
	if ad:
		# Dam üstünde büyük reklam.
		var m=Kit.MAKERS[rng.randi()%Kit.MAKERS.size()]
		Kit.board(b,at+Vector3(0.,high,size.z*.18),m,2.4,Basis.IDENTITY,.9,.55,true)
	elif rng.randf()<.7 and high>6.:
		var s=NEON[rng.randi()%NEON.size()]
		var k=minf(1.5,(size.x-1.)/Kit.width(s[0],1.))
		var y=rng.randf_range(4.6,maxf(4.7,high-1.4))
		b.box(face+Vector3(0.,y,.16),Vector3(Kit.width(s[0],k)+.7,k+.6,.2),Color("20232a"))
		Kit.words(b,s[0],face+Vector3(0.,y,.3),k,s[1],Basis.IDENTITY,.85)

# Bina sığmayan yer: küçük park ya da açık otopark.
static func lot(c,q:Rect2,room:float):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	if rng.randf()<.5 and room>1.8:
		b.box(o,Vector3(q.size.x,.12,q.size.y),Color("44474d"))
		var n=int(q.size.x/2.9)
		for i in n:
			b.box(o+Vector3(-q.size.x*.5+i*2.9+.1,.07,0.),Vector3(.12,.04,4.8),Color("d8d3c4"))
			if rng.randf()<.75:Kit.car(b,o+Vector3(-q.size.x*.5+i*2.9+1.5,.06,0.),Basis(Vector3.UP,PI*.5*(1. if rng.randf()<.5 else -1.)),Kit.COATS[rng.randi()%Kit.COATS.size()],rng)
		return
	var had=b.tag
	b.tag=Vector2(6.,rng.randf())
	b.box(o+Vector3.UP*.05,Vector3(q.size.x,.14,q.size.y),Color("55713f"))
	b.tag=had
	for i in 4:b.box(o+[Vector3(0,.12,q.size.y*.5),Vector3(0,.12,-q.size.y*.5),Vector3(q.size.x*.5,.12,0),Vector3(-q.size.x*.5,.12,0)][i],Vector3(q.size.x+.4 if i<2 else .4,.34,.4 if i<2 else q.size.y+.4),Color("a9a49a"))
	for i in 3:Kit.bench(b,o+Vector3(rng.randf_range(-.4,.4)*q.size.x,.1,rng.randf_range(-.36,.36)*q.size.y),Basis(Vector3.UP,rng.randi()%4*PI*.5))
	if room>4.4:
		for i in 3:c.grove.append(Vector2(o.x,o.z)+Vector2(rng.randf_range(-.36,.36),rng.randf_range(-.36,.36))*q.size)
	else:
		b.rod(o,o+Vector3.UP*.7,1.5,Color("a9a49a"),10)
		b.rod(o+Vector3.UP*.7,o+Vector3.UP*.74,1.3,Color("5fa6b8"),10)

static func street(c):
	var rng=c.rng
	var track=c.track
	c.lamps(24.,.95,6.6)
	# Köşelerde trafik ışığı, araları arabalar, ağaçlar, sokak eşyası.
	var last=-99.
	var m:float=track.first
	while m<track.last:
		var bend=absf(track.bend_at(m))
		if bend>.03 and m-last>40. and not track.on_deck(m,14.):
			last=m
			var s=1. if track.bend_at(m)<0. else -1.
			var t=c.spot(m-9.,s*(track.wall_at(m)+1.))
			var q=Vector2(t.origin.x,t.origin.z)
			if track.beyond(q)>.5:
				Kit.signal_(c.at(q),t.origin+Vector3.UP*.2,-t.basis.z*s)
				c.busy.append([q,.7])
		m+=1.
	c.along_road(6.2,2.15,func(p,out,_i):
		var q=Vector2(p.x,p.z)
		var b=c.at(q)
		var turn=Basis(Vector3.UP.cross(out),Vector3.UP,out)
		var roll=rng.randf()
		if roll<.5:
			if not c.empty(q,2.4) or track.beyond(q)<1.9:return
			Kit.car(b,p,turn if rng.randf()<.5 else turn*Basis(Vector3.UP,PI),Kit.COATS[rng.randi()%Kit.COATS.size()],rng)
			c.busy.append([q,2.5])
		elif roll<.72:
			if not c.empty(q,.8) or not c.clear_of(q,4.6):return
			b.box(p+Vector3.UP*.2,Vector3(1.5,.5,1.5),Color("9d978c"),turn)
			c.grove.append(q)
			c.busy.append([q,1.])
		elif roll<.9:
			if not c.empty(q,1.):return
			if roll<.8:Kit.bench(b,p,turn*Basis(Vector3.UP,PI))
			elif roll<.86:Kit.bin_(b,p,Color("3f5a4c"))
			else:
				b.rod(p,p+Vector3.UP*.7,.17,Color("c23a2c"),7)
				b.rod(p+Vector3.UP*.7,p+Vector3.UP*.85,.2,Color("a33024"),7,.08)
			c.busy.append([q,.9])
		elif c.empty(q,.6):
			# Buhar tüten ızgara.
			c.vents.append([p+Vector3.UP*.2,.5])
			b.box(p+Vector3.UP*.02,Vector3(1.1,.06,.8),Color("2b2d31"),turn),true)
	c.grow([[Flora.BROAD,Flora.USUAL],[Flora.BROAD,Flora.BIRCH]],3.8,5.2)
