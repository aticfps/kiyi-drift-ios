extends RefCounted
# Checks of the dead, run by tests/check.gd (PART=undead): how many are where, what they
# notice, the way around and through walls, fighting, guns, houses, cars and the save.
const L=preload("res://world/land.gd")
const Items=preload("res://life/items.gd")
const Loot=preload("res://life/loot.gd")
const Husk=preload("res://life/husk.gd")
const Field=preload("res://life/field.gd")
const Undead=preload("res://life/undead.gd")
const Fight=preload("res://life/fight.gd")
const Builds=preload("res://life/builds.gd")
const Body=preload("res://life/body.gd")
const Works=preload("res://life/works.gd")
var t
var by
var wild
var g
var h
var s
var u
var dt:=1./60.
var field:=Vector2.ZERO

func _init(to):
	t=to
	by=load("res://tests/life.gd").new(to)
	wild=load("res://tests/wild.gd").new(to)

func run(tree:SceneTree):
	var kept=Undead.share
	Undead.share=1.
	tables()
	mazes()
	await played(tree)
	Undead.share=kept

# --- Tables -----------------------------------------------------------------------------

func tables():
	var bad=[]
	for id in Fight.HAND.keys()+Fight.GUN.keys()+Undead.POCKETS.keys()+["rounds","shells"]:
		if not Items.DEF.has(id):bad.append(id)
	for id in Fight.HAND.keys()+Fight.GUN.keys():
		if not Items.DEF[id].has("uses"):bad.append(id+" lasts for ever")
	for table in [Loot.HOME,Loot.SHED,Loot.AUTO,Loot.CAR,Loot.COATS,Loot.DRAWER,Loot.PLACE.police[5]]:
		for id in table:
			if not Items.DEF.has(id):bad.append(id)
	t.test(bad.is_empty(),"every weapon is a known thing that wears out: %s"%[bad])
	Husk.make()
	var img=Husk.film.get_image()
	var sound=img.get_width()==39
	for name in Husk.CLIPS:
		for k in 5:
			var f=Husk.frame(name,k/4.)
			var c=Husk.clip(name)
			sound=sound and f.x>=c[0] and f.y<c[0]+c[1] and f.z>=0. and f.z<=1.
	for y in img.get_height():
		for x in 39:
			var c=img.get_pixel(x,y)
			if is_nan(c.r+c.g+c.b+c.a) or absf(c.a)>4.:sound=false
	for m in Husk.meshes:
		var box=m.get_aabb()
		if box.position.y<-.03 or box.end.y<1.7 or box.end.y>2.05 or m.surface_get_array_len(0)/3>2600:
			print("Body ",box," ",m.surface_get_array_len(0)/3)
			sound=false
	t.test(sound,"every movement is kept whole, every body is lifesize")
	# Head down when it lies, up when it walks.
	var head=func(name,k):
		var row=int(Husk.frame(name,k).y)
		return img.get_pixel(3*3+1,row)
	var city=L.city_of(0,0)
	var town=L.node(8,-8)
	var sum=func(at:Vector2,r:float):
		var n=0
		var cells=0
		for x in range(-int(r/48.),int(r/48.)+1):
			for y in range(-int(r/48.),int(r/48.)+1):
				n+=Undead.crowd(Undead.cell_of(at)+Vector2i(x,y))
				cells+=1
		return n/float(cells)
	var core=sum.call(city.p,200.)
	var edge=sum.call(city.p+Vector2(city.radius*.8,0),200.)
	var small=sum.call(town.p,100.)
	var out=sum.call(Vector2(-3000,2200),900.)
	print("The dead per 48 m square: city centre %.1f, its edge %.1f, a town %.1f, the country %.3f"%[core,edge,small,out])
	t.test(core>3. and core>edge*1.4 and edge>small*.5 and small>.4 and out<.2,"crowds in the city, hardly one in the woods")
	t.test(Undead.crowd(Vector2i(100,101))==Undead.crowd(Vector2i(100,101)),"the same place always holds the same number")

