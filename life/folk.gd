extends Node3D
# Other people who are still alive. Few, and where they camp follows from the seed: loners
# and couples in the woods, traders by the road, robbers out of sight of it. Now and then
# one comes to him instead. They sit at their fire, work, sleep, keep the dead off, trade,
# ask for help and teach their trade; who is robbed, struck or shot at does not forget.
const L=preload("res://world/land.gd")
const Flyover=preload("res://world/flyover.gd")
const Items=preload("res://life/items.gd")
const Loot=preload("res://life/loot.gd")
const Person=preload("res://life/person.gd")
const Figure=preload("res://life/figure.gd")
const Parts=preload("res://life/parts.gd")
const Motion=preload("res://life/motion.gd")
const Batch=preload("res://world/batch.gd")
const Errand=preload("res://life/errand.gd")
var errand:=Errand.new()
const Depths=preload("res://life/depths.gd")
const CELL:=300.
# Share of cells somebody camps in.
const SETTLED:=.34
const WAKE:=72.
const LEAVE:=98.
const MOST:=7
const MEN:=["Thomas","Daniel","Marcus","Edgar","Viktor","Samuel","Henrik","Adrian","Lucas","Owen","Martin","Simon","Felix","Walter","Noah","Jonas"]
const WOMEN:=["Clara","Hannah","Nora","Evelyn","Ingrid","Ruth","Alice","Vera","Julia","Marta","Irene","Claire","Sofia","Astrid"]
# Who sells and what they have about them.
const TRADE:={"chip":4,"solder":3,"magazine":3,"solder_iron":1,"cell":2,"dead_radio":2,"vitamins":3,"cartridges":2,"gun_oil":2,"beans":9,"tuna":7,"compote":5,"biscuits":6,"honey":3,"salt":7,"flour":4,"seeds":7,"bandage":7,"antibiotic":2,"painkiller":5,"cologne":5,"matches":6,"lighter":4,"candle":4,"nail":6,"thread":4,"needle":2,"rounds":4,"shells":3,"hammer":2,"saw":2,"axe":2,"knife":3,"pistol":1,"battery":1,"oil":2,"canister":2,"boots":3,"parka":1,"bag":2,"pack":1,"radio":1,"book":3,"bulb":2,"wire":2,"chocolate":4,"tea_bag":5,"harmonica":1,"rod":2}
const CAMP:={"beans":7,"tuna":4,"jerky":4,"walnut":6,"rosehip":4,"rag":5,"bandage":4,"cord":7,"flint":4,"salt":3,"knife":2,"matches":4,"clean_water":6,"tea_bag":4,"thyme":3,"yarrow":3,"honey":2,"scarf":2,"blanket":1,"arrow":3,"resin":3,"cards":1,"seeds":3}
const LOOTED:={"chip":3,"dead_radio":2,"rounds":5,"shells":3,"chocolate":5,"cologne":4,"lighter":5,"knife":4,"beans":6,"painkiller":4,"bandage":4,"crowbar":2,"radio":1,"leather_jacket":1,"flashlight":3,"soda":4}
# What one may be short of: [thing, how many, words, reward in worth].
const WANTS:=[["bandage",2,"Yaram kapanmıyor. İki sargı bezi bulursan borcum olur",26.],["antibiotic",1,"Ateşim düşmüyor, antibiyotik lazım",60.],["stick",8,"Belim tutuldu, eğilemiyorum. Sekiz dal toplar mısın",9.],
	["clean_water",2,"Dere suyu midemi bozdu. İki şişe temiz su versen",15.],["beans",2,"Üç gündür ağzıma bir şey girmedi. İki konserve olsa",24.],["cord",4,"Çadırın ipleri koptu, dört ot ipi gerek",12.],["matches",1,"Ateşi hep canlı tutmak zorundayım. Bir kutu kibrit",22.],
	["salt",1,"Et bozuluyor. Bir paket tuz",16.],["blanket",1,"Geceleri donuyorum, bir battaniye",30.],["nail",10,"Kulübeyi onaracağım, on çivi",22.],["yarrow",3,"Civanperçemi lazım, üç tane. Kanı durduruyor",12.],["painkiller",1,"Dişim ağrıyor, dayanamıyorum. Ağrı kesici",24.]]
# Those behind a wall are not hungry or cold; what they lack is for all of them.
const NEEDS:=[["bandage",3,"Revirde sargı bezi kalmadı. Üç tane bulursan çok işe yarar",34.],["antibiotic",1,"Bir hastamız var, ateşi düşmüyor. Antibiyotik lazım",60.],["nail",15,"Surun bir yeri gevşedi, on beş çivi gerek",30.],["salt",2,"Kışlık et tuzlayacağız, iki paket tuz lazım",30.],
	["seeds",1,"Yeni tarh açtık, ekecek tohum yok",20.],["matches",2,"Nöbette ateş yakacak kibrit bitti, iki kutu",34.],["arrow",6,"Kuledekilerin oku azaldı. Altı ok yapar mısın",22.],["painkiller",2,"Yaşlılarımızın ağrısı dinmiyor, iki ağrı kesici",40.],["cloth",3,"Yama yapacak kumaş kalmadı, üç parça",28.],["wire",1,"Kapının telsizi sustu, bir makara tel gerek",20.]]
# Weapons in other hands: [harm to him, kinds of wound, reach, seconds].
const ARM:={"bat":[.07,["bruise","bruise","cut"],1.75,1.25],"knife":[.08,["cut","cut","deep"],1.35,.95],"axe":[.13,["deep","cut"],1.7,1.45],"crowbar":[.09,["bruise","cut"],1.65,1.2],"club":[.06,["bruise"],1.6,1.25]}
# What things are worth where nobody prints money any more.
const WORTH:={"mesh":14.,"barbed":9.,"cement":9.,"lime":5.,"raw_lime":1.,"tin":7.,"glass":8.,"sack":1.6,"pickaxe":26.,"iron_pick":22.,"sledge":24.,"screwdriver":12.,"pliers":12.,"multitool":34.,"rake":7.,"pitchfork":16.,"scythe":22.,"tape":9.,"chainsaw":95.,"power_drill":48.,"grinder":52.,"helmet":42.,"gasmask":60.,"nvg":125.,"heatgog":138.,"plate_vest":118.,"camo_top":16.,"camo_legs":18.,"combat_boots":26.,"army_pack":52.,"filter":22.,"batteries":12.,"binoculars":46.,"field_radio":85.,"medkit":58.,"ration":21.,"carbine":136.,"smg":122.,"mil_rounds":3.4,"grenade":48.,"bayonet":26.,"chip":3.,"circuit":14.,"solder":4.,"solder_iron":16.,"cell":13.,"magazine":9.,"dynamo":26.,"lure":18.,"sensor":34.,"solar":130.,"dead_flashlight":4.,"dead_radio":12.,"dead_heater":7.,"dead_coolbox":12.,"dead_generator":28.,"dead_set":7.,"walnut":1.2,"chestnut":1.,"roasted":1.3,"berries":.4,"rosehip":.7,"mushroom":.4,"grilled":.8,"apple":.8,"antibiotic":45.,"painkiller":18.,"bandage":9.,"cologne":13.,"syrup":13.,"calmer":14.,"charcoal":9.,"rounds":2.2,"shells":3.4,"cartridges":3.8,"revolver":92.,"rifle":138.,"sawn":70.,"gun_oil":14.,"scope":60.,"silencer":75.,"choke":24.,"gunlamp":28.,"strap":18.,"vitamins":20.,"pistol":85.,"shotgun":110.,"matches":13.,"lighter":20.,"salt":5.,"flour":6.,"drybean":4.,"seeds":9.,"book":26.,"novel":11.,"harmonica":18.,"cards":8.,"radio":48.,
	"battery":38.,"tyre":24.,"belt":14.,"generator":120.,"coolbox":45.,"canister":12.,"oil":10.,"antifreeze":8.,"hose":8.,"jack":16.,"pump":12.,"patch":12.,"wire":10.,"bulb":6.,"lamp":14.,"flashlight":18.,"nail":.7,"thread":2.4,"cloth":6.,"needle":8.,"leather":14.,"scrap":4.,"candle":4.,"soap":5.,"pot":14.,"blanket":14.,
	"bow":30.,"arrow":1.6,"fletched":2.6,"iron_arrow":5.,"spear":14.,"rod":14.,"bat":14.,"crowbar":20.,"nailed_bat":20.,"stick":.3,"stone":.3,"grass":.05,"rag":1.,"paper":.6,"log":1.,"bough":.15,"flint":1.5,"cord":1.4,"bottle":1.,"tea_bag":3.,"linden":3.,"letter":0.,"valve":2.,"dirty_water":.4,"clean_water":3.,"plank":2.2,"wool":3.,"honey":14.,"chocolate":9.}

# Whether there is anybody at all; the checks of other things turn it off.
static var share:=1.
# More camps than there were, once the doors of EDEN stand open (life/fate.gd).
static var crowd:=1.

