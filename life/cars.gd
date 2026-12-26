extends Node3D
# Cars in survival. Nearly all are wrecks to take parts from; one in many can be brought
# back with a battery, tyres, a belt, oil, water and fuel found elsewhere.
# drive/mechanic.gd knows how each part ages and what it does; this keeps the cars, shows
# those near, and does the work on them. The nearest one is game.car, so lamps, sounds and
# dents are the driving game's own; others close by are copies of its meshes.
const L=preload("res://world/land.gd")
const Flyover=preload("res://world/flyover.gd")
const Items=preload("res://life/items.gd")
const Loot=preload("res://life/loot.gd")
const Mechanic=preload("res://drive/mechanic.gd")
const Coupe=preload("res://drive/coupe.gd")
const Makes=preload("res://drive/makes.gd")
const PAINTS:=["fff8e9","c9563f","4f7d8c","d8b45a","6f8a5c","8c8f96"]
const SHOWN:=95.
const COPIES:=2
const CAN:=10.
# What a beginner cannot do: "part act" -> step of the motor skill.
const RANK:={"key fit":1,"water weld":2,"engine weld":3}
const TOOLS:={"wrench":"anahtar takımı","jack":"kriko","hose":"hortum","pump":"pompa","canister":"bidon"}

var life
var game
# Cars somebody has laid hands on, wherever they stand now.
var list=[]
# Where they stood at first: Vector2i -> true.
var gone={}
# Wrecks already opened: Vector2i -> car.
var wrecks={}
# Fuel left under filling stations: Vector2i -> litres.
var tanks={}
# Untouched ones in the loaded chunks: Vector2i -> car, made from their place alone.
var fresh={}
var seen_version:=-1
# At the wheel of this one; null on foot.
var driving=null
# The one game.car stands for.
var shown=null
var copies=[]
# The one whose bonnet is open.
var open=null
var key_wait:=0.
var from:=Vector2.ZERO
var since:=0.
var tokens={}
# One behind another on a rope.
var tow=preload("res://life/tow.gd").new()

func setup(to):
	life=to
	game=to.game
	add_child(tow)
	tow.setup(self)

func clear():
	list=[]
	gone={}
	wrecks={}
	tanks={}
	fresh={}
	seen_version=-1
	driving=null
	shown=null
	open=null
	game.sim.sunk=0.
	tow.clear()
	for c in copies:
		c.hide()
		c.stands_for=null

# Hands the car back to the free drive.
func leave():
	clear()
	game.car.become("coupe")
	game.sim.make("coupe")
	game.sim.power=1.
	game.sim.flats=[0.,0.,0.,0.]
	game.sim.extra=[]
	game.car.dress(Color(PAINTS[0]),0.,[0.,0.,0.,0.])
	game.lights.state=game.lights.LOW_BEAM
	game.lights.blinkers.reset()
	game.coat.clear()
	game.grime.clear()

# What of its lamps was left on.
func mark_lights(c:Dictionary):
	c.beam=game.lights.state
	if game.lights.blinkers.hazard:c.hazard=true
	else:c.erase("hazard")

func pack()->Dictionary:
	if driving!=null:store()
	elif shown!=null and shown in list:
		mark_lights(shown)
		keep_snow(shown)
	return {"list":list,"gone":gone,"wrecks":wrecks,"tanks":tanks,"tow":tow.pack()}

func unpack(from_:Dictionary):
	clear()
	list=from_.get("list",[])
	gone=from_.get("gone",{})
	wrecks=from_.get("wrecks",{})
	tanks=from_.get("tanks",{})
	for c in list:c.on=false
	tow.unpack(from_.get("tow",[]))

static func key_of(p:Vector2)->Vector2i:
	return Vector2i(roundi(p.x*2.),roundi(p.y*2.))

static func dice(p:Vector2,salt:int)->RandomNumberGenerator:
	return Loot.dice(p,salt)

# --- Which cars there are ---------------------------------------------------------------

func all()->Array:
	return list+fresh.values()

func look_out():
	if seen_version==game.scene.version:return
	seen_version=game.scene.version
	var now={}
	for k in game.scene.chunks:
		for q in game.scene.chunks[k].places:
			if q[0]!="runner":continue
			var key=key_of(q[1])
			if gone.has(key):continue
			if fresh.has(key):
				now[key]=fresh[key]
				continue
			var c=Mechanic.find(dice(q[1],61),q[1],q[3],Makes.pick(dice(q[1],66).randf()))
			c.trunk=life.person.portion(Loot.draw(dice(q[1],62),Loot.CAR,dice(q[1],63).randi_range(0,2),life.time),q[1],64)
			c.seen=life.time
			now[key]=c
	fresh=now

# From now on it is remembered.
func claim(c:Dictionary):
	if c.has("wreck"):
		wrecks[key_of(c.p)]=c
		return
	if list.any(func(o):return is_same(o,c)):return
	gone[key_of(c.p)]=true
	fresh.erase(key_of(c.p))
	list.append(c)

