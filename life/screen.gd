extends RefCounted
# What survival shows over the world and how it is touched: signs of the body along the
# top, one large button for what is at hand, and panels for the bag, the body, things to
# make and things found. Drawn on drive/touch.gd's canvas.
const Items=preload("res://life/items.gd")
const Icons=preload("res://life/icons.gd")
const RED=Color("e2482f")
const AMBER=Color("e9a13b")
const FADED=Color("8b979c")
const LINE=Color(1.,1.,1.,.09)
var hud
var life
# "", "bag", "body", "make", "list", "car"
var open:=""
var title:=""
var list=[]
var scroll:=0.
var tall:=0.
# The car whose parts are listed.
var machine=null
# The row whose buttons are out.
var chosen=null
# A finger on the panel: [id, where it began, scroll then, moved].
var finger=[]
var sure:=false
# The bag and things to make have a larger panel of their own.
var cards=preload("res://life/cards.gd").new()
# Somebody to talk to.
var talk=preload("res://life/talk.gd").new()
# A radio that is on.
var dial=preload("res://life/dial.gd").new()

func setup(to,with):
	hud=to
	life=with
	cards.setup(self)
	talk.setup(self)
	dial.setup(self)

# Holds at most so many kilos; below 0 nothing can be put in.
var holds:=-1.
# A chest, a boot: things go both ways.
# logs: how many trunks fit in.
var holds_logs:=99
func open_store(things:Array,name:String,kg:float,logs:=99):
	open_list(things,name)
	holds=kg
	holds_logs=logs

func open_list(things:Array,name:String):
	holds=-1.
	open="list"
	title=name
	list=things
	reset()

# Something to read: a voice on the radio, a letter.
var pages=[]
func open_page(name:String,text:Array):
	open="page"
	title=name
	pages=[]
	var wide=panel().size.x-34
	for part in text:
		var line=""
		for word in part.split(" "):
			var longer=word if line=="" else line+" "+word
			if hud.font.get_string_size(longer,HORIZONTAL_ALIGNMENT_LEFT,-1,13).x>wide:
				pages.append({"h":19,"text":line})
				line=word
			else:line=longer
		pages.append({"h":19,"text":line})
		pages.append({"h":9,"text":""})
	reset()

func show_car(c:Dictionary):
	var again=open=="car" and is_same(machine,c)
	open="car"
	machine=c
	life.cars.open=c
	if not again:reset()

func show(what:String):
	open="" if open==what else what
	reset()

func reset():
	scroll=0.
	chosen=null
	finger=[]
	cards.fresh()

func close():
	open=""
	life.cars.open=null
	reset()

# --- Places on the screen ---------------------------------------------------------------

func main_button()->Vector2:
	return Vector2(hud.size.x-114,hud.size.y-88)
func side_button(i:int)->Rect2:
	return Rect2(hud.size.x-304,hud.size.y-72-48*i,130,40)
# A column of round buttons over the big one.
func column(i:int)->Rect2:
	return Rect2(hud.size.x-108,hud.size.y-200-55*i,48,46)
func bag_button()->Rect2:
	return column(0)
func make_button()->Rect2:
	return column(1)
# Takes bow or spear in hand, the next one, or puts it away.
func arm_button()->Rect2:
	return column(2)
# Down on bent knees, and up again.
func low_button()->Rect2:
	return Rect2(hud.size.x-166,hud.size.y-255,48,46)
func arms()->Array:
	return life.fight.arms()
# The big button is for the weapon or the rod.
func at_ready()->bool:
	return life.angling.stage!="" or life.hunt.aiming or life.hunt.ready() or life.fight.bare()
func arm_name()->String:
	var id=life.hunt.arm
	for table in [life.fight.HAND,life.fight.GUN]:
		if table.has(id):return table[id].word
	return {"":"SİLAH AL","bow":"YAY","spear":"MIZRAK","sling":"SAPAN","lasso":"KEMENT","molotov":"ŞİŞE","grenade":"BOMBA"}[id]
# Pushes the dead away, or treads on one that lies there.
func shove_at()->Vector2:
	return Vector2(hud.size.x-141,hud.size.y-168)
# Beside the big one: which part of a body he means to hit.
func aim_button()->Rect2:
	return Rect2(hud.size.x-226,hud.size.y-254,46,76)
func aims()->bool:
	return life.angling.stage=="" and (life.hunt.arm!="" and at_ready() and not life.hunt.arm in ["molotov","grenade","lasso"] or life.fight.bare() and life.fight.close()!="")
# Finger on the big button while aiming: [id, moved].
var aim_finger=[]
# Small troubles wait until he looks (the button with the dots), unless they are new.
func signs()->Array:
	var all=life.troubles()
	return all if hud.looks.tray() else steady(all)

# A trouble that wavers about the edge of what is shown stays for a moment, and falls a level
# only when it has been better for as long.
const STAY:=2.5
# id -> [level shown, until when it stays, the trouble as it was].
var shown={}
func steady(all:Array)->Array:
	var now=hud.looks.clock
	var met={}
	for t in all:
		met[t.id]=true
		var old=shown.get(t.id)
		if old==null or t.level>=old[0] or now>old[1] or now<old[1]-STAY-.01:shown[t.id]=[t.level,now+STAY,t]
		else:old[2]=t
	var out=[]
	for id in shown.keys():
		var o=shown[id]
		if not met.has(id) and (now>o[1] or now<o[1]-STAY-.01):
			shown.erase(id)
			continue
		if o[0]<1:continue
		var t=o[2]
		if t.level!=o[0]:
			t=t.duplicate()
			t.level=o[0]
		out.append(t)
	sort_signs(out)
	return out

static func sort_signs(all:Array):
	all.sort_custom(func(a,b):return a.level>b.level or a.level==b.level and a.id<b.id)
func sign_at(i:int)->Rect2:
	return Rect2(hud.size.x-60-39*(i+1),22,35,35)
# Lights the torch or puts it out; right of the flashlight when there is one.
func torch_button()->Rect2:
	return hud.slot("flame")
func panel()->Rect2:
	if open=="talk":return talk.box()
	if open=="radio":return dial.box()
	if open=="lastday":return life.lastday.box(hud)
	if open=="onair":return life.onair.box(hud)
	if cards.on():return cards.box()
	return Rect2(hud.size.x-486,64,428,hud.size.y-64-12)
func wake_button()->Rect2:
	return Rect2(hud.size.x*.5-70,hud.size.y-92,140,46)
func end_button(i:int)->Rect2:
	return Rect2(hud.size.x*.5-214+i*222,hud.size.y*.5+64,206,48)

# --- Contents of the panels -------------------------------------------------------------

# Every line of the open panel, top down: {"h","text","sub","col","item","tap","buttons"}.
func lines()->Array:
	var out=[]
	match open:
		"bag":
			out.append({"h":26,"head":"ÜZERİNDE"})
			for slot in Items.SLOTS:
				var w=life.body.worn.get(slot)
				if w!=null:out.append({"h":38,"item":w,"text":Items.label(w,life.time),"sub":worth(w),"buttons":[["ÇIKAR","off",slot]]})
			out.append({"h":26,"head":"YANINDA"})
			if life.bag.is_empty():out.append({"h":30,"text":"Boş","col":FADED})
			for i in life.bag:out.append({"h":38,"item":i,"text":Items.label(i,life.time),"sub":worth(i),"buttons":uses(i)})
		"list":
			if list.is_empty():out.append({"h":30,"text":"Boş","col":FADED})
			for i in list:out.append({"h":38,"item":i,"text":Items.label(i,life.time),"sub":worth(i),"tap":["take",i]})
			if holds>=0.:
				out.append({"h":26,"head":"ÇANTADAN KOY"})
				if life.bag.is_empty():out.append({"h":30,"text":"Çantan boş","col":FADED})
				for i in life.bag:out.append({"h":38,"item":i,"text":Items.label(i,life.time),"sub":worth(i),"tap":["put",i]})
		"car":
			if machine.has("wreck"):out.append({"h":26,"head":"HURDA, BİR DAHA YÜRÜMEZ"})
			else:
				var lack=life.cars.Mechanic.missing(machine,life.cars.air_at(machine))
				out.append({"h":26,"head":"SIRADA:  "+life.L.upper(lack) if lack!="" else "YOLA HAZIR"})
			for r in life.cars.rows(machine):out.append({"h":38,"item":r.token,"text":r.text,"sub":r.sub,"weightless":true,"col":hud.WHITE if not r.acts.is_empty() else FADED,"buttons":r.acts})
			if out.size()<2:out.append({"h":30,"text":"İşe yarar bir şey kalmamış","col":FADED})
		"page":out=pages
		"body":
			out.append({"h":86,"bars":true})
			var b=life.body
			var care=[]
			var tending=[["YARA YIKA","wash",b.needy("wash")>=0 and (life.has("clean_water") or life.at_spring() or life.water_at_hand(life.here())=="fresh")],
				["KOLONYA SÜR","clean",b.needy("clean")>=0 and life.has("cologne")],["SAR","wrap",b.needy("wrap")>=0 and (life.has("bandage") or life.has("rag"))],["LAPA KOY","poultice",b.needy("poultice")>=0 and life.has("poultice")],["YAĞ SÜR","oil",b.needy("oil")>=0 and life.has("wort_oil")],
				["ATEL BAĞLA","splint",b.needy("splint")>=0 and life.has("splint")]]
			for t in tending:
				if t[2]:care.append([t[0],t[1],null])
			for k in range(0,care.size(),3):out.append({"h":44,"care":care.slice(k,k+3)})
			var all=life.troubles()
			if all.is_empty():out.append({"h":30,"text":"Bir şeyin yok","col":hud.TEAL})
			for t in all:out.append({"h":76,"sign":t})
			for w in b.wounds:
				if b.open(w) or w.depth>.1:out.append({"h":24,"text":"%s: %s%s"%[PLACE[w.at],WOUND[w.kind],["",", sarılı",", kirli bezle sarılı"][w.band]+(", lapalı" if w.get("herb",false) else "")+(", yağlı" if w.get("oil",0.)>0. else "")+(", atelli" if w.get("splint",false) else "")],"col":FADED,"small":true})
			out.append({"h":26,"head":"BECERİLER"})
			for id in life.skills.WHAT:out.append({"h":38,"skill":id,"text":life.skills.WHAT[id][0]})
	return out

const PLACE={"head":"Baş","chest":"Gövde","arm_l":"Sol kol","arm_r":"Sağ kol","leg_l":"Sol bacak","leg_r":"Sağ bacak"}
const WOUND={"scratch":"çizik","cut":"kesik","deep":"derin yara","burn":"yanık","bite":"ısırık","bruise":"morluk","sprain":"burkulma"}

