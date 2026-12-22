extends SceneTree
# Not a check: a trial of the balance. Someone with nothing but clothes follows a simple plan
# through the touch screen for the first 28 hours: knife, fire drill, fire, axe, a tree, a
# lean-to, wood for the night. Prints how the body fares. Up to a minute a run:
#   DAY=18 SEED=3 godot --headless --path . --script res://tests/night.gd
# DAY is the day of the year (0 summer, 8 autumn, 16 winter, 24 spring).
const Items=preload("res://life/items.gd")
const Forage=preload("res://life/forage.gd")
var fails=0
func test(ok,text):
	if not ok:print("  not: ",text)
func touch(h,id,p,down):
	var e=InputEventScreenTouch.new()
	e.index=id;e.position=p;e.pressed=down
	h._input(e)
func _init():go()
var g
var s
var h
var p
func note(text):
	var b=s.body
	print("%s  %-34s core %.1f thirst %.2f hunger %.0f tired %.2f health %.2f flu %.2f  mood %s around %s  walked %d m wounds %d"%[g.climate.clock(),text,b.core,b.water,b.food,b.tired,b.health,b.flu,"p%.1f s%.2f c%.2f m%.2f"%[s.mind.panic,s.mind.stress,s.mind.bored,s.mind.sad],str(s.around()),p.walked,b.wounds.size()])
var found=null
func drink():
	if s.body.water<.8 or s.over!="":return
	if found==null:
		for f in s.forage.near:
			if f[0]==Forage.SPRING:found=f[1]
	if found==null:
		var q=g.walker.hero.p
		for i in 14:
			p.walk_to(g,q+Vector2.from_angle(i*.9)*(12.+i*7.))
			for f in s.forage.near:
				if f[0]==Forage.SPRING:found=f[1]
			if found!=null:break
		print("   spring ",found," ",g.climate.clock()," hint: ",s.goal())
	if found==null:return
	p.walk_to(g,found+Vector2(.8,.3));p.play(g,.1)
	for i in 5:
		if s.body.water<.1 or not p.take_offer(g,h,"drink"):break
func want(kind,n):
	drink()
	return p.fetch(g,h,kind,n)
