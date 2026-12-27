extends RefCounted
# What of the instruments is on the screen: what the player chose on the page
# GÖSTERGELER, and what matters just now. Drawing and touch are in drive/touch.gd.
const CHOICES:=[
	["size","BOYUT",["KÜÇÜK","ORTA","BÜYÜK"],1],
	["clear","SAYDAMLIK",["AZ","ORTA","ÇOK"],0],
	["map","HARİTA",["KAPALI","KÜÇÜK","BÜYÜK"],1],
	["clock","SAAT VE HAVA",["GEREKİNCE","HEP"],1],
	["speed","HIZ",["KAPALI","GİDERKEN","HEP"],1],
	["car","YAKIT, AKÜ, ISI, HASAR",["GEREKİNCE","HEP"],0],
	["ear","DUYULMA MESAFESİ",["KAPALI","GEREKİNCE"],1],
	["signal","SİNYAL DÜĞMELERİ",["KAPALI","AÇIK"],1],
	["names","DÜĞME YAZILARI",["KAPALI","BAŞTA","HEP"],1]]
const SCALE:=[.85,1.,1.15]
const FAINT:=[1.,.78,.56]
# Room for the notch and the round corners, px on either side.
const EDGE:=59.
var set_:={}
var hud
var game
var clock:=0.
# Until when something stays in view: {"tray","fuel","damage","place","tip","names","speed"}.
var until:={}
var place:=""
var tip:=""
var was:={}
var looked:=0.
var warned:=0.

func setup(to):
	hud=to
	game=to.game
	defaults()

func defaults():
	for c in CHOICES:set_[c[0]]=c[3]

func read(config:ConfigFile):
	for c in CHOICES:
		var v=config.get_value("hud",c[0],c[3])
		if v is int and v>=0 and v<c[2].size():set_[c[0]]=v

func write(config:ConfigFile):
	for c in CHOICES:config.set_value("hud",c[0],set_[c[0]])

func stir(what:String,secs:float):
	until[what]=maxf(until.get(what,0.),clock+secs)

func stirred(what:String)->bool:
	return until.get(what,0.)>clock

func tray()->bool:return stirred("tray")

# Begins to drive or to walk: what a newcomer wants to know shows for a while.
func enter():
	place=""
	stir("fuel",7.)
	stir("speed",4.)

func tick(dt:float):
	if game.paused:return
	clock+=dt
	if was.get("mode","")!=hud.mode:
		was.mode=hud.mode
		enter()
	if clock<looked:return
	looked=clock+.4
	# The name of a place, once on entering it.
	var now=game.L.region(game.here())
	if now!=place:
		place=now
		stir("place",5.)
	var c=game.climate
	if (c.omen>.12 or c.severe>.3) and clock>warned:
		warned=clock+40.
		stir("warning",6.)
	var hour=floori(c.time*24.)
	if was.get("hour",hour)!=hour:stir("clock",6.)
	was.hour=hour
	if not game.walker.active:
		var hurt=snappedf(game.sim.damage,.01)
		if hurt>was.get("hurt",hurt)+.005:stir("damage",7.)
		was.hurt=hurt
		if game.sim.v.length()>.6:stir("speed",4.)

# --- What shows -------------------------------------------------------------------------

func scale()->float:return SCALE[set_.size]
func strength()->float:return FAINT[set_.clear]
func radius()->float:return [0.,36.,46.][set_.map]
func dark()->bool:return game.lights.dark>.25
func storm()->bool:return game.climate.omen>.12 or game.climate.severe>.3

func time()->bool:
	return set_.clock==1 or tray() or storm() or stirred("clock") or stirred("place")

func speed()->bool:
	return set_.speed==2 or set_.speed==1 and stirred("speed")

func signals()->bool:return set_.signal==1 or tray() or game.lights.blinkers.on()

func names()->bool:
	return set_.names==2 or set_.names==1 and (clock<100. or tray() or game.life.on and game.life.lesson.at>=0)

# The line of what to do next: new for a while, then it steps back.
func advice(text:String,urgent:bool)->bool:
	var bare=""
	for ch in text:
		if not ch in "0123456789-":bare+=ch
	if bare!=tip:
		tip=bare
		until.tip=clock+10.
	return urgent or tray() or stirred("tip")

