extends SceneTree
# Takip kamerası: sıçramıyor mu, araba hep görüntüde mi, köprünün ya da duvarın içine giriyor mu.
#   godot --headless --path . --script tests/eye.gd -- [pist sırası ya da adı ...] [secs=35] [view=2]
var bad:=0
func _init():run()
func run():
	var a=OS.get_cmdline_user_args()
	var T=load("res://race/tracks.gd").LIST
	var secs:=35.
	var view:=2
	var picks:=[]
	for q in a:
		if q.begins_with("secs="):secs=float(q.substr(5))
		elif q.begins_with("view="):view=int(q.substr(5))
		elif "/" in q:picks+=range(T.size()).filter(func(i):return i%int(q.get_slice("/",1))==int(q.get_slice("/",0)))
		else:picks.append(int(q) if q.is_valid_int() else range(T.size()).filter(func(i):return T[i].id==q)[0])
	seed(3)
	var g=load("res://main.tscn").instantiate()
	g.store=load("res://store.gd").new("user://eye%d.json"%OS.get_process_id())
	g.store.d.view=view
	root.add_child(g)
	while g.me==null:await process_frame
	g.set_physics_process(false)
	g.set_process(false)
	for n in g.get_children():
		if "game" in n and n.process_physics_priority==1000:n.set_physics_process(false)
	g.screen=Vector2(1792.,828.)
	for i in picks:
		var data=T[i]
		g.store.d.track=i
		g.store.d.mode="race"
		g.load_track()
		g.to_grid()
		g.veil=0.
		while g.mode=="grid":g._physics_process(1./120.)
		g.record_eye(true)
		# Arabayı botun beyni sürer: kamera için kimin sürdüğü fark etmez.
		var brain=load("res://race/brain.gd").new()
		brain.setup(7,.8,0.)
		var c=g.camera
		var jump:=0.
		var turn:=0.
		var out:=0
		var under:=0
		var steps:=int(secs*120.)
		var was=g.view.at[1]
		var facing=(g.view.look[1]-g.view.at[1]).normalized()
		var v_was=Vector3.ZERO
		g.me.brain=brain
		g.me.set_meta("level",.62)
		for k in steps:
			g._physics_process(1./120.)
			if g.mode!="drive":break
			# Çarpma titremesi ölçüye girmesin.
			g.shake=0.
			g.record_eye()
			if k%60==0:await process_frame
			if view!=2:continue
			var at:Vector3=g.view.at[1]
			var v=(at-was)*120.
			if k>2:jump=maxf(jump,(v-v_was).length())
			v_was=v
			was=at
			var f=(g.view.look[1]-at).normalized()
			turn=maxf(turn,rad_to_deg(f.angle_to(facing))*120.)
			facing=f
			var car=Vector3(g.me.sim.p.x,g.me.sim.springs.y+.6,g.me.sim.p.y)-at
			if rad_to_deg(car.normalized().angle_to(f))>24. or car.length()<4. or car.length()>13.:out+=1
			var p=Vector2(at.x,at.z)
			g.L.track.deck=false
			var up=g.L.track.overhead(p)
			if up>=0 and not g.me.up and at.y>g.L.track.tall[up]-1.1 and at.y<g.L.track.tall[up]+.3:under+=1
			g.L.track.deck=g.me.up
			if at.y<g.L.y(p)+.6:under+=1
			g.L.track.deck=false
		var fine=jump<20. and turn<150. and out==0 and under==0
		bad+=int(not fine)
		print("%s %-12s hız değişimi %.1f m/s, dönüş %.0f°/s, kadraj dışı %d, yapının içinde %d"%["  " if fine else "??",data.id,jump,turn,out,under])
	print("BİTTİ, ",bad," hata")
	quit(1 if bad>0 else 0)
