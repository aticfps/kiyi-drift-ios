extends RefCounted
# Railways between cities: the same search as for motorways, but flatter and with wider bends,
# and not for every pair of cities. A line ends before each city at the head of an avenue.
# It crosses motorways and roads on the level.
const L=preload("res://world/land.gd")
const Motorway=preload("res://world/motorway.gd")
const SHARE:=.78
const MOST:=6
const BEND:=170.
const STEEPEST:=.05
# From the end of the avenue to the buffer stop.
const HEAD:=44.
const PIECE:=48

static var lock:=Mutex.new()
static var finding:=Mutex.new()
static var ways:={}

# Which of the pairs of cities have a line. Every city that is joined at all has one.
static func has_line(m:Vector2i,k:int)->bool:
	return k==0 or L.hash2(m.x*5+k,m.y*5,960)<SHARE

static func near(area:Rect2)->Array:
	var out=[]
	var c=area.get_center()/(L.CELL*L.CITY_GRID)
	var m=Vector2i(floori(c.x),floori(c.y))
	var slack=Motorway.ROOM+area.size.length()*.5
	var reach=Motorway.REACH+1
	for x in range(-reach,reach+1):
		for y in range(-reach,reach+1):
			var at=m+Vector2i(x,y)
			var to=Motorway.from(at)
			for k in to.size():
				if not has_line(at,k):continue
				var a=Motorway.city(at)
				var b=Motorway.city(to[k])
				if Geometry2D.get_closest_point_to_segment(area.get_center(),a.p,b.p).distance_to(area.get_center())>slack:continue
				var w=way(Vector3i(a.cell.x,a.cell.y,-1-k))
				if not w.is_empty() and w.box.intersects(area):out.append(w)
	return out

static func pieces(r:Vector2i)->Array:
	var out=[]
	var area=Rect2(Vector2(r)*L.CELL,Vector2.ONE*L.CELL)
	for w in near(area):
		var k=0
		while k<w.pts.size()-1:
			var end=mini(k+PIECE,w.pts.size()-1)
			var box=Rect2(w.pts[k],Vector2.ZERO)
			for i in range(k+1,end+1):box=box.expand(w.pts[i])
			if box.grow(33.+L.BUCKET).intersects(area):
				out.append({"id":w.id,"part":Vector4i(w.id.x,w.id.y,w.id.z,k),"pts":w.pts.slice(k,end+1),"hs":w.hs.slice(k,end+1),"kind":w.kind,"arc":w.arcs[k]})
			k=end
	return out

# As a motorway, and "meets": [[number of the motorway, metre on it, metre here, sine of the angle]].
static func way(id:Vector3i)->Dictionary:
	lock.lock()
	var hit=ways.get(id)
	lock.unlock()
	if hit!=null:return hit
	finding.lock()
	lock.lock()
	hit=ways.get(id)
	lock.unlock()
	if hit==null:
		hit=find(id)
		lock.lock()
		ways[id]=hit
		lock.unlock()
	finding.unlock()
	return hit

