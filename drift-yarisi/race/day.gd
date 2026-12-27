extends Node
# Günün ve havanın görünen, duyulan yüzü: güneş, gölge, sis perdesi, yıldırım, gök sesi ve bütün
# malzemelere giden mevsim, kar, su. Renkler oyundaki game.gd paint() ile aynı sayılardır; yalnız
# gece büsbütün kararmaz: yarışta yol seçilmelidir.
const L=preload("res://world/land.gd")
const Racer=preload("res://race/racer.gd")
const NIGHT:=Vector3(.15,.18,.275)
const FLOOR:=Vector3(.13,.16,.24)
const FAINT:=.06
const AIR:=[&"daylight",&"soft",&"level",&"gain",&"winter",&"fall",&"spring",&"snow_depth",&"snow_crown",&"thaw_line"]
var game
var veil:=ColorRect.new()
var bolt=preload("res://world/bolt.gd").new()
var sound=preload("res://world/skysound.gd").new()
var sun:=Vector3.ONE
var sun_from:=Vector3.ZERO
# Her değişiklikte artar: arabaların malzemeleri neyi bildiğini bununla anlar.
var stamp:=0
var air_of:=[]
var backdrop:=Vector3.INF
var clock:=0.

func setup(to):
	game=to
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter=Control.MOUSE_FILTER_IGNORE
	veil.material=ShaderMaterial.new()
	veil.material.shader=preload("res://world/mist.gdshader")
	veil.material.set_shader_parameter("grains",preload("res://art/grains.png"))
	veil.hide()
	game.layer.add_child(veil)
	game.add_child(bolt)
	add_child(sound)

# Yeni pist: her şey baştan yollanır.
func fresh():
	air_of=[]
	told.clear()
	backdrop=Vector3.INF
	sun_from=Vector3.ZERO
	sound.place={}

func night()->float:return 1.-smoothstep(-.14,.03,game.sky.climate.sun)
# Yağanın gece ne kadar silindiği; geceler aydınlık tutulduğu için oyundakinden az.
func pitch()->float:return .72*(1.-smoothstep(-.26,-.1,game.sky.climate.sun))

# Aynı değeri yeniden yollamak sürücüye bütün malzemeyi yeniden kopyalatır: yalnız değişen gider.
var told:={}
func tell(m:ShaderMaterial,what:StringName,value):
	var of=told.get(m.get_instance_id())
	if of==null:
		if told.size()>200:told.clear()
		of={}
		told[m.get_instance_id()]=of
	if of.has(what) and of[what]==value:return
	of[what]=value
	m.set_shader_parameter(what,value)

static func fine(v:float,steps:=512.)->float:return roundf(v*steps)/steps

# Açık havada bu saatin ışığı.
static func colour(c)->Vector3:
	var high=c.sun
	var bright=smoothstep(-.12,.24,high)
	var out=NIGHT.lerp(Vector3(.95,.97,1.01).lerp(Vector3.ONE,smoothstep(.35,.75,high)),bright)
	return out+Vector3(.26,.055,-.075)*(1.-smoothstep(.0,.24,absf(high-.02)))*(1.-.7*c.cloud)

func turn_sun():
	var c=game.sky.climate
	var half=acos(clampf(-tan(c.LATITUDE)*tan(.4091*cos(TAU*(c.time-3.)/c.YEAR)),-1.,1.))/TAU*24.
	var across=clampf((c.hour()-12.)/maxf(half,1.),-1.,1.)
	var tall=lerpf(.66,.98,smoothstep(0.,.96,asin(clampf(c.sun,0.,1.))))
	var to=Vector3(-across*1.25,0.,-.96).normalized()*cos(tall)+Vector3.UP*sin(tall)
	# Küçük adımlarla: durmadan dönen güneş gölgelerin kenarını kıpırdatır.
	if sun_from!=Vector3.ZERO and to.angle_to(sun_from)<.006:return
	sun_from=to
	game.light.look_at_from_position(Vector3.ZERO,-to,Vector3.UP)

