extends Node3D
# Survival: one person, what they carry, and a world that remembers what was done to it.
# game.gd runs it in place of the plain walk; life/screen.gd shows it and takes the taps.
const L=preload("res://world/land.gd")
const Flyover=preload("res://world/flyover.gd")
const Genesis=preload("res://world/genesis.gd")
const Items=preload("res://life/items.gd")
const Body=preload("res://life/body.gd")
const Loot=preload("res://life/loot.gd")
const Forage=preload("res://life/forage.gd")
const Figure=preload("res://life/figure.gd")
const Motion=preload("res://life/motion.gd")
const Batch=preload("res://world/batch.gd")
const Shelter=preload("res://life/shelter.gd")
const Works=preload("res://life/works.gd")
const Stations=preload("res://life/stations.gd")
const Builds=preload("res://life/builds.gd")
const Indoors=preload("res://life/indoors.gd")
const Cars=preload("res://life/cars.gd")
const Wild=preload("res://life/wild.gd")
const Hunt=preload("res://life/hunt.gd")
const Angling=preload("res://life/angling.gd")
const Larder=preload("res://life/larder.gd")
const Undead=preload("res://life/undead.gd")
const Fight=preload("res://life/fight.gd")
const Kit=preload("res://life/kit.gd")
const Tools=preload("res://life/tools.gd")
const Skills=preload("res://life/skills.gd")
const Farm=preload("res://life/farm.gd")
const Stock=preload("res://life/stock.gd")
const Power=preload("res://life/power.gd")
const Story=preload("res://life/story.gd")
# Real seconds in a game hour.
const HOUR:=150.
# Morning of the first day of summer.
const START:=.36
# Deep in the woods, at least 600 m from any road or town. tests/check.gd keeps them honest.
# How fast time runs while resting and asleep.
const REST_PACE:=14.
const SLEEP_PACE:=70.
const SAVE_EVERY:=60.
const VERSION:=1

var game
var on:=false
# Empty: nothing is written (checks).
var file:=""
var fires=preload("res://life/fires.gd").new()
var forage=Forage.new()
var shelters=Shelter.new()
var builds=Builds.new()
# Trees, hand tools and what is made of them.
var works=Works.new()
# Houses to walk through.
var house=Indoors.new()
# Wrecks, and the few cars that can be brought back.
var cars=Cars.new()
# Animals, what is hunted and trapped with, fishing, and food put by.
var wild=Wild.new()
var hunt=Hunt.new()
var angling=Angling.new()
var larder=Larder.new()
var undead=Undead.new()
var fight=Fight.new()
var blast=preload("res://life/blast.gd").new()
# Blood on the ground, and on his own clothes 0..1.
var stains=preload("res://life/stains.gd").new()
var bloody:=0.
var drip:=0.
var kit=Kit.new()
var tools=Tools.new()
# Others who are still alive.
var folk=preload("res://life/folk.gd").new()
var havens=preload("res://life/haven.gd").new()
# Fire that got away, and what comes from outside.
var blaze=preload("res://life/blaze.gd").new()
var events=preload("res://life/events.gd").new()
var surge=preload("res://life/surge.gd").new()
var lasso=preload("res://life/lasso.gd").new()
# Beds, seeds and harvests.
var farm=Farm.new()
# Hens and sheep of one's own.
var stock=Stock.new()
# A generator and what hangs on it.
var power=Power.new()
# Tanning, charcoal, the kiln and the smith's fire.
var stations=Stations.new()
# The radio, and where it leads.
var story=Story.new()
# What the hands have learned.
var skills=Skills.new()
# The great story: what he has heard of it, and the night it began.
const Saga=preload("res://life/saga.gd")
var depths=preload("res://life/depths.gd").new()
var fate=preload("res://life/fate.gd").new()
var saga=Saga.new()
var papers=preload("res://life/papers.gd").new()
# What the days before have left behind.
var echo=preload("res://life/echo.gd").new()
var arrival=preload("res://life/arrival.gd").new()
const Person=preload("res://life/person.gd")
var person=Person.new()
var lesson=preload("res://life/lesson.gd").new()
var mind=preload("res://life/mind.gd").new()
# Everything at hand, in a world of its own.
var creative=preload("res://life/creative.gd").new()
# Hours left in the torch in hand, 0 without one, what it is, and where its flame is.
var flare:=0.
var wick:="torch"
var torch_tip:=Vector3.ZERO
var body=Body.new()
var bag=[]
var time:=START
var began:=START
var lives:=0
# Place -> {"things": what is left there, "open": the door is}.
var searched={}
# Put down on the ground: {"p","things","day"} and for a dead person "who" (outfit), "turn".
var piles=[]
var felled={}
# What a car has broken: fences, walls, bins (world/breakage.gd). Its things are known by
# their number too; raise STANDING when the chunks set other ones up.
var wrecked={}
# Walls a car has run into (world/settlement.gd).
var scars={}
const STANDING:=6
# Cells of 4 m kept free of trees and rocks (world/chunk.gd), for what stood there before
# the plants of the world were drawn anew in update 27.
var yard={}
const PLANTED:=37
var at:=Vector2.ZERO
# How high he stands there, on a deck; -INF on the ground.
var high:=-INF
# Inside something: {"kind","p","at"}, "at" being where to step out.
var home={}
# What he has seen of the world (drive/atlas.gd).
var atlas=preload("res://drive/atlas.gd").new()
# What is being done: {"do","text","secs","left","arg"}.
var doing={}
var resting:=false
# Keeping low so as not to be noticed.
var onair=preload("res://life/onair.gd").new()
var lastday=preload("res://life/lastday.gd").new()
var hush=preload("res://life/hush.gd").new()
var grip=preload("res://life/grip.gd").new()
var deeds=preload("res://life/deeds.gd").new()
var low:=false
var fainted:=false
# Why it ended, and the seconds since.
var over:=""
var since:=0.
var haste:=1.
# What can be done here, best first.
var offers=[]
var notes=[]
var dice=RandomNumberGenerator.new()
# Shelter around: crowns overhead, a wall against the wind.
var canopy:=0.
var lee:=0.
var owed:=0.
var look:=0.
var sense:=0.
var unsaved:=0.
var stumble:=0.
var heaps={}

const Keeper=preload("res://life/keeper.gd")
var keeper=Keeper.new()
var shelf=preload("res://life/shelf.gd").new()
# Above 0: the next one begins in a new world with this seed.
var next_seed:=0

func setup(to):
	game=to
	keeper.setup(self)
	shelf.setup(self)
	game.scene.outdated=keeper.outdated
	add_child(fires)
	fires.setup(game)
	add_child(forage)
	forage.setup(game)
	forage.burnt=blaze.burnt
	add_child(shelters)
	shelters.setup(game)
	add_child(works)
	works.setup(self)
	add_child(builds)
	builds.setup(self)
	add_child(house)
	house.setup(self)
	add_child(cars)
	cars.setup(self)
	for part in [wild,hunt,lasso,angling,larder,undead,havens,folk,farm,stock,power,story,stations,blaze,events,surge,arrival]:
		add_child(part)
		part.setup(self)
	fight.setup(self)
	blast.setup(self)
	add_child(blast)
	stains.setup(self)
	add_child(stains)
	hush.setup(self)
	grip.setup(self)
	deeds.setup(self)
	onair.setup(self)
	lastday.setup(self)
	kit.setup(self)
	tools.setup(self)
	skills.setup(self)
	person.setup(self)
	lesson.setup(self)
	saga.setup(self)
	papers.setup(self)
	add_child(echo)
	echo.setup(self)
	add_child(depths)
	depths.setup(self)
	add_child(fate)
	fate.setup(self)
	mind.setup(self)
	creative.setup(self)
	dice.randomize()
	if DisplayServer.get_name()!="headless":file="user://life.save"

# Shown once, too small to see, while the menu covers it: see game.warm_up().
func warm(aim:Vector3):
	for kind in cars.Makes.KINDS:game.car.ready_shape(kind)
	fires.start(Vector2(aim.x,aim.z),1.)
	fires.nodes[0].scale=Vector3.ONE*.001
	forage.show()
	for m in forage.plants+forage.fruits:
		if m==null:continue
		m.set_instance_transform(0,Transform3D(Basis().scaled(Vector3.ONE*.001),aim))
		m.visible_instance_count=1
	works.warm(aim)
	builds.warm(aim)
	for part in [wild,hunt,lasso,angling,undead,power,blaze,events,blast,stains]:part.warm(aim)

func cool():
	builds.cool()
	for part in [wild,hunt,lasso,angling,undead,power,blaze,events,blast,stains]:part.cool()
	if on:
		wild.show()
		hunt.show()
		undead.show()
		return
	fires.clear()
	forage.hide()
	works.cool()

# Something to see by at night: a fire at hand, a torch, the flashlight.
func lamplit()->bool:
	return kit.sight()!=Kit.PLAIN or flare>0. or game.has_lamp() and game.lights.torch or fires.nearest(here(),3.2,true)>=0 or power.lamp_near(here(),7.)

# How loud the nearest fire is, 0..1.
func fire_near()->float:
	if not on:return 0.
	var k=fires.nearest(here(),16.,true)
	return 0. if k<0 else clampf(fires.list[k].heat,.2,1.)*(1.-smoothstep(1.5,16.,fires.list[k].p.distance_to(here())))

func crouch(down:bool):
	low=down and home.is_empty() and not swimming and not driving() and not body.asleep

# Behind walls, out of sight. A lean-to is open: who lies in it is seen.
func hidden()->bool:
	return driving() or on and not home.is_empty() and not home.kind in ["lean","tower"]

func in_lean()->bool:
	return home.get("kind","")=="lean"

# A roof overhead and walls around: a storm does not reach him.
func sheltered()->bool:
	return hidden() or house.inside or driving()

func driving()->bool:
	return on and cars.driving!=null

# The lean-to one is in: its row, or empty.
func roof()->Dictionary:
	if not in_lean():return {}
	var k=shelters.nearest(home.p,1.)
	return {} if k<0 else shelters.list[k]

func has(id:String)->bool:
	return Items.count(bag,id)>0

func say(text:String,seconds:=4.):
	for n in notes:
		if n[0]==text:
			n[1]=seconds
			return
	notes.append([text,seconds])
	if notes.size()>4:notes.pop_front()

# --- Beginning and end ------------------------------------------------------------------

# fresh: someone new, in the same world. Returns where they stand.
func enter(fresh:bool)->Vector2:
	var saved={}
	# Chosen just now; loading the old life would forget it.
	var who=person.pack()
	doing={}
	resting=false
	fainted=false
	on_bunk=false
	high=-INF
	builds.leave_off()
	haste=1.
	notes.clear()
	if not on:
		blank()
		if creative.ride!="":time=game.climate.time
		elif next_seed>0:
			# The old world stays on the shelf.
			shelf.store("creative" if creative.on else "life")
			game.inhabit(next_seed)
		else:
			saved=read()
			if not saved.is_empty():game.inhabit(saved.get("seed",Genesis.HOME))
	next_seed=0
	on=true
	if not saved.is_empty():unpack(saved)
	if fresh or lives==0 or over==Story.GONE:
		person.unpack(who)
		create()
	elif over!="":revive()
	arrival.wanted=false
	arrival.place(arrival.houses)
	since=0.
	owed=0.
	unsaved=0.
	forage.show()
	forage.seen=Vector2(1e9,1e9)
	redraw_heaps()
	works.show()
	wild.show()
	hunt.show()
	undead.show()
	undead.clock=0.
	swimming=false
	under=0.
	echo.begin()
	game.walker.room=house
	game.walker.extra.assign(builds.discs(at)+cars.discs(at)+short(larder.discs(),1.5)+story.discs(at))
	return at

# A world nobody has been in yet.
func blank():
	time=START
	lives=0
	over=""
	fell=Vector2.INF
	fires.clear()
	forage.taken={}
	searched={}
	piles=[]
	felled={}
	wrecked={}
	scars={}
	yard={}
	keeper.clear()
	home={}
	flare=0.
	shelters.clear()
	works.clear()
	lastday.clear()
	onair.clear()
	builds.clear()
	house.clear()
	grip.clear()
	cars.clear()
	depths.clear()
	fate.clear()
	for part in [wild,hunt,lasso,angling,larder,undead,havens,folk,blaze,events,surge,fight,kit,skills,lesson,mind,stock,power,story,stations,saga,arrival]:part.clear()
	arrival.houses=[]
	saga.eden={}
	upstairs=-1

# No thread of this life asks about the land any more (game.gd, inhabit).
func still():
	for part in [wild,folk,havens]:part.errand.end()
	undead.finish_tasks()
	story.settle()
	saga.give_up()
	if not on:house.drop()

func leave():
	if not on:return
	saga.give_up()
	save()
	on=false
	echo.clear()
	person.clear()
	haste=1.
	home={}
	depths.clear()
	fate.clear()
	fires.clear()
	shelters.clear()
	forage.hide()
	works.clear()
	lastday.clear()
	onair.clear()
	builds.clear()
	house.clear()
	grip.clear()
	cars.leave()
	creative.finish()
	for part in [wild,hunt,lasso,angling,larder,undead,havens,folk,blaze,events,surge,fight,kit,stock,power,story,arrival,stains]:part.clear()
	swimming=false
	game.walker.reach=.5
	game.walker.swims=false
	game.walker.room=null
	works.hide()
	for h in heaps.values():h.queue_free()
	heaps.clear()

func create():
	if lives>0:
		if over!=Story.GONE:bury()
		# The world goes on without them; the next one wakes some morning.
		time=ceilf(time)+START
	lives+=1
	over=""
	atlas.clear()
	home={}
	began=snappedf(time,.0001)
	body=Body.new(dice.randi())
	# Nothing at all but what is worn.
	bag=[]
	hunt.arm=""
	stains.clear()
	bloody=0.
	red_tyres.fill(0.)
	numb=0.
	flare=0.
	works.cuts={}
	fight.clear()
	blast.clear()
	skills.clear()
	mind.clear()
	lesson.clear()
	person.begin(body,skills)
	known()
	story.fresh()
	saga.clear()
	depths.clear()
	fate.clear()
	deeds.fresh()
	lastday.fresh()
	onair.clear()
	arrival.clear()
	undead.list=[]
	undead.coming=[]
	undead.siege_day=-1.
	undead.clock=0.
	dressed()
	person.tint(body.worn)
	fell=Vector2.INF
	if creative.on:
		at=creative.first()
		say("Yaratıcı mod: sağ üstteki değnekle her şeye ulaşırsın" if creative.ride=="" else "Durunca inebilirsin, her şey değnekte",9.)
		return
	if arrival.wanted and arrival.begin():return
	at=arrival.clearing()
	say("Ormanda uyandın. Üstündekilerden başka hiçbir şeyin yok.",8.)

# Clothes for the season wherever he wears none.
func dressed():
	for id in season_wear(time):
		var slot=Items.DEF[id].slot
		if body.worn.get(slot)==null:body.worn[slot]=Items.make(id)

func season_wear(day:float)->Array:
	var mean=game.climate.mean_air(day)
	if mean<5.:return ["sweater","parka","thermal","boots","beanie","gloves"]
	if mean<14.:return ["shirt","jacket","jeans","boots"]
	return ["tee","jeans","sneakers"]

# What the one on the page before a new life has on.
func first_clothes()->Dictionary:
	var out={}
	var trade=person.JOBS[person.job][3]
	for slot in trade:out[slot]=Items.make(trade[slot][0],1,{"tint":trade[slot][1]} if trade[slot][1]!="" else {})
	for id in ["tee","jeans","sneakers"]:
		var slot=Items.DEF[id].slot
		if out.get(slot)==null:out[slot]=Items.make(id)
	person.tint(out)
	return out

