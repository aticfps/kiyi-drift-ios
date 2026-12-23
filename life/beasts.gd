extends RefCounted
# The animals: what each kind is like, where and when it lives, and its low-poly body.
# life/wild.gd keeps herds of them, life/hunt.gd takes them.
const Batch=preload("res://world/batch.gd")
const DEER:=0
const RABBIT:=1
const BOAR:=2
const WOLF:=3
const PARTRIDGE:=4
const DUCK:=5
# Ran off from the villages; life/stock.gd keeps those that are caught.
const SHEEP:=6
const HEN:=7
const BEAR:=8
# herd: how many together. walk, run: m/s. see, hear: how far a person is noticed in the
# open by day, and how much of the noise. active: hours it is on its legs, the rest it lies.
# hp: arrows it takes. body: half length and half width to hit. high: middle of the trunk.
# meat, bone, hide, fat, feather: what it gives. hours: to skin with a stone knife.
const WHAT:=[
	{"name":"Geyik","track":"Çatal tırnak izi","herd":[2,5],"walk":1.1,"run":9.,"see":46.,"hear":1.15,"nose":1.,"active":[[4.5,9.5],[16.,22.]],"hp":1.,"body":Vector2(.72,.24),"high":1.05,"kg":95.,"meat":22,"bone":4,"hide":2,"fat":2,"feather":0,"hours":1.7,"print":.2,"col":"8d5f3c"},
	{"name":"Tavşan","track":"Dörtlü küçük iz","herd":[1,3],"walk":0.6,"run":8.4,"see":26.,"hear":1.2,"nose":.5,"active":[[3.5,9.],[17.,23.5]],"hp":.16,"body":Vector2(.2,.1),"high":.16,"kg":3.2,"meat":1,"bone":1,"hide":1,"fat":0,"feather":0,"hours":.25,"print":.13,"col":"94785a"},
	{"name":"Yaban domuzu","track":"Yayvan tırnak izi","herd":[1,4],"walk":0.95,"run":6.8,"see":24.,"hear":1.1,"nose":1.3,"active":[[18.,24.],[0.,7.]],"hp":1.5,"body":Vector2(.6,.25),"high":.58,"kg":80.,"meat":20,"bone":4,"hide":2,"fat":6,"feather":0,"hours":1.8,"print":.22,"col":"4a3d35"},
	{"name":"Kurt","track":"Pençeli iz","herd":[3,5],"walk":1.3,"run":8.6,"see":60.,"hear":1.3,"nose":1.4,"active":[[19.,24.],[0.,7.5]],"hp":.8,"body":Vector2(.55,.17),"high":.62,"kg":38.,"meat":8,"bone":3,"hide":2,"fat":0,"feather":0,"hours":1.1,"print":.19,"col":"7b7468"},
	{"name":"Keklik","track":"Üç parmaklı iz","herd":[3,7],"walk":0.5,"run":10.5,"see":15.,"hear":1.,"nose":0.,"active":[[5.,20.]],"hp":.12,"body":Vector2(.17,.1),"high":.18,"kg":.5,"meat":0,"bone":0,"hide":0,"fat":0,"feather":5,"hours":.12,"print":.1,"col":"8a7a68"},
	{"name":"Yaban ördeği","track":"Perdeli iz","herd":[2,7],"walk":0.4,"run":12.5,"see":30.,"hear":1.,"nose":0.,"active":[[4.,21.]],"hp":.14,"body":Vector2(.22,.11),"high":.2,"kg":1.1,"meat":1,"bone":0,"hide":0,"fat":0,"feather":6,"hours":.18,"print":.11,"col":"7a6a55"},
	{"name":"Koyun","track":"Küçük çatal iz","herd":[2,5],"walk":0.9,"run":4.8,"see":9.,"hear":.35,"nose":0.,"active":[[5.,21.]],"hp":.8,"body":Vector2(.5,.24),"high":.62,"kg":52.,"meat":16,"bone":3,"hide":1,"fat":2,"feather":0,"hours":1.3,"print":.16,"col":"efe0c0"},
	{"name":"Tavuk","track":"Üç parmaklı iz","herd":[2,6],"walk":0.45,"run":3.,"see":4.5,"hear":.25,"nose":0.,"active":[[5.,21.5]],"hp":.12,"body":Vector2(.2,.12),"high":.24,"kg":1.9,"meat":0,"bone":0,"hide":0,"fat":0,"feather":6,"hours":.15,"print":.1,"col":"a5683c"},
	{"name":"Ayı","track":"Geniş pençe izi","herd":[1,1],"walk":1.1,"run":7.6,"see":30.,"hear":1.1,"nose":1.5,"active":[[4.,10.],[17.,24.],[0.,1.5]],"hp":2.7,"body":Vector2(.85,.38),"high":.82,"kg":170.,"meat":38,"bone":6,"hide":4,"fat":14,"feather":0,"hours":3.2,"print":.3,"col":"4d3526"}]

