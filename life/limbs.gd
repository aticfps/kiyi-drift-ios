extends RefCounted
# How the animals move. Every kind has the same 27 joints (life/pelts.gd says where they lie),
# and every moment of every movement is worked out here once and written into a picture, one
# row for each moment. life/beast.gdshader reads the rows; life/wild.gd says which.
#
# The feet lead: each is put down in the order of the gait, stays where it is while the body
# passes over it, rolls off over the toe and is brought forward again. The leg is bent so
# that it reaches the foot. Heights are metres above the ground, "ahead" is towards the head.
const Hurts=preload("res://life/hurts.gd")
const LOIN:=0
const PELVIS:=1
const CHEST:=2
const NECK:=3
const NAPE:=4
const HEAD:=5
const EAR:=6
const TAIL:=8
# First joint of each leg: left fore, right fore, left hind, right hind. A bird has its wings
# in place of the fore legs, spread out, and the fourth joint is the same wing folded.
const LEG:=[11,15,19,23]
const JOINTS:=27
const FROM:=[-1,0,0,2,3,4,5,5,1,8,9,2,11,12,13,2,15,16,17,1,19,20,21,1,23,24,25]

# The movements: [first row, how many moments, seconds for one round; 0 goes by the steps].
# A round has one row more, which is its first again.
const CLIPS:={"walk":[0,24,0.0],"step":[25,24,0.0],"trot":[50,20,0.0],"run":[71,20,0.0],"lay":[92,16,1.0],"fall":[108,40,2.2],"tumble":[148,40,2.2],"act":[188,30,1.5],"stand":[218,48,9.0],"graze":[267,32,7.0],"alert":[300,24,5.0],"rest":[325,32,8.0],"fall_":[358,40,2.2],"tumble_":[398,40,2.2],"strike":[438,24,.9],
	# Struck: sent to its left, to its right, from ahead, from behind; a fore leg that gives way; at a run.
	"hurt_l":[462,14,.62],"hurt_r":[476,14,.62],"hurt_f":[490,14,.66],"hurt_b":[504,14,.62],"buckle_l":[518,18,.95],"buckle_r":[536,18,.95],"stumble":[554,20,.8],"swerve_l":[574,14,.6],"swerve_r":[588,14,.6]}
const ROWS:=602
const HURTS:=["hurt_l","hurt_r","hurt_f","hurt_b","buckle_l","buckle_r","stumble","swerve_l","swerve_r"]
const ROUND:=["walk","step","trot","run","stand","graze","alert","rest"]

class Pose:
	var pitch:=PackedFloat32Array()
	var yaw:=PackedFloat32Array()
	var roll:=PackedFloat32Array()
	var slide:=PackedVector3Array()
	var size:=PackedFloat32Array()
	var at:=Vector3.ZERO
	var tilt:=0.
	var lean:=0.
	func _init():
		for a in [pitch,yaw,roll]:a.resize(JOINTS)
		slide.resize(JOINTS)
		size.resize(JOINTS)
		size.fill(1.)

static func mixed(a:Pose,b:Pose,w:float)->Pose:
	var q=Pose.new()
	for i in JOINTS:
		q.pitch[i]=lerpf(a.pitch[i],b.pitch[i],w)
		q.yaw[i]=lerpf(a.yaw[i],b.yaw[i],w)
		q.roll[i]=lerpf(a.roll[i],b.roll[i],w)
		q.slide[i]=a.slide[i].lerp(b.slide[i],w)
		q.size[i]=lerpf(a.size[i],b.size[i],w)
	q.at=a.at.lerp(b.at,w)
	q.tilt=lerpf(a.tilt,b.tilt,w)
	q.lean=lerpf(a.lean,b.lean,w)
	return q

static func turned(yaw:float,pitch:float,roll:float)->Basis:
	return Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,pitch)*Basis(Vector3.BACK,roll)

# Where each joint is and how it is turned.
static func place(form:Dictionary,q:Pose,upto:=JOINTS)->Array:
	var j=form.joints
	var out=[]
	out.resize(JOINTS)
	for i in upto:
		var own=turned(q.yaw[i],q.pitch[i],q.roll[i])
		if i==0:
			out[0]=Transform3D(turned(0.,q.tilt,q.lean)*own,j[0]+q.at)
			continue
		var p=FROM[i]
		out[i]=Transform3D(out[p].basis*own,out[p]*(j[i]-j[p]+q.slide[i]))
	return out

