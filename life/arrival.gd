extends Node
# How a story begins: night, a storm, an empty house in the woods, a stove about to go out,
# and an old wireless that has said nothing for years. He can get up and leave at any moment;
# the voices speak whether he listens or not. Nothing follows from it that he has to do.
const L=preload("res://world/land.gd")
const Cabin=preload("res://world/cabin.gd")
const Plans=preload("res://world/plans.gd")
const Items=preload("res://life/items.gd")
const Tale=preload("res://life/tale.gd")
const VOICES:={"first":preload("res://art/cast_first.ogg"),"second":preload("res://art/cast_second.ogg"),"hiss":preload("res://art/cast_hiss.ogg")}
# When every line of a voice begins and when it breaks off, in seconds (tools of the sound).
const LINES:={"first":[.6,4.2,7.2,10.,13.4,16.6,17.45],"second":[.5,3.1]}
# Seconds from the first moment: the black goes, the set comes alive, the voices, the end.
const DARK:=3.6
const LIGHT:=6.4
const ALIVE:=11.
const FIRST:=13.6
const SECOND:=FIRST+17.45+4.4
const SILENT:=SECOND+3.1+1.6
const END:=SILENT+3.4
# He sits up late.
const HOUR:=22.55/24.
# Hours the storm lasts, and in how many more it goes.
const STORM:=2.6
const FADES:=.9
# How far off the set can still be made out, in metres.
const EAR:=16.

var life
var game
# Whether the next life begins like this (life/maker.gd).
var wanted:=false
# The houses of this world: {"p","yaw","seed","camp"}.
var houses:=[]
# "" when nothing is on; "p" the house, "until" the storm, "clock" of the scene, "told".
var state:={}
var touched:=false
# The set waits for him to come back before it speaks.
var away:=false
var voice:AudioStreamPlayer
var saying:=""
var lit:=[]
var set_at:=Vector2.ZERO

func setup(to):
	life=to
	game=to.game
	voice=AudioStreamPlayer.new()
	add_child(voice)

func clear():
	if not state.is_empty() and game.climate.forced.size()==9:game.climate.forced=[]
	state={}
	lit=[]
	saying=""
	touched=false
	away=false
	voice.stop()

func pack()->Dictionary:
	if not state.is_empty():state.teach=life.lesson.waits
	return {"houses":houses,"state":state}

func unpack(from:Dictionary):
	clear()
	houses=from.get("houses",[])
	state=from.get("state",{})
	place(houses)
	if state.is_empty():return
	touched=true
	# The set begins again from the first word if he had not heard it to the end.
	state.clock=ALIVE-3. if not state.told else END
	life.lesson.waits=not state.told and state.get("teach",false)
	find_set(state.house)

# The land knows of them before any of it is drawn. True if something had to go for it.
func place(list:Array)->bool:
	if Cabin.raised==list:return false
	game.scene.depart()
	Cabin.raised=list.duplicate(true)
	return true

# --- Beginning ----------------------------------------------------------------------------

# A house for who comes now, or {} where none can stand: next to nothing he or anyone before
# him has felled, broken or built, for those are known by numbers the house would shift.
func find_house()->Dictionary:
	var order=range(L.camps.size())
	for i in range(order.size()-1,0,-1):
		var j=life.dice.randi_range(0,i)
		var was=order[i]
		order[i]=order[j]
		order[j]=was
	for k in order:
		var camp:Vector2=L.camps[k]
		for h in houses:
			if h.camp==camp:return h
		if touched_land(camp):continue
		var h=Cabin.near(camp,k)
		h.camp=camp
		return h
	return {}

# A clearing to wake up in: not one where the house of somebody before him stands.
func clearing()->Vector2:
	var open=Array(L.camps).filter(func(c):return not Cabin.raised.any(func(h):return h.p.distance_to(c)<20.))
	if open.is_empty():open=Array(L.camps)
	return open[life.dice.randi()%open.size()]

