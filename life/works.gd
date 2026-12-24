extends Node3D
# Longer work with the hands: felling and cutting up trees, breaking boughs, making tools,
# drilling a fire, the torch, and building a lean-to. A job takes game hours and shows them
# in seconds: time runs faster while it goes on, and the body pays for all of it.
const L=preload("res://world/land.gd")
const Items=preload("res://life/items.gd")
const Batch=preload("res://world/batch.gd")
const Flora=preload("res://world/flora.gd")
const Shelter=preload("res://life/shelter.gd")
const Salvage=preload("res://life/salvage.gd")
const Fires=preload("res://life/fires.gd")
const Motion=preload("res://life/motion.gd")
const Skills=preload("res://life/skills.gd")
const Gadgets=preload("res://life/gadgets.gd")
const Windfall=preload("res://world/windfall.gd")
const Builds=preload("res://life/builds.gd")
# pose, gesture, watts, seconds of one stroke (0: none).
const JOBS:={"fell":["","chop",460.,1.05],"limb":["","hew",400.,1.15],"strip":["","work",240.,0.],"craft":["kneel","knap",150.,.8],
	"build":["","work",330.,0.],"mend":["","work",280.,0.],"daub":["","work",260.,0.],"raze":["","work",330.,0.],
	"grub":["","hew",430.,1.2],"dig":["kneel","",300.,0.],"quarry":["","hew",400.,1.3],
	"mechanic":["","work",240.,0.],"read":["sit","",95.,0.],"enjoy":["sit","",92.,0.],"learn":["","work",150.,0.],"toil":["","work",150.,0.],"gut":["kneel","work",150.,0.],
	"sow":["kneel","",210.,0.],"weed":["kneel","",220.,0.],"reap":["kneel","",260.,0.],"manure":["","work",270.,0.],"clear":["","work",250.,0.],
	"relay":["","work",300.,0.],"service":["kneel","work",240.,0.],"milk":["kneel","",180.,0.],"shear":["kneel","",240.,0.],"mow":["","work",300.,0.],
	"skin":["kneel","",240.,0.],"sew":["sit","work",100.,0.],"hone":["kneel","work",150.,0.],"unmake":["","hew",330.,1.2],"worms":["kneel","",260.,0.],"rack":["","work",250.,0.],
	"fixup":["kneel","work",150.,0.],"wreck":["","work",380.,0.],
	"camp":["","work",280.,0.],"roof":["","work",230.,0.],"bedding":["kneel","",200.,0.],"strike":["","work",240.,0.],"drill":["kneel","drill",430.,1.7]}
# Nobody does these with a trunk on the shoulder.
const TWO_HANDS:=["fixup","wreck","gut","read","learn","enjoy","relay","service","pull","milk","shear","mow","grab","noose","fodder","slay","sow","weed","reap","manure","clear","water","stew","bake","mechanic","skin","worms","rack","hang","unhang","unrack","trap","basket","empty","salt","boil_salt","broth","sew","hone","unmake","charge","uncharge","rake","splint","cast","fell","limb","strip","craft","camp","roof","bedding","strike","fire","relight","rest","sleep","force","search","rummage","break","couch","boil","tea","roast","dressing","wear","off","in","crawl","mend","daub","raze","grub","dig","quarry","climb","bunk"]
const DRILL_HOURS:=.3
# What gives light in the hand: [how bright, how far, how much rain and wind take from it].
const LIGHTS:={"torch":[1.75,8.,1.],"oil_lamp":[.95,5.6,3.],"candle":[.7,4.8,5.]}
const Recipes=preload("res://life/recipes.gd")
const RECIPES=Recipes.ALL
# Kinds of tool in words, and things that come in pinches or litres instead of pieces.
const TOOL:={"knife":"Bıçak","axe":"Balta","spade":"Kürek ya da çapa","hammer":"Çekiç","saw":"Testere","needle":"İğne","wrench":"Anahtar takımı","sickle":"Orak","solder":"Havya","pick":"Kazma","sledge":"Balyoz","driver":"Tornavida","pliers":"Pense","rake":"Tırmık","fork":"Yaba"}
const TREE:=["Çam","Yapraklı ağaç","Kuru ağaç"]
# Times boughs can be broken off one tree, and days until it has them again.
const STRIPS:=3
const REGROWN:=12.
const CHIPS:=48

var life
var game
# How far a trunk is cut: Vector3i(chunk, number) -> 0..1.
var cuts={}
# chunk -> {number: [times, day]}
var stripped={}
# chunk -> {boulder: loads of stones taken off it}
var chipped={}
var brand:Node3D
var stake:MeshInstance3D
var dish:MeshInstance3D
var flame:MeshInstance3D
var stuck:=Vector2.INF
var chips:MultiMesh
var flying=[]
var next:=0
var blow:=0
# So many more of the same after this one.
var again:=0

func setup(to):
	life=to
	game=to.game
	brand=Node3D.new()
	add_child(brand)
	flame=Fires.flame()
	flame.scale=Vector3.ONE*.36
	brand.add_child(flame)
	var b=Batch.new()
	b.rod(Vector3(0,-1.,0),Vector3(.02,-.06,0),.022,Color("6b4c33"),5,.018)
	b.rod(Vector3(.02,-.1,0),Vector3(.02,.08,0),.045,Color("3a2c22"),6,.036)
	stake=b.put(brand,game.scene.mat)
	# A lamp or a candle set down while both hands work.
	b=Batch.new()
	b.rod(Vector3(0,-.16,0),Vector3(0,-.1,0),.05,Color("a85f3c"),8,.08)
	b.rod(Vector3(0,-.1,0),Vector3(0,-.02,0),.08,Color("b86a44"),8,.03)
	dish=b.put(brand,game.scene.mat)
	brand.hide()
	b=Batch.new()
	b.box(Vector3.ZERO,Vector3(.09,.022,.045),Color.WHITE)
	chips=MultiMesh.new()
	chips.transform_format=MultiMesh.TRANSFORM_3D
	chips.use_colors=true
	chips.mesh=b.mesh()
	chips.instance_count=CHIPS
	chips.visible_instance_count=0
	var node=MultiMeshInstance3D.new()
	node.multimesh=chips
	node.material_override=game.scene.mat
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb=AABB(Vector3(-1e5,-1e3,-1e5),Vector3(2e5,2e3,2e5))
	add_child(node)
	for i in CHIPS:flying.append([Vector3.ZERO,Vector3.ZERO,0.,Color.WHITE])
	hide()

func warm(aim:Vector3):
	show()
	brand.show()
	brand.position=aim
	brand.scale=Vector3.ONE*.001
	chips.set_instance_transform(0,Transform3D(Basis().scaled(Vector3.ONE*.001),aim))
	chips.visible_instance_count=1

func cool():
	brand.scale=Vector3.ONE
	brand.hide()
	chips.visible_instance_count=0
	hide()

func clear():
	cuts={}
	stripped={}
	chipped={}
	brand.hide()
	chips.visible_instance_count=0
	for f in flying:f[2]=0.

# --- Trees ------------------------------------------------------------------------------

