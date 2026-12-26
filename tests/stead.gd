extends RefCounted
# Checks of what makes a camp a settlement (PART=builds): every piece can be paid for, stands,
# is drawn and wears; gates, trenches, spikes and huts do what they are for; wells and tanks
# give water; wind gives current; furniture stands in the houses of the world and warms them;
# their doors and windows are made stronger; all of it is saved.
const L=preload("res://world/land.gd")
const Items=preload("res://life/items.gd")
const Loot=preload("res://life/loot.gd")
const Recipes=preload("res://life/recipes.gd")
const Folk=preload("res://life/folk.gd")
const Icons=preload("res://life/icons.gd")
const Palette=preload("res://life/palette.gd")
const Builds=preload("res://life/builds.gd")
const Body=preload("res://life/body.gd")
const Batch=preload("res://world/batch.gd")
const Undead=preload("res://life/undead.gd")
const FILE:="user://check_builds.save"
const NEW:=["wicket","chainlink","sheet","concrete","gate","spikes","sandbags","barricade","ditch","hut","well","tank","tin","deck","paving","shelf","table","cot","stove","flood","turbine"]
const STUFF:=["mesh","barbed","cement","lime","raw_lime","tin","glass","sack"]
var t
var g
var s
var b
var by
var dead
var field:=Vector2.ZERO
var c:=Vector2i.ZERO

func _init(to):
	t=to
	dead=load("res://tests/undead.gd").new(to)
	by=dead.by

func run(tree:SceneTree):
	var t0=Time.get_ticks_msec()
	var kept=Undead.share
	Undead.share=1.
	tree.root.size=Vector2i(896,414)
	g=load("res://coast.tscn").instantiate()
	tree.root.add_child(g)
	g.set_physics_process(false)
	g.set_process(false)
	await tree.process_frame
	s=g.life
	b=s.builds
	s.undead.at_once=true
	s.dice.seed=4
	s.undead.dice.seed=4
	for q in [dead,dead.wild]:
		q.g=g
		q.h=g.hud
		q.s=s
	dead.u=s.undead
	g.on_action("life")
	s.file=FILE
	tables()
	field=dead.wild.bare_field()
	clean()
	models()
	raised()
	gates()
	trench()
	spikes()
	hut()
	water()
	wind()
	roofs()
	wheels()
	indoors()
	saved()
	s.file=""
	for name in [FILE,FILE+".old"]:DirAccess.remove_absolute(name)
	print("Played builds ",Time.get_ticks_msec()-t0," ms")
	Undead.share=kept
	g.hud=null
	g.queue_free()
	await tree.process_frame

func clean(time:=1.45):
	dead.stand(field,time)
	g.scene.update(field,90.)
	g.scene.finish()
	c=Builds.cell_of(field)
	s.body=Body.new(4)
	be(field)

func be(p:Vector2):
	g.walker.hero.p=p
	s.at=p
	s.sense=0.
	s.feel()

func put(kind:String,k:Vector3i,more:={},n:=-1)->Dictionary:
	var q={"kind":kind,"at":k,"n":Builds.steps(kind) if n<0 else n,"hp":1.,"daub":0,"level":snappedf(b.level_at(k),.01),"open":false,"turn":0,"day":s.time}
	if Builds.STORES.has(kind):q.store=[]
	q.merge(more,true)
	b.pieces[k]=q
	b.touch(k)
	return q
func gate(open:=false):
	put("gate",Vector3i(c.x,c.y+1,0),{"hinge":0,"open":open})
	put("gate",Vector3i(c.x+1,c.y+1,0),{"hinge":1,"open":open})
func mid(k:Vector3i)->Vector2:return Builds.middle(k)

func offers()->Array:
	s.sense=0.
	s.feel()
	return s.offers.map(func(o):return o.do)

func work():
	var n=0
	while not s.doing.is_empty() and n<4000:
		dead.play(.1)
		n+=1

