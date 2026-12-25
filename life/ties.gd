extends RefCounted
# Who takes notice of whom among the animals and the dead: the dead go after what is slow
# and feed on what lies there, game keeps away from them, a boar or a bear knocks them
# over, wolves hunt game. And how animals come at a house: round to the open door, over a
# low fence, through a window, or scratching and heaving at what is shut.
const L=preload("res://world/land.gd")
const Beasts=preload("res://life/beasts.gd")
const Plans=preload("res://world/plans.gd")
const Builds=preload("res://life/builds.gd")
const Loot=preload("res://life/loot.gd")
const Items=preload("res://life/items.gd")
# From how far each kind keeps away from one of the dead.
const SHUNS:={Beasts.DEER:24.,Beasts.RABBIT:11.,Beasts.BOAR:9.,Beasts.WOLF:12.,Beasts.PARTRIDGE:9.,Beasts.DUCK:12.,Beasts.SHEEP:11.,Beasts.HEN:6.,Beasts.BEAR:8.,Beasts.FOX:12.,Beasts.DOG:9.,Beasts.CAT:7.,Beasts.GOAT:11.,Beasts.COW:8.}
# What a blow of each is worth against a door or a wall, in blows of one of the dead, and
# how many before it gives up.
const CLAWS:={Beasts.WOLF:[.35,11],Beasts.BOAR:[2.5,9],Beasts.BEAR:[4.5,34]}
# From how far a carcass is smelt.
const SMELT:=45.
# Share of animals that hole up in houses; the checks of other things turn it off.
static var share:=1.

var life
var game
var wild
# Somebody on four legs needs the ways of life/undead.gd worked out: around him, and indoors.
var tracking:=false
var indoors_:=false
# One of them wants out of the house, by an opening that is open.
var leaving:=false
# Houses looked at for a den.
var dens={}
var said={}
var sniff:=0.

func setup(to,herds):
	life=to
	game=to.game
	wild=herds

func clear():
	dens={}
	said={}
	tracking=false
	indoors_=false
	leaving=false

# Told once in a while, not every time.
func tell(what:String,text:String,every:=120.):
	if said.get(what,-1e9)>wild.clock-every:return
	said[what]=wild.clock
	life.say(text,6.)

# --- The dead and the animals -----------------------------------------------------------

# The nearest of the dead that this one would rather not meet.
func dread(a:Dictionary):
	var far=SHUNS[a.kind]*lerpf(.65,1.,wild.light_on())
	var best=null
	for z in life.undead.list:
		if z.floor!=a.get("floor",-1) or z.mood=="down" and a.kind in [Beasts.BOAR,Beasts.BEAR]:continue
		var d=z.p.distance_to(a.p)
		if d<far:
			far=d
			best=z
	return best

# A wolf or a bear close to game.
func hunter(a:Dictionary):
	if a.kind in [Beasts.WOLF,Beasts.BEAR,Beasts.BOAR]:return null
	var far=30. if a.kind==Beasts.DEER else 15.
	var best=null
	for h in wild.herds.values():
		if h.kind!=Beasts.WOLF and h.kind!=Beasts.BEAR and not (h.kind==Beasts.FOX and a.kind in [Beasts.RABBIT,Beasts.HEN,Beasts.PARTRIDGE,Beasts.DUCK]):continue
		for w in h.list:
			var d=w.p.distance_to(a.p)
			if d<far:
				far=d
				best=w
	return best

# What an animal does about others than him. True when that is all it thinks of now.
func mind(h:Dictionary,a:Dictionary,p:Vector2)->bool:
	if a.mood in ["hunt","eat","claw"]:return true
	if a.mood=="flee" and a.get("off")!=null:
		var d=a.p.distance_to(a.off)
		if d<SHUNS[a.kind]*1.8 and a.wait>-8.:return true
		a.off=null
		a.mood="alert"
		a.fear=.2
		a.wait=1.5
		return true
	var foe=dread(a)
	if foe!=null and a.kind in [Beasts.BOAR,Beasts.BEAR] and a.size>.8 and a.p.distance_to(foe.p)<(4.5 if a.kind==Beasts.BOAR else 7.):
		a.foe=foe
		a.mood="charge"
		a.wait=4.
		return true
	if foe==null:foe=hunter(a)
	if foe==null:return false
	if a.mood!="flee":wild.alarm(h,a,foe.p,true)
	a.off=foe.p
	return true

