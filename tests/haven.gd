extends RefCounted
# Checks of the places people still hold (PART=haven): how rare they are and that they stand
# free, what their day is like, that nobody walks through a wall, the gate, the watch, what
# they do for him, what they hold against him, and what is kept.
const L=preload("res://world/land.gd")
const Safe=preload("res://world/safe.gd")
const Draw=preload("res://world/haven.gd")
const Items=preload("res://life/items.gd")
const Folk=preload("res://life/folk.gd")
const Haven=preload("res://life/haven.gd")
const Undead=preload("res://life/undead.gd")
const FILE:="user://check_haven.save"
var t
var by
var dead
var g
var s
var h
var u
# kind -> the nearest living one.
var best={}
var fallen={}
var every=[]

# Stands in for a chunk: takes what is built and nothing else.
class Yard:
	var shadow=load("res://world/batch.gd").new()
	var places=[]
	var solids=[]
	func near(_p):return [0.,0.,0.]
	func take():pass
	func low(_q,_high):pass

func _init(to):
	t=to
	dead=load("res://tests/undead.gd").new(to)
	by=dead.by

func run(tree:SceneTree):
	places()
	plans()
	var kept=Undead.share
	Folk.share=1.
	Undead.share=0.
	await played(tree)
	Folk.share=0.
	Undead.share=kept

func places():
	var t0=Time.get_ticks_msec()
	var all=[]
	var squares=0
	for x in range(-4,4):
		for y in range(-4,4):
			squares+=1
			all.append_array(Safe.of(Vector2i(x,y)))
	for v in [Vector2i(-5,-3),Vector2i(4,-2)]:all.append_array(Safe.of(v))
	var live=all.filter(func(q):return q.alive)
	print("INFO ",all.size()," places in ",squares," squares, ",live.size()," lived in, ",Time.get_ticks_msec()-t0," ms")
	t.test(all.size()>8 and all.size()<squares*.6 and live.size()<squares*.4,"rare: %d places people hold in %d km2"%[live.size(),roundi(squares*Safe.WIDE*Safe.WIDE/1e6)])
	t.test(all.size()>live.size(),"and some did not hold")
	var free=[]
	for q in all:
		var into=best if q.alive else fallen
		if not into.has(q.kind) or q.p.length()<into[q.kind].p.length():into[q.kind]=q
		if L.camps.any(func(c):return q.p.distance_to(c)<(600. if q.kind!="lookout" else 250.)):free.append([q.key,"start"])
		for o in all:if not is_same(o,q) and o.box.intersects(q.box):free.append([q.key,o.key])
		var n=L.nearest_node(q.p)
		if not n.is_empty() and q.p.distance_to(n.p)<n.radius:free.append([q.key,n.name])
	every=all
	t.test(free.is_empty(),"none beside another, in a town or where lives begin: %s"%[free])
	t.test(Safe.KINDS.all(func(k):return best.has(k)),"every kind is lived in somewhere: %s"%[best.keys()])
	var same=true
	for q in all.slice(0,5):
		var again=Safe.find(Safe.cell_of(q.p))
		same=same and again.size()==1 and again[0].p==q.p and again[0].name==q.name and again[0].alive==q.alive
	t.test(same,"the same seed, the same places")
	t.test(all.all(func(q):return L.Landmark.crowd(q.p)<-1. if q.alive else L.Landmark.crowd(q.p)>.2),"the dead keep out of the ones and fill the others")

func plans():
	var bad=[]
	for q in best.values()+fallen.values():
		var plan=Draw.lay_out(q)
		for o in plan.out:
			var own=(o.p-q.p).rotated(-q.yaw)
			if o.kind in ["wall","house","plot"] and q.kind=="haven" and (absf(own.x)>q.half.x or absf(own.y)>q.half.y):bad.append([q.key,o.kind,own])
		if plan.spots.home.is_empty() or plan.spots.watch.is_empty() or plan.spots.seat.is_empty():bad.append([q.key,"spots"])
		if q.people>Haven.ROLES[q.kind].size():bad.append([q.key,"roles"])
		if q.kind!="post" and plan.spots.home.size()*2<q.people:bad.append([q.key,"beds",plan.spots.home.size(),q.people])
	t.test(bad.is_empty(),"everybody has a bed, a seat and something to do: %s"%[bad.slice(0,4)])
	# Houses stand apart, and nothing stands in one: what is really built, not its middle alone.
	var gap=[]
	for q in every:
		var out=Draw.lay_out(q).out
		var yard=Yard.new()
		var built=[]
		for o in out:
			if o.kind in ["path","track","house","deck","tree","park","dinghy","doorside","wall"]:continue
			var from=yard.shadow.verts.size()
			Draw.piece(yard,q,o)
			built.append([o.kind,yard.shadow.verts.slice(from)])
		var houses=out.filter(func(o):return o.kind=="house")
		for a in houses:
			for o in built:
				for v in o[1]:
					var own=(Vector2(v.x,v.z)-a.p).rotated(-q.yaw-a.way)
					if absf(own.x)<a.w*.5-.05 and absf(own.y)<a.d*.5-.05:
						gap.append([q.key,o[0]])
						break
			for o in houses:
				if not is_same(a,o) and o.p.distance_to(a.p)<minf(a.d,a.w)*.5+minf(o.d,o.w)*.5+.4:gap.append([q.key,"two houses"])
	t.test(gap.is_empty(),"nothing stands in a house: %s"%[gap.slice(0,5)])

