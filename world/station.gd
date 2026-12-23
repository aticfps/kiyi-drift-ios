extends RefCounted
# Fuel stations on the through roads just outside a town, where traffic enters and
# leaves. Sites are found once per town where an intercity road crosses a ring just
# beyond the last lots; one per small town, two for large ones, the escape road first.
# Local frame: +Z faces the road, whose centre is 14 m ahead.
const Flora=preload("res://world/flora.gd")
const L=preload("res://world/land.gd")
const Props=preload("res://world/props.gd")
const Batch=preload("res://world/batch.gd")
const Decay=preload("res://world/decay.gd")
const Avenue=preload("res://world/avenue.gd")
const Street=preload("res://world/street.gd")
const Identity=preload("res://world/identity.gd")

const OFFSET:=14.
const KINDS=["village","standard","burned","rusted"]
static var lock:=Mutex.new()
static var cache:={}

# [centre, yaw, kind, edge] for each station of a town.
static func sites(town:Dictionary)->Array:
	if town.is_empty() or town.size<1:return []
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
	var count=[0,1 if id.population>=110 else 0,1,2,4][town.size]
	if count==0:return []
	# Where through roads leave town, at three distances beyond the last lots.
	var crossings=[]
	for k in 96:
		var a=k*TAU/96.
		for ring in [town.radius+18.,town.radius+28.,town.radius+40.]:
			var p=town.p+Vector2.from_angle(a)*ring
			for s in L.segments_near(p):
				if s[8]!=0. or not L.plain(int(s[11])):continue
				var sa=Vector2(s[0],s[1])
				var sb=Vector2(s[2],s[3])
				var ab=sb-sa
				var t=clampf((p-sa).dot(ab)/maxf(ab.length_squared(),.0001),0.,1.)
				if p.distance_to(sa+ab*t)>2.5:continue
				crossings.append([a,sa+ab*t,ab.normalized(),Vector3i(int(s[9]),int(s[10]),int(s[11]))])
	# The road people left by first.
	crossings.sort_custom(func(x,y):return absf(angle_difference(x[0],id.escape))<absf(angle_difference(y[0],id.escape)))
	var out=[]
	for c in crossings:
		if out.size()>=count:break
		var taken=false
		for o in out:
			if absf(angle_difference((o[0]-town.p).angle(),c[0]))<.5:taken=true
		if taken:continue
		var n=out.size()
		var normal=c[2].orthogonal()
		if L.hash2(town.cell.x*71+n,town.cell.y*71,600)<.5:normal=-normal
		var centre=c[1]+normal*OFFSET
		var toward=-normal
		var yaw=atan2(-toward.x,toward.y)
		if not level(centre,yaw):
			centre=c[1]-normal*OFFSET
			toward=normal
			yaw=atan2(-toward.x,toward.y)
			if not level(centre,yaw):continue
		var roll=L.hash2(town.cell.x*73+n,town.cell.y*73,601)
		var kind="village" if town.size==1 else ("burned" if id.fate=="fire" and n==0 else ("standard" if roll<.5 else ("rusted" if roll<.85 else "burned")))
		out.append([centre,yaw,kind,c[3]])
	return out

static func level(centre:Vector2,yaw:float)->bool:
	var h=L.y(centre)
	for x in [-8.,0.,8.]:
		for z in [-6.,0.,6.]:
			var q=centre+Vector2(x,z).rotated(yaw)
			if L.dist(q)<6. or absf(L.y(q)-h)>.9:return false
			# Nothing but the through road may come near the forecourt.
			if z<6. and absf(L.road_at(q)[0])<8.:return false
	return true

# True near a station of the nearest town, to keep roadside posts and trees off it.
static func blocks(p:Vector2)->bool:
	var town=L.nearest_node(p)
	if town.is_empty() or p.distance_to(town.p)>town.radius+60.:return false
	for s in sites(town):
		if p.distance_to(s[0])<13.:return true
	return false

