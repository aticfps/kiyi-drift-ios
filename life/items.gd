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
# dries, fired: days until clay may go into the kiln, and what it is afterwards. leaves: what
# is left of it when eaten. prot, vit: grams of protein, per cent of a day's vitamins. cure: a medicine and its hours. steel: can be sharpened. guard:
# teeth it keeps out. plate: share of a bullet it stops. camo: hides him a little. A garment may carry "hole" 0..1, a full bottle the "case" it is in.
const Tale=preload("res://life/tale.gd")
const DEF:={
	"tee":{"name":"Tişört","kg":.2,"slot":"top","cut":"tee","col":"b8483c","clo":.14},
	"shirt":{"name":"Gömlek","kg":.3,"slot":"top","cut":"shirt","col":"8a6a4a","clo":.24},
	"sweater":{"name":"Yün kazak","kg":.6,"slot":"top","cut":"sweater","col":"6d5a4a","clo":.46},
	"jacket":{"name":"Mont","kg":1.1,"slot":"coat","cut":"jacket","col":"4e6272","clo":.62,"wind":.7,"rain":.4},
	"parka":{"name":"Kaban","kg":2.1,"slot":"coat","cut":"parka","col":"4d5b3a","clo":1.15,"wind":.9,"rain":.55},
	"raincoat":{"name":"Yağmurluk","kg":.6,"slot":"coat","cut":"rain","col":"d9b52c","clo":.26,"wind":.9,"rain":.95},
	"vest":{"name":"Yelek","kg":.5,"slot":"coat","cut":"vest","col":"7a4a2e","clo":.34,"wind":.4,"rain":.2},
	"hoodie":{"name":"Kapüşonlu","kg":.6,"slot":"top","cut":"hoodie","col":"56606a","clo":.38,"wind":.1},
	"blazer":{"name":"Ceket","kg":.9,"slot":"coat","cut":"blazer","col":"3d434d","clo":.36,"wind":.35,"rain":.12},
	"long_coat":{"name":"Palto","kg":2.2,"slot":"coat","cut":"coat","col":"5a4c40","clo":.92,"wind":.8,"rain":.35},
	"hivis":{"name":"İkaz yeleği","kg":.2,"slot":"coat","cut":"hivis","col":"d9822b","clo":.06,"rain":.1},
	"lab_coat":{"name":"Doktor önlüğü","kg":.4,"slot":"coat","cut":"lab","col":"e6e3da","clo":.14},
	"apron":{"name":"Mutfak önlüğü","kg":.3,"slot":"coat","cut":"apron","col":"d8d2c4","clo":.05},
	"skirt":{"name":"Etek","kg":.4,"slot":"legs","cut":"skirt","col":"6b4a52","clo":.2},
	"track":{"name":"Eşofman altı","kg":.4,"slot":"legs","cut":"track","col":"2f3a4a","clo":.2,"weave":7},
	"hard_hat":{"name":"Baret","kg":.4,"slot":"hat","cut":"hard","col":"e0b03a","clo":.03,"rain":.4,"guard":.5},
	"flat_cap":{"name":"Kasket","kg":.15,"slot":"hat","cut":"flat","col":"5d564c","clo":.06,"rain":.15,"shade":.3},
	"kerchief":{"name":"Yazma","kg":.05,"slot":"hat","cut":"kerchief","col":"9c4a4a","clo":.06,"shade":.4},
	"shorts":{"name":"Şort","kg":.25,"slot":"legs","cut":"shorts","col":"7a6a4a","clo":.08},
	"jeans":{"name":"Kot pantolon","kg":.6,"slot":"legs","cut":"jeans","col":"4a6484","clo":.22,"weave":6},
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
	"beans":{"name":"Kuru fasulye konservesi","kg":.45,"kcal":430,"litres":.15,"tin":1,"leaves":"can","prot":24,"vit":8},
	"tuna":{"name":"Ton balığı","kg":.2,"kcal":260,"tin":1,"leaves":"can","prot":44,"vit":5},
	"compote":{"name":"Şeftali kompostosu","kg":.8,"kcal":320,"litres":.5,"tin":1,"leaves":"can","prot":2,"vit":15},
	"biscuits":{"name":"Bisküvi","kg":.2,"kcal":480,"litres":-.05,"prot":6},
	"chocolate":{"name":"Çikolata","kg":.1,"kcal":530,"prot":8,"vit":2},
	"apricot":{"name":"Kuru kayısı","kg":.25,"kcal":420,"prot":7,"vit":25},
	"honey":{"name":"Bal","kg":.45,"kcal":900,"prot":1,"vit":1},
	"bread":{"name":"Ekmek","kg":.35,"kcal":850,"days":3.5,"prot":28,"vit":4},
	"cheese":{"name":"Peynir","kg":.25,"kcal":520,"days":5.,"prot":50,"vit":8},
	"apple":{"name":"Elma","kg":.15,"kcal":85,"litres":.1,"days":9.,"vit":12},
	"walnut":{"name":"Ceviz","kg":.12,"kcal":240,"prot":5,"vit":3},
	"chestnut":{"name":"Kestane","kg":.15,"kcal":230,"days":14.,"prot":3,"vit":30},
	"berries":{"name":"Böğürtlen","kg":.15,"kcal":75,"litres":.12,"days":1.6,"prot":2,"vit":45},
	"rosehip":{"name":"Kuşburnu","kg":.15,"kcal":140,"litres":.05,"days":12.,"prot":2,"vit":260},
	"mushroom":{"name":"Mantar","kg":.2,"kcal":60,"days":1.8,"risk":.3,"bad":.9,"prot":6,"vit":10},
	"bottle":{"name":"Su şişesi","kg":.05,"holds":1.},
	"dirty_water":{"name":"Dere suyu","kg":1.05,"litres":1.,"risk":.16,"bad":.45,"empties":"bottle"},
	"clean_water":{"name":"Temiz su","kg":1.05,"litres":1.,"empties":"bottle"},
	"tea":{"name":"Sıcak çay","kg":1.05,"litres":1.,"kcal":40,"hot":1,"empties":"bottle","vit":2},
	"grilled":{"name":"Közlenmiş mantar","kg":.15,"kcal":90,"days":1.5,"risk":.04,"bad":.5,"prot":7,"vit":8},
	"roasted":{"name":"Közlenmiş kestane","kg":.12,"kcal":260,"days":4.,"prot":4,"vit":20},
	"tea_bag":{"name":"Çay","kg":.05},
	"soda":{"name":"Gazoz","kg":.35,"kcal":140,"litres":.33},
	"bandage":{"name":"Sargı bezi","kg":.04},
	"rag":{"name":"Bez parçası","kg":.05,"kindle":1,"burn":.15},
	"cologne":{"name":"Kolonya","kg":.25,"uses":6,"kindle":1},
	"antibiotic":{"name":"Antibiyotik","kg":.02,"uses":6},
	"calmer":{"name":"Sakinleştirici","kg":.02,"uses":5},
	"vitamins":{"name":"Vitamin hapı","kg":.05,"uses":10},
	"linden":{"name":"Kuru ıhlamur","kg":.03},
	"linden_tea":{"name":"Ihlamur çayı","kg":1.05,"litres":1.,"hot":1,"empties":"bottle","cure":["calm",5.],"vit":8},
	"novel":{"name":"Roman","kg":.3,"uses":4},
	"harmonica":{"name":"Mızıka","kg":.1,"own":1},
	"cards":{"name":"İskambil","kg":.1,"own":1},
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
	"axe":{"name":"Balta","kg":1.6,"uses":900,"tool":"axe","power":4.,"steel":1},
	"stone_knife":{"name":"Taş bıçak","kg":.2,"uses":60,"tool":"knife","power":1.},
	"knife":{"name":"Bıçak","kg":.15,"uses":400,"tool":"knife","power":2.,"steel":1},
	"shovel":{"name":"Kürek","kg":1.8,"uses":500,"tool":"spade","power":3.},
	"stone_hoe":{"name":"Taş çapa","kg":1.1,"uses":70,"tool":"spade","power":1.4},
	"hoe":{"name":"Çapa","kg":1.4,"uses":500,"tool":"spade","power":3.2,"steel":1},
	"bucket":{"name":"Kova","kg":.9,"own":1},
	"seeds":{"name":"Tohum","kg":.02},
	"manure":{"name":"Gübre","kg":1.2},
	"potato":{"name":"Patates","kg":.2,"kcal":110,"days":40.,"risk":.3,"bad":.35,"prot":4,"vit":28},
	"carrot":{"name":"Havuç","kg":.1,"kcal":41,"litres":.08,"days":22.,"prot":1,"vit":30},
	"cabbage":{"name":"Lahana","kg":1.2,"kcal":300,"litres":1.,"days":24.,"piece":.35,"prot":15,"vit":340},
	"onion":{"name":"Soğan","kg":.12,"kcal":48,"litres":.1,"days":50.,"prot":1,"vit":12},
	"tomato":{"name":"Domates","kg":.15,"kcal":27,"litres":.14,"days":6.,"prot":1,"vit":30},
	"pumpkin":{"name":"Balkabağı","kg":3.2,"kcal":830,"litres":2.5,"days":70.,"piece":.2,"risk":.1,"bad":.2,"prot":30,"vit":240},
	"drybean":{"name":"Kuru fasulye","kg":.25},
	"wheat":{"name":"Buğday","kg":.4},
	"flour":{"name":"Un","kg":.4},
	"flatbread":{"name":"Bazlama","kg":.32,"kcal":760,"days":4.,"prot":22,"vit":3},
	"baked_potato":{"name":"Közlenmiş patates","kg":.17,"kcal":155,"days":3.,"prot":4,"vit":20},
	"baked_pumpkin":{"name":"Közlenmiş kabak","kg":2.6,"kcal":860,"litres":1.2,"days":3.,"piece":.25,"prot":28,"vit":170},
	"stew":{"name":"Türlü","kg":.5,"kcal":400,"litres":.35,"days":2.5,"hot":1,"prot":16,"vit":30},
	"hen":{"name":"Tavuk","kg":1.9,"own":1},
	"egg":{"name":"Yumurta","kg":.06,"kcal":72,"days":18.,"risk":.06,"bad":.4,"prot":6,"vit":6},
	"baked_egg":{"name":"Közlenmiş yumurta","kg":.055,"kcal":78,"days":5.,"prot":6,"vit":5},
	"milk":{"name":"Koyun sütü","kg":1.05,"litres":.9,"kcal":1000,"days":1.6,"empties":"bottle","prot":54,"vit":25},
	"wool":{"name":"Yün","kg":.35},
	"clay":{"name":"Kil","kg":1.6},
	"fire_drill":{"name":"Ateş çubuğu","kg":.4,"uses":14,"tool":"drill"},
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
	"tow_rope":{"name":"Çekme halatı","kg":1.6,"own":1},
	"hose":{"name":"Hortum","kg":.4},
	"wrench":{"name":"Anahtar takımı","kg":1.8,"uses":240,"tool":"wrench","power":1.},
	"generator":{"name":"Jeneratör","kg":36.,"bulky":1,"own":1},
	"coolbox":{"name":"Mini buzdolabı","kg":17.,"bulky":1,"own":1},
	"heater":{"name":"Elektrikli soba","kg":3.4,"own":1},
	"bulb":{"name":"Ampul","kg":.05},
	"wire":{"name":"Elektrik kablosu","kg":.6},
	"radio":{"name":"El telsizi","kg":.35,"own":1},
	"valve":{"name":"Verici lambası","kg":.2},
	# --- Electronics: life/gadgets.gd ---
	"magazine":{"name":"Elektronik dergisi","kg":.12,"own":1},
	"chip":{"name":"Elektronik parça","kg":.02},
	"circuit":{"name":"Devre kartı","kg":.06},
	"solder":{"name":"Lehim teli","kg":.03},
	"solder_iron":{"name":"Havya","kg":.2,"uses":90,"tool":"solder","power":1.},
	"cell":{"name":"Güneş hücresi","kg":.35},
	"dead_flashlight":{"name":"Bozuk el feneri","kg":.25},
	"dead_radio":{"name":"Bozuk telsiz","kg":.35},
	"dead_heater":{"name":"Bozuk elektrikli soba","kg":3.4},
	"dead_coolbox":{"name":"Bozuk mini buzdolabı","kg":17.,"bulky":1},
	"dead_generator":{"name":"Bozuk jeneratör","kg":36.,"bulky":1},
	"dead_set":{"name":"Hurda elektronik","kg":1.8},
	"dynamo":{"name":"El dinamosu","kg":.6,"own":1},
	"lure":{"name":"Ses tuzağı","kg":.5},
	"sensor":{"name":"Hareket alarmı","kg":.4},
	"solar":{"name":"Güneş paneli","kg":9.,"bulky":1},
	"letter":{"name":"Kâğıt","kg":.02,"own":1},
	"jack":{"name":"Kriko","kg":3.4},
	"pump":{"name":"Ayak pompası","kg":1.3},
	"patch":{"name":"Lastik yama","kg":.05,"uses":4},
	"meat":{"name":"Çiğ et","kg":1.,"kcal":1100,"days":2.4,"risk":.45,"bad":.6,"piece":.4,"raw":1,"prot":190,"vit":16},
	"small_meat":{"name":"Kuş eti","kg":.35,"kcal":420,"days":2.,"risk":.5,"bad":.6,"raw":1,"prot":72,"vit":8},
	"cooked_meat":{"name":"Közlenmiş et","kg":.75,"kcal":1450,"days":3.,"risk":.01,"bad":.5,"piece":.4,"prot":195,"vit":12},
	"salted_meat":{"name":"Tuzlu et","kg":.9,"kcal":1050,"litres":-.5,"days":16.,"risk":.12,"bad":.5,"piece":.35,"raw":1,"prot":180,"vit":8},
	"jerky":{"name":"Kuru et","kg":.26,"kcal":950,"litres":-.12,"days":60.,"risk":.02,"bad":.4,"piece":.5,"prot":170,"vit":6},
	"fish":{"name":"Balık","kg":1.,"kcal":820,"days":1.3,"risk":.35,"bad":.55,"piece":.45,"raw":1,"prot":180,"vit":25},
	"cooked_fish":{"name":"Közlenmiş balık","as":"Közlenmiş %s","kg":.78,"kcal":900,"days":1.8,"risk":.01,"bad":.5,"piece":.5,"prot":185,"vit":18},
	"salted_fish":{"name":"Tuzlu balık","as":"Tuzlu %s","kg":.88,"kcal":790,"litres":-.5,"days":14.,"risk":.1,"bad":.5,"piece":.4,"raw":1,"prot":170,"vit":12},
	"dried_fish":{"name":"Kuru balık","as":"Kuru %s","kg":.24,"kcal":740,"litres":-.12,"days":55.,"risk":.02,"bad":.4,"piece":.5,"prot":168,"vit":10},
	"fat":{"name":"İç yağı","kg":.3,"kcal":1900,"days":12.,"burn":.9},
	"broth":{"name":"Kemik suyu","kg":1.05,"litres":1.,"kcal":260,"hot":1,"empties":"bottle","prot":20,"vit":6},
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
	"revolver":{"name":"Toplu tabanca","kg":1.1,"uses":900,"tool":"gun"},
	"rifle":{"name":"Mavzer","kg":3.9,"uses":700,"tool":"gun"},
	"sawn":{"name":"Kısa av tüfeği","kg":2.3,"uses":400,"tool":"gun"},
	"rounds":{"name":"Tabanca mermisi","kg":.012},
	"cartridges":{"name":"Tüfek mermisi","kg":.026},
	"gun_oil":{"name":"Silah yağı","kg":.12,"uses":8},
	"scope":{"name":"Nişan dürbünü","kg":.45,"own":1},
	"silencer":{"name":"Susturucu","kg":.35,"uses":60},
	"choke":{"name":"Namlu daraltıcı","kg":.1,"own":1},
	"gunlamp":{"name":"Silah feneri","kg":.3,"own":1},
	"strap":{"name":"Silah kayışı","kg":.2,"own":1},
	"shells":{"name":"Av fişeği","kg":.045},
	"hide_coat":{"name":"Deri kaban","kg":2.6,"slot":"coat","cut":"parka","col":"8a6844","clo":1.05,"wind":.9,"rain":.4},
	# --- Made by hand: material ---
	"bark":{"name":"Ağaç kabuğu","kg":.15,"burn":.25},
	"willow_bark":{"name":"Söğüt kabuğu","kg":.05},
	"resin":{"name":"Reçine","kg":.05,"kindle":1,"burn":.3},
	"pitch":{"name":"Zift","kg":.1,"burn":.5},
	"reed":{"name":"Saz","kg":.06,"kindle":1,"burn":.08},
	"nettle":{"name":"Isırgan","kg":.05},
	"yarrow":{"name":"Civanperçemi","kg":.03},
	"wort":{"name":"Sarı kantaron","kg":.03},
	"thyme":{"name":"Kekik","kg":.02},
	"thread":{"name":"İplik","kg":.01},
	"cloth":{"name":"Kumaş","kg":.25,"burn":.3},
	"scraped":{"name":"Kazınmış deri","kg":1.3},
	"leather":{"name":"Kösele","kg":.6},
	"lace":{"name":"Sırım","kg":.03},
	"plank":{"name":"Tahta","kg":2.6,"burn":1.1},
	"nail":{"name":"Çivi","kg":.008},
	"scrap":{"name":"Hurda demir","kg":.45},
	"mesh":{"name":"Kafes tel","kg":3.6},
	"barbed":{"name":"Dikenli tel","kg":1.4},
	"cement":{"name":"Çimento","kg":4.},
	"raw_lime":{"name":"Kireçtaşı kırığı","kg":3.,"dries":.02,"fired":"lime"},
	"lime":{"name":"Kireç","kg":2.2},
	"tin":{"name":"Oluklu sac","kg":2.6},
	"glass":{"name":"Pencere camı","kg":2.},
	"sack":{"name":"Çuval","kg":.15,"burn":.2},
	"can":{"name":"Boş teneke","kg":.05},
	"coal":{"name":"Odun kömürü","kg":.35,"burn":1.3},
	"ash":{"name":"Kül","kg":.1},
	"raw_pot":{"name":"Çiğ çömlek","kg":2.6,"dries":.5,"fired":"clay_pot"},
	"raw_jug":{"name":"Çiğ testi","kg":1.4,"dries":.5,"fired":"clay_jug"},
	"raw_jar":{"name":"Çiğ küp","kg":4.2,"dries":.6,"fired":"clay_jar"},
	"raw_lamp":{"name":"Çiğ kandil","kg":.4,"dries":.3,"fired":"clay_lamp"},
	"raw_brick":{"name":"Çiğ tuğla","kg":1.2,"dries":.6,"fired":"brick"},
	"clay_pot":{"name":"Çömlek","kg":1.8},
	"clay_jug":{"name":"Testi","kg":.7,"holds":1.},
	"clay_jar":{"name":"Küp","kg":2.4},
	"clay_lamp":{"name":"Boş kandil","kg":.25},
	"brick":{"name":"Tuğla","kg":1.},
	"flask":{"name":"Deri matara","kg":.2,"holds":1.},
	# --- Tools and lights ---
	"pitch_axe":{"name":"Ziftli taş balta","kg":1.3,"uses":420,"tool":"axe","power":1.25},
	"iron_axe":{"name":"Dövme balta","kg":1.7,"uses":620,"tool":"axe","power":3.,"steel":1},
	"iron_knife":{"name":"Dövme bıçak","kg":.2,"uses":280,"tool":"knife","power":1.8,"steel":1},
	"stone_hammer":{"name":"Taş çekiç","kg":1.1,"uses":90,"tool":"hammer","power":1.},
	"hammer":{"name":"Çekiç","kg":.9,"uses":900,"tool":"hammer","power":2.4},
	"flint_saw":{"name":"Çakmaktaşı testere","kg":.5,"uses":45,"tool":"saw","power":1.},
	"saw":{"name":"Testere","kg":.7,"uses":500,"tool":"saw","power":2.4,"steel":1},
	"sickle":{"name":"Orak","kg":.5,"uses":400,"tool":"sickle","power":2.,"steel":1},
	"bone_needle":{"name":"Kemik iğne","kg":.01,"uses":50,"tool":"needle","power":1.},
	"needle":{"name":"İğne","kg":.005,"uses":400,"tool":"needle","power":1.5},
	"whetstone":{"name":"Bileği taşı","kg":.6,"uses":20},
	"candle":{"name":"Mum","kg":.12},
	"oil_lamp":{"name":"Kandil","kg":.5},
	"snowshoes":{"name":"Kar raketi","kg":1.6},
	"nailed_bat":{"name":"Çivili sopa","kg":1.2,"uses":160,"tool":"club"},
	"molotov":{"name":"Yanıcı şişe","kg":.35},
	"lasso":{"name":"Kement","kg":.9,"uses":40},
	"sling":{"name":"Sapan","kg":.1,"uses":160},
	"iron_arrow":{"name":"Demir uçlu ok","kg":.05},
	"alarm":{"name":"Teneke alarm","kg":.6},
	# --- Clothes and bags ---
	"straw_hat":{"name":"Hasır şapka","kg":.15,"slot":"hat","cut":"straw","col":"d3bd78","clo":.02,"rain":.35,"shade":.6},
	"reed_cape":{"name":"Hasır yağmurluk","kg":.9,"slot":"coat","cut":"rain","col":"b49a5a","clo":.2,"wind":.35,"rain":.7},
	"sewn_shirt":{"name":"Dikme gömlek","kg":.4,"slot":"top","cut":"shirt","col":"a49478","clo":.27},
	"sewn_pants":{"name":"Dikme pantolon","kg":.7,"slot":"legs","cut":"cargo","col":"7d6f58","clo":.3},
	"moccasins":{"name":"Çarık","kg":.5,"slot":"feet","cut":"sneakers","col":"8a6040","clo":.08,"rain":.25},
	"fur_boots":{"name":"Kürklü çizme","kg":1.4,"slot":"feet","cut":"boots","col":"6d4a30","clo":.2,"rain":.7},
	"leather_pants":{"name":"Deri pantolon","kg":1.5,"slot":"legs","cut":"thermal","col":"5c3f2a","clo":.4,"wind":.8,"rain":.45,"guard":.42},
	"leather_jacket":{"name":"Deri ceket","kg":2.2,"slot":"coat","cut":"jacket","col":"5a3a26","clo":.6,"wind":.9,"rain":.45,"guard":.62},
	"fur_vest":{"name":"Kürk yelek","kg":.9,"slot":"coat","cut":"vest","col":"74563c","clo":.55,"wind":.5,"rain":.2},
	"armguard":{"name":"Deri kolluk","kg":.4,"slot":"hands","cut":"gloves","col":"6d4a30","clo":.05,"guard":.42},
	"cloth_bag":{"name":"Bez çanta","kg":.4,"slot":"back","cut":"satchel","col":"9a8a68","room":7.},
	"pack_basket":{"name":"Küfe","kg":2.,"slot":"back","cut":"bag","col":"8a6a40","room":14.},
	"leather_bag":{"name":"Deri sırt çantası","kg":1.6,"slot":"back","cut":"pack","col":"6b442a","room":18.},
	# --- Food and medicine ---
	"soup":{"name":"Isırgan çorbası","kg":.5,"kcal":190,"litres":.4,"days":1.5,"hot":1,"prot":8,"vit":110},
	"omelette":{"name":"Omlet","kg":.4,"kcal":780,"days":1.5,"prot":46,"vit":24},
	"yogurt":{"name":"Yoğurt","kg":1.05,"litres":.7,"kcal":1000,"days":8.,"empties":"bottle","prot":52,"vit":24},
	"pickles":{"name":"Lahana turşusu","kg":2.2,"kcal":330,"litres":.8,"days":64.,"piece":.2,"leaves":"clay_jar","prot":10,"vit":230},
	"jam":{"name":"Böğürtlen reçeli","kg":1.1,"kcal":1500,"days":60.,"piece":.2,"leaves":"clay_jar","prot":3,"vit":60},
	"rosehip_tea":{"name":"Kuşburnu çayı","kg":1.05,"litres":1.,"kcal":90,"hot":1,"empties":"bottle","cure":["syrup",3.],"vit":170},
	"willow_tea":{"name":"Söğüt kabuğu çayı","kg":1.05,"litres":1.,"hot":1,"empties":"bottle","cure":["painkiller",4.]},
	"thyme_tea":{"name":"Kekik çayı","kg":1.05,"litres":1.,"hot":1,"empties":"bottle","cure":["syrup",8.],"vit":25},
	"dried_mushroom":{"name":"Kuru mantar","kg":.03,"kcal":60,"days":60.,"prot":6,"vit":7},
	"dried_apple":{"name":"Elma kurusu","kg":.03,"kcal":80,"days":60.,"vit":10},
	"poultice":{"name":"Yara lapası","kg":.06,"days":2.},
	"wort_oil":{"name":"Kantaron yağı","kg":.2,"uses":5},
	"splint":{"name":"Atel","kg":.9},
	"soap":{"name":"Sabun","kg":.25,"uses":8},
	# --- What the army left: life/kit.gd ---
	"helmet":{"name":"Çelik başlık","kg":1.4,"slot":"hat","cut":"helmet","col":"56603f","clo":.04,"rain":.5,"guard":.78,"plate":.5,"camo":1},
	"gasmask":{"name":"Gaz maskesi","kg":.7,"slot":"face","cut":"mask","col":"2c312f","clo":.04,"wind":.2},
	"nvg":{"name":"Gece görüş gözlüğü","kg":.6,"slot":"face","cut":"nvg","col":"3a4238","clo":0.},
	"heatgog":{"name":"Termal gözlük","kg":.9,"slot":"face","cut":"heat","col":"33383c","clo":0.},
	"plate_vest":{"name":"Balistik yelek","kg":7.8,"slot":"coat","cut":"plate","col":"545c40","clo":.24,"wind":.35,"rain":.1,"guard":.72,"plate":.68,"camo":1},
	"camo_top":{"name":"Kamuflaj gömlek","kg":.5,"slot":"top","weave":3,"cut":"shirt","col":"5d6644","clo":.3,"wind":.2,"guard":.12,"camo":1},
	"camo_legs":{"name":"Kamuflaj pantolon","kg":.8,"slot":"legs","weave":3,"cut":"cargo","col":"565f3f","clo":.33,"wind":.3,"guard":.28,"camo":1},
	"combat_boots":{"name":"Askerî bot","kg":1.6,"slot":"feet","cut":"boots","col":"2b2723","clo":.15,"rain":.85,"guard":.34},
	"army_pack":{"name":"Askerî sırt çantası","kg":2.6,"slot":"back","cut":"pack","col":"4e573a","room":28.},
	"filter":{"name":"Maske filtresi","kg":.25},
	"batteries":{"name":"Pil takımı","kg":.12},
	"binoculars":{"name":"El dürbünü","kg":.8,"own":1},
	"field_radio":{"name":"Askerî telsiz","kg":1.7,"own":1},
	"medkit":{"name":"Askerî ilk yardım çantası","kg":.9,"uses":4},
	"ration":{"name":"Kumanya","kg":.62,"kcal":1250,"litres":-.05,"piece":.5,"prot":42,"vit":40},
	"carbine":{"name":"Piyade tüfeği","kg":3.6,"uses":1500,"tool":"gun"},
	"smg":{"name":"Makineli tabanca","kg":2.7,"uses":1200,"tool":"gun"},
	"mil_rounds":{"name":"Piyade mermisi","kg":.012},
	"grenade":{"name":"El bombası","kg":.42},
	"bayonet":{"name":"Süngü","kg":.35,"uses":650,"tool":"knife","power":2.2,"steel":1},
	# --- More tools: what each is for stands in life/tools.gd ---
	"pickaxe":{"name":"Kazma","kg":2.8,"uses":800,"tool":"pick","power":2.6,"steel":1},
	"iron_pick":{"name":"Dövme kazma","kg":3.,"uses":520,"tool":"pick","power":2.,"steel":1},
	"sledge":{"name":"Balyoz","kg":4.6,"uses":1400,"tool":"sledge","power":1.},
	"screwdriver":{"name":"Tornavida takımı","kg":.3,"uses":450,"tool":"driver","power":1.},
	"pliers":{"name":"Pense","kg":.3,"uses":700,"tool":"pliers","power":1.},
	"multitool":{"name":"Çok amaçlı çakı","kg":.25,"uses":300,"tool":"knife","power":1.4,"also":{"driver":.7,"pliers":.7},"steel":1},
	"rake":{"name":"Tırmık","kg":1.2,"uses":350,"tool":"rake","power":1.},
	"pitchfork":{"name":"Yaba","kg":1.7,"uses":600,"tool":"fork","power":1.},
	"scythe":{"name":"Tırpan","kg":2.4,"uses":650,"tool":"sickle","power":3.6,"steel":1},
	"tape":{"name":"Koli bandı","kg":.2,"uses":6},
	"chainsaw":{"name":"Motorlu testere","kg":5.4,"uses":260,"tool":"motor"},
	"power_drill":{"name":"Akülü matkap","kg":1.6,"uses":420,"tool":"motor"},
	"grinder":{"name":"Akülü taşlama","kg":2.2,"uses":240,"tool":"motor"},
}
const SLOTS:=["hat","face","neck","top","coat","legs","feet","hands","back"]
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
	# A page is called by its first line, in the tongue of today.
	if item.id=="letter" and item.has("about"):text=Tale.leaf(item.about,item.get("with",{}))[0]
	elif item.has("name"):text=d.as%item.name.to_lower() if d.has("as") else item.name
	match rot(item,today):
		1:text+=" (bayat)"
		2:text+=" (bozuk)"
	if d.has("dries"):text+=" (kuru)" if dry(item,today)>=1. else " (ıslak, %%%d)"%int(dry(item,today)*100.)
	if item.get("hole",0.)>.65:text+=" (delik deşik)"
	elif item.get("hole",0.)>.3:text+=" (yırtık)"
	if item.has("case"):text+=" (%s)"%DEF[item.case].name.to_lower()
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
	if item.has("filter"):text+="  filtre %%%d"%ceili(item.filter*100.)
	if item.has("charge"):text+="  %%%d"%roundi(item.charge*100.)
	if item.id=="bucket":text+="  boş" if item.get("water",0.)<.2 else "  %.0f L"%item.water
	if item.has("wear"):text+="  %%%d"%roundi(item.wear*100.)
	if item.id=="generator" and item.get("petrol",0.)>.05:text+="  %.1f L"%item.petrol
	if item.id=="chainsaw":text+="  boş" if item.get("petrol",0.)<.02 else "  %.2f L"%item.petrol
	if item.id=="canister":text+="  boş" if item.get("petrol",0.)<.05 else "  %.1f L yakıt"%item.petrol
	return text

