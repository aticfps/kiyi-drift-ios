extends RefCounted
# Electronics: what is learned from books and magazines, what is taken out of dead devices
# and what is made or mended with it. Three volumes, one after the other, say how far the
# hands may come at all; every issue of the magazine holds the drawing of one device.
const Items=preload("res://life/items.gd")
const VOLUMES:=["Elektroniğe giriş","Güç ve devreler","Telsiz ve otomatik düzenler"]
# The step practice can reach with none, one, two and three volumes read.
const CAP:=[0,3,6,10]
# What a volume is worth, in hours of practice, and what an issue is.
const WORTH:=[5.6,9.,16.]
const TIP:=.8
# Recipe or piece -> which issue has its drawing.
const ISSUES:=["lure","dynamo","sensor","radio_built","solar_panel","generator_built"]
const HOLDS:=["Ses tuzağı","El dinamosu","Hareket alarmı","El telsizi","Güneş paneli","Jeneratör"]
const FIRST_ISSUE:=37

# What lies in a dead device: [thing, how many at most, step from which it comes out whole].
const INSIDE:={
	"dead_flashlight":[["scrap",1,0],["chip",1,1]],
	"dead_radio":[["wire",1,0],["chip",3,1],["circuit",1,3]],
	"dead_heater":[["scrap",2,0],["wire",2,0],["chip",1,1]],
	"dead_coolbox":[["scrap",3,0],["wire",2,0],["hose",1,0],["chip",2,1]],
	"dead_generator":[["scrap",6,0],["wire",3,0],["chip",2,1],["circuit",1,3]],
	"dead_set":[["wire",1,0],["scrap",1,0],["solder",2,1],["chip",4,1],["circuit",1,2]]}
const HOURS:={"dead_flashlight":.1,"dead_radio":.25,"dead_heater":.3,"dead_coolbox":.6,"dead_generator":.8,"dead_set":.4}

# --- Reading ----------------------------------------------------------------------------

static func volume(about)->int:
	return int(about.substr(7)) if about is String and about.begins_with("electro") and about.length()>7 else 0
static func issue(about)->int:
	return int(about.substr(3)) if about is String and about.begins_with("mag") else -1
static func book(k:int)->Dictionary:
	return {"id":"book","n":1,"about":"electro%d"%k,"name":"%s, %d. cilt"%[VOLUMES[k-1],k]}
static func paper(k:int)->Dictionary:
	return {"id":"magazine","n":1,"about":"mag%d"%k,"name":"Elektronik Dünyası %d"%(FIRST_ISSUE+k)}

# How many volumes he has read, in their order.
static func volumes(skills)->int:
	var n=0
	while n<3 and skills.finished("electro%d"%(n+1)):n+=1
	return n
static func cap(skills)->int:return CAP[volumes(skills)]
static func volume_for(rank:int)->int:
	for k in CAP.size():
		if rank<=CAP[k]:return k
	return 3
# What he should look for when practice alone leads no further, "" otherwise.
static func next(skills)->String:
	var v=volumes(skills)
	return "Gelişmek için %d. cildi bul"%(v+1) if v<3 and skills.level("electro")>=CAP[v] else ""
static func knows(skills,what:String)->bool:
	var k=ISSUES.find(what)
	return k<0 or skills.finished("mag%d"%k)

# "" when he can go on with it.
static func why_not(skills,about)->String:
	var k=volume(about)
	if k>1 and not skills.finished("electro%d"%(k-1)):return "Bundan bir şey anlamadın. Önce %d. cildi oku: %s"%[k-1,VOLUMES[k-2]]
	if issue(about)>=0 and volumes(skills)<1:return "Şemalar yabancı geliyor. Önce Elektroniğe giriş kitabını oku"
	return ""

# Said when the last page is turned.
static func done(about)->String:
	var k=issue(about)
	if k>=0:return "Şemayı öğrendin: %s"%HOLDS[k]
	k=volume(about)
	if k>0:return "%d. cilt bitti. Elektronik artık %d. seviyeye kadar gelişir"%[k,CAP[k]]
	return "Kitabı bitirdin, artık çabuk öğrenirsin"

# Rows for the list of what a thing needs.
static func needs(skills,what:String,rank:int)->Array:
	var out=[]
	var k=volume_for(rank)
	if volumes(skills)<k:
		var next=volumes(skills)+1
		out.append(["Kitap: %s"%VOLUMES[next-1],false,{"id":"book","learn":"%d. cilt"%next}])
	k=ISSUES.find(what)
	if k>=0:out.append(["Dergi: Elektronik Dünyası %d"%(FIRST_ISSUE+k),knows(skills,what),{"id":"magazine","learn":"şema"}])
	return out

# --- Taking apart -----------------------------------------------------------------------

static func parts(id:String,step:int,dice:RandomNumberGenerator)->Array:
	var out=[]
	for f in INSIDE[id]:
		# Who has read nothing breaks what is small.
		if step<f[2]:continue
		var n=roundi(f[1]*(.45+.05*step+dice.randf()*.3))
		if f[1]==1:n=1 if dice.randf()<.55+.06*step else 0
		if n>0:out.append(Items.make(f[0],mini(n,f[1])))
	if out.is_empty():out.append(Items.make("scrap"))
	return out

# Devices that nobody looked after: this one works no more.
const DEAD:={"flashlight":["dead_flashlight",.3],"radio":["dead_radio",.45],"heater":["dead_heater",.4],"coolbox":["dead_coolbox",.45],"generator":["dead_generator",.45]}
