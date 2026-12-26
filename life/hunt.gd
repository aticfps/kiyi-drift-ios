extends Node3D
# Weapons and traps: the bow and the spear in hand, what flies and where it sticks, snares
# for rabbits and baskets for fish, and cutting up what was taken.
const L=preload("res://world/land.gd")
const Flyover=preload("res://world/flyover.gd")
const Items=preload("res://life/items.gd")
const Beasts=preload("res://life/beasts.gd")
const Batch=preload("res://world/batch.gd")
const Fight=preload("res://life/fight.gd")
const Parts=preload("res://life/parts.gd")
# speed: m/s at full draw. draw: seconds to get there. far: metres it is any use.
const ARMS:={"bow":{"speed":38.,"draw":1.1,"harm":.95,"far":32.},"spear":{"speed":15.,"draw":.7,"harm":1.35,"far":13.},"sling":{"speed":30.,"draw":.8,"harm":.42,"far":24.},"lasso":{"draw":1.45,"far":8.6},"molotov":{"speed":12.,"draw":.6,"harm":.2,"far":13.},"pistol":{"draw":.7,"far":30.},"shotgun":{"draw":.8,"far":22.},"revolver":{"draw":.8,"far":26.},"sawn":{"draw":.6,"far":11.},"rifle":{"draw":1.15,"far":42.},"carbine":{"draw":.85,"far":38.},"smg":{"draw":.6,"far":24.},"grenade":{"speed":13.,"draw":.6,"harm":.05,"far":17.}}
const AMMO:=["iron_arrow","fletched","arrow"]
# What flies from each.
const SHOT:={"bow":"arrow","spear":"spear","sling":"stone","molotov":"molotov","grenade":"grenade"}
# Seconds from the ring to the bang.
const FUSE:=3.4
const MANY:=40
const SNARE:=.85

var life
var game
# "bow" or "spear" while it is in hand.
var arm:=""
# While the finger holds the button: how long, and the way it points.
var aiming:=false
var pull:=0.
# Seconds a gun stays up, and then half up, after he last aimed (life/motion.gd).
var poised:=0.
var way:=Vector2.UP
# {"p","v","id","harm","item","age"}
var flying=[]
# Sticking in the ground: {"p","y","yaw","id","item"}
var stuck=[]
# {"p","kind": "snare" or "basket","day","caught": null or row,"tried"}
var traps=[]
var sheets={}
var jab:=0.
var checked:=0.

func setup(to):
	life=to
	game=to.game
	for id in KINDS:sheets[id]=life.wild.sheet(model(id).mesh(),game.scene.mat,not id in ["arrow","stone"],MANY)
	# They belong here, not to the herds.
	for m in life.wild.get_children().slice(-KINDS.size()):m.reparent(self,false)