# The nearest standing tree within reach: [chunk, number, row], or empty.
func tree_at(p:Vector2,reach:=1.3)->Array:
	var best=[]
	for k in game.scene.chunks:
		if game.scene.distance_to(k,p)>2.:continue
		var entry=game.scene.chunks[k]
		for i in entry.trees.size():
			var t=entry.trees[i]
			if absf(t[0].x-p.x)>reach or absf(t[0].y-p.y)>reach or entry.down.has(i):continue
			var d=t[0].distance_to(p)
			if d<reach:
				reach=d
				best=[k,i,t]
	return best

# The nearest trunk on the ground within reach.
func trunk_at(p:Vector2,reach:=1.25)->Array:
	var best=[]
	for k in game.scene.chunks:
		if game.scene.distance_to(k,p)>14.:continue
		var entry=game.scene.chunks[k]
		for i in entry.down:
			var f=entry.down[i]
			if f.node==null or f.angle<f.target:continue
			var d=Windfall.gap(p,f.from,f.to)
			if d<reach:
				reach=d
				best=[k,i,entry.trees[i]]
	return best

# The nearest stump of a tree that was cut up.
func stump_at(p:Vector2,reach:=1.15)->Array:
	var best=[]
	for k in game.scene.chunks:
		if game.scene.distance_to(k,p)>2.:continue
		var entry=game.scene.chunks[k]
		for i in entry.down:
			if entry.down[i].node!=null or entry.down[i].stump==null:continue
			var d=entry.trees[i][0].distance_to(p)
			if d<reach:
				reach=d
				best=[k,i,entry.trees[i]]
	return best

# A boulder at hand that still has stones to give: [chunk, number, row].
func rock_at(p:Vector2)->Array:
	for k in game.scene.chunks:
		if game.scene.distance_to(k,p)>4.:continue
		var rocks=game.scene.chunks[k].rocks
		for i in rocks.size():
			if rocks[i][0].distance_to(p)<rocks[i][1]*.88+.95 and chipped.get(k,{}).get(i,0)<maxi(2,int(rocks[i][1]*5.)):return [k,i,rocks[i]]
	return []

# Wet ground at a spring or a shore, not frozen.
func clay_here(p:Vector2)->bool:
	if game.climate.air_at(game.felt_chill)<-1.5:return false
	var shore=L.dist(p)
	return (shore>.2 and shore<3.) or life.at_spring()

static func id(tree:Array)->Vector3i:
	return Vector3i(tree[0].x,tree[0].y,tree[1])

# Hours with a stone axe. Half an hour to an hour and a half for a trunk of 20 cm, by the
# experiments with stone-age tools; the harder the wood the longer.
static func fell_hours(row:Array)->float:
	var cm=row[3]*[2.5,3.1,2.2][row[5]]
	return clampf([.7,1.15,.55][row[5]]*pow(cm/20.,2.),.12,2.6)

static func limb_hours(row:Array)->float:
	return .12+.8*fell_hours(row)

static func words(hours:float)->String:
	var m=maxi(1,roundi(hours*60.))
	return "%d dk"%m if m<60 else ("%d sa"%(m/60) if m%60<8 else "%d sa %d dk"%[m/60,m%60])

func tool(kind:String)->Dictionary:
	var best={}
	for i in life.bag:
		var d=Items.DEF[i.id]
		var how=worth(d,kind)
		if how>0. and (best.is_empty() or how>worth(Items.DEF[best.id],kind)):best=i
	return best

# How well a thing serves as this kind of tool; some serve as several.
static func worth(d:Dictionary,kind:String)->float:
	if d.get("tool","")==kind:return d.get("power",1.)
	return d.get("also",{}).get(kind,0.)

func power(kind:String)->float:
	if tally==null:return look_power(kind)
	if not tally.has("#"+kind):tally["#"+kind]=look_power(kind)
	return tally["#"+kind]
func look_power(kind:String)->float:
	var t=tool(kind)
	return (2. if life.creative.open_handed() else 0.) if t.is_empty() else worth(Items.DEF[t.id],kind)

func wear_out(kind:String,uses:int):
	if life.creative.open_handed():return
	var t=tool(kind)
	if t.is_empty():return
	# A good hand spoils its edge less.
	if kind=="axe" and life.dice.randf()<.5*life.skills.share("wood"):uses=ceili(uses*.4)
	t.left-=uses
	if t.left>0:return
	life.remove(t)
	life.say("%s kırıldı"%Items.DEF[t.id].name,6.)
	game.fx.play_sound("snap",.6)

func leafy(row:Array)->bool:
	if life.blaze.burnt(row[0])>.3:return false
	return row[5]==Flora.PINE or (row[5]==Flora.BROAD and game.climate.bare<.5)

func strips_left(tree:Array)->int:
	var row=stripped.get(tree[0],{}).get(tree[1])
	return STRIPS if row==null or life.time-row[1]>REGROWN else STRIPS-row[0]

func tree_offers(p:Vector2)->Array:
	var out=[]
	var axe=life.tools.cutting()
	var chain=not life.tools.motor("chainsaw").is_empty()
	var dig=life.tools.gain("grub",null) if power("axe")+power("pick")>0. else 0.
	var root=stump_at(p)
	var lying=trunk_at(p)
	if not lying.is_empty() and axe>0.:
		out.append(life.offer("limb","DOĞRA",words(limb_hours(lying[2])/axe),lying))
	if not lying.is_empty() and chain:out.append(life.offer("limb","MOTORLA DOĞRA",words(limb_hours(lying[2])/life.tools.MOTORS.chainsaw.power),lying+["chainsaw"]))
	if not root.is_empty() and dig>0.:out.append(life.offer("grub","KÜTÜĞÜ SÖK",words((.35+.5*fell_hours(root[2]))/dig),root))
	var rock=rock_at(p)
	if not rock.is_empty() and (life.has("stone") or power("pick")+power("sledge")>0.):out.append(life.offer("quarry","TAŞ KIR","Kaya",rock))
	if clay_here(p):out.append(life.offer("dig","KİL KAZ","Islak toprak"))
	var tree=tree_at(p)
	if tree.is_empty():return out
	var row=tree[2]
	if axe>0.:
		var left=1.-cuts.get(id(tree),0.)
		out.append(life.offer("fell","KES","%s, %s"%[TREE[row[5]],words(fell_hours(row)*left/axe)],tree))
	if chain:out.append(life.offer("fell","MOTORLA KES",words(fell_hours(row)*(1.-cuts.get(id(tree),0.))/life.tools.MOTORS.chainsaw.power),tree+["chainsaw"]))
	if strips_left(tree)>0 and (leafy(row) or row[5]==Flora.DEAD):out.append(life.offer("strip","DAL KIR",TREE[row[5]],tree))
	return out

func shelter_offers(p:Vector2)->Array:
	var out=[]
	var k=life.shelters.nearest(p)
	if k<0:return out
	var s=life.shelters.list[k]
	var boughs=Items.count(life.bag,"bough")
	if boughs>0 and s.cover<.995:out.append(life.offer("roof","ÇATI ÖRT","%%%d kapalı"%roundi(s.cover*100.),k))
	if s.bed<.95 and (boughs>0 or life.has("grass")):out.append(life.offer("bedding","YATAK SER","Yaprak ve ot",k))
	out.append(life.offer("in","GİR","Barınak",["lean",k]))
	return out

# --- Making -----------------------------------------------------------------------------

