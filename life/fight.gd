extends RefCounted
# Hand to hand with the dead, and the few guns there are. A blow takes its time, costs
# breath and wears the tool; a shot is heard for half a kilometre. Whoever is held by one
# of them has to push it off or be bitten. Clothes keep some of the teeth out.
const L=preload("res://world/land.gd")
const Flyover=preload("res://world/flyover.gd")
const Items=preload("res://life/items.gd")
const Bout=preload("res://life/bout.gd")
const Parts=preload("res://life/parts.gd")
# What a blow meets when he aims at nothing in particular is worth as much as it was before (deney/b6_bolge/vurus.gd).
const EVEN:=.3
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
	"bayonet":{"word":"SÜNGÜ","harm":.44,"reach":1.25,"secs":.55,"breath":.05,"push":.05,"wide":0.,"dull":2,"move":"slash","sound":"thud"},
	"shovel":{"word":"KÜREK","harm":.5,"reach":1.75,"secs":1.05,"breath":.11,"push":.38,"wide":.5,"dull":5,"move":"hew","sound":"thud"},
	"pickaxe":{"word":"KAZMA","harm":1.05,"reach":1.7,"secs":1.2,"breath":.14,"push":.3,"wide":0.,"dull":3,"move":"hew","sound":"thud"},
	"iron_pick":{"word":"DÖVME KAZMA","harm":.98,"reach":1.7,"secs":1.25,"breath":.145,"push":.3,"wide":0.,"dull":3,"move":"hew","sound":"thud"},
	"sledge":{"word":"BALYOZ","harm":1.25,"reach":1.7,"secs":1.45,"breath":.19,"push":.7,"wide":.4,"dull":2,"move":"hew","sound":"thud"},
	"pitchfork":{"word":"YABA","harm":.66,"reach":2.05,"secs":.9,"breath":.085,"push":.3,"wide":0.,"dull":3,"move":"jab","sound":"thud"},
	"scythe":{"word":"TIRPAN","harm":.7,"reach":1.95,"secs":1.25,"breath":.12,"push":.12,"wide":.7,"dull":5,"move":"slash","sound":"thud"},
	"rake":{"word":"TIRMIK","harm":.26,"reach":1.9,"secs":.95,"breath":.08,"push":.35,"wide":.2,"dull":6,"move":"hew","sound":"thud"},
	"screwdriver":{"word":"TORNAVİDA","harm":.24,"reach":1.1,"secs":.5,"breath":.045,"push":.02,"wide":0.,"dull":3,"move":"slash","sound":"thud"},
	"multitool":{"word":"ÇAKI","harm":.26,"reach":1.1,"secs":.5,"breath":.045,"push":.02,"wide":0.,"dull":4,"move":"slash","sound":"thud"},
	"knife":{"word":"BIÇAK","harm":.36,"reach":1.15,"secs":.55,"breath":.05,"push":.04,"wide":0.,"dull":2,"move":"slash","sound":"thud"},
	"stone_knife":{"word":"TAŞ BIÇAK","harm":.28,"reach":1.15,"secs":.55,"breath":.05,"push":.04,"wide":0.,"dull":2,"move":"slash","sound":"thud"}}
# loud: metres it is heard. rest: until the next shot. soot: dirt a shot leaves; a dirty one
# jams, unless it is sure. bolt: worked by hand. pierce: what is left of it behind the first.
# secs to steady it, fill to load it again.
const GUN:={
	"pistol":{"word":"TABANCA","harm":.62,"shots":1,"spread":.035,"far":30.,"loud":420.,"holds":8,"ammo":"rounds","fill":2.2,"sound":"report_a","rest":.4,"soot":.011},
	"revolver":{"word":"TOPLU","harm":.84,"shots":1,"spread":.044,"far":26.,"loud":470.,"holds":6,"ammo":"rounds","fill":4.2,"sound":"report_a","pitch":.82,"rest":.6,"soot":.009,"sure":true},
	"shotgun":{"word":"TÜFEK","harm":.42,"shots":7,"spread":.075,"far":22.,"loud":560.,"holds":2,"ammo":"shells","fill":2.8,"sound":"report_b","rest":.75,"soot":.013},
	"sawn":{"word":"KISA TÜFEK","harm":.42,"shots":7,"spread":.17,"far":11.,"loud":600.,"holds":2,"ammo":"shells","fill":2.6,"sound":"report_b","pitch":.9,"rest":.6,"soot":.015},
	# burst: how many leave it at one pull.
	"carbine":{"word":"PİYADE TÜFEĞİ","harm":.98,"shots":1,"spread":.02,"far":38.,"loud":660.,"holds":20,"ammo":"mil_rounds","fill":2.9,"sound":"report_c","pitch":1.18,"rest":.34,"soot":.008,"pierce":.45},
	"smg":{"word":"MAKİNELİ","harm":.56,"shots":1,"spread":.05,"far":24.,"loud":520.,"holds":25,"ammo":"rounds","fill":2.7,"sound":"report_a","pitch":1.1,"rest":.5,"soot":.005,"burst":3},
	"rifle":{"word":"MAVZER","harm":1.7,"shots":1,"spread":.013,"far":42.,"loud":720.,"holds":5,"ammo":"cartridges","fill":3.6,"sound":"report_c","rest":1.35,"soot":.012,"bolt":true,"pierce":.6}}
