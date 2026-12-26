extends RefCounted
# How a body takes a blow. One place for all of them: him, the others and the dead (life/figure.gd
# bodies), and the animals ask which one here too. choose() says which reaction it is from where the
# blow lands, where it comes from, how hard it is and what the body was doing; put() lays that
# reaction over a pose. Each joint group is let go like a spring, the struck part first and the
# rest after it, so that it swings back a little too far instead of stopping dead.
const F=preload("res://life/figure.gd")

# Seconds it takes, how many steps the feet do, which way they go: behind, ahead, to the side.
const ALL:={
	"twitch":[.42,0,0.,0.],"nod":[.62,1,-1.,0.],"bow":[.88,0,0.,0.],"jolt":[.66,1,-.25,.8],"spin":[.72,1,-.75,.35],
	"reel":[.82,2,-1.,0.],"stagger":[1.2,4,-1.,0.],"fold":[.84,1,-.7,0.],"arch":[.68,1,1.,0.],"lurch":[1.05,3,1.,0.],
	"knee":[1.08,0,0.,0.],"trip":[.98,4,1.,0.]}
# Those that look another way when they come from the other side.
const SIDED:=["twitch","jolt","spin","knee"]
# How long each step is, in metres.
const LONG:={"nod":.22,"jolt":.24,"spin":.26,"reel":.30,"stagger":.30,"fold":.20,"arch":.28,"lurch":.46,"trip":.52}

# A blow lets go of a spring that hangs in the middle: 1 at the first turn, then back past it.
static func ring(t:float,w:float,d:float)->float:
	if t<=0.:return 0.
	var top=atan2(w,d)/w
	return exp(-d*(t-top))*sin(w*t)/sin(w*top)

# Whoever already stoops need not go so far.
static func to(q:PackedFloat32Array,i:int,where:float,w:float):q[i]=lerpf(q[i],where,w)

static func over(t:float,from:float,to:float,back:float,end:float)->float:
	return smoothstep(from,to,t)*(1.-smoothstep(back,end,t))

