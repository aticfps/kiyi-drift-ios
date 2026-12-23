extends RefCounted
# Which tool a job is done with, how it is swung and what is heard of it; what each of them
# saves; machines that need current or petrol; and mending a tool that is nearly worn out.
const Items=preload("res://life/items.gd")
const Builds=preload("res://life/builds.gd")
# Machines: what they run on, how many hours of work one filling lasts, metres they are heard.
const MOTORS:={"chainsaw":{"on":"petrol","hours":1.6,"loud":130.,"power":13.,"sound":["tool_chainsaw"],"every":2.1},
	"power_drill":{"on":"charge","hours":3.2,"loud":26.,"power":1.4,"sound":["tool_drill"],"every":2.3},
	"grinder":{"on":"charge","hours":1.1,"loud":75.,"power":2.2,"sound":["tool_grinder"],"every":2.}}
# Litres a chainsaw holds.
const TANK:=.5
# Tools on a handle that can be tied and wedged again, and the ones with screws.
const HANDLED:=["axe","spade","hammer","saw","sickle","pick","sledge","rake","fork"]
# What an empty tool of these kinds may be mended with: [thing, how many].
const HANDLE:=[["stick",1],["lace",1]]
const PARTS:=[["scrap",1],["wire",1]]
const FIXED:=.4
# Wrecks and other iron outdoors that a grinder cuts up: hours and what is left of them.
const WRECK:={"car":[.7,[["scrap",7],["tin",2],["wire",2],["hose",1]]],"army_truck":[1.1,[["scrap",11],["wire",3],["hose",1]]],"container":[1.,[["scrap",8],["tin",6]]],
	"wagon":[1.2,[["scrap",10],["tin",3],["plank",3]]],"tank_car":[1.2,[["scrap",12]]],"plane":[1.3,[["scrap",10],["wire",6]]],"copter":[1.1,[["scrap",8],["wire",5],["chip",2]]],"long_coach":[1.2,[["scrap",10],["wire",3],["cloth",4]]],"tram":[1.2,[["scrap",10],["wire",4]]]}
# Furniture made of sheet and motors, for the grinder and the screwdriver; the rest is wood.
const IRON:=["rack","cabinet","locker","stove","fridge","washer","cooler","machine","barber","cot","bunk","console","maptable","genset","cistern","gunrack","suits"]
const WIRED:=["tv","stove","fridge","washer","cooler","machine","console","genset"]

# How a job looks: gesture, seconds of one stroke, sounds in turn, their gain, metres it is
# heard, colour of what flies off, and where that comes from.
const WAYS:={
	"saw":{"move":"saw","every":.68,"sound":["tool_saw0","tool_saw1"],"gain":.42,"loud":14.,"dust":"d9b57c","at":[.5,.85]},
	"pick":{"move":"hew","every":1.35,"sound":["tool_pick0","tool_pick1"],"gain":.6,"loud":34.,"dust":"85847c","at":[.6,.45]},
	"sledge":{"move":"hew","every":1.6,"sound":["tool_sledge0","tool_sledge1"],"gain":.75,"loud":48.,"dust":"9a968c","at":[.7,.7]},
	"dig":{"move":"dig","every":1.9,"sound":["tool_spade0","tool_spade1"],"after":"tool_soil","gain":.6,"loud":10.,"dust":"6b4c33","at":[.7,.15]},
	"fork":{"move":"dig","every":1.7,"sound":["tool_soil"],"gain":.45,"loud":8.,"dust":"8a7440","at":[.7,.3]},
	"nail":{"move":"tap","every":.62,"sound":["tool_nail0","tool_nail1"],"gain":.45,"loud":30.,"at":[.5,1.]},
	"turn":{"move":"turn","every":1.1,"sound":["tool_ratchet"],"gain":.4,"loud":8.,"at":[.5,1.]},
	"screw":{"move":"turn","every":1.5,"sound":["tool_screw","tool_snip"],"gain":.3,"loud":5.,"at":[.5,1.]},
	"scythe":{"move":"mow","every":1.5,"sound":["tool_scythe0","tool_scythe1"],"gain":.5,"loud":9.,"dust":"8f9a4a","at":[1.,.2]},
	"rake":{"move":"rake","every":1.45,"sound":["tool_rake0","tool_rake1"],"gain":.4,"loud":8.,"dust":"7a6a3c","at":[1.,.1]},
	"chainsaw":{"move":"buzz","every":2.1,"sound":["tool_chainsaw"],"gain":.7,"loud":130.,"dust":"d9b57c","at":[.75,.6],"spray":true},
	"power_drill":{"move":"buzz","every":2.3,"sound":["tool_drill"],"gain":.42,"loud":26.,"dust":"d9b57c","at":[.55,1.]},
	"grinder":{"move":"buzz","every":2.,"sound":["tool_grinder"],"gain":.55,"loud":75.,"dust":"ffb04a","at":[.6,.8],"spray":true}}

