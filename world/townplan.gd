extends RefCounted
# How the streets of a village or a town lie, in its own frame: metres from the centre,
# before it is turned by town.angle. The street everybody came by runs through the middle
# and is older than the rest. Villages hang from it with a few crooked lanes, some around a
# green; towns add a crossing street, and later straight streets behind it whose corners
# seldom meet across the way, beside an old quarter that kept its bends.
# Knows nothing of the ground; world/land.gd lays the streets, world/parcels.gd the lots.
# Lots stand 13 m apart, so straight streets lie on multiples of that.
const Cityplan=preload("res://world/cityplan.gd")
const LOT:=13.
const PAVING:=3
const GRAVEL:=2
const DIRT:=1
# Lanes are narrower than a street (see street() in land.gd).
const LANE:=1.22

static func h(town:Dictionary,k:int)->float:
	return Cityplan.h(town,k,town.size,9001)

static func either(town:Dictionary,k:int)->float:
	return 1. if h(town,k)<.5 else -1.

# {"arms": [{"pts" from the centre outwards, "kind", "narrow", "bent"}], the first two are
# the main street, "streets": [the same, from one end to the other], "green": the outline of
# an open space, if the place has one}
static func plan(town:Dictionary)->Dictionary:
	match int(town.size):
		1:return village(town)
		2:return market_town(town)
		3:return large_town(town)
	return {"arms":[],"streets":[]}

# Which way the arms point, for turning the place towards its neighbours.
static func arm_angles(town:Dictionary)->Array:
	return plan(town).arms.map(func(a):return a.pts[-1].angle())

static func way(pts:PackedVector2Array,kind:int,narrow:=1.,bent:=true)->Dictionary:
	return {"pts":pts,"kind":kind,"narrow":narrow,"bent":bent}

static func straight(a:Vector2,b:Vector2)->PackedVector2Array:
	var n=maxi(1,ceili(a.distance_to(b)/13.))
	var out=PackedVector2Array()
	for k in n+1:out.append(a.lerp(b,float(k)/n))
	return out

# A lane that starts out in one direction and slowly turns.
static func lane(from:Vector2,heading:float,length:float,bend:float)->PackedVector2Array:
	var out=PackedVector2Array([from])
	var n=maxi(2,ceili(length/9.))
	var p=from
	for k in n:
		p+=Vector2.from_angle(heading+bend*(k+.5)/n)*length/n
		out.append(p)
	return out

# A lane that leaves a straight street and comes back to it further on.
static func loop(x0:float,x1:float,y0:float,deep:float,wave:float,phase:float)->PackedVector2Array:
	var fine=PackedVector2Array()
	for k in 65:
		var a=PI*(1.-k/64.)
		var x=(x0+x1)*.5+(x1-x0)*.5*signf(cos(a))*pow(absf(cos(a)),.55)
		var up=pow(absf(sin(a)),.6)
		fine.append(Vector2(x+wave*.6*up*sin(up*2.+phase),y0+deep*up+wave*up*sin(x*.055+phase)))
	return even(fine,10.)

# The same line with points at equal distances.
static func even(line:PackedVector2Array,step:float)->PackedVector2Array:
	var length=0.
	for k in line.size()-1:length+=line[k].distance_to(line[k+1])
	var n=maxi(2,roundi(length/step))
	var out=PackedVector2Array([line[0]])
	var want=length/n
	var run=0.
	for k in line.size()-1:
		var d=line[k].distance_to(line[k+1])
		while d>0. and run+d>=want*out.size() and out.size()<n:
			out.append(line[k].lerp(line[k+1],(want*out.size()-run)/d))
		run+=d
	out.append(line[-1])
	return out

