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
const Identity=preload("res://world/identity.gd")
const Parcels=preload("res://world/parcels.gd")
const Decay=preload("res://world/decay.gd")

const KINDS_RICH=["park","park","garden","parking","playground"]
const KINDS_POOR=["parking","garages","ruin","ruin","garden"]

# 0 poor .. 1 wealthy, constant over 4 x 4 lot districts.
static func wealth(town:Dictionary,i:int,j:int)->float:
	return Identity.wealth(town,i,j)

static func pick(rng:RandomNumberGenerator,town:Dictionary,i:int,j:int,ring:float)->String:
	var rich=wealth(town,i,j)
	# A village has no car parks. What is not built on is grass, a garden or a fallen house.
	if town.size==1:return ["","","garden","ruin"][rng.randi_range(0,3)]
	var list=KINDS_RICH if rich>.55 else KINDS_POOR
	# The town centre keeps its squares tidy; the edge is mostly empty ground.
	if ring>.8 and rng.randf()<.5:return ""
	return list[rng.randi_range(0,list.size()-1)]

static func build(chunk,rng:RandomNumberGenerator,p:Vector2,yaw:float,kind:String,wear:float,rich:=.5):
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
			for x in [-2.2,2.2]:bench(b,Vector3(x,0,2.6))
			b.box(Vector3(0,.04,0),Vector3(1.4,.08,10.),Color("b9a98c"))
			b.box(Vector3(0,.04,1.2),Vector3(9.,.08,1.2),Color("b9a98c"))
		"playground":
			swings(b,Vector3(-2.,0,-1.5))
			slide(b,Vector3(2.4,0,-.5))
			b.box(Vector3(0,.03,-1.),Vector3(9.,.06,6.),Color("c9a77a"))
			bench(b,Vector3(0,0,3.))
			trees.append(Vector2(-4.2,2.8))
		"garden":
			for k in 5:
				var x=-3.6+k*1.8
				b.box(Vector3(x,.1,-1.),Vector3(1.1,.2,7.),Color("6a4a32"))
				for z in range(-4,3):
					if rng.randf()<.25:b.box(Vector3(x,.32,z+.5),Vector3(.5,.3+rng.randf()*.3,.5),Color("4f7238")*rng.randf_range(.85,1.15))
					weeds(b,rng,Vector3(x,.15,z+.5),4)
			shed(b,Vector3(3.6,0,-3.8),rng)
			fence(b,4.8,rng,wear)
		"parking":
			var count=rng.randi_range(1,4)
			for k in count:
				var x=-2.7+k*2.6
				var car=b.verts.size()
				Street.vehicle(b,rng,false,rich)
				b.place(car,Vector3.ZERO,Basis(Vector3.UP,PI*.5+(PI if rng.randf()<.5 else 0.)),Vector3(x,on_ground(chunk,p+Vector2(x,-1.5).rotated(yaw))-L.y(p)+.05,-1.5))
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
			for k in 10:weeds(b,rng,Vector3(rng.randf_range(-3.4,3.4),.35,rng.randf_range(-4.,2.)),6)
			trees.append(Vector2(rng.randf_range(-2.,2.),rng.randf_range(-3.,0.)))
	b.tag=old
	if b.verts.size()>start:
		b.place(start,Vector3.ZERO,Basis(Vector3.UP,-yaw),L.xyz(p))
	if kind=="parking":
		b.tag=Vector2(5.,0.)
		sheet(chunk,p,yaw,Rect2(-5.,-4.5,10.,8.),.075,Color("4a4d4f"))
		for k in 5:sheet(chunk,p,yaw,Rect2(-4.05+k*2.6,-3.9,.1,4.8),.095,Color("d8d4c4")*(1.-wear*.5))
		b.tag=old
	chunk.take()
	# Parked cars and broken walls are low.
	var highs={"parking":{.9:1.4},"ruin":{.6:1.3}}.get(kind,{})
	for s in solids:
		var q=p+Vector2(s.x,s.y).rotated(yaw)
		chunk.low(Vector3(q.x,q.y,s.z),low_of(highs,s.z))
	for t in trees:
		var q=p+t.rotated(yaw)
		if absf(L.road_at(q)[0])>7.:
			Flora.broadleaf(b,rng,q,rng.randf_range(4.,6.5))
			chunk.solids.append(Vector3(q.x,q.y,.3))

static func on_ground(chunk,q:Vector2)->float:
	return chunk.floor_at(q).y if Rect2(chunk.origin,Vector2.ONE*64.).grow(1.9).has_point(q) else L.y(q)

# A thin layer on the ground that follows it.
static func sheet(chunk,p:Vector2,yaw:float,r:Rect2,over:float,col:Color):
	var n=Vector2i((r.size/1.4).ceil())
	var y=[]
	for j in n.y+1:
		for i in n.x+1:
			var q=p+(r.position+r.size*Vector2(i,j)/Vector2(n)).rotated(yaw)
			y.append(Vector3(q.x,on_ground(chunk,q)+over,q.y))
	for j in n.y:
		for i in n.x:
			var k=j*(n.x+1)+i
			chunk.shadow.quad(y[k+n.x+1],y[k+n.x+2],y[k+1],y[k],col)

