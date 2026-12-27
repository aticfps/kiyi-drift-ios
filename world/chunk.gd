extends RefCounted
const Fleet=preload("res://world/fleet.gd")
const Identity=preload("res://world/identity.gd")
const Rural=preload("res://world/rural.gd")
const Story=preload("res://world/aftermath.gd")
# Builds one 64 m chunk as plain data, safe on a worker thread: the ground mesh arrays,
# two object batches (with and without shadows), fixed solids and breakable specs.
# The same chunk key always gives the same result.
const L=preload("res://world/land.gd")
const Wildwood=preload("res://world/wildwood.gd")
const Batch=preload("res://world/batch.gd")
const Flora=preload("res://world/flora.gd")
const Props=preload("res://world/props.gd")
const Street=preload("res://world/street.gd")
const Avenue=preload("res://world/avenue.gd")
const Lots=preload("res://world/lots.gd")
const Civic=preload("res://world/civic.gd")
const Relics=preload("res://world/relics.gd")
const Entrance=preload("res://world/entrance.gd")
const Wayside=preload("res://world/wayside.gd")
const Passes=preload("res://world/passes.gd")
const Trackside=preload("res://world/trackside.gd")
const Yard=preload("res://world/yard.gd")
const Landmark=preload("res://world/landmark.gd")
const Outpost=preload("res://world/outpost.gd")
const Haven=preload("res://world/haven.gd")
const Cabin=preload("res://world/cabin.gd")
const Parcels=preload("res://world/parcels.gd")
const Station=preload("res://world/station.gd")
const Cemetery=preload("res://world/cemetery.gd")
const Estate=preload("res://world/estate.gd")
const Decay=preload("res://world/decay.gd")
const Roads=preload("res://world/roads.gd")
const Forage=preload("res://life/forage.gd")
const City=preload("res://world/city.gd")
const Building=preload("res://world/building.gd")
const Breakage=preload("res://world/breakage.gd")
const Meadow=preload("res://world/meadow.gd")
const Decks=preload("res://world/decks.gd")
const Kerbside=preload("res://world/kerbside.gd")
const Flyover=preload("res://world/flyover.gd")
const SIZE:=64.
# Cells of 4 m where nothing wild may stand: what a survivor built there is older than the
# plants (life/life.gd). Set while no chunk is being made.
static var yard:={}
# Houses that stood beside it already, by twice their place: those stay (life/keeper.gd).
static var beside:={}
const UNSURE:=Vector2i(1<<29,0)
const N:=32
const STEP:=SIZE/N

var rng=RandomNumberGenerator.new()
var key:Vector2i
var origin:Vector2
var grid=[]
var shadow=Batch.new()
var flat=Batch.new()
var solids=[]
# How tall the low ones among them are: lamps shine over those (drive/lights.gd).
var tops={}
# Those that belong to a road above the ground, or to what carries it: from which height to
# which they stand in the way (world/decks.gd).
var levels={}
var props=[]
var forecourts=[]
# What world/kerbside.gd set down: [kind, place, turn, half its size].
var kerbside=[]
var crops=[]
# Centres of the building lots in this chunk that something stands on.
var occupied=[]
# Log piles: they were stacked on cleared ground.
var stacks=[]
# Ground under buildings and laid-out plots of a city: [centre, yaw, half width, half depth].
var footprints=[]
# Ground of the places of world/landmark.gd, and the 4 m cells of it that are paved.
var grounds=[]
var paved={}
# Lots with a plain house on them: point -> yaw. Their garden may be used up to the wall.
var houses={}
# Pieces planted on leftover paving: [point, kind].
var courts=[]
# Trees that can come down: [point, first vertex and count in the shadow batch, height,
# random state before it was built, kind, chill]. world/windfall.gd builds the same one again.
var trees=[]
# Bushes, for whoever wants a free view: where, how large.
var shrubs:=PackedVector3Array()
# Trunks lying in the woods: [end, direction, length].
var logs=[]
# Boulders: [point, size]. For who breaks stones off them.
var rocks=[]
# Signs and stops near this chunk: [point, half width]. Tall trees must not hide them.
var views=[]
# What can be searched: [kind, point, the discs of its walls or sides].
var places=[]
var ground={}
# How many of the breakable things in the shadow batch have their discs already.
var taken:=0

# Call after placing breakable things: their discs join the solids.
func take():
	for i in range(taken,shadow.parts.size()):
		var o=shadow.parts[i]
		o.solids=o.solids.map(func(d):return Vector3(d[0].x,d[0].z,d[1]))
		for s in o.solids:low(s,o.high)
	taken=shadow.parts.size()

func build(k:Vector2i)->Dictionary:
	key=k
	origin=Vector2(k)*SIZE
	rng.seed=hash(Vector3i(k.x,k.y,L.SEED))
	sample_grid()
	make_ground()
	neighbourhood()
	stations()
	Outpost.along(self)
	Haven.along(self)
	Cabin.along(self)
	Roads.town_signs(self)
	Entrance.along(self)
	Relics.along(self)
	Wayside.along(self)
	Passes.along(self)
	Trackside.along(self)
	Decks.along(self)
	roadside()
	Roads.bridges(self)
	Roads.markings(self)
	Kerbside.along(self)
	Fleet.shore(self)
	Rural.plant(self,Rural.field(self))
	scatter()
	take()
	if not yard.is_empty():make_way()
	left_behind()
	var meadow=Meadow.sow(self)
	var stems=[]
	for i in trees.size():
		if trees[i][3]<Breakage.SLIM:stems.append([Vector3(trees[i][0].x,trees[i][0].y,0.),i])
	for stem in stems:
		for s in solids:
			if s.x==stem[0].x and s.y==stem[0].y:stem[0]=s
	stems=stems.filter(func(o):return o[0].z>0.)
	for spec in props:
		for o in spec.get("low",[]):tops[o[0]]=o[1]
		if spec.kind=="house" and spec.plan!="stop" and not spec.has("build"):places.append([spec.get("label","") if spec.get("label","")!="" else spec.plan,spec.p,spec.solids])
	var finds=Forage.list(self)
	return {"key":key,"print":print_of(finds),"ground":ground,"shadow":shadow,"flat":flat,"solids":solids,"props":props,"trees":trees,"shrubs":shrubs,"places":places,"rocks":rocks,"tops":tops,"levels":levels,"finds":finds,"stems":stems,"meadow":meadow,"swards":Meadow.split(meadow,origin,SIZE),"parts":shadow.parts.map(func(o):return Breakage.pack(shadow,o))}

