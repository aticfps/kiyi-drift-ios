extends RefCounted
# The panel of the creative mode (life/creative.gd), over a world that holds its breath: a
# grid of everything there is with a card for the chosen one, and lines of switches for the
# world, the body and the rules. drive/touch.gd draws it and hands on the touches.
const Items=preload("res://life/items.gd")
const Builds=preload("res://life/builds.gd")
const Beasts=preload("res://life/beasts.gd")
const Creative=preload("res://life/creative.gd")
const Fight=preload("res://life/fight.gd")
const Climate=preload("res://world/climate.gd")
const Person=preload("res://life/person.gd")
const Finder=preload("res://world/finder.gd")
const PAGES:=[["things","EŞYA","axe"],["cars","ARAÇ","tyre"],["living","CANLI","meat"],["pieces","YAPI","#planks"],["places","YERLER","binoculars"],["world","DÜNYA","sun"],["body","BEDEN","bandage"],["rules","KURAL","wrench"]]
const TOP:=48.
const CELL:=Vector2(67,62)
const CARD:=196.
const AMBER:=Color("e9a13b")
const FADED:=Color("8b979c")
const PIECE_SHELVES:=["HEPSİ","DUVAR","EV","ÇİFTLİK","İŞLİK","ELEKTRİK"]
const HOME:=["roof","tin","deck","paving","hearth","stove","bunk","cot","bench","table","shelf","chest"]
const GUARD:=["ditch","tower","hut"]

var hud
var life
var cards
var page:=0
var shelf:={"things":0,"pieces":0}
var chosen:={"things":0,"cars":0,"living":0,"pieces":0}
var scroll:=0.
# The last thing that was done, in words, and a wish that needs a second tap.
var told:=""
var sure:=false
var finger:=-1
var start:=Vector2.ZERO
var last:=Vector2.ZERO
var dragged:=false
var stock=[]
# A place being looked for on a worker: {"task","box"}; [] of those given up.
var search:={}
var late:=[]
static var workers:=DisplayServer.get_name()!="headless"
var kept={}

func setup(to):
	hud=to
	life=to.game.life
	cards=to.life_screen.cards

func open():
	scroll=0.
	told=""
	sure=false
	finger=-1
	if stock.is_empty():stock=life.creative.stock()
	kept.clear()

# Looking for a kind of place may take seconds: the panel says so and goes on being one.
func look_for(what:String):
	if not workers:
		arrive(life.creative.find_place(what))
		return
	drop()
	var box={}
	search={"box":box,"task":WorkerThreadPool.add_task(func():box.spot=life.creative.find_place(what),false,"place")}
	told="Aranıyor…"

func drop():
	if not search.is_empty():late.append(search.task)
	search={}

# Before the land changes nobody may still be asking about it.
func settle():
	drop()
	for k in late:WorkerThreadPool.wait_for_task_completion(k)
	late.clear()

func tick():
	for k in range(late.size()-1,-1,-1):
		if WorkerThreadPool.is_task_completed(late[k]):
			WorkerThreadPool.wait_for_task_completion(late[k])
			late.remove_at(k)
	if search.is_empty() or not WorkerThreadPool.is_task_completed(search.task):return
	WorkerThreadPool.wait_for_task_completion(search.task)
	var found=search.box.get("spot",Vector2.INF)
	search={}
	arrive(found)
	hud.queue_redraw()

func arrive(p:Vector2):
	if not life.creative.go_to(p):
		told="Yakında böyle bir yer yok"
		return
	life.say(life.L.region(life.here()))
	hud.action.emit("play")

func name_()->String:return PAGES[page][0]
func grid()->bool:return page<4

# --- Places -----------------------------------------------------------------------------

func box()->Rect2:
	return Rect2(58,10,hud.size.x-116,hud.size.y-28)
func page_box(i:int)->Rect2:
	var b=box()
	var w=(b.size.x-54)/PAGES.size()
	return Rect2(b.position.x+4+i*w,b.position.y+4,w,TOP-8)
func close_box()->Rect2:
	var b=box()
	return Rect2(b.end.x-50,b.position.y,50,TOP)
func shelves()->Array:
	return Creative.SHELVES if name_()=="things" else (PIECE_SHELVES if name_()=="pieces" else [])
func shelf_box(i:int)->Rect2:
	var b=box()
	var w=(b.size.x-CARD-24)/shelves().size()
	return Rect2(b.position.x+6+i*w,b.position.y+TOP+3,w-4,26)
func list_box()->Rect2:
	var b=box()
	var top=TOP+(32 if not shelves().is_empty() else 3)
	return Rect2(b.position.x+6,b.position.y+top,b.size.x-(CARD+24 if grid() else 12),b.size.y-top-6)
func card()->Rect2:
	var b=box()
	return Rect2(b.end.x-CARD-10,b.position.y+TOP+4,CARD,b.size.y-TOP-14)
func across()->int:
	return int(list_box().size.x/CELL.x)
