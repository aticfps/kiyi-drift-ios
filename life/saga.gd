extends RefCounted
# The great story, as far as this person knows it: what is on the air, what he has heard of
# it and what he kept. A life from before there was a story has heard nothing. Nothing here
# gives him a task or a mark on the map. The words are in life/tale_tr.gd under "cast.<id>",
# the voices and when their lines begin in life/airtime.gd.
const L=preload("res://world/land.gd")
const Tale=preload("res://life/tale.gd")
const Eden=preload("res://world/eden.gd")
const Landmark=preload("res://world/landmark.gd")
const Finder=preload("res://world/finder.gd")
const Airtime=preload("res://life/airtime.gd")
# What is sent, by its frequency in MHz. ids: one after another, then gap seconds of nothing.
#   kind   old, auto, help, army, north (EDEN), live, dead (a carrier and silence)
#   power  how strong it comes in, 0..1; far: from its source, as many metres
#   hours  when, day and night if missing
#   place  only near one of these (kinds of world/landmark.gd, "sea")
#   gear   only on a set at least this good (GEAR)
#   sky    "calm": not in rain or storm
#   after  what he must have heard before, and how many days ago; docs: how many papers read
const STATIONS:=[
	{"mhz":5.450,"ids":["weather"],"kind":"auto","power":.86,"gap":4.},
	{"mhz":6.210,"ids":["reed"],"kind":"live","power":.8,"gap":7.,"hours":[18.,21.]},
	{"mhz":5.000,"ids":["official"],"kind":"auto","power":.82,"gap":9.},
	{"mhz":7.120,"ids":["routes"],"kind":"auto","power":.6,"gap":14.},
	{"mhz":3.255,"ids":["gates"],"kind":"old","power":.55,"gap":20.},
	{"mhz":6.870,"ids":["plant"],"kind":"old","power":.52,"gap":25.,"sky":"calm"},
	{"mhz":5.975,"ids":["last"],"kind":"old","power":.6,"gap":40.,"hours":[20.,24.]},
	{"mhz":8.815,"ids":["tower"],"kind":"old","power":.8,"gap":12.,"place":["airport"]},
	{"mhz":3.960,"ids":["rail"],"kind":"auto","power":.8,"gap":10.,"place":["station"]},
	{"mhz":8.291,"ids":["ship"],"kind":"help","power":.62,"gap":25.,"place":["port","sea"]},
	{"mhz":4.820,"ids":["post"],"kind":"army","power":.5,"gap":18.,"gear":.2},
	{"mhz":6.655,"ids":["list"],"kind":"army","power":.62,"gap":30.,"gear":.2,"place":["base","bunker","vault"]},
	{"mhz":3.540,"ids":["cellar"],"kind":"help","power":.5,"gap":30.},
	{"mhz":7.780,"ids":["school"],"kind":"help","power":.46,"gap":35.,"sky":"calm"},
	{"mhz":5.830,"ids":["walt","june","arthur","iris"],"kind":"live","power":.5,"gap":50.,"hours":[21.,22.6],"sky":"calm","gear":.1},
	{"mhz":4.625,"ids":["first","second"],"kind":"north","power":.62,"gap":30.,"hours":[21.,28.],"far":40000.},
	{"mhz":4.625,"ids":["mara"],"kind":"north","power":.6,"gap":40.,"hours":[20.,30.],"far":40000.,"after":["first",.6]},
	{"mhz":3.810,"ids":["voss"],"kind":"north","power":.6,"gap":45.,"hours":[21.,29.],"after":["mara",.4]},
	{"mhz":4.625,"ids":["mara2"],"kind":"north","power":.63,"gap":40.,"hours":[20.,30.],"far":40000.,"after":["mara",1.4],"docs":2},
	{"mhz":3.810,"ids":["voss2"],"kind":"north","power":.63,"gap":45.,"hours":[21.,29.],"after":["voss",1.],"docs":3},
	{"mhz":7.335,"ids":["numbers"],"kind":"north","power":.56,"gap":22.,"far":45000.,"after":["voss",.4]},
	{"mhz":4.625,"ids":["open"],"kind":"north","end":"dawn","since":[.2,4.],"power":.82,"gap":25.},
	{"mhz":4.625,"ids":["short"],"kind":"north","end":"dawn","since":[4.,99999.],"power":.82,"gap":40.,"hours":[18.,31.]},
	{"mhz":5.355,"ids":["net"],"kind":"live","end":"dawn","since":[1.,99999.],"power":.66,"gap":45.,"hours":[18.,23.]},
	{"mhz":4.625,"ids":["files"],"kind":"north","end":"truth","since":[0.,99999.],"power":.86,"gap":18.},
	{"mhz":5.355,"ids":["answer"],"kind":"live","end":"truth","since":[.8,99999.],"power":.66,"gap":50.,"hours":[19.,24.]},
	{"mhz":4.625,"ids":["farewell"],"kind":"north","end":"road","since":[.1,6.],"power":.8,"gap":40.,"hours":[19.,31.]},
	{"mhz":4.100,"ids":[],"kind":"dead","power":.6},{"mhz":6.050,"ids":[],"kind":"dead","power":.55},{"mhz":8.570,"ids":[],"kind":"dead","power":.5}]
