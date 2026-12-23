extends RefCounted
# What stands alone in the country or beside a city: airfields, army camps, shelters under
# the ground, harbours, jetties, windmills, water towers and reservoirs. Where they are
# follows from the seed. Their ground is levelled after everything else, so this may ask only
# for the land and the roads as they were before: L.natural, L.base_height, L.road_at.
const L=preload("res://world/land.gd")
const Plan=preload("res://world/cityplan.gd")
const Safe=preload("res://world/safe.gd")
# Side of the squares in which mills and shelters are looked for, and of those in which the
# level ground is kept at hand, metres.
const WIDE:=1200.
const TILE:=256.
# How far from the middle of a city something of its own can stand, metres.
const REACH:=4100.
static var lock:=Mutex.new()
# Held while the surroundings of a city are worked out, so that nobody does it twice.
static var city_lock:=Mutex.new()
static var cities:={}
static var towns:={}
static var squares:={}
static var tiles:={}

# --- Asking -------------------------------------------------------------------------------

# Everything whose ground touches this rectangle.
static func near(r:Rect2)->Array:
	var out=[]
	var a=r.position
	var b=r.end
	var span=L.CELL*L.CITY_GRID
	for x in range(floori((a.x-REACH)/span),floori((b.x+REACH)/span)+1):
		for y in range(floori((a.y-REACH)/span),floori((b.y+REACH)/span)+1):
			if not in_reach(Vector2i(x,y),r):continue
			for s in of_city(Vector2i(x,y)):if s.box.intersects(r):out.append(s)
	for x in range(floori((a.x-400.)/L.CELL),floori((b.x+400.)/L.CELL)+1):
		for y in range(floori((a.y-400.)/L.CELL),floori((b.y+400.)/L.CELL)+1):
			for s in of_town(Vector2i(x,y)):if s.box.intersects(r):out.append(s)
	for x in range(floori((a.x-40.)/WIDE),floori((b.x+40.)/WIDE)+1):
		for y in range(floori((a.y-40.)/WIDE),floori((b.y+40.)/WIDE)+1):
			for s in of_square(Vector2i(x,y)):if s.box.intersects(r):out.append(s)
	# Where people hold out: none reaches out of its square.
	for x in range(floori(a.x/Safe.WIDE),floori(b.x/Safe.WIDE)+1):
		for y in range(floori(a.y/Safe.WIDE),floori(b.y/Safe.WIDE)+1):
			for s in Safe.of(Vector2i(x,y)):if s.box.intersects(r):out.append(s)
	return out

static func kept(where:Dictionary,k:Vector2i,make:Callable)->Array:
	lock.lock()
	var had=where.get(k)
	lock.unlock()
	if had!=null:return had
	var out=make.call(k)
	lock.lock()
	if where.size()>3000:where.clear()
	where[k]=out
	lock.unlock()
	return out

static func of_city(m:Vector2i)->Array:
	lock.lock()
	var had=cities.get(m)
	lock.unlock()
	if had!=null:return had
	city_lock.lock()
	had=kept(cities,m,find_city)
	city_lock.unlock()
	return had

static func in_reach(m:Vector2i,r:Rect2)->bool:
	var town=L.city_of(m.x*L.CITY_GRID,m.y*L.CITY_GRID)
	return not town.is_empty() and town.p.distance_to(town.p.clamp(r.position,r.end))<REACH

# The cities he may soon come near whose surroundings nobody has looked at yet: this takes a
# second or more, so it is done long before, on a worker.
static func due(p:Vector2)->Array:
	var out=[]
	var span=L.CELL*L.CITY_GRID
	var c=Vector2i((p/span).floor())
	for x in range(-1,2):
		for y in range(-1,2):
			var m=c+Vector2i(x,y)
			lock.lock()
			var had=cities.has(m)
			lock.unlock()
			if not had and in_reach(m,Rect2(p,Vector2.ZERO).grow(1500.)):out.append(m)
	return out
static func of_town(c:Vector2i)->Array:return kept(towns,c,find_town)
static func of_square(c:Vector2i)->Array:return kept(squares,c,find_square)