func cell_box(i:int)->Rect2:
	var l=list_box()
	var n=across()
	return Rect2(l.position+Vector2((i%n)*(l.size.x/n),(i/n)*CELL.y-scroll),Vector2(l.size.x/n-4,CELL.y-4))
func act_box(i:int,n:int)->Rect2:
	var c=card()
	return Rect2(c.position.x,c.end.y-(n-i)*40+4,c.size.x,36)

# --- What is on the pages ---------------------------------------------------------------

# Cells: {"name","sign" or "item" or "beast","note","acts":[[words, deed, with what]]}.
func cells()->Array:
	var key=[name_(),shelf.get(name_(),0)]
	if not kept.has(key):kept[key]=call(name_())
	return kept[key]

func things()->Array:
	var want=Creative.SHELVES[shelf.things]
	var out=[]
	for q in stock:
		if want!="HEPSİ" and q[1]!=want:continue
		var item=q[0]
		var d=Items.DEF[item.id]
		var acts=[["1 TANE AL","give",[item,1]]]
		if Creative.heaps(item):acts.append_array([["10 TANE AL","give",[item,10]],["50 TANE AL","give",[item,50]]])
		if d.has("slot"):acts.append(["GİY","wear",item])
		elif Fight.HAND.has(item.id) or Fight.GUN.has(item.id) or item.id in ["bow","spear","sling","lasso","molotov","grenade"]:acts.append(["ELE AL","hold",item])
		out.append({"name":Items.Tale.leaf(item.about)[0] if item.id=="letter" else item.get("name",d.name),"item":item,"note":words(item),"acts":acts})
	return out

static func words(item:Dictionary)->String:
	var d=Items.DEF[item.id]
	var out=["%.2f kg"%Items.weight([item])]
	if d.has("kcal"):out.append("%d kcal"%d.kcal)
	if d.has("days"):out.append("%s gün dayanır"%str(d.days).trim_suffix(".0"))
	if d.has("uses"):out.append("%d kullanım"%d.uses)
	if d.has("clo"):out.append("ısı %.2f"%d.clo)
	if d.has("room"):out.append("%d kg taşır"%d.room)
	if Fight.HAND.has(item.id):out.append("vuruş %d"%roundi(Fight.HAND[item.id].harm*100.))
	if Fight.GUN.has(item.id):out.append("%d mermi alır"%Fight.GUN[item.id].holds)
	return ", ".join(out)

func cars()->Array:
	var out=[]
	var about={"coupe":"Hızlı, yola bağlı. ","pickup":"Kasası tomruk alır, yumuşak zeminde iyi. ","van":"Arkasında yatılır, geniş. "}
	for k in Creative.Makes.KINDS:
		var m=Creative.Makes.KINDS[k]
		out.append({"name":m.name,"car":k,"note":"%sDepo %d L, bagaj %d kg"%[about.get(k,""),m.fuel,m.boot],
			"acts":[["HAZIR GETİR","car",[k,0]],["EKSİK PARÇALI GETİR","car",[k,1]],["HURDA GETİR","car",[k,2]]]})
	out.append({"name":"Yakındaki araç","sign":"wrench","note":"14 metre içindeki ya da içinde oturduğun araç",
		"acts":[["ONAR","to_car","mend"],["DEPOYU DOLDUR","to_car","fill"],["HASAR VER","to_car","harm"],["BU RENGE BOYA","to_car","paint"],["KALDIR","to_car","drop"]]})
	return out

func living()->Array:
	var out=[]
	for i in Beasts.WHAT.size():
		var acts=[["1 TANE GETİR","animals",[i,1]],["SÜRÜ GETİR","animals",[i,5]],["AVLANMIŞ GETİR","game_of",i]]
		if Beasts.tame(i):acts.append(["EVCİL GETİR","tame",i])
		out.append({"name":Beasts.WHAT[i].name,"beast":i,"note":{3:"Sürüsüyle avlanır, saldırır",8:"Yalnız gezer, çok güçlü",2:"Sıkışınca saldırır",10:"Köylerde ve boş şehirlerde; havlar, sesi zombi çeker"}.get(i,"Seni fark edince kaçar" if not Beasts.tame(i) else "Ahırda, kümeste beslenir"),"acts":acts})
	var z=[["Yürüyen zombi",0,"En sık görülen"],["Aksayan zombi",1,"Ağır ama dayanıklı"],["Koşan zombi",2,"Sen kadar hızlı"],["Karışık zombi",-1,"Hepsinden biraz"]]
	for q in z:out.append({"name":q[0],"beast":100+q[1],"note":q[2]+". Seni görmesin istersen KURAL sayfasından görünmez ol","acts":[["1 TANE GETİR","zombies",[q[1],1]],["5 TANE GETİR","zombies",[q[1],5]],["20 TANE GETİR","zombies",[q[1],20]]]})
	for q in [["Gezgin satıcı","trader","Eşya takas eder"],["Yardım isteyen","needy","Bir şey ister, konuşur"],["Haydut","robbers","Eşyanı ister ya da saldırır"]]:
		out.append({"name":q[0],"beast":200,"note":q[2]+". 30 metre öteden yürüyerek gelir","acts":[["ÇAĞIR","visit",q[1]]]})
	out.append({"name":"Ortalığı boşalt","sign":"@tired","note":"Çevredeki hayvan, zombi, insan ve leşleri kaldırır","acts":[["HEPSİNİ KALDIR","clear",null]]})
	return out

