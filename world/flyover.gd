extends RefCounted
# Roads above roads: junctions of the motorways with the roads they cross, in up to three
# storeys, viaducts over valleys, and motorway bridges over railways.
#
# L.y() knows one height for every place, and that stays the ground. What lies above it is a
# ribbon: a line with a height of its own at every point. Where a ribbon runs low it shapes
# the ground (an embankment, L.banks), where it runs high it is a deck on piers (`decks`).
# Whoever moves knows how high he is, and top() tells him the deck that is under his feet.
#
# Everything follows from the motorway and the metre on it, so every region agrees. Only the
# natural land and the plain lines of the roads are asked here, never L.y() or L.road_at():
# those need what is worked out here.
const L=preload("res://world/land.gd")
const Motorway=preload("res://world/motorway.gd")
# From one roadway to the next one above it, and how much of that must stay open.
const STOREY:=6.7
const OPEN:=5.2
# Half the width of a ramp or a road between places, and of a motorway, with their kerbs.
const HALF:=4.75
const BROAD:=9.5
# Steepest a road climbs to a bridge.
const GRADE:=.07
# Fall of an embankment, metres down for each metre out.
const FALL:=.6
const PIECE:=Motorway.PIECE
# Points of a ribbon lie this far apart.
const STEP:=4.
# Radius of the loops.
const LOOP:=32.
# From the middle of a motorway to the middle of a lane that has left it, and to its edge.
const BESIDE:=14.
const LANE:=8.
const VERGE:=10.4
# From the middle of the crossing road to the middle of a ramp beside it.
const NEXT_TO:=9.

static var lock:=Mutex.new()
static var plans:={}
static var found:={}
# Cells of the ground (L.BUCKET) -> pieces of decks: [ax, ay, bx, by, ha, hb, half, number,
# which one, 1 for the first and 2 for the last of a deck, 3 and 4 for the ends of a road].
static var decks:={}
static var done:={}
static var numbers:={}
# How high he who plays stands, a step more: for things that happen where he is.
static var level:=-INF

# --- Asking -------------------------------------------------------------------------------

# The roadway under somebody whose feet are not higher than `from`: the highest deck below
# that; -INF where there is none.
static func top(p:Vector2,from:float)->float:
	if decks.is_empty():return -INF
	lock.lock()
	var list=decks.get(Vector2i(floori(p.x/L.BUCKET),floori(p.y/L.BUCKET)))
	lock.unlock()
	if list==null:return -INF
	# A line covers a point with several of its pieces; the one that passes closest counts.
	var near=[]
	for s in list:
		var a=Vector2(s[0],s[1])
		var reach:float=s[6]+STEP+.4
		if p.distance_squared_to(a)>reach*reach or s[4]>from+1. and s[5]>from+1.:continue
		var ab=Vector2(s[2],s[3])-a
		var t=(p-a).dot(ab)/maxf(ab.length_squared(),.0001)
		# Cut off square where a deck begins and ends; elsewhere it closes the bends.
		var over=.9/maxf(ab.length(),.5)
		if t<-(.02 if s[9]==1. else over) or t>1.+(.02 if s[9]==2. else over):continue
		t=clampf(t,0.,1.)
		var d=p.distance_squared_to(a+ab*t)
		if d>s[6]*s[6]:continue
		var h=lerpf(s[4],s[5],t)
		var other=true
		for o in near:
			if o[0]!=s[7] or absf(o[2]-h)>3.:continue
			other=false
			if d<o[1]:
				o[1]=d
				o[2]=h
			break
		if other:near.append([s[7],d,h])
	var best=-INF
	for o in near:if o[2]<=from and o[2]>best:best=o[2]
	return best

# The lowest deck over a place, INF where the sky is open. room: how far beside it.
static func roof(p:Vector2,over:float,room:=0.)->float:
	lock.lock()
	var list=decks.get(Vector2i(floori(p.x/L.BUCKET),floori(p.y/L.BUCKET)))
	lock.unlock()
	if list==null:return INF
	var best=INF
	for s in list:
		var a=Vector2(s[0],s[1])
		var ab=Vector2(s[2],s[3])-a
		var t=clampf((p-a).dot(ab)/maxf(ab.length_squared(),.0001),0.,1.)
		var h=lerpf(s[4],s[5],t)
		if h>over and h<best and p.distance_to(a+ab*t)<s[6]+room:best=h
	return best

# The floor under somebody at this height: a deck or the ground.
static func y(p:Vector2,from:float)->float:
	var h=top(p,from)
	return h if h>-INF else L.y(p)

# For what happens around the one who plays.
static func xyz(p:Vector2,lift:=0.)->Vector3:
	return Vector3(p.x,y(p,level)+lift,p.y)

# Who stands this high reaches up onto a deck by so much.
const STEP_UP:=.75

# Whether something does not stand in the way of a body of this height with its feet there.
# deck: it stands on one, where what grows on the ground below does not reach.
static func misses(disc:Vector3,levels:Dictionary,feet:float,tall:float,deck:bool)->bool:
	var span=levels.get(disc)
	if span!=null:return feet>span.y-.25 or feet+tall<span.x
	return deck and feet>L.y(Vector2(disc.x,disc.y))+1.6

# How steeply a deck rises there, as L.slope() has it for the ground.
static func slope(p:Vector2,from:float)->Vector2:
	var dx=top(p+Vector2(.8,0.),from)-top(p-Vector2(.8,0.),from)
	var dz=top(p+Vector2(0.,.8),from)-top(p-Vector2(0.,.8),from)
	return Vector2(dx,dz)/1.6 if is_finite(dx) and is_finite(dz) else Vector2.ZERO

# What a wheel or a boot feels on a deck: the middle of a paved road.
const PAVED:=[0.,3.,0.,0.,1.,0.,1.,0.,999.,0.]
static var paved_:=PackedFloat32Array(PAVED)
static func road(p:Vector2,from:float)->PackedFloat32Array:
	return paved_ if top(p,from)>-INF else L.road_at(p)

