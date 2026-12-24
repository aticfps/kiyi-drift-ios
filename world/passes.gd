extends "res://world/wayside.gd"
# Roads over mountains. Where a straight road between two places would need deep cuts
# (world/land.gd: make_trunks), a way is looked for that climbs along the slopes, with
# hairpins where it has to gain height, and never steeper than a loaded truck can manage.
# Along it: a rail where the ground falls away, boards before and in the sharp bends.
#
# Only the natural land and the motorways may be asked here: railways and junctions are laid
# around the country roads later on.
#
# The search knows the place and the heading, on a grid that lies along the straight line.
# Sixteen headings; a step may turn by three of them at most, so a car can follow.
const WAYS:=[Vector2i(1,0),Vector2i(2,1),Vector2i(1,1),Vector2i(1,2),Vector2i(0,1),Vector2i(-1,2),Vector2i(-1,1),Vector2i(-2,1),
	Vector2i(-1,0),Vector2i(-2,-1),Vector2i(-1,-1),Vector2i(-1,-2),Vector2i(0,-1),Vector2i(1,-2),Vector2i(1,-1),Vector2i(2,-1)]
const GRID:=33.
# Rise per metre: what it looks for, and what it never does.
const EASY:=.085
const LIMIT:=.13
# How far a step of the land may lie above that, and what a metre of it costs.
const SLACK:=11.
const DIG:=34.
# What a turn costs, in metres of road.
const TURN_:=[0.,5.,20.,52.]
# Deepest cut and highest fill of the finished road.
const CUT:=14.
# Steps of the search, and how many times the straight distance it may become.
const TRIES:=5200
const DETOUR:=3.
# Metres of cost that share a place in the queue.
const LUMP:=9.

# The road for one of the places land.gd found too steep; empty if there is no way.
static func lay(o:Dictionary)->Dictionary:
	var way=climb(o)
	if way.is_empty() or not alone(o,way.pts):return {}
	return {"id":o.id,"pts":way.pts,"hs":way.hs,"pass":true}

# The same before the roads beside it and the motorways are asked, which have to be found first.
static var climbs:={}
static func climb(o:Dictionary)->Dictionary:
	L.lock.lock()
	var hit=climbs.get(o.id)
	L.lock.unlock()
	if hit!=null:return hit
	hit=seek(o)
	L.lock.lock()
	if climbs.size()>2000:climbs.clear()
	climbs[o.id]=hit
	L.lock.unlock()
	return hit

static func seek(o:Dictionary)->Dictionary:
	var a:Vector2=o.from
	var b:Vector2=o.to
	var i:int=o.id.x
	var j:int=o.id.y
	var dir=Vector2i(o.id.z&1,o.id.z>>1)
	# Every point belongs to the road whose straight line is closest: so no two roads cross,
	# whichever of them winds.
	var others=[]
	var towns=[]
	for x in range(i-2,i+4):
		for y in range(j-2,j+4):
			var n=L.node(x,y)
			if n.is_empty():continue
			# At its own ends it may come as close as the street does that it leaves from.
			var room:float=n.radius+(16. if n.size<4 else 70.)
			for q in [a,b]:room=minf(room,maxf(0.,n.p.distance_to(q)-4.))
			if n.size>0:towns.append([n.p,room*room])
			for d in [Vector2i(1,0),Vector2i(0,1),Vector2i(1,1)]:
				if x==i and y==j and d==dir or d==Vector2i(1,1) and L.hash2(x,y,50)>.3:continue
				var m=L.node(x+d.x,y+d.y)
				if m.is_empty() or L.hash2(x,y,51+d.x+d.y*2)<.12 and n.size<4 and m.size<4:continue
				if L.polyline_distance(PackedVector2Array([a,b]),(n.p+m.p)*.5)<1500.:
					var near=Geometry2D.get_closest_points_between_segments(a,b,n.p,m.p)
					others.append([n.p,m.p,near[0].distance_to(near[1])])
	others.sort_custom(func(q,w):return q[2]<w[2])
	var own=func(p:Vector2)->bool:
		for t in towns:if p.distance_squared_to(t[0])<t[1]:return false
		for q in L.camps:if p.distance_squared_to(q)<360000.:return false
		var d=p.distance_to(Geometry2D.get_closest_point_to_segment(p,a,b))
		for q in others:
			# Whatever starts twice as far from this road cannot be closer.
			if q[2]>=d*2.:break
			if p.distance_to(Geometry2D.get_closest_point_to_segment(p,q[0],q[1]))<d:return false
		return true
	return find(a,b,o.ha,o.hb,o.out_a,o.out_b,own)

