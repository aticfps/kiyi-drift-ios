extends RefCounted
# How a person moves: fills the joint angles of life/figure.gd from what the body is doing.
# He walks by a recorded stride and runs by measured joint angles; walking, a foot that carries
# him stays where it was put down. On a slope each foot goes to the ground that is under it.
const F=preload("res://life/figure.gd")
const Hurts=preload("res://life/hurts.gd")
const Scramble=preload("res://drive/scramble.gd")
const Staged=preload("res://life/staged.gd")

# What the body is doing, set by whoever moves it.
var speed:=0.
# Strides since the start; whole numbers are a left heel on the ground.
var stride:=0.
# How much of that came with the last step of the physics, and where in it the picture is.
var fresh:=0.
var phase:=0.
# Height of the ground at a place of the world, or nothing where it is level (a floor).
var ground:=Callable()
# How it rises ahead of him, and how far the hip is down so that the lower foot reaches it.
var steep:=0.
var drop:=0.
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
# Where the noose is on its round, and how far it has come up from his side (0) over his head (1).
var whirl:=0.
var aloft:=0.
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
# How he stands when nothing is asked of him: his own ways (names of EASE) and which is on now.
var ways:=["ease","pockets","folded","hip","wide"]
var pose_:="ease"
var other:=false
var stood:=0.
var who_:=0
# Gathering speed and braking, turning, a blow just taken: worked out in tick().
var push:=0.
var bank:=0.
var spin:=0.
# Blows he has taken and not yet got over: [which of life/hurts.gd, side, how much, seconds since].
var blows:=[]
var struck_by:=[]
# Being struck again and again throws him less each time.
var sore:=0.
var luck:=RandomNumberGenerator.new()
var was_speed:=0.
var was_yaw:=NAN
var shuffled:=0.
# What he is getting over (drive/scramble.gd).
var over:={}
# A movement that fits a thing (life/staged.gd): {"play", "t", "w": how far it has taken over,
# "frame": the thing in the world, "spots"}. Empty without one.
var stage:={}
# Each palm at a place of the world while he does something else: [where, how firmly].
var grips:=[[Vector3.ZERO,0.,0.],[Vector3.ZERO,0.,0.]]
# What the back does meanwhile: bent forward, turned, leaning over, the head down.
var heave:=PackedFloat32Array([0.,0.,0.,0.])
# How far his weight goes over feet that stay where they are, in the world.
var lunge:=Vector3.ZERO
# One foot this far before, the other as far behind.
var brace:=0.
# While his hands are at something his soles stay where they stand and he takes real steps: asked
# for by whoever moves him about without walking. Each sole: {"at", "yaw", "t": 1 on the ground,
# "from", "turned"}.
var treads:=false
var soles:=[]
var tread_w:=0.
var trod:=Vector3.ZERO
var sunk:=0.
const HIT:=.62

var figure
# How far each stance and gesture has taken over.
var weight={"ladder":0.,"go":0.,"turn":0.,"kneel":0.,"sit":0.,"lie":0.,"fall":0.,"winded":0.,"hold":0.,"hug":0.,"act":0.,"warm":0.,"load":0.,"swim":0.,"aim":0.,"fish":0.,"low":0.,"ease":0.}
var last_gesture:=""
const BOTH:=["chop","hew","dig","mow","rake","buzz"]

func _init(to):
	figure=to

# 0 walking at ease, 1 in haste or running.
static func hurry(v:float)->float:
	return smoothstep(1.6,2.1,v)

# Metres covered by one stride (two steps) at this speed.
static func stride_length(v:float)->float:
	return lerpf(.6+.52*v,lerpf(.55+.62*v,1.05+.44*v,smoothstep(2.6,3.4,v)),hurry(v))

# The same for him, here: shorter on a slope.
func stride_metres()->float:
	return (long if long>0. else stride_length(speed))/(1.+lerpf(1.1,.7,hurry(speed))*absf(steep))

# Moves on by so much in one step of the physics.
func travel(v:float,dt:float):
	speed=v if v>.12 else 0.
	fresh=speed*dt/stride_metres()
	stride+=fresh

# His own gait, always the same for the same number; the old go bent and short.
func manner(of:int,old:=false,woman:=false):
	var k=func(n:int)->float:return float(hash(of*31+n)&1023)/1023.
	who_=of
	if old:ways=["","ease","hip"]
	elif woman:ways=["hip","ease","folded","pockets"]
	arms=lerpf(.7,1.25,k.call(1))*(.75 if old else 1.)
	roll=lerpf(.6,1.7,k.call(2))*(1.25 if woman else 1.)
	stoop_of=(lerpf(.6,1.,k.call(3)) if old else maxf(0.,k.call(3)-.7))
	shuffle=lerpf(.35,.65,k.call(4)) if old else 0.

# Struck from a place, 0..1 how hard; with what and where: see Hurts.LANDS. half: 1 his left arm or
# leg, -1 the right.
func struck(from:Vector2,hard:=.6,kind:="",where:="",half:=0.):
	if figure.node==null or not figure.node.is_inside_tree():return
	var at=figure.node.global_position
	var b=figure.node.global_transform.basis
	var to=Vector2(at.x,at.z)-from
	flinch(atan2(to.dot(Vector2(b.x.x,b.x.z)),-to.dot(Vector2(b.z.x,b.z.z))),hard,kind,where,half)

# way: which way it drives him: 0 ahead, PI back, minus to his left.
func flinch(way:float,hard:=.6,kind:="",where:="",half:=0.):
	hard/=1.+1.3*sore
	sore=minf(2.,sore+.45)
	var hit={"way":way,"hard":hard,"kind":kind,"at":where,"blocked":absf(way)>1.9}
	if half!=0.:hit.half=half
	# One that comes on top of another shakes him, but does not start him off anew.
	if not blows.is_empty() and blows.back()[3]<.38:
		if blows.size()<3:blows.append(["twitch",1. if way<0. else -1.,.75,0.])
		return
	var how=Hurts.choose(hit,{"pace":smoothstep(2.6,4.6,speed)},struck_by,luck)
	blows.append([how[0],how[1],how[2],0.])
	if blows.size()>3:blows.pop_front()

# Where his feet take him while he staggers, metres a second in the world. Not while he walks: then
# he keeps his own steps.
func carried()->Vector2:
	var sum=Vector2.ZERO
	if blows.is_empty() or figure.node==null or not figure.node.is_inside_tree():return sum
	var on=on_feet()
	for h in blows:sum+=Hurts.travel(h[0],h[1],h[3],h[2]*on)
	var b=figure.node.global_transform.basis
	return Vector2(b.x.x,b.x.z)*sum.x+Vector2(b.z.x,b.z.z)*sum.y

func on_feet()->float:
	return (1.-weight.go)*(1.-weight.low)*(1.-minf(1.,weight.kneel+weight.sit+weight.lie+weight.fall+weight.swim+weight.ladder))

# How each gun moves who fires it: the barrel up, the gun back, the shoulder back, the body
# leaning away, a step back, seconds until it is quiet again.
const KICK:={"pistol":[.24,.035,.05,.05,0.,.20],"revolver":[.38,.05,.09,.08,.04,.30],"smg":[.05,.022,.05,.04,0.,.13],"carbine":[.055,.035,.09,.07,.05,.19],
	"rifle":[.13,.075,.22,.17,.16,.40],"shotgun":[.16,.085,.27,.21,.22,.44],"sawn":[.30,.10,.26,.20,.24,.48]}