func pieces()->Array:
	var want=PIECE_SHELVES[shelf.pieces]
	var out=[]
	for k in Builds.KIND:
		var where="DUVAR" if Builds.on_edge(k) or k in GUARD else ("EV" if k in HOME else ("ELEKTRİK" if k in Builds.ELECTRIC else ("İŞLİK" if k in Builds.WORKSHOP else "ÇİFTLİK")))
		if want!="HEPSİ" and want!=where:continue
		out.append({"name":Builds.KIND[k].name,"sign":"#"+k,"note":Builds.KIND[k].note,"acts":[["BİTMİŞ YERLEŞTİR","plan",[k,true]],["ŞANTİYE KUR","plan",[k,false]]]})
	if want=="HEPSİ":out.append({"name":"Yapı kaldır","sign":"stone_hammer","note":"Yanında durduğun yapıyı iz bırakmadan kaldırır","acts":[["KALDIR","raze",null]]})
	return out

# Lines: [words, [[words, deed, with what, chosen]]].
func lines()->Array:
	var c=life.creative
	var r=c.rules
	var g=life.game
	var out=[]
	match name_():
		"places":
			for q in Creative.places():out.append([q[0],q[1].map(func(o):return [o[0],"go",o[1]])])
			out.append(["HARİTA",[["Haritadan seç","map",null],["Çevreyi haritaya işle","chart",null]]])
		"world":
			out.append(["SAAT  "+g.climate.clock(),[["Şafak","hour",6.],["Sabah","hour",9.],["Öğle","hour",13.],["Gün batımı","hour",19.],["Gece","hour",23.5],["+1 gün","days",1.],["+7 gün","days",7.]]])
			out.append(["MEVSİMİN GÜNÜ",range(8).map(func(k):return [str(k+1),"day",k,int(fposmod(life.time,8.))==k])])
			out.append(["ZAMAN",[["Dursun","flow",0.],["Normal","flow",1.],["20 kat","flow",20.],["200 kat","flow",200.]].map(func(q):return q+[r.flow==q[2]])])
			out.append(["MEVSİM",range(4).map(func(k):return [Climate.SEASONS[k],"season",k,g.climate.season()==k])])
			out.append(["HAVA",range(Creative.SKIES.size()).map(func(k):return [Creative.SKY_NAMES[k],"sky",k,r.sky==k])])
			out.append(["KAR",[["Yok","snow",0.],["10 cm","snow",10.],["40 cm","snow",40.],["80 cm","snow",80.]]])
			out.append(["OLAY",[["Kamp ateşi","fire",null],["Yangın","burn",null],["Helikopter","heli",null],["Yardım sandığı","crate",null],["Büyük sürü","march",40],["Yıldırım","bolt",null],["Elektrik gelsin","surge",null]]])
		"body":
			out.append(["",[["Tamamen iyileş","heal",null],["Çantayı boşalt","empty",null]]])
			out.append(["AÇLIK",[["Tok","set",["food",0.]],["Acıkmış","set",["food",1500.]],["Bitkin","set",["food",3200.]]]])
			out.append(["SUSUZLUK",[["Yok","set",["water",0.]],["Susamış","set",["water",1.6]],["Kurumuş","set",["water",4.]]]])
			out.append(["UYKU",[["Dinç","set",["tired",0.]],["Yorgun","set",["tired",.8]],["Uykusuz","set",["tired",1.5]]]])
			out.append(["ISI",[["Normal","set",["core",36.8]],["Üşümüş","set",["core",34.6]],["Donuyor","set",["core",32.6]],["Ateşli","set",["core",39.4]]]])
			out.append(["YARA YERİ",[["Baş","place","head"],["Gövde","place","chest"],["Sol kol","place","arm_l"],["Sağ kol","place","arm_r"],["Sol bacak","place","leg_l"],["Sağ bacak","place","leg_r"]].map(func(q):return q+[c.place==q[2]])])
			out.append(["YARALA",[["Çizik","hurt","scratch"],["Kesik","hurt","cut"],["Derin","hurt","deep"],["Isırık","hurt","bite"],["Yanık","hurt","burn"],["Ezik","hurt","bruise"],["Burkulma","hurt","sprain"]]])
			out.append(["HASTALIK",[["Nezle","set",["flu",.7]],["Zatürre","set",["lungs",.6]],["Zehirlenme","set",["poison",.5]]]])
			out.append(["RUH",[["Sakin","mood",0.],["Gergin","mood",.5],["Panik","mood",1.]]])
			out.append(["DURUŞ",Creative.STANCES.map(func(q):return [Creative.low(q[1]),"stand",q[0]])])
			out.append(["HAREKET",Creative.MOVES.map(func(q):return [Creative.low(q[1]),"move",q[0]])])
		"rules":
			var yes=func(what,text,no):return [text,[["Açık","rule",[what,true],r[what]],["Kapalı","rule",[what,false],not r[what]]],no]
			out.append(yes.call("god","ÖLÜMSÜZ","Yara almaz, ölmezsin"))
			out.append(yes.call("needs","İHTİYAÇ YOK","Açlık, susuzluk, üşüme, yorgunluk işlemez"))
			out.append(yes.call("free","SINIRSIZ MALZEME","Yapım ve inşaat hiçbir şey istemez"))
			out.append(yes.call("fuel","YAKIT BİTMEZ","Sürerken depo eksilmez"))
			out.append(yes.call("light","AĞIRLIK YOK","Çanta dolmaz, yük yavaşlatmaz"))
			out.append(yes.call("quick","ANINDA İŞ","Kapalıyken hareketleri izlersin"))
			out.append(yes.call("unseen","GÖRÜNMEZ","Hayvan, zombi ve insan seni fark etmez"))
			out.append(["HIZ",[["Normal","pace",1.],["2 kat","pace",2.],["4 kat","pace",4.]].map(func(q):return q+[r.pace==q[2]]),"Yürüme ve koşma"])
			out.append(["KAMERA",[["Çok yakın","view",.4],["Yakın","view",.65],["Normal","view",1.],["Uzak","view",1.7]].map(func(q):return q+[is_equal_approx(r.view,q[2])]),"Modellere yakından bak"])
			for what in ["dead","rob","goods"]:
				var all=Person.RULES[what][1]
				out.append([{"dead":"DÜNYADAKİ ZOMBİ","rob":"DÜNYADAKİ HAYDUT","goods":"DÜNYADAKİ EŞYA"}[what],range(all.size()).map(func(k):return [all[k][0],"level",[what,k],life.person.rules[what]==k]),"Kendiliğinden çıkanlar"])
			out.append(["BECERİLER",[["Sıfır","skill",0],["Orta","skill",5],["Usta","skill",10]].map(func(q):return q+[life.skills.WHAT.keys().all(func(s):return life.skills.level(s)==q[2])]),"Hepsi birden"])
			out.append(["BU DÜNYA",[["Emin misin? Hepsi silinir" if sure else "Baştan başlat","anew",null]],"Hayatta kalma kaydına dokunmaz" if c.ride=="" else "Yola baştan çık"])
	return out

