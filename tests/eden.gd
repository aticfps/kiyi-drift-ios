extends RefCounted
# PROJE EDEN (PART=eden): the door and how it opens, the way down and up, three storeys one can
# walk through, who lives there and what they say, what can be done for them, the man at the
# fire, the two broadcasts, and that all of it is kept.
const L=preload("res://world/land.gd")
const Plans=preload("res://world/plans.gd")
const Rooms=preload("res://world/eden_rooms.gd")
const Depths=preload("res://life/depths.gd")
const Tale=preload("res://life/tale.gd")
const Items=preload("res://life/items.gd")
const Folk=preload("res://life/folk.gd")
const Undead=preload("res://life/undead.gd")
const Airtime=preload("res://life/airtime.gd")
var t
var g
var s
var d
var base

func _init(to):t=to

func run(tree:SceneTree):
	words()
	plan()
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
	g.on_action("life_new")
	s.saga.settle()
	s.saga.eden=s.saga.Eden.find(s.here())
	travel(s.saga.eden.p)
	find_base()
	t.test(base!=null,"the base EDEN lies under is there and has its building")
	if base!=null:
		door()
		knocking()
		down()
		rooms()
		people()
		talking()
		help()
		sheets()
		dropping()
		await keeping(tree)
		up()
		dying()
	voss()
	voices()
	free_()
	g.queue_free()
	Undead.share=kept[0]
	Folk.share=kept[1]
	await tree.process_frame

func hour(h:float,day:=5.):
	g.climate.jump(day+h/24.)
	s.time=g.climate.time

func travel(p:Vector2):
	g.walker.hero.p=p
	s.at=p
	g.aim=L.xyz(p)
	g.scene.update(p,90.)
	g.scene.finish()

func find_base():
	base=null
	for k in g.scene.chunks:
		for q in g.scene.chunks[k].items:
			if q.get("build")!=null and d.here_is(q.build):base=q

func by_door():
	var b=base.build
	var p=b.p+d.door_at(b).rotated(b.yaw)
	s.house.resume(p,0)
	d.put(p,Vector2.DOWN)
	d.around()

func texts()->Array:return s.find_offers().map(func(o):return o.text)

func words():
	var bad=[]
	for id in Depths.CAST.keys()+["voss"]:
		if Tale.get_("eden.greet")[id].size()!=2 or not Tale.get_("eden.titles").has(id):bad.append(id)
		var all=Tale.get_("eden."+id)
		if all.size()<2:bad.append(id)
		for w in all:if w.size()!=2 or w[1].length()<30 or w[1].length()>190:bad.append([id,w[1].length()])
	t.test(bad.is_empty(),"everybody has a greeting, a trade and something to tell: %s"%[bad])
	t.test(Depths.TALK_ON.all(func(id):return Tale.get_("eden."+id).size()==4 and Tale.leaf("eden.%s.3"%id)[0]!=""),"the three who know tell it in four parts that can be kept")
	t.test(Tale.get_("eden.sheet").size()==Depths.SHEETS.size(),"a text for every sheet")
	var odd=RegEx.create_from_string("[çğıöşüÇĞİÖŞÜ]")
	t.test((Depths.CAST.values()+[Depths.VOSS]).all(func(c):return odd.search(c.name)==null),"no name has a Turkish letter")

func plan():
	var vault={"p":Vector2(40.,60.),"yaw":.6,"y":0.,"h0":3.,"fh":3.,"w":24.,"d":13.,"floors":2,"seed":9,"kind":"vault","use":"public","wall":Color.WHITE,"left":true,"right":true,"shops":[],"side":1.,"balcony":false}
	var b=Rooms.below(vault)
	t.test(vault.kind=="vault" and b.kind=="eden" and b.floors==3 and Plans.outs(b).is_empty(),"another building under the first, without a way out into the land")
	var kinds={}
	for f in 3:
		var p=Plans.plan(b,f)
		for r in p.rooms:kinds[r.k]=true
		t.test(str(p)==str(Plans.plan(b,f)),"storey %d is the same every time"%f)
	t.test(["garden","seeds","plant","tanks","workshop","mess","berths","class","reading","guard","medward","signal","command","chief","archive","decon"].all(func(k):return kinds.has(k)),"all that four hundred people need: %d kinds of room"%kinds.size())
	t.test(Plans.plan(b,0).things.filter(func(o):return o.k=="genset").size()==6,"six generators, as they say")
	# The ordinary buildings are what they were.
	t.test(not Plans.MIDDLE.has("archive") and not Plans.EXTRA.has("command"),"nothing of it gets into other houses")