# 0 good, 1 stale, 2 rotten.
static func rot(item:Dictionary,today:float)->int:
	var days=DEF[item.id].get("days",0.)
	if days<=0. or not item.has("born"):return 0
	var age=(today-item.born)/days
	return 0 if age<.65 else (1 if age<1. else 2)

# How far a piece of wet clay has dried, 0..1.
static func dry(item:Dictionary,today:float)->float:
	return clampf((today-item.get("born",today))/DEF[item.id].dries,0.,1.)

# How whole a garment is: one full of holes warms half as well.
static func whole(item:Dictionary)->float:
	return 1.-item.get("hole",0.)

static func weight(bag:Array)->float:
	var kg=0.
	for i in bag:
		if i.has("fit"):
			# On a strap it hangs from the shoulder, half as heavy.
			if i.fit.has("strap"):kg-=DEF[i.id].kg*.5
			for f in i.fit:kg+=DEF[f].kg
		kg+=(DEF[i.get("case","bottle")].kg+i.full) if i.has("full") else DEF[i.id].kg*i.n*i.get("size",1.)+.75*i.get("petrol",0.)+.9*i.get("vol",0.)+i.get("water",0.)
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
		if absf(i.get("born",0.)-item.get("born",0.))>(.5 if not DEF[i.id].has("dries") else .04) or i.get("size",1.)!=item.get("size",1.) or i.get("name","")!=item.get("name",""):continue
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

# Whatever holds a litre of water and is empty. take_vessel gives what a filled one of it is.
const VESSELS:=["bottle","clay_jug","flask"]
static func vessels(bag:Array)->int:
	var n=0
	for id in VESSELS:n+=count(bag,id)
	return n

static func take_vessel(bag:Array)->Dictionary:
	for id in VESSELS:
		if take(bag,id):return {} if id=="bottle" else {"case":id}
	return {}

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
		out[slot]={"cut":d.cut,"col":Color(worn[slot].get("tint",d.col)),"weave":worn[slot].get("weave",d.get("weave",0))}
	return out