# {"pads","paved","quays","cover"} around a point, or an empty one.
static func about(p:Vector2)->Dictionary:
	var k=Vector2i((p/TILE).floor())
	lock.lock()
	var had=tiles.get(k)
	lock.unlock()
	if had!=null:return had
	var out={}
	for s in near(Rect2(Vector2(k)*TILE,Vector2.ONE*TILE).grow(14.)):
		if out.is_empty():out={"pads":[],"paved":[],"quays":[],"cover":[]}
		for what in ["pads","paved","quays"]:out[what].append_array(s[what])
		out.cover.append(s)
	lock.lock()
	if tiles.size()>4000:tiles.clear()
	tiles[k]=out
	lock.unlock()
	return out

# How far outside a rectangle [cx, cz, cos, sin, half x, half z] a point is; negative inside.
static func outside(r:PackedFloat32Array,p:Vector2)->float:
	var x=p.x-r[0]
	var y=p.y-r[1]
	var a=absf(x*r[2]+y*r[3])-r[4]
	var b=absf(y*r[2]-x*r[3])-r[5]
	if a<=0. or b<=0.:return maxf(a,b)
	return sqrt(a*a+b*b)

static func rect(s:Dictionary,x:float,z:float,hx:float,hz:float,more:=[])->PackedFloat32Array:
	var c=s.p+Vector2(x,z).rotated(s.yaw)
	return PackedFloat32Array([c.x,c.y,cos(s.yaw),sin(s.yaw),hx,hz]+more)

# The height of the ground once it has been levelled. road: how far the nearest one is.
# mesh: for the land itself, which knows nothing of a jetty on its piles.
static func height(p:Vector2,h:float,road:float,mesh:=false)->float:
	var o=about(p)
	if o.is_empty():return h
	for r in o.pads:
		var d=outside(r,p)+(rough(p) if r[9]==3. else 0.)
		if d>=r[6] or mesh and r[9]==2.:continue
		var to=r[7]
		if r[8]!=r[7]:
			var z=(p.y-r[1])*r[2]-(p.x-r[0])*r[3]
			to=lerpf(r[7],r[8],clampf(z/r[5]*.5+.5,0.,1.))
		h=lerpf(h,to,(1.-smoothstep(0.,r[6],d))*(smoothstep(5.,13.,road) if r[9]==0. else 1.))
	return h

# Distance to the water where someone built out into it.
static func shore(p:Vector2,d:float,mesh:=false)->float:
	if d>40.:return d
	var o=about(p)
	if o.is_empty():return d
	for r in o.quays:
		if mesh and r[6]==2.:continue
		var e=-outside(r,p)
		if r[6]==3.:
			# An island: its beach goes on under the water.
			d=maxf(d,minf(e-rough(p),30.))
			continue
		if e>0.:d=maxf(d,minf(e+.9,14.) if r[6]!=2. else 1.)
	return d

# How far the edge of an island wanders from a straight line.
static func rough(p:Vector2)->float:
	return 1.7*sin(p.x*.29+1.1*sin(p.y*.13))+1.5*sin(p.y*.33+2.)+.7*sin((p.x+p.y)*.71)

static func paved(p:Vector2)->bool:
	var o=about(p)
	if o.is_empty():return false
	for r in o.paved:
		if outside(r,p)<0.:return true
	return false

# The place that takes up this ground, or an empty one.
static func at(p:Vector2)->Dictionary:
	var o=about(p)
	if o.is_empty():return o
	for s in o.cover:
		if outside(s.cover,p)<0.:return s
	return {}

# 1 on the ground of such a place: nothing is grown there.
static func cover(p:Vector2)->float:
	var o=about(p)
	if o.is_empty():return 0.
	var k=0.
	for s in o.cover:k=maxf(k,1.-smoothstep(0.,12.,outside(s.cover,p)))
	return k

# How many of the dead there are about, on top of what the country has.
const DEAD:={"airport":.55,"base":1.5,"port":.8,"depot":.25,"bunker":.35,"vault":.7}
static func crowd(p:Vector2)->float:
	var s=at(p)
	if s.is_empty():return 0.
	# The dead are kept out of where people live, and have the run of where they did.
	if s.has("alive"):return -9. if s.alive else {"haven":1.1,"post":.7,"lookout":.3,"isle":.6}[s.kind]
	return DEAD.get(s.kind,0.)

