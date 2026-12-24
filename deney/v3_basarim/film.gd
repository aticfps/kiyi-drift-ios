extends SceneTree
# Plays a scene with the game's own camera and all of its screen. SHOT, OUT, STILL.
const L=preload("res://world/land.gd")
const Items=preload("res://life/items.gd")
var g
var s
var hand
var out:FileAccess
var file:=""
class Hand extends Node:
	var f=null
	var t:=0.
	func _physics_process(dt):
		if f!=null:f.call(t)
		t+=dt
func _init():go()
func go():
	file=OS.get_environment("SHOT")
	seed(7)
	load("res://life/folk.gd").share=0.;load("res://life/undead.gd").share=0.;load("res://life/events.gd").share=0.
	g=load("res://coast.tscn").instantiate()
	hand=Hand.new();hand.process_physics_priority=-100;root.add_child(hand);root.add_child(g)
	for k in 4:await process_frame
	g.opening.end();g.life.file="";g.hud.feats.file="";g.hud.feats.got={}
	g.on_action("life_new")
	s=g.life
	s.notes.clear()
	await call("s_"+file)
	print("OUT ",file," bitti")
	quit()
func date(d:float,sky:=[]):
	g.climate.forced=sky
	g.climate.jump(d);s.time=d
	g.climate.refresh()
	g.weather.reset(g.climate)
func at(p:Vector2,way:=Vector2.DOWN):
	g.scene.update(p,90.);g.scene.finish()
	s.at=p;g.stand_at(p);g.hud.mode="foot";g.walker.face(way);g.view_on_foot(0.,true)
	g.hud.looks.until.place=-99.
func has(id:String):s.bag.append({"id":id,"n":1})
func zed(p:Vector2,look:Vector2,kind:=0,who:=3)->Dictionary:
	var z=s.undead.rise(p,kind,who)
	z.yaw=Vector2.UP.angle_to(look);z.aim=z.yaw;z.turn=NAN;z.wait=60.
	return z
# To the stick: a way on the ground becomes one on the screen.
func push(way:Vector2,run:=false):
	g.hud.stick=way.normalized().rotated(g.walker.YAW)*(1. if way!=Vector2.ZERO else 0.);g.hud.sprint=run
func roll(secs:float,f,settle:=12):
	hand.f=null
	for k in settle:await process_frame
	s.notes.clear();g.hud.looks.until.place=-99.;g.hud.looks.until.warning=-99.
	g.hud.looks.looked=1e9
	hand.t=0.;hand.f=func(t_):
		g.hud.looks.until.erase("place");g.hud.looks.until.erase("warning")
		f.call(t_)
	var still=OS.get_environment("STILL")
	if still=="":out=FileAccess.open(OS.get_environment("OUT")+"/"+file+".rgb",FileAccess.WRITE)
	var want=Array(still.split(",")).map(func(x):return int(float(x)*30.))
	for k in int(secs*30.):
		await RenderingServer.frame_post_draw
		if still=="" or k in want:
			var im=root.get_texture().get_image();im.convert(Image.FORMAT_RGB8)
			if still=="":out.store_buffer(im.get_data())
			else:im.save_png(OS.get_environment("OUT")+"/%s_%d.png"%[file,want.find(k)])
		await process_frame
	if out!=null:out.close()
# Open flat ground with nothing in the way, some trees around.
func meadow(n:=0)->Vector2:
	var r=RandomNumberGenerator.new();r.seed=11+n
	for i in 40000:
		var q=Vector2(r.randf_range(-5000,5000),r.randf_range(-5000,5000))
		var m=L.sample(q)
		if m[1]<60. or m[3]<.2 or m[3]>.45 or m[4]>.1 or absf(m[7])<40. or L.slope(q).length()>.07 or L.alpine(q)>.01:continue
		g.scene.update(q,90.);g.scene.finish()
		var free=true
		for k in range(-2,9):if g.scene.solids_near(q+RIGHT*k*3.,2.2).size()>0:free=false
		if free:return q
	return Vector2.ZERO

# --- The scenes ---
const STORM_:=[1.,1.,.25,0.,0]
const RIGHT:=Vector2(.853,.523)
const UP:=Vector2(.523,-.853)
func field_with_three(p:Vector2):
	for q in [[7.6,7.6,-.3],[14.8,8.2,.35],[11.2,-7.4,2.9]]:zed(p+RIGHT*q[0]+UP*q[1],UP.rotated(q[2]),0,3+int(q[0]))
func s_gok():
	date(4.8,STORM_)
	var p=meadow();at(p,RIGHT)
	field_with_three(p)
	var st={"a":false}
	await roll(11.4,func(t):
		g.weather.sky.wait=99.
		if t<3.:
			s.low=true;push(RIGHT if t>.6 else Vector2.ZERO)
		elif t<4.2:push(Vector2.ZERO)
		if t>=3. and not st.a:
			st.a=true;g.weather.sky.flash({"seed":5,"side":0.,"p":Vector2.INF,"kind":"ground","far":330.})
		if t>=4.2 and t<6.9:
			s.low=false;push(RIGHT,true)
		if t>=6.9:
			s.low=true;push(RIGHT if t<10.2 else Vector2.ZERO)
		if int(t*60.)%60==0:print("OUT t ",snappedf(t,.1)," uyarı ",snappedf(s.undead.alert(),.01)," menzil ",snappedf(s.hush.reach(),.1)," yakın ",snappedf(s.hush.near,.1)))
func s_sessiz():
	date(4.8,[0.,.25,0.,0.,0])
	var p=meadow();at(p,RIGHT)
	field_with_three(p)
	await roll(7.4,func(t):
		if t<2.4:
			s.low=true;push(RIGHT if t>.6 else Vector2.ZERO)
		else:
			s.low=false;push(RIGHT,true))
