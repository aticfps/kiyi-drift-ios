extends RefCounted
# Checks of the creative mode (PART=creative): a world and a file of its own, everything at
# hand, every deed of its panel, the rules that can be put back, and survival left alone.
const L=preload("res://world/land.gd")
const Items=preload("res://life/items.gd")
const Creative=preload("res://life/creative.gd")
const Palette=preload("res://life/palette.gd")
const Mechanic=preload("res://drive/mechanic.gd")
const Builds=preload("res://life/builds.gd")
const Beasts=preload("res://life/beasts.gd")
const FILE:="user://check_creative.save"
var t
var g
var h
var s
var c
var tree

func _init(to):t=to

func press(p:Vector2):
	t.touch(h,9,p,true)
	t.touch(h,9,p,false)

func steps(n:int,stick:=Vector2.ZERO,run:=false):
	for i in n:
		h.stick=stick
		h.sprint=run
		g._physics_process(1./120.)
	h.stick=Vector2.ZERO
	h.sprint=false

func wipe():
	for f in [FILE,Creative.file_of(FILE)]:
		for end in ["",".old",".new"]:
			if FileAccess.file_exists(f+end):DirAccess.remove_absolute(f+end)

# The panel, on this page. Leaves it open.
func open(what:String):
	if h.mode!="wand":g.on_action("wand")
	for i in Palette.PAGES.size():
		if Palette.PAGES[i][0]==what:press(h.palette.page_box(i).get_center())

# Taps a button of the lines.
func choose(what:String,with)->bool:
	var pal=h.palette
	# Places are measured from the top of the list, wherever it was left.
	pal.scroll=0.
	for q in pal.laid()[0]:
		if q[1][1]!=what or typeof(q[1][2])!=typeof(with) or q[1][2]!=with:continue
		pal.scroll=0.
		var y=q[0].position.y
		pal.scroll=clampf(y-pal.list_box().get_center().y,0.,pal.far())
		for r in pal.laid()[0]:
			if r[1][1]==what and typeof(r[1][2])==typeof(with) and r[1][2]==with:
				press(r[0].get_center())
				return true
	return false

func run(tree_:SceneTree):
	tree=tree_
	wipe()
	g=load("res://coast.tscn").instantiate()
	tree.root.add_child(g)
	await tree.process_frame
	g.set_physics_process(false)
	g.set_process(false)
	h=g.hud
	s=g.life
	c=s.creative
	s.file=FILE
	g.on_action("home")
	apart()
	things()
	cars()
	living()
	pieces()
	world()
	await travel()
	body()
	rules()
	loose()
	keeping()
	g.queue_free()
	await tree.process_frame
	wipe()

# Its own line in the menu, its own file.
func apart():
	h.title.go("modes")
	t.test(h.options().map(func(o):return o[0])==["free","snow","creative","worlds"],"the menu has a line for the creative mode")
	g.on_action("life")
	s.bag=[Items.make("stick",3)]
	var stood=s.here()
	t.test(not c.on and not s.body.whole and h.at(h.wand_rect().get_center())!="wand","a survivor has no such panel")
	g.on_action("wand")
	t.test(h.mode=="foot" and not g.paused,"nor can it be called up")
	g.on_action("home")
	var kept=h.waiting
	press(t.line_of(h,"creative"))
	t.test(c.on and s.on and h.mode=="foot" and s.time>0. and Items.count(s.bag,"stick")==0,"it begins as someone else: %s"%L.region(s.here()))
	t.test(s.here().distance_to(stood)>50. and L.slope(s.here()).length()<.15 and L.nearest_node(s.here()).p.distance_to(s.here())<700.,"on open flat land near a village")
	t.test(FileAccess.file_exists(Creative.file_of(FILE)) and Creative.file_of(FILE)!=FILE and s.waiting()==kept and kept!="","kept in a file of its own, the survivor still waits: %s"%kept)
	t.test(s.skills.WHAT.keys().all(func(k):return s.skills.level(k)==10) and s.has("axe"),"he knows everything and has tools")
	press(h.wand_rect().get_center())
	t.test(h.mode=="wand" and g.paused,"the button opens the panel and the world waits")
	press(h.palette.close_box().get_center())
	t.test(h.mode=="foot" and not g.paused,"and closes it")

