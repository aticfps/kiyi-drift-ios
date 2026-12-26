extends RefCounted
# How he works a door: he steps up to it, his hand goes to the handle and stays on it while the
# leaf turns. Pushed with the palm or pulled by the handle, slowly and without a sound when he
# keeps low, with the shoulder when they are after him, with his weight when it is a heavy one.
# Nothing of it holds him back: whoever walks on lets go.
const F=preload("res://life/figure.gd")
var life
var game
var luck:=RandomNumberGenerator.new()
var last:=""
# {"leaves","open","how","t","secs","reach","walk","side","hand"}; empty when he does nothing.
var task:={}
# Metres a second he goes just now to get where he stands for it.
var pace:=0.

func setup(to):
	life=to
	game=to.game

func clear():
	task={}
	let_go()

func let_go():
	var m=game.walker.motion
	for g in m.grips:
		g[1]=0.
		g[2]=0.
	m.heave.fill(0.)
	m.lunge=Vector3.ZERO
	m.brace=0.
	m.treads=false
	pace=0.

# Seconds a way of so many metres takes him.
func steps(far:float,fast:bool,soft:=false)->float:
	return minf(.45 if fast else .8,maxf(0.,far-.1)/(2.8 if fast else (.95 if soft else 1.35))+(.05 if far>.1 else 0.))

func chased()->bool:return life.undead.after>0

# What manner it is done in, seconds until the leaf moves and seconds it takes.
func begin(leaves:Array,open:bool)->Array:
	var walker=game.walker
	var p:Vector2=walker.hero.p
	var lead=leaves[0]
	for o in leaves:if o.gap(p)<lead.gap(p):lead=o
	var how="plain"
	if life.low:how="quiet"
	elif chased() or walker.going>3.4:how="haste"
	elif lead.heavy or life.body.arm()>.4:how="heavy"
	elif luck.randf()<.5 if last=="plain" else luck.randf()<.3:how="palm"
	last=how
	var side=lead.side(p)
	var reach={"plain":.24,"palm":.2,"quiet":.38,"haste":.12,"heavy":.32}[how]
	var secs={"plain":.58,"palm":.52,"quiet":1.25,"haste":.26,"heavy":1.}[how]
	if lead.slides:secs*=1.25
	task={"leaves":leaves,"lead":lead,"open":open,"how":how,"t":0.,"reach":reach,"secs":secs,"side":side,"walk":0.,
		# The door comes at him, or goes from him.
		"pull":(side>0.)==open and not lead.slides,"from":p}
	# It stands open away from him: he goes to the sill for it and comes back with it.
	task.fetch=task.pull and not open
	var stand=place()
	task.walk=steps(stand.distance_to(p),how=="haste",how=="quiet")
	task.stand=stand
	# The free hand when the right one is full, else the one that lies nearer.
	var to=lead.handle(p)
	var way=Vector2(to.x,to.z)-stand
	var full=game.walker.carry!="" or game.walker.figure.held!="" or game.walker.figure.gun!=""
	task.face=lead_way(lead,p)
	task.hand=0 if full or way.dot(task.face.orthogonal())>0. else 1
	return [how if how!="palm" else "plain",task.walk+reach,secs]

# Looking square at the door from where he is.
func lead_way(o,p:Vector2)->Vector2:
	var n=o.along.orthogonal()
	return n if n.dot(o.hinge-p)>0. else -n

# Where he stands for it: before the handle, a step off, and clear of a leaf that comes at him.
func place()->Vector2:
	var o=task.lead
	var n=-lead_way(o,task.from)
	var knob=o.hinge+o.along*(o.wide-.12) if not o.slides else o.hinge+o.along*o.wide
	var off=.52 if not task.pull else (.66 if task.open else .62)
	if task.get("fetch",false):
		var back=smoothstep(.15,.72,(task.t-task.walk-task.reach)/task.secs)
		knob=o.hinge+o.along*lerpf(o.wide*.42,o.wide-.12,back)
		off=lerpf(.22,.66,back)
	if task.how=="quiet" and not task.get("fetch",false):off+=.16
	# Shut again from the side it stands open to: he reaches for its edge.
	var to=knob+n*off+(o.along*(.3 if task.open else .16) if task.pull else -o.along*.1)
	if task.leaves.size()>1:to=(task.leaves[0].hinge+task.leaves[1].hinge)*.5+n*off
	return to

