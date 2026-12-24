extends RefCounted
# Checks of the living world, run by tests/check.gd (PART=living): the dead and animals
# notice each other, wolves hunt, the dead follow into water, and animals come at houses.
const L=preload("res://world/land.gd")
const Items=preload("res://life/items.gd")
const Beasts=preload("res://life/beasts.gd")
const Wild=preload("res://life/wild.gd")
const Ties=preload("res://life/ties.gd")
const Builds=preload("res://life/builds.gd")
const Plans=preload("res://world/plans.gd")
const NIGHT:=20.02
const DAY:=3.45
var t
var by
var wild
var un
var g
var h
var s
var u
var w
var ties
var field:=Vector2.ZERO

func _init(to):
	t=to
	by=load("res://tests/life.gd").new(to)
	wild=load("res://tests/wild.gd").new(to)
	un=load("res://tests/undead.gd").new(to)

func run(tree:SceneTree):
	var t0=Time.get_ticks_msec()
	tables()
	tree.root.size=Vector2i(896,414)
	g=load("res://coast.tscn").instantiate()
	tree.root.add_child(g)
	g.set_physics_process(false)
	g.set_process(false)
	await tree.process_frame
	h=g.hud
	s=g.life
	u=s.undead
	w=s.wild
	ties=w.ties
	u.at_once=true
	for q in [wild,un]:
		q.g=g
		q.h=h
		q.s=s
	un.wild=wild
	un.u=u
	g.on_action("life")
	field=wild.bare_field()
	un.field=field
	flight()
	hunted()
	fed()
	fierce()
	pack()
	pen()
	water()
	bears()
	yard()
	houses()
	dens()
	saved()
	cost()
	print("Played the living world ",Time.get_ticks_msec()-t0," ms")
	g.hud=null
	g.queue_free()
	await tree.process_frame

func play(seconds:float):by.play(g,seconds)

func stand(p:Vector2,time:=DAY):
	un.stand(p,time)
	w.herds.clear()
	w.dead.clear()
	w.thinned.clear()
	w.shy.clear()
	s.stock.clear()
	s.larder.clear()
	s.fires.list.clear()
	s.dice.seed=4
	u.dice.seed=4
	w.dice.seed=4
	s.body.health=1.
	s.body.worn.coat=Items.make("parka")
	s.over=""

func herd(kind:int,off:Vector2,n:=1)->Dictionary:
	var kept=w.herds.duplicate()
	var out=wild.herd(kind,s.here()+off,n)
	for k in kept:
		if not w.herds.has(k):w.herds[k]=kept[k]
	for a in out.list:
		a.size=1.
		a.hp=Beasts.WHAT[kind].hp
	return out

# A dead one that knows nothing of him.
func corpse(off:Vector2,kind:=0)->Dictionary:
	var z=un.put(off,kind,false)
	z.turn=NAN
	return z

func tables():
	var bear=Beasts.WHAT[Beasts.BEAR]
	t.test(Beasts.WHAT.size()==14 and bear.kg>Beasts.WHAT[Beasts.BOAR].kg and bear.hp>Beasts.WHAT[Beasts.BOAR].hp,"there is a bear, the biggest of them")
	t.test(Beasts.tame(Beasts.HEN) and Beasts.tame(Beasts.SHEEP) and not Beasts.tame(Beasts.BEAR),"a bear is nobody's livestock")
	var short=[]
	for kind in Beasts.WHAT.size():
		if not Ties.SHUNS.has(kind):short.append(kind)
	t.test(short.is_empty(),"every kind knows the dead: %s"%[short])
	var n=0
	var herds=0
	for x in range(-45,45):
		for y in range(-45,45):
			var q=Wild.draw_up(Vector2i(x,y))
			if q.is_empty():continue
			herds+=1
			if q.kind==Beasts.BEAR:n+=1
	print("Bears: ",n," among ",herds," herds in ",roundi(8100*.19*.19)," km2")
	t.test(n>4 and n<herds*.06,"bears are rare: %d of %d"%[n,herds])

