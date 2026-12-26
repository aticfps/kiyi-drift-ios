extends Node3D
# Herds. Where they live and which way they wander follows from the seed and the hour, so
# their tracks lie where they really went. Close by they come alive: graze, look up, smell
# the wind, run, bleed; boars charge and hungry wolves follow at night.
const L=preload("res://world/land.gd")
const Flyover=preload("res://world/flyover.gd")
const Ties=preload("res://life/ties.gd")
const Beasts=preload("res://life/beasts.gd")
const Batch=preload("res://world/batch.gd")
const Hurts=preload("res://life/hurts.gd")
const Limbs=preload("res://life/limbs.gd")
const Errand=preload("res://life/errand.gd")
var errand:=Errand.new()
const CELL:=190.
# A herd comes alive this near, never in plain sight, and is let go beyond the last.
const WAKE:=100.
const UNSEEN:=40.
const LEAVE:=165.
const MANY:=24
const PRINTS:=420
const DROPS:=160
# Days until a place that was emptied has young ones again, and until a scared herd is back.
const REGROWN:=14.
const SHY:=.45
# Which of them can be taken for a stag or a drake.
const SEXED:=[0,2,5,6,7,12,13]

var life
var game
# Animals and the dead among themselves, and at the door.
var ties=Ties.new()
# Cells looked at: Vector2i -> {} or {"kind","n","points","seed"}. Follows from the place.
var plans={}
# Vector2i -> [how many are gone, day of the last].
var thinned={}
# Vector2i -> day it was last scared off.
var shy={}
# Herds alive now: Vector2i -> {"kind","cell","list","mood","bold","version","solids"}.
var herds={}
# Dead ones on the ground: {"kind","male","p","yaw","day","size","snare"}.
var dead=[]
# Blood on the ground: [point, day, size].
var blood=[]
var clock:=0.
var look:=0.
var sheets=[]
var prints=[]
var mat=ShaderMaterial.new()
var mats=[]
var dice=RandomNumberGenerator.new()
# What there was to hear lately, metres: an axe, a shot, a branch.
var din:=0.
var printed:=Vector2(1e9,1e9)
var printed_day:=-9.
var howl:=60.

# How far from where it was struck each kind comes to lie: by sheet, then by clip.
var gones={}
# By sheet: the film of neck and nape.
var necks={}

func setup(to):
	life=to
	game=to.game
	ties.setup(to,self)
	dice.seed=11
	var shader=preload("res://life/beast.gdshader")
	var films=Limbs.ready_made()
	for kind in Beasts.WHAT.size():
		for male in 2:
			var m=ShaderMaterial.new()
			m.shader=shader
			if male==1 and not kind in SEXED:
				sheets.append(null)
				mats.append(null)
				continue
			var body=Beasts.body(kind,male==1)
			var key=Limbs.key(kind,male==1)
			var picture=Limbs.picture(films,key)
			dress(m,body.form,picture)
			gones[kind*2+male]=films.get_meta(key)[1]
			# Neck and nape, for what is laid round them.
			necks[kind*2+male]=picture.get_region(Rect2i(Limbs.NECK*3,0,6,Limbs.ROWS))
			sheets.append(sheet(body.mesh,m,true,MANY))
			mats.append(m)
	for kind in Beasts.WHAT.size():prints.append(sheet(Beasts.track(kind).mesh(),game.scene.mat,false,PRINTS))
	hide()

const INK=preload("res://life/beast_ink.gdshader")
# What the coat has to know, the film of its movements, and the dark line round it.
static func dress(m:ShaderMaterial,form:Dictionary,picture:Image):
	var film=ImageTexture.create_from_image(picture)
	var at=form.joints[Limbs.LOIN]
	m.set_shader_parameter("film",film)
	m.set_shader_parameter("pattern",form.coat)
	m.set_shader_parameter("eye",Vector4(form.eye[0],form.eye[1],form.eye[2],form.eye[3]))
	m.set_shader_parameter("trunk",Vector3(at.y,-at.z,form.hip*1.1))
	var ink=ShaderMaterial.new()
	ink.shader=INK
	ink.set_shader_parameter("film",film)
	ink.set_shader_parameter("off",clampf(form.hip*.13,.035,.14))
	ink.set_shader_parameter("soft",lerpf(1.,.35,smoothstep(.15,.7,form.hip)))
	m.next_pass=ink

func sheet(mesh:Mesh,material,shadow:bool,many:int)->MultiMesh:
	var m=MultiMesh.new()
	m.transform_format=MultiMesh.TRANSFORM_3D
	m.use_colors=true
	m.use_custom_data=true
	m.mesh=mesh
	m.instance_count=many
	m.visible_instance_count=0
	for i in many:m.set_instance_color(i,Color.WHITE)
	var node=MultiMeshInstance3D.new()
	node.multimesh=m
	node.material_override=material
	node.custom_aabb=AABB(Vector3(-1e5,-1e3,-1e5),Vector3(2e5,2e3,2e5))
	# Whoever draws with it has them where they are between two steps already. The engine doing it
	# once more showed them a moment late, and one in the place of the next when their order changed.
	node.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
	# Night lamps throw their shadow as well.
	if shadow and material is ShaderMaterial:m.set_meta("cast",game.lights.casts.register(mesh,material))
	if not shadow:node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return m

func warm(aim:Vector3):
	show()
	for m in sheets+prints:
		if m==null:continue
		m.set_instance_transform(0,Transform3D(Basis().scaled(Vector3.ONE*.001),aim))
		m.visible_instance_count=1

func cool():
	for m in sheets+prints:
		if m!=null:m.visible_instance_count=0
	hide()

func _exit_tree():errand.end()

func clear():
	thinned={}
	shy={}
	falling={}
	herds={}
	dead=[]
	blood=[]
	din=0.
	ties.clear()
	printed=Vector2(1e9,1e9)
	cool()

func pack()->Dictionary:
	for k in thinned.keys():
		if life.time-thinned[k][1]>REGROWN:thinned.erase(k)
	for k in shy.keys():
		if life.time-shy[k]>SHY:shy.erase(k)
	return {"thinned":thinned,"shy":shy,"dead":dead,"blood":blood}

func unpack(from:Dictionary):
	clear()
	thinned=from.get("thinned",{})
	shy=from.get("shy",{})
	dead=from.get("dead",[])
	blood=from.get("blood",[])

func lit()->Array:
	return mats.filter(func(m):return m!=null)

# --- Where they live --------------------------------------------------------------------

static func good(p:Vector2)->bool:
	return L.dist(p)>3. and L.slope(p).length()<.55 and absf(L.road_at(p)[0])>14. and not L.Landmark.held(p)

func plan(cell:Vector2i)->Dictionary:
	if plans.has(cell):return plans[cell]
	if plans.size()>400:plans.clear()
	var out=draw_up(cell)
	plans[cell]=out
	return out

static func draw_up(cell:Vector2i)->Dictionary:
	var r=RandomNumberGenerator.new()
	r.seed=hash(Vector3i(cell.x,cell.y,L.SEED+7717))
	var home=(Vector2(cell)+Vector2(.5,.5))*CELL+Vector2(r.randf_range(-40.,40.),r.randf_range(-40.,40.))
	var s=L.sample(home)
	if s[1]<-20.:return {}
	var odds=Beasts.odds(s[3],s[6],s[9],s[4],minf(s[1],s[10]))
	var roll=r.randf()
	var town=L.nearest_node(home)
	var room=.0 if town.is_empty() else home.distance_to(town.p)-town.radius
	var kind=-1
	for k in odds.size():
		roll-=odds[k]
		if roll<0.:
			kind=k
			break
	if kind<0 and roll<.02*s[3]*(1.-s[4])+.035*s[9]:kind=Beasts.BEAR
	elif kind<0 and roll<.02*s[3]*(1.-s[4])+.035*s[9]+.05:kind=Beasts.FOX
	if not town.is_empty() and room<(60. if kind in [Beasts.RABBIT,Beasts.PARTRIDGE,Beasts.DUCK] else 220.):
		# What ran off from the villages stays near them.
		kind=-1
		if town.radius<260.:
			var luck=r.randf()
			if room<50. and luck<.42:kind=Beasts.HEN
			elif room<60. and luck<.56:kind=Beasts.CAT
			elif room>10. and room<230. and luck>.86:kind=Beasts.SHEEP
			elif room>10. and room<230. and luck>.78:kind=Beasts.GOAT
			elif room>10. and room<230. and luck>.71:kind=Beasts.COW
			elif room<180. and luck>.62:kind=Beasts.DOG
		elif room<0.:
			# Dogs and cats are all that is left in the towns.
			var luck=r.randf()
			kind=Beasts.DOG if luck<.2 else (Beasts.CAT if luck<.45 else -1)
	if kind<0:return {}
	var points=[]
	for k in 60:
		if points.size()==6:break
		var p=home+Vector2.from_angle(r.randf()*TAU)*sqrt(r.randf())*(30. if kind in [Beasts.RABBIT,Beasts.HEN,Beasts.CAT] else 80.)
		if not good(p):continue
		if kind==Beasts.DUCK and minf(L.shore_distance(p),L.dist(p))>16.:continue
		points.append(p)
	if points.size()<3:return {}
	while points.size()<6:points.append(points[r.randi_range(0,2)])
	var w=Beasts.WHAT[kind]
	return {"kind":kind,"n":r.randi_range(w.herd[0],w.herd[1]),"points":points,"seed":r.randi()}