# How the ground lies with all embankments, h without them. fast: metres to the middle of
# the nearest motorway, whose own bed stays as it is.
static func land(p:Vector2,h:float,fast:float,list:Array)->float:
	# Of every ribbon only its nearest part counts.
	var near={}
	for s in list:
		var a=Vector2(s[0],s[1])
		var ab=Vector2(s[2],s[3])-a
		var t=(p-a).dot(ab)/maxf(ab.length_squared(),.0001)
		# A road goes on there, with a bed of its own.
		if t<0. and s[9]==3. or t>1. and s[9]==4.:continue
		t=clampf(t,0.,1.)
		var out=p.distance_to(a+ab*t)-s[6]
		var had=near.get(s[7])
		if had==null or out<had[0]:near[s[7]]=[out,lerpf(s[4],s[5],t),s[6],s[9]]
	# A ramp takes up the height of the road it comes to: that one runs on evenly.
	for k in near:
		var o=near[k]
		if o[3]!=5. or o[0]>3.:continue
		for m in near:
			var r=near[m]
			if r[3]!=5. and r[2]<BROAD and r[0]<6.:o[1]=lerpf(r[1],o[1],smoothstep(0.,6.,r[0]))
	var own=null
	var fill=-INF
	var cut=INF
	for k in near:
		var o=near[k]
		var side=maxf(0.,o[0])
		if side>40.:continue
		fill=maxf(fill,o[1]-side*FALL)
		cut=minf(cut,o[1]+side*FALL*1.3)
		if own==null or o[0]<own[0]:own=o
	if own==null:return h
	var out=minf(maxf(h,fill),maxf(cut,fill))
	# The road one stands on lies even, whatever comes close to it.
	if own[0]<3.:out=lerpf(clampf(h,own[1]-maxf(0.,own[0])*FALL,own[1]+maxf(0.,own[0])*FALL*1.3),out,smoothstep(.2,3.,own[0]))
	# The motorway keeps its bed, but for its own rise over a railway.
	if fast<VERGE+2.3 and own[2]<BROAD:out=lerpf(h,out,smoothstep(VERGE,VERGE+2.3,fast))
	return out

# --- Lines --------------------------------------------------------------------------------

# [point, direction] at a metre of a line.
static func spot(line:Dictionary,arc:float)->Array:
	var k=clampi(line.arcs.bsearch(arc)-1,0,line.pts.size()-2)
	var dir=(line.pts[k+1]-line.pts[k]).normalized()
	return [line.pts[k]+dir*(arc-line.arcs[k]),dir]

static func high(line:Dictionary,arc:float)->float:
	var k=clampi(line.arcs.bsearch(arc)-1,0,line.pts.size()-2)
	return lerpf(line.hs[k],line.hs[k+1],clampf((arc-line.arcs[k])/maxf(line.arcs[k+1]-line.arcs[k],.01),0.,1.))

static func right(dir:Vector2)->Vector2:
	return Vector2(-dir.y,dir.x)

static func arcs_of(pts:PackedVector2Array)->PackedFloat32Array:
	var out=PackedFloat32Array([0.])
	for k in range(1,pts.size()):out.append(out[-1]+pts[k].distance_to(pts[k-1]))
	return out

# 0 to 1 at an even grade, rounded off below and above.
static func climb(t:float,k:=.2)->float:
	t=clampf(t,0.,1.)
	var m=1./(1.-k)
	if t<k:return m*t*t/(2.*k)
	if t<1.-k:return m*(t-k*.5)
	return 1.-m*(1.-t)*(1.-t)/(2.*k)

static func remember(store:Dictionary,key,make:Callable):
	lock.lock()
	var hit=store.get(key)
	lock.unlock()
	if hit!=null:return hit
	hit=make.call()
	lock.lock()
	if store.size()>3000:store.clear()
	store[key]=hit
	lock.unlock()
	return hit

# --- What is planned where ----------------------------------------------------------------

static func piece_of(w:Dictionary,arc:float)->int:
	return clampi(w.arcs.bsearch(arc)-1,0,w.pts.size()-2)/PIECE*PIECE

static func box_of(w:Dictionary,k:int)->Rect2:
	var box=Rect2(w.pts[k],Vector2.ZERO)
	for i in range(k,mini(k+PIECE,w.pts.size()-1)+1):box=box.expand(w.pts[i])
	return box

# Whether the motorway runs on a viaduct at this metre.
static func aloft(w:Dictionary,arc:float,more:=0.)->bool:
	for a in w.get("aloft",[]):if arc>a[0]-more and arc<a[1]+more:return true
	return false

# Roads between places that cross a piece of a motorway: [{"arc","e","at","sin","p"}].
static func crossings(w:Dictionary,k:int)->Array:
	if k<0 or k>=w.pts.size()-1:return []
	return remember(found,[w.id,k],func():
		var end=mini(k+PIECE,w.pts.size()-1)
		var box=box_of(w,k)
		var out=[]
		var lo=Vector2i((box.position/L.CELL).floor())-Vector2i.ONE
		var hi=Vector2i((box.end/L.CELL).floor())
		for x in range(lo.x,hi.x+1):
			for y in range(lo.y,hi.y+1):
				for e in L.trunks_in(x,y,box.grow(60.)):
					var run=0.
					for m in e.pts.size()-1:
						var p:Vector2=e.pts[m]
						var q:Vector2=e.pts[m+1]
						var d=p.distance_to(q)
						if box.grow(d).has_point(p):
							for i in range(k,end):
								if w.pts[i].distance_squared_to(p)>1600.:continue
								var c=Geometry2D.segment_intersects_segment(w.pts[i],w.pts[i+1],p,q)
								if c==null:continue
								var u=(w.pts[i+1]-w.pts[i]).normalized()
								out.append({"arc":w.arcs[i]+w.pts[i].distance_to(c),"e":e,"at":run+p.distance_to(c),"sin":absf(u.cross((q-p)/maxf(d,.01))),"p":c})
						run+=d
		out.sort_custom(func(a,b):return a.arc<b.arc if a.arc!=b.arc else a.e.id<b.e.id)
		return out)

# Railways that cross it there: [[metre of the motorway, sine of the angle]].
static func rails(w:Dictionary,k:int)->Array:
	if k<0 or k>=w.pts.size()-1:return []
	return remember(found,[w.id,k,"rail"],func():
		var out=[]
		var lo=w.arcs[k]
		var hi=w.arcs[mini(k+PIECE,w.pts.size()-1)]
		for r in L.tracks().near(box_of(w,k).grow(20.)):
			for m in r.meets:if m[0]==w.id and m[1]>=lo and m[1]<hi:out.append([m[1],m[3]])
		return out)

