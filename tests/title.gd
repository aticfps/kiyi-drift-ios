extends RefCounted
# The menu over its living scene, the opening film and the music.
const L=preload("res://world/land.gd")
const Tale=preload("res://life/tale.gd")
const Genesis=preload("res://world/genesis.gd")
var t
var g
var h

func _init(to):
	t=to

func run(tree:SceneTree):
	tree.root.size=Vector2i(896,414)
	g=load("res://coast.tscn").instantiate()
	tree.root.add_child(g)
	g.set_physics_process(false)
	g.set_process(false)
	await tree.process_frame
	h=g.hud
	menu()
	scene()
	music()
	film()
	await worlds(tree)
	g.queue_free()
	await tree.process_frame

func touch(p:Vector2):
	t.touch(h,9,p,true)
	t.touch(h,9,p,false)

func menu():
	var m=h.title
	t.test(h.mode=="home" and m.lines().map(func(o):return o[0])==["new","before","modes","feats","tune"],"five lines when nobody is waiting")
	h.waiting="Yaz 3. gün"
	t.test(m.lines().map(func(o):return o[0])==["life","new","before","modes","feats","tune"],"six when somebody is: go on, new game, the days before, free modes, achievements, settings")
	var good=true
	var clash=[]
	for page in ["","modes","tune","names"]:
		m.go(page)
		var boxes=range(m.lines().size()).map(m.rect)
		if page!="":boxes.append(m.back_box())
		for i in boxes.size():
			good=good and Rect2(Vector2.ZERO,h.size).encloses(boxes[i]) and boxes[i].size.y>=32.
			for k in i:if boxes[i].intersects(boxes[k]):clash.append([page,i,k])
	t.test(good and clash.is_empty(),"every line is on the screen, wide enough for a finger, and none lies on another")
	h.waiting=""
	m.go("")
	touch(t.line_of(h,"tune"))
	t.test(m.page=="tune" and h.mode=="home","settings are a page of the menu")
	var was=[g.sound,g.score.wanted]
	for k in ["sound","music"]:touch(t.line_of(h,k))
	t.test([g.sound,g.score.wanted]==was.map(func(x):return not x) and m.page=="tune","sound and music are switched there")
	t.test(m.lines().map(func(l):return l[0])==["sound","music","gore","film","names"],"the picture of the game is no matter of choice")
	for k in ["sound","music"]:touch(t.line_of(h,k))
	touch(m.back_box().get_center())
	t.test(m.page=="" and [g.sound,g.score.wanted]==was,"and back again")
	touch(t.line_of(h,"tune"))
	touch(t.line_of(h,"names"))
	var rows=Tale.get_("credits").map(func(r):return r[1])
	t.test(m.page=="names" and rows.any(func(x):return "Godot" in x) and rows.any(func(x):return "MIT" in x) and "Muhammed Göçer" in rows,"who made it, and with what")
	touch(m.back_box().get_center())
	t.test(m.page=="tune","from there one is back in the settings")
	touch(m.back_box().get_center())
	touch(t.line_of(h,"modes"))
	t.test(m.page=="modes" and m.lines().map(func(o):return o[0])==["free","snow","creative","worlds"],"all the free modes and the worlds are still there")
	touch(m.back_box().get_center())
	# Under the page of the achievements nothing is drawn; behind it all waits where it was.
	var kept=g.coarse.wanted
	g.coarse.show_land(true)
	var seen=[g.coarse.render_target_update_mode]
	var hour=[g.climate.time,g.stage.clock]
	for what in ["feats","feats_back"]:
		g.on_action(what)
		g._physics_process(1./60.)
		g._process(1./60.)
		seen.append(g.coarse.render_target_update_mode)
		if what=="feats":t.test(h.mode=="feats" and hour==[g.climate.time,g.stage.clock],"the evening behind the achievements stands still")
	t.test(g.stage.on and g.score.piece=="menu","the scene and the song of the menu are not ended by them")
	t.test(h.mode=="home" and seen==[SubViewport.UPDATE_ALWAYS,SubViewport.UPDATE_DISABLED,SubViewport.UPDATE_ALWAYS],"no land is drawn under them, and it is there again at once")
	g.coarse.show_land(kept)
	var fits=true
	for page in ["","modes","tune"]:
		m.go(page)
		for o in m.lines():fits=fits and m.width(o[1],17)<(m.WIDE-24. if page!="tune" else 192.)
	m.go("")
	t.test(fits,"every line has room for its words")

