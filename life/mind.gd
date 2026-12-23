extends RefCounted
# How he feels. Panic comes with danger in seconds and goes with it; stress is what stays of
# it and of pain, hunger and dark nights; boredom grows in the same place; unhappiness is
# what a dull, cold and hungry life makes of him. All of them run from 0 to 1.
const Items=preload("res://life/items.gd")
# What a meal does to the mood: a good one lifts it, a poor one does not.
const JOY:={"chocolate":.14,"honey":.1,"jam":.1,"compote":.08,"soda":.09,"biscuits":.05,"stew":.12,"soup":.08,"omelette":.09,"flatbread":.05,"bread":.04,"cheese":.04,"yogurt":.04,"pickles":.03,
	"cooked_meat":.07,"cooked_fish":.06,"baked_potato":.05,"baked_pumpkin":.06,"baked_egg":.04,"roasted":.06,"berries":.03,"apple":.03,"broth":.05,"tea":.07,"linden_tea":.09,"rosehip_tea":.06,"thyme_tea":.03,
	"beans":-.02,"tuna":-.01,"jerky":-.02,"dried_fish":-.03,"meat":-.12,"small_meat":-.12,"fish":-.12,"egg":-.05,"potato":-.05,"cabbage":-.02,"onion":-.05,"nettle":-.05,"worm":-.2}
# Ways to pass the time: [hours, off boredom, off stress, off sadness].
const PASTIME:={"novel":[1.,.45,.16,.1],"paper":[.4,.22,.03,.0],"harmonica":[.35,.25,.14,.12],"cards":[.5,.3,.08,.03]}
const PLACE:=64.

var life
var game
var panic:=0.
var stress:=.05
var bored:=.1
var sad:=.08
# Days on which each pastime was last enjoyed, the last meals, places seen lately.
var last={}
var meals=[]
var seen=[]
# The day of the last nightmare.
var dreamt:=-9.
var beat:=0.
var hurts:=0
# What was already said about each feeling.
var told={}

func setup(to):
	life=to
	game=to.game

func clear():
	panic=0.
	stress=.05
	bored=.1
	sad=.08
	last={}
	meals=[]
	seen=[]
	dreamt=-9.
	beat=0.
	hurts=0
	told={}

func pack()->Dictionary:
	return {"panic":panic,"stress":stress,"bored":bored,"sad":sad,"last":last,"meals":meals,"seen":seen,"dreamt":dreamt}

func unpack(from:Dictionary):
	clear()
	for k in ["panic","stress","bored","sad","last","meals","seen","dreamt"]:
		if from.has(k):set(k,from[k])
	hurts=life.body.wounds.size()

# After he fell and came round.
func shaken():
	panic=0.
	stress=clampf(stress+.2,.3,.7)
	sad=clampf(sad+.12,.2,.75)
	hurts=0

# --- Danger, in real seconds ------------------------------------------------------------

# Whoever has fought much and felled many keeps his head.
func nerve()->float:
	return life.person.steady()*lerpf(1.,.5,life.skills.share("fight"))*lerpf(1.,.72,smoothstep(0.,60.,life.fight.killed))*(.6 if life.body.cures.get("calm",0.)>0. else 1.)

func danger()->float:
	var p=life.here()
	var sum=0.
	for z in life.undead.list:
		if z.heat>0.:sum+=.55*smoothstep(20.,1.5,z.p.distance_to(p))
	sum+=.3*life.undead.holding
	for z in life.folk.list:
		if life.folk.hostile(z):sum+=.6*smoothstep(26.,3.,z.p.distance_to(p))
	for k in life.wild.herds:
		for a in life.wild.herds[k].list:
			if a.mood in ["charge","bite","stalk","claw"]:sum+=(.6 if a.mood!="stalk" else .25)*smoothstep(26.,3.,a.p.distance_to(p))
	var hot=life.blaze.nearest(p,20.)
	if not hot.is_empty():sum+=.5*smoothstep(20.,2.,hot[1])
	if life.driving():sum*=.4
	return sum

# Alone in the dark without a light.
func in_the_dark()->bool:
	return game.lights.dark>.6 and not life.lamplit() and not life.driving()

