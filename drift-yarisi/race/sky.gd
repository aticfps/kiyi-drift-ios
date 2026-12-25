extends RefCounted
# Pistin havası. İklim (world/climate.gd), anlık hava (world/weather.gd) ve şimşek
# (world/lightning.gd) açık dünya oyunundan olduğu gibi gelir; burada bir piste bağlanır.
# Bütün hava tek bir tariften çıkar: plan() aynı girdiye her cihazda aynı tarifi verir,
# begin() aynı tariften aynı havayı kurar. Çok oyunculuda yalnız tarif yollanır, arada bir de
# state() ile eşitlenir.
const Climate=preload("res://world/climate.gd")
const Weather=preload("res://world/weather.gd")
const L=preload("res://world/land.gd")

# Takvimdeki sıcaklık yerine, istenen havanın sıcaklığına kaydırılır.
class Local extends "res://world/climate.gd":
	var shift:=0.
	func refresh():
		super()
		air+=shift

# "force": düşen, bulut, şiddet, yaklaşan. "days": sıcak, ayaz, sis. "air": pistteki sıcaklık en
# az, en çok. "wet": yol başta ne kadar ıslak. "snow": yerde en az, en çok kar, cm. "season": yalnız
# bu mevsimde. "pace": yarış içinde nasıl değişir. "class": rekorun yazıldığı yol.
const SKIES:=[
	{"id":"clear","name":"Açık","force":[0.,.04,0.,0.],"air":[-30.,40.],"class":"dry"},
	{"id":"cloudy","name":"Bulutlu","force":[0.,.78,0.,0.],"air":[-30.,40.],"class":"dry"},
	{"id":"fog","name":"Sis","force":[0.,.55,0.,0.],"days":[0.,0.,1.],"air":[-3.,14.],"class":"dry"},
	{"id":"heat","name":"Sıcak dalgası","force":[0.,.03,0.,0.],"days":[1.,0.,0.],"air":[34.,41.],"season":0,"class":"dry"},
	{"id":"gale","name":"Toz fırtınası","force":[.05,.5,1.,0.],"kind":2,"air":[9.,38.],"class":"dry"},
	{"id":"drizzle","name":"Hafif yağmur","force":[.34,.7,0.,0.],"air":[5.,24.],"wet":.55,"class":"wet"},
	{"id":"rain","name":"Yağmur","force":[.74,.95,0.,0.],"air":[5.,24.],"wet":.9,"class":"wet"},
	{"id":"coming","name":"Yağmur geliyor","force":[.85,1.,.35,1.],"air":[10.,26.],"pace":"coming","class":"wet"},
	{"id":"after","name":"Yağmur dindi","force":[0.,.45,0.,0.],"air":[9.,24.],"wet":1.,"class":"wet"},
	{"id":"flood","name":"Sağanak","force":[1.,1.,1.,0.],"kind":3,"air":[9.,25.],"wet":1.,"class":"wet"},
	{"id":"storm","name":"Fırtına","force":[1.,1.,1.,0.],"kind":0,"air":[11.,26.],"wet":1.,"class":"wet"},
	{"id":"hail","name":"Dolu","force":[.75,1.,1.,0.],"kind":1,"air":[9.,22.],"wet":.8,"class":"wet"},
	{"id":"frost","name":"Ayaz","force":[0.,.05,0.,0.],"days":[0.,1.,0.],"air":[-16.,-7.],"season":2,"snow":[0.,1.],"rime":1.,"class":"dry"},
	{"id":"ice","name":"Buzlu yol","force":[0.,.6,0.,0.],"air":[-7.,-3.],"season":2,"wet":.85,"rime":.7,"class":"ice"},
	{"id":"snow","name":"Kar yağışı","force":[.62,.9,0.,0.],"air":[-9.,-3.],"season":2,"snow":[7.,14.],"class":"snow"},
	{"id":"blizzard","name":"Tipi","force":[1.,1.,1.,0.],"kind":0,"air":[-13.,-6.],"season":2,"snow":[12.,20.],"class":"snow"}]
const SEASONS:=["Yaz","Sonbahar","Kış","İlkbahar"]
const HOURS:=[["Şafak",5.6],["Sabah",8.5],["Öğle",12.5],["Akşam",19.4],["Gece",23.]]
const ROADS:={"dry":"Kuru yol","wet":"Islak yol","ice":"Buzlu yol","snow":"Karlı yol"}
# Rüzgârın harita üstündeki hızı, m/s.
const GALE:=27.

