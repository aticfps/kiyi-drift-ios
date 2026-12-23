extends RefCounted
# Steps before the doors. A building stands level with the highest ground along its walls, so
# on a slope its doors open well above the street. From each door a landing and as many steps
# as it takes lead down to the ground there, and whoever crosses them walks on them.
#
# Heights are in the building's own frame: 0 at its foot (s.y), Plans.FLOOR at the door sill.
const L=preload("res://world/land.gd")
const Plans=preload("res://world/plans.gd")
const RISER:=.19
const TREAD:=.28
const MOST:=6
# Higher than this above the ground nobody just steps on or off at the side.
const HIGH:=.42
const CELL:=8.
const STONE:=Color("a39d90")

# {"x","w": across, "z": the wall, "land": depth of the landing, "n": steps below it, "rise",
# "long": all of it, "drop": from the sill to the ground at the foot}
static func of(s:Dictionary,o:Dictionary)->Dictionary:
	var wide=o.w+.7
	var land=.9
	match o.k:
		"public":
			wide=5.2
			land=2.
		"home":if s.use=="house":wide=o.w+1.3
	var under=func(out:float)->float:
		var low=INF
		for x in [-.5,0.,.5]:low=minf(low,L.y(s.p+Vector2(o.x+x*wide,o.z+out).rotated(s.yaw)))
		return s.y+Plans.FLOOR-low
	var drop=under.call(land+.1)
	var n=0
	if drop>.3:
		# The ground goes on falling under the steps.
		n=1
		while n<MOST and under.call(land+n*TREAD+.1)>(n+1)*RISER+.05:n+=1
		drop=under.call(land+n*TREAD+.1)
	return {"x":o.x,"w":wide,"z":o.z,"land":land,"n":n,"rise":drop/(n+1) if n>0 else 0.,"long":land+n*TREAD,"drop":drop}

# How high one stands on it, over the building's foot; -INF beside it.
static func top(st:Dictionary,q:Vector2)->float:
	var out=q.y-st.z
	if absf(q.x-st.x)>st.w*.5 or out<-.4 or out>st.long+TREAD*.5:return -INF
	if out<=st.land or st.n==0:return Plans.FLOOR if out<=st.land else -INF
	return Plans.FLOOR-st.rise*minf(st.n+1.,(out-st.land)/TREAD+.5)

static func draw(b,s:Dictionary,st:Dictionary,k:int):
	var z=st.z
	var foot=-maxf(.12,st.drop-Plans.FLOOR+.45)
	var col=STONE if s.use!="public" else Color("a7a296")
	# Plain stone: no cushions of moss where feet go.
	b.tag.x=7.
	var slab=func(from:float,to:float,high:float,tone:Color):
		b.box(Vector3(st.x,(high+foot)*.5,z+(from+to)*.5),Vector3(st.w,high-foot,to-from),tone)
	slab.call(-.02,st.land,Plans.FLOOR-.005,col)
	for i in st.n:
		var high=Plans.FLOOR-st.rise*(i+1)
		slab.call(st.land+i*TREAD-.02,st.land+(i+1)*TREAD,high,col*(.97-.035*(i%2)))
	b.tag.x=0. if st.n==0 else 7.
	if st.n==0:return
	# The worn edge of every step catches the light.
	for i in st.n+1:
		var high=Plans.FLOOR-st.rise*i
		b.box(Vector3(st.x,high-.02,z+st.land+i*TREAD-.02),Vector3(st.w+.03,.05,.06),col*1.12)
	b.tag.x=0.
	if st.drop<.62:return
	# From here on it has a rail, on one side of a narrow stair and both of a wide one.
	var iron=Color("3c4144")
	for side in ([-1.,1.] if s.use=="public" or st.drop>.95 else [1. if (s.seed+k)%2==0 else -1.]):
		var x=st.x+side*(st.w*.5-.06)
		var a=Vector3(x,Plans.FLOOR+.86,z+maxf(.12,st.land-.75))
		var c=Vector3(x,Plans.FLOOR+.86,z+st.land-.05)
		var e=Vector3(x,Plans.FLOOR+.86-st.rise*st.n,z+st.long-.08)
		bar(b,a,c,.045,iron)
		bar(b,c,e,.045,iron)
		for p in [a,c,e]:b.box(p+Vector3.DOWN*.43,Vector3(.04,.86,.04),iron)

