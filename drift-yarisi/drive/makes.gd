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
# how the pillar leans. "glass": height and place of the lower and the upper edge of the windscreen.
# "drags": how well it tows. Its engine sounds are in drive/engine_audio.gd.
const KINDS:={
	"coupe":{"name":"Araba","half":Vector2(1.,2.4),"fore":1.46,"aft":1.42,"track":.862,"nose":2.37,"lens":.78,"side":.62,"rear":2.36,
		"pull":1.,"top":1.,"hold":1.,"soft":1.,"lean":1.,"kg":1050.,"cg":.52,"bounce":1.65,"damper":.34,"flank":3.3,"front":.72,"fog":true,"high":[1.02,1.42],"seams":[-1.13,-.54,1.03,1.52],"door":[-.94,.4,.7,1.5,1.1],"glass":[1.02,-1.13,1.53,-.54],"boot":160.,"logs":0,"fuel":45.,"thirst":1.,"store":"Bagaj"},
	"pickup":{"name":"Kamyonet","half":Vector2(1.02,2.56),"fore":1.6,"aft":1.52,"track":.88,"nose":2.52,"lens":.95,"side":.7,"rear":2.54,
		"pull":.88,"top":.86,"hold":.9,"soft":.55,"lean":1.35,"kg":1500.,"cg":.66,"bounce":1.55,"damper":.3,"flank":4.4,"front":1.25,"fog":true,"high":[1.2,1.75],"seams":[-1.24,-.72,.34,.44],"door":[-1.06,.36,.72,1.69,.9],"glass":[1.155,-1.24,1.72,-.72],"boot":420.,"logs":14,"fuel":65.,"thirst":1.35,"store":"Kasa"},
	"van":{"name":"Minibüs","half":Vector2(1.04,2.72),"fore":1.78,"aft":1.5,"track":.895,"nose":2.68,"lens":.86,"side":.72,"rear":2.69,
		"pull":.74,"top":.76,"hold":.8,"soft":1.05,"lean":1.75,"kg":1750.,"cg":.8,"bounce":1.42,"damper":.29,"flank":7.2,"front":1.5,"fog":false,"high":[1.5,2.05],"seams":[-2.3,-1.72,2.56,2.64],"door":[-1.26,-.36,.86,1.84,0.],"glass":[1.235,-2.3,1.86,-1.72],"boot":300.,"logs":4,"fuel":70.,"thirst":1.25,"store":"Arka bölme"}}

static func of(c:Dictionary)->Dictionary:
	return kind(c.get("kind","coupe"))

