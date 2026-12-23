extends "res://world/sights.gd"
# What belongs to the streets and the yards of a city: the green and the tram line in the
# middle of the boulevard, roundabouts, footbridges, kiosks, pools, tanks and silos. Local x
# runs along the street, z across it. world/city.gd says where; each chunk builds its own.
const KERB:=Color("a39d90")
const GRASS:=Color("66803f")
const RAIL:=Color("6b5a4c")

static func set_down(chunk,_town:Dictionary,o:Dictionary,at:Vector2,angle:float):
	var road=L.road_at(at)
	var street=o.kind in ["median","rails","island","tram","stop","overpass"]
	# On the water, on a bank, or where a road from outside comes through there is nothing.
	if L.dist(at)<7. or not street and absf(road[0])<6.4:return
	if street and (road[7]!=0. or road[1]!=L.PAVING):return
	# Where a slope or the shore cut a street off there is nothing to go around.
	if o.kind=="island" and range(4).filter(func(k):return absf(L.road_at(at+Vector2.from_angle(angle+k*PI*.5)*13.)[0])<4.).size()<3:return
	var room={"silo":4.2,"tank":4.6,"stack":2.2,"boxes":4.6,"pool":4.4}.get(o.kind,0.)
	if room>0.:
		for f in chunk.footprints:
			var v=(at-f[0]).rotated(-f[1]).abs()
			if v.x<f[2]+room and v.y<f[3]+room:return
		for q in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:if absf(L.y(at+q*room*.7)-L.y(at))>.9 or absf(L.road_at(at+q*room*.7)[0])<6.2:return
	var rng=RandomNumberGenerator.new()
	rng.seed=o.seed
	var v=new(chunk,at,angle)
	v.b.tag=Vector2(5.,.25+.4*Decay.condition_at(at))
	match o.kind:
		"median":v.median(o,rng)
		"rails":v.rails(o,rng)
		"stop":v.halt(o,rng)
		"tram":v.tram(rng)
		"island":v.island(o,rng)
		"overpass":v.overpass(rng)
		"kiosk":v.kiosk(rng)
		"ambulance":v.car(0,0,IVORY*.92,"med")
		"stall":
			if not covered(chunk,at,1.7):Lots.stall(v.b,rng,Vector3.ZERO,Color(["b5483a","c9a24a","5f7f86","7a8a55","d8cfb8"][rng.randi_range(0,4)]),rng.randf()<.45)
		"pool":v.pool(rng)
		"pond":v.pond(rng)
		"silo":v.silo(rng)
		"tank":v.tank(rng)
		"stack":v.stack(rng)
		"boxes":v.boxes(rng)
	v.finish()
	if room>0.:chunk.footprints.append([at,angle,room,room])
	if o.kind=="tram":chunk.places.append(["long_coach",at,flank(at,angle,Vector2(6.4,1.4))])
	# Trees go to the chunk itself.
	if o.kind in ["median","island"] and o.what=="tree":
		chunk.rng.seed=o.seed
		chunk.grow(at,rng.randf_range(5.5,8.) if o.kind=="median" else rng.randf_range(8.,10.),Flora.BROAD,chunk.near(at)[2])
		chunk.solids.append(Vector3(at.x,at.y,.3 if o.kind=="median" else .45))

static func covered(chunk,at:Vector2,room:float)->bool:
	for f in chunk.footprints:
		var v=(at-f[0]).rotated(-f[1]).abs()
		if v.x<f[2]+room and v.y<f[3]+room:return true
	return false

# A flat patch laid on the ground at its four corners, drawn without a shadow of its own.
func strip(x0:float,z0:float,x1:float,z1:float,col:Color,lift:=.05):
	patch(x0,z0,x1,z1,col,lift)

