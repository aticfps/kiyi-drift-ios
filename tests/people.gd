extends RefCounted
# What the communities are like (PART=people): their sorts, rules, needs, an hour of their
# own, what they tell a step at a time, and that it is kept.
const L=preload("res://world/land.gd")
const Safe=preload("res://world/safe.gd")
const Creed=preload("res://life/creed.gd")
const Tale=preload("res://life/tale.gd")
const Folk=preload("res://life/folk.gd")
const Haven=preload("res://life/haven.gd")
const Items=preload("res://life/items.gd")
const Undead=preload("res://life/undead.gd")
var t
var by
var walk
var g
var s
var h
var near={}

func _init(to):
	t=to
	walk=load("res://tests/haven.gd").new(to)
	by=walk.by

func run(tree:SceneTree):
	sorts()
	words()
	var kept=Undead.share
	Folk.share=1.
	Undead.share=0.
	tree.root.size=Vector2i(896,414)
	g=load("res://coast.tscn").instantiate()
	tree.root.add_child(g)
	g.set_physics_process(false)
	g.set_process(false)
	await tree.process_frame
	s=g.life
	h=s.havens
	s.file=""
	s.dice.seed=4
	g.opening.end()
	for q in [walk,walk.dead,walk.dead.wild]:
		q.g=g
		q.h=h if q==walk else g.hud
		q.s=s
	walk.u=s.undead
	walk.dead.u=s.undead
	g.on_action("life_new")
	s.saga.settle()
	s.saga.eden=s.saga.Eden.find(s.here())
	closed()
	soldiers()
	stalls()
	table()
	work()
	ward()
	hours()
	light()
	telling()
	alone()
	saved()
	Folk.share=0.
	Undead.share=kept
	g.queue_free()
	await tree.process_frame

func sorts():
	var many={}
	for x in range(-8,9):
		for y in range(-8,9):
			for q in Safe.of(Vector2i(x,y)):
				if not q.alive:continue
				var c=Creed.of(q)
				many[c]=many.get(c,0)+1
				if not near.has(c) or q.p.length()<near[c].p.length():near[c]=q
				if c=="ward" and q.rank<1:t.test(false,"a ward without a nurse")
	t.test(many.size()==Creed.CREEDS.size(),"eight sorts of people hold places: %s"%[many])
	var rules={}
	for c in Creed.CREEDS:rules[Creed.CREEDS[c].rule]=true
	t.test(rules.size()==7,"each with a rule of its own")
	var ids=Folk.NEEDS.map(func(n):return n[0])
	t.test(Creed.CREEDS.values().all(func(c):return c.needs.size()>2 and c.needs.all(func(n):return n in ids)),"and something they lack")

func words():
	var bad=[]
	for c in Creed.CREEDS:
		if Tale.get_("creed")[c].size()!=3 or Tale.get_("told."+c).size()!=5:bad.append(c)
		for k in 5:
			var leaf=Tale.leaf("told.%s.%d"%[c,k],{"mhz":"5,000","town":"Aa"})
			# Three lines on the page of a conversation.
			if leaf[1].length()>185 or leaf[1].length()<50 or "{" in leaf[1]:bad.append([c,k,leaf[1].length()])
	t.test(bad.is_empty(),"what they tell fits: %s"%[bad])

func go(q:Dictionary,x:float,z:float,time:float):walk.go(q,x,z,time)

func option(role:String,what:String)->Array:
	var z=walk.who(role)
	if z.is_empty():return []
	for o in walk.options(z):if o[0]==what:return o
	return []

func play(n:int,step:=.5):for i in n:by.play(g,step)