const KINDS:=["arrow","spear","snare","basket","stone","alarm","molotov","lure","sensor","grenade"]
# Those that wait for the dead and not for game.
const GUARDS:=["alarm","lure","sensor"]
# The noise maker: seconds until it starts, seconds it goes on, how far it is heard.
const LURE:=[20.,75.,72.]
# How near something has to come before the electronic one goes off.
const SENSE:=6.
static func model(id:String):
	var b=Batch.new()
	b.chill=-1.
	b.tag=Vector2(5.,.2)
	match id:
		"molotov":
			b.rod(Vector3(0,-.1,0),Vector3(0,.08,0),.045,Color("7fa08a"),6,.04)
			b.rod(Vector3(0,.08,0),Vector3(0,.16,0),.018,Color("7fa08a"),5,.018)
			b.rod(Vector3(0,.16,0),Vector3(0,.26,.03),.03,Color("ffb347"),5,.01)
		"grenade":
			b.rod(Vector3(0,-.05,0),Vector3(0,.0,0),.026,Color("4d5a38"),8,.038)
			b.rod(Vector3(0,.0,0),Vector3(0,.05,0),.038,Color("4d5a38"),8,.022)
			b.box(Vector3(0,.065,0),Vector3(.03,.03,.03),Color("8b9298"))
			b.box(Vector3(.026,.04,0),Vector3(.012,.07,.02),Color("8b9298"))
		"arrow":
			b.rod(Vector3(0,0,.38),Vector3(0,0,-.38),.011,Color("a98a5a"),4,.009)
			b.rod(Vector3(0,0,-.38),Vector3(0,0,-.47),.022,Color("4b555d"),4,.002)
			for a in 3:
				var out=Vector3(cos(a*TAU/3.),sin(a*TAU/3.),0)
				b.tri(Vector3(0,0,.38),Vector3(0,0,.22),out*.045+Vector3(0,0,.37),Color("e6ddca"))
		"spear":
			b.rod(Vector3(0,0,.95),Vector3(0,0,-.85),.02,Color("7d5c39"),5,.017)
			b.rod(Vector3(0,0,-.8),Vector3(0,0,-.88),.028,Color("c2a868"),6,.026)
			b.rod(Vector3(0,0,-.86),Vector3(0,0,-1.1),.034,Color("4b555d"),4,.003)
		"snare":
			# A bent rod, a peg and the loop.
			b.rod(Vector3(-.35,0,0),Vector3(-.3,.5,0),.016,Color("6b4c33"),5,.013)
			b.rod(Vector3(-.3,.5,0),Vector3(-.05,.62,0),.013,Color("6b4c33"),5,.009)
			b.rod(Vector3(-.05,.62,0),Vector3(.0,.3,0),.006,Color("c2a868"),3,.006)
			for i in 10:
				var a=i*TAU/10.
				var c=(i+1)*TAU/10.
				b.rod(Vector3(cos(a)*.11,.18+sin(a)*.12,0),Vector3(cos(c)*.11,.18+sin(c)*.12,0),.006,Color("c2a868"),3,.006,false)
			for x in [-.14,.14]:b.rod(Vector3(x,0,0),Vector3(x,.3,0),.012,Color("5a4331"),4,.008)
		"stone":b.box(Vector3.ZERO,Vector3(.08,.07,.075),Color("8f8d84"),Basis(Vector3(.4,1.,.2).normalized(),.7))
		"alarm":
			# A cord between two pegs with tins hanging from it.
			for x in [-.8,.8]:b.rod(Vector3(x,-.05,0),Vector3(x,.46,0),.02,Color("5a4331"),5,.014)
			b.rod(Vector3(-.8,.42,0),Vector3(0,.35,0),.007,Color("c2a868"),3,.007,false)
			b.rod(Vector3(0,.35,0),Vector3(.8,.42,0),.007,Color("c2a868"),3,.007,false)
			for x in [-.4,-.08,.3]:
				b.rod(Vector3(x,.36,0),Vector3(x,.28,0),.004,Color("c2a868"),3,.004,false)
				b.rod(Vector3(x,.14,0),Vector3(x,.28,0),.05,Color("b9c0c0") if x<.2 else Color("b8483c"),8,.05)
		"lure":
			# A tin with a horn on it and a red eye.
			b.rod(Vector3(0,0,0),Vector3(0,.2,0),.09,Color("8b9298"),10,.09)
			b.rod(Vector3(0,.22,0),Vector3(.0,.3,-.16),.03,Color("3a4046"),8,.11)
			b.box(Vector3(.05,.21,.05),Vector3.ONE*.035,Color("e04a3a"))
			b.rod(Vector3(-.05,.2,.04),Vector3(-.05,.5,.06),.006,Color("23272b"),3,.004,false)
		"sensor":
			# A box on a peg with an eye all round.
			b.rod(Vector3(0,-.05,0),Vector3(0,.5,0),.02,Color("5a4331"),5,.018)
			b.box(Vector3(0,.56,0),Vector3(.16,.12,.11),Color("3d4a45"))
			b.rod(Vector3(0,.62,0),Vector3(0,.67,0),.05,Color("d8dad2"),8,.03)
			b.box(Vector3(0,.56,.06),Vector3(.03,.03,.02),Color("e04a3a"))
		"basket":
			for i in 7:
				var a=i*TAU/7.
				b.rod(Vector3(cos(a)*.22,.2+sin(a)*.2,-.42),Vector3(cos(a)*.05,.2+sin(a)*.05,.45),.012,Color("8a6a40"),4,.009,false)
			for z in [-.42,-.2,.02,.22]:
				var r=lerpf(.22,.1,(z+.42)/.75)
				for i in 9:
					var a=i*TAU/9.
					var c=(i+1)*TAU/9.
					b.rod(Vector3(cos(a)*r,.2+sin(a)*r,z),Vector3(cos(c)*r,.2+sin(c)*r,z),.013,Color("9a7a4c"),4,.013,false)
	return b

func warm(aim:Vector3):
	show()
	for m in sheets.values():
		m.set_instance_transform(0,Transform3D(Basis().scaled(Vector3.ONE*.001),aim))
		m.visible_instance_count=1

func cool():
	for m in sheets.values():m.visible_instance_count=0
	hide()

