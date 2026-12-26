extends RefCounted
# Everything that is made by hand. A key is the recipe; what comes out is "gives", or the key
# itself. from: used up, [what, how many]; "water" is counted in litres, salt in pinches.
# need: only has to be there. tool: kinds of tool, each worn a little. bench: only at a
# workbench. fire: beside one that burns. forge: at the smith's fire. turns: the drink in one
# vessel becomes the thing made. RANK below: what the hands must have learned first.
# hours are game hours, after what the same work takes in life.
const ALL:={
	# --- Material ---
	"tow_rope":{"head":"ALET","text":"Çekme halatı ör","from":[["cord",20]],"hours":.8,"note":"Bozuk arabayı çalışana bağlar, eve çekersin"},
	"cord":{"head":"MALZEME","text":"Ot ipi bük","from":[["grass",3]],"hours":.2,"note":"Bağlamak için: balta, ateş çubuğu, barınak"},
	"cord_nettle":{"head":"MALZEME","text":"Isırgandan ip bük","gives":"cord","n":2,"from":[["nettle",3]],"hours":.3,"note":"Isırgan lifi ottan sağlamdır, iki ip çıkar"},
	"thread":{"head":"MALZEME","text":"Isırgandan iplik eğir","n":4,"from":[["nettle",2]],"hours":.4,"note":"Dikiş için ince iplik"},
	"thread_wool":{"head":"MALZEME","text":"Yünden iplik eğir","gives":"thread","n":8,"from":[["wool",1]],"need":["stick"],"hours":.6,"note":"Bir yün sekiz iplik verir"},
	"thread_rag":{"head":"MALZEME","text":"Bezden iplik sök","gives":"thread","n":2,"from":[["rag",1]],"hours":.12,"note":"Acil dikiş için"},
	"cloth":{"head":"MALZEME","text":"Bezleri dikip kumaş yap","from":[["rag",4],["thread",1]],"tool":["needle"],"hours":.4,"note":"Giysi, çanta ve yama olur"},
	"plank":{"head":"MALZEME","text":"Tomruktan tahta biç","n":4,"from":[["log",1]],"tool":["saw"],"hours":.5,"note":"Testereyle bir tomruktan dört tahta"},
	"plank_axe":{"head":"MALZEME","text":"Baltayla tahta yar","gives":"plank","n":2,"from":[["log",1]],"tool":["axe"],"hours":.8,"note":"Testeresiz iki kaba tahta çıkar"},
	"scraped":{"head":"MALZEME","text":"Deriyi kazı","from":[["hide",1]],"tool":["knife"],"hours":1.2,"note":"Eti ve yağı kazınmadan sepi tutmaz"},
	"lace":{"head":"MALZEME","text":"Sırım kes","n":10,"from":[["scraped",1]],"tool":["knife"],"hours":.5,"note":"Kuruyunca büzülür, ipten sıkı bağlar"},
	"pitch":{"head":"MALZEME","text":"Reçineden zift kaynat","from":[["resin",2],["coal",1]],"fire":true,"hours":.3,"note":"Yapıştırır ve su geçirmez"},
	"raw_pot":{"head":"MALZEME","text":"Çömlek biçimle","from":[["clay",2],["grass",1]],"hours":.9,"note":"Yarım gün kurut, sonra fırınla. Islak çömlek fırında patlar"},
	"raw_jug":{"head":"MALZEME","text":"Testi biçimle","from":[["clay",1],["grass",1]],"hours":.7,"note":"Fırınlanınca bir litre su taşır"},
	"raw_jar":{"head":"MALZEME","text":"Küp biçimle","from":[["clay",3],["grass",1]],"hours":1.2,"note":"Turşu ve reçel için kapaklı küp"},
	"raw_lamp":{"head":"MALZEME","text":"Kandil biçimle","n":2,"from":[["clay",1]],"hours":.3,"note":"Fırınlanınca iç yağıyla yanar"},
	"raw_brick":{"head":"MALZEME","text":"Tuğla dök","n":6,"from":[["clay",4],["grass",2]],"hours":.6,"note":"Kurut ve fırınla; tuğla duvar olur"},
	"raw_lime":{"head":"MALZEME","text":"Kireçtaşı kır","from":[["stone",3]],"tool":["hammer"],"hours":.4,"note":"Fırınlanınca kireç olur; kireç çimento yerine geçer"},
	"tin_can":{"head":"MALZEME","text":"Tenekeden sac yap","gives":"tin","from":[["can",12],["nail",6]],"tool":["hammer"],"hours":.7,"note":"Açılıp çakılan on iki teneke bir sac eder"},
	"sack":{"head":"MALZEME","text":"Çuval dik","n":2,"from":[["cloth",2],["thread",1]],"tool":["needle"],"hours":.5,"note":"Toprakla dolunca kum torbası olur"},
	"scrap_can":{"head":"MALZEME","text":"Tenekeleri döv","gives":"scrap","from":[["can",5]],"tool":["hammer"],"hours":.2,"note":"Beş boş teneke bir hurda demir"},
	# --- Tools ---
	"stone_knife":{"head":"ALET","text":"Taş bıçak yont","from":[["flint",1]],"need":["stone"],"hours":.3,"knap":true,"fails":[.12,"Çakmaktaşı yanlış kırıldı, bir daha dene"],"note":"Dal yontar, ağaçtan çıra çıkarır"},
	"fire_drill":{"head":"ALET","text":"Ateş çubuğu yap","from":[["stick",2],["tie",1]],"tool":["knife"],"hours":.5,"note":"İki dalı sürterek ateş: yavaş, yorucu, kuru havada tutar"},
	"stone_axe":{"head":"ALET","text":"Taş balta yap","from":[["flint",1],["stick",1],["tie",2]],"need":["stone"],"tool":["knife"],"hours":1.,"knap":true,"note":"Ağaç keser; on kadar ağaçta kırılır"},
	"pitch_axe":{"head":"ALET","bench":true,"text":"Ziftli taş balta yap","from":[["flint",1],["stick",1],["lace",2],["pitch",1]],"need":["stone"],"tool":["knife"],"hours":1.6,"knap":true,"note":"Sırım ve zift başı oynatmaz: iki kat dayanır"},
	"stone_hammer":{"head":"ALET","text":"Taş çekiç yap","from":[["stone",1],["stick",1],["tie",2]],"hours":.5,"note":"Çivi çakar, demir döver, eşya söker"},
	"flint_saw":{"head":"ALET","bench":true,"text":"Çakmaktaşı testere yap","from":[["flint",2],["stick",1],["pitch",1]],"need":["stone"],"tool":["knife"],"hours":1.4,"knap":true,"note":"Ziftle dizilmiş dişler, tahta biçer"},
	"bone_needle":{"head":"ALET","text":"Kemik iğne yont","from":[["bone",1]],"tool":["knife"],"need":["stone"],"hours":.5,"fails":[.15,"Kemik çatladı, başka parçadan dene"],"note":"Giysi diker, yama yapar"},
	"whetstone":{"head":"ALET","text":"Bileği taşı düzle","from":[["stone",2]],"hours":.6,"knap":true,"note":"Demir bıçak ve baltayı yeniden keskinleştirir"},
	"torch":{"head":"ALET","bench":true,"text":"Meşale sar","from":[["stick",1],["cira",1],["grass",2]],"hours":.1,"extra":{"fuel":1.4},"note":"Çıralı uç bir buçuk saat yanar"},
	"torch_pitch":{"head":"ALET","bench":true,"text":"Ziftli meşale sar","gives":"torch","from":[["stick",1],["rag",1],["pitch",1]],"hours":.12,"extra":{"fuel":2.6},"note":"Ziftli bez iki buçuk saat yanar"},
	"candle":{"head":"ALET","text":"Mum dök","n":2,"from":[["fat",1],["thread",1]],"fire":true,"hours":.3,"extra":{"fuel":4.},"note":"Kapalı yerde dört saat yanar, rüzgâr söndürür"},
	"oil_lamp":{"head":"ALET","text":"Kandili yağla","from":[["clay_lamp",1],["fat",1],["thread",1]],"hours":.08,"extra":{"fuel":8.},"note":"İç yağıyla sekiz saat yanar, bitince yeniden doldur"},
	"stone_hoe":{"head":"ALET","bench":true,"text":"Taş çapa yap","from":[["flint",1],["stick",1],["tie",1]],"need":["stone"],"tool":["knife"],"hours":.6,"knap":true,"note":"Toprağı kabartır, tarla açar"},
	"rake":{"head":"ALET","bench":true,"text":"Tahta tırmık yap","from":[["stick",4],["tie",2]],"tool":["knife"],"hours":.9,"note":"Tarladaki otu ve yaprağı iki kat çabuk temizler"},
	"bucket":{"head":"ALET","bench":true,"text":"Tahta kova oy","from":[["log",1],["tie",2]],"tool":["knife"],"hours":1.6,"note":"On litre su taşır"},
	"flask":{"head":"ALET","bench":true,"text":"Deri matara dik","from":[["leather",1],["thread",2],["pitch",1]],"tool":["needle"],"hours":.8,"note":"Bir litre su taşır, kırılmaz"},
	"snowshoes":{"head":"ALET","bench":true,"text":"Kar raketi ör","from":[["stick",4],["lace",4]],"tool":["knife"],"hours":1.5,"note":"Yanındayken derin karda batmazsın"},
	# --- Hunting and fighting ---
	"club":{"head":"AV","text":"Sopa yont","from":[["stick",2]],"tool":["knife"],"hours":.3,"note":"Zombiyi sersemletir, çabuk kırılır"},
	"strap":{"head":"AV","bench":true,"text":"Silah kayışı dik","from":[["leather",1],["thread",3]],"tool":["needle"],"hours":.5,"note":"Omza asılan tüfek yarı ağırlığında gelir"},
	"gunlamp":{"head":"AV","bench":true,"text":"Feneri silaha bağla","from":[["flashlight",1],["lace",2],["scrap",1]],"tool":["hammer"],"hours":.4,"note":"Namlunun baktığı yeri aydınlatır"},
	"nailed_bat":{"head":"AV","text":"Sopaya çivi çak","from":[["bludgeon",1],["nail",8]],"tool":["hammer"],"hours":.3,"note":"Sopadan çok daha ağır yaralar"},
	"molotov":{"head":"AV","text":"Yanıcı şişe hazırla","from":[["cologne",1],["rag",1]],"hours":.08,"note":"Atıldığı yeri tutuşturur; kuru havada yangın çıkarabilir"},
	"lasso":{"head":"AV","text":"Kement ör","from":[["cord",9]],"hours":.6,"note":"Hayvanı boynundan, zombiyi bacağından yakalar; yük de çeker"},
	"sling":{"head":"AV","text":"Sapan ör","from":[["lace",3],["leather",1]],"tool":["knife"],"hours":.6,"note":"Mermisi yerdeki taş; 24 m'ye kadar"},
	"spear":{"head":"AV","bench":true,"text":"Mızrak yap","from":[["stick",1],["flint",1],["tie",1]],"need":["stone"],"tool":["knife"],"hours":.8,"knap":true,"note":"Yakına sapla ya da 13 m'ye kadar fırlat"},
	"spear_bone":{"head":"AV","text":"Kemik uçlu mızrak yap","gives":"spear","from":[["stick",1],["bone",1],["tie",1]],"tool":["knife"],"hours":.7,"extra":{"left":40,"name":"Kemik mızrak","sharp":.85},"note":"Masasız yapılır, taş uçludan çabuk körelir"},
	"bow":{"head":"AV","bench":true,"text":"Yay yont","from":[["stick",2],["tie",3]],"tool":["knife"],"hours":2.,"note":"30 m'ye kadar; ok gerekir"},
	"arrow":{"head":"AV","bench":true,"text":"3 ok yont","from":[["stick",1],["flint",1],["tie",1]],"need":["stone"],"tool":["knife"],"hours":.6,"knap":true,"n":3,"note":"Tüysüz ok yalpalar, yakından at"},
	"arrow_bone":{"head":"AV","bench":true,"text":"4 kemik uçlu ok yont","gives":"arrow","from":[["stick",1],["bone",1],["tie",1]],"tool":["knife"],"hours":.7,"n":4,"note":"Çakmaktaşı bulamayınca"},
	"fletched":{"head":"AV","text":"3 oka tüy bağla","from":[["arrow",3],["feather",3]],"tool":["knife"],"hours":.3,"n":3,"note":"Tüylü ok düz uçar"},
	"snare":{"head":"AV","text":"Tuzak ilmeği bağla","from":[["stick",2],["tie",1]],"hours":.25,"note":"Tavşan izinin üstüne kur, sen yokken tutar"},
	"alarm":{"head":"AV","text":"Teneke alarm bağla","from":[["can",3],["cord",1],["stick",2]],"hours":.2,"note":"Kapının önüne ger: zombi çarpınca uyanırsın"},
	"rod":{"head":"AV","bench":true,"text":"Olta yap","from":[["stick",2],["cord",2]],"tool":["knife"],"hours":.6,"note":"Ucunda yontulmuş kanca. Yem: solucan, et, meyve"},
	"basket":{"head":"AV","bench":true,"text":"Balık sepeti ör","from":[["stick",6],["cord",2]],"tool":["knife"],"hours":1.4,"note":"Kıyıya bırak, balık kendi girer"},
	# --- Clothes and bags ---
	"sweater":{"head":"GİYSİ","text":"Yün kazak ör","from":[["wool",4]],"need":["stick"],"hours":5.,"note":"Islanınca bile sıcak tutar"},
	"scarf":{"head":"GİYSİ","text":"Yün atkı ör","from":[["wool",1]],"need":["stick"],"hours":1.5,"note":"Boynu ve göğsü korur"},
	"beanie":{"head":"GİYSİ","text":"Yün bere ör","from":[["wool",1]],"need":["stick"],"hours":1.2,"note":"Isının çoğu baştan kaçar"},
	"blanket":{"head":"GİYSİ","text":"Yün battaniye ör","from":[["wool",6]],"need":["stick"],"hours":6.,"note":"Gece ayazında uyutur"},
	"straw_hat":{"head":"GİYSİ","text":"Hasır şapka ör","from":[["reed",6]],"hours":.9,"note":"Yazın güneşten korur, hafif yağmuru tutar"},
	"reed_cape":{"head":"GİYSİ","text":"Hasır yağmurluk ör","from":[["reed",12],["cord",2]],"hours":1.8,"note":"Sazdan pelerin: yağmur üstünden akar"},
	"sewn_shirt":{"head":"GİYSİ","bench":true,"text":"Gömlek dik","from":[["cloth",2],["thread",3]],"tool":["needle"],"hours":1.4,"note":"Kendi kumaşından"},
	"sewn_pants":{"head":"GİYSİ","bench":true,"text":"Pantolon dik","from":[["cloth",3],["thread",4]],"tool":["needle"],"hours":1.8,"note":"Kalın bez, iki kat diz"},
	"moccasins":{"head":"GİYSİ","text":"Çarık dik","from":[["leather",1],["lace",2]],"tool":["knife"],"hours":.8,"note":"Tek parça deri, sırımla büzülür"},
	"fur_boots":{"head":"GİYSİ","bench":true,"text":"Kürklü çizme dik","from":[["leather",2],["pelt",2],["lace",2]],"tool":["needle"],"hours":2.4,"note":"En sıcak ayakkabı, karda kuru tutar"},
	"leather_pants":{"head":"GİYSİ","bench":true,"text":"Deri pantolon dik","from":[["leather",3],["thread",4]],"tool":["needle"],"hours":3.,"note":"Rüzgârı keser, ısırığı zorlaştırır"},
	"leather_jacket":{"head":"GİYSİ","bench":true,"text":"Deri ceket dik","from":[["leather",4],["thread",5]],"tool":["needle"],"hours":4.,"note":"Zombi dişine karşı en iyi üstlük"},
	"hide_coat":{"head":"GİYSİ","bench":true,"text":"Deri kaban dik","from":[["hide",3],["tie",4]],"tool":["knife"],"hours":4.,"note":"Kürkü içinde ham deri: çok sıcak, ağır"},
	"fur_vest":{"head":"GİYSİ","bench":true,"text":"Kürk yelek dik","from":[["pelt",5],["thread",3]],"tool":["needle"],"hours":1.6,"note":"Kolları serbest, göğsü sıcak"},
	"fur":{"head":"GİYSİ","bench":true,"text":"Kalpak dik","from":[["pelt",2],["tie",1]],"tool":["knife"],"hours":.8,"note":"Başı sıcak tutar"},
	"gloves":{"head":"GİYSİ","bench":true,"text":"Eldiven dik","from":[["pelt",1],["tie",1]],"tool":["knife"],"hours":.6,"note":"Eli ayazdan ve dikenden korur"},
	"armguard":{"head":"GİYSİ","text":"Deri kolluk bağla","from":[["leather",1],["lace",2]],"tool":["knife"],"hours":.6,"note":"Eli ve bileği ısırıktan korur"},
	"cloth_bag":{"head":"GİYSİ","text":"Bez çanta dik","from":[["cloth",2],["thread",2]],"tool":["needle"],"hours":.8,"note":"Yedi kilo taşır"},
	"pack_basket":{"head":"GİYSİ","text":"Küfe ör","from":[["withy",10],["cord",3]],"tool":["knife"],"hours":2.2,"note":"Sırtta dal sepet, on dört kilo taşır"},
	"leather_bag":{"head":"GİYSİ","bench":true,"text":"Deri sırt çantası dik","from":[["leather",4],["lace",3],["thread",4]],"tool":["needle"],"hours":3.4,"note":"On sekiz kilo taşır, yağmur geçirmez"},
	# --- Kitchen ---
	"flour":{"head":"OCAK","text":"Un öğüt","from":[["wheat",1]],"need":["stone"],"hours":.4,"note":"İki taş arasında; ekmek olur"},
	"soup":{"head":"OCAK","text":"Isırgan çorbası pişir","n":2,"from":[["nettle",4],["water",1]],"need":["kettle"],"fire":true,"hours":.4,"note":"İlkbaharda, tarladan önce karın doyurur"},
	"omelette":{"head":"OCAK","text":"Omlet pişir","from":[["egg",3],["fat",1]],"need":["kettle"],"fire":true,"hours":.15,"note":"Yağlı ve doyurucu"},
	"yogurt":{"head":"OCAK","text":"Yoğurt mayala","turns":["milk"],"from":[],"need":["kettle"],"fire":true,"hours":.5,"note":"Süt bir günde bozulur, yoğurt bir hafta dayanır"},
	"cheese_made":{"head":"OCAK","text":"Peynir yap","gives":"cheese","n":2,"from":[["milk",2],["salt",2]],"need":["kettle"],"fire":true,"hours":.8,"note":"İki litre sütten yarım kilo"},
	"pickles":{"head":"OCAK","text":"Turşu kur","from":[["cabbage",1],["salt",3],["water",1],["clay_jar",1]],"hours":.4,"note":"Kışın sebzesi: iki yıl bozulmaz, küpü geri kalır"},
	"jam":{"head":"OCAK","text":"Reçel kaynat","from":[["berries",5],["honey",1],["clay_jar",1]],"need":["kettle"],"fire":true,"hours":.8,"note":"Böğürtlen iki günde çürür, reçeli yıl boyu durur"},
	"linden_tea":{"head":"OCAK","text":"Ihlamur demle","turns":["dirty_water","clean_water"],"from":[["linden",1]],"need":["kettle"],"fire":true,"hours":.15,"note":"Sakinleştirir, gergin geceyi yumuşatır"},
	"rosehip_tea":{"head":"OCAK","text":"Kuşburnu çayı demle","turns":["dirty_water","clean_water"],"from":[["rosehip",2]],"need":["kettle"],"fire":true,"hours":.15,"note":"İçini ısıtır, soğuk algınlığını yumuşatır"},
	# --- Medicine ---
	"poultice":{"head":"İLAÇ","text":"Civanperçemi lapası ez","n":2,"from":[["yarrow",2]],"need":["stone"],"hours":.1,"note":"Kanı durdurur, yarayı temizler"},
	"wort_oil":{"head":"İLAÇ","text":"Kantaron yağı hazırla","from":[["wort",3],["fat",1]],"fire":true,"hours":.4,"note":"Yanık ve kapanmayan yara çabuk iyileşir"},
	"willow_tea":{"head":"İLAÇ","text":"Söğüt kabuğu çayı demle","turns":["dirty_water","clean_water"],"from":[["willow_bark",2]],"need":["kettle"],"fire":true,"hours":.25,"note":"Ağrıyı birkaç saat hafifletir"},
	"thyme_tea":{"head":"İLAÇ","text":"Kekik çayı demle","turns":["dirty_water","clean_water"],"from":[["thyme",2]],"need":["kettle"],"fire":true,"hours":.15,"note":"Öksürüğü yumuşatır, soğuk algınlığını kısaltır"},
	"splint":{"head":"İLAÇ","text":"Atel hazırla","from":[["stick",2],["rag",2]],"hours":.1,"note":"Burkulan bacağı sabitler, iki kat çabuk iyileştirir"},
	"soap":{"head":"İLAÇ","text":"Sabun kaynat","from":[["fat",2],["ash",3],["water",1]],"need":["kettle"],"fire":true,"hours":1.2,"note":"Yarayı suyla yıkamaktan çok daha temiz"},
	# --- Iron ---
	"nail":{"head":"DEMİR","forge":true,"text":"Çivi döv","n":16,"from":[["scrap",1],["coal",1]],"tool":["hammer"],"hours":.6,"note":"Tahta duvar ve çivili sopa ister"},
	"mesh":{"head":"DEMİR","forge":true,"text":"Kafes tel ör","from":[["scrap",4],["coal",3]],"tool":["hammer","pliers"],"hours":1.8,"note":"Tel çitin iki metresi"},
	"barbed":{"head":"DEMİR","forge":true,"text":"Dikenli tel bük","from":[["scrap",2],["coal",1]],"tool":["hammer","pliers"],"hours":1.,"note":"Tel çitin üstüne gerilir"},
	"needle":{"head":"DEMİR","forge":true,"text":"İğne çek","from":[["scrap",1],["coal",1]],"tool":["hammer"],"hours":.4,"note":"Kemik iğneden çok daha uzun dayanır"},
	"hammer":{"head":"DEMİR","forge":true,"text":"Çekiç döv","from":[["scrap",3],["stick",1],["coal",3]],"tool":["hammer"],"hours":1.2,"note":"Demir işini ve çivi çakmayı hızlandırır"},
	"iron_knife":{"head":"DEMİR","forge":true,"text":"Bıçak döv","from":[["scrap",1],["stick",1],["lace",1],["coal",2]],"tool":["hammer"],"hours":1.4,"note":"Taş bıçaktan keskin, bilenir"},
	"sickle":{"head":"DEMİR","forge":true,"text":"Orak döv","from":[["scrap",2],["stick",1],["coal",2]],"tool":["hammer"],"hours":1.4,"note":"Hasat ve ot biçmek yarı zamanda biter"},
	"crowbar":{"head":"DEMİR","forge":true,"text":"Levye döv","from":[["scrap",5],["coal",4]],"tool":["hammer"],"hours":1.6,"note":"Kapı zorlar, eşya söker, kafa kırar"},
	"arrow_iron":{"head":"DEMİR","forge":true,"text":"6 demir uçlu ok yap","n":6,"gives":"iron_arrow","from":[["stick",2],["scrap",1],["feather",6],["thread",2],["coal",1]],"tool":["hammer","knife"],"hours":1.2,"note":"Düz uçar, derin saplanır"},
	"spear_iron":{"head":"DEMİR","forge":true,"text":"Demir uçlu mızrak yap","gives":"spear","from":[["stick",1],["scrap",2],["tie",2],["coal",2]],"tool":["hammer","knife"],"hours":1.4,"extra":{"left":260,"name":"Demir mızrak","sharp":1.3},"note":"Taş uçludan dört kat uzun dayanır"},
	"iron_axe":{"head":"DEMİR","forge":true,"text":"Balta döv","from":[["scrap",4],["stick",1],["coal",5]],"tool":["hammer"],"hours":2.4,"note":"Taş baltadan üç kat hızlı keser"},
	"iron_hoe":{"head":"DEMİR","forge":true,"text":"Çapa döv","gives":"hoe","from":[["scrap",3],["stick",1],["coal",4]],"tool":["hammer"],"hours":1.8,"note":"Tarla taş çapadan iki kat çabuk açılır"},
	"saw":{"head":"DEMİR","forge":true,"text":"Testere döv","from":[["scrap",3],["stick",1],["coal",4]],"tool":["hammer"],"hours":2.6,"note":"Bir tomruktan dört düzgün tahta"},
	"iron_pick":{"head":"DEMİR","forge":true,"text":"Kazma döv","from":[["scrap",4],["stick",1],["coal",4]],"tool":["hammer"],"hours":2.2,"note":"Kaya kırar, kütük söker; taş elde etmenin çabuk yolu"},
	"sledge":{"head":"DEMİR","forge":true,"text":"Balyoz döv","from":[["scrap",8],["stick",1],["coal",6]],"tool":["hammer"],"hours":2.8,"note":"Duvar yıkar, mobilya parçalar; çok ağır"},
	"pitchfork":{"head":"DEMİR","forge":true,"text":"Yaba döv","from":[["scrap",2],["stick",1],["coal",3]],"tool":["hammer"],"hours":1.6,"note":"Gübreyi ve otu çabuk taşır, uzağa saplar"},
	"scythe":{"head":"DEMİR","forge":true,"text":"Tırpan döv","from":[["scrap",3],["stick",2],["coal",5]],"tool":["hammer"],"hours":2.6,"note":"Ot ve ekin oraktan çok daha çabuk biçilir"},
	"pliers":{"head":"DEMİR","forge":true,"text":"Pense döv","from":[["scrap",2],["coal",2]],"tool":["hammer"],"hours":1.4,"note":"Araba ve cihaz işini çabuklaştırır"},
	"screwdriver":{"head":"DEMİR","forge":true,"text":"Tornavida döv","from":[["scrap",1],["stick",1],["coal",1]],"tool":["hammer"],"hours":.8,"note":"Cihazlardan daha çok sağlam parça çıkarır"},
	# --- Electronics ---
	# The small parts come first: they are what burns when a joint goes wrong (life/gadgets.gd).
	"solder_iron":{"head":"ELEKTRİK","text":"Havya yap","from":[["wire",1],["scrap",1],["stick",1]],"tool":["hammer"],"hours":.6,"note":"Lehim yapar; devre işlerinin hepsi bunu ister"},
	"fix_flashlight":{"head":"ELEKTRİK","bench":true,"text":"El fenerini onar","gives":"flashlight","from":[["chip",1],["bulb",1],["dead_flashlight",1]],"tool":["solder"],"hours":.3,"fails":[.2,"Parça ısıdan yandı, bir daha dene"],"note":"Ampul ve bir küçük parça değişir"},
	"flashlight_built":{"head":"ELEKTRİK","bench":true,"text":"El feneri yap","gives":"flashlight","from":[["chip",2],["bulb",1],["wire",1],["can",1]],"tool":["solder"],"hours":.8,"fails":[.2,"Parça ısıdan yandı, bir daha dene"],"note":"Teneke gövdeli, kendi elinden"},
	"fix_heater":{"head":"ELEKTRİK","bench":true,"text":"Elektrikli sobayı onar","gives":"heater","from":[["chip",1],["wire",1],["dead_heater",1]],"tool":["solder"],"hours":.6,"fails":[.18,"Parça ısıdan yandı, bir daha dene"],"note":"Kopmuş rezistans telini yeniler"},
	"lure":{"head":"ELEKTRİK","bench":true,"text":"Ses tuzağı kur","from":[["chip",2],["solder",1],["wire",1],["can",1]],"tool":["solder"],"hours":.7,"fails":[.18,"Devre ötmedi, bir parça yandı"],"note":"Bırak ve uzaklaş: öter, zombileri kendine çeker"},
	"circuit":{"head":"ELEKTRİK","bench":true,"text":"Devre kartı diz","from":[["chip",3],["solder",1],["wire",1]],"tool":["solder"],"hours":.8,"fails":[.2,"Kısa devre oldu, bir parça yandı"],"note":"Karmaşık cihazların kalbi"},
	"dynamo":{"head":"ELEKTRİK","bench":true,"text":"El dinamosu yap","from":[["chip",1],["wire",2],["scrap",2],["solder",1]],"tool":["solder","hammer"],"hours":1.4,"note":"Kolu çevirince telsiz dolar, jeneratör gerekmez"},
	"fix_radio":{"head":"ELEKTRİK","bench":true,"text":"Telsizi onar","gives":"radio","from":[["chip",2],["solder",1],["dead_radio",1]],"tool":["solder"],"hours":.8,"fails":[.18,"Parça ısıdan yandı, bir daha dene"],"extra":{"charge":.3},"note":"Hava raporu ve sesler geri gelir"},
	"fix_coolbox":{"head":"ELEKTRİK","bench":true,"text":"Mini buzdolabını onar","gives":"coolbox","from":[["chip",2],["hose",1],["solder",1],["dead_coolbox",1]],"tool":["solder"],"hours":1.4,"fails":[.18,"Parça ısıdan yandı, bir daha dene"],"note":"Elektrik bulunca yiyecek sekiz kat dayanır"},
	"sensor":{"head":"ELEKTRİK","bench":true,"text":"Hareket alarmı yap","from":[["circuit",1],["chip",2],["solder",1],["wire",1]],"tool":["solder"],"hours":1.2,"fails":[.15,"Devre yandı, baştan başla"],"note":"Altı metre çevresine zombi girince öter, uyandırır"},
	"fix_generator":{"head":"ELEKTRİK","bench":true,"text":"Jeneratörü onar","gives":"generator","from":[["chip",2],["wire",2],["oil",1],["dead_generator",1]],"tool":["solder","wrench"],"hours":2.6,"fails":[.15,"Regülatör yandı, bir parça daha gerek"],"extra":{"wear":.55,"petrol":0.},"note":"Sargısı yenilenir, motoru yağlanır"},
	"radio_built":{"head":"ELEKTRİK","bench":true,"text":"El telsizi yap","gives":"radio","from":[["circuit",1],["chip",3],["solder",2],["wire",1]],"tool":["solder"],"hours":2.4,"fails":[.15,"Devre yandı, baştan başla"],"extra":{"charge":.2},"note":"Kendi devrenden bir alıcı"},
	"solar_panel":{"head":"ELEKTRİK","bench":true,"text":"Güneş paneli yap","gives":"solar","from":[["circuit",1],["cell",6],["solder",2],["wire",2],["plank",2]],"tool":["solder"],"hours":3.,"note":"Sessiz elektrik: gündüz üretir, akü takılırsa gece de yeter"},
	"generator_built":{"head":"ELEKTRİK","bench":true,"text":"Jeneratör kur","gives":"generator","from":[["circuit",2],["scrap",30],["wire",4],["belt",1],["oil",1]],"tool":["solder","wrench"],"hours":7.,"extra":{"wear":.8,"petrol":0.},"note":"Hurdadan motor ve sargı: elektronik ustalığının son adımı"}}

