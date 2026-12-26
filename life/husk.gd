extends RefCounted
# The dead that walk: the same joints as a person (life/figure.gd), but drawn many
# at once. Every movement is worked out beforehand, a row of joints for each moment, and
# kept in one picture that life/husk.gdshader bends the bodies by.
const F=preload("res://life/figure.gd")
const Corpse=preload("res://life/corpse.gd")
const M=preload("res://life/motion.gd")
const Shamble=preload("res://life/shamble.gd")
const Hurts=preload("res://life/hurts.gd")
# Which of Hurts.ALL a clip is, and to which side: ["", 0] for all others.
static func hurt(clip_:String)->Array:
	var name=clip_.trim_suffix("_l").trim_suffix("_r")
	if not Hurts.ALL.has(name):return ["",0.]
	return [name,-1. if clip_.ends_with("_r") else 1.]
static func hurt_clip(name:String,side:float)->String:
	return name+("_l" if side>0. else "_r") if name in Hurts.SIDED else name
# Moments of each movement, and whether it goes round.
const CLIPS:={"idle":[20,true],"drag":[24,true],"limp":[24,true],"reach":[24,true],"claw":[24,true],"run":[20,true],
	"grab":[18,true],"bang":[18,true],"reel":[16,false],"back":[32,false],"front":[32,false],"rise":[42,false],
	"rise_back":[42,false],"crawl":[24,true],"feed":[18,true],"over":[20,false],
	# How it takes a blow (life/hurts.gd); _l and _r: sent to its left, to its right.
	"twitch_l":[11,false],"twitch_r":[11,false],"nod":[14,false],"bow":[16,false],"jolt_l":[14,false],"jolt_r":[14,false],"spin_l":[15,false],"spin_r":[15,false],
	"stagger":[24,false],"fold":[16,false],"arch":[14,false],"lurch":[20,false],"knee_l":[19,false],"knee_r":[19,false],"trip":[20,false]}
# Metres covered by one round of the walks.
const STRIDE:={"drag":.98,"limp":.82,"reach":1.3,"claw":1.08,"run":2.3,"crawl":.62}
# Who they were. Each garment: [cut, colour, weave]; has: what such a one still carries.
const LOOKS:=[
	{"top":["shirt","7d6a55",2],"legs":["jeans","3f5068",6],"feet":["boots","3a2c22"],"wreck":"bent","mark":["ribs"]},
	{"top":["tee","6f7f86",1],"legs":["cargo","4d4a3c"],"feet":["sneakers","74787a"],"wreck":"gaunt","style":5},
	{"top":["sweater","5c4c46"],"legs":["skirt","4a4038"],"feet":["boots","2f2a28"],"woman":1,"style":1,"wreck":"bent"},
	# 3: on the way to the buses, with the band on the arm.
	{"top":["shirt","8b8a80"],"coat":["jacket","46525c"],"legs":["jeans","384559"],"feet":["sneakers","5d5a57"],"back":["pack","7a4a34"],"wreck":"gaunt","mark":["band"]},
	{"top":["tee","9a5a4c"],"legs":["jeans","5a6a7c",6],"feet":["sneakers","8a8580"],"woman":1,"style":1,"wreck":"gaunt","mark":["belly"]},
	{"top":["shirt","5f6b58"],"coat":["parka","6b5a3a"],"legs":["cargo","43413a"],"feet":["boots","3a2f26"],"hat":["beanie","3a3f46"],"wreck":"big","mark":["ivy"]},
	# 6: out of an office, tie and all.
	{"top":["shirt","c9c6ba"],"coat":["blazer","3d424c"],"legs":["jeans","353a44"],"feet":["boots","26211d"],"style":5,"wreck":"bent","mark":["jaw"],"has":{"paper":8,"lighter":5,"letter":4,"painkiller":3}},
	{"top":["shirt","5f8f8c"],"legs":["cargo","5a8886"],"feet":["sneakers","b9b6ab"],"woman":1,"style":2,"wreck":"gaunt","mark":["belly"],"has":{"bandage":9,"painkiller":6,"antibiotic":2}},
	{"top":["shirt","7f94a8"],"coat":["lab","d8d4c8"],"legs":["jeans","3f434a"],"feet":["boots","2a2420"],"style":5,"wreck":"bent","has":{"bandage":7,"painkiller":7,"antibiotic":4,"paper":3}},
	# 9: a policeman, and 10 a soldier.
	{"top":["shirt","4a6482"],"legs":["cargo","27303d"],"feet":["boots","1f1c1a"],"hat":["cap","232c3a"],"wreck":"big","mark":["ribs"],"has":{"rounds":6,"flashlight":5,"bandage":3,"pistol":1}},
	{"top":["shirt","5d6644",3],"coat":["plate","545c40"],"legs":["cargo","565f3f",3],"feet":["boots","2b2723"],"hat":["helmet","56603f"],"face":["mask","3a3f38"],"wreck":"big","has":{"mil_rounds":6,"ration":5,"bandage":5,"batteries":2,"grenade":.3}},
	{"top":["tee","6b6d70"],"coat":["hivis","c9752a"],"legs":["jeans","4d5a66",6],"feet":["boots","4a3527"],"hat":["hard","c9a03a"],"lacks":["leg"],"wreck":"big","mark":["stake"],"has":{"nail":7,"tape":5,"gloves":6,"screwdriver":3}},
	{"top":["shirt","84503c",2],"legs":["cargo","5b5340"],"feet":["rubber","36493c"],"hat":["flat","5d564c"],"wreck":"swollen","has":{"cord":6,"matches":6,"knife":3,"apple":2}},
	{"top":["sweater","6d5560",4],"legs":["skirt","4d4450"],"feet":["sneakers","5a4c44"],"hat":["kerchief","8f5450"],"woman":1,"wreck":"bent","has":{"thread":7,"needle":4,"candle":4,"soap":3}},
	# 14: caught at home, in his vest and without shoes.
	{"top":["tee","c4c0b2"],"legs":["track","454b55",7],"style":5,"wreck":"swollen","mark":["belly"],"has":{"lighter":5,"rag":5,"painkiller":3}},
	{"top":["hoodie","5b4a5e"],"legs":["track","2f3742",7],"feet":["sneakers","a39f94"],"lacks":["arm"],"wreck":"gaunt","has":{"chocolate":5,"lighter":4,"cards":4}},
	{"top":["shirt","cfcabd"],"coat":["apron","bdb6a6"],"legs":["jeans","40454d"],"feet":["boots","2f2a26"],"wreck":"swollen","mark":["jaw"],"has":{"salt":6,"knife":4,"matches":4}},
	{"top":["tee","a85f4e"],"legs":["skirt","5d6a78",2],"feet":["sneakers","8d8780"],"woman":1,"style":3,"lacks":["arm"],"wreck":"gaunt","mark":["band"],"has":{"cologne":5,"letter":4,"biscuits":3}},
	{"top":["sweater","4f5a52"],"coat":["coat","4b4038"],"legs":["jeans","3a3d42"],"feet":["boots","2a2420"],"hat":["flat","3f3c38"],"wreck":"bent","mark":["band"],"has":{"letter":5,"cologne":4,"painkiller":4}}]
