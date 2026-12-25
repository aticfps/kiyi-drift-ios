extends Node3D
# PROJE EDEN: the door at the end of a passage in one of the bases (world/eden.gd says which),
# the lift behind it, and the people who have not seen the sky for seven years. Down there the
# house he is in (life/indoors.gd) is another one, world/eden_rooms.gd; the land above is not
# drawn at all, and whatever lives on it holds still. The words are in life/eden_tr.gd.
# Nobody has to come here. The door can always be opened by who wants it open.
const L=preload("res://world/land.gd")
const Rooms=preload("res://world/eden_rooms.gd")
const Plans=preload("res://world/plans.gd")
const Batch=preload("res://world/batch.gd")
const Tale=preload("res://life/tale.gd")
const Items=preload("res://life/items.gd")
const Loot=preload("res://life/loot.gd")
const Motion=preload("res://life/motion.gd")
const Walker=preload("res://drive/walker.gd")
const HATCH:=2
# Half the width of the steel door.
const BROAD:=1.02
# Everything of the deep is on this layer, and down there the camera sees nothing else.
const LAYER:=1<<9
const CELL:=.25
# id: name, how they look, and per hour where they are: [storey, room, what they stand at].
# "b": asleep by night on the storey of the berths. The first three tell the great story.
const CAST:={
	"mara":{"name":"Mara","woman":true,"old":false,"job":"teacher","look":{"skin":0,"hair":2,"style":2},"at":[2,"signal","transmitter"],"night":[2,"signal","console"]},
	"ashcroft":{"name":"Dr. Ashcroft","woman":true,"old":true,"job":"nurse","look":{"skin":0,"hair":4,"style":3},"at":[2,"chief","desk"],"night":[2,"chief","books"]},
	"owen":{"name":"Owen","woman":false,"old":false,"job":"police","look":{"skin":1,"hair":1},"at":[2,"passage",""],"night":[2,"guard","desk"]},
	"ruth":{"name":"Ruth","woman":true,"old":false,"job":"nurse","look":{"skin":3,"hair":0},"at":[2,"medward","desk"],"night":[]},
	"silas":{"name":"Silas","woman":false,"old":true,"job":"cook","look":{"skin":2,"hair":4},"at":[1,"bigkitchen","counter"],"night":[]},
	"edith":{"name":"Edith","woman":true,"old":false,"job":"teacher","look":{"skin":1,"hair":3},"at":[1,"class","board"],"night":[]},
	"wren":{"name":"Wren","woman":true,"old":false,"job":"none","small":.7,"look":{"skin":1,"hair":2,"style":1,"long":true},"at":[1,"class","pew"],"night":[]},
	"harold":{"name":"Harold","woman":false,"old":true,"job":"none","look":{"skin":0,"hair":4},"at":[1,"reading","books"],"night":[]},
	"agnes":{"name":"Agnes","woman":true,"old":true,"job":"farmer","look":{"skin":2,"hair":4},"at":[0,"garden","growbed"],"night":[]},
	"tomas":{"name":"Tomas","woman":false,"old":false,"job":"motor","look":{"skin":2,"hair":0,"beard":1},"at":[0,"tanks","cistern"],"night":[]},
	"joan":{"name":"Joan","woman":true,"old":false,"job":"motor","look":{"skin":3,"hair":0},"at":[0,"plant","genset"],"night":[0,"plant","genset"]}}
const VOSS:={"name":"Elias Voss","woman":false,"old":true,"job":"police","look":{"skin":0,"hair":4,"beard":2}}
const TALK_ON:=["mara","ashcroft","voss"]
# What lies about to be read: [storey, room, thing].
const SHEETS:=[[2,"archive","shelf"],[2,"chief","desk"],[2,"medward","instruments"],[1,"class","cabinet"],[1,"mess","counter"],[0,"garden","bench"],[0,"seeds","cabinet"],[2,"signal","maptable"]]
# What the water works lack, and what they give for it.
const PARTS:=[["pump",1],["filter",2]]
const THANKS:=[["ration",4],["medkit",1],["antibiotic",1]]

