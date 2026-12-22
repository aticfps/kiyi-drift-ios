extends "res://tests/wild.gd"
# Checks of what comes after survival, run by tests/check.gd (PART=farm): what the hands
# learn, fields and kitchens, animals kept, the generator, the radio and its story.
const Farm=preload("res://life/farm.gd")
const Skills=preload("res://life/skills.gd")
const Builds=preload("res://life/builds.gd")
const Climate=preload("res://world/climate.gd")

func run(tree:SceneTree):
	var t0=Time.get_ticks_msec()
	learning()
	crop_tables()
	print("Farm tables ",Time.get_ticks_msec()-t0," ms")
	await played(tree)

func learning():
	var k=Skills.new()
	k.life={"said":[]}
	t.test(Skills.step_of(0.)==0 and Skills.step_of(2.)==1 and Skills.step_of(1e4)==10,"skills climb in ten steps")
	k.hours.wood=33.
	t.test(k.level("wood")==6 and absf(k.ease("wood")-1./1.6)<.001 and k.ease("fish")==1.,"the sixth step takes %d%% of the time"%roundi(k.ease("wood")*100.))
	var named=Skills.JOB.values()+Skills.DEED.values().map(func(d):return d[0])
	t.test(named.all(func(id):return Skills.WHAT.has(id)),"every kind of work teaches a known skill")

func crop_tables():
	var bad=[]
	for id in Farm.CROP:
		var c=Farm.CROP[id]
		if not Items.DEF.has(c.seed[0]) or not Items.DEF.has(c.gives[0]) or not Farm.SOW.has(id):bad.append(id)
	for id in Larder.POT:
		if not Items.DEF.has(id) and id!="egg":bad.append(id)
	for table in [Loot.SHED,Loot.PAPER,Loot.KITCHEN]:
		for id in table:
			if not Items.DEF.has(id):bad.append(id)
	t.test(bad.is_empty(),"crops, pots and finds are known things: %s"%[bad])
	# A year's food for one is some eighty thousand kilocalories.
	var kcal={}
	for id in Farm.CROP:
		var c=Farm.CROP[id]
		var each=Items.DEF[c.gives[0]].get("kcal",0.)
		if id=="potato":each=Items.DEF.baked_potato.kcal
		if id=="wheat":each=Items.DEF.flatbread.kcal*2.
		if id=="drybean":each=Larder.POT.drybean
		kcal[id]=c.gives[1]*each*.85
	print("One bed gives, kcal: ",kcal)
	t.test(kcal.values().min()>1400. and kcal.values().max()<8000.,"no bed feeds him for more than a few days")
	# From sowing to harvest with the weather of the year, watered and weeded.
	var when={}
	for id in Farm.CROP:
		when[id]=season(id,Farm.SOW[id][0]+.5)
	print("Ripe after days, health: ",when)
	t.test(when.keys().all(func(id):return when[id][0]<(16. if id!="wheat" else 30.) and when[id][1]>.6),"sown in season everything ripens")
	var late=season("tomato",10.)
	t.test(late[0]>90.,"tomatoes sown in autumn never do")
	var winter=season("wheat",9.)
	t.test(winter[0]>12. and winter[0]<30. and winter[1]>.6,"autumn wheat stands the winter, ripe after %.0f days"%winter[0])

# [days until ripe or 99, health], by the mean air of the season and its swing over the day.
func season(crop:String,from:float)->Array:
	var q=Farm.fresh()
	q.water=.6
	var c=Farm.CROP[crop]
	var day=0.
	while day<30.:
		var air=Climate.mean_air(from+day)+4.*sin(TAU*day-PI*.5)
		q.grow+=1./24./c.days*Farm.vigour(crop,q,air)*1.12
		if air<c.frost:q.health-=.05*clampf((c.frost-air)/3.,.1,1.6)
		else:q.health=minf(1.,q.health+.06/24.)
		if q.health<=0.:return [99.,0.]
		if q.grow>=1.:return [snappedf(day,.1),snappedf(q.health,.01)]
		day+=1./24.
	return [99.,q.health]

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
	s.dice.seed=4
	g.on_action("life")
	field=bare_field()
	practice()
	field_work()
	growing()
	yards()
	kitchen()
	storing()
	kept()
	print("Played farming ",Time.get_ticks_msec()-t0," ms")
	g.hud=null
	g.queue_free()
	await tree.process_frame

