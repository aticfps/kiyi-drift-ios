extends "res://tests/wild.gd"
# Checks of what comes after survival, run by tests/check.gd (PART=farm): what the hands
# learn, fields and kitchens, animals kept, the generator, the radio and its story.
const Farm=preload("res://life/farm.gd")
const Skills=preload("res://life/skills.gd")
const Stock=preload("res://life/stock.gd")
const Climate=preload("res://world/climate.gd")
const Story=preload("res://life/story.gd")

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
		if not Items.DEF.has(id) and true:bad.append(id)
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
	workbench()
	field_work()
	growing()
	yards()
	kitchen()
	storing()
	kept()
	strays()
	livestock()
	dangers()
	electricity()
	exhaust()
	radio()
	feelings()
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

# The mood: what brings it down, what it does to him and what helps.
func feelings():
	on_grid(3.45)
	var m=s.mind
	var U=s.undead
	U.many=0.
	U.list=[]
	m.clear()
	s.body=Body.new(4)
	m.hurts=0
	# Fear comes in seconds and goes in half a minute.
	var z=U.rise(field+Vector2(5,0),0,44)
	z.heat=16.
	var before=s.body.grip()
	for i in 300:
		z.heat=16.
		z.p=s.here()+Vector2(3,0)
		m.feel(1./60.)
	var fear=m.panic
	t.test(fear>.35 and s.body.grip()<before and s.troubles().any(func(q):return q.id=="panic"),"one of them after him frightens him: %.2f"%fear)
	s.skills.hours.fight=100.
	s.fight.killed=80
	t.test(m.danger()*m.nerve()<fear*.6,"an old fighter keeps his head")
	s.skills.clear()
	s.fight.killed=0
	s.body.tired=.9
	U.list=[]
	s.sleep()
	t.test(not s.body.asleep,"nobody sleeps with his heart in his throat")
	for i in 1800:m.feel(1./60.)
	t.test(m.panic<.06 and s.body.nerve==1.,"and it passes in half a minute")
	# An afternoon of it leaves its mark, an evening by the fire takes it away.
	m.stress=.1
	for i in 40:
		m.panic=.8
		m.hours(.01)
	var tense=m.stress
	m.panic=0.
	m.stress=.9
	s.body.tired=.9
	t.test(tense>.3 and m.awake()!="" and m.slumber()<.75,"fear leaves stress behind, %.2f, and stress takes his sleep"%tense)
	s.bag=[Items.make("linden_tea",1,{"full":1.,"born":s.time})]
	s.sip(s.bag[0])
	t.test(s.body.cures.calm>1. and m.stress<.9 and m.awake()=="","linden tea lets him sleep")
	# Nightmares.
	var bad=0
	for k in 40:
		m.stress=.9
		m.dreamt=-9.
		s.body.tired=.4
		s.body.asleep=true
		for i in 60:
			if s.body.asleep:m.dream(.1)
		if not s.body.asleep:bad+=1
		m.panic=0.
	s.body.asleep=false
	s.get_up()
	t.test(bad>8 and bad<36,"bad dreams wake him in %d of 40 such nights"%bad)
	# Sitting about in one place bores him, and boredom makes him sad.
	m.clear()
	s.fires.clear()
	s.body.cures.calm=0.
	for i in 200:m.hours(.1)
	var dull=m.bored
	var at=s.here()
	for i in 12:m.visit(at+Vector2(70.*(i+1),0))
	t.test(dull>.3 and m.bored<dull-.3,"a day in one place bores him, %.2f, new places do not"%dull)
	m.bored=1.
	m.sad=.1
	for i in 100:
		m.bored=1.
		m.hours(.1)
	t.test(m.sad>.35,"and a dull life makes him sad: %.2f"%m.sad)
	# What to do about it.
	var used={}
	for id in m.PASTIME:
		m.bored=.8
		m.stress=.5
		m.sad=.5
		s.bag=[Items.make(id)]
		s.start("enjoy",s.bag[0],"")
		by.wait_done(g)
		used[id]=snappedf(.8-m.bored,.01)
	t.test(used.values().all(func(v):return v>.15),"every pastime helps: %s"%[used])
	t.test(s.bag.size()==1 and s.has("cards"),"cards are kept")
	m.bored=.8
	m.enjoy(s.bag[0])
	t.test(.8-m.bored<used.cards*.6,"but not all day long")
	s.bag=[Items.make("paper",2)]
	s.start("enjoy",s.bag[0],"")
	by.wait_done(g)
	t.test(Items.count(s.bag,"paper")==2 and s.bag.any(func(i):return i.get("name","")==m.OLD),"a paper is read once")
	# Food.
	m.clear()
	m.sad=.5
	m.ate(Items.make("stew"))
	var fine=m.sad
	for i in 6:m.ate(Items.make("beans"))
	t.test(fine<.42 and m.sad>fine+.08,"a stew cheers him up, tins every day do not: %.2f, %.2f"%[fine,m.sad])
	# Sad people work slowly.
	m.sad=0.
	s.bag=[Items.make("grass",9)]
	s.start("craft","cord")
	var quick=s.doing.pace*s.doing.secs
	s.stop()
	m.sad=1.
	s.start("craft","cord")
	t.test(s.doing.pace*s.doing.secs>quick*1.25,"whoever sees no sense in it works slowly")
	s.stop()
	var kept=bytes_to_var(var_to_bytes(m.pack()))
	m.clear()
	m.unpack(kept)
	t.test(m.sad==1. and m.meals.size()==7,"the mood is saved")
	m.unpack({})
	t.test(s.troubles().filter(func(q):return q.id in ["panic","stress","bored","sad"]).is_empty(),"an older life starts in good spirits")
	m.shaken()
	t.test(m.stress>=.3 and m.stress<.75,"a fall leaves him shaken")
	var words=0
	for v in [.4,.6,.8,.95]:
		m.panic=v
		m.stress=v
		m.bored=v
		m.sad=v
		words=maxi(words,m.troubles().size())
	t.test(words==4,"all four have their words")
	m.clear()

