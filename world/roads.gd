extends RefCounted
const Fleet=preload("res://world/fleet.gd")
const Story=preload("res://world/aftermath.gd")
# Road furniture built per chunk from the road segments that cross it: bridges where a
# road crosses a lake or the sea, painted lines, crossings and manholes on paved
# streets, and the signs at town limits. Pieces are owned by the chunk holding their
# start point, at fixed arc-length steps, so neighbouring chunks never double them.
const L=preload("res://world/land.gd")
const Decay=preload("res://world/decay.gd")
const Sign=preload("res://world/sign.gd")
const Identity=preload("res://world/identity.gd")
const Batch=preload("res://world/batch.gd")
const Street=preload("res://world/street.gd")
const Props=preload("res://world/props.gd")

const STEP:=3.
const RAIL:=L.BRIDGE_HALF+.25

# A box from A to B (top centre points), sloping with the road.
static func beam(b,a:Vector3,c:Vector3,half:float,thick:float,col:Color):
	var z=(c-a).normalized()
	var x=Vector3(z.z,0,-z.x).normalized()
	var y=z.cross(x)
	b.box((a+c)*.5-y*thick*.5,Vector3(half*2.,thick,a.distance_to(c)+.02),col,Basis(x,y,z))

# Point on an edge at an arc length, from the segments around the chunk; with the
# left normal there. Both neighbouring pieces ask for the same arc at a joint, so the
# deck and rails meet without gaps on bends.
static func along(segs:Array,arc:float)->Array:
	var best=null
	for s in segs:
		var a=Vector2(s[0],s[1])
		var e=Vector2(s[2],s[3])
		var length=a.distance_to(e)
		if length<.01:continue
		var over=maxf(s[7]-arc,arc-(s[7]+length))
		if best==null or over<best[0]:best=[over,s,a,(e-a)/length]
	var dir:Vector2=best[3]
	var p:Vector2=best[2]+dir*(arc-best[1][7])
	# At a joint the normal bisects both directions.
	var other=null
	for s in segs:
		if s==best[1]:continue
		var a=Vector2(s[0],s[1])
		var e=Vector2(s[2],s[3])
		if a.distance_to(p)<.05 or e.distance_to(p)<.05:other=(e-a).normalized()
	var mid=dir if other==null else (dir+other).normalized()
	var normal=Vector2(-mid.y,mid.x)
	if other!=null:normal/=maxf(mid.dot(dir),.7)
	return [p,normal]

# Box-like slab from four top corners (left/right at start and end), thick downward.
static func slab(b,l0:Vector3,r0:Vector3,l1:Vector3,r1:Vector3,thick:float,col:Color):
	var d=Vector3(0,thick,0)
	var c=(l0+r0+l1+r1)*.25-d*.5
	var face=func(a:Vector3,e:Vector3,f:Vector3,g:Vector3,shade:float):
		var n=(e-a).cross(f-a)
		var mid=(a+e+f+g)*.25
		if n.dot(mid-c)<0.:b.quad(g,f,e,a,col*shade)
		else:b.quad(a,e,f,g,col*shade)
	face.call(l0,r0,r1,l1,1.)
	face.call(l0-d,l1-d,r1-d,r0-d,.7)
	face.call(l0,l1,l1-d,l0-d,.85)
	face.call(r0,r0-d,r1-d,r1,.85)
	face.call(l0,l0-d,r0-d,r0,.85)
	face.call(l1,r1,r1-d,l1-d,.85)

