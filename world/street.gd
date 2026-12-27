extends RefCounted
const Stoop=preload("res://world/stoop.gd")
const Fleet=preload("res://world/fleet.gd")
const Story=preload("res://world/aftermath.gd")
const Decay=preload("res://world/decay.gd")
const L=preload("res://world/land.gd")
const Era=preload("res://world/era.gd")
const Identity=preload("res://world/identity.gd")
const TYRE=Color("22272a")
const STEEL=Color("727a7a")
const GLASS=Color("324752")
const LIGHT=Color("f2e6ca")
const BODY=["ebebde","9c3931","35617b","b8bcb8","dfaa36","39464f","e3ded2","4c6f66"]

# One owner per frontage, including objects that extend into the next streamed tile.
# Local X runs along the street and +Z points from the door to the road centre.
static func populate(chunk,spec,yaw,town,i,j):
	chunk.flat.chill=spec.batch.chill
	Decay.verge(chunk.flat,spec.p,yaw,spec.width,spec.depth,spec.batch.wear)
	if town.size<2 or absf(sin(2.*(yaw-town.angle)))>.001:return
	var p=spec.p
	var road=L.road_at(p)
	if absf(absf(road[0])-13.)>.08:return
	var dir=Vector2.from_angle(yaw)
	var front=Vector2(-dir.y,dir.x)
	var center=p+front*13.
	var rng=RandomNumberGenerator.new()
	rng.seed=hash(Vector4i(town.cell.x,town.cell.y,i,j))^742301^L.SEED^L.HOME
	var rich=Identity.wealth(town,i,j)
	var b=chunk.shadow
	b.chill=spec.batch.chill
	var old=b.tag
	b.tag=Vector2(5.,0.)
	var built=spec.get("build",{})
	if town.size==3 and spec.plan in ["villa","terrace","lodge","chalet","barn"] and rng.randf()<.83:
		for sign_x in [-1.,1.]:
			var at=p+front*5.22+dir*3.16*sign_x
			if clear_span(at,dir,2.02,6.9) and Stoop.clear(built,at,1.9):
				var start=b.verts.size()
				wall(b,rich,rng)
				place(chunk,at,yaw,start,1.85,.21,-1)
	if road[1]!=L.PAVING and Identity.of(town).fate in ["silent","orderly"]:
		b.tag=old
		return
	# Reject junctions, tight bends and shoulders that would put furniture on a lane.
	for dx in [-4.6,0.,4.6]:
		var lane=L.road_at(center+dir*dx)
		if absf(lane[0])>.12 or absf(dir.dot(Vector2(lane[4],lane[5])))<.998:
			b.tag=old
			return
	var curb=p+front*8.48
	if clear_span(curb,dir,4.,4.3) and Story.curb(chunk,town,spec,curb,yaw,L.hash2(i,j,842)):
		b.tag=old
		return
	if road[1]!=L.PAVING:
		b.tag=old
		return
	var service=spec.plan=="workshops"
	var roll=L.hash2(roundi(p.x),roundi(p.y),1209)
	if service and roll<.68 and clear_span(curb,dir,3.7,4.3):
		if Fleet.park(chunk,curb,yaw,"tow" if roll<.32 else "loader",spec.batch.wear):
			b.tag=old
			return
	if not service and roll<.13 and clear_span(curb,dir,1.21,4.2):
		Fleet.park(chunk,curb,yaw+.31,"moto",spec.batch.wear)
		b.tag=old
		return
	var stop=not service and posmod(i*7+j*11+town.cell.x,9)==0
	var slot=p+front*6.12
	if stop and clear_span(slot,dir,2.25,6.59) and Stoop.clear(built,slot,1.95):
		var start=b.verts.size()
		shelter(b)
		b.part(start,"shelter",Vector3.ZERO,[-1.82,-1.21,-.6,0.,.6,1.21,1.82].map(func(x):return [x,0.,.39]),2.6)
		place(chunk,slot,yaw,start,1.82,.39,-1)
		if roll<.74 and clear_span(curb,dir,5.34,4.3):Fleet.park(chunk,curb,yaw,"city",spec.batch.wear)
	else:
		if rng.randf()<(.78 if service else .6):
			var car_at=p+dir*rng.randf_range(-1.65,1.65)+front*9.45
			if clear_span(car_at,dir,2.46,3.39) and Stoop.clear(built,car_at,2.2,.9,.35) and not runner(chunk,car_at,yaw,.07):
				var start=b.verts.size()
				b.tag.y=spec.batch.wear
				vehicle(b,rng,service,rich)
				var fate=Identity.of(town).fate
				var state=L.hash2(roundi(p.x),roundi(p.y),1212)
				if fate=="reclaimed":ivy(b)
				elif fate in ["panic","flood"] and state<.19:overturn(b,start)
				elif fate not in ["silent","orderly"] and state<.41:flatten(b,start)
				b.tag.y=0.
				place(chunk,car_at,yaw+(PI if rng.randf()<.5 else 0.),start,1.39,.87,4,1.4)
				chunk.places.append(["car",car_at,Fleet.flank(car_at,yaw,Vector2(2.2,.9))])
		if rng.randf()<.37:
			var bin_at=slot+dir*(3.54 if rng.randf()<.5 else -3.54)
			if not Stoop.clear(built,bin_at,.94):bin_at=slot*2.-bin_at
			if clear_span(bin_at,dir,.94,6.59) and Stoop.clear(built,bin_at,.94):
				var start=b.verts.size()
				dumpster(b,rng)
				place(chunk,bin_at,yaw,start,.37,.48,-1)
				chunk.places.append(["bin",bin_at,[Vector3(bin_at.x,bin_at.y,.7)]])
	b.tag=old

