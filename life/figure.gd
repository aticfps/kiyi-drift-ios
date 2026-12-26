extends RefCounted
# A person 1.78 m tall and seven and a half heads high: one mesh, bent at seventeen joints by
# the vertex shader. A movement is a list of joint angles; settle() turns the list into the
# joints, and puts whatever is lowest (soles, seat, back) on the ground.
# The figure faces -Z. Angles in radians, positive forward for limbs.
const BONES:=17
enum {HIP,CHEST,HEAD,ARM_L,ARM_R,FORE_L,FORE_R,THIGH_L,THIGH_R,SHIN_L,SHIN_R,FOOT_L,FOOT_R,WAIST,NECK,HAND_L,HAND_R}
const PARENT:=[-1,13,14,1,1,3,4,0,0,7,8,9,10,0,1,5,6]
# Every joint after the one it hangs on.
const ORDER:=[13,1,14,2,3,4,5,6,15,16,7,8,9,10,11,12]
# Meshes are built with the first thirteen; finish() shares out waist, neck and hands.
const FIRST:=13
const JOINT:=[Vector3(0,.96,0),Vector3(0,1.17,.006),Vector3(0,1.55,.008),
	Vector3(-.18,1.425,.012),Vector3(.18,1.425,.012),Vector3(-.208,1.15,.02),Vector3(.208,1.15,.02),
	Vector3(-.09,.92,0),Vector3(.09,.92,0),Vector3(-.096,.5,-.004),Vector3(.096,.5,-.004),
	Vector3(-.1,.085,.02),Vector3(.1,.085,.02),Vector3(0,1.,.01),Vector3(0,1.455,.012),Vector3(-.228,.87,-.01),Vector3(.228,.87,-.01)]
# What can touch the ground: joint, point at rest.
const TOUCH:=[[FOOT_L,Vector3(-.1,0,.07)],[FOOT_L,Vector3(-.1,0,-.13)],[FOOT_R,Vector3(.1,0,.07)],[FOOT_R,Vector3(.1,0,-.13)],
	[SHIN_L,Vector3(-.096,.47,-.06)],[SHIN_R,Vector3(.096,.47,-.06)],[HIP,Vector3(-.09,.85,.07)],[HIP,Vector3(.09,.85,.07)],
	[HIP,Vector3(-.18,.95,0)],[HIP,Vector3(.18,.95,0)],[HIP,Vector3(0,.95,.13)],[HIP,Vector3(0,.95,-.12)],
	[CHEST,Vector3(-.24,1.4,.0)],[CHEST,Vector3(.24,1.4,.0)],[CHEST,Vector3(0,1.34,.14)],[CHEST,Vector3(0,1.3,-.14)],
	[HEAD,Vector3(0,1.7,.11)],[HEAD,Vector3(-.085,1.7,0)],[HEAD,Vector3(.085,1.7,0)]]

# The joint angles, in this order.
enum {PITCH,YAW,ROLL,BEND,TWIST,LEAN,NOD,LOOK,TILT,SHRUG,LIFT,
	SWING_L,OUT_L,IN_L,ELBOW_L,SWING_R,OUT_R,IN_R,ELBOW_R,
	STEP_L,WIDE_L,KNEE_L,ANKLE_L,STEP_R,WIDE_R,KNEE_R,ANKLE_R,
	# The belly folded in, the neck pushed forward, each hand hanging at the wrist.
	CURL,CRANE,HANG_L,HANG_R,COUNT}

var node:MeshInstance3D
# What the right hand holds; bent by the same shader.
var tool:MeshInstance3D
var held:=""
var material=ShaderMaterial.new()
# Draws him once more as the dark line round him (life/ink.gdshader).
var ink=ShaderMaterial.new()
var turn:Array[Basis]=[]
var at:Array[Vector3]=[]
var rows=PackedVector4Array()
# A gun has a bone of its own, after the others: it lies in the shoulder and both hands go
# to it. In its own space the right palm is zero, the barrel runs along -Z, up is +Y.
const GUN:=BONES
var gun:=""
var gun_at:=Transform3D.IDENTITY
# How far the arms belong to it, 0..1. Without them it hangs in the right fist.
var gun_w:=0.
# Where it is: a point of the chest at rest, whether the butt (1) or the grip (0) lies there,
# then up, left and over, radians against the way he faces (life/motion.gd).
var pose:=PackedFloat32Array([.085,1.425,-.1,1.,0.,0.,0.])
# What each hand holds: from here, to there, how far. Names are of spots.
var left:=["fore","fore",0.]
var right:=["grip","grip",0.]
var left_w:=1.
var spots:={}
# A tool to strike with hangs on the same bone: held as before until a blow takes hold of it.
# hands: where both fists go when there is nothing in them.
const Bout=preload("res://life/bout.gd")
var blade:=""
# How far the arms are stretched with it: 0 as the pose has them, 1 straight.
var stretch:=0.
var blade_to:=Transform3D.IDENTITY
var hands:=[]
# The hip forward and down from where it stands.
var hip:=Vector2.ZERO
# How far the left hand has gone to the tool as well, 0..1.
var both:=0.
var slid:=1.
# Where it takes hold, from the right fist: away from it down the handle is minus.
const GRIP:={"stone_axe":Vector3(0,-.2,0),"axe":Vector3(0,-.2,0),"pitch_axe":Vector3(0,-.2,0),"iron_axe":Vector3(0,-.2,0),
	"shovel":Vector3(0,-.34,0),"stone_hoe":Vector3(0,-.3,0),"hoe":Vector3(0,-.32,0),"pickaxe":Vector3(0,-.24,0),"iron_pick":Vector3(0,-.24,0),"sledge":Vector3(0,-.26,0),
	"rake":Vector3(0,-.34,0),"pitchfork":Vector3(0,-.32,0),"scythe":Vector3(0,-.34,.01),"chainsaw":Vector3(-.06,-.2,-.12),"grinder":Vector3(-.03,-.13,.0),"power_drill":Vector3(-.03,-.05,-.05)}
const FIST_L:=Vector3(-.222,.775,-.03)
const FIST_R:=Vector3(.222,.775,-.03)

func _init():
	turn.resize(BONES)
	at.resize(BONES)
	rows.resize(BONES*3+3)
	material.shader=preload("res://life/figure.gdshader")
	ink.shader=preload("res://life/ink.gdshader")
	var none=PackedVector4Array()
	none.resize(6)
	material.set_shader_parameter("marks",none)

func build(parent:Node3D,outfit:Dictionary):
	node=MeshInstance3D.new()
	tool=MeshInstance3D.new()
	material.next_pass=ink
	for part in [node,tool]:
		part.material_override=material
		parent.add_child(part)
	dress(outfit)
	settle(stand())

# --- Joints -----------------------------------------------------------------------------

static func stand()->PackedFloat32Array:
	var q=PackedFloat32Array()
	q.resize(COUNT)
	q[OUT_L]=.07
	q[OUT_R]=.07
	q[ELBOW_L]=.16
	q[ELBOW_R]=.16
	return q

# Where a point of the body is now, in the figure's own frame.
func place(bone:int,rest:Vector3)->Vector3:
	return at[bone]+turn[bone]*(rest-JOINT[bone])

# Where something in the right fist is, so far from the fist.
func grasp(off:Vector3)->Vector3:
	return place(FORE_R,FIST_R+Vector3(span,0,0)+off)

func settle(q:PackedFloat32Array,floor_lift:=-1.):
	bend(q)
	# Between two running steps neither foot is down.
	lift(maxf(-lowest(),floor_lift)+q[LIFT])
	send()

func bend(q:PackedFloat32Array):
	turn[HIP]=Basis.from_euler(Vector3(q[PITCH],q[YAW],q[ROLL]))
	# Back and neck bend in two places each, half in the lower one.
	var bow=Basis.from_euler(Vector3(q[BEND]-stoop,q[TWIST],q[LEAN]))
	turn[WAIST]=turn[HIP]*halfway(bow)*Basis(Vector3.RIGHT,-q[CURL])
	turn[CHEST]=turn[HIP]*bow
	var nod=Basis.from_euler(Vector3(q[NOD]+stoop*.7+.1,q[LOOK],q[TILT]))
	turn[NECK]=turn[CHEST]*halfway(nod)*Basis(Vector3.RIGHT,-q[CRANE])
	turn[HEAD]=turn[CHEST]*nod
	turn[ARM_L]=turn[CHEST]*Basis(Vector3.BACK,-q[OUT_L])*Basis(Vector3.RIGHT,q[SWING_L])*Basis(Vector3.UP,-q[IN_L])
	# With both hands on it the tool comes before the middle of the body.
	turn[ARM_R]=turn[CHEST]*Basis(Vector3.UP,.42*both if GRIP.has(held) else 0.)*Basis(Vector3.BACK,q[OUT_R])*Basis(Vector3.RIGHT,q[SWING_R])*Basis(Vector3.UP,q[IN_R])
	turn[FORE_L]=turn[ARM_L]*Basis(Vector3.RIGHT,q[ELBOW_L])
	turn[FORE_R]=turn[ARM_R]*Basis(Vector3.RIGHT,q[ELBOW_R])
	turn[THIGH_L]=turn[HIP]*Basis(Vector3.BACK,-q[WIDE_L])*Basis(Vector3.RIGHT,q[STEP_L])
	turn[THIGH_R]=turn[HIP]*Basis(Vector3.BACK,q[WIDE_R])*Basis(Vector3.RIGHT,q[STEP_R])
	turn[SHIN_L]=turn[THIGH_L]*Basis(Vector3.RIGHT,-q[KNEE_L])
	turn[SHIN_R]=turn[THIGH_R]*Basis(Vector3.RIGHT,-q[KNEE_R])
	turn[FOOT_L]=turn[SHIN_L]*Basis(Vector3.RIGHT,q[ANKLE_L])
	turn[FOOT_R]=turn[SHIN_R]*Basis(Vector3.RIGHT,q[ANKLE_R])
	at[HIP]=JOINT[HIP]-Vector3(0.,hip.y,hip.x)
	for b in ORDER:
		var up=PARENT[b]
		var offset=JOINT[b]-JOINT[up]
		if b==ARM_L or b==ARM_R:offset.y+=q[SHRUG]
		at[b]=at[up]+turn[up]*offset
	if both>.002 and GRIP.has(held):reach(GRIP[held],both)
	if gun!="":shoulder()
	else:wield()
	# Last, for the arms may have been sent elsewhere; a hand that holds something stays firm.
	for s in 2:
		var hang=q[HANG_L+s] if s==0 or held=="" else 0.
		turn[HAND_L+s]=turn[FORE_L+s]*Basis(Vector3.RIGHT,-hang)
		at[HAND_L+s]=place(FORE_L+s,JOINT[HAND_L+s])

static func halfway(b:Basis)->Basis:return Basis(Quaternion.IDENTITY.slerp(b.get_rotation_quaternion(),.5))

# --- With a gun ---------------------------------------------------------------------------

func shoulder():
	var fist=place(FORE_R,FIST_R+Vector3(span,0,0))
	# In the hanging hand the barrel goes on along the forearm.
	gun_at=Transform3D(turn[FORE_R]*Basis(Vector3.RIGHT,-PI*.5),fist)
	if gun_w<=.002:return
	var way=Basis(Vector3.UP,pose[5])*Basis(Vector3.RIGHT,pose[4])*Basis(Vector3.BACK,pose[6])
	var pin=place(CHEST,Vector3(pose[0],pose[1],pose[2]))-way*(spots.butt*pose[3])
	gun_at=Transform3D(Basis(gun_at.basis.get_rotation_quaternion().slerp(way.get_rotation_quaternion(),gun_w)),gun_at.origin.lerp(pin,gun_w))
	arm(1,spot(right[0]).lerp(spot(right[1]),right[2]),Vector3(.62,-.95,.25),gun_w)
	if left_w>.002:arm(0,spot(left[0]).lerp(spot(left[1]),left[2]),Vector3(-.45,-1.,.1),gun_w*left_w)

# With something to strike with, or with the bare fists.
func wield():
	if blade!="":
		gun_at=Transform3D(turn[FORE_R]*Basis(Vector3.RIGHT,-PI*.5),place(FORE_R,FIST_R+Vector3(span,0,0)))
		if gun_w<=.002:return
		var low=Vector3(0.,-hip.y,0.)
		var two=Bout.WAYS[blade].has("left") and left_w>.5
		var grip=stretched(blade_to,low,two)
		gun_at=Transform3D(Basis(gun_at.basis.get_rotation_quaternion().slerp(blade_to.basis.get_rotation_quaternion(),gun_w)),gun_at.origin.lerp(grip+low,gun_w))
		arm(1,gun_at.origin,Vector3(.9,-.7,.35).lerp(Vector3(1.,.1,.35),stretch),gun_w)
		# What the arm cannot reach the tool does not either.
		gun_at.origin=gun_at.origin.lerp(place(FORE_R,FIST_R+Vector3(span,0,0)),gun_w)
		if Bout.WAYS[blade].has("left") and left_w>.002:arm(0,gun_at*Vector3(0.,0.,Bout.WAYS[blade].left),Vector3(-.8,-.8,.2).lerp(Vector3(-1.,-.15,.1),stretch),gun_w*left_w)
	elif gun_w>.002 and hands.size()==2:
		for s in 2:arm(s,hands[1-s]+Vector3(0.,-hip.y,0.),Vector3(-.5+s,-1.,.25),gun_w)

