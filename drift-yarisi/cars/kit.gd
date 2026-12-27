extends RefCounted
# Parça sistemi. Bir arabanın bütün kurulumu tek satırlık koddur: "kite#a02.1.003.34 APX 27.27".
# '#'ten sonrası noktayla ayrılır: görünen parçalar, yüzey, mekanik, plaka yazısı, kapı numarası.
# Her harf bir yuvadır, 0 fabrika çıkışı demektir; hiç parçası olmayan arabanın kodu yalnız adıdır.
# Aynı kod kayıtta, profilde ve odadaki öteki telefonlarda da geçer: sıralar değişmez, yenisi sona eklenir.
#
# Parçanın kendisi araba bilmez: cars/smith.gd onu gövdenin ölçülerinden kurar.
const Smith=preload("res://cars/smith.gd")
const Cars=preload("res://cars/list.gd")
const PAINTS:=[Color("fff8e9"),Color("c8392b"),Color("35617b"),Color("e0a32e"),Color("3f7d5a"),Color("2a2d33"),Color("d96f2c"),Color("6d4a86"),
	Color("7fb8c2"),Color("9b9ea0"),Color("8a1f2d"),Color("1f4f8f"),Color("b7c04a"),Color("d06ab0"),Color("5a4434"),Color("e8e2cf")]
const DIGITS:="0123456789abcdefghijklmnopqrstuvwxyz"
const MESH:=["arches","split","canard","skirt","wing","hood","diff","hook","roof","armour","rim","rimcol","inch","width","exhaust","tint","livery","cage","plate","frame"]
const SKIN:=["second","finish"]
const WORK:=["motor","turbo","tank","light","tyre","grip","brake","height","camber","lock","lsd","hand","bias"]