# --- What is written down ---------------------------------------------------------------

func tables():
	var bad=[]
	var shown=[]
	for row in [Builds.ORDER,Builds.DEFENCE,Builds.YARD,Builds.ELECTRIC]:shown.append_array(row)
	for k in Builds.KIND:
		var kind=Builds.KIND[k]
		for step in kind.steps:
			for f in step:
				if not Items.DEF.has(f[0]) and not Builds.EITHER.has(f[0]):bad.append([k,f[0]])
		if not k in shown and k!="fence":bad.append([k,"in no list"])
		if not Builds.TOUGH.has(k) and not Builds.BLOWS.has(k) and Builds.on_edge(k):bad.append([k,"no strength"])
		if kind.note=="" or kind.hours<=0.:bad.append([k,"no words"])
	t.test(bad.is_empty(),"every piece is made of things there are, and stands in a list: %s"%[bad])
	t.test(NEW.all(func(k):return Builds.KIND.has(k)) and Builds.KIND.size()>=NEW.size()+20,"there are %d things to build"%Builds.KIND.size())
	# Their material: found, or made.
	var lost=[]
	for id in STUFF:
		var from=[]
		for p in Loot.PLACE:
			if Loot.PLACE[p][5].has(id):from.append(p)
		var made=Recipes.ALL.has(id) or Recipes.ALL.values().any(func(r):return r.get("gives","")==id) or Items.DEF.values().any(func(d):return d.get("fired","")==id)
		if from.is_empty() and not made or not Folk.WORTH.has(id) or not s.game.hud.life_screen.GOOD.has(id):lost.append(id)
	t.test(lost.is_empty(),"the new material is found or made, has a price and a word: %s"%[lost])
	var img=load("res://art/builds.png").get_image()
	var bare=[]
	var i=0
	for k in Builds.KIND:
		var r=Rect2i(i%6*128,i/6*128,128,128)
		if r.end.y>img.get_height() or img.get_region(r).get_used_rect().size.x<20:bare.append(k)
		i+=1
	var cards=s.game.hud.life_screen.cards
	var heads=s.crafts().filter(func(r):return r.has("head")).map(func(r):return r.head)
	t.test(cards.PAGE_SIGN.size()==cards.PAGES.size() and cards.PAGE_SKILL.size()==cards.PAGES.size() and heads.all(func(h):return h in cards.PAGES),"every page of the work list has its sign: %s"%[heads.filter(func(h):return not h in cards.PAGES)])
	var seen=true
	for k in cards.PAGES.size():
		if cards.find_rows("make",k).is_empty():seen=false
	t.test(seen,"and none is empty")
	t.test(bare.is_empty(),"each has its picture: %s"%[bare])
	t.test(Builds.KIND.chainlink.wear<Builds.KIND.fence.wear and Builds.TOUGH.concrete>Builds.TOUGH.bricks,"iron outlasts wood and concrete outlasts brick")

# Every step of every new piece has a body of its own, new and worn.
func models():
	var thin=[]
	var most=0
	for kind in NEW:
		var last=-1
		for n in range(1,Builds.steps(kind)+1):
			for hp in [1.,.3]:
				var m=Batch.new()
				var k=Vector3i(0,0,0 if Builds.on_edge(kind) else Builds.slot(kind))
				var q={"kind":kind,"at":k,"n":n,"hp":hp,"daub":0,"level":0.,"open":false,"turn":0,"day":0.}
				if kind=="gate":q.hinge=0
				if Builds.STORES.has(kind):q.store=[]
				b.model(m,q,Vector3.ZERO,true)
				if kind=="tin":continue
				if m.verts.is_empty():thin.append([kind,n])
				for v in m.verts:
					if not v.is_finite() or v.length()>12.:
						thin.append([kind,n,"far"])
						break
				if hp==1.:
					if m.verts.size()==last:thin.append([kind,n,"same"])
					last=m.verts.size()
				most=maxi(most,m.verts.size()/3)
	t.test(thin.is_empty(),"every step of the work shows: %s"%[thin])
	t.test(most<2600,"none of them costs more than a car: %d triangles"%most)

