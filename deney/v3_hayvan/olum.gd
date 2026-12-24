extends SceneTree
# Lets each animal drop dead in Godot's own physics, once from standing and once from a run,
# and writes down how it lay down. All at the size of an animal whose hip is one metre high.
const Beasts=preload("res://life/beasts.gd")
const Limbs=preload("res://life/limbs.gd")
const Pelts=preload("res://life/pelts.gd")
const HZ:=240
const PARTS:=[0,1,2,3,4,5,11,12,13,15,16,17,19,20,21,23,24,25]
const MASS:={0:18.,1:18.,2:26.,3:6.,4:4.,5:5.}
var parts={}
var form
func _init():go.call_deferred()
func mass(b:int)->float:
	if b<6:return MASS[b]
	return [3.4,1.8,1.2][(b-11)%4] if b<19 else [5.,2.6,1.4][(b-11)%4]
func go():
	await process_frame
	Engine.physics_ticks_per_second=HZ;Engine.max_physics_steps_per_frame=8
	var out={}
	for w in OS.get_environment("KIM").split(","):
		var kind=int(w.split(".")[0]);var male=w.ends_with(".1")
		var b=Beasts.body(kind,male)
		form=b.form;form.stride=Beasts.PACE[kind].stride
		Limbs.ready_(form)
		for name in ["fall","tumble"]:
			out[Beasts.FORMS[kind]+("1" if male else "0")+name]=await drop(b.mesh,name)
	var file=FileAccess.open(OS.get_environment("OUT"),FileAccess.WRITE);file.store_var(out);file.close()
	quit()
func drop(mesh:ArrayMesh,name:String)->Array:
	var world=Node3D.new();root.add_child(world)
	var fl=StaticBody3D.new();var fs=CollisionShape3D.new();var bx=BoxShape3D.new();bx.size=Vector3(60,1,60);fs.shape=bx;fs.position.y=-.5;fl.add_child(fs)
	fl.physics_material_override=PhysicsMaterial.new();fl.physics_material_override.friction=.9
	world.add_child(fl)
	var runs=name=="tumble" and not form.bird
	var q=Limbs.moment(form,"run" if runs else "stand",.62 if runs else 0.)
	if form.bird:q=Limbs.moment(form,"stand",0.)
	var all=Limbs.place(form,q)
	var k=1./form.hip
	# What hangs on each joint, as a hull.
	var a=mesh.surface_get_arrays(0)
	var cloud={}
	for b in PARTS:cloud[b]=PackedVector3Array()
	for i in a[Mesh.ARRAY_VERTEX].size():
		var u=a[Mesh.ARRAY_TEX_UV][i];var m=a[Mesh.ARRAY_TEX_UV2][i]
		if absf(m.y-.4)<.05 and form.get("hoofed",true)==false:continue
		var b=int(u.x if m.x>=.5 else u.y)
		var c=b
		if b>=11 and (b-11)%4==3:c=b-1
		if b>=6 and b<11:continue
		if form.bird and b<19 and b>=11:continue
		if absf(m.y-.4)<.05 and b==5:continue
		cloud[c].append((a[Mesh.ARRAY_VERTEX][i]-form.joints[c])*k*Vector3(.92,1.,1.))
	parts={}
	var have=PARTS.filter(func(b):return not (form.bird and b>=11 and b<19))
	for b in have:
		if cloud[b].size()<4:
			for o in [Vector3(.03,0,0),Vector3(-.03,0,0),Vector3(0,.03,.03),Vector3(0,-.03,.03),Vector3(0,0,-.03)]:cloud[b].append(o)
	for b in have:
		var r=RigidBody3D.new()
		r.mass=mass(b);r.can_sleep=false
		var box=AABB(cloud[b][0],Vector3.ZERO)
		for p in cloud[b]:box=box.expand(p)
		var s2=box.size*box.size
		var heft=[.6,.6,.8,.2,.14,.14][b] if b<6 else [.22,.12,.06][(b-11)%4]
		r.inertia=(Vector3(s2.y+s2.z,s2.x+s2.z,s2.x+s2.y)*r.mass/12.).max(Vector3.ONE*heft)
		r.center_of_mass_mode=RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
		r.center_of_mass=box.get_center()
		r.physics_material_override=PhysicsMaterial.new();r.physics_material_override.friction=.85
		r.linear_damp=.05;r.angular_damp=1.5
		var c=CollisionShape3D.new();var s=ConvexPolygonShape3D.new();s.points=cloud[b];s.margin=.004;c.shape=s;r.add_child(c)
		r.transform=Transform3D(all[b].basis.orthonormalized(),all[b].origin*k+Vector3(0,.012,0))
		if runs:r.linear_velocity=Vector3(0,.3,-4.2)
		world.add_child(r);parts[b]=r
	for x in have:for y in have:if x<y:parts[x].add_collision_exception_with(parts[y])
	# The legs do meet the trunk and each other.
	for x in have:for y in have:
		if x<y and y>=11 and (x<3 and (y-11)%4==2 or x>=11 and (x-11)/4!=(y-11)/4):parts[x].remove_collision_exception_with(parts[y])
	var rest={}
	for b in have:
		if b==0:continue
		var up=Limbs.FROM[b]
		var j=Generic6DOFJoint3D.new();world.add_child(j)
		j.global_transform=Transform3D(parts[up].basis,parts[b].position)
		var was=parts[b].basis;parts[b].basis=parts[up].basis
		j.node_a=j.get_path_to(parts[up]);j.node_b=j.get_path_to(parts[b]);parts[b].basis=was
		for ax in ["x","y","z"]:j.call("set_flag_"+ax,Generic6DOFJoint3D.FLAG_ENABLE_ANGULAR_LIMIT,false)
		rest[b]=(parts[up].basis.inverse()*parts[b].basis).get_rotation_quaternion()
	var frames=[]
	for n in int(2.6*HZ):
		await physics_frame
		var t=n/float(HZ)
		if t<.12:
			parts[2].apply_force(Vector3(-420,0,0 if not runs else 120),Vector3(0,.25,0))
			if runs:for b in [13,17]:if parts.has(b):parts[b].apply_central_force(Vector3(0,0,160))
		# A round bird would come to rest on its breast: it tips over to its side.
		if form.bird and t<.9 and parts[0].basis.y.y>-.1:
			for b in [0,1,2]:parts[b].apply_torque(Vector3(0,0,26.))
		for b in have:if b>0:muscle(b,t,rest[b],runs)
		if n%8==0:
			var fr={}
			for b in have:fr[b]=parts[b].transform
			frames.append(fr)
	world.queue_free();await process_frame
	var e=frames[-1]
	print("OUT ",form.hip," ",name," loin ",frames[0][0].origin.snapped(Vector3.ONE*.01)," -> ",e[0].origin.snapped(Vector3.ONE*.01)," up ",e[0].basis.y.snapped(Vector3.ONE*.01)," still ",(frames[-1][0].origin-frames[-8][0].origin).length())
	return frames