func clear():
	arm=""
	aiming=false
	pull=0.
	flying=[]
	stuck=[]
	traps=[]
	cool()

func pack()->Dictionary:
	return {"arm":arm,"stuck":stuck,"traps":traps}

func unpack(from:Dictionary):
	clear()
	arm=from.get("arm","")
	stuck=from.get("stuck",[])
	traps=from.get("traps",[])

# --- In hand ----------------------------------------------------------------------------

func take_up(id:String):
	arm="" if arm==id else id
	aiming=false
	pull=0.
	life.fight.held=false

func ammo()->String:
	if arm=="spear":return "spear" if life.has("spear") else ""
	if arm in ["molotov","grenade"]:return arm if life.has(arm) else ""
	if arm=="sling":return "stone" if life.has("stone") else ""
	for id in AMMO:
		if life.has(id):return id
	return ""

# For the figure: the bow with its string so far back, the spear carried or raised.
func look()->String:
	if Fight.HAND.has(arm) and life.has(arm):return arm
	if Fight.GUN.has(arm) and life.has(arm):return arm+"".join(life.find(arm).get("fit",{}).keys().map(func(k):return "+"+k))
	if arm in ["molotov","grenade"] and life.has(arm):return arm+("_up" if aiming and pull>.2 else "")
	if arm=="sling" and life.has("sling"):return "sling_up" if aiming and pull>.2 else "sling"
	if arm=="lasso" and life.has("lasso"):return "" if life.lasso.out() else ("lasso_up" if aiming else "lasso")
	if arm=="bow":return "bow%d"%(roundi(pull*3.) if aiming and ammo()!="" else 0)
	if arm=="spear" and life.has("spear"):return "spear_up" if aiming and pull>.25 else "spear"
	return ""

func ready()->bool:
	# Behind their door everything stays in its holster.
	return arm!="" and not life.depths.below and life.has(arm) and life.home.is_empty() and (not life.house.inside or not arm in ["bow","spear","sling","lasso","molotov","grenade"]) and life.over=="" and not life.body.asleep and life.doing.is_empty() and life.angling.stage=="" and not life.swimming

func hold():
	if life.fight.bare():
		life.fight.held=true
		life.fight.strike()
		return
	if not ready():return
	if Fight.HAND.has(arm):
		life.fight.held=true
		life.fight.strike()
		return
	if arm=="lasso" and life.lasso.out():
		life.lasso.hauling=life.lasso.busy()
		return
	life.resting=false
	aiming=true
	pull=0.
	if arm=="lasso":life.lasso.begin()
	way=game.walker.hero.aim
	# Without a finger to say where, at the one before him.
	var a=life.wild.quarry(life.here(),way,far()+8.)
	var z=life.fight.before(life.here(),way,far(),1.6)
	if z!=null and (a==null or z.p.distance_to(life.here())<a.p.distance_to(life.here())):way=(z.p-life.here()).normalized()
	elif a!=null:way=(a.p-life.here()).normalized()
	if arm=="lasso":
		var o=life.lasso.target(life.here(),way,far())
		if not o.is_empty():way=(o.it.p-life.here()).normalized()

func point(dir:Vector2):
	if dir.length()>.01:way=dir.normalized()

func far()->float:
	return life.fight.far(arm) if Fight.GUN.has(arm) else ARMS[arm].far

func drawn()->float:
	return smoothstep(0.,1.,pull)