# How they move, in the order of WHAT. trot: the pace they keep up for long, m/s. burn: how
# many seconds the full run lasts before they tire. push: how fast they gather speed, m/s².
# grip: how hard they can turn, m/s². stride: metres from one print of a foot to its next at a
# walk, a trot and a run. The legs swing by that and never slide.
# run is what they do in flight, not the record of the species; birds run at their trot.
const PACE:=[
	{"trot":3.3,"burn":6.,"push":6.,"grip":7.5,"stride":[1.5,2.4,4.]},
	{"trot":2.4,"burn":5.,"push":9.,"grip":13.,"stride":[.36,1.,2.]},
	{"trot":2.5,"burn":5.,"push":5.5,"grip":7.,"stride":[.95,1.6,2.5]},
	{"trot":2.8,"burn":14.,"push":5.5,"grip":8.,"stride":[1.15,1.9,3.2]},
	{"trot":2.2,"burn":8.,"push":7.,"grip":9.,"stride":[.2,.3,.42]},
	{"trot":1.1,"burn":14.,"push":6.5,"grip":8.,"stride":[.2,.28,.4]},
	{"trot":2.2,"burn":5.,"push":4.,"grip":5.5,"stride":[.95,1.5,2.2]},
	{"trot":1.4,"burn":4.,"push":4.5,"grip":6.,"stride":[.28,.4,.55]},
	{"trot":2.7,"burn":8.,"push":4.,"grip":6.5,"stride":[1.25,1.9,3.]}]

# Metres from print to print at this speed.
static func stride(kind:int,speed:float)->float:
	var w=WHAT[kind]
	var m=PACE[kind]
	if speed<m.trot:return lerpf(m.stride[0],m.stride[1],smoothstep(w.walk,m.trot,speed))
	return lerpf(m.stride[1],m.stride[2],smoothstep(m.trot,maxf(w.run*.85,m.trot+.1),speed))

# How far a leg swings to each side at a walk, a trot and a run, so that a foot on the ground
# stays where it was put down: it is down for half of the stride. hip: metres.
static func sweep(kind:int,hip:float)->Vector3:
	var long=PACE[kind].stride
	var at=func(i:int):return asin(clampf(long[i]/(4.*hip),0.,.78))
	return Vector3(at.call(0),at.call(1),at.call(2))

# What the shader calls it: up to 1 a walk, to 1.25 a trot, 2 a gallop.
static func gait(kind:int,speed:float)->float:
	var w=WHAT[kind]
	var m=PACE[kind]
	if speed<=w.walk:return speed/w.walk
	# A rabbit hops as soon as it hurries.
	if kind==RABBIT:return lerpf(1.,2.,smoothstep(w.walk,m.trot,speed))
	if speed<=m.trot*1.15:return lerpf(1.,1.25,(speed-w.walk)/(m.trot*1.15-w.walk))
	return lerpf(1.25,2.,smoothstep(m.trot*1.15,maxf(w.run*.7,m.trot*1.3),speed))

# How far from what frightened it one feels safe again.
static func safe(kind:int)->float:
	return clampf(WHAT[kind].see*1.5,32.,72.)

# Those that once belonged to somebody.
static func tame(kind:int)->bool:
	return kind==SHEEP or kind==HEN

static func flies(kind:int)->bool:
	return kind==PARTRIDGE or kind==DUCK

static func awake(kind:int,hour:float)->bool:
	return WHAT[kind].active.any(func(a):return hour>=a[0] and hour<a[1])

# How likely each kind is at a place: [forest, dry, mountain, swamp, metres to open water].
static func odds(forest:float,dry:float,mountain:float,swamp:float,shore:float)->Array:
	var open=1.-forest
	return [.15*forest*(1.-.6*swamp),.08+.15*open,.08*forest+.09*swamp,.022*forest+.035*mountain,.03+.13*open*(1.-swamp),.4*(1.-smoothstep(18.,70.,shore))+.2*swamp]

