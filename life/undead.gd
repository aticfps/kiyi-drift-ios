extends Node3D
# The dead. How many stand where follows from the seed: crowds in the middle of a city, a
# few in a village, hardly one in the woods. They come to what they hear and see: an axe,
# an engine, a shot, a light at night. The living are followed, doors and walls beaten
# down. Who is killed stays dead; the empty place fills up again slowly.
const L=preload("res://world/land.gd")
const Flyover=preload("res://world/flyover.gd")
const Husk=preload("res://life/husk.gd")
const Parts=preload("res://life/parts.gd")
const Hurts=preload("res://life/hurts.gd")
const Limp=preload("res://life/limp.gd")
const Makes=preload("res://drive/makes.gd")
const Field=preload("res://life/field.gd")
const Plans=preload("res://world/plans.gd")
const Loot=preload("res://life/loot.gd")
const Items=preload("res://life/items.gd")
const CELL:=48.
const WAKE:=92.
# Nobody appears nearer than this.
const UNSEEN:=34.
const LEAVE:=125.
const MOST:=50
# And that many at the very most in one cell of the land.
const FULL:=80
const SHEET:=36
const BODIES:=70
const REACH:=.92
# Up to how high each kind gets over something, how long that takes and how often it falls
# on its face behind it. (drive/scramble.gd says how they move.)
const Scramble=preload("res://drive/scramble.gd")
const OVER:=[[1.12,2.7,.5],[.55,2.5,.6],[1.36,1.15,.1]]
const AROUND:=22
# How far out from the shore they follow, metres.
const DEEP:=42.
enum {WALKER,LIMPER,RUNNER}
# m/s: wandering and after someone. hp in good blows of an axe.
const KIND:=[{"slow":.55,"fast":1.28,"hp":1.,"walk":"drag","hunt":"reach"},{"slow":.42,"fast":.95,"hp":.85,"walk":"limp","hunt":"claw"},{"slow":.62,"fast":3.2,"hp":1.1,"walk":"drag","hunt":"run"}]
# Blows of one of them until it gives way, and how far they would rather walk around it.
const DOOR_HITS:=95.
# Blows of one of them on something shut before it loses interest, hearing and seeing nobody.
const PATIENCE:=26

var life
var game
# Share of them that there are; the checks of other things turn it down to nothing.
static var share:=1.
var many:=share
# Who is up and about. See rise() for what one is.
var list=[]
# Lying dead: {"p","y","yaw","look","who","clip","day","home","floor"} and "things" once searched.
var bodies=[]
# Cell -> [how many more or fewer than there would be, day].
var shift={}
# On their way: {"n","from","to","when"}.
var coming=[]
# House -> {floor: how many are left in it}
var housed={}
var clock:=0.
var look:=0.
var called:=0.
var last_reach:=0.
# What they are heard doing.
var throats=preload("res://life/throats.gd").new()
var warned:=0.
var rests:=0.
var warned_wet:=0.
# Those who hold him, and those who are after him.
var holding:=0
var chasing:=0
# The same for the eyes of the player: up at once, down when it has been over for a while.
const LINGER:=3.5
const FEWER:=1.6
var after:=0
var after_for:=0.
var home_hits:=0.
var siege_day:=-1.
var sheets=[]
var mat=ShaderMaterial.new()
var ink=ShaderMaterial.new()
var dice=RandomNumberGenerator.new()
# What stands in the way, by squares of 2 m; squares of 1 m nobody sees through.
var stops={}
var walls={}
var stops_at:=Vector2(1e9,1e9)
var stops_for=[]
var ask=[]
# Ways: outside, and one for each floor of the house at hand.
var outer=null
var inner={}
var inner_of=null
var tasks={}
var plan_in:=0.
# Solved at once instead of on a worker: for the checks, which run faster than time.
var at_once:=false

# Bodies without a will (life/limp.gd): so many move at a time, and so many can lie as they fell.
const LOOSE:=6
const POSES:=32
const LIMP_SEEN:=46.
# Those that move just now, each the same dictionary as in list or bodies.
var loose:=[]
# Whose pose each row holds.
var slots:=[]
var limp_rows:=PackedFloat32Array()
var limp_film:ImageTexture
var limp_new:=false

func setup(to):
	life=to
	game=to.game
	dice.seed=23
	add_child(throats)
	throats.setup(self)
	Husk.make()
	ink.shader=preload("res://life/husk_ink.gdshader")
	mat.next_pass=ink
	ink.set_shader_parameter("film",Husk.film)
	mat.shader=preload("res://life/husk.gdshader")
	mat.set_shader_parameter("film",Husk.film)
	limp_rows.resize(POSES*Husk.F.BONES*12)
	limp_film=ImageTexture.create_from_image(limp_picture())
	slots.resize(POSES)
	for m in [mat,ink]:
		m.set_shader_parameter("limp",limp_film)
		m.set_shader_parameter("films",limp_from())
	for mesh in Husk.meshes:
		sheets.append(life.wild.sheet(mesh,mat,true,SHEET))
		# They belong here, not to the herds.
		life.wild.get_child(-1).reparent(self,false)
	hide()

func warm(aim:Vector3):
	show()
	for m in sheets:
		m.set_instance_transform(0,Transform3D(Basis().scaled(Vector3.ONE*.001),aim))
		m.visible_instance_count=1

func cool():
	for m in sheets:m.visible_instance_count=0
	hide()

func clear():
	finish_tasks()
	shores.clear()
	list=[]
	bodies=[]
	pieces=[]
	loose=[]
	slots.fill(null)
	shift={}
	about={}
	coming=[]
	housed={}
	outer=null
	inner={}
	holding=0
	chasing=0
	after=0
	after_for=0.
	home_hits=0.
	siege_day=-1.
	throats.clear()
	stops_at=Vector2(1e9,1e9)
	cool()

func finish_tasks():
	for k in tasks:WorkerThreadPool.wait_for_task_completion(tasks[k][0])
	tasks.clear()

func _exit_tree():finish_tasks()

func pack()->Dictionary:
	var up=[]
	for z in list:up.append([z.p.snappedf(.01),snappedf(z.yaw,.01),z.look,z.who,z.kind,snappedf(z.hp,.01),snappedf(z.gore,.01),z.home,z.floor,z.low,snappedf(z.y,.01),z.code,z.parts])
	return {"up":up,"bodies":bodies.map(laid),"shift":shift,"coming":coming,"housed":housed,"siege":siege_day,"pieces":pieces.map(func(o):return [o.look,o.who,snappedf(o.gore,.01),o.code,o.row,o.p.snappedf(.01),o.turn.get_rotation_quaternion(),o.floor,o.home,o.size])}

func unpack(from:Dictionary):
	clear()
	bodies=from.get("bodies",[])
	shift=from.get("shift",{})
	coming=from.get("coming",[])
	mend()
	housed=from.get("housed",{})
	siege_day=from.get("siege",-1.)
	for q in from.get("pieces",[]):pieces.append({"look":q[0],"who":q[1],"gore":q[2],"code":q[3],"row":q[4],"p":q[5],"turn":Basis(q[6]),"floor":q[7],"home":q[8],"size":q[9],"v":Vector3.ZERO,"spin":Vector3.ZERO,"lies":true})
	for q in from.get("up",[]):
		var z=rise(q[0],q[4],q[3])
		z.yaw=q[1]
		z.aim=q[1]
		if q[4]!=RUNNER:z.look=q[2]
		z.hp=q[5]
		z.gore=q[6]
		z.home=q[7]
		z.floor=q[8]
		z.low=q[9]
		if q.size()>10:z.y=q[10]
		if q.size()>12:
			z.code=q[11]
			z.parts=q[12]

func lit()->Array:
	return [mat]

# --- How many, and where ----------------------------------------------------------------

static func cell_of(p:Vector2)->Vector2i:
	return Vector2i((p/CELL).floor())

# As it was when nobody had touched it.
static func crowd(c:Vector2i)->int:
	var p=(Vector2(c)+Vector2(.5,.5))*CELL
	if L.dist(p)<4.:return 0
	var e=.03
	var n=L.nearest_node(p)
	if not n.is_empty():
		var out=p.distance_to(n.p)/n.radius
		var most=[0.,.45,1.2,2.3,5.][n.size]
		if n.size==4:e+=lerpf(most,1.7,smoothstep(.1,.95,out))*(1.-smoothstep(.95,1.15,out))
		else:e+=most*(1.-smoothstep(.7,1.9,out))
	if absf(L.road_at(p)[0])<24.:e+=.06
	e+=L.Landmark.crowd(p)
	# In knots rather than spread evenly.
	e*=.35+1.3*L.hash2(c.x,c.y,901)
	return floori(e+L.hash2(c.x,c.y,902))

# How many of them this world has, for every one there would be.
func thick()->float:
	return maxf(0.,many*life.person.k("dead"))

# How many more or fewer than that by now. The place goes back to what it was, one in three days.
func moved(c:Vector2i)->int:
	var s=shift.get(c)
	if s==null:return 0
	var back=int((life.time-s[1])/3.)
	return maxi(0,s[0]-back) if s[0]>0 else mini(0,s[0]+back)

func count(c:Vector2i)->int:
	var by=thick()
	return clampi(roundi(crowd(c)*by)+moved(c),0,FULL) if by>0. else 0

# Counted in heads: it must not go through the share of this world again, or a place grows by
# that much every time one of them comes or goes, until counting it takes for ever.
func add(c:Vector2i,n:int):
	var now=clampi(moved(c)+n,-FULL,FULL)
	if now==0:shift.erase(c)
	else:shift[c]=[now,snappedf(life.time,.01)]

# What an older version let grow out of hand.
func mend():
	for c in shift.keys():
		if shift[c][0]>FULL or shift[c][0]<-FULL:shift.erase(c)
	coming=coming.filter(func(q):return q.n>0 and q.n<=FULL)

# What kind of people were about here.
func surroundings(p:Vector2)->String:
	var c=cell_of(p)
	if not about.has(c):
		if about.size()>400:about.clear()
		about[c]=people_of((Vector2(c)+Vector2(.5,.5))*CELL)
	return about[c]

var about={}
static func people_of(p:Vector2)->String:
	for s in L.Landmark.near(Rect2(p,Vector2.ZERO).grow(50.)):
		if s.kind in ["base","vault"]:return "army"
		if s.kind in ["depot","port"]:return "works"
	var town=L.nearest_node(p)
	if town.is_empty() or town.p.distance_to(p)>town.radius+120.:return "wild"
	return "village" if town.radius<260. else "town"

# Those of a house belong to it.
const TRADES:={"barracks":"army","hq":"army","vault":"army","health":"ward","office":"office","bank":"office","school":"office","library":"office","police":"law","mill":"works","depot":"works","garage":"works","fire":"works","hotel":"food"}

func rise(p:Vector2,kind:int,who:int)->Dictionary:
	var z={"p":p,"was":p,"yaw":dice.randf()*TAU,"aim":0.,"look":Husk.running(who) if kind==RUNNER else Husk.pick(surroundings(p),who),"who":who,"kind":kind,"hp":KIND[kind].hp,"gore":0.,
		"wary":0.,"vault":[],"clip":"idle","t":dice.randf(),"row":0,"from":0.,"fade":1.,"mood":"idle","heat":0.,"goal":p,"think":dice.randf()*.4,"wait":dice.randf()*8.,"pace":0.,
		"size":dice.randf_range(.93,1.05),"home":Vector2i.ZERO,"floor":-1,"low":false,"y":L.y(p),"y_at":p,"side":1. if dice.randf()<.5 else -1.,"stuck":0.,"prey":null,"meal":null,"turn":0.,"stay":0.,
		"climb":[],"over":{},"hits":0,"bored":0.,"sees":false,"held":false,"what":[],
		# What was struck off or hurt: life/parts.gd.
		"code":0,"parts":{},"leak":0.}
	z.aim=z.yaw
	list.append(z)
	return z

static func kind_for(r:float)->int:
	return RUNNER if r<.05 else (LIMPER if r<.38 else WALKER)

# Free ground: nothing solid, no water, not inside a house.
func good(p:Vector2)->bool:
	if L.dist(p)<1. or L.slope(p).length()>.7:return false
	for o in game.scene.solids_near(p,3.5):
		if p.distance_to(Vector2(o.x,o.y))<o.z+.45:return false
	var it=life.house.nearest(p,.5)
	return it==null

func gather(p:Vector2):
	for z in list.duplicate():
		if z.p.distance_to(p)<LEAVE:continue
		list.erase(z)
		if z.floor<0:add(cell_of(z.p),1)
	# Nobody comes out of the woods while the storm of the first night lasts.
	if life.haste>30. or many<=0. or life.arrival.calm(p):return
	var r=ceili(WAKE/CELL)
	var mid=cell_of(p)
	for x in range(-r,r+1):
		for y in range(-r,r+1):
			if list.size()>=MOST:return
			var c=mid+Vector2i(x,y)
			var at=(Vector2(c)+Vector2(.5,.5))*CELL
			if at.distance_to(p)>WAKE:continue
			var n=count(c)
			if n<=0:continue
			for k in mini(n,MOST-list.size()):
				for tries in 8:
					var q=at+Vector2(dice.randf()-.5,dice.randf()-.5)*CELL
					if q.distance_to(p)<(UNSEEN if clock>2. else 15.) or not good(q):continue
					rise(q,kind_for(dice.randf()),dice.randi()%997)
					add(c,-1)
					break
	arrive(p)