func gap(c:Dictionary,p:Vector2)->float:
	var way=Vector2.UP.rotated(c.yaw)
	var far=Makes.of(c).half.y-1.
	return p.distance_to(c.p+way*clampf((p-c.p).dot(way),-far,far))-1.

func nearest(p:Vector2,reach:float):
	var best=null
	for c in all():
		var d=gap(c,p)
		if d<reach:
			reach=d
			best=c
	return best

# What the walker runs into.
# A towed one follows the car that is driven, so it is not in its way.
# Height of bonnet and roof, for the lamps.
var tops={}

func discs(p:Vector2,but=null)->Array:
	var out=[]
	if tops.size()>400:tops.clear()
	for c in all():
		if is_same(c,but) or but!=null and is_same(but,tow.first) and is_same(c,tow.second) or c.p.distance_squared_to(p)>900.:continue
		var way=Vector2.UP.rotated(c.yaw)
		var far=Makes.reach(Makes.of(c))
		for t in [-far,-far*.5,0.,far*.5,far]:
			out.append(Vector3((c.p+way*t).x,(c.p+way*t).y,Makes.of(c).half.x-.06))
			tops[out.back()]=Makes.of(c).high[0 if t==far else 1]
			if c.has("high"):
				# On a deck: over the ground far below it, and in nobody's way there.
				game.scene.levels[out.back()]=Vector2(c.high-.3,c.high+tops[out.back()])
				tops[out.back()]+=c.high-L.y(c.p+way*t)
	return out

# --- Showing them -----------------------------------------------------------------------

static func sag(c:Dictionary)->Array:
	return c.tyres.map(func(t):return .2 if t==null else .1*smoothstep(.45,.05,t.air))

func dress(node,c:Dictionary):
	node.become(c.get("kind","coupe"))
	node.carry(c.trunk)
	var bare=[]
	for t in c.tyres:bare.append(t==null)
	var dust=clampf(.25+.6*c.damage,0.,.8) if c in list else .75
	node.dress(Color(PAINTS[c.paint]),dust,sag(c),bare)
	node.panels.dents=c.dents
	node.panels.toe=c.toe
	node.panels.upload()

func stand(node,c:Dictionary):
	dress(node,c)
	node.show()
	node.high=c.get("high",-INF)
	if c.get("roll",0.)!=0.:node.lay(c.p,c.yaw,c.roll)
	else:node.pose(c.p,c.yaw,0.,0.,0.,0.,.01,true)
	node.reset_physics_interpolation()
	node.body.reset_physics_interpolation()

# The sim takes over the state of a car.
func load_sim(c:Dictionary):
	var sim=game.sim
	sim.make(c.get("kind","coupe"))
	sim.reset(c.p,c.yaw,c.get("high",-INF))
	if c.get("roll",0.)!=0.:sim.springs.spill.lay(c.p,c.yaw,c.roll,c.get("high",-INF)+Flyover.STEP_UP)
	sim.damage=c.damage
	sim.engine=c.engine
	sim.lamps=c.lamps
	sim.tails=c.tails
	sim.corners=c.corners
	sim.lamp_bend=c.bend
	sim.pull=c.pull
	sim.power=0.
	sim.flats=Mechanic.flats(c)
	game.lights.state=c.beam
	game.lights.blinkers.reset()
	game.lights.blinkers.hazard=c.get("hazard",false)

func store():
	var c=driving
	var sim=game.sim
	# What goes down in the water is not a place to find it again.
	if sim.sunk>0.:return
	c.p=sim.p.snappedf(.01)
	c.yaw=snappedf(sim.yaw,.001)
	if sim.on_deck:c.high=snappedf(sim.stand(),.01)
	else:c.erase("high")
	if sim.springs.spill.lies:c.roll=snappedf(sim.springs.spill.roll,.001)
	else:c.erase("roll")
	c.damage=sim.damage
	c.pull=sim.pull
	mark_lights(c)
	keep_snow(c)
	c.dents=game.car.panels.dents
	c.toe=game.car.panels.toe

# The one that is shown stands under a roof.
var roofed:=false
# What lies on a car, and how deep the ground was then, for when it is seen again.
func keep_snow(c:Dictionary):
	c.snow=game.coat.pack()+[snappedf(game.climate.snow_over(L.cold(c.p)),.1)]
	c.grime=game.grime.pack()

const Coat=preload("res://drive/coat.gd")
func snow_on(c:Dictionary)->Coat:
	var coat=Coat.new()
	var ground=game.climate.snow_over(L.cold(c.p))
	var under=life.cover(c.p,c.get("high",-INF))>.5
	var kept=c.get("snow",[])
	if kept.size()<7:
		if not under:coat.lay(ground*.9)
	else:
		coat.unpack(kept)
		coat.catch_up(kept[6],ground,24.*maxf(0.,life.time-c.seen),under)
	return coat

