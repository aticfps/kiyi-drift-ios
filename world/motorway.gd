extends RefCounted
# Motorways between cities. Each one looks for its own way over a coarse grid: round lakes and
# mountains, past the villages, over a river where it is narrow. Two lanes each way.
# Which cities are joined follows from where they lie, so every region agrees on it.
const L=preload("res://world/land.gd")
const Cityplan=preload("res://world/cityplan.gd")
# What distances across it are multiplied with (see street() in land.gd).
const WIDE:=.5
# Numbers its roads carry as id.z: more than any road between places, less than a street.
const FIRST:=4
const LAST:=9
# Cities further apart than this many fields of the city grid are not joined.
const REACH:=3
const LONGEST:=21000.
# The grid the way is looked for on, and how far to the side of the straight line it may go.
const GRID:=140.
const ROOM:=3600.
const STEP:=16.
const BEND:=95.
# Added to the ground index in pieces of this many points.
const PIECE:=48
const STEEPEST:=.075

static var lock:=Mutex.new()
static var finding:=Mutex.new()
static var links:={}
static var ways:={}

static func field(cell:Vector2i)->Vector2i:
	return Vector2i(floori(cell.x/float(L.CITY_GRID)),floori(cell.y/float(L.CITY_GRID)))

static func city(m:Vector2i)->Dictionary:
	return L.city_of(m.x*L.CITY_GRID,m.y*L.CITY_GRID)

# The cities a city sends a motorway to: those with no third one nearer to both.
static func from(m:Vector2i)->Array:
	lock.lock()
	var hit=links.get(m)
	lock.unlock()
	if hit!=null:return hit
	var out=[]
	var a=city(m)
	if not a.is_empty():
		var around=[]
		for x in range(-REACH,REACH+1):
			for y in range(-REACH,REACH+1):
				if x==0 and y==0:continue
				var c=city(m+Vector2i(x,y))
				if not c.is_empty() and c.p.distance_to(a.p)<LONGEST:around.append([m+Vector2i(x,y),c.p])
		for one in around:
			# Each pair once, from the one further west.
			if one[0].x<m.x or (one[0].x==m.x and one[0].y<m.y):continue
			var d=a.p.distance_to(one[1])
			var direct=true
			for o in around:
				if o!=one and maxf(o[1].distance_to(a.p),o[1].distance_to(one[1]))<d:direct=false
			if direct and out.size()<=LAST-FIRST:out.append(one[0])
	lock.lock()
	links[m]=out
	lock.unlock()
	return out

# All that may come into a rectangle.
static func near(area:Rect2)->Array:
	var out=[]
	var c=area.get_center()/(L.CELL*L.CITY_GRID)
	var m=Vector2i(floori(c.x),floori(c.y))
	var slack=ROOM+area.size.length()*.5
	for x in range(-REACH-1,REACH+2):
		for y in range(-REACH-1,REACH+2):
			var to=from(m+Vector2i(x,y))
			for k in to.size():
				var a=city(m+Vector2i(x,y))
				var b=city(to[k])
				if Geometry2D.get_closest_point_to_segment(area.get_center(),a.p,b.p).distance_to(area.get_center())>slack:continue
				var w=way(Vector3i(a.cell.x,a.cell.y,FIRST+k))
				if not w.is_empty() and w.box.intersects(area):out.append(w)
	return out

# What of them lies in or beside a region of the ground index, for L.add_edge.
static func pieces(r:Vector2i)->Array:
	var out=[]
	var area=Rect2(Vector2(r)*L.CELL,Vector2.ONE*L.CELL)
	for w in near(area):
		var k=0
		while k<w.pts.size()-1:
			var end=mini(k+PIECE,w.pts.size()-1)
			var box=Rect2(w.pts[k],Vector2.ZERO)
			for i in range(k+1,end+1):box=box.expand(w.pts[i])
			if box.grow(33./WIDE+L.BUCKET).intersects(area):
				out.append({"id":w.id,"part":Vector4i(w.id.x,w.id.y,w.id.z,k),"pts":w.pts.slice(k,end+1),"hs":w.hs.slice(k,end+1),"kind":w.kind,"narrow":WIDE,"arc":w.arcs[k],"taper":w.length,"w":k})
			k=end
	return out

