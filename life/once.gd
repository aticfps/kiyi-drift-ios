extends Node3D
# "Sessizlikten Önce": six days of one town, seven years before everything else in the game,
# and a short walk through the same street afterwards. Entered from the menu and left again at
# any time. Nobody's life is on meanwhile (life/life.gd, on), so nothing here can touch a save;
# what he decided is kept in a file of its own and read by life/echo.gd.
#
# A day is a list of beats (life/once_days.gd). One is on at a time:
#   "goal"  what the line at the top says
#   "at"    where that is; an arrow points there when it is out of sight
#   "near"  done when he is this close to it
#   "use"   [word, name] of the button there; done when it is pressed
#   "say"   [who, lines] said when it is done, before the next begins
#   "ask"   [question, [[word, sub], ..]] and "secs": a choice that does not wait; done with
#           "chosen" called with the number of the answer
#   "cut"   something called while it is dark; "head": words on the dark meanwhile
#   "until" done when this says so; "secs" without "ask": done after so many
#   "go"    called when it begins, "end" when it is done
const L=preload("res://world/land.gd")
const Genesis=preload("res://world/genesis.gd")
const Plans=preload("res://world/plans.gd")
const Tale=preload("res://life/tale.gd")
const Place=preload("res://life/once_place.gd")
const Days=preload("res://life/once_days.gd")
const Airtime=preload("res://life/airtime.gd")
const Chronicle=preload("res://world/chronicle.gd")
const VERSION:=1
const DAYS:=[1,12,19,28,46,47]
# The walk seven years after counts as one more.
const AFTER:=6
# So far from the square he may go.
const REACH:=62.
# A wider view than in the game: there is more to see and nothing to aim at.
const VIEW:=1.36
# How long words stay, for each letter, and at least.
const READ:=[.062,2.1]
const AT_HAND:=1.9

var game
var life
var on:=false
var file:="user://once.save"
var place
# What is kept: {"version","seed","place","chapter": the one to go on with,"choices","homes",
# "legacy": the choices of the last time it was finished, {} before}.
var state:={}
var people
var cars
var days
var sounds
# What this day has put into the street, and what of it cannot be walked through.
var props:Node3D
var solids:=[]
var beats:=[]
var step_:=0
var beat_time:=0.
# Things to look at that need not be: {"p","text","name","say": [who, lines]}; "a": it is a
# person, and there he is.
var spots:=[]
# What the button does now, {} for nothing.
var offer:={}
var look_in:=0.
# Words that wait to be said: [who, line, seconds]; and the one that stands there now.
var queue:=[]
var line:={}
# A broadcast: {"id","t","who"}; its words come with the voice.
var tape:={}
# How dark it is, where that goes, and what is written on it.
var dim:=1.
var dim_to:=1.
var head:=""
var head_for:=0.
var cutting:=Callable()
# The choice that stands: {"q","rows","left","secs","on"}
var ask:={}
var clock:=0.
var title_for:=0.
var after_:=[]
var ending:=false
# While a town is looked for.
var seeking:=false
var warned:=0.

func setup(to):
	game=to
	life=to.life
	if DisplayServer.get_name()=="headless":file=""
	physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
	read()

# --- The file -----------------------------------------------------------------------------

func fresh()->Dictionary:
	return {"version":VERSION,"seed":0,"place":{},"chapter":0,"choices":[],"homes":{},"legacy":{}}

func read():
	state=fresh()
	if file=="":return
	for name in [file,file+".old"]:
		if not FileAccess.file_exists(name):continue
		var raw=FileAccess.get_file_as_bytes(name)
		if raw.size()<40 or life.digest(raw.slice(32))!=raw.slice(0,32):continue
		var d=bytes_to_var(raw.slice(32))
		if d is Dictionary and d.get("version",0)==VERSION and d.has_all(state.keys()):
			state=d
			return

func save():
	if file!="":life.put_down(file,var_to_bytes(state))