var life
var game
var state:={}
# True while he is down there.
var below:=false
# The base above: its building, once it was seen, and the door in it.
var vault={}
var hatch:MeshInstance3D=null
var lift_:MeshInstance3D=null
var body_:=MeshInstance3D.new()
var paths=null
var paths_of:=-1
var spots:={}
var look:=0.
var clear_was=Color.BLACK
# What lies behind everything down there.
const VOID:=Color("0b0e10")
var mask_was:=0
var kept_glow:=Vector3.ONE
var fire=null
var waiting=[]
# The lamp over the steel door, for drive/lights.gd.
var lit=[]
# Black before his eyes on the way, 1..0.
var dim:=0.
var hum:AudioStreamPlayer

func setup(to):
	life=to
	game=to.game
	body_.mesh=ArrayMesh.new()
	add_child(body_)
	hum=game.player(preload("res://art/generator.ogg"),-80)
	clear()

func clear():
	if below:surface()
	below=false
	state={"open":false,"been":false,"knocks":[],"told":{},"met":{},"fixed":false,"sheets":[],"p":Vector2.ZERO,"below":false,"floor":HATCH}
	vault={}
	paths_of=-1
	drop_hatch()
	fire=null

func pack()->Dictionary:
	state.below=below
	if below:
		state.p=life.here().snappedf(.01)
		state.floor=life.house.floor_
	return state

func unpack(from:Dictionary):
	clear()
	for k in state:if from.has(k):state[k]=from[k]

# --- Where it is --------------------------------------------------------------------------

func here_is(s:Dictionary)->bool:
	return s.get("kind","")=="vault" and not life.saga.eden.is_empty() and s.p.distance_to(life.saga.eden.p)<40.

# The wall the door is in: an end of the passage or a clear stretch along it, whichever is seen
# from the front. {"p" its foot, "n" into the passage}, in the base's own frame.
var wall_:={}
func wall_of(s:Dictionary)->Dictionary:
	if wall_.get("key",Vector2.INF)==s.p:return wall_
	var x=s.w*.5-Plans.OUTER
	var eye=Vector2(sin(Walker.YAW),cos(Walker.YAW)).rotated(-s.yaw)
	var out={"p":Vector2(x,0.),"n":Vector2.LEFT} if eye.x<0. else {"p":Vector2(-x,0.),"n":Vector2.RIGHT}
	if absf(eye.x)<absf(eye.y):
		var plan=Plans.plan(s,0)
		var hall=plan.rooms.filter(func(r):return r.k=="hall")[1].r
		var z=hall.position.y if eye.y>0. else hall.end.y
		var at=hall.end.x-BROAD
		while at>hall.position.x+BROAD and plan.doors.any(func(d):return d.axis==0 and absf(d.z-z)<.3 and absf(d.x-at)<BROAD+d.w*.5+.1):at-=.1
		out={"p":Vector2(at,z),"n":Vector2(0.,signf(eye.y))}
	wall_=out
	wall_.key=s.p
	return wall_

# In front of the steel door.
func door_at(s:Dictionary)->Vector2:
	var o=wall_of(s)
	return o.p+o.n*.85

func offers(p:Vector2)->Array:
	var h=life.house
	if life.creative.on or not h.ready_ or not h.inside:return []
	if below:return room_offers(p)
	if h.floor_!=0 or not here_is(h.s) or h.to_own(p).distance_to(door_at(h.s))>1.5:return []
	var away=life.fate.offers()
	if state.open:return [life.offer("deep",Tale.say("eden.down"),Tale.say("eden.name"),"down")]+away
	var out=[life.offer("deep",Tale.say("eden.knock"),Tale.say("eden.door"),"knock")]
	if life.saga.heard("voss2"):out.push_front(life.offer("deep",Tale.say("eden.code"),Tale.say("eden.code.sub"),"code"))
	return out+away