func played(tree:SceneTree):
	var t0=Time.get_ticks_msec()
	tree.root.size=Vector2i(896,414)
	g=load("res://coast.tscn").instantiate()
	tree.root.add_child(g)
	g.set_physics_process(false)
	g.set_process(false)
	await tree.process_frame
	s=g.life
	h=s.havens
	u=s.undead
	u.at_once=true
	s.dice.seed=4
	for name in [FILE,FILE+".old"]:DirAccess.remove_absolute(name)
	for q in [dead,dead.wild]:
		q.g=g
		q.h=g.hud
		q.s=s
	dead.u=u
	g.on_action("life")
	s.file=FILE
	s.began=.5
	arrive()
	round_()
	gate()
	services()
	theft()
	watch()
	safe()
	wrath()
	kept()
	others()
	s.file=""
	for name in [FILE,FILE+".old"]:DirAccess.remove_absolute(name)
	print("Played havens ",Time.get_ticks_msec()-t0," ms")
	g.hud=null
	g.queue_free()
	await tree.process_frame

func day(at:float):
	g.climate.jump(at)
	s.time=g.climate.time
	g.weather.reset(g.climate)
	g.weather.rain=0.

func at(q:Dictionary,x:float,z:float)->Vector2:return q.p+Vector2(x,z).rotated(q.yaw)

func go(q:Dictionary,x:float,z:float,time:float):
	h.drop()
	for w in s.folk.list.duplicate():s.folk.vanish(w)
	day(time)
	var p=at(q,x,z)
	be(p)
	ground(p)
	for i in 6:
		s.folk.look=0.
		by.play(g,.1)

# The ground about him is there at once; between two frames no worker's piece is taken in.
func ground(p:Vector2):
	g.aim=L.xyz(p)
	g.scene.update(p,90.)
	g.scene.finish()

func be(p:Vector2):
	g.walker.hero.p=p
	s.at=p
	s.sense=0.
	s.feel()

func rest():
	s.body.food=200.
	s.over=""

func arrive():
	var q=best.haven
	go(q,0.,4.,1.+10./24.)
	t.test(h.at.get("key","")==q.key and s.folk.list.size()+h.inside.size()==q.people,"%s: %d live here, %d about"%[h.called(),q.people,s.folk.list.size()])
	t.test(h.whole and h.grid!=null,"the ways between the houses are known")
	t.test(s.notes.any(func(n):return h.called() in n[0]),"he is told where he is: %s"%[s.notes.map(func(n):return n[0])])
	t.test(L.region(s.here())!="" and h.within(s.here()) and h.guarded(s.here()),"he stands behind their wall")
	var worst=0
	for i in 40:
		var a=Time.get_ticks_usec()
		s.folk.step(1./60.)
		worst=maxi(worst,Time.get_ticks_usec()-a)
	print("INFO a step with ",s.folk.list.size()," people: worst ",worst," us")
	var ways=reached(q)
	# And in the larger ones, where towers stand in the corners.
	for rank in [1,2]:
		var big=every.filter(func(o):return o.kind=="haven" and o.alive and o.rank==rank)
		big.sort_custom(func(x,y):return x.p.length()<y.p.length())
		if big.is_empty():continue
		go(big[0],0.,4.,1.+10./24.)
		ways.append_array(reached(big[0]))
	go(q,0.,4.,1.+10./24.)
	t.test(ways.is_empty(),"every place of the day can be walked to: %s"%[ways.slice(0,4)])

