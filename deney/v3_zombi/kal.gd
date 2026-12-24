extends SceneTree
# Frame work of the script side in the hardest places, everything that lives switched on.
var g
var s
func _init():go()
func pct(a,k):return a[mini(a.size()-1,int(a.size()*k))]/1000.
func measure(name,n,walk):
	var a=[];var b=[]
	for i in n:
		if walk!=Vector2.ZERO:
			g.hud.stick=walk;g.hud.stick_id=1
		var t=Time.get_ticks_usec();g._physics_process(1./60.);var u=Time.get_ticks_usec();g._process(1./60.);var v=Time.get_ticks_usec()
		if i>30:
			a.append(u-t);b.append(v-u)
		if i%30==0:await process_frame
	g.hud.stick=Vector2.ZERO;g.hud.stick_id=-1
	var all=[]
	for i in a.size():all.append(a[i]+b[i])
	a.sort();b.sort();all.sort()
	print("%-34s frame med %.2f p95 %.2f p99 %.2f max %.1f | physics med %.2f p95 %.2f | process med %.2f p95 %.2f | dead %d folk %d herds %d nodes %d MB %d"%[name,pct(all,.5),pct(all,.95),pct(all,.99),all[-1]/1000.,pct(a,.5),pct(a,.95),pct(b,.5),pct(b,.95),s.undead.list.size(),s.folk.list.size() if s.folk.get("list")!=null else -1,s.wild.herds.size(),Performance.get_monitor(Performance.OBJECT_NODE_COUNT),OS.get_static_memory_usage()/1048576])
func go():
	g=load("res://coast.tscn").instantiate();root.add_child(g);await process_frame
	g.set_physics_process(false);g.set_process(false);s=g.life;s.file="user://yuk.save"
	g.on_action("creative");var c=s.creative
	var only=OS.get_environment("ONLY")
	for q in [["city",64,0],["city",64,4]]:
		if only!="" and not q[0] in only:continue
		c.clear_all();c.rules.sky=q[2];c.apply();g.climate.refresh()
		c.go_to(c.find_place(q[0]))
		for k in 60:g._physics_process(1./60.);g._process(1./60.)
		if q[1]>0:
			for k in q[1]/8:c.zombies(k%3,8)
		await measure("%s dead %d sky %d"%q,700,Vector2(.6,-.7))
	quit()