# --- Legs --------------------------------------------------------------------------------

# A leg in its own plane: lengths and angles of its three upper bones at rest. An angle is 0
# straight down and grows towards the head.
static func bones(form:Dictionary,leg:int)->Dictionary:
	var j=form.joints
	var a=LEG[leg]
	var long=[]
	var rest=[]
	for i in 3:
		var d=j[a+i+1]-j[a+i]
		long.append(Vector2(d.y,d.z).length())
		rest.append(atan2(-d.z,-d.y))
	return {"long":long,"rest":rest,"foot":form.toes[leg]-j[a+3]}

# How the bones give way when the leg gets shorter: standing on it, and swinging it forward.
const YIELD:=[[[-.75,.5,-.15],[-.3,1.,-1.25]],[[.75,-.85,.6],[.8,-.95,.95]]]

static func span(b:Dictionary,way:Array,fold:float)->Vector2:
	var y=0.
	var z=0.
	for i in 3:
		var a=b.rest[i]+way[i]*fold
		y-=cos(a)*b.long[i]
		z-=sin(a)*b.long[i]
	return Vector2(y,z)

# Puts the toe of a leg at a height and a distance ahead of where it stands at rest; roll_:
# how far the heel is up (below 0). trunk: place() up to the joints of the trunk.
static func tread(form:Dictionary,q:Pose,trunk:Array,leg:int,high:float,ahead:float,roll_:float,free:float):
	var a=LEG[leg]
	var b=form.legs[leg]
	var on=trunk[FROM[a]]
	var toe=form.toes[leg]+Vector3(0,high,-ahead)
	var foot=Basis(Vector3.RIGHT,roll_)*b.foot
	var goal=on.affine_inverse()*(toe-foot)-(form.joints[a]-form.joints[FROM[a]]+q.slide[a])
	var to=Vector2(goal.y,goal.z)
	var far=to.length()
	var way=[]
	for i in 3:way.append(lerpf(YIELD[leg/2][0][i],YIELD[leg/2][1][i],free))
	# The straightest it goes, then as far bent as it takes.
	var lo=0.
	var most=span(b,way,0.).length()
	for i in 14:
		var d=span(b,way,-.07*(i+1)).length()
		if d<=most:break
		most=d
		lo=-.07*(i+1)
	var hi=2.3
	for i in 13:
		var m=(lo+hi)*.5
		if span(b,way,m).length()>far:lo=m
		else:hi=m
	var fold=(lo+hi)*.5
	var is_=span(b,way,fold)
	var by=angle_difference(atan2(-is_.y,-is_.x),atan2(-to.y,-to.x))
	var last=0.
	for i in 3:
		var turn=way[i]*fold+by
		q.pitch[a+i]=turn-last
		last=turn
	q.pitch[a+3]=roll_-last-on.basis.get_euler(EULER_ORDER_YXZ).x
	form.miss=maxf(form.get("miss",0.),far-most)

# Turns the four bones of a leg to these angles against the ground.
static func angles(form:Dictionary,q:Pose,leg:int,to:Array,out:=0.):
	var a=LEG[leg]
	var b=form.legs[leg]
	var last=0.
	for i in 4:
		var rest=b.rest[i] if i<3 else atan2(-b.foot.z,-b.foot.y)
		var turn=to[i]-rest
		q.pitch[a+i]=turn-last
		last=turn
	q.roll[a]=out*(1. if leg%2==0 else -1.)*-1.

# Lets the body down, or lifts it, until its lowest place touches the ground.
static func settle(form:Dictionary,q:Pose):
	var all=place(form,q)
	var low=1e9
	for t in form.touch:low=minf(low,(all[t[0]]*(t[1]-form.joints[t[0]])).y-t[2])
	q.at.y-=low

# --- Gaits -------------------------------------------------------------------------------

# When each foot comes down, as a share of the round: left fore, right fore, left hind, right
# hind. down: the share of it that a foot stays on the ground.
const GAITS:={
	"walk":{"beat":[.22,.72,0.,.5],"down":.62,"lift":[.12,.09],"bob":.010,"high":.12,"pitch":.012,"sway":.022,"nod":.05,"slide":.16},
	"trot":{"beat":[.5,0.,0.,.5],"down":.42,"lift":[.2,.15],"bob":.026,"high":.46,"pitch":0.,"sway":.0,"nod":0.,"slide":.14},
	"run":{"beat":[.47,.58,.09,0.],"down":.23,"lift":[.3,.22],"bob":.045,"high":.9,"pitch":.085,"sway":.0,"nod":.09,"slide":.2}}

