extends RefCounted
# Getting in and out: the door swings, he climbs in or steps down, the door falls shut.
# Only seen: the game itself changes over at once (game.change_seat), so the wheel answers
# from the first moment. It ends early when the car drives off.
const L=preload("res://world/land.gd")
const Flyover=preload("res://world/flyover.gd")
const Makes=preload("res://drive/makes.gd")
const IN:=.95
const OUT:=.8
var t:=-1.
var entering:=false
# The door, -1 left and 1 right of the car.
var side:=-1.
var from:=Vector2.ZERO

func start(game,enter:bool,at:Vector2):
	stop(game)
	t=0.
	entering=enter
	from=at
	side=1. if (at-game.sim.p).rotated(-game.sim.yaw).x>0. else -1.
	game.fx.play_sound("click",.3,.8)
	if entering:
		game.walker.show()
		game.walker.passing=true
	tick(0.,game)

func stop(game):
	if t<0.:return
	t=-1.
	game.walker.position=Vector3.ZERO
	if entering:
		game.walker.passing=false
		if not game.walker.active:game.walker.hide()
	swing(game,0.)

func swing(game,open:float):
	game.car.panels.swing(open if side<0. else 0.,open if side>0. else 0.)

# Beside the open door, and where he sits, on the ground.
func spots(game)->Array:
	var m=Makes.KINDS[game.car.kind]
	var z:float=lerpf(m.door[0],m.door[1],.62)
	return [game.sim.p+Vector2(side*(m.half.x+.5),z).rotated(game.sim.yaw),game.sim.p+Vector2(side*.38,z+.1).rotated(game.sim.yaw)]

func tick(dt:float,game):
	if t<0.:return
	t+=dt
	var whole=IN if entering else OUT
	if t>=whole or game.sim.v.length()>1.6 or entering==game.walker.active:
		if t>=whole*.6:game.fx.play_sound("panel",.16,1.7)
		stop(game)
		return
	var walker=game.walker
	var at=spots(game)
	if entering:
		swing(game,smoothstep(.02,.34,t)*(1.-smoothstep(.7,.95,t)))
		var p=from.lerp(at[0],smoothstep(0.,.36,t)).lerp(at[1],smoothstep(.36,.72,t))
		var down=smoothstep(.45,.72,t)
		walker.hero.p=p
		walker.pose()
		walker.hero.body.position.y=Flyover.y(p,game.sim.reach_up())-.3*down
		if t<.36 and at[0].distance_to(from)>.15:walker.face(at[0]-from)
		else:walker.face(at[1]-at[0])
		walker.motion.speed=2. if t<.72 else 0.
		walker.motion.stride+=dt*1.5
		walker.visible=t<.7
	else:
		swing(game,smoothstep(0.,.2,t)*(1.-smoothstep(.5,.8,t)))
		# He stands at his place already; what is drawn comes out of the seat.
		var k=smoothstep(.12,.5,t)
		var off=(at[1]-walker.hero.p)*(1.-k)
		walker.position=Vector3(off.x,-.3*(1.-k),off.y)
		walker.visible=t>.1
