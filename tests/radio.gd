extends RefCounted
# The wireless and what is on the air (PART=radio): the dial, signal by weather, place and
# set, lines made out and kept, the chain that leads north, where EDEN lies, and saves.
const L=preload("res://world/land.gd")
const Tale=preload("res://life/tale.gd")
const Saga=preload("res://life/saga.gd")
const Eden=preload("res://world/eden.gd")
const Landmark=preload("res://world/landmark.gd")
const Airtime=preload("res://life/airtime.gd")
const Items=preload("res://life/items.gd")
var t
var g
var h
var s
var d
var q

func _init(to):t=to

func run(tree:SceneTree):
	table()
	place()
	tree.root.size=Vector2i(896,414)
	g=load("res://coast.tscn").instantiate()
	tree.root.add_child(g)
	g.set_physics_process(false)
	g.set_process(false)
	await tree.process_frame
	h=g.hud
	s=g.life
	s.file=""
	g.opening.end()
	g.on_action("life_new")
	d=h.life_screen.dial
	q=s.saga
	q.settle()
	signal_()
	dial()
	lines()
	chain()
	living()
	houses()
	given_up()
	saves()
	g.queue_free()
	await tree.process_frame

func station(id:String)->Dictionary:
	for o in Saga.STATIONS:if id in o.ids:return o
	return {}

func at(hour:float,day:=5.):
	g.climate.jump(day+hour/24.)
	g.climate.forced=[0.,.2,0.,0.]
	g.climate.refresh()
	s.time=g.climate.time

# So many seconds with the set on.
func listen(seconds:float):
	for k in roundi(seconds*10.):
		s.time+=.1/Saga.DAY
		if d.on():d.step(.1)

func table():
	var good=true
	var bad=[]
	var seen={}
	for o in Saga.STATIONS:
		if o.mhz<=Saga.LOW or o.mhz>=Saga.HIGH:bad.append(o.mhz)
		if not o.kind in ["old","auto","help","army","north","live","dead"]:bad.append(o.kind)
		if o.kind!="dead" and Tale.say("dial."+o.kind)=="":bad.append(o.kind)
		for id in o.ids:
			if seen.has(id) or not Airtime.has(id):bad.append(id)
			seen[id]=true
			if id in ["weather","reed"]:continue
			var m=Saga.marks(id)
			if m.size()!=Tale.get_("cast."+id).size():bad.append("%s %d"%[id,m.size()])
			for k in m.size()-1:if m[k+1]<=m[k]:bad.append(id)
			if absf(Airtime.tape(id).get_length()-m[-1])>1.3:bad.append("%s %.1f"%[id,Airtime.tape(id).get_length()])
	for a in Saga.STATIONS:
		for b in Saga.STATIONS:if a!=b and a.mhz!=b.mhz and absf(a.mhz-b.mhz)<.06:good=false
	t.test(bad.is_empty() and good,"%d broadcasts have their words, voices and a place on the dial of their own: %s"%[seen.size(),bad])
	var kinds={}
	for o in Saga.STATIONS:kinds[o.kind]=true
	t.test(kinds.size()==7,"old recordings, announcements, calls for help, the army, the living, the north and silence")

func place():
	var from=L.camps[0]
	var e=Eden.find(from)
	t.test(e.has("p") and Landmark.at(e.p).get("kind","")=="vault" and e.p.y<from.y-Eden.NEAR,"EDEN lies to the north, under ground that is there already: %s"%[e])
	t.test(Eden.find(from)==e,"always the same for the same beginning")
	var n=Eden.town(e.p)
	var back=L.node(0,0)
	for i in range(-8,9):
		for j in range(-8,9):
			var c=Vector2i((e.p/L.CELL).floor())+Vector2i(i,j)
			var o=L.node(c.x,c.y)
			if not o.is_empty() and o.name==n[0] and o.p.distance_to(e.p)<9000.:back=o
	var there=back.p+Vector2(n[2],-n[1])*1000.
	t.test(there.distance_to(e.p)<900.,"the numbers lead there: %s, %d m off"%[n,there.distance_to(e.p)])

func signal_():
	at(12.)
	var o=station("routes")
	var calm=q.strength(o,0.)
	t.test(q.strength(o,.3)>calm+.1,"a set of the army hears more")
	g.climate.forced=[.9,1.,.8,0.]
	g.climate.refresh()
	t.test(q.strength(o,0.)<calm-.2 and not q.on_air(station("school"),0.),"a storm drowns it: %.2f %.2f"%[calm,q.strength(o,0.)])
	at(12.)
	q.around={}
	t.test(not q.on_air(station("tower"),.3),"the airport's tower is only heard near an airport")
	q.around={"airport":500.}
	var near=q.strength(station("tower"),0.)
	q.around={"airport":1500.}
	t.test(q.on_air(station("tower"),0.) and near>q.strength(station("tower"),0.)+.2,"and better the nearer it is")
	q.around={}
	t.test(not q.on_air(station("post"),0.) and q.on_air(station("post"),.3),"the army speaks to its own sets")
	t.test(not q.on_air(station("last"),0.) and not q.on_air(station("reed"),0.),"some come only in the evening")
	at(20.5)
	t.test(q.on_air(station("last"),0.) and q.on_air(station("reed"),0.),"when they do")
	at(1.)
	t.test(q.on_air(station("first"),0.) and q.on_air(station("second"),0.),"the first broadcast can still be found after midnight, for who began in the woods")
	var relay={"fixed":true,"relay":s.here()}
	var before=q.strength(o,0.)
	var was=s.story.state
	s.story.state=was.duplicate()
	s.story.state.merge(relay,true)
	t.test(q.strength(o,0.)>before+.1,"a mast that works again hands on more")
	s.story.state=was