# What it is good for, in a few words.
const GOOD:={"mesh":"tel çit olur","barbed":"tel çitin üstüne gerilir","cement":"beton duvar ve sağlam temel olur","lime":"çimento yerine geçer","raw_lime":"çömlek fırınında kireç olur","tin":"sac duvar, çatı, soba ve su deposu olur","glass":"kırık pencereye takılır","sack":"toprakla dolunca siper olur","pickaxe":"kaya kırar, kütük söker","iron_pick":"kaya kırar, kütük söker","sledge":"duvar yıkar, kapı ve mobilya kırar","screwdriver":"cihaz ve makine söker, araba işini hızlandırır","pliers":"araba ve cihaz işini hızlandırır","multitool":"bıçak, tornavida ve pense yerine geçer","rake":"tarladaki otu ve yaprağı temizler","pitchfork":"gübre ve ot taşır, uzağa saplar","scythe":"ot ve ekini çok çabuk biçer","tape":"alet sapını onarır","chainsaw":"ağacı dakikada keser; çok gürültülü, benzin yakar","power_drill":"ahşap yapıyı çabuk çatar; jeneratörde dolar","grinder":"hurda araç ve demir eşya keser; gürültülü, jeneratörde dolar","helmet":"kafana gelen dişi ve mermiyi tutar","gasmask":"kötü havada solutur, filtresi biter","nvg":"karanlıkta gösterir, pille çalışır","heatgog":"canlıların ısısını gösterir; ölüler soğuktur","plate_vest":"göğse gelen mermiyi tutar, ağırdır","camo_top":"ağaç ve çalıda seni saklar","camo_legs":"ağaç ve çalıda seni saklar","combat_boots":"diş ve su geçirmez","filter":"gaz maskesine takılır","batteries":"gözlüğe ve telsize takılır","binoculars":"uzağı görür, yönünü çubukla çevirirsin","field_radio":"telsiz; pili üç kat uzun gider","medkit":"yarayı temizler, sarar, ağrıyı keser","ration":"bir günün yemeği, bozulmaz","mil_rounds":"piyade tüfeği mermisi","grenade":"üç saniyede patlar, 7 metreye yeter","scope":"mavzere takılır: uzağı görür, ince nişan alırsın","silencer":"tabanca ya da mavzere: sesi dörtte bire iner, atışla yıpranır","choke":"av tüfeğine: saçma dar gider, uzağa yeter","gunlamp":"her ateşli silaha: namlunun önünü aydınlatır","strap":"uzun silaha: omza asılır, yarı ağırlık","gun_oil":"bezle birlikte silahı tertemiz eder","vitamins":"meyve sebze bulamayınca","cartridges":"mavzer mermisi","bark":"deri sepiler","willow_bark":"kaynatınca ağrı keser","resin":"zift olur","pitch":"yapıştırır, su geçirmez","reed":"şapka, yağmurluk ve çatı olur","nettle":"ip, iplik ve çorba olur","yarrow":"ezince kanı durdurur","wort":"yağı yanığa iyi gelir","thyme":"çayı öksürüğü yumuşatır",
	"thread":"dikiş ve yama ister","cloth":"giysi ve çanta dikilir","scraped":"sepi teknesine girer, sırım olur","leather":"ayakkabı, ceket, çanta ve körük olur","lace":"ipten sıkı bağlar","plank":"duvar olur","nail":"tahta çakar","scrap":"demirci ocağında dövülür","can":"beşi bir hurda, üçü alarm olur",
	"coal":"zift ve demirci ocağı ister","ash":"sabun olur","clay_pot":"su kaynatır, yemek pişirir","clay_jug":"bir litre su taşır","clay_jar":"turşu ve reçel saklar","clay_lamp":"iç yağıyla dolar","brick":"en sağlam duvar olur","flask":"bir litre su taşır","whetstone":"demir aleti biler","snowshoes":"yanındayken kara batmazsın",
	"lasso":"hayvan ve zombi yakalar, yük çeker","sling":"yerdeki taşı atar","molotov":"atıldığı yer yanar","iron_arrow":"derin saplanır","alarm":"zombi çarpınca uyandırır","candle":"kapalı yerde yanar","oil_lamp":"bitince yağla yeniden dolar","poultice":"kanı durdurur, yarayı temizler","wort_oil":"yanık ve yara çabuk iyileşir","splint":"burkulan bacağı sabitler","soap":"yarayı yıkarken kullanılır",
	"novel":"sıkıntıyı ve stresi alır","harmonica":"için hafifler, biraz duyulur","cards":"vakit geçirir","linden":"kaynatınca sakinleştirir","linden_tea":"sakinleştirir, uyutur","calmer":"paniği ve stresi yatıştırır",
	"willow_tea":"ağrıyı hafifletir","thyme_tea":"soğuk algınlığını yumuşatır","rosehip_tea":"içini ısıtır","hammer":"çivi çakar, demir döver","stone_hammer":"çivi çakar, demir döver","saw":"tahta biçer","flint_saw":"tahta biçer","needle":"giysi diker, yamar","bone_needle":"giysi diker, yamar","sickle":"hasadı ve ot biçmeyi hızlandırır","fat":"mum, sabun ve kandil yağı olur"}
# Patching and sharpening, when there is something to do.
func mending(i:Dictionary)->Array:
	var out=[]
	if i.get("hole",0.)>.1:out.append(["YAMA","sew",i])
	if Items.DEF[i.id].has("steel") and life.has("whetstone") and i.left<life.works.edge_of(i)*.9:out.append(["BİLE","hone",i])
	return out

func worth(i:Dictionary)->String:
	var d=Items.DEF[i.id]
	var parts=[]
	if d.has("clo"):
		parts.append("sıcaklık %d"%roundi(d.clo*20.))
		if i.get("hole",0.)>.1:parts.append("yıpranma %%%d, yarısı kadar ısıtmaz"%roundi(i.hole*100.) if i.hole>.65 else "yıpranma %%%d"%roundi(i.hole*100.))
		if d.get("guard",0.)>0.:parts.append("ısırığın %%%d'ini tutar"%roundi(d.guard*100.))
		if d.get("shade",0.)>0.:parts.append("güneşi keser")
		if d.get("rain",0.)>=.3:parts.append("yağmur %d"%roundi(d.rain*10.))
	if d.has("room"):parts.append("%d kg taşır"%d.room)
	if d.has("kcal") and not d.has("full"):parts.append("%d kcal"%roundi(d.kcal*i.get("size",1.)))
	var part=1. if i.has("prot") else i.get("size",1.)
	if i.get("prot",d.get("prot",0))*part>=3.:parts.append("%d g protein"%roundi(i.get("prot",d.get("prot",0))*part))
	if i.get("vit",d.get("vit",0))*part>=10.:parts.append("vitamin %%%d"%roundi(i.get("vit",d.get("vit",0))*part))
	if life.fight.GUN.has(i.id):
		var fit=i.get("fit",{})
		if not fit.is_empty():parts.append("üstünde "+", ".join(fit.keys().map(func(k):return Items.DEF[k].name.to_lower()+(" (%d atış)"%fit[k] if k=="silencer" else ""))))
		if i.has("jam"):parts.append("tutukluk yaptı")
		var dirt=i.get("dirt",0.)
		parts.append("temiz" if dirt<.15 else ("biraz kirli" if dirt<.42 else ("kirli: tutukluk yapabilir" if dirt<.7 else "çok kirli: sık tutukluk yapar")))
		if dirt>.42 and life.fight.GUN[i.id].has("sure"):parts[-1]="kirli ama tutukluk yapmaz"
		parts.append("%d m'ye kadar, %d m'den duyulur"%[life.fight.stats(i.id).far,life.fight.stats(i.id).loud])
	if d.has("kindle"):parts.append("alevi tutuşturur")
	elif d.has("burn"):parts.append("ateşi besler")
	if i.id=="log":parts.append("omuzda taşınır, en çok iki")
	if i.id=="battery":parts.append("ömrü %%%d, kucakta taşınır"%roundi(i.health*100.))
	if i.id=="tyre":parts.append("havası %%%d, en çok iki"%roundi(i.air*100.))
	if i.id in ["oil","antifreeze"]:parts.append("arabaya dökülür")
	if i.id=="wrench":parts.append("araba parçası söker, takar")
	if i.id=="jack":parts.append("lastik sökmek için")
	if i.id=="tow_rope":parts.append("arabayı arabaya bağlar, %s"%("sağlam" if i.get("wear",1.)>.6 else ("yıpranmış" if i.get("wear",1.)>.25 else "kopmak üzere")))
	if i.id=="hose":parts.append("bidonla yakıt çeker")
	if i.id=="canister":parts.append("10 L alır"+(", bayat" if i.get("stale",0.)>.5 else ""))
	if i.id in ["belt","lamp"]:parts.append("araba parçası")
	if i.id=="flint":parts.append("keskin taş olur")
	if i.id in ["book","magazine"]:
		var held=life.skills.Gadgets.issue(i.about)
		if held>=0:parts.append("şema: %s"%life.skills.Gadgets.HOLDS[held].to_lower())
		if life.skills.finished(i.about):parts.append("okundu" if life.skills.Gadgets.volume(i.about)>0 or held>=0 else "okundu, artık çabuk öğrenirsin")
		else:parts.append("bir saat oku, %d saatte biter"%ceili(life.skills.pages_of(i.about)-life.skills.read.get(i.about,0.)))
	if i.id=="clay":parts.append("duvar sıvar")
	if d.has("steel"):parts.append("bilenir" if i.get("honed",0)==0 else "%d kez bilendi"%i.honed)
	if d.has("dries") and Items.dry(i,life.time)<1.:parts.append("%d saat sonra fırına girer"%ceili((1.-Items.dry(i,life.time))*d.dries*24.))
	if GOOD.has(i.id):parts.append(GOOD[i.id])
	if d.get("tool","")=="spade":parts.append("tarla açar, kil kazar")
	if d.get("tool","")=="axe":parts.append("ağaç keser" if d.power<2. else "taş baltadan dört kat hızlı")
	if i.id=="dirty_water":parts.append("kaynatmadan içme")
	if i.id=="mushroom":parts.append("zehirli olabilir, közle")
	if d.has("raw"):parts.append("çiğ yeme, közle")
	if i.id in ["jerky","dried_fish"]:parts.append("haftalarca bozulmaz")
	if d.has("days") and i.has("born") and Items.rot(i,life.time)<2:
		var left=(i.born+d.days-life.time)*24.
		parts.append("%d gün dayanır"%roundi(left/24.) if left>=36. else "%d saat dayanır"%maxi(1,roundi(left)))
	match i.id:
		"torch","candle","oil_lamp":parts.append("%d dakika yanar"%ceili(i.get("fuel",1.)*60.))
	match i.id:
		"salt":parts.append("et ve balık saklar")
		"seeds":parts.append("şimdi ekilir" if life.farm.in_season(i.about,life.time) else "mevsimi değil")
		"potato":parts.append("közle, pişir ya da dördünü ek")
		"wheat":parts.append("un öğüt ya da ek")
		"radio":parts.append("hava raporu; akşam 18-21 arası canlı yayın")
		"valve":parts.append("tepedeki vericinin yedeği")
		"chip","circuit","solder":parts.append("elektronik işlerde kullanılır")
		"cell":parts.append("altısı bir güneş paneli eder")
		"solder_iron":parts.append("lehim yapar")
		"dynamo":parts.append("telsizi kolla doldurur")
		"lure":parts.append("öter, zombileri oraya toplar")
		"sensor":parts.append("altı metreye girince öter, uyandırır")
		"solar":parts.append("YAP menüsünden kurulur, sessiz elektrik")
		"dead_set":parts.append("onarılmaz, içinden parça çıkar")
		"dead_flashlight","dead_radio","dead_heater","dead_coolbox","dead_generator":parts.append("onarılır ya da parçalanır")
		"letter":parts.append("" if i.about is int and i.about<0 or life.papers.known(i.about,i.get("with",{}).get("town","")) or i.about is int and i.about in life.story.state.letters else "okunmamış")
		"generator":parts.append("YAP menüsünden kurulur, benzin yakar")
		"coolbox","heater","bulb","wire":parts.append("jeneratörle çalışır")
		"hen":parts.append("çitli bir yerde sal")
		"egg":parts.append("közle ya da pişir")
		"wool":parts.append("kazak, atkı ve battaniye örülür")
		"onion":parts.append("dördü bir yatağa ekilir")
		"drybean":parts.append("tencerede pişer ya da ekilir")
		"flour":parts.append("ateşte bazlama olur")
		"bucket":parts.append("on litre su taşır")
		"manure":parts.append("toprağı besler")
		"bone":parts.append("tencerede çorba olur")
		"hide","pelt":parts.append("giysi dikilir")
		"feather":parts.append("oku düz uçurur")
		"worm":parts.append("olta yemi")
		"arrow":parts.append("yalpalar, tüy bağla")
		"sea_water":parts.append("içilmez, kaynatınca tuz kalır")
		"snare","basket":parts.append("YAP menüsünden kurulur")
		"rod":parts.append("su kıyısında kullanılır")
		"bow":parts.append("ok ister")
		"spear":parts.append("sapla ya da fırlat")
		"bandage":parts.append("temiz sargı, yarayı kapatır")
		"rag":parts.append("sargı yerine geçer ama kirletir")
		"cologne":parts.append("yaradaki mikrobu öldürür, yakar")
		"antibiotic":parts.append("iltihaba karşı, bir dozu dokuz saat etkiler")
		"painkiller":parts.append("ağrıyı birkaç saat keser")
		"syrup":parts.append("öksürüğü yumuşatır")
		"charcoal":parts.append("zehirlenmede iç")
		"pot":parts.append("su kaynatır, yemek pişirir")
		"tea_bag":parts.append("tencerede demlenir")
		"cord":parts.append("alet, barınak ve masa ister")
		"stone":parts.append("çakmaktaşı yontar, duvar olur")
		"blanket":parts.append("uyurken sıcak tutar")
		"flashlight":parts.append("karanlıkta yanar")
		"torch":parts.append("elde taşınır, yağmurda çabuk biter")
		"lighter","matches","fire_drill":parts.append("ateş yakar")
		"bottle":parts.append("pınardan ve dereden dolar")
	return "   ".join(parts)

