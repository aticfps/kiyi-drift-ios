extends RefCounted
# Breakable things, built as data on a worker thread. settlement.place() makes the nodes.
# Each returns a spec: kind (house, pole, pile), batch in world space, ground point p,
# solids, and strength. Piles also carry the loose logs they collapse into.
const L=preload("res://world/land.gd")
const Batch=preload("res://world/batch.gd")
const Flora=preload("res://world/flora.gd")

static func turn(v:Vector2,yaw:float)->Vector2:
	return v.rotated(yaw)

# Small house facing along `yaw`. Snow lies on the roof in cold places.
static func house(rng:RandomNumberGenerator,p:Vector2,yaw:float,chill:float,town:bool)->Dictionary:
	var b=Batch.new()
	b.chill=chill
	var snow=chill>292.
	var wall=[Color("9e5040"),Color("bd9060"),Color("558582"),Color("d7c4a2"),Color("c9b28c"),Color("8f6b52")][rng.randi_range(0,5)]
	# Years of rain and sun: faded, greyed walls; moss in the roof.
	wall=wall.lerp(Color("85817a"),rng.randf_range(.25,.5))
	var trim=Color("fae7c6").lerp(Color("8f8a80"),.5)
	var dark=Color("342c2a")
	var at=Vector3.ZERO
	var floors=2 if town and rng.randf()<.45 else 1
	var top=.4+11*.28*floors
	# 0 standing but empty, 1 roof fallen in, 2 roofless shell.
	var ruin=0 if rng.randf()<.3 else (1 if rng.randf()<.6 else 2)
	var courses=11*floors
	var keep=courses if ruin==0 else courses-rng.randi_range(2,6)*(ruin)
	b.box(at+Vector3.UP*.03,Vector3(5.12,.65,4.12),Color("75706a"))
	for i in courses:
		var h=.4+i*.28
		for side in [-1,1]:
			for wall_axis in 2:
				var long=5. if wall_axis==0 else 3.65
				var col=wall*(.9+.1*(i%2)) if wall_axis==0 else wall*.84
				var lo=-long*.5
				var hi=long*.5
				if i>=keep:
					# Broken top of the wall: ragged courses, fewer the higher they go.
					if rng.randf()<float(i-keep+1)/float(courses-keep+1):continue
					lo=rng.randf_range(-long*.5,0.)
					hi=rng.randf_range(lo+.6,long*.5)
				var mid=(lo+hi)*.5
				if wall_axis==0:b.box(at+Vector3(mid,h,side*1.88),Vector3(hi-lo,.273,.19),col)
				else:b.box(at+Vector3(side*2.43,h,mid),Vector3(.19,.273,hi-lo),col)
	for f in floors:
		var y=1.91+f*3.08
		if y+.6>.4+keep*.28:continue
		for side in [-1,1]:
			for x in [-1.56,1.56]:
				b.box(at+Vector3(x,y,side*2.),Vector3(1.18,1.23,.09),trim)
				b.box(at+Vector3(x,y,side*2.06),Vector3(.99,1.04,.05),Color("263b42") if rng.randf()<.35 else Color("0d0d0f"))
				b.box(at+Vector3(x,y,side*2.1),Vector3(.055,1.,.05),trim)
	for side in [-1,1]:
		b.box(at+Vector3(0,1.31,side*2.),Vector3(.98,2.34,.13),dark if rng.randf()<.5 else Color("0d0d0f"))
		b.box(at+Vector3(side*2.52,1.65,0),Vector3(.12,1.26,1.32),trim)
		b.box(at+Vector3(side*2.60,1.65,0),Vector3(.1,1.11,1.12),Color("0d0d0f"))
		if ruin==0:
			b.tri(at+Vector3(side*2.49,top-.08,-2.),at+Vector3(side*2.49,top+1.44,0),at+Vector3(side*2.49,top-.08,2.),wall)
		if ruin==2:continue
		for j in 18:
			var rot=Basis(Vector3.RIGHT,side*.56)
			var y=top+.64
			if ruin==1:
				# The roof has fallen in: missing boards, the rest sagging into the house.
				if rng.randf()<.4:continue
				rot=Basis(Vector3.RIGHT,side*rng.randf_range(-.1,.5))*Basis(Vector3.FORWARD,rng.randf_range(-.15,.15))
				y=.4+keep*.28-rng.randf_range(.2,1.2)
			var tile=Color("664338")*(.92+.1*(j%2))
			tile=tile.lerp(Color("4f5a33"),rng.randf_range(0.,.6))
			b.box(at+Vector3(j*.325-2.76,y,side*1.22),Vector3(.33,.22,2.95),Color("e5f4fd") if snow else tile,rot)
	if ruin==0:b.box(at+Vector3(1.61,top+1.08,-.66),Vector3(.59,2.,.64),dark)
	else:
		# Fallen bricks and beams inside and round the walls.
		for k in 4+ruin*4:
			var q=Vector3(rng.randf_range(-3.2,3.2),0,rng.randf_range(-2.6,2.6))
			var size=Vector3(rng.randf_range(.3,1.),rng.randf_range(.15,.5),rng.randf_range(.3,.9))
			b.box(at+q+Vector3.UP*(.35+size.y*.3),size,wall*rng.randf_range(.75,.95),Basis(Vector3.UP,rng.randf_range(0.,TAU)))
	b.place(0,Vector3.ZERO,Basis(Vector3.UP,-yaw),L.xyz(p))
	var solids=[]
	for x in range(-2,3):
		for z in [-1,1]:
			var q=p+turn(Vector2(x,z),yaw)
			solids.append(Vector3(q.x,q.y,1.))
	return {"kind":"house","batch":b,"p":p,"solids":solids}

