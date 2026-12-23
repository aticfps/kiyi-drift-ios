extends "res://world/bridge.gd"
# What one sees of the roads above roads (world/flyover.gd): decks on piers with concrete
# walls at their sides, the seats they rest on, rails and boards along the ramps, lamps that
# have gone out. Every piece belongs to the chunk that holds the point where it begins.
const F=preload("res://world/flyover.gd")
const Roads=preload("res://world/roads.gd")
const Street=preload("res://world/street.gd")
const Sign=preload("res://world/sign.gd")
const BEAM:=1.05
# How high the walls at the sides are, and how high the tube on them.
const WALL:=.82
const TUBE:=1.12
const RED:=Color("b23327")
const WHITE:=Color("d9d8d1")
const STEEL:=Color("8d959a")
# Pieces from one pier to the next.
const SPAN:=6
const TAR:=Color("4d4f57")
const SHIFTS:=[0,1,-1,2,-2,3]

var line:Dictionary
var chunk
# How much of it has worn off: grass in the joints, rust on the steel.
var worn:=.5

static func along(chunk_):
	if F.decks.is_empty() and L.banks.is_empty():return
	var area=Rect2(chunk_.origin,Vector2.ONE*chunk_.SIZE)
	var old=chunk_.shadow.tag
	var old2=chunk_.flat.tag
	chunk_.shadow.tag=Vector2(5.,.35)
	chunk_.flat.tag=Vector2(5.,.2)
	for o in F.within(area.grow(16.),F.decks):
		var d=piece(chunk_,o[0],o[1])
		if d==null:continue
		d.deck()
	for o in F.within(area,L.banks):
		if o[0].way=="fast":continue
		var d=piece(chunk_,o[0],o[1])
		if d==null:continue
		d.ground()
	chunk_.shadow.tag=old
	chunk_.flat.tag=old2

static func piece(chunk_,line_:Dictionary,k:int):
	if not chunk_.inside(line_.pts[k]) or k+1>=line_.pts.size():return null
	var d=load("res://world/decks.gd").new()
	d.chunk=chunk_
	d.line=line_
	d.b=chunk_.shadow
	d.b.chill=chunk_.near(line_.pts[k])[2]
	chunk_.flat.chill=d.b.chill
	d.n=k
	d.id=line_.id
	d.p=line_.pts[k]
	d.q=line_.pts[k+1]
	d.np=normal(line_,k)
	d.nq=normal(line_,k+1)
	d.hp=line_.hs[k]
	d.hq=line_.hs[k+1]
	d.wide=2. if line_.way=="fast" else 1.
	d.worn=L.forsaken(d.p)
	return d

static func normal(line_:Dictionary,k:int)->Vector2:
	var a=line_.pts[maxi(0,k-1)]
	var c=line_.pts[mini(line_.pts.size()-1,k+1)]
	var dir=(c-a).normalized()
	var step=(line_.pts[k+1]-line_.pts[k]).normalized() if k+1<line_.pts.size() else dir
	return Vector2(-dir.y,dir.x)/maxf(.7,dir.dot(step))

func span_of()->Vector2i:
	for d in line.decks:if n>=d.x and n<d.y:return d
	return Vector2i(-1,-1)

# Whether the lane of another ribbon runs through this place at the same height.
func joined(v:Vector3)->bool:
	return F.shared(Vector2(v.x,v.z),v.y,line)

func stop(v:Vector3,r:float,low_:float,high_:float):
	var disc=Vector3(v.x,v.z,r)
	chunk.solids.append(disc)
	chunk.levels[disc]=Vector2(low_,high_)

# --- Decks --------------------------------------------------------------------------------

