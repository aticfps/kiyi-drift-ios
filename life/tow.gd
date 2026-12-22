extends Node3D
# One car behind another on a rope. The first is driven; the second rolls after it with
# nobody at the wheel: its nose follows the hook, its rear axle follows its nose. It has a
# weight, flat tyres make it drag, and what it catches on holds the first one back until
# the rope gives. Part of life/cars.gd, which owns the cars.
const L=preload("res://world/land.gd")
const Batch=preload("res://world/batch.gd")
const Items=preload("res://life/items.gd")
const Makes=preload("res://drive/makes.gd")
const Mechanic=preload("res://drive/mechanic.gd")
# The rope pulled tight, the least gap between the two, and from how far it can be tied.
const LONG:=3.2
const NEAR:=1.5
const REACH:=6.
const LINKS:=9

var cars
var life
var game
# The one that pulls and the one behind, both in cars.list; null without a rope.
var first=null
var second=null
var wear:=1.
var slack:=0.
var rope=MultiMeshInstance3D.new()
var speed:=0.
var knock:=0.

func setup(to):
	cars=to
	life=to.life
	game=to.game
	var b=Batch.new()
	b.rod(Vector3(0,0,-.5),Vector3(0,0,.5),.028,Color("c8b48a"),5)
	rope.multimesh=MultiMesh.new()
	rope.multimesh.transform_format=MultiMesh.TRANSFORM_3D
	rope.multimesh.mesh=b.mesh()
	rope.multimesh.instance_count=LINKS
	rope.material_override=game.scene.mat
	rope.custom_aabb=AABB(Vector3(-1e4,-1e3,-1e4),Vector3(2e4,2e3,2e4))
	add_child(rope)
	rope.hide()

func clear():
	first=null
	second=null
	wear=1.
	rope.hide()
	if game!=null:
		game.sim.load_share=0.
		game.sim.load_drag=0.

func tied()->bool:
	return first!=null

static func hook(c:Dictionary)->Vector2:
	return c.p-Vector2.UP.rotated(c.yaw)*Makes.of(c).half.y

static func eye(c:Dictionary)->Vector2:
	return c.p+Vector2.UP.rotated(c.yaw)*Makes.of(c).half.y

# The pair that could be tied where he stands: [first, second], or empty.
func pair(p:Vector2)->Array:
	var best=[]
	var least=REACH
	var near=cars.all().filter(func(c):return c.p.distance_to(p)<9.)
	for a in near:
		for b in near:
			if is_same(a,b) or minf(cars.gap(a,p),cars.gap(b,p))>1.4:continue
			var d=hook(a).distance_to(eye(b))
			# Nose to tail, not side by side.
			if d<least and (eye(b)-a.p).dot(Vector2.UP.rotated(a.yaw))<0.:
				least=d
				best=[a,b]
	return best

func offers(p:Vector2)->Array:
	if tied():
		if minf(cars.gap(first,p),cars.gap(second,p))<1.4:return [life.offer("unhitch","HALATI ÇÖZ",Makes.of(second).name,null)]
		return []
	if not cars.has("tow_rope"):return []
	var two=pair(p)
	if two.is_empty():return []
	return [life.offer("hitch","HALAT BAĞLA","%s çekilecek"%Makes.of(two[1]).name,two)]

func tie(two:Array):
	var it=cars.thing("tow_rope")
	if it.is_empty() or tied():return
	wear=it[1].get("wear",1.)
	cars.spend(it)
	for c in two:cars.claim(c)
	first=two[0]
	second=two[1]
	speed=0.
	life.say(advice(),6.)

# What to expect, said when the rope is tied.
func advice()->String:
	var bare=second.tyres.count(null)
	var share=heaviness()
	if bare>1:return "%d tekeri yok: yerinden zor oynar, önce lastik tak"%bare
	if bare==1:return "Bir tekeri yok, sürünerek gelir. Yavaş çek"
	if share>1.3:return "Arkadaki ağır, yavaş kalkarsın"
	return "Bağlandı. Yavaş kalk, sert fren yapma"

func untie():
	if not tied():return
	cars.give(Items.make("tow_rope",1,{"wear":snappedf(wear,.01)}))
	clear()

func snap_():
	clear()
	game.fx.play_sound("snap",.5,.8)
	life.say("Çekme halatı koptu",5.)

func heaviness()->float:
	return Makes.of(second).kg/Makes.of(first).kg

# m/s2 the car behind takes from the one in front.
func drag()->float:
	var out=0.
	for t in second.tyres:out+=3.1 if t==null else (.75 if t.air<.12 else .12)
	return out*heaviness()

