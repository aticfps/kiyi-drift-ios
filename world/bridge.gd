extends RefCounted
# Bridges. Where a road between towns crosses water, L.wet_road() says from where to where;
# each crossing gets one way of building over its whole length: timber trestle, masonry
# arches, steel truss or concrete girders. Built in pieces of STEP metres of arc length, by
# the chunk that holds the start of the piece, so that neighbours fit without a gap.
const L=preload("res://world/land.gd")
const TIMBER:=0
const STONE:=1
const TRUSS:=2
const GIRDER:=3
const STEP:=3.
const RAIL:=L.BRIDGE_HALF+.25
const EDGE:=4.75
# Metres between two piers, in pieces.
const BAY:=[2,4,6,5]
const HIGH:=[1.1,1.,2.15,1.1]
const WOOD:=Color("7a5c40")
const PILE:=Color("4d3a29")
const MASONRY:=Color("a8987c")
const CONCRETE:=Color("a9a69d")
const PAINT:=[Color("5b7a66"),Color("8a4f3a"),Color("66798a"),Color("7d7f7a")]

static var lock:=Mutex.new()
static var spans:={}

# The crossings of a road between towns: [[first metre, last metre, way of building, roll]].
static func of(id:Vector3i)->Array:
	lock.lock()
	var hit=spans.get(id)
	lock.unlock()
	if hit!=null:return hit
	var out=[]
	var e=L.road_of(id)
	if not e.is_empty():out=find(e)
	lock.lock()
	if spans.size()>600:spans.clear()
	spans[id]=out
	lock.unlock()
	return out

static func find(e:Dictionary)->Array:
	var out=[]
	var arc=0.
	var first=-1.
	var last=-1.
	for k in e.pts.size()-1:
		var a:Vector2=e.pts[k]
		var b:Vector2=e.pts[k+1]
		var length=a.distance_to(b)
		var dir=(b-a)/maxf(length,.001)
		# Far from any water nothing has to be looked at closely.
		if L.shore_distance((a+b)*.5)<60.:
			var n=ceili(length/1.5)
			for m in n:
				if not L.wet_road(a+dir*(length*m/n),dir,e.get("narrow",1.)):continue
				var at=arc+length*m/n
				if first>=0. and at-last>9.:
					out.append([first,last])
					first=-1.
				if first<0.:first=at
				last=at+1.5
		arc+=length
	if first>=0.:out.append([first,last])
	for k in out.size():
		var roll=L.hash2(e.id.x*4+e.id.z,e.id.y,930+k)
		out[k].append(GIRDER if L.fast(e.id.z) else over_rails(out[k][1]-out[k][0],roll) if L.rail(e.id.z) else way(out[k][1]-out[k][0],roll,e.kind))
		out[k].append(roll)
	return out

# Railways cross on stone viaducts and steel trusses.
static func over_rails(length:float,roll:float)->int:
	if length<190.:return STONE if roll<.55 else (TRUSS if roll<.85 else GIRDER)
	return TRUSS if roll<.6 else GIRDER

static func way(length:float,roll:float,kind:int)->int:
	if length<75.:return STONE if roll<.5 else (TIMBER if kind==L.DIRT else GIRDER)
	if length<190.:return TRUSS if roll<.36 else (STONE if roll<.56 else (TIMBER if roll<.76 and kind==L.DIRT else GIRDER))
	return TRUSS if roll<.28 else GIRDER

# What someone walks on: -1 off a bridge.
static func way_at(p:Vector2)->int:
	if not L.on_bridge(p):return -1
	var best=null
	var least=L.BRIDGE_HALF+.1
	var at=0.
	for s in L.segments_near(p):
		if s[8]!=0.:continue
		var a=Vector2(s[0],s[1])
		var q=Geometry2D.get_closest_point_to_segment(p,a,Vector2(s[2],s[3]))
		if p.distance_to(q)*s[12]<least:
			least=p.distance_to(q)*s[12]
			best=s
			at=s[7]+a.distance_to(q)
	if best==null:return GIRDER
	for span in of(Vector3i(int(best[9]),int(best[10]),int(best[11]))):
		if at>span[0]-4. and at<span[1]+4.:return span[2]
	return GIRDER

# One piece from p to q; np and nq are the normals to the left there, n its number on the road.
var b
var p:Vector2
var q:Vector2
var np:Vector2
var nq:Vector2
var hp:float
var hq:float
var n:int
var salt:int
var id:Vector3i
# How many times as wide as an ordinary road.
var wide:=1.
var track:=false

