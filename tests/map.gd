extends RefCounted
# Checks of the map (PART=map): what is seen stays open, the rest under fog; the sheets; the
# small map and the big one under the fingers; what is kept.
const L=preload("res://world/land.gd")
const Atlas=preload("res://drive/atlas.gd")
const Items=preload("res://life/items.gd")
const Builds=preload("res://life/builds.gd")
const FILE:="user://check_map.save"
var t
var by
var g
var h
var s

func _init(to):
	t=to
	by=load("res://tests/life.gd").new(to)

func run(tree:SceneTree):
	squares()
	paper()
	await played(tree)

func squares():
	var a=Atlas.new()
	var p=Vector2(-3.,509.)
	t.test(a.reveal(p,60.) and not a.reveal(p,60.) and a.knows(p) and a.knows(p+Vector2(48,0)) and not a.knows(p+Vector2(90,0)),"a round piece of land opens once")
	t.test(a.seen.size()==4 and a.count==range(-9,9).map(func(x):return range(20,44).filter(func(y):return a.has_cell(Vector2i(x,y))).size()).reduce(func(x,y):return x+y),"across four sheets, and the squares are counted: %d"%a.count)
	# The rim of one sheet's fog is the edge of the next.
	var same=true
	var left=a.mask(Vector2i(-1,0))
	var right=a.mask(Vector2i(0,0))
	for y in Atlas.N+Atlas.RIM*2:
		for x in Atlas.RIM*2:same=same and left.get_pixel(Atlas.N+x,y)==right.get_pixel(x,y)
	t.test(same and right.get_pixel(Atlas.RIM,Atlas.N+Atlas.RIM-1).r<.1 and right.get_pixel(20,8).r>.9,"the fog of two sheets fits together")
	var turned=a.turns.duplicate()
	a.reveal(Vector2(1000,1000),20.)
	t.test(a.turns[Vector2i.ZERO]==turned[Vector2i.ZERO] and a.turns.has(Vector2i(1,1)),"only sheets that changed are drawn anew")
	var house=[Vector2(511.,-300.),9.5,14.,1.2]
	a.add_house(house)
	a.add_house(house)
	var back=Atlas.house_from(a.houses[Vector2i(0,-1)][0])
	t.test(a.houses.size()==2 and a.houses[Vector2i(0,-1)].size()==1 and (back[0]+Vector2(0,-512)).distance_to(house[0])<.6 and back[1]==9.5 and back[2]==14. and absf(back[3]-1.2)<.03,"a house lies on both sheets it touches, once")
	a.pin=Vector2(4,5)
	var b=Atlas.new()
	b.unpack(bytes_to_var(var_to_bytes(a.pack())))
	t.test(b.count==a.count and b.knows(p) and b.houses==a.houses and b.pin==a.pin,"kept and read again")
	b.unpack({"seen":{Vector2i.ZERO:PackedByteArray([1,2]),Vector2i(1,1):"?"}})
	t.test(b.count==0 and b.seen.is_empty(),"a broken map is an empty one")
	# A long journey stays small in the save.
	var far=Atlas.new()
	var q=Vector2.ZERO
	for i in 2500:
		q+=Vector2.from_angle(sin(i*.01)*2.)*40.
		far.reveal(q,90.)
	var size=var_to_bytes(far.pack()).size()
	t.test(size<90000,"a hundred kilometres of road take %d KB"%(size/1024))

func paper():
	var shore=t.spot(func(q):return absf(L.shore_distance(q))<4.,Vector2(400,300),23.,200)
	var k=Atlas.sheet_of(shore)
	var t0=Time.get_ticks_usec()
	var one=Atlas.draw(k)
	var ms=(Time.get_ticks_usec()-t0)/1000.
	t.test(one.get_size()==Vector2i(256,256) and one.get_data()==Atlas.draw(k).get_data(),"a sheet of coast is drawn the same twice, %.0f ms"%ms)
	var wrong=0
	var wet=0
	for i in 400:
		var at=Vector2i(int(L.hash2(i,1,5)*256.),int(L.hash2(i,2,5)*256.))
		var p=Vector2(k)*Atlas.SHEET+(Vector2(at)+Vector2(.5,.5))*2.
		var d=L.shore_distance(p)
		if absf(d)<4. or absf(L.road_at(p)[0])<8.:continue
		var c=one.get_pixelv(at)
		if d<0.:wet+=1
		if (c.b>c.r+.05)!=(d<0.):wrong+=1
	t.test(wet>10 and wrong<=2,"water is where the water is: %d wrong of 400"%wrong)
	var next=Atlas.draw(k+Vector2i(1,0))
	var step=0.
	for y in 256:
		var a=one.get_pixel(255,y)
		var b=next.get_pixel(0,y)
		step+=absf(a.r-b.r)+absf(a.g-b.g)+absf(a.b-b.b)
	t.test(step/256.<.12,"two sheets meet without a seam: %.3f"%(step/256.))
	var road=L.road_spot(L.node(8,-8).p)[0]
	k=Atlas.sheet_of(road)
	var c=Atlas.draw(k).get_pixelv(Vector2i(((road-Vector2(k)*Atlas.SHEET)*.5).floor()))
	t.test(Atlas.WAY.any(func(w):return absf(w.r-c.r)+absf(w.g-c.g)+absf(w.b-c.b)<.02),"and roads are on it")