# The same grip as far out from the shoulders as the arms allow, by the share they are stretched.
func stretched(to:Transform3D,low:Vector3,two:bool)->Vector3:
	if stretch<=.002:return to.origin
	var span_=(JOINT[FORE_R]-JOINT[ARM_R]).length()+(FIST_R+Vector3(span,0,0)-JOINT[FORE_R]).length()-.012
	var from=(at[ARM_L]+at[ARM_R])*.5 if two else at[ARM_R]
	var second=to.basis*Vector3(0.,0.,Bout.WAYS[blade].get("left",0.))
	# The hips carry the hands along.
	var on=to.origin+low-Vector3(0.,0.,hip.x*stretch)
	var line=on-from
	var far=line.length()
	if far<.05:return to.origin
	line/=far
	# Out to where the first of the two arms is straight.
	var most=beyond(at[ARM_R]-from,line,span_)
	if two:most=minf(most,beyond(at[ARM_L]-from-second,line,span_))
	return on-low+line*(maxf(0.,most-far)*stretch+minf(0.,most-far))

# How far along a line from nought it is to the edge of a ball.
static func beyond(c:Vector3,line:Vector3,r:float)->float:
	var b=line.dot(c)
	var d=b*b-c.length_squared()+r*r
	return b+sqrt(d) if d>0. else 0.

# A named spot, in the figure's frame: on the gun, or at his belt.
func spot(name_:String)->Vector3:
	if name_=="belt":return place(HIP,Vector3(-.17,.97,-.11))
	if name_=="belt_r":return place(HIP,Vector3(.18,.97,-.1))
	return gun_at*spots.get(name_,Vector3.ZERO)

# Brings a palm to a point; pole: where the elbow hangs, from the chest.
func arm(s:int,goal:Vector3,pole:Vector3,share_:float):
	var up=ARM_L+s
	var low=FORE_L+s
	var from=at[up]
	var upper=JOINT[low]-JOINT[up]
	var lower=(FIST_R+Vector3(span,0,0) if s==1 else FIST_L-Vector3(span,0,0))-JOINT[low]
	var a=upper.length()
	var b=lower.length()
	var line=goal-from
	var far=clampf(line.length(),absf(a-b)+.02,a+b-.003)
	line=line.normalized()
	var x=(a*a-b*b+far*far)/(2.*far)
	pole=turn[HIP]*pole
	pole=(pole-line*pole.dot(line)).normalized()
	var elbow=from+line*x+pole*sqrt(maxf(0.,a*a-x*x))
	var hand=from+line*far
	var one=shift((turn[up]*upper).normalized(),(elbow-from).normalized(),share_)
	turn[up]=one*turn[up]
	turn[low]=one*turn[low]
	at[low]=from+turn[up]*upper
	turn[low]=shift((turn[low]*lower).normalized(),(hand-at[low]).normalized(),share_)*turn[low]

# A hand goes where its forearm went.
func follow(s:int):
	turn[HAND_L+s]=turn[FORE_L+s]
	at[HAND_L+s]=place(FORE_L+s,JOINT[HAND_L+s])

# What he holds hangs from the fist again, wherever that went.
func hang():
	gun_at=Transform3D(turn[FORE_R]*Basis(Vector3.RIGHT,-PI*.5),place(FORE_R,FIST_R+Vector3(span,0,0)))

# Partly back to what the joints were before, share: how much of the new stays.
func mix(before:Array[Basis],hip_:Vector3,share_:float):
	for b in BONES:turn[b]=Basis(before[b].get_rotation_quaternion().slerp(turn[b].get_rotation_quaternion(),share_))
	at[HIP]=hip_.lerp(at[HIP],share_)
	for b in ORDER:at[b]=at[PARENT[b]]+turn[PARENT[b]]*(JOINT[b]-JOINT[PARENT[b]])

func lowest()->float:
	var low=INF
	for t in TOUCH:low=minf(low,place(t[0],t[1]).y)
	return low

func lift(by:float):
	for b in BONES:at[b].y+=by
	gun_at.origin.y+=by

func send():
	for b in BONES:
		var o=at[b]-turn[b]*JOINT[b]
		var m=turn[b]
		rows[b*3]=Vector4(m.x.x,m.y.x,m.z.x,o.x)
		rows[b*3+1]=Vector4(m.x.y,m.y.y,m.z.y,o.y)
		rows[b*3+2]=Vector4(m.x.z,m.y.z,m.z.z,o.z)
	for k in 3:rows[BONES*3+k]=Vector4(gun_at.basis.x[k],gun_at.basis.y[k],gun_at.basis.z[k],gun_at.origin[k])
	material.set_shader_parameter("bones",rows)
	ink.set_shader_parameter("bones",rows)

# Hip and knee so that the ankle comes to goal, the knee bending the way it does; the sole
# follows the ground as far as it carries him.
func leg(s:int,goal:Vector3,ground:Quaternion,held_:float):
	var hip=at[THIGH_L+s]
	var knee=at[SHIN_L+s]
	var a=(JOINT[SHIN_L+s]-JOINT[THIGH_L+s]).length()
	var b=(JOINT[FOOT_L+s]-JOINT[SHIN_L+s]).length()
	var line=goal-hip
	var far=clampf(line.length(),.2,a+b-.002)
	line=line.normalized()
	var pole=knee-(hip+at[FOOT_L+s])*.5+turn[HIP]*Vector3(0,0,-.05)
	pole=(pole-line*pole.dot(line)).normalized()
	var x=(a*a-b*b+far*far)/(2.*far)
	var bent=hip+line*x+pole*sqrt(maxf(0.,a*a-x*x))
	var end=hip+line*far
	turn[THIGH_L+s]=shift((knee-hip).normalized(),(bent-hip).normalized(),1.)*turn[THIGH_L+s]
	var was=(turn[SHIN_L+s]*(JOINT[FOOT_L+s]-JOINT[SHIN_L+s])).normalized()
	turn[SHIN_L+s]=shift(was,(end-bent).normalized(),1.)*turn[SHIN_L+s]
	at[SHIN_L+s]=bent
	at[FOOT_L+s]=end
	turn[FOOT_L+s]=Basis(Quaternion.IDENTITY.slerp(ground,.7+.3*held_))*turn[FOOT_L+s]

# The left arm goes to a point of what the right hand holds, the elbow hanging out and down.
# Where it is too short for that, the hand slides up the handle towards the other one.
func reach(grip:Vector3,share_:float):
	var s=at[ARM_L]
	var upper=JOINT[FORE_L]-JOINT[ARM_L]
	var lower=FIST_L-Vector3(span,0,0)-JOINT[FORE_L]
	var a=upper.length()
	var b=lower.length()
	var goal=grasp(grip)
	var near=grasp(grip*.3)
	if goal.distance_to(s)>a+b-.004:
		var from=near-s
		var way=goal-near
		var k=from.dot(way)
		var root=k*k-way.length_squared()*(from.length_squared()-(a+b-.005)*(a+b-.005))
		slid=clampf((-k+sqrt(root))/way.length_squared(),0.,1.) if root>0. else 0.
		goal=near+way*slid
	else:slid=1.
	var line=goal-s
	var far=clampf(line.length(),absf(a-b)+.02,a+b-.004)
	line=line.normalized()
	var along=(a*a-b*b+far*far)/(2.*far)
	var side=sqrt(maxf(0.,a*a-along*along))
	var pole=turn[CHEST]*Vector3(-.62,-.78,.05)
	pole=(pole-line*pole.dot(line)).normalized()
	var elbow=s+line*along+pole*side
	var hand=s+line*far
	var one=shift((turn[ARM_L]*upper).normalized(),(elbow-s).normalized(),share_)
	turn[ARM_L]=one*turn[ARM_L]
	turn[FORE_L]=one*turn[FORE_L]
	at[FORE_L]=s+turn[ARM_L]*upper
	turn[FORE_L]=shift((turn[FORE_L]*lower).normalized(),(hand-at[FORE_L]).normalized(),share_)*turn[FORE_L]

# The shortest turn from one direction to another, or a part of it.
static func shift(from:Vector3,to:Vector3,share_:float)->Basis:
	var axis=from.cross(to)
	if axis.length()<.0001:return Basis.IDENTITY
	return Basis(axis.normalized(),from.angle_to(to)*share_)

# --- Mesh -------------------------------------------------------------------------------

const CLOTH:=1.
const GEAR:=.8
const SKIN:=.6
const FACE:=.4
var tone:=Color("c98f68")
# Hair to the shoulders.
var long:=false
# How the body is built and what the hair is like: one of HAIR.
var woman:=false
var style:=0
const HAIR:=["short","long","tail","knot","curls","bald"]
# Wider or narrower in the shoulder (metres), stronger or thinner in the limb (share), bent by
# age (radians); a beard with a body of its own.
var broad:=0.
var brawn:=0.
var stoop:=0.
var bearded:=false
# What somebody is like: wider in the shoulder, stronger in the limb, rounder, bent, taller.
const BUILDS:={"plain":[0.,0.,0.,0.,1.],"slim":[-.02,-.16,-.012,0.,1.02],"broad":[.03,.18,.004,0.,1.045],"heavy":[.022,.14,.075,-.04,.99],"old":[-.012,-.12,.014,.26,.95]}
# How much further out his hands hang than the fists below, which tools are drawn for.
var span:=.011
# The head is drawn a little over life, for the picture's sake: the shader takes it back.
const HEADS:=1.12
const NAPE:=Vector3(0,1.555,.004)
# What is missing: "arm" the left forearm, "leg" a trouser leg from the knee down.
var lacks:=[]
# Woven into what is being built, read by life/cloth.gdshaderinc; BARE is a scalp.
const WEAVE:={"plain":0,"stripes":1,"check":2,"camo":3,"knit":4,"bands":5,"denim":6,"side":7}
const BARE:=9.
var weave:=0.
# Worn over a sleeve, not instead of it.
const SLEEVELESS:=["vest","plate","hivis","apron"]

var verts:PackedVector3Array
var normals:PackedVector3Array
var colors:PackedColorArray
var joints:PackedVector2Array
var share:PackedVector2Array
var idx:PackedInt32Array

func add(p:Vector3,col:Color,kind:float,a:int,b:int,w:float)->int:
	verts.append(p)
	normals.append(Vector3.ZERO)
	colors.append(Color(col.r,col.g,col.b,kind))
	joints.append(Vector2(a,b))
	share.append(Vector2(w,weave))
	return verts.size()-1

# a, b, c counter-clockwise from outside.
func face(a:int,b:int,c:int):
	var n=(verts[b]-verts[a]).cross(verts[c]-verts[a])
	for i in [a,b,c]:normals[i]+=n
	idx.append_array(PackedInt32Array([a,c,b]))

# Rings from the bottom up: [centre, half width, half depth, joint, second joint, share].
# u x v must point along the tube. bow: how much squarer than an ellipse.
func tube(rings:Array,col:Color,kind:float,n:=8,u:=Vector3.RIGHT,v:=Vector3.FORWARD,ends:=3,bow:=0.):
	var first=verts.size()
	for r in rings:
		for i in n:
			var t=TAU*(i+.5)/n
			var x=cos(t)
			var y=sin(t)
			var k=1.+bow*absf(x*y)*2.
			add(r[0]+u*(x*r[1]*k)+v*(y*r[2]*k),col,kind,r[3],r[4],r[5])
	for j in rings.size()-1:
		for i in n:
			var a=first+j*n+i
			var b=first+j*n+(i+1)%n
			face(a,b,b+n)
			face(a,b+n,a+n)
	for end in 2:
		if ends&(1<<end)==0:continue
		var r=rings[0] if end==0 else rings.back()
		var m=add(r[0],col,kind,r[3],r[4],r[5])
		var start=first if end==0 else first+(rings.size()-1)*n
		for i in n:
			if end==0:face(m,start+(i+1)%n,start+i)
			else:face(m,start+i,start+(i+1)%n)

func box(c:Vector3,s:Vector3,col:Color,kind:float,bone:int,rot:=Basis.IDENTITY):
	var x=rot.x*s.x*.5
	var y=rot.y*s.y*.5
	var z=rot.z*s.z*.5
	for f in [[x,y,z],[-x,z,y],[y,z,x],[-y,x,z],[z,x,y],[-z,y,x]]:
		var o=c+f[0]
		var k=[]
		for q in [-f[1]-f[2],f[1]-f[2],f[1]+f[2],f[2]-f[1]]:k.append(add(o+q,col,kind,bone,bone,1.))
		face(k[0],k[1],k[2])
		face(k[0],k[2],k[3])

func begin():
	verts=PackedVector3Array()
	normals=PackedVector3Array()
	colors=PackedColorArray()
	joints=PackedVector2Array()
	share=PackedVector2Array()
	idx=PackedInt32Array()

# One of BUILDS.
func form(what:String):
	var b=BUILDS[what]
	broad=b[0]*.7-.018 if woman else b[0]
	brawn=b[1]
	girth=b[2]
	stoop=b[3]

# outfit: hat, neck, top, coat, legs, feet, hands, back -> {"cut","col"} or missing.
func dress(outfit:Dictionary):
	span=.011+broad+girth*.3
	begin()
	head(outfit.get("hat"),outfit.get("coat"))
	crown(outfit.get("hat"))
	if bearded:beard()
	if outfit.get("face")!=null:face_gear(outfit.face)
	for i in verts.size():
		var k=1. if joints[i].x==HEAD else 0.
		verts[i]=verts[i].lerp((verts[i]-NAPE)*HEADS+NAPE,k)
	torso(outfit)
	arms(outfit)
	legs(outfit)
	if outfit.get("neck")!=null:
		var c=outfit.neck.col
		tube([[Vector3(0,1.455,.005),.098,.095,CHEST,CHEST,1.],[Vector3(0,1.5,.0),.104,.1,CHEST,HEAD,.7],[Vector3(0,1.555,-.002),.09,.09,CHEST,HEAD,.4]],c,CLOTH,9)
		box(Vector3(.05,1.36,-.15),Vector3(.075,.2,.03),c.darkened(.12),CLOTH,CHEST)
	if outfit.get("back")!=null:pack(outfit.back)
	node.mesh=finish()
	# What he holds goes out with the hand.
	if held!="":
		var what=held
		held=""
		hold(what)

