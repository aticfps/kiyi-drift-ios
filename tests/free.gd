extends RefCounted
# PART=free: the free modes hold all there is. The free drive with everything that lives, every
# kind of place to go to, everything there is in the panel of the creative mode.
const L=preload("res://world/land.gd")
const Creative=preload("res://life/creative.gd")
const Finder=preload("res://world/finder.gd")
const Items=preload("res://life/items.gd")
const Builds=preload("res://life/builds.gd")
const Beasts=preload("res://life/beasts.gd")
const Undead=preload("res://life/undead.gd")
const Building=preload("res://world/building.gd")
const Palette=preload("res://life/palette.gd")
var t
var g
var s
var h
var c

func _init(to):t=to

func steps(n:int,gas:=0.):
	for i in n:
		h.throttle=gas
		h.fingers={9:"gas"} if gas!=0. else {}
		g._physics_process(1./60.)

func choose(what:String,with)->bool:
	var p=h.palette
	for i in p.PAGES.size():
		if p.grid():continue
	for row in p.lines():
		for q in row[1]:
			if q[1]==what and (with==null or q[2]==with):
				p.run(q[1],q[2])
				return true
	return false

func page(what:String):
	if h.mode!="wand":g.on_action("wand")
	for i in h.palette.PAGES.size():if h.palette.PAGES[i][0]==what:h.palette.page=i

func run(tree:SceneTree):
	g=load("res://coast.tscn").instantiate()
	tree.root.add_child(g)
	await tree.process_frame
	g.set_physics_process(false)
	g.set_process(false)
	s=g.life
	h=g.hud
	c=s.creative
	s.file="user://denetim_serbest.save"
	wipe()
	Creative.rides=true
	drive()
	await tree.process_frame
	out()
	await tree.process_frame
	pause()
	water()
	snow()
	await tree.process_frame
	apart()
	listed()
	handled()
	panel()
	if OS.get_environment("SHORT")=="":await places(tree)
	await later(tree)
	g.on_action("home")
	Creative.rides=false
	wipe()
	g.queue_free()
	await tree.process_frame

func wipe():
	for end in ["",".old",".new"]:
		for path in [s.file,Creative.file_of(s.file)]:
			if FileAccess.file_exists(path+end):DirAccess.remove_absolute(path+end)

func drive():
	g.on_action("life_new")
	s.bag=[Items.make("stick",3)]
	g.on_action("home")
	var kept=g.kept_time
	g.on_action("free")
	t.test(s.on and c.on and c.ride=="free" and h.mode=="drive" and not g.paused,"the free drive has a life of its own around it")
	t.test(s.cars.driving!=null and s.cars.driving.on and g.sim.power==1. and L.ground_kind(g.sim.p)==L.GRAVEL,"he sits in a car that runs, on the road")
	t.test(absf(s.time-kept)<.001 and absf(g.climate.time-kept)<.001 and L.SEED==g.kept_seed,"in the world and at the time of the menu")
	t.test(s.path()=="" and h.waiting!="","nothing of it is written over the survivor")
	var from=g.sim.p
	var tank=s.cars.driving.fuel
	steps(300,1.)
	t.test(g.sim.p.distance_to(from)>15. and s.here()==g.sim.p,"it drives: %.0f m"%g.sim.p.distance_to(from))
	t.test(s.cars.driving.fuel==tank,"and the tank stays full")
	c.rules.fuel=false
	steps(300,1.)
	t.test(s.cars.driving.fuel<tank,"unless he wants to try that as well")
	c.rules.fuel=true
	t.test("wand" in h.looks.row("drive"),"the wand is at hand while driving")

func out():
	g.on_action("restart")
	steps(2)
	t.test(g.can_walk(),"he can get out: %s"%[[g.walker.active,g.paused,h.mode,g.sim.v,g.sim.sunk]])
	g.on_action("leave")
	steps(20)
	t.test(h.mode=="foot" and s.on and s.cars.driving==null and s.cars.all().size()>0,"and walk in the same world")
	# Everything the survivor has: animals, the dead, people, houses, work.
	t.test(not c.animals(Beasts.DEER,2).is_empty() and c.zombies(0,3)>0,"animals and the dead come when called")
	steps(30)
	t.test(s.undead.list.size()>0 and s.wild.herds.size()>0,"and live")
	c.clear_all()
	c.go_to(c.find_place("village"))
	var it=s.house.nearest(s.here(),80.)
	t.test(it!=null,"a village with houses")
	if it!=null:
		s.house.take(it)
		s.house.collect(0,true)
		var way=s.house.ways[0]
		s.house.set_door(0,true)
		g.walker.hero.p=s.house.to_world(Vector2(way.x,way.z-1.2))
		s.at=g.walker.hero.p
		steps(20)
		t.test(s.house.inside,"whose doors open")
	c.go_to(Creative.field())
	t.test(s.crafts().size()>60,"and all he can make")
	g.on_action("restart")
	t.test(h.mode=="drive" and s.cars.driving!=null and s.cars.driving.on and not g.walker.active,"the pause screen puts him back in his car")

