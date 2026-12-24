extends Node3D
# Life in the places of world/safe.gd: who lives there, what each does at which hour, the
# gate and who may pass it, the watch on the towers, the fire and the lamps, what they do
# for him and what they hold against him. The people themselves are figures of life/folk.gd
# with the kind "haven"; one place at a time is about, the others are only remembered.
const L=preload("res://world/land.gd")
const Safe=preload("res://world/safe.gd")
const Draw=preload("res://world/haven.gd")
const Batch=preload("res://world/batch.gd")
const Items=preload("res://life/items.gd")
const Errand=preload("res://life/errand.gd")
const Loot=preload("res://life/loot.gd")
const Creed=preload("res://life/creed.gd")
const Tale=preload("res://life/tale.gd")
const Papers=preload("res://life/papers.gd")
const WAKE:=80.
const LEAVE:=125.
# How near a figure is put where its day has it.
const NEAR:=88.
# Who does what, by kind and rank, in the order they come.
const ROLES:={
	"haven":["guard","trade","cook","farm","night","smith","care","tower","wood","farm","elder","night"],
	"post":["guard","night","tower"],"lookout":["tower"],"isle":["trade","fish","cook","farm","night"]}
const JOB:={"guard":"police","tower":"hunter","night":"hunter","cook":"cook","farm":"farmer","smith":"smith","care":"nurse","wood":"lumber","fish":"fisher","elder":"teacher","trade":"motor"}
const TITLE:={"guard":"Nöbetçi","tower":"Gözcü","night":"Gece nöbetçisi","cook":"Aşçı","farm":"Çiftçi","smith":"Demirci","care":"Hemşire","wood":"Oduncu","fish":"Balıkçı","elder":"Yerleşimin büyüğü","trade":"Tüccar"}
# What each has in hand at work, what he does with it, and how long one go lasts.
const WORK:={"farm":["hoe","rake",2.6],"wood":["axe","chop",1.1],"smith":["hammer","tap",1.6],"cook":["","work",3.],"care":["","work",3.],"trade":["","work",3.],"fish":["rod","",9.],"elder":["","",9.],"guard":["bow0","",9.],"tower":["bow0","",9.],"night":["bow0","",9.]}
const WATCHERS:=["guard","tower","night"]
# How far an arrow of the watch is sent, from the ground and from a tower.
const SHOT:=[24.,40.]
# Days they hold a blow against him.
const GRUDGE:=3.
var life
var game
# The place at hand, how it is laid out, and the points people walk through there.
var at={}
var plan={}
var hearth=Vector2.INF
var grid=null
var whole:=false
var drawn_for:=-1
var paused:=0.
var errand:=Errand.new()
# Who is behind a door: number -> true.
var inside={}
var fire=null
# Lamps for drive/lights.gd.
var lit=[]
# The gate: 0 shut, 1 open.
var open:=0.
var want:=false
var knocked:=0.
var leaves=[]
var bars=[]
var look:=0.
var said:=-99.
# What sort of people these are (life/creed.gd), and how long he has been breaking their rule.
var creed:=""
var breaking:=0.

func setup(to):
	life=to
	game=to.game

func _exit_tree():errand.end()

func clear():
	drop()

func drop():
	errand.end()
	if fire!=null:life.fires.remove(fire)
	fire=null
	for n in leaves:n.queue_free()
	leaves=[]
	bars=[]
	for z in life.folk.list.duplicate():
		if z.kind=="haven":life.folk.vanish(z)
	at={}
	creed=""
	plan={}
	grid=null
	whole=false
	drawn_for=-1
	inside={}
	lit=[]
	knocked=0.

# --- What is remembered of a place ------------------------------------------------------

func note(key:="")->Dictionary:
	var k="place "+(key if key!="" else at.get("key",""))
	if not life.folk.met.has(k):life.folk.met[k]={"trust":Creed.CREEDS[creed].trust if creed!="" and k=="place "+at.get("key","") else 0.,"angry":-99.,"meal":-99.,"care":-99.,"came":-99.,"guest":false}
	return life.folk.met[k]

func trust()->float:
	return 0. if at.is_empty() else note().trust

func like(by:float):
	if at.is_empty():return
	var n=note()
	n.trust=snappedf(clampf(n.trust+by,-1.,1.),.01)

func angry()->bool:
	return not at.is_empty() and life.time<note().angry

# He struck one of them: the gate stays shut and the watch shoots.
func struck():
	if at.is_empty():return
	var n=note()
	if life.time>=n.angry:life.say("%s artık sana düşman"%called(),7.)
	n.angry=snappedf(life.time+GRUDGE,.01)
	n.trust=-1.

func called()->String:
	return L.Landmark.called(at)

func dead(i:int)->bool:
	return life.folk.met.get("%s/%d"%[at.key,i],{}).get("dead",false)

func someone(roles:Array)->bool:
	for i in at.get("people",0):if role(i) in roles and not dead(i):return true
	return false

func role(i:int)->String:
	return ROLES[at.kind][i]

# Behind their wall and under their watch: the dead do not come, nobody robs him.
func guarded(p:Vector2)->bool:
	return not at.is_empty() and life.folk.share>0. and not angry() and within(p) and someone(WATCHERS)