func things():
	open("things")
	var pal=h.palette
	var ids={}
	for q in pal.stock:ids[q[0].id]=true
	t.test(ids.size()==Items.DEF.size() and pal.stock.size()>ids.size()+20,"everything there is lies in it: %d kinds, %d cells"%[ids.size(),pal.stock.size()])
	var shelved=pal.stock.all(func(q):return q[1] in Creative.SHELVES)
	var filled=Creative.SHELVES.slice(1).all(func(n):return pal.stock.any(func(q):return q[1]==n))
	t.test(shelved and filled,"sorted on shelves, none of them empty")
	# Every one of them can be taken, weighed, named and drawn.
	s.bag.clear()
	for q in pal.stock:c.give(q[0],2)
	var fine=s.bag.all(func(i):return Items.label(i,s.time)!="" and Items.rot(i,s.time)==0)
	t.test(fine and Items.DEF.keys().all(func(id):return Items.count(s.bag,id)>=2),"two of each go into the bag, all fresh: %d kg"%roundi(Items.weight(s.bag)))
	t.test(s.load_share()==0. and s.fits(Items.make("log",5)),"and weigh nothing on him")
	var saved=bytes_to_var(var_to_bytes(s.pack()))
	t.test(saved.bag.size()==s.bag.size(),"they can be saved")
	s.bag.clear()
	press(pal.shelf_box(1).get_center())
	t.test(pal.cells().any(func(q):return q.item.id=="rifle") and not pal.cells().any(func(q):return q.item.id=="apple"),"the shelf of arms")
	for i in pal.cells().size():
		if pal.cells()[i].item.id!="rifle":continue
		pal.scroll=clampf(pal.cell_box(i).position.y-pal.list_box().position.y-60.,0.,pal.far())
		press(pal.cell_box(i).get_center())
	press(pal.act_box(1,2).get_center())
	t.test(h.mode=="foot" and s.hunt.arm=="rifle" and s.has("cartridges") and s.find("rifle").load==5,"a rifle goes loaded into his hand")
	c.wear(c.thing("parka"))
	t.test(s.body.worn.coat.id=="parka","clothes can be put on at once")
	open("things")
	press(pal.shelf_box(0).get_center())
	t.touch(h,9,pal.list_box().get_center(),true)
	t.drag(h,9,pal.list_box().get_center()-Vector2(0,120))
	t.touch(h,9,pal.list_box().get_center()-Vector2(0,120),false)
	t.test(pal.scroll>=119. and h.mode=="wand","the grid moves under the finger")
	pal.scroll=1e9
	pal.scroll=clampf(pal.scroll,0.,pal.far())
	var last=pal.cell_box(pal.cells().size()-1)
	t.test(last.end.y<=pal.list_box().end.y+1. and last.position.x>=pal.list_box().position.x,"down to the last one")
	press(pal.close_box().get_center())

