extends RefCounted
# The street plan of a city. It is drawn straight, in metres from the centre, and then bent:
# world() says where a point of the drawing lies on the ground, plan() the way back. Wide
# avenues cut it into quarters, and every quarter has a trade of its own and streets to match:
# broad blocks for offices, narrow lanes in the old town, crescents for villas, dirt tracks at
# the edge. One avenue is the boulevard, wider, with green or a tram line down its middle;
# where avenues cross there is mostly a roundabout.
# Knows nothing of the ground; world/land.gd lays the streets, world/city.gd the blocks.
const RADIUS:=1040.
const PITCH:=364.
# Avenues at -2..2 times the pitch, quarters -3..2.
const REACH:=2
# What distances across an avenue are multiplied with (see street() in land.gd), across the
# boulevard and across the lanes of the old town.
const WIDE:=.6
const BROAD:=.45
const LANE:=1.2
# From the centre line to the house fronts, on a street and on an avenue.
const FRONT:=7.3
const PAVING:=3
const GRAVEL:=2
const DIRT:=1
const CUT:={"cbd":[[3,4],[4,3],[3,3]],"old":[[6,7],[7,6],[6,6]],"core":[[4,6],[6,4],[4,5],[5,4]],"trade":[[3,4],[4,3],[3,3]],"mid":[[3,5],[5,3],[4,5],[3,6],[6,3]],"outer":[[3,4],[4,3],[3,5]],"estate":[[2,3],[3,2]],"villa":[[2,6],[2,5]],"works":[[2,3],[3,2],[2,4]],"edge":[[3,5],[5,3],[2,5],[5,2]]}

static func h(town:Dictionary,a:int,b:int,k:int)->float:
	var x=(town.cell.x*73856093)^(town.cell.y*19349663)^(a*83492791)^(b*49979687)^(k*15485863)
	x=(x^(x>>13))*1274126177
	x=x^(x>>16)
	return float(x&0xffffff)/16777216.

# What each quarter is for, drawn for a city whose boulevard runs from left to right and turned
# and mirrored for each: offices and the old town face each other across the centre, trade
# leads on to the works, villas lie at the far end.
const ZONES:=[
	["","edge","outer","villa","edge",""],
	["edge","outer","mid","estate","outer","edge"],
	["villa","mid","core","cbd","trade","works"],
	["villa","mid","old","core","mid","works"],
	["edge","outer","mid","mid","outer","works"],
	["","edge","estate","estate","edge",""]]

static func kind(town:Dictionary,x:int,y:int)->String:
	var c=(Vector2(x+.5,y+.5).rotated(-PI*.5*int(h(town,0,0,2)*4.))-Vector2(.5,.5)).round()
	if h(town,0,0,9)<.5:c.y=-1.-c.y
	if absf(c.x+.5)>3. or absf(c.y+.5)>3.:return "edge"
	var out:String=ZONES[int(c.y)+3][int(c.x)+3]
	if out=="":return "edge"
	var roll=h(town,x,y,1)
	if metro(town):
		if c==Vector2(0,0):return "cbd"
		if c==Vector2(1,0) and roll<.6:return "trade"
	# No two alike.
	if out=="mid" and roll<.16:return "estate"
	if out=="outer" and roll<.3:return "estate"
	if out=="edge" and roll<.14:return "outer"
	return out

# One of the few very large cities.
static func metro(town:Dictionary)->bool:
	return h(town,0,0,20)<.4

# Quarters given over to something large, by their place: the uses of their four blocks. No
# two cities have the same ones; a fair is rare even in the largest.
static func grand(town:Dictionary)->Dictionary:
	var big=metro(town)
	var list=[]
	if h(town,0,0,21)<(.95 if big else .2):list.append(["stadium","parking","park",""])
	list.append(["otogar","","market","hotel"] if h(town,0,0,24)<.6 else ["","otogar","hotel",""])
	if h(town,0,0,22)<(.5 if big else .1):list.append(["zoo","park","","parking"])
	if h(town,0,0,23)<(.34 if big else .03):list.append(["fair","parking","park",""])
	var corners=[Vector2i(1,1),Vector2i(-2,1),Vector2i(-2,-2),Vector2i(1,-2)]
	var turn=int(h(town,0,0,26)*4.)
	var out={}
	for k in mini(4,list.size()):out[corners[(turn+k)%4]]=list[k]
	return out