# Something slow enough for one of the dead to go after.
func prey(z:Dictionary,reach:=13.):
	var best=null
	var fast=4. if z.kind==2 else 2.
	for l in wild.herds.values().map(func(h):return h.list)+[life.stock.list]:
		for a in l:
			if a.air>.3 or a.get("hidden",false) or a.get("floor",-1)!=z.floor or a.kind==Beasts.BEAR:continue
			var d=a.p.distance_to(z.p)
			if d>=reach or a.speed>fast and d>5.:continue
			# Behind its back only what is very near.
			if d>4. and absf(angle_difference(z.yaw,Vector2.UP.angle_to(a.p-z.p)))>1.5:continue
			reach=d
			best=a
	return best

func herd_of(a:Dictionary):
	for h in wild.herds.values():
		for b in h.list:
			if is_same(a,b):return h
	return null

# Bitten by one of the dead or by a wolf. Small ones die of it at once.
func mauled(a:Dictionary,harm:float,by:String,from:=Vector2.INF):
	if a.get("gone",false):return
	var w=Beasts.WHAT[a.kind]
	a.hp-=harm
	a.gore=minf(1.,maxf(a.gore,.4)+.2)
	a.speed*=.4
	wild.spill(a.p,.9)
	var near=1.-smoothstep(6.,45.,a.p.distance_to(life.here()))
	game.fx.play_sound("bite",.35*near,.8)
	if a.kind in [Beasts.SHEEP,Beasts.GOAT]:game.fx.play_sound("bleat",.45*near,1.2)
	elif a.kind==Beasts.COW:game.fx.play_sound("moo",.5*near,1.15)
	elif a.kind==Beasts.DOG:game.fx.play_sound("bark",.5*near,1.3)
	elif a.kind==Beasts.HEN:game.fx.play_sound("cluck",.45*near,1.3)
	if a.hp>0. and w.kg>6.:
		if not a.has("tame"):a.bleed=maxf(a.bleed,.02)
		wild.flinch(a,harm*1.2,a.p-from if from!=Vector2.INF else Vector2.from_angle(wild.luck.randf()*TAU))
		return
	a.gone=true
	if a.has("tame"):
		life.stock.lose(a,"%s %s"%[life.stock.title(a,true),by],true)
		return
	var h=herd_of(a)
	if h==null:return
	wild.fell(h,a)

# --- What lies there --------------------------------------------------------------------

func fresh(c:Dictionary)->bool:
	return c.get("eaten",0.)<1. and life.time-c.day<2.5

func carcass(p:Vector2,reach:float):
	var best=null
	for c in wild.dead:
		var d=c.p.distance_to(p)
		if d<reach and fresh(c):
			reach=d
			best=c
	return best

# One mouth for so many seconds. What is small is gone, of the rest the bones stay.
func eat(c:Dictionary,dt:float):
	var kg=Beasts.WHAT[c.kind].kg*c.size
	c.eaten=minf(1.,c.get("eaten",0.)+dt*.45/maxf(6.,kg))
	if c.eaten>=1. and kg<6.:wild.dead.erase(c)

# --- Wolves after game ------------------------------------------------------------------