# --- Noise ------------------------------------------------------------------------------

# Something loud: everyone within reach turns to it, and those farther off set out.
func hear(p:Vector2,reach:float):
	for z in list:
		var d=z.p.distance_to(p)
		if d>reach or z.mood in ["down","rise","grab"] or z.bored>0. and reach<90.:continue
		if z.heat<9. or not z.sees:
			z.heat=maxf(z.heat,14.)
			if not z.sees:z.goal=p+Vector2.from_angle(dice.randf()*TAU)*d*.12
			z.think=maxf(z.think,dice.randf()*.6)
	if many<=0. or life.person.k("dead")<=0. or reach<60. or life.haste>200. or called>0. and reach<last_reach*1.5:return
	called=9.
	last_reach=reach
	ask=[p,reach,[]]
	var r=ceili(reach/CELL)
	for x in range(-r,r+1):
		for y in range(-r,r+1):
			var c=cell_of(p)+Vector2i(x,y)
			var d=((Vector2(c)+Vector2(.5,.5))*CELL).distance_to(p)
			if d>LEAVE*.8 and d<reach:ask[2].append(c)

# A few cells a step, so that a shot is not felt.
func ask_around():
	if ask.is_empty():return
	for k in 6:
		if ask[2].is_empty():
			ask=[]
			return
		var c=ask[2].pop_back()
		var n=count(c)
		if n<=0:continue
		var at=(Vector2(c)+Vector2(.5,.5))*CELL
		var d=at.distance_to(ask[0])
		var go=0
		for i in n:
			if dice.randf()<.55*(1.-d/ask[1]):go+=1
		if go==0:continue
		add(c,-go)
		send(go,at,ask[0],d/dice.randf_range(.8,1.1))

func send(n:int,from:Vector2,to:Vector2,seconds:float):
	coming.append({"n":n,"from":from.snappedf(1.),"to":to.snappedf(1.),"when":snappedf(life.time+seconds/life.HOUR/24.,.0001)})
	if coming.size()>60:
		var q=coming.pop_front()
		add(cell_of(q.to),q.n)

func arrive(p:Vector2):
	for q in coming.duplicate():
		if life.time<q.when:continue
		coming.erase(q)
		if q.to.distance_to(p)>75.:
			add(cell_of(q.to),q.n)
			continue
		var way=(q.from-p).normalized()
		var asleep=life.body.asleep
		var came=0
		for k in q.n:
			if list.size()>=MOST+20:
				add(cell_of(q.to),1)
				continue
			for tries in 14:
				var at=p+way.rotated(dice.randfn(0.,.35))*((21. if asleep else UNSEEN)+dice.randf()*9.+tries)
				if not good(at):continue
				var z=rise(at,kind_for(dice.randf()),dice.randi()%997)
				z.heat=30.
				z.goal=q.to
				came+=1
				break
		if came>=6:life.onair.saw(-way)
		if came>=6 and warned<=0.:
			warned=60.
			life.say("%s iniltiler yaklaşıyor: %d kadar"%[life.wild.side(way),came],8.)
			for k in 3:throats.far_off(-way if way==Vector2.ZERO else way,.5)
		if came>0 and asleep:rouse()

# One that is up to something within a stone's throw, or any at all in the same room.
func awake_near()->bool:
	var p=life.here()
	var floor_=life.house.floor_ if life.house.inside else -1
	return list.any(func(z):return z.floor==floor_ and (z.heat>0. and z.p.distance_to(p)<32. or z.p.distance_to(p)<(12. if life.sheltered() or behind_walls() else 20.)))

# --- While he sleeps, and at night ------------------------------------------------------

func rouse():
	if not life.body.asleep:return
	life.wake("Dışarıdan iniltiler geliyor" if life.sheltered() or behind_walls() else "İniltilerle uyandın")

func behind_walls()->bool:
	return life.builds.room_at(life.here()).get("shut",false) or life.havens.guarded(life.here())

func beacon()->float:
	# How far his light is seen: fire, torch, lamps.
	if game.lights.dark<.35:return 0.
	var out=0.
	var here=life.here()
	if life.driving():
		if game.lights.state!=0 and life.cars.current()>.1:out=95.
	elif life.flare>0. and not life.hidden():out=42.
	elif game.lights.torch and game.has_lamp() and not life.hidden():out=38.
	if life.house.inside:out*=life.house.shown()
	for f in life.fires.list:
		if f.lit and f.heat>.15 and f.p.distance_to(here)<30.:out=maxf(out,24.+30.*f.heat*(1. if not life.builds.room_at(f.p).get("shut",false) else (.4 if life.builds.cover_at(f.p)<.5 else .15)))
	for l in life.power.lit:
		if l[0].distance_to(here)<40.:out=maxf(out,46. if life.builds.cover_at(l[0])<.5 else 18.)
	return out*game.lights.dark

# Hours passing: now and then a horde comes by in the dark.
func hours(h:float):
	if many<=0. or life.person.k("dead")<=0. or life.over!="":return
	warned=maxf(0.,warned-h*life.HOUR)
	var p=life.here()
	if life.haste>30.:arrive(p)
	if life.body.asleep:
		# One that strays about may stumble over him.
		var open=not (life.sheltered() or behind_walls())
		for z in list:
			if z.floor>=0 or z.p.distance_to(p)>60. or dice.randf()>h*(.12 if open else .012):continue
			z.heat=20.
			z.goal=p
			rouse()
			break
	var days=life.time-life.began
	if days<3. or game.climate.sun>.02 or life.time<siege_day or life.havens.guarded(p):return
	var n=L.nearest_node(p)
	var near=0. if n.is_empty() else 1.-smoothstep(150.,1500.,p.distance_to(n.p)-n.radius)
	var odds=h*.02*minf(3.,days*.3)*(.25+near)*(1.+beacon()/40.)
	if dice.randf()>odds:return
	siege_day=life.time+dice.randf_range(1.2,3.)
	var size=roundi((3.+minf(16.,days*.8))*dice.randf_range(.6,1.2)*(.55+.6*near))
	var from=(n.p-p).normalized() if not n.is_empty() and dice.randf()<.7 else Vector2.from_angle(dice.randf()*TAU)
	send(size,p+from*160.,p,dice.randf_range(20.,70.))
	life.deeds.besieged(size)

# --- What is in the way -----------------------------------------------------------------

func survey(p:Vector2):
	var now=[game.scene.version,life.builds.version,life.cars.list.size(),life.house.item if life.house.ready_ else null,life.fires.list.size(),life.folk.version]
	if now==stops_for and stops_at.distance_squared_to(p)<49.:return
	stops_for=now
	stops_at=p
	stops={}
	walls={}
	var entries=game.scene.settlement.entries
	var own=[]
	for f in life.fires.list:own.append(Vector3(f.p.x,f.p.y,.38))
	for o in game.scene.solids_near(p,46.)+own+life.shelters.discs()+life.cars.discs(p)+life.larder.discs()+life.story.discs(p)+life.folk.discs(p):
		if life.house.replaces(o):continue
		stop(o)
		if entries.has(o):walls[Vector2i(floori(o.x),floori(o.y))]=true
	for o in life.builds.discs_within(p,46.):stop(o)
	for k in life.builds.pieces:
		if k.z>1:continue
		var q=life.builds.pieces[k]
		if q.kind in life.builds.LOW or q.n<3 or q.open:continue
		var e=life.builds.ends(k)
		for i in 5:
			var at=e[0].lerp(e[1],.1+.2*i)
			for side in [-.1,.1]:walls[Vector2i((at+Vector2(side,side)).floor())]=true

func stop(o:Vector3):
	var r=o.z+.45
	for x in range(floori((o.x-r)*.5),floori((o.x+r)*.5)+1):
		for y in range(floori((o.y-r)*.5),floori((o.y+r)*.5)+1):
			var c=Vector2i(x,y)
			if stops.has(c):stops[c].append(o)
			else:stops[c]=[o]

# How far the water is from the middle of the 4 m square, asked once: only on its shore does
# every step have to be looked at.
var shores:={}
func inland(p:Vector2)->float:
	var c=Vector2i((p*.25).floor())
	var had=shores.get(c)
	if had!=null:return had
	if shores.size()>3000:shores.clear()
	had=L.dist((Vector2(c)+Vector2(.5,.5))*4.)
	shores[c]=had
	return had

func blocked(z:Dictionary,p:Vector2)->bool:
	var house=life.house
	if z.floor>=0:return house.hits_on(z.floor,p,.2)
	if house.ready_ and house.hits_on(0,p,.22):return true
	var feet:float=z.y if z.has("y") else L.y(p)
	var deck=Flyover.top(p,feet+Flyover.STEP_UP)>-INF
	for o in stops.get(Vector2i((p*.5).floor()),[]):
		if p.distance_squared_to(Vector2(o.x,o.y))<(o.z+.24)*(o.z+.24) and not Flyover.misses(o,game.scene.levels,feet,1.7,deck):return true
	if deck or inland(p)>4.:return false
	var out=L.drive_dist(p)
	# After somebody they walk on along the bottom; the others keep to the shallows.
	return out<-7. and (z.get("heat",0.)<=0. and out<L.drive_dist(z.p) or out<-DEEP)

# A clear line between two points outside, or in one storey.
func clear_between(a:Vector2,b:Vector2,floor_:int)->bool:
	var d=a.distance_to(b)
	var way=(b-a)/maxf(d,.01)
	var k=.5
	while k<d-.4:
		var q=a+way*k
		if floor_>=0:
			if life.house.hits_on(floor_,q,.02,true):return false
			k+=.25
		else:
			if walls.has(Vector2i(q.floor())):return false
			if life.house.ready_ and life.house.hits_on(0,q,.02,true):return false
			k+=.7
	return true

# --- Ways -------------------------------------------------------------------------------

const RATHER:={"fence":8,"wattle":24,"logs":70,"door":28,"stone":120,"palisade":80,"planks":44,"bricks":150,"wicket":8,"chainlink":60,"sheet":76,"concrete":255,"gate":64,"spikes":40,"sandbags":110,"barricade":60}

func ways(dt:float):
	for k in tasks.keys():
		if not WorkerThreadPool.is_task_completed(tasks[k][0]):continue
		WorkerThreadPool.wait_for_task_completion(tasks[k][0])
		take_way(k,tasks[k][1])
		tasks.erase(k)
	plan_in-=dt
	if plan_in>0. or not tasks.is_empty():return
	var after=false
	var floors={}
	for z in list:
		if z.heat<=0.:continue
		if z.floor>=0:floors[z.floor]=true
		elif z.p.distance_to(life.here())<AROUND*1.35:after=true
	if life.wild.ties.tracking:after=true
	if life.wild.ties.indoors_:floors[0]=true
	if life.wild.ties.leaving:floors[-1]=true
	plan_in=.5 if after or not floors.is_empty() else .25
	if after:solve("out",outside())
	if life.house.ready_:
		for f in floors:
			if f<0:solve(f,within(0,true))
			elif life.house.storeys.has(f):solve(f,within(f))

func solve(key,f):
	if at_once:
		f.solve()
		take_way(key,f)
	else:tasks[key]=[WorkerThreadPool.add_task(f.solve,false,"ways"),f]

func take_way(key,f):
	if key is String:outer=f
	else:inner[key]=f