var life
var game

func setup(to):
	life=to
	game=to.game

# --- What there is in the bag -----------------------------------------------------------

# How well this can be done, with what is best in the bag.
func power(kind:String)->float:return life.works.power(kind)

# The machine of this name that still runs, or {}.
func motor(id:String)->Dictionary:
	for i in life.bag:
		if i.id==id and i.get("left",1)>0 and (i.get(MOTORS[id].on,0.)>.004 or life.creative.open_handed()):return i
	return {}

# Trunks: an axe is quicker, but a saw does it too.
func cutting()->float:
	return maxf(power("axe"),power("saw")*.62)
func cutter()->String:
	return "axe" if power("axe")>=power("saw")*.62 else "saw"

# --- How long it takes ------------------------------------------------------------------

# What tools save on a job: hours are divided by this.
func gain(what:String,arg)->float:
	match what:
		"fell","limb":
			if by_motor(arg):return MOTORS.chainsaw.power
			return maxf(.1,cutting())
		"quarry":return maxf(1.,maxf(power("pick"),power("sledge")*1.5))
		"grub":return sqrt(maxf(1.,maxf(power("axe"),power("pick")*2.2)))
		"dig","worms":return maxf(1.,power("spade"))
		"weed","clear":return 1.8 if power("rake")>0. else 1.
		"sow":return 1.25 if power("rake")>0. else 1.
		"manure":return 2. if power("fork")>0. else (1.3 if power("spade")>0. else 1.)
		"reap","mow":return maxf(1.,power("sickle"))
		"mechanic","service":return (1.15 if power("pliers")>0. else 1.)*(1.15 if power("driver")>0. else 1.)
		"gut":return 1.4 if power("driver")>0. else 1.
		"raze":return 1.7 if power("sledge")>0. else (1.3 if life.has("crowbar") else 1.)
		"mend":return 1.3 if power("hammer")>1.5 else 1.
		"build":
			var kind=Builds.KIND[life.builds.pieces[arg].kind]
			if not wooden(kind):return 1.
			return MOTORS.power_drill.power if not motor("power_drill").is_empty() else (1.15 if power("saw")>1.5 else 1.)
		"unmake":
			var k=life.house.things()[arg].k
			var best=1.3 if power("hammer")>1.5 or life.has("crowbar") else 1.
			if k in IRON and not motor("grinder").is_empty():best=MOTORS.grinder.power
			elif not k in IRON and power("sledge")>0.:best=1.5
			if k in WIRED and power("driver")>0.:best*=1.15
			return best
	return 1.

static func wooden(kind:Dictionary)->bool:
	return kind.sound in ["wood","chop"] and kind.tool!=""

# Whether this trunk is to be cut with the machine: the button says so.
static func by_motor(arg)->bool:
	return arg is Array and not arg.is_empty() and arg.back() is String and arg.back()=="chainsaw"

# --- How it is done ---------------------------------------------------------------------

func way(name:String,id:String)->Dictionary:
	var out=WAYS[name].duplicate()
	out.id=id
	return out