func side(off:float,h:float,t:=0.)->Vector3:
	var w=p.lerp(q,t)+np.lerp(nq,t)*off*wide
	return Vector3(w.x,lerpf(hp,hq,t)+h,w.y)

# A tone that stays with its place.
func tone(k:int,spread:=.1)->float:
	return 1.+(L.hash2(n*7+k,id.x*31+id.y*17+id.z,931)-.5)*spread*2.

# A slab along the road between two offsets.
func strip(from:float,to:float,h:float,thick:float,col:Color,t0:=0.,t1:=1.):
	slab(side(maxf(from,to),h,t0),side(minf(from,to),h,t0),side(maxf(from,to),h,t1),side(minf(from,to),h,t1),thick,col)

func slab(l0:Vector3,r0:Vector3,l1:Vector3,r1:Vector3,thick:float,col:Color):
	var d=Vector3(0,thick,0)
	b.quad(l0,l1,r1,r0,col)
	b.quad(l0-d,l0,r0,r0-d,col*.86)
	b.quad(r1-d,r1,l1,l1-d,col*.86)
	b.quad(l1-d,l1,l0,l0-d,col*.84)
	b.quad(r0-d,r0,r1,r1-d,col*.84)

# A straight timber or steel member.
func bar(a:Vector3,c:Vector3,wide:float,thick:float,col:Color):
	var z=(c-a).normalized()
	var x=Vector3(z.z,0,-z.x)
	x=x.normalized() if x.length()>.01 else Vector3(np.x,0,np.y)
	b.box((a+c)*.5,Vector3(wide,thick,a.distance_to(c)),col,Basis(x,z.cross(x),z))

func low()->float:
	return minf(L.base_height(p),0.)-1.2

func build(kind:int,roll:float,first:bool,last:bool):
	match kind:
		TIMBER:timber()
		STONE:stone()
		TRUSS:truss(PAINT[int(roll*97.)%PAINT.size()],first,last)
		_:girder(roll)
	if n%BAY[kind]==0 and not first and not last:pier(kind)
	if first:abutment(0.,-1.,kind)
	if last:abutment(1.,1.,kind)

# --- Decks ------------------------------------------------------------------------------

# Every piece of it can be broken off by a car (world/breakage.gd).
func rail(col:Color,rows:Array,post:float,high:float,stuff:String,struts:=false):
	for s in [-1.,1.]:
		var from=b.verts.size()
		var joints=[from]
		var at=side(s*RAIL,0.)
		b.box(at+Vector3(0,high*.5,0),Vector3(post,high,post),col*tone(int(s)+2,.08))
		for r in rows:
			joints.append(b.verts.size())
			strip(s*RAIL-r[1],s*RAIL+r[1],r[0],r[2],col*tone(int(s)+5,.05))
		if struts:bar(side(s*(RAIL+.05),.85),side(s*(RAIL+.62),-.2),.07,.07,PILE*1.2)
		b.part(from,stuff,side(s*RAIL,0.,.5),discs(s),high,joints)

# What stands for one side of the piece.
func discs(s:float)->Array:
	var out=[]
	for k in 2:
		var at=side(s*RAIL,0.,k*.5)
		out.append([at.x,at.z,.28])
	return out

func planks(half:float,col:Color,many:=6):
	for k in many:
		var jut=.12*L.hash2(n*7+k,id.x+id.y*5,932)
		var lift=.02*L.hash2(n*11+k,id.x,933)
		strip(-half-jut,half+jut,lift,.1,col*tone(k+10,.16),(k+.04)/many,(k+.96)/many)

func timber():
	planks(L.BRIDGE_HALF+.1,WOOD)
	# Boards for the wheels lie along it.
	for x in [-2.7,-1.5,1.5,2.7]:strip(x-.5,x+.5,.055,.05,WOOD*.82*tone(int(x*3.)+30,.1))
	for x in [-3.7,3.7]:strip(x-.17,x+.17,-.1,.42,PILE*1.1)
	rail(WOOD*.72,[[1.1,.06,.09],[.62,.045,.08]],.15,1.08,"balustrade",true)