func practice():
	on_grid(3.4)
	s.works.power("axe")
	s.bag=[Items.make("grass",9)]
	s.skills.made={"cord":1}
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
	t.test(h.life_screen.lines().filter(func(l):return l.has("skill")).size()==s.skills.WHAT.size(),"all skills are on the body panel")
	h.life_screen.close()

func bed_key()->Vector3i:
	var all=s.farm.beds()
	return all[0] if not all.is_empty() else Vector3i.ZERO

# A bench stands in front of him, built through the screen; what is made at it.
func workbench():
	on_grid(1.45)
	var c=h.life_screen.cards
	var works=s.works
	s.skills.hours.craft=2.
	s.bag=[Items.make("stick",2),Items.make("grass",12),Items.make("cira",3),Items.make("knife")]
	var row=func(what):return s.crafts().filter(func(r):return r.get("do","")=="craft" and r.arg==what)[0]
	t.test(not works.at_bench() and not row.call("torch").ok and row.call("cord").ok,"a torch wants a workbench, string does not")
	s.start("craft","torch","")
	t.test(s.doing.is_empty() and not s.has("torch"),"and cannot be had without one")
	# All there but the bench: its button leads to the bench.
	by.press(h,9,h.life_screen.make_button().get_center())
	by.press(h,9,c.page_box(c.PAGES.find("ALET")).get_center())
	c.picked.make=["craft","torch"]
	by.press(h,9,c.go_box().get_center())
	t.test(h.life_screen.open=="make" and c.now().do=="plan" and c.now().arg=="bench","its card leads to the bench")
	var need=c.now().needs
	t.test(need[0][2].have==2 and need[0][2].want==9 and not need[0][1] and need[-1][1],"which shows what is there and what is missing: %s"%[need])
	# A tap on the missing string goes to where it is made.
	by.press(h,9,Vector2(c.card().get_center().x,c.need_top()+c.need_tall(c.now())*1.5))
	t.test(c.now().do=="craft" and c.now().arg=="cord" and c.counted(),"a missing thing that can be made leads there")
	by.press(h,9,c.more_box().get_center())
	by.press(h,9,c.go_box().get_center())
	t.test(works.again==1,"two are asked for")
	for i in 3:
		by.wait_done(g)
	t.test(Items.count(s.bag,"cord")==2 and Items.count(s.bag,"grass")==6 and works.again==0,"and two are made")
	s.start("craft","cord","")
	works.again=1
	s.stop()
	by.play(g,.2)
	t.test(works.again==0 and s.doing.is_empty() and Items.count(s.bag,"cord")==2,"putting it down ends the row")
	s.bag.append_array([Items.make("stick",9),Items.make("stone",2)])
	var hand=works.hours_of("craft","cord")
	by.press(h,9,h.life_screen.make_button().get_center())
	by.tap_line(h,"Çalışma masası")
	t.test(s.builds.placing=="bench" and s.builds.fine,"the bench is placed like furniture")
	by.press(h,9,h.life_screen.main_button())
	s.start("placed")
	t.test(by.take_offer(g,h,"build"),"built")
	for i in 3:by.wait_done(g)
	var k=s.builds.pieces.keys()[0]
	t.test(s.builds.whole(k) and Items.count(s.bag,"stick")==2 and works.at_bench(),"and he stands at it")
	t.test(works.hours_of("craft","cord")<hand*.8,"handwork goes quicker there")
	t.test(s.builds.discs(s.here()).any(func(d):return Vector2(d.x,d.y).distance_to(Builds.seat(s.builds.pieces[k]))<.1),"it stands in the way")
	# What is stored close by counts.
	s.bag=[Items.make("knife")]
	var chest=k+Vector3i(2,0,0)
	s.builds.pieces[chest]={"kind":"chest","at":chest,"n":2,"hp":1.,"daub":0,"level":0.,"open":false,"turn":0,"day":0.,"store":[Items.make("stick",2),Items.make("grass",5),Items.make("cira",2)]}
	s.builds.touch(chest)
	t.test(row.call("torch").ok and works.most("torch")==2,"the chest beside it counts")
	s.start("craft","torch","")
	t.test(g.walker.motion.stance=="","he works standing")
	by.wait_done(g)
	t.test(s.has("torch") and Items.count(s.farm.store(chest),"stick")==1 and Items.count(s.farm.store(chest),"grass")==3,"and gives what is needed")
	g.walker.hero.p+=Vector2(0,-4.)
	t.test(not works.at_bench() and not row.call("torch").ok,"four metres off it is no use")
	# Every need on every card has a picture or none, and a hint when it is missing.
	var bad=[]
	s.bag=[]
	for r in s.crafts():
		if r.has("head"):continue
		if not Items.DEF.has(r.icon) and not Builds.KIND.has(r.icon) and not r.icon.begins_with("@"):bad.append(r.text)
		for n in r.needs:
			if n.size()<3 or not n[2].has("id"):continue
			if not c.FOUND.has(n[2].id) and Works.Recipes.maker(n[2].id)=="":bad.append(n)
	t.test(bad.is_empty(),"whatever is missing says where it comes from: %s"%[bad])
	t.test(s.crafts().filter(func(r):return r.has("head")).map(func(r):return r.head)==c.PAGES,"every page has its things")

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

