extends RefCounted
# How a blow goes: the way of the tool and of the body under it, from the first step back
# to the last one of coming to rest. Places are in the figure's frame, metres: to the right,
# up, and back (forward is minus); "head" is where the tool points, "edge" the side that meets.
# at: share of the blow at which it lands. mids: what it passes between drawing back and landing.
# Body: turn of the chest, bend, lean, hip forward, hip down, left foot forward, right foot forward.
const GUARD:={
	"two":[Vector3(.14,1.12,-.36),Vector3(-.30,.90,-.30),Vector3(-.3,-.2,-1.)],
	"long":[Vector3(.15,1.08,-.33),Vector3(-.35,.62,-.70),Vector3(-.3,-.6,-.4)],
	"one":[Vector3(.21,1.16,-.32),Vector3(-.12,.88,-.46),Vector3(-.2,-.4,-.9)],
	"knife":[Vector3(.17,1.17,-.31),Vector3(-.28,.12,-.95),Vector3(-.2,-1.,0.)],
	"fork":[Vector3(.24,1.02,-.04),Vector3(-.16,.20,-1.),Vector3(0.,-1.,-.2)]}
const STAND:=[-.12,-.10,0.,0.,.035,.16,-.16]
const MOVES:={
	# --- Both hands. Down over the right shoulder, and the other way back.
	"hew":{"hold":"two","at":.52,"wind":[Vector3(0.38,1.74,0.12),Vector3(0.22,0.42,0.88),Vector3(-0.1,0.85,-0.5)],
		"mids":[[.45,Vector3(0.2,1.82,-0.24),Vector3(0.06,0.92,0.36),Vector3(-0.1,0.3,-1.)]],
		"meet":[Vector3(.03,1.20,-.47),Vector3(-.16,.06,-1.),Vector3(-.28,-1.,0.)],"past":[Vector3(-0.3,0.84,-0.34),Vector3(-0.72,-0.55,-0.25),Vector3(-0.4,-0.4,0.8)],
		"body":[[-0.81,0.12,0.10,-0.16,0.03,0.10,-0.22],[0.47,-0.36,-0.05,0.20,0.08,0.49,-0.24],[0.86,-0.62,-0.10,0.27,0.12,0.49,-0.22]],"side":Vector2(-.35,1.)},
	"hew_back":{"hold":"two","at":.52,"wind":[Vector3(-0.3,1.7,0.02),Vector3(-0.4,0.45,0.8),Vector3(0.1,0.85,-0.5)],
		"mids":[[.45,Vector3(-0.06,1.8,-0.26),Vector3(-0.08,0.92,0.36),Vector3(0.1,0.3,-1.)]],
		"meet":[Vector3(.06,1.20,-.47),Vector3(.10,.06,-1.),Vector3(.28,-1.,0.)],"past":[Vector3(0.36,0.86,-0.3),Vector3(0.72,-0.55,-0.25),Vector3(0.4,-0.4,0.8)],
		"body":[[0.68,0.10,-0.10,-0.14,0.03,0.26,-0.16],[-0.34,-0.34,0.05,0.19,0.07,0.49,-0.20],[-0.73,-0.58,0.10,0.25,0.11,0.49,-0.18]],"side":Vector2(.35,1.)},
	"heave":{"hold":"two","at":.60,"wind":[Vector3(0.1,1.94,0.04),Vector3(0.04,0.1,1.),Vector3(0.,1.,-0.1)],
		"mids":[[.45,Vector3(0.05,1.96,-0.22),Vector3(0.,0.95,0.3),Vector3(0.,0.3,-1.)]],
		"meet":[Vector3(.03,1.10,-.48),Vector3(-.03,-.04,-1.),Vector3(0.,-1.,.05)],"past":[Vector3(.03,.70,-.40),Vector3(-.05,-.78,-.62),Vector3(0.,-.6,.8)],
		"body":[[-0.18,0.26,0.02,-0.19,0.02,0.06,-0.24],[0.10,-0.52,0.00,0.26,0.13,0.52,-0.26],[0.14,-0.86,0.00,0.29,0.18,0.52,-0.24]],"side":Vector2(0.,1.)},
	# Level, from the hip and the shoulder.
	"sweep":{"hold":"two","at":.50,"wind":[Vector3(0.42,1.5,0.15),Vector3(0.2,0.66,0.72),Vector3(0.75,-0.2,-0.35)],
		"mids":[[.5,Vector3(0.5,1.36,-0.26),Vector3(0.9,0.26,0.34),Vector3(0.35,0.,-1.)]],
		"meet":[Vector3(.06,1.34,-.46),Vector3(.06,.10,-1.),Vector3(-1.,0.,-.05)],"past":[Vector3(-0.42,1.34,-0.22),Vector3(-0.8,0.34,0.5),Vector3(0.5,0.,0.8)],
		"body":[[-1.00,0.02,0.07,-0.18,0.05,0.08,-0.22],[0.51,-0.16,-0.04,0.18,0.07,0.46,-0.22],[1.10,-0.20,-0.08,0.23,0.07,0.46,-0.16]],"side":Vector2(-1.,.35)},
	"sweep_back":{"hold":"two","at":.50,"wind":[Vector3(-0.42,1.48,0.02),Vector3(-0.4,0.62,0.66),Vector3(-0.5,-0.2,-0.8)],
		"mids":[[.5,Vector3(-0.42,1.34,-0.32),Vector3(-0.9,0.24,0.3),Vector3(-0.35,0.,-1.)]],
		"meet":[Vector3(.08,1.34,-.46),Vector3(-.02,.10,-1.),Vector3(1.,0.,-.05)],"past":[Vector3(0.5,1.32,-0.08),Vector3(0.8,0.32,0.5),Vector3(-0.5,0.,0.8)],
		"body":[[0.89,0.02,-0.05,-0.11,0.05,0.28,-0.18],[-0.46,-0.16,0.04,0.18,0.07,0.46,-0.18],[-1.00,-0.18,0.08,0.21,0.07,0.46,-0.14]],"side":Vector2(1.,.35)},
	"thrust":{"hold":"fork","at":.46,"wind":[Vector3(.27,1.06,.13),Vector3(-.16,.16,-1.),Vector3(0.,-1.,-.2)],"mids":[],
		"meet":[Vector3(.14,1.18,-.32),Vector3(-.12,.06,-1.),Vector3(0.,-1.,-.1)],"past":[Vector3(.12,1.16,-.40),Vector3(-.10,.02,-1.),Vector3(0.,-1.,-.1)],
		"body":[[-.72,-.04,.02,-.14,.06,.12,-.24],[-.10,-.30,0.,.20,.10,.46,-.28],[.06,-.38,0.,.27,.12,.46,-.28]],"side":Vector2(0.,1.)},
	# --- One hand.
	"strike":{"hold":"one","at":.48,"wind":[Vector3(0.48,1.66,0.16),Vector3(0.08,0.55,0.82),Vector3(0.,0.8,-0.55)],
		"mids":[[.45,Vector3(0.38,1.8,-0.18),Vector3(0.02,0.92,0.36),Vector3(-0.1,0.3,-1.)]],
		"meet":[Vector3(.10,1.38,-.50),Vector3(-.22,.22,-.95),Vector3(-.2,-1.,-.2)],"past":[Vector3(-0.32,0.98,-0.34),Vector3(-0.75,-0.5,-0.3),Vector3(-0.3,-0.5,0.8)],
		"body":[[-0.78,0.08,0.08,-0.14,0.03,0.10,-0.20],[0.46,-0.26,-0.05,0.19,0.06,0.44,-0.22],[0.81,-0.46,-0.08,0.23,0.08,0.44,-0.20]],"side":Vector2(-.4,1.)},
	"strike_back":{"hold":"one","at":.48,"wind":[Vector3(-0.36,1.5,-0.08),Vector3(-0.55,0.5,0.66),Vector3(-0.4,-0.2,-0.9)],
		"mids":[[.5,Vector3(-0.28,1.42,-0.42),Vector3(-0.88,0.34,0.2),Vector3(-0.3,-0.1,-0.9)]],
		"meet":[Vector3(.14,1.34,-.52),Vector3(.02,.18,-1.),Vector3(1.,-.1,0.)],"past":[Vector3(0.6,1.34,0.02),Vector3(0.8,0.25,0.52),Vector3(-0.4,-0.1,0.9)],
		"body":[[0.73,-0.04,-0.05,-0.08,0.05,0.24,-0.16],[-0.36,-0.14,0.04,0.18,0.06,0.44,-0.18],[-0.78,-0.12,0.07,0.21,0.06,0.44,-0.14]],"side":Vector2(1.,.4)},
	"stab":{"hold":"knife","at":.42,"wind":[Vector3(.26,1.12,.04),Vector3(-.10,.10,-1.),Vector3(0.,-1.,0.)],"mids":[],
		"meet":[Vector3(.05,1.30,-.55),Vector3(-.04,.10,-1.),Vector3(0.,-1.,0.)],"past":[Vector3(.03,1.28,-.60),Vector3(-.04,.06,-1.),Vector3(0.,-1.,0.)],
		"body":[[-.50,-.10,.02,-.09,.06,.10,-.18],[.46,-.24,-.03,.17,.08,.42,-.24],[.56,-.30,-.03,.22,.08,.42,-.24]],"side":Vector2(0.,1.)},
	"cut":{"hold":"knife","at":.44,"wind":[Vector3(0.54,1.52,0.08),Vector3(0.45,0.62,0.45),Vector3(0.1,-0.3,-0.9)],
		"mids":[[.5,Vector3(0.52,1.44,-0.34),Vector3(0.8,0.25,-0.4),Vector3(-0.5,-0.2,-0.8)]],
		"meet":[Vector3(.06,1.37,-.52),Vector3(-.15,.08,-1.),Vector3(-1.,-.3,0.)],"past":[Vector3(-0.36,1.12,-0.24),Vector3(-0.92,-0.1,0.1),Vector3(-0.1,-0.4,0.9)],
		"body":[[-0.64,0.02,0.05,-0.11,0.05,0.10,-0.18],[0.42,-0.18,-0.04,0.19,0.06,0.44,-0.20],[0.78,-0.26,-0.06,0.22,0.07,0.44,-0.18]],"side":Vector2(-1.,.5)},
	"cut_back":{"hold":"knife","at":.44,"wind":[Vector3(-0.36,1.36,-0.1),Vector3(-0.85,0.32,0.25),Vector3(-0.2,-0.3,-0.9)],
		"mids":[[.5,Vector3(-0.28,1.36,-0.44),Vector3(-0.85,0.18,-0.45),Vector3(0.4,-0.1,-0.8)]],
		"meet":[Vector3(.11,1.37,-.53),Vector3(.05,.10,-1.),Vector3(1.,-.1,0.)],"past":[Vector3(0.6,1.4,0.),Vector3(0.85,0.28,0.25),Vector3(-0.2,0.,0.9)],
		"body":[[0.64,-0.08,-0.04,-0.07,0.05,0.22,-0.16],[-0.34,-0.14,0.03,0.18,0.06,0.44,-0.18],[-0.70,-0.12,0.05,0.20,0.06,0.44,-0.16]],"side":Vector2(1.,.5)},
	# --- Nothing in them: both fists, the right one first in every pair.
	"jab":{"at":.36,"wind":[Vector3(.13,1.36,-.26),Vector3(-.13,1.36,-.25)],"meet":[Vector3(.12,1.40,-.22),Vector3(-.02,1.47,-.80)],"past":[Vector3(.12,1.40,-.22),Vector3(.00,1.46,-.84)],
		"body":[[.10,-.12,0.,-.03,.05,.18,-.18],[-.42,-.16,.02,.12,.06,.34,-.2],[-.48,-.18,.02,.15,.06,.34,-.2]],"side":Vector2(.1,1.)},
	"cross":{"at":.42,"wind":[Vector3(.20,1.33,-.14),Vector3(-.13,1.38,-.29)],"meet":[Vector3(.00,1.47,-.84),Vector3(-.12,1.42,-.20)],"past":[Vector3(-.04,1.44,-.88),Vector3(-.12,1.41,-.18)],
		"body":[[-.46,-.08,.03,-.07,.05,.16,-.2],[.62,-.22,-.04,.17,.07,.36,-.2],[.74,-.26,-.05,.21,.07,.36,-.16]],"side":Vector2(-.1,1.)},
	"hook":{"at":.44,"wind":[Vector3(0.56,1.34,0.06),Vector3(-0.12,1.38,-0.27)],"mids":[[.5,Vector3(0.62,1.44,-0.36),Vector3(-0.12,1.38,-0.24)]],"meet":[Vector3(.02,1.47,-.70),Vector3(-.13,1.38,-.20)],"past":[Vector3(-.22,1.40,-.36),Vector3(-.14,1.38,-.18)],
		"body":[[-.56,-.06,.08,-.06,.07,.18,-.2],[.50,-.18,-.05,.13,.07,.34,-.2],[.92,-.22,-.08,.16,.07,.34,-.14]],"side":Vector2(-1.,.4)},
	# The foot: how far the right thigh is raised and the knee bent at each of them.
	"kick":{"at":.46,"wind":[Vector3(.22,1.28,-.22),Vector3(-.20,1.32,-.28)],"meet":[Vector3(.30,1.16,-.04),Vector3(-.24,1.30,-.32)],"past":[Vector3(.30,1.14,-.02),Vector3(-.24,1.28,-.30)],
		"foot":[[1.36,1.9],[1.50,.10],[1.34,.08]],
		"body":[[.10,-.16,.04,.02,.03,-.06,0.],[-.20,.24,.05,.10,.03,-.08,0.],[-.22,.20,.05,.14,.03,-.10,0.]],"side":Vector2(0.,1.)}}