# --- Bodies -----------------------------------------------------------------------------

# Rings along the body: [height, along, half width, half height]. shade: colour from belly
# to back.
static func hull(b,rings:Array,belly:Color,back:Color,n:=8):
	for i in rings.size()-1:
		var p=rings[i]
		var q=rings[i+1]
		for k in n:
			var a=TAU*(k+.5)/n
			var c=TAU*(k+1.5)/n
			var u=.5+.5*sin((a+c)*.5)
			var col=belly.lerp(back,smoothstep(.18,.55,u))
			b.quad(Vector3(cos(a)*p[2],p[0]+sin(a)*p[3],p[1]),Vector3(cos(c)*p[2],p[0]+sin(c)*p[3],p[1]),Vector3(cos(c)*q[2],q[0]+sin(c)*q[3],q[1]),Vector3(cos(a)*q[2],q[0]+sin(a)*q[3],q[1]),col)
	for e in [0,rings.size()-1]:
		var p=rings[e]
		for k in n:
			var a=TAU*(k+.5)/n
			var c=TAU*(k+1.5)/n
			b.tri(Vector3(0,p[0],p[1]),Vector3(cos(c)*p[2],p[0]+sin(c)*p[3],p[1]),Vector3(cos(a)*p[2],p[0]+sin(a)*p[3],p[1]),belly.lerp(back,.6))

# Four legs: x half track, hip and knee heights, thickness at hip, knee and foot.
static func legs(b,x:float,front:float,hind:float,hip:float,knee:float,r:Array,col:Color,hoof:Color):
	for k in 4:
		var s=-1. if k%2==0 else 1.
		var z=front if k<2 else hind
		b.tag=Vector2(2.+k,0.)
		b.rod(Vector3(s*x,hip,z),Vector3(s*x,knee,z),r[0]*(1.35 if k>1 else 1.),col,6,r[1])
		b.tag=Vector2(2.+k,1.)
		b.rod(Vector3(s*x,knee,z),Vector3(s*x,r[2]*1.6,z),r[1],col.darkened(.12),6,r[2])
		b.rod(Vector3(s*x,r[2]*1.7,z),Vector3(s*x,0,z-.02),r[2]*1.1,hoof,6,r[2]*1.35)

static func eyes(b,x:float,y:float,z:float,r:float):
	b.tag=Vector2(1.,2.)
	for s in [-1.,1.]:b.box(Vector3(s*x,y,z),Vector3.ONE*r,Color("15110f"))
	b.tag=Vector2(1.,0.)

static func ear(b,x:float,y:float,z:float,out:Vector3,wide:float,col:Color):
	for s in [-1.,1.]:
		var c=Vector3(s*x,y,z)
		var tip=c+Vector3(s*out.x,out.y,out.z)
		b.tri(c+Vector3(-wide*s,0,0),c+Vector3(wide*s,0,.01),tip,col)
		b.tri(c+Vector3(-wide*s,0,-.012),c+Vector3(wide*s,0,-.012),tip,col.darkened(.3))

