extends Node3D
# What can be heard on a radio, and where it leads. Every day the weather to come, read from
# the same calendar the sky follows; in the evening a voice. Who follows it finds a bag in a
# village, a mast on a hill that can be brought back to life, and a shore where a plane comes
# down once. Whether to go aboard is his to decide; who stays gets a crate every season.
# The places follow from where the voice was first heard, so they are the same after loading.
const L=preload("res://world/land.gd")
const Items=preload("res://life/items.gd")
const Batch=preload("res://world/batch.gd")
const EVENING:=[18.,21.]
const NEEDS:=5.
# Days from the call to the plane, hours it waits.
const WAIT:=3.
const STAYS:=4.
const SEASON:=8.
const GONE:="Deniz uçağıyla adaya gittin"
enum {SILENT,VOICE,NOTE,MAST,CALLED,LANDED,STAYED}

# Pages left behind by others. Found in drawers and on shelves.
const LETTERS:=[
	["Yarım mektup","Anne, otobüs seferleri dün kalktı. Kasabanın girişine kum torbası yığıyorlar. Belediye 'evinizde kalın' diyor ama belediyede kimse yok. Suyu kaynatmadan içmeyin. Yolda bulursam telefon ederim."],
	["Hastane nöbet defteri","Üçüncü gece. Ateş kırkı geçince tanımıyorlar kimseyi. Isırılanların hepsi hasta olmadı; yarası hemen yıkanıp kolonya sürülenlerin çoğu ayakta. Bunu yukarıya yazdım, cevap gelmedi."],
	["Çocuk defteri","Bugün okul yoktu. Dedem tavukları saldı, 'başlarının çaresine baksınlar' dedi. Koyunlar tepeye gitti. Dedem gece ışık yakmıyor, ışığa geliyorlarmış."],
	["Jandarma tutanağı","Şehir merkezine girilmeyecek. Ses çıkarılmayacak. Araç sesi en az iki yüz metreden duyuluyor. Tahliye tekneleri doldu, kalanlara kuzey yolu gösterildi. Mühimmat: yok."],
	["Bakkal veresiye defteri","Son sayfa: Herkes borcunu silsin. Dükkânın anahtarı saksının altında. Konserveyi bölüşün. Tuzu ziyan etmeyin, kışın eti o saklar."],
	["Balıkçının notu","Motoru sattım, benzin kalmadı. Oltayla günde iki balık çıkıyor. Akşam serininde ve sabah erken vuruyor. Buz tutunca kıyıda bekleme, buz seni taşımaz sanma ama güvenme de."],
	["Telsizci kartı","Kıyı İstasyonu her gün hava raporu yayınlar, kayıt kendi kendine döner. Akşam altı ile dokuz arası canlı yayın: D. Kıraç. Tepe vericisi beş litre benzinle dört gün çalışır."],
	["Duvardan koparılmış ilan","KIŞA HAZIRLIK: Kişi başı yüz elli kilo patates, elli kilo un. Tarla ekilmezse kış geçmez. Buğday güzden ekilir, kar altında bekler. Tohumunuzu yemeyin."],
	["Kapıya iliştirilmiş not","Ablama gidiyoruz, üç gün sonra döneriz. Çiçekleri suladım. Dolapta yemek var, bozulmadan yiyin. Anahtar Nermin'de. (Altına başka bir kalemle: On sekiz gün oldu.)"],
	["Taşınma listesi","Alınacaklar: kışlıklar, tapu, fotoğraflar, ilaçlar, kedinin maması. Kalacaklar: piyano, kitaplar, büyük ayna. Hepsinin üstü çizili. En alta 've Pamuk, bulamadık' yazılmış."],
	["Yırtık defter sayfası","Siren çaldı, yemek ocakta. Çocukları arabaya koydum. Komşunun kapısını çaldım, açmadı. Açtı da ben mi beklemedim, bilmiyorum."],
	["Buruşuk not","Merdivenden inme, arka kapıdan çık. Köprüde buluşuruz. Telefonum çekmezse yine köprüde bekle. Akşama kadar beklerim."],
	["Duvar takvimi arkası","Kırk birinci gün. Su günde iki bardak. Kapıya dolabı da çektik. Gece konuşmuyoruz, mum yakmıyoruz. Yağmur yağarsa leğenleri balkona."],
	["Nöbet çizelgesi","22-02 Hasan, 02-06 Elif, 06-10 ben. Son üç gün yalnız benim adım var. Kapıda ses olursa sayma, bekle; onlar sabırsız değil, biz sabırsızız."],
	["Dolaba çizilmiş yazı","Konserve yok, ilaç yok, arama. Bodruma bakan son kişi de bendim. Yukarı mahalleyi dene."],
	["Hasta bakım notu","Ateşi dün kırktı, bugün otuz dokuz. Yarayı kolonyayla iki saatte bir sildim. Su içiyor. Beni tanıdı. Belki."],
	["Katlanmış mektup","Üstünü ben örttüm. Battaniyesi en sevdiğiydi. Buraya bakan olursa yalvarırım kaldırmayın. İlaçların kalanı komodinde, lazım olan alsın."],
	["Yolcu notu","İki gece kaldık. Çatı akmıyor, soba çekiyor. Odunu biz bitirdik, kusura bakmayın; yerine iki kutu kibrit bıraktık."],
	["Haritanın kenarı","Kuzey yolu açık ama uzun. Şehirden geçme. Işık yakan evde insan var; önce seslen, sonra yaklaş. Bizi soran olursa kıyıya indik."]]
