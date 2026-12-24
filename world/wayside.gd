extends "res://world/relics.gd"
# What stands on and beside the motorways: guard rails, paint, signs for the exits and the
# cities, a toll plaza before each city, a service area every few kilometres, and what the
# last days left on the lanes. In each direction one lane always stays open.
# Everything follows from the road and the metre on it, so every chunk agrees on it.
# Local +X runs along the road, +Z to the right; who drives towards +X keeps to +Z.
const Motorway=preload("res://world/motorway.gd")
const Roads=preload("res://world/roads.gd")
const Station=preload("res://world/station.gd")
const Building=preload("res://world/building.gd")
const Props=preload("res://world/props.gd")
const Flyover=preload("res://world/flyover.gd")
const ASPHALT_EDGE:=9.2
const RIGHT:=6.1
const LEFT:=2.9
const VERGE:=8.5
const GREEN:=Color("1f6b46")
const STEEL:=Color("959c9f")
const CONCRETE:=Color("aaa79d")
# Metres between two places for a vehicle, and how many of them share the lane that is shut.
const SLOT:=26.
const BLOCK:=3
# One service area is looked for in each stretch of this length.
const LEG:=4600.
const OFF:=33.
const TURN:=[Basis(Vector3.UP,PI*.5),Basis(Vector3.UP,-PI*.5)]

static var guard:=Mutex.new()
static var known:={}

# --- Where things are ---------------------------------------------------------------------

# [point, direction] at a metre of the road.
static func spot(w:Dictionary,arc:float)->Array:
	var k=clampi(w.arcs.bsearch(arc)-1,0,w.pts.size()-2)
	var dir=(w.pts[k+1]-w.pts[k]).normalized()
	return [w.pts[k]+dir*(arc-w.arcs[k]),dir]

static func right(dir:Vector2)->Vector2:
	return Vector2(-dir.y,dir.x)

static func remember(key,make:Callable):
	guard.lock()
	var hit=known.get(key)
	guard.unlock()
	if hit!=null:return hit
	hit=make.call()
	guard.lock()
	if known.size()>900:known.clear()
	known[key]=hit
	guard.unlock()
	return hit

# Where other roads cross between two metres: [metre, gap to either side, [[name, metres, side]]].
static func exits(w:Dictionary,lo:float,hi:float)->Array:
	var out=[]
	var many=Motorway.PIECE
	var a=clampi(w.arcs.bsearch(lo)-1,0,w.pts.size()-2)/many
	var b=clampi(w.arcs.bsearch(hi),0,w.pts.size()-2)/many
	for k in range(a,b+1):
		for x in remember([w.id,"x",k],func():return find_exits(w,k*many)):
			if x[0]>=lo and x[0]<=hi:out.append(x)
	return out

static func find_exits(w:Dictionary,k:int)->Array:
	var end=mini(k+Motorway.PIECE,w.pts.size()-1)
	var box=Rect2(w.pts[k],Vector2.ZERO)
	for i in range(k,end+1):box=box.expand(w.pts[i])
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
							var dir=(w.pts[i+1]-w.pts[i]).normalized()
							var goals=[]
							var there=run+p.distance_to(c)
							for s in 2:
								var n=L.node(x,y) if s==0 else L.node(x+(e.id.z&1),y+(e.id.z>>1))
								if n.is_empty() or n.size<1:continue
								goals.append([n.name.to_upper(),there if s==0 else Roads.edge_length(e.id)-there,1. if (n.p-c).dot(right(dir))>0. else -1.])
							out.append([w.arcs[i]+w.pts[i].distance_to(c),9.+6./maxf(.35,absf(dir.cross((q-p)/maxf(d,.01)))),goals])
					run+=d
	return out

# The metres of the toll plazas, from both ends.
static func tolls(w:Dictionary)->Array:
	return remember([w.id,"toll"],func():
		var out=[]
		if w.length<3000.:return out
		for end in 2:
			for k in 40:
				var arc=480.+k*18.
				if end==1:arc=w.length-arc
				if plaza_fits(w,arc):
					out.append(arc)
					break
		return out)

static func plaza_fits(w:Dictionary,arc:float)->bool:
	if not exits(w,arc-75.,arc+75.).is_empty() or Flyover.busy(w,arc,60.):return false
	var c=spot(w,arc)
	for x in [-24.,-12.,0.,12.,24.]:
		var at=spot(w,arc+x)
		if at[1].dot(c[1])<.997:return false
		for z in [-15.,0.,15.]:
			var q=at[0]+right(at[1])*z
			if L.shore_distance(q)<14. or absf(L.y(q)-L.y(c[0]))>1.6:return false
	return true

