extends Node3D
# Electricity of one's own: a generator that burns petrol, roars and draws the dead, and
# what hangs on it - lamps, a fridge, a heater, a battery or a radio on charge. They
# stand on the building grid (life/builds.gd); whatever is within REACH of one that runs
# has current. Run behind closed walls its fumes kill.
const L=preload("res://world/land.gd")
const Items=preload("res://life/items.gd")
const Builds=preload("res://life/builds.gd")
const REACH:=16.
const TANK:=12.
# What one gives, and what each thing takes, watts.
const GIVES:=2200.
const TAKES:={"lamp":60.,"fridge":110.,"heater":1400.,"flood":150.}
const CHARGER:=120.
# A panel in full sun, watts, and what a car battery holds, watt hours. It carries only what
# is small; without a battery everything goes out with the light.
const PANEL:=320.
const STORE:=720.
const SMALL:=["lamp","fridge","flood"]
# What gives current without fuel, and what a wind wheel gives in a storm.
const GREEN:=["solar","turbine"]
const MILL:=520.
const Stead=preload("res://life/stead.gd")
const Batch=preload("res://world/batch.gd")
# Wheels that turn: piece -> [head, blades].
var wheels={}
const Climate=preload("res://world/climate.gd")
# Litres an hour without load and at full load.
const IDLE:=.42
const FULL:=1.25
# How far it is heard, in the open and from behind closed walls.
const ROAR:=78.
const MUFFLED:=44.
const LIGHT:=Vector3(1.,.86,.62)
const LOOP=preload("res://art/generator.ogg")

var life
var game
# Lamps that burn: [point, brightness].
var lit=[]
# Pieces that have current, and the generators that run.
var fed={}
var running=[]
# Panels that give something at the moment.
var shining=[]
var shining_kinds=[]
var owed:=0.
var look:=0.
var known:=-1
# How much of the fumes he has breathed, 0..1.
var fumes:=0.
var told:=0.
var motor:AudioStreamPlayer
var bulbs:MultiMesh
var clock:=0.

func setup(to):
	life=to
	game=to.game
	motor=AudioStreamPlayer.new()
	var loop=LOOP.duplicate()
	loop.loop=true
	motor.stream=loop
	motor.volume_db=-80.
	add_child(motor)
	var ball=SphereMesh.new()
	ball.radius=.075
	ball.height=.15
	ball.radial_segments=8
	ball.rings=4
	var m=StandardMaterial3D.new()
	m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color=Color(1.,.93,.72)
	bulbs=MultiMesh.new()
	bulbs.transform_format=MultiMesh.TRANSFORM_3D
	bulbs.mesh=ball
	bulbs.instance_count=12
	bulbs.visible_instance_count=0
	var node=MultiMeshInstance3D.new()
	node.multimesh=bulbs
	node.material_override=m
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb=AABB(Vector3(-1e5,-1e3,-1e5),Vector3(2e5,2e3,2e5))
	add_child(node)

func warm(aim:Vector3):
	bulbs.set_instance_transform(0,Transform3D(Basis().scaled(Vector3.ONE*.001),aim))
	bulbs.visible_instance_count=1

func cool():
	bulbs.visible_instance_count=0

func clear():
	lit=[]
	fed={}
	running=[]
	shining=[]
	owed=0.
	fumes=0.
	known=-1
	bulbs.visible_instance_count=0
	for k in wheels:wheels[k][0].queue_free()
	wheels.clear()
	motor.stop()

# --- Who has current --------------------------------------------------------------------

func load_of(k:Vector3i)->float:
	var out=0.
	var p=Builds.middle(k)
	for o in life.builds.pieces:
		var q=life.builds.pieces[o]
		if TAKES.has(q.kind) and q.n>=Builds.steps(q.kind) and q.get("on",true) and Builds.middle(o).distance_to(p)<REACH:out+=TAKES[q.kind]
	if life.builds.pieces[k].has("cell"):out+=CHARGER
	return out