# Gesture, sound and tool of a job, or {} when the old way serves.
func manner(what:String,arg)->Dictionary:
	var held=func(kind:String)->String:return life.works.tool(kind).get("id","")
	match what:
		"fell","limb":
			if by_motor(arg):return way("chainsaw","chainsaw")
			if cutter()=="saw":return way("saw",held.call("saw"))
		"quarry":
			if power("sledge")*1.5>power("pick"):return way("sledge","sledge")
			if power("pick")>0.:return way("pick",held.call("pick"))
		"grub":
			if power("pick")*2.2>power("axe"):return way("pick",held.call("pick"))
		"dig","worms":
			if power("spade")>0.:return way("dig",held.call("spade"))
		"manure":
			if power("fork")>0.:return way("fork",held.call("fork"))
			if power("spade")>0.:return way("dig",held.call("spade"))
		"weed","clear":
			if power("rake")>0.:return way("rake",held.call("rake"))
		"mow","reap":
			if held.call("sickle")=="scythe":return way("scythe","scythe")
		"mechanic":return way("turn","wrench" if power("wrench")>0. else held.call("driver"))
		"service":return way("turn",held.call("wrench"))
		"gut":
			if power("driver")>0.:return way("screw",held.call("driver"))
		"raze":
			if power("sledge")>0.:return way("sledge","sledge")
			if life.has("crowbar"):return way("nail","crowbar")
		"mend":
			if power("hammer")>0.:return way("nail",held.call("hammer"))
		"fixup":return way("nail",held.call("hammer")) if power("hammer")>0. else {}
		"wreck":return way("grinder","grinder")
		"build":
			var q=life.builds.pieces.get(arg,{})
			if q.is_empty():return {}
			var kind=Builds.KIND[q.kind]
			if kind.tool=="spade":return way("dig",held.call("spade"))
			if not wooden(kind):return {}
			if not motor("power_drill").is_empty():return way("power_drill","power_drill")
			if kind.sound=="wood" and power("hammer")>0.:return way("nail",held.call("hammer"))
		"unmake":
			var k=life.house.things()[arg].k
			if k in IRON and not motor("grinder").is_empty():return way("grinder","grinder")
			if k in WIRED and power("driver")>0.:return way("screw",held.call("driver"))
			if power("sledge")>0. and not k in IRON:return way("sledge","sledge")
		"craft":
			var r=life.works.RECIPES[arg]
			if r.has("knap") or r.has("forge"):return {}
			var list=r.get("tool",[])
			if "saw" in list:return way("saw",held.call("saw"))
			if "hammer" in list:return way("nail",held.call("hammer"))
			if "wrench" in list:return way("turn",held.call("wrench"))
	return {}

# One stroke lands.
func strike(d:Dictionary,blow:int):
	var how=d.how
	var walker=game.walker
	var ahead=walker.hero.aim
	game.fx.play_sound(how.sound[blow%how.sound.size()],how.gain,.95+.03*(blow%4))
	if how.has("after"):game.fx.layer(how.after,how.gain*.6,.95,.55)
	# Those who listen hear the work, not every single stroke.
	if fmod(blow*how.every,5.)<how.every:life.sound(life.here(),how.loud)
	if how.has("dust"):dust(how,4)
	if how.move=="nail" or not how.has("dust"):return
	if how.id=="grinder":life.works.throw(spot(how),Vector3(ahead.x,1.4,ahead.y)*1.6,Color("ffe08a"))

func spot(how:Dictionary)->Vector3:
	var walker=game.walker
	return life.L.xyz(walker.hero.p+walker.hero.aim*how.at[0],how.at[1]+walker.lift)

func dust(how:Dictionary,n:int):
	var ahead=game.walker.hero.aim
	for i in n:life.works.throw(spot(how),Vector3(-ahead.x,1.2,-ahead.y)*1.1,Color(how.dust)*randf_range(.8,1.1))

# Saws and grinders spray without a pause.
func step(dt:float):
	var how=life.doing.get("how",{})
	if how.is_empty() or not how.has("spray"):return
	how.spin=how.get("spin",0.)+dt
	if how.spin<.09:return
	how.spin=0.
	dust(how,1)

func begin(how:Dictionary):
	if how.id=="chainsaw":
		game.fx.play_sound("tool_chainsaw_start",.6)
		life.sound(life.here(),MOTORS.chainsaw.loud)
	elif how.move=="buzz":game.fx.play_sound(how.sound[0],how.gain)

# --- What it costs ----------------------------------------------------------------------

# Current or petrol for so many hours of work, and a little wear.
func burn(id:String,hours:float):
	if life.creative.open_handed():return
	var i=motor(id)
	if i.is_empty():return
	var m=MOTORS[id]
	i[m.on]=maxf(0.,snappedf(i.get(m.on,0.)-hours/m.hours*(TANK if m.on=="petrol" else 1.),.001))
	i.left-=maxi(1,roundi(hours*9.))
	if i.left<=0:
		life.remove(i)
		life.say("%s bozuldu"%Items.DEF[id].name,6.)
	elif i[m.on]<=.004:life.say("%s durdu: %s"%[Items.DEF[id].name,"benzini bitti" if m.on=="petrol" else "aküsü bitti"],6.)