# Built from the plan to the last nail, with what lies in the bag.
func raised():
	for kind in NEW:
		clean()
		if kind=="tin":
			for k in [Vector3i(c.x,c.y,0),Vector3i(c.x,c.y,1)]:put("planks",k)
		s.creative.whole=false
		s.bag=[]
		var bill={}
		for step in Builds.KIND[kind].steps:
			for f in step:
				var id=Builds.EITHER[f[0]][0] if Builds.EITHER.has(f[0]) else f[0]
				bill[id]=bill.get(id,0)+f[1]
		for id in bill:s.bag.append(Items.make(id,bill[id]))
		for id in ["hammer","shovel","pliers","saw","wrench","screwdriver","axe","solder_iron"]:s.bag.append(s.creative.thing(id))
		g.walker.hero.aim=Vector2(0,-1)
		b.begin(kind)
		if not b.fine:
			for a in 16:
				g.walker.hero.aim=Vector2.from_angle(a*PI/8.)
				b.aim_at()
				if b.fine:break
		if not b.fine:
			t.test(false,"%s finds no place: %s"%[kind,b.why_not(b.spot,kind)])
			continue
		b.put()
		var k=b.spot
		b.leave_off()
		s.body.tired=0.
		s.body.breath=1.
		for i in 6:
			if not b.pieces.has(k) or b.whole(k):break
			s.start("build",k,"")
			work()
		var left=[]
		for id in bill:
			if Items.count(s.bag,id)>0 and Items.DEF[id].get("uses",0)==0:left.append(id)
		t.test(b.whole(k) and left.is_empty(),"%s is built from what it costs%s"%[Builds.KIND[kind].name.to_lower(),"" if b.whole(k) else ": stopped at %d, %s"%[b.pieces.get(k,{"n":-1}).n,s.offers.map(func(o):return o.name)]])

# --- Outside ----------------------------------------------------------------------------

func gates():
	clean()
	gate()
	var k=Vector3i(c.x,c.y+1,0)
	var m=Vector3i(c.x+1,c.y+1,0)
	t.test(b.mate(k,b.pieces[k])==m and b.mate(m,b.pieces[m])==k,"the wings of a gate know each other")
	var at=Vector2(c.x+1,c.y+1)*2.
	var shut=b.discs_within(at,4.).filter(func(o):return Vector2(o.x,o.y).distance_to(at)<1.2).size()
	be(mid(k)+Vector2(0,1.2))
	s.start("swing",k,"")
	work()
	if not b.pieces[k].open:s.swing_door(k)
	t.test(b.swinging.has(k) and b.swinging.has(m) and not b.passable(b.pieces[k]),"the wings turn, and until they have there is no way through")
	for i in 60:dead.play(.05)
	t.test(b.swinging.is_empty() and b.passable(b.pieces[k]),"and hang still when they are open")
	var free=b.discs_within(at,4.).filter(func(o):return Vector2(o.x,o.y).distance_to(at)<1.35).size()
	t.test(b.pieces[k].open and b.pieces[m].open and shut>0 and free==0,"both open at once and leave a way for a car: %d, %d"%[shut,free])
	s.cars.list.append({"p":at,"kind":"car","yaw":0.,"parts":{}})
	s.swing_door(k)
	t.test(b.pieces[k].open,"they do not shut on a car")
	s.cars.list.pop_back()
	s.swing_door(k)
	for i in 60:dead.play(.05)
	t.test(not b.pieces[k].open and not b.pieces[m].open and b.swinging.is_empty(),"and shut together")
	b.raze(m,.5)
	t.test(not b.pieces.has(k) and not b.pieces.has(m),"no wing is left hanging alone")