# --- Out in the open --------------------------------------------------------------------

func flight():
	stand(field)
	# He himself is far enough not to matter.
	var q=herd(Beasts.DEER,Vector2(110,0),3)
	for a in q.list:a.fear=0.
	var z=corpse(Vector2(128,0))
	play(.6)
	t.test(q.list.any(func(a):return a.mood=="flee") and not q.scared,"deer run from one of the dead")
	play(1.5)
	t.test(q.list.all(func(a):return a.p.distance_to(z.p)>24.),"and get well away from it")
	play(9.)
	t.test(q.list.all(func(a):return a.mood!="flee"),"then they calm down: %s"%[q.list.map(func(a):return [a.mood,roundi(a.p.distance_to(z.p)),snappedf(a.wait,.1)])])
	# Nothing of it in the free drive or where nobody is dead.
	stand(field)
	q=herd(Beasts.DEER,Vector2(60,0),2)
	play(2.)
	t.test(q.list.all(func(a):return a.off==null),"without the dead they graze on")

func hunted():
	stand(field)
	var q=herd(Beasts.SHEEP,Vector2(40,0),1)
	var a=q.list[0]
	a.speed=0.
	# Lame.
	a.lost=.9
	var z=corpse(Vector2(47,0),2)
	z.yaw=-PI*.5
	z.aim=z.yaw
	play(.5)
	t.test(z.prey!=null and is_same(z.prey,a),"one of the dead goes after a lame sheep")
	var time=0
	while not a.get("gone",false) and time<90:
		play(1.)
		time+=1
	t.test(a.get("gone",false) and w.dead.size()==1,"and brings it down, after %d s"%time)
	# A quick one gets away.
	stand(field)
	q=herd(Beasts.RABBIT,Vector2(40,0),1)
	z=corpse(Vector2(47,0),2)
	z.yaw=-PI*.5
	play(8.)
	t.test(not q.list.is_empty() and q.list[0].p.distance_to(z.p)>11.,"a rabbit is too quick for it")
	# He himself comes first when he is nearer.
	stand(field)
	q=herd(Beasts.HEN,Vector2(9,3),1)
	z=un.put(Vector2(5,0))
	play(.5)
	t.test(z.prey==null and z.sees,"he is nearer: the hen is let be")

func fed():
	stand(field)
	var c=w.lay(Beasts.SHEEP,false,field+Vector2(40,0),0.,1.)
	var whole=Items.count(s.hunt.parts(c),"meat")
	var z=corpse(Vector2(48,0))
	z.yaw=PI*.5
	var time=0
	while z.clip!="feed" and time<40:
		play(1.)
		time+=1
	t.test(z.clip=="feed" and z.p.distance_to(c.p)<1.4,"what lies there draws them, after %d s"%time)
	play(30.)
	t.test(c.get("eaten",0.)>.15 and Items.count(s.hunt.parts(c),"meat")<whole,"they eat of it: %d of %d pieces of meat left"%[Items.count(s.hunt.parts(c),"meat"),whole])
	# Busy with it, it sees less.
	g.walker.hero.p=z.p+Vector2(0,13.5)
	s.at=s.here()
	z.yaw=PI
	var busy=u.sees(z,s.here(),13.5)
	z.clip="idle"
	var idle=u.sees(z,s.here(),13.5)
	t.test(idle and not busy,"with its head in there it does not see him")
	c.eaten=1.
	t.test(Items.count(s.hunt.parts(c),"meat")==0 and Items.count(s.hunt.parts(c),"bone")>0,"in the end only bones are left")
	play(1.)
	t.test(z.clip!="feed","and it leaves them")