# Where everything on the lines lies: [box, choice, line] and the height of it all.
func laid()->Array:
	var l=list_box()
	var out=[]
	var heads=[]
	var y=l.position.y+4.-scroll
	for row in lines():
		var side=212. if row.size()>2 else 124.
		var x=l.position.x+side
		heads.append([row,y,side])
		var tall=34.
		for q in row[1]:
			var w=maxf(52.,cards.width(q[0],12)+24.)
			if x+w>l.end.x-4.:
				x=l.position.x+side
				y+=33.
			out.append([Rect2(x,y,w,28),q])
			x+=w+6.
		y+=tall+(4. if row.size()>2 else 1.)
	return [out,heads,y+scroll-l.position.y]

func far()->float:
	if grid():return maxf(0.,ceilf(cells().size()/float(across()))*CELL.y-list_box().size.y)
	return maxf(0.,laid()[2]-list_box().size.y)

# --- Touch ------------------------------------------------------------------------------

func touch(id:int,p:Vector2,down:bool,drag:bool):
	if drag:
		if id!=finger:return
		if start.distance_to(p)>9.:dragged=true
		if dragged and list_box().has_point(start):scroll=clampf(scroll-(p.y-last.y),0.,far())
		last=p
	elif down:
		if finger>=0:return
		finger=id
		start=p
		last=p
		dragged=false
	elif id==finger:
		finger=-1
		if not dragged:tap(start)
	hud.queue_redraw()

func wheel(by:float):
	scroll=clampf(scroll+by,0.,far())
	hud.queue_redraw()

func tap(p:Vector2):
	if close_box().has_point(p) or not box().has_point(p):
		hud.action.emit("play")
		return
	for i in PAGES.size():
		if page_box(i).has_point(p):
			page=i
			scroll=0.
			told=""
			sure=false
			return
	for i in shelves().size():
		if shelf_box(i).grow(2).has_point(p):
			shelf[name_()]=i
			chosen[name_()]=0
			scroll=0.
			return
	if not grid():
		if not list_box().has_point(p):return
		for q in laid()[0]:
			if q[0].grow(2).has_point(p):
				run(q[1][1],q[1][2])
				return
		return
	if list_box().has_point(p):
		for i in cells().size():
			if not cell_box(i).has_point(p):continue
			chosen[name_()]=i
			told=""
		return
	var c=now()
	if c.is_empty():return
	if name_()=="cars":
		for i in life.cars.PAINTS.size():
			if paint_box(i).grow(3).has_point(p):
				life.creative.rules.paint=i
				return
	for i in c.acts.size():
		if act_box(i,c.acts.size()).has_point(p):
			run(c.acts[i][1],c.acts[i][2])
			return

