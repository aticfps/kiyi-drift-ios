extends RefCounted
# The creative mode: a world of its own, apart from the survivor's, where everything can be
# had, placed and tried at once. It is the survival game with its rules loosened, so what is
# tried here is the real thing. Kept in a file of its own. life/palette.gd is its panel.
const L=preload("res://world/land.gd")
const Items=preload("res://life/items.gd")
const Beasts=preload("res://life/beasts.gd")
const Mechanic=preload("res://drive/mechanic.gd")
const Makes=preload("res://drive/makes.gd")
const Farm=preload("res://life/farm.gd")
const Story=preload("res://life/story.gd")
const Skills=preload("res://life/skills.gd")
const Fight=preload("res://life/fight.gd")
const Finder=preload("res://world/finder.gd")
# Each can be put back to how survival has it, to try that as well.
const RULES:={"god":true,"needs":true,"free":true,"light":true,"fuel":true,"unseen":false,"quick":false,"flow":1.,"pace":1.,"view":1.,"sky":0,"paint":0}
# falling, cloud, severe, omen, then the kind of storm (world/climate.gd), heat, cold and fog;
# the first is the weather of the calendar. Saves keep the number: new ones go to the end.
const SKIES:=[[],[0.,0.,0.,0.],[0.,.8,0.,0.],[.7,.95,0.,0.],[1.,1.,1.,0.],[.75,1.,1.,0.,1,0.,0.,0.],[.1,.5,1.,0.,2,0.,0.,0.],[1.,1.,1.,0.,3,0.,0.,0.],[0.,.55,0.,0.,0,0.,0.,1.],[0.,0.,0.,0.,0,1.,0.,0.],[0.,0.,0.,0.,0,0.,1.,0.]]
const SKY_NAMES:=["Takvimdeki","Açık","Bulutlu","Yağış","Fırtına","Dolu","Kuru fırtına","Sağanak","Sis","Sıcak dalgası","Ayaz"]
# What stays as it is while he has no needs.
const STILL:=["core","skin","water","food","reserve","protein","vitamin","kilo","tired","spent","cold","hot","shiver","sweat"]
const START:=[["axe",1],["knife",1],["hammer",1],["shovel",1],["flashlight",1],["lighter",1],["wrench",1]]

var life
var game
var on:=false
# "free" or "snow": the free drive. It is this mode begun behind the wheel, in the world of
# the menu and without a save: everything there is anywhere is there too.
var ride:=""
# The checks of driving alone turn it off (tests/check.gd).
static var rides:=true
var rules:=RULES.duplicate()
# A piece goes up whole as soon as it is put down.
var whole:=false
# Where the next wound goes.
var place:="arm_l"
var serial:=0

func setup(to):
	life=to
	game=to.game

static func file_of(file:String)->String:
	return file.get_basename()+"_yaratici."+file.get_extension()

func begin(way:=""):
	on=true
	ride=way
	rules=RULES.duplicate()
	whole=false

func finish():
	on=false
	ride=""
	whole=false
	apply()

func pack()->Dictionary:
	return {"rules":rules,"serial":serial}

func unpack(from:Dictionary):
	rules=RULES.duplicate()
	var kept=from.get("rules",{})
	for k in kept:
		if rules.has(k) and typeof(rules[k])==typeof(kept[k]):rules[k]=kept[k]
	serial=from.get("serial",0)

# Someone new here: nobody in particular, able to do everything, on open land by a village.
func first()->Vector2:
	life.person.rules=life.Person.MIDDLE.duplicate()
	life.person.rules.dead=0
	life.person.rules.rob=0
	life.person.add_up()
	skill(Skills.STEPS.size())
	for q in START:Items.put(life.bag,thing(q[0],q[1]))
	if ride!="":life.person.rules.dead=1
	life.person.add_up()
	apply()
	return field() if ride=="" else game.sim.p