func within(p:Vector2,edge:=0.)->bool:
	if at.is_empty():return false
	var q=(p-at.p).rotated(-at.yaw)
	if at.kind=="isle":return L.Landmark.at(p).get("key","")==at.key
	return absf(q.x)<at.half.x-1.6+edge and absf(q.y)<at.half.y-1.6+edge

# --- Coming near ------------------------------------------------------------------------

# Called now and then with the place he is at.
func gather(p:Vector2):
	if not at.is_empty() and at.p.distance_to(p)>LEAVE+at.half.length():drop()
	if at.is_empty():
		var s=near(p)
		if s.is_empty():return
		arrive(s)
	survey()
	if life.folk.share>0.:people(p)
	lights()

func near(p:Vector2)->Dictionary:
	for x in [-1.,1.]:
		for y in [-1.,1.]:
			var had=Safe.known(Safe.cell_of(p+Vector2(x,y)*(WAKE+60.)))
			if had==null:continue
			for s in had:if s.alive and s.p.distance_to(p)<WAKE+s.half.length():return s
	return {}

func arrive(s:Dictionary):
	at=s
	creed=Creed.of(s)
	breaking=0.
	met_at={}
	plan=Draw.lay_out(s)
	hearth=Vector2.INF
	for o in plan.out:if o.kind=="hearth":hearth=o.p
	for i in s.people:
		if duty(i).what in ["sleep","home"]:inside[i]=true
	open=0.
	want=false
	if s.kind=="haven":hang()

# Two leaves of planks on iron hinges, swinging inwards.
func hang():
	var wide=3.3-.26
	for e in [-1.,1.]:
		var b=Batch.new()
		b.chill=L.cold(plan.gate)
		b.tag=Vector2(0.,.15)
		for k in 8:
			b.box(Vector3(-e*(.2+k*wide/8.+.0),1.32,0),Vector3(wide/8.-.02,2.5+.1*(k%2),.08),Color("7a5a3c")*(.86+.05*((k*3)%5)),Basis())
		b.box(Vector3(-e*wide*.5,.62,-.08),Vector3(wide,.18,.07),Color("5f4630"))
		b.box(Vector3(-e*wide*.5,2.1,-.08),Vector3(wide,.18,.07),Color("5f4630"))
		b.box(Vector3(-e*wide*.5,1.36,-.08),Vector3(sqrt(wide*wide+1.48*1.48),.16,.07),Color("5f4630"),Basis(Vector3.BACK,-e*atan2(1.48,wide)))
		b.tag=Vector2(5.,.2)
		for y in [.62,2.1]:b.box(Vector3(-e*.5,y,.055),Vector3(1.,.1,.03),Color("2b2a29"))
		for k in 3:b.box(Vector3(-e*(.7+k*.8),1.36+.3*(k%2),.055),Vector3(.7,.42,.03),Color("6f7a7c")*(.8+.1*k))
		var node=b.put(self,game.scene.mat)
		node.position=L.xyz(plan.gate+Vector2(e*3.04,0.).rotated(at.yaw))
		leaves.append(node)
	swing()

func swing():
	for k in leaves.size():
		var e=-1. if k==0 else 1.
		leaves[k].rotation.y=-at.yaw-e*open*1.5
	bars=[]
	if at.kind=="haven" and open<.55:for k in 8:bars.append(Vector3(0,0,.42)+flat(plan.gate+Vector2(-2.8+k*.8,0.).rotated(at.yaw)))

static func flat(p:Vector2)->Vector3:
	return Vector3(p.x,p.y,0.)

# --- Ways between the houses ------------------------------------------------------------

# A net of metres over the place with what stands there taken out, made beside the game.
func survey():
	var got=errand.take()
	if not got.is_empty() and got[0]==at.key:grid=got[1]
	paused-=.5
	if whole or not errand.idle() or paused>0. or drawn_for==game.scene.version:return
	drawn_for=game.scene.version
	paused=3.
	whole=game.scene.ready_at(at.p,at.half.length()+4.)
	var box=Rect2i(Vector2i((at.p-Vector2.ONE*(at.half.length()+6.)).floor()),Vector2i.ONE*ceili(at.half.length()*2.+12.))
	errand.ask(at.key,net.bind(box,game.scene.solids_near(at.p,at.half.length()+6.)))
	if not Errand.aside:
		got=errand.take()
		if not got.is_empty():grid=got[1]

static func net(box:Rect2i,solids:Array)->AStarGrid2D:
	var g=AStarGrid2D.new()
	g.region=box
	g.cell_size=Vector2.ONE
	g.offset=Vector2(.5,.5)
	g.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	g.update()
	for o in solids:
		var r=o.z+.34
		for x in range(floori(o.x-r),floori(o.x+r)+1):
			for y in range(floori(o.y-r),floori(o.y+r)+1):
				if box.has_point(Vector2i(x,y)) and Vector2(x+.5-o.x,y+.5-o.y).length()<r:g.set_point_solid(Vector2i(x,y))
	return g

func path(from:Vector2,to:Vector2)->Array:
	if grid==null:return [to]
	var a=free_cell(from)
	var b=free_cell(to)
	if a==null or b==null:return [to]
	var out=Array(grid.get_point_path(a,b,true))
	if out.size()>0:out.pop_front()
	# Corners only: straight runs in one stride.
	var k=1
	while k<out.size()-1:
		if (out[k]-out[k-1]).normalized().dot((out[k+1]-out[k]).normalized())>.999:out.remove_at(k)
		else:k+=1
	out.append(to)
	return out

