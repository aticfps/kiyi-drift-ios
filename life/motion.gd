extends RefCounted
# How a person moves: fills the joint angles of life/figure.gd from what the body is doing.
# Walking and running are worked out from the feet: a foot that carries him stays where it was
# put down, and hip and knee follow from that. So nobody slides, at whatever speed.
const F=preload("res://life/figure.gd")
const Scramble=preload("res://drive/scramble.gd")

# What the body is doing, set by whoever moves it.
var speed:=0.
# Strides since the start; whole numbers are a left heel on the ground.
var stride:=0.
# "", "kneel", "sit", "lie", "fall": what the legs do instead of standing.
var stance:=""
# 0..1 each: out of breath, weary, hugging itself, shivering, wading through deep snow.
var winded:=0.
var weary:=0.
var cold:=0.
var shiver:=0.
var wade:=0.
# Something held out in the right hand: a lamp or a torch.
var holding:=0.
# Warming the hands at a fire while sitting.
var warming:=0.
# A bad leg: -1 the left one, 1 the right one; and a bad arm.
var limp:=0.
var sling:=0.
# A load on the right shoulder.
var load:=0.
# "eat", "drink", "cough", "sick", "work", "chop", "hew", "drill", "knap", and with a tool
# "saw", "dig", "mow", "rake", "tap", "turn", "buzz": a gesture and
# the seconds it has left.
var gesture:=""
var left:=0.
# Taking aim, with "bow" or "spear", and how far it is drawn; a fishing rod held out.
var aim:=0.
var arm:=""
var pull:=0.
var fishing:=0.
# How hard a fish pulls.
var tug:=0.
# Keeping low, on bent knees.
var low:=0.
var clock:=0.
# Where in one stroke of the axe or the stone, 0..1; it lands at HIT.
var stroke:=0.
# Held by the dead: he strains against it.
var tug_of:=0.
# Metres of one stride if it is not the usual one, and how little the feet leave the ground.
var long:=0.
var shuffle:=0.
# Metres up a ladder; below zero he is on none.
var rung:=-1.
# His own way of moving: how far the arms swing, how much he rolls, how bent he goes.
var arms:=1.
var roll:=1.
var stoop_of:=0.
# Gathering speed and braking, turning, a blow just taken: worked out in tick().
var push:=0.
var bank:=0.
var spin:=0.
var shock:=0.
var shock_side:=1.
var was_speed:=0.
var was_yaw:=NAN
var shuffled:=0.
# What he is getting over (drive/scramble.gd).
var over:={}
const HIT:=.62

var figure
# How far each stance and gesture has taken over.
var weight={"ladder":0.,"go":0.,"turn":0.,"kneel":0.,"sit":0.,"lie":0.,"fall":0.,"winded":0.,"hold":0.,"hug":0.,"act":0.,"warm":0.,"load":0.,"swim":0.,"aim":0.,"fish":0.,"low":0.}
var last_gesture:=""
const BOTH:=["chop","hew","dig","mow","rake","buzz"]

func _init(to):
	figure=to

# Metres covered by one stride (two steps) at this speed.
static func stride_length(v:float)->float:
	return lerpf(.55+.62*v,1.05+.44*v,smoothstep(2.6,3.4,v))

# His own gait, always the same for the same number; the old go bent and short.
func manner(of:int,old:=false,woman:=false):
	var k=func(n:int)->float:return float(hash(of*31+n)&1023)/1023.
	arms=lerpf(.7,1.25,k.call(1))*(.75 if old else 1.)
	roll=lerpf(.6,1.7,k.call(2))*(1.25 if woman else 1.)
	stoop_of=(lerpf(.6,1.,k.call(3)) if old else maxf(0.,k.call(3)-.7))
	shuffle=lerpf(.35,.65,k.call(4)) if old else 0.

# Struck from a place, 0..1 how hard.
func struck(from:Vector2,hard:=1.):
	if figure.node==null or not figure.node.is_inside_tree():return
	var at=figure.node.global_position
	var x=figure.node.global_transform.basis.x
	flinch((from-Vector2(at.x,at.z)).dot(Vector2(x.x,x.z)),hard)

func flinch(side:float,hard:=1.):
	shock=maxf(shock,hard)
	shock_side=-1. if side<0. else 1.

func act(what:String,seconds:float):
	gesture=what
	left=seconds

# Straight to the new stance, without the movement between.
func snap():
	for k in weight:weight[k]=target(k)
	was_yaw=NAN
	was_speed=speed
	push=0.
	bank=0.
	spin=0.

func target(k:String)->float:
	match k:
		"go":return 1. if speed>.05 and rung<0. else 0.
		"ladder":return 1. if rung>=0. else 0.
		"turn":return smoothstep(.7,1.6,absf(spin)) if speed<=.05 and stance=="" else 0.
		"kneel","sit","lie","fall","swim":return 1. if stance==k else 0.
		"winded":return winded if stance=="" and speed<.1 else 0.
		"hold":return holding if stance in ["","kneel","sit"] else 0.
		"hug":return cold if stance in ["","sit"] else 0.
		"act":return 1. if left>0. else 0.
		"load":return load if stance=="" else 0.
		"aim":return aim if stance=="" else 0.
		"low":return low if stance=="" else 0.
		"fish":return fishing if stance=="" else 0.
		"warm":return warming if stance=="sit" else 0.
	return 0.

func tick(dt:float):
	clock+=dt
	left=maxf(0.,left-dt)
	if gesture!="":last_gesture=gesture
	if left<=0.:gesture=""
	sway(dt)
	for k in weight:
		weight[k]=lerpf(weight[k],target(k),1.-exp(-dt*(9. if k in ["act","aim","turn"] else (14. if k=="go" else (3.2 if k in ["lie","sit"] else 6.)))))
	var q=F.stand()
	var floor_lift=-1.
	if weight.go<.995:idle(q)
	if weight.go>.005:
		var s=F.stand()
		walk(s)
		if weight.go<.995:blend(q,s,weight.go)
		else:q=s
		# Between two running steps neither foot is down.
		var run=smoothstep(2.7,3.7,speed)
		if run>.0 and weight.go>.9 and weight.low<.1:floor_lift=lerpf(-1.,high(fposmod(stride,1.),run)-HIP_AT,smoothstep(.0,.35,run))
	lean(q)
	bear(q)
	if weight.low>.002:stoop(q,weight.low)
	for k in ["kneel","sit","lie","fall","swim"]:
		if weight[k]>.002:blend(q,call(k),weight[k])
	if weight.ladder>.002:blend(q,ladder(),weight.ladder)
	hands(q)
	# Long handles are held with both hands while they swing.
	figure.both=weight.act if over.is_empty() and stance!="fall" and last_gesture in BOTH else 0.
	if not over.is_empty():
		cross(q)
		return
	figure.settle(q,floor_lift)