func reached(q:Dictionary)->Array:
	# From the fire everybody comes to every place of the day without passing a wall.
	var stuck=[]
	for i in q.people:
		for hour in [7.,10.,12.5,16.,20.,3.]:
			var d=h.duty(i,2.+hour/24.)
			var way=h.path(h.hearth+Vector2(0.,4.),h.foot(d))
			if way.size()<2:
				stuck.append([i,hour,d.what,"none"])
				continue
			if way[-1].distance_to(way[-2])>2.4:stuck.append([i,hour,d.what,way[-1].distance_to(way[-2])])
			for k in way.size()-2:
				var n=ceili(way[k].distance_to(way[k+1])*3.)
				for j in n:if h.grid.is_point_solid(Vector2i(way[k].lerp(way[k+1],float(j)/n).floor())):stuck.append([i,hour,"wall"])
	print("INFO walked to every place in ",q.key," of rank ",q.rank,", ",q.people," people")
	return stuck

# A whole day, from hour to hour, watched.
func round_():
	var q=best.haven
	var seen={}
	var bad=[]
	for hour in [5.3,7.,10.,12.4,16.,20.5,22.4]:
		day(3.+hour/24.)
		ground(s.here())
		s.folk.look=0.
		for i in 110:
			by.play(g,.5)
			rest()
			for z in s.folk.list:
				if z.up<=0. and u.blocked(z,z.p) and z.p.distance_to(s.here())<40.:bad.append([z.role,hour,(z.p-q.p).rotated(-q.yaw)])
				if not h.within(z.p,.6):bad.append([z.role,"outside",hour])
		var late=s.folk.list.filter(func(z):return z.path.is_empty() and z.up in [0.,1.] or z.late>2. or z.tries>1).filter(func(z):return z.duty.is_empty() or z.p.distance_to(z.duty.p if z.duty.high<=1. or z.up>=1. else h.foot(z.duty))>2.4)
		seen[hour]={"about":s.folk.list.size(),"in":h.inside.size(),"sit":s.folk.list.filter(func(z):return z.motion.stance=="sit").size(),"up":s.folk.list.filter(func(z):return z.up>=1.).size(),"fire":h.fire!=null,"late":late.map(func(z):return [z.role,z.duty.get("what"),(z.p-q.p).rotated(-q.yaw)])}
	print("INFO the day ",seen)
	t.test(bad.is_empty(),"nobody walks through anything or out of the gate: %s"%[bad.slice(0,4)])
	t.test(seen.values().all(func(v):return v.late.is_empty()),"everybody is where the hour has him")
	t.test(seen[5.3].about<=1 and seen[10.].about>=q.people-1 and seen[22.4].about<=2,"asleep at night, about by day")
	t.test(seen[20.5].fire and seen[20.5].sit>=q.people-2 and not seen[10.].fire,"round the fire in the evening")
	t.test(seen[10.].up>=(1 if "tower" in Haven.ROLES.haven.slice(0,q.people) else 0) and seen[22.4].up>=1,"somebody on the tower, also at night")

func gate():
	var q=best.haven
	go(q,0.,q.half.y+30.,4.+10./24.)
	t.test(h.open==0. and h.discs().size()==8,"the gate is shut")
	var p=h.plan.gate
	t.test(g.walker.extra.any(func(o):return Vector2(o.x,o.y).distance_to(p)<3.) or h.discs().any(func(o):return Vector2(o.x,o.y).distance_to(p)<.6),"and in the way")
	be(at(q,0.,q.half.y+6.))
	for i in 8:by.play(g,.5)
	t.test(h.open==1. and h.discs().is_empty(),"by day it opens for him")
	be(at(q,0.,0.))
	for i in 8:by.play(g,.5)
	t.test(h.open==0.,"and shuts behind him")
	be(at(q,0.,q.half.y-6.))
	for i in 8:by.play(g,.5)
	t.test(h.open==1.,"nobody is kept in")
	go(q,0.,q.half.y+1.4,4.+23.5/24.)
	for i in 8:by.play(g,.5)
	t.test(h.open==0. and s.offers.any(func(o):return o.do=="knock"),"at night one has to knock: %s"%[s.offers.map(func(o):return o.do)])
	s.start("knock")
	for i in 6:by.play(g,.5)
	t.test(h.open==1.,"and is let in")
	h.knocked=0.
	h.note().trust=-.5
	be(at(q,0.,q.half.y+9.))
	for i in 10:by.play(g,.5)
	be(at(q,0.,q.half.y+1.4))
	s.start("knock")
	for i in 6:by.play(g,.5)
	t.test(h.open==0.,"unless they do not trust him")
	h.note().trust=0.
	# Lamps to find it by.
	t.test(h.lit.size()>2,"lamps burn: %d"%h.lit.size())
	# The house of those who sleep is bolted.
	var home=h.home_of(0)
	t.test(h.bolted(home.p) and not h.bolted(at(q,0.,0.)),"doors are bolted at night")

