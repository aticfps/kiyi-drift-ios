extends RefCounted
# Who lived in a house, and the one thing they put away before the end. world/tales.gd says
# how it ended; this says to whom. The people show in their furniture, three things in the
# rooms tell their last day when he looks closely, and whoever has understood all three knows
# where to look. Every house always tells the same.
const Tales=preload("res://world/tales.gd")
# rooms: furniture by kind of room, before anything else gets a place.
# clues: [what it is found at, what he sees, what it is called on the page]
# hide: [where it is, the furniture it is behind or under, what is in it]
const FOLK:={
	"young":{"name":"Genç bir aile","who":"Anne, baba, iki çocuk","rooms":{"sleep":["crib","toybox"],"way":["pram"],"sit":["toybox","basket"],"work":["pram"]},
		"clues":[["toybox","Kapağın içinde boya kalemiyle iki isim: ELLIE ve SAM. Sam'in S'si ters yazılmış.","Oyuncak kutusu"],["crib","Beşiğin yatağı duruyor, battaniyesi yok. Yalnız onu almaya vakit bulmuşlar.","Beşik"],["pram","Bebek arabasının tekeri kırık. Kapıya kadar getirmişler, sonra bebeği kucakta taşımışlar.","Bebek arabası"]],
		"hide":["Beşiğin altındaki gevşek döşeme tahtası","crib",[["syrup",1],["antibiotic",1],["honey",1],["blanket",1]]]},
	"old":{"name":"Yaşlı bir çift","who":"Kırk yıldır aynı evde","rooms":{"sit":["standclock","sewing","armchair"],"sleep":["wheelchair","sewing"],"way":["standclock"]},
		"clues":[["standclock","Saat 04.10'da durmuş. Kurma anahtarı üstünde, bir daha çeviren olmamış.","Duvar saati"],["sewing","Makinede yarım kalmış bir kazak yaması. İplik hâlâ iğnede.","Dikiş makinesi"],["wheelchair","Tekerlekli sandalyenin kolunda iki kişilik tahliye kartı asılı. İkisi de kullanılmamış.","Tekerlekli sandalye"]],
		"hide":["Saatin sarkaç dolabı","standclock",[["apricot",2],["linden",2],["cologne",1],["knife",1]]]},
	"nurse":{"name":"Bir hemşire","who":"Tek başına, gece vardiyasında","rooms":{"sit":["instruments"],"sleep":["instruments","mirror"],"work":["wheelchair"],"way":["wheelchair"]},
		"clues":[["instruments","Aletler kaynatılıp havluya dizilmiş. Yanında sekiz isimlik bir liste; altısının üstü çizili.","Alet masası"],["mirror","Aynaya rujla yazılmış: 'Uyuma. 02.00 pansuman.'","Ayna"],["wheelchair","Sandalyede hastane battaniyesi. Hastaları eve taşımış.","Tekerlekli sandalye"]],
		"hide":["Alet masasının çift tabanı","instruments",[["antibiotic",2],["painkiller",2],["bandage",4]]]},
	"mechanic":{"name":"Bir tamirci","who":"Eli yağlı, kapısı açık biri","rooms":{"sit":["toolchest","radio"],"work":["toolchest","tyres"],"way":["bike"],"sleep":["toolchest"]},
		"clues":[["toolchest","Çekmeceler sırayla dizilmiş, yalnız 13'lük anahtarın yeri boş.","Takım dolabı"],["bike","Çocuk boyuna indirilmiş bir bisiklet, boyası yeni. Hiç binilmemiş.","Bisiklet"],["radio","Radyo 98,4'te kalmış. Pilini çıkarıp yanına koymuş: 'Dönünce lazım.'","Radyo"]],
		"hide":["Takım dolabının arkası","toolchest",[["wrench",1],["canister",1],["wire",2],["valve",1]]]},
	"teacher":{"name":"Bir öğretmen","who":"Köyün bütün çocuklarını tanıyan biri","rooms":{"sit":["books","piano"],"sleep":["books"],"work":["whiteboard","books"],"way":["standclock"]},
		"clues":[["books","Raftaki defterlerin sırtında çocuk isimleri. On dokuz defter, sonuncusunun tarihi tahliye günü.","Kitaplık"],["piano","Piyanonun kapağında bir nota açık: kolay bir parça, parmak numaraları yazılmış.","Piyano"],["whiteboard","Tahtada bugünün ödevi duruyor: 'Yarın ne yapacağını yaz.'","Yazı tahtası"]],
		"hide":["Kitaplığın arka sırası","books",[["novel",2],["book",2],["chocolate",1],["matches",2]]]}}
const ORDER:=["young","old","nurse","mechanic","teacher"]
const HOMES:=["house"]

static func of(s:Dictionary)->String:
	return "" if OS.get_environment("KINSIZ")!="" else who(s)

static func who(s:Dictionary)->String:
	if not s.get("use","") in HOMES or s.has("lived"):return ""
	return ORDER[posmod(hash(int(s.seed)*41+3),ORDER.size())]

static func pieces(s:Dictionary,room:String)->Array:
	var who=of(s)
	return [] if who=="" else FOLK[who].rooms.get(Tales.SORT.get(room,""),[])
