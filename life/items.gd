extends RefCounted
# Everything that can be carried, and what it is good for. A stack is a small dictionary:
# {"id","n"} and, where it matters, "wet" 0..1, "born" (day it was made or opened), "left"
# (uses), "tint" (colour of a garment). Weights in kilograms.
#
# slot/cut/col: worn, and how life/figure.gd draws it. clo: warmth. wind, rain: 0..1 kept out.
# kcal, litres: eaten or drunk. days: until it spoils at 15 degrees. risk: chance of illness.
# burn: game hours a fire lives on it. kindle: catches from a spark.
# tool, power: what work it does and how well. bulky: carried on the shoulder, so many at most.
# piece: the most of one that is eaten at a time. as: how a named fish is called now. An
# item may carry "size" (times the weight of one, for fish and small game) and "name".
const DEF:={
	"tee":{"name":"Tişört","kg":.2,"slot":"top","cut":"tee","col":"b8483c","clo":.14},
	"shirt":{"name":"Gömlek","kg":.3,"slot":"top","cut":"shirt","col":"8a6a4a","clo":.24},
	"sweater":{"name":"Yün kazak","kg":.6,"slot":"top","cut":"sweater","col":"6d5a4a","clo":.46},
	"jacket":{"name":"Mont","kg":1.1,"slot":"coat","cut":"jacket","col":"4e6272","clo":.62,"wind":.7,"rain":.4},
	"parka":{"name":"Kaban","kg":2.1,"slot":"coat","cut":"parka","col":"4d5b3a","clo":1.15,"wind":.9,"rain":.55},
	"raincoat":{"name":"Yağmurluk","kg":.6,"slot":"coat","cut":"rain","col":"d9b52c","clo":.26,"wind":.9,"rain":.95},
	"vest":{"name":"Yelek","kg":.5,"slot":"coat","cut":"vest","col":"7a4a2e","clo":.34,"wind":.4,"rain":.2},
	"shorts":{"name":"Şort","kg":.25,"slot":"legs","cut":"shorts","col":"7a6a4a","clo":.08},
	"jeans":{"name":"Kot pantolon","kg":.6,"slot":"legs","cut":"jeans","col":"4a6484","clo":.22},
	"cargo":{"name":"Kargo pantolon","kg":.6,"slot":"legs","cut":"cargo","col":"5a5340","clo":.27},
	"thermal":{"name":"Kışlık pantolon","kg":.9,"slot":"legs","cut":"thermal","col":"3a3f46","clo":.5,"wind":.5,"rain":.3},
	"sneakers":{"name":"Spor ayakkabı","kg":.6,"slot":"feet","cut":"sneakers","col":"8d9599","clo":.04},
	"boots":{"name":"Bot","kg":1.3,"slot":"feet","cut":"boots","col":"4a3527","clo":.12,"rain":.6},
	"rubber":{"name":"Lastik çizme","kg":1.4,"slot":"feet","cut":"rubber","col":"2f4a3a","clo":.07,"rain":1.},
	"cap":{"name":"Şapka","kg":.1,"slot":"hat","cut":"cap","col":"3f6f8a","clo":.03},
	"beanie":{"name":"Bere","kg":.1,"slot":"hat","cut":"beanie","col":"8c2f2b","clo":.12},
	"fur":{"name":"Kalpak","kg":.3,"slot":"hat","cut":"fur","col":"5b4636","clo":.2,"wind":.2},
	"gloves":{"name":"Eldiven","kg":.1,"slot":"hands","cut":"gloves","col":"33302c","clo":.08},
	"scarf":{"name":"Atkı","kg":.2,"slot":"neck","cut":"scarf","col":"b98a3d","clo":.11},
	"satchel":{"name":"Omuz çantası","kg":.5,"slot":"back","cut":"satchel","col":"6b4a30","room":5.},
	"bag":{"name":"Sırt çantası","kg":.8,"slot":"back","cut":"bag","col":"4b4a38","room":11.},
	"pack":{"name":"Kamp çantası","kg":1.8,"slot":"back","cut":"pack","col":"6a4a2c","room":20.},
	"beans":{"name":"Kuru fasulye konservesi","kg":.45,"kcal":430,"litres":.15,"tin":1},
	"tuna":{"name":"Ton balığı","kg":.2,"kcal":260,"tin":1},
	"compote":{"name":"Şeftali kompostosu","kg":.8,"kcal":320,"litres":.5,"tin":1},
	"biscuits":{"name":"Bisküvi","kg":.2,"kcal":480,"litres":-.05},
	"chocolate":{"name":"Çikolata","kg":.1,"kcal":530},
	"apricot":{"name":"Kuru kayısı","kg":.25,"kcal":420},
	"honey":{"name":"Bal","kg":.45,"kcal":900},
	"bread":{"name":"Ekmek","kg":.35,"kcal":850,"days":3.5},
	"cheese":{"name":"Peynir","kg":.25,"kcal":520,"days":5.},
	"apple":{"name":"Elma","kg":.15,"kcal":85,"litres":.1,"days":9.},
	"walnut":{"name":"Ceviz","kg":.12,"kcal":240},
	"chestnut":{"name":"Kestane","kg":.15,"kcal":230,"days":14.},
	"berries":{"name":"Böğürtlen","kg":.15,"kcal":75,"litres":.12,"days":1.6},
	"rosehip":{"name":"Kuşburnu","kg":.15,"kcal":140,"litres":.05,"days":12.},
	"mushroom":{"name":"Mantar","kg":.2,"kcal":60,"days":1.8,"risk":.3,"bad":.9},
	"bottle":{"name":"Su şişesi","kg":.05,"holds":1.},
	"dirty_water":{"name":"Dere suyu","kg":1.05,"litres":1.,"risk":.16,"bad":.45,"empties":"bottle"},
	"clean_water":{"name":"Temiz su","kg":1.05,"litres":1.,"empties":"bottle"},
	"tea":{"name":"Sıcak çay","kg":1.05,"litres":1.,"kcal":40,"hot":1,"empties":"bottle"},
	"grilled":{"name":"Közlenmiş mantar","kg":.15,"kcal":90,"days":1.5,"risk":.04,"bad":.5},
	"roasted":{"name":"Közlenmiş kestane","kg":.12,"kcal":260,"days":4.},
	"tea_bag":{"name":"Çay","kg":.05},
	"soda":{"name":"Gazoz","kg":.35,"kcal":140,"litres":.33},
	"bandage":{"name":"Sargı bezi","kg":.04},
	"rag":{"name":"Bez parçası","kg":.05,"kindle":1,"burn":.15},
	"cologne":{"name":"Kolonya","kg":.25,"uses":6,"kindle":1},
	"antibiotic":{"name":"Antibiyotik","kg":.02,"uses":6},
	"painkiller":{"name":"Ağrı kesici","kg":.02,"uses":8},
	"syrup":{"name":"Öksürük şurubu","kg":.2,"uses":5},
	"charcoal":{"name":"Aktif kömür","kg":.02,"uses":4},
	"lighter":{"name":"Çakmak","kg":.03,"uses":40},
	"matches":{"name":"Kibrit","kg":.02,"uses":18},
	"book":{"name":"Kitap","kg":.35,"own":1},
	"paper":{"name":"Gazete","kg":.15,"kindle":1,"burn":.2},
	"grass":{"name":"Kuru ot","kg":.05,"kindle":1,"burn":.1},
	"stick":{"name":"Dal","kg":.45,"burn":.55},
	"stone":{"name":"Taş","kg":.7},
	"flint":{"name":"Çakmaktaşı","kg":.4},
	"cord":{"name":"Ot ipi","kg":.04},
	"bough":{"name":"Yapraklı dal","kg":.5,"burn":.12},
	"cira":{"name":"Çıra","kg":.12,"kindle":1,"burn":.4},
	"log":{"name":"Tomruk","kg":14.,"burn":5.,"bulky":2},
	"stone_axe":{"name":"Taş balta","kg":1.2,"uses":200,"tool":"axe","power":1.},
	"axe":{"name":"Balta","kg":1.6,"uses":900,"tool":"axe","power":4.},
	"stone_knife":{"name":"Taş bıçak","kg":.2,"uses":60,"tool":"knife","power":1.},
	"knife":{"name":"Bıçak","kg":.15,"uses":400,"tool":"knife","power":2.},
	"shovel":{"name":"Kürek","kg":1.8,"uses":500,"tool":"spade","power":3.},
	"stone_hoe":{"name":"Taş çapa","kg":1.1,"uses":70,"tool":"spade","power":1.4},
	"hoe":{"name":"Çapa","kg":1.4,"uses":500,"tool":"spade","power":3.2},
	"bucket":{"name":"Kova","kg":.9,"own":1},
	"seeds":{"name":"Tohum","kg":.02},
	"manure":{"name":"Gübre","kg":1.2},
	"potato":{"name":"Patates","kg":.2,"kcal":110,"days":40.,"risk":.3,"bad":.35},
	"carrot":{"name":"Havuç","kg":.1,"kcal":41,"litres":.08,"days":22.},
	"cabbage":{"name":"Lahana","kg":1.2,"kcal":300,"litres":1.,"days":24.,"piece":.35},
	"onion":{"name":"Soğan","kg":.12,"kcal":48,"litres":.1,"days":50.},
	"tomato":{"name":"Domates","kg":.15,"kcal":27,"litres":.14,"days":6.},
	"pumpkin":{"name":"Balkabağı","kg":3.2,"kcal":830,"litres":2.5,"days":70.,"piece":.2,"risk":.1,"bad":.2},
	"drybean":{"name":"Kuru fasulye","kg":.25},
	"wheat":{"name":"Buğday","kg":.4},
	"flour":{"name":"Un","kg":.4},
	"flatbread":{"name":"Bazlama","kg":.32,"kcal":760,"days":4.},
	"baked_potato":{"name":"Közlenmiş patates","kg":.17,"kcal":155,"days":3.},
	"baked_pumpkin":{"name":"Közlenmiş kabak","kg":2.6,"kcal":860,"litres":1.2,"days":3.,"piece":.25},
	"stew":{"name":"Türlü","kg":.5,"kcal":400,"litres":.35,"days":2.5,"hot":1},
	"hen":{"name":"Tavuk","kg":1.9,"own":1},
	"egg":{"name":"Yumurta","kg":.06,"kcal":72,"days":18.,"risk":.06,"bad":.4},
	"baked_egg":{"name":"Közlenmiş yumurta","kg":.055,"kcal":78,"days":5.},
	"milk":{"name":"Koyun sütü","kg":1.05,"litres":.9,"kcal":1000,"days":1.6,"empties":"bottle"},
	"wool":{"name":"Yün","kg":.35},
	"clay":{"name":"Kil","kg":1.6},
	"fire_drill":{"name":"Ateş yayı","kg":.4,"uses":14,"tool":"drill"},
	"torch":{"name":"Meşale","kg":.55},
	"pot":{"name":"Tencere","kg":.9},
	"blanket":{"name":"Battaniye","kg":1.4,"clo":1.1},
	"flashlight":{"name":"El feneri","kg":.25},
	"battery":{"name":"Akü","kg":14.,"bulky":1,"own":1},
	"tyre":{"name":"Lastik","kg":9.,"bulky":2,"own":1},
	"belt":{"name":"Kayış","kg":.2,"own":1},
	"lamp":{"name":"Far","kg":1.2},
	"oil":{"name":"Motor yağı","kg":.1,"own":1},
	"antifreeze":{"name":"Antifriz","kg":.1,"own":1},
	"canister":{"name":"Bidon","kg":1.,"own":1},
	"hose":{"name":"Hortum","kg":.4},
	"wrench":{"name":"Anahtar takımı","kg":1.8,"uses":240,"tool":"wrench","power":1.},
	"generator":{"name":"Jeneratör","kg":36.,"bulky":1,"own":1},
	"coolbox":{"name":"Mini buzdolabı","kg":17.,"bulky":1,"own":1},
	"heater":{"name":"Elektrikli soba","kg":3.4,"own":1},
	"bulb":{"name":"Ampul","kg":.05},
	"wire":{"name":"Elektrik kablosu","kg":.6},
	"radio":{"name":"El telsizi","kg":.35,"own":1},
	"valve":{"name":"Verici lambası","kg":.2},
	"letter":{"name":"Kâğıt","kg":.02,"own":1},
	"jack":{"name":"Kriko","kg":3.4},
	"pump":{"name":"Ayak pompası","kg":1.3},
	"patch":{"name":"Lastik yama","kg":.05,"uses":4},
	"meat":{"name":"Çiğ et","kg":1.,"kcal":1100,"days":2.4,"risk":.45,"bad":.6,"piece":.4,"raw":1},
	"small_meat":{"name":"Kuş eti","kg":.35,"kcal":420,"days":2.,"risk":.5,"bad":.6,"raw":1},
	"cooked_meat":{"name":"Közlenmiş et","kg":.75,"kcal":1450,"days":3.,"risk":.01,"bad":.5,"piece":.4},
	"salted_meat":{"name":"Tuzlu et","kg":.9,"kcal":1050,"litres":-.5,"days":16.,"risk":.12,"bad":.5,"piece":.35,"raw":1},
	"jerky":{"name":"Kuru et","kg":.26,"kcal":950,"litres":-.12,"days":60.,"risk":.02,"bad":.4,"piece":.5},
	"fish":{"name":"Balık","kg":1.,"kcal":820,"days":1.3,"risk":.35,"bad":.55,"piece":.45,"raw":1},
	"cooked_fish":{"name":"Közlenmiş balık","as":"Közlenmiş %s","kg":.78,"kcal":900,"days":1.8,"risk":.01,"bad":.5,"piece":.5},
	"salted_fish":{"name":"Tuzlu balık","as":"Tuzlu %s","kg":.88,"kcal":790,"litres":-.5,"days":14.,"risk":.1,"bad":.5,"piece":.4,"raw":1},
	"dried_fish":{"name":"Kuru balık","as":"Kuru %s","kg":.24,"kcal":740,"litres":-.12,"days":55.,"risk":.02,"bad":.4,"piece":.5},
	"fat":{"name":"İç yağı","kg":.3,"kcal":1900,"days":12.,"burn":.9},
	"broth":{"name":"Kemik suyu","kg":1.05,"litres":1.,"kcal":260,"hot":1,"empties":"bottle"},
	"sea_water":{"name":"Deniz suyu","kg":1.05,"empties":"bottle"},
	"salt":{"name":"Tuz","kg":.3,"uses":12},
	"bone":{"name":"Kemik","kg":.4},
	"hide":{"name":"Ham deri","kg":2.2},
	"pelt":{"name":"Kürk parçası","kg":.15},
	"feather":{"name":"Tüy","kg":.01},
	"worm":{"name":"Solucan","kg":.01},
	"bow":{"name":"Yay","kg":.8,"uses":140},
	"arrow":{"name":"Tüysüz ok","kg":.05},
	"fletched":{"name":"Ok","kg":.05},
	"spear":{"name":"Mızrak","kg":1.4,"uses":60},
	"rod":{"name":"Olta","kg":.5,"uses":120},
	"snare":{"name":"Tuzak ilmeği","kg":.4},
	"basket":{"name":"Balık sepeti","kg":1.8},
	"club":{"name":"Yontma sopa","kg":1.1,"uses":60,"tool":"club"},
	"bat":{"name":"Beyzbol sopası","kg":1.,"uses":240,"tool":"club"},
	"crowbar":{"name":"Levye","kg":1.9,"uses":700,"tool":"club"},
	"pistol":{"name":"Tabanca","kg":1.,"uses":600,"tool":"gun"},
	"shotgun":{"name":"Av tüfeği","kg":3.2,"uses":400,"tool":"gun"},
	"rounds":{"name":"Tabanca mermisi","kg":.012},
	"shells":{"name":"Av fişeği","kg":.045},
	"hide_coat":{"name":"Deri kaban","kg":2.6,"slot":"coat","cut":"parka","col":"8a6844","clo":1.05,"wind":.9,"rain":.4},
}
const SLOTS:=["hat","neck","top","coat","legs","feet","hands","back"]
# Pockets, without any bag.
const POCKETS:=6.