func room_offers(p:Vector2)->Array:
	var out=life.folk.offers(p)
	var q=life.house.to_own(p)
	if life.house.floor_==HATCH and q.distance_to(lift_at())<1.7:out.push_front(life.offer("deep",Tale.say("eden.up"),Tale.say("eden.lift"),"up"))
	for k in SHEETS.size():
		var o=SHEETS[k]
		if o[0]!=life.house.floor_:continue
		var at=thing_in(o[1],o[2])
		if at>=0 and life.house.things()[at].r.grow(.85).has_point(q):
			out.append(life.offer("deep",Tale.say("eden.read"),Tale.get_("eden.sheet")[k][0],"sheet%d"%k))
			break
	var b=life.house.thing_at(p,func(t):return Loot.BEDS.has(t.k))
	if b>=0:
		if life.body.tired>.3:out.append(life.offer("couch","UYU",Loot.BEDS[life.house.things()[b].k][0],b))
		else:out.append(life.offer("rest","DİNLEN",Loot.BEDS[life.house.things()[b].k][0]))
	var w=life.house.thing_at(p,func(t):return t.k=="watercooler" or t.k=="basin")
	if w>=0:out.append(life.offer("drink","İÇ","Temiz su","spring"))
	return out

func act_on(what:String):
	if what.begins_with("sheet"):
		read_sheet(int(what.trim_prefix("sheet")))
		return
	match what:
		"down":go_down()
		"up":go_up()
		"code":
			game.fx.play_sound("click",.5,1.3)
			life.say(Tale.say("eden.coded"),7.)
			unlock()
		"knock":knock()

func knock():
	game.fx.play_sound("panel",.6,.5)
	life.sound(life.here(),18.)
	var today=floori(life.time)
	if not today in state.knocks:state.knocks.append(today)
	if life.saga.heard("mara") or life.saga.heard("mara2") or life.saga.docs.size()>=4:
		life.say(Tale.say("eden.opens"),8.)
		unlock()
	elif state.knocks.size()>=3:
		life.say(Tale.say("eden.stubborn"),8.)
		unlock()
	else:
		# The third knock of a day tells him what to listen for, however little he knows.
		state.tries=state.get("tries",-1)+1
		life.say(Tale.get_("eden.nobody")[mini(state.tries,2)],7.)

func unlock():
	state.open=true
	game.fx.play_sound("buckling",.5,.5)
	life.unsaved=life.SAVE_EVERY
	drop_hatch()

# --- Down and up --------------------------------------------------------------------------

func go_down():
	life.fate.back()
	vault=life.house.s
	enter(HATCH,INF)
	game.fx.play_sound("wood",.5,.4)
	var first=not state.been
	state.been=true
	life.deeds.win("eden")
	if first:
		game.score.play("eden")
		life.mind.lift(.2)
		life.say(Tale.say("eden.first"),8.)
		life.say(Tale.say("eden.counted"),9.)
	life.say(Tale.get_("eden.floors")[HATCH],5.)
	life.unsaved=life.SAVE_EVERY

func enter(f:int,x:float,p:=Vector2.INF):
	var h=life.house
	var up=vault
	# Whoever was after him stays where the door shut before him.
	waiting=life.undead.list
	life.undead.list=[]
	life.undead.chasing=0
	life.undead.after=0
	life.havens.drop()
	life.folk.clear_near()
	h.take({"build":Rooms.below(up),"gone":false,"node":body_,"paint":null})
	h.collect(0,true)
	h.inside=true
	h.storey(f)
	h.set_floor(f)
	below=true
	state.below=true
	paths_of=-1
	drop_hatch()
	var at=p if p!=Vector2.INF else h.to_world(lift_at()+Vector2(0.,-1.3))
	put(at,Vector2(0.,-1.).rotated(h.s.yaw))
	mask_was=game.camera.cull_mask
	game.camera.cull_mask=LAYER
	clear_was=RenderingServer.get_default_clear_color()
	RenderingServer.set_default_clear_color(VOID)
	build_lift()
	people()
	show_deep()

func put(p:Vector2,aim:Vector2):
	var w=game.walker
	w.hero.p=p
	w.face(aim)
	w.velocity=Vector2.ZERO
	life.at=p
	life.house.height=life.house.s.y+life.house.feet()-L.y(p)
	w.lift=life.house.height
	w.gathered_version=-2
	w.pose()
	w.hero.body.reset_physics_interpolation()
	game.view_on_foot(0.,true)
	life.sense=0.
	dim=1.

# The land is there again. He is not moved.
func surface():
	if not below:return
	below=false
	state.below=false
	game.camera.cull_mask=mask_was
	RenderingServer.set_default_clear_color(clear_was)
	hum.volume_db=-80.
	life.folk.clear_near()
	if lift_!=null:lift_.queue_free()
	lift_=null
	life.house.drop()
	life.undead.list=waiting
	waiting=[]
	game.walker.gathered_version=-2