func fierce():
	stand(field)
	var q=herd(Beasts.BOAR,Vector2(40,0))
	var z=corpse(Vector2(44,0))
	var hp=z.hp
	var down=false
	for i in 40:
		play(.1)
		down=down or z.mood=="down"
	t.test(down and z.hp<hp,"a boar runs one of the dead over")
	stand(field)
	q=herd(Beasts.BEAR,Vector2(40,0))
	z=corpse(Vector2(45,0))
	play(4.)
	t.test(u.list.is_empty() and u.bodies.size()>0,"a bear strikes it dead")
	u.bodies.clear()

func pack():
	stand(field,NIGHT)
	var wolves=herd(Beasts.WOLF,Vector2(75,0),3)
	var deer=herd(Beasts.DEER,Vector2(105,0),1)
	var a=deer.list[0]
	a.lost=.5
	var time=0
	var seen=false
	while not a.get("gone",false) and time<40:
		play(.5)
		seen=seen or wolves.list.any(func(b):return b.mood=="hunt")
		time+=1
	t.test(seen,"a pack goes after a deer")
	t.test(a.get("gone",false) and w.dead.size()==1,"and pulls down a weak one, after %.0f s"%(time*.5))
	if w.dead.is_empty():return
	var c=w.dead[0]
	play(9.)
	t.test(wolves.has("meal") and c.get("eaten",0.)>.02 and wolves.list.any(func(b):return b.mood=="eat" and b.p.distance_to(c.p)<2.2),"then they eat")
	t.test(wolves.bold==0.,"and do not think of him")
	g.walker.hero.p=c.p+Vector2(8,0)
	s.at=s.here()
	play(.3)
	t.test(not wolves.has("meal") and wolves.bold>.5,"who comes near their kill has them to deal with")
	# By day a healthy one runs.
	var caught=0
	for k in 10:
		stand(field,NIGHT)
		w.dice.seed=k
		wolves=herd(Beasts.WOLF,Vector2.from_angle(k)*75.,3)
		deer=herd(Beasts.DEER,Vector2.from_angle(k)*105.,1)
		play(20.)
		if deer.list.is_empty():caught+=1
	t.test(caught<6,"a sound deer mostly gets away: %d of 10 caught"%caught)

func fence_in(mid:Vector2,kind:="fence")->Array:
	var c=Builds.cell_of(mid)
	var out=[Vector3i(c.x,c.y,0),Vector3i(c.x,c.y+1,0),Vector3i(c.x,c.y,1),Vector3i(c.x+1,c.y,1)]
	for k in out:un.build(k,kind)
	return out

func pen():
	stand(field)
	var ring=fence_in(field+Vector2(12,0))
	var mid=(Vector2(Builds.cell_of(field+Vector2(12,0)))+Vector2(.5,.5))*Builds.CELL
	var q=herd(Beasts.SHEEP,Vector2(30,0),1).list[0]
	q.p=mid
	var a=s.stock.tame(q)
	s.stock.list=[a]
	w.herds.clear()
	a.grow=1.
	# He watches from behind its back.
	g.walker.hero.p=field+Vector2(38,0)
	s.at=s.here()
	var z=u.rise(mid+Vector2(5,0),0,40)
	z.yaw=-PI*.5
	z.aim=z.yaw
	z.wait=99.
	z.turn=NAN
	for k in 2:
		var o=u.rise(mid+Vector2(6,1.5-3.*k),0,42+k)
		o.yaw=-PI*.5
		o.aim=o.yaw
		o.wait=99.
		o.turn=NAN
	var beaten=false
	var fled=false
	var time=0
	while time<240 and s.stock.list.size()>0:
		play(1.)
		beaten=beaten or z.mood=="bang"
		fled=fled or a.mood=="flee"
		time+=1
	t.test(beaten,"one of the dead beats on the pen")
	t.test(fled,"the sheep keeps to the far side of it")
	t.test(ring.any(func(k):return not s.builds.pieces.has(k)),"a mere fence gives way to three of them in the end, after %d s: %s"%[time,ring.map(func(k):return snappedf(s.builds.pieces[k].hp,.01) if s.builds.pieces.has(k) else 0.)])
	stand(field)
	# Wolves leave a closed pen alone.
	fence_in(field+Vector2(40,0))
	s.stock.list=[s.stock.tame(w.beast(Beasts.SHEEP,(Vector2(Builds.cell_of(field+Vector2(40,0)))+Vector2(.5,.5))*Builds.CELL,3))]
	g.climate.jump(NIGHT)
	var wolves=herd(Beasts.WOLF,Vector2(62,0),2)
	s.stock.notice(s.here())
	s.stock.mind(s.stock.list[0],s.here())
	play(3.)
	t.test(not wolves.has("after"),"a closed fence keeps wolves from the flock")