# The service area of a stretch: [centre, yaw, metre, side], or nothing.
static func service(w:Dictionary,leg:int)->Array:
	return remember([w.id,"rest",leg],func():
		var first=1500. if leg==0 else leg*LEG+500.
		for k in 70:
			var arc=first+k*30.
			if arc>w.length-1500.:break
			for s in ([1.,-1.] if L.hash2(w.id.x*7+leg,w.id.y*5+w.id.z,940)<.5 else [-1.,1.]):
				var at=spot(w,arc)
				var toward=-right(at[1])*s
				var c=at[0]-toward*OFF
				var yaw=atan2(-toward.x,toward.y)
				if absf(L.slope(c).length())<.2 and rest_fits(w,arc,c,yaw):return [c,yaw,arc,s]
		return [])

const LOTS:=[[-9.,-13.,15.,11.],[8.5,-13.,13.,10.],[24.,-12.5,12.8,9.]]
static func rest_fits(w:Dictionary,arc:float,c:Vector2,yaw:float)->bool:
	if not exits(w,arc-70.,arc+70.).is_empty() or Flyover.busy(w,arc,70.):return false
	var h=L.y(c)
	for x in [-33.,-22.,-11.,0.,11.,22.,33.]:
		for z in [-19.,-10.,-3.,4.,12.,21.]:
			var q=c+Vector2(x,z).rotated(yaw)
			if L.dist(q)<8. or absf(L.y(q)-h)>1.9:return false
			var road=L.road_at(q)
			if road[7]==0. and absf(road[0])<14.:return false
			if road[7]>0. and absf(road[0])<5.4:return false
	for o in LOTS:
		var low=INF
		var high=-INF
		for x in [-.5,0.,.5]:
			for z in [-.5,0.,.5]:
				var y=L.y(c+Vector2(o[0]+o[2]*x,o[1]+o[3]*z).rotated(yaw))
				low=minf(low,y)
				high=maxf(high,y)
		if high-low>.9:return false
	return true

# --- Per chunk ----------------------------------------------------------------------------

static func along(chunk):
	var all={}
	for s in chunk.road_segments():
		if not L.fast(int(s[11])):continue
		var id=Vector3i(int(s[9]),int(s[10]),int(s[11]))
		var end=s[7]+Vector2(s[0],s[1]).distance_to(Vector2(s[2],s[3]))
		if all.has(id):all[id]=Vector2(minf(all[id].x,s[7]),maxf(all[id].y,end))
		else:all[id]=Vector2(s[7],end)
	for id in all:
		var w=L.road_of(id)
		var lo:float=all[id].x
		var hi:float=all[id].y
		var gaps=exits(w,lo-40.,hi+40.).filter(func(x):return not Flyover.parted(w,x[0]))
		# Railways cross it too.
		for r in L.tracks().near(Rect2(chunk.origin,Vector2.ONE*chunk.SIZE).grow(60.)):
			for m in r.meets:
				if m[0]==id and m[1]>lo-40. and m[1]<hi+40. and not Flyover.parted(w,m[1]):gaps.append([m[1],7.+5./maxf(.35,m[3]),[]])
		var area=Rect2(chunk.origin,Vector2.ONE*chunk.SIZE)
		# Large things first: the rest keeps clear of them.
		for t in tolls(w):
			if absf(t-(lo+hi)*.5)>(hi-lo)*.5+45.:continue
			var c=spot(w,t)
			for x in [-12.,0.,12.]:
				for z in [-9.,0.,9.]:chunk.forecourts.append(Vector3(c[0].x,c[0].y,0.)+flat(Vector2(x,z).rotated(c[1].angle()),8.))
			if chunk.inside(c[0]):plaza(chunk,w,t,c)
		for leg in range(floori((lo-1600.)/LEG),floori((hi+100.)/LEG)+1):
			if leg<0:continue
			var r=service(w,leg)
			if r.is_empty() or not area.grow(60.).has_point(r[0]):continue
			for x in [-26.,-9.,9.,26.]:
				for z in [-13.,2.,15.]:chunk.forecourts.append(Vector3(r[0].x,r[0].y,0.)+flat(Vector2(x,z).rotated(r[1]),12.5))
			if chunk.inside(r[0]):rest(chunk,r)
		signs(chunk,w,lo,hi)
		rails(chunk,w,lo,hi,gaps)
		paint(chunk,w,lo,hi,gaps)
		wrecks(chunk,w,lo,hi,gaps)

