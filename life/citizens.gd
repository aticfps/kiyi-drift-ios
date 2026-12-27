extends Node3D
# The people of the town before: one film of moments and one sheet for every way of being
# dressed, as with the dead (life/husk.gd).
const F=preload("res://life/figure.gd")
const M=preload("res://life/motion.gd")
const L=preload("res://world/land.gd")
const HALF:=1536
const MOST:=64
const CLIPS:={"walk":24,"hurry":24,"run":20,"flee":20,"carry":24,"phonewalk":24,"stand":24,"wait":24,"phone":24,"talk":24,"tell":24,"sit":24,"sitlook":24,"look":20,"cower":16,"guard":20,"guardwalk":24,"halt":20,"wave":16,"down":4,"cup":24,"sick":24,"chase":20,"feed":18}
const STRIDE:={"walk":1.32,"hurry":1.72,"run":2.75,"flee":2.75,"carry":1.24,"phonewalk":1.24,"guardwalk":1.24,"sick":.92,"chase":2.6}
const PACE:={"stand":.17,"wait":.15,"phone":.2,"talk":.34,"tell":.42,"sit":.18,"sitlook":.22,"look":.42,"cower":.9,"guard":.16,"halt":.4,"wave":.8,"down":.1,"cup":.16,"feed":.55}
const LOOKS:=[
	{"top":["shirt","b9c4cc"],"coat":["blazer","39414f"],"legs":["cargo","2f3440"],"feet":["boots","2a211c"],"build":"plain"},
	{"top":["sweater","a8574a"],"legs":["jeans","45607f",6],"feet":["sneakers","c9c6bd"],"woman":1,"style":1},
	{"top":["tee","4f7f8c",1],"legs":["cargo","6a604a"],"feet":["sneakers","8d9599"],"back":["pack","8a4a34"],"build":"slim"},
	{"top":["shirt","d9d2c2"],"coat":["coat","7a6248"],"legs":["cargo","3b3a3c"],"feet":["boots","35281f"],"woman":1,"style":2,"back":["satchel","5b3a28"]},
	{"top":["hoodie","5f7a52"],"legs":["jeans","3e5470",6],"feet":["sneakers","b8b3a8"],"build":"broad"},
	{"top":["tee","e0d6c0"],"legs":["skirt","8a4a5c"],"feet":["sneakers","d8d2c6"],"woman":1,"style":3},
	{"top":["shirt","7c8f6a",2],"coat":["vest","5b4632"],"legs":["cargo","564d3f"],"feet":["boots","3c2c22"],"hat":["flat","5d564c"],"build":"old"},
	{"top":["shirt","c98f3f"],"coat":["jacket","4e6272"],"legs":["jeans","39495f",6],"feet":["sneakers","6d6a66"],"build":"heavy"},
	{"top":["sweater","d1b26a",4],"legs":["jeans","55708f",6],"feet":["boots","5a3d2c"],"woman":1,"style":1,"neck":["scarf","a8443a"]},
	{"top":["shirt","e8e4da"],"coat":["apron","5a7a5c"],"legs":["cargo","33353b"],"feet":["sneakers","3b3a3c"],"build":"plain"},
	# 10 police, 11 soldier, 12 nurse, 13 in a mask with a bag.
	{"top":["shirt","4a6a92"],"legs":["cargo","27303d"],"feet":["boots","1f1c1a"],"hat":["cap","232c3a"],"build":"broad"},
	{"top":["shirt","66704a",3],"coat":["plate","555d42"],"legs":["cargo","5d6646",3],"feet":["boots","2b2723"],"hat":["helmet","5b6544"],"face":["mask","2f3432"],"build":"broad","rifle":1},
	{"top":["shirt","6fa8a2"],"legs":["cargo","6aa09b"],"feet":["sneakers","e2ded4"],"woman":1,"style":2,"face":["mask","d7dcd8"]},
	{"top":["sweater","6d5a7a"],"coat":["parka","7a6a42"],"legs":["jeans","46566c",6],"feet":["boots","453227"],"bag":"6b3f2a","build":"plain"},
	{"top":["shirt","c4b59a"],"coat":["coat","8a3f3a"],"legs":["cargo","3a3b40"],"feet":["boots","2f241d"],"woman":1,"style":1,"bag":"35506b"},
	{"top":["hoodie","3f5a78"],"legs":["jeans","4c5d72",6],"feet":["sneakers","a9a59a"],"back":["pack","5b6a3c"],"bag":"4a4a4c","build":"slim"},
	# 16: a child.
	{"top":["tee","d9823a"],"legs":["jeans","4d6a8c",6],"feet":["sneakers","c9473a"],"back":["bag","3f7a9a"],"build":"slim"}]
