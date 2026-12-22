extends RefCounted
# Checks of the survival mode, run by tests/check.gd (PART=life): the body, things and
# where they lie, the figure, and a short life played through the touch screen.
const L=preload("res://world/land.gd")
const Chunk=preload("res://world/chunk.gd")
const Climate=preload("res://world/climate.gd")
const Body=preload("res://life/body.gd")
const Items=preload("res://life/items.gd")
const Loot=preload("res://life/loot.gd")
const Forage=preload("res://life/forage.gd")
const Figure=preload("res://life/figure.gd")
const Motion=preload("res://life/motion.gd")
const Life=preload("res://life/life.gd")
const FILE:="user://check.save"
var t
var dt:=1./60.

func _init(to):
	t=to

func run(tree:SceneTree):
	var t0=Time.get_ticks_msec()
	body_tests()
	wound_tests()
	item_tests()
	figure_tests()
	place_tests()
	print("Body and place checks ",Time.get_ticks_msec()-t0," ms")
	await played(tree)

# --- The body ---------------------------------------------------------------------------

func person(ids:Array,seed:=5):
	var b=Body.new(seed)
	for id in ids:b.worn[Items.DEF[id].slot]=Items.make(id)
	return b

# Lives through the climate from a moment on: {"ill","well","die","faint": hours, "core"}.
func endure(b,from:float,hours:float,watts:float,fed:=true,helped:=Callable())->Dictionary:
	var c=Climate.new()
	c.jump(from)
	var out={"min":b.core}
	var h=0.
	while h<hours and b.dead=="":
		var e=Body.calm()
		e.air=c.air_at(225.)
		var share=c.snow_share(e.air)
		e.rain=c.storm*(1.-share)
		e.snow=c.storm*share
		e.wind=.2+.5*c.storm+.6*c.severe
		if helped.is_valid():helped.call(b,e,h)
		if fed:
			b.food=minf(b.food,500.)
			b.water=minf(b.water,.4)
			b.tired=minf(b.tired,.5)
		for v in b.tick(.05,e,watts):
			var name=v[0]+("_"+v[1] if v[0] in ["ill","well"] else "")
			if not out.has(name):out[name]=h
		out.min=minf(out.min,b.core)
		h+=.05
		c.advance(.05*150.)
	out.core=b.core
	return out