var life
var game
# Cell -> camp or {}; follows from the seed.
static var sites:={}
# key -> what has passed between him and one of them. See fresh().
var met={}
# Places somebody told him of: [kind, place, word].
var known=[]
# Who is about.
var list=[]
# Cell -> [node, discs, fire] of the camps at hand.
var camps={}
var version:=0
# The one he talks to.
var partner=null
var look:=0.
var due:=-1.
var visits:=0
var dice=RandomNumberGenerator.new()

func setup(to):
	life=to
	game=to.game
	dice.seed=41

func _exit_tree():errand.end()

# Whoever is about is gone; what is known of them stays.
func clear_near():
	for z in list.duplicate():vanish(z)
	partner=null

func clear():
	for z in list:z.node.queue_free()
	list=[]
	for c in camps.keys():strike(c)
	met={}
	known=[]
	partner=null
	due=-1.
	visits=0
	version+=1

func pack()->Dictionary:
	return {"met":met,"known":known,"due":due,"visits":visits}

func unpack(from:Dictionary):
	clear()
	met=from.get("met",{})
	known=from.get("known",[])
	# Places are called as their signs call them today, whatever an old save says.
	for q in known:q[2]=place_now(q)
	due=from.get("due",-1.)
	visits=from.get("visits",0)

static func place_now(q:Array)->String:
	if q[0]=="town":
		var n=L.nearest_node(q[1])
		return n.name if not n.is_empty() and n.p.distance_to(q[1])<n.radius else q[2]
	if q[0]=="haven" or q[0]=="danger" and q[2]!="Haydut" and not q[2] in L.Landmark.WORD.values():return L.Landmark.Safe.name_in(L.Landmark.Safe.cell_of(q[1])).capitalize()
	return q[2]

func lit()->Array:
	return list.map(func(z):return z.fig.material)

# --- Where ------------------------------------------------------------------------------

static func cell_of(p:Vector2)->Vector2i:
	return Vector2i((p/CELL).floor())

static func site(c:Vector2i)->Dictionary:
	if sites.has(c):return sites[c]
	if sites.size()>400:sites.clear()
	sites[c]=survey_cell(c)
	return sites[c]

# Whose camp is in this cell, and where. Safe beside the game.
static func survey_cell(c:Vector2i)->Dictionary:
	var luck=L.hash2(c.x,c.y,1101)
	if luck>SETTLED*crowd:return {}
	var roll=L.hash2(c.x,c.y,1102)
	var kind="loner" if roll<.36 else ("pair" if roll<.6 else ("trader" if roll<.79 else "robbers"))
	if luck>SETTLED and kind=="robbers":kind="pair"
	for k in (26 if kind=="trader" else 9):
		var p=(Vector2(c)+Vector2(.1+.8*L.hash2(c.x,c.y,1110+k*2),.1+.8*L.hash2(c.x,c.y,1111+k*2)))*CELL
		if L.dist(p)<18. or L.slope(p).length()>.13:continue
		if not L.Landmark.near(Rect2(p,Vector2.ZERO).grow(70.)).is_empty():continue
		var gap=absf(L.road_at(p)[0])
		if gap<(11. if kind=="trader" else 30.) or kind=="trader" and gap>120.:continue
		var n=L.nearest_node(p)
		if not n.is_empty() and p.distance_to(n.p)<n.radius+(18. if kind=="trader" else 60.):continue
		# No robbers near where lives begin.
		if kind=="robbers" and L.camps.any(func(q):return p.distance_to(q)<380.):kind="loner"
		return {"key":"%d,%d"%[c.x,c.y],"p":p,"kind":kind,"new":luck>SETTLED,"turn":L.hash2(c.x,c.y,1103)*TAU,"n":{"loner":1,"pair":2,"trader":1,"robbers":2+int(L.hash2(c.x,c.y,1104)*1.6)}[kind]}
	return {}

# Whether there is anybody at a camp: no robbers in the first days, none if he wants none.
func awake(s:Dictionary)->bool:
	if s.is_empty() or share<=0.:return false
	# Newcomers do not settle in front of what he has built.
	if s.get("new",false):
		if not s.has("room"):s.room=not life.builds.pieces.values().any(func(q):return Vector2(q.at.x,q.at.y).distance_to(s.p*.5)<35.)
		if not s.room:return false
	if s.kind!="robbers":return true
	return life.person.k("rob")>0. and life.time-life.began>2.

# The nearest camp of a kind, looked for cell by cell.
func nearest_camp(p:Vector2,kinds:Array,rings:=4)->Dictionary:
	var best={}
	# Only what has been worked out already (scout()): no pause while he speaks.
	for r in rings+1:
		for x in range(-r,r+1):
			for y in range(-r,r+1):
				if maxi(absi(x),absi(y))!=r:continue
				var s=sites.get(cell_of(p)+Vector2i(x,y),{})
				if s.is_empty() or not s.kind in kinds:continue
				if best.is_empty() or s.p.distance_to(p)<best.p.distance_to(p):best=s
		if not best.is_empty() and best.p.distance_to(p)<r*CELL:break
	return best

func learn():
	var got=errand.take()
	if got.is_empty():return
	if sites.size()>400:sites.clear()
	sites[got[0]]=got[1]

# One more cell of the land around at a time.
const FAR:=4
func scout(p:Vector2):
	learn()
	if not errand.idle():return
	var c=cell_of(p)
	for r in FAR+1:
		for x in range(-r,r+1):
			for y in range(-r,r+1):
				if maxi(absi(x),absi(y))==r and not sites.has(c+Vector2i(x,y)):
					errand.ask(c+Vector2i(x,y),survey_cell.bind(c+Vector2i(x,y)))
					if not Errand.aside:learn()
					return

# --- Who --------------------------------------------------------------------------------

# Follows from the camp and the number in it: name, trade, looks, clothes.
static func who(key:String,i:int,kind:String)->Dictionary:
	var r=RandomNumberGenerator.new()
	r.seed=hash([L.SEED,key,i,"folk"])
	var woman=r.randf()<(.22 if kind=="robbers" else .45)
	var jobs=Person.JOBS.keys().filter(func(j):return j!="none")
	var out={"name":(WOMEN if woman else MEN)[r.randi_range(0,(WOMEN.size() if woman else MEN.size())-1)],"woman":woman,"job":jobs[r.randi_range(0,jobs.size()-1)]}
	out.look={"skin":r.randi_range(0,3),"hair":r.randi_range(0,Person.HAIRS.size()-1),"long":woman and r.randf()<.85,"beard":0 if woman else r.randi_range(0,2),"top":r.randi_range(0,Person.TOPS.size()-1)}
	out.brave=r.randf()<.6 or kind=="robbers"
	out.wary=r.randf()<.35 and kind!="trader"
	out.arm=["bat","knife","axe","crowbar","club"][r.randi_range(0,4)]
	out.gun=kind=="robbers" and i==0 and r.randf()<.4
	out.size=r.randf_range(.93,.97) if woman else r.randf_range(.98,1.04)
	out.hat=["cap","beanie","","",""][r.randi_range(0,4)]
	# How they are built. Drawn last, so that whoever was known before stays who he was.
	out.old=r.randf()<.17
	var hair=[0,0,0,0,4,5][r.randi_range(0,5)]
	if woman:hair=[1,1,2,2,3,4][r.randi_range(0,5)] if out.look.long else [0,3,2][r.randi_range(0,2)]
	elif out.old:hair=[0,5,5][r.randi_range(0,2)]
	out.look.merge({"woman":woman,"style":hair,"fat":[0.,0.,0.,-.012,.02,.04][r.randi_range(0,5)]})
	out.look.long=hair==1
	if out.old:out.look.hair=4
	# Drawn from who he is, so that nothing drawn before changes.
	out.look.build=4 if out.old else (3 if out.look.fat>.03 else (1 if out.look.fat<0. else [0,0,2,2,1][posmod(hash([L.SEED,key,i,"build"]),5)]))
	# The ones the great story knows by name.
	var known_=Depths.VOSS if kind=="voss" else (Depths.CAST.values()[i] if kind=="eden" else {})
	if not known_.is_empty():
		for q in ["name","woman","old","job"]:out[q]=known_[q]
		out.look.woman=out.woman
		out.look.long=false
		out.look.beard=0
		if not out.woman:out.look.style=0
		out.look.merge(known_.look,true)
		out.look.build=0 if known_.has("small") else (4 if out.old else [0,1,2,0][posmod(hash(out.name),4)])
		out.size=known_.get("small",1.)*(.95 if out.woman else 1.01)
		out.hat=""
		out.wary=false
		out.gun=false
	return out

func dressed(w:Dictionary)->Dictionary:
	var mean=game.climate.mean_air(life.time)
	var worn={}
	var trade=Person.JOBS[w.job][3]
	for slot in trade:worn[slot]=Items.make(trade[slot][0],1,{"tint":trade[slot][1]} if trade[slot][1]!="" else {})
	for id in (["sweater","parka","thermal","boots","beanie","gloves"] if mean<5. else (["shirt","jacket","jeans","boots"] if mean<14. else ["tee","jeans","sneakers"])):
		var slot=Items.DEF[id].slot
		if not worn.has(slot):worn[slot]=Items.make(id)
	if not trade.has("top"):worn.top.tint=Person.TOPS[w.look.top]
	if w.hat!="" and not worn.has("hat"):worn.hat=Items.make(w.hat)
	vary(w,worn,mean)
	return worn

