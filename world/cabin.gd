extends "res://world/plot.gd"
# The empty house in the woods where a story begins (life/arrival.gd). It belongs to a saved
# life and not to the seed: worlds that were begun without one stay as they are, tree by tree.
const Building=preload("res://world/building.gd")
const Plans_=preload("res://world/plans.gd")
# Huts whose front room has an iron stove and an old wireless side by side, in full view
# (tests/arrival.gd holds them to it).
const HUTS:=[1210,3545]
const WIDE:=9.
const DEEP:=8.
# Nothing grows this near.
const YARD:=8.5
# Each: {"p","yaw","seed"}. Only changed while no thread draws land (set_all).
static var raised:=[]

static func spec_of(o:Dictionary)->Dictionary:
	var rng=RandomNumberGenerator.new()
	rng.seed=o.seed
	var s=Building.house(rng,"timber",.1,WIDE,DEEP)
	s.cabin=true
	return s

static func along(chunk):
	for o in raised:
		var area=Rect2(chunk.origin,Vector2.ONE*chunk.SIZE)
		if not area.grow(20.).has_point(o.p):continue
		if area.has_point(o.p):
			var s=spec_of(o)
			chunk.props.append(Building.raise(s,o.p,o.yaw,chunk.near(o.p)[2]))
			chunk.footprints.append([o.p,o.yaw,s.w*.5+.3,s.d*.5+.3])
			leavings(chunk,o,s)

static func covers(p:Vector2)->bool:
	for o in raised:
		if o.p.distance_squared_to(p)<YARD*YARD:return true
	return false

# What somebody left around it when he still lived there.
static func leavings(chunk,o:Dictionary,s:Dictionary):
	var rng=RandomNumberGenerator.new()
	rng.seed=o.seed+7
	for q in [["pile",Vector2(-s.w*.5-1.1,-.6)],["block",Vector2(-s.w*.5-1.7,2.6)],["butt",Vector2(s.w*.5+.75,s.d*.5-.7)],["rails",Vector2(0.,s.d*.5+4.1)]]:
		var v=new(chunk,o.p+q[1].rotated(o.yaw),o.yaw)
		v.b.tag=Vector2(5.,.45)
		v.call(q[0]+"_",s,rng)
		v.finish()

func pile_(_s,rng:RandomNumberGenerator):
	for row in 3:
		for k in 7-row:
			var z=(k-(6-row)*.5)*.27
			b.rod(Vector3(-.42+rng.randf()*.06,.13+row*.23,z),Vector3(.42-rng.randf()*.06,.13+row*.23,z),.12,Color("6e4f35")*rng.randf_range(.8,1.1),6)
	for z in [-1.02,1.02]:b.rod(Vector3(0,0,z),Vector3(0,.95,z),.05,Color("5a4634"),5)
	hit(0.,-.55,.5)
	hit(0.,.55,.5)

func block_(_s,rng:RandomNumberGenerator):
	b.rod(Vector3.ZERO,Vector3(0,.48,0),.27,Color("77573a"),9)
	b.rod(Vector3(0,.48,0),Vector3(0,.49,0),.25,Color("a98a5e"),9)
	for k in 6:
		var q=Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(.5,1.)
		b.rod(Vector3(q.x,.06,q.y),Vector3(q.x,.06,q.y)+Vector3(.36,0,0).rotated(Vector3.UP,rng.randf()*TAU),.06,Color("8a6844"),5)
	hit(0.,0.,.3,.5)

# Rain from the roof runs into it.
func butt_(_s,_rng):
	b.rod(Vector3.ZERO,Vector3(0,.95,0),.34,Color("5d4a38"),10)
	for y in [.2,.75]:b.rod(Vector3(0,y,0),Vector3(0,y+.05,0),.355,Color("3c4144"),10)
	b.rod(Vector3(0,.9,0),Vector3(0,.955,0),.3,Color("2f3f46"),10)
	hit(0.,0.,.4,.95)

# A fence that gave up long ago, open where the path came in.
func rails_(s:Dictionary,rng:RandomNumberGenerator):
	var half=s.w*.5+2.6
	for side in [-1.,1.]:
		for k in 3:
			var x=side*(1.6+k*1.9)
			if absf(x)>half+.8:continue
			var lean=rng.randf_range(-.12,.12)
			b.rod(Vector3(x,-.1,0),Vector3(x+lean,.95,lean*.6),.055,Color("6b5a45"),5)
			hit(x,0.,.12,1.)
			if k==2 or rng.randf()<.25:continue
			for y in [.4,.78]:
				var drop=.0 if rng.randf()<.7 else -.35
				b.rod(Vector3(x,y,.03),Vector3(x+side*1.9,maxf(.06,y+drop),.03),.035,Color("7a6850"),4)
			hit(x+side*.95,0.,.25,.8)

# --- Where one stands ---------------------------------------------------------------------

# A place for one near this camp: level, dry, a little way from where the trees were cleared.
static func near(camp:Vector2,luck:int)->Dictionary:
	var best=camp
	var least=INF
	for k in 60:
		var q=camp+Vector2.from_angle(k*2.4)*sqrt(k)*4.
		if L.dist(q)<12. or absf(L.road_at(q)[0])<40.:continue
		var bad=0.
		var y=L.y(q)
		for d in [Vector2(4.5,4.),Vector2(-4.5,4.),Vector2(4.5,-4.),Vector2(-4.5,-4.),Vector2(0,7.)]:bad=maxf(bad,absf(L.y(q+d)-y))
		bad+=q.distance_to(camp)*.004
		if bad<least:
			least=bad
			best=q
	return {"p":best.snappedf(.5),"yaw":snappedf(-.12+.24*L.hash2(luck,3,8111),.01),"seed":HUTS[posmod(luck,HUTS.size())]}

# The piece of furniture of this name on its floor: the thing itself, with its number as "id".
static func piece_of(o:Dictionary,name:String)->Dictionary:
	var all=Plans_.plan(spec_of(o),0).things
	for k in all.size():
		if all[k].k==name and not all[k].has("gone"):
			var out=all[k].duplicate()
			out.id=k
			return out
	return {}

# Before the stove, turned to it: [where he sits, which way he looks].
static func seat_at(o:Dictionary)->Array:
	var t=piece_of(o,"woodstove")
	var out=[Vector2.DOWN,Vector2.RIGHT,Vector2.UP,Vector2.LEFT][t.t]
	var q=t.r.get_center()+out*.95
	return [o.p+q.rotated(o.yaw),-out.rotated(o.yaw)]
