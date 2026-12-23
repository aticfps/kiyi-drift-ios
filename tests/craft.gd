extends RefCounted
# Checks of what is made by hand (PART=craft): every recipe can be reached from bare hands,
# made and used; tanning, charcoal, kiln and forge; worn clothes and blunt iron; herbs;
# furniture taken apart; the alarm of tins.
const L=preload("res://world/land.gd")
const Items=preload("res://life/items.gd")
const Works=preload("res://life/works.gd")
const Recipes=preload("res://life/recipes.gd")
const Builds=preload("res://life/builds.gd")
const Stations=preload("res://life/stations.gd")
const Salvage=preload("res://life/salvage.gd")
const Forage=preload("res://life/forage.gd")
const Loot=preload("res://life/loot.gd")
const Body=preload("res://life/body.gd")
const Fires=preload("res://life/fires.gd")
const Plans=preload("res://world/plans.gd")
var t
var by
var g
var h
var s
var at:=Vector2.ZERO
var stood:=Vector2.INF

func _init(to):
	t=to
	by=load("res://tests/life.gd").new(to)

func run(tree:SceneTree):
	reach()
	matter()
	wounds()
	clay()
	await played(tree)

# --- Tables -----------------------------------------------------------------------------

# Nothing is made of nothing, and everything there is can be got somewhere.
func matter():
	var empty=[]
	# What each thing costs at the least. Where makings can be turned round and round for a
	# gain, that cost runs away to nothing.
	var cost={}
	for id in Items.DEF:cost[id]=1.
	for pass_ in 80:
		for id in Recipes.ALL:
			var r=Recipes.ALL[id]
			if pass_==0 and r.from.is_empty() and not r.has("turns"):empty.append(id)
			var into=1. if r.has("turns") else 0.
			for q in r.from:into+=q[1]*(1. if q[0]=="water" else Builds.EITHER.get(q[0],[q[0]]).map(func(i):return cost[i]).min())
			var out=Recipes.gives(id)
			cost[out]=minf(cost[out],into/r.get("n",1))
	var runs=cost.keys().filter(func(id):return cost[id]<.002)
	t.test(empty.is_empty(),"every recipe takes something: %s"%[empty])
	t.test(runs.is_empty(),"nothing can be made round and round for a gain: %s"%[runs])
	var made={}
	for id in Recipes.ALL:made[Recipes.gives(id)]=true
	var text=""
	for d in ["life","world","drive"]:
		for f in DirAccess.get_files_at("res://"+d):
			if f.ends_with(".gd") and not f in ["items.gd","recipes.gd","screen.gd","cards.gd","creative.gd","palette.gd"]:text+=FileAccess.get_file_as_string("res://%s/%s"%[d,f])
	var none=Items.DEF.keys().filter(func(id):return not made.has(id) and not '"%s"'%id in text)
	t.test(none.is_empty(),"everything can be got somewhere: %s"%[none])

# From what the wild alone gives, how far do the recipes lead?
func reach():
	var own={}
	for w in Forage.WHAT:own[w.item]=true
	for id in ["log","bough","bark","willow_bark","resin","cira","clay","hide","pelt","fat","bone","feather","meat","wool","milk","egg","wheat","cabbage","water","ash","chestnut"]:own[id]=true
	var tools={}
	var have=func(id):return Builds.EITHER[id].any(func(o):return own.has(o)) if Builds.EITHER.has(id) else own.has(id)
	var grown=true
	var made={}
	while grown:
		grown=false
		for id in Recipes.ALL:
			if made.has(id):continue
			var r=Recipes.ALL[id]
			if not r.from.all(func(f):return have.call(f[0])) or not r.get("need",[]).all(have) or not r.get("tool",[]).all(func(k):return tools.has(k)):continue
			if r.has("turns") and not r.turns.any(func(o):return own.has(o) or o.ends_with("_water")):continue
			made[id]=true
			own[Recipes.gives(id)]=true
			grown=true
		for kind in Stations.WORK:
			var w=Stations.WORK[kind]
			var parts=Builds.KIND[kind].steps.all(func(q):return q.all(func(f):return have.call(f[0])))
			if not parts or w.takes!="raw" and not own.has(w.takes):continue
			for id in ([w.gives[0]] if not w.gives.is_empty() else own.keys().filter(func(o):return Items.DEF.get(o,{}).has("fired")).map(func(o):return Items.DEF[o].fired)):
				if not own.has(id):grown=true
				own[id]=true
		for id in own:
			if Items.DEF.get(id,{}).has("tool"):tools[Items.DEF[id].tool]=true
	var no=Recipes.ALL.keys().filter(func(id):return not made.has(id))
	# Iron, salt, honey and tins come from where people lived; everything else from the wild.
	var town=["scrap","salt","honey","can","nail","rag","chip","circuit"]
	var odd=no.filter(func(id):return not Recipes.ALL[id].from.any(func(f):return f[0] in town or f[0] in ["cloth","linden"]))
	t.test(made.size()>=50 and odd.is_empty(),"%d of %d recipes from the wild alone, the rest wants iron, tins or salt: %s"%[made.size(),Recipes.ALL.size(),odd])
	t.test(have.call("clay_pot") and have.call("leather") and have.call("coal") and tools.has("saw") and tools.has("needle") and tools.has("hammer"),"pot, leather, charcoal, saw, needle and hammer among them")
	var bad=[]
	for id in Recipes.ALL:
		var r=Recipes.ALL[id]
		if r.text.length()>32 or r.note.length()>75 or r.hours<=0. or r.from.is_empty() and not r.has("turns"):bad.append(id)
		for k in r.get("tool",[]):
			if not Works.TOOL.has(k):bad.append(id)
	for id in Items.DEF:
		var d=Items.DEF[id]
		if d.has("fired") and not Items.DEF.has(d.fired) or d.has("leaves") and not Items.DEF.has(d.leaves):bad.append(id)
		if d.has("steel") and not d.has("uses"):bad.append(id)
	for kind in Salvage.WHAT:
		if not Plans.SIZE.has(kind):bad.append(kind)
		for f in Salvage.WHAT[kind][2]:
			if not Items.DEF.has(f[0]):bad.append(f[0])
	for table in [Loot.SHED,Loot.AUTO,Loot.CAR,Loot.CLOTHES,Loot.DRAWER,Loot.MEDICINE,Loot.COATS,Loot.WORKWEAR]:
		for id in table:
			if not Items.DEF.has(id):bad.append(id)
	t.test(bad.is_empty(),"nothing in the tables is unknown or too long: %s"%[bad])