func mazes():
	# A room with one door: around the wall, or through it when it is weak.
	for cost in [4,80]:
		var f=Field.new(Vector2.ZERO,20,20,1.)
		for x in 20:
			if x!=18:f.down[9*20+x]=cost
		f.aim(Vector2(2.5,15.5))
		f.solve()
		var p=Vector2(2.5,3.5)
		var through=false
		for i in 60:
			var n=f.next(p)
			if n.is_empty():break
			through=through or n[1]>0
			p=f.middle(n[0])
		t.test(p.distance_to(Vector2(2.5,15.5))<.1 and through==(cost==4),"they go around a strong wall" if cost==80 else "they go through a weak one")
	var f=Field.new(Vector2.ZERO,44,44,1.)
	for i in 60:f.disc(Vector2(fposmod(i*7.3,44.),fposmod(i*13.7,44.)),1.1)
	f.aim(Vector2(22.5,22.5))
	var a=Time.get_ticks_usec()
	f.solve()
	print("A way across 44 x 44 m takes ",(Time.get_ticks_usec()-a)/1000.," ms on the worker")
	var arrived=0
	for k in 20:
		var p=Vector2(1.5+k*2,.5)
		for i in 120:
			var n=f.next(p)
			if n.is_empty():break
			p=f.middle(n[0])
		if p.distance_to(Vector2(22.5,22.5))<1.:arrived+=1
	t.test(arrived>=18,"from everywhere a way leads there: %d of 20"%arrived)

# --- Played -----------------------------------------------------------------------------

func play(seconds:float):by.play(g,seconds)

# A clean slate at a place: nobody but those put there.
func stand(p:Vector2,time:=3.45):
	s.skills.clear()
	wild.stand(p,time)
	u.clear()
	u.show()
	u.many=0.
	s.fight.clear()
	s.began=time-1.
	s.bag=[]
	s.builds.clear()
	s.hunt.arm=""
	g.lights.torch=false
	s.notes.clear()
	g.paint()

# One of them, wide awake or not.
func put(off:Vector2,kind:=0,awake:=true)->Dictionary:
	var z=u.rise(s.here()+off,kind,37+u.list.size())
	z.yaw=Vector2.UP.angle_to(-off)
	z.aim=z.yaw
	z.think=0.
	z.wait=99.
	z.turn=NAN
	if awake:
		z.heat=16.
		z.goal=s.here()
	return z

func played(tree:SceneTree):
	var t0=Time.get_ticks_msec()
	tree.root.size=Vector2i(896,414)
	g=load("res://coast.tscn").instantiate()
	tree.root.add_child(g)
	g.set_physics_process(false)
	g.set_process(false)
	await tree.process_frame
	h=g.hud
	s=g.life
	u=s.undead
	u.at_once=true
	s.dice.seed=4
	u.dice.seed=4
	for q in [wild]:
		q.g=g
		q.h=h
		q.s=s
	g.on_action("life")
	field=wild.bare_field()
	senses()
	chase()
	pushing()
	blows()
	guns()
	walls()
	houses()
	cars()
	crowds()
	print("Played the dead ",Time.get_ticks_msec()-t0," ms")
	g.hud=null
	g.queue_free()
	await tree.process_frame

