extends Node3D
# Drift yarışının tamamı: pist, arabalar, kamera, ışık, piksel görüntü ve kipler.
#   menu     kamera bir virajda durur, arabalar aralıklarla yarışarak geçer; page: home ana menü, tracks pist seçimi
#   garage  araba start çizgisinde döner
#   grid     geri sayım                    drive   yarış, drift puanı ya da serbest
const Circuit=preload("res://race/circuit.gd")
const Racer=preload("res://race/racer.gd")
const Track=preload("res://race/track.gd")
const Tracks=preload("res://race/tracks.gd")
const Shop=preload("res://race/shop.gd")
const Skies=preload("res://race/sky.gd")
const Score=preload("res://race/score.gd")
const Crust=preload("res://race/skin.gd")
const Tyres=preload("res://race/tyres.gd")
const Cloud=preload("res://drive/cloud.gd")
const Lamps=preload("res://drive/lamps.gd")
const L=preload("res://world/land.gd")
const Hud=preload("res://ui/hud.gd")
const Net=preload("res://race/net.gd")
const Far=preload("res://race/far.gd")
const Tones=preload("res://ui/tones.gd")
const View=preload("res://race/view.gd")
const BACK:=53.
const PITCH:=View.TILT[0]
const NAMES:=["Mara Voss","Dex Harlan","Ilse Kovac","Bram Teller","Nora Finch","Cal Rowe","Ivo Lund","Tess Marlow","Jude Sorel"]
const FACES:=[Color("c8392b"),Color("35617b"),Color("e0a32e"),Color("3f7d5a"),Color("d96f2c"),Color("7fb8c2"),Color("6d4a86")]
var store=preload("res://store.gd").new()
var net=Net.new()
# Odada oyun durmaz: duraklatma menüsü yarışın üstünde açılır.
var leaf:=false
var mode:="menu"
var page:="home"
# Garajdan dönülecek sayfa.
var page_was:="home"
# Sürülen kip: race, drift, free.
var play:="race"
var circuit=null
var racers:=[]
var order:=[]
var me=null
var score=Score.new()
var shapes:={}
var camera:=Camera3D.new()
var light:=DirectionalLight3D.new()
var pixel:=ColorRect.new()
# Piksel süzgeci hep açıktır; yalnız galeri resimleri çekilirken kapanır (tests/thumbs.gd).
var sharp:=false
var view:=View.new()
var survey:=preload("res://race/survey.gd").new()
var layer:=CanvasLayer.new()
var hud=Hud.new()
var garage:=preload("res://race/garage.gd").new()
var cloud=null
var lamps=Lamps.new()
# Hava (race/sky.gd), ışığı ve sesi (race/day.gd), yağanlar (ui/fall.gd).
var sky=Skies.new()
var skin=Crust.new()
var day=preload("res://race/day.gd").new()
var fall=preload("res://ui/fall.gd").new()
var meter=preload("res://drive/meter.gd").new()
var sky_steps:=0
var engine_audio=preload("res://drive/engine_audio.gd").new()
var fx=preload("res://drive/effects.gd").new()
var tones=Tones.new()
var paint_:=ShaderMaterial.new()
var count:=0.
var go:=0.
var veil:=0.
var veil_to:=0.
var next:=Callable()
var result:={}
var show:="coupe"
# Satın almadan denenen araba; boşsa oyuncunun kendi arabası sürülür.
var trying:=""
var trying_paint=null
var astray:=false
var idle:=0.
var wrong:=0.
var shake:=0.
var clock:=0.
var eye_from:=Vector3.ZERO
var eye_to:=Vector3.ZERO
var aim:=Vector3.ZERO
var over:=0.
var rivals_on:=true
var built:=-1

class EyeRecorder extends Node:
	var game
	func _physics_process(_dt):game.record_eye()

func _ready():
	store.load_()
	light.shadow_enabled=true
	light.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
	light.shadow_bias=.035
	light.shadow_normal_bias=.72
	light.shadow_blur=.76
	# Yönü kareler arasında değişir (race/day.gd).
	light.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(light)
	camera.size=30.
	camera.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(camera)
	camera.make_current()
	var recorder=EyeRecorder.new()
	recorder.game=self
	recorder.process_physics_priority=1000
	add_child(recorder)
	pixel.material=ShaderMaterial.new()
	pixel.material.shader=preload("res://drive/pixel.gdshader")
	pixel.material.set_shader_parameter("palette",preload("res://art/palette_lut.png"))
	pixel.material.set_shader_parameter("lines",286.)
	pixel.set_anchors_preset(Control.PRESET_FULL_RECT)
	pixel.mouse_filter=Control.MOUSE_FILTER_IGNORE
	layer.layer=0
	add_child(layer)
	layer.add_child(pixel)
	add_child(day)
	day.setup(self)
	add_child(view)
	view.setup(self)
	var top=CanvasLayer.new()
	top.layer=1
	add_child(top)
	fall.game=self
	top.add_child(fall)
	hud.game=self
	top.add_child(hud)
	add_child(garage)
	garage.setup(self)
	add_child(engine_audio)
	add_child(fx)
	add_child(tones)
	net.game=self
	add_child(net)
	paint_.shader=preload("res://drive/car.gdshader")
	get_window().size_changed.connect(fit_resolution)
	view.settle()
	settle_options()
	veil=1.
	# Bir kare "HAZIRLANIYOR" görünsün.
	await get_tree().process_frame
	await get_tree().process_frame
	load_track()
	to_menu()

func track_data()->Dictionary:return Tracks.LIST[store.d.track]

# Pistin menüdeki çizgisi: [noktalar, kutusu, zorluğu]. İlk görünüşünde çıkarılır.
func shape(i:int)->Array:
	if not shapes.has(i):
		var one=Track.new()
		one.data=Tracks.LIST[i]
		one.trace()
		var line=PackedVector2Array()
		for p in one.pts:
			if line.is_empty() or line[-1].distance_squared_to(p)>9.:line.append(p)
		if not one.open_:line.append(line[0])
		shapes[i]=[line,one.box,Tracks.hardness(one.data,one.pts),one.open_]
	return shapes[i]

