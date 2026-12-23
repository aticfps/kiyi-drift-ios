extends RefCounted
# A car that has left its wheels. Seen from behind it is a stiff shape that turns round its
# weight: whatever corner meets the ground is pushed up and rubbed, and from that alone it
# goes over its side and its roof, slides, and lies still. Everything for one kilogram of
# car, metres and seconds. drive/springs.gd holds it, drive/handling.gd steps it in place of
# the wheels; roll as there: above 0 the right side is up.
const L=preload("res://world/land.gd")
const Flyover=preload("res://world/flyover.gd")
const G:=9.81
const PUSH:=520.
const SOAK:=21.
const TYRE:=.85
const METAL:=.46
# What lies less than this far over is no more than a lean.
const SMALL:=.5

# In the middle of it; lying still; being put back on its wheels.
var on:=false
var lies:=false
var righting:=0.
var roll:=0.
var rate:=0.
# Height of the weight over the sea and how fast it rises.
var high:=0.
var rise:=0.
var tilt:=0.
var quiet:=0.
var time:=0.
# The hardest blow of this step in m/s and the place on the body: across, up. For noise and
# dents; rub: how fast metal slides on the ground.
var blow:=0.
var spot:=Vector2.ZERO
var rub:=0.
# How far round it has gone, in whole turns and parts.
var turned:=0.

var points:=[]
var tall:=.5
var inert:=.46
var edge:=.862
var floor_y:=0.
var side_fall:=0.
var from_roll:=0.
var from_high:=0.

func fit(m:Dictionary):
	tall=m.cg
	edge=m.track
	inert=m.track*m.track*.62
	points=[]
	var w=m.half.x
	for s in [-1.,1.]:
		points.append([Vector2(s*m.track,0.),true])
		points.append([Vector2(s*(m.track+.1),.32),true])
		points.append([Vector2(s*w,.56),false])
		points.append([Vector2(s*w*.94,m.high[0]),false])
		points.append([Vector2(s*w*.74,m.high[1]),false])

func clear():
	on=false
	lies=false
	righting=0.
	blow=0.
	rub=0.
	turned=0.

func over()->bool:return on or lies or righting>0.

# How hard it has to be turned about the wheels of one side to go past the top, rad/s.
func needed(lean:=0.)->float:
	var arm=sqrt(edge*edge+tall*tall)
	var up=arm*(1.-sin(clampf(atan2(tall,edge)+lean,0.,PI*.5)))
	return sqrt(2.*G*up/(inert+arm*arm))

# The wheels of one side are caught while it slides sideways at speed (m/s): how fast that
# turns it over them.
func caught(speed:float)->float:
	return absf(speed)*tall/(inert+edge*edge+tall*tall)

# From its wheels: s holds the springs. Gives how far the middle moves to the right.
func start(s,spin:float)->float:
	clear()
	on=true
	roll=s.roll
	rate=spin
	tilt=s.tilt
	high=s.y+cos(roll)*tall
	rise=s.rise+absf(spin)*edge
	quiet=0.
	time=0.
	floor_y=NAN
	return -sin(roll)*tall

# Put down as it lay.
func lay(p:Vector2,yaw:float,angle:float,from:=-INF):
	clear()
	lies=true
	roll=angle
	rate=0.
	rise=0.
	high=from
	look(p,yaw)
	high=floor_y+rests_at(angle)

func look(p:Vector2,yaw:float):
	var r=Vector2.RIGHT.rotated(yaw)
	var f=Vector2.UP.rotated(yaw)
	var up=high+.6
	floor_y=Flyover.y(p,up)
	side_fall=(Flyover.y(p+r*1.2,up)-Flyover.y(p-r*1.2,up))/2.4
	tilt=atan((Flyover.y(p+f*1.4,up)-Flyover.y(p-f*1.4,up))/2.8)