func body_tests():
	var bare=endure(person([]),20.75,12.,Body.STAND)
	print("Naked in a winter night: ",bare)
	t.test(bare.has("ill_flu") and bare.ill_flu<4. and bare.has("die") and bare.die<9.,"a winter night without clothes makes ill, then kills")
	var dressed=["sweater","parka","thermal","boots","beanie","gloves","scarf"]
	var saved=endure(person([]),20.75,60.,Body.REST,true,func(b,e,h):
		if h>3.4:
			e.fire=26.
			if b.worn.is_empty():
				for id in dressed:b.worn[Items.DEF[id].slot]=Items.make(id))
	print("The same with fire and dry clothes after 3.4 h: ",saved)
	t.test(saved.has("ill_flu") and saved.has("well_flu") and not saved.has("die") and saved.core>36.6,"fire and dry clothes bring them back")
	var warm=endure(person(dressed),20.75,14.,Body.STAND)
	t.test(warm.min>36. and not warm.has("ill_flu"),"winter clothes keep a person warm")
	var tee=endure(person(["tee","jeans","sneakers"]),3.4,30.,Body.STAND)
	t.test(tee.min>35.8 and not tee.has("die"),"a T-shirt is enough in summer")
	var walking=endure(person(["shirt","jacket","jeans","boots"]),10.4,6.,290.)
	var standing=endure(person(["shirt","jacket","jeans","boots"]),18.0,6.,Body.STAND)
	t.test(walking.min>=standing.min,"walking warms")
	var dry=endure(person(["tee","jeans","sneakers"]),3.4,90.,Body.STAND,false)
	print("Nothing to eat or drink in summer: ",dry)
	t.test(dry.has("faint") and dry.has("die") and dry.die>30. and dry.die<80.,"without water a person lasts two or three days")
	# Wet clothes hold no warmth and rain gets through what does not stop it.
	var a=person(["tee","jeans","sneakers"])
	var r=person(["tee","raincoat","jeans","rubber"])
	var e=Body.calm()
	e.rain=1.
	e.air=9.
	for i in 20:
		a.tick(.05,e,108.)
		r.tick(.05,e,108.)
	t.test(a.wetness()>.6 and r.wetness()<a.wetness()*.45 and a.warmth()<.25,"rain soaks a T-shirt, a raincoat keeps most of it out")
	e=Body.calm()
	e.fire=22.
	for i in 60:a.tick(.05,e,98.)
	t.test(a.wetness()<.1,"a fire dries clothes in a few hours")
	# Pneumonia grows out of a cold that is not looked after; antibiotics turn it.
	var ill=person(["tee","jeans","sneakers"])
	ill.flu=.88
	e=Body.calm()
	e.air=11.
	var got=-1.
	for i in 200:
		ill.food=300.
		ill.water=.2
		ill.tired=.2
		for v in ill.tick(.05,e,108.):
			if v[0]=="ill" and v[1]=="lungs":got=i*.05
		if got>=0.:break
	t.test(got>=0. and ill.lung_room()<.85,"a neglected cold becomes pneumonia")
	e.air=20.
	e.shelter=1.
	var over=-1.
	for i in 1400:
		ill.food=300.
		ill.water=.2
		ill.tired=.2
		if i%180==0:ill.dose("antibiotic")
		for v in ill.tick(.05,e,Body.REST):
			if v[0]=="well" and v[1]=="lungs":over=i*.05
	t.test(over>0. and ill.dead=="","antibiotics and rest in the warm cure it")
	# Breath: sprinting winds a person within a minute, rest brings it back.
	var fit=person([])
	var ran=0.
	while not fit.winded and ran<90.:
		fit.breathe(.1,true,true)
		ran+=.1
	var rested=0.
	while fit.winded and rested<60.:
		fit.breathe(.1,false,false)
		rested+=.1
	t.test(ran>20. and ran<60. and rested>2. and rested<20.,"running takes the breath for a while")
	# A saved body goes on exactly as the first one would have.
	var one=person(["tee","jeans","sneakers"],9)
	one.hurt("arm_l","deep",.6)
	one.gut.append([1.,.8])
	one.flu=.3
	for i in 40:one.tick(.05,Body.calm(),108.)
	var two=Body.new()
	two.unpack(bytes_to_var(var_to_bytes(one.pack())))
	for i in 200:
		one.tick(.05,Body.calm(),108.)
		two.tick(.05,Body.calm(),108.)
	t.test(var_to_str(one.pack())==var_to_str(two.pack()),"a saved body lives on unchanged")

func wound_tests():
	var ends=[]
	for cared in [false,true]:
		var b=person(["tee","jeans","sneakers"])
		b.hurt("leg_r","deep",.6)
		t.test(b.limp()>.5 and b.able()<.8,"a hurt leg limps") if not cared else null
		if cared:
			b.wash(b.needy("wash"))
			b.disinfect(b.needy("clean")) if b.needy("clean")>=0 else null
			b.wrap(b.needy("wrap"),true)
		var pus=-1.
		for i in 1400:
			b.food=300.
			b.water=.2
			b.tired=.2
			if cared and i%300==299 and b.needy("wrap")>=0:b.wrap(b.needy("wrap"),true)
			for v in b.tick(.05,Body.calm(),108.):
				if v[0]=="ill" and v[1]=="pus":pus=i*.05
			if b.dead!="":break
		ends.append([pus,b.dead,b.wounds.size()])
	print("A deep dirty cut left alone, then cleaned and bandaged: ",ends)
	t.test(ends[0][0]>5. and ends[0][1]!="","a dirty wound festers and kills")
	t.test(ends[1][0]<0. and ends[1][1]=="","a clean bandage prevents it")
	var b=person([])
	b.gut.append([1.,.85])
	var heaves=0
	for i in 500:
		b.food=300.
		b.water=minf(b.water,.9)
		b.tired=.2
		for v in b.tick(.05,Body.calm(),98.):
			if v[0]=="sick":heaves+=1
	t.test(heaves>=2 and b.poison==0. and b.dead=="","bad food comes up again and passes")
	var known=b.troubles().size()
	b.hurt("arm_l","cut",.4)
	b.water=2.
	var list=b.troubles()
	t.test(list.size()>known and list.all(func(q):return q.level>=1 and q.level<=4 and q.name!="" and q.why!="" and q.cure!=""),"every trouble says why and what helps")

