extends RefCounted
# Where people still hold out, and where they did: walled hamlets and small towns, posts
# beside the roads, lookouts on the heights and, very rarely, an island with a jetty to the
# shore. This only finds the places, from the seed; world/haven.gd draws them and
# life/haven.gd has those who live there. Rare on purpose: whoever travels is alone for hours.
const L=preload("res://world/land.gd")
# Side of the squares they are looked for in, metres. None stands across the edge of one.
const WIDE:=2400.
const KINDS:=["haven","post","lookout","isle"]
# Half its size by rank: a hamlet, a village, a small town.
const HALF:=[Vector2(26.,22.),Vector2(35.,30.),Vector2(47.,39.)]
# How many live there.
const PEOPLE:=[5,8,12]
const NAMES:=["LASTLIGHT","EMBERTON","HAVENBROOK","STONEGATE","NEW HOPE","FIVE OAKS","SMOKEHILL","SPRINGWELL","NORTHGATE","DAYBREAK","PALISADE","STEADFAST","NEWSTEAD","BLACKPINE","WAYREST","IRONGATE","STILLWATER","WHITEROOF","WATCHHILL","LANTERN"]
static var found:={}
static var lock:=Mutex.new()

static func of(c:Vector2i)->Array:
	lock.lock()
	var had=found.get(c)
	lock.unlock()
	if had!=null:return had
	var out=find(c)
	lock.lock()
	if found.size()>2000:found.clear()
	found[c]=out
	lock.unlock()
	return out

# Only what somebody has looked for already: never a pause.
static func known(c:Vector2i):
	lock.lock()
	var had=found.get(c)
	lock.unlock()
	return had

static func cell_of(p:Vector2)->Vector2i:
	return Vector2i((p/WIDE).floor())

static func name_in(c:Vector2i)->String:
	return NAMES[int(L.hash2(c.x,c.y,6403)*NAMES.size())]

static func find(c:Vector2i)->Array:
	var draw=L.hash2(c.x,c.y,6401)
	var s={}
	if draw<.26:s=haven(c,0 if draw<.12 else (1 if draw<.21 else 2))
	elif draw<.5:s=post(c)
	elif draw<.61:s=lookout(c)
	# The sea takes the turn of what found no room.
	if s.is_empty() and L.hash2(c.x,c.y,6402)<.05:s=isle(c)
	if s.is_empty():return []
	s.key="%s:%d,%d"%[s.kind,c.x,c.y]
	s.name=name_in(c)
	# Some of them did not hold.
	s.alive=L.hash2(c.x,c.y,6404)<{"haven":.8,"post":.55,"lookout":.4,"isle":.85}[s.kind]
	s.people=0 if not s.alive else {"haven":PEOPLE[s.get("rank",0)],"post":2+int(L.hash2(c.x,c.y,6405)*2.),"lookout":1,"isle":5}[s.kind]
	return [s]

# Nothing else of the kind of world/landmark.gd may be there already.
static func clear(s:Dictionary)->bool:
	var M=L.Landmark
	var box:Rect2=s.box.grow(50.)
	var span=L.CELL*L.CITY_GRID
	var m=Vector2i((s.p/span).floor())
	for x in range(-1,2):
		for y in range(-1,2):
			if not M.in_reach(m+Vector2i(x,y),box):continue
			for o in M.of_city(m+Vector2i(x,y)):if o.box.intersects(box):return false
	for x in range(floori(box.position.x/M.WIDE),floori(box.end.x/M.WIDE)+1):
		for y in range(floori(box.position.y/M.WIDE),floori(box.end.y/M.WIDE)+1):
			for o in M.of_square(Vector2i(x,y)):if o.box.intersects(box):return false
	return true

static func point(c:Vector2i,k:int,edge:=.07)->Vector2:
	return (Vector2(c)+Vector2(edge+(1.-edge*2.)*L.hash2(c.x*37+k,c.y,6410),edge+(1.-edge*2.)*L.hash2(c.x,c.y*37+k,6411)))*WIDE