# Death is not the end of him: the same person comes round the next morning, weak, with
# everything he has learned and what he wears. His bag lies where he fell.
var fell:=Vector2.INF
func revive():
	var morning=floorf(time)+START
	time=morning if morning-time>.15 else morning+1.
	over=""
	home={}
	var old=body
	body=Body.new(dice.randi())
	body.limit=old.limit
	known()
	body.worn=old.worn
	for slot in body.worn:
		if body.worn[slot]!=null and body.worn[slot].has("wet"):body.worn[slot].wet=0.
	body.health=.6
	body.food=900.
	body.protein=maxf(.45,old.protein)
	body.vitamin=maxf(.45,old.vitamin)
	body.kilo=old.kilo
	body.water=.8
	body.tired=.25
	mind.shaken()
	dressed()
	var killed=fight.killed
	fight.clear()
	blast.clear()
	fight.killed=killed
	hunt.arm=""
	numb=0.
	flare=0.
	undead.list=[]
	undead.coming=[]
	undead.siege_day=-1.
	undead.clock=0.
	deeds.revived()
	var base=lair(at)
	at=base if base!=Vector2.INF else aside(at)
	var where="Barınağında kendine geldin" if base!=Vector2.INF else "Kendine geldin"
	say(where+(". Eşyaların düştüğün yerde" if fell!=Vector2.INF else ". Halsizsin"),9.)

# The nearest bed or shelter of his own, INF without one.
func lair(from:Vector2)->Vector2:
	var best=Vector2.INF
	for k in builds.pieces:
		var q=builds.pieces[k]
		if not q.kind in Builds.BEDS or q.n<Builds.steps(q.kind):continue
		var p=q.get("door",Builds.middle(k))
		if p.distance_to(from)<best.distance_to(from):best=p
	if best!=Vector2.INF:return best
	for q in shelters.list:
		if q.p.distance_to(from)<best.distance_to(from):best=q.p
	return best

# Dry open land a few minutes from where he fell, away from houses.
func aside(from:Vector2)->Vector2:
	for ring in 12:
		for k in 16:
			var p=from+Vector2.from_angle(TAU*(k+.5*(ring%2))/16.)*(170.+60.*ring)
			if L.drive_dist(p)<8. or L.slope(p).length()>.45:continue
			var town=L.nearest_node(p)
			if not town.is_empty() and p.distance_to(town.p)<town.radius+70.:continue
			return p
	var best=L.camps[0]
	for p in L.camps:
		if p.distance_to(from)<best.distance_to(from):best=p
	return best

# What a person leaves behind: the body and all it had.
func bury():
	var things=bag.duplicate()
	for slot in body.worn:things.append(body.worn[slot])
	piles.append({"p":at,"y":snappedf(house.height,.01),"things":things,"day":snappedf(time,.001),"who":Items.outfit(body.worn),"turn":game.walker.heading})
	bag=[]

func drop_bag():
	if bag.is_empty():return
	fell=at.snappedf(.01)
	piles.append({"p":fell,"y":snappedf(house.height,.01),"things":bag.duplicate(),"day":snappedf(time,.001)})
	bag=[]

func die(cause:String):
	if over!="":return
	if creative.god():
		creative.guard()
		return
	over=cause
	since=0.
	deeds.died()
	if depths.below:depths.go_up()
	angling.stop()
	hunt.arm=""
	stop()
	haste=1.
	flare=0.
	if driving():game.change_seat(false)
	if not home.is_empty():step_out()
	at=game.walker.hero.p
	game.walker.motion.stance="fall"
	if swimming:
		# The water gives him back at the nearest shore.
		at=ashore(at)
		swimming=false
	drop_bag()
	redraw_heaps()
	save()

# Leaves this coast alive: the end of a life, but not a death.
func depart(how:String):
	if over!="":return
	over=how
	since=0.
	stop()
	hunt.arm=""
	haste=1.
	flare=0.
	at=game.walker.hero.p
	bag=[]
	save()

# How long this one has lasted.
func lasted()->String:
	var hours=int((time-began)*24.)
	return "%d gün %d saat"%[hours/24,hours%24] if hours>=24 else "%d saat"%hours

# --- Saving -----------------------------------------------------------------------------

func pack()->Dictionary:
	forage.prune()
	keeper.look_around()
	var own=keeper.pack()
	own.merge({"version":VERSION,"time":time,"began":began,"lives":lives,"over":over,"at":at,"high":high,"home":home,"body":body.pack(),"bag":bag,
		"fires":fires.list.filter(func(f):return not f.has("camp")),"folk":folk.pack(),"kit":kit.pack(),"blaze":blaze.pack(),"events":events.pack(),"surge":surge.pack(),"taken":forage.taken,"searched":searched,"piles":piles,"felled":felled,"wrecked":wrecked,"scars":scars,"standing":STANDING,"yard":yard,"planted":PLANTED,
		"shelters":shelters.list,"cuts":works.cuts,"stripped":works.stripped,"flare":flare,"wick":wick,
		"builds":builds.pack(),"chipped":works.chipped,"cars":cars.pack(),"wild":wild.pack(),"hunt":hunt.pack(),"lasso":lasso.pack(),"deeds":deeds.pack(),"lastday":lastday.pack(),"onair":onair.pack(),"larder":larder.pack(),"stock":stock.pack(),"undead":undead.pack(),"stains":stains.pack(),"bloody":snappedf(bloody,.01),"killed":fight.killed,"skills":skills.pack(),"mind":mind.pack(),"creative":creative.pack(),"person":person.pack(),"lesson":lesson.pack(),"story":story.pack(),"depths":depths.pack(),"fate":fate.pack(),"saga":saga.pack(),"arrival":arrival.pack(),"map":atlas.pack(),"fell":fell,"numb":snappedf(numb,.01),"doors":house.doors,"fits":house.fits,"looked":house.sight.known,"floor":house.floor_ if house.inside else -1})
	return own

func unpack(from:Dictionary):
	time=from.time
	began=from.began
	lives=from.lives
	over=from.over
	at=from.at
	high=from.get("high",-INF)
	home=from.get("home",{})
	body=Body.new()
	body.unpack(from.body)
	bag=from.bag
	fires.load_from(from.fires)
	forage.taken=from.taken
	searched=from.searched
	piles=from.piles
	felled=from.felled
	wrecked=from.get("wrecked",{}) if from.get("standing",0)==STANDING else {}
	scars=from.get("scars",{})
	shelters.load_from(from.get("shelters",[]))
	works.cuts=from.get("cuts",{})
	works.stripped=from.get("stripped",{})
	flare=from.get("flare",0.)
	wick=from.get("wick","torch")
	builds.unpack(from.get("builds",{}))
	works.chipped=from.get("chipped",{})
	yard=from.get("yard",{})
	if from.get("planted",0)<PLANTED:
		# Trees and rocks are known by their number, and those have changed.
		felled={}
		works.cuts={}
		works.stripped={}
		works.chipped={}
	house.doors=from.get("doors",{})
	house.fits=from.get("fits",{})
	house.sight.known=from.get("looked",{})
	cars.unpack(from.get("cars",{}))
	wild.unpack(from.get("wild",{}))
	hunt.unpack(from.get("hunt",{}))
	lasso.unpack(from.get("lasso",{}))
	larder.unpack(from.get("larder",{}))
	stock.unpack(from.get("stock",{}))
	undead.unpack(from.get("undead",{}))
	stains.unpack(from.get("stains",{}))
	bloody=from.get("bloody",0.)
	fight.killed=from.get("killed",0)
	skills.unpack(from.get("skills",{}))
	if from.has("skills") and not from.skills.has("made"):credit()
	person.unpack(from.get("person",{}))
	folk.unpack(from.get("folk",{}))
	kit.unpack(from.get("kit",{}))
	blaze.unpack(from.get("blaze",{}))
	events.unpack(from.get("events",{}))
	surge.unpack(from.get("surge",{}))
	known()
	mind.unpack(from.get("mind",{}))
	creative.unpack(from.get("creative",{}))
	creative.apply()
	lesson.unpack(from.get("lesson",-1))
	story.unpack(from.get("story",{}))
	saga.unpack(from.get("saga",{}))
	depths.unpack(from.get("depths",{}))
	fate.unpack(from.get("fate",{}))
	arrival.unpack(from.get("arrival",{}))
	lastday.unpack(from.get("lastday",{}),searched)
	onair.unpack(from.get("onair",{}))
	deeds.unpack(from.get("deeds",{}))
	deeds.remember()
	fell=from.get("fell",Vector2.INF)
	atlas.unpack(from.get("map",{}))
	if not from.has("map"):remember()
	numb=from.get("numb",0.)
	upstairs=from.get("floor",-1)
	keeper.unpack(from)

# A life from before there was a map still knows where its own things stand.
func remember():
	for p in shelters.list.map(func(q):return q.p)+builds.pieces.keys().map(func(k):return Builds.middle(k))+cars.list.map(func(c):return c.p)+[fell]:
		if p!=Vector2.INF:atlas.reveal(p,45.)

# The storey a loaded game goes on in, -1 for outdoors. Once the world around stands.
var upstairs:=-1
func go_in(p:Vector2):
	if depths.resume():
		upstairs=-1
		return
	if upstairs>=0 and home.is_empty():house.resume(p,upstairs)
	upstairs=-1

# Written beside the old file first, so a crash leaves one of them whole.
# aside: the file is written by a worker while the game goes on; only gathering what goes
# into it takes the frame's time.
var writing:=-1
func save(aside:=false):
	unsaved=0.
	if not on or path()=="":return
	written()
	var to=path()
	if over=="":at=home.at if not home.is_empty() else (bed_from if on_bunk else game.walker.hero.p)
	high=game.walker.feet if home.is_empty() and game.walker.active and game.walker.on_deck() else -INF
	var data=var_to_bytes(pack())
	if aside:writing=WorkerThreadPool.add_task(put_down.bind(to,data),false,"save")
	else:put_down(to,data)

# Until the last one is on the disk nobody reads, replaces or deletes it.
func written():
	if writing<0:return
	WorkerThreadPool.wait_for_task_completion(writing)
	writing=-1

func _exit_tree():written()

static func put_down(to:String,data:PackedByteArray):
	var f=FileAccess.open(to+".new",FileAccess.WRITE)
	if f==null:return
	# Its own checksum first: a file cut short is then never taken for a life.
	f.store_buffer(digest(data))
	f.store_buffer(data)
	f.close()
	var dir=DirAccess.open(to.get_base_dir())
	if dir==null:return
	if dir.file_exists(to.get_file()):dir.rename(to.get_file(),to.get_file()+".old")
	dir.rename(to.get_file()+".new",to.get_file())

static func digest(data:PackedByteArray)->PackedByteArray:
	var h=HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(data)
	return h.finish()

# Where this world is kept: the creative one has a file of its own.
func path()->String:
	if creative.ride!="":return ""
	return file if not creative.on or file=="" else creative.file_of(file)

func read(from:=path())->Dictionary:
	written()
	if from=="":return {}
	for name in [from,from+".old"]:
		if not FileAccess.file_exists(name):continue
		var raw=FileAccess.get_file_as_bytes(name)
		if raw.size()<40 or digest(raw.slice(32))!=raw.slice(0,32):continue
		var data=bytes_to_var(raw.slice(32))
		if data is Dictionary and data.get("version",0)==VERSION and data.has_all(["time","began","lives","over","at","body","bag","fires","taken","searched","piles","felled"]):return data
	return {}

# The seed of a saved world, 0 without one.
func seed_in(path:String)->int:
	var saved=read(path) if path!="" else {}
	return 0 if saved.is_empty() else saved.get("seed",Genesis.HOME)

# For the menu: "" without a living character, else how long it has lasted.
# peek: its world, and where he is; empty without one.
var peek:={}
func waiting()->String:
	var saved=read(file)
	peek={}
	if saved.is_empty() or saved.over==Story.GONE:return ""
	peek={"seed":saved.get("seed",Genesis.HOME),"at":saved.at,"yard":saved.get("yard",{}),"made":saved.get("made",0),"houses":saved.get("arrival",{}).get("houses",[])}
	return "%s %d. gün"%[game.climate.SEASONS[game.climate.season_of(saved.time)],int(fmod(fposmod(saved.time,32.),8.))+1]

# --- What is around ---------------------------------------------------------------------

func here()->Vector2:
	if cars.driving!=null:return game.sim.p
	return game.walker.hero.p if home.is_empty() else home.p

# How far something keeps the rain off a place: a roof of his own, or a road that runs over it.
# from: how high it lies there, if not on the ground.
func cover(p:Vector2,from:=-INF)->float:
	var own=builds.cover_at(p)
	if own>.95 or Flyover.roof(p,-INF)==INF:return own
	return maxf(own,.95) if Flyover.roof(p,(L.y(p) if from==-INF else from)+2.)<INF else own

# Whether no rain comes down there on the picture: under what he built, and over the rooms
# of the house he is in, up to the top of the walls behind.
func keeps_off(q:Vector2)->bool:
	if house.inside:
		var o=house.to_own(q).abs()
		if o.x<house.s.w*.5 and o.y<house.s.d*.5:return true
		o=house.to_own(q+Vector2(0,2.6)).abs()
		if o.x<house.s.w*.5 and o.y<house.s.d*.5:return true
	return builds.cover_at(q)>.5

func overhead()->float:
	if up_high():return 0.
	if driving():return cover(here(),game.sim.stand())
	return cover(here(),game.walker.feet if home.is_empty() and game.walker.active else -INF)

func around()->Dictionary:
	var c=game.climate
	var w=game.weather
	var e=Body.calm()
	e.air=c.air_at(game.felt_chill)
	e.wind=clampf(.1+.22*absf(w.wind.x)+.5*w.gust+.45*w.shove.length(),0.,1.6)*(1.-.45*canopy)*(1.-.5*lee)
	e.rain=w.rain*(1.-.4*canopy)
	e.snow=w.snowfall*(1.-.3*canopy)
	e.sun=clampf(c.sun*1.5,0.,1.)*(1.-.9*c.cloud)*(1.-.75*canopy)
	e.fire=fires.warmth(here())+blaze.warmth(here())
	# Nobody sits closer than is pleasant, unless there are clothes to dry.
	if body.asleep or resting:e.fire=minf(e.fire,maxf(0.,28.-7.*body.warmth()-e.air)+12.*body.wetness())
	# Bare ground draws the warmth out of a sleeper.
	if body.asleep and not sheltered() and not on_bunk:e.air-=2.5*(1.-roof().get("bed",0.))*(.4 if has("blanket") else 1.)
	# Between walls of one's own, and under one's own roof.
	var over_me=overhead()
	var walls=builds.room_at(here())
	e.rain*=1.-over_me
	e.snow*=1.-over_me
	e.sun*=1.-over_me
	if not walls.is_empty():
		e.wind*=1.-.97*walls.closed*(.35+.65*walls.roofed)
		# Thick walls lag behind the day outside.
		e.air=lerpf(e.air,c.mean_air(c.time)-(game.felt_chill-c.MIDDLE)/c.DEGREE,.4*walls.closed*walls.roofed)+builds.warmth(here())
	if house.inside:
		e.rain=0.
		e.snow=0.
		e.sun=0.
		e.shelter=.82 if house.drafty() else 1.
		e.air=lerpf(e.air,c.mean_air(c.time)-(game.felt_chill-c.MIDDLE)/c.DEGREE+3.,.45 if house.drafty() else ROOM.house[1])+builds.warmth(here())
		# The earth keeps the same coolness all the year.
		if kit.buried():e.air=lerpf(e.air,13.,.8) if not depths.below else 18.
	if up_high():e.wind=minf(1.6,e.wind*1.5+.1)
	if swimming or wet_to>.05 and home.is_empty():
		e.deep=.92 if swimming else .75*clampf(wet_to/1.4,0.,1.)
		e.sea=water_warmth()
	if in_lean():
		var over_it=roof()
		e.shelter=.86*over_it.get("cover",0.)
		# It throws the fire's heat back.
		e.fire*=1.+.35*over_it.get("cover",0.)
		e.sun*=.4
	elif driving() or not home.is_empty() and not up_high():
		var room=ROOM.car if driving() else ROOM.get(home.kind,ROOM.house)
		e.shelter=room[0]
		e.air=lerpf(e.air,c.mean_air(c.time)-(game.felt_chill-c.MIDDLE)/c.DEGREE+3.,room[1])
		e.sun=0.
		# The heater lives off the hot engine.
		if driving() and cars.driving.on:e.air=lerpf(e.air,maxf(e.air,21.),smoothstep(45.,80.,cars.driving.heat))
	if body.asleep and has("blanket"):e.cover=Items.DEF.blanket.clo
	return e