func needs(what:String)->Array:
	var r=RECIPES[what]
	var out=[]
	var rank=Recipes.RANK.get(what,0)
	if life.skills.level(Recipes.skill(what))<rank:out.append(lock(Recipes.skill(what),rank))
	if Recipes.skill(what)=="electro":out.append_array(Gadgets.needs(life.skills,what,rank))
	for f in r.from:
		var n=stock(f[0])
		out.append([name_of(f[0]),n>=f[1],{"id":f[0],"have":n,"want":f[1]}])
	if r.has("turns"):out.append(["Süt" if "milk" in r.turns else "Şişede su",not source(r).is_empty(),{"id":r.turns[0]}])
	for f in r.get("need",[]):out.append([name_of(f),stock(f)>0,{"id":f,"have":stock(f),"want":1,"kept":true}])
	for k in r.get("tool",[]):out.append([TOOL[k],power(k)>0.,{"tool":k}])
	if r.has("fire"):out.append(["Yanan ateş",by_fire(),{"fire":true}])
	if r.has("bench"):out.append(["Çalışma masası",at_bench(),{"bench":true,"piece":"bench"}])
	if r.has("forge"):
		out.append(["Demirci ocağı",at_forge(),{"piece":"forge"}])
		out.append(["Kibrit, çakmak ya da ateş çubuğu",by_fire() or life.has_spark(),{"id":"fire_drill"}])
	if fine_work(r) and in_dark():out.append(["Işık: ince iş karanlıkta olmaz",false])
	return life.creative.eased(out)

# A row that says what must be learned first.
static func lock(skill:String,n:int)->Array:
	return ["%s %d. seviye"%[Skills.WHAT[skill][0],n],false,{"skill":skill,"rank":n}]

static func fine_work(r:Dictionary)->bool:
	return "needle" in r.get("tool",[]) or "solder" in r.get("tool",[]) or r.from.any(func(f):return f[0]=="thread")

# Too dark to see his own hands.
func in_dark()->bool:
	if tally==null:return look_dark()
	if not tally.has("#dark"):tally["#dark"]=look_dark()
	return tally["#dark"]
func look_dark()->bool:
	return game.lights.dark>.45 and not life.lamplit()

static func name_of(id:String)->String:
	if id=="water":return "Su, litre"
	if id=="salt":return "Tuz, tutam"
	var text=life_names(id)
	return L.upper(text.left(1))+text.substr(1)
static func life_names(id:String)->String:
	return Builds.NAMES[id] if Builds.NAMES.has(id) else Items.DEF[id].name

# While the whole list of recipes is put together, each count and each place is looked up once.
var tally=null

func by_fire()->bool:
	if tally==null:return look_fire()
	if not tally.has("#fire"):tally["#fire"]=look_fire()
	return tally["#fire"]
func look_fire()->bool:
	return not life.hidden() and (life.fires.nearest(life.here(),2.9 if life.in_lean() else 2.2,true)>=0 or forge_lit())

# At a bench of his own, or at a table in some house.
func at_bench()->bool:
	if tally==null:return look_bench()
	if not tally.has("#bench"):tally["#bench"]=look_bench()
	return tally["#bench"]
func look_bench()->bool:
	if life.hidden():return false
	if life.house.inside:return life.house.thing_at(life.here(),func(t):return t.k in ["table","desk","bench"])>=0
	return not life.builds.bench_near(life.here()).is_empty()

func at_forge()->bool:
	if tally==null:return look_forge()
	if not tally.has("#forge"):tally["#forge"]=look_forge()
	return tally["#forge"]
func look_forge()->bool:
	return not life.hidden() and not life.house.inside and not life.builds.piece_near("forge",life.here()).is_empty()

# Lit for the first piece, the smith's fire burns on for some hours.
const EMBERS:=2.5
func forge_lit()->bool:
	return at_forge() and life.builds.piece_near("forge",life.here()).get("hot",0.)>life.time

# Where he has what lies about at his elbow.
func at_place()->bool:
	return at_bench() or at_forge()

# At the bench whatever lies or is stored close by counts as well.
func stock(what:String)->int:
	if tally!=null:
		if not tally.has(what):
			if not tally.has("#all"):
				tally["#all"]=life.builds.around(life.here()) if at_place() else [life.bag]
				tally["#n"]=counts(tally["#all"])
			if Builds.EITHER.has(what):tally[what]=Builds.EITHER[what].reduce(func(n,id):return n+stock(id),0)
			elif what in ["water","salt"] or Items.DEF[what].has("empties"):tally[what]=held(tally["#all"],what)
			else:tally[what]=tally["#n"].get(what,0)
		return tally[what]
	var all=life.builds.around(life.here()) if at_place() else [life.bag]
	return held(all,what)

static func counts(all:Array)->Dictionary:
	var out={}
	for things in all:
		for i in things:out[i.id]=out.get(i.id,0)+i.n
	return out

static func held(all:Array,what:String)->int:
	var n=0.
	if Builds.EITHER.has(what):
		for id in Builds.EITHER[what]:n+=held(all,id)
		return int(n)
	for things in all:
		if what=="water":
			for i in things:
				if i.id in ["dirty_water","clean_water"]:n+=i.get("full",1.)
				elif i.id=="bucket":n+=i.get("water",0.)
		elif what=="salt":
			for i in things:
				if i.id=="salt":n+=i.left
		elif Items.DEF[what].has("empties"):
			for i in things:
				if i.id==what and i.get("full",1.)>.45:n+=i.n
		else:n+=Items.count(things,what)
	return int(n+.02)

func spend(what:String,n:int):
	if life.creative.open_handed():return
	use_up(life.builds.around(life.here()) if at_place() else [life.bag],what,n)
	life.empty_bottles()
	life.tidy_piles()

static func use_up(all:Array,what:String,n:int):
	if Builds.EITHER.has(what):
		for id in Builds.EITHER[what]:
			var part=mini(n,held(all,id))
			if part>0:use_up(all,id,part)
			n-=part
		return
	var rest=float(n)
	for things in all:
		if what=="water":
			# The bucket first, the clean bottle last.
			for id in ["bucket","dirty_water","clean_water"]:
				for i in things:
					if i.id!=id or rest<=0.:continue
					var key="water" if id=="bucket" else "full"
					var part=minf(rest,i.get(key,0.))
					i[key]=snappedf(i.get(key,0.)-part,.01)
					rest-=part
		elif what=="salt":
			for i in things.duplicate():
				if i.id!="salt" or rest<=0.:continue
				var part=mini(int(rest),i.left)
				i.left-=part
				rest-=part
				if i.left<=0:things.erase(i)
		elif Items.DEF[what].has("empties"):
			for i in things:
				if i.id==what and i.get("full",1.)>.45 and rest>=1.:
					i.full=0.
					rest-=1.
		else:
			var part=mini(int(rest),Items.count(things,what))
			if part>0:Items.take(things,what,part)
			rest-=part
		if rest<.01:return

# The full vessel a drink is made in.
func source(r:Dictionary)->Dictionary:
	for id in r.turns:
		for i in life.bag:
			if i.id==id and i.get("full",1.)>.45 and Items.rot(i,life.time)<2:return i
	return {}

# How many could be made of what there is.
func most(what:String)->int:
	if life.creative.open_handed():return 9
	var r=RECIPES[what]
	var n=9
	for f in r.from:n=mini(n,stock(f[0])/f[1])
	if r.has("turns"):n=mini(n,held([life.bag],r.turns[0])+(held([life.bag],r.turns[1]) if r.turns.size()>1 else 0))
	return n

