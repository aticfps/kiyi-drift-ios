extends RefCounted
# What keeps a car going, part by part, with no scenery: battery, fuel, oil, water, belt,
# tyres, lamps and the engine itself. A car is a dictionary, so it can be saved as it is:
#
# "p","yaw","paint", "kind": in drive/makes.gd, a coupe when there is none
# "battery": null or {"health","charge"}, both 0..1; the charge is of what its health still holds
# "belt": 0 torn .. 1 new, -1 none
# "oil","water","fuel": litres. "stale": how far the fuel has gone off, "glycol": share of antifreeze
# "tyres": four of null or {"wear": 0 worn through .. 1 new, "air": 0..1}
# "lamps","tails","corners","bend": as in drive/handling.gd
# "engine": 0 sound .. 1 ruined, "wired": can be started, "heat": the engine in degrees
# "leak": the radiator is cracked, "on": the engine runs, "beam": the lamps left on
# "seen": day it was last looked after, "trunk": what lies in it
const Makes=preload("res://drive/makes.gd")
const FUEL:=45.
const OIL:=4.
const WATER:=5.
const COLD:=20.
# Game hours the headlights run on a full battery: 130 W out of 60 Ah.
const LAMP_HOURS:=5.5
# Litres on a kilometre at a steady pace. Far more than a real car, as the world is smaller.
const THIRST:=.8

static func blank(p:Vector2,yaw:float)->Dictionary:
	return {"p":p,"yaw":yaw,"paint":0,"battery":null,"belt":-1.,"oil":0.,"water":0.,"fuel":0.,"stale":0.,"glycol":0.,
		"tyres":[null,null,null,null],"lamps":[1.,1.],"tails":[1.,1.],"corners":[0.,0.,0.,0.],"bend":[0.,0.],"pull":0.,"damage":0.,"engine":0.,"dents":[],"toe":[0.,0.,0.,0.],
		"wired":false,"heat":COLD,"leak":false,"on":false,"beam":0,"seen":0.,"trunk":[]}

static func round_to(v:float)->float:
	return snappedf(v,.001)

# One in many left whole enough to bring back. Never one that just starts: something that
# cannot be done without is always missing.
static func find(r:RandomNumberGenerator,p:Vector2,yaw:float,kind:="coupe")->Dictionary:
	var c=blank(p,yaw)
	c.kind=kind
	c.paint=r.randi_range(0,5)
	c.engine=round_to(r.randf_range(.0,.42))
	c.damage=round_to(r.randf_range(.02,.3))
	c.oil=round_to(r.randf_range(.3,3.2))
	c.water=round_to(r.randf_range(0.,3.4))
	c.glycol=round_to(r.randf_range(0.,.5))
	c.fuel=round_to(r.randf_range(0.,3.)*float(r.randf()<.55))
	c.stale=round_to(r.randf_range(.35,.8))
	c.wired=r.randf()<.25
	if r.randf()<.4:c.battery={"health":round_to(r.randf_range(.25,.7)),"charge":round_to(r.randf_range(0.,.12))}
	if r.randf()<.55:c.belt=round_to(r.randf_range(0.,.5))
	for i in 4:
		if r.randf()<.72:c.tyres[i]={"wear":round_to(r.randf_range(.12,.75)),"air":round_to(r.randf_range(0.,.75))}
	if not c.tyres.has(null):c.tyres[r.randi_range(0,3)]=null
	for i in 2:
		if r.randf()<.3:c.lamps[i]=0.
	return c

# What the first comers left in a car that will never drive again.
static func wreck(r:RandomNumberGenerator,p:Vector2)->Dictionary:
	var c=blank(p,0.)
	c.wreck=true
	c.engine=1.
	if r.randf()<.24:c.battery={"health":round_to(r.randf_range(.2,.85)),"charge":round_to(pow(r.randf(),2.2)*.7)}
	if r.randf()<.34:c.belt=round_to(r.randf_range(.12,.8))
	if r.randf()<.4:c.oil=round_to(r.randf_range(.3,2.4))
	if r.randf()<.2:c.fuel=round_to(r.randf_range(.6,7.))
	c.stale=round_to(r.randf_range(.2,.75))
	for i in 4:
		if r.randf()<.24:c.tyres[i]={"wear":round_to(r.randf_range(.12,.8)),"air":round_to(r.randf_range(0.,.7))}
	for i in 2:c.lamps[i]=1. if r.randf()<.3 else 0.
	return c

