extends Node3D
# On foot: the driver steps out once the car has nearly stopped, walks anywhere and
# gets back in beside the car. Solids near the walker come from the streamed world.
# life/figure.gd is the body, life/motion.gd moves it.
const L=preload("res://world/land.gd")
const Flyover=preload("res://world/flyover.gd")
const Figure=preload("res://life/figure.gd")
const Motion=preload("res://life/motion.gd")
const Scramble=preload("res://drive/scramble.gd")
const YAW=-.55
# A man walks at a metre and a half a second; from two on he would rather run.
const WALK:=1.5
const RUN:=5.25
# What the driver of the free drive wears.
const DRIVER:={"hat":{"cut":"cap","col":Color("24232a")},"top":{"cut":"shirt","col":Color("8a4b32")},
	"coat":{"cut":"jacket","col":Color("f0a02c")},"legs":{"cut":"jeans","col":Color("3d5a78")},
	"feet":{"cut":"boots","col":Color("4a3527")},"back":{"cut":"bag","col":Color("4b4a38")}}
var active=false
# Still drawn while he climbs into the car (drive/doorway.gd).
var passing:=false
var gathered:=Vector2(1e9,1e9)
var world_solids=[]
var hero
var figure=Figure.new()
var motion=Motion.new(figure)
var worn={}
var car_pos:Vector2
var car_axis:Vector2
var car_high:=0.
# False when there is no car to go back to.
var has_car:=true
var blocks=[]
# Discs that come and go without the world: camp fires.
var extra=[]
# The house he is in or at the door of (life/indoors.gd), or null.
var room=null
var tread=0.
var pace=1.
# What the ground allows right here; pace follows it without a jolt.
var allowed=1.
# How deep the legs sink, 0..1, for the way they are lifted.
var sunk=0.
# How deep the boots sink into a marsh, 0..1.
var mired:=0.
# How steeply the ground rises the way he walks.
var climb:=0.
var foot=0
var tread_on=preload("res://drive/tread.gd").new()
var heading:=0.
var velocity:=Vector2.ZERO
# Above the ground: on a bunk, up a tower.
var lift:=0.
# How high over the sea his feet are.
var feet:=0.
# Real speed over the ground, a little behind, for the legs.
var going:=0.
# His last footprint in the snow (drive/snowpack.gd).
var trod:=[]
# How far legs go into the snow here, in metres.
var in_snow:=0.
# What a survivor has in hand or on the shoulder: a name figure.hold() knows.
var carry:=""
# Wet clothes and snow on the shoulders, seen only; the body's own state is in life/.
var soak:=0.
var dusted:=0.
var still:=0.
# What he is getting over just now (drive/scramble.gd), empty when his feet are down.
var over:={}
# How long he has been running against something.
var ram:=0.
# He tripped: so long until he is on his legs again.
var trip:=0.
# How far out into water he goes, metres from the shore; swimming there.
var reach:=.5
var swims:=false

func setup(game):
	var root=Node3D.new()
	add_child(root)
	hero={"body":root,"p":Vector2.ZERO,"aim":Vector2.DOWN}
	figure.build(root,DRIVER)
	worn=DRIVER
	hide()

func wear(outfit:Dictionary):
	if outfit==worn:return
	worn=outfit.duplicate(true)
	figure.dress(outfit)

func exit():
	active=false
	hide()

func inside(p:Vector2,r:float,solids=blocks)->bool:
	if room!=null and room.sealed():return room.hits(p,r)
	var deck=Flyover.top(p,feet+Flyover.STEP_UP)>-INF
	if not deck and L.drive_dist(p)<-reach:return true
	var levels=world.levels if world!=null else {}
	if has_car and absf(car_high-feet)<2.2:
		var nearest=car_pos+car_axis*clampf((p-car_pos).dot(car_axis),-1.38,1.38)
		if p.distance_squared_to(nearest)<(r+1.02)*(r+1.02):return true
	if room!=null and room.hits(p,r):return true
	for o in extra:
		if p.distance_squared_to(Vector2(o.x,o.y))<(o.z+r)*(o.z+r) and not Flyover.misses(o,levels,feet,1.75,deck):return true
	for o in solids:
		if p.distance_squared_to(Vector2(o.x,o.y))<(o.z+r)*(o.z+r) and not Flyover.misses(o,levels,feet,1.75,deck):return true
	return false

func on_deck()->bool:
	return Flyover.top(hero.p,feet+Flyover.STEP_UP)>-INF

