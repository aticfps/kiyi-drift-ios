extends RefCounted
# Where on a body something lands. Eleven parts, each one or two round lengths riding on the joints
# of life/figure.gd, so that they are where the drawn body has them, whatever it is doing. What a
# hurt part does to the dead stands here too, and what can come off them (life/parts.gdshaderinc).
const F=preload("res://life/figure.gd")
enum {HEAD,NECK,TRUNK,ARM_L,ARM_R,HAND_L,HAND_R,LEG_L,LEG_R,FOOT_L,FOOT_R}
const COUNT:=11
# [part, joint, from, to, how thick], as the body stands at rest.
const LENGTHS:=[
	[HEAD,F.HEAD,Vector3(0,1.61,-.005),Vector3(0,1.73,.01),.108],
	[NECK,F.NECK,Vector3(0,1.47,.012),Vector3(0,1.54,.01),.07],
	[TRUNK,F.CHEST,Vector3(0,1.2,0),Vector3(0,1.36,0),.155],[TRUNK,F.CHEST,Vector3(-.1,1.39,.01),Vector3(.1,1.39,.01),.085],[TRUNK,F.HIP,Vector3(0,.93,0),Vector3(0,1.06,0),.15],
	[ARM_L,F.ARM_L,Vector3(-.19,1.4,.01),Vector3(-.208,1.17,.015),.062],[ARM_L,F.FORE_L,Vector3(-.208,1.15,.02),Vector3(-.226,.92,0),.05],
	[ARM_R,F.ARM_R,Vector3(.19,1.4,.01),Vector3(.208,1.17,.015),.062],[ARM_R,F.FORE_R,Vector3(.208,1.15,.02),Vector3(.226,.92,0),.05],
	[HAND_L,F.HAND_L,Vector3(-.228,.86,-.01),Vector3(-.23,.76,-.02),.05],[HAND_R,F.HAND_R,Vector3(.228,.86,-.01),Vector3(.23,.76,-.02),.05],
	[LEG_L,F.THIGH_L,Vector3(-.09,.86,0),Vector3(-.096,.52,-.004),.085],[LEG_L,F.SHIN_L,Vector3(-.096,.5,-.004),Vector3(-.1,.15,.015),.065],
	[LEG_R,F.THIGH_R,Vector3(.09,.86,0),Vector3(.096,.52,-.004),.085],[LEG_R,F.SHIN_R,Vector3(.096,.5,-.004),Vector3(.1,.15,.015),.065],
	[FOOT_L,F.FOOT_L,Vector3(-.1,.05,.05),Vector3(-.1,.04,-.12),.05],[FOOT_R,F.FOOT_R,Vector3(.1,.05,.05),Vector3(.1,.04,-.12),.05]]
# What the same blow does to the whole of it there.
const HARM:=[2.2,1.75,1.,.5,.5,.32,.32,.55,.55,.3,.3]
# For life/hurts.gd: where it was struck, and on which side.
const ZONE:=["head","head","chest","arm","arm","arm","arm","leg","leg","leg","leg"]
const HALF:=[0.,0.,0.,1.,-1.,1.,-1.,1.,-1.,1.,-1.]
# What he can mean to hit, and the parts that count as that.
enum {ANY,HIGH,ARMS,LEGS}
const AIMS:=[[TRUNK],[HEAD,NECK],[ARM_L,ARM_R,HAND_L,HAND_R],[LEG_L,LEG_R,FOOT_L,FOOT_R]]
const MARK:=[[TRUNK],[HEAD],[ARM_L,ARM_R],[LEG_L,LEG_R]]