func uses(i:Dictionary)->Array:
	var d=Items.DEF[i.id]
	var out=[]
	if d.has("slot"):out.append(["GİY","wear",i])
	out.append_array(mending(i))
	if life.fight.HAND.has(i.id) or life.fight.GUN.has(i.id) or i.id in ["bow","spear","sling","lasso","molotov","grenade"]:out.append(["ELDEN BIRAK" if life.hunt.arm==i.id else "ELİNE AL","arm",i.id])
	if i.has("full"):
		if i.id!="sea_water":out.append(["İÇ","sip",i])
	elif d.has("litres") and d.get("kcal",0.)<200:out.append(["İÇ" if i.id=="soda" else "YE","eat",i])
	elif d.has("kcal"):out.append(["YE","eat",i])
	if life.fight.GUN.has(i.id):
		if life.fight.can_clean(i):out.append(["TEMİZLE","scour",i])
		if i.has("fit"):out.append(["PARÇALARI SÖK","detach",i])
		if life.fight.can_saw(i):out.append(["NAMLUYU KES","sawoff",i])
	if life.fight.FIT.has(i.id) and not life.fight.home_of(i.id).is_empty():out.append(["SİLAHA TAK","attach",i])
	if i.id in ["antibiotic","vitamins","painkiller","syrup","charcoal","calmer"]:out.append(["KULLAN","dose",i])
	if life.mind.PASTIME.has(i.id) and i.get("name","")!=life.mind.OLD:out.append(["ÇAL" if i.id=="harmonica" else ("OYNA" if i.id=="cards" else "OKU"),"enjoy",i])
	if i.id in ["book","magazine"] and not life.skills.finished(i.about):out.append(["OKU","read",i])
	if life.skills.Gadgets.INSIDE.has(i.id):
		var fix=i.id.replace("dead_","fix_")
		if life.works.RECIPES.has(fix):out.append(["ONAR","mendit",fix])
		out.append(["PARÇALA","gut",i])
	out.append_array(life.kit.uses(i))
	out.append_array(life.tools.uses(i))
	if i.id=="dynamo" and life.kit.CHARGED.any(func(id):return life.has(id)):out.append(["ÇEVİR","crank",i])
	if i.id in ["lure","sensor"]:out.append(["BURAYA KOY","trap",i.id])
	if i.id in ["radio","field_radio"]:out.append(["DİNLE","tune",i])
	if i.id=="letter":out.append(["OKU","letter",i])
	if i.id=="hen":out.append(["SAL","release",i])
	if life.works.LIGHTS.has(i.id) and life.flare<=0.:out.append(["YAK","kindle",i.id])
	if i.id=="poultice" and life.body.needy("poultice")>=0:out.append(["YARAYA KOY","poultice",null])
	if i.id=="wort_oil" and life.body.needy("oil")>=0:out.append(["YARAYA SÜR","oil",null])
	if i.id=="splint" and life.body.needy("splint")>=0:out.append(["BAĞLA","splint",null])
	if i.id=="cologne" and life.body.needy("clean")>=0:out.append(["YARAYA SÜR","clean",null])
	if i.id in ["bandage","rag"] and life.body.needy("wrap")>=0:out.append(["YARAYI SAR","wrap",null])
	if i.id in ["tee","shirt","shorts","sewn_shirt"]:out.append(["YIRT","tear",i])
	if life.home.is_empty() and life.cars.nearest(life.here(),1.4)!=null:out.append(["BAGAJA","stow",i])
	out.append(["BIRAK","drop",i])
	return out

# --- Touch ------------------------------------------------------------------------------

# True when the finger was meant for survival's own screen.
func touch(id:int,p:Vector2,down:bool,drag:bool)->bool:
	if life.over!="":
		if down and not drag and life.since>2.2:
			for i in 2:
				if end_button(i).has_point(p):hud.action.emit(["life","home"][i])
		return true
	if life.body.asleep:
		if down and not drag and wake_button().grow(8).has_point(p) and not life.fainted:life.wake()
		return down and not drag and p.distance_to(Vector2(83,43))>=30
	if down and not drag and life.lesson.touch(p):return true
	# A finger that was lifted while the game was paused.
	if down and not drag and not aim_finger.is_empty() and aim_finger[0]==id:aim_finger=[]
	if not aim_finger.is_empty() and aim_finger[0]==id:
		if not down:
			aim_finger=[]
			if life.angling.stage!="":life.angling.release()
			else:life.hunt.loose()
		elif drag and life.hunt.aiming:
			var way=p-main_button()
			if way.length()>16.:life.hunt.point(way.rotated(-life.game.walker.YAW))
		return true
	if open=="talk" and talk.touch(id,p,down,drag):return true
	if open=="radio" and dial.touch(id,p,down,drag):return true
	if open=="onair" and down and not drag and life.onair.touch(p):return true
	if open=="lastday" and down and not drag and panel().has_point(p):
		if p.x>panel().end.x-46. and p.y<panel().position.y+46.:close()
		return true
	if not finger.is_empty() and finger[0]==id:
		if not down:
			var tapped=not finger[3]
			var where=finger[1]
			finger=[]
			if tapped:tap(where)
		elif drag:
			var by=finger[1].y-p.y
			if absf(by)>9.:finger[3]=true
			if finger[3]:scroll=clampf(finger[2]+by,0.,cards.far() if cards.on() else maxf(0.,tall-panel().size.y+84.))
		return true
	if not down or drag:return false
	if open!="" and panel().has_point(p):
		finger=[id,p,scroll,false]
		return true
	for i in mini(7,signs().size()):
		if sign_at(i).grow(3).has_point(p):
			show("body")
			return true
	if open!="":
		# A tap beside the panel closes it; the stick still works.
		if p.x>hud.size.x*(.36 if cards.on() or open=="talk" else .48):
			close()
			return true
		return false
	if (life.flare>0. or life.works.LIGHTS.keys().any(func(id):return life.has(id))) and torch_button().grow(4).has_point(p):
		life.start("douse" if life.flare>0. else "kindle")
		return true
	if bag_button().grow(4).has_point(p):
		show("bag")
		return true
	if make_button().grow(4).has_point(p):
		show("make")
		return true
	if low_button().grow(4).has_point(p):
		life.crouch(not life.low)
		return true
	if not arms().is_empty() and arm_button().grow(4).has_point(p) and life.angling.stage=="":
		var all=arms()
		var k=all.find(life.hunt.arm)
		if k==all.size()-1:life.start("arm",all[k])
		else:life.start("arm",all[k+1])
		return true
	if aims() and aim_button().has_point(p):
		life.fight.next_aim()
		return true
	if p.distance_to(shove_at())<38 and life.fight.close()!="":
		life.fight.shove()
		return true
	if p.distance_to(main_button())<56 and at_ready():
		aim_finger=[id]
		if life.angling.stage!="":life.angling.press()
		else:life.hunt.hold()
		return true
	if p.distance_to(main_button())<56:
		if not life.doing.is_empty() or life.resting:life.stop()
		elif not life.offers.is_empty():do_offer(0)
		return true
	var from=0 if at_ready() else 1
	for i in mini(3,life.offers.size()-from):
		if side_button(i).grow(4).has_point(p):
			do_offer(i+from)
			return true
	return false

func do_offer(i:int):
	var o=life.offers[i]
	if o.do=="look":open_list(o.arg,o.name)
	elif o.do=="talk":
		life.stop()
		open="talk"
		talk.begin(o.arg)
	else:life.start(o.do,o.arg,o.text)

func tap(p:Vector2):
	if cards.on():
		cards.tap(p)
		return
	var box=panel()
	if Rect2(box.end.x-52,box.position.y,52,40).has_point(p):
		close()
		return
	if open=="list" and not list.is_empty() and Rect2(box.end.x-196,box.position.y,140,40).has_point(p):
		for i in list.duplicate():
			if not life.take_from(list,i):break
		if list.is_empty() and holds<0.:close()
		return
	if p.y<box.position.y+42:return
	var y=box.position.y+44-scroll
	for l in lines():
		var tapped=Rect2(box.position.x,y,box.size.x,l.h+(44 if l.has("buttons") and is_same(chosen,l.item) else 0)).has_point(p)
		if l.has("care") and tapped:
			for k in l.care.size():
				if Rect2(box.position.x+14+k*134,y+2,126,38).has_point(p):
					close()
					life.start(l.care[k][1])
			return
		if l.has("buttons"):
			if is_same(chosen,l.item):
				for k in l.buttons.size():
					if Rect2(box.position.x+48+k*122,y+38,114,36).has_point(p):
						var b=l.buttons[k]
						chosen=null
						life.start(b[1],b[2],b[0])
						return
				if tapped:
					chosen=null
					return
				y+=44
			elif tapped:
				chosen=l.item
				return
		elif tapped and l.get("tap")!=null:
			if l.tap[0]=="take":
				life.take_from(list,l.tap[1])
				if list.is_empty() and holds<0.:close()
			elif l.tap[0]=="put":
				if l.tap[1].id=="log" and Items.count(list,"log")+l.tap[1].n>holds_logs:life.say("Tomruk buna sığmaz: kamyonet gerek" if holds_logs==0 else "%d tomruktan çoğu sığmaz"%holds_logs)
				else:life.put_into(list,l.tap[1],holds)
			else:
				close()
				life.start(l.tap[1],l.tap[2],l.text)
			return
		y+=l.h

# --- Drawing ----------------------------------------------------------------------------

func draw():
	if life.over!="":
		draw_end()
		return
	if life.body.asleep:
		draw_sleep()
		return
	draw_fear()
	draw_gaze()
	draw_signs()
	life.folk.bubbles(hud)
	draw_notes()
	life.lesson.draw()
	if not life.home.is_empty():
		tip_line({"house":"İçeridesin, rüzgâr girmiyor","car":"Arabadasın, rüzgâr girmiyor","van":"Minibüsün arkasındasın, uzanabilirsin","tent":"Çadırdasın","lean":"Barınaktasın, çatının %%%d'i kapalı"%roundi(life.roof().get("cover",0.)*100.),"tower":"Kuledesin, uzaklar görünüyor","hut":"Kulübedesin, pencereden çevreyi görüyorsun"}[life.home.kind],hud.TEAL)
	else:
		var goal=life.goal()
		var walls=life.builds.room_at(life.here())
		if life.builds.placing!="":goal=life.builds.why_not(life.builds.spot,life.builds.placing)
		if life.builds.placing!="" and goal=="":goal="Duvara dön: eşya önünde belirir" if life.house.inside else "Yürü ve dön: yapı önünde belirir"
		elif life.swimming:goal="Yüzüyorsun, su %d°"%roundi(life.water_warmth())
		elif life.wet_to>.3:goal="Suyun içindesin, su %d°"%roundi(life.water_warmth())
		elif not walls.is_empty() and walls.roofed>.5:goal="Evindesin, içerisi %d°"%roundi(life.around().air)
		if life.undead.after>0:
			goal="Peşinde %d zombi var"%life.undead.after
			if life.undead.holding>0:goal="Tutuldun! İT düğmesine bas"
		if goal!="":
			tip_line(goal,RED if life.undead.after>0 else hud.GOLD)
	if open!="":
		draw_panel()
		return
	# How full the bag is stands around it.
	var share=0. if life.creative.light() else clampf(Items.stowed(life.bag)/life.room(),0.,1.)
	hud.small(bag_button().get_center(),"ÇANTA",func(c):cards.picture("bag",c,25.))
	if share>.01:hud.pen.arc(bag_button().get_center(),20.,-PI*.5,-PI*.5+TAU*share,40,RED if share>.99 else (AMBER if share>.8 else hud.TEAL),2.4,true)
	hud.small(make_button().get_center(),"YAP",func(c):cards.picture("stone_hammer",c,25.))
	if not arms().is_empty():
		var held=life.hunt.arm
		hud.small(arm_button().get_center(),arm_name(),func(c):cards.picture(held if held!="" else arms()[0],c,25.,1. if held!="" else .5),Color(hud.GOLD,.9) if held!="" else hud.RIM)
	draw_low()
	var at=main_button()
	if not life.doing.is_empty() or life.resting:
		hud.disc(at,46,Color(.03,.085,.115,.78))
		if life.resting:hud.label(at+Vector2(0,-3),"DİNLENİYOR",11,hud.TEAL,true)
		else:
			hud.pen.arc(at,43,-PI*.5,-PI*.5+TAU*(1.-life.doing.left/life.doing.secs),48,hud.GOLD,5.,true)
			hud.label(at+Vector2(0,-3),life.doing.text,hud.fit(life.doing.text,11,76),hud.GOLD,true)
		if life.doing.has("job"):hud.label(at+Vector2(0,-19),life.game.climate.clock(),11,hud.WHITE,true)
		hud.label(at+Vector2(0,15),"BIRAK" if not life.resting else "KALK",13,hud.WHITE,true)
		if life.works.again>0:hud.label(at+Vector2(0,30),"%d tane daha"%life.works.again,9,hud.TEAL,true)
		return
	draw_shove()
	var from=0 if at_ready() else 1
	if from==0:draw_arms(at)
	elif not life.offers.is_empty():
		var o=life.offers[0]
		var with=WITH.get(o.do,"")
		hud.act(at,o.text,o.name,(func(c):cards.picture(with,c,26.)) if with!="" else null)
	for i in mini(3,life.offers.size()-from):
		var r=side_button(i)
		var s=life.offers[i+from]
		hud.glass(r,20)
		var with=WITH.get(s.do,"")
		if with!="":cards.picture(with,r.position+Vector2(22,20),22.)
		var x=r.get_center().x+(14. if with!="" else 0.)
		hud.label(Vector2(x,r.get_center().y+(-2. if s.name!="" else 5.)),s.text,hud.fit(s.text,12,84),hud.TEAL,true)
		hud.label(Vector2(x,r.get_center().y+12.),s.name,hud.fit(s.name,10,84),hud.WHITE,true)