var climate:=Local.new()
var weather:=Weather.new()
var data:={}
var recipe:={}
var look:={}
# Yarışın kaçıncı saniyesinde, ve pistte yatan kar.
var gone:=0.
var lying:=0.
var snow:=PackedFloat32Array()
var gale:=Vector2.ZERO
# Şafak ve akşam mevsimle kayar.
static func hour_of(i:int,season:int)->float:
	if i!=0 and i!=3:return HOURS[i][1]
	var day=season*Climate.SEASON_DAYS+4.
	var best=12.
	var near=9.
	for k in 48:
		var h=(k*.25) if i==0 else 12.+k*.25
		var off=absf(Climate.sun_at(day+h/24.)-(.07 if i==0 else .09))
		if off<near:
			near=off
			best=h
	return best

static func index(id:String)->int:
	for i in SKIES.size():
		if SKIES[i].id==id:return i
	return 0

# Sıcak ve ayaz kendi mevsimini ister, kar da kışı.
static func season_for(id:String,want:int)->int:return int(SKIES[index(id)].get("season",want))

# choice: {"how": track|random|manual, "sky","hour","season"}. track: race/tracks.gd'den biri.
static func plan(track:Dictionary,choice:Dictionary,seed_:int)->Dictionary:
	var dice=RandomNumberGenerator.new()
	dice.seed=seed_*7919+hash(track.id)
	var home=track.home
	var id="clear"
	var season:int=home.season
	var hour:float=home.hour
	if choice.how=="manual":
		id=SKIES[index(choice.sky)].id
		season=season_for(id,clampi(int(choice.season),0,3))
		hour=hour_of(clampi(int(choice.hour),0,4),season)
	elif choice.how=="random":
		var fit=SKIES.filter(func(k):return not k.id in track.get("never",[]))
		id=fit[dice.randi()%fit.size()].id
		season=season_for(id,dice.randi()%4)
		hour=hour_of(dice.randi()%HOURS.size(),season)
	else:
		# Pistin kendi iklimi: hangi hava ne sıklıkta.
		var all=0.
		for k in home.skies:all+=home.skies[k]
		var at=dice.randf()*all
		for k in home.skies:
			at-=home.skies[k]
			id=k
			if at<=0.:break
	var s=SKIES[index(id)]
	var time=season*Climate.SEASON_DAYS+(home.get("day",4.) if season==home.season else 4.)
	# Takvimin o saatteki sıcaklığı; izin verilen aralığa çekilir.
	var days=s.get("days",[0.,0.,0.])
	var air=Climate.mean_air(time)-(track.chill-Climate.MIDDLE)/Climate.DEGREE+5.*cos((hour-15.)/24.*TAU)*(1.-.5*s.force[1])+dice.randf_range(-2.,2.)+Climate.HOTTER*days[0]-Climate.COLDER*days[1]
	air=clampf(air,s.air[0],s.air[1])
	var deep=0.
	if s.has("snow"):deep=dice.randf_range(s.snow[0],s.snow[1])
	# Karlı bir yerin kışında kar zaten yatar; yağmur onu eritmiştir.
	if season==2 and s.air[0]<0.:deep=maxf(deep,track.snow)
	if deep>0.:air=minf(air,-1.5)
	var class_=s.class
	if deep>2.:class_="snow"
	return {"seed":seed_,"sky":id,"season":season,"time":floorf(time)+hour/24.,"air":air,"snow":deep,"class":class_}

# Bu piste özgü, her zamanki hali mi: rekoru eski yerine yazılır.
static func usual(track:Dictionary)->String:return "snow" if track.snow>2. else "dry"
static func record(track:Dictionary,of:Dictionary)->String:
	return track.id if of["class"]==usual(track) else track.id+":"+of["class"]

