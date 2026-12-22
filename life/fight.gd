extends RefCounted
# Hand to hand with the dead, and the few guns there are. A blow takes its time, costs
# breath and wears the tool; a shot is heard for half a kilometre. Whoever is held by one
# of them has to push it off or be bitten. Clothes keep some of the teeth out.
const L=preload("res://world/land.gd")
const Items=preload("res://life/items.gd")
# harm: of one of them, whose life is 1. reach in metres. secs for a blow. push: chance
# it goes down. wide: who else is caught by the swing. dull: uses taken from the tool.
const HAND:={
	"axe":{"word":"BALTA","harm":.95,"reach":1.6,"secs":.95,"breath":.11,"push":.25,"wide":.4,"dull":3,"move":"hew","sound":"chop1"},
	"stone_axe":{"word":"TAŞ BALTA","harm":.7,"reach":1.5,"secs":1.,"breath":.11,"push":.25,"wide":0.,"dull":3,"move":"hew","sound":"chop0"},
	"crowbar":{"word":"LEVYE","harm":.6,"reach":1.55,"secs":.8,"breath":.09,"push":.3,"wide":0.,"dull":1,"move":"slash","sound":"thud"},
	"bat":{"word":"SOPA","harm":.48,"reach":1.65,"secs":.8,"breath":.085,"push":.42,"wide":.6,"dull":3,"move":"slash","sound":"thud"},
	"club":{"word":"SOPA","harm":.38,"reach":1.5,"secs":.8,"breath":.085,"push":.32,"wide":.4,"dull":2,"move":"slash","sound":"thud"},
	"nailed_bat":{"word":"ÇİVİLİ SOPA","harm":.72,"reach":1.65,"secs":.85,"breath":.09,"push":.36,"wide":.5,"dull":3,"move":"slash","sound":"thud"},
	"pitch_axe":{"word":"ZİFTLİ BALTA","harm":.74,"reach":1.5,"secs":1.,"breath":.11,"push":.25,"wide":0.,"dull":3,"move":"hew","sound":"chop0"},
	"iron_axe":{"word":"DÖVME BALTA","harm":.88,"reach":1.6,"secs":.95,"breath":.11,"push":.25,"wide":.35,"dull":3,"move":"hew","sound":"chop1"},
	"hammer":{"word":"ÇEKİÇ","harm":.52,"reach":1.25,"secs":.7,"breath":.075,"push":.16,"wide":0.,"dull":2,"move":"hew","sound":"thud"},
	"stone_hammer":{"word":"TAŞ ÇEKİÇ","harm":.42,"reach":1.25,"secs":.8,"breath":.085,"push":.16,"wide":0.,"dull":3,"move":"hew","sound":"thud"},
	"sickle":{"word":"ORAK","harm":.45,"reach":1.25,"secs":.65,"breath":.06,"push":.05,"wide":.3,"dull":3,"move":"slash","sound":"thud"},
	"iron_knife":{"word":"DÖVME BIÇAK","harm":.34,"reach":1.15,"secs":.55,"breath":.05,"push":.04,"wide":0.,"dull":2,"move":"slash","sound":"thud"},
	"shovel":{"word":"KÜREK","harm":.5,"reach":1.75,"secs":1.05,"breath":.11,"push":.38,"wide":.5,"dull":5,"move":"hew","sound":"thud"},
	"knife":{"word":"BIÇAK","harm":.36,"reach":1.15,"secs":.55,"breath":.05,"push":.04,"wide":0.,"dull":2,"move":"slash","sound":"thud"},
	"stone_knife":{"word":"TAŞ BIÇAK","harm":.28,"reach":1.15,"secs":.55,"breath":.05,"push":.04,"wide":0.,"dull":2,"move":"slash","sound":"thud"}}
# loud: metres it is heard. secs to steady it, fill to load it again.
const GUN:={
	"pistol":{"word":"TABANCA","harm":.62,"shots":1,"spread":.035,"far":30.,"loud":420.,"holds":8,"ammo":"rounds","fill":2.2,"sound":"report_a"},
	"shotgun":{"word":"TÜFEK","harm":.42,"shots":7,"spread":.075,"far":22.,"loud":560.,"holds":2,"ammo":"shells","fill":2.8,"sound":"report_b"}}
