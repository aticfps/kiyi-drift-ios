extends "res://world/wayside.gd"
# Everything along the railways: rails and sleepers, level crossings, telegraph poles, a
# terminus before each city, halts at the villages, and the trains that never arrived.
# A train follows from the stretch it stands in; each of its cars is built by the chunk that
# holds its middle. Local +X runs along the line.
const Railway=preload("res://world/railway.gd")
const SLEEPER:=Color("5b4632")
const RAIL_:=Color("7a5644")
const RUST:=Color("7d4527")
const GAUGE:=.78
# One train is thought of for every stretch this long.
const STRETCH:=1150.
const PITCH_:=13.4
const LONG:=5.9
const LIVERY:=["a33b32","2f5f7d","4d6b48","b08a3a","7a7f82"]

# --- Where things are ---------------------------------------------------------------------

# Where roads and motorways cross: [metre, gap to either side, goals], sorted by metre.
static func crossings(w:Dictionary)->Array:
	# A motorway on a bridge over the rails, or a viaduct, does not meet them.
	return w.meets.filter(func(m):return not Flyover.parted(L.road_of(m[0]),m[1])).map(func(m):return [m[2],10.+10./maxf(.35,m[3]),[]])

static func all_gaps(w:Dictionary,lo:float,hi:float)->Array:
	var out=exits(w,lo,hi)
	for m in crossings(w):if m[0]>=lo and m[0]<=hi:out.append(m)
	return out

# Halts: beside a crossing whose road leads to a village close by. [[metre, side, name]]
static func halts(w:Dictionary,leg:int)->Array:
	return remember([w.id,"halt",leg],func():
		for x in exits(w,leg*2600.+500.,leg*2600.+2700.):
			if x[0]>w.length-700.:continue
			for g in x[2]:
				if g[1]>1500.:continue
				for way in [1.,-1.,2.,-2.]:
					var arc=x[0]+way*46.
					var at=spot(w,arc)
					var ok=all_gaps(w,arc-30.,arc+30.).is_empty()
					for a in [-14.,0.,14.]:
						for z in [2.5,8.,13.]:
							var q=at[0]+at[1]*a+right(at[1])*g[2]*z
							ok=ok and L.dist(q)>7. and absf(L.y(q)-L.y(at[0]))<2.6 and (L.road_at(q)[7]==2. or absf(L.road_at(q)[0])>9.)
					if ok:return [arc,g[2],g[0]]
		return [])

# The train of a stretch: {"at","n","kind","seed","off"}, off being how badly it left the rails.
static func train_of(w:Dictionary,k:int)->Dictionary:
	return remember([w.id,"train",k],func():
		var rng=RandomNumberGenerator.new()
		rng.seed=hash(Vector4i(w.id.x,w.id.y,w.id.z,k))^L.SEED^961
		if rng.randf()>.52:return {}
		var kind="freight" if rng.randf()<.6 else "coaches"
		var n=rng.randi_range(4,8) if kind=="freight" else rng.randi_range(3,5)
		if rng.randf()<.22:n=rng.randi_range(1,2)
		var off=0. if rng.randf()<.5 else rng.randf_range(.45,1.)
		for turn in 10:
			var at=k*STRETCH+rng.randf_range(120.,STRETCH-120.)
			var end=at+n*PITCH_
			if at<190. or end>w.length-190.:continue
			if not all_gaps(w,at-22.,end+22.).is_empty():continue
			var ok=true
			for leg in [floori((at-700.)/2600.),floori((at-700.)/2600.)+1,floori((at-700.)/2600.)-1]:
				var h=halts(w,leg) if leg>=0 else []
				if not h.is_empty() and h[0]>at-30. and h[0]<end+30.:ok=false
			for i in n*2+1:
				var q=spot(w,at+i*PITCH_*.5)[0]
				if L.shore_distance(q)<24.:ok=false
				for z in [-4.,0.,4.]:if L.dist(q+Vector2(z,z*.4))<3.:ok=false
			if ok:return {"at":at,"n":n,"kind":kind,"seed":rng.randi(),"off":off,"loco":n>2}
		return {})

# Where a car of it stands now: [point, yaw, on its side, kind].
static func car_of(w:Dictionary,t:Dictionary,i:int)->Array:
	var rng=RandomNumberGenerator.new()
	rng.seed=t.seed+i*7919
	var at=spot(w,t.at+(i+.5)*PITCH_)
	var yaw:float=at[1].angle()
	var p:Vector2=at[0]
	var kind="engine" if i==0 and t.loco else ("coach" if t.kind=="coaches" else ["box","box","tank","hopper","flat"][rng.randi_range(0,4)])
	var over=0.
	if t.off>0.:
		# The front left the rails; what came behind folded up against it.
		var bad=t.off*clampf(1.2-float(i)/maxf(1.,t.n-1.),0.,1.)
		if bad>.3:
			var s=1. if i%2==0 else -1.
			p+=right(at[1])*s*rng.randf_range(.8,2.6)*bad+at[1]*rng.randf_range(-.6,.6)
			yaw+=s*rng.randf_range(.12,.5)*bad
			if bad>.6 and rng.randf()<.55:over=s
	return [p,yaw,over,kind,rng.randi()]

