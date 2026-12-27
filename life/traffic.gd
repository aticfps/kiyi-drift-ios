extends Node3D
# What drives in the town before: cars of the game's own kinds, and buses, ambulances and lorries
# as one piece each. A route is a line of points; a car keeps its distance, waits at the lights
# and for whoever is on the road.
const L=preload("res://world/land.gd")
const Batch=preload("res://world/batch.gd")
const Fleet=preload("res://world/fleet.gd")
const Story=preload("res://world/aftermath.gd")
const Makes=preload("res://drive/makes.gd")
const COLOURS:=["d8d4c8","8f3b34","41607c","3a3d42","b9a36a","5f7a5a","a7abad","c7c2b4","6d2f33","2f4a55"]

# Stands for the piece of land that fleet.gd builds on.
class Block extends RefCounted:
	var shadow=Batch.new()
	var forecourts=[]
	var places=[]
	func near(_p):return [0.,0.,0.]
	func low(_d,_h):pass
	func take():pass

var game
var surge
var people
var cars=[]
var routes={}
var clock:=0.

func setup(to,walkers):
	game=to
	surge=to.life.surge
	people=walkers
	physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF

func route(name:String,pts:Array,stops:=[]):
	# stops: [how far along, whether it is the street across].
	routes[name]={"pts":pts,"stops":stops}

func at(name:String,s:float)->Array:
	var pts=routes[name].pts
	for i in pts.size()-1:
		var d=pts[i].distance_to(pts[i+1])
		if s<=d or i==pts.size()-2:
			var w=(pts[i+1]-pts[i])/d
			return [pts[i]+w*s,w]
		s-=d
	return []

# Drawn like the car one drives, with wheels that turn.
static func is_whole(kind:String)->bool:return Makes.KINDS.has(kind) or Makes.STREET.has(kind)

static func big(kind:String,col:Color)->ArrayMesh:
	var o=Block.new()
	if kind in ["med","bus","sedan"]:
		var s=Story.new(o,Vector2.ZERO,0.,0.)
		s.b.tag=Vector2(5.,.02)
		s.car(0,0,col,"" if kind=="sedan" else kind)
		s.b.place(s.start,Vector3.ZERO,Basis.IDENTITY,Vector3.ZERO)
	else:
		var v=Fleet.new(o,Vector2.ZERO,0.,0.)
		v.build(kind,.02)
	return o.shadow.mesh()

func car(name:String,s:float,kind:="coupe",colour:=0,speed:=8.)->Dictionary:
	var c={"route":name,"s":s,"kind":kind,"v":speed,"top":speed,"p":Vector2.ZERO,"w":Vector2.RIGHT,"bend":0.,"flash":false,"stop":-1.,"half":2.3,"look":0.,"room":60.}
	if is_whole(kind):
		var node=preload("res://drive/coupe.gd").new()
		add_child(node)
		node.copy(game.car)
		node.become(kind)
		node.dress(Color(COLOURS[colour%COLOURS.size()]),.04,[0.,0.,0.,0.])
		c.node=node
		c.half=Makes.body(kind).half.y
	else:
		var node=MeshInstance3D.new()
		node.mesh=big(kind,Color({"med":"ece8dc","bus":"d8d2be"}.get(kind,"6a7180")))
		node.material_override=game.scene.mat
		add_child(node)
		c.node=node
		c.half={"med":2.85,"bus":2.85,"city":5.1,"truck":3.65,"police":2.19}.get(kind,2.3)
	cars.append(c)
	put(c,0.,true)
	return c

func put(c:Dictionary,dt:float,first:=false):
	var a=at(c.route,c.s)
	var n=at(c.route,c.s+1.6)
	c.p=a[0]
	var w=(n[0]-at(c.route,maxf(0.,c.s-1.6))[0]).normalized()
	c.w=w
	if c.has("off"):c.p+=Vector2(-w.y,w.x)*c.off
	if c.has("skew"):w=w.rotated(c.skew)
	var yaw=Vector2.UP.angle_to(w)
	if is_whole(c.kind):
		c.node.pose(c.p,yaw,0.,c.v,0.,0.,maxf(dt,.01),first)
	else:
		c.node.position=L.xyz(c.p,.06)
		c.node.rotation.y=-w.angle()
	if first:c.node.reset_physics_interpolation()

# How long the way of a route is.
func length(name:String)->float:
	var pts=routes[name].pts
	var out=0.
	for i in pts.size()-1:out+=pts[i].distance_to(pts[i+1])
	return out

func clear():
	for c in cars:c.node.queue_free()
	cars.clear()
	routes.clear()