# cars/list.gd'deki arabaların ölçüleri de aynı biçime çevrilir.
const Cars=preload("res://cars/list.gd")
const Smith=preload("res://cars/smith.gd")
const Kit=preload("res://cars/kit.gd")
const Engines=preload("res://cars/engines.gd")
static var made:={}
static func kind(id:String)->Dictionary:
	if KINDS.has(id):return KINDS[id]
	if made.has(id):return made[id]
	var car=Kit.base(id)
	var build=Kit.read(id)
	if KINDS.has(car):
		var by=KINDS[car].duplicate(true)
		by.proxy=Kit.apply(Kit.spec(car),build)
		return fitted(id,by,build)
	var c=Cars.of(car)
	if c.is_empty():return KINDS.coupe
	if not build.is_empty():c=Kit.apply(c,build)
	var cab=c.cab
	var deck=Smith.on(c.deck,cab.cowl,c.smooth)
	var roof=Smith.on(cab.roof,cab.front,c.smooth)
	var high=0.
	for p in cab.roof:high=maxf(high,p[1])
	var lens=Vector2(c.half[0]*.65,.7)
	for p in c.parts:
		if p.size()>3 and "lamp" in p:
			if p[0]=="round":lens=Vector2(p[2],p[3])
			elif p[0] in ["boxes","rods"]:lens=Vector2(p[1][0],p[1][1])
			elif p[2][0] is Array:lens=Vector2((p[2][0][0]+p[2][2][0])*.5,(p[2][0][1]+p[2][2][1])*.5)
			else:lens=Vector2((p[2][0]+p[2][1])*.5,(p[2][2]+p[2][3])*.5)
			break
	var half=Vector2(c.half[0],c.half[1])
	var stance=Smith.stance(c)
	var awd=c.drive=="awd"
	var m={"name":c.name,"spec":c,"half":half,"fore":c.fore,"aft":c.aft,"track":(stance[0]+stance[1])*.5,"stance":stance,"nose":half.y-.03,"lens":lens.y,"side":lens.x,"rear":half.y-.02,
		"pull":c.power,"top":c.top,"hold":1.,"soft":.6 if awd else 1.,"lean":1.,"kg":c.kg,"cg":c.cg,"bounce":c.get("bounce",1.75),"damper":c.get("damper",.36),
		"flank":half.y*high*.98,"front":.5+half.x*high*.17,"fog":true,"high":[deck,high],"seams":[cab.cowl,cab.front,cab.back,cab.tail],"door":[9.,9.1,9.,9.1,0.],
		"glass":[deck,cab.cowl,roof,cab.front],"boot":160.,"logs":0,"fuel":50.,"thirst":1.,"store":"Bagaj",
		"grip":c.grip,"angle":c.angle,"snap":c.snap,"save":c.save,"drive":c.drive,"front_share":c.front,"r":c.wheel.r,"engine":c.engine,"motor":c.get("motor",Engines.FAMILIES[c.engine].name),"voice":c.get("voice",{"tune":1.,"eq":[0.,0.,0.,0.],"pop":1.}),"brow":maxf(c.wheel.r*2.+.07,minf(Smith.on(c.deck,-c.fore,c.smooth),Smith.on(c.deck,c.aft,c.smooth)))-.03}
	# Vitesler: açık dünyadaki beş vitesin eğrisi bu arabanın vites sayısına ve hızına yayılır.
	var tops=[]
	var pulls=[]
	for i in c.gears:
		var at=4.*i/(c.gears-1) if c.gears>1 else 4.
		var k=mini(int(at),3)
		tops.append(lerpf([8.5,14.,20.,27.,36.][k],[8.5,14.,20.,27.,36.][k+1],at-k)*c.top)
		pulls.append(lerpf([1.28,1.1,1.05,1.03,.97][k],[1.28,1.1,1.05,1.03,.97][k+1],at-k))
	m.tops=tops
	m.pulls=pulls
	if not build.is_empty():return fitted(id,m,build)
	made[id]=m
	return m

# Parçaları takılmış arabanın ölçüleri. Garajda sürgü oynadıkça çoğalır; eskileri bırakılır.
static var fitted_:=[]
static func fitted(id:String,m:Dictionary,build:Dictionary)->Dictionary:
	Kit.tune(m,build)
	if m.has("tops"):
		var had=Cars.of(Kit.base(id)).top
		m.tops=m.tops.map(func(v):return v*m.top/had)
	if m.has("proxy"):
		# Elle çizilmiş arabanın tekerleği yalnız jantı, lastiği ya da çamurluğu değişince yenilenir.
		m.wheels=["rim","rimcol","inch","width","arches"].any(func(k):return build.get(k,0)>0)
		var w=m.proxy.wheel.w
		var add=[0.,0.]
		for p in m.proxy.parts:if p[0]=="arches":add=[p[1],p[2]]
		var old=Kit.BY_HAND[Kit.base(id)].wheel.w
		m.stance=range(2).map(func(i):return m.track+old[i]*.5+add[i]-w[i]*.5)
	fitted_.append(id)
	if fitted_.size()>48:made.erase(fitted_.pop_front())
	made[id]=m
	return m

# Which one stands somewhere, by a roll of 0..1.
static func pick(roll:float)->String:
	return "coupe" if roll<.52 else ("pickup" if roll<.8 else "van")

# The discs others run into, along its middle: how far they reach fore and aft, and their radius.
static func reach(m:Dictionary)->float:
	return m.half.y-.98
