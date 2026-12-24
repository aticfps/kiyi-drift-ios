extends "res://tests/eden.gd"
# The three endings (PART=ends): what each takes, that he is asked twice, the closing film,
# that life goes on, what people, prices, the wireless and EDEN make of it, and that it is kept.
const Fate=preload("res://life/fate.gd")
const Creed=preload("res://life/creed.gd")
const Safe=preload("res://world/safe.gd")
const Closing=preload("res://drive/closing.gd")
var f
var walk

func run(tree:SceneTree):
	words()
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
	f=s.fate
	s.file=""
	g.opening.end()
	begin()
	dawn()
	film()
	await kept_(tree)
	outside()
	begin()
	truth()
	begin()
	road()
	begin()
	communities()
	air()
	camps()
	old()
	f.clear()
	g.queue_free()
	Undead.share=kept[0]
	Folk.share=kept[1]
	await tree.process_frame

# A new life that stands before the steel door.
func begin():
	g.on_action("life_new")
	s.saga.settle()
	s.saga.eden=s.saga.Eden.find(s.here())
	hour(11.)
	travel(s.saga.eden.p)
	find_base()
	by_door()

func words():
	var bad=[]
	for e in Fate.ENDS:
		if Tale.get_("film."+e).size()!=3 or not Tale.get_("film.name").has(e) or Tale.leaf("end."+e)[1].length()<80:bad.append(e)
		if Tale.get_("after."+e).size()!=Creed.CREEDS.size():bad.append(["after",e])
		for w in Tale.get_("after."+e):if w[1].length()<50 or w[1].length()>190:bad.append([e,w[1].length()])
		for id in Tale.get_("eden.after")[e]:
			if not Depths.CAST.has(id) and id!="voss" or Tale.get_("eden.after")[e][id].length()>190:bad.append([e,id])
	t.test(bad.is_empty(),"every ending has its film, its page and its echo: %s"%[bad])
	for e in ["dawn","truth"]:t.test((Depths.CAST.keys()+["voss"]).all(func(id):return Tale.get_("eden.after")[e].has(id)),"everybody has something to say after "+e)
	for id in ["open","short","net","files","answer","farewell"]:
		t.test(Airtime.VOICES.has(id) and Airtime.LINES[id].size()==Tale.get_("cast."+id).size(),"%s is spoken, line for line"%id)

func pick(who:String)->Array:
	var z=d.who_is(who)
	var talk=g.hud.life_screen.talk
	talk.begin(z)
	g.hud.life_screen.open="talk"
	for o in talk.options():if o[0]=="fate":return o
	return []

func dawn():
	t.test(not "YOLA ÇIK" in texts(),"nobody turns his back on what he does not know")
	d.state.open=true
	s.start("deep","down")
	var talk=g.hud.life_screen.talk
	var o=pick("ashcroft")
	t.test(o.size()==4 and not o[3] and o[2]==Tale.say("fate.need.told"),"the doors are not opened before both have been heard: %s"%[o])
	t.test(f.choose("dawn")=="" and f.state.end=="","and cannot be")
	for id in ["mara","ashcroft"]:d.state.told[id]=4
	o=pick("ashcroft")
	t.test(o[3],"then they can")
	talk.do_option(o)
	t.test(f.state.end=="" and talk.words==Tale.say("fate.ask.dawn"),"she asks him once more, and says what it costs")
	s.time+=2./60.
	t.test(not f.sure("dawn"),"whoever thinks it over is asked again")
	talk.do_option(pick("ashcroft"))
	o=pick("ashcroft")
	t.test(o[1].begins_with(Tale.say("fate.sure")),"the second time it is an answer")
	talk.do_option(o)
	t.test(f.is_("dawn") and g.closing.running and g.closing.tale=="dawn" and g.hud.life_screen.open=="","the doors are open, and the film runs")
	t.test(s.saga.read[-1].about=="end.dawn","a page of it among his papers")
	t.test(["ashcroft","mara","voss"].all(func(id):return f.option(id).is_empty()),"what is done is done: no other end after it")

func film():
	var c=g.closing
	g.climate.time=s.time
	var was=s.time
	g._physics_process(.1)
	t.test(s.time==was,"the world waits meanwhile")
	for k in 3:
		c.clock=Closing.PANS[k][0]+4.
		c.view()
		t.test(c.sheet.visible and c.pictures[k].get_size()==Vector2(850,286),"view %d is there"%(k+1))
	c.clock=20.
	c.touch()
	t.test(c.running,"one touch does not end it")
	c.touch()
	t.test(not c.running and not c.visible and not g.get_viewport().disable_3d,"two do")
	g._physics_process(.02)
	t.test(s.time>was and s.over=="" and d.below,"and life goes on where it was")
	for e in Fate.ENDS:
		c.show_end(e,g.score)
		for k in 480:if c.running:c._process(.1)
		t.test(not c.running,"%s ends by itself"%e)
	t.test(d.greeting(d.who_is("mara"))==Tale.get_("eden.after").dawn.mara,"Mara says her name on the air")

