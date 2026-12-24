extends RefCounted
# Who he was before: a trade that taught him something, what he is good and bad at, how he
# looks, and how hard the player wants it. Set once, on the page life/maker.gd draws, and kept
# with his life. Everything it changes asks here: k("carry") is 1 for an ordinary person.
const Items=preload("res://life/items.gd")
const Loot=preload("res://life/loot.gd")
# id -> [name, skills he starts with, points it leaves for traits, clothes of the trade, words]
const JOBS:={
	"none":["İşsiz",{},6,{},"Özel bir becerin yok ama özellikler için en çok puan sende"],
	"lumber":["Oduncu",{"wood":4,"build":1},1,{"top":["shirt","8b3f33"],"feet":["boots",""]},"Balta elinin uzantısı"],
	"carpenter":["Marangoz",{"build":4,"craft":2},0,{"legs":["cargo",""]},"Duvar ve kapıyı baştan kurabilirsin"],
	"farmer":["Çiftçi",{"farm":4,"cook":2},1,{"top":["shirt","6d7d4e"],"feet":["rubber",""]},"Toprağın dilinden anlarsın"],
	"cook":["Aşçı",{"cook":5,"fish":1},2,{"top":["shirt","e2dccd"]},"Az malzemeyle doyurur, keyif verirsin"],
	"nurse":["Hemşire",{"care":5},1,{"top":["shirt","7fa7a6"]},"Yarayı temiz sarar, soğukkanlı kalırsın"],
	"motor":["Tamirci",{"motor":4,"craft":2},0,{"top":["shirt","3f4f63"],"legs":["cargo",""],"feet":["boots",""]},"Düz kontağı ve motoru bilirsin"],
	"hunter":["Avcı",{"hunt":4,"sneak":2},0,{"top":["shirt","5a5f3c"],"legs":["cargo",""],"feet":["boots",""]},"İz sürer, sessiz yürürsün"],
	"fisher":["Balıkçı",{"fish":5,"build":1},2,{"feet":["rubber",""],"top":["sweater","35485c"]},"Suyu ve balığı tanırsın"],
	"police":["Polis",{"fight":4,"sneak":1},-1,{"top":["shirt","4a6482"],"feet":["boots",""]},"Silah tutmuş, korkuya alışmışsın"],
	"smith":["Demirci",{"craft":5},0,{"top":["tee","4c4a48"],"feet":["boots",""]},"Demiri dövmek için beklemen gerekmez"],
	"teacher":["Öğretmen",{"craft":1,"care":1,"farm":1,"cook":1},3,{"top":["sweater","7a4a4a"]},"Her şeyden biraz bilir, kitabı çabuk bitirirsin"]}
# id -> [name, points (above 0 it costs, below 0 it gives), what it changes, words, opposite]
const TRAITS:={
	"strong":["Güçlü",4,{"carry":1.25,"harm":1.18},"%25 çok taşır, sert vurursun","weak"],
	"runner":["Atlet",4,{"wind":1.35},"Nefesin üçte bir uzun yeter","short"],
	"tough":["Dayanıklı",3,{"mend":1.35,"cold":1.6},"Yaran çabuk kapanır, zor üşütürsün","frail"],
	"brave":["Soğukkanlı",3,{"fear":.6},"Kolay kolay paniğe kapılmazsın","timid"],
	"handy":["Eli yatkın",3,{"work":.85},"Her iş biraz çabuk biter","clumsy"],
	"quick":["Çabuk öğrenen",4,{"learn":1.35},"Beceriler çabuk yükselir","slow"],
	"keen":["Keskin göz",2,{"aim":.75,"sight":1.25},"İyi nişan alır, haritada uzağı görürsün","myopic"],
	"quiet":["Hafif adım",2,{"noise":.7},"Adımların az duyulur","heavy"],
	"wakeful":["Az uyuyan",2,{"sleep":.8},"Geç yorulursun","sleepy"],
	"frugal":["Az yiyen",2,{"food":.82},"Yemek uzun yeter","greedy"],
	"warm":["Soğuğa alışık",2,{"coat":.3},"Bir hırka fazla giymiş gibisin","chilly"],
	"weak":["Zayıf",-4,{"carry":.8,"harm":.85},"Az taşır, hafif vurursun","strong"],
	"short":["Nefessiz",-4,{"wind":.72},"Koşunca çabuk tıkanırsın","runner"],
	"frail":["Hastalıklı",-3,{"mend":.72,"cold":.6},"Yaran geç kapanır, çabuk üşütürsün","tough"],
	"timid":["Korkak",-3,{"fear":1.5},"Zombi görünce elin ayağın dolaşır","brave"],
	"clumsy":["Sakar",-2,{"work":1.12,"glass":1.5},"İşin uzun sürer, elini çabuk kesersin","handy"],
	"slow":["Geç öğrenen",-3,{"learn":.72},"Beceriler yavaş yükselir","quick"],
	"myopic":["Miyop",-2,{"aim":1.35,"sight":.8},"Uzağı seçemez, nişanı şaşırırsın","keen"],
	"heavy":["Ağır adım",-2,{"noise":1.35},"Adımların uzaktan duyulur","quiet"],
	"sleepy":["Uykucu",-2,{"sleep":1.25},"Çabuk yorulursun","wakeful"],
	"greedy":["Obur",-2,{"food":1.22},"Çabuk acıkırsın","frugal"],
	"chilly":["Üşüyen",-2,{"coat":-.22},"Soğuk içine işler","warm"]}
