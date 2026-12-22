extends SceneTree
# Not a check: a trial of how long a house takes. Someone with a stone axe, a knife and a fire
# drill gathers everything alone, builds two cells with a door, a roof, a hearth and a bunk,
# and spends a night in it. Prints the day each part stands.
#   DAY=2 WALL=wattle godot --headless --path . --script res://tests/house.gd
const Items=preload("res://life/items.gd")
const Forage=preload("res://life/forage.gd")
const Builds=preload("res://life/builds.gd")
const Loot=preload("res://life/loot.gd")
func test(_ok,_text):pass
func touch(h,id,p,down):
	var e=InputEventScreenTouch.new()
	e.index=id;e.position=p;e.pressed=down
	h._input(e)
var g
var s
var h
var p
var b
var born:=0.
var spent={}
func _init():go()
var told:=false
func note(text):
	if told:return
	print("day %.2f %s  %-30s core %.1f thirst %.1f hunger %d tired %.2f health %.2f walked %d m"%[s.time-born,g.climate.clock(),text,s.body.core,s.body.water,s.body.food,s.body.tired,s.body.health,walked])
	if s.over!="":
		told=true
		var y=s.body
		print("   DIED: ",s.over," flu ",y.flu," gut ",y.get("gut")," wounds ",y.wounds," wet ",y.get("wet"),"  hours ",spent)
var walked:=0.
func walk(q:Vector2):
	var far=g.walker.hero.p.distance_to(q)
	walked+=far
	var secs=far/1.9
	while secs>0.:
		var part=minf(secs,12.)
		g.climate.advance(part)
		s.time=g.climate.time
		g.walker.going=2.1
		s.live(part/s.HOUR)
		secs-=part
	g.walker.hero.p=g.walker.safe(q)
	if g.scene.solids_near(q,1.).size()>=0:g.scene.update(q,70.)
	g.walker.gather(q)
	s.feel()
# Presses what is offered and lets it run.
func do(what:String)->bool:
	s.offers=s.find_offers()
	for o in s.offers:
		if o.do==what:
			s.start(what,o.arg,o.text)
			p.wait_done(g)
			s.feel()
			return true
	return false
func rest_of(what:String,arg)->bool:
	if s.crafts().all(func(c):return c.get("do","")!=what or c.get("arg")!=arg):return false
	s.start(what,arg,"")
	p.wait_done(g)
	return true
func needs_of_life(at:Vector2):
	if s.over!="":return
	if s.body.water>.8:
		var spring=null
		for f in s.forage.near:
			if f[0]==Forage.SPRING:spring=f[1]
		if spring==null:spring=well
		if spring!=null:
			walk(spring+Vector2(.8,.3))
			for i in 5:
				if not do("drink"):break
	if s.body.food>900.:
		for kind in [Forage.BRAMBLE,Forage.HIPS,Forage.NUTS]:
			if Items.DEF.get(Forage.WHAT[kind].get("item",""),{}).has("kcal"):
				for i in 6:
					if not pick(kind):break
		for i in s.bag.duplicate():
			if Items.DEF[i.id].has("kcal") and i.id!="mushroom":
				s.start("eat",i,"");p.wait_done(g)
	if s.body.tired>.75 or g.climate.sun<-.05 and s.body.tired>.4:
		walk(at)
		s.start("sleep")
		var n=0
		while s.body.asleep and n<900:
			n+=1
			p.play(g,.5)
		s.wake()
var well=null
func pick(kind:int)->bool:
	var from=g.walker.hero.p if kind==Forage.FLINT else site
	var best=null
	for f in s.forage.near:
		if f[0]==kind and (best==null or f[1].distance_to(from)<best[1].distance_to(from)):best=f
	if best==null:return false
	walk(best[1]+Vector2(.4,.2))
	for o in s.offers:
		if o.do=="pick" and o.arg[0]==kind:
			s.start("pick",o.arg,o.text)
			p.wait_done(g)
			return true
	return false
var site:=Vector2.ZERO
var ring:=0
# Brings n of a thing to the heap at the site.
func bring(id:String,kind:int,n:int):
	var from=s.time
	var guard=0
	while b.stock(id,site)<n and s.over=="" and guard<400:
		guard+=1
		needs_of_life(site)
		var full=not s.fits(Items.make(id))
		if full or b.stock(id,site)+Items.count(s.bag,id)>=n:
			walk(site+Vector2(.6,.8))
			unload()
			continue
		if id=="stone" and s.has("stone") and quarry():continue
		if not pick(kind):
			ring+=1
			walk(site+Vector2.from_angle(ring*.9)*(18.+ring*2.))
	walk(site+Vector2(.6,.8))
	unload()
	spent[id]=spent.get(id,0.)+(s.time-from)*24.
