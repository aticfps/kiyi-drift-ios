extends RefCounted
# Checks of V3's sixth step (PART=feats): the fifty achievements and what earns them, their
# file and the door for a shop such as Steam; silence; the last day of a house; his own hour
# on the air; and saves from before all of it.
const L=preload("res://world/land.gd")
const Items=preload("res://life/items.gd")
const Feats=preload("res://life/feats.gd")
const Kin=preload("res://world/kin.gd")
const Plans=preload("res://world/plans.gd")
const Building=preload("res://world/building.gd")
const Undead=preload("res://life/undead.gd")
const Folk=preload("res://life/folk.gd")
const Onair=preload("res://life/onair.gd")
const FILE:="user://check_feats.save"
const KEPT:="user://check_feats.cfg"
var t
var g
var s
var d
var f

func _init(to):t=to

func run(tree:SceneTree):
	tree.root.size=Vector2i(896,414)
	g=load("res://coast.tscn").instantiate()
	tree.root.add_child(g)
	await tree.process_frame
	g.set_physics_process(false)
	g.set_process(false)
	s=g.life
	d=s.deeds
	f=g.hud.feats
	t.test(f.file=="" and f.got.is_empty(),"checks leave the player's own achievements alone")
	for n in [FILE,FILE+".old",KEPT]:if FileAccess.file_exists(n):DirAccess.remove_absolute(n)
	s.file=FILE
	table()
	book()
	g.on_action("life")
	s.over=""
	days()
	roads()
	fights()
	rest()
	sold_out()
	hush()
	await gauge(tree)
	houses()
	await indoors(tree)
	older()
	air()
	await pages(tree)
	saved()
	s.file=""
	for n in [FILE,FILE+".old",KEPT]:if FileAccess.file_exists(n):DirAccess.remove_absolute(n)
	g.free()

func won(id:String,text:String):t.test(f.has(id),"%s: %s"%[id,text])
func not_yet(id:String,text:String):t.test(not f.has(id),"%s, not yet: %s"%[id,text])

# --- The list ---------------------------------------------------------------------------

func table():
	var ids={}
	var names={}
	for a in Feats.ALL:
		ids[a[0]]=true
		names[a[2]]=true
	t.test(Feats.ALL.size()==50 and ids.size()==50 and names.size()==50,"fifty, each with a name of its own")
	t.test(Feats.ALL.all(func(a):return Feats.GROUPS.any(func(q):return q[0]==a[1]) and a[4] in [1,2,3] and a[6]>0),"each in one of the seven groups")
	t.test(Feats.GROUPS.all(func(q):return Feats.of(q[0]).size()>=5),"no group is thin")
	t.test(Feats.ALL.filter(func(a):return a[5]).size()>=5 and Feats.ALL.filter(func(a):return a[4]==3).size()>=10,"hidden ones and rare ones")
	# Every one of them is asked for somewhere in the game.
	var text=""
	for dir in ["life","world","drive"]:
		for n in DirAccess.get_files_at("res://"+dir):
			if n.ends_with(".gd") and n!="feats.gd":text+=FileAccess.get_file_as_string("res://%s/%s"%[dir,n])
	text+=FileAccess.get_file_as_string("res://game.gd")
	var lost=ids.keys().filter(func(id):return not RegEx.create_from_string('(win|some|some_of)\\("%s"'%id).search(text) and not id in ["dawn","truth","road"])
	t.test(lost.is_empty(),"each can be earned %s"%[lost])
	t.test(["dawn","truth","road"].all(func(id):return id in s.fate.ENDS),"three for the three ends")
	var img=Feats.SHEET.get_image()
	t.test(img.get_width()==320 and img.get_height()>=192,"a sheet with all pictures")
	var blank=range(51).filter(func(k):return img.get_region(Rect2i(Feats.icon(k))).get_used_rect().get_area()<60)
	t.test(blank.is_empty(),"no picture is empty %s"%[blank])

# --- The file and the shop --------------------------------------------------------------