# Those that run wear next to nothing any more. The gown and the band round the wrist: the wards
# were where it began.
const RUNS:=[
	{"legs":["jeans","3a4152",6],"wreck":"runner","style":5,"seed":2.},
	{"top":["gown","8fa09b"],"wreck":"runner","style":5,"mark":["wrist"],"seed":3.},
	{"top":["tee","4a3b3f"],"legs":["shorts","2f333c"],"wreck":"runner","style":1,"woman":1,"seed":4.},
	{"legs":["cargo","454535",3],"wreck":"runner","mark":["ribs"],"seed":5.}]
# Who is met where: numbers of LOOKS, those named more than once are met more often.
const CROWD:={
	"town":[0,1,2,3,4,5,6,6,9,11,13,14,15,16,17,18,7],
	"village":[0,2,3,5,12,12,12,13,13,14,18],
	"wild":[0,1,3,4,5,12,15,15,11],
	"army":[10,10,10,10,10,3,9],
	"ward":[7,7,8,8,14,2,18],
	"office":[6,6,6,17,18,3],
	"law":[9,9,9,3],
	"works":[11,11,11,0,1,5],
	"food":[16,16,1,17,4]}
# Whichever it is, one of the slow or one of those that run.
static func look(n:int)->Dictionary:return LOOKS[n] if n<LOOKS.size() else RUNS[n-LOOKS.size()]
static func running(who:int)->int:return LOOKS.size()+posmod(who,RUNS.size())
static func pick(where:String,who:int)->int:
	var from=CROWD[where]
	return from[posmod(hash(who*7+3),from.size())]

static var starts={}
# Rows of one way of holding oneself. Three for the slow, the last for those that run.
static var long_:=0
const WAYS:=4
# An instance tells its rows in half floats, whole only as far as 2048 from nought: they are
# counted from this one, both ways (HALF in the shaders).
const HALF:=1536
static func way(who:int,runs:bool)->int:
	return 3 if runs else posmod(hash(who*13+5),3)
