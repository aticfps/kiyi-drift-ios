extends SceneTree
# Duran araba yerinde kalmalı: pist boyunca her adımda bir araba bırakılır, yarım saniyede
# kaymamalı, havada kalmamalı. Görünmez engeli ve yanlış kat yüksekliğini yakalar.
#   godot --headless --path . --script tests/still.gd -- <pist> [adım]
func _init():run()
func run():
	var a=OS.get_cmdline_user_args()
	var g=load("res://main.tscn").instantiate()
	g.store=load("res://store.gd").new("user://still%d.json"%OS.get_process_id())
	g.store.d.track=int(a[0])
	g.store.d.mode="free"
	g.store.d.sky={"how":"manual","sky":"clear","hour":1,"season":0}
	root.add_child(g)
	while g.me==null:await process_frame
	g.to_grid()
	g.mode="drive"
	g.set_physics_process(false)
	g.set_process(false)
	var t=g.L.track
	var step=float(a[1]) if a.size()>1 else 9.
	var bad=0
	var worst=0.
	var m:float=t.first+9.
	var to:float=t.last-40. if t.open_ else t.length
	while m<to:
		for side in [0.,-.8,.8]:
			g.me.start(m,side*t.half_at(m))
			var from=g.me.sim.p
			var high=g.L.y(from)
			for k in 24:g.me.move(1./60.,false)
			var gone=from.distance_to(g.me.sim.p)
			worst=maxf(worst,gone)
			g.me.level()
			var gap=g.me.car.global_position.y-g.L.y(g.me.sim.p)
			if gone>.5 or absf(gap)>.8 or absf(high-t.tall[int(t.spot_of(m))])>2.5 and t.data.hills==0.:
				bad+=1
				if bad<8:print("   %s %.0f. m yan %.1f: %.1f m kaydı, yerden %.2f m"%[t.data.id,m,side,gone,gap])
		m+=step
	print("%s: en çok %.2f m kaydı, %d hata"%[t.data.id,worst,bad])
	quit()
