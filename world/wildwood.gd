extends RefCounted
# Woods and marshes that nobody tended: stands of different age, clearings, storm-thrown
# trunks with their roots in the air, beds of fern and moss, reed beds, wet woodland and
# open bog. Works for one chunk, on its thread, with its dice (world/chunk.gd wild()).
const L=preload("res://world/land.gd")
const Flora=preload("res://world/flora.gd")

# [age 0..1: a dense young stand .. a few old giants, clearing 0..1, wind-throw 0..1]
static func stand(p:Vector2)->Array:
	var age=smoothstep(-.3,.34,L.n_pool.get_noise_2dv(p*.12+Vector2(431.,-1290.)))
	var glade=smoothstep(.27,.4,L.n_pool.get_noise_2dv(p*.45+Vector2(-1717.,333.)))
	var blow=smoothstep(.2,.34,L.n_pool.get_noise_2dv(p*.3+Vector2(2100.,977.)))*smoothstep(.3,.65,age)
	return [age,glade,blow]

# How much of the usual number of trees stands here.
static func crowd(k:Array)->float:
	return lerpf(1.22,.74,k[0])*(1.-.96*k[1])*(1.-.72*k[2])

# How high the next tree is. Under the giants of an old stand a new generation waits; a
# young one is all of an age; between them there is some of everything.
static func height(rng:RandomNumberGenerator,k:Array,thick:float)->float:
	var age=k[0]
	var roll=rng.randf()
	if roll<lerpf(.62,.2,smoothstep(0.,.5,age))*lerpf(.6,1.,thick):return rng.randf_range(2.3,lerpf(5.2,4.,age))
	if roll>1.-.36*smoothstep(.45,.95,age):return rng.randf_range(11.6,15.4)
	return rng.randf_range(lerpf(4.4,6.,age),lerpf(7.6,11.4,age))

# Which way the great storm blew: the trunks of one place lie side by side.
static func storm_way(p:Vector2)->float:
	return .7+.5*L.n_pool.get_noise_2dv(p*.05+Vector2(-60.,911.))*TAU

# The floor of a wood at one spot: true when something was put there.
static func floor(c,p:Vector2,s:PackedFloat32Array,road:float,k:Array,thick:float)->bool:
	var rng=c.rng
	var chill=s[2]
	var roll=rng.randf()
	if k[2]>.25 and roll<.13*k[2]:
		thrown(c,p,road,chill)
		return true
	if roll<.012+.022*k[0]:
		c.log_at(p,road,chill)
		return true
	roll=rng.randf()
	if k[1]>.4:
		# A clearing: grass, flowers, bramble and the first young trees.
		if roll<.34:c.flowers(p,chill,8)
		elif roll<.6:
			for i in 2:c.tuft(p+spread(rng,1.4),rng.randf_range(.6,1.2),chill,s[6])
		elif roll<.69 and chill<300.:c.shrub(p,rng.randf_range(.6,1.1),Flora.BRAMBLE,chill)
		elif roll<.76:c.seedling(p,chill)
		elif roll<.79:limb(c,p,chill)
		return true
	# Each kind of floor has places of its own, some tens of metres across.
	var damp=L.n_pool.get_noise_2dv(p*.6+Vector2(640.,-85.))+.22*k[0]
	if roll>.955:
		var r=rng.randf_range(.16,.3)*lerpf(.9,1.5,k[0])
		c.shadow.chill=chill
		Flora.stump(c.shadow,c.dice(p),p,r)
		c.low(Vector3(p.x,p.y,r+.03),.55)
		mushrooms(c,p+Vector2.from_angle(roll*400.)*(r+.25),chill)
	elif roll>.925:limb(c,p,chill)
	elif roll>.86:c.twigs(p,chill)
	elif damp>.12:
		if roll<.62:
			for i in rng.randi_range(3,6):c.fern(p+spread(rng,1.9),chill)
		elif roll<.74:moss(c,p,s,chill)
		elif roll<.79:mushrooms(c,p,chill)
	elif damp>-.12:
		if roll<.22 and chill<300.:c.shrub(p,rng.randf_range(.5,1.),Flora.BRAMBLE,chill)
		elif roll<.4:
			for i in 2:c.fern(p+spread(rng,1.5),chill)
		elif roll<.58:
			for i in rng.randi_range(1,3):c.seedling(p+spread(rng,1.7),chill)
		elif roll<.68:c.tuft(p,rng.randf_range(.5,.9),chill,.3)
	else:
		if roll<.2:c.pebbles(p,chill)
		elif roll<.34:c.seedling(p,chill)
		elif roll<.52:c.tuft(p,rng.randf_range(.4,.8),chill,.55)
	return true

static func spread(rng:RandomNumberGenerator,r:float)->Vector2:
	return Vector2(rng.randf_range(-r,r),rng.randf_range(-r,r))