# What a newer version of the generator put where he has built goes again.
func make_way():
	var mine=false
	for x in 16:
		for y in 16:if yard.has(Vector2i(((origin+Vector2(x*4.+2.,y*4.+2.))/4.).floor())):mine=true
	if not mine:return
	var hit=func(o):return yard.has(Vector2i(floori(o.x/4.),floori(o.y/4.)))
	props=props.filter(func(s):
		if beside.has(Vector2i(roundi(s.p.x*2.),roundi(s.p.y*2.))):return true
		if beside.has(UNSURE) and L.urban(s.p)==0.:return true
		return not s.solids.any(hit))
	solids=solids.filter(func(o):return not hit.call(o))

# How everything that is known by its number came out: felled trees, broken things, stones
# and finds. Another print than last time, and the numbers mean something else.
func print_of(finds:Array)->int:
	var all=PackedVector2Array()
	for t in trees:all.append(t[0])
	for r in rocks:all.append(r[0])
	for f in finds:all.append(f[1])
	for o in shadow.parts:all.append(Vector2(o.at.x,o.at.z))
	return hash([trees.size(),rocks.size(),finds.size(),all])

# In villages and small towns a car that could run again stands on the verge now and then.
# Draws no dice of its own, so nothing else in the chunk depends on it.
func left_behind():
	var middle=origin+Vector2(.5,.5)*SIZE
	var town=L.nearest_node(middle)
	if town.is_empty() or town.size>3 or town.p.distance_to(middle)>town.radius+20.:return
	if L.hash2(key.x,key.y,1730)>[0.,.045,.04,.035][town.size]:return
	for k in 26:
		var p=origin+Vector2(5.+(SIZE-10.)*L.hash2(key.x*31+k,key.y,1731),5.+(SIZE-10.)*L.hash2(key.x,key.y*31+k,1732))
		var road=L.road_at(p)
		if absf(road[0])<3.6 or absf(road[0])>11. or L.dist(p)<6. or L.slope(p).length()>.16:continue
		var yaw=Vector2(road[4],road[5]).angle()+(L.hash2(key.x,key.y,1733)-.5)*.5
		var way=Vector2.from_angle(yaw)
		var clear=absf(L.road_at(p+way*2.4)[0])>2.6 and absf(L.road_at(p-way*2.4)[0])>2.6
		for list in [solids]+props.map(func(s):return s.solids):
			for o in list:
				var q=Vector2(o.x,o.y)
				if q.distance_to(Geometry2D.get_closest_point_to_segment(q,p-way*1.5,p+way*1.5))<o.z+1.25:clear=false
		if not clear:continue
		places.append(["runner",p,[],yaw+PI*.5])
		return

# Samples on the vertex grid plus a one-vertex border for normals.
func sample_grid():
	grid.resize((N+3)*(N+3))
	for j in N+3:
		for i in N+3:
			grid[j*(N+3)+i]=L.sample(origin+Vector2(i-1,j-1)*STEP)

func at(i:int,j:int)->PackedFloat32Array:
	return grid[(j+1)*(N+3)+i+1]

# The ground as it is drawn, for what is small: asking the land itself takes far longer.
func floor_at(p:Vector2,lift:=0.)->Vector3:
	var q=(p-origin)/STEP
	var i=clampi(floori(q.x),-1,N)
	var j=clampi(floori(q.y),-1,N)
	var f=(q-Vector2(i,j)).clamp(Vector2.ZERO,Vector2.ONE)
	var a=at(i,j)[0]
	var d=at(i+1,j+1)[0]
	var h=0.
	if f.x>f.y:
		var b=at(i+1,j)[0]
		h=a+(b-a)*f.x+(d-b)*f.y
	else:
		var c=at(i,j+1)[0]
		h=a+(c-a)*f.y+(d-c)*f.x
	return Vector3(p.x,h+lift,p.y)

# Nearest grid sample to a point inside the chunk.
func near(p:Vector2)->PackedFloat32Array:
	var q=((p-origin)/STEP).round()
	return at(clampi(int(q.x),0,N),clampi(int(q.y),0,N))