const PAGES:=[["body","GÖVDE"],["wheel","TEKERLEK"],["motor","MOTOR"],["drive","SÜRÜŞ"],["inside","İÇ"]]
# Yuvalar. Her seçenek: ad, fiyat ve sürüşe katkısı. İlki fabrika çıkışıdır.
#   çarpanlar: pull çekiş, top son hız, kg ağırlık, cg ağırlık merkezi, snap dönüş isteği, save toparlama, stop fren
#   toplananlar: gf/gr ön/arka tutuş, angle drift açısı, rain ıslakta, winter karda, loose toprakta geri kazanılan, armour zırh
const SLOTS:={
"arches":{"page":"body","name":"Çamurluk","opts":[["Fabrika",0],["Sokak",1200,{"gf":.006,"gr":.006}],["Geniş",2800,{"gf":.016,"gr":.018,"kg":1.012,"top":.996}],["Köşeli",3200,{"gf":.018,"gr":.02,"kg":1.015,"top":.994}]]},
"split":{"page":"body","name":"Ön dudak","opts":[["Fabrika",0],["Kısa",500,{"gf":.004}],["Orta",900,{"gf":.009,"top":.998}],["Uzun",1500,{"gf":.015,"top":.995}]]},
"canard":{"page":"body","name":"Yan kanatçık","opts":[["Yok",0],["Takılı",700,{"gf":.006,"top":.998}]]},
"skirt":{"page":"body","name":"Marşpiyel","opts":[["Yok",0],["İnce",600,{"top":1.002}],["Geniş",1100,{"gf":.003,"gr":.004}]]},
"wing":{"page":"body","name":"Kanat","opts":[["Fabrika",0],["Sökük",150,{"gr":-.006,"top":1.004,"kg":.997}],["Ördek kuyruk",900,{"gr":.006}],["GT kanat",1800,{"gr":.018,"top":.985,"save":1.02}],["Kuğu boynu",2600,{"gr":.023,"top":.987,"save":1.03}],["Çift katlı",3200,{"gr":.03,"top":.97,"save":1.05}]]},
"hood":{"page":"body","name":"Kaput","opts":[["Fabrika",0],["Hava yarıklı",700,{"pull":1.006}],["Kepçeli",950,{"pull":1.01}],["Karbon",1400,{"kg":.988}],["Karbon yarıklı",1900,{"kg":.988,"pull":1.006}],["Karbon kepçeli",2100,{"kg":.988,"pull":1.01}]]},
"diff":{"page":"body","name":"Difüzör","opts":[["Yok",0],["Karbon",1300,{"gr":.009,"top":1.002}]]},
"hook":{"page":"body","name":"Çeki kancası","opts":[["Yok",0],["Kırmızı",150]]},
"roof":{"page":"body","name":"Tavan","opts":[["Fabrika",0],["Bagaj",450,{"kg":1.01,"top":.996}],["Işık çubuğu",650],["Bagaj ve ışık",1000,{"kg":1.012,"top":.995}],["Hava ağzı",600]]},
"armour":{"page":"body","name":"Zırh","opts":[["Yok",0],["Ön koruma",1600,{"kg":1.045,"armour":.18,"top":.992}],["Tam zırh",4200,{"kg":1.13,"armour":.42,"top":.975,"gf":-.006}]]},
"rim":{"page":"wheel","name":"Jant","opts":[["Fabrika",0],["Beş kol",600],["Altı kol",700],["İkiz kol",800],["On kol",800],["Yarış",1200,{"kg":.995}],["Örgü",1100],["Çelik",250,{"kg":1.004}],["Derin",1300],["Telli",1000],["Yıldız",900],["Türbin",950],["Disk",700,{"top":1.002}]]},
"inch":{"page":"wheel","name":"Jant çapı","opts":[["Fabrika",0],["Küçük",300,{"loose":.04}],["Büyük",700,{"gf":.004,"gr":.004,"cg":.995}],["Çok büyük",1100,{"gf":.006,"gr":.006,"kg":1.004,"cg":.99}]]},
"width":{"page":"wheel","name":"Lastik genişliği","opts":[["Fabrika",0],["Arka geniş",800,{"gr":.018,"top":.998}],["Dört geniş",1500,{"gf":.018,"gr":.02,"top":.995}]]},
"motor":{"page":"motor","name":"Motor","step":[700,.055],"opts":[["Fabrika",0],["Bakım",0,{"up":1.055}],["Spor",0,{"up":1.11}],["Yarış",0,{"up":1.165}]]},
"turbo":{"page":"motor","name":"Turbo","opts":[["Fabrika",0],["Hızlı dolan",2400,{"pull":1.045,"lag":.04,"spool":.8}],["Büyük",4600,{"pull":1.115,"top":1.012,"lag":.2,"spool":1.5}],["Kompresör",3800,{"pull":1.075,"kg":1.015}]]},
"exhaust":{"page":"motor","name":"Egzoz","opts":[["Fabrika",0],["Tek büyük",800,{"pull":1.01,"eq":[3.,2.,-1.,0.],"pop":1.5}],["İkili",900,{"pull":1.01,"eq":[1.,2.5,1.,0.],"pop":1.3}],["Dörtlü",1400,{"pull":1.014,"eq":[0.,2.,2.5,2.],"pop":1.3}],["Yandan",1100,{"pull":1.012,"eq":[4.,3.,0.,-1.],"pop":2.}]]},
"tank":{"page":"motor","name":"Turbo deposu","step":[500,.28],"opts":[["Fabrika",0],["Orta",0,{"tank":1.28}],["Büyük",0,{"tank":1.56}],["Çok büyük",0,{"tank":1.84}]]},
"light":{"page":"motor","name":"Hafifletme","opts":[["Fabrika",0],["Az",1100,{"kg":.96}],["Orta",2600,{"kg":.92}],["Çok",5200,{"kg":.87,"armour":-.06}]]},
"tyre":{"page":"drive","name":"Lastik","opts":[["Fabrika",0],["Yarı kaygan",1900,{"gf":.03,"gr":.03,"rain":-.35,"winter":-.15,"loose":-.03}],["Drift",1200,{"gf":.012,"gr":-.03,"angle":.05,"save":1.04,"rain":-.1}],["Yağmur",1300,{"gf":-.05,"gr":-.05,"rain":.66}],["Kar",1300,{"gf":-.075,"gr":-.075,"rain":.2,"winter":.55,"loose":.03}],["Arazi",1500,{"gf":-.05,"gr":-.05,"top":.985,"rain":.1,"winter":.2,"loose":.12}]]},
"grip":{"page":"drive","name":"Lastik hamuru","step":[600,.035],"opts":[["Fabrika",0],["Orta",0,{"hold":1.035}],["Yumuşak",0,{"hold":1.07}],["Çok yumuşak",0,{"hold":1.105}]]},
"brake":{"page":"drive","name":"Fren","opts":[["Fabrika",0],["Spor",900,{"stop":1.08}],["Yarış",2200,{"stop":1.17,"kg":.997}]]},
"tint":{"page":"inside","name":"Cam filmi","opts":[["Fabrika",0],["Açık",200],["Koyu",200],["Ayna",450]]},
"cage":{"page":"inside","name":"Takla demiri","opts":[["Yok",0],["Yarım",900,{"kg":1.012,"save":1.01,"armour":.05}],["Tam",1800,{"kg":1.022,"save":1.02,"armour":.1}]]}}