func senses():
	stand(field)
	var ahead=put(Vector2(12,0),0,false)
	u.survey(field)
	t.test(u.sees(ahead,field,12.),"by day it sees him twelve metres off")
	ahead.yaw+=PI
	t.test(not u.sees(ahead,field,12.) and u.sees(ahead,field,1.3),"not behind its back")
	stand(field,3.98)
	g.weather.reset(g.climate)
	for i in 5:g.paint()
	var night=put(Vector2(12,0),0,false)
	u.survey(field)
	var dark=u.sees(night,field,12.)
	s.flare=1.
	var lit=u.sees(night,field,12.)
	var far=u.beacon()
	s.flare=0.
	print("In the dark: seen ",dark,", with a torch ",lit,", torch noticed from ",roundi(far)," m, dark ",g.lights.dark)
	t.test(not dark and lit and far>25.,"darkness hides him, a torch gives him away")
	stand(field)
	var deaf=put(Vector2(0,30),0,false)
	deaf.yaw=PI*.5
	s.start("tell","-")
	u.step(.4)
	var quiet=deaf.heat
	s.sound(field,60.)
	t.test(quiet<=0. and deaf.heat>5. and deaf.goal.distance_to(field)<6.,"a noise turns it around")
	stand(field)
	u.many=1.
	# As if a town stood within earshot.
	var c=Undead.cell_of(field+Vector2(200,0))
	u.add(c,8)
	s.sound(field,420.)
	for i in 80:u.ask_around()
	var on_way=0
	for q in u.coming:
		if Undead.cell_of(q.from)==c:on_way+=q.n
	t.test(on_way>=1 and u.count(c)==Undead.crowd(c)+8-on_way and on_way<8,"a shot brings %d of 8 from 200 m off"%on_way)
	if not u.coming.is_empty():
		u.many=0.
		on_way=0
		for q in u.coming:on_way+=q.n
		s.time+=.1
		u.arrive(field)
		t.test(u.list.size()==on_way and u.list.all(func(z):return z.p.distance_to(field)>20. and z.heat>0.),"they arrive when the time has passed")

func chase():
	for wear in [["tee"],["sweater","parka","gloves","thermal","boots"]]:
		var hurt=0.
		var held=false
		var time=0.
		for k in 5:
			stand(field)
			s.body.worn={}
			for id in wear:s.body.worn[Items.DEF[id].slot]=Items.make(id)
			var z=put(Vector2(11,3))
			time=0.
			while u.holding==0 and time<16.:
				play(.1)
				time+=.1
			held=held or u.holding>0
			play(10.)
			hurt+=s.body.wounds.size()
			if k==0 and wear.size()==1:t.test(z.p.distance_to(s.here())<1.3 and time>5.,"it walks up to him in %.1f s"%time)
		if wear.size()==1:
			t.test(held and hurt>8.,"it takes hold and bites: %d wounds in 5 x 10 s"%hurt)
			bare=hurt
		else:t.test(hurt<bare*.75 and hurt>0.,"thick clothes keep some teeth out: %d against %d"%[hurt,bare])
	# Walking away is enough for one of the common ones.
	stand(field)
	var slow=put(Vector2(4,0))
	var fast=put(Vector2(4.5,1),2)
	t.touch(h,5,Vector2(136,h.size.y-91),true)
	t.drag(h,5,Vector2(136,h.size.y-91)+Vector2(-52,0))
	play(6.)
	t.touch(h,5,Vector2.ZERO,false)
	var a=slow.p.distance_to(s.here())
	var b=fast.p.distance_to(s.here())
	t.test(a>6. and b<a,"he outwalks the slow one, not the quick one: %.1f and %.1f m"%[a,b])
	# Work is dropped when one comes.
	stand(field)
	s.rest()
	put(Vector2(14,0))
	play(1.)
	t.test(not s.resting and s.notes.any(func(n):return n[0].contains("Zombi")),"he does not go on resting while one comes")
	stand(field)
	s.body.tired=1.
	put(Vector2(14,0))
	s.sleep()
	t.test(not s.body.asleep,"nobody falls asleep with one near")
var bare:=0.

func pushing():
	stand(field)
	var z=put(Vector2(.8,0))
	play(2.2)
	t.test(u.holding==1 and s.fight.freedom()<.5 and s.fight.close()=="push","held, he hardly gets away")
	var breath=s.body.breath
	by.press(h,9,h.life_screen.shove_at())
	t.test(z.mood in ["reel","down"] and s.body.breath<breath and s.game.walker.motion.gesture=="push","the button pushes it off")
	play(.3)
	t.test(u.holding==0,"he is free")
	var down=0
	for k in 40:
		stand(field)
		z=put(Vector2(.9,0))
		s.fight.shove()
		if z.mood=="down":down+=1
	t.test(down>8 and down<28,"now and then one goes down: %d of 40"%down)
	stand(field)
	z=put(Vector2(.7,0))
	u.topple(z,Vector2.RIGHT)
	t.test(s.fight.close()=="stomp","one that lies can be trodden on")
	var n=0
	while u.list.has(z) and n<9:
		z.stay=9.
		s.fight.rest=0.
		by.press(h,9,h.life_screen.shove_at())
		n+=1
	t.test(not u.list.has(z) and u.bodies.size()==1 and n>=3,"after %d kicks it is over"%n)