# q: joint angles as in life/figure.gd. s: 1 sent to its left, -1 to its right. t: seconds since.
# k: how much of it. legs: how far the legs do it as well; whoever walks on keeps his own.
static func put(q:PackedFloat32Array,name:String,s:float,t:float,k:=1.,legs:=1.):
	var span=ALL[name][0]
	if t<=0. or t>=span:return
	var was=q[F.PITCH]
	var rolled=q[F.ROLL]
	var end=1.-smoothstep(.66,1.,t/span)
	# Head, then shoulders, then hips; the arms are dragged along last.
	var a=ring(t,11.,6.5)*end*k
	var b=ring(t-.035,8.5,5.5)*end*k
	var c=ring(t-.08,7.,5.)*end*k
	var d=ring(t-.10,6.5,4.)*end*k
	var near=0 if s>0. else 1
	var knee=0.
	match name:
		"twitch":
			q[F.TWIST]+=.24*s*b
			q[F.LEAN]+=.10*s*b
			q[F.NOD]-=.16*a
			q[F.LOOK]+=.22*s*a
			q[F.SHRUG]+=.025*maxf(0.,b)
			for i in 2:
				q[F.SWING_L+i*4]+=.18*d
				q[F.ELBOW_L+i*4]+=.3*maxf(0.,d)
			knee=.1*maxf(0.,c)
		"nod":
			q[F.CRANE]-=.35*a
			q[F.NOD]+=.95*a
			q[F.BEND]+=.34*b
			q[F.PITCH]+=.07*c
			q[F.TILT]+=.12*s*a
			for i in 2:
				q[F.SWING_L+i*4]+=.62*d
				q[F.OUT_L+i*4]+=.22*maxf(0.,d)
				q[F.ELBOW_L+i*4]+=.35*maxf(0.,d)
		"bow":
			# Driven down into its knees.
			q[F.NOD]-=.8*a
			q[F.CRANE]+=.3*maxf(0.,a)
			q[F.TILT]+=.28*s*b
			to(q,F.BEND,-.72,clampf(b,0.,1.))
			q[F.CURL]+=.3*maxf(0.,b)
			q[F.SHRUG]+=.03*maxf(0.,a)
			var sink=over(t,.05,.2,.36,.84)*k
			knee=.95*sink
			q[F.PITCH]-=.12*sink
			for i in 2:
				q[F.OUT_L+i*4]+=.42*maxf(0.,d)
				q[F.SWING_L+i*4]-=.25*d
		"jolt":
			q[F.LOOK]+=.95*s*a
			q[F.TILT]+=.5*s*a
			q[F.NOD]+=.16*a
			q[F.TWIST]+=.62*s*b
			q[F.LEAN]+=.32*s*b
			q[F.ROLL]+=.12*s*c
			var arm=F.SWING_L if s>0. else F.SWING_R
			var far=F.SWING_R if s>0. else F.SWING_L
			q[arm+1]+=.65*maxf(0.,d)
			q[arm]-=.35*d
			q[far]+=.95*maxf(0.,d)
			q[far+1]+=.25*maxf(0.,d)
			q[far+3]+=.6*maxf(0.,d)
			knee=.28*maxf(0.,c)
		"spin":
			# One shoulder is thrown back and takes the rest with it; the head stays behind a moment.
			q[F.TWIST]+=1.15*s*b
			q[F.LEAN]+=.14*s*b
			q[F.BEND]+=.12*b
			q[F.LOOK]-=.55*s*a
			q[F.NOD]-=.14*a
			var arm=F.SWING_L if s>0. else F.SWING_R
			var far=F.SWING_R if s>0. else F.SWING_L
			q[arm]-=1.05*d
			q[arm+1]+=.62*maxf(0.,d)
			q[arm+3]+=.25*maxf(0.,d)
			q[far]+=.55*d
			q[far+3]+=.75*maxf(0.,d)
			q[far+2]+=.4*maxf(0.,d)
			knee=.22*maxf(0.,c)
		"reel":
			# The chest goes, the chin falls on it and is then thrown back.
			q[F.BEND]+=.44*b
			q[F.CURL]+=.3*maxf(0.,a)
			q[F.PITCH]+=.15*c
			q[F.NOD]+=.62*ring(t-.1,8.,5.)*end*k-.42*a
			q[F.TWIST]+=.2*s*b
			for i in 2:
				q[F.SWING_L+i*4]+=(1.05 if i==near else .75)*d
				q[F.OUT_L+i*4]+=.4*maxf(0.,d)
				q[F.ELBOW_L+i*4]+=.3*maxf(0.,d)
		"stagger":
			# Backwards, arms rowing for a hold.
			var off=over(t,.03,.24,.62,1.15)*k
			q[F.PITCH]+=.15*off
			q[F.BEND]+=.4*b+.12*off
			q[F.NOD]+=.5*ring(t-.1,8.,5.)*end*k-.35*a-.15*off
			q[F.LEAN]+=.16*sin(t*9.)*s*off
			q[F.TWIST]+=.3*sin(t*9.+.6)*s*off
			for i in 2:
				var x=t*10.+PI*i
				q[F.SWING_L+i*4]+=(.55+.8*sin(x))*off
				q[F.OUT_L+i*4]+=(.75+.25*cos(x))*off
				q[F.ELBOW_L+i*4]+=.35*off
				q[F.HANG_L+i]-=.4*off
			knee=.16*off
		"fold":
			# Round what went into the belly, both hands to it.
			var hold=over(t,.03,.17,.4,.82)*k
			q[F.CURL]+=.4*hold
			to(q,F.BEND,-.86,minf(1.,hold))
			to(q,F.PITCH,-.1,minf(1.,hold))
			to(q,F.NOD,.3,minf(1.,hold)*.7)
			q[F.NOD]+=.45*ring(t-.12,6.,4.)*end*k-.25*a
			q[F.TWIST]+=.12*s*hold
			for i in 2:
				q[F.SWING_L+i*4]+=(.95+.12*(1-i))*hold
				q[F.ELBOW_L+i*4]+=(1.25-.2*i)*hold
				q[F.IN_L+i*4]+=.8*hold
			knee=.42*hold
		"arch":
			# From behind: the small of the back first, the head after it.
			q[F.BEND]+=.5*b
			q[F.PITCH]-=.10*c
			q[F.NOD]+=.7*a
			q[F.TWIST]+=.2*s*b
			for i in 2:
				q[F.SWING_L+i*4]-=.75*d
				q[F.OUT_L+i*4]+=.5*maxf(0.,d)
				q[F.ELBOW_L+i*4]+=.7*maxf(0.,d)
			knee=.2*maxf(0.,c)
		"lurch":
			var off=over(t,.05,.3,.55,1.02)*k
			to(q,F.BEND,-.5,minf(1.,off))
			to(q,F.PITCH,-.28,minf(1.,off))
			to(q,F.NOD,.7,minf(1.,off))
			q[F.BEND]+=.42*a
			q[F.NOD]+=.45*a
			q[F.LEAN]+=.16*s*sin(t*7.)*off
			for i in 2:
				q[F.SWING_L+i*4]+=(1.15+.3*sin(t*8.+PI*i))*off-.6*maxf(0.,a)
				q[F.OUT_L+i*4]+=.35*off
				q[F.ELBOW_L+i*4]+=.35*off
				q[F.HANG_L+i]-=.7*off
			knee=.2*off
		"knee":
			# One leg goes: down on that knee, up again over the other.
			var sink=over(t,.04,.26,.52,1.05)*k
			q[F.LEAN]+=.26*s*over(t,.03,.2,.42,.8)*k
			to(q,F.BEND,-.42,minf(1.,sink))
			q[F.NOD]+=.2*sink-.4*a
			q[F.TILT]+=.14*s*sink
			to(q,F.PITCH,-.06,minf(1.,sink))
			# The hand on that side to the leg, the other out for the ground.
			var arm=F.SWING_L+near*4
			var far=F.SWING_L+(1-near)*4
			q[arm]+=.55*sink
			q[arm+3]+=.55*sink
			q[arm+2]+=.35*sink
			q[far+1]+=.65*sink
			q[far]+=.35*sink
		"trip":
			# It was on its way and the feet no longer keep up.
			var off=over(t,.02,.24,.5,.95)*k
			to(q,F.PITCH,-.42,minf(1.,off))
			to(q,F.BEND,-.56,minf(1.,off))
			to(q,F.NOD,.85,minf(1.,off))
			q[F.NOD]-=.3*a
			q[F.LEAN]+=.2*s*over(t,.05,.3,.4,.7)*k
			q[F.TWIST]+=.35*s*b
			for i in 2:
				q[F.SWING_L+i*4]+=(1.3 if i==near else .85)*off
				q[F.OUT_L+i*4]+=.45*off
				q[F.ELBOW_L+i*4]+=.3*off
				q[F.HANG_L+i]-=.8*off
			knee=.42*off
	if legs<.01:
		for i in 2:q[F.KNEE_L+i*4]+=knee*.35
		return
	# The legs stay under him when the hips tip to one side.
	q[F.WIDE_L]+=(q[F.ROLL]-rolled)*legs
	q[F.WIDE_R]-=(q[F.ROLL]-rolled)*legs
	stand(q,where(name,s,t,k),1.-cos(knee*.5),was,legs)
	# Whoever is down on one knee has only his toes on the ground.
	if name=="knee":q[F.ANKLE_L+near*4]=lerpf(q[F.ANKLE_L+near*4],-.75,over(t,.06,.22,.55,.95)*minf(1.,k)*legs)