static func make(id:String,n:=1,extra:={})->Dictionary:
	var out={"id":id,"n":n}
	if DEF[id].has("uses"):out.left=DEF[id].uses
	out.merge(extra,true)
	return out

static func label(item:Dictionary,today:=0.)->String:
	var d=DEF[item.id]
	var text=d.name
	if item.has("name"):text=d.as%item.name.to_lower() if d.has("as") else item.name
	match rot(item,today):
		1:text+=" (bayat)"
		2:text+=" (bozuk)"
	if item.get("wet",0.)>.6:text+=" (sırılsıklam)"
	elif item.get("wet",0.)>.2:text+=" (ıslak)"
	if item.n>1:text+=" x%d"%item.n
	if d.has("tool"):text+="  %%%d"%ceili(100.*item.get("left",0)/d.uses)
	elif item.has("left"):text+="  %d"%item.left
	if item.has("load"):text+="  dolu %d"%item.load
	if item.has("size"):text+="  %.2f kg"%(d.kg*item.size)
	if item.has("fuel"):text+="  %d dk"%roundi(item.fuel*60.)
	if item.has("full"):text+="  %.1f L"%item.full
	if item.has("vol"):text+="  %.1f L"%item.vol
	if item.has("charge"):text+="  %%%d"%roundi(item.charge*100.)
	if item.id=="bucket":text+="  boş" if item.get("water",0.)<.2 else "  %.0f L"%item.water
	if item.has("wear"):text+="  %%%d"%roundi(item.wear*100.)
	if item.id=="generator" and item.get("petrol",0.)>.05:text+="  %.1f L"%item.petrol
	if item.id=="canister":text+="  boş" if item.get("petrol",0.)<.05 else "  %.1f L yakıt"%item.petrol
	return text

