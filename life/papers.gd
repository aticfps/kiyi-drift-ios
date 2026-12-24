extends RefCounted
# Papers with something on them, and where they turn up. Three kinds:
#   "town.<tale>.<step>.<way>"  what became of the town he is in (world/chronicle.gd)
#   "place.<where>.<n>"         what was written at an airport, a hospital, on a motorway
#   "doc.<id>"                  what was meant to stay secret; these make sense in an order,
#                               so the next one he has not read lies in whichever fitting
#                               place he searches next. None can be missed or lost.
# What he has read is kept in life/saga.gd and stands on the page KAYITLAR.
const L=preload("res://world/land.gd")
const Tale=preload("res://life/tale.gd")
const Chronicle=preload("res://world/chronicle.gd")
const Eden=preload("res://world/eden.gd")
# In which kinds of buildings and things out of doors what lies.
const PLACES:={
	"airport":["airport","plane","hangar","control","luggage"],"rail":["station_hall","coach","engine","wagon"],"port":["container"],"ship":["ship"],
	"hospital":["hospital","health","vet"],"road":["car"],"fair":["arcade","ghost","reptile","kiosk"],"army":["barracks","hq","bunker","vault","army_truck","army_tent","army_box","copter","gatehouse"],
	"mast":["control","radio"],"school":["school","university"],"police":["police","court"],"hall":["townhall","post"],"library":["library","museum"],"stay":["hotel","otogar","long_coach"]}
# In order: id, where it may lie (keys of PLACES).
const DOCS:=[
	["memo",["hospital","hall","police"]],
	["plan",["hall","police","army","rail"]],
	["manifest",["airport","rail","port","stay","ship"]],
	["supply",["port","rail","airport","army","ship"]],
	["convoy",["army","road","police"]],
	["ashcroft",["hospital","army","library","hall"]],
	["voss",["army","police","mast"]],
	["gate",["army","mast"]],
	["map",["army","library","mast","hall"]]]
# How likely a paper lies where he looks: at first, and more for every time there was none.
const SECRET:=[.16,.07]
const PLAIN:=[.13,.05]
# Pieces of furniture that nobody keeps a paper in.
const NEVER:=["fridge","freezer","cooler","stove","range","washer","produce","woodstove","jugs","cans","welder","bike","ballrack","gunrack"]

var life
var saga
# Its own, so that nothing else falls differently.
var dice:=RandomNumberGenerator.new()

func setup(to):
	life=to
	saga=to.saga

static func paper(about:String,with:={})->Dictionary:
	return {"id":"letter","n":1,"about":about,"with":with}

static func where(kinds:Array)->Array:
	var out=[]
	for w in PLACES:if kinds.any(func(k):return k in PLACES[w]):out.append(w)
	return out

# What he finds besides everything else on searching something for the first time.
# kinds: what the building or thing is, and the room. key: the building, one paper from each.
func at(kinds:Array,p:Vector2,key,lived:=false)->Dictionary:
	if lived or life.creative.on or kinds.any(func(k):return k in NEVER):return {}
	var spots=where(kinds)
	var town=L.nearest_node(p)
	if not town.is_empty() and p.distance_to(town.p)>town.radius+60.:town={}
	if spots.has("road") and not town.is_empty():spots.erase("road")
	var secret=next_secret(spots)
	if secret!="" and not saga.given.has(["doc",key]) and lucky(SECRET,"doc"):
		saga.given[["doc",key]]=true
		return paper("doc."+secret,names(town,p))
	if saga.given.has(key):return {}
	var about=""
	if not spots.is_empty():about=unread_of(spots,p)
	if about=="" and not town.is_empty():about=unread_in(town)
	if about=="" or not lucky(PLAIN,"any"):return {}
	saga.given[key]=true
	return paper(about,names(town,p))

func lucky(odds:Array,what:String)->bool:
	var dry=saga.dry.get(what,0)
	var hit=dice.randf()<odds[0]+odds[1]*dry
	saga.dry[what]=0 if hit else dry+1
	return hit

