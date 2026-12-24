extends SceneTree
# Hızlı sağlama: pist biçimleri, puan, kayıt, garaj ve dokunuşla baştan sona akış.
#   godot --headless --path . --script tests/check.gd
var g
var bad:=0
func ok(what:String,good:bool,more:=""):
	if not good:bad+=1
	print(("  tamam  " if good else "  HATA   ")+what+("  "+more if more!="" else ""))
func _init():run()

func tap(p:Vector2,i:=0):
	for down in [true,false]:
		var e=InputEventScreenTouch.new()
		e.index=i
		e.position=p
		e.pressed=down
		g.hud._input(e)

func button(id:String)->bool:
	await process_frame
	await process_frame
	for h in g.hud.hot:
		if h[1]==id:
			tap(h[0].get_center())
			return true
	return false

func until(what:Callable,most:float)->bool:
	var t=Time.get_ticks_msec()
	while not what.call():
		if Time.get_ticks_msec()-t>most*1000.:return false
		await process_frame
	return true

func run():
	print("Pistler")
	var L=load("res://world/land.gd")
	for d in load("res://race/tracks.gd").LIST:
		var t=load("res://race/track.gd").new()
		t.build(d)
		var tight=1e9
		for b in t.bend:tight=minf(tight,1./maxf(absf(b),.0001))
		var wrong=0
		for k in 200:
			var along=t.length*k/200.
			var off=lerpf(-d.wall,d.wall,fmod(k*.37,1.))
			var s=t.seek(t.place(along,off))
			if absf(s[7]-off)>.25 or absf(wrapf(s[3]-along,-t.length*.5,t.length*.5))>1.:wrong+=1
		ok(d.id,tight>d.wall+3.2 and wrong==0 and d.stars[0]<d.stars[1] and d.stars[1]<d.stars[2],"%d m, en dar viraj %.0f m"%[t.length,tight])
	# Hiçbir pist ötekinin kopyası değil: dönüş dizileri yüz parçada karşılaştırılır.
	var turns=[]
	for d in load("res://race/tracks.gd").LIST:
		var t=load("res://race/track.gd").new()
		t.build(d)
		var row=[]
		for k in 100:row.append(wrapf(t.heading(t.length*(k+1)/100.).angle()-t.heading(t.length*k/100.).angle(),-PI,PI))
		turns.append(row)
	var twins=0
	for i in turns.size():
		for j in i:
			for way in [1,-1]:
				for from in 100:
					var off=0.
					for k in 100:off+=absf(turns[i][k]-way*turns[j][(from+way*k+200)%100])
					twins+=int(off<4.)
	ok("pistler birbirine benzemez",twins==0)
	print("Puan")
	var score=load("res://race/score.gd").new()
	var sim=load("res://drive/handling.gd").new()
	sim.v=Vector2(0.,-15.)
	sim.slide=1.
	sim.angle=.6
	for i in 240:score.tick(1./120.,sim,3.)
	ok("yan giderken birikir",absf(score.chain-2.*15.*rad_to_deg(.6)*.42)<6. and score.times>1.6 and score.total==0,"%d x%.1f"%[score.chain,score.times])
	sim.slide=0.
	for i in 200:score.tick(1./120.,sim,3.)
	var had=score.total
	ok("zincir kasaya girer",had==730 and score.chain==0.,str(had))
	sim.slide=1.
	for i in 120:score.tick(1./120.,sim,3.)
	sim.hit=8.
	score.tick(1./120.,sim,3.)
	ok("sert çarpma zinciri siler",score.chain==0. and score.total==had)
	print("Kayıt")
	var Store=load("res://store.gd")
	var path="user://check%d.json"%OS.get_process_id()
	var s=Store.new(path)
	s.d.cars.append("van")
	s.d.laps.ashford=41.5
	s.d.ups.coupe=[1,2,0]
	s.money(250)
	var r=Store.new(path)
	r.load_()
	ok("geri okunur",r.d.money==1750 and "van" in r.d.cars and r.d.laps.ashford==41.5 and r.ups("coupe")==[1,2,0])
	var f=FileAccess.open(path,FileAccess.WRITE)
	f.store_string("{yarım")
	f.close()
	r=Store.new(path)
	r.load_()
	ok("bozuk kayıt oyunu durdurmaz",r.d.money==1500)
	DirAccess.remove_absolute(path)
	print("Akış")
	g=load("res://main.tscn").instantiate()
	g.store=Store.new(path)
	g.store.d.money=5000
	g.store.keep()
	root.size=Vector2i(896,414)
	root.add_child(g)
	ok("ana menü açılır",await until(func():return g.me!=null and g.mode=="menu" and g.page=="home",20.))
	ok("arkada yarış döner",await until(func():return g.me!=null and g.me.sim.v.length()>4.,6.))
	await button("garage")
	ok("garaj",await until(func():return g.mode=="garage",3.))
	await button("up0")
	ok("motor yükseltilir",g.store.ups("coupe")[0]==1 and g.store.d.money==4300,str(g.store.d.money))
	# Oklarla bütün katalog dolaşılır; her birinin gövdesi, rengi ve motor sesi takılır.
	var all=preload("res://race/shop.gd").CARS
	var seen={}
	for i in all.size():
		await button("next")
		seen[g.show]=1
		g.engine_audio.become(g.show)
		g.engine_audio.tick(.02,g.me.sim,1.,false)
		if g.me.car.kind!=g.show or g.me.sim.kind!=g.show:break
	ok("oklar bütün arabaları gezer",seen.size()==all.size() and g.show=="coupe",str(seen.size()))
	await button("last")
	ok("en sondaki araba",g.show==all[-1].id)
	while g.show!="pickup":
		if not await button("last"):break
	await button("buy")
	ok("kamyonet alınır","pickup" in g.store.d.cars and g.store.d.car=="pickup" and g.store.d.money==300)
	await button("paint3")
	ok("boyanır",int(g.store.d.paint.pickup)==3)
	await until(func():return g.veil<=0.,2.)
	await button("menu")
	await until(func():return g.mode=="menu" and g.veil<=0.,3.)
	await button("play_drift")
	ok("ana menüden pist seçimine",g.page=="tracks" and g.mode=="menu" and g.store.d.mode=="drift")
	await button("home")
	ok("geri, ana menü",g.page=="home" and g.mode=="menu")
	await button("settings")
	await button("menu")
	ok("ayarlardan ana menüye",g.page=="home" and g.mode=="menu")
	await button("play_race")
	var from=g.hud.sheet
	for i in g.hud.sheets():await button("sheet1")
	ok("sayfalar döner",from==g.hud.sheet and g.hud.sheets()*4>=load("res://race/tracks.gd").LIST.size())
	await button("track2")
	ok("pist değişir",await until(func():return g.track_data().id=="blackmoor" and g.built==2 and g.mode=="menu" and g.veil<=0.,20.))
	await button("skies")
	await button("sky_rain")
	ok("hava elle seçilir",g.page=="sky" and g.store.d.sky.how=="manual" and g.sky.recipe.sky=="rain" and g.sky.weather.rain>.2 and await until(func():return g.lamps.dim and g.fall.busy(),2.))
	await button("hour_4")
	await button("season_1")
	ok("saat ve mevsim",g.sky.climate.hour()>22. and g.sky.climate.season()==1)
	await button("sky_snow")
	ok("kar kışını getirir",g.sky.climate.season()==2 and await until(func():return g.me.sim.snow.size()==1 and g.me.sim.snow[0]>6.,2.))
	await button("how_track")
	ok("piste özel",g.sky.recipe.sky in g.track_data().home.skies)
	await button("sky_rain")
	await button("to_tracks")
	await button("mode_race")
	await button("go")
	ok("yarış aynı havada",await until(func():return g.mode=="grid",3.) and g.sky.recipe.sky=="rain")
	ok("başlangıç",await until(func():return g.mode=="grid",3.) and g.racers.size()==4 and g.me.kind=="pickup")
	ok("yeşil ışık",await until(func():return g.mode=="drive",6.))
	# İki parmak: gaz ve direksiyon.
	var pos=g.hud.positions()
	for k in [[0,"gas"],[1,"right"]]:
		var e=InputEventScreenTouch.new()
		e.index=k[0]
		e.position=pos[k[1]]
		e.pressed=true
		g.hud._input(e)
	ok("gaz ve direksiyon birlikte",await until(func():return g.me.sim.v.length()>3. and g.me.sim.steering>.5,4.))
	await button("pause")
	ok("durur",g.mode=="pause")
	var still=g.me.sim.p
	for i in 10:await physics_frame
	ok("dururken kıpırdamaz",g.me.sim.p==still)
	await button("resume")
	ok("sürer",g.mode=="drive")
	g.me.travel=g.L.track.length*3.+1.
	g.me.lap=2
	g.me.laps=[50.,49.]
	var money=g.store.d.money
	ok("bitiş",await until(func():return g.mode=="end",3.),g.result.get("title",""))
	ok("para gelir, rekor yazılır",g.store.d.money>money and g.store.d.laps.has(g.Skies.record(g.track_data(),g.sky.recipe)))
	var before=Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
	for i in 3:
		await button("again")
		await until(func():return g.mode=="grid" and g.veil<=0.,4.)
		g.mode="end"
	ok("tekrarlar birikmez",Performance.get_monitor(Performance.OBJECT_NODE_COUNT)<=before+20,"%d -> %d düğüm"%[before,Performance.get_monitor(Performance.OBJECT_NODE_COUNT)])
	DirAccess.remove_absolute(path)
	print("%d hata"%bad)
	quit(bad)
