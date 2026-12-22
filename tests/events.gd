extends RefCounted
# Checks of what happens to the land (PART=events): wildfire, how it runs, what it burns and
# how it is put out; the helicopter and its crates; the great horde; what is kept.
const L=preload("res://world/land.gd")
const Blaze=preload("res://life/blaze.gd")
const Events=preload("res://life/events.gd")
const Items=preload("res://life/items.gd")
const Builds=preload("res://life/builds.gd")
const FILE:="user://check_events.save"
var t
var by
var g
var h
var s
var b
var e
var wood:=Vector2.ZERO

func _init(to):
	t=to
	by=load("res://tests/life.gd").new(to)

func stand(p:Vector2):
	g.walker.hero.p=p
	g.walker.velocity=Vector2.ZERO
	g.walker.gathered=Vector2(1e9,1e9)
	s.at=p
	s.home={}
	s.doing={}

func sky(at:float,gust:=.5):
	g.climate.jump(at)
	s.time=g.climate.time
	g.climate.air=28.
	g.weather.rain=0.
	g.weather.snowfall=0.
	g.weather.wetness=0.
	g.weather.gust=gust
	g.weather.wind=Vector2(1.,0.)

func run(tree:SceneTree):
	var t0=Time.get_ticks_msec()
	tree.root.size=Vector2i(896,414)
	g=load("res://coast.tscn").instantiate()
	tree.root.add_child(g)
	g.set_physics_process(false)
	g.set_process(false)
	await tree.process_frame
	h=g.hud
	s=g.life
	b=s.blaze
	e=s.events
	for name in [FILE,FILE+".old"]:DirAccess.remove_absolute(name)
	s.file=FILE
	s.dice.seed=5
	g.on_action("life")
	s.began=0.
	spreading()
	stops()
	burns()
	by_hand()
	starts()
	bottle()
	helicopter()
	crate()
	horde()
	radio()
	kept()
	for name in [FILE,FILE+".old"]:DirAccess.remove_absolute(name)
	print("Played events ",Time.get_ticks_msec()-t0," ms")
	g.hud=null
	g.queue_free()
	await tree.process_frame

# A dry wood away from water and roads.
func forest()->Vector2:
	return L.find(Vector2(2212,-1549),70.,40,func(p):
		for a in 9:
			var q=p+(Vector2.from_angle(a*TAU/8.)*45. if a<8 else Vector2.ZERO)
			var v=L.sample(q)
			if v[3]<.75 or v[1]<30. or absf(v[7])<30. or v[2]>300.:return false
		return true)

func alight(p:Vector2,secs:float,seed:=4)->Dictionary:
	b.clear()
	b.dice.seed=seed
	b.ignite(p)
	b.budget=600
	var front={"n":0,"east":0.,"west":0.,"most":0}
	var i=0
	while i<secs:
		b.spread(.5)
		i+=.5
		front.most=maxi(front.most,b.burning.size())
		for c in b.burning:
			front.east=maxf(front.east,b.middle(c).x-p.x)
			front.west=maxf(front.west,p.x-b.middle(c).x)
	front.n=black_cells()
	return front

func black_cells()->int:
	var n=0
	for q in b.scars.values():
		for v in q[1]:
			if v>0:n+=1
	return n

func spreading():
	sky(3.45)
	wood=forest()
	t.test(wood!=Vector2.INF,"there is a wood")
	var windy=alight(wood,90.)
	print("INFO fire after 90 s: ",windy)
	t.test(windy.most>12 and windy.east>windy.west*1.5 and windy.east>16. and windy.east<140.,"fire runs with the wind: %.0f m on, %.0f m back"%[windy.east,windy.west])
	sky(3.45,0.)
	g.weather.wind=Vector2(.06,0.)
	var still=alight(wood,90.)
	t.test(still.n+still.most<windy.n+windy.most,"slower without wind: %s"%still)
	sky(3.45)
	b.clear()
	b.ignite(wood)
	b.budget=60
	var secs=0
	while not b.burning.is_empty() and secs<900:
		b.spread(1.)
		secs+=1
	t.test(b.burning.is_empty() and black_cells()<=62 and black_cells()>25,"it burns out: %d cells in %d s"%[black_cells(),secs])
	t.test(b.black(b.cell_of(wood))>.9 and b.fuel(b.cell_of(wood))>.3 and not b.ignite(wood),"black ground does not burn again")
	var now=s.time
	s.time=now+11.
	t.test(b.burnt(wood)<.7 and b.burnt(wood)>.2,"it greens")
	s.time=now+18.
	t.test(b.burnt(wood)==0.,"and is gone")
	s.time=now