static func going(form:Dictionary,name:String,t:float,low:=0.)->Pose:
	var g=GAITS[name].duplicate()
	g.merge(form.gaits.get(name,{}),true)
	var q=Pose.new()
	var hip=form.hip
	var w=TAU*t
	var long=form.stride[["walk","trot","run"].find(name)]
	q.at.y=-hip*g.get("sag",.02)+hip*g.bob*cos((1. if g.has("leap") else 2.)*(w-TAU*g.high))
	q.tilt=g.pitch*cos(w-TAU*.13)
	q.lean=g.sway*sin(w-TAU*.1)
	q.yaw[CHEST]=g.get("wind",.03)*sin(w)
	q.yaw[PELVIS]=-g.get("wind",.03)*sin(w)
	# The back rounds when the feet gather and stretches in the leap.
	var arch=g.get("arch",0.)*cos(w-TAU*g.get("gather",.93))
	q.pitch[PELVIS]=arch
	q.pitch[CHEST]=-arch*.55
	for s in 2:
		var x=sin(w-TAU*(g.beat[s]+g.down*.5)+PI*.5)
	carry(form,q,g.get("neck",0.)+g.nod*cos((1. if name=="run" else 2.)*w-1.2),g.get("head",0.))
	if low>0.:
		q.at.y-=hip*.02*low
		lower(form,q,.10+.02*sin(2.*w))
	for i in 3:
		q.pitch[TAIL+i]=g.get("tail",0.)*[1.,.35,.2][i]+.05*sin(2.*w-i*.9)
		q.yaw[TAIL+i]=form.get("wave",.1)*sin(w-i*.8)
	for s in 2:q.pitch[EAR+s]=g.get("ear",0.)+.06*sin(2.*w)
	var trunk=place(form,q,3)
	for k in 4:
		if form.bird and k<2:continue
		var x=fposmod(t-g.beat[k],1.)
		var down=g.down
		var reach=long*down*.5
		var mid=g.get("ahead",[0.,0.])[k/2]*hip
		if x<down:
			var u=x/down
			var off=smoothstep(.62,1.,u)
			q.slide[LEG[k]].z=-reach*g.slide*(1.-2.*u) if k<2 else 0.
			tread(form,q,trunk,k,0.,mid+reach*(1.-2.*u),-off*g.get("roll",.75),0.)
		else:
			var u=(x-down)/(1.-down)
			# It leaves and comes down as fast as the ground goes by.
			var v=-long*(1.-down)*.8
			var u2=u*u
			var u3=u2*u
			var ahead=(2.*u3-3.*u2+1.)*-reach+(u3-2.*u2+u)*v+(-2.*u3+3.*u2)*reach+(u3-u2)*v
			var up=sin(PI*pow(u,.82))
			q.slide[LEG[k]].z=-reach*g.slide*(-1.+2.*smoothstep(0.,1.,u)) if k<2 else 0.
			var heel=lerpf(-g.get("roll",.75),0.,smoothstep(.55,.95,u))-g.get("curl",.7)*sin(PI*clampf(u*1.5,0.,1.))
			tread(form,q,trunk,k,hip*g.lift[k/2]*up*up,mid+ahead,heel,sin(PI*pow(u,.8)))
	if form.bird:birdlike(form,q,name,t)
	return q

# The neck by so much; the head stays level.
static func carry(form:Dictionary,q:Pose,neck:float,head:float):
	neck+=form.get("hold",0.)
	q.pitch[NECK]=neck*.6
	q.pitch[NAPE]=neck*.4
	q.pitch[HEAD]=head-(neck+q.tilt+q.pitch[CHEST])*.85