# Sürgüler: bedava ve her an değişir. least..most adım; 0 fabrika.
const TUNE:=[
	{"id":"height","name":"Yükseklik","least":-4,"most":4,"low":"alçak: viraj","high":"yüksek: toprak, kar"},
	{"id":"camber","name":"Ön kamber","least":0,"most":8,"low":"dik: fren","high":"yatık: viraj"},
	{"id":"lock","name":"Direksiyon açısı","least":0,"most":6,"low":"","high":"geniş drift"},
	{"id":"lsd","name":"Diferansiyel","least":-3,"most":3,"low":"açık: viraj","high":"kilitli: drift"},
	{"id":"hand","name":"El freni","least":-3,"most":3,"low":"kısa","high":"sert giriş"},
	{"id":"bias","name":"Fren dengesi","least":-4,"most":4,"low":"arka: çevik","high":"ön: sakin"}]

const RIMS:=["","five","six","twin","ten","split","mesh","steel","dish","wire","star","turbine","disc"]
const INKS:=["","black","silver","white","gold","bronze","red","sky","grey","chrome"]
const LIVERY:=["Yok","Kama","Çift şerit","Alt bant","Tek şerit","Dama","Çapraz"]
const FINISH:=["Parlak","Mat","Metalik","Sedef","Krom","Karbon"]
const PLATES:=["Fabrika","Türkiye","Norrvik","Albion","Hoshiro","Yarış","Plakasız"]
const FRAMES:=["black","chrome","red","gold"]
# Bu yuvalar seçenek sayısını SLOTS dışından alır.
const MORE:={"rimcol":10,"livery":7,"plate":7,"frame":4,"second":17,"finish":6}

# İlk üç araba elle çizilmiştir. Parçalar için gövdelerinin ölçüleri burada; kendi çizimleri değişmez.
const BY_HAND:={
"coupe":{"class":"classic","half":[1.,2.4],"fore":1.46,"aft":1.42,"wheel":{"r":.415,"w":[.23,.23],"rim":"five","col":"steel","size":.65},"second":"272328",
	"deck":[[-2.36,.82],[-2.2,.98],[-1.13,1.03],[1.52,1.03],[2.2,1.02],[2.31,.86]],"wide":[[-2.36,.86],[-2.2,.96],[-1.9,.985],[1.9,.985],[2.2,.95],[2.31,.84]],"sill":[[-2.36,.4],[-2.05,.35],[2.05,.35],[2.31,.42]],"waist":.7,"tuck":.075,"crown":.0,
	"cab":{"x":.9,"lean":.31,"cowl":-1.13,"front":-.54,"back":1.03,"tail":1.52,"roof":[[-.54,1.56],[.3,1.585],[1.03,1.56]],"crown":.02},"trim":.034,"plates":{"rear":[.785,.012],"front":[.54,.012]},"parts":[]},
"pickup":{"class":"work","half":[1.02,2.56],"fore":1.6,"aft":1.52,"wheel":{"r":.415,"w":[.25,.25],"rim":"steel","col":"steel","size":.65},"second":"272328",
	"deck":[[-2.53,1.],[-2.4,1.13],[-1.24,1.17],[.45,1.17],[.5,1.2],[2.52,1.2]],"wide":[[-2.53,.9],[-2.4,.99],[2.4,1.01],[2.52,.98]],"sill":[[-2.53,.5],[-2.2,.44],[2.2,.46],[2.52,.52]],"waist":.6,"tuck":.05,"crown":.0,
	"cab":{"x":.93,"lean":.27,"cowl":-1.24,"front":-.72,"back":.34,"tail":.44,"roof":[[-.72,1.77],[.34,1.77]],"crown":.02},"plates":{"rear":[.74,.012],"front":[.6,.012]},"bed":true,"parts":[]},
"van":{"class":"work","half":[1.04,2.7],"fore":1.65,"aft":1.6,"wheel":{"r":.415,"w":[.23,.23],"rim":"steel","col":"steel","size":.65},"second":"35617b",
	"deck":[[-2.68,1.05],[-2.42,1.22],[-2.3,1.24],[2.64,1.24],[2.7,1.2]],"wide":[[-2.68,.92],[-2.55,1.02],[2.55,1.03],[2.7,.92]],"sill":[[-2.68,.44],[-2.3,.38],[2.3,.38],[2.7,.44]],"waist":.6,"tuck":.03,"crown":.0,
	"cab":{"x":.98,"lean":.1,"cowl":-2.3,"front":-1.6,"back":2.45,"tail":2.6,"roof":[[-1.6,2.14],[-1.3,2.2],[2.3,2.2],[2.45,2.16]],"crown":.01},"plates":{"rear":[.8,.012],"front":[.55,.012]},"parts":[]}}