func quarry()->bool:
	var best=[]
	var least=60.
	for k in g.scene.chunks:
		var rocks=g.scene.chunks[k].rocks
		for i in rocks.size():
			if s.works.chipped.get(k,{}).get(i,0)>=maxi(2,int(rocks[i][1]*5.)):continue
			if rocks[i][0].distance_to(site)<least:least=rocks[i][0].distance_to(site);best=rocks[i]
	if best.is_empty():return false
	walk(best[0]+(site-best[0]).normalized()*(best[1]*.88+.5))
	var any=false
	for i in 3:
		if not s.fits(Items.make("stone",3)) or not do("quarry"):break
		any=true
	return any
func unload():
	for i in s.bag.duplicate():
		if i.id in ["stick","grass","stone","log","bough","cord"]:s.drop(i)
func boughs(what:String,n:int):
	var from=s.time
	var guard=0
	while b.stock(what,site)<n and s.over=="" and guard<60:
		guard+=1
		needs_of_life(site)
		var best=[]
		var least=70.
		for k in g.scene.chunks:
			var e=g.scene.chunks[k]
			for i in e.trees.size():
				var t=e.trees[i]
				if e.down.has(i) or not s.works.leafy(t) or s.works.strips_left([k,i,t])<=0:continue
				if t[0].distance_to(site)<least:least=t[0].distance_to(site);best=[k,i,t]
		if best.is_empty():break
		walk(best[2][0]+Vector2(.6,.5))
		for i in 3:
			if not do("strip"):break
		walk(site+Vector2(.6,.8))
		unload()
	spent["bough"]=spent.get("bough",0.)+(s.time-from)*24.
func logs(n:int):
	var from=s.time
	var guard=0
	while b.stock("log",site)<n and s.over=="" and guard<60:
		guard+=1
		needs_of_life(site)
		if s.works.power("axe")<=0.:tool("stone_axe")
		var tree=near_tree()
		if tree.is_empty():break
		walk(tree[2][0]+Vector2(.6,.5))
		if not do("fell"):break
		p.play(g,4.)
		var e=g.scene.chunks[tree[0]]
		if not e.down.has(tree[1]):continue
		var lying=e.down[tree[1]]
		walk(lying.from.lerp(lying.to,.5)+Vector2(.5,.4))
		do("limb")
		for q in s.piles.duplicate():
			while Items.count(q.things,"log")>0 and q.p.distance_to(site)>3.:
				walk(q.p+Vector2(.4,.3))
				if not do("haul"):break
				do("haul")
				walk(site+Vector2(.6,.8))
				s.put_down_logs()
			if Items.count(q.things,"stick")>0 and q.p.distance_to(site)>3. and q.p.distance_to(site)<40.:
				walk(q.p+Vector2(.4,.3))
				while not q.things.is_empty() and s.take_from(q.things,q.things[0]):pass
				walk(site+Vector2(.6,.8))
				unload()
	spent["log"]=spent.get("log",0.)+(s.time-from)*24.
func tool(what:String):
	if s.over!="":return
	if what=="stone_axe" and s.works.power("knife")<=0.:tool("stone_knife")
	for i in 60:
		if s.has("flint") or s.over!="":break
		if i%6==5:needs_of_life(site)
		if s.has("stone"):quarry()
		else:pick(Forage.STONE)
		if s.has("flint"):break
		unload()
		ring+=1
		walk(site+Vector2.from_angle(ring*.9)*(30.+ring*3.))
		pick(Forage.FLINT)
	var axe=what=="stone_axe"
	if axe and b.stock("cord",site)<2:bring("grass",Forage.GRASS,6)
	bring("stone",Forage.STONE,1)
	if axe:bring("stick",Forage.STICK,1)
	if axe and b.stock("cord",site)<2:
		b.spend("grass",6,site)
		s.bag.append(Items.make("cord",2))
	elif axe:
		b.spend("cord",2,site)
		s.bag.append(Items.make("cord",2))
	for id in ["stone","stick"]:
		if b.stock(id,site)>0:
			b.spend(id,1,site)
			s.bag.append(Items.make(id))
	s.start("craft",what,"")
	p.wait_done(g)
	print("   ",what," ",s.works.power(what.get_slice("_",1))," day %.2f"%(s.time-born))
	unload()
func near_tree():
	var best=[]
	var least=60.
	for k in g.scene.chunks:
		var e=g.scene.chunks[k]
		for i in e.trees.size():
			var t=e.trees[i]
			if e.down.has(i) or t[3]>9.:continue
			var d=t[0].distance_to(site)
			if d<least:least=d;best=[k,i,t]
	return best
