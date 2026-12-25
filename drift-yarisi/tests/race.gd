extends SceneTree
# Bir yarışı baştan sona, görüntüsüz koşar. Oyuncunun yerine de bir sürücü geçer.
#   godot --headless --path . --script tests/race.gd -- <pist> <race|drift> [düzey] [wild] [sky=storm hour=4 season=1 | how=random]
func _init():run()
func run():
	var a=OS.get_cmdline_user_args()
	var g=load("res://main.tscn").instantiate()
	g.store=load("res://store.gd").new("user://test%d.json"%OS.get_process_id())
	g.store.d.track=int(a[0]) if a.size()>0 else 0
	# Kilitli pistte de denensin.
	g.store.d.places[load("res://race/tracks.gd").LIST[g.store.d.track].id]=3
	g.store.d.mode=a[1] if a.size()>1 else "race"
	g.store.d.sky={"how":"manual","sky":"clear","hour":2,"season":0}
	for x in a:
		if x.begins_with("car="):
			g.store.d.car=x.substr(4)
			g.store.d.cars=[x.substr(4)]
		elif "=" in x:g.store.d.sky[x.get_slice("=",0)]=x.get_slice("=",1)
	a=PackedStringArray(Array(a).filter(func(x):return not "=" in x))
	g.store.keep()
	root.add_child(g)
	while g.me==null:await process_frame
	g.set_physics_process(false)
	g.set_process(false)
	g.to_grid()
	g.veil=0.
	var brain=load("res://race/brain.gd").new()
	brain.setup(11,float(a[2]) if a.size()>2 else .6,0.)
	brain.wild="wild" in a
	if "analog" in a:g.me.brain=brain
	g.me.set_meta("level",.62)
	var hits=0
	var worst=0.
	var slow=0
	var low=0.
	var t=Time.get_ticks_usec()
	var i=0
	while g.mode!="end" and i<120*300:
		i+=1
		if g.mode=="drive":
			if i%2==0:
				# Sürücü yolu oyuncunun katından görür.
				g.me.level()
				brain.think(1./60.,g.me.sim)
				g.L.track.deck=false
			g.hud.fingers={}
			# Düğmeye kısa kısa basar: direksiyon istediği yere gelince bırakır.
			var need=brain.steer-g.me.sim.steering
			if absf(brain.steer)<.1:need=0.
			# Kayarken direksiyon açıyı açıp kapatır: ne kadar isteniyorsa o kadar süre basılı kalır.
			if g.me.sim.slide>.5:need=signf(brain.steer) if absf(brain.steer)>fmod(i/24.,1.) else 0.
			for k in [["gas",brain.gas>(fmod(i/24.,1.) if g.me.sim.slide>.5 else 0.)],["reverse",brain.gas<0.],["left",need<-.12 or brain.steer<-.9 and g.me.sim.slide<.5],["right",need>.12 or brain.steer>.9 and g.me.sim.slide<.5],["brake",brain.brake],["turbo",brain.turbo and g.me.tank>.3]]:
				if k[1]:g.hud.fingers[k[0]]=k[0]
		var one=Time.get_ticks_usec()
		g._physics_process(1./120.)
		one=Time.get_ticks_usec()-one
		if one>4000:slow+=1
		worst=maxf(worst,one)
		if g.me.sim.energy>0.:hits+=1
		if g.me.sim.v.length()<2. and g.mode=="drive":low+=1./120.
	var total=(Time.get_ticks_usec()-t)/1000./i
	var line="%s %s %s: %s yer=%d sure=%.1f puan=%d zincir=%d drift=%dm hasar=%.2f vurus=%d durgun=%.1fs adim=%.2fms(en cok %.1f)"%[g.track_data().id,g.play,g.sky.recipe.sky,"BITTI" if g.mode=="end" else "BITMEDI",g.me.place,g.me.clock,g.score.total,g.score.best,g.me.drifted,g.me.sim.damage,hits,low,total,worst/1000.]
	for r in g.order:
		if r!=g.me:line+="\n    %s %s d=%.2f sure=%.1f hasar=%.2f fark=%dm"%[r.name,r.kind,r.get_meta("level"),r.finish,r.sim.damage,r.travel-g.me.travel]
	print(line)
	DirAccess.remove_absolute(g.store.path)
	quit(0 if g.mode=="end" else 1)