# How much of a bite each cut of clothing stops, and where it covers.
const COVER:={"jacket":.42,"parka":.55,"rain":.2,"vest":.36,"sweater":.18,"shirt":.07,"tee":.03,"jeans":.24,"cargo":.24,"thermal":.12,"shorts":.03,"boots":.16,"rubber":.12,"sneakers":.03}
const WORN:={"arm_l":["top","coat","hands"],"arm_r":["top","coat","hands"],"chest":["top","coat"],"head":["hat","neck"],"leg_l":["legs","feet"],"leg_r":["legs","feet"]}
const PUSH_REACH:=1.35

var life
var game
# The blow under way: {"id","t","secs","way","done"}, empty between them.
var blow={}
# The finger stays on the button: one blow after another.
var held:=false
var rest:=0.
# Seconds until the gun is loaded.
var filling:=0.
var flash:=0.
var glass:=0.
var seat=null
var killed:=0

func setup(to):
	life=to
	game=to.game

func clear():
	blow={}
	held=false
	rest=0.
	filling=0.
	flash=0.
	glass=0.
	seat=null
	killed=0

static func hand(id:String)->bool:
	return HAND.has(id)

# Everything that can be taken in hand, best first.
func arms()->Array:
	return ["bow","spear","sling","shotgun","pistol","molotov"].filter(func(id):return life.has(id))+HAND.keys().filter(func(id):return life.has(id))

# --- Blows ------------------------------------------------------------------------------

# The dead, and whoever else is after him.
func foes()->Array:
	return life.undead.list+life.folk.list.filter(func(z):return life.folk.hostile(z) or z.hit)

func of(z:Dictionary):
	return life.folk if z.has("folk") else life.undead

func before(p:Vector2,aim:Vector2,reach:float,gap:=1.1):
	var a=life.undead.before(p,aim,reach,gap)
	var b=life.folk.before(p,aim,reach,gap)
	if a==null or b==null:return a if b==null else b
	return a if a.p.distance_to(p)<=b.p.distance_to(p) else b

func met(from:Vector3,to:Vector3)->Array:
	var a=life.undead.met(from,to)
	return a if not a.is_empty() else life.folk.met_by(from,to)

func strength()->float:
	var b=life.body
	return b.grip()*life.person.k("harm")*lerpf(.45,1.,smoothstep(0.,.35,b.breath/maxf(.2,b.lung_room())))*(1.-.25*b.tired_out())

func strike():
	if not blow.is_empty() or rest>0.:return
	var id=life.hunt.arm
	if not HAND.has(id) or not life.has(id):return
	var w=HAND[id]
	var p=life.here()
	var way=game.walker.hero.aim
	var z=before(p,way,w.reach+.5,2.2)
	if z!=null:way=(z.p-p).normalized()
	else:
		var a=life.wild.quarry(p,way,w.reach+1.2)
		if a!=null:way=(a.p-p).normalized()
	game.walker.face(way)
	life.resting=false
	blow={"id":id,"t":0.,"secs":w.secs/lerpf(.62,1.,strength()),"way":way,"done":false}
	life.body.breath=maxf(0.,life.body.breath-w.breath*(1.-.4*life.skills.share("fight")))
	life.body.tired=minf(2.,life.body.tired+.0015)
	game.walker.motion.stroke=0.
	game.walker.motion.act(w.move,blow.secs)
	game.fx.play_sound("rustle",.2,1.7)

func land():
	var w=HAND[blow.id]
	var p=life.here()
	var z=before(p,blow.way,w.reach,1.15)
	if z==null:
		var other=life.folk.before(p,blow.way,w.reach,.7,true)
		if other!=null and life.folk.threatened(other):z=other
		elif other!=null:return
	if z==null:
		if life.hunt.stab(blow.way,w.reach+.5,w.harm*strength()):life.hunt.dull(blow.id,w.dull)
		return
	hit(z,w,1.)
	life.hunt.dull(blow.id,w.dull)
	if w.wide<=0.:return
	for o in foes():
		if is_same(o,z) or o.floor!=z.floor or o.p.distance_to(p)>w.reach or absf(blow.way.angle_to(o.p-p))>.95:continue
		hit(o,w,w.wide)
		return