# --- Things -----------------------------------------------------------------------------

func item_tests():
	var ok=true
	for id in Items.DEF:
		var d=Items.DEF[id]
		if not d.has("name") or d.get("kg",0.)<=0.:ok=false
		if d.has("slot") and (not d.slot in Items.SLOTS or not d.has("cut") or not d.has("col")):ok=false
		if d.has("empties") and not Items.DEF.has(d.empties):ok=false
	for w in Forage.WHAT:
		if w.item!="" and not Items.DEF.has(w.item):ok=false
	for k in Loot.PLACE:
		for id in Loot.PLACE[k][5]:
			if not Items.DEF.has(id):ok=false
	for id in Loot.HOME:
		if not Items.DEF.has(id):ok=false
	t.test(ok,"every thing named anywhere exists")
	var bag=[]
	Items.put(bag,Items.make("stick",3))
	Items.put(bag,Items.make("stick",2))
	Items.put(bag,Items.make("matches"))
	Items.put(bag,Items.make("matches"))
	t.test(bag.size()==3 and Items.count(bag,"stick")==5 and is_equal_approx(Items.weight(bag),5*.45+.04),"sticks lie together, matchboxes do not")
	t.test(Items.take(bag,"stick",4) and not Items.take(bag,"stick",2) and Items.count(bag,"stick")==1,"taking what is there")
	for i in 18:Items.use(bag,"matches")
	t.test(Items.count(bag,"matches")==1,"an empty matchbox is gone")
	var bread=Items.make("bread",1,{"born":0.})
	t.test([Items.rot(bread,1.),Items.rot(bread,3.),Items.rot(bread,9.)]==[0,1,2],"bread goes stale, then bad")
	var p=Vector2(812.3,-97.6)
	var a=Loot.roll("terrace",p,30.)
	t.test(var_to_str(a)==var_to_str(Loot.roll("terrace",p,30.)),"a house always holds the same things")
	var shut=0
	var sum=0
	for i in 400:
		var q=Vector2(i*7.,i*3.)
		if Loot.locked("terrace",q):shut+=1
		sum+=Loot.roll("terrace",q,30.).size()
	t.test(shut>120 and shut<240 and sum>600 and sum<1500,"about half the houses are locked, most hold a little")

# --- The figure -------------------------------------------------------------------------

func figure_tests():
	var holder=Node3D.new()
	var f=Figure.new()
	f.build(holder,Items.outfit(person(["sweater","parka","thermal","boots","beanie","gloves","scarf","bag"]).worn))
	var m=Motion.new(f)
	var ok=true
	var worst=0.
	for stance in ["","kneel","sit","lie","fall"]:
		for v in ([0.,.8,2.3,5.2] if stance=="" else [0.]):
			m.stance=stance
			m.speed=v
			m.snap()
			for i in 24:
				m.stride+=1./24.
				m.tick(.03)
				var low=INF
				var high=-INF
				for q in f.TOUCH:
					var y=f.place(q[0],q[1]).y
					low=minf(low,y)
					high=maxf(high,y)
				worst=maxf(worst,-low)
				if not is_finite(low) or low<-.03 or low>.13 or high>2.:ok=false
	t.test(ok,"whatever a person does, the lowest part is on the ground")
	# A heel stays where it came down while the body passes over it.
	m.stance=""
	m.speed=2.
	m.stride=0.
	m.snap()
	var slip=0.
	var before=INF
	for i in 11:
		m.stride=.06+i*.025
		m.tick(1./60.)
		var heel=f.place(f.FOOT_L,Vector3(-.09,.0,.04)).z-m.stride*Motion.stride_length(2.)
		if before!=INF:slip+=absf(heel-before)
		before=heel
	t.test(slip<.12,"feet do not skate (%.2f m in a step)"%slip)
	holder.free()