# Behind the wheel, engine running, where the car of the menu stands.
func seat():
	var c=Mechanic.blank(game.sim.p,game.sim.yaw)
	mend(c)
	c.fuel=Makes.of(c).fuel
	c.paint=rules.paint
	c.mine=true
	c.on=true
	c.seen=life.time
	life.cars.claim(c)
	life.cars.board(c)
	game.sim.power=1.

# Out of the water again, as if it had never been in.
func dry():
	if ride=="":return
	var c=life.cars.driving
	mend(c)
	c.on=true
	life.cars.from=game.sim.p

# Out of the pause screen: the car whole and on the road, or brought to him where he walks.
func tidy():
	var c=life.cars.driving
	if c==null:
		c=near_car()
		if c==null:
			for o in life.cars.list:if o.get("mine",false) and (c==null or o.get("seen",0.)>c.get("seen",0.)):c=o
			if c==null:c=car("coupe")
			if c.is_empty():return
			var p=spot(5.,2.9)
			if p!=Vector2.INF:
				life.cars.claim(c)
				c.p=p.snappedf(.01)
				if is_same(life.cars.shown,c):life.cars.shown=null
		if life.house.inside:life.house.drop()
		game.board_car(c)
	mend(c)
	c.fuel=maxf(c.fuel,Makes.of(c).fuel*.5)
	c.on=true
	life.cars.load_sim(c)
	game.recover()
	game.sim.power=1.
	life.cars.from=game.sim.p
	life.cars.store()

static var meadow:=Vector2.INF
static func field()->Vector2:
	if meadow!=Vector2.INF:return meadow
	var n=L.nearest_node(Vector2.ZERO)
	var from=Vector2.ZERO if n.is_empty() else n.p
	var most=0. if n.is_empty() else n.radius+25.
	meadow=L.find(from,12.,60,func(q):
		if q.distance_to(from)<most or L.slope(q).length()>.09:return false
		var road=absf(L.road_at(q)[0])
		if road<12. or road>70. or L.dist(q)<45.:return false
		var s=L.sample(q)
		return s[3]<.12 and s[4]<.2)
	if meadow==Vector2.INF:meadow=L.camps[0]
	return meadow

# --- The rules --------------------------------------------------------------------------

func rule(what:String)->bool:
	return on and rules[what]
func god()->bool:return rule("god")
func easy()->bool:return rule("needs")
func open_handed()->bool:return rule("free")
func light()->bool:return rule("light")
func unseen()->bool:return rule("unseen")
func quick()->bool:return rule("quick")
func pace()->float:return rules.pace if on else 1.
func view()->float:return rules.view if on else 1.
# How fast the sky goes; above 1 the whole life goes along (life.haste).
func sun()->float:return 0. if on and rules.flow<=0. else 1.
func rush()->float:return maxf(1.,rules.flow) if on else 1.

# After loading, and whenever a rule changes.
func apply():
	life.body.whole=god()
	var want=SKIES[rules.sky] if on else []
	if game.climate.forced!=want:
		game.climate.forced=want
		game.climate.refresh()

# Rows of what something takes: all of it counts as there, nothing has to be learned.
func eased(needs:Array)->Array:
	if not open_handed():return needs
	var out=[]
	for n in needs:
		if n.size()>2 and n[2].has("rank"):continue
		var q=n.duplicate()
		q[1]=true
		if q.size()>2 and q[2].has("want"):
			q[2]=q[2].duplicate()
			q[2].have=maxi(q[2].have,q[2].want)
		out.append(q)
	return out

# Every step: nothing kills him, nothing wears him down.
func guard():
	if not on:return
	var b=life.body
	if rules.god:
		b.health=1.
		b.dead=""
		life.under=0.
	if rules.needs:
		b.breath=b.lung_room()
		b.winded=false
		life.numb=0.

# Around the hours of the body.
func before()->Dictionary:
	var out={}
	if easy():
		for k in STILL:out[k]=life.body.get(k)
	return out