# What was made for hip and chest, chest and head, or forearm goes to the joints between as well.
func apart():
	for i in joints.size():
		var a=int(joints[i].x)
		var b=int(joints[i].y)
		var w=share[i].x
		for q in [[HIP,CHEST,WAIST],[CHEST,HEAD,NECK]]:
			if a==b or not (a==q[0] and b==q[1] or a==q[1] and b==q[0]):continue
			var up=1.-w if a==q[0] else w
			joints[i]=Vector2(q[0] if up<.5 else q[1],q[2])
			share[i].x=1.-2.*up if up<.5 else 2.*up-1.
			break
		if (a==FORE_L or a==FORE_R) and (a==b or w>.999):
			var hand=1.-smoothstep(.845,.892,verts[i].y)
			if hand>0.:
				joints[i]=Vector2(a,a-FORE_L+HAND_L)
				share[i].x=1.-hand

func finish(body:=true)->ArrayMesh:
	if body:apart()
	for i in normals.size():normals[i]=normals[i].normalized()
	var a=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=verts
	a[Mesh.ARRAY_NORMAL]=normals
	a[Mesh.ARRAY_COLOR]=colors
	a[Mesh.ARRAY_TEX_UV]=joints
	a[Mesh.ARRAY_TEX_UV2]=share
	a[Mesh.ARRAY_INDEX]=idx
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	# Lying down or reaching out it leaves the space it was built in.
	mesh.custom_aabb=AABB(Vector3(-1.9,-.3,-1.9),Vector3(3.8,2.6,3.8))
	return mesh