func who(role:String)->Dictionary:
	for z in s.folk.list:if z.role==role:return z
	return {}

func options(z:Dictionary)->Array:
	g.hud.life_screen.talk.z=z
	return g.hud.life_screen.talk.options()

func services():
	# A village has everybody a hamlet lacks.
	var q=best.haven
	for v in Safe.found.values():for o in v:if o.kind=="haven" and o.alive and o.rank>=1 and (q.rank<1 or o.p.length()<q.p.length()):q=o
	go(q,0.,4.,5.+10./24.)
	var roles=s.folk.list.map(func(z):return z.role)
	t.test(["trade","cook","farm","smith","care","tower"].all(func(r):return r in roles),"a village has its trades: %s"%[roles])
	s.bag=[Items.make("beans",9),Items.make("bandage",4),Items.make("axe",1,{"left":20})]
	s.body.hurt("arm_l","deep",.6)
	var n=h.note()
	n.trust=0.
	var z=who("care")
	t.test(options(z).size()<=6 and options(z).any(func(o):return o[0]=="treat" and o[3]),"the nurse looks at wounds: %s"%[options(z).map(func(o):return o[1])])
	var had=s.bag.map(func(i):return i.n)
	h.serve("treat",z)
	t.test(s.body.wounds[-1].band==1 and s.body.wounds[-1].dirt==0. and s.bag.map(func(i):return i.n)!=had,"cleaned, dressed and paid for")
	t.test(not h.hurt() and not options(z).filter(func(o):return o[0]=="treat")[0][3],"nothing left to dress")
	z=who("smith")
	h.serve("repair",z)
	t.test(s.find("axe").left==Items.DEF.axe.uses and h.worn()==null,"the smith mends the axe")
	z=who("cook")
	s.body.food=700.
	var food=s.body.food
	h.serve("supper",z)
	t.test(s.body.food<food-300.,"the cook fills a bowl")
	n.trust=.5
	# Some tables are open to everybody: whoever has eaten there has had his bowl.
	n.meal=-99.
	s.bag=[]
	t.test(options(z).filter(func(o):return o[0]=="supper")[0][3],"a friend eats for nothing")
	h.serve("supper",z)
	t.test(not options(z).filter(func(o):return o[0]=="supper")[0][3],"once a day")
	n.trust=0.
	z=who("farm")
	h.toiled(z)
	t.test(n.trust>.08 and not s.bag.is_empty() and not options(z).filter(func(o):return o[0]=="toil")[0][3],"an hour of work is thanked for: %s"%[s.bag.map(func(i):return Items.label(i))])
	z=who("guard")
	var marks=s.folk.known.size()
	var said=h.serve("guest",z)
	t.test(s.folk.known.size()==marks+1 and n.guest and not h.bolted(h.plan.spots.home[-1].p),"there is a bed for him: %s"%said)
	t.test(s.folk.memory(who("trade")).goods.size()>=9,"the trader has a stall full")
	# Word of such places goes round.
	be(q.p+Vector2(900.,0.))
	t.test(h.rumours(q.p+Vector2(900.,0.)).any(func(r):return r[0]=="haven" and r[1].distance_to(q.p)<90.),"others have heard of it")

func theft():
	var q=best.haven
	go(q,0.,4.,6.+10./24.)
	var n=h.note()
	n.trust=.3
	var z=s.folk.list[0]
	h.took(z.p,[Items.make("beans")])
	t.test(n.trust<.1,"seen going through their things: %.2f"%n.trust)
	n.trust=.3
	var far=at(q,-q.half.x+3.,-q.half.y+3.)
	for w in s.folk.list.duplicate():if w.p.distance_to(far)<12.:s.folk.vanish(w)
	h.took(far,[Items.make("beans")])
	t.test(n.trust>.2 and n.trust<.3,"unseen it costs less")
	h.took(q.p+Vector2(300.,0.),[Items.make("beans")])
	t.test(n.trust>.2,"what lies elsewhere is nobody's")
	n.trust=0.