# --- Kod ----------------------------------------------------------------------------------
static func base(id:String)->String:return id.get_slice("#",0)
static func code(id:String)->String:return id.substr(id.find("#")+1) if "#" in id else ""

static func count(slot:String)->int:
	if MORE.has(slot):return MORE[slot]
	if SLOTS.has(slot):return SLOTS[slot].opts.size()
	for t in TUNE:
		if t.id==slot:return t.most-t.least+1
	return 1

static func tuning(slot:String)->Dictionary:
	for t in TUNE:
		if t.id==slot:return t
	return {}

# Kod çözülür; bilinmeyen, sınırı aşan ya da bu arabaya olmayan parça fabrikaya döner.
static func read(id:String)->Dictionary:
	var out={}
	var car=base(id)
	var rows=code(id).split(".")
	var k=0
	for list in [MESH,SKIN,WORK]:
		var s=rows[k] if k<rows.size() else ""
		for i in mini(s.length(),list.size()):
			var v=DIGITS.find(s[i])
			if v<=0 or v>=count(list[i]):continue
			var t=tuning(list[i])
			# Eksi adımlar artıların arkasından sayılır.
			if not t.is_empty() and v>t.most:v=t.most-v
			if allowed(car,list[i],v):out[list[i]]=v
		k+=1
	if rows.size()>3:
		var t=plate_text(rows[3])
		if t!="":out.text=t
	if rows.size()>4:
		var t=number_text(rows[4])
		if t!="":out.number=t
	return out

static func write(car:String,build:Dictionary)->String:
	var rows=[]
	for list in [MESH,SKIN,WORK]:
		var s=""
		for slot in list:
			var v=int(build.get(slot,0))
			if v<0:v=tuning(slot).most-v
			s+=DIGITS[v]
		rows.append(s.rstrip("0"))
	rows.append(build.get("text",""))
	rows.append(build.get("number",""))
	while not rows.is_empty() and rows[-1]=="":rows.pop_back()
	return car if rows.is_empty() else car+"#"+".".join(rows)

# Başkasından gelen ya da dosyadan okunan kod.
static func clean(id)->String:
	if typeof(id)!=TYPE_STRING:return ""
	var t=(id as String).left(90)
	return write(base(t),read(t))

# Gövdenin çizimini değiştirenler; boya, sürgü ve motor yeni bir çizim istemez.
static func shape(id:String)->String:
	if not "#" in id:return id
	var rows=code(id).split(".")
	var text=[rows[0],rows[3] if rows.size()>3 else "",rows[4] if rows.size()>4 else ""]
	var key="|".join(text)
	return base(id) if key=="||" else base(id)+"#"+key