func feel(dt:float):
	if life.body.asleep:
		panic=move_toward(panic,0.,dt*.1)
		life.body.nerve=1.
		return
	var goal=danger()
	if in_the_dark() and life.home.is_empty() and not life.house.inside:goal+=.14
	elif life.kit.buried() and in_the_dark():goal+=.2
	goal=minf(1.,goal*nerve())
	var n=life.body.wounds.size()
	if n>hurts:panic=minf(1.,panic+.22*(n-hurts)*nerve())
	hurts=n
	panic=move_toward(panic,goal,dt*(.5 if goal>panic else (.07 if life.resting else .04)))
	life.body.nerve=steady()
	# He hears his own heart.
	if panic<.45:
		beat=.2
		return
	beat-=dt
	if beat<=0.:
		beat=60./(84.+66.*panic)
		game.fx.play_sound("heart",.16+.5*smoothstep(.45,1.,panic))

# What fear leaves of a steady hand.
func steady()->float:
	return 1.-.3*smoothstep(.3,1.,panic)-.1*smoothstep(.5,1.,stress)

# --- What stays, in game hours ----------------------------------------------------------

func hours(h:float):
	if life.creative.easy():return
	var b=life.body
	var calm=b.cures.get("calm",0.)>0.
	var here=life.here()
	var by_fire=life.fires.nearest(here,3.2,true)>=0
	var safe=life.house.inside or not life.home.is_empty() or life.indoors>.6
	stress+=h*(.85*maxf(0.,panic-.12)+.06*b.pain()+(.03 if in_the_dark() and not b.asleep else 0.)+.02*smoothstep(900.,2000.,b.food)+.03*smoothstep(1.,3.,b.water)+.02*maxf(b.flu,b.lungs))
	stress-=h*(.025+(.05 if life.resting else 0.)+(.06 if by_fire and life.resting else 0.)+(.055 if b.asleep else 0.)+(.02 if safe else 0.)+(.12 if calm else 0.))
	stress=clampf(stress,0.,1.)
	var busy=life.doing.has("job") or life.angling.stage!="" or life.driving()
	if b.asleep:bored-=h*.02
	elif panic>.2:bored-=h*.3
	elif busy:bored-=h*.02
	else:bored+=h*(.05 if life.resting else (.035 if safe else .016))
	visit(here)
	bored=clampf(bored,0.,1.)
	var sun=clampf(game.climate.sun*1.5,0.,1.)*(1.-game.climate.cloud) if not safe else 0.
	sad+=h*(.05*smoothstep(.45,.95,bored)+.02*smoothstep(.45,1.,stress)+.015*smoothstep(.35,.8,b.wetness())+.018*smoothstep(1100.,2300.,b.food)+.03*b.pain()+.014*maxf(b.flu,b.lungs)+.012*smoothstep(.4,.9,b.cold))
	sad-=h*(.008+.012*sun+(.03 if by_fire and life.resting else 0.)+(.012 if b.asleep and life.bed()>.6 else 0.))
	sad=clampf(sad,0.,1.)
	if b.asleep:dream(h)
	else:remark()

# A place he has not been to lately.
func visit(p:Vector2):
	var c=Vector2i((p/PLACE).floor())
	if seen.has(c):return
	seen.append(c)
	if seen.size()>24:seen.pop_front()
	bored-=.035

func fright(much:float):
	panic=minf(1.,panic+much*nerve())

const NIGHTMARE:=.5
func dream(h:float):
	if life.fainted or stress<NIGHTMARE or life.time-dreamt<.6 or life.body.tired>.75:return
	if life.dice.randf()>h*.16*smoothstep(NIGHTMARE-.15,1.,stress):return
	dreamt=life.time
	panic=.6
	life.wake("Kâbus gördün, ter içinde uyandın")

# How much good an hour of sleep does him.
func slumber()->float:
	return 1.-.35*smoothstep(.3,.95,stress)-.12*smoothstep(.5,1.,sad)

# "" or why he cannot fall asleep.
func awake()->String:
	if panic>.3:return "Yüreğin çarpıyor, önce sakinleş"
	if stress>.8 and life.body.tired<1.15 and life.body.cures.get("calm",0.)<=0.:return "Uyku tutmuyor: çok gerginsin. Ateş başında dinlen, ıhlamur iç"
	return ""

# Whoever sees no sense in it works slowly.
func slack()->float:
	return 1.+.35*smoothstep(.35,1.,sad)

# The first time each of them grows he learns what helps.
func remark():
	for t in troubles():
		if t.level>=2 and told.get(t.id,0)<t.level:
			told[t.id]=t.level
			if t.id!="panic":
				life.say("%s. %s"%[t.name,t.cure],6.)
				return
	for id in told.keys():
		if {"stress":stress,"bored":bored,"sad":sad,"panic":panic}[id]<.3:told.erase(id)

# --- What helps -------------------------------------------------------------------------