const SKINS:=["e0b08a","c98f68","b07a52","8a5a3a","6a4530"]
const HAIRS:=["1f1612","4a3020","8a5a30","c9a05a","8f8a84"]
const TOPS:=["b8483c","3f6f8f","5c7a48","c49a3c","5a5560","d8d0c0"]
# How he is built, by the number a look keeps: names of life/figure.gd BUILDS.
const SHAPES:=["plain","slim","broad","heavy","old"]
# How the world is: each row's choices are [name, what it changes].
const RULES:={
	"dead":["ZOMBİ",[["Yok",{"dead":0.}],["Az",{"dead":.5}],["Normal",{}],["Çok",{"dead":1.7}]]],
	"goods":["EŞYA",[["Az",{"goods":.6}],["Normal",{}],["Bol",{"goods":1.6}]]],
	"needs":["AÇLIK, SUSUZLUK",[["Yavaş",{"food":.75,"water":.75}],["Normal",{}],["Hızlı",{"food":1.25,"water":1.25}]]],
	"rob":["HAYDUT",[["Yok",{"rob":0.}],["Normal",{}],["Çok",{"rob":1.8}]]],
	"growth":["ÖĞRENME",[["Yavaş",{"learn":.7}],["Normal",{}],["Hızlı",{"learn":1.6}]]]}
const MIDDLE:={"dead":2,"goods":1,"needs":1,"rob":1,"growth":1}
const LEVELS:=[["KOLAY",{"dead":1,"goods":2,"needs":0,"rob":0,"growth":2},"Az zombi, bol eşya. Dünyayı tanımak için"],["NORMAL",MIDDLE,"Oyunun kurulduğu denge"],["ZOR",{"dead":3,"goods":0,"needs":2,"rob":2,"growth":1},"Kalabalık, boş dolaplar, çabuk gelen açlık"]]

var life
var job:="none"
var traits=[]
var rules=MIDDLE.duplicate()
var look=plain_look()
var sums={}

func setup(to):life=to

static func plain_look()->Dictionary:
	return {"skin":1,"hair":0,"long":false,"style":0,"woman":false,"beard":1,"top":0,"build":0}

func clear():
	job="none"
	traits=[]
	rules=MIDDLE.duplicate()
	look=plain_look()
	sums={}

func pack()->Dictionary:
	return {"job":job,"traits":traits,"rules":rules,"look":look}

# A life from before there was a choice belongs to an ordinary person.
func unpack(from:Dictionary):
	clear()
	if JOBS.has(from.get("job","")):job=from.job
	traits=from.get("traits",[]).filter(func(t):return TRAITS.has(t))
	rules.merge(from.get("rules",{}),true)
	look.merge(from.get("look",{}),true)
	if look.long and look.style==0:look.style=1
	add_up()

# --- Choosing ---------------------------------------------------------------------------

func points()->int:
	var n=JOBS[job][2]
	for t in traits:n-=TRAITS[t][1]
	return n

