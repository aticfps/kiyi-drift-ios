extends RefCounted
const Story=preload("res://world/aftermath.gd")
# Public and commercial buildings. Which ones a town has follows its virtual
# population (Identity); where they stand is decided once per town on street-front
# lots, the town hall beside the main square, the school with its yard, the market
# with its car park. Buildings align with the street like apartment blocks and stay
# within the 13 m lot (half extent 6.3 m along the street, up to 4.6 m deep).
const L=preload("res://world/land.gd")
const Building=preload("res://world/building.gd")
const Street=preload("res://world/street.gd")
const Identity=preload("res://world/identity.gd")
const Lots=preload("res://world/lots.gd")

const PLANS=["school","health","police","townhall","fire","market","mosque"]
static var lock:=Mutex.new()
static var cache:={}

# Vector2i lot -> [kind, role]; role is "main" or "yard".
static func layout(town:Dictionary)->Dictionary:
	if town.is_empty() or town.size<1 or town.size>3:return {}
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
	if pop>=70:list.append("mosque")
	if pop>=130:
		for k in clampi(pop/2600+1,1,3):list.append("school")
	if pop>=600:
		for k in clampi(pop/3600+1,1,2):list.append("health")
	if pop>=500:
		for k in clampi(pop/2200+1,1,3):list.append("market")
	if pop>=800:list.append("police")
	if pop>=1900:list.append("fire")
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
			var aim={"townhall":0.,"health":.35,"market":.4,"school":.55,"police":.5,"fire":.65,"mosque":.25}[kind]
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

# On one lot of a town: smaller than its likes in a city (world/city.gd).
static func spec(rng:RandomNumberGenerator,kind:String)->Dictionary:
	if kind=="mosque":return Building.mosque(rng,11.4)
	return Building.hall(rng,kind,13.,10.8) if kind=="market" else Building.civic(rng,kind,13.,11.)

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
