extends RefCounted
# The night a story begins (PART=arrival): the empty house, the stove, the two voices, what is
# kept of them, and that nothing of it binds him.
const L=preload("res://world/land.gd")
const Cabin=preload("res://world/cabin.gd")
const Plans=preload("res://world/plans.gd")
const Arrival=preload("res://life/arrival.gd")
const Items=preload("res://life/items.gd")
const Genesis=preload("res://world/genesis.gd")
const FILE:="user://check_arrival.save"
var t
var g
var h
var s

func _init(to):t=to

func run(tree:SceneTree):
	huts()
	if FileAccess.file_exists(FILE):DirAccess.remove_absolute(FILE)
	tree.root.size=Vector2i(896,414)
	g=load("res://coast.tscn").instantiate()
	tree.root.add_child(g)
	g.set_physics_process(false)
	g.set_process(false)
	await tree.process_frame
	h=g.hud
	s=g.life
	s.file=FILE
	g.opening.end()
	begins()
	place()
	voices()
	heard()
	hearth()
	saved()
	storm()
	leaves()
	others()
	g.queue_free()
	Cabin.raised=[]
	await tree.process_frame

func touch(p:Vector2):
	t.touch(h,9,p,true)
	t.touch(h,9,p,false)

# Seconds of the scene, as they pass in play.
func wait(seconds:float):
	for k in roundi(seconds*10.):s.arrival.step(.1)

func upto(clock:float):
	for k in 2000:
		if s.arrival.state.is_empty() or s.arrival.state.clock>=minf(clock,Arrival.END) or s.arrival.away:return
		s.arrival.step(.05)

func huts():
	var good=true
	for seed in Cabin.HUTS:
		var o={"p":Vector2.ZERO,"yaw":0.,"seed":seed}
		var stove=Cabin.piece_of(o,"woodstove")
		var set_=Cabin.piece_of(o,"radio")
		good=good and not stove.is_empty() and not set_.is_empty() and stove.r.get_center().distance_to(set_.r.get_center())<4.
		var seat=Cabin.seat_at(o)[0]
		for q in Plans.plan(Cabin.spec_of(o),0).things:
			if q.get("solid",true) and not q.k in ["rug","mat"] and q.r.has_point(seat):good=false
	t.test(good,"each of the houses has its stove and its wireless in one room, and room to sit before them")

func begins():
	g.on_action("maker_new")
	var m=h.maker
	m.tab="rule"
	t.test(m.tale and not m.start_box(0).intersects(m.start_box(1)) and not m.start_box(1).intersects(m.dice_box()) and not m.start_box(1).intersects(m.go_box()) and m.start_box(0).size.y>=32.,"a new game begins with the broadcast, unless he chooses the woods")
	touch(m.start_box(1).get_center())
	var woods=not m.tale
	touch(m.start_box(0).get_center())
	t.test(woods and m.tale,"and that is one touch")
	touch(m.go_box().get_center())
	var a=s.arrival
	t.test(h.mode=="foot" and s.house.inside and a.running() and g.climate.clock()=="22:33","night in an empty house: %s %s %s"%[h.mode,s.house.inside,g.climate.clock()])
	t.test(g.walker.motion.stance=="sit" and s.fires.list.size()==1 and s.fires.list[0].get("stove") is Vector4i and s.fires.list[0].wood<.5,"he sits before a stove that is about to go out")
	g.climate.refresh()
	t.test(g.climate.forced.size()==9 and g.climate.severe>.4 and g.climate.forced[1]==1.,"a storm outside: %.2f %s"%[g.climate.severe,g.climate.forced])
	t.test(Items.count(s.bag,"stick")>=4 and s.body.tired>=.6 and s.over=="" and s.undead.list.all(func(z):return z.p.distance_to(s.here())>15.),"a little wood, a long day behind him, nobody near")
	t.test(a.quiet() and s.lesson.waits and not s.lesson.shown() and h.waiting=="" ,"no buttons, no lesson, no task")

func place():
	var o=s.arrival.houses[0]
	t.test(s.arrival.houses.size()==1 and Cabin.raised==s.arrival.houses and o.p.distance_to(o.camp)<40.,"one house, by a clearing in the woods: %s"%[o])
	t.test(L.y(o.p)>.4 and absf(L.road_at(o.p)[0])>30.,"on dry land, off the road")
	var clear=true
	for c in g.scene.chunks.values():
		for q in c.trunks if "trunks" in c else []:
			var p=Vector2(q[0].x,q[0].y) if q is Array else Vector2(q.x,q.y)
			clear=clear and p.distance_to(o.p)>5.
	t.test(clear and Cabin.covers(o.p) and not Cabin.covers(o.p+Vector2(20,0)),"no tree grows through it")
	# From the seat to the door and out, on his feet.
	var door=s.house.gaps.filter(func(q):return q.get("out",true))
	t.test(not s.house.hits(s.here(),.2) and door.size()>=2,"he is not stuck in anything, and there are ways out: %d"%door.size())