# How high the weight is over the ground when it just touches, turned by this much.
func rests_at(angle:float)->float:
	var out=-9.
	for q in points:
		var a=Vector2(q[0].x,q[0].y-tall).rotated(angle)
		out=maxf(out,side_fall*a.x-a.y)
	return out-.012

# v is the way of the weight over the ground; the new one is given back.
func step(dt:float,p:Vector2,yaw:float,v:Vector2)->Vector2:
	blow=0.
	rub=0.
	if lies:return Vector2.ZERO
	var was=floor_y
	look(p,yaw)
	var climb=0. if is_nan(was) else (floor_y-was)/dt
	if righting>0.:
		righting=maxf(0.,righting-dt/1.5)
		var k=smoothstep(0.,1.,1.-righting)
		roll=lerpf(from_roll,atan(side_fall),k)
		high=lerpf(from_high,floor_y+rests_at(roll),minf(1.,k*4.))
		rate=0.
		rise=0.
		return Vector2.ZERO
	time+=dt
	var r=Vector2.RIGHT.rotated(yaw)
	var f=Vector2.UP.rotated(yaw)
	var s=v.dot(r)
	var u=v.dot(f)
	var h=dt*.25
	var touching=false
	for part in 4:
		var c=cos(roll)
		var n=sin(roll)
		var up=-G
		var across=0.
		var twist=0.
		var drag=0.
		var ground=floor_y-climb*dt*(.75-part*.25)
		for q in points:
			var y=q[0].y-tall
			var ox=q[0].x*c-y*n
			var oy=q[0].x*n+y*c
			var deep=ground+side_fall*ox-high-oy
			if deep<=0.:continue
			touching=true
			var vx=s-rate*oy
			var close=climb+side_fall*vx-(rise+rate*ox)
			if close>blow and close>.8 and not q[1]:
				blow=close
				spot=q[0]
			var push=clampf(PUSH*deep+SOAK*close,0.,90.)
			var grip=TYRE if q[1] else METAL
			var hold=-push*grip*clampf(vx*3.,-1.,1.)-push*side_fall
			if not q[1]:
				drag+=push*METAL
				rub=maxf(rub,absf(vx)+absf(u))
			elif absf(roll)<1.:drag+=push*.03
			else:drag+=push*.3
			up+=push
			across+=hold
			twist+=ox*push-oy*hold
		rise+=up*h
		s+=across*h
		u=move_toward(u,0.,drag*h)
		rate=clampf(rate+twist/inert*h,-9.,9.)
		# What bends takes some of the swing with it.
		if touching:rate*=exp(-.9*h)
		roll+=rate*h
		turned+=absf(rate)*h/TAU
		high+=rise*h
	# No car keeps rocking for ever.
	if time>5. and touching:rate*=exp(-(time-5.)*dt*2.)
	var still=touching and absf(rate)<.12 and Vector2(s,u).length()<.25 and absf(rise-climb)<.2
	quiet=quiet+dt if still else 0.
	if quiet>.3 or time>9.:
		if cos(roll)<.8:
			on=false
			lies=true
			rate=0.
			rise=0.
			roll=wrapf(roll,-PI,PI)
			return Vector2.ZERO
	return f*u+r*s

# Back on its four wheels and no longer going over: the springs may have it.
func upright()->bool:
	if righting>0. or lies:return false
	if not on:return true
	var lean=wrapf(roll,-PI,PI)-atan(side_fall)
	return time>.1 and absf(lean)<.3 and absf(rate)<1.6 and high-floor_y<tall+.12

# Sets it on its wheels by the shorter way.
func turn_back():
	if not lies:return
	from_roll=wrapf(roll,-PI,PI)
	from_high=high
	lies=false
	on=false
	righting=1.

# How it lies, in words of a number: 0 on its wheels, 1 on a side, 2 on its roof.
func how()->int:
	var c=cos(roll)
	return 0 if not over() or c>.75 else (1 if c>-.62 else 2)