# No two wear the same: what else there was in the wardrobe, just as warm.
const DYES:=["5a4c40","3d434d","4a4f3c","6b4a52","2f3a4a","7a6a52","4c5a68"]
func vary(w:Dictionary,worn:Dictionary,mean:float):
	var trade=Person.JOBS[w.job][3]
	var r=RandomNumberGenerator.new()
	r.seed=hash([w.name,w.job,snappedf(w.size,.0001)])
	var dye=func()->String:return DYES[r.randi_range(0,DYES.size()-1)]
	var put=func(id:String,tint:=""):worn[Items.DEF[id].slot]=Items.make(id,1,{"tint":tint} if tint!="" else {})
	if not trade.has("top"):
		var had=worn.top.tint
		if mean<5.:put.call(["sweater","sweater","hoodie"][r.randi_range(0,2)],had)
		elif mean<14.:put.call(["shirt","sweater","hoodie"][r.randi_range(0,2)],had)
		else:put.call(["tee","tee","shirt"][r.randi_range(0,2)],had)
	if worn.top.id=="shirt":
		var print_=2 if w.job in ["lumber","farmer"] else (0 if trade.has("top") else [0,1,2][r.randi_range(0,2)])
		if print_>0:worn.top.weave=print_
	elif worn.top.id=="sweater" and r.randf()<.5:worn.top.weave=4
	if mean<5.:put.call(["parka","parka","long_coat"][r.randi_range(0,2)],dye.call())
	elif mean<14.:
		var coat=["jacket","jacket","leather_jacket","blazer","vest"][r.randi_range(0,4)]
		put.call(coat,dye.call() if coat!="leather_jacket" else "")
	if not trade.has("legs"):
		if w.look.woman and r.randf()<.4 and mean>=5.:put.call("skirt",dye.call())
		elif mean>=5.:put.call(["jeans","jeans","cargo","track"][r.randi_range(0,3)])
	# What one knows a trade by.
	if mean>=5.:
		if w.job=="cook":put.call("apron")
		elif w.job=="nurse":put.call("lab_coat")
		elif w.job=="teacher":put.call("blazer")
		elif w.job=="motor" and mean>=14.:put.call("hivis")
	if w.job=="police":put.call("cap","26303f")
	elif w.old and mean>=0.:
		if w.look.woman:put.call("kerchief",["9c4a4a","5d6f8a","c9b98a","6d5a7a"][r.randi_range(0,3)])
		else:put.call("flat_cap")
	elif w.job=="farmer" and mean>=14.:put.call("straw_hat")

# What is remembered of one of them, made the first time.
func memory(z:Dictionary)->Dictionary:
	var seller=z.kind=="trader" or z.get("role","")=="trade"
	if not met.has(z.key):
		met[z.key]={"trust":{"trader":.1,"robbers":-.4}.get(z.kind,-.05 if z.who.wary else .05),"goods":[],"day":-99.,"hp":1.,"asked":-99.,"ask":{},"news":-99.,"taught":-99.,"calm":-99.}
		if z.has("role"):met[z.key].trust=snappedf(.08+life.havens.trust()*.8,.01)
		if z.kind!="robbers":met[z.key].trust=snappedf(met[z.key].trust+life.onair.fame(),.01)
	var m=met[z.key]
	if life.time-m.day>5.:
		var r=RandomNumberGenerator.new()
		r.seed=hash([z.key,int(life.time/5.)])
		var n={"trader":r.randi_range(13,18),"robbers":r.randi_range(2,4)}.get("trader" if seller else z.kind,r.randi_range(4,7))
		var things=Loot.draw(r,{"trader":TRADE,"robbers":LOOTED}.get("trader" if seller else z.kind,CAMP),n,life.time)
		for i in things:
			if i.has("born"):i.born=snappedf(life.time-Items.DEF[i.id].days*r.randf_range(.05,.4),.01)
			i.erase("hole")
			# Some of what he got before is still there.
		m.goods=m.goods.filter(func(_i):return r.randf()<.4)
		for i in things:Items.put(m.goods,i)
		# What these people have more of than others.
		if z.has("role") and life.havens.creed!="":
			for q in life.havens.Creed.CREEDS[life.havens.creed].own:
				var n_=r.randi_range(0,q[1]) if not seller else q[1]
				if n_>0:Items.put(m.goods,Items.make(q[0],n_,{"born":snappedf(life.time-.5,.01)} if Items.DEF[q[0]].has("days") else {}))
		m.day=snappedf(life.time,.01)
	return m

func appear(key:String,i:int,kind:String,p:Vector2,home,at=null,job:="")->Dictionary:
	var w=who(key,i,kind)
	if job!="":
		w.job=job
		w.wary=false
		w.gun=false
	var id="%s/%d"%[key,i]
	var node=Node3D.new()
	node.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(node)
	var fig=Figure.new()
	Person.colour(fig,w.look)
	fig.build(node,Items.outfit(dressed(w)))
	var tall=w.size*Figure.BUILDS[Person.SHAPES[w.look.build]][4]
	node.scale=Vector3.ONE*tall
	var z={"folk":true,"key":id,"kind":kind,"who":w,"home":home,"seat":at if at!=null else p,"p":p,"was":p,"y":L.y(p),"y_at":p,"yaw":dice.randf()*TAU,"aim":0.,"pace":0.,"mood":"idle","goal":Vector2.INF,"run":false,"wait":dice.randf_range(0.,4.),"stay":0.,"t":0.,
		"hp":1.7 if kind=="robbers" else 1.4,"think":dice.randf()*.3,"sees":false,"wary":0.,"heat":0.,"floor":-1,"low":false,"size":tall,"stuck":0.,"side":1.,"words":"","speak":0.,"foe":null,"swing":-1.,"rest":0.,"tired":0.,"asked":false,"job":"","node":node,"fig":fig,"motion":Motion.new(fig),"gone":false,"hit":false,"arm":"pistol" if w.gun else w.arm}
	z.aim=z.yaw
	z.motion.clock=dice.randf()*9.
	z.motion.manner(hash(w.name),w.get("old",false),w.look.get("woman",false))
	list.append(z)
	version+=1
	pose(z)
	z.motion.snap()
	return z

func vanish(z:Dictionary):
	list.erase(z)
	z.gone=true
	z.node.queue_free()
	if is_same(partner,z):partner=null
	version+=1

# --- Camps ------------------------------------------------------------------------------

# Room between the trees: the same place every time, once it was found.
func clearing(s:Dictionary)->Vector2:
	var kept=met.get("camp "+s.key)
	if kept!=null:return kept
	var solids=game.scene.solids_near(s.p,40.)
	var out=Vector2.INF
	for i in 70:
		var q=s.p+Vector2.from_angle(i*2.4)*sqrt(i)*2.6
		if L.slope(q).length()>.17 or L.dist(q)<10. or absf(L.road_at(q)[0])<8.:continue
		if solids.all(func(o):return q.distance_to(Vector2(o.x,o.y))>o.z+4.3):
			out=q
			break
	met["camp "+s.key]=out
	return out

func pitch(c:Vector2i,s:Dictionary):
	var at=clearing(s)
	if at==Vector2.INF:
		camps[c]=[null,[],null]
		return
	var b=Batch.new()
	b.chill=L.cold(at)
	b.tag=Vector2(5.,.2)
	var turn=s.turn
	var out=[]
	var y=L.y(at)
	var put=func(q:Vector2)->Vector3:
		var w=at+q.rotated(turn)
		return Vector3(w.x-at.x,L.y(w)-y,w.y-at.y)
	var basis_=Basis(Vector3.UP,-turn)
	var cloths={"loner":Color("6f7d56"),"pair":Color("9a6a42"),"trader":Color("4f7487"),"robbers":Color("4a4744")}
	tent(b,put.call(Vector2(-2.9,-.4)),basis_,cloths[s.kind])
	for k in [-.8,0.,.8]:out.append(disc(at+Vector2(-2.9,-.4+k).rotated(turn),.85))
	# A trunk to sit on, on either side of the fire.
	for k in 2:
		var q=Vector2(.2,1.55*(1 if k==0 else -1))
		var m=put.call(q)
		b.rod(m+basis_*Vector3(-.75,.17,0),m+basis_*Vector3(.75,.17,0),.17,Color("5a402b"),7,.16)
	var stack=put.call(Vector2(2.1,-2.))
	for i in 9:b.rod(stack+basis_*Vector3(-.5,.09+.17*(i/4),-.3+.19*(i%4)+.09*(i/4)),stack+basis_*Vector3(.5,.09+.17*(i/4),-.3+.19*(i%4)+.09*(i/4)),.085,Color("6b4c33")*(.85+.06*(i%5)),6,.085)
	out.append(disc(at+Vector2(2.1,-2.).rotated(turn),.5))
	if s.kind=="trader":
		stall(b,put.call(Vector2(2.3,1.7)),basis_)
		out.append(disc(at+Vector2(1.7,1.7).rotated(turn),.55))
		out.append(disc(at+Vector2(2.9,1.7).rotated(turn),.55))
	elif s.kind=="robbers":
		# What is left of other people's luggage.
		for i in 5:
			var q=Vector2(1.3+.45*(i%3),2.3+.4*(i/3))
			b.box(put.call(q)+Vector3(0,.16,0),Vector3(.38,.3,.26)*(.8+.1*(i%3)),[Color("7a2f2a"),Color("2f4a5c"),Color("5b5140")][i%3],Basis(Vector3.UP,i*1.3))
	var node=b.put(self,game.scene.mat)
	node.position=L.xyz(at)
	var f=life.fires.start(at,4.)
	f.camp=true
	f.heat=.7
	camps[c]=[node,out,f]
	version+=1
	for i in s.n:
		var id="%s/%d"%[s.key,i]
		if met.get(id,{}).get("dead",false):continue
		var seat=at+Vector2(.2+(.35 if s.n>1 else 0.)*(1 if i==2 else -1),1.38*(1 if i%2==0 else -1)).rotated(turn)
		appear(s.key,i,s.kind,seat,at,seat)