# What goes on which gun.
const FIT:={"scope":["rifle","carbine"],"silencer":["rifle","pistol","carbine","smg"],"choke":["shotgun"],"gunlamp":["rifle","carbine","smg","shotgun","sawn","pistol","revolver"],"strap":["rifle","carbine","shotgun"]}
const EMPTY:={"rounds":"Tabanca mermin yok","shells":"Av fişeğin yok","cartridges":"Tüfek mermin yok","mil_rounds":"Piyade mermin yok"}
# How much of a bite each cut of clothing stops, and where it covers.
const COVER:={"blazer":.26,"coat":.48,"lab":.1,"hivis":.06,"apron":.08,"hoodie":.16,"skirt":.05,"track":.14,"jacket":.42,"parka":.55,"rain":.2,"vest":.36,"sweater":.18,"shirt":.07,"tee":.03,"jeans":.24,"cargo":.24,"thermal":.12,"shorts":.03,"boots":.16,"rubber":.12,"sneakers":.03}
const WORN:={"arm_l":["top","coat","hands"],"arm_r":["top","coat","hands"],"chest":["top","coat"],"head":["hat","face","neck"],"leg_l":["legs","feet"],"leg_r":["legs","feet"]}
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
var whole:=1.
# Seconds until the bolt is worked after a shot.
var bolt:=0.
# Whether what is being fired is the last there is.
var final:=false
# An explosion seen for a moment: [where, how bright].
var boom=[]
var glass:=0.
var seat=null
var killed:=0

func setup(to):
	life=to
	game=to.game

func clear():
	aim_=0
	told_part=[-1,0.]
	blow={}
	held=false
	rest=0.
	filling=0.
	bolt=0.
	boom=[]
	ahead=0.
	glass=0.
	seat=null
	killed=0
	turn_=0
	chain=""
	since=9.

static func hand(id:String)->bool:
	return HAND.has(id)

# Everything that can be taken in hand, best first.
func arms()->Array:
	return ["bow","spear","sling","lasso","carbine","smg","rifle","shotgun","sawn","revolver","pistol","molotov","grenade"].filter(func(id):return life.has(id))+HAND.keys().filter(func(id):return life.has(id))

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
	return b.grip()*life.person.k("harm")*b.power()*lerpf(.45,1.,smoothstep(0.,.35,b.breath/maxf(.2,b.lung_room())))*(1.-.25*b.tired_out())

func strike():
	if not blow.is_empty() or rest>0.:return
	var id=life.hunt.arm if life.hunt.arm!="" else "fist"
	if id=="fist" and not bare() or id!="fist" and (not HAND.has(id) or not life.has(id)):return
	# One blow leads on to the next while he keeps at it.
	turn_=turn_+1 if since<1.6 and chain==id else 0
	chain=id
	var ways=Bout.WAYS[id].moves
	var move=ways[turn_%ways.size()]
	var w=blow_of(id,move)
	var p=life.here()
	var way=game.walker.hero.aim
	var z=before(p,way,w.reach+.5,2.2)
	if z!=null:way=(z.p-p).normalized()
	else:
		var a=life.wild.quarry(p,way,w.reach+1.2)
		if a!=null:way=(a.p-p).normalized()
	var deep=z!=null and (z.mood=="down" or z.low)
	# Nothing level reaches the ground.
	if deep and "hew" in ways:move="hew"
	game.walker.face(way)
	life.resting=false
	blow={"id":id,"move":move,"t":0.,"secs":w.secs/lerpf(.62,1.,strength()),"way":way,"done":false,"stop":0.,"heard":false,"to":z}
	life.body.breath=maxf(0.,life.body.breath-w.breath*(1.-.4*life.skills.share("fight")))
	life.body.tired=minf(2.,life.body.tired+.0015)
	var m=game.walker.motion
	m.blow(move,Vector3(randf_range(-.035,.035),randf_range(-.05,.05),0.),1. if deep else 0.)
	game.fx.play_sound("rustle",.12,1.5)