func go():
	root.size=Vector2i(896,414)
	g=load("res://coast.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.set_process(false)
	await process_frame
	s=g.life
	h=g.hud
	s.file=""
	s.dice.seed=int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 3
	g.on_action("life")
	var day=float(OS.get_environment("DAY")) if OS.has_environment("DAY") else 2.
	s.time=day-.5
	s.lives=1
	s.over="x"
	g.start_life(true)
	g.scene.update(s.at,200.)
	p=load("res://tests/life.gd").new(self)
	p.play(g,.5)
	var end=floorf(s.time)+1.5
	note("wakes "+g.climate.date()+" "+str(s.body.worn.keys().size())+" clothes")
	while s.works.power("knife")<=0. and s.over=="":
		want(Forage.STONE,1)
		if not want(Forage.FLINT,1):break
		p.make(g,h,"Taş bıçak")
	note("knife")
	want(Forage.GRASS,8)
	p.make(g,h,"Ot ipi")
	p.practise(g,h)
	note("practised")
	want(Forage.STICK,5)
	p.make(g,h,"Ateş çubuğu")
	note("fire drill")
	var tries=0
	while s.fires.list.is_empty() and tries<25 and s.over=="":
		tries+=1
		if s.spark()=="":
			want(Forage.GRASS,4);p.make(g,h,"Ot ipi");want(Forage.STICK,5);p.make(g,h,"Ateş çubuğu")
		want(Forage.STICK,3);want(Forage.GRASS,2)
		p.make(g,h,"Ateş yak")
	note("fire after %d tries"%tries)
	if s.fires.list.is_empty():quit();return
	var fire=s.fires.list[0].p
	feed(fire,3.)
	# The axe.
	want(Forage.FLINT,1);want(Forage.STONE,1);want(Forage.GRASS,6);p.make(g,h,"Ot ipi");p.make(g,h,"Ot ipi");want(Forage.STICK,1)
	p.make(g,h,"Taş balta")
	note("axe %s"%s.works.power("axe"))
	feed(fire,3.)
	# One tree near the fire.
	if s.works.power("axe")>0.:
		var tree=near_tree(fire,0)
		if not tree.is_empty():
			p.walk_to(g,tree[2][0]+Vector2(.6,.5));p.play(g,.2)
			p.take_offer(g,h,"fell");p.play(g,4.)
			var e=g.scene.chunks[tree[0]]
			for i in e.down:
				if e.down[i].node!=null:
					p.walk_to(g,e.down[i].from.lerp(e.down[i].to,.5)+Vector2(.5,.4))
					p.take_offer(g,h,"limb")
					break
			note("tree cut up, %d heaps"%s.piles.size())
	# Logs to the fire.
	for q in s.piles.duplicate():
		while Items.count(q.things,"log")>0:
			p.walk_to(g,q.p+Vector2(.5,.3))
			if not p.take_offer(g,h,"haul"):break
			p.take_offer(g,h,"haul")
			p.walk_to(g,fire+Vector2(1.5,.8))
			s.put_down_logs()
			if q.p.distance_to(fire)<3.:break
	feed(fire,3.)
	# What is not needed now lies by the fire, as anybody would leave it.
	p.walk_to(g,fire+Vector2(1.5,.8))
	for i in s.bag.duplicate():
		if i.id in ["club","stone_hammer","stone","flint"]:s.drop(i)
	# The lean-to.
	want(Forage.GRASS,3);p.make(g,h,"Ot ipi");want(Forage.STICK,9)
	p.walk_to(g,fire+Vector2(1.6,1.))
	p.make(g,h,"Eğreti barınak")
	note("lean-to %d"%s.shelters.list.size())
	if not s.shelters.list.is_empty():
		for turn in 4:
			if s.shelters.list[0].cover>.95:break
			while Items.weight(s.bag)<5. and s.over=="":
				var tree=near_tree(s.shelters.list[0].p,-1)
				if tree.is_empty():break
				p.walk_to(g,tree[2][0]+Vector2(.6,.5));p.play(g,.1)
				if not p.take_offer(g,h,"strip"):break
			p.walk_to(g,s.Shelter.place(s.shelters.list[0],Vector2(1.7,.9)));p.play(g,.2)
			p.take_offer(g,h,"roof")
			feed(fire,3.)
		note("roof %.2f"%s.shelters.list[0].cover)
	drink()
	# Wood for the night, then rest by the fire until it is time to sleep.
	want(Forage.STICK,12)
	feed(fire,8.5)
	note("evening, wood %.1f"%s.fires.list[0].wood)
	print("   carries ",", ".join(s.bag.map(func(i):return Items.label(i)))," of ",s.room()," kg, lit ",s.fires.list[0].lit)
	var low=99.
	var guard=0
	while s.time<end and s.over=="" and guard<4000:
		guard+=1
		if s.in_lean() or s.body.asleep or s.resting:p.play(g,1.)
		else:
			feed(fire,7.)
			p.walk_to(g,fire+Vector2(1.2,.9))
			if not s.shelters.list.is_empty():s.crawl_in(0)
			p.play(g,.1)
			if s.body.tired>.55 or g.climate.sun<0.:
				s.start("sleep");p.wait_done(g);p.play(g,.1)
			if not s.body.asleep:s.start("rest");p.wait_done(g)
			p.play(g,.5)
		low=minf(low,s.body.core)
		if guard%240==0:note("asleep" if s.body.asleep else "waits")
		if not s.body.asleep and s.fires.list.size()>0 and s.fires.list[0].wood<2.5 and s.resting:s.stop();s.step_out()
	note("END %s, lowest core %.1f %s"%[s.over if s.over!="" else "alive",low,str(s.notes.slice(-3))])
	quit()
func near_tree(at,kind):
	var best=[]
	var least=40.
	for k in g.scene.chunks:
		var e=g.scene.chunks[k]
		for i in e.trees.size():
			var t=e.trees[i]
			if e.down.has(i) or (kind>=0 and t[5]!=kind) or t[5]==2 or (kind<0 and (not s.works.leafy(t) or s.works.strips_left([k,i,t])<=0)):continue
			var d=t[0].distance_to(at)
			if d>4. and d<least:least=d;best=[k,i,t]
	return best
func feed(fire,upto):
	if s.fires.list.is_empty() or s.over!="":return
	var f=s.fires.list[0]
	var n=0
	while f.wood<upto and n<12 and s.over=="":
		n+=1
		var from_heap=false
		for q in s.piles:
			if Items.count(q.things,"log")>0 and f.lit and f.heat>.45 and q.p.distance_to(fire)<4. and f.wood<4.5:
				p.walk_to(g,q.p+Vector2(.5,.3))
				if p.take_offer(g,h,"haul"):from_heap=true
				break
		if not from_heap and Items.count(s.bag,"stick")<1:want(Forage.STICK,6)
		if Items.count(s.bag,"stick")+Items.count(s.bag,"log")<1:break
		p.walk_to(g,fire+Vector2(1.1,.6));p.play(g,.1)
		if not f.lit and f.wood>.05:
			if not p.take_offer(g,h,"relight"):break
		if not p.take_offer(g,h,"feed"):break