func show_near(p:Vector2):
	if game.sim.sunk>0. and driving==null:return
	var near=all().filter(func(c):return c.p.distance_to(p)<SHOWN)
	near.sort_custom(func(a,b):return a.p.distance_squared_to(p)<b.p.distance_squared_to(p))
	var first=null if near.is_empty() else near[0]
	# It keeps standing for the same one unless another is clearly nearer.
	if driving!=null:first=driving
	elif shown!=null and first!=null and near.any(func(c):return is_same(c,shown)) and shown.p.distance_to(p)<first.p.distance_to(p)+4.:first=shown
	if not is_same(first,shown):
		if shown!=null:
			mark_lights(shown)
			keep_snow(shown)
		shown=first
		for node in copies:
			if shown!=null and is_same(node.stands_for,shown):
				node.hide()
				node.stands_for=null
		if shown==null:game.car.hide()
		else:
			catch_up(shown)
			load_sim(shown)
			stand(game.car,shown)
			game.coat.unpack(snow_on(shown).pack())
			game.grime.unpack(shown.get("grime",[]))
	roofed=shown!=null and driving==null and life.cover(shown.p,shown.get("high",-INF))>.5
	stand_by(near)

var smeared=preload("res://drive/grime.gd").new()
# The others close by, as copies. The one on the rope always has its own.
func stand_by(near:Array):
	var others=near.filter(func(c):return not is_same(c,shown))
	if tow.tied():others.sort_custom(func(a,b):return is_same(a,tow.second) and not is_same(b,tow.second))
	var k=0
	for c in others:
		if k>=COPIES:break
		if copies.size()<=k:
			var node=Coupe.new()
			add_child(node)
			node.copy(game.car)
			copies.append(node)
		var node=copies[k]
		if not node.visible or not is_same(node.stands_for,c):
			node.stands_for=c
			if not is_same(c,tow.second) or driving==null:catch_up(c)
			stand(node,c)
		node.panels.snow(snow_on(c))
		smeared.unpack(c.get("grime",[]))
		smeared.show(node.panels.material,game.gore)
		k+=1
	for i in range(k,copies.size()):
		copies[i].hide()
		copies[i].stands_for=null
	# The load of a pickup, as it comes and goes.
	if shown!=null:game.car.carry(shown.trunk)
	for node in copies:
		if node.visible:node.carry(node.stands_for.trunk)
	tow.draw()

func redraw(c:Dictionary):
	if is_same(c,shown):
		game.sim.flats=Mechanic.flats(c)
		stand(game.car,c)
	for node in copies:
		if node.visible and is_same(node.stands_for,c):stand(node,c)

func materials()->Array:
	var out=[]
	for c in copies:
		if c.visible:out.append(c.panels.material)
	return out

# Whether the headlights of the nearest car have current.
func current()->float:
	if shown==null or shown.battery==null:return 0.
	return smoothstep(0.,.1,shown.battery.charge)

# Days that went by without anyone near.
func catch_up(c:Dictionary):
	var days=life.time-c.seen
	if days<.02:return
	var cold=1e9
	var climate=game.climate
	var chill=L.cold(c.p)
	# The hour before sunrise of each night, at most a season of them.
	for k in range(maxi(ceili(c.seen-.2),floori(life.time)-8),floori(life.time)+1):cold=minf(cold,climate.mean_air(k+.2)-(chill-climate.MIDDLE)/climate.DEGREE-5.)
	Mechanic.sit(c,days,climate.air_at(chill),cold)
	c.seen=life.time

# --- On foot ----------------------------------------------------------------------------

func has(id:String)->bool:
	if life.has(id):return true
	return life.builds.stock(id,life.here())>0

# The actual thing, from the bag or a heap close by: [list it is in, it], or empty.
func thing(id:String,better:Callable=func(_i):return 0.)->Array:
	var best=[]
	var most=-1e9
	for things in life.builds.around(life.here()):
		for i in things:
			if i.id==id and better.call(i)>most:
				most=better.call(i)
				best=[things,i]
	return best

func spend(found:Array):
	for k in found[0].size():
		if is_same(found[0][k],found[1]):
			found[0][k].n-=1
			if found[0][k].n<=0:found[0].remove_at(k)
			break
	life.tidy_piles()

# What a part taken off a car remembers of it: which one it came from first.
func own(part:Dictionary,c:Dictionary)->Dictionary:
	if not c.has("tag"):c.tag=str(key_of(c.p))
	var out=part.duplicate()
	if out.get("from","")=="":out.from=c.tag
	return out

func give(item:Dictionary):
	if life.fits(item):Items.put(life.bag,item)
	else:life.leave_at(life.here(),[item])

