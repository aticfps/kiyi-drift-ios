extends RefCounted
# What an army left that is more than cloth and steel: glasses that see in the dark, glasses
# that see warmth, the mask and its filter, binoculars, the grenade; and the stale air of a
# base that nobody has opened for a year.
const L=preload("res://world/land.gd")
const Flyover=preload("res://world/flyover.gd")
const Items=preload("res://life/items.gd")
const Plans=preload("res://world/plans.gd")
enum {PLAIN,NIGHT,WARM}
const GOGGLES:={"nvg":NIGHT,"heatgog":WARM}
# Hours one charge lasts, and a filter in air nobody should breathe.
const HOURS:={"nvg":9.,"heatgog":5.}
const FILTER:=4.
# Everything that a cable or a dynamo fills.
const CHARGED:=["radio","field_radio","nvg","heatgog"]
# Metres he sees farther through binoculars.
const FAR:=30.
# Hours until an opened base can be breathed in, upstairs and below.
const AIRING:=[1.,3.]
const BLAST:=7.5

var life
var game
# Whether the goggles he wears are switched on.
var lit:=false
var gazing:=false
var gaze:=0.
var seen:={}
var heard:=""
var look:=0.
# House -> day its door was opened.
var aired:={}
# 0 outside, 1 in rooms no daylight reaches.
var under:=0.
var foul:=0.
var warned:=0.
# Seconds until the old steel is heard again.
var groan:=9.

func setup(to):
	life=to
	game=to.game

func clear():
	lit=false
	gazing=false
	gaze=0.
	seen={}
	heard=""
	aired={}
	under=0.
	foul=0.
	warned=0.

func pack()->Dictionary:
	return {"lit":lit,"aired":aired}
func unpack(from:Dictionary):
	clear()
	lit=from.get("lit",false)
	aired=from.get("aired",{})

func worn()->Dictionary:
	return life.body.worn.get("face",{})

# --- Goggles ----------------------------------------------------------------------------

func goggles()->bool:
	return life.on and GOGGLES.has(worn().get("id",""))

# How the world is seen just now.
func sight()->int:
	if not lit or not goggles() or life.over!="" or life.body.asleep:return PLAIN
	return GOGGLES[worn().id] if worn().get("charge",0.)>0. else PLAIN

func toggle():
	if not goggles():return
	if not lit and worn().get("charge",0.)<=0.:
		life.say("%s çalışmıyor: şarjı bitmiş"%Items.DEF[worn().id].name)
		game.fx.play_sound("click",.3)
		return
	lit=not lit
	game.fx.play_sound("click",.4,1.5)

# --- Binoculars -------------------------------------------------------------------------

func can_gaze()->bool:
	return life.on and life.has("binoculars") and life.home.is_empty() and not life.house.inside and not life.swimming and life.over=="" and not life.body.asleep and not life.driving()

func raise():
	if gazing:
		gazing=false
		return
	if not can_gaze():return
	life.stop()
	life.hunt.aiming=false
	gazing=true
	look=0.
	life.say("Çubukla yönünü çevir",3.)

# Where the picture moves to.
func lead(dt:float)->Vector2:
	gaze=move_toward(gaze,1. if gazing else 0.,dt*2.2)
	return game.walker.hero.aim.normalized()*FAR*smoothstep(0.,1.,gaze) if gaze>0. else Vector2.ZERO

# What there is before the glasses, in words.
func behold()->String:
	var p=life.here()
	var at=p+game.walker.hero.aim.normalized()*FAR
	var n={}
	for z in life.undead.list:
		if z.floor<0 and z.p.distance_to(at)<20.:n["zombi"]=n.get("zombi",0)+1
	for z in life.folk.list:
		if z.p.distance_to(at)<20.:n["insan"]=n.get("insan",0)+1
	for h in life.wild.herds.values():
		for a in h.list:
			if a.p.distance_to(at)<20.:
				var name=life.wild.Beasts.WHAT[a.kind].name.to_lower()
				n[name]=n.get(name,0)+1
	var out=[]
	for k in n:out.append("%d %s"%[n[k],k])
	# The larger things on the horizon.
	var best=null
	for s in L.Landmark.near(Rect2(p,Vector2.ZERO).grow(620.)):
		var to=s.p-p
		if to.length()<620. and to.length()>30. and absf(game.walker.hero.aim.angle_to(to))<.4 and (best==null or to.length()<best.p.distance_to(p)):best=s
	if best!=null:out.append("%s, %d m"%[L.Landmark.called(best),int(best.p.distance_to(p)/10.)*10])
	return " · ".join(out) if not out.is_empty() else "Hareket yok"

