extends Node
# What the dead are heard doing. Everyone has a throat of its own: one of four recorded
# voices, a pitch that stays with it, and its own pauses. A cry comes from where it stands:
# softer and duller with distance, from its side of the view, and round whatever lies
# between, so through an open door it seems to come from that door.
const Tread=preload("res://drive/tread.gd")
const L=preload("res://world/land.gd")
const VOICES:=["deep","rasp","dry","high"]
# How many recordings there are of each.
const TAKES:={"deep_calm":3,"deep_see":2,"deep_hunt":3,"rasp_calm":3,"rasp_see":2,"rasp_hunt":3,"dry_calm":4,"dry_see":2,"dry_hunt":2,
	"high_calm":2,"high_see":2,"high_hunt":3,"scream":2,"bite":6,"pain":4,"end":3,"pant":3}
# How loud, how far it carries (m), the pause after it, and which gives way to which.
const SORT:={"pant":[.3,13.,2.5,6.,0],"calm":[.42,30.,7.,21.,1],"hunt":[.62,44.,2.6,6.4,2],"see":[.75,48.,1.6,3.2,3],"scream":[.85,75.,2.4,4.6,3],"bite":[.8,26.,.9,1.7,4],"pain":[.7,30.,1.2,3.,4],"end":[.72,32.,9.,9.,5]}
const MOUTHS:=6
const FEET:=3
const CROWD:=4
# One that only wanders waits for the others: it is a few dead, not a choir.
const GAP:=.55
const QUIET:=.012

static var bank:={}
var undead
var game
var life
var live:=false
var drowned:=false
# Seconds after a shot in which none is heard, and what waits until then: when, who, sort.
var hush:=0.
var late:=[]
var dice:=RandomNumberGenerator.new()
# Player, panner, low pass; whose it is, sort, base gain, what blocks it.
var mouths:=[]
var feet:=[]
var next:=0.
var gap:=0.
# What was heard last, for the checks: sort, recording, gain, side, cutoff, who.
var said:=[]

static func recordings()->Dictionary:
	if bank.is_empty():
		for k in TAKES:
			for n in TAKES[k]:bank[k+str(n)]=load("res://art/z_%s%d.ogg"%[k,n])
	return bank

func setup(to):
	undead=to
	life=to.life
	game=to.game
	live=DisplayServer.get_name()!="headless"
	dice.seed=91
	recordings()
	for i in MOUTHS+FEET:
		var bus=AudioServer.bus_count
		AudioServer.add_bus()
		AudioServer.set_bus_name(bus,"KiyiDead%d"%i)
		AudioServer.set_bus_send(bus,"KiyiFX")
		var pan=AudioEffectPanner.new()
		var cut=AudioEffectLowPassFilter.new()
		cut.resonance=.3
		AudioServer.add_bus_effect(bus,pan)
		AudioServer.add_bus_effect(bus,cut)
		var p=AudioStreamPlayer.new()
		p.bus="KiyiDead%d"%i
		add_child(p)
		(mouths if i<MOUTHS else feet).append({"by":p,"pan":pan,"cut":cut,"of":null,"left":0.,"sort":"","p":Vector2.ZERO,"floor":-1,"gain":0.,"reach":1.,"way":[]})

func _exit_tree():
	for i in MOUTHS+FEET:
		var bus=AudioServer.get_bus_index("KiyiDead%d"%i)
		if bus>=0:AudioServer.remove_bus(bus)

func clear():
	for m in mouths+feet:
		m.by.stop()
		m.of=null
		m.left=0.
	said.clear()
	late.clear()
	hush=0.
	gap=0.

# --- Whose voice it is ------------------------------------------------------------------

static func voice(z:Dictionary)->String:
	if undead_look(z).has("woman"):return "high" if z.who%3!=0 else "dry"
	return VOICES[z.who%3]

static func undead_look(z:Dictionary)->Dictionary:
	return preload("res://life/husk.gd").look(z.look)