# Where hip and feet are after so long: [hip, left foot, right foot, how far the hip sinks, lift of
# the left foot, of the right]; places in metres to his right and ahead, from where he stood. A foot
# that is down stays where it is while the hip goes on, and every step sets one down ahead of it.
static func where(name:String,s:float,t:float,k:float)->Array:
	var span=ALL[name][0]
	var first=0 if s>0. else 1
	if name=="knee":
		# The leg on that side gives way behind him.
		var sink=over(t,.04,.26,.52,1.05)*minf(1.,k)
		var go=over(t,.02,.2,.62,1.05)*minf(1.,k)
		var put_=[Vector2(0,-.2*sink),Vector2.ZERO,Vector2.ZERO,.36*sink,0.,0.]
		put_[1+first]=Vector2(0,-.56*go)
		put_[4+first]=.095*go+.05*sin(PI*go)
		return put_
	var n=ALL[name][1]
	if n==0:return [Vector2.ZERO,Vector2.ZERO,Vector2.ZERO,0.,0.,0.]
	var by=Vector2(-ALL[name][3]*s,ALL[name][2])*LONG[name]*k
	# Quick at first, slower and slower; one short step more brings the feet together.
	var u=clampf(t/(span*.9),0.,1.)
	var at=(1.-(1.-u)*(1.-u))*(n+1.)
	var hip=by*minf(at,n+0.)
	var feet=[Vector2.ZERO,Vector2.ZERO]
	var up=[0.,0.]
	for j in n+1:
		if at<=j:break
		var i=first if j%2==0 else 1-first
		var x=smoothstep(0.,1.,minf(1.,at-j))
		feet[i]=feet[i].lerp(by*minf(j+1.5,n+0.),x)
		if at-j<1.:up[i]=(.05+.09*by.length())*sin(PI*(at-j))
	return [hip,feet[0],feet[1],(by.length_squared()*.55+.015)*smoothstep(0.,.17,u)*(1.-smoothstep(.72,1.,u)),up[0],up[1]]

