extends "res://world/gear.gd"
# What stands and lies along the paved streets of towns and cities: signs and name plates,
# hydrants, bollards, boxes and bins at the kerb, tables before the cafés; and on the road what
# the last days left there: roadworks nobody finished, burst pipes, lamps that came down,
# luggage. Quarters differ: shops and offices, homes, works, the old town.
# A place follows from the street and the distance along it, so every chunk agrees on it and
# nothing here draws from the dice of the chunk. One lane always stays open, and the way to
# every door. Beside a street x runs along it and +z leads from the houses to the road.
const Era=preload("res://world/era.gd")
const Roads=preload("res://world/roads.gd")
const Stoop=preload("res://world/stoop.gd")
const Cityplan=preload("res://world/cityplan.gd")
const EVERY_:=5.5
const LONG:=33.
const RED_:=Color("b3352b")
const WHITE:=Color("dcd8cc")
const BLUE_:=Color("1f4f8f")
const POST:=Color("84898a")
const RUST:=Color("7a4a30")
const DARK:=Color("2b2e30")
const BAGS:=["22262a","2c3238","1e2a24","3a3f45"]
const NAMES:=["MAPLE","TULIP","SCHOOL","BAKER","STAR","DAISY","WILLOW","GROVE","HARBOR","MILL","ORCHARD","UNION","FOUNTAIN","WELL","VIOLET","OLIVE","HOPE","STATION","SPRING","MEADOW","CHERRY","LIBERTY","BRIDGE","CRANE","RIVERSIDE","SHORE","CHAPEL","TANNER","VINE","ROSE"]
# At the kerb. kind: [how often before shops, homes, works, in the old town; half as long, half
# as deep; how far behind the kerb its middle stands; how high].
const THINGS:={
	"bollards":[1.1,.08,.3,1.3,1.75,.14,.3,.8],
	"hydrant":[.5,.4,.6,.3,.3,.22,.42,.9],
	"cabinet":[.6,.45,.8,.4,.8,.26,.6,1.4],
	"basket":[1.3,.55,.4,.9,.26,.26,.42,1.1],
	"postbox":[.32,.22,.05,.28,.36,.3,.5,1.5],
	"phone":[.42,.1,.08,.3,.55,.5,.86,2.3],
	"meters":[.8,0.,0.,.1,1.7,.12,.32,1.3],
	"planter":[1.,.22,.05,.9,.85,.36,.66,.9],
	"rack":[.6,.3,.08,.5,1.4,.6,.9,1.],
	"tables":[1.,.04,0.,1.1,1.6,.62,1.3,1.1],
	"seat":[.7,.35,.02,.6,.9,.32,1.1,.9],
	"poster":[.6,.05,.12,.2,.75,.2,.55,2.4],
	"vending":[.45,.03,.12,.1,.5,.42,1.42,1.9],
	"sign":[.8,.6,.75,.5,.4,.14,.34,2.4],
	"heap":[1.,1.,1.,1.2,1.2,.6,.75,.7],
	"cases":[.55,.6,.08,.5,.9,.5,.8,.6],
	"trolley":[.7,.25,.2,.25,.55,.4,.7,1.],
	"pram":[.16,.3,0.,.2,.45,.32,.8,1.],
	"put_out":[.3,.9,.2,.7,1.1,.5,.9,1.],
	"pallets":[.12,0.,1.5,.2,.7,.62,.8,1.],
	"drums":[0.,0.,1.1,0.,.8,.5,.72,.9],
	"pit":[.9,.7,.12,.5,.6,.6,.78,1.6]}
# On the road, and what only lies there. kind: [the same four, room along the street].
const ROAD:={
	"works":[.5,.35,.6,.35,4.6],"burst":[.55,.5,.5,.45,3.],"cones":[.4,.2,.6,.15,2.],"lamp":[.55,.45,.5,.2,3.4],
	"skid":[1.,.8,.8,.2,5.],"glass":[1.1,.5,.4,.6,2.],"papers":[1.5,.9,.6,1.1,3.],"stain":[.9,.7,1.4,.5,1.5],
	"rubble":[.7,.3,.4,1.,2.],"branch":[.3,.9,.2,.4,2.2],"lost":[.7,.6,.1,.4,2.6],"tyres_":[.25,.25,.9,.1,1.6]}
# What the signs along a street say, and at a junction.
const ALONG:=["park","park","stop_no","speed","school","ahead"]
const JUNCTION:=["halt","yield","yield","one_way","closed","ahead"]

# --- Where things go ----------------------------------------------------------------------

static func along(chunk):
	var all=segments(chunk,14.)
	var own=all.filter(func(s):return int(s[6])==L.PAVING and s[12]<=1.3 and s[8]!=0. and int(s[11])>=0 and not L.fast(int(s[11])) and not L.rail(int(s[11])))
	# Alleys are hardly ever paved.
	var narrow=all.filter(func(s):return s[12]>1.3 and s[8]!=0. and int(s[11])>=0)
	if own.is_empty() and narrow.is_empty():return
	var middle:Vector2=chunk.origin+Vector2.ONE*32.
	var town=L.nearest_node(middle)
	if town.is_empty() or town.size<1:return
	var g={"chunk":chunk,"town":town,"fate":Identity.of(town).fate,"joints":[],"arms":[],"taken":{},"builds":[]}
	for spec in chunk.props:
		if spec.has("build"):g.builds.append(spec.build)
		for d in spec.solids:take_up(g,d)
	for d in chunk.solids:take_up(g,d)
	g.joints=Roads.crossings(chunk,own,g.arms)
	corners(g,own)
	for s in own:
		var a=Vector2(s[0],s[1])
		var e=Vector2(s[2],s[3])
		var length=a.distance_to(e)
		if length<.01:continue
		var dir=(e-a)/length
		var wide=1./s[12]
		bays(g,s,a,dir,length,wide)
		for every in [LONG,EVERY_]:
			var t=ceilf(s[7]/every)*every
			while t<s[7]+length:
				var p=a+dir*(t-s[7])
				var n=roundi(t/every)
				t+=every
				if not Rect2(chunk.origin,Vector2.ONE*64.).grow(20.).has_point(p):continue
				for side in [1.,-1.]:
					var rng=dice(s,n,side,every)
					if every==LONG:on_road(g,rng,p,dir*side,wide,s)
					else:at_kerb(g,rng,p,dir*side,wide)
	for s in narrow:
		var a=Vector2(s[0],s[1])
		var length=a.distance_to(Vector2(s[2],s[3]))
		if length>.01:alley(g,s,a,(Vector2(s[2],s[3])-a)/length,length)
	ends(g,all,own)

# The pieces of street in and around the chunk, each once.
static func segments(chunk,margin:float)->Array:
	var seen={}
	var out=[]
	for x in range(floori((chunk.origin.x-margin)/L.BUCKET),floori((chunk.origin.x+64.+margin)/L.BUCKET)+1):
		for y in range(floori((chunk.origin.y-margin)/L.BUCKET),floori((chunk.origin.y+64.+margin)/L.BUCKET)+1):
			for s in L.segments_near(Vector2(x+.5,y+.5)*L.BUCKET):
				var id=Vector4(s[0],s[1],s[2],s[3])
				if seen.has(id):continue
				seen[id]=true
				out.append(s)
	return out

static func dice(s,n:int,side:float,salt:float)->RandomNumberGenerator:
	var rng=RandomNumberGenerator.new()
	rng.seed=hash([int(s[9]),int(s[10]),int(s[11]),n,int(side),int(salt)])^L.SEED^606060
	return rng

# What stands there already, in cells of 4 m.
static func take_up(g:Dictionary,d:Vector3):
	var o:Vector2=g.chunk.origin
	if d.x<o.x-3. or d.y<o.y-3. or d.x>o.x+67. or d.y>o.y+67.:return
	var k=Vector2i(floori(d.x/4.),floori(d.y/4.))
	if g.taken.has(k):g.taken[k].append(d)
	else:g.taken[k]=[d]

# Is there room for a thing half as long and half as deep as this, and to walk around it.
static func room_for(g:Dictionary,p:Vector2,yaw:float,half:Vector2,gap:=.5)->bool:
	var chunk=g.chunk
	var reach=half.length()+gap
	if not Rect2(chunk.origin,Vector2.ONE*64.).grow(-minf(half.x,1.2)-.1).has_point(p):return false
	if chunk.near(p)[1]<4. or chunk.on_forecourt(p):return false
	for x in range(floori((p.x-reach-1.)/4.),floori((p.x+reach+1.)/4.)+1):
		for y in range(floori((p.y-reach-1.)/4.),floori((p.y+reach+1.)/4.)+1):
			for d in g.taken.get(Vector2i(x,y),[]):
				var q=(Vector2(d.x,d.y)-p).rotated(-yaw).abs()
				if maxf(q.x-half.x,0.)**2.+maxf(q.y-half.y,0.)**2.<(d.z+gap)**2. or q.x<half.x and q.y<half.y:return false
	for s in g.builds:
		if s.p.distance_squared_to(p)<900. and not Stoop.clear(s,p,half.x,half.y,.6):return false
	return true

static func settle(g:Dictionary,p:Vector2,yaw:float,half:Vector2):
	var r=maxf(half.y,.2)
	var n=maxi(1,ceili(half.x/r))
	for k in n:take_up(g,at_(p,yaw,(k-(n-1)*.5)*2.*half.x/n,0.,r))

static func at_(p:Vector2,yaw:float,x:float,z:float,r:float)->Vector3:
	var q=p+Vector2(x,z).rotated(yaw)
	return Vector3(q.x,q.y,r)