var kick_of:=""
var since:=9.
var kicked:=0.
# How far the loading is, 0..1, and in which way it is done (life/blast.gd LOAD).
var filled:=-1.
var fill_way:=""
var fill_w:=0.
# 1 while he expects more: the gun stays up between two shots and only then comes down.
var alert:=0.
# Where the gun is held: [right, up, before him, by the butt (1) or the grip (0), then the
# barrel up, left and tipped over], measured on the chest at rest.
const HOLD:={
	"long":{"aim":[.115,1.475,-.085,1.,0.,0.,0.],"ready":[.135,1.40,-.09,1.,-.52,.34,0.],"carry":[.16,1.10,-.19,0.,-.52,.95,.1],"run":[.17,1.10,-.2,0.,.72,.95,.1],"load":[.13,1.23,-.27,0.,.16,.42,-.25]},
	"sawn":{"aim":[.14,1.24,-.27,0.,.0,.0,0.],"ready":[.14,1.16,-.24,0.,-.45,.3,0.],"carry":[.15,1.08,-.2,0.,-.5,.85,.1],"run":[.17,1.10,-.2,0.,.7,.9,.1],"load":[.12,1.20,-.29,0.,.1,.4,-.2]},
	"hand":{"aim":[.03,1.50,-.52,0.,0.,0.,0.],"ready":[.04,1.24,-.38,0.,-.5,.12,0.],"carry":[.05,1.08,-.27,0.,-.85,.3,0.],"run":[.04,1.20,-.27,0.,-.3,.35,0.],"load":[.05,1.30,-.36,0.,.3,.3,-.3]}}
var held_at:=PackedFloat32Array([.16,1.10,-.19,0.,-.52,.95,.1])
var held_w:=0.
func recoil(id:String,share:=1.):
	# The next one comes on top of what is left of the last.
	kicked=minf(1.5,share+kicked*jolt())
	kick_of=id
	since=0.

func jolt()->float:
	if kick_of=="":return 0.
	var quiet=KICK[kick_of][5]
	return smoothstep(.004,.05,since)*exp(-maxf(0.,since-.05)/quiet*2.6)

# Hands first, then the shoulder, then the back: it travels through him, and comes back a
# little too far.
func late_jolt()->float:
	return smoothstep(.015,.075,since)*exp(-maxf(0.,since-.07)/KICK[kick_of][5]*2.)*kicked
func back_over()->float:
	return -.16*exp(-pow((since-KICK[kick_of][5]*1.5)/(KICK[kick_of][5]*.55),2.))*kicked

func bear_recoil(q,dt:float):
	since+=dt
	if kick_of=="" or since>1.4:return
	var k=KICK[kick_of]
	var late=late_jolt()
	q[F.TWIST]-=k[2]*late
	q[F.LOOK]+=k[2]*.8*late
	q[F.BEND]+=k[3]*(late+.6*back_over())
	q[F.NOD]-=k[3]*.7*late
	q[F.SHRUG]+=.02*late
	q[F.PITCH]+=k[4]*.35*late
	q[F.STEP_R]-=k[4]*late
	q[F.KNEE_L]+=k[4]*.8*late

# The hand that loads, at each share of the time: [share, where it is, how far the barrel is
# tipped up]. The other one keeps holding the gun.
const FILLING:={
	"slide":[[0.,"fore",.0],[.11,"mag",.12],[.16,"mag",.16],[.29,"belt",.14],[.40,"belt",.14],[.54,"mag",.16],[.61,"mag",.12],[.73,"slide",.05],[.82,"slide",.05],[.93,"fore",0.],[1.,"fore",0.]],
	"drum":[[0.,"fore",0.],[.10,"breech",.1],[.17,"breech",.75],[.22,"breech",.75],[.31,"belt",-.1],[.38,"breech",-.35],[.72,"breech",-.35],[.90,"breech",-.05],[.96,"fore",0.],[1.,"fore",0.]],
	"break":[[0.,"fore",0.],[.12,"fore",-.42],[.20,"fore",-.5],[.33,"belt",-.5],[.46,"breech",-.5],[.50,"breech",-.5],[.56,"belt",-.5],[.63,"breech",-.5],[.67,"breech",-.5],[.77,"fore",-.45],[.88,"fore",.06],[1.,"fore",0.]],
	"bolt":[[0.,"grip",0.],[.07,"bolt",.05],[.12,"back",.08],[.27,"belt_r",.05],[.40,"breech",.05],[.46,"breech",.02],[.56,"breech",.05],[.74,"back",.05],[.84,"bolt",0.],[.93,"grip",0.],[1.,"grip",0.]]}

# Puts the gun where it belongs just now and tells each hand what to hold.
func bear_gun(dt:float):
	var f=figure
	if f.gun=="":
		held_w=0.
		if bout_w<=0.:f.gun_w=0.
		return
	var one=f.gun in ["pistol","revolver"]
	var way=HOLD["hand" if one else ("sawn" if f.gun=="sawn" else "long")]
	var fast=smoothstep(2.6,3.4,speed)*(1.-aim)
	var up=maxf(aim,1. if last_gesture=="shoot" and left>0. else 0.)
	var to=way.aim if up>.5 else (way.run if fast>.5 else (way.ready if alert>.5 else way.carry))
	if filled>=0.:to=way.load
	var free_=1.-minf(1.,weight.lie+weight.fall+weight.swim+weight.ladder)
	if last_gesture!="shoot":free_*=1.-weight.act
	if not over.is_empty():free_=0.
	var quick=11. if up>.5 else (7. if filled>=0. or fast>.5 else 4.5)
	if held_w<.02:quick=1000.
	held_w=move_toward(held_w,free_,dt*6.)
	for i in 7:held_at[i]=lerpf(held_at[i],to[i],1.-exp(-dt*quick))
	var now=held_at.duplicate()
	f.left=["fore","fore",0.]
	f.right=["grip","grip",0.]
	f.left_w=1.-sling
	fill_w=move_toward(fill_w,1. if filled>=0. else 0.,dt*7.)
	if filled>=0. and fill_way!="":
		var list=FILLING[fill_way]
		var i=0
		while i<list.size()-2 and filled>list[i+1][0]:i+=1
		var u=smoothstep(0.,1.,inverse_lerp(list[i][0],list[i+1][0],clampf(filled,0.,1.)))
		var hand=[list[i][1],list[i+1][1],u]
		if fill_way=="bolt":f.right=hand
		else:f.left=hand
		now[4]+=lerpf(list[i][2],list[i+1][2],u)
	if kick_of!="" and since<1.4:
		var k=KICK[kick_of]
		var j=jolt()*kicked
		now[4]+=k[0]*(j+back_over())
		now[2]+=k[1]*(j+back_over())
		now[1]+=k[1]*.25*j
		# The bolt is worked with the gun left in the shoulder.
		if f.gun=="rifle" and filled<0. and since>.34 and since<1.2:
			var t=since
			if t<.5:f.right=["grip","bolt",smoothstep(.34,.5,t)]
			elif t<.66:f.right=["bolt","back",smoothstep(.5,.62,t)]
			elif t<.88:f.right=["back","bolt",smoothstep(.72,.86,t)]
			else:f.right=["bolt","grip",smoothstep(.9,1.1,t)]
			now[6]-=.12*smoothstep(.34,.5,t)*(1.-smoothstep(.9,1.15,t))
	f.pose=now
	f.gun_w=smoothstep(0.,1.,held_w)