# Shelter, how little it follows the weather, how good a bed it is.
# Searched from outside; nobody fits into them.
const SMALL:=["bin","boat","luggage","army_box","vending","toolbox"]
const ROOM:={"house":[1.,.75,.9],"car":[.92,.2,.4],"van":[.94,.3,.72],"tent":[.8,.15,.5],"hut":[.95,.5,.5]}

func bed()->float:
	if in_lean():return minf(.9,.14+.46*roof().get("bed",0.)+(.25 if has("blanket") else 0.)+(.12 if fires.warmth(here())>4. else 0.))
	if hidden():return ROOM.get(home.kind,ROOM.house)[2]
	if on_bunk and house.inside:return minf(1.,soft_bed+(.05 if has("blanket") else 0.))
	if house.inside:return .45+(.2 if has("blanket") else 0.)
	if on_bunk:return minf(1.,soft_bed+(.18 if has("blanket") else 0.)+(.12 if builds.warmth(here())+fires.warmth(here())>4. else 0.))
	return (.3 if has("blanket") else 0.)+(.15 if fires.warmth(here())>4. else 0.)

func watts()->float:
	if body.asleep:return Body.ASLEEP
	if driving():return 150.
	if not doing.is_empty():return doing.watts if doing.has("watts") else 170. if doing.do in ["eat","drink","wear","off","wrap","clean","wash","dose"] else 230.
	if resting:return Body.REST
	if swimming:return 560. if game.walker.going>.2 else 330.
	if angling.stage!="":return 420. if angling.stage=="fight" else Body.STAND
	var v=game.walker.going
	if v<.2:return Body.STAND
	var effort=lerpf(Body.STAND,290.,minf(1.,v/2.3)) if v<2.9 else 820.*minf(1.1,v/5.2)
	return effort*(1.+1.4*clampf(game.walker.climb,0.,.8)+.5*game.walker.sunk+.35*load_share()+.3*Items.burden(bag))

# Body and hands follow from who he is.
func known():
	person.shape(body)
	body.whole=creative.god()
	skills.eager=person.k("learn")

func room()->float:
	var back=body.worn.get("back")
	return (Items.POCKETS+(Items.DEF[back.id].room if back!=null else 0.))*person.k("carry")*body.power()

# 0 when light, 1 at what can just be carried.
func load_share()->float:
	if creative.light():return 0.
	return clampf((Items.stowed(bag)/room()-.55)/.6,0.,1.)

func fits(item:Dictionary)->bool:
	if creative.light():return true
	var most=Items.DEF[item.id].get("bulky",0)
	if most>0:return Items.count(bag,item.id)+item.n<=most
	return Items.stowed(bag)+Items.weight([item])<=room()*1.2

func gain(item:Dictionary)->bool:
	if not fits(item):
		say("Çantan dolu")
		return false
	Items.put(bag,item)
	return true

# Crowns overhead and walls to the side, looked at once a second.
func look_around():
	var p=here()
	canopy=0.
	lee=0.
	var c=game.climate
	var k=Vector2i(floori(p.x/64.),floori(p.y/64.))
	for dx in range(-1,2):
		for dy in range(-1,2):
			var entry=game.scene.chunks.get(k+Vector2i(dx,dy))
			if entry==null or game.scene.distance_to(k+Vector2i(dx,dy),p)>6.:continue
			for i in entry.trees.size():
				var t=entry.trees[i]
				var d=t[0].distance_squared_to(p)
				if d>16. or entry.down.has(i):continue
				var cover=(1. if t[5]==0 else (1.-.85*c.bare if t[5]==1 else .05))*(1.-smoothstep(1.5,4.,sqrt(d)))
				canopy=maxf(canopy,cover)
			for q in entry.places:
				if q[0]=="bin":continue
				for disc in q[2]:
					if Vector2(disc.x,disc.y).distance_to(p)<disc.z+2.2:lee=1.

static func key_of(place:Array)->Vector2i:
	return Vector2i(roundi(place[1].x*2.),roundi(place[1].y*2.))

func place_at_hand(p:Vector2,reach:=1.05)->Array:
	var best=[]
	for k in game.scene.chunks:
		if game.scene.distance_to(k,p)>14.:continue
		for q in game.scene.chunks[k].places:
			if q[1].distance_squared_to(p)>420.:continue
			for disc in q[2]:
				var d=Vector2(disc.x,disc.y).distance_to(p)-disc.z
				if d<reach:
					reach=d
					best=q
	return best

func pile_at_hand(p:Vector2)->int:
	var best=-1
	var reach=1.5
	for k in piles.size():
		var d=piles[k].p.distance_to(p)
		if absf(piles[k].get("y",0.)-house.height)>.8:continue
		if d<reach and not piles[k].things.is_empty():
			reach=d
			best=k
	return best

# "" when there is none in reach, else "fresh", "salt" or "ice".
func water_at_hand(p:Vector2)->String:
	if L.dist(p)>1.5:return ""
	if L.salty(p):return "salt"
	return "ice" if game.felt_chill>game.climate.ice else "fresh"

# --- In the water -----------------------------------------------------------------------

const SWIM_AT:=1.3
var swimming:=false
# How deep he stands, metres.
var wet_to:=0.
# How far the cold has taken the strength out of arms and legs, 0..1, and the seconds
# he has been going under.
var numb:=0.
var under:=0.
var warned:=0.

# The bottom falls away about a hand's breadth a step.
static func depth_at(p:Vector2)->float:
	return maxf(0.,-(L.drive_dist(p)+.35))*.17

func frozen(p:Vector2)->bool:
	return game.felt_chill>game.climate.ice and not L.salty(p)

# Water follows the seasons slowly and hardly the hour.
func water_warmth()->float:
	var c=game.climate
	var warm=(c.mean_air(time)+c.mean_air(time-3.))*.5-(game.felt_chill-c.MIDDLE)/c.DEGREE*.6
	return clampf(warm+(2. if L.salty(here()) else 0.),1.,25.)

func wade(dt:float):
	var walker=game.walker
	walker.reach=1e6
	if not home.is_empty() or house.inside or on_bunk:
		wet_to=0.
		walker.swims=false
		return
	var p=walker.hero.p
	var before=wet_to
	wet_to=0. if game.walker.on_deck() or frozen(p) else depth_at(p)
	if swimming!=(wet_to>(SWIM_AT-.12 if swimming else SWIM_AT)):
		stop()
		swimming=not swimming
		walker.motion.stance=idle_stance()
		game.fx.play_sound("splash",.6,.8)
		if swimming:go_under()
	walker.swims=swimming
	warned-=dt
	if wet_to>.75 and before<=.75 and warned<=0.:
		warned=20.
		say("Derinleşiyor. Yüzersen kibrit, kâğıt ve kuru ot ıslanır",5.)
	if wet_to>0. or before>0.:
		walker.lift=-minf(wet_to,1.12) if not swimming else -.2-.12*(1.-smoothstep(0.,.3,body.breath))
		for slot in body.worn:
			var from={"feet":.02,"legs":.2,"hands":.95,"top":.95,"coat":.8,"neck":1.25,"face":9.,"hat":9.,"back":1.1}[slot]
			if wet_to>from:body.worn[slot].wet=minf(1.,body.worn[slot].get("wet",0.)+dt*.35)
		if wet_to>.9:body.skin=1.
	elif walker.mired>.3 and walker.going>.3 and body.worn.has("feet"):
		# Marsh water comes in over the boots.
		var shoes=body.worn.feet
		if shoes.get("wet",0.)<.7:shoes.wet=minf(.7,shoes.get("wet",0.)+dt*.03*walker.mired)
	if not swimming:
		numb=maxf(0.,numb-dt*haste/HOUR*1.6)
		under=0.

# Out of his depth: what the water spoils, and what no swimmer holds.
func go_under():
	if flare>0.:works.torch(false)
	if Items.burden(bag)>0.:put_down_logs()
	hunt.arm=""
	var lost=false
	for i in bag.duplicate():
		if i.id in ["matches","paper","grass"]:
			for k in i.n:remove(i)
			lost=true
	if lost:say("Kibrit ve kuru otların ıslandı, işe yaramaz",6.)
	elif water_warmth()<12.:say("Su buz gibi! Çabuk kıyıya",5.)

func ashore(p:Vector2)->Vector2:
	for k in 60:
		if L.drive_dist(p)>.4:break
		p+=L.shore_normal(p)*maxf(.5,-L.dist(p)*.5)
	return p

# How fast through water: wading is slow, swimming slower.
func stroke()->float:
	if swimming:return .43*(1.-.45*numb)*(1.-.3*smoothstep(8.,20.,Items.weight(bag)))
	return 1.-.55*smoothstep(.1,1.2,wet_to)

# Breath and strength while swimming, in real seconds. Cold water takes them in minutes,
# and a full bag drags him down.
func struggle(dt:float):
	var heavy=smoothstep(5.,18.,Items.weight(bag))
	var moving=game.walker.going>.2
	numb=minf(1.,numb+dt/45.*clampf((17.-water_warmth())/14.,0.,1.2))
	var most=body.lung_room()*(1.-numb)
	body.breath=clampf(body.breath-dt*(1./130. if moving else 1./320.)*(1.+2.2*heavy)*(1.+.8*body.tired_out()),0.,most)
	body.tired=minf(2.,body.tired+dt*.0006)
	if body.breath>.02:
		under=maxf(0.,under-dt)
		if body.breath<.25:say("Gücün tükeniyor, kıyıya yüz",2.)
		return
	under+=dt
	say("Boğuluyorsun!",1.)
	body.health-=dt/16.
	if body.health<=0.:
		body.health=0.
		body.dead="Boğulma"
		die("Boğulma")

# --- What can be done here --------------------------------------------------------------

func offer(what:String,text:String,name:="",arg=null)->Dictionary:
	return {"do":what,"text":text,"name":name,"arg":arg}

func find_offers()->Array:
	var out=[]
	if over!="" or body.asleep:return out
	if up_high():return [offer("out","İN","Kule")]
	if swimming or angling.stage!="":return out
	if builds.placing!="":return builds.offers(here())
	if in_lean():
		var near_fire=fires.nearest(here(),2.9)
		if near_fire>=0:out.append_array(fire_offers(near_fire))
		if body.tired>.3:out.push_front(offer("sleep","UYU","Barınak"))
		out.append(offer("rest","DİNLEN","Barınak"))
		out.append(offer("out","ÇIK","Barınak"))
		return out
	if not home.is_empty():
		out.append(offer("out","ÇIK","Kulübe" if home.kind=="hut" else ("Minibüs" if home.kind_of=="van" else Loot.of(home.kind_of)[0])))
		if home.kind=="hut":out.append(offer("rest","DİNLEN","Kulübe"))
		var kept=searched.get(home.key)
		if kept!=null and not kept.things.is_empty():out.append(offer("look","BAK","%d eşya"%kept.things.size(),kept.things))
		return out
	var p=game.walker.hero.p
	if wet_to>.3:return water_offers(p)
	if depths.below:return depths.offers(p)
	if house.inside:
		out=depths.offers(p)+house.offers(p)
		out.append_array(builds.indoor_offers(p))
		var heap=pile_at_hand(p)
		if heap>=0:out.append(offer("look","BAK","Ceset" if piles[heap].has("who") else "Yerdekiler",piles[heap].things))
		dead_offers(p,out)
		return out
	var f=forage.at_hand(p)
	if not f.is_empty():
		if f[0]==Forage.SPRING:
			out.append(offer("drink","İÇ","Pınar","spring"))
			if vessel() or Items.count(bag,"dirty_water")>0 or room_in_bucket():out.append(offer("fill","DOLDUR","Şişe","spring"))
		else:out.append(offer("pick","TOPLA",Forage.WHAT[f[0]].name,f))
	out.append_array(blaze.offers(p))
	out.append_array(folk.offers(p))
	out.append_array(events.offers(p))
	out.append_array(story.offers(p))
	out.append_array(papers.offers(p))
	out.append_array(echo.offers(p))
	out.append_array(lasso.offers(p))
	out.append_array(hunt.offers(p))
	out.append_array(house.offers(p))
	var hearth=fires.nearest(p,1.9)
	if hearth>=0:out.append_array(fire_offers(hearth))
	out.append_array(stations.offers(p))
	out.append_array(larder.offers(p))
	out.append_array(power.offers(p))
	out.append_array(stock.offers(p))
	out.append_array(farm.offers(p))
	out.append_array(builds.offers(p))
	out.append_array(works.shelter_offers(p))
	var heap=pile_at_hand(p)
	if heap>=0:
		var things=piles[heap].things
		if Items.count(things,"log")>0 and Items.count(bag,"log")<2:out.append(offer("haul","OMUZLA","Tomruk",things))
		if things.size()>1 or things[0].id!="log":out.append(offer("look","BAK","Ceset" if piles[heap].has("who") else "Yerdekiler",things))
	dead_offers(p,out)
	out.append_array(cars.offers(p))
	out.append_array(works.tree_offers(p))
	var place=place_at_hand(p)
	if not place.is_empty() and place[0]=="water":
		# A water tower, a reservoir or a tanker: what is left in it has settled clean.
		if game.felt_chill>game.climate.ice:out.append(offer("tell","MUSLUK","Buz tutmuş","Musluk donmuş, su gelmiyor"))
		else:
			out.append(offer("drink","İÇ","Temiz su","spring"))
			if vessel() or Items.count(bag,"dirty_water")>0 or room_in_bucket():out.append(offer("fill","DOLDUR","Musluk","spring"))
	elif not place.is_empty():
		var kind=Loot.of(place[0])
		var state=searched.get(key_of(place))
		if state==null:
			if Loot.locked(place[0],place[1]):out.append(offer("force","ZORLA",kind[0]+" kilitli",place))
			else:out.append(offer("search","ARA",kind[0],place))
		else:
			out.append_array(tools.wreck_offer(place,state))
			if not state.things.is_empty():out.append(offer("look","BAK",kind[0],state.things))
			if place[0] not in SMALL:out.append(offer("in","GİR",kind[0],place))
		if place[0]=="car":out.append(offer("bonnet","KAPUT","Parça sök",cars.wreck_of(place)))
		if place[0] in ["station","tank_car"] and cars.can_pump():out.append(offer("mechanic","YAKIT ÇEK","Yer altı deposu" if place[0]=="station" else "Vagonun tankı",{"act":"off","part":"tank","place":place}))
	out.append_array(water_offers(p))
	out.append_array(blaze.late_offers(p))
	var told=wild.read_ground(p)
	over_offers(out)
	if told!="":out.insert(mini(out.size(),1 if told.begins_with("Kan") else 3),offer("tell","İZE BAK",told.get_slice(",",0).get_slice(":",0),told))
	return out

# The dead that were put down still have their pockets.
func dead_offers(p:Vector2,out:Array):
	var b=undead.body_at(p)
	if b==null:return
	if b.has("things"):out.append(offer("look","BAK","Zombi",b.things))
	else:out.append(offer("frisk","ARA","Zombi",b))

# Something heard far around: animals flee it, the dead come to it.
func sound(p:Vector2,reach:float):
	# Thunder swallows a shot too, though never all of it.
	reach*=lerpf(1.,hush.through(),.6)
	wild.din=maxf(wild.din,minf(300.,reach))
	undead.hear(p,reach)

