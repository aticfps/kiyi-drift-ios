extends Node
# How the great story ends for this person, if he wants it to: the doors of EDEN are opened
# ("dawn"), what was kept secret is read out on every frequency ("truth"), or he leaves all of
# it behind and walks on ("road"). One of them, once; life goes on after each, and what the
# world makes of it is asked for here. The words are in life/ends_tr.gd.
const Tale=preload("res://life/tale.gd")
const Creed=preload("res://life/creed.gd")
const Folk=preload("res://life/folk.gd")
const ENDS:=["dawn","truth","road"]
# So many of the nine secret papers; Mara has the others in her archive.
const PAPERS:=6
# So far he must go to leave it behind, in metres.
const AWAY:=2500.
# He is asked twice; so long the second question stands, in days (a minute).
const STANDS:=1./60.
# How they take it: what it does to their trust, and to their prices.
const FELT:={
	"dawn":{"wait":.15,"army":.05,"shut":-.05,"ward":.12,"field":.02,"ship":.1,"order":-.04,"lone":.1},
	"truth":{"wait":.12,"army":-.2,"shut":-.12,"ward":.08,"field":.06,"ship":.04,"order":-.12,"lone":.08},
	"road":{}}
const PRICE:={"truth":{"army":1.35,"order":1.3,"shut":1.15}}
# From this day on there is less than there are mouths.
const LEAN:=4.
# Days until word of it has gone round.
const WORD:={"dawn":.5,"truth":.2,"road":3.}
# Those of EDEN who go up by day once the doors are open.
const UP:=["agnes","edith","wren"]
# More people are on the roads then.
const CROWD:=1.24

var life
var game
var state:={}
var asked:=["",-99.]
var look:=0.

func setup(to):
	life=to
	game=to.game
	clear()

func clear():
	state={"end":"","time":-99.,"left":-1.}
	asked=["",-99.]
	crowd()

func pack()->Dictionary:return state

func unpack(from:Dictionary):
	clear()
	for k in state:if from.has(k):state[k]=from[k]
	if not state.end in ENDS:state.end=""
	crowd()

func crowd():
	var now=CROWD if state.end=="dawn" else 1.
	if Folk.crowd==now:return
	Folk.crowd=now
	life.folk.errand.end()
	life.folk.sites.clear()

func is_(end:String)->bool:return state.end==end

func days()->float:return life.time-state.time if state.end!="" else -1.

# --- The choice ---------------------------------------------------------------------------

func told(id:String)->bool:
	return life.depths.state.told.get(id,0)>=Tale.get_("eden."+id).size()

# What is still missing for it, "" for nothing.
func lacks(end:String)->String:
	match end:
		"dawn":return "" if told("mara") and told("ashcroft") else Tale.say("fate.need.told")
		"truth":
			if not told("mara"):return Tale.say("fate.need.mara")
			var n=PAPERS-life.saga.docs.size()
			return "" if n<=0 else Tale.say("fate.need.docs",[n])
	return ""

const WHO:={"ashcroft":["dawn","fate.gates"],"mara":["truth","fate.air"],"voss":["road","fate.road"]}

# A row for life/talk.gd, [] where there is nothing to choose.
func option(id:String)->Array:
	if state.end!="" or not WHO.has(id) or life.creative.on or state.left>=0.:return []
	var w=WHO[id]
	if sure(w[0]):return ["fate",Tale.say("fate.sure")+": "+Tale.say(w[1]),Tale.say("fate.sure.sub"),true]
	var no=lacks(w[0])
	return ["fate",Tale.say(w[1]),no if no!="" else Tale.say(w[1]+".sub"),no==""]

func sure(end:String)->bool:
	return asked[0]==end and life.time-asked[1]<STANDS

# The first time it is a question, the second time an answer.
func choose(end:String)->String:
	if state.end!="" or lacks(end)!="":return ""
	if not sure(end):
		asked=[end,life.time]
		return Tale.say("fate.ask."+end)
	asked=["",-99.]
	if end=="road":
		state.left=snappedf(life.time,.001)
		life.unsaved=life.SAVE_EVERY
		life.say(Tale.say("fate.going"),9.)
	else:finish(end)
	return Tale.say("fate.going") if end=="road" else ""

