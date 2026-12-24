extends RefCounted
# Floor plans. A building is a short description (see world/building.gd); its rooms, walls,
# doors, windows, stairs and furniture follow from it, floor by floor, the same every time.
# The face of the building takes its windows from here too, so a window seen from the street
# is the window of a room.
#
# Own frame, in metres: x along the front, z towards the street, the middle at 0,0.
const Eden=preload("res://world/eden_rooms.gd")
const OUTER:=.24
const INNER:=.12
# Stairwell: a straight flight along one side and a passage beside it. Flights lie one above
# the other, so on every floor the lower end leads up and the upper end leads down.
const CORE:=2.55
const FLIGHT:=1.08
const RUN:=3.6
const LANDING:=1.15
const FLOOR:=.2
const DOOR:=1.
const HEAD:=2.5

# Along the wall, out from it, height: how much room each piece takes.
const SIZE:={
	# world/decor.gd
	"potplant":Vector3(.42,.42,.85),"floorlamp":Vector3(.42,.42,1.66),"standclock":Vector3(.5,.32,1.95),"toybox":Vector3(.74,.46,.62),"crib":Vector3(.72,1.3,.92),"piano":Vector3(1.45,.62,1.05),"aquarium":Vector3(.95,.42,1.28),"mirror":Vector3(.55,.36,1.65),
	"sewing":Vector3(.9,.5,1.05),"bin":Vector3(.34,.34,.4),"stool":Vector3(.36,.36,.5),"basket":Vector3(.44,.44,.46),"broom":Vector3(.5,.32,1.5),"washtub":Vector3(.72,.72,.5),"ladder":Vector3(.5,.5,1.9),"bike":Vector3(1.75,.5,1.),"pram":Vector3(.8,.6,1.),
	"woodstove":Vector3(.66,.6,1.9),"radio":Vector3(.72,.42,1.12),"arcade":Vector3(.72,.82,1.85),"billiard":Vector3(2.4,1.35,.86),"jukebox":Vector3(.9,.62,1.6),"coffin":Vector3(.72,2.05,.7),"skeleton":Vector3(.6,.4,1.9),"ghostcar":Vector3(1.2,1.6,1.2),"terrarium":Vector3(1.5,.7,1.8),"cages":Vector3(1.6,.7,1.6),"levers":Vector3(1.6,.6,1.35),"trophies":Vector3(1.4,.42,1.9),
	"reception":Vector3(2.3,.85,1.12),"keys":Vector3(1.1,.12,1.8),"luggage":Vector3(1.15,.6,.7),"trolley":Vector3(.95,.62,1.05),"checkin":Vector3(1.9,.95,2.15),"timetable":Vector3(2.3,.12,2.),
	"seats":Vector3(2.15,.62,.92),"booth":Vector3(1.7,.72,2.1),"vending":Vector3(.95,.78,1.85),"watercooler":Vector3(.36,.36,1.3),"scanner":Vector3(2.1,1.05,1.5),"gatearch":Vector3(1.1,.5,2.2),"postboxes":Vector3(1.6,.2,1.7),
	"hbed":Vector3(1.,2.1,.95),"curtain":Vector3(1.8,.14,1.85),"wheelchair":Vector3(.7,.95,1.),"optable":Vector3(1.1,2.,2.1),"monitor":Vector3(.52,.5,1.36),"xray":Vector3(2.,1.1,2.),"instruments":Vector3(.8,.46,.86),
	"labbench":Vector3(2.,.8,.94),"vaultbox":Vector3(1.4,.62,1.15),"mats":Vector3(1.9,1.2,.42),"weights":Vector3(1.6,1.2,1.35),"ballrack":Vector3(1.5,.46,1.1),"goalpost":Vector3(2.2,.6,1.5),
	"cubicle":Vector3(1.6,1.2,1.25),"copier":Vector3(.74,.66,1.1),"meeting":Vector3(2.6,1.05,.75),"whiteboard":Vector3(1.8,.1,2.),"server":Vector3(.68,.86,2.),"safe":Vector3(1.1,.95,1.75),"boxes":Vector3(1.7,.42,1.95),"judge":Vector3(2.4,1.,1.4),"dock":Vector3(1.,1.,1.05),
	"silver":Vector3(3.,.16,2.3),"stagebox":Vector3(3.2,1.5,2.4),"rowseats":Vector3(2.2,.95,1.1),"projector":Vector3(.95,.8,1.66),"popcorn":Vector3(1.05,.62,1.6),"costumes":Vector3(1.7,.52,1.75),"makeup":Vector3(1.2,.5,1.65),"glasscase":Vector3(1.05,.6,1.34),"statue":Vector3(.66,.66,1.8),"ropes":Vector3(1.6,.3,.95),
	"range":Vector3(1.75,.75,2.1),"sinks":Vector3(1.5,.66,1.3),"freezer":Vector3(1.8,.82,.86),"produce":Vector3(1.8,.82,1.05),"cart":Vector3(.62,.95,1.),"press":Vector3(1.6,1.3,2.1),"conveyor":Vector3(2.6,.72,1.05),"pallet":Vector3(1.2,1.,1.),"forklift":Vector3(1.1,2.2,2.1),
	"toolchest":Vector3(.82,.48,1.),"welder":Vector3(.56,.46,1.3),"engineblock":Vector3(1.1,.9,1.95),"hosereel":Vector3(.9,.26,1.6),"gearrack":Vector3(1.7,.36,2.),"lift":Vector3(2.6,1.7,2.3),"feed":Vector3(1.1,.72,.72),"harness":Vector3(1.4,.24,1.8),
	"sleepbag":Vector3(.78,1.9,.22),"campstove":Vector3(.74,.74,.3),"cans":Vector3(.9,.6,.13),"jugs":Vector3(1.05,.36,.46),"barrier":Vector3(1.6,.7,1.15),"covered":Vector3(.72,1.95,.3),"candles":Vector3(.6,.46,.25),"heap":Vector3(.95,.8,.36),
	"sofa":Vector3(2.,.88,.8),"armchair":Vector3(.88,.85,.85),"tv":Vector3(1.4,.45,.55),"books":Vector3(1.05,.36,1.95),"sideboard":Vector3(1.3,.45,.9),
	"stove":Vector3(.6,.6,.92),"counter":Vector3(1.8,.6,.92),"fridge":Vector3(.66,.66,1.75),"pantry":Vector3(.95,.45,2.),
	"bed":Vector3(1.6,2.05,.55),"cot":Vector3(.95,2.,.5),"wardrobe":Vector3(1.45,.6,2.05),"night":Vector3(.45,.4,.55),"dresser":Vector3(1.05,.45,.95),
	"desk":Vector3(1.25,.62,.76),"wc":Vector3(.42,.66,.8),"basin":Vector3(.62,.45,.9),"tub":Vector3(1.6,.74,.56),"shower":Vector3(.86,.86,2.),"washer":Vector3(.6,.6,.86),
	"shoes":Vector3(.9,.32,.95),"coats":Vector3(.8,.26,1.8),"shelf":Vector3(1.4,.45,2.),"crates":Vector3(.95,.8,1.1),"cabinet":Vector3(.9,.45,1.4),
	"till":Vector3(1.7,.62,1.02),"cooler":Vector3(1.2,.7,2.),"rack":Vector3(1.9,.5,1.75),"bench":Vector3(1.9,.7,.95),"tyres":Vector3(.72,.72,.95),"drum":Vector3(.6,.6,.9),
	"machine":Vector3(1.6,1.1,1.5),"hay":Vector3(1.5,1.,1.1),"trough":Vector3(1.7,.6,.6),"drugs":Vector3(1.,.42,1.9),"locker":Vector3(1.2,.5,1.9),"board":Vector3(2.4,.08,2.),
	"pew":Vector3(1.1,1.15,.76),"chair3":Vector3(1.7,.6,.85),"oven":Vector3(1.8,1.2,2.),"barber":Vector3(.75,1.1,1.25),"table":Vector3(1.,1.,.75),"radiator":Vector3(1.,.16,.62),
	"bunk":Vector3(.95,2.,1.75),"console":Vector3(1.8,.75,1.5),"maptable":Vector3(1.8,1.1,.92),"genset":Vector3(2.1,1.05,1.5),"cistern":Vector3(1.25,1.25,2.1),"gunrack":Vector3(1.4,.45,1.8),"ammo":Vector3(1.1,.7,.9),"suits":Vector3(1.2,.42,1.9),
	# Of PROJE EDEN alone (world/eden_rooms.gd).
	"growbed":Vector3(3.,1.05,1.5),"transmitter":Vector3(2.3,.8,2.05),"longtable":Vector3(2.6,1.7,.76)}