static func flat(v:Vector2,r:float)->Vector3:
	return Vector3(v.x,v.y,r)

static func within(list:Array,arc:float,more:=0.)->bool:
	for x in list:
		if absf(arc-x[0])<x[1]+more:return true
	return false

static func at_toll(w:Dictionary,arc:float,room:float)->bool:
	for t in tolls(w):
		if absf(arc-t)<room:return true
	return false

# --- Rails and paint ----------------------------------------------------------------------

static func rails(chunk,w:Dictionary,lo:float,hi:float,gaps:Array):
	var b=chunk.shadow
	var old=b.tag
	b.tag=Vector2(5.,.5)
	var t=ceilf(lo/4.)*4.
	while t<hi:
		var n=roundi(t/4.)
		var from=spot(w,t)
		t+=4.
		if not chunk.inside(from[0]) or t>w.length-30. or n<8:continue
		var to=spot(w,minf(t,w.length))
		if Flyover.lifted(w,t-2.,2.) or within(gaps,t-2.,2.) or at_toll(w,t-2.,24.) or L.on_bridge(from[0]) or L.on_bridge(to[0]):continue
		b.chill=chunk.near(from[0])[2]
		# Along the middle, but for the places where someone took it or drove through.
		var gone=L.hash2(floori(n/6.),w.id.x*31+w.id.y*7+w.id.z,941)<.16
		if not gone:piece(b,from,to,0.,n,true)
		# At the sides only where it goes down.
		for s in [-1.,1.]:
			var q=from[0]+right(from[1])*s*10.1
			var drop=L.y(from[0])-L.y(from[0]+right(from[1])*s*20.)
			if drop<2.2 or L.hash2(n/5,int(s)+w.id.x,942)<.12 or chunk.on_forecourt(q) or Flyover.on_ramp(q,L.y(q),2.):continue
			piece(b,from,to,s*10.1,n,false)
	# Posts with a reflector, every fifty metres.
	t=ceilf(lo/50.)*50.
	while t<hi:
		var n=roundi(t/50.)
		var at=spot(w,t)
		t+=50.
		if within(gaps,t-50.,3.) or L.on_bridge(at[0]) or Flyover.lifted(w,t-50.,3.):continue
		for s in [-1.,1.]:
			var q=at[0]+right(at[1])*s*9.7
			if not chunk.inside(q) or chunk.on_forecourt(q) or L.hash2(n,int(s)+w.id.y,943)<.3 or Flyover.on_ramp(q,L.y(q),1.2):continue
			chunk.props.append(Props.post(q,chunk.near(q)[2]))
	b.tag=old

# Four metres of guard rail. Where a car went into it long ago it hangs crooked.
static func piece(b,from:Array,to:Array,off:float,n:int,double:bool):
	var a=from[0]+right(from[1])*off
	var c=to[0]+right(to[1])*off
	var start=b.verts.size()
	var bent=L.hash2(n,roundi(off),944)
	var ya=L.y(a)
	var yc=L.y(c)
	var sag=.34*smoothstep(.86,1.,bent)
	var rust=STEEL.lerp(Color("7b4a30"),.15+.6*L.hash2(n/3,roundi(off),945))
	b.box(Vector3(a.x,ya+.36,a.y),Vector3(.12,.76,.12),STEEL*.72)
	var joints=[start]
	for s in ([-1.,1.] if double else [signf(off)*-1.]):
		joints.append(b.verts.size())
		var side=right(from[1])*s*.11
		Roads.beam(b,Vector3(a.x+side.x,ya+.8,a.y+side.y),Vector3(c.x+side.x*(1.+sag*3.),yc+.8-sag,c.y+side.y*(1.+sag*3.)),.035,.31,rust)
	var mid=(a+c)*.5
	b.part(start,"railing",Vector3(mid.x,L.y(mid),mid.y),[[a.x,a.y,.2],[mid.x,mid.y,.2]],.82,joints)

