extends RefCounted
# What the roads between places are for, and so what they are made of. A country plans its
# roads from the top: towns and cities are joined by main roads, every village has its road to
# them, hamlets are reached over whatever was cheap, and the rest are tracks to fields and woods.
#
# Only what is quick to know about the land may be asked here (places, no road lines): the
# network is known for miles around before the first road of it is laid.
const L=preload("res://world/land.gd")
const TRACK:=0
const GRAVEL:=1
const COUNTRY:=2
const MAIN:=3
# How many grid cells away a town looks for the next one, a village for its town, a hamlet for
# its village; and how far around both ends a way may lead.
const FAR:=5
const MIDDLE:=4
const NEAR:=2
const SLACK:=1
const STEPS:=[Vector2i(1,0),Vector2i(0,1),Vector2i(1,1)]

static var lock:=Mutex.new()
static var costs:={}
static var routes:={}
static var known:={}
static var worths:={}

# What the way between two neighbouring places costs, INF where there is none. The same rules
# as in land.gd make_straight, without looking for the line itself. sure: with what has been
# found out about the lines since.
static func cost(i:int,j:int,k:int,sure:=false)->float:
	var key=Vector3i(i,j,k)
	lock.lock()
	var hit=worths.get(key) if sure else null
	if hit==null:hit=costs.get(key)
	lock.unlock()
	if hit!=null:return hit
	hit=weigh(i,j,STEPS[k])
	lock.lock()
	if costs.size()>40000:costs.clear()
	costs[key]=hit
	lock.unlock()
	return hit

static func weigh(i:int,j:int,d:Vector2i)->float:
	if d==Vector2i.ONE and L.hash2(i,j,50)>.3:return INF
	var a=L.place(i,j)
	var b=L.place(i+d.x,j+d.y)
	if a.is_empty() or b.is_empty():return INF
	if L.hash2(i,j,51+d.x+d.y*2)<.12 and a.size<4 and b.size<4:return INF
	var city=L.city_of(i,j)
	if not city.is_empty() and a.size<4 and b.size<4 and Geometry2D.get_closest_point_to_segment(city.p,a.p,b.p).distance_to(city.p)<city.radius+90.:return INF
	if L.camps.any(func(c):return Geometry2D.get_closest_point_to_segment(c,a.p,b.p).distance_to(c)<590.):return INF
	return a.p.distance_to(b.p)*(STEEP if cut(a,b)>13. else 1.)*(.9 if b.size>0 and a.size>0 else 1.)

# The deepest cut a straight road would need, as land.gd make_straight finds it out later on,
# to a metre or three.
const STEEP:=20.
static func cut(a:Dictionary,b:Dictionary)->float:
	var n=maxi(4,ceili(a.p.distance_to(b.p)/32.))
	var ground=PackedFloat32Array()
	for k in n+1:
		var f=L.natural(a.p.lerp(b.p,k/float(n)))
		# Over water it runs on a bridge.
		ground.append(maxf(f[0],1.+L.BRIDGE_DECK) if f[1]<6. else f[0])
	ground[0]=a.h
	ground[n]=b.h
	var hs=ground
	for turn in 2:
		var was=hs.duplicate()
		hs=was.duplicate()
		for k in range(1,n):hs[k]=(was[k-1]+was[k]+was[k+1]+(was[maxi(0,k-2)]+was[mini(n,k+2)])*.6)/4.2
	var most=0.
	for k in n+1:most=maxf(most,absf(hs[k]-ground[k]))
	return most

# The roads a place needs: id of the road -> what it has to be at least.
static func needs(c:Vector2i)->Dictionary:
	lock.lock()
	var hit=routes.get(c)
	lock.unlock()
	if hit!=null:return hit
	hit=plan(c)
	lock.lock()
	if routes.size()>6000:routes.clear()
	routes[c]=hit
	lock.unlock()
	return hit

static func plan(c:Vector2i)->Dictionary:
	var a=L.place(c.x,c.y)
	if a.is_empty() or a.size==0:return {}
	# [cell, rank]
	var goals={}
	if a.size>=3:
		var around=[]
		for x in range(-FAR,FAR+1):
			for y in range(-FAR,FAR+1):
				var b=L.place(c.x+x,c.y+y)
				if (x!=0 or y!=0) and not b.is_empty() and b.size>=3:around.append(b)
		for b in around:
			# Each pair once.
			if b.cell.x<c.x or b.cell.x==c.x and b.cell.y<c.y:continue
			var d=a.p.distance_to(b.p)
			if around.all(func(o):return o==b or maxf(o.p.distance_to(a.p),o.p.distance_to(b.p))>=d):goals[b.cell]=MAIN
	else:
		var towns=[]
		var reach=MIDDLE if a.size==2 else NEAR
		for x in range(-reach,reach+1):
			for y in range(-reach,reach+1):
				var b=L.place(c.x+x,c.y+y)
				if (x!=0 or y!=0) and not b.is_empty() and b.size>=2:towns.append([b.p.distance_to(a.p),b.size,b.cell])
		towns.sort_custom(func(q,w):return q[0]<w[0])
		if a.size==2:
			for q in towns:
				if q[1]>=3:
					goals[q[2]]=COUNTRY
					break
			if not towns.is_empty():goals[towns[0][2]]=COUNTRY
		elif not towns.is_empty():goals[towns[0][2]]=COUNTRY if L.hash2(c.x,c.y,57)<.6 else GRAVEL
	# Gravel goes wherever it looked cheap. It must not matter what is known by now: the roads of
	# a country are the same from whichever side he comes.
	if goals.values().all(func(q):return q==GRAVEL):return walk(c,goals,false)
	# Ways that turn out to lead nowhere are given up, and the next best is looked for.
	for turn in 200:
		var out=walk(c,goals,true)
		var sure=true
		for id in out:
			if not trusted(id):sure=false
		if sure:return out
	return {}