func on_grid(day:float):
	stand(field,day)
	s.builds.clear()
	s.skills.clear()
	s.bag=[]
	s.piles=[]
	s.began=s.time-20.
	g.walker.hero.p=Vector2(Builds.cell_of(field))*2.+Vector2(1.,1.)
	g.walker.hero.aim=Vector2(0,1)
	g.walker.heading=PI
	s.at=g.walker.hero.p
	by.play(g,.2)

func practice():
	on_grid(3.4)
	s.works.power("axe")
	s.bag=[Items.make("grass",9)]
	var slow=s.works.hours_of("craft","cord")
	by.make(g,h,"Ot ipi")
	t.test(s.skills.hours.get("craft",0.)>slow*.8 and s.skills.hours.get("craft",0.)<slow*1.3,"an hour of work is an hour of practice")
	s.skills.hours.craft=100.
	s.start("craft","cord")
	var quick=s.doing.secs
	s.stop()
	s.skills.clear()
	s.start("craft","cord")
	t.test(quick<s.doing.secs*.93,"a master is quicker: %.1f against %.1f s"%[quick,s.doing.secs])
	s.stop()
	# A book, an hour at a time.
	s.bag=[{"id":"book","n":1,"about":"farm","name":Skills.title("farm")}]
	by.press(h,9,h.life_screen.bag_button().get_center())
	t.test(by.tap_line(h,"Çiftçilik kitabı","OKU"),"a book is read from the bag")
	h.life_screen.close()
	var before=s.time
	by.wait_done(g)
	t.test(absf((s.time-before)*24.-1.)<.25 and s.skills.read.farm==1.,"an hour of reading takes an hour")
	for i in 3:s.skills.leaf("farm",1.)
	t.test(s.skills.finished("farm") and s.skills.level("farm")==2,"the whole book makes no farmer, but a beginning")
	s.start("read",s.bag[0])
	t.test(s.doing.is_empty(),"and is not read twice")
	h.life_screen.show("body")
	t.test(h.life_screen.lines().filter(func(l):return l.has("skill")).size()==10,"all skills are on the body panel")
	h.life_screen.close()

func bed_key()->Vector3i:
	var all=s.farm.beds()
	return all[0] if not all.is_empty() else Vector3i.ZERO