func now()->Dictionary:
	var all=cells()
	return {} if all.is_empty() else all[clampi(chosen[name_()],0,all.size()-1)]

func paint_box(i:int)->Rect2:
	var c=card()
	return Rect2(c.position.x+i*32,c.position.y+124,27,22)

# Does it, and closes the panel where there is something to see outside.
func run(what:String,with):
	var c=life.creative
	var g=life.game
	var again=sure
	sure=false
	var out=""
	var done=true
	match what:
		"give":
			c.give(with[0],with[1])
			told="Çantada: %d"%Items.count(life.bag,with[0].id)
			return
		"wear":
			c.wear(with)
			told="Giyildi"
			return
		"hold":
			c.hold(with)
			out="%s elinde"%Items.DEF[with.id].name
		"car":out="" if not c.car(with[0],with[1]).is_empty() else "Burada araca yer yok"
		"to_car":
			told=c.to_car(with)
			return
		"animals":out="" if not c.animals(with[0],with[1]).is_empty() else "Burada yer yok"
		"game_of":out="" if not c.game_of(with).is_empty() else "Burada yer yok"
		"tame":out="" if not c.tame(with).is_empty() else "Burada yer yok"
		"zombies":out="%d zombi geldi"%c.zombies(with[0],with[1])
		"visit":life.folk.visit(with)
		"clear":
			c.clear_all()
			out="Ortalık boşaldı"
		"plan":
			if life.driving() or not life.home.is_empty() or life.house.inside and not Builds.INDOOR.has(with[0]):
				told="Yapı için dışarı çık"
				return
			c.whole=with[1]
			life.stop()
			life.builds.begin(with[0])
		"raze":
			told=c.raze()
			return
		"fire":out="" if c.fire() else "Burada yer yok"
		"burn":out="" if c.burn() else "Burada yangın tutmaz"
		"heli":life.events.fly_in()
		"crate":life.events.drop()
		"surge":
			if not life.surge.dark():out="Önce geceyi getir"
			elif life.surge.poles(life.here()).is_empty():out="Burada sokak lambası yok"
			else:life.surge.begin(life.surge.town(life.here()))
		"march":life.events.set_out(with)
		"hour":c.to_hour(with)
		"days":c.jump_to(life.time+with)
		"season":c.to_season(with)
		"snow":c.snow(with)
		"flow","pace","view","sky":
			c.rules[what]=with
			c.apply()
			done=what in ["sky","view"]
		"rule":
			c.rules[with[0]]=with[1]
			c.apply()
			done=false
		"level":
			life.person.rules[with[0]]=with[1]
			life.person.add_up()
			done=false
		"skill":
			c.skill(with)
			done=false
		"go":
			look_for(with)
			return
		"chart":
			g.atlas().reveal(life.here(),1500.)
			told="Haritaya işlendi"
			return
		"day":c.to_day(with)
		"bolt":g.weather.sky.call_down()
		"map":
			hud.action.emit("play")
			hud.action.emit("map")
			return
		"heal":
			c.heal()
			out="İyisin"
		"empty":
			life.bag.clear()
			life.hunt.arm=""
			out="Çanta boş"
			done=false
		"set":
			life.body.set(with[0],with[1])
			done=false
		"place":
			c.place=with
			done=false
		"hurt":c.hurt(with)
		"mood":
			life.mind.panic=with
			life.mind.stress=with*.8
		"move":c.move(with)
		"stand":c.stand(with)
		"anew":
			if not again:
				sure=true
				return
			hud.action.emit("creative_new" if c.ride=="" else c.ride)
			return
	if out!="":life.say(out)
	if done:hud.action.emit("play")

# --- Drawing ----------------------------------------------------------------------------

