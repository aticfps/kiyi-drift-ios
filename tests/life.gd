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
const Plans=preload("res://world/plans.gd")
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
	load("res://tests/cars.gd").parts(t)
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
	for p in L.camps:
		near=minf(near,far_from_people(p))
		if L.sample(p)[3]<.5 or L.dist(p)<20.:woods=false
	print("Nearest road or town to a starting place: ",roundi(near)," m")
	t.test(near>550. and woods,"every life begins deep in the woods")
	# Around one of them there is enough for a fire, and water not too far.
	var at=L.camps[0]
	var key=Vector2i(floori(at.x/64.),floori(at.y/64.))
	var counts=[]
	counts.resize(Forage.WHAT.size())
	counts.fill(0)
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
	t.test(counts[Forage.STICK]>=20 and counts[Forage.GRASS]>=6 and counts[Forage.STONE]>=6 and counts[Forage.FLINT]>=2 and most<=100,"sticks, dry grass, stones and flint are near")
	var springs=0
	for p in L.camps.slice(0,5):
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

# Walks there: the clock and the body pay for the way, the trees in between do not matter.
var walked:=0.
func walk_to(g,p:Vector2):
	var s=g.life
	var far=g.walker.hero.p.distance_to(p)
	walked+=far
	var secs=far/1.9
	while secs>0.:
		var part=minf(secs,1.)
		g.climate.advance(part)
		s.time=g.climate.time
		g.walker.going=2.1
		s.live(part/s.HOUR)
		secs-=part
	g.walker.hero.p=g.walker.safe(p)
	g.view_on_foot(0.,true)
	g.scene.update(g.walker.hero.p,70.)
	play(g,.2)

# Finds and picks things of one kind until so many are in the bag.
func fetch(g,h,kind:int,n:int)->bool:
	var s=g.life
	var id=Forage.WHAT[kind].item
	var way=Vector2(23,9)
	for tries in 120:
		if Items.count(s.bag,id)>=n:return true
		var best=null
		for f in s.forage.near:
			if f[0]==kind and (best==null or f[1].distance_to(g.walker.hero.p)<best[1].distance_to(g.walker.hero.p)):best=f
		if best==null:
			# None in sight: walk on, in a widening curve.
			walk_to(g,g.walker.hero.p+way)
			way=way.rotated(.35)
			continue
		walk_to(g,best[1]+Vector2(.4,.2))
		var k=find_offer(s,"pick",kind)
		if k<0:continue
		press(h,9,h.life_screen.main_button() if k==0 else h.life_screen.side_button(k-1).get_center())
		wait_done(g)
	return false

func find_offer(s,what:String,kind:=-1)->int:
	s.offers=s.find_offers()
	for i in mini(4,s.offers.size()):
		if s.offers[i].do==what and (kind<0 or s.offers[i].arg[0]==kind):return i
	return -1

func take_offer(g,h,what:String)->bool:
	var k=find_offer(g.life,what)
	if k<0:return false
	# With a weapon in hand the big button aims, and all else moves up one.
	if h.life_screen.at_ready():k+=1
	press(h,9,h.life_screen.main_button() if k==0 else h.life_screen.side_button(k-1).get_center())
	if g.life.doing.is_empty() and what in ["fell","limb","strip","roof","bedding"]:return false
	wait_done(g)
	play(g,.1)
	return true

func make(g,h,text:String)->bool:
	if h.life_screen.open=="":press(h,9,h.life_screen.make_button().get_center())
	if not tap_line(h,text):return false
	if h.life_screen.open!="":
		h.life_screen.close()
		return false
	wait_done(g)
	play(g,.1)
	return true