func field_work():
	on_grid(1.45)
	t.test(not s.crafts().filter(func(c):return c.has("text") and c.text=="Tarla yatağı")[0].ok,"no bed without a spade")
	s.bag=[Items.make("shovel"),Items.make("potato",6,{"born":s.time-60.}),Items.make("bucket",1,{"water":10.}),Items.make("manure")]
	by.press(h,9,h.life_screen.make_button().get_center())
	by.tap_line(h,"Tarla yatağı")
	t.test(s.builds.placing=="bed" and s.builds.fine,"a bed is placed like a wall")
	by.press(h,9,h.life_screen.main_button())
	s.start("placed")
	var ok=by.take_offer(g,h,"build")
	var beds=s.farm.beds()
	t.test(ok and beds.size()==1 and s.skills.hours.get("build",0.)>.3,"dug over with the shovel")
	if beds.is_empty():return
	var k=beds[0]
	var q=s.builds.pieces[k]
	g.walker.hero.p=Builds.middle(k)+Vector2(0,-1.2)
	by.play(g,.2)
	t.test(not s.builds.discs(s.here()).any(func(d):return Vector2(d.x,d.y).distance_to(Builds.middle(k))<1.),"one can walk over it")
	s.builds.draw(s.here())
	t.test(g.scene.mat.get_shader_parameter("cleared_at").z>0.,"no wild grass in it")
	t.test(by.take_offer(g,h,"sow") and q.crop=="potato" and Items.count(s.bag,"potato")==2,"four old potatoes make a bed of new ones")
	q.water=.2
	t.test(by.take_offer(g,h,"water") and q.water>.95 and s.farm.bucket().water<3.,"watered from the bucket")
	q.weed=.8
	t.test(by.take_offer(g,h,"weed") and q.weed==0.,"weeds pulled")
	q.soil=.3
	t.test(by.take_offer(g,h,"manure") and q.soil>.65 and not s.has("manure"),"dung feeds the soil")
	q.grow=1.
	q.soil=1.
	var due=s.farm.harvest_of(q)
	t.test(by.take_offer(g,h,"reap") and q.crop=="" and q.soil<.75,"harvested")
	var got=Items.count(s.bag,"potato")-2
	for pile in s.piles:got+=Items.count(pile.things,"potato")
	t.test(got==due and due>30 and Items.stowed(s.bag)<=s.room()+.01,"%d potatoes, what does not fit lies beside it"%due)
	t.test(s.skills.hours.get("farm",0.)>.8,"and something learned")
	# Straight from the wild: fields nobody harvested.
	var found=0
	for i in 60:
		var key=Vector2i(i%8*3-30,i/8*3-30)
		if L.dist(Vector2(key)*64.+Vector2(32,32))<20.:continue
		var c=load("res://world/chunk.gd").new().build(key)
		found=c.finds.filter(func(f):return f[0]>=9).size()
		if found>2:break
	t.test(found>2,"an old field still bears: %d places to pick"%found)

# So many hours for all beds, in this weather.
func hours(n:float,rain:=0.):
	for i in int(n/.5):
		g.climate.advance(.5*s.HOUR)
		s.time=g.climate.time
		g.weather.rain=rain
		s.farm.hours(.5)

func growing():
	on_grid(1.45)
	var c=Builds.cell_of(field)
	var make_bed=func(at:Vector2i,more:Dictionary):
		var k=Vector3i(at.x,at.y,3)
		var q={"kind":"bed","at":k,"n":1,"hp":1.,"daub":0,"level":0.,"open":false,"turn":0,"day":0.}
		q.merge(Farm.fresh())
		q.merge(more,true)
		s.builds.pieces[k]=q
		return q
	var good=make_bed.call(c+Vector2i(0,6),{"crop":"potato","water":1.})
	var dry=make_bed.call(c+Vector2i(2,6),{"crop":"potato","water":0.})
	var choked=make_bed.call(c+Vector2i(4,6),{"crop":"potato","water":1.,"weed":1.})
	var poor=make_bed.call(c+Vector2i(6,6),{"crop":"potato","water":1.,"soil":.1})
	for i in 4:
		hours(12.)
		for q in [good,choked,poor]:q.water=1.
	t.test(good.grow>.18 and good.grow<.34,"two summer days: %d%% grown"%roundi(good.grow*100.))
	t.test(dry.grow<.02 and dry.health<.6,"without water it withers")
	t.test(choked.grow<good.grow*.55 and poor.grow<good.grow*.7,"weeds and poor soil hold it back")
	t.test(good.weed>.1,"weeds come by themselves")
	dry.water=0.
	hours(6.,1.)
	t.test(dry.water>.5,"rain waters it")
	var was=good.health
	g.climate.jump(20.)
	s.time=20.
	hours(24.)
	t.test(good.health<was-.5,"frost kills it")
	good.health=0.
	s.bag=[]
	g.walker.hero.p=Builds.middle(good.at)+Vector2(0,-1.2)
	t.test(by.find_offer(s,"reap")<0 and by.find_offer(s,"clear")>=0,"what died is only cleared away")
	# Eaten at night without a fence.
	on_grid(1.95)
	var open=0
	var shut=0
	for i in 60:
		var q=make_bed.call(c+Vector2i(40,0),{"crop":"cabbage","grow":.5,"water":1.})
		for n in 16:s.farm.nibbled(q.at,q,Vector2(1e5,1e5),.5)
		open+=1 if q.health<.99 else 0
	for x in [40,41]:s.builds.pieces[Vector3i(c.x+x,c.y,1)]={"kind":"fence","at":Vector3i(c.x+x,c.y,1),"n":3,"hp":1.,"daub":0,"level":0.,"open":false}
	for y in [0,1]:s.builds.pieces[Vector3i(c.x+40,c.y+y,0)]={"kind":"fence","at":Vector3i(c.x+40,c.y+y,0),"n":3,"hp":1.,"daub":0,"level":0.,"open":false}
	s.builds.version+=1
	for i in 60:
		var q=s.builds.pieces[Vector3i(c.x+40,c.y,3)]
		q.health=1.
		for n in 16:s.farm.nibbled(q.at,q,Builds.middle(q.at),.5)
		shut+=1 if q.health<.99 else 0
	t.test(open>=2 and shut<open and shut<=2,"a fence keeps the rabbits out: %d of 60 nights against %d"%[shut,open])