# Brings the mouth down to this height, ahead of the feet: first the neck goes down as far as
# it can with the head hanging from it, and where that is not enough the shoulders follow.
static func lower(form:Dictionary,q:Pose,high:float):
	var j=form.joints
	var n=j[HEAD]-j[NECK]
	var m=form.mouth-j[HEAD]
	var most=atan2(n.y,-n.z)+form.get("droop",1.1)
	var hang=atan2(m.y,-m.z)+form.get("hang",1.15)
	var base=[q.pitch[NECK],q.pitch[NAPE],q.pitch[HEAD],q.pitch[CHEST],q.tilt]
	var lo=0.
	var hi=2.
	for i in 13:
		var u=(lo+hi)*.5
		var k=minf(u,1.)
		var bow=maxf(0.,u-1.)
		q.tilt=base[4]-.16*bow
		q.pitch[CHEST]=base[3]-.24*bow
		q.pitch[NECK]=lerpf(base[0],-most*.72,k)
		q.pitch[NAPE]=lerpf(base[1],-most*.28,k)
		q.pitch[HEAD]=lerpf(base[2],most-hang,k)
		q.slide[NAPE]=(j[NAPE]-j[NECK])*.3*bow
		q.slide[HEAD]=(j[HEAD]-j[NAPE])*.3*bow
		var all=place(form,q,6)
		if (all[HEAD]*(form.mouth-j[HEAD])).y>high*form.hip:lo=u
		else:hi=u

# --- Standing, eating, lying -------------------------------------------------------------

static func still(form:Dictionary,q:Pose):
	var trunk=place(form,q,3)
	for k in 4:
		if form.bird and k<2:continue
		tread(form,q,trunk,k,0.,0.,0.,0.)

static func breathe(q:Pose,w:float,k:=.012):
	q.size[CHEST]=1.+k*sin(w)

# A short quick movement now and then: 0 but for a while around `at`.
static func flick(t:float,at:float,wide:=.03)->float:
	var d=absf(fposmod(t-at+.5,1.)-.5)/wide
	return 0. if d>1. else .5+.5*cos(PI*d)

static func standing(form:Dictionary,t:float,up:=0.)->Pose:
	var q=Pose.new()
	var w=TAU*t
	q.at=Vector3(.012*sin(w)*form.hip,-.012*form.hip,.01*sin(w)*form.hip)
	q.lean=.018*sin(w)
	breathe(q,w*3.)
	carry(form,q,(.02 if up<.5 else .24)+.03*sin(w),0.)
	# It looks one way, stays with it, and looks the other.
	var look=smoothstep(.08,.16,t)-smoothstep(.36,.44,t)-(smoothstep(.55,.63,t)-smoothstep(.84,.92,t))*.7
	if up>.5:look=.25*sin(w)
	q.yaw[NECK]=look*.3
	q.yaw[NAPE]=look*.25
	q.yaw[HEAD]=look*.3
	q.pitch[EAR]=.5*flick(t,.3)+.4*flick(t,.71)
	q.pitch[EAR+1]=.5*flick(t,.52)+.35*flick(t,.77)
	for i in 3:
		q.yaw[TAIL+i]=form.get("swish",.5)*(flick(t,.24+.02*i,.08)-flick(t,.31+.02*i,.08)+flick(t,.66+.02*i,.07)-flick(t,.73+.02*i,.07))
	if form.bird:birdlike(form,q,"stand",t)
	still(form,q)
	return q

static func grazing(form:Dictionary,t:float)->Pose:
	var q=Pose.new()
	var w=TAU*t
	q.at=Vector3(.012*sin(w)*form.hip,-.03*form.hip,0.)
	q.pitch[CHEST]=-form.get("bow",.07)
	breathe(q,w*2.)
	# Pulling at the grass, moving on a little to the side.
	var bite=.5+.5*sin(w*6.)
	if form.bird:
		var peck=flick(t,.12,.035)+flick(t,.24,.035)+flick(t,.33,.035)+flick(t,.62,.035)+flick(t,.74,.035)
		lower(form,q,lerpf(.62,.02,minf(1.,peck)))
	else:lower(form,q,.02+.035*bite)
	q.yaw[NECK]=.12*sin(w)+.03*sin(w*5.)
	q.yaw[NAPE]=.1*sin(w+.4)
	q.pitch[EAR]=.4*flick(t,.2)+.4*flick(t,.6)
	q.pitch[EAR+1]=.4*flick(t,.45)+.4*flick(t,.63)
	for i in 3:q.yaw[TAIL+i]=form.get("swish",.5)*(flick(t,.34+.03*i,.1)-flick(t,.44+.03*i,.1)+flick(t,.84+.03*i,.09))
	if form.bird:birdlike(form,q,"graze",t)
	var trunk=place(form,q,3)
	for k in 4:
		if form.bird and k<2:continue
		# One fore leg a little before the other, as a long-legged one has to.
		tread(form,q,trunk,k,0.,[.12,-.06,-.03,.05][k]*form.hip,0.,0.)
	return q