func hit(z:Dictionary,w:Dictionary,share:float)->String:
	var harm=w.harm*share*strength()*(1.+.5*life.skills.share("fight"))*life.dice.randf_range(.75,1.25)
	var quiet=life.low and share>=1. and life.undead.unaware(z,life.here())
	# One on the ground cannot turn its head away; one that has not noticed even less.
	if z.mood in ["down","rise"]:harm*=1.7
	elif quiet:harm*=(4.6 if w.reach<1.2 else 2.9)+1.5*life.skills.share("sneak")
	elif z.heat<=0.:harm*=1.8
	game.fx.play_sound("hack",.7,life.dice.randf_range(.9,1.1))
	game.fx.play_sound(w.sound,.4,.9)
	life.wild.din=maxf(life.wild.din,3. if quiet else 14.)
	var was=z.p
	var how=of(z).wound(z,harm,(z.p-life.here()).normalized(),w.push*share*strength())
	life.skills.practise("fight",.12)
	if quiet:
		life.skills.practise("sneak",.35)
		if how=="dead":life.say("Sessizce indirdin",3.)
	if how=="dead" and not z.has("folk"):fallen(was)
	return how

# One within reach that knows nothing of him, for the word on the button.
func mark()->bool:
	if not life.low or not HAND.has(life.hunt.arm):return false
	var p=life.here()
	var z=before(p,game.walker.hero.aim,HAND[life.hunt.arm].reach+.4,1.4)
	return z!=null and life.undead.unaware(z,p)

func fallen(_p:Vector2):
	killed+=1
	life.skills.practise("fight",.3)
	if killed==1:life.say("Yere yığıldı. Üstünde işe yarar bir şey olabilir",6.)

# --- Pushing ----------------------------------------------------------------------------

# Whether one is near enough to be pushed or trodden on: "", "push" or "stomp".
func close()->String:
	if life.over!="" or life.body.asleep or not life.home.is_empty() or life.swimming:return ""
	var p=life.here()
	var lying=false
	var floor_=life.house.floor_ if life.house.inside else -1
	for z in foes():
		if z.floor!=floor_:continue
		var d=z.p.distance_to(p)
		if d<2.3 and not (z.mood=="down" or z.low):return "push"
		lying=lying or d<1.25
	return "stomp" if lying else ""

func shove():
	var what=close()
	if what=="" or rest>0. or not blow.is_empty():return
	life.stop()
	var p=life.here()
	var k=strength()
	if what=="stomp":
		var z=null
		var least=1.4
		for o in foes():
			if o.p.distance_to(p)<least:
				least=o.p.distance_to(p)
				z=o
		if z==null:return
		rest=.85
		game.walker.face((z.p-p).normalized())
		game.walker.motion.act("stomp",.6)
		life.body.breath=maxf(0.,life.body.breath-.06)
		var hard=.36 if Items.DEF.get(life.body.worn.get("feet",{}).get("id",""),{}).get("cut","") in ["boots","rubber"] else .24
		game.fx.play_sound("hack",.55,.85)
		if of(z).wound(z,hard*k*life.dice.randf_range(.8,1.3),(z.p-p).normalized(),0.)=="dead" and not z.has("folk"):fallen(z.p)
		return
	rest=.8/lerpf(.6,1.,k)
	life.body.breath=maxf(0.,life.body.breath-.075)
	var n=before(p,Vector2.UP,2.4,9.)
	var way=game.walker.hero.aim if n==null else (n.p-p).normalized()
	game.walker.face(way)
	game.walker.motion.act("push",.45)
	game.fx.play_sound("rustle",.35,1.2)
	var caught=0
	for z in foes():
		if z.floor!=(life.house.floor_ if life.house.inside else -1) or z.mood in ["down","rise"]:continue
		var to=z.p-p
		if to.length()>PUSH_REACH or absf(way.angle_to(to))>1.25 and z.mood!="grab":continue
		caught+=1
		# The more of them, the less each one feels it.
		if life.dice.randf()<.42*k/sqrt(caught):of(z).topple(z,to.normalized())
		else:of(z).shove(z,to.normalized(),lerpf(1.6,3.2,k)/sqrt(caught))
	if caught>0:game.fx.play_sound("thud",.5)