static func blend(q:PackedFloat32Array,to:PackedFloat32Array,w:float):
	for i in F.COUNT:q[i]=lerpf(q[i],to[i],w)

# --- The legs of a walk ------------------------------------------------------------------

# Thigh and shank, the hip and the ankle above the ground, heel and toes before the ankle.
const THIGH:=.42
const SHANK:=.415
const HIP_AT:=.92
const ANKLE_AT:=.085
const HEEL:=-.05
const TOE:=.15

# How much of a stride a foot is down.
static func duty(v:float,run:float)->float:
	return lerpf(lerpf(.68,.6,smoothstep(.4,1.9,v)),lerpf(.42,.34,smoothstep(3.4,5.3,v)),run)

# Where the ankle is at x of its stride, the foot coming down at 0: [before the hip, above the
# ground, toes up]. size: metres of the stride.
func foot(x:float,size:float,run:float,d:float)->Vector3:
	var mid=lerpf(.02,.0,run)
	var lead=size*d*.5+mid
	# From heel to toe: down in front, flat, and off over the toes.
	var strike=lerpf(.3,.12,run)*(1.-shuffle)*smoothstep(.3,1.2,size)
	var off=lerpf(.72,.95,run)*(1.-.55*shuffle)*smoothstep(.15,1.,size)
	if x<d:
		var y=x/d
		return roll_over(lead-size*x,strike*(1.-smoothstep(0.,.2,y))-off*pow(smoothstep(.48,1.,y),1.5))
	var u=(x-d)/(1.-d)
	var a=roll_over(lead-size*d,-off)
	var b=roll_over(lead,strike)
	# It leaves and meets the ground with the speed of the ground.
	var m=-size*(1.-d)
	var u2=u*u
	var u3=u2*u
	var f=(2.*u3-3.*u2+1.)*a.x+(u3-2.*u2+u)*m*1.6+(3.*u2-2.*u3)*b.x+(u3-u2)*m
	var lift=lerpf(.055*(1.-.7*shuffle)+.05*smoothstep(.8,1.8,size),.25,run)+.28*wade
	var up=sin(PI*pow(u,lerpf(.85,.72,run)))
	return Vector3(f,lerpf(a.y,b.y,smoothstep(0.,1.,u))+lift*up*up,lerpf(-off,strike,smoothstep(.0,.75,u))-.25*run*up)

# The ankle over a foot that is tipped by tilt (toes up) and touches at its heel or its toes.
static func roll_over(at:float,tilt:float)->Vector3:
	var on=HEEL if tilt>0. else TOE
	var c=cos(tilt)
	var s=sin(tilt)
	return Vector3(at+on-(on*c+ANKLE_AT*s),ANKLE_AT*c-on*s,tilt)

# The hip above the ground: as high as the leg that carries him lets it be, so it rises over
# the foot and sinks between two steps; running it gives way on the foot and flies between.
func high(x:float,run:float)->float:
	var size=long if long>0. else stride_length(speed)
	var d=duty(speed,run)
	var top=HIP_AT-.012-.03*shuffle
	var reach_=(THIGH+SHANK)*.992
	var most=top
	for side in 2:
		var y=fposmod(x+side*.5,1.)
		if y>=d:continue
		var a=foot(y,size,run,d)
		var h=sqrt(maxf(.09,reach_*reach_-a.x*a.x))+a.y
		# A soft corner where one leg takes over from the other.
		most=-log(exp(-most*40.)+exp(-h*40.))/40.
	var spring=HIP_AT-.105-.016*cos(TAU*2.*(x-d*.5))
	return lerpf(most,minf(spring,most+.02),run)-.2*weight.low

func walk(q):
	var run=smoothstep(2.7,3.7,speed)
	var size=lerpf(clampf(speed/1.95,.42,1.12),clampf(speed/4.6,.8,1.1),run)
	var step=long if long>0. else stride_length(speed)
	var d=duty(speed,run)
	q[F.PITCH]=-lerpf(.03,.1,run)-.12*wade
	var hip=high(fposmod(stride,1.),run)
	for side in 2:
		var bad=limp*(-1. if side==0 else 1.)>.1
		var x=fposmod(stride+side*.5,1.)
		var a=foot(x,step,run,d)
		# A bad leg is swung round stiff.
		if bad and x>=d:a.y-=.04*absf(limp)
		# Hip and knee so that the ankle comes there.
		var down=hip-a.y
		var far=clampf(sqrt(a.x*a.x+down*down),.3,THIGH+SHANK-.0008)
		var knee=PI-acos(clampf((THIGH*THIGH+SHANK*SHANK-far*far)/(2.*THIGH*SHANK),-1.,1.))
		var up=atan2(a.x,down)+acos(clampf((THIGH*THIGH+far*far-SHANK*SHANK)/(2.*THIGH*far),-1.,1.))
		var k=F.STEP_L+side*4
		q[k]=up-q[F.PITCH]
		q[k+2]=knee
		q[k+3]=clampf(a.z+knee-up,-1.1,.8)
		q[k+1]=.015
	var beat=cos(TAU*stride)
	var arm=lerpf(deg_to_rad(21.)*size,deg_to_rad(42.),run)*arms
	q[F.SWING_L]=-arm*beat+lerpf(-.03,.1,run)
	q[F.SWING_R]=arm*beat+lerpf(-.03,.1,run)
	q[F.ELBOW_L]=lerpf(.3-.14*beat,1.55-.2*beat,run)
	q[F.ELBOW_R]=lerpf(.3+.14*beat,1.55+.2*beat,run)
	q[F.IN_L]=lerpf(.12,.42,run)
	q[F.IN_R]=lerpf(.12,.42,run)
	q[F.OUT_L]=lerpf(.08,.16,run)
	q[F.OUT_R]=lerpf(.08,.16,run)
	q[F.YAW]=-lerpf(.06,.1,run)*beat*size
	q[F.TWIST]=lerpf(.15,.28,run)*beat*size*arms
	q[F.LOOK]=-lerpf(.08,.17,run)*beat*size
	q[F.ROLL]=.03*sin(TAU*stride)*size*roll
	q[F.LEAN]=-.035*sin(TAU*stride)*size*roll
	q[F.BEND]=-lerpf(.03,.13,run)
	q[F.NOD]=lerpf(.04,.16,run)
	if limp!=0.:
		# The trunk falls over the bad leg while it stands on it.
		var x=fposmod(stride+(0. if limp<0. else .5),1.)
		var on=1.-smoothstep(.25,.5,x)
		q[F.LEAN]+=-.2*limp*on
		q[F.BEND]-=.14*absf(limp)*on
		q[F.NOD]-=.05*absf(limp)