const WORD:={"stadium":"Stadyum","fair":"Lunapark","zoo":"Hayvanat bahçesi","otogar":"Otogar"}
# The large place at this point of the world: [word, middle of its quarter] or [].
static func grand_at(town:Dictionary,p:Vector2)->Array:
	var c=Vector2i((plan(town,p)/PITCH).floor())
	for use in grand(town).get(c,[]):if WORD.has(use):return [WORD[use],world(town,(Vector2(c)+Vector2(.5,.5))*PITCH)]
	return []

# {"kind","ring","nx","nz","rect"}; empty outside the city.
static func quarter(town:Dictionary,x:int,y:int)->Dictionary:
	if x<-REACH-1 or x>REACH or y<-REACH-1 or y>REACH:return {}
	var near=Vector2(mini(absi(x),absi(x+1)),mini(absi(y),absi(y+1)))*PITCH
	if near.length()>RADIUS-40.:return {}
	var k=kind(town,x,y)
	var cut=CUT[k][int(h(town,x,y,3)*CUT[k].size())]
	if grand(town).has(Vector2i(x,y)):cut=[2,2]
	return {"kind":k,"ring":Vector2(x+.5,y+.5).length()*PITCH/RADIUS,"nx":cut[0],"nz":cut[1],"x":x,"y":y,"rect":Rect2(Vector2(x,y)*PITCH,Vector2.ONE*PITCH)}

# Is the street between block (a,c) and the next one along x left out.
static func joined(town:Dictionary,q:Dictionary,a:int,c:int)->bool:
	if q.kind in ["estate","works"] or a%2!=q.x&1 or a+1>=q.nx or q.nx<3:return false
	return h(town,q.x*16+a,q.y*16+c,4)<.2

# The street of a quarter that belongs to people on foot, by its number from the top; -1 where
# there is none. It is paved from wall to wall and no road at all.
static func promenade(town:Dictionary,q:Dictionary)->int:
	if q.nz<3 or grand(town).has(Vector2i(q.x,q.y)):return -1
	if h(town,q.x,q.y,11)>={"old":1.,"trade":.75,"core":.5,"cbd":.35}.get(q.kind,0.):return -1
	return 1+int(h(town,q.x,q.y,12)*(q.nz-1))

# What distances across an avenue are multiplied with there: axis 0 for one along x.
static func wide_at(town:Dictionary,axis:int,k:int,along:float)->float:
	return BROAD if k==0 and axis==shape(town).main and absf(along)<PITCH*2. else WIDE

static func tram(town:Dictionary)->bool:return metro(town) and h(town,0,0,40)<.85

# Radius of the roundabout where avenues i (along y) and j (along x) cross, 0 without one.
static func island(town:Dictionary,i:int,j:int)->float:
	if maxi(absi(i),absi(j))>1:return 0.
	# A tram goes straight on.
	if tram(town) and (j if shape(town).main==0 else i)==0:return 0.
	if i==0 and j==0:return 6.2
	return (5.2 if (j==0 and shape(town).main==0) or (i==0 and shape(town).main==1) else 4.4) if h(town,i,j,13)<.7 else 0.