func stops():
	sky(3.45)
	b.clear()
	var road=L.road_spot(wood,3)[0]
	t.test(b.fuel(b.cell_of(road))==0.,"no fuel on asphalt")
	var sea=L.find(wood,60.,60,func(p):return L.sample(p)[1]<-4.)
	t.test(b.fuel(b.cell_of(sea))==0.,"none in water")
	g.weather.wetness=1.
	t.test(not b.ignite(wood),"wet wood does not catch")
	g.weather.wetness=0.
	b.ignite(wood)
	b.budget=300
	for i in 40:b.spread(.5)
	var had=b.burning.size()
	g.weather.rain=.9
	for i in 60:b.spread(.5)
	t.test(had>1 and b.burning.size()==0,"rain puts out %d cells"%had)
	g.weather.rain=0.
	g.climate.air=-2.
	t.test(b.dryness()==0.,"nothing burns in frost")
	g.climate.air=28.

func place():
	g.scene.clear()
	g.scene.update(wood,90.)
	g.scene.finish()
	stand(g.walker.safe(wood))

func burns():
	sky(3.45)
	b.clear()
	place()
	var at=Vector2i((s.here()/2.).floor())+Vector2i(3,0)
	s.builds.pieces[Vector3i(at.x,at.y,0)]={"kind":"fence","n":1,"hp":1.,"turn":0,"daub":0,"open":false,"day":s.time}
	s.builds.pieces[Vector3i(at.x,at.y,1)]={"kind":"stone","n":3,"hp":1.,"turn":0,"daub":0,"open":false,"day":s.time}
	s.builds.version+=1
	b.known.clear()
	var c=b.cell_of(Builds.middle(Vector3i(at.x,at.y,0)))
	b.burning[c]={"t":5.,"all":60.,"fuel":.6}
	b.burning[b.cell_of(Builds.middle(Vector3i(at.x,at.y,1)))]={"t":5.,"all":60.,"fuel":.6}
	for i in 45:b.consume(1.)
	t.test(not s.builds.pieces.has(Vector3i(at.x,at.y,0)) and s.builds.pieces.has(Vector3i(at.x,at.y,1)),"a fence burns, a stone wall stands")
	s.builds.pieces.clear()
	s.builds.version+=1
	# He himself.
	s.undead.many=1.
	s.undead.list.clear()
	s.undead.survey(s.here())
	b.clear()
	b.burning[b.cell_of(s.here())]={"t":5.,"all":60.,"fuel":.6}
	var health=s.body.health
	t.test(b.warmth(s.here())>20.,"it is hot there")
	b.draw(.02)
	t.test(b.flames.multimesh.visible_instance_count>0 and b.lit.size()==1 and b.loud(s.here())>.4,"seen, heard, and it gives light")
	b.step(.1)
	t.test(s.body.health<health and s.body.wounds.any(func(w):return w.kind=="burn") and s.mind.panic>.2,"who stands in it is burnt")
	var z=s.undead.rise(s.here(),0,3)
	for i in 100:b.step(.1)
	t.test(z.hp<=0. or not s.undead.list.has(z),"so are the dead")
	s.undead.list.clear()
	s.undead.many=0.
	s.body.wounds=[]
	s.body.health=1.
	# Plants and trees.
	b.clear()
	s.forage.refresh(s.here(),true)
	var had=s.forage.near.size()
	for x in range(-8,9):
		for y in range(-8,9):b.mark(b.cell_of(s.here())+Vector2i(x,y),1.)
	s.forage.refresh(s.here(),true)
	t.test(had>3 and s.forage.near.all(func(q):return q[0] in [6,7,8]),"nothing is left to gather: %d, %d"%[had,s.forage.near.size()])
	var tree=[]
	for k in g.scene.chunks:
		for q in g.scene.chunks[k].trees:
			if tree.is_empty() and q[0].distance_to(s.here())<20.:tree=q
	t.test(not tree.is_empty() and not s.works.leafy(tree),"burnt trees have no leaves")
	b.show_ground(true)
	t.test(g.scene.mat.get_shader_parameter("scorch_at").z>0. and g.scene.coast.get_shader_parameter("scorch_at").z>0.,"black ground is drawn")
	b.clear()
	t.test(g.scene.mat.get_shader_parameter("scorch_at").z==0.,"and costs nothing without fire")

