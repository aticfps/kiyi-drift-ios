extends Node3D
# What comes over the land from outside: a helicopter that circles whoever it sees and
# wakes every one of the dead for hundreds of metres, now and then with a crate for him; and
# the great horde, dozens of them walking from one end of the country to the other.
const L=preload("res://world/land.gd")
const Items=preload("res://life/items.gd")
const Batch=preload("res://world/batch.gd")
const Undead=preload("res://life/undead.gd")
const LOOP=preload("res://art/heli.ogg")
const HIGH:=11.
const ROUND:=12.
# Seconds it stays over him, and how long it looks for one it has lost.
const STAYS:=85.
const LOOKS:=22.
const HEARD:=230.

# Whether anything comes by itself; the checks of other things turn it off.
static var share:=1.

var life
var game
# {"p","was","yaw","v","left","lost","over","turn","gift"} while one is about.
var heli={}
# {"from","way","at","left","wait","seen"} while the horde passes.
var march={}
# Day the next one comes.
var due={}
# {"p","open","day","fall"}: crates that came down.
var crates=[]
var nodes=[]
var model:Node3D
var rotor:Node3D
var motor:AudioStreamPlayer
var hum:=0.
var call_in:=0.
var dice=RandomNumberGenerator.new()

func setup(to):
	life=to
	game=to.game
	dice.seed=303
	motor=AudioStreamPlayer.new()
	var loop=LOOP.duplicate()
	loop.loop=true
	motor.stream=loop
	motor.volume_db=-80.
	add_child(motor)

func clear():
	heli={}
	march={}
	due={}
	crates=[]
	hum=0.
	motor.stop()
	for n in nodes:n.queue_free()
	nodes.clear()
	if model!=null:model.queue_free()
	model=null
	rotor=null

func pack()->Dictionary:
	return {"due":due,"crates":crates}

func unpack(from:Dictionary):
	clear()
	due=from.get("due",{})
	crates=from.get("crates",[])

# --- When -------------------------------------------------------------------------------

func hours(_h:float):
	if share<=0. or life.over!="":return
	if due.is_empty():
		var first=maxf(life.began,life.time-4.)
		due={"heli":snappedf(first+dice.randf_range(5.5,8.5),.01),"march":snappedf(first+dice.randf_range(9.,13.),.01)}
	if not heli.is_empty() or not march.is_empty():return
	if life.time>=due.heli and game.climate.sun>.2 and game.climate.severe<.2 and not game.climate.storm>.6:
		due.heli=snappedf(life.time+dice.randf_range(9.,15.),.01)
		fly_in()
	elif life.time>=due.march and life.undead.many>0. and life.person.k("dead")>0. and not life.swimming:
		due.march=snappedf(life.time+dice.randf_range(10.,17.),.01)
		set_out()

# What the radio knows of it.
func news()->Array:
	var out=[]
	if due.is_empty():return out
	var t=due.heli-life.time
	if t<1.4:out.append("Duyuru: %s bölge üzerinde keşif uçuşu yapılacak. Açıkta kalmayın, ses sürüleri çeker."%("bugün" if floorf(due.heli)<=floorf(life.time) else "yarın"))
	t=due.march-life.time
	if t<1.6 and life.person.k("dead")>0.:out.append("UYARI: Çok büyük bir sürü bu bölgeye iniyor, %s geçmesi bekleniyor. Işık yakmayın, içeride ve sessiz kalın."%("bugün" if floorf(due.march)<=floorf(life.time) else "yarın"))
	if life.blaze.dryness()>.6:out.append("Yangın tehlikesi yüksek: açıkta yanan ateşin başından ayrılmayın.")
	return out

# --- The helicopter ---------------------------------------------------------------------

func fly_in():
	var here=life.here()
	var from=Vector2.from_angle(dice.randf()*TAU)
	heli={"p":here+from*210.,"was":here+from*210.,"yaw":Vector2.UP.angle_to(-from),"v":-from*24.,"left":STAYS,"lost":0.,"over":here,"turn":1. if dice.randf()<.5 else -1.,"gift":false,"seen":false}
	call_in=2.
	if life.body.asleep:life.wake("Helikopter sesiyle uyandın")
	else:life.stop()
	life.say("%s helikopter sesi geliyor. Görürse tepende döner, zombiler sese gelir"%life.wild.side(from),9.)