static func pile(rng:RandomNumberGenerator,p:Vector2,yaw:float,rows:int,chill:float)->Dictionary:
	var along=Vector3(cos(yaw),0,sin(yaw))
	var across=Vector3(-along.z,0,along.x)
	var base=L.xyz(p)
	var length=rng.randf_range(2.6,3.4)
	var b=Batch.new()
	b.chill=chill
	var r=.19
	for row in rows:
		var count=rows+1-row
		for i in count:
			var at=base+across*((i-(count-1)*.5)*r*2.05)+Vector3.UP*(r+row*r*1.75)
			var shift=along*rng.randf_range(-.15,.15)
			b.rod(at-along*length*.5+shift,at+along*length*.5+shift,r*rng.randf_range(.88,1.08),Color("6b4a30")*rng.randf_range(.85,1.1),7)
			b.rod(at+along*(length*.5+.01)+shift,at+along*(length*.5+.03)+shift,r*.8,Color("d8b07a"),7)
	for s in [-1,1]:b.box(base+across*s*(rows*r*1.1+.1)+Vector3.UP*.6,Vector3(.12,1.3,.12),Color("4d3322"))
	var loose=Batch.new()
	for i in int(rows*(rows+3)*.5):
		var a=yaw+rng.randf_range(-.9,.9)
		var dir=Vector3(cos(a),0,sin(a))
		var at=p+Vector2(rng.randf_range(-2.2,2.2),rng.randf_range(-2.2,2.2))
		var y=L.xyz(at,r*.9)
		loose.rod(y-dir*length*.5,y+dir*length*.5,r,Color("6b4a30")*rng.randf_range(.8,1.05),7)
	var solids=[]
	for k in [-.6,.6]:
		var q=p+Vector2(along.x,along.z)*length*.5*k
		solids.append(Vector3(q.x,q.y,.62+rows*.08))
	return {"kind":"pile","batch":b,"loose":loose,"p":p,"solids":solids,"strength":1.}

static func sapling(rng:RandomNumberGenerator,p:Vector2,chill:float)->Dictionary:
	var b=Batch.new()
	b.chill=chill
	Flora.pine(b,rng,p,rng.randf_range(2.2,3.4))
	return {"kind":"pole","batch":b,"p":p,"solids":[Vector3(p.x,p.y,.16)],"strength":.55}

# Road marker post with a reflective band.
static func post(p:Vector2,chill:float)->Dictionary:
	var b=Batch.new()
	b.chill=chill
	var a=L.xyz(p)
	b.box(a+Vector3.UP*.4,Vector3(.145,.91,.145),Color("f3e7cf"))
	b.box(a+Vector3.UP*.66,Vector3(.15,.23,.15),Color("b63520"))
	return {"kind":"pole","batch":b,"p":p,"solids":[Vector3(p.x,p.y,.13)],"strength":.35}