# Where the joints would like to be, and how hard they try: the legs fold, then all is limp.
const FOLD:={11:[-.45,1.3,-1.7],19:[.55,-1.1,.95]}
const LIMP:={11:[.62,.12,-.35],19:[-.62,-.1,.3]}
const LIMIT:=[[[-1.,1.],[-.25,2.2],[-2.2,.15]],[[-.9,1.3],[-1.9,.3],[-.4,1.6]]]
func muscle(b:int,t:float,from:Quaternion,runs:bool):
	var up=Limbs.FROM[b]
	var a=parts[up];var c=parts[b]
	var local=(a.basis.inverse()*c.basis).orthonormalized().get_rotation_quaternion()
	var goal=from
	var hard=0.
	var lim=[-.25,.25,-.25,.25,-.2,.2]
	var soft=700.
	var damp=8.
	var dead=smoothstep(.45,.95,t)
	if b<6:
		hard=[0,320.,320.,90.,50.,34.][b]
		damp=[0,16.,16.,5.,3.,2.][b]
		lim=[[],[-.3,.35,-.3,.3,-.2,.2],[-.35,.3,-.35,.35,-.2,.2],[-1.,.5,-.6,.6,-.35,.35],[-.6,.5,-.5,.5,-.3,.3],[-.7,.7,-.4,.4,-.3,.3]][b]
		if b>=3:
			goal=from.slerp(Quaternion(Vector3.RIGHT,lerpf([-.55,-.2,.1][b-3],[.12,.1,.12][b-3],dead)),smoothstep(.1,.6,t));hard*=lerpf(1.,.55,dead)
		else:hard*=lerpf(1.,.45,dead)
	else:
		var leg=(b-11)/4;var i=(b-11)%4;var hind=leg>1
		var key=19 if hind else 11
		# The near fore leg gives first, the far hind leg last.
		var late=[0.,.1,.07,.17][leg]*(.6 if runs else 1.)
		var give=smoothstep(late,late+.2,t)
		var loose=smoothstep(.4,.85,t)
		var way=[1.,.75,.8,1.][leg]
		goal=from.slerp(Quaternion(Vector3.RIGHT,lerpf(FOLD[key][i]*way,LIMP[key][i]+[.22,-.22,.18,-.2][leg],loose)),give)
		hard=[260.,170.,60.][i]*lerpf(1.,.3,give)*lerpf(1.,.4,dead)
		damp=[9.,4.5,1.6][i]
		var l=LIMIT[1 if hind else 0][i]
		lim=[l[0],l[1],-.12,.12,-.4 if i==0 else -.05,.4 if i==0 else .05]
		soft=[700.,420.,160.][i]
	var d=(goal*local.inverse()).normalized()
	if d.w<0.:d=-d
	var turn=Vector3(d.x,d.y,d.z)*2.*hard
	var e=local.get_euler(EULER_ORDER_XYZ)
	for i in 3:
		var over=0.
		if e[i]<lim[i*2]:over=lim[i*2]-e[i]
		elif e[i]>lim[i*2+1]:over=lim[i*2+1]-e[i]
		var axis=Vector3.ZERO;axis[i]=1.
		turn+=axis*over*soft
	var w=a.basis*turn+(a.angular_velocity-c.angular_velocity)*damp
	c.apply_torque(w);a.apply_torque(-w)