func voices():
	var a=s.arrival
	touch(Vector2(500,200))
	t.test(a.quiet(),"a touch in the dark does nothing yet")
	upto(8.)
	t.test(a.quiet() and a.line()=="" and a.saying=="","the storm alone for a while")
	upto(Arrival.FIRST+1.)
	var said=[]
	var broke=0.
	while a.state.clock<Arrival.END-.1:
		var w=a.line()
		if w!="" and (said.is_empty() or said[-1]!=w):said.append(w)
		if w=="" and said.size()==6 and broke==0.:broke=a.state.clock
		if w=="" and said.size()==6 and a.state.clock>broke+2. and a.state.clock<broke+2.06:t.test(not s.saga.heard("second"),"seconds of silence after the first voice breaks off")
		a.step(.05)
	t.test(said==["…Bizi duyabilen herhangi biri varsa…","Burada hâlâ insanlar var.","Tahliye tamamlanmadı.","Bize söylenenler doğru değildi.","Kuzeye doğru ilerleyin…","Sakın…","Bu yayını takip etmeyin."],"both voices say what the story has them say: %s"%[said])
	t.test(g.score.playing=="signal" if "playing" in g.score else true,"music rises once they are gone")
	t.test(a.quiet(),"nothing comes back by itself while the set is on")
	upto(Arrival.END+.1)
	t.test(not a.quiet() and a.state.told and not a.running(),"then he has everything in his hands")
	t.test(s.lesson.at==0 and s.lesson.housed and not s.lesson.waits,"and the first steps are shown, those of a house")
	t.test(s.lesson.steps().size()==1+plain_steps() and s.lesson.steps().all(func(q):return q.size()==3),"with the stove before the woods")

func plain_steps()->int:
	s.lesson.housed=false
	var n=s.lesson.steps().size()
	s.lesson.housed=true
	return n

func heard():
	var all=s.saga.entries()
	t.test(all.size()==2 and all[0].text.size()==6 and all[1].text.size()==1 and "4,625 MHz" in all[0].sub and "22:3" in all[0].sub,"both are kept, with the hour and the frequency: %s"%[all.map(func(e):return e.sub)])
	s.saga.keep("first")
	t.test(s.saga.kept.size()==2 and s.saga.fresh==2,"none twice, and two not read yet")
	g.on_action("pause")
	t.test(h.options().any(func(o):return o[0]=="records"),"KAYITLAR on the pause page")
	touch(t.line_of(h,"records"))
	t.test(h.mode=="records" and g.paused and s.saga.fresh==0 and h.records.chosen==0,"opens, at the first unread")
	var r=h.records
	touch(r.row(1).get_center())
	t.test(r.chosen==1 and r.wrapped[0]=="Bu yayını takip etmeyin.","a touch chooses another")
	# Many of them can be pushed along, and long ones read to the end.
	for k in 14:s.saga.kept.append({"id":"first","time":s.time+k})
	r.open()
	t.touch(h,3,Vector2(150,300),true)
	var e=InputEventScreenDrag.new()
	e.index=3
	e.position=Vector2(150,120)
	h._input(e)
	t.touch(h,3,Vector2(150,120),false)
	t.test(r.pushed>100. and r.pushed<=r.most() and r.back_box().position.y>r.floor_(),"a long list can be pushed")
	s.saga.kept=s.saga.kept.slice(0,2)
	touch(r.back_box().get_center())
	t.test(h.mode=="pause","and back")
	g.on_action("play")
	t.test(h.mode=="foot" and not g.paused,"on he goes")

func hearth():
	var f=s.fires.list[0]
	var k=s.house.things().find_custom(func(q):return q.k=="woodstove")
	var was=f.wood
	s.offers=s.find_offers()
	t.test(s.house.burning(k)==0 and s.offers.any(func(o):return o.do=="feed"),"the stove takes wood: %s"%[s.offers.map(func(o):return o.do)])
	var o=s.offers.filter(func(q):return q.do=="feed")
	if not o.is_empty():
		s.start(o[0].do,o[0].arg,o[0].text)
		load("res://tests/life.gd").new(t).wait_done(g)
	t.test(s.fires.list[0].wood>was,"a branch goes in: %.2f %.2f"%[was,s.fires.list[0].wood])
	f=s.fires.list[0]
	f.wood=6.
	f.heat=.8
	s.builds.cosy.clear()
	for i in 40:s.builds.warm_houses(.05)
	t.test(s.builds.cosy.get(f.room,0.)>3.,"and warms the house: %s"%[s.builds.cosy])
	s.fires.list.clear()
	t.test(s.house.burning(k)<0 and not s.house.hearth_near(s.here()).is_empty(),"cold, it can be lit again")