# Plaka: harf, rakam, boşluk ve çizgi. Uygunsuz olanlar tutulmaz.
const LETTERS:="ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789 -"
const FOUL:=["AMK","AMQ","AMINA","SIK","S1K","SIKT","PIC","P1C","YARAK","YARRA","OROSPU","OC","GOT","G0T","FUCK","FUK","FCK","SHIT","SH1T","CUNT","DICK","COCK","NIGG","N1GG","FAG","RAPE","SEX","PORN","NAZI","HITLER","KKK","SS88","1488","PUTA","BITCH"]
static func plate_text(t:String)->String:
	var out=""
	for c in t.to_upper().left(20):
		var at="ÇĞİÖŞÜ".find(c)
		if at>=0:c="CGIOSU"[at]
		if c in LETTERS and not (c==" " and (out=="" or out.ends_with(" "))):out+=c
	out=out.left(10).strip_edges()
	return "" if foul(out) else out
static func foul(t:String)->bool:
	var flat=t.replace(" ","").replace("-","")
	for w in FOUL:
		# İki üç harfli sözler ancak tek başlarına ya da rakamların arasında aranır: "SOCK" masumdur.
		if w.length()>3 and w in flat:return true
		if w.length()<=3:
			var i=flat.find(w)
			while i>=0:
				var left=i==0 or flat[i-1].is_valid_int()
				var right=i+w.length()==flat.length() or flat[i+w.length()].is_valid_int()
				if left and right:return true
				i=flat.find(w,i+1)
	return false
static func number_text(t:String)->String:
	var out=""
	for c in t.left(8):if c in "0123456789":out+=c
	return out.left(3)
# Türkiye düzeni: il kodu 01–81, bir ile üç harf, iki ile dört rakam.
static func turkish(t:String)->bool:
	var p=t.split(" ",false)
	if p.size()!=3 or p[0].length()!=2 or not p[0].is_valid_int() or int(p[0])<1 or int(p[0])>81:return false
	if p[1].length()<1 or p[1].length()>3 or p[2].length()<2 or p[2].length()>4 or not p[2].is_valid_int():return false
	for c in p[1]:if not c in LETTERS.left(26) or c in "QWX":return false
	return true

# --- Hangi arabaya ne olur ----------------------------------------------------------------
static func spec(car:String)->Dictionary:
	if BY_HAND.has(car):return (BY_HAND[car] as Dictionary).merged(Cars.PLAIN)
	return Cars.of(car)

static func allowed(car:String,slot:String,v:int)->bool:
	if v==0:return true
	var s=spec(car)
	if s.is_empty():return false
	var bare=s.get("bare",false)
	var open=s.has("cab") and s.cab.get("open",false)
	var work=s.get("class","")=="work"
	# Tekeri burnun ucunda duran arabaya ön parça takılmaz.
	var nose:float=-s.fore-s.wheel.r-s.deck[0][0]
	match slot:
		"arches","skirt":return not bare
		"canard":return not bare and not work and nose>.2
		"diff":return not bare and not work
		"wing":return not work and not bare
		"split":return not bare and nose>.2
		"hood":return not bare
		"tint":return s.has("cab") and not open
		"cage":return s.has("cab") and not bare
		"roof":return s.has("cab") and not open and not crowded(s)
		"exhaust":return s.get("engine","")!="ev"
		"turbo":return s.get("engine","")!="ev"
		"armour":return not bare
		"livery":return not bare
		"height":return v>=-lowest({"spec":s})
	return true

# Tavanında zaten bir şey duran araba.
static func crowded(s:Dictionary)->bool:
	var top=0.
	for q in s.cab.roof:top=maxf(top,q[1])
	for p in s.parts:
		if p[0] in ["box","boxes"] and p[1][1]>top-.02:return true
		if p[0] in ["rod","rods"] and maxf(p[1][1],p[2][1])>top+.03:return true
	return false

