extends RefCounted
# Kayıt: para, garaj, rekorlar, ayarlar. user:// altında JSON.
const Shop=preload("res://race/shop.gd")
const Tracks=preload("res://race/tracks.gd")
const PATH:="user://yaris.json"
const FRESH:={"money":1500,"cars":["coupe"],"car":"coupe","paint":{"coupe":0,"pickup":2,"van":4},
	"ups":{"coupe":[0,0,0],"pickup":[0,0,0],"van":[0,0,0]},"laps":{},"points":{},"stars":{},"places":{},"pixel":true,"sound":true,"music":true,"track":0,"mode":"race",
	# Hava seçimi (race/sky.gd plan): how track, random ya da manual.
	"sky":{"how":"track","sky":"clear","hour":1,"season":0}}
var path:=PATH
var d:={}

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
	if not d.car in d.cars:d.car=d.cars[0]
	d.track=clampi(d.track,0,Tracks.LIST.size()-1)

func keep():
	# Önce yanına yazılır ki yarım kalan bir yazma eski kaydı bozmasın.
	var f=FileAccess.open(path+".new",FileAccess.WRITE)
	if f==null:return
	f.store_string(JSON.stringify(d))
	f.close()
	DirAccess.rename_absolute(path+".new",path)

# -1: fabrika rengi.
func paint(car:String)->int:return int(d.paint.get(car,-1))
func ups(car:String)->Array:return d.ups.get(car,[0,0,0]).map(func(v):return int(v))
func money(add:int):
	d.money+=add
	keep()
