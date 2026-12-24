extends SceneTree
# Lets a body of thirteen heavy parts fall and writes down how it did.
const F=preload("res://life/figure.gd")
const M=preload("res://life/motion.gd")
const Husk=preload("res://life/husk.gd")
const END:=[Vector3(0,1.1,0),Vector3(0,1.48,0),Vector3(0,1.72,-.01),null,null,null,null,null,null,null,null,null,null]
const MASS:=[11.,24.,5.,2.2,2.2,1.8,1.8,8.,8.,3.6,3.6,1.1,1.1]
const FAT:=[.1,.115,.1,.045,.045,.038,.038,.07,.07,.05,.05,.035,.035]
const HEFT:=[.2,.6,.08,.06,.06,.05,.05,.2,.2,.11,.11,.05,.05]
const HZ:=240
var parts=[]
var rest_q=[]
var f
func _init():go.call_deferred()
func quats()->Array:
	var row=[]
	for b in 13:row.append(f.turn[b].orthonormalized().get_rotation_quaternion())
	return row
func go():
	await process_frame
	Engine.physics_ticks_per_second=HZ;Engine.max_physics_steps_per_frame=8
	f=F.new();f.node=MeshInstance3D.new()
	Husk.starts={}
	var m=M.new(f)
	var out={}
	for name in OS.get_environment("NE").split(","):
		out[name]=await drop(m,name)
	var file=FileAccess.open(OS.get_environment("OUT"),FileAccess.WRITE);file.store_var(out);file.close()
	quit()
func far(b:int)->Vector3:
	match b:
		F.HIP,F.CHEST,F.HEAD:return END[b]
		F.ARM_L,F.ARM_R,F.THIGH_L,F.THIGH_R,F.SHIN_L,F.SHIN_R:return F.JOINT[b+2]
		F.FORE_L:return Vector3(-.222,.74,-.03)
		F.FORE_R:return Vector3(.222,.74,-.03)
	return F.JOINT[b]+Vector3(0,-.05,-.13)