# How speed and direction change, seen from the body itself.
func sway(dt:float):
	shock=maxf(0.,shock-dt/.42)
	if dt<=0.:return
	var k=1.-exp(-dt*7.)
	push=lerpf(push,clampf((speed-was_speed)/dt/9.,-1.,1.),k)
	was_speed=speed
	var yaw=0.
	if figure.node!=null and figure.node.is_inside_tree():yaw=figure.node.global_rotation.y
	if is_nan(was_yaw):was_yaw=yaw
	var turned=wrapf(yaw-was_yaw,-PI,PI)
	was_yaw=yaw
	# Being set down facing elsewhere is no turning.
	if absf(turned)>.8:turned=0.
	spin=lerpf(spin,clampf(turned/dt,-9.,9.),k)
	bank=lerpf(bank,clampf(spin*speed*.022,-.2,.2),k)
	shuffled+=absf(turned)/1.1

# Into the wind when he gathers speed, back when he brakes, inward in a bend; and what a blow
# does to him.
func lean(q):
	var on=weight.go
	q[F.BEND]-=.16*maxf(0.,push)*on+.05*minf(0.,push)*on
	q[F.PITCH]-=.05*push*on
	q[F.LEAN]+=bank*on
	q[F.LOOK]+=clampf(spin*.09,-.35,.35)
	q[F.BEND]-=.2*stoop_of
	q[F.NOD]+=.1*stoop_of
	if weight.turn>.01:
		# Small steps on the spot, one for so much of a turn.
		for side in 2:
			var up=maxf(0.,sin(TAU*(shuffled+side*.5)*.5))*weight.turn
			var k=F.STEP_L+side*4
			q[k]+=.3*up
			q[k+2]+=.55*up
			q[k+3]+=.22*up
	if shock>.01:
		var w=sin(PI*pow(1.-shock,.55))*(.4+.6*shock)
		q[F.BEND]-=.24*w
		q[F.TWIST]-=.42*w*shock_side
		q[F.LEAN]-=.14*w*shock_side
		q[F.NOD]-=.22*w
		q[F.LOOK]-=.3*w*shock_side
		q[F.SHRUG]+=.02*w
		for side in 2:
			var a=F.SWING_L+side*4
			q[a]+=.45*w
			q[a+1]+=.22*w
			q[a+3]+=.7*w
			q[F.KNEE_L+side*4]+=.16*w
			q[F.STEP_L+side*4]+=.08*w

func idle(q):
	var breath=sin(clock*1.55)
	q[F.BEND]=-.02+.012*breath
	q[F.SHRUG]=.004*breath
	var shift=sin(clock*.31)+.4*sin(clock*.83+1.)
	q[F.ROLL]=.022*shift
	q[F.LEAN]=-.03*shift
	q[F.STEP_L]=.04
	q[F.STEP_R]=-.03
	q[F.WIDE_L]=.05
	q[F.WIDE_R]=.05
	q[F.KNEE_L]=.07+.04*maxf(0.,shift)
	q[F.KNEE_R]=.07+.04*maxf(0.,-shift)
	q[F.LOOK]=.42*smoothstep(.2,.8,sin(clock*.23))-.42*smoothstep(.3,.85,sin(clock*.17+2.))
	q[F.TILT]=.03*sin(clock*.4)
	q[F.SWING_L]=.05+.015*breath
	q[F.SWING_R]=.02+.015*breath
	flat(q)
	if weight.winded>.002:
		var gasp=sin(clock*4.1)
		var w=F.stand()
		w[F.PITCH]=-.28
		w[F.BEND]=-.62+.05*gasp
		w[F.NOD]=.12+.05*gasp
		w[F.SHRUG]=.02+.014*gasp
		for side in 2:
			w[F.STEP_L+side*4]=.62
			w[F.KNEE_L+side*4]=.5
			w[F.WIDE_L+side*4]=.16
			w[F.SWING_L+side*4]=1.12
			w[F.ELBOW_L+side*4]=.22
			w[F.OUT_L+side*4]=.12
			w[F.IN_L+side*4]=.1
		flat(w)
		blend(q,w,weight.winded)

# Soles flat on the ground whatever the legs do.
static func flat(q):
	for side in 2:
		var k=F.STEP_L+side*4
		q[k+3]=clampf(q[k+2]-q[k]-q[F.PITCH],-.7,.75)

# Weariness bows the back and the head; cold pulls the shoulders up.
func bear(q):
	q[F.BEND]-=.17*weary
	q[F.NOD]-=.24*weary
	q[F.SWING_L]*=1.-.45*weary
	q[F.SWING_R]*=1.-.45*weary
	var c=weight.hug
	if c<.002:return
	q[F.SHRUG]+=.034*c
	q[F.BEND]-=.13*c
	q[F.NOD]-=.16*c
	q[F.LOOK]*=1.-.7*c
	var moving=.08*cos(TAU*stride) if speed>.05 else 0.
	for side in 2:
		var k=F.SWING_L+side*4
		q[k]=lerpf(q[k],(.62 if side==0 else .5)+moving,c)
		q[k+1]=lerpf(q[k+1],.04,c)
		q[k+2]=lerpf(q[k+2],1.12 if side==0 else 1.02,c)
		q[k+3]=lerpf(q[k+3],1.72 if side==0 else 1.9,c)

# Bent at hip and knee with the head up, arms close; the legs go on walking beneath him.
func stoop(q,w:float):
	# Walking he is low already: high() took the hip down.
	var still=w*(1.-weight.go)
	for side in 2:
		var k=F.STEP_L+side*4
		q[k]=q[k]*lerpf(1.,.85,still)+1.02*still+.3*(w-still)
		q[k+1]+=.1*w
		q[k+2]=q[k+2]*lerpf(1.,.7,still)+1.36*still
		q[k+3]+=.34*still
		var a=F.SWING_L+side*4
		q[a]=lerpf(q[a],.62+.3*q[a],w)
		q[a+3]=lerpf(q[a+3],1.1,w)
		q[a+2]=lerpf(q[a+2],.35,w)
	q[F.PITCH]-=.3*w
	q[F.BEND]-=.42*w
	q[F.NOD]+=.44*w