func settle_options():
	pixel.visible=not sharp
	if not store.d.sound and engine_audio.is_inside_tree():engine_audio.silence()
	tones.sound=store.d.sound
	tones.play_music(store.d.music)
	fit_resolution()

func fit_resolution():
	var port=get_viewport()
	var size=Vector2(get_window().size)
	var lines=pixel.material.get_shader_parameter("lines")
	if not sharp and size.y>0.:
		port.scaling_3d_scale=clampf((lines+.02)/size.y,.05,1.)
		# Dik izdüşümde ızgara yere bağlıdır; perspektifte uzak çizgiler kenar yumuşatmayla durulur.
		port.msaa_3d=Viewport.MSAA_4X if view.deep() or view.kind==View.ROOM else Viewport.MSAA_DISABLED
	else:
		port.scaling_3d_scale=1.
		port.msaa_3d=Viewport.MSAA_2X
	pixel.material.set_shader_parameter("grid",(size*port.scaling_3d_scale).floor().max(Vector2.ONE))

# --- Pist ve arabalar ---------------------------------------------------------------------
func load_track():
	if built==store.d.track:return
	clear_racers()
	if circuit!=null:
		circuit.queue_free()
		lamps.fed.clear()
	if cloud!=null:cloud.queue_free()
	circuit=Circuit.new()
	circuit.build(track_data())
	add_child(circuit)
	circuit.wide(view.deep())
	cloud=Cloud.new()
	add_child(cloud)
	# Isınma düğümleri bulutla birlikte silinsin diye onun içinde durur.
	cloud.warm(cloud)
	built=store.d.track
	tones.place(track_data().air)
	day.fresh()
	roll_sky()

# --- Hava ---------------------------------------------------------------------------------
# Menüde görünen hava yarışınkidir; menüye her dönüşte yenisi çıkar.
func roll_sky():
	if net.role=="guest" and not net.recipe.is_empty():weather(net.recipe)
	else:weather(Skies.plan(track_data(),store.d.sky,randi()&0x7fffffff))

# Bir tarifi baştan başlatır: hava ve onun yolu (race/skin.gd).
func weather(recipe:Dictionary):
	sky.begin(track_data(),recipe)
	advice={}
	skin=Crust.new()
	skin.lay(circuit.track,track_data(),sky.recipe.seed,sky.look)
	skin.tick(0.,sky.weather,sky.lying,sky.climate.air_at(track_data().chill))
	skin.show(circuit.road)

# Yarış öncesi hava ve lastik ekranının bildikleri (race/tyres.gd); açılınca bir kez hesaplanır.
var advice:={}
func ask_tyres()->Dictionary:
	if advice.get("car","")!=Shop.Kit.base(mine()):
		advice=Tyres.advise(self)
		advice.car=Shop.Kit.base(mine())
	return advice

# Saniyede otuz kez. Çok oyunculuda herkes aynı adımları atar.
func step_sky(dt:float):
	sky_steps+=1
	if sky_steps%4!=0:return
	dt*=4.
	var had=sky.name()
	sky.tick(dt,mode=="drive")
	if had!=sky.name() and mode=="drive":hud.say("Hava değişti: "+sky.name())
	day.thunder()
	skin.tick(dt,sky.weather,sky.lying,sky.climate.air_at(track_data().chill))
	var w=sky.weather
	var pack=me.sim.pack
	if sky.lying<.3:
		if not pack.tiles.is_empty():pack.fill(.0006,dt)
	elif w.snowfall>.02:pack.fill(w.snowfall*(.024+.05*sky.climate.severe)/clampf(sky.lying,3.,30.)*3.,dt)
	var sight=sky.sight()
	var falling={"fall":sky.climate.snow_rate()*sky.climate.snow_share(sky.climate.air_at(track_data().chill)),"air":sky.climate.air_at(track_data().chill),"rain":w.rain,"sun":maxf(0.,sky.climate.sun),"gale":sky.gale.length()}
	for r in racers:
		r.sim.snow=sky.snow
		r.sim.gale=sky.gale
		if r.brain!=null:r.brain.sight=sight
		bare_car(r,dt,falling)
		L.track.deck=false
		if w.hail>.1:
			r.hail_in-=dt*w.hail
			if r.hail_in<=0.:
				r.hail_in=randf_range(1.2,3.4)
				# Ceviz büyüklüğünde bir tane sacda iz bırakır.
				r.car.panels.bash(Vector3(randf_range(-.62,.62),1.32,randf_range(-1.,1.)),randf_range(.012,.035))
				if r==me and mode=="drive" and store.d.sound:fx.play_sound("panel",.07+.08*randf(),randf_range(1.5,2.1))

# Arabanın üstündeki kar: yağarken birikir, hızlanınca savrulur, frende tavandan kayar.
func bare_car(r,dt:float,falling:Dictionary):
	r.level()
	var sim=r.sim
	if r.coat.total()+r.coat.sides<=.001 and falling.fall<=0. and sim.powder<=0.:
		r.was=sim.v
		return
	var along=Vector2.UP.rotated(sim.yaw)
	var push=(sim.v-r.was).dot(along)/dt
	r.was=sim.v
	r.coat.step(dt,dt*24./sky.climate.DAY_SECONDS,falling,sim.v.length(),push if absf(push)<30. else 0.,true,sim.powder)
	if sim.hit>2.:r.coat.jolt(sim.hit*.05)
	r.car.snow(r.coat)
	var high=r.car.Makes.kind(r.car.kind).high[1]
	if r.coat.blown>.012 and randf()<minf(.6,r.coat.blown*9.):
		var from=sim.p-along*randf_range(-.4,1.6)+along.orthogonal()*randf_range(-.7,.7)
		cloud.cast_off(L.xyz(from,high),Vector3(sim.v.x,0.,sim.v.y)*.45,r.coat.blown*20.,1 if randf()<.4 else 0)
	for s in r.coat.slid:
		var from=sim.p+along*(1.3 if s[2]>0. else (-1.6 if s[2]<0. else 0.))
		var way=sim.v+along*s[2]*1.5
		for i in clampi(int(s[1]*.4),1,4):cloud.cast_off(L.xyz(from+along.orthogonal()*randf_range(-.8,.8),high*.8),Vector3(way.x,0.,way.y),s[1],clampi(int(s[1]*.7),2,8))