# Out of nothing: knife, string, fire drill, fire, axe, a tree, a lean-to, and the night.
func first_day(g,h):
	var s=g.life
	t.test(s.bag.is_empty() and not s.has_spark(),"it begins with nothing but clothes")
	t.test(s.goal()!="","and with a hint what to look for")
	var began=s.time
	var ok=fetch(g,h,Forage.FLINT,1) and fetch(g,h,Forage.STONE,1)
	for tries in 6:
		if s.works.power("knife")>0.:break
		if not s.has("flint"):ok=ok and fetch(g,h,Forage.FLINT,1)
		make(g,h,"Taş bıçak")
	t.test(ok and s.works.power("knife")==1.,"a stone knife from flint")
	print("Knife at ",g.climate.clock(),", ",roundi(walked)," m walked")
	ok=fetch(g,h,Forage.GRASS,14)
	make(g,h,"Ot ipi")
	ok=ok and s.has("cord") and fetch(g,h,Forage.STICK,5)
	t.test(ok and not make(g,h,"Ateş çubuğu") and not s.has("fire_drill"),"no fire drill from hands that have made nothing yet")
	t.test(s.goal().contains("sopa"),"he is told what to practise on: "+s.goal())
	practise(g,h)
	t.test(s.skills.level("craft")==1,"a knife, string, a club and a hammer teach the first step: %.2f hours, %s"%[s.skills.hours.craft,g.climate.clock()])
	s.bag=s.bag.filter(func(i):return i.id!="stick")
	ok=ok and s.has("cord") and fetch(g,h,Forage.STICK,5) and make(g,h,"Ateş çubuğu")
	t.test(ok and s.spark()=="fire_drill" and Items.count(s.bag,"stick")==3,"a fire drill from sticks and string")
	var picked=s.forage.taken.keys()[0]
	var number=s.forage.taken[picked].keys()[0]
	t.test(not s.forage.near.any(func(f):return f[5]==picked and f[6]==number),"what was picked is gone")
	var tries=0
	while s.fires.list.is_empty() and tries<14:
		tries+=1
		if s.spark()=="":
			ok=fetch(g,h,Forage.GRASS,3) and make(g,h,"Ot ipi") and fetch(g,h,Forage.STICK,5) and make(g,h,"Ateş çubuğu")
		if Items.count(s.bag,"stick")<3 or s.kindling()=="":
			fetch(g,h,Forage.STICK,3)
			fetch(g,h,Forage.GRASS,2)
		make(g,h,"Ateş yak")
	print("Fire at ",g.climate.clock()," after ",tries," tries")
	t.test(s.fires.list.size()==1 and s.fires.list[0].lit and g.climate.sun>0.,"a fire without matches before dark")
	felling_tests(g,h)

# A club, a hammer and string until the first step is reached.
func practise(g,h):
	var s=g.life
	for n in 12:
		if s.skills.level("craft")>0:break
		if s.skills.made.get("club",0)<1:
			fetch(g,h,Forage.STICK,2)
			make(g,h,"Sopa yont")
		elif s.skills.made.get("stone_hammer",0)<1 and Items.count(s.bag,"cord")>=2:
			fetch(g,h,Forage.STONE,1)
			fetch(g,h,Forage.STICK,1)
			make(g,h,"Taş çekiç")
		else:
			fetch(g,h,Forage.GRASS,3)
			make(g,h,"Ot ipi")
	if not s.has("cord"):
		fetch(g,h,Forage.GRASS,3)
		make(g,h,"Ot ipi")

