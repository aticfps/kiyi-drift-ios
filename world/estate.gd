extends RefCounted
const Flora=preload("res://world/flora.gd")
const Fleet=preload("res://world/fleet.gd")
# Sanayi sitesi: the repair estate a larger town keeps outside itself, on a through
# road away from the escape route. Two rows of workshop units face the road across
# an oily apron of wrecks waiting for parts, tyre stacks and drums.
const L=preload("res://world/land.gd")
const Avenue=preload("res://world/avenue.gd")
const Building=preload("res://world/building.gd")
const Street=preload("res://world/street.gd")
const Props=preload("res://world/props.gd")
const Batch=preload("res://world/batch.gd")
const Decay=preload("res://world/decay.gd")
const Identity=preload("res://world/identity.gd")
const Station=preload("res://world/station.gd")
const Cemetery=preload("res://world/cemetery.gd")

const OFFSET=17.
const RADIUS=20.
static var lock:=Mutex.new()
static var cache:={}

# [centre, yaw] or [] for towns without an estate.
static func site(town:Dictionary)->Array:
	if town.is_empty() or town.size<2:return []
	lock.lock()
	var hit=cache.get(town.cell)
	lock.unlock()
	if hit!=null:return hit
	var out=find(town)
	lock.lock()
	if cache.size()>400:cache.clear()
	cache[town.cell]=out
	lock.unlock()
	return out

static func find(town:Dictionary)->Array:
	var id=Identity.of(town)
	if id.population<2600:return []
	var avoid=[]
	for s in Station.sites(town):avoid.append(s[0])
	var yard=Cemetery.site(town)
	if not yard.is_empty():avoid.append(yard[0])
	var crossings=[]
	for k in 48:
		var a=k*TAU/48.
		for ring in [town.radius+50.,town.radius+64.,town.radius+80.,town.radius+100.]:
			var p=town.p+Vector2.from_angle(a)*ring
			for s in L.segments_near(p):
				if s[8]!=0. or not L.plain(int(s[11])):continue
				var sa=Vector2(s[0],s[1])
				var ab=Vector2(s[2],s[3])-sa
				var t=clampf((p-sa).dot(ab)/maxf(ab.length_squared(),.0001),0.,1.)
				var on=sa+ab*t
				var out=on.distance_to(town.p)-town.radius
				if p.distance_to(on)>18. or out<45. or out>110.:continue
				crossings.append([a,on,ab.normalized()])
	# Industry goes on the far side from the road people fled along.
	var away=id.escape+PI
	crossings.sort_custom(func(x,y):return absf(angle_difference(x[0],away))<absf(angle_difference(y[0],away)))
	for c in crossings:
		for flip in [1.,-1.]:
			var normal=c[2].orthogonal()*flip
			var centre=c[1]+normal*OFFSET
			var far=false
			for o in avoid:
				if o.distance_to(centre)<RADIUS+18.:far=true
			if far:continue
			var toward=-normal
			var yaw=atan2(-toward.x,toward.y)
			if fits(centre,yaw):return [centre,yaw]
	return []

static func fits(centre:Vector2,yaw:float)->bool:
	var h=L.y(centre)
	for x in [-13.,-6.5,0.,6.5,13.]:
		for z in [-9.,-3.,3.,8.]:
			var q=centre+Vector2(x,z).rotated(yaw)
			if L.dist(q)<6. or absf(L.y(q)-h)>1.6:return false
			if z<6. and absf(L.road_at(q)[0])<9.:return false
	return true