# A trunk the wind threw with its roots; long dead branches still on it.
static func thrown(c,p:Vector2,road:float,chill:float):
	var rng=c.rng
	var dir=Vector2.from_angle(storm_way(p)+rng.randf_range(-.28,.28))
	var length=rng.randf_range(5.5,9.5)
	var r=rng.randf_range(.2,.34)
	if not c.lies_free(p,dir,length,r,road):return
	c.shadow.chill=chill
	Flora.uprooted(c.shadow,c.dice(p),p,dir,length,r)
	c.lay_down(p,dir,length,r)
	# The plate of roots stands up like a wall.
	c.low(Vector3(p.x,p.y,r*2.6),r*6.)

# A branch as thick as an arm, with what is left of its twigs.
static func limb(c,p:Vector2,chill:float):
	var b=c.flat
	var own=c.dice(p)
	b.chill=chill
	b.tag=Vector2(0.,own.randf())
	var d=Vector2.from_angle(own.randf()*TAU)
	var long=own.randf_range(1.3,2.8)
	var bark=Color("5e4c38").lerp(Color("7d6a52"),own.randf())
	var from=c.floor_at(p,.06)
	var to=c.floor_at(p+d*long,.12)
	b.rod(from,to,.075,bark,5,.035)
	for i in own.randi_range(3,5):
		var at=from.lerp(to,own.randf_range(.3,.95))
		var side=d.rotated((1. if i%2==0 else -1.)*own.randf_range(.5,1.1))*own.randf_range(.35,.8)
		b.rod(at,at+Vector3(side.x,own.randf_range(-.05,.4),side.y),.03,bark*1.08,3,.008,false)
	b.tag=Vector2.ZERO

# Cushions of moss, some over a stone.
static func moss(c,p:Vector2,s:PackedFloat32Array,chill:float):
	var own=c.dice(p)
	if own.randf()<.5:c.stone(p,own.randf_range(.28,.6),own.randf_range(.5,.8),Flora.stone_at(p,s[6],chill),chill)
	var b=c.flat
	b.chill=chill
	for i in own.randi_range(2,4):
		var q=p+spread(own,1.1)
		var r=own.randf_range(.18,.42)
		b.tag=Vector2(Flora.LAWN,own.randf())
		Flora.clump(b,own,c.floor_at(q,r*.02),r,.42,Color("5f8237").lerp(Color("7c9a43"),own.randf()),0)
	b.tag=Vector2.ZERO

# A ring of toadstools; what can be eaten lies apart (life/forage.gd).
static func mushrooms(c,p:Vector2,chill:float):
	var b=c.flat
	var own=c.dice(p)
	b.chill=chill
	b.tag=Vector2(Flora.LAWN,own.randf())
	var cap=[Color("b5482f"),Color("c9a071"),Color("8c5f3c"),Color("d9c9a4")][own.randi()%4]
	for i in own.randi_range(3,6):
		var at=c.floor_at(p+spread(own,.55),-.02)
		var h=own.randf_range(.07,.16)
		var r=own.randf_range(.05,.11)
		b.tri(at-Vector3(.02,0,0),at+Vector3(.02,0,0),at+Vector3(0,h,0),Color("d8ccb0"))
		for j in 4:
			var a=j*PI*.5
			Flora.face(b,at+Vector3(0,h+r*.55,0),at+Vector3(cos(a),0,sin(a))*r+Vector3(0,h,0),at+Vector3(cos(a+PI*.5),0,sin(a+PI*.5))*r+Vector3(0,h,0),cap*own.randf_range(.9,1.1),Vector3.UP)
	b.tag=Vector2.ZERO

# Moss climbs the damp side of an old trunk.
static func overgrow(c,p:Vector2,height_:float,r:float,chill:float):
	var b=c.shadow
	var own=c.dice(p+Vector2(.5,.5))
	b.chill=chill
	b.tag=Vector2(Flora.LAWN,own.randf())
	var foot=L.xyz(p,-.05)
	var tone=Color("5c7c35").lerp(Color("7a9440"),own.randf())
	var side=-PI*.5+own.randf_range(-.5,.5)
	for i in 3:
		var a=side+(i-1)*.62
		var up=height_*own.randf_range(.1,.2)
		var out=Vector3(cos(a),0,sin(a))
		var w=Vector3(-out.z,0,out.x)*r*.42
		Flora.face(b,foot+out*r*1.5-w*1.4,foot+out*r*1.5+w*1.4,foot+out*r*1.02+w*.7+Vector3.UP*up*.8,tone,out)
		Flora.face(b,foot+out*r*1.5-w*1.4,foot+out*r*1.02+w*.7+Vector3.UP*up*.8,foot+out*r*1.02-w*.8+Vector3.UP*up,tone*1.08,out)
	b.tag=Vector2.ZERO