# Where it can get to at most.
static func reach(o:Dictionary)->Rect2:
	var far=maxf(1.,o.from.distance_to(o.to))
	var size=grid(far)
	return Rect2(o.from,Vector2.ZERO).expand(o.to).grow((size.z+PAD+1)*far/size.x+30.)

# Steps along the straight line, and to either side of it.
const PAD:=4
static func grid(far:float)->Vector3i:
	var nx=maxi(6,roundi(far/GRID))
	return Vector3i(nx,0,clampi(roundi(minf(560.,far*.5)/(far/nx)),6,15))

# Straight roads bend a little from their lines, and a motorway must not be crossed twice.
static func alone(o:Dictionary,pts:PackedVector2Array)->bool:
	var box=Rect2(pts[0],Vector2.ZERO)
	for p in pts:box=box.expand(p)
	for x in range(o.id.x-2,o.id.x+3):
		for y in range(o.id.y-2,o.id.y+3):
			if not near_by(x,y,box):continue
			for e in L.straight(x,y)[0]:
				for p in pts:
					if p.distance_to(o.from)<120. or p.distance_to(o.to)<120.:continue
					var k=0
					while k<e.pts.size()-1:
						var d=e.pts[k].distance_to(p)
						if d<44. and Geometry2D.get_closest_point_to_segment(p,e.pts[k],e.pts[k+1]).distance_to(p)<28.:return false
						k+=maxi(1,int((d-44.)/20.))
	for w in Motorway.near(box.grow(60.)):
		var met=0
		for m in pts.size()-1:
			var k=0
			while k<w.pts.size()-1:
				var d=w.pts[k].distance_to(pts[m])
				if d<44.:
					var u=(w.pts[k+1]-w.pts[k]).normalized()
					var v=(pts[m+1]-pts[m]).normalized()
					if Geometry2D.segment_intersects_segment(pts[m],pts[m+1],w.pts[k],w.pts[k+1])!=null:met+=1
					if absf(u.cross(v))<.5:return false
				k+=maxi(1,int((d-44.)/17.))
		if met>1:return false
	return true

# Whether any road of a node may run through an area.
static func near_by(x:int,y:int,box:Rect2)->bool:
	var a=L.node(x,y)
	if a.is_empty():return false
	for d in [Vector2i(1,0),Vector2i(0,1),Vector2i(1,1)]:
		var b=L.node(x+d.x,y+d.y)
		if not b.is_empty() and Rect2(a.p,Vector2.ZERO).expand(b.p).grow(maxf(a.radius,b.radius)+130.).intersects(box):return true
	return false