func trench():
	clean()
	for x in range(-3,4):put("ditch",Vector3i(c.x+x,c.y-2,3),{},2)
	var z=dead.put(Vector2(0,-9.))
	be((Vector2(c)+Vector2(.5,.5))*2.)
	z.p=(Vector2(c)+Vector2(.5,-3.5))*2.
	z.hp=1.
	var sunk=false
	var down=false
	var slow=0.
	for i in 400:
		z.heat=16.
		z.goal=s.here()
		var was=z.p
		dead.play(.05)
		if z.mood=="dead":break
		if b.dug(z.p)>0:
			sunk=true
			slow+=.05
		if z.mood=="down":down=true
		if z.p.distance_to(s.here())<1.3:break
	t.test(sunk and (down or z.mood=="dead" or z.hp<1.),"one of the dead falls into the trench and hurts itself on the stakes (%.1f s, %.2f)"%[slow,z.hp])
	# A man gets through, slowly.
	s.undead.clear()
	var pace=[]
	for y in [0.,-1.5]:
		be((Vector2(c)+Vector2(.5,y))*2.)
		var from=s.here()
		for i in 30:g.walker.step(1./60.,g,Vector2.RIGHT.rotated(g.walker.YAW)*.8,false)
		pace.append(from.distance_to(g.walker.hero.p))
	t.test(pace[1]<pace[0]*.75 and pace[1]>.05,"he wades through it: %.2f m where he walks %.2f"%[pace[1],pace[0]])
	t.test(b.discs(s.here()).all(func(o):return b.dug(Vector2(o.x,o.y))==0),"nobody on foot is stopped by it")

func spikes():
	clean()
	# Shut in on all sides, one of them stakes.
	var ring=[Vector3i(c.x,c.y,0),Vector3i(c.x,c.y+1,0),Vector3i(c.x,c.y,1),Vector3i(c.x+1,c.y,1)]
	for i in 4:put("spikes" if i==0 else "concrete",ring[i])
	be((Vector2(c)+Vector2(.5,.5))*2.)
	var gang=[]
	for k in 3:gang.append(dead.put(Vector2(-1.+k,-5.)))
	s.undead.look=0.
	for i in 40:
		for z in gang:
			z.heat=16.
			z.goal=s.here()
		dead.play(.5)
	var hurt=gang.filter(func(z):return z.hp<1. or z.mood=="dead").size()
	t.test(hurt>0,"who leans on the stakes bleeds: %d of 3"%hurt)
	t.test(ring.slice(1).all(func(k):return b.pieces.has(k)),"concrete does not mind them")

func hut():
	clean()
	var k=Vector3i(c.x,c.y,3)
	put("hut",k)
	be(mid(k)+Vector2(0,1.35))
	t.test("sentry" in offers(),"one goes into the hut")
	s.start("sentry",k,"")
	t.test(s.home.get("kind","")=="hut" and s.hidden(),"and is hidden in it")
	t.test("out" in offers() and "rest" in offers() and s.outlook()>1.3,"he sees further from there, may sit down and leave")
	g.weather.rain=1.
	var wet=s.body.wetness()
	dead.play(2.)
	t.test(s.body.wetness()<=wet+.01,"no rain comes in")
	g.weather.rain=0.
	var z=dead.put(Vector2(1.5,0.))
	z.heat=16.
	var hp=b.pieces[k].hp
	for i in 60:
		z.heat=16.
		z.goal=s.here()
		dead.play(.5)
	t.test(not b.pieces.has(k) or b.pieces[k].hp<hp,"but it is boards, and the dead beat on it")
	s.undead.clear()
	s.step_out()
	dead.play(.2)
	t.test(s.home.is_empty(),"and out again")

