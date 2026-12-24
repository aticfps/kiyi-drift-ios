extends RefCounted
# Checks of playing in worlds of different seeds, run by tests/check.gd (PART=shelf): the
# pages for them, several side by side on the shelf, the free drive in one of its own, and
# a save that outlasts a newer generator. The worlds themselves: tests/worlds.gd.
const L=preload("res://world/land.gd")
const Genesis=preload("res://world/genesis.gd")
const Chunk=preload("res://world/chunk.gd")
const Builds=preload("res://life/builds.gd")
const Life=preload("res://life/life.gd")
const FILE:="user://sinama.save"
var t
var g
var s
var h

func _init(to):
	t=to

func run(tree:SceneTree):
	Genesis.use(L.HOME)
	var t0=Time.get_ticks_msec()
	g=load("res://coast.tscn").instantiate()
	tree.root.add_child(g)
	await tree.process_frame
	g.set_physics_process(false)
	g.set_process(false)
	await tree.process_frame
	s=g.life
	h=g.hud
	for name in files():DirAccess.remove_absolute(name)
	s.file=FILE
	page()
	shelf()
	free_drive()
	outlast()
	for name in files():DirAccess.remove_absolute(name)
	s.file=""
	Genesis.use(L.HOME)
	print("Went from world to world ",Time.get_ticks_msec()-t0," ms")
	g.free()

func files()->Array:
	var out=[]
	for f in DirAccess.get_files_at("user://"):if f.begins_with("sinama"):out.append("user://"+f)
	return out

func press(p:Vector2):
	t.touch(h,9,p,true)
	t.touch(h,9,p,false)

# --- Playing in them ----------------------------------------------------------------------

func page():
	g.on_action("home")
	press(h.menu_rect(0).get_center())
	var m=h.maker
	t.test(h.mode=="maker" and m.tab=="world" and m.fresh,"a new life begins with its world")
	press(m.pad.button(1).get_center())
	t.test(m.pad.code==L.HOME,"the first world can be asked for")
	press(m.pad.button(0).get_center())
	t.test(m.pad.code!=L.HOME,"or one by lot")
	press(m.pad.field().get_center())
	for k in ["7","7","7","0","0","0","1","1","2"]:press(m.pad.key(m.pad.KEYS.find(k)).get_center())
	press(m.pad.key(9).get_center())
	press(m.pad.key(m.pad.KEYS.find("1")).get_center())
	t.test(m.pad.typing and m.pad.typed=="777000111","or typed on its own keys")
	# In the bare woods; the house of the first night is in tests/arrival.gd.
	m.tale=false
	press(m.go_box().get_center())
	t.test(s.on and L.SEED==777000111 and s.at in L.camps and g.scene.ready_at(s.at,40.),"and the life begins there")
	var held=0
	for c in L.camps:
		var key=Vector2i((c/64.).floor())
		for x in 2:
			for y in 2:
				var near=key+Vector2i(x*(1 if posmod(c.x,64.)>32. else -1),y*(1 if posmod(c.y,64.)>32. else -1))
				for o in Chunk.new().build(near).solids:if Vector2(o.x,o.y).distance_to(c)<o.z+1.:held+=1
	t.test(held==0,"and in none of its %d camps does one wake in a tree"%L.camps.size())
	t.test(s.pack().seed==777000111 and s.pack().made==Genesis.VERSION,"the save knows its world")
	# Walks a little, fells something and looks at the map: all of this world.
	var at=g.walker.hero.p
	t.test(absf(g.walker.hero.body.position.y-L.y(at))<2.5 and L.dist(at)>0.,"he stands on its ground")