func draw():
	hud.draw_rect(Rect2(Vector2.ZERO,hud.size),Color(.01,.03,.045,.45))
	var b=box()
	hud.frame(b,Color(.03,.085,.115,.96),Color(1.,.75,.35,.3),14)
	for i in PAGES.size():
		var r=page_box(i)
		var here=i==page
		if here:hud.box(r.grow(-1),Color(1.,.7,.25,.16),9)
		sign_(PAGES[i][2],r.get_center()-Vector2(0,7),22.,1. if here else .55)
		hud.label(Vector2(r.get_center().x,r.end.y-4),PAGES[i][1],9,hud.GOLD if here else FADED,true)
		if here:hud.draw_rect(Rect2(r.position.x+18,r.end.y+1,r.size.x-36,2),hud.GOLD)
	var x=Vector2(b.end.x-25,b.position.y+25)
	hud.box(Rect2(x-Vector2(15,15),Vector2(30,30)),Color(1.,1.,1.,.08),9)
	for s in [-1.,1.]:hud.pen.line(x+Vector2(-6*s,-6),x+Vector2(6*s,6),hud.WHITE,2.6,true)
	hud.pen.line(Vector2(b.position.x+8,b.position.y+TOP-1),Vector2(b.end.x-8,b.position.y+TOP-1),cards.LINE,1.)
	scroll=clampf(scroll,0.,far())
	if grid():
		draw_shelves()
		draw_grid()
		draw_card()
	else:draw_lines()
	var l=list_box()
	if far()>0.:
		var k=l.size.y/(l.size.y+far())
		hud.draw_rect(Rect2(l.end.x+1,l.position.y+(l.size.y-l.size.y*k)*scroll/far(),2,l.size.y*k),Color(1.,1.,1.,.35))

func sign_(id:String,c:Vector2,wide:float,dim:=1.,item=null):
	if id=="sun":
		var col=Color(hud.GOLD,dim)
		hud.pen.circle(c,wide*.2,col,true,-1,true)
		for k in 8:
			var d=Vector2.from_angle(k*TAU/8.)
			hud.pen.line(c+d*wide*.3,c+d*wide*.45,col,2.,true)
	else:cards.picture(id,c,wide,dim,item)

func draw_shelves():
	for i in shelves().size():
		var r=shelf_box(i)
		var here=i==shelf[name_()]
		hud.box(r,Color(.52,.92,.86,.2) if here else Color(1.,1.,1.,.05),8)
		hud.label(r.get_center()+Vector2(0,4),shelves()[i],hud.fit(shelves()[i],10,r.size.x-6),hud.WHITE if here else FADED,true)

func whole_in(r:Rect2)->bool:
	var l=list_box()
	return r.position.y>=l.position.y-1. and r.end.y<=l.end.y+1.

func draw_grid():
	var all=cells()
	var l=list_box()
	for i in all.size():
		var r=cell_box(i)
		if r.end.y<l.position.y+8. or r.position.y>l.end.y-8.:continue
		var q=all[i]
		var here=i==chosen[name_()]
		if not whole_in(r):
			# Rows cut by the edge only hint that there is more.
			var seen=r.intersection(l)
			hud.box(seen,Color(1.,1.,1.,.03),6)
			continue
		hud.box(r,Color(.52,.92,.86,.17) if here else Color(1.,1.,1.,.045),9)
		if here:hud.frame(r,Color(0.,0.,0.,0.),Color(hud.TEAL,.8),9)
		show_cell(q,r.position+Vector2(r.size.x*.5,22),30.)
		label2(Vector2(r.get_center().x,r.end.y-14),q.name,r.size.x-4)

# A name on one line, or on two where it is long.
func label2(at:Vector2,text:String,w:float):
	if cards.width(text,9)<=w or not " " in text:
		hud.label(at+Vector2(0,5),cards.short(text,9,w),9,hud.WHITE,true)
		return
	var words_=text.split(" ")
	var one=words_[0]
	var k=1
	while k<words_.size()-1 and cards.width(one+" "+words_[k],9)<=w:
		one+=" "+words_[k]
		k+=1
	hud.label(at,cards.short(one,9,w),9,hud.WHITE,true)
	hud.label(at+Vector2(0,10),cards.short(" ".join(words_.slice(k)),9,w),9,hud.WHITE,true)

func show_cell(q:Dictionary,c:Vector2,wide:float):
	if q.has("item"):sign_(q.item.id,c,wide,1.,q.item)
	elif q.has("sign"):sign_(q.sign,c,wide*(1.3 if q.sign.begins_with("#") else 1.))
	elif q.has("car"):draw_car(q.car,c,wide)
	elif q.has("beast"):draw_beast(q.beast,c,wide)

# From the side, in the paint that was chosen.
func draw_car(kind:String,c:Vector2,wide:float):
	var k=wide/30.
	var col=Color(life.cars.PAINTS[life.creative.rules.paint])
	var body={"coupe":[[-15,3],[-15,-1],[-8,-3],[-4,-8],[5,-8],[9,-3],[15,-1],[15,3]],"pickup":[[-15,3],[-15,-3],[-1,-3],[-1,-9],[6,-9],[9,-3],[15,-2],[15,3]],"van":[[-15,3],[-15,-9],[8,-9],[12,-3],[15,-1],[15,3]]}
	body=body.get(kind,body.coupe)
	var glass={"coupe":[[-3,-3],[-1,-7],[4,-7],[7,-3]],"pickup":[[1,-4],[1,-8],[5,-8],[7,-4]],"van":[[2,-3],[2,-8],[7,-8],[10,-3]]}
	glass=glass.get(kind,glass.coupe)
	var pts=func(list):return PackedVector2Array(list.map(func(v):return c+Vector2(v[0],v[1])*k))
	hud.pen.face(pts.call(body),col)
	hud.pen.face(pts.call(glass),Color("26414d"))
	for x in [-9.,9.]:
		hud.pen.circle(c+Vector2(x,4)*k,3.6*k,Color("14191c"),true,-1,true)
		hud.pen.circle(c+Vector2(x,4)*k,1.5*k,Color("aeb6b8"),true,-1,true)