func kept_(tree:SceneTree):
	s.file="user://ends_test.save"
	s.save()
	var at_=f.state.time
	s.leave()
	t.test(f.state.end=="" and Folk.crowd==1.,"another life knows nothing of it")
	g.start_life(false)
	await tree.process_frame
	t.test(f.is_("dawn") and f.state.time==at_ and Folk.crowd>1.,"the end is saved")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(s.file))
	s.file=""

# Wren sees the sky.
func outside():
	if d.below:d.go_up()
	s.saga.whole("voss",s.time)
	f.state.time=s.time-2.
	travel(s.saga.eden.p+Vector2(30.,0.))
	g.climate.forced=[0.,0.,0.,0.]
	hour(11.,8.)
	g.climate.refresh()
	d.voss()
	travel(d.state.camp+Vector2(6.,0.))
	d.voss()
	t.test(Fate.UP.all(func(id):return d.who_is(id)!=null) and d.place_of("wren",11.).is_empty(),"by day some of them sit in the sun: %s"%[s.folk.list.map(func(z):return z.who.name)])
	var z=d.who_is("wren")
	t.test(z!=null and s.folk.prey(z.p,.5)==null and s.folk.met_by(Vector3(z.p.x-1.,z.y+.8,z.p.y),Vector3(z.p.x+1.,z.y+.8,z.p.y)).is_empty(),"nothing can happen to a child")
	for k in 40:s.folk.step(.1)
	t.test(z.p.distance_to(d.state.camp)<8.,"they stay by the fire")
	hour(23.,8.)
	d.voss()
	t.test(d.who_is("wren")==null and d.who_is("voss")!=null and not d.place_of("mara",23.).is_empty(),"in the evening they go in")

func truth():
	d.state.open=true
	s.start("deep","down")
	d.state.told.mara=4
	var o=pick("mara")
	t.test(not o[3] and "6" in o[2],"the papers have to be read first: %s"%[o])
	s.saga.docs=["memo","plan","manifest","supply","convoy","ashcroft"]
	t.test(pick("mara")[3],"six of them are enough, she has the others")
	var talk=g.hud.life_screen.talk
	talk.do_option(pick("mara"))
	talk.do_option(pick("mara"))
	t.test(f.is_("truth") and g.closing.tale=="truth","all of it is read out")
	g.closing.end()
	t.test(d.title({"cast":"ashcroft"})==Tale.say("eden.after.title") and d.place_of("ashcroft",11.)==[1,"reading","books"],"she does not lead them any more")
	d.go_up()

func road():
	t.test(f.offers().is_empty(),"who never was inside has nothing to leave")
	d.state.been=true
	t.test("YOLA ÇIK" in texts(),"at the door he can turn his back on it")
	s.start("fate","road")
	t.test(f.state.left<0. and s.notes.any(func(q):return q[0]==Tale.say("fate.ask.door")),"asked first")
	s.start("fate","road")
	t.test(f.state.left>=0. and f.state.end=="" and not g.closing.running,"then he goes, and nothing happens yet")
	d.state.open=true
	s.start("deep","down")
	t.test(f.state.left<0.,"whoever comes back has not left")
	d.go_up()
	s.start("fate","road")
	s.start("fate","road")
	var e=s.saga.eden.p
	s.at=e+Vector2(2300.,0.)
	g.walker.hero.p=s.at
	f.step(1.)
	t.test(f.state.end=="","2.3 km are not enough")
	s.at=e+Vector2(2600.,0.)
	g.walker.hero.p=s.at
	f.step(1.)
	t.test(f.is_("road") and g.closing.running,"behind the mountains it is over")
	g.closing.end()
	travel(e)
	by_door()
	t.test("İN" in texts() and not "YOLA ÇIK" in texts(),"the door is still there for who comes back some day")

func end_(e:String,days:float):
	f.state={"end":e,"time":s.time-days,"left":-1.}
	f.crowd()