func hurt(place:String,kind:String,with:Array=[])->Body:
	var b=Body.new(3)
	b.hurt(place,kind,.5)
	for what in with:b.treat(0,what,0.)
	return b

func wounds():
	var calm=Body.calm()
	var raw=hurt("arm_l","deep")
	var herb=hurt("arm_l","deep",["poultice"])
	for b in [raw,herb]:b.tick(.5,calm,100.)
	t.test(raw.bleeding>.02 and herb.bleeding==0. and herb.wounds[0].dirt<raw.wounds[0].dirt-.2,"yarrow stops the blood and cleans")
	var days=func(b)->float:
		var n=0.
		while not b.wounds.is_empty() and n<900.:
			b.food=200.
			b.water=.2
			b.tired=.2
			if not b.wounds.is_empty() and b.wounds[0].get("oil",0.)<=0. and b.has_meta("oil"):b.treat(0,"oil")
			b.tick(1.,calm,100.)
			n+=1.
		return n
	var bare=days.call(hurt("leg_l","sprain"))
	var held=hurt("leg_l","sprain",["splint"])
	t.test(held.leg()<hurt("leg_l","sprain").leg()*.6 and days.call(held)<bare*.6,"a splint carries a sprained leg and heals it sooner")
	t.test(hurt("leg_l","sprain").needy("splint")==0 and hurt("arm_l","cut").needy("splint")==-1,"only a sprained leg gets one")
	var burnt=hurt("arm_l","burn")
	burnt.wounds[0].dirt=0.
	var oiled=hurt("arm_l","burn",["oil"])
	oiled.wounds[0].dirt=0.
	oiled.set_meta("oil",true)
	var a=days.call(burnt)
	var b=days.call(oiled)
	t.test(b<a*.75,"St John's wort closes a burn in %d hours instead of %d"%[b,a])
	# Holes let the cold in and the teeth through.
	var whole=by.person(["jacket","jeans"])
	var torn=by.person(["jacket","jeans"])
	for slot in torn.worn:torn.worn[slot].hole=.9
	t.test(torn.warmth(.5)<whole.warmth(.5)*.6 and torn.warmth(.5)>0.,"clothes full of holes warm half as well: %.2f of %.2f"%[torn.warmth(.5),whole.warmth(.5)])

func clay():
	var pot=Items.make("raw_pot",1,{"born":10.})
	t.test(Items.dry(pot,10.)==0. and Items.dry(pot,10.25)==.5 and Items.dry(pot,11.)==1.,"a pot dries in half a day")
	t.test(Stations.breaks(1.,0.)<.15 and Stations.breaks(.5,0.)>.8 and Stations.breaks(1.,1.)<.05,"wet clay bursts in the kiln, dry clay seldom does")
	var bag=[Items.make("clay_jug"),Items.make("bottle")]
	t.test(Items.vessels(bag)==2 and Items.take_vessel(bag)=={} and Items.take_vessel(bag)=={"case":"clay_jug"},"a jug holds water like a bottle")

# --- Played -----------------------------------------------------------------------------

func played(tree:SceneTree):
	var t0=Time.get_ticks_msec()
	tree.root.size=Vector2i(896,414)
	g=load("res://coast.tscn").instantiate()
	tree.root.add_child(g)
	g.set_physics_process(false)
	g.set_process(false)
	await tree.process_frame
	h=g.hud
	s=g.life
	s.dice.seed=7
	g.on_action("life")
	at=field()
	everything()
	screen()
	counted()
	vessels()
	places()
	locks()
	mending()
	lights()
	herbs()
	weapons()
	alarm()
	electronics()
	kept()
	furniture()
	print("Played crafting ",Time.get_ticks_msec()-t0," ms")
	g.hud=null
	g.queue_free()
	await tree.process_frame

func field()->Vector2:
	return t.spot(func(q):
		if L.slope(q).length()>.05 or L.dist(q)<12. or absf(L.road_at(q)[0])<14. or L.ground_weights(q)[L.MUD]>.5:return false
		var n=L.nearest_node(q)
		return n.is_empty() or q.distance_to(n.p)>n.radius+30.)

func stand(day:float):
	g.climate.jump(day)
	s.time=g.climate.time
	if at!=stood:
		g.scene.clear()
		g.scene.update(at,90.)
		g.scene.finish()
		stood=at
	g.walker.hero.p=at
	g.walker.velocity=Vector2.ZERO
	g.view_on_foot(0.,true)
	s.builds.clear()
	s.fires.clear()
	s.hunt.clear()
	s.piles=[]
	s.bag=[]
	s.body=Body.new(4)
	s.doing={}
	s.stop()
	by.play(g,.1)

func put(kind:String,way:Vector2)->Vector3i:
	var c=Builds.cell_of(at+way)
	var k=Vector3i(c.x,c.y,Builds.STAND)
	s.builds.placing=kind
	s.builds.placing=""
	s.builds.pieces[k]={"kind":kind,"at":k,"n":Builds.steps(kind),"hp":1.,"daub":0,"level":snappedf(L.y(Builds.middle(k)),.01),"open":false,"turn":0,"day":0.,"load":{}}
	s.builds.touch(k)
	return k

func give(id:String,n:int):
	if id=="water":
		for k in n:s.bag.append({"id":"clean_water","n":1,"full":1.})
	elif id=="salt":s.bag.append(Items.make("salt",1,{"left":n}))
	elif Items.DEF[id].has("empties"):
		for k in n:s.bag.append({"id":id,"n":1,"full":1.,"born":s.time})
	else:Items.put(s.bag,Items.make(id,n,{"born":s.time} if Items.DEF[id].has("days") else {}))