# Green between two lanes, behind a kerb.
func median(o:Dictionary,rng:RandomNumberGenerator):
	var h=o.long*.5
	var w=o.wide*.5
	var top=.17
	strip(-h,-w+.2,h,w-.2,GRASS*rng.randf_range(.9,1.08),top)
	for s in [-1.,1.]:
		var z0=s*w-(.2 if s>0. else 0.)
		strip(-h,z0,h,z0+.2,KERB,top+.02)
		# Its side, down to the road.
		var a=Vector3(-h,ground_at(-h,s*w),s*w)
		var c=Vector3(h,ground_at(h,s*w),s*w)
		if s>0.:b.quad(a-Vector3.UP*.05,c-Vector3.UP*.05,c+Vector3.UP*(top+.02),a+Vector3.UP*(top+.02),KERB*.85)
		else:b.quad(c-Vector3.UP*.05,a-Vector3.UP*.05,a+Vector3.UP*(top+.02),c+Vector3.UP*(top+.02),KERB*.85)
	match o.what:
		"hedge":
			var from=b.verts.size()
			b.tag.x=Flora.LAWN
			box(0,.55,0,o.long*.86,.95,.9,Color("3f5f32")*rng.randf_range(.86,1.12))
			b.tag.x=5.
			loose(from,"hedge",0.,0.,[[-h*.55,0.,.5],[0.,0.,.5],[h*.55,0.,.5]],1.)
		"bed":
			for k in 6:weed(rng.randf_range(-h,h)*.8,top,rng.randf_range(-1.,1.),rng,rng.randf_range(1.2,2.4))
			for k in 5:box(rng.randf_range(-h,h)*.8,top+.25,rng.randf_range(-1.,1.),.3,.3,.3,Color(["b5483a","d9a13b","c98fa0"][k%3]))
		"lamp":
			var from=b.verts.size()
			b.rod(Vector3(0,0,0),Vector3(0,7.2,0),.09,Color("4a4e50"),5,.06)
			for s in [-1.,1.]:
				b.rod(Vector3(0,7.1,0),Vector3(0,7.5,s*2.2),.05,Color("4a4e50"),4)
				box(0,7.48,s*2.3,.28,.12,.7,Color("cfc9b4"))
			loose(from,"light",0.,0.,[[0.,0.,.2]],7.)
	if rng.randf()<.5:weed(rng.randf_range(-h,h)*.8,top,w*.7*(1. if rng.randf()<.5 else -1.),rng,1.3)

# Two tracks in the grass, the wire above them long down.
func rails(o:Dictionary,rng:RandomNumberGenerator):
	var h=o.long*.5
	strip(-h,-3.1,h,3.1,(GRASS*rng.randf_range(.96,1.)).lerp(Color("8a8272"),.25) if o.grass else Color("77736b"),.05)
	for t in [-1.6,1.6]:
		for s in [-.72,.72]:strip(-h,t+s-.06,h,t+s+.06,RAIL,.085)
	if o.grass:
		for s in [-1.,1.]:strip(-h,s*3.1-.12,h,s*3.1+.12,KERB,.08)
		for k in 2:if rng.randf()<.6:weed(rng.randf_range(-h,h),.05,rng.randf_range(-2.8,2.8),rng,rng.randf_range(.8,1.7))
	if o.post:
		var from=b.verts.size()
		b.rod(Vector3.ZERO,Vector3(0,6.2,0),.1,Color("3f5a4a"),6)
		box(0,5.7,0,.08,.1,4.6,Color("3f5a4a"))
		for s in [-1.,1.]:b.rod(Vector3(0,5.2,0),Vector3(0,5.66,s*1.4),.03,Color("3f5a4a"),3)
		# A length of wire still hangs from some.
		if rng.randf()<.5:b.rod(Vector3(0,5.6,1.6),Vector3(rng.randf_range(1.,2.4),.3,2.2),.02,DARK_,3,-1.,false)
		loose(from,"light",0.,0.,[[0.,0.,.22]],6.)

const DARK_:=Color("22262a")

func halt(o:Dictionary,rng:RandomNumberGenerator):
	strip(-3.,-.95,3.,.95,Color("a39d90"),.13)
	strip(-3.,-.95,3.,-.7,Color("c9a03c"),.14)
	if o.roof:
		var from=b.verts.size()
		Street.shelter(b)
		loose(from,"shelter",0.,0.,[[-1.9,0.,.35],[1.9,0.,.35]],2.7)
	elif rng.randf()<.6:Lots.bench(b,Vector3(0,.1,.3))

func tram(rng:RandomNumberGenerator):
	var paint=Color(["a8392f","2f6077","b08a3a","4f7a55"][rng.randi_range(0,3)])*rng.randf_range(.75,.95)
	for part in 2:
		var x=(part-.5)*6.5
		box(x,.95,0,6.25,1.1,2.3,paint)
		box(x,2.05,0,6.2,1.15,2.24,Color("cfc9b8")*.85)
		b.tag.x=0.
		for s in [-1.,1.]:
			for k in 4:box(x-2.25+k*1.5,2.05,s*1.13,1.24,.86,.05,Color("2b353a") if rng.randf()<.7 else Color("5d6b70"))
			# Doors, one torn open.
			box(x+.75*(1. if part==0 else -1.),1.55,s*1.17,1.1,2.05,.05,DARK_ if rng.randf()<.4 else paint*.8)
		b.tag.x=5.
		box(x,2.72,0,6.3,.24,2.34,paint*.9)
		box(x,2.95,0,3.2,.3,1.5,Color("8b8d88"))
		for w in [-2.,2.]:box(x+w,.32,0,1.4,.5,2.,DARK_)
	box(0,1.6,0,.5,2.2,2.,DARK_)
	b.rod(Vector3(-3.,3.,0),Vector3(-1.6,4.1,0),.04,DARK_,4)
	for s in [-1.,1.]:box(s*6.4,2.1,0,.14,1.,1.9,Color("2b353a"))
	for k in 6:hit(-5.2+k*2.08,0.,1.25,3.1)
	if rng.randf()<.6:weed(rng.randf_range(-5.,5.),0.,1.5,rng,1.8)