# --- Animals ----------------------------------------------------------------------------

func pet(kind:int,off:Vector2,more:={})->Dictionary:
	var q={"kind":kind,"male":false,"p":s.here()+off,"yaw":0.,"tone":1.,"build":1.,"grow":1.}
	q.merge(more,true)
	var a=s.stock.alive(q)
	s.stock.list.append(a)
	return a

func put(at:Vector3i,kind:String,more:={}):
	var q={"kind":kind,"at":at,"n":Builds.steps(kind),"hp":1.,"daub":0,"level":0.,"open":false,"turn":0,"day":0.}
	q.merge(more,true)
	s.builds.pieces[at]=q
	s.builds.version+=1
	return q

# A closed yard of so many cells a side around him.
func pen(half:int)->Vector2i:
	var c=Builds.cell_of(s.here())
	for i in range(-half,half):
		for e in [-half,half]:
			put(Vector3i(c.x+i,c.y+e,0),"fence")
			put(Vector3i(c.x+e,c.y+i,1),"fence")
	return c

func strays():
	var found={Stock.SHEEP:0,Stock.HEN:0}
	var near=true
	var some=0
	for i in range(-12,12):
		for j in range(-12,12):
			var town=L.node(i,j)
			if town.is_empty() or town.radius>=260.:continue
			some+=1
			for c in Wild.cells(town.p,town.radius+150.):
				var q=Wild.draw_up(c)
				if q.is_empty() or not found.has(q.kind):continue
				found[q.kind]+=1
	print("Strays around %d villages: %d flocks, %d of hens"%[some,found[6],found[7]])
	t.test(found[6]>some*.1 and found[7]>some*.1 and found[6]+found[7]<some*1.6,"hens and sheep ran off from the villages")
	# Caught with grain.
	on_grid(1.45)
	s.stock.clear()
	s.bag=[Items.make("wheat",2),Items.make("cord",2)]
	var p=s.here()
	var h2=herd(Stock.HEN,p+Vector2(6,0),2)
	t.test(by.take_offer(g,h,"lure") and s.stock.luring>30. and Items.count(s.bag,"wheat")==1,"grain is held out to them")
	s.wild.look=99.
	by.play(g,14.)
	var close=h2.list.filter(func(a):return a.p.distance_to(s.here())<3.)
	t.test(not close.is_empty(),"and they come")
	if close.is_empty():return
	s.skills.hours.farm=200.
	var had=h2.list.size()
	for k in 4:
		if s.has("hen"):break
		g.walker.hero.p=close[0].p+Vector2(.6,0)
		s.stock.luring=20.
		by.take_offer(g,h,"grab")
	t.test(s.has("hen") and h2.list.size()==had-1,"a hen is caught and carried")
	s.start("release",s.find("hen"))
	t.test(not s.has("hen") and s.stock.list.size()==1 and s.stock.list[0].kind==Stock.HEN,"let go it is his")
	# A sheep on a rope.
	s.wild.herds.clear()
	h2=herd(Stock.SHEEP,s.here()+Vector2(1.2,0),1)
	s.stock.luring=20.
	s.stock.bait=s.here()
	for k in 4:
		if s.stock.list.size()==2:break
		by.take_offer(g,h,"noose")
	t.test(s.stock.list.size()==2 and s.stock.list[1].led and Items.count(s.bag,"cord")==1,"a sheep is roped")
	if s.stock.list.size()<2:return
	var sheep=s.stock.list[1]
	var from=sheep.p
	for k in 60:
		g.walker.hero.p+=Vector2(.0,.25)
		by.play(g,.2)
	t.test(sheep.led and sheep.p.distance_to(from)>8. and sheep.p.distance_to(s.here())<6.,"it follows him: %.1f m"%sheep.p.distance_to(from))
	g.walker.hero.p=sheep.p+Vector2(.9,0)
	by.play(g,.1)
	t.test(by.take_offer(g,h,"untie") and not sheep.led and Items.count(s.bag,"cord")==2,"and stays where it is let go")