# What a piece of work is done with, for its button.
const WITH:={"rope_tie":"lasso","rope_off":"lasso","rope_keep":"lasso","hitch":"tow_rope","unhitch":"tow_rope","fell":"stone_axe","limb":"stone_axe","grub":"stone_axe","fire":"matches","relight":"matches","feed":"log","haul":"log","pick":"stick","strip":"stick","drink":"clean_water","fill":"clean_water","water":"clean_water",
	"sleep":"@tired","couch":"@tired","bunk":"@tired","rest":"@hot","cast":"rod","search":"bag","frisk":"bag","rummage":"bag","boot":"bag","store":"bag","skin":"stone_knife","slay":"stone_knife","shear":"stone_knife","dig":"stone_hoe","weed":"stone_hoe","reap":"stone_hoe","quarry":"stone","build":"log","wreck":"grinder","door":"#door","charge":"coal","uncharge":"leather","rake":"ash","unmake":"stone_hammer"}

# One line under the plate: what to do next, or where he is.
func tip_line(text:String,col:Color):
	if not hud.looks.advice(text,col==RED or life.builds.placing!="" or life.swimming):return
	var w=hud.font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,11).x
	var r=Rect2(72. if hud.chart.RADIUS<=0. else hud.chart.AT.x+hud.chart.RADIUS+8.,68,w+34,23)
	hud.glass(r,11)
	var c=r.position+Vector2(13,11.5)
	hud.pen.face(PackedVector2Array([c+Vector2(-4,0),c+Vector2(0,-4),c+Vector2(4,0),c+Vector2(0,4)]),col)
	hud.label(r.position+Vector2(24,16),text,11,hud.WHITE if col!=RED else RED)

# The big button with a weapon or the rod in hand, and what goes with it.
func draw_arms(at:Vector2):
	var a=life.angling
	if a.stage!="":
		var hot=a.stage=="bite"
		big(at,RED if hot and fposmod(a.clock,.3)<.15 else hud.GOLD,hot or a.stage=="fight")
		var text={"cast":"...","wait":"TOPLA","bite":"ÇEK!","fight":"SAR"}[a.stage]
		hud.label(at+Vector2(0,4),text,17,hud.INK if a.stage in ["bite","fight"] else hud.WHITE,true)
		if a.stage=="wait":hud.label(at+Vector2(0,21),life.game.climate.clock(),10,hud.TEAL,true)
		if a.stage!="fight":return
		hud.label(at+Vector2(0,21),"basılı tut",10,hud.INK,true)
		var x=hud.size.x*.5-120
		var y=hud.size.y-112.
		hud.box(Rect2(x-12,y-20,264,58),hud.DARK,12)
		for q in [["MİSİNA",clampf(a.strain,0.,1.),RED if a.strain>.78 else (hud.GOLD if a.strain>.55 else hud.TEAL)],["UZAKLIK",clampf(a.out/1.24,0.,1.),Color("6fb7c9")]]:
			hud.label(Vector2(x,y),q[0],10,FADED)
			hud.draw_rect(Rect2(x+62,y-9,178,9),Color(1.,1.,1.,.14))
			hud.draw_rect(Rect2(x+62,y-9,178*q[1],9),q[2])
			y+=22.
		return
	var h=life.hunt
	var f=life.fight
	if aims():draw_aim()
	if f.HAND.has(h.arm) or h.arm=="":
		big(at,hud.GOLD,not f.blow.is_empty())
		hud.label(at+Vector2(0,6),"SESSİZ" if f.mark() else ("VUR" if h.arm!="" else "YUMRUK"),14 if f.mark() or h.arm=="" else 18,hud.INK if not f.blow.is_empty() else hud.GOLD,true)
		draw_breath(at)
		return
	var full=h.pull>=.999
	if f.GUN.has(h.arm):
		big(at,hud.GOLD,h.aiming)
		var ink=hud.INK if h.aiming else hud.GOLD
		hud.label(at+Vector2(0,3),"TUTUK" if life.find(h.arm).has("jam") else "DOLUYOR" if f.filling>0. else ("BIRAK" if h.aiming else "NİŞAN"),13 if f.filling>0. else 15,ink,true)
		var left=f.loaded(h.arm)
		hud.label(at+Vector2(0,20),"%d / %d"%[left,f.rounds(h.arm)],11,ink if h.aiming else (RED if left==0 else hud.WHITE),true)
		if h.aiming:aim_line(at,h)
		return
	if h.arm=="lasso":
		var on=life.lasso.busy()
		var lit=h.aiming or on and life.lasso.hauling
		var ink=hud.INK if lit else hud.GOLD
		big(at,hud.GOLD,lit)
		hud.label(at+Vector2(0,3),"ÇEK" if on else ("TOPLA" if life.lasso.out() else ("FIRLAT" if h.aiming and h.pull>.3 else "ÇEVİR")),15,ink,true)
		hud.label(at+Vector2(0,20),"basılı tut",10,ink if lit else hud.WHITE,true)
		if on:
			draw_breath(at)
			var g=life.lasso.got
			if g.get("what","")=="beast" and g.left>0.:hud.pen.arc(at,49.,-PI*.5,-PI*.5+TAU*g.left,40,hud.TEAL,3.,true)
		elif h.aiming:aim_line(at,h)
		return
	big(at,hud.GOLD,h.aiming)
	var n=Items.count(life.bag,"fletched")+Items.count(life.bag,"arrow") if h.arm=="bow" else -1
	var ink=hud.INK if h.aiming else hud.GOLD
	hud.label(at+Vector2(0,3),("BIRAK" if h.pull>.3 else "GER") if h.aiming and h.arm=="bow" else ("FIRLAT" if h.aiming and h.pull>.3 else ("NİŞAN" if h.arm=="bow" else "SAPLA")),15,ink,true)
	hud.label(at+Vector2(0,20),"%d ok"%n if n>=0 else ("basılı tut: fırlat" if not h.aiming else ""),10,ink if h.aiming else (RED if n==0 else hud.WHITE),true)
	if h.aiming:aim_line(at,h)

# A body no taller than a thumb: gold is what he means to hit, red what he last hit.
const SHAPE:=[[[0],Vector2(0,-25),Vector2(0,-23),4.6],[[1],Vector2(0,-19),Vector2(0,-17),2.],[[2],Vector2(-3,-13),Vector2(3,-13),3.6],[[2],Vector2(0,-12),Vector2(0,-1),5.],
	[[3],Vector2(-9,-13),Vector2(-10.5,-3),2.2],[[5],Vector2(-11,1),Vector2(-11,2.5),2.2],[[4],Vector2(9,-13),Vector2(10.5,-3),2.2],[[6],Vector2(11,1),Vector2(11,2.5),2.2],
	[[7],Vector2(-3.4,5),Vector2(-4.4,20),2.7],[[9],Vector2(-5.4,25),Vector2(-6.4,25),2.],[[8],Vector2(3.4,5),Vector2(4.4,20),2.7],[[10],Vector2(5.4,25),Vector2(6.4,25),2.]]
func draw_aim():
	var r=aim_button()
	var f=life.fight
	hud.glass(r,16)
	var c=r.get_center()+Vector2(0,-3)
	var meant=f.Parts.AIMS[f.aim_]
	for s in SHAPE:
		var col=Color(hud.WHITE,.34)
		if s[0][0] in meant:col=hud.GOLD
		if f.told_part[1]>0. and f.told_part[0]==s[0][0]:col=col.lerp(RED,minf(1.,f.told_part[1]*2.5))
		hud.pen.line(c+s[1],c+s[2]+Vector2(0,.01),col,s[3]*2.,true)
		for q in [s[1],s[2]]:hud.pen.circle(c+q,s[3],col,true,-1,true)
	if hud.looks.names():hud.word(Vector2(c.x,r.end.y+10),f.AIM_WORDS[f.aim_],9,hud.WHITE,true)
	var h=life.hunt
	var gun=f.GUN.has(h.arm) or h.ARMS.has(h.arm)
	if gun and not h.aiming or not gun and f.aim_==0:return
	# Four corners about it, on the one that is meant.
	var p=life.here()
	var z=life.undead.before(p,h.way,h.far(),.2) if gun else life.undead.before(p,life.game.walker.hero.aim,f.blow_of(h.arm if h.arm!="" else "fist","jab").reach+.5,2.2)
	if z==null:return
	var at=hud.spot(life.undead.mark_on(z,f.aim_,life.L.xyz(p,1.3)))
	var wide=[11.,7.,7.,8.][f.aim_]*(1.35-.35*(h.pull if gun else 1.))
	var col=Color(hud.TEAL if gun and h.pull>=.999 else hud.WHITE,.95)
	for k in 4:
		var s=Vector2(1. if k in [0,1] else -1.,1. if k in [0,3] else -1.)
		var q=at+s*wide
		hud.pen.line(q,q-Vector2(s.x*4.5,0),col,1.7,true)
		hud.pen.line(q,q-Vector2(0,s.y*4.5),col,1.7,true)

# How much breath is left for the next blow.
func draw_breath(at:Vector2):
	var k=clampf(life.body.breath,0.,1.)
	hud.pen.arc(at,53,-PI*.5,-PI*.5+TAU*k,48,RED if k<.3 else hud.TEAL,4.,true)

# The switch of a burning torch.
func draw_flame(c:Vector2):
	var on=life.flare>0.
	hud.disc(c,18,Color(.3,.21,.06,.8) if on else hud.GLASS,Color(hud.GOLD,.9) if on else hud.RIM,2 if on else 1)
	hud.pen.line(c+Vector2(0,11),c+Vector2(0,1),Color("a5743f"),3.4,true)
	hud.pen.face(PackedVector2Array([c+Vector2(-5,0),c+Vector2(-3,-6),c+Vector2(0,-12),c+Vector2(3.5,-6),c+Vector2(5,0),c+Vector2(0,4)]),hud.GOLD if on else hud.DIM)
	if on:hud.word(c+Vector2(0,30),"%d dk"%ceili(life.flare*60.),10,hud.GOLD,true)

func big(at:Vector2,col:Color,down:bool):
	hud.disc(at,46,Color(col,.92) if down else Color(.03,.085,.115,.78),Color(col,.9),2)

# The eye of whoever might see him, open as far as he is found out.
func draw_low():
	var c=low_button().get_center()
	var k=life.undead.alert()
	var col=RED if k>=1. else (AMBER if k>.02 else (hud.TEAL if life.low else hud.WHITE))
	hud.small(c,"KALK" if life.low else "ÇÖMEL",func(at):eye(at,k,col),Color(col,.9) if life.low or k>.02 else hud.RIM)
	if k>.02 and k<1.:hud.pen.arc(c,20.,-PI*.5,-PI*.5+TAU*k,40,AMBER,2.4,true)
	# Over the heads of those that begin to wonder.
	for z in life.undead.list:
		if z.heat>0. or z.wary<.04:continue
		hud.tied=true
		var at=hud.spot(Vector3(z.p.x,z.y+2.15,z.p.y))
		hud.pen.circle(at,7.,Color(.03,.085,.115,.72),true,-1,true)
		hud.pen.arc(at,6.,-PI*.5,-PI*.5+TAU*z.wary,20,AMBER,2.4,true)

func eye(c:Vector2,open_:float,col:Color):
	var lid=lerpf(1.6,6.5,open_)
	var top=PackedVector2Array()
	var low_=PackedVector2Array()
	for i in 9:
		var x=-10.+i*2.5
		var y=lid*(1.-x*x/100.)
		top.append(c+Vector2(x,-y))
		low_.append(c+Vector2(x,y))
	hud.pen.path(top,col,1.8,true)
	hud.pen.path(low_,col,1.8,true)
	if open_>.02:hud.pen.circle(c,lerpf(1.4,3.4,open_),col,true,-1,true)
	else:
		for x in [-6.,0.,6.]:hud.pen.line(c+Vector2(x*.8,2),c+Vector2(x,6),col,1.6,true)

func draw_shove():
	var what=life.fight.close()
	if what=="":return
	var at=shove_at()
	var on=life.undead.holding>0
	hud.disc(at,32,RED if on and fposmod(life.undead.clock,.4)<.2 else hud.GLASS,Color(hud.GOLD,.9),2)
	hud.label(at+Vector2(0,5),"İT" if what=="push" else "EZ",16,hud.WHITE if on else hud.GOLD,true)

func aim_line(at:Vector2,h):
	var full=h.pull>=.999
	hud.pen.arc(at,53,-PI*.5,-PI*.5+TAU*h.pull,48,hud.TEAL if full else hud.WHITE,5.,true)
	# Dots over the ground where it will go.
	var c=life.game.camera
	var p=life.here()
	var far=h.far()*lerpf(.35,1.,h.pull)
	var k=2.
	while k<far:
		var q=p+h.way*k
		hud.tied=true
		hud.pen.circle(hud.spot(life.L.xyz(q,.5)),2.6 if full else 2.,Color(hud.TEAL if full else hud.WHITE,.85*(1.-.6*k/far)),true,-1,true)
		k+=1.5

