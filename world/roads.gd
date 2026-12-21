extends RefCounted
# Road furniture built per chunk from the road segments that cross it: bridges where a
# road crosses a lake or the sea, painted lines, crossings and manholes on paved
# streets, and the signs at town limits. Pieces are owned by the chunk holding their
# start point, at fixed arc-length steps, so neighbouring chunks never double them.
const L=preload("res://world/land.gd")
const Decay=preload("res://world/decay.gd")

const STEP:=3.
const RAIL:=L.BRIDGE_HALF+.25

# A box from A to B (top centre points), sloping with the road.
static func beam(b,a:Vector3,c:Vector3,half:float,thick:float,col:Color):
	var z=(c-a).normalized()
	var x=Vector3(z.z,0,-z.x).normalized()
	var y=z.cross(x)
	b.box((a+c)*.5-y*thick*.5,Vector3(half*2.,thick,a.distance_to(c)+.02),col,Basis(x,y,z))

static func bridges(chunk):
	for s in chunk.road_segments():
		if s[8]!=0. or s[12]>1.:continue
		var a=Vector2(s[0],s[1])
		var e=Vector2(s[2],s[3])
		var length=a.distance_to(e)
		if length<.01:continue
		var dir=(e-a)/length
		var side=dir.orthogonal()
		var arc=s[7]
		var timber=int(s[6])==L.DIRT
		var deck=Color("6b5038") if timber else Color("a9a59c")
		var rail=Color("5a4330") if timber else Color("8a9096")
		var t=ceilf(arc/STEP)*STEP
		chunk.shadow.tag=Vector2(5.,.3)
		while t<arc+length:
			var p=a+dir*(t-arc)
			var q=a+dir*(t+STEP-arc)
			var n=int(roundf(t/STEP))
			t+=STEP
			if not chunk.inside(p) or not (L.on_bridge(p) or L.on_bridge(q)):continue
			var b=chunk.shadow
			b.chill=chunk.near(p)[2]
			var top=L.xyz(p,.03)
			var end=L.xyz(q,.03)
			if top.distance_to(end)<.05:continue
			beam(b,top,end,L.BRIDGE_HALF+.4,.45 if timber else .6,deck)
			if timber:
				for k in 3:
					var f=(k+.5)/3.
					var plank=top.lerp(end,f)
					beam(b,plank-Vector3(dir.x,0,dir.y)*.12+Vector3(0,.02,0),plank+Vector3(dir.x,0,dir.y)*.12+Vector3(0,.02,0),L.BRIDGE_HALF+.35,.03,deck*.8)
			# Kerbs, posts and the hand rail on both sides.
			for sign in [-1.,1.]:
				var off=Vector3(side.x,0,side.y)*sign
				var post=top+off*RAIL
				if not timber:beam(b,top+off*(L.BRIDGE_HALF+.1)+Vector3(0,.22,0),end+off*(L.BRIDGE_HALF+.1)+Vector3(0,.22,0),.3,.24,deck*.92)
				b.box(post+Vector3(0,.55,0),Vector3(.14,1.1,.14),rail)
				beam(b,post+Vector3(0,1.05,0),end+off*RAIL+Vector3(0,1.05,0),.06,.08,rail)
				beam(b,post+Vector3(0,.6,0),end+off*RAIL+Vector3(0,.6,0),.04,.05,rail)
				for k in 2:
					var w=p.lerp(q,k*.5)+side*sign*RAIL
					chunk.solids.append(Vector3(w.x,w.y,.28))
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
static func crossings(chunk,paved:Array)->Array:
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
			if not known:out.append(x)
	return out

static func markings(chunk):
	var paved=[]
	for s in chunk.road_segments():
		if int(s[6])==L.PAVING and s[12]<=1.:paved.append(s)
	if paved.is_empty():return
	var b=chunk.flat
	var old=b.tag
	b.tag=Vector2(5.,.2)
	var junctions=crossings(chunk,paved)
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
				if x.distance_to(p)<10.:near=true
			if near:continue
			b.chill=chunk.near(p)[2]
			decal(b,p,dir*1.5,side*.07,paint)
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
				var q=p+side*(3.9 if roll<.48 else -3.9)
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
			for sg in [-1.,1.]:
				var c=x+dir*sg*8.
				if not chunk.inside(c):continue
				var twice=false
				for o in placed:
					if o.distance_to(c)<2.:twice=true
				if twice:continue
				placed.append(c)
				var road=L.road_at(c)
				if absf(road[0])>.8 or absf(Vector2(road[4],road[5]).dot(dir))<.95:continue
				b.chill=chunk.near(c)[2]
				var side=dir.orthogonal()
				for k in 8:
					var off=-3.5+k
					if L.hash2(int(c.x*3.)+k,int(c.y*3.),903)<wear*.35:continue
					decal(b,c+side*off,dir*1.4,side*.24,paint)
	b.tag=old