func press(p:Vector2,id:=9):
	t.touch(h,id,p,true)
	t.touch(h,id,p,false)

func drag(id:int,p:Vector2):
	var e=InputEventScreenDrag.new()
	e.index=id
	e.position=p
	h._input(e)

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
	for name in [FILE,FILE+".old"]:DirAccess.remove_absolute(name)
	s.file=FILE
	await driving(tree)
	await survival(tree)
	for name in [FILE,FILE+".old"]:DirAccess.remove_absolute(name)
	print("Played map ",Time.get_ticks_msec()-t0," ms")
	g.hud=null
	g.queue_free()
	await tree.process_frame

func driving(tree:SceneTree):
	var m=h.chart
	g.on_action("free")
	by.play(g,.5)
	t.test(g.kept_atlas.knows(g.sim.p) and is_same(g.atlas(),g.kept_atlas),"the land round the car is known at once")
	var was=g.kept_atlas.count
	t.touch(h,0,h.positions().gas,true)
	by.play(g,6.)
	t.touch(h,0,h.positions().gas,false)
	t.test(g.kept_atlas.count>was,"driving opens more of it")
	h.mode="drive"
	press(m.AT)
	t.test(h.mode=="map" and g.paused,"a tap on the small map opens the big one, and the world waits")
	var where=g.sim.p
	by.play(g,.5)
	t.test(g.sim.p==where,"the car stands still meanwhile")
	h.queue_redraw()
	for i in 90:
		if not m.sheets.is_empty() and m.job==null:break
		await tree.process_frame
		OS.delay_msec(4)
	m.aim_full()
	t.test(m.to_land(m.to_screen(where+Vector2(70,-30))).distance_to(where+Vector2(70,-30))<.01 and m.to_screen(where).distance_to(h.size*.5)<1.,"he is in the middle")
	# One finger moves it, a short tap sets the pin.
	t.touch(h,3,Vector2(400,200),true)
	drag(3,Vector2(430,200))
	drag(3,Vector2(460,240))
	t.touch(h,3,Vector2(460,240),false)
	m.aim_full()
	t.test(m.to_screen(where).distance_to(h.size*.5+Vector2(60,40))<1. and g.kept_atlas.pin==Vector2.INF,"dragged along with the finger")
	var held=m.to_land(Vector2(450,200))
	t.touch(h,3,Vector2(400,200),true)
	t.touch(h,4,Vector2(500,200),true)
	drag(3,Vector2(350,200))
	drag(4,Vector2(550,200))
	t.touch(h,3,Vector2(350,200),false)
	t.touch(h,4,Vector2(550,200),false)
	m.aim_full()
	t.test(absf(m.zoom-2.)<.05 and m.to_land(Vector2(450,200)).distance_to(held)<2. and g.kept_atlas.pin==Vector2.INF,"two fingers zoom about the place between them")
	var there=m.to_land(Vector2(300,150))
	press(Vector2(300,150))
	t.test(g.kept_atlas.pin.distance_to(there)<.2,"a tap sets a pin")
	press(Vector2(300,143))
	var off=g.kept_atlas.pin==Vector2.INF
	press(Vector2(300,150))
	press(m.drop_box().get_center())
	t.test(off and g.kept_atlas.pin==Vector2.INF,"it is taken off by a tap, or by its button")
	for i in 12:press(m.out_box().get_center())
	var wide=m.zoom==m.WIDEST
	for i in 12:press(m.in_box().get_center())
	t.test(wide and m.zoom==m.CLOSEST,"the buttons zoom as far as it goes")
	press(m.find_box().get_center())
	t.test(m.centre==g.here(),"and back to himself")
	press(m.close_box().get_center())
	t.test(h.mode=="drive" and not g.paused,"closed, the drive goes on")
	var clear=true
	var boxes=[m.close_box(),m.find_box(),m.in_box(),m.out_box(),m.drop_box(),Rect2(62,20,250,46)]
	for i in boxes.size():
		clear=clear and Rect2(Vector2(59,0),h.size-Vector2(118,0)).encloses(boxes[i])
		for j in i:clear=clear and not boxes[i].intersects(boxes[j])
	t.test(clear,"no button of the map covers another, and all keep clear of the notch")
	# Houses appear once they are seen. How long a look takes.
	var town=L.node(8,-8)
	g.sim.p=town.p
	g.scene.clear()
	g.scene.update(town.p,90.)
	g.scene.finish()
	g.kept_atlas.look(g)
	var n=g.kept_atlas.houses.values().map(func(q):return q.size()).reduce(func(a,b):return a+b,0)
	var spent=[]
	for i in 60:
		g.sim.p+=Vector2(4,0)
		var a=Time.get_ticks_usec()
		g.kept_atlas.look(g)
		spent.append((Time.get_ticks_usec()-a)/1000.)
	spent.sort()
	t.test(n>15,"%d houses of the town are on the map"%n)
	print("One look: median %.2f ms, longest %.2f ms"%[spent[30],spent[-1]])