static func paint(chunk,w:Dictionary,lo:float,hi:float,gaps:Array):
	var b=chunk.flat
	var old=b.tag
	b.tag=Vector2(5.,.21)
	var t=ceilf(lo/12.)*12.
	while t<hi:
		var n=roundi(t/12.)
		var at=spot(w,t+6.)
		t+=12.
		if t>w.length or not chunk.inside(at[0]) or L.on_bridge(at[0]) or Flyover.lifted(w,t-6.,6.):continue
		b.chill=chunk.near(at[0])[2]
		var worn=L.forsaken(at[0])
		var side=right(at[1])
		var col=Roads.PAINT.lerp(Roads.ASPHALT,.3+.35*worn)
		var open=within(gaps,t-6.)
		for s in [-1.,1.]:
			if L.hash2(n,int(s)+w.id.x*3,946)>.25+.4*worn:Roads.decal(b,at[0]+side*s*4.5,at[1]*2.,side*.075,col)
			if open:continue
			# The lines at the edges are whole, where grass and frost have left them.
			for x in [1.45,7.85]:
				if L.hash2(n,int(s*x*10.)+w.id.y,947)>.12+.5*worn:Roads.decal(b,at[0]+side*s*x,at[1]*6.,side*.07,col)
	b.tag=old

# --- Signs --------------------------------------------------------------------------------

static func signs(chunk,w:Dictionary,lo:float,hi:float):
	# Before every exit, for those who come from either side.
	for x in exits(w,lo-330.,hi+330.):
		if x[2].is_empty():continue
		var way=230.
		if Flyover.parted(w,x[0]):
			var j=Flyover.built_at(w,x[0])
			# What only passes over or under leads nowhere from here.
			if j.is_empty() or j.ribbons.size()<2:continue
			way=j.reach+64.
		for s in [1.,-1.]:
			exit_board(chunk,w,x[0]-s*way,s,x[2])
	for j in Flyover.large(w,lo-420.,hi+420.):
		var goals=[]
		for f in j.ribbons:
			if f.name!="feeder":continue
			var e=L.road_of(f.joins[0])
			var side=1. if (f.pts[-1]-j.p).dot(right(spot(w,j.arc)[1]))>0. else -1.
			var best=[]
			for q in 2:
				var n=L.node(e.id.x,e.id.y) if q==0 else L.node(e.id.x+(e.id.z&1),e.id.y+(e.id.z>>1))
				if n.is_empty() or n.size<1:continue
				var far=n.p.distance_to(f.pts[-1])*1.08+f.arcs[-1]
				if best.is_empty() or far<best[1]:best=[n.name.to_upper(),far,side]
			if not best.is_empty():goals.append(best)
		if goals.is_empty():continue
		for s in [1.,-1.]:exit_board(chunk,w,j.arc-s*(j.reach+64.),s,goals)
	for leg in range(floori((lo-2300.)/LEG),floori((hi+700.)/LEG)+1):
		if leg<0 or lo>leg*LEG+3400.:continue
		var r=service(w,leg)
		if r.is_empty():continue
		board(chunk,w,r[2]-r[3]*480.,r[3],["DİNLENME TESİSİ","500 M"],LIMIT_BLUE_)
	for t in tolls(w):
		for s in [1.,-1.]:board(chunk,w,t-s*260.,s,["GİŞELER","250 M"],GREEN)
	# Over the road: how far it still is.
	var g=ceilf((lo-1050.)/2600.)*2600.+1050.
	while g<hi:
		var at=spot(w,g)
		if g>900. and g<w.length-900. and chunk.inside(at[0]) and exits(w,g-30.,g+30.).is_empty() and not Flyover.busy(w,g,24.) and not L.on_bridge(at[0]) and not chunk.on_forecourt(at[0]):gantry(chunk,w,g,at)
		g+=2600.

const LIMIT_BLUE_:=Color("1f4f8f")

static func km(metres:float)->String:
	return ("%.1f"%maxf(.1,metres/1000.)).replace(".",",") if metres<9950. else str(roundi(metres/1000.))

static func exit_board(chunk,w:Dictionary,arc:float,s:float,goals:Array):
	var lines=[]
	for g in goals:
		# What lies to the right of the road is to the left of who comes the other way.
		var to_right=g[2]*s>0.
		lines.append((g[0]+" "+km(g[1])+" >") if to_right else ("< "+g[0]+" "+km(g[1])))
	board(chunk,w,arc,s,lines,GREEN)