func after(was:Dictionary,events:Array)->Array:
	if was.is_empty():return events
	for k in was:
		if k=="tired" and life.body.asleep:continue
		life.body.set(k,was[k])
	return events.filter(func(e):return e[0]!="faint")

# --- Things -----------------------------------------------------------------------------

# One of these as good as it gets, ready to use.
func thing(id:String,n:=1)->Dictionary:
	var d=Items.DEF[id]
	var out=Items.make(id,n)
	if d.has("days"):out.born=snappedf(life.time,.01)
	if d.has("dries"):out.born=snappedf(life.time-d.dries,.01)
	if d.has("empties"):out.full=1.
	if Fight.GUN.has(id):out.load=Fight.GUN[id].holds
	match id:
		"hen":return life.stock.under_arm(life.stock.alive({"kind":Beasts.HEN,"male":false,"p":life.here(),"yaw":0.,"tone":life.dice.randf()}))
		"book":out=Skills.book(life.dice)
		"magazine":out=Skills.Gadgets.paper(life.dice.randi()%Skills.Gadgets.ISSUES.size())
		"letter":out=Story.letter(life.dice.randi()%Story.Tale.letters())
		"seeds":out=Farm.packet(life.dice)
		"generator":out.merge({"wear":1.,"petrol":5.})
		"radio","field_radio","nvg","heatgog","power_drill","grinder":out.charge=1.
		"chainsaw":out.petrol=life.tools.TANK
		"gasmask":out.filter=1.
		"battery":out.merge({"health":1.,"charge":1.})
		"tyre":out.merge({"wear":1.,"air":1.})
		"belt","tow_rope":out.wear=1.
		"oil","antifreeze":out.vol=4.
		"canister":out.merge({"petrol":life.cars.CAN,"stale":0.})
		"bucket":out.water=Farm.BUCKET
	return out

# Whether several lie in one heap (Items.put).
static func heaps(item:Dictionary)->bool:
	return not (item.has("left") or item.has("full") or item.has("fuel") or Items.DEF[item.id].has("slot") or Items.DEF[item.id].has("own"))

# Everything there is: [thing, page]. Letters, books and seeds one by one.
const SHELVES:=["HEPSİ","SİLAH","ALET","GİYSİ","YİYECEK","SAĞLIK","MALZEME","ARAÇ","KİTAP"]
const PARTS:=["battery","tyre","belt","oil","antifreeze","canister","tow_rope","wrench","jack","pump","hose","lamp","generator","coolbox","heater","bulb","wire","solar"]
func shelf(id:String,item:Dictionary)->String:
	if id in PARTS:return "ARAÇ"
	if id in ["letter","book","magazine","seeds","novel","paper"]:return "KİTAP"
	if Items.DEF[id].get("tool","") in ["pick","sledge","rake","fork","driver","motor","sickle","spade"] or id=="multitool":return "ALET"
	if Fight.HAND.has(id) or Fight.GUN.has(id) or id in ["bow","arrow","fletched","spear","sling","lasso","molotov","grenade","mil_rounds","rounds","shells","cartridges","gun_oil"] or Fight.FIT.has(id):return "SİLAH"
	return game.hud.life_screen.cards.pouch(item)

func stock()->Array:
	var out=[]
	for id in Items.DEF:
		var all=[]
		match id:
			"letter":
				for k in range(-2,Story.Tale.letters()):all.append(Story.letter(k))
			"book":
				for s in Skills.WHAT:if s!="electro":all.append({"id":"book","n":1,"about":s,"name":Skills.title(s)})
				for k in 3:all.append(Skills.Gadgets.book(k+1))
			"magazine":
				for k in Skills.Gadgets.ISSUES.size():all.append(Skills.Gadgets.paper(k))
			"seeds":
				for c in Farm.PACKETS:all.append(Farm.packet_of(c))
			_:all.append(thing(id))
		for item in all:out.append([item,shelf(id,item)])
	return out