# What stands for a car when somebody walks: discs along its middle.
func discs(p:Vector2,reach:float)->Array:
	var out=[]
	for c in cars:
		if not c.node.visible or c.p.distance_squared_to(p)>(reach+6.)*(reach+6.):continue
		var w=c.w.rotated(c.get("skew",0.))
		var wide=1.25 if c.half>3.5 else 1.02
		var n=ceili(c.half/wide)
		for k in n:
			var q=c.p+w*lerpf(-c.half+wide,c.half-wide,.5 if n==1 else k/float(n-1))
			out.append(Vector3(q.x,q.y,wide))
	return out

# How far the way before a car is free.
func room(c:Dictionary)->float:
	var out=60.
	if surge.steady and not c.flash:
		for q in routes[c.route].stops:
			var gap=q[0]-c.s-c.half
			if gap>-.6 and gap<40. and surge.phase(q[1])!=2 and surge.level[surge.circuit(c.p)]>.3:out=minf(out,maxf(0.,gap))
	for o in cars:
		if is_same(o,c) or not o.node.visible:continue
		var d=o.p-c.p
		var ahead=d.dot(c.w)
		if ahead>0. and absf(d.cross(c.w))<1.75:out=minf(out,ahead-c.half-o.half-1.4)
	for b in people.all:
		if b.get("gone",false):continue
		out=minf(out,short_of(c,b.p))
	if people.hero!=Vector2.INF:out=minf(out,short_of(c,people.hero))
	return out

static func short_of(c:Dictionary,p:Vector2)->float:
	var d=p-c.p
	var ahead=d.dot(c.w)
	return ahead-c.half-1.2 if ahead>0. and ahead<16. and absf(d.cross(c.w))<1.5 else 60.

const LOOK:=.1
func step(dt:float):
	clock+=dt
	surge.extra.clear()
	surge.extra_pools.clear()
	var night=surge.dark()
	for c in cars:
		if c.get("parked",false):
			if c.get("lit",false) or c.flash:lamps(c,night)
			continue
		c.look-=dt
		if c.look<=0.:
			c.look=LOOK
			c.room=room(c)
		else:c.room-=c.v*dt
		var free_way:float=c.room
		if c.stop>=0.:free_way=minf(free_way,maxf(0.,c.stop-c.s))
		var most=minf(c.top,sqrt(maxf(0.,2.*3.2*(free_way-.1))))
		c.v=move_toward(c.v,most,dt*(2.4 if most>c.v else 9.)) if free_way>.15 else 0.
		c.s+=c.v*dt
		var over:float=c.s-length(c.route)
		if over>0.:
			# Out of the town; another one comes in on the same road, never before his eyes.
			var from=at(c.route,0.)[0]
			if c.get("once",false) or over<14. or people.hero!=Vector2.INF and people.hero.distance_to(from)<44.:
				c.node.hide()
				if c.get("once",false):c.v=0.
				continue
			c.s=0.
			c.node.show()
			put(c,dt,true)
			continue
		put(c,dt)
		lamps(c,night)

func lamps(c:Dictionary,night:bool):
	var y=L.y(c.p)
	var side=Vector2(-c.w.y,c.w.x)
	if c.flash:
		var beat=fposmod(clock*2.6,1.)
		var col=Color(.16,.32,1.) if beat<.5 else Color(1.,.08,.06)
		if c.kind=="med":col=Color(.16,.32,1.)*(1. if fposmod(beat*2.,1.)<.55 else 0.)
		var h={"med":2.45,"police":1.85}.get(c.kind,2.)
		var p=c.p+c.w*(1.7 if c.kind=="med" else .2)+side*(.4 if beat<.5 else -.4)
		surge.extra.append([Vector3(p.x,y+h,p.y),1.9,col*1.3,.1])
		if night:surge.extra_pools.append([p,9.,col*.55])
	if not night:return
	for s in [-1.,1.]:
		var f=c.p+c.w*(c.half-.05)+side*s*.62
		var r=c.p-c.w*(c.half-.05)+side*s*.66
		surge.extra.append([Vector3(f.x,y+.72,f.y),.62,Color(1.,.9,.68)*.85,.2])
		surge.extra.append([Vector3(r.x,y+.74,r.y),.42,Color(1.,.07,.04)*(.95 if c.v<c.top*.6 else .5),.2])
	surge.extra_pools.append([c.p+c.w*(c.half+4.2),5.6,Color(1.,.88,.66)*.5])
	surge.extra_pools.append([c.p+c.w*(c.half+9.),6.4,Color(1.,.88,.66)*.24])