# Somebody's home, as opposed to a ruin.
static func held(p:Vector2)->bool:
	var s=at(p)
	return not s.is_empty() and s.get("alive",false)

# What a map or a sign calls it.
static func called(s:Dictionary)->String:
	return s.name.substr(0,1)+lower(s.name.substr(1)) if s.kind in ["haven","isle"] else WORD[s.kind]

static func lower(t:String)->String:
	return t.replace("I","ı").replace("İ","i").to_lower()

const WORD:={"airport":"Havaalanı","base":"Askerî üs","port":"Liman","depot":"Su deposu","pier":"İskele","mill":"Yel değirmenleri","tower":"Su kulesi","bunker":"Sığınak","vault":"Yeraltı üssü","haven":"Yerleşim","post":"Kontrol noktası","lookout":"Gözetleme kulesi","isle":"Ada yerleşimi"}

# How far below the ground the lower floor of an underground base lies.
const DEEP:=4.5

# --- Finding ------------------------------------------------------------------------------

static func make(kind:String,p:Vector2,yaw:float,half:Vector2,h:float,k:int)->Dictionary:
	var s={"kind":kind,"p":p,"yaw":yaw,"half":half,"h":h,"seed":hash(Vector4i(roundi(p.x),roundi(p.y),k,L.SEED)),"pads":[],"paved":[],"quays":[],"lane":[]}
	s.cover=rect(s,0.,0.,half.x,half.y)
	var r=(half+Vector2(13.,13.)).length()
	s.box=Rect2(p-Vector2(r,r),Vector2(r,r)*2.)
	return s

# Gentle dry ground, clear of every road, railway, village and city. Its mean height, or NAN.
static func room_for(c:Vector2,yaw:float,half:Vector2,road:float,spread:float,room:=170.,wood:=2.)->float:
	for x in range(-1,2):
		for y in range(-1,2):
			var n=L.node(floori(c.x/L.CELL)+x,floori(c.y/L.CELL)+y)
			if n.is_empty() or n.size==0:continue
			var q=(n.p-c).rotated(-yaw).abs()-half
			if q.max(Vector2.ZERO).length()<n.radius+(room if n.size<4 else 210.):return NAN
	for q in L.camps:if q.distance_to(c)<half.length()+230.:return NAN
	if c.length()<half.length()+260.:return NAN
	var nx=maxi(2,ceili(half.x*2./42.))
	var nz=maxi(2,ceili(half.y*2./42.))
	var least=INF
	var most=-INF
	var sum=0.
	var spots=[]
	for i in nx+1:
		for j in nz+1:
			var p=c+Vector2(lerpf(-half.x,half.x,float(i)/nx),lerpf(-half.y,half.y,float(j)/nz)).rotated(yaw)
			var f=L.natural(p)
			if f[1]<32. or f[2]>.35 or f[3]>.2 or f[4]>wood:return NAN
			least=minf(least,f[0])
			most=maxf(most,f[0])
			if most-least>spread:return NAN
			sum+=f[0]
			spots.append(p)
	for p in spots:
		var r=L.road_at(p)
		if absf(r[0])<road or r[8]<road+50.:return NAN
	# Between the points as well, where the place is wide and roads could slip through.
	if half.x>50.:
		for i in nx*3:
			for z in [-half.y,-half.y*.33,half.y*.33,half.y]:
				if absf(L.road_at(c+Vector2(lerpf(-half.x,half.x,(i+.5)/(nx*3.)),z).rotated(yaw))[0])<road*.75:return NAN
	return sum/spots.size()