static func find(id:Vector3i)->Dictionary:
	var m=Motorway.field(Vector2i(id.x,id.y))
	var to=Motorway.from(m)
	var k=-1-id.z
	if k<0 or k>=to.size() or not has_line(m,k):return {}
	var a=Motorway.city(m)
	var b=Motorway.city(to[k])
	var ga=gates_of(m).get(id,[])
	var gb=gates_of(to[k]).get(id,[])
	if ga.is_empty() or gb.is_empty():return {}
	# Straight into the station.
	var from_=ga[0]+ga[1]*300.
	var to_=gb[0]+gb[1]*300.
	var roads=Motorway.near(Rect2(from_,Vector2.ZERO).expand(to_).grow(Motorway.ROOM*.6))
	# Large junctions stand where they stand.
	var around=func(line:PackedVector2Array)->Array:
		var out=[]
		for w in roads:for q in L.flyovers().sites(w,line):out.append([q,350.])
		return out
	var rough=Motorway.search(from_,to_,a,b,roads.map(func(w):return w.pts),around)
	if rough.size()<2:return {}
	var places=Motorway.villages(ga[0],gb[0],a,b)
	var pts=PackedVector2Array()
	for radius in [1.3,2.,2.8]:
		var bent=turned(rough,ga,BEND*radius)
		bent.reverse()
		bent=turned(bent,gb,BEND*radius)
		bent.reverse()
		pts=Motorway.smooth(bent,ga,gb,places,BEND)
		if even(pts):break
	var arcs=PackedFloat32Array([0.])
	var box=Rect2(pts[0],Vector2.ZERO)
	for i in range(1,pts.size()):
		arcs.append(arcs[-1]+pts[i].distance_to(pts[i-1]))
		box=box.expand(pts[i])
	var pins={}
	var meets=[]
	for w in roads:
		if not w.box.intersects(box):continue
		for i in pts.size()-1:
			if not w.box.has_point(pts[i]):continue
			var j=0
			while j<w.pts.size()-1:
				# Points lie 16 m apart, so far ones can be skipped by their distance.
				var d=w.pts[j].distance_to(pts[i])
				if d>40.:
					j+=maxi(1,int((d-36.)/17.))
					continue
				var c=Geometry2D.segment_intersects_segment(pts[i],pts[i+1],w.pts[j],w.pts[j+1])
				if c!=null:
					var t=w.pts[j].distance_to(c)/w.pts[j].distance_to(w.pts[j+1])
					# Below a viaduct it goes through.
					if L.flyovers().aloft(w,w.arcs[j]+w.pts[j].distance_to(c),-20.):
						j+=1
						continue
					pins[i]=lerpf(w.hs[j],w.hs[j+1],t)
					pins[i+1]=pins[i]
					meets.append([w.id,w.arcs[j]+w.pts[j].distance_to(c),arcs[i]+pts[i].distance_to(c),absf((pts[i+1]-pts[i]).normalized().cross((w.pts[j+1]-w.pts[j]).normalized()))])
				j+=1
	pins.erase(0)
	pins.erase(pts.size()-1)
	var hs=Motorway.heights(pts,L.base_height(ga[0]),L.base_height(gb[0]),STEEPEST,pins,roads_at(pts))
	return {"id":id,"pts":pts,"hs":hs,"kind":L.GRAVEL,"narrow":1.,"arcs":arcs,"length":arcs[-1],"from":a,"to":b,"box":box.grow(37.),"meets":meets}

# Has it no bend that is too sharp.
static func even(pts:PackedVector2Array)->bool:
	for k in range(1,pts.size()-1):
		var s=pts[k]-pts[k-1]
		if absf(s.angle_to(pts[k+1]-pts[k]))*BEND*.86>s.length():return false
	return true

# Where a line has to turn off soon after the station it does so on a wide arc.
static func turned(rough:PackedVector2Array,g:Array,radius:float)->PackedVector2Array:
	var p:Vector2=g[0]+g[1]*130.
	var i=0
	while i<rough.size()/2 and rough[i].distance_to(p)<radius*3.2:i+=1
	var goal=rough[i]
	if absf(g[1].angle_to(goal-p))<.15:return rough.slice(i)
	var side=signf(g[1].cross(goal-p))
	var way_:Vector2=g[1]
	var out=PackedVector2Array()
	for k in 40:
		if absf(way_.angle_to(goal-p))<.12:break
		way_=way_.rotated(side*40./radius)
		p+=way_*40.
		out.append(p)
	out.append_array(rough.slice(i))
	return out

