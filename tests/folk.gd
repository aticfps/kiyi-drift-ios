extends RefCounted
# Checks of the other people (PART=folk): where they camp, what they own and ask, trade,
# help, lessons, robbers and thieves, the dead among them, and what is kept.
const L=preload("res://world/land.gd")
const Folk=preload("res://life/folk.gd")
const Items=preload("res://life/items.gd")
const Loot=preload("res://life/loot.gd")
const FILE:="user://check_folk.save"
var t
var by
var g
var h
var s
var f

func _init(to):
	t=to
	by=load("res://tests/life.gd").new(to)

func run(tree:SceneTree):
	Folk.share=1.
	tables()
	camps()
	await played(tree)
	Folk.share=0.

func tables():
	var good=true
	for table in [Folk.TRADE,Folk.CAMP,Folk.LOOTED,Folk.WORTH]:
		for id in table:good=good and Items.DEF.has(id)
	for w in Folk.WANTS+Folk.NEEDS:good=good and Items.DEF.has(w[0])
	t.test(good,"they own and want things there are")
	var bad=[]
	for id in Items.DEF:
		var v=Folk.value(Items.make(id))
		if v<0. or v>140. or v==0. and id!="letter":bad.append(id)
	t.test(bad.is_empty(),"everything has a price: %s"%[bad])
	var axe=Items.make("axe")
	var dull=Items.make("axe",1,{"left":90})
	t.test(Folk.value(dull)<Folk.value(axe)*.5 and Folk.value(Items.make("antibiotic"))>Folk.value(Items.make("bandage"))*3. and Folk.value(Items.make("bread",1,{"born":0.}),9.)==0.,"worn things are worth less, rotten ones nothing")
	t.test(Folk.markup(1.)<Folk.markup(.1) and Folk.markup(1.)>1.,"friends pay less")

func camps():
	var n={}
	var good=true
	for x in range(-9,9):
		for y in range(-9,9):
			var q=Folk.site(Vector2i(x,y))
			if q.is_empty():continue
			n[q.kind]=n.get(q.kind,0)+1
			good=good and L.dist(q.p)>10. and absf(L.road_at(q.p)[0])>9. and L.slope(q.p).length()<.14 and Folk.cell_of(q.p)==Vector2i(x,y)
	t.test(good and n.size()==4 and n.values().reduce(func(a,b):return a+b)<130,"camps stand dry and off the road: %s"%[n])
	var a=Folk.who("3,4",0,"loner")
	t.test(str(a)==str(Folk.who("3,4",0,"loner")) and str(a)!=str(Folk.who("3,5",0,"loner")),"who is who follows from the place")

# Straight to a camp of this kind.
func go_to(kind:String,skip:=0)->Dictionary:
	for r in 14:
		for x in range(-r,r+1):
			for y in range(-r,r+1):
				if maxi(absi(x),absi(y))!=r:continue
				var q=Folk.site(Vector2i(x,y))
				if q.is_empty() or q.kind!=kind:continue
				g.scene.clear()
				g.scene.update(q.p,90.)
				g.scene.finish()
				if s.folk.clearing(q)==Vector2.INF:continue
				if skip>0:
					skip-=1
					continue
				s.folk.gather(Vector2(1e7,1e7))
				stand(s.folk.clearing(q)+Vector2(9,3))
				s.folk.gather(s.here())
				return q
	return {}

func stand(p:Vector2):
	g.walker.hero.p=p
	g.walker.velocity=Vector2.ZERO
	g.walker.gathered=Vector2(1e9,1e9)
	s.at=p
	s.home={}
	s.doing={}
	s.fires.list.filter(func(q):return false)

func day(at:float):
	g.climate.jump(at)
	s.time=g.climate.time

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
	f=s.folk
	for name in [FILE,FILE+".old"]:DirAccess.remove_absolute(name)
	s.file=FILE
	s.dice.seed=11
	g.on_action("life")
	camp()
	talk()
	trade()
	favour()
	lesson()
	others()
	robbers()
	thief()
	callers()
	dead_ones()
	kept()
	for name in [FILE,FILE+".old"]:DirAccess.remove_absolute(name)
	print("Played people ",Time.get_ticks_msec()-t0," ms")
	g.hud=null
	g.queue_free()
	await tree.process_frame