# --- Jobs -------------------------------------------------------------------------------

func hours_of(what:String,arg)->float:
	match what:
		"fell":return fell_hours(arg[2])*(1.-cuts.get(id(arg),0.))/life.tools.gain(what,arg)
		"limb":return limb_hours(arg[2])/life.tools.gain(what,arg)
		"strip":return .1 if power("knife")+power("axe")>0. else .16
		"craft":return craft_hours(arg)
		"sew":return .15+.5*arg.get("hole",0.)
		"hone":return .25
		"gut":return Gadgets.HOURS[arg.id]/life.tools.gain(what,arg)
		"fixup":return .4
		"wreck":return life.tools.WRECK[arg[0]][0]
		"unmake":return Salvage.WHAT[life.house.things()[arg].k][1]/life.tools.gain(what,arg)
		"camp":return .8
		"roof":return .07*mini(Items.count(life.bag,"bough"),missing(arg))
		"bedding":return .15
		"strike":return .25
		"skin":return life.hunt.skin_hours(arg,power("knife"))
		"worms":return .25/sqrt(maxf(1.,power("spade")))
		"rack":return .6
		"drill":return DRILL_HOURS
		"grub":return (.35+.5*fell_hours(arg[2]))/life.tools.gain(what,arg)
		"mechanic":return life.cars.hours_of(arg)/life.tools.gain(what,arg)
		"read":return 1./life.body.grip()/life.person.reads()
		"enjoy":return life.mind.PASTIME[arg.id][0]*life.body.grip()
		"learn","toil":return 1.
		"dig":return .3/maxf(1.,power("spade"))
		"quarry":return .3/life.tools.gain(what,arg)
		"build","mend","daub","raze":return life.builds.hours_of(what,arg)/life.tools.gain(what,arg)
		"sow","weed","reap","manure","clear":return life.farm.HOURS[what]/life.tools.gain(what,arg)
		"relay":return 2.
		"service":return .6/life.tools.gain(what,arg)
		"milk","shear","mow":return life.stock.HOURS[what]/life.tools.gain(what,arg)
	return .1

# A better edge, a better hammer and a bench save time.
func craft_hours(what:String)->float:
	var r=RECIPES[what]
	var k=1.35 if at_place() and not r.has("bench") and not r.has("forge") else 1.
	for t in r.get("tool",[]):k*=1.+.28*clampf(power(t)-1.,0.,1.)
	# By feel it takes half as long again.
	if in_dark():k/=1.5
	return r.hours/k

func missing(k:int)->int:
	return ceili((1.-life.shelters.list[k].cover)*Shelter.ROOF-.01)

func start(what:String,arg,text:String):
	if what=="camp":
		arg=find_ground()
		if arg.is_empty():
			life.say("Burada yer yok, daha açık ve düz bir yer bul")
			return
	if what=="rack":
		arg=find_spot()
		if arg.is_empty():
			life.say("Sehpa için düz ve açık bir yer bul")
			return
	if what=="craft":
		var miss=needs(arg).filter(func(n):return not n[1])
		if not miss.is_empty():
			life.say("Gereken: %s"%miss[0][0])
			return
	if what=="mechanic" and arg.part=="right" and life.cars.lever(arg.car)=="":
		life.say("Doğrultmak için bir kaldıraç gerek: levye, tomruk, tahta ya da kriko")
		return
	if what=="mechanic" and life.cars.locked(arg)>0:
		life.say("Önce Motorculuk %d. seviye"%life.cars.locked(arg))
		return
	again=0
	var job=JOBS[what]
	var hours=hours_of(what,arg)/life.body.grip()*(life.skills.ease(Skills.skill_of(what,arg)) if Skills.JOB.has(what) else 1.)
	if not what in ["read","enjoy","learn"]:hours*=life.mind.slack()*life.person.k("work")
	var secs=2.4+9.5*sqrt(hours)
	if life.creative.quick():
		secs=.3
		hours=0.
	var m=game.walker.motion
	life.doing={"do":what,"arg":arg,"text":text,"secs":secs,"left":secs,"job":true,"pace":maxf(1.,hours*life.HOUR/secs),"watts":job[2],"beat":0.,"every":job[3]}
	if what=="craft" and not beats(arg):life.doing.every=0.
	if what=="craft" and RECIPES[arg].has("forge"):life.doing.sound="panel"
	var gesture=job[1]
	if what=="build":
		var sound=life.builds.KIND[life.builds.pieces[arg].kind].sound
		life.doing.sound=sound
		if life.builds.pieces[arg].kind=="bed":
			gesture="hew"
			life.doing.every=1.2
		if sound=="chop":
			gesture="hew"
			life.doing.every=1.15
	var how=life.tools.manner(what,arg)
	var stand=job[0]
	life.doing.worked=hours
	if not how.is_empty():
		life.doing.how=how
		life.doing.every=how.every
		# A heavy tool tires more.
		life.doing.watts+=22.*Items.DEF[how.id].kg if how.id!="" else 0.
		life.doing.erase("sound")
		gesture=how.move
		if how.move in ["dig","rake","mow","buzz","hew"]:stand=""
		life.tools.begin(how)
	if life.home.is_empty():
		m.stance="" if what in ["craft","sew","hone"] and at_place() else stand
		var to=target(what,arg)
		if to!=Vector2.INF:game.walker.face((to-game.walker.hero.p).normalized())
	m.act("work" if how.is_empty() and what=="craft" and not beats(arg) else ("hew" if what=="craft" and RECIPES[arg].has("forge") else gesture),99.)
	m.stroke=0.
	match what:
		"enjoy" when arg.id=="harmonica":
			game.fx.play_sound("harmonica",.5)
			life.sound(life.here(),26.)
		"strip","roof","bedding","camp":game.fx.play_sound("rustle",.35,.85)

# Work that goes blow by blow: stone on stone, hammer on iron.
static func beats(what:String)->bool:
	return RECIPES[what].has("knap") or RECIPES[what].has("forge")

func target(what:String,arg)->Vector2:
	match what:
		"fell","strip","grub","quarry":return arg[2][0]
		"build","mend","daub","raze":return life.builds.middle(arg)
		"sow","weed","reap","manure","clear":return life.builds.middle(arg[0])
		"limb":
			var f=game.scene.chunks[arg[0]].down[arg[1]]
			return Geometry2D.get_closest_point_to_segment(game.walker.hero.p,f.from,f.to)
		"roof","bedding":return life.shelters.list[arg].p
		"camp","rack","skin":return arg.p
		"craft":
			var table=life.builds.piece_near("forge" if RECIPES[arg].has("forge") else "bench",life.here()) if not life.house.inside else {}
			return Vector2.INF if table.is_empty() else life.builds.seat(table)
		"mechanic":return arg.car.p if arg.has("car") else Vector2.INF
		"unmake":return life.house.to_world(life.house.things()[arg].p)
	return Vector2.INF