# From which step on a thing can be made; what is not here anybody can do. The first ones of
# each step are named when it is reached.
const RANK:={
	"fire_drill":1,"stone_axe":1,"torch":1,"bone_needle":1,"thread":1,"thread_wool":1,"cloth":1,"plank":1,"plank_axe":1,"scraped":1,"whetstone":1,"stone_hoe":1,"candle":1,"raw_lamp":1,"oil_lamp":1,"raw_jug":1,"snare":1,"spear_bone":1,"rod":1,"reed_cape":1,
	"bow":2,"arrow":2,"spear":2,"lace":2,"pitch":2,"raw_pot":2,"torch_pitch":2,"bucket":2,"arrow_bone":2,"sling":2,"lasso":2,"basket":2,"moccasins":2,"cloth_bag":2,"pack_basket":2,"beanie":2,"scarf":2,"gloves":2,"fur":2,"armguard":2,"strap":2,"gunlamp":2,"nail":2,"needle":2,"hammer":2,"nailed_bat":2,
	"pitch_axe":3,"flint_saw":3,"molotov":3,"tow_rope":2,"fletched":3,"sweater":3,"iron_knife":3,"raw_brick":3,"raw_jar":3,"flask":3,"snowshoes":3,"blanket":3,"sewn_shirt":3,"sewn_pants":3,"fur_vest":3,"sickle":3,"crowbar":3,
	"spear_iron":4,"arrow_iron":4,"leather_bag":4,"hide_coat":4,"fur_boots":4,"leather_pants":4,"iron_hoe":4,
	"rake":2,"screwdriver":3,"pliers":4,"pitchfork":4,"iron_pick":4,"sledge":5,"scythe":5,
	"iron_axe":5,"saw":5,"leather_jacket":5,
	"solder_iron":1,"fix_flashlight":1,"flashlight_built":2,"fix_heater":2,"lure":2,"circuit":3,"dynamo":3,"fix_radio":3,"fix_coolbox":4,"sensor":4,"fix_generator":5,"radio_built":5,"solar_panel":6,"generator_built":8,
	"sack":1,"raw_lime":2,"tin_can":2,"mesh":4,"barbed":4,
	"yogurt":1,"pickles":1,"cheese_made":2,"jam":2,"wort_oil":1,"soap":1}

# The skill a thing is made with, and which it teaches.
static func skill(id:String)->String:
	return {"OCAK":"cook","İLAÇ":"care","ELEKTRİK":"electro"}.get(ALL[id].head,"craft")

static func gives(id:String)->String:
	return ALL[id].get("gives",id)

# The recipe a thing comes from, "" when it is not made by hand.
static func maker(item:String)->String:
	if ALL.has(item) and gives(item)==item:return item
	for id in ALL:
		if gives(id)==item:return id
	return ""