func gather():
	known=life.builds.version
	fed={}
	running=[]
	shining=[]
	shining_kinds=[]
	lit=[]
	for k in life.builds.pieces:
		var q=life.builds.pieces[k]
		if q.kind=="generator" and q.n>0 and q.get("on",false):running.append(k)
		if q.kind=="turbine":shining_kinds.append(k)
		if q.kind in GREEN and q.n>0 and q.get("live",false):shining.append(k)
	if running.is_empty() and shining.is_empty():return
	for k in life.builds.pieces:
		var q=life.builds.pieces[k]
		if not TAKES.has(q.kind) or q.n<Builds.steps(q.kind) or not q.get("on",true):continue
		var p=Builds.middle(k)
		if running.any(func(g):return Builds.middle(g).distance_to(p)<REACH) or q.kind in SMALL and shining.any(func(g):return Builds.middle(g).distance_to(p)<REACH):
			fed[k]=true
			# Each: where, and how strong and how high over the ground.
			if q.kind=="lamp":lit.append([p+head(q),Vector2(1.,2.1)] if not q.has("room") else [q.pos,Vector2(.9,q.level-L.y(q.pos)+1.7)])
			elif q.kind=="flood":lit.append([p+Vector2(Builds.NEXT[q.turn])*1.6,Vector2(2.1,3.4)])

# Where the bulb hangs, seen from the middle of its cell.
static func head(q:Dictionary)->Vector2:
	return Vector2(Builds.NEXT[q.turn])*.42

func current(k:Vector3i)->bool:
	if known!=life.builds.version:gather()
	return fed.has(k)

# Watts of what a panel has to carry: a generator that runs takes it off its hands.
func small_load(k:Vector3i)->float:
	var out=0.
	var p=Builds.middle(k)
	for o in life.builds.pieces:
		var q=life.builds.pieces[o]
		if not q.kind in SMALL or q.n<Builds.steps(q.kind) or not q.get("on",true):continue
		var at=Builds.middle(o)
		if at.distance_to(p)<REACH and not running.any(func(g):return Builds.middle(g).distance_to(at)<REACH):out+=TAKES[q.kind]
	return out

# How much of its best a panel gives now: high sun and a clear sky, and no snow on it.
func sunshine()->float:
	var c=game.climate
	return smoothstep(.0,.55,Climate.sun_at(life.time))*(1.-.78*c.cloud)*(1.-.85*smoothstep(2.,10.,c.snow_over(game.felt_chill)))

# The same of a wheel: nothing in a calm, by night as by day.
func breeze()->float:
	return smoothstep(.06,1.05,absf(game.weather.wind.x)+.35*game.weather.gust)

func gives(q:Dictionary)->float:
	return (PANEL*sunshine() if q.kind=="solar" else MILL*breeze())*q.get("hp",1.)

func shine(h:float):
	for k in life.builds.pieces.keys():
		var q=life.builds.pieces[k]
		if not q.kind in GREEN or q.n<Builds.steps(q.kind):continue
		var makes=gives(q)
		var takes=small_load(k)
		var live=makes>=maxf(20.,takes)
		if q.has("cell"):
			var c=q.cell
			var before=c.charge
			c.charge=clampf(snappedf(c.charge+(makes-takes)*h/(STORE*maxf(.3,c.get("health",1.))),.0001),0.,1.)
			live=live or c.charge>.02
			if before<1. and c.charge>=1.:tell("Panelin aküsü doldu" if q.kind=="solar" else "Türbinin aküsü doldu",k)
		if makes>20.:charge_radio(k,h)
		if live!=q.get("live",false):
			q.live=live
			life.builds.touch(k)
			if not live and takes>0.:tell(("Güneş paneli yetmiyor: akü boş" if q.has("cell") else "Güneş gitti, panel durdu. Akü takılırsa gece de yeter") if q.kind=="solar" else ("Rüzgâr zayıf, akü boş" if q.has("cell") else "Rüzgâr kesildi, türbin durdu. Akü takılırsa saklar"),k)

# A hand radio is on the cable while he is about.
func charge_radio(k:Vector3i,h:float):
	for i in life.bag:
		if (i.id in life.kit.CHARGED or life.tools.MOTORS.get(i.id,{}).get("on","")=="charge") and i.get("charge",0.)<1. and life.here().distance_to(Builds.middle(k))<REACH:i.charge=minf(1.,snappedf(i.get("charge",0.)+h*.5,.001))