const DERYA:=["Derya'nın notu","Telsizi duyduysan buraya kadar geldin demektir, sağ ol. Ben Derya, Kıyı İstasyonu. Tepedeki verici sustu, lambası yandı. Yedek lambayı bu çantada bırakıyorum; ayağım kötü, ikisini birden taşıyamam. Vericinin yanında jeneratör var ama deposu boş: beş litre benzin, iki kangal kablo ve anahtar takımı lazım. Verici çalışırsa adadakiler duyar. Uçakları var. Ben yola çıkıyorum, belki orada buluşuruz."]
const DIARY:=["Derya'nın günlüğü","Tepeye çıktım. Isırık değil, düşerken bacağımı kestim, kaç gündür kapanmıyor. Jeneratörü söktüm, temizledim, benzin olsa çalışacak. Gece ovada tek ışık yok. Yine de her akşam konuşuyorum; biri dinliyor sanki. Sen isen: korkma, düğmeye bas ve konuş. Adada kırk kişiyiz."]

var life
var game
# {"step","town","spot","bag","relay","shore","due","next","fixed","letters"}
var state={}
var tower:MeshInstance3D
var plane:MeshInstance3D
var look:=0.
var owed:=0.

func setup(to):
	life=to
	game=to.game
	state=blank()

static func blank()->Dictionary:
	return {"step":SILENT,"letters":[]}

func clear():
	settle()
	chosen={}
	state=blank()
	forget()

func forget():
	for n in [tower,plane]:
		if n!=null:n.queue_free()
	tower=null
	plane=null

# Someone new has heard nothing yet, but the mast stays as it was left.
func fresh():
	var old=state
	settle()
	chosen={}
	state=blank()
	if old.step in [LANDED,STAYED]:
		forget()
		return
	for k in ["town","spot","relay","shore","fixed","body","sited"]:
		if old.has(k):state[k]=old[k]

func pack()->Dictionary:
	return state

func unpack(from:Dictionary):
	clear()
	state=blank()
	state.merge(from,true)

# --- Where ------------------------------------------------------------------------------

# Looked for beside the game as soon as he has a radio: it takes a tenth of a second.
var task:=-1
var chosen={}

func seek():
	chosen={}
	var from=life.here()
	task=WorkerThreadPool.add_task(func():chosen.merge(places(from)))

func settle():
	if task<0:return
	WorkerThreadPool.wait_for_task_completion(task)
	task=-1

func choose(from:Vector2):
	if state.has("relay"):return
	settle()
	state.merge(chosen if chosen.has("relay") else places(from),true)

func _exit_tree():
	settle()

static func places(from:Vector2)->Dictionary:
	var c=Vector2i(floori(from.x/L.CELL),floori(from.y/L.CELL))
	var town={}
	for i in range(-5,6):
		for j in range(-5,6):
			var n=L.node(c.x+i,c.y+j)
			if n.is_empty() or n.size>3 or n.size<1:continue
			var d=n.p.distance_to(from)
			if d>450. and (town.is_empty() or d<town.p.distance_to(from)):town=n
	if town.is_empty():town=L.nearest_node(from)
	var top=hill(town.p)
	return {"town":town.name,"spot":town.p,"relay":top,"shore":beach(top)}

