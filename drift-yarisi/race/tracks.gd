extends RefCounted
# Pistler. Sırası değişmez, yenisi sona eklenir. "path": köşeler [x, z, yarıçap, yükseklik,
# yarı genişlik]; son ikisi isteğe bağlı. Araları düz, köşeleri yaydır. İlk köşeden ikinciye
# giden düzlük başlangıç düzlüğüdür. "half": yolun yarı genişliği, "wall": duvarın yol
# ortasından uzaklığı, "hills": tepelerin yüksekliği, "rim": pistin kuzeyinde ve güneyinde
# arazi, "crag": kayalıklar, "bank": virajların yatıklığı. "sea": deniz bu z değerinin
# kuzeyinde başlar.
# "site": çevreyi kuran race/sites/ dosyası; "rail": bariyer (race/circuit.gd rail); "trees",
# "bushes": bitkiler; "yard" ve "lot": yolun dışı sert mi, neyle kaplı; "marks": yol boyası
# (world/road.gdshader); "off": yolun dışındaki zemin (world/land.gd); "air": yerin sesi.
# "home": pistin kendi havası: mevsimi, günü, saati ve hangi hava ne sıklıkta (race/sky.gd);
# "never": Rastgele'nin seçmediği havalar. "damp": havanın nemi, "open": rüzgâra ne kadar
# açık, "chill": ne kadar soğuk bir yer. "show": menünün arkasında kameranın durduğu metre.
# "place": çevresi (PLACES); "need": kaç yıldızda açılır. Bir pistte yarıştan üç, drift
# puanından üç yıldız vardır. Bir pist, ondan önce açılanların her birinden iki yıldızla açılabilmelidir.
# "stars": Drift Puanı kipinde bir, iki ve üç yıldızın puanı. "skill": rakiplerin düzeyi.
const Flora=preload("res://world/flora.gd")
const PAVING:=3
const DIRT:=1
const GRAVEL:=2
const SAND:=0
const FROZEN:=["frost","ice","snow","blizzard"]
const PLACES:=[["mountain","DAĞ"],["coast","SAHİL"],["city","ŞEHİR"],["forest","ORMAN"],["arena","DRİFT PARKI"],["harbour","LİMAN"],["works","FABRİKA"],["airfield","HAVAALANI"],["deck","OTOPARK"],["desert","ÇÖL"],["snow","KARLI DAĞ"],["motorway","OTOYOL"]]
# "sprint": başlangıcı ve bitişi ayrı yol; "path" ilk köşeden sona gider, başında 52, sonunda
# 132 metre çizginin dışında kalır. "flyover": yol kendi üstünden geçer (concrete, steel, wood,
# stone); köprü, üst üste gelen iki yoldan yüksek olanıdır. "steep": dolgunun eteği kaç metrede
# düzlüğe iner.
# "lakes": göller [x, z, yarı en, yarı boy, su yüzü, kıyının genişliği]; "lagoon": kıyıları kumsal.
# Göl için arazi gerekir ("rim"). "spans": altında yol olmayan köprüler [x, z, x2, z2, ayak
# aralığı]; aralık 0 ise ayakları çevre dosyası kurar. "rocky": zemin taş ocağı.
const FIRST:=[
	{"id":"ashford","place":"coast","need":0,"home":{"season":0,"day":4.,"hour":12.5,"skies":{"clear":6.,"cloudy":3.,"drizzle":2.,"rain":2.,"after":2.,"coming":2.,"storm":1.,"fog":1.,"heat":1.}},"damp":.5,"open":.9,"show":190.,"name":"ASHFORD KIYISI","about":"Asfalt · Öğle · Deniz kenarı","kind":PAVING,"laps":3,"half":5.8,"wall":9.,
		"path":[[-60.,62.,20.],[92.,62.,21.],[92.,8.,17.],[36.,8.,16.],[36.,-44.,18.],[112.,-52.,20.],[108.,-98.,20.],[-14.,-98.,24.],[-34.,-34.,22.],[-78.,-74.,22.],[-128.,-40.,24.],[-120.,62.,26.]],
		"rail":"steel","trees":[[Flora.PINE,Flora.STONE_PINE],[Flora.BROAD,Flora.OLIVE],[Flora.PINE,Flora.CYPRESS],[Flora.BROAD,Flora.USUAL]],"bushes":[Flora.MAQUIS,Flora.ROSEBAY,Flora.BROOM],"air":"shore",
		"hills":1.1,"sea":-114.5,"seed":11,"forest":.12,"dry":.35,"chill":180.,"snow":0.,"pay":[900,550,320,180],"stars":[4000,9000,16000],"skill":.0},
	{"id":"holloway","place":"forest","need":0,"home":{"season":1,"day":3.,"hour":17.4,"skies":{"clear":5.,"cloudy":3.,"fog":2.5,"drizzle":2.,"rain":2.,"after":2.,"coming":1.5,"flood":1.,"gale":1.}},"damp":.7,"open":.3,"show":195.,"name":"HOLLOWAY ORMANI","about":"Toprak · Gün batımı · Sık orman","kind":DIRT,"laps":3,"half":5.4,"wall":8.4,
		"path":[[40.,74.,20.],[-96.,74.,24.],[-112.,22.,18.],[-62.,4.,17.],[-98.,-48.,20.],[-52.,-88.,24.],[8.,-60.,20.],[4.,-6.,18.],[52.,12.,18.],[64.,-70.,24.],[118.,-60.,22.],[108.,64.,30.]],
		"rail":"wood","post":3.,"ferns":true,"trees":[[Flora.BROAD,Flora.BEECH],[Flora.BROAD,Flora.OAK],[Flora.BROAD,Flora.BIRCH],[Flora.BROAD,Flora.MAPLE],[Flora.PINE,Flora.USUAL]],"bushes":[Flora.HAZEL,Flora.BRAMBLE,Flora.HAZEL],"air":"trees",
		"hills":2.6,"sea":-9999.,"seed":27,"forest":1.,"dry":.1,"chill":215.,"snow":0.,"pay":[1300,800,460,260],"stars":[5000,11000,20000],"skill":.35},
	{"id":"blackmoor","place":"harbour","need":0,"home":{"season":3,"day":4.,"hour":23.,"skies":{"clear":5.,"after":3.,"rain":3.,"drizzle":2.,"fog":2.,"storm":1.5,"flood":1.,"hail":1.}},"damp":.65,"open":.8,"show":169.,"name":"BLACKMOOR LİMANI","about":"Asfalt · Gece · Konteynerler","kind":PAVING,"laps":3,"half":5.6,"wall":8.2,
		"path":[[-40.,58.,16.],[70.,58.,16.],[70.,18.,15.],[8.,18.,14.],[8.,-22.,14.],[96.,-22.,15.],[96.,-72.,17.],[22.,-72.,16.],[-10.,-50.,18.],[-44.,-78.,18.],[-104.,-78.,20.],[-104.,-26.,17.],[-44.,-20.,16.],[-52.,14.,14.],[-106.,20.,15.],[-106.,58.,17.]],
		"rail":"block","site":"harbour","air":"town",
		"hills":0.,"sea":-87.,"seed":5,"forest":0.,"dry":0.,"chill":190.,"snow":0.,"yard":true,"pay":[1800,1100,640,360],"stars":[5000,11000,20000],"skill":.7},
	{"id":"ravenhill","place":"snow","need":0,"home":{"season":2,"day":4.,"hour":9.6,"skies":{"clear":5.,"cloudy":2.,"snow":4.,"blizzard":1.5,"fog":1.}},"never":["heat"],"damp":.35,"open":.9,"show":415.,"name":"RAVENHILL GEÇİDİ","about":"Kar · Kış sabahı · Dağ yolu","kind":GRAVEL,"laps":3,"half":5.8,"wall":9.,
		"path":[[-50.,80.,24.],[74.,80.,28.],[120.,34.,24.],[56.,6.,18.],[104.,-40.,20.],[62.,-92.,26.],[4.,-62.,22.],[14.,-4.,20.],[-34.,16.,20.],[-44.,-78.,26.],[-112.,-70.,26.],[-100.,-4.,22.],[-132.,40.,22.],[-104.,80.,20.]],
		"rail":"slats","trees":[[Flora.PINE,Flora.FIR],[Flora.PINE,Flora.USUAL],[Flora.PINE,Flora.FIR],[Flora.BROAD,Flora.BIRCH],[Flora.DEAD,Flora.USUAL]],"bushes":[Flora.LOW_JUNIPER,Flora.HEATHER,Flora.LOW_JUNIPER],"air":"storm",
		"hills":4.2,"sea":-9999.,"seed":43,"forest":.55,"dry":0.,"chill":420.,"snow":16.,"pay":[2400,1500,900,500],"stars":[15000,30000,50000],"skill":1.},
	{"id":"thornwick","place":"mountain","need":8,"home":{"season":1,"day":4.,"hour":9.2,"skies":{"clear":5.,"cloudy":3.,"fog":3.,"drizzle":2.,"rain":2.,"after":2.,"storm":1.,"hail":1.}},"never":["heat"],"damp":.6,"open":.7,"show":300.,"name":"THORNWICK DAĞI","about":"Asfalt · Sonbahar · Tırmanış ve iniş","kind":PAVING,"laps":2,"half":5.4,"wall":8.2,
		"path":[[-70.,92.,24.,0.0],[70.,92.,26.,1.4],[118.,70.,22.,4.1],[112.,34.,17.,7.4],[30.,38.,17.,11.5],[22.,2.,17.,14.9],[112.,0.,18.,18.9],[118.,-38.,18.,22.3],[40.,-40.,18.,26.3],[-10.,-78.,24.,29.0],[-70.,-74.,24.,27.7],[-78.,-32.,18.,23.0],[-26.,-8.,18.,18.2],[-34.,38.,20.,12.2],[-84.,28.,18.,7.4],[-126.,52.,22.,2.7],[-122.,92.,18.,0.0]],
		"ledge":4.6,"rim":[42.,-8.],"crag":4.2,"bank":.07,"rail":"stone","marks":6,"site":"mountain","stand":0,"fans":6,"trees":[[Flora.PINE,Flora.FIR],[Flora.BROAD,Flora.MAPLE],[Flora.PINE,Flora.USUAL],[Flora.BROAD,Flora.BIRCH],[Flora.BROAD,Flora.BEECH]],"bushes":[Flora.HEATHER,Flora.HAZEL,Flora.LOW_JUNIPER],"air":"trees",
		"hills":0.,"sea":-9999.,"seed":61,"forest":.5,"dry":0.,"chill":303.,"snow":0.,"pay":[2000,1250,720,400],"stars":[5000,11000,20000],"skill":.55},
	{"id":"westbridge","place":"city","need":12,"home":{"season":3,"day":3.,"hour":21.4,"skies":{"clear":4.,"after":4.,"rain":3.,"drizzle":2.5,"cloudy":2.,"flood":1.,"storm":1.}},"damp":.6,"open":.35,"show":150.,"name":"WESTBRIDGE MERKEZİ","about":"Asfalt · Gece · Neonlu caddeler","kind":PAVING,"laps":2,"half":5.8,"wall":8.6,
		"path":[[-60.,70.,15.],[88.,70.,15.],[88.,24.,14.],[40.,24.,14.],[40.,-22.,14.],[104.,-22.,15.],[104.,-86.,16.],[8.,-86.,15.],[8.,-50.,14.],[-40.,-50.,14.],[-40.,-92.,16.],[-104.,-92.,16.],[-104.,-8.,15.],[-58.,-8.,14.],[-58.,30.,14.],[-104.,30.,15.],[-104.,70.,16.]],
		"rail":"mesh","yard":true,"lot":1,"marks":1,"site":"city","skyline":25.,"stand":1,"fans":5,"air":"town",
		"hills":0.,"sea":-9999.,"seed":73,"forest":0.,"dry":0.,"chill":190.,"snow":0.,"pay":[2100,1300,750,420],"stars":[4000,9000,16000],"skill":.6},
	{"id":"crosswind","place":"arena","need":4,"home":{"season":0,"day":5.,"hour":18.9,"skies":{"clear":7.,"cloudy":2.,"heat":1.5,"after":2.,"coming":1.5,"rain":1.}},"damp":.4,"open":.6,"show":250.,"name":"CROSSWIND DRİFT PARKI","about":"Geniş asfalt · Akşam · Projektörler","kind":PAVING,"laps":3,"half":7.4,"wall":10.6,
		"path":[[-84.,62.,26.],[36.,62.,30.],[116.,44.,27.],[108.,-42.,27.],[42.,-48.,24.],[34.,2.,22.],[-16.,8.,22.],[-30.,-52.,22.],[-88.,-72.,24.],[-78.,-2.,18.],[-130.,8.,22.],[-132.,60.,24.]],
		"bank":.09,"rail":"tyres","marks":5,"site":"arena","stand":2,"fans":6,"trees":[[Flora.BROAD,Flora.USUAL],[Flora.BROAD,Flora.OAK],[Flora.PINE,Flora.USUAL]],"bushes":[Flora.HAZEL,Flora.BROOM,Flora.HAZEL],"scrub":.12,"air":"shore",
		"hills":0.,"sea":-9999.,"seed":88,"forest":.12,"dry":.25,"chill":185.,"snow":0.,"pay":[1700,1050,600,340],"stars":[5000,11000,20000],"skill":.45},
	{"id":"irongate","place":"works","need":6,"home":{"season":1,"day":5.,"hour":16.2,"skies":{"cloudy":5.,"clear":3.,"drizzle":3.,"rain":2.,"fog":3.,"after":2.,"storm":1.,"gale":1.}},"damp":.65,"open":.5,"show":240.,"name":"IRONGATE FABRİKASI","about":"Asfalt · Kapalı gök · Bacalar","kind":PAVING,"laps":3,"half":5.6,"wall":8.2,
		"path":[[-70.,64.,17.],[36.,64.,17.],[46.,30.,15.],[104.,30.,16.],[104.,-30.,16.],[60.,-44.,17.],[60.,-84.,17.],[-14.,-84.,16.],[-14.,-44.,15.],[20.,-28.,14.],[14.,8.,15.],[-40.,8.,15.],[-52.,-36.,16.],[-108.,-36.,17.],[-108.,64.,18.]],
		"rail":"block","yard":true,"lot":3,"site":"works","stand":1,"fans":3,"air":"town",
		"hills":0.,"sea":-9999.,"seed":97,"forest":0.,"dry":0.,"chill":205.,"snow":0.,"pay":[1900,1150,680,380],"stars":[4000,9000,17000],"skill":.6},
	{"id":"larkmoor","place":"airfield","need":16,"home":{"season":3,"day":5.,"hour":7.4,"skies":{"clear":5.,"cloudy":3.,"fog":3.,"drizzle":2.,"gale":1.5,"after":2.,"storm":1.}},"damp":.5,"open":1.,"show":120.,"name":"LARKMOOR HAVAALANI","about":"Asfalt · Sabah · Pist ve taksi yolları","kind":PAVING,"laps":2,"half":7.,"wall":10.2,
		"path":[[-130.,70.,30.,0.,11.],[130.,70.,30.,0.,11.],[150.,20.,22.,0.,7.5],[96.,14.,20.,0.,6.5],[84.,-34.,20.,0.,6.5],[134.,-56.,22.,0.,6.5],[110.,-94.,20.,0.,7.],[20.,-88.,24.,0.,7.],[4.,-26.,22.,0.,6.5],[-40.,14.,22.,0.,6.5],[-66.,-30.,20.,0.,6.5],[-46.,-78.,22.,0.,7.],[-124.,-88.,24.,0.,7.],[-160.,-10.,34.,0.,8.5]],
		"rail":"water","marks":4,"site":"airfield","stand":1,"fans":3,"trees":[[Flora.BROAD,Flora.USUAL],[Flora.PINE,Flora.USUAL]],"bushes":[Flora.HAZEL,Flora.BROOM,Flora.HAZEL],"scrub":.05,"tall":[4.5,6.5],"air":"open",
		"hills":0.,"sea":-9999.,"seed":104,"forest":.02,"dry":.2,"chill":195.,"snow":0.,"pay":[2200,1350,780,440],"stars":[5000,11000,20000],"skill":.65},
	{"id":"northgate","place":"deck","need":10,"home":{"season":0,"day":3.,"hour":22.6,"skies":{"clear":6.,"after":3.,"drizzle":2.,"rain":2.,"cloudy":2.,"storm":1.}},"damp":.5,"open":.9,"show":150.,"name":"NORTHGATE OTOPARKI","about":"Beton · Gece · Çatı katı, dar virajlar","kind":PAVING,"laps":3,"half":5.2,"wall":7.7,
		"path":[[-46.,54.,14.],[72.,54.,14.],[72.,22.,14.],[2.,22.,14.],[8.,-9.,14.],[74.,-12.,14.],[72.,-46.,15.],[-28.,-48.,14.],[-28.,-6.,13.],[-60.,-6.,13.],[-66.,-50.,14.],[-98.,-46.,14.],[-98.,30.,18.]],
		"rail":"parapet","yard":true,"lot":4,"marks":3,"deck":13.,"site":"deck","stand":0,"fans":6,"air":"town",
		"hills":0.,"sea":-9999.,"seed":111,"forest":0.,"dry":0.,"chill":190.,"snow":0.,"pay":[2000,1250,720,400],"stars":[8000,16000,28000],"skill":.7},
	{"id":"dustwater","place":"desert","need":14,"home":{"season":0,"day":4.,"hour":15.6,"skies":{"clear":6.,"heat":4.,"gale":3.,"cloudy":1.5,"coming":.6}},"never":FROZEN+["fog","drizzle"],"damp":.05,"open":1.,"show":330.,"name":"DUSTWATER ÇÖLÜ","about":"Kum ve toprak · İkindi · Kızıl tepeler","kind":DIRT,"laps":2,"half":6.2,"wall":9.4,
		"path":[[-70.,84.,30.,1.],[90.,90.,32.,1.],[146.,40.,30.,3.5],[92.,4.,26.,6.],[128.,-52.,28.,4.5],[70.,-104.,30.,1.],[8.,-60.,28.,0.],[24.,2.,24.,3.],[-30.,24.,24.,4.5],[-56.,-40.,28.,1.],[-110.,-96.,30.,3.5],[-160.,-40.,30.,6.],[-122.,20.,28.,3.],[-140.,76.,26.,1.]],
		"ledge":3.,"rim":[8.,0.],"crag":2.4,"bank":.05,"sands":1.,"off":SAND,"rail":"rope","post":2.2,"site":"desert","stand":1,"fans":3,"air":"open",
		"hills":0.,"sea":-9999.,"seed":127,"forest":0.,"dry":1.,"chill":70.,"snow":0.,"pay":[2100,1300,750,420],"stars":[5000,11000,20000],"skill":.6},
	{"id":"midland","place":"motorway","need":18,"home":{"season":0,"day":6.,"hour":18.4,"skies":{"clear":6.,"cloudy":3.,"coming":2.,"rain":2.,"after":2.,"gale":1.5,"fog":1.}},"damp":.45,"open":.9,"show":560.,"name":"MIDLAND OTOYOLU","about":"Üç şerit · Akşamüstü · Uzun, hızlı virajlar","kind":PAVING,"laps":2,"half":8.2,"wall":10.8,
		"path":[[-150.,74.,40.],[128.,74.,44.],[206.,56.,34.],[206.,-56.,30.],[126.,-74.,34.],[62.,-14.,27.],[-34.,-16.,28.],[-92.,-78.,27.],[-200.,-80.,32.],[-222.,20.,34.]],
		"bank":.08,"rail":"armco","post":3.,"marks":2,"site":"motorway","over":.05,"stand":1,"fans":0,"trees":[[Flora.BROAD,Flora.OAK],[Flora.BROAD,Flora.USUAL],[Flora.PINE,Flora.CYPRESS]],"bushes":[Flora.HAZEL,Flora.BROOM,Flora.BRAMBLE],"scrub":.18,"air":"open",
		"hills":0.,"sea":-9999.,"seed":139,"forest":.14,"dry":.3,"chill":180.,"snow":0.,"pay":[2300,1400,800,450],"stars":[4000,9000,16000],"skill":.7}]