static func bridges(chunk):
	var edges={}
	for s in chunk.road_segments():
		if s[8]!=0. or s[12]>1.:continue
		var id=Vector3i(int(s[9]),int(s[10]),int(s[11]))
		edges.get_or_add(id,[]).append(s)
	chunk.shadow.tag=Vector2(5.,.3)
	for id in edges:
		var segs=edges[id]
		var lo=INF
		var hi=-INF
		for s in segs:
			lo=minf(lo,s[7])
			hi=maxf(hi,s[7]+Vector2(s[0],s[1]).distance_to(Vector2(s[2],s[3])))
		var timber=int(segs[0][6])==L.DIRT
		var deck=Color("6b5038") if timber else Color("a9a59c")
		var rail=Color("5a4330") if timber else Color("8a9096")
		var far_end=roundi(edge_length(id)/STEP)-128
		var t=ceilf(lo/STEP)*STEP
		while t<hi:
			var n=int(roundf(t/STEP))
			var start=along(segs,t)
			var finish=along(segs,minf(t+STEP,hi))
			t+=STEP
			var p:Vector2=start[0]
			var q:Vector2=finish[0]
			if not chunk.inside(p):continue
			if n==128 or (far_end>145 and n==far_end):Fleet.queue(chunk,p,(q-p).normalized(),id)
			if not (L.on_bridge(p) or L.on_bridge(q)):continue
			if p.distance_to(q)<.05:continue
			var dir=(q-p).normalized()
			if n%8==0:Story.jam(chunk,p,dir,id)
			var side=-dir.orthogonal()
			var b=chunk.shadow
			b.chill=chunk.near(p)[2]
			var hp=L.y(p)+.03
			var hq=L.y(q)+.03
			var edge=func(c:Vector2,normal:Vector2,off:float,h:float)->Vector3:
				var w=c+normal*off
				return Vector3(w.x,h,w.y)
			var half=L.BRIDGE_HALF+.4
			slab(b,edge.call(p,start[1],half,hp),edge.call(p,start[1],-half,hp),edge.call(q,finish[1],half,hq),edge.call(q,finish[1],-half,hq),.45 if timber else .6,deck)
			if timber:
				for k in 3:
					var f=(k+.5)/3.
					var c=p.lerp(q,f)
					var h=lerpf(hp,hq,f)+.02
					var nrm=start[1].lerp(finish[1],f)
					var w=dir*.12
					slab(b,edge.call(c-w,nrm,half-.05,h),edge.call(c-w,nrm,-half+.05,h),edge.call(c+w,nrm,half-.05,h),edge.call(c+w,nrm,-half+.05,h),.03,deck*.8)
			# Kerbs, posts and the hand rail on both sides.
			for sg in [-1.,1.]:
				var post=edge.call(p,start[1],sg*RAIL,hp)
				var post_end=edge.call(q,finish[1],sg*RAIL,hq)
				if not timber:
					var k0=L.BRIDGE_HALF-.2
					var k1=L.BRIDGE_HALF+.4
					slab(b,edge.call(p,start[1],sg*k0,hp+.24),edge.call(p,start[1],sg*k1,hp+.24),edge.call(q,finish[1],sg*k0,hq+.24),edge.call(q,finish[1],sg*k1,hq+.24),.24,deck*.92)
				b.box(post+Vector3(0,.55,0),Vector3(.14,1.1,.14),rail)
				for y in [[1.05,.06,.08],[.6,.04,.05]]:
					var u=Vector3(0,y[0],0)
					var o=Vector3(side.x,0,side.y)*y[1]
					slab(b,post+u-o,post+u+o,post_end+u-o,post_end+u+o,y[2],rail)
				for k in 2:
					var w=p.lerp(q,k*.5)+start[1].lerp(finish[1],k*.5)*sg*RAIL
					chunk.solids.append(Vector3(w.x,w.y,.28))
			var top=Vector3(p.x,hp,p.y)
			# Piers down into the water every 12 m.
			if n%4==0:
				var low=minf(L.base_height(p),0.)-2.5
				if timber:
					for x in [-3.,-1.,1.,3.]:
						var c=top+Vector3(side.x,0,side.y)*x
						b.rod(Vector3(c.x,low,c.z),c-Vector3(0,.4,0),.22,Color("4a3826"),6)
				else:
					var c=top-Vector3(0,.6,0)
					var across=Vector3(side.x,0,side.y)
					for x in [-2.4,2.4]:
						var foot=c+across*x
						b.box(Vector3(foot.x,(c.y+low)*.5,foot.z),Vector3(1.,c.y-low,1.),deck*.85)
					beam(b,c-across*L.BRIDGE_HALF,c+across*L.BRIDGE_HALF,.7,.5,deck*.8)

	chunk.shadow.tag=Vector2.ZERO

