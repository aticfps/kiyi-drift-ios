extends RefCounted
# Checks of the tools (PART=tools): each one is found, made, held, heard and drawn, does its
# own work faster, wears by it, runs dry and is mended.
const L=preload("res://world/land.gd")
const Items=preload("res://life/items.gd")
const Loot=preload("res://life/loot.gd")
const Fight=preload("res://life/fight.gd")
const Tools=preload("res://life/tools.gd")
const Works=preload("res://life/works.gd")
const Folk=preload("res://life/folk.gd")
const Recipes=preload("res://life/recipes.gd")
const Body=preload("res://life/body.gd")
const F=preload("res://life/figure.gd")
const FILE:="user://check_tools.save"
const NEW:=["pickaxe","iron_pick","sledge","screwdriver","pliers","multitool","rake","pitchfork","scythe","tape","chainsaw","power_drill","grinder"]
var t
var g
var s

func _init(to):
	t=to

func run(tree:SceneTree):
	var t0=Time.get_ticks_msec()
	g=load("res://coast.tscn").instantiate()
	tree.root.add_child(g)
	await tree.process_frame
	g.set_physics_process(false)
	g.set_process(false)
	s=g.life
	s.file=FILE
	g.on_action("life")
	await tree.process_frame
	known()
	picture()
	speeds()
	trees()
	rocks()
	machines()
	wrecks()
	mending()
	poses()
	grips()
	lines()
	saved()
	s.file=""
	for name in [FILE,FILE+".old"]:DirAccess.remove_absolute(name)
	print("Played tools ",Time.get_ticks_msec()-t0," ms")
	g.hud=null
	g.queue_free()
	await tree.process_frame

func hands(ids:Array):
	s.stop()
	s.doing={}
	s.bag=[]
	s.body=Body.new(4)
	for id in ids:s.bag.append(s.creative.thing(id))

func known():
	var lost=NEW.filter(func(id):return not Items.DEF.has(id) or not Folk.WORTH.has(id) or not g.hud.life_screen.GOOD.has(id))
	t.test(lost.is_empty(),"every new tool has a name, a price and a word of what it is for %s"%str(lost))
	var text=FileAccess.get_file_as_string("res://life/loot.gd")
	var nowhere=NEW.filter(func(id):return text.count('"%s":'%id)==0 and Recipes.maker(id)=="")
	t.test(nowhere.is_empty(),"each can be found or made %s"%str(nowhere))
	var bare=Works.TOOL.keys().filter(func(k):return Works.TOOL[k]=="")
	t.test(bare.is_empty() and ["pick","sledge","driver","pliers","rake","fork"].all(func(k):return Works.TOOL.has(k)),"the kinds have names")
	var fx=g.fx
	var silent=[]
	for w in Tools.WAYS:
		for q in Tools.WAYS[w].sound+([Tools.WAYS[w].after] if Tools.WAYS[w].has("after") else []):
			if not fx.BANK.has(q):silent.append(q)
	if not fx.BANK.has("tool_chainsaw_start"):silent.append("start")
	t.test(silent.is_empty(),"each way of working is heard %s"%str(silent))

func picture():
	var model=g.walker.figure
	var sizes=[]
	for id in NEW+["saw","flint_saw","wrench"]:
		if id=="tape":continue
		model.hold("")
		model.hold(id)
		var mesh=model.tool.mesh
		sizes.append([id,mesh.get_aabb().size.length() if mesh!=null else 0.])
	model.hold("")
	var empty=sizes.filter(func(q):return q[1]<.12 or q[1]>2.2)
	t.test(empty.is_empty(),"each is seen in the hand %s"%str(empty))

# The right tool against bare hands or the old one.
func speeds():
	var pairs=[["quarry",[],["pickaxe"],null],["quarry",["pickaxe"],["pickaxe","sledge"],null],["weed",[],["rake"],null],["clear",[],["rake"],null],["manure",["shovel"],["pitchfork"],null],["reap",["sickle"],["scythe"],null],["mow",["sickle"],["scythe"],null],["raze",["crowbar"],["sledge"],null],["service",["wrench"],["wrench","screwdriver","pliers"],null],["mechanic",["wrench"],["wrench","pliers"],null],["dig",[],["shovel"],null],["grub",["stone_axe"],["stone_axe","pickaxe"],null]]
	var slow=[]
	for q in pairs:
		hands(q[1])
		var before=s.tools.gain(q[0],q[3])
		hands(q[2])
		if s.tools.gain(q[0],q[3])<before*1.1 and not (q[0]=="quarry" and q[1].has("pickaxe")):slow.append(q[0])
	t.test(slow.is_empty(),"each speeds up its own work %s"%str(slow))
	hands(["multitool"])
	t.test(s.works.power("knife")==1.4 and s.works.power("driver")==.7 and s.works.power("pliers")==.7 and s.works.tool("driver").id=="multitool","the pocket knife stands in for three")
	hands(["multitool","screwdriver"])
	t.test(s.works.tool("driver").id=="screwdriver","but gives way to the real thing")
	hands([])
	t.test(s.works.power("pick")==0. and s.tools.manner("quarry",null).is_empty(),"without tools the old way stays")