# --- Per chunk ----------------------------------------------------------------------------

static func along(chunk):
	var all={}
	for s in chunk.road_segments():
		if not L.rail(int(s[11])):continue
		var id=Vector3i(int(s[9]),int(s[10]),int(s[11]))
		var end=s[7]+Vector2(s[0],s[1]).distance_to(Vector2(s[2],s[3]))
		if all.has(id):all[id]=Vector2(minf(all[id].x,s[7]),maxf(all[id].y,end))
		else:all[id]=Vector2(s[7],end)
	for id in all:
		var w=L.road_of(id)
		var lo:float=all[id].x
		var hi:float=all[id].y
		var gaps=all_gaps(w,lo-40.,hi+40.)
		for end in 2:
			if (lo<90. if end==0 else hi>w.length-90.):terminus(chunk,w,end)
		for leg in range(maxi(0,floori((lo-2800.)/2600.)),floori((hi-400.)/2600.)+1):
			var h=halts(w,leg)
			if not h.is_empty() and absf(h[0]-(lo+hi)*.5)<(hi-lo)*.5+30.:halt(chunk,w,h)
		for k in range(maxi(0,floori((lo-150.)/STRETCH)),floori((hi+30.)/STRETCH)+1):
			var t=train_of(w,k)
			if t.is_empty():continue
			for i in t.n:
				var c=car_of(w,t,i)
				if not Rect2(chunk.origin,Vector2.ONE*chunk.SIZE).grow(9.).has_point(c[0]):continue
				for x in [-4.,0.,4.]:chunk.forecourts.append(flat(c[0]+Vector2(x,0).rotated(c[1]),2.6))
				if chunk.inside(c[0]):wagon(chunk,c,t.kind)
		rails_(chunk,w,lo,hi,gaps)
		for x in gaps:
			if x[0]>=lo-20. and x[0]<=hi+20.:crossing(chunk,w,x)

# --- Track --------------------------------------------------------------------------------

static func rails_(chunk,w:Dictionary,lo:float,hi:float,gaps:Array):
	var b=chunk.shadow
	var old=b.tag
	b.tag=Vector2(5.,.35)
	var t=ceilf(lo/4.)*4.
	while t<hi:
		var n=roundi(t/4.)
		var a=spot(w,t)
		t+=4.
		if not chunk.inside(a[0]) or t>w.length:continue
		var c=spot(w,t)
		b.chill=chunk.near(a[0])[2]
		# On the asphalt of a motorway only the rails show.
		var paved=L.road_at(a[0])[7]==1.
		var over=within(gaps,t-2.,-6.)
		var deck=L.on_bridge(a[0])
		var lift=.05 if deck else 0.
		# A length that someone took away for its steel, or that heat and frost have bent.
		var fate=L.hash2(n/3,w.id.x*17+w.id.y*3+w.id.z,962)
		var gone=fate<.02 and not over and not deck
		var bent=(fate>.95) and not over
		var ha=L.y(a[0])
		var hc=L.y(c[0])
		if not paved:
			for k in 5:
				var f=(k+.5)/5.
				if L.hash2(n*5+k,w.id.x+w.id.z*3,963)<.07:continue
				var q=a[0].lerp(c[0],f)
				var turn=(L.hash2(n*5+k,w.id.y,964)-.5)*.13
				b.box(Vector3(q.x,lerpf(ha,hc,f)+.05+lift,q.y),Vector3(.24,.13,2.5),SLEEPER*(.8+.4*L.hash2(n*5+k,w.id.x,965)),Basis(Vector3.UP,-a[1].angle()+turn))
		if gone:continue
		for s in [-1.,1.]:
			var side=right(a[1])*s*GAUGE
			var end=right(c[1])*s*GAUGE
			if bent:
				var mid=(a[0]+c[0])*.5+(side+end)*.5+right(a[1])*.22*(L.hash2(n,3,966)-.5)
				var m3=Vector3(mid.x,(ha+hc)*.5+.24+lift,mid.y)
				Roads.beam(b,Vector3(a[0].x+side.x,ha+.24+lift,a[0].y+side.y),m3,.045,.14,RAIL_)
				Roads.beam(b,m3,Vector3(c[0].x+end.x,hc+.24+lift,c[0].y+end.y),.045,.14,RAIL_)
			else:Roads.beam(b,Vector3(a[0].x+side.x,ha+(.08 if paved else .24)+lift,a[0].y+side.y),Vector3(c[0].x+end.x,hc+(.08 if paved else .24)+lift,c[0].y+end.y),.045,.14,RAIL_.lerp(STEEL,.35 if over else .1))
	b.tag=old
	# Mile posts, and now and then a signal that still says stop.
	t=ceilf(lo/500.)*500.
	while t<hi:
		var at=spot(w,t)
		var n=roundi(t/500.)
		t+=500.
		var q=at[0]+right(at[1])*3.4
		if not chunk.inside(q) or within(gaps,t-500.,4.) or L.on_bridge(at[0]) or chunk.on_forecourt(q) or L.dist(q)<3.:continue
		var o=new(chunk,q,at[1].angle())
		var from=o.b.verts.size()
		if n%3==0:
			o.b.rod(Vector3.ZERO,Vector3(0,4.4,0),.09,INK.lerp(STEEL,.4),7)
			o.box(0,4.,0,.24,.9,.36,INK)
			o.box(-.14,4.2,0,.04,.2,.2,RED)
			o.box(-.14,3.85,0,.04,.2,.2,Color("4a5a4c"))
		else:
			o.box(0,.45,0,.16,.9,.3,IVORY*.9)
			Sign.text(o.b,0.,0.,0.,"",.05,INK)
		o.loose(from,"post",0,0,[[0.,0.,.18]],1.)
		o.finish()