func camp():
	day(9.45)
	s.began=1.
	var q=go_to("pair")
	t.test(f.list.size()==2 and f.camps.size()==1 and s.fires.list.any(func(x):return x.has("camp") and x.lit),"two of them at a fire")
	var free=true
	for d in f.discs(s.here()):
		for o in g.scene.solids_near(q.p,40.):free=free and Vector2(d.x,d.y).distance_to(Vector2(o.x,o.y))>d.z+o.z
	t.test(free and f.discs(s.here()).size()>3,"the tent stands clear of trees")
	var from=f.list.map(func(z):return z.p)
	var stood=true
	for k in 6:
		by.play(g,5.)
		for z in f.list:stood=stood and z.p.distance_to(z.home)<13. and not s.undead.blocked(z,z.p)
	t.test(stood and f.list.size()==2,"they stay about their camp and go through nothing")
	t.test(from.any(func(p):return f.list.all(func(z):return z.p.distance_to(p)>.2)) or f.list.any(func(z):return z.mood=="sit"),"and do something there")
	var t0=Time.get_ticks_usec()
	for i in 60:f.draw(1./60.)
	print("INFO two people drawn ",(Time.get_ticks_usec()-t0)/60," us a frame")

func beside(z:Dictionary):
	z.motion.stance=""
	z.goal=Vector2.INF
	z.mood="idle"
	z.wait=30.
	for i in 40:
		var p=z.p+Vector2.from_angle(i*.7)*1.6
		if not g.walker.inside(p,.36):
			stand(p)
			break
	s.feel()

func press(p:Vector2):by.press(h,9,p)

func option(what:String)->bool:
	var talk=h.life_screen.talk
	var all=talk.options()
	for i in all.size():
		if all[i][0]==what:
			press(talk.option_box(i).get_center())
			return true
	return false

func open(z:Dictionary):
	beside(z)
	for i in s.offers.size():
		if s.offers[i].do=="talk":h.life_screen.do_offer(i)

func talk():
	var z=f.list[0]
	beside(z)
	t.test(s.offers.any(func(o):return o.do=="talk" and o.name==z.who.name),"beside him one can talk")
	open(z)
	var talk=h.life_screen.talk
	t.test(h.life_screen.open=="talk" and talk.words.length()>10 and is_same(f.partner,z),"he says something: %s"%talk.words)
	# Everything has its own place on the panel, also with all options there.
	f.memory(z).hp=.5
	f.memory(z).ask={"id":"stick","n":8,"text":"x","pay":9.}
	s.bag=[Items.make("beans",2),Items.make("bandage",2)]
	var all=talk.options()
	var boxes=range(all.size()).map(talk.option_box)+[talk.close_box(),talk.tab_box(0),talk.tab_box(1)]
	var free=true
	for i in boxes.size():
		free=free and talk.box().encloses(boxes[i]) and boxes[i].size.y>=36.
		for k in i:free=free and not boxes[i].intersects(boxes[k])
	t.test(free and all.size()==6,"six things to do, side by side")
	var trust=f.memory(z).trust
	option("tend")
	t.test(f.memory(z).hp==1. and f.memory(z).trust>trust and s.has("bandage"),"a wound dressed is remembered")
	trust=f.memory(z).trust
	option("gift")
	t.test(f.memory(z).trust>trust,"so is a gift")
	for i in 60:f.scout(s.here())
	# The same beside the game, as it runs for the player.
	var Errand=load("res://life/errand.gd")
	Errand.aside=true
	var e=Errand.new()
	var camp=f.sites.keys().filter(func(c):return not f.sites[c].is_empty())[0]
	e.ask(camp,Folk.survey_cell.bind(camp))
	var kept=e.end()
	t.test(e.idle() and e.take().is_empty() and kept[0]==camp and kept[1].p==f.sites[camp].p,"a far camp is looked for beside the game")
	Errand.aside=false
	option("news")
	t.test(talk.words.length()>15,"news: %s"%talk.words)
	option("news")
	t.test("Yarın" in talk.words,"once a day")
	press(talk.close_box().get_center())
	t.test(h.life_screen.open=="","closed again")