func communities():
	var n={"trust":0.,"gift":true}
	end_("truth",.1)
	f.arrive(n,"army")
	t.test(n.trust==0. and f.price("army")==1.,"word needs its time")
	var felt={}
	for e in ["dawn","truth"]:
		for c in Creed.CREEDS:
			n={"trust":0.,"gift":true}
			end_(e,1.)
			f.arrive(n,c)
			f.arrive(n,c)
			felt[[e,c]]=n.trust
	t.test(felt[["truth","wait"]]>0. and felt[["truth","army"]]<0. and felt[["dawn","ward"]]>0. and felt[["dawn","shut"]]<0.,"they do not take it alike, and change once: %s"%[felt])
	end_("dawn",1.)
	var early=f.price("field")
	end_("dawn",5.)
	var late=f.price("field")
	d.state.fixed=true
	t.test(early<1. and late>1.2 and f.price("field")<late and f.price("field")>1.,"goods flow at first, then there are too many mouths; mended water makes it lighter")
	end_("truth",1.)
	t.test(f.price("army")>1.3 and f.price("ward")==1.,"soldiers ask more of who has shamed them")
	# In a real one.
	walk=load("res://tests/haven.gd").new(t)
	var h=s.havens
	for q in [walk,walk.dead,walk.dead.wild]:
		q.g=g
		q.h=h if q==walk else g.hud
		q.s=s
	walk.u=s.undead
	walk.dead.u=s.undead
	var q={}
	for x in range(-8,9):for y in range(-8,9):for o in Safe.of(Vector2i(x,y)):
		if o.alive and Creed.of(o)=="wait" and (q.is_empty() or o.p.length()<q.p.length()):q=o
	f.clear()
	walk.go(q,0.,4.,12.+7.1/24.)
	var gate=range(q.people).filter(func(i):return h.duty(i).what=="walk").size()
	end_("truth",1.)
	h.met_at.clear()
	var none=range(q.people).filter(func(i):return h.duty(i).what=="walk").size()
	t.test(gate>none,"those who waited at the gate every morning wait no longer: %d, %d"%[gate,none])
	end_("dawn",1.)
	var had=h.trust()
	h.said=-9.
	h.welcome(s.here())
	t.test(h.trust()>had,"coming in he feels it")
	s.folk.known=[]
	t.test(h.past()[1]==Tale.say("fate.news") and h.past()[3],"they talk of nothing else")
	var said=h.tell({"key":"x","kind":"haven","who":{"wary":false},"role":"elder"})
	t.test(said==Tale.get_("after.dawn")[0][1] and s.saga.read[-1].about=="after.dawn.0","in their own way")
	t.test(h.past()[1]!=Tale.say("fate.news"),"once")

func sent(id:String,h:float)->bool:
	hour(h,g.climate.time-fposmod(g.climate.time,1.))
	for o in s.saga.STATIONS:if id in o.ids:return s.saga.on_air(o,1.)
	return false

func air():
	g.climate.forced=[0.,0.,0.,0.]
	hour(12.,20.)
	g.climate.refresh()
	f.clear()
	t.test(not ["open","short","net","files","answer","farewell"].any(func(id):return sent(id,21.)) and sent("first",22.),"none of it is on the air before")
	f.state={"end":"dawn","time":19.,"left":-1.}
	t.test(sent("open",12.) and sent("net",21.) and not sent("short",21.) and not sent("first",22.) and not sent("files",12.),"EDEN says its name, and others answer")
	f.state.time=14.
	t.test(sent("short",21.) and not sent("open",12.),"after some days the bread runs short")
	f.state={"end":"truth","time":19.,"left":-1.}
	t.test(sent("files",12.) and sent("answer",21.) and not sent("net",21.),"the papers are read day and night")
	f.state={"end":"road","time":19.,"left":-1.}
	t.test(sent("farewell",22.) and not sent("mara",22.),"a last word for who has gone")
	f.state.time=10.
	t.test(not sent("farewell",22.) and not sent("open",12.),"then nothing")
	f.clear()

func camps():
	var before={}
	Folk.crowd=1.
	for x in 24:for y in 24:
		var o=Folk.survey_cell(Vector2i(x,y))
		if not o.is_empty():before[Vector2i(x,y)]=o
	Folk.crowd=Fate.CROWD
	var more=0
	var same=true
	var bad=0
	var one={}
	for x in 24:for y in 24:
		var o=Folk.survey_cell(Vector2i(x,y))
		if o.is_empty():continue
		if before.has(Vector2i(x,y)):same=same and o.p==before[Vector2i(x,y)].p and o.kind==before[Vector2i(x,y)].kind
		else:
			more+=1
			one=o
			if o.kind=="robbers":bad+=1
	Folk.crowd=1.
	t.test(same and more>0 and more<before.size()*.4 and bad==0,"a few more people on the roads, and nobody has moved: %d and %d"%[before.size(),more])
	var free_=s.folk.awake(one)
	one.erase("room")
	var c=Vector2i((one.p*.5).floor())
	s.builds.pieces[Vector3i(c.x,c.y,0)]={"at":Vector3i(c.x,c.y,0)}
	t.test(free_ and not s.folk.awake(one),"but not on what he has built")
	s.builds.pieces.clear()

func old():
	f.unpack({})
	t.test(f.state.end=="","a life from before there were endings has none")
	f.unpack({"end":"else","time":3.})
	t.test(f.state.end=="","nor one nobody knows")
	s.creative.on=true
	t.test(f.option("voss").is_empty() and d.offers(s.here()).is_empty(),"in the free modes nothing has to end")
	s.creative.on=false
