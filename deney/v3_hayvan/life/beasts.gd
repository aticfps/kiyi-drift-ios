extends RefCounted
# The animals: what each kind is like, where and when it lives, and its low-poly body.
# life/wild.gd keeps herds of them, life/hunt.gd takes them.
const Batch=preload("res://world/batch.gd")
const Pelts=preload("res://life/pelts.gd")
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
const FOX:=9
# Dogs and cats whose people are gone: about the villages and in the empty towns.
const DOG:=10
const CAT:=11
const GOAT:=12
const COW:=13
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
	{"name":"Ayı","track":"Geniş pençe izi","herd":[1,1],"walk":1.1,"run":7.6,"see":30.,"hear":1.1,"nose":1.5,"active":[[4.,10.],[17.,24.],[0.,1.5]],"hp":2.7,"body":Vector2(.85,.38),"high":.82,"kg":170.,"meat":38,"bone":6,"hide":4,"fat":14,"feather":0,"hours":3.2,"print":.3,"col":"4d3526"},
	{"name":"Tilki","track":"Küçük pençe izi","herd":[1,2],"walk":.95,"run":8.,"see":34.,"hear":1.4,"nose":1.,"active":[[17.,24.],[0.,8.5]],"hp":.3,"body":Vector2(.32,.1),"high":.38,"kg":6.5,"meat":1,"bone":1,"hide":1,"fat":0,"feather":0,"hours":.5,"print":.13,"col":"c8662a"},
	{"name":"Başıboş köpek","track":"Pençeli iz","herd":[1,4],"walk":1.15,"run":7.8,"see":17.,"hear":.6,"nose":.4,"active":[[5.,23.]],"hp":.7,"body":Vector2(.5,.16),"high":.6,"kg":34.,"meat":7,"bone":3,"hide":1,"fat":0,"feather":0,"hours":1.,"print":.17,"col":"dcbf8e"},
	{"name":"Kedi","track":"Yuvarlak küçük iz","herd":[1,2],"walk":.8,"run":7.,"see":9.,"hear":.8,"nose":0.,"active":[[5.,11.],[16.,24.]],"hp":.16,"body":Vector2(.2,.07),"high":.24,"kg":4.,"meat":1,"bone":1,"hide":0,"fat":0,"feather":0,"hours":.25,"print":.09,"col":"d9c6a8"},
	{"name":"Keçi","track":"Sivri çatal iz","herd":[2,6],"walk":1.,"run":6.2,"see":11.,"hear":.5,"nose":0.,"active":[[5.,21.]],"hp":.7,"body":Vector2(.46,.19),"high":.68,"kg":45.,"meat":13,"bone":3,"hide":2,"fat":1,"feather":0,"hours":1.2,"print":.16,"col":"d8c2a2"},
	{"name":"İnek","track":"Geniş çatal iz","herd":[1,3],"walk":.9,"run":5.4,"see":8.,"hear":.3,"nose":0.,"active":[[5.,12.],[14.,21.]],"hp":2.4,"body":Vector2(.95,.34),"high":1.02,"kg":420.,"meat":60,"bone":9,"hide":6,"fat":10,"feather":0,"hours":4.5,"print":.27,"col":"f3ebdc"}]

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
	{"trot":2.7,"burn":8.,"push":4.,"grip":6.5,"stride":[1.25,1.9,3.]},
	{"trot":2.6,"burn":9.,"push":7.5,"grip":10.,"stride":[.66,1.15,2.1]},
	{"trot":2.7,"burn":10.,"push":6.,"grip":8.,"stride":[1.05,1.75,2.9]},
	{"trot":2.,"burn":4.,"push":9.,"grip":13.,"stride":[.44,.72,1.4]},
	{"trot":2.4,"burn":7.,"push":5.5,"grip":7.,"stride":[1.,1.6,2.5]},
	{"trot":2.6,"burn":5.,"push":3.,"grip":4.5,"stride":[1.5,2.3,3.4]}]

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
	return kind in [SHEEP,HEN,GOAT,COW]

static func flies(kind:int)->bool:
	return kind==PARTRIDGE or kind==DUCK

static func awake(kind:int,hour:float)->bool:
	return WHAT[kind].active.any(func(a):return hour>=a[0] and hour<a[1])

