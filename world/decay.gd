extends RefCounted
# Permanent neglect is independent of the temporary collision damage. Use a
# separate random stream so adding facade details never changes the street plan.
const L=preload("res://world/land.gd")
const Era=preload("res://world/era.gd")
const Identity=preload("res://world/identity.gd")
const IVY=[Color("394a27"),Color("53652f"),Color("697733"),Color("344529"),Color("4a612d")]

static func condition_at(p):
	# Where people live somebody mends the roof and washes the windows.
	if Era.whole>0.:return .03+.09*L.hash2(roundi(p.x),roundi(p.y),872)
	if L.Landmark.held(p):return .14
	var area=L.hash2(floori(p.x/78.),floori(p.y/78.),741)
	var lot=L.hash2(roundi(p.x),roundi(p.y),872)
	var wet=smoothstep(-.31,.32,L.n_moist.get_noise_2dv(p))
	wet=maxf(wet,.78*(1.-smoothstep(50.,260.,L.shore_distance(p))))
	return clampf(.2+area*.24+wet*.2+smoothstep(.14,.82,lot)*.52,.22,1.)

static func dress(b,p,w,d,tops,overhang=0.,cap:=1.):
	b.wear=minf(condition_at(p),cap)
	var town=L.nearest_node(p)
	if not town.is_empty() and town.p.distance_to(p)<town.radius:
		var id=Identity.of(town)
		var local=(p-town.p)/town.radius
		var radius=local.distance_to(Vector2.from_angle(id.escape)*.28)
		match id.fate:
			"silent":b.wear=minf(.36,b.wear)
			"orderly":b.wear=minf(.62,b.wear)
			"reclaimed":b.wear=maxf(.89,b.wear)
			"fire":
				if radius<.56:
					var soot=.82*(1.-smoothstep(.29,.56,radius))
					for i in b.colors.size():
						b.colors[i]=b.colors[i].lerp(Color("292623"),soot)
			"flood":
				if L.y(p)<town.h+.65:
					for side in [-1.,1.]:
						for h in [.28,.68]:
							b.box(Vector3(0,h,side*(d+.035)),Vector3(w*1.98,.38,.05),Color("836349") if h<.5 else Color("a68962"))
			"siege":
				if radius<.55:
					for x in [-w*.56,w*.56]:
						for h in [1.17,1.69]:
							b.box(Vector3(x,h,d+.19),Vector3(w*.62,.24,.09),Color("74563e"),Basis(Vector3.BACK,.16 if h>1.4 else -.16))
	if b.wear<.4:return
	var rng=RandomNumberGenerator.new()
	rng.seed=hash(Vector3i(roundi(p.x),roundi(p.y),L.SEED+407))
	windows(b,rng)
	for half in tops.size():
		var width=w/tops.size()
		var center=-w+(half*2+1)*width
		var top=tops[half]
		for face in [1.,-1.]:
			var start=b.verts.size()
			var z=d+overhang
			var x=center*face
			if top<=3.1:z=d
			var edge=x+(width-.43)*(-1. if rng.randf()<.5 else 1.)
			fracture(b,rng,Vector3(edge,top-.14,z+.012),minf(top-(3.1 if overhang>0. and top>3.1 else .28),4.6),signf(x-edge))
			if b.wear>.62:
				ivy(b,rng,Vector3(x+rng.randf_range(-.55,.55)*width,top-.07,z+.15),minf(top-.35,5.3))
			if face<0.:b.place(start,Vector3.ZERO,Basis(Vector3.UP,PI),Vector3.ZERO)
	# Exposed party walls and the sides of free-standing houses.
	for side in [-1.,1.]:
		var start=b.verts.size()
		var top=tops[0] if side<0 else tops[-1]
		var z=w+overhang
		fracture(b,rng,Vector3(-d*.57,top-.19,z+.014),minf(top-.44,6.7),1.)
		if b.wear>.73 and w<6.:ivy(b,rng,Vector3(d*.31,top-.15,z+.08),minf(top-.4,6.))
		b.place(start,Vector3.ZERO,Basis(Vector3.UP,side*PI*.5),Vector3.ZERO)
	b.tag=Vector2.ZERO