# The mesh and what the shader needs to know: {"mesh","high","along","graze"}.
static func body(kind:int,male:=false)->Dictionary:
	var b=Batch.new()
	var coat=Color(WHAT[kind].col)
	match kind:
		DEER:
			var pale=Color("b99a72")
			hull(b,[[1.12,.74,.05,.07],[1.1,.64,.165,.19],[1.05,.34,.195,.225],[1.03,-.06,.205,.24],[1.06,-.36,.185,.25],[1.12,-.56,.11,.17]],pale,coat)
			b.tag=Vector2(8.,0.)
			b.rod(Vector3(0,1.16,.72),Vector3(0,.98,.8),.045,Color("e3d3b4"),5,.03)
			b.tag=Vector2(1.,0.)
			# Neck and head, held up.
			hull(b,[[1.1,-.44,.115,.17],[1.32,-.62,.075,.12],[1.52,-.72,.062,.1],[1.6,-.78,.06,.075]],pale.lerp(coat,.5),coat.darkened(.08 if male else 0.),7)
			hull(b,[[1.63,-.7,.05,.06],[1.62,-.82,.068,.075],[1.57,-.95,.048,.055],[1.52,-1.07,.034,.038],[1.51,-1.1,.02,.022]],pale,coat,7)
			b.box(Vector3(0,1.525,-1.1),Vector3(.045,.035,.03),Color("231b18"))
			eyes(b,.064,1.645,-.87,.03)
			ear(b,.055,1.68,-.72,Vector3(.15,.09,.03),.035,coat)
			if male:
				# Antlers: a beam that sweeps back and up, with tines.
				var horn=Color("a58a62")
				for s in [-1.,1.]:
					var pts=[Vector3(.035,1.69,-.76),Vector3(.14,1.9,-.66),Vector3(.25,2.1,-.68),Vector3(.24,2.3,-.8)]
					for i in 3:b.rod(pts[i]*Vector3(s,1,1),pts[i+1]*Vector3(s,1,1),.024-.005*i,horn,5,.019-.005*i)
					b.rod(Vector3(s*.06,1.75,-.75),Vector3(s*.1,1.82,-.96),.014,horn,4,.005)
					b.rod(Vector3(s*.16,1.94,-.66),Vector3(s*.2,1.99,-.88),.013,horn,4,.005)
					b.rod(Vector3(s*.25,2.1,-.68),Vector3(s*.34,2.24,-.56),.012,horn,4,.004)
			legs(b,.115,-.36,.5,.98,.52,[.07,.036,.022],coat.darkened(.06),Color("241d1a"))
			return {"mesh":b.mesh(),"high":Vector3(.98,.52,1.12),"along":Vector3(-.36,.5,-.46),"graze":1.62}
		RABBIT:
			var pale=Color("cbb594")
			hull(b,[[.13,.2,.03,.04],[.15,.13,.08,.095],[.15,.02,.082,.095],[.14,-.09,.06,.07],[.145,-.14,.035,.045]],pale,coat,7)
			b.tag=Vector2(8.,0.)
			b.box(Vector3(0,.16,.21),Vector3(.05,.05,.045),Color("f0e8da"))
			b.tag=Vector2(1.,0.)
			hull(b,[[.18,-.09,.035,.04],[.2,-.15,.046,.05],[.19,-.21,.034,.036],[.185,-.24,.015,.018]],pale,coat,7)
			eyes(b,.043,.21,-.17,.018)
			ear(b,.02,.235,-.13,Vector3(.03,.15,.05),.018,coat)
			legs(b,.045,-.08,.1,.11,.06,[.03,.02,.014],coat,coat.darkened(.2))
			return {"mesh":b.mesh(),"high":Vector3(.11,.06,.17),"along":Vector3(-.08,.1,-.1),"graze":.7}
		BOAR:
			var pale=Color("5e5147")
			hull(b,[[.6,.62,.05,.07],[.6,.52,.17,.19],[.6,.2,.215,.235],[.63,-.12,.235,.27],[.65,-.36,.2,.26],[.62,-.5,.15,.2]],pale,coat)
			# Bristles along the ridge.
			for i in 9:
				var z=-.44+.1*i
				b.tri(Vector3(-.02,.86-.012*i,z),Vector3(.02,.86-.012*i,z+.05),Vector3(0,.95-.016*i,z+.05),coat.darkened(.35))
			b.tag=Vector2(8.,0.)
			b.rod(Vector3(0,.68,.62),Vector3(.02,.45,.68),.012,coat,4,.008)
			b.tag=Vector2(1.,0.)
			hull(b,[[.62,-.42,.17,.22],[.6,-.58,.135,.165],[.54,-.72,.09,.11],[.48,-.88,.055,.062],[.46,-.93,.05,.055]],pale,coat)
			b.box(Vector3(0,.46,-.935),Vector3(.085,.08,.02),Color("8a6d62"))
			eyes(b,.108,.63,-.65,.028)
			ear(b,.1,.72,-.52,Vector3(.05,.14,.0),.05,coat.darkened(.15))
			if male:
				for s in [-1.,1.]:b.rod(Vector3(s*.055,.45,-.84),Vector3(s*.085,.54,-.87),.014,Color("e8dfc6"),4,.004)
			legs(b,.125,-.32,.42,.5,.27,[.075,.042,.028],coat.darkened(.12),Color("1c1614"))
			return {"mesh":b.mesh(),"high":Vector3(.5,.27,.64),"along":Vector3(-.32,.42,-.42),"graze":.52}
		WOLF:
			var pale=Color("b3a48c")
			hull(b,[[.68,.52,.05,.06],[.67,.44,.115,.12],[.64,.16,.12,.135],[.62,-.14,.145,.18],[.65,-.34,.13,.175],[.7,-.46,.09,.12]],pale,coat)
			b.tag=Vector2(8.,0.)
			hull(b,[[.68,.5,.035,.04],[.55,.62,.06,.06],[.4,.7,.05,.05],[.3,.74,.015,.015]],pale,coat.darkened(.2),6)
			b.tag=Vector2(1.,0.)
			hull(b,[[.68,-.36,.115,.15],[.78,-.5,.088,.11],[.84,-.58,.075,.085]],pale,coat.darkened(.1),7)
			hull(b,[[.86,-.52,.07,.065],[.86,-.62,.085,.08],[.82,-.71,.05,.052],[.8,-.84,.032,.034],[.8,-.86,.02,.02]],pale,coat,7)
			b.box(Vector3(0,.815,-.865),Vector3(.034,.028,.02),Color("17120f"))
			eyes(b,.06,.885,-.675,.02)
			ear(b,.055,.92,-.58,Vector3(.012,.115,.0),.036,coat.darkened(.15))
			legs(b,.09,-.3,.38,.6,.33,[.05,.03,.02],coat.lerp(pale,.35),Color("3a322b"))
			return {"mesh":b.mesh(),"high":Vector3(.6,.33,.7),"along":Vector3(-.3,.38,-.38),"graze":1.05}
		BEAR:
			# High shoulders, a broad low head and hardly any tail.
			var pale=Color("6e523c")
			hull(b,[[.84,.86,.1,.12],[.84,.74,.27,.28],[.84,.4,.35,.36],[.86,.02,.36,.37],[.94,-.32,.34,.39],[.92,-.56,.27,.33],[.88,-.7,.19,.25]],pale,coat,9)
			b.tag=Vector2(8.,0.)
			b.rod(Vector3(0,.95,.84),Vector3(0,.84,.95),.055,coat.darkened(.1),5,.03)
			b.tag=Vector2(1.,0.)
			hull(b,[[.92,-.54,.24,.29],[.94,-.74,.2,.23],[.95,-.86,.165,.18]],pale,coat,8)
			hull(b,[[.98,-.8,.15,.155],[.97,-.94,.165,.16],[.93,-1.06,.115,.11],[.89,-1.2,.075,.075],[.88,-1.25,.06,.06]],Color("8a6b50"),coat.lightened(.04),8)
			b.box(Vector3(0,.915,-1.26),Vector3(.07,.05,.03),Color("15110f"))
			eyes(b,.105,1.03,-1.04,.028)
			for s in [-1.,1.]:b.rod(Vector3(s*.115,1.09,-.88),Vector3(s*.14,1.17,-.87),.05,coat.darkened(.12),6,.035)
			legs(b,.2,-.44,.56,.72,.36,[.135,.09,.075],coat.darkened(.1),Color("1a1412"))
			return {"mesh":b.mesh(),"high":Vector3(.72,.36,.92),"along":Vector3(-.44,.56,-.6),"graze":.75}
		SHEEP:
			# A thick fleece on thin dark legs; the ram's horns curl round.
			var face=Color("4a3b33")
			hull(b,[[.62,.5,.06,.08],[.63,.44,.19,.2],[.66,.3,.25,.25],[.64,.12,.265,.26],[.66,-.08,.265,.26],[.65,-.26,.24,.25],[.68,-.4,.17,.19],[.7,-.47,.08,.1]],coat.darkened(.15),coat,9)
			for i in 34:
				# Locks that break up the outline.
				var z=-.36+.78*fposmod(i*.7549,1.)
				var a=-.35+3.85*fposmod(i*.5698,1.)
				var c=Vector3(cos(a)*.24,.65+sin(a)*.235,z)
				b.box(c,Vector3.ONE*(.09+.04*fposmod(i*.27,1.)),coat*(.92+.14*fposmod(i*.71,1.)),Basis(Vector3(.3,1,.2).normalized(),i*1.3))
			b.tag=Vector2(8.,0.)
			b.rod(Vector3(0,.7,.48),Vector3(0,.42,.56),.055,coat.darkened(.08),5,.035)
			b.tag=Vector2(1.,0.)
			hull(b,[[.7,-.36,.15,.17],[.79,-.48,.11,.13],[.86,-.55,.085,.095]],coat.darkened(.15),coat,7)
			hull(b,[[.9,-.52,.07,.07],[.89,-.61,.075,.08],[.84,-.71,.052,.058],[.8,-.79,.036,.04],[.795,-.81,.02,.02]],face.lightened(.08),face,7)
			b.box(Vector3(0,.95,-.53),Vector3(.12,.07,.12),coat)
			eyes(b,.066,.905,-.64,.022)
			ear(b,.07,.91,-.55,Vector3(.13,-.02,.02),.03,face)
			if male:
				var horn=Color("b79f74")
				for s in [-1.,1.]:
					var last=Vector3(s*.05,.96,-.56)
					for i in 6:
						var a=i*.95
						var next=Vector3(s*(.09+.016*i),.92+.1*cos(a),-.5+.1*sin(a))
						b.rod(last,next,.034-.004*i,horn*(1.-.03*i),5,.031-.004*i)
						last=next
			legs(b,.12,-.26,.34,.46,.24,[.055,.03,.022],face,Color("1c1614"))
			return {"mesh":b.mesh(),"high":Vector3(.46,.24,.72),"along":Vector3(-.26,.34,-.38),"graze":1.2}
		HEN:
			var pale=Color("d9b98a")
			var red=Color("b8322a")
			if male:coat=Color("8a4322")
			var up=.045 if male else 0.
			hull(b,[[.29,.15,.03,.05],[.25,.1,.085,.08],[.225,0.,.112,.1],[.24,-.09,.09,.09],[.29,-.13,.05,.06]],pale if not male else Color("2d2a26"),coat,8)
			b.tag=Vector2(8.,0.)
			for i in (7 if male else 4):
				var a=(i-(3. if male else 1.5))*(.16 if male else .2)
				var root=Vector3(a*.12,.29,.12)
				var col=Color("23372f") if male else coat.darkened(.25)
				var mid=root+Vector3(a*.12,.16+up,.1)
				b.tri(root-Vector3(.025,0,0),root+Vector3(.025,0,0),mid,col*(1.+.12*(i%2)))
				b.tri(root+Vector3(.025,0,0),root-Vector3(.025,0,0),mid,col*.8)
				if male:
					b.tri(mid-Vector3(.022,.03,0),mid+Vector3(.022,.03,0),mid+Vector3(a*.1,-.07-.015*absf(i-3),.13),col*1.2)
					b.tri(mid+Vector3(.022,.03,0),mid-Vector3(.022,.03,0),mid+Vector3(a*.1,-.07-.015*absf(i-3),.13),col)
			b.tag=Vector2(1.,0.)
			var neck=Color("c98a3e") if male else coat.lightened(.08)
			hull(b,[[.27,-.1,.055,.065],[.34+up,-.14,.038,.042],[.4+up,-.155,.036,.036],[.4+up,-.2,.022,.022]],neck,neck,7)
			b.box(Vector3(0,.395+up,-.225),Vector3(.018,.018,.04),Color("d9a63a"))
			for i in 3:b.box(Vector3(0,.445+up+(.008 if i==1 else 0.),-.185+.028*i),Vector3(.014,.04+.02*float(male),.022),red)
			b.box(Vector3(0,.365+up,-.2),Vector3(.022,.035+.02*float(male),.014),red)
			eyes(b,.03,.41+up,-.175,.012)
			for s in 2:
				b.tag=Vector2(6.+s,0.)
				var d=-1. if s==0 else 1.
				b.quad(Vector3(d*.06,.29,-.09),Vector3(d*.2,.29,-.09),Vector3(d*.2,.28,.07),Vector3(d*.06,.29,.09),coat.darkened(.15))
				b.tri(Vector3(d*.2,.29,-.09),Vector3(d*.29,.28,.03),Vector3(d*.2,.28,.07),coat.darkened(.35))
			for k in 2:
				var x=-.05 if k==0 else .05
				b.tag=Vector2(2.+k,0.)
				b.rod(Vector3(x,.17,0),Vector3(x,.09,.01),.03,coat,5,.012)
				b.tag=Vector2(2.+k,1.)
				b.rod(Vector3(x,.09,.01),Vector3(x,.0,-.005),.01,Color("d9a63a"),4,.009)
				b.box(Vector3(x,.006,-.03),Vector3(.045,.01,.06),Color("d9a63a"))
			return {"mesh":b.mesh(),"high":Vector3(.17,.09,.29),"along":Vector3(0.,.1,-.1),"graze":1.5}
		_:
			var drake=kind==DUCK
			var pale=Color("c9b89c") if not drake else Color("b5a78f")
			var y=.17
			hull(b,[[y+.02,.2 if drake else .17,.02,.012],[y+.01,.1,.075,.06],[y,-.01,.092,.08],[y+.01,-.1,.06,.06],[y+.03,-.14,.035,.04]],pale,coat,7)
			b.tag=Vector2(1.,0.)
			var head=Color("2f5a42") if drake and male else (coat.lightened(.05) if drake else Color("a89a88"))
			hull(b,[[y+.02,-.11,.032,.04],[y+.1,-.15,.024,.028],[y+.15,-.17,.036,.036],[y+.145,-.21,.026,.026]],head,head,6)
			if drake:b.box(Vector3(0,y+.135,-.245),Vector3(.036,.014,.06),Color("c9a23a"))
			else:b.box(Vector3(0,y+.135,-.23),Vector3(.018,.018,.035),Color("b5402f"))
			eyes(b,.033,y+.16,-.19,.012)
			for s in 2:
				b.tag=Vector2(6.+s,0.)
				var d=-1. if s==0 else 1.
				var w=.36 if drake else .27
				b.quad(Vector3(d*.05,y+.05,-.1),Vector3(d*w*.6,y+.06,-.12),Vector3(d*w*.6,y+.06,.05),Vector3(d*.05,y+.05,.1),coat.darkened(.12))
				b.tri(Vector3(d*w*.6,y+.06,-.12),Vector3(d*w,y+.05,.02),Vector3(d*w*.6,y+.06,.05),coat.darkened(.35))
			for k in 2:
				var x=-.035 if k==0 else .035
				b.tag=Vector2(2.+k,0.)
				b.rod(Vector3(x,.12,0),Vector3(x,.06,0),.014,Color("c0603a"),4,.008)
				b.tag=Vector2(2.+k,1.)
				b.rod(Vector3(x,.06,0),Vector3(x,.0,-.01),.008,Color("c0603a"),4,.007)
				b.box(Vector3(x,.006,-.03),Vector3(.035,.01,.05),Color("c0603a"))
			return {"mesh":b.mesh(),"high":Vector3(.12,.06,y+.06),"along":Vector3(0.,.1,-.12),"graze":1.5}
	return {}

