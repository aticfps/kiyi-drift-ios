extends RefCounted
# Lots without a building. What fills them depends on the neighbourhood: wealthier
# blocks get pocket parks and kept gardens, poorer ones car parks, garage rows and
# the foundations of houses that came down. Everything is static and goes into the
# chunk's shadow batch with fixed solids, like street furniture.
# Local frame: +Z faces the street. Content stays within 5.5 m of the lot centre and
# at least 7 m from the road centre.
const L=preload("res://world/land.gd")
const Flora=preload("res://world/flora.gd")
const Street=preload("res://world/street.gd")

const KINDS_RICH=["park","park","garden","parking","playground"]
const KINDS_POOR=["parking","garages","ruin","ruin","garden"]

# 0 poor .. 1 wealthy, constant over 4 x 4 lot districts.
static func wealth(town:Dictionary,i:int,j:int)->float:
	return L.hash2(town.cell.x*37+floori(i/4.),town.cell.y*37+floori(j/4.),207)

static func pick(rng:RandomNumberGenerator,town:Dictionary,i:int,j:int,ring:float)->String:
	var rich=wealth(town,i,j)
	var list=KINDS_RICH if rich>.55 else KINDS_POOR
	# The town centre keeps its squares tidy; the edge is mostly empty ground.
	if ring>.8 and rng.randf()<.5:return ""
	return list[rng.randi_range(0,list.size()-1)]