# The clock for the animals alone.
func days(n:float):
	for i in int(n*24./.5):
		g.climate.advance(.5*s.HOUR)
		s.time=g.climate.time
		g.weather.rain=0.
		s.stock.hours(.5)

func livestock():
	on_grid(1.45)
	s.stock.clear()
	s.wild.clear()
	s.wild.show()
	s.dice.seed=9
	var c=pen(4)
	var coop=put(Vector3i(c.x+2,c.y-3,3),"coop")
	var rack=put(Vector3i(c.x-3,c.y-3,3),"feeder")
	var trough=put(Vector3i(c.x-3,c.y+2,3),"trough",{"water":60.})
	var hens=[]
	for i in 4:hens.append(pet(Stock.HEN,Vector2(1.+i*.4,0)))
	var ewe=pet(Stock.SHEEP,Vector2(-1,1),{"wool":.3})
	days(3.)
	t.test(coop.get("eggs",0)>=6 and coop.eggs<=12,"four hens lay %d eggs in three summer days"%coop.get("eggs",0))
	t.test(ewe.food>.4 and trough.water<54. and trough.water>30.,"the yard feeds them in summer, the trough gives %d litres"%int(60.-trough.water))
	t.test(coop.get("dung",0.)+rack.get("dung",0.)>1.,"there is dung")
	g.walker.hero.p=Builds.middle(Vector3i(c.x+2,c.y-3,3))+Vector2(0,1.3)
	by.play(g,.2)
	var n=coop.eggs
	t.test(by.take_offer(g,h,"eggs") and Items.count(s.bag,"egg")==n and coop.eggs==0,"eggs are taken out")
	# Wool with a knife, milk after a lamb.
	s.bag=[Items.make("knife"),Items.make("bottle",2)]
	ewe.wool=.9
	ewe.p=s.here()+Vector2(.9,0)
	ewe.goal=ewe.p
	s.stock.look=9.
	t.test(by.take_offer(g,h,"shear") and ewe.wool==0. and s.has("wool"),"shorn: %d balls of wool"%Items.count(s.bag,"wool"))
	ewe.milk=1.3
	ewe.p=s.here()+Vector2(.9,0)
	t.test(by.take_offer(g,h,"milk") and Items.count(s.bag,"milk")==2 and ewe.milk<.1,"milked")
	s.body.food=1500.
	s.sip(s.find("milk"))
	t.test(s.body.food<1100.,"and drunk")
	# Young ones.
	var ram=pet(Stock.SHEEP,Vector2(-1,2),{"male":true})
	coop.eggs=8
	pet(Stock.HEN,Vector2(1,1),{"male":true})
	rack.feed=30.
	var before=s.stock.list.size()
	trough.water=60.
	days(3.)
	trough.water=60.
	t.test(s.stock.list.any(func(a):return a.kind==Stock.HEN and a.grow<.7),"eggs left under a hen with a cock hatch")
	for k in 11:
		days(1.)
		trough.water=60.
		rack.feed=30.
	var lamb=s.stock.list.filter(func(a):return a.kind==Stock.SHEEP and a.grow<.9)
	t.test(not lamb.is_empty() and ewe.milk>.3,"the ewe has a lamb and gives milk after %d animals"%before)
	t.test(ewe.wool>.6,"the wool grows again")
	# Winter: nothing grows, the rack is all they have.
	g.climate.jump(18.)
	s.time=18.
	s.stock.list=[]
	ewe=pet(Stock.SHEEP,Vector2(-1,1),{"food":1.,"wool":1.})
	rack.feed=0.
	trough.water=60.
	days(4.6)
	var thin=ewe.food
	t.test(thin<=.01,"in winter a sheep finds nothing")
	s.bag=[Items.make("grass",200)]
	g.walker.hero.p=Builds.middle(Vector3i(c.x-3,c.y-3,3))+Vector2(0,1.2)
	by.play(g,.2)
	t.test(by.take_offer(g,h,"fodder") and rack.feed>9.5,"hay goes into the rack: %.1f kg"%rack.feed)
	days(2.)
	t.test(ewe.food>.8 and ewe.hp>.5 and rack.feed<9.,"and brings it through")
	# In and out of the save.
	var data=bytes_to_var(var_to_bytes(s.pack()))
	s.stock.clear()
	s.unpack(data)
	t.test(s.stock.list.size()==1 and s.stock.list[0].wool>.9 and s.stock.list[0].has("mood"),"they are in the save")
	# Grass is cut for them in summer.
	on_grid(1.45)
	s.stock.mown={}
	s.bag=[Items.make("knife")]
	t.test(by.make(g,h,"Ot biç") and Items.count(s.bag,"grass")>=30,"a sheaf of hay is cut")
	t.test(s.stock.no_grass(s.here())!="","the same place needs days to grow again")