# --- Bad air ----------------------------------------------------------------------------

func buried()->bool:
	return life.on and life.house.inside and life.house.s.get("kind","") in Plans.BURIED

# How bad the air is in the room he is in, 0..1. Not every base was shut that tightly.
func air()->float:
	if not buried() or life.house.s.kind!="vault":return 0.
	var key=life.house.key_of(life.house.s)
	if not aired.has(key):aired[key]=snappedf(life.time,.001)
	if hash([key,L.SEED])%100<30:return 0.
	var f=clampi(life.house.floor_,0,1)
	var hours=(life.time-aired[key])*24.
	return [.45,1.][f]*(1.-smoothstep(AIRING[f]*.4,AIRING[f],hours))

func masked()->bool:
	return worn().get("id","")=="gasmask" and worn().get("filter",0.)>0.

func suffer(dt:float):
	foul=air()
	if foul<.06 or life.creative.god():return
	if masked():
		if not life.creative.open_handed():
			var w=worn()
			w.filter=maxf(0.,w.filter-dt*life.haste/life.HOUR*foul/FILTER)
			if w.filter<=0.:life.say("Maskenin filtresi doldu! Değiştir ya da çık",8.)
		return
	life.body.breath=maxf(0.,life.body.breath-dt*.09*foul)
	life.body.health-=dt*.0085*foul
	warned-=dt
	if warned<=0.:
		warned=7.
		game.fx.play_sound("cough",.6)
		life.say("Hava zehirli! Çık, kapı açık kalsın; ya da gaz maskesi tak",6.)
	if life.body.health<=.02:life.die("Zehirli hava")

# --- In the bag -------------------------------------------------------------------------

func uses(i:Dictionary)->Array:
	match i.id:
		"binoculars":return [["BAK","kit","gaze"]] if can_gaze() else []
		"filter":return [["MASKEYE TAK","kit","filter"]] if not mask().is_empty() else []
		"gasmask":return [["FİLTRE TAK","kit","filter"]] if life.has("filter") else []
		"medkit":return [["YARAYA BAK","kit","heal"]] if life.body.needy("wrap")>=0 or life.body.needy("clean")>=0 or life.body.pain()>.1 else []
	if i.id in CHARGED and life.has("batteries") and i.get("charge",0.)<.9:return [["PİL TAK","kit",i]]
	return []

func mask()->Dictionary:
	return worn() if worn().get("id","")=="gasmask" else life.find("gasmask")

func act(what):
	if what is Dictionary:
		if Items.take(life.bag,"batteries"):
			what.charge=1.
			life.say("%s: yeni pil takıldı"%Items.DEF[what.id].name)
			game.fx.play_sound("click",.3,1.3)
		return
	match what:
		"gaze":raise()
		"filter":
			var m=mask()
			if not m.is_empty() and Items.take(life.bag,"filter"):
				m.filter=1.
				life.say("Yeni filtre takıldı")
				game.fx.play_sound("click",.35,.8)
		"heal":
			var kit=life.find("medkit")
			if kit.is_empty():return
			var k=life.body.needy("clean")
			if k<0:k=life.body.needy("wrap")
			if k>=0:
				life.body.disinfect(k)
				life.body.wrap(k)
			life.body.dose("painkiller")
			life.use_up(kit)
			life.skills.practise("care",.3)
			life.say("Yara temizlendi, sarıldı, ağrın dindi" if k>=0 else "Ağrın dindi",5.)

# --- Cover ------------------------------------------------------------------------------

# How much less he is seen: every piece of the army's cloth helps, standing still most.
func camouflage()->float:
	if life.house.inside or life.driving():return 1.
	var n=0
	for w in life.body.worn.values():
		if Items.DEF[w.id].has("camo"):n+=1
	return 1.-.065*n*(1.4 if game.walker.going<.15 else 1.)

# What a bullet does through what he wears there, 1 all of it. The plate cracks.
func stopped(place:String)->float:
	var open=1.
	for slot in life.fight.WORN[place]:
		var w=life.body.worn.get(slot)
		if w==null or not Items.DEF[w.id].has("plate"):continue
		open*=1.-Items.DEF[w.id].plate*Items.whole(w)
		w.hole=snappedf(minf(1.,w.get("hole",0.)+.16),.001)
		game.fx.play_sound("dent",.5,1.4)
	return open