func raise(kind:String,key:Vector3i,turn:=0):
	var from=s.time
	var c=b.middle(key)
	b.pieces[key]={"kind":kind,"at":key,"n":0,"hp":1.,"daub":0,"level":b.level_at(key),"open":false,"turn":turn,"day":s.time}
	b.touch(key)
	var guard=0
	while b.pieces.has(key) and b.pieces[key].n<Builds.steps(kind) and guard<30 and s.over=="":
		guard+=1
		needs_of_life(site)
		for f in Builds.KIND[kind].steps[b.pieces[key].n]:
			match f[0]:
				"log":logs(f[1])
				"withy","thatch":boughs(f[0],f[1])
				"stick":bring("stick",Forage.STICK,f[1])
				"stone":bring("stone",Forage.STONE,f[1])
				"clay":pass
				"cord":
					if b.stock("cord",site)>=f[1]:continue
					bring("grass",Forage.GRASS,3*f[1])
					for i in f[1]:
						b.spend("grass",3,site);s.bag.append(Items.make("grass",3))
						s.start("craft","cord","");p.wait_done(g)
		if b.wanting(b.pieces[key])!="":
			if s.works.power(Builds.KIND[kind].tool)<=0.:tool("stone_axe" if Builds.KIND[kind].tool=="axe" else "stone_knife")
			if b.wanting(b.pieces[key])!="":print("   ",kind," missing ",b.wanting(b.pieces[key]))
		walk(c+Vector2(.3,1.1))
		s.start("build",key,"")
		p.wait_done(g)
	spent["yapım"]=spent.get("yapım",0.)+(s.time-from)*24.
	note("%s %s"%[kind,"stands" if b.whole(key) else "NOT FINISHED"])
func go():
	root.size=Vector2i(896,414)
	g=load("res://coast.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.set_process(false)
	await process_frame
	s=g.life
	h=g.hud
	b=s.builds
	s.file=""
	s.skills.hours={"craft":2.}
	s.dice.seed=3
	g.on_action("life")
	var day=float(OS.get_environment("DAY")) if OS.has_environment("DAY") else 2.
	s.time=day-.5
	s.lives=1
	s.over="x"
	g.start_life(true)
	g.scene.update(s.at,200.)
	p=load("res://tests/life.gd").new(self)
	p.play(g,.5)
	born=s.time
	s.bag=[Items.make("stone_axe"),Items.make("stone_knife"),Items.make("fire_drill")]
	# Water first, then flat open ground near it.
	for i in 60:
		for f in s.forage.near:
			if f[0]==Forage.SPRING:well=f[1]
		if well!=null:break
		walk(s.at+Vector2.from_angle(i*.9)*(12.+i*7.))
	if well!=null:s.at=well
	var c=Vector2i.ZERO
	for i in 400:
		var q=s.at+Vector2.from_angle(i*2.4)*sqrt(i)*1.6
		c=Builds.cell_of(q)
		g.walker.gather(q)
		var good=true
		for x in range(0,3):
			for y in range(0,2):
				for z in 2:
					if b.why_not(Vector3i(c.x+x,c.y+y,z),"wattle")!="":good=false
		if good:break
	site=(Vector2(c)+Vector2(1.,1.6))*Builds.CELL
	walk(site)
	note("place found at %s spring %s"%[c,well])
	var wall=OS.get_environment("WALL") if OS.has_environment("WALL") else "wattle"
	for k in [Vector3i(c.x,c.y,0),Vector3i(c.x+1,c.y,0),Vector3i(c.x,c.y,1),Vector3i(c.x+2,c.y,1),Vector3i(c.x,c.y+1,0)]:raise(wall,k)
	raise("roof",Vector3i(c.x,c.y,2));raise("roof",Vector3i(c.x+1,c.y,2))
	raise("hearth",Vector3i(c.x,c.y,3),1)
	raise("bunk",Vector3i(c.x+1,c.y,3),3)
	raise("door",Vector3i(c.x+1,c.y+1,0))
	var inside=(Vector2(c)+Vector2(1.,.6))*Builds.CELL
	var r=b.room_at(inside)
	print("room ",r.get("closed")," roof ",r.get("roofed")," W/K ",r.get("leak")," hours ",spent)
	if s.over!="" or r.is_empty():
		quit()
		return
	# The first night in it, by the hearth.
	bring("stick",Forage.STICK,12)
	bring("grass",Forage.GRASS,2)
	while g.climate.sun>-.02:p.play(g,.5) if not s.resting else p.play(g,2.)
	walk(b.seat(b.pieces[Vector3i(c.x,c.y,3)])+Vector2(.7,.5))
	for id in ["stick","grass"]:
		var n=mini(12,b.stock(id,site))
		b.spend(id,n,site)
		s.bag.append(Items.make(id,n))
	if s.spark()=="":s.bag.append(Items.make("fire_drill"))
	for i in 12:
		if s.fires.nearest(s.here(),2.,true)>=0 or not do("fire"):break
	if not s.fires.list.is_empty():s.fires.list[-1].wood=maxf(s.fires.list[-1].wood,6.)
	note("evening, fires %d, inside %d outside %d"%[s.fires.list.size(),s.around().air,g.temperature()])
	s.body.tired=maxf(s.body.tired,.5)
	s.lie_on(Vector3i(c.x+1,c.y,3))
	var low=99.
	for i in 4000:
		if not s.body.asleep:break
		p.play(g,.5)
		low=minf(low,s.body.core)
	note("woke, coldest core %.1f, inside %d outside %d"%[low,s.around().air,g.temperature()])
	quit()