# Seconds a fall takes, and getting up again: the slow ones, those that run.
const FALLS:=1.1
const RISES:=[2.5,1.35]
# Falls are weighed bodies that were let go (deney/v3_zombi/dusme.gd); getting up from the back was
# recorded (Quaternius, Universal Animation Library 2, CC0). Turns of the joints and the hip's place.
const Taken=preload("res://life/falls.res")
# How far the hip has travelled at each row of the film, so that what is on the ground stays there.
static var gone:=PackedVector2Array()
static func drift(name:String,t:float,way:=0)->Vector2:
	var r=frame(name,t,way)
	return gone[int(r.x)].lerp(gone[int(r.y)],r.z)
static func drifts(name:String)->bool:return name in ["back","front","rise","rise_back"]
static var film:ImageTexture
static var kept:=PackedFloat32Array()
static var meshes=[]

# First row, count, round.
static func clip(name:String)->Array:
	return [starts[name],CLIPS[name][0],CLIPS[name][1]]

# Where a movement stands at t (0..1): the two rows around it and how far between.
static func frame(name:String,t:float,way:=0)->Vector3:
	var n=CLIPS[name][0]
	var first=starts[name]+way*long_
	if CLIPS[name][1]:
		var x=fposmod(t,1.)*n
		var i=int(x)%n
		return Vector3(first+i,first+(i+1)%n,x-floorf(x))
	var x=clampf(t,0.,1.)*(n-1)
	var i=mini(int(x),n-2)
	return Vector3(first+i,first+i+1,x-i)

static func make():
	if film!=null:return
	var f=Corpse.new()
	f.tone=Color.WHITE
	f.node=MeshInstance3D.new()
	for look in LOOKS+RUNS:meshes.append(body(f,look))
	f.spoil("gaunt")
	f.span=.011
	f.node.free()
	var rows=0
	for name in CLIPS:
		starts[name]=rows
		rows+=CLIPS[name][0]
	long_=rows
	var data=PackedFloat32Array()
	var m=M.new(f)
	for w in WAYS:
		for name in CLIPS:
			var n=CLIPS[name][0]
			if drifts(name):
				down(m,f,name,w,n,data)
				continue
			for i in n:
				gone.append(Vector2.ZERO)
				var t=i/float(n) if CLIPS[name][1] else i/float(n-1)
				var of=hurt(name)
				# A blow finds it as it stands there.
				var base=name if of[0]=="" else "idle"
				var x=t if of[0]=="" else 0.
				var pose=moment(m,base,x) if w<3 else hunter(m,base,x)
				if w<3:carry(pose[0],base,w,x)
				if of[0]!="":Hurts.put(pose[0],of[0],of[1],t*Hurts.ALL[of[0]][0])
				f.settle(pose[0],pose[1])
				# Without the bone of a gun: they carry none.
				for v in f.rows.slice(0,F.BONES*3):data.append_array([v.x,v.y,v.z,v.w])
	film=ImageTexture.create_from_image(Image.create_from_data(F.BONES*3,rows*WAYS,false,Image.FORMAT_RGBAF,data.to_byte_array()))
	kept=data

# One moment of it as numbers, between two rows: what a body that goes limp begins from.
static func held(a:int,b:int,k:float)->PackedFloat32Array:
	var n=F.BONES*12
	var out=kept.slice(a*n,(a+1)*n)
	if k>0. and a!=b:
		for i in n:out[i]=lerpf(out[i],kept[b*n+i],k)
	return out

static func body(f,look:Dictionary)->ArrayMesh:
	var outfit={}
	for k in look:
		if look[k] is Array and not k in ["lacks","mark"]:outfit[k]={"cut":look[k][0],"col":Color(look[k][1]),"weave":look[k][2] if look[k].size()>2 else 0}
	if not look.has("seed"):look=look.merged({"seed":float(look.hash()%97)})
	return f.whole(look,outfit)

# --- Down and up ------------------------------------------------------------------------

const HANDS:=[[F.FORE_L,Vector3(-.222,.735,-.03)],[F.FORE_R,Vector3(.222,.735,-.03)]]
static func quats(f)->Array:
	var row=[]
	for b in F.BONES:row.append(f.turn[b].orthonormalized().get_rotation_quaternion())
	return row
static func mix(a:Array,b:Array,w:float)->Array:
	var row=[]
	for i in a.size():row.append(a[i].slerp(b[i],w))
	return row
static func taken_at(name:String,t:float)->Array:
	var kept=Taken.get_meta(name)
	var hips=kept[1]
	var x=clampf(t,0.,1.)*(hips.size()-1)
	var i=mini(int(x),hips.size()-2)
	return [mix(turned(kept[0],i),turned(kept[0],i+1),x-i),hips[i].lerp(hips[i+1],x-i)]