# True while the pack has something else in mind than him.
func pack(h:Dictionary,p:Vector2,dt:float)->bool:
	if h.scared or h.bold>0. and not h.has("meal"):return false
	if h.has("meal"):
		var c=h.meal
		var close=h.list.any(func(a):return a.p.distance_to(p)<11.)
		if close and life.over=="" and not life.hidden():
			# Nobody takes it from them for nothing.
			h.erase("meal")
			for a in h.list:a.mood="alert"
			h.bold=.7 if game.lights.dark>.4 else 0.
			game.fx.play_sound("growl",.6)
			if h.bold==0.:wild.alarm(h,h.list[0],p)
			return true
		if not wild.dead.has(c) or not fresh(c):
			h.erase("meal")
			h.fed=life.time
			for a in h.list:a.mood="calm"
			return true
		for i in h.list.size():
			var a=h.list[i]
			if a.mood=="flee":continue
			a.mood="eat"
			a.goal=c.p+Vector2.from_angle(i*TAU/h.list.size()+.7)*(.45+Beasts.WHAT[c.kind].body.x*.7)
			if a.p.distance_to(c.p)<2.:eat(c,dt*2.2)
		return true
	if h.has("after"):
		var q=h.after
		var d=1e9
		for a in h.list:d=minf(d,a.p.distance_to(q.p))
		h.spent=h.get("spent",0.)+dt
		if q.get("gone",false) or d>75. or h.spent>32. or q.air>1.:
			h.erase("after")
			h.spent=0.
			h.rest=wild.clock+40.
			for a in h.list:
				if a.mood=="hunt":a.mood="calm"
			var c=carcass(q.p,4.)
			if c!=null and q.get("gone",false):h.meal=c
			return true
		for a in h.list:
			if a.mood!="flee":a.mood="hunt"
		return true
	if wild.clock<h.get("rest",0.) or life.time-h.get("fed",-9.)<.6:return false
	h.rest=wild.clock+1.5
	if not Beasts.awake(Beasts.WOLF,fposmod(life.time,1.)*24.):return false
	var from=h.list[0].p
	var c=carcass(from,SMELT)
	if c!=null and c.p.distance_to(p)>14.:
		h.meal=c
		return true
	var least=55.
	for l in wild.herds.values().map(func(o):return o.list)+[life.stock.list]:
		for a in l:
			if a.kind in [Beasts.WOLF,Beasts.BOAR,Beasts.BEAR] or a.get("hidden",false) or a.air>.3:continue
			# A closed fence keeps them from the flock.
			if a.has("tame") and (a.led or a.yard.get("shut",false)):continue
			var d=a.p.distance_to(from)
			if d<least and a.p.distance_to(p)>9.:
				least=d
				h.after=a
	if h.has("after"):
		h.spent=0.
		if from.distance_to(p)<70.:game.fx.play_sound("howl",.4,1.05)
		wild.howls(h)
	return h.has("after")

# --- A bear -----------------------------------------------------------------------------

func bear(h:Dictionary,p:Vector2,dt:float):
	if h.scared or h.list.is_empty():return
	var a=h.list[0]
	if a.mood in ["charge","bite","claw","flee"]:return
	var d=a.p.distance_to(p)
	if h.has("meal"):
		var c=h.meal
		if not wild.dead.has(c) or not fresh(c):
			h.erase("meal")
			a.mood="calm"
			return
		if d<8. and not life.hidden():
			h.erase("meal")
			a.mood="charge"
			a.wait=5.
			if d>3.5:wild.deed(a,"act",1.5)
			game.fx.play_sound("growl",.9,.55)
			return
		a.mood="eat"
		a.goal=c.p+Vector2.from_angle(a.phase*.1)*(.6+Beasts.WHAT[c.kind].body.x*.7)
		if a.p.distance_to(c.p)<2.4:eat(c,dt*5.)
		return
	if h.has("rack"):
		# Straight to the meat that hangs there.
		var r=h.rack
		if not life.larder.racks.has(r) or r.things.is_empty() or d<7.:
			h.erase("rack")
			a.mood="calm"
			return
		a.mood="eat"
		a.goal=r.p+(a.p-r.p).normalized()*1.2
		if a.p.distance_to(r.p)<1.9:
			h.spent=h.get("spent",0.)+dt
			if h.spent>5.:
				h.spent=0.
				r.things.pop_back()
				life.larder.show_all()
				tell("rack","Ayı kurutma sehpasındaki eti yiyor!")
		return
	if wild.clock<h.get("rest",0.):return
	h.rest=wild.clock+2.
	if not Beasts.awake(Beasts.BEAR,fposmod(life.time,1.)*24.):return
	var c=carcass(a.p,SMELT)
	if c!=null and c.p.distance_to(p)>9.:
		h.meal=c
		return
	for r in life.larder.racks:
		if not r.things.is_empty() and r.p.distance_to(a.p)<60. and r.p.distance_to(p)>8. and wild.ward(r.p)<=0.:
			h.rack=r
			return
	# At night the smell of his food brings it to the door.
	if d<70. and shut_in() and game.lights.dark>.5 and wild.ward(p)<=0. and wild.dice.randf()<.012+.05*scent():
		tell("bear","Dışarıda iri bir şey dolaşıyor. Ayı!")
		game.fx.play_sound("growl",.7,.5)
		if life.body.asleep:life.wake("Dışarıda bir ayı var!")
		a.mood="charge"
		a.wait=40.

# How strongly he smells of food, 0..1.
func scent()->float:
	var kg=0.
	for i in life.bag:
		if "meat" in i.id or "fish" in i.id or i.id=="honey":kg+=Items.weight([i])
	return minf(1.,kg/4.)

# --- Ways in ----------------------------------------------------------------------------