# 0 good, 1 stale, 2 rotten.
static func rot(item:Dictionary,today:float)->int:
	var days=DEF[item.id].get("days",0.)
	if days<=0. or not item.has("born"):return 0
	var age=(today-item.born)/days
	return 0 if age<.65 else (1 if age<1. else 2)

static func weight(bag:Array)->float:
	var kg=0.
	for i in bag:kg+=(.05+i.full) if i.has("full") else DEF[i.id].kg*i.n*i.get("size",1.)+.75*i.get("petrol",0.)+.9*i.get("vol",0.)+i.get("water",0.)
	return kg

# What is carried on the shoulder and in the arms, in trunks of 14 kg.
static func burden(bag:Array)->float:
	return weight(bag.filter(func(i):return DEF[i.id].has("bulky")))/14.

# What fills the bag: a trunk on the shoulder does not.
static func stowed(bag:Array)->float:
	return weight(bag.filter(func(i):return not DEF[i.id].has("bulky")))

static func count(bag:Array,id:String)->int:
	var n=0
	for i in bag:
		if i.id==id:n+=i.n
	return n

# Things of one kind lie together unless their state differs.
static func put(bag:Array,item:Dictionary):
	for i in bag:
		if i.id!=item.id or i.has("left") or i.has("full") or i.has("fuel") or DEF[i.id].has("slot") or DEF[i.id].has("own"):continue
		if absf(i.get("born",0.)-item.get("born",0.))>.5 or i.get("size",1.)!=item.get("size",1.) or i.get("name","")!=item.get("name",""):continue
		i.n+=item.n
		return
	bag.append(item)

static func take(bag:Array,id:String,n:=1)->bool:
	if count(bag,id)<n:return false
	for k in range(bag.size()-1,-1,-1):
		if bag[k].id!=id:continue
		var t=mini(n,bag[k].n)
		bag[k].n-=t
		n-=t
		if bag[k].n<=0:bag.remove_at(k)
		if n<=0:break
	return true

# One use of something that has several. The empty thing is gone.
static func use(bag:Array,id:String)->bool:
	for k in bag.size():
		if bag[k].id!=id:continue
		if not bag[k].has("left"):return take(bag,id)
		bag[k].left-=1
		if bag[k].left<=0:bag.remove_at(k)
		return true
	return false

# What the figure wears, from what the person wears.
static func outfit(worn:Dictionary)->Dictionary:
	var out={}
	for slot in worn:
		var d=DEF[worn[slot].id]
		out[slot]={"cut":d.cut,"col":Color(worn[slot].get("tint",d.col))}
	return out