# Which blows a weapon has, one after the other; hold: how long it stays in what it hits,
# force: metres a second it shoves one of them back, before the arm behind it is counted.
# far: from the fist to where it bites. low: where the left hand holds, down the handle.
const WAYS:={
	"axe":{"moves":["hew","hew_back"],"hold":.085,"force":1.9,"far":.5,"left":.085,"kind":"blade"},
	"stone_axe":{"moves":["hew","hew_back"],"hold":.08,"force":1.8,"far":.5,"left":.085,"kind":"blade"},
	"pitch_axe":{"moves":["hew","hew_back"],"hold":.08,"force":1.8,"far":.5,"left":.085,"kind":"blade"},
	"iron_axe":{"moves":["hew","hew_back"],"hold":.085,"force":1.9,"far":.5,"left":.085,"kind":"blade"},
	"bat":{"moves":["sweep","sweep_back","hew"],"hold":.055,"force":2.5,"far":.58,"left":.085,"kind":"wood"},
	"nailed_bat":{"moves":["sweep","sweep_back","hew"],"hold":.075,"force":2.3,"far":.56,"left":.085,"kind":"wood"},
	"club":{"moves":["sweep","sweep_back","hew"],"hold":.05,"force":2.1,"far":.56,"left":.085,"kind":"wood"},
	"shovel":{"moves":["sweep","hew","sweep_back"],"hold":.06,"force":2.4,"far":.85,"left":.2,"kind":"iron"},
	"rake":{"moves":["hew","sweep"],"hold":.045,"force":1.6,"far":.86,"left":.22,"kind":"wood"},
	"pickaxe":{"moves":["heave"],"hold":.12,"force":2.2,"far":.58,"left":.1,"kind":"blade"},
	"iron_pick":{"moves":["heave"],"hold":.12,"force":2.2,"far":.58,"left":.1,"kind":"blade"},
	"sledge":{"moves":["heave","sweep"],"hold":.11,"force":3.4,"far":.66,"left":.13,"kind":"iron"},
	"scythe":{"moves":["sweep","sweep_back"],"hold":.05,"force":1.3,"far":.95,"left":.22,"kind":"blade"},
	"pitchfork":{"moves":["thrust"],"hold":.10,"force":2.0,"far":1.,"left":-.32,"kind":"point"},
	"crowbar":{"moves":["strike","strike_back"],"hold":.06,"force":1.9,"far":.6,"kind":"iron"},
	"hammer":{"moves":["strike","strike_back"],"hold":.055,"force":1.6,"far":.34,"kind":"iron"},
	"stone_hammer":{"moves":["strike","strike_back"],"hold":.055,"force":1.6,"far":.34,"kind":"iron"},
	"sickle":{"moves":["cut","cut_back"],"hold":.05,"force":.9,"far":.28,"kind":"blade"},
	"knife":{"moves":["stab","cut","cut_back"],"hold":.05,"force":.8,"far":.16,"kind":"point"},
	"iron_knife":{"moves":["stab","cut","cut_back"],"hold":.05,"force":.8,"far":.16,"kind":"point"},
	"stone_knife":{"moves":["stab","cut","cut_back"],"hold":.05,"force":.8,"far":.16,"kind":"point"},
	"bayonet":{"moves":["stab","cut","cut_back"],"hold":.05,"force":.8,"far":.2,"kind":"point"},
	"screwdriver":{"moves":["stab"],"hold":.05,"force":.7,"far":.18,"kind":"point"},
	"multitool":{"moves":["stab","cut"],"hold":.05,"force":.7,"far":.14,"kind":"point"},
	"fist":{"moves":["jab","cross","hook","kick"],"hold":.035,"force":1.3,"far":0.,"kind":"fist"}}
