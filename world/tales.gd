extends RefCounted
# What became of the people of a house. Every building has one ending, always the same one, and
# its rooms show it: what they left standing, what they dragged before the doors, what was
# counted on the wall. The furniture itself is in world/decor.gd.
const KINDS:=[["left",.3],["fled",.22],["stood",.16],["looted",.14],["sick",.1],["camp",.08]]
const FATES:={"orderly":"left","silent":"left","panic":"fled","fire":"fled","flood":"fled","siege":"stood","reclaimed":"camp"}
# Which rooms get what, in this order; a room takes one entry of the list for its turn.
const SIGNS:={
	"left":{"sleep":["luggage"],"any":[]},
	"fled":{"sleep":["heap","luggage"],"eat":["heap"],"sit":["heap","luggage"],"work":["heap"],"way":["luggage"]},
	"stood":{"sit":["barrier","sleepbag","cans"],"eat":["jugs","cans"],"sleep":["barrier","candles"],"work":["barrier","sleepbag","campstove"],"way":["barrier"]},
	"looted":{"sit":["heap","heap"],"eat":["heap","cans"],"sleep":["heap"],"work":["heap","heap"]},
	"sick":{"sleep":["covered","candles"],"sit":["sleepbag","jugs"],"work":["covered","jugs"],"eat":["jugs"]},
	"camp":{"sit":["campstove","sleepbag","sleepbag","cans"],"work":["campstove","sleepbag","sleepbag","cans"],"eat":["cans"],"sleep":["sleepbag","candles"]}}
const SORT:={"living":"sit","salon":"sit","study":"sit","waiting":"sit","lounge":"sit","foyer":"sit","lobby":"sit","bed":"sleep","bed2":"sleep","dorm":"sleep","quarters":"sleep","ward":"sleep","ward2":"sleep",
	"kitchen":"eat","canteen":"eat","restaurant":"eat","bigkitchen":"eat","hall":"way","entry":"way","class":"work","office":"work","gym":"work","reading":"work","store":"work","openplan":"work","gate":"work","ticket":"work","KAFE":"eat",
	"garage":"work","mill":"work","depot":"work","barn":"work","market":"work","MARKET":"work"}
# Said once, when he first stands in it.
const WORDS:={
	"left":["Burayı toplayıp gitmişler","Kapıyı kilitleyip çıkmışlar, dönmemişler"],
	"fled":["Aceleyle kaçmışlar, her şey yerde","Yemeği masada bırakıp kaçmışlar"],
	"stood":["Biri burada uzun süre dayanmış","Kapıya eşya yığmışlar, geceleri saymışlar"],
	"looted":["Buraya çoktan girilmiş, dolaplar boşaltılmış"],
	"sick":["Burada hastaya bakmışlar","Üstünü örtüp gitmişler"],
	"camp":["Yolcular burada gecelemiş","Ocağın külü soğuk, kimse kalmamış"]}

static func of(s:Dictionary)->String:
	# Under the ground and where somebody lives there is another story.
	if s.kind in ["bunker","vault","carpark"] or s.has("lived"):return "left"
	# world/identity.gd: how the whole town ended says how most of its houses did.
	var most=FATES.get(s.get("fate",""),"")
	var r=float(hash(int(s.seed)*13+5)&4095)/4096.
	if most!="" and r<.45:return most
	r=float(hash(int(s.seed)*29+11)&4095)/4096.
	for k in KINDS:
		r-=k[1]
		if r<0.:return k[0]
	return "left"

static func line(s:Dictionary)->String:
	var list=WORDS[of(s)]
	return list[posmod(hash(int(s.seed)*7+1),list.size())]

# The pieces a room gets. dice: this storey's own.
static func signs(s:Dictionary,room:String,rng:RandomNumberGenerator)->Array:
	var list=SIGNS[of(s)].get(SORT.get(room,""),[])
	var out=[]
	for name in list:if rng.randf()<(.6 if list.size()>1 else .45):out.append(name)
	return out

# Where somebody left a word behind, and which of life/story.gd's letters it was.
const WHERE:=["night","desk","sleepbag","covered","candles","luggage","barrier","sideboard","judge","reception","cubicle"]
const LETTERS:={"left":[8,9],"fled":[10,11],"stood":[12,13],"looted":[14],"sick":[15,16],"camp":[17,18]}
# Which letter lies in this piece of furniture, -1 for none.
static func letter_in(s:Dictionary,f:int,k:int,name:String)->int:
	if not name in WHERE:return -1
	var h=posmod(hash(Vector4i(int(s.seed),f,k,515)),1000)
	if h>=70:return -1
	var list=LETTERS[of(s)]
	return list[h%list.size()]

# Somebody was here before him: this piece is empty.
static func bare(s:Dictionary,f:int,k:int)->bool:
	return of(s)=="looted" and posmod(hash(Vector4i(int(s.seed),f,k,616)),100)<45