# What stands on the floor without being in the way.
const SOFT:=["board","radiator","keys","timetable","postboxes","whiteboard","silver","hosereel","cans","heap"]
# In the middle of a room, not against a wall.
const FREE:=["table","rack","pew","machine","maptable","gatearch","optable","labbench","cubicle","meeting","rowseats","glasscase","statue","produce","press","forklift","engineblock","lift","mats","campstove","billiard","ghostcar","growbed","longtable"]
# Always on the wall the seats look at.
const AHEAD:=["silver","stagebox"]

const KEEP:={
	"garden":["growbed","growbed","growbed","growbed","growbed","growbed","growbed","growbed","growbed","growbed","growbed","growbed","cistern","shelf","bench"],"seeds":["shelf","shelf","shelf","shelf","cabinet","crates","table"],
	"mess":["longtable","longtable","longtable","longtable","longtable","longtable","longtable","counter","counter","board","watercooler"],"berths":["bunk","bunk","bunk","bunk","bunk","bunk","bunk","bunk","bunk","bunk","bunk","bunk","locker","locker","locker"],
	"guard":["desk","locker","locker","suits","cot","cabinet"],"medward":["hbed","hbed","hbed","hbed","drugs","drugs","instruments","desk","basin","board"],"signal":["transmitter","console","desk","radio","server","cabinet","maptable"],
	"chief":["desk","books","books","cabinet","safe","armchair","floorlamp"],"workshop":["bench","bench","toolchest","welder","shelf","shelf","engineblock","drum"],
	"arcade":["arcade","arcade","arcade","arcade","billiard","jukebox","vending","arcade","arcade","seats","bin"],"ghost":["ghostcar","ghostcar","coffin","skeleton","skeleton","coffin","mirror","candles","curtain"],
	"reptile":["terrarium","terrarium","terrarium","terrarium","aquarium","aquarium","seats","potplant","bin"],"vet":["reception","seats","optable","cages","cages","drugs","basin","instruments"],
	"diner":["till","table","table","table","table","table","cooler","jukebox","potplant"],"clubhouse":["locker","locker","locker","locker","trophies","rowseats","ballrack","board","bin"],"kiosk":["counter","shelf","cooler","stool","crates"],
	"lobby":["reception","sofa","armchair","potplant","table","watercooler","potplant"],"lounge":["sofa","armchair","table","armchair","potplant","standclock","radio"],"checkout":["reception","keys","luggage","sofa","armchair","trolley","potplant"],
	"restaurant":["sideboard","table","table","table","table","table","table","potplant"],"bigkitchen":["range","sinks","range","counter","fridge","pantry","crates","freezer"],
	"checkin":["checkin","checkin","checkin","timetable","trolley","luggage","seats","ropes"],"security":["scanner","gatearch","desk","bin","seats","luggage"],"gate":["seats","seats","timetable","vending","seats","seats","luggage","bin"],
	"ticket":["booth","booth","timetable","seats","seats","luggage","vending"],"post":["booth","booth","postboxes","trolley","seats","crates"],
	"admission":["reception","seats","seats","wheelchair","watercooler","cabinet","seats"],"ward2":["hbed","hbed","hbed","hbed","curtain","monitor","basin","wheelchair"],"surgery":["optable","instruments","monitor","drugs","basin","cabinet"],"xray":["xray","desk","cabinet","curtain"],
	"lab":["board","labbench","labbench","labbench","labbench","cabinet","basin"],"gym":["mats","vaultbox","ballrack","goalpost","weights","ladder"],"weightroom":["weights","weights","mats","mirror","watercooler","ballrack"],
	"openplan":["cubicle","cubicle","cubicle","cubicle","cubicle","cubicle","copier","watercooler","cabinet","bin"],"meeting":["meeting","whiteboard","sideboard","potplant"],"servers":["server","server","server","server","desk","cabinet","server"],
	"strongroom":["safe","boxes","boxes","boxes","table","safe"],"courtroom":["judge","dock","pew","pew","pew","pew","pew","pew"],
	"auditorium":["silver","rowseats","rowseats","rowseats","rowseats","rowseats","rowseats","rowseats","rowseats"],"stagehall":["stagebox","rowseats","rowseats","rowseats","rowseats","rowseats","rowseats"],"projection":["projector","shelf","desk","crates","projector"],
	"foyer":["popcorn","till","sofa","ropes","seats","potplant","bin"],"dressing":["makeup","costumes","makeup","sofa","mirror","wardrobe"],"exhibit":["glasscase","glasscase","statue","glasscase","glasscase","statue","glasscase","ropes"],
	"hosebay":["gearrack","hosereel","toolchest","gearrack","bench","drum","ladder","tyres"],
	"living":["sofa","tv","armchair","books","sideboard","table","radiator"],
	"salon":["sofa","tv","stove","table","pantry"],
	"kitchen":["counter","fridge","stove","pantry","table"],
	"bed":["bed","wardrobe","night","night","dresser"],
	"bed2":["cot","wardrobe","desk","night"],
	"study":["desk","books","armchair","cabinet"],
	"bath":["wc","basin","shower","washer"],
	"wc":["wc","wc","basin","basin"],
	"hall":["shoes","coats"],"entry":["shoes","coats"],
	"store":["shelf","crates","shelf","crates"],
	"office":["desk","cabinet","shelf","chair3"],"archive":["shelf","shelf","shelf","cabinet"],
	"BAKKAL":["till","shelf","cooler","shelf","shelf","crates","rack","rack"],"FIRIN":["till","oven","shelf","crates"],"BERBER":["barber","barber","chair3","cabinet"],
	"KAFE":["till","table","table","table","cooler"],"ECZANE":["till","drugs","drugs","drugs","chair3"],"BANKA":["till","desk","chair3","cabinet","cabinet"],
	"MARKET":["till","cooler","cooler","freezer","shelf","shelf","crates","produce","cart","rack","rack","rack","rack"],"GIYIM":["till","dresser","shelf","shelf","rack","rack","rack"],"TEKNIK":["till","shelf","shelf","bench","cabinet","rack","crates"],"HIRDAVAT":["till","shelf","shelf","shelf","bench","crates","rack","rack"],
	"market":["till","till","cooler","cooler","cooler","freezer","freezer","shelf","shelf","crates","crates","cart","cart","produce","produce","rack","rack","rack","rack","rack","rack","rack","rack","rack","rack","rack","rack","rack","rack","rack","rack"],
	"garage":["bench","tyres","shelf","drum","lift","tyres","toolchest","engineblock","welder","drum","crates","shelf"],"mill":["press","machine","conveyor","press","machine","console","bench","shelf","toolchest","pallet","pallet","crates","drum","forklift","crates"],
	"barn":["hay","hay","trough","harness","feed","shelf","crates","hay","ladder"],"depot":["rack","rack","rack","rack","pallet","pallet","shelf","shelf","crates","pallet","crates","crates","drum","forklift","trolley"],"shed":["bench","shelf","crates","ladder","broom"],
	"class":["board","pew","pew","pew","pew","pew","pew","desk","cabinet"],"canteen":["counter","cooler","table","table","table"],
	"exam":["cot","desk","cabinet","basin"],"ward":["cot","cot","cot","night","night","cabinet"],"drugs":["drugs","drugs","drugs","desk"],
	"armory":["locker","crates","locker","crates","shelf"],"radio":["desk","cabinet","shelf","desk"],
	"waiting":["chair3","chair3","chair3","table","cooler","chair3"],"cell":["cot","wc"],"lockers":["locker","locker","locker","chair3"],"dorm":["cot","cot","cot","locker"],
	"reading":["books","books","books","table","books","books","table","books","chair3"],
	"command":["console","console","maptable","board","cabinet"],"quarters":["bunk","bunk","bunk","locker","locker"],"arsenal":["gunrack","gunrack","ammo","ammo","locker"],
	"medbay":["cot","cot","drugs","basin"],"decon":["shower","shower","suits","suits"],"plant":["genset","bench","drum","drum","cabinet"],"tanks":["cistern","cistern","crates"]}