# Whatever has a name here can be kept. The two of the first night have times of their own.
const FIRST_NIGHT:={"first":[.6,4.2,7.2,10.,13.4,16.6,17.45],"second":[.5,3.1]}
const SECOND_GAP:=4.4
const DAY:=3600.
# What a set adds to what comes in.
const GEAR:={"radio":0.,"set":.12,"field_radio":.3}
# So much of a signal is needed to make out the words, and to hear that there is something.
const CLEAR:=.42
const FAINT:=.16

var life
var game
# Kept broadcasts in the order heard: {"id","time"}. fresh: how many of them are unread.
var kept:=[]
var fresh:=0
# Which lines of which he has made out, a bit for each, and when he had them all.
var got:={}
var when_:={}
# Papers of the great story he has read (life/papers.gd).
var docs:=[]
# Everything he has read: {"about","with","time"}. given: the buildings that had a paper for
# him, dry: how often he looked in vain since the last one.
var read:=[]
var given:={}
var dry:={}
# Old wireless sets in houses that he has turned on: what is left in them.
var sets:={}
# Where the dial stood.
var mhz:=5.45
# Where EDEN is; {} until it is known.
var eden:={}
# Kinds of places around, with their distance.
var around:={}
var asked:=Vector2.INF

func setup(to):
	life=to
	game=to.game

func give_up():
	stop[0]=true
	settle()
	# Asked again the next time.
	if eden.is_empty():asked=Vector2.INF

func clear():
	give_up()
	kept=[]
	fresh=0
	got={}
	when_={}
	docs=[]
	read=[]
	given={}
	dry={}
	sets={}
	mhz=5.45
	around={}
	asked=Vector2.INF

# Another world: EDEN is somewhere else.
func forget():
	clear()
	eden={}

func pack()->Dictionary:
	return {"kept":kept,"fresh":fresh,"got":got,"when":when_,"docs":docs,"read":read,"given":given,"dry":dry,"sets":sets,"mhz":mhz,"eden":eden}

func unpack(from:Dictionary):
	forget()
	kept=from.get("kept",[]).filter(func(k):return Airtime.has(k.get("id","")))
	fresh=clampi(from.get("fresh",0),0,kept.size())
	got=from.get("got",{})
	when_=from.get("when",{})
	docs=from.get("docs",[])
	read=from.get("read",[]).filter(func(r):return r.has_all(["about","with","time"]))
	given=from.get("given",{})
	dry=from.get("dry",{})
	sets=from.get("sets",{})
	mhz=clampf(from.get("mhz",5.45),LOW,HIGH)
	eden=from.get("eden",{})
	for k in kept:if not got.has(k.id):whole(k.id,k.time)

# --- What is known ------------------------------------------------------------------------

static func all_bits(id:String)->int:
	return (1<<maxi(1,Tale.get_("cast."+id).size()-1))-1

func heard(id:String)->bool:
	return got.get(id,0)==all_bits(id)

func whole(id:String,t:float):
	got[id]=all_bits(id)
	when_[id]=t

# Heard from the first word to the last, and kept.
func keep(id:String):
	if not heard(id):whole(id,snappedf(life.time,.001))
	if kept.any(func(k):return k.id==id):return
	kept.append({"id":id,"time":snappedf(life.time,.001)})
	fresh+=1

# What he made out of it so far goes into his records; more may follow.
func note(id:String):
	if got.get(id,0)==0 or kept.any(func(k):return k.id==id):return
	kept.append({"id":id,"time":snappedf(life.time,.001)})