static func low_of(highs:Dictionary,r:float)->float:
	for k in highs:
		if is_equal_approx(k,r):return highs[k]
	return 99.

# What comes up where nobody hoes: a tuft of tall weeds, green or gone to straw.
static func weeds(b,rng:RandomNumberGenerator,c:Vector3,n:int,spread:=.6):
	var old=b.tag
	b.tag=Vector2(4.,rng.randf())
	for k in n:
		var q=c+Vector3(rng.randf_range(-spread,spread),0,rng.randf_range(-spread,spread))
		var a=rng.randf()*TAU
		var u=Vector3(cos(a),0,sin(a))*rng.randf_range(.07,.16)
		b.tri(q-u,q+u,q+Vector3(rng.randf_range(-.2,.2),rng.randf_range(.35,1.),rng.randf_range(-.2,.2)),Color(["55702f","6f7f38","9a8f4c","476128"][rng.randi_range(0,3)])*rng.randf_range(.85,1.1))
	b.tag=old

static func bench(b,c:Vector3):
	var wood=Color("8a5d3a")
	var iron=Color("2f3234")
	var from=b.verts.size()
	b.box(c+Vector3(0,.45,0),Vector3(1.6,.07,.45),wood)
	b.box(c+Vector3(0,.75,-.22),Vector3(1.6,.32,.06),wood)
	for x in [-.7,.7]:b.box(c+Vector3(x,.25,0),Vector3(.07,.5,.45),iron)
	b.part(from,"seat",c,[[c.x-.5,c.z,.34],[c.x,c.z,.34],[c.x+.5,c.z,.34]],.85)

static func swings(b,c:Vector3):
	var steel=Color("a6402f")
	var from=b.verts.size()
	for x in [-1.3,1.3]:
		for z in [-.6,.6]:b.rod(c+Vector3(x,0,z),c+Vector3(x*.92,2.2,0),.05,steel,4,-1,false)
	b.rod(c+Vector3(-1.25,2.2,0),c+Vector3(1.25,2.2,0),.06,steel,5)
	for x in [-.6,.6]:
		for z in [-.18,.18]:b.rod(c+Vector3(x,2.2,0),c+Vector3(x,.55,z*.2),.012,Color("2f3234"),3,-1,false)
		b.box(c+Vector3(x,.52,0),Vector3(.5,.05,.22),Color("2f3234"))
	b.part(from,"frame",c,[[c.x-1.2,c.z,.6],[c.x,c.z,.6],[c.x+1.2,c.z,.6]],2.2)

static func slide(b,c:Vector3):
	var steel=Color("3d6f8f")
	var from=b.verts.size()
	for x in [-.35,.35]:
		for z in [-.35,.35]:b.box(c+Vector3(x,.8,z-1.),Vector3(.07,1.6,.07),steel)
	b.box(c+Vector3(0,1.6,-1.),Vector3(.8,.07,.8),steel)
	b.box(c+Vector3(0,.85,.25),Vector3(.6,.05,2.2),Color("e0b13a"),Basis(Vector3.RIGHT,.62))
	for k in 5:b.box(c+Vector3(0,.3+k*.3,-1.45),Vector3(.6,.04,.07),steel)
	b.part(from,"frame",c,[[c.x,c.z-1.,.55],[c.x,c.z,.45],[c.x,c.z+1.,.45]],1.6)

static func shed(b,c:Vector3,rng:RandomNumberGenerator):
	var plank=Color("7d5a3d")*rng.randf_range(.85,1.1)
	var from=b.verts.size()
	# Three wide planks to a side, so that it comes apart along them.
	for k in 3:
		var shade=plank*(.95+.05*k)
		for s in [-1.,1.]:
			b.box(c+Vector3((k-1)*.633,1.,s*.82),Vector3(.63,2.,.06),shade)
			b.box(c+Vector3(s*.92,1.,(k-1)*.52),Vector3(.06,2.,.52),shade)
	b.box(c+Vector3(0,2.08,0),Vector3(2.2,.1,2.),Color("5a6266"),Basis(Vector3.RIGHT,.15))
	b.box(c+Vector3(0,.9,.87),Vector3(.8,1.7,.04),plank*.7)
	b.part(from,"shed",c,[[c.x-.45,c.z-.4,.6],[c.x+.45,c.z-.4,.6],[c.x-.45,c.z+.4,.6],[c.x+.45,c.z+.4,.6]],2.2)