# Where the herd is at a time: it moves on for a while every four hours, then stays.
static func route(plan_:Dictionary,t:float)->Vector2:
	var k=floori(t*6.)
	var x=t*6.-k
	var from=plan_.points[pick(plan_,k-1)]
	var to=plan_.points[pick(plan_,k)]
	return from.lerp(to,smoothstep(0.,.4,x))

static func pick(plan_:Dictionary,k:int)->int:
	return posmod(hash(Vector2i(k,plan_.seed)),6)

func left(cell:Vector2i,plan_:Dictionary)->int:
	var t=thinned.get(cell)
	# Bears sleep through the winter.
	if plan_.kind==Beasts.BEAR and game.climate.season()==2:return 0
	return plan_.n if t==null or life.time-t[1]>REGROWN else maxi(0,plan_.n-t[0])

func is_shy(cell:Vector2i)->bool:
	return shy.has(cell) and life.time-shy[cell]<SHY and life.time>=shy[cell]

# How many rabbits run about here, 0..1: for the snares.
func rabbits(p:Vector2)->float:
	var most=0.
	for c in cells(p,CELL):
		var q=plan(c)
		if q.is_empty() or q.kind!=Beasts.RABBIT or left(c,q)<=0:continue
		for k in 6:most=maxf(most,1.-smoothstep(8.,60.,Geometry2D.get_closest_point_to_segment(p,q.points[k],q.points[(k+1)%6]).distance_to(p)))
	return most

static func cells(p:Vector2,reach:float)->Array:
	var out=[]
	for x in range(floori((p.x-reach)/CELL),floori((p.x+reach)/CELL)+1):
		for y in range(floori((p.y-reach)/CELL),floori((p.y+reach)/CELL)+1):out.append(Vector2i(x,y))
	return out

# --- Coming and going -------------------------------------------------------------------

func learn():
	var got=errand.take()
	if got.is_empty():return
	if plans.size()>400:plans.clear()
	plans[got[0]]=got[1]

# Cells ahead of him are worked out one a step, so that none of them is felt.
func look_ahead(p:Vector2):
	learn()
	if not errand.idle():return
	for c in cells(p,WAKE+90.):
		if not plans.has(c):
			errand.ask(c,draw_up.bind(c))
			if not Errand.aside:learn()
			return

func gather(p:Vector2):
	for c in herds.keys():
		var h=herds[c]
		if h.list.any(func(a):return a.get("floor",-1)==0 and (not life.house.ready_ or life.house.key_of(life.house.s)!=a.home_)):
			# The house it is in was left behind.
			if h.has("den"):ties.dens.erase(h.den)
			for a in h.list:a.gone=true
			herds.erase(c)
			continue
		var near=1e9
		for a in h.list:near=minf(near,a.p.distance_to(p))
		if h.list.is_empty() or near>(LEAVE if not h.list.any(func(a):return a.bleed>0.) else 260.):
			if h.scared:shy[c]=snappedf(life.time,.01)
			# A bleeding one that got away dies somewhere out there.
			for a in h.list:
				if a.bleed>.02:thin(c)
				a.gone=true
			herds.erase(c)
	if life.haste>30.:return
	for c in cells(p,WAKE+80.):
		if herds.has(c) or is_shy(c) or not plans.has(c):continue
		var q=plan(c)
		if q.is_empty():continue
		var n=left(c,q)
		if n<=0:continue
		var at=route(q,life.time)
		var d=at.distance_to(p)
		if d>WAKE:continue
		if d<UNSEEN+8.:
			# Not out of thin air: it had moved on before he came.
			var away=(at-p).normalized() if d>1. else Vector2.from_angle(dice.randf()*TAU)
			at=p+away*(UNSEEN+14.)
			if not good(at):continue
		raise(c,q,n,at)

func raise(cell:Vector2i,q:Dictionary,n:int,at:Vector2)->Dictionary:
	var h={"kind":q.kind,"cell":cell,"plan":q,"list":[],"bold":0.,"scared":false,"solids":[],"seen":Vector2(1e9,1e9),"version":-1,"goal":at}
	for i in n:
		var p=at+Vector2.from_angle(i*2.4)*(1.6*sqrt(i)*(.5 if q.kind!=Beasts.DEER and q.kind!=Beasts.WOLF else 1.))
		if L.dist(p)<.5 and q.kind!=Beasts.DUCK:p=at
		h.list.append(beast(q.kind,p,hash(Vector2i(q.seed,i))))
	herds[cell]=h
	return h

func beast(kind:int,p:Vector2,seed:int)->Dictionary:
	var r=RandomNumberGenerator.new()
	r.seed=seed
	var young=r.randf()<.22
	return {"kind":kind,"p":p,"was":p,"yaw":r.randf()*TAU,"aim":r.randf()*TAU,"speed":0.,"phase":r.randf(),"gait":0.,"neck":0.,"lie":0.,"fear":0.,"mood":"calm",
		"wait":r.randf()*4.,"goal":p,"hp":Beasts.WHAT[kind].hp*(.6 if young else 1.),"bleed":0.,"lost":0.,"size":r.randf_range(.62,.76) if young else r.randf_range(.93,1.08),
		"male":not young and r.randf()<.4,"tone":r.randf_range(.88,1.1),"y":L.y(p),"y_at":p,"air":0.,"gore":0.,"think":r.randf()*.2,"zig":0.,"bite":0.,"floor":-1,"leap":[],"foe":null,"off":null,"tries":0,"spin":0.,"wind":1.,"look":0.,"rest":0.,"dazed":-99.}

func thin(cell:Vector2i):
	var t=thinned.get(cell,[0,0.])
	if life.time-t[1]>REGROWN:t=[0,0.]
	thinned[cell]=[t[0]+1,snappedf(life.time,.01)]

# --- What they notice -------------------------------------------------------------------

# How far a person can be heard: a careful step carries ten metres, running sixty.
func loudness()->float:
	if life.creative.unseen():return 0.
	var walker=game.walker
	var v=walker.going
	var out=3.+3.4*v*v if v>.15 else 2.
	if v>2.9:out=62.
	elif life.low:out=1.2+1.3*v*v*(1.-.5*life.skills.share("sneak")) if v>.15 else 1.
	if life.doing.has("job"):out=maxf(out,55. if life.doing.do in ["fell","limb","grub","quarry"] else 22.)
	if life.driving():out=150. if life.cars.driving.on else 40.
	if not life.doing.has("job") and not life.driving():out*=life.person.k("noise")
	out=maxf(out,din)
	# Rain and wind cover it.
	return out*life.hush.through()

func light_on()->float:
	return clampf(1.-game.lights.dark,0.,1.)

# How close the person has to be for this one to notice, by eye, ear and nose.
func notice(a:Dictionary,p:Vector2)->float:
	if life.creative.unseen():return 0.
	var w=Beasts.WHAT[a.kind]
	var to=p-a.p
	var d=to.length()
	var sight=w.see*lerpf(.3 if a.kind!=Beasts.WOLF else .7,1.,light_on())
	if game.has_lamp() and game.lights.torch and game.lights.dark>.4 or life.flare>0. and game.lights.dark>.4:sight=maxf(sight,30.)
	# Behind it is blind; grazing it sees less; who stands still is seen late.
	if absf(angle_difference(a.yaw+PI,to.angle()+PI*.5+PI))>2.5:sight*=.3
	if a.neck<-.3:sight*=.7
	if life.driving():sight*=clampf(.5+game.sim.v.length()*.05,.5,1.15)
	else:sight*=.45 if game.walker.going<.15 else clampf(.6+game.walker.going*.2,.6,1.15)
	sight*=(1.-.35*life.canopy)*life.kit.camouflage()
	if life.low:sight*=.7-.2*life.skills.share("sneak")
	if life.hidden() and not life.driving():sight=0.
	var sound=loudness()*w.hear
	# They know the noise of an engine: they run only from one that comes near.
	if life.driving():sound=maxf(din,(18. if life.cars.driving.on else 6.)+2.1*game.sim.v.length())*w.hear
	var scent=0.
	var wind=game.weather.wind
	if w.nose>0. and wind.length()>.05:
		# The wind blows from him to it.
		var along=(-to).normalized().dot(wind.normalized()) if d>.1 else 1.
		scent=w.nose*62.*smoothstep(.72,.97,along)*smoothstep(.05,.5,wind.length())*(1.-.5*game.weather.rain)
	return maxf(sight,maxf(sound,scent))*(1.-.35*life.skills.share("hunt"))

# --- Every physics step -----------------------------------------------------------------