# --- A blow -------------------------------------------------------------------------------

const Bout=preload("res://life/bout.gd")
# The one under way (a name of Bout.MOVES), whether it met something, and what it began from.
var bout:=""
var met:=false
var began:=[]
# Seconds he still stands ready for the next, how far that has taken over, and where all of it is now.
var ready_for:=0.
var bout_w:=0.
var bout_now:=[]
var kicks:=[]
var bent:=Bout.STAND.duplicate()
# No two blows are quite alike: a little to the side, higher or lower.
var uneven:=Vector3.ZERO

# low: at one that lies on the ground, 0..1.
var deep:=0.
# room: how much of his arms he can use, less when the other is close.
var room:=1.
func blow(move:String,off:=Vector3.ZERO,low_:=0.,room_:=1.):
	room=room_
	deep=low_
	bout=move
	met=false
	stroke=0.
	uneven=off
	ready_for=2.6
	began=[]
	# Whatever his hands were at gives way.
	left=0.

# id: what he strikes with, "fist" for nothing.
func bear_blow(dt:float,q):
	var f=figure
	var id:String=f.blade if f.blade!="" else "fist"
	if f.gun!="":
		bout=""
		ready_for=0.
		f.hip=Vector2.ZERO
		f.hands=[]
		return
	if bout!="" and (Bout.MOVES[bout].get("hold","")=="")!=(f.blade==""):bout=""
	ready_for=maxf(0.,ready_for-dt)
	var free_=1. if bout!="" or ready_for>0. else 0.
	if not over.is_empty() or stance in ["fall","lie","swim","sit"] or rung>=0. or last_gesture!="" and left>0.:free_=0.
	if fast_legs()>.5 and bout=="":free_=0.
	bout_w=move_toward(bout_w,free_,dt*(9. if bout!="" else 3.2))
	if bout_w<=.001:
		bout_now=[]
		kicks=[]
		f.hands=[]
		f.hip=Vector2.ZERO
		if f.blade!="":f.gun_w=0.
		return
	var breath=.008*sin(clock*2.3)
	var home
	if id=="fist":home=[Bout.FISTS[0]+Vector3(0.,breath,0.),Bout.FISTS[1]+Vector3(0.,breath,0.)]
	else:
		home=Bout.row(Bout.GUARD[Bout.stance(id)])
		home.origin.y+=breath
	if not bout_now.is_empty() and (bout_now[0] is Array)!=(id=="fist"):
		bout_now=[]
		began=[]
	if bout_now.is_empty():
		# Out of the hand that was hanging; the fists come from there as well.
		bout_now=[home,Bout.STAND.duplicate()]
		if id!="fist":
			bout_now[0]=f.gun_at
			bout_w=maxf(bout_w,.6)
	if bout!="":
		if began.is_empty():began=[bout_now[0],bout_now[1]]
		var m=Bout.moment(bout,stroke,began,home,Bout.through(id,bout) if met else 1.)
		var k=1.
		if deep>0.:
			var down=deep*smoothstep(Bout.at(bout)*.5,Bout.at(bout),stroke)*(1.-smoothstep(.7,1.,stroke))
			if m[0] is Array:for i in 2:m[0][i].y-=.5*down
			else:m[0]=Transform3D(Basis(Vector3.RIGHT,-.45*down)*m[0].basis,m[0].origin-Vector3(0.,.42*down,0.))
			m[1]=m[1].duplicate()
			m[1][1]-=.42*down
			m[1][4]+=.14*down
		if m[0] is Array:
			var side=0 if bout in ["cross","hook"] else 1
			if bout!="kick":m[0][side]+=uneven*k*smoothstep(0.,.3,stroke)*(1.-smoothstep(.7,1.,stroke))
		else:m[0].origin+=uneven*smoothstep(0.,.3,stroke)*(1.-smoothstep(.7,1.,stroke))
		bout_now=[m[0],m[1]]
		f.stretch=m[3]*lerpf(1.,room,smoothstep(Bout.at(bout)*.62,Bout.at(bout),stroke))
		kicks=m[2]
		if stroke>=.995:
			bout=""
			kicks=[]
	else:
		var k=1.-exp(-dt*9.)
		f.stretch*=1.-k
		bout_now=[Bout.mix(bout_now[0],home,k),Bout.body(bout_now[1],Bout.STAND,k)]
	bent=bout_now[1]
	var w=smoothstep(0.,1.,bout_w)
	f.gun_w=w
	f.left_w=1.-sling
	if id=="fist":f.hands=bout_now[0]
	else:
		f.hands=[]
		f.blade_to=bout_now[0]
	# The trunk follows wherever he goes; the feet only where he stands.
	q[F.TWIST]=lerpf(q[F.TWIST],bent[0],w)
	q[F.BEND]=lerpf(q[F.BEND],bent[1]-.1*weary,w)
	q[F.LEAN]=lerpf(q[F.LEAN],bent[2],w)
	# His eyes stay on the mark.
	q[F.LOOK]=lerpf(q[F.LOOK],-bent[0]*.72,w)
	q[F.NOD]=lerpf(q[F.NOD],-bent[1]*.62-.06,w)
	q[F.TILT]=lerpf(q[F.TILT],-bent[2]*.5,w)
	if id!="fist" and not Bout.WAYS[id].has("left"):
		# The free arm keeps the balance.
		q[F.SWING_L]=lerpf(q[F.SWING_L],.42-.55*bent[0],w)
		q[F.OUT_L]=lerpf(q[F.OUT_L],.22+.35*absf(bent[0]),w)
		q[F.ELBOW_L]=lerpf(q[F.ELBOW_L],1.75-.4*absf(bent[0]),w)
		q[F.IN_L]=lerpf(q[F.IN_L],.35,w)
	var on=w*(1.-weight.go)*(1.-weight.kneel)*(1.-weight.low*.6)
	f.hip=Vector2(bent[3],bent[4])*on
	if on>.002:
		for s in 2:
			var a=F.STEP_L+s*4
			var to=bent[5+s]-bent[3]
			var high=THIGH+SHANK-.004-bent[4]
			var far=minf(THIGH+SHANK-.004,sqrt(to*to+high*high))
			var knee=2.*acos(clampf(far/(THIGH+SHANK),-1.,1.))
			var up=atan2(to,high)+knee*.5
			q[a]=lerpf(q[a],up,on)
			q[a+2]=lerpf(q[a+2],knee,on)
			q[a+1]=lerpf(q[a+1],.09,on)
	if not kicks.is_empty():
		var k=w*kicks[2]
		q[F.STEP_R]=lerpf(q[F.STEP_R],kicks[0],k)
		q[F.KNEE_R]=lerpf(q[F.KNEE_R],kicks[1],k)
		q[F.WIDE_R]=lerpf(q[F.WIDE_R],.02,k)
	flat(q)
	if not kicks.is_empty():q[F.ANKLE_R]=lerpf(q[F.ANKLE_R],.12,kicks[2]*w)