# --- Görünen parçalar ---------------------------------------------------------------------
# Arabanın ölçülerine parçalar eklenmiş yeni bir satır; gövdeyi yine cars/smith.gd kurar.
static func apply(from:Dictionary,b:Dictionary)->Dictionary:
	var s=from.duplicate(true)
	var m=Smith.new()
	m.s=s
	m.z0=s.deck[0][0]
	m.z1=s.deck[-1][0]
	var drop=func(kinds:Array):s.parts=s.parts.filter(func(p):return not p[0] in kinds)
	var at=func(slot:String)->int:return int(b.get(slot,0))
	var w=s.wheel
	if at.call("rim")>0:
		w.rim=RIMS[b.rim]
		w.erase("cap")
		if not at.call("rimcol")>0 and w.col=="black":w.lip="silver"
	if at.call("rimcol")>0:w.col=INKS[b.rimcol]
	if at.call("inch")>0:w.size=clampf(w.get("size",.68)+[0.,-.1,.07,.13][b.inch],.5,.87)
	if at.call("width")>0:
		w.w=[w.w[0]+(.03 if b.width==2 else 0.),w.w[1]+.04]
	var had=[0.,0.]
	for p in s.parts:if p[0]=="arches":had=[p[1],p[2]]
	if at.call("arches")>0:
		drop.call(["arches"])
		var k=b.arches
		s.parts.append(["arches",maxf(had[0],[0.,.035,.085,.1][k]),maxf(had[1],[0.,.045,.105,.11][k]),[0.,.06,.12,.1][k],"second",k==3])
		if k>1:w.w=[w.w[0]+.045,w.w[1]+.06]
	if at.call("split")>0:
		drop.call(["splitter"])
		s.parts.append(["splitter",[0.,.053,.106,.164][b.split],m.sill(m.z0)+.016,.035,"second" if b.split<3 else "carbon",m.wide(m.z0+.22)*.97,true])
	if at.call("canard")>0:s.parts.append(["canards","second"])
	if at.call("skirt")>0:s.parts.append(["skirt",[0.,.03,.065][b.skirt],.1,"second"])
	if at.call("wing")>0:
		drop.call(["wing","lip"])
		if b.wing>1:s.parts.append(["aero",["","","ordek","gt","kugu","cift"][b.wing],"second","carbon"])
	if at.call("diff")>0:s.parts.append(["diffuser","carbon"])
	# Desen boyanın hemen üstünde, ek yerlerinin ve hava ağızlarının altında durur; fabrikanın şeritleri kalkar.
	if at.call("livery")>0:
		s.parts=s.parts.filter(func(p):return not (p[0] in ["patch","pair"] and p[1] in ["side","top","roof"] and p[3] in ["second","white","red","navy","gold","sky","bronze","fog"]))
		s.parts=livery(b.livery,m,s)+s.parts
	# Yeni kaput eskisinin çıkıntılarını ve ağızlarını da götürür.
	if at.call("hood")>0 and s.has("cab"):
		s.parts=s.parts.filter(func(p):return not on_hood(p,m,s))
		s.parts.append(["hood",["","hava","kepce","karbon","karbon hava","karbon kepce"][b.hood]])
	if at.call("exhaust")>0:
		drop.call(["pipes"])
		s.parts.append(["blast",["","top","cift","dort","yan"][b.exhaust]])
	var over=.02
	for p in s.parts:if p[0]=="patch" and p[1]=="side" and p.size()>4:over=maxf(over,p[4])
	over=minf(over,.05) if not s.has("plates") else s.get("trim",.026)
	if at.call("armour")>0:s.parts.append(["shield",b.armour,over+.0225])
	if at.call("hook")>0:s.parts.append(["hook"])
	if at.call("roof")>0:s.parts.append(["roofkit",["","bagaj","lamba","bagaj lamba","kepce"][b.roof]])
	if at.call("tint")>0:s.cab.tint=[null,"tint1","tint2","tint3"][b.tint]
	if at.call("cage")>0:s.parts.append(["cage",b.cage])
	if b.has("number"):
		s.parts.append(["digits",b.number,over+(.03 if at.call("armour")>1 else .004)])
	if at.call("plate")>0 or b.has("text"):
		var k=maxi(1,at.call("plate"))
		for where in ["rear","front"]:
			var y=m.sill(m.z1 if where=="rear" else m.z0)+.2
			var out=.02
			var found=false
			for p in s.parts.duplicate():
				if p[0]=="patch" and p[1]==where and p[3] is String and p[3]=="plate":
					y=(p[2][2][1]+p[2][0][1])*.5 if p[2][0] is Array else (p[2][2]+p[2][3])*.5
					out=p[4] if p.size()>4 else .012
					found=true
					s.parts.erase(p)
			if s.has("plates"):
				y=s.plates[where][0]
				out=s.plates[where][1]
			elif not found:
				for p in s.parts:
					if p[0]=="bumper" and p[1]==where:
						y=(p[2]+p[3])*.5
						out=p[4]+.02
			for p in s.parts:if p[0] in ["patch","pair"] and p[1]==where and p.size()>4 and p[4]<.1:out=maxf(out,p[4]+.008)
			if k<6 and b.get("text","")!="":s.parts.append(["tag",where,y,.2 if s.get("bare",false) else .25,.055,k,b.text,out+.012,FRAMES[at.call("frame")]])
	return s