# At the wheel: how the body does, what happens, and the instruments.
func draw_ride():
	var all=signs()
	for i in mini(6,all.size()):draw_sign(all[i],Rect2(hud.size.x-268-39*i,22,35,35))
	draw_notes()

func draw_notes():
	var y=hud.size.y-(26 if hud.mode!="drive" else 116)-(life.notes.size()-1)*24
	var x=hud.size.x*.5-(60. if open=="" else (243. if open in ["radio","page"] else (214. if cards.on() or open=="talk" else 143.)))
	for n in life.notes:
		var a=minf(1.,n[1]*2.)
		var w=hud.font.get_string_size(n[0],HORIZONTAL_ALIGNMENT_LEFT,-1,13).x
		# Beside an open page, not under it.
		if open!="" and cards.on():x=minf(x,cards.box().position.x-w*.5-18.)
		hud.box(Rect2(x-w*.5-12,y-15,w+24,22),Color(.035,.09,.12,snappedf(.72*a,.1)),11)
		hud.label(Vector2(x,y),n[0],13,Color(hud.WHITE,a),true)
		y+=24

func level_colour(level:int)->Color:
	return [hud.TEAL,Color("d9c06a"),AMBER,Color("e8743a"),RED][level]

# The edges close in with the beat of his heart.
func draw_fear():
	var k=life.mind.panic
	if k<.4:return
	var pulse=.75+.25*cos(TAU*clampf(life.mind.beat*(84.+66.*k)/60.,0.,1.))
	var dark=Color(.16,.02,.03,.62*smoothstep(.4,1.,k)*pulse)
	var none=Color(dark,0.)
	var w=hud.whole().size.x
	var h=hud.whole().size.y
	var d=Vector2(w*.2,h*.26)*(.7+.5*k)
	var z=hud.whole().position
	var o=[z,z+Vector2(w,0),z+Vector2(w,h),z+Vector2(0,h)]
	var i=[z+d,z+Vector2(w-d.x,d.y),z+Vector2(w-d.x,h-d.y),z+Vector2(d.x,h-d.y)]
	for n in 4:hud.draw_polygon(PackedVector2Array([o[n],o[(n+1)%4],i[(n+1)%4],i[n]]),PackedColorArray([dark,dark,none,none]))

# What the binoculars show, and marks at the corners of the picture.
func draw_gaze():
	var k=life.kit.gaze
	if k<.05:return
	var c=hud.size*.5
	var col=Color(hud.WHITE,.75*k)
	for x in [-1.,1.]:
		for y in [-1.,1.]:
			var q=c+Vector2(150.*x,104.*y)
			hud.pen.line(q,q-Vector2(26.*x,0),col,2.)
			hud.pen.line(q,q-Vector2(0,20.*y),col,2.)
	hud.pen.line(c-Vector2(9,0),c+Vector2(9,0),col,1.4)
	hud.pen.line(c-Vector2(0,9),c+Vector2(0,9),col,1.4)
	var w=hud.font.get_string_size(life.kit.heard,HORIZONTAL_ALIGNMENT_LEFT,-1,13).x
	hud.box(Rect2(c.x-w*.5-12,c.y+110,w+24,22),Color(.035,.09,.12,.72*k),11)
	hud.label(Vector2(c.x,c.y+125),life.kit.heard,13,Color(hud.WHITE,k),true)

func draw_signs():
	var all=signs()
	for i in mini(7,all.size()):draw_sign(all[i],sign_at(i))

# The ring around it closes as the trouble grows; a bad one throbs.
func draw_sign(t:Dictionary,r:Rect2):
	var col=level_colour(t.level)
	var c=r.get_center()
	hud.disc(c,18,Color(.45,.1,.06,.8) if t.level>=3 and fposmod(life.game.weather.clock,.9)<.45 else hud.GLASS)
	hud.pen.arc(c,18.,-PI*.5,-PI*.5+TAU*clampf(t.level/4.,.05,1.),32,col,2.4,true)
	icon(t.id,c+Vector2(0,1),col)

# Signs of trouble, about 20 px across.
func icon(id:String,c:Vector2,col:Color):
	c.y-=1
	match id:
		"blood","wet":
			for q in ([Vector2.ZERO] if id=="blood" else [Vector2(-5,-2),Vector2(5,-2),Vector2(0,5)]):
				var s=1.25 if id=="blood" else .7
				hud.pen.circle(c+q+Vector2(0,3)*s,5*s,col,true,-1,true)
				hud.pen.face(PackedVector2Array([c+q+Vector2(-4.6,1.4)*s,c+q+Vector2(0,-8)*s,c+q+Vector2(4.6,1.4)*s]),col)
		"cold":
			for k in 3:
				var d=Vector2.from_angle(k*PI/3.+PI*.5)*10.
				hud.pen.line(c-d,c+d,col,2.,true)
				for s in [-1.,1.]:
					var tip=c+d*s*.62
					hud.pen.line(tip,tip+(d*s).rotated(.8)*.36,col,1.6,true)
					hud.pen.line(tip,tip+(d*s).rotated(-.8)*.36,col,1.6,true)
		"hot":
			hud.pen.circle(c,5,col,true,-1,true)
			for k in 8:
				var d=Vector2.from_angle(k*PI/4.)
				hud.pen.line(c+d*7.5,c+d*11,col,2.,true)
		"thirst":
			hud.pen.path(PackedVector2Array([c+Vector2(-6,-8),c+Vector2(-4.5,8),c+Vector2(4.5,8),c+Vector2(6,-8)]),col,2.,true)
			hud.draw_rect(Rect2(c.x-4.4,c.y+3,8.8,4),col)
		"hunger":
			hud.pen.line(c+Vector2(-5,-9),c+Vector2(-5,9),col,2.,true)
			for x in [-8,-2]:hud.pen.line(c+Vector2(x,-9),c+Vector2(x,-3),col,1.6,true)
			hud.pen.line(c+Vector2(-8,-3),c+Vector2(-2,-3),col,1.6,true)
			hud.pen.line(c+Vector2(6,-9),c+Vector2(6,9),col,2.,true)
			hud.pen.face(PackedVector2Array([c+Vector2(6,-9),c+Vector2(9,-4),c+Vector2(8.5,1),c+Vector2(6,1)]),col)
		"protein":
			hud.pen.line(c+Vector2(-9,8),c+Vector2(1,-1),col,3.,true)
			hud.pen.circle(c+Vector2(4,-4),6.5,col,true,-1,true)
			hud.pen.circle(c+Vector2(-9,8),2.6,col,true,-1,true)
		"vitamin":
			hud.pen.circle(c+Vector2(0,3),7.,col,true,-1,true)
			hud.pen.line(c+Vector2(0,-3),c+Vector2(1,-9),col,1.8,true)
			hud.pen.face(PackedVector2Array([c+Vector2(1,-6),c+Vector2(5,-11),c+Vector2(10,-9),c+Vector2(6,-5)]),col)
		"thin","stout":
			var w=3. if id=="thin" else 8.
			hud.pen.circle(c+Vector2(0,-8),3.4,col,true,-1,true)
			hud.pen.face(PackedVector2Array([c+Vector2(-w*.7,-3),c+Vector2(w*.7,-3),c+Vector2(w,4),c+Vector2(w*.6,11),c+Vector2(-w*.6,11),c+Vector2(-w,4)]),col)
		"tired":
			for q in [[Vector2(-3,2),6.],[Vector2(6,-6),4.]]:
				var o=c+q[0]
				var s=q[1]
				hud.pen.path(PackedVector2Array([o+Vector2(-s,-s),o+Vector2(s,-s),o+Vector2(-s,s),o+Vector2(s,s)]),col,2.,true)
		"flu":
			hud.pen.circle(c+Vector2(-4,6),4.5,col,true,-1,true)
			hud.pen.line(c+Vector2(-4,5),c+Vector2(5,-9),col,4.,true)
			for k in 3:hud.pen.line(c+Vector2(4+k*-2.6,-1+k*3.6),c+Vector2(8+k*-2.6,2+k*3.6),col,1.4,true)
		"lungs":
			hud.pen.line(c+Vector2(0,-10),c+Vector2(0,-2),col,2.,true)
			for s in [-1.,1.]:
				hud.pen.face(PackedVector2Array([c+Vector2(1.6*s,-3),c+Vector2(6*s,-6),c+Vector2(9*s,3),c+Vector2(8*s,9),c+Vector2(2*s,6)]),col)
		"poison":
			hud.pen.circle(c+Vector2(0,-2),7.5,col,true,-1,true)
			hud.draw_rect(Rect2(c.x-4,c.y+4,8,5),col)
			for s in [-1.,1.]:hud.pen.circle(c+Vector2(3*s,-2),2.2,hud.INK,true,-1,true)
		"pus","wound":
			hud.pen.move(c,-.7)
			hud.draw_rect(Rect2(-11,-4.5,22,9),col)
			hud.draw_rect(Rect2(-3.5,-4.5,7,9),hud.INK)
			hud.pen.move(Vector2.ZERO)
			if id=="pus":hud.pen.circle(c+Vector2(7,-7),3,RED,true,-1,true)
		"panic":
			hud.pen.face(PackedVector2Array([c+Vector2(-3,-10),c+Vector2(3,-10),c+Vector2(1.6,3),c+Vector2(-1.6,3)]),col)
			hud.pen.circle(c+Vector2(0,8),2.6,col,true,-1,true)
			for s in [-1.,1.]:hud.pen.line(c+Vector2(7*s,-6),c+Vector2(9*s,2),col,1.8,true)
		"stress":
			hud.pen.path(PackedVector2Array([c+Vector2(-11,1),c+Vector2(-7,1),c+Vector2(-4,-8),c+Vector2(0,8),c+Vector2(3,-5),c+Vector2(5,1),c+Vector2(11,1)]),col,2.,true)
		"bored":
			hud.pen.arc(c,9,0,TAU,28,col,2.,true)
			hud.pen.line(c,c+Vector2(0,-6),col,2.,true)
			hud.pen.line(c,c+Vector2(4.5,2),col,2.,true)
		"sad":
			hud.pen.arc(c,9,0,TAU,28,col,2.,true)
			for s in [-1.,1.]:hud.pen.circle(c+Vector2(3.4*s,-2),1.5,col,true,-1,true)
			hud.pen.arc(c+Vector2(0,7),4.4,PI*1.15,PI*1.85,12,col,1.8,true)
		"health":
			for s in [-1.,1.]:hud.pen.circle(c+Vector2(4*s,-3),4.6,col,true,-1,true)
			hud.pen.face(PackedVector2Array([c+Vector2(-8.4,-1),c+Vector2(8.4,-1),c+Vector2(0,9)]),col)