func give(item:Dictionary,n:int):
	for k in (1 if heaps(item) else n):
		var one=item.duplicate(true)
		one.n=n if heaps(item) else 1
		Items.put(life.bag,one)

func wear(item:Dictionary):
	var slot=Items.DEF[item.id].slot
	var old=life.body.worn.get(slot)
	if old!=null:Items.put(life.bag,old)
	life.body.worn[slot]=item.duplicate(true)
	life.dress()

# Into the hand, with something to shoot.
func hold(item:Dictionary):
	if not life.has(item.id):give(item,1)
	var ammo={"bow":"arrow"}.get(item.id,Fight.GUN[item.id].ammo if Fight.GUN.has(item.id) else "")
	if ammo!="" and not life.has(ammo):give(thing(ammo),30)
	life.hunt.take_up(item.id)

# --- Places to put something ------------------------------------------------------------

func ahead()->Vector2:
	return Vector2.UP.rotated(game.sim.yaw) if life.driving() else game.walker.hero.aim.normalized()

# Free ground this far in front of him, this wide around.
func spot(far:float,wide:float)->Vector2:
	var me=life.here()
	return L.find(me+ahead()*far,1.1,22,func(q):return q.distance_to(me)>wide+1.2 and clear(q,wide))

func clear(q:Vector2,wide:float)->bool:
	if L.dist(q)<wide+.6 or L.slope(q).length()>.5 or life.house.nearest(q,wide)!=null:return false
	for o in game.scene.solids_near(q,wide+3.)+life.builds.discs_within(q,wide+3.):
		if q.distance_to(Vector2(o.x,o.y))<o.z+wide:return false
	return not life.cars.all().any(func(c):return life.cars.gap(c,q)<wide)

# --- Cars -------------------------------------------------------------------------------

# state 0: ready to go, 1: parts missing, 2: a wreck.
func car(kind:String,state:=0)->Dictionary:
	var p=spot(7.,2.9)
	if p==Vector2.INF:return {}
	var yaw=snappedf(Vector2.UP.angle_to(ahead().orthogonal()),.001)
	var c
	if state==0:
		c=Mechanic.blank(p.snappedf(.01),yaw)
		c.kind=kind
		mend(c)
		c.fuel=Makes.of(c).fuel
	else:
		var r=RandomNumberGenerator.new()
		r.randomize()
		c=Mechanic.find(r,p.snappedf(.01),yaw,kind)
		if state==2:
			c.damage=.9
			c.engine=.95
			c.lamps=[0.,0.]
			c.tails=[0.,0.]
	c.paint=rules.paint
	c.seen=life.time
	c.mine=true
	life.cars.claim(c)
	life.cars.show_near(life.here())
	return c

static func mend(c:Dictionary):
	for k in ["damage","engine","pull","stale"]:c[k]=0.
	c.merge({"battery":{"health":1.,"charge":1.},"belt":1.,"oil":Mechanic.OIL,"water":Mechanic.WATER,"glycol":.5,"lamps":[1.,1.],"tails":[1.,1.],"corners":[0.,0.,0.,0.],"bend":[0.,0.],"dents":[],"toe":[0.,0.,0.,0.],"wired":true,"leak":false},true)
	for i in 4:c.tyres[i]={"wear":1.,"air":1.}

# The one he sits in or stands next to.
func near_car():
	if life.driving():return life.cars.driving
	return life.cars.nearest(life.here(),14.)