func outside():
	var p=life.here()
	var n=AROUND*2
	var f=Field.new((p-Vector2(AROUND,AROUND)).floor(),n,n,1.)
	var far=Rect2(f.from-Vector2(3,3),Vector2(n+6,n+6))
	var seen={}
	var deck=Flyover.top(p,game.walker.feet+Flyover.STEP_UP)>-INF
	for c in stops:
		if not far.has_point(Vector2(c)*2.):continue
		for o in stops[c]:
			if seen.has(o) or o.z<=.21 or Flyover.misses(o,game.scene.levels,game.walker.feet,1.7,deck):continue
			seen[o]=true
			f.disc(Vector2(o.x,o.y),o.z+.3)
	var house=life.house
	if house.ready_:
		# Its walls, as squares it covers.
		var half=Vector2(house.s.w,house.s.d)*.5
		var r=half.length()
		var lo=(house.s.p-Vector2(r+1.,r+1.)-f.from).floor().clamp(Vector2.ZERO,Vector2(n,n))
		var hi=(house.s.p+Vector2(r+2.,r+2.)-f.from).floor().clamp(Vector2.ZERO,Vector2(n,n))
		for y in range(int(lo.y),int(hi.y)):
			for x in range(int(lo.x),int(hi.x)):
				var q=house.to_own(f.middle(y*n+x)).abs()-half
				if maxf(q.x,q.y)<.25:f.solid[y*n+x]=1
	for k in life.builds.pieces:
		if k.z>1:continue
		var q=life.builds.pieces[k]
		if q.n<(1 if q.kind=="stone" else 2) or q.open:continue
		var cost=maxi(4,ceili(RATHER.get(q.kind,60)*(.3+.7*q.hp)))
		var x=roundi(k.x*2.-f.from.x)
		var y=roundi(k.y*2.-f.from.y)
		for i in 2:
			if k.z==0:
				if x+i>=0 and x+i<n and y>0 and y<=n:f.down[(y-1)*n+x+i]=cost
			elif y+i>=0 and y+i<n and x>0 and x<=n:f.right[(y+i)*n+x-1]=cost
	# They do not know a trench from a shadow, but the way round one is a little easier.
	life.builds.dug(p)
	for c in life.builds.trenches:
		var x=roundi(c.x*2.-f.from.x)
		var y=roundi(c.y*2.-f.from.y)
		for i in 2:
			for e in [0,2]:
				if x+i>=0 and x+i<n and y+e>0 and y+e<=n:f.down[(y+e-1)*n+x+i]=maxi(f.down[(y+e-1)*n+x+i],5)
				if y+i>=0 and y+i<n and x+e>0 and x+e<=n:f.right[(y+i)*n+x+e-1]=maxi(f.right[(y+i)*n+x+e-1],5)
	if house.inside:
		for g in house.gaps:f.aim(house.to_world(g.at+g.n*.7),worth(g))
	else:f.aim(p)
	return f

# How much farther one goes to spare itself this way in: an open door is best.
func worth(g:Dictionary)->int:
	var o=life.house.state(g.id)
	if life.house.passable(g.id):return 6 if g.window else 0
	return 30+12*o.get("boards",0)+(0 if not g.window or o.get("broken",false) else 2)

const STEP:=.4
# leaving: to what stands open only, not to a window that has to be broken first.
func within(floor_:int,leaving:=false):
	var house=life.house
	var s=house.s
	var o=house.storeys[floor_]
	var f=Field.new(-Vector2(s.w,s.d)*.5,ceili(s.w/STEP),ceili(s.d/STEP),STEP)
	if not o.has("solid"):
		for r in o.rects:f.rect(r.grow(.17))
		o.solid=f.solid
	else:f.solid=o.solid.duplicate()
	var stairs=Plans.flight(s)
	if house.inside and house.floor_==floor_:f.aim(house.to_own(life.here()))
	elif house.inside and not stairs.is_empty():f.aim(foot(floor_,house.floor_>floor_))
	elif floor_>0 and not stairs.is_empty():f.aim(foot(floor_,false))
	else:
		for g in house.gaps:
			if not leaving or house.passable(g.id):f.aim(g.in if g.window else g.at-g.n*.45,worth(g))
	return f

# Where the stairs begin on a floor, going up or down, in the house's own frame.
func foot(floor_:int,up:bool)->Vector2:
	var f=Plans.flight(life.house.s)
	return Vector2(f.x+Plans.FLIGHT*.5,f.a+.3 if up else f.b-.3)

# --- What they notice -------------------------------------------------------------------

func sees(z:Dictionary,p:Vector2,d:float)->bool:
	var house=life.house
	if life.hidden() and not life.driving() or life.creative.unseen():return false
	var peep=house.inside and z.floor<0 and house.floor_==0
	if house.inside:
		if z.floor!=house.floor_ and not peep:return false
	elif z.floor>=0:return false
	var lamp=game.lights.dark>.4 and (life.flare>0. or game.lights.torch and game.has_lamp())
	var far=22.*lerpf(.3,1.,clampf(1.-game.lights.dark,0.,1.))
	if lamp or life.driving():far=maxf(far,26.)
	for f in life.fires.list:
		if f.lit and f.p.distance_to(p)<5.:far=maxf(far,20.)
	if life.power.lamp_near(p,7.) or life.surge.lamp_near(p,7.):far=maxf(far,22.)
	if life.low:far*=.46*(1.-.35*life.skills.share("sneak"))*(.8 if game.walker.going<.15 else 1.)
	else:far*=.62 if game.walker.going<1.1 and not life.driving() else 1.
	far*=(1.-.35*life.canopy)*life.kit.camouflage()*game.exposure.plain(game.weather)
	# A head on the water, and one that has its own in a carcass.
	if life.swimming:far*=.6
	if z.clip=="feed":far*=.6
	# Into a dark room nobody sees far.
	if peep and not (lamp or life.power.lamp_near(p,7.)):far=minf(far,9.)
	# From behind only very near.
	if absf(angle_difference(z.yaw,Vector2.UP.angle_to(p-z.p)))>1.25:far*=.28
	if z.heat>0.:far*=1.25
	if d>maxf(1.4,far):return false
	if peep:return house.peeped(z.p,p) and clear_between(z.p,house.to_world(house.to_own(z.p).clamp(-Vector2(house.s.w,house.s.d)*.5,Vector2(house.s.w,house.s.d)*.5)),z.floor)
	return clear_between(z.p,p,z.floor)

# How fast one that has him before its eyes knows it, per second.
func slow_look(d:float)->float:
	if d<2. or life.driving():return 9.
	return lerpf(1.1,.4,smoothstep(3.,12.,d))*(1.-.3*life.skills.share("sneak")) if life.low else lerpf(6.,2.2,smoothstep(6.,20.,d))

# What it does not notice: neither roused nor looking his way.
func unaware(z:Dictionary,p:Vector2)->bool:
	return z.heat<=0. and not z.sees and not z.mood in ["down","rise","grab"] and (z.wary<.5 or absf(angle_difference(z.yaw,Vector2.UP.angle_to(p-z.p)))>1.25)

# How near he is to being found out: 0 nobody looks, below 1 something wonders, 1 seen.
func alert()->float:
	var out=0.
	for z in list:
		if z.heat>0. and z.sees:return 1.
		if z.heat<=0.:out=maxf(out,minf(.99,z.wary))
	return out

func mind(z:Dictionary,p:Vector2):
	var d=z.p.distance_to(p)
	var was=z.sees
	z.sees=life.over=="" and sees(z,p,d)
	if z.heat<=0. and z.mood=="idle":
		# Whoever keeps low has a moment before it makes out what moves there.
		if z.sees:
			z.wary+=.3*slow_look(d)
			if z.wary<1.:
				z.sees=false
				z.turn=NAN
				z.wait=maxf(z.wait,1.5)
				z.aim=lerp_angle(z.yaw,Vector2.UP.angle_to(p-z.p),.5)
		else:z.wary=maxf(0.,z.wary-.09)
	# Somebody else is nearer than he.
	z.prey=life.folk.prey(z.p,15.) if z.floor<0 and not life.folk.list.is_empty() else null
	if z.prey==null and z.bored<=0.:z.prey=life.wild.ties.prey(z)
	z.meal=life.wild.ties.carcass(z.p,18.) if z.heat<=0. and z.prey==null and z.floor<0 and not z.has("march") else null
	if z.prey!=null and d<z.prey.p.distance_to(z.p)*1.3 and z.sees:z.prey=null
	if z.sees:
		z.wary=1.
		z.goal=p
		z.heat=16.
		z.hits=0
		z.bored=0.
		if not was:
			throats.cry(z,"see" if z.kind!=RUNNER else "scream")
			# The others look where it looks.
			for o in list:
				if o.heat<=0. and o.floor==z.floor and o.p.distance_squared_to(z.p)<80.:
					o.heat=9.
					o.goal=p
		return
	# It has beaten long enough on what does not give way.
	if z.bored>0.:
		z.bored-=.3
		return
	var loud=life.wild.loudness()*(1. if z.floor<0==(not life.house.inside) else .45)
	if life.over=="" and d<loud*(.8 if not life.swimming else .5):
		z.heat=maxf(z.heat,10.)
		z.goal=p if d<6. else p+Vector2.from_angle(dice.randf()*TAU)*d*.12
		return
	var light=beacon()
	if light>d and z.heat<4.:
		z.heat=6.
		z.goal=p
	# Whoever holds him in sight in the mind's eye keeps going to the walls he is behind.
	if z.heat>0. and z.goal.distance_to(p)<5. and (life.house.inside or behind_walls() or life.hidden()):z.heat=maxf(z.heat,2.)

# --- Every physics step -----------------------------------------------------------------

func beat_now()->int:
	return Engine.get_physics_frames() if not at_once else int(clock*60.)

func step(dt:float):
	clock+=dt
	called=maxf(0.,called-dt)
	rests-=dt
	warned_wet-=dt
	var p=life.here()
	look-=dt
	if look<=0.:
		look=.5
		if called<=0.:
			var loud=life.wild.loudness()
			if loud>=60.:hear(p,loud)
		gather(p)
		indoors()
		if not list.is_empty():survey(p)
		for b in bodies.duplicate():
			if life.time-b.day>5.:bodies.erase(b)
	ask_around()
	fall_on(dt if life.haste<=30. else 9.)
	if life.haste>30.:return
	holding=0
	chasing=0
	# Every one of them, whether or not its turn comes in this step.
	for z in list:
		if z.heat>0. and z.sees:chasing+=1
		if z.mood=="grab" and z.held and z.p.distance_squared_to(p)<1.21:holding+=1
	count_on(dt)
	stealing(dt,p)
	if not list.is_empty() or life.wild.ties.tracking:ways(dt)
	var frame=beat_now()
	var crowd_={}
	for i in list.size():
		# One of them may fall within this very step, on stakes or in a fire.
		if i>=list.size():break
		var z=list[i]
		var d=z.p.distance_squared_to(p)
		var by=dt
		# Sixty steps a second are plenty, and farther off fewer: draw() fills in between.
		var every=1 if z.mood=="reel" else ((2 if d<100. else 3) if z.heat>0. and d<1600. else (4 if d<1600. else 8))
		if every>1:
			if (frame+i)%every!=0:continue
			by=dt*every
		z.beat=frame
		z.every=every
		z.think-=by
		if z.think<=0.:
			z.think+=.3
			mind(z,p)
		z.heat=maxf(0.,z.heat-by)
		go(z,by,p)
		if d<900. and (d<36. or (frame+i)%4==0):
			var c=Vector2i(z.p.floor())
			for other in crowd_.get(c,[]):press(z,other)
			for near in [Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)]:
				for other in crowd_.get(c+near,[]):press(z,other)
			if crowd_.has(c):crowd_[c].append(z)
			else:crowd_[c]=[z]
	list=list.filter(func(z):return z.mood!="dead")
	# Nobody goes on whittling with one of them in the room.
	if chasing>0 and rests<=0. and (life.doing.has("job") or life.resting):
		var close=list.any(func(z):return z.sees and z.p.distance_squared_to(p)<330.)
		if close:
			rests=5.
			life.stop()
			life.say("Zombi geliyor!",3.)
	throats.tick(dt)

func count_on(dt:float):
	if chasing>=after:
		after=chasing
		after_for=LINGER if chasing>0 else 0.
		return
	after_for-=dt
	# Fewer than before, but not none: that shows sooner.
	if after_for<=(LINGER-FEWER if chasing>0 else 0.):
		after=chasing
		after_for=LINGER if chasing>0 else 0.

# Creeping past those who do not know of him is what teaches it.
func stealing(dt:float,p:Vector2):
	if not life.low or game.walker.going<.3:return
	var near=false
	for z in list:
		if z.heat>0. and z.sees:return
		near=near or z.heat<=0. and z.p.distance_squared_to(p)<330.
	if near:life.skills.practise("sneak",dt/75.)

# Two that stand in one place move apart.
func press(a:Dictionary,b:Dictionary):
	if a.floor!=b.floor or a.mood in ["down","rise"] or b.mood in ["down","rise"]:return
	var off=a.p-b.p
	var d=off.length()
	if d>=.58 or d<.001:return
	var by=off/d*(.58-d)*.35
	if not blocked(a,a.p+by):a.p+=by
	if not blocked(b,b.p-by):b.p-=by

func play(z:Dictionary,clip:String,t:=0.):
	if z.clip==clip:return
	z.from=z.row
	z.fade=0.
	z.clip=clip
	z.t=t

# Down or up again: it goes as far as the body does, so that hands and feet stay where they are set.
func tumble(z:Dictionary,by:float):
	if not Husk.drifts(z.clip):return
	var way=Husk.way(z.who,z.kind==RUNNER)
	var was=Husk.drift(z.clip,z.t,way)
	z.t=minf(1.,z.t+by)
	var go_=(Husk.drift(z.clip,z.t,way)-was).rotated(z.yaw)*z.size
	if go_==Vector2.ZERO:return
	for axis in 2:
		var q=z.p
		q[axis]+=go_[axis]
		if not blocked(z,q):z.p=q
	settle_floor(z)

