extends RefCounted
# The body of the survivor: heat, wet clothes, water, food, sleep, breath, wounds, illness.
# It knows nothing about the world; tick() is told what surrounds it. Rates are per game
# hour, which is 150 real seconds. Power in watts, as for a real person of 75 kg.
const Items=preload("res://life/items.gd")
const NORMAL:=36.8
const AREA:=1.85
# Watts that warm or cool the body by one degree in an hour.
const MASS:=67.5
const SHIVER:=260.
# Fuel per watt-hour. Less than a real body needs: a day here is an hour of play.
const FUEL:=.62
# Hunger beyond this lives off the body itself.
const EMPTY:=2400.
const STORE:=14000.
# What the body does, in watts.
const ASLEEP:=74.
const REST:=98.
const STAND:=108.
const WORK:=300.

var core:=NORMAL
var skin:=0.
# Litres and kilocalories short, and what is left of the body's own store.
var water:=.1
var food:=200.
# More than this he cannot eat ahead.
const SATED:=-150.
var reserve:=1.
# What a week of meals adds up to, 1 full: protein mends and makes strong, vitamins keep
# illness away. kilo: what he weighs; it follows how well he eats, slowly.
var protein:=.85
var vitamin:=.85
var kilo:=75.
# Hours of sleep owed, 1 after a long day.
var tired:=.05
var breath:=1.
var winded:=false
# Nothing takes any from the immortal, not for a single step.
var health:=1.:
	set(v):health=1. if whole else v
# How far each illness has gone, 0..1. chilled: hours of cold on the way to one.
var flu:=0.
var lungs:=0.
var poison:=0.
var chilled:=0.
var limit:=2.4
# Hours of hard shivering behind it: the muscles give out in the end.
var spent:=0.
# Bad food on its way: [hours until it is felt, strength].
var gut=[]
var wounds=[]
var worn={}
# Hours a medicine still works.
var cures={"antibiotic":0.,"painkiller":0.,"syrup":0.,"hot":0.,"calm":0.}
var hours:=0.
# Below 1 when fear or stress shake him; life/mind.gd sets it.
var nerve:=1.
# What kind of body it is; life/person.gd sets these, 1 (hardy: 0) for an ordinary one.
var appetite:=1.
var thirst:=1.
var drowse:=1.
var mend:=1.
var wind:=1.
var hardy:=0.
var asleep:=false
var dead:=""
var rng=RandomNumberGenerator.new()

# Felt, for the figure and the screen; follows from the rest.
var cold:=0.
var hot:=0.
var shiver:=0.
var sweat:=0.
var fever:=0.
var bleeding:=0.
var worst:=""

func _init(seed:=1):
	rng.seed=seed
	limit=rng.randf_range(1.8,3.4)

# --- Saving -----------------------------------------------------------------------------

const KEPT:=["core","skin","water","food","reserve","protein","vitamin","kilo","tired","breath","winded","health","flu","lungs","poison","chilled","limit","spent","gut","wounds","worn","cures","hours","dead","cold","hot","shiver","sweat","fever","bleeding"]
func pack()->Dictionary:
	var out={"rng":rng.state,"seed":rng.seed}
	for k in KEPT:
		var v=get(k)
		out[k]=v.duplicate(true) if v is Dictionary or v is Array else v
	return out

func unpack(from:Dictionary):
	for k in KEPT:
		if from.has(k):set(k,from[k])
	if not cures.has("calm"):cures.calm=0.
	rng.seed=from.get("seed",1)
	rng.state=from.get("rng",rng.state)

# --- What it is made of -----------------------------------------------------------------

# How wet the clothes are, weighed by how much they matter.
func wetness()->float:
	var sum=skin*.2
	var all=.2
	for slot in worn:
		var clo=Items.DEF[worn[slot].id].get("clo",0.)
		sum+=worn[slot].get("wet",0.)*clo
		all+=clo
	return sum/all