func loose():
	life.fight.held=false
	life.lasso.hauling=false
	if not aiming:return
	aiming=false
	var p=life.here()
	game.walker.face(way)
	if Fight.GUN.has(arm):
		life.fight.fire(way,drawn())
		pull=0.
		return
	if arm=="spear" and pull<.3:
		thrust()
		return
	if arm=="lasso":
		if pull<.3:life.say("Biraz daha çevirip bırak")
		else:
			life.lasso.throw(way,drawn())
			game.walker.motion.act("loose",.42)
		pull=0.
		return
	var id=ammo()
	if id=="":
		life.say({"bow":"Okun yok","sling":"Sapan için yerden taş topla"}.get(arm,"Mızrağın yok"))
		return
	if pull<.3:
		life.say("Kirişi gerip bırakman gerek" if arm=="bow" else "Biraz daha çevirip bırak")
		return
	var a=ARMS[arm]
	var item=null
	for i in life.bag:
		if i.id==id:item=i
	var one=item.duplicate()
	one.n=1
	life.remove(item)
	var power=drawn()
	# Unfletched ones tumble; a tired, shaking or hurt arm misses.
	var spread=life.person.k("aim")*((.06 if id=="arrow" else .027)+.05*(1.-power)+.06*(1.-life.body.grip())+.05*life.body.shiver+.05*life.mind.panic+(.03 if game.walker.going>.5 else 0.))
	if arm!="bow":spread+=.02
	var aim=way.rotated(life.dice.randfn(0.,spread))
	var v=a.speed*lerpf(.45,1.,power)
	var mark=life.wild.quarry(p,way,a.far+10.)
	var from=L.xyz(p+aim*.5,game.walker.lift+(1.38 if arm=="bow" else 1.6))
	var to=from+Vector3(aim.x,0,aim.y)*a.far*.55
	to.y=Flyover.y(Vector2(to.x,to.z),game.walker.feet+Flyover.STEP_UP)+.4
	var foe=life.fight.before(p,way,a.far+6.,.16)
	if foe!=null and (mark==null or absf(way.angle_to(mark.p-p))>=.16 or foe.p.distance_to(p)<mark.p.distance_to(p)):
		to=life.undead.mark_on(foe,life.fight.aim_,from) if foe.has("parts") else Vector3(foe.p.x,foe.y+1.3*foe.size,foe.p.y)
		aim=(foe.p+Vector2.UP.rotated(foe.yaw)*foe.pace*from.distance_to(to)/v-p).normalized().rotated(life.dice.randfn(0.,spread))
	elif mark!=null and absf(way.angle_to(mark.p-p))<.16:
		to=Vector3(mark.p.x,mark.y+mark.air+Beasts.WHAT[mark.kind].high*mark.size,mark.p.y)
		# He holds in front of one that runs.
		var t=from.distance_to(to)/v
		var lead=Vector2.UP.rotated(mark.yaw)*mark.speed*t*life.dice.randf_range(.55,1.1)
		aim=(mark.p+lead-p).normalized().rotated(life.dice.randfn(0.,spread))
	var far=Vector2(to.x-from.x,to.z-from.z).length()
	var t=far/v
	flying.append({"p":from,"v":Vector3(aim.x*v,(to.y-from.y)/maxf(.05,t)+4.9*t,aim.y*v),"id":SHOT[arm],"harm":a.harm*lerpf(.5,1.,power)*{"arrow":.85,"iron_arrow":1.25}.get(id,1.)*item.get("sharp",1.),"item":one,"age":0.,"solids":in_way(p,aim,a.far+12.)})
	if arm=="sling":dull("sling",1)
	game.fx.play_sound("bow" if arm=="bow" else "rustle",.5,1. if arm=="bow" else 1.7)
	game.walker.motion.act("loose",.35)
	life.wild.din=maxf(life.wild.din,14.)
	life.body.tired=minf(2.,life.body.tired+.002)
	pull=0.

# A stab at what stands before him.
func thrust():
	if jab>0.:return
	jab=.7
	game.walker.motion.act("jab",.45)
	game.fx.play_sound("rustle",.35,1.8)
	life.body.breath=maxf(0.,life.body.breath-.06)
	var z=life.fight.before(life.here(),way,2.5,.75)
	if z!=null:
		life.fight.hit(z,{"harm":.75*life.find("spear").get("sharp",1.),"push":.2,"sound":"thud","reach":2.5},1.)
		dull("spear",3)
	elif stab(way,2.5,1.05*life.body.grip()*life.find("spear").get("sharp",1.)):dull("spear",3)

# A blow at an animal before him.
func stab(to:Vector2,reach:float,harm:float)->bool:
	var p=life.here()
	for h in life.wild.herds.values():
		for a in h.list:
			if a.p.distance_to(p)<reach+Beasts.WHAT[a.kind].body.x*.5 and absf(to.angle_to(a.p-p))<.75 and a.air<1.2:
				game.fx.play_sound("thud",.7)
				life.wild.wound(h,a,harm,life.dice.randf_range(.1,.7))
				return true
	return false

func dull(id:String,by:int):
	if life.creative.open_handed():return
	var item=life.find(id)
	if item.is_empty() or not item.has("left"):return
	item.left-=by
	if item.left<=0:
		life.remove(item)
		life.say("%s kırıldı"%Items.DEF[id].name,5.)
		game.fx.play_sound("snap",.6)
		if arm==id:arm=""

# --- Every physics step -----------------------------------------------------------------