# How far the next junction is.
static func to_joint(g:Dictionary,p:Vector2)->float:
	var out=INF
	for x in g.joints:out=minf(out,x.distance_to(p))
	return out

# 0 shops and offices, 1 homes, 2 works, 3 the old town.
static func quarter_of(town:Dictionary,p:Vector2)->int:
	if town.size==4:
		var c=(Cityplan.plan(town,p)/Cityplan.PITCH).floor()
		return {"cbd":0,"trade":0,"core":0,"old":3,"works":2}.get(Cityplan.kind(town,int(c.x),int(c.y)),1)
	return 0 if town.size>1 and p.distance_to(town.p)<town.radius*(.3 if town.size==2 else .42) else 1

static func pick(table:Dictionary,quarter:int,rng:RandomNumberGenerator)->String:
	var sum=0.
	for k in table:sum+=table[k][quarter]
	var roll=rng.randf()*sum
	for k in table:
		roll-=table[k][quarter]
		if roll<0.:return k
	return table.keys()[0]

static func at_kerb(g:Dictionary,rng:RandomNumberGenerator,p:Vector2,dir:Vector2,wide:float):
	# From the houses to the road: the frame's +z.
	var yaw=dir.angle()
	var out=Vector2(-dir.y,dir.x)
	if not Rect2(g.chunk.origin,Vector2.ONE*64.).has_point(p-out*5.6*wide):return
	var quarter=quarter_of(g.town,p)
	if rng.randf()>[.74,.48,.56,.7][quarter]*(.7 if g.town.size<3 else 1.):return
	var kind=pick(THINGS,quarter,rng)
	# Panic left more in the streets, a town that was led out in order next to nothing.
	if kind in ["heap","cases","trolley","pram","put_out"] and g.fate in ["orderly","silent"] and rng.randf()<.75:return
	if Era.whole>0. and kind in ["heap","cases","trolley","pram","put_out","pit","drums","pallets"]:return
	var o=THINGS[kind]
	if to_joint(g,p)<9.6*wide+o[4]:return
	# The pavement of an avenue is as much wider as its lanes are.
	var q=p-out*(4.96*wide+o[6]*lerpf(1.,wide,.5))+dir*rng.randf_range(-.9,.9)
	set_up(g,kind,rng,q,yaw,Vector2(o[4],o[5]))

static func set_up(g:Dictionary,kind:String,rng:RandomNumberGenerator,q:Vector2,yaw:float,half:Vector2,more:={})->bool:
	var chunk=g.chunk
	if not room_for(g,q,yaw,half):return false
	if absf(L.road_at(q)[0])<4.8:return false
	var wear=Decay.condition_at(q)
	var v=new(chunk,q,yaw,chunk.floor_at(q).y)
	v.b.tag=Vector2(5.,clampf(.22+.6*wear,.25,.8)*(1.-Era.whole))
	# The slope of the street, so that long things lie on it.
	match kind:
		"bollards":v.bollards(rng)
		"hydrant":v.hydrant(rng,wear)
		"cabinet":v.cabinet(rng,wear)
		"basket":v.basket(rng)
		"postbox":v.postbox(rng)
		"phone":v.phone(rng,wear)
		"meters":v.meters(rng)
		"planter":v.planter(rng)
		"rack":v.rack(rng)
		"tables":v.tables(rng,g.fate)
		"seat":Lots.bench(v.b,Vector3.ZERO)
		"poster":v.poster(rng,wear)
		"vending":v.vending(rng)
		"sign":v.sign(more.get("what",ALONG[rng.randi_range(0,ALONG.size()-1)]),rng,wear)
		"names":v.name_plate(more.names,more.turn,rng,wear)
		"heap":v.heap(rng)
		"cases":v.cases(rng)
		"trolley":v.trolley(rng)
		"pram":v.pram(rng)
		"put_out":v.put_out(rng)
		"pallets":v.pallets(rng)
		"drums":v.drums(rng)
		"pit":v.pit(rng,wear)
		"end":v.dead_end(rng,half.x)
	v.finish()
	settle(g,q,yaw,half)
	chunk.kerbside.append([kind,q,yaw,half])
	var find={"heap":"bin","basket":"bin","cases":"luggage","vending":"vending","trolley":"bin"}.get(kind,"")
	if find!="" and (kind!="basket" or rng.randf()<.4):chunk.places.append([find,q,flank(q,yaw,Vector2(maxf(half.x,half.y),half.y))])
	return true

# Every so often something lies on the road itself, never on both lanes.
static func on_road(g:Dictionary,rng:RandomNumberGenerator,p:Vector2,dir:Vector2,wide:float,s):
	if Era.whole>0.:return
	var chunk=g.chunk
	p+=dir*rng.randf_range(-11.,11.)
	if not Rect2(chunk.origin,Vector2.ONE*64.).has_point(p):return
	if rng.randf()>[.8,.56,.66,.62][quarter_of(g.town,p)]:return
	var kind=pick(ROAD,quarter_of(g.town,p),rng)
	if g.fate in ["orderly","silent"] and kind in ["skid","lost","glass"] and rng.randf()<.7:return
	var long:float=ROAD[kind][4]
	if to_joint(g,p)<11.6*wide+long or L.on_bridge(p):return
	# It is still the street here, and straight.
	for k in [-1.,1.]:
		var road=L.road_at(p+dir*long*k)
		if absf(road[0])>.7*wide or road[1]!=L.PAVING or road[7]!=0. or absf(Vector2(road[4],road[5]).dot(dir))<.99:return
	var out=Vector2(-dir.y,dir.x)
	var yaw=dir.angle()
	var wear=Decay.condition_at(p)
	# Middle of the outer lane. On an avenue the second lane stays open as well.
	var z:float={"works":3.1,"lamp":3.4,"rubble":4.1,"branch":3.9,"cones":2.8,"lost":3.2,"tyres_":4.}.get(kind,rng.randf_range(1.6,3.4))
	var q=p-out*(z+4.74*(wide-1.))
	var solid=kind in ["works","cones","lamp","rubble","branch","lost","tyres_"]
	var half=Vector2(long,{"works":1.25,"lamp":1.4,"branch":.9,"rubble":.7}.get(kind,.6))
	if solid and (not room_for(g,q,yaw,half,.35) or not Rect2(chunk.origin,Vector2.ONE*64.).grow(-long*.7).has_point(q)):return
	var v=new(chunk,q,yaw,chunk.floor_at(q).y)
	v.b.tag=Vector2(5.,clampf(.22+.6*wear,.25,.8))
	match kind:
		"works":v.works(rng)
		"cones":v.cones(rng)
		"lamp":v.fallen_lamp(rng)
		"rubble":v.rubble(rng)
		"branch":v.branch(rng)
		"lost":v.lost(rng)
		"tyres_":v.old_tyres(rng)
		"burst":v.burst(rng)
		"skid":v.skid(rng)
		"glass":v.glass(rng)
		"papers":v.papers(rng,7+rng.randi_range(0,6),Vector2(3.,1.6))
		"stain":v.stain(rng)
	v.finish()
	chunk.kerbside.append([kind,q,yaw,half])
	if solid:settle(g,q,yaw,half)
	if kind=="works" and rng.randf()<.6:chunk.places.append(["toolbox",q+dir*3.2,flank(q,yaw,Vector2(3.4,1.))])
	if kind=="lost":chunk.places.append(["luggage",q,flank(q,yaw,Vector2(1.4,.7))])

# --- Paint, corners and ends --------------------------------------------------------------

# Parking bays before the shops: a short line every five and a half metres.
static func bays(g:Dictionary,s,a:Vector2,dir:Vector2,length:float,wide:float):
	var chunk=g.chunk
	var t=ceilf(s[7]/EVERY_)*EVERY_
	var b=chunk.flat
	var old=b.tag
	b.tag=Vector2(5.,.21)
	while t<s[7]+length:
		var p=a+dir*(t-s[7])
		var n=roundi(t/EVERY_)
		t+=EVERY_
		if not chunk.inside(p) or quarter_of(g.town,p)!=0 or to_joint(g,p)<15.*wide:continue
		var wear=Decay.condition_at(p)
		for side in [1.,-1.]:
			# Whole stretches of a street have them, others none.
			if L.hash2(int(s[9])*31+int(s[10])*17+int(s[11]),floori(n/9.)*2+int(side),911)>.5:continue
			if L.hash2(n,int(s[11])+int(side),912)<.1+wear*.35:continue
			b.chill=chunk.near(p)[2]
			var out=dir.orthogonal()*side
			var paint=Roads.PAINT.lerp(Roads.ASPHALT,.2+wear*.45)
			var mid=4.4*wide-1.
			Roads.decal(b,p+out*mid,out*lerpf(1.,.7,L.hash2(n,int(side),913)*wear),dir*.055,paint)
			if L.hash2(n,int(side),914)>.25+wear*.3:Roads.decal(b,p+out*(mid-1.)+dir*.35,dir*.35,out*.055,paint)
	b.tag=old