func go_up():
	var up=vault
	surface()
	var p=up.p+door_at(up).rotated(up.yaw)
	life.house.resume(p,0)
	put(p,wall_of(up).n.rotated(up.yaw))
	game.fx.play_sound("wood",.5,.45)
	life.unsaved=life.SAVE_EVERY

# A saved game that ended down here.
func resume()->bool:
	if not state.below:return false
	var it=life.house.nearest(life.saga.eden.get("p",Vector2.INF),30.) if not life.saga.eden.is_empty() else null
	for k in game.scene.chunks:
		if it!=null:break
		for q in game.scene.chunks[k].items:
			if q.get("build")!=null and here_is(q.build):it=q
	if it==null or not here_is(it.build):
		state.below=false
		return false
	vault=it.build
	enter(clampi(state.floor,0,2),0.,state.p)
	return true

# --- Every step ---------------------------------------------------------------------------

func step(dt:float):
	dim=maxf(0.,dim-dt*1.1)
	if not below:
		look-=dt
		if look<=0.:
			look=.5
			around()
		return
	show_deep()
	if paths_of!=life.house.floor_:
		if life.house.flight<0:
			people()
			life.say(Tale.get_("eden.floors")[life.house.floor_],5.)
	look-=dt
	if look<=0.:
		look=6.
		people()
	hum.volume_db=linear_to_db([.2,.05,.035][life.house.floor_])*1.
	if game.sound and not hum.playing:hum.play()

# Lamps by the clock: by night they are turned down, and now and then one falters.
func light()->Vector3:
	var h=game.climate.hour_of(life.time)
	var day=smoothstep(5.6,6.6,h)*(1.-smoothstep(21.6,22.6,h))
	var out=Vector3(.4,.42,.5).lerp(Vector3(.98,.94,.84),day)
	var t=fposmod(life.time*3600.,37.)
	if t<.5:out*=.72+.28*absf(sin(t*31.))
	return out*(1. if state.fixed else .95)

# The door in the base, as long as he stands in it, and the man by the fire.
func around():
	var h=life.house
	if h.item!=null and h.ready_ and here_is(h.s):
		if hatch==null:build_hatch(h.s)
		hatch.visible=h.inside and h.floor_==0
		# What lies behind it is made while he stands before it.
		if state.open and h.inside and h.ahead.is_empty() and h.to_own(life.here()).distance_to(door_at(h.s))<6.:
			var deep=Rooms.below(h.s)
			for f in [0,2,1]:h.ahead[f]=h.make(f,deep)
		var q=h.to_world(wall_of(h.s).p+wall_of(h.s).n*.8)
		lit=[[q,h.s.y+Plans.level(h.s,0)+2.1-L.y(q),.8,7.]] if hatch.visible else []
	elif hatch!=null:drop_hatch()
	voss()

func show_deep():
	mark(game.walker)
	mark(life.house)
	mark(life.folk)
	mark(self)
	mark(game.light)

# Whatever is new among them is put on the layer.
func mark(n:Node):
	if n is VisualInstance3D and n.layers&LAYER==0:n.layers|=LAYER
	for c in n.get_children():mark(c)

func drop_hatch():
	if hatch!=null:hatch.queue_free()
	hatch=null
	lit=[]

func mesh_of(b,s:Dictionary,y:float)->MeshInstance3D:
	var node=MeshInstance3D.new()
	node.mesh=ArrayMesh.new()
	node.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,b.arrays())
	node.material_override=life.house.mat
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.transform=Transform3D(Basis(Vector3.UP,-s.yaw),Vector3(s.p.x,s.y+y,s.p.y))
	add_child(node)
	return node

