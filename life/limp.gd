extends RefCounted
# A body that has lost its footing: thirteen points held together by the length of its bones. It
# goes over a bonnet, slides, rolls against a tree and comes to rest as it happens to lie. Those
# the car hits get one (life/undead.gd); who is still alive gets up from it by the usual way.
#
# Points are measured from "base", a place near by, so that far out in the world they do not
# tremble. It is worked out sixty times a second and drawn between two of them.
const L=preload("res://world/land.gd")
const F=preload("res://life/figure.gd")
enum {HEAD,SHO_L,SHO_R,ELB_L,ELB_R,HAND_L,HAND_R,HIP_L,HIP_R,KNEE_L,KNEE_R,FOOT_L,FOOT_R}
const N:=13
const TICK:=1./60.
# Beside a car, where it goes by centimetres.
const FINE:=1./120.
const REST:=[Vector3(0,1.66,0),Vector3(-.18,1.425,.012),Vector3(.18,1.425,.012),Vector3(-.208,1.15,.02),Vector3(.208,1.15,.02),
	Vector3(-.228,.87,-.01),Vector3(.228,.87,-.01),Vector3(-.09,.92,0),Vector3(.09,.92,0),Vector3(-.096,.5,-.004),Vector3(.096,.5,-.004),
	Vector3(-.1,.085,.02),Vector3(.1,.085,.02)]
# Which joint of the figure each point rides on.
const BONE:=[F.HEAD,F.ARM_L,F.ARM_R,F.FORE_L,F.FORE_R,F.HAND_L,F.HAND_R,F.THIGH_L,F.THIGH_R,F.SHIN_L,F.SHIN_R,F.FOOT_L,F.FOOT_R]
const THICK:=[.1,.1,.1,.05,.05,.045,.045,.12,.12,.06,.06,.075,.075]
# How far the flesh reaches round them, for the metal of a car.
const FLESH:=[.13,.12,.12,.06,.06,.08,.08,.13,.13,.08,.08,.1,.1]
const BETWEEN:=[[SHO_L,SHO_R,.14],[SHO_L,HIP_R,.15],[HIP_L,HIP_R,.14],[HIP_L,KNEE_L,.1],[HIP_R,KNEE_R,.1],[KNEE_L,FOOT_L,.075],[KNEE_R,FOOT_R,.075],
	[SHO_L,ELB_L,.065],[SHO_R,ELB_R,.065],[ELB_L,HAND_L,.06],[ELB_R,HAND_R,.06]]
# How easily each is moved: hands and feet more than the trunk.
const LIGHT:=[.8,.5,.5,1.5,1.5,2.,2.,.4,.4,.9,.9,1.6,1.6]
const STICKS:=[[SHO_L,SHO_R],[HIP_L,HIP_R],[SHO_L,HIP_L],[SHO_R,HIP_R],[SHO_L,HIP_R],[SHO_R,HIP_L],[HEAD,SHO_L],[HEAD,SHO_R],
	[SHO_L,ELB_L],[SHO_R,ELB_R],[ELB_L,HAND_L],[ELB_R,HAND_R],[HIP_L,KNEE_L],[HIP_R,KNEE_R],[KNEE_L,FOOT_L],[KNEE_R,FOOT_R]]
# Never nearer than this: a neck does not fold up, nor a knee shut.
const APART:=[[HEAD,HIP_L,.62],[HEAD,HIP_R,.62],[SHO_L,HAND_L,.24],[SHO_R,HAND_R,.24],[HIP_L,FOOT_L,.46],[HIP_R,FOOT_R,.46],
	[KNEE_L,KNEE_R,.15],[FOOT_L,FOOT_R,.14],[SHO_L,KNEE_L,.42],[SHO_R,KNEE_R,.42],[ELB_L,HIP_L,.2],[ELB_R,HIP_R,.2],[HAND_L,HIP_L,.13],[HAND_R,HIP_R,.13]]
# Metres a second at which it is taken to lie still, and for how long; and when it is made to.
const STILL:=.16
const PAUSE:=.3
const LONGEST:=5.
# It never leaves the ground faster than this.
const UP_MOST:=4.2