func quick(z:Dictionary)->float:
	# Livelier in the dark, stiff in the frost.
	return (.62 if lame(z) else 1.)*(1.+.14*clampf(game.lights.dark,0.,1.))*lerpf(1.,.55,smoothstep(0.,-12.,game.climate.air_at(game.felt_chill)))*(1. if z.floor<0 else .85)

func go(z:Dictionary,dt:float,p:Vector2):
	z.was=z.p
	if z.has("limp"):return
	z.fade=minf(1.,z.fade+dt*5.)
	z.stay-=dt
	if z.leak>0.:
		if fmod(z.leak,.45)<dt:life.stains.lay(z.p,0,.13,Vector2.ZERO,z)
		z.leak-=dt
	var k=KIND[z.kind]
	if not z.climb.is_empty():
		climb(z,dt)
		return
	if not z.vault.is_empty():
		vault(z,dt)
		return
	if not z.over.is_empty():
		clamber(z,dt)
		return
	match z.mood:
		"reel":
			# As far as its feet carry it, and what the blow itself pushes it on.
			var of=Husk.hurt(z.clip)
			if of[0]!="":
				slide(z,Hurts.travel(of[0],of[1],z.t*Hurts.ALL[of[0]][0]).rotated(z.yaw+z.get("off",0.))*z.size*dt)
				z.t=minf(1.,z.t+dt/Hurts.ALL[of[0]][0])
			if z.stay<=0.:z.mood="idle"
			else:
				slide(z,Vector2.from_angle(z.turn)*z.pace*dt)
				z.pace=maxf(0.,z.pace-dt*5.)
			return
		"down":
			tumble(z,dt/Husk.FALLS)
			if z.stay<=0. and z.t>=1.:
				# Those that will not stand again go on where they lie.
				if z.low and z.clip=="front":
					z.mood="idle"
					play(z,"crawl")
					return
				z.mood="rise"
				z.stay=Husk.RISES[1 if z.kind==RUNNER else 0]
				play(z,"rise_back" if z.clip=="back" else "rise")
			return
		"rise":
			tumble(z,dt/Husk.RISES[1 if z.kind==RUNNER else 0])
			if z.low and z.t>=.42:
				# No farther than its arms bring it.
				z.mood="idle"
				play(z,"crawl")
			elif z.t>=1.:z.mood="idle"
			return
		"grab":
			hold(z,dt,p)
			return
		"bang":
			beat(z,dt)
			return
	if z.get("prey")!=null and maul(z,dt):return
	if z.get("meal")!=null and z.heat<=0. and feed(z,dt):return
	var d=z.p.distance_to(p)
	var same=level(z)
	if z.heat>0. and same and life.over=="" and d<REACH and (z.sees or d<.7):
		z.mood="grab"
		z.stay=.55
		z.held=false
		z.pace=0.
		play(z,"grab")
		throats.cry(z,"bite")
		return
	var way=Vector2.ZERO
	var speed=0.
	if z.heat>0.:
		way=course(z,p,d)
		speed=k.fast*quick(z)*(1. if z.sees or z.kind!=RUNNER else .45)
		if z.mood=="bang":return
		if way==Vector2.ZERO:z.heat=minf(z.heat,.6)
	elif z.has("march"):
		# With the great horde, wherever it goes.
		way=(z.march-z.p).normalized()
		speed=(.8 if z.kind!=WALKER else 1.02)*quick(z)
		if z.p.distance_to(z.march)<6.:z.erase("march")
	else:
		z.wait-=dt
		if z.wait<=0.:
			z.wait=dice.randf_range(3.,14.)
			z.turn=dice.randf()*TAU if dice.randf()<.55 and z.floor<0 else NAN
		if not is_nan(z.turn):
			way=Vector2.from_angle(z.turn)
			speed=k.slow*quick(z)
	if z.low:speed=minf(speed,.32)
	var deep=wet(z)
	if deep>.3:
		speed*=1.-.62*smoothstep(.3,1.7,deep)
		# Nothing to go after any more: out of the water again.
		if z.heat<=0. and deep>1.05:
			way=L.shore_normal(z.p)
			speed=.5
	if way==Vector2.ZERO:speed=0.
	z.pace=move_toward(z.pace,speed,dt*(3. if speed>z.pace else 5.))
	if way!=Vector2.ZERO:
		if z.stuck>0.:
			# Along whatever stopped it, to one side for a while.
			z.stuck-=dt
			way=way.rotated(1.25*z.side)
		z.aim=Vector2.UP.angle_to(way)
	z.yaw=lerp_angle(z.yaw,z.aim,1.-exp(-dt*(5. if z.kind==RUNNER else 3.2)))
	if z.pace>.03:
		var moved=slide(z,way*z.pace*dt)
		if moved<z.pace*dt*.3 and z.stuck<=0.:
			# After him it goes over what is low enough for it, if it finds out how.
			if z.heat>0. and z.floor<0 and dice.randf()<(.8 if z.kind==RUNNER else .4) and climbs(z,z.goal):return
			z.stuck=dice.randf_range(.5,1.1)
			z.side=-z.side
			if z.heat<=0.:z.turn=NAN
		# Nearer than arm's length there is no room for two.
		var off=z.p-p
		if same and off.length()<.5 and off.length()>.01:slide(z,off.normalized()*(.5-off.length()))
		var clip="crawl" if z.low else (k.hunt if z.heat>0. and (z.kind!=RUNNER or z.pace>1.8) else k.walk)
		if z.kind==RUNNER and clip!="run" and z.heat>0.:clip="reach"
		if lame(z) and not z.low:clip="limp" if z.heat<=0. or armless(z)>1 else "claw"
		if z.clip!=clip:play(z,clip,z.t if z.clip!="idle" else 0.)
		z.t=fposmod(z.t+moved/Husk.STRIDE[clip]/z.size,1.)
	else:
		if not z.low:play(z,"idle",z.t)
		z.t=fposmod(z.t+dt*.16,1.)
	settle_floor(z)

# After somebody else. False when there is nobody any more.
func maul(z:Dictionary,dt:float)->bool:
	var v=z.prey
	if v.get("gone",false):
		z.prey=null
		return false
	var k=KIND[z.kind]
	var to=v.p-z.p
	var d=to.length()
	z.aim=Vector2.UP.angle_to(to)
	z.yaw=lerp_angle(z.yaw,z.aim,1.-exp(-dt*3.2))
	if d<REACH+.5 and not life.builds.pieces.is_empty() and pen_between(z,v.p):return true
	if d<REACH:
		z.pace=0.
		play(z,"grab")
		z.t=fposmod(z.t+dt/1.25,1.)
		if z.stay<=0.:
			z.stay=1.25
			if v.has("neck"):life.wild.ties.mauled(v,dice.randf_range(.16,.32),"zombiler parçaladı",z.p)
			else:life.folk.bitten(v)
		return true
	z.pace=move_toward(z.pace,k.fast*quick(z) if not z.low else .32,dt*3.)
	var step_=to/d
	if z.stuck>0.:
		z.stuck-=dt
		step_=step_.rotated(1.25*z.side)
	var moved=slide(z,step_*z.pace*dt)
	if moved<z.pace*dt*.3 and z.stuck<=0.:
		if d<9. and not life.builds.pieces.is_empty():
			# A pen between them: it goes for the fence.
			if pen_between(z,z.p+step_*1.2):return true
		z.stuck=dice.randf_range(.5,1.1)
		z.side=-z.side
	var clip="crawl" if z.low else ("claw" if lame(z) else k.hunt)
	if z.clip!=clip:play(z,clip)
	z.t=fposmod(z.t+moved/Husk.STRIDE[clip]/z.size,1.)
	settle_floor(z)
	return true

# Sets about the built piece between it and a point, if there is one.
func pen_between(z:Dictionary,to:Vector2)->bool:
	var piece=between(z.p,z.p+(to-z.p)/1.6)
	if piece==null or life.builds.pieces[piece].open:return false
	z.mood="bang"
	z.stay=1.25
	z.what=["piece",piece]
	z.heat=maxf(z.heat,7.)
	z.goal=to
	z.aim=Vector2.UP.angle_to(to-z.p)
	play(z,"bang")
	return true

# Down on its knees at what lies there. False when there is nothing left.
func feed(z:Dictionary,dt:float)->bool:
	var c=z.meal
	if not life.wild.ties.fresh(c) or not life.wild.dead.has(c):
		z.meal=null
		return false
	var to=c.p-z.p
	var d=to.length()
	z.aim=Vector2.UP.angle_to(to)
	z.yaw=lerp_angle(z.yaw,z.aim,1.-exp(-dt*3.2))
	if d<.62+life.wild.Beasts.WHAT[c.kind].body.y*c.size:
		z.pace=0.
		play(z,"feed")
		z.t=fposmod(z.t+dt/1.6,1.)
		life.wild.ties.eat(c,dt)
		return true
	z.pace=move_toward(z.pace,KIND[z.kind].slow*1.5*quick(z) if not z.low else .32,dt*3.)
	var way=to/d
	if z.stuck>0.:
		z.stuck-=dt
		way=way.rotated(1.25*z.side)
	var moved=slide(z,way*z.pace*dt)
	if moved<z.pace*dt*.3 and z.stuck<=0.:
		z.stuck=dice.randf_range(.5,1.1)
		z.side=-z.side
	var clip="crawl" if z.low else KIND[z.kind].walk
	if z.clip!=clip:play(z,clip)
	z.t=fposmod(z.t+moved/Husk.STRIDE[clip]/z.size,1.)
	settle_floor(z)
	return true

# How deep in water it stands; on ice not at all.
func wet(z:Dictionary)->float:
	if inland(z.p)>14.:return 0.
	if z.floor>=0 or Flyover.top(z.p,z.y+Flyover.STEP_UP)>-INF:return 0.
	var deep=life.depth_at(z.p)
	return 0. if deep>0. and life.frozen(z.p) else deep

# Thrown over by a boar or a bear.
func swiped(z:Dictionary,harm:float,way:Vector2):
	z.hp-=harm
	z.gore=minf(.98,maxf(z.gore,.35)+harm*.35)
	life.wild.spill(z.p+way*.4,.8)
	game.fx.play_sound("thud",.5*(1.-smoothstep(5.,45.,z.p.distance_to(life.here()))),.8)
	if z.hp<=0.:fell(z,way)
	else:
		throats.cry(z,"pain")
		topple(z,way)

func level(z:Dictionary)->bool:
	if life.up_high() or life.hidden() and not life.driving():return false
	if life.driving():return false
	# On top of a wall he is out of its reach.
	if not game.walker.over.is_empty() and game.walker.lift>1.:return false
	# Below a swimmer it reaches him as long as it stands no deeper than its arms are long.
	if life.swimming and wet(z)>2.15 or apart(z,game.walker.feet):return false
	return z.floor==(life.house.floor_ if life.house.inside else -1)

# Moves as far as it can, along a wall if need be. Returns how far.
func slide(z:Dictionary,by:Vector2)->float:
	var from=z.p
	if not life.builds.trenches.is_empty() and z.floor<0:
		var deep=life.builds.dug(from)
		if deep>0:
			by*=.3
			if not z.get("sunk",false):
				# In it goes, onto the stakes if there are any.
				z.sunk=true
				if deep>1 and not z.low:
					wound(z,dice.randf_range(.25,.6),by.normalized(),.8)
					if z.mood=="dead":return 0.
				if not z.mood in ["down","rise","dead"] and dice.randf()<.75:topple(z,by.normalized())
				return 0.
		else:z.sunk=false
	for axis in 2:
		var q=z.p
		q[axis]+=by[axis]
		if not blocked(z,q):z.p=q
	return from.distance_to(z.p)

# In or out of the house at hand.
func settle_floor(z:Dictionary):
	var house=life.house
	if house.ready_ and z.floor<=0:
		var q=house.to_own(z.p).abs()
		var inside=q.x<house.s.w*.5-.1 and q.y<house.s.d*.5-.1
		if inside and z.floor<0:
			z.floor=0
			z.home=house.key_of(house.s)
			tally(z.home,0,1)
		elif not inside and z.floor==0:
			z.floor=-1
			tally(z.home,0,-1)
	if z.floor>=0:
		if house.ready_:z.y=house.s.y+Plans.level(house.s,z.floor)
	elif z.p.distance_squared_to(z.y_at)>.05:
		var up=game.scene.raised(z.p,z.y)
		z.y=L.y(z.p)+(up if up>.05 else -game.walker.in_snow)
		var deep=wet(z)
		if deep>0.:z.y-=minf(2.4,deep)
		if deep>1.3 and z.heat>0. and warned_wet<=0. and z.p.distance_to(life.here())<30.:
			warned_wet=600.
			life.say("Suya giriyorlar! Dipten yürüyüp peşinden gelirler",7.)
		z.y_at=z.p

func tally(key:Vector2i,f:int,n:int):
	if not housed.has(key):housed[key]={}
	housed[key][f]=maxi(0,housed[key].get(f,0)+n)