func clear_racers():
	garage.leave()
	for r in racers:r.leave()
	racers.clear()
	order.clear()
	me=null

func add_racer(name_:String,kind:String,col:Color)->Object:
	var r=Racer.new()
	r.enter(self,null if racers.is_empty() else racers[0],paint_)
	r.name=name_
	r.dress(kind,col)
	r.sim.snow=sky.snow
	if not sky.snow.is_empty() or sky.recipe.get("sky","") in ["snow","blizzard"]:r.car.snowy()
	# Karda aynı izleri paylaşırlar.
	if not racers.is_empty():r.sim.pack=racers[0].sim.pack
	racers.append(r)
	order.append(r)
	return r

# Sürülen arabanın kodu. trying denenen arabadır; o da kurulum taşıyabilir.
func mine()->String:return trying if trying!="" else store.full(store.d.car)

# Motor, lastik ve parçalar arabanın kodundan gelir (cars/kit.gd); deposu yarışçınındır.
func ride_mine(r):r.tank_size=Shop.Makes.kind(mine()).get("tank",1.)

func my_paint(car:String)->Color:
	car=Shop.Kit.base(car)
	return trying_paint if trying!="" and trying_paint!=null else Shop.colour(car,store.paint(car))

func rival(i:int,pick:Array):
	var dice=RandomNumberGenerator.new()
	dice.randomize()
	var kind=pick[2]
	var r=add_racer(pick[0],kind,pick[1])
	r.brain=preload("res://race/brain.gd").new()
	var level=clampf(track_data().skill*.6+.16*i+.1,0.,1.)
	r.brain.setup(dice.randi(),level,[-1.8,1.6,-.2][i%3])
	r.brain.halt=9.*i
	r.set_meta("level",level)
	r.sim.top*=.925+.075*level
	return r

# dressed: hava lastiği isteyen günde rakiplerin bir kısmı onu takar; iyi süren daha çok.
# Oyuncuda o lastik yoksa yalnız en iyisi, o da yarı yarıya: lastiksiz yarış kaybedilmiş sayılmaz.
func cast(dressed:=false)->Array:
	var tyre=ask_tyres().best if dressed else 0
	var fair=int(Shop.Kit.read(mine()).get("tyre",0))==tyre
	var names=NAMES.duplicate()
	var cols=FACES.duplicate()
	names.shuffle()
	cols.shuffle()
	var mine=my_paint(store.d.car)
	cols=cols.filter(func(c):return absf(c.h-mine.h)+absf(c.s-mine.s)+absf(c.v-mine.v)>.25)
	# Rakipler oyuncununkine yakın hızda arabalarla gelir; aynısı iki kez çıkmaz.
	var kinds=Shop.peers(store.d.car if mode!="menu" else "",4)
	var out=[]
	for i in 4:
		var own=Shop.car(kinds[i]).own
		# Yarısı kendi fabrika renginde.
		var col=cols[i%cols.size()] if own=="" or randf()<.4 or absf(Color(own).h-mine.h)+absf(Color(own).s-mine.s)+absf(Color(own).v-mine.v)<.2 else Color(own)
		var kind=kinds[i]
		if tyre>=3 and randf()<((.35+.2*i) if fair else .5*float(i==2)):kind=Shop.Kit.write(kind,{"tyre":tyre})
		out.append([names[i],col,kind])
	return out

func grid_spot(i:int)->Array:return [-3.4-6.5*i-1.6,2.1 if i%2==1 else -2.1]

func to_menu():
	trying=""
	leaf=false
	if page in ["car","cars"]:page=page_was
	if mode!="menu":roll_sky()
	mode="menu"
	clear_racers()
	var pick=cast()
	for i in 4:
		rival(i%3,pick[i]).start(-24.-8.*i,0.)
	me=racers[0]
	rivals_on=true
	fresh()
	line_up()
	for r in racers:r.pose(.01,true)

# Menüde kamera pistin "show" metresinde durur. Dört araba oradan yarışarak geçer, hepsi
# görüntüden çıkınca biraz sonra yeniden yola konur.
# Sıradakilerin öndekine uzaklığı: dördü birden, ikişer ikişer ya da biri kaçarken.
const PACKS:=[[0.,6.5,13.,20.],[0.,6.,24.,30.5],[0.,17.,23.,29.5]]
var gaps:=[]
var slots:=[]
var swap_in:=0.
var quiet:=0.
var passing:=0.
# Görüntüsüz denemelerde pencerenin boyu yoktur.
var screen:=Vector2.ZERO
func show_at()->Vector2:return L.track.place(track_data().show)

# Kenar payı farların ve gölgelerin birden belirmemesi içindir.
func in_view(p:Vector2,edge:=8.)->bool:
	var size=screen if screen!=Vector2.ZERO else Vector2(get_window().size)
	var d=(p-eye_flat()).abs()
	return d.x<over*.5*size.x/maxf(size.y,1.)+edge and d.y<over*.5/sin(-PITCH)+edge

func line_up():
	slots=racers.duplicate()
	slots.shuffle()
	gaps=PACKS.pick_random()
	var from:float=track_data().show-48.
	while in_view(L.track.place(from)):from-=4.
	for k in slots.size():
		var r=slots[k]
		var snow=r.sim.pack
		# Kardaki eski izler kalsın.
		r.sim.pack=preload("res://drive/snowpack.gd").new()
		r.brain.lane=(1.9 if k%2==1 else -1.9)*randf_range(.8,1.2)
		r.brain.wild=randf()<.6
		r.brain.dodge=0.
		r.brain.yank=0.
		r.put(from-gaps[k]*1.25,r.brain.lane)
		r.sim.pack=snow
		r.sim.v=Vector2.UP.rotated(r.sim.yaw)*15.
	swap_in=randf_range(1.,2.)
	quiet=randf_range(.4,2.4)
	passing=0.

