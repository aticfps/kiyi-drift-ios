extends RefCounted
# What a town was and how it ended, decided once from the town's own seed so that
# every chunk agrees. Later stages read these choices: the main square, the
# landmark, public buildings, the escape route and the traces of the last days.
# Populations are game settings, not statistics.
const L=preload("res://world/land.gd")

# Why people settled here, by the ground the town stands on.
const FOUNDING={
	"coast":["harbour","fishing","fishing"],
	"highland":["mining","pasture","pass"],
	"timber":["forest","forest","pass"],
	"plain":["farming","farming","market","pass"],
}
const LANDMARK={
	"harbour":"cranes","fishing":"lighthouse","mining":"headframe","pasture":"mast",
	"pass":"water_tower","forest":"sawmill","farming":"silos","market":"clock_tower",
}
# Fate weights; flood needs water close by and is dropped otherwise.
const FATES={"orderly":20.,"panic":25.,"siege":10.,"fire":10.,"flood":8.,"reclaimed":15.,"unfinished":7.,"silent":5.}
const SQUARES={"anatolian":30.,"republic":20.,"market":15.,"harbour":10.,"transit":10.}
const POPULATION=[[20,149],[150,1499],[1500,19999],[20000,79999]]

static func of(town:Dictionary)->Dictionary:
	if town.is_empty():return {}
	var c=town.cell
	var r=func(k):return L.hash2(c.x,c.y,300+k)
	var founding=FOUNDING[town.style][int(r.call(1)*FOUNDING[town.style].size())]
	var span=POPULATION[town.size]
	var population=int(lerpf(span[0],span[1],pow(r.call(2),1.6)))
	var shore=L.shore_distance(town.p)
	var wet=shore<320. or L.natural(town.p)[3]>.25
	var fates=FATES.duplicate()
	if not wet:fates.erase("flood")
	var squares=SQUARES.duplicate()
	if town.style!="coast" or shore>260.:squares.erase("harbour")
	if town.size<3:
		squares.erase("transit")
		squares.erase("republic")
	return {
		"founding":founding,
		"population":population,
		"landmark":LANDMARK[founding],
		"fate":weighted(fates,r.call(3)),
		"square":weighted(squares,r.call(4)),
		"escape":escape(town,r.call(5)),
		"square_corner":int(r.call(6)*3.),
	}

static func weighted(table:Dictionary,t:float)->String:
	var total=0.
	for k in table:total+=table[k]
	t*=total
	for k in table:
		t-=table[k]
		if t<0.:return k
	return table.keys().back()

# Direction people left in: toward one of the neighbouring settlements, larger ones
# preferred. Radians in world x/z.
static func escape(town:Dictionary,t:float)->float:
	var best=-1.
	var angle=0.
	for d in [Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1),Vector2i(1,1),Vector2i(-1,-1)]:
		var n=L.node(town.cell.x+d.x,town.cell.y+d.y)
		if n.is_empty():continue
		var score=n.size+L.hash2(n.cell.x,n.cell.y,int(t*977.))
		if score>best:
			best=score
			angle=(n.p-town.p).angle()
	return angle

# Wealth of a lot, 0 poor .. 1 wealthy. Neighbourhoods of 4 x 4 lots share a base so
# the change spreads over several streets. The shore and views raise it, the workshop
# side lowers it, and the old centre mixes rich and poor lot by lot. Independent of how
# far a place has decayed.
static func wealth(town:Dictionary,i:int,j:int)->float:
	var base=L.hash2(town.cell.x*37+floori(i/4.),town.cell.y*37+floori(j/4.),207)
	var p=town.p+Vector2(i,j).rotated(town.angle)*13.
	base+=.22*(1.-smoothstep(60.,240.,L.shore_distance(p)))
	if town.size==3:
		var side=-1 if town.style in ["timber","plain"] else 1
		if (j*side>=4 or i*side>=4) and abs(i)<=7 and abs(j)<=7:base-=.25
	var ring=p.distance_to(town.p)/town.radius
	if ring<.3:base=lerpf(base,L.hash2(town.cell.x*41+i,town.cell.y*41+j,208),.5)
	return clampf(base,0.,1.)