# Moves the one behind after a step of game.sim. Returns nothing; may slow the first or part.
func pull(dt:float):
	if not tied() or not is_same(first,cars.driving):return
	var sim=game.sim
	var way=Vector2.UP.rotated(sim.yaw)
	var from=sim.p-way*sim.body.y
	var m=Makes.of(second)
	var ahead=Vector2.UP.rotated(second.yaw)
	var nose=second.p+ahead*m.half.y
	var rear=second.p-ahead*m.aft
	var was=second.p
	var to=from-nose
	var d=maxf(.001,to.length())
	var n=to/d
	var tight=d>=LONG-.02 and sim.forward_speed>-.1
	sim.load_share=move_toward(sim.load_share,heaviness() if tight else 0.,dt*4.)
	sim.load_drag=move_toward(sim.load_drag,drag() if tight and sim.v.length()>.05 else 0.,dt*12.)
	if d>LONG:nose+=n*(d-LONG)
	elif d<NEAR:nose-=n*(NEAR-d)
	var long=m.half.y+m.aft
	var back=nose-rear
	back=back/maxf(.001,back.length())
	second.yaw=wrapf(Vector2.UP.angle_to(back),-PI,PI)
	second.p=nose-back*m.half.y
	catch_on(m)
	speed=second.p.distance_to(was)/maxf(dt,.0001)*signf(maxf(.0001,(second.p-was).dot(back))+.00001)
	# Caught on something: the rope holds the first back, and wears.
	nose=second.p+Vector2.UP.rotated(second.yaw)*m.half.y
	to=from-nose
	d=maxf(.001,to.length())
	n=to/d
	var over=d-LONG if d>LONG else (d-NEAR if d<NEAR else 0.)
	if absf(over)>.002:
		var rate=sim.v.dot(n)*signf(over)
		sim.p-=n*over
		if rate>0.:
			sim.v-=n*signf(over)*rate*.9
			if over>0.:wear-=rate*rate*.0065
			if rate>2.5 and knock<=0.:
				knock=.6
				game.fx.play_sound("dent",clampf(rate/14.,.15,.6),.9)
				second.damage=minf(1.,second.damage+rate*.006)
	knock=maxf(0.,knock-dt)
	# A jerk on a loose rope.
	if tight and slack>.35 and sim.forward_speed>4.:
		wear-=(sim.forward_speed-4.)*.05
		game.fx.play_sound("panel",.3,.8)
	slack=maxf(0.,LONG-d)
	if tight:wear-=dt*.0004*sim.v.length()
	if wear<=0.:
		snap_()
		return
	for node in cars.copies:
		if node.visible and is_same(node.stands_for,second):
			node.pose(second.p,second.yaw,clampf(angle_difference(second.yaw,Vector2.UP.angle_to(n)),-1.,1.),speed,0.,0.,dt)
	draw()

# Whatever stands in the way of the one behind pushes it aside.
func catch_on(m:Dictionary):
	var sim=game.sim
	var far=Makes.reach(m)
	for o in sim.close_solids()+sim.extra:
		if absf(o.x-second.p.x)>o.z+3.8 or absf(o.y-second.p.y)>o.z+3.8:continue
		var at=Vector2(o.x,o.y)
		var ahead=Vector2.UP.rotated(second.yaw)
		var rel=at-second.p
		var along=clampf(rel.dot(ahead),-far,far)
		var off=second.p+ahead*along-at
		var gap=off.length()
		var need=o.z+m.half.x-.04
		if gap>=need:continue
		var out=off/gap if gap>.001 else ahead.orthogonal()
		second.p+=out*(need-gap)
		second.yaw=wrapf(second.yaw+clampf(ahead.cross(out)*along*(need-gap)*.12,-.05,.05),-PI,PI)
	if L.drive_dist(second.p)< -2.2:second.p+=L.shore_normal(second.p)*(-2.2-L.drive_dist(second.p))

func draw():
	rope.visible=tied() and first.p.distance_to(life.here())<80.
	if not rope.visible:return
	var a=(game.sim.p-Vector2.UP.rotated(game.sim.yaw)*game.sim.body.y) if is_same(first,cars.driving) else hook(first)
	var b=eye(second)
	var hang=clampf(LONG+.1-a.distance_to(b),0.,1.6)
	var from=L.xyz(a,.55)
	var to=L.xyz(b,.55)
	var last=from
	for i in LINKS:
		var t=(i+1.)/LINKS
		var q=from.lerp(to,t)
		q.y-=minf(.46,hang*.5)*4.*t*(1.-t)
		var mid=(last+q)*.5
		var step=q-last
		var len=maxf(.01,step.length())
		var basis=Basis.looking_at(step/len,Vector3.UP if absf(step.y/len)<.98 else Vector3.RIGHT)
		rope.multimesh.set_instance_transform(i,Transform3D(basis.scaled_local(Vector3(1,1,len*1.04)),mid))
		last=q

func pack()->Array:
	if not tied():return []
	var at=[-1,-1]
	for i in cars.list.size():
		if is_same(cars.list[i],first):at[0]=i
		if is_same(cars.list[i],second):at[1]=i
	return [] if at.has(-1) else at+[snappedf(wear,.01)]

func unpack(from:Array):
	clear()
	if from.size()<3 or from[0]>=cars.list.size() or from[1]>=cars.list.size() or from[0]==from[1]:return
	first=cars.list[from[0]]
	second=cars.list[from[1]]
	wear=from[2]