func parade(dt:float):
	passing+=dt
	duel(dt)
	for r in racers:
		if in_view(r.sim.p) or r.travel<track_data().show and passing<10.:return
	quiet-=dt
	if quiet<=0.:line_up()

# Herkesin gruptaki sırası bellidir: önde kalan gazı kısar, geride kalan hızlanır. Arada iki
# komşu yer değiştirir, arkadaki öbür yandan geçer.
func duel(dt:float):
	swap_in-=dt
	if swap_in<=0.:
		swap_in=randf_range(1.6,3.2)
		var k=randi()%(slots.size()-1)
		var ahead=slots[k]
		slots[k]=slots[k+1]
		slots[k+1]=ahead
		slots[k].brain.lane=-signf(ahead.brain.lane)*randf_range(1.7,2.4)
	var travels=slots.map(func(r):return r.travel)
	travels.sort()
	# Ortadaki ikisine göre: biri takılsa da grup onu beklemez.
	var lead=(travels[1]+travels[2]+gaps[1]+gaps[2])*.5
	for k in slots.size():
		var r=slots[k]
		var late=lead-gaps[k]-r.travel
		r.sim.engine_up=1.+clampf(late*.035,-.35,.5)
		r.brain.skill=clampf(.6+late*.06,0.,1.5)

func to_garage():
	mode="garage"
	# Garajda hava hep açık, saat pistin saati.
	var fine=Skies.plan(track_data(),{"how":"track"},1)
	fine.merge({"sky":"clear","season":track_data().home.season,"class":"dry"},true)
	weather(fine)
	clear_racers()
	show=Shop.Kit.base(mine())
	trying=""
	trying_paint=null
	if not page in ["car","cars"]:page_was=page
	page="car"
	me=add_racer("SEN",show,my_paint(show))
	rivals_on=false
	garage.enter()
	garage.open(show)
	fresh()

func remove_racer(id:int):
	for r in racers.duplicate():
		if r.id!=id or r.far==null:continue
		racers.erase(r)
		# Bitirenin sonucu listede kalır.
		if not r.done:order.erase(r)
		r.leave()

# Odadaki yarışın dizilişi: benim arabam, ötekiler ve botlar.
func line_net():
	trying=""
	play=store.d.mode
	weather(net.recipe)
	clear_racers()
	rivals_on=true
	var bots=0
	for c in net.line:
		var r
		if c.bot and net.role=="host":
			r=rival(bots,[c.name,c.colour,c.car])
			bots+=1
		else:
			# İstenirse başkalarının plaka yazısı görünmez.
			var ride=c.car
			if c.id!=net.my_id and not store.d.plates:
				var b=Shop.Kit.read(ride)
				b.erase("text")
				ride=Shop.Kit.write(Shop.Kit.base(ride),b)
			r=add_racer(c.name,ride,c.colour)
			if c.id==net.my_id:
				me=r
				ride_mine(r)
			else:r.far=Far.new()
		r.id=c.id
		var g=grid_spot(c.spot)
		r.start(g[0],g[1])
		if sky.weather.snowfall>.1:r.coat.lay(3.5)

func to_grid():
	if net.racing:
		mode="grid"
		line_net()
		ready_up()
		return
	if mode=="garage":roll_sky()
	mode="grid"
	play="free" if trying!="" else store.d.mode
	# Aynı tarif baştan: tekrar aynı havada yapılır.
	weather(sky.recipe)
	clear_racers()
	me=add_racer("SEN",mine(),my_paint(mine()))
	ride_mine(me)
	rivals_on=play=="race"
	if rivals_on:
		var pick=cast(true)
		for i in 3:rival(i,pick[i])
	for i in racers.size():
		# Oyuncu en arkadan başlar.
		var g=grid_spot(3 if i==0 else i-1) if rivals_on else grid_spot(0)
		racers[i].start(g[0],g[1])
		if sky.weather.snowfall>.1:racers[i].coat.lay(3.5)
	ready_up()

func ready_up():
	score.clear()
	score.bonus=me.bonus()
	count=0.
	go=0.
	astray=false
	idle=0.
	wrong=0.
	fresh()

func fresh():
	cloud.clear()
	engine_audio.become(me.kind)
	fx.reset()
	hud.let_go()
	shake=0.
	aim=Vector3(me.sim.p.x,me.sim.springs.y,me.sim.p.y)
	hud.opened=0.
	hud.gates={}
	over=view_size()
	record_eye(true)
	eye_from=eye_to
	rank()

# Karartıp iş yapar, sonra açar.
func fade(what:Callable):
	if next.is_valid():return
	next=what
	veil_to=1.