# With the bare hands, when there is somebody to hit.
const FIST:={"harm":.13,"reach":1.15,"secs":.5,"breath":.045,"push":.05,"wide":0.,"dull":0,"sound":"thud"}
const KICK:={"harm":.2,"reach":1.35,"secs":.85,"breath":.085,"push":.4,"wide":0.,"dull":0,"sound":"thud"}
var turn_:=0
var chain:=""
var since:=9.

func blow_of(id:String,move:String)->Dictionary:
	if id!="fist":return HAND[id]
	return KICK if move=="kick" else FIST

func bare()->bool:
	return life.hunt.arm=="" and life.home.is_empty() and life.over=="" and not life.body.asleep and life.doing.is_empty() and life.angling.stage=="" and not life.swimming and not life.depths.below and (close()=="push" or not blow.is_empty())

func land():
	var w=blow_of(blow.id,blow.get("move",""))
	var p=life.here()
	var z=before(p,blow.way,w.reach,1.15)
	if z==null:
		var other=life.folk.before(p,blow.way,w.reach,.7,true)
		if other!=null and life.folk.threatened(other):z=other
		elif other!=null:return
	if z==null:
		if life.hunt.stab(blow.way,w.reach+.5,w.harm*strength()):
			life.hunt.dull(blow.id,w.dull)
			stop(1.)
		else:clash(w.reach*.72)
		return
	stop(1.)
	hit(z,w,1.)
	life.hunt.dull(blow.id,w.dull)
	if w.wide<=0.:return
	for o in foes():
		if is_same(o,z) or o.floor!=z.floor or o.p.distance_to(p)>w.reach or absf(blow.way.angle_to(o.p-p))>.95:continue
		hit(o,w,w.wide)
		return

# It has met something: for a moment the arm stands still, longer the more is behind it.
func stop(share:float):
	var d=Bout.WAYS.get(blow.get("id",""),{})
	if d.is_empty() or not blow.has("move"):return
	blow.stop=(d.hold+(.025 if blow.move=="kick" else 0.))*share
	game.walker.motion.met=true

# A blow that meets no one may meet a wall or a tree.
func clash(far:float):
	var p=life.here()
	var way:Vector2=blow.way
	var on=""
	var at=p
	var solids=life.hunt.in_way(p,way,far) if not life.house.inside else []
	for k in range(3,11):
		var q=p+way*far*k/10.
		if life.house.inside:
			if life.house.hits_on(life.house.floor_,q,.02,true):on="wood"
		else:
			for o in solids:
				if q.distance_squared_to(Vector2(o.x,o.y))<o.z*o.z and not Flyover.misses(o,game.scene.levels,L.y(p)+game.walker.lift+1.,0.,game.walker.on_deck()):on=life.blast.made_of(o)
		if on!="":
			at=q
			break
	if on=="":return
	stop(.8)
	var kind=Bout.WAYS.get(blow.id,{}).get("kind","wood")
	life.blast.hit(on,Vector3(at.x,L.y(p)+game.walker.lift+1.15,at.y),way,.55 if kind in ["fist","point"] else .9)
	game.fx.play_sound({"wood":"land_wood","metal":"land_metal","stone":"land_metal" if kind in ["iron","blade"] else "land_stone"}.get(on,"land_soft"),.42 if kind!="fist" else .2,randf_range(.8,.95))
	life.blast.swing-=way*.35
	life.wild.din=maxf(life.wild.din,16.)

static func knock(kind:String)->String:return "blow_"+kind