static func on_hood(p:Array,m,s:Dictionary)->bool:
	var z=9.
	match p[0]:
		"patch","pair","louvre":
			if p[1]!="top":return false
			var q=p[2]
			z=(q[0][1]+q[2][1])*.5 if q[0] is Array else (q[2]+q[3])*.5
		"box","boxes":
			z=p[1][2]
			if p[1][1]<m.deck(z)-.08 or absf(p[1][0])>s.cab.x*.8:return false
		_:return false
	return z>m.z0+.2 and z<s.cab.cowl+.02

# Desenler gövdenin kendi boyundan ve yüksekliğinden.
static func livery(which:int,m,s:Dictionary)->Array:
	var a=m.z0+.15
	var b=m.z1-.12
	var lo=m.sill(0.)+.03
	var hi=m.deck(0.)-.03
	var n=b-a
	var out=[]
	# Yanına sac kutu eklenmiş kasada desen biraz daha kalkar; açık kasanın içine çizilmez.
	var boxed=s.parts.any(func(p):return p[0]=="boxes" and p[2][2]>.9)
	var h_=.007 if s.has("plates") else (.016 if boxed else .0035)
	var bed=s.has("bed") or s.has("cab") and boxed and s.parts.any(func(p):return p[0]=="box" and p[1][2]>s.cab.tail and p[2][2]>1.2)
	var cowl=s.cab.cowl if s.has("cab") else lerpf(a,b,.4)
	var stripe=func(x0:float,x1:float):
		out.append(["patch","top",[x0,x1,m.z0+.05,cowl-.02],"second",h_])
		if s.has("cab"):
			if not s.cab.get("open",false):out.append(["patch","roof",[x0,x1,s.cab.front-.3,s.cab.back+.3],"second",h_])
			if not bed:out.append(["patch","top",[x0,x1,s.cab.tail,m.z1-.02],"second",h_])
	match which:
		1:
			out=[["patch","side",[[a+n*.12,lo],[a+n*.62,lo],[a+n*.82,hi],[a+n*.46,hi]],"second",h_],["patch","side",[[a+n*.66,lo],[a+n*.71,lo],[a+n*.91,hi],[a+n*.86,hi]],"second",h_]]
			out.append(["patch","top",[[-.12,m.z0+.12],[.5,m.z0+.12],[.1,cowl-.05],[-.42,cowl-.05]],"second",h_])
		2:
			stripe.call(-.3,-.08)
			stripe.call(.08,.3)
		3:out=[["patch","side",[[a,lo-.1],[b,lo-.1],[b,lerpf(lo,hi,.62)],[a,lerpf(lo,hi,.2)]],"second",h_]]
		4:stripe.call(-.62,-.3)
		5:
			var h=(hi-lo)*.2
			for i in int(n/h):
				for j in 2:
					if (i+j)%2==0:out.append(["patch","side",[a+i*h,a+(i+1)*h,lerpf(lo,hi,.36)+j*h,lerpf(lo,hi,.36)+(j+1)*h],"second",h_])
		6:
			for i in 3:
				var z=a+n*(.5+i*.14)
				out.append(["patch","side",[[z,lo],[z+n*.08,lo],[z+n*.2,hi],[z+n*.12,hi]],"second",h_])
	return out

