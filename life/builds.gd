extends Node3D
# What a survivor builds: fences, walls, doors, roofs, a palisade, a tower, a hearth, a bunk.
# Pieces stand on a grid of CELL metres that lies along the world's axes: walls on the edges
# of its cells, roofs and furniture in them. Each goes up in steps, one load of material and
# some work at a time. Walls that close, under a roof, make a room that keeps warmth.
const L=preload("res://world/land.gd")
const Items=preload("res://life/items.gd")
const Batch=preload("res://world/batch.gd")
const Flora=preload("res://world/flora.gd")
const Shelter=preload("res://life/shelter.gd")
const Forage=preload("res://life/forage.gd")
const CELL:=2.
# From the ground to the eaves.
const TALL:=2.2
const LOOKOUT:=3.1
# Third number of a key: what part of the cell a piece takes. ALONG and ACROSS are the edges
# at the low z and the low x of the cell.
enum {ALONG,ACROSS,ROOF,STAND}
# Material in heaps this close is at hand.
const REACH:=6.
const NEAR:=1.75
# steps: what each takes. hours: of work for one step. tight: how much wind it stops when
# whole. leak: heat it lets through, W per K. mass: how long it stays warm. wear: share lost
# in a day, torn: in an hour of severe storm. tool: without it nothing goes up.
const KIND:={
	"fence":{"name":"Çit","on":"edge","steps":[[["stick",3]],[["stick",3],["cord",1]],[["stick",4]]],"hours":.12,"tall":1.15,"tight":0.,"leak":0.,"mass":0.,"wear":.005,"torn":.045,"tool":"","sound":"wood","note":"Bahçeyi ayırır, hafif ve hızlı"},
	"wattle":{"name":"Örme duvar","on":"edge","steps":[[["stick",5],["cord",1]],[["withy",5]],[["withy",5]],[["withy",5]]],"hours":.35,"tall":2.15,"tight":.5,"leak":8.,"mass":.6,"wear":.004,"torn":.03,"tool":"knife","sound":"snap","note":"Yalnız dal ister; kille sıvanınca rüzgâr geçirmez"},
	"logs":{"name":"Kütük duvar","on":"edge","steps":[[["log",1]],[["log",1]],[["log",1]],[["log",1]],[["log",1]],[["log",1]],[["log",1]]],"hours":.3,"tall":2.2,"tight":.74,"leak":4.,"mass":3.2,"wear":.0012,"torn":.012,"tool":"axe","sound":"chop","note":"Ağır ve sağlam, ısıyı uzun süre tutar"},
	"door":{"name":"Kapı","on":"edge","steps":[[["log",2]],[["log",1],["stick",3],["cord",1]],[["log",1],["cord",2]]],"hours":.6,"tall":2.15,"tight":.8,"leak":7.,"mass":.8,"wear":.002,"torn":.016,"tool":"axe","sound":"chop","note":"Açılır kapanır; evde de surda da kullanılır"},
	"stone":{"name":"Taş duvar","on":"edge","steps":[[["stone",5]],[["stone",5]],[["stone",4]],[["stone",4]],[["stone",4]]],"hours":.4,"tall":1.6,"tight":.55,"leak":9.,"mass":4.5,"wear":.0003,"torn":.002,"tool":"","sound":"knap","note":"Fırtınadan etkilenmez, bel hizasını aşar"},
	"palisade":{"name":"Kazık sur","on":"edge","steps":[[["log",1]],[["log",1]],[["log",1]],[["log",1]],[["log",1]],[["log",1]],[["log",1],["cord",1]]],"hours":.45,"tall":2.9,"tight":.45,"leak":6.,"mass":1.5,"wear":.0015,"torn":.01,"tool":"axe","sound":"chop","note":"Toprağa gömülü sivri kütükler, üç metre"},
	"roof":{"name":"Çatı","on":"cell","steps":[[["log",1]],[["stick",5],["cord",1]],[["thatch",7]],[["thatch",7]],[["thatch",7]]],"hours":.4,"tall":TALL,"tight":0.,"leak":3.,"mass":.3,"wear":.007,"torn":.05,"tool":"","sound":"rustle","note":"Bitmiş bir duvara en çok bir göz uzakta; yapraklı dal ya da ot örtülür"},
	"tower":{"name":"Gözcü kulesi","on":"cell","steps":[[["log",2]],[["log",2]],[["log",2],["cord",2]],[["log",2]],[["stick",8],["cord",2]]],"hours":.8,"tall":4.1,"tight":0.,"leak":0.,"mass":0.,"wear":.002,"torn":.02,"tool":"axe","sound":"chop","note":"Üstüne çıkınca çok daha uzağı görürsün"},
	"hearth":{"name":"Taş ocak","on":"cell","steps":[[["stone",6]],[["stone",6]]],"hours":.35,"tall":.5,"tight":0.,"leak":0.,"mass":1.2,"wear":0.,"torn":0.,"tool":"","sound":"knap","note":"Çatı altında ateş ancak ocakta yanar"},
	"bunk":{"name":"Sedir","on":"cell","steps":[[["log",1],["stick",4]],[["thatch",6]]],"hours":.4,"tall":.45,"tight":0.,"leak":0.,"mass":0.,"wear":.006,"torn":0.,"tool":"axe","sound":"wood","note":"Yerden yüksek yatak: daha derin uyku"},
	"bench":{"name":"Çalışma masası","on":"cell","steps":[[["stick",4],["cord",1]],[["stick",5],["cord",1],["stone",2]]],"hours":.3,"tall":.85,"tight":0.,"leak":0.,"mass":0.,"wear":.003,"torn":.012,"tool":"knife","sound":"wood","note":"Meşale, yay, olta ve giysi bunun başında yapılır; yakındaki sandıktan da malzeme alır"},
	"bed":{"name":"Tarla yatağı","on":"cell","steps":[[]],"hours":.9,"tall":.1,"tight":0.,"leak":0.,"mass":0.,"wear":0.,"torn":0.,"tool":"spade","sound":"rustle","note":"Dört metrekare çapalanmış toprak; tohum ekilir"},
	"trough":{"name":"Yalak","on":"cell","steps":[[["log",1]],[["log",1]]],"hours":.7,"tall":.5,"tight":0.,"leak":0.,"mass":0.,"wear":.002,"torn":.002,"tool":"axe","sound":"chop","note":"60 litre yağmur toplar; hayvan içer, kova dolar"},
	"chest":{"name":"Sandık","on":"cell","steps":[[["log",1]],[["log",1],["cord",1]]],"hours":.5,"tall":.6,"tight":0.,"leak":0.,"mass":0.,"wear":.001,"torn":0.,"tool":"axe","sound":"wood","note":"120 kilo eşya alır"},
	"scarecrow":{"name":"Korkuluk","on":"cell","steps":[[["stick",3],["cord",1],["grass",4]]],"hours":.3,"tall":1.8,"tight":0.,"leak":0.,"mass":0.,"wear":.01,"torn":.06,"tool":"","sound":"rustle","note":"Dokuz metre içindeki tarladan hayvanı uzak tutar"},
	"coop":{"name":"Kümes","on":"cell","steps":[[["log",1]],[["log",2],["cord",1]],[["stick",6],["cord",1]]],"hours":.8,"tall":1.2,"tight":0.,"leak":0.,"mass":0.,"wear":.002,"torn":.01,"tool":"axe","sound":"chop","note":"Sekiz tavuk geceler; yumurta burada birikir"},
	"feeder":{"name":"Yemlik","on":"cell","steps":[[["stick",5],["cord",1]],[["stick",6],["cord",1]]],"hours":.4,"tall":.95,"tight":0.,"leak":0.,"mass":0.,"wear":.003,"torn":.01,"tool":"","sound":"wood","note":"30 kilo yem alır, kışın hayvanı besler"},
	"generator":{"name":"Jeneratör","on":"cell","steps":[[["generator",1]]],"hours":.15,"tall":.6,"tight":0.,"leak":0.,"mass":0.,"wear":0.,"torn":0.,"tool":"","sound":"wood","note":"16 metre içindeki aletlere elektrik; gürültülü, benzin yakar"},
	"lamp":{"name":"Lamba direği","on":"cell","steps":[[["log",1]],[["bulb",1],["wire",1]]],"hours":.35,"tall":2.6,"tight":0.,"leak":0.,"mass":0.,"wear":.001,"torn":.004,"tool":"","sound":"wood","note":"Geceyi aydınlatır, zombiler de görür"},
	"fridge":{"name":"Buzdolabı","on":"cell","steps":[[["coolbox",1],["wire",1]]],"hours":.2,"tall":1.,"tight":0.,"leak":0.,"mass":0.,"wear":0.,"torn":.002,"tool":"","sound":"wood","note":"Elektrik varken yiyecek sekiz kat uzun dayanır"},
	"heater":{"name":"Elektrikli soba","on":"cell","steps":[[["heater",1],["wire",1]]],"hours":.15,"tall":.5,"tight":0.,"leak":0.,"mass":0.,"wear":0.,"torn":.002,"tool":"","sound":"wood","note":"Kapalı evi dumansız ısıtır, çok yakıt yedirir"},
	"vat":{"name":"Sepi teknesi","on":"cell","steps":[[["log",1]],[["log",1]]],"hours":.8,"tall":.7,"tight":0.,"leak":0.,"mass":0.,"wear":.001,"torn":0.,"tool":"axe","sound":"chop","note":"Kazınmış deri, ağaç kabuğu ve suyla iki günde kösele olur"},
	"pit":{"name":"Kömür çukuru","on":"cell","steps":[[]],"hours":.7,"tall":.3,"tight":0.,"leak":0.,"mass":0.,"wear":0.,"torn":0.,"tool":"spade","sound":"rustle","note":"Üstü örtülü tomruk on iki saatte kömür olur"},
	"kiln":{"name":"Çömlek fırını","on":"cell","steps":[[["stone",8]],[["stone",6],["clay",3]],[["clay",4],["grass",3]]],"hours":.5,"tall":1.3,"tight":0.,"leak":0.,"mass":0.,"wear":.001,"torn":0.,"tool":"","sound":"knap","note":"Kuru çömlek, testi, küp ve tuğla pişirir"},
	"forge":{"name":"Demirci ocağı","on":"cell","steps":[[["stone",8]],[["stone",4],["clay",3]],[["log",1],["stone",2]],[["leather",1],["stick",3]]],"hours":.6,"tall":1.,"tight":0.,"leak":0.,"mass":0.,"wear":.001,"torn":0.,"tool":"","sound":"knap","note":"Körüklü ocak ve örs: kömürle hurda demiri döver"},
	"planks":{"name":"Tahta duvar","on":"edge","steps":[[["stick",4],["nail",4]],[["plank",3],["nail",6]],[["plank",3],["nail",6]]],"hours":.3,"tall":2.2,"tight":.86,"leak":5.5,"mass":1.,"wear":.0012,"torn":.014,"tool":"hammer","sound":"wood","note":"Çabuk yükselir, rüzgâr geçirmez, kütükten hafif"},
	"bricks":{"name":"Tuğla duvar","on":"edge","steps":[[["brick",8],["clay",1]],[["brick",8],["clay",1]],[["brick",8],["clay",1]],[["brick",8],["clay",1]]],"hours":.5,"tall":2.2,"tight":.95,"leak":4.2,"mass":4.8,"wear":.0002,"torn":.001,"tool":"","sound":"knap","note":"En sağlam ev duvarı: fırtına işlemez, ısıyı tutar"},
	"solar":{"name":"Güneş paneli","on":"cell","steps":[[["solar",1],["wire",1]]],"hours":.3,"tall":1.2,"tight":0.,"leak":0.,"mass":0.,"wear":.0004,"torn":.01,"tool":"","sound":"wood","note":"Sessiz ve yakıtsız: 16 metre içindeki lamba ve buzdolabına yeter"}}