func closed():
	var q=near.shut
	s.bag=[]
	go(q,0.,q.half.y+30.,4.+10./24.)
	t.test(h.creed=="shut" and h.trust()<0. and h.barred(),"behind a closed door they do not trust him")
	walk.be(walk.at(q,0.,q.half.y+6.))
	play(8)
	t.test(h.open==0.,"by day too it stays shut")
	walk.be(walk.at(q,0.,q.half.y+1.4))
	play(2)
	s.start("knock")
	play(6)
	t.test(h.open==0.,"with empty hands one knocks in vain")
	s.bag=[Items.make("beans",6)]
	play(2)
	var o=h.offers(s.here())
	t.test(o.size()==1 and o[0].text==Tale.say("creed.leave"),"something can be left on the step: %s"%[o.map(func(v):return [v.text,v.name])])
	s.start("knock")
	play(6)
	t.test(h.open==1. and Items.count(s.bag,"beans")<6 and not h.barred() and h.trust()>0.,"then it opens, and will again")

func soldiers():
	var q=near.army
	go(q,0.,4.,4.+10./24.)
	var had=h.trust()
	s.fight.held=true
	for i in 30:h.rule(.1)
	t.test(h.trust()==had and h.breaking>0.,"a raised weapon is warned of")
	for i in 40:h.rule(.1)
	t.test(h.trust()<had-.1,"and then held against him: %.2f %.2f"%[had,h.trust()])
	var now=h.trust()
	for i in 100:h.rule(.1)
	t.test(h.trust()==now,"once")
	s.fight.held=false
	h.breaking=0.

func stalls():
	for c in ["army","ward","field"]:
		var q=near[c]
		go(q,0.,4.,4.3+10./24.)
		var goods=s.folk.memory(walk.who("trade")).goods
		t.test(Creed.CREEDS[c].own.all(func(o):return Items.count(goods,o[0])>=o[1]),"%s have what is theirs: %s"%[c,Creed.CREEDS[c].own])

func table():
	var q=near.wait
	go(q,0.,4.,4.+10./24.)
	s.bag=[]
	var o=option("cook","supper")
	t.test(o.size()==4 and o[3],"at their table nobody is asked who he is")
	h.serve("supper",walk.who("cook"))
	t.test(not option("cook","supper")[3],"once a day")

func work():
	var q=near.field
	go(q,0.,4.,4.+10./24.)
	s.bag=[Items.make("beans",9)]
	t.test(not option("cook","supper")[3] and option("cook","supper")[2]==Tale.say("talk.toil"),"who does not work does not eat, whatever he offers")
	h.toiled(walk.who("farm"))
	t.test(option("cook","supper")[3],"an hour in the field and there is a bowl")

func ward():
	var q=near.ward
	go(q,0.,4.,4.+10./24.)
	s.bag=[]
	s.body.wounds=[]
	s.body.hurt("arm_l","deep",.6)
	var o=option("trade","trade")
	t.test(not o[3] and o[2]==Tale.say("talk.wound"),"with an open wound one is sent to the nurse")
	t.test(option("care","treat")[3],"who asks for nothing")
	h.serve("treat",walk.who("care"))
	t.test(option("trade","trade")[3],"then they trade")

func hours():
	var seen={}
	var bad=[]
	for c in ["wait","army","field","shut","ward"]:
		var hour={"wait":7.12,"army":8.2,"field":12.6,"shut":20.,"ward":18.25}[c]
		var q=near[c]
		go(q,0.,4.,5.+(hour-.35)/24.)
		var before=range(q.people).map(func(i):return h.duty(i,5.+(hour+3.)/24.).p)
		var now=range(q.people).map(func(i):return h.duty(i,5.+hour/24.))
		var moved=0
		for i in q.people:if now[i].p!=before[i]:moved+=1
		seen[c]=[moved,q.people]
		if c=="wait" and now.filter(func(d):return d.what=="walk" and d.p.distance_to(h.plan.gate)<14.).size()<2:bad.append(c)
		if c=="shut" and now.filter(func(d):return d.what=="home").size()<2:bad.append(c)
		if c=="army" and now.filter(func(d):return d.what=="walk" and d.p.distance_to(h.hearth)<9.).size()<2:bad.append(c)
		# And they get there.
		if c in ["wait","army"]:
			walk.day(5.+hour/24.)
			for i in 90:
				by.play(g,.5)
				walk.rest()
				for z in s.folk.list:if z.up<=0. and s.undead.blocked(z,z.p):bad.append([c,z.role,"in a wall"])
			for z in s.folk.list:if z.duty.what=="walk" and z.p.distance_to(z.duty.p)>2.5:bad.append([c,z.role,z.p.distance_to(z.duty.p)])
	t.test(bad.is_empty(),"an hour of the day is theirs alone: %s %s"%[seen,bad.slice(0,4)])