# For the menu.
func waiting()->String:
	if state.chapter>0:return Tale.say("once.after") if state.chapter>=AFTER else Tale.say("once.menu.go_on",[DAYS[state.chapter]])
	return Tale.say("once.menu.new" if state.legacy.is_empty() else "once.menu.done")

# The world it is played in: that of the life that waits, so that he finds there what he left.
func world()->int:
	if state.chapter>0:return state.seed
	return life.peek.get("seed",Genesis.HOME) if not life.peek.is_empty() else Genesis.HOME

# --- In and out ---------------------------------------------------------------------------

# The land of this world is there already (game.gd, on_action).
func begin():
	if state.chapter==0 and state.seed!=L.SEED:
		state.seed=L.SEED
		state.place={}
	if state.place.is_empty():
		var found=await search()
		if found==null and L.SEED!=Genesis.HOME:
			# No such town near the middle of this world: then where everybody began.
			game.inhabit(Genesis.HOME)
			found=await search()
		state.seed=L.SEED
		state.place=found.pack()
	place=Place.from(state.place)
	on=true
	life.over=""
	life.home={}
	enter(state.chapter)

# Asks the land a great deal, so not on the thread that draws.
func search():
	var box=[null]
	seeking=true
	game.hud.queue_redraw()
	var task=WorkerThreadPool.add_task(func():box[0]=Place.find(),false,"town")
	while not WorkerThreadPool.is_task_completed(task):await get_tree().process_frame
	WorkerThreadPool.wait_for_task_completion(task)
	seeking=false
	return box[0]

func change_time(whole:float):
	game.depart()
	if Genesis.era(whole):
		game.Ledger.recall()
		game.climate.known.clear()
		game.felt_at=Vector2.INF
	game.scene.era()

func leave():
	if not on:return
	on=false
	tidy()
	if people!=null:
		people.queue_free()
		cars.queue_free()
		people=null
		cars=null
		days=null
	if sounds!=null:sounds.stop()
	life.surge.stop()
	game.climate.forced=[]
	game.walker.extra=[]
	change_time(0.)
	life.over=""
	dim=0.
	head=""

func tidy():
	if props!=null:props.queue_free()
	props=null
	solids=[]
	beats=[]
	step_=0
	beat_time=0.
	spots=[]
	offer={}
	queue=[]
	line={}
	tape={}
	ask={}
	after_=[]
	cutting=Callable()
	ending=false
	if people!=null:
		days.drop()
		people.clear()
		cars.clear()

# A day begins: the street is laid out while it is dark.
func enter(chapter:int):
	tidy()
	state.chapter=chapter
	var past=chapter<AFTER
	if past!=(preload("res://world/era.gd").whole>0.) or game.scene.chunks.is_empty():change_time(1. if past else 0.)
	if people==null:
		people=preload("res://life/citizens.gd").new()
		cars=preload("res://life/traffic.gd").new()
		days=Days.new()
		add_child(people)
		add_child(cars)
		people.setup(game)
		cars.setup(game,people)
	if sounds==null:
		sounds=preload("res://life/once_sound.gd").new()
		add_child(sounds)
		sounds.setup(self)
	props=Node3D.new()
	props.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(props)
	game.fx.reset()
	game.skysound.quiet()
	game.dust.clear()
	game.shake=0.
	for part in game.parts:
		part[0].hide()
		part[2]=0.
	# The trees stand as nobody has felled them, and nothing is broken.
	game.scene.windfall.use({},{},{})
	game.scene.breakage.use({})
	game.scene.settlement.use({})
	game.scene.settlement.restore(game.scene)
	game.sim.pack.clear()
	game.lights.torch=false
	var here=place.v(0.,-6.4)
	ready_at(here)
	if state.homes.is_empty():state.homes=find_homes()
	days.setup(self)
	beats=days.make(chapter)
	var start:Vector2=days.start
	ready_at(start)
	if days.face!=Vector2.ZERO:
		game.walker.face(days.face)
		game.walker.pose()
		game.walker.motion.snap()
	life.surge.survey(start)
	game.view_on_foot(0.,true)
	head=Tale.say("once.after") if chapter>=AFTER else Tale.say("once.day",[DAYS[chapter]])
	head_for=2.6
	title_for=9.
	dim=1.
	dim_to=1.
	clock=0.
	save()
	begin_beat()