# What kind of thing it is, 24 px.
func thing(i:Dictionary,c:Vector2):
	if Icons.draw(hud,i,c):return
	var d=Items.DEF.get(i.id,{})
	var ink=Color(1.,1.,1.,.85)
	if d.has("slot"):
		var col=Color(i.get("tint",d.col)).lightened(.08)
		match d.slot:
			"top","coat":
				hud.pen.face(PackedVector2Array([c+Vector2(-5,-8),c+Vector2(5,-8),c+Vector2(11,-3),c+Vector2(8,1),c+Vector2(6,-1),c+Vector2(6,9),c+Vector2(-6,9),c+Vector2(-6,-1),c+Vector2(-8,1),c+Vector2(-11,-3)]),col)
				match d.cut:
					"blazer","coat","lab":
						if d.cut!="blazer":hud.pen.face(PackedVector2Array([c+Vector2(-6,7),c+Vector2(6,7),c+Vector2(7.5,12),c+Vector2(-7.5,12)]),col)
						hud.pen.face(PackedVector2Array([c+Vector2(-3.4,-8),c+Vector2(3.4,-8),c+Vector2(0,1)]),Color("d9d4c6") if d.cut!="lab" else Color("7f94a8"))
						hud.pen.line(c+Vector2(0,1),c+Vector2(0,11 if d.cut!="blazer" else 9),col.darkened(.4),1.6)
					"hivis":
						for s in [-3.6,3.6]:hud.pen.line(c+Vector2(s,-8),c+Vector2(s,9),Color("e9e6cf"),1.8)
						hud.pen.line(c+Vector2(-6,4),c+Vector2(6,4),Color("e9e6cf"),1.8)
					"apron":
						hud.pen.line(c+Vector2(-6,1),c+Vector2(6,1),col.darkened(.35),1.4)
						hud.box(Rect2(c+Vector2(-3.4,3),Vector2(6.8,4)),col.darkened(.15),1)
					"hoodie":
						hud.pen.circle(c+Vector2(0,-7),4.2,col.darkened(.25),true,-1,true)
						hud.box(Rect2(c+Vector2(-4,3),Vector2(8,4)),col.darkened(.2),1)
					_:if d.slot=="coat":hud.pen.line(c+Vector2(0,-8),c+Vector2(0,9),col.darkened(.4),1.6)
			"legs" when d.cut=="skirt":
				hud.pen.face(PackedVector2Array([c+Vector2(-5,-8),c+Vector2(5,-8),c+Vector2(9.5,8),c+Vector2(-9.5,8)]),col)
				for s in [-3.,0.,3.]:hud.pen.line(c+Vector2(s*.6,-5),c+Vector2(s*1.7,8),col.darkened(.25),1.2)
			"legs":hud.pen.face(PackedVector2Array([c+Vector2(-6,-9),c+Vector2(6,-9),c+Vector2(7,9),c+Vector2(1.6,9),c+Vector2(0,-1),c+Vector2(-1.6,9),c+Vector2(-7,9)]),col)
			"feet":
				hud.pen.face(PackedVector2Array([c+Vector2(-7,-7),c+Vector2(-1,-7),c+Vector2(0,0),c+Vector2(8,3),c+Vector2(8,7),c+Vector2(-7,7)]),col)
			"back":
				hud.box(Rect2(c-Vector2(7,8),Vector2(14,17)),col,4)
				hud.pen.line(c+Vector2(-5,-1),c+Vector2(5,-1),col.darkened(.4),1.6)
			"hat" when d.cut=="kerchief":
				hud.pen.face(PackedVector2Array([c+Vector2(-9,-6),c+Vector2(9,-6),c+Vector2(0,9)]),col)
				for s in [Vector2(-3,-3),Vector2(3,-3),Vector2(0,2)]:hud.pen.circle(c+s,1.2,col.lightened(.45),true,-1,true)
			"hat" when d.cut in ["hard","flat"]:
				hud.pen.face(PackedVector2Array([c+Vector2(-8,3),c+Vector2(-7,-3),c+Vector2(-3,-7),c+Vector2(3,-7),c+Vector2(7,-3),c+Vector2(8,3)]) if d.cut=="hard" else PackedVector2Array([c+Vector2(-8,3),c+Vector2(-7,-1),c+Vector2(0,-4),c+Vector2(8,0),c+Vector2(8,3)]),col)
				hud.pen.line(c+Vector2(-9 if d.cut=="hard" else -3,4),c+Vector2(11,4),col.darkened(.25),2.4)
			_:
				hud.pen.circle(c+Vector2(0,1),7,col,true,-1,true)
				hud.pen.line(c+Vector2(-8,4),c+Vector2(8,4),col.darkened(.35),2.)
		return
	if d.has("holds") or i.has("full") or d.has("empties"):
		var full=i.get("full",0.)
		var col=Color("6fb7c9") if i.id!="dirty_water" else Color("8f8a55")
		col=Color({"tea":"a4552a","broth":"c99a4e","milk":"efe8d8","yogurt":"f4f0e6","rosehip_tea":"b8432c","willow_tea":"9a7a3c","thyme_tea":"8a9a4a","linden_tea":"d9b45a"}.get(i.id,col))
		hud.draw_rect(Rect2(c.x-2,c.y-11,4,4),ink)
		hud.draw_rect(Rect2(c.x-5,c.y-7,10,17),Color(1.,1.,1.,.25))
		hud.draw_rect(Rect2(c.x-5,c.y+10-17*full,10,17*full),col)
	elif d.has("tin"):
		hud.draw_rect(Rect2(c.x-7,c.y-8,14,17),Color("b9c0c0"))
		hud.draw_rect(Rect2(c.x-7,c.y-4,14,9),Color("b8483c") if i.id=="beans" else Color("3d7fa8"))
	elif i.id in ["bandage","vitamins","antibiotic","painkiller","syrup","charcoal","cologne","calmer"]:
		hud.box(Rect2(c-Vector2(9,8),Vector2(18,16)),Color("eee7d6"),4)
		hud.draw_rect(Rect2(c.x-1.8,c.y-5,3.6,10),RED)
		hud.draw_rect(Rect2(c.x-5,c.y-1.8,10,3.6),RED)
	elif i.id=="battery":
		hud.box(Rect2(c-Vector2(10,5),Vector2(20,14)),Color("33424d"),3)
		hud.draw_rect(Rect2(c.x-10,c.y-6,20,3),Color("c9563f"))
		for s in [-6,3]:hud.draw_rect(Rect2(c.x+s,c.y-9,3,4),ink)
	elif i.id=="tyre":
		hud.pen.circle(c,8,Color("2b2a2e"),false,5.,true)
		hud.pen.circle(c,3.6,Color("a9a59d"),true,-1,true)
	elif i.id=="belt":
		hud.pen.arc(c+Vector2(-5,0),5,PI*.5,PI*1.5,12,Color("6f6a64"),2.6,true)
		hud.pen.arc(c+Vector2(5,0),5,-PI*.5,PI*.5,12,Color("6f6a64"),2.6,true)
		for s in [-5,5]:hud.pen.line(c+Vector2(-5,s),c+Vector2(5,s),Color("6f6a64"),2.6,true)
	elif i.id in ["oil","antifreeze","canister","water"]:
		var col=Color({"oil":"b98a3d","antifreeze":"4fae9a","canister":"b8483c","water":"6fb7c9"}[i.id])
		hud.box(Rect2(c-Vector2(7,6),Vector2(14,16)),col,3)
		hud.draw_rect(Rect2(c.x-6,c.y-10,5,4),ink)
		hud.pen.line(c+Vector2(1,-8),c+Vector2(7,-8),col,2.4)
	elif i.id=="lamp":
		hud.pen.circle(c+Vector2(-1,0),8,Color("a9b2b6"),true,-1,true)
		hud.pen.circle(c+Vector2(-1,0),5.4,Color("fff3cf"),true,-1,true)
	elif i.id in ["wrench","jack","pump"]:
		hud.pen.line(c+Vector2(-7,7),c+Vector2(4,-4),Color("a9b2b6"),4.,true)
		hud.pen.arc(c+Vector2(6,-6),4.4,-.2,4.9,12,Color("a9b2b6"),3.,true)
	elif i.id=="tow_rope":
		for k in 3:hud.pen.arc(c+Vector2(0,k*3-3),8.-k*.6,0,TAU,20,Color("c8b48a") if k%2==0 else Color("a08c62"),2.6,true)
		hud.pen.line(c+Vector2(5,6),c+Vector2(10,10),Color("a9b2b6"),2.6,true)
	elif i.id=="hose":
		for k in 2:hud.pen.arc(c+Vector2(0,k*3-1),7.5-k*2.,0,TAU,20,Color("4f8061"),2.4,true)
	elif i.id=="log":
		hud.pen.line(c+Vector2(-9,4),c+Vector2(7,-4),Color("6b4c33"),10.,true)
		hud.pen.circle(c+Vector2(7,-4),5.,Color("c79a63"),true,-1,true)
	elif i.id=="clay":
		hud.pen.circle(c+Vector2(-2,2),8.,Color("9a8462"),true,-1,true)
		hud.pen.circle(c+Vector2(5,4),5.,Color("8a7455"),true,-1,true)
	elif d.get("tool","")=="spade":
		hud.pen.line(c+Vector2(-7,-9),c+Vector2(2,2),Color("8a6238"),3.,true)
		hud.pen.face(PackedVector2Array([c+Vector2(0,3),c+Vector2(4,-1),c+Vector2(9,5),c+Vector2(9,10),c+Vector2(4,9)]),Color("9aa3a8"))
	elif i.id in ["stone","flint"]:
		hud.pen.face(PackedVector2Array([c+Vector2(-9,4),c+Vector2(-6,-5),c+Vector2(2,-8),c+Vector2(9,-1),c+Vector2(6,7),c+Vector2(-4,8)]),Color("9a988e") if i.id=="stone" else Color("52606b"))
		hud.pen.line(c+Vector2(-6,-5),c+Vector2(1,1),Color(1.,1.,1.,.3),1.6,true)
	elif d.get("tool","")=="axe":
		hud.pen.line(c+Vector2(-7,9),c+Vector2(4,-8),Color("8a6238"),3.,true)
		hud.pen.face(PackedVector2Array([c+Vector2(0,-9),c+Vector2(9,-7),c+Vector2(10,1),c+Vector2(3,-2)]),Color("6d7a85") if i.id in ["stone_axe","pitch_axe"] else Color("c3ccd0"))
	elif d.get("tool","")=="knife":
		hud.pen.line(c+Vector2(-8,8),c+Vector2(-2,2),Color("8a6238"),4.,true)
		hud.pen.face(PackedVector2Array([c+Vector2(-4,1),c+Vector2(7,-10),c+Vector2(8,-6),c+Vector2(0,4)]),Color("6d7a85") if i.id=="stone_knife" else Color("c3ccd0"))
	elif i.id=="fire_drill":
		hud.pen.arc(c+Vector2(-3,0),10,-1.1,1.1,12,Color("8a6238"),2.6,true)
		hud.pen.line(c+Vector2(1.5,-9),c+Vector2(1.5,9),Color("cdb877"),1.4,true)
		hud.pen.line(c+Vector2(-9,1),c+Vector2(6,-1),Color("6b4c33"),3.,true)
	elif i.id=="torch":
		hud.pen.line(c+Vector2(-6,10),c+Vector2(2,-2),Color("8a6238"),3.,true)
		hud.pen.face(PackedVector2Array([c+Vector2(-3,-1),c+Vector2(4,-12),c+Vector2(8,-2),c+Vector2(3,3)]),hud.GOLD)
	elif i.id in ["bough","grass","cord","cira"]:
		match i.id:
			"cord":
				for k in 3:hud.pen.arc(c+Vector2(0,k*3-3),7,0,TAU,18,Color("cdb877"),1.8,true)
			"cira":
				for k in 3:hud.pen.line(c+Vector2(-7+k*4,8),c+Vector2(-3+k*4,-8),Color("d08a3e"),2.6,true)
			_:
				var leaf=Color("4f8061") if i.id=="bough" else Color("d3c07c")
				hud.pen.line(c+Vector2(-6,9),c+Vector2(4,-9),leaf.darkened(.3),2.,true)
				for k in 3:
					var o=c+Vector2(-6,9).lerp(Vector2(4,-9),.25+.25*k)
					hud.pen.line(o,o+Vector2(-7,-4),leaf,2.2,true)
					hud.pen.line(o,o+Vector2(6,-1),leaf,2.2,true)
	elif i.id in ["meat","small_meat","salted_meat","cooked_meat","jerky"]:
		var col=Color({"meat":"b8433d","small_meat":"c06a5c","salted_meat":"b9736a","cooked_meat":"7d4a2c","jerky":"5a2f27"}[i.id])
		hud.pen.face(PackedVector2Array([c+Vector2(-9,-1),c+Vector2(-4,-8),c+Vector2(5,-7),c+Vector2(9,0),c+Vector2(5,7),c+Vector2(-6,7)]),col)
		hud.pen.circle(c+Vector2(3,-1),2.8,Color("e9dcc6"),true,-1,true)
	elif i.id in ["fish","cooked_fish","salted_fish","dried_fish"]:
		var col=Color({"fish":"8fa9b3","cooked_fish":"a0713f","salted_fish":"c4c6c0","dried_fish":"8a7350"}[i.id])
		hud.pen.face(PackedVector2Array([c+Vector2(-10,0),c+Vector2(-4,-5),c+Vector2(3,-4),c+Vector2(6,0),c+Vector2(3,4),c+Vector2(-4,5)]),col)
		hud.pen.face(PackedVector2Array([c+Vector2(5,0),c+Vector2(11,-5),c+Vector2(11,5)]),col)
		hud.pen.circle(c+Vector2(-6,-1),1.3,hud.INK,true,-1,true)
	elif i.id in ["bow","rod"]:
		if i.id=="bow":
			hud.pen.arc(c+Vector2(-7,0),12,-1.05,1.05,14,Color("8a6238"),2.8,true)
			hud.pen.line(c+Vector2(-1,-10.4),c+Vector2(-1,10.4),Color("d8d2bf"),1.2,true)
		else:
			hud.pen.line(c+Vector2(-9,9),c+Vector2(7,-10),Color("8a6238"),2.4,true)
			hud.pen.line(c+Vector2(7,-10),c+Vector2(8,6),Color("d8d2bf"),1.,true)
	elif i.id in ["arrow","fletched","spear"]:
		hud.pen.line(c+Vector2(-9,9),c+Vector2(6,-6),Color("a98a5a"),3. if i.id=="spear" else 1.8,true)
		hud.pen.face(PackedVector2Array([c+Vector2(4,-7),c+Vector2(10,-10),c+Vector2(7,-4)]),Color("52606b"))
		if i.id=="fletched":
			for k in 2:hud.pen.line(c+Vector2(-9+k*3,9-k*3),c+Vector2(-10+k*3,3-k*3),Color("e6ddca"),2.2,true)
	elif i.id in ["hide","pelt"]:
		hud.pen.face(PackedVector2Array([c+Vector2(-9,-8),c+Vector2(-3,-5),c+Vector2(3,-5),c+Vector2(9,-8),c+Vector2(6,0),c+Vector2(9,8),c+Vector2(0,5),c+Vector2(-9,8),c+Vector2(-6,0)]),Color("8d5f3c") if i.id=="hide" else Color("a89070"))
	elif i.id=="bone":
		hud.pen.line(c+Vector2(-6,5),c+Vector2(6,-5),Color("e3dcc8"),3.6,true)
		for q in [Vector2(-8,3),Vector2(-5,7),Vector2(8,-3),Vector2(5,-7)]:hud.pen.circle(c+q,2.8,Color("e3dcc8"),true,-1,true)
	elif i.id=="feather":
		hud.pen.face(PackedVector2Array([c+Vector2(-7,8),c+Vector2(-5,-2),c+Vector2(7,-10),c+Vector2(4,2)]),Color("cfc4ae"))
		hud.pen.line(c+Vector2(-9,10),c+Vector2(6,-9),Color("8a7a68"),1.4,true)
	elif i.id=="worm":
		hud.pen.path(PackedVector2Array([c+Vector2(-9,3),c+Vector2(-5,-3),c+Vector2(-1,2),c+Vector2(3,-3),c+Vector2(8,2)]),Color("c4837a"),3.,true)
	elif i.id=="book":
		var col=Color.from_hsv(fposmod(hash(i.about)*.618,1.),.45,.62)
		hud.box(Rect2(c-Vector2(8,9),Vector2(16,18)),col,3)
		hud.draw_rect(Rect2(c.x+5,c.y-7,2,14),Color("eee7d6"))
		hud.draw_rect(Rect2(c.x-5,c.y-4,7,2),Color(1.,1.,1.,.55))
	elif i.id=="bucket":
		hud.pen.face(PackedVector2Array([c+Vector2(-8,-6),c+Vector2(8,-6),c+Vector2(6,9),c+Vector2(-6,9)]),Color("8a6238"))
		hud.pen.arc(c+Vector2(0,-6),7.5,PI,TAU,12,ink,1.6,true)
		if i.get("water",0.)>.2:hud.draw_rect(Rect2(c.x-7,c.y-6,14,3),Color("6fb7c9"))
	elif i.id=="generator":
		hud.box(Rect2(c-Vector2(10,2),Vector2(20,11)),Color("5d646b"),2)
		hud.box(Rect2(c-Vector2(9,8),Vector2(18,7)),Color("b5392c"),2)
		hud.draw_rect(Rect2(c.x-11,c.y-10,22,20),ink,false,1.6)
	elif i.id=="coolbox":
		hud.box(Rect2(c-Vector2(7,10),Vector2(14,20)),Color("d8dad2"),2)
		hud.pen.line(c+Vector2(4,-6),c+Vector2(4,0),Color("7f878c"),2.)
	elif i.id=="heater":
		hud.box(Rect2(c-Vector2(10,6),Vector2(20,13)),Color("c9c3b2"),2)
		for k in 3:hud.pen.line(c+Vector2(-7,-3+k*4),c+Vector2(7,-3+k*4),Color("e8662a"),1.8)
	elif i.id=="radio":
		hud.box(Rect2(c-Vector2(6,6),Vector2(12,17)),Color("3d4a45"),2)
		hud.pen.line(c+Vector2(4,-6),c+Vector2(4,-13),ink,1.8)
		hud.draw_rect(Rect2(c.x-4,c.y-4,8,4),Color("9fd08a"))
		for k in 3:hud.pen.line(c+Vector2(-3,3+k*2.4),c+Vector2(3,3+k*2.4),Color("8b979c"),1.)
	elif i.id=="letter":
		hud.box(Rect2(c-Vector2(7,9),Vector2(14,18)),Color("e9e0c6"),1)
		for k in 4:hud.pen.line(c+Vector2(-4,-5+k*3.4),c+Vector2(4 if k<3 else 0,-5+k*3.4),Color("7a6f5a"),1.)
	elif i.id=="valve":
		hud.box(Rect2(c-Vector2(5,9),Vector2(10,14)),Color(.8,.9,.9,.55),4)
		hud.pen.line(c+Vector2(0,-5),c+Vector2(0,3),hud.GOLD,2.)
		hud.draw_rect(Rect2(c.x-5,c.y+5,10,4),Color("5a4636"))
	elif i.id=="bulb":
		hud.pen.circle(c+Vector2(0,-3),6.,Color("f2e3a2"),true,-1,true)
		hud.draw_rect(Rect2(c.x-3,c.y+3,6,6),Color("8a9096"))
	elif i.id=="wire":
		for k in 3:hud.pen.arc(c,4.+k*2.4,0,TAU,20,Color("d0682e"),1.8,true)
	elif i.id=="hen":
		hud.pen.circle(c+Vector2(1,3),7.,Color("a5683c"),true,-1,true)
		hud.pen.face(PackedVector2Array([c+Vector2(5,0),c+Vector2(11,-7),c+Vector2(8,4)]),Color("6d4026"))
		hud.pen.circle(c+Vector2(-5,-5),3.8,Color("b87a4a"),true,-1,true)
		hud.pen.circle(c+Vector2(-5,-9),1.9,Color("b8322a"),true,-1,true)
		hud.pen.face(PackedVector2Array([c+Vector2(-8,-6),c+Vector2(-12,-4),c+Vector2(-8,-3)]),Color("d9a63a"))
	elif i.id in ["egg","baked_egg"]:
		hud.pen.circle(c+Vector2(0,2),6.4,Color("efe0c8") if i.id=="egg" else Color("b98a5a"),true,-1,true)
		hud.pen.circle(c+Vector2(0,-2),5.,Color("efe0c8") if i.id=="egg" else Color("b98a5a"),true,-1,true)
	elif i.id=="wool":
		for q in [Vector2(-5,2),Vector2(4,3),Vector2(0,-4),Vector2(-1,5),Vector2(6,-2)]:hud.pen.circle(c+q,5.,Color("e6ddca"),true,-1,true)
		hud.pen.arc(c,5.5,.4,2.6,10,Color("b8ab90"),1.4,true)
	elif i.id=="seeds":
		hud.box(Rect2(c-Vector2(7,9),Vector2(14,18)),Color("e6dcc0"),2)
		hud.draw_rect(Rect2(c.x-7,c.y-9,14,5),Color("4f8061"))
		hud.pen.circle(c+Vector2(0,3),3.6,Color({"carrot":"e07b2c","cabbage":"8dbb6c","tomato":"d23a26","pumpkin":"e0862b"}.get(i.about,"d9b25a")),true,-1,true)
	elif i.id in ["wheat","flour","drybean","manure"]:
		hud.pen.face(PackedVector2Array([c+Vector2(-7,-5),c+Vector2(-3,-9),c+Vector2(3,-9),c+Vector2(7,-5),c+Vector2(8,9),c+Vector2(-8,9)]),Color({"wheat":"d9b25a","flour":"efe8d8","drybean":"b98a5a","manure":"5a4331"}[i.id]))
		hud.pen.line(c+Vector2(-5,-5),c+Vector2(5,-5),Color("8a6238"),2.)
	elif i.id in ["carrot","cabbage","onion","tomato","potato","baked_potato","pumpkin","baked_pumpkin"]:
		var col=Color({"carrot":"e07b2c","cabbage":"9cc47c","onion":"d9a860","tomato":"d23a26","potato":"b98f5c","baked_potato":"7d5432","pumpkin":"e0862b","baked_pumpkin":"a85f22"}[i.id])
		if i.id=="carrot":
			hud.pen.face(PackedVector2Array([c+Vector2(1,-7),c+Vector2(7,-1),c+Vector2(-8,9)]),col)
			for k in 3:hud.pen.line(c+Vector2(4,-4),c+Vector2(4+k*3,-11+k*2),Color("5f9a3f"),1.8,true)
		else:
			hud.pen.circle(c+Vector2(0,1),8. if i.id!="tomato" else 7.,col,true,-1,true)
			hud.pen.arc(c+Vector2(0,1),4.5,-1.2,1.2,8,col.darkened(.25),1.6,true)
			if i.id in ["tomato","onion","pumpkin"]:hud.pen.line(c+Vector2(0,-6),c+Vector2(1,-11),Color("5f8a3f"),2.2,true)
	elif i.id=="pot":
		hud.pen.arc(c+Vector2(0,-3),7.,PI,TAU,12,ink,1.8,true)
		hud.draw_rect(Rect2(c.x-9,c.y-4,18,3),Color("d5dada"))
		hud.pen.face(PackedVector2Array([c+Vector2(-8,-1),c+Vector2(8,-1),c+Vector2(7,8),c+Vector2(-7,8)]),Color("9aa3a8"))
	elif i.id=="tea_bag":
		hud.box(Rect2(c-Vector2(7,3),Vector2(12,12)),Color("a4552a"),2)
		hud.pen.line(c+Vector2(-1,-3),c+Vector2(5,-10),ink,1.2,true)
		hud.draw_rect(Rect2(c.x+3,c.y-12,6,5),Color("c94a3a"))
	elif d.get("tool","")=="club":
		var col=Color({"club":"8a6238","bat":"c79a63"}.get(i.id,"5d646b"))
		if i.id=="crowbar":
			hud.pen.line(c+Vector2(-8,9),c+Vector2(5,-6),col.lightened(.2),3.4,true)
			hud.pen.line(c+Vector2(5,-6),c+Vector2(9,-3),col.lightened(.2),3.4,true)
		else:
			hud.pen.line(c+Vector2(-8,9),c+Vector2(0,0),col,3.,true)
			hud.pen.line(c+Vector2(0,0),c+Vector2(8,-9),col,7.,true)
	elif d.get("tool","")=="gun":
		var steel=Color("8b979c")
		if i.id in ["revolver","rifle","sawn","carbine","smg"]:Icons.gun(hud,i.id,c)
		elif i.id=="pistol":
			hud.pen.line(c+Vector2(-7,-4),c+Vector2(9,-4),steel,5.)
			hud.pen.line(c+Vector2(-5,-2),c+Vector2(-7,8),Color("4a3527"),5.,true)
		else:
			hud.pen.line(c+Vector2(-2,2),c+Vector2(11,-9),steel,2.6,true)
			hud.pen.line(c+Vector2(-10,9),c+Vector2(-1,1),Color("7d5432"),5.,true)
	elif i.id=="cartridges":
		for k in 3:
			hud.draw_rect(Rect2(c.x-9+k*7,c.y-3,4.6,12),Color("c9a04a"))
			hud.pen.face(PackedVector2Array([c+Vector2(-9+k*7,-3),c+Vector2(-6.7+k*7,-11),c+Vector2(-4.4+k*7,-3)]),Color("b9764a"))
	elif i.id in ["rounds","shells"]:
		var col=Color("d9a63a") if i.id=="rounds" else Color("b5392c")
		for k in 3:
			hud.draw_rect(Rect2(c.x-9+k*7,c.y-6,4.6,10),col)
			hud.draw_rect(Rect2(c.x-9+k*7,c.y+4,4.6,4),Color("c9a04a"))
	elif i.id in ["rag","blanket"]:
		var col=Color("cfc4ae") if i.id=="rag" else Color("8a4a3f")
		hud.box(Rect2(c-Vector2(9,6),Vector2(18,14)),col,3)
		for k in 2:hud.pen.line(c+Vector2(-9,-1+k*5),c+Vector2(9,-1+k*5),col.darkened(.25),1.6)
	elif i.id=="paper":
		hud.box(Rect2(c-Vector2(9,8),Vector2(18,16)),Color("d9d3c2"),1)
		hud.draw_rect(Rect2(c.x-7,c.y-6,14,3),Color("5a5a56"))
		for k in 3:hud.pen.line(c+Vector2(-7,k*3),c+Vector2(7,k*3),Color("8d8a7a"),1.)
	elif i.id=="flashlight":
		hud.pen.line(c+Vector2(-8,8),c+Vector2(1,-1),Color("3d4a45"),5.,true)
		hud.pen.face(PackedVector2Array([c+Vector2(-2,-3),c+Vector2(3,2),c+Vector2(10,-5),c+Vector2(5,-10)]),Color("fff3cf"))
	elif i.id=="patch":
		hud.box(Rect2(c-Vector2(8,6),Vector2(16,12)),Color("b8483c"),3)
		hud.pen.circle(c,3.6,Color("2b2a2e"),true,-1,true)
	elif i.id in ["bread","flatbread","biscuits"]:
		var col=Color({"bread":"b9783a","flatbread":"d9b077","biscuits":"c99a5a"}[i.id])
		hud.box(Rect2(c-Vector2(10,5),Vector2(20,11)),col,5)
		for k in 3:hud.pen.line(c+Vector2(-5+k*5,-3),c+Vector2(-3+k*5,3),col.darkened(.3),1.6,true)
	elif i.id=="cheese":hud.pen.face(PackedVector2Array([c+Vector2(-9,6),c+Vector2(9,6),c+Vector2(9,-1),c+Vector2(2,-7),c+Vector2(-9,-1)]),Color("e8c45a"))
	elif i.id=="stew":
		hud.pen.face(PackedVector2Array([c+Vector2(-9,-2),c+Vector2(9,-2),c+Vector2(5,8),c+Vector2(-5,8)]),Color("b9c0c0"))
		hud.draw_rect(Rect2(c.x-8,c.y-4,16,3),Color("b8602c"))
	elif i.id=="fat":hud.box(Rect2(c-Vector2(8,6),Vector2(16,12)),Color("ece0bd"),4)
	elif i.id=="salt":
		hud.box(Rect2(c-Vector2(6,8),Vector2(12,17)),Color("e8ecec"),3)
		hud.draw_rect(Rect2(c.x-6,c.y-2,12,5),Color("3d7fa8"))
	elif i.id=="snare":
		hud.pen.arc(c+Vector2(0,2),6.5,0,TAU,20,Color("cdb877"),1.8,true)
		hud.pen.line(c+Vector2(0,-4),c+Vector2(6,-11),Color("8a6238"),2.4,true)
	elif i.id=="basket":
		hud.pen.face(PackedVector2Array([c+Vector2(-9,-7),c+Vector2(-9,7),c+Vector2(9,3),c+Vector2(9,-3)]),Color("9a7a4c"))
		for x in [-5,0,5]:hud.pen.line(c+Vector2(x,-6),c+Vector2(x,6),Color("5d4a31"),1.4,true)
	elif i.id=="stick":
		hud.pen.line(c+Vector2(-9,6),c+Vector2(9,-6),Color("8a6238"),4.,true)
		hud.pen.line(c+Vector2(1,-1),c+Vector2(3,-8),Color("8a6238"),2.6,true)
	elif i.id in ["matches","lighter"]:
		hud.draw_rect(Rect2(c.x-4,c.y-2,8,12),Color("c9853a"))
		hud.pen.face(PackedVector2Array([c+Vector2(-3.6,-3),c+Vector2(0,-11),c+Vector2(3.6,-3)]),hud.GOLD)
	elif d.has("kcal"):
		var col=Color("c98a4a")
		if i.id in ["berries"]:col=Color("6a3a72")
		elif i.id in ["rosehip","apple"]:col=Color("cc4a34")
		elif i.id=="chocolate":col=Color("6b4028")
		hud.pen.circle(c+Vector2(0,1),7.5,col,true,-1,true)
		hud.pen.circle(c+Vector2(-2,-1.5),2.2,col.lightened(.35),true,-1,true)
	else:hud.box(Rect2(c-Vector2(8,7),Vector2(16,14)),Color("8d8a7a"),4)