# After a job: what the tools that helped lose by it. hours: as long as it took.
func pay(what:String,hours:float,how:Dictionary):
	var id=how.get("id","")
	if MOTORS.has(id):
		burn(id,hours)
		return
	match what:
		"quarry","grub":
			if how.get("move","")=="hew":life.works.wear_out(Items.DEF[id].tool,3)
		"weed","clear":
			if power("rake")>0.:life.works.wear_out("rake",2)
		"manure":life.works.wear_out("fork" if power("fork")>0. else "spade",2)
		"mechanic","service","gut":
			for k in ["driver","pliers"]:life.works.wear_out(k,2)
		"raze","unmake":
			if id=="sledge":life.works.wear_out("sledge",4)
			elif id!="" and Items.DEF[id].get("tool","")=="driver":life.works.wear_out("driver",3)
		"mend":life.works.wear_out("hammer",2)

# --- Cutting up iron --------------------------------------------------------------------

func wreck_offer(place:Array,state:Dictionary)->Array:
	if state.get("cut",false) or not WRECK.has(place[0]) or motor("grinder").is_empty():return []
	return [life.offer("wreck","HURDAYI KES",life.works.words(WRECK[place[0]][0]),place)]

func cut_up(place:Array):
	var state=life.searched.get(life.key_of(place),{})
	if state.is_empty() or state.get("cut",false):return
	state.cut=true
	var part=1.
	if place[0]=="car":
		# What was pried off already is not there twice.
		var c=life.cars.wreck_of(place)
		if c.get("bare",false):part=.45
		c.bare=true
		life.cars.wrecks[life.cars.key_of(place[1])]=c
	var got=[]
	for f in WRECK[place[0]][1]:
		var n=roundi(f[1]*part*life.dice.randf_range(.6,1.))
		if n>0:got.append(Items.make(f[0],n))
	for i in got:life.leave_or_gain(i)
	life.say(", ".join(got.map(func(i):return Items.label(i).to_lower())),6.)
	game.fx.play_sound("crush",.5,1.1)

# --- Mending and filling ----------------------------------------------------------------

func cap(i:Dictionary)->int:
	return roundi(Items.DEF[i.id].uses*pow(.9,i.get("fixed",0)))

# What mends this one: a list of [thing, how many], or [] when it is past or beyond that.
func remedy(i:Dictionary)->Array:
	var d=Items.DEF[i.id]
	if not d.has("uses") or i.get("left",0)>=cap(i)*.62:return []
	if MOTORS.has(i.id):return PARTS
	if not d.get("tool","") in HANDLED:return []
	return [["tape",1]] if life.has("tape") else HANDLE

func can_fix(i:Dictionary)->bool:
	var r=remedy(i)
	if r.is_empty():return false
	if life.creative.open_handed():return true
	if MOTORS.has(i.id) and power("driver")<=0. and power("wrench")<=0.:return false
	return r.all(func(f):return life.works.stock(f[0])>=f[1])

func fixup(i:Dictionary):
	if not i in life.bag or not can_fix(i):return
	for f in remedy(i):
		if f[0]=="tape":Items.use(life.bag,"tape")
		else:life.works.spend(f[0],f[1])
	i.fixed=i.get("fixed",0)+1
	i.left=mini(cap(i),i.left+roundi(Items.DEF[i.id].uses*(FIXED+.15*life.skills.share("craft"))))
	life.say("%s onarıldı"%Items.DEF[i.id].name)

# What can be done with one of them in the bag.
func uses(i:Dictionary)->Array:
	var out=[]
	if i.id=="chainsaw" and i.get("petrol",0.)<TANK*.9 and not can().is_empty():out.append(["BENZİN KOY","fillup",i])
	if can_fix(i):out.append(["ONAR","fixup",i])
	return out

func can()->Dictionary:
	for i in life.bag:if i.id=="canister" and i.get("petrol",0.)>.05:return i
	return {}

func fill_up(i:Dictionary):
	var c=can()
	if c.is_empty() or not i in life.bag:return
	var n=minf(c.petrol,TANK-i.get("petrol",0.))
	c.petrol=snappedf(c.petrol-n,.01)
	i.petrol=snappedf(i.get("petrol",0.)+n,.01)
	game.fx.play_sound("gulp",.3,.7)
	life.say("Motorlu testerenin deposu dolu" if i.petrol>TANK*.95 else "Bidonda bu kadar vardı")