# Planks between the rails for the road, a cross and an arm on both sides.
static func crossing(chunk,w:Dictionary,x:Array):
	var at=spot(w,x[0])
	if not chunk.inside(at[0]):return
	var road=null
	for s in L.segments_near(at[0]):
		if s[11]<0. or s[8]!=0.:continue
		var q=Geometry2D.get_closest_point_to_segment(at[0],Vector2(s[0],s[1]),Vector2(s[2],s[3]))
		if q.distance_to(at[0])<3.:road=[(Vector2(s[2],s[3])-Vector2(s[0],s[1])).normalized(),1./s[12],L.fast(int(s[11]))]
	if road==null:return
	var o=new(chunk,at[0],at[1].angle())
	o.b.tag=Vector2(5.,.6)
	var half=(2.8*road[1])/maxf(.4,absf(road[0].cross(at[1])))
	if not road[2]:
		for z in [-1.35,-.4,0.,.4,1.35]:
			var n=ceili(half*2./2.4)
			for k in n:
				var f=-half+(k+.5)*half*2./n
				if L.hash2(k+roundi(x[0]),roundi(z*10.),967)<.12:continue
				var y=L.y(at[0]+Vector2(f,z).rotated(o.yaw))-o.base
				o.box(f,y+.2,z,half*2./n-.05,.1,.36,WOOD*(.6+.3*L.hash2(k,roundi(z*10.),968)))
	o.finish()
	# The posts stand to the right of who comes along the road.
	for s in [-1.,1.]:
		var way:Vector2=road[0]*s
		var q=at[0]-way*(4.6/maxf(.4,absf(road[0].cross(at[1]))))+right(way)*(4.9*road[1]*(1. if not road[2] else 1.08))
		if L.dist(q)<3. or chunk.on_forecourt(q):continue
		var m=new(chunk,q,way.angle())
		m.b.tag=Vector2(5.,.5)
		var from=m.b.verts.size()
		m.b.rod(Vector3.ZERO,Vector3(0,3.,0),.07,IVORY*.9,6)
		for turn in [.62,-.62]:
			for k in 3:m.box(-.09,2.6+sin(turn)*(k-1)*.52,cos(turn)*(k-1)*.52,.05,.17,.54,RED if k==1 else IVORY,Basis(Vector3.RIGHT,-turn))
		m.loose(from,"post",0,0,[[0.,0.,.16]],2.8)
		if L.hash2(roundi(q.x),roundi(q.y),969)<.6:
			# The arm: up, or snapped off and lying there.
			from=m.b.verts.size()
			m.box(.7,.55,0,.5,1.1,.5,GOLD)
			if L.hash2(roundi(q.y),roundi(q.x),970)<.5:
				for k in 6:m.box(.7,1.3+k*.6,-.1-k*.07,.08,.6,.13,RED if k%2 else IVORY,Basis(Vector3.RIGHT,-.11))
			else:
				for k in 5:m.box(1.1+k*.1,.08,-1.-k*.62,.09,.08,.6,RED if k%2 else IVORY,Basis(Vector3.UP,.16))
			m.loose(from,"post",.7,0,[[.7,0.,.32]],1.2)
		m.finish()

# --- Stations -----------------------------------------------------------------------------