# Each recipe with exactly what it asks for.
func everything():
	stand(1.45)
	var bench=put("bench",Vector2(0,-1.5))
	g.walker.hero.p=Builds.seat(s.builds.pieces[bench])+Vector2(0,1.)
	s.fires.start(s.here()+Vector2(1.6,.6),8.)
	s.skills.hours={"craft":200.,"cook":200.,"care":200.}
	s.skills.at_least("electro",10)
	s.body.worn={"hands":Items.make("gloves")}
	var forge=s.builds.pieces[bench].duplicate()
	var bad=[]
	for id in Recipes.ALL:
		var r=Recipes.ALL[id]
		s.bag=[]
		s.piles=[]
		if r.has("forge"):
			s.builds.pieces[bench].kind="forge"
			s.builds.pieces[bench].n=Builds.steps("forge")
		else:
			s.builds.pieces[bench].kind="bench"
			s.builds.pieces[bench].n=Builds.steps("bench")
		s.builds.touch(bench)
		var one=func(o):return Builds.EITHER[o][0] if Builds.EITHER.has(o) else o
		for f in r.from:give(one.call(f[0]),f[1])
		if r.has("turns"):give(r.turns[0],1)
		for f in r.get("need",[]):give(one.call(f),1)
		if r.has("forge"):give("lighter",1)
		for k in r.get("tool",[]):
			for i in Items.DEF:
				if Items.DEF[i].get("tool","")==k:
					give(i,1)
					break
		var miss=s.works.needs(id).filter(func(n):return not n[1])
		var was=Items.count(s.bag,Recipes.gives(id))
		if s.works.most(id)<1 or not miss.is_empty():
			bad.append([id,miss.map(func(n):return n[0])])
			continue
		for k in 12:
			s.works.craft(id)
			var got=Items.count(s.bag,Recipes.gives(id))-was
			for q in s.piles:got+=Items.count(q.things,Recipes.gives(id))
			if got==r.get("n",1):break
			# It may have split; once more with a new one.
			if r.has("fails") and got==0:give(r.from[0][0],1)
			else:
				bad.append([id,"made",got])
				break
		for f in r.from:
			if f[0]!="water" and s.works.stock(f[0])>0 and Recipes.gives(id)!=f[0] and not r.has("need"):bad.append([id,"left",f[0]])
	t.test(bad.is_empty(),"all %d recipes give what they say and use what they ask: %s"%[Recipes.ALL.size(),bad])
	s.skills.hours={}
	s.builds.pieces[bench].kind="forge"
	s.builds.pieces[bench].n=Builds.steps("forge")
	s.bag=[Items.make("scrap",4),Items.make("stick",1),Items.make("coal",5),Items.make("stone_hammer"),Items.make("lighter")]
	var need=s.works.needs("iron_axe").filter(func(n):return not n[1])
	t.test(need.size()==1 and need[0][2].has("skill"),"an axe of iron wants a practised hand")
	# A cold forge is no fire: it cooks nothing and wants a spark, then it burns on.
	s.fires.clear()
	s.skills.hours={"craft":6.}
	s.builds.pieces[bench].erase("hot")
	s.bag=[Items.make("scrap",2),Items.make("coal",2),Items.make("stone_hammer")]
	t.test(not s.works.by_fire() and not s.works.needs("nail")[-1][1],"a cold forge is no fire")
	s.start("craft","nail","")
	t.test(s.doing.is_empty(),"and iron does not get hot without one")
	s.bag.append(Items.make("matches"))
	s.works.craft("nail")
	s.bag=s.bag.filter(func(i):return not i.id in ["matches","nail"])
	t.test(s.works.by_fire() and s.works.needs("nail")[-1][1],"once lit it burns on for the next piece")
	s.start("craft","nail","")
	t.test(s.doing.get("sound","")=="panel" and s.works.in_hand()=="stone_hammer","the hammer is in his hand at the anvil")
	var din=0.
	while not s.doing.is_empty():
		g._physics_process(by.dt)
		din=maxf(din,s.wild.din)
	t.test(Items.count(s.bag,"nail")==16 and din>30.,"sixteen nails, and the blows are heard far off")

# Through the screen: every page fits, every missing thing leads somewhere.
func screen():
	stand(1.45)
	var c=h.life_screen.cards
	by.press(h,9,h.life_screen.make_button().get_center())
	var bad=[]
	for k in c.PAGES.size():
		by.press(h,9,c.page_box(k).get_center())
		if c.page.make!=k or c.rows().is_empty():bad.append(c.PAGES[k])
		for r in c.rows():
			if c.need_tall(r)<14.:bad.append([r.text,c.need_tall(r)])
			for n in r.needs:
				var to=c.way_to(n)
				if to.is_empty():continue
				if not c.jump(to[0],to[1]):bad.append([r.text,to])
			c.page.make=k
			c.fresh()
	t.test(bad.is_empty() and c.PAGES.size()==12,"twelve pages, and what is missing leads to where it is made: %s"%[bad])
	h.life_screen.close()

# The list counts everything once; asked one by one the answers are the same.
func counted():
	stand(1.45)
	put("bench",Vector2(0,-1.2))
	s.bag=[Items.make("stick",9),Items.make("cord",3),Items.make("stone_knife"),Items.make("salt",1,{"left":4}),{"id":"clean_water","n":1,"full":.6},{"id":"dirty_water","n":1,"full":1.}]
	s.piles=[{"p":s.here()+Vector2(.5,.5),"things":[Items.make("grass",30),Items.make("lace",2)]}]
	var odd=[]
	for r in s.crafts():
		if r.get("do","")=="craft" and str(s.works.needs(r.arg))!=str(r.needs):odd.append(r.arg)
		if r.get("do","")=="plan" and str(s.builds.needs_of(r.arg,s.here()))!=str(r.needs):odd.append(r.arg)
	t.test(odd.is_empty() and s.works.tally==null,"the list and the single recipe agree on what is there: %s"%[odd])

func row(what:String,arg)->Dictionary:
	return s.crafts().filter(func(r):return r.get("do","")==what and r.arg==arg)[0]

