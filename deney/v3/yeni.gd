extends RefCounted
# Prototype: a figure moved by recorded clips, its feet put on the ground it really walks on.
const F=preload("res://life/figure.gd")
const Old=preload("res://life/motion_old.gd")
var old
static var data:={}
static var cache:={}
const C:=Basis.IDENTITY
var f
var phase:=0.
var speed:=0.
var lock:=[null,null]
var ease_:=[Vector3.ZERO,Vector3.ZERO]
var ground:Callable
var drop:=0.
var tall:=0.
# How long his steps are against those of the clip, and how steep it is under him.
var stretch:=1.
var steep:=0.
static func bring():
	if data.is_empty():data=FileAccess.open("/tmp/claude-0/s/988608902158/scratchpad/v3/klipler.dat",FileAccess.READ).get_var()
static func arm(b:int)->Basis:
	if b in [F.ARM_L,F.FORE_L]:return Basis(Vector3.BACK,-PI/2.)
	if b in [F.ARM_R,F.FORE_R]:return Basis(Vector3.BACK,PI/2.)
	return Basis.IDENTITY
# [turns as quaternions per frame, hip offsets, metres a second, phase of the left heel]
static func clip(n:String)->Dictionary:
	if cache.has(n):return cache[n]
	bring()
	var fr=data.clips[n].frames
	var qs=[];var hips=[]
	for t in fr:
		var row=[]
		for b in 13:
			var d=(t[b].basis*data.rest[b].basis.inverse()).orthonormalized()
			row.append(((C*d*C.inverse())*arm(b)).orthonormalized().get_rotation_quaternion())
		qs.append(row)
		hips.append(C*(t[0].origin-data.rest[0].origin))
	# How fast the ground would go by: the ankle while it is low.
	var v=[];var low=[]
	var floor_=INF
	for t in fr:floor_=minf(floor_,minf((C*t[14].origin).y,(C*t[15].origin).y))
	for i in range(1,fr.size()):
		for s in 2:
			var a=C*fr[i-1][14+s].origin;var b=C*fr[i][14+s].origin
			if a.y<floor_+.035 and b.y<floor_+.035 and b.z-a.z>.002:v.append((b.z-a.z)*60.)
	v.sort()
	var pace=v[v.size()/2] if v.size()>0 else 0.
	# The left heel comes down where the left ankle is furthest ahead.
	var best=0;var far=INF
	for i in fr.size():
		var z=(C*fr[i][11].origin).z-(C*fr[i][0].origin).z
		if z<far:far=z;best=i
	cache[n]={"q":qs,"hip":hips,"pace":pace,"heel":float(best)/(fr.size()-1),"len":data.clips[n].len}
	return cache[n]
static func at_(c:Dictionary,t:float)->Array:
	var n=c.q.size()-1
	var x=fposmod(t,1.)*n
	var i=int(x);var k=x-i
	var row=[]
	for b in 13:row.append(c.q[i][b].slerp(c.q[mini(i+1,n)][b],k))
	return [row,c.hip[i].lerp(c.hip[mini(i+1,n)],k)]
static func mix_(a:Array,b:Array,w:float)->Array:
	var row=[]
	for i in 13:row.append(a[0][i].slerp(b[0][i],w))
	return [row,a[1].lerp(b[1],w)]
func _init(to):f=to
# Walking comes from the recorded clip, running stays the run the game had before.
func share()->float:return smoothstep(1.5,1.9,speed)
func gait(v:float,dt:=0.)->Array:
	var w=clip("Walk_Formal_Loop")
	var k=share()
	var p=at_(w,phase+w.heel)
	if k<=0.:return p
	if old==null:
		old=Old.new(f);old.speed=v;old.snap()
	old.speed=v;old.stride=phase
	old.tick(dt)
	var row=[]
	for b in 13:row.append(f.turn[b].orthonormalized().get_rotation_quaternion())
	var ran=[row,f.at[0]-F.JOINT[0]]
	return ran if k>=1. else mix_(p,ran,k)
func stride()->float:
	var w=clip("Walk_Formal_Loop")
	return lerpf(w.pace*w.len,Old.stride_length(speed),share())
# body: where he stands and faces. Steps the phase and poses.
func tick(dt:float,body:Transform3D):
	var long=stride()
	if speed>.05:
		var own=lerpf(.6+.52*speed,Old.stride_length(speed),share())
		if not ground.is_null():
			var o=Vector2(body.origin.x,body.origin.z)
			var ahead=body.basis*Vector3(0,0,-.5)
			var g=ground.call(o+Vector2(ahead.x,ahead.z))-ground.call(o-Vector2(ahead.x,ahead.z))
			steep=lerpf(steep,g,1.-exp(-dt*8.)) if dt>0. else g
			own/=1.+lerpf(1.1,.7,share())*absf(steep)
		stretch=clampf(own/long,.55,1.5)
		phase+=dt*speed/(long*stretch)
	pose(gait(speed,dt),body,dt)
func pose(p:Array,body:=Transform3D.IDENTITY,dt:=0.):
	for b in 13:f.turn[b]=Basis(p[0][b])
	# Running he holds himself straighter than the clip does.
	var up=0.
	if up>0.:
		var back=Basis(Vector3.RIGHT,up)
		for b in [F.CHEST,F.HEAD,F.ARM_L,F.ARM_R,F.FORE_L,F.FORE_R]:f.turn[b]=back*f.turn[b]
	if steep!=0.:
		var tip=Basis(Vector3.RIGHT,-clampf(steep,-.5,.5)*.38)
		for b in [F.CHEST,F.ARM_L,F.ARM_R,F.FORE_L,F.FORE_R]:f.turn[b]=tip*f.turn[b]
	f.at[0]=F.JOINT[0]+p[1]
	if not ground.is_null():
		tall=0.
	chain()
	if ground.is_null():
		var low=INF
		for t in F.TOUCH:low=minf(low,f.place(t[0],t[1]).y)
		for b in 13:f.at[b].y-=minf(low,0.) if false else low
	else:feet(body,dt)
	send()