# What has to be learned before a site of it can be marked out: [skill, step].
const RANK:={"wattle":["build",1],"door":["build",1],"roof":["build",1],"bunk":["build",1],"chest":["build",1],"stone":["build",1],"pit":["build",1],"vat":["build",1],"trough":["build",1],"feeder":["build",1],
	"logs":["build",2],"planks":["build",2],"kiln":["build",2],"coop":["build",2],"palisade":["build",3],"forge":["build",3],"tower":["build",3],"bricks":["build",4],
	"generator":["motor",1],"lamp":["motor",1],"fridge":["motor",2],"heater":["motor",2],"solar":["electro",4]}
# Nobody takes these down with bare hands.
const FAST:=["logs","stone","palisade","bricks","planks","door","tower","forge","kiln","chest","trough","coop","vat"]
const YARD:=["bed","trough","chest","scarecrow","coop","feeder"]
const Stock=preload("res://life/stock.gd")
const Power=preload("res://life/power.gd")
# What hangs on a generator, and all that stands on open ground.
const ELECTRIC:=["generator","solar","lamp","fridge","heater"]
const WORKSHOP:=["vat","pit","kiln","forge"]
const GROUND:=["vat","pit","kiln","forge","bed","trough","chest","scarecrow","coop","feeder","generator","solar","lamp","fridge","heater"]
const Farm=preload("res://life/farm.gd")
const Stations=preload("res://life/stations.gd")
const ORDER:=["bench","vat","pit","kiln","forge","fence","wattle","logs","planks","bricks","door","roof","hearth","bunk","stone","palisade","tower"]
# Clay pressed into a wall, twice, and what it does.
const DAUB:=[["clay",2],["grass",1]]
const DAUBED:=["wattle","logs","door","palisade","stone"]
const WHOLE:=.94
const MEND:=.34
const LOG:=Color("5a3d28")
const WOOD:=Color("b98f5c")
const CLAY:=Color("9a8462")
const STONE:=Color("85847c")
const STICK:=Color("6b4c33")
# A house of more cells than this is a yard.
const ROOMY:=30
const NEXT:=[Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)]
const BLOCK:=8

var life
var game
var mat:ShaderMaterial
# Vector3i key -> {kind, at, n: steps done, hp 0..1, daub 0..2, level, open, turn, day}
var pieces={}
# First cell of a room -> [degrees it is warmer than outside, day]
var heat={}
var version:=0
# What is being placed, where it would go, and whether it can.
var placing:=""
var spot:=Vector3i.ZERO
var fine:=false
var turned:=0
var ghost:MeshInstance3D
var shapes={}
var parts={}
var blocks={}
var stale={}
var caps={}
var roof_of={}
# Roof cells as last drawn: cell -> [what it looked like, Batch]
var thatch={}
var rooms={}
var known:=-1
var under:=-1
var last_level:=0.

func setup(to):
	life=to
	game=to.game
	mat=game.scene.mat.duplicate()
	mat.set_shader_parameter("open_from",.22)
	ghost=MeshInstance3D.new()
	var m=StandardMaterial3D.new()
	m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	ghost.material_override=m
	ghost.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ghost)
	ghost.hide()

func warm(aim:Vector3):
	var b=Batch.new()
	b.box(Vector3.ZERO,Vector3.ONE*.0005,Color.BLACK)
	ghost.mesh=b.mesh()
	ghost.position=aim
	ghost.show()
	var speck=b.put(self,mat)
	speck.position=aim
	speck.name="speck"

func cool():
	ghost.hide()
	if has_node("speck"):get_node("speck").queue_free()

func clear():
	pieces.clear()
	heat.clear()
	parts.clear()
	thatch.clear()
	shapes.clear()
	solid=[]
	for k in blocks:blocks[k].queue_free()
	blocks.clear()
	for k in caps:caps[k].queue_free()
	caps.clear()
	stale.clear()
	placing=""
	ghost.hide()
	version+=1
	if game!=null:
		for m in [game.scene.mat,game.scene.sward]:m.set_shader_parameter("cleared_at",Vector3.ZERO)

func pack()->Dictionary:
	for k in pieces:pieces[k].hp=snappedf(pieces[k].hp,.000001)
	for k in heat:heat[k]=[snappedf(heat[k][0],.0001),snappedf(heat[k][1],.001)]
	return {"pieces":pieces.values(),"heat":heat}

func unpack(from:Dictionary):
	clear()
	for p in from.get("pieces",[]):pieces[p.at]=p.duplicate()
	heat=from.get("heat",{}).duplicate(true)
	for k in pieces:touch(k)

# --- The grid ---------------------------------------------------------------------------

static func cell_of(p:Vector2)->Vector2i:
	return Vector2i((p/CELL).floor())

static func middle(k:Vector3i)->Vector2:
	var c=Vector2(k.x,k.y)*CELL
	return c+(Vector2(CELL*.5,0.) if k.z==ALONG else (Vector2(0.,CELL*.5) if k.z==ACROSS else Vector2.ONE*CELL*.5))

static func ends(k:Vector3i)->Array:
	var a=Vector2(k.x,k.y)*CELL
	return [a,a+(Vector2(CELL,0.) if k.z==ALONG else Vector2(0.,CELL))]

# The edge between a cell and its neighbour.
static func edge(c:Vector2i,step:Vector2i)->Vector3i:
	if step.x==1:return Vector3i(c.x+1,c.y,ACROSS)
	if step.x==-1:return Vector3i(c.x,c.y,ACROSS)
	if step.y==1:return Vector3i(c.x,c.y+1,ALONG)
	return Vector3i(c.x,c.y,ALONG)

static func on_edge(kind:String)->bool:
	return KIND[kind].on=="edge"

static func steps(kind:String)->int:
	return KIND[kind].steps.size()

func whole(k:Vector3i)->bool:
	return pieces.has(k) and pieces[k].n>=steps(pieces[k].kind)

# Where furniture stands in its cell: to one side, so that one can pass.
static func seat(p:Dictionary)->Vector2:
	var c=middle(p.at)
	var way=Vector2(NEXT[p.get("turn",0)])
	return c if p.kind in GROUND else c+way*(.42 if p.kind=="hearth" else .5)

# The level pieces side by side share, so that a house stands straight on a slope.
func level_at(k:Vector3i)->float:
	var ground=L.y(middle(k))
	if k.z<=ACROSS:
		for q in ends(k):ground=maxf(ground,L.y(q))
	var best=ground
	var least=.75
	for dx in range(-1,2):
		for dy in range(-1,2):
			for s in 4:
				var o=pieces.get(Vector3i(k.x+dx,k.y+dy,s))
				if o!=null and absf(o.level-ground)<least:
					least=absf(o.level-ground)
					best=o.level
	return best

# --- Placing ----------------------------------------------------------------------------

func begin(kind:String):
	placing=kind
	aim_at()

func leave_off():
	placing=""
	ghost.hide()

# The edge or cell in front of the walker.
func aim_at():
	var hero=game.walker.hero
	var aim=hero.aim.normalized()
	for i in 4:
		if Vector2(NEXT[i]).dot(aim)>.7:turned=i
	if on_edge(placing):
		var q=hero.p+aim*1.05
		var c=cell_of(q)
		var least=9.
		for step in NEXT:
			var k=edge(c,step)
			var e=ends(k)
			var d=q.distance_to(Geometry2D.get_closest_point_to_segment(q,e[0],e[1]))-.25*absf(aim.dot(Vector2(step)))
			if d<least:
				least=d
				spot=k
	else:
		var c=cell_of(hero.p+aim*(.5 if placing in ["roof","hearth","bunk","bench"] else 2.))
		spot=Vector3i(c.x,c.y,ROOF if placing in ["roof","tower"] else STAND)
	fine=why_not(spot,placing)==""