func deck():
	var ends=span_of()
	if ends.x<0:return
	var length=p.distance_to(q)
	# Ramps lie a finger lower where they come in, so that nothing flickers.
	var drop=0. if line.way!="one" else .014
	strip(-EDGE,EDGE,-.03-drop,.3,CONCRETE*.8)
	strip(-3.8,3.8,-drop,.03,TAR*tone(1,.05))
	scars(drop)
	# Girders below.
	for x in ([-2.7,2.7] if wide<1.5 else [-3.5,-1.2,1.2,3.5]):
		var half=.75 if wide<1.5 else .45
		strip(x-half,x+half,-.32,BEAM-.3,CONCRETE*.68*tone(int(x*3.)+6,.04))
	for s in [-1.,1.]:
		for i in 2:
			var t0=i*.5
			var t1=t0+.5
			if joined(side(s*RAIL,0.,t0+.02)) or joined(side(s*RAIL,0.,t0+.25)) or joined(side(s*RAIL,0.,t1-.02)):continue
			edge(s,t0,t1,i,length*.5)
	paint(drop)
	if n%SPAN==0 and n>ends.x+1 and n<ends.y-1:strip(-3.95,3.95,.012-drop,.03,Color("37393b"),0.,.045)
	# Where it ends in the air another deck takes it over.
	if n==ends.x and not joined(side(0.,0.)):seat(0.,1.)
	if n==ends.y-1 and not joined(side(0.,0.,1.)):seat(1.,-1.)
	prop(ends)
	if line.way=="fast":
		median()
		if n%11==5:lamp((1. if n%22==5 else -1.))
	elif line.name!="slip" and n%10==5:
		var s=1. if n%20==5 or line.name=="loop" else -1.
		if line.name=="loop":s=outer()
		if not joined(side(s*(RAIL+.3),0.)):lamp(s)
	if line.name=="loop" and n%4==1:chevron(outer())

# Mended places, and cracks nobody mended.
func scars(drop:float):
	var flat=chunk.flat
	var roll=L.hash2(n,id.x*3+id.y+id.z%977,934)
	var x=lerpf(-2.6,2.6,L.hash2(n,id.y,935))
	var lift=.012-drop
	if roll<.1:
		var half=.5+L.hash2(n,id.x,933)
		flat.quad(side(x+half,lift,.1),side(x+half*.9,lift,.75),side(x-half,lift,.8),side(x-half*1.1,lift,.14),TAR*.72)
	elif roll<.2+.4*worn:
		# Across it or along it, never straight.
		var across=roll<.3
		var at=Vector2(x,.1) if not across else Vector2(-3.7,.2+.5*L.hash2(n,3,933))
		for k in 5:
			var to=at+(Vector2((L.hash2(n*5+k,id.y,932)-.5)*1.1,.18) if not across else Vector2(1.45,(L.hash2(n*5+k,id.y,932)-.5)*.3))
			var w=.05+.05*L.hash2(n*5+k,id.x,931)
			var a=side(at.x,lift,clampf(at.y,0.,1.))
			var c=side(to.x,lift,clampf(to.y,0.,1.))
			var o=(c-a).normalized().cross(Vector3.UP)*w
			flat.quad(a-o,c-o,c+o,a+o,Color("2b2c30") if k%2 or worn<.4 else Color("4a4d33"))
			at=to