# Behind walls or a fence that is shut.
func shut_in()->bool:
	return life.house.inside and life.house.floor_==0 or not life.house.inside and not life.driving() and life.home.is_empty() and life.builds.yard_at(life.here()).get("shut",false)

func in_reach()->bool:
	return not (life.hidden() or life.up_high() or life.over!="" or life.swimming or life.house.inside and life.house.floor_!=0)

# Whether the walls at hand stand between this one and him.
func parted(a:Dictionary)->bool:
	return life.house.inside!=(a.get("floor",-1)==0) or shut_in()

# Which way to him, or out again. ZERO when it is busy with what is in the way.
func course(h:Dictionary,a:Dictionary,p:Vector2)->Vector2:
	var house=life.house
	var u=life.undead
	var d=a.p.distance_to(p)
	tracking=true
	if a.get("floor",-1)==0:
		indoors_=true
		var q=house.to_own(a.p)
		if house.inside and house.floor_==0:
			if d<1.7:return (p-a.p).normalized()
		else:
			var k=u.gate(q,-1.)
			if k>=0 and house.passable(k):return through(a,k,-1.)
		if not u.inner.has(0):return Vector2.ZERO
		var f=u.inner[0]
		var to=f.next(q)
		if to.is_empty():return (p-a.p).normalized() if d<2.6 else Vector2.ZERO
		return (f.middle(to[0])-q).rotated(house.s.yaw).normalized()
	if house.inside:
		var k=u.gate(house.to_own(a.p),1.)
		if k>=0:
			if house.passable(k):return through(a,k,1.)
			claw(a,["door",k,house.key_of(house.s)])
			return Vector2.ZERO
	if u.outer!=null and u.outer.index(a.p)>=0:
		if d<2. and not parted(a):return (p-a.p).normalized()
		var to=u.outer.next(a.p)
		if not to.is_empty():
			var at=u.outer.middle(to[0])
			if to[1]>0 and at.distance_to(a.p)<1.4:
				var k=u.between(a.p,at)
				if k!=null:
					var q=life.builds.pieces[k]
					if q.kind in ["fence","wicket","sandbags","barricade"] and a.kind==Beasts.WOLF:
						# Over it in one bound.
						leap(a,a.p,a.p+(at-a.p).normalized()*2.1)
						return Vector2.ZERO
					claw(a,["piece",k])
					return Vector2.ZERO
			return (at-a.p).normalized()
	return (p-a.p).normalized()

func through(a:Dictionary,k:int,side:float)->Vector2:
	var house=life.house
	var g=house.gap(k)
	if g.window:
		if a.kind==Beasts.BEAR:return Vector2.ZERO
		leap(a,house.to_world(g.out if side>0. else g.in),house.to_world(g.in if side>0. else g.out))
		return Vector2.ZERO
	return (house.to_world(g.at-g.n*.9*side)-a.p).normalized()

func leap(a:Dictionary,from:Vector2,to:Vector2):
	a.leap=[from,to,0.]

func leaping(a:Dictionary,dt:float):
	var l=a.leap
	l[2]=minf(1.,l[2]+dt/.6)
	a.p=l[0].lerp(l[1],l[2])
	a.aim=Vector2.UP.angle_to(l[1]-l[0])
	a.yaw=a.aim
	a.air=.95*sin(PI*l[2])
	a.gait=2.
	a.phase=fposmod(a.phase+dt*1.2,1.)
	if l[2]<1.:return
	a.leap=[]
	a.air=0.
	a.y_at=Vector2.INF
	settle(a)

# Scratches or heaves at what is shut.
func claw(a:Dictionary,what:Array):
	a.back=a.mood
	a.mood="claw"
	a.what=what
	a.beat=.9
	a.tries=a.get("tries",0)
	var at=life.here()
	if what[0]=="door":at=life.house.to_world(life.house.gap(what[1]).at)
	else:at=life.builds.middle(what[1])
	a.aim=Vector2.UP.angle_to(at-a.p)