# --- Paint on paved roads --------------------------------------------------------------

const PAINT:=Color("dcd8cc")

# Flat painted quad lying on the road: centre, half extent along u and across v.
static func decal(b,c:Vector2,u:Vector2,v:Vector2,col:Color,lift:=.035):
	var h0=L.y(c-u)+lift
	var h1=L.y(c+u)+lift
	var at=func(su:float,sv:float)->Vector3:
		var q=c+u*su+v*sv
		return Vector3(q.x,h0 if su<0. else h1,q.y)
	var a=at.call(-1.,1.)
	var e=at.call(1.,1.)
	var f=at.call(1.,-1.)
	var g=at.call(-1.,-1.)
	if (e-a).cross(f-a).y<0.:b.quad(g,f,e,a,col)
	else:b.quad(a,e,f,g,col)

# Where paved roads cross, from the segments around the chunk.
static func crossings(chunk,paved:Array,dirs:=[])->Array:
	var out=[]
	for i in paved.size():
		var s=paved[i]
		var a=Vector2(s[0],s[1])
		var ab=Vector2(s[2],s[3])-a
		for j in range(i+1,paved.size()):
			var o=paved[j]
			var c=Vector2(o[0],o[1])
			var cd=Vector2(o[2],o[3])-c
			var den=ab.cross(cd)
			if absf(den)<.3*ab.length()*cd.length():continue
			var t=(c-a).cross(cd)/den
			var w=(c-a).cross(ab)/den
			if t<-.02 or t>1.02 or w<-.02 or w>1.02:continue
			var x=a+ab*t
			var known=false
			for k in out:
				if k.distance_to(x)<3.:known=true
			if not known and arms(paved,x)>2:
				out.append(x)
				dirs.append([ab.normalized(),cd.normalized()])
	return out

# Streets leaving a point. Two is a bend in the road, not a junction.
static func arms(paved:Array,x:Vector2)->int:
	var out=[]
	for s in paved:
		var a=Vector2(s[0],s[1])
		var e=Vector2(s[2],s[3])
		var ab=e-a
		var q=a+ab*clampf((x-a).dot(ab)/maxf(ab.length_squared(),.0001),0.,1.)
		if q.distance_to(x)>1.:continue
		for tip in [a,e]:
			if tip.distance_to(x)<2.:continue
			var dir=(tip-x).normalized()
			if out.all(func(d):return d.dot(dir)<.95):out.append(dir)
	return out.size()