func felling_tests(g,h):
	var s=g.life
	var w=s.works
	var fire=s.fires.list[0].p
	s.bag=[Items.make("stone_knife"),Items.make("fire_drill"),Items.make("stone"),Items.make("flint"),Items.make("stick",1),Items.make("cord",2)]
	make(g,h,"Taş balta")
	t.test(w.power("axe")==1. and not s.has("flint") and s.has("stone"),"a stone axe from flint, wood and string")
	# The nearest pine a person can stand beside.
	var tree=[]
	var least=60.
	for k in g.scene.chunks:
		var entry=g.scene.chunks[k]
		for i in entry.trees.size():
			var d=entry.trees[i][0].distance_to(fire)
			if entry.trees[i][5]==0 and entry.trees[i][3]>4.8 and d>7. and d<least:
				least=d
				tree=[k,i,entry.trees[i]]
	walk_to(g,tree[2][0]+Vector2(.6,.5))
	play(g,.2)
	var at=w.tree_at(g.walker.hero.p)
	t.test(not at.is_empty() and find_offer(s,"fell")>=0,"a tree at hand can be felled")
	tree=at
	take_offer(g,h,"strip")
	t.test(Items.count(s.bag,"bough")>=3 and w.strips_left(tree)==2,"boughs broken off by hand")
	var entry=g.scene.chunks[tree[0]]
	# Half the cut stays in the trunk when one walks away.
	var hours=w.hours_of("fell",tree)
	press(h,9,h.life_screen.main_button())
	var when=g.climate.time
	while s.doing.left>s.doing.secs*.5:g._physics_process(dt)
	t.test(g.walker.motion.gesture=="chop" and w.in_hand()=="stone_axe" and s.haste>2.,"swinging the axe, time runs on")
	s.stop()
	t.test(absf(w.cuts[w.id(tree)]-.5)<.03 and absf(w.hours_of("fell",tree)/hours-.5)<.03,"a cut stays in the trunk")
	take_offer(g,h,"fell")
	var spent=(g.climate.time-when)*24.
	print("Felling ",snappedf(tree[2][3],.1)," m of pine: ",snappedf(spent,.01)," h, reckoned ",snappedf(hours,.01))
	t.test(entry.down.has(tree[1]) and absf(spent-hours)<hours*.2+.03 and s.felled[tree[0]][tree[1]][2]==1,"it falls after the time it was said to take")
	play(g,4.)
	var lying=entry.down[tree[1]]
	t.test(lying.angle==lying.target and Geometry2D.get_closest_point_to_segment(g.walker.hero.p,lying.from,lying.to).distance_to(g.walker.hero.p)>.3 and s.body.wounds.is_empty(),"away from the axe")
	walk_to(g,lying.from.lerp(lying.to,.5)+Vector2(.5,.4))
	t.test(take_offer(g,h,"limb") and lying.node==null and s.felled[tree[0]][tree[1]][2]==2,"cutting it up leaves a stump")
	var logs=0
	var boughs=0
	for q in s.piles:
		logs+=Items.count(q.things,"log")
		boughs+=Items.count(q.things,"bough")
	t.test(logs>=1 and boughs>=5 and s.heaps.size()==s.piles.size(),"logs, sticks and boughs lie there")
	for q in s.piles:
		if Items.count(q.things,"log")>0:walk_to(g,q.p+Vector2(.5,.3))
	var light=s.load_share()
	t.test(take_offer(g,h,"haul") and Items.count(s.bag,"log")==1 and w.in_hand()=="log" and s.load_share()==light,"a trunk goes on the shoulder")
	var from=g.walker.hero.p
	h.stick=Vector2(.9,.3)
	h.sprint=true
	play(g,1.)
	h.stick=Vector2.ZERO
	h.sprint=false
	t.test(g.walker.hero.p.distance_to(from)<2.2,"nobody runs with it")
	walk_to(g,fire+Vector2(1.2,.6))
	s.fires.list[0].merge({"lit":true,"heat":.8,"wood":1.,"damp":0.},true)
	t.test(take_offer(g,h,"feed") and s.fires.list[0].wood>5.5 and not s.has("log"),"and into the fire")
	# The chunk comes back with its stump, and after a year with a tree.
	var full=tree[2][3]
	var solid=[]
	for days in [0.,14.,40.]:
		g.scene.windfall.today=s.time+days
		g.scene.unload(tree[0])
		g.scene.apply(g.scene.generate(tree[0]))
		var again=g.scene.chunks[tree[0]]
		solid.append([again.down.has(tree[1]),again.trees[tree[1]][3]/full])
	t.test(solid[0][0] and not solid[1][0] and solid[1][1]<.5 and solid[1][1]>.2 and not solid[2][0] and is_equal_approx(solid[2][1],1.),"a young tree grows in its place")
	g.scene.windfall.today=s.time
	shelter_tests(g,h,fire)