func book():
	var a=Feats.new()
	a.file=KEPT
	a.win("edge")
	a.win("edge")
	a.win("nothing_like_it")
	a.some("waters","sea")
	a.some("waters","sea")
	t.test(a.got.size()==1 and a.queue==["edge"] and a.steps("waters")==1,"earned once, told once, counted once")
	var b=Feats.new()
	b.file=KEPT
	b.recall()
	t.test(b.has("edge") and b.steps("waters")==1 and b.owed==["edge"] and b.queue.is_empty(),"kept on the phone, and not announced again")
	var sent=[]
	b.outside=func(id):
		sent.append(id)
		return id!="plane"
	b.win("plane")
	t.test(sent==["edge","plane"] and b.owed==["plane"],"a shop hears of all it has missed; what it did not take stays")
	for k in ["lake","river","swamp"]:b.some("waters",k)
	t.test(b.has("waters") and b.steps("waters")==0,"four waters make one")

# --- What earns them --------------------------------------------------------------------

func place(p:Vector2):
	g.walker.hero.p=p
	g.walker.velocity=Vector2.ZERO
	s.at=p
	s.home={}

func look(n:=1):
	for k in n:
		d.wait=0.
		d.slow=0.
		d.tick(.5)

func at(day:float):
	g.climate.jump(day)
	s.time=g.climate.time

func days():
	var home:Vector2=s.here()
	at(100.4)
	d.fresh()
	look()
	not_yet("night","just born")
	at(101.25)
	look()
	not_yet("night","six in the morning")
	at(101.31)
	look()
	won("night","past seven after the first midnight")
	at(105.9)
	look()
	t.test(f.steps("peace")<=5,"half the quiet days at most")
	d.struck({"kind":0,"p":home,"heat":0.},"hit","hand")
	look()
	t.test(f.steps("peace")==0,"one blow and the ten days begin again")
	at(116.)
	look()
	won("peace","ten days without touching one")
	at(100.4+24.2)
	look()
	t.test(f.steps("year")==3,"three seasons lived through")
	d.died()
	d.revived()
	look()
	t.test(f.steps("year")==0,"dying begins the year again")
	at(s.time+32.1)
	look()
	won("year","a whole year without dying")
	# The night without a light.
	at(200.+21.1/24.)
	s.flare=0.
	g.lights.torch=false
	s.fires.clear()
	look()
	for h in [23.,26.,28.]:
		at(200.+h/24.)
		look()
	not_yet("dark","before the morning")
	at(200.+29.2/24.)
	look()
	won("dark","a night out without light or sleep")
	# Villages, waters.
	var n=null
	for i in range(-6,7):
		for j in range(-6,7):
			var q=L.node(i,j)
			if n==null and not q.is_empty() and q.size>=1:n=q
	for k in 4:
		at(300.4+k*8.)
		place(n.p)
		look()
		if k==0:won("edge","into a village")
		if k==2:not_yet("seasons","three of the four")
	won("seasons","the same place in all four")
	# Winter, begun and ended alive; the stores on its first day.
	f.got.erase("winter")
	var w=floorf(400./32.)*32.+16.
	d.revived()
	d.state.born=w-3.
	at(w+.3)
	look()
	not_yet("store","an empty bag")
	s.bag=[Items.make("beans",60),Items.make("log",9)]
	var had=0.
	for i in s.bag:had+=Items.DEF[i.id].get("kcal",0.)*i.n
	if had<d.LARDER:s.bag[0].n=ceili(d.LARDER/Items.DEF.beans.kcal)
	look()
	won("store","food and wood for ten days")
	s.bag=[]
	at(w+7.9)
	look()
	not_yet("winter","its last evening")
	at(w+8.05)
	look()
	won("winter","and the first day of spring")
	# Water that kills, and warm again.
	d.state.icy=5.
	s.swimming=false
	s.body.core=36.9
	s.body.cold=0.
	for slot in s.body.worn:if s.body.worn[slot]!=null:s.body.worn[slot].wet=0.
	look()
	won("cold","dry and warm after the ice")
	place(home)