# What belongs to a junction: where to wait, which way the lanes lead, who gives way, and the
# names of the streets.
static func corners(g:Dictionary,own:Array):
	var chunk=g.chunk
	var b=chunk.flat
	for i in g.joints.size():
		var x:Vector2=g.joints[i]
		var rng=RandomNumberGenerator.new()
		rng.seed=hash(Vector2i(roundi(x.x),roundi(x.y)))^L.SEED^70707
		var busy=quarter_of(g.town,x)!=1
		var broad=1.
		var arms=[]
		for s in own:
			var a=Vector2(s[0],s[1])
			var e=Vector2(s[2],s[3])
			if Geometry2D.get_closest_point_to_segment(x,a,e).distance_to(x)>1.:continue
			broad=maxf(broad,1./s[12])
			for tip in [a,e]:
				if tip.distance_to(x)<2.:continue
				var away=(tip-x).normalized()
				if arms.all(func(o):return o[0].dot(away)<.95):arms.append([away,1./s[12],s])
		# Nobody stops for a line at a roundabout.
		var round_about=false
		if g.town.size==4:
			var c=(Cityplan.plan(g.town,x)/Cityplan.PITCH).round()
			round_about=Cityplan.island(g.town,int(c.x),int(c.y))>0. and Cityplan.world(g.town,c*Cityplan.PITCH).distance_to(x)<7.
		var crossing=0.
		for o in arms:crossing=maxf(crossing,o[1])
		for o in arms:
			var away:Vector2=o[0]
			var wide:float=o[1]
			# He who comes in drives against `away`, on the right.
			var right=Vector2(away.y,-away.x)
			var cross=1.
			for u in arms:if absf(u[0].dot(away))<.5:cross=maxf(cross,u[1])
			var line=(8. if cross<1.1 else 11.6)+2.3
			var wear=Decay.condition_at(x+away*line)
			var paint=Roads.PAINT.lerp(Roads.ASPHALT,.16+wear*.45)
			var old=b.tag
			b.tag=Vector2(5.,.21)
			var c=x+away*line+right*2.2*wide
			var fine=wide>.9 and still(c-right*2.2*wide,away)
			if fine and not round_about and chunk.inside(c):
				b.chill=chunk.near(c)[2]
				# In pieces, as the tyres left it.
				var n=4 if wide<1.1 else 7
				for k in n:
					if rng.randf()<wear*.3:continue
					Roads.decal(b,c+right*((k+.5)/n-.5)*3.9*wide,right*(1.9*wide/n),away*.17,paint)
			if fine and busy:
				var lanes=[2.] if wide<1.1 else [2.*wide-1.75,2.*wide+1.75]
				for k in lanes.size():
					var at=x+away*(line+6.)+right*lanes[k]
					if chunk.inside(at) and still(at-right*lanes[k],away) and rng.randf()>wear*.4:arrow(chunk,at,-away,0 if lanes.size()>1 and k==0 or arms.size()>3 and rng.randf()<.5 else 1,paint)
			b.tag=old
			if fine and rng.randf()<(.55 if not round_about else .8):
				var what="round" if round_about else JUNCTION[rng.randi_range(0,JUNCTION.size()-1)]
				if wide<crossing-.1 and not round_about:what="halt" if rng.randf()<.5 else "yield"
				var post=x+away*(line-.4)+right*(4.96*wide+.42)
				set_up(g,"sign",rng,post,(away).angle()-PI*.5,Vector2(.4,.14),{"what":what})
		if arms.size()<3 or rng.randf()>.8:continue
		# The names of both streets on one post, on whichever corner has room.
		var from=rng.randi_range(0,arms.size()-1)
		for k in arms.size():
			var o=arms[(from+k)%arms.size()]
			var side:Vector2=Vector2(-o[0].y,o[0].x)
			var beside=1.
			for u in arms:if absf(u[0].dot(o[0]))<.5:beside=maxf(beside,u[1])
			var at=x+o[0]*(5.7*beside+.3)+side*(5.5*o[1]+.2)
			var u:Vector2=o[0]
			var pair=[street_name(o[2]),""]
			for w in arms:if absf(w[0].dot(u))<.5:pair[1]=street_name(w[2])
			var yaw=u.angle()
			# So that the plates can be read from where the camera is.
			if Vector2(0,1).rotated(yaw).y<0.:yaw+=PI
			if set_up(g,"names",rng,at,yaw,Vector2(.3,.3),{"names":pair,"turn":0.}):break

# The street goes straight on here.
static func still(p:Vector2,dir:Vector2)->bool:
	var road=L.road_at(p)
	return int(road[1])==L.PAVING and road[7]==0. and absf(road[0])<.8 and absf(Vector2(road[4],road[5]).dot(dir))>.96 and not L.on_bridge(p)

static func street_name(s)->String:
	var pick_=L.hash2(int(s[9])*37+int(s[11]),int(s[10])*53,915)
	return NAMES[int(pick_*NAMES.size())]+(" ST." if s[12]<1. else " LN.")

# An arrow on the lane, pointing `to`. turn 1: straight on and to the right.
static func arrow(chunk,p:Vector2,to:Vector2,turn:int,paint:Color):
	var b=chunk.flat
	b.chill=chunk.near(p)[2]
	var right=Vector2(-to.y,to.x)
	var tri=func(u:Vector2,v:Vector2,w:Vector2):
		var c=[u,v,w].map(func(o):return chunk.floor_at(p+to*o.y+right*o.x,.037))
		if (c[1]-c[0]).cross(c[2]-c[0]).y<0.:b.tri(c[0],c[2],c[1],paint)
		else:b.tri(c[0],c[1],c[2],paint)
	Roads.decal(b,p-to*.4,to*1.1,right*.075,paint)
	tri.call(Vector2(-.32,.7),Vector2(.32,.7),Vector2(0.,1.75))
	if turn==1:
		Roads.decal(b,p-to*.35+right*.3,right*.3,to*.075,paint)
		tri.call(Vector2(.6,-.65),Vector2(.6,-.05),Vector2(1.15,-.35))

# A street that leads nowhere says so, and somebody has closed it off.
static func ends(g:Dictionary,all:Array,own:Array):
	var chunk=g.chunk
	for s in own:
		for k in 2:
			var tip=Vector2(s[k*2],s[k*2+1])
			if not chunk.inside(tip):continue
			var other=Vector2(s[2-k*2],s[3-k*2])
			var open=true
			for o in all:
				if is_same(o,s):continue
				if Geometry2D.get_closest_point_to_segment(tip,Vector2(o[0],o[1]),Vector2(o[2],o[3])).distance_to(tip)<4.6:open=false
			if not open:continue
			var dir=(tip-other).normalized()
			var rng=RandomNumberGenerator.new()
			rng.seed=hash(Vector2i(roundi(tip.x),roundi(tip.y)))^L.SEED^80808
			if rng.randf()<.2:continue
			var wide=1./s[12]
			var v=new(chunk,tip+dir*.6,dir.angle()+PI*.5,chunk.floor_at(tip+dir*.6).y)
			v.b.tag=Vector2(5.,.5)
			if not room_for(g,v.p,v.yaw,Vector2(3.8*wide,.3),.2):continue
			v.dead_end(rng,3.8*wide)
			v.finish()
			settle(g,v.p,v.yaw,Vector2(3.8*wide,.3))
			chunk.kerbside.append(["end",v.p,v.yaw,Vector2(3.8*wide,.3)])
			var right=Vector2(-dir.y,dir.x)
			set_up(g,"sign",rng,tip-dir*1.5+right*(4.96*wide+.42),dir.angle()+PI*.5,Vector2(.4,.14),{"what":"blind"})
			if rng.randf()<.6:set_up(g,"heap",rng,tip-dir*3.4-right*(4.96*wide+.8),dir.angle(),Vector2(1.2,.6))

# Between the walls of an alley: washing nobody took in, crates and bags.
static func alley(g:Dictionary,s,a:Vector2,dir:Vector2,length:float):
	var chunk=g.chunk
	var t=ceilf(s[7]/6.5)*6.5
	while t<s[7]+length:
		var p=a+dir*(t-s[7])
		var n=roundi(t/6.5)
		t+=6.5
		if not chunk.inside(p) or absf(L.road_at(p)[0])>.7 or L.road_at(p)[6]<1.3:continue
		var rng=dice(s,n,0.,6.5)
		var half=4.5/s[12]
		if to_joint(g,p)<9.:continue
		var roll=rng.randf()
		var v=new(chunk,p,dir.angle(),chunk.floor_at(p).y)
		v.b.tag=Vector2(5.,.4)
		if roll<.4:
			v.washing(rng,half+.25)
			chunk.kerbside.append(["washing",p,dir.angle(),Vector2(.2,half)])
		elif roll<.75:
			var side=1. if rng.randf()<.5 else -1.
			var q=p+Vector2(-dir.y,dir.x)*side*(half-.45)
			var yaw=dir.angle()+(PI if side>0. else 0.)
			v.finish()
			if room_for(g,q,yaw,Vector2(.9,.42),.1):
				v=new(chunk,q,yaw,chunk.floor_at(q).y)
				v.b.tag=Vector2(5.,.4)
				if rng.randf()<.5:v.crates(rng)
				else:
					v.heap(rng,.7)
					chunk.places.append(["bin",q,flank(q,yaw,Vector2(.9,.42))])
				settle(g,q,yaw,Vector2(.9,.42))
				chunk.kerbside.append(["heap",q,yaw,Vector2(.9,.42)])
			else:continue
		v.finish()

# --- Things at the kerb -------------------------------------------------------------------

func rod(a:Vector3,c:Vector3,r:float,col:Color,n:=5):b.rod(a,c,r,col,n,-1,false)

# Everything since `from` leans over about its foot. way: towards which side.
func lean(from:int,x:float,z:float,angle:float,way:float):
	var foot=Vector3(x,0,z)
	b.place(from,foot,Basis(Vector3(cos(way),0,sin(way)),angle),foot)