# One car in many could be made to run again. It is no part of the scenery: life/cars.gd
# puts it there, and somebody may drive it away.
static func runner(chunk,at:Vector2,yaw:float,share:float)->bool:
	if Era.whole>0. or L.hash2(roundi(at.x*4.),roundi(at.y*4.),1719)>=share:return false
	chunk.places.append(["runner",at,[],yaw+PI*.5+(PI if L.hash2(roundi(at.x*4.),roundi(at.y*4.),1720)<.5 else 0.)])
	return true

static func clear_span(at,dir,span,minimum):
	var y=L.y(at)
	for t in [-span,0.,span]:
		var q=at+dir*t
		if L.dist(q)<3. or absf(L.road_at(q)[0])<minimum or absf(L.y(q)-y)>.31:return false
	return true

# steps -1: it is made of parts, which bring discs of their own.
static func place(chunk,at,yaw,start,half_run,radius,steps,high:=99.):
	var dir=Vector2.from_angle(yaw)
	var slope=atan2(L.y(at+dir*half_run)-L.y(at-dir*half_run),half_run*2.)
	chunk.shadow.place(start,Vector3.ZERO,Basis(Vector3.UP,-yaw)*Basis(Vector3.BACK,slope),L.xyz(at))
	chunk.take()
	for k in steps+1:
		var q=at+dir*lerpf(-half_run,half_run,float(k)/steps)
		chunk.low(Vector3(q.x,q.y,radius),high)