# A round door of steel in the end wall, stripes on the floor before it and a box to speak to.
func build_hatch(s:Dictionary):
	var b=Batch.new()
	var x=0.
	b.chill=.9
	b.box(Vector3(x-.05,1.2,0),Vector3(.1,2.4,2.04),Color("4d565b"))
	b.rod(Vector3(x-.2,1.2,0),Vector3(x-.06,1.2,0),.96,Color("77848a") if not state.open else Color("5d6a66"),20)
	b.rod(Vector3(x-.24,1.2,0),Vector3(x-.18,1.2,0),.72,Color("8c999e"),20)
	for k in 8:
		var a=k*TAU/8.
		b.rod(Vector3(x-.25,1.2+sin(a)*.84,cos(a)*.84),Vector3(x-.18,1.2+sin(a)*.84,cos(a)*.84),.06,Color("3b4347"),7)
	for k in 3:b.box(Vector3(x-.29,1.2,0),Vector3(.05,.07,.9),Color("c9a13a"),Basis(Vector3.RIGHT,k*PI/3.))
	for k in 7:b.box(Vector3(x-.6,.012,-.9+k*.3),Vector3(.9,.012,.15),Color("d3a93c") if k%2==0 else Color("2d3133"))
	b.chill=1.3
	b.box(Vector3(x-.42,1.02,.86),Vector3(.12,.28,.16),Color("39434a"))
	b.rod(Vector3(x-.42,0.,.86),Vector3(x-.42,.9,.86),.03,Color("39434a"),6)
	b.box(Vector3(x-.485,1.09,.86),Vector3(.02,.05,.05),Color("7ed0a0") if state.open else Color("e2573c"))
	hatch=mesh_of(b,s,Plans.level(s,0))
	var o=wall_of(s)
	hatch.transform*=Transform3D(Basis(Vector3.UP,-Vector2.LEFT.angle_to(o.n)),Vector3(o.p.x,0.,o.p.y))

func lift_at()->Vector2:
	return Vector2(-.05,Rooms.DEEP*.5-Plans.OUTER-1.15)

func build_lift():
	var s=life.house.s
	var b=Batch.new()
	var c=lift_at()
	b.chill=1.
	b.box(Vector3(c.x,.03,c.y),Vector3(2.1,.06,1.9),Color("6c777b"))
	for k in 9:
		for e in [-1.,1.]:b.box(Vector3(c.x-.94+k*.235,.064,c.y+e*.88),Vector3(.12,.012,.12),Color("d3a93c") if k%2 else Color("2d3133"))
	for e in [-1.,1.]:
		b.rod(Vector3(c.x+e*1.02,0,c.y+.88),Vector3(c.x+e*1.02,2.5,c.y+.88),.05,Color("8c999e"),7)
		b.rod(Vector3(c.x+e*1.02,1.,c.y+.88),Vector3(c.x+e*1.02,1.,c.y-.3),.03,Color("c9a13a"),6)
		b.rod(Vector3(c.x+e*1.02,0,c.y-.3),Vector3(c.x+e*1.02,1.02,c.y-.3),.03,Color("c9a13a"),6)
	b.chill=1.4
	b.box(Vector3(c.x+1.02,1.18,c.y-.3),Vector3(.12,.24,.1),Color("39434a"))
	b.box(Vector3(c.x+1.02,1.24,c.y-.355),Vector3(.05,.05,.02),Color("7ed0a0"))
	lift_=mesh_of(b,s,Plans.level(s,HATCH))
	lift_.set_meta("floor",HATCH)

func draw():
	if lift_!=null:lift_.visible=life.house.floor_==HATCH

# --- Its people ---------------------------------------------------------------------------

static func night(h:float)->bool:
	return h>=22. or h<6.3

# Where somebody belongs at this hour: [storey, room, thing], [] for asleep behind a door.
func place_of(id:String,h:float)->Array:
	var c=CAST[id]
	if night(h):return c.night
	if life.fate.up(id,h):return []
	# She does not sit at that desk any more.
	if id=="ashcroft" and life.fate.is_("truth"):return [1,"reading","books"]
	if c.at[0]==1 and (h>=12.4 and h<13.2 or h>=19. and h<20.) and id!="silas":return [1,"mess","longtable"]
	return c.at

# Number of a thing of that sort in that sort of room on this storey, -1 for none.
func thing_in(room:String,what:String,nth:=0)->int:
	var all=[]
	var plan=life.house.storeys[life.house.floor_].plan
	for k in plan.things.size():
		var t=plan.things[k]
		if t.k==what and not t.has("gone") and plan.rooms[t.room].k==room:all.append(k)
	return -1 if all.is_empty() else all[nth%all.size()]