# Bare hands know little; the rest opens step by step.
func locks():
	stand(1.45)
	var cards=h.life_screen.cards
	var open=Recipes.ALL.keys().filter(func(id):return Recipes.RANK.get(id,0)==0)
	var first=open.filter(func(id):return Recipes.skill(id)=="craft")
	t.test(first.size()<12 and not "fire_drill" in open and not "stone_axe" in open and "stone_knife" in open and "cord" in open,"%d things to begin with: %s"%[first.size(),first])
	t.test(Recipes.RANK.keys().all(func(id):return Recipes.ALL.has(id)) and Builds.RANK.keys().all(func(id):return Builds.KIND.has(id)) and s.skills.HOW.has("motor"),"only things there are have a lock")
	# Whatever a thing is made of is not locked deeper than the thing itself.
	var odd=[]
	for id in Recipes.ALL:
		var r=Recipes.ALL[id]
		for f in r.from+r.get("need",[]).map(func(o):return [o,1]):
			for one in ([f[0]] if not Builds.EITHER.has(f[0]) else [Builds.EITHER[f[0]][0]]):
				var from=Recipes.maker(one)
				if from!="" and Recipes.skill(from)==Recipes.skill(id) and Recipes.RANK.get(from,0)>Recipes.RANK.get(id,0):odd.append([id,from])
	t.test(odd.is_empty(),"nothing opens before what it is made of: %s"%[odd])
	s.skills.clear()
	s.bag=[Items.make("stick",30),Items.make("cord",9),Items.make("knife"),Items.make("hammer"),Items.make("log",2)]
	var drill=row("craft","fire_drill")
	t.test(not drill.ok and cards.rank(drill)==1 and cards.standing(drill)[0].contains("1. seviye"),"a fire drill is locked though all is at hand")
	s.start("craft","fire_drill","")
	t.test(s.doing.is_empty() and not s.has("fire_drill"),"and cannot be begun")
	by.press(h,9,h.life_screen.make_button().get_center())
	by.press(h,9,cards.page_box(2).get_center())
	var ranks=cards.rows().map(func(r):return cards.rank(r))
	var sorted=ranks.duplicate()
	sorted.sort()
	t.test(ranks==sorted and ranks[0]==0 and ranks[-1]>=3,"what is open stands first, then the nearest step: %s"%[ranks])
	cards.picked.make=["craft","fire_drill"]
	by.press(h,9,cards.go_box().get_center())
	t.test(s.doing.is_empty() and h.life_screen.open=="make","the locked button does nothing")
	h.life_screen.close()
	s.notes.clear()
	s.skills.practise("craft",2.)
	t.test(row("craft","fire_drill").ok and s.notes.any(func(n):return n[0].contains("Açıldı") and n[0].contains("ateş çubuğu")),"two hours of work open it, and he is told: %s"%[s.notes.map(func(n):return n[0])])
	# The same thing over and over teaches less and less.
	s.skills.clear()
	s.skills.made_one("cord")
	var gain=s.skills.hours.craft
	for i in 20:s.skills.made_one("cord")
	t.test(is_equal_approx(gain,.3) and is_equal_approx(s.skills.hours.craft,gain) and s.skills.worth("cord")==.25 and s.skills.worth("club")==1.,"the first string teaches most, the twentieth little")
	# Cooking teaches cooking.
	s.skills.clear()
	s.skills.job("craft",.5,"soup")
	t.test(s.skills.hours.get("cook",0.)>.4 and not s.skills.hours.has("craft"),"soup makes a cook, no craftsman")
	# Buildings.
	t.test(not row("plan","logs").ok and not row("plan","roof").ok and row("plan","bench").ok and row("plan","fence").ok,"walls and roofs wait, a bench and a fence do not")
	s.start("plan","logs")
	t.test(s.builds.placing=="","a locked wall is not marked out")
	s.skills.at_least("build",2)
	t.test(row("plan","logs").ok and not row("plan","bricks").ok and not row("plan","generator").ok,"logs at the second step, bricks later, a generator by another skill")
	var c=Builds.cell_of(s.here())
	var k=Vector3i(c.x,c.y,Builds.ALONG)
	s.builds.pieces[k]={"kind":"bricks","at":k,"n":4,"hp":1.,"daub":0,"level":0.,"open":false,"turn":0,"day":0.}
	s.bag=[]
	var bare=s.crafts().filter(func(r):return r.get("do","")=="raze")[0].ok
	s.bag=[Items.make("stone_hammer")]
	t.test(not bare and s.crafts().filter(func(r):return r.get("do","")=="raze")[0].ok,"a wall of bricks is not taken down with bare hands")
	# Cars.
	var car={"act":"fit","part":"key"}
	s.skills.clear()
	var shut=s.cars.locked(car)
	s.skills.at_least("motor",1)
	t.test(shut==1 and s.cars.locked(car)==0 and s.cars.locked({"act":"weld","part":"engine"})==3 and s.cars.locked({"act":"off","part":"battery"})==0,"a car is not hot-wired by a beginner")
	# By night.
	stand(1.98)
	s.skills.hours={"craft":200.}
	s.bag=[Items.make("needle"),Items.make("thread",9),Items.make("cloth",9),Items.make("rag",9),Items.make("grass",9)]
	var slow=s.works.hours_of("craft","cord")
	var coat=Items.make("jacket",1,{"hole":.5})
	var blind=not row("craft","cloth_bag").ok and s.works.cannot_sew(coat)!=""
	s.flare=1.
	t.test(blind and row("craft","cloth_bag").ok and s.works.cannot_sew(coat)=="" and s.works.hours_of("craft","cord")<slow*.8,"no needlework in the dark, and all else is slower without a light")
	s.flare=0.
	# A life saved before the locks keeps what it could do.
	stand(1.45)
	s.skills.clear()
	s.bag=[Items.make("bow")]
	put("forge",Vector2(0,-1.5))
	var told=s.pack()
	told.skills={"hours":{"craft":.5},"read":{}}
	s.unpack(bytes_to_var(var_to_bytes(told)))
	t.test(s.skills.level("craft")==2 and s.skills.level("build")==3,"an older life keeps the bow and the forge it had")
	told=s.pack()
	told.skills={"hours":{"craft":.5},"read":{},"made":{"cord":2}}
	s.unpack(bytes_to_var(var_to_bytes(told)))
	t.test(s.skills.level("craft")==0 and s.skills.made.cord==2,"a newer one is read as it is")
	s.skills.clear()