func dial():
	at(12.)
	var r=Items.make("radio",1,{"charge":.5})
	s.bag=[r]
	s.story.listen(r)
	t.test(h.life_screen.open=="radio" and d.on() and q.mhz==5.45,"turned on, at the weather")
	var b=d.box()
	var boxes=[d.scale(),d.seek_box(-1),d.seek_box(1),d.keep_box(),d.close_box()]
	t.test(boxes.all(func(o):return b.encloses(o) and o.size.y>=32.) and not d.seek_box(1).intersects(d.keep_box()) and not d.scale().intersects(d.close_box()) and b.end.y<=414. and b.position.x>380.,"fields lie apart and within reach, the stick is free")
	listen(1.)
	t.test("Bugün" in d.rows()[1][0] and "6,210" in " ".join(d.pages),"the forecast, and a number scratched into the case")
	t.test(r.charge<.5 and r.charge>.49,"it uses its battery")
	# Turned with the finger: to the left the scale comes from the right.
	var from=d.scale().get_center()
	t.touch(h,4,from,true)
	t.drag(h,4,from+Vector2(-60,0))
	t.touch(h,4,from+Vector2(-60,0),false)
	t.test(absf(q.mhz-5.45-60.*d.FINE)<.03 and d.on(),"a finger turns it: %.3f"%q.mhz)
	d.tune(5.985)
	d.tune(4.985)
	d.settle()
	t.test(q.mhz==5.,"close to a station it falls into place")
	t.touch(h,4,d.seek_box(1).get_center(),true)
	t.touch(h,4,d.seek_box(1).get_center(),false)
	t.test(d.sweep==1. or d.sweep==1,"it seeks by itself")
	listen(6.)
	t.test(q.mhz==5.45 and d.sweep==0.,"and stops at the next one that can be heard: %.3f"%q.mhz)
	var all=[]
	for k in 24:
		d.scan(1)
		q.mhz=d.goal
		d.sweep=0.
		all.append(d.goal)
	t.test(all.min()<4.2 and all.max()>7. and all.slice(12).has(5.45),"round and round")
	d.tune(4.35)
	listen(.5)
	t.test(d.rows()[0][0]==Tale.say("dial.nothing"),"noise between them")
	d.tune(4.1)
	listen(.5)
	t.test(d.rows()[0][0]==Tale.say("dial.dead"),"and carriers on which nobody speaks")
	t.touch(h,4,d.close_box().get_center(),true)
	t.touch(h,4,d.close_box().get_center(),false)
	t.test(h.life_screen.open=="","off")
	r.charge=.001
	s.story.listen(r)
	t.test(h.life_screen.open=="","nor on with an empty battery")
	r.charge=.5
	s.story.listen(r)
	s.bag.clear()
	listen(.2)
	t.test(h.life_screen.open=="","gone with the set")
	s.bag=[r]

func lines():
	at(12.)
	q.clear()
	var r=s.bag[0]
	s.story.listen(r)
	d.tune(5.)
	var m=Saga.marks("official")
	listen(m[-1]+Saga.STATIONS[2].gap+m[-1]+12.)
	t.test(q.heard("official") and q.kept.is_empty(),"heard from the first word to the last: %s"%[q.got])
	t.test(d.keepable()=="official","it can be kept")
	t.touch(h,4,d.keep_box().get_center(),true)
	t.touch(h,4,d.keep_box().get_center(),false)
	var e=q.entries()
	t.test(e.size()==1 and e[0].text.size()==5 and e[0].text[-1]=="Yardım yolda." and "5,000" in e[0].sub and d.keepable()=="","kept, word for word")
	# Joined in the middle, only the rest is made out.
	q.clear()
	var o=station("cellar")
	for k in 4000:
		s.time+=.1/Saga.DAY
		var w=q.now(o)
		if w.id=="cellar" and w.line==2 and w.t>Saga.marks("cellar")[2]+1.5:break
	s.saga.mhz=o.mhz
	d.start({"kind":"field_radio","item":r})
	listen(Saga.marks("cellar")[-1]-Saga.marks("cellar")[2])
	q.note("cellar")
	var text=q.entries()[0].text
	t.test(text[0]=="…" and text[2]=="…" and text[4]=="Hale Sokağı, on dört." and not q.heard("cellar"),"who comes in late has gaps in his notes: %s"%[text])
	listen(Saga.marks("cellar")[-1]+o.gap+8.)
	t.test(q.heard("cellar") and not "…" in q.entries()[0].text,"and fills them the next time")
	# Too weak: only shreds.
	q.clear()
	g.climate.forced=[.9,1.,1.,0.]
	g.climate.refresh()
	d.start({"kind":"radio","item":r})
	d.tune(7.12)
	listen(40.)
	t.test(q.got.is_empty() and d.torn("Araçlarınızı yolun sağında bırakınız.",.2)!="Araçlarınızı yolun sağında bırakınız.","in a storm nothing of a weak one stays")
	h.life_screen.close()
	listen(.2)