func by_hand():
	sky(3.45,0.)
	place()
	s.bag=[Items.make("bucket",1,{"water":4.})]
	var c=b.cell_of(s.here())+Vector2i(1,0)
	stand(b.middle(c)+Vector2(-2.6,0))
	b.burning[c]={"t":6.,"all":60.,"fuel":.4}
	t.test(b.offers(s.here()).size()==1 and b.offers(s.here())[0].do=="quench","water for it")
	b.finish("quench",c)
	t.test(b.burning.is_empty() and s.bag[0].water==2. and b.ready_to_burn(c)==0.,"it is out and stays out")
	s.bag=[Items.make("shovel")]
	b.damp.clear()
	b.burning[c]={"t":6.,"all":60.,"fuel":.4}
	var has=b.offers(s.here())[0].do
	b.finish(has,c)
	t.test(has=="smother" and b.burning.is_empty(),"earth does as well")
	s.bag=[]
	b.burning[c]={"t":1.,"all":60.,"fuel":.4}
	for i in 20:b.finish("stamp",c)
	t.test(b.burning.is_empty(),"small flames are trodden out")
	s.body.wounds=[]

func starts():
	Blaze.share=1.
	sky(6.45,.9)
	b.clear()
	place()
	s.fires.clear()
	s.fires.start(s.here(),4.).heat=1.
	b.next=-1.
	s.began=3.
	for i in 400:
		if b.burning.is_empty():b.hours(.1)
	t.test(b.burning.is_empty(),"a fire he sits at does not run away")
	stand(s.here()+Vector2(24,0))
	for i in 600:
		if b.burning.is_empty():
			b.next=-1.
			b.hours(.02)
	t.test(not b.burning.is_empty(),"one left alone in dry wind may")
	s.fires.clear()
	b.clear()
	s.began=0.
	t.test(b.break_out() and b.burning.size()>=3 and b.nearest(s.here(),200.)[1]>50.,"one breaks out upwind")
	var p=b.middle(b.nearest(s.here(),300.)[0])-s.here()
	t.test(p.x<0.,"so it comes his way")
	Blaze.share=0.
	b.clear()

func bottle():
	sky(3.45,0.)
	place()
	s.bag=[Items.make("molotov",2)]
	s.hunt.take_up("molotov")
	t.test(s.fight.arms().has("molotov") and s.hunt.ready(),"a bottle in hand")
	s.hunt.hold()
	s.hunt.pull=1.
	s.hunt.loose()
	t.test(s.hunt.flying.size()==1 and Items.count(s.bag,"molotov")==1,"one flies")
	for i in 200:
		if s.hunt.flying.is_empty():break
		s.hunt.fly(s.hunt.flying[0],1./60.)
	t.test(b.burning.size()==1 and s.hunt.stuck.is_empty(),"and burns where it lands")
	b.clear()
	s.hunt.arm=""

func helicopter():
	sky(6.45)
	place()
	s.bag=[]
	e.clear()
	e.dice.seed=9
	s.canopy=0.
	# Open ground, so that he is seen.
	stand(L.road_spot(wood,3)[0])
	g.scene.clear()
	g.scene.update(s.here(),90.)
	g.scene.finish()
	s.canopy=0.
	e.fly_in()
	t.test(e.heli.p.distance_to(s.here())>180.,"it comes from afar")
	e.draw(.1)
	t.test(e.model!=null and e.hum>=0.,"its shape is made")
	var near=1e9
	var secs=0.
	var far=0.
	s.fires.start(s.here()+Vector2(3,0),5.).heat=1.
	while not e.heli.is_empty() and secs<300.:
		e.fly(1./30.)
		secs+=1./30.
		if e.heli.is_empty():break
		var d=e.heli.p.distance_to(s.here())
		near=minf(near,d)
		if secs>30. and secs<80.:far=maxf(far,d)
	t.test(near<24. and far<45. and secs>80. and secs<200. and e.heli.is_empty(),"it circles him for a while: %.0f to %.0f m, %.0f s"%[near,far,secs])
	t.test(e.crates.size()==1,"smoke brings him a crate")
	s.fires.clear()
	# Hidden he is not found.
	e.crates.clear()
	s.home={"kind":"car","kind_of":"car","key":"x","p":s.here()}
	e.fly_in()
	secs=0.
	while not e.heli.is_empty() and secs<300.:
		e.fly(1./30.)
		secs+=1./30.
	t.test(e.crates.is_empty() and secs<90.,"who hides is not seen, and it leaves sooner: %.0f s"%secs)
	s.home={}
	# The noise draws them.
	s.undead.many=1.
	var z=s.undead.rise(s.here()+Vector2(60,0),0,1)
	s.undead.hear(s.here(),e.HEARD)
	t.test(z.heat>0.,"the dead hear it")
	s.undead.list.clear()
	s.undead.many=0.