# What a car is levered over with, "" for nothing at hand.
func lever(_c:Dictionary)->String:
	for q in [["crowbar","levye"],["log","tomruk"],["jack","kriko"],["plank","tahta"]]:
		if life.has(q[0]):return q[1]
	return "elle" if life.creative.open_handed() else ""

# It came to lie on its side or roof under him.
func toppled():
	if driving==null or driving.get("fell",false):return
	driving.fell=true
	if driving.on:
		driving.on=false
		game.sim.power=0.
		game.engine_audio.shut()
	# Oil and petrol find their way out of what is upside down.
	if absf(game.sim.springs.spill.roll)>2.2:
		driving.oil=maxf(0.,driving.oil-.5)
		driving.fuel=maxf(0.,driving.fuel-3.)
	life.say("Araba devrildi, motor sustu",5.)

# He went off a bridge with it.
func plunged():
	if driving==null:return
	driving.on=false
	if tow.tied():tow.snap_()
	life.jolted(clampf(game.sim.plunged*.035,0.,.5))
	if not life.creative.on:life.say("Araba batıyor! Hemen çık",5.)

# It has gone under, with all that was in it.
func drowned():
	shown=null
	game.car.hide()
	seen_version=-1
	show_near(life.here())

func offers(p:Vector2)->Array:
	var out=[]
	var c=nearest(p,1.15)
	if c==null:return out
	var make=Makes.of(c)
	if c.get("roll",0.)!=0.:
		# Nobody gets in or works on it before it stands on its wheels.
		var bar=lever(c)
		out.append(life.offer("mechanic","DOĞRULT","%s, %s ile"%["Tavan üstü" if absf(c.roll)>2.2 else "Yan yatmış",bar] if bar!="" else "Levye, tomruk, tahta ya da kriko gerek",{"act":"fit","part":"right","car":c}))
		out.append(life.offer("boot",life.L.upper(make.store) if make.store!="Arka bölme" else "BAGAJ","%d eşya"%c.trunk.size() if not c.trunk.is_empty() else "Boş",c))
		return out
	if not is_same(c,tow.second):out.append(life.offer("board","BİN",make.name,c))
	out.append_array(tow.offers(p))
	out.append(life.offer("bonnet","KAPUT",Mechanic.missing(c,air_at(c)) if c in list else "Parçalara bak",c))
	if c.get("kind","")=="van":out.append(life.offer("in","ARKAYA GEÇ","Yatacak yer var",["van",c.p]))
	out.append(life.offer("boot",life.L.upper(make.store) if make.store!="Arka bölme" else "BAGAJ","%d eşya"%c.trunk.size() if not c.trunk.is_empty() else "Boş",c))
	return out

# A wreck in reach (see life.place_at_hand), opened for its parts.
func wreck_of(place:Array)->Dictionary:
	var key=key_of(place[1])
	if wrecks.has(key):return wrecks[key]
	if not fresh_wrecks.has(key):
		if fresh_wrecks.size()>40:fresh_wrecks.clear()
		fresh_wrecks[key]=Mechanic.wreck(dice(place[1],64),place[1])
	return fresh_wrecks[key]
var fresh_wrecks={}

func air_at(c:Dictionary)->float:
	return game.climate.air_at(L.cold(c.p))

func tank_of(place:Array)->float:
	var key=key_of(place[1])
	if not tanks.has(key):
		var r=dice(place[1],65)
		return snappedf(r.randf_range(8.,45.),.1) if r.randf()<.55 else 0.
	return tanks[key]

# --- Work on them -----------------------------------------------------------------------

# The step a piece of work still wants, 0 when he knows how.
func locked(arg:Dictionary)->int:
	var n=RANK.get("%s %s"%[arg.get("part",""),arg.get("act","")],0)
	return n if life.skills.level("motor")<n and not life.creative.open_handed() else 0