# The highest open ground within two kilometres, not on a road, not in a village.
static func hill(from:Vector2)->Vector2:
	var best=from+Vector2(700,0)
	var most=-1e9
	for ring in 9:
		for k in 20:
			var p=from+Vector2.from_angle(TAU*(k+.5*(ring%2))/20.)*(620.+165.*ring)
			var s=L.sample(p)
			if s[1]<60. or absf(s[7])<26.:continue
			if L.slope(p).length()>.3:continue
			var town=L.nearest_node(p)
			if not town.is_empty() and p.distance_to(town.p)<town.radius+140.:continue
			var good=s[0]-14.*s[3]-26.*L.slope(p).length()-ring*.6
			if good>most:
				most=good
				best=p
	return best

# Water wide enough to come down on: the sea if it is near, else a lake.
static func beach(from:Vector2)->Vector2:
	for salt in [true,false]:
		for ring in 44:
			var r=300.+130.*ring
			var n=20+ring
			for k in n:
				var p=from+Vector2.from_angle(TAU*k/n)*r
				var d=L.dist(p)
				if d<-40. or d>60. or salt and not L.salty(p):continue
				# To the water's edge.
				for i in 12:
					d=L.dist(p)
					if d>2.5 and d<6.:break
					p+=L.shore_normal(p)*clampf(4.-d,-8.,8.)
				d=L.dist(p)
				if d<2. or d>7. or L.slope(p).length()>.4 or absf(L.road_at(p)[0])<12.:continue
				var out=-L.shore_normal(p)
				if L.dist(p+out*34.)>-20. or L.dist(p+out*60.)>-20.:continue
				return p
	return from

func float_at()->Vector2:
	var out=-L.shore_normal(state.shore)
	var p=state.shore
	for i in 30:
		if L.dist(p)<-4.2:break
		p+=out*.6
	return p

# Which way and how far, for the line under the clock.
func way_to(p:Vector2)->String:
	var d=p.distance_to(life.here())
	return "%s, %s"%[life.wild.side(p-life.here()),"%.1f km"%(d/1000.) if d>950. else "%d m"%(roundi(d/10.)*10)]

func goal()->String:
	match state.step:
		VOICE:
			if state.has("bag") and life.here().distance_to(state.bag)<90.:
				if life.bag.any(func(i):return i.id=="letter" and i.about==-1):return "Derya'nın notunu oku (ÇANTA)"
				return "Derya'nın çantası: %s"%way_to(state.bag)
			return "Derya'nın köyü %s: %s"%[state.town,way_to(state.spot)]
		NOTE:
			var lack=lacking()
			if lack!="" and life.here().distance_to(state.relay)<60.:return "Verici için gereken: %s"%lack
			return "Tepedeki verici: %s"%way_to(state.relay)
		MAST:return "Vericiden yayın yap: %s"%way_to(state.relay)
		CALLED:
			var left=state.due-life.time
			if left>1./24.:return "Uçak %s sonra kıyıda: %s"%[span(left),way_to(state.shore)]
			return "Uçak seni arıyor! Kıyıda ateş yak: %s"%way_to(state.shore)
		LANDED:return "Uçak bekliyor: bin ya da kal" if life.here().distance_to(state.shore)<16. else "Uçak bekliyor: %s"%way_to(state.shore)
		STAYED:
			if state.has("crate"):return "Kıyıda erzak sandığı var: %s"%way_to(state.crate) if life.here().distance_to(state.crate)>4. else ""
	return ""

static func span(days:float)->String:
	var h=roundi(days*24.)
	return "%d gün %d saat"%[h/24,h%24] if h>=24 and h%24>0 else ("%d gün"%(h/24) if h>=24 else "%d saat"%maxi(1,h))

# --- The weather to come ----------------------------------------------------------------