# "" when it can stand there, otherwise the reason.
func why_not(k:Vector3i,kind:String)->String:
	if pieces.has(k):return "Burada başka bir yapı var"
	var points=[]
	if k.z<=ACROSS:
		var e=ends(k)
		for i in 5:points.append([e[0].lerp(e[1],i*.25),.2])
	elif kind=="tower":points=[[middle(k),.95]]
	elif kind in GROUND:
		for x in [-.8,0.,.8]:
			for z in [-.8,0.,.8]:points.append([middle(k)+Vector2(x,z)*(1. if kind=="bed" else .5),.1])
		if kind=="bed" and life.builds.cover_at(middle(k))>.3:return "Çatı altında ürün yetişmez"
	elif kind in ["hearth","bunk","bench"]:points=[[middle(k)+Vector2(NEXT[turned])*.45,.45]]
	var low=1e9
	var high=-1e9
	for q in points:
		if L.dist(q[0])<1.:return "Suya çok yakın"
		if L.drive_dist(q[0])<.4:return "Yol burası"
		low=minf(low,L.y(q[0]))
		high=maxf(high,L.y(q[0]))
		for o in game.walker.blocks:
			if q[0].distance_squared_to(Vector2(o.x,o.y))<(o.z+q[1])*(o.z+q[1]):return "Önce ağacı, kütüğü ya da taşı kaldır"
	if high-low>.65 or (not points.is_empty() and absf(level_at(k)-low)>1.):return "Yer çok eğimli"
	if kind=="roof" and not held(Vector2i(k.x,k.y)):return "Yakınında bitmiş bir duvar olmalı"
	return ""

func put():
	aim_at()
	if not fine:
		life.say(why_not(spot,placing))
		return
	pieces[spot]={"kind":placing,"at":spot,"n":0,"hp":1.,"daub":0,"level":snappedf(level_at(spot),.01),"open":false,"turn":turned,"day":snappedf(life.time,.01)}
	touch(spot)
	if life.creative.whole:life.creative.complete(spot)
	game.fx.play_sound("wood",.2,1.3)

# A roof rests on a finished wall no more than one cell away.
func held(c:Vector2i)->bool:
	for dx in range(-1,2):
		for dy in range(-1,2):
			if dx!=0 and dy!=0:continue
			for step in NEXT:
				var k=edge(c+Vector2i(dx,dy),step)
				if whole(k) and pieces[k].kind!="fence":return true
	return false

# --- Material ---------------------------------------------------------------------------

# Either of two things does: boughs first, they are the more common.
const EITHER:={"thatch":["bough","reed","grass"],"withy":["bough","stick"],"tie":["cord","lace"],"kettle":["pot","clay_pot"],"bludgeon":["club","bat"]}
const NAMES:={"thatch":"yapraklı dal, saz ya da ot","withy":"ince dal","tie":"ip ya da sırım","kettle":"tencere ya da çömlek","bludgeon":"sopa"}
static func name_of(id:String)->String:
	return NAMES.get(id,"") if NAMES.has(id) else Items.DEF[id].name.to_lower()

func around(p:Vector2)->Array:
	var out=[]
	for q in life.piles:
		if not q.has("who") and q.p.distance_to(p)<REACH:out.append(q.things)
	for k in pieces:
		if pieces[k].kind=="chest" and pieces[k].has("store") and middle(k).distance_to(p)<REACH:out.append(pieces[k].store)
	out.append(life.bag)
	return out

func stock(id:String,p:Vector2)->int:
	if life.creative.open_handed():return 99
	var n=0
	if EITHER.has(id):
		for one in EITHER[id]:n+=stock(one,p)
		return n
	if life.works.tally!=null:
		if not life.works.tally.has("#near"):life.works.tally["#near"]=life.works.counts(around(p))
		return life.works.tally["#near"].get(id,0)
	for things in around(p):n+=Items.count(things,id)
	return n

func spend(id:String,n:int,p:Vector2):
	if life.creative.open_handed():return
	if EITHER.has(id):
		for one in EITHER[id]:
			var part=mini(n,stock(one,p))
			if part>0:spend(one,part,p)
			n-=part
		return
	for things in around(p):
		var part=mini(n,Items.count(things,id))
		if part>0:Items.take(things,id,part)
		n-=part
		if n<=0:break
	life.tidy_piles()

# What the next step still lacks, in words; "" when all is at hand.
func lacks(list:Array,p:Vector2)->String:
	var out=[]
	for f in list:
		var miss=f[1]-stock(f[0],p)
		if miss>0:out.append("%d %s"%[miss,name_of(f[0])])
	return ", ".join(out)

# Everything a piece takes, for the list.
static func bill(kind:String)->String:
	var sum={}
	for s in KIND[kind].steps:
		for f in s:sum[f[0]]=sum.get(f[0],0)+f[1]
	var out=[]
	for id in sum:out.append("%d %s"%[sum[id],name_of(id)])
	return ", ".join(out)


# --- What can be done here --------------------------------------------------------------

func gap(k:Vector3i,p:Vector2)->float:
	if k.z<=ACROSS:
		var e=ends(k)
		return p.distance_to(Geometry2D.get_closest_point_to_segment(p,e[0],e[1]))
	if k.z==STAND:return p.distance_to(seat(pieces[k])) if not pieces[k].kind in GROUND else maxf(0.,p.distance_to(middle(k))-(.9 if pieces[k].kind=="bed" else .4))
	return maxf(0.,p.distance_to(middle(k))-.9)

# The piece someone here means: near, and in front of him rather than behind.
func at_hand(p:Vector2,wanted:Callable)->Array:
	var c=cell_of(p)
	var aim=game.walker.hero.aim
	var best=[]
	var least=NEAR
	for dx in range(-1,2):
		for dy in range(-1,2):
			for s in 4:
				var k=Vector3i(c.x+dx,c.y+dy,s)
				if not pieces.has(k) or not wanted.call(pieces[k]):continue
				var d=gap(k,p)
				if d>=NEAR:continue
				d-=.45*(middle(k)-p).normalized().dot(aim)
				if d<least:
					least=d
					best=[k]
	return best

func offers(p:Vector2)->Array:
	if placing!="":return [life.offer("put","KOY",KIND[placing].name),life.offer("placed","BİTTİ","Yerleştirme")]
	var out=[]
	if pieces.is_empty():return out
	var found=at_hand(p,func(q):return q.kind=="door" and q.n>=steps("door"))
	if not found.is_empty():
		var q=pieces[found[0]]
		out.append(life.offer("swing","KAPAT" if q.open else "AÇ","Kapı",found[0]))
	found=at_hand(p,func(q):return q.kind=="tower" and q.n>=steps("tower"))
	if not found.is_empty():out.append(life.offer("climb","TIRMAN","Kule",found[0]))
	found=at_hand(p,func(q):return q.n<steps(q.kind))
	if not found.is_empty():
		var q=pieces[found[0]]
		var miss=wanting(q)
		out.append(life.offer("build","YAP" if miss=="" else "MALZEME","%s %d/%d"%[KIND[q.kind].name,q.n,steps(q.kind)] if miss=="" else miss,found[0]))
	found=at_hand(p,func(q):return q.n>=steps(q.kind) and q.hp<.8 and not q.kind in ELECTRIC)
	if not found.is_empty():
		var q=pieces[found[0]]
		var miss=lacks([KIND[q.kind].steps[-1][0]],p)
		out.append(life.offer("mend","ONAR","%s %%%d"%[KIND[q.kind].name,ceili(q.hp*100.)] if miss=="" else miss,found[0]))
	if stock("clay",p)>=DAUB[0][1]:
		found=at_hand(p,func(q):return q.kind in DAUBED and q.n>=steps(q.kind) and q.daub<2)
		if not found.is_empty() and lacks(DAUB,p)=="":out.append(life.offer("daub","SIVA",KIND[pieces[found[0]].kind].name,found[0]))
	var stove=hearth_near(p)
	if not stove.is_empty() and life.fires.nearest(seat(stove),.5,true)<0 and life.has_spark() and life.kindling()!="" and Items.count(life.bag,"stick")>=3:out.append(life.offer("fire","ATEŞ YAK","Taş ocak"))
	found=at_hand(p,func(q):return q.kind=="bunk" and q.n>=steps("bunk"))
	if not found.is_empty() and life.body.tired>.3:out.append(life.offer("bunk","YAT","Sedir",found[0]))
	return out

# What stops the next step of this site.
func wanting(q:Dictionary)->String:
	var kind=KIND[q.kind]
	if kind.tool!="" and life.works.power(kind.tool)<=0.:return life.works.TOOL[kind.tool]+" gerek"
	return lacks(kind.steps[q.n],middle(q.at))

# Hours of one stretch of work.
func hours_of(what:String,k)->float:
	match what:
		"build":
			var kind=KIND[pieces[k].kind]
			if kind.tool=="spade":return kind.hours/sqrt(maxf(1.,life.works.power("spade")))
			return kind.hours/(1. if kind.tool!="axe" else lerpf(1.,1.6,clampf((life.works.power("axe")-1.)/3.,0.,1.)))
		"mend":return .3
		"daub":return .3
		"raze":return .25+.08*pieces[k].n
	return .2