func room_in_bucket()->bool:
	return bag.any(func(i):return i.id=="bucket" and i.get("water",0.)<Farm.BUCKET-.5)

func water_offers(p:Vector2)->Array:
	var out=[]
	var water=water_at_hand(p)
	if water=="":return out
	if has("rod"):out.append(offer("cast","OLTA AT","Yem: "+Items.DEF[angling.bait()].name.to_lower() if angling.bait()!="" else "Yem yok"))
	match water:
		"fresh":
			out.append(offer("drink","İÇ","Su bulanık","lake"))
			if vessel() or room_in_bucket():out.append(offer("fill","DOLDUR","Kova" if room_in_bucket() else "Şişe","lake"))
		"ice":out.append(offer("drink","BUZU KIR","Donmuş su","ice"))
		"salt":
			if vessel() and has_pot():out.append(offer("fill","DOLDUR","Tuz için","sea"))
	return out

func fire_offers(k:int)->Array:
	var out=[]
	var fire=fires.list[k]
	if fire.wood<8.6:
		if has("log") and fire.lit and fire.heat>.45:out.append(offer("feed","TOMRUK AT","Uzun yanar",[k,"log"]))
		if has("stick"):out.append(offer("feed","ODUN AT","%d dal"%Items.count(bag,"stick"),[k,"stick"]))
	if not fire.lit and fire.wood>.05 and (has_spark() or fire.heat>.1):out.append(offer("relight","YAK","Köz var" if fire.heat>.1 else "Sönmüş ateş",k))
	if not fire.lit and fire.heat<.1 and not fires.leavings(fire).is_empty():out.append(offer("rake","KÜLÜ AL",", ".join(fires.leavings(fire).map(func(i):return Items.label(i).to_lower())),k))
	if fire.lit and home.is_empty():out.append(offer("rest","ISIN","Ateş başı"))
	return out

# What there is to make a flame with, the surest first.
func spark()->String:
	if flare>0.:return "torch"
	if creative.open_handed():return "lighter"
	for id in ["lighter","matches","fire_drill"]:
		if has(id):return id
	return ""

# What to do next, for the first days of a life. "" when there is nothing to tell.
func goal()->String:
	if over!="":return ""
	if fell!=Vector2.INF:
		if not piles.any(func(q):return q.p.distance_to(fell)<.1 and not q.things.is_empty()):fell=Vector2.INF
		elif here().distance_to(fell)>3.:return "Eşyaların: %s"%story.way_to(fell)
	if arrival.running():return ""
	var told=story.goal()
	if told!="":return told
	# The lessons are for who starts with nothing.
	if creative.on:return ""
	if time-began>6.:return ""
	var walls=builds.pieces.keys().any(func(k):return k.z<=Builds.ACROSS)
	var wall="YAP: kalıcı bir ev için duvar yeri seç" if skills.level("build")>0 else "Duvar için İnşaat 1. seviye: barınak, masa, çit kur (%%%d)"%roundi(skills.towards("build",1)*100.)
	if time-began>3.:return "" if walls or works.power("axe")<=0. else wall
	var knife=works.power("knife")>0.
	var burning=fires.list.any(func(f):return f.lit and f.p.distance_to(here())<60.)
	if body.water>1. and not Items.DEF.keys().any(func(id):return Items.DEF[id].get("litres",0.)>0. and has(id)):
		var from=trickle()
		return "Susadın. Düz yerlerde kaynak suyu ara" if from=="" else "Susadın. Su şırıltısı geliyor: %s"%from
	if not knife and not has("flint"):return "Yerde koyu renkli çakmaktaşı ara"
	if not knife and not has("stone"):return "Çakmaktaşını yontmak için bir taş bul"
	if not knife:return "YAP: taş bıçak yont"
	if not has_spark():
		if not has("cord"):return "Kuru ot topla, YAP: ot ipi bük"
		if skills.level("craft")<Works.Recipes.RANK.fire_drill:
			var far="El işi %%%d"%roundi(skills.towards("craft",1)*100.)
			if skills.made.get("club",0)<1:return "YAP: sopa yont (2 dal). Elin alıştıkça yenileri açılır"
			if skills.made.get("stone_hammer",0)<1:return "YAP: taş çekiç (taş, dal, 2 ip). %s"%far
			return "YAP: bir iki alet ya da ip daha. %s"%far
		if Items.count(bag,"stick")<2:return "Ateş çubuğu için 2 dal topla"
		return "YAP: ateş çubuğu"
	if not burning:
		if Items.count(bag,"stick")<3 or kindling()=="":return "Ateş için 3 dal ve kuru ot topla"
		if spark()=="fire_drill" and chance("fire_drill",kindling())<.2:return "Hava ıslak: çıra bul ya da yağmurun dinmesini bekle"
		return "YAP: ateş yak. Karanlık %s'da basar"%dusk()
	if works.power("axe")<=0.:
		if not has("flint"):return "Balta için bir çakmaktaşı daha bul"
		return "YAP: taş balta (2 ot ipi, 1 dal, taş)"
	if shelters.list.is_empty():return "YAP: eğreti barınak (%d dal, 1 ot ipi)"%Shelter.STICKS
	if shelters.list[-1].cover<.9:return "Ağaçlardan yapraklı dal kır, çatıyı ört"
	var bench={}
	for k in builds.pieces:
		if builds.pieces[k].kind=="bench":bench=builds.pieces[k]
	if bench.is_empty():return "YAP: çalışma masası. Meşale, yay ve olta orada yapılır"
	if bench.n<Builds.steps("bench"):return "Masa için: %s"%builds.wanting(bench) if builds.wanting(bench)!="" else "Masanın yapımını bitir"
	if not walls:return wall
	return ""

# A new step of a skill, and what can be made from now on.
func learned(id:String,n:int):
	var new=[]
	for what in Works.Recipes.RANK:
		if Works.Recipes.RANK[what]==n and Works.Recipes.skill(what)==id:new.append(Items.DEF[Works.Recipes.gives(what)].name.to_lower())
	for kind in Builds.RANK:
		if Builds.RANK[kind][0]==id and Builds.RANK[kind][1]==n:new.append(Builds.KIND[kind].name.to_lower())
	say("%s: %d. seviye"%[Skills.WHAT[id][0],n]+("" if new.is_empty() else ". Açıldı: "+", ".join(new.slice(0,2))+(" ve %d şey daha"%(new.size()-2) if new.size()>2 else "")),8.)

# A life from before there were locks can do what it has already done.
func credit():
	for q in builds.pieces.values():
		if Builds.RANK.has(q.kind) and q.n>0:skills.at_least(Builds.RANK[q.kind][0],Builds.RANK[q.kind][1])
	var all=[bag]
	for q in builds.pieces.values():all.append(q.get("store",[]))
	for things in all:
		for i in things:
			if i.id in ["fire_drill","stone_axe","torch","stone_hoe","snare","rod","bow","arrow","spear","basket","pitch_axe","flint_saw","fletched","snowshoes"]:skills.at_least("craft",Works.Recipes.RANK[Works.Recipes.maker(i.id)])

# Which way on the screen a spring is heard, within some thirty metres.
func trickle()->String:
	var p=here()
	var best=30.
	var way=Vector2.ZERO
	for f in forage.near:
		if f[0]!=Forage.SPRING or f[1].distance_to(p)>best:continue
		best=f[1].distance_to(p)
		way=f[1]-p
	if best>=30.:return ""
	if best<3.:return "yanında"
	var b=game.camera.global_transform.basis
	var right=Vector2(b.x.x,b.x.z).normalized()
	var up=-Vector2(b.z.x,b.z.z).normalized()
	return ["sağdan","sağ üstten","üstten","sol üstten","soldan","sol alttan","alttan","sağ alttan"][posmod(roundi(Vector2(way.dot(right),way.dot(up)).angle()/(PI*.25)),8)]

# Clock time at which it gets dark today.
func dusk()->String:
	var c=game.climate
	var a=.4091*cos(TAU*(c.time-3.)/c.YEAR)
	var half=acos(clampf(-tan(c.LATITUDE)*tan(a),-1.,1.))/TAU*24.
	return "%02d:00"%roundi(12.+half+.4)

# Something empty that holds a litre, and something that can stand on the fire.
func vessel()->bool:
	return Items.vessels(bag)>0
func has_pot()->bool:
	return has("pot") or has("clay_pot")

func has_spark()->bool:
	return spark()!=""

func kindling()->String:
	var wet=game.weather.rain>.15 or game.weather.wetness>.5
	for id in (["cira","grass","paper","rag"] if wet else ["grass","paper","cira","rag"]):
		if has(id):return id
	return ""

func water_to_boil()->bool:
	return has("dirty_water") or (vessel() and game.climate.snow_over(game.felt_chill)>3.)

# Everything that can be made, with what it needs: [name, have it].
# Everything that can be made, page after page: {"head"} opens one, the others are
# {"do","arg","text","note","needs","ok","icon"}. needs: rows of [name, met, more].
func crafts()->Array:
	works.tally={}
	var out=list_crafts()
	works.tally=null
	if creative.open_handed():
		for r in out:
			if r.get("do","") in ["craft","plan"]:r.ok=true
	return out
func list_crafts()->Array:
	var by_fire=fires.nearest(here(),2.9 if in_lean() else 2.2,true)>=0 and not hidden()
	var pot=["Tencere ya da çömlek",has_pot(),{"id":"kettle"}]
	var fire=["Yanan ateş",by_fire,{"fire":true}]
	var water=["Şişede su",has("dirty_water") or has("clean_water"),{"id":"dirty_water"}]
	var open=["Açık yer",home.is_empty()]
	var part=func(id,n):return [Items.DEF[id].name,Items.count(bag,id)>=n,{"id":id,"have":Items.count(bag,id),"want":n}]
	var near=func(id,n):return [Items.DEF[id].name,builds.stock(id,here())>=n,{"id":id,"have":builds.stock(id,here()),"want":n}]
	var out=[]
	var add=func(what,text,needs,note,icon,arg=null):
		out.append({"do":what,"text":text,"needs":needs,"note":note,"ok":needs.all(func(n):return n[1]),"icon":icon,"arg":arg})
	var recipes=func(head):
		for id in Works.RECIPES:
			var r=Works.RECIPES[id]
			if r.head==head:add.call("craft",r.text,works.needs(id),r.note,Works.Recipes.gives(id),id)
	# A site can be marked out before its material is there.
	var plans=func(list):
		for id in list:
			var needs=builds.needs_of(id,here())
			var may=(not id in ["bed","ditch","well"] or works.power("spade")>0.) and builds.learned(id)
			out.append({"do":"plan","text":Builds.KIND[id].name,"needs":needs,"note":Builds.KIND[id].note,"ok":may,"icon":id,"arg":id})
	out.append({"head":"KAMP"})
	add.call("fire","Ateş yak",[["Kibrit, çakmak ya da ateş çubuğu",has_spark(),{"id":"fire_drill"}],["Kuru ot ya da çıra",kindling()!="",{"id":"grass"}],part.call("stick",3),open],
		"Ateş çubuğuyla %d dk sürer, yağmurda zor tutuşur"%roundi(Works.DRILL_HOURS*60.) if spark()=="fire_drill" else "Isıtır, kurutur, geceyi aydınlatır","matches")
	for id in Works.LIGHTS:
		if id!="torch" and has(id) and flare<=0.:add.call("kindle","%s yak"%Items.DEF[id].name,[["Yanan ateş, kibrit ya da çakmak",by_fire or spark() in ["lighter","matches"],{"fire":true}]],"Kapalı yerde saatlerce yanar, rüzgâr söndürür",id,id)
	if has("torch"):add.call("kindle","Meşale yak",[["Yanan ateş, kibrit ya da çakmak",by_fire or spark() in ["lighter","matches"],{"fire":true}]],"Elinde taşırsın, yağmurda çabuk biter","torch")
	add.call("camp","Eğreti barınak kur",[near.call("stick",Shelter.STICKS),near.call("cord",1),open],"Çatısını yapraklı dalla örtersin, ağzı ateşe bakar","bough")
	if home.is_empty() and shelters.nearest(here())>=0:add.call("strike","Barınağı sök",[],"Dalların bir kısmını geri alırsın","stick")
	add.call("rest","Dinlen",[],"Zaman hızlı akar, ateş başında kurursun","@tired")
	add.call("sleep","Uyu",[["Uykun gelmiş olmalı",body.tired>.3]],"Üşüyen iyi uyuyamaz","@tired")
	out.append({"head":"MALZEME"})
	recipes.call("MALZEME")
	for kind in Stations.WORK:
		var w=Stations.WORK[kind]
		add.call("charge",w.text,stations.needs(kind),w.note,w.icon,stations.at_hand(kind).get("at"))
	out.append({"head":"ALET"})
	recipes.call("ALET")
	out.append({"head":"AV"})
	recipes.call("AV")
	if has("snare"):add.call("trap","Tuzağı buraya kur",[["Çalılık ya da otluk yer",hunt.why_not("snare",here())==""]],"Taze tavşan izi olan yerde daha çok tutar","snare","snare")
	for id in ["lure","sensor"]:
		if has(id):add.call("trap","%s bırak"%Items.DEF[id].name,[open],"Yirmi saniye sonra öter: uzaklaş, zombiler oraya gider" if id=="lure" else "Altı metre çevresine zombi girince öter",id,id)
	if has("alarm"):add.call("trap","Alarmı buraya ger",[open],"Zombi çarpınca tenekeler şangırdar, uykundan uyanırsın","alarm","alarm")
	if has("basket"):add.call("trap","Sepeti suya bırak",[["Su kıyısı",hunt.why_not("basket",here())==""]],"Birkaç saatte bir bak","basket","basket")
	add.call("worms","Solucan ara",[["Donmamış toprak",game.climate.air_at(game.felt_chill)>1. and home.is_empty() and L.dist(here())>.3]],"Oltaya en iyi yem, yağmurda daha çok","worm")
	out.append({"head":"GİYSİ"})
	recipes.call("GİYSİ")
	out.append({"head":"OCAK"})
	add.call("boil","Su kaynat",[fire,pot,["Şişede dere suyu ya da kar",water_to_boil(),{"id":"dirty_water"}]],"Kaynamış su hasta etmez","clean_water")
	add.call("roast","Közle",[fire,["Çiğ et, balık, mantar ya da kestane",Larder.ROAST.keys().any(func(id):return has(id)),{"id":"meat"}]],"Çiğ et ve balık hasta eder","cooked_meat")
	add.call("tea","Çay demle",[fire,pot,part.call("tea_bag",1),water],"İçini ısıtır, soğuk algınlığına iyi gelir","tea")
	add.call("stew","Türlü pişir",[fire,pot,water,["Yarım kilo sebze, et ya da fasulye",larder.pot_full()>=.5,{"id":"potato"}]],"Karışık olursa daha çok doyurur","stew")
	add.call("broth","Kemik suyu kaynat",[fire,pot,part.call("bone",1),water],"İçini ısıtır, karın doyurur","broth")
	recipes.call("OCAK")
	add.call("bake","Bazlama pişir",[fire,part.call("flour",1),water],"Bir ölçü undan iki ekmek","flatbread")
	add.call("rack","Kurutma sehpası kur",[part.call("stick",6),part.call("cord",2),open],"Asılan et ve balık birkaç günde kurur, iki ay dayanır","jerky")
	add.call("salt","Et ve balık tuzla",[["Tuz",has("salt"),{"id":"salt"}],["Taze et ya da balık",bag.any(func(i):return Larder.SALTED.has(i.id) and Items.rot(i,time)==0),{"id":"meat"}]],"Kilosuna iki tutam; iki hafta dayanır, susatır","salted_meat")
	if has("sea_water"):add.call("boil_salt","Tuz kaynat",[fire,pot],"Bir litre deniz suyundan bir tutam","salt")
	out.append({"head":"İLAÇ"})
	recipes.call("İLAÇ")
	add.call("dressing","Temiz sargı hazırla",[fire,pot,water,part.call("rag",1)],"Kaynatılmış bez yarayı kirletmez","bandage")
	out.append({"head":"DEMİR"})
	recipes.call("DEMİR")
	out.append({"head":"YAPI"})
	plans.call(Builds.ORDER)
	var mine=builds.at_hand(here(),func(_q):return true)
	if not mine.is_empty():add.call("raze","Sök: %s"%Builds.KIND[builds.pieces[mine[0]].kind].name,[["Çekiç ya da balta",works.power("hammer")+works.power("axe")>0.,{"tool":"hammer"}]] if builds.pieces[mine[0]].kind in Builds.FAST and builds.pieces[mine[0]].n>0 else [],"Malzemenin yarısından çoğu geri gelir",builds.pieces[mine[0]].kind,mine[0])
	out.append({"head":"SUR"})
	plans.call(Builds.DEFENCE)
	out.append({"head":"ÇİFTLİK"})
	plans.call(Builds.YARD)
	add.call("mow","Ot biç",[["Bıçak ya da orak",works.power("knife")>0. or works.power("sickle")>0.,{"tool":"knife"}],[stock.no_grass(here()) if stock.no_grass(here())!="" else "Otluk yer",stock.no_grass(here())==""]],"Bir demet kuru ot: hayvana yem, çatıya örtü","grass")
	out.append({"head":"ELEKTRİK"})
	recipes.call("ELEKTRİK")
	plans.call(Builds.ELECTRIC)
	return out