func step(dt:float):
	clock+=dt
	din=maxf(0.,din-dt*60.)
	look-=dt
	var p=life.here()
	if look<=0.:
		look=.5
		gather(p)
		ties.den()
		ties.overheard(p)
		tracks(p)
		if life.haste<=30. and herds.values().any(func(h):return h.list.any(func(a):return a.p.distance_squared_to(p)<1600.)):life.undead.survey(p)
	look_ahead(p)
	howl-=dt
	ties.tracking=false
	ties.indoors_=false
	ties.leaving=false
	if life.haste>30.:return
	for c in herds.keys():
		var h=herds[c]
		if h.version!=game.scene.version or h.seen.distance_to(h.list[0].p if not h.list.is_empty() else h.seen)>14.:
			h.seen=h.list[0].p if not h.list.is_empty() else p
			h.version=game.scene.version
			h.solids=game.scene.solids_near(h.seen,30.)
		if h.kind==Beasts.BEAR:ties.bear(h,p,dt)
		else:pack_mind(h,p,dt)
		for a in h.list.duplicate():
			a.think-=dt
			if a.think<=0.:
				a.think+=.2
				mind(h,a,p)
			go(h,a,dt)
			if a.bleed>0.:bleed(h,a,dt)

func mind(h:Dictionary,a:Dictionary,p:Vector2):
	var kind=a.kind
	var d=a.p.distance_to(p)
	a.wait-=.2
	if a.has("rope") and life.lasso.rules(a,p):return
	if a.mood in ["charge","bite"]:return
	if ties.mind(h,a,p):return
	if Beasts.tame(kind) and life.stock.luring>0. and a.p.distance_to(life.stock.bait)<20. and game.walker.going<2.9:
		# Grain on the ground makes up for a lot.
		a.fear=0.
		a.mood="calm"
		a.goal=life.stock.bait+Vector2.from_angle(a.phase*7.)*.8
		return
	if kind==Beasts.WOLF and h.bold>0.:return
	var range=notice(a,p)
	var near=range/maxf(d,.5)
	if near>1.:a.fear=minf(1.5,a.fear+.2*(.5+1.6*(near-1.))*(1. if kind!=Beasts.PARTRIDGE else 1.6))
	else:a.fear=maxf(0.,a.fear-.2*.09)
	if a.mood=="flee":
		if d>Beasts.safe(kind) and a.bleed<=0.:
			a.fear=minf(a.fear,.6)
			if a.wait<=0.:
				# It stops, turns round and looks back.
				a.mood="alert"
				a.wait=dice.randf_range(3.,8.)
				a.aim=Vector2.UP.angle_to(p-a.p)
		a.goal=a.p+(a.p-p).normalized()*30.
		return
	# A boar that is cornered or hurt comes at him.
	var fierce=kind in [Beasts.BOAR,Beasts.BEAR] and d<(6.5 if kind==Beasts.BOAR else 9.) or kind==Beasts.WOLF and a.get("floor",-1)==0 and d<4. or kind==Beasts.DOG and d<4. and (h.list.size()>2 or a.bleed>0.)
	if fierce and a.fear>.5 and a.size>.8 and not life.hidden() and dice.randf()<{Beasts.BEAR:.8,Beasts.DOG:.12}.get(kind,.35):
		a.mood="charge"
		a.wait=3. if kind!=Beasts.BEAR else 5.
		# A bear rears up first, to look bigger still.
		if kind==Beasts.BEAR and d>3.5:deed(a,"act",1.5)
		if kind==Beasts.BOAR:game.fx.play_sound("rustle",.6,.6)
		else:game.fx.play_sound("growl",.8,.55 if kind==Beasts.BEAR else 1.)
		return
	if a.fear>=1. and dazzled(a,p):
		a.mood="alert"
		a.wait=dice.randf_range(1.,2.4)
		a.fear=.9
		a.aim=Vector2.UP.angle_to(p-a.p)
		return
	if a.fear>=1.:
		alarm(h,a,p)
		return
	if a.fear>.32:
		if a.mood!="alert":voice(a,d)
		a.mood="alert"
		a.wait=2.
		a.aim=Vector2.UP.angle_to(p-a.p)
		return
	if a.mood=="alert" and a.wait<=0.:a.mood="calm"
	if a.mood!="calm" or a.wait>0.:return
	# Grazing about, with the rest of them.
	var home=route(h.plan,life.time)
	a.wait=dice.randf_range(3.,9.)
	var hour=fposmod(life.time,1.)*24.
	var roll=dice.randf()
	# In the middle of the day and in bad weather they lie down for a while.
	if a.p.distance_to(home)<14. and not Beasts.flies(kind) and roll<(.3 if game.climate.severe>.4 or game.weather.rain>.6 or game.weather.hail>.2 or game.weather.swelter>.3 else (.16 if hour>10.5 and hour<16. else .04)):
		a.rest=dice.randf_range(18.,55.)
		a.wait=a.rest
		a.goal=a.p
		return
	# Now and then one lifts its head and looks round.
	if roll>.84:
		a.look=dice.randf_range(1.5,4.)*(3. if kind in [Beasts.DOG,Beasts.CAT] else 1.)
		a.wait=a.look
		if dice.randf()<.5:a.aim=a.yaw+dice.randf_range(-1.2,1.2)
		return
	if a.p.distance_to(home)>9.:a.goal=home+Vector2.from_angle(dice.randf()*TAU)*dice.randf()*6.
	# Feeding goes on a step or two at a time, mostly straight ahead.
	elif roll<.62:a.goal=a.p+Vector2.UP.rotated(a.yaw+dice.randf_range(-.9,.9))*dice.randf_range(.8,2.6)
	elif roll<.74:a.goal=a.p+Vector2.from_angle(dice.randf()*TAU)*dice.randf_range(3.,7.)
	if L.dist(a.goal)<(-6. if kind==Beasts.DUCK else 1.):a.goal=a.p

# Caught in the headlights at night some stand and stare before they run.
func dazzled(a:Dictionary,p:Vector2)->bool:
	if clock-a.dazed<9. or not life.driving() or game.lights.dark<.5 or game.lights.state==game.lights.OFF or not a.kind in [Beasts.DEER,Beasts.RABBIT,Beasts.BOAR]:return false
	if absf(angle_difference(Vector2.UP.angle_to(a.p-p),game.sim.yaw))>.5 or a.p.distance_to(p)>45.:return false
	a.dazed=clock
	return dice.randf()<.5

# One bolts and the others with it.
# p: what from. by_beast: from one of the dead or a wolf, and they come back soon.
func alarm(h:Dictionary,from:Dictionary,p:Vector2,by_beast:=false):
	if not by_beast:h.scared=true
	var him=p.distance_to(life.here())<3. or p.distance_to(from.p)<.5
	for a in h.list:
		if a.mood=="flee":continue
		a.mood="flee"
		a.off=null if him else p
		a.wait=6.
		a.fear=1.5
		a.zig=dice.randf()*TAU
		a.think=dice.randf()*.35 if a!=from else 0.
		if Beasts.flies(a.kind):a.air=maxf(a.air,.01)
	if from.p.distance_to(p)<40.:game.fx.play_sound("rustle",.5 if not Beasts.flies(from.kind) else .8,1.4 if Beasts.flies(from.kind) else 1.)

# Wolves think together: they follow at a distance and grow bolder in the dark, when it is
# cold, when he bleeds or runs; fire keeps them off.
func pack_mind(h:Dictionary,p:Vector2,dt:float):
	if h.kind!=Beasts.WOLF or h.list.is_empty():return
	if ties.pack(h,p,dt):return
	var close=1e9
	for a in h.list:close=minf(close,a.p.distance_to(p))
	var dark=game.lights.dark>.55
	var safe=not ties.in_reach()
	# Walls about him: they take longer over it.
	var shut=ties.shut_in()
	var hungry=1.+1.2*smoothstep(6.,-6.,game.climate.air)
	if h.scared:return
	if safe or not dark and life.body.bleeding<=0. and h.bold<=0.:
		h.bold=maxf(0.,h.bold-dt*.05)
		return
	if h.bold<=0.:
		if close<75. and dark and dice.randf()<dt*.09*hungry:
			h.bold=.05
			life.say("Yakında kurtlar uluyor",6.)
			game.fx.play_sound("howl",.55)
			howls(h)
			if life.body.asleep:life.wake("Kurt ulumasıyla uyandın")
		return
	var guard=ward(p)
	h.bold+=dt*(.45 if shut else 1.)*(.008*hungry+.03*smoothstep(0.,.3,life.body.bleeding)+(.03 if game.walker.going>3. else 0.)+(.02 if life.body.asleep else 0.)-(.05 if guard>0. else 0.))
	h.bold=clampf(h.bold,.02,1.4)
	if howl<=0. and h.bold<.8:
		howl=dice.randf_range(18.,40.)
		game.fx.play_sound("howl",.35,dice.randf_range(.92,1.08))
		howls(h)
	if not dark and h.bold<.5:
		for a in h.list:a.mood="flee"
		h.bold=0.
		h.scared=true
		return
	var circle=maxf(lerpf(26.,9.,minf(1.,h.bold)),guard)
	if life.house.inside:circle=maxf(circle,Vector2(life.house.s.w,life.house.s.d).length()*.5+2.5)
	var charging=h.list.any(func(a):return a.mood=="charge")
	for i in h.list.size():
		var a=h.list[i]
		if a.mood in ["charge","bite","flee","claw"]:continue
		a.mood="stalk"
		var turn=clock*.13*(1. if h.plan.seed%2 else -1.)+i*TAU/h.list.size()
		a.goal=p+Vector2.from_angle(turn)*(circle if a.get("floor",-1)<0 else 2.6)
		if h.bold>=1. and not charging and guard<=0. and a.bite<=0. and a.p.distance_to(p)<circle+5.:
			a.mood="charge"
			a.wait=5. if not shut else 14.
			charging=true
			game.fx.play_sound("growl",.6)
		a.bite=maxf(0.,a.bite-dt)