# Under the ground: no windows, no daylight.
const BURIED:=["bunker","vault","eden"]

# The two small rooms behind a hall, where they are not an office and a store.
const ASIDE:={"diner":["store","bigkitchen"],"reptile":["lab","store"],"vet":["exam","store"],"arcade":["office","store"],"ghost":["office","dressing"],"clubhouse":["office","weightroom"]}
# What fills the middle of a large hall.
const MIDDLE:={"mill":["press","conveyor","machine","pallet","crates","conveyor","pallet"],"depot":["pallet","rack","pallet","crates","pallet","drum"],"garage":["engineblock","tyres","drum","lift"],"barn":["hay","feed","hay","crates"],"market":["produce","rack","freezer","rack"],"arcade":["arcade","billiard","arcade","arcade"],"ghost":["ghostcar","coffin","skeleton","candles","coffin"],"clubhouse":["mats","weights","rowseats","vaultbox","table"],"vet":["cages","optable","instruments"],"reptile":["terrarium","glasscase"],"diner":["table","table"]}
const PUBLIC:={
	"school":[["class","class","lab","office","class","class"],["canteen","wc","class","gym","office","class"]],
	"health":[["admission","exam","ward2","ward","exam","office"],["drugs","wc","ward2","surgery","store","ward"]],
	"police":[["office","office","meeting","lockers"],["cell","wc","cell","store"]],
	"townhall":[["office","meeting","office","office"],["archive","wc","openplan","office"]],
	"fire":[["hosebay","hosebay","lockers","office"],["dorm","wc","kitchen","store"]],
	"library":[["reading","reading","office","reading"],["archive","wc","reading","store"]],
	"station_hall":[["canteen","ticket","office","gate"],["office","wc","dorm","store"]],
	"barracks":[["dorm","dorm","dorm","dorm"],["armory","lockers","wc","canteen"]],
	"hq":[["office","radio","office","office"],["archive","wc","armory","dorm"]],
	"bunker":[["dorm","canteen","radio","dorm"],["armory","store","wc","store"]],
	# The last two: the lower floor, where one comes in.
	"vault":[["command","radio","arsenal","quarters","office","quarters"],["canteen","medbay","quarters","wc","archive","store"],["decon","lockers","store","garage","store","decon"],["plant","tanks","store","wc","store","plant"]],
	"airport":[["office","canteen","meeting","openplan"],["office","archive","servers","office"],["checkin","gate","checkin","canteen"],["security","store","wc","gate"]],
	"court":[["courtroom","waiting","office","archive"],["office","wc","meeting","cell"]],
	"university":[["class","lab","reading","class","office"],["canteen","wc","lab","office","archive"]],
	"post":[["post","waiting","office"],["store","wc","archive"]],
	"bank":[["office","meeting","openplan"],["archive","wc","office"],["BANKA","waiting"],["strongroom","wc","store"]],
	"carpark":[["garage","garage"],["garage","store"]],
	"sports":[["lockers","office","weightroom","waiting"],["wc","store","lockers","weightroom"],["gym","canteen","gym"],["lockers","wc","store"]],
	"cinema":[["lounge","office","lounge"],["projection","wc","office"],["foyer","KAFE","foyer"],["auditorium","wc","auditorium"]],
	"theatre":[["lounge","office","lounge"],["dressing","wc","store"],["foyer","KAFE","foyer"],["stagehall","wc","dressing"]],
	"museum":[["exhibit","archive","exhibit","office"],["exhibit","wc","store","exhibit"]],
	"office":[["openplan","office","archive","meeting"],["office","wc","openplan","canteen"],["lobby","office","KAFE"],["office","wc","servers"]],
	"tower":[["openplan","meeting","office","archive"],["openplan","wc","canteen","office"],["lobby","KAFE","lounge","office"],["servers","wc","store","office"]],
	"hospital":[["ward2","exam","ward2","ward","office"],["ward2","wc","drugs","surgery","store"],["admission","exam","waiting","drugs","office"],["xray","wc","canteen","store","exam"]],
	"mall":[["GIYIM","TEKNIK","GIYIM"],["KAFE","store","wc"],["MARKET","GIYIM","ECZANE"],["HIRDAVAT","store","KAFE"]],
	# The last two: the ground floor.
	"hotel":[["bed","bed","bed"],["bed","bath","bed","store"],["checkout","restaurant","office","lounge"],["bigkitchen","wc","store","office"]],
	"otogar":[["ticket","canteen","office","gate"],["office","wc","store","gate"]]}