# A board beside the road for who drives towards s.
static func board(chunk,w:Dictionary,arc:float,s:float,lines:Array,col:Color):
	if arc<40. or arc>w.length-40.:return
	var at=spot(w,arc)
	var q=at[0]+right(at[1])*s*13.2
	if not Rect2(chunk.origin,Vector2.ONE*chunk.SIZE).grow(8.).has_point(q) or L.dist(q)<3. or absf(L.road_at(q)[0])<5.4 or Flyover.lifted(w,arc,12.) or Flyover.on_ramp(q,L.y(q),2.6):return
	if chunk.on_forecourt(q):return
	chunk.forecourts.append(Vector3(q.x,q.y,3.4))
	chunk.views.append([q,3.6])
	if not chunk.inside(q):return
	var o=new(chunk,q,at[1].angle())
	o.b.tag=Vector2(5.,.3)
	var from=o.b.verts.size()
	var size=1.05
	var scale=.092*size
	var long=0
	for l in lines:long=maxi(long,l.length())
	var wide=maxf(3.4,(long*4+3)*scale)
	var tall=.86*lines.size()+.2
	for x in [-wide*.36,wide*.36]:o.box(x,1.5,0.,.12,3.,.12,STEEL*.85)
	o.box(0.,2.35+tall*.5,.07,wide+.14,tall+.14,.05,Color("d5d8d4"))
	Sign.panel(o.b,0.,2.35+tall*.5,.1,wide,tall,col)
	for k in lines.size():Sign.text(o.b,0.,2.35+tall-.53-k*.86,.12,lines[k],scale,IVORY)
	# Turned to face who comes; some have begun to lean.
	var lean=Basis(Vector3.BACK,(L.hash2(roundi(q.x),roundi(q.y),948)-.5)*.14)
	o.b.place(from,Vector3.ZERO,TURN[1 if s>0. else 0]*lean,Vector3.ZERO)
	o.loose(from,"post",0,0,[[0.,-wide*.36,.2],[0.,wide*.36,.2]],3.)
	o.finish()

# A bridge of steel across all lanes with the names of the cities it leads to.
static func gantry(chunk,w:Dictionary,arc:float,at:Array):
	var o=new(chunk,at[0],at[1].angle())
	o.b.tag=Vector2(5.,.45)
	var torn=L.hash2(roundi(arc),w.id.x*5+w.id.y,949)
	for z in [-11.4,11.4]:
		var foot=L.y(at[0]+Vector2(0,z).rotated(at[1].angle()))-o.base
		o.box(0,(foot+6.1)*.5,z,.34,6.1-foot,.34,STEEL*.8)
		o.box(0,foot+.2,z,.9,.5,.9,CONCRETE)
		o.hit(0,z,.45,6.)
	for y in [5.75,6.45]:
		for x in [-.35,.35]:o.box(x,y,0,.1,.1,23.1,STEEL*.78)
	for k in 16:
		var z=-10.9+k*1.45
		o.b.rod(Vector3(-.35,5.75 if k%2 else 6.45,z),Vector3(-.35,6.45 if k%2 else 5.75,z+1.45),.035,STEEL*.7,3)
	for s in [1.,-1.]:
		if (torn<.2 and s>0.) or (torn>.85 and s<0.):continue
		var from=o.b.verts.size()
		var goal=w.to if s>0. else w.from
		var left=w.length-arc if s>0. else arc
		var name=goal.name.to_upper()
		var text=name+" "+km(left)
		var scale=minf(.13,7.6/(text.length()*4+3))
		var wide=(text.length()*4+3)*scale
		Sign.panel(o.b,0.,0.,.04,wide+.12,1.42,Color("d5d8d4"))
		Sign.panel(o.b,0.,0.,.06,wide,1.3,GREEN)
		o.box(0,0,0,wide,1.36,.06,STEEL*.7)
		Sign.text(o.b,0.,0.,.09,text,scale,IVORY)
		var hang=Basis(Vector3.BACK,.13 if L.hash2(roundi(arc),int(s),950)<.3 else 0.)
		o.b.place(from,Vector3.ZERO,TURN[1 if s>0. else 0]*hang,Vector3(-s*.45,6.05,s*5.2))
	o.finish()

# --- Toll plaza ---------------------------------------------------------------------------