static func fence(b,half:float,rng:RandomNumberGenerator,wear:float):
	var wood=Color("8b7255")
	for side in 4:
		var turn=Basis(Vector3.UP,side*PI*.5)
		var run=half/4.5
		for k in 9:
			# The way in, and what has fallen by itself.
			if side==0 and k==4:continue
			var from=b.verts.size()
			var at=turn*Vector3((k-4)*run,0,half)
			var bare=rng.randf()<wear*.35
			if not bare:
				var lean=Basis(Vector3.RIGHT,rng.randf_range(-.1,.1)*(1.+wear*2.))
				b.box(at+Vector3(0,.5,0),Vector3(.08,1.,.08),wood,turn*lean)
			for h in [.42,.78]:
				if bare and h<.5:continue
				b.box(at+Vector3(0,h,0)+turn*Vector3(0,0,.05),Vector3(run,.07,.035),wood*(.92 if h<.5 else 1.),turn)
			for s in [-.36,.36]:
				if not bare:b.box(at+Vector3(0,.5,0)+turn*Vector3(s*run,0,.08),Vector3(.09,.86,.025),wood*1.06,turn)
			var side_way=turn*Vector3(run*.3,0,0)
			b.part(from,"picket",at,[[at.x-side_way.x,at.z-side_way.z,.17],[at.x+side_way.x,at.z+side_way.z,.17]],1.)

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
	b.tag=Vector2(5.,0.)
	var stone=Color("c4b49a")*rng.randf_range(.9,1.04)
	piece(b,kind,rng,stone,wear)
	var tree=kind=="planter"
	b.tag=old
	b.place(start,Vector3.ZERO,Basis(Vector3.UP,-yaw),L.xyz(q))
	if kind=="planter":
		chunk.solids.append(Vector3(q.x,q.y,1.05))
		chunk.take()
	else:
		chunk.solids.append(Vector3(q.x,q.y,radius*.85))
	if tree:Flora.broadleaf(b,rng,q,rng.randf_range(4.5,6.5))

# One piece of square furniture at the local origin, +Z to the front.
static func piece(b,kind:String,rng:RandomNumberGenerator,stone:Color,wear:float):
	var old=b.tag
	b.tag=Vector2(5.,0.)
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
			b.tag.x=5.
			b.box(Vector3(0,.52,0),Vector3(1.8,.06,1.8),Color("4a3a2a"))
			b.tag.x=5.
			for x in [-1.7,1.7]:
				var at=Vector3(x,0,.2)
				var s=b.verts.size()
				bench(b,Vector3.ZERO)
				b.place(s,Vector3.ZERO,Basis(Vector3.UP,PI*.5*signf(x)),at)
		"cesme":
			b.box(Vector3(0,1.1,0),Vector3(1.6,2.2,.8),stone)
			b.box(Vector3(0,2.3,0),Vector3(1.9,.2,1.),stone*.92)
			b.box(Vector3(0,1.15,.41),Vector3(.8,1.2,.02),stone*.75)
			b.box(Vector3(0,1.85,.41),Vector3(.5,.3,.02),stone*.75)
			b.box(Vector3(0,.95,.48),Vector3(.06,.06,.2),Color("6a6a60"))
			b.box(Vector3(0,.25,.75),Vector3(1.3,.5,.7),stone*.96)
			b.box(Vector3(0,.48,.75),Vector3(1.1,.04,.5),Color("4b6b78") if wear<.5 else Color("3a3a2a"))
	b.tag=old

# --- The main square -------------------------------------------------------------
# One lot next to the centre crossing, chosen once per town. Its use follows the
# town's identity; about 40 % of the paving stays open, furniture keeps to the edges.
const NO_LOT=Vector2i(99,99)

static func square_lot(town:Dictionary)->Vector2i:
	if town.size<2:return NO_LOT
	var order=[Vector2i(-1,1),Vector2i(1,-1),Vector2i(-1,-1),Vector2i(0,1),Vector2i(1,0),Vector2i(0,-1),Vector2i(-1,0)]
	# Large towns keep their clock tower on lot (1, 1).
	if town.size<3:order.insert(0,Vector2i(1,1))
	var first=Identity.of(town).square_corner
	for k in order.size():
		var o=order[(k+first)%order.size()]
		var lot=Parcels.of(town).get(o)
		if lot==null or not lot.row or lot.set<10.6 or lot.set>18.5:continue
		var p:Vector2=lot.p
		var h=L.y(p)
		var flat=true
		for dx in [-6.,0.,6.]:
			for dz in [-6.,0.,6.]:
				var q=p+Vector2(dx,dz)
				if L.dist(q)<4. or absf(L.y(q)-h)>.7:flat=false
		if flat:return o
	return NO_LOT