func hit(z:Dictionary,w:Dictionary,share:float)->String:
	var harm=w.harm*share*strength()*(1.+.5*life.skills.share("fight"))*life.dice.randf_range(.75,1.25)
	var quiet=life.low and share>=1. and life.undead.unaware(z,life.here())
	# One on the ground cannot turn its head away; one that has not noticed even less.
	if z.mood in ["down","rise"]:harm*=1.7
	elif quiet:harm*=(4.6 if w.reach<1.2 else 2.9)+1.5*life.skills.share("sneak")
	elif z.heat<=0.:harm*=1.8
	var way:Vector2=(z.p-life.here()).normalized()
	var d=Bout.WAYS.get(blow.get("id",""),{"force":1.5,"kind":"point","hold":0.})
	var move=blow.get("move","")
	var kind="kick" if move=="kick" else d.kind
	var k=strength()*share
	# Where it drives him: on, and to the side the tool came round to.
	var side:Vector2=Bout.MOVES[move].side if move!="" else Vector2(0.,1.)
	var right=Vector2(-way.y,way.x)
	var drive=(way*maxf(.55,side.y)+right*side.x*.6).normalized()
	game.fx.play_sound(knock(kind),(.8 if share>=1. else .5),life.dice.randf_range(.94,1.06))
	var on=blow_on(z,w,move,way,side)
	var part:int=on[0]
	if on.size()>3 and not quiet:harm*=on[3]
	var raw=harm
	# Less of a difference than a bullet makes; one who strikes unseen strikes well.
	harm*=maxf(lerpf(1.,Parts.HARM[part],.6 if aim_!=Parts.ANY else EVEN),1. if quiet else 0.)
	told_part=[part,1.1]
	var at:Vector3=on[2]-Vector3(way.x,0.,way.y)*.05
	life.blast.spatter(at,drive,{"fist":.25,"kick":.12,"wood":.6,"iron":.8,"point":.8,"blade":1.}[kind]*clampf(k,.4,1.2))
	if share>=1.:
		life.blast.swing-=way*(.10+.16*d.force)*clampf(k,.5,1.2)
		life.blast.hum(8.+9.*d.force,.25+.16*d.force)
	life.wild.din=maxf(life.wild.din,3. if quiet else 14.)
	life.undead.throats.hush=maxf(life.undead.throats.hush,.09)
	var was=z.p
	var how=of(z).wound(z,harm,drive,w.push*k,{"force":(d.force+(1.6 if move=="kick" else 0.))*clampf(k,.35,1.3),"kind":kind,"side":side.x,"seen":way,"over":move in ["hew","hew_back","heave"],"at":Parts.ZONE[part],"half":Parts.HALF[part],"part":part,"raw":raw})
	life.deeds.struck(z,how,"hand",quiet)
	life.skills.practise("fight",.12)
	if quiet:
		life.skills.practise("sneak",.35)
		if how=="dead":life.say("Sessizce indirdin",3.)
	if how=="dead" and not z.has("folk"):fallen(was)
	return how

# Where he means to hit (life/parts.gd): the body, the head, the arms or the legs.
var aim_:=0
const AIM_WORDS:=["GÖVDE","BAŞ","KOLLAR","BACAKLAR"]
func next_aim():aim_=(aim_+1)%AIM_WORDS.size()
# What he last hit, for the picture beside the button: [part, seconds left].
var told_part:=[-1,0.]

# Which part a blow of his meets: it comes from where the arm brings it, over the shoulder, from the
# side or straight on, and at the height he means.
func blow_on(z:Dictionary,w:Dictionary,move:String,way:Vector2,side:Vector2)->Array:
	if not z.has("parts"):return [Parts.TRUNK if aim_!=Parts.HIGH else Parts.HEAD,0.,Vector3(z.p.x,z.y+1.3,z.p.y)]
	var u=life.undead
	var eye=Vector3(life.here().x,z.y+1.3,life.here().y)
	var on=u.mark_on(z,aim_,eye)
	var right=Vector2(-way.y,way.x)
	var low=z.mood in ["down","rise"] or z.low
	if aim_==Parts.ANY:
		on=Vector3(z.p.x,on.y,z.p.y)
		if not low:on.y=z.y+z.size*({"kick":.85,"hew":1.45,"hew_back":1.45,"heave":1.45,"thrust":1.22}.get(move,1.38 if move!="" else 1.2))
		# Slantwise, between the neck and the shoulder.
		if not low and move in ["hew","hew_back"]:on+=Vector3(right.x,0.,right.y)*side.x*.42
	# A hand is not a ruler.
	var loose=(.05 if aim_!=Parts.HIGH else .085)*(1.6-minf(1.,strength()))*life.person.k("aim")
	on+=Vector3(life.dice.randfn(0.,loose),life.dice.randfn(0.,loose*1.3),life.dice.randfn(0.,loose))
	var from=on-Vector3(way.x,0.,way.y)*.7
	if low or move in ["hew","hew_back","heave"] and aim_!=Parts.LEGS:
		from=on-Vector3(way.x,0.,way.y)*.3-Vector3(right.x,0.,right.y)*side.x*.4+Vector3(0.,.85,0.)
	elif not move in ["kick","thrust","stab",""]:
		from=on-Vector3(way.x,0.,way.y)*.25-Vector3(right.x,0.,right.y)*side.x*.8+Vector3(0.,.12,0.)
	var hit=u.touch(z,from,on+(on-from).normalized()*.35,.05)
	if not hit.is_empty():return hit+[1.]
	# Only grazed.
	hit=u.touch(z,from,on+(on-from).normalized()*.6,.3)
	return hit+[.45] if not hit.is_empty() else [Parts.TRUNK,0.,on,.45]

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
		var how=of(z).wound(z,hard*k*life.dice.randf_range(.8,1.3),(z.p-p).normalized(),0.)
		life.deeds.struck(z,how,"hand")
		if how=="dead" and not z.has("folk"):fallen(z.p)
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
		life.deeds.struck(z,"","hand")
		# The more of them, the less each one feels it.
		if life.dice.randf()<.42*k/sqrt(caught):of(z).topple(z,to.normalized())
		else:of(z).shove(z,to.normalized(),lerpf(1.6,3.2,k)/sqrt(caught))
	if caught>0:game.fx.play_sound("thud",.5)