func blows():
	var need={}
	for id in Fight.HAND:
		var n=0
		for k in 10:
			stand(field)
			s.bag=[Items.make(id)]
			s.hunt.take_up(id)
			var z=put(Vector2(1.,0))
			while u.list.has(z) and n<400:
				# Standing up to be hit: only the count matters here.
				s.body.breath=1.
				z.mood="idle"
				z.p=field+Vector2(1.,0)
				z.stay=0.
				s.fight.blow={"id":id,"t":.7,"secs":1.,"way":Vector2.RIGHT,"done":true}
				s.fight.land()
				n+=1
		need[id]=n/10.
	print("Blows for one of them: ",need)
	t.test(need.axe<2.2 and need.stone_axe<2.8 and need.stone_knife>need.knife and need.club>need.bat and need.stone_knife<6.,"an axe takes one or two blows, a stone knife four or so")
	stand(field)
	s.bag=[Items.make("axe")]
	by.press(h,8,h.life_screen.arm_button().get_center())
	t.test(s.hunt.arm=="axe" and h.life_screen.at_ready() and s.works.in_hand()=="axe" and h.life_screen.arm_name()=="BALTA","the axe is taken in hand")
	var z=put(Vector2(1.3,0))
	z.think=9.
	var left=s.bag[0].left
	t.touch(h,8,h.life_screen.main_button(),true)
	play(.3)
	t.test(not s.fight.blow.is_empty() and z.hp>=1.,"the blow takes time to land")
	play(4.5)
	t.touch(h,8,h.life_screen.main_button(),false)
	t.test(not u.list.has(z) and s.bag[0].left<left and s.body.breath<.9 and s.fight.killed==1,"holding the button goes on striking till it falls")
	var b=u.bodies[0]
	g.walker.hero.p=b.p+Vector2(.5,0)
	s.feel()
	t.test(s.offers.any(func(o):return o.do=="frisk"),"the body can be searched")
	by.take_offer(g,h,"frisk")
	play(3.2)
	t.test(b.has("things"),"and is, once")
	h.life_screen.close()
	stand(field)
	s.bag=[Items.make("stick",2),Items.make("stone_knife")]
	t.test(by.make(g,h,"Sopa yont") and s.has("club"),"a club is whittled")
	stand(field)
	s.bag=[Items.make("bow"),Items.make("fletched",9)]
	s.hunt.arm="bow"
	z=put(Vector2(9,0))
	var shot=0
	while u.list.has(z) and shot<9:
		z.mood="idle"
		z.p=field+Vector2(9,0)
		z.pace=0.
		s.hunt.pull=1.
		s.hunt.aiming=true
		s.hunt.way=Vector2.RIGHT
		s.hunt.loose()
		for i in 40:s.hunt.step(dt)
		shot+=1
	t.test(not u.list.has(z) and shot<=5,"arrows bring one down: %d"%shot)

func guns():
	for id in ["pistol","shotgun"]:
		stand(field)
		s.bag=[Items.make(id,1,{"load":0}),Items.make(Fight.GUN[id].ammo,20)]
		s.hunt.take_up(id)
		s.fight.fire(Vector2.RIGHT,1.)
		var empty=s.fight.filling>0.
		play(3.6)
		var full=s.fight.loaded(id)==Fight.GUN[id].holds and s.fight.rounds(id)==20-Fight.GUN[id].holds
		var n=0
		for k in 8:
			var z=put(Vector2(7,0))
			while u.list.has(z) and n<90:
				z.mood="idle"
				z.p=field+Vector2(7,0)
				z.pace=0.
				s.bag[0].load=2
				s.fight.rest=0.
				s.fight.filling=0.
				s.fight.fire(Vector2.RIGHT,1.)
				n+=1
		print("Shots for one of them with the ",id," at 7 m: ",n/8.)
		t.test(empty and full and n<=(24 if id=="pistol" else 14),"the %s is loaded, shoots and kills"%id)
	stand(field)
	s.bag=[Items.make("pistol",1,{"load":3}),Items.make("rounds",2)]
	by.press(h,8,h.life_screen.arm_button().get_center())
	t.touch(h,8,h.life_screen.main_button(),true)
	play(.8)
	t.touch(h,8,h.life_screen.main_button(),false)
	t.test(s.bag[0].load==2 and s.fight.flash>0. and s.wild.din>200.,"aim, let go, and everyone hears it")