# A straight way from a gate to the nearest ordinary road, no longer than `far`: its two ends.
static func way_out(from:Vector2,out:float,far:float)->Array:
	var best=[]
	var least=far
	for k in 9:
		var dir=Vector2.from_angle(out+(k-4)*.24)
		var t=0.
		while t<least:
			var q=from+dir*t
			var r=L.road_at(q)
			if absf(r[0])<4.4:
				# Not onto a motorway or a railway, and not straight up a bank.
				if r[7]==0. and absf(Vector2(r[4],r[5]).dot(dir))<.8:
					least=t
					best=[from,q]
				break
			if L.shore_distance(q)<14.:break
			t+=clampf(absf(r[0])*.6,2.,14.)
	return best

static func find_city(m:Vector2i)->Array:
	var town=L.city_of(m.x*L.CITY_GRID,m.y*L.CITY_GRID)
	if town.is_empty():return []
	var out=[]
	var h=func(k:int)->float:return Plan.h(town,m.x,m.y,k)
	# A harbour or at least a jetty where the sea comes close.
	if town.style=="coast" or L.sea_distance(town.p)<900.:
		var s=harbour(town,Plan.metro(town) or h.call(60)<.35)
		if not s.is_empty():out.append(s)
	if Plan.metro(town):
		# The runway is as long as the country allows.
		for long in [338.,263.,195.]:
			var s=beside(town,"airport",Vector2(long,112.),20.,[1660.,1900.,2150.,2450.,2800.,3200.,3600.],30.,620.,h.call(61))
			if s.is_empty():continue
			out.append(s)
			break
	if h.call(62)<.7:
		var s=beside(town,"base",Vector2(84.,64.),11.,[1900.,2400.,2900.,3400.,1600.],24.,240.,h.call(63),out)
		if not s.is_empty():out.append(s)
	if h.call(64)<.8:
		var s=beside(town,"depot",Vector2(27.,21.),4.5,[1330.,1450.,1600.,1800.],16.,120.,h.call(65),out)
		if not s.is_empty():out.append(s)
	return out

# Near a city, with a road close to its gate.
static func beside(town:Dictionary,kind:String,half:Vector2,spread:float,rings:Array,road:float,far:float,turn:float,others:=[])->Dictionary:
	var best=[]
	var least=INF
	for r in rings:
		for k in 40:
			var c=town.p+Vector2.from_angle((turn+k/40.)*TAU)*r
			if others.any(func(o):return o.p.distance_to(c)<o.half.length()+half.length()+60.):continue
			for t in 4:
				var yaw=(turn*3.+t)*PI*.25
				var h=room_for(c,yaw,half,road,spread)
				if is_nan(h):continue
				for flip in 2:
					var y=yaw+flip*PI
					var lane=way_out(c+Vector2(0.,half.y).rotated(y),y+PI*.5,minf(far,least))
					if lane.is_empty():continue
					var long=lane[0].distance_to(lane[1])
					if long<least:
						least=long
						best=[c,y,h,lane]
			if least<far*.4:break
		if not best.is_empty():break
	if best.is_empty():return {}
	var s=make(kind,best[0],best[1],half,best[2],int(turn*1e6))
	s.lane=best[3]
	s.town=town
	match kind:
		"airport":
			s.pads.append(rect(s,0.,0.,half.x-4.,half.y-4.,[46.,s.h,s.h,0.]))
			# Runway, taxiway, their links, the apron and the place before the terminal.
			for q in [[0.,-82.,half.x-8.,17.],[0.,-36.,half.x-38.,8.],[53.-half.x,-58.,8.,24.],[half.x-53.,-58.,8.,24.],[0.,-58.,8.,24.],[-40.,4.,150.,33.],[10.,84.,64.,18.]]:s.paved.append(rect(s,q[0],q[1],q[2],q[3]))
		"base":
			s.pads.append(rect(s,0.,0.,half.x-3.,half.y-3.,[24.,s.h,s.h,0.]))
			for q in [[0.,34.,5.,30.],[0.,4.,74.,5.],[-52.,-26.,22.,22.],[50.,-28.,16.,16.]]:s.paved.append(rect(s,q[0],q[1],q[2],q[3]))
		"depot":s.pads.append(rect(s,0.,0.,half.x-2.,half.y-2.,[12.,s.h,s.h,0.]))
	return s