# Seconds and pose of each piece of work.
const WORK:={"rope_tie":[1.4,"kneel"],"rope_off":[.35,""],"rope_keep":[1.2,""],"hitch":[4.,"kneel"],"unhitch":[2.4,"kneel"],"vault":[1.5,""],"smash":[1.1,""],"shards":[2.6,""],"curtain":[2.6,""],"nailup":[3.6,""],"bars":[7.,""],"unbar":[4.,""],"plate":[7.,""],"glaze":[6.,""],"unboard":[3.,""],"frisk":[2.6,"kneel"],"fix":[7.,""],"rummage":[4.,""],"break":[4.5,""],"pick":[1.,"kneel"],"drink":[2.4,"kneel"],"fill":[2.,"kneel"],"feed":[.7,"kneel"],"relight":[3.,"kneel"],"fire":[6.5,"kneel"],
	"search":[4.,""],"force":[5.,""],"boil":[10.,"kneel"],"tea":[9.,"kneel"],"roast":[7.,"kneel"],"broth":[9.,"kneel"],"boil_salt":[10.,"kneel"],"stew":[11.,"kneel"],"bake":[8.,"kneel"],"water":[2.4,""],"pour":[1.8,""],"quench":[1.3,""],"smother":[2.,""],"stamp":[2.8,""],"alight":[1.6,"kneel"],"unpack":[3.,"kneel"],"grab":[.9,"kneel"],"noose":[1.4,""],"slay":[2.4,"kneel"],"fodder":[2.,""],"pull":[1.5,""],"refuel":[2.6,"kneel"],"cell":[2.4,"kneel"],"eggs":[1.8,"kneel"],"muck":[3.,""],"salt":[5.,"kneel"],
	"hang":[4.,""],"unhang":[3.,""],"unrack":[4.,""],"empty":[1.6,"kneel"],"unset":[2.,"kneel"],"pluck":[.6,""],"trap":[4.,"kneel"],"dressing":[8.,"kneel"],
	"tune":[2.6,""],"crank":[7.,"kneel"],"call":[3.,""],"aboard":[1.6,""],"stay":[1.2,""],"eat":[2.6,""],"sip":[1.8,""],"wear":[2.4,""],"off":[1.6,""],"dose":[1.4,""],"kit":[2.2,""],"fillup":[3.,"kneel"],"wash":[3.,"kneel"],"clean":[2.4,""],"poultice":[3.2,""],"oil":[2.6,""],"splint":[5.,"kneel"],"charge":[5.,"kneel"],"uncharge":[3.4,"kneel"],"rake":[2.6,"kneel"],"wrap":[3.6,""],"tear":[2.4,""],"attach":[2.6,""],"detach":[2.2,""],"scour":[7.,"kneel"],"sawoff":[8.,"kneel"]}

# Starts something. Quick things happen at once.
func start(what:String,arg=null,text:=""):
	if over!="" or body.asleep:return
	if not game.walker.over.is_empty():return
	if what=="over":
		var o=game.walker.obstacle(game)
		if o.has("kind") and game.walker.Scramble.why_not(o,self)=="":game.walker.go_over(o,game)
		return
	if what=="kit" and arg is String and arg=="gaze":
		kit.raise()
		return
	kit.gazing=false
	if depths.below and (what in ["fire","camp","dig","quarry","plan","rack","kindle","shelter","build"]):
		say(depths.Tale.say("eden.theirs"),5.)
		return
	if what=="fate":
		stop()
		fate.alone()
		offers=find_offers()
		return
	if what=="deep":
		stop()
		depths.act_on(arg)
		offers=find_offers()
		return
	if what in ["tell","arm","cast","knock"]:
		match what:
			"knock":
				stop()
				havens.knock()
			"tell":say(arg,7.)
			"arm":
				stop()
				hunt.take_up(arg)
			"cast":
				if Items.burden(bag)>0.:put_down_logs()
				angling.cast()
		offers=find_offers()
		return
	if (swimming or wet_to>.3) and not what in ["drink","fill","drop","eat","sip","dose","out"]:
		say("Suyun içinde olmaz")
		return
	if swimming:return
	if home.is_empty() and game.walker.on_deck() and what in ["fire","camp","rack","plan","kindle","shelter"]:
		say("Köprünün üstünde olmaz")
		return
	if home.is_empty() and not game.walker.on_deck() and L.drive_dist(here())<.3 and what in ["fire","camp","rest","sleep","rack","plan","kindle"]:
		say("Buzun üstünde olmaz")
		return
	angling.stop()
	if Items.burden(bag)>0. and what in works.TWO_HANDS:put_down_logs()
	match what:
		"board":
			stop()
			game.board_car(arg)
			return
		"bonnet":
			stop()
			game.hud.life_screen.show_car(arg)
			return
		"boot":
			stop()
			cars.claim(arg)
			game.hud.life_screen.open_store(arg.trunk,cars.Makes.of(arg).store,cars.Makes.of(arg).boot,cars.Makes.of(arg).logs)
			return
		"store":
			stop()
			var kept=builds.pieces[arg].kind
			var cold=kept=="fridge"
			builds.looked=arg
			game.hud.life_screen.open_store(farm.store(arg),Builds.KIND[kept].name,40. if cold else Builds.STORES[kept])
			return
		"stow":
			stow(arg)
			return
		"haul":
			haul(arg)
			return
		"yield":
			stop()
			folk.yield_all(arg)
			offers=find_offers()
			return
		"mendit":
			# The page where it is made says what is still missing.
			game.hud.life_screen.open="make"
			game.hud.life_screen.cards.jump("craft",arg)
			return
		"letter":
			story.read_letter(arg)
			return
		"clue":
			lastday.look(arg)
			return
		"hidden":
			lastday.open()
			return
		"onair":
			stop()
			onair.open()
			return
		"airfuel":
			onair.fill()
			offers=find_offers()
			return
		"notice":
			papers.read_board(arg)
			return
		"echo":
			echo.read(arg)
			return
		"switch","flick":
			stop()
			power.call(what,arg)
			offers=find_offers()
			return
		"release","untie","lure","leash":
			stop()
			stock.call(what,arg)
			offers=find_offers()
			return
		"plan":
			stop()
			if not builds.learned(arg):
				say("Önce %s %d. seviye"%[Skills.WHAT[Builds.RANK[arg][0]][0],Builds.RANK[arg][1]])
				return
			if house.inside and not Builds.INDOOR.has(arg):
				say("Bunu dışarıda kur. Ev içine mobilya, kuzine, lamba ve buzdolabı konur",7.)
				return
			builds.begin(arg)
			offers=find_offers()
			return
		"put":
			builds.put()
			return
		"placed":
			builds.leave_off()
			offers=find_offers()
			return
		"swing":
			swing_door(arg)
			return
		"climb":
			climb(arg)
			return
		"sentry":
			keep_watch(arg)
			return
		"bunk":
			lie_on(arg)
			return
		"door":
			stop()
			house.use_door(arg)
			offers=find_offers()
			return
		"sash","drape":
			stop()
			if what=="sash":house.use_sash(arg)
			else:house.use_curtain(arg)
			offers=find_offers()
			return
		"couch":
			var bed=house.lying(arg)
			soft_bed=Loot.BEDS[house.things()[arg].k][2]
			lie_at(bed[0],house.height+bed[1],bed[2])
			return
		"kindle","douse":
			works.torch(what=="kindle",arg)
			return
		"out":
			step_out()
			return
		"in":
			if arg[0] is String and arg[0]=="lean":crawl_in(arg[1])
			else:step_in(arg)
			return
		"rest":
			rest()
			return
		"sleep":
			sleep()
			return
		"drop":
			drop(arg)
			return
	stop()
	if what in ["build","mend"]:
		var q=builds.pieces[arg]
		var miss=builds.wanting(q) if what=="build" else builds.lacks([Builds.KIND[q.kind].steps[-1][0]],Builds.middle(arg))
		if miss!="":
			say("Gereken: %s"%miss)
			return
	if house.inside and what in ["fire","camp","dig","quarry"] and (what!="fire" or builds.hearth_near(here()).is_empty()):
		say("Burada ateş yakılmaz, ev tutuşur. Kuzine kurarsan olur" if what=="fire" else "Bunu dışarıda yapman gerek")
		return
	if what=="enjoy" and arg.id!="harmonica" and game.lights.dark>.45 and not lamplit():
		say("Bunun için ışık gerek")
		return
	if what=="read":
		if skills.finished(arg.about):
			say("Bunu okudun, yeni bir şey öğretmez")
			return
		if skills.Gadgets.why_not(skills,arg.about)!="":
			say(skills.Gadgets.why_not(skills,arg.about),7.)
			return
		if game.lights.dark>.45 and not lamplit():
			say("Okumak için ışık gerek")
			return
	if what=="sew" and works.cannot_sew(arg)!="":
		say("Yamamak için gereken: %s"%works.cannot_sew(arg).to_lower())
		return
	if what in works.JOBS:
		works.start(what,arg,text)
		return
	if what in ["fire","relight"] and spark()=="fire_drill" and not (what=="relight" and fires.list[arg].heat>.1):
		works.start("drill",[what,arg],text)
		return
	var how=WORK[what]
	var secs=how[0]
	if what=="pick":secs=Forage.WHAT[arg[0]].secs*(1.7 if Forage.WHAT[arg[0]].has("sting") and body.worn.get("hands")==null else 1.)
	elif what in ["search","force"]:secs=Loot.of(arg[0])[1]*((.6 if has("crowbar") else 1.3) if what=="force" else 1.)
	elif what=="rummage":secs=Loot.BOX[house.things()[arg].k][1]
	elif what=="eat" and Items.DEF[arg.id].has("tin"):secs=6.
	secs/=body.grip()
	if creative.quick():secs=minf(secs,.3)
	if Skills.DEED.has(what):secs*=skills.ease(Skills.DEED[what][0])
	if what=="vault":
		var g=house.gap(arg)
		if g.is_empty() or not house.passable(arg):return
		var way=[g.in,g.out] if house.inside else [g.out,g.in]
		if house.inside and game.walker.inside(house.to_world(g.out),.3):
			say("Dışarısı kapalı, buradan çıkılmaz")
			return
		over_sill=[house.to_world(way[0]),house.to_world(way[1])]
		low=false
	doing={"do":what,"arg":arg,"text":text,"secs":secs,"left":secs}
	resting=false
	if home.is_empty():game.walker.motion.stance=how[1]
	var m=game.walker.motion
	match what:
		"eat","dose":m.act("eat",secs)
		"sip":m.act("drink",secs)
		"drink":game.fx.play_sound("gulp",.5)
		"search","rummage","frisk","fix","force","break","wear","off","clean","wrap","poultice","oil","splint","tear","attach","detach","scour","sawoff","shards","curtain","unboard":m.act("work",secs)
		"smash":m.act("push",.45)
		"nailup","bars","plate","unbar":m.act("hew",secs)
		"glaze":m.act("push",.8)
	if what=="break" and arg is int and arg<house.leaves.all.size() and not has("crowbar"):
		m.gesture=""
		m.left=0.
		grip.ram(house.leaves.all[arg],secs)
	if what in ["force","break"]:
		game.fx.play_sound("wood",.35,.8)
		sound(here(),30.)

# Where a climb through a window begins and ends.
var over_sill=[]
func astride()->bool:
	return not over_sill.is_empty() and doing.get("do","")=="vault"

# Along the way through the window; the walls do not count.
func over_the_sill():
	var t=1.-doing.left/doing.secs
	var walker=game.walker
	walker.hero.p=over_sill[0].lerp(over_sill[1],t)
	walker.face((over_sill[1]-over_sill[0]).normalized())
	walker.velocity=Vector2.ZERO
	walker.motion.low=1.
	walker.lift=house.height+.75*sin(PI*clampf(t,0.,1.))
	walker.pose()

# --- Over fences and walls --------------------------------------------------------------

func set_over(o:Dictionary):
	stop()
	low=false
	body.breath=maxf(0.,body.breath-game.walker.Scramble.HOW[o.kind][2]*(1.+load_share()))
	sound(here(),game.walker.Scramble.HOW[o.kind][4])
	o.slip=game.walker.Scramble.HOW[o.kind][3]*(1.+1.6*game.weather.wetness+3.*smoothstep(-1.,-6.,game.climate.air_at(game.felt_chill))+3.*(1.-game.walker.Scramble.fit(self))+(.8 if undead.after>0 else 0.)) if not creative.quick() else 0.

# On the other side. Wire and thorns tear, tired legs trip.
func got_over(o:Dictionary):
	at=game.walker.hero.p
	if o.stuff in ["wire","hedge"] and o.h>.5 and not creative.unseen() and dice.randf()<.22:
		tear_at("arm_l" if dice.randf()<.5 else "leg_l",.08)
		if dice.randf()<.5:
			body.hurt("arm_l" if dice.randf()<.5 else "leg_r","scratch",.3)
			say("Tel sıyırdı" if o.stuff=="wire" else "Dikenler sıyırdı",4.)
	if dice.randf()<o.get("slip",0.):
		game.walker.stumble(1.1)
		sound(here(),14.)
		game.fx.play_sound("thud",.3,.9)
		if o.h>1.05 and dice.randf()<.4:
			body.hurt("leg_l" if dice.randf()<.5 else "leg_r","bruise")
			say("Ayağın kaydı, dizinin üstüne düştün",5.)
		else:say("Ayağın kaydı",3.)

func over_offers(out:Array):
	var o=game.walker.obstacle(game)
	if o.is_empty():return
	var how=game.walker.Scramble
	var no=how.why_not(o,self)
	if no!="":
		# Said only where nothing else is to be done.
		if out.is_empty() and (o.has("kind") or o.no=="Arkası boşluk"):out.append(offer("tell","AŞILMAZ",o.name,"%s: %s"%[o.name,no.to_lower()]))
		return
	var one=offer("over",how.HOW[o.kind][7],o.name)
	if undead.after>0:out.push_front(one)
	else:out.append(one)

func off_the_sill():
	var p=over_sill[1] if doing.left<doing.secs*.5 else over_sill[0]
	over_sill=[]
	game.walker.hero.p=p
	house.step(0.,p)
	game.walker.pose()
	at=p

func stop():
	if doing.is_empty() and not resting:return
	if astride():off_the_sill()
	if doing.has("job"):works.leave_off()
	grip.leave_off()
	doing={}
	resting=false
	game.walker.motion.stance=idle_stance()
	game.walker.motion.left=0.

func idle_stance()->String:
	if swimming:return "swim"
	return "sit" if in_lean() else ""