# In front of it, where there is room: {"p" (own frame), "aim"}.
func spot(room:String,what:String,nth:int)->Dictionary:
	var h=life.house
	var plan=h.storeys[h.floor_].plan
	var k=thing_in(room,what,nth)
	if k>=0:
		var t=plan.things[k]
		var c:Vector2=t.r.get_center()
		for side in 4:
			var n=[Vector2(0,1),Vector2(-1,0),Vector2(0,-1),Vector2(1,0)][(t.t+side)%4]
			var q=c+n*(absf(n.x)*t.r.size.x*.5+absf(n.y)*t.r.size.y*.5+.5)
			# Not on the other side of the wall.
			if walkable(q) and plan.rooms[t.room].r.has_point(q):return {"p":q,"aim":-n}
	for q in plan.rooms:
		if q.k==room:
			var c=q.r.get_center()+Vector2((nth%3-1)*1.7,0.)
			if walkable(c):return {"p":c,"aim":Vector2(1.,0.)}
	return {}

func cell(q:Vector2)->Vector2i:
	return Vector2i(((q+Vector2(Rooms.WIDE,Rooms.DEEP)*.5)/CELL).floor())

func middle(c:Vector2i)->Vector2:
	return (Vector2(c)+Vector2(.5,.5))*CELL-Vector2(Rooms.WIDE,Rooms.DEEP)*.5

func walkable(q:Vector2)->bool:
	var c=cell(q)
	return paths.region.has_point(c) and not paths.is_point_solid(c)

func survey():
	var h=life.house
	paths_of=h.floor_
	paths=AStarGrid2D.new()
	paths.region=Rect2i(0,0,ceili(Rooms.WIDE/CELL),ceili(Rooms.DEEP/CELL))
	paths.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	paths.update()
	for r in h.storeys[h.floor_].rects:
		# A cell is shut if somebody in the middle of it would touch the thing.
		var g=r.grow(.14)
		var a=cell(g.position+Vector2.ONE*CELL*.5)
		var c=cell(g.end-Vector2.ONE*CELL*.5)
		if c.x>=a.x and c.y>=a.y:paths.fill_solid_region(Rect2i(a,c-a+Vector2i.ONE).intersection(paths.region))
	# The stairs are nobody's place to stand.
	var f=Plans.flight(h.s)
	var a=cell(Vector2(f.x,f.b))
	paths.fill_solid_region(Rect2i(a,cell(Vector2(f.x+Plans.FLIGHT,f.a))-a+Vector2i.ONE).intersection(paths.region))

# Who belongs on this storey now is here, who does not is gone or on the way to the stairs.
func people():
	var h=life.house
	var fresh=paths_of!=h.floor_
	if fresh:
		survey()
		life.folk.clear_near()
	var hour=game.climate.hour_of(life.time)
	var i=0
	for id in CAST:
		i+=1
		var want=place_of(id,hour)
		var z=who_is(id)
		if want.is_empty() or want[0]!=h.floor_:
			if z!=null and not is_same(life.folk.partner,z):
				if z.p.distance_to(life.here())>9.:life.folk.vanish(z)
				else:
					var out=Vector2(.6,Rooms.DEEP*.5-3.4)
					z.way=way(h.to_own(z.p),out)
					z.leaving=true
			continue
		var s=spot(want[1],want[2],i)
		if s.is_empty():continue
		if z==null:
			z=arrive(id,i,s)
			continue
		z.leaving=false
		if z.post.p!=s.p:
			z.post=s
			z.way=way(h.to_own(z.p),s.p)

func who_is(id:String):
	for z in life.folk.list:if z.get("cast","")==id:return z
	return null

func arrive(id:String,i:int,s:Dictionary)->Dictionary:
	var h=life.house
	var p=h.to_world(s.p)
	var z=life.folk.appear("eden",i-1,"eden",p,null,p,CAST[id].job)
	z.cast=id
	z.post=s
	z.way=[]
	z.leaving=false
	z.y=h.s.y+Plans.level(h.s,h.floor_)
	z.yaw=Vector2.UP.angle_to(s.aim.rotated(h.s.yaw))
	z.aim=z.yaw
	z.stroll=randf_range(9.,30.)
	life.folk.pose(z)
	return z

func way(from:Vector2,to:Vector2)->Array:
	var a=free_near(from)
	var b=free_near(to)
	if a.x<0 or b.x<0:return []
	var out=Array(paths.get_id_path(a,b)).map(func(c):return middle(c))
	if not out.is_empty():out[-1]=to if walkable(to) else out[-1]
	return out.slice(1)