static func plaza(chunk,w:Dictionary,arc:float,at:Array):
	var rng=RandomNumberGenerator.new()
	rng.seed=hash(w.id)^roundi(arc)^L.SEED
	var yaw:float=at[1].angle()
	# Beside it the motorway police, or the breakdown service.
	var side=1. if rng.randf()<.5 else -1.
	for s in [side,-side]:
		var q=at[0]+Vector2(0,s*22.).rotated(yaw)
		var flat_=true
		for x in [-7.,0.,7.]:
			for z in [-6.,0.,6.]:
				var p=q+Vector2(x,z).rotated(yaw)
				flat_=flat_ and absf(L.y(p)-L.y(q))<.8 and L.dist(p)>6. and (L.road_at(p)[7]>0. or absf(L.road_at(p)[0])>9.)
		if not flat_:continue
		var home=Building.civic(rng,"police",12.,9.) if rng.randf()<.6 else Building.hall(rng,"garage",12.8,9.)
		home.floors=1
		chunk.props.append(Building.raise(home,q,yaw+(PI if s>0. else 0.),chunk.near(q)[2]))
		chunk.forecourts.append(Vector3(q.x,q.y,9.5))
		break
	Fleet.park(chunk,at[0]+Vector2(-16.,side*11.3).rotated(yaw),yaw+.1,"police" if rng.randf()<.7 else "tow",.7)
	var o=new(chunk,at[0],yaw)
	o.b.tag=Vector2(5.,.4)
	var paint=Color("d9d6cb")
	var fallen=rng.randf()<.3
	for z in [-9.7,-4.5,0.,4.5,9.7]:
		# An island of concrete with a booth, its nose painted.
		o.box(0,.14,z,13.,.34,1.05,CONCRETE)
		for e in [-1.,1.]:
			for k in 3:o.box(e*(6.55+k*.02),.2,z-.35+k*.35,.06,.26,.17,GOLD if k%2==0 else INK)
			var from=o.b.verts.size()
			o.b.rod(Vector3(e*5.6,.3,z),Vector3(e*5.6,1.2,z),.16,GOLD*.9,7)
			o.loose(from,"post",e*5.6,z,[[e*5.6,z,.2]],1.2)
		var box_=Color("8fa3a8") if absf(z)<5. else Color("9d9a8c")
		o.box(0,.85,z,2.5,1.1,1.02,box_)
		o.box(0,1.86,z,2.36,.94,.92,GLASS)
		for x in [-1.18,1.18]:
			for d in [-.46,.46]:o.box(x,1.86,z+d,.1,.96,.1,box_)
		o.box(0,2.44,z,2.8,.22,1.3,box_*1.1)
		for k in 5:o.hit(-5.+k*2.5,z,.62,2.4)
		for x in [-3.3,3.3]:o.box(x,3.,z,.3,5.5,.3,paint*.85)
	# The arms: raised, down, or broken off by those who did not stop.
	for z in [-7.1,-2.25,2.25,7.1]:
		var s=signf(z)
		var x=s*2.2
		var root=z-1.6
		o.box(x,.75,root,.34,1.,.34,GOLD)
		var state=rng.randf()
		if state<.45:
			for k in 4:o.box(x,1.35+k*.72,root+.05+k*.1,.08,.72,.1,RED if k%2 else IVORY,Basis(Vector3.RIGHT,.14))
		elif state<.8:
			var from=o.b.verts.size()
			for k in 3:o.box(x+rng.randf_range(-.5,.9)*k,.07,root+.7+k*.75,.1,.08,.8,RED if k%2 else IVORY,Basis(Vector3.UP,rng.randf_range(-.8,.8)))
			o.loose(from,"light",x,z,[],.2)
		else:
			var from=o.b.verts.size()
			for k in 4:o.box(x,1.05,root+.45+k*.75,.08,.1,.76,RED if k%2 else IVORY)
			o.loose(from,"light",x,z,[[x,root+.8,.12],[x,root+1.9,.12],[x,root+2.9,.12]],1.15)
	# The roof over all of it.
	var roof=o.b.verts.size()
	o.box(0,5.95,0,9.4,.42,24.,paint)
	o.box(0,6.18,0,9.,.06,23.6,Color("8b8c86"))
	for s in [1.,-1.]:
		var face=o.b.verts.size()
		Sign.panel(o.b,0.,0.,.02,24.,.86,GREEN)
		for k in [-7.6,7.6]:Sign.text(o.b,k,0.,.05,"GİŞELER",.12,IVORY)
		Sign.text(o.b,0.,0.,.05,(w.from if arc<w.length*.5 else w.to).name.to_upper(),.12,IVORY)
		o.b.place(face,Vector3.ZERO,TURN[1 if s>0. else 0],Vector3(-s*4.74,5.95,0))
		# Over each lane a light that says whether it is open.
		for z in [-7.1,-2.25,2.25,7.1]:o.box(-s*4.78,5.35,z,.1,.36,.36,INK)
	if fallen:
		# One end of the roof has come down on its pillars.
		o.b.place(roof,Vector3(0,5.7,-4.),Basis(Vector3.RIGHT,-.05),Vector3(0,5.7,-4.))
		o.b.tag=Vector2(5.,.7)
	for k in 14:
		var from=o.b.verts.size()
		var q=Vector2(rng.randf_range(-9.,9.),rng.randf_range(-9.,9.))
		o.box(q.x,.05,q.y,rng.randf_range(.2,.5),.05,rng.randf_range(.2,.4),Color("cfc8b5") if k%2 else INK,Basis(Vector3.UP,rng.randf()*TAU))
	o.finish()