func shelter_tests(g,h,fire:Vector2):
	var s=g.life
	var w=s.works
	walk_to(g,fire+Vector2(1.6,1.))
	s.bag.append(Items.make("stick",9))
	s.bag.append(Items.make("cord"))
	var had=[s.builds.stock("stick",s.here()),s.builds.stock("cord",s.here())]
	make(g,h,"Eğreti barınak")
	t.test(s.shelters.list.size()==1 and s.builds.stock("cord",s.here())==had[1]-1 and s.builds.stock("stick",s.here())==had[0]-9,"a frame for a lean-to, from the bag or what lies near")
	if s.shelters.list.is_empty():return
	var lean=s.shelters.list[0]
	var front=s.Shelter.front(lean)
	t.test(front.dot((fire-lean.p).normalized())>.8 and g.walker.inside(s.Shelter.place(lean,Vector2(0,-.8)),.3) and not g.walker.inside(g.walker.hero.p,.3),"its mouth is towards the fire, its back is solid")
	Items.put(s.bag,Items.make("bough",24))
	g.walker.hero.p=g.walker.safe(s.Shelter.place(lean,Vector2(1.7,.9)))
	play(g,.3)
	take_offer(g,h,"roof")
	take_offer(g,h,"bedding")
	t.test(lean.cover>.99 and lean.bed>.99,"boughs for a roof and a bed")
	g.weather.rain=1.
	var open=s.around()
	var k=find_offer(s,"in")
	h.life_screen.do_offer(k)
	play(g,.5)
	var under=s.around()
	t.test(s.in_lean() and not s.hidden() and g.walker.hero.body.visible and g.walker.motion.stance=="sit" and under.shelter>.8,"in out of the rain, still to be seen")
	t.test(s.bed()>.55 and under.fire>1.,"a soft bed with the fire's warmth")
	g.weather.rain=0.
	s.shelters.age(1.,3.)
	t.test(lean.cover<.75 and lean.cover>.2,"a storm thins the roof")
	lean.cover=1.
	h.stick=Vector2(.9,.2)
	play(g,.3)
	h.stick=Vector2.ZERO
	t.test(s.home.is_empty() and g.walker.motion.stance=="" and not g.walker.inside(g.walker.hero.p,.3),"walking off leaves it")
	# The torch.
	s.bag=[Items.make("torch",1,{"fuel":1.4}),Items.make("matches")]
	h.looks.until.tray=1e9
	press(h,9,h.life_screen.torch_button().get_center())
	play(g,.2)
	var night=g.climate.time
	g.climate.jump(floorf(night)+1.02)
	g.paint()
	t.test(s.flare>1.3 and not s.has("torch") and w.in_hand()=="torch" and g.lights.glow_at[g.lights.FIRES].w>1.,"a torch in the hand lights the way")
	g.climate.jump(night)
	s.time=night
	s.live(.3)
	h.looks.until.tray=1e9
	press(h,9,h.life_screen.torch_button().get_center())
	t.test(s.flare==0. and absf(s.find("torch").fuel-1.08)<.06,"put out, the rest of it is kept")
	s.body.wounds.clear()

func press(h,id:int,p:Vector2):
	t.touch(h,id,p,true)
	t.touch(h,id,p,false)

# Taps the line of the open panel that shows this text, then a button under it.
func tap_line(h,text:String,button:="")->bool:
	var s=h.life_screen
	s.scroll=0.
	if s.cards.on():return tap_card(h,text,button)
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

# In the bag or among things to make: the page, the row, then the button on its card.
func tap_card(h,text:String,button:String)->bool:
	var c=h.life_screen.cards
	for k in c.pages().size():
		press(h,31,c.page_box(k).get_center())
		c.fresh()
		var all=c.rows()
		for i in all.size():
			if not all[i].text.begins_with(text):continue
			h.life_screen.scroll=clampf(i*c.ROW-60.,0.,c.far())
			press(h,31,c.list_box().position+Vector2(60,i*c.ROW-h.life_screen.scroll+20))
			var r=c.now()
			if not r.text.begins_with(text):return false
			if r.has("needs"):
				press(h,31,c.go_box().get_center())
				return true
			for u in r.uses.size():
				if r.uses[u][0]==button:
					press(h,31,c.use_box(u,r.uses.size()).get_center())
					return true
			return false
	return false

func wait_done(g):
	var i=0
	while not g.life.doing.is_empty() and i<2000:
		g._physics_process(dt)
		i+=1