# Whether a road of the plan can be laid. What needs a climb is tried last.
static var laid:={}
static func trusted(id:Vector3i)->bool:
	lock.lock()
	var hit=laid.get(id,0)
	lock.unlock()
	if hit==2:return true
	var had=L.straight(id.x,id.y)
	var worth=INF
	if had[0].any(func(e):return e.id==id):hit=2
	else:
		for o in had[1]:
			if o.id!=id:continue
			if hit==0:
				hit=1
				worth=STEEP*o.from.distance_to(o.to)
				if cost(id.x,id.y,id.z-1)>=worth*.8:hit=2 if not L.passes().climb(o).is_empty() else 3
			elif not L.passes().climb(o).is_empty():hit=2
			else:hit=3
		if hit!=1:worth=INF
	lock.lock()
	laid[id]=hit
	if hit!=2:worths[id-Vector3i(0,0,1)]=worth
	lock.unlock()
	return hit==2

# The cheapest way to each of the goals.
static func walk(from:Vector2i,goals:Dictionary,sure:bool)->Dictionary:
	if goals.is_empty():return {}
	var room=Rect2i(from,Vector2i.ONE)
	for g in goals:room=room.expand(g)
	room=room.grow(SLACK)
	var dist={from:0.}
	var back={}
	var open=[[0.,from]]
	var done={}
	var left=goals.size()
	while left>0 and not open.is_empty():
		var at=0
		for k in range(1,open.size()):if open[k][0]<open[at][0]:at=k
		var top=open[at]
		open[at]=open[-1]
		open.pop_back()
		var c:Vector2i=top[1]
		if done.has(c):continue
		done[c]=true
		if goals.has(c):left-=1
		for k in 3:
			for s in 2:
				var n:Vector2i=c+STEPS[k] if s==0 else c-STEPS[k]
				if done.has(n) or not room.has_point(n):continue
				var low=c if s==0 else n
				var w=top[0]+cost(low.x,low.y,k,sure)
				if w<dist.get(n,INF):
					dist[n]=w
					back[n]=[c,Vector3i(low.x,low.y,k+1)]
					open.append([w,n])
	var out={}
	for g in goals:
		var c:Vector2i=g
		if dist.get(g,INF)==INF:continue
		while back.has(c):
			var id=back[c][1]
			out[id]=maxi(out.get(id,0),goals[g])
			c=back[c][0]
	return out

# The places that may have a say about the roads of a cell, or of those around it.
static func askers(m:Vector2i,around:int)->Array:
	var out=[]
	var r=FAR+SLACK+1+around
	for x in range(-r,r+1):
		for y in range(-r,r+1):
			var a=L.place(m.x+x,m.y+y)
			if a.is_empty() or a.size==0 or a.size<3 and maxi(absi(x),absi(y))>[0,NEAR,MIDDLE][a.size]+SLACK+1+around:continue
			out.append(a.cell)
	return out

# Somebody who arrives in an unknown country waits for its plan: then every core works at it.
# Only from the main thread; what drives on is scouted long before (world.gd, look_ahead).
static func survey(m:Vector2i):
	if OS.get_thread_caller_id()!=OS.get_main_thread_id():return
	lock.lock()
	var new_=not routes.has(m) and not surveyed.has(m)
	surveyed[m]=true
	lock.unlock()
	if not new_:return
	var all=askers(m,2)
	lock.lock()
	all=all.filter(func(c):return not routes.has(c))
	lock.unlock()
	if all.size()<12:return
	L.fetch()
	# One place of each size first, alone. The engine notes down how to do a sum the first time a
	# line is run, and two cores doing that in the same instant crash (deney/yaris_kaniti.gd).
	if untried:
		untried=false
		for size in [3,2,1]:
			for c in all:
				if L.place(c.x,c.y).size!=size:continue
				needs(c)
				break
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(func(k):needs(all[k]),all.size(),-1,true,"roads"))
static var surveyed:={}
static var untried:=true

# What a road between places is, by its number.
static func of(id:Vector3i)->int:
	lock.lock()
	var hit=known.get(id)
	lock.unlock()
	if hit!=null:return hit
	hit=TRACK
	survey(Vector2i(id.x,id.y))
	for c in askers(Vector2i(id.x,id.y),0):hit=maxi(hit,needs(c).get(id,0))
	# Between two places somebody lived in, stones at least.
	if hit==TRACK:
		var a=L.place(id.x,id.y)
		var b=L.place(id.x+(id.z&1),id.y+(id.z>>1))
		if not a.is_empty() and not b.is_empty() and a.size>0 and b.size>0:hit=GRAVEL
	lock.lock()
	if known.size()>8000:known.clear()
	known[id]=hit
	lock.unlock()
	return hit

static func forget():
	lock.lock()
	costs.clear()
	routes.clear()
	known.clear()
	surveyed.clear()
	laid.clear()
	worths.clear()
	lock.unlock()