# Which way now. ZERO when there is none; may turn to beating on what is before it.
func course(z:Dictionary,p:Vector2,d:float)->Vector2:
	var house=life.house
	if z.floor>=0:
		if not house.ready_ or not inner.has(z.floor):return Vector2.ZERO
		var q=house.to_own(z.p)
		if house.inside and house.floor_!=z.floor:
			var up=house.floor_>z.floor
			if q.distance_to(foot(z.floor,up))<.55:
				z.climb=[up,0.]
				return Vector2.ZERO
		elif not house.inside:
			if z.floor>0 and q.distance_to(foot(z.floor,false))<.55:
				z.climb=[false,0.]
				return Vector2.ZERO
			var k=gate(q,-1.)
			if k>=0:
				if k>=house.WIN and house.passable(k):
					z.vault=[k,1.,0.]
					return Vector2.ZERO
				if house.passable(k):return (house.to_world(house.gap(k).at+house.gap(k).n*.9)-z.p).normalized()
				at_door(z,k)
				return Vector2.ZERO
		if z.sees and d<1.6:return (p-z.p).normalized()
		var f=inner[z.floor]
		var to=f.next(q)
		if to.is_empty():return (p-z.p).normalized() if d<2.5 and house.inside else Vector2.ZERO
		return (f.middle(to[0])-q).rotated(house.s.yaw).normalized()
	# Someone who shut himself in somewhere: a car, a tent.
	if life.hidden() and not life.driving() and not house.inside:
		if d<1.7:
			z.mood="bang"
			z.stay=1.25
			z.what=["home"]
			z.aim=Vector2.UP.angle_to(p-z.p)
			play(z,"bang")
			return Vector2.ZERO
		return (p-z.p).normalized()
	if life.driving():
		if d<2.3 and game.sim.v.length()<3.:
			z.mood="bang"
			z.stay=1.25
			z.what=["car"]
			z.aim=Vector2.UP.angle_to(p-z.p)
			play(z,"bang")
			return Vector2.ZERO
	if life.up_high() and d<1.6:
		z.mood="bang"
		z.stay=1.25
		z.what=["tower"]
		play(z,"bang")
		return Vector2.ZERO
	if house.inside or house.ready_ and house.off(house.s,z.goal)<0.:
		var k=gate(house.to_own(z.p),1.)
		if k>=0:
			if k>=house.WIN and house.passable(k):
				z.vault=[k,-1.,0.]
				return Vector2.ZERO
			if house.passable(k):return (house.to_world(house.gap(k).at-house.gap(k).n*.9)-z.p).normalized()
			at_door(z,k)
			return Vector2.ZERO
	if z.goal.distance_to(p)<4. and outer!=null and outer.index(z.p)>=0:
		if d<2.2 and z.sees:return (p-z.p).normalized()
		var to=outer.next(z.p)
		if not to.is_empty():
			var at=outer.middle(to[0])
			if to[1]>0 and (at-z.p).length()<1.25:
				var piece=between(z.p,at)
				if piece!=null:
					z.mood="bang"
					z.stay=1.25
					z.what=["piece",piece]
					z.aim=Vector2.UP.angle_to(at-z.p)
					play(z,"bang")
					return Vector2.ZERO
			return (at-z.p).normalized()
	var off=z.goal-z.p
	return off.normalized() if off.length()>1. else Vector2.ZERO

# The way in or out it stands at: side 1 outside, -1 inside. -1 when at none.
func gate(q:Vector2,side:float)->int:
	var house=life.house
	var shut=-1
	var free=false
	for g in house.gaps:
		var out=(q-g.at).dot(g.n)*side
		var along=absf((q-g.at).dot(g.n.orthogonal()))
		var open=house.passable(g.id)
		free=free or open
		if out<-.3 or out>1.15 or along>g.w*.5+.15:continue
		if open or not g.window:return g.id
		if along<g.w*.4:shut=g.id
	# While there is an open way in nobody beats on glass.
	return -1 if free else shut

func at_door(z:Dictionary,k:int):
	z.mood="bang"
	z.stay=1.25
	z.what=["door",k,life.house.key_of(life.house.s)]
	z.aim=Vector2.UP.angle_to((life.house.to_world(life.house.gap(k).at)-z.p))
	play(z,"bang")

# The built piece between two points.
func between(a:Vector2,b:Vector2):
	var best=null
	var least=1e9
	for k in life.builds.pieces:
		if k.z>1 or life.builds.pieces[k].n==0:continue
		var e=life.builds.ends(k)
		if Geometry2D.segment_intersects_segment(a,a+(b-a)*1.6,e[0],e[1])==null:continue
		var d=life.builds.middle(k).distance_to(a)
		if d<least:
			least=d
			best=k
	return best

# Over a sill, in or out; every other one falls on its face on the far side.
func vault(z:Dictionary,dt:float):
	var house=life.house
	var g=house.gap(z.vault[0]) if house.ready_ else {}
	if g.is_empty():
		z.vault=[]
		return
	z.vault[2]=minf(1.,z.vault[2]+dt/1.9)
	var t=z.vault[2]
	var from=g.out if z.vault[1]<0. else g.in
	var to=g.in if z.vault[1]<0. else g.out
	z.p=house.to_world(from.lerp(to,t))
	z.y=house.s.y+Plans.FLOOR*(t if z.vault[1]<0. else 1.-t)+.8*sin(PI*t)
	z.yaw=Vector2.UP.angle_to((to-from).rotated(house.s.yaw))
	z.aim=z.yaw
	play(z,KIND[z.kind].hunt)
	z.t=fposmod(z.t+dt*.5,1.)
	if t<1.:return
	z.vault=[]
	z.y_at=Vector2.INF
	settle_floor(z)
	if dice.randf()<.5:topple(z,(to-from).rotated(house.s.yaw).normalized())

# Struck while it hangs over the sill: back to the nearer side.
func off_sill(z:Dictionary):
	if not z.over.is_empty():
		# Knocked off a fence it falls to the side it is on.
		var o=z.over
		z.over={}
		z.p=o.to if o.t>.6 else o.from
		z.y_at=Vector2.INF
		settle_floor(z)
	if z.vault.is_empty():return
	var g=life.house.gap(z.vault[0])
	z.vault=[]
	if g.is_empty():return
	var a=life.house.to_world(g.in)
	var b=life.house.to_world(g.out)
	z.p=a if z.p.distance_to(a)<z.p.distance_to(b) else b
	z.y_at=Vector2.INF
	settle_floor(z)

# --- Over fences ------------------------------------------------------------------------

func climbs(z:Dictionary,to:Vector2)->bool:
	if z.low or lame(z) or armless(z)>1 or wet(z)>.4 or z.p.distance_squared_to(stops_at)>1600.:return false
	var dir=(to-z.p).normalized()
	var discs=[]
	var deck=Flyover.top(z.p,z.y+Flyover.STEP_UP)>-INF
	var c=Vector2i((z.p*.5).floor())
	for x in range(-2,3):
		for y in range(-2,3):
			for o in stops.get(c+Vector2i(x,y),[]):
				if not discs.has(o) and not Flyover.misses(o,game.scene.levels,z.y,1.7,deck):discs.append(o)
	var tops=game.scene.tops
	var o=Scramble.ahead(z.p,dir,Flyover.y(z.p,z.y+Flyover.STEP_UP),discs,func(d)->float:return tops.get(d,-1.),game.scene.breakage.sort_of,func(q):return blocked(z,q))
	if not o.has("kind") or o.h>OVER[z.kind][0]:return false
	o.secs=OVER[z.kind][1]*lerpf(.7,1.,clampf(o.h,0.,1.))/quick(z)
	z.over=o
	z.pace=0.
	z.aim=Vector2.UP.angle_to(o.way)
	play(z,"over")
	return true

func clamber(z:Dictionary,dt:float):
	var o=z.over
	o.t=minf(1.,o.t+dt/o.secs)
	var at=Scramble.moment(o,o.t)
	z.p=o.from+o.way*at.x if o.t<1. else o.to
	z.y=o.y+at.y
	z.yaw=lerp_angle(z.yaw,z.aim,1.-exp(-dt*8.))
	# The film runs by where it is, not by the clock: low ones and high ones share it.
	var how=Scramble.HOW[o.kind]
	z.t=o.t/how[5]*.4 if o.t<how[5] else (.4+(o.t-how[5])/(how[6]-how[5])*.3 if o.t<how[6] else .7+(o.t-how[6])/(1.-how[6])*.3)
	if o.t<1.:return
	z.over={}
	z.y_at=Vector2.INF
	settle_floor(z)
	if dice.randf()<OVER[z.kind][2]:
		z.mood="down"
		z.stay=dice.randf_range(.9,2.)
		play(z,"front")
		throats.noise("thud",z.p,-1,.3,20.,.8)
	else:play(z,"idle")

# Up or down the stairs, three seconds long.
func climb(z:Dictionary,dt:float):
	var house=life.house
	if not house.ready_:
		z.climb=[]
		return
	z.climb[1]+=dt/3.
	var up=z.climb[0]
	var f=Plans.flight(house.s)
	var t=minf(1.,z.climb[1])
	var x=f.x+Plans.FLIGHT*.5
	z.p=house.to_world(Vector2(x,lerpf(f.a+.3,f.b-.3,t if up else 1.-t)))
	z.y=house.s.y+lerpf(Plans.level(house.s,z.floor),Plans.level(house.s,z.floor+(1 if up else -1)),t)
	z.yaw=Vector2.UP.angle_to(Vector2(0,-1 if up else 1).rotated(house.s.yaw))
	z.aim=z.yaw
	play(z,KIND[z.kind].walk)
	z.t=fposmod(z.t+dt*.7,1.)
	if t>=1.:
		tally(z.home,z.floor,-1)
		z.floor+=1 if up else -1
		tally(z.home,z.floor,1)
		z.climb=[]

# --- Hands and teeth --------------------------------------------------------------------

func hold(z:Dictionary,dt:float,p:Vector2):
	z.t=fposmod(z.t+dt/1.25,1.)
	z.aim=Vector2.UP.angle_to(p-z.p)
	z.yaw=lerp_angle(z.yaw,z.aim,1.-exp(-dt*7.))
	var d=z.p.distance_to(p)
	if not level(z) or life.over!="" or d>1.35:
		z.mood="idle"
		return
	if d>.72:slide(z,(p-z.p)/d*dt*.9)
	if z.stay<=0.:
		z.stay=1.25
		# Without arms it seldom gets hold of him.
		if d<1.15 and z.held and dice.randf()>=[0.,.18,.6][armless(z)]:
			life.fight.bitten(z)
			if life.swimming:
				life.body.breath=maxf(0.,life.body.breath-.16)
				life.say("Ayağından aşağı çekiyor! Uzaklaş",4.)
		z.held=d<1.15

# Beats on whatever keeps it out.
func beat(z:Dictionary,dt:float):
	z.t=fposmod(z.t+dt/1.25,1.)
	z.yaw=lerp_angle(z.yaw,z.aim,1.-exp(-dt*7.))
	if z.stay>0.:return
	z.stay=1.25
	if armless(z)>0 and dice.randf()<[0.,.4,.8][armless(z)]:return
	z.hits+=1
	if z.hits>PATIENCE+z.who%20:
		z.hits=0
		z.bored=dice.randf_range(60.,140.)
		z.heat=0.
		z.wait=0.
	if z.heat<=0.:
		z.mood="idle"
		return
	var near=z.p.distance_to(life.here())
	throats.noise("pound" if z.what[0]!="car" else "panel",z.p,z.floor,.6,42.,dice.randf_range(.85,1.1))
	# The others hear it too.
	if dice.randf()<.2:hear(z.p,22.)
	var over_=true
	match z.what[0]:
		"door":
			if life.house.ready_ and life.house.key_of(life.house.s)==z.what[2] and not life.house.passable(z.what[1]):over_=life.house.pound(z.what[1],1./DOOR_HITS)
		"piece":
			if life.builds.pieces.has(z.what[1]) and not life.builds.pieces[z.what[1]].open:
				var q=life.builds.pieces[z.what[1]]
				var sharp=q.kind=="spikes" and q.n>1
				over_=life.builds.pound(z.what[1],1.)
				# It leans on the stakes with all its weight.
				if sharp and dice.randf()<.16:
					wound(z,dice.randf_range(.14,.4),(z.p-life.builds.middle(z.what[1])).normalized(),.25)
					return
		"tower":
			if life.up_high():over_=life.builds.pound_near(life.here(),1.)
		"home":
			if life.home.get("kind","")=="hut":over_=life.builds.pound_near(life.here(),1.)
			elif life.hidden() and not life.driving():
				home_hits+=1.
				over_=home_hits>{"tent":4.,"car":26.,"van":34.}.get(life.home.get("kind",""),60.)
				if over_:
					home_hits=0.
					life.say("Kapıyı kırdılar!",4.)
					life.step_out()
		"car":
			over_=not life.driving() or near>2.6 or game.sim.v.length()>3.
			if not over_:life.fight.on_car(z)
	if z.what[0] in ["door","piece","home"]:life.deeds.beaten(over_ and z.what[0]!="home" or z.what[0]=="home" and life.home.is_empty())
	if over_:z.mood="idle"
	elif life.body.asleep:life.wake("Kapıya vuruluyor!")