# Whether it makes him out from up there.
func sees()->bool:
	if life.house.inside or life.hidden() and not life.driving() or life.over!="":return false
	if life.overhead()>.5 or life.home.get("kind","")=="lean":return false
	if life.canopy>.55 and (life.low or game.walker.going<.3):return false
	return true

func signalling()->bool:
	return life.flare>0. or life.fires.list.any(func(f):return f.lit and not f.has("camp") and f.p.distance_to(life.here())<14.)

func fly(dt:float):
	var h=heli
	h.was=h.p
	var here=life.here()
	var d=h.p.distance_to(here)
	if d<70. and sees():
		if h.lost>4. and h.seen:life.say("Helikopter seni yeniden gördü",4.)
		h.lost=0.
		h.over=here
		h.seen=true
	else:h.lost+=dt
	var near=h.p.distance_to(h.over)<ROUND*2.6+22.
	if near:h.left-=dt
	var going=h.left<=0. or h.lost>LOOKS and near
	var want=Vector2.ZERO
	if going or h.has("away"):
		if not h.has("away"):
			h.away=h.v.normalized()
			if h.seen and h.lost>LOOKS and life.over=="":life.deeds.win("heli")
			life.say("Helikopter uzaklaşıyor" if h.seen else "Helikopter seni görmeden geçti",5.)
		want=h.away*27.
	else:
		var mid=h.over
		# One it has lost it looks for in a wider and wider round.
		var wide=ROUND+minf(22.,h.lost*1.6)
		var out=h.p-mid
		if out.length()>wide*2.2:want=-out.normalized()*24.
		else:
			var side=out.normalized().orthogonal()*h.turn
			want=(side+out.normalized()*clampf((wide-out.length())/wide,-1.,1.)).normalized()*11.
	h.v=h.v.move_toward(want,dt*11.)
	h.p+=h.v*dt
	h.yaw=lerp_angle(h.yaw,Vector2.UP.angle_to(h.v),1.-exp(-dt*1.6))
	call_in-=dt
	if call_in<=0. and d<150.:
		call_in=7.
		life.undead.hear(h.p,HEARD if near else 110.)
		frighten(h.p)
	if near and not h.gift and h.left<STAYS*.55 and h.seen and h.lost<1.:
		h.gift=true
		# Smoke or a torch tells them that he is alive; without it they are not sure.
		if dice.randf()<(.95 if signalling() else .22):drop()
	if h.has("away") and h.p.distance_to(here)>230.:heli={}

func frighten(p:Vector2):
	for h in life.wild.herds.values():
		for a in h.list:
			if a.mood!="flee" and a.p.distance_to(p)<55.:
				life.wild.alarm(h,a,p)
				break

# --- Crates -----------------------------------------------------------------------------

func drop():
	var here=life.here()
	for i in 40:
		var p=here+Vector2.from_angle(dice.randf()*TAU)*dice.randf_range(12.,30.)
		if L.dist(p)<3. or L.slope(p).length()>.4 or game.scene.solids_near(p,2.5).any(func(o):return p.distance_to(Vector2(o.x,o.y))<o.z+1.1) or life.house.nearest(p,1.5)!=null:continue
		crates.append({"p":p.snappedf(.01),"open":false,"day":snappedf(life.time,.01),"fall":HIGH-3.})
		life.say("Helikopterden sandık atıldı! %s, haritada işaretli"%life.wild.side(p-here),8.)
		return