# Everything that can be done to a car, by part, for the panel:
# {"part","text","sub","acts":[[label,act]]}. The sub text says what is lacking.
func rows(c:Dictionary)->Array:
	var out=[]
	var old=c.has("wreck")
	var tool=has("wrench")
	var row=func(part:String,icon:String,text:String,sub:String,acts:Array):
		if not tokens.has(part):tokens[part]={"id":icon,"n":1}
		tokens[part].id=icon
		for a in acts:
			var n=locked({"part":part,"act":a[1]})
			if n>0:sub="önce Motorculuk %d. seviye: parça sök"%n
		acts=acts.filter(func(a):return locked({"part":part,"act":a[1]})==0)
		out.append({"token":tokens[part],"text":text,"sub":sub,"acts":acts.map(func(a):return [a[0],"mechanic",{"act":a[1],"car":c,"part":part}])})
	var need="" if tool else "anahtar takımı gerek"
	# Battery.
	var spare=thing("battery",func(i):return i.health*(.3+i.charge))
	if c.battery!=null:
		var b=c.battery
		row.call("battery","battery","Akü  %%%d dolu"%roundi(b.charge*100.),need if need!="" else grade_battery(b),[["SÖK","off"]] if tool else [])
	elif not old:row.call("battery","battery","Akü yok",need if need!="" else ("yanında var" if not spare.is_empty() else "tamirhanede ya da hurdada ara"),[["TAK","fit"]] if tool and not spare.is_empty() else [])
	# Belt.
	var strap=thing("belt",func(i):return i.wear)
	if c.belt>0.:row.call("belt","belt","Kayış  %s"%Mechanic.grade(c.belt),need if need!="" else "su pompasını ve şarjı çevirir",[["SÖK","off"]] if tool else [])
	elif not old:row.call("belt","belt","Kayış yok" if c.belt<0. else "Kayış kopuk",need if need!="" else ("yanında var" if not strap.is_empty() else "başka bir arabadan sök"),[["TAK","fit"]] if tool and not strap.is_empty() else [])
	# Oil.
	var can=thing("oil",func(i):return i.vol)
	var sump=[]
	if not old and not can.is_empty() and c.oil<Mechanic.OIL-.1:sump.append(["DÖK","fit"])
	if old and c.oil>.2 and tool:sump.append(["BOŞALT","off"])
	if not old or c.oil>.2:row.call("oil","oil","Motor yağı  %.1f / %d L"%[c.oil,Mechanic.OIL],need if old and need!="" else ("yağsız motor yanar" if c.oil<.9 else ""),sump)
	if not old:
		# Water.
		var acts=[]
		if c.water<Mechanic.WATER-.1:
			if life.has("dirty_water") or life.has("clean_water"):acts.append(["SU KOY","fit"])
			if not thing("antifreeze").is_empty():acts.append(["ANTİFRİZ","glycol"])
		var frost="çatlak: su tutmaz" if c.leak else "%d dereceye kadar donmaz"%roundi(Mechanic.freezes(c)) if c.water>.5 else "su şişesiyle doldurulur"
		if c.leak and tool:acts=[["ONAR","weld"]]
		row.call("water","water","Radyatör  %.1f / %d L"%[c.water,Mechanic.WATER],frost,acts)
	# Tyres.
	for i in 4:
		var t=c.tyres[i]
		var name=["Sol ön","Sol arka","Sağ ön","Sağ arka"][i]
		var lift="" if tool and has("jack") else "anahtar takımı ve kriko gerek"
		if t==null:
			if old:continue
			var wheel=thing("tyre",func(k):return k.wear+k.air*.2)
			row.call("tyre%d"%i,"tyre","%s lastik yok"%name,lift if lift!="" else ("yanında var" if not wheel.is_empty() else "hurdalardan sök"),[["TAK","fit"]] if lift=="" and not wheel.is_empty() else [])
			continue
		var acts=[]
		if not old:
			if t.wear<=.02:pass
			elif t.air<.9 and has("pump"):acts.append(["ŞİŞİR","pump"])
			if t.air<=.12 and has("patch"):acts.push_front(["YAMA","patch"])
		if lift=="":acts.append(["SÖK","off"])
		row.call("tyre%d"%i,"tyre","%s lastik  %s"%[name,Mechanic.grade(t.wear)],("inik" if t.air<.3 else "havası %%%d"%roundi(t.air*100.))+("" if lift=="" else ", sökmek için kriko"),acts)
	# Fuel.
	var acts=[]
	var jug=thing("canister",func(i):return i.get("petrol",0.))
	var room=thing("canister",func(i):return CAN-i.get("petrol",0.))
	if not old and not jug.is_empty() and jug[1].get("petrol",0.)>.1:acts.append(["DOLDUR","fit"])
	if c.fuel>.2 and has("hose") and not room.is_empty() and room[1].get("petrol",0.)<CAN-.2:acts.append(["ÇEK","off"])
	if not old or c.fuel>.2:row.call("fuel","canister","Yakıt  %.1f L"%c.fuel,("bayat" if c.stale>.5 else "")+(", " if c.stale>.5 and acts.is_empty() else "")+("bidon ve hortum gerek" if acts.is_empty() else ""),acts)
	# Lamps.
	for i in 2:
		if c.lamps[i]>.25:
			if old:row.call("lamp%d"%i,"lamp",["Sol far","Sağ far"][i],need,[["SÖK","off"]] if tool else [])
		elif not old:row.call("lamp%d"%i,"lamp",["Sol far kırık","Sağ far kırık"][i],need if need!="" else ("yanında var" if has("lamp") else "hurdalardan sök"),[["TAK","fit"]] if tool and has("lamp") else [])
	if old and not c.get("bare",false):
		var bar=["crowbar","hammer","stone_hammer","axe","iron_axe"].any(func(id):return life.has(id))
		row.call("hull","scrap","Kaporta sacı","levye, çekiç ya da balta gerek" if not bar else "demirci ocağında dövülür",[["SÖK","off"]] if bar else [])
	if not old:
		row.call("engine","wrench","Motor  %%%d sağlam"%roundi((1.-c.engine)*100.),need if need!="" else ("bakım 1 L yağ ister" if c.engine>.12 else ""),[["BAKIM","weld"]] if tool and c.engine>.12 and not can.is_empty() else [])
		if not c.wired:row.call("key","wrench","Kontak kilitli","tornavida, pense, bıçak ya da anahtar takımı gerek" if not (tool or bare_wires()) else "telleri birleştir",[["DÜZ KONTAK","fit"]] if tool or bare_wires() else [])
	return out