# --- Struck -----------------------------------------------------------------------------

# way: where the blow comes to. push: chance it goes down. Returns "dead", "down" or "hit".
# with: how a blow of his came: force (metres a second), kind, side (to his left -1, right 1), seen
# (from where he stands).
func wound(z:Dictionary,harm:float,way:Vector2,push:float,with:={})->String:
	z.hp-=harm
	z.gore=minf(.98,maxf(z.gore,.35)+harm*.35)
	z.heat=maxf(z.heat,12.)
	z.bored=0.
	z.goal=life.here()
	life.wild.spill(z.p+way*.4,.8)
	bleed_out(z,harm,way,with)
	var drops=hurt_part(z,way,with) if with.has("part") else false
	if z.hp<=0.:
		fell(z,way)
		return "dead"
	throats.cry(z,"pain")
	if drops or dice.randf()<push:
		var faced=z.yaw
		var stood=not z.clip in ["back","front","rise","rise_back"]
		topple(z,way)
		if drops and stood:
			# The leg goes from under it: forward, and on from there on its arms.
			z.yaw=faced
			z.turned=0.
			if z.clip!="front":play(z,"front")
			z.stay=dice.randf_range(1.5,2.2)
		return "down"
	if not z.mood in ["down","rise"]:
		shove(z,way,with.get("force",1.2),reel(z,harm,way,with))
		# It answers at once.
		z.fade=.4
	return "hit"

# What a blow throws out of it: steel and lead much of it, a fist hardly any.
func bleed_out(z:Dictionary,harm:float,way:Vector2,with:Dictionary):
	var much={"blade":1.,"iron":.8,"shot":1.1,"wood":.55,"point":.6,"arrow":.4,"fist":.12,"kick":.08}.get(with.get("kind",""),.4)*clampf(.4+harm,.4,1.3)
	if much>.25:life.stains.lay(z.p+way*(.35+.5*much),1,.30+.30*much,way,z)
	# Those within reach of it get their share.
	if with.get("kind","") in ["blade","iron","wood","point"]:life.bloody=minf(1.,life.bloody+.07*much)

# How it takes a blow: life/hurts.gd says, from where it lands, whence it comes, how hard it is and
# what it was doing.
var luck:=RandomNumberGenerator.new()
func reel(z:Dictionary,harm:float,way:Vector2,with:Dictionary)->String:
	var runs=z.kind==RUNNER
	var to=Vector2.UP.rotated(z.yaw).angle_to(way)
	var hard=clampf(maxf(with.get("force",0.)/3.6,harm/.9),.05,1.)
	var going={"run":1.,"reach":.4,"claw":.3}.get(z.clip,0.)
	if not z.has("hurts"):z.hurts=[]
	var how=Hurts.choose({"way":to,"hard":hard,"kind":with.get("kind",""),"at":with.get("at",""),"half":with.get("half",0.),"over":with.get("over",false),
		"blocked":absf(to)>1.9 and z.p.distance_to(life.here())<3.2},
		{"pace":going,"hurt":clampf(1.-z.hp,0.,1.),"heavy":(.85 if runs else 1.)*z.get("size",1.)},z.hurts,luck)
	# How far the blow goes beside the way its feet take it.
	var ahead=Hurts.ALL[how[0]][2]
	z.off=0.
	if ahead!=0. and Hurts.ALL[how[0]][3]==0.:z.off=clampf(wrapf(to-(PI if ahead<0. else 0.),-PI,PI),-.6,.6)
	return Husk.hurt_clip(how[0],how[1])

func shove(z:Dictionary,way:Vector2,speed:float,clip:=""):
	off_sill(z)
	if clip=="":clip=reel(z,0.,way,{"force":speed,"at":"chest"})
	var of=Husk.hurt(clip)
	z.mood="reel"
	z.stay=maxf(.45,Hurts.ALL[of[0]][0]*.94)
	z.turn=way.angle()
	# Its steps take it most of the way.
	z.pace=speed*(.45 if Hurts.ALL[of[0]][1]>0 else 1.)
	z.climb=[]
	z.clip=""
	play(z,clip)

# Which way it falls: on its back or its face, turning so far as the blow sends it. What is left of
# that turn when it begins to fall is worked off on the way down.
func falls_by(z:Dictionary,way:Vector2)->String:
	var back=Vector2.UP.rotated(z.yaw).dot(way)<0.
	var by=clampf(wrapf(Vector2.UP.angle_to(-way if back else way)-z.yaw,-PI,PI),-1.1,1.1)
	z.yaw+=by
	z.turned=-by
	return "back" if back else "front"

static func still_turned(z:Dictionary)->float:
	return z.get("turned",0.)*(1.-smoothstep(0.,.42,z.t)) if z.get("turned",0.)!=0. and z.clip in ["back","front"] else 0.

func topple(z:Dictionary,way:Vector2):
	off_sill(z)
	z.climb=[]
	z.mood="down"
	z.stay=dice.randf_range(2.2,4.2)
	z.pace=0.
	if z.clip in ["back","front"]:play(z,z.clip)
	else:play(z,falls_by(z,way))
	# Some do not get their legs under them again.
	if z.clip=="front" and z.hp<.35 and dice.randf()<.5:z.low=true

func fell(z:Dictionary,way:Vector2):
	z.mood="dead"
	if not z.over.is_empty():off_sill(z)
	throats.cry(z,"end")
	list.erase(z)
	var limp=z.get("limp")
	var lies=limp!=null or z.clip in ["back","front","crawl"] or z.clip in ["rise","rise_back"] and z.t<.45
	var row=z.row
	var from=z.p
	if z.clip in ["crawl","rise","rise_back"] and lies:
		z.clip="back" if z.clip=="rise_back" else "front"
		z.t=1.
	elif not lies:
		z.clip=falls_by(z,way)
		z.t=0.
	# Where it comes to rest; until then it is drawn on its way there.
	var t=z.t
	if limp==null:
		for k in 8:tumble(z,(1.-t)/8.+.001)
	bodies.append({"p":z.p.snappedf(.01),"y":snappedf(z.y,.01),"yaw":snappedf(z.yaw,.01),"look":z.look,"who":z.who,"clip":z.clip,"day":snappedf(life.time,.001),"home":z.home if z.floor>=0 else Vector2i.ZERO,"floor":z.floor,"size":z.size,"gore":z.gore,"t":t,"from":from-z.p,"turned":z.get("turned",0.) if t<1. else 0.,"row":row,"fade":0. if t in [0.,1.] else 1.,"code":z.code})
	if limp!=null:hand_on(z,bodies.back())
	if bodies.size()>BODIES:bodies.pop_front()
	if z.floor>=0 and housed.has(z.home):housed[z.home][z.floor]=maxi(0,housed[z.home].get(z.floor,1)-1)
	life.wild.spill(z.p,1.5)
	if limp==null:life.stains.lay(z.p+Vector2.UP.rotated(z.yaw)*(.6 if z.clip=="front" else -.6),2,.3+.25*z.gore,Vector2.ZERO,z)

# On a deck above or below somebody whose feet are at this height.
func apart(z:Dictionary,feet:float)->bool:
	return z.floor<0 and absf(z.y-feet)>1.8 and Flyover.covered(z.p,0.)

# The nearest one a blow would reach, seen from p along aim. gap: how far off the line.
func before(p:Vector2,aim:Vector2,reach:float,gap:=1.1):
	var best=null
	var least=1e9
	var floor_=life.house.floor_ if life.house.inside else -1
	for z in list:
		if z.floor!=floor_ or apart(z,game.walker.feet):continue
		var to=z.p-p
		var d=to.length()
		if d>reach:continue
		var off=absf(aim.angle_to(to)) if d>.3 else 0.
		if off>gap:continue
		if d+off*.6<least:
			least=d+off*.6
			best=z
	return best

func nearest(p:Vector2,reach:float):
	return before(p,Vector2.UP,reach,9.)

# What flies from one point to another meets: [who, how far off its middle, whether that is the head,
# which part (life/parts.gd), where].
const ROOM:=.09
func met(from:Vector3,to:Vector3)->Array:
	var a=Vector2(from.x,from.z)
	var b=Vector2(to.x,to.z)
	for z in list:
		if z.p.distance_squared_to(b)>7.:continue
		var q=Geometry2D.get_closest_point_to_segment(z.p,a,b)
		# With its arms out it reaches as far as this, and lying down farther.
		var off=q.distance_to(z.p)
		if off>(1.1 if z.mood in ["down","rise"] or z.low or z.has("limp") else .75):continue
		if maxf(from.y,to.y)<z.y or minf(from.y,to.y)>z.y+2.1*z.size:continue
		var on=touch(z,from,to,ROOM)
		if on.is_empty():continue
		return [z,off/.34,on[0]==Parts.HEAD,on[0],on[2]]
	return []

# Its joints as they are just now, for life/parts.gd: [rows, where they begin, how it stands].
func bones(z:Dictionary)->Array:
	if z.has("limp"):
		var row=pose_of(z)-limp_from()
		return [limp_rows,row*Husk.F.BONES*12,Transform3D(Basis.IDENTITY,Vector3(z.p.x,z.y,z.p.y))]
	var at=Husk.frame(z.clip if z.clip!="" else "idle",z.t,Husk.way(z.who,z.kind==RUNNER))
	return [Husk.held(int(at.x),int(at.y),at.z),0,stand_of(z)]

# The same of one that lies dead.
func bones_lying(b:Dictionary)->Array:
	if b.has("limp") or b.has("pose"):
		var row=pose_of(b)
		if row>=0:return [limp_rows,(row-limp_from())*Husk.F.BONES*12,Transform3D(Basis.IDENTITY,Vector3(b.p.x,b.y,b.p.y))]
	var at=Husk.frame(b.clip,b.t,Husk.way(b.who,b.look>=Husk.LOOKS.size()))
	return [Husk.held(int(at.x),int(at.y),at.z),0,stand_of(b)]

# Which part of it a line meets first: [part, how far, where], or nothing.
func touch(z:Dictionary,from:Vector3,to:Vector3,room:=0.)->Array:
	var k=bones(z)
	return Parts.meet(k[0],k[1],k[2],from,to,room,z.code)

# Where the part is that he means, seen from there; the nearer arm or leg.
func mark_on(z:Dictionary,aim:int,from:Vector3)->Vector3:
	var k=bones(z)
	var best=Vector3(z.p.x,z.y+1.2,z.p.y)
	var least=1e9
	for part in Parts.MARK[aim]:
		if Parts.off(z.code,part) and aim==Parts.ARMS:continue
		var at=Parts.middle(k[0],k[1],k[2],part)
		if at.distance_to(from)<least:
			least=at.distance_to(from)
			best=at
	return best

# --- Hurt in one place --------------------------------------------------------------------

func lame(z:Dictionary)->bool:return z.parts.get(Parts.LEG_L,0.)>=.42 or z.parts.get(Parts.LEG_R,0.)>=.42
# How many of its arms are of no use to it.
func armless(z:Dictionary)->int:
	var n=0
	for part in [Parts.ARM_L,Parts.ARM_R]:if Parts.off(z.code,part) or Parts.hangs(z.code,part):n+=1
	return n

# What the blow did to that part. True when it can no longer stand.
# with.part, with.raw: how hard it was before the place was counted in.
func hurt_part(z:Dictionary,way:Vector2,with:Dictionary)->bool:
	var part=with.part
	var raw=with.get("raw",.3)
	var kind=with.get("kind","")
	var whole=Parts.whole(part)
	if whole==Parts.TRUNK:return false
	var sum=z.parts.get(whole,0.)+raw*(1. if part==whole else .8)
	z.parts[whole]=snappedf(sum,.01)
	# Steel goes through, a bullet only breaks; a whole charge of shot from close by takes it along.
	var pellets=kind=="shot" and with.get("close",false)
	var cuts=kind=="blade" and sum>=.7 or pellets and sum>=.95
	if whole==Parts.HEAD:
		# Straight down it splits; across the neck it goes through.
		if z.hp<=0. and (kind=="blade" and sum>=.7 and dice.randf()<(.2 if with.get("over",false) else .75) or pellets and dice.randf()<.7):lose(z,whole,way)
		return false
	var stood=not z.low
	if whole in [Parts.ARM_L,Parts.ARM_R]:
		if cuts and not Parts.off(z.code,whole):lose(z,whole,way)
		elif sum>=.5:z.code=Parts.let_hang(z.code,whole)
		if z.mood=="grab":z.held=false
		return false
	if cuts and not Parts.off(z.code,whole):
		lose(z,whole,way)
		z.low=true
	elif sum>=.95:z.low=true
	return z.low and stood