# --- The grenade ------------------------------------------------------------------------

func blast(at:Vector2,high:float):
	game.fx.play_sound("report_b",1.,.42)
	game.fx.layer("distant",.9,.7,.06)
	game.fx.layer("crush",.45,.6,.1)
	game.fx.play_sound("shards",.4,.7)
	life.sound(at,950.)
	life.fight.boom=[Vector3(at.x,high+1.,at.y),1.]
	var me=life.here()
	var hit=func(d:float)->float:return 2.6*pow(maxf(0.,1.-d/BLAST),1.3)
	for z in life.undead.list.duplicate():
		var d=z.p.distance_to(at)
		if d>=BLAST or absf(z.y-high)>3.5:continue
		var k=hit.call(d)*(1. if z.floor<0 else .25)
		var how=life.undead.wound(z,k,(z.p-at).normalized(),k,{"kind":"blast","force":3.2*k,"side":0.,"seen":(z.p-at).normalized()})
		life.deeds.struck(z,how,"blast")
		if how=="dead":life.fight.fallen(z.p)
	for z in life.folk.list.duplicate():
		var d=z.p.distance_to(at)
		if d<BLAST and absf(z.y-high)<3.5:life.folk.wound(z,hit.call(d),(z.p-at).normalized(),.8)
	for h in life.wild.herds.values():
		for a in h.list.duplicate():
			if a.p.distance_to(at)<BLAST:life.wild.wound(h,a,hit.call(a.p.distance_to(at)),.2,a.p-at)
	# Fences, bins and glass around it.
	var broken=0
	for o in game.scene.solids_near(at,BLAST*.62):
		if broken>=6 or not game.scene.breakage.frail.has(o) or game.scene.breakage.frail[o][2] in ["tree","pole","pile"]:continue
		var to=Vector2(o.x,o.y)-at
		if to.length()-o.z>BLAST*.55:continue
		if game.scene.breakage.strike(o,to.normalized() if to.length()>.05 else Vector2.UP,14.*(1.-to.length()/BLAST))!="":broken+=1
	for k in 26:
		var a=randf()*TAU
		var v=Vector3(cos(a),0,sin(a))*randf_range(1.,8.)+Vector3.UP*randf_range(1.5,7.)
		game.dust.puff(Vector3(at.x,high+.2,at.y),v,randf_range(.7,1.9),randf_range(.3,.95),.85)
	var d=me.distance_to(at)
	if d<BLAST and not life.creative.god() and life.home.is_empty() and not life.house.inside:
		var k=1.-d/BLAST
		var place=["chest","leg_l","leg_r","arm_l"][life.dice.randi()%4]
		var soft=stopped(place)*(1.-.5*life.fight.covered(place))
		life.stop()
		life.body.hurt(place,"deep" if k>.35 else "cut",.35*k+.15)
		life.body.health-=1.1*k*k*soft+.05
		life.mind.panic=minf(1.,life.mind.panic+.5*k)
		life.say("Patlama seni de vurdu!",5.)
		if life.body.health<=.02:life.die("El bombası")
	life.blaze.ignite(at)

# --- Every physics step -----------------------------------------------------------------

func step(dt:float):
	if buried() and not life.depths.below:
		groan-=dt
		if groan<=0.:
			groan=randf_range(11.,34.)
			var what=[["panel",.09,.34],["wood",.13,.42],["buckling",.06,.4],["click",.12,.45],["dent",.07,.5]].pick_random()
			game.fx.play_sound(what[0],what[1],what[2]*randf_range(.85,1.15))
	if gazing and not can_gaze():gazing=false
	suffer(dt)
	if lit and goggles():
		var w=worn()
		if not life.creative.open_handed():w.charge=maxf(0.,w.get("charge",0.)-dt*life.haste/life.HOUR/HOURS[w.id])
		if w.get("charge",0.)<=0.:
			lit=false
			life.say("%s söndü: şarjı bitti"%Items.DEF[w.id].name,6.)
			game.fx.play_sound("click",.4,.8)
	elif lit:lit=false
	if gazing:
		look-=dt
		if look<=0.:
			look=.5
			heard=behold()

# Eyes get used to it: the light of day goes and comes back within a second.
func shade(dt:float)->float:
	under=move_toward(under,1. if buried() and not life.depths.below else 0.,dt*1.4)
	return under