# Paved apron as a height field that follows the ground, with a skirt around it so
# no edge floats. Inside `core` it stays flat at `base` (the forecourt under the
# canopy) and ramps out to the ground within 2.5 m. Returns the surface height
# (relative to base) for placing things on it.
const SURF=.2
static func apron(g,p:Vector2,yaw:float,base:float,size:Rect2,core:Rect2,col:Color,step:=1.5)->Callable:
	var height=func(x:float,z:float)->float:
		var f=L.y(p+Vector2(x,z).rotated(yaw))-base
		if not core.has_area():return f+SURF
		var dx=maxf(maxf(core.position.x-x,x-core.end.x),0.)
		var dz=maxf(maxf(core.position.y-z,z-core.end.y),0.)
		var t=smoothstep(0.,2.5,Vector2(dx,dz).length())
		return maxf(lerpf(0.,f,t),f)+SURF
	var nx=ceili(size.size.x/step)
	var nz=ceili(size.size.y/step)
	var sx=size.size.x/nx
	var sz=size.size.y/nz
	var y=[]
	for i in nx+1:
		var row=[]
		for j in nz+1:row.append(height.call(size.position.x+i*sx,size.position.y+j*sz))
		y.append(row)
	var at=func(i:int,j:int)->Vector3:return Vector3(size.position.x+i*sx,y[i][j],size.position.y+j*sz)
	for i in nx:
		for j in nz:
			g.quad(at.call(i,j+1),at.call(i+1,j+1),at.call(i+1,j),at.call(i,j),col*(1.-.025*float((i+j)%2)))
	# Skirt, walked so every face looks outward.
	var edge=[]
	for i in nx+1:edge.append(Vector2i(i,nz))
	for j in range(nz-1,-1,-1):edge.append(Vector2i(nx,j))
	for i in range(nx-1,-1,-1):edge.append(Vector2i(i,0))
	for j in range(1,nz+1):edge.append(Vector2i(0,j))
	for k in edge.size()-1:
		var a=at.call(edge[k].x,edge[k].y)
		var b=at.call(edge[k+1].x,edge[k+1].y)
		g.quad(a-Vector3(0,1.6,0),b-Vector3(0,1.6,0),b,a,col*.82)
	return height