# How fast that takes the body along, metres a second: to its right and behind it, as on a map
# whose top is where it looks.
static func travel(name:String,s:float,t:float,k:=1.)->Vector2:
	if t<0. or t>=ALL[name][0]:return Vector2.ZERO
	var way=(where(name,s,t+1./60.,k)[0]-where(name,s,t,k)[0])*60.
	return Vector2(way.x,-way.y)

# Bends the legs so that the feet are there. was: how the hips were tipped before.
const THIGH:=.42
const SHIN:=.41
static func stand(q:PackedFloat32Array,at:Array,sink:float,was:float,legs:float):
	var low=(at[3]+(THIGH+SHIN)*sink)*legs
	for i in 2:
		var g=F.STEP_L+i*4
		var a=q[g]+was
		var b=a-q[g+2]
		var by=(at[1+i]-at[0])*legs
		var x=THIGH*sin(a)+SHIN*sin(b)+by.y
		var y=THIGH*cos(a)+SHIN*cos(b)-low-at[4+i]*legs
		var d=clampf(sqrt(x*x+y*y),.2,THIGH+SHIN-.0005)
		var bow=acos(clampf((THIGH*THIGH+d*d-SHIN*SHIN)/(2.*THIGH*d),-1.,1.))
		var bent=PI-acos(clampf((THIGH*THIGH+SHIN*SHIN-d*d)/(2.*THIGH*SHIN),-1.,1.))
		q[g]=atan2(x,y)+bow-q[F.PITCH]
		q[g+2]=bent
		q[g+1]+=atan2(by.x*(-1. if i==0 else 1.),y)
		q[g+3]=lerpf(q[g+3],clampf(q[g+2]-q[g]-q[F.PITCH],-.7,.75),legs)

# --- Which one it is --------------------------------------------------------------------

# Where a blow of each kind lands when nobody says: [head, chest, belly, arm, leg].
const ZONES:=["head","chest","belly","arm","leg"]
const LANDS:={"fist":[5.,2.,2.,0.,0.],"kick":[0.,1.,4.,0.,2.],"wood":[4.,2.,.5,2.,.5],"iron":[4.,2.,.5,2.,.5],"point":[.5,3.,4.,.5,0.],"blade":[1.5,3.,1.,3.,.5],
	"shot":[0.,4.,2.,2.,1.6],"arrow":[0.,4.,2.,1.5,1.],"bite":[.5,1.,0.,4.,1.],"claw":[1.,3.,.5,3.,0.],"low":[0.,0.,0.,0.,1.],"ram":[0.,1.,2.,0.,3.],"paw":[1.,3.,0.,3.,0.],"blast":[0.,3.,1.,0.,0.],"":[1.,3.,1.,1.,.5]}

static func lands(kind:String,luck:float)->String:
	var w=LANDS.get(kind,LANDS[""])
	var all=0.
	for x in w:all+=x
	var at=luck*all
	for i in 5:
		at-=w[i]
		if at<0.:return ZONES[i]
	return "chest"

# What each could be: how likely, before what it does and what it did last time are counted in.
# from: "front", "back", "side".
const TABLE:={
	"head":{"front":{"nod":3.,"jolt":1.4},"side":{"jolt":4.,"nod":.5},"back":{"bow":2.4,"arch":1.}},
	"chest":{"front":{"reel":3.,"spin":2.,"twitch":.8},"side":{"spin":2.6,"jolt":1.,"twitch":.8},"back":{"arch":3.,"spin":.8,"twitch":.5}},
	"belly":{"front":{"fold":4.,"reel":.8},"side":{"fold":2.,"spin":1.4},"back":{"arch":2.5,"spin":.6}},
	"arm":{"front":{"spin":3.,"twitch":1.,"reel":.9,"jolt":.8},"side":{"spin":3.,"twitch":1.,"jolt":1.4},"back":{"spin":2.5,"arch":1.}},
	"leg":{"front":{"knee":4.,"fold":.5},"side":{"knee":4.,"twitch":.4},"back":{"knee":4.}}}