func to_car(what:String)->String:
	var c=near_car()
	if c==null:return "Yakında araç yok"
	if life.driving():life.cars.store()
	match what:
		"mend":mend(c)
		"fill":
			c.fuel=Makes.of(c).fuel
			c.stale=0.
		"harm":
			c.damage=minf(1.,c.damage+.35)
			c.engine=minf(.9,c.engine+.2)
			c.lamps=[0.,c.lamps[1]]
			if c.tyres[1]!=null:c.tyres[1].air=0.
		"paint":c.paint=rules.paint
		"drop":
			if life.driving():return "Önce araçtan in"
			life.cars.claim(c)
			life.cars.list.erase(c)
			if is_same(life.cars.shown,c):life.cars.shown=null
	var there=life.cars.shown
	if there!=null and is_same(there,c):
		var v=game.sim.v
		life.cars.load_sim(c)
		if life.driving():
			game.sim.v=v
			game.sim.power=1. if c.on else 0.
		if what=="mend":
			game.car.panels.repair()
			game.grime.clear()
			c.grime=[]
		life.cars.stand(game.car,c)
	life.cars.show_near(life.here())
	return {"mend":"Araç onarıldı","fill":"Depo dolu","harm":"Araç hasarlandı","paint":"Boyandı","drop":"Araç kaldırıldı"}[what]

# --- The living and the dead ------------------------------------------------------------

func animals(kind:int,n:int)->Dictionary:
	var p=spot(11.,1.2)
	if p==Vector2.INF:return {}
	serial+=1
	# A cell no herd of the land will ever have.
	return life.wild.raise(Vector2i(900000+serial,0),{"kind":kind,"n":n,"points":[p,p,p,p,p,p],"seed":serial*7919},n,p)

func tame(kind:int)->Dictionary:
	var p=spot(4.,.8)
	if p==Vector2.INF:return {}
	serial+=1
	var a=life.stock.tame(life.wild.beast(kind,p,serial*7919))
	life.stock.list.append(a)
	return a

# Shot already, to skin.
func game_of(kind:int)->Dictionary:
	var p=spot(3.,.8)
	if p==Vector2.INF:return {}
	serial+=1
	var b=life.wild.beast(kind,p,serial*7919)
	var c=life.wild.drop(b)
	c.tone=b.tone
	return c

func zombies(kind:int,n:int)->int:
	var u=life.undead
	var made=0
	for i in n:
		if u.list.size()>=u.MOST:break
		var way=ahead().rotated((i-(n-1)*.5)*minf(.35,TAU/maxf(1.,n)))
		for tries in 12:
			var p=life.here()+way.rotated(life.dice.randf_range(-.2,.2))*(11.+life.dice.randf()*5.+tries*.8)
			if not u.good(p):continue
			var z=u.rise(p,kind if kind>=0 else u.kind_for(life.dice.randf()),life.dice.randi()%997)
			z.yaw=Vector2.UP.angle_to(life.here()-p)
			z.aim=z.yaw
			made+=1
			break
	return made

func clear_all():
	life.undead.list.clear()
	life.undead.coming.clear()
	life.undead.bodies.clear()
	for c in life.wild.herds:
		for a in life.wild.herds[c].list:a.gone=true
	life.wild.herds.clear()
	life.wild.dead.clear()
	for z in life.folk.list.duplicate():life.folk.vanish(z)
	life.events.march={}
	life.events.heli={}

# --- Buildings --------------------------------------------------------------------------

# All the steps of a piece at once.
func complete(k:Vector3i):
	var b=life.builds
	var q=b.pieces[k]
	q.n=b.steps(q.kind)
	q.fit=1.
	if q.kind in b.ELECTRIC:q.merge(life.power.claim(q.kind,b.middle(k)),true)
	if q.kind=="generator":q.petrol=5.
	if q.kind in b.WORKSHOP:q.load={}
	if q.kind=="bed":q.merge(Farm.fresh())
	if b.STORES.has(q.kind):q.store=[]
	if q.has("hinge"):b.twin(k).merge({"n":q.n,"fit":1.},true)
	b.touch(k)
	life.works.settle_walker()