func roads():
	at(500.4)
	var c={"tag":"mine","km":0.,"lamps":[1.,1.],"on":true,"tyres":[null,null,null,null],"battery":null,"belt":-1.,"fuel":9.,"p":Vector2(500,500)}
	g.drift_length=0.
	d.drove(c,99.9)
	not_yet("miles","a hundred metres short")
	d.drove(c,.2)
	won("miles","a hundred kilometres in one car")
	d.drove(c,.01)
	not_yet("patch","all its own")
	c.tyres=[{"from":"a"},{"from":"a"},{"from":"mine"},{"from":"b"}]
	c.battery={"from":"c"}
	d.drove(c,.01)
	t.test(f.steps("patch")==3,"three strangers in it: %d"%f.steps("patch"))
	c.belt=.8
	c.belt_from="d"
	d.drove(c,.01)
	won("patch","parts of four")
	g.drift_length=61.
	d.drove(c,.01)
	won("slide","sixty metres sideways")
	g.drift_length=0.
	# Out of petrol: he has to go and fetch it.
	d.ran_dry(c)
	t.test(c.has("empty"),"the car remembers where it stood")
	c.empty.p=c.p
	s.cars.list.append(c)
	d.walked(c.p+Vector2(60,0))
	c.fuel=3.
	d.filled(c)
	not_yet("drop","from sixty metres away")
	c.empty={"p":c.p,"far":0.}
	d.walked(c.p+Vector2(200,0))
	d.filled(c)
	won("drop","petrol carried there on foot")
	s.cars.list.erase(c)
	# One lamp by night.
	at(500.95)
	g.climate.jump(500.95)
	c.lamps=[1.,0.]
	g.lights.state=1
	d.state.oneeye=9.9
	d.drove(c,.2)
	if s.cars.current()>0.:won("oneeye","ten kilometres with one lamp")
	else:f.win("oneeye")
	d.state.ice=4.95
	d.crashed(1.)
	t.test(d.state.ice==0.,"a crash on snow begins the five kilometres again")

func fights():
	var p:Vector2=s.here()
	d.struck({"kind":Undead.RUNNER,"p":p,"heat":1.,"shot":true},"dead","hand")
	not_yet("runner","it had been shot before")
	d.struck({"kind":Undead.RUNNER,"p":p,"heat":1.},"dead","gun")
	not_yet("runner","with a gun")
	d.struck({"kind":Undead.RUNNER,"p":p,"heat":1.},"dead","hand")
	won("runner","by hand")
	d.struck({"kind":0,"p":p,"heat":0.},"dead","hand",true)
	won("unheard","from behind")
	d.last_round({"p":p+Vector2(9,0),"heat":1.},p)
	not_yet("shell","from far away")
	d.last_round({"p":p+Vector2(2,0),"heat":1.},p)
	won("shell","the last round at arm's length")
	d.besieged(8)
	d.beaten(false)
	s.undead.list=[]
	look(20)
	not_yet("siege","ten quiet seconds")
	look(12)
	won("siege","they beat on the walls and nothing gave way")
	d.marching()
	d.state.march.near=9
	d.state.march.seen=true
	d.marched()
	not_yet("horde","they had seen him")
	d.marching()
	d.state.march.near=9
	d.marched()
	won("horde","it went by and never knew")
	d.state.wolves=7.9
	s.wild.herds={}
	look()
	won("wolves","they are gone and he is not")

func rest():
	d.healed({"kind":"bite","bad":true,"washed":1.})
	d.healed({"kind":"bite","washed":7.})
	d.healed({"kind":"cut","washed":1.})
	not_yet("bite","washed too late, gone bad, or no bite")
	d.healed({"kind":"bite","washed":2.})
	won("bite","washed in time")
	d.made("flour")
	t.test(f.steps("bread")>=1,"a step to his own bread")
	d.made("fix_radio")
	won("solder","mended at the bench")
	d.heard(2.,"live",.9)
	d.heard(2.,"tape",.9)
	d.heard(2.,"live",.9)
	not_yet("voice","only two seconds in a row")
	d.heard(1.5,"live",.9)
	won("voice","somebody alive")
	s.house.inside=false
	d.lightning(s.here()+Vector2(9,0))
	not_yet("bolt","not before he has stood it")
	look(8)
	won("bolt","still on his feet")
	s.undead.list=[]
	d.crate({"p":s.here(),"day":s.time-1.})
	not_yet("crate","a day too late")
	d.crate({"p":s.here(),"day":s.time-.01})
	won("crate","before them")