var base:=Vector3.ZERO
var p:=PackedVector3Array()
var q:=PackedVector3Array()
# Where they were a tick ago. Not what q says: that is how fast they go on.
var last:=PackedVector3Array()
var long_:=PackedFloat32Array()
var size:=1.
var thin:=1.
var age:=0.
var calm:=0.
var rest_:=false
var over:=0.
# Which of the limbs were looked at last.
var turn:=0
# How long the last tick was.
var beat:=TICK
var fastest:=0.
# Under the car: it does not push it any further.
var under:=false
# Whether its trunk is on the ground, on the car, against something hard: for what one hears.
var lies:=false
var on_car:=false
var knocks:=0.
# How the joints were turned beside what the points say, dying away.
var off:Array[Quaternion]=[]
var solids:=[]
var looked:=9.

# from: rows of the film as it stood, 51 of four numbers. stand: where it was drawn.
func begin(from:PackedFloat32Array,stand:Transform3D,size_:float,thin_:float,v:Vector3):
	base=stand.origin.snapped(Vector3.ONE*.01)
	size=size_
	thin=thin_
	p.resize(N)
	q.resize(N)
	var was:Array[Quaternion]=[]
	for b in F.BONES:
		var m=row(from,b)
		was.append((stand.basis.orthonormalized()*m.basis.orthonormalized()).get_rotation_quaternion())
	for k in N:
		p[k]=stand*(row(from,BONE[k])*REST[k])-base
		q[k]=p[k]-v*TICK
	last=p.duplicate()
	for s in STICKS:long_.append(REST[s[0]].distance_to(REST[s[1]])*size)
	var now=joints(p)
	for b in F.BONES:off.append(was[b]*now[b].inverse())

static func row(from:PackedFloat32Array,b:int)->Transform3D:
	var i=b*12
	return Transform3D(Vector3(from[i],from[i+4],from[i+8]),Vector3(from[i+1],from[i+5],from[i+9]),Vector3(from[i+2],from[i+6],from[i+10]),Vector3(from[i+3],from[i+7],from[i+11]))

# Struck: v for those points it reaches between two heights over its ground, less for the rest.
func push(v:Vector3,low:float,high:float,share:=1.):
	var ground=ground_at(middle())
	for k in N:
		var h=base.y+p[k].y-ground
		var w=1. if h>low and h<high else .28
		q[k]-=v*beat*w*share
	calm=0.
	rest_=false

# The legs go up and ahead of the rest.
func sweep(v:Vector3):
	for k in N:
		q[k]-=v*beat*([.35,.5,.5,.5,.5,.5,.5,1.,1.,1.1,1.1,1.1,1.1][k])

func middle()->Vector2:
	var c=(p[HIP_L]+p[HIP_R]+p[SHO_L]+p[SHO_R])*.25
	return Vector2(base.x+c.x,base.z+c.z)
func hips()->Vector3:return base+(p[HIP_L]+p[HIP_R])*.5
func speed()->float:
	var c=Vector3.ZERO
	for k in [HIP_L,HIP_R,SHO_L,SHO_R]:c+=p[k]-q[k]
	return c.length()*.25/beat
func moving()->Vector2:
	var c=p[HIP_L]-q[HIP_L]+p[SHO_L]-q[SHO_L]
	return Vector2(c.x,c.z).normalized()
# Which way it lies: whether its face is up, and where it would look if it stood up from there.
func on_back()->bool:return ahead(p).y>0.
func facing()->Vector2:
	var way=(p[SHO_L]+p[SHO_R]-p[HIP_L]-p[HIP_R])
	var to=Vector2(way.x,way.z)
	if to.length()<.05:to=Vector2.UP
	return (-to if on_back() else to).normalized()

static func ahead(at:PackedVector3Array)->Vector3:
	return (at[SHO_L]+at[SHO_R]-at[HIP_L]-at[HIP_R]).cross(at[SHO_R]-at[SHO_L]+at[HIP_R]-at[HIP_L]).normalized()