# From the calendar the sky follows, so it is always right.
func forecast()->Array:
	var out=[]
	var chill=(game.felt_chill-game.climate.MIDDLE)/game.climate.DEGREE
	var names=["Bugün","Yarın","Öbür gün"]
	for d in 3:
		var from=life.time if d==0 else floorf(life.time)+d
		var to=floorf(life.time)+d+1.
		var low=99.
		var high=-99.
		var wet=[]
		var wild=[]
		var days=[0.,0.,0.]
		var was=false
		var clouds=0.
		var n=0
		var t=from
		while t<to:
			var sky=game.climate.sky_at(t)
			var air=game.climate.air_now(t,sky[1],sky[0],sky[2])-chill
			low=minf(low,air)
			high=maxf(high,air)
			clouds+=sky[1]
			n+=1
			if sky[0]>.12:
				if not was:wet.append([t,t,air])
				wet[-1][1]=t
				was=true
			else:was=false
			if sky[2]>.3 and wild.is_empty():wild=[t,sky[5],game.climate.snow_share(air)>.5]
			var now=game.climate.days_at(t)
			for i in 3:days[i]=maxf(days[i],now[i])
			t+=.5/24.
		var text="%s: %d° ile %d° arası"%[names[d],roundi(low),roundi(high)]
		if wet.is_empty():text+=", yağış yok" if clouds/maxi(1,n)<.3 else ", bulutlu"
		else:
			var parts=[]
			for w in wet.slice(0,3):parts.append("%s-%s %s"%[clock(w[0]),clock(w[1]+.5/24.),"kar" if game.climate.snow_share(w[2])>.5 else "yağmur"])
			text+=", "+", ".join(parts)
		if low<0. and high>=0.:text+=", gece don"
		for i in 3:
			if days[i]>.4:text+=[". SICAK DALGASI","  AYAZ","  YOĞUN SİS"][i].replace("  ",". ")
		if not wild.is_empty():text+=". FIRTINA UYARISI: %s sularında %s"%[clock(wild[0]),"tipi" if wild[2] and wild[1]!=2 else ["şiddetli fırtına","dolu fırtınası","kuru fırtına","sağanak"][wild[1]]]
		out.append(text+".")
	return out

func clock(t:float)->String:
	return "%02d:00"%(roundi(game.climate.hour_of(t))%24)

# --- Listening --------------------------------------------------------------------------

func listen(radio:Dictionary):
	if radio.get("charge",0.)<.04:
		life.say("Telsizin pili bitmiş. Çalışan bir jeneratörde dolar",6.)
		return
	radio.charge=snappedf(radio.charge-(.013 if radio.id=="field_radio" else .04),.001)
	game.fx.play_sound("radio",.4)
	life.mind.tuned()
	life.sound(life.here(),14.)
	var out=["Kıyı İstasyonu, otomatik hava raporu."]
	out.append_array(forecast())
	out.append_array(life.events.news())
	out.append_array(voice())
	game.hud.life_screen.open_page("Telsiz",out)

func voice()->Array:
	var hour=game.climate.hour_of(life.time)
	var on_air=hour>=EVENING[0] and hour<EVENING[1]
	match state.step:
		SILENT:
			if not on_air:return ["...cızırtı... Sesli yayın her akşam 18:00 ile 21:00 arasında. Kaydı dinliyorsun."]
			choose(life.here())
			state.step=MAST if state.get("fixed",false) else VOICE
			if state.get("fixed",false):return ["Ses: 'Ada burası. Tepedeki vericiden bir kere yayın geldi, sonra sustu. Hâlâ orada biri varsa düğmeye basıp konuşsun.'"]
			return ["Bir kadın sesi, çok zayıf: 'Burası Kıyı İstasyonu, ben Derya. Beni duyan varsa... verici can çekişiyor, bu belki son yayınım. %s köyündeyim. Çantamı meydanda, duvarın dibinde bırakıyorum, içinde ne yapacağın yazıyor. Yalnız değilsin.' Sonra yalnız cızırtı."%state.town]
		VOICE,NOTE:return ["Canlı kanalda yalnız cızırtı var."]
		MAST:return ["Çok uzaktan, kesik kesik: '...ada... duyan... tepeden cevap verin...'"]
		CALLED:return ["Ses: 'Uçak hazırlanıyor. %s sonra kıyıda. Gündüz değil, akşam ışığında geleceğiz: ateşi yak ki seni görelim.'"%span(maxf(0.,state.due-life.time))]
		LANDED:return ["Ses: 'Aşağıdayız, motor çalışıyor. Çok bekleyemeyiz.'"]
	var left=state.get("next",life.time)-life.time
	return ["Ses: 'Kıyıdaki dostumuza selam. Adada herkes iyi. Bir sonraki sandık %s sonra aynı yerde.'"%span(maxf(.05,left))]