func step(dt:float):
	poised=maxf(0.,poised-dt)
	if aiming:poised=8.
	jab=maxf(0.,jab-dt)
	if arm!="" and not life.has(arm):arm="" if arm!="spear" or not flying.any(func(f):return f.id=="spear") else arm
	if aiming:
		if not ready():aiming=false
		else:
			pull=minf(1.,pull+dt/ARMS[arm].draw/[1.,1.3,1.12,1.06][life.fight.aim_]/life.fight.slow(arm)*life.body.grip())
			# An arm that holds too long begins to shake.
			game.walker.face(way)
	for f in flying.duplicate():fly(f,dt)
	listen(dt)
	checked-=dt*life.haste
	if checked<=0.:
		# A quarter of an hour at a time.
		checked=life.HOUR*.25
		set_traps(.25)

# The dead stumble into a cord they do not see; the tins wake him.
var ear:=0.
func listen(dt:float):
	ear-=dt
	if ear>0.:return
	ear=.2
	for t in traps:
		if t.kind=="lure":call_out(t)
		if t.kind=="sensor":sense(t)
		if t.kind!="alarm" or life.time-t.get("rung",-1.)<.012 or t.p.distance_to(life.here())>90.:continue
		var way=Vector2.RIGHT.rotated(-t.get("turn",0.))*.8
		for z in life.undead.list:
			if z.floor>=0 or z.mood=="down" or Geometry2D.get_closest_point_to_segment(z.p,t.p-way,t.p+way).distance_to(z.p)>.55:continue
			t.rung=snappedf(life.time,.001)
			var near=1.-smoothstep(8.,80.,t.p.distance_to(life.here()))
			game.fx.play_sound("panel",.25+.6*near,1.7)
			game.fx.play_sound("knap",.2+.5*near,1.5)
			if life.body.asleep and not life.fainted:life.wake("Teneke alarm çaldı!")
			else:life.say("Teneke alarm çaldı!",6.)
			break

func call_out(t:Dictionary):
	if t.has("spent"):return
	var on=(life.time-t.day)*86400./24.
	if on<LURE[0]:return
	if on>LURE[0]+LURE[1]:
		t.spent=true
		return
	if on<t.get("next",0.):return
	t.next=on+1.6
	life.sound(t.p,LURE[2])
	var near=1.-smoothstep(6.,90.,t.p.distance_to(life.here()))
	if near>0.:game.fx.play_sound("panel",.5*near,2.4)

func sense(t:Dictionary):
	if life.time-t.get("rung",-1.)<.008 or t.p.distance_to(life.here())>120.:return
	for z in life.undead.list:
		if z.floor>=0 or z.mood=="down" or z.p.distance_to(t.p)>SENSE:continue
		t.rung=snappedf(life.time,.001)
		var near=1.-smoothstep(10.,120.,t.p.distance_to(life.here()))
		for k in 2:game.fx.play_sound("panel",.3+.6*near,2.1+.5*k)
		if life.body.asleep and not life.fainted:life.wake("Hareket alarmı öttü: %s"%side(z.p))
		else:life.say("Hareket alarmı: %s"%side(z.p),6.)
		return

# Which way on the screen something is.
func side(p:Vector2)->String:
	var d=(p-life.here()).rotated(-game.walker.YAW)
	return ["sağında","sağ alt yanında","aşağında","sol alt yanında","solunda","sol üst yanında","yukarıda","sağ üst yanında"][posmod(roundi(d.angle()/(PI*.25)),8)]

# Trunks, rocks, walls and what he built along the way it will fly.
func in_way(p:Vector2,aim:Vector2,far:float)->Array:
	var out=[]
	var mid=p+aim*far*.5
	for o in game.scene.solids_near(mid,far*.5+3.)+game.walker.extra:
		var off=Vector2(o.x,o.y)-p
		if off.dot(aim)>0. and absf(off.cross(aim))<o.z+2.:out.append(o)
	return out