# --- Where things are -------------------------------------------------------------------

func far_from_people(p:Vector2)->float:
	var c=Vector2i(floori(p.x/L.CELL),floori(p.y/L.CELL))
	var best=9999.
	for dx in range(-1,2):
		for dy in range(-1,2):
			var n=L.node(c.x+dx,c.y+dy)
			if not n.is_empty():best=minf(best,p.distance_to(n.p)-(n.radius if n.size>0 else 0.))
			for e in L.edges_of(c.x+dx,c.y+dy):best=minf(best,L.polyline_distance(e.pts,p))
	return best

func place_tests():
	var near=9999.
	var woods=true
	for p in Life.SPOTS:
		near=minf(near,far_from_people(p))
		if L.sample(p)[3]<.5 or L.dist(p)<20.:woods=false
	print("Nearest road or town to a starting place: ",roundi(near)," m")
	t.test(near>550. and woods,"every life begins deep in the woods")
	# Around one of them there is enough for a fire, and water not too far.
	var at=Life.SPOTS[0]
	var key=Vector2i(floori(at.x/64.),floori(at.y/64.))
	var counts=[0,0,0,0,0,0,0]
	var free=true
	var same=true
	var most=0
	for dx in range(-1,2):
		for dy in range(-1,2):
			var c=Chunk.new()
			var data=c.build(key+Vector2i(dx,dy))
			most=maxi(most,data.finds.size())
			if dx==0 and dy==0:same=var_to_str(data.finds)==var_to_str(Forage.list(c))
			for f in data.finds:
				counts[f[0]]+=1
				if absf(f[5]-L.y(f[1]))>.01 or L.dist(f[1])<0.:free=false
	print("Within 100 m of it: ",counts)
	t.test(same and free,"finds follow from the seed and lie on dry ground")
	t.test(counts[Forage.STICK]>=20 and counts[Forage.GRASS]>=6 and most<=90,"sticks and dry grass for a fire are near")
	var springs=0
	for p in Life.SPOTS.slice(0,5):
		var wet=L.shore_distance(p)<330.
		var k=Vector2i(floori(p.x/64.),floori(p.y/64.))
		for ring in 5:
			if wet:break
			for dx in range(-ring,ring+1):
				for dy in range(-ring,ring+1):
					if wet or maxi(absi(dx),absi(dy))!=ring:continue
					var c=Chunk.new()
					for f in c.build(k+Vector2i(dx,dy)).finds:
						if f[0]==Forage.SPRING:wet=true
		if wet:springs+=1
	t.test(springs==5,"water within a few minutes' walk of a start")

# --- A short life through the touch screen ----------------------------------------------

func play(g,seconds:float):
	for i in int(seconds/dt):
		g._physics_process(dt)
		if i%2==0:g._process(dt*2.)

func press(h,id:int,p:Vector2):
	t.touch(h,id,p,true)
	t.touch(h,id,p,false)

# Taps the line of the open panel that shows this text, then a button under it.
func tap_line(h,text:String,button:="")->bool:
	var s=h.life_screen
	s.scroll=0.
	var y=s.panel().position.y+44
	for l in s.lines():
		if l.has("text") and l.text.begins_with(text):
			var over=y+l.h+60-s.panel().end.y
			if over>0.:s.scroll=over
			press(h,31,Vector2(s.panel().position.x+80,y-s.scroll+14))
			if button=="":return true
			for k in l.buttons.size():
				if l.buttons[k][0]==button:
					press(h,31,Vector2(s.panel().position.x+48+k*122+40,y-s.scroll+52))
					return true
			return false
		y+=l.h
	return false