static func bar(b,a:Vector3,c:Vector3,thick:float,col:Color):
	var d=c-a
	b.box((a+c)*.5,Vector3(thick,thick,d.length()),col,Basis(Vector3.RIGHT,-atan2(d.y,d.z)))

# What a car runs into: [disc, height over the ground], for those too high to roll over.
static func solids(s:Dictionary)->Array:
	var out=[]
	for st in s.stoops:
		if st.drop<HIGH:continue
		var r=minf(.5,st.w*.25)
		var across=maxi(2,ceili(st.w/(r*2.)))
		var z=st.z+minf(st.land,1.)*.5
		while z<st.z+st.long-.25:
			for i in across:
				var p=s.p+Vector2(st.x+(st.w-2.*r)*(float(i)/(across-1)-.5),z).rotated(s.yaw)
				# The lowest steps are no more than a kerb.
				var high=s.y+top(st,Vector2(st.x,z+r))-L.y(p)
				if high>HIGH*.7:out.append([Vector3(p.x,p.y,r),high])
			z+=r*1.5
	return out

# Whether something half as wide as this stands clear of the ways to its doors.
static func clear(s:Dictionary,p:Vector2,half:float,deep:=-1.,room:=.75)->bool:
	# A clock tower has no plan of its own.
	if not s.has("stoops"):return true
	if deep<0.:deep=half
	var q=(p-s.p).rotated(-s.yaw)
	for st in s.stoops:
		if absf(q.x-st.x)<st.w*.5+half-.1 and q.y<st.z+st.long+deep+room and q.y>st.z-deep:return false
	return true

# Whether he runs into its side, or would step off it there. q in the building's frame.
static func hits(s:Dictionary,q:Vector2,r:float)->bool:
	for st in s.get("stoops",[]):
		if st.drop<HIGH:continue
		var out=q.y-st.z
		if out<-.1 or out>st.long+r:continue
		var side=absf(absf(q.x-st.x)-st.w*.5)
		if side>r:continue
		# Low enough at this point of the stair to step on.
		var at=Vector2(st.x+signf(q.x-st.x)*st.w*.5,clampf(q.y,st.z,st.z+st.long-.01))
		if s.y+top(st,at-Vector2(signf(q.x-st.x)*.05,0.))-L.y(s.p+at.rotated(s.yaw))>HIGH:return true
	return false

# --- Those of the land that is loaded ----------------------------------------------------

# Cells of the ground -> the stoops that reach into them, as [building, stoop].
var cells={}

static func cells_of(s:Dictionary,st:Dictionary)->Array:
	var out={}
	for x in [-.5,.5]:
		for z in [0.,1.]:out[Vector2i(((s.p+Vector2(st.x+x*st.w,st.z+z*(st.long+.2)).rotated(s.yaw))/CELL).floor())]=1
	return out.keys()

func add(s:Dictionary):
	for st in s.get("stoops",[]):
		for c in cells_of(s,st):
			if not cells.has(c):cells[c]=[]
			cells[c].append([s,st])

func drop(s:Dictionary):
	for st in s.get("stoops",[]):
		for c in cells_of(s,st):
			if not cells.has(c):continue
			cells[c]=cells[c].filter(func(o):return o[0].p!=s.p)
			if cells[c].is_empty():cells.erase(c)

# How far above the bare ground one stands here: 0 where there are no steps.
func raised(p:Vector2)->float:
	var list=cells.get(Vector2i((p/CELL).floor()))
	if list==null:return 0.
	var best=0.
	for o in list:
		var high=top(o[1],(p-o[0].p).rotated(-o[0].yaw))
		if high>-INF:best=maxf(best,o[0].y+high-L.y(p))
	return best