# How far fire keeps wolves away here.
func ward(p:Vector2)->float:
	var out=0.
	if life.flare>0.:out=7.5
	for f in life.fires.list:
		if f.lit and f.heat>.2 and f.p.distance_to(p)<6.:out=maxf(out,12.)
	return out

func go(h:Dictionary,a:Dictionary,dt:float):
	var w=Beasts.WHAT[a.kind]
	a.was=a.p
	var p=life.here()
	var hurt=1.-.72*clampf(a.lost*1.5,0.,1.)
	var m=Beasts.PACE[a.kind]
	# Nobody runs flat out for long.
	a.wind=clampf(a.wind-(dt/m.burn if a.speed>m.trot*1.25 else -dt/22.),0.,1.)
	var full=lerpf(minf(m.trot*1.7,w.run),w.run,smoothstep(0.,.3,a.wind))
	a.look=maxf(0.,a.look-dt)
	a.rest=maxf(0.,a.rest-dt)
	if a.mood!="calm":a.rest=0.
	var pace=0.
	if not a.get("leap",[]).is_empty():
		ties.leaping(a,dt)
		return
	if a.has("thrown"):
		thrown(a,dt)
		return
	var to=a.goal-a.p
	if a.has("act"):
		a.act[1]+=dt/a.act[2]
		if a.act[1]>=1. or a.mood in ["flee","claw"] and not a.act[0] in Limbs.HURTS:a.erase("act")
	var sits=false
	# At a run it stumbles on.
	match a.mood if not a.has("act") or a.act[0] in ["stumble","swerve_l","swerve_r"] else "busy":
		"busy":
			# What it was about to do waits as long.
			a.wait+=dt
			a.lie=move_toward(a.lie,0.,dt*4.)
			if a.mood in ["charge","bite","hunt"]:a.aim=Vector2.UP.angle_to((h.after.p if a.mood=="hunt" and h.has("after") else p)-a.p)
			else:a.aim=a.yaw
		"calm":
			var asleep=a.rest>0. or not Beasts.awake(a.kind,fposmod(life.time,1.)*24.) and a.p.distance_to(a.goal)<2.
			a.lie=move_toward(a.lie,1. if asleep and not Beasts.flies(a.kind) else 0.,dt*.5)
			if to.length()>.6 and a.lie<.05:
				a.aim=Vector2.UP.angle_to(to)
				pace=w.walk if to.length()<20. else m.trot
			sits=a.kind in [Beasts.DOG,Beasts.CAT] and a.look>0. and pace<.1 and a.lie<.05
			a.neck=move_toward(a.neck,-.92 if pace<.1 and a.lie<.1 and a.look<=0. else (.75 if a.look>0. else .1),dt*1.6)
		"follow":
			a.lie=move_toward(a.lie,0.,dt*3.)
			a.neck=move_toward(a.neck,.15,dt*2.)
			if to.length()>1.7:
				a.aim=Vector2.UP.angle_to(to)
				pace=clampf((to.length()-1.3)*1.6,.4,4.2)
				a.idle=0.
			else:
				# While he stands about it sits down beside him.
				a.idle=a.get("idle",0.)+dt
				sits=a.kind==Beasts.DOG and a.idle>2.5
		"alert":
			a.lie=move_toward(a.lie,0.,dt*2.)
			a.neck=move_toward(a.neck,1.,dt*4.)
		"flee":
			a.lie=move_toward(a.lie,0.,dt*4.)
			a.neck=move_toward(a.neck,.3,dt*3.)
			var away=a.p-p
			if a.get("off")!=null:
				# From what frightened it, and not into his arms either.
				var press=1.-smoothstep(8.,28.,away.length())
				var from=(a.p-a.off).normalized()
				var side=from.dot(away.normalized())
				away=from+away.normalized()*press
				# Caught between the two it breaks out sideways.
				if side<-.3 and press>0.:away+=from.orthogonal()*signf(sin(a.zig)+.001)*1.6*press
				a.shun=[a.off,clock]
			elif a.has("shun"):
				# It has not forgotten what it ran from a moment ago.
				var past=a.p-a.shun[0]
				var press=(1.-smoothstep(25.,60.,past.length()))*(1.-smoothstep(20.,40.,clock-a.shun[1]))
				if press<=0.:a.erase("shun")
				else:
					var from=away.normalized()
					var side=from.dot(past.normalized())
					away=from+past.normalized()*press
					if side<-.3:away+=from.orthogonal()*signf(sin(a.zig)+.001)*1.6*press
			var course=Vector2.UP.angle_to(away)
			if a.kind==Beasts.RABBIT:course+=.9*sin(clock*3.1+a.zig)
			elif a.kind!=Beasts.DEER:course+=.35*sin(clock*1.1+a.zig)
			else:course+=.3*sin(a.zig)
			if a.get("floor",-1)==0:
				var out=ties.way_out(a)
				if out!=Vector2.ZERO:course=Vector2.UP.angle_to(out)
			else:
				var by=ties.past_wall(a,p,away)
				if by!=Vector2.ZERO:course=Vector2.UP.angle_to(by)
			# Out of the way of a car, not along the road before it.
			if life.driving() and a.get("off")==null and game.sim.v.length()>4. and away.length()<40.:
				var ahead=game.sim.v.normalized()
				if away.normalized().dot(ahead)>.3:
					var side=signf(ahead.cross(away)) if absf(ahead.cross(away))>.3 else signf(sin(a.zig)+.001)
					course=Vector2.UP.angle_to(ahead.rotated(side*1.15))
			a.aim=course
			pace=full*hurt*(1. if a.get("floor",-1)<0 else .4)*(1. if a.size>.8 else .9)
			# Once it is well away it falls into a trot.
			var gone=(a.p-(a.off if a.get("off")!=null else p)).length()
			if gone>Beasts.safe(a.kind)*.75 and a.bleed<=0. and a.air<=0.:pace=minf(pace,m.trot*1.3)
			if Beasts.flies(a.kind) and a.air<=0.:pace=m.trot
		"stalk":
			a.lie=0.
			a.neck=move_toward(a.neck,-.3,dt*2.)
			if to.length()>1.2:
				a.aim=Vector2.UP.angle_to(to)
				pace=clampf(to.length()*.6,1.4,7.)
			else:a.aim=Vector2.UP.angle_to(p-a.p)
		"charge":
			a.lie=0.
			a.neck=move_toward(a.neck,-.25,dt*3.)
			var foe=a.get("foe")
			if foe!=null and (foe.hp<=0. or foe.mood=="down" or a.wait<=0.):
				a.foe=null
				a.mood="alert"
				a.wait=1.
				return
			var mark=p if foe==null else foe.p
			var d=a.p.distance_to(mark)
			var way=mark-a.p
			pace=full*hurt
			if foe==null and ties.parted(a):
				way=ties.course(h,a,p)
				if a.mood=="claw" or not a.leap.is_empty():return
				pace*=.42 if d<9. or a.get("floor",-1)==0 else .8
				if way==Vector2.ZERO:pace=0.
				a.wait+=dt*.6
			if way!=Vector2.ZERO:a.aim=Vector2.UP.angle_to(way)
			a.wait-=dt
			if d<1.15+w.body.x*.4 and (foe!=null or not life.house.inside or a.get("floor",-1)==0):
				strike(h,a)
				pace=0.
			elif a.wait<=0. or not ties.in_reach() or a.kind==Beasts.WOLF and ward(p)>0.:
				a.mood="flee" if a.kind!=Beasts.WOLF else "stalk"
				a.off=null
				a.wait=3.
				h.bold=minf(h.bold,.6)
		"claw":
			a.lie=0.
			ties.clawing(h,a,dt)
		"hunt":
			var q=h.get("after")
			if q==null:a.mood="calm"
			else:
				a.lie=0.
				a.neck=move_toward(a.neck,-.1,dt*3.)
				a.aim=Vector2.UP.angle_to(q.p-a.p)
				a.bite=maxf(0.,a.bite-dt)
				var d=a.p.distance_to(q.p)
				pace=full*hurt*(1.04 if a.size>.8 else .9) if d<38. else m.trot*1.5
				if d<1.1+Beasts.WHAT[q.kind].body.x*.6:
					pace=minf(pace,q.speed)
					if a.bite<=0.:
						a.bite=.9
						blow(a)
						ties.mauled(q,.34,"kurt kaptı",a.p)
		"eat":
			a.lie=0.
			if to.length()>.5:
				a.aim=Vector2.UP.angle_to(to)
				pace=w.walk*(2.6 if to.length()>4. else 1.)
				a.neck=move_toward(a.neck,.1,dt*2.)
			else:a.neck=move_toward(a.neck,-.8-.12*sin(clock*5.+a.phase*6.),dt*1.6)
		"bite":
			# Jumps back after it.
			a.bite-=dt
			a.aim=Vector2.UP.angle_to(a.p-p)
			pace=w.run*.7
			if a.bite<=0.:
				a.mood="stalk" if a.kind==Beasts.WOLF else "flee"
				a.off=null
				if a.kind==Beasts.BEAR and dice.randf()<.55:
					a.mood="charge"
					a.wait=4.
					return
				a.bite=dice.randf_range(3.,6.)
				a.wait=5.
	a.sit=move_toward(a.get("sit",0.),1. if sits else 0.,dt*(1.6 if a.mood in ["calm","follow"] else 5.))
	if a.sit>.3 and pace<w.run*.5:pace=0.
	if a.has("bank"):
		if a.bank[0]>clock:a.aim=a.bank[1]
		else:a.erase("bank")
	# It turns as fast as its feet hold it: on the spot at once, at a run in an arc, and into a
	# sharp one it slows down.
	var off_=angle_difference(a.yaw,a.aim)
	var most=minf(1.7 if a.mood=="calm" else 6.5,m.grip/maxf(a.speed,.6))
	a.spin=move_toward(a.spin,clampf(off_*(2.2 if a.mood=="calm" else 7.),-most,most),dt*most*(4. if a.mood=="calm" else 9.))
	a.spin=clampf(a.spin,-most,most)
	a.yaw=wrapf(a.yaw+a.spin*dt,-PI,PI)
	if pace>w.walk:pace*=clampf(1.35-absf(off_)*.55,.3,1.)
	# Between walls it turns first and runs then, or it would circle around every corner.
	if a.get("floor",-1)==0:pace*=clampf(cos(a.aim-a.yaw),.08,1.)
	a.speed=move_toward(a.speed,pace,dt*(1.4 if a.mood=="calm" and pace>a.speed else m.push*(1. if pace>a.speed else 1.3)))
	if Beasts.flies(a.kind):
		var up=a.air>0. and a.mood=="flee"
		a.air=clampf(a.air+dt*(4.6 if up else -3.),0.,9.) if a.air>0. else 0.
	if a.speed>.02:
		var way=Vector2.UP.rotated(a.yaw)
		var next=a.p+way*a.speed*dt
		if a.air<=.6:
			var r=w.body.y*a.size+.05
			var grid=ties.mapped(a)
			if grid:next=ties.slide(a,next,r)
			var deck=Flyover.top(next,a.y+Flyover.STEP_UP)>-INF
			for o in (h.solids if not grid else []):
				var q=Vector2(o.x,o.y)
				var off=next-q
				var reach=o.z+r
				if off.length_squared()<reach*reach and not Flyover.misses(o,game.scene.levels,a.y,1.5,deck):next=q+(off.normalized() if off.length()>.001 else way.orthogonal())*reach
			if a.kind!=Beasts.DUCK and a.think<dt and not deck:
				# Water ahead: it bends away along the shore in time.
				var far=next+way*maxf(1.,a.speed*.8)
				if L.drive_dist(far)<.6:
					var inland=L.shore_normal(far)
					var along=way-inland*way.dot(inland)
					a.bank=[clock+.6,Vector2.UP.angle_to(inland*.7+(along.normalized() if along.length()>.05 else inland.orthogonal()))]
					if L.drive_dist(next+way*maxf(.4,a.speed*.2))<.4:
						next=a.p
						a.speed=0.
		a.p=next
		if life.house.ready_ and not a.has("hard"):ties.settle(a)
	var cover=a.p.distance_to(a.was)
	# What it runs against stops it.
	if cover<a.speed*dt*.4:a.speed*=exp(-dt*6.)
	var long=Beasts.stride(a.kind,a.speed)*a.size
	if Beasts.flies(a.kind) and a.air>.05:
		a.phase=fposmod(a.phase+dt*(9. if a.kind==Beasts.DUCK else 12.),1.)
		a.gait=move_toward(a.gait,2.,dt*9.)
	else:
		a.phase=fposmod(a.phase+cover/long,1.)
		a.gait=Beasts.gait(a.kind,a.speed)
	if a.get("floor",-1)<0 and a.p.distance_squared_to(a.y_at)>.6:
		var up=game.scene.raised(a.p,a.y-(a.air if Beasts.flies(a.kind) else 0.))
		a.y=L.y(a.p)+up if up>.05 else L.y(a.p)-(0. if Beasts.flies(a.kind) and a.air>.05 else game.walker.in_snow*.6*a.size)
		a.y_at=a.p
		# How the ground lies under its four feet.
		a.lay=Vector2.ZERO if up>.05 or a.air>.05 else L.slope(a.p)