func free_cell(p:Vector2):
	var c=Vector2i(p.floor())
	for r in 5:
		var best=null
		for x in range(-r,r+1):
			for y in range(-r,r+1):
				var q=c+Vector2i(x,y)
				if maxi(absi(x),absi(y))!=r or not grid.region.has_point(q) or grid.is_point_solid(q):continue
				if best==null or (Vector2(q)+Vector2(.5,.5)).distance_to(p)<(Vector2(best)+Vector2(.5,.5)).distance_to(p):best=q
		if best!=null:return best
	return null

# --- The day ----------------------------------------------------------------------------

func home_of(i:int)->Dictionary:
	var h=plan.spots.home
	return h[(i/2)%h.size()] if not h.is_empty() else {"p":at.p,"aim":0.,"high":0.}

func post_of(i:int)->Dictionary:
	var up=plan.spots.watch.filter(func(w):return w.high>1.)
	var low=plan.spots.watch.filter(func(w):return w.high<=1.)
	var job=role(i)
	if job=="guard" and not low.is_empty():return low[0]
	if up.is_empty():return low[0]
	# The second of the night goes to another tower.
	var k=ROLES[at.kind].slice(0,i).count(job)
	return up[k%up.size()]

func pick(what:String,i:int,hour:float)->Dictionary:
	var all=plan.spots[what]
	if all.is_empty():all=plan.spots.stroll
	if all.is_empty():return home_of(i)
	return all[(i*3+int(hour*(1. if what!="stroll" else 2.)))%all.size()]

# What one of them does at this hour, and where: {what, p, aim, high}.
func duty(i:int,time:=-1.)->Dictionary:
	var t=life.time if time<0. else time
	# Nobody keeps the hour to the minute.
	var h=fposmod(game.climate.hour_of(t)-i*.09,24.)
	var job=role(i)
	var out=func(what,q):
		return {"what":what,"p":q.p,"aim":q.aim,"high":q.high}
	if job=="night":
		if h>=20. or h<6.6:return out.call("watch",post_of(i))
		if h>=7.2 and h<14.:return out.call("sleep",home_of(i))
	elif job in ["guard","tower"] and h>=6.6 and h<20.:return out.call("watch",post_of(i))
	if h>=22. or h<6.2:return out.call("sleep",home_of(i))
	# What is done together is done at the same time.
	var own="" if life.fate.gave_up(creed) else Creed.habit(creed,fposmod(game.climate.hour_of(t)-i*.012,24.))
	if own!="":
		var spot=meet(own,i,h)
		if not spot.is_empty():return out.call("home" if own=="home" else "walk",spot)
	# A downpour or a storm sends everybody in who does not keep watch.
	if time<0. and (game.weather.rain>.55 or game.climate.severe>.3):return out.call("home",home_of(i))
	if h<7.4 or h>=12.2 and h<13.1 or h>=18.8:
		var seats=plan.spots.seat
		if i<seats.size():return out.call("sit",seats[(i*3)%seats.size()] if seats.size()%3!=0 else seats[i])
		return out.call("walk",pick("stroll",i,h))
	if job in ["night","guard","tower"]:return out.call("walk",pick("stroll",i,h))
	return out.call("work",pick({"elder":"stroll"}.get(job,job),i,h))

# Where this one stands in the hour that is theirs: {p, aim, high}, {} where there is no room.
var met_at:={}
func meet(where:String,i:int,hour:float)->Dictionary:
	if where=="home":return home_of(i)
	if where in ["care","field","sea"]:
		var what={"care":"care","field":"farm","sea":"fish"}[where]
		return pick(what,i,floorf(hour)) if not plan.spots.get(what,[]).is_empty() else {}
	var key="%s %s %d"%[at.key,where,i]
	if met_at.has(key):return met_at[key]
	var p=Vector2.INF
	var aim=0.
	if where=="gate" and plan.gate!=Vector2.INF:
		# One behind the other, facing the road.
		p=plan.gate+Vector2(1.1,-4.-i*1.05).rotated(at.yaw)
		aim=(plan.gate-p).angle()
	elif where=="hearth" and hearth!=Vector2.INF:
		p=hearth+Vector2((i%4-1.5)*1.1,3.4+(i/4)*1.2).rotated(at.yaw)
		aim=at.yaw-PI*.5
	var out={}
	if p!=Vector2.INF:
		var c=free_cell(p) if grid!=null else null
		var q=Vector2(c)+Vector2(.5,.5) if c!=null else p
		if (c!=null or grid==null) and q.distance_to(p)<2.5 and (grid==null or path(hearth+Vector2(0.,4.),q).size()>1):out={"p":q,"aim":aim,"high":0.}
	if grid!=null:met_at[key]=out
	return out

func people(p:Vector2):
	for i in at.people:
		if inside.has(i):
			var now=duty(i)
			if now.what in ["sleep","home"] or dead(i):continue
			var door=home_of(i)
			if door.p.distance_to(p)>NEAR or not game.scene.ready_at(door.p,3.):continue
			inside.erase(i)
			appear(i,door.p)
			continue
		var key="%s/%d"%[at.key,i]
		if dead(i) or life.folk.list.any(func(z):return z.key==key):continue
		var now=duty(i)
		if now.what in ["sleep","home"]:
			inside[i]=true
			continue
		if now.p.distance_to(p)>NEAR or not game.scene.ready_at(now.p,3.):continue
		var z=appear(i,now.p)
		z.duty=now
		z.yaw=now.aim
		z.aim=now.aim
		if now.high>1.:
			z.up=1.
			z.y=L.y(now.p)+now.high