static func disc(p:Vector2,r:float)->Vector3:
	return Vector3(p.x,p.y,r)

# Gone out of sight: only what was remembered stays.
func strike(c:Vector2i):
	var q=camps[c]
	if q[0]!=null:q[0].queue_free()
	if q[2]!=null:life.fires.remove(q[2])
	camps.erase(c)
	version+=1

static func tent(b,c:Vector3,turn:Basis,col:Color):
	# A ridge tent, open towards the fire.
	var at=func(x,y,z):return c+turn*Vector3(x,y,z)
	for side in [-1.,1.]:
		for i in 6:
			var u=-1.35+i*.45
			var shade=col*(1. if (i+int(side))%2 else .9)
			var a=at.call(-.95,.02,u) if side<0 else at.call(.95,.02,u)
			var d=at.call(-.95,.02,u+.45) if side<0 else at.call(.95,.02,u+.45)
			var e=at.call(0,1.5,u)
			var g=at.call(0,1.5,u+.45)
			b.quad(a,d,g,e,shade)
			b.quad(e,g,d,a,shade*.6)
	for k in [-1.38,1.38]:
		b.rod(at.call(0,-.05,k),at.call(0,1.56,k),.035,Color("6b4c33"),5,.03)
		for s in [-1.,1.]:b.rod(at.call(0,1.5,k),at.call(.7*s,.0,k*1.55),.012,Color("c2b48c"),3,.012)
	b.box(at.call(0,.06,0),Vector3(1.6,.08,2.5),Color("5c5140"),turn)
	b.box(at.call(.3,.16,.1),Vector3(.62,.14,1.9),Color("7d4a3a"),turn)

static func stall(b,c:Vector3,turn:Basis):
	var at=func(x,y,z):return c+turn*Vector3(x,y,z)
	b.box(at.call(0,.76,0),Vector3(1.9,.06,.8),Color("8d6842"),turn)
	for x in [-.85,.85]:
		for z in [-.32,.32]:b.rod(at.call(x,-.05,z),at.call(x,.75,z),.035,Color("6b4c33"),5,.035)
	for x in [-.92,.92]:b.rod(at.call(x,-.05,-.42),at.call(x,2.,-.42),.035,Color("6b4c33"),5,.03)
	for i in 6:
		var u=-1.05+i*.35
		var col=Color("b5543f") if i%2 else Color("e2d9c2")
		b.quad(at.call(u,2.02,-.5),at.call(u+.35,2.02,-.5),at.call(u+.35,1.72,.75),at.call(u,1.72,.75),col)
		b.quad(at.call(u,1.72,.75),at.call(u+.35,1.72,.75),at.call(u+.35,2.02,-.5),at.call(u,2.02,-.5),col*.65)
	for x in [-.92,.92]:b.rod(at.call(x,.7,.62),at.call(x,1.73,.7),.025,Color("6b4c33"),4,.025)
	var goods=[Color("b8483c"),Color("3f6f8f"),Color("d8d0c0"),Color("5c7a48"),Color("c49a3c")]
	for i in 11:
		var x=-.8+.16*i
		if i%3==0:b.rod(at.call(x,.79,-.12+.2*(i%2)),at.call(x,.95,-.12+.2*(i%2)),.06,goods[i%5],8,.06)
		else:b.box(at.call(x,.86,-.1+.22*(i%2)),Vector3(.13,.14,.17),goods[i%5],turn*Basis(Vector3.UP,i*.7))

# Tents and stalls, for whoever walks there.
func discs(p:Vector2)->Array:
	var out=[]
	for q in camps.values():
		if q[2]!=null and q[2].p.distance_to(p)<60.:out.append_array(q[1])
	out.append_array(life.havens.discs())
	return out

# --- Coming and going -------------------------------------------------------------------

func gather(p:Vector2):
	life.havens.gather(p)
	for c in camps.keys():
		var s=site(c)
		if s.p.distance_to(p)>LEAVE+20.:strike(c)
	for z in list.duplicate():
		if z.p.distance_to(p)>LEAVE+15. or z.kind=="visitor" and z.p.distance_to(p)>62. and z.mood in ["leave","flee"]:vanish(z)
	var mid=cell_of(p)
	for x in range(-1,2):
		for y in range(-1,2):
			var c=mid+Vector2i(x,y)
			if camps.has(c) or not sites.has(c):continue
			var s=site(c)
			if s.is_empty() or s.p.distance_to(p)>WAKE or list.size()+s.n>MOST or not awake(s):continue
			# Not before the ground there has been built.
			if not game.scene.ready_at(s.p,40.):continue
			pitch(c,s)
			return
	for q in camps.values():
		if q[2]!=null and list.any(func(z):return z.home!=null and z.home.distance_to(q[2].p)<1.):q[2].wood=maxf(q[2].wood,3.)

# Now and then somebody finds him.
func hours(h:float):
	for m in met.values():
		if m is Dictionary and m.get("hp",1.)<1. and not m.get("dead",false):m.hp=minf(1.,m.hp+h*.012)
	if life.over!="" or share<=0.:return
	if due<0.:due=snappedf(life.time+dice.randf_range(1.6,2.8),.01)
	if life.time<due:return
	var asleep=life.body.asleep
	if asleep:
		# A thief needs an open door and a dark hour.
		if life.sheltered() or life.undead.behind_walls() or life.house.inside or life.time-life.began<3. or life.bag.is_empty() or life.person.k("rob")<=0.:return
		if dice.randf()<.5:thief()
		due=snappedf(life.time+dice.randf_range(2.,4.),.01)
		return
	if not may_come():return
	due=snappedf(life.time+dice.randf_range(2.2,4.5),.01)
	visit()

# By day, outside, with nobody else about.
func may_come()->bool:
	return not (life.body.asleep or game.climate.sun<.05 or life.driving() or life.depths.below or life.house.inside or not life.home.is_empty() or life.swimming or life.undead.chasing>0 or not list.is_empty() or game.climate.severe>.2)

func spot(p:Vector2,near:float,far:float)->Vector2:
	for i in 26:
		var q=p+Vector2.from_angle(dice.randf()*TAU)*dice.randf_range(near,far)
		if L.dist(q)<3. or L.slope(q).length()>.45:continue
		if not game.walker.inside(q,.4) and game.scene.solids_near(q,2.).all(func(o):return q.distance_to(Vector2(o.x,o.y))>o.z+.4):return q
	return Vector2.INF

# hello: what he says first; gift: what he lays down then. false when there is no room.
func visit(what:="",hello:="",gift:=[])->bool:
	var days=life.time-life.began
	if what=="":
		var r=dice.randf()
		what="robbers" if r<.3*life.person.k("rob") and days>3. else ("trader" if r<.62 else "needy")
	var q=spot(life.here(),30.,40.)
	if q==Vector2.INF:return false
	visits+=1
	var key="v%d"%visits
	for i in (2 if what=="robbers" and days>8. and dice.randf()<.5 else 1):
		var z=appear(key,i,{"needy":"loner"}.get(what,what),q+Vector2(1.1*i,0),null)
		z.kind={"needy":"visitor","trader":"trader","robbers":"robbers"}[what]
		z.visitor=true
		z.mood="come"
		z.stay=80.
		if hello!="":z.hello=hello
		if not gift.is_empty():
			z.gift=gift
			memory(z).trust=.5
		elif what=="needy":
			memory(z).trust=.1
			want(z)
	if what!="robbers":life.say("Biri sana doğru geliyor: %s"%life.wild.side(q-life.here()),6.)
	return true

# Hands in the bag while he sleeps in the open.
func thief():
	var q=spot(life.here(),4.5,7.)
	if q==Vector2.INF:return
	visits+=1
	var z=appear("v%d"%visits,0,"robbers",q,null)
	z.visitor=true
	var m=memory(z)
	m.goods=[]
	for i in 3:
		var best=null
		for k in life.bag:
			if best==null or value(k)*k.n>value(best)*best.n:best=k
		if best==null:break
		life.bag.erase(best)
		m.goods.append(best)
	z.mood="flee"
	z.stay=40.
	z.loot=true
	life.wake("Biri çantanı karıştırıyordu! Kaçıyor: %s"%life.wild.side(q-life.here()))