# What it lets hear when it has seen somebody: a dog barks, and that carries.
func voice(a:Dictionary,d:float):
	# A cat complains only close by, and nobody comes for that.
	if a.kind==Beasts.CAT and d<11. and clock-a.get("spoke",-99.)>17.:
		a.spoke=clock
		game.fx.play_sound("meow",.32*(1.-d/14.),.92+.2*fposmod(a.tone*31.,1.))
	if a.kind!=Beasts.DOG or clock-a.get("spoke",-99.)<6. or d>45.:return
	a.spoke=clock
	game.fx.play_sound("bark",.5*(1.-d/60.),.9+.25*fposmod(a.tone*31.,1.))
	life.sound(a.p,30.)

# Tusks or teeth.
func strike(h:Dictionary,a:Dictionary):
	var foe=a.get("foe")
	if foe!=null:
		# One of the dead in its way.
		a.foe=null
		a.mood="alert"
		a.wait=1.2
		blow(a)
		life.undead.swiped(foe,.45 if a.kind==Beasts.BOAR else 1.3,(foe.p-a.p).normalized())
		return
	a.mood="bite"
	a.bite=.9
	blow(a)
	if life.over!="":return
	var body=life.body
	# A boar runs his legs from under him, a bear strikes from above, dogs and wolves pull at him low down.
	var ram={Beasts.BOAR:[.85,"ram","leg"],Beasts.BEAR:[1.,"paw","chest"]}.get(a.kind,[.45,"low","leg"])
	game.walker.motion.struck(a.p,ram[0],ram[1],ram[2])
	if a.kind==Beasts.BOAR:
		body.hurt("leg_l" if dice.randf()<.5 else "leg_r","deep" if dice.randf()<.45 else "bruise",.55)
		body.health-=.07
		life.say("Domuz bacağına daldı",5.)
	elif a.kind==Beasts.BEAR:
		body.hurt(["arm_l","arm_r","chest"][dice.randi_range(0,2)],"deep",.9)
		if dice.randf()<.5:body.hurt("chest","bruise",.7)
		body.health-=.15
		life.tear_at("chest",.2)
		life.say("Ayı pençe attı! Uzaklaş ya da bir yere kapan",6.)
	else:
		var place=["leg_l","leg_r","arm_l","arm_r"][dice.randi_range(0,3)]
		# A thick coat takes some of it.
		body.hurt(place,"deep" if dice.randf()<(.35 if body.worn.get("coat")!=null else .6) else "cut",.7)
		body.health-=.05
		h.bold=.72
		life.say("Kurt ısırdı! Ateş uzak tutar" if a.kind==Beasts.WOLF else "Köpek ısırdı!",5.)
	if body.asleep:life.wake()
	life.stop()
	game.fx.play_sound("growl" if a.kind!=Beasts.BOAR else "crush",.7,1. if a.kind!=Beasts.BEAR else .55)

func bleed(h:Dictionary,a:Dictionary,dt:float):
	var before=a.lost
	a.lost+=a.bleed*dt
	a.gore=minf(1.,maxf(a.gore,a.lost*.8+.25))
	# A drop every couple of metres on the run.
	if floorf(before*26.)!=floorf(a.lost*26.) or a.speed>1. and dice.randf()<dt*a.speed*.34:
		spill(a.p,.6+.7*a.bleed*8.)
	if a.lost>=1.:fell(h,a)

func spill(p:Vector2,size:float):
	life.stains.lay(p+Vector2.from_angle(life.stains.dice.randf()*TAU)*.12,0,.10+.13*size)
	blood.append([(p+Vector2.from_angle(dice.randf()*TAU)*.12).snappedf(.01),snappedf(life.time,.001),snappedf(clampf(size,.5,1.8),.1)])
	if blood.size()>DROPS:blood.pop_front()
	printed_day=-9.

func fell(h:Dictionary,a:Dictionary):
	h.list.erase(a)
	a.gone=true
	thin(h.cell)
	# To the last digit: its coat follows from it.
	drop(a).tone=a.tone
	spill(a.p,1.8)
	life.stains.lay(a.p,2,clampf(.28+.0035*Beasts.WHAT[a.kind].kg*a.size,.2,.8),Vector2.ZERO,{"floor":-1,"y":a.y})

# An animal goes down where it stands, or over its own legs when it was running.
func drop(a:Dictionary)->Dictionary:
	var c=lay(a.kind,a.male,a.p,a.yaw,a.size)
	c.how=way_down(a.yaw,a.get("speed",0.)>Beasts.PACE[a.kind].trot*.8,Vector2(game.camera.basis.z.x,game.camera.basis.z.z))
	var inside=a.get("floor",-1)==0
	if inside:c.y=snappedf(a.y,.01)
	# It comes to lie some way from where it was struck, unless something is there.
	var off=gones[c.kind*2+(1 if c.male and c.kind in SEXED else 0)][c.how].rotated(c.yaw)*c.size
	var r=Beasts.WHAT[c.kind].body.y*c.size
	falling.erase(c.p)
	for share in ([1.,.6,.3,0.] if not inside else [0.]):
		var q=a.p+off*share
		if share>0. and (L.dist(q)<minf(.3,L.dist(a.p)) or game.scene.solids_near(q,r+2.5).any(func(o):return q.distance_to(Vector2(o.x,o.y))<o.z+r)):continue
		c.p=q.snappedf(.01)
		break
	falling[c.p]=[clock,a.p+off-c.p]
	return c