# Large ones are deeper; the rest is its own.
static func pitch(z:Dictionary)->float:
	return (.86+.28*fposmod(z.who*.618034,1.))*(1.+(1.-z.size)*1.2)*(1.05 if z.kind==2 else 1.)

# --- What comes between -----------------------------------------------------------------

# How a sound at p gets to the ear: how much of it, how high it still reaches (Hz), over
# how many metres and from which point it seems to come.
func way(p:Vector2,floor_:int)->Array:
	var ear=life.here()
	var house=life.house
	var far=p.distance_to(ear)
	var gain=1.
	var cut=20000.
	var from=p
	var shut=life.hidden() or life.driving()
	if house.inside and floor_==house.floor_:
		if not undead.clear_between(ear,p,floor_):
			gain=.5
			cut=1500.
	elif house.inside and floor_>=0:
		var up=absi(floor_-house.floor_)
		gain=pow(.42,up)
		cut=1200./up
		far+=3.*up
	elif house.ready_ and (house.inside or floor_>=0):
		# Through the wall, or by the best way in there is.
		gain=.16*(1. if maxi(floor_,house.floor_ if house.inside else 0)<1 else .7)
		cut=520.
		var best=gain*fall(far,30.)
		if (house.floor_ if house.inside else floor_)==0:
			for g in house.gaps:
				var at=house.to_world(g.at)
				var on=p.distance_to(at)+at.distance_to(ear)
				var open=house.passable(g.id)
				var o=.85 if open else (.4 if not g.window else .5)
				if not open and house.state(g.id).get("boards",0)>0:o*=.6
				if o*fall(on,30.)<=best:continue
				best=o*fall(on,30.)
				gain=o
				cut=9000. if open else (1100. if not g.window else 2200.)
				far=on
				# To an ear close to the opening it still comes from where it is.
				from=at.lerp(p,.25)
	elif floor_<0:
		if undead.behind_walls() and not is_same(life.builds.room_at(p),life.builds.room_at(ear)):
			gain=.35
			cut=1300.
		elif not undead.clear_between(ear,p,-1):
			# Round the corner of a building.
			gain=.6
			cut=2600.
		elif not life.builds.pieces.is_empty() and undead.between(p,p+(ear-p)/1.6)!=null:
			gain=.75
			cut=3800.
	if shut:
		gain*=.5
		cut=minf(cut,1900.)
	return [gain,cut,far,from]

static func fall(d:float,reach:float)->float:
	return pow(clampf(1.-d/reach,0.,1.),1.7)

# -1 at the left edge of the view, 1 at the right; right beside him it is in the middle.
func side(from:Vector2)->float:
	var x=game.camera.basis.x
	var off=from-life.here()
	return clampf(off.dot(Vector2(x.x,x.z).normalized())/(off.length()+2.5),-1.,1.)*.85

# Loudness, side and cutoff of a voice of that strength and reach.
func heard(w:Array,gain:float,reach:float)->Array:
	# Rain on the ground covers the soft ones.
	var out=gain*w[0]*fall(w[2],reach)*(1.-.45*game.weather.rain*(1.-gain))
	return [out,side(w[3]),minf(w[1],lerpf(15000.,1700.,sqrt(clampf(w[2]/reach,0.,1.))))]

# --- Crying out -------------------------------------------------------------------------

func recording(z:Dictionary,sort:String)->String:
	var k=sort
	if sort in ["calm","see","hunt"]:k=voice(z)+"_"+sort
	var n=dice.randi()%TAKES[k]
	# Not the one it gave last, nor one that is in the air just now.
	for t in TAKES[k]:
		var key=k+str((n+t)%TAKES[k])
		if key==z.get("cry","") or mouths.any(func(m):return m.left>0. and m.get("key","")==key):continue
		return key
	return k+str(n)