# --- Worth ------------------------------------------------------------------------------

# One piece of it.
static func value(i:Dictionary,today:=0.)->float:
	var d=Items.DEF[i.id]
	var v=0.
	if WORTH.has(i.id):v=WORTH[i.id]
	elif d.has("slot"):v=3.+d.get("clo",0.)*24.+d.get("room",0.)*1.6
	elif d.has("tool"):v=4.+d.get("power",1.)*7.
	elif d.has("kcal"):v=d.kcal*.018+maxf(0.,d.get("litres",0.))*2.
	else:v=clampf(d.kg*2.,.4,8.)
	if d.has("uses") and i.has("left"):v*=.2+.8*clampf(i.left/float(d.uses),0.,1.2)
	if i.has("size"):v*=i.size
	v*=1.-.7*i.get("hole",0.)
	if i.has("petrol"):v+=i.petrol*5.
	if i.has("load"):v+=i.load*2.
	for f in i.get("fit",{}):v+=WORTH[f]
	if today>0.:v*=[1.,.5,.0][Items.rot(i,today)]
	return v

# What he asks for his things, over what they are worth: friends pay less.
static func markup(trust:float)->float:
	return lerpf(1.7,1.08,smoothstep(-.1,.9,trust))

func like(z:Dictionary,by:float):
	var m=memory(z)
	m.trust=snappedf(clampf(m.trust+by,-1.,1.),.01)
	# What one of them thinks of him the others hear.
	if z.has("role") and by>-.5:life.havens.like(by*.5)

# [his things and how many, the other's things and how many]: whether it is agreed.
func fair(z:Dictionary,mine:Array,his:Array)->float:
	var give=0.
	var get_=0.
	for q in mine:give+=value(q[0],life.time)*q[1]
	for q in his:get_+=value(q[0],life.time)*q[1]
	return give-get_*markup(memory(z).trust)

func swap(z:Dictionary,mine:Array,his:Array)->bool:
	if his.is_empty() and mine.is_empty() or fair(z,mine,his)<-.01:return false
	var goods=memory(z).goods
	var kg=0.
	for q in his:kg+=Items.weight([q[0]])/q[0].n*q[1]
	for q in mine:kg-=Items.weight([q[0]])/q[0].n*q[1]
	if Items.stowed(life.bag)+kg>life.room()*1.2:
		life.say("Çantan bu kadarını almaz")
		return false
	for q in mine:Items.put(goods,cut(life.bag,q[0],q[1]))
	for q in his:Items.put(life.bag,cut(goods,q[0],q[1]))
	var over=fair(z,mine,his)
	like(z,.03+clampf(over*.004,0.,.12))
	life.mind.lift(.03)
	life.unsaved=life.SAVE_EVERY
	return true

# So many of a thing out of a list.
static func cut(from:Array,item:Dictionary,n:int)->Dictionary:
	for k in from.size():
		if not is_same(from[k],item):continue
		if n>=item.n:
			from.remove_at(k)
			return item
		item.n-=n
		var part=item.duplicate()
		part.n=n
		return part
	return {}

# --- What is said -----------------------------------------------------------------------

func say(z:Dictionary,text:String,seconds:=4.):
	z.words=text
	z.speak=seconds

# How he stands to him, in a word.
func feeling(z:Dictionary)->String:
	var t=memory(z).trust
	return "Dostun" if t>.6 else ("Sana güveniyor" if t>.3 else ("Tanıdık" if t>.12 else ("Mesafeli" if t>-.2 else "Senden hoşlanmıyor")))

const HAVEN:={"guard":"Kapıdan ben sorumluyum. İçeride silah çekme yeter.","tower":"Yukarıdan her şey görünür. Dost kalalım.","night":"Geceleri ben beklerim, siz uyuyun diye.","cook":"Kazan kaynıyor. Aç mısın?","farm":"Toprak bizi doyuruyor, biz de ona bakıyoruz.","smith":"Kırık aletin varsa getir, ocak sıcak.","care":"Bir yerin mi acıyor? Göster bakayım.","wood":"Kış uzun sürer, odun hiç yetmez.","fish":"Deniz bu sabah cömertti.","elder":"Bu duvarları kendi ellerimizle ördük.","trade":"Bak bakalım, işine yarar bir şey var mı."}

func greeting(z:Dictionary)->String:
	if z.has("cast"):return life.depths.greeting(z)
	var m=memory(z)
	var hour=game.climate.hour_of(life.time)
	var hello="Günaydın" if hour<11. else ("Merhaba" if hour<18. else "İyi akşamlar")
	if m.trust>.6:return "%s dostum! Ateşin başı senin."%hello
	if m.trust>.3:return "%s, yine sen. Gel otur."%hello
	if z.has("role"):return "%s. %s"%[hello,HAVEN[z.role]]
	if z.kind=="trader":return "%s. Bak bakalım, işine yarar bir şey var mı."%hello
	if m.trust<-.2:return "Uzatma. Ne istiyorsun?"
	return "%s. Ellerini göreyim... Tamam, zararsız birine benziyorsun."%hello if z.who.wary else "%s. Buralarda konuşacak insan kalmadı."%hello

# What he needs, for a day or two.
func want(z:Dictionary)->Dictionary:
	var m=memory(z)
	if m.ask.is_empty() and life.time-m.asked>1.5 and z.kind!="robbers":
		var r=RandomNumberGenerator.new()
		r.seed=hash([z.key,int(life.time)])
		var all=NEEDS if z.has("role") else WANTS
		if z.has("role") and life.havens.creed!="":all=NEEDS.filter(func(w):return w[0] in life.havens.Creed.CREEDS[life.havens.creed].needs)
		var w=all[r.randi_range(0,all.size()-1)]
		m.ask={"id":w[0],"n":w[1],"text":w[2],"pay":w[3]}
		m.asked=snappedf(life.time,.01)
	return m.ask

func can_help(z:Dictionary)->bool:
	var a=memory(z).ask
	return not a.is_empty() and Items.count(life.bag,a.id)>=a.n

# Help given is paid for with what he has, and remembered longer.
func help(z:Dictionary)->String:
	var m=memory(z)
	if not can_help(z):return ""
	var a=m.ask
	Items.take(life.bag,a.id,a.n)
	m.ask={}
	m.asked=snappedf(life.time,.01)
	like(z,.24)
	life.mind.lift(.12)
	var got=[]
	var sum=0.
	for i in m.goods.duplicate():
		if sum>=a.pay or got.size()>=3:break
		var v=value(i,life.time)
		if v<=0. or sum+v>a.pay*1.5:continue
		var n=clampi(int((a.pay*1.3-sum)/maxf(.1,v)),1,i.n)
		var part=cut(m.goods,i,n)
		sum+=v*n
		got.append(Items.label(part))
		life.leave_or_gain(part)
	life.unsaved=life.SAVE_EVERY
	return "Sağ ol, bunu unutmam."+(" Al, bunlar senin: %s."%", ".join(got).to_lower() if not got.is_empty() else "")

# What people tell each other of the land around: [kind, where, name, text], or nothing.
func rumour()->Array:
	var p=life.here()
	var all=[]
	var rob=nearest_camp(p,["robbers"],3)
	if not rob.is_empty():all.append(["danger",rob.p,"Haydut","Haydutlar var, yolcuyu soyuyorlar: %s. O yana gitme."%way(rob.p)])
	var sell=nearest_camp(p,["trader"])
	if not sell.is_empty() and sell.p.distance_to(p)>80.:all.append(["trader",sell.p,"Tüccar","Bir tüccar var, tuz da satar mermi de: %s."%way(sell.p)])
	var other=nearest_camp(p,["loner","pair"],3)
	if not other.is_empty() and other.p.distance_to(p)>80.:all.append(["folk",other.p,"Kamp","Kamp kurmuş iyi insanlar var: %s."%way(other.p)])
	all.append_array(life.havens.rumours(p))
	var town=town_near(p)
	if not town.is_empty():all.append(["town",town.p,town.name,"%s şu yanda: %s. %s"%[town.name,way(town.p),"Şehir ama merkezi ölü kaynıyor, kenarından gir." if town.size==4 else "Dükkânları tam boşalmamış."]])
	all=all.filter(func(q):return not known.any(func(k):return k[1].distance_to(q[1])<30.))
	return [] if all.is_empty() else all[dice.randi()%all.size()]

func learn_of(q:Array):
	known.append(q.slice(0,3))
	if known.size()>24:known.pop_front()

# Something he knows of the land around. Once a day each.
func news(z:Dictionary)->String:
	var m=memory(z)
	if life.time-m.news<.8:return "Bugünlük bildiğim bu kadar. Yarın yine sor."
	m.news=snappedf(life.time,.01)
	life.mind.bored=maxf(0.,life.mind.bored-.12)
	var q=rumour() if dice.randf()<.8 else []
	if not q.is_empty():
		learn_of(q)
		return q[3]+" Haritana işaretledim."
	return life.story.forecast()[1]+" Kemiklerim yanılmaz."