func island(o:Dictionary,rng:RandomNumberGenerator):
	var r:float=o.wide
	var n=20
	for k in n:
		var u=Vector2.from_angle(-k*TAU/n)
		var v=Vector2.from_angle(-(k+1)*TAU/n)
		var at=func(q:Vector2,lift:float)->Vector3:return Vector3(q.x,ground_at(q.x,q.y)+lift,q.y)
		b.quad(at.call(u*r,-.05),at.call(v*r,-.05),at.call(v*r,.2),at.call(u*r,.2),KERB if k%2==0 else Color("c9c1ae"))
		b.quad(at.call(u*r,.2),at.call(v*r,.2),at.call(v*(r-.3),.22),at.call(u*(r-.3),.22),KERB)
		b.tri(at.call(u*(r-.3),.22),at.call(v*(r-.3),.22),Vector3(0,.5,0),GRASS*(.95+.05*(k%2)))
	match o.what:
		"tree":pass
		"bed":
			for ring in 2:
				for k in 9+ring*5:
					var q=Vector2.from_angle(k*TAU/(9+ring*5))*(1.3+ring*1.1)
					box(q.x,.62,q.y,.5,.4,.5,Color(["b5483a","d9a13b","7a8f4a","c98fa0"][(k+ring)%4])*rng.randf_range(.8,1.05))
			hit(0,0,1.2,.8)
		_:
			var from=b.verts.size()
			Lots.piece(b,o.what,rng,Color("b7ab93"),Decay.condition_at(p))
			b.place(from,Vector3.ZERO,Basis.IDENTITY,Vector3.UP*.4)
			hit(0,0,1.85 if o.what=="fountain" else 1.3,2.4)
	for k in 6:
		var q=Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(.45,.85)*r
		weed(q.x,.3,q.y,rng,rng.randf_range(1.,2.))

# A footbridge over an avenue; one of its stairs has come down.
func overpass(rng:RandomNumberGenerator):
	var side=9.9
	var high=5.3
	for s in [-1.,1.]:
		for x in [0.,10.]:
			var q=p+Vector2(x,s*side).rotated(yaw)
			if absf(L.road_at(q)[0])<5. or covered(chunk,q,.8):return
	var steel=Color(["4f6f7a","8a4a3a","6f7a55"][rng.randi_range(0,2)])*.9
	var deck=Color("8d8a83")
	box(0,high,0,2.2,.22,side*2.+2.,deck)
	for x in [-1.05,1.05]:
		box(x,high+1.15,0,.08,.08,side*2.+2.,steel)
		box(x,high-.2,0,.16,.5,side*2.+2.,steel)
		for k in 17:box(x,high+.6,-side-.9+k*(side*2.+1.8)/16.,.07,1.1,.07,steel)
	# A banner nobody took down.
	if rng.randf()<.7:
		b.tag.x=0.
		box(1.16,high+.45,rng.randf_range(-3.,3.),.04,1.2,5.5,Color("d8d0be")*.9,Basis(Vector3.RIGHT,rng.randf_range(-.05,.12)))
		b.tag.x=5.
	var gone=rng.randi_range(0,3)
	for s in [-1.,1.]:
		for x in [-.8,.8]:
			box(x,high*.5,s*side,.3,high+1.,.3,steel)
			hit(x,s*side,.3,5.)
		if gone==int(s>0.):
			for k in 5:box(rng.randf_range(2.,8.),.2+ground_at(4.,s*side),s*side+rng.randf_range(-.6,.6),1.6,.16,1.5,deck,Basis(Vector3(rng.randf(),1.,0).normalized(),rng.randf_range(-.6,.6)))
			hit(4.,s*side,1.,.7)
			continue
		var foot=ground_at(9.6,s*side)
		var n=14
		for k in n:
			var t=(k+.5)/n
			box(lerpf(1.1,9.6,t),lerpf(high,foot+.1,t),s*side,8.5/n+.06,.14,1.7,deck)
		for z in [-.85,.85]:
			var from=Vector3(1.1,high+.95,s*side+z)
			var to=Vector3(9.6,foot+1.,s*side+z)
			b.rod(from,to,.04,steel,4)
			b.rod(from-Vector3.UP*1.05,to-Vector3.UP*1.05,.09,steel,4)
			for k in 5:b.rod(from.lerp(to,k*.25),from.lerp(to,k*.25)-Vector3.UP,.03,steel,3)
		for k in 5:hit(3.4+k*1.5,s*side,.85,lerpf(high,foot+.3,(2.3+k*1.5)/8.5)-foot+.6)

