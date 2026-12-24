extends RefCounted
# The dead that walk: the same thirteen joints as a person (life/figure.gd), but drawn many
# at once. Every movement is worked out beforehand, a row of joints for each moment, and
# kept in one picture that life/husk.gdshader bends the bodies by.
const F=preload("res://life/figure.gd")
const Corpse=preload("res://life/corpse.gd")
const M=preload("res://life/motion.gd")
const Shamble=preload("res://life/shamble.gd")
# Moments of each movement, and whether it goes round.
const CLIPS:={"idle":[20,true],"drag":[24,true],"limp":[24,true],"reach":[24,true],"claw":[24,true],"run":[20,true],
	"grab":[18,true],"bang":[18,true],"reel":[12,false],"back":[16,false],"front":[16,false],"rise":[22,false],
	"rise_back":[22,false],"crawl":[24,true],"feed":[18,true],"over":[20,false]}
# Metres covered by one round of the walks.
const STRIDE:={"drag":.98,"limp":.82,"reach":1.3,"claw":1.08,"run":2.3,"crawl":.62}
# Who they were. Each garment: [cut, colour, weave]; has: what such a one still carries.
const LOOKS:=[
	{"top":["shirt","7d6a55",2],"legs":["jeans","3f5068",6],"feet":["boots","3a2c22"]},
	{"top":["tee","6f7f86",1],"legs":["cargo","4d4a3c"],"feet":["sneakers","74787a"]},
	{"top":["sweater","5c4c46"],"legs":["thermal","33363c"],"feet":["boots","2f2a28"],"woman":1,"style":1},
	{"top":["shirt","8b8a80"],"coat":["jacket","46525c"],"legs":["jeans","384559"],"feet":["sneakers","5d5a57"],"hat":["cap","4f4a44"]},
	{"top":["tee","9a5a4c"],"legs":["jeans","5a6a7c",6],"feet":["sneakers","8a8580"],"woman":1,"style":1},
	{"top":["shirt","5f6b58"],"coat":["vest","a8642c"],"legs":["cargo","43413a"],"feet":["boots","3a2f26"],"hat":["beanie","3a3f46"]},
	# 6: out of an office, tie and all.
	{"top":["shirt","c9c6ba"],"coat":["blazer","3d424c"],"legs":["jeans","353a44"],"feet":["boots","26211d"],"style":0,"has":{"paper":8,"lighter":5,"letter":4,"painkiller":3}},
	{"top":["shirt","5f8f8c"],"legs":["cargo","5a8886"],"feet":["sneakers","b9b6ab"],"woman":1,"style":2,"has":{"bandage":9,"painkiller":6,"antibiotic":2}},
	{"top":["shirt","7f94a8"],"coat":["lab","d8d4c8"],"legs":["jeans","3f434a"],"feet":["boots","2a2420"],"style":5,"has":{"bandage":7,"painkiller":7,"antibiotic":4,"paper":3}},
	# 9: a policeman, and 10 a soldier.
	{"top":["shirt","4a6482"],"legs":["cargo","27303d"],"feet":["boots","1f1c1a"],"hat":["cap","232c3a"],"has":{"rounds":6,"flashlight":5,"bandage":3,"pistol":1}},
	{"top":["shirt","5d6644",3],"coat":["plate","545c40"],"legs":["cargo","565f3f",3],"feet":["boots","2b2723"],"hat":["helmet","56603f"],"has":{"mil_rounds":6,"ration":5,"bandage":5,"batteries":2,"grenade":.3}},
	{"top":["tee","6b6d70"],"coat":["hivis","c9752a"],"legs":["jeans","4d5a66",6],"feet":["boots","4a3527"],"hat":["hard","c9a03a"],"lacks":["leg"],"has":{"nail":7,"tape":5,"gloves":6,"screwdriver":3}},
	{"top":["shirt","84503c",2],"legs":["cargo","5b5340"],"feet":["rubber","36493c"],"hat":["flat","5d564c"],"fat":.02,"has":{"cord":6,"matches":6,"knife":3,"apple":2}},
	{"top":["sweater","6d5560",4],"legs":["skirt","4d4450"],"feet":["sneakers","5a4c44"],"hat":["kerchief","8f5450"],"woman":1,"has":{"thread":7,"needle":4,"candle":4,"soap":3}},
	# 14: caught at home, in his vest and without shoes.
	{"top":["tee","c4c0b2"],"legs":["track","454b55",7],"fat":.045,"style":5,"has":{"lighter":5,"rag":5,"painkiller":3}},
	{"top":["hoodie","5b4a5e"],"legs":["track","2f3742",7],"feet":["sneakers","a39f94"],"lacks":["arm"],"has":{"chocolate":5,"lighter":4,"cards":4}},
	{"top":["shirt","cfcabd"],"coat":["apron","bdb6a6"],"legs":["jeans","40454d"],"feet":["boots","2f2a26"],"fat":.03,"has":{"salt":6,"knife":4,"matches":4}},
	{"top":["tee","a85f4e"],"legs":["skirt","5d6a78",2],"feet":["sneakers","8d8780"],"woman":1,"style":3,"lacks":["arm"],"has":{"cologne":5,"letter":4,"biscuits":3}},
	{"top":["sweater","4f5a52"],"coat":["coat","4b4038"],"legs":["jeans","3a3d42"],"feet":["boots","2a2420"],"hat":["flat","3f3c38"],"has":{"letter":5,"cologne":4,"painkiller":4}}]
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
static func pick(where:String,who:int)->int:
	var from=CROWD[where]
	return from[posmod(hash(who*7+3),from.size())]