# Out of breath with the stick held: he drops to a walk once, and does not stutter
# between the two.
func spent(g):
	var b=g.life.body
	var from=g.walker.hero.p
	var kept=b.breath
	b.breath=.06
	var turns=0
	var was=0.
	var way=0.
	for f in 120*6:
		if f%120==0:g.walker.hero.p=from
		g.life.step(1./120.,Vector2(-1.,0.),true)
		var v=g.walker.velocity.length()
		if absf(v-was)>.05:
			if way!=0. and signf(v-was)!=way:turns+=1
			way=signf(v-was)
		was=v
	t.test(turns<=3 and b.breath>.02,"out of breath he settles into a walk (%d changes of pace)"%turns)
	b.breath=kept
	b.winded=false
	g.walker.hero.p=from
	play(g,.3)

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
	t.test(h.options()[0]==["new","YENİ OYUN"] and h.waiting=="" and h.options().size()==5 and h.options()[1][0]=="before" and h.options()[3][0]=="feats","menu: nobody to go on with yet")
	var date=g.kept_time
	press(h,9,h.menu_rect(0).get_center())
	t.test(h.mode=="maker" and not s.on,"who he is comes first")
	h.maker.teach=false
	h.maker.tale=false
	h.maker.pad.choose(L.HOME)
	press(h,9,h.maker.go_box().get_center())
	t.test(s.on and h.mode=="foot" and not g.paused and g.walker.active and not g.car.visible and not g.walker.has_car,"a life begins on foot without a car")
	t.test(s.at in L.camps and absf(g.climate.time-Life.START)<.01 and L.sample(s.at)[3]>.5,"in the woods on a summer morning")
	play(g,.5)
	t.test(not s.forage.near.is_empty() and s.forage.plants[0].visible_instance_count>0,"things lie about")
	# Walking with the stick; running needs the finger beyond the ring.
	var from=g.walker.hero.p
	var centre=Vector2(136,h.size.y-91)
	t.touch(h,5,centre,true)
	t.drag(h,5,centre+Vector2(46,0))
	t.test(h.stick.x>.95 and not h.sprint,"the ring walks")
	play(g,2.)
	var gone=g.walker.hero.p.distance_to(from)
	# Back the way he came, which is free.
	t.drag(h,5,centre-Vector2(74,0))
	t.test(h.sprint,"beyond the ring runs")
	var breath=s.body.breath
	play(g,2.)
	t.touch(h,5,Vector2.ZERO,false)
	t.test(gone>1.5 and gone<5.4 and s.body.breath<breath-.03,"walking is slow, running costs breath")
	play(g,.5)
	spent(g)
	first_day(g,h)
	g.walker.hero.p=g.walker.safe(s.fires.list[0].p+Vector2(.5,.9))
	s.fires.list[0].wood=4.
	play(g,30.)
	var hot=s.fires.warmth(s.here())
	t.test(hot>4. and s.fires.warmth(s.here()+Vector2(12,0))==0.,"it warms close by only")
	t.test(g.walker.inside(s.fires.list[0].p,.3),"nobody walks through it")
	var day=g.climate.time
	g.climate.jump(floorf(day)+1.03)
	g.paint()
	# He is seen from the fire in the next picture.
	g.lights.casts.begin()
	g.walker.draw(.01,g)
	g.paint()
	var spark=g.lights.glow_at[g.lights.FIRES]
	var far=g.walker.hero.p+(g.walker.hero.p-s.fires.list[0].p).normalized()*2.5
	t.test(spark.w>.5 and g.lights.dark>.9,"its light reaches the ground at night")
	var row=(3)*g.lights.BINS
	var stopped=0
	for i in g.lights.BINS:
		if g.lights.stops[(row+i)*g.lights.LAYERS]<9.:stopped+=1
	t.test(stopped<g.lights.BINS and g.lights.casts.box[3].z==1. and g.lights.casts.drawn>=1,"trunks and people throw shadows from it")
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
	load("res://tests/builds.gd").new(t,self,g).run()
	load("res://tests/cars.gd").new(t,self,g).run()
	save_tests(g,h,date)
	for name in [FILE,FILE+".old",FILE+".new"]:DirAccess.remove_absolute(name)
	print("Played life ",Time.get_ticks_msec()-t0," ms")
	g.hud=null
	g.queue_free()
	await tree.process_frame

