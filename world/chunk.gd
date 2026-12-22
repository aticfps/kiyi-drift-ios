extends RefCounted
const Fleet=preload("res://world/fleet.gd")
const Identity=preload("res://world/identity.gd")
const Rural=preload("res://world/rural.gd")
const Story=preload("res://world/aftermath.gd")
# Builds one 64 m chunk as plain data, safe on a worker thread: the ground mesh arrays,
# two object batches (with and without shadows), fixed solids and breakable specs.
# The same chunk key always gives the same result.
const L=preload("res://world/land.gd")
const Batch=preload("res://world/batch.gd")
const Flora=preload("res://world/flora.gd")
const Props=preload("res://world/props.gd")
const Street=preload("res://world/street.gd")
const Avenue=preload("res://world/avenue.gd")
const Lots=preload("res://world/lots.gd")
const Civic=preload("res://world/civic.gd")
const Station=preload("res://world/station.gd")
const Cemetery=preload("res://world/cemetery.gd")
const Estate=preload("res://world/estate.gd")
const Decay=preload("res://world/decay.gd")
const Roads=preload("res://world/roads.gd")
const Forage=preload("res://life/forage.gd")
const SIZE:=64.
const N:=32
const STEP:=SIZE/N

var rng=RandomNumberGenerator.new()
var key:Vector2i
var origin:Vector2
var grid=[]
var shadow=Batch.new()
var flat=Batch.new()
var solids=[]
var props=[]
var forecourts=[]
var crops=[]
# Centres of the building lots in this chunk that something stands on.
var occupied=[]
# Lots with a plain house on them: point -> yaw. Their garden may be used up to the wall.
var houses={}
# Pieces planted on leftover paving: [point, kind].
var courts=[]
# Trees that can come down: [point, first vertex and count in the shadow batch, height,
# random state before it was built, kind, chill]. world/windfall.gd builds the same one again.
var trees=[]
# Boulders: [point, size]. For who breaks stones off them.
var rocks=[]
# Signs and stops near this chunk: [point, half width]. Tall trees must not hide them.
var views=[]
# What can be searched: [kind, point, the discs of its walls or sides].
var places=[]
var ground={}

func build(k:Vector2i)->Dictionary:
	key=k
	origin=Vector2(k)*SIZE
	rng.seed=hash(Vector3i(k.x,k.y,L.SEED))
	sample_grid()
	make_ground()
	neighbourhood()
	stations()
	Roads.town_signs(self)
	roadside()
	Roads.bridges(self)
	Roads.markings(self)
	Fleet.shore(self)
	Rural.plant(self,Rural.field(self))
	scatter()
	for spec in props:
		if spec.kind=="house" and spec.plan!="stop":places.append([spec.get("label","") if spec.get("label","")!="" else spec.plan,spec.p,spec.solids])
	return {"key":key,"ground":ground,"shadow":shadow,"flat":flat,"solids":solids,"props":props,"trees":trees,"places":places,"rocks":rocks,"finds":Forage.list(self)}

# Samples on the vertex grid plus a one-vertex border for normals.
func sample_grid():
	grid.resize((N+3)*(N+3))
	for j in N+3:
		for i in N+3:
			grid[j*(N+3)+i]=L.sample(origin+Vector2(i-1,j-1)*STEP)

func at(i:int,j:int)->PackedFloat32Array:
	return grid[(j+1)*(N+3)+i+1]

# Nearest grid sample to a point inside the chunk.
func near(p:Vector2)->PackedFloat32Array:
	var q=((p-origin)/STEP).round()
	return at(clampi(int(q.x),0,N),clampi(int(q.y),0,N))

