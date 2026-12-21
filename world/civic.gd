extends RefCounted
const Story=preload("res://world/aftermath.gd")
# Public and commercial buildings. Which ones a town has follows its virtual
# population (Identity); where they stand is decided once per town on street-front
# lots, the town hall beside the main square, the school with its yard, the market
# with its car park. Buildings align with the street like apartment blocks and stay
# within the 13 m lot (half extent 6.3 m along the street, up to 4.6 m deep).
const L=preload("res://world/land.gd")
const Props=preload("res://world/props.gd")
const Batch=preload("res://world/batch.gd")
const Decay=preload("res://world/decay.gd")
const Avenue=preload("res://world/avenue.gd")
const Street=preload("res://world/street.gd")
const Identity=preload("res://world/identity.gd")
const Lots=preload("res://world/lots.gd")

const PLANS=["school","health","police","townhall","fire","market"]
static var lock:=Mutex.new()
static var cache:={}

# Vector2i lot -> [kind, role]; role is "main" or "yard".
static func layout(town:Dictionary)->Dictionary:
	if town.is_empty() or town.size<1:return {}
	lock.lock()
	var hit=cache.get(town.cell)
	lock.unlock()
	if hit!=null:return hit
	var out=make_layout(town)
	lock.lock()
	if cache.size()>400:cache.clear()
	cache[town.cell]=out
	lock.unlock()
	return out

static func wanted(town:Dictionary)->Array:
	var pop=Identity.of(town).population
	var list=[]
	if town.size>=2:list.append("townhall")
	if pop>=500:
		for k in clampi(pop/9000+1,1,3):list.append("school")
	if pop>=1500:
		for k in clampi(pop/12000+1,1,2):list.append("health")
	if pop>=3000:
		for k in clampi(pop/15000+1,1,3):list.append("market")
	if pop>=5000:list.append("police")
	if pop>=20000:list.append("fire")
	return list

static func make_layout(town:Dictionary)->Dictionary:
	var out={}
	var plaza=Lots.square_lot(town)
	# Street-front lots on straight grid streets, level enough for a block.
	var spots={}
	var reach=int((town.radius-8.)/13.)
	for i in range(-reach,reach+1):
		for j in range(-reach,reach+1):
			var g=Vector2i(i,j)
			if g==plaza or (town.size==3 and g==Vector2i(1,1)):continue
			var p=town.p+Vector2(i,j).rotated(town.angle)*13.
			if p.distance_to(town.p)>town.radius-8.:continue
			var road=L.road_at(p)
			if road[6]>1. or absf(absf(road[0])-13.)>.1:continue
			var yaw=atan2(road[5],road[4])+(PI if road[0]>0. else 0.)
			if absf(sin(2.*(yaw-town.angle)))>.001:continue
			var h=L.y(p)
			var level=true
			for q in [p+Vector2(-6,-6),p+Vector2(6,6),p+Vector2(-6,6),p+Vector2(6,-6),p+Vector2(0,-6),p+Vector2(0,6),p+Vector2(-6,0),p+Vector2(6,0)]:
				if absf(L.y(q)-h)>.6:
					level=false
					break
			if level:
				for q in [p,p+Vector2(-6,-6),p+Vector2(6,6),p+Vector2(-6,6),p+Vector2(6,-6),p+Vector2(0,-6),p+Vector2(0,6),p+Vector2(-6,0),p+Vector2(6,0)]:
					if L.dist(q)<4.:
						level=false
						break
			if level:spots[g]=yaw
	var taken={}
	var order=wanted(town)
	for n in order.size():
		var kind=order[n]
		var best=null
		var score=INF
		for g in spots:
			if taken.has(g):continue
			var near=false
			for t in taken:
				if absi(t.x-g.x)<=1 and absi(t.y-g.y)<=1:near=true
			if near:continue
			var ring=Vector2(g).length()*13./town.radius
			var aim={"townhall":0.,"health":.35,"market":.4,"school":.55,"police":.5,"fire":.65}[kind]
			var s=absf(ring-aim)+.25*L.hash2(town.cell.x*67+g.x,town.cell.y*67+g.y,500+n)
			if kind=="townhall" and plaza!=Lots.NO_LOT:s=Vector2(g-plaza).length()*.1+.05*L.hash2(g.x,g.y,501)
			# Yards go beside the building along the street.
			var yard=null
			if kind in ["school","market"]:
				var along=Vector2i(Vector2.from_angle(spots[g]-town.angle).round())
				for side in [along,-along]:
					var y=g+side
					if spots.has(y) and not taken.has(y) and y!=plaza:
						yard=y
						break
				if yard==null:continue
			if s<score:
				score=s
				best=[g,yard]
		if best==null:continue
		out[best[0]]=[kind,"main"]
		taken[best[0]]=true
		if best[1]!=null:
			out[best[1]]=[kind,"yard"]
			taken[best[1]]=true
	Story.reserve(town,spots,out)
	return out