# {"id","pts","hs","kind","narrow","arcs","length","from","to","box"}, empty where there is no way.
static func way(id:Vector3i)->Dictionary:
	lock.lock()
	var hit=ways.get(id)
	lock.unlock()
	if hit!=null:return hit
	# Two threads must not look for the same one.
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
	var m=field(Vector2i(id.x,id.y))
	var to=from(m)
	if id.z-FIRST>=to.size():return {}
	var a=city(m)
	var b=city(to[id.z-FIRST])
	var ga=gate(a,b.p)
	var gb=gate(b,a.p)
	if ga.is_empty() or gb.is_empty():return {}
	# A straight piece out of the avenue first.
	var from_=ga[0]+ga[1]*260.
	var to_=gb[0]+gb[1]*260.
	var rough=search(from_,to_,a,b)
	if rough.size()<2:return {}
	var pts=smooth(rough,ga,gb,villages(ga[0],gb[0],a,b))
	var hs=heights(pts,L.base_height(ga[0]),L.base_height(gb[0]),STEEPEST)
	var arcs=PackedFloat32Array([0.])
	var box=Rect2(pts[0],Vector2.ZERO)
	for k in range(1,pts.size()):
		arcs.append(arcs[-1]+pts[k].distance_to(pts[k-1]))
		box=box.expand(pts[k])
	return {"id":id,"pts":pts,"hs":hs,"kind":L.PAVING,"narrow":WIDE,"arcs":arcs,"length":arcs[-1],"from":a,"to":b,"box":box.grow(33./WIDE+4.),"aloft":valleys(pts,hs,arcs)}

# Where it lies too high above the land for a dam it crosses on piers: [[metre, metre]].
const HIGH_:=8.
static func valleys(pts:PackedVector2Array,hs:PackedFloat32Array,arcs:PackedFloat32Array)->Array:
	var off=PackedFloat32Array()
	for k in pts.size():off.append(hs[k]-maxf(0.,L.base_height(pts[k])))
	var out=[]
	var k=0
	while k<pts.size():
		if off[k]<HIGH_ or arcs[k]<700. or arcs[k]>arcs[-1]-700.:
			k+=1
			continue
		var a=k
		var b=k
		var last=k
		while b+1<pts.size() and b-last<6 and arcs[b+1]<arcs[-1]-700.:
			b+=1
			if off[b]>=HIGH_:last=b
		b=last
		if b-a>=4:
			while off[a]>5.6 and arcs[a]>500. and (out.is_empty() or arcs[a]>out[-1][1]+60.):a-=1
			while off[b]>5.6 and arcs[b]<arcs[-1]-500.:b+=1
			out.append([arcs[a],arcs[b]])
		k=maxi(b,last)+1
	return out

# Where it leaves a city: an avenue that points there and that no other road uses. [point, way out]
static func gate(n:Dictionary,goal:Vector2)->Array:
	var taken=[]
	for d in [Vector2i(1,0),Vector2i(0,1),Vector2i(1,1),Vector2i(-1,0),Vector2i(0,-1),Vector2i(-1,-1)]:
		var o=L.place(n.cell.x+d.x,n.cell.y+d.y)
		if not o.is_empty():taken.append(L.gate(n,o.p)[0])
	var way_=(goal-n.p).rotated(-n.angle).angle()
	var best=[]
	var least=2.6
	for g in Cityplan.gates(n):
		var at=n.p+g[0].rotated(n.angle)
		var turn=absf(angle_difference(g[0].angle(),way_))+.35*absf(angle_difference((-g[1]).angle(),way_))
		if turn>=least or taken.any(func(q):return q.distance_to(at)<40.):continue
		var dry=true
		for k in range(-4,14):dry=dry and L.wet(Cityplan.behind(n,g,k))>=10.
		if dry:
			least=turn
			best=[at,-g[1].rotated(n.angle)]
	return best