const RIFLE:=Color("2a2c2b")
const POLICE:=10
const SOLDIER:=11
const NURSE:=12
const BAGS:=[13,14,15]
const CHILD:=16
static var film:ImageTexture
static var starts={}
static var meshes=[]
var game
var sheets=[]
# {"p","yaw","look","who","size","clip","t","v","pace","y","from","fade","gore",
#  "way": where to, one after another; "go","rest": how he moves and stands; "then": called when
#  he is there; "face": a place he looks at; "wait_": seconds until he sets out; "held"; "gone"}
var all=[]
var mat=ShaderMaterial.new()
var ink=ShaderMaterial.new()

static func make():
	if film!=null:return
	var f=F.new()
	f.node=MeshInstance3D.new()
	f.tone=Color.WHITE
	for look in LOOKS:
		var outfit={}
		for k in look:if look[k] is Array:outfit[k]={"cut":look[k][0],"col":Color(look[k][1]),"weave":look[k][2] if look[k].size()>2 else 0}
		f.woman=look.has("woman")
		f.style=look.get("style",0)
		f.long=f.style>0
		f.form(look.get("build","plain" if not f.woman else "slim"))
		f.dress(outfit)
		# dress() has finished it; what is carried is one more surface's worth of the same arrays.
		meshes.append(with_things(f,look))
	f.form("plain")
	f.woman=false
	var data=PackedFloat32Array()
	var rows=0
	var m=M.new(f)
	for name in CLIPS:
		starts[name]=rows
		rows+=CLIPS[name]
		for i in CLIPS[name]:
			var pose=moment(m,name,i/float(CLIPS[name]))
			f.settle(pose[0],pose[1])
			for v in f.rows.slice(0,F.BONES*3):data.append_array([v.x,v.y,v.z,v.w])
	f.node.free()
	film=ImageTexture.create_from_image(Image.create_from_data(F.BONES*3,rows,false,Image.FORMAT_RGBAF,data.to_byte_array()))

static func with_things(f,look:Dictionary)->ArrayMesh:
	if look.has("woman"):
		for i in f.share.size():f.share[i].y+=20.
	if look.has("bag"):
		var c=Color(look.bag)
		var n=f.verts.size()
		f.weave=0.
		f.box(Vector3(.24,.5,-.03),Vector3(.17,.4,.56),c,F.GEAR,F.FORE_R)
		f.box(Vector3(.24,.72,-.03),Vector3(.03,.05,.16),c.darkened(.4),F.GEAR,F.FORE_R)
		f.box(Vector3(.24,.5,-.03),Vector3(.18,.41,.05),c.darkened(.3),F.GEAR,F.FORE_R)
		for i in range(n,f.verts.size()):f.joints[i]=Vector2(F.HAND_R,F.HAND_R)
	if look.has("rifle"):
		var tilt=Basis(Vector3.BACK,.55)
		var o=Vector3(.02,1.2,-.24)
		f.box(o,Vector3(.42,.075,.045),RIFLE,F.GEAR,F.CHEST,tilt)
		f.box(o+tilt*Vector3(-.36,.012,0),Vector3(.34,.03,.03),RIFLE,F.GEAR,F.CHEST,tilt)
		f.box(o+tilt*Vector3(.3,-.02,0),Vector3(.22,.1,.04),RIFLE,F.GEAR,F.CHEST,tilt)
		f.box(o+tilt*Vector3(-.03,-.12,0),Vector3(.06,.18,.035),RIFLE,F.GEAR,F.CHEST,tilt)
	return f.finish(false)