func finish(what:String,k):
	if not pieces.has(k):return
	var q=pieces[k]
	var kind=KIND[q.kind]
	var p=middle(k)
	match what:
		"build":
			if wanting(q)!="":return
			if q.kind in ELECTRIC:q.merge(life.power.claim(q.kind,p),true)
			for f in kind.steps[q.n]:spend(f[0],f[1],p)
			q.n+=1
			q.fit=maxf(q.get("fit",0.),life.skills.share("build"))
			if kind.tool!="":life.works.wear_out(kind.tool,1)
			if q.kind in WORKSHOP and q.n>=steps(q.kind):q.load={}
			touch(k)
			game.fx.play_sound("wood" if kind.sound!="knap" else "knap",.3,.8)
			if q.n>=steps(q.kind):
				if q.kind=="bed":
					q.merge(Farm.fresh())
					life.say("Toprak hazır: tohum ek",6.)
				else:life.say("%s bitti"%kind.name)
				if q.kind=="chest":q.store=[]
				if q.kind=="roof" or kind.tight>0.:
					var r=room_at(life.here())
					if not r.is_empty() and r.roofed>.99:life.say("Dört yanın kapalı: burası artık bir ev",7.)
			life.works.settle_walker()
			# On with the next step as long as there is material.
			if q.n<steps(q.kind) and wanting(q)=="":life.start("build",k,kind.name)
			elif q.n<steps(q.kind) and wanting(q)!="":life.say("Sırada: %s"%wanting(q))
		"mend":
			var part=kind.steps[-1][0]
			if lacks([part],p)!="":return
			spend(part[0],part[1],p)
			q.hp=minf(1.,q.hp+MEND)
			touch(k)
			life.say("%s onarıldı, %%%d"%[kind.name,roundi(q.hp*100.)])
			if q.hp<.95 and lacks([part],p)=="":life.start("mend",k,"Onarım")
		"daub":
			if lacks(DAUB,p)!="":return
			for f in DAUB:spend(f[0],f[1],p)
			q.daub+=1
			touch(k)
			life.say("Duvar sıvandı, rüzgâr geçmez" if q.daub>=2 else "Sıvanın yarısı bitti")
			if q.daub<2 and lacks(DAUB,p)=="":life.start("daub",k,"Sıva")
		"raze":raze(k,.6)

# Takes a piece down; so much of its material lies there after.
func raze(k:Vector3i,share:float):
	var q=pieces[k]
	var back={}
	for i in q.n:
		for f in KIND[q.kind].steps[i]:
			# The poorest of what it may have been.
			var id=EITHER.get(f[0],[f[0]])[-1]
			back[id]=back.get(id,0.)+f[1]*share*(.4+.6*q.hp)
	pieces.erase(k)
	touch(k)
	var things=q.get("store",[])
	if q.kind in ELECTRIC and q.n>=steps(q.kind):
		things.append_array(Power.thing_of(q))
		for i in things:back.erase(i.id)
	for id in back:
		if roundi(back[id])>0:things.append(Items.make(id,roundi(back[id])))
	if not things.is_empty():life.leave_at(middle(k)+Vector2(.35,.45),things)
	if q.kind=="hearth":
		for f in life.fires.list:
			if f.p.distance_to(seat(q))<.3:f.lit=false
	# What rested on it comes down too.
	if on_edge(q.kind):
		for r in pieces.keys():
			if pieces.has(r) and pieces[r].kind=="roof" and not held(Vector2i(r.x,r.y)):raze(r,.3)

# --- Weather and age --------------------------------------------------------------------

func age(days:float,storm:float):
	if pieces.is_empty():return
	for k in pieces.keys():
		if not pieces.has(k):continue
		var q=pieces[k]
		if q.n==0:continue
		var kind=KIND[q.kind]
		var before=q.hp
		# A half built thing holds less, a daubed one more.
		var weak=(1.6 if q.n<steps(q.kind) else 1.)*(1.-.25*q.daub)*(1.-.45*q.get("fit",0.))
		# Under a roof the weather does not reach it.
		var out=.3 if k.z==STAND and cover_at(middle(k))>.5 else 1.
		q.hp=maxf(0.,q.hp-(kind.wear*days+kind.torn*storm)*weak*out)
		if q.hp<=0.:
			life.say("%s çöktü"%kind.name,6.)
			raze(k,.5)
			game.fx.play_sound("wood",.6,.6)
		elif shabby(q.hp)!=shabby(before):touch(k)

static func shabby(hp:float)->int:
	return 0 if hp>.7 else (1 if hp>.35 else 2)

# A tree came down along here.
func crushed(from:Vector2,to:Vector2)->bool:
	var hit=false
	for k in pieces.keys():
		if not pieces.has(k) or pieces[k].n==0 or k.z==STAND:continue
		var c=middle(k)
		if c.distance_to(Geometry2D.get_closest_point_to_segment(c,from,to))>1.1:continue
		pieces[k].hp-=.55 if k.z==ROOF else .4
		hit=true
		if pieces[k].hp<=0.:raze(k,.5)
		else:touch(k)
	return hit

# Driven into. A fence gives way, a palisade hardly notices.
const TOUGH:={"fence":.25,"wattle":.4,"logs":1.6,"door":.6,"stone":2.4,"planks":.9,"bricks":2.8,"vat":.8,"kiln":1.4,"forge":1.6,"pit":3.,"palisade":2.2,"tower":1.4,"hearth":1.2,"bunk":.3,"bench":.4}
func rammed(p:Vector2,energy:float):
	var best=null
	var least=1.6
	for k in pieces:
		if k.z==ROOF or pieces[k].n==0 or pieces[k].kind=="bed":continue
		var d=gap(k,p)
		if d<least:
			least=d
			best=k
	if best==null:return
	var q=pieces[best]
	q.hp-=energy*1.1/TOUGH.get(q.kind,1.)
	game.fx.play_sound("wood",.5,.8)
	if q.hp<=0.:raze(best,.5)
	else:touch(best)

# Blows of the dead until a sound piece gives way.
const BLOWS:={"fence":25.,"wattle":110.,"door":130.,"logs":520.,"palisade":720.,"stone":2000.,"planks":260.,"bricks":2600.,"tower":260.}
# So many blows against a piece. True when it is down.
func pound(k:Vector3i,blows:float)->bool:
	var q=pieces[k]
	q.hp-=blows/BLOWS.get(q.kind,80.)
	if q.hp>0.:
		# Shown now and then: the mesh is made anew for it.
		if int((q.hp+blows/BLOWS.get(q.kind,80.))*12.)!=int(q.hp*12.):touch(k)
		return false
	raze(k,.4)
	game.fx.play_sound("crush",.6,.9)
	life.say("%s yıkıldı!"%KIND[q.kind].name,5.)
	return true

# The same for the tower he stands on.
func pound_near(p:Vector2,blows:float)->bool:
	for k in pieces:
		if pieces[k].kind=="tower" and middle(k).distance_to(p)<1.6:
			if not pound(k,blows):return false
			life.step_out()
			return true
	return true

# --- Rooms ------------------------------------------------------------------------------

# How much rain the roof over a point keeps off, 0..1.
func cover_at(p:Vector2)->float:
	var c=cell_of(p)
	var q=pieces.get(Vector3i(c.x,c.y,ROOF))
	if q==null or q.kind!="roof" or q.n<3:return 0.
	return (q.n-2)/3.*smoothstep(0.,.6,q.hp)

# Wind that a finished edge stops, 0..1, -1 where nothing closes it.
func tight(k:Vector3i)->float:
	if not whole(k):return -1.
	var q=pieces[k]
	var kind=KIND[q.kind]
	if kind.tight<=0.:return -1.
	if q.open:return 0.
	return lerpf(kind.tight,WHOLE,q.daub*.5)*(.35+.65*smoothstep(0.,.7,q.hp))

# The closed room around a point: {cells, closed, roofed, leak, mass, key, hearths}, or empty.
func room_at(p:Vector2)->Dictionary:
	if pieces.is_empty():return {}
	if known!=version:
		known=version
		rooms.clear()
	var start=cell_of(p)
	if rooms.has(start):return rooms[start]
	var cells=[start]
	var seen={start:true}
	var walls=[]
	var i=0
	while i<cells.size():
		var c=cells[i]
		i+=1
		for step in NEXT:
			var k=edge(c,step)
			if tight(k)>=0.:
				walls.append(k)
				continue
			var n=c+step
			if seen.has(n):continue
			seen[n]=true
			cells.append(n)
		if cells.size()>ROOMY:
			for n in cells:rooms[n]={}
			return {}
	var r={"cells":cells,"closed":0.,"roofed":0.,"leak":10.,"mass":0.,"key":start,"hearths":[],"shut":true}
	for k in walls:
		var q=pieces[k]
		var t=tight(k)
		if t<=0.:r.shut=false
		r.closed+=t/walls.size()
		r.leak+=KIND[q.kind].leak*(1.-.12*q.daub)+22.*(1.-t)*(1.-t)
		r.mass+=(KIND[q.kind].mass+.8*q.daub)/walls.size()
	for c in cells:
		if c.y<r.key.y or (c.y==r.key.y and c.x<r.key.x):r.key=c
		var cover=cover_at((Vector2(c)+Vector2(.5,.5))*CELL)
		r.roofed+=cover/cells.size()
		r.leak+=3.+40.*(1.-cover)
		var h=Vector3i(c.x,c.y,STAND)
		if whole(h) and pieces[h].kind=="hearth":r.hearths.append(h)
	for c in cells:rooms[c]=r
	return r

# Ground closed in by finished edges of any kind, a fence too: {"cells","shut"}. A yard of
# more than YARD_MOST cells counts as open land.
const YARD_MOST:=260
var yards={}
var yards_known:=-1
func yard_at(p:Vector2)->Dictionary:
	if pieces.is_empty():return {}
	if yards_known!=version:
		yards_known=version
		yards.clear()
	var start=cell_of(p)
	if yards.has(start):return yards[start]
	var cells=[start]
	var seen={start:true}
	var shut=true
	var i=0
	while i<cells.size():
		var c=cells[i]
		i+=1
		for step in NEXT:
			var k=edge(c,step)
			if whole(k):
				if pieces[k].open:shut=false
				continue
			var n=c+step
			if seen.has(n):continue
			seen[n]=true
			cells.append(n)
		if cells.size()>YARD_MOST:
			for n in cells:yards[n]={}
			return {}
	var out={"cells":cells,"shut":shut,"has":seen}
	for c in cells:yards[c]=out
	return out