# All places it may come near, but for its two ends.
static func villages(p:Vector2,q:Vector2,a:Dictionary,b:Dictionary)->Array:
	var out=[]
	var middle=((p+q)*.5/L.CELL).floor()
	var half=ceili((p.distance_to(q)*.5+ROOM)/L.CELL)+1
	for x in range(-half,half+1):
		for y in range(-half,half+1):
			var c=Vector2i(middle)+Vector2i(x,y)
			var at=(Vector2(c)+Vector2(.5,.5))*L.CELL
			if Geometry2D.get_closest_point_to_segment(at,p,q).distance_to(at)>ROOM+1200.:continue
			var n=L.place(c.x,c.y)
			if not n.is_empty() and n.size>0 and n.cell!=a.cell and n.cell!=b.cell:out.append(n)
	return out

# The cheapest way over the grid, as points GRID metres apart.
# beside: lines it should not run along, though it may cross them. around: told of a way, it
# names the things on it to go round, as [point, radius].
static func search(p:Vector2,q:Vector2,a:Dictionary,b:Dictionary,beside:=[],around:=Callable())->PackedVector2Array:
	var u=(q-p).normalized()
	var v=u.orthogonal()
	var length=p.distance_to(q)
	var back=ceili(900./GRID)
	var nx=ceili(length/GRID)
	var gx=length/nx
	var ny=ceili(ROOM/GRID)
	var grid=AStarGrid2D.new()
	grid.region=Rect2i(-back,-ny,nx+back*2+1,ny*2+1)
	grid.cell_size=Vector2(gx,GRID)
	grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ALWAYS
	grid.update()
	var w=grid.region.size.x
	var high=PackedFloat32Array()
	var wet=PackedByteArray()
	for y in range(-ny,ny+1):
		for x in range(-back,nx+back+1):
			var f=L.natural(p+u*(x*gx)+v*(y*GRID))
			high.append(f[0])
			wet.append(1 if f[1]<14. else 0)
	# People live there, or begin there.
	var shun=[[a.p,a.radius+140.],[b.p,b.radius+140.]]
	for n in villages(p,q,a,b):shun.append([n.p,n.radius+(150. if n.size<4 else 200.)])
	for c in L.camps:shun.append([c,520.])
	for y in range(-ny,ny+1):
		for x in range(-back,nx+back+1):
			var k=(y+ny)*w+x+back
			var cost=1.
			if wet[k]:cost+=16.
			var rise=0.
			if x>-back:rise=maxf(rise,absf(high[k]-high[k-1]))
			if x<nx+back:rise=maxf(rise,absf(high[k]-high[k+1]))
			if y>-ny:rise=maxf(rise,absf(high[k]-high[k-w]))
			if y<ny:rise=maxf(rise,absf(high[k]-high[k+w]))
			cost+=1.6*pow(rise/8.,1.8)
			grid.set_point_weight_scale(Vector2i(x,y),cost)
	for line in beside:
		var done={}
		for k in range(0,line.size(),5):
			var c=Vector2i(roundi((line[k]-p).dot(u)/gx),roundi((line[k]-p).dot(v)/GRID))
			if done.has(c) or not grid.region.has_point(c):continue
			done[c]=true
			grid.set_point_weight_scale(c,grid.get_point_weight_scale(c)+5.)
	var avoid=func(s:Array):
		var c=Vector2((s[0]-p).dot(u)/gx,(s[0]-p).dot(v)/GRID)
		var r=s[1]/minf(gx,GRID)
		for x in range(maxi(-back,floori(c.x-r)),mini(nx+back,ceili(c.x+r))+1):
			for y in range(maxi(-ny,floori(c.y-r)),mini(ny,ceili(c.y+r))+1):
				var at=p+u*(x*gx)+v*(y*GRID)
				if at.distance_to(s[0])<s[1]:grid.set_point_weight_scale(Vector2i(x,y),grid.get_point_weight_scale(Vector2i(x,y))+40.)
	for s in shun:avoid.call(s)
	var known=[]
	while true:
		var out=PackedVector2Array()
		for c in grid.get_id_path(Vector2i.ZERO,Vector2i(nx,0)):out.append(p+u*(c.x*gx)+v*(c.y*GRID))
		if not around.is_valid() or known.size()>9:return out
		var more=around.call(out).filter(func(s):return not known.has(s))
		if more.is_empty():return out
		for s in more:avoid.call(s)
		known.append_array(more)
	return PackedVector2Array()

