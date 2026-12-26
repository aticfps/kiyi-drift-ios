extends RefCounted
# Building: placing, raising step by step, walls that stop legs, wind and light, a room that
# keeps warmth, wear and repair. Runs inside the played life of tests/life.gd.
const L=preload("res://world/land.gd")
const Items=preload("res://life/items.gd")
const Builds=preload("res://life/builds.gd")
const Forage=preload("res://life/forage.gd")
var t
var by
var g
var h
var s
var b
var o:=Vector2i.ZERO

func _init(checks,player,game):
	t=checks
	by=player
	g=game
	h=g.hud
	s=g.life
	b=s.builds

# A place where three by four cells are free.
func clear_place()->bool:
	var seen=Vector2.INF
	var from=g.walker.hero.p
	var open=L.find(from,30.,90,func(q):
		var town=L.nearest_node(q)
		return L.slope(q).length()<.05 and L.dist(q)>25. and absf(L.road_at(q)[0])>30. and L.sample(q)[3]<.4 and (town.is_empty() or town.p.distance_to(q)>town.radius+60.))
	if open!=Vector2.INF:from=open
	for i in 1500:
		var c=Builds.cell_of(from+Vector2.from_angle(i*2.4)*sqrt(i)*1.7)
		if from.distance_to(Vector2(c)*2.)>1. and (i%40==0 or seen.distance_to(Vector2(c)*2.)>45.):
			seen=Vector2(c)*2.
			g.scene.update(Vector2(c)*2.,70.)
			g.walker.gather(Vector2(c)*2.)
		var good=true
		for x in 4:
			for y in 5:
				if good and b.why_not(Vector3i(c.x+x,c.y+y,Builds.ALONG),"logs")!="":good=false
				if good and b.why_not(Vector3i(c.x+x,c.y+y,Builds.ACROSS),"logs")!="":good=false
		if good:
			o=c
			return true
	return false

func put(kind:String,x:int,y:int,z:int,done:=true,turn:=0)->Dictionary:
	var k=Vector3i(o.x+x,o.y+y,z)
	b.pieces[k]={"kind":kind,"at":k,"n":Builds.steps(kind) if done else 0,"hp":1.,"daub":0,"level":snappedf(b.level_at(k),.01),"open":false,"turn":turn,"day":snappedf(s.time,.01)}
	b.touch(k)
	return b.pieces[k]

func at(x:float,y:float)->Vector2:
	return Vector2(o)*2.+Vector2(x,y)

func stand(p:Vector2,aim:=Vector2(0,-1)):
	g.walker.hero.p=p
	g.walker.hero.aim=aim
	g.walker.pose()
	s.feel()
	b.draw(p)

func house(wall:="logs"):
	b.clear()
	for x in 2:
		put(wall,x,0,0)
		if x==0:put(wall,x,2,0)
	put("door",1,2,0)
	for y in 2:
		put(wall,0,y,1)
		put(wall,2,y,1)
	for x in 2:
		for y in 2:put("roof",x,y,2)
	put("hearth",0,0,3,true,1)
	put("bunk",1,0,3,true,3)

func run():
	var kept=[g.climate.time,s.time,s.bag,s.body.tired]
	s.step_out()
	s.bag=[]
	s.fires.clear()
	s.shelters.clear()
	g.weather.rain=0.
	g.weather.gust=0.
	t.test(clear_place(),"flat open ground to build on")
	s.skills.hours.build=20.
	placing()
	raising()
	rooms()
	wear()
	ground_work()
	sleeping()
	tower()
	var packed=var_to_str(b.pack())
	b.unpack(str_to_var(packed))
	# The last digit of a height may come out of the text another way.
	t.test(JSON.stringify(b.pack())==JSON.stringify(str_to_var(packed)) and b.pieces.size()>10,"a house is kept with the life")
	s.piles.clear()
	s.fires.clear()
	b.clear()
	put("logs",0,0,0)
	put("fence",1,0,0)
	g.climate.jump(kept[0])
	s.time=kept[1]
	s.bag=kept[2]
	s.body.tired=kept[3]
	s.body.core=36.8
	s.stop()
	stand(at(1.,3.))