static func down_pose(form:Dictionary,t:float)->Pose:
	var q=Pose.new()
	var w=TAU*t
	breathe(q,w*2.,.016)
	carry(form,q,form.get("doze",-.15)+.03*sin(w),0.)
	var look=.35*(smoothstep(.1,.2,t)-smoothstep(.55,.65,t))
	q.yaw[NECK]=look*.5
	q.yaw[HEAD]=look
	q.pitch[EAR]=.5*flick(t,.3)
	q.pitch[EAR+1]=.5*flick(t,.7)
	q.lean=form.get("loll",.12)
	for i in 3:q.yaw[TAIL+i]=.25+.1*sin(w-i)
	for k in 4:
		if form.bird and k<2:continue
		angles(form,q,k,form.lying[k/2],form.get("splay",[.12,.3])[k/2])
	if form.bird:birdlike(form,q,"rest",t)
	settle(form,q)
	return q

static func laying(form:Dictionary,t:float)->Pose:
	var a=standing(form,0.)
	var b=down_pose(form,0.)
	var fore=smoothstep(0.,.62,t)
	var hind=smoothstep(.32,1.,t)
	var q=mixed(a,b,smoothstep(0.,1.,t))
	for k in 4:
		for i in 4:
			var n=LEG[k]+i
			var w=fore if k<2 else hind
			q.pitch[n]=lerpf(a.pitch[n],b.pitch[n],w)
			q.roll[n]=lerpf(a.roll[n],b.roll[n],w)
	# The fore end goes down first.
	q.tilt+=-.3*(fore-hind)
	settle(form,q)
	return q

static func step(at:float,x:float)->float:return 1. if x>=at else 0.

# What belongs to a bird: folded wings on the ground, spread ones in the air, the head that
# stays behind and catches up with every step.
static func birdlike(form:Dictionary,q:Pose,name:String,t:float):
	var fly=name=="run"
	for s in 2:
		var a=LEG[s]
		q.size[a]=1. if fly else .001
		q.size[a+3]=.001/q.size[a] if fly else 1000.
	if name in ["walk","trot"]:
		var x=fposmod(t*2.,1.)
		var hold=1.-2.*x/.7 if x<.7 else -1.+2.*smoothstep(.7,1.,x)
		var k=.3 if name=="walk" else .14
		q.pitch[NECK]=-k*hold
		q.pitch[NAPE]=k*hold*.4
		q.pitch[HEAD]=k*hold*.6
	if not fly:return
	var w=TAU*t
	q.tilt=form.get("soar",.06)
	q.at.y=form.hip*.12*cos(w+.6)
	carry(form,q,form.get("stretch",-.7),.0)
	for s in 2:
		var a=LEG[s]
		var d=1. if s==0 else -1.
		# Down with a broad wing, up with a bent one.
		var beat=cos(w)
		var up=maxf(0.,-sin(w))
		q.roll[a]=-d*(beat*.85+.12)
		q.roll[a+1]=-d*(cos(w-.7)*.35-.75*maxf(0.,sin(w)))
		q.roll[a+2]=-d*(cos(w-1.3)*.4-.35*maxf(0.,sin(w)))
		q.pitch[a]=.25*sin(w)
	# The legs lie back under the tail.
	for k in [2,3]:angles(form,q,k,[-.5,-1.2,-1.45,-1.6])

# --- The picture -------------------------------------------------------------------------

