extends RefCounted
# What sort of people hold a place of world/safe.gd: where they come from, the one rule they
# keep, how they take a stranger, what they lack, and an hour of the day that is theirs alone.
# life/haven.gd asks; the words are in life/people_tr.gd. Everything follows from the place,
# only what he heard of it is saved (life/folk.gd, met, "told").
#   trust  how they take him at first        price  what they ask for a service
#   rule   share, guns, gate, wounds, work, light or ""
#   own    what they have more of than others: [thing, how many], at most
#   needs  which of life/folk.gd NEEDS they may be short of
const L=preload("res://world/land.gd")
const Tale=preload("res://life/tale.gd")
const CREEDS:={
	"wait":{"trust":.1,"price":.8,"rule":"share","needs":["salt","cloth","painkiller","matches"],"own":[["blanket",1],["cloth",3]]},
	"army":{"trust":-.06,"price":1.2,"rule":"guns","needs":["antibiotic","bandage","arrow","salt"],"own":[["mil_rounds",8],["ration",2]]},
	"shut":{"trust":-.1,"price":1.1,"rule":"gate","needs":["wire","nail","matches","seeds"],"own":[["nail",12],["plank",2]]},
	"ward":{"trust":.06,"price":1.,"rule":"wounds","needs":["bandage","antibiotic","painkiller","cloth"],"own":[["bandage",3],["antibiotic",1]]},
	"field":{"trust":0.,"price":.9,"rule":"work","needs":["seeds","nail","salt","cloth"],"own":[["potato",5],["seeds",1]]},
	"ship":{"trust":.03,"price":1.,"rule":"light","needs":["matches","cloth","wire","antibiotic"],"own":[["dried_fish",4],["cord",4]]},
	"order":{"trust":-.04,"price":1.,"rule":"guns","needs":["salt","matches","bandage","cloth"],"own":[["ration",2],["filter",1]]},
	"lone":{"trust":.05,"price":1.,"rule":"","needs":["matches","wire","salt"],"own":[["batteries",1]]}}
# How far they must trust him to go on telling.
const STEPS:=[-.25,.0,.1,.25]
# What it takes to be let in where nobody comes with empty hands.
const GIFT:=6.

static func of(s:Dictionary)->String:
	match s.get("kind",""):
		"isle":return "ship"
		"post":return "order"
		"lookout":return "lone"
		"haven":pass
		_:return ""
	var c=Vector2i((s.p/2400.).floor())
	# A hospital's people need somebody who can nurse: not in the smallest places.
	var all=["wait","army","shut","field"] if s.get("rank",0)==0 else ["wait","ward","army","shut","field"]
	return all[int(L.hash2(c.x,c.y,7501)*all.size())]

static func word(id:String,k:int)->String:
	return Tale.get_("creed")[id][k]

# Their own hour: {"what","where"} for who is not on watch, {} for a day like any other.
#   where: gate, hearth, field, fish, care; "home" for behind the door.
static func habit(id:String,h:float)->String:
	match id:
		"wait":if h>=6.9 and h<7.4:return "gate"
		"army":if h>=8. and h<8.4:return "hearth"
		"shut":if h>=19. and h<22.:return "home"
		"ward":if h>=18. and h<18.5:return "care"
		"field":if h>=12.2 and h<13.1:return "field"
		"ship":if h>=19.2 and h<19.8:return "sea"
	return ""