# A flat shape upright in the frame, its front towards +z and its back bare metal.
func shape(c:Vector3,line:Array,col:Color,back:=true):
	for k in range(1,line.size()-1):
		b.tri(c+flat3(line[0]),c+flat3(line[k]),c+flat3(line[k+1]),col)
		if back:b.tri(c+flat3(line[0])+Vector3(0,0,-.02),c+flat3(line[k+1])+Vector3(0,0,-.02),c+flat3(line[k])+Vector3(0,0,-.02),Color("77797a"))

static func flat3(v:Vector2)->Vector3:return Vector3(v.x,v.y,0.)
static func ring(r:float,n:int,turn:=0.)->Array:return range(n).map(func(k):return Vector2.from_angle(turn+k*TAU/n)*r)
static func plate_(w:float,h:float)->Array:return [Vector2(-w,-h)*.5,Vector2(w,-h)*.5,Vector2(w,h)*.5,Vector2(-w,h)*.5]

func bollards(rng:RandomNumberGenerator):
	var iron=rng.randf()<.5
	for k in 3:
		var x=(k-1)*1.6
		var from=b.verts.size()
		if iron:
			rod(Vector3(x,0,0),Vector3(x,.78,0),.07,DARK,6)
			b.rod(Vector3(x,.76,0),Vector3(x,.9,0),.09,DARK.lightened(.1),6,.03)
			rod(Vector3(x,.58,0),Vector3(x,.66,0),.075,WHITE*.9,6)
		else:
			b.rod(Vector3(x,0,0),Vector3(x,.5,0),.2,Color("9b968a"),7,.16)
			b.rod(Vector3(x,.5,0),Vector3(x,.62,0),.16,Color("a8a397"),7,.05)
		if rng.randf()<.28:lean(from,x,0,rng.randf_range(.25,1.45),rng.randf()*TAU)
		loose(from,"post",x,0,[[x,0.,.17]],.8)

func hydrant(rng:RandomNumberGenerator,wear:float):
	var col=RED_.lerp(RUST,wear*.5)
	var from=b.verts.size()
	b.rod(Vector3.ZERO,Vector3(0,.1,0),.2,DARK,7)
	b.rod(Vector3(0,.1,0),Vector3(0,.62,0),.13,col,7,.115)
	b.rod(Vector3(0,.62,0),Vector3(0,.8,0),.16,col*.9,7,.05)
	for s in [-1.,1.]:b.rod(Vector3(s*.1,.48,0),Vector3(s*.24,.48,0),.06,col*.8,5)
	b.rod(Vector3(0,.42,.1),Vector3(0,.42,.24),.075,Color("a9a59a"),5)
	var run=rng.randf()<.3
	if run:lean(from,0,0,rng.randf_range(.3,.8),rng.randf()*TAU)
	loose(from,"post",0,0,[[0.,0.,.2]],.8)
	# It ran until there was no pressure left.
	if run:mud(Vector3(.3,0,1.2),Vector2(1.7,1.3),rng)

func cabinet(rng:RandomNumberGenerator,wear:float):
	var col=Color(["7f8b83","8f9391","6f7f86"][rng.randi_range(0,2)])
	var from=b.verts.size()
	box(0,.06,0,1.44,.12,.5,Color("8e8c86"))
	box(0,.72,0,1.3,1.2,.4,col)
	box(0,1.35,0,1.42,.07,.52,col*.85)
	if rng.randf()<.3+wear*.3:
		# Somebody was after the copper.
		box(-.31,.72,.205,.56,1.04,.02,DARK)
		for k in 3:rod(Vector3(-.5+k*.16,1.1,.2),Vector3(-.55+k*.2+rng.randf()*.1,.2,.42),.018,Color(["b8573a","3a5f8f","c9a13b"][k]),3)
		box(-.86,.7,.4,.03,1.04,.56,col*.93,Basis(Vector3.UP,.5))
	else:box(-.31,.72,.206,.02,1.,.01,DARK)
	box(.31,.72,.206,.02,1.,.01,DARK)
	box(0,.72,.206,.02,1.12,.012,DARK)
	card3(Vector3(.33,1.,.212),.26,.24,Color("d8a92c"))
	loose(from,"frame",0,0,[[-.42,0.,.26],[0.,0.,.26],[.42,0.,.26]],1.4)

func card3(c:Vector3,w:float,h:float,col:Color):shape(c,plate_(w,h),col,false)

func basket(rng:RandomNumberGenerator):
	var col=Color(["4f7a55","5f6f78","a8643a"][rng.randi_range(0,2)])
	var from=b.verts.size()
	if rng.randf()<.5:
		rod(Vector3(0,0,-.16),Vector3(0,1.1,-.16),.035,POST)
		b.rod(Vector3(0,.42,.05),Vector3(0,.95,.05),.16,col,7,.21)
	else:b.rod(Vector3(0,.03,0),Vector3(0,.86,0),.21,col,8,.25)
	var full=rng.randf()
	if full<.6:box(0,.97,.02,.34,.2,.32,Color(BAGS[rng.randi_range(0,3)]),Basis(Vector3.UP,rng.randf()*3.))
	var over=rng.randf()<.35
	if over:lean(from,0,0,1.42,rng.randf_range(-.5,.5))
	loose(from,"drum" if over else "post",0,0,[[0.,0.,.24]],1.)
	if over or full<.35:papers(rng,4,Vector2(1.,.8))

func postbox(rng:RandomNumberGenerator):
	var from=b.verts.size()
	var col=Color("d2a52e")
	box(0,.4,0,.12,.8,.12,DARK)
	box(0,1.05,0,.56,.72,.42,col)
	box(0,1.45,0,.6,.08,.46,col*.88)
	box(0,1.24,.216,.36,.05,.02,DARK)
	b.tag.x=0.
	Sign.text(b,0,1.02,.225,"POST",.03,Color("2b3b6b"))
	b.tag.x=5.
	if rng.randf()<.3:lean(from,0,0,rng.randf_range(.1,.3),rng.randf()*TAU)
	loose(from,"frame",0,0,[[0.,0.,.3]],1.5)

func phone(rng:RandomNumberGenerator,wear:float):
	var from=b.verts.size()
	var col=Color("2c6f8f").lerp(Color("7f8a8c"),wear*.4)
	box(0,.04,0,1.,.08,.96,Color("8e8c86"))
	for x in [-.46,.46]:for z in [-.44,.44]:box(x,1.12,z,.07,2.1,.07,col)
	box(0,2.22,0,1.06,.2,1.02,col)
	box(0,1.12,-.44,.86,1.9,.03,GLASS)
	for x in [-.46,.46]:if rng.randf()>.2+wear*.5:box(x,1.3,0,.02,1.3,.8,GLASS)
	box(0,1.3,-.34,.36,.6,.16,Color("5d6468"))
	box(0,1.42,-.25,.22,.16,.02,DARK)
	# The receiver hangs down on its cord.
	rod(Vector3(-.14,1.4,-.24),Vector3(-.12,.72,-.12),.012,DARK,3)
	box(-.12,.66,-.12,.06,.2,.06,DARK)
	b.tag.x=0.
	Sign.text(b,0,2.22,.515,"TELEFON",.03,WHITE)
	b.tag.x=5.
	if rng.randf()<.16:lean(from,0,.4,1.5,0.)
	loose(from,"shelter",0,0,[[-.25,0.,.45],[.25,0.,.45]],2.2)
	shards(rng,5,Vector2(.8,.8))

func meters(rng:RandomNumberGenerator):
	for x in [-1.4,1.4]:
		var from=b.verts.size()
		rod(Vector3(x,0,0),Vector3(x,1.05,0),.035,POST)
		box(x,1.2,0,.2,.3,.14,Color("59646a"))
		card3(Vector3(x,1.24,.075),.13,.1,Color("b9c2bc"))
		if rng.randf()<.3:lean(from,x,0,rng.randf_range(.2,1.3),rng.randf()*TAU)
		loose(from,"post",x,0,[[x,0.,.14]],1.3)

func planter(rng:RandomNumberGenerator):
	var from=b.verts.size()
	var stone=Color("a5a094")
	box(0,.25,0,1.6,.5,.66,stone)
	box(0,.53,0,1.68,.08,.74,stone*1.06)
	box(0,.56,0,1.44,.04,.5,Color("4a3b2b"))
	loose(from,"stone",0,0,[[-.5,0.,.36],[0.,0.,.36],[.5,0.,.36]],.6)
	for k in 5:
		var h=rng.randf_range(.3,.85)
		b.tag=Vector2(6.,rng.randf())
		box(rng.randf_range(-.6,.6),.55+h*.42,rng.randf_range(-.14,.14),.42,h,.42,PLANT*rng.randf_range(.75,1.1),Basis(Vector3.UP,rng.randf()*3.))
	b.tag=Vector2(5.,.3)
	Lots.weeds(b,rng,Vector3(0,.5,0),6,.7)

func rack(rng:RandomNumberGenerator):
	var from=b.verts.size()
	for k in 4:
		var x=-.9+k*.6
		for z in [-.35,.35]:rod(Vector3(x,0,z),Vector3(x,.72,z*.6),.022,POST,4)
		rod(Vector3(x,.72,-.21),Vector3(x,.72,.21),.022,POST,4)
	box(0,.03,-.36,2.1,.05,.06,POST*.8)
	loose(from,"frame",0,0,[[-.8,0.,.34],[0.,0.,.34],[.8,0.,.34]],.8)
	for k in rng.randi_range(0,2):bike(Vector3(-.6+k*1.2,0,.05),rng,rng.randf()<.35)