func placing():
	stand(at(1.,1.7))
	by.make(g,h,"Kütük duvar")
	b.draw(s.here())
	t.test(b.placing=="logs" and b.ghost.visible and b.spot==Vector3i(o.x,o.y,0) and b.fine and s.offers[0].do=="put","a wall is tried out in front of him")
	g.walker.hero.aim=Vector2(1,0)
	b.draw(s.here())
	t.test(b.spot==Vector3i(o.x+1,o.y,1),"it turns with him")
	g.walker.hero.aim=Vector2(0,-1)
	by.press(h,9,h.life_screen.main_button())
	t.test(b.pieces.size()==1 and b.pieces.values()[0].n==0 and b.placing=="logs","set out with pegs, and on to the next")
	b.draw(s.here())
	t.test(not b.fine,"not twice in one place")
	by.press(h,9,h.life_screen.side_button(0).get_center())
	t.test(b.placing=="" and not b.ghost.visible,"done placing")
	t.test(b.why_not(Vector3i(o.x+5,o.y+9,2),"roof")!="","no roof without a wall")
	var tree=null
	for k in g.scene.chunks:
		for one in g.scene.chunks[k].trees:
			if one[0].distance_to(Builds.middle(Vector3i(Builds.cell_of(one[0]).x,Builds.cell_of(one[0]).y,2)))>.8 or not L.dist(one[0])>5.:continue
			if tree==null or one[0].distance_to(s.here())<tree.distance_to(s.here()):tree=one[0]
	print("The nearest tree stands ",snappedf(tree.distance_to(s.here()),.1)," m away")
	var was=g.walker.hero.p
	stand(tree+Vector2(2.,2.))
	g.walker.gathered=Vector2.INF
	for i in 3:g._physics_process(1./60.)
	var c=Builds.cell_of(Vector2(tree.x,tree.y))
	t.test(b.why_not(Vector3i(c.x,c.y,3),"tower")!="" or b.why_not(Vector3i(c.x,c.y,2),"tower")!="","no tower in a tree")
	stand(was)

func raising():
	var k=Vector3i(o.x,o.y,0)
	stand(at(1.,.9))
	t.test(not g.walker.inside(Builds.middle(k),.3),"pegs stop nobody")
	by.press(h,9,h.life_screen.main_button())
	t.test(s.doing.is_empty() and b.pieces[k].n==0 and s.notes[-1][0].contains("Balta"),"says what is missing")
	s.bag=[Items.make("stone_axe"),Items.make("log",2)]
	s.feel()
	var clock=s.time
	by.take_offer(g,h,"build")
	t.test(b.pieces[k].n==2 and Items.count(s.bag,"log")==0 and s.time-clock>.015,"two logs up, one after the other, in more than half an hour")
	# The rest from a heap near by.
	s.leave_at(at(1.4,3.),[Items.make("log",6)])
	s.feel()
	for i in 3:by.take_offer(g,h,"build")
	t.test(b.whole(k),"the rest comes from the heap")
	t.test(s.piles.size()==1 and Items.count(s.piles[0].things,"log")==1 and s.has("stone_axe"),"what is left over stays there")
	s.feel()
	t.test(g.walker.inside(Builds.middle(k),.3) and not g.walker.inside(g.walker.hero.p,.3),"now it stops him")
	b.draw(s.here())
	t.test(b.blocks.size()>0,"and is to be seen")
	s.start("raze",k)
	by.wait_done(g)
	t.test(not b.pieces.has(k) and s.piles.any(func(q):return Items.count(q.things,"log")>=4),"taken down, most of it comes back")
	s.piles.clear()