# Blocks of a quarter, between street centre lines: [rect, [front margin at x0, x1, z0, z1]].
static func blocks(town:Dictionary,q:Dictionary)->Array:
	var out=[]
	var w=PITCH/q.nx
	var d=PITCH/q.nz
	var mid:Vector2=q.rect.get_center()
	var edge=[FRONT/wide_at(town,1,q.x,mid.y),FRONT/wide_at(town,1,q.x+1,mid.y),FRONT/wide_at(town,0,q.y,mid.x),FRONT/wide_at(town,0,q.y+1,mid.x)]
	var own=FRONT/LANE if q.kind=="old" else FRONT
	for c in q.nz:
		var a=0
		while a<q.nx:
			var n=2 if joined(town,q,a,c) else 1
			var r=Rect2(q.rect.position+Vector2(a*w,c*d),Vector2(n*w,d))
			var m=[edge[0] if a==0 else own,edge[1] if a+n==q.nx else own,edge[2] if c==0 else own,edge[3] if c==q.nz-1 else own]
			a+=n
			if r.get_center().length()>RADIUS-24.:continue
			out.append([r,m])
	return out

# Every street as [from, to, surface, width factor], straight, as drawn.
static func streets(town:Dictionary)->Array:
	var out=[]
	var main=shape(town).main
	for k in range(-REACH,REACH+1):
		var half=sqrt(RADIUS*RADIUS-k*k*PITCH*PITCH)
		for axis in 2:
			var at=func(t:float)->Vector2:return Vector2(t,k*PITCH) if axis==0 else Vector2(k*PITCH,t)
			if k==0 and axis==main:
				out.append([at.call(-half),at.call(-PITCH*2.),PAVING,WIDE])
				out.append([at.call(-PITCH*2.),at.call(PITCH*2.),PAVING,BROAD])
				out.append([at.call(PITCH*2.),at.call(half),PAVING,WIDE])
			else:out.append([at.call(-half),at.call(half),PAVING,WIDE])
	for x in range(-REACH-1,REACH+1):
		for y in range(-REACH-1,REACH+1):
			var q=quarter(town,x,y)
			if q.is_empty():continue
			var w=PITCH/q.nx
			var d=PITCH/q.nz
			var surface=PAVING if q.kind!="edge" else (DIRT if h(town,x,y,5)<.6 else GRAVEL)
			var narrow=LANE if q.kind=="old" else 1.
			var at:Vector2=q.rect.position
			var walk=promenade(town,q)
			for a in range(1,q.nx):
				run(out,q.nz,surface,func(c):return [at+Vector2(a*w,c*d),at+Vector2(a*w,(c+1)*d),not joined(town,q,a-1,c)],narrow)
			for c in range(1,q.nz):
				if c==walk:continue
				run(out,q.nx,surface,func(a):return [at+Vector2(a*w,c*d),at+Vector2((a+1)*w,c*d),true],narrow)
	return out

# Pieces that follow each other become one street.
static func run(out:Array,n:int,surface:int,piece:Callable,narrow:=1.):
	var open=null
	for k in n:
		var p=piece.call(k)
		var there=p[2] and ((p[0]+p[1])*.5).length()<RADIUS-14.
		if there and open!=null:open[1]=p[1]
		elif there:
			open=[p[0],p[1],surface,narrow]
			out.append(open)
		else:open=null

# Where roads from outside come in: the ends of the avenues in the city's frame, which way
# they lead in, and both as drawn.
static func gates(town:Dictionary)->Array:
	var out=[]
	for k in range(-REACH,REACH+1):
		var half=sqrt(RADIUS*RADIUS-k*k*PITCH*PITCH)
		for g in [[Vector2(half,k*PITCH),Vector2.LEFT],[Vector2(-half,k*PITCH),Vector2.RIGHT],[Vector2(k*PITCH,half),Vector2.UP],[Vector2(k*PITCH,-half),Vector2.DOWN]]:
			var at=bent(town,g[0])
			out.append([at,at.direction_to(bent(town,g[0]+g[1]*24.)),g[0],g[1]])
	return out

# Is there dry ground under the avenue behind a gate, k steps of 22 m along it.
static func behind(town:Dictionary,g:Array,k:int)->Vector2:
	return world(town,g[2]+g[3]*22.*k)

# --- Bending it -------------------------------------------------------------------------