func lay(kind:int,male:bool,p:Vector2,yaw:float,size:float)->Dictionary:
	var c={"kind":kind,"male":male,"p":p.snappedf(.01),"yaw":snappedf(yaw,.01),"day":snappedf(life.time,.001),"size":snappedf(size,.01)}
	dead.append(c)
	return c

# What is still going down: since when, and how far beside its place it would come to lie.
var falling={}

# An arrow or a spear. power: 0..1.5, off: how far beside the middle, 0..1. Returns how it went.
# way: where it is sent, away from him unless said.
var luck:=RandomNumberGenerator.new()
func flinch(a:Dictionary,hard:float,way:=Vector2.ZERO):
	if a.get("lie",0.)>.5 or a.has("thrown") or a.get("air",0.)>.05 or not a.get("leap",[]).is_empty():return
	if way==Vector2.ZERO:way=a.p-life.here()
	if not a.has("hurts"):a.hurts=[]
	var big=Beasts.WHAT[a.kind].body.y*a.size
	var clip=Hurts.beast(Vector2.UP.rotated(a.yaw).angle_to(way),clampf(hard,0.,1.),a.speed>Beasts.PACE[a.kind].trot*.9,a.hurts,luck)
	# The bigger, the slower.
	deed(a,clip,Limbs.CLIPS[clip][2]*clampf(.72+.45*big,.75,1.25))

func wound(h:Dictionary,a:Dictionary,power:float,off:float,way:=Vector2.ZERO)->String:
	var w=Beasts.WHAT[a.kind]
	# Heart and lungs lie in the middle.
	var harm=power*lerpf(1.35,.4,off)*dice.randf_range(.85,1.15)
	a.hp-=harm
	a.gore=maxf(a.gore,.5)
	spill(a.p,1.4)
	if a.kind==Beasts.WOLF:h.bold=0.
	if a.hp<=0.:
		if a.kind in [Beasts.DEER,Beasts.BOAR,Beasts.WOLF,Beasts.BEAR] and a.hp>-.35:
			# Hit well, it still runs a little.
			a.bleed=maxf(a.bleed,.3)
			alarm(h,a,life.here())
			flinch(a,1.,way)
			return "deadly"
		fell(h,a)
		alarm_rest(h)
		return "dead"
	a.bleed=maxf(a.bleed,(.014+.085*harm/w.hp)*(1.2-off))
	if a.kind==Beasts.WOLF:
		alarm(h,a,life.here())
	elif a.kind in [Beasts.BOAR,Beasts.BEAR] and dice.randf()<(.55 if a.kind==Beasts.BOAR else .8) and a.p.distance_to(life.here())<22.:
		a.mood="charge"
		a.wait=4.
	else:alarm(h,a,life.here())
	flinch(a,harm/w.hp*1.3,way)
	return "hit"

func alarm_rest(h:Dictionary):
	if not h.list.is_empty():alarm(h,h.list[0],life.here())
	if h.kind==Beasts.WOLF:h.bold=0.

# The animal a flying point meets between two steps: [herd, animal, how far off its middle].
func met(from:Vector3,to:Vector3)->Array:
	var a2=Vector2(from.x,from.z)
	var b2=Vector2(to.x,to.z)
	for h in herds.values():
		for a in h.list:
			var w=Beasts.WHAT[a.kind]
			if a.p.distance_squared_to(b2)>9.:continue
			var way=Vector2.UP.rotated(a.yaw)
			var pair=Geometry2D.get_closest_points_between_segments(a2,b2,a.p-way*w.body.x*a.size*.8,a.p+way*w.body.x*a.size*.8)
			var gap=pair[0].distance_to(pair[1])
			# Small ones are allowed a hand's breadth more: nobody sees that much on a phone.
			if gap>w.body.y*a.size+.09:continue
			var t=0. if a2.is_equal_approx(b2) else a2.distance_to(pair[0])/a2.distance_to(b2)
			var y=lerpf(from.y,to.y,t)-a.y-a.air-w.high*a.size*(1.-.6*a.lie)
			if absf(y)>w.body.y*a.size*1.35+.22:continue
			# How well it sits is told by where it would pass, not by where it first touches.
			var on=b2+(b2-a2).normalized()*(w.body.x+.6)
			pair=Geometry2D.get_closest_points_between_segments(a2,on,a.p-way*w.body.x*a.size*.8,a.p+way*w.body.x*a.size*.8)
			gap=pair[0].distance_to(pair[1])
			var along=pair[1].distance_to(a.p)/(w.body.x*a.size)
			return [h,a,clampf(.55*gap/w.body.y+.6*along+.35*clampf(absf(y)/(w.body.y*a.size)-.4,0.,1.),0.,1.)]
	return []

# The one he is most likely after: nearest to the line he looks along.
func quarry(p:Vector2,aim:Vector2,far:float):
	var best=null
	var least=.35
	for h in herds.values():
		for a in h.list:
			var to=a.p-p
			var d=to.length()
			if d>far or d<.1:continue
			var off=absf(aim.angle_to(to))
			if off<least:
				least=off
				best=a
	return best

# While he sleeps in the open the hours fly, and the pack finds him.
func night(h:float):
	if not life.body.asleep or life.sheltered() or game.climate.sun>.02:return
	var p=life.here()
	if ward(p)>0. or life.builds.room_at(p).get("closed",0.)>.8:return
	for c in cells(p,320.):
		var q=plan(c)
		if q.is_empty() or q.kind!=Beasts.WOLF or is_shy(c) or left(c,q)<=0:continue
		if dice.randf()>h*.09*(1.+1.2*smoothstep(6.,-6.,game.climate.air)):continue
		for k in 12:
			var at=p+Vector2.from_angle(dice.randf()*TAU)*UNSEEN
			if not good(at):continue
			herds.erase(c)
			raise(c,q,left(c,q),at).bold=.35
			life.wake("Kurt ulumasıyla uyandın. Ateş yak")
			game.fx.play_sound("howl",.6)
			return

# How fast a car has to be to kill one outright, m/s: anything at all for a hen, some 35 km/h
# for a deer, near 60 for a cow.
static func deadly(kg:float)->float:return minf(4.+.6*sqrt(maxf(0.,kg-10.)),17.)

# Pushed off by the car and still on its legs: it slides a step or two and then runs.
func thrown(a:Dictionary,dt:float):
	var next=a.p+a.thrown*dt
	var r=Beasts.WHAT[a.kind].body.y*a.size+.05
	if L.drive_dist(next)<.4 or game.scene.solids_near(next,r+2.5).any(func(o):return next.distance_to(Vector2(o.x,o.y))<o.z+r):a.thrown=Vector2.ZERO
	else:a.p=next
	a.thrown*=exp(-dt*5.)
	if a.has("act"):
		a.act[1]+=dt/a.act[2]
		if a.act[1]>=1.:a.erase("act")
	a.speed=0.
	if a.thrown.length()<.6:a.erase("thrown")
	if a.p.distance_squared_to(a.y_at)>.1:
		a.y=L.y(a.p)
		a.y_at=a.p
		a.lay=L.slope(a.p)

# One in front of the car.
func run_over():
	var sim=game.sim
	var v=sim.v.length()
	if v<4.:return
	var way=Vector2.UP.rotated(sim.yaw)
	for h in herds.values():
		for a in h.list.duplicate():
			var to=a.p-sim.p
			if clock<a.get("bumped",-9.) or a.air>1.2 or absf(a.y-sim.stand())>2.6 and Flyover.covered(a.p,0.) or absf(to.dot(way.orthogonal()))>sim.body.x+.05+Beasts.WHAT[a.kind].body.y or absf(to.dot(way))>sim.body.y+.1:continue
			var kg=Beasts.WHAT[a.kind].kg*a.size
			game.fx.play_sound("dent" if kg>20. else "thud",.6)
			if v>7.:
				life.undead.marked(a.p,minf(.3+.008*kg,.95),clampf(.1+.0016*kg+.004*v,.1,.42),.2+.025*v)
				life.stains.lay(a.p+way*.6,1,clampf(.2+.003*kg,.2,.9),way,{"floor":-1,"y":a.y})
				if kg>20.:game.car.panels.bash(life.undead.on_car(a.p,.74),clampf(.0006*kg*v/10.,.02,.2))
			# Heavy ones get away hurt from what a small one does not survive.
			var share=v/deadly(kg)
			a.hp-=Beasts.WHAT[a.kind].hp*share*share
			if share>=1. or a.hp<=0.:
				fell(h,a)
				alarm_rest(h)
			else:
				var side=signf(to.dot(way.orthogonal())+.001)
				flinch(a,share,way)
				a.thrown=sim.v*.95+way.orthogonal()*side*(1.2+.12*v)
				a.bumped=clock+.8
				if share>.5:
					a.gore=maxf(a.gore,.3*share)
					a.bleed=maxf(a.bleed,.02*share)
					spill(a.p,.8)
				alarm(h,a,sim.p)
			sim.v*=1.-.55*kg/(kg+400.)
			if kg>20.:
				life.jolted(clampf(v/45.,0.,.5))
				sim.damage=minf(1.,sim.damage+.0004*kg*v/12.)
			life.say("%s çarptın"%{Beasts.DEER:"Geyiğe",Beasts.RABBIT:"Tavşana",Beasts.BOAR:"Domuza",Beasts.WOLF:"Kurda",Beasts.PARTRIDGE:"Kekliğe",Beasts.DUCK:"Ördeğe",Beasts.SHEEP:"Koyuna",Beasts.HEN:"Tavuğa",Beasts.BEAR:"Ayıya",Beasts.FOX:"Tilkiye",Beasts.DOG:"Köpeğe",Beasts.CAT:"Kediye",Beasts.GOAT:"Keçiye",Beasts.COW:"İneğe"}[a.kind],5.)