func appear(i:int,p:Vector2)->Dictionary:
	var z=life.folk.appear(at.key,i,"haven",p,at.p,p,JOB[role(i)])
	z.i=i
	z.role=role(i)
	z.duty={}
	z.path=[]
	z.up=0.
	z.late=0.
	z.tries=0
	z.left=INF
	z.recheck=0.
	z.draw=0.
	z.carry=""
	z.gait=life.folk.dice.randf_range(1.15,1.45)
	return z

# Where he goes next: life/folk.gd asks at every step.
func routine(z:Dictionary,dt:float)->Vector2:
	z.recheck-=dt
	if z.recheck<=0.:
		z.recheck=1.5
		var now=duty(z.i)
		if z.duty.is_empty() or now.what!=z.duty.what or now.p!=z.duty.p:
			z.duty=now
			z.motion.stance=""
			z.motion.warming=0.
			z.motion.fishing=0.
			z.mood="idle"
			z.carry=""
			z.path=path(z.p,foot(now))
			z.late=0.
			z.tries=0
			z.left=INF
	if not z.path.is_empty():
		var to=z.path[0]
		var left=z.p.distance_to(to)
		# Late is who does not come nearer, however long the way is.
		if left<z.left-.1:
			z.left=left
			z.late=0.
		else:z.late+=dt
		if left<(.5 if z.path.size()>1 else .28):
			z.path.pop_front()
			z.late=0.
			z.tries=0
			z.left=INF
		elif z.late>2.5:
			# Caught on a corner: back to the middle of the free metre he stands in, and on
			# from there. Where that does not help, something stands there that did not before.
			z.late=0.
			z.left=INF
			z.tries+=1
			var free_=free_cell(z.p) if grid!=null else null
			if z.tries<4 and free_!=null:
				z.path=path(z.p,foot(z.duty))
				z.path.push_front(Vector2(free_)+Vector2(.5,.5))
			elif z.path.size()>1:z.path.pop_front()
			else:z.path=[]
		return z.path[0] if not z.path.is_empty() else Vector2.INF
	var d=z.duty
	if z.p.distance_to(d.p if z.up>=1. else foot(d))>1.6 and z.recheck<=.1:
		z.path=path(z.p,foot(d))
		return Vector2.INF
	if d.what in ["sleep","home"]:
		inside[z.i]=true
		if z.p.distance_to(life.here())<14.:game.fx.play_sound("wood",.15,1.)
		life.folk.vanish(z)
		return Vector2.INF
	if life.here().distance_to(z.p)>4.5 or z.motion.stance!="":z.aim=d.aim
	if d.what=="sit":
		z.mood="sit"
		z.motion.stance="sit"
		z.motion.warming=1. if fire!=null and (z.i+int(life.time*40.))%3==0 else 0.
	elif d.what in ["work","watch"]:
		var w=WORK[z.role]
		z.carry=w[0]
		if z.role=="fish":z.motion.fishing=1.
		if z.motion.left<=0. and w[1]!="" and life.folk.dice.randf()<dt*1.6:
			z.motion.act(w[1],w[2])
			var far=1.-smoothstep(5.,42.,z.p.distance_to(life.here()))
			if far>0. and z.role in ["smith","wood"]:game.fx.play_sound("knap" if z.role=="smith" else "chop0",.4*far,1.25 if z.role=="smith" else 1.)
	return Vector2.INF

# Where one stands before he climbs.
func foot(d:Dictionary)->Vector2:
	return d.p+Vector2(0.,2.).rotated(at.yaw) if d.high>1. else d.p

# What goes before the day: up and down the ladder, the watch. True: nothing else this step.
func act(z:Dictionary,dt:float,p:Vector2)->bool:
	if not z.has("i") or at.is_empty():return false
	var d=z.duty
	var up=not d.is_empty() and d.high>1. and z.path.is_empty()
	if z.up>0. or up and z.p.distance_to(foot(d))<.6:
		var tower=d.p if up else z.get("tower",z.p)
		z.tower=tower
		var base=tower+Vector2(0.,2.).rotated(at.yaw)
		z.motion.rung=-1.
		if z.up>=1. and up:
			if watch(z,dt,p):return true
			routine(z,dt)
			still(z,dt)
			return true
		z.up=clampf(z.up+(dt if up else -dt)/4.5,0.,1.)
		# Up the ladder first, then over the edge.
		z.p=base.lerp(tower+Vector2(0.,.95).rotated(at.yaw),minf(1.,z.up*1.2)) if z.up<.83 else tower.lerp(tower+Vector2(0.,.95).rotated(at.yaw),(1.-z.up)/.17)
		z.y=L.y(tower)+5.68*minf(1.,z.up/.83)
		z.aim=at.yaw
		z.carry=""
		z.motion.rung=5.*z.up/.83 if z.up<.83 else -1.
		still(z,dt)
		if z.up<=0.:
			z.motion.rung=-1.
			z.y_at=Vector2.INF
			z.recheck=0.
			z.duty={}
		return true
	if z.role in WATCHERS and z.mood in ["idle","walk","sit","fight"] and watch(z,dt,p):return true
	return false