# One of {name: how likely}, seldom the one it was last, less often the one before that.
static func pick(could:Dictionary,last:Array,dice:RandomNumberGenerator)->String:
	for i in mini(2,last.size()):
		if could.has(last[i]):could[last[i]]*=[.06,.4][i]
	var all=0.
	for n in could:all+=could[n]
	var at=dice.randf()*all
	var name=could.keys().back()
	for n in could:
		at-=could[n]
		if at<0.:
			name=n
			break
	last.push_front(name)
	if last.size()>3:last.pop_back()
	return name

# Of the clips in life/limbs.gd. way as below, hard for its own weight, runs: faster than it trots.
static func beast(way:float,hard:float,runs:bool,last:Array,dice:RandomNumberGenerator)->String:
	way=wrapf(way,-PI,PI)
	var s="_l" if way<0. else "_r"
	var could={}
	if runs:could={"stumble":3.,"swerve"+s:1.5+(2. if absf(way) >.8 and absf(way)<2.3 else 0.)}
	elif absf(way)>2.3:could={"hurt_f":3.,"hurt"+s:.7}
	elif absf(way)<.8:could={"hurt_b":3.,"hurt"+s:.7}
	else:could={"hurt"+s:3.,"hurt_b":.5}
	if hard>.45 and not runs:could["buckle"+s]=4.*(hard-.3)
	return pick(could,last,dice)

# hit: {"half": 1 its left arm or leg, -1 the right, "blocked": he who struck stands in its way, "way": angle between where it faces and where the blow drives it (0 ahead, PI back, minus to
# its left), "hard": 0..1, "kind", "at": a zone or "", "over": from above}. body: {"pace": 0..1 how fast
# it was going ahead, "hurt": 0..1, "heavy": 1 for an ordinary one}. last: the ones before, newest
# first; it is written on. Gives [name, side, how much].
static func choose(hit:Dictionary,body:Dictionary,last:Array,dice:RandomNumberGenerator)->Array:
	var way=wrapf(hit.get("way",PI),-PI,PI)
	var from="front" if absf(way)>2.2 else ("back" if absf(way)<.95 else "side")
	var hard=clampf(hit.get("hard",.5)/maxf(.4,body.get("heavy",1.)),0.,1.)
	var zone=hit.get("at","")
	if zone=="":zone=lands(hit.get("kind",""),dice.randf())
	var could:Dictionary=TABLE[zone][from].duplicate()
	if hit.get("over",false) and zone=="head":could.bow=6.
	if hard<.3:
		could.twitch=could.get("twitch",0.)+3.*(1.-hard/.3)+.6
		for n in ["fold","knee","bow"]:
			if could.has(n):could[n]*=.4
	if hard>.6:
		var more=(hard-.6)/.4
		could.erase("twitch")
		if from=="front":could.stagger=4.*more
		elif from=="back":could.lurch=5.*more
		else:could.knee=could.get("knee",0.)+1.2*more
	var pace=body.get("pace",0.)
	if pace>.45:
		# At a run it is thrown off its stride, not off its feet.
		could.trip=4.5*pace*(.4+hard)
		for n in ["reel","fold","stagger"]:
			if could.has(n):could[n]*=.5
		if hit.get("blocked",false):could.erase("trip")
	var hurt=body.get("hurt",0.)
	if hurt>.5:could.knee=could.get("knee",0.)+2.*(hurt-.5)
	var name=pick(could,last,dice)
	var s=-signf(way) if from=="side" else (1. if dice.randf()<.5 else -1.)
	# From the side it goes where it is driven; straight on, the arm or leg that was hit goes first.
	if from!="side":
		if absf(sin(way))>.22:s=-signf(way)
		elif hit.get("half",0.)!=0.:s=hit.half
	return [name,s,lerpf(.62,1.18,hard)*dice.randf_range(.92,1.08)]