# Both hands on an axe: across at a standing trunk, or down on a lying one.
func swing(q,w:float):
	var back=smoothstep(.02,.4,stroke)*(1.-smoothstep(.46,HIT,stroke))
	var through=smoothstep(.46,HIT,stroke)*(1.-smoothstep(HIT+.06,.98,stroke))
	var s=F.stand()
	for side in 2:
		s[F.WIDE_L+side*4]=.2
		s[F.KNEE_L+side*4]=.3+.12*through
	s[F.STEP_L]=.42
	s[F.STEP_R]=-.08
	if last_gesture=="chop":
		s[F.YAW]=-.2-.25*back+.2*through
		s[F.TWIST]=-.15-.75*back+.5*through
		s[F.BEND]=-.24
		s[F.LEAN]=-.08*back
		s[F.LOOK]=.25+.8*back-.5*through
		for side in 2:
			var a=F.SWING_L+side*4
			s[a]=1.02+.2*back
			s[a+2]=.35+.45*back
		s[F.IN_L]=.62+.25*back
		s[F.IN_R]=.45-.1*back
		s[F.OUT_R]=.12+.35*back
	else:
		s[F.PITCH]=-.08-.12*through
		s[F.BEND]=-.18+.22*back-.62*through
		s[F.NOD]=-.1-.12*through
		for side in 2:
			var a=F.SWING_L+side*4
			s[a]=1.+1.55*back-.12*through
			s[a+2]=.35+.75*back-.15*through
			s[a+3]=.5
	flat(s)
	blend(q,s,w)

# With a tool that is not swung: each of them has its own way.
func labour(q,w:float,what:String):
	var s=F.stand()
	var beat=TAU*stroke
	s[F.STEP_L]=.38
	s[F.STEP_R]=-.12
	for side in 2:
		s[F.WIDE_L+side*4]=.14
		s[F.KNEE_L+side*4]=.24
	match what:
		"saw":
			# The whole trunk goes with the arm; the other hand holds the wood.
			var pull_=cos(beat)
			s[F.PITCH]=-.16
			s[F.BEND]=-.42-.07*pull_
			s[F.TWIST]=.16*pull_
			s[F.NOD]=-.1
			s[F.SWING_R]=.72+.42*pull_
			s[F.ELBOW_R]=1.02-.62*pull_
			s[F.IN_R]=.08
			s[F.OUT_R]=.12
			s[F.SWING_L]=1.05
			s[F.ELBOW_L]=.35
			s[F.IN_L]=.35
		"dig":
			# Down with the foot on it, a lever, and the load thrown aside.
			var down=smoothstep(.34,HIT,stroke)*(1.-smoothstep(HIT+.02,.8,stroke))
			var throw=smoothstep(HIT+.06,.88,stroke)*(1.-smoothstep(.92,1.,stroke))
			s[F.PITCH]=-.14-.14*down
			s[F.BEND]=-.4-.34*down+.16*throw
			s[F.NOD]=-.16
			s[F.TWIST]=.1+.42*throw
			s[F.LOOK]=.2*throw
			s[F.STEP_R]=lerpf(-.12,.62,down)
			s[F.KNEE_R]=lerpf(.24,.95,down)
			s[F.SWING_R]=.48+.24*down+.18*throw
			s[F.ELBOW_R]=.78-.18*down+.22*throw
			s[F.IN_R]=.3
			s[F.SWING_L]=.86-.16*down+.55*throw
			s[F.ELBOW_L]=.62-.4*down+.2*throw
			s[F.IN_L]=.52
		"mow":
			# From the right to the left in one long sweep, then back a step.
			var sweep=smoothstep(.22,.74,stroke)-smoothstep(.8,1.,stroke)
			s[F.PITCH]=-.1
			s[F.BEND]=-.3
			s[F.NOD]=-.14
			s[F.YAW]=lerpf(-.22,.22,sweep)
			s[F.TWIST]=lerpf(-.62,.72,sweep)
			s[F.LOOK]=-lerpf(-.4,.45,sweep)
			s[F.SWING_R]=.44
			s[F.ELBOW_R]=.52
			s[F.IN_R]=.22
			s[F.SWING_L]=.9
			s[F.ELBOW_L]=.5
			s[F.IN_L]=.4
		"rake":
			var draw=smoothstep(.12,.8,stroke)*(1.-smoothstep(.86,1.,stroke))
			s[F.PITCH]=-.08-.08*(1.-draw)
			s[F.BEND]=-.42+.2*draw
			s[F.NOD]=-.12
			s[F.SWING_R]=lerpf(.94,.1,draw)
			s[F.ELBOW_R]=lerpf(.2,.84,draw)
			s[F.IN_R]=.25
			s[F.SWING_L]=lerpf(1.22,.7,draw)
			s[F.ELBOW_L]=lerpf(.15,.92,draw)
			s[F.IN_L]=.45
		"tap":
			# Short blows from the elbow; the left hand holds the nail.
			var lift_=smoothstep(.0,.36,stroke)*(1.-smoothstep(.4,HIT,stroke))
			s[F.BEND]=-.16
			s[F.NOD]=-.14
			s[F.SWING_R]=.98+.32*lift_
			s[F.ELBOW_R]=.62+1.15*lift_
			s[F.IN_R]=.34
			s[F.OUT_R]=.1
			s[F.SWING_L]=.86
			s[F.ELBOW_L]=.72
			s[F.IN_L]=.42
		"turn":
			var twist=sin(beat)
			s[F.PITCH]=-.08
			s[F.BEND]=-.42
			s[F.NOD]=-.16
			s[F.SWING_R]=.86+.2*twist
			s[F.ELBOW_R]=.9-.16*twist
			s[F.IN_R]=.3+.34*twist
			s[F.OUT_R]=.14
			s[F.SWING_L]=.98
			s[F.ELBOW_L]=.78
			s[F.IN_L]=.42
		"buzz":
			# Leaning into it with straight arms, and shaken by it.
			var sway=sin(clock*1.3)
			var shake=sin(clock*83.)*.012
			s[F.PITCH]=-.12
			s[F.BEND]=-.34+.05*sway
			s[F.NOD]=-.08
			s[F.TWIST]=.1*sway
			s[F.SWING_R]=.92+.1*sway+shake
			s[F.ELBOW_R]=.62
			s[F.IN_R]=.2
			s[F.SWING_L]=1.12+.1*sway-shake
			s[F.ELBOW_L]=.5
			s[F.IN_L]=.52
	if stance=="":
		flat(s)
		blend(q,s,w)
		return
	# Kneeling he does it with the arms and the back alone.
	for k in [F.TWIST,F.BEND,F.NOD,F.SWING_L,F.SWING_R,F.ELBOW_L,F.ELBOW_R,F.IN_L,F.IN_R,F.OUT_L,F.OUT_R]:q[k]=lerpf(q[k],s[k],w)