func make_ground():
	var verts=PackedVector3Array()
	var normals=PackedVector3Array()
	var uv=PackedVector2Array()
	var uv2=PackedVector2Array()
	# Signed distance across the road: |d| alone kinks at the centre line between vertices.
	var lane=PackedFloat32Array()
	var colors=PackedColorArray()
	var idx=PackedInt32Array()
	for j in N+1:
		for i in N+1:
			var s=at(i,j)
			var p=origin+Vector2(i,j)*STEP
			verts.append(Vector3(p.x,s[0],p.y))
			var dx=at(i+1,j)[0]-at(i-1,j)[0]
			var dz=at(i,j+1)[0]-at(i,j-1)[0]
			normals.append(Vector3(-dx/(2.*STEP),1.,-dz/(2.*STEP)).normalized())
			var water=minf(s[1],maxf(s[10],-1.8))
			uv.append(Vector2(water,minf(absf(s[7]),60.)))
			lane.append(clampf(s[7],-60.,60.))
			uv2.append(Vector2(s[2],s[8]))
			colors.append(Color(s[3],s[4],s[5],s[6]))
			if i<N and j<N:
				var k=j*(N+1)+i
				idx.append_array(PackedInt32Array([k,k+1,k+N+2,k,k+N+2,k+N+1]))
	ground={"verts":verts,"normals":normals,"uv":uv,"uv2":uv2,"lane":lane,"colors":colors,"idx":idx}

func inside(p:Vector2)->bool:
	return p.x>=origin.x and p.y>=origin.y and p.x<origin.x+SIZE and p.y<origin.y+SIZE

# Segments of roads passing through this chunk, each once.
func road_segments()->Array:
	var seen={}
	var out=[]
	for bx in range(floori(origin.x/L.BUCKET),floori((origin.x+SIZE)/L.BUCKET)+1):
		for by in range(floori(origin.y/L.BUCKET),floori((origin.y+SIZE)/L.BUCKET)+1):
			for s in L.segments_near(Vector2(bx+.5,by+.5)*L.BUCKET):
				var id=Vector4(s[0],s[1],s[2],s[3])
				if seen.has(id):continue
				seen[id]=true
				out.append(s)
	return out

