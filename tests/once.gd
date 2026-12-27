extends RefCounted
# Checks of the six days before everything (PART=once, life/once.gd): that they can be played
# from the first to the last, that nobody has to choose, that no save and no land is changed
# by them, that they can be left at any time, and what is found of them seven years later.
const L=preload("res://world/land.gd")
const Genesis=preload("res://world/genesis.gd")
const Era=preload("res://world/era.gd")
const Tale=preload("res://life/tale.gd")
const Place=preload("res://life/once_place.gd")
const Chronicle=preload("res://world/chronicle.gd")
const Items=preload("res://life/items.gd")
const DIR:="user://once_test"
var t
var g
var o

func _init(to):t=to

func run(tree:SceneTree):
	g=load("res://coast.tscn").instantiate()
	tree.root.add_child(g)
	for k in 3:await tree.process_frame
	g.set_physics_process(false)
	g.set_process(false)
	o=g.once
	words()
	DirAccess.make_dir_recursive_absolute(DIR)
	for f in DirAccess.get_files_at(DIR):DirAccess.remove_absolute(DIR+"/"+f)
	# Somebody lives here already.
	g.life.file=DIR+"/life.save"
	g.on_action("life_new")
	g.life.save()
	var life_before=FileAccess.get_file_as_bytes(g.life.file)
	g.on_action("home")
	var key=Vector2i.ZERO
	for x in range(-3,4):
		var n=L.node(x,0)
		if not n.is_empty() and n.size>1:key=g.scene.key_of(n.p)
	var land_before=land(key)
	o.file=DIR+"/once.save"
	t.test(o.waiting()==Tale.say("once.menu.new") and "before" in g.hud.title.lines().map(func(q):return q[0]) and g.hud.title.lines().size()<=6,"the menu has a line of its own for it, and still room for all")
	await g.on_action("before")
	t.test(o.on and not g.life.on and g.hud.mode=="foot" and not g.paused and g.walker.active,"it begins, and nobody's life is on")
	t.test(Era.whole==1. and land(key)!=land_before,"the land is the one of seven years before")
	t.test(L.SEED==Genesis.HOME and o.place!=null and Place.Identity.of(o.place.town).square=="anatolian","in the world of the life that waits, in a town with a café on its square")
	var again=Place.from(o.place.pack())
	t.test(again.o==o.place.o and again.lot==o.place.lot and again.town.name==o.place.town.name,"the place is found again from what is written down")
	t.test(not g.at_large() and not "season" in g.hud.options().map(func(q):return q[0]) and g.hud.options().size()==0,"no switches of the free drive")
	g.lights.tick(.1,g)
	t.test(g.lights.lens[0]<=0. and g.lights.lens[1]<=0.,"a car that is not there throws no light")
	g.on_action("pause")
	t.test(g.hud.options().map(func(q):return q[0])==["play","restart","home"] and g.paused,"the pause offers to go on, to begin the day again and the menu")
	g.on_action("map")
	t.test(g.hud.mode=="pause","and no map")
	g.on_action("restart")
	t.test(o.on and o.step_==0 and not g.paused and g.hud.mode=="foot","the day begins again")
	screen()
	soft_edge()
	await play(tree,1)
	# Left in the middle, he goes on with the day he was in.
	g.on_action("home")
	t.test(not o.on and Era.whole==0. and g.hud.mode=="home" and o.people==null and o.props==null and not g.life.surge.steady and g.climate.forced.size()!=8,"in the menu nothing is left of it %s"%[[o.on,Era.whole,g.hud.mode,o.people==null,o.props==null,g.life.surge.steady,g.climate.forced]])
	t.test(land(key)==land_before,"and the land is as it was, to the last corner")
	t.test(o.waiting()=="12. GÜN","the menu says which day comes next: "+o.waiting())
	var kept=o.state.duplicate(true)
	o.read()
	t.test(o.state.hash()==kept.hash() and o.state.chapter==1 and o.state.choices==[0],"it is read again from its file")
	damaged(kept)
	await g.on_action("before")
	t.test(o.state.chapter==1 and o.step_==0,"and goes on with that day")
	for day in [1,2,3,4]:
		if day==3:solid()
		await play(tree,day+1)
	await play(tree,6)
	await play(tree,7)
	t.test(o.ending and o.state.chapter==0 and o.state.legacy.choices==[0,1,1,0,1,2],"all of it has been played: %s"%[o.state.legacy.get("choices")])
	for k in 20:o.draw(.1)
	t.test(o.dim>=1. and g.hud.once_page.touch(g.hud.once_page.ends().get_center()) and not o.on,"the last page leads to the menu")
	t.test(o.waiting()==Tale.say("once.menu.done"),"and the menu knows")
	t.test(FileAccess.get_file_as_bytes(g.life.file)==life_before,"the life that waits has not been touched")
	await traces(tree)
	g.on_action("home")
	g.life.file=""
	o.file=""
	g.queue_free()
	await tree.process_frame