func clothes(slot_value:String)->float:
	var best=0.
	for slot in worn:best=maxf(best,Items.DEF[worn[slot].id].get(slot_value,0.)*Items.whole(worn[slot]))
	return best

# Warmth of what is worn, less when wet and when the wind goes through it.
func warmth(wind:=0.)->float:
	var clo=0.
	clo+=hardy+.1*stout()-.14*thin()
	for slot in worn:clo+=Items.DEF[worn[slot].id].get("clo",0.)*(1.-.65*worn[slot].get("wet",0.))*(1.-.55*worn[slot].get("hole",0.))
	return clo*(1.-.42*minf(1.,wind)*(1.-clothes("wind")))

# around: air, wind, rain, snow, fire (degrees it adds), sun, shelter, cover (a blanket's clo),
# deep (how much of the body is in water, 0..1) and sea, the warmth of that water.
static func calm()->Dictionary:
	return {"air":20.,"wind":0.,"rain":0.,"snow":0.,"fire":0.,"sun":0.,"shelter":0.,"cover":0.,"deep":0.,"sea":20.}

# --- Time -------------------------------------------------------------------------------

# watts: what it is doing. Returns what happened: [name, value].
func tick(h:float,around:Dictionary,watts:float)->Array:
	var events=[]
	if dead!="" or h<=0.:return events
	hours+=h
	for k in cures:cures[k]=maxf(0.,cures[k]-h)
	soak(h,around)
	heat(h,around,watts)
	spend(h,watts)
	ail(h,watts,events)
	heal(h,events)
	suffer(h,events)
	return events

func soak(h:float,around:Dictionary):
	var open=1.-around.shelter
	var fall=(around.rain*2.4+around.snow*(.5 if around.air>-3. else .14))*open
	var coat=worn.get("coat")
	var proof=Items.DEF[coat.id].get("rain",0.)*Items.whole(coat) if coat!=null else 0.
	var wind=around.wind*open
	var air=.05+.011*maxf(0.,around.air)+.1*wind+.055*maxf(0.,around.fire)+.05*around.sun
	var dry=air if fall<.02 else maxf(0.,.03*around.fire-.2*fall)
	for slot in worn:
		var d=Items.DEF[worn[slot].id]
		var kept=d.get("rain",0.)*Items.whole(worn[slot])
		if slot=="top":kept=1.-(1.-kept)*(1.-proof)*(.55 if coat!=null else 1.)
		elif slot=="legs":kept=1.-(1.-kept)*(1.-.45*proof)*.8
		var w=worn[slot].get("wet",0.)
		w+=h*(fall*(1.-kept)+sweat*.16-dry/(.55+d.get("clo",0.)*1.1))
		worn[slot].wet=snappedf(clampf(w,0.,1.),.0001)
	var bare=1. if worn.get("top")==null and coat==null else .35
	skin=clampf(skin+h*(fall*bare*(1.-proof)-dry*2.2),0.,1.)