# {"pts","hs"}, or empty. a, b: its ends with their heights; out_a, out_b: which way the
# streets point there. own: whether a point belongs to this road and not to a neighbour's.
static func find(a:Vector2,b:Vector2,ha:float,hb:float,out_a:Vector2,out_b:Vector2,own:Callable)->Dictionary:
	var far=a.distance_to(b)
	if far<260. or far>2100. or absf(ha-hb)>far*.2:return {}
	var size=grid(far)
	var nx=size.x
	var g=far/nx
	var u=(b-a)/far*g
	var v=u.orthogonal()
	var pad=PAD
	var half=size.z
	var wide=nx+pad*2+1
	var tall=half*2+1
	var heights=PackedFloat32Array()
	heights.resize(wide*tall)
	heights.fill(NAN)
	# The same halfway along the long steps, which are asked for from several headings.
	var between_=PackedFloat32Array()
	between_.resize(wide*tall*4)
	between_.fill(NAN)
	var lengths=PackedFloat32Array()
	for w in WAYS:lengths.append(Vector2(w).length()*g)
	var ground=func(x:int,y:int)->float:
		var i=x+pad+(y+half)*wide
		var h=heights[i]
		if is_nan(h):
			var p=a+u*x+v*y
			h=INF
			if (x==0 or x==nx) and y==0:h=ha if x==0 else hb
			elif own.call(p) and L.wet(p)>16.:h=L.base_height(p)
			heights[i]=h
		return h
	var heading=func(way:Vector2)->int:
		var best=0
		for k in 16:if way.dot((u*WAYS[k].x+v*WAYS[k].y).normalized())>way.dot((u*WAYS[best].x+v*WAYS[best].y).normalized()):best=k
		return best
	var last=heading.call(-out_b) if out_b!=Vector2.ZERO else -1
	var cost=PackedFloat32Array()
	cost.resize(wide*tall*16)
	cost.fill(INF)
	var before=PackedInt32Array()
	before.resize(wide*tall*16)
	before.fill(-1)
	var queue=[]
	queue.resize(int(far*DETOUR/LUMP)+2)
	var home=pad+half*wide
	var goal=home+nx
	var first=heading.call(out_a) if out_a!=Vector2.ZERO else -1
	for k in 16:
		if first>=0 and k!=first:continue
		cost[home*16+k]=0.
		if queue[int(far/LUMP)]==null:queue[int(far/LUMP)]=PackedInt32Array()
		queue[int(far/LUMP)].append(home*16+k)
	var tries=0
	var end=-1
	var at=int(far/LUMP)
	while at<queue.size() and end<0 and tries<TRIES:
		if queue[at]==null or queue[at].is_empty():
			at+=1
			continue
		var s:int=queue[at][-1]
		queue[at].remove_at(queue[at].size()-1)
		var cell=s/16
		var d=s%16
		var x=cell%wide-pad
		var y=cell/wide-half
		var so_far=cost[s]
		# A better way to it was found after it had been put here.
		if int((so_far+Vector2(nx-x,y).length()*g)/LUMP)<at-1:continue
		if cell==goal and (last<0 or mini(posmod(d-last,16),posmod(last-d,16))<=2):
			end=s
			break
		tries+=1
		var h:float=ground.call(x,y)
		for t in range(-3,4):
			var k=posmod(d+t,16)
			var w:Vector2i=WAYS[k]
			var x2=x+w.x
			var y2=y+w.y
			if x2<-pad or x2>nx+pad or absi(y2)>half:continue
			var h2:float=ground.call(x2,y2)
			if h2==INF:continue
			var climb=absf(h2-h)
			# A step of the land can be cut into or filled up, for a price.
			var more=maxf(0.,climb-LIMIT*lengths[k])
			if more>SLACK:continue
			var over=maxf(0.,climb/lengths[k]-EASY)
			var c=so_far+lengths[k]*(1.+minf(over,.06)*9.)+more*DIG+TURN_[absi(t)]
			var n=((y2+half)*wide+x2+pad)*16+k
			if c>=cost[n]-.01:continue
			# Long steps look at the ground between.
			if absi(w.x)+absi(w.y)>2:
				var i=x+x2+pad*2+(y+y2+half*2)*wide*2
				var mid=between_[i]
				if is_nan(mid):
					mid=L.base_height(a+u*(x+w.x*.5)+v*(y+w.y*.5))
					between_[i]=mid
				if absf(mid-(h+h2)*.5)>6.5:continue
			cost[n]=c
			before[n]=s
			var q=int((c+Vector2(nx-x2,y2).length()*g)/LUMP)
			if q>=queue.size():continue
			if queue[q]==null:queue[q]=PackedInt32Array()
			queue[q].append(n)
			at=mini(at,q)
	if end<0:return {}
	var rough=PackedVector2Array()
	while end>=0:
		var cell=end/16
		rough.append(a+u*(cell%wide-pad)+v*(cell/wide-half))
		end=before[end]
	rough.reverse()
	rough[0]=a
	rough[-1]=b
	return draw_(rough,ha,hb,out_a,out_b)

# The way with even bends, points sixteen metres apart and an even climb; empty when that
# cannot be had.
static func draw_(rough:PackedVector2Array,ha:float,hb:float,out_a:Vector2,out_b:Vector2)->Dictionary:
	var length=0.
	for k in rough.size()-1:length+=rough[k].distance_to(rough[k+1])
	var n=maxi(6,ceili(length/14.))
	var pts=PackedVector2Array()
	pts.resize(n+1)
	var run=0.
	var i=1
	pts[0]=rough[0]
	pts[n]=rough[-1]
	for k in rough.size()-1:
		var d=rough[k].distance_to(rough[k+1])
		while i<n and run+d>=length*i/n:
			pts[i]=rough[k].lerp(rough[k+1],(length*i/n-run)/d)
			i+=1
		run+=d
	for turn in 5:
		var was=pts.duplicate()
		for k in range(1,n):pts[k]=was[k]*.5+(was[k-1]+was[k+1])*.25
	L.loosen(pts,out_a,out_b)
	var ground=PackedFloat32Array()
	for q in pts:
		if L.wet(q)<11.:return {}
		ground.append(L.base_height(q))
	var hs=ground.duplicate()
	hs[0]=ha
	hs[n]=hb
	for turn in 6:
		var was=hs.duplicate()
		for k in range(1,n):hs[k]=was[k]*.4+(was[k-1]+was[k+1])*.2+(was[maxi(0,k-2)]+was[mini(n,k+2)])*.1
	for turn in 2:
		for k in range(1,n+1):hs[k]=clampf(hs[k],hs[k-1]-STEEP*pts[k].distance_to(pts[k-1]),hs[k-1]+STEEP*pts[k].distance_to(pts[k-1]))
		hs[n]=hb
		for k in range(n-1,-1,-1):hs[k]=clampf(hs[k],hs[k+1]-STEEP*pts[k].distance_to(pts[k+1]),hs[k+1]+STEEP*pts[k].distance_to(pts[k+1]))
		hs[0]=ha
	for k in n+1:
		if absf(hs[k]-ground[k])>CUT:return {}
		if k<n and absf(hs[k+1]-hs[k])>(STEEP+.03)*pts[k].distance_to(pts[k+1]):return {}
	# Two legs of a hairpin need room for the slope between them.
	for k in range(0,n+1,2):
		var m=k+7
		while m<=n:
			var d=pts[k].distance_to(pts[m])
			if d<30.+minf(18.,absf(hs[k]-hs[m])*1.6):return {}
			m+=maxi(1,int((d-48.)/16.))
	return {"pts":pts,"hs":hs}