func beside(p:Vector2):
	g.walker.hero.p=p
	g.walker.velocity=Vector2.ZERO
	g.view_on_foot(0.,true)
	g.scene.update(p,90.)
	g.scene.finish()

func a_tree(k0:=0)->Array:
	var at=g.walker.hero.p
	var seen=0
	for k in g.scene.chunks:
		var entry=g.scene.chunks[k]
		for i in entry.trees.size():
			var row=entry.trees[i]
			if entry.down.has(i) or row[3]<4. or L.slope(row[0]).length()>.3:continue
			if seen==k0:
				g.walker.hero.p=row[0]+Vector2(.6,.5)
				var got=s.works.tree_at(g.walker.hero.p)
				if got.is_empty() or got[1]!=i or got[0]!=k:continue
				return got
			seen+=1
	g.walker.hero.p=at
	return []

func work(what:String,arg)->float:
	s.start(what,arg,"")
	if s.doing.is_empty():return -1.
	var hours=s.doing.worked
	var n=0
	while not s.doing.is_empty() and n<9000:
		g._physics_process(1./60.)
		n+=1
	return hours

func trees():
	beside(t.spot(func(q):return L.dist(q)>30. and absf(L.road_at(q)[0])>40. and L.slope(q).length()<.12 and L.sample(q)[3]>.85 and L.alpine(q)<.01,Vector2.ZERO,30.))
	var tree=a_tree()
	if tree.is_empty():
		t.test(false,"a tree to cut")
		return
	hands([])
	var none=s.works.tree_offers(g.walker.hero.p).any(func(o):return o.do=="fell")
	hands(["saw"])
	var offer=s.works.tree_offers(g.walker.hero.p).filter(func(o):return o.do=="fell")
	t.test(not none and offer.size()==1 and s.tools.manner("fell",tree).move=="saw","a saw fells a tree as well, sawing")
	var by_saw=s.works.hours_of("fell",tree)
	hands(["chainsaw","axe"])
	offer=s.works.tree_offers(g.walker.hero.p).filter(func(o):return o.do=="fell")
	t.test(offer.size()==2 and offer[1].text=="MOTORLA KES","the machine is a choice of its own")
	var fast=s.works.hours_of("fell",offer[1].arg)
	t.test(fast<s.works.hours_of("fell",offer[0].arg)*.5 and fast<by_saw*.3,"and %.0f times faster than a hand saw"%(by_saw/maxf(.001,fast)))
	s.wild.din=0.
	var chain=s.find("chainsaw")
	var had=chain.petrol
	var axe=s.find("axe").left
	s.start("fell",offer[1].arg,"")
	t.test(not s.doing.is_empty() and s.doing.how.move=="buzz" and s.works.in_hand()=="chainsaw" and g.walker.motion.gesture=="buzz","it is held and shakes him")
	t.test(s.wild.din>=130.,"everybody hears it: %d m"%int(s.wild.din))
	var n=0
	while not s.doing.is_empty() and n<9000:
		g._physics_process(1./60.)
		n+=1
	var entry=g.scene.chunks[tree[0]]
	t.test(entry.down.has(tree[1]) and chain.petrol<had and chain.left<Items.DEF.chainsaw.uses and s.find("axe").left==axe,"the tree lies, petrol went %.2f to %.2f L, the axe is as sharp as before"%[had,chain.petrol])
	# An interrupted cut costs its share.
	var second=a_tree()
	if second.is_empty():return
	chain.petrol=.4
	s.start("fell",second+["chainsaw"],"")
	for k in 40:g._physics_process(1./60.)
	s.stop()
	t.test(chain.petrol<.4 and chain.petrol>.3,"a cut that is broken off costs petrol too")
	chain.petrol=0.
	t.test(s.works.tree_offers(g.walker.hero.p).filter(func(o):return o.do=="fell").size()==1 and s.tools.motor("chainsaw").is_empty(),"empty, it cuts nothing")