# One line made out. True if it was the last one missing.
func caught(id:String,line:int)->bool:
	var had=got.get(id,0)
	if had&(1<<line):return false
	got[id]=had|(1<<line)
	if not heard(id):return false
	when_[id]=snappedf(life.time,.001)
	return true

# [heading, line, line, ...]
static func words(id:String)->Array:
	return Tale.get_("cast."+id)

# The same with everything filled in that depends on the world.
func text(id:String)->Array:
	var out=words(id)
	if id!="numbers":return out
	out=out.duplicate()
	var ways=Tale.get_("numbers.ways")
	var n=Tale.get_("numbers.words")
	var at=["—",0,0] if eden.is_empty() else Eden.town(eden.p)
	out[2]=out[2]%at[0]
	out[3]=out[3]%[ways[0] if at[1]>=0 else ways[1],n[absi(at[1])]]
	out[4]=out[4]%[ways[2] if at[2]>=0 else ways[3],n[absi(at[2])]]
	return out

# "Yaz 3. gün, 22:41"
func when(t:float)->String:
	var c=life.game.climate
	var m=roundi(fposmod(t,1.)*1440.)%1440
	return "%s %d. gün, %02d:%02d"%[c.SEASONS[c.season_of(t)],int(fmod(fposmod(t,32.),8.))+1,m/60,m%60]

static func sent_on(id:String)->float:
	for s in STATIONS:if id in s.ids:return s.mhz
	return 0.

static func written(f:float)->String:
	return ("%.3f"%f).replace(".",",")

# --- To be read again ---------------------------------------------------------------------

# [{"head","sub","text"}], oldest first. What he did not make out is left open.
func entries()->Array:
	var out=[]
	for k in kept:
		var w=text(k.id)
		var lines=[]
		for i in range(1,w.size()):lines.append(w[i] if got.get(k.id,0)&(1<<(i-1)) else Tale.say("dial.lost"))
		out.append({"head":w[0],"sub":"%s  ·  %s MHz"%[when(k.time),written(sent_on(k.id))],"text":lines})
	return out

# --- On the air ---------------------------------------------------------------------------

const LOW:=3.
const HIGH:=9.

# Whether it is sent now, whatever arrives of it.
func on_air(s:Dictionary,gear:float)->bool:
	if not life.fate.on_air(s):return false
	var c=game.climate
	if s.has("hours"):
		var h=c.hour_of(life.time)
		if not (h>=s.hours[0] and h<s.hours[1] or h+24.<s.hours[1]):return false
	if s.get("gear",0.)>gear:return false
	if s.get("sky","")=="calm" and (c.severe>.1 or c.storm>.25):return false
	if s.has("place") and not s.place.any(func(k):return around.has(k)):return false
	if s.get("docs",0)>docs.size():return false
	if s.has("after") and (not heard(s.after[0]) or life.time-when_.get(s.after[0],-99.)<s.after[1]):return false
	match s.kind:
		"north":
			# Said once and heard to the end, it gives way to what comes after it.
			if s.ids==["first","second"] and heard("first") and heard("second"):return false
			if s.ids==["mara"] and heard("mara") and life.time-when_.get("mara",0.)>3.:return false
			if s.ids==["numbers"] and eden.is_empty():return false
		"live":
			if s.ids.size()>1 and speaker(s)=="":return false
	return true

# Living voices are rare: one evening in four, each says a thing once.
func speaker(s:Dictionary)->String:
	var today=floori(life.time)
	if L.hash2(today,L.SEED%9973,7301)>.27:return ""
	for id in s.ids:
		if not heard(id):return id
		if floori(when_.get(id,-9.))==today:return ""
	return ""

# What of it arrives here on such a set, 0..1.
func strength(s:Dictionary,gear:float)->float:
	var c=game.climate
	var p=life.here()
	var out:float=s.power+gear*.55
	# A mast that works again hands everything on.
	var story=life.story.state
	if story.get("fixed",false) and story.has("relay"):out+=.2*(1.-smoothstep(300.,7000.,p.distance_to(story.relay)))
	out+=clampf((L.y(p)-16.)/90.,-.05,.24)
	out+=.1*game.night()
	out-=.34*c.severe+.12*c.storm
	if life.house.inside:
		out-=.04
		if life.house.s.kind in ["bunker","vault"]:out-=.5
		# Under all that rock nothing arrives.
		if life.depths.below:return 0.
	if s.has("far") and not eden.is_empty():
		var d=p.distance_to(eden.p)
		out+=.3*(1.-smoothstep(1500.,14000.,d))-.2*smoothstep(s.far*.5,s.far,d)
	if s.has("place"):
		var near=INF
		for k in s.place:near=minf(near,around.get(k,INF))
		out-=.35*smoothstep(300.,REACH,near)
	return clampf(out,0.,1.)