# One hand, from over the shoulder down across.
func slash(q,w:float):
	var back=smoothstep(.02,.4,stroke)*(1.-smoothstep(.46,HIT,stroke))
	var through=smoothstep(.46,HIT,stroke)*(1.-smoothstep(HIT+.06,.98,stroke))
	q[F.TWIST]=lerpf(q[F.TWIST],-.5*back+.6*through,w)
	q[F.BEND]=lerpf(q[F.BEND],-.1+.1*back-.34*through,w)
	q[F.STEP_L]=lerpf(q[F.STEP_L],.4,w)
	q[F.KNEE_L]=lerpf(q[F.KNEE_L],.35,w)
	q[F.STEP_R]=lerpf(q[F.STEP_R],-.25,w)
	q[F.SWING_R]=lerpf(q[F.SWING_R],.9+1.5*back+.2*through,w)
	q[F.OUT_R]=lerpf(q[F.OUT_R],.15+.45*back,w)
	q[F.ELBOW_R]=lerpf(q[F.ELBOW_R],.5+1.1*back-.35*through,w)
	q[F.IN_R]=lerpf(q[F.IN_R],.1+.75*through,w)
	q[F.SWING_L]=lerpf(q[F.SWING_L],.5,w)
	q[F.ELBOW_L]=lerpf(q[F.ELBOW_L],1.2,w)

# Side on to the mark: the bow arm out towards it and the string to the cheek, or the
# spear up behind the shoulder.
func take_aim(q,w:float):
	var s=q.duplicate()
	if arm=="spear":
		var back=smoothstep(.2,1.,pull)
		s[F.TWIST]=-.35-.45*back
		s[F.LOOK]=.35+.45*back
		s[F.OUT_R]=.5
		s[F.SWING_R]=1.5+.7*back
		s[F.ELBOW_R]=1.75+.3*back
		s[F.IN_R]=0.
		s[F.SWING_L]=1.25
		s[F.ELBOW_L]=.25
		s[F.IN_L]=.2
	elif arm=="pistol":
		s[F.BEND]=-.05
		s[F.TWIST]=.15
		s[F.SWING_R]=1.52
		s[F.ELBOW_R]=.06
		s[F.OUT_R]=0.
		s[F.IN_R]=.22
		s[F.SWING_L]=1.4
		s[F.ELBOW_L]=.35
		s[F.OUT_L]=0.
		s[F.IN_L]=.5
	elif arm=="shotgun":
		s[F.BEND]=-.08
		s[F.TWIST]=-.4
		s[F.LOOK]=.35
		s[F.TILT]=-.12
		s[F.SWING_R]=1.05
		s[F.OUT_R]=.45
		s[F.ELBOW_R]=1.35
		s[F.IN_R]=.1
		s[F.SWING_L]=1.42
		s[F.ELBOW_L]=.3
		s[F.IN_L]=.2
	else:
		var turned=.95
		s[F.TWIST]=-turned
		s[F.LOOK]=turned-.05
		s[F.BEND]=0.
		s[F.OUT_L]=PI*.5
		s[F.SWING_L]=PI*.5-turned
		s[F.IN_L]=-PI*.5
		s[F.ELBOW_L]=.04
		s[F.OUT_R]=1.42
		s[F.SWING_R]=lerpf(.9,.12,pull)
		s[F.IN_R]=0.
		s[F.ELBOW_R]=lerpf(1.5,2.42,pull)
	if speed<.05:
		s[F.WIDE_L]=.16
		s[F.WIDE_R]=.16
		s[F.STEP_L]=.24
		s[F.STEP_R]=-.2
		flat(s)
	blend(q,s,w)

func kneel()->PackedFloat32Array:
	var q=F.stand()
	var work=sin(clock*5.2)
	q[F.PITCH]=-.2
	q[F.BEND]=-.52
	q[F.NOD]=.1
	q[F.STEP_L]=1.72
	q[F.KNEE_L]=1.98
	q[F.STEP_R]=.38
	q[F.KNEE_R]=1.95
	q[F.WIDE_L]=.16
	q[F.WIDE_R]=.12
	q[F.ANKLE_L]=.46
	q[F.ANKLE_R]=-.35
	q[F.SWING_L]=1.08+.1*work
	q[F.SWING_R]=1.12-.12*work
	q[F.ELBOW_L]=.35-.12*work
	q[F.ELBOW_R]=.38+.14*work
	q[F.IN_L]=.45
	q[F.IN_R]=.45
	return q

func sit()->PackedFloat32Array:
	var q=F.stand()
	var breath=sin(clock*1.4)
	q[F.PITCH]=.2
	q[F.BEND]=-.52+.012*breath
	q[F.NOD]=-.05
	for side in 2:
		var k=F.STEP_L+side*4
		q[k]=1.95
		q[k+1]=.18
		q[k+2]=1.86
		q[k+3]=.08
		var a=F.SWING_L+side*4
		q[a]=.98
		q[a+1]=.12
		q[a+2]=.62
		q[a+3]=.85+.06*side
	var w=weight.warm
	if w>.002:
		for side in 2:
			var a=F.SWING_L+side*4
			q[a]=lerpf(q[a],1.3+.05*sin(clock*2.3+side*2.),w)
			q[a+2]=lerpf(q[a+2],.2,w)
			q[a+3]=lerpf(q[a+3],.42+.06*sin(clock*1.9+side),w)
	return q