# --- In the water -----------------------------------------------------------------------

func water():
	var shore=wild.shore(false)
	stand(shore)
	g.scene.update(shore,70.)
	var out=-L.shore_normal(shore)
	var deep=shore
	for k in 60:
		deep=shore+out*k
		if s.depth_at(deep)>1.7:break
	t.test(s.depth_at(deep)>1.5,"a lake deep enough to swim in")
	g.walker.hero.p=deep
	s.at=deep
	play(.3)
	t.test(s.swimming,"he swims")
	var z=u.rise(shore,0,41)
	z.heat=20.
	z.goal=deep
	z.yaw=Vector2.UP.angle_to(out)
	z.think=0.
	var land=z.p
	var far=0.
	var held=false
	var time=0
	var breath=1.
	while time<60 and not held:
		g.walker.hero.p=deep
		s.at=deep
		s.body.breath=1.
		play(.5)
		z.heat=maxf(z.heat,10.)
		z.goal=deep
		far=maxf(far,s.depth_at(z.p))
		if not s.body.wounds.is_empty() or z.mood=="grab":held=true
		time+=1
	t.test(far>1.3,"one of the dead follows into the deep: %.1f m"%far)
	t.test(z.y<L.y(z.p)-1.2,"on the bottom, not on the water")
	t.test(held,"and gets hold of a swimmer from below, after %.0f s"%(time*.5))
	# Farther out it cannot reach him.
	z.p=deep
	var kept=z.p
	for k in 80:
		if s.depth_at(kept)>2.4:break
		kept+=out
	if s.depth_at(kept)>2.4:
		z.p=kept
		t.test(not u.level(z),"where it is deeper than its arms are long it cannot")
	# Slower than on land.
	z.p=deep
	z.mood="idle"
	z.prey=null
	s.body.wounds.clear()
	g.walker.hero.p=land+L.shore_normal(land)*60.
	s.at=s.here()
	z.heat=0.
	z.sees=false
	z.bored=30.
	for i in 90:
		play(.5)
		z.heat=0.
		z.bored=30.
	t.test(s.depth_at(z.p)<=1.1,"with nobody to follow it wades out again: %.1f m"%s.depth_at(z.p))
	t.test(u.blocked({"p":land,"floor":-1,"heat":0.},deep) and not u.blocked({"p":land,"floor":-1,"heat":9.},deep),"those who are after nobody keep to the shallows")

# --- At the house -----------------------------------------------------------------------