# Heat made against heat lost. Drawn tight, the skin loses less; beyond that the body
# shivers, and what shivering cannot cover comes out of its own warmth.
func heat(h:float,around:Dictionary,watts:float):
	var open=1.-around.shelter
	var wind=around.wind*open
	var clo=warmth(wind)+around.cover
	var place=around.air+around.fire+4.*around.sun*(1.-.6*clothes("shade"))+3.*around.shelter
	var layer=.155*(.7*(1.-.5*minf(1.,wind))+clo)
	# Water draws heat many times faster than air, clothes or not.
	var damp=wetness()*(40.+75.*wind)*(1.-around.deep)+around.deep*34.*maxf(0.,35.-around.sea)
	var tight=AREA*(26.5-place)/(layer+.034)+damp
	var easy=AREA*(32.2-place)/(layer+.012)+damp
	var loose=AREA*(35.2-place)/layer+damp
	var goal=NORMAL+fever
	cold=clampf((easy-watts)/210.,0.,1.)
	hot=clampf((watts-loose)/330.,0.,1.)
	sweat=0.
	shiver=0.
	var power=SHIVER*(1.-.5*smoothstep(1200.,EMPTY,food))*(1.-.35*smoothstep(35.,32.,core))*(1.-.62*smoothstep(1.2,4.5,spent))
	if watts<tight or core<goal-.3:
		shiver=clampf((tight-watts)/power,0.,1.) if watts<tight else clampf((goal-.3-core)*.5,0.,.6)
	spent=maxf(0.,spent+h*(shiver if shiver>.25 else -.35))
	var gain=watts+shiver*power
	if gain<tight:core-=h*(tight-gain)/MASS
	elif watts>loose:
		# Sweat carries it off until there is no more to give.
		sweat=minf((watts-loose)/675.,1.05*(1.-.4*smoothstep(2.,5.,water)))
		core+=h*maxf(0.,watts-loose-sweat*675.)/MASS
		water+=sweat*h
	if core<goal:core=minf(goal,core+h*clampf((gain-tight)/MASS,0.,3.2))
	elif core>goal and watts<loose+400.:core=maxf(goal,core-h*clampf((loose+430.-watts)/MASS,.3,3.))
	core=clampf(core,24.,43.)

func spend(h:float,watts:float):
	food+=h*(watts+shiver*SHIVER)*FUEL*appetite
	if food>EMPTY:
		reserve=maxf(0.,reserve-(food-EMPTY)/STORE)
		food=EMPTY
	elif food<500.:reserve=minf(1.,reserve+.012*h)
	# Two pounds a day at the most, either way.
	if food<350.:kilo=minf(MOST,kilo+h*.026*(1.-maxf(0.,food)/350.))
	elif food>900.:kilo=maxf(LEAST,kilo-h*.044*(food-900.)/(EMPTY-900.))
	protein=maxf(0.,protein-h/24./KEEP_P*(1.+.35*clampf((watts-STAND)/300.,0.,1.5)))
	vitamin=maxf(0.,vitamin-h/24./KEEP_V)
	water+=h*(.045 if asleep else .068)*(1.+.4*fever)*thirst
	if not asleep:tired=minf(2.,tired+h/17.*drowse*(1.+.18*pale()+.12*stout())*(1.+.3*clampf((watts-STAND)/300.,0.,1.5)))

# Days the body keeps of each; grams and per cent a day's meals should hold.
const KEEP_P:=8.
const KEEP_V:=13.
const PROTEIN:=50.
const LEAST:=46.
const MOST:=108.

func nourish(item:Dictionary,share:=1.):
	var d=Items.DEF[item.id]
	protein=minf(1.,protein+item.get("prot",d.get("prot",0.))*share/PROTEIN/KEEP_P)
	vitamin=minf(1.,vitamin+item.get("vit",d.get("vit",0.))*share/100./KEEP_V)

# How far each lack is felt, 0..1.
func weak()->float:
	return smoothstep(.4,.04,protein)

func pale()->float:
	return smoothstep(.36,.04,vitamin)

func thin()->float:
	return smoothstep(66.,51.,kilo)

func stout()->float:
	return smoothstep(87.,104.,kilo)

# What is left of his strength: for blows and for the load on his back.
func power()->float:
	return (1.-.24*weak())*(1.-.24*thin())

# Metres around the waist more or less, for the figure; in steps, it is built anew for each.
func girth()->float:
	return snappedf(clampf((kilo-75.)/30.,-1.,1.),.2)*(.045 if kilo>75. else .016)

# How well a night does: poorly when cold, hungry, hurt or ill.
func rest(h:float,bed:float):
	var good=(.72+.28*bed)*(1.-.75*cold)*(1.-.4*pain())*(1.-.3*maxf(flu,lungs))
	tired=maxf(0.,tired-h/7.2*maxf(.12,good))

# --- Illness ----------------------------------------------------------------------------

