extends RefCounted
# Each town's cemetery lies a little outside it, on ground the roads leave alone,
# its gate turned toward the town: a low wall, rows of headstones, cypresses.
# Everything follows the ground piece by piece, so a slope is fine.
const L=preload("res://world/land.gd")
const Flora=preload("res://world/flora.gd")
const Station=preload("res://world/station.gd")

const HALF=Vector2(12.,9.)
static var lock:=Mutex.new()
static var cache:={}

# [centre, yaw] or [] when no ground fits.
static func site(town:Dictionary)->Array:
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
	var first=L.hash2(town.cell.x,town.cell.y,800)*TAU
	var stations=Station.sites(town)
	for k in 24:
		var a=first+k*TAU/24.
		for gap in [34.,48.,64.]:
			var c=town.p+Vector2.from_angle(a)*(town.radius+gap)
			var toward=(town.p-c).normalized()
			var yaw=atan2(-toward.x,toward.y)
			if fits(c,yaw,stations):return [c,yaw]
	return []

static func fits(c:Vector2,yaw:float,stations:Array)->bool:
	for s in stations:
		if s[0].distance_to(c)<34.:return false
	var lo=INF
	var hi=-INF
	for x in [-1.,-.5,0.,.5,1.]:
		for z in [-1.,0.,1.]:
			var q=c+Vector2(x*HALF.x,z*HALF.y).rotated(yaw)
			if L.dist(q)<6. or absf(L.road_at(q)[0])<7.:return false
			var h=L.y(q)
			lo=minf(lo,h)
			hi=maxf(hi,h)
	return hi-lo<3.5

static func build(chunk,rng:RandomNumberGenerator,c:Vector2,yaw:float,wear:float):
	var b=chunk.shadow
	var old=b.tag
	b.tag=Vector2(5.,0.)
	var turn=Basis(Vector3.UP,-yaw)
	var stone=Color("b9b2a4")
	var at=func(x,z,lift):
		var q=c+Vector2(x,z).rotated(yaw)
		return L.xyz(q,lift)
	# Wall around, in 2 m pieces that step with the ground; the gate faces +Z.
	for side in 4:
		var long=side<2
		var half=HALF.x if long else HALF.y
		var n=int(half)
		for k in n:
			var t=(k+.5)*2.-half
			var x=t if long else (HALF.x if side==2 else -HALF.x)
			var z=(HALF.y if side==0 else -HALF.y) if long else t
			if side==0 and absf(t)<1.6:continue
			if rng.randf()<wear*.25:continue
			var h=rng.randf_range(1.,1.25)
			var from=b.verts.size()
			b.masonry(at.call(x,z,0.),2.02,h,.35,stone*rng.randf_range(.9,1.05),turn if long else turn*Basis(Vector3.UP,PI*.5))
			b.box(at.call(x,z,h+.05),Vector3(2.1,.1,.45) if long else Vector3(.45,.1,2.1),stone*.85,turn)
			var q=c+Vector2(x,z).rotated(yaw)
			var way=Vector2(1. if long else 0.,0. if long else 1.).rotated(yaw)*.68
			b.part(from,"stone",at.call(x,z,0.),[[q.x-way.x,q.y-way.y,.36],[q.x,q.y,.36],[q.x+way.x,q.y+way.y,.36]],1.15)
	# Gate piers and a rusted iron gate standing open.
	for s in [-1.,1.]:
		b.box(at.call(s*1.7,HALF.y,.9),Vector3(.5,1.8,.5),stone*.95,turn)
		var q=c+Vector2(s*1.7,HALF.y).rotated(yaw)
		chunk.low(Vector3(q.x,q.y,.4),1.8)
	b.box(at.call(-1.,HALF.y+.6,.75),Vector3(1.4,1.4,.05),Color("4a3a30"),turn*Basis(Vector3.UP,1.1))
	# Rows of headstones, a path down the middle; some lean, some have fallen.
	for row in range(-3,4):
		var z=row*2.3
		for col in range(-5,6):
			if col==0:continue
			if rng.randf()<.18:continue
			var x=col*1.9+rng.randf_range(-.15,.15)
			var pos=at.call(x,z-.5,0.)
			var lean=Basis(Vector3.RIGHT,rng.randf_range(-.08,.08)+(.35 if rng.randf()<wear*.3 else 0.))
			var face=stone*rng.randf_range(.85,1.1)
			b.box(pos+Vector3(0,.04,0)+turn*Vector3(0,0,.8),Vector3(.75,.12,1.7),stone*.8,turn)
			if rng.randf()<wear*.12:
				b.box(pos+Vector3(0,.12,0)+turn*Vector3(0,0,-.4),Vector3(.55,.12,.9),face,turn)
				continue
			var tall=rng.randf_range(.7,1.1)
			b.box(pos+Vector3(0,tall*.5,0),Vector3(.5,tall,.12),face,turn*lean)
			b.tag.x=Flora.LAWN
			if rng.randf()<.5+wear*.4:b.box(pos+Vector3(0,.2,0)+turn*Vector3(0,0,.8),Vector3(.6,.25+wear*.3,1.4),Color("5d7a3c")*rng.randf_range(.8,1.1),turn)
			b.tag.x=5.
	b.tag=old
	chunk.take()
	# Cypresses along the wall: narrow stacked crowns.
	for k in 6:
		var x=-HALF.x+1.2+k*(HALF.x*2.-2.4)/5.
		for z in [-HALF.y+1.,HALF.y-1.4]:
			if rng.randf()<.3:continue
			var q=c+Vector2(x,z).rotated(yaw)
			cypress(b,rng,q,rng.randf_range(6.,9.))
			chunk.solids.append(Vector3(q.x,q.y,.35))

static func cypress(b,rng:RandomNumberGenerator,p:Vector2,height:float):
	var base=L.xyz(p,-.1)
	var old=b.tag
	b.tag=Vector2(Flora.NEEDLES,rng.randf())
	var green=Color("2f4a2c")*rng.randf_range(.85,1.1)
	b.rod(base,base+Vector3(0,1.,0),.12,Color("4a3a2a"),5)
	var steps=5
	for k in steps:
		var t=float(k)/steps
		var r=lerpf(.75,.15,t)
		b.box(base+Vector3(0,1.+height*(t+.5/steps)*.95,0),Vector3(r*2.,height/steps+.2,r*2.),green*(1.+.04*k),Basis(Vector3.UP,k*.4))
	b.tag=old