# --- Guns -------------------------------------------------------------------------------

func loaded(id:String)->int:
	return life.find(id).get("load",0)

func rounds(id:String)->int:
	return Items.count(life.bag,GUN[id].ammo)

func fill(id:String):
	if filling>0.:return
	if rounds(id)==0:
		life.say("Mermin yok" if id=="pistol" else "Fişeğin yok")
		game.fx.play_sound("knap",.3,1.7)
		return
	filling=GUN[id].fill/life.body.grip()
	life.hunt.aiming=false
	life.say("Dolduruyorsun",2.)
	game.fx.play_sound("knap",.25,1.4)

func fire(way:Vector2,steady:float):
	var id=life.hunt.arm
	var g=GUN[id]
	var gun=life.find(id)
	if gun.is_empty() or filling>0. or rest>0.:return
	if gun.get("load",0)<=0:
		fill(id)
		return
	gun.load-=1
	life.hunt.dull(id,1)
	rest=.4 if id=="pistol" else .75
	flash=1.
	var p=life.here()
	life.sound(p,g.loud)
	game.fx.play_sound(g.sound,.95)
	game.walker.motion.act("shoot",.3)
	var spread=life.person.k("aim")*(g.spread+.07*(1.-steady)+.05*(1.-life.body.grip())+.05*life.body.shiver+.06*life.mind.panic+(.05 if game.walker.going>.5 else 0.))
	var base=life.dice.randfn(0.,spread*(1. if g.shots==1 else .5))
	var kinds={}
	for k in g.shots:
		var aim=way.rotated(base+(0. if g.shots==1 else life.dice.randfn(0.,g.spread)))
		trace(p,aim,g,kinds)
	if gun.get("load",0)<=0 and rounds(id)>0:fill(id)

# Along the line until something stops it.
func trace(p:Vector2,aim:Vector2,g:Dictionary,told:Dictionary):
	var solids=life.hunt.in_way(p,aim,g.far) if not life.house.inside else []
	var mark=before(p,aim,g.far,.2)
	var high=L.y(p)+game.walker.lift+1.35
	var slope=0.
	if mark!=null:slope=(mark.y+(.25 if mark.mood=="down" or mark.low else 1.35)-high)/maxf(.6,mark.p.distance_to(p))
	else:
		var a=life.wild.quarry(p,aim,g.far)
		if a!=null:slope=(a.y+.6-high)/maxf(.6,a.p.distance_to(p))
	var from=Vector3(p.x+aim.x*.3,high,p.y+aim.y*.3)
	for k in ceili(g.far):
		var to=from+Vector3(aim.x,slope,aim.y)
		var z=met(from,to)
		if not z.is_empty() and z[0].floor==(life.house.floor_ if life.house.inside else -1):
			var harm=g.harm*life.dice.randf_range(.8,1.3)*(2.2 if z[2] else 1.)*(1.-.4*k/g.far)
			if of(z[0]).wound(z[0],harm,aim,.35)=="dead" and not z[0].has("folk"):fallen(z[0].p)
			return
		var hit=life.wild.met(from,to)
		if not hit.is_empty():
			var how=life.wild.wound(hit[0],hit[1],g.harm,hit[2])
			if not told.has(how):life.say({"dead":"Vurdun, yere yığıldı","deadly":"Tam isabet, uzağa gidemez","hit":"Yaralandı, kan izini takip et"}[how],5.)
			told[how]=true
			return
		var q=Vector2(to.x,to.z)
		if life.house.inside:
			if life.house.hits_on(life.house.floor_,q,.02,true):return
		else:
			if to.y<L.y(q):return
			for o in solids:
				if q.distance_squared_to(Vector2(o.x,o.y))<o.z*o.z:return
		from=to