# The wall at a side with a steel tube on it, half a piece at a time.
func edge(s:float,t0:float,t1:float,i:int,length:float):
	var col=CONCRETE*tone(int(s)*3+i+3,.05)
	var x0=(EDGE*wide-.52)/wide
	strip(s*x0,s*EDGE,WALL*.42,WALL*.42+.42,col*.97,t0,t1)
	strip(s*(EDGE*wide-.34)/wide,s*(EDGE*wide-.06)/wide,WALL,WALL*.6,col,t0,t1)
	strip(s*3.8,s*x0,.06,.1,CONCRETE*.8*tone(i+12,.05),t0,t1)
	var rust=STEEL.lerp(Color("7b4a30"),.1+.7*worn*L.hash2(n/3,int(s),945))
	var a=side(s*(EDGE*wide-.2)/wide,TUBE,t0)
	var c=side(s*(EDGE*wide-.2)/wide,TUBE,t1)
	b.box(a-Vector3(0,.16,0),Vector3(.07,.34,.07),rust*.8)
	# Here and there a stretch of the tube is missing.
	if L.hash2(n*2+i,int(s)+id.y,936)>.1+.12*worn:bar(a,c,.08,.08,rust)
	# Rain has left dark runs under the drains.
	if i==0 and n%2==0:bar(side(s*(EDGE+.012/wide),.1,.25),side(s*(EDGE+.012/wide),-.34,.25),.32,.02,CONCRETE*.55)
	vine(s,t0,i)
	var many=ceili(length/1.25)
	for k in many:
		var t=lerpf(t0,t1,(k+.5)/many)
		var v=side(s*(EDGE*wide-.3)/wide,0.,t)
		stop(v,.3+.0001*(n%50),v.y-1.2,v.y+3.2)

# What has begun to hang down from it.
func vine(s:float,t0:float,i:int):
	var roll=L.hash2(n*2+i,id.x*3+int(s)+id.z%977,937)
	if roll>.05+.3*worn*L.hash2(n/5,id.y+int(s),938):return
	for k in 5:
		var t=t0+.09*k+.04
		var long=.35+1.7*L.hash2(n*5+k,i+int(s),939)
		var green=Color("4a5a30").lerp(Color("6b6a3a"),L.hash2(n*3+k,i,940))*(.8 if b.chill<.6 else .7)
		var a=side(s*(EDGE+.05/wide),.5,t)
		b.box(a-Vector3(0,long*.5,0),Vector3(.3,long,.12),green,Basis(Vector3.UP,-np.angle()))

func paint(drop:float):
	var flat=chunk.flat
	var col=Roads.PAINT.lerp(Roads.ASPHALT,.3+.35*worn)
	var lift=.02-drop
	var mark=func(x:float,half:float,t0:float,t1:float):
		if joined(side(x,0.,(t0+t1)*.5)):return
		flat.quad(side(x+half,lift,t0),side(x+half,lift,t1),side(x-half,lift,t1),side(x-half,lift,t0),col)
	if L.hash2(n,int(id.z)%911,947)<.12+.4*worn:return
	if wide>1.5:
		for s in [-1.,1.]:
			for x in [.72,3.92]:mark.call(s*x,.035,0.,1.)
			if n%3==0:mark.call(s*2.25,.037,0.,1.)
		return
	for s in [-1.,1.]:mark.call(s*3.45,.06,0.,1.)
	if line.way=="both" and n%2==0:mark.call(0.,.06,.1,.85)
	# Arrows for who comes the right way.
	if line.way=="one" and n%14==6:arrow(drop)

func arrow(drop:float):
	var flat=chunk.flat
	var col=Roads.PAINT.lerp(Roads.ASPHALT,.35+.3*worn)
	var h=.022-drop
	flat.quad(side(.1,h,.1),side(.1,h,.6),side(-.1,h,.6),side(-.1,h,.1),col)
	flat.tri(side(.42,h,.55),side(0.,h,.95),side(-.42,h,.55),col)

func median():
	var from=b.verts.size()
	strip(-.3/wide,.3/wide,.42,.42,CONCRETE*1.12*tone(9,.05))
	strip(-.15/wide,.15/wide,.86,.46,CONCRETE*1.18*tone(9,.05))
	for t in [.17,.5,.83]:
		var v=side(0.,0.,t)
		stop(v,.34,v.y-1.,v.y+1.6)

# Side of a loop that is away from its middle.
func outer()->float:
	return -1. if (q-p).angle_to(line.pts[mini(n+3,line.pts.size()-1)]-q)*1.>0. else 1.