func s_b1():
	date(4.42)
	var n={}
	for i in range(-6,7):for j in range(-6,7):
		var m=L.node(i,j)
		if not m.is_empty() and m.size==1 and (n.is_empty() or m.p.length()<n.p.length()):n=m
	var best=Vector2.INF
	for k in 400:
		var q=n.p+Vector2.from_angle(k*2.4)*(20.+k*.3)
		if absf(L.road_at(q)[0])<1.2 and L.road_at(q)[1]!=3 or absf(L.road_at(q)[0])<1.2:best=q;break
	var r=L.road_at(best)
	var w=Vector2(r[4],r[5]).normalized()
	if w.dot(n.p-best)<0.:w=-w
	at(best,w)
	var st={"a":false}
	await roll(7.6,func(t):
		push(w)
		if t>1. and not st.a:st.a=true;g.hud.feats.win("edge"))
func s_b2():
	date(16.+4.93,[.9,1.,0.,0.,0])
	var p=meadow(8);at(p,Vector2.DOWN)
	s.creative.snow(34.)
	s.fires.start((p+Vector2(1.2,.5)).snappedf(.01),9.)
	g.walker.motion.stance="sit"
	var st={"a":false}
	await roll(7.6,func(t):
		if t>1. and not st.a:st.a=true;g.hud.feats.win("winter"))
func s_b3():
	date(4.8,STORM_)
	var p=meadow(5);at(p,Vector2.RIGHT)
	var st={"a":false,"b":false}
	await roll(8.4,func(t):
		push(Vector2.RIGHT)
		if t>.8 and not st.b:st.b=true;g.weather.sky.call_down()
		if t>2.2 and not st.a:st.a=true;g.hud.feats.win("bolt"))
func snap(name:String):
	g.hud.looks.until.erase("place");s.notes.clear();g.hud.queue_redraw()
	for k in 3:await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_environment("OUT")+"/"+name+".png")
func s_yayin():
	date(4.8);at(meadow(),RIGHT)
	for k in 6:await process_frame
	s.onair.chosen=4
	g.hud.life_screen.show("onair")
	await snap("yayin_0")
	s.onair.chosen=0;s.onair.live=true
	await snap("yayin_1")
func s_ev():
	var Kin=load("res://world/kin.gd");var Plans=load("res://world/plans.gd")
	date(4.45)
	var who=OS.get_environment("KIM")
	var tag=OS.get_environment("AD")
	var pick=null
	for i in range(-9,10):
		for j in range(-9,10):
			if pick!=null:break
			var m=L.node(i,j)
			if m.is_empty() or m.size>1:continue
			g.scene.update(m.p,120.);g.scene.finish()
			for c in g.scene.chunks:
				for it in g.scene.chunks[c].items:
					if pick!=null or it.get("build")==null or not it.build.get("use","") in Kin.HOMES or it.build.has("lived"):continue
					if Kin.who(it.build)!=who or it.build.floors>1:continue
					var pl=Plans.plan(it.build,0)
					if Kin.FOLK[who].clues.filter(func(q):return pl.things.any(func(t):return t.k==q[0])).size()>=3:pick=it
					elif OS.get_environment("KINSIZ")!="" and g.get_meta("none",0)==0 and it.build.p.distance_to(str_to_var(OS.get_environment("YERI") if OS.has_environment("YERI") else "Vector2(1e9,1e9)"))<1.:pick=it
	if pick==null:
		print("OUT yok");return
	var b=pick.build
	print("OUT ev ",var_to_str(b.p)," ",load("res://world/tales.gd").of(b)," ",b.w,"x",b.d)
	at(b.p)
	s.house.take(pick);s.house.collect(0,true)
	var things=s.house.things()
	print("OUT ",things.map(func(t):return t.k))
	var spots=[]
	var f=Kin.FOLK[who]
	for q in f.clues:
		var w=things.filter(func(t):return t.k==q[0])
		if not w.is_empty():spots.append(w[0])
	var rm=s.house.storeys[0].plan
	var go=func(o:Vector2):
		var w=s.house.to_world(o)
		g.walker.hero.p=w;s.at=w;s.house.look(w);g.view_on_foot(0.,true)
	var n=0
	if spots.is_empty():spots=[{"r":Rect2(-.1,-.1,.2,.2),"p":Vector2.ZERO,"t":0}]
	for t in spots:
		var way=[Vector2(0,1),Vector2(1,0),Vector2(0,-1),Vector2(-1,0)][t.t]
		go.call(t.r.get_center()+way*(Vector2(t.r.size)*.5+Vector2(.34,.34)).abs().dot(way.abs()))
		g.walker.face((-way).rotated(b.yaw))
		for k in 45:await process_frame
		s.sense=0.
		for k in 3:await process_frame
		await snap("ev_%s_%d"%[tag,n])
		n+=1
		if tag=="yeni":
			for k in f.clues.size():
				if things.any(func(x):return x.k==f.clues[k][0] and is_same(x,t)):s.lastday.look(k)
			await snap("ev_%s_s%d"%[tag,n])
			g.hud.life_screen.close()
	if tag=="yeni":
		s.sense=0.
		var w=things.filter(func(t):return t.k==f.hide[1])
		if not w.is_empty():
			var t=w[0]
			var way=[Vector2(0,1),Vector2(1,0),Vector2(0,-1),Vector2(-1,0)][t.t]
			go.call(t.r.get_center()+way*(Vector2(t.r.size)*.5+Vector2(.34,.34)).abs().dot(way.abs()))
			g.walker.face((-way).rotated(b.yaw))
			for k in 45:await process_frame
			await snap("ev_sakli")
			s.lastday.open()
			await snap("ev_sakli_s")