func pause():
	s.cars.driving.damage=.7
	s.cars.driving.tyres[0].air=0.
	s.cars.load_sim(s.cars.driving)
	g.on_action("pause")
	t.test(h.options().map(func(o):return o[0])==["play","restart","home","tune"],"the pause screen of the free drive")
	for k in 3:t.test(h.at(h.skip_rect(k).get_center())==h.SKIPS[k][0],"%s is there"%h.SKIPS[k][1])
	var was=s.time
	g.on_action("later")
	t.test(absf(s.time-was-.25)<.001 and absf(g.climate.time-s.time)<.001,"six hours pass for all")
	g.on_action("restart")
	t.test(s.cars.driving.damage==0. and s.cars.driving.tyres[0].air==1. and g.sim.damage==0. and L.drive_dist(g.sim.p)>0.,"and the car is whole again: %s"%[[s.cars.driving.damage,s.cars.driving.tyres,g.sim.damage,L.road_at(g.sim.p)[0]]])
	var time=s.time
	g.on_action("home")
	t.test(not s.on and c.ride=="" and absf(g.kept_time-time)<.001,"the menu keeps the time of the free drive")
	g.on_action("free")
	t.test(absf(s.time-time)<.001,"and goes on from it")

func water():
	var p=L.find(g.sim.p,20.,300,func(q):return L.dist(q)<-14.)
	if p==Vector2.INF:
		t.test(false,"water")
		return
	g.on_action("restart")
	steps(20)
	var road=g.sim.p
	g.sim.p=p
	g.scene.update(p,70.)
	steps(700)
	t.test(h.mode=="drive" and g.sim.sunk==0. and g.sim.p.distance_to(road)<90. and L.drive_dist(g.sim.p)>0. and g.sim.power==1.,"out of the water he stands on the road again: %s"%[[h.mode,g.sim.sunk,L.drive_dist(g.sim.p),g.sim.power]])

func snow():
	g.on_action("home")
	var kept=g.kept_time
	g.on_action("snow")
	t.test(s.on and c.ride=="snow" and g.climate.season()==2 and L.snow_depth(g.sim.p,g.climate.depth)>5. and s.cars.driving!=null,"the snow drive is the same world in winter")
	steps(60,1.)
	g.on_action("home")
	t.test(g.kept_time==kept,"and leaves the date of the other alone")

func apart():
	g.on_action("life")
	t.test(s.on and not c.on and c.ride=="" and Items.count(s.bag,"stick")==3 and not s.has("axe") and s.person.k("dead")==1. and s.cars.list.is_empty(),"the survivor has what he had, and nothing more")
	g.on_action("home")

# Whatever a table of the game holds stands in the panel, without anybody adding it there.
func listed():
	g.on_action("creative")
	var stock=c.stock()
	var ids={}
	for q in stock:ids[q[0].id]=true
	t.test(Items.DEF.keys().all(func(k):return ids.has(k)),"all %d things of the game can be had"%Items.DEF.size())
	t.test(stock.all(func(q):return q[1] in Creative.SHELVES),"each on a shelf")
	var p=h.palette
	page("cars")
	p.kept.clear()
	t.test(p.cells().filter(func(q):return q.has("car")).size()==Creative.Makes.KINDS.size(),"all cars")
	page("living")
	var beasts=p.cells().filter(func(q):return q.has("beast"))
	t.test(beasts.filter(func(q):return q.beast<99).size()==Beasts.WHAT.size() and beasts.filter(func(q):return q.beast>=100 and q.beast<150).size()==Undead.KIND.size() and p.COATS.size()==Beasts.WHAT.size(),"all animals and all of the dead")
	page("pieces")
	p.shelf.pieces=0
	t.test(p.cells().filter(func(q):return q.sign.begins_with("#")).size()==Builds.KIND.size(),"all %d pieces to build"%Builds.KIND.size())
	t.test(Creative.SKIES.size()==Creative.SKY_NAMES.size(),"every weather has its name")
	var points=[]
	var names=[]
	for q in Creative.places():
		for o in q[1]:
			points.append(o[1])
			names.append(o[0])
	var want=[]
	for k in Building.CIVIC:if not k in Finder.ELSEWHERE:want.append("city:"+k)
	for k in Building.SHOWN:want.append("city:"+k)
	for k in Finder.Sights.MORE:want.append("sight:"+k)
	for k in Finder.Relics.KINDS:want.append("relic:"+k)
	for k in Finder.Flyover.KINDS:want.append("over:"+k)
	for k in L.BIOME_NAMES:want.append(k)
	for k in L.Landmark.DEAD:want.append(k)
	for k in L.Landmark.Safe.KINDS:want.append(k)
	t.test(want.all(func(k):return k in points),"%d kinds of places, none left out: %s"%[points.size(),want.filter(func(k):return not k in points)])
	var twice=names.filter(func(n):return names.count(n)>1)
	t.test(twice.is_empty() and names.all(func(n):return Finder.NAMES.values().has(n) or n==Creative.low(n) or n[0]==n[0].to_upper()),"each by a name of its own: %s"%[twice])
	t.test(want.all(func(k):return not ":" in k or Finder.NAMES.has(k.get_slice(":",1))),"in Turkish")
	h.palette.close_box()
	g.on_action("play")