func bears():
	stand(field)
	var b=herd(Beasts.BEAR,Vector2(40,0))
	t.test(w.left(Vector2i(7000,Beasts.BEAR),b.plan)==1,"a bear is about in summer")
	var kept=g.climate.time
	g.climate.jump(20.45)
	t.test(g.climate.season()==2 and w.left(Vector2i(7000,Beasts.BEAR),b.plan)==0,"and asleep in winter")
	g.climate.jump(kept)
	s.time=kept
	# The rack.
	stand(field,3.3)
	s.larder.add(field+Vector2(40,0),0.)
	var r=s.larder.racks[0]
	for k in 3:r.things.append({"item":Items.make("meat",1),"done":0.})
	b=herd(Beasts.BEAR,Vector2(55,0))
	var time=0
	while r.things.size()>0 and time<80:
		play(1.)
		time+=1
	t.test(r.things.is_empty(),"it eats the meat off the rack, in %d s"%time)
	# Near it and noticed: mostly it comes, now and then it goes.
	var struck=0
	var worst=1.
	for k in 10:
		stand(field,3.3)
		w.dice.seed=k
		b=herd(Beasts.BEAR,Vector2(6,0))
		b.list[0].fear=.9
		b.list[0].yaw=-PI*.5
		# It rears up first.
		for i in 55:
			play(.1)
			if not s.body.wounds.is_empty():break
		if not s.body.wounds.is_empty():struck+=1
		worst=minf(worst,s.body.health)
	t.test(struck>=5 and worst<.85,"too near a bear is bad: %d of 10 times, health down to %.2f"%[struck,worst])

func yard():
	# Wolves come over a fence, not through a palisade.
	for kind in ["fence","palisade"]:
		stand(field,NIGHT)
		var mid=(Vector2(Builds.cell_of(field))+Vector2(.5,.5))*Builds.CELL
		fence_in(field,kind)
		g.walker.hero.p=mid
		s.at=mid
		s.sense=0.
		s.feel()
		var wolves=herd(Beasts.WOLF,Vector2(16,0),3)
		wolves.bold=1.
		var leapt=false
		var clawed=false
		for i in 300:
			play(.1)
			wolves.bold=maxf(wolves.bold,1.) if s.body.wounds.is_empty() and not clawed else wolves.bold
			for a in wolves.list:
				leapt=leapt or not a.leap.is_empty()
				clawed=clawed or a.mood=="claw"
			if not s.body.wounds.is_empty():break
		if kind=="fence":t.test(leapt and not s.body.wounds.is_empty(),"wolves jump a fence")
		else:
			t.test(clawed and s.body.wounds.is_empty(),"a palisade they only scratch")
			t.test(s.builds.pieces.size()==4,"and it stands")

func houses():
	var id=un.home_with_window()
	t.test(id>=0,"a house to be in")
	if id<0:return
	var house=s.house
	var way=house.ways[0]
	var spot=Vector2(way.x,way.z-1.6)
	var out=func(k:float)->Vector2:return house.to_world(Vector2(way.x,way.z+k))
	var set=func(open:bool,kind:int,n:int)->Dictionary:
		g.climate.jump(NIGHT)
		s.time=g.climate.time
		w.herds.clear()
		w.dead.clear()
		s.body.wounds.clear()
		s.body.health=1.
		s.over=""
		house.set_door(0,open)
		house.knocks.clear()
		un.be(spot)
		var q=herd(kind,out.call(7.)-s.here(),n)
		for i in q.list.size():
			q.list[i].p=out.call(6.+i*1.3)
			q.list[i].was=q.list[i].p
		return q
	var pack=set.call(true,Beasts.WOLF,2)
	t.test(house.inside,"he is inside")
	pack.bold=1.
	var came=false
	var time=0
	while s.body.wounds.is_empty() and time<400:
		play(.1)
		pack.bold=maxf(pack.bold,1.)
		came=came or pack.list.any(func(a):return a.floor==0)
		time+=1
	t.test(came and not s.body.wounds.is_empty(),"through an open door wolves come in, after %.0f s"%(time*.1))
	var a=pack.list[0]
	t.test(pack.list.all(func(b):return not house.hits_on(0,b.p,.02)),"and not through the walls")
	pack=set.call(false,Beasts.WOLF,2)
	pack.bold=1.
	var clawed=false
	for i in 600:
		play(.1)
		if not clawed:pack.bold=maxf(pack.bold,1.)
		clawed=clawed or pack.list.any(func(b):return b.mood=="claw")
	t.test(clawed,"at a shut one they scratch")
	t.test(not house.is_open(0) and s.body.wounds.is_empty() and pack.list.all(func(b):return b.floor<0),"it holds")
	var bear=set.call(false,Beasts.BEAR,1)
	bear.list[0].mood="charge"
	bear.list[0].wait=60.
	time=0
	while not house.is_broken(0) and time<900:
		play(.1)
		time+=1
	t.test(house.is_broken(0) and time>80,"a bear breaks it down, after %.0f s"%(time*.1))
	time=0
	while s.body.wounds.is_empty() and time<250:
		play(.1)
		time+=1
	t.test(not s.body.wounds.is_empty(),"and comes in")
	# Upstairs or in the dark of a wardrobe is another matter: nobody is reached there.
	house.break_door(0,false)
	bear=set.call(false,Beasts.BEAR,1)
	s.bag=[Items.make("meat",8)]
	bear.list[0].p=out.call(14.)
	time=0
	while bear.list[0].mood!="charge" and time<900:
		bear.rest=0.
		play(.1)
		time+=1
	t.test(bear.list[0].mood in ["charge","claw"],"the smell of meat brings a bear to the door at night")
	house.break_door(0,false)