static func build(chunk,rng:RandomNumberGenerator,site:Array,chill:float)->Dictionary:
	var p:Vector2=site[0]
	var yaw:float=site[1]
	var kind:String=site[2]
	var b=Batch.new()
	b.chill=chill
	var burned=kind=="burned"
	var rusted=kind=="rusted"
	var soot=Color("2a2826")
	var brand=Color("2f6b3a") if not rusted else Color("6e5a3c")
	var paint=Color("e8e6df") if not burned else Color("4a4642")
	var solids=[]
	# Forecourt slab reaching to the road shoulder, with weeds through the joints; on
	# the ground layer so it weathers like paving rather than like a roof.
	var g=chunk.shadow
	var ground=g.verts.size()
	var old=g.tag
	g.tag=Vector2(5.,0.)
	# The forecourt sits on the highest point under the canopy and shop, so the
	# ground never shows through it.
	var h=-INF
	for x in [-7.,-3.5,0.,3.5,7.]:
		for z in [-6.,-3.,0.,3.,6.]:h=maxf(h,L.y(p+Vector2(x,z).rotated(yaw)))
	var top=apron(g,p,yaw,h,Rect2(-9.,-6.,18.,15.),Rect2(-7.,-6.,14.,12.5),Color("8e8a82") if not burned else Color("55524d"))
	for x in [-6.,0.,6.]:
		for k in 5:
			var z=-5.+k*3.
			g.box(Vector3(x,top.call(x,z)+.005,z),Vector3(.06,.01,2.9),Color("6a6760"))
	if burned:g.box(Vector3(1.,SURF+.01,3.),Vector3(6.,.02,5.),soot)
	g.tag.x=Flora.LAWN
	for k in (14 if rusted else 6):
		var w=Vector2(rng.randf_range(-8.,8.),rng.randf_range(-5.,7.))
		g.box(Vector3(w.x,top.call(w.x,w.y)+.1,w.y),Vector3(.4,.3+rng.randf()*.4,.4),Color("5d7a3c")*rng.randf_range(.8,1.1))
	g.tag=old
	g.place(ground,Vector3.ZERO,Basis(Vector3.UP,-yaw),Vector3(p.x,h,p.y))
	var big=kind!="village"
	# Pump islands under the canopy.
	var islands=[-3.,3.] if big else [0.]
	for x in islands:
		b.box(Vector3(x,.18,3.),Vector3(1.1,.24,3.4),Color("c8c4ba"))
		for z in [2.,4.]:
			var pump=Color("d8d2c4") if not burned else soot
			b.box(Vector3(x,.95,z),Vector3(.55,1.5,.4),pump)
			b.box(Vector3(x,1.45,z),Vector3(.57,.3,.42),brand if not burned else soot)
			if not burned:b.box(Vector3(x+.29,1.,z),Vector3(.04,.5,.3),Color("2a3a44"))
		solids.append(Vector3(x,3.,.8))
	if big:
		# Canopy on four columns; a burned one has come down at one corner.
		for x in [-4.5,4.5]:
			for z in [1.2,4.8]:
				if burned and x>0. and z>3.:continue
				b.box(Vector3(x,2.4,z),Vector3(.35,4.8,.35),paint*.9)
				solids.append(Vector3(x,z,.3))
		var tilt=Basis(Vector3.FORWARD,.32)*Basis(Vector3.RIGHT,-.18) if burned else Basis.IDENTITY
		var lift=Vector3(0,-1.1,0) if burned else Vector3.ZERO
		b.box(Vector3(0,4.95,3.)+lift,Vector3(11.,.5,6.),paint,tilt)
		b.box(Vector3(0,4.95,6.02)+lift,Vector3(11.,.5,.06),brand if not burned else soot,tilt)
		if not burned:Avenue.signboard(b,0.,4.95,6.06,"AKARYAKIT",1.4)
	else:
		b.box(Vector3(0,2.6,3.),Vector3(3.,.15,4.),Color("8a8f8c"),Basis(Vector3.RIGHT,.05))
		for z in [1.4,4.6]:
			b.box(Vector3(-1.3,1.3,z),Vector3(.12,2.6,.12),Color("5d6266"))
			solids.append(Vector3(-1.3,z,.2))
	# Shop with a glass front at the back.
	var shop_w=4. if big else 2.4
	var shop=Color("dedad0") if not burned else Color("3a3836")
	if rusted:shop=Color("b8a88c")
	b.tag.x=5.
	b.box(Vector3(-2.,1.6,-4.),Vector3(shop_w*2.,3.2,4.),shop)
	b.tag.x=0.
	b.box(Vector3(-2.,3.3,-4.),Vector3(shop_w*2.+.3,.2,4.3),brand if not burned else soot)
	b.tag.x=3.
	for k in int(shop_w):
		var x=-2.-shop_w+1.+k*2.
		var pane=Color("2a3a44") if not rusted else Color("6a5a44")
		Props.panel(b,x,1.5,-1.98,1.8,2.2,pane)
	b.tag.x=0.
	if rusted:
		for k in 3:Props.panel(b,-2.-shop_w+1.5+k*1.6,1.5,-1.94,1.3,.18,Color("7a5a3a"))
	for x in range(int(-shop_w),int(shop_w)+1,2):solids.append(Vector3(-2.+x,-4.,1.2))
	if burned:
		# A burned-out car by the pumps.
		var car=b.verts.size()
		Street.vehicle(b,rng,false,.2)
		for k in range(car,b.colors.size()):b.colors[k]=b.colors[k].lerp(soot,.8)
		b.place(car,Vector3.ZERO,Basis(Vector3.UP,PI*.5+.3),Vector3(6.5,-.25,2.))
		for z in [1.,2.,3.]:solids.append(Vector3(6.5,z,.9))
	# Price pylon at the road.
	b.box(Vector3(7.6,2.,7.4),Vector3(.35,8.,.35),Color("8a8f8c"))
	b.box(Vector3(7.6,5.4,7.4),Vector3(1.6,2.,.3),brand if not burned else soot)
	if not burned:
		for k in 3:b.box(Vector3(7.6,4.95+k*.4,7.57),Vector3(1.3,.28,.02),Color("e8e2d0")*(1.-.3*float(rusted)))
	solids.append(Vector3(7.6,7.4,.4))
	b.wear=Decay.condition_at(p)
	if rusted:b.wear=maxf(b.wear,.8)
	Props.finish_surfaces(b)
	b.place(0,Vector3.ZERO,Basis(Vector3.UP,-yaw),Vector3(p.x,h+SURF-.12,p.y))
	var world=[]
	for s in solids:
		var q=p+Vector2(s.x,s.y).rotated(yaw)
		world.append(Vector3(q.x,q.y,s.z))
	return {"apron_y":h+top.call(0.,8.05),"kind":"house","plan":"station","width":9.,"depth":7.5,"batch":b,"p":p,"solids":world}