# Wooden power pole with a cross arm. No wires: they would cross chunk borders.
static func power_pole(p:Vector2,yaw:float,chill:float)->Dictionary:
	var b=Batch.new()
	b.chill=chill
	var at=L.xyz(p)
	b.rod(at-Vector3.UP*.4,at+Vector3.UP*6.2,.145,Color("926041"),8,.105)
	var arm=Basis(Vector3.UP,-yaw)
	b.box(at+Vector3.UP*5.85,Vector3(2.9,.16,.13),Color("5c4436"),arm)
	for z in [-1.2,0.,1.2]:
		b.box(at+Vector3(0,6.03,0)+arm*Vector3(z,0,0),Vector3(.14,.29,.14),Color("382e29"))
	return {"kind":"pole","batch":b,"p":p,"solids":[Vector3(p.x,p.y,.18)],"strength":1.}

static func lamp(p:Vector2,chill:float)->Dictionary:
	var b=Batch.new()
	b.chill=chill
	var at=L.xyz(p)
	b.rod(at,at+Vector3.UP*4.2,.07,Color("2d3134"),6,.05)
	b.box(at+Vector3(0,4.25,0),Vector3(.5,.16,.34),Color("2d3134"))
	# The power is gone: the lens is dead grey glass.
	b.box(at+Vector3(0,4.14,0),Vector3(.36,.06,.24),Color("4b5054"))
	return {"kind":"pole","batch":b,"p":p,"solids":[Vector3(p.x,p.y,.12)],"strength":.7}

# An abandoned car left on the shoulder years ago: faded paint, rust, flat or missing
# wheels, black empty windows; a few lie on their side. Built straight into a chunk
# batch (static, not breakable). Tag 5 so moss and snow settle on it.
static func wreck(b:Batch,rng:RandomNumberGenerator,p:Vector2,yaw:float,solids:Array):
	var from=b.verts.size()
	var paint=[Color("8d9aa0"),Color("9a5a4c"),Color("b5a88a"),Color("62705a"),Color("6f6a78"),Color("c2bcb0")][rng.randi_range(0,5)]
	paint=paint.lerp(Color("7b6a5c"),rng.randf_range(.2,.5))
	var rust=Color("6b3f26")*rng.randf_range(.8,1.1)
	var dark=Color("151515")
	b.tag=Vector2(5.,rng.randf())
	var crushed=rng.randf()<.3
	b.box(Vector3(0,.62,0),Vector3(4.2,.66,1.78),paint)
	b.box(Vector3(-.25,1.17 if not crushed else 1.02,0),Vector3(2.1,.5 if not crushed else .22,1.56),paint*.95)
	for k in rng.randi_range(2,5):
		b.box(Vector3(rng.randf_range(-1.8,1.8),rng.randf_range(.4,.9),.9*(1 if rng.randf()<.5 else -1)),Vector3(rng.randf_range(.3,1.1),rng.randf_range(.2,.45),.03),rust)
	b.box(Vector3(rng.randf_range(-1.2,1.2),.96,rng.randf_range(-.4,.4)),Vector3(rng.randf_range(.5,1.3),.02,rng.randf_range(.4,.9)),rust)
	b.tag=Vector2.ZERO
	if not crushed:
		for s in [-1,1]:b.box(Vector3(-.25,1.2,s*.79),Vector3(1.8,.36,.02),dark)
		b.box(Vector3(.83,1.2,0),Vector3(.02,.36,1.4),dark)
	var tilt=Basis.IDENTITY
	for x in [-1.35,1.35]:
		for s in [-1,1]:
			if rng.randf()<.25:
				tilt=tilt*Basis(Vector3.RIGHT if x>0 else Vector3.FORWARD,.05*s)
				continue
			b.box(Vector3(x,.27,s*.82),Vector3(.62,.5,.26),Color("222222"))
	var side=rng.randf()<.1
	var basis=Basis(Vector3.UP,-yaw)*(Basis(Vector3.RIGHT,PI*.5) if side else tilt)
	var lift=Vector3(0,.9,0) if side else Vector3(0,-.12,0)
	b.place(from,Vector3.ZERO,basis,L.xyz(p)+lift)
	var along=Vector2(cos(yaw),sin(yaw))
	for k in [-1.15,1.15]:
		var q=p+along*k
		solids.append(Vector3(q.x,q.y,.95))