func make_ground():
	var verts=PackedVector3Array()
	var normals=PackedVector3Array()
	var uv=PackedVector2Array()
	var uv2=PackedVector2Array()
	# How hard the road is, how much of a pavement it has, how far gone it is, the metre on it.
	var way=PackedFloat32Array()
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
			# Which way the water runs, and whether it is fresh.
			var run=L.stream(p) if s[1]<12. else Vector2.ZERO
			lane.append(run.x)
			lane.append(run.y)
			lane.append(L.fresh(p) if s[1]<30. else 1.)
			uv2.append(Vector2(s[2],s[8]))
			way.append_array(PackedFloat32Array([s[11]+1.,s[12],s[13],s[14]]))
			colors.append(Color(s[3],s[4],s[5],s[6]))
			if i<N and j<N:
				var k=j*(N+1)+i
				idx.append_array(PackedInt32Array([k,k+1,k+N+2,k,k+N+2,k+N+1]))
	ground={"verts":verts,"normals":normals,"uv":uv,"uv2":uv2,"lane":lane,"way":way,"colors":colors,"idx":idx}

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
	if town.size==4:
		City.build(self,town)
		return
	var c=((origin+Vector2.ONE*32.-town.p).rotated(-town.angle)/13.).round()
	var plaza=Lots.square_lot(town)
	occupied=[]
	houses={}
	courts=[]
	var before=Vector3i(shadow.verts.size(),flat.verts.size(),props.size())
	var last=Vector2.INF
	var lots=Parcels.of(town)
	for i in range(int(c.x)-5,int(c.x)+6):
		for j in range(int(c.y)-5,int(c.y)+6):
			var lot=lots.get(Vector2i(i,j))
			if lot==null:continue
			var p:Vector2=lot.p
			var made=Vector3i(shadow.verts.size(),flat.verts.size(),props.size())
			if made!=before:occupied.append(last)
			before=made
			last=p
			if Civic.at(town,i,j).has("scene") and not occupied.has(p):occupied.append(p)
			if not inside(p):continue
			var road=L.road_at(p)
			var setback:float=lot.set
			# Deeper lots, inside blocks, take open uses only: yards, car parks, gardens.
			var interior=setback>18.5
			# A lot on an alley: the lane runs through it between garden walls.
			if road[6]>1.5 and setback<6.8:
				var lane=RandomNumberGenerator.new()
				lane.seed=hash(Vector4i(town.cell.x,town.cell.y,i,j))^L.SEED^5309
				Lots.alley(self,lane,p,atan2(road[5],road[4]),Decay.condition_at(p))
				continue
			if setback<6.8 or setback>34.:continue
			var local=RandomNumberGenerator.new()
			local.seed=hash(Vector4i(town.cell.x,town.cell.y,i,j))^L.SEED
			var yaw:float=lot.yaw
			if Vector2i(i,j)==plaza:
				Lots.main_square(self,local,p,yaw,town,Decay.condition_at(p))
				continue
			if lot.has("green"):
				if lot.green==0 and plaza==Lots.NO_LOT:Lots.main_square(self,local,p,yaw,town,Decay.condition_at(p))
				else:Yard.green(self,local,p,yaw,Decay.condition_at(p))
				continue
			var civic=Civic.at(town,i,j)
			if not civic.is_empty():
				if civic[1]=="main":
					var spec=Building.raise(Civic.spec(local,civic[0],town.size==1),p,yaw,near(p)[2])
					props.append(spec)
					# Reserve one kerb slot per service, keeping building entrances free.
					if civic[0] in ["fire","police","school"]:
						var kind={"fire":"fire","police":"police","school":"bike"}[civic[0]]
						var at=p+Vector2(0.,8.45).rotated(yaw)
						if Street.clear_span(at,Vector2.from_angle(yaw),Fleet.SIZE[kind].x,4.25):
							Fleet.park(self,at,yaw,kind,spec.batch.wear)
					if civic[0] in ["market","health"]:Street.populate(self,spec,yaw,town,i,j)
				elif civic[1]=="scene":
					var way=Story.forward(yaw,Identity.of(town).escape)
					if civic[0]=="picnic":street_tree(p+Vector2(-3.,-3.5).rotated(way),5.4,near(p)[2])
					Story.new(self,p,way).yard(civic[0])
				else:Civic.yard(self,local,p,yaw,civic[0],Decay.condition_at(p),Lots.wealth(town,i,j))
				continue
			# Corners of the core, too tight for a building, become small squares.
			if setback<10.6:
				if town.size>=2 and p.distance_to(town.p)<town.radius*.7 and local.randf()<.6:
					Lots.square(self,local,p,yaw,road[1]==L.PAVING,Decay.condition_at(p))
				continue
			var zone=Avenue.zone(town,i,j,yaw)
			if not interior and zone!="" and Avenue.fits(p,yaw):
				props.append(Building.raise(terrace(local,town,p,yaw,i,j,zone),p,yaw,near(p)[2]))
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
			var home=Building.lot(local,town,Vector2i(i,j),ring,rich,lot.row) if not empty else {}
			if home.get("use","")=="house" and ring>.45:yaw+=local.randf_range(-.16,.16)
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
			var spec=Building.raise(home,p,yaw,near(p)[2]) if town.size<3 or Vector2i(i,j)!=Vector2i(1,1) else Props.clock(local,p,yaw,near(p)[2])
			houses[p]=yaw
			props.append(spec)
			Street.populate(self,spec,facing,town,i,j)
			if home.use in ["house","hut"]:Yard.around(self,town,Vector2i(i,j),lot,home,facing,rich)
	if Vector3i(shadow.verts.size(),flat.verts.size(),props.size())!=before:occupied.append(last)
	# Wide paved corners at junctions fall between lots. Use the half-way points;
	# a building on a surrounding lot stays within 6.5 m of its centre, 9.2 m away.
	if town.size<2:return
	var bent_lots=[]
	for g in lots:
		if not lots[g].row and absf(lots[g].p.x-origin.x-32.)<50. and absf(lots[g].p.y-origin.y-32.)<50.:bent_lots.append(lots[g].p)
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
				var lot=lots.get(Vector2i(Vector2(i,j)+o))
				if lot==null:continue
				var front:float=lot.set
				if front<10.6:continue
				built+=1
				if absf(front-13.)<.1:built+=9
				away=(Vector2(.5,.5)-o)*3.2
			if built>1:continue
			p+=away.rotated(town.angle)
			if not inside(p) or bent_lots.any(func(q):return q.distance_squared_to(p)<90.):continue
			var road=L.road_at(p)
			if absf(road[0])<6.8:continue
			var local=RandomNumberGenerator.new()
			local.seed=hash(Vector4i(town.cell.x,town.cell.y,i*2+1,j*2+1))^L.SEED
			if local.randf()>.6:continue
			var yaw=atan2(road[5],road[4])+(PI if road[0]>0. else 0.)
			Lots.square(self,local,p,yaw,road[1]==L.PAVING,Decay.condition_at(p),away==Vector2.ZERO)
	if town.size==3:Lots.fill_courts(self,town)