func touched_land(camp:Vector2)->bool:
	var c=Vector2i((camp/64.).floor())
	for i in range(-1,2):
		for j in range(-1,2):
			var k=c+Vector2i(i,j)
			if life.felled.has(k) or life.wrecked.has(k):return true
	return life.builds.pieces.keys().any(func(k):return life.Builds.middle(k).distance_to(camp)<70.) or life.piles.any(func(q):return q.p.distance_to(camp)<70.) or life.shelters.list.any(func(q):return q.p.distance_to(camp)<70.)

# In place of waking up in the woods. False if it cannot be.
func begin()->bool:
	wanted=false
	var h=find_house()
	if h.is_empty():return false
	if not houses.any(func(o):return o.p==h.p):houses=houses+[h]
	place(houses)
	var night=floorf(life.time)+HOUR
	life.time=night if night>life.time-.02 else night+1.
	life.began=snappedf(life.time,.0001)
	life.at=Cabin.seat_at(h)[0]
	life.upstairs=0
	life.body.tired=maxf(life.body.tired,.62)
	# What was left by the stove.
	life.bag.append(Items.make("stick",4))
	life.bag.append(Items.make("clean_water",1,{"full":.6}))
	state={"house":h,"until":snappedf(life.time+STORM/24.,.0001),"clock":0.,"told":false}
	touched=false
	find_set(h)
	return true

# Once he stands in the room: down by the stove, and what is left of the fire in it.
func settle():
	if state.is_empty():return
	sky()
	if state.clock>0. or not life.house.inside:return
	var seat=Cabin.seat_at(state.house)
	game.walker.face(seat[1])
	game.walker.motion.stance="sit"
	game.walker.motion.snap()
	var t=Cabin.piece_of(state.house,"woodstove")
	life.fires.start(life.house.to_world(t.r.get_center()).snappedf(.01),.30,life.house.grate(t.id))
	life.fires.list[-1].heat=.62

func find_set(h:Dictionary):
	var t=Cabin.piece_of(h,"radio")
	set_at=h.p+t.r.get_center().rotated(h.yaw)

# --- While it lasts -----------------------------------------------------------------------

# Whether the dead keep away: near the house, until the storm has gone.
func calm(p:Vector2)->bool:
	return not state.is_empty() and life.time<state.until+FADES/24. and p.distance_to(state.house.p)<90.

func running()->bool:
	return not state.is_empty() and state.clock<END and not away

# The marks and buttons keep away until he touches the glass or the voices are gone.
func quiet()->bool:
	return running() and not touched

func touch():
	if state.is_empty() or state.clock>LIGHT-1.2:touched=true

func sky():
	var left=(life.time-state.until)*24./FADES
	if left>=1.:
		if game.climate.forced.size()==9:game.climate.forced=[]
		if state.clock>=END:
			state={}
			lit=[]
		return
	# It goes over into the weather of the calendar.
	var c=game.climate
	var real=c.sky_at(life.time)
	var days=c.days_at(life.time)
	var k=smoothstep(0.,1.,left)
	c.forced=[lerpf(.82,real[0],k),lerpf(1.,real[1],k),lerpf(.62,real[2],k),0.,c.STORM if k<.5 else real[5],days[0]*k,days[1]*k,days[2]*k,0.]