# Three cars of a train, one after the other; and nothing in creative mode.
func sold_out():
	var chunk=g.scene.chunks.values()[0]
	var had=chunk.places.duplicate()
	var p:Vector2=s.here()+Vector2(300,0)
	var cars=[["engine",p],["coach",p+Vector2(14,0)],["wagon",p+Vector2(28,0)]]
	chunk.places.append_array(cars)
	d.searched(cars[0])
	d.searched(cars[1])
	not_yet("train","one is left")
	d.searched(cars[2])
	won("train","from end to end")
	chunk.places.assign(had)
	d.searched(["plane",p,0.,"wreck"])
	not_yet("plane","a small wreck in a field")
	d.searched(["plane",p,0.,"plane"])
	won("plane","the one on the runway")
	s.creative.on=true
	d.win("haven")
	t.test(not f.has("haven"),"creative mode earns nothing")
	s.creative.on=false
	d.win("haven")
	won("haven","in a real life it counts")

# --- Silence ----------------------------------------------------------------------------

func hush():
	var u=s.hush
	at(600.5)
	g.weather.rain=0.
	g.weather.gust=0.
	s.events.heli={}
	u.clap=0.
	u.brook=0.
	t.test(u.covers().is_empty() and is_equal_approx(u.through(),1.),"a still day takes nothing away")
	at(600.97)
	t.test(u.through()>1. and u.word()=="still","a still night carries every step")
	at(600.5)
	u.thunder(300.)
	var under=u.through()
	t.test(under<.4 and u.word()=="thunder","thunder covers him: %.2f of it is left"%under)
	u.tick(6.)
	t.test(u.clap==0.,"for a few seconds")
	g.weather.rain=1.
	g.weather.gust=1.
	var wet=u.through()
	t.test(wet<.5 and wet>.2,"rain and wind together leave %.2f"%wet)
	s.house.inside=true
	t.test(u.through()>wet+.2,"less so behind walls")
	s.house.inside=false
	g.walker.going=4.
	var loud=s.wild.loudness()
	g.weather.rain=0.
	g.weather.gust=0.
	t.test(s.wild.loudness()>loud*1.5,"what runs through the rain is heard from half as far")
	g.walker.going=0.

# How far he is heard moves in every frame; nothing else is drawn anew for it.
func gauge(tree:SceneTree):
	var h=g.hud
	var drawn=[0,0]
	var whole=func():drawn[0]+=1
	var voice=func():drawn[1]+=1
	h.draw.connect(whole)
	h.ear.draw.connect(voice)
	var tied=0
	var asked=s.hush.asked
	for k in 48:
		s.hush.stir=2.5
		s.hush.alpha=1.
		# Physics may run more than once in a frame.
		for i in 3:h.refresh()
		if h.tied or h.plaque.id!="":tied+=1
		await tree.process_frame
	h.draw.disconnect(whole)
	h.ear.draw.disconnect(voice)
	t.test(s.hush.asked>asked and h.ear.visible and tied==0,"the gauge is there and holds nothing up (%d)"%tied)
	t.test(drawn[0]<=48/h.REST+2 and drawn[1]>drawn[0] and drawn[1]<=26,"48 frames: all of the HUD %d times, the voice %d times"%drawn)

# --- The last day of a house ------------------------------------------------------------

func sample(n:int)->Array:
	var out=[]
	var rng=RandomNumberGenerator.new()
	for k in n:
		rng.seed=900+k*37
		var h=Building.house(rng,Building.STYLE.keys()[k%Building.STYLE.size()],rng.randf(),rng.randf_range(8.,10.5),rng.randf_range(7.5,9.5))
		h.p=Vector2(k*50.,0.)
		h.yaw=0.
		h.y=0.
		if Kin.of(h)!="":out.append(h)
	return out

func tells(h:Dictionary)->bool:
	var there={}
	for k in h.floors:for q in Plans.plan(h,k).things:there[q.k]=true
	var who=Kin.FOLK[Kin.of(h)]
	return there.has(who.hide[1]) and who.clues.filter(func(c):return there.has(c[0])).size()>=2

