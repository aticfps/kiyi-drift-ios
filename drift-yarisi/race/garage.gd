extends Node3D
# Garaj: oda, arabanın etrafındaki bakış, takılan parçalar ve ayarlar. Ekranı ui/workshop.gd çizer.
# Araba yerinde döner, kamera hep odanın açık yanındadır. Satın alınmamış parça yalnız denenir (trial).
const Kit=preload("res://cars/kit.gd")
const Smith=preload("res://cars/smith.gd")
const Shop=preload("res://race/shop.gd")
const Coupe=preload("res://drive/coupe.gd")
const Room=preload("res://race/room.gd")
const L=preload("res://world/land.gd")
# Odanın düz zemini; pistin yerine geçer.
class Floor extends RefCounted:
	var data={"kind":3,"hills":0.,"sea":-9999.}
	var wall:=9.
	var half:=5.5
	var length:=1e6
	var last:=1e6
	var open_:=false
	var deck:=false
	var bridges:=[]
	func seek(_p:Vector2):return PackedFloat32Array([0.,3.,0.,0.,0.,-1.,999.,0.,0.,0.,6.,1e9])
	func height(_p):return 0.
	func shore(_p):return 99.
	func norm(at:float)->float:return at
	func on_deck(_a,_b)->bool:return false
	func nearest(_p)->int:return -1

var game
var here:=false
var room=null
var look:ShaderMaterial
var floor_:=Floor.new()
var car:=""
var build:={}
var trial:={}
var colour=-1
# Sayfaya girerken takılı olanlar; ESKİSİ buraya döner.
var before:={}
var page:="main"
var tab:="body"
var slot:="wing"
var brush:="body"
var knob:="height"
var typed:=""
var lights:=false
var revving:=-1.
var gas:=0.
# Bakış: arabanın dönüşü, kameranın eğimi, uzaklığı, baktığı yer (arabaya göre) ve görüntünün kayması.
var now:={"yaw":2.5,"el":.3,"dist":8.6,"at":Vector3(0.,.6,0.),"slide":Vector2.ZERO}
var to:={}
var fingers:={}
var spread:=0.

func setup(to_game):
	game=to_game
	physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
	hide()

func code(with_trial:=true)->String:return Kit.write(car,build.merged(trial,true) if with_trial else build)
func mine()->bool:return game.store.has(car)

# --- Giriş ve çıkış -----------------------------------------------------------------------
func enter():
	here=true
	if room==null:
		room=Room.new()
		look=room.build()
		add_child(room)
	show()
	L.use(floor_)
	game.circuit.hide()
	game.cloud.hide()
	game.fall.hide()
	var light=game.light
	light.shadow_bias=.09
	light.shadow_normal_bias=1.6
	light.shadow_caster_mask=0xffffffff
	light.look_at_from_position(Vector3.ZERO,-Vector3(-.42,1.,.5),Vector3.UP)
	RenderingServer.set_default_clear_color(Color("1b1c26"))
	page="main"
	lights=false
	revving=-1.
	fingers.clear()
	var me=game.me
	me.sim.reset(Vector2.ZERO,now.yaw)
	me.trail.lift()
	aim()
	now=to.duplicate()
	turn()
	me.pose(.01,true)

func leave():
	if not here:return
	here=false
	hide()
	split(0.)
	drop_twin()
	L.use(game.circuit.track)
	L.track.deck=false
	game.circuit.show()
	game.cloud.show()
	game.fall.show()
	game.light.shadow_bias=.035
	game.light.shadow_normal_bias=.72
	game.day.fresh()

# Bu arabayı getirir. Deneme sürüşünden dönünce takılmamış parçalar yerinde durur.
func open(id:String):
	if id!=car or not trial.is_empty() and not mine():trial={}
	car=id
	build=Kit.read(game.store.full(id))
	colour=game.store.paint(id)
	before=build.duplicate()
	typed=build.get("text","")
	if slots(tab).is_empty():tab=tabs()[0][0]
	if not slot in slots(tab):slot=slots(tab)[0]
	if not mine() and page!="main":go("main")
	wear()

# Kurulumu arabanın üstüne geçirir.
func wear():
	game.me.dress(code(),Shop.colour(car,colour))
	drop_twin()
	if page=="diff":twin()
	numbers_of=""

func save():
	if not mine():return
	game.store.set_build(car,build)
	game.store.set_paint(car,colour)
	game.store.keep()