# One footprint of each kind, flat on the ground, in metres.
static func track(kind:int):
	var b=Batch.new()
	b.chill=-1.
	var ink=Color(.2,.16,.13)
	var y=.0
	var dot=func(x:float,z:float,w:float,l:float):
		var c=Vector3(x,y,z)
		b.quad(c+Vector3(-w,0,l*.4),c+Vector3(w,0,l*.4),c+Vector3(w*.7,0,-l),c+Vector3(-w*.7,0,-l),ink)
	match kind:
		DEER,BOAR,SHEEP:
			var w=.018 if kind!=BOAR else .024
			for s in [-1.,1.]:dot.call(s*(w+.006),0.,w,.05)
			if kind==BOAR:
				for s in [-1.,1.]:dot.call(s*.055,.05,.01,.014)
		RABBIT:
			for s in [-1.,1.]:dot.call(s*.035,-.05,.014,.045)
			dot.call(.0,.05,.011,.02)
			dot.call(.012,.12,.011,.02)
		BEAR:
			dot.call(0.,.05,.055,.07)
			for q in 5:dot.call(-.056+.028*q,-.055-.012*(2-absi(q-2)),.012,.02)
		WOLF:
			dot.call(0.,.02,.028,.022)
			for q in [[-.034,-.02],[-.013,-.045],[.013,-.045],[.034,-.02]]:dot.call(q[0],q[1],.011,.018)
		_:
			for a in [-.6,0.,.6]:
				var d=Vector3(sin(a),0,-cos(a))*(.05 if kind==PARTRIDGE else .06)
				var side=Vector3(cos(a),0,sin(a))*.006
				b.quad(Vector3(0,y,0)-side,Vector3(0,y,0)+side,d+side*.6,d-side*.6,ink)
			if kind==DUCK:b.tri(Vector3(0,y,0),Vector3(sin(.6)*.05,y,-cos(.6)*.05),Vector3(-sin(.6)*.05,y,-cos(.6)*.05),ink.lightened(.08))
	return b