# The first of the secret ones he has not got yet, if it can lie here.
func next_secret(spots:Array)->String:
	for d in DOCS:
		if saga.docs.has(d[0]) or held("doc."+d[0]):continue
		if d[0]=="map" and saga.eden.is_empty():
			saga.seek()
			return ""
		return d[0] if d[1].any(func(w):return w in spots) else ""
	return ""

# The next of them wherever it lies: somebody hands it to him.
func any_secret()->String:
	for d in DOCS:
		if saga.docs.has(d[0]) or held("doc."+d[0]):continue
		return "" if d[0]=="map" and saga.eden.is_empty() else d[0]
	return ""

func held(about:String)->bool:
	return life.bag.any(func(i):return i.id=="letter" and i.about is String and i.about==about)

func unread_of(spots:Array,p:Vector2)->String:
	for w in spots:
		var n=Tale.get_("place."+w).size()
		var first=absi(hash(Vector3i(roundi(p.x),roundi(p.y),L.SEED)))%n
		for k in n:
			var about="place.%s.%d"%[w,(first+k)%n]
			if not known(about) and not held(about):return about
	return ""

# The next step of this town's own story, "" when he knows it all.
func unread_in(town:Dictionary)->String:
	var c=Chronicle.of(town)
	for step in 3:
		var way=int(L.hash2(town.cell.x,town.cell.y,7430+step)*2.)
		var about="town.left.%d"%way if step==1 and c.left else "town.%s.%d.%d"%[c.tale,step,way]
		if not known(about,town.name) and not held(about):return about
	return ""

func known(about,name:="")->bool:
	return saga.read.any(func(r):return r.about is String and r.about==about and (name=="" or r.with.get("town","")==name))

# The names that stand in it.
func names(town:Dictionary,p:Vector2)->Dictionary:
	if town.is_empty():town=L.nearest_node(p)
	if town.is_empty():return {"town":"—","next":"—","a":"Alice","b":"Ben","l1":"—","l2":"—","l3":"—"}
	var c=Chronicle.of(town)
	var out={"town":town.name,"next":Chronicle.next(town),"a":c.a,"b":c.b}
	var far=Chronicle.around(p,8).filter(Chronicle.left_out)
	for k in 3:out["l%d"%(k+1)]=far[k].name if k<far.size() else "—"
	if not saga.eden.is_empty():
		var e=Eden.town(saga.eden.p)
		var ways=Tale.get_("numbers.ways")
		out.merge({"e":e[0],"north":ways[0 if e[1]>=0 else 1],"n":absi(e[1]),"east":ways[2 if e[2]>=0 else 3],"m":absi(e[2])})
	return out

# --- Reading ------------------------------------------------------------------------------

func note(item:Dictionary):
	var with=item.get("with",{})
	if saga.read.any(func(r):return str(r.about)==str(item.about) and r.with.get("town","")==with.get("town","")):return
	saga.read.append({"about":item.about,"with":with,"time":snappedf(life.time,.001)})
	if item.about is String and item.about.begins_with("doc."):
		var id=item.about.trim_prefix("doc.")
		if not id in saga.docs:saga.docs.append(id)
		life.deeds.some("papers",id)
	if saga.read.size()==1:life.say(Tale.say("papers.kept"),7.)

# [{"head","sub","text"}] of all he has read, the newest last.
func entries()->Array:
	return saga.read.map(func(r):
		var leaf=Tale.leaf(r.about,r.with)
		var place=r.with.get("town","")
		return {"head":leaf[0],"sub":saga.when(r.time) if place=="" else "%s  ·  %s"%[place,saga.when(r.time)],"text":[leaf[1]]})

# --- The board at the way into a town -----------------------------------------------------

func board(p:Vector2)->Dictionary:
	var o=Chronicle.board(L.nearest_node(p))
	return o if not o.is_empty() and o.p.distance_to(p)<2.9 else {}

func offers(p:Vector2)->Array:
	if life.creative.on or L.nearest_node(p).is_empty():return []
	var o=board(p)
	return [] if o.is_empty() else [life.offer("notice",Tale.say("papers.read"),Tale.say("papers.board"),o)]

func read_board(o:Dictionary):
	var n=Tale.get_("notice")[Chronicle.of(o.town).tale]
	var with=names(o.town,o.p)
	life.game.hud.life_screen.open_page(n[0],[n[2].format(with)])