static func inside(r:RandomNumberGenerator)->Array:
	var out=[Items.make("bandage",r.randi_range(3,5)),Items.make("biscuits",3),Items.make("beans",r.randi_range(3,5)),Items.make("clean_water",2),Items.make("matches"),Items.make("chocolate",r.randi_range(1,3))]
	for q in [["antibiotic",1,.7],["painkiller",1,.6],["rounds",12,.6],["shells",8,.45],["radio",1,.25],["blanket",1,.5],["flashlight",1,.4],["pistol",1,.18],["vitamins",1,.5],["cartridges",8,.35],["gun_oil",1,.3],["scope",1,.12]]:
		if Items.DEF.has(q[0]) and r.randf()<q[2]:out.append(Items.make(q[0],q[1]))
	return out

func offers(p:Vector2)->Array:
	for c in crates:
		if not c.open and c.get("fall",0.)<=0. and c.p.distance_to(p)<1.9:return [life.offer("unpack","SANDIĞI AÇ","Yardım sandığı",c)]
	return []

func unpack_crate(c:Dictionary):
	if c.open:return
	c.open=true
	life.deeds.crate(c)
	var r=RandomNumberGenerator.new()
	r.seed=hash(Vector2i(roundi(c.p.x),roundi(c.p.y)))
	var things=inside(r)
	var back=(life.here()-c.p).normalized()
	life.leave_at(c.p+back*1.2,things)
	game.fx.play_sound("crush",.3,1.4)
	life.say("Sandıktan çıkanlar yanına döküldü",4.)
	refresh()

func discs(p:Vector2)->Array:
	return crates.filter(func(c):return c.p.distance_to(p)<30. and c.get("fall",0.)<=0.).map(func(c):return Vector3(c.p.x,c.p.y,.62))

func marks()->Array:
	return crates.filter(func(c):return not c.open).map(func(c):return ["crate",c.p,"Sandık"])

func refresh():
	for n in nodes:n.queue_free()
	nodes.clear()

# --- The great horde --------------------------------------------------------------------

func set_out(many:=0):
	var from=Vector2.from_angle(dice.randf()*TAU)
	var n=many if many>0 else roundi(dice.randf_range(45.,75.)*clampf(life.person.k("dead"),.4,1.5))
	march={"way":-from,"at":life.here()+from.orthogonal()*dice.randf_range(-14.,14.),"left":n,"all":n,"wait":45.,"moan":0.}
	life.deeds.marching()
	life.onair.saw(-from)
	if life.body.asleep:life.wake("Yerden gelen bir uğultuyla uyandın")
	else:life.stop()
	life.say("%s derin bir uğultu geliyor. Büyük sürü yaklaşıyor: saklan, ışığı söndür"%life.wild.side(from),10.)

func walk(dt:float):
	var m=march
	var here=life.here()
	m.moan-=dt
	if m.moan<=0.:
		m.moan=dice.randf_range(1.2,3.)
		var gain=.25+.55*(1.-m.wait/45.) if m.wait>0. else .75
		life.undead.throats.far_off(-m.way,gain)
	if m.wait>0.:
		m.wait-=dt
		return
	var u=life.undead
	if m.left>0 and u.list.size()<Undead.MOST+14:
		m.pause=m.get("pause",0.)-dt
		if m.pause<=0.:
			m.pause=dice.randf_range(.5,1.1)
			for i in 2:
				if m.left<=0:break
				m.left-=1
				var off=m.way.orthogonal()*clampf(dice.randfn(0.,8.),-20.,20.)
				# Where they come into view, on their line past the place he heard them from.
				var along=(here-m.at).dot(m.way)
				var p=m.at+m.way*(clampf(along,-60.,60.)-46.-dice.randf()*6.)+off
				if p.distance_to(here)<30.:continue
				for tries in 6:
					if u.good(p):
						var z=u.rise(p,u.kind_for(dice.randf()),dice.randi()%997)
						z.yaw=Vector2.UP.angle_to(m.way)
						z.aim=z.yaw
						z.march=m.at+m.way*110.+off*1.2
						break
					p+=Vector2(dice.randf()-.5,dice.randf()-.5)*5.
	elif m.left<=0 and m.get("last",0.)<150. and u.list.any(func(z):return z.has("march") and z.p.distance_to(here)<70.):m.last=m.get("last",0.)+dt
	elif m.left<=0:
		# Whoever is held up somewhere stays there.
		for z in u.list:z.erase("march")
		march={}
		life.deeds.marched()
		life.say("Uğultu uzaklaştı, büyük sürü geçti",6.)