# One owner chunk per 13 m square. Detached footprints may rotate freely;
# blocks with shared walls must align with the edges of the square.
func neighbourhood():
	var town=L.nearest_node(origin+Vector2.ONE*32.)
	if town.is_empty() or town.p.distance_to(origin+Vector2.ONE*32.)>town.radius+46.:return
	var c=((origin+Vector2.ONE*32.-town.p).rotated(-town.angle)/13.).round()
	var plaza=Lots.square_lot(town)
	occupied=[]
	houses={}
	courts=[]
	var before=Vector3i(shadow.verts.size(),flat.verts.size(),props.size())
	var last=Vector2.INF
	for i in range(int(c.x)-4,int(c.x)+5):
		for j in range(int(c.y)-4,int(c.y)+5):
			var p=town.p+Vector2(i,j).rotated(town.angle)*13.
			var made=Vector3i(shadow.verts.size(),flat.verts.size(),props.size())
			if made!=before:occupied.append(last)
			before=made
			last=p
			if not inside(p) or p.distance_to(town.p)>town.radius-8.:continue
			var road=L.road_at(p)
			var setback=absf(road[0])
			# Deeper lots, inside blocks, take open uses only: yards, car parks, gardens.
			var interior=setback>18.5
			# A lot on an alley: the lane runs through it between garden walls.
			if road[6]>1. and setback<6.8:
				var lane=RandomNumberGenerator.new()
				lane.seed=hash(Vector4i(town.cell.x,town.cell.y,i,j))^L.SEED^5309
				Lots.alley(self,lane,p,atan2(road[5],road[4]),Decay.condition_at(p))
				continue
			if setback<6.8 or setback>34.:continue
			var local=RandomNumberGenerator.new()
			local.seed=hash(Vector4i(town.cell.x,town.cell.y,i,j))^L.SEED
			var yaw=atan2(road[5],road[4])+(PI if road[0]>0. else 0.)
			if Vector2i(i,j)==plaza:
				Lots.main_square(self,local,p,yaw,town,Decay.condition_at(p))
				continue
			var civic=Civic.at(town,i,j)
			if not civic.is_empty():
				if civic[1]=="main":
					var spec=Civic.build(local,p,yaw,near(p)[2],civic[0],town)
					props.append(spec)
					# Reserve one kerb slot per service, keeping building entrances free.
					if civic[0] in ["fire","police","school"]:
						var kind={"fire":"fire","police":"police","school":"bike"}[civic[0]]
						var at=p+Vector2(0.,8.45).rotated(yaw)
						if Street.clear_span(at,Vector2.from_angle(yaw),Fleet.SIZE[kind].x,4.25):
							Fleet.park(self,at,yaw,kind,spec.batch.wear)
					if civic[0] in ["market","health"]:Street.populate(self,spec,yaw,town,i,j)
				elif civic[1]=="scene":
					Story.new(self,p,Story.forward(yaw,Identity.of(town).escape)).yard(civic[0])
				else:Civic.yard(self,local,p,yaw,civic[0],Decay.condition_at(p),Lots.wealth(town,i,j))
				continue
			# Corners of the core, too tight for a building, become small squares.
			if setback<10.6:
				if town.size>=2 and p.distance_to(town.p)<town.radius*.7 and local.randf()<.6:
					Lots.square(self,local,p,yaw,road[1]==L.PAVING,Decay.condition_at(p))
				continue
			var zone=Avenue.zone(town,i,j,yaw)
			if not interior and zone!="" and Avenue.fits(p,yaw):
				props.append(Avenue.build(local,p,yaw,near(p)[2],zone))
				Street.populate(self,props.back(),yaw,town,i,j)
				continue
			# Built-up near the centre, thinning toward the edge of town.
			var ring=p.distance_to(town.p)/town.radius
			# Poor streets are built tight, wealthy ones leave lots to gardens.
			var rich=Lots.wealth(town,i,j)
			var density=[0.,.53,.71,.91][town.size]*lerpf(1.15,.55,smoothstep(.35,1.,ring))*lerpf(1.12,.8,rich)
			var empty=interior or local.randf()>density
			if interior and local.randf()<.4:continue
			# Outside the core, houses sit a little off the street line, as on real plots.
			# Street furniture keeps the street's own direction.
			var facing=yaw
			if not empty and ring>.45:yaw+=local.randf_range(-.16,.16)
			var h=L.y(p)
			var valid=true
			for dx in [-4.,4.]:
				for dz in [-4.,4.]:
					var q=p+Vector2(dx,dz)
					if L.dist(q)<4. or absf(L.y(q)-h)>.85:
						valid=false
						break
			if not valid:continue
			if empty:
				if not interior and Rural.village(self,town,p,yaw,ring):continue
				var kind=Lots.pick(local,town,i,j,ring)
				if kind!="":Lots.build(self,local,p,yaw,kind,Decay.condition_at(p),rich)
				continue
			var spec=Props.house(local,p,yaw,near(p)[2],town,i,j)
			houses[p]=yaw
			props.append(spec)
			Street.populate(self,spec,facing,town,i,j)
	if Vector3i(shadow.verts.size(),flat.verts.size(),props.size())!=before:occupied.append(last)
	# Wide paved corners at junctions fall between lots. Use the half-way points;
	# a building on a surrounding lot stays within 6.5 m of its centre, 9.2 m away.
	if town.size<2:return
	for i in range(int(c.x)-4,int(c.x)+4):
		for j in range(int(c.y)-4,int(c.y)+4):
			var p=town.p+(Vector2(i,j)+Vector2(.5,.5)).rotated(town.angle)*13.
			if p.distance_to(town.p)>town.radius*.7:continue
			# A block on a surrounding lot may reach 6.49 m along both axes, right up
			# to this point: allow one such lot and step 1.6 m away from it. Lots set
			# exactly on the street line also carry walls and parked cars; avoid them.
			var built=0
			var away=Vector2.ZERO
			for o in [Vector2(0,0),Vector2(1,0),Vector2(0,1),Vector2(1,1)]:
				var q=town.p+(Vector2(i,j)+o).rotated(town.angle)*13.
				var front=absf(L.road_at(q)[0])
				if front<10.6:continue
				built+=1
				if absf(front-13.)<.1:built+=9
				away=(Vector2(.5,.5)-o)*3.2
			if built>1:continue
			p+=away.rotated(town.angle)
			if not inside(p):continue
			var road=L.road_at(p)
			if absf(road[0])<6.8:continue
			var local=RandomNumberGenerator.new()
			local.seed=hash(Vector4i(town.cell.x,town.cell.y,i*2+1,j*2+1))^L.SEED
			if local.randf()>.6:continue
			var yaw=atan2(road[5],road[4])+(PI if road[0]>0. else 0.)
			Lots.square(self,local,p,yaw,road[1]==L.PAVING,Decay.condition_at(p),away==Vector2.ZERO)
	if town.size==3:Lots.fill_courts(self,town)