func wait_done(g):
	var i=0
	while not g.life.doing.is_empty() and i<2000:
		g._physics_process(dt)
		i+=1

func played(tree:SceneTree):
	var t0=Time.get_ticks_msec()
	tree.root.size=Vector2i(896,414)
	var g=load("res://coast.tscn").instantiate()
	tree.root.add_child(g)
	g.set_physics_process(false)
	g.set_process(false)
	await tree.process_frame
	var h=g.hud
	var s=g.life
	t.test(s.file=="","checks do not touch the player's survivor")
	for name in [FILE,FILE+".old"]:DirAccess.remove_absolute(name)
	s.file=FILE
	s.dice.seed=4
	g.on_action("home")
	t.test(h.options()[0]==["life","HAYATTA KAL"] and h.waiting=="" and h.options().size()==3,"menu: survive, free, snow")
	var date=g.kept_time
	press(h,9,h.menu_rect(0).get_center())
	t.test(s.on and h.mode=="foot" and not g.paused and g.walker.active and not g.car.visible and not g.walker.has_car,"a life begins on foot without a car")
	t.test(s.at in Life.SPOTS and absf(g.climate.time-Life.START)<.01 and L.sample(s.at)[3]>.5,"in the woods on a summer morning")
	play(g,.5)
	t.test(not s.forage.near.is_empty() and s.forage.plants[0].visible_instance_count>0,"things lie about")
	# Walking with the stick; running needs the finger beyond the ring.
	var from=g.walker.hero.p
	var centre=Vector2(136,h.size.y-91)
	t.touch(h,5,centre,true)
	t.drag(h,5,centre+Vector2(46,0))
	t.test(h.stick.x>.95 and not h.sprint,"the ring walks")
	play(g,2.)
	var walked=g.walker.hero.p.distance_to(from)
	t.drag(h,5,centre+Vector2(74,0))
	t.test(h.sprint,"beyond the ring runs")
	var breath=s.body.breath
	play(g,2.)
	t.touch(h,5,Vector2.ZERO,false)
	t.test(walked>1.5 and walked<5.4 and s.body.breath<breath-.03,"walking is slow, running costs breath")
	play(g,.5)
	# Gather enough for a fire, one tap each.
	var taps=0
	while taps<30 and (Items.count(s.bag,"stick")<5 or s.kindling()==""):
		taps+=1
		var want=Forage.GRASS if s.kindling()=="" and Items.count(s.bag,"stick")>=5 else Forage.STICK
		var best=null
		for f in s.forage.near:
			if f[0]==want and (best==null or f[1].distance_to(g.walker.hero.p)<best[1].distance_to(g.walker.hero.p)):best=f
		if best==null:
			# None in sight: walk on.
			g.walker.hero.p=g.walker.safe(g.walker.hero.p+Vector2(22,9))
			g.view_on_foot(0.,true)
			g.scene.update(g.walker.hero.p,70.)
			play(g,.3)
			continue
		g.walker.hero.p=g.walker.safe(best[1]+Vector2(.4,.2))
		play(g,.2)
		var k=-1
		for i in s.offers.size():
			if s.offers[i].do=="pick" and s.offers[i].arg[0]==want:k=i
		if k<0:continue
		press(h,9,h.life_screen.main_button() if k==0 else h.life_screen.side_button(k-1).get_center())
		wait_done(g)
		play(g,.15)
	print("Gathered in ",taps," taps: ",s.bag)
	t.test(Items.count(s.bag,"stick")>=5 and s.kindling()!="" and not s.forage.taken.is_empty(),"gathering sticks and kindling")
	var picked=s.forage.taken.keys()[0]
	var number=s.forage.taken[picked].keys()[0]
	t.test(not s.forage.near.any(func(f):return f[5]==picked and f[6]==number),"what was picked is gone")
	# The fire, from the panel of things to make.
	press(h,9,h.life_screen.make_button().get_center())
	t.test(h.life_screen.open=="make","the panel opens")
	for tries in 12:
		if h.life_screen.open=="":press(h,9,h.life_screen.make_button().get_center())
		tap_line(h,"Ateş yak")
		if g.walker.motion.stance!="kneel" and s.fires.list.is_empty():continue
		wait_done(g)
		play(g,.1)
		if not s.fires.list.is_empty():break
	t.test(s.fires.list.size()==1 and s.fires.list[0].lit,"a fire is lit")
	play(g,30.)
	var hot=s.fires.warmth(s.here())
	t.test(hot>4. and s.fires.warmth(s.here()+Vector2(12,0))==0.,"it warms close by only")
	t.test(g.walker.inside(s.fires.list[0].p,.3),"nobody walks through it")
	var day=g.climate.time
	g.climate.jump(floorf(day)+1.03)
	g.paint()
	var spark=g.lights.glow_at[g.lights.FIRES]
	var far=g.walker.hero.p+(g.walker.hero.p-s.fires.list[0].p).normalized()*2.5
	t.test(spark.w>.5 and g.lights.dark>.9,"its light reaches the ground at night")
	var row=(3)*g.lights.BINS
	var stopped=0
	for i in g.lights.BINS:
		if g.lights.stops[row+i]<9.:stopped+=1
	t.test(stopped>0 and stopped<g.lights.BINS,"trunks and people throw shadows from it")
	g.climate.jump(day)
	s.time=day
	# Rain puts it out in the end; wood keeps it going.
	var fires=s.fires
	var keep=fires.list[0].duplicate()
	for i in 200:fires.burn(.02,0.,0.)
	t.test(not fires.list[0].lit and fires.warmth(s.here())<hot,"without wood it goes out")
	fires.list[0].merge(keep,true)
	fires.list[0].wood=9.
	for i in 60:fires.burn(.02,1.,.5)
	t.test(fires.list[0].damp>.7 and fires.list[0].heat<.5,"heavy rain beats it down")
	fires.list[0].merge(keep,true)
	bag_tests(g,h)
	sleep_tests(g,h)
	house_tests(g,h)
	save_tests(g,h,date)
	for name in [FILE,FILE+".old",FILE+".new"]:DirAccess.remove_absolute(name)
	print("Played life ",Time.get_ticks_msec()-t0," ms")
	g.hud=null
	g.queue_free()
	await tree.process_frame