func light():
	var q=near.ship
	go(q,0.,6.,5.+23./24.)
	t.test(h.creed=="ship","an island of those from a ship")
	var had=h.trust()
	s.flare=1.
	for i in 70:h.rule(.1)
	var shown=h.nearest_awake().is_empty()
	t.test(shown or h.trust()<had,"a light late at night is held against him")
	s.flare=0.

func telling():
	var q=near.ward
	go(q,0.,4.,6.+10./24.)
	var n=h.note()
	n.trust=.03
	s.bag=[]
	s.saga.read=[]
	s.saga.docs=["memo"]
	var z=walk.who("care")
	var o=option("care","past")
	t.test(o.size()==4 and o[3],"they can be asked where they come from: %s"%[o])
	g.hud.life_screen.talk.z=z
	g.hud.life_screen.talk.do_option(o)
	t.test(g.hud.life_screen.talk.words==Tale.get_("told.ward")[0][1],"and tell it: "+g.hud.life_screen.talk.words)
	g.hud.life_screen.talk.do_option(option("care","past"))
	t.test(not option("care","past")[3],"not all of it to a stranger")
	n.trust=.5
	for k in 2:g.hud.life_screen.talk.do_option(option("cook","past"))
	t.test(s.bag.any(func(i):return i.id=="letter" and i.about=="doc.plan"),"in the end they hand him a paper they kept: %s"%[s.bag.map(func(i):return i.get("about",i.id))])
	t.test(not option("cook","past")[3] and option("cook","past")[2]==Tale.say("talk.past.done"),"that was all")
	s.saga.whole("first",s.time)
	s.saga.whole("second",s.time)
	o=option("cook","past")
	t.test(o[3] and o[1]==Tale.say("talk.air"),"until he has heard two voices")
	g.hud.life_screen.talk.do_option(o)
	t.test(not option("cook","past")[3] and h.note().told==5,"and they say what they make of them")
	t.test(s.saga.read.size()==5 and s.papers.entries().any(func(e):return e.head=="Doğu Kanadı"),"it stands among his papers: %s"%[s.papers.entries().map(func(e):return e.head)])
	var talk=g.hud.life_screen.talk
	s.body.hurt("arm_l","deep",.6)
	s.bag.append(Items.make("beans",5))
	s.bag.append(Items.make("bandage",5))
	s.folk.want(z)
	var rows=walk.options(z)
	var b=talk.box()
	t.test(rows.size()<=8 and range(rows.size()).all(func(i):return b.encloses(talk.option_box(i)) and talk.option_box(i).size.y>=32.),"%d things to do fit on the page"%rows.size())
	s.body.wounds=[]

func alone():
	var q=near.lone
	go(q,0.,5.,6.+10./24.)
	t.test(h.creed=="lone","one alone on a height")
	h.note().trust=.4
	h.note().told=1
	var said=h.tell(s.folk.list[0])
	t.test("MHz" in said and not "{" in said,"he knows a place on the dial: "+said)

func saved():
	var n=h.note()
	var all=bytes_to_var(var_to_bytes(s.pack()))
	h.clear()
	s.folk.clear()
	s.unpack(all)
	t.test(s.folk.met["place "+near.lone.key].told==2 and s.folk.met["place "+near.shut.key].gift,"what was said and given is saved")