func remove(item:Dictionary):
	for k in bag.size():
		if is_same(bag[k],item):
			bag[k].n-=1
			if bag[k].n<=0:bag.remove_at(k)
			return

func finish():
	var what=doing.do
	var arg=doing.arg
	if doing.has("job"):doing.left=0.
	else:skills.deed(what)
	var job=doing
	stop()
	if what in works.JOBS:
		works.finish(what,arg,job)
		return
	match what:
		"pick":
			var w=Forage.WHAT[arg[0]]
			var item=Items.make("chestnut" if arg[0]==Forage.NUTS and arg[6]%2 else w.item,w.n)
			if Items.DEF[item.id].has("days"):item.born=snappedf(time,.01)
			if not gain(item):return
			forage.take(arg)
			game.fx.play_sound("rustle",.35)
			if w.has("sting") and body.worn.get("hands")==null:say("Isırgan elini dağladı, eldivenle topla")
			if w.has("thorn"):tear_at("leg_l",.012)
			if w.has("thorn") and body.worn.get("hands")==null and dice.randf()<w.thorn:
				body.hurt("arm_r" if dice.randf()<.5 else "arm_l","scratch",.3)
				say("Diken elini çizdi")
		"drink":
			var litres=clampf(body.water+.3,.2,1.2)
			body.water-=litres
			if arg=="lake" and dice.randf()<.14:body.gut.append([dice.randf_range(1.5,4.),dice.randf_range(.3,.5)])
			if arg=="ice":body.core-=.15
			say("Su içtin")
		"fill" when arg is Vector3i:
			say("%d litre su"%farm.fill(arg))
		"fill":
			var full=0
			if arg!="sea" and farm.fill()>0:say("Kova doldu")
			while vessel():
				var into={"id":{"spring":"clean_water","sea":"sea_water"}.get(arg,"dirty_water"),"n":1,"full":1.}
				into.merge(Items.take_vessel(bag))
				bag.append(into)
				full+=1
			for i in bag:
				if arg=="spring" and i.id=="dirty_water":
					i.id="clean_water"
					i.full=1.
					full+=1
			if full>0:say("%d şişe doldu"%full)
		"pluck":
			if hunt.stuck.has(arg) and gain(arg.item):hunt.stuck.erase(arg)
		"empty":hunt.empty(arg)
		"unset":hunt.pick_up(arg)
		"trap":hunt.place(arg)
		"hang":larder.hang(arg)
		"unhang":larder.unhang(arg)
		"unrack":
			larder.remove(arg)
			leave_at(arg.p,[Items.make("stick",4),Items.make("cord")])
		"salt":
			larder.salt()
			say("Tuzlandı")
		"boil_salt":larder.boil_salt()
		"stew":say("%d porsiyon türlü"%larder.stew(),6.)
		"bake":
			say("%d bazlama"%larder.bake(),6.)
			deeds.some("bread","bake")
		"water":farm.water(arg)
		"pour":farm.pour(arg)
		"hitch":
			cars.tow.tie(arg)
			offers=find_offers()
		"rope_tie":lasso.tie(arg)
		"rope_off":lasso.let_go()
		"rope_keep":lasso.keep()
		"unhitch":
			cars.tow.untie()
			offers=find_offers()
		"quench","smother","stamp","alight":blaze.finish(what,arg)
		"unpack":events.unpack_crate(arg)
		"pull","refuel","cell":power.call(what,arg)
		"tune":story.listen(arg)
		"crank":
			var set={}
			for i in bag:
				if i.id in kit.CHARGED and i.get("charge",0.)<1. and set.is_empty():set=i
			if set.is_empty():say("Doldurulacak bir şey yok")
			else:
				set.charge=minf(1.,snappedf(set.get("charge",0.)+.15,.01))
				body.breath=maxf(0.,body.breath-.15)
				say("%s %%%d dolu"%[Items.DEF[set.id].name,roundi(set.charge*100.)])
				game.fx.play_sound("grind",.12,1.8)
		"call":story.call_out()
		"aboard":story.aboard()
		"stay":story.stay()
		"grab","noose","slay","fodder","eggs","muck":stock.call(what,arg)
		"broth":
			Items.take(bag,"bone")
			for i in bag:
				if i.id in ["dirty_water","clean_water"]:
					i.id="broth"
					i.born=snappedf(time,.01)
					break
			say("Kemik suyu hazır")
		"feed":
			if arg[0]<fires.list.size() and Items.take(bag,arg[1]):
				fires.list[arg[0]].wood=minf(9.,fires.list[arg[0]].wood+Items.DEF[arg[1]].burn)
				game.fx.play_sound("wood",.1,1.7)
		"relight":light_fire(arg)
		"fire":make_fire()
		"force":
			var place=arg
			var gloves=body.worn.get("hands")!=null
			# A disc goes through the bolt and leaves the glass alone.
			if not tools.motor("grinder").is_empty() and not has("crowbar"):
				game.fx.play_sound("tool_grinder",.5)
				sound(here(),tools.MOTORS.grinder.loud)
				tools.burn("grinder",.08)
				open_place(place)
				return
			game.fx.play_sound("shards",.3,1.1)
			# A bar keeps the hands off the glass.
			if dice.randf()<(.07 if gloves else .3)*(.25 if has("crowbar") else 1.):
				body.hurt("arm_r","cut" if dice.randf()<.6 else "scratch",.35)
				say("Cam elini kesti")
			open_place(place)
		"search":open_place(arg)
		"rummage":
			var title=Loot.BOX[house.things()[arg].k][0]
			var found=house.rummage(arg)
			if found.is_empty():say("Boş")
			else:
				offers=find_offers()
				game.hud.life_screen.open_list(found,title)
			unsaved=maxf(unsaved,SAVE_EVERY-8.)
		"frisk":
			undead.search(arg)
			if arg.things.is_empty():say("Üstünde bir şey yok")
			else:
				offers=find_offers()
				game.hud.life_screen.open_list(arg.things,"Zombi")
		"fix":
			if Items.count(bag,"stick")>=4 and Items.take(bag,"cord"):
				Items.take(bag,"stick",4)
				house.break_door(arg,false)
				say("Kapı onarıldı ve kapandı")
				game.fx.play_sound("wood",.5,1.1)
			offers=find_offers()
		"vault":
			var o=house.state(arg)
			if o.get("broken",false) and not o.get("clear",false) and dice.randf()<(.2 if body.worn.get("hands")!=null else .45)*person.k("glass"):
				body.hurt("leg_l" if dice.randf()<.5 else "arm_r","cut" if dice.randf()<.5 else "scratch",.35)
				tear_at("leg_l",.05)
				say("Kırık cam seni kesti",5.)
			sense=0.
		"smash":
			house.smash(arg)
			sound(here(),45.)
			if fight.arms().is_empty() and dice.randf()<(.08 if body.worn.get("hands")!=null else .4):
				body.hurt("arm_r","cut",.35)
				say("Cam elini kesti")
			offers=find_offers()
		"shards":
			house.touch(arg).clear=true
			game.fx.play_sound("shards",.15,1.4)
			offers=find_offers()
		"curtain":house.hang_curtain(arg)
		"nailup":house.board(arg)
		"bars":house.bar(arg)
		"unbar":house.unbar(arg)
		"plate":house.plate(arg)
		"glaze":house.glaze(arg)
		"unboard":house.unboard(arg)
		"break":
			game.fx.play_sound("wood",.7,.75)
			game.fx.play_sound("panel",.4,.7)
			body.breath=maxf(0.,body.breath-(.35 if not has("crowbar") else .12))
			if dice.randf()<(.45 if not has("crowbar") and not has("sledge") else .85):
				house.set_door(arg,true)
				house.leaves.fly(arg)
				say("Kilit kırıldı, kapı açıldı")
			else:
				if dice.randf()<.12:
					body.hurt("arm_r","scratch",.3)
					say("Omzunu çarptın, kapı dayanıyor")
				else:say("Kapı dayanıyor, bir daha dene")
			offers=find_offers()
		"boil":
			var n=0
			for i in bag:
				if i.id=="dirty_water":
					i.id="clean_water"
					n+=1
			while game.climate.snow_over(game.felt_chill)>3. and vessel():
				var into={"id":"clean_water","n":1,"full":1.}
				into.merge(Items.take_vessel(bag))
				bag.append(into)
				n+=1
			say("%d şişe temiz su"%n)
		"tea":
			Items.take(bag,"tea_bag")
			for i in bag:
				if i.id in ["dirty_water","clean_water"]:
					i.id="tea"
					i.born=snappedf(time,.01)
					break
			say("Çay hazır")
		"roast":
			say("Közde pişti" if larder.roast()>0 else "Bozulmuş, atman gerek")
		"dressing":
			var n=mini(4,Items.count(bag,"rag"))
			Items.take(bag,"rag",n)
			Items.put(bag,Items.make("bandage",n))
			say("%d temiz sargı"%n)
		"eat":
			var piece=bite_of(arg)
			body.eat(piece,time)
			mind.ate(piece)
			# The tin or the jar is left over once it is empty.
			if Items.DEF[piece.id].has("leaves") and not bag.any(func(i):return is_same(i,arg) or i.id==piece.id and i.has("size") and i.get("born",0.)==piece.get("born",0.)):leave_or_gain(Items.make(Items.DEF[piece.id].leaves))
			game.fx.play_sound("bite",.3)
		"sip":sip(arg)
		"wear":wear(arg)
		"off":take_off(arg)
		"dose":
			if body.dose(arg.id):use_up(arg)
		"wash":
			var k=body.needy("wash")
			if k>=0:
				body.wash(k)
				var soap=find("soap")
				if not soap.is_empty():
					body.wounds[k].dirt=minf(body.wounds[k].dirt,.04)
					use_up(soap)
				say("Yarayı yıkadın" if soap.is_empty() else "Yarayı sabunla tertemiz yıkadın")
				if water_at_hand(here())!="fresh" and not at_spring():
					for i in bag:
						if i.id=="clean_water":
							i.full-=.3
							break
					empty_bottles()
		"clean":
			var k=body.needy("clean")
			if k>=0:
				body.disinfect(k)
				use_up(find("cologne"))
				say("Yandı ama temizlendi")
		"poultice","oil","splint":
			var k=body.needy(what)
			if k>=0:
				body.treat(k,what,skills.share("care"))
				if what=="oil":use_up(find("wort_oil"))
				else:Items.take(bag,what)
				say({"poultice":"Lapa kanı durdurdu, yaraya iyi gelir","oil":"Kantaron yağı sürüldü","splint":"Atel bağlandı, üstüne daha rahat basarsın"}[what])
		"charge":stations.charge(arg)
		"uncharge":stations.uncharge(arg)
		"rake":
			var f=fires.list[arg] if arg<fires.list.size() else {}
			if not f.is_empty():
				for i in fires.leavings(f):leave_or_gain(i)
				f.burnt=0.
		"wrap":
			var k=body.needy("wrap")
			if k>=0:
				var clean=has("bandage")
				if Items.take(bag,"bandage" if clean else "rag"):
					body.wrap(k,clean)
					# A practised hand cleans as it binds.
					body.wounds[k].dirt*=1.-.6*skills.share("care")
					say("Yarayı sardın" if clean else "Kirli bezle sardın, değiştirmen gerek")
		"attach":fight.attach(arg)
		"detach":fight.detach(arg)
		"scour":fight.clean(arg)
		"sawoff":fight.saw_off(arg)
		"kit":kit.act(arg)
		"fillup":tools.fill_up(arg)
		"tear":
			remove(arg)
			Items.put(bag,Items.make("rag",3))
			game.fx.play_sound("rustle",.4,.7)

# As much of it as is eaten in one go; the rest stays.
func bite_of(item:Dictionary)->Dictionary:
	var most=Items.DEF[item.id].get("piece",9.)
	var size=item.get("size",1.)
	remove(item)
	if size<=most*1.25:return item
	var rest=item.duplicate()
	rest.n=1
	rest.size=snappedf(size-most,.01)
	bag.append(rest)
	var piece=rest.duplicate()
	piece.size=most
	return piece

func find(id:String)->Dictionary:
	for i in bag:
		if i.id==id:return i
	return {}

func use_up(item:Dictionary):
	if item.is_empty():return
	item.left=item.get("left",1)-1
	if item.left<=0:remove(item)

# Everything that is wrong with him, the worst first.
func troubles()->Array:
	var out=body.troubles()+mind.troubles()
	# Of the same weight in the same order every time.
	out.sort_custom(func(a,b):return a.level>b.level or a.level==b.level and a.id<b.id)
	return out

func at_spring()->bool:
	var f=forage.at_hand(here())
	return not f.is_empty() and f[0]==Forage.SPRING or not builds.piece_near("well",here()).is_empty()

func sip(item:Dictionary):
	var full=item.get("full",1.)
	var litres=minf(full,maxf(.1,body.water+.3))
	var d=Items.DEF[item.id]
	if d.get("risk",0.)>0. and dice.randf()<d.risk*litres or Items.rot(item,time)==2 and dice.randf()<.6*litres:body.gut.append([dice.randf_range(1.5,4.),dice.randf_range(.3,.5)])
	mind.sipped(item,litres)
	body.water-=litres
	# Milk fills like food does: nobody drinks a week's meals in advance.
	body.food=maxf(minf(body.food,body.SATED),body.food-d.get("kcal",0.)*litres)
	body.nourish(item,litres)
	if d.has("cure"):body.cures[d.cure[0]]=maxf(body.cures[d.cure[0]],d.cure[1]*clampf(litres/.35,.3,1.))
	if d.has("hot") and time-item.get("born",-9.)<.09:
		body.cures.hot=3.5
		body.core=minf(body.NORMAL+body.fever,body.core+.35)
	item.full=snappedf(full-litres,.001)
	empty_bottles()

func empty_bottles():
	for i in bag:
		if i.has("full") and i.full<.04:
			i.id=i.get("case","bottle")
			for k in ["full","born","case"]:i.erase(k)
	# Empty ones lie together again.
	for id in Items.VESSELS:
		var n=Items.count(bag,id)
		if n>1 and Items.take(bag,id,n):Items.put(bag,Items.make(id,n))

func wear(item:Dictionary):
	var slot=Items.DEF[item.id].slot
	var old=body.worn.get(slot)
	for k in bag.size():
		if is_same(bag[k],item):
			bag.remove_at(k)
			break
	body.worn[slot]=item
	if old!=null:bag.append(old)
	dress()

func take_off(slot:String):
	var old=body.worn.get(slot)
	if old==null:return
	body.worn.erase(slot)
	bag.append(old)
	dress()

func dress():
	person.paint(game.walker.figure)
	game.walker.figure.girth=body.girth()
	game.walker.worn={}
	game.walker.wear(Items.outfit(body.worn))

func drop(item:Dictionary):
	var p=here() if home.is_empty() else home.at
	var heap=-1
	for k in piles.size():
		if piles[k].p.distance_to(p)<1.6 and not piles[k].has("who") and absf(piles[k].get("y",0.)-house.height)<.8:heap=k
	if heap<0:
		piles.append({"p":p.snappedf(.01),"y":snappedf(house.height,.01),"things":[],"day":snappedf(time,.01)})
		heap=piles.size()-1
	for k in bag.size():
		if is_same(bag[k],item):
			bag.remove_at(k)
			break
	Items.put(piles[heap].things,item)
	redraw_heaps()

# Out of the bag into a chest, a boot or a cold fridge, as much of it as goes in.
const CHEST:=120.
func put_into(list:Array,item:Dictionary,most:float)->bool:
	var one=Items.weight([item])/item.n
	var n=mini(item.n,floori((most-Items.weight(list)+.001)/maxf(.001,one)))
	if n<=0:
		say("Yer kalmadı")
		return false
	for k in bag.size():
		if is_same(bag[k],item):
			if n>=item.n:bag.remove_at(k)
			else:
				item.n-=n
				item=item.duplicate()
				item.n=n
			break
	Items.put(list,item)
	return true