func ready_at(p:Vector2):
	game.sim.reset(p,0.)
	game.aim=L.xyz(p)
	game.scene.update(p,70.)
	game.car.hide()
	game.walker.extra=[]
	game.walker.room=null
	game.walker.start(game,p)
	game.walker.dusted=0.
	game.walker.soak=0.

func again():
	enter(state.chapter)

func done():
	if state.chapter>=AFTER:
		state.chapter=0
		state.legacy={"seed":state.seed,"place":state.place,"choices":state.choices.duplicate(),"homes":state.homes,"with":with()}
		state.choices=[]
		save()
		ending=true
		return
	enter(state.chapter+1)

# Which house is his, and which the neighbour's: front doors at the main street, the first a
# little way from the square. {"mine","next": {"key","door": number,"p","n"}}
func find_homes()->Dictionary:
	var all=[]
	for o in game.scene.settlement.structures:
		if o.kind!="house" or o.build==null or o.build.get("under",false):continue
		var b=o.build
		if b.p.distance_to(place.o)>66.:continue
		var ways=Plans.outs(b)
		for k in ways.size():
			if not ways[k].k in ["core","home"]:continue
			var p=b.p+Vector2(ways[k].x,ways[k].z).rotated(b.yaw)
			var n=Vector2(ways[k].n).rotated(b.yaw)
			var q=place.own(p)
			# He stands before it, and nothing stands there.
			var foot=p+n*1.15
			if absf(q.y)>26. or absf(q.x)>46. or absf(q.x)<9. or L.dist(foot)<-9. or game.walker.inside(foot,.34,near_solids(foot)):continue
			all.append({"key":life.house.key_of(b),"door":k,"p":p,"n":n,"q":q})
			break
	if all.is_empty():
		# None that will do: he lives behind the first corner.
		var p=place.v(18.,-8.)
		return {"mine":{"key":Vector2i.ZERO,"door":0,"p":p,"n":Vector2.DOWN.rotated(place.turn)},"next":{"key":Vector2i.ZERO,"door":0,"p":place.v(26.,8.),"n":Vector2.UP.rotated(place.turn)}}
	var far=func(h):return absf(absf(h.q.x)-20.)+maxf(0.,absf(h.q.y)-10.)*2.
	all.sort_custom(func(m,n):return far.call(m)<far.call(n))
	var mine=all[0]
	var other=all.filter(func(h):return h.key!=mine.key and h.p.distance_to(mine.p)>7.)
	other.sort_custom(func(m,n):return m.p.distance_to(mine.p)<n.p.distance_to(mine.p))
	var next=other[0] if not other.is_empty() else {"key":Vector2i.ZERO,"door":0,"p":place.v(-signf(mine.q.x)*24.,8.),"n":Vector2.UP.rotated(place.turn)}
	for h in [mine,next]:h.erase("q")
	return {"mine":mine,"next":next}

func near_solids(p:Vector2)->Array:
	return game.scene.solids_near(p,4.)

# Where he stands before a door.
func before(which:String)->Vector2:return state.homes[which].p+state.homes[which].n*1.1

# The names of this town.
func with()->Dictionary:
	var c=Chronicle.of(place.town)
	return {"a":c.a,"b":c.b,"town":place.town.name,"next":Chronicle.next(place.town)}
func words(key:String)->Variant:return fill(Tale.get_(key))
func fill(t:Variant)->Variant:
	if t is String:return t.format(with())
	return t.map(func(q):return fill(q))

# --- Running ------------------------------------------------------------------------------

func beat()->Dictionary:return beats[step_] if step_<beats.size() else {}