static func platform(o,x0:float,x1:float,z:float,deep:float,rng:RandomNumberGenerator):
	var n=ceili((x1-x0)/3.)
	for k in n:
		var x=lerpf(x0,x1,(k+.5)/n)
		var y=L.y(o.p+Vector2(x,z).rotated(o.yaw))-o.base
		o.box(x,y+.1,z,(x1-x0)/n+.01,.95,deep,CONCRETE*rng.randf_range(.86,1.04))
		o.box(x,y+.585,z-signf(z)*(deep*.5-.22),(x1-x0)/n,.02,.16,GOLD*.8)
		if rng.randf()<.5:o.box(x+rng.randf_range(-1.,1.),y+.68,z+rng.randf_range(-.6,.6),.2,.24,.2,Color("5d7a3c")*rng.randf_range(.8,1.1),Basis(Vector3.UP,rng.randf()*3.))

static func bench_(o,x:float,z:float,y:float):
	var from=o.b.verts.size()
	o.box(x,y+.42,z,1.7,.07,.42,WOOD)
	o.box(x,y+.72,z+signf(z)*.2,1.7,.34,.06,WOOD*.9)
	for s in [-.65,.65]:o.box(x+s,y+.2,z,.08,.4,.4,INK)
	o.loose(from,"seat",x,z,[[x-.5,z,.3],[x+.5,z,.3]],1.6)

# What stood on a platform: lamps, a clock, the times, a machine with sweets, somebody's luggage.
static func waiting_(chunk,o,k:int,z:float,y:float,town:Dictionary):
	things_(chunk,o,[["clock","cases","lamp"],["board","sweets","barrow"],["lamp","cases","bin"],["barrow","churns","lamp"]][k],Rect2(-5.8,z+signf(z)*.1-.5,11.6,1.),y,hash(Vector3i(town.cell.x,town.cell.y,k*2+int(z>0.)))^67)

static func things_(chunk,o,list:Array,r:Rect2,y:float,seed_:int):
	var rng=RandomNumberGenerator.new()
	rng.seed=seed_^L.SEED
	for i in list.size():
		if rng.randf()<.2:continue
		var x=r.position.x+r.size.x*(i+.5+rng.randf_range(-.2,.2))/list.size()
		var z=r.get_center().y+rng.randf_range(-.3,.3)*r.size.y
		var from=o.b.verts.size()
		var wide=.3
		var tall=2.4
		match list[i]:
			"lamp":
				o.b.rod(Vector3(x,y,z),Vector3(x,y+3.,z),.05,INK,5)
				o.box(x,y+3.05,z,.34,.3,.34,Color("c9cbb8"))
				o.box(x,y+3.24,z,.44,.08,.44,INK)
			"clock":
				o.b.rod(Vector3(x,y,z),Vector3(x,y+2.6,z),.07,INK,6)
				o.box(x,y+2.9,z,.76,.76,.2,INK)
				for s in [-1.,1.]:
					o.box(x,y+2.9,z+s*.105,.64,.64,.01,IVORY)
					o.box(x,y+3.,z+s*.115,.05,.24,.01,INK)
					o.box(x+.08,y+2.9,z+s*.115,.18,.05,.01,INK)
			"board":
				for q in [-.8,.8]:o.b.rod(Vector3(x+q,y,z),Vector3(x+q,y+2.2,z),.05,STEEL,5)
				o.box(x,y+1.6,z,1.7,1.2,.08,Color("17212b"))
				for j in 6:for q in [[-.5,.5],[.12,.4],[.6,.26]]:if rng.randf()<.7:o.box(x+q[0],y+2.05-j*.17,z+.045,q[1],.07,.01,IVORY)
				wide=.8
			"sweets":
				o.box(x,y+.95,z,.8,1.9,.6,RED)
				o.box(x-.1,y+1.15,z+.305,.5,1.1,.01,INK)
				for j in 3:for q in 2:if rng.randf()<.4:o.box(x-.22+q*.22,y+.8+j*.32,z+.315,.12,.16,.01,GOLD)
				wide=.5
				tall=1.9
			"cases":
				for j in 3:o.box(x+rng.randf_range(-.4,.4),y+.24,z+rng.randf_range(-.2,.2),.6,.46,.3,[Color("6b4a34"),Color("35445a"),Color("7a3b34")][j],Basis(Vector3.UP,rng.randf()*3.))
				chunk.places.append(["luggage",o.p+Vector2(x,z).rotated(o.yaw),o.flank(o.p+Vector2(x,z).rotated(o.yaw),o.yaw,Vector2(.6,.5))])
				wide=.5
				tall=.6
			"barrow":
				o.box(x,y+.42,z,1.5,.08,.7,WOOD)
				for q in [-.5,.5]:for s in [-.36,.36]:o.b.rod(Vector3(x+q,y+.2,z+s-.03),Vector3(x+q,y+.2,z+s+.03),.2,INK,8)
				o.b.rod(Vector3(x+.74,y+.42,z),Vector3(x+.9,y+1.1,z),.03,STEEL,4)
				o.box(x-.2,y+.66,z,.6,.4,.5,Color("a98254"),Basis(Vector3.UP,.2))
				wide=.6
				tall=.9
			"churns":
				for j in 3:
					o.b.rod(Vector3(x-.4+j*.4,y,z),Vector3(x-.4+j*.4,y+.5,z),.17,STEEL,8)
					o.b.rod(Vector3(x-.4+j*.4,y+.5,z),Vector3(x-.4+j*.4,y+.66,z),.1,STEEL*1.1,7)
				wide=.5
				tall=.7
			"bin":
				o.b.rod(Vector3(x,y,z),Vector3(x,y+.8,z),.25,Color("4f6a5c"),8)
				tall=.8
		o.loose(from,"seat" if wide>.4 else "post",x,z,[[x-wide*.5,z,.3],[x+wide*.5,z,.3]] if wide>.4 else [[x,z,.18]],tall)