static func main_square(chunk,rng:RandomNumberGenerator,p:Vector2,yaw:float,town:Dictionary,wear:float):
	var id=Identity.of(town)
	var kind=id.square if town.size>1 else "anatolian"
	var fled=id.fate in ["panic","siege","fire"]
	var b=chunk.shadow
	var start=b.verts.size()
	var old=b.tag
	var solids=[]
	var trees=[]
	var stone=Color("c4b49a")*rng.randf_range(.92,1.03)
	b.tag=Vector2(5.,0.)
	b.box(Vector3(0,.04,0),Vector3(12.6,.08,12.6),Color("a99c88")*(1.-wear*.12))
	for e in 4:
		var turn=Basis(Vector3.UP,e*PI*.5)
		b.box(turn*Vector3(0,.09,6.25),Vector3(12.6,.18,.2),stone*.9,turn)
	b.tag=Vector2(5.,0.)
	match kind:
		"anatolian":
			# A great plane tree with a stone seat around it, the coffee house tables
			# in its shade and the fountain on the far corner.
			var tree=Vector3(-2.4,0,-1.8)
			b.tag.x=5.
			for k in 8:
				var turn=Basis(Vector3.UP,k*TAU/8.)
				b.box(tree+turn*Vector3(0,.24,1.35),Vector3(1.2,.48,.42),stone,turn)
			b.tag.x=5.
			trees.append(Vector3(tree.x,tree.z,rng.randf_range(13.,15.)))
			solids.append(Vector3(tree.x,tree.z,1.6))
			var fountain=b.verts.size()
			piece(b,"cesme",rng,stone,wear)
			b.place(fountain,Vector3.ZERO,Basis(Vector3.UP,PI*.5),Vector3(-5.,0,3.8))
			solids.append(Vector3(-5.,3.8,1.))
			for t in [Vector2(1.6,1.4),Vector2(4.,.8),Vector2(1.2,4.),Vector2(4.2,3.8),Vector2(2.8,-3.6)]:
				table(b,rng,Vector3(t.x,0,t.y),fled)
			var seat=b.verts.size()
			bench(b,Vector3.ZERO)
			b.place(seat,Vector3.ZERO,Basis(Vector3.UP,PI),Vector3(-1.,0,-5.4))
		"republic":
			# Monument with flagpoles behind it, hedges along the sides.
			var statue=b.verts.size()
			piece(b,"monument",rng,stone,wear)
			b.place(statue,Vector3.ZERO,Basis.IDENTITY.scaled(Vector3.ONE*1.6),Vector3(0,0,-1.2))
			solids.append(Vector3(0,-1.2,1.95))
			for x in [-2.2,0.,2.2]:
				var from=b.verts.size()
				b.rod(Vector3(x,0,-4.6),Vector3(x,7.5,-4.6),.06,Color("c8ccd0"),5)
				if x==0. or wear<.55:
					b.box(Vector3(x+.85,7.,-4.6),Vector3(1.6,1.,.03),Color("c4302b")*(1.-wear*.35))
				b.part(from,"frame",Vector3(x,0,-4.6),[[x,-4.6,.2]],7.5)
			b.tag.x=Flora.LAWN
			for x in [-5.5,5.5]:
				var green=Color("3f5f32")*rng.randf_range(.85,1.1)
				for k in 4:
					var from=b.verts.size()
					var z=-3.875+k*2.25
					b.box(Vector3(x,.45,z),Vector3(.8,.9+wear*.5,2.25),green*(1.-.03*(k%2)))
					b.part(from,"hedge",Vector3(x,0,z),[[x,z-.62,.5],[x,z+.62,.5]],1.)
			b.tag.x=5.
			for x in [-3.,3.]:
				bench(b,Vector3(x,0,3.4))
			trees.append(Vector3(-4.,-5.,0.))
			trees.append(Vector3(4.,-5.,0.))
		"market":
			# Weekly market: two rows of stalls and a pickup at the front.
			var awnings=["c94a36","e0b13a","3d7fa8","5d8f4a","d8d2c4","a65d9a"]
			for row in 2:
				for k in 3:
					var c=Vector3(-4.+k*4.,0,-4.2+row*3.9)
					var down=fled and rng.randf()<.45
					stall(b,rng,c,Color(awnings[rng.randi_range(0,5)])*(1.-wear*.3),down)
			var car=b.verts.size()
			Street.vehicle(b,rng,true)
			b.place(car,Vector3.ZERO,Basis(Vector3.UP,PI if rng.randf()<.5 else 0.),Vector3(0,0,3.9))
			for x in [-1.6,0.,1.6]:solids.append(Vector3(x,3.9,.95))
		"harbour":
			for k in 6:
				var x=-5.+k*2.
				b.box(Vector3(x,.35,5.2),Vector3(.32,.7,.32),Color("2e3133"))
				solids.append(Vector3(x,5.2,.25))
			boat(b,rng,Vector3(-1.5,0,-2.),wear)
			for x in [-2.6,-1.5,-.4]:solids.append(Vector3(x,-2.,1.))
			b.tag.x=5.
			for k in 3:
				var from=b.verts.size()
				var at=Vector3(3.+k*.9,0,-3.8+rng.randf())
				b.box(at+Vector3(0,.25,0),Vector3(1.2,.5,1.),Color("6e7a5a")*rng.randf_range(.8,1.1))
				b.part(from,"crate",at,[[at.x,at.z,.55]],.5)
			for x in [-3.5,3.5]:
				bench(b,Vector3(x,0,2.6))
		"transit":
			# Minibus stand: a shelter, the minibus at the kerb, taxis waiting.
			b.tag.x=5.
			for x in [-2.,2.]:
				for z in [-5.6,-4.4]:b.box(Vector3(x,1.2,z),Vector3(.1,2.4,.1),Color("5d6266"))
			b.box(Vector3(0,2.45,-5.),Vector3(4.6,.12,1.7),Color("4a7aa0")*(1.-wear*.3))
			b.tag.x=3.
			b.box(Vector3(0,1.4,-5.6),Vector3(4.,1.6,.05),Color("8aa4b0"))
			b.tag.x=5.
			b.box(Vector3(0,.5,-5.1),Vector3(3.4,.08,.5),Color("8a5d3a"))
			solids.append(Vector3(-1.5,-5.,1.))
			solids.append(Vector3(1.5,-5.,1.))
			minibus(b,Vector3(-.5,0,-1.6),wear)
			for x in [-3.,-.5,2.]:solids.append(Vector3(x,-1.6,1.15))
			for k in 2:
				taxi(b,Vector3(-2.6+k*5.,0,2.8),wear)
				for x in [-1.5,0.,1.5]:solids.append(Vector3(-2.6+k*5.+x,2.8,.9))
			var booth=b.verts.size()
			piece(b,"kiosk",rng,stone,wear)
			b.place(booth,Vector3.ZERO,Basis(Vector3.UP,-PI*.5),Vector3(4.6,0,-3.))
			solids.append(Vector3(4.6,-3.,1.3))
	b.tag=old
	b.place(start,Vector3.ZERO,Basis(Vector3.UP,-yaw),L.xyz(p))
	chunk.take()
	for q in solids:
		var w=p+Vector2(q.x,q.y).rotated(yaw)
		chunk.solids.append(Vector3(w.x,w.y,q.z))
	for t in trees:
		var w=p+Vector2(t.x,t.y).rotated(yaw)
		Flora.broadleaf(b,rng,w,t.z if t.z>0. else rng.randf_range(4.5,6.))
		chunk.solids.append(Vector3(w.x,w.y,.35))