# Where the floor of a storey is above the ground at the middle of the building.
static func level(s:Dictionary,f:int)->float:
	return FLOOR+(0. if f<=0 else s.h0+(f-1)*s.fh)

static func core(s:Dictionary)->float:
	if s.floors<2 or not s.use in ["flat","house","public"]:return NAN
	return 0. if s.w>12. or s.use=="public" else (s.w*.5-OUTER-CORE*.5)*s.side

# {"x": left edge, "side", "a": lower end, "b": upper end}, along z.
static func flight(s:Dictionary)->Dictionary:
	var c=core(s)
	if is_nan(c):return {}
	var fs=-1. if s.w>12. or s.use=="public" else s.side
	var back=-s.d*.5+OUTER
	return {"x":c+fs*CORE*.5-(FLIGHT if fs>0. else 0.),"side":fs,"a":back+LANDING+RUN,"b":back+LANDING}

# The ways in: [{"x","z","n": outwards,"w","k","room": number of the part it opens to}].
static func outs(s:Dictionary)->Array:
	var out=[]
	if s.kind=="eden":return out
	var hd=s.d*.5
	var hw=s.w*.5
	var c=core(s)
	match s.use:
		"flat":
			out.append({"x":c,"z":hd,"n":Vector2.DOWN,"w":1.2,"k":"core"})
			for part in 2:
				var span=side_of(s,part)
				if span.y-span.x>2.4 and s.shops[part]!="":out.append({"x":(span.x+span.y)*.5,"z":hd,"n":Vector2.DOWN,"w":1.2,"k":"shop"})
		"house":
			if s.floors>1:
				var f=flight(s)
				out.append({"x":c-f.side*FLIGHT*.4,"z":hd,"n":Vector2.DOWN,"w":DOOR,"k":"home"})
			else:out.append({"x":(hw-OUTER-1.1)*s.side,"z":hd,"n":Vector2.DOWN,"w":DOOR,"k":"home"})
		"hut":out.append({"x":-hw*.38*s.side,"z":hd,"n":Vector2.DOWN,"w":DOOR,"k":"home"})
		"public":out.append({"x":c if not is_nan(c) else 0.,"z":hd,"n":Vector2.DOWN,"w":1.7,"k":"public"})
		"hall" when s.has("front"):out.append({"x":0.,"z":hd,"n":Vector2.DOWN,"w":1.5 if s.w>6. else 1.1,"k":"show"})
		"hall":out.append({"x":0. if s.kind=="market" else -hw*.42,"z":hd,"n":Vector2.DOWN,"w":2. if s.kind=="market" else 1.1,"k":"market" if s.kind=="market" else "side"})
	return out

# Inner extent along x of the left (0) and right (1) part beside the stairwell.
static func side_of(s:Dictionary,part:int)->Vector2:
	var c=core(s)
	var hw=s.w*.5-OUTER
	return Vector2(-hw,c-CORE*.5) if part==0 else Vector2(c+CORE*.5,hw)

static func room(p:Dictionary,kind:String,x0:float,z0:float,x1:float,z1:float)->int:
	p.rooms.append({"k":kind,"r":Rect2(x0,z0,x1-x0,z1-z0)})
	return p.rooms.size()-1

# at: where along the shared wall, NAN for a place of its own; open: no wall at all.
static func link(p:Dictionary,a:int,b:int,at:=NAN,open:=false):
	p.links[Vector2i(mini(a,b),maxi(a,b))]=[at,open]