func free_near(q:Vector2)->Vector2i:
	var c=cell(q)
	for r in 9:
		for x in range(-r,r+1):
			for y in range(-r,r+1):
				var o=c+Vector2i(x,y)
				if maxi(absi(x),absi(y))==r and paths.region.has_point(o) and not paths.is_point_solid(o):return o
	return Vector2i(-1,-1)

# life/folk.gd hands them over at every step.
func act(z:Dictionary,dt:float,p:Vector2):
	var h=life.house
	var step_=Vector2.ZERO
	if is_same(life.folk.partner,z):
		z.aim=Vector2.UP.angle_to(p-z.p)
		if z.p.distance_to(p)>5. or game.hud.life_screen.open!="talk":life.folk.partner=null
	elif not z.way.is_empty():
		var to=h.to_world(z.way[0])
		if z.p.distance_to(to)<.2:z.way.pop_front()
		else:
			step_=(to-z.p).normalized()
			z.aim=Vector2.UP.angle_to(step_)
		if z.way.is_empty() and z.leaving:
			life.folk.vanish(z)
			return
	else:
		z.stroll-=dt
		if z.p.distance_to(h.to_world(z.post.p))<.4:
			z.aim=Vector2.UP.angle_to(z.post.aim.rotated(h.s.yaw))
			if z.cast in ["silas","tomas","joan","agnes"] and z.motion.left<=0. and fposmod(z.stroll,7.)<2.5:z.motion.act("work",2.5)
		if z.p.distance_to(p)<2.6:z.aim=Vector2.UP.angle_to(p-z.p)
		if z.stroll<=0.:
			# A few steps about the room and back.
			z.stroll=randf_range(14.,40.)
			var own=h.to_own(z.p)
			var goal=z.post.p if own.distance_to(z.post.p)>.5 else own+Vector2.from_angle(randf()*TAU)*randf_range(1.2,2.6)
			if walkable(goal) and same_room(own,goal):z.way=way(own,goal)
	z.pace=move_toward(z.pace,1.15 if step_!=Vector2.ZERO else 0.,dt*8.)
	z.yaw=lerp_angle(z.yaw,z.aim,1.-exp(-dt*7.))
	# Not through him: they wait until he makes room.
	var next=z.p+step_*z.pace*dt
	if step_!=Vector2.ZERO and next.distance_to(p)<.5 and next.distance_to(p)<z.p.distance_to(p):
		next=z.p
		z.pace=0.
	var v=z.p.distance_to(next)/maxf(dt,.0001)
	z.p=next
	z.motion.travel(v,dt)
	z.y=h.s.y+Plans.level(h.s,h.floor_)

func same_room(a:Vector2,b:Vector2)->bool:
	for q in life.house.storeys[life.house.floor_].plan.rooms:if q.r.has_point(a):return q.r.has_point(b)
	return false

# --- Talking ------------------------------------------------------------------------------

func title(z:Dictionary)->String:
	if z.cast=="ashcroft" and life.fate.is_("truth"):return Tale.say("eden.after.title")
	return Tale.get_("eden.titles")[z.cast]

func greeting(z:Dictionary)->String:
	var all=Tale.get_("eden.greet")[z.cast]
	var been=state.met.has(z.cast)
	state.met[z.cast]=true
	var now=life.fate.greeting(z.cast)
	if now!="":return now
	return all[1 if been else 0]

# Rows for life/talk.gd.
func options(z:Dictionary)->Array:
	var id=z.cast
	var all=Tale.get_("eden."+id).size()
	var n=state.told.get(id,0)
	var out=[["ask",Tale.say("eden.ask"),Tale.say("eden.ask.sub",[n+1,all]) if n<all else Tale.say("eden.ask.done"),n<all]]
	if id=="tomas":
		if state.fixed:out.append(["give",Tale.say("eden.give"),Tale.say("eden.fixed.done"),false])
		else:
			var lack=PARTS.filter(func(q):return Items.count(life.bag,q[0])<q[1]).map(func(q):return "%d %s"%[q[1]-Items.count(life.bag,q[0]),Items.DEF[q[0]].name.to_lower()])
			out.append(["give",Tale.say("eden.give"),Tale.say("eden.give.sub",[", ".join(lack if not lack.is_empty() else PARTS.map(func(q):return "%d %s"%[q[1],Items.DEF[q[0]].name.to_lower()]))]),lack.is_empty()])
	var end=life.fate.option(id)
	if not end.is_empty():out.append(end)
	return out