func dangers():
	# Eighty nights in the open against a pen and a coop.
	var gone=[0,0]
	for pass_ in 2:
		on_grid(1.95)
		s.stock.clear()
		s.wild.clear()
		s.dice.seed=3
		var c=pen(3) if pass_==1 else Builds.cell_of(s.here())
		if pass_==1:put(Vector3i(c.x+1,c.y-2,3),"coop")
		for i in 30:pet(Stock.SHEEP if i%2 else Stock.HEN,Vector2(-1.5+.1*i,.4))
		g.walker.hero.p+=Vector2(200,0)
		for k in 3:
			for n in 16:
				for a in s.stock.list:
					a.food=1.
					a.water=1.
				s.time=1.95+n*.5/24.
				s.stock.hours(.5)
		gone[pass_]=30-s.stock.list.size()
	print("Lost in three nights: open %d, penned %d of 30"%gone)
	t.test(gone[0]>=6 and gone[1]<=3,"a pen and a coop keep wolves and foxes off")
	t.test(not s.stock.news.is_empty() or gone[1]==0,"he hears of it when he is back")
	# In at dusk, out in the morning, never through the fence.
	on_grid(1.45)
	s.stock.clear()
	s.wild.clear()
	s.wild.show()
	var c=pen(3)
	put(Vector3i(c.x+1,c.y-2,3),"coop")
	var hen=pet(Stock.HEN,Vector2(-1.5,1.))
	var sheep=pet(Stock.SHEEP,Vector2(1.,2.))
	var out=false
	var moved=0.
	for k in 240:
		var from=sheep.p
		by.play(g,.25)
		moved+=from.distance_to(sheep.p)
		for a in [hen,sheep]:out=out or absf(a.p.x-c.x*2.)>6. or absf(a.p.y-c.y*2.)>6.
	t.test(moved>2. and not out,"they graze about inside the fence: %.0f m"%moved)
	g.climate.jump(1.84)
	s.time=1.84
	by.play(g,25.)
	t.test(hen.hidden,"the hen goes into the coop at dusk")
	g.climate.jump(2.3)
	s.time=2.3
	by.play(g,1.)
	t.test(not hen.hidden,"and comes out in the morning")

# --- Electricity ------------------------------------------------------------------------