# The rooms alone, which is all the outside needs.
static func rooms(s:Dictionary,f:int)->Dictionary:
	var p={"rooms":[],"links":{},"f":f}
	if s.kind=="eden":
		Eden.rooms(p,s)
		return p
	var hw=s.w*.5-OUTER
	var hd=s.d*.5-OUTER
	match s.use:
		"flat":
			var stairs=room(p,"core",core(s)-CORE*.5,-hd,core(s)+CORE*.5,hd)
			for part in 2:
				var x=side_of(s,part)
				if x.y-x.x<2.4:continue
				if f==0 and s.shops[part]!="":
					var deep=-hd+minf(3.4,s.d*.3)
					var shop=room(p,s.shops[part],x.x,deep,x.y,hd)
					var back=room(p,"store",x.x,-hd,x.y,deep)
					link(p,shop,back)
				else:home(p,s,x.x,-hd,x.y,hd,stairs,part,false)
		"house":
			if s.floors>1:
				var part=0 if s.side>0. else 1
				var stairs=room(p,"core",core(s)-CORE*.5,-hd,core(s)+CORE*.5,hd)
				var x=side_of(s,part)
				home(p,s,x.x,-hd,x.y,hd,stairs,part,true)
			else:
				var h0=-.55
				var h1=.65
				var hall=room(p,"hall",-hw,h0,hw,h1)
				var split=hw-2.2 if s.side>0. else -hw+2.2
				var entry=room(p,"entry",split if s.side>0. else -hw,h1,hw if s.side>0. else split,hd)
				link(p,hall,entry,NAN,true)
				row(p,[["living",1.]] if s.w<10. else [["bed2",1.],["living",1.55]],-hw if s.side>0. else split,h1,split if s.side>0. else hw,hd,hall)
				row(p,[["kitchen",1.1],["bath",.78],["bed",1.35]] if s.w<9.7 else [["kitchen",1.1],["bath",.75],["bed",1.25],["bed2",1.]],-hw,-hd,hw,h0,hall)
		"hut":
			var x=(-hw+2.*hw*(.6 if s.side>0. else .4))
			var z=-hd+2.3
			var living=room(p,"salon",-hw if s.side>0. else x,z,x if s.side>0. else hw,hd)
			var bed=room(p,"bed",x if s.side>0. else -hw,z,hw if s.side>0. else x,hd)
			var cook=room(p,"kitchen",-hw if s.side>0. else x,-hd,x if s.side>0. else hw,z)
			var bath=room(p,"bath",x if s.side>0. else -hw,-hd,hw if s.side>0. else x,z)
			link(p,living,bed)
			link(p,living,cook)
			link(p,cook,bath)
		"public":
			var c=0.
			var lobby=room(p,"core",c-CORE*.5,-hd,c+CORE*.5,hd)
			var lists=PUBLIC[s.kind]
			if f==0 and lists.size()>2:lists=lists.slice(2)
			for part in 2:
				var x=Vector2(-hw,c-CORE*.5) if part==0 else Vector2(c+CORE*.5,hw)
				var hall=room(p,"hall",x.x,-1.05,x.y,1.05)
				link(p,lobby,hall,NAN,true)
				var n=maxi(1,roundi((x.y-x.x)/{"school":4.6,"mall":6.2,"carpark":7.,"museum":6.,"university":4.6,"theatre":5.6,"cinema":5.,"sports":5.6,"office":4.2,"tower":4.2}.get(s.kind,3.7)))
				var front=[]
				var back=[]
				for k in n:
					front.append([lists[0][(k+part*n+f*2)%lists[0].size()],1.])
					back.append([lists[1][(k+part*n+f*2)%lists[1].size()],1.])
				row(p,front,x.x,1.05,x.y,hd,hall)
				row(p,back,x.x,-hd,x.y,-1.05,hall)
		_:
			if s.w>9. and s.d>8.5 and s.kind!="barn":
				var z=-hd+3.
				var x=-hw+3.4
				var main=room(p,s.kind,-hw,z,hw,hd)
				var side=ASIDE.get(s.kind,["office","store"])
				var office=room(p,side[0],-hw,-hd,x,z)
				var back=room(p,side[1],x,-hd,hw,z)
				link(p,main,office)
				link(p,main,back,NAN,s.w<13.)
			else:room(p,s.kind,-hw,-hd,hw,hd)
	return p

# Rooms side by side between two walls, each with a door to the passage.
static func row(p:Dictionary,kinds:Array,x0:float,z0:float,x1:float,z1:float,hall:int):
	var sum=0.
	for k in kinds:sum+=k[1]
	var x=x0
	for k in kinds:
		var to=x+(x1-x0)*k[1]/sum
		link(p,hall,room(p,k[0],x,z0,to,z1))
		x=to

# One dwelling beside a stairwell. Narrow ones run front to back along a strip of passage;
# wide ones have the passage across the middle.
static func home(p:Dictionary,s:Dictionary,x0:float,z0:float,x1:float,z1:float,stairs:int,part:int,whole:bool):
	var w=x1-x0
	var at=s.d*.026
	if w<5.9 and s.d>10.4:
		var front=z1-4.1
		var back=z0+3.5
		var hx=Vector2(x1-1.25,x1) if part==0 else Vector2(x0,x0+1.25)
		var wx=Vector2(x0,x1-1.25) if part==0 else Vector2(x0+1.25,x1)
		var hall=room(p,"hall",hx.x,back,hx.y,front)
		link(p,stairs,hall,at)
		link(p,hall,room(p,"living",x0,front,x1,z1))
		var z=lerpf(back,front,.45)
		link(p,hall,room(p,"kitchen",wx.x,z,wx.y,front))
		link(p,hall,room(p,"bath",wx.x,back,wx.y,z))
		link(p,hall,room(p,"bed",x0,z0,x1,back))
		return
	var hall=room(p,"hall",x0,at-.62,x1,at+.63)
	link(p,stairs,hall,at)
	var front=[["living",1.35],["bed2",1.]] if w>6.4 else [["living",1.]]
	var back=[["kitchen",1.],["bath",.7],["bed",1.25]] if w>6.4 else [["kitchen",1.],["bed",1.2]]
	if whole:
		if p.f==0:
			front=[["living",1.]] if w<7.4 else [["living",1.6],["study",1.]]
			back=[["kitchen",1.2],["wc",.6]] if w<6.4 else [["kitchen",1.3],["wc",.6],["store",.8]]
		else:
			front=[["bed",1.2],["bed2",1.]] if w>5. else [["bed",1.]]
			back=[["bath",.75],["bed2",1.]]
	elif w<=6.4:back=[["kitchen",1.],["bath",.7],["bed",1.2]] if w>5.9 else back
	if part==1:
		front.reverse()
		back.reverse()
	row(p,front,x0,at+.63,x1,z1,hall)
	row(p,back,x0,z0,x1,at-.62,hall)

# Windows of a floor: [{"side": 0 front, 1 right, 2 back, 3 left, "u": along that side to the
# right as seen from outside, "w","h","y": sill,"k","room"}].
const PANE:={"living":[1.9,1.5,.8],"salon":[1.3,1.2,.9],"kitchen":[1.2,1.15,1.],"bed":[1.5,1.4,.85],"bed2":[1.3,1.4,.85],"study":[1.4,1.4,.85],"bath":[.6,.55,1.6],"wc":[.6,.55,1.6],
	"core":[.9,1.3,.9],"class":[1.9,1.6,.85],"office":[1.5,1.4,.9],"reading":[1.5,1.9,.8],"store":[.8,.5,1.7],"cell":[.6,.4,1.9],"entry":[.5,.9,1.2]}