# Points where roads between places are likely to cross, and the height of the ground there.
# The roads themselves are not worked out for this: they follow the ground, a little beside the
# straight line, and come up or down to the rails on ramps (L.ramped).
static func roads_at(pts:PackedVector2Array)->Dictionary:
	var out={}
	var done={}
	for i in pts.size()-1:
		var c=Vector2i((pts[i]/L.CELL).floor())
		for x in range(-1,2):
			for y in range(-1,2):
				var a=L.place(c.x+x,c.y+y)
				if a.is_empty():continue
				for d in [Vector2i(1,0),Vector2i(0,1),Vector2i(1,1)]:
					var key=Vector3i(c.x+x,c.y+y,d.x+d.y*2)
					if not done.has(key):
						var b=L.place(c.x+x+d.x,c.y+y+d.y)
						done[key]=[a.p,b.p] if not b.is_empty() else null
					var line=done[key]
					if line!=null and Geometry2D.segment_intersects_segment(pts[i],pts[i+1],line[0],line[1])!=null:out[i]=L.base_height(pts[i])
	return out

# All lines of a city by their numbers, each with a terminus of its own: line -> [point, way out].
static var heads:={}
static func gates_of(m:Vector2i)->Dictionary:
	lock.lock()
	var hit=heads.get(m)
	lock.unlock()
	if hit!=null:return hit
	var n=Motorway.city(m)
	var out={}
	var used=[]
	for x in range(-Motorway.REACH,Motorway.REACH+1):
		for y in range(-Motorway.REACH,Motorway.REACH+1):
			var at=m+Vector2i(x,y)
			var to=Motorway.from(at)
			for k in to.size():
				if not has_line(at,k) or (at!=m and to[k]!=m):continue
				var a=Motorway.city(at)
				var g=gate(n,Motorway.city(to[k]).p if at==m else a.p,used)
				if g.is_empty():continue
				used.append(g[0])
				out[Vector3i(a.cell.x,a.cell.y,-1-k)]=g
	lock.lock()
	heads[m]=out
	lock.unlock()
	return out

# The buffer stop: before the end of an avenue that neither a road, a motorway nor another line
# uses. [point, way out]
static func gate(n:Dictionary,goal:Vector2,used:Array)->Array:
	var taken=[]
	for d in [Vector2i(1,0),Vector2i(0,1),Vector2i(1,1),Vector2i(-1,0),Vector2i(0,-1),Vector2i(-1,-1)]:
		var o=L.place(n.cell.x+d.x,n.cell.y+d.y)
		if not o.is_empty():taken.append(L.gate(n,o.p)[0])
	var lanes=PackedVector2Array()
	for w in Motorway.near(Rect2(n.p-Vector2.ONE*1700.,Vector2.ONE*3400.)):
		for q in w.pts:if q.distance_to(n.p)<n.radius+520.:lanes.append(q)
		if w.from.cell==n.cell:taken.append(w.pts[0])
		if w.to.cell==n.cell:taken.append(w.pts[-1])
	var way_=(goal-n.p).rotated(-n.angle).angle()
	var best=[]
	var least=9.
	for g in Motorway.Cityplan.gates(n):
		var at=n.p+g[0].rotated(n.angle)
		if taken.any(func(q):return q.distance_to(at)<40.):continue
		var turn=absf(angle_difference(g[0].angle(),way_))+.35*absf(angle_difference((-g[1]).angle(),way_))
		if turn>=least:continue
		var out=-g[1].rotated(n.angle)
		# Room for the station; beyond it a bridge will do, but dry and even ground is better.
		var fit=true
		var uneven=0.
		var h=L.base_height(at+out*40.)
		for i in range(0,5):fit=fit and L.wet(at+out*i*22.)>=12.
		for i in range(5,13):if L.wet(at+out*i*22.)<12.:turn+=.12
		for x in [-14.,0.,14.]:
			for y in [24.,40.,56.]:
				var q=at+out*y+out.orthogonal()*x
				uneven=maxf(uneven,absf(L.base_height(q)-h))
				fit=fit and uneven<5. and L.wet(q)>8.
		turn+=uneven*.2
		for q in lanes:
			if Geometry2D.get_closest_point_to_segment(q,at,at+out*330.).distance_to(q)<95.:fit=false
		for q in used:if q.distance_to(at+out*HEAD)<150.:fit=false
		if fit and turn<least:
			least=turn
			best=[at+out*HEAD,out]
	return best