func door():
	by_door()
	t.test(s.house.inside and s.house.floor_==0 and d.hatch!=null and d.hatch.visible and not d.lit.is_empty(),"a steel door with a lamp over it")
	t.test(d.wall_of(base.build).n.rotated(base.build.yaw).dot(Vector2(sin(d.Walker.YAW),cos(d.Walker.YAW)))>.6,"in a wall that is seen from the front")
	t.test(not g.walker.inside(g.walker.hero.p,.2),"there is room to stand before it")
	t.test("KAPIYA VUR" in texts() and not "İN" in texts(),"he can knock: %s"%[texts()])

func knocking():
	s.start("deep","knock")
	t.test(not d.state.open and d.state.knocks.size()==1,"nobody opens to someone who knows nothing")
	for k in 3:s.start("deep","knock")
	t.test(not d.state.open and d.state.tries==3,"however often on one day")
	for k in 2:
		s.time+=1.
		s.start("deep","knock")
	t.test(d.state.open,"on the third day it opens all the same: nobody is shut out for good")
	for way in ["mara","docs","voss2"]:
		d.clear()
		s.saga.clear()
		s.saga.eden={"p":base.build.p,"yaw":0.,"high":1.}
		d.around()
		match way:
			"mara":s.saga.whole("mara",s.time)
			"voss2":s.saga.whole("voss2",s.time)
			"docs":s.saga.docs=["memo","plan","manifest","supply"]
		if way=="voss2":
			t.test("ŞİFREYİ GİR" in texts(),"who heard the code can enter it")
			s.start("deep","code")
		else:s.start("deep","knock")
		t.test(d.state.open,"it opens to who has %s"%way)

func down():
	hour(11.)
	d.around()
	t.test("İN" in texts() and s.house.ahead.size()==3,"then the way down is open, and what is below gets made on the side")
	s.start("deep","down")
	t.test(d.below and s.house.s.kind=="eden" and s.house.floor_==2 and s.house.inside,"the lift goes down to the uppermost storey")
	t.test(g.camera.cull_mask==Depths.LAYER and g.walker.hero.body.find_children("*","VisualInstance3D",true,false).all(func(m):return m.layers&Depths.LAYER),"nothing of the land is drawn, and he is")
	t.test(s.around().air==18. and g.temperature()==18 and g.outside()==0. and s.saga.strength(s.saga.STATIONS[0],1.)==0.,"eighteen degrees, no weather, no radio from outside")
	t.test("YUKARI ÇIK" in offers_at(d.lift_at()+Vector2(0.,-1.2)),"and the same lift goes up")

func offers_at(own:Vector2)->Array:
	d.put(s.house.to_world(own),Vector2.DOWN)
	return texts()

func floor_to(f:int):
	s.house.storey(f)
	s.house.set_floor(f)
	d.put(s.house.to_world(Vector2(.6,6.)),Vector2.DOWN)
	d.people()

func rooms():
	var shut=[]
	var none=[]
	for f in 3:
		floor_to(f)
		var from=d.free_near(Vector2(.6,6.))
		for r in s.house.storeys[f].plan.rooms:
			var c=d.free_near(r.r.get_center())
			if c.x<0 or d.paths.get_id_path(from,c).is_empty():shut.append([f,r.k])
	t.test(shut.is_empty(),"every room can be walked to: %s"%[shut])
	for k in Depths.SHEETS.size():
		var o=Depths.SHEETS[k]
		if s.house.floor_!=o[0]:floor_to(o[0])
		var q=d.spot(o[1],o[2],0)
		if q.is_empty() or not "OKU" in offers_at(q.p):none.append(o)
	t.test(none.is_empty(),"every sheet can be reached and read: %s"%[none])
	# He goes down the stairs on his own feet.
	floor_to(2)
	var f=Plans.flight(s.house.s)
	d.put(s.house.to_world(Vector2(f.x+.5,f.b-.5)),Vector2.DOWN)
	for k in 200:
		s.house.step(.05,g.walker.hero.p)
		g.walker.hero.p+=Vector2(0.,.05).rotated(s.house.s.yaw)
		if s.house.to_own(g.walker.hero.p).y>f.a+.4:break
	t.test(s.house.floor_==1,"the stairs lead on below: storey %d"%s.house.floor_)
	floor_to(1)
	d.put(s.house.to_world(Vector2(f.x+.5,f.b-.5)),Vector2.DOWN)
	var over=[]
	for k in 200:
		s.house.step(.05,g.walker.hero.p)
		s.house.clear_stairs(.05)
		if k>8 and s.house.floor_==1:over.append(s.house.stairs_high)
		g.walker.hero.p+=Vector2(0.,.05).rotated(s.house.s.yaw)
		if s.house.to_own(g.walker.hero.p).y>f.a+.4:break
	t.test(s.house.floor_==0 and over.size()>5 and over.max()<=0.,"from the middle one too, and the stairs leading up do not cover him")
	for k in 20:s.house.clear_stairs(.05)
	t.test(s.house.stairs_high>=4.,"down there they are drawn again")