func girder(roll:float):
	strip(-L.BRIDGE_HALF,L.BRIDGE_HALF,-.02,.26,CONCRETE*.8)
	# Worn asphalt, patched here and there.
	strip(-3.75,3.75,0.,.03,Color("6b6963")*tone(1,.05))
	if L.hash2(n,id.x*3+id.y,934)<.16:
		var x=lerpf(-2.4,2.4,L.hash2(n,id.y,935))
		strip(x-.8,x+.8,.012,.02,Color("4c4b49"),.15,.8)
	for s in [-1.,1.]:
		strip(s*3.75,s*EDGE,.2,.5,CONCRETE*tone(int(s)+3,.05))
		strip(s*3.3,s*4.1,-.28,.95,CONCRETE*.72*tone(int(s)+6,.04))
		# Rain has left dark runs under the drains.
		if n%2==0:bar(side(s*(EDGE+.012),.16,.5),side(s*(EDGE+.012),-.3,.5),.3,.02,CONCRETE*.55)
	rail(Color("8d959a"),[[1.08,.05/wide,.09],[.78,.03/wide,.06],[.5,.03/wide,.06]],.1,1.08,"railing")
	# A wall of concrete between the two directions, and their lines.
	if wide>1.5:
		var from=b.verts.size()
		strip(-.3/wide,.3/wide,.42,.42,CONCRETE*1.12*tone(9,.05))
		strip(-.15/wide,.15/wide,.86,.46,CONCRETE*1.18*tone(9,.05))
		var foot=side(0.,0.,.5)
		b.part(from,"parapet",foot,[[side(0.,0.,.2).x,side(0.,0.,.2).z,.34],[side(0.,0.,.8).x,side(0.,0.,.8).z,.34]],.86)
		for s in [-1.,1.]:
			for x in [.65,3.6]:strip(s*x-.035,s*x+.035,.008,.01,Color("b9b6aa"))
			if n%3==0:strip(s*2.15-.035,s*2.15+.035,.008,.01,Color("b9b6aa"))
	if n%BAY[GIRDER]==0:strip(-3.9,3.9,.014,.03,Color("37393b"),0.,.05)
	if n%10==0 and roll>.45 and not track:lamp(1. if n%20==0 else -1.)

# A street lamp nobody feeds any more.
func lamp(s:float):
	var foot=side(s*(RAIL+.18),.1)
	var top=foot+Vector3(0,5.4,0)
	var inward=side(s*(RAIL-1.7),5.55)
	b.rod(foot,top,.09,Color("7b8286"),6,.06)
	b.rod(top,inward,.05,Color("7b8286"),5)
	b.box(inward,Vector3(.5,.12,.3),Color("c9ccc6"),Basis(Vector3.UP,-np.angle()))

func truss(paint:Color,first:bool,last:bool):
	planks(3.9,WOOD*.92,5)
	for x in [-2.,2.]:strip(x-.55,x+.55,.05,.04,Color("7a7467")*tone(int(x)+40,.08))
	bar(side(-EDGE,-.3),side(EDGE,-.3),.3,.42,paint*.7)
	for s in [-1.,1.]:
		var from=side(s*EDGE,2.1)
		var to=side(s*EDGE,2.1,1.)
		# The ends lean in towards the deck.
		if first:from=side(s*EDGE,.05)
		if last:to=side(s*EDGE,.05,1.)
		var col=paint*tone(int(s)+3,.12)
		bar(from,to,.34,.3,col)
		bar(side(s*EDGE,-.16),side(s*EDGE,-.16,1.),.34,.4,col*.9)
		if not first:
			bar(side(s*EDGE,-.1),side(s*EDGE,2.05),.2,.2,col*.94)
			b.box(side(s*EDGE,.12),Vector3(.44,.5,.44),col*.82,Basis(Vector3.UP,-np.angle()))
		if not first and not last:
			var up=n%2==0
			bar(side(s*(EDGE-.05),0. if up else 2.),side(s*(EDGE-.05),2. if up else 0.,1.),.12,.14,col*.98)
		strip(s*(EDGE-.35),s*(EDGE-.27),1.02,.09,Color("8d959a"))

# --- Masonry ----------------------------------------------------------------------------

# Height of the arch over the water, by the metre of its bay; INF where there is a pier.
func arch(u:float,top:float)->float:
	var x=(u-6.)/5.
	if absf(x)>=1.:return -INF
	return .15+(top-.15)*sqrt(1.-x*x)