const COATS:=["9a6f45","8d7a62","4f4239","767a7d","9b7a52","4d6a4f","e6e0d0","b5603c","7a5434","cf6f2e","dcbf8e","b3a28a","6a5d54","efe7da"]
func draw_beast(what:int,c:Vector2,wide:float):
	var k=wide/30.
	if what>=99:
		# A person, or what is left of one.
		var dead=what<150
		var skin=Color("8fa07c") if dead else Color("d9a57e")
		var cloth=Color(["5d6b57","6b5f4c","704a40","56606b"][(what-99)%4]) if dead else Color("3f6f8f")
		hud.pen.circle(c+Vector2(0,-9)*k,3.8*k,skin,true,-1,true)
		hud.pen.line(c+Vector2(0,-4)*k,c+Vector2(0,4)*k,cloth,7.*k,true)
		for s in [-1.,1.]:
			hud.pen.line(c+Vector2(1.8*s,4)*k,c+Vector2(3.*s,13)*k,Color("38424a"),3.*k,true)
			hud.pen.line(c+Vector2(3*s,-4)*k,c+(Vector2(9,-5.+s*1.5) if dead else Vector2(5*s,4))*k,skin if dead else cloth,2.4*k,true)
		return
	var col=Color(COATS[what%COATS.size()])
	var bird=what in [Beasts.PARTRIDGE,Beasts.DUCK,Beasts.HEN]
	var size={Beasts.RABBIT:.7,Beasts.BEAR:1.15,Beasts.BOAR:1.,Beasts.FOX:.8,Beasts.CAT:.66,Beasts.COW:1.2}.get(what,1. if not bird else .8)*k
	var tall=4. if bird else {Beasts.DEER:9.,Beasts.WOLF:6.5,Beasts.RABBIT:3.,Beasts.BOAR:4.,Beasts.BEAR:5.,Beasts.SHEEP:5.,Beasts.COW:5.}.get(what,6.)
	for x in ([-1.,1.5] if bird else [-7.,-5.,5.,7.]):hud.pen.line(c+Vector2(x,2)*size,c+Vector2(x,4+tall)*size,(Color("d08b3a") if bird else col.darkened(.3)),(1.3 if bird else 2.1)*size,true)
	var body=PackedVector2Array()
	for i in 20:body.append(c+Vector2(cos(i*TAU/20.)*(7. if bird else 10.),sin(i*TAU/20.)*(5. if what!=Beasts.SHEEP else 6.5)-1.)*size)
	hud.pen.face(body,col)
	var head=c+(Vector2(8,-7) if bird else (Vector2(12,-9) if what==Beasts.DEER else Vector2(11,-4)))*size
	hud.pen.line(c+Vector2(5 if bird else 7,-3)*size,head,col,(3.4 if bird or what==Beasts.DEER else 5.5)*size,true)
	hud.pen.circle(head,(2.7 if bird else 3.6)*size,col.lightened(.07) if what!=Beasts.SHEEP else Color("4a423b"),true,-1,true)
	match what:
		Beasts.DEER:
			for s in [-1.,1.]:hud.pen.path(PackedVector2Array([head+Vector2(0,-3)*size,head+Vector2(-2+s*3,-8)*size,head+Vector2(-1+s*5,-11)*size]),Color("cdb58c"),1.5*size,true)
		Beasts.RABBIT:
			for s in [0.,3.]:hud.pen.line(head+Vector2(-1-s,-2)*size,head+Vector2(-3-s,-10)*size,col.lightened(.1),2.2*size,true)
		Beasts.GOAT,Beasts.COW:
			hud.pen.line(head,head+Vector2(3.5,2.5)*size,col.darkened(.15),3.4*size,true)
			for s in [0.,2.]:
				if what==Beasts.GOAT:hud.pen.path(PackedVector2Array([head+Vector2(-s,-2)*size,head+Vector2(-2.-s,-6)*size,head+Vector2(-5.-s,-8)*size]),Color("c9b489"),1.6*size,true)
				else:hud.pen.path(PackedVector2Array([head+Vector2(-s,-3)*size,head+Vector2(1.-s*2.,-6)*size,head+Vector2(2.-s*2.,-8)*size]),Color("e6dcc2"),1.6*size,true)
			if what==Beasts.COW:
				for q in [Vector3(-4,-2,3.),Vector3(3,1,2.4)]:hud.pen.circle(c+Vector2(q.x,q.y)*size,q.z*size,Color("3b2f2b"),true,-1,true)
		Beasts.CAT:
			for s in [0.,3.]:hud.pen.line(head+Vector2(1.-s,-2)*size,head+Vector2(1.-s,-5.4)*size,col.darkened(.1),1.8*size,true)
			hud.pen.path(PackedVector2Array([c+Vector2(-9,-2)*size,c+Vector2(-14,-6)*size,c+Vector2(-12,-12)*size]),col,2.*size,true)
		Beasts.WOLF,Beasts.BOAR,Beasts.BEAR,Beasts.FOX,Beasts.DOG:
			hud.pen.line(head,head+Vector2(5.5,1.5)*size,col.darkened(.12),3.2*size,true)
			hud.pen.line(head+Vector2(-1,-2)*size,head+Vector2(-2,-6)*size,col.darkened(.15),2.4*size,true)
			if what in [Beasts.WOLF,Beasts.FOX]:hud.pen.line(c+Vector2(-9,-2)*size,c+Vector2(-15,4)*size,col,3.*size,true)
			if what==Beasts.FOX:hud.pen.circle(c+Vector2(-15.5,4.6)*size,2.*size,Color("f4ede0"),true,-1,true)
			if what==Beasts.DOG:hud.pen.path(PackedVector2Array([c+Vector2(-9,-3)*size,c+Vector2(-13,-8)*size,c+Vector2(-9,-11)*size]),col,2.6*size,true)
			if what==Beasts.BOAR:hud.pen.line(head+Vector2(4,2)*size,head+Vector2(5,-1)*size,Color("efe6d0"),1.4*size,true)
		Beasts.HEN,Beasts.PARTRIDGE,Beasts.DUCK:
			hud.pen.face(PackedVector2Array([head+Vector2(2,-1.2)*size,head+Vector2(6.5,.4)*size,head+Vector2(2,1.6)*size]),Color("e0a03a"))
			hud.pen.line(c+Vector2(-6,-2)*size,c+Vector2(-11,-6)*size,col.darkened(.15),3.4*size,true)
			if what==Beasts.HEN:hud.pen.circle(head+Vector2(0,-3)*size,1.6*size,Color("cf3b2e"),true,-1,true)
			if what==Beasts.DUCK:hud.pen.circle(head,2.7*size,Color("2f6b4d"),true,-1,true)