# Watts of warmth the heaters give in these cells.
func warmth_in(cells:Array)->float:
	if known!=life.builds.version:gather()
	var out=0.
	for k in fed:
		if life.builds.pieces.has(k) and life.builds.pieces[k].kind=="heater" and Vector2i(k.x,k.y) in cells:out+=TAKES.heater
	return out

# A burning lamp near enough to read by.
func lamp_near(p:Vector2,reach:float)->bool:
	return lit.any(func(l):return l[0].distance_to(p)<reach)

# Taken up from the ground it keeps what is in its tank.
func claim(kind:String,p:Vector2)->Dictionary:
	if kind!="generator":return {}
	for things in life.builds.around(p):
		for i in things:
			if i.id=="generator":return {"petrol":i.get("petrol",0.),"motor":i.get("wear",.8),"on":false}
	return {"petrol":0.,"motor":.8,"on":false}

# What a piece is as a thing again.
static func thing_of(q:Dictionary)->Array:
	var out=[]
	match q.kind:
		"generator":
			out.append(Items.make("generator",1,{"petrol":q.get("petrol",0.),"wear":q.get("motor",.8)}))
			if q.has("cell"):out.append(q.cell)
		"fridge":out.append(Items.make("coolbox"))
		"heater":out.append(Items.make("heater"))
		"solar":
			out.append(Items.make("solar"))
			if q.has("cell"):out.append(q.cell)
		"lamp":out.append(Items.make("bulb"))
		"flood":out.append(Items.make("lamp",2))
		"turbine":
			out.append(Items.make("dynamo"))
			out.append(Items.make("circuit"))
			if q.has("cell"):out.append(q.cell)
	if q.kind!="generator":out.append(Items.make("wire"))
	return out

# --- By the hour ------------------------------------------------------------------------

func hours(h:float):
	breathe(h)
	owed+=h
	if owed<.1:return
	h=owed
	owed=0.
	if known!=life.builds.version:gather()
	shine(h)
	for k in running.duplicate():
		var q=life.builds.pieces.get(k)
		if q==null:continue
		var share=load_of(k)/GIVES
		if share>1.:
			halt(k,"Jeneratör zorlandı ve sustu: çok fazla alet bağlı")
			continue
		q.petrol=maxf(0.,q.petrol-h*lerpf(IDLE,FULL,share))
		q.motor=maxf(0.,q.motor-h/420.*(1.+share))
		if q.has("cell"):
			var c=q.cell
			var before=c.charge
			c.charge=minf(1.,snappedf(c.charge+h/5.,.001))
			if before<1. and c.charge>=1.:tell("Akü doldu",k)
		charge_radio(k,h)
		life.sound(Builds.middle(k),MUFFLED if closed(k)>.6 else ROAR)
		if q.petrol<=0.:halt(k,"Jeneratörün yakıtı bitti")
		elif q.motor<.3 and life.dice.randf()<h*.1*(1.-q.motor/.3):halt(k,"Jeneratör tekleyip durdu, bakım istiyor")

func halt(k:Vector3i,text:String):
	life.builds.pieces[k].on=false
	life.builds.touch(k)
	tell(text,k)

func tell(text:String,k:Vector3i):
	if life.here().distance_to(Builds.middle(k))<40. and life.over=="":life.say(text,6.)

# How shut in it stands, 0 in the open .. 1.
func closed(k:Vector3i)->float:
	var r=life.builds.room_at(Builds.middle(k))
	return 0. if r.is_empty() else r.closed*r.roofed