func ail(h:float,watts:float,events:Array):
	var warm=cold<.25 and core>36.1
	var idle=watts<=REST+4.
	# Being chilled through, not cold air as such, opens the door to a cold.
	if core<36.1:chilled+=h*(.35+.8*(36.1-core))*(1.+.9*pale())
	elif cold>.6:chilled+=h*(.22+.3*wetness())*(1.+.9*pale())
	else:chilled=maxf(0.,chilled-h*.07)
	if chilled>limit and flu<=0.:
		flu=.24
		chilled=0.
		limit=rng.randf_range(1.8,3.4)
		events.append(["ill","flu"])
	if flu>0.:
		if not warm:flu+=h*(.03+.05*cold)
		else:flu-=h*.013*(1.+(.9 if idle else 0.)+(.8 if cures.hot>0. else 0.)+(.7 if cures.syrup>0. else 0.))*(1. if food<1300. and water<1.2 else .55)*(1.-.4*pale())
		if flu>=.9 and lungs<=0.:
			lungs=.22
			events.append(["ill","lungs"])
		if flu<=0.:events.append(["well","flu"])
		flu=clampf(flu,0.,1.)
	if lungs>0.:
		lungs+=h*(.013+(.03 if not warm else (-.021 if idle else 0.))-(.042 if cures.antibiotic>0. else 0.))
		if lungs<=0.:events.append(["well","lungs"])
		lungs=clampf(lungs,0.,1.)
	for k in range(gut.size()-1,-1,-1):
		gut[k][0]-=h
		if gut[k][0]<=0.:
			if poison<.1:events.append(["ill","poison"])
			poison=maxf(poison,gut[k][1])
			gut.remove_at(k)
	if poison>0.:
		var was=poison
		poison=maxf(0.,poison-h*.048*(1.25 if water<.8 else .8)*(1.3 if idle else 1.))
		if poison>.28 and rng.randf()<h*1.6*poison:
			water+=.28
			food=minf(EMPTY,food+190.)
			events.append(["sick",poison])
		if was>0. and poison<=0.:events.append(["well","poison"])
	var pus=0.
	for w in wounds:pus=maxf(pus,w.pus)
	fever=1.1*smoothstep(.35,.9,flu)+2.*smoothstep(.2,.8,lungs)+1.9*smoothstep(.4,.95,pus)+.7*smoothstep(.4,.9,poison)
	var tickle=flu*2.4+lungs*5.
	if tickle>.3 and rng.randf()<h*tickle*(.4 if cures.syrup>0. else 1.):events.append(["cough",maxf(flu,lungs)])

# place: head, chest, arm_l, arm_r, leg_l, leg_r. kind: scratch, cut, deep, burn, bruise, sprain.
const DEPTH:={"scratch":.2,"cut":.5,"deep":.9,"burn":.55,"bite":.6,"bruise":.35,"sprain":.7}
# Set by life/creative.gd: nothing hurts him.
var whole:=false
func hurt(place:String,kind:String,dirt:=.4):
	if whole:return
	wounds.append({"at":place,"kind":kind,"depth":DEPTH[kind],"dirt":dirt if kind in ["scratch","cut","deep","burn","bite"] else 0.,"band":0,"pus":0.,"age":0.,"band_age":0.})
	health=maxf(.02,health-{"scratch":.0,"cut":.03,"deep":.09,"burn":.03,"bite":.05,"bruise":.03,"sprain":.02}[kind])

static func open(w:Dictionary)->bool:
	return w.kind in ["scratch","cut","deep","burn","bite"]