func vessels():
	stand(1.45)
	s.bag=[Items.make("clay_jug"),Items.make("flask"),Items.make("bottle"),Items.make("clay_pot"),Items.make("fire_drill")]
	s.doing={"do":"fill","arg":"lake","text":"","secs":1.,"left":0.}
	s.finish()
	t.test(Items.count(s.bag,"dirty_water")==3 and s.vessel()==false,"jug, flask and bottle are filled")
	var jug=s.bag.filter(func(i):return i.get("case","")=="clay_jug")[0]
	t.test(Items.label(jug).contains("testi") and s.water_to_boil() and s.has_pot(),"the jug keeps its name, a clay pot boils it")
	s.body.water=2.
	s.sip(jug)
	t.test(Items.count(s.bag,"clay_jug")==1,"and is a jug again when it is empty")
	s.bag=[Items.make("beans")]
	s.doing={"do":"eat","arg":s.bag[0],"text":"","secs":1.,"left":0.}
	s.finish()
	t.test(Items.count(s.bag,"can")==1 and not s.has("beans"),"the tin is left over")
	var jar=Items.make("pickles",1,{"born":s.time})
	s.bag=[jar]
	for k in 4:
		s.doing={"do":"eat","arg":s.find("pickles"),"text":"","secs":1.,"left":0.}
		s.finish()
	var early=s.has("clay_jar")
	s.doing={"do":"eat","arg":s.find("pickles"),"text":"","secs":1.,"left":0.}
	s.finish()
	t.test(not early and s.has("clay_jar") and not s.has("pickles"),"the jar only after the last bite")
	s.bag=[{"id":"willow_tea","n":1,"full":1.,"born":s.time}]
	s.body.hurt("arm_l","deep",.2)
	var pain=s.body.pain()
	s.sip(s.bag[0])
	t.test(s.body.pain()<pain*.5 and s.body.cures.painkiller>1.,"willow bark takes the pain away for some hours")

# Tanning, charcoal and the kiln run by themselves, also after a save.
func places():
	stand(1.45)
	var k=put("vat",Vector2(0,-1.6))
	g.walker.hero.p=Builds.seat(s.builds.pieces[k])+Vector2(0,1.)
	s.bag=[Items.make("scraped",2)]
	t.test(by.find_offer(s,"charge")<0,"no tanning without bark and water")
	for i in 6:give("water",1)
	Items.put(s.bag,Items.make("bark",9))
	by.play(g,1.2)
	t.test(by.take_offer(g,h,"charge") and Stations.running(s.builds.pieces[k]) and Items.count(s.bag,"bark")==1 and Items.count(s.bag,"bottle")==6 and not s.has("scraped"),"two hides, eight barks and six litres go in")
	s.stations.hours(20.)
	var left=s.builds.pieces[k].load.left
	t.test(absf(left-26.)<.4,"after twenty hours there is as much to go: %.1f"%left)
	g.climate.jump(20.)
	s.stations.hours(5.)
	var froze=s.builds.pieces[k].load.left
	g.climate.jump(1.45)
	t.test(froze==left or g.climate.air_at(L.cold(at))>0.,"frozen liquor tans nothing")
	s.stations.hours(froze+1.)
	by.play(g,1.2)
	t.test(by.take_offer(g,h,"uncharge") and Items.count(s.bag,"leather")>=4 and not Stations.loaded(s.builds.pieces[k]),"leather, two pieces to a hide")
	# Charcoal.
	s.builds.clear()
	k=put("pit",Vector2(0,-1.6))
	s.bag=[Items.make("log",2),Items.make("grass",9),Items.make("lighter")]
	by.play(g,1.2)
	t.test(s.builds.discs(s.here()).is_empty(),"the pit is stepped over")
	s.stations.charge(k)
	t.test(Items.count(s.bag,"log")==0 and Items.count(s.bag,"grass")==3 and s.find("lighter").left<Items.DEF.lighter.uses,"two trunks under turf")
	s.stations.draw(.1)
	t.test(s.stations.lit.size()==1,"it glows")
	s.stations.hours(12.5)
	s.stations.uncharge(k)
	var coal=Items.count(s.bag,"coal")
	t.test(coal>=16 and coal*Items.DEF.coal.kg<2*Items.DEF.log.kg*.3 and s.has("ash"),"%d pieces of charcoal, a fifth of the wood's weight"%coal)
	# The kiln.
	s.builds.clear()
	k=put("kiln",Vector2(0,-1.7))
	s.dice.seed=2
	s.bag=[Items.make("raw_jug",3,{"born":s.time-2.}),Items.make("stick",8),Items.make("matches")]
	var wet=[Items.make("raw_jug",3,{"born":s.time-.1})]
	t.test(Items.label(s.bag[0],s.time).contains("kuru") and Items.label(wet[0],s.time).contains("ıslak"),"dry and wet clay are told apart")
	s.stations.charge(k)
	s.stations.hours(8.)
	var good=Items.count(s.builds.pieces[k].load.out,"clay_jug")
	s.builds.pieces[k].load={}
	s.bag=wet+[Items.make("stick",8),Items.make("matches")]
	s.stations.charge(k)
	s.stations.hours(8.)
	var poor=Items.count(s.builds.pieces[k].load.out,"clay_jug")
	t.test(good>=2 and poor<=1,"%d of three dry jugs come out whole, %d of three wet ones"%[good,poor])
	# Ashes of a camp fire.
	s.fires.start(s.here()+Vector2(1.2,0),4.)
	s.fires.burn(12.,0.,0.)
	s.fires.list[0].heat=0.
	var got=Fires.leavings(s.fires.list[0])
	t.test(not s.fires.list[0].lit and got.size()==2 and got[1].id=="coal","a dead fire leaves ash and a little charcoal")
	s.sense=0.
	by.play(g,.3)
	s.bag=[]
	by.take_offer(g,h,"rake")
	t.test(s.has("ash") and Fires.leavings(s.fires.list[0]).is_empty(),"raked out once")