static func windows(s:Dictionary,p:Dictionary)->Array:
	var out=[]
	var hw=s.w*.5-OUTER
	var hd=s.d*.5-OUTER
	if s.kind in BURIED:return out
	var ways=outs(s) if p.f==0 else []
	for k in p.rooms.size():
		var q=p.rooms[k]
		var r:Rect2=q.r
		if q.k=="hall":continue
		var high=s.use=="hall"
		var pane=PANE.get(q.k,[2.,.7,2.2] if high else [1.5,1.4,.9])
		for side in 4:
			if side==1 and s.right or side==3 and s.left:continue
			var on=[absf(r.end.y-hd),absf(r.end.x-hw),absf(r.position.y+hd),absf(r.position.x+hw)][side]<.01
			if not on:continue
			# A room with light from the front or back needs none from the side, except in houses.
			if side%2==1 and not s.use in ["house","hut","hall"]:continue
			if side%2==1 and q.k=="core":continue
			var from=r.position.x if side%2==0 else r.position.y
			var size=r.size.x if side%2==0 else r.size.y
			var shop=p.f==0 and s.use=="flat" and side==0 and q.k in s.shops
			if shop:continue
			var every=2.9 if q.k in ["class","reading","office"] else (3.6 if high else 4.6)
			var n=maxi(1,int(size/every))
			if side%2==1:n=1 if s.use!="hall" else n
			for j in n:
				var u=from+size*(j+.5)/n
				var w=minf(pane[0],size/n-.5)
				if w<.35:continue
				var blocked=false
				for o in ways:
					if side==0 and absf(o.x-u)<(o.w+w)*.5+.15:blocked=true
				if side==0 and high:blocked=true
				if q.k=="core" and side==2 and p.f==0:blocked=true
				if blocked:continue
				# Seen from outside, right runs along x on the front and against it on the back.
				var seen=u if side in [0,3] else -u
				var kind="window"
				# None right above a shop: the slab would hang before its sign.
				if side==0 and p.f>0 and s.balcony and q.k in ["living","bed"] and not (p.f==1 and s.use=="flat" and s.shops[0 if u<core(s) else 1]!=""):kind="balcony"
				elif side==2 and p.f>0 and s.balcony and q.k=="kitchen" and s.use=="flat":kind="balcony"
				out.append({"side":side,"u":seen,"w":w,"h":pane[1],"y":pane[2],"k":kind,"room":k})
	return out

# --- Inside -----------------------------------------------------------------------------

# Everything about a floor: rooms, "walls" [x0,z0,x1,z1,room on one side,room on the other or -1],
# "doors" [{"x","z","axis": 0 along x,"w","out": number of the way in or -1}], "things"
# [{"k","p","t": quarter turns,"r": the ground it covers}] and "panes".
# kin: with what tells of its people (world/kin.gd); houses had none of that at first.
static func plan(s:Dictionary,f:int,kin:=true)->Dictionary:
	var p=rooms(s,f)
	p.walls=[]
	p.doors=[]
	p.things=[]
	p.panes=windows(s,p)
	divide(p,s)
	furnish(p,s)
	for k in p.rooms.size():open_up(p,k)
	enrich(p,s,kin)
	return p

static func divide(p:Dictionary,s:Dictionary):
	var n=p.rooms.size()
	for a in n:
		var ra:Rect2=p.rooms[a].r
		for b in range(a+1,n):
			var rb:Rect2=p.rooms[b].r
			for axis in 2:
				# axis 1: the wall runs along z.
				var touch=NAN
				var i=0 if axis==1 else 1
				if absf(ra.end[i]-rb.position[i])<.01:touch=ra.end[i]
				elif absf(rb.end[i]-ra.position[i])<.01:touch=rb.end[i]
				if is_nan(touch):continue
				var from=maxf(ra.position[1-i],rb.position[1-i])
				var to=minf(ra.end[1-i],rb.end[1-i])
				if to-from<.05:continue
				var way=p.links.get(Vector2i(a,b))
				if way==null:wall(p,axis,touch,from,to,a,b)
				elif not way[1]:
					var width=minf(DOOR,to-from-.12)
					var at=way[0]
					# Off the middle, so a wall is left to put something against.
					if is_nan(at):at=from+width*.5+.12 if (a*7+b*3+int(s.seed))%2==0 else to-width*.5-.12
					at=clampf(at,from+width*.5+.06,to-width*.5-.06)
					wall(p,axis,touch,from,at-width*.5,a,b)
					wall(p,axis,touch,at+width*.5,to,a,b)
					p.doors.append({"x":touch if axis==1 else at,"z":at if axis==1 else touch,"axis":axis,"w":width,"out":-1})
	# The outer walls, room by room, with the ways in left open.
	var ways=outs(s) if p.f==0 else []
	var hw=s.w*.5
	var hd=s.d*.5
	for a in n:
		var r:Rect2=p.rooms[a].r
		for side in 4:
			if [absf(r.end.y-hd+OUTER),absf(r.end.x-hw+OUTER),absf(r.position.y+hd-OUTER),absf(r.position.x+hw-OUTER)][side]>.01:continue
			var axis=side%2
			var at=[hd,hw,-hd,-hw][side]
			at-=signf(at)*OUTER*.5
			var from=r.position.x if axis==0 else r.position.y
			var to=from+(r.size.x if axis==0 else r.size.y)
			# Corners belong to the front and the back.
			if axis==0:
				if absf(from+hw-OUTER)<.01:from=-hw
				if absf(to-hw+OUTER)<.01:to=hw
			var x=from
			if side==0:
				for k in ways.size():
					var o=ways[k]
					if o.x<from or o.x>to:continue
					wall(p,axis,at,x,o.x-o.w*.5,a,-1)
					x=o.x+o.w*.5
					p.doors.append({"x":o.x,"z":at,"axis":0,"w":o.w,"out":k})
			wall(p,axis,at,x,to,a,-1)

static func wall(p:Dictionary,axis:int,at:float,from:float,to:float,a:int,b:int):
	if to-from<.02:return
	if axis==1:p.walls.append([at,from,at,to,a,b])
	else:p.walls.append([from,at,to,at,a,b])

static func furnish(p:Dictionary,s:Dictionary):
	var rng=RandomNumberGenerator.new()
	rng.seed=hash(Vector3i(s.seed,p.f,77))
	var taken=[]
	for d in p.doors:
		var half=Vector2(d.w*.5+.08,.78) if d.axis==0 else Vector2(.78,d.w*.5+.08)
		taken.append(Rect2(Vector2(d.x,d.z)-half,half*2.))
	var f=flight(s)
	if not f.is_empty():
		var c=core(s)
		taken.append(Rect2(c-CORE*.5,-s.d*.5,CORE,s.d))
	for k in p.rooms.size():
		var q=p.rooms[k]
		for name in KEEP.get(q.k,[]):
			# Some of it went long ago.
			if rng.randf()<.1:continue
			if name in FREE and stand(p,q.r,taken,rng,name,k):continue
			against(p,q.r,taken,rng,name,k)

