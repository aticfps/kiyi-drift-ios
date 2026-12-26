extends RefCounted
# One leaf of a door: where it hangs, how far it stands open and how it gets there. The same for
# houses (life/leaves.gd) and for what he built himself (life/builds.gd).
var node:Node3D
# In the world: the hinge, the way from there to the lock when it is shut, and the side it opens to.
var hinge:=Vector2.ZERO
var along:=Vector2.RIGHT
var out:=Vector2.DOWN
var wide:=1.
# Height of the floor it stands over.
var low:=0.
# Radians it goes; a sliding one runs back along its own width instead.
var most:=1.6
var slides:=false
var heavy:=false
# 0 shut, 1 open as far as it goes.
var turn:=0.
var from:=0.
var goal:=0.
var t:=1.
var secs:=.5
var wait:=0.
var how:=""
# A blow it has taken, dying away; and how far it hangs askew.
var shaken:=0.
var clock:=0.
var sag:=0.
# How far somebody in the way lets it go.
var least:=0.
var far:=1.
const KNOB:=1.02

func work(to:float,delay:float,seconds:float,manner:String):
	from=turn
	goal=to
	wait=delay
	secs=seconds
	how=manner
	t=0.

func jump(to:float):
	turn=to
	goal=to
	t=1.
	wait=0.
	how=""
	pose()

func moving()->bool:return t<1.
func opening()->bool:return goal>from

# What happened in this moment: "", "go", "shut", "stop".
func tick(dt:float)->String:
	clock+=dt
	shaken=maxf(0.,shaken-dt*2.4)
	if t>=1.:
		# Somebody stood in its way and has gone on: it swings the rest.
		if goal>0. and turn<minf(goal,far)-.01:
			turn=minf(minf(goal,far),turn+1.4*dt)
			pose()
		if shaken>0.:pose()
		return ""
	if wait>0.:
		wait-=dt
		if wait>0.:return ""
		return "go"
	var before=t
	t=minf(1.,t+dt/secs)
	var u=pace(t)
	var to=lerpf(from,goal,u)
	# Held up for a moment it does not make up for it in one leap.
	turn=clampf(minf(to,turn+8.*dt),least,maxf(least,far)) if goal>from else to
	if goal>from and t>=1. and turn<minf(goal,far)-.01:t=.999
	pose()
	if before<1. and t>=1.:return "stop" if goal>0. else "shut"
	return ""

# How it runs: with a hand on it, thrown, or let go of on its last bit.
func pace(x:float)->float:
	match how:
		"haste":
			# Flies round, bangs and comes back a little.
			if goal>from:
				var hit=.62
				return pow(x/hit,1.5) if x<hit else 1.-.16*sin(PI*(x-hit)/(1.-hit))*(1.-.5*(x-hit)/(1.-hit))
			return pow(x,2.1)
		"quiet":return x*x*(3.-2.*x)*.92+.08*x if goal>from else (1.-pow(1.-x,1.8))*.96+.04*x*x*x*x
		"heavy":return pow(x,1.7)*(1.-x)+x*(1.-pow(1.-x,2.))
	return smoothstep(0.,1.,x)

func dir()->Vector2:
	if slides:return along
	var a=turn*most
	return along*cos(a)+out*sin(a)

func start()->Vector2:return hinge-along*wide*.94*turn if slides else hinge

# On which side of it that is: 1 the side it opens to.
func side(p:Vector2)->float:
	var d=dir()
	return 1. if d.orthogonal().dot(p-start())*signf(along.orthogonal().dot(out))>0. else -1.

# A place on its face, so far from the hinge and so high, on the side of p.
func at(far_:float,high:float,p:Vector2)->Vector3:
	var d=dir()
	var n=d.orthogonal()*signf(along.orthogonal().dot(out))*side(p)
	var q=start()+d*far_+n*.06
	return Vector3(q.x,low+high,q.y)

# The handle, or as near to it as an arm that begins at p gets.
func handle(p:Vector2)->Vector3:
	if slides:return at(wide-.05,1.05,p)
	var far_=clampf((p-start()).dot(dir())+.25,.3,wide-.1)
	return at(maxf(far_,wide-.1-turn*wide),KNOB,p)

# How near a body comes to it.
func gap(p:Vector2)->float:
	var d=dir()
	return p.distance_to(start()+d*clampf((p-start()).dot(d),0.,wide))

func pose():
	if node==null:return
	var d=dir()
	var x=Vector3(d.x,0,d.y)
	var b=Basis(x,Vector3.UP,x.cross(Vector3.UP))
	var shift=.012*shaken*sin(clock*70.)
	if shaken>0.:b=Basis(Vector3.UP,shift/maxf(.4,wide)*2.)*b
	if sag!=0.:b=b*Basis(Vector3.BACK,-sag)
	var o=start()
	node.global_transform=Transform3D(b,Vector3(o.x,low-.03*signf(sag),o.y))

# It does not pass through anybody: it takes them along a little, and where they cannot go it stops
# at them. here: [place, who]; push: moves one of them.
const BODY:=.24
func give_way(here:Array,dt:float,push:Callable):
	for b in here:
		var v:Vector2=b[0]-hinge
		var d=v.length()
		if d>wide+BODY or d<.12:continue
		var a=atan2(v.dot(out),v.dot(along))/most
		if a<-.1 or a>1.5:continue
		var half=asin(minf(1.,BODY/d))/most
		if absf(a-turn)>=half:continue
		# On which side of it he is, and that much further he goes.
		var sense=1. if a>=turn else -1.
		var by=out*along.dot(v)-along*out.dot(v)
		# He steps out of its way, and it waits for him; with others it stops.
		var room=(half-absf(a-turn))*most*d
		var gone:bool=push.call(b,(out if b[1]==null and sense>0. and opening() else by.normalized()*sense)*minf(room,(2. if b[1]==null else 2.6)*dt))
		if goal<=0. or sense<0.:continue
		far=minf(far,clampf(a-half+(.12 if moving() else .02),0.,1.))
		if not moving() and not (b[1]==null and gone):turn=maxf(minf(turn,.45),turn-minf(half-absf(a-turn),1.2*dt))