func cars():
	for kind in Creative.Makes.KINDS:
		var n=s.cars.list.size()
		var car=c.car(kind,0)
		t.test(s.cars.list.size()==n+1 and car.kind==kind and Mechanic.missing(car,g.climate.air_at(g.felt_chill))=="" and car.p.distance_to(s.here())<30.,"%s comes ready to drive"%kind)
	var bad=c.car("coupe",1)
	t.test(Mechanic.missing(bad,15.)!="","or with parts missing: %s"%Mechanic.missing(bad,15.))
	g.walker.hero.p=g.walker.safe(bad.p+Vector2(2.4,0))
	s.sense=0.
	steps(3)
	t.test(is_same(c.near_car(),bad),"the one beside him")
	c.to_car("mend")
	c.to_car("fill")
	t.test(Mechanic.missing(bad,15.)=="" and bad.fuel==45.,"is mended and filled")
	g.board_car(bad)
	t.test(s.driving() and h.mode=="drive","he gets in")
	s.cars.turn_key()
	for i in 400:g._physics_process(1./120.)
	t.test(bad.on,"it starts")
	press(h.wand_rect().get_center())
	t.test(h.mode=="wand","the panel opens at the wheel too")
	c.to_car("harm")
	t.test(bad.damage>.3 and g.sim.damage>.3,"it can be damaged")
	c.to_car("mend")
	t.test(g.sim.damage==0. and bad.on and g.sim.power==1.,"and mended while it runs")
	var here=s.here()
	h.palette.run("go","road")
	t.test(h.mode=="drive" and s.driving() and s.here().distance_to(here)>5.,"he and the car go elsewhere together")
	for i in 60:g._physics_process(1./120.)
	t.test(g.sim.p.distance_to(s.here())<.01 and L.dist(g.sim.p)>1.,"and stand on land")
	g.sim.v=Vector2.ZERO
	g.change_seat(false)
	var n=s.cars.list.size()
	c.to_car("drop")
	t.test(s.cars.list.size()==n-1,"a car can be taken away")

func living():
	c.go_to(Creative.field())
	c.clear_all()
	for i in Beasts.WHAT.size():
		c.clear_all()
		var herd=c.animals(i,1)
		if not herd.is_empty():
			steps(3)
			herd=s.wild.herds.get(herd.cell,{})
		t.test(not herd.is_empty() and herd.list.size()==1 and herd.list[0].kind==i,"%s stands before him"%Beasts.WHAT[i].name)
	c.clear_all()
	c.animals(Beasts.DEER,5)
	c.game_of(Beasts.BOAR)
	c.tame(Beasts.HEN)
	t.test(s.wild.herds.values().any(func(q):return q.list.size()==5) and s.wild.dead.size()==1 and s.stock.list.size()==1,"a herd, one to skin, and a tame one")
	c.rules.unseen=true
	var made=c.zombies(0,5)+c.zombies(2,5)
	steps(240)
	t.test(made==10 and s.undead.list.size()==10 and s.undead.chasing==0,"ten of the dead do not notice whom nobody sees")
	c.rules.unseen=false
	# They stand at the edge of what they can make out: he calls, and they come and see him.
	for i in 12:
		s.sound(s.here(),40.)
		steps(300)
		if s.undead.chasing>0:break
	t.test(s.undead.chasing>0,"until he shows himself: %d after him"%s.undead.chasing)
	var low=1.
	for i in 1800:
		steps(1)
		low=minf(low,s.body.health)
	t.test(s.over=="" and low==1. and s.body.wounds.is_empty(),"and they cannot hurt him")
	c.clear_all()
	t.test(s.undead.list.is_empty() and s.wild.herds.is_empty() and s.wild.dead.is_empty(),"all of them gone at a word")
	for what in ["trader","needy","robbers"]:
		s.folk.visit(what)
		t.test(s.folk.list.any(func(z):return z.kind=={"trader":"trader","needy":"visitor","robbers":"robbers"}[what]),"%s comes along"%what)
		c.clear_all()
	t.test(s.folk.list.is_empty(),"and leaves again")

func clear(b):
	# A roof comes down with its wall.
	while not b.pieces.is_empty():b.raze(b.pieces.keys()[0],0.)