static func turned(all:PackedFloat32Array,i:int)->Array:
	var row=[]
	for b in F.FIRST:
		var k=(i*F.FIRST+b)*4
		row.append(Quaternion(all[k],all[k+1],all[k+2],all[k+3]).normalized())
	# They were taken with thirteen joints: waist and neck lie halfway, the hands go on as the arm.
	row.append_array([row[F.HIP].slerp(row[F.CHEST],.5),row[F.CHEST].slerp(row[F.HEAD],.5),row[F.FORE_L],row[F.FORE_R]])
	return row
# Joints from turns, with the hip over the middle; hands never go through the ground.
static func put(f,row:Array,high:=-1.):
	for b in F.BONES:f.turn[b]=Basis(row[b])
	f.at[0]=F.JOINT[0]
	chain(f)
	if high<0.:
		f.lift(-f.lowest())
	else:
		f.lift(high-f.at[0].y)
		f.lift(maxf(0.,-f.lowest()))
	for s in 2:
		var h=HANDS[s]
		for k in 3:
			var p=f.place(h[0],h[1])
			if p.y>=.012:break
			var from=f.at[F.ARM_L+s]
			var arm=p-from
			var to=Vector3(arm.x,.014-from.y,arm.z)
			to=to.normalized() if Vector2(arm.x,arm.z).length()>.03 else (to+Vector3(0,0,-.2)).normalized()
			var by=Basis(Quaternion(arm.normalized(),to))
			f.turn[F.ARM_L+s]=by*f.turn[F.ARM_L+s]
			f.turn[F.FORE_L+s]=by*f.turn[F.FORE_L+s]
			f.turn[F.HAND_L+s]=by*f.turn[F.HAND_L+s]
			chain(f)
static func chain(f):
	for b in F.ORDER:
		var up=F.PARENT[b]
		f.at[b]=f.at[up]+f.turn[up]*(F.JOINT[b]-F.JOINT[up])
static func turns(f,q)->Array:
	f.bend(q)
	return quats(f)
# On hands and knees, one foot under him, half up.
static func risen(k:int,fast:bool)->PackedFloat32Array:
	var q=F.stand()
	match k:
		0:
			q[F.PITCH]=-1.5
			q[F.BEND]=.1
			q[F.NOD]=.45
			q[F.STEP_L]=.25
			q[F.KNEE_L]=.55
			q[F.WIDE_L]=.2
			q[F.WIDE_R]=.12
			q[F.KNEE_R]=.2
			q[F.ANKLE_L]=-.8
			q[F.ANKLE_R]=-.9
			for s in 2:
				q[F.SWING_L+s*4]=-.25
				q[F.OUT_L+s*4]=.35
				q[F.ELBOW_L+s*4]=1.75
		1:
			q[F.PITCH]=-1.12
			q[F.BEND]=-.18
			q[F.NOD]=.15 if not fast else .8
			q[F.TILT]=.2
			q[F.STEP_L]=1.35
			q[F.KNEE_L]=1.75
			q[F.STEP_R]=.98
			q[F.KNEE_R]=1.45
			q[F.WIDE_L]=.14
			q[F.WIDE_R]=.12
			q[F.ANKLE_L]=-1.2
			q[F.ANKLE_R]=-1.2
			q[F.SWING_L]=1.45
			q[F.SWING_R]=1.2
			q[F.ELBOW_L]=.12
			q[F.ELBOW_R]=.3
			q[F.OUT_L]=.14
			q[F.OUT_R]=.2
		2:
			# The knee drawn up beside the hand, the foot clear of the ground.
			q[F.PITCH]=-1.06
			q[F.BEND]=-.3
			q[F.NOD]=.12 if not fast else .82
			q[F.TILT]=.24
			q[F.TWIST]=.1
			q[F.STEP_L]=2.2
			q[F.KNEE_L]=2.35
			q[F.STEP_R]=.98
			q[F.KNEE_R]=1.5
			q[F.WIDE_L]=.26
			q[F.WIDE_R]=.12
			q[F.ANKLE_L]=.2
			q[F.ANKLE_R]=-1.1
			q[F.SWING_L]=1.4
			q[F.SWING_R]=1.35
			q[F.ELBOW_L]=.2
			q[F.ELBOW_R]=.15
			q[F.OUT_L]=.2
			q[F.OUT_R]=.2
		3:
			q[F.PITCH]=-.86
			q[F.BEND]=-.34
			q[F.NOD]=.05 if not fast else .85
			q[F.TILT]=.26
			q[F.TWIST]=.2
			q[F.STEP_L]=2.12
			q[F.KNEE_L]=1.95
			q[F.STEP_R]=.76
			q[F.KNEE_R]=1.5
			q[F.WIDE_L]=.2
			q[F.WIDE_R]=.1
			q[F.SWING_L]=1.1
			q[F.SWING_R]=1.3
			q[F.ELBOW_L]=.5
			q[F.ELBOW_R]=.15
			q[F.OUT_R]=.2
			M.flat(q)
			q[F.ANKLE_R]=-.75
		4:
			q[F.PITCH]=-.5
			q[F.BEND]=-.42
			q[F.NOD]=-.1 if not fast else .8
			q[F.TILT]=.3
			q[F.STEP_L]=1.32
			q[F.KNEE_L]=1.32
			q[F.STEP_R]=.42
			q[F.KNEE_R]=1.05
			q[F.WIDE_L]=.18
			q[F.WIDE_R]=.12
			q[F.SWING_L]=.85
			q[F.SWING_R]=.7
			q[F.ELBOW_L]=.35
			q[F.ELBOW_R]=.2
			q[F.OUT_L]=.12
			q[F.OUT_R]=.22
			M.flat(q)
	return q