# What was built in a piece of a motorway: [{"kind","arc","p","ribbons","reach","e"}].
static func plan(w:Dictionary,k:int)->Array:
	if k<0 or k>=w.pts.size()-1:return []
	return remember(plans,[w.id,k],func():
		var out=[]
		var near=crossings(w,k-PIECE)+crossings(w,k)+crossings(w,k+PIECE)
		var lines=rails(w,k-PIECE)+rails(w,k)+rails(w,k+PIECE)
		var grand=[]
		for i in range(floori((w.arcs[k]-900.)/WINDOW),floori((w.arcs[mini(k+PIECE,w.pts.size()-1)]+900.)/WINDOW)+1):
			var j=site(w,i)
			if j.is_empty() or railed(j):continue
			grand.append(j)
			if piece_of(w,j.arc)==k:out.append(j)
		for c in crossings(w,k):
			var j=junction(w,c,near,lines,grand)
			if not j.is_empty() and not railed(j):out.append(j)
		for r in rails(w,k):
			var j=over_rails(w,r,near+grand,lines)
			if not j.is_empty():out.append(j)
		return out)

# The large junctions between two metres.
static func large(w:Dictionary,lo:float,hi:float)->Array:
	var out=[]
	var k=piece_of(w,lo)
	while k<w.pts.size()-1 and w.arcs[k]<hi:
		for j in plan(w,k):if j.get("e",Vector3i.ZERO).z==-99 and j.arc>lo and j.arc<hi:out.append(j)
		k+=PIECE
	return out

# Is anything of this near a metre of the motorway.
static func busy(w:Dictionary,arc:float,room:float)->bool:
	if aloft(w,arc,room):return true
	var k=piece_of(w,arc)
	for i in [k-PIECE,k,k+PIECE]:
		for j in plan(w,i):if absf(j.arc-arc)<j.reach+room:return true
	return false

# Whether the motorway itself is on a deck at a metre: a viaduct, a bridge over rails.
static func lifted(w:Dictionary,arc:float,room:=0.)->bool:
	if aloft(w,arc,room+4.):return true
	var k=piece_of(w,arc)
	for i in [k-PIECE,k,k+PIECE]:
		for j in plan(w,i):
			if j.kind!="rail":continue
			var t=j.ribbons[0]
			for d in t.decks:if arc>t.from+t.arcs[d.x]-room and arc<t.from+t.arcs[d.y]+room:return true
	return false

# Whether what crosses the motorway at this metre does so above or below it.
static func parted(w:Dictionary,arc:float)->bool:
	return aloft(w,arc) or not built_at(w,arc).is_empty()

# Whether a ramp or a road above runs this close by, at about this height.
static func on_ramp(p:Vector2,h:float,room:float)->bool:
	var key=Vector2i(floori(p.x/L.BUCKET),floori(p.y/L.BUCKET))
	for m in [lock,L.lock]:
		m.lock()
		var list=(decks if m==lock else L.banks).get(key)
		m.unlock()
		if list==null:continue
		for s in list:
			var a=Vector2(s[0],s[1])
			var ab=Vector2(s[2],s[3])-a
			var t=clampf((p-a).dot(ab)/maxf(ab.length_squared(),.0001),0.,1.)
			if s[6]<BROAD and p.distance_to(a+ab*t)<s[6]+room and absf(lerpf(s[4],s[5],t)-h)<3.4:return true
	return false

# What stands at the crossing of this road, by its number and the metre of the motorway.
static func built_at(w:Dictionary,arc:float)->Dictionary:
	for j in plan(w,piece_of(w,arc)):if absf(j.arc-arc)<1.:return j
	return {}

# Metres of a road between places that are not on the ground: [[from, to]].
static func cuts(e:Dictionary)->Array:
	var out=[]
	for a in L.run_of(e).at:
		if a.size()<5:continue
		var w=L.road_of(a[3])
		if w.is_empty() or not L.fast(w.id.z):continue
		for j in plan(w,piece_of(w,a[4])):
			if j.get("e")!=e.id or absf(j.arc-a[4])>1.:continue
			var t=j.ribbons[0]
			for d in t.decks:out.append([t.from+t.arcs[d.x],t.from+t.arcs[d.y]])
	return out

# The same for a piece of a motorway.
static func gaps(w:Dictionary,k:int)->Array:
	var out=w.get("aloft",[]).duplicate()
	for i in [k-PIECE,k,k+PIECE]:
		for j in plan(w,i):
			if j.kind!="rail":continue
			var t=j.ribbons[0]
			for d in t.decks:out.append([t.from+t.arcs[d.x],t.from+t.arcs[d.y]])
	return out

# --- Junctions ----------------------------------------------------------------------------

# How far along the road below, along the road above, how high, and from where on the road
# above lies level.
const KINDS:={
	"spiral":[285.,300.,STOREY*2.,62.],
	"clover":[285.,232.,STOREY,62.],
	"diamond":[238.,152.,STOREY,18.],
	"bridge":[26.,140.,STOREY,18.]}

static func junction(w:Dictionary,c:Dictionary,near:Array,lines:Array,grand:Array)->Dictionary:
	if c.sin<.62:return {}
	var room=INF
	for o in near:if o!=c:room=minf(room,absf(o.arc-c.arc))
	for o in grand:room=minf(room,absf(o.arc-c.arc)-o.reach)
	for r in lines:room=minf(room,absf(r[0]-c.arc)-20.)
	for a in w.get("aloft",[]):room=minf(room,maxf(a[0]-c.arc,c.arc-a[1]))
	room=minf(room,minf(c.arc,w.length-c.arc)-560.)
	# The road above: how far to its ends, to the next motorway and the next railway.
	var run=L.run_of(c.e)
	var out=INF
	for a in run.at:
		var d=absf(a[0]-c.at)
		if d>1.:out=minf(out,d-(0. if a.size()>4 else 12.))
	for kind in ["clover","diamond","bridge"]:
		var need=KINDS[kind]
		if room<need[0] or out<need[1]:continue
		if kind=="clover" and c.sin<.86:continue
		# Where the land falls away it takes a longer run.
		for more in [1.,1.35,1.8]:
			if more>1. and (kind=="clover" or out<need[1]*more):break
			var far=need[1]*more-6.
			var t={"pts":c.e.pts,"hs":run.hs,"arcs":run.arcs}
			# Drawn again with points close together, and lifted over the motorway.
			# It rises evenly whatever the land does, and takes up the road's own fall at its ends.
			var foot=[high(t,c.at-far),high(t,c.at+far)]
			var top_=high(t,c.at)+need[2]
			t=raised(t,c.at-far,c.at+far,func(x:float,h:float)->float:
				var d=far-absf(x-c.at)
				return lerpf(h,lerpf(foot[0 if x<c.at else 1],top_,climb(d/(far-need[3]))),smoothstep(0.,46.,d)))
			var j=lay(w,{"arc":c.arc,"p":c.p,"at":far,"e":c.e.id,"from":c.at-far},t,kind)
			if not j.is_empty():return j
	return {}