func build(k:Vector3i,kind:String):
	s.builds.pieces[k]={"kind":kind,"at":k,"n":Builds.steps(kind),"hp":1.,"daub":0,"level":snappedf(s.builds.level_at(k),.01),"open":false,"turn":0,"day":s.time}
	s.builds.touch(k)

func walls():
	# Four walls around him, one of wattle.
	stand(field)
	var c=Builds.cell_of(field)
	var ring=[Vector3i(c.x,c.y,0),Vector3i(c.x,c.y+1,0),Vector3i(c.x,c.y,1),Vector3i(c.x+1,c.y,1)]
	for i in 4:build(ring[i],"wattle" if i==0 else "palisade")
	g.walker.hero.p=(Vector2(c)+Vector2(.5,.5))*Builds.CELL
	s.at=s.here()
	s.sense=0.
	s.feel()
	var gang=[]
	for k in 4:gang.append(put(Vector2.from_angle(k*1.4)*7.))
	u.look=0.
	var time=0.
	while s.builds.pieces.has(ring[0]) and time<120.:
		for z in gang:
			z.heat=16.
			z.goal=s.here()
		play(1.)
		time+=1.
		if time==20.:t.test(gang.any(func(z):return z.mood=="bang") and u.holding==0,"they beat on what keeps them out")
	t.test(not s.builds.pieces.has(ring[0]) and s.builds.pieces.has(ring[1]) and s.builds.pieces.has(ring[2]) and time>20.,"the weakest wall gives way, after %d s"%time)
	time=0.
	while u.holding==0 and time<20. and s.over=="":
		play(1.)
		time+=1.
	t.test(u.holding>0 or not s.body.wounds.is_empty(),"and they come through the gap")

func houses():
	var town=L.node(8,-8)
	stand(town.p)
	g.scene.update(town.p,215.)
	g.scene.finish()
	s.house.scan=0.
	var it=null
	for k in g.scene.chunks:
		for q in g.scene.chunks[k].items:
			if q.get("build")!=null and q.build.use=="house" and (it==null or q.build.p.distance_to(town.p)<it.build.p.distance_to(town.p)):it=q
	t.test(it!=null,"a house in the test town")
	if it==null:return
	var house=s.house
	house.take(it)
	house.collect(0,true)
	house.set_door(0,false)
	var way=house.ways[0]
	var out=house.to_world(Vector2(way.x,way.z+2.2))
	var within=house.to_world(Vector2(way.x,way.z-1.))
	u.many=1.
	u.housed={}
	var found=0
	for f in 1:
		u.indoors()
		found=u.housed[house.key_of(house.s)][0]
	t.test(found>=0 and u.list.filter(func(z):return z.floor==0).size()<=found,"who is in the house follows from the place: %d"%found)
	var seen=0
	var full=0
	for k in 200:
		var r=Loot.dice(Vector2(k*31,k*17),700)
		if r.randf()<Undead.TENANTS.home:full+=1
		seen+=1
	t.test(full>50 and full<120,"somebody waits in every second or third home")
	u.many=0.
	u.list=[]
	u.housed={}
	# He shuts himself in; two of them beat the door down.
	g.walker.hero.p=within
	s.at=within
	play(.5)
	t.test(house.inside and not house.is_open(0),"he stands inside behind a shut door")
	var pair=[]
	for k in 2:
		var z=u.rise(out+Vector2(k*.7,0).rotated(house.s.yaw),0,40+k)
		pair.append(z)
	var time=0.
	while not house.is_broken(0) and time<130.:
		for z in pair:
			z.heat=16.
			z.goal=s.here()
		play(1.)
		time+=1.
	t.test(house.is_broken(0) and house.is_open(0) and time>25.,"the door holds two of them for %d s"%time)
	time=0.
	while s.over=="" and s.body.wounds.is_empty() and u.holding==0 and time<25.:
		play(.5)
		time+=.5
	t.test(pair.any(func(z):return z.floor==0) and (u.holding>0 or not s.body.wounds.is_empty()),"then they are in the room")
	u.list=[]
	u.holding=0
	s.over=""
	s.body=Body.new(4)
	s.bag=[Items.make("stick",4),Items.make("cord")]
	play(.3)
	g.walker.hero.p=house.to_world(Vector2(way.x,way.z-.7))
	s.feel()
	t.test(s.offers.any(func(o):return o.do=="fix"),"a broken door can be mended")
	by.take_offer(g,h,"fix")
	play(11.)
	t.test(not house.is_broken(0) and not house.is_open(0) and not s.has("cord"),"and shuts again")
	house.drop()
	g.walker.room=house