const WHEN:=[0.,.16,.36,.48,.6,.8,1.]
static func glide(a:Quaternion,b:Quaternion,c:Quaternion,d:Quaternion,x:float)->Quaternion:
	return b.spherical_cubic_interpolate(c,a,d,x).normalized()
static func down(m,f,name:String,w:int,n:int,data:PackedFloat32Array):
	var runs=w==3
	var stand=moment(m,"idle",0.) if not runs else hunter(m,"idle",0.)
	if not runs:carry(stand[0],"idle",w,0.)
	var upright=turns(f,stand[0])
	var fell=("run" if runs else "front") if name in ["front","rise"] else "back"
	var keys=[]
	if name=="rise":
		keys.append(taken_at(fell,1.)[0])
		for k in 5:keys.append(turns(f,risen(k,runs)))
		keys.append(upright)
	var points=F.TOUCH+HANDS
	const FINE:=4
	var was=[]
	var at_=Vector2.ZERO
	var total=(n-1)*FINE
	for i in total+1:
		var t=i/float(total)
		var row
		if name=="rise":
			var k=0
			while k<5 and t>WHEN[k+1]:k+=1
			var x=(t-WHEN[k])/(WHEN[k+1]-WHEN[k])
			row=[]
			for b in F.BONES:row.append(glide(keys[maxi(k-1,0)][b],keys[k][b],keys[k+1][b],keys[mini(k+2,6)][b],x))
			put(f,row)
		elif name=="rise_back":
			# He lies a while, then comes up as a man did, only heavier.
			var x=taken_at("up",lerpf(t,t*t*(3.-2.*t),.35))
			row=mix(taken_at(fell,1.)[0],x[0],smoothstep(0.,.22,t))
			var hang=.4*smoothstep(.3,.5,t)*(1.-smoothstep(.75,1.,t))
			if not runs:row[F.HEAD]=Quaternion(Vector3.RIGHT,-hang)*row[F.HEAD]
			row=mix(row,upright,smoothstep(.66,1.,t))
			put(f,row)
		else:
			var x=taken_at(fell,t)
			put(f,x[0],x[1].y)
			at_=Vector2(x[1].x,x[1].z)
		if not name in ["back","front"]:
			# What rests on the ground does not slide on it: the hip goes instead.
			var now=points.map(func(p):return f.place(p[0],p[1]))
			if was.size()>0:
				var sum=Vector2.ZERO
				var all=0.
				for k in now.size():
					var g=exp(-maxf(now[k].y,was[k].y)/.012)
					# While he kneels it is the knee and the hands that bear him, then the foot in front.
					if name=="rise":
						if t>.62:g*=1. if k<2 else 0.
						elif t>.3:g*=1. if k==5 or k>=points.size()-2 else 0.
						elif k<4:g=0.
					sum+=Vector2(was[k].x-now[k].x,was[k].z-now[k].z)*g
					all+=g
				if all>.001:at_+=sum/all
			was=now
		if i%FINE==0:
			gone.append(at_)
			f.send()
			for v in f.rows.slice(0,F.BONES*3):data.append_array([v.x,v.y,v.z,v.w])

# --- Movements --------------------------------------------------------------------------