func begin_beat():
	beat_time=0.
	look_in=0.
	var b=beat()
	if b.is_empty():
		dim_to=1.
		cutting=done
		return
	if b.has("go"):b.go.call()
	if b.has("ask"):
		ask={"q":b.ask[0],"rows":b.ask.slice(1),"left":1.,"secs":b.secs,"on":-1,"shown":0.}
		game.hud.reset_input()
		sounds.tick()
	if b.has("cut"):
		dim_to=1.
		head=b.get("head","")
		head_for=1.7 if head!="" else .5
		cutting=func():
			b.cut.call()
			end_beat()

func end_beat():
	var b=beat()
	if b.has("end"):b.end.call()
	if b.has("say"):talk(b.say[0],b.say[1])
	step_+=1
	begin_beat()

func choose(i:int):
	if ask.is_empty() or i<0 or i>=ask.rows.size() or ask.shown<.6:return
	var b=beat()
	ask={}
	while state.choices.size()<=state.chapter:state.choices.append(0)
	state.choices[state.chapter]=i
	sounds.chosen()
	b.chosen.call(i)
	end_beat()

# Called when `when` seconds have gone.
func later(when:float,what:Callable):after_.append([when,what])

func talk(who:String,lines:Array):
	for t in lines:queue.append([who,t,maxf(READ[1],t.length()*READ[0])])

func air(id:String,who:="once.on_air"):
	tape={"id":id,"t":0.,"who":Tale.say(who)}
	queue=[]
	sounds.speak(id)

func quiet()->bool:return queue.is_empty() and line.is_empty() and tape.is_empty()
func busy()->bool:return not ask.is_empty() or dim>.35 or cutting.is_valid() or ending

func press():
	if busy() or offer.is_empty():return
	var o=offer
	offer={}
	look_in=.35
	if o.get("beat",false):
		end_beat()
		return
	if quiet() or line.get("spot",false):
		queue=[]
		line={}
		talk(o.say[0],o.say[1])
		for q in queue:q.append(true)
	o.seen=true
	if o.has("a"):
		o.a.face=game.walker.hero.p
		if o.a.rest in ["stand","wait","look","guard"]:
			var was=o.a.rest
			o.a.rest="talk" if was!="guard" else "tell"
			later(4.,func():if o.a.rest in ["talk","tell"]:o.a.rest=was)

func find_offer():
	offer={}
	if busy():return
	var p=game.walker.hero.p
	var b=beat()
	if b.has("use") and p.distance_to(b.at)<b.get("reach",AT_HAND):
		offer={"beat":true,"text":b.use[0],"name":b.use[1],"p":b.at}
		return
	var best=AT_HAND
	for s in spots:
		if s.has("a"):
			if s.a.get("gone",false) or s.a.v>2.4 or s.a.rest in ["down","feed"]:continue
			s.p=s.a.p
		var d=s.p.distance_to(p)+(.6 if s.get("seen",false) else 0.)
		if d<best:
			best=d
			offer=s

# Once per physics step, in the place of life.step().
func step(dt:float,move:Vector2,quick:bool):
	var held=busy()
	game.walker.step(dt,game,Vector2.ZERO if held else kept_in(move),quick)
	game.walker.shrug_off(game)

# He does not walk out of the story.
func kept_in(move:Vector2)->Vector2:
	var q=game.walker.hero.p-place.o
	if q.length()<REACH or move==Vector2.ZERO:return move
	var out=q.normalized().rotated(game.walker.YAW)
	var over=move.dot(out)
	if over<=0.:return move
	if warned<=0. and quiet():
		warned=12.
		talk("",[Tale.say("once.far")])
	return move-out*over