# Put something in the right hand, "" for nothing.
const GUNS:=["pistol","revolver","shotgun","sawn","rifle","carbine","smg"]
func hold(what:String):
	var id=what.split("+")[0].trim_suffix("_up")
	# How it is held is not in its shape: up and down are the same mesh.
	if id in GUNS:what=what.replace("_up","")
	if what==held:return
	held=what
	gun=id if id in GUNS else ""
	blade=id if Bout.WAYS.has(id) else ""
	tool.visible=what!=""
	if what=="":return
	begin()
	# The fist closes around here; the forearm hangs, so forward is down the arm.
	var c=Vector3(.222,.775,-.03)
	# What is fixed to a gun follows its name: "rifle_up+scope".
	var fit=what.split("+")
	what=fit[0]
	if gun!="":
		forge(gun,fit)
		tool.mesh=finish(false)
		return
	match what:
		"lamp":
			box(c,Vector3(.038,.17,.038),Color("23282c"),GEAR,FORE_R)
			tube([[c+Vector3(0,-.125,0),.034,.034,FORE_R,FORE_R,1.],[c+Vector3(0,-.075,0),.024,.024,FORE_R,FORE_R,1.]],Color("3a4147"),GEAR,8)
			tube([[c+Vector3(0,-.131,0),.028,.028,FORE_R,FORE_R,1.],[c+Vector3(0,-.124,0),.03,.03,FORE_R,FORE_R,1.]],Color("fff3cf"),GEAR,8)
		"torch":
			# Across the fist, so it stands up when the forearm is held forward.
			tube([[c+Vector3(0,0,.12),.014,.014,FORE_R,FORE_R,1.],[c+Vector3(0,0,-.42),.019,.019,FORE_R,FORE_R,1.]],Color("6b4c33"),GEAR,6,Vector3.RIGHT,Vector3.UP)
			tube([[c+Vector3(0,0,-.38),.034,.034,FORE_R,FORE_R,1.],[c+Vector3(0,0,-.46),.047,.047,FORE_R,FORE_R,1.],[c+Vector3(0,0,-.56),.036,.036,FORE_R,FORE_R,1.]],Color("3a2c22"),GEAR,7,Vector3.RIGHT,Vector3.UP)
		"candle","oil_lamp":
			if what=="candle":tube([[c+Vector3(0,0,.05),.016,.016,FORE_R,FORE_R,1.],[c+Vector3(0,0,-.18),.015,.015,FORE_R,FORE_R,1.]],Color("ece0bd"),GEAR,6,Vector3.RIGHT,Vector3.UP)
			else:tube([[c+Vector3(0,0,-.03),.04,.04,FORE_R,FORE_R,1.],[c+Vector3(0,0,-.1),.065,.065,FORE_R,FORE_R,1.],[c+Vector3(0,0,-.16),.03,.03,FORE_R,FORE_R,1.]],Color("a85f3c"),GEAR,8,Vector3.RIGHT,Vector3.UP)
		"grenade","grenade_up":
			tube([[c+Vector3(0,.05,0),.024,.024,FORE_R,FORE_R,1.],[c+Vector3(0,.01,0),.037,.037,FORE_R,FORE_R,1.],[c+Vector3(0,-.035,0),.034,.034,FORE_R,FORE_R,1.],[c+Vector3(0,-.06,0),.016,.016,FORE_R,FORE_R,1.]],Color("4d5a38"),GEAR,8)
			box(c+Vector3(.02,-.03,-.02),Vector3(.014,.08,.02),Color("9aa4aa"),GEAR,FORE_R)
		"molotov","molotov_up":
			tube([[c+Vector3(0,.07,0),.042,.042,FORE_R,FORE_R,1.],[c+Vector3(0,-.11,0),.045,.045,FORE_R,FORE_R,1.],[c+Vector3(0,-.17,0),.018,.018,FORE_R,FORE_R,1.],[c+Vector3(0,-.22,0),.017,.017,FORE_R,FORE_R,1.]],Color("7fa08a"),GEAR,7)
			box(c+Vector3(0,-.26,0),Vector3(.045,.08,.045),Color("ffb347"),GEAR,FORE_R)
		"lasso","lasso_up":
			# Coiled up: three turns of rope in the hand; while the noose is whirled what is left of it.
			for k in (3 if what=="lasso" else 1):
				var r=.15-.012*k
				var last=Vector3.ZERO
				for i in 11:
					var t=TAU*i/10.
					var q=c+Vector3((k-1)*.022+.012*sin(t*2.),-r+cos(t)*r,sin(t)*r*.8)
					if i>0:tube([[last,.011,.011,FORE_R,FORE_R,1.],[q,.011,.011,FORE_R,FORE_R,1.]],Color("c9b182") if k!=1 else Color("b59c6c"),GEAR,4,Vector3.RIGHT,Vector3.UP if absf(cos(t))<.7 else Vector3.BACK)
					last=q
		"sling","sling_up":
			var end=Vector3(0,-.5,0) if what=="sling" else Vector3(0,.12,-.46)
			for s in [-.014,.014]:tube([[c+Vector3(s,0,0),.005,.005,FORE_R,FORE_R,1.],[c+end+Vector3(s,0,0),.005,.005,FORE_R,FORE_R,1.]],Color("6d4a30"),GEAR,3,Vector3.RIGHT,Vector3.BACK)
			box(c+end,Vector3(.07,.05,.05),Color("5a3a26") if what=="sling" else Color("8f8d84"),GEAR,FORE_R)
		"hammer","stone_hammer":
			tube([[c+Vector3(0,-.34,0),.014,.016,FORE_R,FORE_R,1.],[c+Vector3(0,.08,0),.014,.017,FORE_R,FORE_R,1.]],Color("8a6238"),GEAR,6)
			box(c+Vector3(-.02,-.34,0),Vector3(.13,.05,.05) if what=="hammer" else Vector3(.15,.085,.085),Color("59636b") if what=="hammer" else Color("85847c"),GEAR,FORE_R)
		"hoe","stone_hoe":
			tube([[c+Vector3(0,.3,0),.015,.015,FORE_R,FORE_R,1.],[c+Vector3(0,-.74,0),.016,.016,FORE_R,FORE_R,1.]],Color("a3743f") if what=="hoe" else Color("8a6238"),GEAR,6)
			box(c+Vector3(0,-.74,.07),Vector3(.16,.02,.15) if what=="hoe" else Vector3(.12,.03,.13),Color("7d878d") if what=="hoe" else Color("4b555d"),GEAR,FORE_R)
			if what=="stone_hoe":box(c+Vector3(0,-.72,.01),Vector3(.05,.07,.05),Color("c2a868"),GEAR,FORE_R)
		"pickaxe","iron_pick":
			tube([[c+Vector3(0,-.62,0),.017,.02,FORE_R,FORE_R,1.],[c+Vector3(0,.12,0),.014,.017,FORE_R,FORE_R,1.]],Color("a3743f"),GEAR,6)
			var steel=Color("7d878d") if what=="pickaxe" else Color("59636b")
			for s in [-1.,1.]:
				tube([[c+Vector3(0,-.6,0),.03,.026,FORE_R,FORE_R,1.],[c+Vector3(s*.16,-.575,0),.022,.018,FORE_R,FORE_R,1.],[c+Vector3(s*.31,-.5,0),.006 if s<0. else .026,.006,FORE_R,FORE_R,1.]],steel,GEAR,6,Vector3.UP,Vector3.BACK)
		"sledge":
			tube([[c+Vector3(0,-.66,0),.018,.02,FORE_R,FORE_R,1.],[c+Vector3(0,.16,0),.016,.018,FORE_R,FORE_R,1.]],Color("a3743f"),GEAR,6)
			box(c+Vector3(0,-.66,0),Vector3(.2,.095,.095),Color("4b555d"),GEAR,FORE_R)
			for s in [-1.,1.]:box(c+Vector3(s*.1,-.66,0),Vector3(.02,.08,.08),Color("9aa4aa"),GEAR,FORE_R)
		"saw","flint_saw":
			box(c+Vector3(0,-.02,0),Vector3(.03,.15,.1),Color("8a6238"),GEAR,FORE_R)
			# The blade stands on edge, its teeth towards the ground when the arm is held out.
			for i in 5:box(c+Vector3(0,-.13-i*.1,-.012+i*.006),Vector3(.006,.102,.1-i*.014),Color("aab4b9") if what=="saw" else Color("8a7350"),GEAR,FORE_R)
			for i in 10:box(c+Vector3(0,-.11-i*.05,.043-i*.0035),Vector3(.008,.02,.014),Color("6d767c") if what=="saw" else Color("4b555d"),GEAR,FORE_R)
		"wrench":
			box(c+Vector3(0,-.1,0),Vector3(.016,.3,.028),Color("9aa4aa"),GEAR,FORE_R)
			for s in [-1.,1.]:box(c+Vector3(0,-.27,s*.024),Vector3(.018,.06,.018),Color("aab4b9"),GEAR,FORE_R)
		"screwdriver","multitool":
			tube([[c+Vector3(0,.05,0),.018,.018,FORE_R,FORE_R,1.],[c+Vector3(0,-.06,0),.016,.016,FORE_R,FORE_R,1.]],Color("c8622e") if what=="screwdriver" else Color("6d767c"),GEAR,6)
			tube([[c+Vector3(0,-.06,0),.006,.006,FORE_R,FORE_R,1.],[c+Vector3(0,-.21,0),.005,.005,FORE_R,FORE_R,1.]],Color("c3ccd0"),GEAR,5)
		"pliers":
			for s in [-1.,1.]:
				tube([[c+Vector3(s*.024,.06,0),.009,.012,FORE_R,FORE_R,1.],[c+Vector3(s*.006,-.08,0),.01,.012,FORE_R,FORE_R,1.]],Color("2f5f8a"),GEAR,5)
				tube([[c+Vector3(s*.012,-.08,0),.012,.012,FORE_R,FORE_R,1.],[c+Vector3(s*.004,-.17,0),.006,.008,FORE_R,FORE_R,1.]],Color("9aa4aa"),GEAR,5)
		"rake":
			tube([[c+Vector3(0,.42,0),.015,.015,FORE_R,FORE_R,1.],[c+Vector3(0,-.86,0),.016,.016,FORE_R,FORE_R,1.]],Color("a3743f"),GEAR,6)
			box(c+Vector3(0,-.87,0),Vector3(.42,.03,.03),Color("8a6238"),GEAR,FORE_R)
			for i in 8:box(c+Vector3(-.19+i*.054,-.9,.045),Vector3(.012,.03,.09),Color("6d767c"),GEAR,FORE_R)
		"pitchfork":
			tube([[c+Vector3(0,.34,0),.016,.016,FORE_R,FORE_R,1.],[c+Vector3(0,-.68,0),.016,.016,FORE_R,FORE_R,1.]],Color("a3743f"),GEAR,6)
			box(c+Vector3(0,-.7,0),Vector3(.2,.02,.02),Color("59636b"),GEAR,FORE_R)
			for i in 4:tube([[c+Vector3(-.09+i*.06,-.69,0),.008,.008,FORE_R,FORE_R,1.],[c+Vector3(-.09+i*.06,-.86,.03),.008,.008,FORE_R,FORE_R,1.],[c+Vector3(-.09+i*.06,-1.02,.01),.003,.003,FORE_R,FORE_R,1.]],Color("8b949a"),GEAR,4)
		"scythe":
			tube([[c+Vector3(0,.36,.06),.016,.016,FORE_R,FORE_R,1.],[c+Vector3(0,-.3,0),.017,.017,FORE_R,FORE_R,1.],[c+Vector3(0,-1.,.08),.016,.016,FORE_R,FORE_R,1.]],Color("8a6238"),GEAR,6)
			box(c+Vector3(.0,.0,-.07),Vector3(.024,.024,.14),Color("8a6238"),GEAR,FORE_R)
			# The long blade lies flat, across to the left.
			tube([[c+Vector3(.02,-1.,.08),.05,.008,FORE_R,FORE_R,1.],[c+Vector3(-.26,-1.03,.04),.045,.006,FORE_R,FORE_R,1.],[c+Vector3(-.5,-1.02,-.04),.03,.005,FORE_R,FORE_R,1.],[c+Vector3(-.66,-.99,-.14),.004,.003,FORE_R,FORE_R,1.]],Color("aab4b9"),GEAR,4,Vector3.BACK,Vector3.UP)
		"chainsaw":
			box(c+Vector3(-.05,-.14,.02),Vector3(.15,.3,.19),Color("c8622e"),GEAR,FORE_R)
			box(c+Vector3(-.05,-.05,.0),Vector3(.12,.1,.14),Color("2b3033"),GEAR,FORE_R)
			tube([[c+Vector3(-.14,-.2,-.1),.012,.012,FORE_R,FORE_R,1.],[c+Vector3(.05,-.2,-.15),.012,.012,FORE_R,FORE_R,1.]],Color("23282a"),GEAR,5)
			box(c+Vector3(-.03,-.52,.03),Vector3(.022,.5,.1),Color("9aa4aa"),GEAR,FORE_R)
			box(c+Vector3(-.03,-.52,.03),Vector3(.014,.54,.125),Color("3a4147"),GEAR,FORE_R)
		"power_drill":
			box(c,Vector3(.036,.05,.13),Color("2b3033"),GEAR,FORE_R)
			box(c+Vector3(0,.02,.08),Vector3(.06,.1,.05),Color("23282a"),GEAR,FORE_R)
			box(c+Vector3(0,-.06,-.07),Vector3(.062,.19,.07),Color("2f7f86"),GEAR,FORE_R)
			tube([[c+Vector3(0,-.15,-.07),.022,.022,FORE_R,FORE_R,1.],[c+Vector3(0,-.2,-.07),.014,.014,FORE_R,FORE_R,1.]],Color("59636b"),GEAR,7)
			tube([[c+Vector3(0,-.2,-.07),.005,.005,FORE_R,FORE_R,1.],[c+Vector3(0,-.31,-.07),.004,.004,FORE_R,FORE_R,1.]],Color("c3ccd0"),GEAR,4)
		"grinder":
			tube([[c+Vector3(0,.12,0),.034,.034,FORE_R,FORE_R,1.],[c+Vector3(0,-.18,0),.036,.036,FORE_R,FORE_R,1.]],Color("c8a02e"),GEAR,7)
			box(c+Vector3(0,.15,0),Vector3(.07,.07,.08),Color("23282a"),GEAR,FORE_R)
			box(c+Vector3(0,-.21,.0),Vector3(.06,.08,.07),Color("59636b"),GEAR,FORE_R)
			tube([[c+Vector3(-.035,-.24,0),.11,.11,FORE_R,FORE_R,1.],[c+Vector3(-.047,-.24,0),.11,.11,FORE_R,FORE_R,1.]],Color("6b5a4a"),GEAR,12,Vector3.UP,Vector3.BACK)
		"sickle":
			tube([[c+Vector3(0,-.1,0),.014,.014,FORE_R,FORE_R,1.],[c+Vector3(0,.07,0),.016,.016,FORE_R,FORE_R,1.]],Color("8a6238"),GEAR,6)
			var bow=[]
			for i in 7:bow.append([c+Vector3(-.15+.15*cos(i*.5),-.12-.2*sin(i*.5)*1.,0),.004 if i>0 else .008,.022*(1.-i*.13),FORE_R,FORE_R,1.])
			for i in 6:tube([bow[i],bow[i+1]],Color("aab4b9"),GEAR,4,Vector3.RIGHT,Vector3.BACK)
		"stone_axe","axe","pitch_axe","iron_axe":
			# The handle goes on down the arm, the edge looks inward: the way it swings.
			if what=="iron_axe":what="axe"
			elif what=="pitch_axe":what="stone_axe"
			var wood=Color("8a6238") if what=="stone_axe" else Color("a3743f")
			tube([[c+Vector3(0,-.56,0),.017,.02,FORE_R,FORE_R,1.],[c+Vector3(0,.1,0),.014,.017,FORE_R,FORE_R,1.]],wood,GEAR,6)
			var h=c+Vector3(-.03,-.5,0)
			if what=="axe":
				box(h+Vector3(.03,0,0),Vector3(.07,.075,.042),Color("59636b"),GEAR,FORE_R)
				tube([[h+Vector3(.0,0,0),.036,.02,FORE_R,FORE_R,1.],[h+Vector3(-.12,0,0),.075,.004,FORE_R,FORE_R,1.]],Color("9aa4aa"),GEAR,6,Vector3.UP,Vector3.BACK)
			else:
				tube([[h+Vector3(.1,0,0),.026,.02,FORE_R,FORE_R,1.],[h+Vector3(.0,0,0),.044,.03,FORE_R,FORE_R,1.],[h+Vector3(-.1,0,0),.052,.007,FORE_R,FORE_R,1.]],Color("4b555d"),GEAR,6,Vector3.UP,Vector3.BACK)
				for d in [-.035,.0,.035]:box(c+Vector3(0,-.5+d,0),Vector3(.075,.016,.07),Color("c2a868"),GEAR,FORE_R)
		"club","bat","nailed_bat":
			if what=="nailed_bat":
				for i in 8:box(c+Vector3(cos(i*2.4)*.05,-.42-.035*i,sin(i*2.4)*.05),Vector3(.05,.01,.01) if i%2 else Vector3(.01,.01,.05),Color("9aa4aa"),GEAR,FORE_R)
			var bat=what!="club"
			tube([[c+Vector3(0,.09,0),.02,.02,FORE_R,FORE_R,1.],[c+Vector3(0,-.12,0),.014,.014,FORE_R,FORE_R,1.],[c+Vector3(0,-.45,0),.032,.032,FORE_R,FORE_R,1.],[c+Vector3(0,-.68,0),.036,.036,FORE_R,FORE_R,1.]],Color("c39a5e") if bat else Color("6b4c33"),GEAR,7)
			box(c,Vector3(.036,.15,.036),Color("2c2f33") if bat else Color("8a6a40"),GEAR,FORE_R)
		"shovel":
			tube([[c+Vector3(0,.32,0),.016,.016,FORE_R,FORE_R,1.],[c+Vector3(0,-.72,0),.017,.017,FORE_R,FORE_R,1.]],Color("a3743f"),GEAR,6)
			tube([[c+Vector3(0,-.68,0),.03,.012,FORE_R,FORE_R,1.],[c+Vector3(0,-.76,0),.1,.012,FORE_R,FORE_R,1.],[c+Vector3(0,-.92,0),.095,.008,FORE_R,FORE_R,1.],[c+Vector3(0,-1.02,0),.02,.004,FORE_R,FORE_R,1.]],Color("7d878d"),GEAR,6)
		"crowbar":
			tube([[c+Vector3(0,.12,0),.012,.012,FORE_R,FORE_R,1.],[c+Vector3(0,-.6,0),.012,.012,FORE_R,FORE_R,1.],[c+Vector3(-.05,-.66,0),.013,.013,FORE_R,FORE_R,1.],[c+Vector3(-.11,-.62,0),.014,.005,FORE_R,FORE_R,1.]],Color("8c3a32"),GEAR,6)
		"stone_knife","knife","iron_knife","bayonet":
			if what=="bayonet":box(c+Vector3(0,-.06,-.01),Vector3(.014,.016,.085),Color("3a3f3c"),GEAR,FORE_R)
			if what in ["iron_knife","bayonet"]:what="knife"
			box(c+Vector3(0,.0,-.01),Vector3(.026,.1,.03),Color("6b4c33"),GEAR,FORE_R)
			tube([[c+Vector3(0,-.18,-.01),.003,.004,FORE_R,FORE_R,1.],[c+Vector3(0,-.12,-.01),.006,.02,FORE_R,FORE_R,1.],[c+Vector3(0,-.05,-.01),.007,.022,FORE_R,FORE_R,1.]],Color("4b555d") if what=="stone_knife" else Color("aab4b9"),GEAR,6)
		"stone":
			tube([[c+Vector3(0,-.075,-.015),.03,.035,FORE_R,FORE_R,1.],[c+Vector3(0,-.02,-.015),.05,.055,FORE_R,FORE_R,1.],[c+Vector3(0,.035,-.015),.03,.035,FORE_R,FORE_R,1.]],Color("8f8d84"),GEAR,7)
		"bow0","bow1","bow2","bow3":
			# In the left fist, limbs along the third axis, the string towards the archer.
			var g=Vector3(-.222,.775,-.03)
			var d=int(what[3])
			var bend=.17+.05*d
			var pts=[]
			for i in 7:
				var u=(i-3)/3.
				pts.append(g+Vector3(0,bend*u*u,-.68*(1.-.03*d)*u))
			for i in 6:tube([[pts[i],.013,.013,FORE_L,FORE_L,1.],[pts[i+1],.013 if i<4 else .009,.013 if i<4 else .009,FORE_L,FORE_L,1.]],Color("8a6238"),GEAR,5,Vector3.RIGHT,Vector3.UP)
			box(g,Vector3(.034,.034,.12),Color("4a3527"),GEAR,FORE_L)
			var nock=g+Vector3(.012,bend+[0.,.17,.32,.47][d],0)
			for e in [pts[0],pts[6]]:tube([[e,.004,.004,FORE_L,FORE_L,1.],[nock,.004,.004,FORE_L,FORE_L,1.]],Color("d8d2bf"),GEAR,3,Vector3.RIGHT,Vector3.BACK)
			if d>0:
				tube([[nock,.008,.008,FORE_L,FORE_L,1.],[nock-Vector3(0,.76,0),.007,.007,FORE_L,FORE_L,1.],[nock-Vector3(0,.84,0),.002,.002,FORE_L,FORE_L,1.]],Color("c0a270"),GEAR,4)
				tube([[nock-Vector3(0,.02,0),.024,.004,FORE_L,FORE_L,1.],[nock-Vector3(0,.15,0),.012,.004,FORE_L,FORE_L,1.]],Color("e6ddca"),GEAR,4)
		"spear","spear_up":
			var s=-1. if what=="spear" else 1.
			tube([[c+Vector3(0,0,-.85*s),.015,.015,FORE_R,FORE_R,1.],[c+Vector3(0,0,.85*s),.019,.019,FORE_R,FORE_R,1.]],Color("7d5c39"),GEAR,6,Vector3.RIGHT,Vector3.UP)
			tube([[c+Vector3(0,0,.84*s),.028,.014,FORE_R,FORE_R,1.],[c+Vector3(0,0,.95*s),.034,.01,FORE_R,FORE_R,1.],[c+Vector3(0,0,1.1*s),.003,.003,FORE_R,FORE_R,1.]],Color("4b555d"),GEAR,6,Vector3.RIGHT,Vector3.UP)
			box(c+Vector3(0,0,.82*s),Vector3(.042,.042,.09),Color("c2a868"),GEAR,FORE_R)
		"rod":
			tube([[c+Vector3(0,0,.2),.016,.016,FORE_R,FORE_R,1.],[c+Vector3(0,0,-.9),.012,.012,FORE_R,FORE_R,1.],[c+Vector3(0,0,-1.92),.004,.004,FORE_R,FORE_R,1.]],Color("8a6a40"),GEAR,5,Vector3.RIGHT,Vector3.UP)
			box(c+Vector3(0,.02,-.12),Vector3(.05,.05,.07),Color("c2a868"),GEAR,FORE_R)
		"battery":
			# In both arms before the belly.
			var q=Vector3(0,1.02,-.36)
			box(q,Vector3(.27,.2,.19),Color("26323c"),GEAR,CHEST)
			box(q+Vector3(0,.11,0),Vector3(.275,.03,.195),Color("c9563f"),GEAR,CHEST)
		"tyre":
			tube([[Vector3(.31,1.28,-.02),.35,.35,CHEST,CHEST,1.],[Vector3(.49,1.28,-.02),.35,.35,CHEST,CHEST,1.]],Color("201d21"),GEAR,14,Vector3.UP,Vector3.BACK)
			tube([[Vector3(.488,1.28,-.02),.2,.2,CHEST,CHEST,1.],[Vector3(.5,1.28,-.02),.19,.19,CHEST,CHEST,1.]],Color("8d8a84"),GEAR,10,Vector3.UP,Vector3.BACK)
		"log","logs":
			for k in (2 if what=="logs" else 1):
				var y=1.58+.2*k
				var x=.2+.03*k
				tube([[Vector3(x,y,-.95),.105,.105,CHEST,CHEST,1.],[Vector3(x,y,.95),.118,.118,CHEST,CHEST,1.]],Color("4d3322"),GEAR,8,Vector3.UP,Vector3.RIGHT,0)
				for z in [-.95,.95]:tube([[Vector3(x,y,z-.004),.1,.1,CHEST,CHEST,1.],[Vector3(x,y,z+.004),.1,.1,CHEST,CHEST,1.]],Color("c79a63"),GEAR,8,Vector3.UP,Vector3.RIGHT)
	for i in verts.size():
		if joints[i].x==FORE_R:verts[i].x+=span
		elif joints[i].x==FORE_L:verts[i].x-=span
	if blade!="":
		# In its own room: the fist is nought and it points to minus z.
		var to=Basis(Vector3.RIGHT,PI*.5)
		for i in verts.size():
			if joints[i].x!=FORE_R:continue
			verts[i]=to*(verts[i]-FIST_R-Vector3(span,0,0))
			normals[i]=to*normals[i]
			joints[i]=Vector2(GUN,GUN)
	tool.mesh=finish(false)

# A small lamp clamped under a barrel, from the back to the glass.
# One stretch of a gun, from the butt to the barrel: [how far back, how high, half as wide,
# half as high, to the right].
func rail(rings:Array,col:Color,n:=6):
	tube(rings.map(func(r):return [Vector3(r[4] if r.size()>4 else 0.,r[1],r[0]),r[2],r[3],GUN,GUN,1.]),col,GEAR,n,Vector3.RIGHT,Vector3.UP)