const PIECES:=14
# What lies about, each like a body of which only one part is drawn.
var pieces:=[]
func lose(z:Dictionary,part:int,way:Vector2):
	var k=bones(z)
	var limb=Parts.LOOSE[part]
	var at=Parts.at(k[0],k[1],limb[0],limb[1])
	z.code=Parts.take(z.code,part)
	z.leak=5.
	z.hp-=.2
	var c=k[2]*at
	life.blast.spatter(c,way,1.6)
	life.stains.lay(Vector2(c.x,c.z)+way*.3,1,.5,way,z)
	if game.gore<2:return
	game.fx.play_sound("snap",.5,.8)
	# It keeps the bend it had, as far as one picture of it goes.
	var row=z.row if not z.has("limp") else int(Husk.frame("idle",0.).x)
	var hold=Husk.held(row,row,0.)
	var mid=Parts.at(hold,0,limb[0],limb[1])
	pieces.append({"look":z.look,"who":z.who,"gore":maxf(.5,z.gore),"code":Parts.OFF[part],"row":row,"p":c,"mid":mid,"size":z.size,"turn":k[2].basis.orthonormalized(),
		"v":Vector3(way.x,0.,way.y)*dice.randf_range(1.3,2.4)+Vector3(0.,dice.randf_range(.5,1.5),0.),"spin":Vector3(way.y,dice.randf_range(-.5,.5),-way.x)*dice.randf_range(5.,9.),"floor":z.floor,"home":z.home if z.floor>=0 else Vector2i.ZERO,"under":z.y,"lies":false})
	if pieces.size()>PIECES:pieces.pop_front()

# How it lies: long side down.
const LONG_WAY:=Vector3(0.,1.,0.)
func fly_off(dt:float):
	for o in pieces:
		if o.lies:continue
		o.v.y-=9.8*dt
		o.p+=o.v*dt
		if o.spin.length()>.01:o.turn=Basis(o.spin.normalized(),o.spin.length()*dt)*o.turn
		var q=Vector2(o.p.x,o.p.z)
		var ground=(Flyover.y(q,o.p.y+.6) if o.floor<0 else o.under)+.07
		if o.p.y>ground:continue
		o.p.y=ground
		if o.v.y<-1.5:
			o.v=Vector3(o.v.x*.5,-o.v.y*.28,o.v.z*.5)
			o.spin*=.45
			game.fx.play_sound("thud",.16,1.5)
			life.stains.lay(q,0,.14,Vector2.ZERO,{"floor":o.floor,"y":ground-.07,"home":o.home})
			continue
		o.v=Vector3(move_toward(o.v.x,0.,dt*5.),0.,move_toward(o.v.z,0.,dt*5.))
		# Over onto its side.
		var up=(o.turn*LONG_WAY)
		var flat=Vector3(up.x,0.,up.z)
		if flat.length()<.05:flat=Vector3(1.,0.,0.)
		flat=flat.normalized()
		var by=up.angle_to(flat)
		if by>.02 and o.code<36:o.turn=Basis(up.cross(flat).normalized(),minf(by,dt*9.))*o.turn
		o.spin=Vector3.ZERO
		if (by<=.02 or o.code>=36) and o.v.length()<.05:o.lies=true

# As the number for the shader: which moment between two, and what is not there. With less blood in
# the picture nothing comes off, it only hangs.
func told(code:int,k:float)->float:
	if code==0:return minf(k,.998)
	if game.gore<2:
		var c=0
		for part in [Parts.ARM_L,Parts.ARM_R]:if Parts.off(code,part) or Parts.hangs(code,part):c=Parts.let_hang(c,part)
		code=c
	return code+minf(k,.95)

# In front of the car, and behind it.
# None of them stands in the metal of a car that hardly moves: they press against it.
func keep_off():
	var sim=game.sim
	if sim.v.length()>=2.:return
	var way=Vector2.UP.rotated(sim.yaw)
	var side=way.orthogonal()
	for z in list:
		if z.floor>=0 or z.has("limp") or z.mood in ["down","rise"] or z.p.distance_squared_to(sim.p)>16. or apart(z,sim.stand()):continue
		var to=z.p-sim.p
		var x=to.dot(side)
		var y=to.dot(way)
		var out=Vector2(sim.body.x+.3-absf(x),sim.body.y+.3-absf(y))
		if out.x<=0. or out.y<=0.:continue
		if out.x<out.y:z.p+=side*signf(x+.0001)*out.x
		else:z.p+=way*signf(y+.0001)*out.y

func run_over():
	var sim=game.sim
	var v=sim.v.length()
	keep_off()
	if v<2.:return
	var way=Vector2.UP.rotated(sim.yaw)
	for z in list.duplicate():
		if z.floor>=0 or z.has("limp") or z.mood=="down" and z.stay<1.8 and v<4. or apart(z,sim.stand()):continue
		var to=z.p-sim.p
		if absf(to.dot(way.orthogonal()))>sim.body.x+.2 or absf(to.dot(way))>sim.body.y+(.36+v*.0085 if to.dot(sim.v)>0. else .05):continue
		var away=(sim.v.normalized()+to.normalized()*.4).normalized()
		life.deeds.struck(z,"","car")
		game.fx.play_sound("dent" if v>7. else "thud",clampf(v/22.,.25,.75),.9)
		if z.mood!="down" and v>2.2 and go_limp(z):
			# Its weight and how it stands to the car do the rest (life/limp.gd).
			z.limp.push(Vector3(dice.randf_range(-.5,.5),0.,dice.randf_range(-.5,.5)),0.,2.)
			# From below the hips: fast, the legs are swept up and it goes over the roof.
			var lift=smoothstep(9.,20.,v)
			if lift>0.:z.limp.sweep(Vector3(sim.v.x,0.,sim.v.y)*.12*lift+Vector3.UP*3.6*lift)
			z.hp-=1.35*pow(v/7.5,2.)
			z.gore=minf(.98,maxf(z.gore,.3)+.05*v)
			life.wild.spill(z.p,.7+v*.05)
			life.stains.lay(z.p+way*.8,1,clampf(.35+v*.035,.4,1.),way,z)
			marked(z.p,.62+.2*z.size,.10+.008*v,.16+.022*v)
			if v>8.:game.car.panels.bash(on_car(z.p,.74),.035+.004*v)
			if z.hp<=0.:fell(z,away)
		elif v>6.5 or z.mood=="down":
			z.p+=away*minf(1.6,v*.08)
			fell(z,away)
		else:
			z.hp-=.05*v
			if z.hp<=0.:fell(z,away)
			else:topple(z,away)
		sim.v*=1.-clampf(75./(75.+1050.)*1.35,0.,.5)
		if v>8.:sim.damage=minf(1.,sim.damage+.0016*v)
		if v>14.:life.jolted(clampf(v/60.,0.,.34))

# --- Without a will ---------------------------------------------------------------------

func limp_from()->int:return Husk.film.get_height()
func limp_picture()->Image:return Image.create_from_data(Husk.F.BONES*3,POSES,false,Image.FORMAT_RGBAF,limp_rows.to_byte_array())

func stand_of(z:Dictionary)->Transform3D:
	var thin=.94+.12*fposmod(z.who*.317,1.)
	return Transform3D(Basis(Vector3.UP,-(z.yaw+still_turned(z))).scaled_local(Vector3(thin,1.,thin)*z.size),Vector3(z.p.x,z.y,z.p.y))

# It loses its footing as it stands there. False when enough of them do already, or too far away.
func go_limp(z:Dictionary)->bool:
	if loose.size()>=LOOSE or z.floor>=0 or z.clip=="" or z.p.distance_to(life.here())>LIMP_SEEN:return false
	off_sill(z)
	z.climb=[]
	z.vault=[]
	var row=slot_for(z)
	if row<0:return false
	var at=Husk.frame(z.clip,z.t,Husk.way(z.who,z.kind==RUNNER))
	var body=Limp.new()
	var up=game.scene.raised(z.p,z.y)
	if up>.05:
		var high=z.y
		body.deck=func(c):return L.y(c)+game.scene.raised(c,high)
	body.begin(Husk.held(int(at.x),int(at.y),at.z),stand_of(z),z.size,.94+.12*fposmod(z.who*.317,1.),Vector3.ZERO)
	z.limp=body
	z.slot=row
	z.mood="down"
	z.stay=9.
	z.trail=z.p
	loose.append(z)
	return true

# A row for its pose: a free one, or that of whoever lies farthest away.
func slot_for(z:Dictionary)->int:
	var best=-1
	var far=0.
	for i in POSES:
		var o=slots[i]
		if o==null or not o.has("slot") or o.slot!=i or not (bodies.any(func(b):return is_same(b,o)) or list.any(func(b):return is_same(b,o))):
			slots[i]=z
			return i
		var d=o.p.distance_to(life.here())
		if d>far and not loose.any(func(b):return is_same(b,o)):
			far=d
			best=i
	if best>=0:
		flatten(slots[best])
		slots[best]=z
	return best

# Lying the usual way again, about as it lay.
func flatten(b:Dictionary):
	for k in ["pose","slot","drawn"]:b.erase(k)

# What was one of them is a body now, or the other way round.
func hand_on(from:Dictionary,to:Dictionary):
	for k in ["limp","slot","trail"]:
		to[k]=from[k]
		from.erase(k)
	to.erase("from")
	slots[to.slot]=to
	for i in loose.size():if is_same(loose[i],from):loose[i]=to

# As it is saved: without what only lives.
func laid(b:Dictionary)->Dictionary:
	if not (b.has("limp") or b.has("slot")):return b
	var c=b.duplicate()
	if c.has("limp"):set_pose(c,c.limp)
	for k in ["limp","slot","trail","drawn"]:c.erase(k)
	return c

func set_pose(b:Dictionary,body):
	body.base-=Vector3(b.p.x,b.y,b.p.y)
	var move=body.base
	for i in Limp.N:body.p[i]+=move
	body.q=body.p.duplicate()
	body.base=Vector3(b.p.x,b.y,b.p.y)
	b.pose=body.pack()

# The place on the car, as it was when new, of a point in the world so high over the road.
func on_car(p:Vector2,high:float)->Vector3:
	var to=(p-game.sim.p).rotated(-game.sim.yaw)
	return Vector3(clampf(to.x,-game.sim.body.x,game.sim.body.x),high,clampf(to.y,-game.sim.body.y,game.sim.body.y))
func marked(p:Vector2,high:float,wide:float,much:float):
	if game.gore>0:game.grime.splash(on_car(p,high),wide,much)

var shell=[]
var shell_kind:=""
func car_now()->Dictionary:
	if not life.driving():return {}
	var sim=game.sim
	var m=Makes.KINDS[sim.kind]
	if shell_kind!=sim.kind:
		shell_kind=sim.kind
		shell=Limp.shell_of(m.rings,m.get("walls",[]))
	var low=sim.stand()
	var over=sim.springs.spill.over()
	var lean=Basis.from_euler(Vector3(0.,-sim.yaw,0.) if over else Vector3(sim.springs.tilt,0.,sim.springs.roll))
	return {"p":sim.p,"yaw":sim.yaw,"v":sim.v,"half":sim.body,"seams":m.seams,"low":low,"shell":shell,
		"box":AABB(Vector3(-sim.body.x,0.,-sim.body.y),Vector3(sim.body.x*2.,m.rings[1].back()[0],sim.body.y*2.)).grow(.2),
		"frame":Transform3D(lean if over else Basis(Vector3.UP,-sim.yaw)*lean,Vector3(sim.p.x,low,sim.p.y))}

func hard_by(c:Vector2,r:float)->Array:
	return (game.scene.solids_near(c,r)+life.builds.discs(c)+life.cars.discs(c,life.cars.driving)).filter(func(o):return c.distance_to(Vector2(o.x,o.y))<o.z+r)

func fall_on(dt:float):
	if loose.is_empty():return
	var car=car_now()
	for i in loose.size():
		for k in i:
			if not loose[i].limp.rest_ and not loose[k].limp.rest_:loose[i].limp.beside(loose[k].limp)
	for z in loose.duplicate():
		var body=z.limp
		if dt>1.:body.rest_=true
		body.step(dt,car,hard_by)
		var h=body.hips()
		z.p=Vector2(h.x,h.z)
		z.y=body.ground_at(z.p)
		z.drawn=false
		if body.knocks>2.2 and body.age-z.get("rung",-1.)>.16:
			z.rung=body.age
			game.fx.play_sound("dent" if body.on_car else "thud",clampf(body.knocks/14.,.08,.4),dice.randf_range(.85,1.1))
		# It leaves some of itself where it slides.
		if body.lies and z.p.distance_to(z.trail)>.55:
			z.trail=z.p
			life.stains.lay(z.p-body.facing()*0.,3,.42,body.moving(),{"floor":-1,"y":z.y})
		# Its head and shoulders against the windscreen; blood where it lies on the metal.
		if body.on_car and body.knocks>2.5 and not car.is_empty():
			var top=body.base+(body.p[Limp.HEAD] if body.p[Limp.HEAD].y>body.p[Limp.HIP_L].y else body.p[Limp.SHO_L])
			var here=on_car(Vector2(top.x,top.z),top.y-car.low)
			if Rect2(-car.half,car.half*2.).grow(.2).has_point(Vector2(here.x,here.z)):
				here.y=minf(here.y,Limp.roof(car,here)+.05)
				game.grime.splash(here,.08+.007*body.knocks,.12+.02*body.knocks)
				if here.z>car.seams[0]-.15 and here.z<car.seams[1]+.2 and body.knocks>4.5:
					game.grime.screen=Vector3(here.x,here.y,minf(1.,game.grime.screen.z+.06*body.knocks))
					game.fx.play_sound("shards",.35,.8)
		if body.rest_:come_to_rest(z)

