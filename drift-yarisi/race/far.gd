extends RefCounted
# Başka telefonda sürülen araba. Son bilinen durumdan şimdiki anı tahmin eder, aradaki farkı
# yumuşakça kapatır; böylece değince de, yan yana giderken de olduğu yerde görünür.
const L=preload("res://world/land.gd")
var last:={}
var push:=Vector2.ZERO
# Burada değen araba onu iter; sahibinin haberi gelene kadar bu itiş kalır.
var kick:=Vector2.ZERO
var set_v:=Vector2.ZERO
# Bu kadar saniye haber gelmezse araba durur.
const LOST:=.35

func hear(s:Dictionary):
	if not last.is_empty():
		var gap=s.t-last.t
		if gap<=0. and gap>-1.:return
		push=((s.v-last.v)/maxf(gap,.01)).limit_length(22.) if gap<.3 else Vector2.ZERO
	last=s

func step(r,dt:float,now:float):
	var sim=r.sim
	sim.elapsed+=dt
	sim.energy=0.
	sim.hit=0.
	sim.landed=0.
	sim.scraped=0.
	sim.smashed=[]
	var was=sim.v
	if not last.is_empty():
		var age=clampf(now-last.t,0.,LOST)
		var fade=1.-smoothstep(LOST-.1,LOST,now-last.t)
		kick=(kick+(sim.v-set_v)).limit_length(20.)*exp(-dt*7.)
		var v:Vector2=(last.v+push*age)*fade+kick
		var p:Vector2=last.p+last.v*age+push*age*age*.5
		sim.v=v
		sim.p+=v*dt
		var off=p-sim.p
		if off.length()>7.:
			sim.p=p
			sim.yaw=last.yaw
			sim.springs.settle(p,sim.yaw)
			r.trail.lift()
			r.jumped=true
			kick=Vector2.ZERO
		else:sim.p+=off*(1.-exp(-dt*11.))
		sim.yaw=lerp_angle(sim.yaw+last.turn*dt,last.yaw+last.turn*age,1.-exp(-dt*14.))
		sim.turn=last.turn
		sim.steering=lerpf(sim.steering,last.steer,1.-exp(-dt*14.))
		sim.rpm=lerpf(sim.rpm,last.rpm,1.-exp(-dt*10.))
		sim.slip=last.slip*fade
		sim.slide=last.slide*fade
		sim.spin=last.spin*fade
		sim.damage=last.damage
		sim.engine=last.engine
		set_v=sim.v
		r.brake=last.flags&1!=0
		sim.boost=move_toward(sim.boost,float(last.flags>>1&1),dt*5.)
		r.gas=float(last.flags>>3&1)
		if not r.done:r.points=last.points
		r.lap=last.lap
		r.travel=last.travel+maxf(0.,last.v.dot(Vector2.UP.rotated(last.yaw)))*age
	var f=Vector2.UP.rotated(sim.yaw)
	var side=f.orthogonal()*-1.
	sim.forward_speed=sim.v.dot(f)
	sim.angle=f.angle_to(sim.v) if sim.v.length()>3. and sim.forward_speed>0. else 0.
	sim.longitudinal=clampf((sim.v-was).dot(f)/dt,-15.,12.)
	sim.side_acc=clampf((sim.v-was).dot(side)/dt,-17.,17.)
	sim.frost=L.covered(sim.snow[0]) if not sim.snow.is_empty() else 0.
	sim.powder=sim.loose_depth(sim.p,sim.frost,PackedFloat32Array(),sim.snow[0]) if sim.frost>0. else 0.
	sim.ride(dt)
	sim.ground=L.ground(sim.p,L.road_at(sim.p))