# A lot of the attached rows along a town's main streets. Built up on both sides if the
# neighbouring lots are part of the row.
func terrace(local:RandomNumberGenerator,town:Dictionary,p:Vector2,yaw:float,i:int,j:int,zone:String)->Dictionary:
	if zone=="workshops":return Building.hall(local,"garage" if local.randf()<.6 else "mill",12.4,10.4)
	var along=Vector2i(Vector2.from_angle(yaw-town.angle).round())
	var beside=[]
	for side in [-1,1]:
		var o=Vector2i(i,j)+along*side
		var q=town.p+Vector2(o).rotated(town.angle)*13.
		var road=L.road_at(q)
		beside.append(o!=Lots.square_lot(town) and Civic.at(town,o.x,o.y).is_empty() and absf(absf(road[0])-13.)<.1 and road[6]<=1. and Avenue.zone(town,o.x,o.y,yaw)=="apartments" and Avenue.fits(q,yaw))
	return Building.flats(local,13.,11.,local.randi_range(2,4),.75,beside[0],beside[1])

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
	for g in grounds:
		if Landmark.outside(g,p)<1.:return true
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
	# A motorway has things of its own (world/wayside.gd).
	if L.fast(int(segment[11])):return
	# Beside a railway the wires go from pole to pole; the rest is in world/trackside.gd.
	if L.rail(int(segment[11])):
		var q=p+side*5.4
		if spacing!=42. or not inside(q) or not clear(q,4.8) or L.on_bridge(p):return
		add_pole(Props.power_pole(q,yaw+PI*.5,near(q)[2]),segment,n,Vector3(-side.x,0,-side.y)*1.2)
		return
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
			# An avenue has them on both sides in turn.
			var q=p+side*5.2/segment[12]*(flip if segment[12]<1. else 1.)
			if inside(q) and clear(q,4.9):
				add_pole(Props.lamp(q,near(q)[2]),segment,n,Vector3.ZERO)
		26.:
			if kind==L.DIRT or in_town:return
			for f in [-1.,1.]:
				var q=p+side*f*5.6
				if inside(q) and clear(q,5.2) and not Flyover.on_ramp(q,L.y(q),.6):props.append(Props.post(q,near(q)[2]))
		42.:
			if kind==L.DIRT or in_town:return
			var q=p+side*7.5
			var span=Vector2.from_angle(yaw)*42.
			if inside(q) and clear(q,7.) and not Roads.wire_blocked(q-span,q) and not Roads.wire_blocked(q,q+span):
				add_pole(Props.power_pole(q,yaw+PI*.5,near(q)[2]),segment,n,Vector3(-side.x,0,-side.y)*1.2)
		90.:
			var q=p+side*flip*8.5
			if not inside(q) or in_town:return
			var s=near(q)
			if s[3]>.5 and clear(q,7.):
				props.append(Props.pile(rng,q,yaw+rng.randf_range(-.3,.3),2+n%2,s[2]))
				stacks.append(q)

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

# Trees stand in thickets with glades between them, 0..1.
static func thicket(p:Vector2)->float:
	return smoothstep(-.3,.22,L.n_pool.get_noise_2dv(p*.55+Vector2(913.,-271.)))

# Which tree likes this place: [kind, sort, share of the full height]. Every wood has kinds
# that are at home in it: the shares drift over a few hundred metres.
func species(p:Vector2,s:PackedFloat32Array)->Array:
	var chill=s[2]
	var F=Flora
	var many=[]
	var water=minf(s[1],s[10])
	if s[4]>.3:many=[[.26,F.DEAD,0,.7],[.3,F.BROAD,F.WILLOW,.72],[.32,F.BROAD,F.ALDER,.8],[.16,F.BROAD,F.BIRCH,.8]]
	elif s[6]>.5:
		many=[[.34,F.PINE,F.JUNIPER,.55],[.16,F.BROAD,F.OAK,.55],[.2,F.BROAD,F.FRUIT,.5],[.14,F.BROAD,0,.48],[.12,F.PINE,F.RED_PINE,.7],[.05,F.DEAD,0,.6]]
		if chill<215.:many.append([.3,F.BROAD,F.OLIVE,.55])
	else:
		var cold=smoothstep(238.,282.,chill)
		var warm=1.-smoothstep(196.,232.,chill)
		var mild=maxf(0.,1.-cold-warm)
		var damp=smoothstep(.55,.95,s[3])
		var sea=1.-smoothstep(120.,320.,s[1])
		many=[
			[cold*.46+mild*.1,F.PINE,0,1.05],[cold*.26+mild*.05,F.PINE,F.FIR,1.15],
			[cold*.1+mild*.07,F.BROAD,F.BIRCH,.88],[cold*.08+mild*.02,F.BROAD,F.ROWAN,.6],
			[(1.-absf(chill-262.)/26.)*(.3+.5*s[9])*.6,F.PINE,F.CEDAR,1.],
			[warm*.36+mild*.03,F.PINE,F.RED_PINE,1.],[warm*(.05+.2*sea),F.PINE,F.STONE_PINE,.95],
			[warm*.14*(1.-damp*.7),F.BROAD,F.OLIVE,.55],[warm*.09,F.PINE,F.CYPRESS,1.05],
			[warm*.1+mild*(.2+.1*(1.-damp)),F.BROAD,F.OAK,1.],[mild*.36*damp,F.BROAD,F.BEECH,1.15],
			[mild*.15,F.BROAD,F.MAPLE,.88],[mild*.15+warm*.07,F.BROAD,0,.86],[(mild+warm)*.05*(1.-damp*.6),F.BROAD,F.FRUIT,.5],
			[.018,F.DEAD,0,.85]]
		# Along lakes and pools, and in rows by the fields.
		if water<60. and chill<275.:many.append_array([[.16,F.BROAD,F.WILLOW,.95],[.12,F.BROAD,F.POPLAR,.95],[.2,F.BROAD,F.ALDER,.8],[.13*(1.-cold),F.BROAD,F.PLANE,1.1]])
		if s[5]>.4:many.append_array([[.8,F.BROAD,F.POPLAR,1.1],[.3,F.BROAD,F.FRUIT,.5],[.25,F.BROAD,F.OAK,.95]])
	var sum=0.
	for row in many:
		if row[0]<=0.:continue
		var home=L.n_pool.get_noise_2dv(p*.13+Vector2(row[2]*371.,row[1]*-211.+77.))
		row[0]*=lerpf(.18,2.3,smoothstep(-.3,.42,home))
		sum+=row[0]
	var roll=rng.randf()*sum
	for row in many:
		if row[0]<=0.:continue
		roll-=row[0]
		if roll<=0.:return row.slice(1)
	return many[0].slice(1)

# For streets, squares and gardens.
func garden_tree(chill:float)->Array:
	var roll=rng.randf()
	if chill<222.:return [Flora.BROAD,[Flora.PLANE,Flora.OLIVE,Flora.FRUIT,Flora.USUAL,Flora.MAPLE][int(roll*5.)]] if roll<.82 else [Flora.PINE,Flora.CYPRESS]
	return [Flora.BROAD,[Flora.USUAL,Flora.MAPLE,Flora.USUAL,Flora.FRUIT,Flora.POPLAR,Flora.BIRCH][int(roll*6.)]]

# The cells of a chunk along a Hilbert curve: neighbours follow each other. The meshes are cut
# in that order (World.SLICE), so each covers a patch some 16 m wide and one of which nothing
# is in the picture is not drawn. Row by row they were strips as long as the chunk.
const CELLS:=16
static var winding:=curve()
static func curve()->Array:
	var out=[]
	for d in CELLS*CELLS:
		var t=d
		var q=Vector2i.ZERO
		var s=1
		while s<CELLS:
			var rx=1&(t/2)
			var ry=1&(t^rx)
			if ry==0:
				if rx==1:q=Vector2i(s-1,s-1)-q
				q=Vector2i(q.y,q.x)
			q+=Vector2i(rx,ry)*s
			t/=4
			s*=2
		out.append(q)
	return out