func survival(tree:SceneTree):
	var m=h.chart
	g.on_action("life_new")
	by.play(g,.5)
	var free=g.kept_atlas.count
	t.test(is_same(g.atlas(),s.atlas) and s.atlas.count>0 and s.atlas.count<60 and s.atlas.knows(s.here()),"a new survivor knows nothing but the place he woke at: %d squares"%s.atlas.count)
	# Special places come onto the map once he has been close.
	var mill=[]
	for x in range(-4,4):for y in range(-4,4):mill.append_array(L.Landmark.of_square(Vector2i(x,y)))
	s.atlas.come_upon(mill[0].p+Vector2(300.,0.))
	var before=s.atlas.found.has(Vector2i(mill[0].p.round()))
	s.atlas.come_upon(mill[0].p)
	var other=load("res://drive/atlas.gd").new()
	other.unpack(bytes_to_var(var_to_bytes(s.atlas.pack())))
	t.test(not before and other.found.get(Vector2i(mill[0].p.round()))==L.Landmark.WORD[mill[0].kind] and s.atlas.count>0,"a special place is marked when he comes to it, and stays in the save")
	s.atlas.found.clear()
	# Sight.
	var home=s.home
	g.climate.jump(1.5)
	var day=Atlas.sight(g)
	s.home={"kind":"tower"}
	var high=Atlas.sight(g)
	s.home=home
	g.climate.jump(2.)
	var night=Atlas.sight(g)
	g.climate.jump(1.5)
	s.house.inside=true
	var inside=Atlas.sight(g)
	s.house.inside=false
	t.test(high>200. and day>30. and night<day*.7,"far from a tower, less at night: %.0f, %.0f, %.0f m"%[high,day,night])
	press(m.AT)
	t.test(h.mode=="map" and g.paused and h.life_screen.open=="","the survivor's map opens on foot")
	m.aim_full()
	t.test(absf(m.turn-g.walker.YAW)<.001,"it lies as he sees the land")
	t.test(s.read().has("map"),"and his life was saved first")
	press(m.close_box().get_center())
	t.test(h.mode=="foot" and not g.paused and h.stick==Vector2.ZERO,"and he walks on")
	# Over nothing else, on foot and in the car.
	var u=h.life_screen
	var disc=Rect2(m.AT-Vector2(m.RADIUS+3,m.RADIUS+3),Vector2(m.RADIUS+3,m.RADIUS+3)*2.)
	h.looks.until.tray=1e9
	var road=[h.PLATE,h.slot("lights","drive"),h.slot("more","drive"),Rect2(m.AT.x+m.RADIUS+8.,68,300,23),u.panel(),u.torch_button(),u.bag_button(),Rect2(Vector2(136,h.size.y-91)-Vector2(56,56),Vector2(112,112))]
	for k in h.positions():road.append(Rect2(h.positions()[k]-Vector2(39,50),Vector2(78,100)))
	u.open="bag"
	road.append(u.panel())
	u.open=""
	t.test(road.all(func(r):return not r.intersects(disc)),"the small map covers no button and no panel")
	# What is his own is marked.
	var c=Builds.cell_of(s.here()+Vector2(5,2))
	var k=Vector3i(c.x,c.y,Builds.STAND)
	s.builds.pieces[k]={"kind":"bunk","at":k,"n":Builds.steps("bunk"),"hp":1.,"daub":0,"level":0.,"open":false,"turn":0,"day":s.time}
	s.fell=s.here()+Vector2(300,0)
	s.cars.list=[{"p":s.here()+Vector2(40,0),"mine":true},{"p":s.here(),"mine":false}]
	s.atlas.pin=s.here()+Vector2(9,9)
	var kinds=m.marks().map(func(q):return q[0])
	t.test(kinds.count("home")==1 and kinds.count("bag")==1 and kinds.count("car")==1 and kinds.count("pin")==1,"his bed, his car, his bag and the pin are on it: %s"%[kinds])
	s.cars.list=[]
	# Kept with his life; an older one still knows its own places.
	var told=s.pack()
	var n=s.atlas.count
	s.atlas.clear()
	s.unpack(bytes_to_var(var_to_bytes(told)))
	t.test(s.atlas.count==n and s.atlas.pin!=Vector2.INF,"the map is part of the save")
	told.erase("map")
	s.unpack(bytes_to_var(var_to_bytes(told)))
	t.test(s.atlas.knows(Builds.middle(k)) and s.atlas.knows(s.fell) and s.atlas.count<n+80,"a save from before knows where his things are")
	n=s.atlas.count
	s.at=s.here()
	s.revive()
	t.test(s.atlas.count==n,"he keeps it when he comes round")
	s.create()
	t.test(s.atlas.count==0,"another one starts with an empty map")
	t.test(g.kept_atlas.count==free,"and the free drive's own stays as it was")
	s.body.asleep=true
	g.on_action("map")
	t.test(h.mode=="foot","no map in his sleep")
	s.body.asleep=false