func rooms():
	house()
	var inside=at(2.6,2.6)
	stand(inside)
	var r=b.room_at(inside)
	t.test(r.cells.size()==4 and r.closed>.7 and r.roofed>.99 and r.hearths.size()==1,"four walls and a roof make a room")
	t.test(b.room_at(at(1.,7.)).is_empty(),"outside there is none")
	t.test(b.caps.size()==1 and b.caps.values()[0].cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY,"the roof over his head opens")
	b.draw(at(1.,7.))
	t.test(b.caps.values()[0].cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_ON,"and shuts when he is out")
	b.draw(inside)
	g.weather.rain=1.
	g.weather.gust=1.
	var e=s.around()
	s.feel()
	t.test(e.rain<.01 and e.wind<.35 and s.dry>.99 and s.indoors>.6,"neither rain nor much wind inside")
	var door=b.pieces[Vector3i(o.x+1,o.y+2,0)]
	stand(at(3.,3.))
	t.test(g.walker.inside(Builds.middle(door.at),.3),"a shut door is a wall")
	by.take_offer(g,h,"swing")
	# It takes its time to swing.
	for i in 60:b.turn_doors(.05)
	s.feel()
	g.weather.gust=1.
	t.test(door.open and not g.walker.inside(Builds.middle(door.at),.34) and s.around().wind>e.wind,"open it lets him through, and the wind")
	by.take_offer(g,h,"swing")
	for i in 60:b.turn_doors(.05)
	g.weather.rain=0.
	g.weather.gust=0.
	# A winter night: outside, by the fire, and after it went out.
	var from=[g.climate.time,s.time]
	g.climate.jump(18.9)
	s.time=18.9
	stand(at(1.6,1.2),Vector2(-1,-.2))
	var bare=s.around().air
	s.bag=[Items.make("matches"),Items.make("stick",4),Items.make("grass",2)]
	s.dice.seed=7
	s.feel()
	for i in 6:
		if s.fires.nearest(s.here(),2.,true)>=0:break
		s.bag=[Items.make("matches"),Items.make("stick",4),Items.make("grass",2)]
		by.take_offer(g,h,"fire")
	t.test(s.fires.list.size()==1 and s.fires.list[0].p.distance_to(Builds.seat(b.pieces[Vector3i(o.x,o.y,3)]))<.05,"a fire in the hearth")
	var outside=at(1.,8.)
	for i in 80:
		s.fires.list[0].wood=5.
		s.fires.burn(.1,1.,1.)
		b.tick(.1,inside)
	t.test(s.fires.list[0].lit and s.fires.list[0].damp<.1,"rain does not reach it")
	var warm=b.warmth(inside)
	t.test(warm>12. and b.warmth(outside)==0. and s.around().air>bare+10.,"it warms the house by %d degrees"%roundi(warm))
	s.fires.list[0].lit=false
	s.fires.list[0].heat=0.
	for i in 30:b.tick(.1,inside)
	var later=b.warmth(inside)
	t.test(later>warm*.3 and later<warm*.9,"three hours after the fire it still holds %d"%roundi(later))
	house("wattle")
	b.heat[b.room_at(inside).key]=[warm,s.time]
	for i in 30:b.tick(.1,inside)
	var thin=b.warmth(inside)
	t.test(thin<later-1.5,"wattle keeps it less long")
	var gaps=b.room_at(inside).leak
	for q in b.pieces.values():
		if q.kind=="wattle":q.daub=2
	b.version+=1
	t.test(b.room_at(inside).leak<gaps*.7,"clay on the walls keeps more in")
	s.fires.clear()
	g.climate.jump(from[0])
	s.time=from[1]

func wear():
	house()
	var roof=b.pieces[Vector3i(o.x,o.y,2)]
	var wall=b.pieces[Vector3i(o.x,o.y,0)]
	b.age(1.,8.)
	t.test(roof.hp<.7 and wall.hp>.85 and roof.hp<wall.hp,"a storm tears at the roof more than at the logs")
	stand(at(1.4,3.))
	s.piles.clear()
	s.bag=[Items.make("bough",14)]
	s.feel()
	var before=roof.hp
	var mended=0
	for q in b.pieces.values():
		if q.kind=="roof" and q.hp<.8:mended+=1
	by.take_offer(g,h,"mend")
	t.test(mended==4 and b.pieces.values().any(func(q):return q.kind=="roof" and q.hp>before+.3) and Items.count(s.bag,"bough")<14,"boughs mend it")
	var struck=wall.hp
	b.crushed(at(1.,-6.),at(1.,3.))
	t.test(wall.hp<struck-.3 and roof.hp<1.,"a tree falls on the house")
	b.age(0.,24.)
	t.test(not b.pieces.has(roof.at) and b.pieces.has(wall.at) and not s.piles.is_empty(),"left alone the roof comes down, the logs stay")
	s.piles.clear()