# The fists before the face, and the feet of one who waits for the next.
const FISTS:=[Vector3(.12,1.41,-.23),Vector3(-.10,1.43,-.33)]

static func at(move:String)->float:return MOVES[move].at

static func stance(id:String)->String:
	if id=="fist":return ""
	return "long" if id in ["shovel","rake","scythe"] else MOVES[WAYS[id].moves[0]].hold

static func basis(head:Vector3,edge:Vector3)->Basis:
	var z=-head.normalized()
	var x=-(edge-z*edge.dot(z)).normalized()
	return Basis(x,z.cross(x),z)

# A row as [place, turn]; for the fists as [right, left].
static func row(r:Array,from:=0):
	return Transform3D(basis(r[from+1],r[from+2]),r[from]) if r.size()-from>2 else [r[from],r[from+1]]

static func mix(a,b,u:float):
	if a is Array:return [a[0].lerp(b[0],u),a[1].lerp(b[1],u)]
	return Transform3D(Basis(a.basis.get_rotation_quaternion().slerp(b.basis.get_rotation_quaternion(),u)),a.origin.lerp(b.origin,u))

static func body(a:Array,b:Array,u:float)->Array:
	var out=[]
	for i in a.size():out.append(lerpf(a[i],b[i],u))
	return out

static func along(way:Array,u:float):
	var i=0
	while i<way.size()-2 and u>way[i+1][0]:i+=1
	return mix(way[i][1],way[i+1][1],(u-way[i][0])/(way[i+1][0]-way[i][0]))