func draw_card():
	var c=card()
	hud.pen.line(Vector2(c.position.x-7,c.position.y+4),Vector2(c.position.x-7,c.end.y),cards.LINE,1.)
	var q=now()
	if q.is_empty():return
	var slot=Rect2(c.position.x,c.position.y+2,64,64)
	hud.frame(slot,Color(1.,1.,1.,.06),Color(1.,.75,.35,.35),11)
	show_cell(q,slot.get_center(),46.)
	cards.write(c.position+Vector2(74,20),q.name,14,c.size.x-76,hud.WHITE)
	var y=cards.write(c.position+Vector2(0,84),q.note,10,c.size.x,Color(1.,1.,1.,.7),4)
	if name_()=="cars":
		for i in life.cars.PAINTS.size():
			var r=paint_box(i)
			hud.frame(r,Color(life.cars.PAINTS[i]),hud.TEAL if i==life.creative.rules.paint else Color(1.,1.,1.,.25),6,2 if i==life.creative.rules.paint else 1)
		y=paint_box(0).end.y+14
	if told!="":hud.label(Vector2(c.position.x,minf(y+6,act_box(0,q.acts.size()).position.y-6)),told,11,hud.TEAL)
	for i in q.acts.size():
		var r=act_box(i,q.acts.size())
		var main=i==0
		hud.frame(r,Color(hud.GOLD,.94) if main else hud.GLASS,Color(1.,1.,1.,.35) if main else hud.RIM,11)
		hud.label(r.get_center()+Vector2(0,5),q.acts[i][0],hud.fit(q.acts[i][0],13,r.size.x-12),hud.INK if main else hud.WHITE,true)

func draw_lines():
	var all=laid()
	var l=list_box()
	for q in all[1]:
		var y=q[1]
		if y<l.position.y-2. or y+28.>l.end.y+2.:continue
		var note=q[0].size()>2
		hud.label(Vector2(l.position.x+6,y+(14 if note else 19)),q[0][0],hud.fit(q[0][0],11,q[2]-14),hud.GOLD)
		if note:hud.label(Vector2(l.position.x+6,y+26),cards.short(q[0][2],9,q[2]-14),9,FADED)
	for q in all[0]:
		if not whole_in(q[0]):continue
		var here=q[1].size()>3 and q[1][3]
		hud.frame(q[0],Color(hud.TEAL,.9) if here else Color(1.,1.,1.,.07),Color(1.,1.,1.,.3) if here else Color(1.,1.,1.,.12),9)
		hud.label(q[0].get_center()+Vector2(0,4),q[1][0],12,hud.INK if here else hud.WHITE,true)
	if told!="":hud.label(Vector2(l.position.x+6,l.end.y-2),told,11,hud.TEAL)