# --- Every step -------------------------------------------------------------------------

func step(dt:float):
	if life.haste>30.:
		if not heli.is_empty() or not march.is_empty():life.stop()
	if not heli.is_empty():fly(dt)
	if not march.is_empty():walk(dt)
	for c in crates:
		if c.get("fall",0.)<=0.:continue
		c.fall=maxf(0.,c.fall-dt*2.6)
		if c.fall<=0.:
			c.erase("fall")
			game.fx.play_sound("thud",.7*(1.-smoothstep(5.,60.,c.p.distance_to(life.here()))),.7)
			refresh()
	if not crates.is_empty():
		var old=crates.size()
		crates=crates.filter(func(c):return life.time-c.day<(3. if c.open else 12.))
		if crates.size()!=old:refresh()

# --- Shown ------------------------------------------------------------------------------

func draw(dt:float):
	var goal=0.
	if not heli.is_empty():
		var h=heli
		if model==null:raise()
		var p=h.was.lerp(h.p,Engine.get_physics_interpolation_fraction())
		var d=p.distance_to(life.here())
		model.visible=d<95.
		var ground=L.y(life.here())
		var speed=h.v.length()/27.
		model.position=Vector3(p.x,ground+HIGH+.5*sin(life.fires.clock*.9),p.y)
		model.basis=Basis(Vector3.UP,-h.yaw)*Basis(Vector3.RIGHT,-.2*speed)*Basis(Vector3.BACK,.12*h.turn*(0. if h.has("away") else 1.))
		rotor.rotation.y=fposmod(life.fires.clock*23.,TAU)
		goal=clampf(1.25*(1.-smoothstep(12.,215.,d)),0.,1.)
		if life.house.inside or life.hidden():goal*=.55
	elif model!=null:
		model.queue_free()
		model=null
		rotor=null
	hum=move_toward(hum,goal,dt*.6)
	if hum>.002:
		if not motor.playing:motor.play()
		motor.volume_db=linear_to_db(hum)
	elif motor.playing:motor.stop()
	if nodes.is_empty() and not crates.is_empty():
		for c in crates:nodes.append(box_node(c))
	for i in mini(nodes.size(),crates.size()):
		nodes[i].position=L.xyz(crates[i].p,crates[i].get("fall",0.))
		nodes[i].visible=crates[i].p.distance_to(life.here())<60.

func warm(aim:Vector3):
	raise()
	model.position=aim
	model.scale=Vector3.ONE*.001

func cool():
	if model!=null:model.queue_free()
	model=null
	rotor=null

func box_node(c:Dictionary)->Node3D:
	var b=Batch.new()
	b.chill=-1.
	b.tag=Vector2(5.,.2)
	var col=Color("6d7449")
	b.box(Vector3(0,.4,0),Vector3(1.15,.8,.85),col)
	for x in [-.42,.42]:b.box(Vector3(x,.41,0),Vector3(.09,.86,.91),Color("3f4630"))
	if c.open:b.box(Vector3(.1,.62,-.75),Vector3(1.15,.09,.85),col*.9,Basis(Vector3.RIGHT,1.1))
	else:
		b.box(Vector3(0,.83,0),Vector3(1.2,.09,.9),col*1.1)
		b.box(Vector3(0,.42,.44),Vector3(.3,.3,.02),Color("e9e3d2"))
		b.box(Vector3(0,.42,.455),Vector3(.2,.06,.02),Color("b8402f"))
		b.box(Vector3(0,.42,.455),Vector3(.06,.2,.02),Color("b8402f"))
	if c.get("fall",0.)>0.:
		# Under its chute.
		var cloth=[Color("d8752c"),Color("e9e3d2")]
		for i in 10:
			var a=i*TAU/10.
			var e=(i+1)*TAU/10.
			var rim=Vector3(cos(a)*2.1,4.1,sin(a)*2.1)
			var to=Vector3(cos(e)*2.1,4.1,sin(e)*2.1)
			var up=Vector3(cos(a)*1.2,5.,sin(a)*1.2)
			var over=Vector3(cos(e)*1.2,5.,sin(e)*1.2)
			b.quad(rim,to,over,up,cloth[i%2])
			b.tri(up,over,Vector3(0,5.35,0),cloth[i%2])
			if i%2==0:b.rod(Vector3(cos(a)*.4,.9,sin(a)*.3),rim,.012,Color("d9d2bf"),3,.012)
	else:
		# The cloth lies beside it.
		b.box(Vector3(1.5,.05,.4),Vector3(1.5,.08,1.),Color("d8752c"),Basis(Vector3.UP,.4))
		b.box(Vector3(1.9,.09,.1),Vector3(.8,.08,.6),Color("e9e3d2"),Basis(Vector3.UP,-.5))
	return b.put(self,game.scene.mat)