# How a city is bent: {"main": 0 if the boulevard runs along x, "wave": [[axis it shifts,
# metres, per metre, phase, calm near large grounds]..], "still": those grounds, "arcs":
# quarter -> how far its inner streets bow out, "zero": what the centre is moved by}.
static var shapes:={}
static var lock:=Mutex.new()
static func shape(town:Dictionary)->Dictionary:
	lock.lock()
	var hit=shapes.get(town.cell)
	lock.unlock()
	if hit!=null:return hit
	var r=func(k:int)->float:return h(town,0,0,k)
	var s={"main":int(r.call(2)*4.)%2,"wave":[],"still":[],"arcs":{},"zero":Vector2.ZERO}
	# A long sweep both ways; and shorter bends, mostly along the boulevard. Some cities were
	# laid out with a ruler.
	for axis in 2:s.wave.append([axis,30.*(r.call(30+axis)-.5)*2.,.0042,r.call(32+axis)*TAU,false])
	if r.call(34)>.2:
		s.wave.append([1-s.main,lerpf(14.,21.,r.call(35)),.0125,r.call(36)*TAU,true])
		s.wave.append([s.main,lerpf(5.,9.,r.call(37)),.0118,r.call(38)*TAU,true])
	for c in grand(town):s.still.append(Rect2(Vector2(c)*PITCH,Vector2.ONE*PITCH))
	for x in range(-REACH-1,REACH+1):
		for y in range(-REACH-1,REACH+1):
			var c=Vector2i(x,y)
			if grand(town).has(c):continue
			var bow={"villa":32.,"estate":24.,"edge":18.,"outer":16.}.get(kind(town,x,y),0.)
			if bow==0.:continue
			var up=(h(town,x,y,14)<.5)
			bow*=lerpf(.7,1.,h(town,x,y,15))*(1. if h(town,x,y,16)<.5 else -1.)
			s.arcs[c]=Vector2(0.,bow) if kind(town,x,y)=="villa" or up else Vector2(bow,0.)
	s.zero=shift(s,Vector2.ZERO)
	lock.lock()
	shapes[town.cell]=s
	lock.unlock()
	return s

static func shift(s:Dictionary,q:Vector2)->Vector2:
	var calm=1.
	for r in s.still:
		var out=(q-r.get_center()).abs()-r.size*.5
		calm*=smoothstep(0.,190.,out.max(Vector2.ZERO).length())
	var out=-s.zero
	for w in s.wave:out[w[0]]+=w[1]*sin(q[1-w[0]]*w[2]+w[3])*(calm if w[4] else 1.)
	var c=(q/PITCH).floor()
	var bow=s.arcs.get(Vector2i(c))
	if bow!=null:
		var u=q/PITCH-c
		out+=bow*sin(PI*u.x)*sin(PI*u.y)
	return out

# From the drawing into the city's frame, which is only turned by town.angle, and back.
static func bent(town:Dictionary,q:Vector2)->Vector2:return q+shift(shape(town),q)

static func world(town:Dictionary,q:Vector2)->Vector2:return town.p+bent(town,q).rotated(town.angle)

static func plan(town:Dictionary,p:Vector2)->Vector2:
	var s=shape(town)
	var v=(p-town.p).rotated(-town.angle)
	var q=v
	for k in 9:q=v-shift(s,q)
	return q

# How far a line along x (axis 0) or along y is turned there, and how much it is stretched.
static func lean(town:Dictionary,q:Vector2,axis:int)->Vector2:
	var s=shape(town)
	var e=Vector2(3.,0.) if axis==0 else Vector2(0.,3.)
	var d=e*2.+shift(s,q+e)-shift(s,q-e)
	return Vector2(angle_difference(e.angle(),d.angle()),d.length()/6.)

# A point beside a line of the drawing: that far to the right of its direction in true metres.
# [point in the city's frame, turn of the line, stretch]
static func beside(town:Dictionary,on:Vector2,axis:int,off:float)->Array:
	var t=lean(town,on,axis)
	return [bent(town,on)+Vector2.from_angle((0. if axis==0 else PI*.5)+t.x).orthogonal()*-off,t.x,t.y]