func mending():
	stand(1.45)
	var coat=Items.make("jacket",1,{"hole":.7})
	s.body.worn={"coat":coat,"feet":Items.make("sneakers")}
	var teeth=s.fight.covered("chest")
	coat.hole=0.
	t.test(teeth<s.fight.covered("chest")*.5,"teeth find the holes")
	s.body.worn.coat=Items.make("leather_jacket")
	t.test(s.fight.covered("chest")>.6,"leather keeps most of them out")
	s.body.worn.coat=coat
	coat.hole=.6
	s.start("sew",coat,"")
	t.test(s.doing.is_empty(),"no patch without a needle")
	s.bag=[Items.make("bone_needle"),Items.make("thread",4),Items.make("rag",3)]
	t.test(h.life_screen.mending(coat).size()==1,"the bag offers to patch it")
	s.start("sew",coat,"")
	by.wait_done(g)
	t.test(coat.hole<.2 and Items.count(s.bag,"thread")==2 and Items.count(s.bag,"rag")==1,"patched with thread and cloth: %.2f"%coat.hole)
	var was=s.body.worn.feet.get("hole",0.)
	s.wear_clothes(100.)
	t.test(s.body.worn.feet.hole>was+.05 and s.body.worn.feet.hole<.5 and s.body.worn.coat.hole<s.body.worn.feet.hole+.2,"shoes wear out first: %.2f in a hundred hours"%s.body.worn.feet.hole)
	var axe=Items.make("axe",1,{"left":200})
	s.bag=[axe,Items.make("whetstone"),Items.make("stone_axe",1,{"left":5})]
	t.test(h.life_screen.mending(axe).size()==1 and h.life_screen.mending(s.bag[2]).is_empty(),"iron can be whetted, stone cannot")
	var first=0
	for i in 20:
		s.works.hone(axe)
		if i==0:first=axe.left
	t.test(first>450 and axe.left<Items.DEF.axe.uses and axe.honed>=10,"each time a little less comes back: %d, then %d of %d"%[first,axe.left,Items.DEF.axe.uses])
	# Found things are worn.
	var r=RandomNumberGenerator.new()
	r.seed=5
	var things=Loot.draw(r,Loot.CLOTHES,200,1.).filter(func(i):return Items.DEF[i.id].has("slot"))
	var worn=things.filter(func(i):return i.get("hole",0.)>.05).size()
	t.test(worn>things.size()*.25 and worn<things.size()*.7,"%d of %d clothes found have holes"%[worn,things.size()])

func lights():
	stand(1.98)
	s.bag=[Items.make("candle",1,{"fuel":4.}),Items.make("lighter")]
	s.works.torch(true,"candle")
	for i in 20:
		if s.flare<=0.:s.works.torch(true,"candle")
	t.test(s.flare>3.9 and s.wick=="candle" and s.works.in_hand()=="candle","a candle in the hand")
	s.works.torch(false)
	t.test(s.flare==0. and s.find("candle").fuel>3.9,"blown out it is kept")
	s.bag=[Items.make("oil_lamp",1,{"fuel":.1}),Items.make("lighter")]
	for i in 20:
		if s.flare<=0.:s.works.torch(true)
	s.dry=1.
	s.works.burn(.2)
	t.test(s.flare==0. and s.has("clay_lamp"),"a lamp burns out and can be filled again")

func herbs():
	stand(30.8)
	var seen={}
	var most=0
	for k in g.scene.chunks:
		var finds=g.scene.chunks[k].get("finds",[])
		most=maxi(most,finds.size())
		for f in finds:seen[f[0]]=seen.get(f[0],0)+1
	print("Finds around: ",seen,", most in one chunk ",most)
	t.test([Forage.NETTLE,Forage.YARROW,Forage.WORT,Forage.THYME].filter(func(k):return seen.has(k)).size()>=3,"herbs grow around")
	t.test(Forage.ripe(Forage.NETTLE,26.) and not Forage.ripe(Forage.NETTLE,20.) and Forage.ripe(Forage.WORT,3.) and not Forage.ripe(Forage.WORT,12.) and Forage.ripe(Forage.REED,20.),"nettles in spring, wort at midsummer, reeds all year")
	# Reeds stand along fresh water, never by the sea.
	var lake=t.spot(func(q):return L.dist(q)>.3 and L.dist(q)<1.2 and not L.salty(q) and L.slope(q).length()<.2 and absf(L.road_at(q)[0])>20. and q.distance_to(L.nearest_node(q).p)>L.nearest_node(q).radius+40.,Vector2.ZERO,7.,260)
	g.scene.clear()
	g.scene.update(lake,90.)
	g.scene.finish()
	stood=lake
	var reeds=0
	var wrong=0
	for k in g.scene.chunks:
		for f in g.scene.chunks[k].get("finds",[]):
			if f[0]!=Forage.REED:continue
			reeds+=1
			if L.dist(f[1])<0. or L.dist(f[1])>3. or L.salty(f[1]):wrong+=1
	t.test(reeds>5 and wrong==0,"%d reeds along the shore"%reeds)
	s.bag=[]
	s.body.worn={}
	var nettle=[Forage.NETTLE,s.here(),0.,1.,225.,Vector2i.ZERO,999]
	s.start("pick",nettle)
	var bare=s.doing.secs
	s.stop()
	s.body.worn={"hands":Items.make("gloves")}
	s.start("pick",nettle)
	t.test(bare>s.doing.secs*1.4,"nettles sting bare hands")
	s.stop()

func weapons():
	stand(1.45)
	s.body.worn={}
	s.bag=[Items.make("sling"),Items.make("stone",3)]
	s.hunt.take_up("sling")
	t.test(s.fight.arms()==["sling"] and s.hunt.ammo()=="stone" and s.hunt.ready(),"a sling throws stones")
	s.hunt.aiming=true
	s.hunt.way=Vector2.UP
	s.hunt.pull=1.
	s.hunt.loose()
	t.test(s.hunt.flying.size()==1 and s.hunt.flying[0].id=="stone" and Items.count(s.bag,"stone")==2,"one flies")
	by.play(g,3.)
	t.test(s.hunt.flying.is_empty() and s.hunt.stuck.size()<=1,"and falls")
	s.hunt.draw()
	s.bag=[Items.make("nailed_bat"),Items.make("spear",1,Recipes.ALL.spear_iron.extra.duplicate()),Items.make("iron_arrow",2),Items.make("fletched",2),Items.make("bow")]
	t.test(Items.label(s.bag[1]).begins_with("Demir mızrak") and s.bag[1].left==260,"an iron spear is called one")
	s.hunt.take_up("bow")
	t.test(s.hunt.ammo()=="iron_arrow","the best arrow first")
	t.test(s.fight.HAND.nailed_bat.harm>s.fight.HAND.bat.harm*1.3,"nails make a bat worse")
	s.hunt.take_up("bow")