# Degrees the room around a point is warmer than outside.
func warmth(p:Vector2)->float:
	var r=room_at(p)
	return heat[r.key][0] if not r.is_empty() and heat.has(r.key) else 0.

func tick(h:float,here:Vector2):
	if pieces.is_empty():
		for f in life.fires.list:f.roof=life.cover(f.p)
		return
	var active=[]
	var r=room_at(here)
	if not r.is_empty():active.append(r)
	for f in life.fires.list:
		f.roof=life.cover(f.p)
		var room=room_at(f.p)
		f.calm=room.get("closed",0.)*f.roof
		if not room.is_empty() and (f.lit or f.heat>.05) and not active.any(func(o):return is_same(o,room)):active.append(room)
	for room in active:
		if not heat.has(room.key):heat[room.key]=[0.,snappedf(life.time,.001)]
	for k in life.power.fed:
		if pieces.has(k) and pieces[k].kind=="heater":
			var room=room_at(middle(k))
			if not room.is_empty() and not heat.has(room.key):heat[room.key]=[0.,snappedf(life.time,.001)]
	for key in heat.keys():
		var room=room_at((Vector2(key)+Vector2(.5,.5))*CELL)
		if room.is_empty() or room.key!=key:
			heat.erase(key)
			continue
		var watts=90. if not r.is_empty() and r.key==key else 0.
		for f in life.fires.list:
			if cell_of(f.p) in room.cells:watts+=2300.*f.heat
		watts+=life.power.warmth_in(room.cells)
		var goal=minf(26.,watts/room.leak)*(.15+.85*room.closed*room.roofed)
		var slow=.35+(.5+room.mass)*room.closed*room.roofed*(1. if goal<heat[key][0] else .4)
		heat[key][0]=lerpf(heat[key][0],goal,1.-exp(-h/slow))
		if heat[key][0]<.05 and watts<=0.:heat.erase(key)

# A finished hearth near enough to light, or an empty dictionary.
func hearth_near(p:Vector2)->Dictionary:
	var found=at_hand(p,func(q):return q.kind=="hearth" and q.n>=steps("hearth"))
	return {} if found.is_empty() else pieces[found[0]]

# The workbench he stands at, or {}.
func bench_near(p:Vector2)->Dictionary:
	return piece_near("bench",p)

# A finished piece of this kind that he stands at, or {}.
func piece_near(kind:String,p:Vector2)->Dictionary:
	if pieces.is_empty():return {}
	var found=at_hand(p,func(q):return q.kind==kind and q.n>=steps(kind))
	return {} if found.is_empty() else pieces[found[0]]

# All a piece takes: rows of [name, enough, {"id","have","want"}].
func learned(kind:String)->bool:
	return life.creative.open_handed() or not RANK.has(kind) or life.skills.level(RANK[kind][0])>=RANK[kind][1]

func needs_of(kind:String,p:Vector2)->Array:
	var sum={}
	for s in KIND[kind].steps:
		for f in s:sum[f[0]]=sum.get(f[0],0)+f[1]
	var out=[]
	if not learned(kind):out.append(life.works.lock(RANK[kind][0],RANK[kind][1]))
	for id in sum:
		var have=stock(id,p)
		out.append([L.upper(name_of(id).left(1))+name_of(id).substr(1),have>=sum[id],{"id":id,"have":have,"want":sum[id]}])
	var tool=KIND[kind].tool
	if tool!="":out.append([life.works.TOOL[tool],life.works.power(tool)>0.,{"tool":tool}])
	return life.creative.eased(out)

# --- What stands in the way -------------------------------------------------------------

# Kept until he has walked on or something was built. They stop lamplight as well as legs.
var solid=[]
var solid_at:=Vector2(1e9,1e9)
var solid_version:=-1
# Height of those that are not as tall as a wall.
var tops={}
func discs(p:Vector2)->Array:
	if solid_version==version and solid_at.distance_squared_to(p)<9.:return solid
	solid_at=p
	solid_version=version
	tops.clear()
	solid=discs_within(p,20.)
	return solid

func discs_within(p:Vector2,far:float)->Array:
	var out=[]
	for key in pieces:
		if middle(key).distance_squared_to(p)>far*far:continue
		var q=pieces[key]
		var s=key.z
		if s<=ACROSS:
			if q.n<(1 if q.kind=="stone" else 2):continue
			var e=ends(q.at)
			for i in ([0.,.11,.89,1.] if q.kind=="door" and q.open else [0.,.2,.4,.6,.8,1.]):
				var at=e[0].lerp(e[1],i)
				out.append(Vector3(at.x,at.y,.2))
				tops[out.back()]=1.05 if q.kind=="fence" else 2.3
		elif q.kind=="tower" and q.n>0:
			for x in [-.85,.85]:
				for z in [-.85,.85]:
					var at=middle(q.at)+Vector2(x,z)
					out.append(Vector3(at.x,at.y,.14))
		elif s==STAND and q.n>0:
			var at=seat(q)
			if q.kind in ["bed","pit"]:continue
			var from=out.size()
			if q.kind in ["scarecrow","lamp"]:out.append(Vector3(at.x,at.y,.12))
			elif q.kind in ["hearth","kiln"]:out.append(Vector3(at.x,at.y,.46 if q.kind=="hearth" else .62))
			elif q.kind in ELECTRIC:out.append(Vector3(at.x,at.y,.36))
			else:
				var along=Vector2(NEXT[q.turn]).orthogonal()
				for t in ([-.6,0.,.6] if q.kind!="chest" else [-.3,.3]):out.append(Vector3((at+along*t).x,(at+along*t).y,.34))
			for i in range(from,out.size()):tops[out[i]]=1.7 if q.kind in ["scarecrow","fridge","solar"] else .9
	return out

# --- Drawing ----------------------------------------------------------------------------

func touch(k:Vector3i):
	version+=1
	stale[k]=true

# Only what lies in it changed: drawn anew, but it stands and closes off as before.
func redraw(k:Vector3i):
	stale[k]=true

static func block_of(k:Vector3i)->Vector2i:
	return Vector2i(floori(k.x/float(BLOCK)),floori(k.y/float(BLOCK)))

# Tells the grass where the ground was dug over or lies under a roof.
const CLEARED:=48
var cleared:ImageTexture
var cleared_at:=Vector2i(1<<20,0)
var cleared_known:=-1
func clear_grass(p:Vector2):
	var c=cell_of(p)
	if cleared_known==version and maxi(absi(c.x-cleared_at.x),absi(c.y-cleared_at.y))<8:return
	cleared_known=version
	cleared_at=c
	var from=c-Vector2i.ONE*(CLEARED/2)
	var img=Image.create(CLEARED,CLEARED,false,Image.FORMAT_R8)
	var some=false
	for k in pieces:
		var q=pieces[k]
		if not (q.kind=="bed" and q.n>0 or q.kind=="roof" and q.n>2):continue
		var at=Vector2i(k.x,k.y)-from
		if at.x<0 or at.y<0 or at.x>=CLEARED or at.y>=CLEARED:continue
		img.set_pixel(at.x,at.y,Color.WHITE)
		some=true
	if cleared==null:cleared=ImageTexture.create_from_image(img)
	else:cleared.update(img)
	for m in [game.scene.mat,game.scene.sward]:
		m.set_shader_parameter("cleared",cleared)
		m.set_shader_parameter("cleared_at",Vector3(from.x,from.y,CLEARED) if some else Vector3.ZERO)

# Once per drawn frame.
func draw(p:Vector2):
	if not pieces.is_empty() or cleared!=null:clear_grass(p)
	if placing!="":
		aim_at()
		show_ghost()
	if not stale.is_empty():refresh()
	var c=cell_of(p)
	var inside=-1
	if not caps.is_empty() and life.home.get("kind","")!="tower":
		var k=Vector3i(c.x,c.y,ROOF)
		if pieces.has(k) and pieces[k].kind=="roof":inside=roof_of.get(c,-1)
	if inside!=under:
		under=inside
		show_caps()

# The roof over his head is not drawn, but still throws its shadow.
func show_caps():
	for r in caps:caps[r].cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if r==under else GeometryInstance3D.SHADOW_CASTING_SETTING_ON

func refresh():
	var redo={}
	var roofs=false
	for k in stale:
		if k.z==ROOF:roofs=true
		redo[block_of(k)]=true
		parts.erase(k)
		var q=pieces.get(k)
		if q==null or (q.kind=="roof" and q.n in [1,2]):continue
		var b=Batch.new()
		b.chill=L.cold(middle(k))
		model(b,q,origin(block_of(k)))
		parts[k]=b
	stale.clear()
	for block in redo:
		if blocks.has(block):
			blocks[block].queue_free()
			blocks.erase(block)
		var all=Batch.new()
		for k in parts:
			if block_of(k)!=block:continue
			join(all,parts[k])
		if all.verts.is_empty():continue
		var node=all.put(self,mat)
		node.position=origin(block)
		blocks[block]=node
	if roofs:rebuild_roofs()

static func origin(block:Vector2i)->Vector3:
	return Vector3(block.x,0,block.y)*(CELL*BLOCK)