const STEEP:=.15

# --- Beside it ----------------------------------------------------------------------------

const RED_:=Color("b23327")
# Rails where it falls away beside a country road, and boards in the sharp bends.
static func along(chunk):
	var b=chunk.shadow
	var old=b.tag
	b.tag=Vector2(5.,.6)
	for s in chunk.road_segments():
		if not L.plain(int(s[11])) or s[12]>1. or int(s[6])==L.SAND:continue
		var a=Vector2(s[0],s[1])
		var c=Vector2(s[2],s[3])
		var long=a.distance_to(c)
		if long<.5:continue
		var id=Vector3i(int(s[9]),int(s[10]),int(s[11]))
		var dir=(c-a)/long
		var side=right(dir)
		var t=ceilf(s[7]/4.)*4.
		while t<s[7]+long:
			var n=roundi(t/4.)
			var p=a+dir*(t-s[7])
			t+=4.
			if not chunk.inside(p) or L.on_bridge(p) or chunk.on_forecourt(p):continue
			var h=L.y(p)
			for f in [-1.,1.]:
				# Enough to roll down, and too steep to stop.
				var drop:float=h-L.y(p+side*f*15.)
				if drop<3.4 or L.hash2(n/6,int(f)+id.x*5+id.y*3+id.z,957)<.2:continue
				var q=p+side*f*5.05
				if absf(L.road_at(q)[0])<4.6 or Flyover.on_ramp(q,L.y(q),.5):continue
				b.chill=chunk.near(p)[2]
				piece(b,[p,dir],[p+dir*4.,dir],f*5.05,n,false)
	bends(chunk)
	b.tag=old

# Boards with arrows on the outside of a hairpin.
static func bends(chunk):
	var seen={}
	for s in chunk.road_segments():
		var id=Vector3i(int(s[9]),int(s[10]),int(s[11]))
		if not L.plain(id.z) or seen.has(id) or int(s[6])==L.DIRT:continue
		seen[id]=true
		var e=L.road_of(id)
		if e.is_empty():continue
		var pts:PackedVector2Array=e.pts
		for k in range(1,pts.size()-1):
			if not chunk.inside(pts[k]):continue
			var u=pts[k]-pts[k-1]
			var v=pts[k+1]-pts[k]
			var turn=u.angle_to(v)
			if absf(turn)<.3 or (k%2==1 and absf(turn)<.42) or L.hash2(k,id.x*3+id.y+id.z,958)<.22:continue
			var out=(u+v).normalized()
			out=right(out)*(-signf(turn))
			var q=pts[k]+out*6.1
			if absf(L.road_at(q)[0])<5. or L.dist(q)<3. or not chunk.clear(q,5.):continue
			var o=new(chunk,q,(u+v).angle())
			o.b.tag=Vector2(5.,.5)
			var from=o.b.verts.size()
			for x in [-.5,.5]:o.box(x,.62,0.,.08,1.24,.08,STEEL*.8)
			o.box(0.,1.18,0.,1.5,.62,.05,Color("d9d8d1"))
			# Both ways the arrows point round the bend, on the side towards the road.
			var way=signf(turn)
			var z=-.04*signf(out.dot(right((u+v).normalized())))
			for j in 3:
				var x=(j-1)*.46
				for m in 2:
					var y=1.18+(.12 if m else -.12)
					o.b.box(Vector3(x,y,z),Vector3(.1,.3,.02),RED_,Basis(Vector3.BACK,(.7 if m else -.7)))
			o.b.place(from,Vector3.ZERO,Basis(Vector3.RIGHT,(L.hash2(k,id.x,959)-.5)*.2),Vector3.ZERO)
			o.loose(from,"post",0,0,[[0.,-.5,.12],[0.,.5,.12]],1.5)
			o.finish()