# --- Parça --------------------------------------------------------------------------------
# Bu sayfada arabaya takılabilen yuvalar.
func slots(of:String)->Array:
	return Kit.SLOTS.keys().filter(func(s):return Kit.SLOTS[s].page==of and choices(s).size()>1)
func tabs()->Array:return Kit.PAGES.filter(func(p):return not slots(p[0]).is_empty())
func liveries()->Array:return range(Kit.LIVERY.size()).filter(func(v):return Kit.allowed(car,"livery",v))
func changed()->bool:return not trial.is_empty() or Kit.write(car,build)!=Kit.write(car,before)
# Resimde yalnız görünen parçalar sayılır; motoru değişen arabanın resmi yeniden çekilmez.
func look_code(id:String)->String:
	var b=Kit.read(id)
	for s in Kit.WORK:b.erase(s)
	return Kit.write(Kit.base(id),b)
func picture_code(s:String,v:int)->String:
	var b=build.merged(trial,true)
	if v==0:b.erase(s)
	else:b[s]=v
	return look_code(Kit.write(car,b))
func choices(s:String)->Array:return range(Kit.SLOTS[s].opts.size()).filter(func(v):return Kit.allowed(car,s,v))
func fitted(s:String)->int:return int(trial.get(s,build.get(s,0)))

func put(s:String,v:int):
	trial.erase(s)
	if Kit.SLOTS.has(s) and not game.store.owns(car,s,v):trial[s]=v
	else:
		if v==0:build.erase(s)
		else:build[s]=v
		save()
	wear()

func price()->int:
	var sum=0
	for s in trial:sum+=Shop.cost(s,trial[s],car)
	return sum

func buy()->bool:
	var sum=price()
	if trial.is_empty() or game.store.d.money<sum:return false
	for s in trial:
		game.store.own(car,s,trial[s])
		build[s]=trial[s]
		game.store.tally("part")
	trial={}
	before=build.duplicate()
	game.store.d.money-=sum
	save()
	numbers_of=""
	return true

# --- Sayılar ------------------------------------------------------------------------------
var numbers_of:=""
var kept:={}
func numbers()->Dictionary:
	var key=code()+"|"+Kit.write(car,before)
	if numbers_of!=key:
		numbers_of=key
		kept={"now":Shop.points(code()),"was":Shop.points(Kit.write(car,before)),"stock":Shop.points(car),
			"traits":Shop.traits(code()),"traits_was":Shop.traits(Kit.write(car,before)),"traits_stock":Shop.traits(car)}
	return kept

# --- Bakış --------------------------------------------------------------------------------
# Yuvaya göre [dönüş, eğim, uzaklık, x, y, z]; araba boyuyla ölçeklenir, ön -z'dir.
const VIEWS:={"main":[2.52,.27,8.4,0.,.55,0.],"arches":[2.0,.16,6.6,0.,.6,0.],"split":[2.75,.16,5.4,0.,.45,-.6],"canard":[2.6,.2,4.8,.3,.5,-.7],"skirt":[1.85,.12,6.,0.,.45,0.],
	"wing":[.62,.34,6.4,0.,.95,.6],"hood":[2.72,.52,5.6,0.,.8,-.5],"diff":[.42,.1,5.,0.,.45,.8],"exhaust":[.5,.12,5.,0.,.4,.8],"hook":[2.8,.14,4.4,.2,.45,-.8],"roof":[2.4,.5,6.4,0.,1.2,.05],"armour":[2.6,.2,6.8,0.,.6,-.2],
	"rim":[1.75,.1,4.,0.,.42,-.6],"inch":[1.75,.1,4.,0.,.42,-.6],"width":[.9,.14,4.6,0.,.42,.6],"tyre":[1.75,.1,4.,0.,.42,-.6],"grip":[1.75,.1,4.,0.,.42,-.6],"brake":[1.75,.1,4.,0.,.42,-.6],
	"livery":[2.35,.42,7.6,0.,.6,0.],"engine":[2.72,.42,7.4,0.,.75,-.2],"tint":[1.2,.24,5.4,0.,1.05,.1],"cage":[.7,.36,5.,0.,1.1,.3],"tune":[2.15,.13,6.8,0.,.5,-.2],"plate":[.12,.1,3.6,0.,.6,.95],"number":[1.62,.12,5.6,0.,.7,0.],"diff_page":[2.52,.27,8.4,0.,.55,0.]}
