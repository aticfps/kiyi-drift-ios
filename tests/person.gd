extends RefCounted
# Checks of who one is (PART=person): trades, traits, difficulty, the page before a new life,
# and the first steps.
const L=preload("res://world/land.gd")
const Person=preload("res://life/person.gd")
const Maker=preload("res://life/maker.gd")
const Items=preload("res://life/items.gd")
const Body=preload("res://life/body.gd")
const Skills=preload("res://life/skills.gd")
const Loot=preload("res://life/loot.gd")
const FILE:="user://check_person.save"
var t
var by
var g
var h
var s

func _init(to):
	t=to
	by=load("res://tests/life.gd").new(to)

func run(tree:SceneTree):
	tables()
	choices()
	bodies()
	places()
	await played(tree)

func tables():
	var known=Skills.new().WHAT
	var good=true
	for id in Person.JOBS:
		var j=Person.JOBS[id]
		for k in j[1]:good=good and known.has(k) and j[1][k]<=5
		for slot in j[3]:good=good and Items.DEF.get(j[3][slot][0],{}).get("slot","")==slot
	t.test(good and Person.JOBS.size()==12,"twelve trades teach known skills and wear known clothes")
	var pairs=true
	for id in Person.TRAITS:
		var o=Person.TRAITS[Person.TRAITS[id][4]]
		pairs=pairs and o[4]==id and signi(o[1])==-signi(Person.TRAITS[id][1])
	t.test(pairs and Maker.traits().size()==Person.TRAITS.size(),"every good trait has its bad one: %d"%Person.TRAITS.size())

func choices():
	var p=Person.new()
	p.add_up()
	t.test(p.points()==6 and p.k("carry")==1. and p.coat()==0. and p.level()==1,"without a choice an ordinary person in an ordinary world")
	t.test(p.toggle("strong") and not p.toggle("weak") and p.points()==2 and not p.toggle("runner"),"traits cost points and exclude their opposite")
	t.test(p.toggle("timid") and p.toggle("runner") and p.points()==1 and not p.toggle("timid"),"what gave points stays while they are spent")
	p.choose("police")
	t.test(p.points()==2 and p.traits==["timid"],"a dearer trade lets the traits bought last go: %s"%[p.traits])
	p.rules=Person.LEVELS[2][1].duplicate()
	p.add_up()
	var q=Person.new()
	q.unpack(bytes_to_var(var_to_bytes(p.pack())))
	t.test(q.job=="police" and q.traits==p.traits and q.level()==2 and q.sums==p.sums,"kept and read again")
	q.unpack({"job":"king","traits":["wings","keen"]})
	t.test(q.job=="none" and q.traits==["keen"] and q.level()==1,"unknown words are left out")

func after(traits:Array,rules:={})->Dictionary:
	var p=Person.new()
	p.traits=traits
	p.rules.merge(rules,true)
	p.add_up()
	var b=by.person(["tee","jeans","sneakers"])
	p.shape(b)
	var out=by.endure(b,1.5,10.,110.,false)
	out.body=b
	return out

func bodies():
	var plain=after([]).body
	var less=after(["frugal","wakeful"]).body
	var more=after(["greedy","sleepy"]).body
	t.test(less.food<plain.food and plain.food<more.food and less.tired<plain.tired and plain.tired<more.tired,"hunger %d %d %d kcal, tiredness %.2f %.2f %.2f"%[less.food,plain.food,more.food,less.tired,plain.tired,more.tired])
	var fast=after([],{"needs":2}).body
	t.test(fast.water>plain.water*1.1,"in a hard world thirst comes sooner")
	var warm=after(["warm"]).body
	var chilly=after(["chilly"]).body
	t.test(absf(warm.warmth()-plain.warmth()-.3)<.01 and absf(plain.warmth()-chilly.warmth()-.22)<.01,"used to the cold, or feeling it")