func still(z:Dictionary,dt:float):
	z.pace=0.
	z.motion.speed=0.
	z.yaw=lerp_angle(z.yaw,z.aim,1.-exp(-dt*7.))

# --- The watch --------------------------------------------------------------------------

func watch(z:Dictionary,dt:float,p:Vector2)->bool:
	var high=z.up>=1.
	var far=SHOT[1] if high else SHOT[0]
	z.spy=z.get("spy",0.)-dt
	if z.spy<=0.:
		z.spy=.5
		z.mark=null
		z.at_him=false
		if angry() and life.over=="" and not life.house.inside and life.folk.sees_him(z,p,z.p.distance_to(p)*.7) and z.p.distance_to(p)<far:z.at_him=true
		else:
			var least=far
			for q in life.undead.list:
				if q.floor>=0 or q.mood=="dead":continue
				var gap=q.p.distance_to(z.p)
				if gap<least and gap>1.8 and (high or life.undead.clear_between(z.p,q.p,-1)):
					least=gap
					z.mark=q
	if z.mark==null and not z.get("at_him",false):
		z.draw=0.
		z.motion.aim=0.
		z.shoots=false
		return false
	if z.mark!=null and (z.mark.mood=="dead" or not z.mark in life.undead.list):
		z.mark=null
		return false
	var to:Vector2=p if z.mark==null else z.mark.p
	z.motion.stance=""
	z.aim=Vector2.UP.angle_to(to-z.p)
	z.shoots=true
	z.motion.arm="bow"
	z.motion.aim=1.
	if z.rest<=0.:z.draw=minf(1.,z.draw+dt/1.3)
	z.motion.pull=z.draw
	z.carry="bow%d"%roundi(z.draw*3.)
	still(z,dt)
	if z.draw>=1.:
		z.draw=0.
		z.rest=life.folk.dice.randf_range(.5,1.4)
		z.motion.act("loose",.35)
		send(z,to)
	return true

func send(z:Dictionary,to:Vector2):
	var dice=life.folk.dice
	var from=Vector3(z.p.x,z.y+1.42,z.p.y)
	var v=38.
	var gap=z.p.distance_to(to)
	var t=gap/v
	if z.mark!=null:to+=Vector2.UP.rotated(z.mark.yaw)*z.mark.pace*t*dice.randf_range(.5,1.1)
	var aim=(to-z.p).normalized().rotated(dice.randfn(0.,.024))
	var high=(L.y(to)+1.25-from.y)/maxf(.05,t)+4.9*t
	life.hunt.flying.append({"p":from,"v":Vector3(aim.x*v,high,aim.y*v),"id":"arrow","harm":.8,"item":Items.make("arrow",1),"age":0.,"by":z,"solids":life.hunt.in_way(z.p,aim,gap+8.) if z.up<1. else []})
	game.fx.play_sound("bow",.45*(1.-smoothstep(8.,60.,z.p.distance_to(life.here()))),1.)
	if z.get("at_him",false) and dice.randf()<.5*(1.-smoothstep(8.,40.,gap))*(.5 if game.walker.going>2. else 1.):life.folk.strike_him(z,"arrow",.7)

# --- Gate, fire, lamps ------------------------------------------------------------------

func step(dt:float):
	if at.is_empty():return
	knocked=maxf(0.,knocked-dt)
	rule(dt)
	look-=dt
	if look<=0.:
		look=.4
		mind(life.here())
	var was=open
	open=move_toward(open,1. if want else 0.,dt/1.5)
	if open!=was:
		if was==0. or was==1.:game.fx.play_sound("wood",.5*(1.-smoothstep(6.,50.,plan.gate.distance_to(life.here()))),.62)
		var shut=was<.55
		swing()
		if shut!=(open<.55):life.folk.version+=1

func night()->bool:
	var h=game.climate.hour_of(life.time)
	return h>=20.5 or h<6.

func mind(p:Vector2):
	if at.kind!="haven":
		welcome(p)
		return
	var d=p.distance_to(plan.gate)
	var home=within(p,.4)
	want=false
	if life.folk.share<=0. or not someone(WATCHERS):want=true
	elif home:want=d<6.5
	elif angry():pass
	elif knocked>0.:want=true
	elif barred():pass
	elif not night():want=d<15. and trust()>-.3
	# Never on somebody's head.
	if not want and open>0. and (d<3.8 or life.folk.list.any(func(z):return z.p.distance_to(plan.gate)<2.6)):want=true
	welcome(p)

func welcome(p:Vector2):
	var d=p.distance_to(plan.gate if plan.gate!=Vector2.INF else at.p)
	if d<30. and life.folk.share>0.:life.fate.arrive(note(),creed)
	if life.folk.share<=0. or life.time-said<.02:return
	if within(p):
		var n=note()
		if life.time-n.came>.6 and someone(ROLES[at.kind]):
			said=life.time
			var first=n.came<0.
			life.deeds.win("haven")
			n.came=snappedf(life.time,.01)
			if first and not angry():
				life.mind.lift(.15)
				life.say({"haven":"%s: burada insanlar yaşıyor","isle":"%s: denizin ortasında bir yurt","post":"%s: yolu hâlâ tutuyorlar","lookout":"%s: yukarıda biri var"}[at.kind]%called(),7.)
				if creed!="" and Creed.word(creed,2)!="":life.say(Tale.say("creed.first",[Creed.word(creed,0),Creed.word(creed,2)]),9.)
		return
	if d>13. or at.kind!="haven":return
	var g=guard()
	if g.is_empty():return
	if angry():life.folk.say(g,"Bir adım daha atma, vururuz!",4.)
	elif trust()<=-.3:life.folk.say(g,"Seni içeri almayız. Yoluna git.",4.)
	elif night() and knocked<=0.:life.folk.say(g,"Gece kapı kapalı. Kimsen kapıya vur.",4.)
	elif note().came<0. or barred():life.folk.say(g,Creed.word(creed,1),6.)
	else:return
	said=life.time