# Every physics step while something is being done.
func step(dt:float):
	var d=life.doing
	d.left-=dt*life.haste/d.pace
	life.skills.job(d.do,dt*life.haste/life.HOUR,d.arg)
	life.tools.step(dt)
	if d.every>0.:
		var before=d.beat/d.every-Motion.HIT
		d.beat+=dt
		game.walker.motion.stroke=fposmod(d.beat/d.every,1.)
		if floorf(d.beat/d.every-Motion.HIT)!=floorf(before):strike(d)
	elif d.do in ["strip","camp","roof","bedding","strike","craft","build","mend","daub","raze","dig","mechanic","skin","worms","rack","read","till","sow","weed","reap","manure","trough","grind","shear","milk","mow","service","relay","sew","hone","unmake"]:
		var before=d.beat
		d.beat+=dt
		if floorf(d.beat/2.2)!=floorf(before/2.2):game.fx.play_sound(noise(d),.26,.9)
	if d.left<=0.:life.finish()

func noise(d:Dictionary)->String:
	if d.has("sound"):return d.sound
	if d.do in ["mend","raze"]:return "wood"
	if d.do=="unmake":return "wood" if int(d.beat/2.2)%3 else "snap"
	if d.do=="hone":return "rub"
	if d.do=="mechanic":return "knap" if int(d.beat/2.2)%3 else "panel"
	return "snap" if d.do in ["camp","rack"] and int(d.beat/2.2)%2==0 else "rustle"

# The blade or the stone lands.
func strike(d:Dictionary):
	blow+=1
	var walker=game.walker
	var ahead=walker.hero.aim
	if d.has("how"):
		life.tools.strike(d,blow)
		return
	match d.do:
		"quarry":
			game.fx.play_sound("knap",.5,.75+.04*(blow%4))
			for i in 4:throw(L.xyz(walker.hero.p+ahead*.55,.5),Vector3(-ahead.x,1.3,-ahead.y),Color("85847c"))
		"build" when life.builds.pieces.get(d.arg,{}).get("kind","")=="bed":
			game.fx.play_sound("rustle",.55,.6)
			for i in 4:throw(L.xyz(walker.hero.p+ahead*.7,.1),Vector3(-ahead.x,1.5,-ahead.y),Color("6b4c33"))
		"fell","limb","grub","build":
			game.fx.play_sound("chop%d"%(blow%2),.62,1.12 if d.do=="limb" else .98)
			var to=target(d.do,d.arg)
			var y=.85 if d.do=="fell" else .35
			var at=L.xyz(walker.hero.p.lerp(to,.72),y)
			for i in 4:throw(at,Vector3(-ahead.x,1.2,-ahead.y)*1.3,Color("c79a63") if i%3 else Color("5a4331"))
		"craft" when RECIPES[d.arg].has("forge"):
			# Iron on iron is heard far off.
			game.fx.play_sound("panel",.3,1.5+.12*(blow%3))
			if blow%8==0:life.sound(life.here(),42.)
			for i in 3:throw(L.xyz(walker.hero.p+ahead*.62,.8),Vector3(ahead.x,1.6,ahead.y),Color("ffb04a"))
		"craft":
			game.fx.play_sound("knap",.34,.9+.05*(blow%4))
			for i in 2:throw(L.xyz(walker.hero.p+ahead*.4,.45),Vector3(ahead.x,1.4,ahead.y),Color("5b646b"))
		"drill":game.fx.play_sound("rub",.4)

func throw(from:Vector3,way:Vector3,col:Color):
	flying[next]=[from,way+Vector3(randf_range(-1.1,1.1),randf_range(0.,1.6),randf_range(-1.1,1.1)),randf_range(.5,1.),col]
	next=(next+1)%CHIPS

# Put down before it was finished: a cut stays in the trunk.
func leave_off():
	var d=life.doing
	if d.left>0.:again=0
	if d.left>0. and life.tools.MOTORS.has(d.get("how",{}).get("id","")):life.tools.burn(d.how.id,d.get("worked",0.)*(1.-d.left/d.secs))
	if d.do=="fell" and d.left>0.:
		var before=cuts.get(id(d.arg),0.)
		cuts[id(d.arg)]=snappedf(before+(1.-before)*(1.-d.left/d.secs),.001)

# job: what life.doing held while it lasted.
func finish(what:String,arg,job:={}):
	life.tools.pay(what,job.get("worked",0.),job.get("how",{}))
	match what:
		"fixup":life.tools.fixup(arg)
		"wreck":life.tools.cut_up(arg)
		"fell":fell(arg)
		"limb":limb(arg)
		"strip":strip(arg)
		"craft":craft(arg)
		"camp":
			var p=life.here()
			if life.builds.stock("stick",p)<Shelter.STICKS or life.builds.stock("cord",p)<1:return
			life.builds.spend("stick",Shelter.STICKS,p)
			life.builds.spend("cord",1,p)
			life.shelters.add({"p":arg.p.snappedf(.01),"turn":snappedf(arg.turn,.001),"cover":0.,"bed":0.,"day":snappedf(life.time,.01)})
			settle_walker()
			life.say("İskelet hazır. Şimdi yapraklı dalla ört",7.)
		"roof":
			var s=life.shelters.list[arg]
			var n=mini(Items.count(life.bag,"bough"),missing(arg))
			Items.take(life.bag,"bough",n)
			s.cover=minf(1.,s.cover+float(n)/Shelter.ROOF)
			life.shelters.show_stage(arg)
			life.say("Çatı tamam" if s.cover>.995 else "Çatının %%%d'i kapalı"%roundi(s.cover*100.))
		"bedding":
			var s=life.shelters.list[arg]
			for i in Shelter.BED:
				if s.bed>.99 or not (Items.take(life.bag,"grass") or Items.take(life.bag,"bough")):break
				s.bed=minf(1.,s.bed+1./Shelter.BED)
			life.shelters.show_stage(arg)
		"strike":
			var k=life.shelters.nearest(life.here())
			if k<0:return
			var s=life.shelters.list[k]
			var back=[Items.make("stick",6)]
			if s.cover>.1:back.append(Items.make("bough",maxi(1,int(s.cover*Shelter.ROOF*.5))))
			var p=s.p
			life.shelters.remove(k)
			life.leave_at(p,back)
		"sew":sew(arg)
		"hone":hone(arg)
		"unmake":life.house.unmake(arg)
		"build","mend","daub","raze":life.builds.finish(what,arg)
		"sow","weed","reap","manure","clear":life.farm.finish(what,arg)
		"relay":life.story.repair()
		"service":life.power.service(arg)
		"milk","shear","mow":life.stock.finish(what,arg)
		"mechanic":life.cars.finish(arg)
		"enjoy":life.mind.enjoy(arg)
		"learn":
			if not arg.gone:life.folk.taught(arg)
		"toil":life.havens.toiled(arg)
		"read":
			var through=life.skills.leaf(arg.about,1.)
			life.say(Gadgets.done(arg.about) if through else "%%%d okundu"%roundi(100.*life.skills.read[arg.about]/Skills.pages_of(arg.about)),7.)
		"gut":gut(arg)
		"skin":life.hunt.cut_up(arg)
		"rack":
			if not Items.take(life.bag,"stick",6):return
			Items.take(life.bag,"cord",2)
			life.larder.add(arg.p,arg.turn)
			life.sense=0.
			life.say("Sehpa hazır. Et ya da balık as",6.)
		"worms":
			wear_out("spade",1)
			var n=life.dice.randi_range(2,4)+(1 if game.weather.wetness>.4 else 0)
			life.gain(Items.make("worm",n))
			life.say("%d solucan"%n)
		"grub":
			game.scene.windfall.grub(arg[0],arg[1])
			life.gain(Items.make("stick",2))
			if arg[2][5]==Flora.PINE and life.gain(Items.make("cira")):life.say("Kökten çıra çıktı")
			if job.get("how",{}).is_empty():wear_out("axe",maxi(3,roundi(fell_hours(arg[2])*8.)))
			game.walker.gathered=Vector2(1e9,1e9)
		"dig":
			var n=2 if power("spade")<=0. else 4
			wear_out("spade",2)
			for i in n:
				if not life.fits(Items.make("clay")):
					life.leave_at(life.here()+Vector2(.4,.2),[Items.make("clay",n-i)])
					break
				Items.put(life.bag,Items.make("clay"))
			game.fx.play_sound("rustle",.4,.6)
		"quarry":
			if not chipped.has(arg[0]):chipped[arg[0]]={}
			chipped[arg[0]][arg[1]]=chipped[arg[0]].get(arg[1],0)+1
			var steel=power("pick")+power("sledge")>0.
			var got=[Items.make("stone",5 if steel else 3)]
			if life.dice.randf()<(.34 if power("pick")>0. else .2):got.append(Items.make("flint"))
			for i in got:
				if not life.gain(i):life.leave_at(life.here()+Vector2(.4,.2),[i])
		"drill":
			if arg[0]=="fire":life.make_fire()
			else:life.light_fire(arg[1])
	life.unsaved=maxf(life.unsaved,life.SAVE_EVERY-3.)