# Coffee house table with plastic chairs; after a hurried exit some lie on their side.
static func table(b,rng:RandomNumberGenerator,c:Vector3,fled:bool):
	var from=b.verts.size()
	b.box(c+Vector3(0,.72,0),Vector3(.75,.05,.75),Color("e8e4da"))
	b.box(c+Vector3(0,.36,0),Vector3(.08,.72,.08),Color("9a9a94"))
	var plastic=Color(["e8e4da","c0392b","2e6e9e"][rng.randi_range(0,2)])
	for k in 4:
		var turn=Basis(Vector3.UP,k*PI*.5+rng.randf_range(-.3,.3))
		var at=c+turn*Vector3(0,0,.62)
		if fled and rng.randf()<.35:
			var lie=turn*Basis(Vector3.RIGHT,PI*.5)
			b.box(at+turn*Vector3(0,.22,.3),Vector3(.42,.42,.42),plastic,lie)
			continue
		b.box(at+Vector3(0,.22,0),Vector3(.38,.44,.38),plastic*.9,turn)
		b.box(at+Vector3(0,.46,0),Vector3(.42,.04,.42),plastic,turn)
		b.box(at+turn*Vector3(0,.7,.2),Vector3(.42,.46,.04),plastic,turn)
	b.part(from,"light",c,[[c.x,c.z,.85]],.8)

static func stall(b,rng:RandomNumberGenerator,c:Vector3,canvas:Color,down:bool):
	var wood=Color("8a6a48")
	var from=b.verts.size()
	b.box(c+Vector3(0,.4,0),Vector3(2.6,.8,1.1),wood)
	for x in [-1.3,1.3]:
		for z in [-.6,.6]:
			if down and x>0.:continue
			b.box(c+Vector3(x,1.15,z),Vector3(.06,2.3,.06),Color("5d6266"))
	if down:
		b.box(c+Vector3(.2,1.2,0),Vector3(3.,.04,1.8),canvas,Basis(Vector3.FORWARD,-.62))
		for k in 5:
			var at=c+Vector3(rng.randf_range(-1.5,2.4),.16,rng.randf_range(-1.,1.6))
			b.box(at,Vector3(.5,.3,.35),Color("b08a52"),Basis(Vector3.UP,rng.randf()*TAU))
	else:
		b.box(c+Vector3(0,2.35,.1),Vector3(3.,.04,1.8),canvas,Basis(Vector3.RIGHT,.12))
		for k in 4:
			b.box(c+Vector3(-.95+k*.63,.95,0),Vector3(.5,.3,.36),Color("b08a52"))
			b.tag.x=0.
			b.box(c+Vector3(-.95+k*.63,1.14,0),Vector3(.42,.1,.3),Color(["c0392b","e0b13a","5d8f4a","d9822b"][rng.randi_range(0,3)]))
			b.tag.x=5.
	b.part(from,"stall",c,[[c.x-.8,c.z,.7],[c.x,c.z,.75],[c.x+.8,c.z,.7]],2.3)