func way(p:Vector2)->String:
	return life.story.way_to(p)

func town_near(p:Vector2)->Dictionary:
	var best={}
	var c=Vector2i((p/L.CELL).floor())
	for x in range(-3,4):
		for y in range(-3,4):
			var n=L.node(c.x+x,c.y+y)
			if n.is_empty() or n.size<2 or n.p.distance_to(p)<n.radius+60.:continue
			if best.is_empty() or n.p.distance_to(p)<best.p.distance_to(p):best=n
	return best

# What he can show him: the first skill of his trade.
func trade_of(z:Dictionary)->String:
	var all=Person.JOBS[z.who.job][1]
	return "" if all.is_empty() else all.keys()[0]

func can_teach(z:Dictionary)->String:
	var m=memory(z)
	if m.trust<.3:return "Seni daha iyi tanımadan olmaz"
	if life.time-m.taught<.9:return "Bugün yeter, yarın devam ederiz"
	if life.skills.level(trade_of(z))>=6:return "Bu işte benden iyisin artık"
	return ""

func taught(z:Dictionary):
	var m=memory(z)
	m.taught=snappedf(life.time,.01)
	var id=trade_of(z)
	life.skills.practise(id,2.5)
	like(z,.04)
	life.mind.bored=maxf(0.,life.mind.bored-.2)
	life.mind.lift(.05)
	life.say("%s: işin püf noktasını gösterdi"%life.skills.WHAT[id][0],5.)

func tend(z:Dictionary)->String:
	var m=memory(z)
	if not Items.take(life.bag,"bandage"):return ""
	m.hp=1.
	z.hp=maxf(z.hp,1.4)
	like(z,.2)
	life.skills.practise("care",.4)
	return "Eline sağlık. Kan durdu."

# --- Offers -----------------------------------------------------------------------------

func offers(p:Vector2)->Array:
	var out=[]
	var z=near(p,2.7)
	for q in list:
		if q.mood=="demand" and q.p.distance_to(p)<9.:return [life.offer("yield","EŞYANI VER",q.who.name,q)]
	out.append_array(life.havens.offers(p))
	if z!=null and not hostile(z) and z.get("up",0.)<=0. and not z.mood in ["flee","leave"]:out.append(life.offer("talk","KONUŞ",z.who.name,z))
	return out

func near(p:Vector2,reach:float):
	var best=null
	for z in list:
		if z.p.distance_to(p)<(reach if best==null else best.p.distance_to(p)):best=z
	return best

func hostile(z:Dictionary)->bool:
	return z.mood in ["fight","demand"]

func hostile_near(reach:=35.)->bool:
	var p=life.here()
	return list.any(func(z):return hostile(z) and z.p.distance_to(p)<reach)

# Gives them what they like best, about half of what he has.
func yield_all(z:Dictionary):
	var sum=0.
	for i in life.bag:sum+=value(i,life.time)*i.n
	var got=0.
	var goods=memory(z).goods
	var names=[]
	while got<sum*.5:
		var best=null
		for i in life.bag:
			if best==null or value(i,life.time)*i.n>value(best,life.time)*best.n:best=i
		if best==null:break
		got+=value(best,life.time)*best.n
		life.bag.erase(best)
		Items.put(goods,best)
		names.append(Items.label(best).to_lower())
	life.mind.stress=minf(1.,life.mind.stress+.12)
	life.mind.sad=minf(1.,life.mind.sad+.08)
	calm_all(z)
	say(z,"Akıllı adammışsın. Şimdi yoluna git.",5.)
	life.say("Aldılar: %s"%", ".join(names.slice(0,4)) if not names.is_empty() else "Sende bir şey bulamadılar",7.)
	life.unsaved=life.SAVE_EVERY

func calm_all(z:Dictionary):
	for q in mates(z):
		memory(q).calm=snappedf(life.time+2.,.01)
		q.mood="leave" if q.has("visitor") else "idle"
		q.goal=Vector2.INF

func mates(z:Dictionary)->Array:
	var group=z.key.get_slice("/",0)
	return list.filter(func(q):return q.key.get_slice("/",0)==group)

# --- Struck -----------------------------------------------------------------------------

# Whom a blow of his would reach. Friends only once he means it.
func before(p:Vector2,aim:Vector2,reach:float,gap:=1.1,anyone:=false):
	var best=null
	var least=1e9
	if life.house.inside:return null
	for z in list:
		if not anyone and not hostile(z) and not z.hit and not z.has("loot"):continue
		var to=z.p-p
		var d=to.length()
		if d>reach or (absf(aim.angle_to(to)) if d>.3 else 0.)>gap:continue
		var k=d+absf(aim.angle_to(to))*.6
		if k<least:
			least=k
			best=z
	return best

# The first swing at somebody peaceful is a threat; whoever goes on means it.
func threatened(z:Dictionary)->bool:
	if z.get("warned",-99.)>life.time-.01:return true
	z.warned=life.time
	like(z,-.15)
	say(z,"Hey! İndir şunu!",3.)
	z.aim=Vector2.UP.angle_to(life.here()-z.p)
	return false

func wound(z:Dictionary,harm:float,push_way:Vector2,_push:float,with:={})->String:
	z.hp-=harm
	var m=memory(z)
	m.hp=clampf(z.hp/1.4,.1,1.)
	life.wild.spill(z.p+push_way*.3,.8)
	slide(z,push_way*.25)
	z.hit=true
	if z.has("loot") and not m.goods.is_empty():
		life.leave_at(z.p,m.goods)
		m.goods=[]
		say(z,"Al, al! Vurma!",4.)
	var bandit=z.kind=="robbers"
	if z.has("role"):life.havens.struck()
	for q in mates(z):
		if not bandit:memory(q).trust=-1.
		if q.mood=="flee":continue
		var fights=q.who.brave and q.hp>.55 and not q.has("loot")
		q.mood="fight" if fights else "flee"
		q.foe=null
		q.stay=30.
		q.motion.stance=""
	if z.hp<=0.:
		fall(z)
		return "dead"
	z.motion.struck(z.p-push_way,clampf(maxf(with.get("force",0.)/3.6,harm/.8),.1,1.),with.get("kind",""),with.get("at",""),with.get("half",0.))
	if z.hp<.5:
		z.mood="flee"
		z.stay=30.
		if bandit:say(z,"Tamam, tamam! Gidiyorum!",4.)
	elif not bandit:say(z,"Ne yapıyorsun!",3.)
	return "hit"

func shove(z:Dictionary,push_way:Vector2,speed:float):
	slide(z,push_way*speed*.25)
	z.rest=maxf(z.rest,.7)
	z.swing=-1.
	z.motion.act("push",.35)

func topple(z:Dictionary,push_way:Vector2):
	shove(z,push_way,3.)
	z.rest=1.6

func fall(z:Dictionary,by_him:=true):
	var m=memory(z)
	m.dead=true
	var worn=dressed(z.who)
	var things=m.goods.duplicate()
	if z.who.gun:things.append(Items.make("pistol",1,{"load":dice.randi_range(1,5)}))
	elif Items.DEF.has(z.who.arm):things.append(Items.make(z.who.arm))
	m.goods=[]
	life.piles.append({"p":z.p.snappedf(.01),"y":0.,"things":things,"day":snappedf(life.time,.001),"who":Items.outfit(worn),"turn":z.yaw,"look":z.who.look})
	life.redraw_heaps()
	life.wild.spill(z.p,1.5)
	game.fx.play_sound("thud",.6,.8)
	if by_him and z.kind!="robbers":
		life.mind.sad=minf(1.,life.mind.sad+.35)
		life.mind.stress=minf(1.,life.mind.stress+.3)
		life.say("%s öldü. Sana bir şey yapmamıştı"%z.who.name,7.)
	elif by_him:
		life.mind.stress=minf(1.,life.mind.stress+.1)
		life.say("Haydut yere yığıldı",5.)
	else:life.say("%s zombilere yenik düştü"%z.who.name,6.)
	vanish(z)
	life.unsaved=life.SAVE_EVERY

# The dead bite others too.
func bitten(z:Dictionary):
	if z.gone:return
	z.hp-=dice.randf_range(.12,.3)
	memory(z).hp=clampf(z.hp/1.4,.1,1.)
	life.wild.spill(z.p,.6)
	z.motion.struck(z.p+Vector2.RIGHT.rotated(dice.randf()*TAU),.5,"bite")
	game.fx.play_sound("bite",.35*(1.-smoothstep(6.,40.,z.p.distance_to(life.here()))),.8)
	if z.hp<=0.:fall(z,false)

# Somebody for one of the dead to go after.
func prey(p:Vector2,reach:float):
	var z=near(p,reach)
	return null if z!=null and z.get("safe",false) else z