func trade():
	var z=f.list[0]
	var m=f.memory(z)
	m.goods=[Items.make("bandage",3),Items.make("beans",2),Items.make("nail",20)]
	s.bag=[Items.make("tuna",12),Items.make("knife")]
	open(z)
	var talk=h.life_screen.talk
	press(talk.tab_box(1).get_center())
	var row=func(c,k):return talk.side_box(c).position+Vector2(60,talk.ROW*(k+.5))
	press(row.call(1,0))
	press(row.call(1,0))
	t.test(talk.many(1,m.goods[0])==2 and f.fair(z,talk.mine,talk.his)<0.,"two bandages asked for, nothing given yet")
	press(talk.deal_box().get_center())
	t.test(s.bag.size()==2,"for nothing there is nothing")
	for i in 12:
		if f.fair(z,talk.mine,talk.his)<0.:press(row.call(0,0))
	var paid=talk.many(0,s.bag[0])
	press(talk.deal_box().get_center())
	t.test(paid>2 and Items.count(s.bag,"bandage")==2 and Items.count(s.bag,"tuna")==12-paid and Items.count(m.goods,"bandage")==1 and Items.count(m.goods,"tuna")==paid,"two bandages for %d tunas"%paid)
	press(row.call(1,2))
	t.test(talk.many(1,m.goods[2])==(5 if m.goods[2].id=="nail" else 1),"nails by the handful")
	press(talk.undo_box().get_center())
	t.test(talk.his.is_empty(),"taken back")
	# What does not fit is not bought.
	s.bag=[Items.make("generator"),Items.make("stone",18)]
	m.goods=[Items.make("stone",20)]
	t.test(not f.swap(z,[],[[m.goods[0],20]]),"nor for free")
	press(talk.close_box().get_center())

func favour():
	var z=f.list[0]
	var m=f.memory(z)
	m.ask={}
	m.asked=-99.
	var a=f.want(z)
	t.test(not a.is_empty() and f.want(z)==a,"he needs something: %s"%a.text)
	m.goods=[Items.make("honey",2),Items.make("biscuits",3),Items.make("bandage",3),Items.make("walnut",9)]
	s.bag=[]
	t.test(not f.can_help(z) and f.help(z)=="","not without having it")
	s.bag=[Items.make(a.id,a.n)]
	var trust=m.trust
	var said=f.help(z)
	t.test(m.trust>=trust+.2 and s.bag.size()>0 and s.bag[0].id!=a.id and m.ask.is_empty(),"help is paid for: %s"%said)
	t.test(f.want(z).is_empty(),"and he is content for a while")

func lesson():
	var z=f.list[0]
	var m=f.memory(z)
	z.who.job="cook"
	m.trust=.1
	t.test(f.can_teach(z)!="","strangers are taught nothing")
	m.trust=.5
	var had=s.skills.hours.get("cook",0.)
	beside(z)
	s.start("learn",z,"DERS AL")
	t.test(s.doing.get("do","")=="learn","a lesson")
	for i in 40:
		if s.doing.is_empty():break
		by.play(g,.5)
	t.test(s.skills.hours.get("cook",0.)>=had+2.4 and f.can_teach(z)!="","an hour with a cook: %.1f"%s.skills.hours.get("cook",0.))

# Blows at people.
func others():
	var z=f.list[0]
	var mate=f.list[1]
	mate.who.brave=true
	beside(z)
	g.walker.face((z.p-s.here()).normalized())
	s.bag=[Items.make("axe")]
	s.hunt.arm="axe"
	var hp=z.hp
	s.fight.blow={"id":"axe","t":0.,"way":(z.p-s.here()).normalized(),"done":false}
	s.fight.land()
	t.test(z.hp==hp and not f.hostile(z) and z.words!="","the first swing only frightens")
	day(s.time+.0002)
	s.fight.land()
	t.test((z.gone or z.hp<hp) and f.memory(mate).trust==-1. and mate.mood in ["fight","flee"],"the second makes enemies")
	var sad=s.mind.sad
	if not z.gone:f.fall(z)
	t.test(s.mind.sad>=sad and s.piles.any(func(q):return q.has("look")) and f.memory(z).dead,"a body lies there, and it weighs on him")
	var health=s.body.health
	mate.mood="fight"
	mate.stay=40.
	mate.hp=1.4
	s.fight.blow={}
	for i in 60:
		by.play(g,.5)
		if s.body.wounds.size()>0 or s.over!="":break
	t.test(s.body.wounds.size()>0 and s.body.health<health,"the other one strikes back")
	s.body.wounds=[]
	s.body.health=1.
	s.over=""
	# The place stays empty.
	var c=f.camps.keys()[0]
	f.strike(c)
	for q in f.list.duplicate():f.vanish(q)
	f.pitch(c,f.site(c))
	t.test(f.list.size()==1 and f.list[0].key==mate.key,"the dead do not come back")