static func boat(b,rng:RandomNumberGenerator,c:Vector3,wear:float):
	var hull=Color(["2e6e9e","c94a36","e8e4da","3f6e4a"][rng.randi_range(0,3)])*(1.-wear*.3)
	b.box(c+Vector3(0,.35,0),Vector3(4.,.25,1.6),Color("3a3c3e"))
	b.box(c+Vector3(0,.85,0),Vector3(4.4,.75,1.5),hull)
	b.box(c+Vector3(2.4,.95,0),Vector3(.6,.55,.9),hull)
	b.box(c+Vector3(0,1.24,0),Vector3(4.,.06,1.3),Color("a07a50"))
	b.box(c+Vector3(-.9,1.75,0),Vector3(1.,.9,1.),Color("e8e4da")*(1.-wear*.2))
	for x in [-1.4,1.4]:b.box(c+Vector3(x,.3,0),Vector3(.5,.5,1.9),Color("1c1d1e"))

static func minibus(b,c:Vector3,wear:float):
	var paint=Color("e8e4da")*(1.-wear*.15)
	b.box(c+Vector3(0,1.2,0),Vector3(6.2,1.9,2.1),paint)
	b.box(c+Vector3(0,.95,0),Vector3(6.25,.22,2.15),Color("3d7fa8"))
	b.tag.x=3.
	b.box(c+Vector3(-.3,1.65,0),Vector3(5.,.6,2.14),Color("2a3a44"))
	b.box(c+Vector3(3.11,1.5,0),Vector3(.04,.9,1.8),Color("2a3a44"))
	b.tag.x=5.
	for x in [-2.,2.]:b.box(c+Vector3(x,.35,0),Vector3(.75,.7,2.2),Color("1c1d1e"))

static func taxi(b,c:Vector3,wear:float):
	var paint=Color("e0b13a")*(1.-wear*.25)
	b.box(c+Vector3(0,.62,0),Vector3(4.3,.65,1.75),paint)
	b.tag.x=3.
	b.box(c+Vector3(-.2,1.2,0),Vector3(2.2,.55,1.6),Color("2a3a44"))
	b.tag.x=5.
	b.box(c+Vector3(-.2,1.5,0),Vector3(2.,.06,1.5),paint)
	b.box(c+Vector3(-.2,1.62,0),Vector3(.5,.18,.2),Color("1c1d1e"))
	for x in [-1.35,1.35]:b.box(c+Vector3(x,.32,0),Vector3(.62,.62,1.8),Color("1c1d1e"))

# Where streets curve away from the square lot grid, wide paved wedges are left over.
# Plant them the way a town would: lawns where there is room, then raised beds, trees
# in pits and benches. Candidates sit on a 4.3 m grid; each takes the largest piece
# that fits between the pavement, the occupied lots and everything already solid.
static func fill_courts(chunk,town:Dictionary):
	var area=Rect2(chunk.origin,Vector2.ONE*chunk.SIZE)
	var c=((chunk.origin+Vector2.ONE*32.-town.p).rotated(-town.angle)/4.3).round()
	var solids=chunk.solids.duplicate()
	# Eaves, steps and bay windows reach about a metre past the wall.
	for spec in chunk.props:
		for s in spec.solids:solids.append(Vector3(s.x,s.y,s.z+(.9 if spec.has("width") else 0.)))
	# Lawns first: the small pieces would take their room.
	var roads={}
	for large in [true,false]:
		for i in range(int(c.x)-11,int(c.x)+12):
			for j in range(int(c.y)-11,int(c.y)+12):
				var start=town.p+Vector2(i,j).rotated(town.angle)*4.3
				if not area.has_point(start) or start.distance_to(town.p)>town.radius*.72:continue
				var road=roads.get(start)
				if road==null:
					road=L.road_at(start)
					roads[start]=road
				if road[1]!=L.PAVING or absf(road[0])<(7.4 if large else 6.6) or absf(road[0])>14.5:continue
				var out=Vector2(-road[5],road[4])*signf(road[0])
				var best=start
				var room=-1.
				for step in [0.,1.4,2.8]:
					var q=start+out*step
					var r=court_room(chunk,town,area,solids,q,maxf(room,3.9 if large else 1.2))
					if r>room+.2:
						room=r
						best=q
				if room<(3.9 if large else 1.2):continue
				var rng=RandomNumberGenerator.new()
				rng.seed=hash(Vector4i(town.cell.x,town.cell.y,i,j))^L.SEED^77317
				var kind="lawn" if large else ("bed" if room>2.3 else ("pit" if room>1.6 or rng.randf()<.5 else "bench"))
				var made=court_piece(chunk,rng,best,atan2(road[5],road[4])+(PI if road[0]>0. else 0.),kind,Color("c4b49a")*rng.randf_range(.88,1.02),chunk.near(best)[2])
				chunk.solids.append_array(made)
				solids.append_array(made)
				chunk.courts.append([best,kind])