func alarm():
	stand(1.02)
	s.bag=[Items.make("alarm")]
	s.hunt.place("alarm")
	t.test(s.hunt.traps.size()==1 and not s.has("alarm"),"the cord is strung")
	s.hunt.draw()
	s.body.tired=1.
	s.body.asleep=true
	s.hunt.ear=0.
	s.hunt.listen(.1)
	t.test(s.body.asleep,"quiet as long as nobody comes")
	s.undead.list.append({"p":s.hunt.traps[0].p,"floor":-1,"mood":"walk"})
	s.hunt.ear=0.
	s.hunt.listen(.1)
	t.test(not s.body.asleep and s.hunt.traps[0].has("rung"),"one of the dead walks into it and he wakes")
	s.undead.list.clear()
	s.hunt.pick_up(s.hunt.traps[0])
	t.test(s.has("alarm") and s.hunt.traps.is_empty(),"taken down again")
	# Racks dry more than meat.
	var rack={"p":s.here(),"turn":0.,"things":[{"item":Items.make("mushroom",4,{"born":s.time}),"done":.999},{"item":Items.make("apple",2,{"born":s.time}),"done":.999}]}
	s.larder.dry(rack,3.,20.)
	t.test(rack.things[0].item.id=="dried_mushroom" and rack.things[1].item.id=="dried_apple","mushrooms and apples dry too")

# Books in their order, drawings from the magazine, dead things taken apart and mended.
func electronics():
	const Gadgets=preload("res://life/gadgets.gd")
	stand(1.45)
	s.skills.clear()
	s.skills.read={}
	var bench=put("bench",Vector2(0,-1.5))
	g.walker.hero.p=Builds.seat(s.builds.pieces[bench])+Vector2(0,1.)
	t.test(Gadgets.ISSUES.all(func(id):return Recipes.ALL.has(id)) and Gadgets.ISSUES.size()==Gadgets.HOLDS.size() and Recipes.ALL.keys().filter(func(id):return Recipes.skill(id)=="electro").all(func(id):return Recipes.RANK.get(id,0)>0),"every drawing belongs to a device, and none is made without learning")
	# Without a book the hands get nowhere.
	s.skills.practise("electro",50.)
	t.test(s.skills.level("electro")==0,"nobody finds out alone how a circuit works")
	s.bag=[Gadgets.book(2),Gadgets.paper(0)]
	s.start("read",s.bag[0])
	var early=s.doing.is_empty()
	s.start("read",s.bag[1])
	t.test(early and s.doing.is_empty(),"neither the second volume nor the magazine makes sense before the first")
	var tops=[]
	for v in [1,2,3]:
		for k in 4:s.skills.leaf("electro%d"%v,1.)
		var after=s.skills.level("electro")
		s.skills.practise("electro",500.)
		tops.append([after,s.skills.level("electro")])
	t.test(tops[0][1]==3 and tops[1][1]==6 and tops[2][1]==10 and tops[0][0]>=1 and tops[1][0]<=tops[1][1],"each volume lifts the ceiling: 3, 6, 10 %s"%str(tops))
	# A drawing is needed on top of the step.
	t.test(not row("craft","lure").ok and s.works.needs("lure").any(func(n):return not n[1] and n.size()>2 and n[2].has("learn")),"who has the step still needs the drawing")
	s.skills.leaf("mag0",1.)
	s.bag=[]
	for f in Recipes.ALL.lure.from:give(f[0],f[1])
	give("solder_iron",1)
	t.test(row("craft","lure").ok,"with issue %d of the magazine it can be built"%Gadgets.FIRST_ISSUE)
	# Taking apart: more in better hands, never nothing.
	var few=0
	var many=0
	var kinds={}
	for k in 60:
		for id in Gadgets.INSIDE:
			var low=Gadgets.parts(id,0,s.dice)
			var high=Gadgets.parts(id,10,s.dice)
			if low.is_empty() or high.is_empty():few+=9999
			few+=Items.count(low,"chip")
			many+=Items.count(high,"chip")
			for i in high:kinds[i.id]=true
	t.test(few==0 and many>300 and kinds.has("circuit"),"a beginner breaks the small parts, a master saves them (%d)"%many)
	s.bag=[Items.make("dead_radio")]
	s.works.gut(s.bag[0])
	t.test(not s.has("dead_radio") and not s.bag.is_empty(),"a dead radio becomes parts")
	# Mending: the same thing as a new one.
	s.bag=[]
	for f in Recipes.ALL.fix_radio.from:give(f[0],f[1]+3)
	give("solder_iron",1)
	for k in 12:
		if not s.has("radio"):s.works.craft("fix_radio")
	t.test(s.has("radio") and s.find("radio").charge>.2,"mended, the radio speaks again")
	s.find("radio").charge=0.
	give("dynamo",1)
	t.test(h.life_screen.uses(s.find("dynamo")).any(func(u):return u[1]=="crank"),"the dynamo has a crank")
	s.start("crank",s.find("dynamo"))
	by.play(g,9.)
	t.test(s.find("radio").charge>.1,"and fills it by hand (%.2f)"%s.find("radio").charge)
	# A search has to lead somewhere: a library and a shop of sets have the first volume.
	var found=[0,0]
	for k in 400:
		for q in [[0,"books","reading","library"],[1,"shelf","TEKNIK","flat"]]:
			for i in Loot.box(q[1],q[2],q[3],Vector2(k*13.,k*7.),0,5.):
				if i.get("about","")=="electro1":found[q[0]]+=1
	# A library has some forty bookcases: one in thirty is enough for each to have it.
	t.test(found[0]*30>400 and found[1]>5,"the first volume is there for who looks: %s in 400 shelves"%str(found))
	guards()
	panel()
	# All of it lives through a save.
	var data=bytes_to_var(var_to_bytes(s.pack()))
	s.unpack(data)
	t.test(s.skills.finished("electro3") and s.skills.finished("mag0") and not s.skills.finished("mag1"),"what was read stays read")
	s.skills.clear()