# Points along the ordinary roads of a square.
static func beside_roads(c:Vector2i)->Array:
	var out=[]
	var from=Vector2(c)*WIDE
	for x in range(floori(from.x/L.CELL)-1,floori((from.x+WIDE)/L.CELL)+1):
		for y in range(floori(from.y/L.CELL)-1,floori((from.y+WIDE)/L.CELL)+1):
			for e in L.trunks_of(x,y):
				if e.kind<L.DIRT:continue
				for k in range(1,e.pts.size()-1,3):if inside(c,e.pts[k],20.):out.append(e.pts[k])
	return out

static func inside(c:Vector2i,p:Vector2,edge:float)->bool:
	return Rect2(Vector2(c)*WIDE,Vector2.ONE*WIDE).grow(-edge).has_point(p)

static func far_from_starts(p:Vector2,far:float)->bool:
	if p.length()<far:return false
	for q in L.camps:if q.distance_to(p)<far*.6:return false
	return true

# Level ground near a road, a little aside: its gate looks at the road and at the camera.
static func haven(c:Vector2i,rank:int)->Dictionary:
	var M=L.Landmark
	var by=beside_roads(c)
	if by.is_empty():return {}
	for k in 60:
		# Where there is room for no town there may be some for a hamlet.
		var r=rank if k<34 else mini(rank,1 if k<48 else 0)
		var half:Vector2=HALF[r]
		var yaw=(L.hash2(c.x*37+k,c.y,6412)-.5)*.8
		var road=by[int(L.hash2(c.x,c.y*37+k,6415)*by.size())]
		var p=road-Vector2((L.hash2(c.x*37+k,c.y,6416)-.5)*half.x,half.y+14.+90.*L.hash2(c.x*37+k,c.y,6417)).rotated(yaw)
		if not inside(c,p,150.) or not far_from_starts(p,1100.):continue
		var h=M.room_for(p,yaw,half,20.,[4.4,5.4,6.6][r],300.)
		if is_nan(h):continue
		var gate=p+Vector2(0.,half.y).rotated(yaw)
		var lane=M.way_out(gate,yaw+PI*.5,230.)
		if lane.is_empty():continue
		var s=M.make("haven",p,yaw,half,h,41)
		s.rank=r
		s.lane=lane
		s.box=s.box.expand(lane[1]).grow(4.)
		if not clear(s):continue
		s.pads.append(M.rect(s,0.,0.,half.x-1.,half.y-1.,[15.,h,h,0.]))
		# The way through the gate and the place in the middle are bare.
		for q in [[0.,half.y*.5,3.2,half.y*.5+2.],[0.,0.,11.,7.],[0.,1.,half.x-9.,2.4]]:s.paved.append(M.rect(s,q[0],q[1],q[2],q[3]))
		return s
	return {}

# Beside an ordinary road far from the towns: a barrier, a hut, sandbags.
static func post(c:Vector2i)->Dictionary:
	var M=L.Landmark
	var by=beside_roads(c)
	if by.is_empty():return {}
	for k in 80:
		var p=by[int(L.hash2(c.x,c.y*37+k,6418)*by.size())]
		if not inside(c,p,40.):continue
		var r=L.road_at(p)
		if absf(r[0])>20. or r[7]!=0. or r[1]<L.GRAVEL:continue
		p=L.on_axis(p,r)
		r=L.road_at(p)
		if absf(r[0])>1. or r[7]!=0. or r[8]<500. or r[6]>1.:continue
		var dir=Vector2(r[4],r[5]).normalized()
		if dir.x<0.:dir=-dir
		# Seen from the side; a road straight up the picture hides behind its own hut.
		if absf(dir.y)>.86 or not far_from_starts(p,800.):continue
		var n=L.nearest_node(p)
		if not n.is_empty() and p.distance_to(n.p)<n.radius+260.:continue
		var h=r[2]
		var good=true
		for x in [-15.,0.,15.]:
			var q=p+dir*x
			var a=L.road_at(q)
			if absf(a[0])>1.3 or a[7]!=0. or absf(a[2]-h)>1. or L.on_bridge(q):good=false
			for z in [-13.,-7.,9.]:
				if not good:break
				var w=p+Vector2(x,z).rotated(dir.angle())
				var f=L.natural(w)
				if absf(f[0]-h)>3.1 or f[1]<20. or absf(L.road_at(w)[0])<absf(z)-3.:good=false
		if not good:continue
		var s=M.make("post",p,dir.angle(),Vector2(17.,14.),h,42)
		if not clear(s):continue
		s.pads.append(M.rect(s,0.,0.,15.,12.,[12.,h,h,0.]))
		return s
	return {}