static func markings(chunk):
	var paved=[]
	for s in chunk.road_segments():
		if int(s[6])==L.PAVING and s[12]<=1.:paved.append(s)
	if paved.is_empty():return
	var b=chunk.flat
	var old=b.tag
	b.tag=Vector2(5.,.2)
	var dirs=[]
	var junctions=crossings(chunk,paved,dirs)
	var wear=Decay.condition_at(chunk.origin+Vector2.ONE*32.)
	var paint=PAINT.lerp(Color("5a5a5c"),wear*.45)
	for s in paved:
		var a=Vector2(s[0],s[1])
		var e=Vector2(s[2],s[3])
		var length=a.distance_to(e)
		if length<.01:continue
		var dir=(e-a)/length
		var side=dir.orthogonal()
		var arc=s[7]
		var town=s[8]!=0.
		var wide=1./s[12]
		# Dashed centre line, 3 m in every 8; faded dashes drop out with neglect.
		var t=ceilf(arc/8.)*8.
		while t<arc+length:
			var p=a+dir*(t-arc+1.5)
			var n=int(roundf(t/8.))
			t+=8.
			if not chunk.inside(p):continue
			if L.hash2(n,int(s[9]*31.+s[10]*7.+s[11]),900)<wear*.5:continue
			var near=false
			for x in junctions:
				if x.distance_to(p)<(10. if wide<1.1 else 13.):near=true
			if near:continue
			b.chill=chunk.near(p)[2]
			# Two lanes each way on an avenue, a double line between them.
			if wide>1.1:
				for sg in [-1.,1.]:
					decal(b,p+side*sg*.16,dir*4.,side*.06,paint)
					decal(b,p+side*sg*3.5,dir*1.5,side*.06,paint*.95)
			else:decal(b,p,dir*1.5,side*.07,paint)
			# Edge lines on the paved stretch of a through road.
			if not town:
				for sg in [-1.,1.]:decal(b,p+side*sg*3.7,dir*4.,side*.06,paint*.95)
		# Manholes and kerb drains at hashed spots.
		t=ceilf(arc/23.)*23.
		while t<arc+length:
			var n=int(roundf(t/23.))
			var p=a+dir*(t-arc)
			t+=23.
			if not chunk.inside(p):continue
			var roll=L.hash2(n,int(s[9]*13.+s[10]*5.+s[11]),901)
			b.chill=chunk.near(p)[2]
			if roll<.35:
				var q=p+side*(1.6 if roll<.17 else -1.6)
				var open=L.hash2(n,int(s[10]),902)<wear*.25
				decal(b,q,dir*.42,side*.42,Color("3c3b38"),.03)
				decal(b,q,dir*.34,side*.34,Color("0e0d0c") if open else Color("4a4844"),.04)
			elif roll<.6 and town:
				var q=p+side*(3.9 if roll<.48 else -3.9)*wide
				decal(b,q,dir*.45,side*.18,Color("2a2a28"),.04)
	# Zebra crossings on every arm of a crossing, 8 m out.
	var placed=[]
	for x in junctions:
		for s in paved:
			var a=Vector2(s[0],s[1])
			var ab=Vector2(s[2],s[3])-a
			var dir=ab.normalized()
			var q=a+ab*clampf((x-a).dot(ab)/maxf(ab.length_squared(),.0001),0.,1.)
			if q.distance_to(x)>1.:continue
			var out=8.
			for o in paved:
				if o[12]<1. and absf(Vector2(o[2]-o[0],o[3]-o[1]).normalized().dot(dir))<.5 and Geometry2D.get_closest_point_to_segment(x,Vector2(o[0],o[1]),Vector2(o[2],o[3])).distance_to(x)<1.:out=11.6
			for sg in [-1.,1.]:
				var c=x+dir*sg*out
				if not chunk.inside(c):continue
				var twice=false
				for o in placed:
					if o.distance_to(c)<5.5:twice=true
				if twice:continue
				placed.append(c)
				var road=L.road_at(c)
				if absf(road[0])>.8 or absf(Vector2(road[4],road[5]).dot(dir))<.95:continue
				b.chill=chunk.near(c)[2]
				var side=dir.orthogonal()
				var bars=8 if s[12]==1. else 14
				for k in bars:
					var off=k-(bars-1)*.5
					if L.hash2(int(c.x*3.)+k,int(c.y*3.),903)<wear*.35:continue
					decal(b,c+side*off,dir*1.4,side*.24,paint)
	b.tag=old
	# Dead traffic lights on two opposite corners of each crossing.
	for n in junctions.size():
		var x=junctions[n]
		var u=dirs[n][0]
		var v=dirs[n][1]
		for sg in [-1.,1.]:
			var spot=x+(u*sg+v*sg).normalized()*7.6
			if absf(L.road_at(spot)[0])<4.7:spot=x+(u*sg+v*sg).normalized()*12.
			if not chunk.inside(spot) or absf(L.road_at(spot)[0])<4.7 or chunk.on_forecourt(spot):continue
			chunk.props.append(traffic_light(spot,-u*sg,-v*sg,wear,chunk.near(spot)[2]))