func bag_tests(g,h):
	var s=g.life
	var u=h.life_screen
	s.bag=[Items.make("matches"),Items.make("sweater"),Items.make("beans",2),{"id":"dirty_water","n":1,"full":1.},Items.make("rag",2),Items.make("cologne")]
	press(h,9,u.bag_button().get_center())
	t.test(u.open=="bag" and u.lines().size()>=10,"the bag shows what is worn and carried")
	tap_line(h,"Yün kazak","GİY")
	wait_done(g)
	t.test(s.body.worn.top.id=="sweater" and s.has("tee") and g.walker.worn.top.cut=="sweater","putting on a sweater takes the T-shirt off, and it shows")
	s.body.food=900.
	if u.open=="":press(h,9,u.bag_button().get_center())
	tap_line(h,"Kuru fasulye","YE")
	wait_done(g)
	t.test(absf(s.body.food-470.)<40. and Items.count(s.bag,"beans")==1,"eating fills")
	s.body.water=.5
	if u.open=="":press(h,9,u.bag_button().get_center())
	tap_line(h,"Dere suyu","İÇ")
	wait_done(g)
	t.test(s.body.water<0. and absf(s.find("dirty_water").full-.2)<.05,"drinking from a bottle leaves the rest in it")
	var before=Items.weight(s.bag)
	if u.open=="":press(h,9,u.bag_button().get_center())
	tap_line(h,"Tişört","BIRAK")
	t.test(not s.has("tee") and s.piles.size()==1 and Items.weight(s.bag)<before and s.heaps.size()==1,"what is dropped lies on the ground")
	u.close()
	play(g,.3)
	var k=-1
	for i in s.offers.size():
		if s.offers[i].do=="look":k=i
	t.test(k>=0,"and can be looked through")
	if k>=0:
		press(h,9,u.main_button() if k==0 else u.side_button(k-1).get_center())
		press(h,9,Vector2(u.panel().end.x-120,u.panel().position.y+20))
	t.test(s.has("tee") and s.piles.is_empty() and u.open=="","taking everything empties the heap")
	# Too much to carry.
	s.bag=[Items.make("stick",15)]
	t.test(not s.gain(Items.make("pot")) and s.load_share()>.9,"pockets only hold so much")
	s.body.worn.back=Items.make("pack")
	t.test(s.gain(Items.make("pot")) and s.load_share()==0.,"a rucksack holds more")
	s.body.worn.erase("back")
	# A wound is tended from the body's own panel.
	s.bag=[Items.make("bandage",1),Items.make("cologne")]
	s.body.hurt("leg_l","deep",.6)
	play(g,.2)
	press(h,9,u.sign_at(0).get_center())
	t.test(u.open=="body" and u.lines().any(func(l):return l.has("care") and l.care.size()==2),"signs open the body's panel with what can be done")
	s.start("clean")
	wait_done(g)
	s.start("wrap")
	wait_done(g)
	t.test(s.body.wounds[0].band==1 and s.body.wounds[0].dirt<.01 and not s.has("bandage"),"cologne and a bandage")
	u.close()
	s.body.wounds.clear()

