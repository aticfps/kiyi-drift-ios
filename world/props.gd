extends RefCounted
# Breakable things, built as data on a worker thread. settlement.place() makes the nodes.
# Each returns a spec: kind (house, pole, pile), batch in world space, ground point p,
# solids, and strength. Piles also carry the loose logs they collapse into.
const L=preload("res://world/land.gd")
const Batch=preload("res://world/batch.gd")
const Flora=preload("res://world/flora.gd")

# Visible facades use local +Z. Every plan rotates its collider with the mesh.
const PALETTES={
	"coast":["fff0ce","e3eddf","99c5be","2f8592","c36242"],
	"highland":["84766a","c3b49a","916040","583627","465061"],
	"timber":["a15938","c2834b","782f24","354f49","334445"],
	"plain":["ba845a","edd1a3","d7aa71","72523c","a74f33"]
}
const HOMES={
	"coast":["villa","villa","terrace","inn"],
	"highland":["chalet","lodge","chalet","barn"],
	"timber":["lodge","chalet","mill","lodge"],
	"plain":["terrace","villa","barn","barn"]
}

static func house(rng:RandomNumberGenerator,p:Vector2,yaw:float,chill:float,town:Dictionary,i:int,j:int)->Dictionary:
	var b=Batch.new()
	b.chill=chill
	var palette=PALETTES[town.style]
	var wall=Color(palette[rng.randi_range(0,2)])*rng.randf_range(.91,1.05)
	var trim=Color(palette[3])
	var roof=Color(palette[4])*rng.randf_range(.82,1.12)
	var plan=HOMES[town.style][rng.randi_range(0,3)]
	var core=p.distance_to(town.p)<63.
	var zone=Vector2i(floori(i/4.),floori(j/4.))
	var trade=L.hash2(town.cell.x*31+zone.x,town.cell.y*31+zone.y,103)
	if town.size==3:
		if core:
			if i==1 and j==1:plan="clock"
			elif trade<.6:plan=["shop","flats","inn","shop"][rng.randi_range(0,3)]
			elif rng.randf()<.62:plan="flats"
		elif trade<.35:plan="mill" if rng.randf()<.58 else "garage"
		elif rng.randf()<.53:plan="flats"
	elif town.size==2 and core and rng.randf()<.5:plan="shop" if trade<.65 else "inn"
	var big=plan in ["mill","barn","flats","garage","inn"]
	var w=4. if big else rng.randf_range(2.52,3.46)
	var d=2.95 if big else rng.randf_range(2.04,2.65)
	var floors=rng.randi_range(2,3) if plan=="flats" else (2 if plan in ["inn","lodge","clock"] else 1)
	var top=.22+floors*2.8
	var dark=Color("283841")
	var cream=Color("f0deb8")
	if plan=="barn":wall=Color("983f31")
	if plan in ["mill","garage"]:wall=Color("7a8c8a")
	b.box(Vector3(0,-.42,0),Vector3(w*2+.12,1.33,d*2+.12),Color("70665b"))
	# Ground floor panels keep dents local on wide buildings.
	for side in [-1.,1.]:
		for k in 6:
			b.box(Vector3(w*((k+.5)/3.-1.),1.62,side*(d-.11)),Vector3(w/3.,2.8,.22),wall)
			b.box(Vector3(side*(w-.11),1.62,d*((k+.5)/3.-1.)),Vector3(.22,2.8,d/3.),wall*.92)
		for f in floors:
			for x in [-.63,.63]:
				var y=1.81+2.8*f
				var pos=Vector3(w*x,y,side*(d+.035))
				b.box(pos,Vector3(1.26,1.43,.11),cream)
				b.box(pos+Vector3(0,0,side*.065),Vector3(1.05,1.19,.07),dark)
				if plan in ["villa","lodge","chalet"]:
					for k in [-1,1]:b.box(pos+Vector3(.78*k,0,0),Vector3(.31,1.38,.12),trim)
			b.box(Vector3(side*(w+.035),1.86+f*2.8,0),Vector3(.1,1.04,d*.81),dark)
		b.box(Vector3(0,1.25,side*(d+.1)),Vector3(1.05,2.12,.16),trim)
	if floors>1:
		b.box(Vector3(0,3.02+(top-3.02)*.5,0),Vector3(w*2,top-3.02,d*2),wall)
		for f in range(1,floors):
			b.box(Vector3(0,f*2.8+.22,0),Vector3(2*w+.22,.18,2*d+.22),trim)
	if plan in ["shop","inn"]:
		var stripe=[Color("b73e26"),trim,Color("dd982f"),Color("345d4a")][rng.randi_range(0,3)]
		for k in 11:
			var x=w*((k+.5)/5.5-1.)
			b.box(Vector3(x,2.58,d+.63),Vector3(2*w/11.,.14,1.45),cream if k%2 else stripe,Basis(Vector3.RIGHT,.24))
		for x in [-.62,.62]:b.box(Vector3(w*x,1.36,d+.17),Vector3(w*.67,1.95,.13),dark)
		b.box(Vector3(0,3.24,d),Vector3(2.6,.8,.25),trim)
		for k in 4:b.box(Vector3(k*.48-.7,3.23,d+.14),Vector3(.27,.38,.04),cream)
	if plan in ["barn","garage","mill"]:
		var paint=cream if plan=="barn" else Color("e3a33c")
		b.box(Vector3(0,1.42,d+.16),Vector3(3.8,2.77,.15),trim)
		if plan=="barn":
			for k in [-1,1]:b.box(Vector3(0,1.42,d+.26),Vector3(4.5,.17,.08),paint,Basis(Vector3.BACK,k*.61))
		else:
			for k in 7:b.box(Vector3(0,.4+k*.36,d+.25),Vector3(3.69,.32,.07),paint*(.78+.03*k))
	if plan in ["flats","lodge","villa"]:
		for f in range(0 if floors==1 else 1,floors):
			var h=f*2.8+.24
			b.box(Vector3(0,h,d+.52),Vector3(1.7*w,.17,1.25),cream)
			for k in 6:b.box(Vector3((k-2.5)*w*.32,h+.43,d+1.),Vector3(.082,.82,.092),trim)
			b.box(Vector3(0,h+.85,d+1.),Vector3(1.69*w,.11,.12),trim)
	if plan in ["terrace","garage","shop","clock"] or (plan=="flats" and rng.randf()<.57):
		b.box(Vector3(0,top,0),Vector3(2*w+.4,.29,2*d+.42),trim)
		b.box(Vector3(0,top+.15,0),Vector3(2*w-.24,.1,2*d-.24),Color("99968c"))
		if plan=="clock":
			b.box(Vector3(0,top+1.42,0),Vector3(2.56,3.,2.56),wall)
			for side in [-1.,1.]:
				var face=Vector3(0,top+1.55,side*1.31)
				b.rod(face,face+Vector3(0,0,side*.09),.91,cream,12)
				b.box(face+Vector3(.23,.25,side*.12),Vector3(.13,.83,.08),dark,Basis(Vector3.BACK,-.71))
			b.rod(Vector3.UP*(top+2.9),Vector3.UP*(top+5.22),2.36,trim,4,.09)
		elif plan=="garage" or (plan=="flats" and rng.randf()<.4):
			for k in 3:
				var x=(k-1)*w*.56
				var frame=Basis(Vector3.RIGHT,.23)
				b.box(Vector3(x,top+.56,0),Vector3(.52*w,.1,2.65),cream,frame)
				b.box(Vector3(x,top+.62,0),Vector3(.49*w,.06,2.52),Color("344a61"),frame)
		elif plan=="terrace" or (plan=="shop" and rng.randf()<.5):
			for x in [-1,1]:
				for z in [-1,1]:b.box(Vector3(w*.55+x*.88,top+.88,z*1.32),Vector3(.14,1.5,.14),trim)
			for k in 6:b.box(Vector3(w*.55,top+1.64,(k-2.5)*.55),Vector3(2.25,.13,.38),trim)
		else:
			b.box(Vector3(-w*.48,top+.55,0),Vector3(1.54,.75,1.92),wall)
			b.rod(Vector3(w*.57,top+.2,-.56),Vector3(w*.57,top+1.24,-.56),.57,Color("4c5961"),10)
	else:
		var count=2 if plan=="mill" else 1
		var half=w/count
		var rise=half*(1.2 if plan=="chalet" else (.33 if plan=="mill" else .64))
		for k in count:
			var cx=-w+half*(1.+k*2.)
			for side in [-1.,1.]:
				var z=d*side
				b.tri(Vector3(cx-half,top,z),Vector3(cx+half,top,z),Vector3(cx,top+rise,z),wall)
				var angle=atan2(rise,half)
				b.box(Vector3(cx+side*half*.5,top+rise*.5,0),Vector3(Vector2(half,rise).length()+.68,.22,2*d+.83),roof,Basis(Vector3.BACK,-side*angle))
			b.box(Vector3(cx,top+rise+.07,0),Vector3(.22,.18,2*d+.87),roof*.7)
		if plan=="mill":
			b.rod(Vector3(w*.65,top,-1.),Vector3(w*.65,top+4.7,-1.),.55,Color("944d35"),9,.38)
		else:b.box(Vector3(-w*.6,top+rise*.51,-.9),Vector3(.59,2.04,.62),Color("78483a"))
	b.place(0,Vector3.ZERO,Basis(Vector3.UP,-yaw),L.xyz(p))
	var solids=[]
	var nx=ceili((w-1.)*1.33)
	var nz=ceili((d-1.)*1.33)
	for x in nx+1:
		for z in nz+1:
			var q=p+Vector2((2.*x/nx-1.)*(w-1.),(2.*z/nz-1.)*(d-1.)).rotated(yaw)
			solids.append(Vector3(q.x,q.y,1.))
	return {"kind":"house","plan":plan,"batch":b,"p":p,"solids":solids}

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
	b.box(at+Vector3(0,4.14,0),Vector3(.36,.06,.24),Color("ffe2a1"))
	return {"kind":"pole","batch":b,"p":p,"solids":[Vector3(p.x,p.y,.12)],"strength":.7}