func yards():
	on_grid(1.45)
	var c=Builds.cell_of(field)
	for x in 4:
		for y in [0,4]:s.builds.pieces[Vector3i(c.x+x,c.y+y,0)]={"kind":"fence","at":Vector3i(c.x+x,c.y+y,0),"n":3,"hp":1.,"daub":0,"level":0.,"open":false}
	for y in 4:
		for x in [0,4]:s.builds.pieces[Vector3i(c.x+x,c.y+y,1)]={"kind":"door" if x+y==0 else "fence","at":Vector3i(c.x+x,c.y+y,1),"n":3,"hp":1.,"daub":0,"level":0.,"open":false}
	s.builds.version+=1
	var mid=(Vector2(c)+Vector2(2,2))*2.
	t.test(s.builds.yard_at(mid).cells.size()==16 and s.builds.yard_at(mid).shut,"a fence with a gate closes a yard")
	t.test(s.builds.yard_at(mid+Vector2(30,0)).is_empty() and s.builds.room_at(mid).is_empty(),"outside is open land, and a yard is no room")
	s.builds.pieces[Vector3i(c.x,c.y,1)].open=true
	s.builds.version+=1
	t.test(not s.builds.yard_at(mid).shut,"an open gate opens it")

func kitchen():
	on_grid(1.45)
	s.fires.start(s.here()+Vector2(0,1.),4.)
	s.fires.list[0].heat=1.
	s.fires.list[0].lit=true
	s.bag=[Items.make("wheat",2),Items.make("stone",2),Items.make("pot"),{"id":"clean_water","n":1,"full":1.},{"id":"clean_water","n":1,"full":1.}]
	t.test(by.make(g,h,"Un öğüt") and s.has("flour"),"wheat ground to flour")
	by.make(g,h,"Un öğüt")
	t.test(by.make(g,h,"Bazlama") and Items.count(s.bag,"flatbread")==4 and not s.has("flour"),"four breads out of it")
	s.bag=s.bag.filter(func(i):return i.id=="pot")+[{"id":"clean_water","n":1,"full":1.},Items.make("potato",8,{"born":s.time}),Items.make("carrot",6,{"born":s.time}),Items.make("cabbage",1,{"born":s.time}),Items.make("drybean",1)]
	var before=0.
	for i in s.bag:before+=Larder.POT.get(i.id,0.)*i.n
	t.test(by.make(g,h,"Türlü") and s.has("stew"),"a pot of vegetables")
	var stew=s.find("stew")
	var after=stew.n*stew.size*Items.DEF.stew.kcal
	for i in s.bag:after+=Larder.POT.get(i.id,0.)*i.n*i.get("size",1.)
	t.test(stew.n>=3 and after>before*1.01 and after<before*1.35,"%d helpings of %d kcal, nothing lost"%[stew.n,roundi(stew.size*400.)])
	t.test(s.has("bottle") and not s.has("clean_water"),"the water went into it")
	s.body.food=1500.
	var n=Items.count(s.bag,"stew")
	s.start("eat",stew)
	by.wait_done(g)
	t.test(s.body.food<1350. and Items.count(s.bag,"stew")==n-1 and s.body.cures.hot>0.,"and it warms")
	s.bag=[Items.make("potato",10,{"born":s.time})]
	s.larder.roast()
	t.test(Items.count(s.bag,"baked_potato")==6 and Items.count(s.bag,"potato")==4,"six potatoes in the embers at a time, the seed is kept")
	s.skills.hours.cook=100.
	s.bag=[Items.make("potato",2,{"born":s.time})]
	s.larder.roast()
	t.test(s.find("baked_potato").born>s.time+1.,"what a good cook makes keeps longer")