# --- Service area -------------------------------------------------------------------------

static func rest(chunk,r:Array):
	var c:Vector2=r[0]
	var yaw:float=r[1]
	var rng=RandomNumberGenerator.new()
	rng.seed=hash(Vector2i(c.round()))^L.SEED^951
	var chill=chunk.near(c)[2]
	var g=chunk.shadow
	var old=g.tag
	g.chill=chill
	g.tag=Vector2(5.,.2)
	var ground=g.verts.size()
	var h=L.y(c)
	var top=Station.apron(g,c,yaw,h,Rect2(-34.,-7.,68.,30.6),Rect2(),Color("6f7076"),3.)
	# Bays in worn paint, oil, and what grows through the joints.
	for k in 13:
		var x=-13.+k*3.
		g.box(Vector3(x,top.call(x,-3.4)+.012,-3.4),Vector3(.1,.02,4.6),Color("b7b4a8"))
	for k in 9:
		var x=rng.randf_range(-14.,31.)
		var z=rng.randf_range(-4.,18.)
		g.box(Vector3(x,top.call(x,z)+.01,z),Vector3(rng.randf_range(.8,2.),.012,rng.randf_range(.6,1.6)),Color("3d3b3a"))
	g.tag.x=Flora.LAWN
	for k in 46:
		var x=rng.randf_range(-33.,33.)
		var z=rng.randf_range(-6.5,22.)
		g.box(Vector3(x,top.call(x,z)+.12,z),Vector3(.35,.25+rng.randf()*.5,.35),Color("5d7a3c")*rng.randf_range(.75,1.1),Basis(Vector3.UP,rng.randf()*3.))
	g.tag=old
	g.place(ground,Vector3.ZERO,Basis(Vector3.UP,-yaw),Vector3(c.x,h-.07,c.y))
	# Two floors: a café and a shop below, rooms for the night above.
	var homes=[Building.flats(rng,15.,11.,2,1.,false,false),Building.hall(rng,"market",13.,10.),Building.hall(rng,"garage",12.8,9.)]
	homes[0].shops=["KAFE","BAKKAL"]
	homes[0].h0=3.5
	for k in 3:
		if k==2 and rng.randf()<.4:continue
		var q=c+Vector2(LOTS[k][0],LOTS[k][1]).rotated(yaw)
		chunk.props.append(Building.raise(homes[k],q,yaw,chill))
	var pumps=c+Vector2(-23.,14.6).rotated(yaw)
	chunk.props.append(Station.build(chunk,rng,[pumps,yaw,["standard","standard","rusted","burned"][rng.randi_range(0,3)]],chill))
	# Lorries that never went on, side by side, and cars before the doors.
	for k in 4:
		if rng.randf()<.75:Fleet.park(chunk,c+Vector2(12.+k*4.6,11.+rng.randf_range(-.6,.6)).rotated(yaw),yaw+PI*.5+rng.randf_range(-.04,.04)+(PI if k==2 else 0.),["semi","truck","semi","tow"][k],rng.randf_range(.6,.85),.1)
	if rng.randf()<.7:Fleet.park(chunk,c+Vector2(-3.,6.).rotated(yaw),yaw+.1,"city" if rng.randf()<.7 else "camper",.75,.1)
	var wear=maxf(.62,Decay.condition_at(c))
	for k in 10:
		if rng.randf()<.42:car_at(chunk,rng,c+Vector2(-11.5+k*3.,-3.3).rotated(yaw),yaw+PI*.5+rng.randf_range(-.08,.08)+(PI if rng.randf()<.3 else 0.),wear,["open","","","front"][rng.randi_range(0,3)])
	for x in [-14.,4.,30.]:
		var q=c+Vector2(x,2.2).rotated(yaw)
		chunk.props.append(Props.lamp(q,chill))
	# Tables under the trees at the end, and what people put down there.
	var o=new(chunk,c,yaw)
	o.b.tag=Vector2(5.,.7)
	for k in 3:
		var x=-31.+k*5.
		var y=L.y(c+Vector2(x,-12.).rotated(yaw))-o.base
		var from=o.b.verts.size()
		o.box(x,y+.74,-12.,1.9,.09,.85,WOOD*.85)
		for s in [-1.,1.]:
			o.box(x,y+.42,-12.+s*.85,1.9,.08,.32,WOOD*.8)
			o.box(x+s*.7,y+.37,-12.,.1,.74,1.7,WOOD*.6)
		o.loose(from,"seat",x,-12.,[[x-.6,-12.,.7],[x+.6,-12.,.7]],.8)
	o.finish()
	o=new(chunk,c+Vector2(2.,-5.4).rotated(yaw),yaw)
	o.b.tag.y=.7
	o.trail(rng,-6.,7)
	o.finish()
	for k in 2:
		var q=c+Vector2(-33.+k*9.,-16.5).rotated(yaw)
		if not chunk.hides_view(q) and chunk.inside(q):chunk.street_tree(q,rng.randf_range(7.,10.),chill)