static func build(chunk,rng:RandomNumberGenerator,site:Array,chill:float):
	var p=site[0]
	var yaw=site[1]
	var wear=Decay.condition_at(p)
	# Concrete apron following the ground, skirted so no edge floats.
	var g=chunk.shadow
	var ground=g.verts.size()
	var old=g.tag
	g.tag=Vector2(5.,0.)
	var h=L.y(p)
	var top=Station.apron(g,p,yaw,h,Rect2(-14.,-9.5,28.,19.),Rect2(),Color("8a857c"),1.75)
	# Height of the apron under a point, as if it were the old flat slab top.
	var lift=func(x:float,z:float)->float:return top.call(x,z)-.12
	for k in 9:
		var w=Vector2(rng.randf_range(-11.,11.),rng.randf_range(1.,8.))
		g.box(Vector3(w.x,.125+lift.call(w.x,w.y),w.y),Vector3(rng.randf_range(.8,2.),.01,rng.randf_range(.6,1.4)),Color("3a3834"))
	g.tag.x=Flora.LAWN
	for k in 18:
		var w=Vector2(rng.randf_range(-13.,13.),rng.randf_range(-9.,9.))
		g.box(Vector3(w.x,.25+lift.call(w.x,w.y),w.y),Vector3(.4,.3+rng.randf()*.5,.4),Color("5d7a3c")*rng.randf_range(.8,1.1))
	g.tag=old
	g.place(ground,Vector3.ZERO,Basis(Vector3.UP,-yaw),L.xyz(p))
	# Workshop units, shutters toward the road.
	for x in [-6.6,6.6]:
		var q=p+Vector2(x,-4.6).rotated(yaw)
		chunk.props.append(Building.raise(Building.hall(rng,"garage",12.8,9.),q,yaw,chill))
	# The apron: wrecks, tyres, drums and a sign at the road.
	var b=Batch.new()
	b.chill=chill
	var solids=[]
	var rust=Color("7a4a2e")
	# Replace the left three wrecks with a lorry on the long service apron.
	var kind="semi" if L.hash2(roundi(p.x),roundi(p.y),1205)<.66 else "truck"
	var loaded=Fleet.park(chunk,p+Vector2(-4.6,3.35).rotated(yaw),yaw,kind,.68,Station.SURF)
	var recovery=loaded and Fleet.park(chunk,p+Vector2(7.5,3.52).rotated(yaw),yaw+PI,"tow",.48,Station.SURF)
	for k in 4:
		var c=Vector3(-10.5+k*6.4+rng.randf_range(-.8,.8),0,rng.randf_range(2.6,4.))
		c.y=lift.call(c.x,c.z)
		if recovery or (loaded and k<3):continue
		var start=b.verts.size()
		Street.vehicle(b,rng,k==2,.2)
		var age=rng.randf_range(.3,.7)
		for v in range(start,b.colors.size()):b.colors[v]=b.colors[v].lerp(rust,age)
		var sunk=-.22 if rng.randf()<.6 else 0.
		b.place(start,Vector3.ZERO,Basis(Vector3.UP,PI*.5+rng.randf_range(-.25,.25))*Basis(Vector3.FORWARD,rng.randf_range(-.05,.05)),c+Vector3(0,sunk,0))
		for z in [-1.4,0.,1.4]:solids.append(Vector3(c.x,c.z+z,.95))
	# Tyres and drums are loose: they go with the chunk, where a car can knock them about.
	ground=g.verts.size()
	g.tag=Vector2(5.,.5)
	for k in 5:
		var c=Vector3(rng.randf_range(-12.5,12.5),0,rng.randf_range(6.,7.2))
		if absf(c.x-12.)<2.5:continue
		c.y=lift.call(c.x,c.z)
		var n=rng.randi_range(2,5)
		var from=g.verts.size()
		var joints=[]
		for j in n:
			joints.append(g.verts.size())
			g.rod(c+Vector3(rng.randf_range(-.05,.05),j*.26,0),c+Vector3(0,j*.26+.24,0),.36,Color("232322"),8)
		g.part(from,"tyres",c,[[c.x,c.z,.4]],n*.26,joints)
	for k in 4:
		var c=Vector3(rng.randf_range(-12.,12.),0,rng.randf_range(.5,1.2))
		c.y=lift.call(c.x,c.z)
		if recovery or (loaded and c.x<3.5):continue
		var drum=[Color("2e5a8a"),Color("8a2e24"),rust][rng.randi_range(0,2)]
		var from=g.verts.size()
		if rng.randf()<.3:g.rod(c+Vector3(0,.3,-.45),c+Vector3(0,.3,.45),.3,drum,8)
		else:g.rod(c,c+Vector3(0,.9,0),.3,drum,8)
		g.part(from,"drum",c,[[c.x,c.z,.36]],.9)
	g.tag=old
	g.place(ground,Vector3.ZERO,Basis(Vector3.UP,-yaw),L.xyz(p))
	chunk.take()
	b.box(Vector3(10.,1.6,8.4),Vector3(.18,3.2,.18),Color("6b6f70"))
	b.box(Vector3(14.,1.6,8.4),Vector3(.18,3.2,.18),Color("6b6f70"))
	Avenue.signboard(b,12.,3.5,8.52,"SANAYI",1.)
	b.box(Vector3(12.,3.5,8.48),Vector3(4.,1.,.06),Color("6b6f70"))
	solids.append(Vector3(10.,8.4,.25))
	solids.append(Vector3(14.,8.4,.25))
	b.wear=maxf(wear,.55)
	Props.finish_surfaces(b)
	b.place(0,Vector3.ZERO,Basis(Vector3.UP,-yaw),L.xyz(p))
	var world=[]
	for s in solids:
		var q=p+Vector2(s.x,s.y).rotated(yaw)
		world.append(Vector3(q.x,q.y,s.z))
	chunk.props.append({"kind":"house","plan":"estate","width":13.,"depth":9.,"batch":b,"p":p,"solids":world})