func fast_legs()->float:return smoothstep(2.6,3.4,speed)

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
	steep=0.
	drop=0.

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
		"ease":return 1. if resting() else 0.
		"warm":return warming if stance=="sit" else 0.
	return 0.

# share: how far the picture is between the last two steps of the physics.
func tick(dt:float,share:=1.):
	clock+=dt
	phase=stride-fresh*(1.-share)
	left=maxf(0.,left-dt)
	if gesture!="":last_gesture=gesture
	if left<=0.:gesture=""
	sway(dt)
	settle_down(dt)
	for k in weight:
		weight[k]=lerpf(weight[k],target(k),1.-exp(-dt*(9. if k in ["act","aim","turn"] else (14. if k=="go" else (3.2 if k in ["lie","sit"] else (2.6 if k=="ease" and stood>0. else 6.))))))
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
		if run>.0 and weight.go>.9:floor_lift=lerpf(-1.,-.062-.042*cos(TAU*2.*(phase-.15)),run)
	lean(q)
	bear(q)
	if weight.low>.002:stoop(q,weight.low)
	for k in ["kneel","sit","lie","fall","swim"]:
		if weight[k]>.002:blend(q,call(k),weight[k])
	if weight.ladder>.002:blend(q,ladder(),weight.ladder)
	hands(q)
	bear_gun(dt)
	if figure.gun!="":with_gun(q)
	bear_blow(dt,q)
	bear_recoil(q,dt)
	# Long handles are held with both hands while they swing.
	figure.both=weight.act if over.is_empty() and stance!="fall" and last_gesture in BOTH else 0.
	if not over.is_empty():
		cross(q)
		return
	# Up a slope he leans into it, down one back.
	q[F.BEND]-=.38*clampf(steep,-.5,.5)*weight.go
	q[F.NOD]+=.38*clampf(steep,-.5,.5)*weight.go
	q[F.BEND]-=heave[0]
	q[F.TWIST]+=heave[1]
	q[F.LEAN]+=heave[2]
	q[F.NOD]+=.6*heave[0]-heave[3]
	q[F.LOOK]-=.7*heave[1]
	figure.bend(q)
	plant(dt,maxf(-figure.lowest(),floor_lift)+q[F.LIFT])
	tread(dt)
	if (lunge!=Vector3.ZERO or brace>0.) and stage.is_empty():throw_weight(lunge,brace)
	if not stage.is_empty():play(q)
	elif grips[0][1]+grips[1][1]>.002 or leant.length()>.002:hold_on(dt)
	else:leant=Vector3.ZERO
	figure.send()

# One foot after the other to where the legs would have them, the other one still meanwhile.
const SPACE:=.15
func tread(dt:float):
	var node=figure.node
	# play() keeps count of them itself.
	if not stage.is_empty():return
	if not treads and tread_w<=0. or node==null or not node.is_inside_tree() or stance!="" or not over.is_empty():
		tread_w=0.
		sunk=0.
		soles=[]
		return
	var body=node.get_global_transform_interpolated()
	var yaw=body.basis.get_euler().y
	var rest=[]
	for s in 2:rest.append(body*figure.at[F.FOOT_L+s])
	# Put down somewhere else he stands there anew.
	if not soles.is_empty() and Vector2(body.origin.x-trod.x,body.origin.z-trod.z).length()>.5:soles=[]
	if soles.is_empty():
		for s in 2:soles.append({"at":rest[s],"yaw":yaw,"t":1.,"from":rest[s],"turned":yaw})
		trod=body.origin
	var going=(body.origin-trod)/dt if dt>.0001 else Vector3.ZERO
	trod=body.origin
	going.y=0.
	if going.length()>6.:going=Vector3.ZERO
	var calm=going.length()<.08
	# Whoever walks off does it with his own gait.
	var walks=speed>.05
	var off=[0.,0.]
	for s in 2:
		var o=soles[s]
		off[s]=Vector2(o.at.x-rest[s].x,o.at.z-rest[s].z).length()+.22*absf(wrapf(yaw-o.yaw,-PI,PI))
	if not walks and soles[0].t>=1. and soles[1].t>=1.:
		var s=0 if off[0]>off[1] else 1
		if off[s]>(.035 if calm else lerpf(SPACE,.09,weight.low)):
			soles[s].t=0.
			soles[s].from=soles[s].at
			soles[s].turned=soles[s].yaw
	var settled=off[0]<.05 and off[1]<.05 and soles[0].t>=1. and soles[1].t>=1.
	tread_w=1. if treads and not walks else move_toward(tread_w,0.,dt*(9. if walks else (7. if settled else 0.)))
	var low=0.
	var at_=[]
	for s in 2:
		var o=soles[s]
		if o.t<1.:
			o.t=minf(1.,o.t+dt*lerpf(3.6,9.,clampf((going.length()-.4)/2.2,0.,1.)))
			var u=smoothstep(0.,1.,o.t)
			# It comes down ahead of him by what he will have gone on by then, and half a step.
			var to=rest[s]+(going*(.09+.1*(1.-o.t))).limit_length(lerpf(.3,.06,weight.low))
			o.at=o.from.lerp(to,u)
			o.yaw=lerp_angle(o.turned,yaw,u)
		var p:Vector3=body.affine_inverse()*o.at
		p.y=figure.at[F.FOOT_L+s].y+(.075*sin(PI*o.t) if o.t<1. else 0.)
		p=figure.at[F.FOOT_L+s].lerp(p,tread_w)
		at_.append(p)
		# Legs apart, the hips come down.
		var hip=figure.at[F.THIGH_L+s]
		var flat_=Vector2(p.x-hip.x,p.z-hip.z).length()
		low=maxf(low,hip.y-p.y-sqrt(maxf(.04,(THIGH+SHANK-.006)*(THIGH+SHANK-.006)-flat_*flat_)))
	sunk=lerpf(sunk,low,1.-exp(-dt*14.))
	for b in figure.at.size():figure.at[b].y-=sunk
	for s in 2:figure.leg(s,at_[s],Quaternion(Vector3.UP,wrapf(soles[s].yaw-yaw,-PI,PI)*tread_w),1.)

# --- Fitting a thing ---------------------------------------------------------------------

# Shoulder to fist, the arm stretched.
const ARM:=.645
func throw_weight(to:Vector3,split:float):
	if figure.node==null or not figure.node.is_inside_tree():return
	var by=figure.node.get_global_transform_interpolated().basis.inverse()*to
	by.y-=.12*Vector2(by.x,by.z).length()+.2*split
	var foot=[figure.at[F.FOOT_L],figure.at[F.FOOT_L+1]]
	for b in figure.at.size():figure.at[b]+=by
	for s in 2:figure.leg(s,foot[s]+Vector3(0.,.25*split*(1.-split/.17),-split if s==0 else split),Quaternion.IDENTITY,1.)