# Into the boot of the car beside him.
func stow(item:Dictionary):
	var c=cars.nearest(here(),1.4)
	if c==null:return
	var make=cars.Makes.of(c)
	if item.id=="log" and Items.count(c.trunk,"log")+item.n>make.logs:
		say("Tomruk buna sığmaz: kamyonet gerek" if make.logs==0 else "%d tomruktan çoğu sığmaz"%make.logs)
		return
	if Items.weight(c.trunk)+Items.weight([item])>make.boot:
		say("%s dolu"%make.store)
		return
	cars.claim(c)
	for k in bag.size():
		if is_same(bag[k],item):
			bag.remove_at(k)
			break
	Items.put(c.trunk,item)

# One thing, or as much of it as can be carried, out of a list into the bag.
func take_from(list:Array,item:Dictionary)->bool:
	var one=Items.DEF[item.id].kg*item.get("size",1.)
	var spare=room()*1.2-Items.stowed(bag)
	if Items.DEF[item.id].has("bulky"):
		one=1.
		spare=Items.DEF[item.id].bulky-Items.count(bag,item.id)
		if spare<1.:
			say("Omzunda yer yok")
			return false
	var n=item.n
	if item.n==1 or item.has("full") or item.has("left") or Items.DEF[item.id].has("own"):
		if not fits(item):
			say("Çantan dolu")
			return false
		n=1
	else:n=mini(item.n,floori(spare/maxf(.001,one)))
	if n<=0:
		say("Çantan dolu")
		return false
	if n<item.n:
		item.n-=n
		var part=item.duplicate()
		part.n=n
		Items.put(bag,part)
		return true
	for k in list.size():
		if is_same(list[k],item):
			list.remove_at(k)
			break
	Items.put(bag,item)
	tidy_piles()
	return true

func haul(things:Array):
	for i in things:
		if i.id=="log":
			var one=Items.make("log")
			i.n-=1
			if i.n<=0:things.erase(i)
			bag.append(one)
			break
	tidy_piles()
	game.fx.play_sound("wood",.12,.8)

func tidy_piles():
	for k in range(piles.size()-1,-1,-1):
		if piles[k].things.is_empty() and not piles[k].has("who"):piles.remove_at(k)
	redraw_heaps()

func put_down_logs():
	for i in bag.duplicate():
		if Items.DEF[i.id].has("bulky"):drop(i)
	game.fx.play_sound("wood",.2,.6)

# Several things at once onto the ground.
func leave_at(p:Vector2,things:Array):
	# Down there nothing may lie about: it is put before the door.
	if depths.below:
		p=depths.vault.p+depths.door_at(depths.vault).rotated(depths.vault.yaw)+Vector2(-.9,0.).rotated(depths.vault.yaw)
		say(depths.Tale.say("eden.dropped"),6.)
		piles.append({"p":p.snappedf(.01),"y":snappedf(depths.vault.y+.2-L.y(p),.01),"things":things,"day":snappedf(time,.01)})
		redraw_heaps()
		return
	piles.append({"p":p.snappedf(.01),"y":snappedf(house.height,.01),"things":things,"day":snappedf(time,.01)})
	redraw_heaps()

# Into the bag as far as it goes, the rest at his feet.
func leave_or_gain(item:Dictionary):
	var each=Items.weight([item])/item.n
	var n=clampi(int((room()*1.2-Items.stowed(bag))/each),0,item.n)
	if n>0:
		var part=item.duplicate()
		part.n=n
		Items.put(bag,part)
	if n<item.n:
		item.n-=n
		leave_at(here()+Vector2(.35,.4),[item])

func open_place(place:Array):
	var things=person.portion(Loot.roll(place[0],place[1],time),place[1],3)
	var paper=papers.at([place[0]],place[1],key_of(place))
	if not paper.is_empty():things.append(paper)
	searched[key_of(place)]={"things":things,"day":snappedf(time,.01)}
	deeds.searched(place)
	if things.is_empty():say("Boş")
	else:
		havens.took(place[1],things)
		offers=find_offers()
		game.hud.life_screen.open_list(things,Loot.of(place[0])[0])
	unsaved=SAVE_EVERY

func step_in(place:Array):
	stop()
	var kind=place[0] if place[0] in ["car","tent","van"] else "house"
	home={"kind":kind,"kind_of":place[0],"p":place[1],"at":game.walker.hero.p,"key":key_of(place)}
	game.walker.hero.body.hide()
	game.walker.velocity=Vector2.ZERO
	game.fx.play_sound("panel",.12,.8)

# Down on the bed of a lean-to, looking out.
func crawl_in(k:int):
	stop()
	var s=shelters.list[k]
	home={"kind":"lean","kind_of":"lean","p":Shelter.place(s,Shelter.LYING),"at":game.walker.hero.p,"key":Vector2i.ZERO}
	settle_in()
	game.fx.play_sound("rustle",.3,.7)

# The figure where a lean-to holds it. Also after loading.
func settle_in():
	var walker=game.walker
	if house.inside and home.is_empty():
		walker.lift=house.height
		walker.pose()
		walker.hero.body.reset_physics_interpolation()
	arrival.settle()
	if not in_lean() and not up_high():return
	if up_high():
		walker.hero.p=home.p
		walker.lift=Builds.LOOKOUT+.03
		walker.velocity=Vector2.ZERO
		walker.going=0.
		walker.pose()
		walker.hero.body.reset_physics_interpolation()
		return
	walker.hero.p=home.p
	walker.velocity=Vector2.ZERO
	walker.going=0.
	var s=roof()
	if not s.is_empty():walker.face(Shelter.front(s))
	walker.pose()
	walker.motion.stance="sit"
	walker.hero.body.reset_physics_interpolation()

# How far his own roof keeps the rain off him, and his own house the storm out. 0..1.
var dry:=0.
var indoors:=0.

func up_high()->bool:
	return home.get("kind","")=="tower"

# How much more of the land is in view.
func outlook()->float:
	return (1.9 if on and (up_high() or fight.ahead>3.) else (1.45 if on and home.get("kind","")=="hut" else 1.))*creative.view()

func swing_door(k:Vector3i):
	var q=builds.pieces[k]
	var two=[k] if not q.has("hinge") else [k,builds.mate(k,q)]
	# Beside it he is taken along by the leaf; only right in the way he has to step aside.
	if q.open and two.any(func(o):return builds.gap(o,here())<.34):
		say("Kapının önünden çekil")
		return
	if q.open and q.has("hinge") and cars.list.any(func(c):return two.any(func(o):return Builds.middle(o).distance_to(c.p)<2.6)):
		say("Kapı arasında araç var")
		return
	q.open=not q.open
	if q.has("hinge"):builds.twin(k).open=q.open
	builds.touch(k)
	var leaves=builds.swing(k)
	var how=grip.begin(leaves,q.open)
	for i in leaves.size():leaves[i].work(1. if q.open else 0.,how[1]+.06*i,how[2],how[0])
	sense=0.

func climb(k:Vector3i):
	stop()
	home={"kind":"tower","kind_of":"tower","p":Builds.middle(k),"at":game.walker.hero.p,"key":Vector2i.ZERO}
	settle_in()
	game.fx.play_sound("wood",.2,1.2)

# Into the guard hut, to look out of its windows.
func keep_watch(k:Vector3i):
	stop()
	home={"kind":"hut","kind_of":"hut","p":Builds.middle(k),"at":game.walker.hero.p,"key":Vector2i.ZERO}
	game.walker.hero.body.hide()
	game.walker.velocity=Vector2.ZERO
	game.fx.play_sound("wood",.2,.95)

# On the bunk and asleep.
var on_bunk:=false
func lie_on(k:Vector3i):
	var q=builds.pieces[k]
	soft_bed=.66 if q.kind=="bunk" else .84
	lie_at(Builds.seat(q),.4+(house.height if q.has("room") else 0.)+(.1 if q.kind=="cot" else 0.),Vector2(Builds.NEXT[q.turn]).orthogonal().rotated(q.get("yaw",0.)))

# How good the bed in a house is.
var soft_bed:=.9
func lie_at(p:Vector2,lift:float,head:Vector2):
	stop()
	var walker=game.walker
	bed_from=walker.hero.p
	on_bunk=true
	walker.hero.p=p
	walker.lift=lift
	walker.velocity=Vector2.ZERO
	walker.going=0.
	walker.face(head)
	walker.pose()
	walker.hero.body.reset_physics_interpolation()
	sleep()
	if not body.asleep:get_up()

var bed_from:=Vector2.ZERO
func get_up():
	if not on_bunk:return
	on_bunk=false
	game.walker.lift=house.height
	game.walker.hero.p=bed_from
	game.walker.pose()
	game.walker.hero.body.reset_physics_interpolation()

func step_out():
	if home.is_empty():return
	doing={}
	resting=false
	game.walker.motion.left=0.
	game.walker.motion.stance=""
	game.walker.lift=0.
	game.walker.hero.p=game.walker.safe(home.at)
	home={}
	game.walker.hero.body.show()
	game.walker.pose()
	game.walker.hero.body.reset_physics_interpolation()
	game.fx.play_sound("panel",.12,.8)

# --- Fire -------------------------------------------------------------------------------

# Uses the spark once. Returns what it was, "" without any.
func strike()->String:
	var with=spark()
	if with=="torch" or creative.open_handed():return with
	if with!="" and Items.use(bag,with):
		if with!="fire_drill":game.fx.play_sound("match",.5)
		elif not has(with):say("Ateş çubuğun kırıldı")
		return with
	return ""

# How likely it is to catch in this weather. An ember from the drill needs it dry and still.
func chance(with:="matches",tinder:="grass")->float:
	var w=game.weather
	var open=1.-overhead()
	var bad=(.75*w.rain*(1.-.4*canopy)+.22*w.snowfall+.35*minf(1.,w.gust)*(1.-.5*lee))*open+.25*w.wetness
	if tinder=="cira":bad*=.55
	if with=="fire_drill":return clampf(.62+(.1 if tinder=="cira" else 0.)-1.5*bad,.03,.72)
	return clampf((1.1 if with=="torch" else .97)-bad,.05,.97)

func make_fire():
	var fuel=kindling()
	if fuel=="" or Items.count(bag,"stick")<3:return
	var hearth=builds.hearth_near(here())
	if hearth.is_empty():hearth=house.hearth_near(here())
	if hearth.is_empty() and builds.cover_at(here()+game.walker.hero.aim*.8)>0.:
		say("Çatı altında ateş için taş ocak gerek")
		return
	var with=strike()
	if with=="":return
	if dice.randf()>chance(with,fuel):
		if dice.randf()<.4:Items.take(bag,fuel)
		say("Rüzgâr ve ıslaklık alevi söndürdü" if game.weather.rain+game.weather.snowfall+game.weather.gust>.3 else ("Duman çıktı ama köz tutmadı" if with=="fire_drill" else "Tutuşmadı, yeniden dene"))
		return
	var p=game.walker.hero.p+game.walker.hero.aim*.95
	if L.dist(p)<.8 or fires.nearest(p,1.4)>=0 or game.walker.inside(p,.3):
		p=game.walker.safe(p+game.walker.hero.aim.orthogonal()*.8)
	Items.take(bag,fuel)
	Items.take(bag,"stick",3)
	var cold_one=-1 if hearth.is_empty() else fires.nearest(Builds.seat(hearth),.5)
	if not hearth.is_empty():p=Builds.seat(hearth)
	if cold_one>=0:fires.list[cold_one].merge({"wood":fires.list[cold_one].wood+3.*Items.DEF.stick.burn,"lit":true,"heat":.3,"damp":0.},true)
	else:
		var extra={}
		if not hearth.is_empty() and hearth.kind=="stove":
			extra={"stove":hearth.at,"y":hearth.level if hearth.has("room") else L.y(p),"mouth":p-Vector2(Builds.NEXT[hearth.turn]).rotated(hearth.get("yaw",0.))*.27,"roof":1.,"calm":1.}
			if hearth.has("room"):extra.room=hearth.room
		if hearth.has("grate"):extra=hearth.grate
		fires.start(p.snappedf(.01),3.*Items.DEF.stick.burn,extra)
	say("Ateş tuttu")
	deeds.lit_fire(with)
	unsaved=SAVE_EVERY

func light_fire(k:int):
	if k>=fires.list.size():return
	var with="torch" if fires.list[k].heat>.1 else strike()
	if with=="":return
	if dice.randf()>chance(with)*(1.-.5*fires.list[k].damp):
		say("Tutuşmadı, yeniden dene")
		return
	fires.list[k].lit=true
	fires.list[k].heat=.3
	deeds.lit_fire(with)

# --- Rest and sleep ---------------------------------------------------------------------

func rest():
	stop()
	hunt.aiming=false
	resting=true
	if in_lean():game.walker.motion.stance="sit"
	if home.is_empty():
		game.walker.motion.stance="sit"
		var k=fires.nearest(here(),2.6)
		if k>=0:game.walker.face((fires.list[k].p-here()).normalized())

func sleep():
	if body.tired<.3:
		say("Uykun yok")
		return
	if folk.hostile_near():
		say("Haydutlar yakındayken uyuyamazsın")
		return
	if undead.awake_near():
		say("Zombiler çok yakın, uyuyamazsın")
		return
	if mind.awake()!="":
		say(mind.awake(),6.)
		return
	stop()
	if flare>0.:works.torch(false)
	body.asleep=true
	fainted=false
	if not hidden():game.walker.motion.stance="lie"
	unsaved=SAVE_EVERY

func faint(why:String):
	stop()
	body.asleep=true
	fainted=true
	game.walker.motion.stance="lie" if in_lean() else "fall"
	say("Bayıldın" if why=="cold" else "Ayakta uyuyup yere yığıldın",7.)

func wake(text:=""):
	deeds.woke()
	body.asleep=false
	fainted=false
	haste=1.
	get_up()
	game.walker.motion.stance=idle_stance()
	say(text if text!="" else "Uyandın. Saat %s"%game.climate.clock(),6.)
	unsaved=SAVE_EVERY

func check_sleep():
	if fainted:
		if body.core>31.4 and body.tired<1.3:wake("Kendine geldin")
		return
	if body.tired<=.02:wake()
	elif body.core<35. and body.cold>.5:wake("Üşüyerek uyandın")
	elif game.climate.severe>.3 and not sheltered() and maxf(roof().get("cover",0.),overhead())<.5:wake("Fırtına seni uyandırdı")
	elif body.water>3.:wake("Susuzluktan uyandın")

# --- Time -------------------------------------------------------------------------------

# What of it sticks to him, and what he loses himself while a wound is open.
func blood_on(dt:float):
	stains.tick(dt)
	if bloody>0.:
		var off=dt*haste*24./game.climate.DAY_SECONDS*.04
		if home.is_empty() and not hidden():off+=dt*game.weather.rain*.006
		if swimming:off+=dt*.12
		bloody=maxf(0.,bloody-off)
	if body.bleeding>.008 and not body.asleep and not swimming:
		drip+=dt*(.35+game.walker.going*.8)*clampf(body.bleeding*22.,.3,1.6)
		if drip>1.:
			drip=0.
			stains.lay(here()+Vector2.from_angle(dice.randf()*TAU)*.14,0,clampf(.07+body.bleeding*1.3,.08,.2))