func scatter():
	var cell=SIZE/CELLS
	# Nobody wakes up in a tree.
	var beds=L.camps.filter(func(c):return Rect2(origin,Vector2.ONE*SIZE).grow(4.).has_point(c))
	for at in winding:
		var i=at.x
		var j=at.y
		var p=origin+(Vector2(i,j)+Vector2(rng.randf(),rng.randf()))*cell
		if on_forecourt(p):continue
		if not yard.is_empty() and yard.has(Vector2i((p/4.).floor())):continue
		if not crops.is_empty():
			var v=(p-crops[0]).rotated(-crops[1]).abs()
			if v.x<16.5 and v.y<12.:continue
		var s=near(p)
		var road=absf(s[7])
		var water=minf(s[1],maxf(s[10],-1.8))
		var town=L.nearest_node(p)
		var settled=not town.is_empty() and p.distance_to(town.p)<town.radius*.9
		if not town.is_empty() and town.size==4 and p.distance_to(town.p)<town.radius-20.:
			weeds(p,s,road,water)
			continue
		if not town.is_empty() and p.distance_to(town.p)<town.radius:
			var lot=(p-town.p).rotated(-town.angle)/13.
			var delta=(lot-lot.round()).abs()
			if delta.length()<.49 or occupied.any(func(o):return o.distance_squared_to(p)<44.):continue
			if town.size==3 and minf(delta.x,delta.y)<.43:continue
		var chill=s[2]
		if settled:
			var roll=rng.randf()
			if water<2.5 or road<5.5:continue
			if town.size==3 and s[8]==L.PAVING:
				# Only plant in gaps between the lots. Leave kerbs and lamps clear.
				if road>7.1 and roll<.37 and absf(L.road_at(p)[0])>7.1:street_tree(p,rng.randf_range(3.9,6.8),chill)
				continue
			if roll<.015+s[3]*.07:
				if not hides_view(p):street_tree(p,rng.randf_range(3.6,7.),chill)
			elif roll<.5:tuft(p,rng.randf_range(.45,1.1),chill,s[6])
			continue
		var steep=Vector2(near(p+Vector2(2,0))[0]-near(p-Vector2(2,0))[0],near(p+Vector2(0,2))[0]-near(p-Vector2(0,2))[0]).length()/4.
		if Flyover.covered(p,4.):
			if rng.randf()<.4 and water>2.5 and road>5.5:tuft(p,rng.randf_range(.3,.8),chill)
			continue
		if beds.any(func(c):return c.distance_to(p)<3.6) or Cabin.covers(p):
			tuft(p,rng.randf_range(.3,.8),chill)
			continue
		wild(p,s,road,water,steep,town)

func wild(p:Vector2,s:PackedFloat32Array,road:float,water:float,steep:float,town:Dictionary):
	var roll=rng.randf()
	var chill=s[2]
	var woods=s[3]
	var marsh=s[4]>.4
	if marsh and s[1]>14. and s[10]<=-1.2:
		Wildwood.marsh(self,p,s,road)
		return
	if s[1]<9. and road>5.5 and L.stream(p)!=Vector2.ZERO:
		bank(p,s,roll,chill)
		if s[1]<2.5:return
	if water<2.5 or road<5.5:
		if water>0. and water<14. and roll<.25 and (road>5.5 or s[1]>16.):tuft(p,rng.randf_range(.5,1.1),chill)
		return
	for q in stacks:
		if p.distance_squared_to(q)<16.:return
	if marsh and Wildwood.marsh(self,p,s,road):return
	var thick=thicket(p)
	var wood=Wildwood.stand(p)
	var treeline=1.-smoothstep(296.,338.,chill)
	# Fields and steppe stay open: room to drift.
	var open=maxf(s[5],s[6])
	var tree=(woods*lerpf(.26,.72,thick)*Wildwood.crowd(wood)*treeline+.013+.05*s[9]*treeline)*(1.-.92*open)
	# Rivers draw a line of trees through open country.
	if s[1]<24. and s[1]<s[10] and open<.9 and L.fresh(p)>.5:tree=maxf(tree,.2*treeline)
	if steep>1.1:tree*=.25
	if roll<tree:
		if hides_view(p):return
		var pick=species(p,s)
		var height=Wildwood.height(rng,wood,thick*woods)
		height=maxf(2.2,height*pick[2]*(1.-.45*smoothstep(288.,338.,chill)))
		plant(p,height,pick[0],chill,pick[1])
		if height>8. and woods>.7 and wood[0]>.4 and rng.randf()<.55:Wildwood.overgrow(self,p,height,.12+height*.012,chill)
		return
	roll=rng.randf()
	# Boulders lie in fields, with open slopes between them.
	var strewn=smoothstep(-.05,.5,L.n_pool.get_noise_2dv(p*.4+Vector2(-377.,641.)))
	var rock=(.012+(.02+.2*strewn)*s[9]+.1*smoothstep(.75,1.2,steep)+.05*smoothstep(.1,.45,strewn)*woods)*(1.-.55*s[6])*(1.-.95*s[5])
	# On mountain sides the rock comes through in bands that follow the slope.
	if s[9]>.2 and steep>.34 and road>13.:
		var old=L.wilds(p)<.5
		var band=fposmod(s[0]/17.+L.n_pool.get_noise_2dv(p*.35)*.8,1.) if old else .45-.4*smoothstep(.62,1.05,steep)
		if band<.2 and L.n_pool.get_noise_2dv(p*.6+Vector2(55.,-831.))>(-.12 if old else -.3):
			ledge(p,s,chill)
			return
		if band<.42 and roll<.5:
			pebbles(p,chill,true)
			return
	if roll<rock:
		boulder(p,s,steep,chill)
		return
	roll-=rock
	if s[5]>.5:
		var plot=L.plot(p)
		if plot[1]>3.:
			if roll<.012 and int(plot[0]) in [0,4] and steep<.2:
				bale(p,chill)
				return
		elif plot[1]<1.7 and road>8. and water>5. and steep<.7 and hedge(p,plot,chill):return
	if woods>.17 and woods<.62 and roll<.15 and steep<.25 and chill<290. and road>8. and water>5. and (town.is_empty() or town.p.distance_to(p)>town.radius+5.):
		Rural.margin(self,p,chill,roll/.15)
		return
	roll=rng.randf()
	if chill>318.:
		# Above the trees: juniper, short grass, then only stone.
		var alive=1.-smoothstep(352.,470.,chill)
		if roll<.09*alive:shrub(p,rng.randf_range(.35,.75),Flora.LOW_JUNIPER,chill)
		elif roll<.17*alive:shrub(p,rng.randf_range(.3,.5),Flora.HEATHER,chill)
		elif roll<.27*alive:flowers(p,chill,4)
		elif roll<.27*alive+.16:pebbles(p,chill)
		return
	if s[6]>.3:
		var dry=s[6]
		if roll<.42*dry:
			for k in 6:plume(p+Vector2(rng.randf_range(-1.6,1.6),rng.randf_range(-1.6,1.6)),chill)
		elif roll<.88*dry:cushion(p,chill)
		elif roll<.93*dry:shrub(p,rng.randf_range(.5,.95),Flora.THORN if rng.randf()<.7 else Flora.BROOM,chill)
		elif roll<.96:tuft(p,rng.randf_range(.5,1.),chill,dry)
		else:pebbles(p,chill)
		return
	if chill<232. and s[1]<150. and s[1]>13. and roll<.13:
		shrub(p,rng.randf_range(.6,1.2),Flora.MAQUIS if roll<.1 else Flora.BROOM,chill)
		return
	if woods>.35 and roll<.12*woods*(1.25-thick*.6)*(1.-wood[1]):
		# Rosebay in the damp mountain woods, hazel everywhere else.
		shrub(p,rng.randf_range(.6,1.35),Flora.ROSEBAY if woods>.8 and L.n_pool.get_noise_2dv(p*.3+Vector2(77.,19.))>.12 else Flora.HAZEL,chill)
		return
	if road>8. and water>4. and open<.3 and roll>.985:
		shrub(p,rng.randf_range(.6,1.),Flora.BROOM if chill<235. else Flora.HAZEL,chill)
		return
	roll=rng.randf()
	if woods>.5:
		Wildwood.floor(self,p,s,road,wood,thick)
		return
	# Open ground: flowers and single tufts in the grass (world/meadow.gd).
	var lush=smoothstep(-.25,.3,L.n_pool.get_noise_2dv(p*.32+Vector2(-93.,402.)))*(1.-.75*s[5])
	if roll<.13+.1*lush:tuft(p,rng.randf_range(.55,1.1),chill,s[6]+.4*s[5])
	elif roll<.3+.08*lush:flowers(p,chill,8)
	elif roll<.33 and road>8.:pebbles(p,chill)

