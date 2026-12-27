extends SceneTree
# Hızlı sağlama: pist biçimleri, puan, kayıt, garaj ve dokunuşla baştan sona akış.
#   godot --headless --path . --script tests/check.gd
var g
var bad:=0
const Kit=preload("res://cars/kit.gd")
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
	var reach={}
	var L=load("res://world/land.gd")
	for d in load("res://race/tracks.gd").LIST:
		var t=load("res://race/track.gd").new()
		t.build(d)
		var tight=1e9
		for b in t.bend:tight=minf(tight,1./maxf(absf(b),.0001))
		var wrong=0
		for k in 200:
			var along=t.first+t.length*(k+.5)/200.
			t.deck=t.on_deck(along)
			var off=lerpf(-d.wall,d.wall,fmod(k*.37,1.))
			var s=t.seek(t.place(along,off))
			if absf(s[7]-off)>.25 or absf(wrapf(s[3]-along,-t.length*.5,t.length*.5))>1.:wrong+=1
		reach[d.need]=reach.get(d.need,0)+1
		ok(d.id,tight>d.wall+3.2 and wrong==0 and d.stars[0]<d.stars[1] and d.stars[1]<d.stars[2],"%d m, en dar viraj %.0f m"%[t.length,tight])
	# Hiçbir pist ötekinin kopyası değil: dönüş dizileri yüz parçada karşılaştırılır.
	var turns=[]
	for d in load("res://race/tracks.gd").LIST:
		var t=load("res://race/track.gd").new()
		t.build(d)
		var row=[]
		for k in 100:row.append(wrapf(t.heading(t.first+t.length*(k+1)/100.).angle()-t.heading(t.first+t.length*k/100.).angle(),-PI,PI))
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
	# Her pist, daha önce açılanların her birinden iki yıldızla açılabilir; ilk dördü baştan açık.
	var before_=0
	var steps=reach.keys()
	steps.sort()
	var stuck=steps[0]!=0 or reach[0]<4
	for n in steps:
		if n>before_*2:stuck=true
		before_+=reach[n]
	ok("yıldızlarla hepsi açılır",not stuck,str(steps))
	ok("her pistin çevresi var",load("res://race/tracks.gd").LIST.all(func(d):return load("res://race/tracks.gd").PLACES.any(func(e):return e[0]==d.place)))
	print("Arabalar")
	var Shop=load("res://race/shop.gd")
	var Thumbs=load("res://tests/thumbs.gd")
	var stamp=JSON.parse_string(FileAccess.get_file_as_string("res://art/cars/stamp.json"))
	var old=Shop.CARS.filter(func(c):return not ResourceLoader.exists("res://art/cars/%s.png"%c.id) or int(stamp.get(c.id,0))!=Thumbs.mark(c.id)).map(func(c):return c.id)
	ok("galeri resimleri güncel",old.is_empty(),str(old))
	# Belirgin biçimde hızlı olan araba daha ucuz olamaz.
	var odd=[]
	for a in Shop.CARS:
		for b in Shop.CARS:
			if a.price>0 and b.price>0 and Shop.pace(a.id)>Shop.pace(b.id)+.06 and a.price<=b.price:odd.append([a.id,b.id])
	ok("fiyatlar hızla uyumlu",odd.is_empty(),str(odd))
	ok("parça fiyatı arabayla artar",Shop.cost("motor",1,"coupe")==700 and Shop.cost("motor",1,"sturm")>2000)
	print("Puan")
	var score=load("res://race/score.gd").new()
	var sim=load("res://drive/handling.gd").new()
	sim.v=Vector2(0.,-15.)
	sim.slide=1.
	sim.angle=.6
	for i in 240:score.tick(1./120.,sim,3.)
	ok("yan giderken birikir",absf(score.chain-2.*15.*rad_to_deg(.6)*.2)<3. and score.times>1.2 and score.total==0,"%d x%.1f"%[score.chain,score.times])
	sim.slide=0.
	for i in 200:score.tick(1./120.,sim,3.)
	var had=score.total
	ok("zincir kasaya girer",had==290 and score.chain==0.,str(had))
	sim.slide=1.
	for i in 120:score.tick(1./120.,sim,3.)
	sim.hit=8.
	score.tick(1./120.,sim,3.)
	ok("sert çarpma zincirin yarısını siler",score.chain==0. and score.total==had+60,str(score.total))
	sim.hit=0.
	for i in 240:score.tick(1./120.,sim,3.)
	had=score.total
	ok("tur bitince kasaya girer",score.passed(1)==290 and score.total==had+290 and score.passed(1)==0)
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
	ok("geri okunur",r.d.money==1750 and "van" in r.d.cars and r.d.laps.ashford==41.5 and r.d.ups.is_empty() and Kit.read(r.full("coupe"))=={"motor":1,"grip":2} and r.owns("coupe","grip",1) and not r.owns("coupe","grip",3))
	var f=FileAccess.open(path,FileAccess.WRITE)
	f.store_string("{yarım")
	f.close()
	r=Store.new(path)
	r.load_()
	ok("bozuk kayıt oyunu durdurmaz",r.d.money==1500)
	f=FileAccess.open(path,FileAccess.WRITE)
	f.store_string('{"money":900,"pixel":false,"sound":false,"view":"x","hud":{"level":2}}')
	f.close()
	r=Store.new(path)
	r.load_()
	ok("eski kayıt açılır",r.d.money==900 and not r.d.sound and r.d.view==0 and r.d.hud.level==2 and r.d.hud.scale==1. and not r.d.has("pixel"))
	# Yıldızlar ve kilitler.
	var T=load("res://race/tracks.gd")
	s=Store.new(path)
	ok("başta dört pist açık",s.stars()==0 and s.open_all()==[0,1,2,3])
	s.d.places={"ashford":1,"holloway":4}
	s.d.stars={"holloway":1}
	ok("dört yıldız beşinciyi açar",s.stars()==4 and s.open(T.index("crosswind")) and not s.open(T.index("irongate")))
	s.d.laps={"midland:wet":60.}
	ok("sürülmüş pist kapanmaz",s.open(T.index("midland")))
	s.d.laps={}
	s.d.track=T.index("midland")
	s.keep()
	r=Store.new(path)
	r.load_()
	ok("kilitli pistte açılmaz",r.d.track==0)
	# "Her şey açık" yalnız deneme derlemesinde işler.
	s.d.all=true
	s.d.car="sturm"
	s.keep()
	r=Store.new(path)
	r.load_()
	ok("mağaza sürümünde kilitler durur",not r.tester and not r.everything() and r.d.car=="coupe" and r.d.track==0 and r.open_all().size()==5 and not r.has("sturm"))
	s.tester=true
	s.keep()
	r=Store.new(path)
	r.tester=true
	r.load_()
	ok("deneme sürümünde hepsi açık",r.d.car=="sturm" and r.d.track==T.index("midland") and r.open_all().size()==T.LIST.size() and r.has("tempesta") and not "sturm" in r.d.cars)
	r.d.all=false
	r.settle()
	ok("düğme kapanınca kilitler döner",r.d.car=="coupe" and r.d.track==0)
	DirAccess.remove_absolute(path)
	print("Akış")
	g=load("res://main.tscn").instantiate()
	g.store=Store.new(path)
	g.store.d.money=5000
	g.store.keep()
	root.size=Vector2i(896,414)
	root.add_child(g)
	ok("ana menü açılır",await until(func():return g.me!=null and g.mode=="menu" and g.page=="home",20.))
	# Görüntüsüzken pencere kare olur; ekran telefonunki kadar olsun.
	g.hud.set_anchors_preset(Control.PRESET_TOP_LEFT)
	g.hud.size=Vector2(896.,414.)
	ok("arkada yarış döner",await until(func():return g.me!=null and g.me.sim.v.length()>4.,6.))
	await button("garage")
	ok("garaj",await until(func():return g.mode=="garage",3.))
	await button("g_page_parts")
	await button("g_tab_motor")
	await button("g_opt_1")
	ok("alınmadan denenir",g.garage.trial=={"motor":1} and Kit.read(g.me.kind)=={"motor":1} and g.store.full("coupe")=="coupe" and g.store.d.money==5000)
	await button("g_undo")
	ok("eskisine döner",g.garage.trial.is_empty() and g.me.kind=="coupe")
	await button("g_opt_1")
	await button("g_buy")
	ok("motor yükseltilir",Kit.read(g.store.full("coupe"))=={"motor":1} and g.store.d.money==4300,str(g.store.d.money))
	await button("g_opt_2")
	await button("g_back")
	ok("alınmayan parça sayfadan çıkınca sökülür",g.garage.page=="main" and Kit.read(g.me.kind)=={"motor":1})
	# Oklarla bütün katalog dolaşılır; her birinin gövdesi, rengi ve motor sesi takılır.
	var all=preload("res://race/shop.gd").CARS
	var seen={}
	for i in all.size():
		await button("next")
		seen[g.show]=1
		g.engine_audio.become(g.show)
		g.engine_audio.tick(.02,g.me.sim,1.,false)
		if Kit.base(g.me.car.kind)!=g.show or Kit.base(g.me.sim.kind)!=g.show:break
	ok("oklar bütün arabaları gezer",seen.size()==all.size() and g.show=="coupe",str(seen.size()))
	# Aynı aileden iki motor aynı sesi çıkarmaz.
	var same=[]
	var Makes=Shop.Makes
	for i in all.size():
		for j in i:
			var x=Makes.kind(all[i].id)
			var y=Makes.kind(all[j].id)
			if not x.has("engine") or x.engine!=y.get("engine",""):continue
			var far=absf(x.voice.tune-y.voice.tune)*40.
			for k in 4:far+=absf(x.voice.eq[k]-y.voice.eq[k])
			if far<4.:same.append(x.name+"="+y.name)
	ok("her arabanın sesi kendine özgü",same.is_empty(),str(same))
	var quiet=[]
	for e in Makes.Engines.FAMILIES:if not g.engine_audio.FAMILIES.has(e):quiet.append(e)
	ok("her motor ailesinin sesi var",quiet.is_empty(),str(quiet))
	await button("last")
	ok("en sondaki araba",g.show==all[-1].id)
	for k in all.size():
		if g.show=="pickup":break
		await button("last")
	await button("g_try")
	ok("almadan denenir",await until(func():return g.mode=="grid" and g.veil<=0.,4.) and g.me.kind=="pickup" and g.play=="free" and g.store.d.car=="coupe" and g.racers.size()==1)
	await until(func():return g.mode=="drive",6.)
	await button("pause")
	await button("garage")
	ok("denemeden garaja",await until(func():return g.mode=="garage" and g.veil<=0.,4.) and g.show=="pickup" and g.trying=="" and not "pickup" in g.store.d.cars)
	await button("all_cars")
	await button("class_classic")
	await button("car_heron")
	ok("galeriden seçilir",g.page=="car" and g.show=="heron" and g.me.car.kind=="heron")
	await button("next")
	ok("oklar süzgece uyar",g.show!="heron" and Shop.car(g.show)["class"]=="classic",g.show)
	await button("all_cars")
	await button("class_")
	# Parmakla kaydırma: kayarken karta basılmış sayılmaz.
	for k in 3:await process_frame
	var shelf=g.hud.panes.cars
	var from_=shelf.position+Vector2(90.,170.)
	for k in 12:
		var e=InputEventScreenTouch.new() if k in [0,11] else InputEventScreenDrag.new()
		e.index=0
		e.position=from_-Vector2(0.,k*9.)
		if k in [0,11]:e.pressed=k==0
		g.hud._input(e)
		await process_frame
	ok("liste kayar",shelf.at>50. and g.page=="cars" and g.show!="pickup","%d / %d nokta"%[shelf.at,shelf.most])
	shelf.speed=0.
	shelf.at=0.
	# Ucuz arabalar çoğaldıkça kamyonet aşağı kayar: görünene kadar indir.
	for k in 30:
		for j in 2:await process_frame
		if g.hud.hot.any(func(h):return h[1]=="car_pickup"):break
		shelf.at=minf(shelf.at+60.,shelf.most)
	await button("car_pickup")
	await button("buy")
	ok("kamyonet alınır","pickup" in g.store.d.cars and g.store.d.car=="pickup" and g.store.d.money==300)
	await button("g_page_paint")
	await button("g_colour_3")
	ok("boyanır",int(g.store.d.paint.pickup)==3)
	await until(func():return g.veil<=0.,2.)
	await button("g_back")
	await button("g_back")
	await until(func():return g.mode=="menu" and g.veil<=0.,3.)
	await button("play_drift")
	ok("ana menüden pist seçimine",g.page=="tracks" and g.mode=="menu" and g.store.d.mode=="drift")
	await button("home")
	ok("geri, ana menü",g.page=="home" and g.mode=="menu")
	await button("settings")
	for k in 3:await process_frame
	ok("düğme mağaza sürümünde görünmez",not g.hud.hot.any(func(h):return h[1] in ["set_all","survey"]))
	print("Ekran düzeni")
	await button("hud_open")
	await process_frame
	var touch=func(p:Vector2,down:bool):
		var e=InputEventScreenTouch.new()
		e.index=0
		e.position=p
		e.pressed=down
		g.hud._input(e)
	var from=g.hud.dial.rect("brake").get_center()
	touch.call(from,true)
	var drag=InputEventScreenDrag.new()
	drag.index=0
	drag.position=from+Vector2(-60.,-40.)
	g.hud._input(drag)
	touch.call(drag.position,false)
	ok("parça sürüklenir",g.hud.dial.rect("brake").get_center().distance_to(from+Vector2(-60.,-40.))<3. and g.hud.layout.chosen=="brake")
	await button("hud_large")
	ok("büyür",is_equal_approx(g.hud.dial.rect("brake").size.x,77.))
	await button("hud_next")
	ok("başlık sıradakini seçer",g.hud.layout.chosen!="brake")
	g.hud.layout.chosen="brake"
	await button("hud_hide")
	ok("sürüş düğmesi gizlenmez",g.hud.dial.shown("brake"))
	g.hud.layout.chosen="map"
	await button("hud_hide")
	ok("harita gizlenir",not g.hud.dial.shown("map"))
	touch.call(Vector2(448.,30.),true)
	drag.position=Vector2(448.,-900.)
	g.hud._input(drag)
	touch.call(drag.position,false)
	ok("ekrandan çıkmaz",Rect2(Vector2.ZERO,g.hud.size).encloses(g.hud.dial.rect("angle")))
	var again=load("res://store.gd").new(g.store.path)
	again.load_()
	ok("düzen kalıcı",int(again.d.hud.move.map[3])==1 and is_equal_approx(again.d.hud.move.brake[2],1.1),str(again.d.hud.move))
	await button("hud_reset")
	await button("hud_level")
	ok("sıfırlanır, ayrıntı değişir",g.store.d.hud.move.is_empty() and g.hud.dial.level()==2)
	await button("hud_level")
	await button("hud_level")
	await button("hud_close")
	ok("ayarlara döner",not g.hud.layout.on and g.mode=="settings" and g.score.total==0 and g.hud.dial.level()==1)
	await button("menu")
	ok("ayarlardan ana menüye",g.page=="home" and g.mode=="menu")
	await button("play_race")
	await button("env_harbour")
	for k in 3:await process_frame
	ok("süzgeç",g.hud.track_row().all(func(i):return load("res://race/tracks.gd").LIST[i].place=="harbour") and g.hud.track_row().size()==load("res://race/tracks.gd").LIST.filter(func(d):return d.place=="harbour").size() and not g.hud.hot.any(func(h):return h[1]=="track0"))
	await button("env_")
	await button("track6")
	ok("kilitli pist açılmaz",g.store.d.track==0 and g.hud.toast[1]>0.,g.hud.toast[0])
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
	var tips=g.ask_tyres()
	ok("hava ve lastik ekranı",g.page=="prep" and g.mode=="menu" and tips.slots.size()==g.track_data().laps+1 and tips.tyres.size()==6,str(tips.slots.map(func(s):return s[1]+"/"+s[2]))+" öneri "+g.hud.prep.NAMES[tips.best])
	ok("yağmurda yağmur lastiği önerilir",tips.best==3)
	g.store.d.money=6000
	await button("tyre_3")
	ok("alınmamış lastik takılmaz",g.hud.prep.picked==3 and g.hud.prep.fitted()==0)
	await button("tyre_buy")
	ok("lastik alınır ve takılır",g.hud.prep.fitted()==3 and g.store.owns(g.store.d.car,"tyre",3) and g.store.d.money<6000,"%d kaldı"%g.store.d.money)
	await button("tyre_0")
	await button("tyre_3")
	ok("sahip olunan lastik hemen değişir",g.hud.prep.fitted()==3 and g.hud.prep.picked<0)
	await button("start")
	ok("yarış aynı havada",await until(func():return g.mode=="grid",3.) and g.sky.recipe.sky=="rain")
	ok("başlangıç",await until(func():return g.mode=="grid",3.) and g.racers.size()==4 and g.Shop.Kit.base(g.me.kind)=="pickup" and g.Shop.Kit.read(g.me.kind).tyre==3 and g.me.sim.rain>.5)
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
	ok("ıslak yolda zemin göstergesi",g.hud.dial.shown("road") and g.hud.dial.road_row.size()==13 and g.hud.dial.road_row.any(func(k):return k!=0),str(g.hud.dial.road_row))
	await button("pause")
	ok("durur",g.mode=="pause")
	var still=g.me.sim.p
	for i in 10:await physics_frame
	ok("dururken kıpırdamaz",g.me.sim.p==still)
	await button("resume")
	ok("sürer",g.mode=="drive")
	for k in [1,2,3,0]:
		await button("view")
		await until(func():return g.view.kind==k,1.)
		var flat=g.camera.projection==Camera3D.PROJECTION_ORTHOGONAL
		ok("kamera: "+g.View.NAMES[k],g.view.kind==k and flat==(k!=2) and g.mode=="drive" and g.store.d.view==k)
	g.me.travel=g.L.track.length*3.+1.
	g.me.lap=2
	g.me.laps=[50.,49.]
	var money=g.store.d.money
	ok("bitiş",await until(func():return g.mode=="end",3.),g.result.get("title",""))
	ok("yıldız ödülü",g.result.fresh==4-g.me.place and g.result.gift>=0 and g.result.has("opened"),str(g.result.fresh))
	ok("para gelir, rekor yazılır",g.store.d.money>money and g.store.d.laps.has(g.Skies.record(g.track_data(),g.sky.recipe)))
	var before=Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
	for i in 3:
		await button("again")
		await until(func():return g.mode=="grid" and g.veil<=0.,4.)
		g.mode="end"
	ok("tekrarlar birikmez",Performance.get_monitor(Performance.OBJECT_NODE_COUNT)<=before+20,"%d -> %d düğüm"%[before,Performance.get_monitor(Performance.OBJECT_NODE_COUNT)])
	print("Birlikte oynamak")
	g.net.port=30000+OS.get_process_id()%20000
	g.net.only=PackedStringArray(["127.0.0.9"])
	await button("menu")
	await until(func():return g.mode=="menu" and g.veil<=0.,4.)
	g.turn_to("home")
	await button("net_open")
	ok("oda aranır",g.net.role=="seek" and g.page=="net")
	await button("net_make")
	ok("oda kurulur",g.net.role=="host" and g.page=="room" and g.net.people.size()==1)
	await button("net_tracks")
	await button("mode_race")
	await button("go")
	ok("pist seçip odaya dönülür",g.page=="room" and g.store.d.mode=="race")
	await button("net_begin")
	ok("botlarla dizilir",await until(func():return g.mode=="grid",8.) and g.racers.size()==4 and g.net.racing)
	ok("ortak saatle başlar",await until(func():return g.mode=="drive",8.))
	await button("pause")
	ok("oyun durmaz",g.mode=="drive" and g.leaf)
	await button("menu")
	ok("odaya döner",await until(func():return g.mode=="menu" and g.page=="room" and not g.net.racing,5.))
	await until(func():return g.veil<=0.,2.)
	await button("net_leave")
	ok("odadan çıkar",await until(func():return g.page=="net" and g.net.role=="seek" and g.store.lent.is_empty(),5.))
	await until(func():return g.veil<=0.,2.)
	await button("net_close")
	ok("arama durur",g.net.role=="" and g.page=="home")
	ok("bozuk oda bilgisi",g.net.clean("  Ay\nşe\u202e çok uzun bir ad")=="Ayşe çok uzu" and g.net.whole(NAN,1,4)==1 and g.net.weather({"sky":5,"season":99}).season==3)
	DirAccess.remove_absolute(path)
	print("%d hata"%bad)
	quit(bad)