# Fuel stations of the towns around, built by the chunk that holds their centre.
func stations():
	var c=Vector2i(floori((origin.x+32.)/L.CELL),floori((origin.y+32.)/L.CELL))
	for dx in range(-1,2):
		for dy in range(-1,2):
			var town=L.node(c.x+dx,c.y+dy)
			for site in Station.sites(town):
				if not inside(site[0]):continue
				var local=RandomNumberGenerator.new()
				local.seed=hash(Vector2i(roundi(site[0].x),roundi(site[0].y)))^L.SEED
				props.append(Station.build(self,local,site,near(site[0])[2]))
				if site==Station.sites(town)[0]:
					Story.fuel(self,town,site,props.back().apron_y)
	for dx in range(-1,2):
		for dy in range(-1,2):
			var town=L.node(c.x+dx,c.y+dy)
			for site in Station.sites(town):
				if Rect2(origin,Vector2.ONE*SIZE).grow(24.).has_point(site[0]):forecourts.append(Vector3(site[0].x,site[0].y,13.))
			var estate=Estate.site(town)
			if not estate.is_empty():
				if Rect2(origin,Vector2.ONE*SIZE).grow(Estate.RADIUS+8.).has_point(estate[0]):forecourts.append(Vector3(estate[0].x,estate[0].y,Estate.RADIUS))
				if inside(estate[0]):
					var local=RandomNumberGenerator.new()
					local.seed=hash(Vector2i(roundi(estate[0].x),roundi(estate[0].y)))^L.SEED^907
					Estate.build(self,local,estate,near(estate[0])[2])
			var yard=Cemetery.site(town)
			if not town.is_empty() and town.size>0 and absf((origin+Vector2.ONE*32.).distance_to(town.p)-town.radius-115.)<112.:
				var camp=Story.camp(town,estate,yard,Station.sites(town))
				if not camp.is_empty() and Rect2(origin,Vector2.ONE*SIZE).grow(15.).has_point(camp[0]):
					forecourts.append(Vector3(camp[0].x,camp[0].y,10.))
					if inside(camp[0]):Story.new(self,camp[0],camp[1]).yard("camp")
			if yard.is_empty():continue
			if Rect2(origin,Vector2.ONE*SIZE).grow(24.).has_point(yard[0]):forecourts.append(Vector3(yard[0].x,yard[0].y,16.))
			if inside(yard[0]):
				var local=RandomNumberGenerator.new()
				local.seed=hash(Vector2i(roundi(yard[0].x),roundi(yard[0].y)))^L.SEED^811
				Cemetery.build(self,local,yard[0],yard[1],Decay.condition_at(yard[0]))