# A tower on a height from which much can be seen.
static func lookout(c:Vector2i)->Dictionary:
	var M=L.Landmark
	var best={}
	var most=-INF
	for k in 14:
		var p=point(c,k,.05)
		if not far_from_starts(p,600.):continue
		var yaw=(L.hash2(c.x*37+k,c.y,6413)-.5)*.8
		var h=M.room_for(p,yaw,Vector2(9.,8.),13.,2.6,90.,.2)
		if is_nan(h):continue
		var over=h
		for a in 4:over-=L.natural(p+Vector2.from_angle(a*PI*.5)*110.)[0]*.25
		if over<=most:continue
		var s=M.make("lookout",p,yaw,Vector2(9.,8.),h,43)
		if not clear(s):continue
		most=over
		best=s
	if not best.is_empty():best.pads.append(M.rect(best,0.,0.,7.,6.,[6.,best.h,best.h,0.]))
	return best

# A flat island off the coast, and planks on piles from its gate to the shore.
static func isle(c:Vector2i)->Dictionary:
	var M=L.Landmark
	for k in 40:
		var p=point(c,k,.09)
		var out=L.sea_distance(p)
		if out>-62. or out<-150. or not far_from_starts(p,900.):continue
		var g=(Vector2(L.sea_distance(p+Vector2(20,0))-L.sea_distance(p-Vector2(20,0)),L.sea_distance(p+Vector2(0,20))-L.sea_distance(p-Vector2(0,20)))).normalized()
		if g==Vector2.ZERO:continue
		var t=40.
		while t<190. and L.sea_distance(p+g*t)<0.:t+=4.
		if t>=190. or t<62.:continue
		var land=p+g*(t+5.)
		var free=true
		for a in 16:
			var u=Vector2.from_angle(a*TAU/16.)
			if L.sea_distance(p+u*50.)>-9.:free=false
		if not free or L.natural(land+g*4.)[0]>3.2 or L.natural(land+g*4.)[1]<1. or absf(L.road_at(land)[0])<9.:continue
		var n=L.nearest_node(land)
		if not n.is_empty() and land.distance_to(n.p)<n.radius+240.:continue
		var h=1.35
		var s=M.make("isle",p,(L.hash2(c.x*37+k,c.y,6414)-.5)*.5,Vector2(33.,25.),h,44)
		var on=p+g*23.
		s.link=[on,land]
		s.rank=0
		s.box=s.box.expand(land).grow(5.)
		if not clear(s):continue
		# Three rough slabs make a shape nobody drew with a ruler.
		for q in [[0.,0.,27.,16.,0.],[-6.,2.,17.,20.,.5],[8.,-1.,18.,19.,-.45]]:
			var m=p+Vector2(q[0],q[1]).rotated(s.yaw)
			var a=s.yaw+q[4]
			s.pads.append(PackedFloat32Array([m.x,m.y,cos(a),sin(a),q[2],q[3],19.,h,h,3.]))
			s.quays.append(PackedFloat32Array([m.x,m.y,cos(a),sin(a),q[2]+5.5,q[3]+5.5,3.]))
		var way=(land-on).angle()+PI*.5
		var mid=(on+land)*.5
		var long=on.distance_to(land)*.5
		s.pads.append(PackedFloat32Array([mid.x,mid.y,cos(way),sin(way),1.5,long,.5,h,h,2.]))
		s.quays.append(PackedFloat32Array([mid.x,mid.y,cos(way),sin(way),1.7,long+.2,2.]))
		return s
	return {}