# How each of the slow ones holds himself: bowed low, twisted to one side, or stiff with the head
# fallen back.
static func carry(q,name:String,w:int,t:float):
	if not name in ["idle","drag","limp","reach","claw"]:return
	var x=TAU*t
	var hunts=name in ["reach","claw"]
	match w:
		0:
			q[F.BEND]-=.14 if hunts else .2
			q[F.NOD]+=.26 if hunts else .2
			q[F.TILT]+=.16
			if not hunts:
				q[F.SWING_L]+=.42
				q[F.SWING_R]+=.36
				q[F.ELBOW_L]=.12
				q[F.ELBOW_R]=.2
		1:
			q[F.LEAN]+=.24
			q[F.BEND]-=.1
			q[F.TWIST]-=.3
			q[F.TILT]=-.52
			q[F.LOOK]+=.2
			if hunts:
				q[F.SWING_R]=.2+.1*sin(x)
				q[F.ELBOW_R]=.3
				q[F.OUT_R]=.12
				q[F.SWING_L]=1.62+.06*sin(x)
			else:
				q[F.SWING_R]=.35
				q[F.ELBOW_R]=1.7
				q[F.IN_R]=.7
				q[F.SWING_L]=-.12+.1*sin(x)
				q[F.OUT_L]=.16
		2:
			q[F.BEND]+=.1
			q[F.NOD]+=.34
			q[F.TILT]=.4
			q[F.OUT_L]=.24
			q[F.OUT_R]=.3
			if hunts:
				q[F.ELBOW_L]=.12
				q[F.ELBOW_R]=.95
			else:
				q[F.ELBOW_L]=.75
				q[F.ELBOW_R]=.4
	if name!="idle":
		# The head and the arms come after the step, like things that merely hang there.
		q[F.NOD]+=.07*sin(x*2.-1.1)
		q[F.TILT]+=.06*sin(x-.8)
		if not hunts:
			q[F.SWING_L]+=.13*sin(x-1.)
			q[F.SWING_R]-=.13*sin(x-1.)
			q[F.OUT_L]+=.04*sin(x*2.)
	if name=="idle":M.flat(q)

# Those that run: never upright, the head thrust forward on a low back, arms like something that
# is about to use them.
static func hunter(m,name:String,t:float)->Array:
	var w=TAU*t
	match name:
		"idle","drag","limp","reach","claw":
			var pose
			if name=="idle":pose=moment(m,name,t)
			else:pose=[F.stand(),-1.]
			var q=pose[0]
			var tense=1. if name in ["reach","claw"] else 0.
			if name!="idle":step(m,q,t,1.5 if tense>0. else .95,0.,STRIDE[name])
			else:
				q[F.STEP_L]=.62
				q[F.KNEE_L]=.95
				q[F.STEP_R]=.05
				q[F.KNEE_R]=.6
				q[F.WIDE_L]=.13
				q[F.WIDE_R]=.13
				q[F.TILT]=0.
				q[F.LEAN]=0.
			# Short jerks of the head: it listens.
			var jerk=smoothstep(.1,.14,t)-smoothstep(.42,.45,t)-(smoothstep(.6,.63,t)-smoothstep(.88,.92,t))
			q[F.PITCH]-=.12
			q[F.STEP_L]+=.12
			q[F.STEP_R]+=.12
			q[F.BEND]=-.62+.03*sin(w*2.)
			q[F.NOD]=.78
			q[F.LOOK]=.42*jerk if tense==0. else .06*jerk
			q[F.TILT]=.22*jerk
			q[F.SHRUG]=.02
			for s in 2:
				var x=w+PI*s
				q[F.SWING_L+s*4]=.75+.35*tense+.04*sin(x)
				q[F.ELBOW_L+s*4]=.55+.35*tense+.04*cos(x)
				q[F.OUT_L+s*4]=.34
				q[F.IN_L+s*4]=.3
			if name=="idle":M.flat(q)
			return pose
		"run":
			var q=F.stand()
			step(m,q,t,3.6,0.,STRIDE[name])
			for k in [F.STEP_L,F.STEP_R]:q[k]+=.2
			q[F.PITCH]-=.2
			q[F.BEND]=-.5+.05*sin(w*2.)
			q[F.NOD]=.86-.05*sin(w*2.)
			q[F.LOOK]=.08*sin(w)
			q[F.TILT]=.14*sin(w+1.)
			q[F.ROLL]+=.08*sin(w)
			q[F.TWIST]=.1*sin(w)
			q[F.SHRUG]=.015
			# The hands are held ready before it and stay there; only the steps shake them a little.
			var shake=.05*sin(w*2.+.6)
			q[F.SWING_L]=1.42+shake
			q[F.ELBOW_L]=.5-shake
			q[F.OUT_L]=.24
			q[F.IN_L]=.05
			q[F.SWING_R]=.42+shake
			q[F.ELBOW_R]=1.5-shake
			q[F.OUT_R]=.34
			q[F.IN_R]=.1
			return [q,Shamble.high(m,t,1.)-M.HIP_AT-.03]
	var pose=moment(m,name,t)
	var q=pose[0]
	match name:
		"grab":
			q[F.BEND]-=.3
			q[F.NOD]+=.42
			q[F.KNEE_L]+=.25
			q[F.STEP_L]+=.2
			q[F.KNEE_R]+=.3
			q[F.WIDE_L]=.12
			M.flat(q)
		"bang":
			q[F.BEND]-=.24+.1*sin(w*2.)
			q[F.NOD]+=.3
			for s in 2:q[F.OUT_L+s*4]=.3
			M.flat(q)
		"crawl":
			# On all fours rather than on the belly.
			for s in 2:q[F.OUT_L+s*4]+=.2
	return pose