static func build(chunk,rng:RandomNumberGenerator,p:Vector2,yaw:float,kind:String,wear:float):
	var b=chunk.shadow
	var start=b.verts.size()
	var solids=[]
	var trees=[]
	var old=b.tag
	b.tag=Vector2(5.,0.)
	match kind:
		"park":
			for k in 3:
				var at=Vector2(rng.randf_range(-4.,4.),rng.randf_range(-4.5,1.5))
				trees.append(at)
			for x in [-2.2,2.2]:
				bench(b,Vector3(x,0,2.6))
				solids.append(Vector3(x,2.6,.55))
			b.box(Vector3(0,.04,0),Vector3(1.4,.08,10.),Color("b9a98c"))
			b.box(Vector3(0,.04,1.2),Vector3(9.,.08,1.2),Color("b9a98c"))
		"playground":
			swings(b,Vector3(-2.,0,-1.5))
			solids.append(Vector3(-2.,-1.5,1.2))
			slide(b,Vector3(2.4,0,-.5))
			solids.append(Vector3(2.4,-.5,1.))
			b.box(Vector3(0,.03,-1.),Vector3(9.,.06,6.),Color("c9a77a"))
			bench(b,Vector3(0,0,3.))
			solids.append(Vector3(0,3.,.55))
			trees.append(Vector2(-4.2,2.8))
		"garden":
			for k in 5:
				var x=-3.6+k*1.8
				b.box(Vector3(x,.1,-1.),Vector3(1.1,.2,7.),Color("6a4a32"))
				for z in range(-4,3):
					if rng.randf()<.7:b.box(Vector3(x,.32,z+.5),Vector3(.5,.3+rng.randf()*.3,.5),Color("4f7238")*rng.randf_range(.85,1.15))
			shed(b,Vector3(3.6,0,-3.8),rng)
			solids.append(Vector3(3.6,-3.8,1.2))
			fence(b,4.8,rng,wear)
			for x in [-4.8,4.8]:
				for z in [-4.8,0.,3.5]:solids.append(Vector3(x,z,.25))
		"parking":
			b.box(Vector3(0,.035,-.5),Vector3(10.,.07,8.),Color("4a4d4f"))
			for k in 5:b.box(Vector3(-4.+k*2.6,.08,-1.5),Vector3(.1,.02,4.8),Color("d8d4c4")*(1.-wear*.5))
			var count=rng.randi_range(1,4)
			for k in count:
				var x=-2.7+k*2.6
				var car=b.verts.size()
				Street.vehicle(b,rng,false)
				b.place(car,Vector3.ZERO,Basis(Vector3.UP,PI*.5+(PI if rng.randf()<.5 else 0.)),Vector3(x,0,-1.5))
				for z in [-3.,-1.5,0.]:solids.append(Vector3(x,z,.9))
		"garages":
			for k in 3:
				var x=-3.4+k*3.4
				b.box(Vector3(x,1.25,-2.),Vector3(3.2,2.5,5.),Color("a49a8c")*rng.randf_range(.85,1.05))
				b.box(Vector3(x,2.55,-2.),Vector3(3.4,.14,5.3),Color("3c3a38"))
				var door=Color(["5b6f78","7a5040","65705a","8a8a80"][rng.randi_range(0,3)])*(1.-wear*.3)
				if rng.randf()<.25+wear*.4:
					b.box(Vector3(x,1.,.52),Vector3(2.5,2.,.05),Color("1c1d1e"))
				else:
					for s in 5:b.box(Vector3(x,.25+s*.4,.53),Vector3(2.5,.36,.06),door*(.94+.03*s))
				for z in [-4.,-2.,0.]:solids.append(Vector3(x,z,1.5))
		"ruin":
			b.box(Vector3(0,.18,-1.),Vector3(7.6,.36,6.6),Color("8c8579"))
			var stone=Color("b3a48e")*rng.randf_range(.85,1.05)
			for e in 4:
				var run=7.4 if e<2 else 6.4
				var pieces=4
				for k in pieces:
					if rng.randf()<.35:continue
					var h=rng.randf_range(.3,2.2)
					var t=(k+.5)/pieces*run-run*.5
					var c=Vector3(t,h*.5+.3,-1.+(3.2 if e==0 else -3.2)) if e<2 else Vector3((3.7 if e==2 else -3.7),h*.5+.3,-1.+t)
					var size=Vector3(run/pieces-.1,h,.3) if e<2 else Vector3(.3,h,run/pieces-.1)
					b.box(c,size,stone*rng.randf_range(.88,1.06))
					solids.append(Vector3(c.x,c.z,.6))
			for k in 6:
				var c=Vector3(rng.randf_range(-3.,3.),.3,rng.randf_range(-3.6,1.6))
				b.box(c,Vector3(rng.randf_range(.4,1.2),rng.randf_range(.2,.6),rng.randf_range(.4,1.)),stone*.8,Basis(Vector3.UP,rng.randf()*TAU))
			b.tag.x=0.
			for k in 10:
				var c=Vector3(rng.randf_range(-3.4,3.4),.35,rng.randf_range(-4.,2.))
				b.box(c,Vector3(.5,.5+rng.randf()*.5,.5),Color("5d7a3c")*rng.randf_range(.8,1.1))
			trees.append(Vector2(rng.randf_range(-2.,2.),rng.randf_range(-3.,0.)))
	b.tag=old
	if b.verts.size()>start:
		b.place(start,Vector3.ZERO,Basis(Vector3.UP,-yaw),L.xyz(p))
	for s in solids:
		var q=p+Vector2(s.x,s.y).rotated(yaw)
		chunk.solids.append(Vector3(q.x,q.y,s.z))
	for t in trees:
		var q=p+t.rotated(yaw)
		if absf(L.road_at(q)[0])>7.:
			Flora.broadleaf(b,rng,q,rng.randf_range(4.,6.5))
			chunk.solids.append(Vector3(q.x,q.y,.3))

static func bench(b,c:Vector3):
	var wood=Color("8a5d3a")
	var iron=Color("2f3234")
	b.box(c+Vector3(0,.45,0),Vector3(1.6,.07,.45),wood)
	b.box(c+Vector3(0,.75,-.22),Vector3(1.6,.32,.06),wood)
	for x in [-.7,.7]:b.box(c+Vector3(x,.25,0),Vector3(.07,.5,.45),iron)

static func swings(b,c:Vector3):
	var steel=Color("a6402f")
	for x in [-1.3,1.3]:
		for z in [-.6,.6]:b.rod(c+Vector3(x,0,z),c+Vector3(x*.92,2.2,0),.05,steel,4,-1,false)
	b.rod(c+Vector3(-1.25,2.2,0),c+Vector3(1.25,2.2,0),.06,steel,5)
	for x in [-.6,.6]:
		for z in [-.18,.18]:b.rod(c+Vector3(x,2.2,0),c+Vector3(x,.55,z*.2),.012,Color("2f3234"),3,-1,false)
		b.box(c+Vector3(x,.52,0),Vector3(.5,.05,.22),Color("2f3234"))