func houses():
	t.test(Kin.ORDER.size()==10 and Kin.ORDER.all(func(k):return Kin.FOLK.has(k)),"ten kinds of people")
	var bad=[]
	for who in Kin.FOLK:
		var w=Kin.FOLK[who]
		for c in w.clues:if not Plans.SIZE.has(c[0]):bad.append(c[0])
		if not Plans.SIZE.has(w.hide[1]):bad.append(w.hide[1])
		for i in w.hide[2]:if not Items.DEF.has(i[0]):bad.append(i[0])
		for room in w.rooms:for q in w.rooms[room]:if not Plans.SIZE.has(q):bad.append(q)
		if w.ends.size()!=3 or w.clues.size()!=3:bad.append(who)
	t.test(bad.is_empty(),"everything they left exists %s"%[bad])
	var all=sample(110)
	var found={}
	var told=0
	var same=true
	var crossed=0
	var blocked=0
	for h in all:
		var who=Kin.of(h)
		found[who]=true
		if tells(h):told+=1
		var p=Plans.plan(h,0)
		if str(p.things)!=str(Plans.plan(h,0).things):same=false
		var was=Plans.plan(h,0,false)
		if was.since!=p.since or str(was.things.slice(0,was.since))!=str(p.things.slice(0,p.since)):blocked+=1
		for a in range(p.since,p.things.size()):
			for b in a:
				if not p.things[a].k in Plans.SOFT and not p.things[b].k in Plans.SOFT and p.things[a].r.grow(-.02).intersects(p.things[b].r.grow(-.02)):crossed+=1
	t.test(found.size()==10,"all of them live somewhere: %d"%found.size())
	print("Houses that tell ",told," of ",all.size())
	t.test(told>=all.size()*.6,"in most houses the story can be found: %d of %d"%[told,all.size()])
	t.test(same and crossed==0,"always the same, and nothing stands in something else (%d)"%crossed)
	t.test(blocked==0,"what stood there before the people came keeps its number")
	var h=all[0].duplicate()
	h.lived=true
	t.test(Kin.of(h)=="","where people live today there is no last day")
	var n=Kin.names(all[1])
	t.test(n.a!=n.b and Kin.names(all[1])==n and not "{" in Kin.ended(all[1]),"names that stay")

func stand_at(k:int):
	var o=s.house.things()[k]
	var aim=[Vector2(0,1),Vector2(1,0),Vector2(0,-1),Vector2(-1,0)][o.t]
	place(s.house.to_world(o.r.get_center()+aim*(o.r.size.y*.5 if o.t%2==0 else o.r.size.x*.5)+aim*.3))
	g.walker.hero.aim=(-aim).rotated(s.house.s.yaw)

# Into a real house: the clues, the page, the hiding place.
func indoors(tree):
	var it=null
	for c in [Vector2i(8,-8),Vector2i(3,2),Vector2i(-4,5)]:
		var n=L.node(c.x,c.y)
		if it!=null or n.is_empty():continue
		place(n.p)
		g.view_on_foot(0.,true)
		g.scene.update(n.p,90.)
		g.scene.finish()
		for k in g.scene.chunks:
			for e in g.scene.chunks[k].items:
				if it==null and e.get("build")!=null and Kin.of(e.build)!="" and e.build.floors<3 and tells(e.build):it=e
	t.test(it!=null,"a village with a house that tells")
	if it==null:return
	s.house.take(it)
	s.house.collect(0,true)
	s.house.inside=true
	s.house.floor_=0
	for k in it.build.floors:s.house.storey(k)
	var l=s.lastday
	var who=Kin.FOLK[Kin.of(it.build)]
	var told=l.told()
	t.test(told.size()>=2,"it tells %d things"%told.size())
	s.bag=[]
	var seen=0
	for k in told:
		for fl in it.build.floors:
			s.house.floor_=fl
			var where=range(s.house.things().size()).filter(func(q):return s.house.things()[q].k==who.clues[k][0])
			if where.is_empty() or k in l.here().seen:continue
			stand_at(where[0])
			var out=[]
			l.offers(out)
			var o=out.filter(func(q):return q.do=="clue" and q.arg==k)
			if o.is_empty():continue
			seen+=1
			s.start("clue",k,"")
			g.hud.queue_redraw()
	t.test(seen==told.size(),"each can be looked at where it stands: %d of %d"%[seen,told.size()])
	t.test(l.here().get("done",false) and l.names().size()==1 and g.hud.life_screen.open=="lastday","then he knows them by name")
	await tree.process_frame
	g.hud.life_screen.close()
	for fl in it.build.floors:
		s.house.floor_=fl
		var where=range(s.house.things().size()).filter(func(q):return s.house.things()[q].k==who.hide[1])
		if where.is_empty() or l.here().opened:continue
		stand_at(where[0])
		var out=[]
		l.offers(out)
		t.test(out.any(func(q):return q.do=="hidden"),"what they hid is offered where it is")
		s.start("hidden",null,"")
	var got=0
	for i in s.bag:got+=i.n
	for q in s.piles:for i in q.things:got+=i.n
	t.test(l.here().opened and got>=who.hide[2].size(),"it is his now")
	var n=s.bag.size()
	l.open()
	t.test(s.bag.size()==n,"once")
	g.hud.life_screen.close()
	s.house.inside=false
	s.house.drop()

