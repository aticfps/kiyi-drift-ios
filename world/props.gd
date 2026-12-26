extends RefCounted
# Breakable things, built as data on a worker thread. settlement.place() makes the nodes.
# Each returns a spec: kind (house, pole, pile), batch in world space, ground point p,
# solids, and strength. Piles also carry the loose logs they collapse into.
const Decay=preload("res://world/decay.gd")
const Identity=preload("res://world/identity.gd")
const Sign=preload("res://world/sign.gd")
const Flora=preload("res://world/flora.gd")
const L=preload("res://world/land.gd")
const Batch=preload("res://world/batch.gd")

# Tag surfaces before rotating the batch. Keep texture coordinates in metres,
# relative to the building, so even distant towns have crisp masonry and tiles.
static func finish_surfaces(b):
	for k in b.verts.size():
		var v=b.verts[k]
		var n=b.normals[k].abs()
		var material=b.uvs[k].x
		b.uv2s[k].y=material
		if material==2.:
			b.uvs[k]=Vector2(v.x,v.z) if n.z>n.x else Vector2(v.z,v.x)
		else:
			b.uvs[k]=Vector2(v.x if n.z>n.x else v.z,v.y)

# Outward facing cards keep the window details cheap even on multi-storey houses.
static func panel(b,x,y,z,w,h,col):
	var a=Vector3(x-w*.5,y-h*.5,z)
	var u=Vector3.RIGHT*w
	var v=Vector3.UP*h
	b.quad(a,a+u,a+u+v,a+v,col)

# A card facing any horizontal direction n, for windows on wings and side walls.
static func card(b,c:Vector3,n:Vector3,w:float,h:float,col:Color):
	var right=Vector3.UP.cross(n)*w
	var up=Vector3.UP*h
	var a=c-right*.5-up*.5
	b.quad(a,a+right,a+right+up,a+up,col)

static func window(b,c:Vector3,n:Vector3,w:float,h:float,frame:Color,lit:bool):
	card(b,c+n*.02,n,w+.16,h+.16,frame)
	b.tag.x=3.
	card(b,c+n*.04,n,w,h,Color("758083") if lit else Color("3b4c51"))
	b.tag.x=0.
	card(b,c+n*.055,n,.05,h,frame)
	card(b,c+n*.058+Vector3.DOWN*(h*.5+.07),n,w+.3,.1,frame)

static func pipe(b,a:Vector3,c:Vector3,col:Color):
	b.rod(a,c,.055,col,5,-1,false)

# Air conditioner on a wall facing n.
static func aircon(b,c:Vector3,n:Vector3):
	var right=Vector3.UP.cross(n)
	b.box(c,(right*.82+Vector3.UP*.56+n*.3).abs(),Color("d6d3c8"))
	card(b,c+n*.16+right*.13,n,.38,.38,Color("4b5054"))
	card(b,c+n*.17+right*.13,n,.3,.04,Color("8a8d88"))
	b.box(c+Vector3.DOWN*.33,(right*.7+Vector3.UP*.05+n*.34).abs(),Color("5d5e5a"))

static func dish(b,c:Vector3,n:Vector3):
	b.box(c-n*.12,(n*.25+Vector3(.06,.06,.06)).abs()+Vector3(.06,.06,.06),Color("6d6f6c"))
	var face=(n+Vector3.UP*.55).normalized()
	b.rod(c,c+face*.07,.36,Color("dcdcd5"),10,.31)
	b.rod(c+face*.05,c+face*.42,.018,Color("6d6f6c"),3,-1,false)

# Solar water heater, common on Turkish roofs: tilted collector and a white tank.
static func solar_heater(b,c:Vector3,yaw:float):
	var turn=Basis(Vector3.UP,yaw)
	var tilt=turn*Basis(Vector3.RIGHT,-.62)
	b.tag.x=3.
	b.box(c+turn*Vector3(0,.55,0),Vector3(1.05,.06,1.75),Color("29384d"),tilt)
	b.tag.x=0.
	b.box(c+turn*Vector3(0,.56,0),Vector3(1.13,.04,1.83),Color("9a9c98"),tilt)
	var tank=c+turn*Vector3(0,1.18,-.72)
	b.rod(tank-turn*Vector3(.62,0,0),tank+turn*Vector3(.62,0,0),.24,Color("e6e4dc"),8)
	for x in [-.45,.45]:
		b.rod(c+turn*Vector3(x,0,.62),c+turn*Vector3(x,.25,.62),.03,Color("6d6f6c"),3,-1,false)
		b.rod(c+turn*Vector3(x,0,-.72),c+turn*Vector3(x,1.,-.72),.035,Color("6d6f6c"),3,-1,false)