# Asleep on one side, more curled up when it is cold.
func lie()->PackedFloat32Array:
	var q=F.stand()
	var curl=.45+.55*cold
	q[F.ROLL]=PI*.5
	q[F.BEND]=-.12-.3*curl+.018*sin(clock*1.05)
	q[F.NOD]=-.25*curl
	q[F.TILT]=.12
	q[F.STEP_L]=.55+.95*curl
	q[F.KNEE_L]=.9+.9*curl
	q[F.STEP_R]=.3+.9*curl
	q[F.KNEE_R]=.7+1.*curl
	q[F.ANKLE_L]=-.3
	q[F.ANKLE_R]=-.3
	q[F.SWING_L]=.8+.3*curl
	q[F.SWING_R]=.9+.3*curl
	q[F.ELBOW_L]=1.5+.5*curl
	q[F.ELBOW_R]=1.8+.3*curl
	q[F.IN_L]=.5
	q[F.IN_R]=.35
	return q

# Breaststroke: arms sweep out and in, then the legs kick while they reach forward.
func swim()->PackedFloat32Array:
	var q=F.stand()
	var x=fposmod(stride if speed>.05 else clock*.55,1.)
	var sweep=smoothstep(0.,.38,x)*(1.-smoothstep(.5,.78,x))
	var tuck=smoothstep(.3,.55,x)*(1.-smoothstep(.6,.78,x))
	var flat_out=smoothstep(0.,.3,speed)
	q[F.PITCH]=lerpf(-.55,-1.32,flat_out)
	q[F.BEND]=.22+.12*sweep
	q[F.NOD]=lerpf(.3,.85,flat_out)
	for side in 2:
		var a=F.SWING_L+side*4
		q[a]=lerpf(2.95,1.75,sweep)
		q[a+1]=lerpf(.12,1.15,sweep)
		q[a+3]=lerpf(.12,1.05,sweep)
		var k=F.STEP_L+side*4
		q[k]=lerpf(-.08,.95,tuck)
		q[k+1]=lerpf(.08,.62,tuck)
		q[k+2]=lerpf(.12,1.9,tuck)
		q[k+3]=lerpf(-.7,.3,tuck)
	return q

# Hand over hand, the opposite foot along with it: one rung for .3 m.
func ladder()->PackedFloat32Array:
	var q=F.stand()
	q[F.BEND]=-.08
	q[F.NOD]=-.22
	for side in 2:
		var up=.5+.5*sin(PI*rung/.3+side*PI)
		var a=F.SWING_L+side*4
		q[a]=lerpf(1.55,2.55,up)
		q[a+1]=.04
		q[a+2]=.1
		q[a+3]=lerpf(1.35,.45,up)
		var k=F.STEP_L+(1-side)*4
		q[k]=lerpf(.12,1.1,up)
		q[k+1]=.1
		q[k+2]=lerpf(.2,1.35,up)
		q[k+3]=lerpf(-.1,.2,up)
	return q

# Face down where it dropped.
func fall()->PackedFloat32Array:
	var q=F.stand()
	q[F.PITCH]=-PI*.5+.05
	q[F.BEND]=.06
	q[F.NOD]=.2
	q[F.LOOK]=.9
	q[F.STEP_L]=-.05
	q[F.STEP_R]=.42
	q[F.KNEE_R]=.75
	q[F.WIDE_L]=.18
	q[F.WIDE_R]=.3
	q[F.ANKLE_L]=-.7
	q[F.ANKLE_R]=-.6
	q[F.SWING_L]=2.2
	q[F.OUT_L]=.55
	q[F.ELBOW_L]=1.1
	q[F.SWING_R]=.3
	q[F.OUT_R]=.7
	q[F.ELBOW_R]=.5
	return q

# --- Over a fence ------------------------------------------------------------------------

# Legs drawn up under a body that leans over its hands: nothing hangs lower than the feet.
static func tuck(q,lean:float):
	q[F.PITCH]=-1.2*lean
	q[F.BEND]=-.45*lean
	q[F.NOD]=.95*lean
	for side in 2:
		var k=F.STEP_L+side*4
		q[k]=.9+1.2*lean
		q[k+1]=.1
		q[k+2]=2.3
		q[k+3]=-.35

func cross(q):
	var o=over
	var how=Scramble.HOW[o.kind]
	var a=how[5]
	var b=how[6]
	var t=o.t
	var s=F.stand()
	var up=smoothstep(a*.3,a*.95,t)*(1.-smoothstep(b,b+(1.-b)*.5,t))
	match o.kind:
		"step":
			# A long stride high over it, one leg after the other.
			var u=clampf((t-a*.4)/(b-a*.4),0.,1.)
			s[F.PITCH]=-.22
			s[F.BEND]=-.16
			s[F.STEP_L]=lerpf(1.45,.75,u)
			s[F.KNEE_L]=lerpf(1.5,.35,u)
			s[F.STEP_R]=lerpf(.5,1.35,u)
			s[F.KNEE_R]=lerpf(1.75,1.7,u)
			s[F.SWING_L]=-.5
			s[F.SWING_R]=.9
			s[F.OUT_L]=.35
			s[F.OUT_R]=.35
			s[F.ELBOW_L]=.9
			s[F.ELBOW_R]=.9
			blend(q,s,up)
		"hop","vault":
			tuck(s,1.)
			# With one hand he goes over side on, legs away from it.
			if o.kind=="hop":
				s[F.ROLL]=.32*o.hand
				s[F.YAW]=-.25*o.hand
				var free=F.SWING_L if o.hand>0 else F.SWING_R
				s[free]=.5
				s[free+1]=.95
				s[free+3]=.6
			blend(q,s,up)
		"slide":
			tuck(s,1.)
			# Sitting across it, legs first.
			var sit_=smoothstep(a,a+(b-a)*.35,t)*(1.-smoothstep(b-.05,b+.06,t))
			var c=F.stand()
			c[F.PITCH]=-.08
			c[F.BEND]=-.24
			for side in 2:
				var k=F.STEP_L+side*4
				c[k]=1.68+.12*sin(t*17.+side*PI)
				c[k+2]=.12
				c[k+1]=.1
			# The knees come up before the legs stretch out, or he would stand on it.
			var bent=lerpf(s[F.KNEE_L],c[F.KNEE_L],smoothstep(.55,1.,sit_))
			blend(s,c,sit_)
			s[F.KNEE_L]=bent
			s[F.KNEE_R]=bent
			blend(q,s,up)
		"climb":
			# Feet scrabbling on the wall, then a knee up and over.
			var hang=smoothstep(a*.12,a*.26,t)*(1.-smoothstep(a*.92,a+(b-a)*.4,t))
			for side in 2:
				var k=F.STEP_L+side*4
				var push=maxf(0.,sin(t*24.+PI*side))
				s[k]=.1+.35*push
				s[k+2]=.35+.6*push
				s[k+3]=-.2
			s[F.BEND]=-.12
			s[F.NOD]=.35-.5*smoothstep(a*.6,a,t)
			blend(q,s,hang)
			var c=F.stand()
			tuck(c,1.)
			blend(q,c,smoothstep(a*.9,a+(b-a)*.5,t)*(1.-smoothstep(b,b+(1.-b)*.45,t)))
	# Bent knees take the fall.
	var land=b+(1.-b)*.62
	var give=smoothstep(land-.03,land+.04,t)*(1.-smoothstep(land+.08,1.,t))*clampf(o.h*.8,.25,1.)
	if give>0.:
		var c=F.stand()
		c[F.PITCH]=-.5
		c[F.BEND]=-.25
		c[F.NOD]=.3
		for side in 2:
			var k=F.STEP_L+side*4
			c[k]=1.35
			c[k+2]=1.55
			c[k+3]=.7
			c[F.SWING_L+side*4]=.7
			c[F.ELBOW_L+side*4]=.7
		blend(q,c,give)
	figure.settle(q)
	if o.kind=="step":return
	# The hands lie on the top edge for as long as they reach it.
	var m=Scramble.moment(o,t)
	var hold_=smoothstep(a*.08,a*.3,t)*(1.-smoothstep(b-(b-a)*.12,b+(1.-b)*.15,t))
	if hold_<=0.:return
	var on=o.near+minf(.12,(o.far-o.near)*.5) if o.kind in ["hop","vault","climb"] else clampf(m.x+.32*(1.-smoothstep(a,a+(b-a)*.35,t)),o.near+.06,o.far)
	for side in 2:
		var sign_=-1. if side==0 else 1.
		if o.kind=="hop" and sign_!=o.hand:continue
		reach(q,side,Vector3(sign_*(.24 if o.kind!="hop" else .16),o.h-m.y+.03,-(on-m.x)),hold_)
	figure.settle(q)