func breathe(h:float):
	var here=life.builds.room_at(life.here())
	var bad=0.
	if not here.is_empty() and not life.up_high():
		for k in running:
			if Vector2i(k.x,k.y) in here.cells:bad=maxf(bad,here.closed*here.roofed)
	fumes=clampf(fumes+h*(bad*1.1 if bad>.35 else -1.6),0.,1.)
	if fumes<.25:return
	told-=h
	if life.body.asleep and bad>.35:life.wake("Başın zonkluyor. Egzoz! Dışarı çık")
	if told<=0. and bad>.35:
		told=.12
		life.say("Başın dönüyor: egzoz doluyor, dışarı çık",6.)
		game.fx.play_sound("cough",.5)
	if fumes>.6:
		life.body.health-=h*1.1*(fumes-.5)
		life.body.breath=minf(life.body.breath,.4)
		if life.body.health<=0.:
			life.body.health=0.
			life.body.dead="Egzoz zehirlenmesi"
			life.die("Egzoz zehirlenmesi")

# --- Close by ---------------------------------------------------------------------------

# Heads look into the wind and turn as fast as it blows.
func spin(dt:float):
	var at=life.here()
	for k in wheels.keys():
		if not life.builds.pieces.has(k) or Builds.middle(k).distance_to(at)>75.:
			wheels[k][0].queue_free()
			wheels.erase(k)
	for k in shining_kinds:
		var q=life.builds.pieces.get(k)
		if q==null or q.n<Builds.steps("turbine") or Builds.middle(k).distance_to(at)>70.:continue
		if not wheels.has(k):
			var head=Node3D.new()
			add_child(head)
			head.position=L.xyz(Builds.middle(k),Stead.HUB)
			var b=Batch.new()
			Stead.nacelle(b)
			b.put(head,life.builds.mat)
			b=Batch.new()
			Stead.blades(b)
			var rotor=b.put(head,life.builds.mat)
			rotor.position.x=.42
			wheels[k]=[head,rotor]
		var w=wheels[k]
		w[0].rotation.y=lerp_angle(w[0].rotation.y,(PI if game.weather.wind.x>0. else 0.)+.18*sin(clock*.4+k.x),minf(1.,dt*.7))
		w[1].rotation.x+=dt*(.25+9.*breeze())

func step(dt:float):
	clock+=dt
	spin(dt)
	look-=dt
	if look<=0.:
		look=.3
		if known!=life.builds.version:gather()
	var gain=0.
	var p=life.here()
	for k in running:
		var q=life.builds.pieces.get(k)
		if q==null:continue
		var d=Builds.middle(k).distance_to(p)
		gain=maxf(gain,.75*pow(1.-clampf(d/62.,0.,1.),2.2)*(.5 if closed(k)>.6 else 1.))
	if DisplayServer.get_name()=="headless":return
	if gain<=.002:
		if motor.playing:motor.stop()
		return
	if not motor.playing:motor.play(life.dice.randf()*3.)
	motor.volume_db=lerpf(motor.volume_db,linear_to_db(gain),minf(1.,dt*6.))
	motor.pitch_scale=1.+.015*sin(clock*2.1)

func draw():
	var n=0
	for l in lit:
		if n>=bulbs.instance_count:break
		if l[0].distance_squared_to(life.here())>8100.:continue
		if l[1].x>1.5:continue
		bulbs.set_instance_transform(n,Transform3D(Basis(),L.xyz(l[0],HIGH-.16 if l[1].x==1. else l[1].y)))
		n+=1
	bulbs.visible_instance_count=n

# --- What can be done -------------------------------------------------------------------

func has_petrol()->bool:
	var b=life.cars.thing("canister",func(i):return i.get("petrol",0.))
	return not b.is_empty() and b[1].get("petrol",0.)>.1

func empty_battery()->Dictionary:
	for i in life.bag:
		if i.id=="battery" and i.get("charge",0.)<.97:return i
	return {}