static func grade_battery(b:Dictionary)->String:
	return "%s, ömrü %%%d"%["boş" if b.charge<.12 else ("zayıf" if b.charge<.4 else "iyi"),roundi(b.health*100.)]

# Game hours of one job.
# What a wire is bared and turned with.
func bare_wires()->bool:
	return ["knife","driver","pliers"].any(func(k):return life.works.power(k)>0.)

func hours_of(arg:Dictionary)->float:
	match arg.part.left(4):
		"batt":return .3
		"belt":return .7
		"oil":return .15 if arg.act=="fit" else .4
		"wate":return .1 if arg.act!="weld" else 1.6
		"tyre":return {"pump":.2,"patch":.4}.get(arg.act,.5)
		"fuel":return .08 if arg.act=="fit" else .3
		"lamp":return .3
		"engi":return 2.5
		"hull":return .9
		"key":return .5
		"tank":return .4
		"righ":return (.7 if absf(arg.car.get("roll",0.))>2.2 else .4)*Makes.of(arg.car).kg/1050.
	return .2

func finish(arg:Dictionary):
	if arg.part=="tank":
		pump_out(arg)
		return
	var c=arg.car
	claim(c)
	if not c.has("wreck") and is_same(c,shown):mark_lights(c)
	var part=arg.part
	var fit=arg.act=="fit"
	var word=""
	match part.left(4):
		"righ":
			c.erase("roll")
			c.erase("fell")
			if is_same(c,shown):game.set_right()
			else:redraw(c)
			life.say("Araba tekerlerinin üstünde")
			return
		"batt":
			if fit:
				var b=thing("battery",func(i):return i.health*(.3+i.charge))
				if b.is_empty():return
				c.battery={"health":b[1].health,"charge":b[1].charge,"from":b[1].get("from","")}
				spend(b)
				word="Akü takıldı"
			elif c.battery!=null:
				give(Items.make("battery",1,own(c.battery,c)))
				c.battery=null
				word="Aküyü söktün: 14 kilo"
		"belt":
			if fit:
				var b=thing("belt",func(i):return i.wear)
				if b.is_empty():return
				c.belt=b[1].wear
				c.belt_from=b[1].get("from","")
				spend(b)
				word="Kayış takıldı"
			else:
				give(Items.make("belt",1,own({"wear":c.belt,"from":c.get("belt_from","")},c)))
				c.belt=-1.
				word="Kayışı söktün"
		"oil":
			if fit:
				var b=thing("oil",func(i):return i.vol)
				if b.is_empty():return
				var n=minf(b[1].vol,Mechanic.OIL-c.oil)
				c.oil+=n
				b[1].vol-=n
				if b[1].vol<.05:spend(b)
				word="Yağ: %.1f litre"%c.oil
			else:
				give(Items.make("oil",1,{"vol":Mechanic.round_to(minf(3.,c.oil*.85))}))
				c.oil=0.
				word="Yağı boşalttın"
		"wate":
			if arg.act=="weld":
				c.leak=false
				life.works.wear_out("wrench",6)
				word="Radyatör artık su tutuyor"
			elif arg.act=="glycol":
				var b=thing("antifreeze")
				if b.is_empty():return
				b[1].vol-=Mechanic.pour_water(c,b[1].vol,1.)
				if b[1].vol<.05:spend(b)
				word="%d dereceye kadar donmaz"%roundi(Mechanic.freezes(c))
			else:
				for id in ["dirty_water","clean_water"]:
					for i in life.bag:
						if i.id==id:i.full-=Mechanic.pour_water(c,i.full,0.)
				life.empty_bottles()
				word="Radyatörde %.1f litre su var"%c.water
		"tyre":tyre(c,int(part.right(1)),arg.act)
		"fuel":
			if fit:
				var b=thing("canister",func(i):return i.get("petrol",0.))
				if b.is_empty():return
				b[1].petrol=maxf(0.,b[1].get("petrol",0.)-Mechanic.pour_fuel(c,b[1].get("petrol",0.),b[1].get("stale",.3)))
				word="Depoda %.1f litre var"%c.fuel
			else:c.fuel-=siphon(c.fuel,c.stale)
		"lamp":
			var i=int(part.right(1))
			if fit:
				if not life.has("lamp") and life.builds.stock("lamp",life.here())<1:return
				life.builds.spend("lamp",1,life.here())
				c.lamps[i]=1.
				c.bend[i]=0.
				word="Far takıldı"
			else:
				c.lamps[i]=0.
				give(Items.make("lamp"))
				word="Farı söktün"
		"hull":
			c.bare=true
			give(Items.make("scrap",roundi(6.+4.*life.skills.share("motor"))))
			life.sound(life.here(),40.)
			word="Kaportadan hurda demir çıktı"
		"engi":
			var b=thing("oil",func(i):return i.vol)
			if b.is_empty():return
			b[1].vol-=1.
			if b[1].vol<.05:spend(b)
			c.engine=maxf(.08,c.engine-.22)
			life.works.wear_out("wrench",8)
			word="Motor %%%d sağlam"%roundi((1.-c.engine)*100.)
		"key":
			c.wired=true
			word="Kontak hazır, marşa basabilirsin"
	if arg.act in ["fit","pump","patch","weld"] and part!="key":c.mended=true
	life.deeds.filled(c)
	if part.left(4) in ["batt","belt","tyre","lamp"] and arg.act in ["fit","off"]:life.works.wear_out("wrench",2)
	if word!="":life.say(word,5.)
	game.fx.play_sound("panel",.22,1.3)
	redraw(c)
	life.unsaved=maxf(life.unsaved,life.SAVE_EVERY-3.)
	# Back to the open bonnet for the next part.
	if life.over=="" and open!=null and is_same(open,c):game.hud.life_screen.show_car(c)

