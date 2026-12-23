extends RefCounted
# The street plan of a city, in its own frame: metres from the centre, before it is turned
# by town.angle. Wide avenues cut it into quarters, and every quarter has streets of its
# own: tight blocks in the middle, long ones further out, dirt lanes at the edge.
# Knows nothing of the ground; world/land.gd lays the streets, world/city.gd the blocks.
const RADIUS:=1040.
const PITCH:=364.
# Avenues at -2..2 times the pitch, quarters -3..2.
const REACH:=2
# What distances across an avenue are multiplied with (see street() in land.gd).
const WIDE:=.6
# From the centre line to the house fronts, on a street and on an avenue.
const FRONT:=7.3
const PAVING:=3
const GRAVEL:=2
const DIRT:=1
const CUT:={"core":[[4,6],[6,4],[4,5],[5,4]],"mid":[[3,5],[5,3],[4,5],[3,6],[6,3]],"outer":[[3,4],[4,3],[3,5]],"estate":[[2,3],[3,2]],"works":[[2,3],[3,2],[2,4]],"edge":[[3,5],[5,3],[2,5],[5,2]]}

static func h(town:Dictionary,a:int,b:int,k:int)->float:
	var x=(town.cell.x*73856093)^(town.cell.y*19349663)^(a*83492791)^(b*49979687)^(k*15485863)
	x=(x^(x>>13))*1274126177
	x=x^(x>>16)
	return float(x&0xffffff)/16777216.

static func kind(town:Dictionary,x:int,y:int)->String:
	var c=Vector2(x+.5,y+.5)
	var ring=c.length()*PITCH/RADIUS
	if ring<.4:return "core"
	if ring<.65:return "mid"
	if ring<.8:return "estate" if h(town,x,y,1)<.4 else "outer"
	# Workshops keep to one side of the city, the wide new blocks to another.
	var side=c.angle()-floorf(h(town,0,0,2)*4.)*PI*.5
	if absf(angle_difference(side,0.))<.5:return "works"
	return "estate" if ring<1. and absf(angle_difference(side,PI*.5))<.3 else "edge"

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
# The large place at this point of a city, in its frame: [word, middle of its quarter] or [].
static func grand_at(town:Dictionary,q:Vector2)->Array:
	var c=Vector2i((q/PITCH).floor())
	for use in grand(town).get(c,[]):if WORD.has(use):return [WORD[use],(Vector2(c)+Vector2(.5,.5))*PITCH]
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

# Blocks of a quarter, between street centre lines: [rect, [front margin at x0, x1, z0, z1]].
static func blocks(town:Dictionary,q:Dictionary)->Array:
	var out=[]
	var w=PITCH/q.nx
	var d=PITCH/q.nz
	for c in q.nz:
		var a=0
		while a<q.nx:
			var n=2 if joined(town,q,a,c) else 1
			var r=Rect2(q.rect.position+Vector2(a*w,c*d),Vector2(n*w,d))
			var wide=FRONT/WIDE
			var m=[wide if a==0 else FRONT,wide if a+n==q.nx else FRONT,wide if c==0 else FRONT,wide if c==q.nz-1 else FRONT]
			a+=n
			if r.get_center().length()>RADIUS-24.:continue
			out.append([r,m])
	return out

# Every street as [from, to, surface, width factor, metres already run].
static func streets(town:Dictionary)->Array:
	var out=[]
	for k in range(-REACH,REACH+1):
		var half=sqrt(RADIUS*RADIUS-k*k*PITCH*PITCH)
		out.append([Vector2(-half,k*PITCH),Vector2(half,k*PITCH),PAVING,WIDE])
		out.append([Vector2(k*PITCH,-half),Vector2(k*PITCH,half),PAVING,WIDE])
	for x in range(-REACH-1,REACH+1):
		for y in range(-REACH-1,REACH+1):
			var q=quarter(town,x,y)
			if q.is_empty():continue
			var w=PITCH/q.nx
			var d=PITCH/q.nz
			var surface=PAVING if q.kind!="edge" else (DIRT if h(town,x,y,5)<.6 else GRAVEL)
			var at:Vector2=q.rect.position
			for a in range(1,q.nx):
				run(out,q.nz,surface,func(c):return [at+Vector2(a*w,c*d),at+Vector2(a*w,(c+1)*d),not joined(town,q,a-1,c)])
			for c in range(1,q.nz):
				run(out,q.nx,surface,func(a):return [at+Vector2(a*w,c*d),at+Vector2((a+1)*w,c*d),true])
	return out

# Pieces that follow each other become one street.
static func run(out:Array,n:int,surface:int,piece:Callable):
	var open=null
	for k in n:
		var p=piece.call(k)
		var there=p[2] and ((p[0]+p[1])*.5).length()<RADIUS-14.
		if there and open!=null:open[1]=p[1]
		elif there:
			open=[p[0],p[1],surface,1.]
			out.append(open)
		else:open=null

# Where roads from outside come in: the ends of the avenues, and which way they lead in.
static func gates()->Array:
	var out=[]
	for k in range(-REACH,REACH+1):
		var half=sqrt(RADIUS*RADIUS-k*k*PITCH*PITCH)
		out.append_array([[Vector2(half,k*PITCH),Vector2.LEFT],[Vector2(-half,k*PITCH),Vector2.RIGHT],[Vector2(k*PITCH,half),Vector2.UP],[Vector2(k*PITCH,-half),Vector2.DOWN]])
	return out