# --- Town limits -----------------------------------------------------------------------

const ENDS=[Vector2i.ZERO,Vector2i(1,0),Vector2i(0,1),Vector2i(1,1)]
const LIMIT_BLUE:=Color("1f4f8f")

# Name board where each through road enters a town, on the right for drivers coming
# in, with the population below; its back shows the name struck through in red. A
# round 50 limit stands a little further out.
static func town_signs(chunk):
	# Sites just outside: their own chunk builds them, but nothing here may cover them.
	var beyond=[]
	for s in chunk.road_segments():
		if s[8]!=0.:continue
		for site in sites(s):
			var spot:Vector2=site[1]
			var area=Rect2(chunk.origin,Vector2.ONE*chunk.SIZE)
			if area.grow(12.).has_point(spot):chunk.views.append([spot,4.2 if site[0]=="stop" else 3.])
			if not area.has_point(spot):
				if area.grow(6.).has_point(spot):beyond.append(Vector3(spot.x,spot.y,SPACE[site[0]]))
				continue
			var chill=chunk.near(spot)[2]
			match site[0]:
				"name":
					if not clear(chunk,spot):continue
					chunk.props.append(name_sign(spot,site[2],site[3],chill))
					chunk.forecourts.append(Vector3(spot.x,spot.y,3.))
				"limit":
					if not clear(chunk,spot):continue
					chunk.props.append(limit_sign(spot,site[2],chill))
					chunk.forecourts.append(Vector3(spot.x,spot.y,1.5))
				"stop":
					if not clear_span(chunk,spot,site[4],2.6,5.6):continue
					chunk.props.append(bus_stop(spot,site[2],site[3],chill))
					chunk.forecourts.append(Vector3(spot.x,spot.y,5.))
				"direction":
					if not clear(chunk,spot):continue
					var e=site[4]
					chunk.props.append(direction_sign(spot,site[2],e[0],e[1],e[2],chill))
					chunk.forecourts.append(Vector3(spot.x,spot.y,3.))
	chunk.forecourts.append_array(beyond)

const SPACE={"name":3.,"limit":1.5,"stop":5.,"direction":3.}

# Every sign and stop a through-road segment carries at the limits of the towns at
# its two ends: [kind, spot, yaw, town, extra]. Pure function of the segment, so the
# power line along the road can keep clear of them from any chunk.
static func sites(s)->Array:
	var out=[]
	var a=Vector2(s[0],s[1])
	var e=Vector2(s[2],s[3])
	var start=Vector2i(int(s[9]),int(s[10]))
	for cell in [start,start+ENDS[int(s[11])]]:
		var town=L.node(cell.x,cell.y)
		if town.is_empty() or town.size<1:continue
		var hit=cross(a,e,town,town.radius+12.)
		if hit!=null:
			var inward:Vector2=hit[1]
			var right=-inward.orthogonal()
			var yaw=atan2(inward.x,-inward.y)
			out.append(["name",hit[0]+right*5.6,yaw,town,null])
			out.append(["limit",hit[0]-inward*14.+right*5.2,yaw,town,null])
		hit=cross(a,e,town,town.radius+36.)
		if hit!=null:
			var inward:Vector2=hit[1]
			var right=-inward.orthogonal()
			out.append(["stop",hit[0]+right*7.4,atan2(right.x,-right.y),town,inward])
		hit=cross(a,e,town,town.radius+50.)
		if hit==null:continue
		var dest=start if cell!=start else start+ENDS[int(s[11])]
		var goal=L.node(dest.x,dest.y)
		if goal.is_empty() or goal.size<1:continue
		var inward:Vector2=hit[1]
		# Distance to go along the road, from the arc length where it crosses.
		var total=edge_length(Vector3i(int(s[9]),int(s[10]),int(s[11])))
		var at=s[7]+a.distance_to(hit[0])
		var left=total-at if cell==start else at
		var number=100+int(L.hash2(int(s[9])*4+int(s[11]),int(s[10]),920)*8.)*50+int(L.hash2(int(s[9]),int(s[10])*4+int(s[11]),921)*5.)*10
		out.append(["direction",hit[0]+inward.orthogonal()*5.8,atan2(-inward.x,inward.y),town,[L.upper(goal.name),left,number]])
	return out