static var starts={}
static var film:ImageTexture
static var meshes=[]

# First row, count, round.
static func clip(name:String)->Array:
	return [starts[name],CLIPS[name][0],CLIPS[name][1]]

# Where a movement stands at t (0..1): the two rows around it and how far between.
static func frame(name:String,t:float)->Vector3:
	var n=CLIPS[name][0]
	var first=starts[name]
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
	for look in LOOKS:meshes.append(body(f,look))
	f.node.free()
	var rows=0
	for name in CLIPS:
		starts[name]=rows
		rows+=CLIPS[name][0]
	var data=PackedFloat32Array()
	var m=M.new(f)
	for name in CLIPS:
		var n=CLIPS[name][0]
		for i in n:
			var pose=moment(m,name,i/float(n) if CLIPS[name][1] else i/float(n-1))
			f.settle(pose[0],pose[1])
			for v in f.rows:data.append_array([v.x,v.y,v.z,v.w])
	film=ImageTexture.create_from_image(Image.create_from_data(F.BONES*3,rows,false,Image.FORMAT_RGBAF,data.to_byte_array()))

static func body(f,look:Dictionary)->ArrayMesh:
	var outfit={}
	for k in look:
		if look[k] is Array and k!="lacks":outfit[k]={"cut":look[k][0],"col":Color(look[k][1]),"weave":look[k][2] if look[k].size()>2 else 0}
	f.woman=look.has("woman")
	f.style=look.get("style",0)
	f.girth=look.get("fat",0.)
	f.lacks=look.get("lacks",[])
	f.begin()
	f.head(outfit.get("hat"),outfit.get("coat"))
	f.crown(outfit.get("hat"))
	f.torso(outfit)
	f.arms(outfit)
	f.legs(outfit)
	return f.finish()

# --- Movements --------------------------------------------------------------------------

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
		"reel":
			var k=smoothstep(0.,.25,t)*(1.-smoothstep(.45,1.,t))
			slump(q,.6)
			q[F.PITCH]=.16*k
			q[F.BEND]+=.42*k
			q[F.NOD]+=.55*k
			q[F.TWIST]=.55*k
			q[F.STEP_R]=-.62*k
			q[F.KNEE_R]=.35*k+.1
			q[F.STEP_L]=.35*k
			q[F.SWING_L]=.9*k
			q[F.OUT_L]=.1+.8*k
			q[F.OUT_R]=.1+.7*k
			q[F.SWING_R]=-.5*k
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