func tyre(c:Dictionary,i:int,act:String):
	match act:
		"fit":
			var b=thing("tyre",func(k):return k.wear+k.air*.2)
			if b.is_empty():return
			c.tyres[i]={"wear":b[1].wear,"air":b[1].air,"from":b[1].get("from","")}
			spend(b)
			life.say("Lastik takıldı" if b[1].air>.3 else "Lastik takıldı ama inik: şişir")
		"off":
			var t=c.tyres[i]
			if t==null:return
			c.tyres[i]=null
			give(Items.make("tyre",1,own(t,c)))
			life.say("Lastiği söktün")
		"pump":
			c.tyres[i].air=1.
			life.say("Lastik sertleşti")
			life.body.breath=maxf(0.,life.body.breath-.4)
		"patch":
			var b=thing("patch")
			if b.is_empty():return
			b[1].left-=1
			if b[1].left<=0:spend(b)
			c.tyres[i].air=.2
			life.say("Yama tuttu, şimdi şişir")

# Sucks fuel into the canister with most room. Returns the litres.
func siphon(there:float,stale:float)->float:
	var b=thing("canister",func(i):return CAN-i.get("petrol",0.))
	if b.is_empty():return 0.
	var had=b[1].get("petrol",0.)
	var n=minf(there,CAN-had)
	b[1].stale=Mechanic.round_to((b[1].get("stale",0.)*had+stale*n)/maxf(.01,had+n))
	b[1].petrol=had+n
	life.say("%.1f litre yakıt çektin"%n)
	return n

func pump_out(arg:Dictionary):
	var there=tank_of(arg.place)
	tanks[key_of(arg.place[1])]=maxf(0.,there-siphon(there,.45))
	if there<.2:life.say("Yer altı deposu boş")

func can_pump()->bool:
	return has("hose") and not thing("canister",func(i):return CAN-i.get("petrol",0.)).is_empty()

# --- At the wheel -----------------------------------------------------------------------

func board(c:Dictionary):
	claim(c)
	catch_up(c)
	if not is_same(c,shown):
		if shown!=null:
			mark_lights(shown)
			keep_snow(shown)
		shown=c
		load_sim(c)
		stand(game.car,c)
		game.coat.unpack(snow_on(c).pack())
		game.grime.unpack(c.get("grime",[]))
	driving=c
	c.mine=true
	stand_by(all().filter(func(o):return o.p.distance_to(c.p)<SHOWN))
	since=0.
	from=c.p
	key_wait=0.
	open=null

func get_out():
	if driving==null:return
	store()
	# He takes his foot off and turns the key; what the lamps do is up to him.
	if driving.on:game.engine_audio.shut()
	driving.on=false
	driving.seen=life.time
	if game.sim.sunk>0.:
		var lost=driving
		list=list.filter(func(o):return not is_same(o,lost))
		driving=null
		game.sim.power=0.
		life.say("Araba suya gömüldü, içindekiler de",6.)
		return
	if is_same(driving,tow.first):
		tow.second.p=tow.second.p.snappedf(.01)
		tow.second.yaw=snappedf(tow.second.yaw,.001)
		tow.second.seen=life.time
	if driving.beam>0 and current()>0.:life.say("Farlar açık kaldı: akü biter",5.)
	driving=null
	game.sim.power=0.

