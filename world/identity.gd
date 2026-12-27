extends RefCounted
# What a town was and how it ended, decided once from the town's own seed so that
# every chunk agrees. Later stages read these choices: the main square, the
# landmark, public buildings, the escape route and the traces of the last days.
# Populations are game settings, not statistics.
const L=preload("res://world/land.gd")
const Era=preload("res://world/era.gd")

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
const POPULATION=[[0,0],[30,220],[250,1100],[1400,6000],[26000,62000]]

static var routes={}
static var route_lock=Mutex.new()

static func of(town:Dictionary)->Dictionary:
	if town.is_empty():return {}
	var c=town.cell
	var r=func(k):return L.hash2(c.x,c.y,300+k)
	var founding=FOUNDING[town.style][int(r.call(1)*FOUNDING[town.style].size())]
	var span=POPULATION[town.size]
	var population=int(lerpf(span[0],span[1],pow(r.call(2),1.6)))
	if town.size==4:population=int(lerpf(46000.,62000.,r.call(2))) if L.Cityplan.metro(town) else int(lerpf(26000.,45000.,pow(r.call(2),1.6)))
	var shore=L.still_distance(town.p)
	var wet=shore<320. or L.natural(town.p)[3]>.25
	var fates=FATES.duplicate()
	if not wet:fates.erase("flood")
	var squares=SQUARES.duplicate()
	if town.style!="coast" or shore>260.:squares.erase("harbour")
	if town.size<3:
		squares.erase("transit")
		squares.erase("republic")
	var exit=route(town,r.call(5))
	return {
		"founding":founding,
		"population":population,
		"landmark":LANDMARK[founding],
		"fate":weighted(fates,r.call(3)) if Era.whole<=0. else "silent",
		"square":weighted(squares,r.call(4)),
		"escape":exit.angle,
		"edge":exit.edge,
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
# Use actual edges. The road generator can omit even a close neighbour.
static func route(town,t):
	route_lock.lock()
	var known=routes.get(town.cell)
	route_lock.unlock()
	if known!=null:return known
	var best=-1.
	var choice={"angle":town.angle,"edge":Vector3i(-1,-1,0)}
	for d in [Vector2i.RIGHT,Vector2i.LEFT,Vector2i.DOWN,Vector2i.UP,Vector2i.ONE,-Vector2i.ONE]:
		var dest=town.cell+d
		var n=L.node(dest.x,dest.y)
		if n.is_empty():continue
		var score=n.size+L.hash2(dest.x,dest.y,int(t*977.))
		if score<=best:continue
		var c=town.cell.min(dest)
		var key=Vector3i(c.x,c.y,absi(d.x)+2*absi(d.y))
		for e in L.trunks_of(c.x,c.y):
			if e.id!=key:continue
			best=score
			choice={"angle":(n.p-town.p).angle(),"edge":key}
			break
	route_lock.lock()
	if routes.size()>400:routes.clear()
	routes[town.cell]=choice
	route_lock.unlock()
	return choice

static func escape(town:Dictionary,t:float)->float:
	return route(town,t).angle

# Wealth of a lot, 0 poor .. 1 wealthy. Neighbourhoods of 4 x 4 lots share a base so
# the change spreads over several streets. The shore and views raise it, the workshop
# side lowers it, and the old centre mixes rich and poor lot by lot. Independent of how
# far a place has decayed.
static func wealth(town:Dictionary,i:int,j:int)->float:
	var base=L.hash2(town.cell.x*37+floori(i/4.),town.cell.y*37+floori(j/4.),207)
	var p=town.p+Vector2(i,j).rotated(town.angle)*13.
	base+=.22*(1.-smoothstep(60.,240.,L.shore_distance(p)))
	if town.size>=3:
		var side=-1 if town.style in ["timber","plain"] else 1
		if (j*side>=4 or i*side>=4) and abs(i)<=7 and abs(j)<=7:base-=.25
	var ring=p.distance_to(town.p)/town.radius
	if ring<.3:base=lerpf(base,L.hash2(town.cell.x*41+i,town.cell.y*41+j,208),.5)
	return clampf(base,0.,1.)