func raise():
	var b=Batch.new()
	b.chill=-1.
	b.tag=Vector2(5.,.2)
	hull(b)
	model=b.put(self,game.scene.mat)
	b=Batch.new()
	b.chill=-1.
	b.tag=Vector2(5.,.2)
	for i in 4:
		var turn=Basis(Vector3.UP,i*PI*.5)
		b.box(turn*Vector3(2.75,0,0),Vector3(5.2,.05,.3),Color("2d3236"),turn)
	b.rod(Vector3(0,-.4,0),Vector3(0,.12,0),.16,Color("454c50"),6,.12)
	rotor=b.put(model,game.scene.mat)
	rotor.position=Vector3(0,2.95,-.3)

# Nose towards -z. A grey-green transport of the rescue service.
static func hull(b):
	var body=Color("66705a")
	var dark=Color("4a5344")
	var rings=[[1.15,-3.3,.35,.35],[1.2,-2.8,.8,.75],[1.35,-1.6,1.02,1.05],[1.4,1.3,1.02,1.05],[1.65,2.6,.5,.6],[1.95,5.6,.2,.24]]
	for i in rings.size()-1:
		var p=rings[i]
		var q=rings[i+1]
		for k in 8:
			var a=TAU*(k+.5)/8.
			var c=TAU*(k+1.5)/8.
			var col=body if sin(a)>-.3 else dark
			if i in [0,1] and sin((a+c)*.5)>.1:col=Color("2b4450")
			b.quad(Vector3(cos(a)*p[2],p[0]+sin(a)*p[3],p[1]),Vector3(cos(c)*p[2],p[0]+sin(c)*p[3],p[1]),Vector3(cos(c)*q[2],q[0]+sin(c)*q[3],q[1]),Vector3(cos(a)*q[2],q[0]+sin(a)*q[3],q[1]),col)
	b.box(Vector3(0,2.45,-.1),Vector3(1.,.5,2.6),dark)
	for s in [-1.,1.]:
		b.box(Vector3(s*1.01,1.45,.1),Vector3(.05,.95,1.5),Color("39413a"))
		b.box(Vector3(s*1.03,1.75,.1),Vector3(.05,.4,1.1),Color("2b4450"))
		b.box(Vector3(s*.98,1.02,1.1),Vector3(.1,.2,.9),Color("d8752c"))
		b.rod(Vector3(s*1.05,.05,-1.9),Vector3(s*1.05,.05,1.7),.06,Color("2d3236"),5,.06)
		for z in [-1.1,.9]:b.rod(Vector3(s*.6,.6,z),Vector3(s*1.05,.05,z),.045,Color("2d3236"),4,.045)
	b.box(Vector3(0,2.7,5.5),Vector3(.12,1.5,.8),body)
	b.box(Vector3(0,3.1,5.55),Vector3(.14,.4,.6),Color("d8752c"))
	b.box(Vector3(0,2.1,5.),Vector3(2.,.08,.5),dark)
	b.box(Vector3(.16,2.8,5.6),Vector3(.04,1.7,.12),Color("2d3236"),Basis(Vector3.RIGHT,.6))