# A movement of its own for each kind: life/pelts.gd names it.
# With what each strikes: teeth, tusks or horns. A bear rears for it, that is its "act".
const STRIKES:={"wolf":"bite","fox":"bite","dog":"bite","cat":"bite","boar":"toss","sheep":"toss","goat":"toss","cow":"toss","deer":"toss"}
static func acting(form:Dictionary,t:float,what:String)->Pose:
	var q=standing(form,0.)
	var k=sin(PI*clampf(t,0.,1.))
	var hold=smoothstep(0.,.25,t)*(1.-smoothstep(.75,1.,t))
	match what:
		"howl":
			carry(form,q,.55*hold,1.05*hold+.04*hold*sin(t*40.))
			q.pitch[EAR]=-.5*hold
			q.pitch[EAR+1]=-.5*hold
			q.tilt=.05*hold
			still(form,q)
		"rear":
			# Up on its hind legs, a blow with the paw, and down.
			q.tilt=1.12*hold
			q.at=Vector3(0,.30*form.hip*hold,.30*form.hip*hold)
			q.pitch[PELVIS]=-.1*hold
			var hit=smoothstep(.36,.46,t)*(1.-smoothstep(.5,.66,t))
			carry(form,q,-.55*hold,.1*hold)
			var trunk=place(form,q,3)
			for j in [2,3]:tread(form,q,trunk,j,0.,.0,0.,0.)
			var side=-1.
			angles(form,q,0,[-.1+.2*hold,.5*hold+.2,.2*hold+.2,1.2],.1*hold)
			angles(form,q,1,[lerpf(-.1,1.7,hit)*hold,lerpf(.7,1.9,hit)*hold,lerpf(.4,1.7,hit)*hold,lerpf(.9,1.2,hit)],.2*hold)
			q.yaw[CHEST]=.35*hit
			settle(form,q)
		"toss":
			# Head down and up again with the weight behind it.
			var up=smoothstep(.45,.6,t)*(1.-smoothstep(.7,1.,t))
			var low=smoothstep(.1,.4,t)*(1.-smoothstep(.45,.6,t))
			carry(form,q,-.55*low+.5*up,-.25*low+.45*up)
			q.at.z=-.12*form.hip*up
			q.tilt=-.07*low+.08*up
			still(form,q)
		"bite":
			var out=smoothstep(.3,.45,t)*(1.-smoothstep(.55,.85,t))
			var back=smoothstep(0.,.25,t)*(1.-smoothstep(.3,.45,t))
			q.at.z=(.08*back-.2*out)*form.hip
			q.at.y=-.1*back*form.hip
			carry(form,q,.15*back-.2*out,.2*out)
			q.yaw[HEAD]=.25*out*sin(t*50.)
			still(form,q)
		"sit":
			var s=smoothstep(0.,.3,t)
			q.tilt=.52*s
			carry(form,q,.05*s,-.1*s)
			for j in [2,3]:angles(form,q,j,[1.15,-1.05,1.05,1.4].map(func(a):return a),.1)
			var stand=standing(form,0.)
			for j in [2,3]:
				for i in 4:q.pitch[LEG[j]+i]=lerpf(stand.pitch[LEG[j]+i],q.pitch[LEG[j]+i]-(.52 if i==0 else 0.),s)
			settle(form,q)
			var trunk=place(form,q,3)
			for j in [0,1]:tread(form,q,trunk,j,0.,-.12*form.hip*s,0.,0.)
	return q