# Along the edge of a field: thorn and hazel, oaks and poplars left standing in the row, and
# the stones that generations have carried out of the furrows.
func hedge(p:Vector2,plot:PackedFloat32Array,chill:float)->bool:
	var roll=rng.randf()
	if plot[5]<.5:
		if roll<.05:pebbles(p,chill,true)
		return roll<.05
	if roll<.5:shrub(p,rng.randf_range(.75,1.5),Flora.HAZEL if rng.randf()<.6 else Flora.THORN,chill)
	elif roll<.63 and not hides_view(p):
		var sort=[Flora.OAK,Flora.POPLAR,Flora.FRUIT,Flora.USUAL][int(plot[4]*4.)]
		plant(p,rng.randf_range(4.6,9.),Flora.BROAD,chill,sort)
	elif roll<.78:pebbles(p,chill,true)
	return roll<.78

# Dice of one plant alone: changing how it looks moves nothing else in the world.
func dice(p:Vector2)->RandomNumberGenerator:
	var own=RandomNumberGenerator.new()
	own.seed=hash(Vector2i((p*50.).round()))^L.SEED
	return own

func street_tree(p:Vector2,height:float,chill:float):
	var pick=garden_tree(chill)
	plant(p,height*(.8 if pick[1] in [Flora.OLIVE,Flora.FRUIT] else 1.),pick[0],chill,pick[1])

func low(disc:Vector3,high:float):
	solids.append(disc)
	tops[disc]=high

func plant(p:Vector2,height:float,kind:int,chill:float,sort:int):
	grow(p,height,kind,chill,sort)
	solids.append(Vector3(p.x,p.y,.23 if height<9. else (.3 if height<12.5 else .38)))

# A stone; on the mountains bigger, on steep ground a crag of several.
func boulder(p:Vector2,s:PackedFloat32Array,steep:float,chill:float):
	var sort=Flora.stone_at(p,s[6],chill)
	var crag=s[9]>.4 and rng.randf()<.1+.25*smoothstep(.5,1.,steep)
	var few=rng.randi_range(2,4) if crag else (1 if rng.randf()<.55 else rng.randi_range(2,3))
	var first=0.
	for k in few:
		var r=rng.randf_range(.35,1.4)+(rng.randf_range(0.,2.4) if s[9]>.4 else 0.)
		if crag:r=rng.randf_range(1.6,3.6)
		elif k>0:r=first*rng.randf_range(.25,.55)
		if k==0:first=r
		var q=p if k==0 else p+Vector2.from_angle(k*2.2+rng.randf())*(rng.randf_range(1.8,3.4) if crag else first*1.1+r*.7)
		stone(q,r,rng.randf_range(.7,1.15) if crag else rng.randf_range(.5,.85),sort,chill)

func stone(q:Vector2,r:float,squash:float,sort:int,chill:float,lift:=0.):
	if absf(near(q)[7])<5.5+r:return
	var b=shadow if r>.5 else flat
	b.chill=chill
	Flora.rock(b,dice(q),floor_at(q,lift),r,squash,sort)
	if r>.6:
		low(Vector3(q.x,q.y,r*.88),r*squash*1.25)
		rocks.append([q,r])