func slab(at_:Vector3,size:Vector3,col:Color,tipped:=0.):
	box(at_,size,col,GEAR,GUN,Basis(Vector3.RIGHT,tipped))

# Each gun in its own space: the right palm is zero, the barrel along -Z.
func forge(id:String,fit:Array):
	var steel=Color("3c4247")
	var dark=Color("2a2f31")
	var pale=Color("59636b")
	var wood=Color("6e4527")
	var tip:=Vector3.ZERO
	# Height of the top, where glasses sit; how far forward; where a lamp hangs.
	var top:=.09
	var mid:=-.06
	var low:=Vector3(0,.01,-.42)
	match id:
		"rifle":
			wood=Color("7d5230")
			rail([[.30,-.035,.022,.058],[.27,-.033,.024,.056],[.12,-.012,.02,.034],[.02,.0,.018,.024],[-.05,.022,.022,.032],[-.14,.026,.022,.03],[-.56,.032,.018,.02],[-.58,.034,.014,.016]],wood)
			rail([[.05,.05,.013,.014],[-.02,.054,.018,.018],[-.16,.054,.018,.018],[-.20,.052,.013,.013],[-.80,.052,.0105,.0105]],steel)
			slab(Vector3(.034,.05,-.01),Vector3(.045,.015,.015),Color("9aa4aa"))
			slab(Vector3(.058,.042,-.01),Vector3(.018,.02,.02),Color("9aa4aa"))
			slab(Vector3(0,-.022,-.07),Vector3(.012,.012,.07),steel)
			slab(Vector3(0,.074,-.76),Vector3(.007,.024,.012),steel)
			tip=Vector3(0,.052,-.80)
			spots={"butt":Vector3(0,-.02,.30),"fore":Vector3(0,.0,-.30),"bolt":Vector3(.06,.05,.0),"back":Vector3(.06,.06,.09),"breech":Vector3(.01,.09,-.09),"eject":Vector3(.03,.07,-.09)}
		"shotgun","sawn":
			var cut_=id=="sawn"
			if cut_:rail([[.10,-.07,.016,.024],[.06,-.03,.019,.026],[.0,.0,.018,.026],[-.05,.02,.021,.03]],wood)
			else:rail([[.30,-.04,.022,.058],[.27,-.038,.024,.056],[.12,-.014,.02,.034],[.02,.0,.018,.024],[-.05,.02,.021,.03]],wood)
			rail([[-.02,.03,.014,.018],[-.05,.032,.024,.03],[-.15,.034,.025,.028]],Color("6b7378"))
			tip=Vector3(0,.045,-.44 if cut_ else -.80)
			for side in [-.014,.014]:rail([[-.14,.045,.0145,.0145,side],[tip.z,.045,.013,.013,side]],steel)
			rail([[-.16,.02,.022,.016],[-.24,.017,.026,.02],[-.34 if cut_ else -.42,.022,.02,.013]],wood)
			slab(Vector3(0,-.02,-.05),Vector3(.012,.012,.06),steel)
			top=.075
			mid=-.12
			low=Vector3(0,.0,-.36 if cut_ else -.5)
			spots={"butt":Vector3(0,-.02,.13 if cut_ else .30),"fore":Vector3(0,-.012,-.25 if cut_ else -.30),"breech":Vector3(0,.075,-.13),"eject":Vector3(0,.07,-.12)}
		"carbine","smg":
			var short=id=="smg"
			var end=.235 if short else .28
			rail([[end,.02,.017,.052],[end-.03,.026,.017,.046],[end-.05,.045,.014,.02],[.06,.05,.013,.015]],dark)
			rail([[.075,.045,.02,.034],[-.19,.045,.02,.034]],Color("454e49"))
			slab(Vector3(0,-.012,.008),Vector3(.026,.1,.04),dark,-.28)
			if short:
				rail([[-.18,.046,.02,.024],[-.27,.046,.019,.021]],dark)
				rail([[-.26,.05,.011,.011],[-.36,.05,.011,.011]],pale)
				slab(Vector3(0,-.075,-.115),Vector3(.02,.19,.036),dark,.08)
			else:
				rail([[-.18,.046,.023,.028],[-.45,.048,.021,.024]],dark)
				rail([[-.44,.052,.011,.011],[-.64,.052,.011,.011],[-.65,.052,.016,.016],[-.69,.052,.016,.016]],pale)
				slab(Vector3(0,-.045,-.115),Vector3(.02,.09,.05),dark,.06)
				slab(Vector3(0,-.115,-.127),Vector3(.02,.08,.048),dark,.24)
				slab(Vector3(0,.088,-.42),Vector3(.009,.03,.02),dark)
			slab(Vector3(0,.09,.03),Vector3(.016,.026,.03),dark)
			tip=Vector3(0,.052,-.36 if short else -.69)
			top=.1
			low=Vector3(0,.012,-.2 if short else -.36)
			spots={"butt":Vector3(0,.02,end),"fore":Vector3(0,.012,-.215 if short else -.30),"mag":Vector3(0,-.12 if short else -.1,-.115),"slide":Vector3(-.03,.07,-.01),"breech":Vector3(0,.09,-.05),"eject":Vector3(.03,.06,-.06)}
		"pistol":
			slab(Vector3(0,-.012,.004),Vector3(.028,.105,.045),Color("2a2320"),-.2)
			slab(Vector3(0,.052,-.07),Vector3(.029,.036,.2),steel)
			slab(Vector3(0,.026,-.065),Vector3(.025,.02,.16),dark)
			slab(Vector3(0,.008,-.055),Vector3(.01,.01,.05),dark)
			slab(Vector3(0,.075,-.155),Vector3(.007,.012,.01),dark)
			tip=Vector3(0,.054,-.175)
			top=.08
			low=Vector3(0,.012,-.09)
			spots={"butt":Vector3.ZERO,"fore":Vector3(-.036,-.018,-.012),"mag":Vector3(0,-.075,.02),"slide":Vector3(0,.07,.02),"breech":Vector3(0,.07,-.04),"eject":Vector3(.02,.06,-.05)}
		"revolver":
			slab(Vector3(0,-.02,.012),Vector3(.028,.105,.042),Color("5a3a22"),-.3)
			slab(Vector3(0,.045,-.035),Vector3(.02,.06,.11),steel)
			rail([[-.02,.046,.026,.026],[-.085,.046,.026,.026]],Color("6d767c"),8)
			rail([[-.08,.058,.014,.018],[-.25,.06,.0125,.014]],Color("7d878d"))
			slab(Vector3(0,.004,-.045),Vector3(.01,.01,.05),steel)
			slab(Vector3(0,.08,-.235),Vector3(.007,.014,.014),dark)
			slab(Vector3(0,.075,.018),Vector3(.01,.022,.016),dark)
			tip=Vector3(0,.06,-.25)
			top=.085
			low=Vector3(0,.03,-.15)
			spots={"butt":Vector3.ZERO,"fore":Vector3(-.036,-.018,-.006),"breech":Vector3(-.03,.05,-.05),"eject":Vector3(0,.05,-.02)}
	if fit.has("scope"):
		var y=top+.025
		slab(Vector3(0,top,mid-.06),Vector3(.012,.03,.016),dark)
		slab(Vector3(0,top,mid+.05),Vector3(.012,.03,.016),dark)
		rail([[mid+.14,y,.021,.021],[mid+.09,y,.02,.02],[mid+.07,y,.014,.014],[mid-.08,y,.014,.014],[mid-.11,y,.026,.026],[mid-.18,y,.026,.026]],Color("1d2226"),8)
		rail([[mid-.18,y,.021,.021],[mid-.186,y,.02,.02]],Color("7fc4d8"),8)
	if fit.has("silencer"):
		rail([[tip.z+.03,tip.y,.021,.021],[tip.z-.17,tip.y,.021,.021]],Color("23282c"),7)
		tip.z-=.17
	if fit.has("choke"):rail([[tip.z+.05,tip.y,.031,.02],[tip.z-.03,tip.y,.029,.018]],Color("8d979c"),7)
	if fit.has("gunlamp"):
		rail([[low.z+.05,low.y-.02,.015,.015],[low.z-.05,low.y-.02,.019,.019]],Color("2c3236"),7)
		rail([[low.z-.05,low.y-.02,.016,.016],[low.z-.056,low.y-.02,.015,.015]],Color("fff3cf"),7)
	if fit.has("strap"):
		var from=Vector3(0,-.07,.24)
		var last=from
		for k in range(1,7):
			var to=from.lerp(Vector3(0,.01,-.44),k/6.)+Vector3(0,-.15*sin(k*PI/6.),0)
			tube([[last,.012,.005,GUN,GUN,1.],[to,.012,.005,GUN,GUN,1.]],Color("5a3a26"),GEAR,4,Vector3.RIGHT,Vector3.UP)
			last=to
	spots.grip=Vector3.ZERO
	spots.muzzle=tip

# Hair that stands off the head or hangs from it.
func crown(hat):
	var c=Color(1,1,1)
	if hat!=null and hat.cut=="kerchief":return
	if HAIR[style]!="bald":mop(hat)
	match HAIR[style] if style>0 else ("long" if long else "short"):
		"long":locks()
		"tail":
			tube([[Vector3(0,1.74,.1),.034,.03,HEAD,HEAD,1.],[Vector3(0,1.715,.145),.03,.03,HEAD,HEAD,1.],[Vector3(0,1.6,.15),.036,.03,HEAD,HEAD,1.],[Vector3(0,1.47,.13),.028,.022,HEAD,CHEST,.6],[Vector3(0,1.4,.13),.008,.008,HEAD,CHEST,.4]],c,.2,7)
		"knot":tube([[Vector3(0,1.71,.115),.02,.02,HEAD,HEAD,1.],[Vector3(0,1.735,.125),.046,.044,HEAD,HEAD,1.],[Vector3(0,1.775,.12),.044,.042,HEAD,HEAD,1.],[Vector3(0,1.8,.112),.018,.018,HEAD,HEAD,1.]],c,.2,8)
		"curls":
			if hat!=null:return
			tube([[Vector3(0,1.63,.055),.075,.06,HEAD,HEAD,1.],[Vector3(0,1.68,.04),.106,.092,HEAD,HEAD,1.],[Vector3(0,1.75,.022),.115,.118,HEAD,HEAD,1.],[Vector3(0,1.81,.016),.092,.102,HEAD,HEAD,1.],[Vector3(0,1.845,.016),.04,.045,HEAD,HEAD,1.]],c,.2,10)

# The hair itself: a cap that sits high on the brow and low on the neck.
func mop(hat):
	var c=Color(1,1,1)
	var how=HAIR[style] if style>0 else ("long" if long else "short")
	# Under a hat only what shows below it.
	var top=.03 if hat!=null else 1.
	var tip=.8
	var up=Vector3(0,cos(tip),sin(tip))
	var fore=Vector3(0,sin(tip),-cos(tip))
	var full={"short":1.,"long":1.05,"tail":.98,"knot":.98,"curls":1.12}.get(how,1.)
	var rings=[]
	for d in [-.018,.012,.045,.074,.094,.104]:
		if d>top:break
		var k=sqrt(maxf(.03,1.-pow(maxf(d,0.)/.108,2.)))
		rings.append([Vector3(0,1.712,.016)+up*d,.0905*full*k,.108*full*k,HEAD,HEAD,1.])
	if rings.size()<2:rings.append([Vector3(0,1.715,.01)+up*.02,.088,.11,HEAD,HEAD,1.])
	tube(rings,c,.2,12,Vector3.RIGHT,fore)
	if hat!=null:return
	if not woman and how=="short":
		# Swept to one side over the brow, short at the ears.
		tube([[Vector3(-.052,1.772,-.078),.018,.02,HEAD,HEAD,1.],[Vector3(-.01,1.797,-.086),.03,.026,HEAD,HEAD,1.],[Vector3(.046,1.785,-.07),.024,.024,HEAD,HEAD,1.]],c,.2,7,Vector3.UP,Vector3.BACK)
	elif woman and how!="curls":
		for s in [-1.,1.]:tube([[Vector3(.07*s,1.7,-.07),.012,.018,HEAD,HEAD,1.],[Vector3(.05*s,1.755,-.092),.022,.018,HEAD,HEAD,1.],[Vector3(.008*s,1.792,-.075),.022,.02,HEAD,HEAD,1.]],c,.2,6)

func beard():
	tube([[Vector3(0,1.55,-.062),.026,.022,HEAD,HEAD,1.],[Vector3(0,1.578,-.056),.05,.05,HEAD,HEAD,1.],[Vector3(0,1.612,-.042),.066,.068,HEAD,HEAD,1.],[Vector3(0,1.642,-.022),.073,.08,HEAD,HEAD,1.]],Color(1,1,1),.2,10)

func locks():
	var c=Color(1,1,1)
	tube([[Vector3(0,1.4,.085),.062,.022,CHEST,HEAD,.35],[Vector3(0,1.5,.082),.082,.034,HEAD,HEAD,1.],[Vector3(0,1.62,.062),.088,.05,HEAD,HEAD,1.],[Vector3(0,1.74,.05),.08,.07,HEAD,HEAD,1.],[Vector3(0,1.79,.03),.04,.05,HEAD,HEAD,1.]],c,.2,8)
	for s in [-1.,1.]:tube([[Vector3(.07*s,1.46,.0),.012,.022,HEAD,HEAD,1.],[Vector3(.082*s,1.58,.01),.016,.036,HEAD,HEAD,1.],[Vector3(.074*s,1.73,.01),.018,.05,HEAD,HEAD,1.]],c,.2,6)