# A bicycle standing across the kerb; more often than not a wheel is gone.
func bike(c:Vector3,rng:RandomNumberGenerator,down:bool):
	var from=b.verts.size()
	var col=Color(["a8402f","2f5f94","d1cbb8","3d6b4c","2f3336"][rng.randi_range(0,4)])
	var gone=rng.randi_range(0,3)
	for k in 2:
		if gone==k:continue
		var o=c+Vector3(0,.33,-.52+k*1.04)
		var last=o+Vector3(0,.33,0)
		for i in range(1,9):
			var a=i*TAU/8.
			var next=o+Vector3(0,cos(a),sin(a))*.33
			rod(last,next,.022,DARK,3)
			last=next
	var seat=c+Vector3(0,.82,-.2)
	var head=c+Vector3(0,.86,.36)
	var pedal=c+Vector3(0,.32,-.04)
	for o in [[seat,pedal],[pedal,head],[c+Vector3(0,.74,-.18),c+Vector3(0,.76,.36)],[pedal,c+Vector3(0,.33,-.52)],[head,c+Vector3(0,.33,.52)],[seat,c+Vector3(0,.33,-.52)]]:rod(o[0],o[1],.02,col,4)
	b.box(seat+Vector3(0,.05,-.02),Vector3(.12,.05,.24),DARK)
	rod(head+Vector3(-.24,.12,0),head+Vector3(.24,.12,0),.018,DARK,4)
	rod(head,head+Vector3(0,.12,0),.018,DARK,4)
	if down:lean(from,c.x,c.z,1.42,PI*.5)
	loose(from,"drum",c.x,c.z,[[c.x,c.z-.3,.24],[c.x,c.z+.3,.24]],.6 if down else 1.)

func tables(rng:RandomNumberGenerator,fate:String):
	for x in [-.85,.85]:
		if rng.randf()<.8:Lots.table(b,rng,Vector3(x,0,rng.randf_range(-.1,.1)),fate not in ["orderly","silent"])
	if rng.randf()<.55:
		# A parasol, open or thrown over.
		var from=b.verts.size()
		var cloth=Color(["b5483a","c9a24a","5f7f86","d8cfb8","4f7a55"][rng.randi_range(0,4)])
		rod(Vector3(0,0,-.3),Vector3(0,2.2,-.3),.03,POST)
		b.rod(Vector3(0,1.95,-.3),Vector3(0,2.4,-.3),1.15,cloth,8,.05,false)
		b.rod(Vector3(0,.0,-.3),Vector3(0,.09,-.3),.26,Color("8e8c86"),7)
		var over=rng.randf()<.5
		if over:lean(from,0,-.3,1.35,rng.randf_range(-.6,.6)+PI)
		loose(from,"light",0,-.3,[[0.,-.3,.26]],.5 if over else 2.3)

func poster(rng:RandomNumberGenerator,wear:float):
	var from=b.verts.size()
	for x in [-.62,.62]:box(x,.35,0,.08,.7,.1,DARK)
	box(0,1.45,0,1.36,1.8,.16,Color("4d555a"))
	var paper=Color(["c9b98f","a7b7bd","c98f6a","9fae86"][rng.randi_range(0,3)])
	for s in [1.,-1.]:
		var turn=Basis(Vector3.UP,0. if s>0. else PI)
		b.quad(turn*Vector3(-.58,.65,.09),turn*Vector3(.58,.65,.09),turn*Vector3(.58,2.25,.09),turn*Vector3(-.58,2.25,.09),paper)
		var ink=Color(["8c3b3b","2b3b48","3d6b45"][rng.randi_range(0,2)])
		b.quad(turn*Vector3(-.5,1.5,.1),turn*Vector3(.5,1.5,.1),turn*Vector3(.5,2.15,.1),turn*Vector3(-.5,2.15,.1),ink)
		for k in 3:b.quad(turn*Vector3(-.45,.85+k*.16,.1),turn*Vector3(.1+k*.15,.85+k*.16,.1),turn*Vector3(.1+k*.15,.92+k*.16,.1),turn*Vector3(-.45,.92+k*.16,.1),DARK.lightened(.2))
		# The rain has taken a corner of it.
		if rng.randf()<.3+wear*.5:b.tri(turn*Vector3(.6,.64,.11),turn*Vector3(.6,.64+rng.randf_range(.5,1.2),.11),turn*Vector3(.6-rng.randf_range(.4,.9),.64,.11),Color("4d555a"))
	loose(from,"shelter",0,0,[[-.5,0.,.22],[0.,0.,.22],[.5,0.,.22]],2.3)

func vending(rng:RandomNumberGenerator):
	var from=b.verts.size()
	var col=Color(["a8322b","2b5f94","3b7a55"][rng.randi_range(0,2)])
	box(0,.95,0,.94,1.84,.76,col)
	box(-.12,1.15,.385,.6,1.1,.02,GLASS)
	for k in 4:for i in 3:if rng.randf()<.35:box(-.3+i*.18,.75+k*.25,.4,.07,.14,.02,Color(["c0392b","d9a13b","d8d4c8","3d7a4c"][rng.randi_range(0,3)]))
	box(.32,1.2,.39,.14,.5,.02,DARK)
	box(-.05,.32,.39,.6,.2,.02,DARK)
	if rng.randf()<.3:lean(from,0,.36,1.5,0.)
	loose(from,"frame",0,0,[[-.22,0.,.4],[.22,0.,.4]],1.9)

# --- Signs --------------------------------------------------------------------------------

func sign(what:String,rng:RandomNumberGenerator,wear:float):
	var from=b.verts.size()
	var red=RED_.lerp(Color("8a5a4a"),wear*.5)
	var white=WHITE.lerp(Color("a9a08c"),wear*.5)
	var blue=BLUE_.lerp(Color("5f7486"),wear*.45)
	rod(Vector3(0,0,-.03),Vector3(0,2.45,-.03),.03,POST)
	var c=Vector3(0,2.1,.02)
	var on=Vector3(0,0,.012)
	match what:
		"halt":
			shape(c,ring(.4,8,PI/8.),white)
			shape(c+on,ring(.36,8,PI/8.),red,false)
			b.tag.x=0.
			Sign.text(b,0,2.1,.05,"DUR",.045,white)
			b.tag.x=5.
		"yield":
			shape(c,ring(.46,3,-PI*.5),red)
			shape(c+on+Vector3(0,.01,0),ring(.29,3,-PI*.5),white,false)
		"ahead","school":
			shape(c,ring(.46,3,PI*.5),red)
			shape(c+on-Vector3(0,.01,0),ring(.29,3,PI*.5),white,false)
			# Somebody walking, or two of them.
			for x in ([-.07,.07] if what=="school" else [0.]):
				shape(c+on*2.+Vector3(x,-.04,0),plate_(.05,.17),DARK,false)
				shape(c+on*2.+Vector3(x,.08,0),plate_(.05,.05),DARK,false)
		"closed":
			shape(c,ring(.38,10),red)
			shape(c+on,plate_(.54,.12),white,false)
		"stop_no","round":
			shape(c,ring(.38,10),red if what=="stop_no" else white)
			shape(c+on,ring(.31,10),blue,false)
			if what=="stop_no":shape(c+on*2.,[Vector2(-.24,.18),Vector2(-.18,.24),Vector2(.24,-.18),Vector2(.18,-.24)].map(func(v):return Vector2(-v.x,v.y)),red,false)
			else:
				for k in 3:
					var a=k*TAU/3.
					shape(c+on*2.,[Vector2.from_angle(a)*.2,Vector2.from_angle(a+.5)*.12,Vector2.from_angle(a+1.2)*.2,Vector2.from_angle(a+.6)*.25],white,false)
		"speed":
			shape(c,ring(.38,10),red)
			shape(c+on,ring(.3,10),white,false)
			b.tag.x=0.
			Sign.text(b,0,2.1,.05,"30",.052,DARK)
			b.tag.x=5.
		"one_way":
			shape(c,plate_(.95,.3),blue)
			shape(c+on,plate_(.5,.07).map(func(v):return v+Vector2(-.08,0.)),white,false)
			shape(c+on,[Vector2(.16,-.11),Vector2(.36,0.),Vector2(.16,.11)],white,false)
		"blind":
			shape(c,plate_(.6,.6),blue)
			shape(c+on+Vector3(0,-.07,0),plate_(.1,.36),white,false)
			shape(c+on+Vector3(0,.15,0),plate_(.36,.12),red,false)
		_:
			shape(c,plate_(.56,.56),blue)
			b.tag.x=0.
			Sign.text(b,0,2.1,.05,"P",.085,white)
			b.tag.x=5.
	var roll=rng.randf()
	if roll<.1+wear*.12:lean(from,0,0,1.5,rng.randf()*TAU)
	elif roll<.34:lean(from,0,0,rng.randf_range(.06,.3),rng.randf()*TAU)
	loose(from,"post",0,0,[[0.,0.,.13]],2.4 if roll>.22 else .3)

# Two plates on one post, one along each street.
func name_plate(names:Array,turn:float,rng:RandomNumberGenerator,wear:float):
	var from=b.verts.size()
	var blue=BLUE_.lerp(Color("5f7486"),wear*.4)
	rod(Vector3.ZERO,Vector3(0,2.75,0),.035,POST)
	for k in 2:
		var label:String=names[k]
		if label=="":continue
		var here=b.verts.size()
		var w=(label.length()*4+3)*.034
		# Both sides can be read.
		for s in [0.,PI]:
			var side=b.verts.size()
			b.tag.x=0.
			card3(Vector3(w*.5+.03,2.6-k*.3,.02),w,.27,blue)
			Sign.text(b,w*.5+.03,2.6-k*.3,.035,label,.034,WHITE)
			b.tag.x=5.
			if s>0.:
				# Turned about the middle of the plate, not about the post.
				b.place(side,Vector3(w*.5+.03,0,0),Basis(Vector3.UP,PI),Vector3(w*.5+.03,0,0))
		if k==1:b.place(here,Vector3.ZERO,Basis(Vector3.UP,-PI*.5 if turn==0. else turn),Vector3.ZERO)
	if rng.randf()<.2:lean(from,0,0,rng.randf_range(.08,.35),rng.randf()*TAU)
	loose(from,"post",0,0,[[0.,0.,.14]],2.7)