func electricity():
	on_grid(1.45)
	s.stock.clear()
	s.dice.seed=2
	var c=Builds.cell_of(s.here())
	s.skills.hours.motor=9.
	s.bag=[Items.make("generator",1,{"petrol":1.,"wear":.8}),Items.make("canister",1,{"petrol":8.}),Items.make("wrench")]
	t.test(Items.burden(s.bag)>2.,"a generator is a load for the shoulder")
	by.press(h,9,h.life_screen.make_button().get_center())
	by.tap_line(h,"Jeneratör")
	by.press(h,9,h.life_screen.main_button())
	s.start("placed")
	t.test(by.take_offer(g,h,"build") and not s.has("generator"),"set down like a building")
	var k=s.builds.pieces.keys()[0]
	var q=s.builds.pieces[k]
	t.test(q.petrol==1. and q.motor==.8 and not q.on,"with what is in its tank")
	g.walker.hero.p=Builds.middle(k)+Vector2(0,1.1)
	by.play(g,.2)
	t.test(by.take_offer(g,h,"refuel") and q.petrol>8.9 and s.find("canister").petrol<.1,"filled from the canister")
	for i in 6:
		if not q.on:by.take_offer(g,h,"pull")
	t.test(q.on,"a pull or two and it runs")
	var lamp=put(Vector3i(c.x+3,c.y,3),"lamp")
	var far=put(Vector3i(c.x+14,c.y,3),"lamp")
	var cold=put(Vector3i(c.x+2,c.y+2,3),"fridge",{"store":[Items.make("meat",2,{"born":s.time})]})
	var box=put(Vector3i(c.x+3,c.y+2,3),"chest",{"store":[Items.make("meat",2,{"born":s.time})]})
	s.power.gather()
	t.test(s.power.current(lamp.at) and not s.power.current(far.at) and s.power.lit.size()==1,"what is within sixteen metres has current")
	# Light, for him and for the dead.
	g.climate.jump(1.97)
	s.time=1.97
	g.walker.hero.p=Builds.middle(lamp.at)+Vector2(.3,1.2)
	by.play(g,.6)
	t.test(g.lights.glow_at[g.lights.FIRES].w>1. and s.lamplit() and s.undead.beacon()>30.,"at night it lights the ground, and is seen from afar")
	t.test(by.take_offer(g,h,"flick") and s.power.lit.is_empty() and s.undead.beacon()<1.,"switched off it is dark")
	s.power.flick(lamp.at)
	# Hours: fuel, noise and the cold.
	var petrol=q.petrol
	var watts=s.power.load_of(k)
	for i in 20:
		g.climate.advance(.5*s.HOUR)
		s.time=g.climate.time
		s.larder.age(.5)
		s.power.hours(.5)
	t.test(absf(petrol-q.petrol-10.*lerpf(.42,1.25,watts/2200.))<.2,"ten hours with %d W take %.1f litres"%[watts,petrol-q.petrol])
	t.test(s.wild.din>60.,"and everybody hears it")
	t.test(cold.store[0].born>box.store[0].born+.2,"meat keeps in the fridge")
	q.petrol=.2
	s.power.hours(1.)
	t.test(not q.on and s.power.lit.size()>=0,"out of petrol it stops")
	s.power.gather()
	t.test(not s.power.current(cold.at),"and the fridge with it")
	# A battery on charge.
	q.petrol=5.
	s.bag=[Items.make("battery",1,{"health":.9,"charge":.2}),Items.make("wrench")]
	g.walker.hero.p=Builds.middle(k)+Vector2(0,1.1)
	by.play(g,.2)
	t.test(by.take_offer(g,h,"cell") and q.has("cell") and not s.has("battery"),"a battery is hung on it")
	q.on=true
	s.power.gather()
	for i in 12:s.power.hours(.5)
	s.power.cell(k)
	t.test(s.has("battery") and s.find("battery").charge>.98,"full after five hours")
	# Too much on it.
	for i in 2:put(Vector3i(c.x-2+i,c.y-2,3),"heater")
	q.on=true
	s.power.gather()
	s.power.hours(.2)
	t.test(not q.on,"two heaters are more than it can give")
	q.motor=.4
	t.test(by.take_offer(g,h,"service") and q.motor>.65,"looked after with a wrench")
	var data=bytes_to_var(var_to_bytes(s.pack()))
	s.unpack(data)
	t.test(s.builds.pieces[k].motor==q.motor and s.builds.pieces[k].petrol==q.petrol and q.petrol>1.,"saved with the rest")
	s.bag=[]
	s.builds.raze(k,.6)
	t.test(s.piles.any(func(p):return p.things.any(func(i):return i.id=="generator" and i.petrol==q.petrol)),"taken down it is a thing again")