func head(hat,coat):
	tube([[Vector3(0,1.44,.012),.064,.062,CHEST,HEAD,1.],[Vector3(0,1.51,.008),.057,.06,CHEST,HEAD,.45],[Vector3(0,1.59,-.004),.055,.062,HEAD,HEAD,1.]],tone.darkened(.12),SKIN,8,Vector3.RIGHT,Vector3.FORWARD,0)
	var skull=[]
	for r in [[1.566,.03,.03,-.055],[1.583,.05,.062,-.034],[1.615,.064,.084,-.017],[1.655,.0715,.096,-.008],[1.695,.0765,.102,-.001],[1.735,.0785,.105,.004],[1.765,.0715,.094,.006],[1.785,.053,.071,.006],[1.797,.024,.034,.004]]:
		skull.append([Vector3(0,r[0],r[3]),r[1],r[2],HEAD,HEAD,1.])
	if HAIR[style]=="bald":weave=BARE
	tube(skull,tone.lightened(.05),FACE,14)
	weave=0.
	# Nose and ears.
	var a=add(Vector3(-.0145,1.658,-.095),tone.lightened(.05),SKIN,HEAD,HEAD,1.)
	var b=add(Vector3(.0145,1.658,-.095),tone.lightened(.05),SKIN,HEAD,HEAD,1.)
	var c=add(Vector3(0,1.66,-.126),tone.lightened(.08),SKIN,HEAD,HEAD,1.)
	var d=add(Vector3(0,1.705,-.098),tone.lightened(.05),SKIN,HEAD,HEAD,1.)
	face(c,b,d)
	face(a,c,d)
	face(a,b,c)
	for s in [-1.,1.]:box(Vector3(.079*s,1.688,.008),Vector3(.016,.05,.03),tone.darkened(.08),SKIN,HEAD)
	if hat!=null:
		var h=hat.col
		match hat.cut:
			"cap":
				tube([[Vector3(0,1.728,.004),.083,.11,HEAD,HEAD,1.],[Vector3(0,1.768,.006),.08,.105,HEAD,HEAD,1.],[Vector3(0,1.797,.006),.058,.078,HEAD,HEAD,1.],[Vector3(0,1.808,.006),.02,.028,HEAD,HEAD,1.]],h,CLOTH,12)
				tube([[Vector3(0,1.726,-.2),.03,.004,HEAD,HEAD,1.],[Vector3(0,1.732,-.17),.062,.007,HEAD,HEAD,1.],[Vector3(0,1.74,-.08),.078,.009,HEAD,HEAD,1.]],h.darkened(.25),CLOTH,8,Vector3.RIGHT,Vector3.UP)
			"hard":
				tube([[Vector3(0,1.72,.004),.1,.13,HEAD,HEAD,1.],[Vector3(0,1.735,.004),.098,.126,HEAD,HEAD,1.],[Vector3(0,1.79,.006),.088,.108,HEAD,HEAD,1.],[Vector3(0,1.83,.006),.055,.07,HEAD,HEAD,1.],[Vector3(0,1.842,.006),.02,.026,HEAD,HEAD,1.]],h,GEAR,14)
				box(Vector3(0,1.722,-.14),Vector3(.13,.012,.07),h.darkened(.08),GEAR,HEAD)
				box(Vector3(0,1.822,.006),Vector3(.03,.05,.15),h.lightened(.15),GEAR,HEAD)
			"flat":
				# Pulled forward over a short peak.
				tube([[Vector3(0,1.73,.008),.086,.112,HEAD,HEAD,1.],[Vector3(0,1.755,-.002),.1,.13,HEAD,HEAD,1.],[Vector3(0,1.785,-.006),.098,.126,HEAD,HEAD,1.],[Vector3(0,1.806,.006),.05,.07,HEAD,HEAD,1.]],h,CLOTH,12)
				tube([[Vector3(0,1.722,-.165),.045,.005,HEAD,HEAD,1.],[Vector3(0,1.735,-.09),.076,.008,HEAD,HEAD,1.]],h.darkened(.3),CLOTH,8,Vector3.RIGHT,Vector3.UP)
			"kerchief":
				# Round the face and down over the neck, knotted under the chin.
				tube([[Vector3(0,1.4,.07),.11,.06,CHEST,CHEST,1.],[Vector3(0,1.49,.05),.105,.075,HEAD,CHEST,.6],[Vector3(0,1.57,.03),.086,.086,HEAD,HEAD,1.],[Vector3(0,1.66,.03),.092,.1,HEAD,HEAD,1.],[Vector3(0,1.74,.014),.09,.115,HEAD,HEAD,1.],[Vector3(0,1.79,.01),.07,.09,HEAD,HEAD,1.],[Vector3(0,1.812,.01),.026,.034,HEAD,HEAD,1.]],h,CLOTH,12)
				box(Vector3(0,1.55,-.07),Vector3(.09,.05,.05),h.darkened(.14),CLOTH,HEAD)
				for q in [Vector3(-.06,1.77,-.05),Vector3(.05,1.79,-.02),Vector3(0,1.76,-.1),Vector3(-.08,1.69,.05),Vector3(.085,1.68,.05),Vector3(.0,1.6,.115),Vector3(-.05,1.5,.12),Vector3(.06,1.45,.12)]:box(q,Vector3(.036,.03,.036),h.lightened(.45),CLOTH,HEAD)
			"straw":
				tube([[Vector3(0,1.722,.0),.2,.215,HEAD,HEAD,1.],[Vector3(0,1.738,.0),.196,.21,HEAD,HEAD,1.],[Vector3(0,1.748,.004),.09,.115,HEAD,HEAD,1.],[Vector3(0,1.81,.006),.078,.1,HEAD,HEAD,1.],[Vector3(0,1.83,.006),.03,.04,HEAD,HEAD,1.]],h,CLOTH,14)
				tube([[Vector3(0,1.752,.004),.092,.117,HEAD,HEAD,1.],[Vector3(0,1.77,.004),.089,.113,HEAD,HEAD,1.]],h.darkened(.4),CLOTH,12)
			"helmet":
				tube([[Vector3(0,1.705,.012),.104,.128,HEAD,HEAD,1.],[Vector3(0,1.722,.012),.102,.126,HEAD,HEAD,1.],[Vector3(0,1.775,.01),.095,.117,HEAD,HEAD,1.],[Vector3(0,1.815,.01),.07,.088,HEAD,HEAD,1.],[Vector3(0,1.836,.01),.026,.034,HEAD,HEAD,1.]],h,GEAR,14)
				tube([[Vector3(0,1.7,.012),.107,.131,HEAD,HEAD,1.],[Vector3(0,1.712,.012),.105,.129,HEAD,HEAD,1.]],h.darkened(.35),GEAR,14)
				for s in [-1.,1.]:
					box(Vector3(.092*s,1.69,.02),Vector3(.02,.05,.07),h.darkened(.12),GEAR,HEAD)
					box(Vector3(.066*s,1.62,-.012),Vector3(.008,.13,.016),Color("2b2723"),GEAR,HEAD,Basis(Vector3.BACK,.22*s))
				for q in [Vector3(-.05,1.79,-.062),Vector3(.056,1.775,-.05),Vector3(.01,1.76,-.1),Vector3(-.075,1.75,.05),Vector3(.07,1.785,.05)]:box(q,Vector3(.045,.028,.04),h.darkened(.28),GEAR,HEAD)
			"fur":
				tube([[Vector3(0,1.64,.018),.092,.1,HEAD,HEAD,1.],[Vector3(0,1.7,.014),.1,.112,HEAD,HEAD,1.],[Vector3(0,1.75,.006),.098,.124,HEAD,HEAD,1.],[Vector3(0,1.8,.006),.08,.1,HEAD,HEAD,1.],[Vector3(0,1.83,.006),.04,.05,HEAD,HEAD,1.]],h,CLOTH,12)
				tube([[Vector3(0,1.728,-.112),.07,.028,HEAD,HEAD,1.],[Vector3(0,1.775,-.112),.066,.022,HEAD,HEAD,1.]],h.lightened(.3),CLOTH,8)
			_:
				tube([[Vector3(0,1.706,.006),.0845,.112,HEAD,HEAD,1.],[Vector3(0,1.738,.006),.087,.114,HEAD,HEAD,1.]],h.lightened(.1),CLOTH,12)
				tube([[Vector3(0,1.736,.006),.083,.11,HEAD,HEAD,1.],[Vector3(0,1.775,.008),.079,.104,HEAD,HEAD,1.],[Vector3(0,1.808,.01),.055,.074,HEAD,HEAD,1.],[Vector3(0,1.825,.012),.018,.024,HEAD,HEAD,1.]],h,CLOTH,12)

# Before the eyes: a mask with its filter, or goggles on a strap.
func face_gear(g):
	var c=g.col
	tube([[Vector3(0,1.722,.004),.084,.111,HEAD,HEAD,1.],[Vector3(0,1.74,.004),.084,.111,HEAD,HEAD,1.]],Color("4a4433"),GEAR,12)
	if g.cut=="mask":
		tube([[Vector3(0,1.585,-.045),.045,.052,HEAD,HEAD,1.],[Vector3(0,1.625,-.034),.071,.08,HEAD,HEAD,1.],[Vector3(0,1.69,-.026),.08,.091,HEAD,HEAD,1.],[Vector3(0,1.735,-.022),.077,.091,HEAD,HEAD,1.]],c,GEAR,12)
		for s in [-1.,1.]:
			tube([[Vector3(.034*s,1.698,-.108),.025,.022,HEAD,HEAD,1.],[Vector3(.035*s,1.698,-.122),.024,.021,HEAD,HEAD,1.]],Color("8fb6b9"),GEAR,9,Vector3.RIGHT,Vector3.UP)
		tube([[Vector3(0,1.632,-.1),.03,.03,HEAD,HEAD,1.],[Vector3(0,1.622,-.142),.028,.028,HEAD,HEAD,1.]],c.lightened(.12),GEAR,9,Vector3.RIGHT,Vector3.UP)
		tube([[Vector3(.05,1.618,-.1),.034,.034,HEAD,HEAD,1.],[Vector3(.082,1.606,-.146),.037,.037,HEAD,HEAD,1.]],Color("59624f"),GEAR,10,Vector3.RIGHT,Vector3.UP)
		return
	box(Vector3(0,1.702,-.108),Vector3(.12,.045,.03),c,GEAR,HEAD)
	if g.cut=="nvg":
		for s in [-1.,1.]:
			tube([[Vector3(.031*s,1.7,-.115),.021,.021,HEAD,HEAD,1.],[Vector3(.031*s,1.696,-.185),.024,.024,HEAD,HEAD,1.]],c.lightened(.1),GEAR,8,Vector3.RIGHT,Vector3.UP)
			tube([[Vector3(.031*s,1.696,-.184),.018,.018,HEAD,HEAD,1.],[Vector3(.031*s,1.696,-.19),.017,.017,HEAD,HEAD,1.]],Color("74d487"),GEAR,8,Vector3.RIGHT,Vector3.UP)
	else:
		box(Vector3(0,1.7,-.142),Vector3(.13,.066,.055),c.lightened(.1),GEAR,HEAD)
		tube([[Vector3(0,1.7,-.165),.026,.026,HEAD,HEAD,1.],[Vector3(0,1.698,-.196),.028,.028,HEAD,HEAD,1.]],c,GEAR,9,Vector3.RIGHT,Vector3.UP)
		tube([[Vector3(0,1.698,-.195),.021,.021,HEAD,HEAD,1.],[Vector3(0,1.698,-.2),.02,.02,HEAD,HEAD,1.]],Color("d8683a"),GEAR,9,Vector3.RIGHT,Vector3.UP)

# Plates before and behind, pouches along the belly, shoulder straps.
func plates(c:Color):
	shell(.98,1.34,.036,c,GEAR)
	var front=-trunk(1.22)[1]-.036
	var back=trunk(1.22)[1]+.036
	box(Vector3(0,1.27,front-.012),Vector3(.27,.29,.034),c.lightened(.05),GEAR,CHEST)
	box(Vector3(0,1.27,back+.014),Vector3(.28,.32,.036),c.lightened(.03),GEAR,CHEST)
	for k in 3:
		box(Vector3((k-1)*.088,1.08,front-.028),Vector3(.076,.13,.05),c.darkened(.16),GEAR,CHEST)
		box(Vector3((k-1)*.088,1.135,front-.032),Vector3(.08,.036,.056),c.darkened(.28),GEAR,CHEST)
	for s in [-1.,1.]:
		box(Vector3(.105*s,1.44,-.005),Vector3(.06,.035,.25),c.darkened(.1),GEAR,CHEST)
		box(Vector3(.175*s,1.12,.0),Vector3(.045,.12,.14),c.darkened(.12),GEAR,CHEST)
	box(Vector3(.07,1.36,front-.036),Vector3(.06,.05,.02),Color("2c312f"),GEAR,CHEST)
	box(Vector3(.092,1.44,front-.02),Vector3(.008,.12,.008),Color("2c312f"),GEAR,CHEST)

# Half width, half depth and depth offset of the bare trunk at a height.
const TRUNK:=[[.84,.15,.1,.006],[.9,.168,.114,.012],[.98,.163,.108,.008],[1.08,.142,.096,.004],[1.17,.15,.103,.0],[1.28,.171,.116,-.002],[1.37,.177,.112,.003],[1.43,.156,.096,.008],[1.475,.098,.08,.01]]
# More or less around the waist, in metres.
var girth:=0.
func trunk(y:float)->Array:
	var bare=bare_trunk(y)
	if woman:
		# Narrower in shoulder and waist, broader in the hip.
		var chest=maxf(0.,1.-pow((y-1.29)/.12,2.))
		bare=[bare[0]*(1.-.12*smoothstep(1.2,1.36,y)*(1.-smoothstep(1.43,1.475,y))-.17*maxf(0.,1.-pow((y-1.12)/.15,2.))+.09*maxf(0.,1.-pow((y-.92)/.13,2.))),bare[1]*(1.-.05*smoothstep(1.,1.1,y))+.02*chest,bare[2]-.022*chest]
	# Shoulders, and a back that goes with them.
	var wide=broad*smoothstep(1.02,1.3,y)*(1.-smoothstep(1.33,1.46,y))
	bare=[bare[0]+wide+brawn*.03*smoothstep(1.1,1.3,y)*(1.-smoothstep(1.42,1.475,y)),bare[1]+maxf(0.,brawn)*.05*maxf(0.,1.-pow((y-1.3)/.2,2.)),bare[2]]
	if girth==0.:return bare
	var belly=girth*smoothstep(.82,1.02,y)*(1.-smoothstep(1.16,1.42,y))
	return [bare[0]+belly,bare[1]+belly*1.15,bare[2]-belly*.35]

