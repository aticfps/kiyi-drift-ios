extends "res://tests/eden.gd"
# The whole story in one go (PART=journey), in three worlds, with nothing handed to him but a
# small radio with a battery: what is heard on which evening, whether the papers turn up in
# the places there really are, whether EDEN can be found and opened, and that it can end.
const Saga=preload("res://life/saga.gd")
const Papers=preload("res://life/papers.gd")
const Landmark=preload("res://world/landmark.gd")
const Genesis=preload("res://world/genesis.gd")
const Eden=preload("res://world/eden.gd")
const Finder=preload("res://world/finder.gd")
const Civic=preload("res://world/civic.gd")
var dial
var talk

func run(tree:SceneTree):
	var kept=[Undead.share,Folk.share]
	Folk.share=1.
	Undead.share=0.
	tree.root.size=Vector2i(896,414)
	g=load("res://coast.tscn").instantiate()
	tree.root.add_child(g)
	g.set_physics_process(false)
	g.set_process(false)
	await tree.process_frame
	s=g.life
	d=s.depths
	s.file=""
	g.opening.end()
	dial=g.hud.life_screen.dial
	talk=g.hud.life_screen.talk
	var ends=["dawn","truth","road"]
	for code in [Genesis.HOME,4711,20261224]:
		g.inhabit(code)
		g.on_action("life_new")
		s.saga.settle()
		s.saga.eden=Eden.find(s.here())
		journey(code,ends.pop_front())
		if s.depths.below:d.go_up()
		g.on_action("home")
	g.inhabit(Genesis.HOME)
	g.queue_free()
	Undead.share=kept[0]
	Folk.share=kept[1]
	await tree.process_frame

func evening(day:float,h:float):
	g.climate.forced=[0.,.2,0.,0.]
	g.climate.jump(day+h/24.)
	g.climate.refresh()
	s.time=g.climate.time

# So long with the set in his hand at this place of the dial.
func listen(mhz:float,seconds:float):
	s.bag=[Items.make("radio",1,{"charge":1.})]
	dial.start({"kind":"radio","item":s.bag[0]})
	dial.tune(mhz)
	for k in roundi(seconds*5.):
		s.time+=.2/Saga.DAY
		dial.step(.2)
	g.hud.life_screen.close()
	dial.stop()

func on_dial(id:String)->Dictionary:
	for o in Saga.STATIONS:if id in o.ids:return o
	return {}

func journey(code:int,end:String):
	var q=s.saga
	var from=s.here()
	var e=q.eden
	t.test(e.has("p") and from.distance_to(e.p)<42000.,"world %d: EDEN lies %.1f km away"%[code,from.distance_to(e.p)/1000.])
	if not e.has("p"):return
	# By ear, from where he woke up, with the small set.
	var nights={}
	var first=floorf(g.climate.time)+1.
	for day in 12:
		for h in [21.4,22.6,23.6]:
			for id in ["first","mara","voss","numbers"]:
				evening(first+day,h)
				var o=on_dial(id)
				if q.heard(id) or not q.on_air(o,0.):continue
				if q.strength(o,0.)<Saga.CLEAR:
					nights[id+" weak"]=snappedf(q.strength(o,0.),.01)
					continue
				listen(o.mhz,95.)
				if q.heard(id):nights[id]=day+1
	t.test(["first","mara","voss","numbers"].all(func(id):return q.heard(id)),"world %d: the voices reach the place he woke up at, with the small radio: %s"%[code,nights])
	papers(code,from)
	# After what he has read, two more.
	for id in ["mara2","voss2"]:
		for day in 6:
			evening(first+13.+day,22.6)
			if not q.heard(id) and q.on_air(on_dial(id),0.):listen(on_dial(id).mhz,95.)
	t.test(q.heard("mara2") and q.heard("voss2"),"world %d: then they say where the door is and how it opens"%code)
	evening(first+20.,11.)
	travel(e.p)
	find_base()
	t.test(base!=null,"world %d: the base stands there"%code)
	if base==null:return
	by_door()
	s.start("deep","code")
	t.test(d.state.open,"world %d: the code opens it"%code)
	s.start("deep","down")
	for id in ["mara","ashcroft"]:
		d.paths_of=-1
		s.house.storey(2)
		s.house.set_floor(2)
		d.people()
		var z=d.who_is(id)
		t.test(z!=null,"world %d: %s is in"%[code,id])
		if z==null:continue
		talk.begin(z)
		for k in 4:talk.do_option(talk.options()[0])
	if end!="road":
		var z=d.who_is({"dawn":"ashcroft","truth":"mara"}[end])
		for k in 2:
			talk.begin(z)
			g.hud.life_screen.open="talk"
			var all=talk.options().filter(func(o):return o[0]=="fate")
			if not all.is_empty():talk.do_option(all[0])
	else:
		d.go_up()
		for k in 2:s.start("fate","road")
		g.walker.hero.p=from if from.distance_to(e.p)>2500. else e.p+Vector2(3000.,0.)
		s.at=g.walker.hero.p
		s.fate.step(1.)
	t.test(s.fate.state.end==end and g.closing.running,"world %d: it ends, %s"%[code,end])
	g.closing.end()
	t.test(s.over=="" and s.on and q.read.size()>=14,"world %d: and he lives on, with %d papers"%[code,q.read.size()])