func chain():
	for b in range(1,13):
		var up=F.PARENT[b]
		f.at[b]=f.at[up]+f.turn[up]*(F.JOINT[b]-F.JOINT[up])
func feet(body:Transform3D,dt:float):
	var low=[];var want=[];var hold=[];var n=[]
	for s in 2:
		var heel=f.place(F.FOOT_L+s,Vector3(-.1+.2*s,0,.07));var toe=f.place(F.FOOT_L+s,Vector3(-.1+.2*s,0,-.13))
		low.append(minf(heel.y,toe.y))
	var least=minf(low[0],low[1])
	# The clip's own air under the lower foot stays while he runs.
	var air=clampf(least,0.,.2)*smoothstep(3.,4.2,speed)
	var need=0.
	for s in 2:
		var a=f.at[F.FOOT_L+s]
		a.z=f.at[0].z+(a.z-f.at[0].z)*stretch
		var lift_=low[s]-least+air
		var w=body*Vector3(a.x,0,a.z)
		var on=1.-smoothstep(.012,.05,lift_)
		if on>.5 and speed>.05 and share()<.05:
			if lock[s]==null:lock[s]=Vector2(w.x,w.z)-Vector2(ease_[s].x,ease_[s].z)*0.
			ease_[s]=Vector3(lock[s].x-w.x,0,lock[s].y-w.z)
			if ease_[s].length()>.16:lock[s]=null
		else:
			lock[s]=null
			ease_[s]=ease_[s]*exp(-dt*14.)
		w+=ease_[s]
		var e=.12
		var h=ground.call(Vector2(w.x,w.z))
		var gx=(ground.call(Vector2(w.x+e,w.z))-ground.call(Vector2(w.x-e,w.z)))/(2.*e)
		var gz=(ground.call(Vector2(w.x,w.z+e))-ground.call(Vector2(w.x,w.z-e)))/(2.*e)
		var nn=(body.basis.inverse()*Vector3(-gx,1.,-gz)).normalized()
		n.append(Quaternion(Vector3.UP,nn))
		var local=body.affine_inverse()*Vector3(w.x,h,w.z)
		want.append(Vector3(local.x,a.y-least+air+local.y,local.z))
		hold.append(on)
	# The hip goes down until the lower foot reaches the ground, softly.
	for s in 2:
		var hip=f.at[F.THIGH_L+s]+Vector3(0,-least+air+tall,0)
		var flat=Vector2(want[s].x-hip.x,want[s].z-hip.z).length()
		var most=sqrt(maxf(.01,.829*.829-flat*flat))
		need=maxf(need,hip.y-(want[s].y+most))
	drop=lerpf(drop,need,1.-exp(-dt*16.)) if dt>0. else need
	for b in 13:f.at[b].y+=-least+air-maxf(drop,need-.03)+tall
	for s in 2:leg(s,want[s],n[s],hold[s])
func leg(s:int,goal:Vector3,tilt:Quaternion,on:float):
	var hip=f.at[F.THIGH_L+s]
	var knee=f.at[F.SHIN_L+s]
	var a=(F.JOINT[F.SHIN_L+s]-F.JOINT[F.THIGH_L+s]).length()
	var b=(F.JOINT[F.FOOT_L+s]-F.JOINT[F.SHIN_L+s]).length()
	var line=goal-hip
	var far=clampf(line.length(),.2,a+b-.002)
	line=line.normalized()
	var pole=knee-(hip+f.at[F.FOOT_L+s])*.5+f.turn[F.HIP]*Vector3(0,0,-.05)
	pole=(pole-line*pole.dot(line)).normalized()
	var x=(a*a-b*b+far*far)/(2.*far)
	var k2=hip+line*x+pole*sqrt(maxf(0.,a*a-x*x))
	var end=hip+line*far
	var foot=f.turn[F.FOOT_L+s]
	f.turn[F.THIGH_L+s]=Basis(Quaternion((knee-hip).normalized(),(k2-hip).normalized()))*f.turn[F.THIGH_L+s]
	var was=(f.turn[F.SHIN_L+s]*(F.JOINT[F.FOOT_L+s]-F.JOINT[F.SHIN_L+s])).normalized()
	f.turn[F.SHIN_L+s]=Basis(Quaternion(was,(end-k2).normalized()))*f.turn[F.SHIN_L+s]
	f.at[F.SHIN_L+s]=k2
	f.at[F.FOOT_L+s]=end
	f.turn[F.FOOT_L+s]=Basis(Quaternion.IDENTITY.slerp(tilt,.35+.65*on))*foot
func send():
	for b in 13:
		var o=f.at[b]-f.turn[b]*F.JOINT[b]
		var m=f.turn[b]
		f.rows[b*3]=Vector4(m.x.x,m.y.x,m.z.x,o.x)
		f.rows[b*3+1]=Vector4(m.x.y,m.y.y,m.z.y,o.y)
		f.rows[b*3+2]=Vector4(m.x.z,m.y.z,m.z.z,o.z)
	f.material.set_shader_parameter("bones",f.rows)
static func has(n:String)->bool:
	bring()
	return data.clips.has(n)
static func find(part:String)->String:
	bring()
	for k in data.clips:
		if k.contains(part):return k
	return "Walk_Loop"