func offers(p:Vector2)->Array:
	var out=[]
	var b=life.builds
	var found=b.at_hand(p,func(q):return q.kind=="generator" and q.n>0)
	if not found.is_empty():
		var k=found[0]
		var q=b.pieces[k]
		if q.on:out.push_front(life.offer("switch","DURDUR","Jeneratör, %.1f L"%q.petrol,k))
		elif q.petrol>0.:out.push_front(life.offer("pull","ÇALIŞTIR","Jeneratör, %.1f L"%q.petrol,k))
		if q.petrol<TANK-.3 and has_petrol():out.append(life.offer("refuel","YAKIT KOY","%.1f / %d L"%[q.petrol,TANK],k))
		if q.has("cell"):out.append(life.offer("cell","AKÜYÜ AL","%%%d dolu"%roundi(q.cell.charge*100.),k))
		elif not empty_battery().is_empty():out.append(life.offer("cell","AKÜ TAK","Dört beş saatte dolar",k))
		if q.motor<.75 and life.works.power("wrench")>0.:out.append(life.offer("service","BAKIM YAP","Motor %%%d"%roundi(q.motor*100.),k))
		out.append(life.offer("tell","BAK","Jeneratör",describe(k,q)))
	found=b.at_hand(p,func(q):return q.kind in GREEN and q.n>=Builds.steps(q.kind))
	if not found.is_empty():
		var k=found[0]
		var q=b.pieces[k]
		if q.has("cell"):out.append(life.offer("cell","AKÜYÜ AL","%%%d dolu"%roundi(q.cell.charge*100.),k))
		elif not spare().is_empty():out.append(life.offer("cell","AKÜ TAK","Gündüz dolar, gece verir" if q.kind=="solar" else "Rüzgârda dolar, sakinde verir",k))
		out.append(life.offer("tell","BAK",Builds.KIND[q.kind].name,sun_words(k,q)))
	found=b.at_hand(p,func(q):return q.kind=="fridge" and q.n>=Builds.steps("fridge"))
	if not found.is_empty():
		var q=b.pieces[found[0]]
		if not q.has("store"):q.store=[]
		out.append(life.offer("store","BUZDOLABI","%s, %.0f kg"%["soğutuyor" if current(found[0]) else "elektrik yok",Items.weight(q.store)],found[0]))
	found=b.at_hand(p,func(q):return q.kind in ["lamp","heater","flood"] and q.n>=Builds.steps(q.kind))
	if not found.is_empty():
		var q=b.pieces[found[0]]
		out.append(life.offer("flick","KAPAT" if q.get("on",true) else "AÇ","%s%s"%[Builds.KIND[q.kind].name,"" if current(found[0]) or not q.get("on",true) else ", elektrik yok"],found[0]))
	return out

# Any battery will do for a panel, a full one too.
func spare()->Dictionary:
	for i in life.bag:
		if i.id=="battery":return i
	return {}

func sun_words(k:Vector3i,q:Dictionary)->String:
	return "Şu an %d W veriyor, bağlı yük %d W. %s"%[roundi(gives(q)),roundi(small_load(k)),"Akü %%%d dolu"%roundi(q.cell.charge*100.) if q.has("cell") else "Akü takarsan gece de yeter"]

func describe(k:Vector3i,q:Dictionary)->String:
	var watts=load_of(k)
	var left=q.petrol/lerpf(IDLE,FULL,minf(1.,watts/GIVES))
	return "Motor %%%d, depo %.1f L: %d saat yeter. Bağlı yük %d / %d W. %s"%[roundi(q.motor*100.),q.petrol,int(left),watts,GIVES,"Kapalı yerde çalıştırma" if closed(k)>.3 else "Sesi uzaktan duyulur"]

# The cord is pulled; a worn or cold one needs more than one go.
func pull(k:Vector3i):
	var q=life.builds.pieces.get(k)
	if q==null:return
	var luck=lerpf(.3,.95,smoothstep(.1,.7,q.motor))*(1. if game.climate.air_at(game.felt_chill)>-4. else .6)+.15*life.skills.share("motor")
	life.body.breath=maxf(0.,life.body.breath-.12)
	if life.dice.randf()>luck:
		life.say("Tutuşmadı, bir daha çek")
		game.fx.play_sound("grind",.2,.7)
		return
	q.on=true
	life.builds.touch(k)
	gather()
	game.fx.play_sound("starter",.4,1.3)
	life.sound(Builds.middle(k),ROAR)
	if closed(k)>.35:life.say("Egzoz içeride birikiyor! Bunu dışarı koy",7.)
	elif load_of(k)<=0.:life.say("Çalıştı. %d metre içindeki aletlere elektrik verir"%REACH,6.)