# --- Guns -------------------------------------------------------------------------------

func loaded(id:String)->int:
	return life.find(id).get("load",0)

func rounds(id:String)->int:
	if life.creative.open_handed():return 99
	return Items.count(life.bag,GUN[id].ammo)

func fill(id:String):
	if filling>0.:return
	if rounds(id)==0:
		life.say(EMPTY[GUN[id].ammo])
		game.fx.play_sound("click",.4)
		return
	filling=GUN[id].fill/life.body.grip()
	whole=filling
	life.hunt.aiming=false
	life.say("Dolduruyorsun",2.)

# What the gun in hand can do with what is on it.
func stats(id:String)->Dictionary:
	var g=GUN[id].duplicate()
	var fit=life.find(id).get("fit",{})
	if fit.has("scope"):
		g.far+=20.
		g.spread*=.55
	if fit.has("choke"):
		g.far+=7.
		g.spread*=.6
	if fit.has("silencer"):
		g.loud*=.24
		g.harm*=.92
	return g

func far(id:String)->float:
	var fit=life.find(id).get("fit",{})
	return GUN[id].far+(20. if fit.has("scope") else 0.)+(7. if fit.has("choke") else 0.)

# Seconds more to find him in the glass.
func slow(id:String)->float:
	return 1.4 if GUN.has(id) and life.find(id).get("fit",{}).has("scope") else 1.

# A lamp under the barrel of the gun in hand.
func lamp()->bool:
	return GUN.has(life.hunt.arm) and life.find(life.hunt.arm).get("fit",{}).has("gunlamp")

func jam_chance(gun:Dictionary)->float:
	if GUN[gun.id].has("sure"):return 0.
	return .26*smoothstep(.4,1.,gun.get("dirt",0.))+(.05 if gun.get("left",1000)<Items.DEF[gun.id].uses*.2 else 0.)

# Metres he sees farther ahead through the glass.
var ahead:=0.
func look_ahead(dt:float)->Vector2:
	var on=life.hunt.aiming and GUN.has(life.hunt.arm) and life.find(life.hunt.arm).get("fit",{}).has("scope")
	ahead=move_toward(ahead,12.5 if on else 0.,dt*26.)
	return life.hunt.way*ahead+life.kit.lead(dt)+life.lasso.lead(dt)