# --- Reading the ground -----------------------------------------------------------------

# Prints of the last hours near here: [kind, point, way, hours old].
func prints_near(p:Vector2,reach:float)->Array:
	var out=[]
	for c in cells(p,reach+80.):
		var q=plans.get(c,{})
		if q.is_empty() or left(c,q)<=0:continue
		var w=Beasts.WHAT[q.kind]
		var t=life.time
		var k0=floori(t*6.)
		for k in 3:
			# The last three moves, up to twelve hours back.
			var k1=k0-k
			var from=q.points[pick(q,k1-1)]
			var to=q.points[pick(q,k1)]
			var far=from.distance_to(to)
			if far<2. or Geometry2D.get_closest_point_to_segment(p,from,to).distance_to(p)>reach+3.:continue
			var way=(to-from)/far
			var step=.62*w.body.x*1.6+.12
			var s0=clampf((p-from).dot(way),0.,far)
			var done=smoothstep(0.,.4,t*6.-k1)
			for n in mini(3,q.n):
				var lane=(n-1.)*.8+.3*sin(n*7.)
				for i in range(maxi(0,int((s0-reach)/step)),mini(int(far/step),int((s0+reach)/step))+1):
					var s=i*step
					if s/far>done:break
					# Not every step leaves a mark.
					if hash(Vector3i(q.seed,k1*8+n,i))%10<4:continue
					var side=way.orthogonal()*(lane+.6*sin(s*.11+n*2.)+(w.body.y*.5 if i%2 else -w.body.y*.5))
					var at=from+way*s+side
					if at.distance_to(p)>reach:continue
					# When it stepped here.
					var x=inverse_smooth(s/far)*.4
					out.append([q.kind,at,way.rotated(.066*cos(s*.11+n*2.)),(t-(k1+x)/6.)*24.,q])
	return out

static func inverse_smooth(y:float)->float:
	return .5-sin(asin(1.-2.*clampf(y,0.,1.))/3.)

var near_prints=[]
func tracks(p:Vector2):
	if printed.distance_to(p)<5. and absf(printed_day-life.time)<.01:return
	printed=p
	printed_day=life.time
	near_prints=prints_near(p,24.)
	var counts=[]
	counts.resize(prints.size())
	counts.fill(0)
	var wet=game.weather.wetness
	var snow=game.climate.snow_over(game.felt_chill)
	for q in near_prints:
		# Rain washes them out, snow keeps them well.
		if q[3]>lerpf(12.,3.,wet) or counts[q[0]]>=PRINTS:continue
		var fade=1.-clampf(q[3]/12.,0.,.6)
		var size=1.25+.25*smoothstep(1.,8.,snow)
		var at=Transform3D(Basis(Vector3.UP,-Vector2.UP.angle_to(q[2])).scaled(Vector3.ONE*size),L.xyz(q[1],.018))
		prints[q[0]].set_instance_transform(counts[q[0]],at)
		prints[q[0]].set_instance_custom_data(counts[q[0]],Color(0,0,0,0))
		prints[q[0]].set_instance_color(counts[q[0]],Color(1.4,1.35,1.3).lerp(Color.WHITE,fade) if snow<2. else Color(1.9,2.1,2.5))
		counts[q[0]]+=1
	for k in prints.size():prints[k].visible_instance_count=counts[k]

const SIDES:=["sağa","sağ üste","yukarı","sol üste","sola","sol alta","aşağı","sağ alta"]
# Which way on the screen.
func side(way:Vector2)->String:
	var b=game.camera.global_transform.basis
	var right=Vector2(b.x.x,b.x.z).normalized()
	var up=-Vector2(b.z.x,b.z.z).normalized()
	return SIDES[posmod(roundi(Vector2(way.dot(right),way.dot(up)).angle()/(PI*.25)),8)]

# What the tracks at his feet tell: "" without any.
func read_ground(p:Vector2)->String:
	var drop=null
	for d in blood:
		if d[0].distance_to(p)<1.6 and life.time-d[1]<1.:drop=d
	if drop!=null:
		# The next drop is the way it went.
		for d in blood:
			if d[1]>drop[1] and d[0].distance_to(drop[0])>1.2:return "Kan izi, taze: %s gidiyor"%side(d[0]-drop[0])
		return "Kan izi burada bitiyor"
	var best=null
	for q in near_prints:
		if q[1].distance_to(p)<1.5 and q[3]<=lerpf(12.,3.,game.weather.wetness) and (best==null or q[3]<best[3]):best=q
	if best==null:return ""
	var age="taze" if best[3]<1.5 else ("birkaç saatlik" if best[3]<5. else "eski")
	return "%s izi, %s: %s gitmiş"%[Beasts.WHAT[best[0]].name,age,side(best[2])]

# --- The dead ---------------------------------------------------------------------------

func carcass_at(p:Vector2,reach:=1.5):
	var best=null
	for c in dead:
		var d=c.p.distance_to(p)-Beasts.WHAT[c.kind].body.x*.5
		if d<reach:
			reach=d
			best=c
	return best

# --- Drawing ----------------------------------------------------------------------------

func draw(_dt:float):
	var counts=[]
	counts.resize(sheets.size())
	counts.fill(0)
	var f=Engine.get_physics_interpolation_fraction()
	var eye=life.here()
	for l in herds.values().map(func(h):return h.list)+[life.stock.list]:
		for a in l:
			if a.p.distance_squared_to(eye)>4900. or a.get("hidden",false) or not life.house.sight.sees(a.p):continue
			var k=a.kind*2+(1 if a.male and a.kind in SEXED else 0)
			if counts[k]>=MANY:continue
			if a.air<=0. and a.get("floor",-1)<0:
				# Uphill the head end is the higher one; into a bend it leans.
				var lay_=a.get("lay",Vector2.ZERO)
				a.rise=lerpf(a.get("rise",0.),clampf(atan(lay_.dot(Vector2.UP.rotated(a.yaw))),-.6,.6),.12)
				a.roll=lerpf(a.get("roll",0.),clampf(a.spin*a.speed*.03,-.26,.26),.2)
			var tint=Beasts.tint(a.kind,a.tone)
			var tone=Color(a.tone*tint.r,a.tone*tint.g,a.tone*tint.b,a.gore if game.gore>0 else 0.)
			put(k,counts[k],stands(a,f),tone,stance(a,clock))
			counts[k]+=1
	for c in dead:
		if c.p.distance_squared_to(eye)>4900.:continue
		var k=c.kind*2+(1 if c.male and c.kind in SEXED else 0)
		if counts[k]>=MANY:continue
		var t=1.
		var off=Vector2.ZERO
		if falling.has(c.p):
			t=clampf((clock-falling[c.p][0])/fall_time(c.kind),0.,1.)
			off=falling[c.p][1]*(1.-smoothstep(0.,.8,t))
			if t>=1.:falling.erase(c.p)
		var clip=Limbs.CLIPS[c.get("how","fall")]
		put(k,counts[k],Transform3D((bed(c.p,t) if not c.has("y") else Basis())*Basis(Vector3.UP,-c.yaw).scaled(Vector3.ONE*c.size),L.xyz(c.p+off)+Vector3(0,c.y-L.y(c.p+off) if c.has("y") else 0.,0)),coat_of(c),Color(clip[0]+t*(clip[1]-1),0.,0.,seed_of(c.get("tone",.97))))
		counts[k]+=1
	for k in sheets.size():
		if sheets[k]!=null:sheets[k].visible_instance_count=counts[k]

# Where it is drawn, f of the way from the last step to this one.
func stands(a:Dictionary,f:=1.)->Transform3D:
	var p=a.was.lerp(a.p,f)
	var y=a.y+a.air
	if a.kind==Beasts.DUCK and a.air<=0. and L.dist(p)<-.3:y-=.07
	var basis=Basis(Vector3.UP,-a.yaw)
	if a.air<=0. and a.get("floor",-1)<0:basis=basis*Basis(Vector3.RIGHT,a.get("rise",0.))*Basis(Vector3.BACK,-a.get("roll",0.))
	return Transform3D(basis.scaled(Vector3.ONE*a.size),Vector3(p.x,y,p.y))