var deck:=Callable()
# The ground is asked for again after half a metre; between, it goes on at its slope.
var known:=Vector2(INF,INF)
var level:=0.
var tilt:=Vector2.ZERO
func ground_at(c:Vector2)->float:
	if deck.is_valid():return deck.call(c)
	if not c.distance_squared_to(known)<.25:
		known=c
		level=L.y(c)
		tilt=L.slope(c)
	return level+tilt.dot(c-known)

# car: {"p","yaw","v","half","high","seams","low"} or empty; near: what stands there, discs.
func step(dt:float,car:Dictionary,near:Callable):
	if rest_:return
	over+=dt
	looked+=dt
	if looked>.15 and near.is_valid():
		looked=0.
		solids=near.call(middle(),2.6+speed()*.2)
	var want=TICK
	if not car.is_empty() and near_to(car):want=FINE
	if want!=beat:
		for k in N:q[k]=p[k]-(p[k]-q[k])*(want/beat)
		beat=want
	while over>=beat-1e-5 and not rest_:
		over=maxf(0.,over-beat)
		tick(car)

# Whether the car may touch it before long.
func near_to(car:Dictionary)->bool:
	var to=(middle()-car.p).rotated(-car.yaw).abs()
	return to.x<car.half.x+1.3 and to.y<car.half.y+1.4+car.v.length()*.03

func tick(car:Dictionary):
	age+=beat
	knocks=0.
	on_car=false
	lies=false
	var before=p.duplicate()
	var fall=Vector3(0.,-9.81*beat*beat,0.)
	for k in N:
		var go=(p[k]-q[k])*(1.-.06*beat)
		# The air holds it back: what lies on the roof of a fast car is blown off behind.
		go*=1.-minf(.2,.0062*go.length())
		go.y=minf(go.y,UP_MOST*beat)
		p[k]+=go+fall
	last=before
	q=before.duplicate()
	var bend=ahead(p)
	# Half the time, half the way: fewer rounds do beside a car.
	var rounds=3 if beat<TICK else 5
	for i in rounds:
		for s in STICKS.size():
			var a=STICKS[s][0]
			var b=STICKS[s][1]
			var d=p[b]-p[a]
			var far=d.length()
			if far<1e-5:continue
			d*=(far-long_[s])/(far*(LIGHT[a]+LIGHT[b]))
			p[a]+=d*LIGHT[a]
			p[b]-=d*LIGHT[b]
		for o in APART:
			if p[o[0]].distance_squared_to(p[o[1]])<o[2]*o[2]*size*size:apart(o[0],o[1],o[2]*size)
		# Knees bend forward only, elbows back.
		for s in 2:
			hinge(HIP_L+s,KNEE_L+s,FOOT_L+s,bend)
			hinge(SHO_L+s,ELB_L+s,HAND_L+s,-bend)
	if not car.is_empty() and (beat<TICK or under):meet_car(car)
	if car.is_empty():under=false
	for o in solids:
		for k in N:
			var to=Vector2(base.x+p[k].x-o.x,base.z+p[k].z-o.y)
			var r=o.z+THICK[k]
			if to.length_squared()>=r*r:continue
			var out=to.normalized() if to.length()>.01 else Vector2.RIGHT
			stop(k,Vector3(out.x,0.,out.y),r-to.length(),Vector3.ZERO,.5)
	# The ground last: nobody sinks into it.
	var c=middle()
	var y=ground_at(c)-base.y
	var up=Vector3(-tilt.x,1.,-tilt.y).normalized()
	for k in N:
		var h=y+tilt.dot(Vector2(base.x+p[k].x,base.z+p[k].z)-c)+THICK[k]*(size if k<11 else 1.)
		if p[k].y>=h:continue
		if k in [HIP_L,HIP_R,SHO_L,SHO_R]:lies=true
		stop(k,up,(h-p[k].y)*up.y,Vector3.ZERO,.78)
	fastest=0.
	for k in N:fastest=maxf(fastest,p[k].distance_to(q[k])/beat)
	calm=calm+beat if fastest<STILL or lies and age>1.2 and speed()<.05 else 0.
	if calm>PAUSE or age>LONGEST:rest_=true