# --- Sürüş --------------------------------------------------------------------------------
# Parçaların toplam etkisi.
static func sum(b:Dictionary)->Dictionary:
	var out={"pull":1.,"top":1.,"kg":1.,"cg":1.,"snap":1.,"save":1.,"stop":1.,"hold":1.,"up":1.,"tank":1.,"gf":0.,"gr":0.,"angle":0.,"rain":0.,"winter":0.,"loose":0.,"armour":0.,"lag":0.,"spool":1.,"soft":1.,"hand":1.,"eq":[0.,0.,0.,0.],"pop":1.}
	for slot in b:
		if not SLOTS.has(slot):continue
		var o=SLOTS[slot].opts[b[slot]]
		if o.size()<3:continue
		for k in o[2]:
			if k=="eq":out.eq=o[2].eq
			elif k in ["gf","gr","angle","rain","winter","loose","armour","lag"]:out[k]+=o[2][k]
			else:out[k]*=o[2][k]
	var h=int(b.get("height",0))
	out.cg*=1.+.03*h
	if h<0:
		out.gf+=.003*-h
		out.gr+=.003*-h
		out.soft*=1.+.1*-h
	else:
		out.gf-=.003*h
		out.gr-=.003*h
		out.soft*=1.-.09*h
		out.loose+=.008*h
	# Üç dört derece en iyisi; fazlası lastiği omzunda bırakır.
	var c=int(b.get("camber",0))
	out.gf+=.012*c-.0018*c*c
	out.stop*=1.-.007*c
	var l=int(b.get("lock",0))
	out.angle+=.02*l
	out.gf-=.002*l
	var d=int(b.get("lsd",0))
	out.angle+=.016*d
	out.save*=1.-.045*d
	out.gf-=.005*d
	out.gr+=.003*d
	var e=int(b.get("hand",0))
	out.hand=1.+.12*e
	var f=int(b.get("bias",0))
	out.stop*=1.-.004*f*f
	out.snap*=1.-.018*f
	out.save*=1.+.025*f
	return out

# drive/makes.gd ölçüleri bu kurulumla.
static func tune(m:Dictionary,b:Dictionary):
	var k=sum(b)
	m.fx=k
	var kg=m.kg*k.kg
	# Hafifleyen araba daha iyi hızlanır, daha iyi durur, daha diri döner.
	m.pull*=k.pull*k.up/k.kg
	m.top*=k.top*lerpf(1.,k.pull*k.up,.12)
	m.kg=kg
	m.cg*=k.cg
	var light=lerpf(1.,1./k.kg,.12)
	if not m.has("grip"):
		m.grip=[1.,1.]
		m.angle=.84
		m.snap=1.
		m.save=1.
	m.grip=[(m.grip[0]+k.gf)*light*k.hold,(m.grip[1]+k.gr)*light*k.hold]
	m.angle=clampf(m.angle+k.angle,.5,1.16)
	m.snap*=k.snap*light
	m.save*=k.save
	m.soft*=k.soft
	m.tank=k.tank
	m.stop=k.stop
	m.rain=k.rain
	m.winter=k.winter
	m.loose=k.loose
	m.hand=k.hand
	m.lag=k.lag
	m.spool=k.spool
	m.armour=k.armour
	m.drop=-.02*clampf(int(b.get("height",0)),-lowest(m),4.)
	m.camber=deg_to_rad(float(b.get("camber",0)))
	m.finish=int(b.get("finish",0))
	if int(b.get("second",0))>0:m.second=PAINTS[b.second-1]
	if k.pop!=1. or k.eq!=[0.,0.,0.,0.]:
		var v=m.get("voice",{"tune":1.,"eq":[0.,0.,0.,0.],"pop":1.})
		m.voice={"tune":v.tune,"eq":range(4).map(func(i):return v.eq[i]+k.eq[i]),"pop":v.pop*k.pop}

# Kaç adım (2 cm) alçalabilir: marşpiyel yere, tekerlek çamurluğun üstüne değmez.
static func lowest(m:Dictionary)->int:
	var s=m.get("spec",m.get("proxy",{}))
	if s.is_empty() or s.get("bare",false):return 0
	var under=9.
	for q in s.sill:under=minf(under,q[1])
	# Marşpiyel ve yan egzoz eşikten aşağı sarkar.
	for p in s.parts:if p[0]=="skirt" or p[0]=="blast" and p[1]=="yan":under=minf(under,Smith.on(s.sill,0.)-.03)
	var over=minf(Smith.on(s.deck,-s.fore,s.smooth),Smith.on(s.deck,s.aft,s.smooth))
	over=maxf(over,s.wheel.r*2.+.07)+.03
	return clampi(int(minf(under-.07,over-s.wheel.r*2.+.012)/.02+.001),0,4)