# To the nearest real place where the next one can lie, a handful of drawers in each.
const SEEK:={"airport":["airport"],"rail":["rail:gar"],"stay":["sight:otogar","city:hotel"],"army":["base","bunker","vault"],"hospital":["city:hospital"],"hall":["city:townhall"],"police":["city:police"],"library":["city:library"]}
const INSIDE:={"rail:gar":"station_hall","base":"barracks"}
func papers(code:int,from:Vector2):
	var way=[]
	var at_=from
	var km=0.
	s.papers.dice.seed=code
	known={}
	for n in 30:
		if s.saga.docs.size()>=9:break
		var next=Papers.DOCS.filter(func(o):return not s.saga.docs.has(o[0]))[0]
		var best={}
		for w in next[1]:
			for kind in SEEK.get(w,[]):
				var p=near_(at_,kind)
				if p!=Vector2.INF and (best.is_empty() or p.distance_to(at_)<best.p.distance_to(at_)):best={"p":p,"kind":kind}
		if best.is_empty():break
		km+=at_.distance_to(best.p)/1000.
		at_=best.p
		way.append([next[0],best.kind,snappedf(km,.1)])
		for k in 8:
			var one=s.papers.at([INSIDE.get(best.kind,best.kind.get_slice(":",1) if ":" in best.kind else best.kind),"room","desk"],at_,"%d %d %s"%[n,k/2,at_.round()])
			if not one.is_empty():s.papers.note(one)
	t.test(s.saga.docs.size()==9 and km<90.,"world %d: all nine secret papers can be found, %d searches, %.0f km: %s"%[code,way.size(),km,way])

# The land is asked for each kind once, from where he began.
var known:={}
func near_(p:Vector2,kind:String)->Vector2:
	if not known.has(kind):known[kind]=all_of(s.here(),kind)
	var out=Vector2.INF
	for q in known[kind]:if q.distance_to(p)>60. and (out==Vector2.INF or q.distance_to(p)<out.distance_to(p)):out=q
	return out

func all_of(p:Vector2,kind:String)->Array:
	if not ":" in kind:
		var q=Vector2i((p/Landmark.WIDE).floor())
		var all=[]
		for x in range(-4,5):for y in range(-4,5):all.append_array(Landmark.of_square(q+Vector2i(x,y)))
		q=Vector2i((p/L.CELL/L.CITY_GRID).floor())
		for x in range(-1,2):for y in range(-1,2):all.append_array(Landmark.of_city(q+Vector2i(x,y)))
		return all.filter(func(o):return o.kind==kind).map(func(o):return o.p)
	# Smaller towns have some of it too; the finder knows the nearest large one.
	var out=[]
	var c=Vector2i((p/L.CELL).floor())
	for x in range(-6,7):for y in range(-6,7):
		var town=L.node(c.x+x,c.y+y)
		if not town.is_empty() and town.size!=4 and kind.get_slice(":",1) in Civic.wanted(town):out.append(town.p)
	if out.size()<2:
		var one=Finder.find(p,kind)
		if one!=Vector2.INF:out.append(one)
	return out