func apart(a:int,b:int,want:float):
	var d=p[b]-p[a]
	var far=d.length()
	if far<1e-5:return
	d*=(far-want)/(far*(LIGHT[a]+LIGHT[b]))
	p[a]+=d*LIGHT[a]
	p[b]-=d*LIGHT[b]

# Two of them in a heap: trunk beside trunk, not one in the other.
func beside(o):
	var here=base+(p[SHO_L]+p[HIP_R])*.5
	var there=o.base+(o.p[SHO_L]+o.p[HIP_R])*.5
	if here.distance_squared_to(there)>1.2:return
	for a in [[SHO_L,SHO_R],[HIP_L,HIP_R]]:
		for b in [[SHO_L,SHO_R],[HIP_L,HIP_R]]:
			var d=base+(p[a[0]]+p[a[1]])*.5-o.base-(o.p[b[0]]+o.p[b[1]])*.5
			var far=d.length()
			if far>=.34 or far<.001:continue
			# A little each time, and half of it is speed: they give way, they do not burst apart.
			d*=minf(.34-far,.03)*.5/far
			for k in a:
				p[k]+=d
				q[k]+=d*.5
			for k in b:
				o.p[k]-=d
				o.q[k]-=d*.5
	calm=0. if not on_car and not lies else calm

func hinge(a:int,m:int,b:int,way:Vector3):
	var d=(p[m]-(p[a]+p[b])*.5).dot(way)
	if d>=0.:return
	p[m]-=way*d*.6
	p[a]+=way*d*.2
	p[b]+=way*d*.2

# Out of something by "deep" along "out"; it goes on with what holds it there, and rubs.
func stop(k:int,out:Vector3,deep:float,with:Vector3,rub:float):
	var v=(p[k]-q[k])/beat-with
	p[k]+=out*deep
	var in_=v.dot(out)
	var along=v-out*in_
	if in_<0.:
		knocks=maxf(knocks,-in_)
		in_*=-.06
	# What presses it on, a share of its weight or of the blow, rubs its way off.
	var slow=rub*(9.81*beat*2.1+maxf(0.,knocks*.12))
	along=along.move_toward(Vector3.ZERO,slow)
	q[k]=p[k]-(with+along+out*in_)*beat

# car: also "frame", how its body stands with all its leaning, "shell", its convex pieces.
func meet_car(car:Dictionary):
	var c=middle()
	var at=c-car.p
	var ahead_=Vector2.UP.rotated(car.yaw)
	var half:Vector2=car.half
	var z=-at.dot(ahead_)
	var inside=absf(at.dot(ahead_.orthogonal()))<half.x+.35 and absf(z)<half.y+.45
	if not inside:under=false
	elif base.y+(p[HIP_L].y+p[HIP_R].y+p[SHO_L].y+p[SHO_R].y)*.25-ground_at(c)<.42:under=true
	var frame:Transform3D=car.frame
	frame.origin-=base
	var back=frame.affine_inverse()
	if under:
		# Between the wheels.
		for k in N:
			var to=back*p[k]
			if absf(to.x)>half.x or absf(to.z)>half.y or to.y<.3 or to.y>1.:continue
			p[k].y=maxf(p[k].y-to.y+.3,ground_at(Vector2(base.x+p[k].x,base.z+p[k].z))-base.y+THICK[k])
			q[k].y=p[k].y
		return
	# A fast one drives away under it: what it hits does not get all of its speed.
	var with=Vector3(car.v.x,0.,car.v.y)*lerpf(1.,.55,smoothstep(9.,17.,car.v.length()))
	var box:AABB=car.box
	var here=PackedVector3Array()
	here.resize(N)
	var any=false
	for k in N:
		here[k]=back*p[k]
		any=any or box.has_point(here[k])
	if not any:return
	for k in N:
		if not box.has_point(here[k]):continue
		var out=out_of(car.shell,here[k],FLESH[k])
		if out==Vector3.ZERO:continue
		here[k]+=out
		out=frame.basis*out
		var deep=out.length()
		on_car=true
		stop(k,out/deep,deep,with,.13)
	# Not only joints: the limbs between them and the trunk as well, every other one each time.
	turn=1-turn
	for i in range(turn,BETWEEN.size(),2):
		var m=BETWEEN[i]
		var at_=(here[m[0]]+here[m[1]])*.5
		if not box.has_point(at_):continue
		var out=out_of(car.shell,at_,m[2])
		if out==Vector3.ZERO:continue
		out=frame.basis*out
		var deep=out.length()
		on_car=true
		here[m[0]]+=back.basis*out
		here[m[1]]+=back.basis*out
		stop(m[0],out/deep,deep,with,.13)
		stop(m[1],out/deep,deep,with,.13)