# True when a wire from a to b would pass over a sign or a stop.
static func wire_blocked(a:Vector2,b:Vector2)->bool:
	var seen={}
	for p in [a,(a+b)*.5,b]:
		for s in L.segments_near(p):
			if s[8]!=0.:continue
			var key=Vector4(s[0],s[1],s[2],s[3])
			if seen.has(key):continue
			seen[key]=true
			for site in sites(s):
				var q:Vector2=site[1]
				var ab=b-a
				var t=clampf((q-a).dot(ab)/maxf(ab.length_squared(),.0001),0.,1.)
				if q.distance_to(a+ab*t)<(4.5 if site[0]=="stop" else 3.5):return true
	return false

# Where segment a-e crosses the circle of radius r around a town: [point, way in].
static func cross(a:Vector2,e:Vector2,town:Dictionary,r:float):
	var da=a.distance_to(town.p)
	var de=e.distance_to(town.p)
	if (da<r)==(de<r):return null
	return [a.lerp(e,(r-da)/(de-da)),(e-a).normalized()*(1. if de<da else -1.)]

static func clear_span(chunk,p:Vector2,along:Vector2,half:float,road:float)->bool:
	for k in [-1.,0.,1.]:
		var q=p+along*half*k
		if chunk.on_forecourt(q) or absf(L.road_at(q)[0])<road or L.dist(q)<2.:return false
	return true

static var lengths:={}
static var lock:=Mutex.new()
static func edge_length(id:Vector3i)->float:
	lock.lock()
	var hit=lengths.get(id)
	lock.unlock()
	if hit!=null:return hit
	var total=0.
	for e in L.trunks_of(id.x,id.y):
		if e.id!=id:continue
		var pts:PackedVector2Array=e.pts
		for k in pts.size()-1:total+=pts[k].distance_to(pts[k+1])
	lock.lock()
	if lengths.size()>2000:lengths.clear()
	lengths[id]=total
	lock.unlock()
	return total

static func clear(chunk,p:Vector2)->bool:
	return not chunk.on_forecourt(p) and absf(L.road_at(p)[0])>=4.8 and L.dist(p)>2.

static func name_sign(p:Vector2,yaw:float,town:Dictionary,chill:float)->Dictionary:
	var b=Batch.new()
	b.chill=chill
	b.tag=Vector2(5.,.25)
	var name=L.upper(town.name)
	var size=.82
	var scale=.092*size
	var w=maxf(3.82*size,(name.length()*4+3)*scale)
	for x in [-w*.5+.35,w*.5-.35]:b.box(Vector3(x,1.3,0),Vector3(.07,2.6,.07),Color("9aa0a4"))
	b.box(Vector3(0,2.2,0),Vector3(w+.06,.81*size+.06,.05),Color("c8ccd0"))
	b.box(Vector3(0,1.62,0),Vector3(.1,1.2,.03),Color("8e9396"))
	Sign.board(b,0.,2.2,.05,name,size,LIMIT_BLUE)
	var pop="NÜFUS "+str(Identity.of(town).population)
	b.box(Vector3(0,1.62,0),Vector3(maxf(3.82*.6,(pop.length()*4+3)*.092*.6)+.06,.81*.6+.06,.05),Color("c8ccd0"))
	Sign.board(b,0.,1.62,.05,pop,.6,LIMIT_BLUE)
	# The way out: the same name, struck through.
	var back=b.verts.size()
	Sign.board(b,0.,2.2,.05,name,size,LIMIT_BLUE)
	b.box(Vector3(0,2.2,.085),Vector3(w*.98,.07,.01),Color("c0302a"),Basis(Vector3.BACK,.16))
	b.place(back,Vector3.ZERO,Basis(Vector3.UP,PI),Vector3.ZERO)
	b.place(0,Vector3.ZERO,Basis(Vector3.UP,-yaw),L.xyz(p))
	return {"kind":"pole","batch":b,"p":p,"solids":[Vector3(p.x,p.y,minf(w*.4,1.6))],"strength":.8,"sign":"name"}