# rich 0..1: wealthy streets park SUVs, poor ones old pickups and faded paint.
static func vehicle(b,rng,service,rich:=.5):
	var from=b.verts.size()
	# Nothing that stood outside for years shines any more.
	var fresh=b.tag
	if Era.whole>0.:b.tag.y=.05
	elif b.tag.x==5.:b.tag.y=maxf(b.tag.y,rng.randf_range(.52,.8))
	var van=rng.randf()<(.43 if service else .15)
	var body="van" if van else "car"
	var roll=rng.randf()
	if not van and rich>.68 and roll<.5:body="suv"
	elif not van and rich<.36 and roll<.4:body="pickup"
	var paint=Color(["e3dfcf","77868d","b35436","e3dcca"][rng.randi_range(0,3)]) if van else Color(BODY[rng.randi_range(0,BODY.size()-1)])
	if rich<.36:paint=paint.lerp(Color("8a8478"),.3)
	if body=="car" and roll>.69:body="hatch"
	if body=="van" and service and roll>.43:body="flatbed"
	var up=.16 if body=="suv" else 0.
	var lift=Vector3(0,up,0)
	b.box(Vector3(0,.66,0)+lift,Vector3(4.4,.69+up,1.78),paint)
	b.box(Vector3(0,.38,0)+lift*.5,Vector3(4.53,.18,1.8),TYRE)
	match body:
		"hatch":
			b.box(Vector3(-.54,1.26,0),Vector3(2.89,.62,1.63),GLASS)
			b.box(Vector3(-.59,1.58,0),Vector3(2.84,.13,1.69),paint)
			b.box(Vector3(1.14,1.26,0),Vector3(.86,.1,1.64),GLASS,Basis(Vector3.BACK,-.78))
			for x in [-1.93,-1.28,-.33]:b.box(Vector3(x,1.28,0),Vector3(.12,.56,1.67),paint)
			b.box(Vector3(-2.,1.61,0),Vector3(.34,.09,1.72),paint)
		"flatbed":
			b.box(Vector3(1.17,1.38,0),Vector3(1.58,.85,1.76),GLASS)
			b.box(Vector3(1.17,1.86,0),Vector3(1.68,.12,1.8),paint)
			b.box(Vector3(.34,1.42,0),Vector3(.11,.84,1.78),paint)
			for z in [-.86,.86]:b.box(Vector3(-.94,1.21,z),Vector3(2.53,.46,.09),STEEL)
			for x in [-1.62,-.47]:b.box(Vector3(x,1.32,0),Vector3(1.,.65,1.32),Color("986a43"))
		"van":
			b.box(Vector3(-.44,1.39,0),Vector3(3.47,1.14,1.77),paint)
			b.box(Vector3(.79,1.38,0),Vector3(1.12,.66,1.8),GLASS)
			b.box(Vector3(1.31,1.39,0),Vector3(.07,.73,1.58),GLASS)
			b.box(Vector3(-.94,1.31,0),Vector3(2.29,.17,1.8),paint*.55)
			b.box(Vector3(-2.18,1.48,0),Vector3(.04,.49,1.48),GLASS)
			for x in [-1.59,-.19]:
				b.box(Vector3(x,2.,0),Vector3(.1,.12,1.85),TYRE)
		"suv":
			b.box(Vector3(-.45,1.5,0),Vector3(3.1,.62,1.66),GLASS)
			b.box(Vector3(-.45,1.86,0),Vector3(3.14,.12,1.7),paint)
			b.box(Vector3(.85,1.5,0),Vector3(.1,.6,1.68),paint)
			for z in [-.7,.7]:b.box(Vector3(-.45,1.97,z),Vector3(2.6,.05,.06),TYRE)
		"pickup":
			b.box(Vector3(.45,1.2,0),Vector3(1.5,.55,1.6),GLASS)
			b.box(Vector3(.45,1.52,0),Vector3(1.52,.12,1.63),paint)
			b.box(Vector3(-.3,1.2,0),Vector3(.1,.55,1.62),paint)
			for z in [-.84,.84]:b.box(Vector3(-1.35,1.12,z),Vector3(1.75,.36,.08),paint)
			b.box(Vector3(-2.2,1.12,0),Vector3(.08,.36,1.7),paint)
			b.box(Vector3(-1.35,.99,0),Vector3(1.7,.04,1.6),TYRE)
		_:
			b.box(Vector3(-.17,1.18,0),Vector3(2.36,.53,1.6),GLASS)
			b.box(Vector3(-.17,1.49,0),Vector3(2.38,.12,1.63),paint)
			for side in [-1.,1.]:
				b.box(Vector3(-.17+1.42*side,1.22,0),Vector3(.79,.09,1.61),GLASS,Basis(Vector3.BACK,-side*.74))
			b.box(Vector3(-.23,1.2,0),Vector3(.13,.51,1.63),paint)
	for s in [-1.,1.]:
		b.box(Vector3(2.21*s,.63,0)+lift,Vector3(.05,.19,.56),LIGHT)
		b.box(Vector3(2.21,.81,s*.62)+lift,Vector3(.06,.2,.43),LIGHT)
		b.box(Vector3(-2.21,.81,s*.62)+lift,Vector3(.06,.24,.43),Color("b72520"))
		b.box(Vector3(.92,1.07,s*.94)+lift,Vector3(.26,.15,.23),paint)
		for x in [-1.42,1.42]:
			var axle=Vector3(x,.34+up*.4,.94*s)
			b.rod(axle,axle-Vector3(0,0,.22*s),.35+up*.4,TYRE,9)
			b.rod(axle,axle+Vector3(0,0,.02*s),.19,STEEL,7)
	if Era.whole<=0.:settle(b,rng,from)
	b.tag=fresh