# The shortest way out of the pieces for a ball of radius r, or nothing. A car is the same left
# and right: the planes are those of one side.
static func out_of(shell:Array,at:Vector3,r:float)->Vector3:
	var now=at
	for k in 2:
		var clear=true
		for piece in shell:
			var here=Vector3(absf(now.x),now.y,now.z)
			var least=INF
			var way:Plane
			for plane:Plane in piece:
				var d=r-plane.distance_to(here)
				if d<=0.:
					least=INF
					break
				if d<least:
					least=d
					way=plane
			if least==INF:continue
			clear=false
			var n=way.normal
			if now.x<0.:n.x=-n.x
			now+=n*(least+.001)
		if clear:break
	return now-at

# From rings of a kind of car (drive/makes.gd): height, half its width, how far to the front and back.
static func shell_of(rings:Array,walls:=[])->Array:
	var out=[]
	for piece in rings:
		var planes:Array[Plane]=[]
		var last_=piece.back()
		planes.append(Plane(Vector3.UP,last_[0]))
		for i in range(1,piece.size()):
			var a=piece[i-1]
			var b=piece[i]
			var up:float=b[0]-a[0]
			for w in [[Vector3.FORWARD,2],[Vector3.BACK,3],[Vector3.RIGHT,1]]:
				var n=(w[0]*up+Vector3.UP*(a[w[1]]-b[w[1]])).normalized()
				planes.append(Plane(n,n.dot(w[0]*a[w[1]]+Vector3.UP*a[0])))
		out.append(planes)
	for w in walls:
		var planes:Array[Plane]=[Plane(Vector3.UP,w[4]),Plane(Vector3.LEFT,-w[0]),Plane(Vector3.RIGHT,w[1]),Plane(Vector3.FORWARD,-w[2]),Plane(Vector3.BACK,w[3])]
		out.append(planes)
	return out

# How high the car is at a place of its own.
static func roof(car:Dictionary,at:Vector3)->float:
	var best=0.
	for piece in car.shell:
		var low=INF
		for plane:Plane in piece:
			var n=plane.normal
			var left=plane.d-n.x*absf(at.x)-n.z*at.z
			if n.y>.001:low=minf(low,left/n.y)
			elif left<0.:low=-INF
		best=maxf(best,low)
	return best

# --- What the figure is drawn from ------------------------------------------------------

static func framed(up:Vector3,right:Vector3)->Basis:
	var y=up.normalized()
	var x=(right-y*right.dot(y)).normalized()
	return Basis(x,y,x.cross(y))
static func swung(from:Basis,rest:Vector3,to:Vector3)->Basis:
	var a=(from*rest).normalized()
	var b=to.normalized()
	if a.dot(b)<-.999:return from
	return Basis(Quaternion(a,b))*from

