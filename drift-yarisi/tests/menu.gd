extends SceneTree
# Menünün arkası: kamera durur, arabalar aralıklarla yarışarak geçer, hiçbiri görüntünün
# içinde birden belirmez. Üç dakikayı görüntüsüz koşar, sonda "N hata" yazar.
#   godot --headless --path . --script tests/menu.gd -- <pist>
func _init():run()
func run():
	var a=OS.get_cmdline_user_args()
	var g=load("res://main.tscn").instantiate()
	g.store=load("res://store.gd").new("user://menu%d.json"%OS.get_process_id())
	g.store.d.track=int(a[0]) if a.size()>0 else 0
	# Kilitli pistte de denensin.
	g.store.d.places[load("res://race/tracks.gd").LIST[g.store.d.track].id]=3
	root.add_child(g)
	while g.me==null:await process_frame
	g.set_physics_process(false)
	g.set_process(false)
	g.veil=0.
	g.screen=Vector2(1792.,828.)
	g.to_menu()
	var eye=g.eye_to
	var moved=0.
	var popped=0
	var passes=0
	var was=[]
	var seen=[0,0,0,0,0]
	var full=[]
	var empty=[]
	var run_=0.
	var on=false
	var harm=0.
	var drift=0.
	for i in 120*180:
		var at=g.racers.map(func(r):return r.sim.p)
		g._physics_process(1./120.)
		g.record_eye()
		moved=maxf(moved,eye.distance_to(g.eye_to))
		var close=0
		for k in g.racers.size():
			var r=g.racers[k]
			var now=g.in_view(r.sim.p,0.)
			close+=int(now)
			if at[k].distance_to(r.sim.p)>2. and (g.in_view(at[k],2.) or g.in_view(r.sim.p,2.)):popped+=1
			if now and r.sim.slide>.5:drift+=1./120.
			harm=maxf(harm,r.sim.damage)
		seen[close]+=1
		run_+=1./120.
		if (close>0)!=on:
			(full if on else empty).append(snappedf(run_,.1))
			run_=0.
			on=close>0
		var row=g.order.filter(func(r):return g.in_view(r.sim.p,0.))
		if row.size()==was.size():
			for k in row.size():
				if row[k]!=was[k] and was.find(row[k])>k:passes+=1
		was=row
	var bad=int(moved>.01)+popped+int(full.size()<12)+int(empty.max()>12.)
	print("%s: geçiş sayısı %d, süresi %.1f-%.1f sn, ara %.1f-%.1f sn; araba sayısı %s; sollama %d; yan giden %d sn; hasar en çok %.2f; kamera %.3f m; beliren %d"%[g.track_data().id,full.size(),full.min(),full.max(),empty.min(),empty.max(),seen.map(func(x):return "%d%%"%(x/216)),passes,drift,harm,moved,popped])
	print("%d hata"%bad)
	DirAccess.remove_absolute(g.store.path)
	quit(bad)
