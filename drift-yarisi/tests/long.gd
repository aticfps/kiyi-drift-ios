extends SceneTree
# Uzun oturum: tek açılışta pistten piste geçilir, her birinde başka araba ve hava. Bellek ve nesne
# sayısı baştaki piste dönünce de aynı kalmalı. Ekranda gerçekleşen uzun oturumun bilgisayardaki karşılığı.
#   godot --headless --path . --script tests/long.gd -- [k/n] [view=2]
func _init():run()
func run():
	var a=OS.get_cmdline_user_args()
	var part=int(a[0].get_slice("/",0)) if a.size()>0 else 0
	var of=int(a[0].get_slice("/",1)) if a.size()>0 else 1
	var Tracks=load("res://race/tracks.gd")
	var cars=load("res://race/shop.gd").CARS.map(func(c):return c.id)
	var skies=load("res://race/sky.gd").SKIES.map(func(s):return s.id if s is Dictionary else s[0])
	seed(77+part)
	cars.shuffle()
	var g=load("res://main.tscn").instantiate()
	g.store=load("res://store.gd").new("user://uzun%d.json"%OS.get_process_id())
	var trip=range(part,Tracks.LIST.size(),of)
	for i in trip:g.store.d.places[Tracks.LIST[i].id]=3
	g.store.d.track=trip[0]
	for x in a:if x.begins_with("view="):g.store.d.view=int(x.substr(5))
	root.add_child(g)
	while g.me==null:await process_frame
	g.set_physics_process(false)
	g.set_process(false)
	var marks=[]
	var slowest=[0,""]
	var most=0
	var stale=0
	var L=load("res://world/land.gd")
	# Son iki durak ilk iki pistin aynısı: ne biriktiği orada görülür.
	for n in trip.size()+2:
		var i=trip[n%trip.size()]
		g.store.d.track=i
		g.store.d.cars=["coupe",cars[n%trip.size()]]
		g.store.d.car=cars[n%trip.size()]
		g.store.d.mode=["race","drift"][n%trip.size()%2]
		g.store.d.sky={"how":"manual","sky":skies[n%trip.size()%skies.size()],"hour":n%trip.size()%5,"season":n%trip.size()%4}
		var t=Time.get_ticks_msec()
		g.load_track()
		g.to_grid()
		if L.track.data.id!=Tracks.LIST[i].id:stale+=1
		t=Time.get_ticks_msec()-t
		if t>slowest[0]:slowest=[t,Tracks.LIST[i].id]
		for k in 480:
			g.hud.fingers={"gas":"gas"} if g.mode=="drive" else {}
			g._physics_process(1./120.)
			if k%60==0:
				g._process(.1)
				await process_frame
		g.to_menu()
		for k in 6:await process_frame
		marks.append([OS.get_static_memory_usage()/1048576.,Performance.get_monitor(Performance.OBJECT_COUNT),Performance.get_monitor(Performance.OBJECT_NODE_COUNT),Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT),Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)])
		most=maxf(most,marks[-1][0])
		print("%-14s %5d ms  %4d MB  nesne %d  düğüm %d  sahipsiz %d  kaynak %d"%([Tracks.LIST[i].id,t]+marks[-1]))
	var n=trip.size()
	var grow=marks[n+1][0]-marks[1][0]
	var nodes=marks[n+1][2]-marks[1][2]
	var lost=marks[n+1][3]-marks[1][3]
	var bad=int(grow>25.)+int(absf(nodes)>6)+int(lost>20)+stale
	print("%d pist gezildi: bellek %+.1f MB, düğüm %+d, sahipsiz %+d, en çok %d MB, en yavaş açılış %s %d ms"%[n,grow,nodes,lost,most,slowest[1],slowest[0]])
	print("%d hata"%bad)
	DirAccess.remove_absolute(g.store.path)
	quit(bad)