func step(dt:float):
	if state.is_empty():return
	sky()
	if state.is_empty() or state.clock>=END:return
	var was:float=state.clock
	# Until the set speaks he has to be there, and awake; it does not talk to empty walls. It
	# waits as long as it takes, days if need be.
	var far=life.here().distance_to(set_at)
	away=was<FIRST and (far>EAR*.6 or life.body.asleep)
	if away and was>=ALIVE:
		if far<EAR:hear("hiss")
		else:hear("")
		tune_in()
		if far>40. and life.lesson.waits:life.lesson.begin()
		return
	state.clock+=dt
	var t:float=state.clock
	if passed(was,t,ALIVE):
		hear("hiss")
		game.fx.play_sound("radio",.3)
	if passed(was,t,FIRST):
		hear("first")
		life.saga.keep("first")
	if passed(was,t,FIRST+LINES.first[-1]):hear("")
	if passed(was,t,SECOND-1.1):hear("hiss")
	if passed(was,t,SECOND):
		hear("second")
		life.saga.keep("second")
	if passed(was,t,SECOND+LINES.second[-1]):hear("hiss")
	if passed(was,t,SILENT):
		hear("")
		game.score.play("signal")
	if passed(was,t,END):
		state.told=true
		life.deeds.win("static")
		touched=true
		life.say(Tale.say("records.kept"),9.)
		if life.lesson.waits:life.lesson.begin(true)
		life.unsaved=life.SAVE_EVERY
	tune_in()

func tune_in():
	if saying!="":voice.volume_db=linear_to_db(maxf(.0001,loud()*(.34 if saying=="hiss" else .95)))
	# The dial glows while there is current in it.
	var t:float=state.clock
	lit=[] if saying=="" else [[set_at+Vector2(0,.55),1.1,.30+.1*sin(t*21.)*sin(t*8.3),3.6]]

static func passed(was:float,now:float,mark:float)->bool:
	return was<mark and now>=mark

# How well the set is heard from where he is.
func loud()->float:
	return clampf(1.2-life.here().distance_to(set_at)/EAR,0.,1.)*(1. if life.house.inside else .45)

func hear(what:String):
	if what==saying and (what=="" or voice.playing):return
	saying=what
	voice.stop()
	if what=="" or DisplayServer.get_name()=="headless":return
	voice.stream=VOICES[what]
	voice.play()

# --- On the glass -------------------------------------------------------------------------

# The line that is spoken now, "" for none.
func line()->String:
	if not saying in LINES:return ""
	var t:float=state.clock-(FIRST if saying=="first" else SECOND)
	var marks=LINES[saying]
	for k in range(marks.size()-2,-1,-1):
		if t>=marks[k]:return life.Saga.words(saying)[k+1]
	return ""

func draw(hud):
	if not running():return
	var t:float=state.clock
	var size=hud.size
	var line_=line()
	if saying!="" and t>ALIVE and loud()>.02:
		# A thread of light that trembles with the voice.
		var mid=Vector2(size.x*.5,size.y-(104. if line_!="" else 78.))
		var speak=1. if line_!="" else .22
		var old=mid-Vector2(92,0)
		for k in range(1,47):
			var x=k/46.*2.-1.
			var a=(1.-x*x)*speak*(5.+4.*sin(t*9.+k*.7))*sin(t*31.+k*2.1)*sin(t*17.3+k*1.3)
			var q=mid+Vector2(x*92.,a)
			hud.pen.line(old,q,Color(.93,.88,.76,.75*loud()*(1.-absf(x)*.8)),1.4)
			old=q
	if line_!="":
		var col=Color("f0e7d2") if saying=="first" else Color("c9d6dc")
		hud.frame(Rect2(size.x*.5-205,size.y-93,410,36),Color(.02,.04,.05,.55),Color(0,0,0,0),10)
		hud.label(Vector2(size.x*.5,size.y-70),line_,17,Color(col,clampf(.35+loud(),0.,1.)),true)
	var black=1.-smoothstep(DARK,LIGHT,t)
	if black>.001:
		hud.pen.face(PackedVector2Array([Vector2.ZERO,Vector2(size.x,0),size,Vector2(0,size.y)]),Color(0,0,0,black))
		var a=smoothstep(.5,1.3,t)*(1.-smoothstep(DARK-.7,DARK+.2,t))
		hud.label(Vector2(size.x*.5,size.y*.5+5),Tale.say("arrival.when"),18,Color(.86,.84,.79,a),true)