func ate(item:Dictionary):
	var d=Items.DEF[item.id]
	var joy=JOY.get(item.id,0.)*clampf(item.get("size",1.),.3,1.)
	if Items.rot(item,life.time)>0:joy=-.08
	if d.get("kcal",0.)*item.get("size",1.)>=60.:
		# The same thing every day is no pleasure.
		var same=meals.count(item.id)
		if same>=3:joy=minf(joy*.3,0.)-.012*(same-2)
		meals.append(item.id)
		if meals.size()>8:meals.pop_front()
	# At a laid table it tastes of better days.
	if joy>=0. and not life.builds.piece_near("table",life.here()).is_empty():
		joy+=.035
		stress=maxf(0.,stress-.03)
	lift(joy)

func sipped(item:Dictionary,litres:float):
	var hot=Items.DEF[item.id].has("hot") and life.time-item.get("born",-9.)<.09
	lift(JOY.get(item.id,0.)*clampf(litres/.35,0.,1.)*(1. if hot or not Items.DEF[item.id].has("hot") else .4))
	if hot:stress=maxf(0.,stress-.05*clampf(litres/.35,0.,1.))

func lift(joy:float):
	sad=clampf(sad-joy,0.,1.)
	bored=clampf(bored-maxf(0.,joy)*.5,0.,1.)

func tuned():
	bored=maxf(0.,bored-.14*fresh("radio"))
	sad=maxf(0.,sad-.05*fresh("radio"))
	last.radio=life.time

# How much of the pleasure is left when it was enjoyed not long ago.
func fresh(what:String)->float:
	return lerpf(.3,1.,clampf((life.time-last.get(what,-9.))/.7,0.,1.))

func enjoy(item:Dictionary):
	var how=PASTIME[item.id]
	var k=fresh(item.id)
	last[item.id]=life.time
	bored=maxf(0.,bored-how[1]*k)
	stress=maxf(0.,stress-how[2]*k)
	sad=maxf(0.,sad-how[3]*k)
	match item.id:
		"novel":
			life.use_up(item)
			if item.left<=0:
				life.leave_or_gain(Items.make("paper",2,{"name":OLD}))
				life.say("Romanı bitirdin. Kâğıdı ateş tutuşturur",5.)
			else:life.say("Bir saat başka bir dünyadaydın",5.)
		"paper":
			if Items.take(life.bag,"paper"):life.leave_or_gain(Items.make("paper",1,{"name":OLD}))
			life.say(["Eski haberler: grip salgını, dolan hastaneler","Bulmacanın yarısı çözülmüş, gerisini sen çözdün","Hava durumu sayfası: yazın sıcak geçecekmiş","Kapanan yollar, boşaltılan ilçeler yazıyor"][life.dice.randi()%4],6.)
		"harmonica":life.say("İçin hafifledi",4.)
		"cards":life.say("Fal açtın: yol görünüyor" if life.dice.randf()<.5 else "Kâğıtlar bu sefer tuttu",4.)
const OLD:="Okunmuş gazete"

# --- In words ---------------------------------------------------------------------------

static func steps(v:float,marks:Array)->int:
	return marks.filter(func(m):return v>=m).size()

func troubles()->Array:
	var out=[]
	var add=func(id,level,names,why,does,cure):
		if level>0:out.append({"id":id,"level":level,"name":names[level-1],"why":why,"does":does,"cure":cure})
	add.call("panic",steps(panic,[.3,.55,.8]),["Tedirginsin","Korkuyorsun","Paniktesin"],"Tehlike yakın" if danger()>.05 else "Karanlık ya da az önceki tehlike","Elin titrer, nişanın bozulur","Uzaklaş, ışık yak, nefeslen")
	add.call("stress",steps(stress,[.35,.55,.75,.92]),["Gerginsin","Streslisin","Çok streslisin","Sinirlerin bozuldu"],"Korku, ağrı, açlık, karanlık geceler","Kötü uyur, kâbus görürsün","Ateş başında dinlen, ıhlamur iç, oku")
	add.call("bored",steps(bored,[.45,.65,.85]),["Canın sıkılıyor","Çok sıkıldın","Bunaldın"],"Hep aynı yer, boş oturmak","Zamanla mutsuz olursun","Gez, çalış, oku, müzik çal")
	add.call("sad",steps(sad,[.35,.55,.75,.92]),["Keyfin yok","Mutsuzsun","Çok mutsuzsun","Umudun tükeniyor"],"Sıkıntı, stres, soğuk, hep aynı yemek","İşin yavaş ilerler, uyku az dinlendirir","Güzel yemek, tatlı, sıcak içecek, güneş, müzik")
	return out