func drop(m,name:String)->Dictionary:
	var world=Node3D.new();root.add_child(world)
	var floor_=StaticBody3D.new();var fs=CollisionShape3D.new();var bx=BoxShape3D.new();bx.size=Vector3(40,1,40);fs.shape=bx;fs.position.y=-.5;floor_.add_child(fs)
	floor_.physics_material_override=PhysicsMaterial.new();floor_.physics_material_override.friction=.95
	world.add_child(floor_)
	var runs=name.begins_with("run")
	var t0=.32 if runs else .1
	var pose=Husk.hunter(m,"run",t0) if runs else Husk.moment(m,"reach" if name.begins_with("front") else "idle",t0)
	f.settle(pose[0],-1.)
	parts=[];rest_q=quats()
	var go_=Vector3.ZERO
	if runs:go_=Vector3(0,0,-3.2)
	elif name.begins_with("front"):go_=Vector3(0,0,-1.2)
	for b in 13:
		var r=RigidBody3D.new()
		r.mass=MASS[b];r.inertia=Vector3.ONE*HEFT[b];r.can_sleep=false
		r.physics_material_override=PhysicsMaterial.new();r.physics_material_override.friction=.9
		r.linear_damp=.05;r.angular_damp=1.2
		var a=Vector3.ZERO;var e=far(b)-F.JOINT[b]
		var c=CollisionShape3D.new()
		if b in [F.HIP,F.CHEST]:
			var s=BoxShape3D.new();s.size=Vector3(.3,.2 if b==F.HIP else .36,.2);c.shape=s
			c.position=Vector3(0,.0 if b==F.HIP else .22,0)
		elif b==F.HEAD:
			var s=SphereShape3D.new();s.radius=.1;c.shape=s;c.position=Vector3(0,.13,-.01)
		elif b>=F.FOOT_L:
			var s=BoxShape3D.new();s.size=Vector3(.085,.06,.24);c.shape=s;c.position=Vector3(0,-.055,-.04)
		else:
			var s=CapsuleShape3D.new();s.radius=FAT[b];s.height=maxf(e.length()+FAT[b]*.8,FAT[b]*2.);c.shape=s
			c.position=e*.5;c.basis=Basis(Quaternion(Vector3.UP,e.normalized()))
		r.add_child(c)
		r.transform=Transform3D(f.turn[b].orthonormalized(),f.at[b]+Vector3(0,.004,0))
		r.linear_velocity=go_
		world.add_child(r);parts.append(r)
	for b in 13:for o in range(b+1,13):parts[b].add_collision_exception_with(parts[o])
	# The limbs do meet the trunk and one another's legs.
	for k in [F.FORE_L,F.FORE_R]:for o in [F.HIP,F.CHEST,F.THIGH_L,F.THIGH_R]:parts[k].remove_collision_exception_with(parts[o])
	for pair in [[F.SHIN_L,F.SHIN_R],[F.FOOT_L,F.FOOT_R],[F.THIGH_L,F.THIGH_R],[F.SHIN_L,F.FOOT_R],[F.SHIN_R,F.FOOT_L]]:parts[pair[0]].remove_collision_exception_with(parts[pair[1]])
	for b in range(1,13):
		var up=F.PARENT[b]
		var j=Generic6DOFJoint3D.new()
		world.add_child(j)
		# In the frame of the parent, so that the limits mean the same whatever the pose.
		j.global_transform=Transform3D(parts[up].basis,f.at[b]+Vector3(0,.004,0))
		var was=parts[b].basis
		parts[b].basis=parts[up].basis
		j.node_a=j.get_path_to(parts[up]);j.node_b=j.get_path_to(parts[b])
		parts[b].basis=was
		var lim=[-.2,.2,-.2,.2,-.2,.2]
		match b:
			F.CHEST:lim=[-.75,.3,-.4,.4,-.3,.3]
			F.HEAD:lim=[-.7,.6,-.8,.8,-.4,.4]
			F.ARM_L:lim=[-.9,2.6,-.5,.5,-1.5,.15]
			F.ARM_R:lim=[-.9,2.6,-.5,.5,-.15,1.5]
			F.FORE_L,F.FORE_R:lim=[.05,2.3,-.5,.5,-.05,.05]
			F.THIGH_L:lim=[-.35,2.,-.3,.3,-.6,.12]
			F.THIGH_R:lim=[-.35,2.,-.3,.3,-.12,.6]
			F.SHIN_L,F.SHIN_R:lim=[-2.3,-.03,-.05,.05,-.03,.03]
			F.FOOT_L,F.FOOT_R:lim=[-.8,.5,-.15,.15,-.15,.15]
		for i in 3:
			var ax=["x","y","z"][i]
			j.call("set_flag_"+ax,Generic6DOFJoint3D.FLAG_ENABLE_ANGULAR_LIMIT,false)
		parts[b].set_meta("lim",lim)
	var frames=[]
	var secs=2.6
	for n in int(secs*HZ):
		await physics_frame
		var t=n/float(HZ)
		push(name,t)
		muscle(name,t)
		if n%4==0:frames.append(parts.map(func(r):return r.transform))
	world.queue_free()
	await process_frame
	var fps=HZ/4.
	print("OUT ",name," ",frames.size()," hip ",frames[0][0].origin," -> ",frames[-1][0].origin," ",frames[-1][0].basis.get_euler())
	return {"fps":fps,"frames":frames.map(func(fr):return [fr.map(func(x):return x.basis.orthonormalized().get_rotation_quaternion()),fr[0].origin])}