# --- Starting ---------------------------------------------------------------------------

# How briskly the starter turns: 1 on a warm day with a good battery. In the cold the
# battery gives less and the stiff oil asks for more: 60 % against 165 % at -18.
static func spin(c:Dictionary,air:float)->float:
	if c.battery==null:return 0.
	var frost=smoothstep(27.,-18.,air)
	var stiff=smoothstep(27.,-18.,maxf(air,c.heat))
	var gives=smoothstep(0.,.62,c.battery.charge)*c.battery.health*lerpf(1.,.6,frost)
	return gives/lerpf(1.,1.65,stiff)

const CLICK:=.2
static func chance(c:Dictionary,air:float)->float:
	var s=spin(c,air)
	if not c.wired or s<CLICK or c.fuel<.05:return 0.
	return smoothstep(CLICK-.02,.72,s)*(1.-.5*c.stale)*(1.-.62*c.engine)*lerpf(1.,.7,smoothstep(8.,-14.,maxf(air,c.heat)))

# One turn of the key. luck is 0..1. Returns "on" or what happened instead.
static func crank(c:Dictionary,air:float,luck:float)->String:
	if c.on:return "on"
	if not c.wired:return "key"
	if c.battery==null:return "none"
	var s=spin(c,air)
	if s<CLICK:
		c.battery.charge=maxf(0.,c.battery.charge-.004)
		return "click"
	c.battery.charge=maxf(0.,c.battery.charge-.028)
	if c.fuel<.05:return "dry"
	if luck>=chance(c,air):return "slow" if s<.45 else "no"
	c.on=true
	return "on"

# Rolling in gear turns the engine over without the starter, if the coil has any current.
static func bump(c:Dictionary,speed:float,luck:float)->bool:
	if c.on or not c.wired or c.battery==null or c.battery.charge<.02 or c.fuel<.05 or speed<2.4:return false
	if luck>=(1.-.5*c.stale)*(1.-.6*c.engine):return false
	c.on=true
	return true

# --- Running ----------------------------------------------------------------------------

# How well it pulls, 0..1.
static func power(c:Dictionary)->float:
	if not c.on:return 0.
	return (1.-.45*smoothstep(112.,132.,c.heat))*(1.-.18*c.stale)

# h: game hours. km: driven meanwhile. gas 0..1. rough: soft or broken ground 0..1.
# Returns what the driver notices: "belt","hot","oil","dry","flat","weak".
static func run(c:Dictionary,h:float,km:float,gas:float,rough:float,air:float,lamps:float)->Array:
	var out=[]
	var b=c.battery
	if b!=null:
		var before=b.charge
		b.charge-=lamps*h/LAMP_HOURS/maxf(.1,b.health)
		if c.on:
			# The dynamo hangs on the belt.
			b.charge+=(.62*h if c.belt>0. else -.16*h)
		b.charge=clampf(b.charge,0.,1.)
		if before>=.12 and b.charge<.12:out.append("weak")
		# Without current there is no spark.
		if c.on and b.charge<=0. and c.belt<=0.:
			c.on=false
			out.append("dead")
	if c.on:
		c.fuel=maxf(0.,c.fuel-km*THIRST*Makes.of(c).thirst*(1.+.55*gas+.6*rough)-.55*h)
		if c.fuel<=0.:
			c.on=false
			out.append("dry")
		c.oil=maxf(0.,c.oil-km*(.012+.05*c.engine))
		if c.belt>0.:
			c.belt-=km*.011+h*.004
			if c.belt<=0.:
				c.belt=0.
				out.append("belt")
		var before=c.heat
		var cooled=smoothstep(.6,2.6,c.water)*(1. if c.belt>0. else .12)
		var goal=lerpf(172.,88.,cooled)+air*.12+9.*gas
		c.heat=lerpf(c.heat,goal,1.-exp(-h*(3.2 if goal>c.heat else 1.6)))
		if before<=112. and c.heat>112.:out.append("hot")
		if c.heat>104.:c.water=maxf(0.,c.water-h*3.*smoothstep(104.,140.,c.heat))
		var harm=.55*h*smoothstep(114.,140.,c.heat)+.8*h*smoothstep(.9,.1,c.oil)*(.3+gas)
		if harm>0. and c.oil<.9 and int(c.engine*20.)!=int((c.engine+harm)*20.):out.append("oil")
		c.engine=minf(1.,c.engine+harm)
		if c.engine>=.97:
			c.on=false
			out.append("ruined")
	else:cool(c,h,air)
	if c.leak:c.water=maxf(0.,c.water-h*2.5)
	for t in c.tyres:
		if t==null or km<=0.:continue
		var flat=t.air<=.12
		t.wear=maxf(0.,t.wear-km*(.0035+.006*rough)*(14. if flat else 1.))
		t.air=maxf(0.,t.air-km*.004*(1.-t.wear))
		if t.wear<=0. and t.air>.12:
			t.air=0.
			out.append("flat")
	return out

