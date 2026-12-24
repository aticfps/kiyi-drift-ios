extends RefCounted
# What he did that few would. Every one is an id with a picture (art/feats.png, in this
# order), and belongs to the player, not to one life: they are kept in user://feats.cfg
# beside the saves. A shop such as Steam is told through `outside`, by the same ids; what it
# has not been told yet stays in `owed` and goes out when it is there again.
const FILE:="user://feats.cfg"
const GROUPS:=[["way","KEŞİF"],["live","HAYATTA KALMA"],["car","ARAÇ"],["build","İNŞAAT"],["dead","ÖLÜLER"],["rare","NADİR OLAYLAR"],["story","HİKÂYE"]]
# id, group, name, how, 1 plain 2 hard 3 rare, hidden until it is his, steps it takes
const ALL:=[
	["edge","way","Ormanın Kenarı","Uyandığın ormandan çık, ilk yerleşime ulaş",1,false,1],
	["waters","way","Dört Su","Denizin, gölün, ırmağın ve bataklığın kıyısında dur",1,false,4],
	["pass","way","Yukarıda Rüzgâr Var","Bir dağ geçidini kışın yürüyerek aş",2,false,1],
	["seasons","way","Aynı Sokak, Dört Mevsim","Aynı yerleşimi dört mevsimde de gör",2,false,4],
	["plane","way","Kalkmayan Uçak","Pistte kalmış bir yolcu uçağının içini ara",1,false,1],
	["train","way","Son Sefer","Rayda kalmış bir treni baştan sona ara",2,false,1],
	["hatch","way","Kapağın Altı","Yer altına inen bir sığınağın kapısını aç",2,false,1],
	["city","way","Işıksız Şehir","Bir metropole karanlıkta gir, sabaha sağ çık",3,false,1],
	["night","live","İlk Gece","İlk geceyi atlat",1,false,1],
	["wetfire","live","Islak Odun","Yağmur ya da kar altında kibritsiz ateş yak",2,false,1],
	["bite","live","Isırık","Isırıldıktan sonra yarayı vaktinde temizle ve iyileş",2,false,1],
	["bread","live","Kendi Ekmeğin","Buğdayını ek, biç, öğüt; ekmeğini pişir",2,false,4],
	["winter","live","Büyük Kış","Bir kışı baştan sona ölmeden geçir",3,false,1],
	["dark","live","Karanlığı Dinle","Bir geceyi dışarıda, ışık yakmadan ve uyumadan geçir",2,false,1],
	["year","live","Bir Yıl Daha","Ölmeden dört mevsim yaşa",3,false,4],
	["cold","live","Buzun Altındaki Su","Donduran suda yüz, sonra ısınıp kurtul",2,true,1],
	["start","car","İlk Marş","Hurda bir aracı onarıp çalıştır",1,false,1],
	["patch","car","Yamalı Bohça","Dört ayrı araçtan sökülmüş parçalarla yürüyen bir araba sür",2,false,4],
	["drop","car","Son Damla","Yakıtın bittiği yere yürüyerek yakıt getir",2,false,1],
	["oneeye","car","Tek Gözlü","Gece tek farla on kilometre yol git",2,false,1],
	["ice","car","Buz Üstünde","Karda beş kilometreyi hiçbir şeye çarpmadan sür",2,false,1],
	["slide","car","Yan Yan","Tek bir kaymada altmış metre git",1,false,1],
	["miles","car","Bu Araba Bizim","Aynı arabayla yüz kilometre git",3,false,1],
	["roof","build","Başını Sokacak Yer","Kendi kurduğun çatının altında uyu",1,false,1],
	["smoke","build","Bacadan Duman","Dışarısı eksi on iken evini on dört derecede tut",2,false,1],
	["siege","build","Duvar Tuttu","Bir kuşatmayı duvarın, kapın kırılmadan atlat",3,false,1],
	["lamp","build","İlk Işık","Kendi ürettiğin elektrikle bir lamba yak",2,false,1],
	["store","build","Kışa Hazır","Kışın ilk günü on günlük yiyeceğin ve odunun olsun",2,false,2],
	["pane","build","Birinin Evi","Terk edilmiş bir evde üç cam yenile; hiçbiri kırık değilken orada uyan",2,false,1],
	["solder","build","Lehim Kokusu","Bozuk bir cihazı sökmeden onar",2,false,1],
	["unheard","dead","Duymadı Bile","Bir ölüyü arkadan, seni fark etmeden yere ser",1,false,1],
	["runner","dead","Koşanı Durdurmak","Bir Runner'ı ateşli silah kullanmadan yen",3,false,1],
	["horde","dead","Sürü Geçerken","Büyük sürü yanından geçerken saklan, fark edilme",3,false,1],
	["ghost","dead","Hiç Olmamış Gibi","Askerî bir üsse gir, hiçbiri seni görmeden çık",3,false,1],
	["shell","dead","Son Fişek","Son merminle, sana uzanan bir ölüyü durdur",2,true,1],
	["peace","dead","On Sessiz Gün","On gün boyunca hiçbir ölüye dokunma",2,false,10],
	["heli","rare","Yukarıdan Bakan","Helikopter seni ararken gözden kaybol",2,false,1],
	["crate","rare","Gökten Düşen","Helikopterin bıraktığı sandığı ölülerden önce aç",2,false,1],
	["bolt","rare","Bir Adım Ötede","Yıldırım yirmi metre yakınına düşsün, ayakta kal",3,true,1],
	["wolves","rare","Kurt Gecesi","Gece bir kurt sürüsünün arasından sağ çık",2,false,1],
	["voice","rare","Canlı Ses","Radyoda, kayıt olmayan bir insan sesi yakala",2,false,1],
	["haven","rare","Duvarların Ardı","İnsanların hâlâ yaşadığı bir yer bul",2,false,1],
	["static","story","Parazit","İlk yayını sonuna kadar dinle",1,false,1],
	["relay","story","Tepedeki Kırmızı Işık","Tepedeki röleyi yeniden çalıştır",2,false,1],
	["papers","story","Silinen Satırlar","Büyük Tahliye'nin dokuz gizli belgesini de oku",3,false,9],
	["eden","story","Kapı Açık","PROJE EDEN'in içine gir",3,true,1],
	["dawn","story","Şafak","Hikâyeyi umutla bitir",3,true,1],
	["truth","story","Gerçek","Hikâyeyi gerçekle bitir",3,true,1],
	["road","story","Yol","Hikâyeyi yolda bitir",3,true,1],
	["stay","story","Kıyıda Kalan","Uçak seni almadan gitsin",2,true,1]]