func fly(f:Dictionary,dt:float):
	f.age+=dt
	var deck=Flyover.covered(Vector2(f.p.x,f.p.z),0.)
	var n=maxi(1,ceili(f.v.length()*dt/.6))
	for i in n:
		var from=f.p
		f.v.y-=9.8*dt/n
		var to=from+f.v*dt/n
		var foe=life.fight.met(from,to)
		# The arrows of a watch are for the dead: nobody else is struck by accident.
		if f.has("by") and not foe.is_empty() and foe[0].has("folk"):foe=[]
		if f.id=="grenade":
			# It bounces and rolls until it is time.
			var at=Vector2(to.x,to.z)
			var floor_=Flyover.y(at,to.y+.4)+.05
			var wall=f.solids.any(func(o):return to.y<floor_+2.4 and not Flyover.misses(o,game.scene.levels,to.y,0.,deck) and at.distance_squared_to(Vector2(o.x,o.y))<o.z*o.z)
			if f.age>FUSE:
				flying.erase(f)
				life.kit.blast(Vector2(from.x,from.z),from.y)
				return
			if wall:
				f.v=Vector3(-f.v.x*.35,f.v.y*.6,-f.v.z*.35)
				to=from
			elif to.y<floor_:
				if f.v.y<-1.6:game.fx.play_sound("knap",.25,1.2)
				f.v=Vector3(f.v.x*.55,absf(f.v.y)*.3 if f.v.y<-1.2 else 0.,f.v.z*.55)
				to.y=floor_
			f.p=to
			continue
		if f.id=="molotov":
			var at=Vector2(to.x,to.z)
			if not foe.is_empty() or to.y<=Flyover.y(at,to.y+.4)+.1 or f.age>4. or f.solids.any(func(o):return to.y<Flyover.y(at,to.y)+2.4 and not Flyover.misses(o,game.scene.levels,to.y,0.,deck) and at.distance_squared_to(Vector2(o.x,o.y))<o.z*o.z):
				flying.erase(f)
				life.blaze.splash(at)
				return
			f.p=to
			continue
		if not foe.is_empty():
			flying.erase(f)
			game.fx.play_sound("hack",.6)
			var how=life.fight.of(foe[0]).wound(foe[0],f.harm*{"arrow":.8,"stone":1.}.get(f.id,.75)*lerpf(1.,Parts.HARM[foe[3]],.7)*life.dice.randf_range(.85,1.2),Vector2(f.v.x,f.v.z).normalized(),.2,{"kind":"fist" if f.id=="stone" else "arrow","at":Parts.ZONE[foe[3]],"half":Parts.HALF[foe[3]],"part":foe[3],"raw":f.harm*.8,"force":1.2,"side":0.,"seen":Vector2(f.v.x,f.v.z).normalized()})
			if not f.has("by"):
				life.deeds.struck(foe[0],how,"shot")
				life.fight.told_part=[foe[3],1.1]
			if how=="dead" and not foe[0].has("folk") and not f.has("by"):life.fight.fallen(foe[0].p)
			if life.dice.randf()<(.5 if f.id=="arrow" else .9):land(f,foe[0].p+Vector2(.3,.2))
			return
		var hit=life.wild.met(from,to)
		if not hit.is_empty() and not f.has("by"):
			flying.erase(f)
			game.fx.play_sound("thud",.75)
			var how=life.wild.wound(hit[0],hit[1],f.harm,hit[2])
			life.say({"dead":"Vurdun, yere yığıldı","deadly":"Tam isabet, uzağa gidemez","hit":"Yaralandı, kan izini takip et"}[how],5.)
			# It falls out, or breaks in the animal.
			if life.dice.randf()<(.55 if f.id=="arrow" else .9):land(f,hit[1].p+Vector2(.3,.2))
			else:game.fx.play_sound("snap",.3)
			return
		var p=Vector2(to.x,to.z)
		var ground=Flyover.y(p,to.y+.4)
		for o in f.solids:
			if to.y<ground+2.4 and not Flyover.misses(o,game.scene.levels,to.y,0.,deck) and p.distance_squared_to(Vector2(o.x,o.y))<o.z*o.z:
				flying.erase(f)
				game.fx.play_sound("chop0",.4,1.5)
				if life.dice.randf()<.6 or f.id=="spear":land(f,Vector2(from.x,from.z))
				return
		if to.y<=ground or f.age>4.:
			flying.erase(f)
			if L.drive_dist(p)<-.2:
				game.fx.play_sound("splash",.5)
				return
			if life.dice.randf()<.85 or f.id=="spear":land(f,p)
			game.fx.play_sound("thud",.25,1.4)
			return
		f.p=to

func land(f:Dictionary,p:Vector2):
	if f.item.has("left"):
		f.item.left-=2
		if f.item.left<=0:return
	stuck.append({"p":p.snappedf(.01),"y":snappedf({"arrow":.22,"stone":.05}.get(f.id,.55)+Flyover.y(p,f.p.y+.4)-L.y(p),.01),"yaw":snappedf(-Vector2.UP.angle_to(Vector2(f.v.x,f.v.z)),.01),"id":f.id,"item":f.item})