func kiosk(rng:RandomNumberGenerator):
	var paint=Color(["3d6b45","2f6077","8a3a2c","b08a3a"][rng.randi_range(0,3)])*rng.randf_range(.8,1.)
	var from=b.verts.size()
	box(0,1.25,0,2.3,2.5,1.9,paint)
	box(0,2.6,.15,2.7,.16,2.5,paint*.75)
	b.tag.x=0.
	box(0,1.5,.96,1.8,1.,.05,DARK_ if rng.randf()<.6 else Color("8d9292"))
	box(0,1.,1.1,2.,.08,.36,Color("cfc9b4"))
	b.tag.x=5.
	loose(from,"shed",0.,0.,[[-.5,0.,1.],[.5,0.,1.]],2.6)
	for k in 4:bag(rng.randf_range(-1.6,1.6),rng.randf_range(1.2,2.2),Color("c9c2b2")*rng.randf_range(.7,1.))

func pool(rng:RandomNumberGenerator):
	var w=rng.randf_range(3.2,4.2)
	strip(-w-1.1,-3.1,w+1.1,3.1,Color("b9ac92"),.07)
	strip(-w-.2,-2.2,w+.2,2.2,Color("d6d2c6"),.12)
	var low=rng.randf()<.5
	# Rain water gone green, or an empty basin with leaves in it.
	strip(-w,-2.,w,2.,Color("4a5f3c") if not low else Color("7fa3a6")*.8,.14)
	if low:for k in 8:strip(rng.randf_range(-w,w-.8),rng.randf_range(-1.9,1.3),0.,0.,Color("7a5a35"),.15) if false else weed(rng.randf_range(-w,w)*.8,.1,rng.randf_range(-1.6,1.6),rng,.7)
	else:for k in 5:weed(rng.randf_range(-w,w)*.9,.1,rng.randf_range(-1.8,1.8),rng,.9)
	for s in [-.25,.25]:b.rod(Vector3(w-.3,.1,s),Vector3(w-.3,1.,s),.03,Color("c8ccd0"),4)
	for k in 2:
		box(-w*.5+k*1.6,.35,-2.7,.7,.1,1.7,Color("e4ddcc"),Basis(Vector3.RIGHT,.05))
		box(-w*.5+k*1.6,.6,-3.35,.7,.1,.7,Color("e4ddcc"),Basis(Vector3.RIGHT,.9))

# Rain keeps it full; reeds have taken its edge.
func pond(rng:RandomNumberGenerator):
	var n=12
	var rim=[]
	var low=INF
	for k in n:
		var q=Vector2.from_angle(-k*TAU/n)*(5.6+1.1*sin(k*1.7+rng.randf()*.6))
		rim.append(q)
		low=minf(low,ground_at(q.x,q.y))
	for k in n:
		if ground_at(rim[k].x,rim[k].y)-low>.55:return
	for k in n:low=maxf(low,ground_at(rim[k].x*.5,rim[k].y*.5))
	var level=maxf(low,ground_at(0.,0.))+.07
	for k in n:
		var a:Vector2=rim[k]
		var c:Vector2=rim[(k+1)%n]
		var at=func(q:Vector2,y:float)->Vector3:return Vector3(q.x,y,q.y)
		b.tri(at.call(a,level),at.call(c,level),Vector3(0,level,0),Color("3f5f58"))
		b.tri(at.call(a*.62,level+.012),at.call(c*.62,level+.012),Vector3(0,level+.012,0),Color("35544f"))
		# The bank: stones, and grass behind them.
		b.quad(at.call(a*1.12,ground_at(a.x*1.12,a.y*1.12)+.02),at.call(c*1.12,ground_at(c.x*1.12,c.y*1.12)+.02),at.call(c*.99,level+.02),at.call(a*.99,level+.02),Color("8a7f68")*(.92+.08*(k%2)))
		var s=rng.randf_range(.35,.7)
		box(a.x*1.03,level+.08,a.y*1.03,s*1.3,s*.7,s,Color("9a958a")*rng.randf_range(.85,1.08),Basis(Vector3.UP,rng.randf()*3.))
		if rng.randf()<.6:
			for j in 3:weed(a.x*.93+rng.randf_range(-.5,.5),level+.2,a.y*.93+rng.randf_range(-.5,.5),rng,rng.randf_range(1.5,2.6))
	for k in 7:
		var q=Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(1.,4.2)
		b.box(Vector3(q.x,level+.025,q.y),Vector3(.5,.02,.45),Color("5f8a45")*rng.randf_range(.85,1.1),Basis(Vector3.UP,rng.randf()*3.))