func rocks():
	var rock=[]
	for k in g.scene.chunks:
		if not g.scene.chunks[k].rocks.is_empty() and rock.is_empty():rock=[k,0,g.scene.chunks[k].rocks[0]]
	if rock.is_empty():
		t.test(false,"a rock near by")
		return
	hands([])
	g.walker.hero.p=rock[2][0]+Vector2(rock[2][1]+.3,0.)
	var none=s.works.tree_offers(g.walker.hero.p).any(func(o):return o.do=="quarry")
	hands(["pickaxe"])
	g.walker.hero.p=rock[2][0]+Vector2(rock[2][1]+.3,0.)
	var some=s.works.tree_offers(g.walker.hero.p).any(func(o):return o.do=="quarry")
	t.test(not none and some,"a pick breaks rock without a stone in the hand")
	var left=s.find("pickaxe").left
	s.piles=[]
	work("quarry",rock)
	var got=Items.count(s.bag,"stone")
	for q in s.piles:got+=Items.count(q.things,"stone")
	t.test(got==5 and s.find("pickaxe").left<left,"five stones, and the pick wears")

func machines():
	hands(["power_drill","hammer"])
	var kinds=s.builds.KIND
	var kind=""
	for k in kinds:if kind=="" and Tools.wooden(kinds[k]):kind=k
	var at=Vector3i(9999,9999,0)
	s.builds.pieces[at]={"kind":kind}
	var quick=s.tools.gain("build",at)
	t.test(quick>1.3 and s.tools.manner("build",at).id=="power_drill","a charged drill puts up a %s faster"%kind)
	s.find("power_drill").charge=0.
	t.test(s.tools.gain("build",at)<=1. and s.tools.manner("build",at).get("id","")!="power_drill","a flat one does not")
	s.builds.pieces.erase(at)
	var d=s.find("power_drill")
	s.power.charge_radio(Vector3i(s.builds.cell_of(s.here()).x,s.builds.cell_of(s.here()).y,0),2.)
	t.test(d.charge>.9,"a running generator fills it: %.2f"%d.charge)
	d.charge=.5
	s.tools.burn("power_drill",.4)
	t.test(d.charge<.5 and d.left<Items.DEF.power_drill.uses,"work empties and wears it")
	hands(["chainsaw","canister"])
	var c=s.find("chainsaw")
	c.petrol=0.
	var can=s.find("canister")
	var had=can.petrol
	t.test(s.tools.uses(c).any(func(u):return u[1]=="fillup"),"the bag offers to fill it")
	s.tools.fill_up(c)
	t.test(is_equal_approx(c.petrol,Tools.TANK) and absf(had-can.petrol-Tools.TANK)<.011,"from the canister, litre for litre")

func wrecks():
	hands(["grinder"])
	var place=["container",Vector2(1234.5,-77.),1.]
	var key=s.key_of(place)
	s.searched[key]={"things":[],"day":1.}
	t.test(s.tools.wreck_offer(place,s.searched[key]).size()==1,"a searched wreck can be cut up")
	s.piles=[]
	s.tools.cut_up(place)
	var got=Items.count(s.bag,"scrap")
	for q in s.piles:got+=Items.count(q.things,"scrap")
	t.test(got>=5 and s.tools.wreck_offer(place,s.searched[key]).is_empty(),"once, for %d pieces of iron"%got)
	s.tools.cut_up(place)
	var more=Items.count(s.bag,"scrap")
	for q in s.piles:more+=Items.count(q.things,"scrap")
	t.test(more==got,"and not twice")
	s.searched.erase(key)
	var locked=["shed",Vector2(500.25,40.),1.]
	s.body.health=1.
	s.doing={"do":"force","arg":locked,"left":0.,"secs":1.}
	s.finish()
	t.test(s.searched.has(s.key_of(locked)) and s.body.wounds.is_empty() and s.find("grinder").charge<1.,"a lock is cut without a scratch")
	s.searched.erase(s.key_of(locked))

func mending():
	hands(["axe","tape"])
	var a=s.find("axe")
	t.test(not s.tools.can_fix(a),"a good axe needs nothing")
	var all=Items.DEF.axe.uses
	a.left=int(all*.1)
	t.test(s.tools.uses(a).any(func(u):return u[1]=="fixup"),"a worn one can be mended")
	s.tools.fixup(a)
	t.test(a.left>all*.45 and a.fixed==1 and s.find("tape").left==Items.DEF.tape.uses-1,"with tape: %d of %d"%[a.left,all])
	for k in 12:
		a.left=1
		s.tools.fixup(a)
	hands([])
	a.left=1
	a.fixed=6
	s.bag=[a,Items.make("stick",3),Items.make("lace",3)]
	s.tools.fixup(a)
	t.test(a.left<=roundi(all*pow(.9,6)) and a.fixed==7 and Items.count(s.bag,"stick")==2,"less every time, also with wood and a strap")
	hands(["grinder"])
	var i=s.find("grinder")
	i.left=5
	s.bag.append_array([Items.make("scrap",2),Items.make("wire",2)])
	var cannot=s.tools.can_fix(i)
	s.bag.append(s.creative.thing("screwdriver"))
	t.test(not cannot and s.tools.can_fix(i),"a machine wants a screwdriver")