static func passes(pts:PackedVector2Array,n:Dictionary)->bool:
	for k in range(0,pts.size(),4):
		if pts[k].distance_to(n.p)<n.radius+200.:return true
	return false

# Long even bends, points STEP metres apart.
static func smooth(rough:PackedVector2Array,ga:Array,gb:Array,places:Array,bend:=BEND)->PackedVector2Array:
	var pts=PackedVector2Array([ga[0],ga[0]+ga[1]*130.])
	pts.append_array(rough)
	pts.append_array([gb[0]+gb[1]*130.,gb[0]])
	# The stairs of the grid go first, then it is drawn finer.
	for turn in 3:
		var out=pts.duplicate()
		for k in range(2,pts.size()-2):out[k]=(pts[k-1]+pts[k]*2.+pts[k+1])*.25
		pts=out
	for turn in 3:
		var out=PackedVector2Array([pts[0]])
		for k in pts.size()-1:out.append_array([pts[k].lerp(pts[k+1],.25),pts[k].lerp(pts[k+1],.75)])
		out.append(pts[-1])
		pts=out
	var even=spaced(pts)
	even[1]=ga[0]+ga[1]*STEP
	even[-2]=gb[0]+gb[1]*STEP
	var close=places.filter(func(one):return passes(even,one))
	for turn in 200:
		var some=false
		# Bends that were cut short may have come too near to a village.
		for one in close:
			for k in range(3,even.size()-3):
				var off=one.radius+95.-even[k].distance_to(one.p)
				if off<=0.:continue
				even[k]+=one.p.direction_to(even[k])*minf(off,4.)
				some=true
		for k in range(2,even.size()-2):if flatten(even,k,bend):some=true
		if not some:break
	# What is still too sharp spreads to its neighbours, and only there is looked again.
	for round_ in 8:
		even=spaced(even)
		var last=even.size()-1
		var todo=range(2,last-1)
		var still=false
		for turn in 1500:
			var next={}
			for k in todo:
				if flatten(even,k,bend):for o in range(maxi(2,k-1),mini(last-2,k+1)+1):next[o]=true
			# At its ends the line has to leave the way the avenue does.
			if lead(even,0,1,2,bend):next[2]=true
			if lead(even,last,last-1,last-2,bend):next[last-2]=true
			if next.is_empty():break
			still=true
			todo=next.keys()
			todo.sort()
		if not still:break
	return spaced(even)

# Bring point c towards the straight line through the fixed points a and b.
static func lead(even:PackedVector2Array,a:int,b:int,c:int,bend:float)->bool:
	var s=even[b]-even[a]
	var t=even[c]-even[b]
	if absf(s.angle_to(t))*bend*2.<s.length()+t.length():return false
	even[c]=even[c].lerp(even[b]+s.normalized()*t.length(),.4)
	return true

# The same line with its points at equal distances.
static func spaced(pts:PackedVector2Array)->PackedVector2Array:
	var length=0.
	for k in pts.size()-1:length+=pts[k].distance_to(pts[k+1])
	var n=maxi(8,ceili(length/STEP))
	var even=PackedVector2Array([pts[0]])
	var run=0.
	for k in pts.size()-1:
		var d=pts[k].distance_to(pts[k+1])
		while even.size()<n and run+d>=length*even.size()/n:even.append(pts[k].lerp(pts[k+1],(length*even.size()/n-run)/d))
		run+=d
	even.append(pts[-1])
	return even

