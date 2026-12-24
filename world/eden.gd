extends RefCounted
# Where PROJE EDEN lies: one of the underground bases the land already has, to the north of
# where a story began, among the highest ground there is and near a road. Chosen from the seed
# and that place alone, so that nothing in the land has to move for it. It is looked for once
# and then kept with the life (life/saga.gd).
const L=preload("res://world/land.gd")
const Landmark=preload("res://world/landmark.gd")
# At least and at most so far north, and so far to the sides, in metres.
const NEAR:=2600.
const FAR:=15500.
const SIDE:=6600.
# Good enough to look no farther.
const FINE:=105.

# {"p","yaw","high"}. Worked out beside the game: it asks for a lot of land. Empty if it was
# told to stop: stop[0], set by whoever cannot wait for it.
static func find(from:Vector2,stop:=[false])->Dictionary:
	var out=search(from,from.y-FAR,from.y-NEAR,SIDE,stop)
	# There is one in every world; the farther ones only where there is none closer.
	if out.is_empty() and not stop[0]:out=search(from,from.y-FAR*2.6,from.y-FAR,SIDE*1.6,stop)
	if out.is_empty() and not stop[0]:out=search(from,from.y-NEAR,from.y+FAR,SIDE*1.6,stop)
	return {} if stop[0] else out

static func search(from:Vector2,top:float,bottom:float,side:float,stop:Array)->Dictionary:
	var W=Landmark.WIDE
	var best={}
	var most=-INF
	var row=floori(bottom/W)
	while row>=floori(top/W):
		for x in range(floori((from.x-side)/W),floori((from.x+side)/W)+1):
			if stop[0]:return {}
			var draw=L.hash2(x,row,3360)
			if draw<.4 or draw>=.45:continue
			for s in Landmark.of_square(Vector2i(x,row)):
				if s.kind!="vault" or s.p.y>bottom or s.p.y<top:continue
				var high=height_around(s.p)
				var good=minf(high,150.)*1.6-road_from(s.p)*.09-from.distance_to(s.p)*.003
				if good>most:
					most=good
					best={"p":s.p,"yaw":s.yaw,"high":snappedf(high,1.)}
		row-=1
		# Once there is a good one, those much farther off need not be asked.
		if most>FINE and bottom-row*W>4200.:break
	return best

# The highest ground within half a kilometre.
static func height_around(p:Vector2)->float:
	var out=0.
	for a in 14:
		for r in [260.,520.]:out=maxf(out,L.natural(p+Vector2.from_angle(a*TAU/14.)*r)[0])
	return out

static func road_from(p:Vector2)->float:
	var out=900.
	for a in 10:
		for r in [90.,200.,340.]:out=minf(out,r+absf(L.road_at(p+Vector2.from_angle(a*TAU/10.)*r)[0]))
	return out

# A town to count from: far enough to need counting. [name, km north, km east], north and
# east below zero for the other way.
static func town(p:Vector2)->Array:
	var c=Vector2i(floori(p.x/L.CELL),floori(p.y/L.CELL))
	var best={}
	var least=INF
	for i in range(-6,7):
		for j in range(-6,7):
			var n=L.node(c.x+i,c.y+j)
			if n.is_empty() or n.size<1:continue
			var d=n.p.distance_to(p)
			if d<1500. or d>7000.:continue
			d=absf(d-3200.)-n.size*500.
			if d<least:
				least=d
				best=n
	if best.is_empty():best=L.nearest_node(p)
	return [best.name,clampi(roundi((best.p.y-p.y)/1000.),-10,10),clampi(roundi((p.x-best.p.x)/1000.),-10,10)]