# The same without anybody to talk to.
func alone():
	var said=choose("road")
	if said!="" and state.left<0.:life.say(Tale.say("fate.ask.door"),7.)

# At the steel door, where nobody has to be asked.
func offers()->Array:
	if state.end!="" or state.left>=0. or not (life.depths.state.been or life.saga.heard("voss")):return []
	var on=sure("road")
	return [life.offer("fate",Tale.say("fate.sure")+": "+Tale.say("fate.road") if on else Tale.say("fate.road"),Tale.say("fate.sure.sub" if on else "fate.road.sub"),"road")]

# He went in again.
func back():
	if state.left<0.:return
	state.left=-1.
	life.say(Tale.say("fate.back"),6.)

func step(dt:float):
	if state.left<0. or state.end!="":return
	look-=dt
	if look>0.:return
	look=.5
	if life.depths.below or life.saga.eden.is_empty() or life.over!="" or life.body.asleep or game.hud.life_screen.open!="":return
	if life.here().distance_to(life.saga.eden.p)>=AWAY:finish("road")

func finish(end:String):
	state.end=end
	life.deeds.win(end)
	state.time=snappedf(life.time,.001)
	state.left=-1.
	if end=="dawn":life.depths.state.open=true
	life.papers.note({"about":"end."+end,"with":{}})
	life.mind.lift(.3 if end!="truth" else .1)
	crowd()
	life.stop()
	if game.hud.life_screen.open!="":game.hud.life_screen.close()
	life.unsaved=life.SAVE_EVERY
	life.save()
	game.closing.show_end(end,game.score)

# --- What comes of it ---------------------------------------------------------------------

func known()->bool:
	return state.end!="" and days()>=WORD[state.end]

# What it does to what they ask for a thing.
func price(creed:String)->float:
	if not known():return 1.
	if is_("dawn"):return .85 if days()<LEAN else (1.1 if life.depths.state.fixed else 1.3)
	return PRICE.get(state.end,{}).get(creed,1.)

# He comes to a place for the first time since: their note of him changes once.
func arrive(n:Dictionary,creed:String):
	if not known() or creed=="" or n.get("fate","")==state.end:return
	n.fate=state.end
	if is_("road"):return
	var by=FELT[state.end].get(creed,0.)
	n.trust=snappedf(clampf(n.trust+by,-1.,1.),.01)
	# They bolt their gate again: whoever wants in brings something once more.
	if is_("truth") and creed=="shut":n.gift=false
	life.say(Tale.say("fate.felt.up" if by>.03 else ("fate.felt.down" if by<-.03 else "fate.felt.same")),7.)

# Whether these people have something to say about it he has not heard.
func news(n:Dictionary,creed:String)->bool:
	return known() and creed!="" and n.get("after","")!=state.end

func tell(n:Dictionary,creed:String)->String:
	n.after=state.end
	var about="after.%s.%d"%[state.end,Creed.CREEDS.keys().find(creed)]
	life.papers.note({"about":about,"with":{}})
	life.unsaved=life.SAVE_EVERY
	# They talk to each other now, and know of others.
	if is_("dawn"):
		for q in life.havens.rumours(life.here()):
			if q[0]!="haven" or life.folk.known.any(func(k):return k[1].distance_to(q[1])<30.):continue
			life.folk.known.append(q.slice(0,3))
			life.say(Tale.say("fate.marked",[q[2]]),7.)
			break
	return Tale.leaf(about)[1]

# An hour of their own that is no more.
func gave_up(creed:String)->bool:
	return is_("truth") and known() and creed in ["wait","army"]

# What somebody of EDEN says now, "" for what he said before.
func greeting(id:String)->String:
	return "" if state.end=="" else Tale.get_("eden.after")[state.end].get(id,"")

# Whether this one is up in the open at this hour.
func up(id:String,h:float)->bool:
	return is_("dawn") and days()>=1. and id in UP and h>=9.5 and h<16.5 and game.climate.severe<.1

# Whether a broadcast that belongs to an ending is sent, or an old one still is.
func on_air(s:Dictionary)->bool:
	if s.has("end"):return s.end==state.end and days()>=s.since[0] and days()<s.since[1]
	return state.end=="" or s.kind!="north" or s.ids==["numbers"] and days()<3.