func fire(way:Vector2,steady:float):
	var id=life.hunt.arm
	var g=stats(id)
	var gun=life.find(id)
	if gun.is_empty() or filling>0. or rest>0.:return
	if gun.has("jam"):
		gun.erase("jam")
		rest=1.4/life.body.grip()
		game.walker.motion.act("work",1.2)
		game.fx.play_sound("bolt",.5)
		life.say("Tutukluğu açtın",2.)
		return
	if gun.get("load",0)<=0:
		fill(id)
		return
	var odds=jam_chance(gun)
	if odds>0. and life.dice.randf()<odds:
		gun.jam=true
		rest=.5
		game.fx.play_sound("click",.5)
		life.say("Silah tutukluk yaptı! Bir daha bas, aç" if gun.get("dirt",0.)<.7 else "Kir içinde, tutukluk yaptı! Bir daha bas, aç",4.)
		return
	var many=mini(g.get("burst",1),gun.load)
	gun.load-=many
	gun.dirt=snappedf(minf(1.,gun.get("dirt",0.)+g.soot*(1.6 if life.body.wetness()>.4 else 1.)),.001)
	var quiet=gun.get("fit",{}).has("silencer")
	if quiet:
		gun.fit.silencer-=1
		if gun.fit.silencer<=0:
			gun.fit.erase("silencer")
			life.say("Susturucu dağıldı",5.)
	life.hunt.dull(id,many)
	rest=g.rest
	life.blast.fire(id,way,quiet,many)
	var p=life.here()
	life.sound(p,g.loud)
	for k in many:
		if quiet:game.fx.layer("report_soft",.8,g.get("pitch",1.)*(1.+.02*k),.085*k)
		else:game.fx.layer(life.blast.voice(id),.95 if k==0 else .85,1.+.02*k,.085*k)
	if not quiet:game.fx.layer(life.blast.echo(p),(life.blast.GUN[id].light[0]*.055+.07)*(1.7 if life.house.inside else 1.),1.,.02+.085*(many-1))
	if g.has("bolt"):bolt=.42
	game.walker.motion.act("shoot",.3+life.blast.GUN[id].push*2.)
	var spread=life.person.k("aim")*(g.spread+.07*(1.-steady)+.05*(1.-life.body.grip())+.05*life.body.shiver+.06*life.mind.panic+(.05 if game.walker.going>.5 else 0.)+(.04 if life.mind.in_the_dark() else 0.))
	var base=life.dice.randfn(0.,spread*(1. if g.shots==1 else .5))
	var up=life.dice.randfn(0.,spread*(.4 if g.shots==1 else .2))
	var line=line_up(p,way,g.far)
	var kinds={}
	# The last one he has for any gun.
	final=gun.load<=0 and not arms().any(func(a):return GUN.has(a) and (life.find(a).get("load",0)>0 or rounds(a)>0))
	for k in g.shots*many:
		var aim=line[0].rotated(base+(0. if g.shots*many==1 else life.dice.randfn(0.,g.spread)))
		trace(p,aim,g,kinds,line[1]+up+(0. if g.shots*many==1 else life.dice.randfn(0.,g.spread*.4)))
	if gun.get("load",0)<=0 and rounds(id)>0:fill(id)

# Which way and how steeply the barrel points: at the part he means, of the one before it.
func line_up(p:Vector2,way:Vector2,far:float)->Array:
	var high:float=L.y(p)+game.walker.lift+1.35
	var z=before(p,way,far,.2)
	if z!=null:
		var at=life.undead.mark_on(z,aim_,Vector3(p.x,high,p.y)) if z.has("parts") else Vector3(z.p.x,z.y+[1.25,1.66,1.1,.5][aim_]*z.size,z.p.y)
		var to=Vector2(at.x,at.z)-p
		var d=maxf(.6,to.length())
		# He follows with the barrel as far as a body is wide.
		return [way.rotated(clampf(way.angle_to(to),-.36/d,.36/d)),(at.y-high)/d]
	var a=life.wild.quarry(p,way,far)
	return [way,0. if a==null else (a.y+.6-high)/maxf(.6,a.p.distance_to(p))]