func aim():
	var key="main"
	match page:
		"parts":key=slot if VIEWS.has(slot) else "engine"
		"tune":key="tune"
		"plate":key="plate"
		"paint":key={"rim":"rim","number":"number","livery":"livery"}.get(brush,"main")
	var v=VIEWS[key]
	var m=Shop.Makes.kind(car if car!="" else "coupe")
	var big=m.half.y/2.3
	var tall=clampf(m.high[1]/1.32,1.,1.4)
	# Alttaki ya da yandaki levha arabanın üstünü örtmesin.
	var shift={"parts":Vector2(0.,-.105),"paint":Vector2(0.,-.105),"tune":Vector2(.13,0.),"plate":Vector2(-.17,.02)}.get(page,Vector2(0.,.01))
	to={"yaw":v[0],"el":v[1],"dist":v[2]*big*lerpf(1.,tall,.6)*(1.12 if page=="paint" else 1.),"at":Vector3(v[3],v[4]*lerpf(1.,tall,.7),v[5]*m.half.y),"slide":shift}

func turn():
	var sim=game.me.sim
	sim.yaw=wrapf(now.yaw,-PI,PI)
	sim.springs.settle(sim.p,sim.yaw)
	if other!=null:other.rotation.y=-sim.yaw

func frame(dt:float):
	var k=1.-exp(-dt*7.)
	# Sahnede kimse dokunmuyorsa ana sayfada yavaşça döner.
	if page=="main" and fingers.is_empty() and clock-touched>6. and revving<0.:to.yaw+=dt*.16
	clock+=dt
	now.yaw=lerp_angle(now.yaw,to.yaw,k)
	for q in ["el","dist","at","slide"]:now[q]=lerp(now[q],to[q],k)
	turn()
	if revving>=0.:
		revving+=dt
		var sim=game.me.sim
		gas=1. if revving<.35 or revving>.7 and revving<1.5 else 0.
		sim.rpm=lerpf(sim.rpm,lerpf(sim.IDLE,sim.REDLINE*.96,gas),1.-exp(-dt*(5. if gas>0. else 3.)))
		if revving>3.:
			revving=-1.
			sim.rpm=sim.IDLE
	game.me.sim.steering=lerpf(game.me.sim.steering,.3+.1*fitted("lock") if page=="tune" and knob=="lock" else 0.,k)
	if game.store.d.sound and revving>=0.:game.engine_audio.tick(dt,game.me.sim,gas,false,false)
	else:game.engine_audio.silence()
	bake(dt)
var clock:=0.
var touched:=0.

func place():
	var c=game.camera
	var at=Vector3(0.,L.y(Vector2.ZERO),0.)
	at+=(now.at as Vector3).rotated(Vector3.UP,-now.yaw)
	var dir=Vector3(0.,sin(now.el),cos(now.el))
	c.fov=36.
	c.position=at+dir*now.dist
	c.look_at(at,Vector3.UP)
	c.h_offset=now.slide.x*now.dist
	c.v_offset=now.slide.y*now.dist
	room.position.y=L.y(Vector2.ZERO)

# --- Işık ---------------------------------------------------------------------------------
var glow:=0.
func shine(dt:float):
	glow=move_toward(glow,1. if lights else 0.,dt*4.)
	var day=Vector3(.86,.84,.92).lerp(Vector3(.2,.21,.3),glow)
	var lamps=game.lamps
	lamps.dark=.92*glow
	lamps.white=0.
	lamps.dim=false
	lamps.tick(dt,game.me,[],[],Vector2.ZERO)
	game.me.lens(1. if lights else 0.,false)
	var all=[look,game.me.car.panels.material,game.paint_]
	if other!=null:all+=other.get_meta("mats")
	for m in all:
		m.set_shader_parameter("daylight",day)
		m.set_shader_parameter("soft",0.)
		m.set_shader_parameter("level",.8)
		m.set_shader_parameter("gain",1.05)
		lamps.feed(m)
	game.pixel.material.set_shader_parameter("lift",.7)

# --- Önce / sonra -------------------------------------------------------------------------
var other:Node3D=null
var cut:=.5
func twin():
	if other==null:
		other=model(car,Shop.colour(car,-1 if Shop.car(car).own!="" else 0))
		add_child(other)
	split(cut)

func drop_twin():
	if other==null:return
	other.queue_free()
	other=null