func switch(k:Vector3i):
	var q=life.builds.pieces.get(k)
	if q==null:return
	q.on=false
	life.builds.touch(k)
	gather()

func flick(k:Vector3i):
	var q=life.builds.pieces.get(k)
	if q==null:return
	q.on=not q.get("on",true)
	life.builds.touch(k)
	gather()
	game.fx.play_sound("knap",.2,1.8)

func refuel(k:Vector3i):
	var q=life.builds.pieces.get(k)
	var b=life.cars.thing("canister",func(i):return i.get("petrol",0.))
	if q==null or b.is_empty():return
	var some=minf(b[1].get("petrol",0.),TANK-q.petrol)
	b[1].petrol=snappedf(b[1].petrol-some,.01)
	q.petrol=snappedf(q.petrol+some,.01)
	life.say("Depoda %.1f litre"%q.petrol)
	game.fx.play_sound("splash",.2,1.6)

func cell(k:Vector3i):
	var q=life.builds.pieces.get(k)
	if q==null:return
	if q.has("cell"):
		if life.gain(q.cell):q.erase("cell")
		if q.kind in GREEN:shine(0.)
		return
	var i=spare() if q.kind in GREEN else empty_battery()
	if i.is_empty():return
	life.remove(i)
	i.n=1
	q.cell=i
	if q.kind in GREEN:shine(0.)
	life.say("Akü bağlandı" if q.kind in GREEN else "Akü bağlandı%s"%("" if q.on else ", jeneratörü çalıştır"))

func service(k:Vector3i):
	var q=life.builds.pieces.get(k)
	if q==null:return
	q.motor=minf(1.,q.motor+.3+.25*life.skills.share("motor"))
	life.works.wear_out("wrench",4)
	life.say("Motor %%%d"%roundi(q.motor*100.))

# --- Drawing ----------------------------------------------------------------------------

const HIGH:=2.5