static func village(town:Dictionary)->Dictionary:
	var main=GRAVEL if h(town,1)<.55 else DIRT
	var high=lerpf(3.,8.,h(town,2))*either(town,3)
	var wave=lerpf(.03,.045,h(town,4))
	var phase=h(town,5)*TAU
	var line=func(x):return Vector2(x,high*(sin(x*wave+phase)-sin(phase)))
	var reach=lerpf(66.,80.,h(town,6))
	var arms=[]
	for s in [-1.,1.]:
		var pts=PackedVector2Array()
		for k in 9:pts.append(line.call(s*reach*k/8.))
		arms.append(way(pts,main))
	var streets=[]
	var open=PackedVector2Array()
	var side=either(town,7)
	var turn=func(k):return side*(PI*.5+lerpf(-.35,.35,h(town,k)))
	match int(town.layout):
		0:
			# Two lanes, one to either side.
			streets.append(way(lane(line.call(lerpf(12.,30.,h(town,8))),turn.call(9),lerpf(44.,62.,h(town,10)),lerpf(-.7,.7,h(town,11))),DIRT,LANE))
			streets.append(way(lane(line.call(-lerpf(14.,34.,h(town,12))),-turn.call(13),lerpf(40.,60.,h(town,14)),lerpf(-.7,.7,h(town,15))),DIRT,LANE))
		1:
			# A fork: a second road leads up from the middle.
			arms.append(way(lane(line.call(0.),turn.call(9),lerpf(64.,76.,h(town,10)),lerpf(-.4,.4,h(town,11))),DIRT))
			streets.append(way(lane(line.call(-lerpf(28.,40.,h(town,12))*either(town,16)),-turn.call(13),lerpf(36.,56.,h(town,14)),lerpf(-.6,.6,h(town,15))),DIRT,LANE))
		_:
			# The street parts around a green.
			var x0=-lerpf(24.,34.,h(town,8))
			var x1=x0+lerpf(58.,68.,h(town,9))
			var a=line.call(x0)
			var b=line.call(x1)
			var pts=loop(a.x,b.x,0.,lerpf(25.,30.,h(town,10))*side,1.5,phase)
			for k in pts.size():pts[k].y+=lerpf(a.y,b.y,clampf((pts[k].x-a.x)/(b.x-a.x),0.,1.))
			streets.append(way(pts,main if h(town,11)<.5 else DIRT,1.1))
			open=pts.duplicate()
			for k in range(7,0,-1):open.append(line.call(lerpf(x0,x1,k/8.)))
			streets.append(way(lane(line.call(lerpf(-12.,16.,h(town,12))),-turn.call(13),lerpf(40.,60.,h(town,14)),lerpf(-.7,.7,h(town,15))),DIRT,LANE))
	return {"arms":arms,"streets":streets,"green":open}

static func market_town(town:Dictionary)->Dictionary:
	var main=PAVING if h(town,1)<.7 else GRAVEL
	var back=GRAVEL if h(town,2)<.5 else DIRT
	var arms=[]
	for s in [-1.,1.]:arms.append(way(straight(Vector2.ZERO,Vector2(s*LOT*(8+int(h(town,3+int(s))*3.)),0)),main,1.,false))
	var streets=[]
	var open=PackedVector2Array()
	var side=either(town,7)
	var phase=h(town,8)*TAU
	var c0=LOT*[0,0,3,-3,2][int(h(town,9)*5.)]
	match int(town.layout):
		0:
			# A crossroads, straight streets on one side, the old quarter on the other.
			for s in [-1.,1.]:arms.append(way(straight(Vector2(c0,0),Vector2(c0,s*LOT*(6+int(h(town,11+int(s))*3.)))),main if s==side else back,1.,false))
			var x0=LOT*-(4+int(h(town,14)*3.))
			var x1=LOT*(4+int(h(town,15)*3.))
			streets.append(way(straight(Vector2(x0,side*39.),Vector2(x1,side*39.)),back,1.,false))
			var column=LOT*(5. if c0<=0. else -5.)
			streets.append(way(straight(Vector2(column,0),Vector2(column,side*39.)),back,1.,false))
			var out=-1. if h(town,16)<.5 else 1.
			streets.append(way(loop(c0+out*28.,c0+out*lerpf(92.,104.,h(town,17)),0.,-side*lerpf(44.,54.,h(town,18)),4.,phase),DIRT,LANE))
			streets.append(way(lane(Vector2(c0-out*lerpf(32.,46.,h(town,19)),0),-side*(PI*.5+lerpf(-.2,.2,h(town,20))),lerpf(48.,72.,h(town,21)),lerpf(-.8,.8,h(town,22))),DIRT,LANE))
		1:
			# One long street with lanes to both sides, and a road up from the middle.
			arms.append(way(straight(Vector2(c0,0),Vector2(c0,side*LOT*(7+int(h(town,10)*3.)))),back,1.,false))
			streets.append(way(loop(c0+30.,c0+lerpf(88.,100.,h(town,12)),0.,side*lerpf(44.,52.,h(town,13)),3.,phase),back,1.1))
			for k in 4:
				var s=-side if k<3 else side
				var x=c0+[-78.,-26.,30.,-42.][k]+lerpf(-8.,8.,h(town,24+k))
				streets.append(way(lane(Vector2(x,0),s*(PI*.5+lerpf(-.25,.25,h(town,28+k))),lerpf(44.,84.,h(town,32+k)),lerpf(-.8,.8,h(town,36+k))),DIRT,LANE))
		_:
			# The main street opens to a green, where the market was.
			arms.append(way(straight(Vector2(c0,0),Vector2(c0,-side*LOT*(6+int(h(town,10)*3.)))),main,1.,false))
			streets.append(way(straight(Vector2(-39.,0),Vector2(-39.,side*39.)),main,1.,false))
			streets.append(way(straight(Vector2(39.,0),Vector2(39.,side*39.)),main,1.,false))
			streets.append(way(straight(Vector2(-LOT*(4+int(h(town,12)*3.)),side*39.),Vector2(LOT*(4+int(h(town,13)*3.)),side*39.)),main,1.,false))
			open=PackedVector2Array([Vector2(-39,0),Vector2(39,0),Vector2(39,side*39.),Vector2(-39,side*39.)])
			var x=lerpf(-20.,20.,h(town,14))
			streets.append(way(lane(Vector2(x,side*39.),side*(PI*.5+lerpf(-.3,.3,h(town,15))),lerpf(44.,64.,h(town,16)),lerpf(-.8,.8,h(town,17))),DIRT,LANE))
			for k in 2:
				var s=[-1.,1.][k]
				streets.append(way(lane(Vector2(c0+s*lerpf(36.,56.,h(town,20+k)),0),-side*(PI*.5+lerpf(-.25,.25,h(town,22+k))),lerpf(46.,72.,h(town,24+k)),s*lerpf(.1,.9,h(town,26+k))),DIRT,LANE))
	return {"arms":arms,"streets":streets,"green":open}

