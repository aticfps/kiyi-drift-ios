extends RefCounted
# What the weather does to those who are out in it: hail on heads, crops and car bodies, tyres
# on wet and frozen roads, and a word when days of heat, cold or fog begin. The weather itself
# is in world/weather.gd, its calendar in world/climate.gd.
const L=preload("res://world/land.gd")
const Items=preload("res://life/items.gd")
const Builds=preload("res://life/builds.gd")
var game
var dice:=RandomNumberGenerator.new()
# Until the next stone that is felt, by him and by the car, seconds.
var next_hit:=8.
var next_dent:=1.5
# Bruises in this storm; there is an end to it.
var bruises:=0
var clink:=0.
var told:=[]

func setup(to):
	game=to
	dice.seed=65065

func clear():
	next_hit=8.
	next_dent=1.5
	bruises=0
	told.clear()

# How much a hard road gives the tyres against a dry one: a film of water that they ride up
# on at speed, a glaze of ice, hail like marbles. Off the road only the ice and hail count.
static func grip(w,speed:float,paved:float)->float:
	var film=w.wetness*paved
	var water=film*(.1+.26*smoothstep(17.,34.,speed)*smoothstep(.55,1.,w.wetness))
	return clampf((1.-water)*(1.-.5*w.glaze*lerpf(.35,1.,paved))*(1.-.24*w.pellets),.38,1.)

func tick(dt:float):
	var w=game.weather
	var life=game.life
	game.sim.slick=grip(w,game.sim.v.length(),game.sim.ground.x)
	if life.on:notice()
	if w.hail<.1:
		if game.climate.severe<=0.:bruises=0
		return
	var driving=not game.walker.active
	next_dent-=dt*w.hail
	if next_dent<=0.:
		next_dent=dice.randf_range(1.2,3.4)
		if driving and not (life.on and life.overhead()>.5):dent()
	if not life.on or driving:return
	if life.house.inside or life.hidden() or life.overhead()>.5 or life.sheltered() or life.swimming:return
	# Under a crown half of them are caught.
	next_hit-=dt*w.hail*(1.-.5*life.canopy)
	if next_hit>0.:return
	next_hit=dice.randf_range(9.,22.)
	struck()

# A stone as big as a walnut leaves its mark in the sheet.
func dent():
	var side=dice.randf_range(-.62,.62)
	game.car.panels.bash(Vector3(side,1.32,dice.randf_range(-1.,1.)),dice.randf_range(.012,.035))
	game.sim.damage=minf(1.,game.sim.damage+.0009)
	game.fx.play_sound("panel",.07+.08*dice.randf(),dice.randf_range(1.5,2.1))

func struck():
	var life=game.life
	var hat=life.body.worn.get("hat")
	var guard=Items.DEF[hat.id].get("guard",0.) if hat!=null else 0.
	life.mind.stress=minf(1.,life.mind.stress+.02)
	if life.body.asleep:life.wake("Dolu taneleri seni uyandırdı")
	if guard>.3:
		game.fx.play_sound("knap",.12,1.7)
		life.say("Dolu başlığında tıngırdıyor")
		return
	game.fx.play_sound("thud",.12,1.8)
	if bruises>=3 or dice.randf()<.35:
		life.say("Dolu can yakıyor: bir çatı ya da araba bul")
		return
	bruises+=1
	var at=["head","arm_l","arm_r"][dice.randi_range(0,2)] if hat==null else ["arm_l","arm_r"][dice.randi_range(0,1)]
	life.body.hurt(at,"bruise")
	life.say("Ceviz büyüklüğünde bir dolu tanesi çarptı: açıkta kalma",5.)

# Leaves in tatters: what a crop loses in an hour under open sky.
static func on_crop(w,h:float,cover:float)->float:
	return 0. if cover>.5 else h*.55*w.hail

# How far one sees: fog, a blizzard and dust hide everybody from everybody.
static func plain(w)->float:
	return (1.-.55*smoothstep(.25,.95,w.mist))*(1.-.45*w.blind)*(1.-.25*w.dust)

# Once, when such days begin.
func notice():
	var c=game.climate
	for q in [[c.heat,"heat","Sıcak hava dalgası: öğle saatlerinde gölgede kal, bol su iç"],[c.bitter,"cold","Ayaz bastırıyor: gece dışarıda kalma, ateşe odun yığ"],[c.fog,"fog","Yoğun sis çöküyor: göz gözü görmüyor, ama onlar da seni göremiyor"]]:
		if q[0]<.05:told.erase(q[1])
		elif q[0]>.35 and not q[1] in told:
			told.append(q[1])
			if not game.life.body.asleep:game.life.say(q[2],7.)