func clawing(h:Dictionary,a:Dictionary,dt:float):
	a.beat-=dt
	a.neck=.25*sin(wild.clock*9.)
	if a.beat>0.:return
	a.beat=1.15
	a.tries+=1
	var how=CLAWS[a.kind]
	var over_=true
	var heavy=a.kind!=Beasts.WOLF
	var gain=.6*(1.-smoothstep(5.,45.,a.p.distance_to(life.here())))
	game.fx.play_sound("pound" if heavy else "rustle",gain,wild.dice.randf_range(.65,.85) if heavy else 1.7)
	if a.tries%3==1:game.fx.play_sound("growl",gain,.55 if a.kind==Beasts.BEAR else 1.)
	if a.what[0]=="door":
		if life.house.ready_ and life.house.key_of(life.house.s)==a.what[2] and not life.house.passable(a.what[1]):over_=life.house.pound(a.what[1],how[0]/life.undead.DOOR_HITS)
	elif life.builds.pieces.has(a.what[1]) and not life.builds.pieces[a.what[1]].open:over_=life.builds.pound(a.what[1],how[0])
	if life.body.asleep:life.wake("Kapıya bir şey sürtünüyor!" if not heavy else "Kapı zorlanıyor!")
	if heavy:life.sound(a.p,30.)
	if a.kind==Beasts.BEAR:tell("heave","Ayı %s zorluyor!"%("kapıyı" if a.what[0]=="door" else "duvarı"),45.)
	elif a.kind==Beasts.WOLF:tell("scratch","Kurtlar %s tırmalıyor"%("kapıyı" if a.what[0]=="door" else "duvarı"),45.)
	if over_:
		a.mood="charge"
		a.wait=12.
		return
	if a.tries<how[1]+int(a.phase*3.) and in_reach():return
	# Enough of it.
	a.tries=0
	if a.kind==Beasts.WOLF:
		a.mood="stalk"
		h.bold=minf(h.bold,.35)
	else:wild.alarm(h,a,life.here())

# --- Where it stands --------------------------------------------------------------------

# Near enough for the squares of what is solid that undead.gd keeps.
func mapped(a:Dictionary)->bool:
	return not a.has("hard") and life.undead.stops_at.distance_squared_to(a.p)<1600.

func blocked(a:Dictionary,p:Vector2,r:float)->bool:
	var house=life.house
	if house.ready_ and house.hits_on(0,p,minf(r,.27)):return true
	if a.get("floor",-1)==0:return false
	for o in life.undead.stops.get(Vector2i((p*.5).floor()),[]):
		var reach=o.z+r
		if p.distance_squared_to(Vector2(o.x,o.y))<reach*reach:return true
	return false

# As far as it gets, along a wall if need be.
func slide(a:Dictionary,to:Vector2,r:float)->Vector2:
	if blocked(a,a.p,r):
		# Caught in something that was put up around it: out by the shortest way.
		if a.get("floor",-1)!=0:
			for o in life.undead.stops.get(Vector2i((a.p*.5).floor()),[]):
				var off=to-Vector2(o.x,o.y)
				if off.length()<o.z+r:to=Vector2(o.x,o.y)+(off.normalized() if off.length()>.001 else Vector2.RIGHT)*(o.z+r)
		return to
	if not blocked(a,to,r):return to
	var x=Vector2(to.x,a.p.y)
	var y=Vector2(a.p.x,to.y)
	var free_x=not blocked(a,x,r)
	var free_y=not blocked(a,y,r)
	if free_x and (not free_y or absf(to.x-a.p.x)>absf(to.y-a.p.y)):return x
	if free_y:return y
	# Around what it ran into.
	var side=(to-a.p).orthogonal()*(1. if fposmod(a.phase+wild.clock*.4,1.)<.5 else -1.)
	return a.p+side if not blocked(a,a.p+side,r) else a.p

func settle(a:Dictionary):
	var house=life.house
	if house.ready_:
		var q=house.to_own(a.p).abs()
		if q.x<house.s.w*.5-.1 and q.y<house.s.d*.5-.1:
			a.floor=0
			a.home_=house.key_of(house.s)
			a.y=house.s.y+Plans.level(house.s,0)
			a.y_at=a.p
			return
	if a.get("floor",-1)==0:
		a.floor=-1
		a.y=L.y(a.p)
		a.y_at=a.p