func storing():
	on_grid(1.45)
	var c=Builds.cell_of(s.here())
	var k=Vector3i(c.x,c.y+1,3)
	s.builds.pieces[k]={"kind":"chest","at":k,"n":2,"hp":1.,"daub":0,"level":0.,"open":false,"turn":0,"day":0.}
	s.builds.version+=1
	s.bag=[Items.make("stone",3),Items.make("knife")]
	g.walker.hero.p=Builds.middle(k)+Vector2(0,-1.1)
	by.play(g,.2)
	t.test(by.take_offer(g,h,"store") and h.life_screen.open=="list" and h.life_screen.holds>0.,"a chest opens")
	by.tap_line(h,"Taş")
	t.test(Items.count(s.farm.store(k),"stone")==3 and not s.has("stone") and h.life_screen.open=="list","a tap puts things in")
	by.tap_line(h,"Taş")
	t.test(Items.count(s.bag,"stone")==3 and s.farm.store(k).is_empty(),"another takes them out")
	h.life_screen.close()
	s.put_into(s.farm.store(k),s.find("stone"),1.5)
	t.test(Items.count(s.farm.store(k),"stone")==2,"no more than it holds")
	var bill=s.builds.stock("stone",s.here())
	t.test(bill==3,"builders take from it as well")
	s.builds.raze(k,.6)
	t.test(s.piles.any(func(q):return Items.count(q.things,"stone")==2),"taken down, its things lie there")
	# The trough.
	k=Vector3i(c.x+2,c.y+1,3)
	s.builds.pieces[k]={"kind":"trough","at":k,"n":2,"hp":1.,"daub":0,"level":0.,"open":false,"turn":0,"day":0.}
	s.builds.version+=1
	hours(5.,1.)
	t.test(s.builds.pieces[k].water>25.,"a trough catches the rain: %d litres"%int(s.builds.pieces[k].water))
	s.bag=[Items.make("bucket"),Items.make("bottle",2)]
	g.walker.hero.p=Builds.middle(k)+Vector2(0,-1.1)
	by.play(g,.2)
	t.test(by.take_offer(g,h,"fill") and s.farm.bucket().water>=9. and s.has("dirty_water"),"bucket and bottles filled from it")
	t.test(absf(Items.weight([s.farm.bucket()])-Items.DEF.bucket.kg-s.farm.bucket().water)<.01,"a full bucket is heavy")

# Everything of it in the save.
func kept():
	on_grid(1.45)
	var c=Builds.cell_of(field)
	var k=Vector3i(c.x,c.y+2,3)
	var q={"kind":"bed","at":k,"n":1,"hp":1.,"daub":0,"level":0.,"open":false,"turn":0,"day":0.}
	q.merge(Farm.fresh())
	q.merge({"crop":"wheat","grow":.4},true)
	s.builds.pieces[k]=q
	s.skills.hours={"farm":12.}
	s.skills.read={"farm":4.}
	var data=bytes_to_var(var_to_bytes(s.pack()))
	s.builds.clear()
	s.skills.clear()
	s.unpack(data)
	t.test(s.builds.pieces[k].crop=="wheat" and s.builds.pieces[k].grow==.4 and s.skills.level("farm")==3 and s.skills.finished("farm"),"fields and skills are in the save")
	data.erase("skills")
	s.unpack(data)
	t.test(s.skills.level("farm")==0,"an older save opens as well")
	s.skills.hours={"farm":12.}
	s.create()
	t.test(s.skills.level("farm")==0 and s.builds.pieces.has(k),"the next one inherits the field but not the skill")
