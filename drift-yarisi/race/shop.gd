extends RefCounted
# Garajda satılanlar.
const CARS:=[
	{"id":"coupe","name":"Coupé","note":"Hafif, çevik","price":0},
	{"id":"pickup","name":"Kamyonet","note":"Ağır · Drift puanı ×1,2","price":4000},
	{"id":"van","name":"Minibüs","note":"Çok ağır · Drift puanı ×1,4","price":7000}]
const PAINTS:=[Color("fff8e9"),Color("c8392b"),Color("35617b"),Color("e0a32e"),Color("3f7d5a"),Color("2a2d33"),Color("d96f2c"),Color("6d4a86"),
	Color("7fb8c2"),Color("9b9ea0"),Color("8a1f2d"),Color("1f4f8f"),Color("b7c04a"),Color("d98aa0"),Color("5a4434"),Color("e8e2cf")]
# Ad, ilk düzeyin fiyatı, düzey başına katkı.
const UPS:=[["Motor",700,.055],["Lastik",600,.035],["Turbo deposu",500,.28]]
static func car(id:String)->Dictionary:
	for c in CARS:
		if c.id==id:return c
	return CARS[0]
static func cost(what:int,level:int)->int:return UPS[what][1]*[1,2,4][mini(level,2)]