const UPPER:=.277
const LOWER:=.385
# Bends an arm so that its palm comes to a point of the figure's frame.
func reach(q,side:int,to:Vector3,w:float):
	var arm=F.ARM_L+side
	var sign_=-1. if side==0 else 1.
	var d=figure.turn[F.CHEST].inverse()*(to-figure.at[arm])
	var down=-d.y
	var out=atan2(d.x*sign_,maxf(.2,absf(down)))*(1. if down>=0. else -1.)
	out=clampf(out,-.5,.9)
	var flat_=Vector2(sqrt(d.x*d.x+d.y*d.y)*signf(down if absf(down)>.001 else 1.),-d.z)
	var far=clampf(flat_.length(),.18,UPPER+LOWER-.004)
	var bend=acos(clampf((far*far-UPPER*UPPER-LOWER*LOWER)/(2.*UPPER*LOWER),-1.,1.))
	var swing=atan2(flat_.y,flat_.x)-atan2(LOWER*sin(bend),UPPER+LOWER*cos(bend))
	var k=F.SWING_L+side*4
	if swing<-1.4:swing+=TAU
	q[k]=lerpf(q[k],swing,w)
	q[k+1]=lerpf(q[k+1],out,w)
	q[k+2]=lerpf(q[k+2],0.,w)
	# On the way there the elbow is drawn in: a straight arm would sweep through the wall.
	q[k+3]=lerpf(q[k+3],bend,w)+(5.6*w*(1.-w) if to.y>1.1 else 0.)

# Where a palm is, in the figure's frame.
func palm(side:int)->Vector3:
	return figure.place(F.FORE_L+side,Vector3(-.21 if side==0 else .21,.765,.02))