# Ekranın solunda eski, sağında yeni araba. 0: bölünmez.
func split(x:float):
	if game.me!=null:
		for m in [game.me.car.panels.material,game.paint_]:m.set_shader_parameter("split",Vector2(x,1. if x>0. else 0.))
	if other!=null:
		for m in other.get_meta("mats"):m.set_shader_parameter("split",Vector2(x,-1. if x>0. else 0.))

# Duran bir arabanın ağları: gövde ve dört teker [sol ön, sol arka, sağ ön, sağ arka]. Ağır iş
# budur; küçük resimlerde başka iş parçacığında yapılır.
static func cast(id:String,m:Dictionary)->Array:
	var maker=Coupe.new()
	var out=[maker.body_of(id,m).mesh()]
	var spec=m.spec.wheel if m.has("spec") else m.get("proxy",{}).get("wheel",{})
	var own=not m.has("spec") and not m.get("wheels",false)
	for s in [-1,1]:
		var rim=maker.rim(s,Kit.base(id)) if own else null
		for rear in [false,true]:out.append(rim if rim!=null else Smith.wheel(s,spec,rear).mesh())
	maker.free()
	return out

# Duran bir araba. Oyundaki çizimin aynısı, fiziği yok.
static func model(id:String,col:Color,made:=[])->Node3D:
	var m=Shop.Makes.kind(id)
	if made.is_empty():made=cast(id,m)
	var node=Node3D.new()
	var paint=ShaderMaterial.new()
	paint.shader=preload("res://drive/car.gdshader")
	var two=m.get("second",Color(m.spec.second) if m.has("spec") else Color(m.get("proxy",{}).get("second","272328")))
	var bare=m.has("spec") and m.spec.get("bare",false)
	var set_={"coat":Vector3(col.r,col.g,col.b),"coat2":Vector3(two.r,two.g,two.b),"finish":m.get("finish",0),"brow":m.get("brow",9.),"axle":(m.r+.02 if m.has("r") else .47)+m.get("drop",0.),
		"arch":Vector4(m.fore,m.aft,Coupe.inner(m)+.03,0. if bare else (m.r+.05 if m.has("r") else Coupe.ARCH))}
	for q in set_:paint.set_shader_parameter(q,set_[q])
	var plain=ShaderMaterial.new()
	plain.shader=paint.shader
	var skin=MeshInstance3D.new()
	skin.mesh=made[0]
	skin.material_override=paint
	skin.position.y=-m.get("drop",0.)
	node.add_child(skin)
	for i in 4:
		var side=-1. if i<2 else 1.
		var rear=i%2
		var w=MeshInstance3D.new()
		w.mesh=made[1+i]
		w.material_override=plain
		w.position=Vector3(side*(m.stance[rear] if m.has("stance") else m.track),m.get("r",.415)+.002,m.aft if rear==1 else -m.fore)
		w.rotation.z=m.get("camber",0.)*(1. if rear==0 else .6)*side
		node.add_child(w)
	node.set_meta("mats",[paint,plain])
	return node

# --- Küçük resimler -----------------------------------------------------------------------
# Parçalar arabanın üstünde, ayrı ve küçük bir sahnede çekilir; sırayla, birer birer.
const SHOT:=Vector2i(156,84)
var stage:SubViewport=null
var eye:Camera3D
var album:={}
var queue:=[]
var busy:=0
var rest:=0.
var posing:Node3D=null
var busy_key:=""
var task:=-1
var turn_:=[]
var ready_:=[]
func _exit_tree():
	if task>=0:WorkerThreadPool.wait_for_task_completion(task)
	task=-1
func picture(id:String,view:String,col:Color)->Texture2D:
	var key="%s|%s|%s"%[id,view,col.to_html(false)]
	if album.has(key):return album[key]
	if busy_key!=key and not queue.any(func(q):return q[0]==key):queue.append([key,id,view,col])
	return null