func heal(h:float,events:Array):
	bleeding=0.
	for k in range(wounds.size()-1,-1,-1):
		var w=wounds[k]
		w.age+=h
		if w.band>0:
			w.band_age+=h
			if w.band==1 and w.band_age>16.:
				w.band=2
				events.append(["note","Sargın kirlendi"])
		if w.kind in ["cut","deep","bite"] and w.band==0 and not w.get("herb",false):bleeding+=(.055 if w.kind=="deep" else .012)*(1.-smoothstep(1.,2.5,w.age))
		if open(w):
			if w.band!=1:w.dirt=minf(1.,w.dirt+h*(.012 if w.band==0 else .02)*w.depth)
			var was=w.pus
			if w.age>5. and w.dirt>.2:w.pus+=h*.06*(w.dirt-.12)*(.35+w.depth)*(.4 if w.band==1 else 1.)
			elif w.dirt<=.2:w.pus-=h*.02
			if cures.antibiotic>0.:w.pus-=h*.07
			w.pus=clampf(w.pus,0.,1.)
			if was<.3 and w.pus>=.3:events.append(["ill","pus"])
		if w.pus<.3:w.depth-=h*.011*mend*(1.-.5*weak())*(1.-.25*pale())*(1. if food<1500. else .5)*(1.6 if asleep else 1.)*(1.3 if w.band==1 or not open(w) else .8)*(2. if w.get("splint",false) else 1.)*(1.7 if w.get("oil",0.)>0. else 1.)
		if w.get("oil",0.)>0.:w.oil=maxf(0.,w.oil-h)
		if w.pus>=.3:w.bad=true
		if w.depth<=.03:
			events.append(["healed",w])
			wounds.remove_at(k)

func pain()->float:
	var sum=0.
	for w in wounds:sum+=w.depth*(.5 if w.band>0 else .8)+w.pus*.6
	sum+=.5*poison
	return clampf(sum*(.35 if cures.painkiller>0. else 1.),0.,1.)

# What kills, and how fast. The body mends itself when nothing does.
func suffer(h:float,events:Array):
	var pus=0.
	for w in wounds:pus=maxf(pus,w.pus)
	var drains={
		"Donma":.1*maxf(0.,32.4-core)+(.5 if core<28.5 else 0.),
		"Sıcak çarpması":.16*maxf(0.,core-40.4),
		"Susuzluk":(.03+.05*(water-5.)) if water>5. else 0.,
		"Açlık":.028 if reserve<=0. else 0.,
		"Zatürre":.075*maxf(0.,lungs-.5),
		"Zehirlenme":.13*maxf(0.,poison-.55),
		"Yara iltihabı":.11*maxf(0.,pus-.72),
		"Kan kaybı":bleeding}
	var sum=0.
	worst=""
	var top=0.
	for k in drains:
		sum+=drains[k]
		if drains[k]>top:
			top=drains[k]
			worst=k
	if sum>0.:health-=h*sum
	elif water<2.2 and food<EMPTY-200.:health=minf(1.,health+h*mend*(1.-.4*weak())*(.024 if asleep else .01))
	if health<=0.:
		health=0.
		dead=worst if worst!="" else "Yaralar"
		events.append(["die",dead])
	elif (core<30.6 or tired>=1.95) and not asleep:events.append(["faint","cold" if core<30.6 else "tired"])

# --- Breath, in real seconds ------------------------------------------------------------

const SPENT:=.02
# load: weight carried over what is comfortable, 0..1.
func breathe(dt:float,running:bool,walking:bool,load:=0.):
	var most=lung_room()
	if running:breath-=dt/34.*(1.+1.3*load)*(1.+.8*tired_out())/maxf(.25,most)/wind/(1.-.3*stout())
	else:breath+=dt/(24. if walking else 13.)*nerve*maxf(.25,most)
	breath=clampf(breath,0.,most)
	# One border only: with a second, higher one for running he would hang between the two
	# and change from a run to a walk several times a second.
	if breath<=SPENT:winded=true
	elif breath>.3*most:winded=false

# How much of his full run is left: the last quarter of the breath slows him down.
func sprint_left()->float:
	return lerpf(.7,1.,smoothstep(0.,.28,breath/maxf(.2,lung_room())))

func lung_room()->float:
	return clampf(1.-.25*flu-.62*lungs-.25*smoothstep(1300.,EMPTY,food)-.3*smoothstep(1.5,4.,water)-.35*poison-.3*smoothstep(35.6,33.,core),.15,1.)