# A board with red arrows where the road keeps turning.
func chevron(s:float):
	var at=side(s*(EDGE-.2),0.)
	if joined(at):return
	b.rod(at+Vector3(0,WALL,0),at+Vector3(0,2.1,0),.05,STEEL,5)
	var dir=(q-p).normalized()
	var turn=Basis(Vector3(-dir.y,0,dir.x),Vector3.UP,Vector3(-dir.x,0,-dir.y))
	arrows(at+Vector3(0,1.75,0),turn,-s)

# turn: x to the right of who comes, z towards him. way: 1 for a bend to the right.
func arrows(at:Vector3,turn:Basis,way:float):
	b.box(at,Vector3(1.25,.72,.05),WHITE,turn)
	for i in 2:
		for up in [-1.,1.]:
			var c=Vector3((-.26+i*.5)*way,.16*up,.032)
			b.box(at+turn*c,Vector3(.4,.13,.02),RED,turn*Basis(Vector3.BACK,-up*way*.72))

# --- What carries it ----------------------------------------------------------------------

# Clear of lanes, and of decks that lie lower.
func stands(at:Vector2,top_:float,room:float)->bool:
	if F.between(at,top_-1.4,room+.3):return false
	var road=L.road_at(at)
	if road[8]*2.<10.6:return road[8]*2.<.5 and room<1.
	return absf(road[0])>=4.9+room

func prop(ends:Vector2i):
	# The pier of this stretch stands under this piece if it is the first that suits.
	var home=roundi(n/float(SPAN))*SPAN
	for i in SHIFTS:
		var k=home+i
		if k<=ends.x or k>=ends.y:continue
		var c:Vector2=line.pts[k]
		var low_=L.y(c)
		if line.hs[k]-low_<BEAM+1.6:
			if k==n:return
			continue
		var kind=pier_kind(k,c)
		if kind<0:continue
		if k==n:column(kind,low_)
		return

# 0 one column, 1 a pair beside the deck, 2 a pair below it, 3 a narrow wall.
func pier_kind(k:int,c:Vector2)->int:
	var v=normal(line,k).normalized()
	var h:float=line.hs[k]
	if line.way=="fast":
		return 2 if stands(c+v*5.2,h,.8) and stands(c-v*5.2,h,.8) else -1
	if line.name=="loop" and F.stacked(line):
		return 1 if stands(c+v*5.75,h,.7) and stands(c-v*5.75,h,.7) else -1
	if L.road_at(c)[8]*2.<.5:return 3 if stands(c,h,.5) else -1
	return 0 if stands(c,h,1.) else -1

func column(kind:int,low_:float):
	var across=Vector3(np.x,0,np.y).normalized()
	var turn=Basis(across,Vector3.UP,across.cross(Vector3.UP))
	var c=side(0.,0.)
	var top_=c.y-BEAM
	var skin=CONCRETE*.88*tone(97,.06)
	var foot=low_-1.2
	var post=func(x:float,r:float):
		var at=c+across*x
		var y=L.y(Vector2(at.x,at.z))-1.2
		b.rod(Vector3(at.x,y,at.z),Vector3(at.x,top_-.5,at.z),r,skin,12)
		b.rod(Vector3(at.x,y,at.z),Vector3(at.x,y+1.5,at.z),r+.22,skin*.86,12)
		stop(at,r+.12,-INF,top_-.6)
	match kind:
		0:
			post.call(0.,.78)
			b.box(Vector3(c.x,top_-.38,c.z),Vector3(7.4,.76,1.5),skin*1.04,turn)
			b.box(Vector3(c.x,top_-.95,c.z),Vector3(4.2,.5,1.4),skin*.96,turn)
		1:
			for s in [-1.,1.]:post.call(s*5.75,.5)
			b.box(Vector3(c.x,top_-.42,c.z),Vector3(12.8,.84,1.2),skin*1.04,turn)
		2:
			for s in [-1.,1.]:post.call(s*5.2,.8)
			b.box(Vector3(c.x,top_-.5,c.z),Vector3(17.4,1.,1.7),skin*1.04,turn)
		3:
			b.box(Vector3(c.x,(top_+foot)*.5,c.z),Vector3(5.6,top_-foot,.7),skin,turn)
			b.box(Vector3(c.x,top_-.3,c.z),Vector3(7.6,.6,1.3),skin*1.04,turn)
			for x in [-2.6,-1.3,0.,1.3,2.6]:stop(c+across*x,.42,-INF,top_-.6)
	# Words somebody left on it.
	if L.hash2(n,id.x*7+id.z%977,941)<.34 and kind in [0,2]:
		var x=0. if kind==0 else 5.2
		var col=[Color("8c3b2e"),Color("35607a"),Color("d8d3c2"),Color("2d2d2f")][int(L.hash2(n,id.y,942)*4.)%4]
		for i in 5:b.box(c+across*(x-.5+i*.25)+Vector3(0,low_+1.5-c.y+.2*L.hash2(n+i,3,943),.86 if kind==0 else .88),Vector3(.16,.5+.4*L.hash2(n+i,5,943),.04),col)