# A piece of the land as it is built now.
func land(key:Vector2i)->int:
	var d=g.scene.Chunk.new().build(key)
	return hash([d.ground.verts,d.ground.colors,d.shadow.verts,d.shadow.colors,d.flat.verts])

func words():
	var W=load("res://life/once_tr.gd").WORDS
	var bad=[]
	for day in range(1,7):
		var q=W["once.%d.ask"%day]
		if q.size()!=4 or W["once.%d.did"%day].size()!=3 or W["echo.%d"%(day-1)].size()!=3:bad.append(day)
		for r in q.slice(1):if r.size()!=2 or r[0].length()>17 or r[1].length()>34:bad.append(r)
	var all=[]
	var stack=W.values()
	while not stack.is_empty():
		var q=stack.pop_back()
		if q is Array:stack.append_array(q)
		else:all.append(q)
	t.test(bad.is_empty() and all.size()>150 and all.all(func(q):return q is String and q!="" and not "cami" in q.to_lower()),"every day has three ways to answer, each with an end and a trace %s"%[bad])
	var left=W["once.end.left"]
	t.test(left.size()==6 and left.all(func(q):return q.size()==3),"the last page has a line for each of them")

func screen():
	var p=g.hud.once_page
	o.ask={"q":"?","rows":[["A","a"],["B","b"],["C","c"]],"left":1.,"secs":9.,"on":-1,"shown":0.}
	var ok=true
	for i in 3:
		var r=p.row(i)
		ok=ok and r.size.y>=44. and r.position.x>=59. and r.end.x<=g.hud.size.x-59. and r.end.y<=g.hud.size.y-20. and (i==0 or r.position.x-p.row(i-1).end.x>=8.)
	t.test(ok,"the three answers are wide enough for a thumb and clear of the notch")
	var step=o.step_
	t.test(p.touch(p.row(1).get_center()) and o.step_==step and not o.ask.is_empty(),"a finger that was already on its way chooses nothing")
	o.ask={}

# He is not kept by a wall, but he does not get out either.
func soft_edge():
	var was=g.walker.hero.p
	g.walker.hero.p=o.place.v(o.REACH+1.,0.)
	var out=(g.walker.hero.p-o.place.o).normalized().rotated(g.walker.YAW)
	var side=out.orthogonal()
	t.test(o.kept_in(out).length()<.05 and o.kept_in(-out)==-out and o.kept_in(side).length()>.95,"the town holds him, but not when he turns back")
	o.queue=[]
	o.warned=0.
	g.walker.hero.p=was

# Two seconds against every parked car from both sides: he does not get through any of them.
func solid():
	var hero=g.walker.hero
	var was=hero.p
	var through=[]
	var tried=0
	for c in o.cars.cars.filter(func(q):return q.get("parked",false)):
		for side in [-1.,1.]:
			var n=c.w.rotated(c.get("skew",0.)).orthogonal()*side
			hero.p=c.p+n*2.1
			g.walker.gather(hero.p,g.scene.version)
			g.walker.extra=[]
			if g.walker.inside(hero.p,.34):continue
			tried+=1
			for k in 240:
				o.collide(hero.p)
				g.walker.move(-n*1.6/120.)
			if (hero.p-c.p).dot(n)<.9:through.append([c.kind,side,snappedf((hero.p-c.p).dot(n),.01)])
	t.test(tried>=4 and through.is_empty(),"no car lets him through, pushed from %d sides %s"%[tried,through])
	hero.p=was

# One day from its first to its last moment. Which way he decides differs from day to day; the
# third one decides nothing.
func play(tree:SceneTree,day:int):
	var chapter=o.state.chapter
	t.test(chapter==day-1,"day %d follows"%day)
	var most=[0,0]
	var bad=[]
	var guard=0
	var chosen=-1
	var said={}
	# Those on the chairs of the café sit among its tables.
	g.walker.extra=[]
	var stuck=o.people.all.filter(func(q):return not q.clip.begins_with("sit") and g.walker.inside(q.p,.12,g.scene.solids_near(q.p,4.)))
	t.test(stuck.is_empty() and not g.walker.inside(g.walker.hero.p,.27,g.scene.solids_near(g.walker.hero.p,4.)),"day %d: nobody stands in a wall %s"%[day,stuck.map(func(q):return q.p-o.place.o)])
	while o.state.chapter==chapter and not o.ending and guard<6000:
		guard+=1
		var b=o.beat()
		most=[maxi(most[0],o.people.all.filter(func(a):return not a.get("gone",false)).size()),maxi(most[1],o.cars.cars.size())]
		if b.has("at") and not o.busy() and o.quiet():
			var at=b.at
			if not b.has("use") or at.distance_to(g.walker.hero.p)>1.:
				g.walker.extra=[]
				var p=stand_near(at,b.get("near",b.get("reach",1.8))-.1)
				if p==Vector2.INF:
					if not o.step_ in bad:bad.append(o.step_)
				else:g.walker.hero.p=p
			o.find_offer()
			if b.has("use"):
				if not o.offer.get("beat",false):
					if not [day,o.step_] in bad:bad.append([day,o.step_])
					break
				o.press()
		if not o.ask.is_empty() and o.ask.shown>=1. and day!=3:
			chosen=(day-1)%3
			g.hud.once_page.touch(g.hud.once_page.row(chosen).get_center())
		if not o.line.is_empty():said[o.line.text]=true
		o.draw(.1)
		if guard%50==0:await tree.process_frame
	t.test(bad.is_empty() and guard<6000,"day %d is played to its end in %d s, and he gets to everything %s"%[day,guard/10,bad])
	t.test(most[0]<=45 and most[1]<=12,"with no more in the street than a phone can carry: %d people, %d cars"%most)
	if day<7:t.test(said.size()>=(8 if day<6 else 4) and not said.keys().any(func(q):return "{" in q),"and %d things are said"%said.size())
	if day==3:t.test(o.state.choices.size()==3,"who does not decide has decided as well")