# Once per drawn frame.
func draw(dt:float):
	if not on:return
	clock+=dt
	warned-=dt
	title_for-=dt
	head_for-=dt
	var hero=game.walker.hero.p
	if dim!=dim_to:dim=move_toward(dim,dim_to,dt*1.4)
	if dim_to>=1. and dim>=1. and head_for<=0.:
		if cutting.is_valid():
			var what=cutting
			cutting=Callable()
			what.call()
			if not cutting.is_valid() and not ending:dim_to=0.
		elif not ending:dim_to=0.
	if ending:return
	life.surge.step(dt)
	people.hero=hero
	people.step(dt)
	cars.step(dt)
	days.each(dt)
	people.draw()
	life.surge.draw(dt)
	collide(hero)
	speak(dt)
	sounds.tick_all(dt)
	# Nothing goes on while it is dark.
	if dim>.6:return
	for k in range(after_.size()-1,-1,-1):
		after_[k][0]-=dt
	for q in after_.filter(func(e):return e[0]<=0.):
		after_.erase(q)
		q[1].call()
	if not ask.is_empty():
		ask.shown=minf(1.,ask.shown+dt*2.4)
		if ask.shown>=1.:ask.left-=dt/ask.secs
		if ask.left<=0.:choose(beat().get("else",2))
		return
	beat_time+=dt
	look_in-=dt
	if look_in<=0.:
		look_in=.1
		find_offer()
	var b=beat()
	if b.is_empty() or b.has("cut") or b.has("use"):return
	if b.has("near"):
		if hero.distance_to(b.at)<b.near:end_beat()
	elif b.has("until"):
		if b.until.call():end_beat()
	elif b.has("secs") and not b.has("ask") and beat_time>=b.secs:end_beat()

# People, cars and what stands in the street. Whoever has come too close to him already does
# not hold him. He squeezes through a crowd, slowly, so that it never locks him in; a car or a
# table gives no way (WIDTH is what drive/walker.gd, move, keeps clear).
const WIDTH:=.32
const SQUEEZE:=.34
func collide(hero:Vector2):
	var out=[]
	for a in people.all:
		if a.get("gone",false) or a.rest=="down" and a.v<.1:continue
		var d=a.p.distance_to(hero)
		if d<4.:out.append(Vector3(a.p.x,a.p.y,minf(.26,d-SQUEEZE)))
	for q in solids+cars.discs(hero,6.):
		var d=Vector2(q.x,q.y).distance_to(hero)
		if d<q.z+6.:out.append(Vector3(q.x,q.y,minf(q.z,d-WIDTH)))
	game.walker.extra=out.filter(func(q):return q.z>.02)

func speak(dt:float):
	if not tape.is_empty():
		tape.t+=dt
		var marks=Airtime.LINES[tape.id]
		var said=Tale.get_("cast."+tape.id)
		line={}
		for k in range(marks.size()-2,-1,-1):
			if tape.t>=marks[k]:
				line={"who":tape.who,"text":said[k+1],"left":1.,"air":true}
				break
		if tape.t>marks[-1]+.6:
			tape={}
			line={}
		return
	if not line.is_empty():
		line.left-=dt
		if line.left<=0.:line={}
	if line.is_empty() and not queue.is_empty() and dim<.6:
		var q=queue.pop_front()
		line={"who":q[0],"text":q[1],"left":q[2],"spot":q.size()>3}

# --- The street ---------------------------------------------------------------------------

# A place near p where somebody of this size can stand.
func room_for(p:Vector2,r:=.32)->Vector2:
	var near=game.scene.solids_near(p,9.)+solids
	var free_=func(q):
		if L.drive_dist(q)<2.:return false
		for o in near:if q.distance_squared_to(Vector2(o.x,o.y))<(o.z+r)*(o.z+r):return false
		for a in people.all:if a.p.distance_squared_to(q)<.42 and a.way.is_empty():return false
		return true
	if free_.call(p):return p
	for i in range(1,18):
		for k in 16:
			var q=p+Vector2.from_angle(k*TAU/16.+i*.2)*i*.35
			if free_.call(q):return q
	return p

func thing(b,at:Vector2,yaw:float,discs:=[],up:=0.)->MeshInstance3D:
	var node=b.put(props,game.scene.mat)
	node.position=L.xyz(at,up)
	node.rotation.y=-yaw
	for d in discs:
		var q=at+Vector2(d[0],d[1]).rotated(yaw)
		solids.append(Vector3(q.x,q.y,d[2]))
	return node