func bake(dt:float):
	if DisplayServer.get_name()=="headless":return
	rest-=dt
	if busy>0:
		busy-=1
		# Araba ile kamera yerine oturduktan sonra çekilir.
		if busy==3:stage.render_target_update_mode=SubViewport.UPDATE_ONCE
		if busy==0:
			var img=stage.get_texture().get_image()
			while album.size()>70:album.erase(album.keys()[0])
			album[busy_key]=ImageTexture.create_from_image(img)
			busy_key=""
			posing.queue_free()
			posing=null
			rest=.05
		return
	if queue.is_empty() and task<0 or rest>0.:return
	if stage==null:
		stage=SubViewport.new()
		stage.size=SHOT
		stage.own_world_3d=true
		stage.transparent_bg=true
		stage.msaa_3d=Viewport.MSAA_4X
		stage.render_target_update_mode=SubViewport.UPDATE_DISABLED
		add_child(stage)
		eye=Camera3D.new()
		eye.fov=30.
		eye.near=.1
		eye.far=40.
		stage.add_child(eye)
		var sun=DirectionalLight3D.new()
		stage.add_child(sun)
		sun.look_at_from_position(Vector3.ZERO,-Vector3(-.42,1.,.6),Vector3.UP)
	# Ağlar arkada örülür, hazır olunca sahneye konur.
	if task<0:
		turn_=queue.pop_front()
		busy_key=turn_[0]
		var m=Shop.Makes.kind(turn_[1])
		var id=turn_[1]
		ready_=[]
		task=WorkerThreadPool.add_task(func():ready_=cast(id,m))
		return
	if not WorkerThreadPool.is_task_completed(task):return
	WorkerThreadPool.wait_for_task_completion(task)
	task=-1
	var q=turn_
	posing=model(q[1],q[3],ready_)
	ready_=[]
	stage.add_child(posing)
	for m in posing.get_meta("mats"):
		m.set_shader_parameter("daylight",Vector3(1.05,1.03,1.08))
		m.set_shader_parameter("level",.8)
	var v=VIEWS.get(q[2],VIEWS.main)
	var made=Shop.Makes.kind(q[1])
	var big=made.half.y/2.3
	posing.rotation.y=-v[0]
	var at=Vector3(v[3],v[4],v[5]*made.half.y).rotated(Vector3.UP,-v[0])
	eye.position=at+Vector3(0.,sin(v[1]),cos(v[1]))*v[2]*big*(.92 if q[2] in ["rim","inch","width","hook"] else .74)
	eye.look_at(at,Vector3.UP)
	busy=5

# --- Parmak -------------------------------------------------------------------------------
# Boş yere basınca araba döner, iki parmakla yaklaşılır. Doğru: bu parmak garajın.
func grab(i:int,p:Vector2):
	fingers[i]=p
	spread=0.
	touched=clock
func pull(i:int,p:Vector2):
	if not fingers.has(i):return
	var by:Vector2=p-fingers[i]
	fingers[i]=p
	touched=clock
	if page=="diff":
		cut=clampf(p.x/game.hud.size.x,.06,.94)
		split(cut)
	elif fingers.size()==1:
		to.yaw-=by.x*.0085
		to.el=clampf(to.el+by.y*.004,.04,1.05)
	else:
		var pts=fingers.values()
		var d=(pts[0] as Vector2).distance_to(pts[1])
		if spread>0.:zoom(spread/maxf(d,1.))
		spread=d
func zoom(k:float):to.dist=clampf(to.dist*k,3.2,10.5)
func release(i:int):
	fingers.erase(i)
	spread=0.
	touched=clock

# --- Emirler ------------------------------------------------------------------------------
func go(to_page:String):
	if to_page!="main" and not mine():
		game.hud.say("Önce bu arabayı al")
		return
	# Denenip alınmayan parça sayfadan çıkınca sökülür.
	if not trial.is_empty() and to_page!=page:
		trial={}
		wear()
	split(0.)
	drop_twin()
	page=to_page
	before=build.duplicate()
	numbers_of=""
	typed=build.get("text","")
	game.hud.opened=0.
	aim()
	if page=="diff":twin()