func raze()->String:
	var found=life.builds.at_hand(life.here(),func(_q):return true)
	if found.is_empty():return "Yakında yapı yok"
	var name=life.builds.KIND[life.builds.pieces[found[0]].kind].name
	life.builds.raze(found[0],0.)
	return "%s kaldırıldı"%name

# --- The world --------------------------------------------------------------------------

func fire()->bool:
	var p=spot(2.,.5)
	if p==Vector2.INF:return false
	life.fires.start(p.snappedf(.01),8.)
	return true

func burn()->bool:
	var p=spot(14.,.4)
	return p!=Vector2.INF and life.blaze.ignite(p,40.)

# To another moment, always forward: nothing he has is then from the future.
func jump_to(t:float):
	life.began+=t-life.time
	life.time=t
	game.set_date(t)
	game.weather.reset(game.climate)
	life.body.whole=god()

func to_hour(h:float):
	var t=floorf(life.time)+h/24.
	jump_to(t if t>life.time+.002 else t+1.)

# Its fourth day, at the hour it is now.
func to_season(k:int):
	var t=floorf(life.time/32.)*32.+k*8.+3.+fposmod(life.time,1.)
	jump_to(t if t>life.time+.5 else t+32.)

# Another day of this season, always ahead.
func to_day(k:int):
	var t=floorf(life.time/8.)*8.+k+fposmod(life.time,1.)
	jump_to(t if t>life.time+.02 else t+32.)

func snow(cm:float):
	game.climate.depth.fill(cm)
	game.climate.crown.fill(minf(cm*.8,game.climate.CROWN))

# --- Going somewhere --------------------------------------------------------------------

const PLACES:=[["field","TEST ALANI"],["camp","ORMAN KAMPI"],["village","KÖY"],["town","KASABA"],["big","İLÇE"],["city","ŞEHİR"],["road","YOL"],["bridge","KÖPRÜ"],["river","NEHİR"],["lake","GÖL"],["kıyı","SAHİL"],["orman","ORMAN"],["dağ","DAĞ"],["yayla","YAYLA"],["bataklık","BATAKLIK"],["bozkır","BOZKIR"],["ova","OVA"],["airport","HAVAALANI"],["port","LİMAN"],["base","ASKERÎ ÜS"],["bunker","SIĞINAK"],["vault","YERALTI ÜSSÜ"],["depot","SU DEPOSU"],["mill","DEĞİRMEN"],["tower","SU KULESİ"],["pier","İSKELE"],["haven","YERLEŞİM"],["isle","ADA"],["post","KONTROL NOKTASI"],["lookout","GÖZETLEME KULESİ"],["stadium","STADYUM"],["zoo","HAYVANAT BAHÇESİ"],["fair","LUNAPARK"]]

# All of it by headings: what is named here, and all kinds the world itself lists.
static func places()->Array:
	var out=[]
	for g in [["ARAZİ",["field","camp","river","lake","kıyı","orman","dağ","yayla","bataklık","bozkır","ova"]],["YERLEŞİM",["village","town","big","city","haven","isle","post","lookout"]],["TEK BAŞINA",["airport","port","base","bunker","vault","depot","mill","tower","pier"]]]:
		out.append([g[0],PLACES.filter(func(q):return q[0] in g[1]).map(func(q):return [low(q[1]),q[0]])])
	out.append_array(Finder.groups())
	out[-2][1].append_array([["Yol","road"],["Köprü","bridge"]])
	return out

static func low(text:String)->String:
	var out=text.left(1)
	for ch in text.substr(1):out+={"I":"ı","İ":"i"}.get(ch,ch.to_lower())
	return out