# How far a blow that lands goes on: a bat sweeps him along, an axe stays in him, a point is pulled out.
static func through(id:String,move:String)->float:
	if move in ["thrust","stab","kick","jab","cross"]:return .16
	return {"wood":.68,"iron":.62,"blade":.42,"point":.6,"fist":.5}[WAYS[id].kind]

# Where all of it is at t (0..1). from: [tool, body] it began with, home: where it comes to rest.
# through: how much of the way past the mark is left to it, 1 when it met nothing.
# Gives [tool or fists, body, foot, how far the arms are stretched].
static func moment(move:String,t:float,from:Array,home,through:=1.)->Array:
	var m=MOVES[move]
	var hit=m.at
	var wind=hit*.62
	var meet=row(m.meet)
	var foot=m.get("foot",[])
	if t<wind:
		var u=smoothstep(0.,1.,t/wind)
		# The body goes back before the hands do.
		var v=smoothstep(0.,1.,minf(1.,t/wind*1.18))
		return [mix(from[0],row(m.wind),u),body(from[1],m.body[0],v),[foot[0][0]*u,foot[0][1]*u,u] if not foot.is_empty() else [],(0. if move in ["thrust","stab"] else .92)*u]
	if t<hit:
		# It gathers speed all the way, and the hip is there first.
		var x=(t-wind)/(hit-wind)
		var u=pow(x,1.7)
		var v=smoothstep(0.,1.,minf(1.,x*1.12))
		var way=[[0.,row(m.wind)]]
		for r in m.get("mids",[]):way.append([r[0],row(r,1)])
		way.append([1.,meet])
		var tool=along(way,u)
		# The hands lead and the head of the tool comes after, whipping round at the last.
		if tool is Transform3D:tool.basis=along(way,pow(u,1.25)).basis
		return [tool,body(m.body[0],m.body[1],v),[lerpf(foot[0][0],foot[1][0],v),lerpf(foot[0][1],foot[1][1],u),1.] if not foot.is_empty() else [],lerpf(0. if move in ["thrust","stab"] else .92,1.,smoothstep(0.,.45,u))]
	var past=row(m.past)
	var bent=m.body[2]
	if through<1.:
		# What it meets takes the way out of it, more or less.
		bent=body(m.body[1],m.body[2],minf(1.,through*1.25))
		past=mix(meet,past,through)
	var over=hit+(1.-hit)*lerpf(.18,.42,through)
	if t<over:
		var u=1.-pow(1.-(t-hit)/(over-hit),2.2)
		return [mix(meet,past,u),body(m.body[1],bent,u),[lerpf(foot[1][0],foot[2][0],u),lerpf(foot[1][1],foot[2][1],u),1.] if not foot.is_empty() else [],1.]
	var x=(t-over)/(1.-over)
	var u=smoothstep(0.,1.,x)
	var f=[]
	if not foot.is_empty():
		var back=smoothstep(.0,.55,x)
		f=[lerpf(lerpf(foot[2][0],1.05,back),0.,smoothstep(.3,1.,x)),lerpf(lerpf(foot[2][1],1.5,back),0.,smoothstep(.4,1.,x)),1.-smoothstep(.55,1.,x)]
	return [mix(past,home,u),body(bent,STAND,u),f,1.-smoothstep(0.,.8,x)]