func guard()->Dictionary:
	var best={}
	for z in life.folk.list:
		if z.has("role") and z.role in WATCHERS and (best.is_empty() or z.p.distance_to(plan.gate)<best.p.distance_to(plan.gate)):best=z
	return best

func offers(p:Vector2)->Array:
	if at.is_empty() or at.kind!="haven" or want or open>.3 or life.folk.share<=0.:return []
	if p.distance_to(plan.gate)<3.4 and not within(p,.2):
		if barred() and not angry():
			var q=price(Creed.GIFT)
			return [life.offer("knock",Tale.say("creed.leave") if not q.is_empty() else "KAPIYA VUR",called() if q.is_empty() else words(q))]
		return [life.offer("knock","KAPIYA VUR",called())]
	return []

func knock():
	game.fx.play_sound("knap",.6,.7)
	life.sound(life.here(),12.)
	var g=guard()
	var talk=func(t):
		if g.is_empty():life.say(t)
		else:life.folk.say(g,t,5.)
	said=life.time
	if angry():talk.call("Defol! Yoksa vururuz!")
	elif trust()<=-.3:talk.call("Bu kapı sana kapalı. Güvenimizi kaybettin.")
	elif life.undead.list.any(func(z):return z.heat>0. and z.p.distance_to(life.here())<14.):talk.call("Peşinde ölüler var! Önce onları indirelim.")
	elif barred():
		var q=price(Creed.GIFT)
		if q.is_empty():talk.call(Creed.word(creed,1))
		else:
			Items.take(life.bag,q[0].id,q[1])
			note().gift=true
			like(.12)
			knocked=16.
			life.unsaved=life.SAVE_EVERY
			talk.call(Tale.say("creed.left"))
	else:
		knocked=16.
		talk.call("Çabuk gir, kapıyı kapatıyorum.")

func lights():
	var h=game.climate.hour_of(life.time)
	var here=life.folk.share>0. and someone(ROLES[at.kind])
	var burn=here and hearth!=Vector2.INF and (h>17.4 and h<23. or h>6.1 and h<8. or h>11.4 and h<13.4) and not (game.weather.rain>.55 or game.climate.severe>.3)
	if burn and fire==null and game.scene.ready_at(hearth,2.):
		fire=life.fires.start(hearth,4.)
		fire.camp=true
		fire.heat=.8
		life.folk.version+=1
	elif not burn and fire!=null:
		life.fires.remove(fire)
		fire=null
		life.folk.version+=1
	if fire!=null:fire.wood=maxf(fire.wood,3.)
	lit=[]
	if not here or game.lights.dark<.3:return
	for l in plan.lamps:lit.append([l[0],Vector2(.95,l[1])])
	# A lamp by the door as long as somebody in there is up.
	if h<22.6 and h>16.:
		for k in plan.spots.home.size():if k*2<at.people:lit.append([plan.spots.home[k].p,Vector2(.7,2.3)])

func discs()->Array:
	return bars

# --- What is theirs ---------------------------------------------------------------------

# Whether the people of this house have bolted it: they sleep behind the door.
func bolted(p:Vector2)->bool:
	if at.is_empty() or life.folk.share<=0.:return false
	for i in inside:
		if not dead(i) and home_of(i).p.distance_to(p)<2.8:return true
	return false

# He went through what belongs to them.
func took(p:Vector2,things:Array):
	if at.is_empty() or things.is_empty() or life.folk.share<=0. or life.creative.unseen() or not L.Landmark.held(p):return
	var seen=null
	for z in life.folk.list:
		if z.kind=="haven" and z.p.distance_to(p)<11. and z.motion.stance!="lie":seen=z
	if seen!=null:
		like(-.22)
		life.folk.like(seen,-.2)
		life.folk.say(seen,"Hey! O eşyalar bizim!",4.)
		life.say("Gördüler: %s sana daha az güveniyor"%called(),6.)
	else:
		like(-.06)
		life.say("Bunlar burada yaşayanların. Kimse görmedi, ama fark edecekler",6.)

# --- What they do for him ---------------------------------------------------------------

# The least he can pay so much with, out of what is not a tool, a weapon or worn: [thing, how many].
func price(worth:float)->Array:
	if creed!="":worth*=Creed.CREEDS[creed].price*life.fate.price(creed)
	var best=[]
	var least=INF
	for i in life.bag:
		var d=Items.DEF[i.id]
		if d.has("slot") or d.has("tool") or d.has("bulky") or i.has("load"):continue
		var v=life.folk.value(i,life.time)
		if v<.25:continue
		var n=ceili(worth/v)
		if n>i.n or n*v>worth*3.:continue
		if n*v<least:
			least=n*v
			best=[i,n]
	return best