# A door that does not give: he tries it twice.
func rattle(leaves:Array):
	var p:Vector2=game.walker.hero.p
	var lead=leaves[0]
	for o in leaves:if o.gap(p)<lead.gap(p):lead=o
	task={"leaves":leaves,"lead":lead,"open":true,"how":"rattle","t":0.,"reach":.18,"secs":.7,"side":lead.side(p),"walk":0.,"pull":true,"from":p}
	task.stand=place()
	task.walk=steps(task.stand.distance_to(p),false)
	game.fx.layer("door_rattle",.4,1.,task.walk+.18)
	task.face=lead_way(lead,p)
	task.hand=0 if game.walker.figure.held!="" or game.walker.figure.gun!="" else 1

# A locked one by force: he tries the handle, then throws his shoulder against it, again and again.
const RAM:=.86
func ram(leaves:Array,secs:float):
	rattle(leaves)
	task.how="ram"
	task.secs=secs-task.walk-task.reach
	task.pull=false
	task.hits=0

func leave_off():
	if not task.is_empty() and task.how=="ram":clear()

# Every step of the physics.
func step(dt:float,stick:Vector2):
	if task.is_empty():return
	var walker=game.walker
	var m=walker.motion
	task.t+=dt
	var t:float=task.t-task.walk
	var whole:float=task.reach+task.secs
	if stick.length()>.25 and t<whole:task.free=task.get("free",0.)+dt
	if t>whole+.22 or not walker.over.is_empty() or m.stance!="" and m.stance!="low" or task.lead.node==null or not is_instance_valid(task.lead.node):
		clear()
		return
	var p:Vector2=walker.hero.p
	if stick.length()<=.25:
		walker.face(walker.hero.aim.slerp(task.face,1.-exp(-dt*16.)) if walker.hero.aim.dot(task.face)>-.98 else task.face)
		if task.get("fetch",false) and t>task.reach:task.stand=place()
		m.treads=true
		var d:Vector2=task.stand-p
		var fast=2.8 if task.how=="haste" else (1. if task.how=="quiet" else 1.5)
		# Gathers speed and loses it again.
		pace=minf(minf(fast,pace+dt*(18. if task.how=="haste" else 9.)),sqrt(2.*(16. if task.how=="haste" else 6.)*maxf(0.,d.length()-.01)))
		if t<whole and d.length()>.015:
			walker.velocity=Vector2.ZERO
			walker.move(d.normalized()*minf(d.length(),dt*pace))
	else:
		m.treads=false
		pace=0.
	var on=smoothstep(.02,task.reach*.9,t)
	var off=1.-smoothstep(whole-.04 if task.how in ["quiet","heavy","rattle"] else task.reach+task.secs*.72,whole+.18,t)
	if task.has("free"):off=minf(off,1.-smoothstep(0.,.14,task.free))
	var w=on*off
	var u=clampf((t-task.reach)/task.secs,0.,1.)
	var lead=task.lead
	for s in 2:m.grips[s][1]=0.
	var both=task.leaves.size()>1
	for i in 2:
		if task.how=="ram" and t-task.reach>.7:continue
		if i!=task.hand and not both and not task.how in ["heavy","quiet"] and not (task.how=="haste" and not task.pull):continue
		var o=lead
		if both:
			# Each hand its own leaf.
			var right=-walker.hero.aim.orthogonal()
			var a=task.leaves[0]
			var b=task.leaves[1]
			o=(a if (a.hinge-b.hinge).dot(right)<0. else b) if i==0 else (b if (a.hinge-b.hinge).dot(right)<0. else a)
		var to:Vector3=o.handle(p)
		if not both and i!=task.hand:
			# The other palm lies flat on it.
			to=o.at(clampf((p-o.start()).dot(o.dir())-(.26 if task.how=="quiet" else 0.),.2,o.wide-.3),{"heavy":1.24,"quiet":.98}.get(task.how,1.32),p)
			if task.pull:continue
		elif task.how=="palm" and not task.pull and not both:to.y=o.low+1.22
		elif task.how=="haste" and not task.pull:to.y=o.low+1.3
		# Too far to hold on to.
		var far=Vector2(to.x,to.z).distance_to(p)
		m.grips[i][0]=to
		m.grips[i][1]=w*(1.-smoothstep(.78,.98,far))
	var bend=0.
	var twist=0.
	var lean=0.
	var nod=0.
	var sign_=1. if task.hand==0 else -1.
	match task.how:
		"plain","palm":
			bend=.1*on+(.1*sin(PI*u) if not task.pull else -.12*sin(PI*u))
			twist=-.16*sign_*(sin(PI*u) if not task.pull else -.8*sin(PI*u))
		"quiet":
			bend=.08+.1*sin(PI*u)
			nod=-.12
			lean=.16*sign_*sin(PI*minf(1.,u*1.3))
		"haste":
			bend=.32*on+.22*sin(PI*u) if not task.pull else .1-.3*sin(PI*u)
			twist=-.5*sign_*on*(1. if not task.pull else -.6)
		"heavy":
			bend=.18*on+(.3*sin(PI*minf(1.,u*1.2)) if not task.pull else -.34*sin(PI*minf(1.,u*1.2)))
			twist=-.1*sign_*sin(PI*u)
		"ram":
			var s=t-task.reach
			if s<.7:
				bend=.12
				twist=.1*sin(t*21.)*(1.-smoothstep(.4,.6,s))
				m.brace=.17*smoothstep(.42,.7,s)
			else:
				# Back, and into it: the shoulder lands at .55 of the beat.
				var beat=fmod(s-.7,RAM)/RAM
				var go=pow(clampf((beat-.3)/.25,0.,1.),1.8)*(1.-smoothstep(.58,.98,beat))
				var back=smoothstep(0.,.28,beat)*(1.-smoothstep(.3,.5,beat))
				bend=.16-.12*back+.3*go
				twist=(.35*back-.75*go)*sign_
				lean=-.2*go*sign_
				nod=.15*go
				var n=int((s-.7)/RAM+.45)
				if n>task.hits and s+.3<task.secs:
					task.hits=n
					for o in task.leaves:o.shaken=1.
					game.fx.play_sound("pound",.6,randf_range(.88,1.))
				m.brace=.17*w
				m.lunge=Vector3(task.face.x,0,task.face.y)*(.26*go-.16*back)*w
				# That arm lies folded before his chest, the shoulder goes first.
				var across=task.face.orthogonal()*sign_
				var at_:Vector2=p+task.face*(.24+.2*go-.12*back)-across*.02
				m.grips[task.hand][0]=Vector3(at_.x,lead.low+1.16,at_.y)
				m.grips[task.hand][1]=smoothstep(.7,.9,s)*w
		"rattle":
			bend=.12
			twist=.12*sin(t*21.)*smoothstep(0.,.1,u)*(1.-u)
			for g in m.grips:
				if g[1]>0.:g[0]+=Vector3(task.face.x,0,task.face.y)*-.02*absf(sin(t*21.))
	if task.get("fetch",false):bend+=.42*(1.-smoothstep(.35,.8,u))
	m.heave[0]=bend*w
	m.heave[1]=twist*w
	m.heave[2]=lean*w
	m.heave[3]=nod*w