# The joints at a moment, and how far both feet may be off the ground.
static func moment(m,name:String,t:float)->Array:
	var q=F.stand()
	var w=TAU*t
	m.limp=0.
	m.wade=0.
	match name:
		"idle":
			slump(q,1.)
			q[F.ROLL]=.035*sin(w)
			q[F.LEAN]=.05*sin(w+.7)
			q[F.BEND]-=.03*sin(w*2.)
			q[F.LOOK]=.18*sin(w+2.)
			q[F.STEP_L]=.1
			q[F.STEP_R]=-.07
			q[F.WIDE_L]=.07
			q[F.WIDE_R]=.09
			q[F.KNEE_L]=.2
			q[F.KNEE_R]=.12
			M.flat(q)
		"drag","reach":
			var fast=name=="reach"
			step(m,q,t,1.35 if fast else .92,0.,STRIDE[name])
			slump(q,.55 if fast else .9)
			q[F.ROLL]+=(.05 if fast else .075)*sin(w)
			q[F.LEAN]-=.08*sin(w)
			if fast:out(q,.08*sin(w*2.),1.35,1.2)
			else:
				q[F.SWING_L]=.12+.16*sin(w+.4)
				q[F.SWING_R]=.02-.12*sin(w)
		"limp","claw":
			var fast=name=="claw"
			step(m,q,t,1.1 if fast else .8,1.,STRIDE[name])
			slump(q,.6 if fast else 1.)
			# The bad leg is dragged along, foot turned out.
			q[F.WIDE_R]+=.14
			q[F.ANKLE_R]-=.3
			q[F.ROLL]+=.1*sin(w+.5)
			q[F.LEAN]-=.13*sin(w+.5)
			q[F.TWIST]+=.16*sin(w)
			q[F.TILT]=.32
			if fast:out(q,.1*sin(w),1.5,.55)
			else:
				q[F.SWING_L]=.3+.12*sin(w)
				q[F.ELBOW_L]=1.05
				q[F.IN_L]=.35
				q[F.SWING_R]=-.1-.1*sin(w)
		"run":
			step(m,q,t,3.6,0.,STRIDE[name])
			q[F.BEND]-=.3
			q[F.NOD]=.3
			q[F.ROLL]+=.06*sin(w)
			out(q,.22*sin(w),1.25,1.05)
			return [q,Shamble.high(m,t,1.)-M.HIP_AT]
		"over":
			# Hands on the edge, belly on it, head first down the other side.
			var up=smoothstep(.12,.4,t)*(1.-smoothstep(.7,.86,t))
			slump(q,.7)
			var s=F.stand()
			M.tuck(s,1.)
			s[F.TWIST]=.18
			s[F.WIDE_R]=.45
			for side in 2:
				s[F.SWING_L+side*4]=1.5
				s[F.ELBOW_L+side*4]=.35
			out(q,0.,1.5*(1.-smoothstep(.75,1.,t)),.5)
			M.blend(q,s,up)
		"grab":
			# Both hands close on him, then the teeth.
			var pull=smoothstep(.12,.5,t)*(1.-smoothstep(.72,1.,t))
			q[F.STEP_L]=.42
			q[F.KNEE_L]=.42
			q[F.STEP_R]=-.32
			q[F.KNEE_R]=.2
			q[F.WIDE_R]=.1
			q[F.PITCH]=-.1
			q[F.BEND]=-.16-.26*pull
			q[F.NOD]=.1+.22*sin(w*2.)*pull-.1*pull
			q[F.LOOK]=.2*pull
			out(q,.05*sin(w*3.),1.42,1.42)
			for s in 2:
				q[F.ELBOW_L+s*4]=lerpf(.25,1.05,pull)
				q[F.IN_L+s*4]=lerpf(.1,.5,pull)
			M.flat(q)
		"bang":
			for s in 2:
				var x=fposmod(t+s*.5,1.)
				var up=smoothstep(.0,.5,x)*(1.-smoothstep(.55,.68,x))
				q[F.SWING_L+s*4]=1.35+.95*up
				q[F.ELBOW_L+s*4]=.75+.75*up
				q[F.OUT_L+s*4]=.12
				q[F.STEP_L+s*4]=.26 if s==0 else -.22
				q[F.KNEE_L+s*4]=.22
			q[F.BEND]=-.2-.07*cos(w*2.)
			q[F.NOD]=.12
			q[F.TWIST]=.14*sin(w)
			q[F.TILT]=.2
			M.flat(q)
		"back","rise_back":
			var k=t if name=="back" else 1.-t
			slump(q,.5)
			M.blend(q,on_back(),k*k*(3.-2.*k))
			if name=="back":
				q[F.KNEE_L]+=.7*sin(PI*k)
				q[F.KNEE_R]+=.5*sin(PI*k)
				q[F.SWING_L]+=.8*sin(PI*k)
				q[F.SWING_R]+=.6*sin(PI*k)
			else:up_from(q,t)
		"front":
			slump(q,.5)
			M.blend(q,m.fall(),t*t*(3.-2.*t))
			q[F.KNEE_L]+=.95*sin(PI*t)
			q[F.KNEE_R]+=.8*sin(PI*t)
		"rise":
			slump(q,.5)
			M.blend(q,m.fall(),1.-t*t*(3.-2.*t))
			up_from(q,t)
		"crawl":
			M.blend(q,m.fall(),1.)
			q[F.LOOK]=0.
			q[F.NOD]=.75
			q[F.BEND]=.3
			q[F.TWIST]=.18*sin(w)
			for s in 2:
				var x=w+PI*s
				q[F.SWING_L+s*4]=2.1+.62*cos(x)
				q[F.OUT_L+s*4]=.4+.12*sin(x)
				q[F.ELBOW_L+s*4]=.75-.55*cos(x)
				q[F.STEP_L+s*4]=.1+.12*sin(x)
				q[F.KNEE_L+s*4]=.15+.12*sin(x)
				q[F.WIDE_L+s*4]=.16
				q[F.ANKLE_L+s*4]=-.8
		"feed":
			M.blend(q,m.kneel(),1.)
			q[F.BEND]=-.55-.06*sin(w)
			q[F.NOD]=-.35+.14*sin(w*2.)
			for s in 2:
				var x=.5+.5*sin(w+PI*s)
				q[F.SWING_L+s*4]=lerpf(.55,.9,x)
				q[F.ELBOW_L+s*4]=lerpf(.7,2.1,x)
				q[F.IN_L+s*4]=.5
	return [q,-1.]