# Along the line until something stops it.
func trace(p:Vector2,aim:Vector2,g:Dictionary,told:Dictionary,slope:float):
	var solids=life.hunt.in_way(p,aim,g.far) if not life.house.inside else []
	var high:float=L.y(p)+game.walker.lift+1.35
	var deck:bool=game.walker.on_deck()
	var from=Vector3(p.x+aim.x*.3,high,p.y+aim.y*.3)
	var through=null
	var force=1.
	for k in ceili(g.far):
		var to=from+Vector3(aim.x,slope,aim.y)
		var z=met(from,to)
		if not z.is_empty() and through!=null and is_same(z[0],through):z=[]
		if not z.is_empty() and z[0].floor==(life.house.floor_ if life.house.inside else -1):
			var harm=g.harm*force*life.dice.randf_range(.8,1.3)*(1.-.4*k/g.far)
			var part:int=z[3]
			var raw=harm
			# Through an arm that is held before the body it goes on into what is behind.
			if part>=Parts.ARM_L and part<=Parts.HAND_R and aim_!=Parts.ARMS and z[0].has("parts"):
				var on=life.undead.touch(z[0],z[4]+Vector3(aim.x,slope,aim.y).normalized()*.14,z[4]+Vector3(aim.x,slope,aim.y).normalized()*1.1,0.)
				if not on.is_empty() and on[0]<=Parts.TRUNK:
					life.undead.hurt_part(z[0],aim,{"part":part,"raw":raw*.4,"kind":"shot","close":g.shots>1 and k<4})
					part=on[0]
					harm*=.9
			harm*=Parts.HARM[part] if aim_!=Parts.ANY else lerpf(1.2,Parts.HARM[part],.4)
			told_part=[part,1.1]
			var after_him=z[0].heat>0.
			var how=of(z[0]).wound(z[0],harm,aim,.35,{"kind":"shot","at":Parts.ZONE[part],"half":Parts.HALF[part],"part":part,"raw":raw,"close":g.shots>1 and k<4,"force":1.+1.6*minf(1.,g.harm*force),"side":0.,"seen":aim})
			life.deeds.struck(z[0],how,"gun")
			if how=="dead" and not z[0].has("folk"):
				fallen(z[0].p)
				if final and after_him:life.deeds.last_round(z[0],p)
			life.blast.hit("flesh",z[4],aim,force)
			if not g.has("pierce") or through!=null:return
			through=z[0]
			force=g.pierce
			from=to
			continue
		var hit=life.wild.met(from,to)
		if not hit.is_empty():
			var how=life.wild.wound(hit[0],hit[1],g.harm*force,hit[2])
			if not told.has(how):life.say({"dead":"Vurdun, yere yığıldı","deadly":"Tam isabet, uzağa gidemez","hit":"Yaralandı, kan izini takip et"}[how],5.)
			told[how]=true
			return
		var q=Vector2(to.x,to.z)
		if life.house.inside:
			if life.house.hits_on(life.house.floor_,q,.02,true):
				life.blast.hit("wood",from,aim,.6 if g.shots>1 else 1.)
				return
		else:
			if to.y<Flyover.y(q,to.y+.4):
				life.blast.hit(life.blast.ground(q),to,aim,.6 if g.shots>1 else 1.)
				return
			for o in solids:
				if q.distance_squared_to(Vector2(o.x,o.y))<o.z*o.z and not Flyover.misses(o,game.scene.levels,to.y,0.,deck):
					life.blast.hit(life.blast.made_of(o),from,aim,.6 if g.shots>1 else 1.)
					return
		from=to

# --- What goes on a gun, and its care ---------------------------------------------------

# The gun this part would go on: the one in hand first.
func home_of(part:String)->Dictionary:
	for id in [life.hunt.arm]+FIT[part]:
		if not id in FIT[part]:continue
		for i in life.bag:
			if i.id==id and not i.get("fit",{}).has(part):return i
	return {}

func attach(part:Dictionary):
	var gun=home_of(part.id)
	if gun.is_empty():return
	if not gun.has("fit"):gun.fit={}
	gun.fit[part.id]=part.get("left",1)
	life.remove(part)
	game.fx.play_sound("click",.35,1.3)
	life.say("%s takıldı: %s"%[Items.DEF[part.id].name,Items.DEF[gun.id].name.to_lower()],4.)

func detach(gun:Dictionary):
	for id in gun.get("fit",{}):
		life.leave_or_gain(Items.make(id,1,{"left":gun.fit[id]} if Items.DEF[id].has("uses") else {}))
	gun.erase("fit")
	game.fx.play_sound("click",.35,1.1)

# A rag and oil; tallow does when there is none.
func can_clean(gun:Dictionary)->bool:
	return gun.get("dirt",0.)>.08 and life.has("rag") and (life.has("gun_oil") or life.has("fat"))

func clean(gun:Dictionary):
	if not can_clean(gun):return
	var oil=life.has("gun_oil")
	Items.take(life.bag,"rag")
	if oil:life.use_up(life.find("gun_oil"))
	else:Items.take(life.bag,"fat")
	gun.dirt=.02 if oil else .2*gun.dirt+.06
	gun.erase("jam")
	life.skills.practise("fight",.15)
	life.say("%s tertemiz"%Items.DEF[gun.id].name if oil else "İç yağıyla silindi, idare eder",4.)

func can_saw(gun:Dictionary)->bool:
	return gun.id=="shotgun" and life.works.power("saw")>0.