# How a noose lies round its neck: the middle, half the width across, along the neck, half the
# height. Read off the same film as the coat is drawn from, so that it goes with every nod.
# At rest, by sheet: height and place of the middle, which way the neck goes there, half width
# and half height. Measured on the skin where it hangs GRIP on the nape and the rest on the neck;
# tests/lasso.gd measures it again.
const GRIP:=.3
const NECKS:={0:[1.325,-0.670,0.902,-0.431,0.063,0.097],1:[1.320,-0.680,0.911,-0.413,0.077,0.108],2:[0.188,-0.133,0.658,-0.753,0.032,0.034],4:[0.605,-0.540,0.003,-1.000,0.134,0.175],5:[0.605,-0.540,0.003,-1.000,0.134,0.175],6:[0.888,-0.528,0.739,-0.673,0.102,0.128],10:[0.234,-0.132,0.934,-0.358,0.027,0.028],11:[0.234,-0.132,0.934,-0.358,0.027,0.028],12:[0.778,-0.458,0.772,-0.636,0.082,0.097],13:[0.778,-0.458,0.772,-0.636,0.082,0.097],14:[0.349,-0.121,0.965,-0.262,0.038,0.040],15:[0.358,-0.121,0.986,-0.168,0.038,0.040],16:[0.904,-0.736,-0.040,-0.999,0.188,0.215],18:[0.510,-0.307,0.709,-0.705,0.055,0.068],20:[0.774,-0.479,0.631,-0.776,0.095,0.117],24:[0.869,-0.432,0.883,-0.469,0.052,0.070],25:[0.869,-0.432,0.883,-0.469,0.052,0.070],26:[1.195,-0.881,0.467,-0.884,0.107,0.179],27:[1.202,-0.878,0.454,-0.891,0.118,0.186]}
func collar(a:Dictionary,f:=1.)->Transform3D:
	# Cat and partridge have no neck to speak of; only a dead one can be meant.
	if not NECKS.has(sheet_of(a)):return Transform3D(Basis.from_scale(Vector3(.05,1.,.05)),L.xyz(a.p,.06))
	if a.has("was"):return round_neck(sheet_of(a),stands(a,f),stance(a,clock))
	var clip=Limbs.CLIPS[a.get("how","fall")]
	return round_neck(sheet_of(a),Transform3D(bed(a.p,1.)*Basis(Vector3.UP,-a.yaw).scaled(Vector3.ONE*a.size),L.xyz(a.p)),Color(clip[0]+clip[1]-1,0.,0.,0.))

static func sheet_of(a:Dictionary)->int:return a.kind*2+(1 if a.male and a.kind in SEXED else 0)

func round_neck(k:int,at:Transform3D,how:Color)->Transform3D:
	var g=NECKS[k]
	var film=necks[k]
	var out=Transform3D(Basis(),Vector3.ZERO)
	var a=joint_of(film,0,how)
	var b=joint_of(film,2,how)
	var m=func(v,w):return Vector3(a[0].dot(v),a[1].dot(v),a[2].dot(v))*(1.-GRIP)+Vector3(b[0].dot(v),b[1].dot(v),b[2].dot(v))*GRIP+w
	var lead=Vector3(a[0].w,a[1].w,a[2].w)*(1.-GRIP)+Vector3(b[0].w,b[1].w,b[2].w)*GRIP
	var v3=func(v):return m.call(Vector4(v.x,v.y,v.z,0.),Vector3.ZERO)
	out.origin=v3.call(Vector3(0,g[0],g[1]))+lead
	var along=v3.call(Vector3(0,g[2],g[3])).normalized()
	var across=v3.call(Vector3.RIGHT)
	across=(across-along*across.dot(along)).normalized()
	out.basis=Basis(across*g[4],along,across.cross(along)*g[5])
	return at*out

static func joint_of(film:Image,b:int,how:Color)->Array:
	var out=[]
	for i in 3:
		var x=b/2*3+i
		var one=func(row):
			var n=clampi(floori(row),0,Limbs.ROWS-2)
			return film.get_pixel(x,n).lerp(film.get_pixel(x,n+1),clampf(row-n,0.,1.))
		var c=one.call(how.r)
		if how.b>.004:c=c.lerp(one.call(how.g),how.b)
		out.append(Vector4(c.r,c.g,c.b,c.a))
	return out

# It lies along the slope, not level in the air above it.
var beds={}
func bed(p:Vector2,t:float)->Basis:
	if not beds.has(p):
		if beds.size()>200:beds.clear()
		var s=L.slope(p).limit_length(.7)
		beds[p]=Basis(Quaternion(Vector3.UP,Vector3(-s.x,1.,-s.y).normalized()))
	return beds[p] if t>=1. else Basis().slerp(beds[p],t)

static func seed_of(tone:float)->float:return floorf(fposmod(tone*7919.37,1.)*32.)

static func row(clip:String,t:float)->float:
	var c=Limbs.CLIPS[clip]
	return c[0]+fposmod(t,1.)*c[1]

# Which two moments of the film it is between, and how far: from what it does, how fast it
# goes and where it holds its head.
static func stance(a:Dictionary,now:float)->Color:
	var who=seed_of(a.tone)
	var own=now+who*3.7
	var idle=func(clip):return row(clip,own/Limbs.CLIPS[clip][2])
	if a.has("act"):
		var c=Limbs.CLIPS[a.act[0]]
		var struck=a.act[0] in Limbs.HURTS
		var on=smoothstep(0.,.05 if struck else .14,(a.act[1]-a.act[3])*a.act[2])*smoothstep(0.,.14,(1.-a.act[1])*a.act[2])
		return Color(c[0]+clampf(a.act[1],0.,1.)*(c[1]-1),row("run",a.phase) if a.act[0] in ["stumble","swerve_l","swerve_r"] else idle.call("stand"),1.-on,who)
	if a.get("sit",0.)>.001:
		# Down on its haunches: the first part of what a dog and a cat do.
		var c=Limbs.CLIPS.act
		return Color(c[0]+.32*a.sit*(c[1]-1),idle.call("stand"),1.-smoothstep(0.,.1,a.sit),who)
	if Beasts.flies(a.kind) and a.air>.05:return Color(row("run",a.phase),idle.call("stand"),1.-smoothstep(1.,1.6,a.gait),who)
	if a.lie>.001:
		return Color(Limbs.CLIPS.lay[0]+minf(a.lie,1.)*(Limbs.CLIPS.lay[1]-1),idle.call("rest"),smoothstep(.85,1.,a.lie),who)
	var low=clampf(-a.neck,0.,1.)
	var rest=idle.call("graze" if low>.5 else ("alert" if a.neck>.5 else "stand"))
	if a.gait<.02:
		if low>.0:return Color(idle.call("stand"),idle.call("graze"),low,who)
		return Color(idle.call("stand"),idle.call("alert"),smoothstep(.3,.8,a.neck),who)
	if a.gait<.3:return Color(rest,row("step" if low>.5 else "walk",a.phase),smoothstep(0.,.3,a.gait),who)
	if a.gait<=1.001:return Color(row("walk",a.phase),row("step",a.phase),low,who)
	if a.gait<1.25 or a.kind in [Beasts.HEN]:return Color(row("walk",a.phase),row("trot",a.phase),smoothstep(1.,1.2,a.gait),who)
	if a.kind in [Beasts.DUCK,Beasts.PARTRIDGE]:return Color(row("trot",a.phase),0.,0.,who)
	return Color(row("trot",a.phase),row("run",a.phase),smoothstep(1.25,1.5,a.gait),who)

# One of its own movements, from start (0..1) on: it stands still for that. secs: how long all
# of it takes. A start below 0 waits a while.
static func deed(a:Dictionary,clip:String,secs:float,start:=0.):
	a.act=[clip,start,secs,maxf(0.,start)]
	a.sit=0.

# With teeth, tusks or paws.
static func blow(a:Dictionary):
	if a.kind==Beasts.BEAR:deed(a,"act",1.5,.3)
	else:deed(a,"strike",.8 if a.kind!=Beasts.BOAR else 1.,.28)
	a.speed*=.25

# One or two of them lift their heads and howl.
func howls(h:Dictionary):
	var n=0
	for a in h.list:
		if a.kind!=Beasts.WOLF or not a.mood in ["calm","stalk","alert"] or a.has("act") or a.lie>.1:continue
		deed(a,"act",3.4,-.2*n)
		n+=1
		if n==2:return

# Which way it goes down: with its back to the viewer, or it would look like one that stands.
static func way_down(yaw:float,ran:bool,eye:Vector2)->String:
	return ("tumble" if ran else "fall")+("_" if Vector2.RIGHT.rotated(yaw).dot(eye)>0. else "")

# Small ones are down sooner than big ones, as everything that falls.
static func fall_time(kind:int)->float:return Limbs.CLIPS.fall[2]*sqrt(maxf(.12,Beasts.WHAT[kind].high*.95))

func coat_of(c:Dictionary)->Color:
	var tone=c.get("tone",.97)
	var t=Beasts.tint(c.kind,tone)*tone
	return Color(t.r,t.g,t.b,.7+1.6*c.get("eaten",0.))

func put(k:int,i:int,at:Transform3D,tone:Color,how:Color):
	sheets[k].set_instance_transform(i,at)
	sheets[k].set_instance_color(i,tone)
	sheets[k].set_instance_custom_data(i,how)
	game.lights.casts.put(sheets[k].get_meta("cast"),at,how,Beasts.WHAT[k/2].body.x*.8+.3)