# Every button of every thing, pressed and carried through: nothing may break on the way.
func handled():
	c.go_to(Creative.field())
	var n=0
	var dead=[]
	for q in c.stock():
		s.bag.clear()
		c.give(q[0],1)
		var item=s.bag[-1]
		for u in h.life_screen.uses(item):
			if not s.bag.any(func(i):return is_same(i,item)):
				s.bag.clear()
				s.bag.append(q[0].duplicate(true))
				item=s.bag[-1]
			if u.size()<3 or u[1]=="":dead.append([q[0].id,u])
			var heard=t.ear.heard.size()
			s.start(u[1],u[2] if not u[2] is Dictionary else item,u[0])
			for k in 2:
				if not s.doing.is_empty():s.doing.left=.01
				g._physics_process(1./60.)
			s.stop()
			if t.ear.heard.size()>heard:dead.append([q[0].id,u[1]])
			n+=1
			s.body.asleep=false
		if s.stock.list.size()>4:s.stock.clear()
		h.life_screen.close()
		if h.mode!="foot":g.on_action("play")
	s.bag.clear()
	s.builds.pieces.clear()
	t.test(n>500 and dead.is_empty(),"all %d uses of things work: %s"%[n,dead])

func panel():
	page("world")
	var day=s.time
	t.test(choose("day",5) and int(fposmod(s.time,8.))==5 and s.time>day and s.time<day+32.1,"any day of the season")
	g.on_action("play")
	page("world")
	t.test(choose("snow",80.) and g.climate.depth[0]==80.,"deep snow")
	g.on_action("play")
	page("world")
	var n=g.weather.sky.count
	t.test(choose("bolt",null) and g.weather.sky.count==n+1,"lightning when he wants it")
	steps(5)
	t.test(g.weather.sky.fresh.is_empty() and g.bolt.flash!=null,"strikes")
	page("places")
	t.test(not h.palette.grid() and h.palette.laid()[0].size()>85,"the page of places")
	t.test(h.palette.laid()[0].all(func(q):return q[0].size.y>=26. and q[0].end.x<=h.palette.list_box().end.x),"every one of them within the panel")
	choose("chart",null)
	t.test(g.atlas().knows(s.here()+Vector2(1200.,0.)),"the land around goes on the map")
	g.on_action("play")

func places(tree:SceneTree):
	var lost=[]
	var far=0
	for q in Finder.groups():
		for o in q[1]:
			# What was left behind goes with the next frame.
			await tree.process_frame
			c.go_to(Creative.field())
			var p=Finder.find(s.here(),o[1])
			if p==Vector2.INF or not c.go_to(p):
				lost.append(o[1])
				continue
			var me=s.here()
			far+=1
			if g.walker.inside(me,.2) or L.drive_dist(me)<.3 or me.distance_to(p)>60.:lost.append([o[1],"stuck"])
			var kind=o[1].get_slice(":",1)
			if o[1].begins_with("city:"):
				var near=false
				for k in g.scene.chunks:
					for it in g.scene.chunks[k].items:
						if it.get("build")!=null and it.build.kind==kind and it.build.p.distance_to(me)<45.:near=true
				if not near:lost.append([o[1],"not there"])
	t.test(lost.is_empty(),"%d kinds of places can be gone to: %s"%[far,lost])

# On the phone the search runs beside the panel.
func later(tree:SceneTree):
	c.go_to(Creative.field())
	Palette.workers=true
	page("places")
	var p=h.palette
	p.look_for("relic:trunk")
	t.test(h.mode=="wand" and p.told!="" and not p.search.is_empty(),"the panel says that it is looking")
	var n=0
	while h.mode=="wand" and n<2000:
		n+=1
		OS.delay_msec(5)
		p.tick()
	t.test(h.mode=="foot" and s.here().distance_to(Creative.field())>30.,"and goes there when it has found it")
	page("places")
	var here=s.here()
	p.look_for("relic:cart")
	g.on_action("play")
	p.drop()
	p.settle()
	p.tick()
	t.test(p.late.is_empty() and s.here()==here,"closed before that, he stays")
	Palette.workers=false
	await tree.process_frame
