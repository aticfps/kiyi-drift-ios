extends RefCounted
# Who lived in a house, and the one thing they put away before the end. world/tales.gd says
# how it ended; this says to whom. The people show in their furniture, three things in the
# rooms tell of them when he looks closely, and whoever has understood all three knows how
# their last day went and where to look. Every house always tells the same.
const Tales=preload("res://world/tales.gd")
# rooms: furniture by kind of room, before anything else gets a place.
# clues: [what it is found at, what he sees, what it is called on the page]
# ends: how it went, by what became of the house: gone, stood their ground, or sick
# hide: [where it is, the furniture it is behind or under, what is in it]
# {a} and {b} are first names, {f} is the family's (names()).
const FOLK:={
	"young":{"who":"Anne, baba, iki çocuk","rooms":{"sleep":["crib","toybox"],"way":["pram"],"sit":["toybox","basket"],"work":["pram"]},
		"clues":[["toybox","Kapağın içinde boya kalemiyle iki isim: {a} ve {b}. İkincinin baş harfi ters yazılmış.","Oyuncak kutusu"],["crib","Beşiğin yatağı duruyor, battaniyesi yok. Kenarında dişle kemirilmiş bir iz.","Beşik"],["pram","Bebek arabasının tekeri kırık. Birisi telle bağlamış, yine kopmuş.","Bebek arabası"]],
		"ends":{"gone":"Araba yetişmedi. Battaniyeyi alıp bebeği kucakta taşımışlar, {a} önde yürümüş.","stood":"Çocuklara oyun demişler: ses çıkaran kaybeder. Oyun on iki gün sürmüş.","sick":"Önce {b} ateşlenmiş. Kimse odadan çıkmamış."},
		"hide":["Beşiğin altındaki gevşek döşeme tahtası","crib",[["syrup",1],["antibiotic",1],["honey",1],["blanket",1]]]},
	"old":{"who":"Kırk yıldır aynı evde iki yaşlı","rooms":{"sit":["standclock","sewing","armchair"],"sleep":["wheelchair","sewing"],"way":["standclock"]},
		"clues":[["standclock","Saat 04.10'da durmuş. Kurma anahtarı üstünde, bir daha çeviren olmamış.","Duvar saati"],["sewing","Makinede yarım kalmış bir kazak yaması. İplik hâlâ iğnede, renk tutmuyor.","Dikiş makinesi"],["wheelchair","Kolunda iki kişilik bir tahliye kartı asılı. Yalnız birinin adı yazılmış.","Tekerlekli sandalye"]],
		"ends":{"gone":"Kart tek kişilikmiş aslında. Gece ikisi birden, sandalyesiz, yürüyerek gitmişler.","stood":"'Biz bu evde yaşlandık' demişler görevliye. Kapıyı içeriden kapatmışlar.","sick":"{a} hastalanınca {b} saati kurmayı bırakmış. Sonrası yazılı değil."},
		"hide":["Saatin sarkaç dolabı","standclock",[["apricot",2],["linden",2],["cologne",1],["knife",1]]]},
	"nurse":{"who":"Gece vardiyasında çalışan bir hemşire","rooms":{"sit":["instruments"],"sleep":["instruments","mirror"],"work":["wheelchair"],"way":["wheelchair","mirror"]},
		"clues":[["instruments","Aletler kaynatılıp havluya dizilmiş. Yanında sekiz isimlik bir liste; altısının üstü çizili.","Alet masası"],["mirror","Aynaya rujla yazılmış: 'Uyuma. 02.00 pansuman.'","Ayna"],["wheelchair","Sandalyede hastane battaniyesi. Hastaları eve taşımış.","Tekerlekli sandalye"]],
		"ends":{"gone":"Son iki hastayı da yola çıkarmış. {a} {f} listeyi masada bırakıp arkalarından gitmiş.","stood":"Hastane kapanınca burayı hastane yapmış. Kapının önünü kendi yığmış.","sick":"Listenin dokuzuncu satırına kendi adını yazmış: {a} {f}."},
		"hide":["Alet masasının çift tabanı","instruments",[["antibiotic",2],["painkiller",2],["bandage",4]]]},
	"mechanic":{"who":"Eli yağlı, kapısı açık bir tamirci","rooms":{"sit":["toolchest","radio"],"work":["toolchest","tyres"],"way":["bike"],"sleep":["toolchest","radio"]},
		"clues":[["toolchest","Çekmeceler sırayla dizilmiş, yalnız 13'lük anahtarın yeri boş.","Takım dolabı"],["bike","Çocuk boyuna indirilmiş bir bisiklet, boyası yeni. Selesinde {b} yazıyor.","Bisiklet"],["radio","Kadranın yanına bir pusula sıkıştırılmış: 'Pili çıkardım, dönünce lazım.'","Radyo"]],
		"ends":{"gone":"Bütün sokağın arabasını çalıştırmış, kendininki en sona kalmış. {b} sonuncu arabaya binmiş.","stood":"13'lük anahtarla pencereleri tek tek sıkmış. Dışarı bir daha çıkmamış.","sick":"Bisiklet {b} iyileşince verilecekmiş. Kurdelesi hâlâ üstünde."},
		"hide":["Takım dolabının arkası","toolchest",[["wrench",1],["canister",1],["wire",2],["valve",1]]]},
	"teacher":{"who":"Bütün çocukları tanıyan bir öğretmen","rooms":{"sit":["books","piano"],"sleep":["books"],"work":["whiteboard","books"],"way":["whiteboard"]},
		"clues":[["books","Raftaki defterlerin sırtında çocuk isimleri. On dokuz defter; sonuncusu {a}.","Kitaplık"],["piano","Kapağında kolay bir parça açık, parmak numaraları kurşun kalemle yazılmış.","Piyano"],["whiteboard","Tahtada bir ödev duruyor: 'Yarın ne yapacağını yaz.'","Yazı tahtası"]],
		"ends":{"gone":"On dokuz çocuğu sayıp otobüse bindirmiş. Yirminci koltuk onunmuş.","stood":"Okul kapanınca ders bu evde sürmüş. Perdeler çekili, sesler kısık.","sick":"Son defterde tek satır var: 'Öğretmenimiz bugün gelmedi.'"},
		"hide":["Kitaplığın arka sırası","books",[["novel",2],["book",2],["chocolate",1],["matches",2]]]},
	"tailor":{"who":"Mahalleye kıyafet diken bir terzi","rooms":{"sit":["sewing","mirror"],"sleep":["mirror","basket"],"work":["sewing","basket"],"way":["mirror"],"eat":["basket"]},
		"clues":[["sewing","İğnenin altında kalın bir kumaş: kışlık, hepsi aynı renk, kapüşonlu.","Dikiş makinesi"],["mirror","Aynanın kenarına ölçüler iğnelenmiş. Biri çok küçük: '{b}, 4 yaş, büyür diye bol'.","Boy aynası"],["basket","Sepette on bir eldiven var, hepsi sol el. Sağları bir yere gitmiş.","Sepet"]],
		"ends":{"gone":"Son gece herkese kışlık yetiştirmiş. Kendi paltosu askıda kalmış.","stood":"Kumaş bitince perdeleri kesmiş. Pencereler o yüzden tahtalı.","sick":"Son diktikleri kıyafet değil, maske. Yirmi tane, biri yarım."},
		"hide":["Aynanın arkasındaki boşluk","mirror",[["cloth",3],["thread",2],["gloves",1],["blanket",1]]]},
	"musician":{"who":"Geceleri çalan bir müzisyen","rooms":{"sit":["piano","radio","luggage"],"sleep":["luggage","radio"],"work":["piano"],"way":["luggage"]},
		"clues":[["piano","Tuşların üstünde bir mum erimiş. Elektrik gidince de çalmış.","Piyano"],["radio","Kadranda eski bir müzik yayınının yeri işaretli. Yanında not: '{a} saat 9'da dinler.'","Radyo"],["luggage","Bavulda konser kıyafeti ve ayakkabı. Altında tek kişilik bir bilet, tarihi geçmiş.","Bavul"]],
		"ends":{"gone":"Bileti {a} için almış. Kendisi son parçayı bitirip yürüyerek çıkmış.","stood":"Çalmayı bırakmamış; sesi duyan gelirmiş. Yalnız insanlar gelmemiş.","sick":"Yan odadaki duyup uyusun diye çalmış. Son sayfa çevrilmemiş."},
		"hide":["Piyanonun alt kapağı","piano",[["chocolate",2],["tea_bag",3],["batteries",1],["cologne",1]]]},
	"gardener":{"who":"Bahçesiyle yaşayan biri","rooms":{"sit":["potplant","basket"],"eat":["washtub","basket"],"sleep":["potplant"],"way":["potplant","broom"],"work":["washtub","broom"]},
		"clues":[["potplant","Saksı kurumuş ama etiketi okunuyor: '{a} dikti, ilk yaprak mayısta.'","Saksı"],["basket","Sepetin dibinde tohum zarfları. Her birinin üstünde bir yıl, sonuncusu bu değil, gelecek yıl.","Sepet"],["washtub","Leğende toprak var. Bahçeye çıkamayınca içeride ekmeyi denemiş.","Leğen"]],
		"ends":{"gone":"Tohumları bölüp yarısını bırakmış: 'Kim bulursa eksin.'","stood":"Bahçe elden gidince evin içini ekmiş. Üç hasat almış.","sick":"Bitkiler ondan bir hafta fazla dayanmış."},
		"hide":["Saksının altındaki kutu","potplant",[["wheat",4],["potato",4],["honey",1],["linden",1]]]},
	"champion":{"who":"Eski bir bisiklet yarışçısı","rooms":{"sit":["trophies","bike"],"way":["bike"],"sleep":["mirror","basket"],"work":["bike","trophies"]},
		"clues":[["trophies","Kupaların yılları birbirini izliyor, sonra dokuz yıl boşluk. Sonuncusu üçüncülük, en öne o konmuş.","Kupa dolabı"],["bike","Lastikler basılı, zincir yağlı. Gidonda bir harita ve kurşun kalemle bir yol.","Bisiklet"],["mirror","Aynanın köşesinde bir fotoğraf: iki kişi, tek bisiklet. Arkasında '{a} ile, son etap'.","Ayna"]],
		"ends":{"gone":"Haber taşımış: kasabadan kasabaya, yedi gün. Yedek bisikleti burada kalmış.","stood":"Yol kapanınca pedalı dinamoya bağlamış. Radyoyu bacaklarıyla çalıştırmış.","sick":"Haritadaki yol hastaneye gidiyor. İki kez gidip gelmiş, üçüncüde kalmış."},
		"hide":["Kupa dolabının üst rafı","trophies",[["patch",1],["walnut",4],["bandage",2],["flashlight",1]]]},
	"vet":{"who":"Hayvanları bırakamayan bir veteriner","rooms":{"sit":["cages","basket"],"work":["cages","washtub"],"sleep":["basket"],"eat":["washtub"],"way":["basket"]},
		"clues":[["cages","Kafeslerin kapağı açık, hepsi içeriden değil, elle açılmış.","Kafesler"],["basket","Sepette kısa tüyler ve küçük bir battaniye. Etiketinde bir isim: {b}.","Sepet"],["washtub","Leğenin yanında yarım kalıp sabun ve bir tasma. Tasma kesilmiş.","Leğen"]],
		"ends":{"gone":"Alabildiğini almış, alamadıklarına kapıyı açmış.","stood":"{b} geceleri hırlayınca uyanıyorlarmış. İlk giden o olmuş.","sick":"Hastalık hayvanlara geçmemiş. Son notu bu: 'Onlara bulaşmıyor.'"},
		"hide":["Kafeslerin altındaki dolap","cages",[["antibiotic",1],["bandage",3],["cologne",1],["cord",2]]]}}