func draw_panel():
	if open=="talk":
		if not talk.alive():close()
		else:talk.draw()
		return
	if open=="radio":
		dial.draw()
		return
	if open=="lastday":
		life.lastday.draw(hud)
		return
	if open=="onair":
		life.onair.draw(hud)
		return
	if cards.on():
		cards.draw()
		return
	var r=panel()
	hud.frame(r,Color(.03,.085,.115,.96),Color(1.,.75,.35,.3),14)
	hud.label(r.position+Vector2(16,27),{"body":"VÜCUT","car":"KAPUT","list":life.L.upper(title),"page":life.L.upper(title)}[open],15,hud.GOLD)
	if open=="list" and holds>=0.:hud.label(r.position+Vector2(110,27),"%.0f / %d kg"%[Items.weight(list),holds],12)
	if open=="list" and not list.is_empty():
		var all=Rect2(r.end.x-196,r.position.y+6,140,29)
		hud.box(all,hud.TEAL,14)
		hud.label(all.get_center()+Vector2(0,5),"HEPSİNİ AL",12,hud.INK,true)
	var x=r.end-Vector2(28,r.size.y-20)
	hud.pen.line(x-Vector2(7,7),x+Vector2(7,7),hud.WHITE,3.,true)
	hud.pen.line(x+Vector2(-7,7),x+Vector2(7,-7),hud.WHITE,3.,true)
	var top=r.position.y+42
	var bottom=r.end.y-4
	hud.pen.line(Vector2(r.position.x+10,top),Vector2(r.end.x-10,top),LINE,1.)
	var y=top+2-scroll
	tall=0.
	for l in lines():
		var h=l.h
		var out=l.has("buttons") and is_same(chosen,l.item)
		if out:h+=44
		if y>=top-1 and y+h<=bottom+1:draw_line_of(l,Vector2(r.position.x+14,y),r.size.x-28,out)
		elif y+h>top and y<bottom:fade_line(l,Vector2(r.position.x+14,y),r.size.x-28,top,bottom)
		y+=h
		tall+=h
	if tall>r.size.y-50:
		var view=(r.size.y-50)/tall
		hud.draw_rect(Rect2(r.end.x-6,top+4+(r.size.y-54)*scroll/tall,3,(r.size.y-54)*view),Color(1.,1.,1.,.3))