func places():
	var easy=Person.new()
	easy.rules.goods=2
	easy.add_up()
	var hard=Person.new()
	hard.rules.goods=0
	hard.add_up()
	var sum=[0.,0.,0.]
	var same=true
	for i in 160:
		var p=Vector2(i*37.,i*11.)
		var kind=["fridge","shelf","cupboard"][i%3]
		var a=[]
		for who in [hard,null,easy]:
			var got=Loot.box(kind,"kitchen","home",p,0,1.5) if Loot.BOX.has(kind) else []
			a.append(got if who==null else who.portion(got,p,0))
		for k in 3:
			for it in a[k]:sum[k]+=it.n
		var again=Loot.box(kind,"kitchen","home",p,0,1.5) if Loot.BOX.has(kind) else []
		same=same and str(hard.portion(again,p,0))==str(a[0])
	t.test(same and sum[0]<sum[1]*.75 and sum[0]>sum[1]*.4 and sum[2]>sum[1]*1.05,"cupboards hold %d, %d, %d things"%sum)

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
	for name in [FILE,FILE+".old"]:DirAccess.remove_absolute(name)
	s.file=FILE
	s.dice.seed=3
	g.on_action("home")
	page()
	begun()
	steps()
	kept()
	for name in [FILE,FILE+".old"]:DirAccess.remove_absolute(name)
	print("Played persons ",Time.get_ticks_msec()-t0," ms")
	g.hud=null
	g.queue_free()
	await tree.process_frame

func press(p:Vector2):
	by.press(h,9,p)

func page():
	var m=h.maker
	press(h.menu_rect(0).get_center())
	t.test(h.mode=="maker" and g.paused and not s.on and g.walker.visible and not g.car.visible,"the page shows the person in the place of the car")
	# Nothing lies over anything else, everything is on the screen and big enough for a finger.
	t.test(m.tab=="world" and m.fresh and m.pad.code>=100000000,"and first a world of its own, by lot")
	m.pad.choose(L.HOME)
	press(m.tab_box(1).get_center())
	var free=true
	var screen=Rect2(Vector2.ZERO,h.size)
	var all={"world":range(4).map(m.pad.button)+[m.pad.field(),m.pad.map_box()],"job":range(12).map(m.job_box),"trait":range(22).map(m.trait_box),"rule":range(3).map(m.level_box)+[m.teach_box()],"look":[]}
	var r=0
	for rule in Person.RULES:
		var n=Person.RULES[rule][1].size()
		for i in n:all.rule.append(m.rule_box(r,i,n))
		r+=1
	r=0
	for row in m.rows():
		for i in row[1].size():all.look.append(m.swatch(r,i))
		r+=1
	for tab in all:
		var boxes=all[tab]+range(5).map(m.tab_box)+[m.back_box(),m.go_box(),m.dice_box()]
		for i in boxes.size():
			free=free and screen.encloses(boxes[i]) and boxes[i].size.y>=32.
			for k in i:free=free and not boxes[i].intersects(boxes[k])
	t.test(free,"its fields lie side by side on the screen")
	press(m.job_box(1).get_center())
	t.test(s.person.job=="lumber" and g.walker.worn.top.col.is_equal_approx(Color("8b3f33")),"a lumberjack in a red shirt")
	press(m.tab_box(2).get_center())
	press(m.trait_box(m.traits().find("timid")).get_center())
	press(m.trait_box(m.traits().find("strong")).get_center())
	t.test(s.person.traits==["timid","strong"] and s.person.points()==0,"traits by touch")
	press(m.tab_box(3).get_center())
	press(m.swatch(0,3).get_center())
	press(m.swatch(2,1).get_center())
	t.test(g.walker.figure.tone.is_equal_approx(Color(Person.SKINS[3])) and g.walker.figure.long,"skin and hair show at once")
	press(m.tab_box(4).get_center())
	press(m.level_box(0).get_center())
	t.test(s.person.level()==0 and is_equal_approx(s.person.k("dead"),.5),"an easy world")
	press(m.rule_box(0,0,4).get_center())
	t.test(s.person.level()==-1 and s.person.k("dead")==0.,"without the dead")
	m.teach=true
	press(m.teach_box().get_center())
	t.test(not m.teach,"the first steps can be switched off")
	press(m.teach_box().get_center())
	# The dice always end with somebody possible.
	var was=s.person.pack().duplicate(true)
	var fair=true
	for i in 60:
		press(m.dice_box().get_center())
		fair=fair and s.person.points()>=0 and not s.person.traits.any(func(x):return s.person.traits.has(Person.TRAITS[x][4]))
	t.test(fair,"the dice make possible people")
	s.person.unpack(was)
	press(m.back_box().get_center())
	t.test(h.mode=="home" and g.car.visible and not g.walker.visible and g.walker.worn.has("coat"),"and back to the menu")
	press(h.menu_rect(0).get_center())
	m.pad.choose(L.HOME)
	s.person.unpack(was)