# Years on the spot: tyres gone flat on one side, leaves and moss where the rain leaves them,
# glass starred or gone.
static func settle(b,rng,from:int):
	var end=b.verts.size()
	var roll=rng.randf()
	var flat=Vector2(rng.randf_range(-1.,1.),rng.randf_range(-1.,1.))*(.075 if roll<.7 else .035)
	for i in range(from,end):
		var v=b.verts[i]
		v.y=maxf(.0,v.y-.05-flat.x*v.x*.45-flat.y*v.z)
		b.verts[i]=v
	var gone=rng.randf()
	if gone<.45:
		# The windscreens are dark holes now.
		for i in range(from,end):
			if b.colors[i].is_equal_approx(GLASS):b.colors[i]=Color("1c2022") if gone<.25 else Color("7f8885")
	var old=b.tag
	b.tag=Vector2(6.,rng.randf())
	for k in 9:
		var bonnet=k<6
		var q=Vector3(rng.randf_range(1.15,1.95) if bonnet else rng.randf_range(-1.1,.6),(1.0 if bonnet else 1.57)-.03,rng.randf_range(-.75,.75))
		if not bonnet and rng.randf()<.5:continue
		b.box(q,Vector3(rng.randf_range(.12,.42),.03,rng.randf_range(.1,.34)),Color(["6b5a35","5c6636","7a6844"][rng.randi_range(0,2)])*rng.randf_range(.8,1.1),Basis(Vector3.UP,rng.randf()*TAU))
	# Grass grew through the sills.
	b.tag=Vector2(4.,rng.randf())
	for k in 14:
		var side=1. if k%2 else -1.
		var q=Vector3(rng.randf_range(-2.2,2.2),0,side*rng.randf_range(.88,1.05))
		var u=Vector3(rng.randf_range(.08,.16),0,rng.randf_range(-.06,.06))
		b.tri(q-u,q+u,q+Vector3(rng.randf_range(-.12,.12),rng.randf_range(.22,.6),side*.08),Color(["55642f","6c7636","84803f"][rng.randi_range(0,2)])*rng.randf_range(.85,1.1))
	b.tag=old

static func dumpster(b,rng):
	var paint=Color("4d7361") if rng.randf()<.5 else Color("798788")
	var from=b.verts.size()
	b.box(Vector3(0,.71,0),Vector3(1.51,1.05,.96),paint)
	b.box(Vector3(0,1.27,0),Vector3(1.62,.16,1.06),paint*.6)
	for x in [-.56,.56]:
		b.box(Vector3(x,.94,0),Vector3(.19,.24,.98),LIGHT)
		b.box(Vector3(x,.94,0),Vector3(.17,.1,1.),Color("a42e23"))
		for z in [-.31,.31]:b.box(Vector3(x,.14,z),Vector3(.18,.28,.17),TYRE)
	b.part(from,"bin",Vector3.ZERO,[[-.37,0.,.48],[0.,0.,.48],[.37,0.,.48]],1.15)