static func at(town:Dictionary,i:int,j:int)->Array:
	return layout(town).get(Vector2i(i,j),[])

# --- Buildings ---------------------------------------------------------------------

static func build(rng:RandomNumberGenerator,p:Vector2,yaw:float,chill:float,kind:String,town:Dictionary)->Dictionary:
	var b=Batch.new()
	b.chill=chill
	var fled=Identity.of(town).fate in ["panic","siege","fire"]
	var w=6.2
	var d=4.
	var tops=[]
	match kind:
		"school":
			d=4.2
			tops=[block(b,w,d,3,3.2,Color("e2d3a8"),Color("b4553a"),Color("c9b98e"))]
			porch(b,0.,d,2.8,3.3,Color("b4553a"))
			Avenue.signboard(b,0.,3.9,d+.06,"OKUL",1.4)
			b.rod(Vector3(-5.6,0,d+1.6),Vector3(-5.6,8.,d+1.6),.05,Color("c8ccd0"),5)
			b.box(Vector3(-4.85,7.5,d+1.6),Vector3(1.4,.9,.03),Color("c4302b")*(1.-Decay.condition_at(p)*.3))
		"health":
			tops=[block(b,w,d,2,3.1,Color("e8e6df"),Color("2e6e9e"),Color("d2d0c8"))]
			# Ambulance bay canopy on the right, ramp to the door.
			b.box(Vector3(3.6,3.,d+1.1),Vector3(4.4,.18,2.2),Color("e8e6df"))
			for x in [1.6,5.6]:b.box(Vector3(x,1.5,d+2.),Vector3(.18,3.,.18),Color("9a9c9e"))
			b.box(Vector3(-2.2,.2,d+.9),Vector3(3.2,.4,1.6),Color("b8b6ae"))
			for x in [-3.8,-.6]:b.box(Vector3(x,.75,d+.9),Vector3(.05,.7,1.6),Color("8a9091"))
			Props.panel(b,-2.2,1.5,d+.05,1.6,2.4,Avenue.GLASS)
			Avenue.signboard(b,-2.2,3.5,d+.06,"SAGLIK",1.4)
		"police":
			tops=[block(b,w,d,2,3.1,Color("c9cdd0"),Color("2d3f5c"),Color("b4b8bb"))]
			Avenue.signboard(b,0.,3.5,d+.06,"POLIS",1.4)
			Props.panel(b,0.,1.4,d+.05,1.6,2.5,Color("2d3f5c"))
			b.rod(Vector3(4.8,6.2,-2.),Vector3(4.8,11.,-2.),.06,Color("8a9091"),4)
			# High front wall with wire on top, a gate and a guard booth.
			var concrete=Color("a7a39b")
			for x in [-4.8,-2.4,2.4,4.8]:
				b.box(Vector3(x,1.2,6.1),Vector3(2.4,2.4,.25),concrete)
				for k in 6:b.box(Vector3(x-1.+k*.4,2.55,6.1),Vector3(.04,.3,.04),Color("5d6266"))
			b.box(Vector3(0,2.6,6.1),Vector3(9.6,.04,.04),Color("6a7070"))
			b.box(Vector3(0,1.,6.1),Vector3(2.4,2.,.06),Color("3a4a5a"))
			b.box(Vector3(-1.7,1.2,5.1),Vector3(1.2,2.4,1.2),Color("e8e6df"))
			b.box(Vector3(-1.7,2.45,5.1),Vector3(1.4,.1,1.4),Color("2d3f5c"))
			b.tag.x=3.
			b.box(Vector3(-1.7,1.5,5.71),Vector3(.9,.6,.02),Avenue.GLASS)
			b.tag.x=0.
		"townhall":
			tops=[block(b,w,d,3,3.3,Color("d9cdb3"),Color("8a7556"),Color("c4b79c"))]
			# Portico with four columns, steps and a clock above.
			var stone=Color("e3d9c2")
			b.box(Vector3(0,.15,d+1.1),Vector3(5.,.3,2.2),stone*.92)
			b.box(Vector3(0,.4,d+.9),Vector3(4.4,.2,1.8),stone*.96)
			for x in [-1.8,-.6,.6,1.8]:b.box(Vector3(x,2.,d+1.6),Vector3(.35,3.2,.35),stone)
			b.box(Vector3(0,3.75,d+1.2),Vector3(4.6,.4,2.4),stone)
			b.box(Vector3(0,4.2,d+1.2),Vector3(4.2,.5,2.),stone*.95,Basis(Vector3.RIGHT,0.))
			Avenue.signboard(b,0.,5.,d+.06,"BELEDIYE",1.4)
			b.box(Vector3(0,10.6,d-.3),Vector3(1.6,1.6,.4),stone)
			b.box(Vector3(0,10.6,d-.08),Vector3(1.2,1.2,.02),Color("ece6d6"))
			b.box(Vector3(0,10.75,d-.06),Vector3(.06,.4,.02),Color("2a2a28"))
			b.box(Vector3(.12,10.6,d-.06),Vector3(.3,.06,.02),Color("2a2a28"))
			for x in [-4.,0.,4.]:
				if x==0.:continue
				b.rod(Vector3(x,9.9,d-.4),Vector3(x,13.,d-.4),.05,Color("c8ccd0"),5)
				b.box(Vector3(x+.65,12.6,d-.4),Vector3(1.2,.8,.03),Color("c4302b"))
		"fire":
			tops=[block(b,w,d,2,3.6,Color("a2452f"),Color("e8e2d0"),Color("8c3a28"),true)]
			# Three engine bays across the front, one standing open and empty.
			for k in 3:
				var x=-4.+k*4.
				Props.panel(b,x,1.65,d+.04,3.,3.3,Color("e8e2d0"))
				if k==1 or (fled and k==2):
					Props.panel(b,x,1.55,d+.06,2.7,3.1,Color("1c1d1e"))
				else:
					for s in 6:Props.panel(b,x,.3+s*.52,d+.06,2.7,.48,Color("b8291f")*(.94+.02*s))
			Avenue.signboard(b,0.,4.25,d+.07,"ITFAIYE",1.4)
			# Hose drying tower at the back corner.
			b.box(Vector3(-4.9,6.,-2.6),Vector3(2.,12.,2.),Color("a2452f"))
			b.box(Vector3(-4.9,12.2,-2.6),Vector3(2.4,.3,2.4),Color("e8e2d0"))
			for k in 3:Props.card(b,Vector3(-4.9,7.+k*1.6,-1.58),Vector3.BACK,.5,.8,Avenue.GLASS)
		"market":
			d=4.5
			tops=[block(b,w,d,1,4.6,Color("dedad0"),Color("2f6077"),Color("c8c4ba"))]
			# Glass frontage and a wide sign band.
			b.tag.x=3.
			for k in 6:Props.panel(b,-5.+k*2.,1.6,d+.05,1.85,2.8,Color("4d6470") if k!=2 else Color("2a3a44"))
			b.tag.x=0.
			b.box(Vector3(0,3.65,d+.15),Vector3(12.4,.8,.3),Color("2f6077"))
			Avenue.signboard(b,0.,3.65,d+.32,"MARKET",1.4)
			# Cart corral and a few carts; after a panic they lie where they were left.
			b.box(Vector3(4.6,.5,d+1.3),Vector3(2.6,.05,.05),Color("9a9c9e"))
			for k in 4:
				var c=Vector3(rng.randf_range(-4.,3.),0,d+rng.randf_range(.7,1.2))
				if fled and rng.randf()<.6:cart(b,c,Basis(Vector3.UP,rng.randf()*TAU)*Basis(Vector3.FORWARD,PI*.5),true)
				else:cart(b,Vector3(3.6+k*.32,0,d+.95),Basis(Vector3.UP,PI*.5),false)
	Decay.dress(b,p,w,d,tops,0.,.6)
	Props.finish_surfaces(b)
	b.place(0,Vector3.ZERO,Basis(Vector3.UP,-yaw),L.xyz(p))
	var solids=Props.footprint(p,yaw,w,d)
	var extra=[]
	match kind:
		"school":extra=[Vector3(-5.6,d+1.6,.2)]
		"health":extra=[Vector3(1.6,d+2.,.25),Vector3(5.6,d+2.,.25),Vector3(-2.2,d+.9,.8)]
		"police":
			for x in [-5.6,-3.6,3.6,5.6]:extra.append(Vector3(x,6.1,.4))
			extra.append(Vector3(-1.7,5.1,.8))
		"townhall":
			for x in [-1.8,-.6,.6,1.8]:extra.append(Vector3(x,d+1.6,.3))
			extra.append(Vector3(0,d+1.,1.))
		"market":extra=[Vector3(4.6,d+1.3,.6)]
	for e in extra:
		var q=p+Vector2(e.x,e.y).rotated(yaw)
		solids.append(Vector3(q.x,q.y,e.z))
	return {"kind":"house","plan":kind,"width":w,"depth":d,"batch":b,"p":p,"solids":solids}