static func large_town(town:Dictionary)->Dictionary:
	var arms=[]
	for s in [-1.,1.]:arms.append(way(straight(Vector2.ZERO,Vector2(s*LOT*(11+int(h(town,3+int(s))*2.)),0)),PAVING,1.,false))
	var c0=LOT*[0,0,-3,3][int(h(town,9)*4.)]
	for s in [-1.,1.]:arms.append(way(straight(Vector2(c0,0),Vector2(c0,s*LOT*(9+int(h(town,11+int(s))*3.)))),PAVING,1.,false))
	var streets=[]
	var phase=h(town,8)*TAU
	# The old quarter fills one corner of the crossroads, or none in a planned town.
	var old=Vector2(either(town,6),either(town,7)) if town.layout>0 else Vector2.ZERO
	for s in [-1.,1.]:
		var before=[[-11.,11.],[]]
		for row in [3,6]:
			var y=s*row*LOT
			if row==6 and h(town,40+int(s))<.22:continue
			var x0=-(6+int(h(town,42+row+int(s))*4.)) if row==3 else -(3+int(h(town,42+row+int(s))*4.))
			var x1=(6+int(h(town,52+row+int(s))*4.)) if row==3 else (3+int(h(town,52+row+int(s))*4.))
			if old.y==s:
				if old.x>0.:x1=roundi(c0/LOT)
				else:x0=roundi(c0/LOT)
			if x1-x0<3:continue
			streets.append(way(straight(Vector2(x0*LOT,y),Vector2(x1*LOT,y)),PAVING,1.,false))
			# Streets that join it to the last one, never quite across from each other.
			var columns=[]
			for d in [-1,1]:
				var x=roundi(c0/LOT)+d*(4+int(h(town,60+row*4+d+int(s)*2)*3.))
				while x>=x0 and x<=x1 and x>=before[0][0] and x<=before[0][1]:
					if before[1].any(func(o):return absi(o-x)==1):
						x+=d
						continue
					columns.append(x)
					streets.append(way(straight(Vector2(x*LOT,s*(row-3)*LOT),Vector2(x*LOT,y)),PAVING,1.,false))
					x+=d*(4+int(h(town,90+row*8+x+int(s)*31)*3.))
			before=[[x0,x1],columns]
	if old!=Vector2.ZERO:
		# Two loops one behind the other, and a lane out of the outer one.
		var x0=c0+old.x*LOT*2.6
		var x1=c0+old.x*lerpf(104.,118.,h(town,20))
		var deep=lerpf(46.,54.,h(town,21))
		streets.append(way(loop(x0,x1,0.,old.y*deep,4.,phase),GRAVEL,1.12))
		var from=Vector2(lerpf(x0,x1,.45),old.y*(deep+3.))
		streets.append(way(lane(from,old.y*(PI*.5-old.x*.15),lerpf(40.,60.,h(town,22)),lerpf(-.8,.8,h(town,23))),GRAVEL,LANE))
		streets.append(way(lane(Vector2(c0,old.y*LOT*5.6),PI*.5-old.x*(PI*.5-old.y*.12),lerpf(36.,48.,h(town,24)),old.x*old.y*lerpf(.2,.9,h(town,25))),GRAVEL,LANE))
	return {"arms":arms,"streets":streets}