# On dry land, whatever he can wade through.
func safe(origin:Vector2)->Vector2:
	var far=reach
	reach=.5
	var out=origin
	if inside(origin,.34):out=around(origin)
	reach=far
	return out

func around(origin:Vector2)->Vector2:
	for i in range(1,17):
		for k in 20:
			var p=origin+Vector2.RIGHT.rotated(k*TAU/20.)*i*.47
			if not inside(p,.34):return p
	return origin

# Nobody climbs from the water onto a bridge, or steps off it into the water.
func ledge(from:Vector2,to:Vector2)->bool:
	if Flyover.top(to,feet+Flyover.STEP_UP)>-INF:return false
	var a=L.drive_dist(from)
	var b=L.drive_dist(to)
	if a<-.5==(b<-.5):return false
	return L.dist(from if a>=-.5 else to)<-.9

# Only solids near the walker are tested. The list is refreshed after every 12 m
# walked, or when the world streams chunks in or out.
var gathered_version:=-1
var world=null
func gather(around:Vector2,version:=-1):
	gathered=around
	gathered_version=version
	blocks.clear()
	for o in (world.solids_near(around,30.) if world!=null else world_solids):
		if absf(o.x-around.x)<30. and absf(o.y-around.y)<30. and (room==null or not room.replaces(o)):blocks.append(o)

# Beside the car, or at a place of its own when there is none. high: how high that is, if on a
# deck.
func start(game,at:=Vector2.INF,high:=-INF):
	exit()
	active=true
	show()
	has_car=at==Vector2.INF
	car_pos=game.sim.p
	car_high=game.sim.stand()
	feet=car_high if has_car else (high if high>-INF else L.y(at))
	car_axis=Vector2.UP.rotated(game.sim.yaw)
	game.sim.v=Vector2.ZERO
	game.sim.turn=0.
	game.sim.forward_speed=0.
	game.sim.slip=0.
	game.sim.steering=0.
	world_solids=game.sim.surfaces
	world=game.scene if game.sim.streamed() else null
	gather(car_pos if has_car else at,game.scene.version)
	# By the driver's door on the left; by the other one when something stands there.
	var side=Vector2.LEFT.rotated(game.sim.yaw)
	if has_car and inside(car_pos+side*1.74,.34) and not inside(car_pos-side*1.74,.34):side=-side
	# Someone who was leaning on a wall when the game was saved still is.
	over={}
	ram=0.
	trip=0.
	motion.over={}
	hero.p=safe(car_pos+side*1.74) if has_car else (at if not inside(at,.27) else safe(at))
	face(Vector2.DOWN)
	velocity=Vector2.ZERO
	lift=game.scene.raised(hero.p,feet) if on_deck() else 0.
	going=0.
	motion.stance=""
	motion.gesture=""
	motion.left=0.
	hero.body.show()
	pose()
	motion.snap()
	motion.tick(0.)
	hero.body.reset_physics_interpolation()
	reset_physics_interpolation()

# Where he has just been put, a little to the side of it. at: [place, which way he faces].
func set_down(game,at:Array):
	hero.p=at[0]
	face(Vector2.UP.rotated(-at[1]))
	lift=game.scene.raised(hero.p,feet) if on_deck() else 0.
	pose()
	motion.snap()
	hero.body.reset_physics_interpolation()

func face(dir:Vector2):
	hero.aim=dir
	heading=-Vector2.UP.angle_to(dir)

func pose():
	feet=L.y(hero.p)+lift
	Flyover.level=feet+Flyover.STEP_UP
	hero.body.position=L.xyz(hero.p,lift-(in_snow if absf(lift)<.05 and not (room!=null and room.inside) else 0.))
	hero.body.rotation.y=heading

func move(by:Vector2):
	var p=hero.p
	for axis in 2:
		var step=p
		step[axis]+=by[axis]
		if not inside(step,.32) and (reach<=.5 or not ledge(p,step)):p=step
	hero.p=p

func can_board()->bool:
	return has_car and hero.p.distance_to(car_pos)<3.2