# A flat-roofed block of `floors` storeys with window bands front and back, string
# courses in the trim colour and a parapet. Returns the roof height.
static func block(b,w:float,d:float,floors:int,storey:float,wall:Color,trim:Color,base:Color,shut:=false)->float:
	var top=floors*storey+.3
	b.tag.x=1.
	b.box(Vector3(0,.3,0),Vector3(w*2.,.6,d*2.),base)
	b.tag.x=5.
	b.box(Vector3(0,top*.5+.15,0),Vector3(w*2.,top-.3,d*2.),wall)
	b.tag.x=0.
	for f in floors:
		var y=f*storey+.3
		if f>0:b.box(Vector3(0,y,0),Vector3(w*2.+.06,.18,d*2.+.06),trim)
		if shut and f==0:continue
		for face in [1.,-1.]:
			var n=Vector3(0,0,face)
			var count=6
			for k in count:
				var x=(k-(count-1)*.5)*(w*2./count)
				if f==0 and face>0. and absf(x)<1.4:continue
				Props.window(b,Vector3(x,y+storey*.55,face*d),n,1.15,storey*.45,trim*1.1,false)
		for side in [1.,-1.]:
			for k in 2:
				Props.window(b,Vector3(side*w,y+storey*.55,(k-.5)*d),Vector3(side,0,0),1.,storey*.42,trim*1.1,false)
	# Roof membrane inside a parapet.
	b.box(Vector3(0,top+.04,0),Vector3(w*2.-.3,.08,d*2.-.3),Color("6a6c68"))
	for side in [-1.,1.]:
		b.box(Vector3(0,top+.25,side*(d-.1)),Vector3(w*2.+.1,.5,.3),trim*.9)
		b.box(Vector3(side*(w-.1),top+.25,0),Vector3(.3,.5,d*2.+.1),trim*.9)
	return top+.5