# Out of the door and the one it runs from stands before it: along the wall and around the
# corner, not back inside.
func past_wall(a:Dictionary,p:Vector2,away:Vector2)->Vector2:
	var house=life.house
	if not house.ready_:return Vector2.ZERO
	var half=Vector2(house.s.w,house.s.d)*.5
	var q=house.to_own(a.p)
	var over=q.abs()-half
	if maxf(over.x,over.y)>1.5:return Vector2.ZERO
	var face=Vector2(signf(q.x),0.) if over.x>over.y else Vector2(0.,signf(q.y))
	var way=away.rotated(-house.s.yaw)
	if way.dot(face)>=0.:return Vector2.ZERO
	var along=face.orthogonal()
	var from=house.to_own(p)
	# It keeps to the side it has begun with.
	if a.get("round")==null or a.get("round_till",0.)<wild.clock:a.round=1. if (q-from).dot(along)>=0. else -1.
	a.round_till=wild.clock+1.
	return (along*a.round+face*lerpf(.9,.1,smoothstep(.2,1.,maxf(over.x,over.y)))).normalized().rotated(house.s.yaw)

# The nearest way out for one that wants to get away.
func way_out(a:Dictionary)->Vector2:
	var house=life.house
	var q=house.to_own(a.p)
	if not house.inside and house.gaps.any(func(g):return house.passable(g.id)):
		# Room by room, as one of the dead finds out.
		tracking=true
		leaving=true
		var k=life.undead.gate(q,-1.)
		if k<0 or not house.passable(k):
			if life.undead.inner.has(-1):
				var f=life.undead.inner[-1]
				var to=f.next(q)
				if not to.is_empty():return (f.middle(to[0])-q).rotated(house.s.yaw).normalized()
	var best=null
	var least=1e9
	for g in house.gaps:
		if not house.passable(g.id):continue
		var d=q.distance_to(g.at)
		if d<least:
			least=d
			best=g
	if best==null:return Vector2.ZERO
	if best.window and least<1.1:
		if a.kind==Beasts.BEAR:return Vector2.ZERO
		leap(a,a.p,house.to_world(best.out))
		return Vector2.ZERO
	return (house.to_world(best.at+best.n*.8)-a.p).normalized()

# --- Dens -------------------------------------------------------------------------------

# Now and then something has moved into a house whose door hangs open.
func den():
	var house=life.house
	if share<=0. or not house.ready_ or house.inside:return
	var key=house.key_of(house.s)
	if dens.has(key):return
	dens[key]=true
	if not house.s.use in ["house","hut"] or house.doors.has(key):return
	var r=Loot.dice(house.s.p,881)
	var n=L.nearest_node(house.s.p)
	if n.is_empty() or n.size>2 or r.randf()>.09*share:return
	for z in life.undead.list:
		if z.floor==0:return
	var roll=r.randf()
	var kind=Beasts.BOAR if roll<.45 else (Beasts.WOLF if roll<.72 else (Beasts.BEAR if roll<.8 else Beasts.HEN))
	take_in(key,kind,2 if kind in [Beasts.WOLF,Beasts.HEN] else 1,r)

func take_in(key:Vector2i,kind:int,n:int,r:RandomNumberGenerator)->Dictionary:
	var house=life.house
	var cell=Vector2i(9000000+key.x,key.y)
	var spots=[]
	for k in 60:
		if spots.size()>=n:break
		var p=house.to_world(Vector2(r.randf()-.5,r.randf()-.5)*Vector2(house.s.w-1.6,house.s.d-1.6))
		if not house.hits_on(0,p,.45) and not spots.any(func(q):return q.distance_to(p)<.9):spots.append(p)
	if spots.is_empty():return {}
	var plan={"kind":kind,"n":n,"points":[spots[0],spots[0],spots[0],spots[0],spots[0],spots[0]],"seed":hash(key)}
	var left=wild.left(cell,plan)
	if left<=0 or wild.is_shy(cell):return {}
	house.set_door(0,true)
	var h=wild.raise(cell,plan,mini(left,spots.size()),spots[0])
	h.den=key
	for i in h.list.size():
		var a=h.list[i]
		a.p=spots[i]
		a.was=a.p
		a.goal=a.p
		a.wait=r.randf_range(5.,20.)
		settle(a)
	return h

# Before he sees it he hears it.
func overheard(p:Vector2):
	for h in wild.herds.values():
		if not h.has("den") or h.has("heard") or h.list.is_empty() or h.list[0].get("floor",-1)!=0:continue
		if h.list[0].p.distance_to(p)>9.:continue
		h.heard=true
		if h.kind==Beasts.HEN:
			game.fx.play_sound("cluck",.3)
			life.say("İçeriden gıdaklama geliyor",5.)
		else:
			game.fx.play_sound("growl",.4,.6 if h.kind!=Beasts.WOLF else 1.)
			life.say("Kapı aralık, içeriden hırıltı geliyor",6.)