func crate():
	e.crates=[{"p":(s.here()+Vector2(1.4,0)).snappedf(.01),"open":false,"day":s.time,"fall":2.}]
	t.test(e.offers(s.here()).is_empty(),"not while it hangs in the air")
	for i in 30:e.step(.1)
	var o=e.offers(s.here())
	t.test(o.size()==1 and o[0].do=="unpack" and e.discs(s.here()).size()==1,"down, it can be opened")
	var n=s.piles.size()
	e.unpack_crate(o[0].arg)
	t.test(s.piles.size()==n+1 and s.piles[-1].things.size()>=6 and e.offers(s.here()).is_empty() and s.piles[-1].things.all(func(i):return Items.DEF.has(i.id)),"what was in it lies there")

func horde():
	sky(9.5)
	place()
	e.clear()
	s.undead.many=1.
	s.undead.list.clear()
	s.undead.survey(s.here())
	s.low=true
	e.dice.seed=2
	e.set_out(30)
	t.test(not e.march.is_empty() and s.undead.list.is_empty(),"a rumble first")
	e.march.wait=0.
	# Where he is not, they pass.
	e.march.at=s.here()+Vector2(0,0)
	s.over="x"
	var most=0
	for i in 60:
		e.walk(1.)
		most=maxi(most,s.undead.list.size())
	var marching=s.undead.list.filter(func(z):return z.has("march"))
	t.test(marching.size()>=20 and most<=s.undead.MOST+16,"%d of them walk"%marching.size())
	var way=e.march.way if not e.march.is_empty() else Vector2.ZERO
	var from=marching.map(func(z):return z.p)
	for i in 100:
		for z in marching:s.undead.go(z,.1,s.here())
	var on=0.
	for i in marching.size():on+=(marching[i].p-from[i]).dot(way)
	t.test(on/marching.size()>3.5,"all one way: %.1f m in 10 s"%(on/marching.size()))
	s.over=""
	s.undead.list.clear()
	for i in 10:
		if not e.march.is_empty():e.walk(1.)
	t.test(e.march.is_empty(),"and are gone")
	s.undead.many=0.
	s.low=false

func radio():
	Events.share=1.
	e.clear()
	sky(1.45)
	s.began=1.4
	e.hours(.1)
	t.test(e.due.heli>s.time+5. and e.due.march>e.due.heli-1. and e.news().size()<=1,"nothing in the first days")
	e.due.heli=s.time+.8
	e.due.march=s.time+1.
	t.test(e.news().size()>=2,"the radio warns: %s"%e.news()[0])
	e.due.heli=s.time-.01
	e.hours(.1)
	t.test(not e.heli.is_empty() and e.due.heli>s.time+8.,"it comes on its day")
	Events.share=0.
	s.began=0.

func kept():
	e.crates=[{"p":s.here().snappedf(.01),"open":false,"day":s.time}]
	b.clear()
	sky(s.time)
	place()
	b.ignite(wood)
	b.mark(b.cell_of(wood)+Vector2i(3,3),1.)
	var data=bytes_to_var(var_to_bytes(s.pack()))
	s.unpack(data)
	t.test(b.burning.size()==1 and b.black(b.cell_of(wood)+Vector2i(3,3))>.9 and e.crates.size()==1,"fire, black ground and crates are kept")
	h.chart.use(g.atlas())
	var m=h.chart.marks().map(func(q):return q[0])
	t.test("blaze" in m and "crate" in m,"both on the map")
	data.erase("blaze")
	data.erase("events")
	s.unpack(data)
	t.test(b.burning.is_empty() and b.scars.is_empty() and e.crates.is_empty(),"old lives have none")
	g.on_action("home")
	t.test(e.heli.is_empty() and b.burning.is_empty(),"nothing goes on in the menu")