static func raised(t:Dictionary,from:float,to:float,shape:Callable)->Dictionary:
	var pts=PackedVector2Array()
	var hs=PackedFloat32Array()
	var n=ceili((to-from)/STEP)
	for k in n+1:
		var x=lerpf(from,to,k/float(n))
		pts.append(spot(t,x)[0])
		hs.append(shape.call(x,high(t,x)))
	return {"pts":pts,"hs":hs,"arcs":arcs_of(pts)}

# The large ones have a road of their own over the motorway. In every stretch of this length
# one place is looked for that lies dry, even and out of the way. Railways are laid later and
# go round them (world/railway.gd), so nothing here may ask about those.
const WINDOW:=5200.
static func site(w:Dictionary,i:int)->Dictionary:
	if i<0 or i*WINDOW>w.length:return {}
	return remember(found,[w.id,"site",i],func():
		var roll=L.hash2(w.id.x*3+i,w.id.y*3+w.id.z,971)
		var first=1350.+i*WINDOW+(roll*900. if i>0 else 0.)
		var tries=0
		for m in 44:
			var arc=first+m*92.
			if arc>w.length-1350.:continue
			var s=spot(w,arc)
			var u:Vector2=s[1]
			if spot(w,arc-90.)[1].dot(u)<.965 or spot(w,arc+90.)[1].dot(u)<.965 or spot(w,arc-200.)[1].dot(u)<.88 or spot(w,arc+200.)[1].dot(u)<.88:continue
			var bed=high(w,arc)
			var v=right(u)
			var ok=true
			var top_=-INF
			# Rivers may run through under the ramps, but not under the motorway.
			for x in 11:if L.wet(spot(w,arc-250.+x*50.)[0])<7.:ok=false
			if not ok:continue
			for x in [0.,-60.,60.,-120.,120.,-190.,190.]:
				for z in [-60.,60.,-120.,120.,-200.,200.]:
					var q:Vector2=s[0]+u*x+v*z
					var h=L.base_height(q)-bed
					if h<-26. or h>22.:
						ok=false
						break
					if absf(x)<100. and absf(z)<100.:top_=maxf(top_,h)
				if not ok:break
			if not ok:continue
			var k=piece_of(w,arc)
			for c in crossings(w,k-PIECE)+crossings(w,k)+crossings(w,k+PIECE):ok=ok and absf(c.arc-arc)>312.
			if not ok:continue
			tries+=1
			if tries>7:break
			var order=["spiral","clover"] if L.hash2(w.id.x*3+i,w.id.y*3+w.id.z,972)<.6 and top_<4. else ["clover"]
			for kind in order:
				var j=grand(w,arc,kind)
				if not j.is_empty():return j
		return {})

# A large junction at a metre of the motorway, with the road over it and its way to the next
# country road on either side.
static func grand(w:Dictionary,arc:float,kind:String)->Dictionary:
	var need=KINDS[kind]
	var s=spot(w,arc)
	var v=right(s[1])
	var bed=high(w,arc)
	var pts=PackedVector2Array()
	var hs=PackedFloat32Array()
	# It comes down to the land as fast as is comfortable.
	var ends=[]
	for side in [-1.,1.]:
		var far=236.
		for turn in 3:
			var low=L.base_height(s[0]+v*side*far)
			far=clampf(need[3]+absf(bed+need[2]-low)*1.25/GRADE,236.,460.)
		ends.append([far,L.base_height(s[0]+v*side*far)])
	var from=-ends[0][0]
	var n=ceili((ends[1][0]-from)/STEP)
	for k in n+1:
		var x=lerpf(from,ends[1][0],k/float(n))
		var e=ends[0 if x<0. else 1]
		pts.append(s[0]+v*x)
		hs.append(lerpf(e[1],bed+need[2],climb((e[0]-absf(x))/(e[0]-need[3]))))
	var t={"pts":pts,"hs":hs,"arcs":arcs_of(pts)}
	var c={"arc":arc,"p":s[0],"at":ends[0][0],"e":Vector3i(0,0,-99),"from":0.}
	var j=lay(w,c,t,kind)
	if j.is_empty():return {}
	var feeders=[]
	for side in 2:
		var f=feeder(w,c,pts[0] if side==0 else pts[-1],-v if side==0 else v,ends[side][1])
		if not f.is_empty():feeders.append(f)
		# They never got further on this side.
		else:j.ribbons[0].stub=side
	if feeders.is_empty():return {}
	for f in feeders:
		f.id=j.ribbons[0].id+Vector3i(0,0,L.FEED-L.RAMP+j.ribbons.size())
		j.ribbons.append(f)
	return j

# From the end of the road above to the next road between places.
static func feeder(w:Dictionary,c:Dictionary,from:Vector2,out:Vector2,h:float)->Dictionary:
	var best=[]
	var cell=Vector2i(((from+out*520.)/L.CELL).floor())
	var around=[]
	for x in range(-1,2):for y_ in range(-1,2):around.append_array(L.trunks_in(cell.x+x,cell.y+y_,Rect2(from,Vector2.ZERO).grow(1650.)))
	for e in around:
		for m in range(3,e.pts.size()-3):
			var q:Vector2=e.pts[m]
			var d=q.distance_to(from)
			if d<130. or d>1500. or out.dot(q-from)<d*.42:continue
			var a=(e.pts[m+1]-e.pts[m-1]).normalized()
			# It should not come in along the road it joins.
			if absf(a.dot((q-from)/d))>.7:continue
			best.append([d,e,m])
	best.sort_custom(func(a,b):return a[0]<b[0] if a[0]!=b[0] else a[1].id<b[1].id)
	var tried=[]
	for o in best:
		if tried.size()>2:break
		if tried.any(func(p):return p.distance_to(o[1].pts[o[2]])<70.):continue
		# A first look along the straight line.
		var rough=false
		var last=h
		for k in range(1,9):
			var at=L.base_height(from.lerp(o[1].pts[o[2]],k/8.))
			if absf(at-last)>.24*o[0]/8.+3.:rough=true
			last=at
		if rough:continue
		tried.append(o[1].pts[o[2]])
		var e=o[1]
		var q:Vector2=e.pts[o[2]]
		var a=(e.pts[o[2]+1]-e.pts[o[2]-1]).normalized()
		var in_=right(a)*(1. if right(a).dot(from-q)>0. else -1.)
		var line=L.road_line(from,q,h,e.hs[o[2]],e.id.x*31+e.id.y*17+e.id.z,minf(40.,o[0]*.06),out,in_)
		var pts:PackedVector2Array=line[0]
		var ok=true
		for k in pts.size()-1:
			if L.wet(pts[k])>9. and absf(L.base_height(pts[k])-line[1][k])>16. or absf(line[1][k+1]-line[1][k])>.2*pts[k].distance_to(pts[k+1]):ok=false
			for r in around:
				if not ok:break
				for m in r.pts.size()-1:
					if r.pts[m].distance_squared_to(pts[k])>1600.:continue
					if Geometry2D.segment_intersects_segment(pts[k],pts[k+1],r.pts[m],r.pts[m+1])!=null and (r!=e or k<pts.size()-3):ok=false
			if not ok:break
			var n=L.nearest_node(pts[k])
			if not n.is_empty() and n.size>0 and n.p.distance_to(pts[k])<n.radius+20.:ok=false
		for i in range(0,w.pts.size()-1,6):
			if not ok:break
			if w.pts[i].distance_to(from)<1500. and w.pts[i].distance_to(c.p)>330. and L.polyline_distance(pts,w.pts[i])<110.:ok=false
		if not ok:continue
		var arcs=arcs_of(pts)
		return {"pts":pts,"hs":line[1],"arcs":arcs,"kind":L.PAVING,"half":HALF,"decks":[],"from":0.,"way":"both","name":"feeder","joins":[e.id,o[2]]}
	return {}