func read_letter(item:Dictionary):
	if item.about==-1:
		game.hud.life_screen.open_page(DERYA[0],[DERYA[1]])
		if state.step in [SILENT,VOICE]:
			choose(life.here())
			state.step=NOTE if not state.get("fixed",false) else MAST
		return
	if item.about==-2:
		game.hud.life_screen.open_page(DIARY[0],[DIARY[1]])
		return
	var l=LETTERS[posmod(item.about,LETTERS.size())]
	if not item.about in state.letters:state.letters.append(item.about)
	game.hud.life_screen.open_page(l[0],[l[1],"Okunan sayfa: %d / %d"%[state.letters.size(),LETTERS.size()]])

static func letter(k:int)->Dictionary:
	return {"id":"letter","n":1,"about":k,"name":DERYA[0] if k==-1 else (DIARY[0] if k==-2 else LETTERS[k][0])}

# --- The mast ---------------------------------------------------------------------------

# What is still missing to mend it, "" when all is there.
func lacking()->String:
	var out=[]
	if not life.has("valve"):out.append("verici lambası")
	if Items.count(life.bag,"wire")<2:out.append("%d kablo"%(2-Items.count(life.bag,"wire")))
	if petrol().is_empty():out.append("5 L benzin")
	if life.works.power("wrench")<=0.:out.append("anahtar takımı")
	return ", ".join(out)

func petrol()->Array:
	var b=life.cars.thing("canister",func(i):return i.get("petrol",0.))
	return b if not b.is_empty() and b[1].get("petrol",0.)>=NEEDS-.05 else []

func offers(p:Vector2)->Array:
	var out=[]
	if state.has("relay") and state.step>=NOTE and p.distance_to(state.relay)<4.2:
		if not state.get("fixed",false):
			var lack=lacking()
			if lack=="":out.append(life.offer("relay","ONAR","Verici",null))
			else:out.append(life.offer("tell","VERİCİ","Bozuk","Gereken: %s"%lack))
		elif state.step==MAST:out.append(life.offer("call","YAYIN YAP","Verici",null))
		else:out.append(life.offer("tell","VERİCİ","Çalışıyor","Göstergeler yanıyor. Adadakiler artık seni duyuyor"))
	if state.step==LANDED and p.distance_to(float_at())<12.5:
		out.append(life.offer("aboard","UÇAĞA BİN","Dönüşü yok",null))
		out.append(life.offer("stay","KAL","Erzak iner, uçak gider",null))
	return out

func repair():
	if lacking()!="" or state.get("fixed",false):return
	Items.take(life.bag,"valve")
	Items.take(life.bag,"wire",2)
	var b=petrol()
	b[1].petrol=snappedf(b[1].petrol-NEEDS,.01)
	life.works.wear_out("wrench",12)
	state.fixed=true
	state.step=maxi(state.step,MAST)
	life.say("Verici ısınıyor, ışıkları yandı. Düğmeye bas ve konuş",8.)
	game.fx.play_sound("starter",.4,1.2)
	# The old generator beside it is heard far over the plain.
	life.sound(state.relay,140.)

func call_out():
	if state.step!=MAST:return
	state.step=CALLED
	# On the third day, before the sun goes down.
	state.due=floorf(life.time)+WAIT+17./24.
	life.sound(state.relay,150.)
	game.fx.play_sound("radio",.4)
	game.hud.life_screen.open_page("Yayın",["Düğmeye basıp konuşuyorsun. Uzun bir sessizlik.",
		"Sonra: 'Seni duyuyoruz! Burası ada, kırk bir kişiyiz. Derya nerede? ...Anladık. Başımız sağ olsun.'",
		"'Küçük bir deniz uçağımız var, bir kişilik yer açarız. Üç gün sonra, saat 17:00'de kıyıya ineceğiz. Akşam dokuza kadar bekleriz. Kıyıda ateş yak, yoksa seni bulamayız.'",
		"Jeneratörün sesi ovaya yayılıyor. Burada fazla oyalanma."])

# --- The plane --------------------------------------------------------------------------

func signal_fire()->bool:
	return life.fires.list.any(func(f):return f.lit and f.p.distance_to(state.shore)<45.)