# What flies meets.
func met_by(from:Vector3,to:Vector3)->Array:
	var a=Vector2(from.x,from.z)
	var b=Vector2(to.x,to.z)
	for z in list:
		if z.p.distance_squared_to(b)>6. or z.get("safe",false):continue
		var q=Geometry2D.get_closest_point_to_segment(z.p,a,b)
		if q.distance_to(z.p)>.32:continue
		var h=(from.y+to.y)*.5-z.y
		if h<0. or h>1.85*z.size:continue
		var f=z.motion.figure
		var rows=PackedFloat32Array()
		for v in f.rows.slice(0,Parts.F.BONES*3):rows.append_array([v.x,v.y,v.z,v.w])
		var on=Parts.meet(rows,0,f.node.global_transform,from,to,.07)
		if on.is_empty():continue
		return [z,q.distance_to(z.p)/.32,on[0]==Parts.HEAD,on[0],on[2]]
	return []

# His own skin.
func strike_him(z:Dictionary,id:String,k:=1.):
	if life.over!="":return
	var a=ARM.get(id,[.17,["deep"],0.,0.])
	life.stop()
	if life.body.asleep:life.wake("Saldırıya uğradın!")
	var r=life.dice.randf()
	var place="arm_l" if r<.3 else ("arm_r" if r<.5 else ("chest" if r<.75 else ("head" if r<.85 else ("leg_l" if r<.93 else "leg_r"))))
	var soft=1.-.6*life.fight.covered(place)
	var kind=a[1][life.dice.randi()%a[1].size()]
	if soft<.72 and kind=="cut" and life.dice.randf()<.5:kind="bruise"
	life.tear_at(place,.08)
	life.body.hurt(place,kind,.3)
	var part=place.split("_")
	game.walker.motion.struck(z.p,clampf(a[0]*k*5.5,.25,1.),{"bat":"wood","crowbar":"iron","club":"wood","knife":"blade","axe":"blade","pistol":"shot","arrow":"arrow"}.get(id,"fist"),part[0],0. if part.size()<2 else (1. if part[1]=="l" else -1.))
	# Steel and ceramic stop what cloth does not.
	if not ARM.has(id):soft*=life.kit.stopped(place)
	life.body.health-=a[0]*k*soft*life.dice.randf_range(.7,1.2)
	life.wild.spill(life.here(),.7)
	game.fx.play_sound("hack" if id!="bat" else "thud",.6,.8)
	life.mind.panic=minf(1.,life.mind.panic+.2)
	life.say({"bruise":"Darbe yedin","cut":"Seni kesti","deep":"Ağır yaralandın"}[kind],4.)
	if life.body.health<=.02:life.die("%s seni öldürdü"%z.who.name if z.kind!="robbers" else "Haydutlar")

# --- Every physics step -----------------------------------------------------------------

func step(dt:float):
	var p=life.here()
	if life.depths.below:
		for z in list.duplicate():
			z.was=z.p
			z.speak=maxf(0.,z.speak-dt)
			if life.haste<30.:life.depths.act(z,dt,p)
		return
	look-=dt
	if look<=0.:
		look=.5
		if share>0.:scout(p)
		gather(p)
		if not list.is_empty():life.undead.survey(p)
	life.havens.step(dt)
	if list.is_empty():return
	if life.haste>30.:
		for z in list:z.was=z.p
		return
	for z in list.duplicate():
		z.was=z.p
		z.speak=maxf(0.,z.speak-dt)
		z.rest=maxf(0.,z.rest-dt)
		z.think-=dt
		if z.think<=0.:
			z.think+=.3
			mind(z,p)
		if not z.gone:act(z,dt,p)
		if not z.motion.blows.is_empty():slide(z,z.motion.carried()*dt)

func sees_him(z:Dictionary,p:Vector2,d:float)->bool:
	if life.hidden() or life.swimming or life.over!="" or life.creative.unseen():return false
	var far=26.*lerpf(.4,1.,clampf(1.-game.lights.dark,0.,1.))
	if game.lights.torch or life.flare>0.:far=maxf(far,24.)
	if life.low:far*=.4
	far*=life.kit.camouflage()
	if d>far:return false
	return d<2. or life.undead.clear_between(z.p,p,-1)

func mind(z:Dictionary,p:Vector2):
	var d=z.p.distance_to(p)
	var was=z.sees
	z.sees=not life.house.inside and sees_him(z,p,d)
	# The dead come first.
	z.foe=null
	var least=11.
	for q in life.undead.list:
		if q.floor>=0 or q.mood=="down" and q.p.distance_to(z.p)>2.5:continue
		var far=q.p.distance_to(z.p)
		if far<least:
			least=far
			z.foe=q
	if z.foe!=null and z.mood in ["idle","sit","come","walk"]:
		z.motion.stance=""
		if not z.who.brave and least<7.:
			z.mood="flee"
			z.stay=7.
			say(z,"Geliyorlar!",3.)
	if z.kind=="robbers" and not z.mood in ["fight","flee","demand","leave"]:
		if z.sees and d<17. and life.time>memory(z).calm and not life.driving():
			for q in mates(z):
				q.motion.stance=""
				if q.mood!="flee":q.mood="demand"
				q.stay=11.
			say(z,"Dur orada! Çantanı bırak, canını al git.",6.)
			game.fx.play_sound("rustle",.4,1.4)
		return
	# Peaceful ones look up when he comes.
	if z.mood in ["idle","sit","walk"] and z.sees and d<9.:
		if not was or not z.asked:
			z.asked=true
			if z.speak<=0.:
				if memory(z).trust<=-.5:say(z,"Defol buradan!",4.)
				elif d>4. and z.who.wary and memory(z).trust<.12:say(z,"Yavaş gel, ellerini göreyim.",4.)
				else:say(z,["Hey, selam!","Kim var orada?","Hoş geldin.","Korkuttun beni."][hash(z.key)%4],3.)
		if d<4.5 and z.mood!="sit":
			z.mood="idle"
			z.goal=Vector2.INF
			z.wait=maxf(z.wait,2.)
			z.aim=Vector2.UP.angle_to(p-z.p)

func act(z:Dictionary,dt:float,p:Vector2):
	var d=z.p.distance_to(p)
	var to=Vector2.INF
	var speed=1.35
	if is_same(partner,z):
		z.aim=Vector2.UP.angle_to(p-z.p)
		z.pace=0.
		if d>5. or life.game.hud.life_screen.open!="talk":partner=null
		if z.get("up",0.)<=0.:settle(z,dt,Vector2.INF,0.)
		return
	if z.has("role") and life.havens.act(z,dt,p):return
	if z.foe!=null and not z.foe.mood=="dead" and z.mood in ["idle","sit","come","walk"] and z.who.brave:
		z.motion.stance=""
		combat(z,dt,z.foe.p,z.foe)
		return
	match z.mood:
		"fight":
			z.stay-=dt
			if life.over!="" or life.house.inside or d>48. or z.stay<=0. and d>14.:
				z.mood="leave" if z.has("visitor") else "idle"
				memory(z).calm=snappedf(life.time+.25,.01)
				z.tired=0.
			else:
				combat(z,dt,p,null)
				return
		"demand":
			z.stay-=dt
			z.aim=Vector2.UP.angle_to(p-z.p)
			if d>38. or life.house.inside:
				z.mood="idle"
				memory(z).calm=snappedf(life.time+.1,.01)
			elif z.stay<=0. or d<2. and life.hunt.arm!="":
				if life.bag.is_empty():
					say(z,"Sende bir şey yokmuş. Yürü git.",4.)
					calm_all(z)
				else:
					say(z,"Sen istedin!",3.)
					for q in mates(z):
						if q.mood=="demand":
							q.mood="fight"
							q.stay=26.
			elif d>4.5:
				to=p
				speed=2.1
		"flee":
			z.stay-=dt
			var from=p if z.foe==null else z.foe.p
			to=z.p+(z.p-from).normalized().rotated(sin(life.time*900.+hash(z.key)%7)*.4)*6.
			speed=4.1
			if z.stay<=0.:
				z.mood="leave" if z.has("visitor") else "idle"
				z.goal=Vector2.INF
		"leave":
			if z.goal==Vector2.INF:z.goal=z.p+(z.p-p).normalized()*90.
			to=z.goal
			speed=1.7
		"come":
			z.stay-=dt
			if z.stay<=0. or d>75.:
				z.mood="leave"
				z.goal=Vector2.INF
				if d<20.:say(z,"Neyse, yolum uzun. Kendine dikkat et.",4.)
			elif d>3.:to=p
			else:
				z.aim=Vector2.UP.angle_to(p-z.p)
				if not z.asked:
					z.asked=true
					z.stay=75.
					say(z,z.get("hello","Merhaba! Yardımın lazım." if z.kind=="visitor" else "Selam! Takas yapar mısın?"),5. if not z.has("hello") else 8.)
					if z.has("gift"):
						life.leave_at((z.p+(p-z.p)*.45).snappedf(.01),z.gift)
						z.erase("gift")
		_:
			to=routine(z,dt)
			if z.gone:return
			speed=z.get("gait",speed)
	settle(z,dt,to,speed)