# On the open sea beside a city. big: a harbour with quays, otherwise a wooden jetty.
static func harbour(town:Dictionary,big:bool)->Dictionary:
	var spot=L.hash2(town.cell.x,town.cell.y,3301)
	var half=Vector2(92.,34.) if big else Vector2(3.,26.)
	for k in 90:
		var a=(spot+k/90.)*TAU
		var dir=Vector2.from_angle(a)
		# First crossing of the coast on this line.
		var r=140.
		while r<2300. and L.sea_distance(town.p+dir*r)>0.:r+=24.
		if r>=2300.:continue
		var lo=r-24.
		var hi=r
		for n in 6:
			var mid=(lo+hi)*.5
			if L.sea_distance(town.p+dir*mid)>0.:lo=mid
			else:hi=mid
		var c=town.p+dir*lo
		var s=quay(c,half,big)
		if not s.is_empty():
			s.town=town
			return s
	return {}

# A quay or a jetty at this point of the coast; the sea lies towards local -z.
static func quay(c:Vector2,half:Vector2,big:bool)->Dictionary:
	var g=Vector2(L.sea_distance(c+Vector2(30,0))-L.sea_distance(c-Vector2(30,0)),L.sea_distance(c+Vector2(0,30))-L.sea_distance(c-Vector2(0,30))).normalized()
	if g==Vector2.ZERO:return {}
	var yaw=g.angle()-PI*.5
	if big:
		# Mostly on the land, its front out in deep enough water all along.
		var p=c+g*(half.y-22.)
		for i in 9:
			var x=lerpf(-half.x,half.x,i/8.)
			if L.sea_distance(p+Vector2(x,-half.y-7.).rotated(yaw))>-6.:return {}
			if L.sea_distance(p+Vector2(x,-half.y-30.).rotated(yaw))>-14.:return {}
			for z in [half.y,half.y*.3]:
				var q=p+Vector2(x,z).rotated(yaw)
				var f=L.natural(q)
				if f[1]<4. or f[0]>7.:return {}
			for z in [-half.y,0.,half.y]:if absf(L.road_at(p+Vector2(x,z).rotated(yaw))[0])<9.:return {}
		var lane=way_out(p+Vector2(0.,half.y).rotated(yaw),yaw+PI*.5,260.)
		if lane.is_empty():return {}
		var s=make("port",p,yaw,half,1.7,7)
		s.lane=lane
		s.pads.append(rect(s,0.,0.,half.x,half.y,[3.5,1.7,1.7,1.]))
		# The hill behind comes down to the yard gently.
		s.quays.append(rect(s,0.,0.,half.x+1.5,half.y+1.5,[1.]))
		s.paved.append(rect(s,0.,0.,half.x,half.y))
		return s
	var p=c-g*(half.y-5.)
	if L.sea_distance(p+Vector2(0,-half.y).rotated(yaw))>-9. or L.sea_distance(p+Vector2(0,-half.y*2.).rotated(yaw))>-12.:return {}
	for x in [-14.,0.,14.]:
		for z in [half.y-6.,half.y+6.]:if absf(L.road_at(p+Vector2(x,z).rotated(yaw))[0])<8.:return {}
	if L.natural(p+Vector2(0,half.y+3.).rotated(yaw))[0]>1.6:return {}
	var s=make("pier",p,yaw,half,1.05,8)
	s.pads.append(rect(s,0.,0.,1.5,half.y,[.5,1.05,1.05,2.]))
	s.quays.append(rect(s,0.,0.,1.7,half.y+.2,[2.]))
	return s