func show_ghost():
	var q={"kind":placing,"at":spot,"n":steps(placing),"hp":1.,"daub":0,"level":level_at(spot),"open":false,"turn":turned}
	var name=[placing,spot.z,turned if not on_edge(placing) else 0]
	if not shapes.has(name):
		# Built at the origin on flat ground; good enough to see where it goes.
		var b=Batch.new()
		var plain=q.duplicate()
		plain.at=Vector3i(0,0,spot.z)
		plain.level=0.
		if placing=="roof":
			cap(b,[Vector2i.ZERO],{Vector2i.ZERO:plain},Vector3.ZERO)
			thatch.erase(Vector2i.ZERO)
		else:model(b,plain,Vector3.ZERO,true)
		shapes[name]=b.mesh()
	ghost.mesh=shapes[name]
	ghost.position=Vector3(spot.x*CELL,q.level,spot.y*CELL)
	ghost.material_override.albedo_color=Color(.52,.93,.87,.5) if fine else Color(1.,.35,.25,.42)
	ghost.show()

# One piece as far as it is built. flat: a sample at height 0.
func model(b,q:Dictionary,from:Vector3,flat:=false):
	var dice=RandomNumberGenerator.new()
	dice.seed=hash(q.at)
	b.tag=Vector2(0.,.3)
	var base=Vector3(q.at.x*CELL,q.level,q.at.y*CELL)-from
	if q.at.z<=ACROSS:
		var dir=Vector3.RIGHT if q.at.z==ALONG else Vector3.BACK
		var low=0.
		if not flat:
			for e in ends(q.at):low=minf(low,L.y(e)-q.level)
		low-=.12
		if q.n==0:
			site(b,base,dir)
			return
		var worn=shabby(q.hp)
		match q.kind:
			"fence":fence(b,dice,base,dir,q.n,low,worn)
			"wattle":wattle(b,dice,base,dir,q.n,low,worn,q.daub)
			"logs":log_wall(b,dice,base,dir,q.n,low,worn,q.daub)
			"door":door(b,dice,base,dir,q.n,low,q.open,q.daub)
			"stone":stone_wall(b,dice,base,dir,q.n,low,q.daub)
			"palisade":palisade(b,dice,base,dir,q.n,low,worn,q.daub)
			"planks":planks(b,dice,base,dir,q.n,low,worn)
			"bricks":bricks(b,dice,base,dir,q.n,low)
		return
	if q.kind=="roof" and q.n>2:
		floor_of(b,q,from)
		return
	base+=Vector3(CELL*.5,0,CELL*.5)
	if q.n==0:
		for s in [-.8,.8]:
			site(b,base+Vector3(-.8,0,s),Vector3.RIGHT*.8)
		return
	match q.kind:
		"tower":tower(b,dice,base,q.n)
		"bed","trough","chest","scarecrow","coop","feeder","generator","solar","lamp","fridge","heater","vat","pit","kiln","forge":
			var way=NEXT[q.turn]
			var out=Vector3(way.x,0,way.y)
			var c=middle(q.at)
			if not flat:base.y=L.y(c)-from.y
			var high=base.y+from.y
			match q.kind:
				"bed":Farm.model(b,dice,base,q if q.has("crop") else Farm.fresh(),(func(_p):return 0.) if flat else (func(p):return L.y(c+p)-high))
				"trough":Farm.trough(b,base,out,q)
				"chest":Farm.chest(b,base,out,q.n)
				"coop":Stock.coop(b,base,out,q)
				"feeder":Stock.feeder(b,base,out,q)
				"scarecrow":Farm.scarecrow(b,base,out)
				"vat","pit","kiln","forge":Stations.model(b,dice,base,out,q)
				"generator","solar","lamp","fridge","heater":Power.model(b,base,out,q)
		"hearth","bunk","bench":
			var way=NEXT[q.turn]
			var out=Vector3(way.x,0,way.y)
			if not flat:base.y=L.y(seat(q))-from.y
			if q.kind=="hearth":hearth(b,dice,base+out*.42,out,q.n)
			elif q.kind=="bench":bench(b,dice,base+out*.5,out,q.n)
			else:bunk(b,dice,base+out*.5,out,q.n)

# Dry trodden earth under a roof: no grass, no snow.
func floor_of(b,q:Dictionary,from:Vector3):
	var at=Vector2(q.at.x,q.at.y)*CELL
	const N:=4
	for i in N:
		for k in N:
			var v=[]
			for r in [Vector2(0,0),Vector2(0,1),Vector2(1,1),Vector2(1,0)]:
				var p=at+(Vector2(i,k)+r)*CELL/N
				v.append(L.xyz(p,.05)-from)
			b.quad(v[0],v[1],v[2],v[3],Color("7c6248")*(.94+.1*fposmod((q.at.x*N+i)*.618+(q.at.y*N+k)*.382,1.)))

# Two pegs and a string.
func site(b,a:Vector3,dir:Vector3):
	var e=a+dir*CELL
	for p in [a,e]:b.rod(p+Vector3(0,-.2,0),p+Vector3(0,.42,0),.03,WOOD,5,.02)
	b.rod(a+Vector3(0,.34,0),e+Vector3(0,.34,0),.012,Color("d8c898"),4)

func fence(b,dice,a:Vector3,dir:Vector3,n:int,low:float,worn:int):
	for i in 3:
		var p=a+dir*i
		b.rod(p+Vector3(0,low-.2,0),p+Vector3(dice.randf_range(-.03,.03),1.12,0),.045,STICK*dice.randf_range(.85,1.1),5,.035)
	if n<2:return
	for h in [.4,.86]:b.rod(a+Vector3(0,h,0)-dir*.08,a+dir*(CELL+.08)+Vector3(0,h+dice.randf_range(-.05,.05)-.12*worn,0),.033,STICK*1.1,5,.026)
	if n<3:return
	for i in 7:
		if worn>0 and i%(4-worn)==1:continue
		var p=a+dir*(.18+i*.27)
		b.rod(p+Vector3(0,low,0),p+dir*dice.randf_range(-.08,.08)+Vector3(0,dice.randf_range(.95,1.2),0),.026,STICK*dice.randf_range(.8,1.2),4,.018)

func wattle(b,dice,a:Vector3,dir:Vector3,n:int,low:float,worn:int,daub:int):
	var side=Vector3(-dir.z,0,dir.x)
	for i in 5:
		var p=a+dir*(i*.5)
		b.rod(p+Vector3(0,low-.2,0),p+Vector3(0,2.2,0),.05,STICK*dice.randf_range(.85,1.05),5,.04)
	for step in n:
		for r in 4:
			if worn>0 and dice.randf()<.13*worn:continue
			var h=.06+step*.53+r*.132
			if daub*1.07>h+.05:continue
			var tone=STICK*dice.randf_range(.9,1.35)
			var sway=1. if r%2 else -1.
			var before=a+side*.06*sway+Vector3(0,h,0)
			for k in range(1,5):
				sway=-sway
				var to=a+dir*(k*.5)+side*.06*sway+Vector3(0,h+dice.randf_range(-.02,.02),0)
				b.rod(before,to,.045,tone,4,.04,false)
				before=to
	if daub>0:b.box(a+dir*CELL*.5+Vector3(0,(low+daub*1.07)*.5,0),abs(dir)*CELL+abs(side)*.2+Vector3(0,daub*1.07-low,0),CLAY*dice.randf_range(.94,1.05))

func log_wall(b,dice,a:Vector3,dir:Vector3,n:int,low:float,worn:int,daub:int):
	var side=Vector3(-dir.z,0,dir.x)
	# Logs of the other direction lie half a log higher, notched over each other.
	var lift=.15 if dir.z>.5 else 0.
	var from=0
	while .15+lift+from*.3-.15>low:from-=1
	for i in range(from,n):
		var h=.15+lift+i*.3
		var r=.152*dice.randf_range(.94,1.05)
		var sag=Vector3(0,-.02*worn*dice.randf(),0)
		var p=a-dir*.27+Vector3(0,h,0)+sag
		var e=a+dir*(CELL+.27)+Vector3(0,h,0)
		var tone=LOG*dice.randf_range(.86,1.16)
		b.rod(p,e,r,tone,7,r*.94,false)
		b.rod(p-dir*.004,p,r*.98,WOOD*dice.randf_range(.85,1.05),7,r*.98)
		b.rod(e,e+dir*.004,r*.92,WOOD*dice.randf_range(.85,1.05),7,r*.92)
		if i<n-1 and (i+1)*.3+lift<daub*1.07:b.box(a+dir*CELL*.5+Vector3(0,h+.15,0),abs(dir)*CELL+abs(side)*.235+Vector3(0,.13,0),CLAY*dice.randf_range(.92,1.06))
		elif i<n-1:b.box(a+dir*CELL*.5+Vector3(0,h+.15,0),abs(dir)*CELL+abs(side)*.12+Vector3(0,.09,0),LOG*.45)

# Studs, then boards nailed over them one above the other.
func planks(b,dice,a:Vector3,dir:Vector3,n:int,low:float,worn:int):
	var side=Vector3(-dir.z,0,dir.x)
	var way=Basis(dir,Vector3.UP,side)
	for i in 3:b.box(a+dir*(.06+i*.94)+Vector3(0,(low+2.12)*.5,0),Vector3(.1,2.12-low,.1),WOOD*.6*dice.randf_range(.9,1.1),way)
	b.box(a+dir*CELL*.5+Vector3(0,2.14,0),Vector3(CELL+.1,.08,.13),WOOD*.62,way)
	if n<2:return
	for i in (n-1)*5:
		if worn>0 and dice.randf()<.07*worn:continue
		var tone=WOOD*dice.randf_range(.72,1.)
		b.box(a+dir*(CELL*.5+dice.randf_range(-.02,.02))+side*.07+Vector3(0,.11+i*.212,0),Vector3(CELL+.02,.2,.035),tone,way*Basis(Vector3.BACK,dice.randf_range(-.006,.006)*(1+2*worn)))
		b.box(a+dir*CELL*.5-side*.07+Vector3(0,.11+i*.212,0),Vector3(CELL,.2,.02),tone*.85,way)
		for x in [.07,1.,1.93]:b.box(a+dir*x+side*.09+Vector3(0,.11+i*.212,0),Vector3(.02,.02,.012),Color("4a4642"),way)
	if low<-.02:b.box(a+dir*CELL*.5+Vector3(0,low*.5,0),Vector3(CELL,-low,.14),STONE*.8,way)