# --- Traps ------------------------------------------------------------------------------

func trap_at(p:Vector2,reach:=1.4):
	var best=null
	for t in traps:
		if t.p.distance_to(p)<reach:
			reach=t.p.distance_to(p)
			best=t
	return best

func why_not(kind:String,p:Vector2)->String:
	if trap_at(p,2.)!=null:return "Burada zaten tuzak var"
	if kind in GUARDS:return "Burada yer yok" if life.house.inside or L.dist(p)<.5 else ""
	if kind=="basket":return "" if L.dist(p)<1.6 and life.water_at_hand(p) in ["fresh","salt"] else "Sepeti su kıyısına koy"
	if L.dist(p)<2. or absf(L.road_at(p)[0])<5.:return "Çalılık ya da otluk bir yer seç"
	return ""

func place(kind:String):
	var p=life.here()+game.walker.hero.aim*.7
	if kind=="basket":p=life.here()-L.shore_normal(life.here())*.9
	var no=why_not(kind,life.here())
	if no!="":
		life.say(no)
		return
	if not Items.take(life.bag,kind):return
	traps.append({"p":p.snappedf(.01),"kind":kind,"day":snappedf(life.time,.001),"caught":null})
	if kind in ["lure","sensor"]:
		game.fx.play_sound("knap",.2,1.8)
		life.say("Yirmi saniye sonra ötecek. Uzaklaş!" if kind=="lure" else "Hareket alarmı kuruldu",6.)
		return
	if kind=="alarm":
		traps[-1].turn=snappedf(-Vector2.UP.angle_to(game.walker.hero.aim),.01)
		game.fx.play_sound("panel",.2,1.6)
		life.say("Alarm gerildi: çarpan olursa duyarsın",6.)
		return
	life.say("Tuzak kuruldu. Tavşan yolundaysa gece tutar" if kind=="snare" else "Sepet suda, birkaç saat sonra bak",6.)
	game.fx.play_sound("rustle" if kind=="snare" else "splash",.4)

# hours went by.
func set_traps(hours:float):
	for t in traps.duplicate():
		if t.kind in GUARDS:continue
		if t.caught!=null:
			# What hangs too long is taken by a fox.
			if t.kind=="snare" and life.time-t.caught.day>.7 and life.dice.randf()<hours*.05:
				t.caught=null
				t.robbed=true
			continue
		var hour=fposmod(life.time,1.)*24.
		if t.kind=="snare":
			var many=life.wild.rabbits(t.p)
			# Close by a person nothing moves.
			var quiet=smoothstep(12.,45.,life.here().distance_to(t.p))
			var often=(.015+.11*many)*(1.7 if Beasts.awake(Beasts.RABBIT,hour) else .25)*quiet
			if life.dice.randf()<hours*often*SNARE:
				t.caught={"kind":Beasts.RABBIT,"day":snappedf(life.time,.001),"size":snappedf(life.dice.randf_range(.8,1.05),.01)}
		elif life.dice.randf()<hours*.16*life.angling.lively(t.p):
			var fish=life.angling.one(t.p)
			if fish.is_empty():continue
			fish.size=snappedf(minf(fish.size,life.dice.randf_range(.15,.7)),.01)
			t.caught={"fish":fish,"day":snappedf(life.time,.001)}

func empty(t:Dictionary):
	if t.caught==null:
		life.say("Tilki senden önce gelmiş" if t.get("robbed",false) else "Tuzak boş")
		t.erase("robbed")
		return
	if t.caught.has("fish"):
		var f=life.angling.item_of(t.caught.fish)
		f.born=t.caught.day
		if not life.gain(f):return
		life.say("Sepetten çıkan: %s"%Items.label(f))
	else:
		var c=life.wild.lay(t.caught.kind,false,t.p+Vector2(.5,.3),1.,t.caught.size)
		c.day=t.caught.day
		life.say("Tuzakta bir tavşan var, yüz")
	t.caught=null
	t.erase("robbed")
	game.fx.play_sound("rustle",.4)

func pick_up(t:Dictionary):
	if t.kind=="lure" and t.has("day") and (life.time-t.day)*3600.>LURE[0]+LURE[1]:
		traps.erase(t)
		for id in ["chip","wire"]:life.gain(Items.make(id))
		life.say("Pili bitti, parçalarını aldın")
		return
	if not life.gain(Items.make(t.kind)):return
	traps.erase(t)

# --- Cutting up -------------------------------------------------------------------------