static func slide(b,c:Vector3):
	var steel=Color("3d6f8f")
	for x in [-.35,.35]:
		for z in [-.35,.35]:b.box(c+Vector3(x,.8,z-1.),Vector3(.07,1.6,.07),steel)
	b.box(c+Vector3(0,1.6,-1.),Vector3(.8,.07,.8),steel)
	b.box(c+Vector3(0,.85,.25),Vector3(.6,.05,2.2),Color("e0b13a"),Basis(Vector3.RIGHT,.62))
	for k in 5:b.box(c+Vector3(0,.3+k*.3,-1.45),Vector3(.6,.04,.07),steel)

static func shed(b,c:Vector3,rng:RandomNumberGenerator):
	var plank=Color("7d5a3d")*rng.randf_range(.85,1.1)
	b.box(c+Vector3(0,1.,0),Vector3(1.9,2.,1.7),plank)
	b.box(c+Vector3(0,2.08,0),Vector3(2.2,.1,2.),Color("5a6266"),Basis(Vector3.RIGHT,.15))
	b.box(c+Vector3(0,.9,.86),Vector3(.8,1.7,.04),plank*.7)

static func fence(b,half:float,rng:RandomNumberGenerator,wear:float):
	var wood=Color("8b7255")
	for side in 4:
		var turn=Basis(Vector3.UP,side*PI*.5)
		for k in 9:
			if side==0 and k==4:continue
			if rng.randf()<wear*.35:continue
			var t=(k-4)*half/4.5
			var lean=Basis(Vector3.RIGHT,rng.randf_range(-.1,.1)*(1.+wear*2.))
			b.box(turn*Vector3(t,.5,half),Vector3(.08,1.,.08),wood,turn*lean)
		b.box(turn*Vector3(0,.75,half),Vector3(half*2.,.05,.04),wood,turn)

