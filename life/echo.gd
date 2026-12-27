extends Node3D
# What is still there, seven years later, of what he decided in the days before
# (life/once.gd): six papers around one square, a door that is locked or open, a house that
# was emptied, tins in a cupboard. Only in the world it was played in. Nothing of it is kept
# here: a paper that was read stands in life/saga.gd like any other, what he takes is his.
const L=preload("res://world/land.gd")
const Batch=preload("res://world/batch.gd")
const Tale=preload("res://life/tale.gd")
const Place=preload("res://life/once_place.gd")
const Days=preload("res://life/once_days.gd")
const Items=preload("res://life/items.gd")
const REACH:=1.7
# From so far the papers are laid out.
const SEEN:=70.
var life
var game
var place=null
# {"p","about","high"}
var papers:=[]
var node:MeshInstance3D

func setup(to):
	life=to
	game=to.game

func legacy()->Dictionary:
	return game.once.state.legacy

func here()->bool:
	return life.on and not life.creative.on and legacy().get("seed",0)==L.SEED

func choice(day:int)->int:
	var c=legacy().get("choices",[])
	return c[day] if day<c.size() else 0

func clear():
	papers=[]
	place=null
	if node!=null:node.queue_free()
	node=null

# A life goes on in this world: the town is marked on its map.
func begin():
	clear()
	if not here():return
	place=Place.from(legacy().place)
	life.atlas.found[Vector2i(place.o.round())]=Tale.say("echo.mark")

func home(which:String)->Dictionary:return legacy().homes[which]

# Once per step; laid out when he comes near, for only then it is known what stands there.
func tick(p:Vector2):
	if place==null or not papers.is_empty() or p.distance_to(place.o)>SEEN or [place.o,place.v(6.5,-6.9),place.v(-11.5,-6.4)].any(func(q):return not game.scene.chunks.has(game.scene.key_of(q))):return
	lay_out()

func lay_out():
	var table=place.on_lot(Days.TABLES[0].x,Days.TABLES[0].y)
	var spots=[[table,.75],[free_near(place.v(6.5,-6.9)),0.],[free_near(place.v(-11.5,-6.4)),0.],[free_near(place.v(-7.4,-7.4)),0.]]
	var b=Batch.new()
	b.tag=Vector2(5.,.3)
	var o=table
	for k in 4:
		var p:Vector2=spots[k][0]
		var y=L.y(p)-L.y(o)+spots[k][1]
		var d=p-o
		papers.append({"p":p,"about":"echo.%d.%d"%[k,choice(k)]})
		var turn=Basis(Vector3.UP,k*1.7)
		b.box(Vector3(d.x,y+.02,d.y),Vector3(.3,.012,.22),Color("ece6d4"),turn)
		b.box(Vector3(d.x,y+.05,d.y)+turn*Vector3(.09,0,.04),Vector3(.1,.07,.08),Color("77736a"),turn)
		if k==3:
			# Somebody's case, left where the bus stood.
			b.box(Vector3(d.x+.55,y+.21,d.y),Vector3(.62,.42,.2),Color("6a4a38"),turn)
			b.box(Vector3(d.x+.55,y+.45,d.y),Vector3(.18,.05,.05),Color("33271f"),turn)
	for k in 2:
		var h=home(["next","mine"][k])
		var side=h.n.orthogonal()
		var p:Vector2=h.p+side*.82
		papers.append({"p":h.p+h.n*.6,"about":"echo.%d.%d"%[4+k,choice(4+k)]})
		var d=p+h.n*.05-o
		b.box(Vector3(d.x,L.y(h.p)-L.y(o)+1.5,d.y),Vector3(.26,.34,.02),Color("ece6d4"),Basis(Vector3.UP,-Vector2.DOWN.angle_to(h.n)))
	node=b.put(self,game.scene.mat)
	node.position=L.xyz(o)

func free_near(p:Vector2)->Vector2:
	var near=game.scene.solids_near(p,7.)
	for i in 14:
		for k in 12:
			var q=p+Vector2.from_angle(k*TAU/12.)*i*.4
			if L.drive_dist(q)>1.6 and not near.any(func(o):return q.distance_to(Vector2(o.x,o.y))<o.z+.5):return q
	return p

func offers(p:Vector2)->Array:
	var best={}
	for q in papers:
		if q.p.distance_to(p)<REACH and (best.is_empty() or q.p.distance_to(p)<best.p.distance_to(p)):best=q
	if best.is_empty():return []
	return [life.offer("echo",Tale.say("echo.read"),Tale.leaf(best.about,with())[0],best.about)]

func with()->Dictionary:return legacy().get("with",{"a":"—","b":"—","town":"—","next":"—"})

func read(about:String):
	var leaf=Tale.leaf(about,with())
	life.papers.note({"about":about,"with":with()})
	game.fx.play_sound("rustle",.3)
	game.hud.life_screen.open_page(leaf[0],[leaf[1]])

# --- The two houses (life/indoors.gd) -----------------------------------------------------

func which(key:Vector2i)->String:
	if place==null:return ""
	for w in ["mine","next"]:if home(w).key==key and key!=Vector2i.ZERO:return w
	return ""

# Whether that door is locked, or null where nobody decided it.
func locked(key:Vector2i,door:int):
	var w=which(key)
	if w=="" or home(w).door!=door:return null
	return choice(5)==1 if w=="mine" else choice(4)==2

# What lies in a cupboard there besides, or instead.
func in_box(key:Vector2i,things:Array)->Array:
	match which(key):
		"next":return [] if choice(4)<2 else things
		"mine":
			if choice(5)==2 and not life.saga.given.has("echo.food"):
				life.saga.given["echo.food"]=true
				return things+[Items.make("beans",2),Items.make("tuna",2),Items.make("compote",1)]
	return things
