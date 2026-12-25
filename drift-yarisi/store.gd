extends RefCounted
# Kayıt: para, garaj, rekorlar, ayarlar. user:// altında JSON.
const Shop=preload("res://race/shop.gd")
const Kit=preload("res://cars/kit.gd")
const Tracks=preload("res://race/tracks.gd")
const PATH:="user://yaris.json"
const FRESH:={"money":1500,"cars":["coupe"],"car":"coupe","paint":{"coupe":0,"pickup":2,"van":4},
	"ups":{},
	# Kurulumlar: araba -> {"on": seçili profil, "rows": [{"b": kod, "p": renk}...]}; "parts": araba -> satın alınan ["wing3",...].
	"builds":{},"parts":{},"fav":[],"counts":{},"plates":true,"laps":{},"points":{},"stars":{},"places":{},"view":0,"hud":{"level":1,"scale":1.0,"alpha":1.0,"move":{}},"sound":true,"music":true,"all":false,"track":0,"mode":"race","order":"price","name":"",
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
	d.fav=d.fav.filter(func(c):return typeof(c)==TYPE_STRING and Shop.has(c))
	tidy()
	settle()

# Dosyadan gelen kurulumlar denetlenir; eski üç yükseltme parçaya çevrilir.
func tidy():
	for car in d.ups:
		var u=d.ups[car]
		if not Shop.has(car) or typeof(u)!=TYPE_ARRAY:continue
		var b=Kit.read(full(car))
		for i in mini(3,u.size()):
			var n=clampi(int(u[i]),0,3)
			var slot=["motor","grip","tank"][i]
			for v in range(1,n+1):own(car,slot,v)
			if n>0:b[slot]=n
		set_build(car,b)
	d.ups={}
	for car in d.builds.keys():
		var g=d.builds[car]
		if not Shop.has(car) or typeof(g)!=TYPE_DICTIONARY or typeof(g.get("rows"))!=TYPE_ARRAY:
			d.builds.erase(car)
			continue
		var rows=[]
		for r in (g.rows as Array).slice(0,PROFILES.size()):
			if typeof(r)!=TYPE_DICTIONARY or not r.has("b"):rows.append({})
			else:rows.append({"b":Kit.code(Kit.clean(car+"#"+str(r.b))),"p":colour_of(r.get("p",-1))})
		while rows.size()<PROFILES.size():rows.append({})
		var on=clampi(int(g.get("on",0)),0,PROFILES.size()-1)
		if rows[on].is_empty():rows[on]={"b":"","p":paint(car)}
		d.builds[car]={"on":on,"rows":rows}
	for car in d.parts.keys():
		if not Shop.has(car) or typeof(d.parts[car])!=TYPE_ARRAY:d.parts.erase(car)

static func colour_of(p):
	if p is String:return p if p.is_valid_html_color() and p.length()==6 else -1
	return clampi(int(p),-1,Shop.PAINTS.size()-1) if p is int or p is float else -1

# --- Kurulumlar ve profiller --------------------------------------------------------------
const PROFILES:=["DRİFT","YARIŞ","YAĞMUR","KAR","ARMAGEDDON"]
func rows(car:String)->Dictionary:
	if not d.builds.has(car):
		var list=PROFILES.map(func(_p):return {})
		list[0]={"b":"","p":paint_first(car)}
		d.builds[car]={"on":0,"rows":list}
	return d.builds[car]
func paint_first(car:String):return colour_of(d.paint.get(car,-1))
# Seçili profilin kodu, arabanın adıyla: yarışan da odaya giden de budur.
func full(car:String)->String:
	var g=d.builds.get(car,{})
	if g.is_empty():return car
	var b=g.rows[g.on].get("b","")
	return car if b=="" else car+"#"+b
func set_build(car:String,b:Dictionary):
	var g=rows(car)
	g.rows[g.on].b=Kit.code(Kit.write(car,b))
func set_paint(car:String,p):
	var g=rows(car)
	g.rows[g.on].p=colour_of(p)
	d.paint[car]=g.rows[g.on].p
# Boş profil, seçili olanın kopyasıyla başlar.
func use_profile(car:String,i:int):
	var g=rows(car)
	if g.rows[i].is_empty():g.rows[i]=g.rows[g.on].duplicate()
	g.on=i
	d.paint[car]=g.rows[i].p

func own(car:String,slot:String,v:int):
	if not d.parts.has(car):d.parts[car]=[]
	var key=slot+str(v)
	if not key in d.parts[car]:d.parts[car].append(key)
# Fabrika parçası ve bedava olanlar herkesindir.
func owns(car:String,slot:String,v:int)->bool:
	return v<=0 or everything() or Shop.cost(slot,v,car)<=0 or slot+str(v) in d.parts.get(car,[])
# Kurulumda satın alınmamış ne var: [[yuva, seçenek]...].
func missing(car:String,b:Dictionary)->Array:
	var out=[]
	for slot in b:
		if Kit.SLOTS.has(slot) and not owns(car,slot,b[slot]):out.append([slot,b[slot]])
	return out
func tally(what:String,n:=1):d.counts[what]=int(d.counts.get(what,0))+n

func everything()->bool:return tester and d.all

# Kendi arabası gibi sürebildiği.
func has(car:String)->bool:return everything() or car in d.cars

# Kilitler geri gelince seçili araba ve pist elindekilerden olur.
func settle():
	if not has(d.car):d.car=d.cars[0]
	# Alınmamış parçalar kurulumlardan düşer.
	if not everything():
		for car in d.builds:
			for r in d.builds[car].rows:
				if r.is_empty():continue
				var b=Kit.read(car+"#"+r.b)
				var no=missing(car,b)
				if no.is_empty():continue
				for q in no:b.erase(q[0])
				r.b=Kit.code(Kit.write(car,b))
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
func paint(car:String):
	var g=d.builds.get(car,{})
	return paint_first(car) if g.is_empty() else colour_of(g.rows[g.on].get("p",-1))
func money(add:int):
	d.money+=add
	keep()