func push(name:String,t:float):
	match name:
		"back":
			if t<.09:
				parts[F.CHEST].apply_force(Vector3(40,30,1450),parts[F.CHEST].basis*Vector3(-.07,.3,0))
				parts[F.HEAD].apply_central_force(Vector3(0,0,120))
		"front":
			if t<.1:parts[F.CHEST].apply_force(Vector3(-60,0,-900),parts[F.CHEST].basis*Vector3(.06,.3,0))
			if t<.14:for b in [F.FOOT_L,F.SHIN_L]:parts[b].apply_central_force(Vector3(0,0,95))
		"run":
			# The foot that comes forward catches on something.
			if t<.1:for b in [F.FOOT_L,F.SHIN_L,F.FOOT_R]:parts[b].apply_central_force(Vector3(0,10,190))
# Where the joints would like to be, and how hard they try.
func muscle(name:String,t:float):
	var give=smoothstep(0.,.2,t)
	var dead=smoothstep(.55,1.1,t)
	for b in range(1,13):
		var up=F.PARENT[b]
		var a=parts[up];var c=parts[b]
		var local=(a.basis.inverse()*c.basis).orthonormalized().get_rotation_quaternion()
		var from=(Quaternion(rest_q[up]).inverse()*Quaternion(rest_q[b])).normalized()
		var goal=from
		var hard=[0,260.,40.,30.,30.,16.,16.,160.,160.,110.,110.,30.,30.][b]
		var s=-1. if b in [F.ARM_L,F.THIGH_L,F.SHIN_L,F.FORE_L] else 1.
		var down=smoothstep(.3,.6,t)
		if b in [F.SHIN_L,F.SHIN_R]:
			# One knee gives before the other.
			var k=(1.35 if s<0. else .75) if name=="back" else ((1.2 if s<0. else .85) if name=="front" else (.8 if s<0. else 1.25))
			goal=Quaternion(Vector3.RIGHT,-lerpf(k,.35 if s<0. else .7,down));hard=lerpf(100.,34.,give)
		if b in [F.THIGH_L,F.THIGH_R]:
			var k=(.95 if s<0. else .35) if name=="back" else (.3 if s<0. else .1)
			goal=from.slerp(Quaternion(Vector3.RIGHT,lerpf(k,.35 if name=="back" and s<0. else .05,down))*Quaternion(Vector3.BACK,s*.16),give);hard=lerpf(150.,55.,give)
		if b in [F.ARM_L,F.ARM_R]:
			# Arms go out towards where the ground comes from.
			var k=(-.75 if s<0. else -.15) if name=="back" else (2.15 if s<0. else 1.35)
			goal=from.slerp(Quaternion(Vector3.RIGHT,k)*Quaternion(Vector3.BACK,s*(.45 if s<0. else .8)),smoothstep(.06,.32,t))
		if b in [F.FORE_L,F.FORE_R]:goal=Quaternion(Vector3.RIGHT,.6 if name!="back" else .35)
		if b==F.HEAD:goal=Quaternion(Vector3.RIGHT,.5 if name!="back" else -.5)
		if b==F.CHEST:goal=Quaternion(Vector3.RIGHT,-.25 if name=="back" else .02)
		hard*=lerpf(1.,.12,dead)
		var d=(goal*local.inverse()).normalized()
		if d.w<0.:d=-d
		var turn=Vector3(d.x,d.y,d.z)*2.*hard
		# The end of what a joint can do.
		var e=local.get_euler(EULER_ORDER_XYZ)
		var lim=c.get_meta("lim")
		var soft=[0,900.,250.,120.,120.,90.,90.,700.,700.,420.,420.,60.,60.][b]
		for i in 3:
			var over=0.
			if e[i]<lim[i*2]:over=lim[i*2]-e[i]
			elif e[i]>lim[i*2+1]:over=lim[i*2+1]-e[i]
			var axis=Vector3.ZERO;axis[i]=1.
			turn+=axis*over*soft
		var spin=a.angular_velocity-c.angular_velocity
		var w=a.basis*turn+spin*[0,14.,2.2,1.4,1.4,.5,.5,9.,9.,4.5,4.5,.5,.5][b]
		c.apply_torque(w);a.apply_torque(-w)