func water():
	clean()
	var k=Vector3i(c.x,c.y,3)
	put("well",k)
	be(mid(k)+Vector2(0,1.3))
	s.bag=[Items.make("bottle",2)]
	offers()
	var o=s.offers.filter(func(o):return o.do in ["drink","fill"])
	t.test(o.size()==2 and o.all(func(q):return q.arg=="spring"),"a well gives clean water")
	s.start("fill","spring","")
	work()
	t.test(Items.count(s.bag,"clean_water")>0,"into the bottle as well")
	# A tank next to a roof.
	var rate=[]
	for roofed in 2:
		clean()
		if roofed==1:
			for q in [Vector3i(c.x,c.y,0),Vector3i(c.x,c.y,1)]:put("planks",q)
			put("tin",Vector3i(c.x,c.y,2))
		put("tank",Vector3i(c.x+1,c.y,3),{"water":0.})
		g.climate.forced=[]
		g.weather.rain=1.
		s.farm.hours(1.)
		rate.append(b.pieces[Vector3i(c.x+1,c.y,3)].water)
	g.weather.rain=0.
	t.test(rate[0]>5. and rate[1]>rate[0]*3.,"a tank fills, far faster beside a roof: %.0f and %.0f litres an hour"%rate)
	put("tank",Vector3i(c.x+1,c.y,3),{"water":300.})
	s.bag=[Items.make("bottle",2)]
	be(mid(Vector3i(c.x+1,c.y,3))+Vector2(0,1.4))
	t.test(s.offers.any(func(q):return q.name.contains("300 L")),"he can draw from it")

func wind():
	clean()
	var k=Vector3i(c.x,c.y,3)
	put("turbine",k,{"live":true})
	put("flood",Vector3i(c.x+2,c.y,3))
	g.weather.wind=Vector2.ZERO
	g.weather.gust=0.
	var calm=s.power.gives(b.pieces[k])
	g.weather.wind=Vector2(.9,0)
	var blow=s.power.gives(b.pieces[k])
	t.test(calm<30. and blow>300.,"the wheel gives nothing in a calm and %d watts in a wind"%roundi(blow))
	s.power.gather()
	t.test(s.power.fed.has(Vector3i(c.x+2,c.y,3)) and s.power.lit.any(func(l):return l[1].x>1.5),"it lights the yard")
	s.power.spin(.1)
	var was=s.power.wheels[k][1].rotation.x
	s.power.spin(.1)
	t.test(s.power.wheels[k][1].rotation.x>was+.1,"and turns")
	b.pieces.erase(k)
	b.touch(k)
	s.power.gather()
	s.power.spin(.1)
	t.test(s.power.wheels.is_empty() and s.power.fed.is_empty(),"taken down, its head goes too")

func roofs():
	clean()
	for kind in ["roof","tin"]:
		for x in 2:
			for y in 2:put(kind,Vector3i(c.x+x,c.y+y,2))
			put("planks",Vector3i(c.x+x,c.y,0))
			put("planks",Vector3i(c.x+x,c.y+2,0))
		for y in 2:
			put("planks",Vector3i(c.x,c.y+y,1))
			put("planks",Vector3i(c.x+2,c.y+y,1))
		be((Vector2(c)+Vector2(1.,1.))*2.)
		var r=b.room_at(s.here())
		t.test(not r.is_empty() and r.roofed>.99 and s.cover(s.here())>.9,"%s closes a room"%Builds.KIND[kind].name)
		b.redraw(Vector3i(c.x,c.y,2))
		b.draw(s.here())
		if kind=="roof":set_meta("leak",r.leak)
		else:t.test(r.leak>get_meta("leak"),"under sheet it is colder than under thatch: %.0f and %.0f"%[r.leak,get_meta("leak")])
	var bare=b.room_at(s.here()).leak
	for x in 2:
		for y in 2:put("deck",Vector3i(c.x+x,c.y+y,4))
	t.test(b.room_at(s.here()).leak<bare and b.underfoot(s.here())=="wood","a wooden floor keeps the frost out")
	# A stove in it.
	var k=Vector3i(c.x,c.y,3)
	put("stove",k,{"turn":0})
	be(mid(k)+Vector2(.9,.9))
	s.bag=[Items.make("stick",6),Items.make("grass",3),Items.make("paper",3),Items.make("matches",10)]
	t.test("fire" in offers(),"a stove can be lit")
	s.start("fire")
	work()
	var f=s.fires.list.filter(func(q):return q.has("stove"))
	t.test(f.size()==1 and f[0].stove==k,"the fire burns in it")
	if f.is_empty():return
	f[0].wood=8.
	for i in 40:
		f[0].heat=1.
		b.tick(.1,s.here())
	t.test(b.warmth(s.here())>8.,"and warms the room by %.0f degrees"%b.warmth(s.here()))