const NEAR:=[Vector3(-.3,-.95,-.05),Vector3(.3,-.95,-.05)]
const POLE:=[Vector3(-.75,-.7,.3),Vector3(.75,-.7,.3)]
# At a door the elbow hangs down and back, also with the hand close to him.
const HANGS:=[Vector3(-.3,-1.,.7),Vector3(.3,-1.,.7)]
var leant:=Vector3.ZERO
func hold_on(dt:float):
	if figure.node==null or not figure.node.is_inside_tree():return
	var own=figure.node.get_global_transform_interpolated().affine_inverse()
	# What is a little too far he leans to, over his feet; what is much too far he does not hold.
	var far=[0.,0.]
	var way=Vector3.ZERO
	for s in 2:
		if grips[s][1]>.002:
			var d:Vector3=own*grips[s][0]-figure.at[F.ARM_L+s]
			far[s]=d.length()-ARM
			way+=d.normalized()*clampf(far[s]+.02,0.,.24)*grips[s][1]
	way.y=clampf(way.y,-.04,0.)
	# He leans over and comes back, both in his own time.
	leant=leant.lerp(own.basis.inverse()*way.limit_length(.26),1.-exp(-dt*11.))
	if leant.length()>.002:
		throw_weight(leant,0.)
		for s in 2:if grips[s][1]>.002:far[s]=(own*grips[s][0]-figure.at[F.ARM_L+s]).length()-ARM
	for s in 2:
		grips[s][2]=grips[s][1]*(1.-smoothstep(.005,.12,far[s]))*smoothstep(.1,.2,far[s]+ARM) if grips[s][1]>.002 else 0.
		if grips[s][2]>.002:
			figure.arm(s,own*grips[s][0],HANGS[s],grips[s][2])
			figure.follow(s)
	if grips[1][1]>.002:figure.hang()

func play(q):
	if figure.node==null or not figure.node.is_inside_tree():return
	var w:float=stage.w
	if stage.get("begins",false) and stage.t<=0.:
		# Where his feet are on the last of his way.
		if speed>0. or not stage.has("feet"):
			var node=figure.node.get_global_transform_interpolated()
			stage.feet=[node*figure.at[F.FOOT_L],node*figure.at[F.FOOT_R]]
		else:
			var back=figure.node.get_global_transform_interpolated().affine_inverse()
			for i in 2:figure.leg(i,back*stage.feet[i],Quaternion.IDENTITY,1.)
		return
	var was_turn=figure.turn.duplicate()
	var was_at=figure.at.duplicate()
	var p=stage.play
	var t:float=stage.t
	var own=figure.node.get_global_transform_interpolated().affine_inverse()*stage.frame
	var s=F.stand()
	for k in [F.SWING_L,F.SWING_R]:
		for i in 4:s[k+i]=q[k+i]
	for k in [F.STEP_L,F.STEP_R]:
		s[k]=.55
		s[k+2]=.95
	for a in p.turns:s[a]=Staged.at(p.turns[a],t)
	var gun=figure.gun_w
	figure.gun_w=0.
	figure.bend(s)
	figure.gun_w=gun
	# As the thing stands, or upright on his own feet.
	var tipped=own.basis.orthonormalized()
	var level=Basis(Vector3.UP,atan2(-tipped.x.z,tipped.x.x))
	var all=Basis(level.get_rotation_quaternion().slerp(tipped.get_rotation_quaternion(),clampf(Staged.at(p.tilt,t),0.,1.)))
	all=all*Basis(Vector3.UP,Staged.at(p.yaw,t))
	var hip=own*Staged.at(p.hip,t)
	var from=figure.at[F.HIP]
	for b in F.BONES:
		figure.turn[b]=all*figure.turn[b]
		figure.at[b]=hip+all*(figure.at[b]-from)
	if stage.get("begins",false) and not stage.has("from"):
		take_up(own)
		p=stage.play
	var goals=[]
	for i in 2:
		var sole=Staged.step(p.feet[i],t)
		var goal=own*sole
		if ground.is_valid():
			# On the ground it is the ground that counts, not the thing.
			var there=figure.node.get_global_transform_interpolated()*goal
			var on=1.-smoothstep(.12,.4,sole.y)
			goal.y+=(ground.call(Vector2(there.x,there.z))+sole.y-there.y)*on
		goal+=Vector3.UP*ANKLE_AT
		goals.append(goal)
		figure.leg(i,goal,Quaternion.IDENTITY,1.)
		figure.turn[F.FOOT_L+i]=all*Basis(Vector3.RIGHT,-.25*smoothstep(0.,.12,sole.y-Staged.step(p.feet[i],t+.05).y))
	# Within the walls the elbows stay with him.
	var tight=smoothstep(.75,.5,absf(Staged.at(p.hip,t).x))
	for i in 2:
		var h=Staged.hand(p.hands[i],t,stage.spots)
		if h[1]>.002:figure.arm(i,own*h[0],POLE[i].lerp(NEAR[i],tight),h[1])
		figure.follow(i)
	if w<.998:
		figure.mix(was_turn,was_at[F.HIP],w)
		# His soles do not glide from the one to the other.
		for i in 2:figure.leg(i,goals[i],Quaternion.IDENTITY,1.)
	figure.hang()
	soles=[]
	if not stage.get("begins",false):
		# From here on he stands as he was left, and sets his feet right.
		var node=figure.node.get_global_transform_interpolated()
		var yaw=node.basis.get_euler().y
		for i in 2:
			var there=node*goals[i]
			soles.append({"at":there,"yaw":yaw,"t":1.,"from":there,"turned":yaw})
		trod=node.origin
		tread_w=1.

# The first step goes from where his feet are, not from where they were thought to be. One that
# is in the air comes down first.
func take_up(own:Transform3D):
	var node=figure.node.get_global_transform_interpolated().affine_inverse()
	var at=[node*stage.feet[0],node*stage.feet[1]] if stage.has("feet") else [figure.at[F.FOOT_L],figure.at[F.FOOT_R]]
	var into=own.affine_inverse()
	stage.play=stage.play.duplicate(true)
	stage.from=true
	for i in 2:
		var is_=into*(at[i]-Vector3.UP*ANKLE_AT)
		var track=stage.play.feet[i]
		var meant:Vector3=track[0][1]
		var off=Vector3(is_.x-meant.x,0.,is_.z-meant.z).limit_length(.42)
		var high=maxf(0.,at[i].y-minf(at[0].y,at[1].y))
		var here=meant+off
		if high<.03:
			track[0][1]=here
			track[1][1]=here
		else:
			track[0][1]=here+Vector3.UP*high
			track.insert(1,[minf(.13,track[1][0]*.7),meant+off*.35,0.])
			track[2][1]=meant+off*.35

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
const LEG:=THIGH+SHANK-.006

# How much of a stride a walking foot is down.
const DOWN:=.6
# One stride of a man walking at ease, as it was recorded (Quaternius, Universal Animation
# Library, CC0). TIP: how far the foot is tipped, toes up, at every fortieth of a stride from
# the left heel on. FORTH and UP: how far the free foot has come, and what it is lifted, at
# every sixteenth of its way; it leaves and meets the ground going back with it. CALM: metres of that stride.
const TIP:=[.457,.409,.296,.161,.047,0.,0.,0.,0.,-.009,-.033,-.069,-.115,-.166,-.221,-.276,-.327,-.373,-.409,-.433,-.442,-.455,-.501,-.587,
	-.721,-.91,-1.108,-1.262,-1.373,-1.44,-1.462,-1.383,-1.178,-.891,-.57,-.261,-.002,.199,.342,.428,.457]