# The turn of every joint, as the points have it.
func joints(at:PackedVector3Array)->Array[Quaternion]:
	var t:Array[Basis]=[]
	t.resize(F.BONES)
	var up=at[SHO_L]+at[SHO_R]-at[HIP_L]-at[HIP_R]
	t[F.HIP]=framed(up,at[HIP_R]-at[HIP_L])
	t[F.CHEST]=framed(up,at[SHO_R]-at[SHO_L])
	t[F.WAIST]=Basis(t[F.HIP].get_rotation_quaternion().slerp(t[F.CHEST].get_rotation_quaternion(),.5))
	t[F.HEAD]=framed(at[HEAD]-(at[SHO_L]+at[SHO_R])*.5,at[SHO_R]-at[SHO_L])
	t[F.NECK]=Basis(t[F.CHEST].get_rotation_quaternion().slerp(t[F.HEAD].get_rotation_quaternion(),.5))
	for s in 2:
		t[F.ARM_L+s]=swung(t[F.CHEST],REST[ELB_L+s]-REST[SHO_L+s],at[ELB_L+s]-at[SHO_L+s])
		t[F.FORE_L+s]=swung(t[F.ARM_L+s],REST[HAND_L+s]-REST[ELB_L+s],at[HAND_L+s]-at[ELB_L+s])
		t[F.HAND_L+s]=t[F.FORE_L+s]
		t[F.THIGH_L+s]=swung(t[F.HIP],REST[KNEE_L+s]-REST[HIP_L+s],at[KNEE_L+s]-at[HIP_L+s])
		t[F.SHIN_L+s]=swung(t[F.THIGH_L+s],REST[FOOT_L+s]-REST[KNEE_L+s],at[FOOT_L+s]-at[KNEE_L+s])
		# Toes hang down when nothing holds them up.
		t[F.FOOT_L+s]=t[F.SHIN_L+s]*Basis(Vector3.RIGHT,-.45)
	var out:Array[Quaternion]=[]
	for b in t:out.append(b.orthonormalized().get_rotation_quaternion())
	return out

# Where all is now, as rows of the film seen from "stand". late: how long before this moment the
# picture is, which everything else that moves is drawn at too.
func rows(stand:Transform3D,into:PackedFloat32Array,first:int,late:=0.):
	var k=(over-late)/beat if not rest_ else 0.
	var at=PackedVector3Array()
	at.resize(N)
	for i in N:at[i]=p[i]+(p[i]-last[i])*k if k!=0. else p[i]
	var t=joints(at)
	var left=1.-smoothstep(0.,.22,age)
	if left>0. and off.size()==F.BONES:
		for b in F.BONES:t[b]=Quaternion.IDENTITY.slerp(off[b],left)*t[b]
	var where:Array[Vector3]=[]
	where.resize(F.BONES)
	where[F.HIP]=(at[HIP_L]+at[HIP_R])*.5+Basis(t[F.HIP])*(F.JOINT[F.HIP]-(F.JOINT[F.THIGH_L]+F.JOINT[F.THIGH_R])*.5)*size
	for b in F.ORDER:
		var o=F.PARENT[b]
		where[b]=where[o]+Basis(t[o])*(F.JOINT[b]-F.JOINT[o])*size
	var back=stand.affine_inverse()
	var fat=Basis.from_scale(Vector3(thin,1.,thin)*size)
	for b in F.BONES:
		var m=Basis(t[b])*fat
		var full=back*Transform3D(m,base+where[b]-m*F.JOINT[b])
		var i=first+b*12
		for r in 3:
			into[i+r*4]=full.basis.x[r]
			into[i+r*4+1]=full.basis.y[r]
			into[i+r*4+2]=full.basis.z[r]
			into[i+r*4+3]=full.origin[r]

# --- Kept -------------------------------------------------------------------------------

# In centimetres, from where it lies.
func pack()->Array:
	var out=[]
	for k in N:
		var v=p[k]*100.
		out.append_array([roundi(v.x),roundi(v.y),roundi(v.z)])
	return out
func unpack(from:Array,at:Vector3,size_:float,thin_:float):
	base=at
	size=size_
	thin=thin_
	p.resize(N)
	for k in N:p[k]=Vector3(from[k*3],from[k*3+1],from[k*3+2])*.01
	q=p.duplicate()
	last=q
	age=9.
	rest_=true
