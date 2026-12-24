extends RefCounted
# How the dead put their feet: worked out from the ground up, a foot that carries stays where it
# was put down. life/husk.gd bakes its clips from it; the living walk by life/motion.gd.
const F=preload("res://life/figure.gd")
const Motion=preload("res://life/motion.gd")
const THIGH:=Motion.THIGH
const SHANK:=Motion.SHANK
const HIP_AT:=Motion.HIP_AT

# How much of a stride a foot is down.
static func duty(v:float,run:float)->float:
	return lerpf(lerpf(.68,.6,smoothstep(.4,1.9,v)),lerpf(.42,.34,smoothstep(3.4,5.3,v)),run)

# Where the ankle is at x of its stride, the foot coming down at 0: [before the hip, above the
# ground, toes up]. size: metres of the stride.
static func foot(m,x:float,size:float,run:float,d:float)->Vector3:
	var mid=lerpf(.02,.0,run)
	var lead=size*d*.5+mid
	# From heel to toe: down in front, flat, and off over the toes.
	var strike=lerpf(.3,.12,run)*(1.-m.shuffle)*smoothstep(.3,1.2,size)
	var off=lerpf(.72,.95,run)*(1.-.55*m.shuffle)*smoothstep(.15,1.,size)
	if x<d:
		var y=x/d
		return Motion.roll_over(lead-size*x,strike*(1.-smoothstep(0.,.2,y))-off*pow(smoothstep(.48,1.,y),1.5))
	var u=(x-d)/(1.-d)
	var a=Motion.roll_over(lead-size*d,-off)
	var b=Motion.roll_over(lead,strike)
	# It leaves and meets the ground with the speed of the ground.
	var fall=-size*(1.-d)
	var u2=u*u
	var u3=u2*u
	var f=(2.*u3-3.*u2+1.)*a.x+(u3-2.*u2+u)*fall*1.6+(3.*u2-2.*u3)*b.x+(u3-u2)*fall
	var lift=lerpf(.055*(1.-.7*m.shuffle)+.05*smoothstep(.8,1.8,size),.25,run)+.28*m.wade
	var up=sin(PI*pow(u,lerpf(.85,.72,run)))
	return Vector3(f,lerpf(a.y,b.y,smoothstep(0.,1.,u))+lift*up*up,lerpf(-off,strike,smoothstep(.0,.75,u))-.25*run*up)

# The hip above the ground: as high as the leg that carries him lets it be, so it rises over
# the foot and sinks between two steps; running it gives way on the foot and flies between.
static func high(m,x:float,run:float)->float:
	var size=m.long if m.long>0. else 1.
	var d=duty(m.speed,run)
	var top=HIP_AT-.012-.03*m.shuffle
	var reach_=(THIGH+SHANK)*.992
	var most=top
	for side in 2:
		var y=fposmod(x+side*.5,1.)
		if y>=d:continue
		var a=foot(m,y,size,run,d)
		var h=sqrt(maxf(.09,reach_*reach_-a.x*a.x))+a.y
		# A soft corner where one leg takes over from the other.
		most=-log(exp(-most*40.)+exp(-h*40.))/40.
	var spring=HIP_AT-.105-.016*cos(TAU*2.*(x-d*.5))
	return lerpf(most,minf(spring,most+.02),run)-.2*m.weight.low

static func walk(m,q):
	var run=smoothstep(2.7,3.7,m.speed)
	var size=lerpf(clampf(m.speed/1.95,.42,1.12),clampf(m.speed/4.6,.8,1.1),run)
	var step=m.long if m.long>0. else 1.
	var d=duty(m.speed,run)
	q[F.PITCH]=-lerpf(.03,.1,run)-.12*m.wade
	var hip=high(m,fposmod(m.stride,1.),run)
	for side in 2:
		var bad=m.limp*(-1. if side==0 else 1.)>.1
		var x=fposmod(m.stride+side*.5,1.)
		var a=foot(m,x,step,run,d)
		# A bad leg is swung round stiff.
		if bad and x>=d:a.y-=.04*absf(m.limp)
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
	var beat=cos(TAU*m.stride)
	var arm=lerpf(deg_to_rad(21.)*size,deg_to_rad(42.),run)*m.arms
	q[F.SWING_L]=-arm*beat+lerpf(-.03,.1,run)
	q[F.SWING_R]=arm*beat+lerpf(-.03,.1,run)
	q[F.ELBOW_L]=lerpf(.3-.14*beat,1.55-.2*beat,run)
	q[F.ELBOW_R]=lerpf(.3+.14*beat,1.55+.2*beat,run)
	q[F.IN_L]=lerpf(.12,.42,run)
	q[F.IN_R]=lerpf(.12,.42,run)
	q[F.OUT_L]=lerpf(.08,.16,run)
	q[F.OUT_R]=lerpf(.08,.16,run)
	q[F.YAW]=-lerpf(.06,.1,run)*beat*size
	q[F.TWIST]=lerpf(.15,.28,run)*beat*size*m.arms
	q[F.LOOK]=-lerpf(.08,.17,run)*beat*size
	q[F.ROLL]=.03*sin(TAU*m.stride)*size*m.roll
	q[F.LEAN]=-.035*sin(TAU*m.stride)*size*m.roll
	q[F.BEND]=-lerpf(.03,.13,run)
	q[F.NOD]=lerpf(.04,.16,run)
	if m.limp!=0.:
		# The trunk falls over the bad leg while it stands on it.
		var x=fposmod(m.stride+(0. if m.limp<0. else .5),1.)
		var on=1.-smoothstep(.25,.5,x)
		q[F.LEAN]+=-.2*m.limp*on
		q[F.BEND]-=.14*absf(m.limp)*on
		q[F.NOD]-=.05*absf(m.limp)