# --- What they do to him ----------------------------------------------------------------

func covered(place:String)->float:
	var open=1.
	for slot in WORN[place]:
		var w=life.body.worn.get(slot)
		if w==null:continue
		var k=Items.DEF[w.id].get("guard",COVER.get(Items.DEF[w.id].cut,.12))*Items.whole(w)
		if Items.DEF[w.id].cut=="vest" and place!="chest":k=0.
		open*=1.-(k if slot in ["top","coat","legs","feet"] or Items.DEF[w.id].has("guard") else .14*Items.whole(w))
	return 1.-open

# Teeth and nails of one that has hold of him.
func bitten(z:Dictionary):
	if life.over!="":return
	var body=life.body
	life.stop()
	if body.asleep:life.wake("Zombi!")
	var r=life.dice.randf()
	var place="arm_r"
	if z.low or z.clip=="crawl":place="leg_l" if r<.5 else "leg_r"
	elif r<.34:place="arm_l"
	elif r<.68:place="arm_r"
	elif r<.84:place="chest"
	elif r<.93:place="head"
	else:place="leg_l"
	game.fx.play_sound("snarl",.6,life.dice.randf_range(.9,1.1))
	# Several at once: he can no longer turn away.
	var many=1.+.2*maxi(0,life.undead.holding-1)
	if life.dice.randf()<.2*strength():return
	if life.dice.randf()<covered(place):
		life.tear_at(place,.07)
		life.say("Giysin dişlerini tuttu",3.)
		return
	r=life.dice.randf()
	var kind="scratch" if r<.45 else ("cut" if r<.75 else "bite")
	life.tear_at(place,.14)
	body.hurt(place,kind,.9 if kind=="bite" else .55)
	body.health-=(.015 if kind=="scratch" else .035)*many
	life.wild.spill(life.here(),.7)
	game.fx.play_sound("bite",.5,.7)
	life.say({"scratch":"Tırnakladı","cut":"Etini yırttı","bite":"Isırıldın! Yarayı hemen yıka, kolonya sür"}[kind],6.)
	if body.health<=.02:life.die("Zombiler")

# At the wheel: the glass goes first.
func on_car(_z:Dictionary):
	if not is_same(seat,life.cars.driving):
		seat=life.cars.driving
		glass=0.
	glass+=1.
	game.fx.play_sound("panel",.5,.85)
	if glass<12.:return
	if glass<13.:
		game.fx.play_sound("shards",.7)
		life.say("Camı kırdılar!",5.)
		return
	if life.dice.randf()<.45:
		var kind="cut" if life.dice.randf()<.4 else "scratch"
		life.body.hurt("arm_l",kind,.55)
		life.body.health-=.03
		if life.body.health<=.02:life.die("Zombiler")

# --- Every physics step -----------------------------------------------------------------

func step(dt:float):
	rest=maxf(0.,rest-dt)
	flash=maxf(0.,flash-dt*9.)
	if filling>0.:
		filling-=dt
		if life.hunt.arm=="" or not GUN.has(life.hunt.arm):filling=0.
		elif filling<=0.:
			var id=life.hunt.arm
			var gun=life.find(id)
			var n=mini(GUN[id].holds-gun.get("load",0),rounds(id))
			if n>0 and Items.take(life.bag,GUN[id].ammo,n):gun.load=gun.get("load",0)+n
			game.fx.play_sound("knap",.35,1.7)
	if not blow.is_empty():
		blow.t+=dt/blow.secs
		game.walker.motion.stroke=minf(.999,blow.t)
		if not blow.done and blow.t>=.6:
			blow.done=true
			land()
		if blow.t>=1. or life.over!="":blow={}
	elif held and life.hunt.ready():strike()
	if life.undead.holding>0 and (not life.doing.is_empty() or life.resting):life.stop()

# How much of his pace is left: struck, held, dragged.
func freedom()->float:
	var k=1. if blow.is_empty() else .5
	return k*[1.,.22,.1][mini(2,life.undead.holding)]