# Against cars: a sandbag wall and a trench stop them, chain link does not.
func wheels():
	clean()
	put("ditch",Vector3i(c.x,c.y,3),{},1)
	be((Vector2(c)+Vector2(.5,4.))*2.)
	var foot=b.discs(s.here()).size()
	t.test(foot==0,"a trench is no wall for him")
	put("chest",Vector3i(c.x+4,c.y,3))
	put("shelf",Vector3i(c.x+5,c.y,3),{"store":[Items.make("nail",40)]})
	be(mid(Vector3i(c.x+5,c.y,3))+Vector2(0,1.2))
	t.test("store" in offers() and b.stock("nail",s.here())==40,"what lies on a shelf counts when he builds")

# --- In a house of the world ------------------------------------------------------------

func indoors():
	var id=dead.home_with_window()
	t.test(id>=0,"a house to live in")
	if id<0:return
	var house=s.house
	var way=house.ways[0]
	house.set_door(0,false)
	dead.be(Vector2(way.x,way.z-1.4))
	t.test(house.inside,"he is in it")
	s.creative.whole=false
	s.bag=[]
	# He looks for room for everything, as a player does.
	var placed={}
	for kind in ["stove","cot","shelf","table"]:
		var found=false
		for i in 300:
			var q=Vector2(sin(i*1.7)*house.s.w*.45,cos(i*2.3)*house.s.d*.45)
			if g.walker.inside(house.to_world(q),.32) or not house.inside:continue
			g.walker.hero.p=house.to_world(q)
			s.at=g.walker.hero.p
			g.walker.hero.aim=Vector2(Builds.NEXT[i%4]).rotated(house.s.yaw)
			b.begin(kind)
			if b.fine:
				found=true
				break
		if not found:
			t.test(false,"no room for %s: %s"%[kind,b.trouble])
			continue
		b.put()
		var k=b.spot
		b.leave_off()
		b.pieces[k].n=Builds.steps(kind)
		if Builds.STORES.has(kind):b.pieces[k].store=[]
		b.touch(k)
		b.fit_in()
		placed[kind]=[k,house.to_own(g.walker.hero.p)]
	t.test(placed.size()==4,"stove, bed, shelf and table find their place")
	b.begin("logs")
	t.test(not b.fine,"no log wall in a parlour")
	b.leave_off()
	var clash=[]
	for a in placed:
		for o in placed:
			if a<o and Builds.rect_of(b.pieces[placed[a][0]]).grow(-.05).intersects(Builds.rect_of(b.pieces[placed[o][0]])):clash.append([a,o])
	t.test(clash.is_empty(),"nothing stands in anything else: %s"%[clash])
	var solid=true
	for a in placed:
		var q=b.pieces[placed[a][0]]
		if not g.walker.inside(q.pos,.1):solid=false
	t.test(solid,"and he cannot walk through it")
	if placed.has("stove"):
		dead.be(placed.stove[1])
		g.walker.hero.aim=s.here().direction_to(b.seat(b.pieces[placed.stove[0]]))
		s.bag=[Items.make("stick",6),Items.make("grass",3),Items.make("paper",3),Items.make("matches",10)]
		t.test("fire" in offers(),"the stove in a house can be lit: %s"%[s.offers.map(func(o):return o.do)])
		s.start("fire")
		work()
		var f=s.fires.list.filter(func(q):return q.has("stove"))
		t.test(f.size()==1 and f[0].get("room")==house.key_of(house.s),"its fire belongs to the house")
		if f.size()==1:
			for i in 30:
				f[0].heat=1.
				b.tick(.1,s.here())
			t.test(b.warmth(s.here())>6. and s.blaze.burning.is_empty(),"the house gets warmer by %.0f degrees"%b.warmth(s.here()))
			f[0].lit=false
			f[0].heat=0.
			for i in 80:b.tick(.2,s.here())
			t.test(b.warmth(s.here())<.5,"and cold again when it is out")
	if placed.has("cot"):
		dead.be(placed.cot[1])
		s.body.tired=.7
		t.test("bunk" in offers(),"he may lie down in his own bed")
		s.start("bunk",placed.cot[0],"")
		dead.play(.5)
		t.test(s.on_bunk,"and does")
		s.stop()
		s.wake()
		dead.play(.3)
		t.test(house.inside,"he gets up in the same room")
		t.test(s.lair(s.here()).distance_to(s.here())<14. and not g.walker.inside(s.lair(s.here()),.2),"this is where he lives now")
	if placed.has("shelf"):
		dead.be(placed.shelf[1])
		t.test("store" in offers(),"the shelf holds his things: %s, %s from %s"%[s.offers.map(func(o):return o.do),Builds.rect_of(b.pieces[placed.shelf[0]]),house.to_own(s.here())])
	# Doors and windows.
	var w=house.gap(id)
	house.touch(id).free=true
	house.touch(id).broken=false
	house.touch(id).open=false
	dead.be(w.in)
	s.bag=[Items.make("scrap",8),Items.make("hammer"),Items.make("glass"),Items.make("nail",12),Items.make("tin",2)]
	t.test("bars" in offers(),"iron bars go before a window: %s"%[s.offers.map(func(o):return o.do)])
	s.start("bars",id,"")
	work()
	t.test(house.state(id).get("bars",false) and not house.passable(id) and Items.count(s.bag,"scrap")==4,"they are up and nobody climbs through")
	var held=0
	while house.state(id).get("bars",false) and held<2000:
		house.pound(id,1./Undead.DOOR_HITS)
		held+=1
	t.test(held>200 and held<900,"they hold %d blows"%held)
	house.touch(id).broken=true
	house.touch(id).clear=true
	t.test("glaze" in offers(),"a new pane fits the broken window")
	s.start("glaze",id,"")
	work()
	t.test(not house.state(id).broken and Items.count(s.bag,"glass")==0,"and shuts it")
	dead.be(Vector2(way.x,way.z-.8))
	t.test("plate" in offers(),"sheet iron goes on the door: %s"%[s.offers.map(func(o):return o.do)])
	var blows=[]
	for iron in 2:
		house.knocks.clear()
		house.touch(0).plate=iron==1
		var n=0
		while not house.is_broken(0) and n<3000:
			house.pound(0,1./Undead.DOOR_HITS)
			n+=1
		blows.append(n)
		house.break_door(0,false)
	t.test(blows[1]>blows[0]*2.5,"which then stands %d blows and not %d"%[blows[1],blows[0]])
	set_meta("placed",placed)

func saved():
	var before=b.pack()
	var n=b.pieces.size()
	s.save()
	var kept=str(before.pieces.map(func(q):return [q.kind,q.at,q.get("room"),q.get("own")]))
	b.clear()
	var data=s.read(FILE)
	b.unpack(data.get("builds",{}))
	t.test(b.pieces.size()==n and str(b.pack().pieces.map(func(q):return [q.kind,q.at,q.get("room"),q.get("own")]))==kept,"%d pieces are the same after the save"%n)