# A save in which houses had other furniture: what was searched stays searched.
func older():
	var all=sample(70)
	var moved=0
	var right=true
	var known=s.lastday.known
	var tried=0
	for h in all:
		h.p=Vector2(4000.+tried*40.,4000.)
		var key=s.house.key_of(h)
		var was=Plans.plan(h,0,false)
		var now=Plans.plan(h,0)
		s.searched={}
		s.piles=[]
		for w in was.things.size():
			s.searched[Vector4i(key.x,key.y,0,w)]={"things":[Items.make("nail",w+1)],"day":1.}
		s.lastday.unpack({},s.searched)
		s.lastday.renumber(h,key)
		tried+=1
		var sum=0
		for k in s.searched:
			var w=s.searched[k].things[0].n-1
			sum+=1
			if was.things[w].k!=now.things[k.w].k or was.things[w].room!=now.things[k.w].room:right=false
			if w!=k.w:moved+=1
		if sum+s.piles.size()!=was.things.size():right=false
		var before=str(s.searched)
		s.lastday.renumber(h,key)
		if str(s.searched)!=before:right=false
	t.test(right,"every cupboard of an old save is the same cupboard, and nothing in it is lost")
	t.test(moved>10,"although many have another number: %d"%moved)
	s.searched={}
	s.piles=[]
	s.lastday.clear()
	s.lastday.known=known

# --- On the air -------------------------------------------------------------------------

func evening(day:float):
	at(floorf(day)+19./24.)