static func cool(c:Dictionary,h:float,air:float):
	c.heat=lerpf(c.heat,air,1.-exp(-h*.7))

# Days in which nobody touched it. coldest: the lowest air there was.
static func sit(c:Dictionary,days:float,air:float,coldest:float):
	if days<=0.:return
	if c.battery!=null:
		c.battery.charge=maxf(0.,c.battery.charge-days*.012*(1.4-.4*c.battery.health))
		if c.beam>0 or c.get("hazard",false):c.battery.charge=maxf(0.,c.battery.charge-days*24./LAMP_HOURS*(1. if c.beam>0 else .4))
		# An empty one spoils.
		if c.battery.charge<.08:c.battery.health=maxf(.05,c.battery.health-days*.006)
	c.stale=minf(1.,c.stale+days*.006)
	for t in c.tyres:
		if t!=null:t.air=maxf(0.,t.air-days*(.006+.012*(1.-t.wear)))
	cool(c,days*24.,air)
	# Plain water bursts what it stands in.
	if c.water>1.5 and coldest<freezes(c) and not c.leak:c.leak=true
	if c.leak:c.water=0.

static func freezes(c:Dictionary)->float:
	return lerpf(-5.,-36.,smoothstep(0.,.5,c.glycol))

# --- Tyres ------------------------------------------------------------------------------

# How badly each corner drags, 0 none, 1 a flat tyre, 7 the hub on the ground.
static func flats(c:Dictionary)->Array:
	return c.tyres.map(func(t):return 7. if t==null else smoothstep(.42,.08,t.air)*.8)

static func rolls(c:Dictionary)->bool:
	return not c.tyres.has(null)

# A hard blow at one corner; true when the tyre goes.
static func strike(c:Dictionary,corner:int,energy:float,luck:float)->bool:
	var t=c.tyres[corner]
	if t==null or t.air<=.12 or luck>energy*(1.6-t.wear):return false
	t.air=0.
	t.wear=maxf(0.,t.wear-.2*energy)
	return true

# --- Filling ----------------------------------------------------------------------------

static func pour_fuel(c:Dictionary,litres:float,stale:float)->float:
	var n=clampf(litres,0.,Makes.of(c).fuel-c.fuel)
	if n<=0.:return 0.
	c.stale=(c.stale*c.fuel+stale*n)/(c.fuel+n)
	c.fuel+=n
	return n

static func pour_water(c:Dictionary,litres:float,glycol:float)->float:
	var n=clampf(litres,0.,WATER-c.water)
	if n<=0.:return 0.
	c.glycol=(c.glycol*c.water+glycol*n)/(c.water+n)
	c.water+=n
	return n

# --- In words ---------------------------------------------------------------------------

static func grade(v:float)->String:
	return "yeni gibi" if v>.75 else ("iyi" if v>.5 else ("yıpranmış" if v>.25 else ("bitmek üzere" if v>0. else "bitik")))

# What still keeps it from starting and driving, the first thing first; "" when nothing does.
static func missing(c:Dictionary,air:float)->String:
	if c.battery==null:return "Akü yok"
	if spin(c,air)<CLICK:return "Akü marşa yetmez"
	if not c.wired:return "Anahtar yok: düz kontak gerek"
	if c.fuel<.05:return "Yakıt yok"
	if c.tyres.has(null):return "%d lastik eksik"%c.tyres.count(null)
	if c.oil<.9:return "Yağ az: motor yanar"
	if c.belt<=0.:return "Kayış yok: su kaynar, akü dolmaz"
	if c.water<2.:return "Radyatör suyu az"
	if c.tyres.any(func(t):return t.air<.3):return "Lastik inik"
	return ""