const COURT_REACH={"lawn":3.8,"bed":2.2,"pit":1.1,"bench":1.}

# Free radius around q. Lots of a neighbouring chunk count as built unless a street
# leaves no room for one, because their contents are not known here.
static func court_room(chunk,town:Dictionary,area:Rect2,solids:Array,q:Vector2,least:float)->float:
	# Cheap limits first; the road is the slowest question.
	var edge=minf(minf(q.x-area.position.x,area.end.x-q.x),minf(q.y-area.position.y,area.end.y-q.y))
	var room=minf(edge+.4,5.)
	for done in chunk.courts:room=minf(room,q.distance_to(done[0])-COURT_REACH[done[1]]-.8)
	if room<least:return room
	var g=(q-town.p).rotated(-town.angle)/13.
	for i in range(floori(g.x),floori(g.x)+2):
		for j in range(floori(g.y),floori(g.y)+2):
			var d=((g-Vector2(i,j))*13.).abs()
			var gap=maxf(d.x,d.y)-6.3
			var p=town.p+Vector2(i,j).rotated(town.angle)*13.
			if area.has_point(p):
				if not chunk.occupied.has(p):continue
				if chunk.houses.has(p):
					# The house itself is in `solids`; keep the way to its door open.
					var o=(q-p).rotated(-chunk.houses[p])
					if o.y>0.:room=minf(room,absf(o.x)-1.1)
					continue
			elif gap>=room or absf(L.road_at(p)[0])<6.8 or not Parcels.of(town).has(Vector2i(i,j)):continue
			room=minf(room,gap)
	if room<least:return room
	for s in solids:
		if absf(s.x-q.x)<8. and absf(s.y-q.y)<8.:room=minf(room,q.distance_to(Vector2(s.x,s.y))-s.z-.3)
	if room<least:return room
	# Kerb at 4.5 m, then room to walk; lamps and stops are in `solids`.
	return minf(room,absf(L.road_at(q)[0])-6.2)

static func court_piece(chunk,rng:RandomNumberGenerator,p:Vector2,yaw:float,kind:String,stone:Color,chill:float)->Array:
	var b=chunk.shadow
	var start=b.verts.size()
	var old=b.tag
	b.chill=chill
	b.tag=Vector2(5.,0.)
	var wear=Decay.condition_at(p)
	var solids=[]
	var trees=[]
	var grass=Color("5f7d3e").lerp(Color("8a8a4a"),wear*.5)*rng.randf_range(.92,1.06)
	match kind:
		"lawn":
			var h=2.6
			for sg in [-1.,1.]:
				b.box(Vector3(0,.02,sg*h),Vector3(h*2.+.3,.44,.3),stone)
				b.box(Vector3(sg*h,.02,0),Vector3(.3,.44,h*2.-.3),stone*.96)
			b.tag=Vector2(Flora.LAWN,0.)
			b.box(Vector3(0,0,0),Vector3(h*2.-.2,.36,h*2.-.2),grass)
			for k in 7:
				var at=Vector3(rng.randf_range(-2.2,2.2),.28,rng.randf_range(-2.2,2.2))
				b.box(at,Vector3(.3,.24+wear*.35,.3),grass*rng.randf_range(.75,1.15),Basis(Vector3.UP,rng.randf()*TAU))
			trees.append([Vector2(rng.randf_range(-1.,1.),rng.randf_range(-1.2,.2)),rng.randf_range(4.6,6.2)])
			for x in [-1.9,1.9]:
				for z in [-1.9,1.9]:solids.append(Vector3(x,z,.85))
			solids.append(Vector3(0,0,1.6))
		"bed":
			for sg in [-1.,1.]:
				b.box(Vector3(0,.1,sg*.8),Vector3(3.4,.6,.2),stone)
				b.box(Vector3(sg*1.6,.1,0),Vector3(.2,.6,1.4),stone*.95)
			b.tag=Vector2(5.,0.)
			b.box(Vector3(0,.08,0),Vector3(3.1,.5,1.5),Color("5a4632"))
			b.tag.x=Flora.LAWN
			for k in 6:
				var at=Vector3(-1.25+k*.5,.5,rng.randf_range(-.3,.3))
				if rng.randf()<wear*.35:continue
				b.box(at,Vector3(.55,.5+rng.randf()*.35,.6),grass*rng.randf_range(.7,1.),Basis(Vector3.UP,rng.randf()*TAU))
				if rng.randf()<.35:b.box(at+Vector3(0,.42,0),Vector3(.2,.14,.2),Color(["c9544a","d9b04a","d8d4c4"][rng.randi_range(0,2)]))
			for x in [-1.1,0.,1.1]:solids.append(Vector3(x,0,.85))
		"pit":
			for sg in [-1.,1.]:
				b.box(Vector3(0,.03,sg*.65),Vector3(1.5,.22,.2),stone)
				b.box(Vector3(sg*.65,.03,0),Vector3(.2,.22,1.1),stone*.95)
			b.tag=Vector2(5.,0.)
			b.box(Vector3(0,.02,0),Vector3(1.1,.16,1.1),Color("5a4632"))
			trees.append([Vector2.ZERO,rng.randf_range(4.2,5.6)])
			solids.append(Vector3(0,0,.5))
		"bench":
			b.tag=Vector2(5.,0.)
			bench(b,Vector3.ZERO)
	b.tag=old
	b.place(start,Vector3.ZERO,Basis(Vector3.UP,-yaw),L.xyz(p))
	chunk.take()
	for t in trees:Flora.broadleaf(b,rng,p+t[0].rotated(yaw),t[1])
	# What was taken is in the chunk's own list already.
	var out=[]
	for s in solids:
		var q=p+Vector2(s.x,s.y).rotated(yaw)
		out.append(Vector3(q.x,q.y,s.z))
	return out