func come_to_rest(z:Dictionary):
	loose=loose.filter(func(o):return not is_same(o,z))
	var body=z.limp
	z.clip="back" if body.on_back() else "front"
	z.t=1.
	z.yaw=Vector2.UP.angle_to(body.facing())
	z.erase("rung")
	if z.has("mood") and z.mood!="dead":
		# It gathers itself from there.
		z.turned=0.
		z.aim=z.yaw
		# So that its hips are where the film of getting up has them, and its head as well.
		var last_=Husk.held(int(Husk.frame(z.clip,1.,Husk.way(z.who,z.kind==RUNNER)).y),0,0.)
		var hip=Limp.row(last_,Husk.F.HIP)*Husk.F.JOINT[Husk.F.HIP]
		z.p-=Vector2(hip.x,hip.z).rotated(z.yaw)*z.size
		z.was=z.p
		z.y_at=Vector2(1e9,1e9)
		body.rows(stand_of(z),limp_rows,z.slot*Husk.F.BONES*12)
		limp_new=true
		z.from=limp_from()+z.slot
		z.row=int(Husk.frame(z.clip,1.,Husk.way(z.who,z.kind==RUNNER)).y)
		z.fade=0.
		z.stay=dice.randf_range(.7,2.4)
		if z.clip=="front" and z.hp<.45 and dice.randf()<.5:z.low=true
	else:
		z.yaw=snappedf(z.yaw,.01)
		z.p=z.p.snappedf(.01)
		z.y=snappedf(z.y,.01)
		z.turned=0.
		set_pose(z,body)
		z.drawn=false
		var chest=body.base+(body.p[Limp.SHO_L]+body.p[Limp.SHO_R])*.5
		life.stains.lay(Vector2(chest.x,chest.z),2,.34+.3*z.gore,Vector2.ZERO,z)
		for k in ["row","fade"]:z.erase(k)
	z.erase("limp")
	z.erase("trail")

# Rows of those that move or have just come into view.
func pose_of(b:Dictionary)->int:
	if b.has("limp"):
		if not b.get("drawn",false):
			b.limp.rows(Transform3D(Basis.IDENTITY,Vector3(b.p.x,b.y,b.p.y)),limp_rows,b.slot*Husk.F.BONES*12,(1.-Engine.get_physics_interpolation_fraction())/Engine.physics_ticks_per_second)
			limp_new=true
		return limp_from()+b.slot
	if not b.has("slot"):
		var row=slot_for(b)
		if row<0:return -1
		b.slot=row
		b.drawn=false
	if not b.get("drawn",false):
		var body=Limp.new()
		body.unpack(b.pose,Vector3(b.p.x,b.y,b.p.y),b.size,.94+.12*fposmod(b.who*.317,1.))
		body.rows(Transform3D(Basis.IDENTITY,body.base),limp_rows,b.slot*Husk.F.BONES*12)
		b.drawn=true
		limp_new=true
	return limp_from()+b.slot

# --- In houses --------------------------------------------------------------------------

const TENANTS:={"home":.42,"core":.5,"shop":.45,"market":.8,"public":.75,"side":.35}
# Who is in the house at hand comes to be when its storey does.
func indoors():
	var house=life.house
	for z in list.duplicate():
		if z.floor>=0 and (not house.ready_ or house.key_of(house.s)!=z.home):
			# Left behind: still in there.
			if not housed.has(z.home):housed[z.home]={}
			list.erase(z)
			housed[z.home][z.floor]=housed[z.home].get(z.floor,0)
	if not house.ready_ or many<=0.:return
	var key=house.key_of(house.s)
	if key!=inner_of:
		inner_of=key
		inner.clear()
	if not housed.has(key):housed[key]={}
	var here=housed[key]
	for f in house.storeys:
		if not here.has(f):
			var r=Loot.dice(house.s.p,700+f)
			var odds=1.15 if house.s.kind in ["barracks","hq","vault"] else TENANTS.get(house.ways[0].k if not house.ways.is_empty() else "home",.4)*(1. if f==0 else .75)
			var n=0
			while n<5 and r.randf()<odds*(1. if n==0 else .5):n+=1
			here[f]=roundi(n*many*life.person.k("dead"))
			# He looked through the house of the first night before he lay down.
			if life.arrival.houses.any(func(h):return h.p.distance_to(house.s.p)<2.):here[f]=0
		var up=0
		for z in list:
			if z.home==key and z.floor==f:up+=1
		var o=house.storeys[f]
		for k in here[f]-up:
			var r=Loot.dice(house.s.p,720+f*8+k+up)
			for tries in 24:
				var q=Vector2(r.randf()-.5,r.randf()-.5)*Vector2(house.s.w-1.4,house.s.d-1.4)
				var p=house.to_world(q)
				if house.hits_on(f,p,.32) or f==house.floor_ and p.distance_to(life.here())<3.2:continue
				var z=rise(p,kind_for(r.randf()),r.randi()%997)
				z.floor=f
				z.home=key
				if TRADES.has(house.s.kind) and z.kind!=RUNNER:z.look=Husk.pick(TRADES[house.s.kind],z.who)
				z.y=house.s.y+Plans.level(house.s,f)
				break

# --- What the dead still have on them ---------------------------------------------------

const POCKETS:={"thread":2,"candle":1,"rag":9,"paper":7,"lighter":5,"matches":5,"cologne":2,"painkiller":3,"bandage":3,"chocolate":2,"biscuits":2,"flashlight":2,"knife":2,"bottle":4,"gloves":3,"scarf":3,"beanie":2,"cap":3,"rounds":2,"shells":1,"cartridges":.6,"pistol":.35,"revolver":.15,"letter":1.5}
func body_at(p:Vector2,reach:=1.3):
	var best=null
	var floor_=life.house.floor_ if life.house.inside else -1
	for b in bodies:
		if b.floor!=floor_ or b.p.distance_to(p)>reach:continue
		if b.has("things") and b.things.is_empty():continue
		reach=b.p.distance_to(p)
		best=b
	return best

func search(b:Dictionary):
	if b.has("things"):return
	var r=RandomNumberGenerator.new()
	r.seed=hash([b.who,b.p,b.day])
	b.things=[]
	if r.randf()<.5:
		var table={}
		for id in POCKETS:table[id]=int(POCKETS[id]*20.)
		# What he carried in his trade.
		var own=Husk.look(b.look).get("has",{})
		for id in own:table[id]=table.get(id,0)+int(own[id]*60.)
		b.things=Loot.draw(r,table,1 if r.randf()<.75 else 2,life.time)

# --- Drawing ----------------------------------------------------------------------------

func draw(dt:float):
	var n=[]
	n.resize(sheets.size())
	n.fill(0)
	var f=Engine.get_physics_interpolation_fraction()
	var now=beat_now()
	var eye=life.here()
	var house=life.house
	var red=0. if game.gore<=0 else 1.
	mat.set_shader_parameter("snow_on",clampf(game.weather.snowfall*.7,0.,.6))
	for z in list:
		if z.p.distance_squared_to(eye)>3600.:continue
		if z.floor>=0 and not (house.inside and house.floor_==z.floor) and z.climb.is_empty():continue
		if not house.sight.sees(p_now(z,now,f)):continue
		if z.kind==RUNNER and z.look<Husk.LOOKS.size():z.look=Husk.running(z.who)
		if n[z.look]>=SHEET:continue
		if z.has("limp"):
			var row=pose_of(z)
			place(z.look,n[z.look],Vector3(z.p.x,z.y,z.p.y),0.,1.,z.who,Color(row,row,told(z.code,0.),z.who+.98*z.gore*red),false,true)
			n[z.look]+=1
			continue
		var at=Husk.frame(z.clip,z.t,Husk.way(z.who,z.kind==RUNNER)) if z.clip!="" else Vector3.ZERO
		z.row=int(at.y if at.z>.5 else at.x)
		var how=Color(at.x,at.y,at.z,z.who+.98*z.gore*red)
		if z.fade<1.:how=Color(z.from,z.row,smoothstep(0.,1.,z.fade),how.a)
		var p=z.was.lerp(z.p,clampf((now-z.get("beat",now)+f)/z.get("every",1),0.,1.))
		how.b=told(z.code,how.b)
		place(z.look,n[z.look],Vector3(p.x,z.y,p.y),z.yaw+still_turned(z),z.size,z.who,how)
		n[z.look]+=1
	for b in bodies:
		if b.p.distance_squared_to(eye)>3600. or n[b.look]>=SHEET:continue
		if b.floor>=0 and not (house.inside and house.floor_==b.floor and house.key_of(house.s)==b.home):continue
		if b.has("limp") or b.has("pose"):
			var row=pose_of(b)
			if row>=0:
				place(b.look,n[b.look],Vector3(b.p.x,b.y,b.p.y),0.,1.,b.who,Color(row,row,told(b.get("code",0),0.),b.who+.98*b.gore*red),b.has("pose"),true)
				n[b.look]+=1
				continue
		var way=Husk.way(b.who,b.look>=Husk.LOOKS.size())
		var at=Husk.frame(b.clip,b.t,way)
		var how=Color(at.x,at.y,at.z,b.who+.98*b.gore*red)
		var p=b.p
		if b.has("from"):
			var whole=Husk.drift(b.clip,1.,way)
			p+=b.from*clampf(1.-Husk.drift(b.clip,b.t,way).dot(whole)/whole.length_squared(),0.,1.)
			if b.fade<1.:how=Color(b.row,at.y if at.z>.5 else at.x,smoothstep(0.,1.,b.fade),how.a)
			b.fade=minf(1.,b.fade+dt*6.)
			if b.t>=1. and b.fade>=1.:for k in ["from","row","fade","turned"]:b.erase(k)
		b.t=minf(1.,b.t+dt/Husk.FALLS)
		how.b=told(b.get("code",0),how.b)
		place(b.look,n[b.look],Vector3(p.x,b.y,p.y),b.yaw+still_turned(b),b.size,b.who,how,true)
		n[b.look]+=1
	if not pieces.is_empty():
		fly_off(minf(dt,.05))
		for o in pieces:
			if game.gore<2 or n[o.look]>=SHEET or Vector2(o.p.x,o.p.z).distance_squared_to(eye)>2500.:continue
			if o.floor>=0 and not (house.inside and house.floor_==o.floor and house.key_of(house.s)==o.home):continue
			if not o.has("mid"):
				var part=Parts.LOOSE.keys().filter(func(q):return Parts.OFF[q]==o.code)[0]
				o.mid=Parts.at(Husk.held(o.row,o.row,0.),0,Parts.LOOSE[part][0],Parts.LOOSE[part][1])
			var b_=o.turn.scaled(Vector3.ONE*o.size)
			var how=Color(o.row-Husk.HALF,o.row-Husk.HALF,-float(o.code),o.who+.98*o.gore*red)
			put_in(o.look,n[o.look],Transform3D(b_,o.p-b_*o.mid),o.who,how,true)
			n[o.look]+=1
	for k in sheets.size():sheets[k].visible_instance_count=n[k]
	if limp_new:
		limp_new=false
		limp_film.update(limp_picture())

func p_now(z:Dictionary,now,f:float)->Vector2:
	return z.was.lerp(z.p,clampf((now-z.get("beat",now)+f)/z.get("every",1),0.,1.))

func place(k:int,i:int,at:Vector3,yaw:float,size:float,who:int,how:Color,lies:=false,own:=false):
	how.r-=Husk.HALF
	how.g-=Husk.HALF
	var thin=.94+.12*fposmod(who*.317,1.)
	# With a pose of its own it is as large as it is already.
	var stand=Transform3D(Basis(Vector3.UP,-yaw).scaled_local(Vector3(thin,1.,thin)*size) if not own else Basis.IDENTITY,at)
	put_in(k,i,stand,who,how,lies)

func put_in(k:int,i:int,stand:Transform3D,who:int,how:Color,lies:bool):
	sheets[k].set_instance_transform(i,stand)
	game.lights.casts.put(sheets[k].get_meta("cast"),stand,how,.95)
	var a=.8+.3*fposmod(who*.713,1.)
	sheets[k].set_instance_color(i,Color(a*(.94+.12*fposmod(who*.219,1.)),a,a*(.92+.16*fposmod(who*.541,1.)),-1. if lies else 1.))
	sheets[k].set_instance_custom_data(i,how)