const ORDER:=["young","old","nurse","mechanic","teacher","tailor","musician","gardener","champion","vet"]
const HOMES:=["house"]
const FIRST:=["Ellie","Sam","Rose","Peter","Lily","Jack","Emma","Tom","Grace","Ben","Anna","Leo","Nell","Hugo","Ivy","Oscar","Maud","Finn"]
const LAST:=["Harlow","Whitlock","Carter","Moss","Lindqvist","Novak","Fischer","Bell","Granger","Marsh","Holt","Ashby","Keller","Doyle","Penrose","Vance","Sutter","Merrick","Hale","Lockwood"]
const GROUP:={"left":"gone","fled":"gone","looted":"gone","camp":"gone","stood":"stood","sick":"sick"}

static func of(s:Dictionary)->String:
	if not s.get("use","") in HOMES or s.has("lived") or s.has("cabin"):return ""
	return ORDER[posmod(hash(int(s.seed)*41+3),ORDER.size())]

# {"a","b","f"}: two first names and the family's.
static func names(s:Dictionary)->Dictionary:
	var h=posmod(hash(int(s.seed)*59+17),1000000)
	var a=h%FIRST.size()
	return {"a":FIRST[a],"b":FIRST[(a+1+h/20%(FIRST.size()-1))%FIRST.size()],"f":LAST[h/400%LAST.size()]}

static func text(s:Dictionary,words:String)->String:
	return words.format(names(s))

static func ended(s:Dictionary)->String:
	return text(s,FOLK[of(s)].ends[GROUP[Tales.of(s)]])

static func pieces(s:Dictionary,room:String)->Array:
	var who=of(s)
	return [] if who=="" else FOLK[who].rooms.get(Tales.SORT.get(room,""),[])