static func find_town(c:Vector2i)->Array:
	var town=L.node(c.x,c.y)
	if town.is_empty() or town.size<1 or town.size>3:return []
	var out=[]
	var h=func(k:int)->float:return L.hash2(c.x,c.y,3320+k)
	if town.style=="coast" and h.call(0)<[0.,.5,.7,.9][town.size]:
		for k in 40:
			var dir=Vector2.from_angle((h.call(1)+k/40.)*TAU)
			var r=town.radius*.5
			while r<town.radius+260. and L.sea_distance(town.p+dir*r)>0.:r+=16.
			if r>=town.radius+260.:continue
			while L.sea_distance(town.p+dir*r)<0.:r-=2.
			var s=quay(town.p+dir*r,Vector2(3.,14.+8.*h.call(2)),false)
			if s.is_empty():continue
			s.town=town
			out.append(s)
			break
	if h.call(3)<[0.,.16,.45,.75][town.size]:
		for k in 30:
			var p=town.p+Vector2.from_angle((h.call(4)+k/30.)*TAU)*(town.radius+16.+34.*L.hash2(c.x+k,c.y,3340))
			var f=L.natural(p)
			if f[1]<16. or f[3]>.2 or f[2]>.4:continue
			var steep=0.
			for d in [Vector2(5,0),Vector2(0,5)]:steep=maxf(steep,absf(L.base_height(p+d)-L.base_height(p-d)))
			if steep>1.3 or absf(L.road_at(p)[0])<12. or L.road_at(p)[8]<40. or out.any(func(o):return o.p.distance_to(p)<60.):continue
			var s=make("tower",p,h.call(5)*TAU,Vector2(6.,6.),L.base_height(p),9)
			s.town=town
			out.append(s)
			break
	return out

static func find_square(c:Vector2i)->Array:
	var draw=L.hash2(c.x,c.y,3360)
	var kind="mill" if draw<.26 else ("bunker" if draw<.4 else ("vault" if draw<.45 else ""))
	if kind=="":return []
	var best={}
	var most=-INF
	for k in 16:
		var p=(Vector2(c)+Vector2(.06+.88*L.hash2(c.x*31+k,c.y,3361),.06+.88*L.hash2(c.x,c.y*31+k,3362)))*WIDE
		var yaw=L.hash2(c.x*31+k,c.y,3363)*TAU
		if kind=="mill":
			# On a bare height, where the wind comes from all sides.
			yaw=(yaw-PI)*.12
			var h=room_for(p,yaw,Vector2(26.,9.),22.,5.,70.,.02)
			if is_nan(h):continue
			var over=h
			for a in 4:over-=L.natural(p+Vector2.from_angle(a*PI*.5)*90.)[0]*.25
			if over>most:
				most=over
				best=make("mill",p,yaw,Vector2(26.,9.),h,10)
		elif kind=="vault":
			# Nobody begins his life on the doorstep of an armoury.
			if p.length()<1500.:continue
			yaw=(yaw-PI)*.2
			var h=room_for(p,yaw,Vector2(18.,25.),26.,5.,190.)
			if is_nan(h) or h<DEEP+2.5:continue
			var deep=h-DEEP
			best=make("vault",p,yaw,Vector2(20.,27.),h,12)
			# Two floors under level ground. The way down is as wide as the house, so that the bank
			# before it hides nothing.
			best.pads.append(rect(best,0.,0.,17.,24.,[10.,h,h,0.]))
			best.pads.append(rect(best,0.,11.5,10.,11.5,[2.4,deep,h,0.]))
			best.pads.append(rect(best,0.,-9.,13.2,9.,[2.4,deep,deep,0.]))
			break
		else:
			yaw=(yaw-PI)*.2
			var h=room_for(p,yaw,Vector2(13.,17.),24.,3.4,130.)
			if is_nan(h) or h<4.5:continue
			var deep=h-2.
			best=make("bunker",p,yaw,Vector2(14.,18.),h,11)
			# Level ground, then a pit for the rooms and a ramp down to their door.
			best.pads.append(rect(best,0.,0.,11.,15.,[9.,h,h,0.]))
			best.pads.append(rect(best,0.,9.,2.6,9.,[2.4,deep,h,0.]))
			best.pads.append(rect(best,0.,-6.,9.,8.,[2.4,deep,deep,0.]))
			break
	if best.is_empty():return []
	# The large places near a city come first.
	var span=L.CELL*L.CITY_GRID
	var m=Vector2i((best.p/span).floor())
	for x in range(-1,2):
		for y in range(-1,2):
			if not in_reach(m+Vector2i(x,y),best.box.grow(60.)):continue
			for o in of_city(m+Vector2i(x,y)):if o.box.grow(60.).intersects(best.box):return []
	return [best]