# The one that is received best at this point of the dial: {"s","clear"}, {} for none.
func tuned(at:float,gear:float)->Dictionary:
	var best={}
	for s in STATIONS:
		var off=absf(s.mhz-at)
		if off>.03 or not on_air(s,gear):continue
		var k=strength(s,gear)*(1.-smoothstep(.007,.03,off))
		if k>FAINT*.5 and (best.is_empty() or k>best.clear):best={"s":s,"clear":k}
	return best

# The next one up or down the dial that can be made out, or -1.
func next(at:float,way:int,gear:float)->float:
	var best=-1.
	for s in STATIONS:
		if signf(s.mhz-at)!=way or absf(s.mhz-at)<.004 or not on_air(s,gear) or strength(s,gear)<FAINT:continue
		if best<0. or absf(s.mhz-at)<absf(best-at):best=s.mhz
	return best

static func marks(id:String)->Array:
	return FIRST_NIGHT[id] if FIRST_NIGHT.has(id) else Airtime.LINES[id]

# What is being said on it at this moment: {"id","line","t"}; line -1 between words, id ""
# in the silence after it. t: seconds into the voice.
func now(s:Dictionary)->Dictionary:
	if s.ids.is_empty():return {"id":"","line":-1,"t":0.}
	var ids=s.ids if s.kind!="live" or s.ids.size()==1 else [speaker(s)]
	var length=0.
	for id in ids:length+=marks(id)[-1]+(SECOND_GAP if ids.size()>1 else 0.)
	var t=fposmod(life.time*DAY+s.mhz*977.,length+s.gap)
	for id in ids:
		var m=marks(id)
		if t<m[-1]:
			for k in range(m.size()-2,-1,-1):if t>=m[k]:return {"id":id,"line":k,"t":t}
			return {"id":id,"line":-1,"t":t}
		t-=m[-1]+(SECOND_GAP if ids.size()>1 else 0.)
		if t<0.:break
	return {"id":"","line":-1,"t":0.}

# --- What lies around -----------------------------------------------------------------------

const REACH:=1600.
var task:=-1
var found:={}
# Its first set, the search is given up: he goes, and nobody waits for it.
var stop:=[false]

# Asked beside the game: what stands within reach, and once in a life where EDEN lies.
func seek():
	var p=life.here()
	if task>=0:
		if not WorkerThreadPool.is_task_completed(task):return
		settle()
	if p.distance_to(asked)<250. and not eden.is_empty():return
	asked=p
	var known=eden
	found={}
	stop=[false]
	var into=found
	var halt=stop
	task=WorkerThreadPool.add_task(func():into.merge(look(p,known,halt)))

static func look(p:Vector2,known:Dictionary,halt:=[false])->Dictionary:
	var out={"around":{}}
	for s in Landmark.near(Rect2(p-Vector2.ONE*REACH,Vector2.ONE*REACH*2.)):
		var d=s.p.distance_to(p)
		if d<REACH and d<out.around.get(s.kind,INF):out.around[s.kind]=d
	for kind in ["gar","halt"]:
		if halt[0]:break
		var d=Finder.railway(p,kind).distance_to(p)
		if d<REACH and d<out.around.get("station",INF):out.around.station=d
	if L.sea_distance(p)<REACH*.6 and L.salty(p):out.around.sea=maxf(0.,L.sea_distance(p))
	if known.is_empty() and not halt[0]:out.eden=Eden.find(p,halt)
	return out

func settle():
	if task<0:return
	WorkerThreadPool.wait_for_task_completion(task)
	task=-1
	around=found.get("around",{})
	if eden.is_empty() and found.has("eden"):eden=found.eden

# --- Old sets in houses ---------------------------------------------------------------------

# What is left in the batteries of the one with this number.
func left_in(key)->float:
	if sets.has(key):return sets[key]
	if life.arrival.houses.any(func(h):return h.p.distance_to(life.here())<14.):return .8
	var k=L.hash2(key.x*7+key.z,key.y*13+key.w,7307)
	return 0. if k<.4 else snappedf(.1+(k-.4)*.7,.01)