static func fracture(b,rng,at,length,drift):
	b.tag.x=7.
	var shade=Color("241e1b")
	var prev=at
	for j in 13:
		var t=(j+1)/13.
		var end=at+Vector3(drift*(t*1.18+rng.randf_range(-.19,.19)),-t*length,0.)
		var rim=Vector3.RIGHT*lerpf(.093,.021,t)
		b.quad(prev-rim,prev+rim,end+rim*.73,end-rim*.73,shade)
		if j==4 or j==8:
			var joint=end+Vector3(-drift*.31,-.23,0.)
			b.quad(end-rim,end+rim,joint+rim*.46,joint-rim*.46,shade)
			b.tri(joint-rim*.46,joint+rim*.46,joint+Vector3(-.12*drift,-.41,0.),shade)
		prev=end

static func ivy(b,rng,at,height):
	b.tag.x=8.
	var size=rng.randf_range(.72,1.14)
	for row in 6:
		var x=(row-2.5)*size*.38
		var length=height*rng.randf_range(.31,.94)*(1.-absf(x)*.34)
		var count=maxi(3,ceili(length/.34))
		var prev=at+Vector3(x,0,row*.008)
		for k in count:
			var t=(k+1.)/count
			var end=at+Vector3(x+.18*sin(row+5.*t),-length*t,row*.008+.026)
			var r=Vector3.RIGHT*(.26-.18*t)*size
			b.quad(prev-r,prev+r,end+r*.76,end-r*.76,IVY[rng.randi_range(0,4)])
			var offset=rng.randf_range(.82,1.72)*(-1 if k%2 else 1)
			b.tri(prev,end+r*offset+Vector3(0,.15,.08),end-Vector3.UP*.14,IVY[rng.randi_range(0,4)])
			prev=end

# Tagged glass rectangles are emitted as two triangles by Batch.quad.
static func windows(b,rng):
	var k=0
	var limit=b.verts.size()
	while k+5<limit:
		if b.uvs[k].x!=3.:
			k+=3
			continue
		var a=b.verts[k]
		var u=b.verts[k+2]-a
		var v=b.verts[k+4]-a
		var n=b.normals[k]
		if rng.randf()<.64*b.wear:
			for j in 6:b.colors[k+j]=Color("171c1b")
			b.tag.x=7.
			var offset=n*.012
			b.tri(a+offset,a+u*.68+offset,a+v*.63+offset,Color("526161"))
			b.tri(a+u+v+offset,a+v+u*.38+offset,a+u+v*.7+offset,Color("404d4f"))
			if rng.randf()<.55:
				for j in 2:
					var left=a-u*.09+v*(.17+.42*j)+n*(.086+.027*j)
					var right=left+u*1.18+v*rng.randf_range(-.14,.16)
					var h=v*rng.randf_range(.12,.18)
					b.quad(left,right,right+h,left+h,Color("816246")*rng.randf_range(.68,1.15))
		k+=6

# Non-blocking tufts and chips stay beside the foundation. Sample the slope
# here rather than placing all debris at the building's centre elevation.
static func verge(b,p,yaw,width,depth,amount):
	if amount<.55:return
	var rng=RandomNumberGenerator.new()
	rng.seed=hash(Vector3i(roundi(p.x),roundi(p.y),304))
	var along=Vector2.from_angle(yaw)
	var out=Vector2(-along.y,along.x)
	var old=b.tag
	for sign_x in [-1.,1.]:
		var anchor=p+along*width*.72*sign_x+out*(depth+.42)
		for j in 6:
			var q=anchor+along*width*rng.randf_range(-.29,.29)+out*rng.randf_range(-.17,.49)
			var at=L.xyz(q,-.062)
			b.tag=Vector2(4.,rng.randf())
			var col=IVY[rng.randi_range(0,4)]
			for blade in 8:
				var dir=Vector3.RIGHT.rotated(Vector3.UP,rng.randf()*TAU)
				var v=dir.cross(Vector3.UP)*rng.randf_range(.059,.124)
				var root=at+dir*rng.randf_range(.02,.21)
				b.tri(root-v,root+v,root+dir*.31+Vector3.UP*rng.randf_range(.32,1.21)*amount,col*rng.randf_range(.78,1.23))
			b.tag=Vector2(5.,0.)
			if rng.randf()<.65:
				b.box(at+Vector3.UP*.085,Vector3(rng.randf_range(.15,.46),.14,.24),Color("a58e73"),Basis(Vector3.UP,rng.randf()*PI))
	b.tag=old