func begin(track:Dictionary,of:Dictionary):
	data=track
	# Ağdan ya da kayıttan gelen sayılar ondalıklı olabilir.
	recipe=of.duplicate()
	recipe.seed=int(of.seed)
	recipe.season=int(of.season)
	of=recipe
	look=SKIES[index(of.sky)]
	gone=0.
	L.SEED=of.seed
	climate.known.clear()
	climate.shift=0.
	climate.time=of.time
	force(0.)
	climate.refresh()
	climate.shift=of.air-climate.air_at(track.chill)
	climate.refresh()
	climate.depth.fill(of.snow)
	climate.crown.fill(minf(Climate.CROWN,of.snow*.45))
	climate.rime.fill(look.get("rime",0.))
	weather.reset(climate)
	weather.clock=float(of.seed%600)
	# Dolu ara ara yağar: yarış bir sağanağın başına gelsin.
	if of.sky=="hail":
		while sin(weather.clock*.021)+.5*sin(weather.clock*.057+1.3)<.5:weather.clock+=5.
		weather.clock-=60.
	weather.sky.dice.seed=of.seed
	weather.sky.clear()
	# Hava yarıştan önce de böyleydi: rüzgâr, sis ve dolu yerini bulsun.
	for i in 120:weather.tick(.5,climate,track.chill,track.damp,track.open)
	weather.sky.clear()
	weather.wetness=look.get("wet",0.)
	weather.glaze=.85 if of.sky=="ice" else 0.
	settle()

# Olayın gücü yarış boyunca değişir; hepsi tohumdan ve geçen süreden.
func force(t:float):
	var f=look.force.duplicate()
	var phase=float(recipe.seed%97)
	if look.get("pace","")=="coming":
		var from=34.+float(recipe.seed%23)
		var on=smoothstep(from,from+22.,t)
		f=[f[0]*on,lerpf(.62,f[1],on),f[2]*smoothstep(from+30.,from+60.,t),(1.-smoothstep(from,from+14.,t))*smoothstep(-20.,20.,t)]
	elif f[0]>.1:f[0]*=.86+.14*sin(t*.043+phase)
	var days=look.get("days",[0.,0.,0.])
	climate.forced=f+[look.get("kind",0)]+days

# racing: yarış saati işliyor. Menüde ve geri sayımda hava sürer ama saat ilerlemez.
func tick(dt:float,racing:bool):
	if racing:
		gone+=dt
		if int(gone*4.)!=int((gone-dt)*4.):force(gone)
		climate.advance(dt)
	weather.tick(dt,climate,data.chill,data.damp,data.open)
	# Yolun buzu ancak don sürerken kalır.
	settle()

func settle():
	lying=L.banded(climate.depth,data.chill)
	if snow.is_empty()!=(lying<.05) or not snow.is_empty() and absf(snow[0]-lying)>.05:
		snow=PackedFloat32Array() if lying<.05 else PackedFloat32Array([lying])
	gale=weather.shove*GALE

# Yağmur, buz ve dolunun kuru yoldan geriye bıraktığı tutuş; oyundaki world/exposure.gd.
func grip(speed:float,paved:float)->float:
	var w=weather
	var film=w.wetness*minf(paved,1.25)
	var water=film*(.1+.26*smoothstep(17.,34.,speed)*smoothstep(.55,1.,w.wetness))
	return clampf((1.-water)*(1.-.5*w.glaze*lerpf(.35,1.,minf(paved,1.)))*(1.-.24*w.pellets),.38,1.)

# Görüş: 1 açık, 0 kapalı.
func sight()->float:return 1.-clampf(maxf(.75*weather.mist,maxf(weather.blind,.4*weather.dust)),0.,.95)

func degrees()->int:return roundi(climate.air_at(data.chill))

func name()->String:return look.name

# Çok oyunculu için: birikmiş olan her şey.
func state()->Dictionary:
	var w=weather
	return {"gone":gone,"time":climate.time,"lying":lying,"rime":climate.rime[0],"clock":w.clock,"wet":w.wetness,"mist":w.mist,"glaze":w.glaze,"pellets":w.pellets,"dust":w.dust,"blind":w.blind,"drift":w.drift}

func take(s:Dictionary):
	gone=s.gone
	climate.time=s.time
	climate.depth.fill(s.lying)
	climate.rime.fill(s.rime)
	var w=weather
	w.clock=s.clock
	w.wetness=s.wet
	w.mist=s.mist
	w.glaze=s.glaze
	w.pellets=s.pellets
	w.dust=s.dust
	w.blind=s.blind
	w.drift=s.drift
	force(gone)
	climate.refresh()
	settle()