func bricks(b,dice,a:Vector3,dir:Vector3,n:int,low:float):
	var side=Vector3(-dir.z,0,dir.x)
	var way=Basis(dir,Vector3.UP,side)
	var high=n*.55
	# The mortar is one block; the bricks stand out of it a little.
	b.box(a+dir*CELL*.5+Vector3(0,(low+high)*.5,0),Vector3(CELL,high-low,.2),Color("a59a86"),way)
	b.tag=Vector2(5.,.2)
	for r in n*4:
		for i in 5:
			var from=maxf(0.,(i-(.5 if r%2 else 0.))*.44)
			var to=minf(CELL,(i+1-(.5 if r%2 else 0.))*.44-.03)
			if to-from<.05:continue
			b.box(a+dir*(from+to)*.5+Vector3(0,.07+r*.1375,0),Vector3(to-from,.108,.235),Color("9c5138")*dice.randf_range(.78,1.16),way)
	b.tag=Vector2(0.,.3)

func door(b,dice,a:Vector3,dir:Vector3,n:int,low:float,open:bool,daub:int):
	var side=Vector3(-dir.z,0,dir.x)
	for t in [.0,.36,CELL-.36,CELL]:
		if n<2 and (t==0. or t==CELL):continue
		var p=a+dir*t
		b.rod(p+Vector3(0,low-.2,0),p+Vector3(0,2.1,0),.1,LOG*dice.randf_range(.9,1.1),6,.095)
	b.rod(a-dir*.2+Vector3(0,2.14,0),a+dir*(CELL+.2)+Vector3(0,2.14,0),.12,LOG*1.05,6,.115)
	if n<2:return
	for t in [.18,CELL-.18]:b.box(a+dir*t+Vector3(0,(low+2.05)*.5,0),abs(dir)*.24+abs(side)*(.12 if daub==0 else .2)+Vector3(0,2.05-low,0),WOOD*.62 if daub==0 else CLAY)
	b.box(a+dir*CELL*.5+Vector3(0,.03,0),abs(dir)*1.2+abs(side)*.3+Vector3(0,.07,0),LOG*.9)
	if n<3:return
	# Split logs on two cross bars, hung at one post.
	var hinge=a+dir*.44
	var way=dir.rotated(Vector3.UP,1.85) if open else dir
	var flat=Vector3(-way.z,0,way.x)
	for i in 5:
		var p=hinge+way*(.11+i*.225)
		b.box(p+Vector3(0,1.03,0),Vector3(.21,1.9+dice.randf_range(-.03,.03),.07),WOOD*dice.randf_range(.62,.8),Basis(way,Vector3.UP,flat))
	for h in [.45,1.6]:b.box(hinge+way*.56+flat*.06+Vector3(0,h,0),Vector3(1.06,.13,.06),LOG*1.1,Basis(way,Vector3.UP,flat))
	b.rod(hinge+way*.98+flat*.05+Vector3(0,1.02,0),hinge+way*.98+flat*.16+Vector3(0,1.02,0),.03,LOG*.7,5)

func stone_wall(b,dice,a:Vector3,dir:Vector3,n:int,low:float,daub:int):
	var side=Vector3(-dir.z,0,dir.x)
	b.tag=Vector2(5.,.2)
	for c in range(-1 if low<-.2 else 0,n):
		for i in 5:
			var t=(i+.5+(.5 if posmod(c,2) else 0.))*.4
			if t>CELL+.1:t-=CELL
			var s=Vector3(dice.randf_range(.38,.5),dice.randf_range(.3,.37),dice.randf_range(.36,.5))
			b.box(a+dir*t+side*dice.randf_range(-.03,.03)+Vector3(0,.14+c*.31,0),s,STONE*dice.randf_range(.72,1.18),Basis(Vector3(dice.randf_range(-.4,.4),1,dice.randf_range(-.4,.4)).normalized(),dice.randf_range(-.18,.18)+(0. if dir.x>.5 else PI*.5)))
	b.tag=Vector2(0.,.3)
	if daub>0:b.box(a+dir*CELL*.5+Vector3(0,n*.31*.25*daub,0),abs(dir)*CELL+abs(side)*.34+Vector3(0,n*.31*.5*daub,0),CLAY)

func palisade(b,dice,a:Vector3,dir:Vector3,n:int,low:float,worn:int,daub:int):
	for i in n:
		var p=a+dir*(.145+i*.285)
		var top=dice.randf_range(2.45,2.7)
		var lean=dir*dice.randf_range(-.03,.03)*(1+2*worn)
		var tone=LOG*dice.randf_range(.86,1.16)
		b.rod(p+Vector3(0,low-.25,0),p+lean+Vector3(0,top,0),.15,tone,7,.138,false)
		b.rod(p+lean+Vector3(0,top,0),p+lean+Vector3(0,top+.32,0),.138,WOOD*dice.randf_range(.8,1.),7,.012,false)
	if n<steps("palisade"):return
	var side=Vector3(-dir.z,0,dir.x)
	for h in [.8,1.95]:b.rod(a+side*.17+Vector3(0,h,0),a+dir*CELL+side*.17+Vector3(0,h,0),.06,LOG*1.15,5)
	if daub>0:b.box(a+dir*CELL*.5+Vector3(0,.6*daub,0),abs(dir)*CELL+abs(side)*.24+Vector3(0,1.2*daub,0),CLAY)

func tower(b,dice,c:Vector3,n:int):
	var corner=[Vector3(-.85,0,-.85),Vector3(.85,0,-.85),Vector3(.85,0,.85),Vector3(-.85,0,.85)]
	for i in mini(4,n*2):b.rod(c+corner[i]+Vector3(0,-.4,0),c+corner[i]*.94+Vector3(0,3.95,0),.12,LOG*dice.randf_range(.9,1.1),6,.1)
	if n<3:return
	for h in [1.2,2.4]:
		for i in 4:b.rod(c+corner[i]*.98+Vector3(0,h-.9,0),c+corner[(i+1)%4]*.98+Vector3(0,h,0),.05,LOG*1.1,5)
	if n<4:return
	for i in 9:b.rod(c+Vector3(-1.05,LOOKOUT-.08,-.92+i*.23),c+Vector3(1.05,LOOKOUT-.08,-.92+i*.23),.115,LOG*dice.randf_range(.9,1.2),6)
	if n<5:return
	for h in [LOOKOUT+.45,LOOKOUT+.85]:
		for i in 4:
			if i==2:continue
			b.rod(c+corner[i]*.95+Vector3(0,h,0),c+corner[(i+1)%4]*.95+Vector3(0,h,0),.04,STICK*1.2,5)
	for x in [-.24,.24]:b.rod(c+Vector3(x,-.1,1.35),c+Vector3(x,LOOKOUT+.5,.98),.04,STICK*1.1,5)
	for i in 10:
		var t=(i+.6)/11.
		var y=lerpf(-.1,LOOKOUT+.5,t)
		b.rod(c+Vector3(-.28,y,lerpf(1.35,.98,t)),c+Vector3(.28,y,lerpf(1.35,.98,t)),.028,STICK*1.3,5)

func hearth(b,dice,c:Vector3,out:Vector3,n:int):
	b.tag=Vector2(5.,.2)
	var along=Vector3(-out.z,0,out.x)
	for i in 9:
		var a=i*TAU/9.
		b.box(c+Vector3(cos(a)*.46,.1,sin(a)*.46),Vector3(.3,.26,.26)*dice.randf_range(.9,1.15),STONE*dice.randf_range(.75,1.1),Basis(Vector3.UP,-a+dice.randf_range(-.2,.2)))
	if n<2:return
	# A back of stones that throws the heat into the room.
	for h in 3:
		for i in 4:b.box(c+out*.52+along*((i-1.5)*.3+(.1 if h%2 else -.05))+Vector3(0,.16+h*.24,0),Vector3(.34,.26,.26),STONE*dice.randf_range(.7,1.1),Basis(Vector3.UP,atan2(out.x,out.z)+dice.randf_range(-.15,.15)))
	b.tag=Vector2(0.,.3)

func bunk(b,dice,c:Vector3,out:Vector3,n:int):
	var along=Vector3(-out.z,0,out.x)
	for s in [-1.,1.]:
		b.rod(c+out*.36*s-along*.9+Vector3(0,.27,0),c+out*.36*s+along*.9+Vector3(0,.27,0),.075,LOG*dice.randf_range(.95,1.1),6)
		for e in [-.8,.8]:b.rod(c+out*.36*s+along*e+Vector3(0,-.1,0),c+out*.36*s+along*e+Vector3(0,.3,0),.06,LOG,5)
	for i in 9:b.rod(c-out*.38+along*(-.8+i*.2)+Vector3(0,.34,0),c+out*.38+along*(-.8+i*.2)+Vector3(0,.34,0),.03,STICK*dice.randf_range(.9,1.2),4)
	if n<2:return
	for i in 12:
		var way=(along*(1. if i%2 else -1.)+out*dice.randf_range(-.4,.4)).normalized()
		Shelter.bough(b,dice,c+along*dice.randf_range(-.6,.6)+out*dice.randf_range(-.2,.2)+Vector3(0,.4+.006*i,0)-way*.3,way,way.cross(Vector3.UP),Vector3.UP,.55,Color("6c7441"),0.)