# False when it is not to be heard, or when louder ones have every mouth.
func cry(z:Dictionary,sort:String)->bool:
	var s=SORT[sort]
	# After a shot no voice comes into the bang: it waits until the ears are free again, so
	# that a gun sounds the same whoever stands there.
	if hush>0.:
		if s[4]<3:return false
		for l in late:
			if is_same(l[1],z):
				if SORT[l[2]][4]<s[4]:l[2]=sort
				return true
		late.append([hush+dice.randf_range(.02,.2),z,sort])
		return true
	z.mute=dice.randf_range(s[2],s[3])*(.75 if z.kind==2 else 1.)
	if life.haste>30.:return false
	var w=way(z.p,z.floor)
	var h=heard(w,s[0]*dice.randf_range(.75,1.),s[1])
	if h[0]<QUIET:return false
	# In a crowd the hunters do not all shout at once.
	if s[4]<3 and mouths.filter(func(m):return m.left>0.).size()>=CROWD:return false
	var best=null
	for m in mouths:
		if m.left>0. and is_same(m.of,z):
			# A throat gives one sound at a time.
			if SORT[m.sort][4]>s[4]:return false
			best=m
			break
		if m.left<=0. and (best==null or best.left>0.):best=m
		elif m.left>0. and (best==null or best.left>0. and SORT[m.sort][4]*10.+m.gain<SORT[best.sort][4]*10.+best.gain):best=m
	if best.left>0. and not is_same(best.of,z) and SORT[best.sort][4]*10.+best.gain>s[4]*10.+h[0]:return false
	var key=recording(z,sort)
	z.cry=key
	var rate=pitch(z)*dice.randf_range(.95,1.05)
	best.key=key
	start(best,recordings()[key],z,sort,s[0],s[1],w,h,rate)
	said.append([sort,key,h[0],h[1],h[2],z.who])
	if said.size()>60:said.pop_front()
	return true

func start(m:Dictionary,stream,of,sort:String,base:float,reach:float,w:Array,h:Array,rate:float):
	m.of=of
	m.sort=sort
	m.base=base
	m.reach=reach
	m.way=w
	m.gain=h[0]
	m.look=.25
	m.left=stream.get_length()/rate
	if not live:return
	m.by.stream=stream
	m.by.pitch_scale=rate
	set_to(m,h,1.)
	m.by.play()

func set_to(m:Dictionary,h:Array,k:float):
	m.gain=lerpf(m.gain,h[0],k)
	m.pan.pan=lerpf(m.pan.pan,h[1],k)
	m.cut.cutoff_hz=lerpf(m.cut.cutoff_hz,h[2],k)
	m.by.volume_db=linear_to_db(maxf(m.gain,.0001))

# Something it does: a fist on a door, a foot that drags.
func noise(key:String,p:Vector2,floor_:int,gain:float,reach:float,rate:float)->Array:
	var w=way(p,floor_)
	var h=heard(w,gain,reach)
	if h[0]<QUIET*.5:return h
	var best=feet[0]
	for m in feet:
		if m.left<best.left:best=m
	if best.left>0. and best.gain>h[0]*1.5:return h
	start(best,game.fx.BANK[key] if game.fx.BANK.has(key) else Tread.bank()[key],{"p":p,"floor":floor_},"",gain,reach,w,h,rate*dice.randf_range(.96,1.04))
	return h

# Many of them, far off on one side: way_ points there.
func far_off(way_:Vector2,strength:float):
	var z={"p":life.here()+way_.normalized()*40.,"floor":-1,"who":dice.randi()%997,"look":dice.randi()%6,"size":1.,"kind":0}
	var w=[1.,1500.,40.,z.p]
	if life.house.inside or life.hidden():w=[.5,600.,40.,z.p]
	for m in mouths:
		if m.left>0.:continue
		var key=recording(z,"calm" if dice.randf()<.5 else "hunt")
		m.key=key
		var h=[strength*w[0],side(z.p)*.8,w[1]]
		start(m,recordings()[key],null,"far",strength,40.,w,h,dice.randf_range(.72,.95))
		said.append(["far",key,h[0],h[1],h[2],z.who])
		if said.size()>60:said.pop_front()
		return