func saved():
	var all=bytes_to_var(var_to_bytes(s.pack()))
	s.unpack(bytes_to_var(var_to_bytes(all)))
	t.test(s.saga.kept.size()==2 and s.arrival.houses.size()==1 and s.arrival.state.told and not s.arrival.running(),"kept and read again: what he heard, the house, and that it is over")
	var half=bytes_to_var(var_to_bytes(all))
	half.arrival.state.told=false
	half.arrival.state.clock=20.
	half.arrival.state.teach=true
	half.saga={}
	s.unpack(half)
	t.test(s.arrival.running() and s.arrival.state.clock<Arrival.FIRST and not s.arrival.quiet() and s.lesson.waits and s.saga.kept.is_empty(),"left in the middle, the set begins again from the first word, with all the buttons there")
	# A life from before there was a story.
	var old=bytes_to_var(var_to_bytes(all))
	old.erase("saga")
	old.erase("arrival")
	s.unpack(old)
	t.test(s.saga.kept.is_empty() and s.arrival.state.is_empty() and s.arrival.houses.is_empty() and Cabin.raised.is_empty(),"an older save opens, without a house it never had")
	s.unpack(all)
	g.scene.update(s.here(),90.)
	g.scene.finish()

func storm():
	var a=s.arrival
	var was=s.time
	t.test(a.calm(s.here()) and not a.calm(s.here()+Vector2(200,0)),"the dead keep away from the house that night")
	s.time=a.state.until+Arrival.FADES*.5/24.
	a.step(.1)
	var half=g.climate.forced.duplicate()
	# Half the storm and half what the calendar has for that hour, clouded over or not.
	var real=g.climate.sky_at(s.time)
	var between=half.size()==9 and absf(half[0]-(.82+real[0])*.5)<.02 and absf(half[1]-(1.+real[1])*.5)<.02
	s.time=a.state.until+Arrival.FADES*1.1/24.
	var calm=a.calm(s.here())
	a.step(.1)
	t.test(between and g.climate.forced.is_empty() and a.state.is_empty() and not calm,"the storm goes over into the weather of the calendar, and all is as ever")
	s.time=was

func leaves():
	# Another life in the same world: out of the door before the set says a word.
	g.on_action("pause")
	g.on_action("home")
	h.maker.tale=true
	h.maker.teach=true
	g.on_action("life_made")
	var a=s.arrival
	t.test(a.running() and s.saga.kept.is_empty() and a.houses.size()>=1 and a.houses.size()<=2,"who comes after him has heard nothing: %d houses"%a.houses.size())
	upto(9.)
	touch(Vector2(500,200))
	t.test(a.touched and not a.quiet(),"a touch, and the buttons are there")
	var seat=g.walker.hero.p
	g.walker.hero.p=seat+Vector2(60,0)
	wait(20.)
	t.test(a.away and not a.running() and s.saga.kept.is_empty() and a.saying=="","the set does not speak to empty walls")
	t.test(s.lesson.at==0 and not s.lesson.housed,"the first steps are shown in the woods instead")
	s.time=a.state.until+2./24.
	wait(1.)
	t.test(not a.state.is_empty() and g.climate.forced.is_empty(),"it waits, even when the storm is long gone")
	g.walker.hero.p=seat
	wait(1.)
	t.test(a.running() and not a.away,"until he comes back")
	upto(Arrival.END+.2)
	wait(.3)
	t.test(s.saga.kept.size()==2 and a.state.is_empty(),"then it says what it has to say")

func others():
	g.on_action("pause")
	g.on_action("home")
	t.test(g.climate.forced.size()!=9 or g.stage.on,"the menu is not left in his storm")
	h.maker.tale=false
	g.on_action("life_made")
	t.test(s.arrival.state.is_empty() and not s.house.inside and s.saga.kept.is_empty() and not s.lesson.housed,"in the woods, as before, for who wants that")
	var near=0
	var been={}
	for k in 400:
		var p=s.arrival.clearing()
		been[p]=true
		if Cabin.raised.any(func(o):return o.p.distance_to(p)<20.):near+=1
	t.test(near==0 and not Cabin.raised.is_empty() and been.size()>=mini(3,L.camps.size()-Cabin.raised.size()),"and never in the house of one before him (%d clearings, %d houses)"%[been.size(),Cabin.raised.size()])
	g.on_action("pause")
	g.on_action("home")
	h.maker.tale=true
	g.on_action("free")
	t.test(s.arrival.state.is_empty() and g.climate.forced.size()!=9,"no trace of it on a free drive")
	g.on_action("home")
	if FileAccess.file_exists(FILE):DirAccess.remove_absolute(FILE)