# A line cut by the edge of the panel: only its name, faint, so nothing spills over.
func fade_line(l:Dictionary,p:Vector2,_w:float,top:float,bottom:float):
	var y=p.y+(24. if l.h>30 else 18.)
	if y<top+14. or y>bottom-3.:return
	var text=l.get("text",l.sign.name if l.has("sign") else l.get("head",""))
	if text!="":hud.label(Vector2(p.x+(38 if l.has("item") else 0),y),text,13,Color(1.,1.,1.,.3))

func draw_line_of(l:Dictionary,p:Vector2,w:float,out:bool):
	if l.has("head"):
		hud.label(p+Vector2(0,18),l.head,10,hud.GOLD)
		return
	if l.has("skill"):
		var n=life.skills.level(l.skill)
		var some=life.skills.hours.get(l.skill,0.)>0.
		hud.label(p+Vector2(0,16),l.text,13,hud.WHITE if some else FADED)
		var ask=life.skills.Gadgets.next(life.skills) if l.skill=="electro" and some else ""
		hud.label(p+Vector2(0,30),ask if ask!="" else life.skills.WHAT[l.skill][1],10,FADED)
		for k in 10:
			var r=Rect2(p.x+w-176+k*15,p.y+7,12,8)
			hud.draw_rect(r,Color(1.,1.,1.,.12))
			if k<n:hud.draw_rect(r,hud.TEAL)
			elif k==n:hud.draw_rect(Rect2(r.position,Vector2(r.size.x*life.skills.along(l.skill),r.size.y)),Color(hud.TEAL,.55))
		hud.label(p+Vector2(w-hud.font.get_string_size(str(n),HORIZONTAL_ALIGNMENT_LEFT,-1,12).x,16),str(n),12,hud.GOLD if n>0 else FADED)
		return
	if l.has("bars"):
		draw_bars(p,w)
		return
	if l.has("care"):
		for k in l.care.size():
			var r=Rect2(p.x+k*134,p.y+2,126,38)
			hud.box(r,hud.TEAL,14)
			hud.label(r.get_center()+Vector2(0,5),l.care[k][0],12,hud.INK,true)
		return
	if l.has("sign"):
		var t=l.sign
		var col=level_colour(t.level)
		icon(t.id,p+Vector2(13,16),col)
		hud.label(p+Vector2(34,20),t.name,14,col)
		hud.label(p+Vector2(34,36),"Neden: "+t.why,11,Color(1.,1.,1.,.72))
		hud.label(p+Vector2(34,51),t.does,11,Color(1.,1.,1.,.72))
		hud.label(p+Vector2(34,66),"Çare: "+t.cure,11,hud.TEAL)
		return
	if l.has("item"):
		if out:hud.box(Rect2(p-Vector2(6,0),Vector2(w+12,l.h+42)),Color(1.,1.,1.,.07),10)
		thing(l.item,p+Vector2(13,18))
		hud.label(p+Vector2(34,16 if l.sub!="" else 23),l.text,13,l.get("col",hud.WHITE))
		if l.sub!="":hud.label(p+Vector2(34,31),l.sub,10,FADED)
		var kg="" if l.get("weightless",false) else "%.2f kg"%Items.weight([l.item])
		if l.get("weightless",false) and not l.buttons.is_empty() and not out:kg=l.buttons[0][0]
		hud.label(p+Vector2(w-hud.font.get_string_size(kg,HORIZONTAL_ALIGNMENT_LEFT,-1,10).x,22),kg,10,FADED)
		if out:
			for k in l.buttons.size():
				var r=Rect2(p.x+34+k*122,p.y+38,114,36)
				hud.box(r,hud.TEAL if k==0 else hud.DARK,14)
				hud.label(r.get_center()+Vector2(0,5),l.buttons[k][0],12,hud.INK if k==0 else hud.WHITE,true)
		return
	hud.label(p+Vector2(0,17 if l.get("small",false) else 20),l.text,11 if l.get("small",false) else 13,l.get("col",hud.WHITE))

# How the body stands, as five bars.
func draw_bars(p:Vector2,w:float):
	var b=life.body
	var all=[["CAN",b.health,hud.TEAL],["SU",1.-b.water/4.4,Color("6fb7c9")],["TOKLUK",1.-b.food/b.EMPTY,Color("d9a05a")],["DİNÇLİK",1.-b.tired/1.8,Color("b7a4e0")],["NEFES",b.breath,Color("d8e4e0")]]
	var step=w/5.
	for i in 5:
		var x=p.x+step*i
		var v=clampf(all[i][1],0.,1.)
		hud.label(Vector2(x,p.y+15),all[i][0],10,FADED)
		hud.draw_rect(Rect2(x,p.y+21,step-12,6),Color(1.,1.,1.,.14))
		hud.draw_rect(Rect2(x,p.y+21,(step-12)*v,6),all[i][2] if v>.3 else RED)
	hud.label(Vector2(p.x,p.y+50),"Beden %.1f°   Hava %d°   Giysi ısısı %d   Islaklık %%%d"%[b.core,life.game.temperature(),roundi(b.warmth()*20.),roundi(b.wetness()*100.)],12)
	var state=func(v:float,marks:Array)->Array:
		return ["iyi",hud.TEAL] if v>marks[0] else (["azalıyor",AMBER] if v>marks[1] else ["eksik",RED])
	var x=p.x
	var pr=state.call(b.protein,[.5,.32])
	var vi=state.call(b.vitamin,[.48,.3])
	for t in [["Kilo %d"%roundi(b.kilo),RED if b.kilo<60. else (AMBER if b.kilo<64.5 or b.kilo>91. else hud.WHITE)],["Protein "+pr[0],pr[1]],["Vitamin "+vi[0],vi[1]]]:
		hud.label(Vector2(x,p.y+69),t[0],12,t[1])
		x+=hud.font.get_string_size(t[0],HORIZONTAL_ALIGNMENT_LEFT,-1,12).x+22

func draw_sleep():
	hud.draw_rect(Rect2(Vector2.ZERO,hud.size),Color(.01,.02,.04,.45))
	var c=life.game.climate
	hud.label(Vector2(hud.size.x*.5,66),c.clock(),38,hud.WHITE,true)
	hud.label(Vector2(hud.size.x*.5,90),"%s   %d°"%[c.date(),life.game.temperature()],13,hud.GOLD,true)
	hud.label(Vector2(hud.size.x*.5,112),"Baygınsın" if life.fainted else ("Soğukta dönüp duruyorsun" if life.body.cold>.45 else "Uyuyorsun"),12,Color(1.,1.,1.,.7),true)
	draw_notes()
	if life.fainted:return
	hud.box(wake_button(),hud.TEAL,20)
	hud.label(wake_button().get_center()+Vector2(0,6),"UYAN",16,hud.INK,true)

func draw_end():
	var a=smoothstep(.6,2.6,life.since)
	hud.draw_rect(Rect2(Vector2.ZERO,hud.size),Color(.012,.016,.02,.86*a))
	var m=hud.size*.5
	var saved=life.over==life.Story.GONE
	hud.label(m+Vector2(0,-70),"KURTULDUN" if saved else "ÖLDÜN",46,Color(hud.TEAL if saved else RED,a),true)
	hud.label(m+Vector2(0,-34),life.over,18,Color(hud.GOLD,a),true)
	hud.label(m+Vector2(0,-6),"%s dayandın"%life.lasted(),14,Color(hud.WHITE,a),true)
	hud.label(m+Vector2(0,20),"Evin ve tarlan bu kıyıda, bir sonraki gelene kaldı" if saved else ("Çantan düştüğün yerde kaldı, becerilerin seninle" if life.fell!=Vector2.INF else "Becerilerin seninle"),12,Color(1.,1.,1.,.6*a),true)
	if life.since<2.2:return
	for i in 2:
		hud.box(end_button(i),hud.GOLD if i==0 else hud.GLASS,14)
		hud.label(end_button(i).get_center()+Vector2(0,6),["YENİ KARAKTER" if saved else "UYAN","ANA MENÜ"][i],15,hud.INK if i==0 else hud.WHITE,true)