# How likely each kind is at a place: [forest, dry, mountain, swamp, metres to open water].
static func odds(forest:float,dry:float,mountain:float,swamp:float,shore:float)->Array:
	var open=1.-forest
	return [.15*forest*(1.-.6*swamp),.08+.15*open,.08*forest+.09*swamp,.022*forest+.035*mountain,.03+.13*open*(1.-swamp),.4*(1.-smoothstep(18.,70.,shore))+.2*swamp]

# --- Bodies -----------------------------------------------------------------------------

const FORMS:=["deer","rabbit","boar","wolf","partridge","duck","sheep","hen","bear","fox","dog","cat","goat","cow"]
# The mesh and what the shader needs to know: {"mesh","high","along","graze"}.
static func body(kind:int,male:=false)->Dictionary:
	return Pelts.body(FORMS[kind],male)

# What its coat is multiplied by. It follows from the tone it was born with, so that nothing
# more has to be kept: a black sheep stays black.
const COATS:={
	DEER:[[1.,Color(1,1,1)],[.25,Color(.86,.8,.76)]],
	RABBIT:[[1.,Color(1,1,1)],[.2,Color(.72,.7,.7)]],
	WOLF:[[1.,Color(1,1,1)],[.25,Color(.66,.62,.6)],[.2,Color(1.1,1.03,.92)]],
	BEAR:[[1.,Color(1,1,1)],[.35,Color(.66,.6,.58)]],
	SHEEP:[[1.,Color(1,1,1)],[.14,Color(.36,.31,.3)],[.12,Color(.84,.68,.5)]],
	HEN:[[1.,Color(.84,.62,.46)],[.6,Color(1.1,1.1,1.12)],[.45,Color(.32,.3,.34)]],
	DOG:[[1.,Color(1,1,1)],[.6,Color(.62,.45,.32)],[.5,Color(.44,.41,.42)],[.3,Color(1.1,1.12,1.16)]],
	CAT:[[1.,Color(.92,.92,.95)],[.7,Color(1.05,.66,.36)],[.5,Color(.42,.4,.43)],[.4,Color(1.1,1.12,1.16)],[.4,Color(.66,.64,.68)]],
	GOAT:[[1.,Color(1.02,1.02,1.03)],[.6,Color(.78,.6,.46)],[.5,Color(.52,.47,.46)],[.3,Color(.6,.56,.54)]],
	COW:[[1.,Color(1,1,1)],[.8,Color(.72,.47,.3)],[.4,Color(.46,.42,.41)],[.4,Color(1.,.85,.62)]]}
static func tint(kind:int,tone:float)->Color:
	var all=COATS.get(kind)
	if all==null:return Color.WHITE
	var sum=0.
	for c in all:sum+=c[0]
	var roll=fposmod(tone*7919.37,1.)*sum
	for c in all:
		roll-=c[0]
		if roll<=0.:return c[1]
	return all[0][1]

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
		DEER,BOAR,SHEEP,GOAT,COW:
			var w={BOAR:.024,COW:.034}.get(kind,.018)
			for s in [-1.,1.]:dot.call(s*(w+.006),0.,w,.05 if kind!=COW else .075)
			if kind==BOAR:
				for s in [-1.,1.]:dot.call(s*.055,.05,.01,.014)
		RABBIT:
			for s in [-1.,1.]:dot.call(s*.035,-.05,.014,.045)
			dot.call(.0,.05,.011,.02)
			dot.call(.012,.12,.011,.02)
		BEAR:
			dot.call(0.,.05,.055,.07)
			for q in 5:dot.call(-.056+.028*q,-.055-.012*(2-absi(q-2)),.012,.02)
		WOLF,DOG,FOX,CAT:
			var k={WOLF:1.,DOG:.95,FOX:.62,CAT:.45}[kind]
			dot.call(0.,.02*k,.028*k,.022*k)
			for q in [[-.034,-.02],[-.013,-.045],[.013,-.045],[.034,-.02]]:dot.call(q[0]*k,q[1]*k,.011*k,.018*k)
		_:
			for a in [-.6,0.,.6]:
				var d=Vector3(sin(a),0,-cos(a))*(.05 if kind==PARTRIDGE else .06)
				var side=Vector3(cos(a),0,sin(a))*.006
				b.quad(Vector3(0,y,0)-side,Vector3(0,y,0)+side,d+side*.6,d-side*.6,ink)
			if kind==DUCK:b.tri(Vector3(0,y,0),Vector3(sin(.6)*.05,y,-cos(.6)*.05),Vector3(-sin(.6)*.05,y,-cos(.6)*.05),ink.lightened(.08))
	return b