# Joint angles of one moment.
static func moment(m,name:String,t:float)->Array:
	var q=F.stand()
	var w=TAU*t
	var low=-1.
	m.limp=0.
	m.arms=1.
	m.phase=t
	match name:
		"walk","phonewalk","carry","guardwalk":
			m.speed=1.35
			m.stride=t
			m.stroll(q)
			if name=="carry":
				q[F.SWING_R]=.02*sin(w)
				q[F.ELBOW_R]=.08
				q[F.OUT_R]=.2
				q[F.LEAN]+=.07
				q[F.SWING_L]*=.8
				q[F.BEND]-=.06
			elif name=="phonewalk":ear(q,w)
			elif name=="guardwalk":arms_on_gun(q)
		"sick":
			m.speed=.8
			m.stride=t
			m.limp=.55
			m.stroll(q)
			m.limp=0.
			q[F.BEND]-=.28
			q[F.NOD]-=.3
			q[F.TILT]+=.16
			q[F.SWING_L]=.25+.08*sin(w)
			q[F.ELBOW_L]=1.35
			q[F.IN_L]=.7
			q[F.SWING_R]*=.5
		"chase":
			m.speed=4.
			m.stride=t
			m.walk(q)
			low=-.062-.042*cos(TAU*2.*(t-.15))
			q[F.BEND]-=.2
			for side in 2:
				var a=F.SWING_L+side*4
				q[a]=1.25+.18*sin(w*2.+side*2.)
				q[a+1]=.12
				q[a+2]=.1
				q[a+3]=.45+.2*sin(w+side*2.)
		"feed":
			q=m.kneel()
			q[F.BEND]=-.85+.12*sin(w*2.)
			q[F.NOD]=-.3+.15*sin(w*2.+1.)
			for side in 2:q[F.SWING_L+side*4]=1.25+.15*sin(w*2.+side*2.4)
		"hurry":
			m.speed=2.15
			m.stride=t
			m.walk(q)
			q[F.BEND]-=.05
		"run","flee":
			m.speed=4.3
			m.stride=t
			m.walk(q)
			if name=="flee":
				# Head round to what comes after them, one arm out in front.
				q[F.LOOK]+=.75
				q[F.TWIST]+=.18
				q[F.SWING_R]=1.25+.2*sin(w)
				q[F.ELBOW_R]=.7
			low=-.062-.042*cos(TAU*2.*(t-.15))
		"stand","look","phone","talk","tell","wait","guard","halt","wave","cup":
			q[F.BEND]=-.03+.012*sin(w)
			q[F.SHRUG]=.004*sin(w)
			q[F.ROLL]=.02*sin(w)
			q[F.LEAN]=-.028*sin(w)
			q[F.STEP_L]=.05
			q[F.STEP_R]=-.03
			q[F.WIDE_L]=.06
			q[F.WIDE_R]=.06
			q[F.KNEE_L]=.08
			q[F.KNEE_R]=.08
			q[F.SWING_L]=.05
			q[F.SWING_R]=.03
			q[F.ELBOW_L]=.28
			q[F.ELBOW_R]=.28
			q[F.OUT_L]=.1
			q[F.OUT_R]=.1
			match name:
				"stand":q[F.LOOK]=.4*sin(w)
				"wait":
					for j in M.EASE.folded:q[j[0]]=j[1]
					q[F.LOOK]=.5*sin(w)
				"look":
					q[F.LOOK]=.95*sin(w)
					q[F.TWIST]=.3*sin(w)
					q[F.BEND]-=.08
					q[F.SHRUG]=.014
					q[F.SWING_L]=.5
					q[F.ELBOW_L]=1.9
					q[F.IN_L]=.7
				"phone":
					ear(q,w)
					q[F.LOOK]=.3*sin(w)
				"talk":
					q[F.SWING_R]=.55+.22*sin(w*2.)
					q[F.ELBOW_R]=1.25+.3*sin(w*2.+1.)
					q[F.OUT_R]=.25+.1*sin(w)
					q[F.SWING_L]=.3+.2*maxf(0.,sin(w))
					q[F.ELBOW_L]=.7+.5*maxf(0.,sin(w))
					q[F.NOD]=.07*sin(w*3.)
					q[F.LEAN]+=.03*sin(w)
				"tell":
					q[F.SWING_R]=1.35+.18*sin(w*2.)
					q[F.ELBOW_R]=.5+.3*sin(w*2.)
					q[F.OUT_R]=.35
					q[F.SWING_L]=.6
					q[F.ELBOW_L]=1.4
					q[F.LOOK]=.3*sin(w)
					q[F.BEND]-=.08
				"cup":
					q[F.SWING_R]=.5+.35*smoothstep(.4,.95,sin(w))
					q[F.ELBOW_R]=1.55+.75*smoothstep(.4,.95,sin(w))
					q[F.IN_R]=.35
				"guard":
					arms_on_gun(q)
					q[F.LOOK]=.6*sin(w)
				"halt":
					arms_on_gun(q)
					q[F.SWING_L]=1.45+.06*sin(w)
					q[F.ELBOW_L]=.15
					q[F.OUT_L]=.12
					q[F.IN_L]=0.
				"wave":
					q[F.SWING_R]=2.5
					q[F.OUT_R]=.35+.3*sin(w)
					q[F.ELBOW_R]=.45+.35*sin(w)
			M.flat(q)
		"sit","sitlook":
			# On a chair: the seat at .48.
			q[F.BEND]=-.08+.012*sin(w)
			for side in 2:
				var k=F.STEP_L+side*4
				q[k]=1.42
				q[k+1]=.09
				q[k+2]=1.45
				q[k+3]=.03
			q[F.SWING_L]=.75
			q[F.ELBOW_L]=1.05
			q[F.IN_L]=.45
			q[F.SWING_R]=.7+.3*smoothstep(.3,.95,sin(w))
			q[F.ELBOW_R]=1.1+1.05*smoothstep(.3,.95,sin(w))
			q[F.IN_R]=.4
			q[F.LOOK]=.35*sin(w+1.)
			if name=="sitlook":
				q[F.ELBOW_R]=1.1+.4*sin(w*2.)
				q[F.SWING_R]=.85+.2*sin(w*2.)
				q[F.NOD]=.06*sin(w*3.)
				q[F.LOOK]=.5*sin(w)
		"cower":
			q=m.kneel()
			q[F.BEND]=-.75+.03*sin(w*2.)
			q[F.NOD]=-.35
			for side in 2:
				var a=F.SWING_L+side*4
				q[a]=2.2+.05*sin(w*2.+side)
				q[a+1]=.35
				q[a+2]=.6
				q[a+3]=2.1
		"down":
			m.cold=0.
			q=m.lie()
			q[F.SWING_L]=1.5
			q[F.ELBOW_L]=.4
			q[F.KNEE_L]=.7
	return [q,low]