func pieces():
	var b=s.builds
	var good=0
	var bad=[]
	for kind in Builds.KIND:
		clear(b)
		s.piles.clear()
		c.go_to(Creative.field())
		c.whole=true
		if kind in Builds.ROOFS:
			b.begin("logs")
			b.put()
		b.begin(kind)
		for i in 60:
			b.aim_at()
			if b.fine:break
			g.walker.hero.aim=Vector2.from_angle(i*.7)
			g.walker.hero.p+=Vector2(.35,.1) if i%4==3 and not kind in Builds.ROOFS else Vector2.ZERO
		b.put()
		b.draw(s.here())
		b.leave_off()
		if b.pieces.values().any(func(q):return q.kind==kind and q.n==Builds.steps(kind)):good+=1
		else:bad.append(kind)
	t.test(bad.is_empty() and good==Builds.KIND.size(),"every one of %d pieces stands finished at once %s"%[good,bad])
	clear(b)
	c.go_to(Creative.field())
	for q in [["generator","petrol"],["chest","store"],["bed","crop"],["kiln","load"]]:
		c.whole=true
		b.begin(q[0])
		for i in 40:
			b.aim_at()
			if b.fine:break
			g.walker.hero.aim=Vector2.from_angle(i*.7)
		b.put()
		b.leave_off()
		t.test(b.pieces.values().any(func(e):return e.kind==q[0] and e.has(q[1])),"%s can be used"%q[0])
	open("pieces")
	press(h.palette.cell_box(0).get_center())
	press(h.palette.act_box(1,2).get_center())
	t.test(h.mode=="foot" and b.placing=="fence" and not c.whole,"or a site is marked out, to be worked on")
	b.leave_off()
	clear(b)
	s.piles.clear()

func world():
	open("world")
	var day=s.time
	choose("hour",23.5)
	t.test(h.mode=="foot" and absf(g.climate.hour()-23.5)<.05 and s.time>day and s.time==g.climate.time,"night at a touch: %s"%g.climate.clock())
	open("world")
	choose("season",2)
	t.test(g.climate.season()==2 and s.time>day,"winter too")
	c.snow(40.)
	t.test(absf(g.climate.depth[5]-40.)<.1,"with snow lying")
	for k in [[1,0.,0.],[3,.7,0.],[4,1.,1.]]:
		c.rules.sky=k[0]
		c.apply()
		steps(30)
		t.test(is_equal_approx(g.climate.storm,k[1]) and is_equal_approx(g.climate.severe,k[2]),"the sky is as he wants it: %d"%k[0])
	c.rules.sky=0
	c.apply()
	t.test(g.climate.forced.is_empty(),"or as the calendar has it")
	c.to_season(0)
	c.to_hour(12.)
	c.rules.flow=0.
	var was=g.climate.time
	steps(240)
	t.test(g.climate.time==was,"time stands still")
	c.rules.flow=20.
	steps(1200)
	t.test(absf((g.climate.time-was)*3600.-200.)<8.,"or runs: ten seconds are %.0f"%((g.climate.time-was)*3600.))
	c.rules.flow=1.
	t.test(c.fire() and s.fires.list.size()==1 and s.fires.list[0].lit,"a fire burns")
	s.events.fly_in()
	t.test(not s.events.heli.is_empty(),"a helicopter is on its way")
	s.events.drop()
	t.test(s.events.crates.size()>0,"a crate falls")
	t.test(c.burn(),"grass burns")
	c.clear_all()

