extends Node3D
# Blood on the ground: drops of what runs away hurt, splashes on the way a blow was going, streaks
# where something slid or was dragged, pools under the dead that spread for a while. It dries, it
# goes with the days, and rain washes it off. One mesh for all, drawn by life/stains.gdshader.
const L=preload("res://world/land.gd")
enum {DROP,SPLASH,POOL,SMEAR}
const MOST:=220
# Days until nothing is left.
const LASTS:=[1.2,2.,4.,1.6]
# Hours of heavy rain that wash it off.
const WASHED:=[.5,1.,2.4,.8]
const SEEN:=46.
# Seconds of the day's clock a pool takes to spread.
const SPREADS:=14./3600.
var life
var game
# Each: [point, height, day, shape, size, angle, how much rain had fallen, floor, house].
var list:=[]
# Hours of rain since the world began, as far as he was there.
var rained:=0.
var sheet:MultiMesh
var stuff=ShaderMaterial.new()
var again:=0.
var seen_from:=Vector2.INF
var fresh:=true
var dice=RandomNumberGenerator.new()

func setup(to):
	life=to
	game=to.game
	dice.seed=41
	var quad=PlaneMesh.new()
	quad.size=Vector2.ONE*2.
	stuff.shader=preload("res://life/stains.gdshader")
	sheet=MultiMesh.new()
	sheet.transform_format=MultiMesh.TRANSFORM_3D
	sheet.use_custom_data=true
	sheet.mesh=quad
	sheet.instance_count=MOST
	sheet.visible_instance_count=0
	var node=MultiMeshInstance3D.new()
	node.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
	node.multimesh=sheet
	node.material_override=stuff
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
	node.custom_aabb=AABB(Vector3(-1e5,-1e4,-1e5),Vector3(2e5,2e4,2e5))
	add_child(node)

func lit()->Array:return [stuff]

func warm(aim:Vector3):
	sheet.set_instance_transform(0,Transform3D(Basis().scaled(Vector3.ONE*.001),aim))
	sheet.visible_instance_count=1
func cool():
	sheet.visible_instance_count=0
	fresh=true

func clear():
	list=[]
	rained=0.
	cool()

func pack()->Dictionary:return {"list":list,"rained":snappedf(rained,.01)}
func unpack(from:Dictionary):
	clear()
	list=from.get("list",[])
	rained=from.get("rained",0.)

# way: where it was going; long: how many times longer than wide. of: whose blood, for the floor it
# is on, or null for him.
func lay(p:Vector2,shape:int,size:float,way:=Vector2.ZERO,of=null):
	if game.gore<=0:return
	if L.dist(p)<-.1:return
	var floor_=of.get("floor",-1) if of is Dictionary else (life.house.floor_ if life.house.inside else -1)
	var home=Vector2i.ZERO
	if floor_>=0:home=of.home if of is Dictionary and of.has("home") else life.house.key_of(life.house.s)
	var high=of.y if of is Dictionary and of.has("y") else (game.walker.hero.body.position.y if game.walker.active else L.y(p))
	if floor_<0 and absf(high-L.y(p))<.7:high=L.y(p)
	# What falls where some lies already makes that one larger.
	for i in range(list.size()-1,maxi(-1,list.size()-40),-1):
		var o=list[i]
		if o[3]!=shape or shape==SMEAR or o[7]!=floor_ or o[0].distance_to(p)>o[4]*.45 or life.time-o[2]>.02:continue
		o[4]=snappedf(minf(o[4]*1.12+.02,[.3,.62,.9,1.][shape]),.01)
		fresh=true
		return
	if game.gore==1:size*=.6
	list.append([p.snappedf(.01),snappedf(high,.01),snappedf(life.time,.0001),shape,snappedf(size,.01),snappedf(Vector2.UP.angle_to(way) if way!=Vector2.ZERO else dice.randf()*TAU,.01),snappedf(rained,.01),floor_,home])
	fresh=true
	if list.size()<=MOST:return
	# The small ones go first.
	for i in list.size():
		if list[i][3]==DROP:
			list.remove_at(i)
			return
	list.pop_front()

# What is left of one, 0..1.
func left(o:Array)->float:
	return clampf(1.-(life.time-o[2])/LASTS[o[3]],0.,1.)*clampf(1.-(rained-o[6])/WASHED[o[3]],0.,1.)

# How much fresh blood somebody steps or drives into there, 0..1.
func deep_at(p:Vector2)->float:
	var most=0.
	for i in range(list.size()-1,maxi(-1,list.size()-60),-1):
		var o=list[i]
		if o[3]!=POOL or life.time-o[2]>.04 or o[0].distance_squared_to(p)>o[4]*o[4]*.5:continue
		most=maxf(most,left(o))
	return most

func tick(dt:float):
	if life.on and not life.hidden():rained+=dt*life.haste*24./game.climate.DAY_SECONDS*game.weather.rain

func draw(dt:float):
	again-=dt
	var eye=life.here()
	if not fresh and again>0. and eye.distance_squared_to(seen_from)<9.:return
	again=.25 if not list.is_empty() and life.time-list.back()[2]<SPREADS*1.5 else 2.
	seen_from=eye
	fresh=false
	var n=0
	var snow=game.climate.snow_over(game.felt_chill)
	for i in range(list.size()-1,-1,-1):
		var o=list[i]
		var over=o[0].distance_squared_to(eye)>SEEN*SEEN
		var there=left(o)
		if there<=0.:
			list.remove_at(i)
			continue
		if over:continue
		if o[7]>=0 and not (life.house.inside and life.house.floor_==o[7] and life.house.key_of(life.house.s)==o[8]):continue
		var age=life.time-o[2]
		var wide=o[4]*(lerpf(.35,1.,sqrt(clampf(age/SPREADS,0.,1.))) if o[3]==POOL else 1.)
		var basis=Basis(Vector3.UP,-o[5])
		if o[7]<0:
			var tilt=L.slope(o[0])
			var up=Vector3(-tilt.x,1.,-tilt.y).normalized()
			basis=Basis(Quaternion(Vector3.UP,up))*basis
		sheet.set_instance_transform(n,Transform3D(basis.scaled_local(Vector3(wide*(.42 if o[3]==SMEAR else 1.),1.,wide)),Vector3(o[0].x,o[1]+.015,o[0].y)))
		sheet.set_instance_custom_data(n,Color(o[3],there,clampf(age/.12,0.,1.),fposmod(o[0].x*7.31+o[0].y*3.17,1.)))
		n+=1
	sheet.visible_instance_count=n
	stuff.set_shader_parameter("snow",clampf(snow/6.,0.,1.))