func people():
	var who={}
	var lost=[]
	for h in [11.,12.8,23.5]:
		hour(h)
		for f in 3:
			d.paths_of=-1
			floor_to(f)
			for z in s.folk.list:
				who[[z.cast,h]]=f
				if not d.walkable(s.house.to_own(z.p)):lost.append([z.cast,h])
				var room=d.place_of(z.cast,h)[1]
				if not s.house.storeys[f].plan.rooms.any(func(r):return r.k==room and r.r.has_point(s.house.to_own(z.p))):lost.append([z.cast,h,room])
	t.test(lost.is_empty(),"nobody stands in a wall, a cupboard or the room next door: %s"%[lost])
	t.test(Depths.CAST.keys().all(func(id):return who.has([id,11.])),"all eleven are at work by day")
	t.test(["edith","wren","harold"].all(func(id):return who.get([id,12.8],-1)==1) and not who.has(["agnes",23.5]) and who.has(["mara",23.5]),"some eat at noon, by night most sleep, and somebody keeps the radio")
	hour(11.)
	d.paths_of=-1
	floor_to(0)
	var z=d.who_is("agnes")
	z.way=d.way(s.house.to_own(z.p),s.house.to_own(s.here()))
	var far=z.p.distance_to(s.here())
	var bad=0
	for k in 1600:
		if z.way.is_empty():break
		s.folk.step(.05)
		if not d.walkable(s.house.to_own(z.p)):bad+=1
	t.test(far>1. and z.p.distance_to(s.here())<1.1 and bad<20,"they walk around what stands there: %.1f m, now %.1f, %d"%[far,z.p.distance_to(s.here()),bad])
	t.test(d.who_is("wren")==null,"who is on another storey is not here")

func talking():
	floor_to(2)
	var z=d.who_is("mara")
	var talk=g.hud.life_screen.talk
	d.put(z.p+Vector2(.9,0.),Vector2.LEFT)
	t.test("KONUŞ" in texts(),"one can talk to Mara")
	talk.begin(z)
	var first=talk.words
	t.test(first==Tale.get_("eden.greet").mara[0],"she has waited for that: "+first)
	var read=s.saga.read.size()
	for k in 4:talk.do_option(talk.options()[0])
	t.test(d.state.told.mara==4 and not talk.options()[0][3] and s.saga.read.size()==read+4,"she tells all of it, a part at a time, and it can be read again")
	t.test(s.papers.entries()[-1].text[0]==Tale.get_("eden.mara")[3][1],"among his papers")
	talk.begin(z)
	t.test(talk.words==Tale.get_("eden.greet").mara[1],"and knows him the next time")
	g.hud.life_screen.close()
	s.folk.partner=null

func help():
	floor_to(0)
	var z=d.who_is("tomas")
	var talk=g.hud.life_screen.talk
	s.bag=[]
	talk.begin(z)
	var give=talk.options()[1]
	t.test(give[0]=="give" and not give[3],"what the water works lack is said: "+give[2])
	s.bag=[Items.make("pump"),Items.make("filter",2)]
	give=talk.options()[1]
	t.test(give[3],"with the parts it can be mended")
	talk.do_option(give)
	t.test(d.state.fixed and s.has("ration") and s.has("medkit") and not s.has("pump") and not talk.options()[1][3],"they thank him with what they have")
	g.hud.life_screen.close()
	s.folk.partner=null

func sheets():
	var n=s.saga.read.size()
	s.start("deep","sheet2")
	t.test(g.hud.life_screen.open=="page" and s.saga.read.size()==n+1 and 2 in d.state.sheets,"a sheet is read and kept")
	g.hud.life_screen.close()
	s.start("deep","sheet2")
	t.test(s.saga.read.size()==n+1,"once")
	g.hud.life_screen.close()