func cars():
	stand(field)
	s.cars.list.clear()
	var z=put(Vector2(0,-14),0,false)
	g.sim.reset(field,0.)
	g.sim.v=Vector2(0,-11.)
	var before=g.sim.v.length()
	var sim=g.sim
	for i in 90:
		sim.p+=sim.v*dt
		u.run_over()
	t.test(not u.list.has(z) and u.bodies.size()==1 and sim.v.length()<before and sim.v.length()>before*.7,"a car runs one down and feels it: %.1f to %.1f m/s"%[before,sim.v.length()])
	z=put(Vector2(0,-2.),0,false)
	sim.p=field
	sim.v=Vector2(0,-3.)
	u.run_over()
	t.test(u.list.has(z) and z.mood=="down","slowly it only knocks it over")
	sim.v=Vector2.ZERO

func crowds():
	stand(field)
	for k in 60:
		var z=put(Vector2.from_angle(k*2.4)*(4.+k*.55),0 if k%3 else 1)
		z.think=k%18/60.
	var spent=[]
	s.body.health=1.
	for i in 420:
		var a=Time.get_ticks_usec()
		u.step(dt)
		spent.append(Time.get_ticks_usec()-a)
		s.over=""
		s.body.health=1.
		s.body.wounds.clear()
	spent.sort()
	print("A step with 60 of them after him: median ",spent[210]," us, p99 ",spent[415]," us, max ",spent[419]," us")
	var crushed=0
	for a in u.list:
		for b in u.list:
			if not is_same(a,b) and a.p.distance_to(b.p)<.2:crushed+=1
	t.test(crushed<8,"they do not stand in one another: %d"%crushed)
	t.test(u.holding>=2,"the first ones have him")
	# Saved and loaded.
	u.bodies.append({"p":field,"y":0.,"yaw":0.,"look":1,"who":3,"clip":"back","day":s.time,"home":Vector2i.ZERO,"floor":-1,"size":1.,"gore":.5,"t":1.})
	u.add(Vector2i(3,4),-1)
	var many=u.list.size()
	var kept=str_to_var(var_to_str(s.pack()))
	u.unpack(kept.undead)
	t.test(u.list.size()==many and u.bodies.size()==1 and u.shift.has(Vector2i(3,4)),"the save keeps them")
	u.show()
	# Drawn, each once.
	u.draw(dt)
	var shown=0
	for m in u.sheets:shown+=m.visible_instance_count
	t.test(shown==u.list.size()+1,"every one of them is drawn: %d"%shown)
	# Death at their hands.
	stand(field)
	for k in 5:put(Vector2.from_angle(k*1.25)*1.2)
	var time=0.
	while s.over=="" and time<90.:
		play(1.)
		time+=1.
	t.test(s.over!="" and time>5.,"five of them kill him in %d s: %s"%[time,s.over])
	# The free drive knows nothing of them.
	g.on_action("home")
	g.on_action("start")
	t.test(not s.on and u.list.is_empty() and not u.visible,"the free drive is as it was")
