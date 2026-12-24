extends RefCounted
# The story of a town: which of eight ways it ended, who lived there, whether anybody meant to
# fetch them at all, and the board at the way into it that says so. It follows from the fate
# in world/identity.gd, so what stands in the streets and what the papers say agree.
const L=preload("res://world/land.gd")
const Identity=preload("res://world/identity.gd")
const TALES:={"panic":["evacuation","evacuation","spread"],"flood":["disaster"],"siege":["defence"],"fire":["conflict","defence"],
	"orderly":["evacuation","migration","scarcity"],"reclaimed":["migration","scarcity"],"unfinished":["scarcity","conflict"],"silent":["quarantine","spread"]}
const PEOPLE:=["Alice","Ben","Clara","Daniel","Edith","Frank","Grace","Harold","Ingrid","Jonas","Karen","Leonard","Martha","Nils","Olive","Peter","Rose","Samuel","Thea","Victor","Wilma","Oscar","Ellen","Hugo"]

static func of(town:Dictionary)->Dictionary:
	if town.is_empty():return {}
	var c=town.cell
	var r=func(k):return L.hash2(c.x,c.y,7400+k)
	var list=TALES[Identity.of(town).fate]
	var a=int(r.call(1)*PEOPLE.size())
	return {"tale":list[int(r.call(0)*list.size())],"a":PEOPLE[a],"b":PEOPLE[(a+1+int(r.call(2)*(PEOPLE.size()-1)))%PEOPLE.size()],"left":left_out(town)}

# Small places that the plan of the great evacuation passed over on purpose.
static func left_out(town:Dictionary)->bool:
	return town.size in [1,2] and L.hash2(town.cell.x,town.cell.y,7411)<.3

# Towns around, the nearest first.
static func around(p:Vector2,reach:int)->Array:
	var c=Vector2i(floori(p.x/L.CELL),floori(p.y/L.CELL))
	var out=[]
	for x in range(-reach,reach+1):
		for y in range(-reach,reach+1):
			var n=L.node(c.x+x,c.y+y)
			if not n.is_empty() and n.size>0:out.append([n.p.distance_to(p),n])
	out.sort_custom(func(m,n):return m[0]<n[0] if m[0]!=n[0] else m[1].cell<n[1].cell)
	return out.map(func(q):return q[1])

# The town next to this one by another name.
static func next(town:Dictionary)->String:
	for n in around(town.p,3):if n.cell!=town.cell and n.name!=town.name:return n.name
	return town.name

# --- The board ------------------------------------------------------------------------------

const OFF:=6.1
# Where the board of a town stands, facing who comes in: {"p","yaw","town"}, or {} where there is no room for one.
static var boards:={}
static var lock:=Mutex.new()

static func board(town:Dictionary)->Dictionary:
	if town.is_empty() or town.size<1 or town.size>3:return {}
	lock.lock()
	var known=boards.get(town.cell)
	lock.unlock()
	if known!=null:return known
	var out=spot(town)
	lock.lock()
	if boards.size()>400:boards.clear()
	boards[town.cell]=out
	lock.unlock()
	return out

# Beside one of the roads that lead in, on the right of who comes in.
static func spot(town:Dictionary)->Dictionary:
	var c=town.cell
	for from in [c,c-Vector2i(1,0),c-Vector2i(0,1),c-Vector2i(1,1)]:
		for e in L.trunks_of(from.x,from.y):
			var pts=e.pts
			if minf(pts[0].distance_to(town.p),pts[-1].distance_to(town.p))>town.radius*.8:continue
			pts=pts.duplicate()
			if pts[0].distance_to(town.p)<pts[-1].distance_to(town.p):pts.reverse()
			for far in [48.,56.,64.,73.,84.,97.,112.]:
				for i in range(pts.size()-1,0,-1):
					if pts[i-1].distance_to(town.p)<=town.radius+far or pts[i].distance_to(town.p)>town.radius+far:continue
					var dir=(pts[i]-pts[i-1]).normalized()
					var q=pts[i-1].lerp(pts[i],clampf((pts[i-1].distance_to(town.p)-town.radius-far)/maxf(.1,pts[i-1].distance_to(town.p)-pts[i].distance_to(town.p)),0.,1.))
					var p=q+dir.orthogonal()*-OFF
					if fits(p,(-dir).angle()-PI*.5):return {"p":p,"yaw":(-dir).angle()-PI*.5,"town":town}
					break
	return {}

static func fits(p:Vector2,yaw:float)->bool:
	# The things around the board must stand on ground as even as a slope can be.
	var h=L.y(p)
	var lean=lean_at(p,yaw)
	if lean.length()>.27:return false
	for q in [Vector2(1.8,-1.6),Vector2(3.2,-2.8),Vector2(3.2,1.2),Vector2(1.5,-3.6),Vector2(1.6,2.2)]:
		if absf(L.y(p+q.rotated(yaw))-h-q.dot(lean))>.36:return false
	var road=absf(L.road_at(p)[0])
	return road>OFF-1.6 and road<OFF+1.6 and L.dist(p)>4. and not L.on_bridge(p) and L.slope(p).length()<.26 and L.sample(p)[10]>5. and L.Landmark.at(p).is_empty()

# How the ground leans there, along and across: metres up for each metre.
static func lean_at(p:Vector2,yaw:float)->Vector2:
	var at=func(x,z):return L.y(p+Vector2(x,z).rotated(yaw))
	return Vector2((at.call(3.,-.8)-at.call(-.6,-.8))/3.6,(at.call(1.4,2.2)-at.call(1.4,-3.4))/5.6)