func ground_work():
	b.clear()
	# Clay from wet ground, stones off a boulder.
	var rock=null
	for key in g.scene.chunks:
		var e=g.scene.chunks[key]
		for i in e.rocks.size():
			if rock==null:rock=[key,i,e.rocks[i]]
	var home=g.walker.hero.p
	var shore=Vector2.INF
	for i in 4000:
		var q=Vector2(-40,560)+Vector2.from_angle(i*2.4)*sqrt(i)*6.
		if shore==Vector2.INF and L.dist(q)>.6 and L.dist(q)<2.4 and L.drive_dist(q)>2.:shore=q
	g.walker.hero.p=shore
	s.bag=[Items.make("shovel")]
	t.test(s.works.clay_here(shore) and not s.works.clay_here(home),"clay is found at the water's edge")
	s.works.finish("dig",null)
	var clay=Items.count(s.bag,"clay")
	for q in s.piles:clay+=Items.count(q.things,"clay")
	t.test(clay==4 and s.has("shovel"),"a spade lifts plenty of it")
	s.piles.clear()
	if rock!=null:
		s.bag=[Items.make("stone")]
		s.works.finish("quarry",rock)
		t.test(Items.count(s.bag,"stone")>=4 and s.works.chipped[rock[0]][rock[1]]==1,"stones broken off a boulder")
	# A stump in the way.
	var tree=[]
	for key in g.scene.chunks:
		var e=g.scene.chunks[key]
		for i in e.trees.size():
			if tree.is_empty() and not e.down.has(i):tree=[key,i,e.trees[i]]
	g.scene.windfall.today=s.time
	g.scene.windfall.bring_down(tree[0],tree[1],Vector2(0,1),g.scene.windfall.CUT)
	g.scene.windfall.clear_trunk(tree[0],tree[1])
	var p=tree[2][0]
	s.bag=[Items.make("axe")]
	stand(g.walker.safe(p+Vector2(.7,.3)))
	t.test(s.works.stump_at(s.here()).size()==3 and by.take_offer(g,h,"grub"),"a stump can be dug out")
	t.test(s.works.stump_at(s.here()).is_empty() and not g.scene.solids_near(p,2.).any(func(d):return Vector2(d.x,d.y).distance_to(p)<.05),"its place is free")
	stand(home)

func sleeping():
	house()
	s.bag=[]
	stand(at(3.,1.9))
	s.body.tired=.9
	var low=s.bed()
	t.test(by.take_offer(g,h,"bunk") or s.body.asleep,"a bunk to lie on")
	t.test(s.body.asleep and s.on_bunk and g.walker.lift>.3 and g.walker.motion.stance=="lie" and s.bed()>low+.2,"off the ground, better than the ground")
	s.wake()
	s.feel()
	t.test(g.walker.lift==0. and not g.walker.inside(g.walker.hero.p,.3) and not s.on_bunk,"and up again")

func tower():
	var q=put("tower",4,3,2)
	stand(at(9.,8.6))
	t.test(by.take_offer(g,h,"climb") and s.up_high() and g.walker.lift>3. and s.outlook()>1.5 and s.offers.size()==1,"up the tower")
	by.take_offer(g,h,"out")
	s.feel()
	t.test(s.home.is_empty() and g.walker.lift==0. and not g.walker.inside(g.walker.hero.p,.3),"and down")
	b.pieces.erase(q.at)
	b.touch(q.at)