func pay(q:Array,to:Dictionary):
	Items.put(life.folk.memory(to).goods,life.folk.cut(life.bag,q[0],q[1]))
	life.unsaved=life.SAVE_EVERY

static func words(q:Array)->String:
	return "Karşılığı: %d %s"%[q[1],Items.DEF[q[0].id].name.to_lower()] if not q.is_empty() else "Verecek bir şeyin yok"

const COST:={"treat":16.,"supper":7.,"repair":14.}

# Worn tools, the worst first.
func worn():
	var best=null
	for i in life.bag:
		var d=Items.DEF[i.id]
		if not d.has("uses") or not (d.has("tool") or d.has("harm")) or not i.has("left") or i.left>=d.uses*.85:continue
		if best==null or i.left/float(d.uses)<best.left/float(Items.DEF[best.id].uses):best=i
	return best

func hurt()->bool:
	return life.body.wounds.any(func(w):return life.body.open(w) and (w.band!=1 or w.dirt>.05 or w.pus>.05) or w.kind=="sprain" and w.at.begins_with("leg") and not w.get("splint",false))

# Rows for life/talk.gd: [what, words, second line, whether it can be done].
func services(z:Dictionary)->Array:
	var out=[]
	var n=note()
	if z.role=="care":
		var free_=creed=="ward" or n.trust>.35 and life.time-n.care>2.
		var q=price(COST.treat)
		out.append(["treat","YARALARINA BAKTIR","Yaran yok" if not hurt() else ((Tale.say("talk.nurse") if creed=="ward" else "Dost sayılırsın, bedava") if free_ else words(q)),hurt() and (free_ or not q.is_empty())])
	if z.role=="cook":
		var free_=eats(n)
		var q=price(COST.supper)
		# Where who works eats, nothing else buys a bowl.
		if creed=="field" and not free_:out.append(["supper","SICAK YEMEK",Tale.say("talk.toil") if life.time-n.get("toil",-99.)>1. else "Bugünlük yedin",false])
		else:out.append(["supper","SICAK YEMEK",Tale.say("talk.table") if free_ else words(q),free_ or not q.is_empty()])
	if z.role in ["smith","trade"]:
		var i=worn()
		var q=price(COST.repair)
		out.append(["repair","ALET ONART","Yıpranmış aletin yok" if i==null else "%s. %s"%[Items.DEF[i.id].name,words(q)],i!=null and not q.is_empty()])
	if z.role in ["farm","wood","fish","elder","cook","smith"]:
		var busy=life.time-n.get("toil",-99.)<.4
		out.append(["toil","ÇALIŞARAK YARDIM ET","Bugünlük iş bitti" if busy else "Bir saat, karşılığı yemek ve güven",not busy])
	if at.kind in ["haven","isle"] and z.role in ["guard","night","tower","elder","trade"] and plan.spots.home.size()*2>at.people+1:
		out.append(["guest","YATACAK YER","Boş evi biliyorsun" if n.guest else ("Önce biraz tanışalım" if n.trust<.05 else "Boş bir ev var"),n.trust>=.05 and not n.guest])
	return out

# Whether there is a bowl for him that costs nothing.
func eats(n:Dictionary)->bool:
	if life.time-n.meal<=.7:return false
	return n.trust>.35 or creed=="wait" and n.trust>-.3 or creed=="field" and life.time-n.get("toil",-99.)<1.

# --- What sort of people they are ---------------------------------------------------------

# Nobody comes in here with empty hands, the first time.
func barred()->bool:
	return creed=="shut" and not note().get("gift",false) and trust()<.3 and someone(WATCHERS)

# With an open wound one goes to the nurse first.
func unseen_wound(z:Dictionary)->bool:
	return creed=="ward" and z.get("role","")!="care" and hurt() and someone(["care"])

# Their rule, broken before their eyes: a warning, then it costs.
func rule(dt:float):
	if creed=="" or angry() or life.creative.on or life.folk.share<=0. or not within(life.here()) or not someone(WATCHERS+["trade","elder"]):
		breaking=0.
		return
	var what=Creed.CREEDS[creed].rule
	var h=game.climate.hour_of(life.time)
	var bad=what=="guns" and life.fight.held or what=="light" and (h>=22. or h<5.5) and (life.flare>0. or game.has_lamp() and game.lights.torch)
	if not bad:
		breaking=maxf(0.,breaking-dt*.25)
		return
	if breaking==0.:
		var z=nearest_awake()
		if z.is_empty():return
		life.folk.say(z,Tale.say("creed."+what),4.)
	breaking+=dt
	if breaking>5.:
		breaking=-30.
		like(-.14)
		life.say(Tale.say("creed.broke",[Creed.word(creed,0),Creed.word(creed,2).to_lower()]),7.)

func nearest_awake()->Dictionary:
	var best={}
	var p=life.here()
	for z in life.folk.list:
		if z.has("role") and z.p.distance_to(p)<26. and z.motion.stance!="lie" and (best.is_empty() or z.p.distance_to(p)<best.p.distance_to(p)):best=z
	return best

# --- What they tell -----------------------------------------------------------------------