# Front garden wall, 4 m, by the street's wealth: wire mesh or bare block on poor
# streets, plastered wall with railing in between, dressed stone and hedge on rich ones.
static func wall(b,rich:=.5,rng:RandomNumberGenerator=null):
	var pick=rng.randf() if rng else .5
	var from=b.verts.size()
	var discs=func(x:float,run:float):
		var out=[]
		for k in 3:out.append([x+(k-1)*run*.36,0.,.21])
		return out
	if rich<.36 and pick<.5:
		# Chain-link on steel posts, sagging.
		for x in [-1.9,-.63,.63,1.9]:b.box(Vector3(x,.7,0),Vector3(.06,1.4,.06),Color("5d6266"))
		b.box(Vector3(0,.7,0),Vector3(3.8,1.2,.04),Color("4c5356"),Basis(Vector3.BACK,.02))
		b.box(Vector3(0,1.33,0),Vector3(3.84,.05,.06),Color("8a9091"))
		b.part(from,"wire",Vector3.ZERO,range(-5,6).map(func(k):return [k*.37,0.,.17]),1.05)
		b.box(Vector3(0,.12,0),Vector3(3.8,.24,.2),Color("8e8c86"))
	elif rich<.36:
		# Unrendered breeze block, courses left unfinished.
		var block=Color("8e8c86")
		for k in 5:
			from=b.verts.size()
			var x=-1.6+k*.8
			for j in 3:
				for s in [-1.,1.]:b.box(Vector3(x+s*(.2-.05*(j%2)*s),.133+j*.267,0),Vector3(.4+.1*(j%2)*s,.267,.2),block)
			if pick*7.+k*1.3<=3.5 or k%2==1:b.box(Vector3(x,.95,0),Vector3(.78,.3,.2),block*(.92+.03*k))
			b.part(from,"block",Vector3(x,0,0),discs.call(x,.8),1.)
	elif rich>.68:
		# Dressed stone with a clipped hedge behind it.
		for k in 3:
			from=b.verts.size()
			var x=(k-1)*1.333
			b.masonry(Vector3(x,0,0),1.334,.8,.42,Color("b7a68a"))
			b.box(Vector3(x,.84,0),Vector3(1.367,.1,.5),Color("cdbf9f"))
			b.part(from,"stone",Vector3(x,0,0),discs.call(x,1.333),.9)
			from=b.verts.size()
			b.tag.x=0.
			b.box(Vector3(x,1.15,-.45),Vector3(1.3,.95,.6),Color("3f5f32"))
			b.tag.x=5.
			b.part(from,"hedge",Vector3(x,0,-.45),[[x,-.45,.4]],1.05)
	else:
		for k in 4:
			from=b.verts.size()
			var x=-1.5+k
			b.masonry(Vector3(x,-.2,0),1.,1.04,.28,Color("b69c83"))
			b.box(Vector3(x,.84,0),Vector3(1.015,.12,.37),Color("d8c5a3"))
			if k in [0,3]:
				var end=signf(x)*1.86
				b.box(Vector3(end,.47,0),Vector3(.38,1.34,.4),Color("917964"))
				b.box(Vector3(end,1.16,0),Vector3(.47,.12,.49),LIGHT)
			for i in 3:b.box(Vector3(x+(i-1)*.31,1.06,0),Vector3(.05,.38,.05),TYRE)
			b.box(Vector3(x,1.25,0),Vector3(.93 if k in [1,2] else .86,.06,.07),TYRE)
			b.part(from,"block",Vector3(x,0,0),discs.call(x,1.),1.05)

static func shelter(b):
	var blue=Color("156678")
	for x in [-1.86,1.86]:
		b.box(Vector3(x,1.27,-.28),Vector3(.13,2.69,.13),TYRE)
		b.box(Vector3(x,.27,0),Vector3(.12,.54,.63),TYRE)
	b.box(Vector3(0,2.58,0),Vector3(4.37,.18,1.65),blue)
	b.box(Vector3(0,2.43,.8),Vector3(4.38,.19,.09),Color("e5af40"))
	b.box(Vector3(0,.56,0),Vector3(3.84,.12,.54),Color("a67448"))
	b.box(Vector3(0,1.08,-.28),Vector3(3.77,.29,.09),Color("a67448"))
	b.box(Vector3(1.38,1.66,-.26),Vector3(.85,1.34,.11),LIGHT)
	for k in 5:b.box(Vector3(1.38,1.94-.15*k,-.19),Vector3(.64,.05,.04),blue)
	b.box(Vector3(-1.86,2.85,0),Vector3(.87,.69,.12),blue)
	b.box(Vector3(-1.86,2.87,.08),Vector3(.54,.37,.06),LIGHT)
	b.box(Vector3(-1.86,2.92,.12),Vector3(.44,.16,.04),GLASS)


static func overturn(b,start):
	var top=0.
	for i in range(start,b.verts.size()):top=maxf(top,b.verts[i].y)
	b.place(start,Vector3.ZERO,Basis(Vector3.RIGHT,PI),Vector3.UP*top)
	b.box(Vector3(0,top-.25,0),Vector3(3.66,.12,1.31),TYRE)
	for x in [-1.42,1.42]:b.box(Vector3(x,top-.28,0),Vector3(.16,.16,1.71),STEEL)

static func flatten(b,start):
	# Buckled bonnet and one collapsed front tyre. Keep the contact patch.
	for i in range(start,b.verts.size()):
		var v=b.verts[i]
		if v.x<.68:continue
		var crush=smoothstep(1.54,2.2,v.x)
		v.x-=crush*.32
		v.y=maxf(0.,v.y-.19*smoothstep(.05,.71,v.z)+crush*.25)
		b.verts[i]=v

static func ivy(b):
	var old=b.tag
	b.tag=Vector2(1.,.53)
	for i in 8:
		var c=Vector3(1.53+.34*cos(i),.83+.23*sin(i),.81-.17*i)
		b.rod(c,c+Vector3.UP*.43,.42,Color("596837"),6,.24)
	b.tag=old