# --- What people left ---------------------------------------------------------------------

func heap(rng:RandomNumberGenerator,scale_:=1.):
	var n=rng.randi_range(4,7) if scale_>=1. else 3
	for k in n:
		var x=rng.randf_range(-.95,.95)*scale_
		var z=rng.randf_range(-.38,.38)*scale_
		var r=rng.randf_range(.2,.32)
		var from=b.verts.size()
		var col=Color(BAGS[rng.randi_range(0,3)])
		var y=.3*float(k>4)
		b.rod(Vector3(x,y,z),Vector3(x,y+r*1.1,z),r,col,6,r*.82)
		b.rod(Vector3(x,y+r*1.1,z),Vector3(x+.04,y+r*1.75,z),r*.82,col*1.15,6,.05)
		loose(from,"bag",x,z,[[x,z,r*.8]],.5)
	for k in 2:
		var from=b.verts.size()
		var x=rng.randf_range(-1.,1.)*scale_
		box(x,.18,.3,.5,.36,.4,Color("a8804e")*rng.randf_range(.8,1.05),Basis(Vector3.UP,rng.randf()*3.))
		loose(from,"crate",x,.3,[[x,.3,.26]],.4)
	papers(rng,4,Vector2(1.5,.9)*scale_)

func cases(rng:RandomNumberGenerator):
	for k in rng.randi_range(2,3):
		var x=-.6+k*.6
		var z=rng.randf_range(-.25,.25)
		var col=Color(["7a3f33","2f4a5f","5a5148","3f5a45","8f7a4a"][rng.randi_range(0,4)])
		var turn=Basis(Vector3.UP,rng.randf_range(-.8,.8))
		var from=b.verts.size()
		if k==1:
			# Burst open, with what was in it.
			box(x,.09,z,.66,.18,.46,col,turn)
			box(x,.19,z,.58,.05,.38,Color("cbbfa8"),turn)
			b.box(Vector3(x,.3,z)+turn*Vector3(0,0,-.34),Vector3(.66,.44,.07),col*.9,turn*Basis(Vector3.RIGHT,-.35))
			for i in 4:box(x+rng.randf_range(-.6,.6),.04+.01*i,z+rng.randf_range(.2,.7),.34,.04,.26,Color(["9c4a3f","d6d0c0","4f6f8f","c9a24a","5f6b4a"][rng.randi_range(0,4)]),Basis(Vector3.UP,rng.randf()*3.))
		else:
			box(x,.34,z,.5,.62,.24,col,turn)
			box(x,.67,z,.2,.05,.05,DARK,turn)
			b.box(Vector3(x,.34,z)+turn*Vector3(0,0,.125),Vector3(.06,.6,.02),col*.7,turn)
		loose(from,"bag",x,z,[[x,z,.28]],.6)

func trolley(rng:RandomNumberGenerator):
	var from=b.verts.size()
	var wire=Color("9aa0a0")
	for z in [-.26,.26]:
		b.quad(Vector3(-.42,.45,z),Vector3(.42,.55,z),Vector3(.46,.98,z),Vector3(-.46,.98,z),wire)
		b.quad(Vector3(.42,.55,z),Vector3(-.42,.45,z),Vector3(-.46,.98,z),Vector3(.46,.98,z),wire*.85)
		rod(Vector3(-.36,.12,z),Vector3(-.4,.98,z),.02,wire*.8,4)
		rod(Vector3(-.36,.2,z),Vector3(.4,.2,z),.018,wire*.8,4)
		for x in [-.34,.38]:box(x,.07,z,.12,.13,.05,DARK)
	box(0,.48,0,.84,.03,.5,wire*.8)
	box(.44,.77,0,.03,.42,.5,wire)
	rod(Vector3(-.5,1.02,-.27),Vector3(-.5,1.02,.27),.03,Color("b5483a"),5)
	for k in 3:if rng.randf()<.5:box(rng.randf_range(-.25,.25),.62,rng.randf_range(-.1,.1),.26,.26,.2,Color(["a8804e","c9c2ae","5f7f86"][k]),Basis(Vector3.UP,rng.randf()*3.))
	var over=rng.randf()<.4
	if over:lean(from,0,0,1.5,rng.randf_range(-.4,.4))
	loose(from,"drum",0,0,[[-.2,0.,.32],[.2,0.,.32]],1. if not over else .6)

func pram(rng:RandomNumberGenerator):
	var from=b.verts.size()
	var col=Color(["4a5a7a","7a3f4a","4f6a55"][rng.randi_range(0,2)])
	box(0,.56,0,.72,.26,.42,col)
	b.rod(Vector3(.18,.66,-.21),Vector3(.18,.66,.21),.3,col*.85,7)
	for x in [-.28,.28]:
		for z in [-.24,.24]:b.rod(Vector3(x,.14,z-.02),Vector3(x,.14,z+.02),.14,DARK,7)
		rod(Vector3(x,.14,-.22),Vector3(-x*.6,.5,0),.016,POST,4)
	rod(Vector3(-.34,.62,0),Vector3(-.66,.98,0),.02,POST,4)
	if rng.randf()<.45:lean(from,0,0,1.45,rng.randf_range(-.4,.4))
	loose(from,"seat",0,0,[[0.,0.,.34]],.9)

# Furniture and machines that were put out, or thrown out.
func put_out(rng:RandomNumberGenerator):
	var from=b.verts.size()
	match rng.randi_range(0,3):
		0:
			var col=Color(["7a5a48","5f6b5a","6a4a55","8a7a5a"][rng.randi_range(0,3)])
			box(0,.3,0,1.8,.34,.8,col)
			box(0,.66,-.32,1.8,.56,.2,col*.92)
			for x in [-.88,.88]:box(x,.5,0,.2,.5,.8,col*.86)
			for x in [-.4,.42]:box(x,.5,.06,.74,.12,.6,col*1.12,Basis(Vector3.BACK,rng.randf_range(-.1,.1)))
			loose(from,"seat",0,0,[[-.6,0.,.42],[0.,0.,.42],[.6,0.,.42]],.9)
		1:
			# A mattress against its frame.
			box(0,.5,0,1.86,.95,.2,Color("b9ae98"),Basis(Vector3.RIGHT,.22))
			for k in 3:box(-.6+k*.6,.5,.12,.06,.9,.02,Color("8f8570"),Basis(Vector3.RIGHT,.22))
			box(0,.06,.3,1.7,.1,.5,Color("6b4d33"))
			loose(from,"seat",0,0,[[-.6,0.,.34],[0.,0.,.34],[.6,0.,.34]],1.)
		2:
			box(0,.85,0,.64,1.7,.62,Color("cfccc2"))
			box(0,.85,.316,.6,.02,.01,DARK)
			for y in [.55,1.3]:box(.25,y,.33,.03,.3,.03,Color("8f9391"))
			var over=rng.randf()<.5
			if over:lean(from,0,0,1.5,rng.randf_range(-.4,.4))
			loose(from,"crate",0,0,[[0.,0.,.4]],1.7 if not over else .6)
			from=b.verts.size()
			box(.85,.28,.1,.62,.5,.5,Color("33383c"),Basis(Vector3.UP,.5))
			box(.95,.3,.33,.46,.36,.02,Color("56666a"),Basis(Vector3.UP,.5))
			loose(from,"crate",.85,.1,[[.85,.1,.34]],.5)
		_:
			# A cupboard without doors, a chair on its back.
			box(-.45,.75,-.1,1.,1.5,.44,Color("7a5a3a"))
			box(-.45,.75,.13,.86,1.36,.02,Color("3a2c20"))
			box(-.45,.9,.15,.86,.04,.03,Color("8a6a48"))
			loose(from,"crate",-.45,-.1,[[-.7,-.1,.3],[-.2,-.1,.3]],1.5)
			from=b.verts.size()
			box(.6,.22,.1,.42,.05,.42,Color("8a6a48"),Basis(Vector3.RIGHT,1.4))
			for x in [.42,.78]:box(x,.3,.3,.04,.04,.5,Color("8a6a48"))
			loose(from,"crate",.6,.1,[[.6,.1,.3]],.5)

func pallets(rng:RandomNumberGenerator):
	var from=b.verts.size()
	var n=rng.randi_range(2,6)
	for j in n:
		var turn=Basis(Vector3.UP,rng.randf_range(-.08,.08))
		for k in 4:b.box(Vector3(0,.13+j*.15,0)+turn*Vector3(0,0,-.42+k*.28),Vector3(1.16,.03,.16),Color("9a7a50")*rng.randf_range(.8,1.05),turn)
		for x in [-.5,0.,.5]:b.box(Vector3(0,.06+j*.15,0)+turn*Vector3(x,0,0),Vector3(.1,.1,1.),Color("7a5c3a"),turn)
	loose(from,"stall",0,0,[[-.3,0.,.42],[.3,0.,.42]],.15*n)