func begun():
	# In the bare woods; the night of the broadcast is in tests/arrival.gd.
	h.maker.tale=false
	press(h.maker.go_box().get_center())
	t.test(s.on and h.mode=="foot" and s.lives==1 and s.bag.is_empty(),"a life begins with empty hands")
	t.test(s.skills.level("wood")==4 and s.skills.level("build")==1 and s.skills.level("hunt")==0,"what the trade taught is there")
	t.test(s.body.worn.top.id=="shirt" and s.body.worn.feet.id=="boots" and s.body.worn.legs!=null,"dressed as he was")
	t.test(is_equal_approx(s.room(),Items.POCKETS*1.25) and is_equal_approx(s.skills.eager,1.6) and s.person.steady()==1.5,"strong, timid, and quick to learn in an easy world")
	s.undead.many=1.
	var any=0
	for x in 40:
		for y in 40:any+=s.undead.count(Vector2i(x,y))
	s.undead.many=0.
	t.test(any==0,"no dead anywhere, as he wished")
	var hours=s.skills.hours.get("farm",0.)
	s.skills.practise("farm",1.)
	t.test(is_equal_approx(s.skills.hours.farm-hours,1.6),"an hour counts for more")

func steps():
	var l=s.lesson
	t.test(l.at==0 and l.shown(),"the first step is shown")
	var all=l.steps()
	var fits=true
	for q in all:
		for line in l.halves(q[0]):fits=fits and h.font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,9).x<280.
	t.test(fits,"each fits into its two lines")
	l.step(2.)
	t.test(l.at==0,"it waits until it was done")
	var home=g.walker.hero.p
	g.walker.hero.p+=Vector2(5,0)
	l.step(.1)
	t.test(l.at==1,"walked")
	g.walker.going=4.
	l.step(2.)
	g.walker.going=0.
	s.bag.append(Items.make("stone"))
	l.step(2.)
	t.test(l.at==3,"ran and picked something up")
	press(h.life_screen.bag_button().get_center())
	l.step(2.)
	h.life_screen.open=""
	press(h.life_screen.make_button().get_center())
	l.step(2.)
	h.life_screen.open=""
	t.test(l.at==5,"opened the bag and the list of things to make")
	g.walker.hero.p=home

func kept():
	s.save()
	g.on_action("home")
	t.test(s.person.job=="none" and h.waiting!="","the menu forgets him, the file does not")
	press(h.menu_rect(0).get_center())
	t.test(h.mode=="foot" and s.person.job=="lumber" and s.person.traits==["timid","strong"] and s.lesson.at==5 and s.body.appetite==.75 and g.walker.figure.long,"he goes on as who he is")
	press(s.lesson.skip_box().get_center())
	t.test(s.lesson.at==-1,"the steps can be skipped")
	s.over="x"
	s.revive()
	t.test(s.person.job=="lumber" and s.body.appetite==.75 and s.skills.level("wood")==4,"after death still the same person")
	# A file from before there was a choice.
	var old=s.pack()
	old.erase("person")
	old.erase("lesson")
	s.unpack(old)
	t.test(s.person.job=="none" and s.lesson.at==-1 and s.room()<=Items.POCKETS*1.01,"an old life belongs to an ordinary person")
	g.on_action("home")