func exhaust():
	on_grid(17.2)
	var c=Builds.cell_of(s.here())
	for i in range(-1,2):
		for e in [-1,2]:
			put(Vector3i(c.x+i,c.y+e,0),"logs" if i!=0 or e!=2 else "door",{"daub":2})
			put(Vector3i(c.x+e,c.y+i,1),"logs",{"daub":2})
		for j in range(-1,2):put(Vector3i(c.x+i,c.y+j,2),"roof")
	put(Vector3i(c.x-1,c.y-1,3),"heater")
	var q=put(Vector3i(c.x+1,c.y-1,3),"generator",{"petrol":12.,"motor":1.,"on":true})
	s.power.gather()
	t.test(s.power.closed(q.at)>.7,"a generator in a closed house")
	for i in 8:s.power.hours(.1)
	var dizzy=s.power.fumes
	t.test(dizzy>.5 and s.notes.any(func(n):return "egzoz" in n[0]),"the air goes bad within the hour")
	for i in 20:
		if s.over=="":s.power.hours(.1)
	t.test(s.over=="Egzoz zehirlenmesi","who stays dies of it")
	# Outside it only gives heat.
	on_grid(17.2)
	for i in range(-1,2):
		for e in [-1,2]:
			put(Vector3i(c.x+i,c.y+e,0),"logs" if i!=0 or e!=2 else "door",{"daub":2})
			put(Vector3i(c.x+e,c.y+i,1),"logs",{"daub":2})
		for j in range(-1,2):put(Vector3i(c.x+i,c.y+j,2),"roof")
	put(Vector3i(c.x-1,c.y-1,3),"heater")
	put(Vector3i(c.x+4,c.y,3),"generator",{"petrol":12.,"motor":1.,"on":true})
	s.power.gather()
	for i in 24:
		s.builds.tick(.25,s.here())
		s.power.hours(.25)
	t.test(s.builds.warmth(s.here())>8. and s.over=="" and s.power.fumes==0.,"outside it warms the house by %.0f degrees"%s.builds.warmth(s.here()))

# --- The radio and where it leads -------------------------------------------------------

func at_day(when:float):
	g.climate.jump(when)
	s.time=when

func words()->String:
	var out=PackedStringArray()
	if h.life_screen.open=="radio":
		for q in h.life_screen.dial.rows():out.append(q[0])
		return " ".join(out)
	for l in h.life_screen.pages:out.append(l.text)
	return " ".join(out)

func pass_hours(n:int):
	for i in n*2:
		g.climate.advance(.5*s.HOUR)
		s.time=g.climate.time
		s.story.hours(.5)

