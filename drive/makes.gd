extends RefCounted
# The kinds of car that can be driven, in numbers: how large each is, how it pulls and
# holds, what it carries. Their shapes are in drive/coupe.gd; drive/handling.gd takes the
# numbers over with make(). The coupe is the car of the free drive: everything is 1 there.
#
# "half": half width and half length for collisions. "fore","aft": axles from the middle,
# "track": half the distance between the wheels. "nose","lens","side": where the headlights
# are, "rear": the tail lights, "back": how high and far to the side they sit.
# "pull": engine for its weight, "top": top speed, "hold": grip, "soft": what loose ground
# and snow cost it, "lean": how far it rolls. "boot": kilograms, "logs": trunks that fit in.
# "high": top of the bonnet and of the roof.
# "cg": height of its weight, "bounce": how often a second the body swings on its springs, "damper":
# how soon that dies down (drive/springs.gd). "flank","front": what the wind gets hold of, m2.
# "fog": has fog lamps.
# "seams": where bonnet, windscreen, roof, rear window and tail meet, for the snow on it.
# "door": front doors: the hinge and the lock along the car, how far out they begin, their top,
# how the pillar leans. "seat": how high he sits over the ground. "glass": height and place of the lower and the upper edge of the windscreen.
# "drags": how well it tows. Its engine sounds are in drive/engine_audio.gd.
const KINDS:={
	"coupe":{"name":"Araba","half":Vector2(1.,2.4),"fore":1.46,"aft":1.42,"track":.862,"nose":2.37,"lens":.78,"side":.62,"rear":2.36,
		"pull":1.,"top":1.,"hold":1.,"soft":1.,"lean":1.,"kg":1050.,"cg":.52,"bounce":1.65,"damper":.34,"flank":3.3,"front":.72,"fog":true,"high":[1.02,1.42],"seams":[-1.13,-.54,1.03,1.52],"door":[-.94,.4,.7,1.5,1.1],"seat":.56,"glass":[1.02,-1.13,1.53,-.54],"boot":160.,"logs":0,"fuel":45.,"thirst":1.,"store":"Bagaj"},
	"pickup":{"name":"Kamyonet","half":Vector2(1.02,2.56),"fore":1.6,"aft":1.52,"track":.88,"nose":2.52,"lens":.95,"side":.7,"rear":2.54,
		"pull":.88,"top":.86,"hold":.9,"soft":.55,"lean":1.35,"kg":1500.,"cg":.66,"bounce":1.55,"damper":.3,"flank":4.4,"front":1.25,"fog":true,"high":[1.2,1.75],"seams":[-1.24,-.72,.34,.44],"door":[-1.06,.36,.72,1.69,.9],"seat":.68,"glass":[1.155,-1.24,1.72,-.72],"boot":420.,"logs":14,"fuel":65.,"thirst":1.35,"store":"Kasa"},
	"van":{"name":"Minibüs","half":Vector2(1.04,2.72),"fore":1.78,"aft":1.5,"track":.895,"nose":2.68,"lens":.86,"side":.72,"rear":2.69,
		"pull":.74,"top":.76,"hold":.8,"soft":1.05,"lean":1.75,"kg":1750.,"cg":.8,"bounce":1.42,"damper":.29,"flank":7.2,"front":1.5,"fog":false,"high":[1.5,2.05],"seams":[-2.3,-1.72,2.56,2.64],"door":[-1.26,-.36,.86,1.84,0.],"seat":.74,"glass":[1.235,-2.3,1.86,-1.72],"boot":300.,"logs":4,"fuel":70.,"thirst":1.25,"store":"Arka bölme"}}

static func of(c:Dictionary)->Dictionary:
	return KINDS[c.get("kind","coupe")]

# Which one stands somewhere, by a roll of 0..1.
static func pick(roll:float)->String:
	return "coupe" if roll<.52 else ("pickup" if roll<.8 else "van")

# The discs others run into, along its middle: how far they reach fore and aft, and their radius.
static func reach(m:Dictionary)->float:
	return m.half.y-.98