static func model(b,c:Vector3,out:Vector3,q:Dictionary):
	var side=out.cross(Vector3.UP)
	var way=Basis(side,Vector3.UP,out)
	b.tag=Vector2(5.,.2)
	match q.kind:
		"generator":
			var steel=Color("3a4046")
			# A tube frame with tank, motor and panel in it.
			for s in [-1.,1.]:
				var at=c+out*.24*s
				b.rod(at-side*.36,at-side*.36+Vector3(0,.56,0),.022,steel,5,.022)
				b.rod(at+side*.36,at+side*.36+Vector3(0,.56,0),.022,steel,5,.022)
				b.rod(at-side*.36+Vector3(0,.56,0),at+side*.36+Vector3(0,.56,0),.022,steel,5,.022)
				b.rod(at-side*.36+Vector3(0,.05,0),at+side*.36+Vector3(0,.05,0),.022,steel,5,.022)
			for s in [-1.,1.]:b.rod(c+side*.36*s-out*.24+Vector3(0,.56,0),c+side*.36*s+out*.24+Vector3(0,.56,0),.022,steel,5,.022)
			b.box(c+Vector3(0,.47,0),Vector3(.6,.17,.42),Color("b5392c"),way)
			b.rod(c+Vector3(0,.55,0),c+Vector3(0,.6,0),.045,Color("23272b"),8,.045)
			b.box(c-side*.13+Vector3(0,.23,0),Vector3(.3,.28,.36),Color("5d646b"),way)
			for i in 4:b.box(c-side*.13+Vector3(0,.13+.06*i,0),Vector3(.33,.018,.39),Color("7b8289"),way)
			b.rod(c+side*.05+Vector3(0,.23,0),c+side*.32+Vector3(0,.23,0),.13,Color("8a9096"),9,.13)
			b.box(c+out*.235+side*.12+Vector3(0,.25,0),Vector3(.26,.2,.03),Color("22282d"),way)
			for i in 2:b.box(c+out*.255+side*(.06+.11*i)+Vector3(0,.24,0),Vector3(.06,.06,.015),Color("d7d2c4"),way)
			b.box(c+out*.255+side*.21+Vector3(0,.31,0),Vector3(.03,.03,.02),Color("58c26a") if q.get("on",false) else Color("8a2f28"),way)
			b.rod(c-side*.3-out*.2+Vector3(0,.3,0),c-side*.46-out*.2+Vector3(0,.33,0),.04,Color("6d5348"),6,.035)
		"solar":
			# A dark sheet of cells in a tin frame, tilted on two legs.
			var up=(Vector3.UP*.82+out*.57).normalized()
			var lean=Basis(side,up,side.cross(up).normalized())
			var mid=c+Vector3(0,.72,0)
			b.box(mid,Vector3(1.24,.05,.86),Color("8d949a"),lean)
			for x in 4:for z in 3:b.box(mid+lean*Vector3((x-1.5)*.29,.03,(z-1)*.26),Vector3(.265,.02,.235),Color("1d2f52") if (x+z)%2 else Color("243a63"),lean)
			for s in [-1.,1.]:
				b.rod(c+side*.5*s-out*.26,c+side*.5*s-out*.26+Vector3(0,.92,0),.025,Color("5d646b"),5,.022)
				b.rod(c+side*.5*s+out*.26,c+side*.5*s+out*.26+Vector3(0,.5,0),.025,Color("5d646b"),5,.022)
			if q.has("cell"):b.box(c-out*.1+Vector3(0,.14,0),Vector3(.34,.24,.2),Color("23272b"),way)
		"lamp":
			var wood=Color("6b4c33")
			if q.has("room"):
				# Indoors: a stand with a shade of cloth.
				b.rod(c+Vector3(0,.01,0),c+Vector3(0,.05,0),.17,wood*.8,10,.15)
				b.rod(c+Vector3(0,.05,0),c+Vector3(0,1.5,0),.02,Color("7a6a4c"),6,.018)
				if q.n<2:return
				b.rod(c+Vector3(0,1.42,0),c+Vector3(0,1.72,0),.2,Color("e2cf9f"),10,.13)
				b.rod(c+Vector3(0,1.42,0),c+Vector3(0,1.44,0),.205,Color("a5793f"),10,.205)
				return
			b.rod(c-Vector3(0,.35,0),c+Vector3(0,HIGH+.12,0),.055,wood,6,.045)
			if q.n<2:return
			b.rod(c+Vector3(0,HIGH-.35,0),c+out*.3+Vector3(0,HIGH,0),.022,wood*.9,4,.02)
			b.rod(c+Vector3(0,HIGH,0),c+out*.45+Vector3(0,HIGH,0),.026,wood,5,.024)
			b.rod(c+out*.42+Vector3(0,HIGH-.02,0),c+out*.42+Vector3(0,HIGH-.12,0),.05,Color("2f3a40"),8,.17)
			b.box(c+out*.42+Vector3(0,HIGH-.16,0),Vector3.ONE*.09,Color("e9e2c8"),way)
			b.rod(c+side*.06,c+side*.05+Vector3(0,HIGH-.02,0),.012,Color("1f2326"),4,.012)
		"fridge":
			var white=Color("d8dad2")
			b.box(c+Vector3(0,.52,0),Vector3(.62,.98,.58),white,way)
			b.box(c+out*.3+Vector3(0,.52,0),Vector3(.6,.95,.03),white*1.06,way)
			b.box(c+out*.325+side*.22+Vector3(0,.7,0),Vector3(.03,.26,.03),Color("7f878c"),way)
			b.box(c+Vector3(0,.02,0),Vector3(.56,.05,.5),Color("2a2e31"),way)
			b.box(c+out*.32-side*.2+Vector3(0,.9,0),Vector3(.12,.05,.01),Color("4c86a8"),way)
		"heater":
			b.box(c+Vector3(0,.26,0),Vector3(.66,.42,.16),Color("c9c3b2"),way)
			var hot=Color("e8662a") if q.get("on",true) else Color("6d5a4e")
			for i in 3:b.box(c+out*.085+Vector3(0,.16+.1*i,0),Vector3(.56,.035,.02),hot,way)
			for s in [-1.,1.]:b.box(c+side*.26*s+Vector3(0,.03,0),Vector3(.05,.06,.26),Color("3a4046"),way)