func chain():
	at(23.)
	q.clear()
	q.eden=Eden.find(s.here())
	t.test(not q.on_air(station("mara"),.3) and not q.on_air(station("voss"),.3) and not q.on_air(station("numbers"),.3),"nothing of what comes later is there yet")
	var r=Items.make("field_radio",1,{"charge":1.})
	s.bag=[r]
	s.story.listen(r)
	d.tune(4.625)
	listen(90.)
	t.test(q.heard("first") and q.heard("second") and q.kept.size()==2 and q.fresh==2,"what belongs to the story keeps itself")
	var order=[]
	for day in range(6,12):
		for hour in [23.,24.5]:
			at(hour,day)
			for id in ["mara","voss","numbers"]:
				if q.heard(id) or not q.on_air(station(id),.3):continue
				d.tune(station(id).mhz)
				if q.strength(station(id),.3)<Saga.CLEAR:continue
				listen(130.)
				if q.heard(id):order.append(id)
	t.test(order==["mara","voss","numbers"],"one voice after the other, over some nights: %s"%[order])
	var n=q.text("numbers")
	t.test(n[2].trim_suffix(".")==Eden.town(q.eden.p)[0] and not "%s" in " ".join(n),"the numbers name a real town: %s"%[n])
	t.test(d.bearing(Vector2(0,-5))=="kuzey" and d.bearing(Vector2(5,0))=="doğu" and d.bearing(Vector2(-5,5))=="güneybatı","a set of the army tells which way it grows")
	var p=g.walker.hero.p
	# High ground helps as well, so over several places each time.
	var near=[0.,0.]
	for k in 8:
		for j in 2:
			g.walker.hero.p=q.eden.p+Vector2.from_angle(k*TAU/8.)*[900.,26000.][j]
			near[j]+=q.strength(station("numbers"),0.)/8.
	t.test(near[0]>near[1]+.15,"and it does, the nearer he comes: %.2f %.2f"%near)
	g.walker.hero.p=p
	h.life_screen.close()
	listen(.2)

func living():
	var o=station("walt")
	var nights=0
	for k in 200:
		at(21.5,20.+k)
		if q.on_air(o,.3):nights+=1
	t.test(nights>20 and nights<90,"living voices are rare: %d of 200 evenings"%nights)
	var said=[]
	for k in 200:
		at(21.5,20.+k)
		var who=q.speaker(o)
		if who=="":continue
		q.whole(who,s.time)
		said.append(who)
		t.test(q.speaker(o)=="","said once, %s is silent for that night"%who)
	t.test(said==["walt","june","arthur","iris"],"each of them says one thing, and no more")

func houses():
	var some=0
	var dead=0
	for k in 300:
		var c=q.left_in(Vector4i(k*13,k*7,k%3,k))
		if c>0.:some+=1
		else:dead+=1
	t.test(some>100 and dead>60,"of the old sets in houses some still have life in them: %d, %d"%[some,dead])
	q.sets[Vector4i(1,2,3,4)]=.25
	var set_={"kind":"set","key":Vector4i(1,2,3,4),"p":s.here()}
	s.story.listen(set_)
	t.test(d.on() and d.charge()==.25,"one of them can be turned on")
	d.drain(.05)
	t.test(q.left_in(set_.key)<.21,"and runs down")
	listen(.2)
	t.test(not d.on(),"nobody carries it away with him")

func given_up():
	var from=s.here()
	var was=q.eden
	# Whoever leaves meanwhile does not wait for it, and it is looked for again.
	q.settle()
	q.eden={}
	q.asked=Vector2.INF
	q.seek()
	q.give_up()
	var gone=q.task<0 and Eden.find(from,[true]).is_empty()
	q.eden={}
	q.asked=Vector2.INF
	q.seek()
	q.settle()
	t.test(gone and q.eden.has("p"),"the search can be given up and is begun anew")
	q.eden=was

func saves():
	q.docs=["a"]
	q.sets={Vector4i(1,2,3,4):.1}
	q.mhz=6.655
	var all=bytes_to_var(var_to_bytes(s.pack()))
	var was=[q.kept.duplicate(true),q.got.duplicate(),q.eden.duplicate()]
	s.unpack(bytes_to_var(var_to_bytes(all)))
	t.test([q.kept,q.got,q.eden]==was and q.docs==["a"] and q.sets.size()==1 and q.mhz==6.655,"all of it is saved")
	all.saga={"kept":[{"id":"first","time":2.},{"id":"unknown","time":3.}],"fresh":9}
	s.unpack(all)
	t.test(q.kept.size()==1 and q.fresh==1 and q.heard("first"),"a save from the first days of the story still reads")
	q.settle()