static var LIST:=FIRST+preload("res://race/tracks_b.gd").LIST+preload("res://race/tracks_c.gd").LIST+preload("res://race/tracks_d.gd").LIST+preload("res://race/tracks_e.gd").LIST+preload("res://race/tracks_f.gd").LIST+preload("res://race/tracks_g.gd").LIST+preload("res://race/tracks_h.gd").LIST

static func index(id:String)->int:
	for i in LIST.size():
		if LIST[i].id==id:return i
	return 0

# Ne kadar zor, 1..5: yolun genişliğine göre ne kadar kıvrıldığı, bir de zemini.
static func hardness(d:Dictionary,pts:PackedVector2Array)->int:
	var bends=0.
	var far=0.
	var n=pts.size()
	for i in n if not d.get("sprint",false) else n-2:
		var a=pts[(i+1)%n]-pts[i]
		var b=pts[(i+2)%n]-pts[(i+1)%n]
		far+=a.length()
		if a.length_squared()>.0001 and b.length_squared()>.0001:bends+=absf(a.angle_to(b))
	var hard=bends/maxf(far,1.)/d.half*100.+{PAVING:0.,DIRT:.04,GRAVEL:.05,SAND:.06}[d.kind]
	return clampi(1+int((hard-.1)/.1),1,5)