func bag_tests(g,h):
	var s=g.life
	s.piles=[]
	s.redraw_heaps()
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

# Steers towards a point of the house he is at, in its own frame.
func indoors_to(g,q:Vector2,most:=8.)->bool:
	var i=0
	while i<most/dt:
		var way=g.life.house.to_world(q)-g.walker.hero.p
		if way.length()<.12:break
		g.hud.stick=(way.normalized()*clampf(way.length(),.35,1.)).rotated(g.walker.YAW)
		g._physics_process(dt)
		i+=1
	g.hud.stick=Vector2.ZERO
	play(g,.1)
	return g.life.house.to_world(q).distance_to(g.walker.hero.p)<.3

# A block of flats in a real town: force the door, climb the stairs, look through a
# cupboard, lie down, and come back to the same floor from a save.
func house_tests(g,h):
	var s=g.life
	var u=h.life_screen
	var home=s.house
	var town=L.node(8,-8)
	g.walker.hero.p=town.p
	g.view_on_foot(0.,true)
	g.scene.update(town.p,90.)
	g.scene.finish()
	var kinds={}
	var block={}
	var least=INF
	for k in g.scene.chunks:
		for q in g.scene.chunks[k].places:kinds[q[0]]=true
		for item in g.scene.chunks[k].items:
			var b=item.get("build")
			if b==null:continue
			kinds[b.use]=true
			if b.use=="flat" and b.floors>1 and b.p.distance_to(town.p)<least:
				block=b
				least=b.p.distance_to(town.p)
	print("Places to search: ",kinds.keys())
	t.test(kinds.size()>=5 and kinds.has("car") and not block.is_empty(),"houses, shops and cars can be searched")
	if block.is_empty():return
	var outs=Plans.outs(block)
	var way=0
	for i in outs.size():
		if outs[i].k=="core":way=i
	var door=outs[way]
	g.walker.hero.p=block.p+Vector2(door.x,door.z+.75).rotated(block.yaw)
	g.view_on_foot(0.,true)
	play(g,.4)
	# Frames pass quicker here than the rooms are built on their thread.
	home.collect(0,true)
	home.set_door(way,true)
	home.set_door(way,false)
	t.test(not indoors_to(g,Vector2(door.x,door.z-1.),1.5) and not home.inside,"a shut door keeps one out")
	g.walker.hero.p=home.to_world(Vector2(door.x,door.z+.75))
	play(g,.3)
	t.test(take_offer(g,h,"door") and home.is_open(way),"the door opens")
	t.test(indoors_to(g,Vector2(door.x,door.z-1.),4.) and home.inside and s.sheltered(),"and one walks in under a roof")
	g.weather.rain=1.
	var draughty=s.around()
	home.set_door(way,false)
	t.test(draughty.rain==0. and draughty.shelter<.9 and s.around().shelter==1. and s.around().air<draughty.air+20.,"it does not rain in there, and shutting the door keeps the draught out")
	g.weather.rain=0.
	# Up the stairs: into the flight at the bottom, out at the top.
	var f=Plans.flight(block)
	var lane=f.x+Plans.FLIGHT*.5
	var beside=f.x+(Plans.FLIGHT*1.5 if f.side<0. else -Plans.FLIGHT*.5)
	indoors_to(g,Vector2(beside,f.a+.5))
	indoors_to(g,Vector2(lane,f.a+.5))
	indoors_to(g,Vector2(lane,f.b-.5))
	t.test(home.floor_==1 and home.height>2.5 and absf(g.walker.lift-home.height)<.05,"the stairs lead to the floor above")
	# Something in a cupboard, and something soft to lie on, on this floor.
	var stand=func(kinds_wanted:Array):
		for n in home.things().size():
			var thing=home.things()[n]
			if not thing.k in kinds_wanted:continue
			for side in 16:
				var q=thing.p+Vector2.from_angle(side*TAU/16.)*(thing.r.size.length()*.5+.35)
				if home.hits(home.to_world(q),.3) or absf(q.x)>block.w*.5 or absf(q.y)>block.d*.5:continue
				g.walker.hero.p=home.to_world(q)
				play(g,.3)
				for k in ["rummage","couch"]:
					if find_offer(s,k)>=0:return true
		return false
	s.bag=[]
	t.test(stand.call(["wardrobe","dresser","counter","fridge","pantry","shelf"]) and take_offer(g,h,"rummage"),"a cupboard can be looked through")
	if stand.call(["table","desk"]):t.test(s.works.at_bench(),"a table in a house is a workbench too")
	else:print("No table on this floor")
	wait_done(g)
	t.test(not s.searched.is_empty(),"and stays looked through")
	u.close()
	s.body.tired=.9
	if stand.call(["bed","bunk","sofa"]):
		take_offer(g,h,"couch")
		play(g,.5)
		var lying=g.walker.hero.p
		s.save()
		t.test(s.bed()>.6 and s.sheltered() and s.at.distance_to(lying)>.3 and not home.hits(s.at,.27),"a real bed under a roof, saved as standing beside it")
		press(h,9,u.wake_button().get_center())
		play(g,.3)
		t.test(not s.body.asleep and not g.walker.inside(g.walker.hero.p,.27),"and up again beside it")
	# Saved and loaded upstairs.
	var where=g.walker.hero.p
	var kept=s.pack()
	s.save()
	press(h,9,Vector2(83,43))
	press(h,9,h.menu_rect(1).get_center())
	press(h,9,h.menu_rect(0).get_center())
	play(g,.2)
	t.test(home.inside and home.floor_==1 and g.walker.hero.p.distance_to(where)<.5 and s.pack().doors==kept.doors,"a life goes on upstairs, with the doors as they were")
	# Down and out again.
	g.walker.hero.p=block.p+Vector2(door.x,door.z+2.2).rotated(block.yaw)
	home.set_floor(0)
	play(g,.4)
	t.test(not home.inside and not g.walker.inside(g.walker.hero.p,.3),"and out again")