# The nearest one that he is not at already; again and it is the next.
func find_place(what:String)->Vector2:
	var me=life.here()
	if ":" in what:return Finder.find(me,what)
	match what:
		"field":return field()
		"camp":
			var all=Array(L.camps).filter(func(c):return c.distance_to(me)>60.)
			all.sort_custom(func(a,b):return a.distance_squared_to(me)<b.distance_squared_to(me))
			return all[0]
		"village","town","big","city":return town(me,{"village":1,"town":2,"big":3,"city":4}[what])
		"airport","port","base","bunker","vault","depot","mill","tower","pier":return landmark(me,what)
		"haven","isle","post","lookout":return settlement(me,what)
		"stadium","zoo","fair":return grand(me,what)
		"road":return L.road_spot(me)[0]
		"bridge":return bridge(me)
		"river":return L.find(me,45.,70,func(q):
			if q.distance_to(me)<120.:return false
			var d=L.river(q)
			return d>5. and d<45. and L.slope(q).length()<.35 and L.dist(q)>4.)
		"lake":return L.find(me,45.,70,func(q):
			if q.distance_to(me)<120.:return false
			var d=L.still_distance(q)
			return d>4. and d<40. and L.slope(q).length()<.35 and L.dist(q)>3.)
	return L.find(me,70.,70,func(q):return q.distance_to(me)>200. and L.dist(q)>8. and L.slope(q).length()<.35 and L.biome(q)==what)

static func town(me:Vector2,size:int)->Vector2:
	var c=Vector2i((me/L.CELL).floor())
	var best={}
	for ring in 12:
		for i in range(-ring,ring+1):
			for j in range(-ring,ring+1):
				if maxi(absi(i),absi(j))!=ring:continue
				var n=L.node(c.x+i,c.y+j)
				if n.is_empty() or n.size!=size or n.p.distance_to(me)<n.radius*1.2:continue
				if best.is_empty() or n.p.distance_to(me)<best.p.distance_to(me):best=n
		if not best.is_empty() and ring>0:break
	if best.is_empty():return Vector2.INF
	return L.find(best.p,5.,60,func(q):
		var road=absf(L.road_at(q)[0])
		return road>3. and road<9. and L.dist(q)>4.)

# The nearest that somebody still lives in, at its gate; a fallen one only where there is no other.
static func settlement(me:Vector2,kind:String)->Vector2:
	var S=L.Landmark.Safe
	var c=S.cell_of(me)
	var best={}
	for ring in 9:
		for i in range(-ring,ring+1):
			for j in range(-ring,ring+1):
				if maxi(absi(i),absi(j))!=ring:continue
				for s in S.of(c+Vector2i(i,j)):
					if s.kind!=kind or s.p.distance_to(me)<s.half.length()+40.:continue
					if best.is_empty() or s.alive and not best.alive or s.alive==best.alive and s.p.distance_to(me)<best.p.distance_to(me):best=s
		if not best.is_empty() and best.alive and ring>0:break
	if best.is_empty():return Vector2.INF
	if best.has("link"):return best.link[1]+(best.link[1]-best.link[0]).normalized()*4.
	return best.p+Vector2(0.,best.half.y+5.).rotated(best.yaw) if kind=="haven" else best.p+Vector2(0.,3.).rotated(best.yaw)

# The nearest place of a kind, at its gate.
static func landmark(me:Vector2,kind:String)->Vector2:
	var best={}
	var wide=kind in ["airport","port","base","depot"]
	var side=L.CELL*L.CITY_GRID if wide else (L.CELL if kind in ["tower","pier"] else L.Landmark.WIDE)
	var c=Vector2i((me/side).floor())
	for ring in (5 if wide else 8):
		for i in range(-ring,ring+1):
			for j in range(-ring,ring+1):
				if maxi(absi(i),absi(j))!=ring:continue
				var at=c+Vector2i(i,j)
				for s in (L.Landmark.of_city(at) if wide else (L.Landmark.of_town(at) if kind in ["tower","pier"] else L.Landmark.of_square(at))):
					if s.kind!=kind or s.p.distance_to(me)<s.half.length()+30.:continue
					if best.is_empty() or s.p.distance_to(me)<best.p.distance_to(me):best=s
		if not best.is_empty() and ring>0:break
	return best.p+Vector2(0.,best.half.y+4.).rotated(best.yaw) if not best.is_empty() else Vector2.INF