static func limit_sign(p:Vector2,yaw:float,chill:float)->Dictionary:
	var b=Batch.new()
	b.chill=chill
	b.tag=Vector2(5.,.25)
	b.box(Vector3(0,1.1,0),Vector3(.07,2.2,.07),Color("9aa0a4"))
	b.rod(Vector3(0,2.15,-.04),Vector3(0,2.15,-.02),.36,Color("9aa0a4"),12)
	b.rod(Vector3(0,2.15,-.02),Vector3(0,2.15,.03),.36,Color("c0302a"),12)
	b.box(Vector3(0,2.15,-.06),Vector3(.12,.5,.04),Color("6e7376"))
	b.rod(Vector3(0,2.15,.03),Vector3(0,2.15,.04),.28,Color("ece8e0"),12)
	Sign.text(b,0.,2.15,.045,"50",.07,Color("1a1a1a"))
	b.place(0,Vector3.ZERO,Basis(Vector3.UP,-yaw),L.xyz(p))
	return {"kind":"pole","batch":b,"p":p,"solids":[Vector3(p.x,p.y,.12)],"strength":.4}

# A signal post on a corner, one head toward each road; the lamps have long gone dark
# and some posts lean after a knock.
static func traffic_light(p:Vector2,face_a:Vector2,face_b:Vector2,wear:float,chill:float)->Dictionary:
	var b=Batch.new()
	b.chill=chill
	b.tag=Vector2(5.,.3+.5*wear)
	var grey=Color("4a4e50")
	b.box(Vector3(0,1.7,0),Vector3(.12,3.4,.12),grey)
	for face in [face_a,face_b]:
		var start=b.verts.size()
		b.box(Vector3(0,3.,.2),Vector3(.32,.95,.22),Color("2a2c2d"))
		b.box(Vector3(0,3.5,.24),Vector3(.38,.06,.3),Color("2a2c2d"))
		var lamps=[Color("4a1c18"),Color("4a3a16"),Color("1c3a22")]
		for k in 3:b.rod(Vector3(0,3.3-k*.3,.31),Vector3(0,3.3-k*.3,.33),.1,lamps[k],8)
		var yaw=atan2(-face.x,face.y)
		b.place(start,Vector3.ZERO,Basis(Vector3.UP,-yaw),Vector3.ZERO)
	var lean=L.hash2(int(p.x*7.),int(p.y*7.),905)
	if lean<.3*wear:b.place(0,Vector3.ZERO,Basis(Vector3(face_a.x,0,face_a.y),.25*(lean/.3+.3)),Vector3.ZERO)
	b.place(0,Vector3.ZERO,Basis.IDENTITY,L.xyz(p))
	return {"kind":"pole","batch":b,"p":p,"solids":[Vector3(p.x,p.y,.14)],"strength":.7,"sign":"signal"}

