extends RefCounted
# Taking furniture apart: what each piece is made of, and how long it takes with a hammer or
# a bar. Wood gives boards and nails, sofas and beds give cloth, machines scrap and wire.
const Items=preload("res://life/items.gd")
# kind -> [name, hours, what is left of it]
const WHAT:={
	"bunk":["Ranza",.6,[["scrap",5],["cloth",3]]],"console":["Kumanda masası",.8,[["dead_set",2],["wire",3],["chip",3],["scrap",2]]],"maptable":["Harita masası",.35,[["scrap",3],["paper",2]]],"genset":["Üs jeneratörü",1.6,[["dead_generator",1],["scrap",5],["wire",4]]],"cistern":["Su tankı",.8,[["scrap",6],["hose",1]]],"gunrack":["Silah rafı",.4,[["scrap",3]]],"ammo":["Mühimmat sandığı",.3,[["plank",2],["nail",6]]],"suits":["Koruyucu giysi askısı",.25,[["rubber",1],["scrap",1]]],
	"sofa":["Kanepe",.6,[["plank",2],["nail",8],["cloth",4],["lace",1]]],"armchair":["Koltuk",.4,[["plank",1],["nail",5],["cloth",2]]],
	"tv":["Konsol",.35,[["dead_set",1],["plank",2],["nail",4]]],"books":["Kitaplık",.4,[["plank",4],["nail",8]]],"sideboard":["Büfe",.45,[["plank",4],["nail",8]]],
	"counter":["Tezgâh",.5,[["plank",4],["nail",10]]],"pantry":["Kiler dolabı",.45,[["plank",4],["nail",8]]],"wardrobe":["Gardırop",.55,[["plank",5],["nail",10]]],
	"bed":["Yatak",.55,[["plank",3],["nail",6],["cloth",4]]],"cot":["Karyola",.45,[["scrap",3],["cloth",2]]],"night":["Komodin",.25,[["plank",1],["nail",4]]],
	"dresser":["Şifonyer",.4,[["plank",3],["nail",7]]],"desk":["Masa",.35,[["plank",3],["nail",6]]],"table":["Masa",.35,[["plank",3],["nail",6]]],
	"shoes":["Ayakkabılık",.25,[["plank",1],["nail",4]]],"coats":["Askı",.2,[["plank",1],["nail",3]]],"shelf":["Raf",.35,[["plank",3],["nail",6]]],
	"crates":["Koli",.2,[["plank",2],["nail",6]]],"rack":["Reyon",.5,[["scrap",4],["nail",4]]],"cabinet":["Dosya dolabı",.4,[["scrap",3]]],
	"till":["Kasa",.4,[["plank",2],["scrap",1],["nail",6]]],"bench":["Tezgâh",.5,[["plank",4],["nail",10]]],"locker":["Soyunma dolabı",.45,[["scrap",3]]],
	"stove":["Ocak",.6,[["scrap",4],["wire",1]]],"fridge":["Buzdolabı",.7,[["scrap",4],["wire",1],["hose",1],["chip",1]]],"washer":["Çamaşır makinesi",.7,[["scrap",4],["wire",1],["hose",1],["chip",1]]],
	"cooler":["Soğutucu",.7,[["scrap",4],["wire",1],["chip",1]]],"pew":["Sıra",.3,[["plank",3],["nail",4]]],"machine":["Makine",1.,[["scrap",7],["wire",1]]],"barber":["Berber koltuğu",.4,[["scrap",2],["cloth",1]]]}
# What it is done with, the best first.
const WITH:=["crowbar","hammer","stone_hammer","axe","iron_axe","pitch_axe","stone_axe"]

static func held(life)->String:
	for id in WITH:
		if life.has(id):return id
	return ""

# A practised hand saves more of it.
static func yield_of(kind:String,skill:float,dice:RandomNumberGenerator)->Array:
	var out=[]
	for f in WHAT[kind][2]:
		var n=f[1]*(.6+.35*skill)+dice.randf()*f[1]*.25
		if roundi(n)>0:out.append(Items.make(f[0],mini(f[1],roundi(n))))
	return out