static func ear(q,w:float):
	q[F.SWING_R]=.95+.03*sin(w)
	q[F.OUT_R]=.42
	q[F.IN_R]=.35
	q[F.ELBOW_R]=2.42
	q[F.TILT]=-.14
	q[F.NOD]=-.1

static func arms_on_gun(q):
	q[F.SWING_R]=.28
	q[F.OUT_R]=.24
	q[F.IN_R]=.72
	q[F.ELBOW_R]=1.55
	q[F.SWING_L]=.62
	q[F.OUT_L]=.12
	q[F.IN_L]=.78
	q[F.ELBOW_L]=1.35

func setup(to):
	game=to
	make()
	ink.shader=preload("res://life/husk_ink.gdshader")
	ink.set_shader_parameter("film",film)
	mat.shader=preload("res://life/citizen.gdshader")
	mat.set_shader_parameter("film",film)
	mat.next_pass=ink
	for mesh in meshes:
		sheets.append(game.life.wild.sheet(mesh,mat,true,MOST))
		game.life.wild.get_child(-1).reparent(self,false)

func add(look:int,p:Vector2,clip:="stand",yaw:=0.,extra:={})->Dictionary:
	var who=all.size()*37+look*5+3
	var a={"p":p,"yaw":yaw,"look":look,"who":extra.get("who",who),"size":(.66 if look==CHILD else .95+.09*fposmod(who*.37,1.)),"clip":clip,"t":fposmod(who*.417,1.),"way":[],"v":0.,"pace":1.3*(.88+.24*fposmod(who*.231,1.)),"up":0.,"from":0,"fade":1.,"gore":0.,"rest":clip,"go":"walk","near":[]}
	for k in extra:a[k]=extra[k]
	all.append(a)
	return a

func play(a:Dictionary,clip:String):
	if a.clip==clip:return
	a.from=row(a)
	a.fade=0.
	a.clip=clip
	if not STRIDE.has(clip):a.t=fposmod(a.who*.73,1.)

func row(a:Dictionary)->int:return starts[a.clip]+int(a.t*CLIPS[a.clip])%CLIPS[a.clip]

# Where he stands, INF without him: they walk around him as around each other.
var hero:=Vector2.INF
var turn:=0

# Who is close enough to be walked around, looked up for a few of them in every frame.
func look_around():
	var n=all.size()
	for i in mini(n,maxi(4,n/6+1)):
		turn=(turn+1)%n
		var a=all[turn]
		a.near=all.filter(func(b):return b.p.distance_squared_to(a.p)<9. and not is_same(a,b) and not b.get("gone",false)) if not a.way.is_empty() else []