func travel():
	var seen=[]
	for q in Creative.PLACES:
		c.go_to(Creative.field())
		var from=s.here()
		var t0=Time.get_ticks_msec()
		var p=c.find_place(q[0])
		var took=Time.get_ticks_msec()-t0
		var there=c.go_to(p)
		var me=s.here()
		var ok=there and me.is_equal_approx(g.walker.hero.p) and L.drive_dist(me)>.3 and not g.walker.inside(me,.25) and g.scene.ready_at(me,40.) and (q[0]=="field" or me.distance_to(from)>20.)
		match q[0]:
			"village","town","big","city":ok=ok and L.nearest_node(me).size=={"village":1,"town":2,"big":3,"city":4}[q[0]]
			"bridge":ok=ok and L.find(me,2.,8,func(e):return L.on_bridge(e))!=Vector2.INF
			"river":ok=ok and L.river(me)<60.
			"lake":ok=ok and L.still_distance(me)<50.
			"field","camp","road":pass
			"airport","port","base","bunker","vault","depot","mill","tower","pier":ok=ok and L.Landmark.near(Rect2(me,Vector2.ZERO).grow(60.)).any(func(o):return o.kind==q[0])
			"haven","isle","post","lookout":ok=ok and L.Landmark.near(Rect2(me,Vector2.ZERO).grow(60.)).any(func(o):return o.kind==q[0] and o.alive)
			"stadium","zoo","fair":
				var city=L.nearest_node(me)
				var big=L.Cityplan.grand_at(city,me)
				ok=ok and not big.is_empty() and big[0]==L.Cityplan.WORD[q[0]]
			_:ok=ok and L.biome(me)==q[0]
		t.test(ok,"%s: %s, %d m, found in %d ms"%[q[0],L.region(me),roundi(from.distance_to(me)),took])
		# What was left behind goes with the next picture; without one it piles up to gigabytes.
		await tree.process_frame
	c.go_to(Creative.field())
	g.on_action("map")
	s.atlas.pin=s.here()+Vector2(300,40)
	t.test(h.chart.can_jump(),"a pin on the map can be gone to")
	h.chart.touch(9,h.chart.jump_box().get_center(),true,false)
	h.chart.touch(9,h.chart.jump_box().get_center(),false,false)
	t.test(h.mode=="foot" and s.here().distance_to(s.atlas.pin)<60.,"and he is there")
	# Out of a house, too.
	c.go_to(c.find_place("village"))
	var it=s.house.nearest(s.here(),60.)
	t.test(it!=null,"a house is near")
	if it!=null:
		s.house.resume(it.build.p,0)
		g.walker.hero.p=it.build.p
		c.go_to(Creative.field())
		steps(10)
		t.test(not s.house.inside and s.house.height==0. and g.walker.lift==0.,"from inside a house straight to the field")

func body():
	open("body")
	var b=s.body
	choose("set",["food",1500.])
	t.test(b.food==1500. and h.mode=="wand","he can be made hungry")
	choose("place","leg_l")
	choose("hurt","sprain")
	t.test(b.wounds.size()==1 and b.wounds[0].at=="leg_l" and b.whole,"and hurt where one wants it")
	press(h.palette.close_box().get_center())
	steps(240)
	t.test(b.food==1500. and b.health==1.,"it stays as it was set")
	c.heal()
	t.test(b.wounds.is_empty() and b.food==0. and b.core>36.,"and all well again")
	for q in Creative.MOVES:
		c.move(q[0])
		steps(20)
		if g.walker.motion.gesture!=q[0]:t.test(false,"moves: %s"%q[0])
	t.test(true,"%d movements play"%Creative.MOVES.size())
	c.stand("sit")
	steps(20)
	for i in 60:g.walker.draw(1./60.,g)
	t.test(g.walker.motion.stance=="sit" and g.walker.motion.weight.sit>.8,"he sits down")
	c.stand("")
	steps(60)

func rules():
	open("rules")
	t.test(choose("rule",["god",false]) and not c.god() and not s.body.whole,"he can be made mortal")
	press(h.palette.close_box().get_center())
	s.body.hurt("chest","cut")
	t.test(s.body.wounds.size()==1 and s.body.health<1.,"then he can be hurt")
	c.rules.needs=false
	c.apply()
	var water=s.body.water
	s.live(2.)
	t.test(s.body.water>water,"and gets thirsty")
	c.heal()
	s.body.health=0.
	s.die("Deneme")
	t.test(s.over=="Deneme","and dies")
	g.on_action("home")
	g.on_action("creative")
	t.test(s.over=="" and c.on and not c.rules.god,"he comes round in the same world, with the rules he set")
	c.rules.god=true
	c.rules.needs=true
	c.apply()
	s.die("Deneme")
	t.test(s.over=="","nothing kills the immortal")
	s.blaze.burning[s.blaze.cell_of(s.here())]={"t":8.,"all":40.,"fuel":1.}
	s.doing={"do":"wait","left":9.}
	for i in 6:s.blaze.harm(.5)
	t.test(not s.doing.is_empty() and s.body.wounds.is_empty(),"nor does a fire he stands in stop his work")
	s.doing={}
	s.blaze.clear()
	s.creative.light()
	var slow=run_for(1.)
	var fast=run_for(4.)
	t.test(fast>slow*2.5,"he runs as fast as he likes: %.1f and %.1f m"%[slow,fast])
	open("rules")
	choose("level",["dead",3])
	t.test(s.person.k("dead")>1.,"the land can have its own dead")
	choose("level",["dead",0])
	t.test(s.person.k("dead")==0.,"or none")
	press(h.palette.close_box().get_center())