# Split poles lashed on two trestles, a flat stone to knap on, tools at hand.
func bench(b,dice,c:Vector3,out:Vector3,n:int):
	var along=Vector3(-out.z,0,out.x)
	b.tag=Vector2(5.,.2)
	for s in [-1.,1.]:
		for e in [-1.,1.]:b.rod(c+along*.72*s+out*.36*e+Vector3(0,-.1,0),c+along*.6*s+out*.2*e+Vector3(0,.8,0),.045,LOG*dice.randf_range(.95,1.2),5)
		b.rod(c+along*.68*s-out*.34+Vector3(0,.26,0),c+along*.68*s+out*.34+Vector3(0,.26,0),.032,STICK*.95,5)
		b.rod(c+along*.61*s-out*.36+Vector3(0,.76,0),c+along*.61*s+out*.36+Vector3(0,.76,0),.045,LOG*1.15,5)
		for e in [-1.,1.]:b.box(c+along*.61*s+out*.21*e+Vector3(0,.75,0),Vector3(.13,.1,.13),Color("cdb877")*.85,Basis(Vector3.UP,.6))
	b.rod(c-along*.7+Vector3(0,.27,0),c+along*.7+Vector3(0,.27,0),.032,STICK,5)
	if n<2:return
	var way=Basis(along,Vector3.UP,along.cross(Vector3.UP))
	for i in 5:b.box(c+out*(-.3+.15*i)+along*dice.randf_range(-.04,.04)+Vector3(0,.83+dice.randf_range(-.006,.006),0),Vector3(1.62,.055,.14),Color("b98f5c")*dice.randf_range(.78,1.05),way)
	# The stone, a coil of string, a knife stuck in the wood, shavings below.
	b.box(c-along*.5+out*.04+Vector3(0,.9,0),Vector3(.34,.09,.28),STONE*.95,Basis(Vector3.UP,.35))
	for i in 7:
		var a=i*TAU/7.
		b.rod(c+along*.5+out*.14+Vector3(cos(a)*.085,.875,sin(a)*.085),c+along*.5+out*.14+Vector3(cos(a+.9)*.085,.875,sin(a+.9)*.085),.022,Color("cdb877"),4)
	b.rod(c+along*.12-out*.12+Vector3(0,.95,0),c+along*.16-out*.16+Vector3(0,1.07,0),.02,Color("6b4c33"),5)
	b.box(c+along*.1-out*.1+Vector3(0,.9,0),Vector3(.012,.11,.035),Color("9aa3a8"),way)
	b.rod(c-along*.12+out*.2+Vector3(0,.88,0),c+along*.3+out*.24+Vector3(0,.88,0),.02,STICK*1.2,5)
	for i in 9:b.box(c-out*dice.randf_range(.1,.6)+along*dice.randf_range(-.6,.6)+Vector3(0,.012,0),Vector3(.09,.012,.03),Color("d9b981")*dice.randf_range(.8,1.05),Basis(Vector3.UP,dice.randf()*3.))
	b.tag=Vector2(0.,.3)

# --- Roofs ------------------------------------------------------------------------------

# Roofs that touch are one roof: it rises from its rim towards the middle.
func rebuild_roofs():
	for r in caps:caps[r].queue_free()
	caps.clear()
	roof_of.clear()
	var done={}
	var region=0
	for k in pieces:
		if k.z!=ROOF or pieces[k].kind!="roof" or pieces[k].n==0:continue
		var c=Vector2i(k.x,k.y)
		if done.has(c):continue
		var cells=[c]
		var rows={c:pieces[k]}
		done[c]=true
		var i=0
		while i<cells.size():
			for step in NEXT:
				var n=cells[i]+step
				var o=pieces.get(Vector3i(n.x,n.y,ROOF))
				if done.has(n) or o==null or o.kind!="roof" or o.n==0 or absf(o.level-pieces[k].level)>.4:continue
				done[n]=true
				cells.append(n)
				rows[n]=o
			i+=1
		for n in cells:roof_of[n]=region
		var b=Batch.new()
		b.chill=L.cold(middle(k))
		var from=origin(block_of(k))+Vector3(0,pieces[k].level,0)
		cap(b,cells,rows,from)
		var node=b.put(self,mat)
		node.position=from
		caps[region]=node
		region+=1
	under=-2

# from: where the mesh lies; heights are measured from the level of the first cell.
func cap(b,cells:Array,rows:Dictionary,from:Vector3):
	var full={}
	for c in cells:full[c]=true
	# Steps from the rim to each corner of the grid.
	var rise={}
	var edge_of=[]
	for c in cells:
		for v in [c,c+Vector2i(1,0),c+Vector2i(0,1),c+Vector2i(1,1)]:
			if rise.has(v):continue
			var closed=full.has(v) and full.has(v-Vector2i(1,0)) and full.has(v-Vector2i(0,1)) and full.has(v-Vector2i(1,1))
			rise[v]=99 if closed else 0
			if not closed:edge_of.append(v)
	var i=0
	while i<edge_of.size():
		var v=edge_of[i]
		i+=1
		for dx in range(-1,2):
			for dy in range(-1,2):
				var n=v+Vector2i(dx,dy)
				if rise.get(n,0)>rise[v]+1:
					rise[n]=rise[v]+1
					edge_of.append(n)
	for c in cells:
		var q=rows[c]
		var looks=[q.n,shabby(q.hp),from,rise[c],rise[c+Vector2i(1,0)],rise[c+Vector2i(0,1)],rise[c+Vector2i(1,1)]]
		for step in NEXT:looks.append(full.has(c+step))
		var old=thatch.get(c)
		if old==null or old[0]!=looks:
			var one=Batch.new()
			one.chill=b.chill
			one_cap(one,c,q,full,rise,Vector3(c.x*CELL,0,c.y*CELL)-Vector3(from.x,0,from.z))
			old=[looks,one]
			thatch[c]=old
		join(b,old[1])

static func join(all,b):
	all.verts.append_array(b.verts)
	all.normals.append_array(b.normals)
	all.colors.append_array(b.colors)
	all.uvs.append_array(b.uvs)
	all.uv2s.append_array(b.uv2s)

func one_cap(b,c:Vector2i,q:Dictionary,full:Dictionary,rise:Dictionary,at:Vector3):
	var dice=RandomNumberGenerator.new()
	dice.seed=hash(Vector2i(c.x,c.y))
	const PITCH:=.95
	var top=TALL+.06
	var ring=[Vector2i(0,0),Vector2i(1,0),Vector2i(1,1),Vector2i(0,1)]
	var sides=[Vector2i(0,-1),Vector2i(1,0),Vector2i(0,1),Vector2i(-1,0)]
	var v=[]
	var least=99
	for r in ring:
		var h=rise[c+r]
		least=mini(least,h)
		v.append(at+Vector3(r.x*CELL,top+h*PITCH,r.y*CELL))
	var peak=at+Vector3(CELL*.5,top+(least+.5)*PITCH,CELL*.5)
	b.tag=Vector2(0.,.3)
	# Beams, then laths, then the cover from the eaves up.
	for r in 4:
		if (r+c.x+c.y)%2==0 or q.n>1:b.rod(v[r]-Vector3(0,.06,0),peak-Vector3(0,.06,0),.06,LOG*dice.randf_range(.9,1.1),5,.05)
	for s in 4:
		if not full.has(c+sides[s]):b.rod(v[s]+Vector3(0,-.02,0),v[(s+1)%4]+Vector3(0,-.02,0),.09,LOG*1.05,6)
	if q.n>=2:
		for s in 4:
			for t in [.33,.66]:b.rod(v[s].lerp(peak,t),v[(s+1)%4].lerp(peak,t),.026,STICK*1.15,4)
	if q.n<3:return
	b.tag=Vector2(5.,.2)
	var worn=shabby(q.hp)
	for s in 4:
		var a=v[s]
		var e=v[(s+1)%4]
		var open=not full.has(c+sides[s])
		var out=Vector3(sides[s].x,0,sides[s].y)
		var up=(e-a).cross(peak-a).normalized()
		if up.y<0.:up=-up
		for row in mini(3,q.n-2):
			var lo=row/3.
			var hi=minf(1.,(row+1.35)/3.)
			var a0=a.lerp(peak,lo)
			var e0=e.lerp(peak,lo)
			var a1=a.lerp(peak,hi)
			var e1=e.lerp(peak,hi)
			if open and row==0:
				# The eaves hang over.
				a0+=out*.3-Vector3(0,.2,0)
				e0+=out*.3-Vector3(0,.2,0)
			var lift0=up*(.13+.05*row)
			var lift1=up*(.06+.03*row)
			var bits=5
			for k in bits:
				if worn>0 and dice.randf()<.12*worn:continue
				var t0=k/float(bits)
				var t1=(k+1.)/bits
				var tone=[Color("8a7a4a"),Color("7d7446"),Color("94834f")][(k+row)%3]*dice.randf_range(.82,1.08)
				var hang=Vector3(0,-dice.randf_range(0.,.07),0)
				sheet(b,[a0.lerp(e0,t0)+lift0+hang,a1.lerp(e1,t0)+lift1,a1.lerp(e1,t1)+lift1,a0.lerp(e0,t1)+lift0+hang],tone,up)
				# Its thickness, seen from below at the rim.
				if row==0 or dice.randf()<.5:sheet(b,[a0.lerp(e0,t0)+hang,a0.lerp(e0,t0)+lift0+hang,a0.lerp(e0,t1)+lift0+hang,a0.lerp(e0,t1)+hang],tone*.7,out if open else -up)

static func sheet(b,p:Array,col:Color,up:Vector3):
	if (p[1]-p[0]).cross(p[2]-p[0]).dot(up)>0.:b.quad(p[0],p[1],p[2],p[3],col)
	else:b.quad(p[3],p[2],p[1],p[0],col)