# stick: direction on the screen, at most 1 long. quick: running, if it can.
# able: how fast this body still is, 1 when healthy.
func step(dt,game,stick:Vector2,quick:=true,able:=1.):
	if not over.is_empty():
		get_over(dt,game)
		return
	if trip>0.:
		trip-=dt
		stick=Vector2.ZERO
		if trip<=0. and motion.stance=="kneel":motion.stance=""
	if hero.p.distance_squared_to(gathered)>144. or gathered_version!=game.scene.version:gather(hero.p,game.scene.version)
	var walking=stick.length()>.12
	var walk=stick.limit_length(1.).rotated(-YAW)
	# Wading through deep snow is slow, and so is walking into a storm.
	var under=room!=null and room.inside
	var shove=game.weather.shove if not under else Vector2.ZERO
	if shove!=Vector2.ZERO and (walking or shove.length()>.8) and motion.stance=="":move(shove*dt*(1.5 if walking else .35))
	var goal=Vector2.ZERO
	if walking:
		tread-=dt
		if tread<=0.:
			tread=.25
			var deck=on_deck()
			var deep=L.snow_depth(hero.p,game.climate.depth) if not under else 0.
			if deep>8. and game.life.on and game.life.has("snowshoes"):deep=8.+(deep-8.)*.25
			allowed=1.-.5*smoothstep(8.,55.,deep)
			sunk=smoothstep(6.,45.,deep)
			# A marsh holds on to the boots, until it freezes.
			mired=L.bog(hero.p) if not under and not deck and game.felt_chill<game.climate.ice else 0.
			if mired>0. and game.life.on and game.life.builds.underfoot(hero.p)!="":mired=0.
			allowed*=1.-.38*mired
			# Down into a trench and out of it again.
			if game.life.on and not under and game.life.builds.dug(hero.p)>0:allowed*=.38
			# Uphill is slow and hard work; steep downhill is slow too.
			climb=(L.slope(hero.p) if not deck else Flyover.slope(hero.p,feet+Flyover.STEP_UP)).dot(walk.normalized()) if not under else 0.
			allowed*=clampf(exp(-1.5*(absf(climb+.05)-.05)),.34,1.04)
		pace=lerpf(pace,allowed,1.-exp(-dt*7.))
		goal=walk*(RUN if quick else WALK)*able*pace*(1.-.42*maxf(0.,-walk.normalized().dot(shove)))
		hero.aim=walk.normalized()
	velocity=velocity.move_toward(goal,dt*(34. if walking else 26.))
	var before=hero.p
	if velocity!=Vector2.ZERO:move(velocity*dt)
	# Running full tilt at a fence he takes it as it comes.
	if walking and quick and stick.length()>.8 and hero.p.distance_to(before)<velocity.length()*dt*.5:
		ram+=dt
		if ram>.1:
			ram=-.5
			var o=obstacle(game,walk.normalized())
			if o.has("kind") and (o.kind in ["step","hop"] or game.life.on and game.life.undead.after>0 and o.kind!="climb") and Scramble.why_not(o,game.life)=="":
				go_over(o,game,true)
				return
	else:ram=minf(ram+dt,0.) if ram<0. else 0.
	going=lerpf(going,hero.p.distance_to(before)/maxf(dt,.0001),1.-exp(-dt*14.))
	# A blow makes him take a step or two.
	var off=motion.carried()
	if off!=Vector2.ZERO:move(off*dt)
	var turn=-Vector2.UP.angle_to(hero.aim)
	heading=lerp_angle(heading,turn,1.-exp(-dt*(13. if walking else 5.)))
	var was=motion.stride
	motion.travel(going,dt)
	# A heel comes down twice a stride.
	if floorf(was*2.)!=floorf(motion.stride*2.):
		foot=1-foot
		if swims or lift<-.12:
			if foot==0 or not swims:game.fx.play_sound("swim" if swims else "splash",.22,1. if swims else 1.25)
		else:tread_on.step(hero.p,game,going,sunk,room)
	still=0. if walking else still+dt
	if room!=null:room.step(dt,hero.p)
	pose()

# --- Over fences and walls --------------------------------------------------------------

func obstacle(game,dir:=Vector2.ZERO)->Dictionary:
	if room!=null and room.inside or lift<-.12 or swims:return {}
	var way=dir if dir!=Vector2.ZERO else hero.aim.normalized()
	if way==Vector2.ZERO:return {}
	var scene=game.scene
	var life=game.life
	var from=hero.p
	var top_of=func(o)->float:
		if Flyover.misses(o,scene.levels,feet,1.7,on_deck()):return -1.
		if scene.tops.has(o):return scene.tops[o]
		return life.builds.tops.get(o,life.cars.tops.get(o,-1.)) if life.on else -1.
	return Scramble.ahead(from,way,L.y(from)+maxf(0.,lift),blocks+extra,top_of,scene.breakage.sort_of,inside.bind(WIDE_LANDING))

