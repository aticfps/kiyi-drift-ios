extends RefCounted
# What is found where. The dice come from the place itself, so a house holds the same
# things however often the world is built again.
const Items=preload("res://life/items.gd")
const SEED:=preload("res://world/land.gd").SEED
# kind -> [name on screen, seconds to search, least and most finds, chance it is locked, table]
const HOME:={"beans":9,"tuna":5,"compote":5,"biscuits":7,"honey":3,"apricot":4,"bread":3,"cheese":2,"tea_bag":5,"bottle":8,"clean_water":3,"soda":4,
	"bandage":5,"painkiller":4,"syrup":3,"cologne":8,"antibiotic":1,"matches":7,"lighter":4,"paper":7,"rag":8,"blanket":5,"pot":6,"flashlight":3,
	"tee":4,"shirt":5,"sweater":5,"jacket":3,"parka":2,"raincoat":2,"knife":5,"axe":2,"shovel":2,"jeans":4,"cargo":3,"thermal":2,"boots":3,"sneakers":3,"beanie":4,"cap":2,"fur":1,"gloves":3,"scarf":4,"bag":2,"satchel":2,"vest":2}
const SHOP:={"beans":14,"tuna":12,"compote":9,"biscuits":14,"chocolate":9,"soda":12,"clean_water":9,"apricot":6,"honey":4,"matches":8,"lighter":5,"paper":6,"cologne":6,"tea_bag":7,"bread":5}
const DRUGS:={"antibiotic":8,"painkiller":12,"syrup":10,"charcoal":8,"bandage":16,"cologne":9}
const SHED:={"rag":12,"axe":8,"shovel":9,"knife":4,"cord":8,"lighter":5,"matches":6,"boots":6,"rubber":6,"gloves":9,"cargo":5,"jacket":4,"raincoat":5,"bottle":8,"flashlight":5,"blanket":3,"paper":4,"vest":4,"satchel":3,"painkiller":2}
const CAR:={"rag":8,"knife":2,"cord":2,"bottle":7,"clean_water":3,"paper":6,"lighter":5,"blanket":4,"jacket":3,"cap":3,"soda":3,"biscuits":4,"bandage":4,"flashlight":4,"painkiller":2,"cologne":4,"gloves":2,"raincoat":2,"chocolate":2}
const PLACE:={
	"car":["Araba",3.2,0,2,0.,CAR],
	"bin":["Çöp",2.2,0,2,0.,{"paper":10,"bottle":9,"rag":8,"tee":2,"apple":3,"bread":3}],
	"boat":["Tekne",3.,0,3,0.,{"rag":8,"bottle":7,"raincoat":6,"rubber":5,"tuna":4,"blanket":3,"flashlight":3,"matches":4,"cord":6,"knife":3}],
	"tent":["Çadır",3.,1,3,0.,{"blanket":10,"knife":5,"axe":3,"beans":7,"matches":6,"flashlight":5,"pack":2,"bandage":5,"sweater":4,"bottle":6,"pot":5}],
	"BAKKAL":["Bakkal",6.,3,6,.35,SHOP],"FIRIN":["Fırın",5.,1,4,.3,{"bread":12,"biscuits":9,"apricot":5,"paper":6,"matches":7,"tea_bag":4}],
	"BERBER":["Berber",4.5,1,3,.3,{"cologne":14,"rag":13,"paper":5,"soda":4,"bandage":3}],"KAFE":["Kafe",5.,2,4,.3,{"tea_bag":11,"biscuits":9,"soda":9,"pot":6,"clean_water":7,"chocolate":5}],
	"ECZANE":["Eczane",5.,2,5,.55,DRUGS],"BANKA":["Banka",5.,0,2,.7,{"paper":14,"shirt":4,"soda":3}],
	"market":["Market",7.,4,7,.35,SHOP],"health":["Sağlık ocağı",7.,3,6,.4,DRUGS],
	"garage":["Tamirhane",6.,1,4,.4,SHED],"mill":["Atölye",6.,1,4,.4,SHED],"barn":["Ahır",5.,1,3,.1,SHED],"workshops":["İşlik",6.,1,4,.4,SHED],
	"station":["Akaryakıt istasyonu",6.,2,5,.3,{"soda":11,"chocolate":9,"biscuits":8,"lighter":9,"raincoat":6,"paper":6,"clean_water":8,"cap":5,"gloves":5}],
	"police":["Karakol",6.,1,4,.6,{"flashlight":9,"boots":8,"jacket":8,"bandage":8,"painkiller":4,"vest":6}],
	"fire":["İtfaiye",6.,1,4,.5,{"boots":9,"axe":9,"parka":6,"blanket":9,"bandage":9,"flashlight":7,"gloves":8}],
	"school":["Okul",6.,1,4,.4,{"paper":12,"bag":9,"sweater":6,"biscuits":6,"cap":4,"bottle":7}],
	"townhall":["Belediye",6.,1,3,.5,{"paper":12,"tea_bag":8,"lighter":6,"shirt":5,"cologne":5}],
	"estate":["Çiftlik",6.,2,5,.3,SHED]}
const HOUSE:=["Ev",5.5,1,4,.45,HOME]

static func of(kind:String)->Array:
	return PLACE.get(kind,HOUSE)

static func dice(p:Vector2,salt:=0)->RandomNumberGenerator:
	var r=RandomNumberGenerator.new()
	r.seed=hash(Vector4i(roundi(p.x*4.),roundi(p.y*4.),salt,SEED))
	return r

static func locked(kind:String,p:Vector2)->bool:
	return dice(p,17).randf()<of(kind)[4]

# Everything perishable was left behind long ago.
static func roll(kind:String,p:Vector2,today:float)->Array:
	var r=dice(p)
	var k=of(kind)
	var table=k[5]
	var sum=0
	for id in table:sum+=table[id]
	var out=[]
	for i in r.randi_range(k[2],k[3]):
		var at=r.randi_range(0,sum-1)
		for id in table:
			at-=table[id]
			if at>=0:continue
			var item=Items.make(id)
			var d=Items.DEF[id]
			if item.has("left"):item.left=maxi(1,int(item.left*r.randf_range(.2,1.)))
			if d.has("empties"):item.full=snappedf(r.randf_range(.4,1.),.01)
			if d.has("days"):item.born=today-d.days*r.randf_range(.9,3.)
			if d.has("slot") and d.slot!="back":item.tint=Color(d.col).lerp(Color.from_hsv(r.randf(),.45,.5),.45).to_html(false)
			Items.put(out,item)
			break
	return out