func run_for(k:float)->float:
	c.go_to(Creative.field())
	c.rules.pace=k
	var from=s.here()
	steps(240,Vector2(0,-1),true)
	c.rules.pace=1.
	# Whatever stopped him is named, should he not get far.
	var w=g.walker
	for o in w.blocks+w.extra:
		if s.here().distance_to(Vector2(o.x,o.y))<o.z+.6:
			var own={"wrecks":s.cars.discs(s.here()),"builds":s.builds.discs(s.here()),"folk":s.folk.discs(s.here()),"events":s.events.discs(s.here()),"story":s.story.discs(s.here())}
			print("in his way: %s of %s"%[o,own.keys().filter(func(q):return own[q].any(func(v):return Vector2(v.x,v.y).distance_to(Vector2(o.x,o.y))<.01))])
	return s.here().distance_to(from)

# Work without material, without tools, without having learned it.
func loose():
	c.go_to(Creative.field())
	s.bag.clear()
	c.skill(0)
	s.stop()
	var rows=s.crafts().filter(func(r):return r.get("do","") in ["craft","plan"])
	t.test(rows.size()>60 and rows.all(func(r):return r.ok and r.needs.all(func(n):return n[1])),"all %d things to make are open to him"%rows.size())
	c.rules.quick=true
	var made=0
	var missed=[]
	for id in s.works.RECIPES:
		s.bag.clear()
		s.piles.clear()
		s.start("craft",id,"")
		steps(60)
		var gives=s.works.Recipes.gives(id)
		if s.has(gives):made+=1
		else:missed.append(id)
	t.test(missed.is_empty(),"%d recipes from nothing %s"%[made,missed])
	c.rules.quick=false
	s.bag.clear()
	c.hold(c.thing("pistol"))
	s.bag=s.bag.filter(func(i):return i.id!="rounds")
	s.find("pistol").load=0
	s.fight.fill("pistol")
	steps(500)
	t.test(s.find("pistol").load==8,"there is always something to shoot")
	c.rules.free=false
	s.bag.clear()
	rows=s.crafts().filter(func(r):return r.get("do","")=="craft")
	t.test(rows.any(func(r):return not r.ok) and s.works.power("axe")==0.,"or it takes what it takes")
	c.rules.free=true

func keeping():
	c.go_to(Creative.field())
	c.rules.view=.65
	c.rules.sky=4
	c.apply()
	s.bag=[c.thing("scope")]
	g.on_action("home")
	t.test(not c.on and g.climate.forced==g.stage.sky() and not s.body.whole,"nothing of it stays outside")
	g.on_action("life")
	t.test(Items.count(s.bag,"stick")==3 and not s.has("scope") and s.cars.list.is_empty() and s.builds.pieces.is_empty() and s.person.k("dead")==1. and s.skills.level("wood")==0,"the survivor has what he had, and nothing more")
	t.test(not s.fits(Items.make("scrap",400)) and s.works.power("axe")==0. and s.outlook()==1.,"with the rules of survival")
	g.on_action("home")
	g.on_action("creative")
	t.test(s.has("scope") and c.rules.view==.65 and g.climate.severe==1.,"the creative world was kept as well")
	open("rules")
	choose("anew",null)
	t.test(h.palette.sure and c.on and s.has("scope"),"starting it over asks first")
	choose("anew",null)
	t.test(h.mode=="foot" and not s.has("scope") and c.rules.view==1. and s.has("axe"),"then all is new")
	g.on_action("home")
	g.on_action("free")
	t.test(h.mode=="drive" and not s.on and h.at(h.wand_rect().get_center())!="wand","the free drive is as before")
	g.on_action("home")
	t.test(h.waiting!="","and the survivor waits")