# Beside and in running water: worn stones, gravel bars, reeds, drowned branches.
func bank(p:Vector2,s:PackedFloat32Array,roll:float,chill:float):
	if s[1]<.8:
		if s[1]>-3.5 and roll<.16:
			for k in rng.randi_range(1,3):
				var q=p+Vector2(rng.randf_range(-1.6,1.6),rng.randf_range(-1.6,1.6))*k*.7
				stone(q,rng.randf_range(.3,.95) if k==0 else rng.randf_range(.2,.55),rng.randf_range(.45,.7),Flora.stone_at(p,s[6],chill),chill)
		elif s[1]>-1.6 and roll<.3 and s[2]<300.:reeds(p,chill)
		return
	if roll<.24:pebbles(p,chill,roll<.1)
	elif roll<.42 and chill<300.:reeds(p,chill)
	elif roll<.62:tussock(p,chill)
	elif roll<.8:fern(p,chill)
	elif roll<.83:twigs(p,chill)

# A step of living rock along the slope: blocks side by side, half in the hillside.
func ledge(p:Vector2,s:PackedFloat32Array,chill:float):
	var up=Vector2(near(p+Vector2(2,0))[0]-near(p-Vector2(2,0))[0],near(p+Vector2(0,2))[0]-near(p-Vector2(0,2))[0]).normalized()
	var along=up.orthogonal()
	var sort=Flora.stone_at(p,s[6],chill)
	for k in 2:
		var q=p+along*(k*2.6-1.3+rng.randf_range(-.4,.4))+up*rng.randf_range(-.5,.5)
		stone(q,rng.randf_range(1.5,2.7),rng.randf_range(.75,1.25),sort,chill,-.35)

func shrub(p:Vector2,size:float,sort:int,chill:float):
	shrubs.append(Vector3(p.x,p.y,size))
	shadow.chill=chill
	Flora.bush(shadow,dice(p),p,size,sort)

# A trunk that came down by itself long ago. It is in the way like any other.
func log_at(p:Vector2,road:float,chill:float):
	var dir=Vector2.from_angle(rng.randf_range(0.,TAU))
	var length=rng.randf_range(2.6,5.4)
	var r=rng.randf_range(.17,.3)
	if not lies_free(p,dir,length,r,road):return
	shadow.chill=chill
	Flora.fallen(shadow,dice(p),p,dir,length,r)
	lay_down(p,dir,length,r)

# Whether a trunk can lie there: off the road, within the chunk, over nothing else.
func lies_free(p:Vector2,dir:Vector2,length:float,_r:float,road:float)->bool:
	if road<length+6. or not inside(p+dir*length):return false
	for o in solids:
		var q=Vector2(o.x,o.y)
		if q.distance_to(Geometry2D.get_closest_point_to_segment(q,p,p+dir*length))<o.z+.45:return false
	return true

func lay_down(p:Vector2,dir:Vector2,length:float,r:float):
	for k in int(length/.5)+1:
		var q=p+dir*k*.5
		low(Vector3(q.x,q.y,r+.04),r*2.)
	logs.append([p,dir,length])

# Between the houses of a city: weeds through the paving, now and then a young tree.
func weeds(p:Vector2,s:PackedFloat32Array,road:float,water:float):
	var roll=rng.randf()
	if water<2.5 or road<4.4 or City.covered(self,p,.2):return
	if road<6.8:
		if roll<.05:tuft(p,rng.randf_range(.3,.6),s[2],.5)
	elif roll<.02:
		if not City.covered(self,p,1.):
			street_tree(p,rng.randf_range(2.6,5.),s[2])
	elif roll<.34:tuft(p,rng.randf_range(.45,1.1),s[2],s[6])

func grow(p:Vector2,height:float,kind:int,chill:float,sort:=Flora.USUAL):
	shadow.chill=chill
	var from=shadow.verts.size()
	var own=dice(p)
	var state=own.state
	Flora.tree(shadow,own,p,height,kind,sort)
	trees.append([p,from,shadow.verts.size()-from,height,state,kind,chill,sort])

func tuft(p:Vector2,size:float,chill:float,dry:=0.):
	flat.chill=chill
	var from=flat.verts.size()
	Flora.blades(flat,rng,floor_at(p,-.055),size*rng.randf_range(.8,1.15),Flora.TUFT,dry)
	# While somebody still swept the pavements. The dice fall as they would have.
	if Decay.Era.whole>0.:
		var town=L.nearest_node(p)
		if not town.is_empty() and p.distance_to(town.p)<town.radius+30.:flat.cut(from)

func fern(p:Vector2,chill:float):
	flat.chill=chill
	Flora.blades(flat,rng,floor_at(p,-.05),rng.randf_range(.45,.95),Flora.FERN)

# Flowers of one kind in a loose drift; which one changes from meadow to meadow.
const BLOOMS:=[Color("d4402f"),Color("efe9dc"),Color("e8c53a"),Color("6f7fd0"),Color("a77cc4"),Color("e58fb0")]
func flowers(p:Vector2,chill:float,n:int,which:=-1):
	var b=flat
	b.chill=chill
	var sort=clampi(int((L.n_pool.get_noise_2dv(p*.17+Vector2(611.,-47.))+.55)*5.6+rng.randf_range(-.4,.4)),0,5)
	if which>=0:sort=which
	var col=BLOOMS[sort]
	b.tag=Vector2(Flora.GRASS,rng.randf())
	var from=b.normals.size()
	for i in n:
		var root=floor_at(p+Vector2(rng.randf_range(-1.7,1.7),rng.randf_range(-1.7,1.7)),-.03)
		var h=rng.randf_range(.22,.5)
		var top=root+Vector3(rng.randf_range(-.06,.1),h,rng.randf_range(-.06,.06))
		b.tri(root-Vector3.RIGHT*.035,root+Vector3.RIGHT*.035,top,Color("5f8038"))
		var r=rng.randf_range(.075,.125)
		var tone=col*rng.randf_range(.88,1.08)
		if sort>2 and sort<5:
			# Spikes of small bells.
			b.tri(top+Vector3(-r*.7,-.1,0),top+Vector3(r*.7,-.1,0),top+Vector3(0,.2,0),tone)
			b.tri(top+Vector3(0,-.1,-r*.7),top+Vector3(0,-.1,r*.7),top+Vector3(0,.16,0),tone*.86)
		else:
			b.tri(top+Vector3(-r,.02,-r*.6),top+Vector3(0,.02,r),top+Vector3(r,.02,-r*.6),tone)
			b.tri(top+Vector3(-r,.03,r*.6),top+Vector3(r,.03,r*.6),top+Vector3(0,.03,-r),tone*.92)
	upright(from)
	b.tag=Vector2.ZERO

