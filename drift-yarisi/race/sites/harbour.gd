extends RefCounted
# Liman: konteyner yığınları, rıhtım, vinçler.
static func container(b,p:Vector3,turn:Basis,col:Color):
	b.box(p+Vector3.UP*1.3,Vector3(6.06,2.55,2.42),col,turn)
	# Oluklu sac: ince dik şeritler.
	for i in 9:
		for s in [-1.,1.]:b.box(p+turn*Vector3(-2.7+i*.675,1.3,s*1.23),Vector3(.3,2.2,.05),col*.84,turn)
	for i in 7:b.box(p+turn*Vector3(-2.6+i*.866,2.59,0.),Vector3(.32,.04,2.2),col*.9,turn)
	for s in [-1.,1.]:b.box(p+turn*Vector3(3.05,1.3,s*.55),Vector3(.05,2.3,.9),col*1.1,turn)

static func build(c):
	var data=c.data
	var track=c.track
	var rng=c.rng
	var paints=[Color("b8412f"),Color("2f6a8f"),Color("d08a2c"),Color("3f7f5f"),Color("8d8f92"),Color("6f3f6a"),Color("c9c4b4"),Color("294f78")]
	var cells={}
	var area=track.box.grow(44.)
	var y=area.position.y
	while y<area.end.y:
		var x=area.position.x
		while x<area.end.x:
			var p=Vector2(x,y)
			x+=7.
			if track.shore(p)<12.:continue
			# Aralarında yürünecek yollar kalır.
			var lane=int(floorf(x/7.))%5==0 or sin(p.x*.05+2.)*sin(p.y*.061)>.42
			if lane or rng.randf()<.16:continue
			var high=1+int(rng.randf()<.62)+int(rng.randf()<.3)
			var fits=0
			for h in range(high,0,-1):
				var good=c.empty(p,3.5)
				for o in [Vector2(-3.,-1.3),Vector2(3.,-1.3),Vector2(-3.,1.3),Vector2(3.,1.3)]:good=good and c.clear_of(p+o,h*2.6+.4) and track.beyond(p+o)>1.6
				if good:
					fits=h
					break
			if fits==0:continue
			for h in fits:
				var b=c.at(p)
				var from=b.tag
				b.tag=Vector2(5.,rng.randf_range(.3,.75))
				var turn=Basis(Vector3.UP,rng.randf_range(-.03,.03)+(PI if rng.randf()<.5 else 0.))
				container(b,Vector3(p.x+rng.randf_range(-.15,.15),h*2.62,p.y),turn,paints[rng.randi()%paints.size()])
				b.tag=from
		y+=3.1
	# Lambalar yolun iki yanında sırayla.
	c.lamps(25.)
	var b=c.batch()
	# Rıhtım: kenar taşı, babalar, vinçler.
	var from_x=track.box.position.x-40.
	var to_x=track.box.end.x+40.
	var x=from_x
	while x<to_x:
		b.box(Vector3(x,-.3,data.sea-.1),Vector3(5.96,.9,.9),Color("a5a39b"))
		if int(x/6.)%2==0:
			b.rod(Vector3(x,.1,data.sea+1.1),Vector3(x,.62,data.sea+1.1),.22,Color("2b2d31"),8,.3)
		x+=6.
	b.put(c,c.objects)
	# Vincin güney ayağı yola basmasın: yer açılana kadar rıhtım boyunca kayar.
	for x0 in [-84.,0.,84.]:
		for k in 14:
			var at=x0+ceilf(k*.5)*4.*(1. if k%2==0 else -1.)
			if at<from_x+6. or minf(track.beyond(Vector2(at-4.,data.sea+5.6)),track.beyond(Vector2(at+4.,data.sea+5.6)))<.8:continue
			crane(c,Vector3(at,0.,data.sea+2.6))
			break

static func crane(c,at:Vector3):
	var b=c.batch()
	var col=Color("d9772b")
	for s in [-1.,1.]:
		for z in [-3.,3.]:
			b.box(at+Vector3(s*4.,5.,z),Vector3(.6,10.,.6),col)
			b.box(at+Vector3(s*4.,.4,z),Vector3(1.4,.8,.9),Color("33373c"))
		b.box(at+Vector3(s*4.,6.,0.),Vector3(.45,.45,6.4),col)
		b.box(at+Vector3(s*4.,10.1,-4.),Vector3(.6,.7,19.),col*.96)
	for z in [-12.,-3.,3.,5.]:b.box(at+Vector3(0.,10.1,z),Vector3(8.4,.5,.5),col*.9)
	b.box(at+Vector3(0.,11.2,3.4),Vector3(5.,2.,3.),Color("e4e0d4"))
	b.box(at+Vector3(1.,9.,-7.),Vector3(1.8,1.6,1.8),Color("4a525b"))
	b.put(c,c.objects)