# --- Alleys ------------------------------------------------------------------------
# The lane through this lot: garden walls on both sides with a gate or two, fruit
# trees leaning over, a rug-beating rail or a woodpile now and then. Local +X runs
# along the lane; walls stand 3.3 m from its centre, the lane is 2.6 m to each side.
static func alley(chunk,rng:RandomNumberGenerator,p:Vector2,yaw:float,wear:float):
	var b=chunk.shadow
	var start=b.verts.size()
	var old=b.tag
	b.tag=Vector2(5.,0.)
	var solids=[]
	var trees=[]
	var wall=Color(["c9b79a","b8a68c","d6c8ae","a99a86"][rng.randi_range(0,3)])*rng.randf_range(.9,1.04)
	for side in [-1.,1.]:
		var gate=rng.randf_range(-4.,4.)
		var gap=-99. if rng.randf()<.3 else rng.randf_range(-4.5,4.5)
		var x=-6.
		while x<6.:
			var run=1.5
			var mid=x+run*.5
			x+=run
			if absf(mid-gate)<.8:
				# Gate: a pair of piers and a faded metal leaf.
				b.box(Vector3(mid,.95,side*3.3),Vector3(1.2,1.9,.05),Color(["4a6a5a","6a4a3a","5a5f66"][rng.randi_range(0,2)])*(1.-wear*.3))
				continue
			if absf(mid-gap)<.8 and wear>.45:
				# A stretch has fallen into the lane.
				for k in 3:b.box(Vector3(mid+rng.randf_range(-.6,.6),.12,side*rng.randf_range(2.2,3.)),Vector3(.4,.22,.3),wall*.85,Basis(Vector3.UP,rng.randf()*TAU))
				continue
			var h=rng.randf_range(1.5,1.9)
			# One throw nobody reads: the rest of the chunk keeps its dice.
			rng.randf()
			var from=b.verts.size()
			b.masonry(Vector3(mid,0,side*3.3),run+.02,h,.28,wall)
			b.box(Vector3(mid,h+.05,side*3.3),Vector3(run+.06,.1,.36),wall*.82)
			b.tag.x=5.
			b.part(from,"block",Vector3(mid,0,side*3.3),[[mid-.38,side*3.3,.38],[mid+.38,side*3.3,.38]],h)
		var extra=rng.randf()
		if extra<.45:trees.append(Vector2(rng.randf_range(-4.,4.),side*5.))
		elif extra<.6:
			# Rug-beating rail in the yard.
			var c=Vector3(rng.randf_range(-3.,3.),0,side*5.)
			for dx in [-.9,.9]:b.box(c+Vector3(dx,.8,0),Vector3(.06,1.6,.06),Color("5d6266"))
			b.box(c+Vector3(0,1.55,0),Vector3(1.9,.05,.05),Color("5d6266"))
		elif extra<.75:
			var c=Vector3(rng.randf_range(-3.,3.),0,side*4.6)
			var from=b.verts.size()
			for k in 4:b.box(c+Vector3(0,.15+k*.25,0),Vector3(1.4,.24,.6),Color("7a5a3a")*rng.randf_range(.85,1.1))
			b.part(from,"stall",c,[[c.x-.4,c.z,.36],[c.x+.4,c.z,.36]],1.1)
	# Litter and weeds along the foot of the walls.
	b.tag.x=Flora.LAWN
	for k in 4:
		var c=Vector3(rng.randf_range(-5.5,5.5),.15,(2.9 if rng.randf()<.5 else -2.9))
		weeds(b,rng,c*Vector3(1,0,1),4+int(wear*5.),.35)
	b.tag=old
	b.place(start,Vector3.ZERO,Basis(Vector3.UP,-yaw),L.xyz(p))
	chunk.take()
	for q in solids:
		var w=p+Vector2(q.x,q.y).rotated(yaw)
		chunk.solids.append(Vector3(w.x,w.y,q.z))
	for t in trees:
		var w=p+t.rotated(yaw)
		Flora.broadleaf(b,rng,w,rng.randf_range(3.5,5.))
		chunk.solids.append(Vector3(w.x,w.y,.3))