func save_tests(g,h,date:float):
	var s=g.life
	var u=h.life_screen
	s.bag=[Items.make("matches"),Items.make("stick",2)]
	press(h,9,Vector2(83,43))
	t.test(g.paused and h.mode=="pause" and h.options().size()==5 and h.at(h.skip_rect(0).get_center())=="","the pause screen of a life cannot skip time")
	var kept=var_to_str(s.pack())
	press(h,9,h.menu_rect(1).get_center())
	t.test(h.mode=="home" and not s.on and h.waiting!="" and h.options()[0]==["life","DEVAM ET"] and h.options().size()==6 and s.fires.nodes.is_empty(),"the menu offers to go on")
	t.test(absf(g.kept_time-date)<.01 and g.kept_felled!=s.felled or g.kept_felled.is_empty(),"the free drive keeps its own date and trees")
	press(h,9,t.line_of(h,"free"))
	t.test(h.mode=="drive" and g.car.visible and not s.on and g.life.haste==1.,"the free drive has its car")
	press(h,9,Vector2(83,43))
	press(h,9,h.menu_rect(2).get_center())
	press(h,9,h.menu_rect(0).get_center())
	t.test(var_to_str(s.pack())==kept,"a life goes on exactly where it stopped")
	# The save of every minute is written beside the game, and is whole when it is asked for.
	s.save(true)
	var begun=s.writing>=0
	var whole=s.read()
	t.test(begun and s.writing<0 and var_to_str(whole)==var_to_str(s.pack()),"the save of every minute is written by a worker and is whole")
	# A broken file falls back to the one before.
	s.save()
	var f=FileAccess.open(FILE,FileAccess.WRITE)
	f.store_string("damaged beyond reading")
	f.close()
	t.test(not s.read().is_empty() and s.read().lives==1,"a damaged save falls back to the one before")
	s.save()
	# He falls, and comes round again.
	s.skills.hours={"wood":12.}
	s.bag=[Items.make("stick",2),Items.make("matches")]
	var where=g.walker.hero.p
	s.body.core=26.
	s.body.health=.0005
	play(g,1.)
	t.test(s.over=="Donma" and s.piles.size()==1 and not s.piles[0].has("who") and s.bag.is_empty() and g.walker.motion.stance=="fall","dying leaves the bag where he fell")
	play(g,2.)
	g.paint()
	press(h,9,u.end_button(0).get_center())
	t.test(s.over=="" and s.lives==1 and s.body.dead=="" and s.body.health>.5 and s.piles[0].p.distance_to(where)<1. and not s.searched.is_empty(),"the same one comes round in the same world")
	t.test(s.time>1. and absf(fposmod(s.time,1.)-Life.START)<.01 and g.walker.hero.p.distance_to(where)>100.,"in the morning, somewhere else")
	t.test(g.walker.motion.stance!="fall" and not g.walker.inside(g.walker.hero.p,.3),"on his feet, clear of everything")
	t.test(s.skills.level("wood")==3 and not s.body.worn.is_empty(),"with all he has learned, and dressed")
	t.test(s.goal().begins_with("Eşyaların"),"and is told where his things are: "+s.goal())
	var data=bytes_to_var(var_to_bytes(s.pack()))
	s.unpack(data)
	t.test(s.fell.distance_to(where)<1.,"also after loading")
	# Saved before the plants of the world were drawn anew: what he built stays clear of them.
	var old=bytes_to_var(var_to_bytes(data))
	old.erase("yard")
	old.erase("planted")
	old.erase("made")
	old.felled={Vector2i(1,1):{0:[0.,0.,1]}}
	old.shelters=[{"p":Vector2(900,-700),"turn":0.,"cover":0.,"bed":0.,"day":0.}]
	var wet=L.find(Vector2(1400,900),25.,160,func(q):return L.river(q)<-3. and L.still_distance(q)>60.)
	old.at=wet
	s.unpack(old)
	t.test(wet!=Vector2.INF and L.dist(s.at)>4. and s.at.distance_to(wet)<120.,"an old save does not wake in a new river")
	t.test(s.felled.is_empty() and s.yard.has(Vector2i(225,-175)) and s.yard.has(Vector2i((s.at/4.).floor())) and s.pack().yard==s.yard,"and keeps its yard free of new trees")
	for i in s.piles[0].things.duplicate():s.take_from(s.piles[0].things,i)
	t.test(s.has("matches") and not s.goal().begins_with("Eşyaların"),"once picked up it is no longer told")
	s.fell=where
	s.bag=[]
	s.drop_bag()
	t.test(s.fell==where,"falling again with nothing does not make him forget them")
	# At home, if he has one.
	var bunk=Vector3i(40,40,3)
	s.builds.pieces[bunk]={"kind":"bunk","at":bunk,"n":s.Builds.steps("bunk"),"hp":1.,"daub":0,"level":0.,"open":false,"turn":0,"day":0.}
	t.test(s.lair(where)==s.Builds.middle(bunk),"with a bed of his own he wakes there")
	s.builds.pieces.erase(bunk)
	for spot in L.camps:
		var p=s.aside(spot)
		if L.drive_dist(p)<4. or p.distance_to(spot)<100.:t.test(false,"he wakes on dry land")
	s.unpack(data)
	# Giving up the living one is a choice of its own.
	press(h,9,Vector2(83,43))
	press(h,9,h.menu_rect(1).get_center())
	press(h,9,t.line_of(h,"new"))
	t.test(h.mode=="maker" and not s.on and h.maker.fresh and h.maker.there!=0,"a new game begins in a world of its own, the old one is kept")
	press(h,9,h.maker.world_box(0).get_center())
	t.test(not h.maker.fresh,"unless he chooses the one he knows")
	press(h,9,h.maker.go_box().get_center())
	t.test(s.on and s.lives==2 and s.piles.any(func(q):return q.has("who")) and s.skills.level("wood")==0,"and then does it, with someone who knows nothing yet")
	# Winter clothes for who begins in winter.
	s.time=19.5
	g.climate.jump(19.5)
	s.over="x"
	s.create()
	t.test(s.body.warmth()>1.8,"who wakes in winter is dressed for it")
	g.on_action("home")