# How it takes a blow. The feet stay where they are and the trunk is thrown about over them.
static func struck(form:Dictionary,name:String,t:float)->Pose:
	var secs=CLIPS[name][2]
	var x=t*secs
	var end=1.-smoothstep(.7,1.,t)
	var a=Hurts.ring(x,12.,6.)*end
	var b=Hurts.ring(x-.03,9.,5.)*end
	var c=Hurts.ring(x-.07,8.,4.5)*end
	var s=1. if name.ends_with("_l") else -1.
	var hip=form.hip
	var what=name.trim_suffix("_l").trim_suffix("_r") if name!="hurt_f" and name!="hurt_b" else name
	if what in ["stumble","swerve"]:
		var q=going(form,"run",fposmod(t*(2. if what=="stumble" else 1.5),1.))
		if what=="stumble":
			# The fore end drops, the nose nearly in the ground, then it catches itself.
			var off=smoothstep(.02,.28,t)*(1.-smoothstep(.42,.9,t))
			q.tilt-=.30*off
			q.at.y-=.13*hip*off
			q.lean+=.12*sin(t*9.)*off
			q.pitch[NECK]+=-.28*off+.35*sin(PI*clampf((t-.4)/.5,0.,1.))
			q.pitch[HEAD]+=.3*off
		else:
			q.lean+=.22*s*b
			q.at.x-=.08*hip*s*b
			q.yaw[CHEST]+=.2*s*b
			q.yaw[NECK]-=.45*s*a
			q.yaw[HEAD]-=.3*s*a
			q.pitch[NECK]+=.25*absf(a)
		for i in 2:q.pitch[EAR+i]=-.5*end
		rise_out(form,q)
		return q
	var q=standing(form,0.)
	match what:
		"hurt":
			# It bends round the place that hurts and looks there.
			q.at.x-=.11*hip*s*b
			q.at.y-=.08*hip*absf(b)
			q.lean+=.15*s*b
			q.yaw[PELVIS]+=.16*s*c
			q.yaw[CHEST]-=.16*s*b
			carry(form,q,.02+.3*absf(a),.15*a)
			q.yaw[NECK]-=.55*s*a
			q.yaw[NAPE]-=.3*s*a
			q.yaw[HEAD]-=.35*s*b
			for i in 3:q.yaw[TAIL+i]+=.5*s*Hurts.ring(x-.05*i,9.,4.)*end
		"hurt_f":
			# Head flung up, back on its haunches.
			carry(form,q,.02+.62*a,.55*b)
			q.at.z+=.13*hip*b
			q.at.y-=.08*hip*maxf(0.,b)
			q.tilt+=.12*b
			q.yaw[HEAD]+=.25*sin(t*22.)*end*smoothstep(0.,.2,t)
			for i in 3:q.pitch[TAIL+i]-=.2*b
		"hurt_b":
			# The rump goes down and forward from it, the tail between the legs.
			q.tilt+=.13*b
			q.at.y-=.13*hip*maxf(0.,b)
			q.at.z-=.13*hip*b
			carry(form,q,.02+.35*a-.2*maxf(0.,c),.3*a)
			for i in 3:q.pitch[TAIL+i]-=.42*over(t)
		"buckle":
			var sink=smoothstep(.02,.26,t)*(1.-smoothstep(.5,.95,t))
			q.tilt-=.20*sink
			q.at.y-=.15*hip*sink
			q.lean+=.16*s*sink
			q.at.z-=.05*hip*sink
			carry(form,q,.02-.18*sink+.4*a+.35*smoothstep(.45,.6,t)*(1.-smoothstep(.7,1.,t)),.1*sink)
			q.yaw[NECK]-=.2*s*sink
	for i in 2:q.pitch[EAR+i]-=.55*over(t)
	if form.bird:birdlike(form,q,"stand",0.)
	still(form,q)
	if what=="buckle" and not form.bird:
		# That leg folds under it instead of bearing it.
		var sink=smoothstep(.02,.26,t)*(1.-smoothstep(.5,.95,t))
		var k=0 if s>0. else 1
		var low=Pose.new()
		angles(form,low,k,form.lying[0],0.)
		for i in 4:q.pitch[LEG[k]+i]=lerpf(q.pitch[LEG[k]+i],low.pitch[LEG[k]+i],.75*sink)
		rise_out(form,q)
	return q

static func over(t:float)->float:return smoothstep(0.,.15,t)*(1.-smoothstep(.6,1.,t))

# Nothing of it in the ground.
static func rise_out(form:Dictionary,q:Pose):
	var all=place(form,q)
	var low=0.
	for t in form.touch:low=minf(low,(all[t[0]]*(t[1]-form.joints[t[0]])).y-t[2])
	q.at.y-=low

static func moment(form:Dictionary,name:String,t:float)->Pose:
	if name in HURTS:return struck(form,name,t)
	match name:
		"walk","trot","run":return going(form,name,t)
		"step":return going(form,"walk",t,1.)
		"stand":return standing(form,t)
		"alert":return standing(form,t,1.)
		"graze":return grazing(form,t)
		"rest":return down_pose(form,t)
		"lay":return laying(form,t)
		"strike":return acting(form,t,STRIKES.get(form.name.left(-1),""))
	return acting(form,t,form.get("act",""))

static func ready_(form:Dictionary):
	form.legs=[]
	for k in 4:form.legs.append(bones(form,k))
	form.miss=0.

# Every movement of one kind in one picture. deaths: how it lay down when it was let drop.
# Too slow for the phone: it is done beforehand (deney/v3_hayvan/yaz.gd) and kept in BAKED.
static func film(form:Dictionary,deaths:Dictionary)->Image:
	ready_(form)
	var data=PackedFloat32Array()
	data.resize(ROWS*JOINTS*12)
	form.gone={}
	for name in CLIPS:
		var c=CLIPS[name]
		if name.trim_suffix("_") in ["fall","tumble"]:
			dying(form,name,data,deaths[form.name+name.trim_suffix("_")])
			continue
		for n in c[1]+(1 if name in ROUND else 0):
			var q=still_of(form,name,n)
			write(form,q,place(form,q),data,c[0]+n)
	var out=Image.create_from_data(JOINTS*3,ROWS,false,Image.FORMAT_RGBAF,data.to_byte_array())
	# Half as big, and every phone can blend between two rows of it.
	out.convert(Image.FORMAT_RGBAH)
	return out