# --- Emirler ------------------------------------------------------------------------------
func act(id:String):
	tones.click()
	if next.is_valid():return
	if id.begins_with("net_"):
		net_act(id.substr(4))
		return
	# Ölçümden çıkılınca oyuncunun kendi pisti geri gelir.
	if id=="menu" and (survey.on or result.has("survey")) and mode!="settings":
		if survey.on:survey.restore()
		fade(func():
			result={}
			load_track()
			to_menu())
		return
	if net.racing and id in ["menu","again","garage"]:
		net.back_to_room()
		return
	# Odadayken pist ve hava sayfaları odaya döner.
	if net.on() and id in ["go","home"]:
		turn_to("room")
		return
	if id.begins_with("sky_") or id.begins_with("how_") or id.begins_with("hour_") or id.begins_with("season_"):
		var at=id.find("_")
		var what=id.left(at)
		var value=id.substr(at+1)
		if what=="how":store.d.sky.how=value
		else:
			store.d.sky.how="manual"
			store.d.sky[what]=value if what=="sky" else int(value)
		store.keep()
		roll_sky()
	elif id.begins_with("env_"):hud.sift("tracks",id.substr(4))
	elif id.begins_with("class_"):hud.sift("cars",id.substr(6))
	elif id.begins_with("order_"):
		store.d.order=id.substr(6)
		store.keep()
		hud.sift("cars",hud.sifted.cars)
	elif id.begins_with("track"):
		var i=int(id.substr(5))
		if i==store.d.track:return
		if not store.open(i):
			hud.say("%d yıldızda açılır, sende %d var"%[Tracks.LIST[i].need,store.stars()])
			return
		fade(func():
			store.d.track=i
			store.keep()
			load_track()
			to_menu())
	elif id.begins_with("mode_"):
		store.d.mode=id.substr(5)
		store.keep()
	elif id.begins_with("play_"):
		store.d.mode=id.substr(5)
		store.keep()
		turn_to("tracks")
	elif id.begins_with("set_"):
		store.d[id.substr(4)]=not store.d[id.substr(4)]
		store.settle()
		store.keep()
		settle_options()
		hud.gates={}
		hud.kept={}
		# Kilitler geri geldiyse arkadaki pist de değişir.
		if built!=store.d.track:fade(func():
			load_track()
			to_menu())
	elif id=="view":
		store.d.view=(int(store.d.view)+1)%View.NAMES.size()
		store.keep()
		hud.say("Kamera: "+View.NAMES[store.d.view])
	elif id.begins_with("hud_"):hud.layout.act(id.substr(4))
	elif id.begins_with("tyre_"):hud.prep.act(id.substr(5))
	elif id=="next" or id=="last":
		# Galerideki süzgeçle ve sırayla gezilir.
		var row=hud.row()
		show=row[posmod(hud.spot(row)+(1 if id=="next" else -1),row.size())].id
		garage.open(show)
	elif id.begins_with("g_"):garage.act(id.substr(2))
	elif id.begins_with("car_"):
		show=id.substr(4)
		page="car"
		hud.opened=0.
		garage.open(show)
	else:
		match id:
			"go":
				hud.prep.picked=-1
				turn_to("prep")
			"start","again":fade(to_grid)
			"prep":
				hud.prep.picked=-1
				turn_to("prep")
			"to_room":turn_to("room")
			"menu":
				if mode in ["settings"]:
					mode="menu"
					hud.opened=0.
				else:fade(to_menu)
			"garage":fade(to_garage)
			"try":
				trying=garage.code()
				trying_paint=Shop.colour(show,garage.colour)
				fade(to_grid)
			"all_cars":turn_to("cars")
			"one_car":turn_to("car")
			"home":turn_to("home")
			"skies":turn_to("sky")
			"to_tracks":turn_to("tracks")
			"settings":mode="settings"
			"survey":survey.begin(self)
			"pause":pause()
			"resume":
				leaf=false
				mode="drive"
				hud.let_go()
			"back":
				me.back()
				astray=false
				idle=0.
			"buy":
				var c=Shop.car(show)
				if store.d.money>=c.price and not show in store.d.cars:
					store.d.cars.append(show)
					store.d.car=show
					store.money(-c.price)
					tones.coin()
					garage.open(show)
			"use":
				store.d.car=show
				store.keep()

func net_act(id:String):
	if id.begins_with("join_"):
		if not net.join(id.substr(5)):hud.say("Bağlanılamadı")
		return
	match id:
		"open":
			net.seek()
			turn_to("net")
		"close":
			net.leave()
			turn_to("home")
		"make":
			if net.open_room():turn_to("room")
			else:
				hud.say("Oda kurulamadı")
				net.seek()
		"leave":
			net.leave()
			net.home()
		"tracks":
			hud.sifted.tracks=""
			turn_to("tracks")
		"bots":net.bots=not net.bots
		"ready":net.set_ready(not net.mine().ready)
		"begin":net.begin()

func turn_to(what:String):
	page=what
	hud.opened=0.
	hud.gates={}
	hud.settle(what)

# Bacalar, ocaklar, ızgaralar: yalnız görünen tüter, rüzgâr dumanı götürür.
var steam_due:=0.
func steam(dt:float):
	steam_due-=dt
	if steam_due>0.:return
	steam_due=.22
	for v in circuit.vents:
		var p:Vector3=v[0]
		if not (view.seen(p,8.) if view.deep() else in_view(Vector2(p.x,p.z-(p.y-L.y(eye_flat()))*.754),14.)):continue
		var way=Vector3(sky.gale.x*.16+randf_range(-.3,.3),1.1+v[1],sky.gale.y*.16+randf_range(-.3,.3))
		cloud.puff(p,way,2.2+1.6*v[1],.5+1.1*v[1],.5,Cloud.VAPOUR if v[1]<.9 else Cloud.SMOKE)

func pause():
	if mode!="drive":return
	if net.racing:
		leaf=true
		hud.let_go()
		return
	mode="pause"
	engine_audio.silence()

func driving()->bool:return (mode=="drive" or mode=="grid") and not leaf

func _notification(what):
	if what==NOTIFICATION_APPLICATION_PAUSED or what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		if is_node_ready():
			if net.racing:hud.let_go()
			else:pause()

func _unhandled_input(e):
	if e is InputEventMouseButton and mode=="garage" and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:garage.zoom(.92 if e.button_index==MOUSE_BUTTON_WHEEL_UP else 1.08)
	if e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_ESCAPE,KEY_P:
				if mode=="drive":act("resume" if leaf else "pause")
				elif mode=="menu" and page=="net":act("net_close")
				elif mode=="menu" and page=="room":act("net_leave")
				elif mode=="pause":act("resume")
				elif mode=="garage" and page=="cars":act("one_car")
				elif mode=="garage":act("g_back")
				elif mode=="settings":act("menu")
				elif mode=="menu" and page!="home":act("home" if page=="tracks" else ("to_room" if page=="prep" and net.on() else "to_tracks"))
			KEY_ENTER:
				if mode=="menu" and page in ["net","room"]:pass
				elif mode=="menu":act({"home":"play_race","prep":"to_room" if net.on() else "start"}.get(page,"go"))
				elif mode=="end":act("again")
			KEY_R:
				if mode=="drive":act("back")