# Before the city: the hall across the end of the avenue, two platforms and what waits there.
static func terminus(chunk,w:Dictionary,end:int):
	var at=spot(w,0. if end==0 else w.length)
	var out:Vector2=at[1]*(1. if end==0 else -1.)
	var p:Vector2=at[0]
	var town:Dictionary=w.from if end==0 else w.to
	var area=Rect2(chunk.origin,Vector2.ONE*chunk.SIZE)
	if not area.grow(80.).has_point(p):return
	var hall=p-out*8.6
	for x in [-9.,0.,9.]:chunk.forecourts.append(flat(hall+out.orthogonal()*x,8.5))
	for k in 7:
		for z in [-4.,4.]:chunk.forecourts.append(flat(p+out*(k*8.)+right(out)*z,5.))
	var yaw=out.angle()
	var rng=RandomNumberGenerator.new()
	rng.seed=hash(w.id)^end^L.SEED^971
	if chunk.inside(hall):
		# Its front looks down the avenue into the city.
		var s=Building.civic(rng,"station_hall",24.,11.)
		chunk.props.append(Building.raise(s,hall,atan2(out.x,-out.y),chunk.near(hall)[2]))
	var square=p-out*28.
	for k in 3:chunk.forecourts.append(flat(square+out*(k-1)*9.,9.))
	if chunk.inside(square):
		# A paved square between the avenue and the hall.
		var g=chunk.shadow
		var old=g.tag
		g.chill=chunk.near(square)[2]
		g.tag=Vector2(5.,.25)
		var from=g.verts.size()
		var h=L.y(square)
		var top=Station.apron(g,square,yaw,h,Rect2(-14.,-10.,27.,20.),Rect2(),Color("9a948a"),2.25)
		for k in 7:g.box(Vector3(-9.,top.call(-9.,-8.+k*2.7)+.012,-8.+k*2.7),Vector3(4.6,.02,.1),Color("c9c5b6"))
		g.tag.x=Flora.LAWN
		for k in 34:
			var x=rng.randf_range(-13.5,12.5)
			var z=rng.randf_range(-9.5,9.5)
			g.box(Vector3(x,top.call(x,z)+.12,z),Vector3(.35,.2+rng.randf()*.45,.35),Color("5d7a3c")*rng.randf_range(.75,1.1),Basis(Vector3.UP,rng.randf()*3.))
		g.tag=old
		g.place(from,Vector3.ZERO,Basis(Vector3.UP,-yaw),Vector3(square.x,h-.07,square.y))
		for k in 3:
			if rng.randf()<.7:car_at(chunk,rng,square+out*-9.+right(out)*(-6.65+k*5.4),yaw+(PI if rng.randf()<.5 else 0.),rng.randf_range(.7,.95),"open" if rng.randf()<.4 else "")
	# The platforms go chunk by chunk.
	for k in 4:
		var c=p+out*(7.+k*13.)
		if not chunk.inside(c):continue
		var o=new(chunk,c,yaw)
		o.b.tag=Vector2(5.,.4)
		for z in [-3.6,3.6]:
			platform(o,-6.5,6.5,z,3.8,rng)
			var y=L.y(c+Vector2(0,z).rotated(yaw))-o.base+.57
			if k%2==0:bench_(o,rng.randf_range(-3.,3.),z+signf(z)*.8,y)
			waiting_(chunk,o,k,z,y,town)
			# A roof on posts over the first half.
			if k<2:
				for x in [-5.,0.,5.]:
					o.box(x,y+1.6,z+signf(z)*.9,.18,3.2,.18,STEEL*.7)
					o.hit(x,z+signf(z)*.9,.2,3.4)
				for x in 4:
					if rng.randf()<.2:continue
					o.box(-4.9+x*3.25,y+3.3,z+signf(z)*.2,3.2,.12,3.9,Color("6f7a78")*rng.randf_range(.85,1.05),Basis(Vector3.RIGHT,.06*signf(z)))
		if k==0:
			# The buffer stop.
			o.box(-6.6,.75,0,.5,1.1,2.6,CONCRETE)
			for z in [-.7,.7]:o.box(-6.3,1.,z,.3,.4,.4,RED)
			o.hit(-6.6,0,1.,1.4)
			o.trail(rng,-1.,4,3.6)
		if k==1:
			var from=o.b.verts.size()
			for x in [-1.4,1.4]:o.box(x,1.9,3.9,.1,2.6,.1,STEEL*.8)
			var name=town.name.to_upper()
			var wide=(name.length()*4+3)*.1
			o.box(0,2.9,3.9,wide+.14,.78,.06,Color("d5d8d4"))
			Sign.panel(o.b,0.,2.9,3.95,wide,.66,LIMIT_BLUE_)
			Sign.text(o.b,0.,2.9,3.98,name,.1,IVORY)
			o.loose(from,"post",0,3.9,[[-1.4,3.9,.15],[1.4,3.9,.15]],3.)
		o.finish()
	# A train that was about to leave, on the track or not at all.
	if rng.randf()<.75:
		for i in 3:
			var c=p+out*(15.+i*PITCH_)
			if chunk.inside(c):wagon(chunk,[c,yaw+(PI if end==0 else 0.),0.,"coach" if i<2 else "engine",rng.randi()+i],"coaches")