static func porch(b,x:float,z:float,width:float,height:float,col:Color):
	b.box(Vector3(x,.15,z+.9),Vector3(width+.8,.3,1.8),Color("b8b0a0"))
	for s in [-1.,1.]:b.box(Vector3(x+s*width*.5,height*.5,z+1.6),Vector3(.25,height,.25),col)
	b.box(Vector3(x,height+.1,z+.9),Vector3(width+.6,.2,1.9),col)
	Props.panel(b,x,1.3,z+.05,width*.7,2.4,Avenue.GLASS)

static func cart(b,c:Vector3,turn:Basis,lying:bool):
	var steel=Color("9a9c9e")
	var lift=Vector3(0,.42 if lying else .0,0)
	b.box(c+lift+turn*Vector3(0,.7,0),Vector3(.9,.5,.55),steel*.9,turn)
	b.box(c+lift+turn*Vector3(0,.3,0),Vector3(.85,.05,.5),steel,turn)
	b.box(c+lift+turn*Vector3(-.5,.95,0),Vector3(.05,.05,.55),Color("c4302b"),turn)

# --- Yards -------------------------------------------------------------------------
# The lot beside a school or market. Drawn into the chunk's shadow batch like Lots.
static func yard(chunk,rng:RandomNumberGenerator,p:Vector2,yaw:float,kind:String,wear:float,rich:float):
	if kind=="market":
		Lots.build(chunk,rng,p,yaw,"parking",wear,rich)
		return
	var b=chunk.shadow
	var start=b.verts.size()
	var old=b.tag
	b.tag=Vector2(5.,0.)
	var solids=[]
	# Basketball court, asphalt with faded lines, a hoop at each end.
	b.box(Vector3(0,.035,-.5),Vector3(12.,.07,9.),Color("4a4d4f"))
	var line=Color("d8d4c4")*(1.-wear*.5)
	for z in [-4.9,3.9]:b.box(Vector3(0,.08,z),Vector3(11.4,.02,.08),line)
	for x in [-5.7,5.7]:b.box(Vector3(x,.08,-.5),Vector3(.08,.02,8.8),line)
	b.box(Vector3(0,.08,-.5),Vector3(.08,.02,8.8),line)
	for s in [-1.,1.]:
		var x=s*5.2
		b.box(Vector3(x,1.6,-.5),Vector3(.12,3.2,.12),Color("3d6f8f"))
		b.box(Vector3(x-s*.3,3.,-.5),Vector3(.06,1.,1.6),Color("e8e4da")*(1.-wear*.3))
		b.box(Vector3(x-s*.55,2.85,-.5),Vector3(.4,.04,.4),Color("d9822b"))
		solids.append(Vector3(x,-.5,.3))
	# High wire fence on the street side with a gate gap.
	for x in [-5.4,-3.6,-1.8,1.8,3.6,5.4]:
		b.box(Vector3(x,1.,5.6),Vector3(1.8,2.,.04),Color("4c5356"))
		b.box(Vector3(x+.9,1.,5.6),Vector3(.07,2.1,.07),Color("6a7070"))
		solids.append(Vector3(x,5.6,.4))
	# A school bag dropped on the court.
	if wear>.4:
		b.box(Vector3(rng.randf_range(-3.,3.),.15,rng.randf_range(-3.,2.)),Vector3(.35,.3,.2),Color(["c4302b","2e6e9e","e0b13a"][rng.randi_range(0,2)]),Basis(Vector3.UP,rng.randf()*TAU))
	b.tag=old
	b.place(start,Vector3.ZERO,Basis(Vector3.UP,-yaw),L.xyz(p))
	for q in solids:
		var w=p+Vector2(q.x,q.y).rotated(yaw)
		chunk.solids.append(Vector3(w.x,w.y,q.z))