func paint(dt:float):
	var sky=game.sky
	var c=sky.climate
	var w=sky.weather
	var circuit=game.circuit
	var lamps=game.lamps
	var still=game.mode=="pause"
	w.follow(game.eye_flat(),game.camera.size)
	sun=colour(c)
	sun*=Vector3.ONE.lerp(Vector3(.6,.665,.745),maxf(w.storm,c.cloud*.6))
	# Fırtınadan önce sarı yeşil bir ışık, sonra gün kararır; toz esmer, sıcak soluk, ayaz mavi.
	sun*=Vector3.ONE.lerp(Vector3(.87,.87,.68),c.omen)
	sun*=Vector3.ONE.lerp([Vector3(.66,.67,.69),Vector3(.7,.74,.72),Vector3(.9,.88,.84),Vector3(.6,.64,.7)][c.kind],c.severe)
	sun*=Vector3.ONE.lerp(Vector3(.97,.86,.66),.8*w.dust)
	sun*=Vector3.ONE.lerp(Vector3(1.06,1.,.87),c.heat*smoothstep(0.,.3,c.sun))
	sun*=Vector3.ONE.lerp(Vector3(.95,1.,1.06),c.bitter)
	sun=sun.max(FLOOR)
	var flare=0. if still or game.mode=="garage" else w.sky.light
	sun+=w.sky.tint*flare
	bolt.draw(w.sky.now,flare)
	var hard=0. if flare<=0. else w.sky.hard()
	if hard>0.:
		# O an gölgeler yıldırımdan uzağa düşer.
		sun_from=w.sky.way()
		game.light.look_at_from_position(Vector3.ZERO,-sun_from,Vector3.UP)
	else:turn_sun()
	sun=(sun*4096.).round()/4096.
	if not backdrop.is_equal_approx(sun):
		backdrop=sun
		RenderingServer.set_default_clear_color(Color(.5*sun.x,.52*sun.y,.42*sun.z).clamp())
	lamps.dark=clampf((1.-maxf(sun.x,sun.y)-FAINT)/(1.-FAINT),0.,1.)
	lamps.dim=sky.sight()<.75 or w.rain>.2 or w.snowfall>.2
	lamps.white=clampf(sky.lying/6.,0.,1.)
	lamps.tick(0. if still else dt,game.me,game.racers.filter(func(r):return r!=game.me),circuit.posts,game.eye_flat())
	drape()
	var dark=smoothstep(.55,.86,lamps.dark)
	tell(game.pixel.material,&"lift",fine(1.-.6*dark))
	tell(game.pixel.material,&"haze",Vector3(.8,.84,.9)*sun)
	var breeze=Vector2(w.clock,w.wind.x*(.18+w.gust))
	for m in [circuit.objects,circuit.shade]:m.set_shader_parameter("breeze",breeze)
	tell(circuit.shade,&"winter",fine(c.bare))
	for m in circuit.wet:
		tell(m,&"rain",fine(w.rain))
		tell(m,&"wetness",fine(w.wetness))
		tell(m,&"parched",fine(c.parched))
	tell(circuit.coast,&"ice_line",fine(c.ice))
	tell(circuit.road,&"glaze",fine(game.skin.glaze))
	# Kapalı bir gök hiç gölge bırakmaz.
	var soft=maxf(c.cloud*lerpf(.85,1.,smoothstep(.7,.95,c.cloud)),1.-smoothstep(-.02,.17,c.sun))
	soft=minf(soft,1.-hard)
	game.light.shadow_caster_mask=0 if soft>.95 else 0xffffffff
	var level=sun_from.y
	# Kar yarım santimlik adımlarla.
	var air=[sun,fine(soft),level,clampf(.692/level,.85,1.4),fine(c.bare),fine(c.fall),fine(c.spring),steps(c.white(snappedf(w.pellets,.01))),steps(c.crown),fine(c.thaw_line(),16.)]
	var frosted=c.rime[0]+c.rime[c.BANDS-1]>.02
	if air!=air_of:
		air_of=air
		stamp+=1
		for m in circuit.lit:
			for i in AIR.size():m.set_shader_parameter(AIR[i],air[i])
		if frosted:circuit.objects.set_shader_parameter(&"snow_depth",c.white(snappedf(w.pellets,.01),3.))
		Racer.Trail.paint().set_shader_parameter("daylight",sun)
	for m in circuit.lit+[Racer.Trail.paint()]:lamps.feed(m)
	game.cloud.set_light(sun,lamps)
	# Araba gece büsbütün kararmaz.
	var body=sun.max(Vector3(.86,.93,1.1)*(.6 if game.mode=="garage" else .12))
	for r in game.racers:
		var m=r.car.panels.material
		lamps.feed(m)
		if m.has_meta("lit") and m.get_meta("lit")==[stamp,body]:continue
		m.set_meta("lit",[stamp,body])
		for i in range(1,AIR.size()):m.set_shader_parameter(AIR[i],air[i])
		m.set_shader_parameter("daylight",body)

