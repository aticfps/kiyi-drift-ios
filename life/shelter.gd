extends Node3D
# Lean-tos: a ridge pole on two forked sticks, rafters, a roof of boughs and a bed of them.
# The roof keeps rain and wind out as far as it is covered; storms and time thin it.
const L=preload("res://world/land.gd")
const Batch=preload("res://world/batch.gd")
const Flora=preload("res://world/flora.gd")
# Boughs of a whole roof and of a whole bed.
const ROOF:=18
const BED:=6
const STICKS:=9
# Share of the roof lost in a day, and in an hour of severe storm.
const WEAR:=.035
const TORN:=.16
# In its own frame it opens towards +z.
const LYING:=Vector2(0.,-.18)
const OUTSIDE:=Vector2(0.,1.5)
const DISCS:=[Vector3(-1.2,.55,.1),Vector3(1.2,.55,.1),Vector3(-1.2,-.1,.17),Vector3(1.2,-.1,.17),Vector3(-1.05,-.75,.3),Vector3(-.35,-.85,.34),Vector3(.35,-.85,.34),Vector3(1.05,-.75,.3)]
# Each: p, turn, cover 0..1, bed 0..1, day.
var list=[]
var nodes=[]
var shown=[]
var mat

func setup(game):
	mat=game.scene.mat

func clear():
	for n in nodes:n.queue_free()
	nodes.clear()
	shown.clear()
	list.clear()

func load_from(saved:Array):
	clear()
	for s in saved:add(s.duplicate())

func add(s:Dictionary):
	list.append(s)
	var node=Node3D.new()
	add_child(node)
	node.position=L.xyz(s.p)
	node.rotation.y=s.turn
	nodes.append(node)
	shown.append(Vector2i(-1,-1))
	show_stage(list.size()-1)

func remove(k:int):
	nodes[k].queue_free()
	nodes.remove_at(k)
	shown.remove_at(k)
	list.remove_at(k)

# From the shelter's own frame to the world.
static func place(s:Dictionary,q:Vector2)->Vector2:
	return s.p+q.rotated(-s.turn)

# Where the open side looks.
static func front(s:Dictionary)->Vector2:
	return Vector2(0,1).rotated(-s.turn)

func discs()->Array:
	var out=[]
	for s in list:
		for d in DISCS:
			var q=place(s,Vector2(d.x,d.y))
			out.append(Vector3(q.x,q.y,d.z))
	return out

func nearest(p:Vector2,reach:=2.3)->int:
	var best=-1
	for k in list.size():
		var d=place(list[k],Vector2(0,.2)).distance_to(p)
		if d<reach:
			reach=d
			best=k
	return best

# Whether a frame fits here: nothing in the way and gentle ground.
static func clear_ground(p:Vector2,turn:float,walker)->bool:
	var s={"p":p,"turn":turn}
	for x in [-1.2,0.,1.2]:
		for z in [-.9,0.,.9]:
			var q=place(s,Vector2(x,z))
			if L.dist(q)<1.2 or walker.inside(q,.25) or absf(L.y(q)-L.y(p))>.55:return false
	return true

func age(days:float,storm_hours:float):
	for k in range(list.size()-1,-1,-1):
		var s=list[k]
		s.cover=maxf(0.,s.cover-WEAR*days-TORN*storm_hours*(.6+.4*sin(k*7.)))
		s.bed=maxf(0.,s.bed-.05*days)
		show_stage(k)

# Rebuilt only when it looks different.
func show_stage(k:int):
	var s=list[k]
	var stage=Vector2i(ceili(s.cover*ROOF-.01),ceili(s.bed*3.-.01))
	if shown[k]==stage:return
	shown[k]=stage
	for c in nodes[k].get_children():c.queue_free()
	var b=Batch.new()
	model(b,stage.x,stage.y,L.cold(s.p),hash(Vector2i(roundi(s.p.x*8.),roundi(s.p.y*8.))))
	b.put(nodes[k],mat)

static func model(b,boughs:int,bed:int,chill:float,seed:int):
	var dice=RandomNumberGenerator.new()
	dice.seed=seed
	b.chill=chill
	b.tag=Vector2(0.,.3)
	var bark=Color("6b4c33")
	var top=1.32
	for x in [-1.2,1.2]:
		b.rod(Vector3(x,-.15,.62),Vector3(x*.985,top+.03,.55),.05,bark,6,.036)
		b.rod(Vector3(x*.985,top-.16,.55),Vector3(x*1.06,top+.16,.6),.028,bark*1.08,5,.018)
	b.rod(Vector3(-1.42,top,.55),Vector3(1.42,top+.03,.55),.045,bark*.92,6,.036)
	for i in 7:
		var x=lerpf(-1.1,1.1,i/6.)+dice.randf_range(-.05,.05)
		b.rod(Vector3(x,top+.12,.67),Vector3(x+dice.randf_range(-.08,.08),-.05,-1.12),.032,bark*dice.randf_range(.85,1.12),5,.022)
	for i in 3:
		var t=.25+.25*i
		b.rod(Vector3(-1.28,lerpf(top,0.,t)+.05,lerpf(.6,-1.1,t)),Vector3(1.28,lerpf(top,0.,t)+.05,lerpf(.6,-1.1,t)),.02,bark*1.1,4,.016)
	# Boughs go on from the ground up, each row over the one below. They hang tips down.
	var down=Vector3(0,-(top+.1),-1.72).normalized()
	var out=down.cross(Vector3.RIGHT).normalized()
	if out.y<0.:out=-out
	for i in mini(boughs,ROOF):
		var row=i/6
		var x=-1.05+.42*(i%6)+(.18 if row%2 else 0.)+dice.randf_range(-.05,.05)
		var at=Vector3(x,0,0)+Vector3(0,top+.13,.7)+down*(1.52-.55*row)+out*(.07+.035*row)
		# Every second one stays when the roof opens up for who lies under it, so that it still reads as a roof.
		bough(b,dice,at,down,Vector3.RIGHT.rotated(out,dice.randf_range(-.2,.2)),out,.78,Color("35594a"),0. if (i+row)%2 else float(Flora.NEEDLES))
	if bed>0:
		for i in 5*bed:
			var x=lerpf(-1.,1.,fposmod(i*.382,1.))
			var at=Vector3(x,.05+.025*(i/5),-.2+dice.randf_range(-.4,.32))
			var way=Vector3(dice.randf_range(-1.,1.),0,dice.randf_range(-.5,.5)).normalized()
			bough(b,dice,at-way*.3,way,way.cross(Vector3.UP),Vector3.UP,.6,Color("55683f"))

# A flat spray of needles along `way`: three leaves over each other.
static func bough(b,dice:RandomNumberGenerator,from:Vector3,way:Vector3,side:Vector3,up:Vector3,long:float,col:=Color("35594a"),kind:=float(Flora.NEEDLES)):
	b.tag=Vector2(kind,dice.randf())
	var tone=col*dice.randf_range(.82,1.15)
	for k in 3:
		var turn=(k-1)*.42
		var dir=way.rotated(up,turn)
		var s=side.rotated(up,turn)*.13
		var a=from+dir*.05
		var tip=from+dir*long*(1. if k==1 else .8)+up*dice.randf_range(-.015,.03)
		var mid=from+dir*long*.45+up*.035
		Flora.face(b,a,mid+s,tip,tone*(1.06-.05*k),up)
		Flora.face(b,a,mid-s,tip,tone*(.94+.05*k),up)