# The seat at the end of a deck. t: which end of the piece, away: 1 if the deck goes on
# towards the end of the ribbon.
func seat(t:float,away:float):
	var nn=np.lerp(nq,t).normalized()
	var across=Vector3(nn.x,0,nn.y)
	var onward=Vector3(nn.y,0,-nn.x)*away
	var turn=Basis(across,Vector3.UP,across.cross(Vector3.UP))
	var c=side(0.,0.,t)
	var skin=CONCRETE*.9*tone(100,.05)
	var half=EDGE*wide
	b.box(c+Vector3(0,-1.5,0)+onward*.4,Vector3(half*2.,2.9,.9),skin,turn)
	# Where a grown man no longer fits below, a wall closes it.
	var wall=c+onward*3.1
	b.box(wall+Vector3(0,-2.2,0),Vector3(half*2.-.3,2.6,.5),skin*.94,turn)
	var h=c.y-.6
	for k in ceili(half*2./1.1):
		stop(wall+across*(-half+.55+k*1.1),.55,-INF,h)
	for s in [-1.,1.]:
		for d in [.6,1.7]:stop(c+across*s*(half-.35)+onward*d,.55,-INF,h)
		# Posts with a red band where the walls begin.
		var post=c+across*s*(half-.25)
		if joined(post):continue
		b.box(post+Vector3(0,.7,0),Vector3(.5,1.4,.6),CONCRETE,turn)
		b.box(post+Vector3(0,1.15,0),Vector3(.52,.24,.62),RED,turn)

# --- Ramps on the ground ------------------------------------------------------------------

func ground():
	var length=p.distance_to(q)
	if line.has("stub") and n==(0 if line.stub==0 else line.pts.size()-2):dead_end(line.stub)
	var slope=func(s:float)->float:return L.y(p)-L.y(p+np*s*9.)
	var mid=(p+q)*.5
	var near_deck=line.decks.any(func(d):return n+1>=d.x-1 and n<=d.y+1)
	for s in [-1.,1.]:
		var at=mid+np*s*4.9
		var v=Vector3(at.x,L.y(at),at.y)
		if joined(v) or L.road_at(at)[8]*2.<10.4 or absf(L.road_at(at)[0])<4.2:continue
		if slope.call(s)>1.8 or near_deck:guard(s,length)
	if line.name=="loop" and n%4==1:
		var s=outer()
		var at=p+np*s*5.6
		if L.road_at(at)[8]*2.>10.4 and absf(L.road_at(at)[0])>4.6:
			var dir=(q-p).normalized()
			var foot=Vector3(at.x,L.y(at),at.y)
			b.rod(foot-Vector3(0,.3,0),foot+Vector3(0,1.8,0),.05,STEEL,5)
			arrows(foot+Vector3(0,1.45,0),Basis(Vector3(-dir.y,0,dir.x),Vector3.UP,Vector3(-dir.x,0,-dir.y)),-s)
			chunk.low(Vector3(at.x,at.y,.16),1.8)
	if line.name=="over":return
	var flat=chunk.flat
	var col=Roads.PAINT.lerp(Roads.ASPHALT,.3+.35*worn)
	if L.hash2(n,int(id.z)%911,947)<.12+.45*worn:return
	var dir=(q-p)*.5
	for s in [-1.,1.]:
		var at=mid+np*s*3.45
		if L.road_at(at)[8]*2.<8.6 or joined(Vector3(at.x,lerpf(hp,hq,.5),at.y)):continue
		Roads.decal(flat,at,dir,np*.06,col)
	if line.way=="both" and n%2==0:Roads.decal(flat,mid,dir*.7,np*.06,col)