func choose(what:String,z:Dictionary)->String:
	var id=z.cast
	match what:
		"fate":return life.fate.choose(life.fate.WHO[id][0])
		"ask":
			var n=state.told.get(id,0)
			state.told[id]=n+1
			life.unsaved=life.SAVE_EVERY
			life.mind.bored=maxf(0.,life.mind.bored-.08)
			if id in TALK_ON:life.papers.note({"about":"eden.%s.%d"%[id,n],"with":{}})
			return Tale.get_("eden."+id)[n][1]
		"give":
			for q in PARTS:Items.take(life.bag,q[0],q[1])
			state.fixed=true
			life.mind.lift(.25)
			game.fx.play_sound("knap",.5,.8)
			for q in THANKS:life.leave_or_gain(Items.make(q[0],q[1]))
			life.unsaved=life.SAVE_EVERY
			return Tale.say("eden.fixed")
	return ""

func read_sheet(k:int):
	var o=Tale.get_("eden.sheet")[k]
	life.papers.note({"about":"eden.sheet.%d"%k,"with":{}})
	life.game.hud.life_screen.open_page(o[0],[o[1]])
	if not k in state.sheets:state.sheets.append(k)

# --- The man at the fire ------------------------------------------------------------------

# Voss waits within sight of the base, once his voice has been heard.
func voss():
	if life.saga.eden.is_empty() or not life.saga.heard("voss") or life.folk.share<=0. or life.creative.on:return
	var p=life.here()
	var z=who_is("voss")
	var near=p.distance_to(life.saga.eden.p)
	if near>210.:
		if fire!=null:
			life.fires.remove(fire)
			fire=null
		return
	if not state.has("camp"):
		if near>130. or not game.scene.ready_at(life.saga.eden.p,60.):return
		var c=camp()
		if c==Vector2.INF:return
		state.camp=c
	if p.distance_to(state.camp)>75. or not game.scene.ready_at(state.camp,6.) or life.folk.met.get("voss/0",{}).get("dead",false):return
	if fire==null or not fire in life.fires.list:
		fire=life.fires.start(state.camp,4.)
		fire.camp=true
		fire.heat=.8
	fire.wood=maxf(fire.wood,3.)
	guests()
	if z==null:
		var at=state.camp+Vector2(1.5,.4)
		z=life.folk.appear("voss",0,"voss",at,state.camp,at,"police")
		z.cast="voss"
		z.who.wary=false
		z.who.brave=true

# Once the doors are open some of them sit in the sun with him. Whatever comes, they are the
# first to go in again, and nothing touches them.
func guests():
	var h=game.climate.hour_of(life.time)
	var calm=life.undead.list.all(func(q):return q.p.distance_to(state.camp)>28.) and not life.fight.held
	for k in life.fate.UP.size():
		var id=life.fate.UP[k]
		var z=who_is(id)
		var want=calm and life.fate.up(id,h)
		if z!=null and not want:life.folk.vanish(z)
		elif z==null and want:
			var at=state.camp+Vector2.from_angle(1.7+k*.85)*1.75
			z=life.folk.appear("eden",CAST.keys().find(id),"eden",at,state.camp,at,CAST[id].job)
			z.cast=id
			z.safe=true
			z.who.wary=false

# Even ground with nothing on it, as near to the base as can be, but outside its wire.
func camp()->Vector2:
	var e=life.saga.eden.p
	for r in [46.,54.,62.,72.,84.,98.]:
		for k in 24:
			var q=e+Vector2.from_angle(life.saga.eden.get("yaw",0.)+PI*.5+k*2.4)*r
			if L.slope(q).length()>.2 or L.dist(q)<6. or absf(L.road_at(q)[0])<7.:continue
			if game.scene.solids_near(q,8.).all(func(o):return q.distance_to(Vector2(o.x,o.y))>o.z+3.2):return q.snappedf(.01)
	return Vector2.INF