# Legs of a person walking, shortened and set wide.
static func step(m,q,t:float,v:float,limp:float,long_:float):
	m.speed=v
	m.stride=t
	m.long=long_
	m.shuffle=.0 if v>3. else .75
	m.limp=limp
	Shamble.walk(m,q)
	q[F.WIDE_L]+=.055
	q[F.WIDE_R]+=.055

# Shoulders dropped, back bowed, the head hanging to one side.
static func slump(q,k:float):
	q[F.BEND]-=.24*k
	q[F.NOD]-=.18*k
	q[F.TILT]+=.2*k
	q[F.SHRUG]-=.012*k
	q[F.OUT_L]=.1
	q[F.OUT_R]=.05

# Hands towards him.
static func out(q,sway:float,left:float,right:float):
	q[F.NOD]+=.22
	q[F.SWING_L]=left+sway
	q[F.SWING_R]=right-sway
	q[F.ELBOW_L]=.32-sway
	q[F.ELBOW_R]=.42+sway
	q[F.OUT_L]=.06
	q[F.OUT_R]=.06
	q[F.IN_L]=.05
	q[F.IN_R]=.05

static func on_back()->PackedFloat32Array:
	var q=F.stand()
	q[F.PITCH]=PI*.5-.04
	q[F.BEND]=-.05
	q[F.NOD]=.1
	q[F.LOOK]=.7
	q[F.OUT_L]=.95
	q[F.SWING_L]=.1
	q[F.ELBOW_L]=.7
	q[F.OUT_R]=.45
	q[F.SWING_R]=-.05
	q[F.ELBOW_R]=.25
	q[F.STEP_L]=.32
	q[F.KNEE_L]=.7
	q[F.WIDE_L]=.22
	q[F.WIDE_R]=.16
	q[F.ANKLE_L]=-.35
	q[F.ANKLE_R]=-.5
	return q

# Halfway up it is on one knee, hands on the ground.
static func up_from(q,t:float):
	var k=sin(PI*clampf(t*1.15-.1,0.,1.))
	q[F.PITCH]=lerpf(q[F.PITCH],-.75,.6*k)
	q[F.STEP_L]=lerpf(q[F.STEP_L],1.75,k)
	q[F.KNEE_L]=lerpf(q[F.KNEE_L],1.9,k)
	q[F.STEP_R]=lerpf(q[F.STEP_R],.5,k)
	q[F.KNEE_R]=lerpf(q[F.KNEE_R],1.9,k)
	q[F.SWING_L]=lerpf(q[F.SWING_L],1.3,k)
	q[F.SWING_R]=lerpf(q[F.SWING_R],1.4,k)
	q[F.ELBOW_L]=lerpf(q[F.ELBOW_L],.2,k)
	q[F.ELBOW_R]=lerpf(q[F.ELBOW_R],.2,k)