# Blue direction board for drivers leaving: the next town and the distance in km,
# the state road number on a small plate above.
static func direction_sign(p:Vector2,yaw:float,goal:String,metres:float,number:int,chill:float)->Dictionary:
	var b=Batch.new()
	b.chill=chill
	b.tag=Vector2(5.,.25)
	var km=maxf(.1,metres/1000.)
	var text=goal+" "+("%.1f" % km).replace(".",",")
	var size=.8
	var w=maxf(3.82*size,(text.length()*4+3)*.092*size)
	for x in [-w*.5+.35,w*.5-.35]:b.box(Vector3(x,1.35,0),Vector3(.07,2.7,.07),Color("9aa0a4"))
	b.box(Vector3(0,2.05,0),Vector3(w+.06,.81*size+.06,.05),Color("c8ccd0"))
	Sign.board(b,0.,2.05,.05,text,size,LIMIT_BLUE)
	# Galvanised stiffeners and clamps on the back.
	for y in [1.86,2.24]:b.box(Vector3(0,y,-.045),Vector3(w-.2,.07,.04),Color("8e9396"))
	for x in [-w*.5+.35,w*.5-.35]:
		for y in [1.86,2.24]:b.box(Vector3(x,y,-.02),Vector3(.14,.1,.1),Color("6e7376"))
	var road="D-"+str(number)
	b.box(Vector3(0,2.65,0),Vector3(1.5,.42,.05),Color("c8ccd0"))
	Sign.board(b,0.,2.65,.05,road,.48,Color("f2efe6"))
	Sign.text(b,0.,2.65,.075,road,.092*.48,LIMIT_BLUE)
	b.place(0,Vector3.ZERO,Basis(Vector3.UP,-yaw),L.xyz(p))
	return {"kind":"pole","batch":b,"p":p,"solids":[Vector3(p.x,p.y,minf(w*.4,1.6))],"strength":.8,"sign":"direction","face":Vector2(0,1).rotated(yaw)}

# Bus stop at the edge of town: the steel shelter of the bigger places, a whitewashed
# block shelter with the village's name painted on it in the small ones.
static func bus_stop(p:Vector2,yaw:float,town:Dictionary,chill:float)->Dictionary:
	var b=Batch.new()
	b.chill=chill
	var wear=Decay.condition_at(p)
	b.tag=Vector2(1.,0.)
	b.box(Vector3(0,-.3,.2),Vector3(5.2,.72,2.8),Color("9a968e"))
	b.tag=Vector2.ZERO
	if town.size>=2:
		Street.shelter(b)
	else:
		var wall=Color("e6e0d2")*(1.-wear*.15)
		b.tag.x=5.
		b.box(Vector3(0,1.2,-.75),Vector3(4.2,2.4,.22),wall)
		for x in [-2.,2.]:b.box(Vector3(x,1.2,-.1),Vector3(.22,2.4,1.5),wall)
		b.tag.x=0.
		b.box(Vector3(0,2.5,-.05),Vector3(4.7,.18,1.9),Color("8a8478"),Basis(Vector3.RIGHT,-.08))
		b.box(Vector3(0,.45,-.45),Vector3(3.6,.1,.45),Color("7a5d42"))
		b.box(Vector3(0,.22,-.45),Vector3(3.4,.44,.3),wall*.9)
		# The village's name on a fascia board under the front of the roof.
		var name=L.upper(town.name)
		var w=maxf(2.4,(name.length()*4+3)*.065)
		b.box(Vector3(0,2.2,.86),Vector3(w,.5,.06),Color("ece6d6"))
		Sign.text(b,0.,2.2,.895,name,.065,Color("2f4f7a"))
	# The stop sign on its post by the kerb.
	b.box(Vector3(2.9,1.1,.86),Vector3(.07,2.2,.07),Color("9aa0a4"))
	b.box(Vector3(2.9,2.35,.89),Vector3(.05,.3,.03),Color("6e7376"))
	Sign.board(b,2.9,2.35,.95,"DURAK",.45)
	Props.finish_surfaces(b)
	b.wear=minf(wear,.6)
	b.place(0,Vector3.ZERO,Basis(Vector3.UP,-yaw),L.xyz(p))
	var solids=[]
	for x in [-1.9,0.,1.9]:
		var q=p+Vector2(x,-.3).rotated(yaw)
		solids.append(Vector3(q.x,q.y,.75))
	var post=p+Vector2(2.9,.9).rotated(yaw)
	solids.append(Vector3(post.x,post.y,.12))
	return {"kind":"house","plan":"stop","width":2.6,"depth":1.4,"batch":b,"p":p,"solids":solids,"face":Vector2(0,1).rotated(yaw)}