# Works out all lines of a junction; empty if the land does not allow it. t: the road above.
static func lay(w:Dictionary,c:Dictionary,t:Dictionary,kind:String)->Dictionary:
	var need=KINDS[kind]
	var u:Vector2=spot(w,c.arc)[1]
	var v:Vector2=spot(t,c.at)[1]
	# Positive along the road above is to the right of the motorway.
	var way=1. if v.dot(right(u))>0. else -1.
	var over=func(b:float)->float:return high(t,c.at+way*b)
	var bed=func(a:float)->float:return high(w,c.arc+a)
	var at_w=func(a:float,off:float)->Vector2:
		var s=spot(w,c.arc+a)
		return s[0]+right(s[1])*off
	var at_t=func(b:float,off:float)->Vector2:
		var s=spot(t,c.at+way*b)
		var n=right(s[1])
		return s[0]+n*(off if n.dot(u)>0. else -off)
	# The two roads must not bend much where ramps lean on them.
	if kind!="bridge":
		for a in [-150.,-75.,75.,150.]:if spot(w,c.arc+a)[1].dot(u)<(.93 if kind=="diamond" else .9):return {}
		for b in [-70.,70.]:if spot(t,c.at+b)[1].dot(v)<.95:return {}
	var limit=3.3 if kind=="spiral" else 9.
	# One line after the other, and no further than the first that cannot be built.
	var out=[]
	var built=func(r:Dictionary)->bool:
		out.append(r)
		return not r.is_empty() and firm(r,c,w)
	if not built.call(ribbon(w,c,t.pts,t.hs,limit,{"from":c.from,"way":"both","name":"over" if c.e.z!=-99 else "own"})):return {}
	if kind!="bridge":
		for qa in [-1.,1.]:
			for qb in [-1.,1.]:
				var line=[]
				if kind=="diamond":line=slip(at_w,at_t,bed,over,qa,qb)
				else:
					if not built.call(loop_(w,c,at_w,at_t,bed,over,qa,qb,u,v*way,1 if kind=="spiral" else 0,limit)):return {}
					line=round_(at_w,at_t,bed,over,qa,qb,u,v*way)
				if not built.call(ribbon(w,c,line[0],line[1],limit,{"way":"one","name":"slip"})):return {}
	var i=0
	for r in out:
		r.id=Vector3i(w.id.x,w.id.y,L.RAMP+(w.id.z-Motorway.FIRST)*200000+int(c.arc/8.)*32+i)
		i+=1
	return {"kind":kind,"arc":c.arc,"p":c.p,"ribbons":out,"reach":need[0],"e":c.e,"at":c.at,"side":way,"t":t}

# A slip road of a diamond: off the motorway and up to the road above, which it meets
# squarely some sixty metres out.
static func slip(at_w:Callable,at_t:Callable,bed:Callable,over:Callable,qa:float,qb:float)->Array:
	const OUT:=64.
	var pts=PackedVector2Array()
	for a in [232.,212.,192.,176.]:pts.append(at_w.call(qa*a,qb*lerpf(LANE,BESIDE,smoothstep(232.,176.,a))))
	var a=at_w.call(qa*176.,qb*BESIDE)
	var d=at_t.call(qb*OUT,qa*34.)
	var ua=(at_w.call(qa*156.,qb*BESIDE)-a).normalized()
	var ud=(at_t.call(qb*OUT,qa*4.)-d).normalized()
	for k in range(1,13):pts.append(a.bezier_interpolate(a+ua*62.,d-ud*52.,d,k/12.))
	for x in [22.,12.,2.]:pts.append(at_t.call(qb*OUT,qa*x))
	pts=even(pts)
	var arcs=arcs_of(pts)
	var hs=PackedFloat32Array()
	var h=over.call(qb*OUT)
	for k in pts.size():
		var low=bed.call(qa*maxf(120.,232.-arcs[k]))
		hs.append(lerpf(low,h,climb((arcs[k]-58.)/(arcs[-1]-58.-10.))))
	return [pts,hs]

