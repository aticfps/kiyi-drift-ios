extends RefCounted
# Kayıt: para, garaj, rekorlar, ayarlar. user:// altında JSON.
const Shop=preload("res://race/shop.gd")
const Tracks=preload("res://race/tracks.gd")
const PATH:="user://yaris.json"
const FRESH:={"money":1500,"cars":["coupe"],"car":"coupe","paint":{"coupe":0,"pickup":2,"van":4},
	"ups":{"coupe":[0,0,0],"pickup":[0,0,0],"van":[0,0,0]},"laps":{},"points":{},"stars":{},"places":{},"view":0,"hud":{"level":1,"scale":1.0,"alpha":1.0,"move":{}},"sound":true,"music":true,"all":false,"track":0,"mode":"race","order":"price","name":"",
	# Hava seçimi (race/sky.gd plan): how track, random ya da manual.
	"sky":{"how":"track","sky":"clear","hour":1,"season":0}}
# Deneme derlemesi mi (ci/export-ios.sh): ayarlarda "Her şey açık" yalnız onda çıkar. Mağaza
# derlemesinde bu özellik yoktur; kayıtta açık kalmış olsa bile bir işe yaramaz.
var tester:=OS.has_feature("deneme")
var path:=PATH
var d:={}
# Başkasının odasındayken oyuncunun kendi pisti, kipi ve havası burada bekler; dosyaya bunlar yazılır.
var lent:={}

func _init(where:=PATH):
	path=where
	d=FRESH.duplicate(true)

func load_():
	if not FileAccess.file_exists(path):return
	var json=JSON.new()
	if json.parse(FileAccess.get_file_as_string(path))!=OK or typeof(json.data)!=TYPE_DICTIONARY:return
	var got=json.data
	for k in FRESH:
		if not got.has(k):continue
		var want=typeof(FRESH[k])
		if want==TYPE_INT and typeof(got[k])==TYPE_FLOAT:d[k]=int(got[k])
		elif typeof(got[k])==want:
			if want==TYPE_DICTIONARY:
				for q in got[k]:d[k][q]=got[k][q]
			else:d[k]=got[k]
	d.cars=d.cars.filter(func(c):return Shop.has(c))
	if d.cars.is_empty():d.cars=["coupe"]
	d.track=clampi(d.track,0,Tracks.LIST.size()-1)
	settle()

func everything()->bool:return tester and d.all

# Kendi arabası gibi sürebildiği.
func has(car:String)->bool:return everything() or car in d.cars

# Kilitler geri gelince seçili araba ve pist elindekilerden olur.
func settle():
	if not has(d.car):d.car=d.cars[0]
	if lent.is_empty() and not open(d.track):d.track=0

func lend():
	if lent.is_empty():lent={"track":d.track,"mode":d.mode,"sky":d.sky.duplicate()}
func give_back():
	d.merge(lent,true)
	lent={}

func keep():
	# Önce yanına yazılır ki yarım kalan bir yazma eski kaydı bozmasın.
	var f=FileAccess.open(path+".new",FileAccess.WRITE)
	if f==null:return
	f.store_string(JSON.stringify(d.merged(lent,true)))
	f.close()
	DirAccess.rename_absolute(path+".new",path)

# Yıldızlar: yarışta birincilik üç, ikincilik iki, üçüncülük bir; drift puanında üçe kadar.
func race_stars(id:String)->int:return clampi(4-int(d.places.get(id,9)),0,3)
func drift_stars(id:String)->int:return int(d.stars.get(id,0))
func stars()->int:
	var n=0
	for t in Tracks.LIST:n+=race_stars(t.id)+drift_stars(t.id)
	return n
# Daha önce sürülmüş pist hiç kapanmaz.
func driven(id:String)->bool:return d.places.has(id) or d.stars.has(id) or d.laps.keys().any(func(k):return k.get_slice(":",0)==id)
func open(i:int)->bool:
	var t=Tracks.LIST[i]
	return everything() or stars()>=t.need or driven(t.id)
func open_all()->Array:return range(Tracks.LIST.size()).filter(func(i):return open(i))

# -1: fabrika rengi.
func paint(car:String)->int:return int(d.paint.get(car,-1))
func ups(car:String)->Array:return d.ups.get(car,[0,0,0]).map(func(v):return int(v))
func money(add:int):
	d.money+=add
	keep()