func radio():
	on_grid(5.5)
	var y=s.story
	s.bag=[Items.make("radio",1,{"charge":.5})]
	h.life_screen.show("bag")
	t.test(h.life_screen.uses(s.bag[0]).any(func(u):return u[0]=="DİNLE"),"a radio can be listened to")
	h.life_screen.close()
	s.start("tune",s.bag[0])
	by.play(g,3.)
	t.test(h.life_screen.open=="radio" and "Bugün" in words() and "Yarın" in words() and y.state.step==y.SILENT,"by day it gives the weather")
	t.test(s.bag[0].charge<.5,"and drains")
	var wide=h.life_screen.dial.text_box().size.x
	t.test(h.life_screen.dial.rows().all(func(l):return h.font.get_string_size(l[0],HORIZONTAL_ALIGNMENT_LEFT,-1,14).x<=wide),"no line is wider than the panel")
	# The forecast is what then happens.
	var storm=Climate.next_wild(5.5)
	at_day(floorf(storm)-.6)
	t.test("FIRTINA" in " ".join(y.forecast()),"a severe storm is announced the day before")
	var right=0
	for d in 12:
		at_day(3.+d*2.6)
		var text=y.forecast()[1]
		var wet=false
		for k in 48:wet=wet or g.climate.sky_at(floorf(s.time)+1.+k/48.)[0]>.12
		if wet==("yağmur" in text or "kar" in text):right+=1
	t.test(right==12,"%d of 12 forecasts right"%right)
	# The voice in the evening.
	at_day(6.+19./24.)
	y.listen(s.bag[0])
	h.life_screen.dial.tune(6.21)
	h.life_screen.dial.step(.1)
	t.test(y.state.step==y.VOICE and "Tobias" in words() and y.state.town in words(),"in the evening a voice names a village")
	t.test(y.state.town in s.goal() and ("km" in s.goal() or " m" in s.goal()),"the way there is told: "+s.goal())
	for k in ["spot","relay","shore"]:t.test(L.dist(y.state[k])>1.,k+" is on dry ground")
	t.test(L.slope(y.state.relay).length()<.32 and absf(L.road_at(y.state.relay)[0])>20.,"the mast stands level, off the road")
	t.test(L.dist(y.float_at())<-4.,"and there is water for a plane")
	# The village.
	g.walker.hero.p=y.state.spot
	g.view_on_foot(0.,true)
	g.scene.finish()
	y.look=0.
	y.tick(.1)
	t.test(y.state.has("bag") and g.walker.safe(y.state.bag).distance_to(y.state.bag)<.6,"a bag lies where one can walk")
	var heap=s.piles.filter(func(q):return q.p.distance_to(y.state.bag)<.1)[0].things
	for i in heap.duplicate():s.take_from(heap,i)
	t.test(s.has("valve") and s.has("letter"),"with a valve and a note")
	s.start("letter",s.find("letter"))
	t.test(y.state.step==y.NOTE and "röle" in s.goal(),"the note leads to the mast")
	# The mast.
	s.bag=[Items.make("radio",1,{"charge":.5}),Items.make("valve")]
	h.life_screen.close()
	g.walker.hero.p=y.state.relay+Vector2(1.,1.6)
	g.view_on_foot(0.,true)
	g.scene.finish()
	y.look=0.
	y.tick(.1)
	t.test(g.scene.solids_near(y.state.relay,12.).all(func(o):return Vector2(o.x,o.y).distance_to(y.state.relay)>o.z+3.),"no tree grows through the hut")
	g.walker.hero.p=y.state.relay+Vector2(1.,1.6)
	t.test(y.tower!=null and y.discs(y.state.relay).size()==7,"a mast and a hut stand there")
	t.test(s.piles.any(func(q):return q.has("who") and q.p.distance_to(y.state.relay)<6.),"and somebody who came before")
	t.test("kablo" in s.goal() and "benzin" in s.goal() and not "lambası" in s.goal(),"what is missing is told: "+s.goal())
	y.repair()
	t.test(not y.state.get("fixed",false),"not without it")
	s.bag.append_array([Items.make("wire",2),Items.make("wrench"),Items.make("canister",1,{"petrol":7.})])
	s.offers=s.find_offers()
	t.test(by.take_offer(g,h,"relay") and y.state.fixed and s.find("canister").petrol<2.1 and not s.has("valve") and not s.has("wire"),"mended with all of it")
	s.offers=s.find_offers()
	t.test(by.take_offer(g,h,"call") and y.state.step==y.CALLED and "ada" in words(),"the island answers")
	var days=y.state.due-s.time
	t.test(days>2. and days<=3.8,"a plane in %.1f days"%days)
	var data=bytes_to_var(var_to_bytes(s.pack()))
	s.unpack(data)
	t.test(y.state.step==y.CALLED and y.state.due>s.time,"saved with the rest")
	# Missed without a fire, then met.
	h.life_screen.close()
	g.walker.hero.p=y.state.shore
	s.fires.clear()
	at_day(y.state.due+.01)
	pass_hours(5)
	t.test(y.state.step==y.MAST,"without a fire it does not find him, and can be called again")
	y.call_out()
	at_day(y.state.due+.01)
	s.fires.start(y.state.shore+L.shore_normal(y.state.shore)*3.,2.)
	s.fires.list[-1].lit=true
	pass_hours(1)
	y.look=0.
	y.tick(.1)
	t.test(y.state.step==y.LANDED and y.plane!=null,"a fire on the shore brings it down")
	h.life_screen.close()
	s.offers=s.find_offers()
	t.test(s.offers.any(func(o):return o.do=="aboard") and s.offers.any(func(o):return o.do=="stay"),"to go or to stay")
	data=bytes_to_var(var_to_bytes(s.pack()))
	y.stay()
	t.test(s.over=="" and y.state.step==y.STAYED and s.piles.any(func(q):return q.p==y.state.crate and Items.count(q.things,"antibiotic")>0),"who stays gets a crate")
	var crates=s.piles.size()
	at_day(y.state.next+.01)
	pass_hours(1)
	t.test(s.piles.size()==crates+1,"and one more every season")
	s.unpack(data)
	y.aboard()
	t.test(s.over==y.GONE and not s.piles.any(func(q):return q.has("who") and q.p.distance_to(y.state.shore)<8.),"who leaves is saved, no body stays behind")
	var town=y.state.town
	s.create()
	t.test(s.over=="" and y.state.step==y.SILENT and not y.state.has("relay"),"for the next one it begins anew")
	# One who dies halfway leaves a mended mast.
	y.state={"step":y.CALLED,"town":town,"spot":Vector2.ZERO,"relay":Vector2(9,9),"shore":Vector2(5,5),"fixed":true,"letters":[1],"due":3.}
	s.create()
	t.test(y.state.step==y.SILENT and y.state.fixed and y.state.relay==Vector2(9,9) and not y.state.has("due"),"a mended mast stays mended")
	t.test(Story.Tale.letters()==19 and Items.label(Story.letter(3))==Story.Tale.get_("letters")[3][0],"pages of others")