func watch():
	var q=best.haven
	Undead.share=1.
	go(q,0.,q.half.y-9.,7.+11./24.)
	u.clear() if u.has_method("clear") else null
	var from=at(q,1.5,q.half.y+17.)
	for i in 3:
		var z=u.rise(from+Vector2(i*1.6,0.),0,i)
		z.heat=30.
		z.goal=at(q,0.,q.half.y)
	var health=s.body.health
	var killed=s.fight.killed
	var most=u.list.size()
	var shots=0
	for i in 120:
		by.play(g,.25)
		shots=maxi(shots,s.hunt.flying.filter(func(f):return f.has("by")).size())
		if u.list.filter(func(z):return z.mood!="dead").is_empty():break
	var left=u.list.filter(func(z):return z.mood!="dead").size()
	t.test(shots>0 and left<most,"the watch shoots the dead before the gate: %d of %d left"%[left,most])
	t.test(s.fight.killed==killed and s.body.health>=health-.02 and not h.angry(),"they are not his, and he is not struck")
	for z in u.list.duplicate():u.list.erase(z)
	Undead.share=0.

func safe():
	var q=best.haven
	go(q,0.,4.,8.+23./24.)
	t.test(u.behind_walls() and h.guarded(s.here()),"he may sleep there")
	be(at(q,0.,q.half.y+12.))
	t.test(not h.guarded(s.here()),"but not before the gate")
	t.test(not load("res://life/wild.gd").good(q.p) and load("res://world/decay.gd").condition_at(q.p)<.2,"no deer graze between the houses, and the houses are looked after")

func wrath():
	var q=best.haven
	go(q,0.,q.half.y-14.,9.+11./24.)
	var g_=who("guard")
	s.folk.wound(g_,.1,Vector2.RIGHT,.1)
	t.test(h.angry() and h.note().trust==-1.,"a blow makes a town his enemy")
	t.test(not h.guarded(s.here()),"nothing keeps him there now")
	be(at(q,0.,q.half.y+7.))
	var shot=false
	for i in 60:
		by.play(g,.25)
		rest()
		shot=shot or s.hunt.flying.any(func(f):return f.has("by"))
	t.test(h.open==0. and shot,"the gate stays shut and they shoot")
	s.body.wounds=[]
	s.body.health=1.
	day(s.time+Haven.GRUDGE+.1)
	t.test(not h.angry() and h.trust()<=-.3,"it passes, but is not forgotten")

func kept():
	var q=best.haven
	h.note().trust=.25
	h.note().guest=true
	var i=2
	s.folk.memory({"key":"%s/%d"%[q.key,i],"kind":"haven","role":"cook","who":Folk.who(q.key,i,"haven")}).dead=true
	s.save()
	h.clear()
	s.folk.clear()
	t.test(s.folk.met.is_empty(),"forgotten")
	var from=s.read()
	t.test(not from.is_empty(),"a life is written down")
	s.unpack(from)
	go(q,0.,4.,10.+10./24.)
	t.test(h.note().trust==.25 and h.note().guest,"what they think of him is kept")
	t.test(who("cook").is_empty() and s.folk.list.size()+h.inside.size()==q.people-1,"and who died stays dead")

func others():
	for kind in ["post","lookout","isle"]:
		var q=best[kind]
		go(q,0.,3. if kind!="post" else -3.,11.+10./24.)
		for i in 30:by.play(g,.5)
		t.test(s.folk.list.size()>=(q.people-1 if q.people>1 else 1) and s.folk.list.all(func(z):return z.kind=="haven"),"%s: %d of %d about"%[kind,s.folk.list.size(),q.people])
	var q=best.isle
	var dry=true
	for k in 41:
		var p=q.link[1].lerp(q.link[0],k/40.)
		dry=dry and s.depth_at(p)<.2 and not g.walker.inside(p,.36)
	t.test(dry,"the planks to the island are dry and free")
	# What is left where nobody is.
	q=fallen.get("haven",fallen.get("post"))
	go(q,0.,4.,12.+10./24.)
	t.test(h.at.is_empty() and not s.folk.list.any(func(z):return z.kind=="haven") and not h.guarded(s.here()) and g.scene.solids_near(s.here(),40.).size()>20,"a fallen place is empty: %s"%[[q.key,h.at.get("key"),s.folk.list.map(func(z):return z.key),g.scene.solids_near(s.here(),40.).size()]])
	var at_=load("res://life/creative.gd").settlement(Vector2.ZERO,"haven")
	t.test(at_!=Vector2.INF and L.Landmark.near(Rect2(at_,Vector2.ZERO).grow(20.)).any(func(o):return o.kind=="haven" and o.alive),"the creative mode finds one")