const FORTH:=[0.,-.03,0.,.075,.17,.272,.38,.488,.592,.69,.78,.858,.923,.976,1.016,1.036,1.]
const UP:=[0.,.036,.062,.082,.094,.098,.096,.09,.081,.07,.059,.048,.038,.028,.019,.01,0.]
const CALM:=1.306
# The run and the haste before it, by measured angles of hip, knee and ankle: degrees at every
# tenth of a stride, from heel strike.
const HASTE:=[[30.,25.,14.,3.,-6.,-11.,-4.,14.,28.,33.],[5.,17.,15.,8.,5.,11.,35.,60.,50.,18.],[0.,-4.,4.,8.,11.,8.,-15.,-10.,0.,2.]]
const RUN:=[[36.,30.,14.,0.,-12.,-6.,14.,38.,50.,46.],[16.,36.,38.,25.,18.,44.,84.,100.,84.,40.],[4.,16.,22.,6.,-20.,-20.,-8.,0.,3.,5.]]

static func between(table:Array,x:float)->float:
	var p=clampf(x,0.,1.)*(table.size()-1)
	var i=mini(int(p),table.size()-2)
	return lerpf(table[i],table[i+1],p-i)

static func along(table:Array,x:float)->float:
	var p=fposmod(x,1.)*10.
	var i=int(p)
	var t=p-i
	var a=table[(i+9)%10]
	var b=table[i%10]
	var c=table[(i+1)%10]
	var d=table[(i+2)%10]
	return deg_to_rad(b+.5*t*(c-a+t*(2.*a-5.*b+4.*c-d+t*(3.*(b-c)+d-a))))

# The ankle over a foot that is tipped by tilt (toes up) and touches at its heel or its toes.
static func roll_over(at:float,tilt:float)->Vector3:
	var on=HEEL if tilt>0. else TOE
	var c=cos(tilt)
	var s=sin(tilt)
	return Vector3(at+on-(on*c+ANKLE_AT*s),ANKLE_AT*c-on*s,tilt)

# Where the ankle is at x of its stride, the foot coming down at 0: [before the hip, above the
# ground, toes up]. size: metres of the stride.
func foot(x:float,size:float)->Vector3:
	var lead=size*(DOWN*.5-.046)
	var heel=(1.-shuffle)*smoothstep(.3,1.2,size)
	var toes=(1.-.55*shuffle)*smoothstep(.15,1.,size)
	var tip=between(TIP,x)
	tip*=heel if tip>0. else toes
	if x<DOWN:return roll_over(lead-size*x,tip)
	var u=(x-DOWN)/(1.-DOWN)
	# Uphill the toes come up in time, so that they do not scrape over the slope.
	if tip<0.:tip*=lerpf(1.,.4,clampf(steep*3.,0.,1.)*smoothstep(0.,.4,u))
	var a=roll_over(lead-size*DOWN,TIP[24]*toes)
	var b=roll_over(lead,TIP[0]*heel)
	var up=sin(PI*u)
	var lift=between(UP,u)*(1.-.7*shuffle)*smoothstep(.1,1.2,size)+.28*wade*up*up
	return Vector3(lerpf(a.x,b.x,between(FORTH,u)),lerpf(a.y,b.y,u)+lift,tip)

# The hip above the ground: lowest when a foot lands far ahead, as low as that leg needs it,
# highest when he passes over the other.
func high(x:float,size:float)->float:
	var a=foot(0.,size)
	var reach_=(THIGH+SHANK)*.997
	var least=minf(lerpf(HIP_AT-.012,.883,minf(1.,size/CALM)),sqrt(maxf(.09,reach_*reach_-a.x*a.x))+a.y-.002)
	return lerpf(least,HIP_AT-.01,.5-.5*cos(TAU*2.*x))-.03*shuffle-.2*weight.low

func walk(q):
	var w=hurry(speed)
	if w<1.:stroll(q)
	if w<=0.:return
	var s=F.stand()
	dash(s)
	if w<1.:blend(q,s,w)
	else:for i in F.COUNT:q[i]=s[i]

func stroll(q):
	var size=stride_metres()
	var x0=fposmod(phase,1.)
	var hip=high(x0,size)
	var k0=minf(1.2,size/CALM)
	var c=cos(TAU*x0)*k0
	var s=sin(TAU*x0)*k0
	var twice=(.015*cos(TAU*2.*x0)-.009*sin(TAU*2.*x0))*k0
	q[F.PITCH]=-.12*wade
	for side in 2:
		var bad=limp*(-1. if side==0 else 1.)>.1
		var x=fposmod(phase+side*.5,1.)
		var a=foot(x,size)
		# A bad leg is swung round stiff.
		if bad and x>=DOWN:a.y-=.04*absf(limp)
		# Hip and knee so that the ankle comes there.
		var one=1. if side==0 else -1.
		var down=hip-one*.09*.042*c*roll-a.y
		var far=clampf(sqrt(a.x*a.x+down*down),.3,THIGH+SHANK-.0006)
		var knee=PI-acos(clampf((THIGH*THIGH+SHANK*SHANK-far*far)/(2.*THIGH*SHANK),-1.,1.))
		var up=atan2(a.x,down)+acos(clampf((THIGH*THIGH+far*far-SHANK*SHANK)/(2.*THIGH*far),-1.,1.))
		var k=F.STEP_L+side*4
		# The bones do not lie quite straight in the body at rest.
		up-=.0095
		knee-=.067
		q[k]=up-q[F.PITCH]
		q[k+1]=.012+one*(.059*c-.016*s)*roll
		q[k+2]=knee
		q[k+3]=clampf(a.z+knee-up,-1.1,.8)
		var arm=F.SWING_L+side*4
		q[arm]=-.05-one*(.19*c+.03*s)*arms
		q[arm+1]=.13
		q[arm+2]=.1
		q[arm+3]=.36-one*(.03*c+.1*s)*arms
	q[F.YAW]=-.034*c
	q[F.TWIST]=.09*c*arms
	q[F.LOOK]=-.056*c
	q[F.ROLL]=.042*c*roll
	q[F.LEAN]=-.054*c*roll
	q[F.BEND]=-.07+twice
	q[F.NOD]=.02-twice
	hobble(q)