# The wide bend outside of a loop, for those who turn right.
static func round_(at_w:Callable,at_t:Callable,bed:Callable,over:Callable,qa:float,qb:float,u:Vector2,v:Vector2)->Array:
	var pts=PackedVector2Array()
	for a in [276.,254.,232.,214.]:pts.append(at_w.call(qa*a,qb*lerpf(LANE,BESIDE,smoothstep(276.,214.,a))))
	var a=pts[-1]
	var o=at_w.call(0.,0.)
	var way=(u*qa+v*qb).normalized()
	var mid=o+u*qa*(NEXT_TO+LOOP)+v*qb*(BESIDE+LOOP)+way*(LOOP+17.)
	var turn=(v*qb-u*qa).normalized()
	var d=at_t.call(qb*172.,qa*NEXT_TO)
	var ua=(a-pts[-2]).normalized()
	var ud=(at_t.call(qb*182.,qa*NEXT_TO)-d).normalized()
	for k in range(1,13):pts.append(a.bezier_interpolate(a+ua*62.,mid-turn*46.,mid,k/12.))
	for k in range(1,13):pts.append(mid.bezier_interpolate(mid+turn*46.,d-ud*46.,d,k/12.))
	for b in [186.,200.,214.]:pts.append(at_t.call(qb*b,qa*lerpf(NEXT_TO,2.4,smoothstep(172.,214.,b))))
	pts=even(pts)
	var arcs=arcs_of(pts)
	var hs=PackedFloat32Array()
	for k in pts.size():
		var low=bed.call(qa*maxf(120.,276.-arcs[k]))
		var up=over.call(qb*clampf(214.-(arcs[-1]-arcs[k]),130.,214.))
		hs.append(lerpf(low,up,climb((arcs[k]-66.)/(arcs[-1]-66.-46.))))
	return [pts,hs]

# Three quarters of a circle from the motorway up to the road above, and a whole turn more
# for each of `more`: a spiral.
static func loop_(w:Dictionary,c:Dictionary,at_w:Callable,at_t:Callable,bed:Callable,over:Callable,qa:float,qb:float,u:Vector2,v:Vector2,more:int,limit:float)->Dictionary:
	# The middle lies as far from both roads as it takes.
	var nw=right(u)
	var nt=right(v)
	if nt.dot(u)<0.:nt=-nt
	var o:Vector2=c.p
	var x=qb*(BESIDE+LOOP)
	var y=qa*(NEXT_TO+LOOP)
	var det=nw.cross(nt)
	var mid=o+Vector2(x*nt.y-y*nw.y,y*nw.x-x*nt.x)/det
	var first=(-nw*qb).angle()
	var last=(-nt*qa).angle()
	var sense=signf((-nw*qb).cross(u*qa))
	var sweep=fposmod((last-first)*sense,TAU)+TAU*more
	var pts=PackedVector2Array()
	var a0=(mid-o).dot(u)
	var b0=(mid-o).dot(v)
	for k in 5:pts.append(at_w.call(a0-qa*(56.-k*11.),qb*lerpf(LANE,BESIDE,smoothstep(0.,4.4,k))))
	var lead=arcs_of(pts)[-1]
	var many=ceili(sweep*LOOP/STEP)
	for k in many+1:pts.append(mid+Vector2.from_angle(first+sense*sweep*k/many)*LOOP)
	for k in range(1,5):pts.append(at_t.call(b0-qb*k*11.,qa*lerpf(NEXT_TO,2.4,smoothstep(0.,4.,k))))
	# The roads bend a little, the circle does not: draw the joints even.
	for turn in 6:
		for k in range(1,pts.size()-1):
			if k<9 or k>pts.size()-10:pts[k]=pts[k]*.5+(pts[k-1]+pts[k+1])*.25
	pts=even(pts)
	var arcs=arcs_of(pts)
	var hs=PackedFloat32Array()
	for k in pts.size():
		var low=bed.call(clampf(absf(a0)-56.+arcs[k],-60.,absf(a0)+20.)*qa)
		var up=over.call(qb*clampf(absf(b0)-44.+(arcs[-1]-arcs[k]),-10.,absf(b0)))
		hs.append(lerpf(low,up,climb((arcs[k]-lead)/(arcs[-1]-lead-44.),.12)))
	return ribbon(w,c,pts,hs,limit,{"way":"one","name":"loop","turns":more})

# Nothing here rises more than this.
const STEEP:=.115
# A country road may, on its way over a motorway.
const UPHILL:=.14
static func steepest(line:Dictionary)->float:
	var out=0.
	for k in line.pts.size()-2:out=maxf(out,absf(line.hs[k+2]-line.hs[k])/maxf(1.,line.arcs[k+2]-line.arcs[k]))
	return out

static func even(pts:PackedVector2Array)->PackedVector2Array:
	var length=0.
	for k in pts.size()-1:length+=pts[k].distance_to(pts[k+1])
	var n=maxi(4,roundi(length/STEP))
	var out=PackedVector2Array([pts[0]])
	var run=0.
	for k in pts.size()-1:
		var d=pts[k].distance_to(pts[k+1])
		while out.size()<n and run+d>=length*out.size()/n:out.append(pts[k].lerp(pts[k+1],(length*out.size()/n-run)/maxf(d,.001)))
		run+=d
	out.append(pts[-1])
	return out

# The motorway itself over a railway.
static func over_rails(w:Dictionary,r:Array,near:Array,lines:Array)->Dictionary:
	if r[1]<.5 or r[0]<700. or r[0]>w.length-700.:return {}
	var flat=8./r[1]+8.
	var far=flat+STOREY*1.25/.05
	for o in near:if absf(o.arc-r[0])<far+24.:return {}
	for o in lines:if o!=r and absf(o[0]-r[0])<far*2.+20.:return {}
	if aloft(w,r[0],far+20.):return {}
	var pts=PackedVector2Array()
	var hs=PackedFloat32Array()
	var n=ceili(far*2./STEP)
	for k in n+1:
		var x=-far+far*2.*k/n
		pts.append(spot(w,r[0]+x)[0])
		hs.append(high(w,r[0]+x)+(STOREY+.3)*climb((far-absf(x))/(far-flat)))
		if k%6==0 and L.wet(pts[-1])<12.:return {}
	var arcs=arcs_of(pts)
	var mid=arcs[-1]*.5
	var a=0
	var b=arcs.size()-1
	while arcs[a+1]<mid-flat:a+=1
	while arcs[b-1]>mid+flat:b-=1
	var line={"pts":pts,"hs":hs,"arcs":arcs,"kind":L.PAVING,"half":BROAD,"decks":[Vector2i(a,b)],"from":r[0]-far,"way":"fast","name":"over","road":w.id}
	line.id=Vector3i(w.id.x,w.id.y,L.RAMP+(w.id.z-Motorway.FIRST)*200000+int(r[0]/8.)*32+30)
	return {"kind":"rail","arc":r[0],"p":spot(w,r[0])[0],"ribbons":[line],"reach":far}