func fell(tree:Array):
	var entry=game.scene.chunks.get(tree[0])
	if entry==null or entry.down.has(tree[1]):return
	var row=tree[2]
	var p=game.walker.hero.p
	var away=(row[0]-p).normalized()
	var way=away
	# Away from the axe, and past walls, fires and the lean-to if it can.
	for a in [0.,.35,-.35,.7,-.7,1.05,-1.05,1.4,-1.4]:
		var dir=away.rotated(a)
		var end=row[0]+dir*row[3]
		var free=game.scene.windfall.fits(row,dir,[])
		for q in game.walker.extra:
			if Windfall.gap(Vector2(q.x,q.y),row[0],end)<q.z+.5:free=false
		if free:
			way=dir
			break
	game.scene.windfall.today=life.time
	game.scene.windfall.bring_down(tree[0],tree[1],way,Windfall.CUT)
	cuts.erase(id(tree))
	if not life.tools.by_motor(tree):wear_out(life.tools.cutter(),maxi(4,roundi(fell_hours(row)*13.)))
	game.fx.play_sound("tree_fall",.75)
	life.say("Devriliyor!",2.)

# What a trunk gives: [thing, how many] in two heaps along it.
static func timber(row:Array)->Array:
	var h=row[3]
	var logs=clampi(roundi(h*(.36 if row[5]==Flora.PINE else .3)),1,4)
	var out=[[Items.make("log",logs)],[Items.make("stick",maxi(2,roundi(h*1.4)))]]
	if row[5]!=Flora.DEAD:out[1].append(Items.make("bough",maxi(3,roundi(h*1.5))))
	# Strips of the inner bark tie as well as twisted grass.
	if row[5]==Flora.BROAD:
		out[1].append(Items.make("cord",1 if h<6. else 2))
		out[1].append(Items.make("bark",maxi(3,roundi(h*.9))))
		if row[7]==Flora.WILLOW:out[1].append(Items.make("willow_bark",4))
	else:
		if row[5]==Flora.PINE:out[1].append(Items.make("resin",2 if h<7. else 3))
		out[1].append(Items.make("cira",1 if h<6. and row[5]==Flora.PINE else 2))
	return out

func limb(tree:Array):
	var entry=game.scene.chunks.get(tree[0])
	if entry==null or not entry.down.has(tree[1]) or entry.down[tree[1]].node==null:return
	var row=tree[2]
	var f=entry.down[tree[1]]
	var from=f.from
	var way=(f.to-f.from)
	var got=timber(row)
	if row[5]==Flora.BROAD and game.climate.bare>.5:got[1]=got[1].filter(func(i):return i.id!="bough")
	if life.blaze.burnt(row[0])>.3:
		# Black outside, sound inside.
		got[1]=[Items.make("stick",2),Items.make("coal",2)]
	game.scene.windfall.clear_trunk(tree[0],tree[1])
	life.leave_at(from+way*.38,got[0])
	life.leave_at(from+way*.74,got[1])
	if not life.tools.by_motor(tree):wear_out(life.tools.cutter(),maxi(3,roundi(limb_hours(row)*9.)))
	life.say("%d tomruk çıktı"%got[0][0].n)

func strip(tree:Array):
	var row=tree[2]
	if not stripped.has(tree[0]):stripped[tree[0]]={}
	var before=stripped[tree[0]].get(tree[1],[0,0.])
	stripped[tree[0]][tree[1]]=[STRIPS-strips_left(tree)+1,snappedf(life.time,.01)]
	var edge=power("knife")+power("axe")>0.
	game.fx.play_sound("snap",.4)
	if row[5]==Flora.DEAD:
		life.gain(Items.make("stick",2))
		if edge and before[0]==0:
			life.gain(Items.make("cira"))
			life.say("Reçineli odun: çıra")
	else:
		life.gain(Items.make("bough",4 if edge else 3))
		if edge and row[5]==Flora.BROAD:
			life.gain(Items.make("bark",3))
			if row[7]==Flora.WILLOW:life.gain(Items.make("willow_bark",3))
			life.say("Söğüt kabuğu da soydun: ağrıya iyi gelir" if row[7]==Flora.WILLOW else "Kabuğundan da soydun")
		if edge and row[5]==Flora.PINE and life.dice.randf()<.6:life.gain(Items.make("resin"))
		if row[5]==Flora.PINE and edge and before[0]==0 and life.dice.randf()<.35:
			life.gain(Items.make("cira"))
			life.say("Gövdeden çıra kopardın")

func craft(what:String):
	var r=RECIPES[what]
	for n in needs(what):
		if not n[1]:return
	# A bad blow splits the flint; a practised hand strikes better.
	if r.has("fails") and not life.creative.open_handed() and life.dice.randf()<r.fails[0]*(1.-.7*life.skills.share(Recipes.skill(what))):
		spend(r.from[0][0],1)
		life.say(r.fails[1])
		again=0
		return
	if r.has("forge"):
		if not by_fire() and life.strike()=="":return
		var hearth=life.builds.piece_near("forge",life.here())
		if not hearth.is_empty():hearth["hot"]=snappedf(life.time+EMBERS/24.,.001)
	for f in r.from:spend(f[0],f[1])
	for k in r.get("tool",[]):wear_out(k,3)
	var id=Recipes.gives(what)
	if r.has("turns") and not source(r).is_empty():
		var i=source(r)
		i.id=id
		i.born=snappedf(life.time,.01)
		life.say("%s hazır"%Items.DEF[id].name)
	else:
		var made=Items.make(id,r.get("n",1),r.get("extra",{}).duplicate())
		if made.has("left"):made.left=roundi(made.left*(1.+.6*life.skills.share("craft")))
		if Items.DEF[id].has("days") or Items.DEF[id].has("dries"):made.born=snappedf(life.time,.01)
		if not life.gain(made):life.leave_at(life.here(),[made])
		life.say("%s hazır"%Items.DEF[id].name if not Items.DEF[id].has("dries") else "%s kurumaya bırakıldı"%Items.DEF[id].name)
	life.skills.made_one(what)
	life.deeds.made(what)
	if r.has("knap") and life.body.worn.get("hands")==null and life.dice.randf()<.07:
		life.body.hurt("arm_l","scratch",.25)
		life.say("Yonga elini çizdi")
	if r.has("forge") and life.body.worn.get("hands")==null and life.dice.randf()<.05:
		life.body.hurt("arm_l","burn",.3)
		life.say("Kıvılcım elini yaktı, eldiven tak")
	# On with the next one, if more were asked for.
	if again>0 and most(what)>0:
		var left=again-1
		life.start("craft",what,r.text)
		again=left