# Flatten point k if the line turns too sharply there.
static func flatten(even:PackedVector2Array,k:int,bend:float)->bool:
	var s=even[k]-even[k-1]
	var t=even[k+1]-even[k]
	if absf(s.angle_to(t))*bend*2.<s.length()+t.length():return false
	even[k]=even[k]*.4+(even[k-1]+even[k+1])*.3
	return true

# The bed: halfway between the lowest line that clears every hill and the highest that needs
# no fill, both no steeper than lorries can take; so it cuts as deep as it heaps up.
# pins: point -> height it has to pass at; wishes: as near to it as the rest allows.
static func heights(pts:PackedVector2Array,ha:float,hb:float,steepest:float,pins:={},wishes:={})->PackedFloat32Array:
	var n=pts.size()-1
	var step=PackedFloat32Array([0.])
	for k in range(1,n+1):step.append(pts[k].distance_to(pts[k-1])*steepest)
	var over=PackedFloat32Array()
	var need=PackedFloat32Array()
	for k in n+1:
		over.append(L.base_height(pts[k]))
		var least=L.clear_height(pts[k])
		if k>0:least=maxf(least,L.clear_height((pts[k]+pts[k-1])*.5))
		if k<n:least=maxf(least,L.clear_height((pts[k]+pts[k+1])*.5))
		need.append(least)
	pins=pins.duplicate()
	pins[0]=ha
	pins[n]=hb
	for k in pins:over[k]=pins[k]
	var under=over.duplicate()
	for k in range(1,n+1):
		over[k]=maxf(over[k],over[k-1]-step[k])
		under[k]=minf(under[k],under[k-1]+step[k])
		need[k]=maxf(need[k],need[k-1]-step[k])
	for k in range(n-1,-1,-1):
		over[k]=maxf(over[k],over[k+1]-step[k+1])
		under[k]=minf(under[k],under[k+1]+step[k+1])
		need[k]=maxf(need[k],need[k+1]-step[k+1])
	var hs=PackedFloat32Array()
	for k in n+1:hs.append((over[k]+under[k])*.5)
	for turn in 4:
		var out=hs.duplicate()
		for k in range(1,n):
			var sum=0.
			for o in range(-3,4):sum+=hs[clampi(k+o,0,n)]
			out[k]=sum/7.
		hs=out
	for k in n+1:hs[k]=maxf(hs[k],need[k])
	# It meets the avenues, and what it crosses, at their height.
	for pin in pins:hold(hs,step,pin,pins[pin])
	if wishes.is_empty():return hs
	var along=PackedFloat32Array([0.])
	for k in range(1,n+1):along.append(along[-1]+step[k])
	for k in wishes:
		if pins.has(k) or absf(hs[k]-wishes[k])<NEAR:continue
		var h:float=wishes[k]+NEAR*signf(hs[k]-wishes[k])
		var lo=need[k]
		var hi=INF
		for pin in pins:
			lo=maxf(lo,pins[pin]-absf(along[k]-along[pin]))
			hi=minf(hi,pins[pin]+absf(along[k]-along[pin]))
		if lo>hi:continue
		pins[k]=clampf(h,lo,hi)
		hold(hs,step,k,pins[k])
	return hs

# How far it may stay from the roads it would like to meet.
const NEAR:=3.

# Bend the heights so that they pass point `pin` at height h, no steeper than allowed.
static func hold(hs:PackedFloat32Array,step:PackedFloat32Array,pin:int,h:float):
	var n=hs.size()-1
	for way_ in [-1,1]:
		var run=0.
		var k=pin
		while k>=0 and k<=n:
			hs[k]=clampf(hs[k],h-run,h+run)
			k+=way_
			if k>=0 and k<=n:run+=step[maxi(k,k-way_)]
			if run>60.:break