func saw_off(gun:Dictionary):
	if not can_saw(gun):return
	if gun.has("fit"):
		for id in ["choke","strap"]:
			if gun.fit.erase(id):life.leave_or_gain(Items.make(id))
		if gun.fit.is_empty():gun.erase("fit")
	gun.id="sawn"
	life.works.wear_out("saw",6)
	if life.hunt.arm=="shotgun" and not life.has("shotgun"):life.hunt.arm="sawn"
	life.say("Namlu kısaldı: hafif, yakında ezici, uzağa yaramaz",6.)

# --- What they do to him ----------------------------------------------------------------

func covered(place:String)->float:
	var open=1.
	for slot in WORN[place]:
		var w=life.body.worn.get(slot)
		if w==null:continue
		var k=Items.DEF[w.id].get("guard",COVER.get(Items.DEF[w.id].cut,.12))*Items.whole(w)
		if Items.DEF[w.id].cut in ["vest","plate"] and place!="chest":k=0.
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
	if life.undead.list.has(z):life.undead.throats.cry(z,"bite")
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
	# Those that run throw their whole weight at him.
	var part=place.split("_")
	game.walker.motion.struck(z.p,({"scratch":.28,"cut":.42,"bite":.6}[kind]+(.25 if z.kind==life.undead.RUNNER else 0.)),"claw" if kind!="bite" else "bite",part[0],0. if part.size()<2 else (1. if part[1]=="l" else -1.))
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
	told_part[1]=maxf(0.,told_part[1]-dt)
	rest=maxf(0.,rest-dt)
	if not boom.is_empty():
		boom[1]-=dt*2.6
		if boom[1]<=0.:boom=[]
	if bolt>0.:
		bolt-=dt
		if bolt<=0.:
			game.fx.play_sound("bolt",.42)
			life.blast.rack("rifle")
	if filling>0.:
		filling-=dt
		if life.hunt.arm=="" or not GUN.has(life.hunt.arm):filling=0.
		elif filling<=0.:
			var id=life.hunt.arm
			var gun=life.find(id)
			var n=mini(GUN[id].holds-gun.get("load",0),rounds(id))
			if n>0 and (life.creative.open_handed() or Items.take(life.bag,GUN[id].ammo,n)):gun.load=gun.get("load",0)+n
	var m=game.walker.motion
	m.filled=1.-filling/whole if filling>0. else -1.
	if filling>0.:
		m.fill_way=life.blast.GUN[life.hunt.arm].gone
		life.blast.loading(life.hunt.arm,m.filled)
	else:life.blast.was_loading=0.
	if not blow.is_empty():
		since=0.
		var lands=Bout.at(blow.move) if blow.has("move") else .6
		if blow.get("stop",0.)>0.:blow.stop-=dt
		else:blow.t+=dt/blow.secs
		game.walker.motion.stroke=minf(.999,blow.t)
		if blow.has("move") and not blow.done and blow.t>lands*.62:
			if not blow.heard and blow.t>lands*.78:
				blow.heard=true
				var heavy=Bout.WAYS[blow.id].force+(1. if blow.move=="kick" else 0.)
				game.fx.play_sound("swing0" if heavy<1.5 else ("swing1" if heavy<2.15 else "swing2"),.34 if blow.id!="fist" else .22,randf_range(.94,1.07))
			# A step into it, as far as the arm would fall short.
			var z=blow.to
			if z!=null and z.floor==(life.house.floor_ if life.house.inside else -1):
				var off:Vector2=z.p-life.here()
				var near=(.62 if blow.id=="fist" else .82)+Bout.WAYS[blow.id].far*.72+(.25 if blow.move=="kick" else 0.)
				if off.length()>near and off.length()<near+.9:game.walker.move(off.normalized()*minf(off.length()-near,dt*2.6))
				# Too close for a full swing: half a step back.
				elif Bout.WAYS[blow.id].has("left") and off.length()<near-.12 and off.length()>.05:game.walker.move(-off.normalized()*minf(near-.12-off.length(),dt*1.3))
				m.room=clampf((off.length()-Bout.WAYS[blow.id].far*.72-.5)/.3,.45,1.)
		if not blow.done and blow.t>=lands:
			blow.done=true
			land()
		if blow.t>=1. or life.over!="":blow={}
	elif held and (life.hunt.ready() or bare()):strike()
	else:since+=dt
	if life.undead.holding>0 and (not life.doing.is_empty() or life.resting):life.stop()

# How much of his pace is left: struck, held, dragged.
func freedom()->float:
	var k=1. if blow.is_empty() else .5
	return k*[1.,.42,.22][mini(2,life.undead.holding)]