static func skin_hours(c:Dictionary,edge:float)->float:
	return Beasts.WHAT[c.kind].hours*lerpf(.6,1.,c.size)/(1.4 if edge>1.5 else 1.)

# What it gives, less when small, and nothing good once it has lain about.
func parts(c:Dictionary)->Array:
	var w=Beasts.WHAT[c.kind]
	var out=[]
	var k=smoothstep(.4,1.,c.size)
	var eaten=c.get("eaten",0.)
	var lots=[["meat",w.meat],["fat",w.fat],["bone",w.bone],["hide" if w.kg>20. else "pelt",w.hide],["feather",w.feather]]
	if w.meat==0 or c.kind==Beasts.DUCK:lots.append(["small_meat",3 if c.kind==Beasts.HEN else 1])
	for l in lots:
		if l[1]<=0 or c.kind==Beasts.DUCK and l[0]=="meat":continue
		var n=maxi(1,roundi(l[1]*k))
		if l[0]!="bone":
			n=ceili(n*(1.-eaten)-.2)
			if n<=0:continue
		var item=Items.make(l[0],n)
		if Items.DEF[l[0]].has("days"):item.born=c.day
		out.append(item)
	return out

func cut_up(c:Dictionary):
	var got=parts(c)
	life.wild.dead.erase(c)
	life.works.wear_out("knife",maxi(2,roundi(Beasts.WHAT[c.kind].hours*7.)))
	var rest=[]
	for i in got:
		if i.id in ["pelt","feather","small_meat","hide"] and life.fits(i):Items.put(life.bag,i)
		elif i.id=="meat" and i.n<=2 and life.fits(i):Items.put(life.bag,i)
		else:rest.append(i)
	if not rest.is_empty():life.leave_at(c.p,rest)
	var kg=0.
	for i in got:
		if i.id in ["meat","small_meat"]:kg+=Items.weight([i])
	life.say("%.1f kilo et. Bekletme, bozulur"%kg,6.)
	life.wild.spill(c.p,1.8)
	game.fx.play_sound("rustle",.4,.7)

# --- What can be done here --------------------------------------------------------------

func offers(p:Vector2)->Array:
	var out=[]
	for s in stuck:
		if s.p.distance_to(p)<1.4:
			out.append(life.offer("pluck","AL",Items.DEF[s.item.id].name,s))
			break
	var c=life.wild.carcass_at(p)
	if c!=null:
		var edge=life.works.power("knife")
		if edge>0.:out.append(life.offer("skin","YÜZ","%s%s, %s"%[Beasts.WHAT[c.kind].name,"" if c.get("eaten",0.)<.12 else (", yarısı yenmiş" if c.eaten<.8 else ", kemik kalmış"),life.works.words(skin_hours(c,edge))],c))
		else:out.append(life.offer("tell","YÜZ","Bıçak gerek","Yüzmek için bıçak gerek"))
	var t=trap_at(p)
	if t!=null:
		if not t.kind in GUARDS:out.append(life.offer("empty","BAK","Tuzak dolu" if t.caught!=null else "Tuzak",t))
		if t.caught==null:out.append(life.offer("unset",{"alarm":"ALARMI AL","sensor":"ALARMI AL","lure":"SES TUZAĞINI AL"}.get(t.kind,"TUZAĞI AL"),"",t))
	return out

# --- Drawing ----------------------------------------------------------------------------

func draw():
	var counts={}
	for id in KINDS:counts[id]=0
	for f in flying:
		var at=Transform3D(Basis.looking_at(f.v.normalized(),Vector3.UP),f.p)
		counts[f.id]=set_one(f.id,counts[f.id],at)
	var eye=life.here()
	for s in stuck:
		if s.p.distance_to(eye)>50.:continue
		counts[s.id]=set_one(s.id,counts[s.id],Transform3D(Basis(Vector3.UP,s.yaw)*Basis(Vector3.RIGHT,-.95),L.xyz(s.p,s.y)))
	for t in traps:
		if t.p.distance_to(eye)>50.:continue
		var y=0. if t.kind!="basket" else -.22
		counts[t.kind]=set_one(t.kind,counts[t.kind],Transform3D(Basis(Vector3.UP,t.get("turn",t.p.x)),L.xyz(t.p,y)))
	for id in counts:sheets[id].visible_instance_count=counts[id]

func set_one(id:String,n:int,at:Transform3D)->int:
	if n>=MANY:return n
	sheets[id].set_instance_transform(n,at)
	sheets[id].set_instance_custom_data(n,Color(75.,0,0,0))
	return n+1