func tired_out()->float:
	return smoothstep(.75,1.5,tired)

# --- What is left of a healthy body -----------------------------------------------------

func leg()->float:
	var worst_leg=0.
	for w in wounds:
		if w.at in ["leg_l","leg_r"]:worst_leg=maxf(worst_leg,w.depth*(.5 if cures.painkiller>0. else 1.)*(.75 if w.band>0 else 1.)*(.5 if w.get("splint",false) else 1.)+.4*w.pus)
	return clampf(worst_leg,0.,1.)

# -1 the left leg, 1 the right one, as far as it is hurt.
func limp()->float:
	var l=0.
	var r=0.
	for w in wounds:
		if w.at=="leg_l":l=maxf(l,w.depth+w.pus*.5)
		elif w.at=="leg_r":r=maxf(r,w.depth+w.pus*.5)
	if maxf(l,r)<.15:return 0.
	return -minf(1.,l) if l>r else minf(1.,r)

func arm()->float:
	var worst_arm=0.
	for w in wounds:
		if w.at in ["arm_l","arm_r"]:worst_arm=maxf(worst_arm,w.depth*(.7 if w.band>0 else 1.)+.4*w.pus)
	return clampf(worst_arm,0.,1.)

func able()->float:
	var k=1.-.42*smoothstep(35.8,31.5,core)-.2*smoothstep(38.8,40.8,core)
	k*=1.-.22*smoothstep(1300.,EMPTY,food)
	k*=1.-.3*smoothstep(1.4,4.6,water)
	k*=1.-.25*smoothstep(1.,1.8,tired)
	k*=1.-.45*leg()
	k*=1.-.12*flu-.38*lungs-.3*poison
	return clampf(k,.28,1.)

# Hands: cold ones tremble and take longer over everything.
func grip()->float:
	var warm=.35 if worn.get("hands")!=null else 0.
	var k=1.-.6*(1.-warm)*maxf(smoothstep(36.2,33.6,core),.55*cold)
	return clampf(k*(1.-.35*arm())*(1.-.2*poison)*(1.-.2*tired_out())*nerve,.2,1.)

# --- Eating, drinking, medicine ---------------------------------------------------------

func eat(item:Dictionary,today:float,cooked:=false)->Array:
	var d=Items.DEF[item.id]
	var events=[]
	food=maxf(SATED,food-d.get("kcal",0.)*item.get("size",1.))
	nourish(item,item.get("size",1.) if not item.has("prot") else 1.)
	water=maxf(-.4,water-d.get("litres",0.)*item.get("size",1.))
	var risk=d.get("risk",0.)
	var bad=d.get("bad",.5)
	match Items.rot(item,today):
		1:
			risk=maxf(risk,.22)
			bad=maxf(bad,.4)
		2:
			risk=maxf(risk,.9)
			bad=maxf(bad,.72)
	if cooked:risk*=.12
	if risk>0. and rng.randf()<risk:gut.append([rng.randf_range(1.2,3.5),bad*rng.randf_range(.75,1.1)])
	if d.has("hot"):
		cures.hot=3.5
		core=minf(NORMAL+fever,core+.35)
	return events

# True when it did something.
func dose(id:String)->bool:
	match id:
		"antibiotic":cures.antibiotic=minf(24.,cures.antibiotic+9.)
		"painkiller":cures.painkiller=6.
		"syrup":cures.syrup=9.
		"calmer":cures.calm=8.
		"vitamins":vitamin=minf(1.,vitamin+.14)
		"charcoal":
			gut.clear()
			poison=maxf(0.,poison-.3)
		_:return false
	return true