static func still_of(form:Dictionary,name:String,n:int)->Pose:
	var c=CLIPS[name]
	return moment(form,name,fposmod(n/float(c[1]),1.) if name in ROUND else n/float(c[1]-1))

# The films as they lie ready: for each kind and sex the picture and where it comes to lie.
const BAKED:="res://life/gaits.res"
static func ready_made()->Resource:return ResourceLoader.load(BAKED,"",ResourceLoader.CACHE_MODE_IGNORE)
static func key(kind:int,male:bool)->String:return "k%d%s"%[kind,"m" if male else "f"]
static func picture(from:Resource,key_:String)->Image:
	return Image.create_from_data(JOINTS*3,ROWS,false,Image.FORMAT_RGBAH,from.get_meta(key_)[0])

# How each kind lay down when Godot's physics let it drop (deney/v3_hayvan): one frame every
# thirtieth of a second, for an animal whose hip is a metre high.
# The row before the last is where it lies for good: over the place that wild.gd keeps for it.
# form.gone: how far from where it was struck, metres to its right and behind it.
static func dying(form:Dictionary,name:String,data:PackedFloat32Array,all:Array):
	# With the underscore it goes down to the other side.
	var over=name.ends_with("_")
	var c=CLIPS[name]
	var j=form.joints
	var end=all[mini(roundi(c[2]*30.),all.size()-1)][0].origin*form.hip-j[0]
	form.gone[name]=Vector2(-end.x if over else end.x,end.z)
	var q=standing(form,0.)
	for n in c[1]:
		var x=n/float(c[1]-1)*c[2]*30.
		var a=all[mini(floori(x),all.size()-1)]
		var b=all[mini(floori(x)+1,all.size()-1)]
		var to=[]
		to.resize(JOINTS)
		for i in JOINTS:
			if a.has(i):
				var m=a[i].interpolate_with(b[i],x-floorf(x))
				to[i]=Transform3D(m.basis.orthonormalized(),m.origin*form.hip-Vector3(end.x,0,end.z))
			else:
				var p=FROM[i]
				to[i]=Transform3D(to[p].basis,to[p]*(j[i]-j[p]))
		if over:
			var was=to.duplicate()
			var flip=Basis.from_scale(Vector3(-1,1,1))
			for i in JOINTS:
				var other=i
				if i==6 or i==7:other=13-i
				elif i>=11:other=i+4 if (i-11)/4%2==0 else i-4
				to[i]=Transform3D(flip*was[other].basis*flip,was[other].origin*Vector3(-1,1,1))
		write(form,q,to,data,c[0]+n)

# A tail lies on the ground, not in it.
static func trail(form:Dictionary,all:Array):
	var j=form.joints
	for i in [TAIL,TAIL+1,TAIL+2]:
		var bone=j[i+1]-j[i] if i<TAIL+2 else (j[i]-j[i-1])*1.3
		var way=all[i].basis*bone
		var low=.02+.03*form.hip-all[i].origin.y
		if way.y>=low:continue
		var level=Vector3(way.x,0,way.z)
		if level.length()<.001:level=Vector3(0,0,1)
		var long=way.length()
		var high=clampf(low/long,-1.,.7)
		var goal=level.normalized()*sqrt(1.-high*high)+Vector3(0,high,0)
		var turn=Basis(Quaternion(way.normalized(),goal))
		var at=all[i].origin
		for k in range(i,TAIL+3):all[k]=Transform3D(turn*all[k].basis,at+turn*(all[k].origin-at))

static func write(form:Dictionary,q:Pose,all:Array,data:PackedFloat32Array,row:int):
	var o=row*JOINTS*12
	if not form.bird:trail(form,all)
	for i in JOINTS:
		var at:Transform3D=all[i]
		var b=at.basis
		var size=q.size[i]
		var p=FROM[i]
		# A wing is out or folded with all that hangs on it.
		if p>=11 and i<19 and form.bird:size*=q.size[LEG[0] if i<15 else LEG[1]]
		b=b.scaled_local(Vector3.ONE*size)
		var move=at.origin-b*form.joints[i]
		for r in 3:
			data[o]=b.x[r]
			data[o+1]=b.y[r]
			data[o+2]=b.z[r]
			data[o+3]=move[r]
			o+=4