func stone():
	for i in 2:
		for k in 5:
			var from=-L.BRIDGE_HALF+k*1.72
			strip(from,from+1.7,.012*L.hash2(n*3+i,k+id.x,936),.2,MASONRY*.86*tone(k+i*7,.12),i*.5,i*.5+.495)
	var bay=posmod(n,4)*3.
	var bottom=low()
	for s in [-1.,1.]:
		var start=b.verts.size()
		var joints=[]
		for i in 2:
			for j in 2:
				joints.append(b.verts.size())
				strip(s*4.28,s*(EDGE-.02*(j+i)),.44+.42*j,.46,MASONRY*tone(20+int(s)+i*3+j*5,.13),i*.5,i*.5+.5)
		for k in 3:
			joints.append(b.verts.size())
			strip(s*4.2,s*(EDGE+.07),.98,.13,MASONRY*1.1*tone(int(s)+50+k,.05),k/3.,(k+1)/3.)
		b.part(start,"parapet",side(s*RAIL,0.,.5),discs(s),1.,joints)
		for i in 3:
			var t0=i/3.
			var t1=(i+1)/3.
			var high=side(s*4.7,0.,(t0+t1)*.5).y
			var a0=arch(bay+t0*3.,high-.6)
			var a1=arch(bay+t1*3.,high-.6)
			var skin=MASONRY*tone(60+i+int(s)*4,.1)
			var from=[side(s*4.7,.02,t0),side(s*4.7,.02,t1)]
			var y0=bottom if a0==-INF else a0
			var y1=bottom if a1==-INF else a1
			# At the edge of a pier the opening drops straight down.
			if a0==-INF and a1!=-INF:y0=.15
			if a1==-INF and a0!=-INF:y1=.15
			face(from[0],from[1],Vector3(from[1].x,y1,from[1].z),Vector3(from[0].x,y0,from[0].z),s,skin)
			if a0!=-INF or a1!=-INF:
				# The ring of wedge stones, standing out a little.
				var out0=side(s*4.8,0.,t0)
				var out1=side(s*4.8,0.,t1)
				face(Vector3(out0.x,y0+.42,out0.z),Vector3(out1.x,y1+.42,out1.z),Vector3(out1.x,y1,out1.z),Vector3(out0.x,y0,out0.z),s,MASONRY*1.14*tone(80+i,.12))
				var in0=side(-s*4.7,0.,t0)
				var in1=side(-s*4.7,0.,t1)
				if s>0.:b.quad(Vector3(from[0].x,y0,from[0].z),Vector3(from[1].x,y1,from[1].z),Vector3(in1.x,y1,in1.z),Vector3(in0.x,y0,in0.z),MASONRY*.45)

# A wall seen from the side s.
func face(a:Vector3,c:Vector3,d:Vector3,e:Vector3,s:float,col:Color):
	if s>0.:b.quad(a,c,d,e,col)
	else:b.quad(a,e,d,c,col)

# --- Below ------------------------------------------------------------------------------