func drums(rng:RandomNumberGenerator):
	for k in rng.randi_range(2,3):
		var x=-.65+k*.62
		var z=rng.randf_range(-.18,.18)
		var from=b.verts.size()
		var col=Color(["8a4a2f","3f5f75","6b6f45","9a8a4a"][rng.randi_range(0,3)])
		b.rod(Vector3(x,0,z),Vector3(x,.86,z),.28,col,9)
		for y in [.28,.58]:b.rod(Vector3(x,y,z),Vector3(x,y+.04,z),.295,col*.85,9,-1,false)
		if rng.randf()<.3:lean(from,x,z,1.5,rng.randf_range(-.5,.5))
		loose(from,"drum",x,z,[[x,z,.29]],.9)

# A square hole in the pavement for a tree: an iron grille, and what became of the tree.
func pit(rng:RandomNumberGenerator,wear:float):
	var from=b.verts.size()
	patch_(-.6,-.6,.6,.6,Color("4a3b2b"),.03)
	for k in 4:
		var turn=Basis(Vector3.UP,k*PI*.5)
		b.box(turn*Vector3(0,.04,.58),Vector3(1.2,.08,.08) if k%2==0 else Vector3(.08,.08,1.2),Color("55575a"))
	var bark=Color("5d4a38")
	if rng.randf()<.45:
		# It was cut for firewood.
		from=b.verts.size()
		b.rod(Vector3.ZERO,Vector3(0,rng.randf_range(.25,.5),0),.17,bark,7,.15)
		loose(from,"trunk",0,0,[[0.,0.,.18]],.4)
	else:
		from=b.verts.size()
		var h=rng.randf_range(2.6,3.6)
		var top=Vector3(rng.randf_range(-.2,.2),h,rng.randf_range(-.2,.2))
		b.rod(Vector3.ZERO,top,.07,bark,6,.03)
		for k in 6:
			var f=rng.randf_range(.45,.95)
			var foot=top*f
			var a=k*2.4+rng.randf()
			b.rod(foot,foot+Vector3(cos(a)*.7,rng.randf_range(.3,.8),sin(a)*.7)*(1.3-f),.028,bark,4,.01)
		# The stakes it was tied to.
		for x in [-.3,.3]:box(x,.7,0,.05,1.4,.05,Color("8a6a48"))
		loose(from,"post",0,0,[[0.,0.,.2]],2.5)
	Lots.weeds(b,rng,Vector3.ZERO,5+int(wear*5.),.5)

func crates(rng:RandomNumberGenerator):
	for k in 3:
		var from=b.verts.size()
		var x=-.5+k*.45
		var y=.0 if k<2 else .34
		if k==2:x=-.28
		b.box(Vector3(x,y+.17,0),Vector3(.44,.33,.4),Color("8a6a48")*rng.randf_range(.85,1.08),Basis(Vector3.UP,rng.randf_range(-.2,.2)))
		loose(from,"crate",x,0,[[x,0.,.26]],y+.35)

# --- On the road --------------------------------------------------------------------------

func patch_(x0:float,z0:float,x1:float,z1:float,col:Color,lift:=.04):strip(x0,z0,x1,z1,col,lift)

# A flat blot with a ragged edge that follows the ground, on the batch without shadows.
func blot(c:Vector3,half:Vector2,col:Color,rng:RandomNumberGenerator,lift:=.036):
	var f=chunk.flat
	var was=f.tag
	f.tag=Vector2(5.,.21)
	f.chill=b.chill
	var n=12
	var mid=down(Vector2(c.x,c.z),lift)
	var line=[]
	for k in n:line.append(down(Vector2(c.x,c.z)+Vector2.from_angle(k*TAU/n)*half*rng.randf_range(.8,1.08),lift))
	for k in n:f.tri(mid,line[(k+1)%n],line[k],col)
	f.tag=was

# A point of the frame on the ground, in the world.
func down(q:Vector2,lift:float)->Vector3:return chunk.floor_at(p+q.rotated(yaw),lift)

# A small sheet of something flat on the ground, in the world's batch.
func scrap(q:Vector2,size:Vector2,turn:float,col:Color,lift:=.042):
	var f=chunk.flat
	var u=Vector2.from_angle(turn)*size.x*.5
	var w=Vector2.from_angle(turn+PI*.5)*size.y*.5
	f.quad(down(q-u+w,lift),down(q+u+w,lift),down(q+u-w,lift),down(q-u-w,lift),col)

func papers(rng:RandomNumberGenerator,n:int,half:Vector2):
	var f=chunk.flat
	var was=f.tag
	f.tag=Vector2(5.,.21)
	f.chill=b.chill
	for k in n:
		var leaf=rng.randf()<.45
		scrap(Vector2(rng.randf_range(-half.x,half.x),rng.randf_range(-half.y,half.y)),Vector2(.14,.1) if leaf else Vector2(.3,.21),rng.randf()*TAU,Color(["8a5a2c","9a7a3a","6a4a2a"][rng.randi_range(0,2)]) if leaf else Color(["c9c4b4","b7b3a6","bfb48f","8fa0a8"][rng.randi_range(0,3)]))
	f.tag=was

func shards(rng:RandomNumberGenerator,n:int,half:Vector2):
	var f=chunk.flat
	var was=f.tag
	f.tag=Vector2(5.,.21)
	f.chill=b.chill
	for k in n:scrap(Vector2(rng.randf_range(-half.x,half.x),rng.randf_range(-half.y,half.y)),Vector2(.12,.05)*rng.randf_range(.7,1.6),rng.randf()*TAU,Color("a9bcc0")*rng.randf_range(.8,1.1))
	f.tag=was

func mud(c:Vector3,half:Vector2,rng:RandomNumberGenerator):
	blot(c,half,Color("4b4335"),rng,.034)
	blot(c,half*.66,Color("39464a"),rng,.04)

# A length of road dug up on one lane: the trench, what came out of it, boards and cones.
func works(rng:RandomNumberGenerator):
	blot(Vector3(0,0,0),Vector2(2.6,1.05),Color("6b5a43"),rng,.034)
	blot(Vector3(0,0,0),Vector2(2.2,.7),Color("2b2620"),rng,.04)
	# The far side of the trench catches the light.
	patch_(-1.7,-.52,1.7,-.3,Color("5a4936"),.046)
	b.rod(Vector3(-1.5,.02,.05),Vector3(1.4,.02,.0),.12,Color("5f6b73"),6)
	# Earth and broken asphalt beside it.
	for k in 5:
		var x=-1.9+k*.85+rng.randf_range(-.2,.2)
		var h=rng.randf_range(.3,.55)
		var r=rng.randf_range(.45,.65)
		b.rod(Vector3(x,0,-1.05),Vector3(x+.05,h,-1.02),r,Color("6f5a40")*rng.randf_range(.88,1.08),7,.12)
		hit(x,-1.05,r*.6,h)
	for k in 6:box(rng.randf_range(-2.4,2.4),.08,rng.randf_range(-1.2,-.6),.4,.14,.32,Color("55565a"),Basis(Vector3.UP,rng.randf()*3.)*Basis(Vector3.RIGHT,rng.randf_range(-.4,.4)))
	Lots.weeds(b,rng,Vector3(0,.3,-1.05),9,1.7)
	for s in [-1.,1.]:
		barrier_(Vector3(s*3.3,0,0),s*PI*.5+rng.randf_range(-.2,.2),rng)
		cone(Vector3(s*2.6,0,1.05),rng)
	for x in [-.9,.9]:cone(Vector3(x+rng.randf_range(-.3,.3),0,1.12),rng)
	# A barrow, a pipe left over.
	if rng.randf()<.5:
		var from=b.verts.size()
		box(1.5,.42,.75,.7,.24,.5,Color("4f6f55"),Basis(Vector3.BACK,.12))
		b.rod(Vector3(2.02,.18,.72),Vector3(2.02,.18,.78),.18,DARK,8)
		for z in [.55,.95]:rod(Vector3(1.9,.3,z),Vector3(.7,.62,z),.022,Color("8a6a48"),4)
		loose(from,"drum",1.5,.75,[[1.5,.75,.36]],.7)
	if rng.randf()<.6:
		var c=Vector3(3.9,0,-.95)
		box(c.x,.2,c.z,.7,.36,.36,Color("a8402f"))
		box(c.x,.42,c.z,.74,.08,.4,Color("c14f3a"))
		hit(c.x,c.z,.34,.45)

# A board across the road on two feet, red and white.
func barrier_(c:Vector3,turn:float,rng:RandomNumberGenerator,w:=1.7):
	var from=b.verts.size()
	var t=Basis(Vector3.UP,turn)
	for x in [-.42*w,.42*w]:
		b.box(c+t*Vector3(x,.5,0),Vector3(.06,1.,.06),POST,t)
		b.box(c+t*Vector3(x,.04,0),Vector3(.08,.07,.6),DARK,t)
	var n=ceili(w/.36)
	for k in n:
		var x=((k+.5)/n-.5)*w
		b.box(c+t*Vector3(x,.88,0),Vector3(w/n,.24,.05),RED_ if k%2 else WHITE,t)
		b.box(c+t*Vector3(x,.48,0),Vector3(w/n,.14,.04),WHITE if k%2 else RED_,t)
	if rng.randf()<.3:lean(from,c.x,c.z,1.45*(1. if rng.randf()<.5 else -1.),-turn)
	loose(from,"barrier",c.x,c.z,[-.33,0.,.33].map(func(k):
		var q=c+t*Vector3(k*w,0,0)
		return [q.x,q.z,.26]),1.)