# What can come off: head, forearms, shins. One number for the shader: 36 for the head, then for
# each arm 0 whole, 1 hanging, 2 off, and a bit for each leg. Who still walks stays under 36, so
# that there is room beside it for the time between two moments.
const OFF:={HEAD:36,ARM_L:24,ARM_R:8,LEG_L:2,LEG_R:1}
const HANGS:={ARM_L:12,ARM_R:4}
const CUT:={HEAD:Vector3(0,1.5,.01),ARM_L:Vector3(-.212,1.09,.015),ARM_R:Vector3(.212,1.09,.015),LEG_L:Vector3(-.097,.4,-.004),LEG_R:Vector3(.097,.4,-.004)}
const LOOSE:={HEAD:[F.HEAD,Vector3(0,1.66,0)],ARM_L:[F.FORE_L,Vector3(-.222,.93,0)],ARM_R:[F.FORE_R,Vector3(.222,.93,0)],LEG_L:[F.SHIN_L,Vector3(-.1,.22,0)],LEG_R:[F.SHIN_R,Vector3(.1,.22,0)]}
static func whole(part:int)->int:
	return {NECK:HEAD,HAND_L:ARM_L,HAND_R:ARM_R,FOOT_L:LEG_L,FOOT_R:LEG_R}.get(part,part)

static func off(code:int,part:int)->bool:
	match whole(part):
		HEAD:return code>=36
		ARM_L:return code%36/12==2
		ARM_R:return code%12/4==2
		LEG_L:return code%4>=2
		LEG_R:return code%2==1
	return false
static func hangs(code:int,part:int)->bool:
	match whole(part):
		ARM_L:return code%36/12==1
		ARM_R:return code%12/4==1
	return false
static func take(code:int,part:int)->int:
	part=whole(part)
	if not OFF.has(part) or off(code,part):return code
	return code+OFF[part]-(HANGS[part] if hangs(code,part) else 0)
static func let_hang(code:int,part:int)->int:
	part=whole(part)
	return code if not HANGS.has(part) or off(code,part) or hangs(code,part) else code+HANGS[part]

# rows: twelve numbers for each joint, as in the picture of life/husk.gd; first: where they begin.
static func at(rows:PackedFloat32Array,first:int,b:int,p:Vector3)->Vector3:
	var i=first+b*12
	return Vector3(rows[i]*p.x+rows[i+1]*p.y+rows[i+2]*p.z+rows[i+3],rows[i+4]*p.x+rows[i+5]*p.y+rows[i+6]*p.z+rows[i+7],rows[i+8]*p.x+rows[i+9]*p.y+rows[i+10]*p.z+rows[i+11])

# Which part a line meets first: [part, how far along it, where], or nothing. room: how far beside
# the flesh still counts. stand: where the body stands.
static func meet(rows:PackedFloat32Array,first:int,stand:Transform3D,from:Vector3,to:Vector3,room:=0.,code:=0)->Array:
	var back=stand.affine_inverse()
	var size=stand.basis.y.length()
	var a=back*from
	var b=back*to
	var best=[]
	var least=1e9
	for l in LENGTHS:
		if code>0 and off(code,l[0]) and l[1]!=F.ARM_L and l[1]!=F.ARM_R and l[1]!=F.THIGH_L and l[1]!=F.THIGH_R:continue
		var c=at(rows,first,l[1],l[2])
		var d=at(rows,first,l[1],l[3])
		var pair=Geometry3D.get_closest_points_between_segments(a,b,c,d)
		var gap=pair[0].distance_to(pair[1])
		if gap>l[4]+room/size:continue
		# Where it goes in, not where it is nearest to the bone; what it hits squarely before what it grazes.
		var t=pair[0].distance_to(a)-sqrt(maxf(0.,l[4]*l[4]-gap*gap))+maxf(0.,gap-l[4])*2.
		if t<least:
			least=t
			best=[l[0],maxf(0.,t)*size,stand*pair[0]]
	return best

static func middle(rows:PackedFloat32Array,first:int,stand:Transform3D,part:int)->Vector3:
	var sum=Vector3.ZERO
	var n=0
	for l in LENGTHS:
		if l[0]!=part:continue
		sum+=at(rows,first,l[1],(l[2]+l[3])*.5)
		n+=1
	return stand*(sum/n)