const WIDE_LANDING:=.33
func go_over(o:Dictionary,game,running:=false):
	over=o
	velocity=Vector2.ZERO
	ram=0.
	var life=game.life
	var k=Scramble.fit(life)
	o.secs*=(1.+.55*(1.-k))*(.88 if running else 1.)
	o.run=running
	# Which hand takes hold when one is enough.
	o.hand=1 if randf()<.5 else -1
	motion.over=o
	motion.stance=""
	motion.left=0.
	face(o.way)
	if o.kind!="step":game.fx.play_sound("rustle",.16,1.3)
	if life.on:life.set_over(o)

func get_over(dt:float,game):
	var o=over
	var was=o.t
	o.t=minf(1.,o.t+dt/o.secs)
	var how=Scramble.HOW[o.kind]
	var m=Scramble.moment(o,o.t)
	var before=hero.p
	hero.p=o.from+o.way*m.x if o.t<1. else o.to
	lift=o.y+m.y-L.y(hero.p)
	going=lerpf(going,hero.p.distance_to(before)/maxf(dt,.0001),1.-exp(-dt*14.))
	motion.speed=0.
	heading=lerp_angle(heading,-Vector2.UP.angle_to(o.way),1.-exp(-dt*16.))
	if was<how[5]*.5 and o.t>=how[5]*.5 and o.kind!="step":game.fx.play_sound({"wire":"panel","hedge":"rustle","picket":"wood","rail":"wood","block":"rub","stone":"rub"}.get(o.stuff,"rub"),.14,1.4)
	var land=how[6]+(1.-how[6])*.62
	if was<land and o.t>=land:tread_on.step(hero.p,game,4.5 if o.h>.6 else 3.,0.,room)
	if o.t>=1.:
		over={}
		motion.over={}
		lift=game.scene.raised(hero.p,feet)
		if room!=null:room.height=lift
		going=(RUN if o.run else 0.)*.6
		velocity=o.way*going
		if game.life.on:game.life.got_over(o)
	pose()

func stumble(seconds:float):
	trip=seconds
	velocity=Vector2.ZERO
	going=0.
	motion.stance="kneel"

# Rain soaks what is worn in a minute or so; snow stays on the shoulders of who stands still.
func weather(dt:float,game):
	soak=clampf(soak+dt*(game.weather.rain*.03-(.008 if game.weather.rain<.05 else 0.)),0.,1.)
	dusted=clampf(dusted+dt*((0. if room!=null and room.inside else game.weather.snowfall*.02)-going*.012-.004),0.,.85)

# What his feet find: the land as it is drawn, a bridge, or a level floor.
func under()->Callable:
	if room!=null and room.inside or swims:return Callable()
	if absf(lift)<.05:return L.drawn
	return planks if lift>0. and on_deck() else Callable()

func planks(p:Vector2)->float:
	var high=Flyover.top(p,feet+Flyover.STEP_UP)
	return high if high>-INF else feet

# Once per drawn frame: the joints, and what the shader needs to know.
func draw(dt:float,game):
	if not active and not passing:return
	motion.wade=sunk if going>.2 else 0.
	var lamp=game.lights.torch and game.has_lamp() and game.lights.dark>.25
	motion.holding=1. if lamp else 0.
	if carry!="":
		motion.holding=1. if carry in ["torch","candle","oil_lamp"] else 0.
		figure.hold(carry)
	else:figure.hold("lamp" if motion.weight.hold>.3 and lamp else "")
	motion.load=1. if carry in ["log","logs","tyre"] else 0.
	motion.ground=under()
	motion.tick(dt,Engine.get_physics_interpolation_fraction())
	if not game.life.hidden():game.lights.casts.person(figure,hero.body.get_global_transform_interpolated(),true)
	figure.material.set_shader_parameter("soak",soak)
	figure.material.set_shader_parameter("snow_on",dusted)
	figure.material.set_shader_parameter("bloody",game.life.bloody if game.life.on and game.gore>0 else 0.)

# How the driver of the free drive takes the weather: he only shows it.
func shrug_off(game):
	var degrees=game.climate.air_at(game.felt_chill)
	var chilly=smoothstep(3.,-7.,degrees-4.*soak-4.*game.weather.shove.length())
	motion.cold=chilly*smoothstep(1.5,3.,still)
	motion.shiver=chilly*.7
	motion.winded=0.
	motion.weary=0.
	motion.limp=0.
	motion.sling=0.
