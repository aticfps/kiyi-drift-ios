extends Node3D
# On foot: the driver steps out once the car has nearly stopped, walks anywhere and
# gets back in beside the car. Solids near the walker come from the streamed world.
const L=preload("res://world/land.gd")
const B=preload("res://world/batch.gd")
const YAW=-.55
var active=false
var gathered:=Vector2(1e9,1e9)
var world_solids=[]
var hero
var car_pos:Vector2
var car_axis:Vector2
var blocks=[]
var walk_time=0.
var tread=0.
var pace=1.
var foot=0

func setup(game):
	hero=body(self,game.scene.mat)
	hide()

static func body(parent,mat)->Dictionary:
	var root=Node3D.new()
	parent.add_child(root)
	var top=Node3D.new()
	root.add_child(top)
	var b=B.new()
	var jacket=Color("f6a424")
	var dark=Color("24232a")
	var boots=Color("241f20")
	var skin=Color("ce8856")
	b.box(Vector3(0,.91,0),Vector3(.5,.61,.37),jacket)
	b.box(Vector3(0,.68,0),Vector3(.53,.12,.405),boots)
	b.box(Vector3(0,1.23,0),Vector3(.47,.14,.41),jacket*.69)
	b.box(Vector3(0,1.491,-.045),Vector3(.407,.432,.412),skin)
	b.box(Vector3(0,1.68,-.008),Vector3(.472,.196,.471),dark)
	b.box(Vector3(0,1.54,.128),Vector3(.45,.195,.21),boots)
	b.box(Vector3(0,1.535,-.255),Vector3(.417,.094,.056),Color("30353a"))
	b.box(Vector3(0,1.633,-.267),Vector3(.43,.065,.21),dark)
	b.box(Vector3(0,.974,.234),Vector3(.421,.49,.23),Color("474331"))
	b.box(Vector3(0,1.077,.353),Vector3(.38,.165,.046),Color("776546"))
	for s in [-1.,1.]:
		b.box(Vector3(.3*s,.96,0),Vector3(.15,.55,.18),jacket*.88)
		b.box(Vector3(.3*s,.62,0),Vector3(.13,.13,.13),skin)
	b.put(top,mat)
	var legs=[]
	for s in [-1.,1.]:
		b=B.new()
		b.box(Vector3(0,-.283,0),Vector3(.197,.576,.238),Color("334c60"))
		b.box(Vector3(0,-.555,-.044),Vector3(.207,.209,.31),boots)
		var leg=b.put(root,mat)
		leg.position=Vector3(.128*s,.66,0)
		legs.append(leg)
	return {"body":root,"top":top,"legs":legs,"p":Vector2.ZERO,"walk":0.,"aim":Vector2.DOWN}

func exit():
	active=false
	hide()

func inside(p:Vector2,r:float,solids=blocks)->bool:
	if L.drive_dist(p)<-.5:return true
	var nearest=car_pos+car_axis*clampf((p-car_pos).dot(car_axis),-1.38,1.38)
	if p.distance_squared_to(nearest)<(r+1.02)*(r+1.02):return true
	for o in solids:
		if p.distance_squared_to(Vector2(o.x,o.y))<(o.z+r)*(o.z+r):return true
	return false

func safe(origin:Vector2)->Vector2:
	if not inside(origin,.34):return origin
	for i in range(1,17):
		for k in 20:
			var p=origin+Vector2.RIGHT.rotated(k*TAU/20.)*i*.47
			if not inside(p,.34):return p
	return origin

# Only solids near the walker are tested. The list is refreshed after every 12 m
# walked, or when the world streams chunks in or out.
var gathered_version:=-1
var world=null
func gather(around:Vector2,version:=-1):
	gathered=around
	gathered_version=version
	blocks.clear()
	for o in (world.solids_near(around,30.) if world!=null else world_solids):
		if absf(o.x-around.x)<30. and absf(o.y-around.y)<30.:blocks.append(o)

func start(game):
	exit()
	active=true
	show()
	car_pos=game.sim.p
	car_axis=Vector2.UP.rotated(game.sim.yaw)
	game.sim.v=Vector2.ZERO
	game.sim.turn=0.
	game.sim.forward_speed=0.
	game.sim.slip=0.
	game.sim.steering=0.
	world_solids=game.sim.surfaces
	world=game.scene if game.sim.streamed() else null
	gather(car_pos,game.scene.version)
	var side=Vector2.RIGHT.rotated(game.sim.yaw)
	if side.x<0.:side=-side
	hero.p=safe(car_pos+side*1.74)
	hero.aim=Vector2.DOWN
	hero.body.show()
	pose(0.,false)
	hero.body.reset_physics_interpolation()
	reset_physics_interpolation()

func pose(dt,moving):
	if moving:hero.walk+=dt*13.
	var stride=sin(hero.walk) if moving else 0.
	hero.body.position=L.xyz(hero.p,.03)
	hero.body.rotation.y=-Vector2.UP.angle_to(hero.aim)
	hero.top.position.y=absf(stride)*.066
	hero.legs[0].rotation.x=stride*.58
	hero.legs[1].rotation.x=-stride*.58

func move(velocity:Vector2):
	var p=hero.p
	for axis in 2:
		var step=p
		step[axis]+=velocity[axis]
		if not inside(step,.32):p=step
	hero.p=p

func can_board()->bool:
	return hero.p.distance_to(car_pos)<3.2

func step(dt,game,stick:Vector2):
	if hero.p.distance_squared_to(gathered)>144. or gathered_version!=game.scene.version:gather(hero.p,game.scene.version)
	var walking=stick.length()>.12
	var walk=stick.limit_length(1.).rotated(-YAW)
	# Wading through deep snow is slow, and so is walking into a storm.
	var shove=game.weather.shove
	if shove!=Vector2.ZERO and (walking or shove.length()>.8):move(shove*dt*(1.5 if walking else .35))
	if walking:
		tread-=dt
		if tread<=0.:
			tread=.25
			pace=1.-.5*smoothstep(8.,55.,L.snow_depth(hero.p,game.climate.depth))
		move(walk*dt*5.25*pace*(1.-.42*maxf(0.,-walk.normalized().dot(shove))))
		hero.aim=walk.normalized()
		walk_time-=dt
		if walk_time<=0.:
			foot=1-foot
			game.fx.play_sound("step"+str(foot),.21)
			walk_time=.286/pace
	pose(dt,walking)