func cone(c:Vector3,rng:RandomNumberGenerator):
	var from=b.verts.size()
	b.box(c+Vector3(0,.025,0),Vector3(.38,.05,.38),DARK)
	b.rod(c+Vector3(0,.04,0),c+Vector3(0,.3,0),.15,Color("c8552a"),7,.095,false)
	b.rod(c+Vector3(0,.3,0),c+Vector3(0,.44,0),.095,WHITE,7,.065,false)
	b.rod(c+Vector3(0,.44,0),c+Vector3(0,.66,0),.065,Color("c8552a"),7,.02)
	if rng.randf()<.4:lean(from,c.x,c.z,1.38,rng.randf()*TAU)
	loose(from,"light",c.x,c.z,[[c.x,c.z,.17]],.5)

func cones(rng:RandomNumberGenerator):
	for k in 4:cone(Vector3(-1.7+k*1.1,0,rng.randf_range(-.3,.3)),rng)

# One of the street lamps, down on the lane with its head broken.
func fallen_lamp(rng:RandomNumberGenerator):
	var from=b.verts.size()
	var foot=Vector3(-2.6,.1,-1.5)
	var tip=Vector3(2.2,.14,rng.randf_range(-.1,.7))
	b.rod(foot,tip,.1,POST,6,.06)
	var way=(tip-foot).normalized()
	var side=way.cross(Vector3.UP)
	rod(tip,tip+way*.4+side*.7+Vector3(0,.1,0),.05,POST)
	b.box(tip+way*.45+side*.95+Vector3(0,.08,0),Vector3(.6,.14,.26),Color("5d6468"),Basis(Vector3.UP,.6))
	loose(from,"drum",0,-.5,range(6).map(func(k):
		var q=foot.lerp(tip,(k+.5)/6.)
		return [q.x,q.z,.2]),.3)
	# The bolts it was torn from.
	b.box(foot+Vector3(-.1,-.02,-.1),Vector3(.5,.16,.5),Color("8e8c86"))
	shards(rng,8,Vector2(2.4,.9))

# Plaster and bricks from the houses above.
func rubble(rng:RandomNumberGenerator):
	blot(Vector3(0,0,-.1),Vector2(2.,.9),Color("8a8172"),rng)
	for k in 14:
		var col=Color(["a08a72","8f5a42","b3a894","94533d"][rng.randi_range(0,3)])*rng.randf_range(.85,1.08)
		var size=Vector3(rng.randf_range(.14,.46),rng.randf_range(.1,.26),rng.randf_range(.12,.34))
		box(rng.randf_range(-1.5,1.5),size.y*.4,rng.randf_range(-.6,.45),size.x,size.y,size.z,col,Basis(Vector3.UP,rng.randf()*3.)*Basis(Vector3.RIGHT,rng.randf_range(-.4,.4)))
	var from=b.verts.size()
	b.rod(Vector3(0,0,-.3),Vector3(.1,.42,-.3),.7,Color("9a8d7c"),7,.15)
	loose(from,"stone",0,-.3,[[0.,-.3,.5]],.4)

func branch(rng:RandomNumberGenerator):
	var from=b.verts.size()
	var bark=Color("5d4a38")
	b.rod(Vector3(-1.8,.12,-.4),Vector3(1.1,.2,.2),.1,bark,6,.05)
	for k in 6:
		var a=Vector3(-1.+k*.42,.16,-.24+k*.08)
		var way=1. if k%2 else -1.
		var tip=a+Vector3(.6,rng.randf_range(.1,.5),way*rng.randf_range(.3,.6))
		b.rod(a,tip,.04,bark,4,.015)
		# Twigs, and the leaves that dried on them.
		for i in 3:
			var twig=a.lerp(tip,.45+i*.25)
			var end_=twig+Vector3(rng.randf_range(.1,.45),rng.randf_range(.0,.25),way*rng.randf_range(.1,.4))
			b.rod(twig,end_,.016,bark,3,.006,false)
			for j in 4:
				var c=twig.lerp(end_,.3+j*.25)
				var u=Vector3.RIGHT.rotated(Vector3.UP,rng.randf()*TAU)*.11
				b.tri(c-u,c+u*.6+Vector3(0,rng.randf_range(-.03,.1),0),c+u.cross(Vector3.UP)*1.3,Color(["7a5f30","8a6a38","5f5a30"][rng.randi_range(0,2)]))
	loose(from,"log",-.2,-.1,[[-1.3,-.3,.24],[-.4,-.1,.24],[.5,.1,.3]],.45)
	papers(rng,5,Vector2(2.,1.1))

# Dropped on the way out.
func lost(rng:RandomNumberGenerator):
	cases(rng)
	for k in 3:
		var x=rng.randf_range(-2.2,2.2)
		if absf(x)<1.:x+=signf(x)*1.
		scrap_cloth(Vector2(x,rng.randf_range(-.6,.6)),rng)
	if rng.randf()<.35:
		var from=b.verts.size()
		# A doll, or a bear.
		box(1.6,.1,.1,.16,.14,.28,Color("9a6a42"),Basis(Vector3.UP,rng.randf()*3.))
		box(1.6,.12,.32,.16,.14,.14,Color("a87a50"))
		loose(from,"bag",1.6,.1,[[1.6,.1,.16]],.2)

func scrap_cloth(q:Vector2,rng:RandomNumberGenerator):
	var f=chunk.flat
	var was=f.tag
	f.tag=Vector2(5.,.21)
	f.chill=b.chill
	scrap(q,Vector2(.5,.34),rng.randf()*TAU,Color(["9c4a3f","d6d0c0","4f6f8f","c9a24a","5f6b4a"][rng.randi_range(0,4)]))
	f.tag=was

func old_tyres(rng:RandomNumberGenerator):
	for k in rng.randi_range(2,4):
		var x=-.9+k*.6
		var z=rng.randf_range(-.25,.3)
		var from=b.verts.size()
		b.rod(Vector3(x,0,z),Vector3(x,.2,z),.32,Color("26292b"),9)
		b.rod(Vector3(x,.19,z),Vector3(x,.21,z),.17,Color("121314"),7)
		loose(from,"tyres",x,z,[[x,z,.32]],.22)

func burst(rng:RandomNumberGenerator):
	blot(Vector3.ZERO,Vector2(2.9,1.7),Color("4f483b"),rng,.034)
	blot(Vector3(.1,0,.05),Vector2(2.,1.15),Color("3a4a50"),rng,.038)
	blot(Vector3(-.4,0,-.1),Vector2(.7,.4),Color("5d7076"),rng,.042)
	# The slabs the water lifted.
	for k in 4:
		var a=k*1.7+rng.randf()
		box(cos(a)*.95,.05,sin(a)*.62,.62,.08,.46,Color("55565a"),Basis(Vector3.UP,a)*Basis(Vector3.RIGHT,rng.randf_range(-.24,.24)))

func skid(rng:RandomNumberGenerator):
	var f=chunk.flat
	var was=f.tag
	f.tag=Vector2(5.,.21)
	f.chill=b.chill
	var bend=rng.randf_range(-.03,.03)
	var ends_=rng.randf_range(2.5,4.6)
	for z in [-.72,.72]:
		var last=Vector2(-4.6,z)
		for k in 6:
			var x=lerpf(-4.6,ends_,(k+1)/6.)
			var next=Vector2(x,z+bend*(x+4.6)**2.*.5)
			var w=Vector2(0,.09)
			var col=Color("3a3b3e").lerp(Color("2c2d30"),k/5.)
			f.quad(down(last+w,.036),down(next+w,.036),down(next-w,.036),down(last-w,.036),col)
			last=next
	f.tag=was
	if rng.randf()<.6:shards(rng,9,Vector2(1.2,1.))

func glass(rng:RandomNumberGenerator):
	shards(rng,16,Vector2(1.5,.9))
	papers(rng,3,Vector2(1.8,1.))

func stain(rng:RandomNumberGenerator):
	blot(Vector3.ZERO,Vector2(.95,.7),Color("35363a"),rng)
	blot(Vector3(.7,0,.3),Vector2(.4,.3),Color("303135"),rng,.04)

# Boards across the end of a street.
func dead_end(rng:RandomNumberGenerator,half:float):
	var n=maxi(2,roundi(half*2./2.1))
	for k in n:
		if n>2 and rng.randf()<.14:continue
		barrier_(Vector3(((k+.5)/n-.5)*half*2.,0,rng.randf_range(-.1,.1)),rng.randf_range(-.06,.06),rng,half*2./n-.25)

# A line from wall to wall with what was drying on it.
func washing(rng:RandomNumberGenerator,half:float):
	var high=rng.randf_range(2.75,3.)
	for z in [-half,half]:
		var from=b.verts.size()
		rod(Vector3(0,0,z),Vector3(0,high,z),.04,POST)
		loose(from,"post",0,z,[[0.,z,.12]],high)
	var from=b.verts.size()
	var last=Vector3(0,high,-half)
	for k in 6:
		var f=(k+1)/6.
		var next=Vector3(0,high-.22*sin(f*PI),lerpf(-half,half,f))
		rod(last,next,.012,Color("cfcabb"),3)
		if k>0 and k<5 and rng.randf()<.8:
			var w=rng.randf_range(.3,.5)
			var h=rng.randf_range(.45,.85)
			var c=next.lerp(last,.5)-Vector3(0,h*.5+.02,0)
			b.box(c,Vector3(.02,h,w),Color(["d6d0c0","9c4a3f","4f6f8f","c9a24a","7f8f74","b7a7b0"][rng.randi_range(0,5)])*rng.randf_range(.85,1.),Basis(Vector3.BACK,rng.randf_range(-.18,.18)))
		last=next