# A village's halt: a low platform, a small house with the name on it, a water tower.
static func halt(chunk,w:Dictionary,h:Array):
	var at=spot(w,h[0])
	var side:float=h[1]
	var yaw:float=at[1].angle()+(0. if side>0. else PI)
	var p:Vector2=at[0]
	for x in [-10.,0.,10.]:chunk.forecourts.append(flat(p+Vector2(x,7.5).rotated(yaw),6.5))
	if not chunk.inside(p):return
	var rng=RandomNumberGenerator.new()
	rng.seed=hash(Vector2i(p.round()))^L.SEED^972
	var chill=chunk.near(p)[2]
	var o=new(chunk,p,yaw)
	o.b.tag=Vector2(5.,.5)
	platform(o,-15.,15.,3.4,3.2,rng)
	var y=L.y(p+Vector2(0,3.4).rotated(yaw))-o.base+.57
	for x in [-9.,7.]:bench_(o,x,4.3,y)
	things_(chunk,o,["cases","lamp","barrow","churns"],Rect2(-6.,3.,11.,1.2),y,hash(Vector2i(p.round()))^67)
	var from=o.b.verts.size()
	for x in [-1.2,1.2]:o.box(-13.+x,y+1.2,3.8,.09,2.4,.09,STEEL*.8)
	var wide=(h[2].length()*4+3)*.085
	o.box(-13.,y+2.2,3.8,wide+.12,.66,.05,Color("d5d8d4"))
	for s in [-1.,1.]:
		var face=o.b.verts.size()
		Sign.panel(o.b,0.,0.,.04,wide,.56,LIMIT_BLUE_)
		Sign.text(o.b,0.,0.,.06,h[2],.085,IVORY)
		o.b.place(face,Vector3.ZERO,Basis(Vector3.UP,0. if s>0. else PI),Vector3(-13.,y+2.2,3.8))
	o.loose(from,"post",-13.,3.8,[[-14.2,3.8,.15],[-11.8,3.8,.15]],2.6)
	# The tower that filled the engines.
	for a in 4:
		var c=Vector3(12.+cos(a*PI*.5+.78)*1.2,0,10.+sin(a*PI*.5+.78)*1.2)
		o.b.rod(c,c+Vector3(0,4.4,0),.11,WOOD*.6,5)
	o.b.rod(Vector3(12.,4.3,10.),Vector3(12.,6.7,10.),1.7,WOOD*.8,12)
	o.b.rod(Vector3(12.,6.7,10.),Vector3(12.,7.5,10.),1.85,Color("6f5f4c"),12,.1)
	o.hit(12.,10.,1.5,6.)
	o.trail(rng,3.,3,3.2)
	o.finish()
	var house=p+Vector2(-1.,10.6).rotated(yaw)
	var s=Building.house(rng,"plain",.6,9.,6.6)
	s.wall=Color("d8b06a")
	s.top="hip"
	chunk.props.append(Building.raise(s,house,yaw+PI,chill))

# --- Trains -------------------------------------------------------------------------------