func step(dt:float):
	if all.is_empty():return
	look_around()
	for a in all:
		if a.get("gone",false):continue
		if a.has("wait_"):
			a.wait_-=dt
			if a.wait_<=0.:a.erase("wait_")
		var moving=not a.way.is_empty() and not a.has("wait_") and not a.get("held",false)
		var want=a.pace if moving else 0.
		a.v=move_toward(a.v,want,dt*(7. if a.pace>2.5 else 3.5))
		if not a.way.is_empty() and a.v>.02:
			var to=a.way[0]-a.p
			var dir=to.normalized()
			if to.length()<.45+a.v*.12:
				a.way.pop_front()
				if a.way.is_empty() and a.has("then"):a.then.call(a)
			# Out of each other's way.
			var push=Vector2.ZERO
			for b in a.near:push+=aside(a,dir,b.p,1.1)
			if hero!=Vector2.INF:push+=aside(a,dir,hero,1.2)
			dir=(dir+push).normalized()
			a.yaw=lerp_angle(a.yaw,Vector2.UP.angle_to(dir),1.-exp(-dt*8.))
			a.p+=dir*a.v*dt
		else:make_way(a,dt)
		if a.way.is_empty() and a.has("face"):
			a.yaw=lerp_angle(a.yaw,Vector2.UP.angle_to(a.face-a.p),1.-exp(-dt*5.))
		if a.v>.25:
			play(a,a.go)
			a.t=fposmod(a.t+a.v*dt/STRIDE[a.go]/a.size,1.)
		else:
			play(a,a.rest)
			a.t=fposmod(a.t+dt*PACE.get(a.clip,.2)*(.9+.2*fposmod(a.who*.31,1.)),1.)
		a.fade=minf(1.,a.fade+dt/.18)

# Whoever stands steps aside for him, half a step, and back when he has gone: nobody can be
# shut in between people and tables.
func make_way(a:Dictionary,dt:float):
	if hero==Vector2.INF or a.has("y") or a.rest in ["down","feed","chase"]:return
	var d=a.p-hero
	var near=d.length()
	if near<.8 and near>.01:
		if not a.has("post"):a.post=a.p
		if a.p.distance_to(a.post)<.9:a.p+=d/near*dt*1.3
	elif a.has("post") and a.post.distance_to(hero)>1.3:
		a.p=a.p.move_toward(a.post,dt*.8)
		if a.p==a.post:a.erase("post")

static func aside(a:Dictionary,dir:Vector2,other:Vector2,wide:float)->Vector2:
	var d=a.p-other
	var r=d.length()
	if r>=wide or r<.01 or dir.dot(-d/r)<=-.3:return Vector2.ZERO
	return (d/r*.55+Vector2(-dir.y,dir.x)*.35)*(wide-r)

func clear():
	# Neighbours know each other: let go of it, or none of them is ever forgotten.
	for a in all:
		a.near=[]
		a.erase("then")
	all.clear()
	turn=0
	for s in sheets:s.visible_instance_count=0

func draw():
	var n=PackedInt32Array()
	n.resize(sheets.size())
	for a in all:
		if a.get("gone",false):continue
		var c=CLIPS[a.clip]
		var x=a.t*c
		var r0=starts[a.clip]+int(x)%c
		var r1=starts[a.clip]+(int(x)+1)%c
		var k=x-floorf(x)
		if a.fade<1.:
			r1=r0
			r0=a.from
			k=smoothstep(0.,1.,a.fade)
		var at=Vector3(a.p.x,(a.y if a.has("y") else L.y(a.p))+a.up,a.p.y)
		var how=Color(r0-HALF,r1-HALF,minf(k,.999),floorf(fposmod(a.who,900.))+minf(a.gore,.98))
		var stand=Transform3D(Basis(Vector3.UP,-a.yaw).scaled_local(Vector3.ONE*a.size),at)
		var i=n[a.look]
		if i>=MOST:continue
		n[a.look]+=1
		sheets[a.look].set_instance_transform(i,stand)
		sheets[a.look].set_instance_custom_data(i,how)
		sheets[a.look].set_instance_color(i,Color(1,1,1,1))
		game.lights.casts.put(sheets[a.look].get_meta("cast"),stand,how,.95)
	for i in sheets.size():sheets[i].visible_instance_count=n[i]