# The switches beside the clock, from left to right. The last one opens the others.
func row(mode:String)->Array:
	var out=[]
	var more=tray()
	var life=game.life
	if game.once.on:return ["torch"] if dark() else []
	if mode=="drive":
		var l=game.lights
		if more or l.state>0 or dark() or game.sim.lamps.min()<.75 and stirred("damage"):out.append("lights")
		if hud.has_fog() and (more or l.fog or storm() and dark()):out.append("fog")
		if more:out.append("view")
	else:
		if game.has_lamp() and (more or game.lights.torch or dark()):out.append("torch")
		if life.on and (life.flare>0. or (more or dark()) and life.works.LIGHTS.keys().any(func(id):return life.has(id))):out.append("flame")
		if life.kit.goggles():out.append("goggles")
		if life.on and life.has("binoculars") and (more or life.kit.gazing):out.append("glass")
	if set_.map==0 and more:out.append("map")
	if life.creative.on:out.append("wand")
	out.append("more")
	return out

# What the car wants him to know: [name, share, colour, alarm].
func vitals()->Array:
	var out=[]
	var sim=game.sim
	var all=set_.car==1 or tray()
	var c=game.life.cars.driving if game.life.on else null
	if c!=null:
		var fuel=c.fuel/game.life.cars.Makes.of(c).fuel
		var charge=0. if c.battery==null else c.battery.charge
		var fresh=stirred("fuel")
		if all or fresh or fuel<.18:out.append(["YAKIT",fuel,hud.GOLD,fuel<.1])
		if all or fresh or charge<.25:out.append(["AKÜ",charge,hud.TEAL,charge<.2])
		if all or c.heat>98.:out.append(["ISI",clampf((c.heat-40.)/80.,0.,1.),Color("e8743a") if c.heat>108. else Color("6fb7c9"),c.heat>112.])
	if sim.damage>.005 and (all or stirred("damage") or sim.damage>.6):
		out.append(["HASAR",sim.damage,hud.RED if sim.damage>.6 else (Color("e9a13b") if sim.damage>.25 else hud.TEAL),false])
	return out

# --- The page ---------------------------------------------------------------------------

# How far the lines stand apart: closer where the largest size leaves less height. Drawn larger
# there, so a finger finds as much as before.
func line()->float:return minf(37.,floorf((hud.size.y-70.)/CHOICES.size()))
func page()->Rect2:
	var tall=CHOICES.size()*line()+58.
	return Rect2(hud.size.x*.5-215.,maxf(6.,(hud.size.y-tall)*.5),430.,tall)

func choice(i:int,k:int)->Rect2:
	var p=page()
	var n=CHOICES[i][2].size()
	var w=222./n
	return Rect2(p.end.x-234.+k*w,p.position.y+48.+i*line(),w,line()-6.)

func done()->Rect2:
	var p=page()
	return Rect2(p.end.x-102.,p.position.y+9.,90.,31.)

func anew()->Rect2:
	var p=page()
	return Rect2(p.end.x-214.,p.position.y+9.,104.,31.)

func touch(p:Vector2):
	if done().grow(5).has_point(p):
		hud.action.emit("tuned")
		return
	if anew().grow(4).has_point(p):defaults()
	else:
		for i in CHOICES.size():
			for k in CHOICES[i][2].size():
				if choice(i,k).grow_individual(0.,3.,0.,3.).has_point(p):set_[CHOICES[i][0]]=k
	hud.lay_out()
	hud.queue_redraw()

func draw():
	var p=page()
	hud.frame(p,Color(.03,.085,.115,.93),hud.RIM,16)
	hud.label(p.position+Vector2(18,31),"GÖSTERGELER",16,hud.GOLD)
	hud.frame(done(),Color(hud.GOLD,.96),hud.RIM,12)
	hud.label(done().get_center()+Vector2(0,5),"TAMAM",13,hud.INK,true)
	hud.frame(anew(),Color(1.,1.,1.,.07),hud.RIM,12)
	hud.label(anew().get_center()+Vector2(0,4),"VARSAYILAN",11,hud.WHITE,true)
	for i in CHOICES.size():
		var c=CHOICES[i]
		hud.label(Vector2(p.position.x+18,p.position.y+68.-(37.-line())*.5+i*line()),c[1],hud.fit(c[1],12,166),hud.WHITE)
		hud.frame(Rect2(choice(i,0).position,Vector2(222.,line()-6.)),Color(1.,1.,1.,.06),hud.RIM,10)
		for k in c[2].size():
			var r=choice(i,k)
			var on=set_[c[0]]==k
			if on:hud.box(r.grow(-2.),Color(hud.TEAL,.92),9)
			hud.label(r.get_center()+Vector2(0,4),c[2][k],hud.fit(c[2][k],11,r.size.x-8.),hud.INK if on else hud.DIM,true)