# One car of a train. what: [point, yaw, on its side, kind, seed].
static func wagon(chunk,what:Array,sort:String):
	var rng=RandomNumberGenerator.new()
	rng.seed=what[4]
	var p:Vector2=what[0]
	var yaw:float=what[1]
	var dir=Vector2.from_angle(yaw)
	var o=new(chunk,p,yaw)
	# Rust, and moss on what looks up; no two cars have fared the same.
	var age=rng.randf_range(.35,.9)
	o.b.tag=Vector2(5.,.55+.4*age)
	var paint=Color(LIVERY[rng.randi_range(0,LIVERY.size()-1)]).lerp(RUST,.25+.5*age)
	var kind:String=what[3]
	o.under(kind)
	match kind:
		"engine":o.engine(paint,rng)
		"coach":o.coach(paint,rng)
		"box":o.box_car(paint,rng)
		"tank":o.tank(paint,rng)
		"hopper":o.hopper(paint,rng)
		_:o.flat_car(paint,rng)
	# Creepers climb in from one end, moss lies along the roof.
	var high={"engine":3.3,"coach":3.62,"box":3.5,"tank":3.1,"hopper":2.9}.get(kind,1.2)
	for k in int(4.+16.*age):
		var x=rng.randf_range(-LONG,LONG)
		var g=Color("5f7a3a") if rng.randf()<.7 else Color("7d8a46")
		if rng.randf()<.5:o.box(x,high+.03,rng.randf_range(-1.,1.),rng.randf_range(.5,1.6),.07,rng.randf_range(.3,.8),g*rng.randf_range(.7,1.05))
		elif kind!="flat":
			var s=1. if rng.randf()<.5 else -1.
			var tall=rng.randf_range(.5,high-1.)
			o.box(x,1.+tall*.5,s*1.3,rng.randf_range(.3,.9),tall,.1,g*rng.randf_range(.7,1.05))
	var slope=atan2(L.y(p+dir*4.5)-L.y(p-dir*4.5),9.)
	var from=o.start
	if what[2]!=0.:
		# It lies on its side beside the track.
		o.b.place(from,Vector3(0,.2,0),Basis(Vector3.BACK,slope)*Basis(Vector3.RIGHT,what[2]*1.42),Vector3(0,.95,what[2]*.6))
		for k in 7:o.hit(-5.1+k*1.7,what[2]*1.6,1.45,2.6)
	else:
		o.b.place(from,Vector3.ZERO,Basis(Vector3.BACK,slope)*Basis(Vector3.RIGHT,rng.randf_range(-.05,.05) if sort!="" else 0.),Vector3(0,.12,0))
		for k in 8:o.hit(-5.2+k*1.486,0,1.32,high)
	o.finish()
	var side=[]
	for k in [-3.6,0.,3.6]:
		var q=p+dir*k+(right(dir)*what[2]*1.6 if what[2]!=0. else Vector2.ZERO)
		side.append(Vector3(q.x,q.y,1.4))
	chunk.places.append([{"engine":"engine","coach":"coach","tank":"tank_car"}.get(kind,"wagon"),p,side])

func under(kind:String):
	box(0,.98,0,LONG*2.,.26,2.3,INK)
	for x in ([-4.,4.] if kind!="engine" else [-3.7,3.7]):
		box(x,.62,0,2.5,.36,1.9,INK*1.2)
		for dx in [-.8,.8]:
			for s in [-1.,1.]:b.rod(Vector3(x+dx,.46,s*GAUGE),Vector3(x+dx,.46,s*(GAUGE+.13)),.44,RUST.lerp(INK,.45),9)
	for e in [-1.,1.]:
		box(e*(LONG+.2),1.,0,.45,.22,.3,INK)
		for s in [-.8,.8]:b.rod(Vector3(e*LONG,1.02,s),Vector3(e*(LONG+.42),1.02,s),.16,STEEL*.6,7)

func engine(paint:Color,rng:RandomNumberGenerator):
	box(-1.1,2.,0,8.8,1.8,2.1,paint)
	box(-1.1,2.96,0,8.6,.16,1.8,paint*.8)
	for k in 7:
		for s in [-1.,1.]:box(-4.6+k*1.15,2.,s*1.07,.8,1.1,.04,INK.lerp(paint,.35))
	for k in 3:b.rod(Vector3(-3.6+k*2.,3.,0),Vector3(-3.6+k*2.,3.2,0),.5,INK,9)
	# The cab at the front, its panes gone or blind.
	box(4.4,2.2,0,2.4,2.2,2.5,paint)
	box(4.4,3.35,0,2.6,.18,2.64,paint*.75)
	for s in [-1.,1.]:box(4.5,2.75,s*1.26,1.2,.7,.03,GLASS if rng.randf()<.5 else INK)
	for s in [-.6,.6]:
		box(5.62,2.75,s,.03,.7,.95,GLASS if rng.randf()<.5 else INK)
		b.rod(Vector3(5.6,1.6,s),Vector3(5.68,1.6,s),.16,IVORY*.8,8)
	box(5.63,1.95,0,.03,.24,2.5,GOLD*.85)
	for s in [-1.,1.]:box(-1.1,1.22,s*1.15,8.8,.08,.3,INK)