# What makes each of them somebody's: small things of its own, and the signs of how it ended.
# They come after everything else, so what stood there before keeps its number.
const EXTRA:={
	"living":[2,["potplant","floorlamp","standclock","toybox","piano","aquarium","radio","basket","sewing"]],"salon":[2,["woodstove","basket","potplant","sewing","stool","radio"]],"bed":[2,["mirror","crib","stool","sewing","floorlamp","basket"]],
	"bed2":[2,["toybox","crib","stool","mirror","floorlamp","luggage"]],"study":[2,["floorlamp","potplant","standclock","bin","radio"]],"kitchen":[2,["bin","stool","broom","woodstove","basket","jugs"]],"bath":[1,["basket","washtub","stool"]],
	"hall":[1,["mirror","potplant","standclock"]],"entry":[1,["mirror","pram","basket","broom"]],"store":[2,["ladder","broom","bike","washtub","pram","luggage","jugs"]],"office":[2,["bin","potplant","watercooler","copier","floorlamp"]],
	"class":[1,["bin","potplant","broom"]],"canteen":[2,["vending","bin","watercooler"]],"waiting":[2,["vending","potplant","bin","luggage"]],"reading":[2,["floorlamp","potplant","bin","copier"]],"exam":[1,["bin","wheelchair","instruments"]],"ward":[1,["wheelchair","monitor","curtain"]],
	"archive":[1,["ladder","copier","bin"]],"BAKKAL":[1,["freezer","produce","broom"]],"KAFE":[2,["potplant","bin","ropes","radio"]],"BERBER":[1,["mirror","broom","potplant"]],"GIYIM":[2,["mirror","costumes","luggage"]],"TEKNIK":[1,["server","radio"]],
	"HIRDAVAT":[2,["ladder","toolchest","washtub"]],"BANKA":[1,["potplant","ropes","watercooler"]],"ECZANE":[1,["seats","potplant"]],"FIRIN":[1,["pallet","stool","broom"]],"dorm":[1,["basket","stool","radio"]],"lockers":[1,["bin","basket","stool"]],
	"barn":[1,["washtub","broom"]],"garage":[1,["bin","ladder","bike"]]}
const ONCE:=["standclock","piano","aquarium","sewing","crib","pram","bike","woodstove","radio","toybox"]
const Tales=preload("res://world/tales.gd")
const Kin=preload("res://world/kin.gd")
static func enrich(p:Dictionary,s:Dictionary,kin:=true):
	if s.kind in BURIED and s.kind!="eden":return
	var extra=EXTRA if s.kind!="eden" else Eden.EXTRA
	var middle=MIDDLE if s.kind!="eden" else Eden.MIDDLE
	var rng=RandomNumberGenerator.new()
	rng.seed=hash(Vector3i(s.seed,p.f,6767))
	var taken=[]
	for d in p.doors:
		var half=Vector2(d.w*.5+.12,.86) if d.axis==0 else Vector2(.86,d.w*.5+.12)
		taken.append(Rect2(Vector2(d.x,d.z)-half,half*2.))
	if not flight(s).is_empty():taken.append(Rect2(core(s)-CORE*.5,-s.d*.5,CORE,s.d))
	for t in p.things:
		if t.k in SOFT:continue
		taken.append(t.r.grow(.03))
		taken.append(front_of(t.r,t.t,.42))
	var since=p.things.size()
	# From this number on nothing is in saves of older versions.
	p.since=since
	var had={}
	# What belongs to the people comes first and once.
	for k in p.rooms.size():
		for name in Kin.pieces(s,p.rooms[k].k) if kin else []:
			if had.has(name) or p.things.any(func(t):return t.k==name):continue
			if against(p,p.rooms[k].r,taken,rng,name,k):had[name]=true
	for k in p.rooms.size():
		var q=p.rooms[k]
		# Nobody left that place in a hurry: nobody left it.
		var more=Tales.signs(s,q.k,rng) if s.kind!="eden" else []
		if extra.has(q.k):
			var list=extra[q.k][1].duplicate()
			var n=rng.randi_range(extra[q.k][0]-1,extra[q.k][0]+(1 if q.r.get_area()>14. else 0))
			for i in n:
				var name=list.pop_at(rng.randi_range(0,list.size()-1))
				# One clock or piano to a floor.
				if name in ONCE:
					if had.has(name):continue
					had[name]=true
				more.append(name)
		if middle.has(q.k):
			# The floor of a hall is used, not only its walls.
			for i in int(q.r.get_area()/9.) if s.kind!="eden" else middle[q.k].size():
				var name=middle[q.k][i%middle[q.k].size()]
				if not stand(p,q.r,taken,rng,name,k):against(p,q.r,taken,rng,name,k)
		# Nothing is put down in a passage.
		var narrow=q.r.size[q.r.size.min_axis_index()]<1.8
		for name in more:
			if narrow and not name in SOFT:continue
			if name in FREE and stand(p,q.r,taken,rng,name,k):continue
			against(p,q.r,taken,rng,name,k)
	for k in p.rooms.size():open_up(p,k,since)