func guards():
	s.bag=[Items.make("lure")]
	s.undead.list.clear()
	s.hunt.traps.clear()
	s.hunt.place("lure")
	var trap=s.hunt.traps[0]
	var z={"p":trap.p+Vector2(30,0),"floor":-1,"mood":"walk","bored":0.,"heat":0.,"sees":false,"goal":Vector2.ZERO,"think":0.}
	s.undead.list.append(z)
	var began=s.time
	s.hunt.call_out(trap)
	var quiet=z.heat==0.
	trap.day=began-30./3600.
	s.hunt.call_out(trap)
	t.test(quiet and z.heat>9. and z.goal.distance_to(trap.p)<8.,"the noise maker waits, then calls the dead to itself")
	trap.day=began-200./3600.
	s.hunt.call_out(trap)
	z.heat=0.
	s.hunt.call_out(trap)
	s.hunt.pick_up(trap)
	t.test(z.heat==0. and s.hunt.traps.is_empty() and s.has("chip") and not s.has("lure"),"after a while its battery is flat and parts are left")
	s.bag=[Items.make("sensor")]
	s.hunt.place("sensor")
	s.hunt.sense(s.hunt.traps[0])
	var still=not s.hunt.traps[0].has("rung")
	s.body.asleep=true
	z.p=s.hunt.traps[0].p+Vector2(0,5)
	s.hunt.sense(s.hunt.traps[0])
	t.test(still and s.hunt.traps[0].has("rung") and not s.body.asleep,"the motion alarm wakes him at six metres")
	s.hunt.draw()
	s.undead.list.clear()
	s.hunt.pick_up(s.hunt.traps[0])
	t.test(s.has("sensor"),"and is taken along again")

# Power without petrol and without noise.
func panel():
	stand(11.5)
	g.climate.jump(11.5)
	s.time=g.climate.time
	var k=put("solar",Vector2(3,3))
	var lamp=put("lamp",Vector2(6,3))
	var warm=put("heater",Vector2(6,6))
	var had=g.climate.cloud
	g.climate.cloud=0.
	s.power.shine(0.)
	s.power.gather()
	t.test(s.power.sunshine()>.8 and s.power.current(lamp) and not s.power.current(warm),"at noon the panel feeds the lamp, a heater is too much for it")
	s.wild.din=0.
	s.power.hours(1.)
	t.test(s.wild.din==0.,"and nobody hears it")
	g.climate.cloud=1.
	var dull=s.power.sunshine()
	g.climate.cloud=0.
	t.test(dull<.3,"clouds take most of it")
	var q=s.builds.pieces[k]
	g.walker.hero.p=Builds.middle(k)+Vector2(0,1.1)
	s.bag=[Items.make("battery",1,{"health":1.,"charge":.1})]
	s.power.cell(k)
	for i in 6:s.power.hours(.5)
	t.test(q.has("cell") and q.cell.charge>.5,"a battery fills in the sun (%.2f)"%q.cell.charge)
	s.time=floorf(s.time)+.98
	s.power.hours(.5)
	s.power.gather()
	t.test(s.power.sunshine()==0. and s.power.current(lamp),"and lights the lamp at night")
	q.cell.charge=.021
	for i in 4:s.power.hours(1.)
	s.power.gather()
	t.test(not s.power.current(lamp),"until it is empty")
	t.test(s.power.thing_of(q).any(func(i):return i.id=="battery") and s.power.thing_of(q).any(func(i):return i.id=="solar"),"taken down it gives back panel and battery")
	g.climate.cloud=had

# Everything new lives through a save.
func kept():
	stand(1.45)
	var k=put("kiln",Vector2(0,-1.7))
	s.builds.pieces[k].load={"in":[{"id":"raw_pot","n":1,"dry":1.}],"left":3.,"all":7.}
	s.bag=[{"id":"clean_water","n":1,"full":.5,"case":"flask"},Items.make("axe",1,{"honed":2,"left":300})]
	s.body.worn={"coat":Items.make("jacket",1,{"hole":.4})}
	s.searched[Vector4i(1,2,0,5)]={"things":[],"day":1.,"gone":true}
	s.flare=2.
	s.wick="candle"
	var told=var_to_bytes(s.pack())
	s.builds.clear()
	s.unpack(bytes_to_var(told))
	t.test(s.builds.pieces[k].load.left==3. and s.bag[0].case=="flask" and s.bag[1].honed==2 and s.body.worn.coat.hole==.4 and s.wick=="candle" and s.searched[Vector4i(1,2,0,5)].has("gone"),"kept in the save")
	s.flare=0.
	s.searched.clear()

# In a house: emptied furniture becomes boards and nails, and stays gone.
func furniture():
	var town=L.node(8,-8)
	g.walker.hero.p=town.p
	g.view_on_foot(0.,true)
	g.scene.update(town.p,90.)
	g.scene.finish()
	s.bag=[Items.make("stone_hammer")]
	s.body=Body.new(4)
	var block=null
	for k in g.scene.chunks:
		for item in g.scene.chunks[k].items:
			var b=item.get("build")
			if b!=null and b.use in ["flat","house"] and block==null and not Plans.outs(b).is_empty():block=item
	if block==null:
		t.test(false,"a house to take apart")
		return
	s.house.drop()
	s.house.take(block)
	g.walker.hero.p=s.house.to_world(Vector2.ZERO)
	s.house.inside=true
	s.house.collect(0,true)
	var list=s.house.things()
	var k=-1
	for i in list.size():
		if Salvage.WHAT.has(list[i].k) and not list[i].k in Plans.SOFT and k<0:k=i
	t.test(k>=0,"%d pieces of furniture on the floor"%list.size())
	if k<0:return
	var before=s.house.storeys[0].rects.size()
	s.house.unmake(k)
	var got=s.bag.size()-1
	for q in s.piles:got+=q.things.size()
	t.test(got>=1 and s.house.storeys[0].rects.size()==before-1 and s.house.stripped(0)==[k],"a %s became %s"%[list[k].k,", ".join(s.bag.slice(1).map(func(i):return "%d %s"%[i.n,i.id]))])
	s.house.collect(0,true)
	t.test(s.house.things()[k].has("gone") and s.house.things().size()==list.size() and s.house.storeys[0].rects.size()==before-1,"and the room is drawn without it")
	# Two in a row, the second while the room is still being drawn.
	var more=range(list.size()).filter(func(i):return i!=k and Salvage.WHAT.has(list[i].k)).slice(0,2)
	for i in more:s.house.unmake(i)
	s.house.collect(0,true)
	t.test(more.all(func(i):return s.house.things()[i].has("gone")) and s.house.stripped(0).size()==more.size()+1,"%d more in a row are gone too"%more.size())
	s.house.drop()
	s.house.take(block)
	s.house.collect(0,true)
	t.test(s.house.things()[k].has("gone"),"and stay gone when he comes back")
	s.house.inside=false