static func bare_trunk(y:float)->Array:
	for i in range(1,TRUNK.size()):
		if y<=TRUNK[i][0]:
			var a=TRUNK[i-1]
			var b=TRUNK[i]
			var t=clampf((y-a[0])/(b[0]-a[0]),0.,1.)
			return [lerpf(a[1],b[1],t),lerpf(a[2],b[2],t),lerpf(a[3],b[3],t)]
	return [TRUNK.back()[1],TRUNK.back()[2],TRUNK.back()[3]]

# How far a garment stands off the trunk at a height. Shoulders carry the cloth: less room there.
func room(y:float,loose:float,from:=0.,flare:=0.)->float:
	return (loose+(maxf(0.,girth)*.35 if loose>0. else 0.))*(1.-.75*smoothstep(1.24,1.45,y))+flare*(1.-smoothstep(from,1.05,y))

# A garment around the trunk, `loose` metres away from it.
func shell(from:float,to:float,loose:float,col:Color,kind:float,flare:=0.):
	var rings=[]
	var ys=[from]
	for t in TRUNK:
		if t[0]>from+.02 and t[0]<to-.015:ys.append(t[0])
	ys.append(to)
	for y in ys:
		var s=trunk(maxf(y,.9) if flare>0. else y)
		var hip=1.-smoothstep(.98,1.17,y)
		var off=room(y,loose,from,flare)
		rings.append([Vector3(0,y,s[2]),s[0]+off,s[1]+off,HIP,CHEST,hip])
	tube(rings,col,kind,12,Vector3.RIGHT,Vector3.FORWARD,3,.06)

# Something sewn on in front, from x0 to x1 and y0 to y1: it lies on the garment as that lies on him.
func patch(x0:float,x1:float,y0:float,y1:float,loose:float,col:Color,kind:=CLOTH,out:=.007,flare:=0.):
	var first=verts.size()
	var n=maxi(1,ceili((y1-y0)/.055))
	for j in n+1:
		var y=lerpf(y0,y1,j/float(n))
		var s=trunk(y)
		var off=room(y,loose,.9,flare)
		var hip=1.-smoothstep(.98,1.17,y)
		for i in 3:
			var x=lerpf(x0,x1,i*.5)
			add(Vector3(x,y,s[2]-(s[1]+off)*sqrt(maxf(.05,1.-pow(x/(s[0]+off)/1.03,2.)))-out),col,kind,HIP,CHEST,hip)
	for j in n:
		for i in 2:
			var a=first+j*3+i
			face(a+1,a,a+3)
			face(a+1,a+3,a+4)

func torso(outfit):
	var top=outfit.get("top")
	var coat=outfit.get("coat")
	if top!=null:
		var loose={"tee":.01,"shirt":.014,"sweater":.022,"hoodie":.026}.get(top.cut,.014)
		weave=top.get("weave",0)
		# A shirt is tucked in, everything else hangs over the belt.
		var tucked=top.cut=="shirt" and outfit.get("legs")!=null and not outfit.legs.cut in ["skirt","track"]
		if tucked:shell(.975,1.475,loose,top.col,CLOTH)
		else:shell(.9,1.475,loose,top.col,CLOTH,.016)
		weave=0.
		if top.cut=="hoodie":
			# The hood lies on the shoulders, the pocket on the belly.
			tube([[Vector3(0,1.4,.09),.1,.06,CHEST,CHEST,1.],[Vector3(0,1.465,.085),.115,.075,CHEST,CHEST,1.],[Vector3(0,1.53,.075),.09,.055,CHEST,CHEST,1.]],top.col.darkened(.12),CLOTH,10)
			patch(-.1,.1,.975,1.085,loose,top.col.darkened(.16),CLOTH,.012,.016)
			for s in [-1.,1.]:box(Vector3(.03*s,1.36,-trunk(1.36)[1]-.026),Vector3(.01,.13,.008),top.col.lightened(.5),GEAR,CHEST)
		elif top.cut=="shirt" and (coat==null or coat.cut in SLEEVELESS):
			# The strip with the buttons, collar points and a breast pocket.
			patch(-.013,.013,1. if tucked else .92,1.44,loose,top.col.darkened(.3),CLOTH,.006,0. if tucked else .016)
			for s in [-1.,1.]:box(Vector3(.038*s,1.445,-.082),Vector3(.05,.05,.02),top.col.lightened(.2),CLOTH,CHEST,Basis(Vector3.BACK,.5*s))
			tube([[Vector3(0,1.45,.014),.082,.078,CHEST,CHEST,1.],[Vector3(0,1.492,.018),.074,.072,CHEST,CHEST,1.]],top.col.lightened(.14),CLOTH,10)
			patch(.042,.108,1.265,1.33,loose,top.col.darkened(.2))
		elif top.cut=="tee":tube([[Vector3(0,1.462,.01),.09,.08,CHEST,CHEST,1.],[Vector3(0,1.482,.01),.08,.074,CHEST,CHEST,1.]],top.col.darkened(.25),CLOTH,10)
		if top.cut in ["sweater","hoodie"]:
			var h=trunk(.9)
			tube([[Vector3(0,.878,h[2]),h[0]+loose+.004,h[1]+loose+.004,HIP,HIP,1.],[Vector3(0,.925,h[2]),h[0]+loose+.006,h[1]+loose+.006,HIP,HIP,1.]],top.col.darkened(.3),CLOTH,12,Vector3.RIGHT,Vector3.FORWARD,3,.06)
		if top.cut=="sweater":tube([[Vector3(0,1.455,.01),.08,.075,CHEST,CHEST,1.],[Vector3(0,1.5,.008),.074,.072,CHEST,CHEST,1.]],top.col.darkened(.12),CLOTH,9)
	else:shell(.9,1.475,0.,tone,SKIN)
	if coat==null:return
	var c=coat.col
	if coat.cut=="plate":
		plates(c)
		return
	if coat.cut=="apron":
		apron(c)
		return
	var thick={"jacket":.028,"parka":.042,"rain":.022,"vest":.03,"hivis":.026,"blazer":.022,"coat":.034,"lab":.022}.get(coat.cut,.028)
	weave=WEAVE.bands if coat.cut=="hivis" else coat.get("weave",0)
	shell(.86,1.478,thick,c,CLOTH)
	weave=0.
	if coat.cut in ["parka","rain","coat","lab"]:
		# The skirt follows the thigh on its own side.
		var rings=[]
		var hem={"coat":.5,"lab":.56}.get(coat.cut,.66)
		for y in [hem,lerpf(hem,.87,.48),.87]:
			var s=trunk(.9)
			rings.append([Vector3(0,y,s[2]),s[0]+thick+.028*(.87-y)/.21,s[1]+thick+.03*(.87-y)/.21,HIP,THIGH_L,lerpf(.42,1.,(y-hem)/(.87-hem))])
		var from=verts.size()
		tube(rings,c,CLOTH,12,Vector3.RIGHT,Vector3.FORWARD,1,.06)
		for i in range(from,verts.size()):
			if verts[i].x>0.:joints[i].y=THIGH_R
	if coat.cut in ["blazer","coat","lab"]:
		lapels(coat.cut,c,thick,top)
		return
	if coat.cut=="hivis":return
	# Collar or hood, zip, pockets, hem.
	if coat.cut=="jacket" or coat.cut=="vest":
		tube([[Vector3(0,1.45,.012),.093,.088,CHEST,CHEST,1.],[Vector3(0,1.52,.014),.086,.086,CHEST,CHEST,1.]],c.darkened(.32),CLOTH,10)
		var h=trunk(.88)
		tube([[Vector3(0,.845,h[2]),h[0]+thick+.006,h[1]+thick+.006,HIP,HIP,1.],[Vector3(0,.895,h[2]),h[0]+thick+.006,h[1]+thick+.006,HIP,HIP,1.]],c.darkened(.36),CLOTH,12,Vector3.RIGHT,Vector3.FORWARD,3,.06)
	else:
		var fur=c.lightened(.35) if coat.cut=="parka" else c.darkened(.12)
		tube([[Vector3(0,1.44,.05),.105,.1,CHEST,CHEST,1.],[Vector3(0,1.49,.075),.118,.09,CHEST,CHEST,1.],[Vector3(0,1.55,.085),.1,.066,CHEST,CHEST,1.]],fur,CLOTH,10)
	patch(-.013,.013,.9,1.43,thick,c.lightened(.35) if coat.cut!="parka" else c.darkened(.45),GEAR,.013)
	# A yoke over the shoulders in another shade.
	if coat.cut!="rain":
		var rings=[]
		for y in [1.355,1.4,1.45,1.476]:
			var t=trunk(y)
			var off=room(y,thick)+.006
			rings.append([Vector3(0,y,t[2]),t[0]+off,t[1]+off,CHEST,CHEST,1.])
		tube(rings,c.lightened(.13) if coat.cut!="parka" else c.darkened(.2),CLOTH,12,Vector3.RIGHT,Vector3.FORWARD,3,.06)
	if coat.cut in ["parka"]:
		var w=trunk(1.08)
		tube([[Vector3(0,1.055,w[2]),w[0]+thick+.004,w[1]+thick+.004,HIP,CHEST,.5],[Vector3(0,1.09,w[2]),w[0]+thick+.004,w[1]+thick+.004,HIP,CHEST,.4]],c.darkened(.42),CLOTH,12,Vector3.RIGHT,Vector3.FORWARD,3,.06)
	for s in [-1.,1.]:
		patch(minf(.042*s,.142*s),maxf(.042*s,.142*s),.965,1.075,thick,c.darkened(.26),CLOTH,.012)
		if coat.cut!="rain":patch(minf(.048*s,.126*s),maxf(.048*s,.126*s),1.262,1.335,thick,c.darkened(.22),CLOTH,.012)

# Worn open at the neck, so that what is under it shows, with a tie or without.
func lapels(cut:String,c:Color,thick:float,top):
	var under=top.col if top!=null else tone
	var front=func(y:float,out:float)->float:return trunk(y)[2]-trunk(y)[1]-room(y,thick)-out
	var low=1.14 if cut=="blazer" else (1.2 if cut=="coat" else .8)
	for k in 4:
		# A wedge that narrows downwards.
		var y=lerpf(1.42,low,(k+.5)/4.)
		box(Vector3(0,y,front.call(y,-.002)),Vector3(lerpf(.12,.03 if cut!="lab" else .1,(k+.5)/4.),(1.42-low)/4.+.004,.012),under,CLOTH,CHEST if y>1.05 else HIP)
	if cut!="lab" and top!=null and top.cut=="shirt":box(Vector3(0,1.31,front.call(1.31,.006)),Vector3(.026,.2,.008),Color("7a2f2c"),CLOTH,CHEST)
	for s in [-1.,1.]:
		box(Vector3(.062*s,1.35,front.call(1.35,.001)),Vector3(.05,.17,.014),c.darkened(.2),CLOTH,CHEST,Basis(Vector3.BACK,.28*s))
		box(Vector3(.095*s,1.,front.call(1.,-.002)),Vector3(.085,.03 if cut!="lab" else .1,.02),c.darkened(.2 if cut!="lab" else .1),CLOTH,HIP)
	tube([[Vector3(0,1.45,.02),.09,.082,CHEST,CHEST,1.],[Vector3(0,1.505,.026),.084,.076,CHEST,CHEST,1.]],c.darkened(.16),CLOTH,10)
	if cut=="coat":
		for y in [1.14,1.04,.94]:
			for s in [-1.,1.]:box(Vector3(.045*s,y,front.call(y,.003)),Vector3(.02,.02,.012),c.darkened(.5),GEAR,CHEST if y>1.05 else HIP)

# A bib and a skirt before him, tied behind.
func apron(c:Color):
	var d=trunk(1.2)
	tube([[Vector3(0,1.02,trunk(1.02)[2]-trunk(1.02)[1]-.024),.145,.012,CHEST,HIP,.4],[Vector3(0,1.2,d[2]-d[1]-.024),.125,.012,CHEST,CHEST,1.],[Vector3(0,1.36,trunk(1.36)[2]-trunk(1.36)[1]-.02),.095,.01,CHEST,CHEST,1.]],c,CLOTH,8)
	for s in [-1.,1.]:
		var leg=THIGH_L if s<0. else THIGH_R
		tube([[Vector3(.075*s,.58,-.135),.085,.012,HIP,leg,.35],[Vector3(.075*s,.8,-.142),.085,.014,HIP,leg,.7],[Vector3(.072*s,1.03,trunk(1.02)[2]-trunk(1.02)[1]-.026),.075,.012,HIP,HIP,1.]],c,CLOTH,8)
		box(Vector3(.07*s,1.45,-.02),Vector3(.022,.03,.2),c.darkened(.18),CLOTH,CHEST)
	var w=trunk(1.04)
	tube([[Vector3(0,1.025,w[2]),w[0]+.026,w[1]+.026,CHEST,HIP,.4],[Vector3(0,1.055,w[2]),w[0]+.026,w[1]+.026,CHEST,HIP,.5]],c.darkened(.2),CLOTH,12)

