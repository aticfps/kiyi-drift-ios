extends RefCounted
# PART=soak: somebody who touches everything, anywhere, at any time, in every mode; and the
# whole run is watched for errors (tests/check.gd, Ear), for numbers that are none, for what a
# save forgets and for nodes that pile up. SOAK=n makes it n times as long, SOAK_SEED another.
const Items=preload("res://life/items.gd")
const L=preload("res://world/land.gd")
const SIZE:=Vector2(896,414)
var t
var g
var h
var s
var c
var dice:=RandomNumberGenerator.new()
var way:=""
var trail:=[]
var bad:=[]
var acts:={}
var nodes:=[]

func _init(to):t=to

func run(tree:SceneTree):
	g=load("res://coast.tscn").instantiate()
	tree.root.add_child(g)
	await tree.process_frame
	g.set_physics_process(false)
	g.set_process(false)
	h=g.hud
	s=g.life
	c=s.creative
	s.file="user://denetim_uzun.save"
	wipe()
	c.rides=true
	sated()
	remembered()
	var times=maxi(1,int(OS.get_environment("SOAK")))
	for mode in ["life","creative","free","snow"]:
		way=mode
		dice.seed=hash(mode+OS.get_environment("SOAK_SEED"))
		acts={}
		nodes=[]
		bad=[]
		var heard=t.ear.heard.size()
		g.on_action("life_new" if mode=="life" else mode)
		for n in 260*times:
			step()
			if t.ear.heard.size()>heard:
				bad.append([t.ear.heard[heard],trail.duplicate()])
				heard=t.ear.heard.size()
			if n%20==0:
				look()
				await tree.process_frame
			if n%65==64:
				again()
				nodes.append(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
		t.test(bad.is_empty() and acts.size()>8,"%s: %d kinds of things done at random, nothing broke %s"%[mode,acts.size(),bad.slice(0,3)])
		t.test(nodes.max()<4000,"no heap of nodes: %s"%[nodes])
		g.on_action("home")
	c.rides=false
	wipe()
	g.queue_free()
	await tree.process_frame

func wipe():
	for end in ["",".old",".new"]:
		for path in [s.file,c.file_of(s.file)]:
			if FileAccess.file_exists(path+end):DirAccess.remove_absolute(path+end)

# Roads and heights that are remembered are what would be worked out anew, and the dead are
# never told that they are far from water where they are not.
func remembered():
	var dead=load("res://life/undead.gd").new()
	var wrong=[]
	dice.seed=5
	for k in 24:
		var mid=Vector2(dice.randf_range(-9000,9000),dice.randf_range(-9000,9000))
		var shore=L.find(mid,12.,120,func(q):return L.dist(q)<0.)
		if shore!=Vector2.INF:mid=shore
		for n in 200:
			var p=mid+Vector2(dice.randf_range(-40,40),dice.randf_range(-40,40))
			if L.y(p)!=L.height(p,PackedFloat32Array()) or L.y(p)!=L.y(p) or L.road_at(p)!=L.seek_road(p):wrong.append(p)
			var d=L.drive_dist(p)
			var far=dead.inland(p)
			if far>4. and d<-7. or far>14. and d<-.35:wrong.append([p,far,d])
	dead.free()
	t.test(wrong.is_empty(),"what is remembered of the land is exact: %s"%[wrong.slice(0,3)])

# Milk went down without end, and he was full for days.
func sated():
	g.on_action("life_new")
	for i in 9:
		s.bag.append(Items.make("milk"))
		s.bag[-1].born=s.time
		s.body.water=2.
		s.sip(s.bag[-1])
	t.test(s.body.food>=s.body.SATED-1.,"nobody drinks ahead for days: %.0f"%s.body.food)
	# "KOY" pressed when nothing is being placed any more set down a piece without a kind,
	# and every frame after that failed.
	var n=s.builds.pieces.size()
	s.builds.leave_off()
	s.start("put")
	t.test(s.builds.pieces.size()==n,"nothing is put down when nothing is being placed")
	var kept=s.builds.pack()
	kept.pieces.append({"kind":"","at":Vector3i(1,2,0),"n":0})
	s.builds.unpack(kept)
	t.test(not s.builds.pieces.has(Vector3i(1,2,0)),"a broken piece in a save is left out")
	var bare=["letter","magazine","book"].filter(func(id):return not c.thing(id).has("about"))
	t.test(bare.is_empty(),"what can be read has something written in it: %s"%[bare])
	g.on_action("home")

func touch(id:int,p:Vector2,down:bool):
	var e=InputEventScreenTouch.new()
	e.index=id
	e.position=p
	e.pressed=down
	h._input(e)

func drag(id:int,p:Vector2):
	var e=InputEventScreenDrag.new()
	e.index=id
	e.position=p
	h._input(e)

func steps(n:int):
	for i in n:
		g._physics_process(1./60.)
		if i%3==0:g._process(1./20.)

func note(what:String,kind:=""):
	trail.append(what)
	if trail.size()>10:trail.pop_front()
	acts[kind if kind!="" else what]=true

func step():
	var roll=dice.randf()
	if h.mode in ["home","maker","worlds"] or s.over!="":
		note("start")
		var lost=s.over!=""
		g.on_action("home")
		g.on_action("life_new" if way=="life" and lost else way)
		steps(2)
	elif roll<.3:
		var p=Vector2(dice.randf(),dice.randf())*SIZE
		note("tap %d,%d in %s"%[p.x,p.y,h.mode],"tap "+h.mode)
		touch(5,p,true)
		steps(dice.randi_range(1,4))
		touch(5,p,false)
	elif h.mode in ["foot","drive"] and roll>.9:
		var what=["map","pause","wand","torch","lights","leave","board","bag","hazard"][dice.randi()%9]
		if what=="wand" and way=="life":return
		note(what)
		g.on_action(what)
		steps(3)
	elif h.mode=="foot":on_foot(roll)
	elif h.mode=="drive":
		var k=h.positions().keys()[dice.randi()%h.positions().size()]
		note("hold "+k)
		if h.positions().has("gas"):touch(7,h.positions().gas,true)
		touch(8,h.positions()[k],true)
		steps(dice.randi_range(20,120))
		touch(7,Vector2.ZERO,false)
		touch(8,Vector2.ZERO,false)
	else:
		note("play")
		g.on_action("play")
		steps(3)

func on_foot(roll:float):
	if roll<.5:
		var to=Vector2.from_angle(dice.randf()*TAU)*dice.randf_range(20.,60.)
		note("walk")
		touch(3,Vector2(136,323),true)
		drag(3,Vector2(136,323)+to)
		steps(dice.randi_range(20,120))
		touch(3,Vector2(136,323),false)
	elif roll<.62 and not s.offers.is_empty():
		var i=dice.randi()%s.offers.size()
		note("offer "+s.offers[i].do)
		h.life_screen.do_offer(i)
		steps(dice.randi_range(5,120))
	elif roll<.7 and not s.bag.is_empty():
		var item=s.bag[dice.randi()%s.bag.size()]
		var u=h.life_screen.uses(item)
		if u.is_empty():return
		u=u[dice.randi()%u.size()]
		note("use %s %s"%[item.id,u[1]],"use "+u[1])
		s.start(u[1],u[2],u[0])
		steps(dice.randi_range(5,120))
	elif roll<.76:
		var rows=s.crafts().filter(func(r):return r.get("ok",true) and r.has("do") and r.has("arg"))
		if rows.is_empty():return
		var r=rows[dice.randi()%rows.size()]
		note("%s %s"%[r.do,str(r.arg).left(30)],"craft "+r.do)
		s.start(r.do,r.arg,r.text)
		steps(dice.randi_range(5,120))
	elif roll<.8:
		note("time")
		s.time+=dice.randf_range(.01,.4)
		steps(3)
	elif roll<.84:
		var all=Items.DEF.keys()
		for k in 3:s.bag.append(c.thing(all[dice.randi()%all.size()]))
		note("things")
	elif way!="life" and roll<.86:
		note("company")
		if s.wild.herds.size()<5:c.animals(dice.randi()%load("res://life/beasts.gd").WHAT.size(),2)
		if s.undead.list.size()<20:c.zombies(dice.randi()%3,3)
	elif way!="life" and roll<.875:
		var q=["village","city","orman","river","lake","mill","base","port","bridge"][dice.randi()%9]
		note("go "+q)
		c.go_to(c.find_place(q))
		steps(5)
	else:steps(dice.randi_range(5,40))

func look():
	if not s.on:return
	nothing(s.pack(),"life",0)
	nothing([g.sim.p,g.sim.v,g.sim.yaw,g.walker.hero.p,g.camera.position],"game",0)
	if s.body.food<s.body.SATED-900. or s.body.water<-3.:bad.append(["body",s.body.food,s.body.water,trail.duplicate()])

func nothing(v,path:String,deep:int):
	if v is float and is_nan(v) or v is Vector3 and is_nan(v.x+v.y+v.z) or v is Vector2 and (is_nan(v.x) or is_nan(v.y)):bad.append(["no number: "+path,trail.duplicate()])
	elif deep>6:return
	elif v is Dictionary:for k in v:nothing(v[k],path+"."+str(k),deep+1)
	elif v is Array:for q in v:nothing(q,path+"[]",deep+1)

# Out to the menu and back: all is as it was.
func again():
	if s.over!="" or not s.on or c.ride!="":return
	g.on_action("home")
	g.on_action(way)
	var before=bytes_to_var(var_to_bytes(s.pack()))
	g.on_action("home")
	g.on_action(way)
	var after=bytes_to_var(var_to_bytes(s.pack()))
	var out=[]
	differ(before,after,"",out)
	if not out.is_empty():bad.append(["the save forgets",out.slice(0,4),trail.duplicate()])

func differ(a,b,path:String,out:Array):
	if (a is float or a is int) and (b is float or b is int):
		if absf(a-b)>.011:out.append([path,a,b])
	elif typeof(a)!=typeof(b):out.append([path,a,b])
	elif a is Dictionary:
		for k in a:
			if b.has(k):differ(a[k],b[k],path+"."+str(k),out)
			else:out.append([path+"."+str(k),"lost"])
		for k in b:if not a.has(k):out.append([path+"."+str(k),"new"])
	elif a is Array:
		if a.size()!=b.size():out.append([path,a.size(),b.size()])
		else:for k in a.size():differ(a[k],b[k],path+"[]",out)
	elif a is Vector2 or a is Vector3:
		if a.distance_to(b)>.05:out.append([path,a,b])
	elif a!=b:out.append([path,a,b])