func hours(h:float):
	owed+=h
	if owed<.1:return
	owed=0.
	if state.step==CALLED and life.time>=state.due:
		if life.time>state.due+STAYS/24.:
			state.step=MAST
			state.erase("due")
			life.say("Uçak seni bulamadan döndü. Vericiden yeniden çağırabilirsin",9.)
		elif life.here().distance_to(state.shore)<260. and signal_fire():
			state.step=LANDED
			look=0.
			life.wake() if life.body.asleep else life.stop()
			life.say("Motor sesi! Bir deniz uçağı kıyıya iniyor",9.)
			game.fx.play_sound("plane",.7)
			life.sound(state.shore,120.)
	elif state.step==LANDED and life.time>state.due+STAYS/24.+.05:
		state.step=MAST
		state.erase("due")
		life.say("Uçak daha fazla bekleyemedi ve havalandı",9.)
	elif state.step==STAYED:
		if state.has("crate") and not life.piles.any(func(q):return q.p.distance_to(state.crate)<.5):state.erase("crate")
		if life.time>=state.next:
			state.next+=SEASON
			drop_crate()
			if (life.has("radio") or life.has("field_radio")):life.say("Telsiz: 'Sandığı kıyıya bıraktık, kendine iyi bak'",8.)

func drop_crate():
	var r=RandomNumberGenerator.new()
	r.seed=hash(Vector2i(int(state.next),L.SEED))
	var things=[Items.make("antibiotic"),Items.make("bandage",4),Items.make("flour",4),Items.make("salt"),Items.make("matches"),Items.make("rounds",10),Items.make("chocolate",3),Items.make("bulb",2),Items.make("canister",1,{"petrol":8.})]
	things.append(life.farm.packet(r))
	things.append(life.farm.packet(r))
	things.append(life.skills.book(r))
	var p=(state.shore+L.shore_normal(state.shore)*2.).snappedf(.01)
	state.crate=p
	life.leave_at(p,things)

func aboard():
	if state.step!=LANDED:return
	state.step=STAYED
	state.next=life.time+SEASON
	life.depart(GONE)

func stay():
	if state.step!=LANDED:return
	state.step=STAYED
	state.next=life.time+SEASON
	drop_crate()
	look=0.
	game.fx.play_sound("plane",.6)
	game.hud.life_screen.open_page("Kıyıda",["Pilot kapıyı açık tutuyor. Başını sallıyorsun: hayır.",
		"'Burada mı kalacaksın? ...Tarlan, evin var demek. Peki. O zaman Kıyı İstasyonu artık sensin.'",
		"Bir sandık indiriyorlar. Her mevsim bir tane daha gelecek. Uçak suyu yararak uzaklaşıyor, ses kayboluyor.",
		"Hikâye burada bitiyor, hayat bitmiyor."])

# --- Close by ---------------------------------------------------------------------------

func tick(dt:float):
	look-=dt
	if life.driving():bump()
	if look>0.:return
	look=.5
	var p=life.here()
	if task<0 and chosen.is_empty() and not state.has("relay") and (life.has("radio") or life.has("field_radio")):seek()
	if state.step==VOICE and not state.has("bag") and p.distance_to(state.spot)<60. and not life.house.inside:lay_bag()
	if state.has("relay") and (state.step>=NOTE or state.get("fixed",false)):
		var d=p.distance_to(state.relay)
		if d<(180. if state.has("sited") else 78.) and tower==null:
			site()
			raise_tower()
		elif d>240. and tower!=null:
			tower.queue_free()
			tower=null
		if d<70. and not state.has("body"):lay_body()
	if state.step==LANDED and plane==null:raise_plane()
	elif state.step!=LANDED and plane!=null:
		plane.queue_free()
		plane=null

# The exact spot, once the trees and rocks around it are known: the nearest one clear of them.
func site():
	if state.has("sited"):return
	state.sited=true
	var solids=game.scene.solids_near(state.relay,60.)
	for k in 160:
		var p=state.relay+Vector2.from_angle(k*2.4)*sqrt(k)*3.2
		if L.slope(p).length()>.34 or absf(L.road_at(p)[0])<18.:continue
		if solids.any(func(o):return Vector2(o.x,o.y).distance_to(p+Vector2(1.,-1.))<o.z+5.2):continue
		state.relay=p.snappedf(.01)
		return