# [what, words, second line, whether it can be done], [] where there is nothing to tell.
func past()->Array:
	if creed=="":return []
	if life.fate.news(note(),creed):return ["past",Tale.say("fate.news"),Tale.say("fate.news.sub"),true]
	var n=note().get("told",0)
	if n>=5:return ["past",Tale.say("talk.air"),Tale.say("talk.past.done"),false]
	# What they make of the two voices, once he has heard both.
	if n==4:
		var both=life.saga.heard("first") and life.saga.heard("second")
		return ["past",Tale.say("talk.air") if both else Tale.say("talk.past"),Tale.say("talk.air.ask") if both else Tale.say("talk.past.done"),both]
	var ok=trust()>=Creed.STEPS[n]
	return ["past",Tale.say("talk.past"),Tale.say("talk.past.next",[n+1]) if ok else Tale.say("talk.past.shy"),ok]

# The next thing they tell. It goes into his papers, and with the last comes a sheet they kept.
func tell(z:Dictionary)->String:
	var n=note()
	if life.fate.news(n,creed):return life.fate.tell(n,creed)
	var k=n.get("told",0)
	n.told=k+1
	var with={"town":called(),"mhz":unheard()}
	var about="told.%s.%d"%[creed,k]
	life.papers.note({"about":about,"with":with})
	life.folk.like(z,.05)
	life.mind.bored=maxf(0.,life.mind.bored-.1)
	life.unsaved=life.SAVE_EVERY
	if k==3 and not life.creative.on:
		var id=life.papers.any_secret()
		if id!="":life.leave_or_gain(Papers.paper("doc."+id,life.papers.names(L.nearest_node(at.p),at.p)))
	return Tale.leaf(about,with)[1]

# A place on the dial he has not been to yet.
func unheard()->String:
	for s in life.saga.STATIONS:
		if s.ids.is_empty() or s.has("after") or s.has("place") or s.get("gear",0.)>.12:continue
		if s.ids.any(func(id):return not id in ["weather","reed"] and not life.saga.heard(id)):return life.saga.written(s.mhz)
	return life.saga.written(4.625)

func serve(what:String,z:Dictionary)->String:
	var n=note()
	match what:
		"treat":
			if creed=="ward" or n.trust>.35 and life.time-n.care>2.:n.care=snappedf(life.time,.01)
			else:pay(price(COST.treat),z)
			for k in life.body.wounds.size():
				var w=life.body.wounds[k]
				if w.kind=="sprain":life.body.treat(k,"splint")
				elif life.body.open(w):
					life.body.disinfect(k)
					life.body.treat(k,"poultice",.6)
					life.body.wrap(k)
			game.fx.play_sound("rustle",.4,1.3)
			return "Dikişe gerek yok. Temizledim, sardım. İki gün ıslatma."
		"supper":
			if eats(n):n.meal=snappedf(life.time,.01)
			else:pay(price(COST.supper),z)
			var bowl=Items.make("stew",1,{"born":snappedf(life.time,.01)})
			life.body.eat(bowl,life.time)
			life.mind.ate(bowl)
			life.mind.lift(.06)
			game.fx.play_sound("bite",.35)
			return "Otur, soğutma. Bugün etli türlü var."
		"repair":
			var i=worn()
			pay(price(COST.repair),z)
			i.left=Items.DEF[i.id].uses
			game.fx.play_sound("knap",.5,1.2)
			return "%s yeni gibi oldu. Biraz da yağla bunu."%Items.DEF[i.id].name
		"guest":
			n.guest=true
			var bed=plan.spots.home[-1]
			life.folk.known.append(["home",bed.p,"Konuk evi"])
			return "Şu yandaki ev boş: %s. Haritana işaretledim, istediğin kadar kal."%life.folk.way(bed.p)
	return ""

# An hour of their work done with them.
func toiled(z:Dictionary):
	if at.is_empty():return
	note().toil=snappedf(life.time,.01)
	like(.09)
	life.folk.like(z,.08)
	var id=life.folk.trade_of(z)
	if id!="":life.skills.practise(id,.8)
	life.mind.lift(.05)
	var got=Items.make({"farm":"drybean","fish":"jerky","wood":"beans"}.get(z.role,"beans"),2 if z.role=="farm" else 1,{"born":snappedf(life.time,.01)} if Items.DEF[{"farm":"drybean","fish":"jerky"}.get(z.role,"beans")].has("days") else {})
	life.leave_or_gain(got)
	life.say("%s: eline sağlık. Verdikleri: %s"%[z.who.name,Items.label(got).to_lower()],6.)

# Places of this kind somebody may tell him of: [kind, place, word, what is said].
func rumours(p:Vector2)->Array:
	var out=[]
	var c=Safe.cell_of(p)
	for x in range(-2,3):
		for y in range(-2,3):
			var had=Safe.known(c+Vector2i(x,y))
			if had==null:continue
			for s in had:
				if s.p.distance_to(p)<200. or s.kind=="lookout":continue
				var name=L.Landmark.called(s)
				var gate=s.p+Vector2(0.,s.half.y+3.).rotated(s.yaw)
				var way=life.folk.way(s.p)
				if s.kind=="post":out.append(["folk" if s.alive else "danger",gate,name,("Yolda bir kontrol noktası var, hâlâ tutuyorlar: %s."if s.alive else "Yoldaki kontrol noktası düşmüş: %s. Dikkatli geç.")%way])
				elif s.alive:out.append(["haven",gate,name,"%s diye bir yer var, duvarların ardında insanlar yaşıyormuş: %s."%[name,way]])
				else:out.append(["danger",gate,name,"%s artık susmuş: %s. Ölüler dolaşıyor diyorlar."%[name,way]])
	return out