# A line with its heights, and which of its points hang free; empty if it is too steep.
# limit: how high earth is heaped up under it.
static func ribbon(w:Dictionary,c:Dictionary,pts:PackedVector2Array,hs:PackedFloat32Array,limit:float,more:Dictionary)->Dictionary:
	var arcs=arcs_of(pts)
	if steepest({"pts":pts,"hs":hs,"arcs":arcs})>(STEEP if more.name!="over" else UPHILL):return {}
	var n=pts.size()
	var free=PackedByteArray()
	free.resize(n)
	for k in n:
		var bed=beside(w,c.arc,pts[k])
		# A dam has to end before the motorway.
		var foot=VERGE+2.4+maxf(0.,hs[k]-bed[1])/FALL+(0. if more.way=="both" else HALF*.8)
		if bed[0]<maxf(foot if hs[k]-bed[1]>2.4 else 0.,VERGE+4.) and not aloft(w,bed[2]):free[k]=2 if hs[k]-bed[1]>2.4 else 0
		else:free[k]=1 if hs[k]-L.base_height(pts[k])>limit or L.wet(pts[k])<11. else 0
	# Nobody builds two piers for a dip, or heaps up earth between two bridges.
	var runs=[]
	var k=0
	while k<n:
		var e=k
		while e+1<n and (free[e+1]>0)==(free[k]>0):e+=1
		runs.append([k,e,free[k]>0])
		k=e+1
	for i in range(1,runs.size()-1):
		if not runs[i][2] and runs[i][1]-runs[i][0]<6:for m in range(runs[i][0],runs[i][1]+1):free[m]=1
	var decks_=[]
	k=0
	while k<n:
		if free[k]==0:
			k+=1
			continue
		var e=k
		var must=false
		while e<n and free[e]>0:
			must=must or free[e]==2
			e+=1
		if must or e-k>5:decks_.append(Vector2i(maxi(0,k-1),mini(n-1,e)))
		k=e
	var out={"pts":pts,"hs":hs,"arcs":arcs,"half":HALF,"decks":decks_,"from":0.,"kind":L.PAVING}
	out.merge(more,true)
	return out

# How far a point is from the middle of the motorway, how high that lies there, its metre.
static func beside(w:Dictionary,arc:float,p:Vector2)->Array:
	var k=clampi(w.arcs.bsearch(arc)-1,0,w.pts.size()-2)
	var best=INF
	var h=0.
	var at=0.
	var i=maxi(0,k-20)
	var last=mini(w.pts.size()-2,k+20)
	while i<=last:
		var d=w.pts[i].distance_to(p)
		if d>best+20. and d>40.:
			i+=maxi(1,int((d-best)/18.))
			continue
		var q=Geometry2D.get_closest_point_to_segment(p,w.pts[i],w.pts[i+1])
		d=q.distance_to(p)
		if d<best:
			best=d
			at=w.arcs[i]+w.pts[i].distance_to(q)
			h=lerpf(w.hs[i],w.hs[i+1],w.pts[i].distance_to(q)/maxf(w.pts[i].distance_to(w.pts[i+1]),.01))
		i+=1
	return [best,h,at]

# Dry land without houses, other roads or a sleeper's camp under all of it.
static func firm(r:Dictionary,c:Dictionary,w:Dictionary)->bool:
	var others={}
	for k in range(0,r.pts.size(),3):
		var p:Vector2=r.pts[k]
		var high_=false
		for d in r.decks:if k>=d.x and k<=d.y:high_=true
		var away=beside(w,c.arc,p)[0]>VERGE+4.
		if L.wet(p)<(9. if away else 5.) and not high_:return false
		if away and L.base_height(p)-r.hs[k]>(17. if not high_ else -1.2):return false
		var cell=Vector2i((p/L.CELL).floor())
		if not others.has(cell):
			var list=[]
			for x in range(-1,1):for y in range(-1,1):
				for e in L.trunks_in(cell.x+x,cell.y+y,Rect2(Vector2(cell)*L.CELL,Vector2.ONE*L.CELL).grow(70.)):if e.id!=c.e:list.append(e)
			others[cell]=[list,L.nearest_node(p)]
		var n=others[cell][1]
		if not n.is_empty() and n.size>0 and n.p.distance_to(p)<n.radius+45.:return false
		for e in others[cell][0]:
			for m in e.pts.size()-1:
				if e.pts[m].distance_squared_to(p)>3600.:continue
				if Geometry2D.get_closest_point_to_segment(p,e.pts[m],e.pts[m+1]).distance_to(p)<24.:return false
	for q in L.camps:if q.distance_to(r.pts[0])<900.:return false
	return true

# Trains need their own way through.
static func railed(j:Dictionary)->bool:
	for r in j.ribbons:
		if r.name=="feeder":continue
		var box=Rect2(r.pts[0],Vector2.ZERO)
		for p in r.pts:box=box.expand(p)
		box=box.grow(34.)
		for t in L.tracks().near(box):
			for k in t.pts.size()-1:
				if not box.has_point(t.pts[k]):continue
				for m in range(0,r.pts.size(),2):
					if r.pts[m].distance_squared_to(t.pts[k])<3600. and Geometry2D.get_closest_point_to_segment(r.pts[m],t.pts[k],t.pts[k+1]).distance_to(r.pts[m])<20.:return true
	return false

# The places of the large ones of a motorway that are in the way of a line. What does not come
# near it is not worked out.
static func sites(w:Dictionary,line:PackedVector2Array)->Array:
	var out=[]
	var box=Rect2(line[0],Vector2.ZERO)
	for p in line:box=box.expand(p)
	if not w.box.intersects(box):return out
	for i in ceili(w.length/WINDOW):
		var close=false
		for k in range(w.arcs.bsearch(1350.+i*WINDOW),w.arcs.bsearch(1350.+(i+1)*WINDOW),6):
			if not close and k<w.pts.size() and box.has_point(w.pts[k]) and L.polyline_distance(line,w.pts[k])<430.:close=true
		if not close:continue
		var j=site(w,i)
		if not j.is_empty() and L.polyline_distance(line,j.p)<350.:out.append(j.p)
	return out

# --- Into the index -----------------------------------------------------------------------

# Everything that reaches into a region of the ground index (L.build_region).
static func enter(r:Vector2i):
	var area=Rect2(Vector2(r)*L.CELL,Vector2.ONE*L.CELL)
	for w in Motorway.near(area.grow(380.)):
		for k in range(0,w.pts.size()-1,PIECE):
			if not box_of(w,k).grow(380.).intersects(area):continue
			for j in plan(w,k):
				for line in j.ribbons:add(line)
			viaducts(w,k)