func stand_near(at:Vector2,far:float)->Vector2:
	for i in 10:
		for k in 16:
			var p=at+Vector2.from_angle(k*TAU/16.)*far*i/9.
			if not g.walker.inside(p,.3,g.scene.solids_near(p,4.)) and not o.solids.any(func(q):return p.distance_to(Vector2(q.x,q.y))<q.z+.3):return p
	return Vector2.INF

# A file cut short is not taken for a day that was played.
func damaged(kept:Dictionary):
	var raw=FileAccess.get_file_as_bytes(o.file)
	for name in [o.file,o.file+".old"]:
		var f=FileAccess.open(name,FileAccess.WRITE)
		f.store_buffer(raw.slice(0,raw.size()/2))
		f.close()
	o.read()
	t.test(o.state.chapter==0 and o.state.legacy.is_empty(),"a damaged file begins anew and complains about nothing")
	o.state=kept
	o.save()

func traces(tree:SceneTree):
	var life=g.life
	g.on_action("life")
	var e=life.echo
	var was=o.state.legacy
	t.test(e.here() and life.atlas.found.values().has(Tale.say("echo.mark")),"in the main game the town is marked on the map")
	g.scene.update(e.place.o,999.)
	g.scene.finish()
	e.tick(e.place.o)
	t.test(e.papers.size()==6 and e.node!=null,"six papers lie there")
	var got=[]
	for q in e.papers:
		var p=q.p
		var list=e.offers(p)
		if list.size()==1 and list[0].arg==q.about:got.append(q.about)
	t.test(got==["echo.0.0","echo.1.1","echo.2.1","echo.3.0","echo.4.1","echo.5.2"],"each the one that belongs to what he did %s"%[got])
	var reach=e.papers.all(func(q):
		for k in 16:
			var p=q.p+Vector2.from_angle(k*TAU/16.)*1.5
			if not g.walker.inside(p,.3,g.scene.solids_near(p,4.)):return true
		return false)
	t.test(reach,"and he gets to all of them")
	var many=life.saga.read.size()
	for q in e.papers:e.read(q.about)
	e.read(e.papers[0].about)
	t.test(life.saga.read.size()==many+6 and life.papers.entries().all(func(q):return not "{" in q.text[0]),"read once, they stand among his papers")
	var mine=was.homes.mine
	var next=was.homes.next
	t.test(mine.key!=Vector2i.ZERO and next.key!=Vector2i.ZERO and mine.key!=next.key,"two houses were lived in")
	t.test(e.locked(mine.key,mine.door)==false and e.locked(next.key,next.door)==false and e.locked(Vector2i(5,5),0)==null,"what he left open is open")
	was.choices[5]=1
	was.choices[4]=2
	t.test(e.locked(mine.key,mine.door)==true and e.locked(next.key,next.door)==true,"what was locked is locked")
	was.choices[4]=1
	was.choices[5]=2
	var tins=e.in_box(mine.key,[])
	t.test(Items.count(tins,"beans")==2 and e.in_box(mine.key,[]).is_empty() and e.in_box(next.key,[Items.make("beans",1)]).is_empty() and e.in_box(Vector2i(5,5),[1])==[1],"tins once in his cupboard, none at the neighbour's")
	life.save()
	was.seed=L.SEED+1
	e.begin()
	t.test(not e.here() and e.papers.is_empty() and e.offers(was.place.o).is_empty() and e.locked(mine.key,mine.door)==null,"in another world there is nothing of it")
	was.seed=L.SEED
	g.on_action("home")
	t.test(e.papers.is_empty() and e.node==null,"nor in the menu")
	await tree.process_frame