func step(dt:float,stick:Vector2,quick:bool):
	var walker=game.walker
	var m=walker.motion
	time=game.climate.time
	for k in range(notes.size()-1,-1,-1):
		notes[k][1]-=dt
		if notes[k][1]<=0.:notes.remove_at(k)
	if over!="":
		since+=dt
		walker.step(dt,game,Vector2.ZERO,false)
		return
	var goal=1.
	if body.asleep:goal=SLEEP_PACE
	elif resting:goal=REST_PACE
	elif doing.has("job"):goal=doing.pace
	haste=move_toward(haste,goal,dt*45.) if goal>haste else goal
	if angling.stage!="" and (stick.length()>.5 or not home.is_empty()):angling.stop("Oltayı topladın")
	elif angling.stage=="wait":goal=angling.PACE
	if angling.stage!="":haste=goal
	haste=maxf(haste,creative.rush())
	creative.guard()
	grip.step(dt,stick)
	builds.turn_doors(dt)
	echo.tick(here())
	wade(dt)
	blood_on(dt)
	if stick.length()>.25 and not body.asleep:
		if home.is_empty():
			if not astride():stop()
		elif in_lean() and stick.length()>.6 and doing.is_empty():step_out()
	if kit.gazing and stick.length()>.25 and home.is_empty():game.walker.face(stick.rotated(-game.walker.YAW).normalized())
	var free=not kit.gazing and home.is_empty() and doing.is_empty() and not body.asleep and not resting and m.weight.lie+m.weight.sit<.4
	var logs=0. if creative.light() else Items.burden(bag)
	if low and (swimming or body.asleep or resting or not home.is_empty()):low=false
	var run=quick and not low and logs<=0. and wet_to<.25 and not hunt.aiming and angling.stage=="" and not body.winded and body.breath>body.SPENT and body.leg()<.55
	var carried=load_share()
	if home.is_empty():
		walker.step(dt,game,stick if free and angling.stage=="" else Vector2.ZERO,run,body.able()*(1.-.3*carried)*maxf(.35,1.-.22*logs)*(.5 if hunt.aiming else 1.)*lasso.slows()*(.56+.16*skills.share("sneak") if low else 1.)*stroke()*fight.freedom()*(body.sprint_left() if run else 1.)*creative.pace())
		if astride():over_the_sill()
		at=walker.hero.p
	else:walker.going=0.
	if swimming:struggle(dt)
	else:body.breathe(dt,walker.going>2.9,walker.going>.3,carried+(.22 if kit.worn().get("id","")=="gasmask" else 0.))
	if over!="":return
	depths.step(dt)
	fate.step(dt)
	hush.tick(dt)
	deeds.tick(dt)
	onair.step(dt)
	if not depths.below:wild.step(dt)
	stock.step(dt)
	power.step(dt)
	story.tick(dt)
	arrival.step(dt)
	game.hud.life_screen.dial.step(dt)
	if not depths.below:undead.step(dt)
	if over!="":return
	folk.step(dt)
	if over!="":return
	if not depths.below:
		blaze.step(dt)
		if over!="":return
		events.step(dt)
		surge.step(dt)
	lasso.step(dt)
	hunt.step(dt)
	fight.step(dt)
	kit.step(dt)
	if over!="":return
	mind.feel(dt)
	lesson.step(dt)
	angling.step(dt)
	if over!="":return
	if doing.has("job"):works.step(dt)
	elif not doing.is_empty():
		doing.left-=dt
		if doing.left<=0.:finish()
	owed+=dt*haste
	if owed>=.1 or haste>2.:
		var h=owed/HOUR
		owed=0.
		live(h)
	if over!="":return
	look-=dt
	if look<=0.:
		look=1.
		look_around()
	sense-=dt
	if sense<=0.:
		sense=.12
		feel()
	unsaved+=dt
	if unsaved>=SAVE_EVERY:save(true)
	show_body(dt)

# Tyres that went through a pool print it on the road for some metres.
var red_tyres:=[0.,0.,0.,0.]
var tyre_at:=[Vector2.ZERO,Vector2.ZERO,Vector2.ZERO,Vector2.ZERO]
func roll_through():
	if game.sim.v.length()<1. or stains.list.is_empty():return
	for i in 4:
		var p:Vector2=game.car.marks[i]
		var gone=p.distance_to(tyre_at[i])
		if gone<.75:continue
		var way=p-tyre_at[i]
		tyre_at[i]=p
		if gone>3.:continue
		var wet=stains.deep_at(p)
		if wet>.2:red_tyres[i]=wet
		elif red_tyres[i]>.08:
			red_tyres[i]*=.8
			stains.lay(p-way*.5,3,.45*(.55+.45*red_tyres[i]),way,{"floor":-1,"y":game.sim.stand()})

# At the wheel: the body and the hours go on, the hands are busy.
func ride(dt:float):
	time=game.climate.time
	haste=creative.rush()
	creative.guard()
	for k in range(notes.size()-1,-1,-1):
		notes[k][1]-=dt
		if notes[k][1]<=0.:notes.remove_at(k)
	game.walker.hero.p=game.sim.p
	at=game.sim.p
	body.breathe(dt,false,false,0.)
	deeds.tick(dt)
	onair.step(dt)
	wild.step(dt)
	stock.step(dt)
	power.step(dt)
	story.tick(dt)
	arrival.step(dt)
	game.hud.life_screen.dial.step(dt)
	wild.run_over()
	undead.step(dt)
	undead.run_over()
	stains.tick(dt)
	roll_through()
	if over!="":return
	lasso.step(dt)
	hunt.step(dt)
	owed+=dt*haste
	if owed>=.1 or haste>2.:
		var h=owed/HOUR
		owed=0.
		live(h)
	if not driving():return
	look-=dt
	if look<=0.:
		look=1.
		look_around()
	sense-=dt
	if sense<=0.:
		sense=.3
		forage.refresh(here())
		cars.look_out()
		var hard=[]
		for f in fires.list:hard.append(Vector3(f.p.x,f.p.y,.3))
		lows.clear()
		short(hard,.35)
		hard.append_array(short(shelters.discs(),1.2))
		hard.append_array(builds.discs(here()))
		hard.append_array(cars.discs(here(),cars.driving))
		hard.append_array(short(larder.discs(),1.5))
		hard.append_array(story.discs(here()))
		hard.append_array(havens.discs())
		game.sim.extra=hard
		cars.show_near(here())
	unsaved+=dt
	if unsaved>=SAVE_EVERY:save(true)

# Thrown against the belt or the wheel.
func jolted(energy:float):
	if energy<.3 or dice.randf()>energy*1.3:return
	var hard=energy>.62
	body.hurt("chest" if dice.randf()<.55 else ("head" if dice.randf()<.5 else "arm_l"),"deep" if hard and dice.randf()<.3 else ("cut" if dice.randf()<.35 else "bruise"),clampf(energy*.6,.2,.6))
	body.health-=.32*maxf(0.,energy-.4)
	say("Çarpmada yaralandın",5.)

# Things a lamp shines over, and how tall they are (drive/lights.gd).
var lows={}
func short(list:Array,high:float)->Array:
	for d in list:lows[d]=high
	return list

# What is around him: plants, things to do, things in the way, a roof.
func feel():
	forage.refresh(here())
	offers=find_offers()
	game.walker.extra.clear()
	lows.clear()
	for f in fires.list:game.walker.extra.append(Vector3(f.p.x,f.p.y,.38))
	short(game.walker.extra,.35)
	game.walker.extra.append_array(short(shelters.discs(),1.2))
	game.walker.extra.append_array(builds.discs(here()))
	cars.look_out()
	cars.show_near(here())
	game.walker.extra.append_array(cars.discs(here()))
	game.walker.extra.append_array(short(larder.discs(),1.5))
	game.walker.extra.append_array(story.discs(here()))
	game.walker.extra.append_array(short(folk.discs(here()),1.5))
	game.walker.extra.append_array(short(events.discs(here()),1.15))
	dry=1. if house.inside else overhead()
	var walls=builds.room_at(here())
	indoors=0. if walls.is_empty() or up_high() else walls.closed*walls.roofed
	if house.inside:indoors=.6 if house.drafty() else 1.

func live(h:float):
	var c=game.climate
	fires.burn(h,game.weather.rain+.35*game.weather.snowfall,minf(1.,game.weather.gust))
	shelters.age(h/24.,h*maxf(0.,game.climate.severe-.2))
	works.burn(h)
	builds.age(h/24.,h*maxf(0.,game.climate.severe-.2))
	builds.tick(h,here())
	cars.rest(h)
	larder.age(h)
	farm.hours(h)
	stock.hours(h)
	power.hours(h)
	stations.hours(h)
	wear_clothes(h)
	if over!="":return
	story.hours(h)
	if not depths.below:
		wild.night(h)
		undead.hours(h)
		folk.hours(h)
		blaze.hours(h)
		events.hours(h)
		surge.hours(h)
	mind.hours(h)
	if body.asleep:body.rest(h*mind.slumber(),bed())
	if not is_equal_approx(game.walker.figure.girth,body.girth()):dress()
	var was=creative.before()
	for e in creative.after(was,body.tick(h,around(),watts())):
		match e[0]:
			"die":
				die(e[1])
				if over!="":return
			"faint":
				if driving():game.change_seat(false)
				faint(e[1])
			"note":say(e[1])
			"ill":say(ILL[e[1]],7.)
			"well":say(WELL[e[1]],6.)
			"healed":deeds.healed(e[1])
			"cough":
				if not body.asleep and not driving():game.walker.motion.act("cough",1.2)
				game.fx.play_sound("cough",.25+.35*e[1],.97)
			"sick":
				if body.asleep and not fainted:wake("Miden bulanarak uyandın")
				stop()
				game.walker.motion.act("sick",3.4)
				game.fx.play_sound("cough",.4,.72)
				say("Kustun")
	if body.asleep:check_sleep()
	if c.severe>.3 and not body.asleep and not sheltered() and overhead()<.5:say("Fırtına: açıkta kalma",2.)

# Clothes wear through, those on the feet and legs the fastest, and more so at work.
const THREADS:=.0011
func wear_clothes(h:float):
	if creative.open_handed():return
	var hard=.35+smoothstep(90.,330.,watts())*1.2
	for slot in body.worn:
		if slot in ["back","face"]:continue
		var i=body.worn[slot]
		var by=h*THREADS*hard*({"feet":1.8,"legs":1.3,"hands":1.5}.get(slot,1.))*(.5 if Items.DEF[i.id].has("guard") else 1.)
		var was=i.get("hole",0.)
		i.hole=minf(1.,was+by)
		if was<=.65 and i.hole>.65:say("%s delik deşik oldu, yamamak gerek"%Items.DEF[i.id].name,6.)

# A tear from teeth or thorns in what covers this place.
func tear_at(place:String,by:float):
	var on_it=fight.WORN[place].filter(func(s):return body.worn.has(s))
	if on_it.is_empty():return
	var i=body.worn[on_it[dice.randi()%on_it.size()]]
	i.hole=snappedf(minf(1.,i.get("hole",0.)+by*(.5 if Items.DEF[i.id].has("guard") else 1.)),.001)

const ILL:={"flu":"Burnun akıyor, boğazın ağrıyor: üşüttün","lungs":"Her nefes batıyor: zatürre oldun","poison":"Miden bulanıyor: yediğin ya da içtiğin dokundu","pus":"Yaran kızardı ve zonkluyor: iltihaplandı"}
const WELL:={"flu":"Soğuk algınlığın geçti","lungs":"Zatürreyi atlattın","poison":"Miden düzeldi"}

# A tree or pole came down here: [from, to].
func struck(from:Vector2,to:Vector2):
	if not on:return
	if builds.crushed(from,to):
		say("Ağaç yapının üstüne devrildi",6.)
		game.fx.play_sound("wood",.7,.7)
	if over!="" or not home.is_empty() or house.inside or overhead()>.5:return
	var p=game.walker.hero.p
	if p.distance_to(Geometry2D.get_closest_point_to_segment(p,from,to))>.75:return
	body.hurt("head" if dice.randf()<.3 else ("chest" if dice.randf()<.4 else "leg_l"),"deep",.4)
	body.health-=.22
	if body.asleep:wake()
	say("Üstüne ağaç devrildi")

const MARK:={"head":Vector3(.05,1.62,-.09),"chest":Vector3(.06,1.24,-.13),"arm_l":Vector3(-.21,1.26,-.03),"arm_r":Vector3(.21,1.26,-.03),"leg_l":Vector3(-.09,.7,-.08),"leg_r":Vector3(.09,.7,-.08)}
func show_body(dt:float):
	var m=game.walker.motion
	m.cold=smoothstep(.35,.8,maxf(body.cold,smoothstep(36.2,34.6,body.core)))
	m.shiver=maxf(body.shiver,.3*smoothstep(.5,1.,mind.panic))
	m.winded=smoothstep(.45,.08,body.breath/maxf(.2,body.lung_room()))
	m.weary=maxf(body.tired_out(),.8*smoothstep(1300.,2300.,body.food))
	m.limp=body.limp()
	m.sling=smoothstep(.45,.6,body.arm())
	game.walker.carry=works.in_hand() if not swimming else ""
	m.low=1. if low or astride() else 0.
	var gun=Fight.GUN.has(hunt.arm)
	m.aim=1. if hunt.aiming or gun and hunt.poised>5.2 else 0.
	m.alert=1. if gun and hunt.poised>0. else 0.
	if hunt.arm!="":m.arm={"revolver":"pistol","rifle":"shotgun","sawn":"shotgun","carbine":"shotgun","smg":"shotgun","grenade":"molotov"}.get(hunt.arm,hunt.arm)
	m.pull=hunt.pull
	m.whirl=lasso.spun
	# Thrown from where it was, not from where the next round will begin.
	if hunt.aiming:m.aloft=lasso.aloft()
	m.tug_of=minf(1.,undead.holding)
	m.fishing=1. if angling.stage!="" else 0.
	m.tug=clampf(angling.strain,0.,1.) if angling.stage=="fight" else 0.
	m.warming=1. if resting and fires.warmth(here())>3. else 0.
	game.walker.soak=body.wetness()

# Once per drawn frame.
func draw(dt:float):
	if not on:return
	fires.draw(dt,game)
	works.draw(dt)
	builds.draw(here())
	house.draw(dt)
	wild.draw(dt)
	power.draw()
	stations.draw(dt)
	hunt.draw()
	lasso.draw()
	undead.draw(dt)
	stains.draw(dt)
	folk.draw(dt)
	blaze.draw(dt)
	events.draw(dt)
	surge.draw(dt)
	angling.draw()
	var marks=PackedVector4Array()
	marks.resize(6)
	for k in mini(6,body.wounds.size()):
		var w=body.wounds[k]
		var p=MARK[w.at]
		marks[k]=Vector4(p.x,p.y,p.z,-.05 if w.band>0 else .02+.045*w.depth)
	game.walker.figure.material.set_shader_parameter("marks",marks)

# --- Heaps and the dead -----------------------------------------------------------------

func redraw_heaps():
	for k in heaps.keys():
		var there=false
		for q in piles:there=there or (q.p==k and heaps[k].get_meta("look","")==(works.heap_look(q.things) if not q.has("who") else ""))
		if there:continue
		heaps[k].queue_free()
		heaps.erase(k)
	for q in piles:
		if heaps.has(q.p):continue
		var node=Node3D.new()
		add_child(node)
		node.position=L.xyz(q.p,q.get("y",0.))
		heaps[q.p]=node
		if q.has("who"):
			var f=Figure.new()
			if q.has("look"):Person.colour(f,q.look)
			f.build(node,q.who)
			node.rotation.y=q.get("turn",0.)
			var m=Motion.new(f)
			m.stance="fall"
			m.snap()
			m.tick(0.)
			node.set_meta("figure",f)
			continue
		var b=Batch.new()
		b.chill=L.cold(q.p)
		b.tag=Vector2(5.,.2)
		works.heap(b,q.things)
		node.set_meta("look",works.heap_look(q.things))
		b.put(node,game.scene.mat)

# Materials of the dead lit like everything else.
# Those whose blood is warm, for glasses that see it.
func warm_ones()->Array:
	return [game.walker.figure.material]+wild.lit()+folk.lit()

func lit()->Array:
	var out=house.lit()+cars.materials()+wild.lit()+undead.lit()+folk.lit()+blast.lit()+stains.lit()
	for h in heaps.values():
		if h.has_meta("figure"):out.append(h.get_meta("figure").material)
	return out