static func steps(of:PackedFloat32Array)->PackedFloat32Array:
	var out=of.duplicate()
	for i in out.size():out[i]=snappedf(out[i],.05)
	return out

# Sis, toz, savrulan kar ve sıcakta titreyen hava.
func drape():
	var w=game.sky.weather
	var c=game.sky.climate
	# Takip kamerasında sisi derinliğe göre race/view.gd verir.
	veil.visible=game.mode!="garage" and not game.view.deep() and maxf(maxf(w.mist,w.blind),maxf(w.dust,w.swelter))>.018
	if not veil.visible:return
	var m=veil.material
	var lamps=game.lamps
	var screen=game.get_viewport().get_visible_rect().size
	var span=Vector2(screen.x/maxf(1.,screen.y),1.25)*game.camera.size
	m.set_shader_parameter("anchor",game.eye_flat())
	m.set_shader_parameter("span",span)
	# Gece zaten az görünür: perde incelir ki farların yolu seçilsin.
	var thin=1.-.45*smoothstep(.4,.85,lamps.dark)
	m.set_shader_parameter("density",maxf(w.mist*(1.-.5*w.blind),maxf(.5*w.dust,.2*w.swelter))*thin)
	m.set_shader_parameter("blind",w.blind*thin)
	m.set_shader_parameter("drift",w.drift)
	var shining=game.mode in ["drive","grid","pause","end"]
	m.set_shader_parameter("low_lamp",.8 if shining and lamps.dim else 0.)
	m.set_shader_parameter("glare",clampf(maxf(lamps.at[0].w,lamps.at[1].w),0.,1.)*lamps.dark*.3 if shining else 0.)
	if shining:
		var sim=game.me.sim
		var tip=sim.p+Vector2.UP.rotated(sim.yaw)*2.4
		var y=sim.springs.y+.4
		var from=game.camera.unproject_position(Vector3(tip.x,y,tip.y))/screen
		tip+=Vector2.UP.rotated(sim.yaw)
		var further=game.camera.unproject_position(Vector3(tip.x,y,tip.y))/screen
		m.set_shader_parameter("nose",from)
		m.set_shader_parameter("way",((further-from)*span).normalized())
	# Çakan yıldırım perdeyi yarı yarıya aydınlatır: yol o an da seçilsin, göz yorulmasın.
	var sun=self.sun-w.sky.tint*(.55*w.sky.light)
	var grey=Vector3.ONE*(sun.x*.3+sun.y*.5+sun.z*.2)
	var pale=sun.lerp(grey,.45)*Vector3(.8,.86,.91)*(1.+.42*c.severe*minf(1.,w.snowfall))
	pale=pale.lerp(sun*Vector3(.86,.71,.47),smoothstep(0.,.5,w.dust))
	pale=pale.lerp(sun*Vector3(1.02,.95,.8),smoothstep(0.,.6,w.swelter)*(1.-w.mist))
	m.set_shader_parameter("tint",pale+Vector3(.035,.047,.055))

# Yakına düşen yıldırım yere iner, gök gürler. Hava adımının ardından çağrılır.
func thunder():
	var w=game.sky.weather.sky
	for f in w.fresh:
		f.p=somewhere(f.seed)
		var from=f.p-game.eye_flat()
		f.side=from.angle()
		f.far=from.length()
		bolt.strike(f,L.xyz(f.p),game.camera.basis.z)
	w.fresh.clear()
	for f in w.heard:
		if f.far<60. and game.mode=="drive":game.shake=maxf(game.shake,.12)
		if game.store.d.sound:sound.thunder(f,.5 if game.driving() else .8,Vector2.from_angle(f.side).x)
	w.heard.clear()

# Görüntüde bir yer, ama yolun üstü değil.
func somewhere(seed_:int)->Vector2:
	var dice=RandomNumberGenerator.new()
	dice.seed=seed_
	var p=game.eye_flat()
	var deep=game.view.deep()
	var out=Vector2.UP.rotated(game.view.yaw)
	for i in 24:
		# Takip kamerasında ufka, bakılan yana düşer.
		if deep:p=game.eye_flat()+out.rotated(dice.randf_range(-.6,.6))*dice.randf_range(70.,190.)
		else:p=game.eye_flat()+Vector2(dice.randf_range(-.8,.8),dice.randf_range(-.4,.25)/.8)*game.camera.size
		var road=L.road_at(p)
		if road[9]>road[11]+3.:break
	return p

func listen(dt:float):
	if game.store.d.sound and game.mode!="garage":sound.tick(dt,game)
	else:sound.mute()