func sleep_tests(g,h):
	var s=g.life
	s.bag=[Items.make("matches")]
	s.body.tired=.1
	s.start("sleep")
	t.test(not s.body.asleep,"nobody sleeps who is not tired")
	s.body.tired=.9
	s.body.food=300.
	s.body.water=.3
	s.fires.list[0].wood=9.
	s.start("sleep")
	var day=g.climate.time
	var secs=0.
	while s.body.asleep and secs<60.:
		g._physics_process(dt)
		secs+=dt
	var hours=(g.climate.time-day)*24.
	print("Slept ",snappedf(hours,.1)," h in ",snappedf(secs,.1)," s, tired ",snappedf(s.body.tired,.01),", pace ",s.haste," ",s.notes)
	t.test(hours>4.5 and hours<13. and secs<40. and s.body.tired<.1 and s.haste==1.,"a night passes in half a minute and rests")
	s.body.tired=1.
	s.start("sleep")
	play(g,2.)
	press(h,9,h.life_screen.wake_button().get_center())
	t.test(not s.body.asleep and g.walker.motion.stance=="","waking by hand")
	s.start("rest")
	day=g.climate.time
	play(g,3.)
	t.test((g.climate.time-day)*3600.>25. and g.walker.motion.stance=="sit","resting lets time run")
	h.stick=Vector2(0,1)
	play(g,.3)
	h.stick=Vector2.ZERO
	t.test(not s.resting and s.haste==1.,"walking ends it")