func air():
	var o=s.onair
	var story=s.story
	o.clear()
	s.over=""
	var hill=s.here()
	if not story.state.has("relay"):story.state.relay=hill
	hill=story.state.relay
	place(hill+Vector2(1.5,1.5))
	story.state.fixed=true
	story.state.step=story.MAST
	t.test(story.offers(s.here()).any(func(q):return q.do=="onair") and story.offers(s.here())[0].do=="call","the relay offers it, after the call to the island")
	at(700.5)
	t.test(o.bar("here")!="","not at noon")
	o.speak("here")
	t.test(o.state.nights==0 and o.state.fuel==5.,"nothing is said then")
	evening(700.)
	t.test(o.bar("here")=="" and o.bar("warn")!="" and o.bar("trade")!="" and o.bar("names")=="","in the evening; a warning needs a herd, a trade needs goods")
	o.speak("here")
	t.test(o.state.nights==1 and o.state.fuel==4. and o.live() and o.state.heard>=1 and o.state.due.size()==1,"one litre, one message, somebody listens")
	o.speak("road")
	t.test(o.state.nights==1,"one for a night")
	# A guest finds him only while he is about.
	o.state.due=[{"kind":"guest","who":"trader","at":s.time}]
	Folk.share=1.
	at(701.5)
	g.weather.rain=0.
	g.climate.severe=0.
	s.undead.list=[]
	s.folk.clear_near()
	s.house.inside=false
	o.look=0.
	o.step(.1)
	t.test(s.folk.may_come() or s.folk.list.size()==1,"a fine day outside %s"%[[g.climate.sun,s.driving(),s.house.inside,s.home,s.swimming,s.undead.chasing,s.folk.list.size(),g.climate.severe,s.body.asleep]])
	if true:
		t.test(o.state.due.is_empty() and s.folk.list.size()==1 and s.folk.list[0].has("hello"),"the guest is on the way and knows whose voice it was")
	s.folk.clear_near()
	o.state.due=[{"kind":"guest","who":"trader","at":s.time-1.}]
	place(hill+Vector2(5000,0))
	o.look=0.
	o.step(.1)
	t.test(o.state.due.is_empty() and s.folk.list.is_empty() and o.state.log[0][1]==load("res://life/tale.gd").get_("air.missed")[0],"far away, only tracks at the door are left")
	Folk.share=0.
	place(hill+Vector2(1.5,1.5))
	# Goods at the door.
	evening(703.)
	s.bag=[Items.make("beans",60)]
	s.piles=[]
	o.deal=o.bargain()
	t.test(not o.deal.is_empty() and o.deal.want=="antibiotic" and o.deal.n<=40,"beans for medicine: %s"%[o.deal])
	var n=o.deal.n
	o.speak("trade")
	t.test(Items.count(s.bag,"beans")==60-n and s.piles.size()==1,"he puts them down before the door")
	var due=o.state.due[-1]
	due.fair=true
	at(706.)
	o.look=0.
	o.step(.1)
	t.test(o.state.due.has(due),"nobody comes while he stands there")
	place(hill+Vector2(200,0))
	o.look=0.
	o.step(.1)
	t.test(not o.state.due.has(due) and s.piles.size()==1 and Items.count(s.piles[0].things,"antibiotic")==1 and Items.count(s.piles[0].things,"beans")==0,"then the medicine lies there instead")
	place(hill+Vector2(1.5,1.5))
	# A warning, and the names he found.
	evening(708.)
	o.saw(Vector2(1,0))
	var trust=o.state.trust
	t.test(o.bar("warn")=="" and "doğuya" in o.quote("warn"),"he tells which way they went")
	o.speak("warn")
	t.test(o.state.trust>trust and o.fame()>0. and o.lack("warn")!="","and is believed; the same herd is told of once")
	evening(709.)
	var left=s.lastday.names().size()
	t.test(left==1,"the family of the house")
	o.speak("names")
	t.test(s.lastday.names().is_empty(),"is called out once")
	# Music brings the dead.
	evening(710.)
	s.undead.coming=[]
	s.mind.sad=.5
	var full=o.state.fuel
	o.speak("song")
	t.test(s.undead.coming.size()==1 and s.undead.coming[0].n>=5 and s.mind.sad<.5,"music lightens the heart, and they come for it")
	s.undead.coming=[]
	o.state.fuel=.5
	evening(711.)
	t.test(o.bar("here")!="","no petrol, no voice")
	s.bag=[Items.make("canister",1,{"petrol":6.})]
	t.test(story.offers(s.here()).any(func(q):return q.do=="airfuel"),"a can can be poured in")
	o.fill()
	t.test(is_equal_approx(o.state.fuel,6.5) and s.bag[0].petrol<.01,"all of it")
	# Silence for a week: they turn the dial on.
	o.state.heard=9
	o.state.due=[]
	at(719.5)
	for k in 6:
		o.look=0.
		o.step(.1)
		at(s.time+1.)
	t.test(o.state.heard<9 and o.state.heard>=1,"who is not heard is forgotten: %d"%o.state.heard)
	t.test(o.reach()>=3 and o.reach()<=22,"the mast carries %d km"%o.reach())
	s.bag=[]

func pages(tree):
	evening(730.)
	s.onair.open()
	g.hud.queue_redraw()
	await tree.process_frame
	var sc=g.hud.life_screen
	t.test(sc.open=="onair","the page")
	t.test(g.hud.get_viewport_rect().size.x>0. and s.onair.go_box(g.hud).size.y>=32. and s.onair.card(g.hud,0).size.y>=32.,"fields large enough for a thumb")
	var was=s.onair.state.nights
	s.onair.chosen=0
	s.onair.touch(s.onair.go_box(g.hud).get_center())
	t.test(s.onair.state.nights==was+1,"one touch and he is on the air")
	g.hud.queue_redraw()
	await tree.process_frame
	sc.close()

func saved():
	var on=str(s.onair.pack())
	var kn=str(s.lastday.pack())
	var born=d.state.born
	s.save()
	s.leave()
	g.on_action("life")
	t.test(str(s.onair.pack())==on,"what was said is kept with the life")
	t.test(str(s.lastday.pack())==kn,"and whom he knows")
	t.test(is_equal_approx(s.deeds.state.born,born),"and since when he lives")