# By a wall on the square, where one can walk.
func lay_bag():
	var at=state.spot
	for k in 24:
		at=game.walker.safe(state.spot+Vector2.from_angle(k*2.4)*(2.+k*.7))
		if L.drive_dist(at)>1.5 and at.distance_to(state.spot)<26.:break
	state.bag=at.snappedf(.01)
	life.leave_at(at,[letter(-1),Items.make("valve"),Items.make("wire"),Items.make("bandage",2)])

func lay_body():
	state.body=true
	var at=(state.relay+Vector2(-3.4,1.6)).snappedf(.01)
	life.piles.append({"p":at,"y":0.,"things":[letter(-2),Items.make("flashlight"),Items.make("wire"),Items.make("cologne")],"day":snappedf(life.time,.001),"who":Items.outfit({"top":Items.make("sweater"),"legs":Items.make("jeans"),"feet":Items.make("boots"),"coat":Items.make("raincoat")}),"turn":1.1})
	life.redraw_heaps()

# Hut and legs of the mast, for whoever walks or drives there.
func discs(p:Vector2)->Array:
	var out=[]
	if tower==null or p.distance_to(state.relay)>40.:return out
	for x in [-1.,1.]:
		for y in [-1.,1.]:out.append(Vector3(state.relay.x+x*1.1,state.relay.y-3.+y*1.1,.22))
	for x in [-.8,0.,.8]:out.append(Vector3(state.relay.x+2.6+x,state.relay.y-.6,.95))
	return out

func bump():
	var sim=game.sim
	for d in discs(sim.p):
		var off=sim.p-Vector2(d.x,d.y)
		var reach=d.z+1.25
		if off.length_squared()>=reach*reach:continue
		var hard=sim.v.length()
		sim.p=Vector2(d.x,d.y)+(off.normalized() if off.length()>.01 else Vector2.RIGHT)*(reach+.02)
		sim.v=sim.v.bounce(off.normalized())*.25 if off.length()>.01 else Vector2.ZERO
		if hard>3.:
			game.fx.play_sound("dent",.6)
			life.jolted(clampf(hard/40.,0.,.6))

# --- Drawing ----------------------------------------------------------------------------

func raise_tower():
	var b=Batch.new()
	b.chill=L.cold(state.relay)
	b.tag=Vector2(5.,.2)
	var at=state.relay
	var y=L.y(at)
	var ground=func(q:Vector2):return L.y(at+q)-y
	mast(b,Vector3(0,ground.call(Vector2(0,-3.)),-3.))
	hut(b,Vector3(2.6,ground.call(Vector2(2.6,-.6)),-.6))
	tower=b.put(self,game.scene.mat)
	tower.position=L.xyz(at,0.)

# A lattice of steel, sixteen metres, painted in red and white.
static func mast(b,c:Vector3):
	const TALL:=16.
	const N:=8
	var wide=func(k):return lerpf(1.1,.22,k/float(N))
	for k in N:
		var col=Color("b23a2e") if k%2==0 else Color("d9d6cc")
		var y0=TALL*k/N
		var y1=TALL*(k+1)/N
		var w0=wide.call(k)
		var w1=wide.call(k+1)
		for s in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
			var t=Vector2(-s.y,s.x)
			b.rod(c+Vector3(s.x*w0,y0-(.4 if k==0 else 0.),s.y*w0),c+Vector3(s.x*w1,y1,s.y*w1),.05,col,4,.045)
			b.rod(c+Vector3(s.x*w0,y0,s.y*w0),c+Vector3(t.x*w1,y1,t.y*w1),.026,col*.9,4,.026)
			b.rod(c+Vector3(s.x*w1,y1,s.y*w1),c+Vector3(t.x*w1,y1,t.y*w1),.026,col*.95,4,.026)
	b.rod(c+Vector3(0,TALL,0),c+Vector3(0,TALL+2.6,0),.04,Color("d9d6cc"),5,.02)
	for k in 3:b.rod(c+Vector3(-.6,TALL+.5+k*.7,0),c+Vector3(.6,TALL+.5+k*.7,0),.02,Color("9aa1a6"),4,.02)