func dash(q):
	var run=smoothstep(2.7,3.7,speed)
	var size=lerpf(clampf(speed/1.95,.42,1.12),clampf(speed/4.6,.8,1.1),run)
	for side in 2:
		var bad=limp*(-1. if side==0 else 1.)>.1
		var x=fposmod(phase+side*.5,1.)
		# A bad leg carries the weight as briefly as it can, and stays stiff.
		if bad:x=pow(x,lerpf(1.,.72,absf(limp)))
		var k=F.STEP_L+side*4
		var hip=lerpf(along(HASTE[0],x),along(RUN[0],x),run)*size
		var knee=lerpf(along(HASTE[1],x),along(RUN[1],x),run)*size
		if bad:
			hip*=lerpf(1.,.55,absf(limp))
			knee=lerpf(knee,.12,.7*absf(limp))
		if wade>0.:
			var swing=smoothstep(.52,.72,x)*(1.-smoothstep(.84,.98,x))
			hip+=.55*wade*swing
			knee+=.75*wade*swing
		q[k]=hip
		q[k+1]=.015
		q[k+2]=knee
		q[k+3]=lerpf(along(HASTE[2],x),along(RUN[2],x),run)*size
	var beat=cos(TAU*phase)
	var arm=lerpf(deg_to_rad(21.)*size,deg_to_rad(42.),run)*arms
	q[F.SWING_L]=-arm*beat+lerpf(-.03,.1,run)
	q[F.SWING_R]=arm*beat+lerpf(-.03,.1,run)
	q[F.ELBOW_L]=lerpf(.3-.14*beat,1.55-.2*beat,run)
	q[F.ELBOW_R]=lerpf(.3+.14*beat,1.55+.2*beat,run)
	q[F.IN_L]=lerpf(.12,.42,run)
	q[F.IN_R]=lerpf(.12,.42,run)
	q[F.OUT_L]=lerpf(.08,.16,run)
	q[F.OUT_R]=lerpf(.08,.16,run)
	q[F.YAW]=-lerpf(.09,.13,run)*beat*size
	q[F.TWIST]=lerpf(.17,.3,run)*beat*size*arms
	q[F.LOOK]=-lerpf(.08,.17,run)*beat*size
	q[F.ROLL]=.045*sin(TAU*phase)*size*roll
	q[F.LEAN]=-.035*sin(TAU*phase)*size*roll
	q[F.PITCH]=-lerpf(.03,.1,run)-.12*wade
	q[F.BEND]=-lerpf(.03,.13,run)
	q[F.NOD]=lerpf(.04,.16,run)
	hobble(q)

# The trunk falls over a bad leg while it stands on it.
func hobble(q):
	if limp==0.:return
	var x=fposmod(phase+(0. if limp<0. else .5),1.)
	var on=1.-smoothstep(.25,.5,x)
	q[F.LEAN]+=-.2*limp*on
	q[F.BEND]-=.14*absf(limp)*on
	q[F.NOD]-=.05*absf(limp)

# --- The ground he walks on ---------------------------------------------------------------

# Most the ground under a foot may differ from that under the body and still be stepped on.
const UNEVEN:=.42

# Each foot goes to the ground that is really under it, and the hip down as far as the lower
# one needs. rise: what puts the lowest point of the body on level ground.
func plant(dt:float,rise:float):
	var on=1.-maxf(maxf(weight.kneel,maxf(weight.sit,weight.lie)),maxf(weight.fall,maxf(weight.swim,weight.ladder)))
	if not ground.is_valid() or on<.02 or figure.node==null or not figure.node.is_inside_tree():
		steep=0.
		drop=0.
		figure.lift(rise)
		return
	var body=figure.node.get_global_transform_interpolated()
	var here=Vector2(body.origin.x,body.origin.z)
	var fore=Vector2(-body.basis.z.x,-body.basis.z.z)
	var right=Vector2(body.basis.x.x,body.basis.x.z)
	var base=ground.call(here)
	var goes=clampf(ground.call(here+fore*.5)-ground.call(here-fore*.5),-.7,.7)
	steep=lerpf(steep,goes,1.-exp(-dt*8.)) if dt>0. else goes
	var shorter=lerpf(1.,1./(1.+.7*absf(steep)),hurry(speed)*weight.go)
	var goal=[]
	var lean_=[]
	var held=[]
	var need=0.
	var level=absf(steep)<.004 and drop<.002
	for s in 2:
		var a=figure.at[F.FOOT_L+s]
		var low=INF
		for toe in [.07,-.13]:low=minf(low,figure.place(F.FOOT_L+s,Vector3(-.1+.2*s,0.,toe)).y)
		a.z=figure.at[F.HIP].z+(a.z-figure.at[F.HIP].z)*shorter
		var to=here-fore*a.z+right*a.x
		var h=ground.call(to)
		var up=clampf(h-base,-UNEVEN,UNEVEN)*on
		if absf(up)>.004:level=false
		var ahead=clampf((ground.call(to+fore*.12)-h)/.12,-.8,.8)*on
		var side=clampf((ground.call(to+right*.12)-h)/.12,-.8,.8)*on
		lean_.append(Quaternion(Vector3.UP,Vector3(-side,1.,ahead).normalized()))
		held.append(1.-smoothstep(.012,.05,low+rise))
		# A tilted sole reaches a little further down than a level one; the free foot has to clear
		# the slope.
		goal.append(Vector3(a.x,a.y+rise+up+ANKLE_AT*(sqrt(1.+ahead*ahead+side*side)-1.)+.2*absf(steep)*on*(1.-held[s])*weight.go,a.z))
		var hip=figure.at[F.THIGH_L+s]
		var flat_=Vector2(a.x-hip.x,a.z-hip.z).length()
		need=maxf(need,hip.y+rise-(goal[s].y+sqrt(maxf(.01,LEG*LEG-flat_*flat_))))
	if level:
		figure.lift(rise)
		return
	drop=maxf(lerpf(drop,need,1.-exp(-dt*16.)),need-.03) if dt>0. else need
	figure.lift(rise-drop)
	for s in 2:figure.leg(s,goal[s],lean_[s],held[s])

# How speed and direction change, seen from the body itself.
func sway(dt:float):
	sore=maxf(0.,sore-dt*.3)
	for h in blows:h[3]+=dt
	blows=blows.filter(func(h):return h[3]<Hurts.ALL[h[0]][0])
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
	if blows.is_empty():return
	var up=1.-.7*minf(1.,weight.lie+weight.fall+weight.swim+weight.ladder)
	for h in blows:Hurts.put(q,h[0],h[1],h[3],h[2]*up,on_feet())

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
	if weight.ease>.002:at_ease(q,weight.ease)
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

# Ways to stand about: joints and their angles. What needs both hands empty comes first.
const HANDS:=["folded","pockets"]
const EASE:={
	"folded":[[F.SWING_L,.42],[F.SWING_R,.36],[F.IN_L,1.05],[F.IN_R,1.05],[F.ELBOW_L,1.7],[F.ELBOW_R,1.62],[F.OUT_L,.1],[F.OUT_R,.1],[F.WIDE_L,.08],[F.WIDE_R,.08],[F.BEND,.05]],
	"pockets":[[F.OUT_L,.28],[F.OUT_R,.28],[F.SWING_L,-.08],[F.SWING_R,-.08],[F.ELBOW_L,.7],[F.ELBOW_R,.7],[F.IN_L,.76],[F.IN_R,.76],[F.SHRUG,.012],[F.STEP_L,.12],[F.KNEE_L,.2],[F.NOD,-.08]],
	"hip":[[F.ROLL,.06],[F.LEAN,-.1],[F.STEP_R,.16],[F.KNEE_R,.3],[F.WIDE_R,.1],[F.OUT_L,.58],[F.SWING_L,.05],[F.IN_L,1.38],[F.ELBOW_L,1.1],[F.TILT,.05]],
	"wide":[[F.WIDE_L,.12],[F.WIDE_R,.12],[F.OUT_L,.2],[F.OUT_R,.2],[F.ELBOW_L,.35],[F.ELBOW_R,.35]],
	"ease":[[F.ROLL,-.05],[F.LEAN,.08],[F.STEP_L,.14],[F.KNEE_L,.28],[F.WIDE_L,.08],[F.ELBOW_L,.3]]}