# A dead device comes apart; the better the hand, the more small parts live through it.
func gut(item:Dictionary):
	if not item in life.bag or not Items.take(life.bag,item.id):return
	# With the right screwdriver less is torn out.
	var got=Gadgets.parts(item.id,life.skills.level("electro")+(1 if power("driver")>0. and life.skills.level("electro")>0 else 0),life.dice)
	for i in got:
		if not life.gain(i):life.leave_at(life.here()+Vector2(.35,.3),[i])
	life.say(", ".join(got.map(func(i):return Items.label(i).to_lower()))+("" if life.skills.level("electro")>0 else ". Küçük parçalar kırıldı: kitabını okuyan daha çok çıkarır"),6.)
	game.fx.play_sound("panel",.2,1.5)

# --- Mending ----------------------------------------------------------------------------

# What a garment is patched with: [thing, how many], by what it is made of.
static func patch_of(item:Dictionary)->Array:
	if item.id.begins_with("leather") or item.id in ["armguard","moccasins","fur_boots","boots"]:return ["leather",1]
	if item.id in ["hide_coat","fur","fur_vest","gloves"]:return ["pelt",1]
	if item.id in ["sweater","scarf","beanie"]:return ["wool",1]
	if item.id in ["reed_cape","straw_hat"]:return ["reed",3]
	return ["rag",2]

# "" when it can be sewn, otherwise what is lacking.
func cannot_sew(item:Dictionary)->String:
	if power("needle")<=0.:return "İğne"
	if in_dark():return "ışık"
	if stock("thread")<2:return "2 iplik"
	var p=patch_of(item)
	return "" if stock(p[0])>=p[1] else "%d %s"%[p[1],Items.DEF[p[0]].name.to_lower()]

func sew(item:Dictionary):
	if cannot_sew(item)!="":return
	var p=patch_of(item)
	spend(p[0],p[1])
	spend("thread",2)
	wear_out("needle",3)
	# Never quite as new.
	item.hole=snappedf(item.get("hole",0.)*(.3-.25*life.skills.share("craft")),.01)
	life.say("%s yamandı"%Items.DEF[item.id].name)

# As far as an edge can still be brought back: a little less every time.
static func edge_of(item:Dictionary)->int:
	return roundi(Items.DEF[item.id].uses*pow(.93,item.get("honed",0)))

func hone(item:Dictionary):
	if not life.has("whetstone") or not Items.DEF[item.id].has("steel"):return
	item.honed=item.get("honed",0)+1
	item.left=maxi(item.left,mini(edge_of(item),item.left+roundi(Items.DEF[item.id].uses*(.35+.25*life.skills.share("craft")))))
	Items.use(life.bag,"whetstone")
	life.say("%s yeniden keskin"%Items.DEF[item.id].name)

# --- A place for the lean-to ------------------------------------------------------------

# Its mouth towards a fire close by, otherwise towards the eye: {"p","turn"}, or empty.
func find_ground()->Dictionary:
	var p=game.walker.hero.p
	var fire=life.fires.nearest(p,4.5)
	var eye=Vector2(game.camera.global_transform.basis.z.x,game.camera.global_transform.basis.z.z).normalized()
	# Without a fire a little aslant, so that the roof shows from the side.
	if fire<0:eye=eye.rotated(.75)
	for k in 12:
		var a=(k+1)/2*(.52 if k%2 else -.52)
		var front:Vector2
		var at:Vector2
		if fire>=0:
			var f=life.fires.list[fire].p
			front=(f-p).normalized().rotated(a) if p.distance_to(f)>.1 else eye.rotated(a)
			at=f-front*2.05
		else:
			front=eye.rotated(a)
			at=p-front*1.75
		var turn=PI*.5-front.angle()
		if Shelter.clear_ground(at,turn,game.walker):return {"p":at,"turn":turn}
	return {}

# Flat, open ground for the drying rack: {"p","turn"}, or empty.
func find_spot()->Dictionary:
	var p=game.walker.hero.p
	for k in 16:
		var way=game.walker.hero.aim.rotated((k+1)/2*(.4 if k%2 else -.4))
		var at=p+way*1.35
		var turn=way.orthogonal().angle()
		var clear=true
		for x in [-1.,-.5,0.,.5,1.]:
			var q=at+Vector2.from_angle(turn)*x
			if L.dist(q)<1. or game.walker.inside(q,.3) or absf(L.y(q)-L.y(p))>.4 or absf(L.road_at(q)[0])<5.:clear=false
		if clear and builds_clear(at):return {"p":at,"turn":turn}
	return {}

func builds_clear(p:Vector2)->bool:
	for f in life.fires.list:
		if f.p.distance_to(p)<1.1:return false
	return true

func settle_walker():
	life.game.walker.extra.append_array(life.shelters.discs())
	life.game.walker.extra.append_array(life.builds.discs(life.here()))
	var walker=game.walker
	if walker.inside(walker.hero.p,.3):
		walker.hero.p=walker.safe(walker.hero.p)
		walker.pose()

# --- The torch --------------------------------------------------------------------------

func torch(light:bool,id=null):
	if not light:
		if life.flare>.08:Items.put(life.bag,{"id":life.wick,"n":1,"fuel":snappedf(life.flare,.01)})
		life.flare=0.
		return
	# Without being told: the torch outside, the small lights under a roof.
	if id==null:
		var order=["torch","oil_lamp","candle"]
		if life.dry>.5:order.reverse()
		for one in order:
			if life.has(one):id=one
			if id!=null:break
		if id==null:return
	var item=life.find(id)
	if item.is_empty() or life.flare>0.:return
	if life.fires.nearest(life.here(),2.9,true)<0:
		if not life.spark() in ["lighter","matches"]:
			life.say("Yanan ateş, kibrit ya da çakmak gerek")
			return
		if life.dice.randf()>life.chance(life.strike(),"cira"):
			life.say("Tutuşmadı, yeniden dene")
			return
	life.remove(item)
	life.flare=item.get("fuel",1.)
	life.wick=id
	game.fx.play_sound("match",.3,.8)

func burn(hours:float):
	if life.flare<=0.:return
	var w=game.weather
	life.flare-=hours*(1.+(1.6*w.rain*(1.-.5*life.canopy)+.5*minf(1.,w.gust))*(1.-life.dry)*LIGHTS[life.wick][2])
	if life.flare>0. and not (game.climate.severe>.45 and not life.hidden() and life.dry<.5) and not (life.wick!="torch" and life.dry<.5 and w.gust>.55):return
	# Blown out, a lamp can be lit again; a torch is spent.
	if life.flare>.08 and life.wick!="torch":Items.put(life.bag,{"id":life.wick,"n":1,"fuel":snappedf(life.flare,.01)})
	elif life.wick=="oil_lamp":Items.put(life.bag,Items.make("clay_lamp"))
	life.flare=0.
	life.say({"torch":"Meşalen söndü","candle":"Mum söndü","oil_lamp":"Kandil söndü"}[life.wick],6.)