func house_tests(g,h):
	var s=g.life
	var u=h.life_screen
	# The nearest settlement, one house of it.
	var town=L.nearest_node(Vector2(2715,560))
	g.walker.hero.p=town.p
	g.view_on_foot(0.,true)
	g.scene.update(town.p,90.)
	g.scene.finish()
	var kinds={}
	var house=[]
	for k in g.scene.chunks:
		for q in g.scene.chunks[k].places:
			kinds[q[0]]=true
			if house.is_empty() and q[0] in ["villa","terrace","inn","flats","apartments","BAKKAL"] and Loot.locked(q[0],q[1]):house=q
	print("Places to search: ",kinds.keys())
	t.test(kinds.size()>=6 and kinds.has("car") and not house.is_empty(),"houses, shops and cars can be searched")
	var side=house[2][0]
	for d in house[2]:
		if d.y>side.y:side=d
	g.walker.hero.p=g.walker.safe(Vector2(side.x,side.y+side.z+.45))
	g.view_on_foot(0.,true)
	play(g,.3)
	var force=-1
	for i in s.offers.size():
		if s.offers[i].do=="force":force=i
	t.test(force>=0,"a locked door has to be forced")
	if force<0:return
	u.do_offer(force)
	wait_done(g)
	var key=Life.key_of(house)
	t.test(s.searched.has(key),"it gives way")
	u.close()
	play(g,.2)
	for i in s.offers.size():
		if s.offers[i].do=="in":
			u.do_offer(i)
			break
	t.test(s.hidden() and not g.walker.hero.body.visible,"inside")
	g.weather.rain=1.
	var e=s.around()
	t.test(e.shelter==1. and s.bed()>.8,"a roof and a bed")
	g.weather.rain=0.
	play(g,.2)
	press(h,9,u.main_button())
	t.test(not s.hidden() and g.walker.hero.body.visible and not g.walker.inside(g.walker.hero.p,.3),"and out again")

func save_tests(g,h,date:float):
	var s=g.life
	var u=h.life_screen
	s.bag=[Items.make("matches"),Items.make("stick",2)]
	press(h,9,Vector2(83,43))
	t.test(g.paused and h.mode=="pause" and h.options().size()==2 and h.at(h.skip_rect(0).get_center())=="","the pause screen of a life cannot skip time")
	var kept=var_to_str(s.pack())
	press(h,9,h.menu_rect(1).get_center())
	t.test(h.mode=="home" and not s.on and h.waiting!="" and h.options()[0][1].begins_with("DEVAM") and s.fires.nodes.is_empty(),"the menu offers to go on")
	t.test(absf(g.kept_time-date)<.01 and g.kept_felled!=s.felled or g.kept_felled.is_empty(),"the free drive keeps its own date and trees")
	press(h,9,h.menu_rect(1).get_center())
	t.test(h.mode=="drive" and g.car.visible and not s.on and g.life.haste==1.,"the free drive has its car")
	press(h,9,Vector2(83,43))
	press(h,9,h.menu_rect(2).get_center())
	press(h,9,h.menu_rect(0).get_center())
	t.test(var_to_str(s.pack())==kept,"a life goes on exactly where it stopped")
	# A broken file falls back to the one before.
	s.save()
	var f=FileAccess.open(FILE,FileAccess.WRITE)
	f.store_string("damaged beyond reading")
	f.close()
	t.test(not s.read().is_empty() and s.read().lives==1,"a damaged save falls back to the one before")
	s.save()
	# The end, and someone new in the same world.
	var where=g.walker.hero.p
	s.body.core=26.
	s.body.health=.0005
	play(g,1.)
	t.test(s.over=="Donma" and s.piles.size()==1 and s.piles[0].has("who") and g.walker.motion.stance=="fall","dying leaves the body and its things")
	play(g,2.)
	g.paint()
	press(h,9,u.end_button(0).get_center())
	t.test(s.over=="" and s.lives==2 and s.body.dead=="" and s.piles[0].p.distance_to(where)<1. and not s.searched.is_empty(),"someone new wakes in the same world")
	t.test(s.time>1. and absf(fposmod(s.time,1.)-Life.START)<.01 and g.walker.hero.p.distance_to(where)>100.,"on another morning, somewhere else")
	# Giving up the living one is asked twice.
	press(h,9,Vector2(83,43))
	press(h,9,h.menu_rect(1).get_center())
	press(h,9,h.anew_rect().get_center())
	t.test(h.mode=="home" and h.sure,"starting over asks first")
	press(h,9,h.anew_rect().get_center())
	t.test(s.on and s.lives==3 and s.piles.size()==2,"and then does it")
	# Winter clothes for who begins in winter.
	s.time=19.5
	g.climate.jump(19.5)
	s.over="x"
	s.create()
	t.test(s.body.warmth()>1.8,"who wakes in winter is dressed for it")
	g.on_action("home")