func on_forecourt(p:Vector2)->bool:
	for f in forecourts:
		if p.distance_to(Vector2(f.x,f.y))<f.z:return true
	return false

# A crown over a sign, or between it and the camera, which looks from +Z and down.
func hides_view(p:Vector2)->bool:
	for v in views:
		var d=p-v[0]
		if absf(d.x)<v[1]+2. and d.y>-3. and d.y<9.:return true
	return false

func roadside():
	for s in road_segments():
		# Alleys carry no lamps or posts; their walls come with the lots.
		if s[12]>1.:continue
		var a=Vector2(s[0],s[1])
		var b=Vector2(s[2],s[3])
		var length=a.distance_to(b)
		if length<.01:continue
		var dir=(b-a)/length
		var side=dir.orthogonal()
		var kind=int(s[6])
		var arc=s[7]
		var yaw=atan2(dir.y,dir.x)
		for spacing in [11.,21.,26.,42.,90.]:
			var first=ceilf(arc/spacing)*spacing
			var t=first
			while t<arc+length:
				var p=a+dir*(t-arc)
				var n=int(t/spacing)
				place_by_road(p,side,yaw,kind,spacing,n,s)
				t+=spacing

func place_by_road(p:Vector2,side:Vector2,yaw:float,kind:int,spacing:float,n:int,segment):
	if not Rect2(origin,Vector2.ONE*SIZE).grow(9.).has_point(p):return
	if on_forecourt(p):return
	var flip=1. if n%2==0 else -1.
	var town=L.nearest_node(p)
	var in_town=not town.is_empty() and p.distance_to(town.p)<town.radius
	match spacing:
		11.:
			# Young pines crowd forest tracks.
			if kind!=L.DIRT or in_town:return
			var q=p+side*flip*(4.+.8*L.hash2(n,int(p.x),5))
			if inside(q) and near(q)[3]>.55 and L.hash2(n,int(p.y),6)<.5 and clear(q,3.8) and not hides_view(q):props.append(Props.sapling(rng,q,near(q)[2]))
		21.:
			if kind!=L.PAVING or not in_town:return
			var q=p+side*5.2
			if inside(q) and clear(q,4.9):
				add_pole(Props.lamp(q,near(q)[2]),segment,n,Vector3.ZERO)
		26.:
			if kind==L.DIRT or in_town:return
			for f in [-1.,1.]:
				var q=p+side*f*5.6
				if inside(q) and clear(q,5.2):props.append(Props.post(q,near(q)[2]))
		42.:
			if kind!=L.GRAVEL or in_town:return
			var q=p+side*7.5
			var span=Vector2.from_angle(yaw)*42.
			if inside(q) and clear(q,7.) and not Roads.wire_blocked(q-span,q) and not Roads.wire_blocked(q,q+span):
				add_pole(Props.power_pole(q,yaw+PI*.5,near(q)[2]),segment,n,Vector3(-side.x,0,-side.y)*1.2)
		90.:
			var q=p+side*flip*8.5
			if not inside(q) or in_town:return
			var s=near(q)
			if s[3]>.5 and clear(q,7.):props.append(Props.pile(rng,q,yaw+rng.randf_range(-.3,.3),2+n%2,s[2]))

func add_pole(spec,segment,index,arm):
	spec.high=arm!=Vector3.ZERO
	spec.arm=arm
	spec.station=Vector4i(int(segment[9]),int(segment[10]),int(segment[11]),index)
	# Rural poles and street lights have different spacing, even along the same road.
	if spec.high:spec.station.w=-index-1
	props.append(spec)

# Away from water and from any road but the one we are beside.
func clear(q:Vector2,min_road:float)->bool:
	return near(q)[1]>3. and absf(L.road_at(q)[0])>=min_road and not on_forecourt(q)

