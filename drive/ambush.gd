extends Node3D
const L=preload("res://world/land.gd")
const Props=preload("res://world/depot.gd")
const B=preload("res://world/batch.gd")
const YAW=-.55
var active=false
# Sandbox walk: no foes and no radio, the hero only walks and can board the car again.
var roam=false
var gathered:=Vector2(1e9,1e9)
var world_solids=[]
var hero
var foes=[]
var center:Vector2
var radio:Vector2
var case_node
var car_pos:Vector2
var car_axis:Vector2
var blocks=[]
var rounds=[]
var marked
var taken=false
var elapsed=0.
var hurt=0.
var walk_time=0.
var foot=0
var lamps=[]
var shots=0
var hits=0
var gear=StandardMaterial3D.new()
var next_round=0

func setup(game):
	center=game.route[0]
	lamps=Props.build(game,game.scene.mat,center)
	hero=Props.player(self,game.scene.mat,true)
	for i in 2:foes.append(Props.player(self,game.scene.mat,false))
	var b=B.new()
	b.box(Vector3(0,.24,0),Vector3(.65,.46,.4),Color("454731"))
	b.box(Vector3(0,.46,0),Vector3(.6,.12,.42),Color("cc9832"))
	b.box(Vector3(-.255,.78,0),Vector3(.035,.73,.035),Color("212125"))
	b.box(Vector3(0,.31,-.219),Vector3(.3,.1,.044),Color("60efbd"))
	case_node=b.put(self,game.scene.mat)
	gear.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	gear.albedo_color=Color("ffde86")
	for i in 12:
		b=B.new()
		b.box(Vector3.ZERO,Vector3(.045,.045,.86),Color.WHITE)
		var streak=b.put(self,gear,false)
		streak.hide()
		rounds.append({"node":streak,"life":0.,"p":Vector2.ZERO,"dir":Vector2.ZERO,"ally":false})
	hide()

func exit():
	active=false
	hide()
	for shot in rounds:
		shot.life=0.
		shot.node.hide()
	hurt=0.
	marked=null

func inside(p:Vector2,r:float,solids=blocks)->bool:
	if roam:
		if L.dist(p)<-.5 or absf(p.x)>178. or absf(p.y)>461.:return true
	elif absf(p.x-center.x)>10. or absf(p.y-center.y)>14.:return true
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
	return origin if roam else center

# While roaming, only solids near the hero are tested. The list is refreshed after
# every 12 m walked, so a 30 m window always covers the hero and nearby shots.
func gather(around:Vector2):
	gathered=around
	blocks.clear()
	for o in world_solids:
		if absf(o.x-around.x)<30. and absf(o.y-around.y)<30.:blocks.append(o)

func start(game,wander:=false):
	exit()
	active=true
	roam=wander
	show()
	shots=0
	hits=0
	taken=false
	elapsed=0.
	car_pos=game.sim.p
	car_axis=Vector2.UP.rotated(game.sim.yaw)
	game.sim.v=Vector2.ZERO
	game.sim.turn=0.
	game.sim.forward_speed=0.
	game.sim.slip=0.
	game.sim.steering=0.
	blocks.clear()
	world_solids=game.sim.surfaces
	if roam:gather(car_pos)
	else:
		for o in game.sim.surfaces:
			if absf(o.x-center.x)<15. and absf(o.y-center.y)<18.:blocks.append(o)
	var side=Vector2.RIGHT.rotated(game.sim.yaw)
	if side.x<0.:side=-side
	hero.p=safe(car_pos+side*1.74)
	hero.hp=6
	hero.cool=0.
	hero.aim=Vector2.DOWN
	if roam:
		taken=true
		case_node.hide()
		for npc in foes:
			npc.hp=0
			npc.body.hide()
		hero.body.rotation.z=0.
		hero.body.scale=Vector3.ONE
		hero.body.show()
		pose(hero,0.,false)
		hero.body.reset_physics_interpolation()
		reset_physics_interpolation()
		return
	var dir=1. if car_pos.y<=center.y else -1.
	radio=safe(center+Vector2(2.7,dir*5.2))
	case_node.position=L.xyz(radio)
	case_node.show()
	for i in 2:
		var npc=foes[i]
		npc.hp=3
		npc.cool=.85+i*.46
		npc.p=safe(center+Vector2(3.45 if i==0 else -2.05,dir*(4.3+i*2.55)))
		npc.aim=(hero.p-npc.p).normalized()
	for actor in [hero]+foes:
		actor.fired=0
		actor.pulse=0.
		actor.body.rotation.z=0.
		actor.body.scale=Vector3.ONE
		actor.body.show()
		pose(actor,0.,false)
		actor.body.reset_physics_interpolation()
	reset_physics_interpolation()

func pose(actor,dt,moving):
	if moving:actor.walk+=dt*13.
	var stride=sin(actor.walk) if moving else 0.
	actor.pulse=maxf(0.,actor.pulse-dt)
	actor.body.position=L.xyz(actor.p,.03)
	actor.body.rotation.y=-Vector2.UP.angle_to(actor.aim)
	actor.top.position.y=absf(stride)*.066
	actor.top.rotation.x=actor.pulse*1.35
	actor.legs[0].rotation.x=stride*.58
	actor.legs[1].rotation.x=-stride*.58