func can_take(t:String)->bool:
	return not traits.has(TRAITS[t][4]) and points()>=TRAITS[t][1]

# Taking back what gave points may leave too few for the rest: then it stays.
func toggle(t:String)->bool:
	if traits.has(t):
		if points()+TRAITS[t][1]<0:return false
		traits.erase(t)
	elif can_take(t):traits.append(t)
	else:return false
	add_up()
	return true

func choose(what:String):
	job=what
	# A trade that leaves fewer points: the last of what cost some goes.
	while points()<0:
		var dear=traits.filter(func(t):return TRAITS[t][1]>0)
		if dear.is_empty():break
		traits.erase(dear.back())
	add_up()

func level()->int:
	for k in LEVELS.size():
		if LEVELS[k][1]==rules:return k
	return -1

func add_up():
	sums={}
	for part in traits.map(func(t):return TRAITS[t][2])+RULES.keys().map(func(r):return RULES[r][1][clampi(rules[r],0,RULES[r][1].size()-1)][1]):
		for what in part:sums[what]=k(what)*part[what] if what!="coat" else sums.get("coat",0.)+part[what]

# --- What it changes --------------------------------------------------------------------

func k(what:String)->float:
	return sums.get(what,1.)

func coat()->float:
	return sums.get("coat",0.)

# The body carries its own share: it knows nothing of who he is.
func shape(body):
	body.appetite=k("food")
	body.thirst=k("water")
	body.drowse=k("sleep")
	body.mend=k("mend")
	body.wind=k("wind")
	body.hardy=coat()

# At the very beginning of a life.
func begin(body,skills):
	add_up()
	for s in JOBS[job][1]:skills.at_least(s,JOBS[job][1][s])
	body.limit*=k("cold")
	shape(body)
	for slot in JOBS[job][3]:
		var w=JOBS[job][3][slot]
		body.worn[slot]=Items.make(w[0],1,{"tint":w[1]} if w[1]!="" else {})

# A plain shirt in the colour he chose, unless the trade has its own.
func tint(worn:Dictionary):
	if not JOBS[job][3].has("top") and worn.get("top")!=null:worn.top.tint=TOPS[look.top]

# Books of the trade come easy to a teacher.
func reads()->float:
	return 1.8 if job=="teacher" else 1.

func steady()->float:
	return k("fear")*(.75 if job in ["nurse","police"] else 1.)

# Out of what a place holds, as much as the rules leave; the same each time.
func portion(things:Array,p:Vector2,salt:int)->Array:
	var g=k("goods")
	if is_equal_approx(g,1.) or things.is_empty():return things
	var r=Loot.dice(p,9000+salt)
	if g<1.:return things.filter(func(_i):return r.randf()<g)
	var out=things.duplicate()
	for i in things:
		if r.randf()>=g-1.:continue
		var d=Items.DEF[i.id]
		if d.has("own") or d.has("slot") or i.has("left") or i.has("full") or i.has("fuel") or i.has("name") or i.has("charge") or i.has("health") or i.has("air") or i.has("load"):continue
		i.n+=maxi(1,ceili(i.n*.5))
	return out

# On the figure of whoever walks.
func paint(figure):
	colour(figure,look)

static func colour(figure,look:Dictionary):
	figure.tone=Color(SKINS[look.skin])
	figure.long=look.long
	figure.style=look.get("style",1 if look.long else 0)
	figure.woman=look.get("woman",false)
	figure.form(SHAPES[look.get("build",0)])
	if look.get("build",0)==0:figure.girth=look.get("fat",0.)
	figure.bearded=look.beard==2 and not figure.woman
	var h=Color(HAIRS[look.hair])
	figure.material.set_shader_parameter("hair",Vector3(h.r,h.g,h.b))
	figure.material.set_shader_parameter("beard",0. if figure.woman else [0.,.5,1.][look.beard])

static func plain(figure):
	figure.tone=Color(SKINS[1])
	figure.long=false
	figure.style=0
	figure.woman=false
	figure.bearded=false
	figure.form("plain")
	figure.material.set_shader_parameter("hair",Vector3(.12,.085,.07))
	figure.material.set_shader_parameter("beard",.5)