# The key.
func turn_key():
	var c=driving
	if c==null or key_wait>0.:return
	if game.sim.springs.spill.over():
		life.say("Bu hâldeyken motor çalışmaz")
		return
	if c.on:
		c.on=false
		key_wait=.4
		game.engine_audio.shut()
		return
	key_wait=1.5
	var turns=1./sqrt(Makes.of(c).kg/1050.)
	var what=Mechanic.crank(c,air_at(c),life.dice.randf())
	match what:
		"on":
			game.fx.play_sound("starter",.6,turns)
			# It catches, races for a moment and settles.
			game.sim.rpm=1900.
			life.say("Motor çalıştı")
			if c.get("mended",false):life.deeds.win("start")
		"key":life.say("Anahtar yok. Kaputtan düz kontak yap")
		"none":life.say("Akü yok, hiçbir şey olmuyor")
		"click":
			game.fx.play_sound("knap",.25,1.7)
			life.say("Tık. Akü marşı çeviremiyor")
		"dry":
			game.fx.play_sound("starter",.55,turns)
			life.say("Marş basıyor ama yakıt yok")
		"slow":
			game.fx.play_sound("starter",.5,.72*turns)
			life.say("Marş ağır dönüyor, soğuk ya da akü zayıf")
		"no":
			game.fx.play_sound("starter",.55,.95*turns)
			life.say("Ateşlemedi, bir daha dene")

const TROUBLE:={"belt":"Kayış koptu: su kaynayacak, akü dolmuyor","hot":"Motor hararet yaptı, dur ve soğut","oil":"Yağ bitti, motor kendini yiyor","dry":"Yakıt bitti",
	"flat":"Lastik indi","weak":"Akü neredeyse bitti","dead":"Akü bitti, motor sustu","ruined":"Motor kilitlendi"}

# Every physics step while driving, after the sim has moved.
func drive(dt:float,gas:float,velocity:Vector2):
	var c=driving
	var sim=game.sim
	key_wait=maxf(0.,key_wait-dt)
	if not sim.springs.spill.over():c.erase("fell")
	if not c.on and gas>0. and Mechanic.bump(c,sim.v.length(),life.dice.randf()):life.say("Vurdurma tuttu, motor çalıştı")
	since+=dt
	if sim.energy>0.:
		life.deeds.crashed(sim.energy)
		var i=(0 if sim.point.x<0. else 2)+(1 if sim.point.y>0. else 0)
		if Mechanic.strike(c,i,sim.energy,life.dice.randf()):life.say(TROUBLE.flat)
		if sim.energy>.35 and sim.point.y< -1. and life.dice.randf()<sim.energy*.5:c.leak=true
		life.jolted(sim.energy)
		if sim.extra.has(sim.struck):life.builds.rammed(Vector2(sim.struck.x,sim.struck.y),sim.energy)
	tow.pull(dt)
	if since<.2:return
	# The rest by fifths of a second.
	var h=since/life.HOUR
	since=0.
	var km=sim.p.distance_to(from)/1000.
	from=sim.p
	c.engine=maxf(c.engine,sim.engine)
	var had:float=c.fuel
	var lamps=0. if game.lights.state==0 else (1. if game.lights.state==1 else 1.2)
	var told=Mechanic.run(c,h,km,maxf(0.,gas),clampf(sim.ground.y*.3,0.,1.),air_at(c),lamps*float(c.lamps[0]>.25 or c.lamps[1]>.25)+game.lights.blinkers.drain())
	for what in told:life.say(TROUBLE[what],6.)
	if "dry" in told:life.deeds.ran_dry(c)
	life.deeds.drove(c,km)
	# In the free modes the tank stays as full as it is, unless that is to be tried too.
	if life.creative.rule("fuel"):c.fuel=maxf(c.fuel,had)
	sim.engine=c.engine
	sim.power=Mechanic.power(c)
	sim.flats=Mechanic.flats(c)
	var now=sag(c)
	if now!=game.car.sag:game.car.sag=now
	c.seen=life.time

# The tyre at wheel i lets go. False when there is none that could.
func puncture(i:int)->bool:
	var t=driving.tyres[i] if driving!=null else null
	if t==null or t.air<=.12:return false
	t.air=0.
	t.wear=maxf(0.,t.wear-.2)
	game.sim.flats=Mechanic.flats(driving)
	life.say("Lastik patladı")
	return true

# On foot: what the parked one with its lamps on loses.
func rest(h:float):
	if driving!=null or shown==null:return
	if not list.any(func(c):return is_same(c,shown)):return
	Mechanic.cool(shown,h,air_at(shown))
	shown.seen=life.time
	var taken=float(game.lights.state>0)+game.lights.blinkers.drain()
	if taken>0. and shown.battery!=null:
		shown.battery.charge=maxf(0.,shown.battery.charge-taken*h/Mechanic.LAMP_HOURS/maxf(.1,shown.battery.health))