func pier(kind:int):
	var bottom=low()
	var way=Vector3(np.y,0,-np.x)
	var across=Vector3(np.x,0,np.y)
	var turn=Basis(across,Vector3.UP,across.cross(Vector3.UP))
	var c=side(0.,0.)
	var at=func(x:float,y:float)->Vector3:return Vector3(c.x+across.x*x*wide,y,c.z+across.z*x*wide)
	match kind:
		TIMBER:
			for x in [-3.6,-1.3,1.3,3.6]:
				var lean=signf(x)*(.55 if absf(x)>2. else .1)
				b.rod(at.call(x+lean,bottom),at.call(x,c.y-.5),.2,PILE*tone(int(x)+90),6,.17)
				# Wet and green at the water.
				b.rod(at.call(x+lean*.9,-.3),at.call(x+lean*.8,.45),.215,Color("39402f"),6,.2)
			bar(at.call(-4.4,c.y-.58),at.call(4.4,c.y-.58),.34,.34,PILE*1.15)
			for s in [-1.,1.]:bar(at.call(-3.8*s,.5)+way*.22*s,at.call(3.7*s,c.y-.75)+way*.22*s,.09,.2,PILE*1.3)
		STONE:
			# Cutwaters against ice and current on both sides.
			var top=lerpf(.2,c.y,.62)
			for s in [-1.,1.]:
				var l=at.call(4.7*s,0.)+way*.98
				var r=at.call(4.7*s,0.)-way*.98
				var tip=at.call(6.1*s,0.)
				var low_=func(v:Vector3,y:float):return Vector3(v.x,y,v.z)
				var skin=MASONRY*tone(95+int(s),.08)
				face(low_.call(r,top),low_.call(tip,top),low_.call(tip,bottom),low_.call(r,bottom),-s,skin*.92)
				face(low_.call(tip,top),low_.call(l,top),low_.call(l,bottom),low_.call(tip,bottom),-s,skin)
				var peak=at.call(4.72*s,top+.75)
				for t in [[r,tip],[tip,l]]:
					if s>0.:b.tri(peak,low_.call(t[1],top),low_.call(t[0],top),skin*1.1)
					else:b.tri(peak,low_.call(t[0],top),low_.call(t[1],top),skin*1.1)
		TRUSS:
			b.box(at.call(0.,(c.y-.5+bottom)*.5),Vector3(8.2,c.y-.5-bottom,1.1),CONCRETE*.84*tone(97),turn)
			for s in [-1.,1.]:b.rod(at.call(4.1*s,bottom),at.call(4.1*s,c.y-.5),.55,CONCRETE*.84*tone(97),8)
			b.box(at.call(0.,c.y-.42),Vector3(9.9,.3,1.4),CONCRETE*.95,turn)
			b.box(at.call(0.,.0),Vector3(9.7,.8,1.7),Color("6c6c60"),turn)
		_:
			for x in ([-2.7,2.7] if wide<1.5 else [-3.2,0.,3.2]):
				b.rod(at.call(x,bottom),at.call(x,c.y-1.5),.62,CONCRETE*.86*tone(int(x)+97,.06),10)
				b.rod(at.call(x,-.3),at.call(x,.4),.65,Color("63655a"),10)
			b.box(at.call(0.,c.y-1.55),Vector3(8.8*wide,.75,1.15),CONCRETE*.93*tone(99,.05),turn)
			b.box(at.call(0.,bottom*.5),Vector3(7.8*wide,.9-bottom,2.),CONCRETE*.66,turn)

# Where it meets the bank: a wall under the deck, wings that hold the fill, posts. t 0 at the
# start of the piece and 1 at its end; away -1 or 1 along the road, towards the land.
func abutment(t:float,away:float,kind:int):
	var normal=np.lerp(nq,t).normalized()
	var across=Vector3(normal.x,0,normal.y)
	var out=Vector3(normal.y,0,-normal.x)*away
	var c=side(0.,0.,t)
	var skin=MASONRY if kind in [STONE,TIMBER] else CONCRETE
	var turn=Basis(across,Vector3.UP,across.cross(Vector3.UP))
	var bottom=minf(L.base_height(Vector2(c.x,c.z)),0.)-.8
	b.box(Vector3(c.x,(c.y-.14+bottom)*.5,c.z)+out*.1,Vector3(EDGE*2.*wide+.3,c.y-.14-bottom,1.5),skin*.88,turn)
	for s in [-1.,1.]:
		var root=c+across*s*(EDGE*wide+.05)+out*.4
		var far=root+(out*.86+across*s*.5)*5.2
		var end=L.base_height(Vector2(far.x,far.z))+.3
		var d=(far-root).normalized().cross(Vector3.UP)*.24
		var a=[root-d,root+d,far+d,far-d]
		var high=[c.y+.12,c.y+.12,minf(end,c.y),minf(end,c.y)]
		var up=[]
		var down=[]
		for k in 4:
			up.append(Vector3(a[k].x,high[k],a[k].z))
			down.append(Vector3(a[k].x,bottom,a[k].z))
		var tint=skin*tone(100+int(s),.06)
		b.quad(up[0],up[3],up[2],up[1],tint*1.12)
		for k in 4:
			var j=(k+1)%4
			b.quad(up[k],up[j],down[j],down[k],tint*(.95 if k%2 else .84))
		# A stone post, or a white one with a red band.
		var post=c+across*s*RAIL*wide+out*.35
		if kind==STONE:
			b.box(post+Vector3(0,.65,0),Vector3(.75,1.3,.75),MASONRY*1.05,turn)
			b.box(post+Vector3(0,1.36,0),Vector3(.9,.14,.9),MASONRY*1.18,turn)
		else:
			b.box(post+Vector3(0,.6,0),Vector3(.26,1.2,.26),Color("dcd9cf"),turn)
			b.box(post+Vector3(0,.95,0),Vector3(.28,.22,.28),Color("b03a2e"),turn)