func scatter():
	var cell=4.
	var count=int(SIZE/cell)
	for j in count:
		for i in count:
			var p=origin+(Vector2(i,j)+Vector2(rng.randf(),rng.randf()))*cell
			if on_forecourt(p):continue
			if not crops.is_empty():
				var v=(p-crops[0]).rotated(-crops[1]).abs()
				if v.x<16.5 and v.y<12.:continue
			var s=near(p)
			var road=absf(s[7])
			var water=minf(s[1],maxf(s[10],-1.8))
			var steep=Vector2(near(p+Vector2(2,0))[0]-near(p-Vector2(2,0))[0],near(p+Vector2(0,2))[0]-near(p-Vector2(0,2))[0]).length()/4.
			var town=L.nearest_node(p)
			var settled=not town.is_empty() and p.distance_to(town.p)<town.radius*.9
			if not town.is_empty() and p.distance_to(town.p)<town.radius:
				var lot=(p-town.p).rotated(-town.angle)/13.
				var delta=(lot-lot.round()).abs()
				if delta.length()<.49:continue
				if town.size==3 and minf(delta.x,delta.y)<.43:continue
			var roll=rng.randf()
			var chill=s[2]
			# Reeds stand in and around swamp pools.
			if s[4]>.4 and s[10]<3.5 and s[10]>-1.5:
				if roll<.7:reeds(p,chill)
				continue
			if water<2.5 or road<5.5:
				if water>0. and water<14. and roll<.25:tuft(p,rng.randf_range(.5,1.1),chill)
				continue
			var treeline=1.-smoothstep(300.,335.,chill)
			var tree=s[3]*.6*treeline+.015+.04*s[9]*treeline
			if settled and town.size==3 and s[8]==L.PAVING:
				# Only plant in gaps between the lots. Leave kerbs and lamps clear.
				if road>7.1 and roll<.37 and absf(L.road_at(p)[0])>7.1:
					grow(p,rng.randf_range(3.9,6.8),Flora.BROAD,chill)
					solids.append(Vector3(p.x,p.y,.23))
				continue
			if settled:tree*=.12
			# Fields and steppe stay open: room to drift.
			var open=maxf(s[5],s[6])
			tree*=1.-.92*open
			if s[4]>.5:tree=.05
			if steep>1.1:tree*=.2
			if roll<tree and hides_view(p):continue
			if roll<tree:
				var height=rng.randf_range(4.,9.6)*(1.-.4*smoothstep(290.,335.,chill))
				var leafy=(1.-smoothstep(240.,290.,chill))*(.55 if s[4]<.3 else .9)
				if s[4]>.5:grow(p,height*.7,Flora.DEAD,chill)
				elif rng.randf()<leafy*.5:grow(p,height*.85,Flora.BROAD,chill)
				else:grow(p,height,Flora.PINE,chill)
				solids.append(Vector3(p.x,p.y,.23))
				continue
			roll-=tree
			var rock=(.008+.14*s[9]+.1*smoothstep(.8,1.3,steep))*(1.-.8*open)
			if roll<rock:
				var r=rng.randf_range(.35,1.4)+(rng.randf_range(0.,2.4) if s[9]>.4 else 0.)
				var grey=Color("7b7d78").lerp(Color("9c8e80"),rng.randf())*rng.randf_range(.82,1.1)
				var b=shadow if r>.5 else flat
				b.chill=chill
				Flora.rock(b,rng,p,r,grey,1 if r>.5 else 0,rng.randf_range(.5,.85))
				if r>.6:
					solids.append(Vector3(p.x,p.y,r*.88))
					rocks.append([p,r])
				continue
			roll-=rock
			if s[5]>.5 and not settled and roll<.006:
				bale(p,chill)
				continue
			if not settled and s[3]>.17 and s[3]<.62 and roll<.17 and steep<.25 and chill<290. and road>8. and water>5. and (town.is_empty() or town.p.distance_to(p)>town.radius+5.):
				Rural.margin(self,p,chill,roll/.17)
				continue
			var cover=(1.-s[3])*.55+s[3]*.35
			if roll<cover:
				if s[3]>.5:fern(p,chill)
				else:tuft(p,rng.randf_range(.45,1.1),chill,s[6])