# Corners and wedges of the town core, too close to the road for a building:
# fountains, a monument, a kiosk, trees in planters. Kept within 2.6 m of the
# point and each piece at least 4.6 m plus its radius from the road centre.
static func square(chunk,rng:RandomNumberGenerator,p:Vector2,yaw:float,paved:bool,wear:float,spread:=true):
	var sizes={"fountain":1.9,"monument":1.3,"kiosk":1.4,"planter":1.1,"cesme":1.}
	var off=Vector2(rng.randf_range(-.8,.8),-rng.randf_range(0.,1.2)) if spread else Vector2.ZERO
	var q=p+off.rotated(yaw)
	var room=absf(L.road_at(q)[0])-5.
	if L.dist(q)<4.:return
	var kinds=[]
	for k in (["fountain","monument","kiosk","planter","planter","cesme"] if paved else ["cesme","planter","planter"]):
		if sizes[k]<=room:kinds.append(k)
	if kinds.is_empty():return
	var kind=kinds[rng.randi_range(0,kinds.size()-1)]
	var radius=sizes[kind]
	var b=chunk.shadow
	var start=b.verts.size()
	var old=b.tag
	b.tag=Vector2(1.,0.)
	var stone=Color("c4b49a")*rng.randf_range(.9,1.04)
	var tree=false
	match kind:
		"fountain":
			for k in 8:
				var turn=Basis(Vector3.UP,k*TAU/8.)
				b.box(turn*Vector3(0,.3,1.55),Vector3(1.3,.6,.3),stone,turn)
			b.box(Vector3(0,.12,0),Vector3(2.9,.24,2.9),Color("4b6b78") if wear<.5 else Color("5a6048"))
			b.box(Vector3(0,.8,0),Vector3(.45,1.6,.45),stone)
			b.box(Vector3(0,1.25,0),Vector3(1.1,.12,1.1),stone)
			b.box(Vector3(0,1.75,0),Vector3(.25,.5,.25),stone*.95)
		"monument":
			b.box(Vector3(0,.15,0),Vector3(2.4,.3,2.4),stone*.9)
			b.box(Vector3(0,.4,0),Vector3(1.9,.2,1.9),stone)
			b.box(Vector3(0,1.15,0),Vector3(1.1,1.3,1.1),stone*1.04)
			b.box(Vector3(0,1.15,.56),Vector3(.7,.4,.02),Color("8a7a52"))
			var bronze=Color("4f6a5a") if wear>.3 else Color("6a5a3a")
			b.box(Vector3(-.13,2.25,0),Vector3(.18,.9,.22),bronze)
			b.box(Vector3(.13,2.25,0),Vector3(.18,.9,.22),bronze)
			b.box(Vector3(0,3.05,0),Vector3(.55,.8,.3),bronze)
			b.box(Vector3(.36,3.25,.1),Vector3(.14,.7,.14),bronze,Basis(Vector3.RIGHT,-.5))
			b.box(Vector3(0,3.6,0),Vector3(.24,.28,.24),bronze)
		"kiosk":
			b.tag.x=5.
			var paint=Color(["2f5d8a","9a3a2e","3f6e4a","c79a3a"][rng.randi_range(0,3)])*(1.-wear*.25)
			b.box(Vector3(0,1.15,0),Vector3(2.2,2.3,1.8),paint)
			b.box(Vector3(0,2.38,0),Vector3(2.5,.16,2.1),Color("d8d2c4"))
			b.box(Vector3(0,2.62,.9),Vector3(2.,.36,.05),Color("e8e2d0"))
			if rng.randf()<.4+wear*.4:
				for s in 4:b.box(Vector3(0,.95+s*.3,.92),Vector3(1.8,.27,.04),Color("8a8c88")*(.95+.02*s))
			else:
				b.tag.x=3.
				b.box(Vector3(0,1.45,.91),Vector3(1.8,.9,.04),Color("2a3a44"))
				b.tag.x=5.
				b.box(Vector3(0,.95,1.05),Vector3(2.,.06,.3),Color("d8d2c4"))
			b.box(Vector3(0,2.1,1.15),Vector3(2.4,.06,.6),Color("b84a3a"),Basis(Vector3.RIGHT,.35))
		"planter":
			b.box(Vector3(0,.25,0),Vector3(2.,.5,2.),stone)
			b.tag.x=0.
			b.box(Vector3(0,.52,0),Vector3(1.8,.06,1.8),Color("4a3a2a"))
			b.tag.x=5.
			for x in [-1.7,1.7]:
				var at=Vector3(x,0,.2)
				var s=b.verts.size()
				bench(b,Vector3.ZERO)
				b.place(s,Vector3.ZERO,Basis(Vector3.UP,PI*.5*signf(x)),at)
			tree=true
		"cesme":
			b.box(Vector3(0,1.1,0),Vector3(1.6,2.2,.8),stone)
			b.box(Vector3(0,2.3,0),Vector3(1.9,.2,1.),stone*.92)
			b.box(Vector3(0,1.15,.41),Vector3(.8,1.2,.02),stone*.75)
			b.box(Vector3(0,1.85,.41),Vector3(.5,.3,.02),stone*.75)
			b.box(Vector3(0,.95,.48),Vector3(.06,.06,.2),Color("6a6a60"))
			b.box(Vector3(0,.25,.75),Vector3(1.3,.5,.7),stone*.96)
			b.box(Vector3(0,.48,.75),Vector3(1.1,.04,.5),Color("4b6b78") if wear<.5 else Color("3a3a2a"))
	b.tag=old
	b.place(start,Vector3.ZERO,Basis(Vector3.UP,-yaw),L.xyz(q))
	if kind=="planter":
		chunk.solids.append(Vector3(q.x,q.y,1.05))
		for x in [-1.7,1.7]:
			var at=q+Vector2(x,.2).rotated(yaw)
			if absf(L.road_at(at)[0])>=5.2:chunk.solids.append(Vector3(at.x,at.y,.5))
	else:
		chunk.solids.append(Vector3(q.x,q.y,radius*.85))
	if tree:Flora.broadleaf(b,rng,q,rng.randf_range(4.5,6.5))