const SHEET:=preload("res://art/feats.png")
const COLS:=10
const SECRET:=50
const TONE:=[Color("7f949b"),Color("d99a45"),Color("d4513d")]

# id -> {"time" (unix), "day", "seed"}
var got:={}
# id -> how many of its steps, or which of them.
var part:={}
var owed:=[]
# Told of each new one: func(id). Nothing by default.
var outside:=Callable()
# Those the screen has not shown yet.
var queue:=[]
var file:=FILE
var life

func setup(to):life=to

static func number(id:String)->int:
	for k in ALL.size():if ALL[k][0]==id:return k
	return -1

static func icon(k:int)->Rect2:
	return Rect2(k%COLS*32,k/COLS*32,32,32)

static func of(group:String)->Array:
	return range(ALL.size()).filter(func(k):return group=="" or ALL[k][1]==group)

func has(id:String)->bool:return got.has(id)

func count(group:="")->int:
	return of(group).filter(func(k):return got.has(ALL[k][0])).size()

func steps(id:String)->int:
	return part[id].size() if part.has(id) else 0

# One of the parts of something larger, by its name, so that the same one never counts twice.
func some(id:String,which:String):
	if got.has(id) or life!=null and life.creative.on:return
	var list=part.get(id,[])
	if list.has(which):return
	list.append(which)
	part[id]=list
	if list.size()>=ALL[number(id)][6]:win(id)
	else:keep()

# Broken off: what was counted without a stop begins again.
func lose(id:String):
	if part.has(id):
		part.erase(id)
		keep()

func win(id:String):
	if got.has(id) or number(id)<0 or life!=null and life.creative.on:return
	got[id]={"time":int(Time.get_unix_time_from_system()),"day":snappedf(life.time-life.began,.1) if life!=null else 0.,"seed":preload("res://world/land.gd").SEED}
	part.erase(id)
	queue.append(id)
	owed.append(id)
	keep()
	tell()

func tell():
	if not outside.is_valid():return
	for id in owed.duplicate():if outside.call(id):owed.erase(id)

func keep():
	if file=="":return
	var c=ConfigFile.new()
	c.set_value("feats","got",got)
	c.set_value("feats","part",part)
	c.set_value("feats","owed",owed)
	if c.save(file+".new")==OK:DirAccess.rename_absolute(file+".new",file)

func recall():
	var c=ConfigFile.new()
	if file=="" or c.load(file)!=OK:return
	got=c.get_value("feats","got",{})
	part=c.get_value("feats","part",{})
	owed=c.get_value("feats","owed",[])