# Arms last: what they hold, a sling, a gesture, and shivering on top of everything.
func hands(q):
	var up=weight.lie+weight.fall<.3
	if weight.hold>.002 and up:
		var w=weight.hold
		q[F.SWING_R]=lerpf(q[F.SWING_R],.42+.04*sin(TAU*stride),w)
		q[F.ELBOW_R]=lerpf(q[F.ELBOW_R],1.12,w)
		q[F.IN_R]=lerpf(q[F.IN_R],.16,w)
		q[F.OUT_R]=lerpf(q[F.OUT_R],.1,w)
	if weight.load>.002 and up:
		var w=weight.load
		q[F.SWING_R]=lerpf(q[F.SWING_R],1.75,w)
		q[F.ELBOW_R]=lerpf(q[F.ELBOW_R],2.15,w)
		q[F.OUT_R]=lerpf(q[F.OUT_R],.5,w)
		q[F.IN_R]=lerpf(q[F.IN_R],-.25,w)
		q[F.TILT]+=-.16*w
		q[F.LEAN]+=.07*w
		q[F.BEND]-=.12*w
	if weight.fish>.002 and up:
		var w=weight.fish
		var jerk=tug*.12*sin(clock*21.)
		q[F.SWING_R]=lerpf(q[F.SWING_R],.42+.35*tug+jerk,w)
		q[F.ELBOW_R]=lerpf(q[F.ELBOW_R],.55+.35*tug,w)
		q[F.IN_R]=lerpf(q[F.IN_R],.2,w)
		q[F.SWING_L]=lerpf(q[F.SWING_L],.5+.3*tug+jerk,w)
		q[F.ELBOW_L]=lerpf(q[F.ELBOW_L],1.05,w)
		q[F.IN_L]=lerpf(q[F.IN_L],.85,w)
		q[F.PITCH]+=.1*tug*w
	if weight.aim>.002 and up:take_aim(q,weight.aim)
	if tug_of>.01 and up:
		var pull_=sin(clock*17.)*tug_of
		q[F.TWIST]+=.22*pull_
		q[F.BEND]+=.12*tug_of
		q[F.SWING_L]+=.5*tug_of+.25*pull_
		q[F.SWING_R]+=.5*tug_of-.25*pull_
	if sling>.002 and up:
		q[F.SWING_L]=lerpf(q[F.SWING_L],.3,sling)
		q[F.ELBOW_L]=lerpf(q[F.ELBOW_L],1.75,sling)
		q[F.IN_L]=lerpf(q[F.IN_L],1.05,sling)
	var w=weight.act
	if w>.002 and up:
		var t=clock
		match last_gesture:
			"drink":
				q[F.SWING_R]=lerpf(q[F.SWING_R],1.02,w)
				q[F.ELBOW_R]=lerpf(q[F.ELBOW_R],2.2,w)
				q[F.IN_R]=lerpf(q[F.IN_R],.62,w)
				q[F.NOD]=lerpf(q[F.NOD],.3+.03*sin(t*5.),w)
			"eat":
				var bite=.5+.5*sin(t*3.4)
				q[F.SWING_R]=lerpf(q[F.SWING_R],lerpf(.62,.98,bite),w)
				q[F.ELBOW_R]=lerpf(q[F.ELBOW_R],lerpf(1.6,2.25,bite),w)
				q[F.IN_R]=lerpf(q[F.IN_R],.6,w)
				q[F.NOD]=lerpf(q[F.NOD],-.12+.04*sin(t*9.),w)
			"work":
				var stir=sin(t*6.2)
				q[F.BEND]-=.16*w
				q[F.NOD]=lerpf(q[F.NOD],-.3,w)
				for side in 2:
					var a=F.SWING_L+side*4
					q[a]=lerpf(q[a],.92+.13*stir*(1. if side==0 else -1.),w)
					q[a+2]=lerpf(q[a+2],.42,w)
					q[a+3]=lerpf(q[a+3],1.02-.14*stir*(1. if side==0 else -1.),w)
			"chop","hew":swing(q,w)
			"saw","dig","mow","rake","tap","turn","buzz":labour(q,w,last_gesture)
			"slash":slash(q,w)
			"push":
				var out=smoothstep(.45,.3,left)*smoothstep(0.,.14,left)
				q[F.BEND]-=.3*out*w
				q[F.STEP_L]+=.5*out*w
				q[F.KNEE_L]+=.35*out*w
				for side in 2:
					var a=F.SWING_L+side*4
					q[a]=lerpf(q[a],lerpf(.75,1.5,out),w)
					q[a+2]=lerpf(q[a+2],.1,w)
					q[a+3]=lerpf(q[a+3],lerpf(1.9,.12,out),w)
			"stomp":
				var up_there=smoothstep(.6,.4,left)*smoothstep(.16,.28,left)
				q[F.STEP_R]=lerpf(q[F.STEP_R],lerpf(.25,1.35,up_there),w)
				q[F.KNEE_R]=lerpf(q[F.KNEE_R],lerpf(.1,1.6,up_there),w)
				q[F.BEND]-=.2*w
				q[F.NOD]=lerpf(q[F.NOD],-.4,w)
				q[F.OUT_L]=lerpf(q[F.OUT_L],.6,w)
				q[F.OUT_R]=lerpf(q[F.OUT_R],.5,w)
			"shoot":
				take_aim(q,w)
				q[F.SWING_R]+=.35*smoothstep(.1,.3,left)*w
			"jab":
				var out=smoothstep(.45,.28,left)*smoothstep(0.,.12,left)
				q[F.TWIST]=lerpf(q[F.TWIST],lerpf(-.5,.45,out),w)
				q[F.BEND]-=.2*out*w
				q[F.SWING_R]=lerpf(q[F.SWING_R],lerpf(-.55,.95,out),w)
				q[F.ELBOW_R]=lerpf(q[F.ELBOW_R],lerpf(1.1,.08,out),w)
				q[F.STEP_L]+=.4*out*w
			"loose":
				if arm=="spear":
					q[F.TWIST]=lerpf(q[F.TWIST],.5,w)
					q[F.BEND]-=.3*w
					q[F.SWING_R]=lerpf(q[F.SWING_R],1.2,w)
					q[F.ELBOW_R]=lerpf(q[F.ELBOW_R],.2,w)
				else:
					take_aim(q,w)
					q[F.ELBOW_R]=lerpf(q[F.ELBOW_R],2.55,w)
			"drill":
				var saw=sin(t*13.)
				q[F.SWING_R]=lerpf(q[F.SWING_R],.92+.3*saw,w)
				q[F.ELBOW_R]=lerpf(q[F.ELBOW_R],.95-.42*saw,w)
				q[F.IN_R]=lerpf(q[F.IN_R],.2,w)
				q[F.SWING_L]=lerpf(q[F.SWING_L],1.3,w)
				q[F.ELBOW_L]=lerpf(q[F.ELBOW_L],.35,w)
				q[F.IN_L]=lerpf(q[F.IN_L],.55,w)
				q[F.BEND]-=.12*w
				q[F.NOD]=lerpf(q[F.NOD],-.2,w)
			"knap":
				var up_there=smoothstep(.0,.45,stroke)*(1.-smoothstep(HIT-.12,HIT,stroke))
				q[F.SWING_L]=lerpf(q[F.SWING_L],.85,w)
				q[F.ELBOW_L]=lerpf(q[F.ELBOW_L],1.05,w)
				q[F.IN_L]=lerpf(q[F.IN_L],.75,w)
				q[F.SWING_R]=lerpf(q[F.SWING_R],.8+.45*up_there,w)
				q[F.ELBOW_R]=lerpf(q[F.ELBOW_R],1.05+.75*up_there,w)
				q[F.IN_R]=lerpf(q[F.IN_R],.6,w)
				q[F.NOD]=lerpf(q[F.NOD],-.28,w)
			"cough":
				var burst=maxf(0.,sin(t*13.))
				q[F.BEND]-=(.26+.12*burst)*w
				q[F.NOD]-=(.14+.1*burst)*w
				q[F.SWING_L]=lerpf(q[F.SWING_L],.95,w)
				q[F.ELBOW_L]=lerpf(q[F.ELBOW_L],2.25,w)
				q[F.IN_L]=lerpf(q[F.IN_L],.66,w)
			"sick":
				var heave=maxf(0.,sin(t*4.4))
				q[F.PITCH]-=.32*w
				q[F.BEND]-=(.55+.14*heave)*w
				q[F.NOD]-=(.1+.18*heave)*w
				for side in 2:
					q[F.STEP_L+side*4]+=.5*w
					q[F.KNEE_L+side*4]+=.42*w
					q[F.SWING_L+side*4]=lerpf(q[F.SWING_L+side*4],.75,w)
					q[F.ELBOW_L+side*4]=lerpf(q[F.ELBOW_L+side*4],1.5,w)
					q[F.IN_L+side*4]=lerpf(q[F.IN_L+side*4],.9,w)
				flat(q)
	if shiver>.01:
		var s=shiver*(.6+.4*sin(clock*1.7))
		var a=sin(clock*61.)*.024*s
		q[F.BEND]+=a*.6
		q[F.NOD]+=sin(clock*67.+1.)*.026*s
		q[F.SWING_L]+=sin(clock*73.)*.045*s
		q[F.SWING_R]+=sin(clock*69.+2.)*.045*s
		q[F.ROLL]+=a*.3