# He settles after so many seconds, stays so long, and stands plainly between two ways.
const BEFORE:=3.
const STAY:=14.
const BETWEEN:=2.5

func free_()->bool:
	return speed<=.05 and stance=="" and rung<0. and over.is_empty() and left<=0. and blows.is_empty() and absf(spin)<.5 \
		and holding<.05 and load<.05 and aim<.05 and fishing<.05 and low<.05 and cold<.25 and winded<.25 and shiver<.4 and tug_of<.05 and sling<.05

func resting()->bool:
	return stood>BEFORE and fposmod(stood-BEFORE,STAY+BETWEEN)<STAY and pose_!=""

func settle_down(dt:float):
	if not free_():
		stood=0.
		return
	var was=int((stood-BEFORE)/(STAY+BETWEEN)) if stood>BEFORE else -1
	stood+=dt
	if stood<=BEFORE:return
	var now=int((stood-BEFORE)/(STAY+BETWEEN))
	if now==was:return
	var dice=hash([who_,now,int(clock/7.)])
	pose_=ways[posmod(dice,ways.size())]
	other=dice&1024!=0 and figure.held==""
	if figure.held!="" and pose_ in HANDS:pose_="wide"

func at_ease(q,w:float):
	if pose_=="":return
	for j in EASE[pose_]:
		var k=j[0]
		var v=j[1]
		if other:
			# The same on the other side.
			if k>=F.SWING_L:k+=4 if (k-F.SWING_L)%8<4 else -4
			elif k in [F.ROLL,F.LEAN,F.TILT,F.YAW,F.TWIST,F.LOOK]:v=-v
		q[k]=lerpf(q[k],v,w)
	# The weight goes over in a small step.
	var up=4.*w*(1.-w)
	var k=F.STEP_L+(0 if (pose_!="hip")!=other else 4)
	q[k]+=.1*up
	q[k+2]+=.22*up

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
	var moving=.08*cos(TAU*phase) if speed>.05 else 0.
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

# The body behind a gun: left foot forward, the shoulder into it and the cheek to the wood.
func with_gun(q):
	var w=figure.gun_w
	if w<.002:return
	var one=figure.gun in ["pistol","revolver"]
	var up=weight.aim*w
	var fill_=fill_w*w
	var s=q.duplicate()
	s[F.SWING_R]=.6
	s[F.ELBOW_R]=1.3
	s[F.OUT_R]=.25
	s[F.IN_R]=.1
	s[F.SWING_L]=.9
	s[F.ELBOW_L]=.9
	s[F.OUT_L]=.1
	s[F.IN_L]=.3
	for k in range(F.SWING_L,F.ELBOW_R+1):q[k]=lerpf(q[k],s[k],w)
	var calm=1.-maxf(up,fill_)
	q[F.TWIST]=lerpf(q[F.TWIST],-.16 if not one else 0.,w*calm*.8)
	if up>.002:
		q[F.BEND]=lerpf(q[F.BEND],-.10,up)
		q[F.TWIST]=lerpf(q[F.TWIST],-.12 if one else (-.3 if figure.gun=="sawn" else -.52),up)
		q[F.LEAN]=lerpf(q[F.LEAN],0.,up)
		q[F.LOOK]=lerpf(q[F.LOOK],.12 if one else (.3 if figure.gun=="sawn" else .48),up)
		q[F.TILT]=lerpf(q[F.TILT],0. if one else -.2,up)
		q[F.NOD]=lerpf(q[F.NOD],-.06 if one else -.2,up)
		if speed<.05:
			var feet=up*(1.-weight.kneel)*(1.-weight.sit)*(1.-weight.low)
			q[F.STEP_L]=lerpf(q[F.STEP_L],.26,feet)
			q[F.KNEE_L]=lerpf(q[F.KNEE_L],.24,feet)
			q[F.STEP_R]=lerpf(q[F.STEP_R],-.2,feet)
			q[F.KNEE_R]=lerpf(q[F.KNEE_R],.1,feet)
			q[F.WIDE_R]=lerpf(q[F.WIDE_R],.12,feet)
	if fill_>.002:
		q[F.BEND]=lerpf(q[F.BEND],-.1,fill_)
		q[F.TWIST]=lerpf(q[F.TWIST],-.1,fill_)
		q[F.NOD]=lerpf(q[F.NOD],-.36,fill_)
		q[F.LOOK]=lerpf(q[F.LOOK],.05,fill_)

# Side on to the mark: the bow arm out towards it and the string to the cheek, or the
# spear up behind the shoulder.
func take_aim(q,w:float):
	if figure.gun!="":return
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
	elif arm=="lasso":
		# It begins as a swing beside the hip. The faster it goes the higher it climbs, out past
		# the shoulder, until the whole arm goes round above his head. The hand leads the noose.
		var h=aloft
		var fore=cos(whirl+1.)
		var top=sin(whirl+1.)
		var by=sin(PI*h)
		s[F.TWIST]=lerpf(-.1+.07*fore,-.12-.09*top,h)
		s[F.LOOK]=.1
		s[F.BEND]=lerpf(-.09,-.04,h)
		s[F.LEAN]=lerpf(s[F.LEAN],.05,h)
		s[F.SWING_R]=lerpf(.42+.26*fore,2.42-.22*fore,h)
		s[F.ELBOW_R]=lerpf(.5+.16*top,.66-.14*top,h)+.95*by
		s[F.OUT_R]=lerpf(.26,.36-.18*top,h)+.42*by
		s[F.IN_R]=-.1*h
		s[F.SWING_L]=lerpf(.5,.75,h)
		s[F.ELBOW_L]=lerpf(1.2,1.05,h)
		s[F.IN_L]=.35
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
		q[F.SWING_R]=lerpf(q[F.SWING_R],.42+.04*sin(TAU*phase),w)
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
			"jab":
				var out=smoothstep(.45,.28,left)*smoothstep(0.,.12,left)
				q[F.TWIST]=lerpf(q[F.TWIST],lerpf(-.5,.45,out),w)
				q[F.BEND]-=.2*out*w
				q[F.SWING_R]=lerpf(q[F.SWING_R],lerpf(-.55,.95,out),w)
				q[F.ELBOW_R]=lerpf(q[F.ELBOW_R],lerpf(1.1,.08,out),w)
				q[F.STEP_L]+=.4*out*w
			"loose":
				if arm=="lasso":
					# Forward out of the round, and the open hand points after it.
					q[F.TWIST]=lerpf(q[F.TWIST],.42,w)
					q[F.BEND]-=.26*w
					q[F.SWING_R]=lerpf(q[F.SWING_R],1.62,w)
					q[F.ELBOW_R]=lerpf(q[F.ELBOW_R],.1,w)
					q[F.IN_R]=lerpf(q[F.IN_R],.1,w)
					q[F.STEP_L]+=.34*w
					q[F.KNEE_L]+=.22*w
					q[F.STEP_R]-=.2*w
				elif arm=="spear":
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