func arms(outfit):
	var top=outfit.get("top")
	var coat=outfit.get("coat")
	var loose=0.
	var col=tone
	var short=false
	if top!=null:
		loose={"tee":.012,"shirt":.012,"sweater":.02,"hoodie":.022}.get(top.cut,.012)
		col=top.col
		short=top.cut=="tee"
	var print_=top.get("weave",0) if top!=null else 0
	if coat!=null and not coat.cut in SLEEVELESS:
		loose={"jacket":.026,"parka":.042,"rain":.022,"blazer":.02,"coat":.032,"lab":.02}.get(coat.cut,.026)
		print_=coat.get("weave",0)
		col=coat.col
		short=false
	var gloves=outfit.get("hands")
	for side in 2:
		var s=-1. if side==0 else 1.
		var upper=ARM_L+side
		var fore=FORE_L+side
		var ring=func(y:float,r:float,extra:float)->Array:
			# Hanging arms lean out a little toward the wrist.
			var x=(lerpf(.236,.192,clampf((y-.86)/.6,0.,1.))+broad+girth*.3)*s
			var w=smoothstep(1.105,1.195,y)
			var z=lerpf(-.012,.014,clampf((y-.86)/.35,0.,1.))
			r*=(.94 if woman else 1.18)*(1.+brawn)+girth*2.5
			return [Vector3(x,y,z),(r+extra),(r+extra)*1.08,upper,fore,w]
		var gone=side==0 and lacks.has("arm")
		var cap=func(extra:float)->Array:
			return [ring.call(1.27,.045,extra),ring.call(1.35,.05,extra*.7),ring.call(1.4,.0455,extra*.5),[Vector3((.168+broad*.8)*s,1.432,.012),.04+extra*.3,.046+extra*.3,upper,CHEST,.7],[Vector3((.125+broad*.45)*s,1.452,.012),.026,.042,CHEST,CHEST,1.]]
		var rolled=top!=null and top.cut=="shirt" and (coat==null or coat.cut in SLEEVELESS) and gloves==null
		var low=[ring.call(.87,.027,loose*.7),ring.call(.95,.033,loose),ring.call(1.05,.039,loose),ring.call(1.11,.04,loose),ring.call(1.15,.0405,loose*1.05),ring.call(1.19,.0415,loose)]
		if short or col==tone:
			tube([ring.call(.87,.027,0.),ring.call(.95,.033,0.),ring.call(1.05,.039,0.),ring.call(1.11,.04,0.),ring.call(1.15,.0405,0.),ring.call(1.19,.0415,0.),ring.call(1.3,.045,0.)]+([] if short else cap.call(0.).slice(1)),tone,SKIN,8)
			if short:
				weave=print_
				tube([ring.call(1.235,.05,loose)]+cap.call(loose).slice(1),col,CLOTH,8)
				weave=0.
		else:
			weave=print_
			if rolled and not gone:
				tube([ring.call(.87,.027,0.),ring.call(.95,.033,0.),ring.call(1.05,.039,0.),ring.call(1.11,.04,0.)],tone,SKIN,8)
				tube([ring.call(1.055,.044,loose+.004),ring.call(1.095,.044,loose+.006)],col.lightened(.16),CLOTH,8)
			tube((low.slice(3) if gone or rolled else low)+cap.call(loose),col,CLOTH,8)
			weave=0.
			if gone:
				# Torn off below the elbow.
				tube([ring.call(1.05,.02,0.),ring.call(1.1,.04,.004),ring.call(1.13,.041,.004)],Color("5e1512"),GEAR,8)
				continue
			if not rolled:tube([ring.call(.858,.029,loose*.7+.005),ring.call(.9,.03,loose*.7+.005)],col.darkened(.3),CLOTH,8)
		var hand=tone if gloves==null else gloves.col
		var kind=SKIN if gloves==null else CLOTH
		var plump=(0. if gloves==null else .006)+(.004 if woman else .008)
		var x=(.226+span)*s
		tube([[Vector3(x-.004*s,.69,-.02),.008+plump,.02+plump,fore,fore,1.],[Vector3(x,.735,-.018),.0135+plump,.036+plump,fore,fore,1.],[Vector3(x+.002*s,.79,-.012),.0165+plump,.043+plump,fore,fore,1.],[Vector3(x,.835,-.01),.0175+plump,.034+plump,fore,fore,1.],[Vector3(x,.88,-.01),.02+plump,.025+plump,fore,fore,1.]],hand,kind,8)
		box(Vector3(x-.012*s,.795,-.055),Vector3(.018,.06,.02),hand,kind,fore,Basis(Vector3.RIGHT,.45))

func legs(outfit):
	var wear=outfit.get("legs")
	var feet=outfit.get("feet")
	var loose=0.
	var col=tone
	if wear!=null:
		loose={"jeans":.012,"cargo":.02,"thermal":.024,"shorts":.022,"track":.024}.get(wear.cut,.014)
		col=wear.col
	for side in 2:
		var s=-1. if side==0 else 1.
		var thigh=THIGH_L+side
		var shin=SHIN_L+side
		var foot=FOOT_L+side
		var ring=func(y:float,r:float,extra:float,z:=0.)->Array:
			var x=lerpf(.1,.088,clampf((y-.1)/.75,0.,1.))*s
			var a=thigh
			var b=shin
			var w=smoothstep(.44,.56,y)
			if y>.78:
				b=HIP
				w=1.-smoothstep(.79,.95,y)*.85
			elif y<.2:
				a=shin
				b=foot
				w=smoothstep(.06,.12,y)
			r*=1.05+girth*1.2+brawn*.6*(1.-smoothstep(.72,.92,y))
			return [Vector3(x,y,z),r+extra,(r+extra)*1.07,a,b,w]
		var bare=[ring.call(.075,.033,0.,.018),ring.call(.15,.034,0.,.014),ring.call(.25,.045,0.,.016),ring.call(.35,.055,0.,.014),ring.call(.42,.053,0.,.008),ring.call(.5,.052,0.,-.004),ring.call(.56,.056,0.),ring.call(.66,.067,0.),ring.call(.76,.077,0.),ring.call(.84,.084,0.),ring.call(.92,.084,0.)]
		if wear==null:
			tube(bare.slice(0,9),tone,SKIN,9)
			tube([ring.call(.74,.077,.008),ring.call(.84,.086,.008),ring.call(.92,.086,.008)],Color("4a5568"),CLOTH,9)
		elif wear.cut=="skirt":
			# Dark stockings below it.
			tube(bare.slice(0,9),Color("3a3336"),CLOTH,9)
		elif wear.cut=="shorts":
			tube(bare.slice(0,8),tone,SKIN,9)
			tube([ring.call(.54,.066,loose+.006),ring.call(.66,.069,loose),ring.call(.76,.077,loose),ring.call(.84,.084,loose*.6),ring.call(.93,.084,loose*.4)],col,CLOTH,9)
		else:
			# Trouser legs hang straighter than the calf and break over the shoe.
			# High boots take them inside.
			var ends=[ring.call(.085,.044,loose+.008,.012),ring.call(.13,.042,loose+.002,.012),ring.call(.25,.048,loose,.01)]
			if feet!=null and feet.cut in ["boots","rubber"]:ends=[ring.call(.19,.04,.004,.012),ring.call(.27,.049,loose,.01)]
			weave=wear.get("weave",0)
			var torn=side==1 and lacks.has("leg")
			if torn:
				tube(bare.slice(0,6),tone,SKIN,9)
			var all=ends+[ring.call(.35,.055,loose*(.9 if feet==null or feet.cut!="rubber" else .2),.008),ring.call(.42,.054,loose),ring.call(.5,.055,loose*.9,-.004),ring.call(.56,.058,loose*.9),ring.call(.66,.068,loose*.8),ring.call(.76,.078,loose*.6),ring.call(.84,.084,loose*.5),ring.call(.93,.084,loose*.4)]
			tube(all.slice(ends.size()+1) if torn else all,col,CLOTH,9)
			weave=0.
			if wear.cut=="jeans" and not torn and ends.size()==3:tube([ring.call(.092,.046,loose+.011,.012),ring.call(.135,.045,loose+.009,.012)],col.lightened(.3),CLOTH,9)
			# Seams down the outside and a pocket behind.
			box(Vector3(.09*s,.84,.105),Vector3(.075,.085,.02),col.darkened(.24),CLOTH,HIP)
			if wear.cut=="cargo":box(Vector3(.187*s,.64,0),Vector3(.03,.14,.12),col.darkened(.28),CLOTH,thigh)
		shoe(feet,s,shin,foot)
	if wear!=null and wear.cut=="skirt":
		var rings=[]
		for y in [.4,.55,.7,.86,.97]:
			var t=trunk(maxf(.88,y))
			var fall=(.97-y)/.57
			rings.append([Vector3(0,y,t[2]),t[0]+.012+.045*fall,t[1]+.014+.05*fall,HIP,THIGH_L,lerpf(1.,.4,fall)])
		var from=verts.size()
		weave=wear.get("weave",0)
		tube(rings,col,CLOTH,14,Vector3.RIGHT,Vector3.FORWARD,3,.04)
		weave=0.
		for i in range(from,verts.size()):
			if verts[i].x>0.:joints[i].y=THIGH_R
	# Seat and belt.
	var low=trunk(.86)
	var hips=[]
	for y in [.845,.9,.965]:
		var t=trunk(y)
		hips.append([Vector3(0,y,t[2]),t[0]+loose*.35-(.03 if y<.86 else 0.),t[1]+loose*.35-(.02 if y<.86 else 0.),HIP,HIP,1.])
	tube(hips,col if wear!=null else Color("4a5568"),CLOTH,12,Vector3.RIGHT,Vector3.FORWARD,3,.06)
	if wear!=null and not wear.cut in ["shorts","skirt","track"] and (outfit.get("top")==null or outfit.top.cut=="shirt"):
		var t=trunk(.98)
		tube([[Vector3(0,.96,t[2]),t[0]+.017,t[1]+.017,HIP,HIP,1.],[Vector3(0,.995,t[2]),t[0]+.017,t[1]+.017,HIP,HIP,1.]],Color("2a2220"),GEAR,12,Vector3.RIGHT,Vector3.FORWARD,3,.06)
		box(Vector3(0,.98,t[2]-t[1]-.018),Vector3(.04,.034,.012),Color("b8a070"),GEAR,HIP)

func shoe(feet,s:float,shin:int,foot:int):
	var x=.1*s
	# Heel to toe, seen as rings standing across the foot.
	var last=[[-.186,.022,.018,.022],[-.16,.04,.028,.03],[-.11,.047,.036,.037],[-.05,.043,.046,.047],[.01,.036,.056,.057],[.055,.035,.05,.052],[.078,.022,.036,.04]]
	var plump=0.
	var col=tone.darkened(.05)
	var kind=SKIN
	if feet!=null:
		plump=.006
		col=feet.col
		kind=GEAR
	var rings=[]
	for r in last:rings.append([Vector3(x,r[3]+(.012 if feet!=null else 0.),r[0]),r[1]+plump,r[2]+plump,foot,foot,1.])
	tube(rings,col,kind,8,Vector3.RIGHT,Vector3.UP,3,.12)
	if feet==null:return
	var sole=[]
	for r in last:sole.append([Vector3(x,.013,r[0]*1.03),r[1]+plump+.003,.013,foot,foot,1.])
	tube(sole,Color("d8d2c4") if feet.cut=="sneakers" else Color("201b18"),GEAR,6,Vector3.RIGHT,Vector3.UP,3,.4)
	var shaft={"boots":.24,"rubber":.4}.get(feet.cut,.11)
	if shaft>.12:
		var up=[[Vector3(x,.06,.02),.044,.05,foot,foot,1.],[Vector3(x,.12,.017),.046,.05,shin,foot,.7]]
		for y in [.18,.24,.32,.4]:
			if y<=shaft:up.append([Vector3(x,y,.013),.052+.014*smoothstep(.15,.36,y),.057+.016*smoothstep(.15,.36,y),shin,shin,1.])
		tube(up,col,kind,9)

func pack(back):
	var c=back.col
	var dark=c.darkened(.3)
	if back.cut=="satchel":
		box(Vector3(.2,.93,.04),Vector3(.09,.23,.27),c,GEAR,HIP)
		box(Vector3(.205,1.0,.04),Vector3(.1,.1,.285),dark,GEAR,HIP)
		return
	var big=back.cut=="pack"
	var h=.5 if big else .4
	var d=.2 if big else .14
	tube([[Vector3(0,1.42-h,.15+d*.5),.14,d*.46,CHEST,CHEST,1.],[Vector3(0,1.47-h,.155+d*.5),.16,d*.52,CHEST,CHEST,1.],[Vector3(0,1.38,.15+d*.5),.155,d*.5,CHEST,CHEST,1.],[Vector3(0,1.46,.14+d*.42),.12,d*.36,CHEST,CHEST,1.]],c,GEAR,10,Vector3.RIGHT,Vector3.FORWARD,3,.18)
	box(Vector3(0,1.4,.165+d*.5),Vector3(.27,.09,d*1.06),dark,GEAR,CHEST)
	box(Vector3(0,1.15,.16+d),Vector3(.2,.15,.05),c.lightened(.08),GEAR,CHEST)
	if big:tube([[Vector3(-.19,1.5,.23),.062,.062,CHEST,CHEST,1.],[Vector3(.19,1.5,.23),.062,.062,CHEST,CHEST,1.]],Color("5c6a52"),GEAR,9,Vector3.UP,Vector3.BACK)
	for s in [-1.,1.]:
		box(Vector3(.105*s,1.3,-.158),Vector3(.036,.27,.02),dark,GEAR,CHEST)
		box(Vector3(.108*s,1.45,-.02),Vector3(.036,.03,.24),dark,GEAR,CHEST)