func dropping():
	var n=s.piles.size()
	s.leave_at(s.here(),[Items.make("stick",2)])
	t.test(s.piles.size()==n+1 and s.piles[-1].p.distance_to(base.build.p)<14.,"what he puts down waits before the door")
	s.start("fire",null)
	s.start("plan","wall")
	t.test(s.fires.list.is_empty() and s.builds.placing=="","and he builds nothing there")
	t.test(not texts().any(func(o):return o=="ARA"),"nor goes through their cupboards")

func keeping(tree:SceneTree):
	floor_to(1)
	var at_=s.here()
	s.file="user://eden_test.save"
	s.save()
	s.leave()
	t.test(not d.below and g.camera.cull_mask!=Depths.LAYER,"leaving for the menu leaves EDEN too")
	g.start_life(false)
	await tree.process_frame
	t.test(d.below and s.house.s.get("kind","")=="eden" and s.house.floor_==1 and s.here().distance_to(at_)<.1,"a game saved down there goes on down there")
	g.paint()
	t.test(RenderingServer.get_default_clear_color().is_equal_approx(Depths.VOID),"and nothing but dark lies behind the rooms, also after the menu")
	t.test(d.state.fixed and d.state.told.get("mara",0)==4 and d.state.open,"with all that was said and done")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(s.file))
	s.file=""
	find_base()

func up():
	floor_to(2)
	d.put(s.house.to_world(d.lift_at()+Vector2(0.,-1.)),Vector2.DOWN)
	s.start("deep","up")
	t.test(not d.below and s.house.inside and s.house.s.kind=="vault" and s.house.floor_==0,"up again he stands in the base")
	t.test(s.here().distance_to(d.vault.p+d.door_at(d.vault).rotated(d.vault.yaw))<.1 and s.folk.list.is_empty(),"before the door, and they stayed below")
	t.test(g.camera.cull_mask&1==1 and g.temperature()==roundi(g.climate.air_at(g.felt_chill)),"with the land around him")

func dying():
	d.go_down()
	s.die("Deneme")
	t.test(not d.below and s.piles.size()>0,"who dies there lies above")
	s.over=""

func voss():
	d.clear()
	g.on_action("life_new")
	s.saga.settle()
	s.saga.eden=s.saga.Eden.find(s.here())
	hour(11.)
	var e=s.saga.eden.p
	travel(e+Vector2(30.,0.))
	d.voss()
	t.test(d.who_is("voss")==null and not d.state.has("camp"),"nobody is there before his voice was heard")
	s.saga.whole("voss",s.time)
	d.voss()
	t.test(d.state.has("camp"),"then somebody has a fire near the base")
	if not d.state.has("camp"):return
	travel(d.state.camp+Vector2(6.,0.))
	d.voss()
	var z=d.who_is("voss")
	t.test(z!=null and z.who.name=="Elias Voss" and not s.fires.list.is_empty() and d.state.camp.distance_to(e)>40.,"a man of that name sits by it, outside the wire")
	if z==null:return
	for k in 60:s.folk.step(.1)
	t.test(not z.gone and z.p.distance_to(d.state.camp)<8.,"and stays")
	var talk=g.hud.life_screen.talk
	talk.begin(z)
	for k in 4:talk.do_option(talk.options()[0])
	t.test(d.state.told.voss==4 and "filtre" in Tale.get_("eden.voss")[1][1],"he tells his part of it, what he took with him too")
	g.hud.life_screen.close()
	var camp=d.state.camp
	travel(e+Vector2(600.,0.))
	d.voss()
	t.test(d.fire==null and d.state.camp==camp,"the fire is only kept while somebody is near, the place for good")

func voices():
	for id in ["mara2","voss2"]:
		var said=Tale.get_("cast."+id)
		t.test(Airtime.has(id) and Airtime.LINES[id].size()==said.size(),"%s is spoken, line for line"%id)
	var of=func(id):return s.saga.STATIONS.filter(func(q):return id in q.ids)[0]
	t.test(of.call("mara2").after[0]=="mara" and of.call("voss2").after[0]=="voss" and of.call("voss2").docs>=2,"they come after the first ones, to who has read a little")
	t.test("dört yüz üç" in " ".join(Tale.get_("cast.voss2")),"and one of them says the code")

func free_():
	s.creative.on=true
	t.test(d.offers(s.here()).is_empty(),"in the free modes there is no door")
	s.creative.on=false