func steer_mine():
	var key=func(a,b):return Input.is_physical_key_pressed(a) or Input.is_physical_key_pressed(b)
	var left=hud.held("left") or key.call(KEY_A,KEY_LEFT)
	var right=hud.held("right") or key.call(KEY_D,KEY_RIGHT)
	var on=hud.held("gas") or key.call(KEY_W,KEY_UP)
	var off=hud.held("reverse") or key.call(KEY_S,KEY_DOWN)
	me.steer=float(right)-float(left)
	me.brake=hud.held("brake") or key.call(KEY_SPACE,KEY_SPACE)
	me.turbo=hud.held("turbo") or key.call(KEY_SHIFT,KEY_E)
	# Turbo gazı da basılı tutar.
	if me.turbo and me.tank>0.:on=true
	if leaf:
		me.steer=0.
		me.brake=false
		me.turbo=false
		on=false
		off=false
	me.gas=1. if on else (-1. if off else 0.)

# --- Adım ---------------------------------------------------------------------------------
func _physics_process(dt):
	if circuit==null or me==null:return
	if mode in ["pause"]:return
	if mode=="garage":
		me.pose(dt)
		return
	step_sky(dt)
	if mode=="grid":
		if next.is_valid() or veil>.5:
			for r in racers:r.pose(dt)
			return
		var before=int(count)
		count=count+dt if not net.racing else (clampf(3.-(net.go_at-net.now()),0.,3.) if net.go_at>=0. else 0.)
		if int(count)>before and count<3.:tones.beep(false)
		steer_mine()
		for r in racers:
			# Yerinde gaza basılır; araba kıpırdamaz.
			r.gas=me.gas if r==me else 0.
			r.sim.rpm=lerpf(r.sim.rpm,r.sim.IDLE+(4200. if r.gas>0. else 0.),1.-exp(-dt*6.))
			r.pose(dt)
		if count>=3.:
			tones.beep(true)
			mode="drive"
			go=1.1
		return
	clock+=dt
	cloud.advance(dt)
	steam(dt)
	var racing=mode=="drive"
	if racing and me.brain==null:steer_mine()
	var data=track_data()
	if mode in ["menu","settings"]:parade(dt)
	var now=net.now()
	# Botlar odadaki insanların ortasına göre bekler.
	var pace=me.travel
	if net.racing:
		var men=racers.filter(func(r):return r.id in net.runners)
		if not men.is_empty():pace=men.reduce(func(a,r):return a+r.travel,0.)/men.size()
	for r in racers:
		if r==me and mode=="end" or r.done and r.brain==null:
			# Bitince araba kendiliğinden yavaşlar; ucu açık yolda fren de yapar.
			r.gas=-1. if circuit.track.open_ and r.sim.v.dot(Vector2.UP.rotated(r.sim.yaw))>3. else 0.
			r.brake=false
			r.steer=0.
		if r.brain!=null:
			dodge(r)
			# Uzaktaki rakip biraz bekler, geride kalan biraz hızlanır.
			var gap=r.travel-pace
			if racing and play=="race":r.sim.engine_up=1.+clampf(-gap*.0018,-.07,.07)+(r.get_meta("level")-.62)*.16
		r.sim.skin=skin
		r.sim.slick=1.-.24*sky.weather.pellets
		var lapped=r.move(dt,racing,now)
		# Odada süre herkesin ortak saatidir.
		if net.racing and not r.done and racing:r.clock=maxf(0.,now-net.go_at)
		if lapped and play!="free" and r.lap>=data.laps:
			r.done=true
			r.finish=r.clock
			if net.racing and r!=me:net.i_finished(r)
	for i in racers.size():
		for j in range(i+1,racers.size()):
			if racers[i].far!=null and racers[j].far!=null:continue
			var blow=Racer.touch(racers[i],racers[j])
			if blow>1.2 and (racers[i]==me or racers[j]==me) and racing:
				if store.d.sound:fx.collide(blow,0.,"car")
				shake=maxf(shake,.02*blow)
	for r in racers:felt(r,dt)
	L.track.deck=false
	rank()
	# Serbest sürüşte ucu açık yolun sonu yine başıdır.
	if play=="free" and racing and circuit.track.open_ and me.along>circuit.track.last-34. and not next.is_valid():
		fade(restart if net.racing else to_grid)
	if racing:watch(dt)
	L.track.deck=false
	if store.d.sound and mode in ["drive","end"]:engine_audio.tick(dt,me.sim,me.gas,false,me.brake)

# Çarpma, toz, iz.
func felt(r,dt:float):
	r.level()
	var sim=r.sim
	var mine=r==me
	if sim.energy>0.:
		r.car.panels.crush(sim.point,sim.inward,sim.energy*.8,r.car.axles)
		if mine and mode=="drive":shake=maxf(shake,.2*sqrt(sim.energy))
	if mine and mode=="drive" and store.d.sound and (sim.hit>0. or sim.scraped>5.):fx.collide(sim.hit,sim.scraped,"wall")
	if sim.scraped>7. and Engine.get_physics_frames()%5==0 and sky.lying<.5 and sky.weather.wetness<.4:
		cloud.puff(L.xyz(sim.p+(sim.point as Vector2).rotated(sim.yaw),.5),Vector3(sim.v.x,1.,sim.v.y)*.3,.5,.4,.5)
	tread(r,dt)
	cloud.tick(dt,r.car,sim,r.gas,r.puffs,1. if mine else .45)
	if mine:cloud.exhaust(dt,r.car,sim,maxf(r.gas,0.),sky.climate.air_at(track_data().chill),r.puffs)
	if sim.boost>.2:cloud.rush(dt,sim,r.puffs)
	r.trail.tick(r.car,sim)
	if sky.lying>.5:
		var pack=sim.pack
		pack.last=r.prints
		pack.print_wheels(r.car.marks,sim.slip,sky.lying)
		r.prints=pack.last