# Where the road was never carried on: blocks of concrete across it, a red and white board.
func dead_end(which:int):
	var dir=(q-p).normalized()*(-1. if which==0 else 1.)
	var end=p if which==0 else q
	var across=Vector2(-dir.y,dir.x)
	for k in 4:
		var at=end-dir*(1.6+.5*L.hash2(k,id.x,961))+across*(k-1.5)*2.35
		var h=L.y(at)
		var turn=(L.hash2(k,id.y,962)-.5)*.34
		var u=across.rotated(turn)
		var from=b.verts.size()
		var way=Basis(Vector3(u.x,0,u.y),Vector3.UP,Vector3(-u.y,0,u.x))
		b.box(Vector3(at.x,h+.16,at.y),Vector3(1.85,.5,.62),CONCRETE*.82*tone(k+20,.06),way)
		b.box(Vector3(at.x,h+.62,at.y),Vector3(1.85,.44,.3),CONCRETE*.9*tone(k+24,.06),way)
		b.part(from,"parapet",Vector3(at.x,h,at.y),[[at.x-u.x*.55,at.y-u.y*.55,.42],[at.x+u.x*.55,at.y+u.y*.55,.42]],.84)
	for s in [-1.,1.]:
		var at=end-dir*.3+across*s*2.4
		var foot=Vector3(at.x,L.y(at),at.y)
		var way=Basis(Vector3(across.x,0,across.y),Vector3.UP,Vector3(-across.y,0,across.x))
		var from=b.verts.size()
		for x in [-.8,.8]:b.box(foot+way.x*x+Vector3(0,.62,0),Vector3(.09,1.4,.09),STEEL*.75,way)
		for i in 6:b.box(foot+way.x*(i-2.5)*.42+Vector3(0,1.12,0),Vector3(.42,.36,.05),RED if i%2==0 else WHITE,way)
		b.part(from,"post",foot,[[at.x-across.x*.7,at.y-across.y*.7,.14],[at.x+across.x*.7,at.y+across.y*.7,.14]],1.3)

# Four metres of guard rail on the edge of a dam.
func guard(s:float,_length:float):
	var a=p+np*s*4.9
	var c=q+nq*s*4.9
	var start=b.verts.size()
	var ya=L.y(a)
	var yc=L.y(c)
	var bent=L.hash2(n,int(s)+id.z%977,944)
	var sag=.34*smoothstep(.86,1.,bent)
	var rust=STEEL.lerp(Color("7b4a30"),.15+.6*L.hash2(n/3,int(s),945))
	b.box(Vector3(a.x,ya+.36,a.y),Vector3(.12,.9,.12),STEEL*.72)
	var joints=[start,b.verts.size()]
	var in_=-np*s*.1
	Roads.beam(b,Vector3(a.x+in_.x,ya+.8,a.y+in_.y),Vector3(c.x+in_.x,yc+.8-sag,c.y+in_.y),.035,.31,rust)
	var mid=(a+c)*.5
	b.part(start,"railing",Vector3(mid.x,L.y(mid),mid.y),[[a.x,a.y,.2],[mid.x,mid.y,.2]],.82,joints)