func dens():
	var house=s.house
	if not house.ready_:return
	w.herds.clear()
	g.climate.jump(DAY)
	s.time=g.climate.time
	house.break_door(0,false)
	house.doors.erase(house.key_of(house.s))
	var way=house.ways[0]
	g.walker.hero.p=house.to_world(Vector2(way.x,way.z+6.))
	s.at=s.here()
	play(.3)
	var r=RandomNumberGenerator.new()
	r.seed=5
	var q=ties.take_in(house.key_of(house.s),Beasts.BOAR,1,r)
	t.test(not q.is_empty() and q.list[0].floor==0 and house.is_open(0),"a boar has moved into a house, the door ajar")
	if q.is_empty():return
	t.test(absf(q.list[0].y-(house.s.y+Plans.level(house.s,0)))<.01,"it stands on the floor")
	s.notes.clear()
	ties.overheard(q.list[0].p+Vector2(4,0))
	t.test(s.notes.any(func(n):return "hırıltı" in n[0]),"he hears it before he sees it")
	w.alarm(q,q.list[0],q.list[0].p+Vector2(1,0),true)
	play(12.)
	t.test(q.list.is_empty() or q.list[0].floor<0,"driven out, it finds the door")
	# How often.
	Ties.share=1.
	ties.dens.clear()
	house.doors.erase(house.key_of(house.s))
	w.herds.clear()
	ties.den()
	t.test(ties.dens.size()==1,"each house is looked at once")
	Ties.share=0.
	w.herds.clear()

func saved():
	stand(field)
	var c=w.lay(Beasts.BEAR,false,field+Vector2(5,0),0.,1.)
	c.eaten=.4
	corpse(Vector2(12,0))
	var kept=s.pack()
	s.wild.dead=[]
	s.unpack(bytes_to_var(var_to_bytes(kept)))
	t.test(s.wild.dead.size()==1 and is_equal_approx(s.wild.dead[0].eaten,.4) and s.undead.list.size()==1,"half eaten, it is saved")

func cost():
	stand(field)
	var n=0
	for k in [Beasts.BOAR,Beasts.RABBIT,Beasts.DEER,Beasts.SHEEP,Beasts.WOLF]:
		herd(k,Vector2(25,-12+n*6),4)
		n+=1
	for i in 30:corpse(Vector2.from_angle(i*.7)*(12.+i))
	var spent=[]
	for i in 400:
		var t1=Time.get_ticks_usec()
		w.step(1./60.)
		u.step(1./60.)
		spent.append(Time.get_ticks_usec()-t1)
	spent.sort()
	print("A step with 20 animals and 30 of the dead: median ",spent[200]," us, p99 ",spent[396]," us, max ",spent[399]," us")
	t.test(spent[200]<4000,"thirty dead and twenty animals are no burden")