# Lastiğin yolda yaptığı: suyu atar, karı ezer, birikintiye girince sıçratır.
func tread(r,dt:float):
	var sim=r.sim
	var speed=sim.v.length()
	var road=L.road_at(sim.p)
	if road[9]>90.:
		cloud.damp=0.
		return
	var off=road[7]/road[10]
	var deep=Crust.water(skin.read(road[3],off),skin.wet,skin.rain) if skin.wet>.01 and absf(off)<Crust.EDGE else skin.wet*.5
	cloud.damp=minf(1.,deep*1.5)*(1.-smoothstep(.2,2.,sky.lying))
	if deep>.66 and r.pool<=.66 and speed>8. and skin.hard and sky.lying<.5:
		var f=Vector2.UP.rotated(sim.yaw)
		for i in 10:
			var s=-1. if i%2==0 else 1.
			var out=f.orthogonal()*-s
			var at=sim.p+f*randf_range(.4,sim.fore+.3)+out*sim.track
			var way=out*randf_range(1.6,3.6)*minf(1.4,speed/14.)+sim.v*.3
			cloud.puff(L.xyz(at,.2),Vector3(way.x,randf_range(1.2,2.6),way.y),randf_range(.5,.8),randf_range(.4,.62),.6 if r==me else .4)
		if r==me and mode=="drive" and store.d.sound:fx.play_sound("splash",minf(.34,.012*speed),randf_range(.9,1.1))
	r.pool=deep
	# İki adımda bir, iki kat: her arabanın dört tekerleği aynı yolu okur.
	if speed<2. or r.tick_%2==0:return
	var across=Vector2(road[4],road[5]).orthogonal()*-1.
	var much=speed/skin.step/60.*(.02 if sky.lying<.5 else .05)
	for m in r.car.marks:skin.press(road[3],road[7]+(m-sim.p).dot(across),road[10],much)

# Rakip önündekine çarpmamak için yana kayar.
func dodge(r):
	var want=0.
	var f=Vector2.UP.rotated(r.sim.yaw)
	for o in racers:
		if o==r or o.up!=r.up:continue
		var to=o.sim.p-r.sim.p
		var ahead=to.dot(f)
		if ahead<-3. or ahead>15.:continue
		var side=to.dot(f.orthogonal()*-1.)
		if absf(side)>2.7:continue
		var way=-signf(side) if absf(side)>.2 else (1. if r.brain.lane<0. else -1.)
		want+=way*(3.-absf(side))*(1.-smoothstep(6.,15.,ahead))*1.1
	r.brain.dodge=lerpf(r.brain.dodge,clampf(want,-3.2,3.2),.06)

# Serbest sürüşte yolun başına.
func restart():
	if not net.racing:return
	var g=grid_spot(0)
	me.start(g[0],g[1])
	fresh()

func rank():
	order.sort_custom(func(a,b):
		if net.racing and play=="drift":return a.points>b.points
		if a.done!=b.done:return a.done
		if a.done:return a.finish<b.finish
		return a.travel>b.travel)
	for i in order.size():order[i].place=i+1

func watch(dt:float):
	me.level()
	go=maxf(0.,go-dt)
	var sim=me.sim
	var road=L.road_at(sim.p)
	# Gövdenin duvara en yakın köşesi.
	var turned=absf(Vector2(road[4],road[5]).cross(Vector2.UP.rotated(sim.yaw)))
	var close=road[11]-road[9]-lerpf(sim.body.x,sim.body.y,turned)
	var links=score.chain
	var got=score.tick(dt,sim,close)
	if got==0:got=score.passed(me.lap)
	if got>0 and play!="race":tones.coin()
	elif links>120. and score.chain<=0. and got==0:tones.lost()
	var away=sim.v.dot(Vector2(road[4],road[5]))
	wrong=wrong+dt if away<-3. else 0.
	idle=idle+dt if sim.v.length()<1.4 and absf(me.gas)>.5 else maxf(0.,idle-dt*3.)
	astray=idle>1.8 or astray and idle>.1
	me.points=score.total
	if me.done and mode=="drive":
		if net.racing:finish_net()
		else:finish()

# Odadaki yarışın sonu: para ve rekor kalır, yıldız ve yeni pist yalnız tek başına kazanılır.
func finish_net():
	var d=track_data()
	if score.chain>0.:score.bank()
	me.points=score.total
	net.i_finished(me)
	rank()
	var best=me.laps.min() if not me.laps.is_empty() else 0.
	var key=Skies.record(d,sky.recipe)
	var had=float(store.d.laps.get(key,0.))
	var record=best>0. and (had<=0. or best<had) and store.open(store.d.track)
	if record:store.d.laps[key]=best
	result={"net":true,"play":play,"best":best,"record":record,"drift":me.drifted}
	if play=="race":
		# Tek başına bitirenin yenecek kimsesi yoktur.
		result.pay=int(lerpf(d.pay[3],d.pay[me.place-1],clampf((racers.size()-1)/3.,0.,1.)))+int(me.drifted*.4)
	else:
		result.pay=int(score.total*.05)
		for g in d.stars:result.pay+=int(score.total>=g)*int(d.pay[3])
	store.money(result.pay)
	leaf=false
	mode="end"
	tones.fanfare(me.place==1)
	hud.let_go()

func finish():
	var d=track_data()
	if score.chain>0.:score.bank()
	var had_stars=store.stars()
	var had_open=store.open_all()
	var best=me.laps.min() if not me.laps.is_empty() else 0.
	# Kuru, ıslak, buzlu ve karlı yolun rekorları ayrı durur.
	var key=Skies.record(d,sky.recipe)
	var had=float(store.d.laps.get(key,0.))
	var record=best>0. and (had<=0. or best<had)
	if record:store.d.laps[key]=best
	result={"play":play,"best":best,"record":record,"drift":me.drifted,"points":score.total,"chain":score.best,"stars":0,"rows":[]}
	if play=="race":
		result.pay=d.pay[me.place-1]+int(me.drifted*.4)
		result.title=["BİRİNCİ!","İKİNCİ","ÜÇÜNCÜ","DÖRDÜNCÜ"][me.place-1]
		result.stars=4-me.place
		store.d.places[d.id]=mini(int(store.d.places.get(d.id,9)),me.place)
		for r in order:result.rows.append({"me":r==me,"name":r.name,"paint":r.paint,"time":r.finish})
	else:
		var stars=0
		for g in d.stars:stars+=int(score.total>=g)
		result.stars=stars
		result.pay=int(score.total*.05)+stars*int(d.pay[3])
		result.title=["TAMAMLANDI","BİR YILDIZ","İKİ YILDIZ","ÜÇ YILDIZ!"][stars]
		store.d.stars[d.id]=maxi(int(store.d.stars.get(d.id,0)),stars)
		if score.total>int(store.d.points.get(key,0)):store.d.points[key]=score.total
	# Yeni yıldızın bir kerelik ödülü ve açtığı pistler.
	result.fresh=store.stars()-had_stars
	result.gift=result.fresh*int(d.pay[0]*.3/50.)*50
	result.opened=store.open_all().filter(func(i):return not i in had_open).map(func(i):return Tracks.LIST[i].name)
	result.pay+=result.gift
	store.tally(play)
	if play=="race" and me.place==1:store.tally("win")
	store.money(result.pay)
	mode="end"
	tones.fanfare(result.stars>=(3 if play=="race" else 2))
	hud.let_go()