func silo(rng:RandomNumberGenerator):
	var col=Color(["a7a59c","b9b3a2","8d9496"][rng.randi_range(0,2)])
	var many=rng.randi_range(1,3)
	for k in many:
		var x=(k-(many-1)*.5)*3.2
		var h=rng.randf_range(8.5,11.)
		b.rod(Vector3(x,-.4,0),Vector3(x,h,0),1.5,col*rng.randf_range(.92,1.05),10)
		b.rod(Vector3(x,h,0),Vector3(x,h+1.1,0),1.55,col*.85,10,.3)
		for j in 4:b.rod(Vector3(x,1.5+j*2.1,0),Vector3(x,1.62+j*2.1,0),1.55,Color("7d4527").lerp(col,.5),10,-1.,false)
		hit(x,0.,1.55,8.)
	b.rod(Vector3(-many*1.6,0,1.7),Vector3(-many*1.6,9.,1.7),.05,Color("6b6f6d"),4)
	for k in 5:weed(rng.randf_range(-4.,4.),0.,rng.randf_range(1.6,2.8),rng,1.7)

func tank(rng:RandomNumberGenerator):
	var col=Color(["cfc9b8","9aa5a8","b08a5a"][rng.randi_range(0,2)])*.95
	if rng.randf()<.5:
		b.rod(Vector3(0,-.4,0),Vector3(0,4.4,0),3.4,col,14)
		b.rod(Vector3(0,4.4,0),Vector3(0,5.,0),3.4,col*.9,14,.4)
		b.rod(Vector3(3.42,.3,0),Vector3(3.42,4.6,0),.06,Color("6b6f6d"),4)
		for k in 7:
			var q=Vector2.from_angle(k*TAU/7.)*2.
			hit(q.x,q.y,1.5,4.)
	else:
		for z in [-1.7,1.7]:
			b.rod(Vector3(-3.4,1.7,z),Vector3(3.4,1.7,z),1.1,col,10)
			for x in [-2.2,2.2]:box(x,.4,z,.4,1.2,1.8,CONCRETE_)
			for x in [-2.4,-.8,.8,2.4]:hit(x,z,1.1,2.8)
	for k in 5:weed(rng.randf_range(-4.2,4.2),0.,rng.randf_range(-4.2,4.2),rng,1.6)

func stack(rng:RandomNumberGenerator):
	var brick=Color("9a5440")*rng.randf_range(.9,1.05)
	box(0,1.,0,3.4,2.6,3.4,brick*.9)
	var h=rng.randf_range(15.,18.)
	b.rod(Vector3(0,2.,0),Vector3(0,h,0),1.25,brick,10,.75)
	for k in 2:b.rod(Vector3(0,h-1.6-k*2.6,0),Vector3(0,h-.6-k*2.6,0),.86+k*.09,Color("d8d0be"),10,.83+k*.09,false)
	b.rod(Vector3(0,h,0),Vector3(0,h+.02,0),.6,DARK_,10)
	hit(0,0,2.,2.3)

# Containers, one upon the other, a door hanging open.
func boxes(rng:RandomNumberGenerator):
	var z=-1.6
	for row in 2:
		for up in (2 if rng.randf()<.4 else 1):
			var col=Color(["8a3a2c","2f5f6f","a87a35","5f6f55","6f7a80"][rng.randi_range(0,4)])*rng.randf_range(.8,1.)
			var x=rng.randf_range(-.6,.6)
			b.tag.x=5.
			box(x,1.3+up*2.6,z,6.1,2.5,2.4,col)
			for k in 9:box(x-2.7+k*.675,1.3+up*2.6,z+1.21,.12,2.3,.05,col*.8)
			box(x+3.07,1.3+up*2.6,z,.05,2.3,2.2,col*.85 if rng.randf()<.6 else DARK_)
			if up==0:for k in 3:hit(x-2.+k*2.,z,1.25,2.6)
		z+=3.2
	for k in 4:weed(rng.randf_range(-4.,4.),0.,rng.randf_range(-3.6,3.6),rng,1.6)
