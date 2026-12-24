extends RefCounted
# Garajda satılanlar: ilk üç araba ve cars/list.gd kataloğu, ucuzdan pahalıya.
const Cars=preload("res://cars/list.gd")
const Makes=preload("res://drive/makes.gd")
const FIRST:=[
	{"id":"coupe","brand":"Norrvik","name":"Coupé","class":"classic","note":"Hafif, çevik","price":0,"own":""},
	{"id":"pickup","brand":"Redmoor","name":"Kamyonet","class":"work","note":"Ağır; drift puanı ×1,2","price":4000,"own":""},
	{"id":"van","brand":"Norrvik","name":"Minibüs","class":"work","note":"Çok ağır; drift puanı ×1,4","price":7000,"own":""}]
static var CARS:=stock()
static func stock()->Array:
	var out=FIRST+Cars.CARS
	out.sort_custom(func(a,b):return a.price<b.price)
	return out
const PAINTS:=[Color("fff8e9"),Color("c8392b"),Color("35617b"),Color("e0a32e"),Color("3f7d5a"),Color("2a2d33"),Color("d96f2c"),Color("6d4a86"),
	Color("7fb8c2"),Color("9b9ea0"),Color("8a1f2d"),Color("1f4f8f"),Color("b7c04a"),Color("d98aa0"),Color("5a4434"),Color("e8e2cf")]
# Ad, ilk düzeyin fiyatı, düzey başına katkı.
const UPS:=[["Motor",700,.055],["Lastik",600,.035],["Turbo deposu",500,.28]]
static func car(id:String)->Dictionary:
	for c in CARS:
		if c.id==id:return c
	return CARS[0]
static func has(id:String)->bool:return CARS.any(func(c):return c.id==id)
static func colour(id:String,i:int)->Color:
	if i>=0 and i<PAINTS.size():return PAINTS[i]
	var own=car(id).own
	return Color(own) if own!="" else PAINTS[0]
static func cost(what:int,level:int)->int:return UPS[what][1]*[1,2,4][mini(level,2)]

# Pistteki hızı, coupé 1: tests/roster.gd tur süreleriyle uyumlu.
static func pace(id:String)->float:
	var m=Makes.kind(id)
	var T=preload("res://race/racer.gd").TRIM
	var t=T[id] if T.has(id) else [m.pull,m.top,(m.grip[0]+m.grip[1])*.5]
	return t[0]*.16+t[1]*.44+t[2]*.4

# Garajdaki çubuklar, 0..1: güç, hız, tutuş, drift.
static func traits(id:String)->Array:
	var m=Makes.kind(id)
	var T=preload("res://race/racer.gd").TRIM
	var t=T[id] if T.has(id) else [m.pull,m.top,(m.grip[0]+m.grip[1])*.5]
	var wide=m.get("angle",.84)*sqrt(m.get("save",1.))
	return [["Güç",clampf((t[0]-.75)/.8,.05,1.)],["Hız",clampf((t[1]-.82)/.45,.05,1.)],["Tutuş",clampf((t[2]-.8)/.4,.05,1.)],["Drift",clampf((wide-.6)/.46,.05,1.)]]

# Bu arabaya hızca en yakın, birbirinden farklı arabalar. id boşsa rastgele.
static func peers(id:String,n:int)->Array:
	var all=CARS.map(func(c):return c.id)
	all.shuffle()
	if id=="":return all.slice(0,n)
	var mine=pace(id)
	all.erase(id)
	all.sort_custom(func(a,b):return absf(pace(a)-mine)<absf(pace(b)-mine))
	var close=all.slice(0,maxi(n,6))
	close.shuffle()
	return close.slice(0,n)