# Viaducts of the motorway: one ribbon for each stretch.
static func viaducts(w:Dictionary,k:int):
	var lo=w.arcs[k]
	var hi=w.arcs[mini(k+PIECE,w.pts.size()-1)]
	for i in w.get("aloft",[]).size():
		var a=w.aloft[i]
		if a[1]<lo or a[0]>hi:continue
		var id=Vector3i(w.id.x,w.id.y,L.RAMP+(w.id.z-Motorway.FIRST)*200000+199900-i)
		var line=remember(found,[w.id,"aloft",i],func():
			var n=ceili((a[1]-a[0]+8.)/STEP)
			var pts=PackedVector2Array()
			var hs=PackedFloat32Array()
			for m in n+1:
				var x=lerpf(a[0]-4.,a[1]+4.,m/float(n))
				pts.append(spot(w,x)[0])
				hs.append(high(w,x))
			return {"id":id,"pts":pts,"hs":hs,"arcs":arcs_of(pts),"kind":L.PAVING,"half":BROAD,"decks":[Vector2i(0,n)],"from":a[0]-4.,"way":"fast","name":"viaduct","road":w.id})
		add(line)

static func add(line:Dictionary):
	lock.lock()
	var fresh=not done.has(line.id)
	if fresh:
		done[line.id]=numbers.size()
		numbers[numbers.size()]=line
	var number=done[line.id]
	lock.unlock()
	if not fresh:return
	# An ordinary road.
	if line.name=="feeder":
		var hs:PackedFloat32Array=L.ramped(line).hs.duplicate()
		# The road it joins may be on its way up to a railway there.
		var more=L.run_of(L.road_of(line.joins[0])).hs[line.joins[1]]-line.hs[-1]
		var length=line.arcs[-1]
		for k in hs.size():hs[k]+=more*smoothstep(maxf(length*.3,length-180.),length,line.arcs[k])
		L.add_edge({"id":line.id,"pts":line.pts,"hs":hs,"kind":L.PAVING,"arc":0.})
		return
	var n=line.pts.size()
	var free=PackedByteArray()
	free.resize(n)
	for d in line.decks:for k in range(d.x,d.y):free[k]=1
	var run=PackedVector2Array()
	var heights=PackedFloat32Array()
	var arc=0.
	for k in n-1:
		var a:Vector2=line.pts[k]
		var b:Vector2=line.pts[k+1]
		var s=PackedFloat32Array([a.x,a.y,b.x,b.y,line.hs[k],line.hs[k+1],line.half,number,k,0.])
		if free[k]:
			s[9]=1. if k==0 or not free[k-1] else (2. if k==n-2 or not free[k+1] else 0.)
			lock.lock()
			spread(decks,s,a,b,line.half+3.)
			lock.unlock()
		else:
			s[9]=5. if line.way=="one" else (3. if k==0 else (4. if k==n-2 else 0.))
			L.lock.lock()
			spread(L.banks,s,a,b,line.half+18.)
			L.lock.unlock()
			# The ground is painted by the index of the roads.
			if line.name!="over":
				if run.is_empty():
					run.append(a)
					heights.append(line.hs[k])
					arc=line.arcs[k]
				run.append(b)
				heights.append(line.hs[k+1])
		if (free[k] or k==n-2) and not run.is_empty():
			L.add_edge({"id":line.id,"pts":run,"hs":heights,"kind":L.PAVING,"arc":arc})
			run=PackedVector2Array()
			heights=PackedFloat32Array()

static func spread(into:Dictionary,s:PackedFloat32Array,a:Vector2,b:Vector2,margin:float):
	var lo=(Vector2(minf(a.x,b.x),minf(a.y,b.y))-Vector2.ONE*margin)/L.BUCKET
	var hi=(Vector2(maxf(a.x,b.x),maxf(a.y,b.y))+Vector2.ONE*margin)/L.BUCKET
	for x in range(floori(lo.x),floori(hi.x)+1):
		for y_ in range(floori(lo.y),floori(hi.y)+1):
			var key=Vector2i(x,y_)
			if not into.has(key):into[key]=[]
			into[key].append(s)

static func line_of(id:Vector3i)->Dictionary:
	lock.lock()
	var out=numbers[done[id]] if done.has(id) else {}
	lock.unlock()
	return out

# Whether a deck lies over a place or this close beside it.
static func covered(p:Vector2,room:float)->bool:
	return between(p,INF,room)

# Whether another ribbon than this one runs through a place at about this height.
static func shared(p:Vector2,h:float,own:Dictionary)->bool:
	var key=Vector2i(floori(p.x/L.BUCKET),floori(p.y/L.BUCKET))
	for m in [lock,L.lock]:
		m.lock()
		var list=(decks if m==lock else L.banks).get(key)
		m.unlock()
		if list==null:continue
		for s in list:
			var a=Vector2(s[0],s[1])
			var ab=Vector2(s[2],s[3])-a
			var t=clampf((p-a).dot(ab)/maxf(ab.length_squared(),.0001),0.,1.)
			if p.distance_to(a+ab*t)>s[6]-.02 or absf(lerpf(s[4],s[5],t)-h)>1.6:continue
			lock.lock()
			var other=numbers[int(s[7])]
			lock.unlock()
			if other.id!=own.id:return true
	return false

# Whether a deck lies over a place, but lower than this.
static func between(p:Vector2,below:float,room:float)->bool:
	lock.lock()
	var list=decks.get(Vector2i(floori(p.x/L.BUCKET),floori(p.y/L.BUCKET)))
	lock.unlock()
	if list==null:return false
	for s in list:
		var q=Geometry2D.get_closest_point_to_segment(p,Vector2(s[0],s[1]),Vector2(s[2],s[3]))
		if p.distance_to(q)<s[6]+room and minf(s[4],s[5])<below:return true
	return false

# Loops that wind over themselves.
static func stacked(line:Dictionary)->bool:
	return line.get("turns",0)>0

# Pieces that begin in or near a rectangle, each with its line: [[line, k]]. from: decks or
# L.banks.
static func within(area:Rect2,from:Dictionary)->Array:
	var out=[]
	var seen={}
	var guard=lock if is_same(from,decks) else L.lock
	guard.lock()
	for x in range(floori(area.position.x/L.BUCKET),floori(area.end.x/L.BUCKET)+1):
		for y_ in range(floori(area.position.y/L.BUCKET),floori(area.end.y/L.BUCKET)+1):
			for s in from.get(Vector2i(x,y_),[]):seen[Vector2i(int(s[7]),int(s[8]))]=s
	guard.unlock()
	lock.lock()
	for q in seen:out.append([numbers[q.x],q.y])
	lock.unlock()
	return out