func scene():
	var s=g.stage
	t.test(s.on and s.tower!=null and s.tower.visible and L.dist(s.at)>4.,"the mast stands on land")
	var solids=g.scene.solids_near(s.at,12.)
	t.test(absf(L.road_at(s.at)[0])>=8. and not solids.any(func(o):return Vector2(o.x,o.y).distance_to(s.at)<o.z+1.),"beside the road, and in no tree")
	t.test(g.paused and g.car.visible and absf(L.road_at(g.sim.p)[0])<4.,"the car waits on the road")
	var from=g.climate.time
	var kept=g.kept_time
	t.test(absf(kept-.35)<.001 and absf(from-kept)>1.,"the evening there is not the hour of the free drive: %.2f, %.2f"%[kept,from])
	var eye=g.camera.position
	var least=9.
	var most=0.
	for i in 900:
		g._physics_process(.1)
		least=minf(least,g.weather.rain)
		most=maxf(most,g.weather.rain)
	t.test(g.climate.time>from+.04 and g.kept_time==kept,"hours pass behind the menu, and none of them in his world")
	t.test(least>.1 and most<.7 and most>least+.05 and g.weather.snowfall==0.,"a light rain that comes and goes: %.2f to %.2f"%[least,most])
	t.test(eye.distance_to(g.camera.position)>.2 and eye.distance_to(g.camera.position)<6.,"the eye drifts a little")
	t.test(not s.lit.is_empty() and s.lit[0][2]>0.,"a lamp burns in the hut")
	h.air.visible=false
	h.refresh()
	t.test(h.air.visible and h.rain_count()>20,"the rain is seen")
	var red=0.
	var off=9.
	for i in 60:
		s.clock+=.1
		red=maxf(red,s.beacon())
		off=minf(off,s.beacon())
	t.test(red>.95 and off<.05,"the lamp on the mast comes and goes")
	touch(t.line_of(h,"free"))
	t.test(h.mode=="drive" and not s.on and not s.tower.visible and g.climate.forced.is_empty() and absf(g.climate.time-kept)<.001,"in the game nothing is left of it")
	g.on_action("home")
	t.test(s.on and s.tower.visible,"until he comes back")
	touch(t.line_of(h,"new"))
	t.test(h.mode=="maker" and g.coarse.sheet.visible and g.walker.visible and not g.fog.visible,"who he is, is chosen in plain light and in the picture of the game")
	h.action.emit("home")
	t.test(h.mode=="home" and s.on and not g.walker.visible,"and back")

func music():
	var m=g.score
	t.test(m.piece=="menu" and m.goal==1.,"the menu has its music")
	t.test(m.PIECES.all(func(k):return not m.tape(k).loop and m.tape(k).get_length()>40.) and m.REST.menu>20.,"which ends and leaves the rain alone for a while")
	for i in 40:m.tick(.1)
	t.test(m.level==1.,"it comes up slowly")
	m.wanted=false
	for i in 40:m.tick(.1)
	t.test(m.level==0. and m.piece=="menu","is silent when he does not want it")
	m.wanted=true
	for i in 40:m.tick(.1)
	g.on_action("free")
	for i in 40:m.tick(.1)
	t.test(m.piece=="" and not m.out.playing,"and dies away when the game begins")
	g.on_action("home")

func film():
	var o=g.opening
	t.test(not o.running,"checks do not sit through the opening")
	var gaps=[]
	for i in range(1,o.VIEWS.size()):gaps.append(absf(o.VIEWS[i][1]-o.VIEWS[i-1][2]))
	t.test(o.VIEWS.size()==6 and gaps.all(func(x):return x<.01) and o.LONG>=35. and o.LONG<=50.,"six views without a gap, %.0f seconds in all"%o.LONG)
	t.test(o.VIEWS[0][1]>4. and o.VIEWS[5][2]<33. and o.music_long()>=o.LONG-.5,"black before, dark after, and the music lasts")
	t.test(Tale.get_("opening.lies")==["Bize yardımın yolda olduğunu söylediler.","Bize güvende olacağımızı söylediler.","Bize beklememizi söylediler."] and Tale.say("opening.first")=="Yedi yıl önce…" and Tale.say("opening.last")=="Biz hâlâ bekliyoruz.","its words are those of the document")
	h.title.go("tune")
	touch(t.line_of(h,"film"))
	t.test(o.running and o.visible and g.score.piece=="opening" and not g.staged(),"it can be seen again from the settings")
	var seen={}
	var right=true
	while o.running and o.clock<45.:
		o._process(.1)
		var now=o.VIEWS.filter(func(v):return o.clock>=v[1] and o.clock<v[2])
		right=right and o.sheet.visible==(not now.is_empty())
		if not now.is_empty():
			seen[now[0][0]]=true
			right=right and o.sheet.material.get_shader_parameter("scene")==o.pictures[now[0][0]][0]
	t.test(not g.coarse.wanted and g.get_viewport().disable_3d and g.coarse.render_target_update_mode==SubViewport.UPDATE_DISABLED,"and the land behind is not drawn for nothing")
	t.test(right and seen.size()==6 and o.struck,"every view comes in its turn")
	for i in 40:o._process(.1)
	t.test(not o.running and not o.visible and g.score.piece=="menu" and h.mode=="home" and h.title.shown==0.,"then the menu comes out of the dark")
	g.on_action("film")
	o._process(.1)
	t.touch(h,3,t.line_of(h,"free"),true)
	t.test(o.running and h.mode=="home","a first touch passes nothing over and reaches nothing behind it")
	o._process(.1)
	t.touch(h,3,Vector2(20,20),true)
	t.test(not o.running and g.coarse.wanted,"a second one does")
	h.reset_input()
	h.title.go("")

# Every world has such a place.
func worlds(tree):
	var where=[]
	var bad=[]
	for code in [L.HOME,20261223,482113907,777000111]:
		g.inhabit(code)
		var from=Time.get_ticks_msec()
		var r=g.Stage.road()
		where.append("%d ms"%(Time.get_ticks_msec()-from))
		if r.is_empty():
			bad.append(code)
			continue
		g.on_action("home")
		await tree.process_frame
		if g.stage.seed_!=L.SEED or g.stage.at.distance_to(r[0])>40. or L.dist(g.stage.at)<3. or absf(L.road_at(g.stage.at)[0])<8.:bad.append([code,g.stage.at])
	g.inhabit(L.HOME)
	g.on_action("home")
	t.test(bad.is_empty(),"a mast by a road in every world %s %s"%[where,bad])