# --- Marsh ------------------------------------------------------------------------------

# 0..1 of reed bed, wet woodland, open bog and bare mud at a place.
static func wet(p:Vector2)->Array:
	var a=L.n_pool.get_noise_2dv(p*.4+Vector2(-2950.,140.))
	var b=L.n_pool.get_noise_2dv(p*.33+Vector2(88.,3170.))
	var carr=smoothstep(.02,.2,b)
	var bed=smoothstep(-.02,.16,a)*(1.-carr*.8)
	return [bed,carr,(1.-bed)*(1.-carr)]

# s: chunk.near(p). True when the spot is dealt with.
static func marsh(c,p:Vector2,s:PackedFloat32Array,road:float)->bool:
	var rng=c.rng
	var chill=s[2]
	var k=wet(p)
	var pool=s[10]
	var roll=rng.randf()
	if pool<=-1.2:
		# Open water: reeds from the rim inwards, lilies, a green skin, drowned trunks.
		if roll<.12+.8*smoothstep(-5.5,-1.2,pool)*(.45+.55*k[0]):
			for i in rng.randi_range(3,5):reed(c,p+spread(rng,1.7),chill)
		elif roll<.62 and pool>-9.:c.lilies(p,chill)
		elif roll<.84:duckweed(c,p,chill)
		elif roll<.88 and k[1]>.2 and road>9.:
			c.plant(p,rng.randf_range(3.,6.5),Flora.DEAD,chill,Flora.USUAL)
		return true
	if road<5.5:return false
	if pool<4. or (pool<12. and roll<k[0]*.9+.2):
		for i in rng.randi_range(5,7) if k[0]>.5 else 4:reed(c,p+spread(rng,1.9),chill)
		return true
	roll=rng.randf()
	if roll<.06+.42*k[1]:
		if c.hides_view(p):return true
		# Alder and willow with wet feet, and those that drowned.
		var pick=rng.randf()
		var tall=rng.randf_range(3.,8.8)
		if pick<.34:c.plant(p,tall*.8,Flora.DEAD,chill,Flora.USUAL)
		elif pick<.68:c.plant(p,tall*.86,Flora.BROAD,chill,Flora.ALDER)
		elif pick<.86:c.plant(p,tall*.78,Flora.BROAD,chill,Flora.WILLOW)
		else:c.plant(p,tall*.8,Flora.BROAD,chill,Flora.BIRCH)
		return true
	roll=rng.randf()
	if roll<.05:
		c.log_at(p,road,chill)
	elif roll<.42:
		for i in rng.randi_range(4,7):c.tussock(p+spread(rng,1.7),chill)
	elif roll<.56:
		if k[2]>.4:
			for i in 3:cotton(c,p+spread(rng,1.6),chill)
		else:
			for i in 3:c.fern(p+spread(rng,1.6),chill)
	elif roll<.68:moss(c,p,s,chill)
	elif roll<.78:c.flowers(p,chill,9,2 if rng.randf()<.7 else 3)
	elif roll<.84:c.shrub(p,rng.randf_range(.4,.8),Flora.HEATHER if k[2]>.4 else Flora.HAZEL,chill)
	elif roll<.93:reed(c,p,chill)
	return true

static func reed(c,p:Vector2,chill:float):
	c.flat.chill=chill
	Flora.blades(c.flat,c.rng,c.floor_at(p,-.12),c.rng.randf_range(.8,1.2),Flora.REED,.34 if c.rng.randf()<.4 else 0.)

static func cotton(c,p:Vector2,chill:float):
	c.flat.chill=chill
	Flora.blades(c.flat,c.rng,c.floor_at(p,-.05),c.rng.randf_range(.45,.8),Flora.COTTON)

# A green skin of tiny leaves on still water.
static func duckweed(c,p:Vector2,chill:float):
	var b=c.flat
	b.chill=chill
	b.tag=Vector2(Flora.LAWN,c.rng.randf())
	var green=Color("7f9c3f").lerp(Color("5f8038"),c.rng.randf())
	for i in 14:
		var q=p+spread(c.rng,1.9)
		if c.near(q)[10]>-1.:continue
		var at=L.xyz(q,.03)
		var r=c.rng.randf_range(.07,.24)
		var a=c.rng.randf()*TAU
		var u=Vector3(cos(a),0,sin(a))*r
		var v=Vector3(-sin(a),0,cos(a))*r*c.rng.randf_range(.5,1.)
		Flora.face(b,at-u,at+v,at+u,green*c.rng.randf_range(.9,1.1),Vector3.UP)
		Flora.face(b,at-u,at+u,at-v,green*c.rng.randf_range(.9,1.1),Vector3.UP)
	b.tag=Vector2.ZERO