# The wound that needs care most: bleeding, then dirty, then unwrapped.
func needy(what:String)->int:
	var best=-1
	var need=0.
	for k in wounds.size():
		var w=wounds[k]
		if what=="splint":
			if w.kind=="sprain" and w.at.begins_with("leg") and not w.get("splint",false) and w.depth>.1:return k
			continue
		if not open(w):continue
		var n=0.
		match what:
			"wash":n=(w.dirt-.12)*(1. if w.band!=1 else 0.)
			"clean":n=w.dirt+w.pus*2.
			"poultice":n=0. if w.get("herb",false) or w.band==1 else maxf(0.,w.dirt-.1)+(1. if w.kind in ["cut","deep","bite"] and w.age<2.5 and w.band==0 else 0.)
			"oil":n=w.depth-.1 if w.get("oil",0.)<=0. and (w.kind=="burn" or w.age>1.) else 0.
			"wrap":n=w.depth+(1. if w.kind in ["cut","deep","bite"] and w.age<2.5 else 0.) if w.band!=1 and (w.depth>.12 or w.pus>.1) else 0.
		if n>need+.02:
			need=n
			best=k
	return best

func wash(k:int):
	wounds[k].dirt=minf(wounds[k].dirt,.14)
	if not wounds[k].has("washed"):wounds[k].washed=wounds[k].age

# Yarrow stops the blood and cleans a little, St John's wort helps it close, a splint holds
# a sprained leg.
func treat(k:int,what:String,skill:=0.):
	var w=wounds[k]
	match what:
		"poultice":
			w.herb=true
			w.dirt=maxf(0.,w.dirt-.35-.2*skill)
			w.pus=maxf(0.,w.pus-.12)
		"oil":w.oil=14.
		"splint":w.splint=true

func disinfect(k:int):
	wounds[k].dirt=0.
	if not wounds[k].has("washed"):wounds[k].washed=wounds[k].age
	wounds[k].pus=maxf(0.,wounds[k].pus-.38)

func wrap(k:int,clean:=true):
	wounds[k].band=1 if clean else 2
	wounds[k].band_age=0.

# --- In words ---------------------------------------------------------------------------