static func antenna(b,c:Vector3,height:float):
	b.rod(c,c+Vector3.UP*height,.035,Color("6d6f6c"),4,-1,false)
	for k in 3:
		var y=height-.25-k*.32
		var len=.75-k*.15
		b.box(c+Vector3.UP*y,Vector3(len,.03,.03),Color("7c7e7a"))
		b.box(c+Vector3(0,y,.18),Vector3(.03,.03,.36),Color("7c7e7a"))

# The clock tower on the main crossing of a town.
static func clock(rng:RandomNumberGenerator,p:Vector2,yaw:float,chill:float)->Dictionary:
	var b=Batch.new()
	b.chill=chill
	var wall=Color("c9b898")*rng.randf_range(.92,1.04)
	var trim=Color("8a7556")
	var w=2.6
	var top=6.4
	b.box(Vector3(0,-.42,0),Vector3(w*2+.5,1.33,w*2+.5),Color("70665b"))
	b.tag.x=1.
	for side in [-1.,1.]:
		for k in 4:
			b.box(Vector3(w*((k+.5)/2.-1.),top*.5+.2,side*(w-.11)),Vector3(w/2.,top,.22),wall)
			b.box(Vector3(side*(w-.11),top*.5+.2,w*((k+.5)/2.-1.)),Vector3(.22,top,w/2.),wall*.94)
	b.tag.x=0.
	for face in [Vector3.BACK,Vector3.FORWARD,Vector3.LEFT,Vector3.RIGHT]:
		for y in [2.,4.7]:window(b,face*w+Vector3.UP*y,face,1.1,1.6,trim,false)
	for y in [3.4,top+.2]:b.box(Vector3(0,y,0),Vector3(2*w+.4,.29,2*w+.4),trim)
	b.box(Vector3(0,top+1.7,0),Vector3(2.9,3.,2.9),wall)
	for side in [-1.,1.]:
		for turn in [0.,PI*.5]:
			var t=Basis(Vector3.UP,turn)
			var face=t*Vector3(0,top+1.9,side*1.47)
			b.rod(face,face+t*Vector3(0,0,side*.09),.95,Color("f0deb8"),12)
			b.box(face+t*Vector3(.23,.25,side*.12),Vector3(.13,.83,.08),Color("283841"),t*Basis(Vector3.BACK,-.71))
	b.rod(Vector3.UP*(top+3.2),Vector3.UP*(top+5.6),2.5,trim,4,.09)
	Decay.dress(b,p,w,w,[top])
	finish_surfaces(b)
	b.place(0,Vector3.ZERO,Basis(Vector3.UP,-yaw),L.xyz(p))
	return {"kind":"house","plan":"clock","label":"","width":w,"depth":w,"batch":b,"p":p,"solids":footprint(p,yaw,w,w)}

static func footprint(p,yaw,w,d):
	var solids=[]
	var nx=ceili((w-1.)*1.33)
	var nz=ceili((d-1.)*1.33)
	for x in nx+1:
		for z in nz+1:
			var q=p+Vector2((2.*x/nx-1.)*(w-1.),(2.*z/nz-1.)*(d-1.)).rotated(yaw)
			solids.append(Vector3(q.x,q.y,1.))
	return solids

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
	# Where the topmost row ends: lamps shine over it.
	var high=r*2.+(rows-1)*r*1.75
	return {"kind":"pile","batch":b,"loose":loose,"p":p,"solids":solids,"low":solids.map(func(o):return [o,high]),"strength":1.}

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

# Wooden power pole with a cross arm. Spans are connected after both poles load.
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
	b.box(at+Vector3(0,4.14,0),Vector3(.36,.06,.24),Color("ffe2a1"))
	return {"kind":"pole","batch":b,"p":p,"solids":[Vector3(p.x,p.y,.12)],"strength":.7,"bulb":Vector3(0,4.08,0)}

# Columns cast up to a stub with steel starter bars standing out of them.
static func rebar(b,w,d,top,rng:RandomNumberGenerator):
	var rust=Color("6e4a34")
	for x in [-1.,1.]:
		for z in [-1.,1.]:
			var c=Vector3(x*(w-.25),top,z*(d-.25))
			var stub=rng.randf_range(.1,.7)
			b.box(c+Vector3(0,stub*.5,0),Vector3(.32,stub,.32),Color("9a968e"))
			for k in 4:
				var o=Vector3((k%2-.5)*.18,0,(k/2-.5)*.18)
				b.box(c+o+Vector3(0,stub+.55,0),Vector3(.025,1.1,.025),rust,Basis(Vector3.RIGHT,rng.randf_range(-.08,.08)))