# What the figure holds: a tool at work, a trunk, the torch.
func in_hand()->String:
	if life.hidden() or life.body.asleep or life.over!="":return ""
	if life.doing.has("how"):return life.doing.how.id
	match life.doing.get("do",""):
		"fell","limb","grub":return tool("axe").get("id","")
		"quarry":return "stone"
		"mow","reap":return tool("sickle").get("id","")
		"dig","worms":return tool("spade").get("id","")
		"skin":return tool("knife").get("id","")
		"build":return tool("axe").get("id","") if life.doing.get("sound","")=="chop" else ""
		"strip","strike":return tool("knife").get("id","")
		"craft":
			var r=RECIPES[life.doing.arg]
			if r.has("knap"):return "stone"
			for k in r.get("tool",[]):
				var t=tool(k).get("id","")
				if k in ["hammer","knife","axe"]:return t
			return ""
		"unmake":return Salvage.held(life)
	var logs=Items.count(life.bag,"log")
	if logs>0:return "log" if logs==1 else "logs"
	for id in ["battery","tyre"]:
		if life.has(id):return id
	if life.angling.stage!="":return "rod"
	if life.flare>0. and life.doing.is_empty():return life.wick
	return life.hunt.look() if life.doing.is_empty() else ""

# --- Drawing ----------------------------------------------------------------------------

func draw(dt:float):
	draw_torch()
	var n=0
	for f in flying:
		if f[2]<=0.:continue
		f[2]-=dt
		f[1].y-=9.*dt
		f[0]+=f[1]*dt
		var floor_y=L.y(Vector2(f[0].x,f[0].z))+.02
		if f[0].y<floor_y:
			f[0].y=floor_y
			f[1]=Vector3.ZERO
		chips.set_instance_transform(n,Transform3D(Basis(Vector3(.4,1.,.2).normalized(),f[2]*9.*signf(f[1].x)).scaled(Vector3.ONE*minf(1.,f[2]*5.)),f[0]))
		chips.set_instance_color(n,f[3])
		n+=1
	chips.visible_instance_count=n

func draw_torch():
	brand.visible=life.flare>0. and not life.hidden()
	if not brand.visible:
		stuck=Vector2.INF
		return
	brand.scale=Vector3.ONE
	var walker=game.walker
	var held=LIGHTS.has(walker.figure.held)
	var small=life.wick!="torch"
	stake.visible=not held and not small
	dish.visible=not held and small
	flame.scale=Vector3.ONE*(.36 if not small else .15)
	if held:
		var f=walker.figure
		brand.position=walker.hero.body.transform*f.grasp(Vector3(0,0,-.53 if not small else -.17))
		stuck=Vector2.INF
	else:
		# Both hands busy: it stands in the ground beside.
		if stuck==Vector2.INF or stuck.distance_to(walker.hero.p)>2.:stuck=walker.hero.p+walker.hero.aim.orthogonal()*.75-walker.hero.aim*.2
		brand.position=L.xyz(stuck,.95 if not small else .16)
	life.torch_tip=brand.position
	life.fires.show_flame(flame,.95*minf(1.,.4+life.flare*3.),.35,Vector3.ONE*(1.-game.lights.dark),game)

# --- Heaps on the ground ----------------------------------------------------------------

# Changes when the heap has to be drawn anew.
func heap_look(things:Array)->String:
	var rest=things.any(func(i):return not i.id in ["log","stick","bough","tyre","battery"])
	return "%d %d %d %d %d %s"%[mini(3,Items.count(things,"tyre")),mini(2,Items.count(things,"battery")),mini(6,Items.count(things,"log")),mini(3,ceili(Items.count(things,"stick")/3.)),mini(3,ceili(Items.count(things,"bough")/4.)),rest]

func heap(b,things:Array):
	var dice=RandomNumberGenerator.new()
	dice.seed=7
	var logs=mini(6,Items.count(things,"log"))
	var turn=.5
	b.tag=Vector2(0.,.3)
	for i in logs:
		var row=0 if i<3 else (1 if i<5 else 2)
		var x=(i-1.)*.27 if row==0 else ((i-3.5)*.27 if row==1 else 0.)
		var side=Vector3(cos(turn),0,sin(turn))
		var along=Vector3(-sin(turn),0,cos(turn))
		var c=side*x+Vector3.UP*(.11+.225*row)
		b.rod(c-along*.95,c+along*.95,.125,Color("4d3322")*dice.randf_range(.9,1.15),7,.11)
		for e in [-1.,1.]:b.rod(c+along*e*.945,c+along*e*.96,.1,Color("c79a63"),7,.1)
	var off=Vector3(.75,0,.2) if logs>0 else Vector3.ZERO
	for i in 4*mini(3,ceili(Items.count(things,"stick")/3.)):
		var c=off+Vector3(dice.randf_range(-.16,.16),.03+.03*(i/3),dice.randf_range(-.1,.1))
		var way=Vector3(cos(.3+dice.randf_range(-.3,.3)),0,sin(.3+dice.randf_range(-.3,.3)))*.55
		b.rod(c-way,c+way,.025,Color("6b4c33")*dice.randf_range(.85,1.15),5,.016)
	for i in 6*mini(3,ceili(Items.count(things,"bough")/4.)):
		var a=dice.randf_range(-.5,.5)
		var way=Vector3(cos(a),0.,sin(a))
		Shelter.bough(b,dice,off+Vector3(-.3,.1+.03*i,.35)+Vector3(dice.randf_range(-.12,.12),0,dice.randf_range(-.18,.18))-way*.1,way,way.cross(Vector3.UP),Vector3.UP,.7)
	b.tag=Vector2(5.,.2)
	for i in mini(3,Items.count(things,"tyre")):
		var c=Vector3(.1,.1+.19*i,-.75)
		b.rod(c+Vector3(0,-.09,0),c+Vector3(0,.09,0),.36,Color("201d21"),14,.36)
		b.rod(c+Vector3(0,.085,0),c+Vector3(0,.1,0),.2,Color("8d8a84"),10,.2)
	for i in mini(2,Items.count(things,"battery")):
		var c=Vector3(-.45+.36*i,.11,-.55)
		b.box(c,Vector3(.27,.2,.19),Color("26323c"))
		b.box(c+Vector3(0,.11,0),Vector3(.27,.03,.19),Color("c9563f"))
		for s in [-.08,.08]:b.box(c+Vector3(s,.14,.04),Vector3(.03,.04,.03),Color("a9b2b6"))
	if not things.any(func(i):return not i.id in ["log","stick","bough","tyre","battery"]):return
	off=Vector3(-.75,0,.1) if logs+Items.count(things,"stick")+Items.count(things,"bough")>0 else Vector3.ZERO
	b.tag=Vector2(5.,.2)
	b.rod(off+Vector3(0,-.03,0),off+Vector3(0,.24,0),.3,Color("7a6242"),8,.17)
	b.rod(off+Vector3(0,.22,0),off+Vector3(.02,.33,0),.07,Color("5d4a31"),6,.11)
	b.box(off+Vector3(.33,.07,.12),Vector3(.24,.14,.18),Color("5a6350"),Basis(Vector3.UP,.5))