static func grand(me:Vector2,use:String)->Vector2:
	var c=Vector2i((me/L.CELL/L.CITY_GRID).floor())
	var best=Vector2.INF
	for ring in 6:
		for i in range(-ring,ring+1):
			for j in range(-ring,ring+1):
				if maxi(absi(i),absi(j))!=ring:continue
				var town=L.city_of((c.x+i)*L.CITY_GRID,(c.y+j)*L.CITY_GRID)
				if town.is_empty():continue
				var g=L.Cityplan.grand(town)
				for q in g:
					if not use in g[q]:continue
					# On the street in the middle of its quarter.
					var p=L.Cityplan.world(town,(Vector2(q)+Vector2(.5,.5))*L.Cityplan.PITCH+Vector2(5.,5.))
					if p.distance_to(me)>300. and p.distance_to(me)<best.distance_to(me):best=p
		if best!=Vector2.INF:break
	return best

static func bridge(me:Vector2)->Vector2:
	var c=Vector2i((me/L.CELL).floor())
	for ring in 5:
		var best=Vector2.INF
		for i in range(-ring,ring+1):
			for j in range(-ring,ring+1):
				if maxi(absi(i),absi(j))!=ring:continue
				for e in L.edges_of(c.x+i,c.y+j):
					for k in range(1,e.pts.size()-1,2):
						var p=e.pts[k]
						if p.distance_to(me)<120. or p.distance_to(me)>=best.distance_to(me):continue
						if L.still_distance(p)>12. and L.river(p)>9. or not L.on_bridge(p):continue
						best=p
		if best!=Vector2.INF:return best
	return Vector2.INF

# Dry ground next to this point.
static func ashore(p:Vector2)->Vector2:
	if L.drive_dist(p)>.6:return p
	return L.find(p,6.,80,func(q):return L.dist(q)>3. and L.slope(q).length()<.7)

func go_to(p:Vector2)->bool:
	if p!=Vector2.INF:p=ashore(p)
	if p==Vector2.INF:return false
	game.move_to(p)
	return true

# --- The body ---------------------------------------------------------------------------

func heal():
	var b=life.body
	b.wounds.clear()
	for k in ["flu","lungs","poison","skin","tired","spent","food","water","chilled","fever"]:b.set(k,0.)
	b.gut.clear()
	b.core=36.8
	b.health=1.
	b.breath=1.
	b.winded=false
	b.dead=""
	life.mind.clear()

func hurt(kind:String):
	var b=life.body
	var was=b.whole
	b.whole=false
	b.hurt(place,kind,.9 if kind=="bite" else .5)
	b.whole=was

func skill(n:int):
	life.skills.hours={}
	for id in Skills.WHAT:life.skills.at_least(id,n)

# A movement of the body for its own sake.
const MOVES:=[["drink","İÇ"],["eat","YE"],["work","EL İŞİ"],["hew","VUR"],["slash","SAVUR"],["push","İT"],["stomp","EZ"],["jab","SAPLA"],["drill","ATEŞ SÜRT"],["knap","TAŞ YONT"],["saw","TESTERELE"],["dig","KAZ"],["mow","BİÇ"],["rake","TIRMIKLA"],["tap","ÇAK"],["turn","SIK"],["buzz","MOTORLA KES"],["cough","ÖKSÜR"],["sick","KUS"]]
const STANCES:=[["","AYAKTA"],["kneel","DİZ ÇÖK"],["sit","OTUR"],["lie","YAT"],["fall","DÜŞ"]]
func move(what:String):
	life.stop()
	game.walker.motion.stroke=0.
	game.walker.motion.act(what,5.)
func stand(what:String):
	life.stop()
	game.walker.motion.stance=what