# --- Kamera -------------------------------------------------------------------------------
func view_size()->float:
	if mode in ["menu","settings"]:return 33.
	return view.size_at(me.sim.v.length())

func record_eye(now:=false):
	if me==null:return
	if view.settle():now=true
	var dt=1./120.
	var sim=me.sim
	eye_from=eye_to
	var want=Vector3(sim.p.x,sim.springs.y,sim.p.y)
	if mode in ["menu","settings"]:
		# Düğmeler solda durur; viraj sağda görünsün.
		want=L.xyz(show_at(),0.)-Vector3(13.,0.,0.)
	else:
		# Gidilen yönde ileriye bakar; yukarısı kısa olduğu için orada daha çok.
		want+=view.ahead(sim.v)
	aim=want if now else aim.lerp(want,1.-exp(-dt*5.5))
	over=view_size() if now else lerpf(over,view_size(),1.-exp(-dt*2.2))
	shake=maxf(0.,shake-dt*.9)
	var jolt=Vector3(sin(clock*61.),0.,cos(clock*53.))*shake
	if view.deep():view.chase(dt,now,(jolt*.3).limit_length(.13))
	eye_to=aim+jolt+camera.basis.z*BACK
	if now:eye_from=eye_to

# Kameranın piksel ızgarasındaki yeri.
var lattice:=Vector2.ZERO
var eye_was:=Vector3.ZERO
func eye_flat()->Vector2:return Vector2(aim.x,aim.z)

func place_camera():
	var part=Engine.get_physics_interpolation_fraction()
	var m=pixel.material
	if view.kind==View.ROOM:
		if garage.here:garage.place()
		m.set_shader_parameter("origin",Vector2.ZERO)
		m.set_shader_parameter("shift",Vector2.ZERO)
		return
	if view.deep():
		view.place(part)
		m.set_shader_parameter("origin",Vector2.ZERO)
		m.set_shader_parameter("shift",Vector2.ZERO)
		cloud.set_dots(Vector2.ZERO,m.get_shader_parameter("lift"),m.get_shader_parameter("grid"),m.get_shader_parameter("haze"),true,true)
		return
	var eye=eye_from.lerp(eye_to,part)
	camera.size=over
	var shift=Vector2.ZERO
	if not sharp:
		var texel=camera.size/m.get_shader_parameter("grid").y
		var right=camera.basis.x
		var up=camera.basis.y
		# Izgara kameranın gittiği yolla ilerler. Konum her karede boyuta bölünseydi, hızla değişen
		# yakınlık bütün deseni kaydırır, duman ve yer titrerdi.
		var moved=eye-eye_was
		eye_was=eye
		lattice+=Vector2(moved.dot(right),moved.dot(up))/texel
		var x=lattice.x
		var y=lattice.y
		shift=Vector2(x-roundf(x),y-roundf(y))
		var origin=Vector2(posmod(roundi(x),4),posmod(roundi(y),4))
		m.set_shader_parameter("origin",origin)
		cloud.set_dots(origin,m.get_shader_parameter("lift"),m.get_shader_parameter("grid"),m.get_shader_parameter("haze"),view.kind==View.TOP,false)
		eye-=(right*shift.x+up*shift.y)*texel
	m.set_shader_parameter("shift",shift)
	camera.position=eye

# --- Işık ---------------------------------------------------------------------------------
# Güneş, hava ve malzemeler race/day.gd içinde.
func shine(dt:float):
	if garage.here:
		garage.shine(dt)
		return
	day.paint(dt)
	view.paint(day.sun)
	view.drops.paint(day.sun,0. if mode=="pause" else dt)
	if sky.lying>.3:me.sim.pack.upload([circuit.road,circuit.coast],show_at() if mode in ["menu","settings"] else me.sim.p,dt)
	me.car.wipe(dt,mode!="garage" and sky.weather.rain+sky.weather.snowfall>.06)

var clock_all:=0.
var tracks_of=null
func _process(dt):
	clock_all+=dt
	if mode=="drive":meter.frame()
	else:meter.pause()
	survey.frame(dt)
	if circuit==null or me==null:return
	# Yük bir kareyi uzatınca karartma sıçramasın.
	var step=minf(dt,.05)
	veil=move_toward(veil,veil_to if next.is_valid() else 0.,step*4.5)
	if next.is_valid() and veil>=1.:
		var what=next
		next=Callable()
		veil_to=0.
		what.call()
	if mode=="garage":
		if garage.here:garage.frame(step)
	if sky.lying>.3 and not garage.here and tracks_of!=me.sim.pack.texture:
		tracks_of=me.sim.pack.texture
		for m in [circuit.road,circuit.coast]:m.set_shader_parameter("tracks",tracks_of)
		me.sim.pack.origin=Vector2i(999,999)
	place_camera()
	shine(dt)
	cloud.draw_puffs(Engine.get_physics_interpolation_fraction())
	for r in racers:r.trail.flush()
	fx.tick(dt)
	tones.mood(mode in ["drive","grid","end"])
	var close=99.
	var revs=0.
	if mode=="drive":
		for r in racers:
			var far=r.sim.p.distance_to(me.sim.p)
			if r!=me and far<close:
				close=far
				revs=(r.sim.rpm-r.sim.IDLE)/(r.sim.REDLINE-r.sim.IDLE)
	tones.rival(close,revs,dt)
	day.listen(dt)
	if mode in ["menu","settings","pause"]:engine_audio.silence()