# The day at a camp: the fire, the wood, a walk around; at night by the fire, then asleep.
func routine(z:Dictionary,dt:float)->Vector2:
	if z.home==null:return Vector2.INF
	if z.has("role"):return life.havens.routine(z,dt)
	z.wait-=dt
	var hour=game.climate.hour_of(life.time)
	var night=hour>22.5 or hour<6.
	if z.goal!=Vector2.INF:
		if z.p.distance_to(z.goal)>.45 and z.wait>-14.:return z.goal
		z.goal=Vector2.INF
		z.wait=dice.randf_range(5.,16.)
		if z.job=="sit":
			z.mood="sit"
			z.aim=Vector2.UP.angle_to(z.home-z.p)
			z.motion.stance="lie" if night and z.key.ends_with("0") else "sit"
			z.motion.warming=1. if not night and dice.randf()<.6 else 0.
			z.wait=dice.randf_range(16.,45.)
	if z.wait>0.:
		if z.job=="chop" and z.motion.left<=0.:z.motion.act("work",3.)
		return Vector2.INF
	z.motion.stance=""
	z.motion.warming=0.
	z.mood="idle"
	var r=dice.randf()
	z.job="sit" if r<(.9 if night or game.weather.rain>.3 else .45) else ("chop" if r<.65 else "walk")
	match z.job:
		"sit":z.goal=z.seat
		"chop":z.goal=z.home+Vector2(1.5,-1.5).rotated(site_turn(z))
		_:
			z.goal=z.home+Vector2.from_angle(dice.randf()*TAU)*dice.randf_range(2.6,8.)
			if life.undead.blocked(z,z.goal):z.goal=Vector2.INF
	z.wait=dice.randf_range(4.,9.) if z.goal==Vector2.INF else 0.
	return z.goal

func site_turn(z:Dictionary)->float:
	return site(cell_of(z.home)).get("turn",0.)

# Against him (it is null) or one of the dead.
func combat(z:Dictionary,dt:float,p:Vector2,it):
	var d=z.p.distance_to(p)
	z.aim=Vector2.UP.angle_to(p-z.p)
	var gun=z.arm=="pistol" and it==null
	var id=z.who.arm if not gun else "pistol"
	var a=ARM[z.who.arm]
	if z.swing>=0.:
		z.swing+=dt/a[3]
		z.motion.stroke=minf(.999,z.swing)
		if z.swing>=.6 and z.t<.5:
			z.t=1.
			if d<a[2]+.15:
				if it!=null:
					var how=life.undead.wound(it,a[0]*6.*dice.randf_range(.7,1.2),(it.p-z.p).normalized(),.3)
					it.goal=z.p
					if how!="dead":it.prey=z
				elif dice.randf()<(.55 if game.walker.going>3. else .8):strike_him(z,z.who.arm)
				else:game.fx.play_sound("rustle",.3,1.6)
		if z.swing>=1.:
			z.swing=-1.
			z.rest=dice.randf_range(.25,.8)
		settle(z,dt,Vector2.INF,0.)
		return
	if gun and d<15.:
		z.motion.aim=1.
		z.motion.arm="pistol"
		z.motion.pull=1.
		if z.rest<=0. and d>2. and life.undead.clear_between(z.p,p,-1):
			z.rest=dice.randf_range(2.,3.2)
			life.sound(z.p,420.)
			life.undead.throats.hush=maxf(life.undead.throats.hush,.36)
			game.fx.play_sound("shot_pistol",.8)
			z.motion.recoil("pistol")
			z.motion.act("shoot",.7)
			var odds=.62*(1.-smoothstep(4.,19.,d))*(.55 if game.walker.going>2. else 1.)*(.6 if life.low else 1.)
			if dice.randf()<odds:strike_him(z,"pistol")
		settle(z,dt,p if d>9. else (z.p+(z.p-p) if d<4. else Vector2.INF),2.)
		return
	z.motion.aim=0.
	if d<a[2]-.1:
		if z.rest<=0.:
			z.swing=0.
			z.t=0.
			z.motion.stroke=0.
			z.motion.act("slash",a[3])
			game.fx.play_sound("rustle",.2,1.7)
		settle(z,dt,Vector2.INF,0.)
		return
	# Nobody runs at full speed for ever.
	z.tired=clampf(z.tired+dt*(.075 if d>3. else -.05),0.,1.)
	settle(z,dt,p,lerpf(4.5,2.5,smoothstep(.6,1.,z.tired)))

# One step towards a place (INF: he stands), and the legs that go with it.
func settle(z:Dictionary,dt:float,to:Vector2,speed:float):
	var step_=Vector2.ZERO
	if to!=Vector2.INF and z.rest<1.:
		step_=(to-z.p).normalized()
		if z.stuck>0.:
			z.stuck-=dt
			step_=step_.rotated(1.3*z.side)
		if not (z.mood in ["fight"] and z.arm=="pistol"):z.aim=Vector2.UP.angle_to(step_)
	else:speed=0.
	z.pace=move_toward(z.pace,speed,dt*9.)
	z.yaw=lerp_angle(z.yaw,z.aim,1.-exp(-dt*7.))
	var moved=0.
	if step_!=Vector2.ZERO:
		moved=slide(z,step_*z.pace*dt)
		if moved<z.pace*dt*.3 and z.stuck<=0.:
			z.stuck=dice.randf_range(.5,1.2)
			z.side=-z.side
	# Two do not stand in one place.
	var off=z.p-life.here()
	if off.length()<.55 and off.length()>.01 and not life.up_high():slide(z,off.normalized()*(.55-off.length()))
	for q in list:
		if is_same(q,z):continue
		off=z.p-q.p
		if off.length()<.6 and off.length()>.01 and z.motion.stance=="":slide(z,off.normalized()*(.6-off.length())*.5)
	var v=moved/maxf(dt,.0001)
	z.motion.travel(v,dt)
	if z.p.distance_squared_to(z.y_at)>.02:
		var up=game.scene.raised(z.p,z.y)
		z.raised=up>.05
		z.y=L.y(z.p)+(up if up>.05 else -game.walker.in_snow)-(minf(1.,maxf(0.,life.depth_at(z.p))) if Flyover.top(z.p,z.y+Flyover.STEP_UP)==-INF else 0.)
		z.y_at=z.p

func slide(z:Dictionary,by:Vector2)->float:
	var from=z.p
	for axis in 2:
		var q=z.p
		q[axis]+=by[axis]
		if not life.undead.blocked(z,q) and (L.drive_dist(q)>-.6 or Flyover.top(q,z.y+Flyover.STEP_UP)>-INF):z.p=q
	return from.distance_to(z.p)

# --- Drawing ----------------------------------------------------------------------------

func pose(z:Dictionary):
	z.node.position=Vector3(z.p.x,z.y,z.p.y)
	z.node.rotation.y=-z.yaw

func draw(dt:float):
	var f=Engine.get_physics_interpolation_fraction()
	var eye=life.here()
	for z in list:
		var d=z.p.distance_to(eye)
		z.node.visible=d<60. and life.house.sight.sees(z.p)
		if d>=60.:continue
		var q=z.was.lerp(z.p,f)
		z.node.position=Vector3(q.x,lerpf(z.node.position.y,z.y,1.-exp(-dt*14.)),q.y)
		z.node.rotation.y=-z.yaw
		var armed=hostile(z) or z.foe!=null
		z.fig.hold(("pistol_up" if z.motion.weight.aim>.5 else "pistol") if armed and z.arm=="pistol" and z.foe==null else (z.who.arm if armed and not z.get("shoots",false) else z.get("carry","")))
		if not hostile(z) and not z.get("shoots",false):z.motion.aim=0.
		z.motion.limp=.5 if z.hp<.6 else 0.
		z.motion.ground=L.drawn if d<30. and not z.get("raised",false) else Callable()
		z.motion.tick(dt,f)
		life.game.lights.casts.person(z.fig,z.node.global_transform)
		z.fig.material.set_shader_parameter("soak",game.walker.soak)

# Words over their heads.
func bubbles(hud):
	for z in list:
		if z.speak<=0. or z.p.distance_to(life.here())>24. or z.words=="":continue
		hud.tied=true
		var at=hud.spot(Vector3(z.p.x,z.y+2.15*z.size,z.p.y))
		var w=hud.font.get_string_size(z.words,HORIZONTAL_ALIGNMENT_LEFT,-1,12).x+20.
		at.x=clampf(at.x,w*.5+8.,hud.size.x-w*.5-8.)
		at.y=clampf(at.y,34.,hud.size.y-60.)
		var a=minf(1.,z.speak*2.)
		hud.frame(Rect2(at.x-w*.5,at.y-24,w,24),Color(.95,.93,.87,.93*a),Color(.8,.2,.12,.9*a) if hostile(z) else Color(0.,0.,0.,.2*a),9,2 if hostile(z) else 1)
		hud.pen.face(PackedVector2Array([at+Vector2(-5,-1),at+Vector2(5,-1),at+Vector2(0,6)]),Color(.95,.93,.87,.93*a))
		hud.draw_string(hud.font,Vector2(at.x-w*.5+10,at.y-8),z.words,HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color(.08,.12,.14,a))