func remaining()->int:
	return int(foes[0].hp>0)+int(foes[1].hp>0)

func waypoint()->Vector2:
	if roam:return hero.p
	if taken:return car_pos
	if marked!=null:return marked.p
	for npc in foes:
		if npc.hp>0:return npc.p
	return radio

# Samples every 25 cm as before, but only against solids whose radius reaches
# the segment. A solid farther than that cannot contain any sample, so the result is unchanged.
func clear_path(a:Vector2,b:Vector2)->bool:
	var n=ceili(a.distance_to(b)*4.)
	if n<2:return true
	var near=[]
	for o in blocks:
		var c=Vector2(o.x,o.y)
		var reach=o.z+.06
		if Geometry2D.get_closest_point_to_segment(c,a,b).distance_squared_to(c)<reach*reach:near.append(o)
	for i in range(1,n):
		if inside(a.lerp(b,float(i)/n),.06,near):return false
	return true

func move_actor(actor,velocity:Vector2):
	var p=actor.p
	for axis in 2:
		var step=p
		step[axis]+=velocity[axis]
		if inside(step,.32):continue
		var free=true
		for other in [hero]+foes:
			if other.hp>0 and other.body!=actor.body and other.p.distance_squared_to(step)<.52:free=false
		if free:p=step
	actor.p=p

func fire(actor,ally,fx):
	var shot=rounds[next_round]
	next_round=(next_round+1)%rounds.size()
	shot.dir=actor.aim
	shot.p=actor.p
	shot.life=.84
	shot.ally=ally
	actor.pulse=.105
	actor.fired+=1
	shot.node.show()
	shot.node.rotation.y=-Vector2.UP.angle_to(shot.dir)
	shot.node.position=L.xyz(shot.p,1.19)
	shot.node.reset_physics_interpolation()
	if ally:
		shots+=1
		actor.cool=.375
		fx.play_sound("report_a" if shots%2==1 else "report_b",.74)
	else:
		actor.cool=1.54
		fx.play_sound("distant",.38)

func trace(dt,fx):
	for shot in rounds:
		if shot.life<=0.:continue
		shot.life-=dt
		shot.p+=shot.dir*dt*(43. if shot.ally else 23.)
		shot.node.position=L.xyz(shot.p,1.17)
		if inside(shot.p,.08):
			shot.life=0.
			fx.play_sound("panel",.085,1.67)
		else:
			for target in (foes if shot.ally else [hero]):
				if target.hp<=0 or target.p.distance_to(shot.p)>.49:continue
				target.hp-=1
				if shot.ally:hits+=1
				else:hurt=.42
				shot.life=0.
				if target.hp<=0:target.pulse=0.
				break
		if shot.life<=0.:shot.node.hide()

func can_board()->bool:
	return taken and hero.p.distance_to(car_pos)<3.2

func step(dt,game,move:Vector2,trigger:bool):
	elapsed+=dt
	hurt=maxf(0.,hurt-dt)
	if roam:
		if hero.p.distance_squared_to(gathered)>144.:gather(hero.p)
		trigger=false
	var walking=move.length()>.12
	var walk=move.limit_length(1.).rotated(-YAW)
	if walking:
		move_actor(hero,walk*dt*(3.2 if trigger else 5.25))
		walk_time-=dt
		if walk_time<=0.:
			foot=1-foot
			game.fx.play_sound("step"+str(foot),.21)
			walk_time=.286
	hero.cool=maxf(0.,hero.cool-dt)
	marked=null
	var nearest=18.
	for npc in foes:
		if npc.hp<=0:
			npc.body.scale.y=move_toward(npc.body.scale.y,.06,dt*4.1)
			npc.body.rotation.z=move_toward(npc.body.rotation.z,1.2,dt*5.)
			if npc.body.scale.y<.1:npc.body.hide()
			continue
		var distance=npc.p.distance_to(hero.p)
		var sees=clear_path(npc.p,hero.p)
		if sees and distance<nearest:
			marked=npc
			nearest=distance
		var moving=not sees or distance>10.
		var toward=(hero.p-npc.p).normalized()
		if moving:
			var before=npc.p
			move_actor(npc,toward*dt*1.58)
			if before.distance_to(npc.p)<.002:move_actor(npc,toward.rotated(1.42)*dt*1.4)
		elif npc.cool>.5:
			var strafe=toward.rotated(PI*.5)*sin(2.2*elapsed+npc.fired*.66)
			move_actor(npc,strafe*dt*1.17)
			moving=true
		npc.cool=maxf(.46 if not sees else 0.,npc.cool-dt)
		if npc.cool>.44:npc.aim=toward
		if npc.cool<=0. and sees and distance<=13.:
			if npc.fired%3==0:npc.aim=npc.aim.rotated(.103)
			fire(npc,false,game.fx)
		pose(npc,dt,moving)
	if marked!=null:hero.aim=(marked.p-hero.p).normalized()
	elif walking:hero.aim=walk.normalized()
	if trigger and hero.cool<=0. and not can_board():fire(hero,true,game.fx)
	pose(hero,dt,walking)
	trace(dt,game.fx)
	if remaining()==0 and not taken and hero.p.distance_to(radio)<1.45:
		taken=true
		case_node.hide()
		game.fx.play_sound("step0",.42,1.6)