# Every way of moving stays a body: no joint past what one can do, and it returns to its start.
func poses():
	var m=g.walker.motion
	var odd=[]
	var still=[]
	for what in ["saw","dig","mow","rake","tap","turn","buzz"]:
		var seen=[]
		for k in 21:
			m.stroke=k/20.
			m.clock=k*.05
			var q=F.stand()
			m.labour(q,1.,what)
			for v in q:if not is_finite(v) or absf(v)>3.:odd.append(what)
			seen.append(q)
		var far=0.
		var jump=0.
		for k in range(1,21):
			for j in seen[k].size():
				jump=maxf(jump,absf(seen[k][j]-seen[k-1][j]))
				far=maxf(far,absf(seen[k][j]-seen[0][j]))
		if far<.08 and what!="buzz":still.append(what)
		if jump>.75:odd.append("%s %.2f"%[what,jump])
	t.test(odd.is_empty(),"the seven ways of working move smoothly %s"%str(odd))
	t.test(still.is_empty(),"and do move %s"%str(still))

# Both fists stay on the handle through the whole stroke, and what works the ground reaches it.
func grips():
	var m=g.walker.motion
	var f=g.walker.figure
	var off=[]
	var high=[]
	for q in [["mow","scythe",Vector3(-.3,-1.02,0)],["rake","rake",Vector3(0,-.9,.09)],["dig","shovel",Vector3(0,-1.02,0)],["dig","pitchfork",Vector3(0,-1.02,0)],["hew","sledge",Vector3(0,-.66,0)],["hew","pickaxe",Vector3(0,-.6,0)],["hew","hoe",Vector3(0,-.74,.1)],["chop","axe",Vector3(0,-.5,0)],["buzz","chainsaw",Vector3(0,-.5,0)]]:
		f.hold(q[1])
		m.stance=""
		m.act(q[0],99.)
		var low=INF
		for k in 21:
			m.stroke=k/20.
			for i in (30 if k==0 else 1):m.tick(.05 if k==0 else .0001)
			low=minf(low,f.place(F.FORE_R,F.FIST_R+q[2]).y)
			var gap=f.place(F.FORE_L,F.FIST_L).distance_to(f.place(F.FORE_R,F.FIST_R+F.GRIP[q[1]]*(.3+.7*f.slid)))
			if gap>.08:off.append("%s %.2f"%[q[1],gap])
		if q[0] in ["mow","rake","dig"] and absf(low)>.22:high.append("%s %.2f"%[q[1],low])
	f.hold("")
	m.act("",0.)
	t.test(off.is_empty(),"two hands on every handle %s"%str(off))
	t.test(high.is_empty(),"scythe, rake and shovel work at the ground %s"%str(high))

# What the screens say.
func lines():
	hands(NEW)
	var where=s.creative.stock().filter(func(q):return q[0].id in NEW and q[0].id!="tape").filter(func(q):return q[1]!="ALET").map(func(q):return q[0].id)
	t.test(where.is_empty(),"the free mode keeps them with the tools %s"%str(where))
	var recipes=["iron_pick","sledge","pitchfork","scythe","pliers","screwdriver","rake"]
	t.test(recipes.all(func(id):return Recipes.ALL.has(id) and Recipes.RANK.has(id) and Items.DEF.has(id)),"seven of them can be made")
	var strong=["pickaxe","sledge","scythe","pitchfork"]
	t.test(strong.all(func(id):return Fight.HAND.has(id) and Fight.HAND[id].breath>.08),"the heavy ones are weapons that tire")

func saved():
	hands(["chainsaw","grinder","axe"])
	s.find("chainsaw").petrol=.21
	s.find("grinder").charge=.33
	s.find("axe").fixed=2
	var kept=bytes_to_var(var_to_bytes(s.pack()))
	s.bag=[]
	s.unpack(kept)
	t.test(s.find("chainsaw").petrol==.21 and s.find("grinder").charge==.33 and s.find("axe").fixed==2,"petrol, charge and mends are kept")