func act(id:String):
	var at=id.find("_")
	var what=id if at<0 else id.left(at)
	var value="" if at<0 else id.substr(at+1)
	# Bırakılan sayfanın bekleyen resimleri çekilmez; görünenler çizilirken yeniden istenir.
	queue.clear()
	match what:
		"back":
			if page=="main":game.act("menu")
			else:go("main")
		"page":go(value)
		"tab":
			tab=value
			slot=slots(tab)[0]
			aim()
		"slot":
			slot=value
			aim()
		"opt":put(slot,int(value))
		"buy":
			if buy():game.tones.coin()
			else:game.hud.say("Paran yetmiyor")
		"undo":
			build=before.duplicate()
			trial={}
			save()
			wear()
		"zero":
			for t in Kit.TUNE:build.erase(t.id)
			save()
			wear()
		"try":
			game.trying=code()
			game.trying_paint=Shop.colour(car,colour)
			game.fade(game.to_grid)
		"light":
			lights=not lights
			# Huzme arka duvarda ve yerde görünsün.
			if lights:to.yaw=.62
			else:aim()
		"rev":revving=0.
		"fav":
			var f=game.store.d.fav
			if car in f:f.erase(car)
			else:f.append(car)
			game.store.keep()
			game.hud.kept={}
		"brush":
			brush=value
			aim()
		"colour":
			colour=int(value)
			save()
			wear()
		"set":
			var k=value.rfind("_")
			put(value.left(k),int(value.substr(k+1)))
			# Çıkartma gövdeyle aynı renkse görünmez: koyu arabaya beyaz, açığa siyah verilir.
			if value.begins_with("livery") and value!="livery_0":
				var body=Shop.colour(car,colour)
				var m=Shop.Makes.kind(code())
				var two:Color=m.get("second",Color(m.spec.second) if m.has("spec") else Color("272328"))
				if absf(body.r-two.r)+absf(body.g-two.g)+absf(body.b-two.b)<.5:put("second",1 if body.get_luminance()<.45 else 6)
		"num":
			var n=build.get("number","")
			if value=="off":n=""
			elif value=="del":n=n.left(-1)
			else:n=Kit.number_text(n+value)
			if n=="":build.erase("number")
			else:build.number=n
			save()
			wear()
		"key":type(value)
		"use":
			if game.store.d.car!=car:
				game.store.d.car=car
				game.store.keep()
			game.act("menu")
		"profile":
			game.store.use_profile(car,int(value))
			game.store.keep()
			open(car)
		"copy":
			var g=game.store.rows(car)
			g.rows[int(value)]=g.rows[g.on].duplicate()
			game.store.keep()
			game.hud.say("%s, %s profiline kopyalandı"%[game.store.PROFILES[g.on],game.store.PROFILES[int(value)]])

# Plaka yazısı; düzene uymayan yazılırken durur ama arabaya geçmez.
var hint:=""
func type(key:String):
	if key=="del":typed=typed.left(-1)
	elif key=="space":typed+=" "
	elif typed.length()<10:typed+=key
	typed=typed.left(10).lstrip(" ")
	settle_plate()
func settle_plate():
	var t=typed.strip_edges()
	var clean=Kit.plate_text(t)
	hint=""
	if t!="" and clean=="":hint="Bu yazı kullanılamaz"
	elif t!="" and int(build.get("plate",1))==1 and not Kit.turkish(clean):hint="Örnek: 34 ABC 123 (il kodu 01-81)"
	var was=build.get("text","")
	if hint!="" or clean=="":build.erase("text")
	else:build.text=clean
	if build.get("text","")!=was:
		save()
		wear()

# Sürgü: parmağın yatay yerine göre 0..1.
func dial(id:String,share:float):
	touched=clock
	share=clampf(share,0.,1.)
	if id=="hue" or id=="shade":
		var c=Shop.colour(car,colour)
		var h=c.h
		var v=shade_of(c)
		if id=="hue":h=minf(share,.999)
		else:v=share
		# Işık: koyudan doygun renge, oradan beyaza doğru.
		var out=shaded(h,v)
		colour=out.to_html(false)
		game.me.car.dress(out,0.,[0.,0.,0.,0.])
		return
	for t in Kit.TUNE:
		if t.id!=id:continue
		knob=id
		var v=roundi(lerpf(least(t),t.most,share))
		if v==int(build.get(id,0)):return
		if v==0:build.erase(id)
		else:build[id]=v
		wear()
static func shaded(h:float,v:float)->Color:return Color.from_hsv(h,.82,lerpf(.12,.9,v*2.)) if v<.5 else Color.from_hsv(h,lerpf(.82,.12,v*2.-1.),lerpf(.9,1.,v*2.-1.))
static func shade_of(c:Color)->float:
	return clampf((c.v-.12)/.78*.5,0.,.5) if c.s>.75 else clampf(.5+(.82-c.s)/.7*.5,.5,1.)
func least(t:Dictionary)->int:return maxi(t.least,-Kit.lowest(Shop.Makes.kind(code()))) if t.id=="height" else t.least