# Every trouble with its sign (for the icon), level 1..4, name, cause, what it does, cure.
func troubles()->Array:
	var out=[]
	var add=func(id,level,name,why,does,cure):
		if level>0:out.append({"id":id,"level":level,"name":name,"why":why,"does":does,"cure":cure})
	var step=func(v:float,marks:Array)->int:
		var n=0
		for m in marks:
			if v>=m:n+=1
		return n
	if bleeding>.001:add.call("blood",step.call(bleeding,[.001,.02,.04,.08]),"Kanama","Açık kesik","Can kaybedersin","Yarayı sar")
	var c=maxi(step.call(cold,[.3,.6]),step.call(NORMAL-core,[.9,1.4,3.,4.6]))
	add.call("cold",c,["","Üşüyorsun","Çok üşüyorsun","Hipotermi","Donuyorsun"][c],"Soğuk, rüzgâr, ıslak ya da ince kıyafet","Yavaşlarsın, ellerin titrer","Ateş, kuru ve kalın kıyafet, rüzgârsız yer")
	var h=maxi(step.call(hot,[.35,.75]) if fever<.4 else 0,step.call(core-NORMAL-fever,[.7,1.3,2.6,3.8]))
	add.call("hot",h,["","Sıcakladın","Çok sıcak","Sıcak çarpması","Bayılmak üzeresin"][h],"Güneş, koşmak, kalın kıyafet","Terler, su kaybedersin","Gölge, su, kalın kıyafeti çıkar")
	var w=step.call(wetness(),[.15,.4,.7])
	add.call("wet",w,["","Nemlisin","Islaksın","Sırılsıklamsın"][mini(w,3)],"Yağmur, kar, ter","Kıyafet seni tutmaz, çabuk üşürsün","Ateş başında kuru, kuru kıyafet giy")
	var t=step.call(water,[.45,1.2,2.5,4.8])
	add.call("thirst",t,["","Susadın","Çok susadın","Susuz kaldın","Susuzluktan ölüyorsun"][t],"Su içmedin ya da çok terledin","Gücün ve nefesin azalır","Su iç")
	var f=step.call(food,[600.,1300.,2300.]) if reserve>.35 else 4
	add.call("hunger",f,["","Acıktın","Çok açsın","Açlıktan güçsüzsün","Açlıktan ölüyorsun"][f],"Yemek yemedin","Yavaşlar, daha çok üşürsün","Yemek ye")
	var g=step.call(1.-protein,[.68,.82,.95])
	add.call("protein",g,["","Etsiz kaldın","Protein eksikliği","Kasların eriyor"][g],"Günlerdir et, balık, yumurta, bakliyat yok","Az vurur, az taşırsın; yara geç kapanır","Et, balık, yumurta, fasulye, süt")
	var e=step.call(1.-vitamin,[.7,.84,.95])
	add.call("vitamin",e,["","Solgunsun","Vitamin eksikliği","İskorbüt"][e],"Günlerdir meyve, sebze, ot yok","Çabuk hastalanır, çabuk yorulursun","Kuşburnu, böğürtlen, lahana, ısırgan, hap")
	var n2=step.call(75.-kilo,[11.,17.,23.])
	add.call("thin",n2,["","Zayıfladın","Çok zayıfsın","Bir deri bir kemiksin"][n2],"Uzun süre az yedin","Az taşır, az vurur, çabuk üşürsün","Her gün doyana kadar ye")
	var n3=step.call(kilo-75.,[16.,25.])
	add.call("stout",n3,["","Kilo aldın","Çok kilolusun"][n3],"Uzun süre çok yedin, az çalıştın","Koşunca çabuk tıkanırsın","Az ye, çok yürü")
	var s=step.call(tired,[.72,1.,1.4,1.8])
	add.call("tired",s,["","Uykun geldi","Yorgunsun","Ayakta uyuyorsun","Bayılmak üzeresin"][s],"Uyumadın","Nefesin çabuk biter","Güvenli, ılık bir yerde uyu")
	if flu>0.:
		var n=step.call(flu,[.01,.4,.7])
		add.call("flu",n,"Soğuk algınlığı","Uzun süre üşüdün","Öksürük, hâlsizlik. Üşümeye devam edersen zatürreye döner","Sıcakta dinlen, sıcak iç, şurup")
	if lungs>0.:
		var n=step.call(lungs,[.0,.0,.3,.6])
		add.call("lungs",n,"Zatürre","Soğuk algınlığı ilerledi","Ateş, nefes darlığı. Öldürebilir","Antibiyotik, sıcakta uzun dinlenme")
	if poison>.05:
		var n=step.call(poison,[.05,.3,.55,.8])
		add.call("poison",n,"Gıda zehirlenmesi","Bozuk yemek, kirli su ya da zehirli mantar","Kusma, su kaybı","Temiz su iç, dinlen, aktif kömür")
	var pus=0.
	var hurt_most=0.
	for q in wounds:
		pus=maxf(pus,q.pus)
		hurt_most=maxf(hurt_most,q.depth)
	if pus>=.3:
		var n=step.call(pus,[.3,.5,.72,.9])
		add.call("pus",n,"Yara iltihabı","Kirli yara sarılmadı","Ateş ve ağrı. Kana karışırsa öldürür","Kolonya, temiz sargı, antibiyotik")
	elif hurt_most>.1:
		var n=step.call(hurt_most,[.1,.45,.75])
		add.call("wound",n,"Yara","Kesik, yanık, burkulma","Ağrı, yavaşlık","Yıka, dezenfekte et, sar")
	if health<.75:
		var n=step.call(1.-health,[.25,.45,.65,.82])
		add.call("health",n,["","Güçsüzsün","Kötü durumdasın","Çok kötüsün","Ölmek üzeresin"][n],worst if worst!="" else "Geçirdiklerin","Can azaldıkça ölüme yaklaşırsın","Nedeni gider, ye, iç, uyu")
	out.sort_custom(func(a,b):return a.level>b.level)
	return out