# --- As time goes by --------------------------------------------------------------------

func tick(dt:float):
	gap=maxf(0.,gap-dt)
	hush=maxf(0.,hush-dt)
	for k in range(late.size()-1,-1,-1):
		late[k][0]-=dt
		if late[k][0]>0.:continue
		var l=late.pop_at(k)
		if l[2]=="end" or undead.list.has(l[1]):cry(l[1],l[2])
	# What was already in the air is drowned by it.
	if live and (hush>0. or drowned):
		drowned=hush>0.
		for m in mouths:
			if m.left>0.:m.by.volume_db=linear_to_db(maxf(m.gain*(1.-.85*smoothstep(0.,.2,hush)),.0001))
	for m in mouths:m.left-=dt
	for m in feet:m.left-=dt
	next-=dt
	if next>0.:return
	next=.1
	follow()
	var ear=life.here()
	var walkers=[]
	for z in undead.list:
		var d=z.p.distance_squared_to(ear)
		if d>5700.:continue
		if d<200.:step(z,d,walkers)
		z.mute=z.get("mute",dice.randf_range(0.,14.))-.1
		if z.mute>0.:continue
		var sort=mood(z)
		if sort=="calm":
			if gap>0.:
				z.mute=dice.randf_range(.3,2.)
				continue
			# Near by one hears it breathe between the moans.
			if d<150. and dice.randf()<.45:sort="pant"
		if sort=="" or not cry(z,sort):
			z.mute=maxf(z.mute,dice.randf_range(1.,3.))
			continue
		gap=GAP*dice.randf_range(.7,1.8)
	walkers.sort_custom(func(a,b):return a[0]<b[0])
	for k in mini(2,walkers.size()):shuffle(walkers[k][1])

# What is on its mind, "" when it keeps still.
func mood(z:Dictionary)->String:
	if z.mood in ["down","rise"]:return "pant"
	if z.mood=="grab" or z.clip=="grab":return "bite"
	if z.mood=="reel" or z.clip=="feed":return "pant" if z.clip=="feed" else ""
	if z.heat>0. or z.prey!=null:return "scream" if z.kind==2 and z.sees and dice.randf()<.4 else "hunt"
	return "calm"

# While it sounds it goes on coming nearer, and doors open and close.
func follow():
	for m in mouths+feet:
		if m.left<=0. or m.of==null or m.sort=="far":continue
		m.look-=.1
		if m.look<=0.:
			m.look=.3
			m.way=way(m.of.p,m.of.floor)
		else:
			m.way[2]+=m.of.p.distance_to(life.here())-m.get("was",m.of.p.distance_to(life.here()))
			if m.way[3].distance_squared_to(m.of.p)<4.:m.way[3]=m.of.p
		m.was=m.of.p.distance_to(life.here())
		var h=heard(m.way,m.base,m.reach)
		if live:set_to(m,h,.5)
		else:m.gain=h[0]

# A foot comes down twice in every round of its walk.
func step(z:Dictionary,d:float,walkers:Array):
	var half=int(z.t*2.)
	var was=z.get("foot",half)
	z.foot=half
	if half!=was and z.pace>.05 and z.mood=="idle" and not z.clip in ["idle","grab","bang","feed"]:walkers.append([d,z])

func shuffle(z:Dictionary):
	var room=life.house if z.floor>=0 else null
	var on=Tread.ground(z.p,game,null) if room==null else "wood"
	# One foot steps, the other drags after it.
	var drags=z.foot==1 and z.kind!=2
	noise("step_%s%d"%[on,dice.randi()%Tread.TAKES],z.p,z.floor,(.17 if z.kind!=2 else .24)*Tread.LOUD[on],15.,.72 if drags else .92)