# Several worlds at once, each with its own land.
func shelf():
	var first=g.walker.hero.p
	s.forage.taken={Vector2i(1,1):{0:s.time}}
	g.on_action("home")
	t.test(L.SEED==777000111 and h.waiting!="","the menu stays in the world he will go on in")
	press(t.line_of(h,"new"))
	var m=h.maker
	press(m.world_box(0).get_center())
	t.test(h.mode=="maker" and not m.fresh and m.there==777000111,"somebody new wakes in the same world")
	press(m.tab_box(0).get_center())
	press(m.world_box(1).get_center())
	m.pad.choose(L.HOME)
	press(m.go_box().get_center())
	t.test(L.SEED==L.HOME and s.lives==1 and s.forage.taken.is_empty() and s.piles.is_empty(),"or in a new one, where nobody has been")
	g.on_action("home")
	press(t.line_of(h,"worlds"))
	var w=h.worlds
	t.test(h.mode=="worlds" and w.worlds.size()==2 and w.worlds[0].seed==L.HOME and w.worlds[1].seed==777000111,"both are listed")
	var boxes=[w.back_box(),w.new_box(),w.go_box(),w.side(0),w.side(1)]+range(3).map(w.tab_box)+range(7).map(w.row)
	var free=true
	for i in boxes.size():
		free=free and Rect2(Vector2.ZERO,h.size).encloses(boxes[i]) and boxes[i].size.y>=32.
		for k in i:free=free and not boxes[i].intersects(boxes[k])
	t.test(free,"its fields lie side by side on the screen")
	press(w.row(1).get_center())
	press(w.go_box().get_center())
	t.test(s.on and L.SEED==777000111 and g.walker.hero.p.distance_to(first)<3. and s.shelf.list("life")[1].seed==L.HOME,"and he goes on in the other one, where he was")
	g.on_action("home")
	press(t.line_of(h,"worlds"))
	press(w.row(1).get_center())
	press(w.side(1).get_center())
	t.test(w.worlds.size()==2 and w.sure,"giving one up is asked twice")
	press(w.side(1).get_center())
	t.test(w.worlds.size()==1 and w.worlds[0].seed==777000111 and s.shelf.free_slot("life")==1,"then it is gone, and only that one")
	# The creative mode has worlds of its own.
	press(w.tab_box(1).get_center())
	t.test(w.worlds.is_empty(),"none in the creative mode yet")
	press(w.new_box().get_center())
	w.pad.choose(20261223)
	press(w.go_box().get_center())
	t.test(s.creative.on and L.SEED==20261223 and s.shelf.list("life").size()==1,"one is made there")
	g.on_action("creative_new")
	t.test(s.creative.on and L.SEED==20261223 and s.shelf.list("creative").size()==1,"beginning anew keeps to its seed")
	# No old one is ever lost, even past what the page shows.
	g.on_action("home")
	var one=FileAccess.get_file_as_bytes(s.shelf.place("life",0))
	for i in 7:
		s.shelf.store("life")
		var f=FileAccess.open(s.shelf.place("life",0),FileAccess.WRITE)
		f.store_buffer(one)
		f.close()
	t.test(s.shelf.full("life") and range(8).all(func(i):return s.shelf.there(s.shelf.place("life",i))),"a full shelf loses nothing")
	for i in range(1,8):s.shelf.drop("life",i)

func free_drive():
	g.kept_felled={Vector2i(2,2):{0:[0.,g.climate.time]}}
	g.on_action("home")
	press(t.line_of(h,"worlds"))
	var w=h.worlds
	press(w.tab_box(2).get_center())
	t.test(w.pad.code==g.kept_seed and g.kept_seed==L.HOME,"the free drive has a world too")
	w.pad.choose(482113907)
	press(w.go_box().get_center())
	t.test(L.SEED==482113907 and h.mode=="drive" and g.kept_felled.is_empty() and L.dist(g.sim.p)>0. and g.scene.ready_at(g.sim.p,40.),"and drives in another one")
	t.test(absf(L.road_at(g.sim.p)[0])<8.,"on a road")
	g.write_world()
	var kept=g.kept_seed
	g.kept_seed=1
	g.read_world()
	t.test(g.kept_seed==kept,"it is remembered")
	press(Vector2(83,43))
	g.on_action("pause")
	press(h.seed_rect().get_center())
	t.test(h.copied==482113907,"the seed can be copied while he rests")
	g.on_action("home")
	g.on_action("life")
	t.test(L.SEED==777000111 and s.on,"and the survivor is where he belongs")
	g.on_action("home")
	g.on_action("free")
	t.test(L.SEED==482113907,"and back again")
	g.on_action("home")
	g.settle_free(L.HOME)

# --- Older saves --------------------------------------------------------------------------

