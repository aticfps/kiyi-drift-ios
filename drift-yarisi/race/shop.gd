extends RefCounted
# Garajda satılanlar: ilk üç araba ve cars/list.gd kataloğu, ucuzdan pahalıya.
const Cars=preload("res://cars/list.gd")
const Makes=preload("res://drive/makes.gd")
const Racer=preload("res://race/racer.gd")
const FIRST:=[
	{"id":"coupe","brand":"Norrvik","name":"Coupé","class":"classic","note":"Hafif, çevik","price":0,"own":""},
	{"id":"pickup","brand":"Redmoor","name":"Kamyonet","class":"work","note":"Ağır; drift puanı ×1,2","price":4000,"own":""},
	{"id":"van","brand":"Norrvik","name":"Minibüs","class":"work","note":"Çok ağır; drift puanı ×1,4","price":6000,"own":""}]
static var CARS:=stock()
static func stock()->Array:
	var out=FIRST+Cars.CARS
	out.sort_custom(func(a,b):return a.price<b.price)
	return out
const Kit=preload("res://cars/kit.gd")
const PAINTS:=Kit.PAINTS
# id parçalı da olabilir ("kite#..."); satılan hep arabanın kendisidir.
static func car(id:String)->Dictionary:
	id=Kit.base(id)
	for c in CARS:
		if c.id==id:return c
	return CARS[0]
static func has(id:String)->bool:
	id=Kit.base(id)
	return CARS.any(func(c):return c.id==id)
# i: PAINTS sırası, -1 fabrika rengi ya da oyuncunun karıştırdığı renk ("rrggbb").
static func colour(id:String,i)->Color:
	if i is String:return Color(i) if i.is_valid_html_color() else PAINTS[0]
	if i>=0 and i<PAINTS.size():return PAINTS[i]
	var own=car(id).own
	return Color(own) if own!="" else PAINTS[0]
# Parçanın fiyatı. Pahalı arabanın mekaniği ve gövde parçası da pahalıdır.
static func cost(slot:String,v:int,id:="coupe")->int:
	if v<=0:return 0
	var s=Kit.SLOTS.get(slot,{})
	if s.is_empty():return 0
	var from=float(s.opts[v][1])
	if s.has("step"):from=s.step[0]*[1,2,4][v-1]
	return int(snappedf(from*(1.+car(id).price/15000.),50.))

const GRADES:=[["D",Color("8b8f9b")],["C",Color("6fb59a")],["B",Color("7fb8c2")],["A",Color("e8a33a")],["S",Color("e0584a")],["X",Color("d06ab0")]]
const STEPS:=[400,550,700,850,950]
const SCORES:=[["race","YARIŞ"],["drift","DRİFT"],["arena","ARENA"]]
static func grade(points:int)->int:
	var g=0
	for s in STEPS:g+=int(points>=s)
	return g
static func on_curve(v:float,line:Array)->int:return clampi(roundi(Kit.Smith.on(line,v)),1,999)
# Üç puan, 1..999. Parça takınca değişir; eğriler 100 arabanın dağılımına göredir.
static func points(id:String)->Dictionary:
	var m=Makes.kind(id)
	var t=numbers(id)
	var stop=m.get("stop",1.)
	var race=pace(id)+(stop-1.)*.12
	var wide=m.get("angle",.84)
	# Drift: açı, toparlama, dönme isteği, güç ve arkanın önden biraz az tutması.
	var loose=(m.grip[0]-m.grip[1]) if m.has("grip") else 0.
	var drift=(wide-.84)*1.1+(m.get("save",1.)-1.)*.35+(m.get("snap",1.)-1.)*.22+(t[0]-1.)*.35+clampf(loose,-.08,.1)*.5+(m.get("hand",1.)-1.)*.1
	drift-={"ff":.16,"awd":.05}.get(m.get("drive","fr"),0.)
	# Armageddon: ağırlık, zırh, itiş ve boy.
	var arena=(m.kg-1300.)/1500.+m.get("armour",0.)*.9+(t[0]*m.kg/1300.-1.)*.35+(m.half.y-2.4)*.15
	return {"race":on_curve(race,RACE),"drift":on_curve(drift,DRIFT),"arena":on_curve(arena,ARENA)}
const RACE:=[[.85,150],[.95,360],[.99,420],[1.05,550],[1.12,700],[1.22,850],[1.34,950],[1.52,999]]
const DRIFT:=[[-.25,120],[-.05,330],[.04,420],[.12,550],[.24,700],[.42,850],[.6,950],[.85,999]]
const ARENA:=[[-.8,60],[-.3,300],[0.,430],[.2,550],[.45,700],[.9,850],[1.5,950],[2.2,999]]

const ORDERS:=[["price","FİYAT"],["pace","HIZ"],["drift","DRİFT"]]
# Galerideki sıra. which: "" hepsi, "own" sahip olunanlar ya da bir sınıf.
static func shelf(which:String,order:String,own:Array,fav:=[])->Array:
	var out=CARS.filter(func(c):return which=="" or c["class"]==which or which=="own" and c.id in own or which=="fav" and c.id in fav)
	var by={}
	for c in out:by[c.id]=float(c.price) if order=="price" else (-points(c.id).race if order=="pace" else -points(c.id).drift)
	# Eşitlerde sıra hep aynı kalsın.
	out.sort_custom(func(a,b):return by[a.id]<by[b.id] if by[a.id]!=by[b.id] else a.id<b.id)
	return out

# Çekiş, son hız, ortalama tutuş.
static func numbers(id:String)->Array:
	var m=Makes.kind(id)
	var t=Racer.trim(id)
	return [t[0],t[1],t[2]*((m.grip[0]+m.grip[1])*.5 if m.has("grip") else 1.)]

# Pistteki hızı, coupé 1: tests/roster.gd tur süreleriyle uyumlu.
static func pace(id:String)->float:
	var t=numbers(id)
	return t[0]*.16+t[1]*.44+t[2]*.4

# Garajdaki çubuklar, 0..1.
static func traits(id:String)->Array:
	var m=Makes.kind(id)
	var t=numbers(id)
	var wide=m.get("angle",.84)*sqrt(m.get("save",1.))
	return [["Güç",clampf((t[0]-.75)/.95,.05,1.)],["Hız",clampf((t[1]-.82)/.48,.05,1.)],["Tutuş",clampf((t[2]-.8)/.5,.05,1.)],["Drift",clampf((wide-.6)/.56,.05,1.)],["Fren",clampf((m.get("stop",1.)*t[2]-.75)/.6,.05,1.)]]

# Bu arabaya hızca en yakın, birbirinden farklı arabalar. id boşsa rastgele.
static func peers(id:String,n:int)->Array:
	var all=CARS.map(func(c):return c.id)
	all.shuffle()
	if id=="":return all.slice(0,n)
	id=Kit.base(id)
	var mine=pace(id)
	all.erase(id)
	all.sort_custom(func(a,b):return absf(pace(a)-mine)<absf(pace(b)-mine))
	var close=all.slice(0,maxi(n,6))
	close.shuffle()
	return close.slice(0,n)