func grow(p:Vector2,height:float,kind:int,chill:float):
	shadow.chill=chill
	var from=shadow.verts.size()
	var state=rng.state
	Flora.tree(shadow,rng,p,height,kind)
	trees.append([p,from,shadow.verts.size()-from,height,state,kind,chill])

func tuft(p:Vector2,size:float,chill:float,dry:=0.):
	var b=flat
	b.chill=chill
	b.tag=Vector2(Flora.GRASS,0.)
	var a=L.xyz(p,-.055)
	var h=rng.randf_range(.57,1.1)*size
	var rich=rng.randf_range(.69,1.1)
	for i in 9:
		var ang=rng.randf_range(0,TAU)
		var v=Vector3(cos(ang),0,sin(ang))
		var start=a+v*rng.randf_range(.01,.19)*size
		var k=rng.randf_range(.21,.91)
		var tip=start+(v*k*.66+Vector3.UP*(1.18-k*.65)+Vector3(.18,0,0))*h
		var side=v.cross(Vector3.UP)*rng.randf_range(.023,.077)*size
		var mid=start.lerp(tip,.6)+Vector3.UP*.13*size
		var c=Color("7f9a4f").lerp(Color("c7b062"),dry*.8+rng.randf()*.3)*rich
		b.quad(start-side,start+side,mid+side*.52,mid-side*.52,c*.79)
		b.tri(mid-side*.52,mid+side*.52,tip,c)
	b.tag=Vector2.ZERO

func fern(p:Vector2,chill:float):
	var b=flat
	b.chill=chill
	b.tag=Vector2(Flora.GRASS,rng.randf())
	var base=L.xyz(p,-.05)
	var size=rng.randf_range(.45,.95)
	var green=Color("4f6a37").lerp(Color("6b7d3a"),rng.randf())
	for j in 7:
		var a=j*TAU/7.+rng.randf_range(-.2,.2)
		var dir=Vector3(cos(a),0,sin(a))
		var side=dir.cross(Vector3.UP)*.09*size
		var mid=base+dir*.45*size+Vector3.UP*.42*size
		var tip=base+dir*size+Vector3.UP*.18*size
		b.tri(base-side,base+side,mid,green*.8)
		b.quad(mid-side*1.4,mid+side*1.4,tip,tip,green)
	b.tag=Vector2.ZERO

func reeds(p:Vector2,chill:float):
	var b=flat
	b.chill=chill
	b.tag=Vector2(Flora.GRASS,rng.randf())
	var base=L.xyz(p,-.1)
	for k in rng.randi_range(5,11):
		var at=base+Vector3(rng.randf_range(-.6,.6),0,rng.randf_range(-.6,.6))
		var h=rng.randf_range(.9,1.9)
		var lean=Vector3(rng.randf_range(-.25,.25),h,rng.randf_range(-.25,.25))
		var w=Vector3(.035,0,0)
		var c=Color("6f7a3c").lerp(Color("a08f55"),rng.randf())
		b.tri(at-w,at+w,at+lean,c)
		if k%3==0:b.rod(at+lean*.82,at+lean*.97,.05,Color("5a3b26"),4)
	b.tag=Vector2.ZERO

func bale(p:Vector2,chill:float):
	var b=shadow
	b.chill=chill
	var a=rng.randf_range(0,PI)
	var dir=Vector3(cos(a),0,sin(a))*.6
	var c=L.xyz(p,.62)
	b.rod(c-dir,c+dir,.65,Color("d4b26a"),10)
	b.rod(c+dir,c+dir*1.01,.5,Color("b8964e"),10)
	solids.append(Vector3(p.x,p.y,.7))