# Broken twigs and a branch on the forest floor.
func twigs(p:Vector2,chill:float):
	var b=flat
	b.chill=chill
	b.tag=Vector2(0.,rng.randf())
	for i in rng.randi_range(3,5):
		var a=rng.randf()*TAU
		var q=p+Vector2(rng.randf_range(-1.,1.),rng.randf_range(-1.,1.))
		var d=Vector2.from_angle(a)*rng.randf_range(.25,.8)
		b.rod(floor_at(q,.03),floor_at(q+d,.05),.028,Color("5e4c38").lerp(Color("85715a"),rng.randf()),3,.012,false)
	b.tag=Vector2.ZERO

# Next generation: knee-high, of a few sprays.
func seedling(p:Vector2,chill:float):
	var b=flat
	b.chill=chill
	var needles=chill>250. or rng.randf()<.35
	b.tag=Vector2(Flora.NEEDLES if needles else Flora.LEAVES,rng.randf())
	var h=rng.randf_range(.5,1.2)
	var own=dice(p)
	if needles:Flora.whorls(b,own,floor_at(p,-.05),Vector3.UP,h,.08,4,6,h*.38,.2,func(k):return lerpf(1.,.2,k),Color("3f6a48"))
	else:Flora.crown(b,own,floor_at(p,h*.6),Vector3(.34,.5,.34)*h,Color("6b8a40"),9,.3,1.2)
	b.tag=Vector2.ZERO

# Thin blades are lit like the ground they grow from, not each by its own side.
func upright(from:int):
	for i in range(from,flat.normals.size()):flat.normals[i]=Vector3.UP

# Sedge: a dense dome of narrow blades on its own little mound.
func tussock(p:Vector2,chill:float):
	flat.chill=chill
	Flora.blades(flat,rng,floor_at(p,-.05),rng.randf_range(.6,1.1),Flora.SEDGE)

# Round leaves on the still water of a pool, now and then a white flower.
func lilies(p:Vector2,chill:float):
	var b=flat
	b.chill=chill
	b.tag=Vector2(Flora.LAWN,rng.randf())
	for k in rng.randi_range(4,8):
		var q=p+Vector2(rng.randf_range(-1.5,1.5),rng.randf_range(-1.5,1.5))
		if near(q)[10]>-1.:continue
		var c=L.xyz(q,.035)
		var r=rng.randf_range(.16,.34)
		var a=rng.randf_range(0.,TAU)
		var green=Color("4c7a3f").lerp(Color("6d8c48"),rng.randf())
		for i in 5:
			b.tri(c,c+Vector3(cos(a+(i+1)*1.1),0,sin(a+(i+1)*1.1))*r,c+Vector3(cos(a+i*1.1),0,sin(a+i*1.1))*r,green*(1. if i%2==0 else .9))
		if k==0 and chill<285.:
			b.tag=Vector2.ZERO
			for i in 5:
				var d=Vector3(cos(i*TAU/5.),0,sin(i*TAU/5.))
				b.tri(c+Vector3(-d.z,.3,d.x)*.05,c+Vector3(d.z,.3,-d.x)*.05,c+d*.15+Vector3.UP*.12,Color("efe6dc"))
			b.tag=Vector2(Flora.LAWN,.5)
	b.tag=Vector2.ZERO

# Feather grass of the steppe: dense bunches of thin stalks whose pale plumes lean over.
func plume(p:Vector2,chill:float):
	flat.chill=chill
	Flora.blades(flat,rng,floor_at(p,-.05),rng.randf_range(.5,.95),Flora.PLUME)

# Milk-vetch cushions: low grey-green spiny domes.
func cushion(p:Vector2,chill:float):
	var b=flat
	b.chill=chill
	b.tag=Vector2(Flora.LAWN,rng.randf())
	var r=rng.randf_range(.28,.55)
	Flora.clump(b,rng,L.xyz(p,r*.12),r,.62,Color("87906a").lerp(Color("a3966c"),rng.randf()),0)
	b.tag=Vector2.ZERO

# Broken stone: on the heights, in fields and woods; below a ledge a whole apron of it.
func pebbles(p:Vector2,chill:float,scree:=false):
	var sort=Flora.stone_at(p,near(p)[6],chill)
	for k in (rng.randi_range(5,8) if scree else rng.randi_range(2,5)):
		stone(p+Vector2(rng.randf_range(-1.9,1.9),rng.randf_range(-1.9,1.9)),rng.randf_range(.12,.34) if k>0 or not scree else rng.randf_range(.35,.55),rng.randf_range(.5,.8),sort,chill)

func reeds(p:Vector2,chill:float):
	var b=flat
	b.chill=chill
	b.tag=Vector2(Flora.GRASS,rng.randf())
	var tall=rng.randf_range(.8,1.15)
	for k in rng.randi_range(3,4):
		var at=floor_at(p+Vector2(rng.randf_range(-1.5,1.5),rng.randf_range(-1.5,1.5)),-.1)
		var tone=Color("7d8a42").lerp(Color("b7a365"),rng.randf())
		for i in 5:
			var root=at+Vector3(rng.randf_range(-.32,.32),0,rng.randf_range(-.32,.32))
			var h=rng.randf_range(1.1,2.)*tall
			var lean=Vector3(rng.randf_range(-.3,.3),h,rng.randf_range(-.3,.3))
			var turn=rng.randf_range(0.,PI)
			var w=Vector3(cos(turn),0,sin(turn))*.05
			var from=b.normals.size()
			b.tri(root-w,root+w,root+lean,tone*rng.randf_range(.72,1.1))
			upright(from)
		if k%2==0:
			var top=at+Vector3(0,1.75*tall,0)
			b.rod(at,top,.02,tone*.8,3,.015,false)
			b.rod(top,top+Vector3(0,.24,0),.055,Color("5a3b26"),4)
	b.tag=Vector2.ZERO

func bale(p:Vector2,chill:float):
	var b=shadow
	b.chill=chill
	var a=rng.randf_range(0,PI)
	var dir=Vector3(cos(a),0,sin(a))*.6
	var c=L.xyz(p,.62)
	var from=b.verts.size()
	b.rod(c-dir,c+dir,.65,Color("d4b26a"),10)
	b.rod(c+dir,c+dir*1.01,.5,Color("b8964e"),10)
	b.part(from,"hay",L.xyz(p),[[p.x,p.y,.7]],1.28)