func robbers():
	s.hunt.arm=""
	day(9.45)
	s.began=9.
	t.test(go_to("robbers").is_empty()==false and f.list.is_empty(),"no robbers in the first days")
	s.began=1.
	s.person.sums={"rob":0.}
	f.gather(s.here())
	t.test(f.list.is_empty(),"and none for who wants none")
	s.person.sums={}
	f.gather(s.here())
	t.test(f.list.size()>=2 and f.list.all(func(z):return z.kind=="robbers"),"a gang")
	var z=f.list[0]
	beside(z)
	stand(z.p+Vector2(5,0) if not g.walker.inside(z.p+Vector2(5,0),.4) else s.here())
	s.bag=[Items.make("antibiotic"),Items.make("stick",4),Items.make("honey"),Items.make("beans",3)]
	for i in 10:
		by.play(g,.3)
		if z.mood=="demand":break
	t.test(z.mood=="demand" and f.hostile_near(),"they stop him")
	s.feel()
	t.test(s.offers.size()>0 and s.offers[0].do=="yield","he can give in")
	s.start("yield",z)
	t.test(not s.has("antibiotic") and s.has("stick") and Items.count(f.memory(z).goods,"antibiotic")==1 and not f.hostile_near(),"they take the best and let him go")
	by.play(g,2.)
	t.test(not f.hostile_near(),"and leave it at that")
	for q in f.list:
		f.memory(q).calm=-1.
		q.mood="idle"
		q.sees=false
	s.bag=[Items.make("honey")]
	# Who does not answer is attacked.
	for i in 90:
		by.play(g,.4)
		if s.body.wounds.size()>0 or s.over!="":break
	t.test(s.body.wounds.size()>0 or s.over!="","who gives nothing is beaten")
	s.over=""
	s.body.health=1.
	s.body.wounds=[]
	# Somebody hurt runs.
	z.hp=1.
	f.wound(z,.7,Vector2.RIGHT,0.)
	t.test(z.mood=="flee","a badly hurt one runs")
	var d=z.p.distance_to(s.here())
	stand(s.here())
	by.play(g,2.)
	t.test(z.gone or z.p.distance_to(s.here())>d+1.5,"away from him")

func thief():
	f.clear()
	s.bag=[Items.make("pistol"),Items.make("stick",4),Items.make("honey",2),Items.make("salt")]
	s.body.asleep=true
	f.thief()
	t.test(not s.body.asleep and f.list.size()==1 and not s.has("pistol") and s.has("stick"),"a thief in the night")
	var z=f.list[0]
	f.wound(z,.3,Vector2.RIGHT,0.)
	t.test(s.piles.any(func(q):return Items.count(q.things,"pistol")==1),"struck, he drops it")
	f.clear()

func callers():
	go_to("loner",1)
	f.clear()
	stand(s.here())
	s.bag=[]
	for what in ["needy","trader","robbers"]:
		f.visit(what)
		var ok=f.list.size()>=1
		var z=f.list[0] if ok else {}
		if ok:
			var d=z.p.distance_to(s.here())
			by.play(g,8.)
			ok=not z.gone and z.p.distance_to(s.here())<d-5.
		t.test(ok,"a caller comes: "+what)
		for q in f.list.duplicate():f.vanish(q)

# The dead and the living.
func dead_ones():
	f.clear()
	var z=f.appear("t",0,"loner",s.here()+Vector2(12,0),null)
	z.who.brave=true
	z.who.arm="axe"
	s.undead.many=1.
	s.undead.list.clear()
	s.undead.survey(s.here())
	var u=s.undead.rise(z.p+Vector2(5,0),0,3)
	s.low=true
	for i in 60:
		by.play(g,.25)
		if u.hp<=0. or z.gone:break
	t.test(u.hp<=0. or z.gone or z.hp<1.4,"one of the dead and one of the living meet: %.2f %.2f"%[u.hp,z.hp])
	s.undead.list.clear()
	s.undead.many=0.
	s.low=false

func kept():
	f.clear()
	go_to("loner")
	var z=f.list[0]
	f.memory(z).trust=.55
	f.known=[["danger",Vector2(5,5),"Haydut"]]
	h.chart.use(g.atlas())
	t.test(h.chart.marks().any(func(m):return m[0]=="danger") and not h.chart.marks().any(func(m):return m[0]=="fire" and m[1].distance_to(z.home)<1.),"what he was told is on the map, their fire is not")
	var data=bytes_to_var(var_to_bytes(s.pack()))
	t.test(data.fires.all(func(q):return not q.has("camp")),"their fire is not his")
	var key=z.key
	s.unpack(data)
	t.test(f.met[key].trust==.55 and f.known.size()==1 and f.list.is_empty(),"what passed between them is kept")
	data.erase("folk")
	s.unpack(data)
	t.test(f.met.is_empty(),"an old life has met nobody")
	g.on_action("home")
	t.test(f.list.is_empty() and f.camps.is_empty(),"nobody is left in the menu")