# Every door of a room can be walked to from the others, and most of its floor from any
# door: what stands in between goes.
const GRID:=.2
static func open_up(p:Dictionary,k:int,since:=0):
	var area:Rect2=p.rooms[k].r
	var entries=[]
	for d in p.doors:
		for side in [-.45,.45]:
			var q=Vector2(d.x,d.z)+(Vector2(0,side) if d.axis==0 else Vector2(side,0))
			if area.has_point(q):entries.append(Vector2i((q-area.position)/GRID))
	# Rooms that run into each other without a wall: the end of the gap away from the stairs.
	for way in p.links:
		if not p.links[way][1] or (way.x!=k and way.y!=k):continue
		var o:Rect2=p.rooms[way.y if way.x==k else way.x].r
		var both=area.grow(.4).intersection(o.grow(.4))
		if both.size.x>both.size.y:entries.append(Vector2i((Vector2(both.end.x-.95,clampf(both.get_center().y,area.position.y+.35,area.end.y-.35))-area.position)/GRID))
		else:entries.append(Vector2i((Vector2(clampf(both.get_center().x,area.position.x+.35,area.end.x-.35),both.end.y-.95)-area.position)/GRID))
	if entries.is_empty():return
	var nx=int(area.size.x/GRID)+1
	var ny=int(area.size.y/GRID)+1
	# A little more than he is wide: a gap that only just lets him through feels shut.
	var body=.3 if since==0 and p.rooms[k].k!="market" else .38
	for attempt in (14 if since==0 else 70):
		var cells=PackedByteArray()
		cells.resize(nx*ny)
		for i in p.things.size():
			var t=p.things[i]
			if t.room!=k or t.k in SOFT:continue
			var a=((t.r.position-area.position-Vector2.ONE*body)/GRID).ceil()
			var b=((t.r.end-area.position+Vector2.ONE*body)/GRID).floor()
			for y in range(maxi(0,int(a.y)),mini(ny-1,int(b.y))+1):
				for x in range(maxi(0,int(a.x)),mini(nx-1,int(b.x))+1):cells[y*nx+x]=1
		var stack=[entries[0]]
		while not stack.is_empty():
			var c:Vector2i=stack.pop_back()
			if c.x<1 or c.y<1 or c.x>=nx-1 or c.y>=ny-1 or cells[c.y*nx+c.x]!=0:continue
			cells[c.y*nx+c.x]=2
			stack.append(c+Vector2i.RIGHT)
			stack.append(c+Vector2i.LEFT)
			stack.append(c+Vector2i.UP)
			stack.append(c+Vector2i.DOWN)
		var shut=entries.filter(func(e):return cells[e.y*nx+e.x]!=2)
		if shut.is_empty():
			# A door that opens into a corner behind the furniture is no way in.
			var reached=0
			var beyond=0
			var next=Vector2i.ZERO
			var far=INF
			for y in range(1,ny-1):
				for x in range(1,nx-1):
					if cells[y*nx+x]==2:reached+=1
					elif cells[y*nx+x]==0:
						beyond+=1
						var d=Vector2(entries[0]).distance_squared_to(Vector2(x,y))
						if d<far:
							far=d
							next=Vector2i(x,y)
			if beyond<=reached*(.6 if since==0 else .25):
				# What was added must be of use: nothing nobody can get to.
				if since>0:
					for i in range(p.things.size()-1,since-1,-1):
						var t=p.things[i]
						if t.room!=k or t.k in SOFT:continue
						var a=((t.r.position-area.position-Vector2.ONE*.55)/GRID).ceil()
						var b=((t.r.end-area.position+Vector2.ONE*.55)/GRID).floor()
						var near=false
						for y in range(maxi(0,int(a.y)),mini(ny-1,int(b.y))+1):
							for x in range(maxi(0,int(a.x)),mini(nx-1,int(b.x))+1):near=near or cells[y*nx+x]==2
						if not near:p.things.remove_at(i)
				return
			shut=[next]
		# The nearest thing to a door that leads nowhere.
		var worst=-1
		var least=INF
		for i in range(since,p.things.size()):
			var t=p.things[i]
			if t.room!=k or t.k in SOFT:continue
			for e in [entries[0],shut[0]]:
				var q=area.position+Vector2(e)*GRID
				var d=q.distance_to(q.clamp(t.r.position,t.r.end))
				if d<least:
					least=d
					worst=i
		if worst<0:return
		p.things.remove_at(worst)

static func against(p:Dictionary,area:Rect2,taken:Array,rng:RandomNumberGenerator,name:String,k:int)->bool:
	var size:Vector3=SIZE[name]
	var r=area.grow(-INNER*.5-.02)
	var first=rng.randi_range(0,3)
	for turn in 4:
		var t=(first+turn)%4 if not name in AHEAD else 0
		var along=r.size.x if t%2==0 else r.size.y
		var deep=r.size.y if t%2==0 else r.size.x
		var free=along-size.x
		if free<0. or deep<size.y+(.62 if not name in SOFT else 0.):continue
		var steps=int(free/.3)+1
		var flip=rng.randf()<.5
		for i in steps:
			var off=minf(free,i*.3)
			if flip:off=free-off
			var g:Rect2
			match t:
				0:g=Rect2(r.position.x+off,r.position.y,size.x,size.y)
				1:g=Rect2(r.position.x,r.position.y+off,size.y,size.x)
				2:g=Rect2(r.position.x+off,r.end.y-size.y,size.x,size.y)
				3:g=Rect2(r.end.x-size.y,r.position.y+off,size.y,size.x)
			if clear(g,taken):
				taken.append(g.grow(.03))
				# Somebody has to be able to stand in front of it.
				if not name in SOFT:taken.append(front_of(g,t,.45))
				p.things.append({"k":name,"p":g.get_center(),"t":t,"r":g,"room":k})
				return true
	return false

static func front_of(g:Rect2,t:int,deep:float)->Rect2:
	match t:
		0:return Rect2(g.position.x,g.end.y,g.size.x,deep)
		1:return Rect2(g.end.x,g.position.y,deep,g.size.y)
		2:return Rect2(g.position.x,g.position.y-deep,g.size.x,deep)
	return Rect2(g.position.x-deep,g.position.y,deep,g.size.y)

static func stand(p:Dictionary,area:Rect2,taken:Array,rng:RandomNumberGenerator,name:String,k:int)->bool:
	var size:Vector3=SIZE[name]
	var r=area.grow(-.95)
	var t=0 if r.size.x*(1. if name!="rack" else 1.2)>r.size.y else 1
	if name in ["pew","rowseats","labbench"]:t=0
	var g=Vector2(size.x,size.y) if t==0 else Vector2(size.y,size.x)
	if r.size.x<g.x or r.size.y<g.y:return false
	# In rows from one corner, so shops and classrooms look laid out.
	var gap=Vector2(.12 if t==0 else .95,.95 if t==0 else .12) if name=="rack" else Vector2(.75,.7)
	var nx=int((r.size.x-g.x)/(g.x+gap.x))+1
	var nz=int((r.size.y-g.y)/(g.y+gap.y))+1
	var spare=r.size-Vector2(nx*(g.x+gap.x)-gap.x,nz*(g.y+gap.y)-gap.y)
	for j in nz:
		for i in nx:
			var c=Rect2(r.position+spare*.5+Vector2(i*(g.x+gap.x),j*(g.y+gap.y)),g)
			if not clear(c,taken):continue
			taken.append(c)
			taken.append(c.grow_individual(0.,.0,0.,.35) if t==0 else c.grow_individual(0.,0.,.35,0.))
			p.things.append({"k":name,"p":c.get_center(),"t":t,"r":c,"room":k})
			return true
	return false

static func clear(g:Rect2,taken:Array)->bool:
	for o in taken:
		if g.intersects(o):return false
	return true