# The hardest case: the generator has changed so much that nothing is where it was. A save
# of one world is opened as if a newer version had made another one of the same seed.
func outlast():
	g.on_action("life")
	var camp=s.at
	# A hut with a fence in it, a car beside, the ground under it known.
	var here=Vector2i((camp/Builds.CELL).floor())+Vector2i(4,3)
	for x in 3:
		for z in 2:
			var k=Vector3i(here.x+x,here.y+z*2,Builds.ALONG)
			s.builds.pieces[k]={"kind":"logs","at":k,"n":Builds.steps("logs"),"hp":1.,"daub":0,"level":snappedf(L.y(Builds.middle(k)),.01),"open":false,"turn":0,"day":0.}
	g.on_action("home")
	g.on_action("life")
	var data=bytes_to_var(var_to_bytes(s.pack()))
	t.test(data.builds.pieces.size()==6 and data.builds.pieces.all(func(q):return q.has("soil")),"the ground under a base is remembered")
	s.unpack(data)
	t.test(s.yard.is_empty() and not s.keeper.shaken,"in the same version nothing is touched")
	s.felled={Vector2i(5,5):{1:[0.,s.time]},Vector2i(6,5):{1:[0.,s.time]}}
	data=bytes_to_var(var_to_bytes(s.pack()))
	g.on_action("home")
	# Into the middle of a city, by its houses, and at the wrong height.
	Genesis.use(L.HOME)
	var city=L.city_of(0,0)
	var houses=Chunk.new().build(Vector2i((city.p/64.).floor())+Vector2i(3,2)).props.filter(func(v):return v.kind=="house")
	var gap=Vector2i(((houses[0].solids[0]-Vector3(camp.x,camp.y,0.))/Builds.CELL).round().x,((houses[0].solids[0]-Vector3(camp.x,camp.y,0.))/Builds.CELL).round().y)-Vector2i(4,3)
	var moved=[]
	for q in data.builds.pieces:
		q.at+=Vector3i(gap.x,gap.y,0)
		moved.append(q)
	data.builds.pieces=moved
	data.at=camp+Vector2(gap)*Builds.CELL
	data.home={}
	data.beside={}
	data.seed=L.HOME
	data.made=Genesis.VERSION-1
	data.yard={}
	data.floor=-1
	var lifted=data.builds.pieces.map(func(q):return q.level-q.soil)
	Life.put_down(FILE,var_to_bytes(data))
	Genesis.use(777000111)
	g.on_action("life")
	t.test(L.SEED==L.HOME and s.builds.pieces.size()==6,"a save from an older generator opens")
	# It moves as one, so on another slope one end may stand a little off the ground.
	var off=s.builds.pieces.values().map(func(q):return q.level-L.y(Builds.middle(q.at)))
	off.sort()
	# They stood a little above the ground before as well.
	lifted.sort()
	t.test(off.size()==6 and lifted.size()==6 and absf(off[2]+off[3]-lifted[2]-lifted[3])<.3 and off[5]-off[0]<2.5,"his walls stand on the ground as it is now (%.2f to %.2f m, before %.2f to %.2f)"%[off[0],off[5],lifted[0],lifted[5]])
	var blocked=0
	for q in s.builds.pieces.values():
		var p=Builds.middle(q.at)
		for o in g.scene.solids_near(p,5.):if p.distance_to(Vector2(o.x,o.y))<o.z+.9:blocked+=1
	var bare=0
	Chunk.yard={}
	for q in s.builds.pieces.values():
		var p=Builds.middle(q.at)
		var d=Chunk.new().build(Vector2i((p/64.).floor()))
		for list in [d.solids]+d.props.map(func(v):return v.solids):
			for o in list:if p.distance_to(Vector2(o.x,o.y))<o.z+.9:bare+=1
	Chunk.yard=s.yard.duplicate()
	print("In the way of an old base: ",bare,", after making room: ",blocked)
	t.test(blocked==0 and bare>0,"no house and no tree has come into it")
	t.test(not g.walker.inside(g.walker.hero.p,.2) and L.dist(g.walker.hero.p)>0.,"nobody wakes in a wall")
	t.test(s.pack().made==Genesis.VERSION and not s.pack().yard.is_empty(),"from now on it is a save of this version")
	# Chunks that came out differently lose what is known by number, others keep it.
	var k=g.scene.key_of(g.walker.hero.p)
	var other=k+Vector2i(1,0)
	s.felled.clear()
	s.felled[k]={0:[0.,s.time]}
	s.felled[other]={0:[0.,s.time]}
	s.forage.taken={k:{0:s.time},other:{0:s.time}}
	var marks=s.pack().prints
	t.test(marks.has(k) and marks.has(other) and marks.size()==2,"the changed chunks are marked in the save")
	s.keeper.prints[k]+=1
	g.scene.windfall.use(s.felled,s.yard,s.keeper.prints.duplicate(),s.keeper.beside)
	g.scene.update(g.walker.hero.p,70.)
	t.test(not s.felled.has(k) and not s.forage.taken.has(k) and s.felled.has(other) and s.forage.taken.has(other),"what is known by number goes only where the count is another")
	g.on_action("home")