static func hut(b,c:Vector3):
	var wall=Color("b9b3a2")
	b.box(c+Vector3(0,1.1,0),Vector3(2.5,2.3,1.9),wall)
	b.box(c+Vector3(0,.05,0),Vector3(2.7,.3,2.1),Color("7d7b73"))
	for i in 5:b.box(c+Vector3(-1.1+.55*i,2.36,0),Vector3(.53,.1,2.3),Color("77503e")*(.92+.1*(i%2)))
	b.box(c+Vector3(-.5,1.,.97),Vector3(.8,1.85,.06),Color("4c5f58"))
	b.box(c+Vector3(-.2,1.,1.01),Vector3(.06,.14,.05),Color("c8b56a"))
	b.box(c+Vector3(.6,1.35,.97),Vector3(.6,.5,.05),Color("2c3a42"))
	# The panel with its dials, and the generator under a lean-to.
	b.box(c+Vector3(-1.29,1.25,.2),Vector3(.1,.8,.7),Color("5c666c"))
	for i in 3:b.box(c+Vector3(-1.36,1.45,.0+.2*i),Vector3(.04,.12,.12),Color("e4dcc2"))
	b.box(c+Vector3(-1.36,1.08,.2),Vector3(.04,.1,.4),Color("c9853a"))
	b.box(c+Vector3(.4,.4,1.35),Vector3(.75,.55,.5),Color("a83a2d"))
	b.box(c+Vector3(.4,.72,1.35),Vector3(.6,.1,.42),Color("3a4046"))

func raise_plane():
	var b=Batch.new()
	b.chill=-1.
	b.tag=Vector2(5.,.2)
	seaplane(b)
	plane=b.put(self,game.scene.mat)
	var at=float_at()
	plane.position=L.xyz(at,.05)
	# Along the shore, nose to the open side.
	var way=L.shore_normal(state.shore).orthogonal()
	plane.rotation.y=-Vector2.UP.angle_to(way)

static func seaplane(b):
	var body=Color("e3dfd2")
	var red=Color("b8402f")
	var rings=[[1.55,-3.1,.3,.32],[1.6,-2.5,.5,.55],[1.75,-1.2,.62,.78],[1.75,.4,.6,.75],[1.7,2.2,.36,.45],[1.85,4.2,.12,.18]]
	for i in rings.size()-1:
		var p=rings[i]
		var q=rings[i+1]
		for k in 8:
			var a=TAU*(k+.5)/8.
			var c=TAU*(k+1.5)/8.
			b.quad(Vector3(cos(a)*p[2],p[0]+sin(a)*p[3],p[1]),Vector3(cos(c)*p[2],p[0]+sin(c)*p[3],p[1]),Vector3(cos(c)*q[2],q[0]+sin(c)*q[3],q[1]),Vector3(cos(a)*q[2],q[0]+sin(a)*q[3],q[1]),body if sin(a)>-.3 else red)
	b.box(Vector3(0,1.55,-3.2),Vector3(.5,.55,.3),Color("3a4046"))
	b.box(Vector3(0,1.55,-3.42),Vector3(.09,2.1,.05),Color("5a4636"))
	b.box(Vector3(0,2.15,-1.65),Vector3(.95,.5,.7),Color("33505e"))
	for s in [-1.,1.]:b.box(Vector3(s*.6,1.95,-.7),Vector3(.06,.45,1.5),Color("33505e"))
	# High wing with struts, tail, two floats.
	b.box(Vector3(0,2.62,-.9),Vector3(10.6,.14,1.5),body)
	for s in [-1.,1.]:
		b.box(Vector3(s*4.6,2.63,-.9),Vector3(1.3,.15,1.52),red)
		b.rod(Vector3(s*.5,1.25,-.8),Vector3(s*2.9,2.56,-.9),.05,Color("9aa1a6"),5,.05)
		b.rod(Vector3(s*.45,1.1,-1.7),Vector3(s*1.15,.42,-1.8),.05,Color("9aa1a6"),5,.05)
		b.rod(Vector3(s*.45,1.1,.4),Vector3(s*1.15,.42,.5),.05,Color("9aa1a6"),5,.05)
		b.rod(Vector3(s*1.15,.22,-3.2),Vector3(s*1.15,.2,-2.2),.08,body*.92,6,.3,false)
		b.rod(Vector3(s*1.15,.2,-2.2),Vector3(s*1.15,.2,.6),.3,body*.92,6,.3)
		b.rod(Vector3(s*1.15,.2,.6),Vector3(s*1.15,.3,2.4),.3,body*.92,6,.07)
	b.box(Vector3(0,1.95,3.95),Vector3(3.3,.09,.85),body)
	b.box(Vector3(0,2.55,4.05),Vector3(.1,1.35,.95),red)