func coach(paint:Color,rng:RandomNumberGenerator):
	box(0,2.05,0,LONG*2.-.1,1.95,2.5,paint)
	box(0,2.46,0,LONG*2.-.06,.95,2.53,IVORY.lerp(RUST,.25))
	box(0,3.25,0,LONG*2.,.46,2.42,Color("80857f"))
	box(0,3.52,0,LONG*2.-.2,.14,1.8,Color("757a74"))
	for s in [-1.,1.]:
		for k in 8:
			var broken=rng.randf()<.45
			box(-4.45+k*1.27,2.5,s*1.275,.86,.66,.02,INK if broken else GLASS)
		for x in [-5.4,5.4]:
			# Doors, some pulled open.
			var open=rng.randf()<.4
			box(x,2.,s*1.28,.72,1.9,.03,INK if open else paint*.72)
			box(x,.75,s*1.25,.8,.08,.36,STEEL*.6)

func box_car(paint:Color,rng:RandomNumberGenerator):
	box(0,2.25,0,LONG*2.-.3,2.3,2.45,paint)
	for k in 13:
		for s in [-1.,1.]:box(-5.4+k*.9,2.25,s*1.24,.08,2.3,.05,paint*.78)
	box(0,3.45,0,LONG*2.-.1,.16,2.6,paint*.7)
	for s in [-1.,1.]:
		var open=rng.randf()<.55
		box(0,2.2,s*1.27,2.2,2.1,.05,INK if open else paint*.88)
		if open:
			box(2.3,2.2,s*1.32,2.2,2.1,.07,paint*.9)
			# What was in it.
			for k in 3:
				var x=rng.randf_range(-.8,.8)
				box(x,1.4,s*1.05,.6,.5,.5,WOOD*rng.randf_range(.8,1.05))
	Sign.text(b,-3.6,2.6,1.3,"NR "+str(rng.randi_range(100,999)),.07,IVORY*.8)

func tank(paint:Color,rng:RandomNumberGenerator):
	b.rod(Vector3(-5.5,2.15,0),Vector3(5.5,2.15,0),1.18,paint.lerp(Color("c9c6ba"),.4),14)
	for x in [-5.55,5.55]:b.rod(Vector3(x-.12*signf(x),2.15,0),Vector3(x+.18*signf(x),2.15,0),1.0,paint*.8,14)
	for x in [-3.6,0.,3.6]:b.rod(Vector3(x-.06,2.15,0),Vector3(x+.06,2.15,0),1.22,INK,14)
	b.rod(Vector3(0,3.2,0),Vector3(0,3.6,0),.42,paint*.8,9)
	box(0,3.36,0,4.6,.05,.7,STEEL*.6)
	for s in [-1.,1.]:
		for k in 5:box(1.,1.3+k*.45,s*1.24,.42,.05,.05,STEEL*.7)
	Sign.text(b,-2.4,2.2,1.24,"YANICI",.09,RED)

func hopper(paint:Color,rng:RandomNumberGenerator):
	for s in [-1.,1.]:
		box(0,2.1,s*1.12,LONG*2.-.4,1.6,.1,paint,Basis(Vector3.RIGHT,s*-.08))
		for k in 7:box(-5.1+k*1.7,2.05,s*1.24,.12,1.6,.1,paint*.75)
	for x in [-5.6,5.6]:box(x,2.1,0,.1,1.6,2.3,paint*.9)
	box(0,1.8,0,LONG*2.-.6,1.1,2.1,Color("3a3632") if rng.randf()<.6 else Color("9a8a68"))
	for k in 8:
		var x=rng.randf_range(-4.8,4.8)
		box(x,2.42,rng.randf_range(-.4,.4),rng.randf_range(1.,2.),.4,1.1,Color("3a3632") if k%2 else Color("4a443c"),Basis(Vector3.UP,rng.randf()))

func flat_car(paint:Color,rng:RandomNumberGenerator):
	box(0,1.18,0,LONG*2.-.1,.14,2.5,WOOD*.65)
	if rng.randf()<.6:
		# Containers, one of them slid askew.
		for x in [-2.9,2.9]:
			var c=Color(LIVERY[rng.randi_range(0,4)]).lerp(RUST,.35)
			var turn=Basis(Vector3.UP,rng.randf_range(-.08,.08))
			box(x,2.4,0,5.5,2.3,2.35,c,turn)
			for k in 8:
				for s in [-1.,1.]:box(x-2.4+k*.68,2.4,s*1.19,.1,2.1,.05,c*.8)
	else:
		for k in 5:
			var z=-.9+k*.45
			b.rod(Vector3(-5.2,1.45,z),Vector3(5.2,1.45,z),.21,WOOD*rng.randf_range(.6,.85),7)
		for k in 3:b.rod(Vector3(-5.,1.82,-.6+k*.5),Vector3(4.8,1.82,-.6+k*.5),.2,WOOD*rng.randf_range(.6,.85),7)
		for x in [-3.6,3.6]:
			for s in [-1.,1.]:box(x,1.9,s*1.2,.1,1.4,.08,STEEL*.6)