# --- What stands on the lanes ---------------------------------------------------------------

# How likely a place on the road is taken: thick before the cities and the tolls, and here and
# there on the way where one thing stopped everything behind it.
static func crowd(w:Dictionary,arc:float)->float:
	var out=.13
	var end=minf(arc,w.length-arc)
	out+=.3*exp(-end/700.)
	for t in tolls(w):out+=.45*exp(-absf(arc-t)/70.)
	out+=.6*smoothstep(.9,.95,L.hash2(floori(arc/180.),w.id.x*13+w.id.y*3+w.id.z,952))
	return minf(out,.8)

static func wrecks(chunk,w:Dictionary,lo:float,hi:float,gaps:Array):
	var t=ceilf((lo+.01)/SLOT)*SLOT
	while t<hi:
		var n=roundi(t/SLOT)
		var arc=t
		t+=SLOT
		if arc<70. or arc>w.length-70.:continue
		for s in [1.,-1.]:
			var rng=RandomNumberGenerator.new()
			rng.seed=hash(Vector4i(w.id.x*7+w.id.z,w.id.y,n,int(s)))^L.SEED^953
			if rng.randf()>crowd(w,arc):continue
			var at=spot(w,arc+rng.randf_range(-3.,3.))
			# Which lane is shut changes only with a gap long enough to change over.
			var shut=RIGHT if L.hash2(floori(n/float(BLOCK)),int(s)+w.id.x,954)<.68 else LEFT
			var lane=shut if rng.randf()<.62 and n%BLOCK!=0 else VERGE
			var p=at[0]+right(at[1])*s*lane
			if not chunk.inside(p) or within(gaps,arc,5.) or at_toll(w,arc,19.) or Flyover.lifted(w,arc,9.) or Flyover.on_ramp(p,L.y(p),1.) or L.on_bridge(p) or L.on_bridge(at[0]) or chunk.on_forecourt(p):continue
			var yaw:float=at[1].angle()+(0. if s>0. else PI)
			var wear=maxf(.62,Decay.condition_at(p))
			chunk.forecourts.append(Vector3(p.x,p.y,3.))
			var roll=rng.randf()
			if roll<.17:
				if Fleet.park(chunk,p,yaw+rng.randf_range(-.05,.05),"semi" if roll<.09 else "truck",wear):continue
			elif roll<.24:
				if Fleet.park(chunk,p,yaw,"city",wear):continue
			elif roll<.31:
				if Fleet.park(chunk,p,yaw+rng.randf_range(-.15,.15),["camper","police","tow"][rng.randi_range(0,2)],wear):continue
			car_at(chunk,rng,p,yaw+rng.randf_range(-.1,.1),wear,["open","","","front"][rng.randi_range(0,3)])
			# What they carried away from it, and how far.
			if rng.randf()<.4 and lane==VERGE:
				var o=new(chunk,p+right(at[1])*s*2.6,yaw)
				o.b.tag.y=.7
				o.trail(rng,-1.5,3)
				o.finish()
