extends Node3D
# Keeping food: roasting over the fire, salt, and racks where strips of meat and fish dry.
# Everything spoils by how warm it lies; frost keeps it.
const L=preload("res://world/land.gd")
const Items=preload("res://life/items.gd")
const Batch=preload("res://world/batch.gd")
const ROAST:={"meat":"cooked_meat","small_meat":"cooked_meat","fish":"cooked_fish","mushroom":"grilled","chestnut":"roasted","potato":"baked_potato","pumpkin":"baked_pumpkin","egg":"baked_egg"}
# So many of these at a time; the rest is kept.
const FEW:={"potato":6,"pumpkin":1,"egg":6}
const SALTED:={"meat":"salted_meat","fish":"salted_fish"}
const DRIED:={"meat":"jerky","salted_meat":"jerky","fish":"dried_fish","salted_fish":"dried_fish","mushroom":"dried_mushroom","apple":"dried_apple"}
# Hours in fair dry weather, and how much one rack holds, kilograms.
const DRY_HOURS:=30.
const RACK:=9.

var life
var game
# {"p","turn","things":[{"item","done"}]}
var racks=[]
var nodes={}
var owed:=0.

func setup(to):
	life=to
	game=to.game

func clear():
	racks=[]
	show_all()

func unpack(from:Dictionary):
	racks=from.get("racks",[])
	for k in nodes:nodes[k].queue_free()
	nodes={}
	show_all()

func pack()->Dictionary:
	return {"racks":racks}

func discs()->Array:
	var out=[]
	for r in racks:
		var way=Vector2.from_angle(r.turn)
		for s in [-.8,.8]:out.append(Vector3((r.p+way*s).x,(r.p+way*s).y,.12))
	return out

func rack_at(p:Vector2,reach:=1.6):
	var best=null
	for r in racks:
		var way=Vector2.from_angle(r.turn)
		var d=p.distance_to(Geometry2D.get_closest_point_to_segment(p,r.p-way*.8,r.p+way*.8))
		if d<reach:
			reach=d
			best=r
	return best

# --- Spoiling ---------------------------------------------------------------------------

# How fast it goes off against 15 degrees.
static func pace(air:float)->float:
	return clampf(pow(2.,(air-15.)/9.),.03,3.)

func keep(list:Array,days:float,rate:float):
	for i in list:
		if i.has("born") and Items.DEF[i.id].has("days"):i.born+=days*(1.-rate)

func age(h:float):
	owed+=h
	if owed<.5:return
	var hours=owed
	owed=0.
	var air=game.climate.air_at(game.felt_chill)
	var rate=pace(life.around().air)
	keep(life.bag,hours/24.,lerpf(rate,1.,.3))
	for q in life.piles:keep(q.things,hours/24.,pace(air))
	for k in life.builds.pieces:
		var q=life.builds.pieces[k]
		if q.has("store"):keep(q.store,hours/24.,.12 if q.kind=="fridge" and life.power.current(k) else pace(lerpf(air,game.climate.mean_air(life.time),.5))*.85)
	for c in life.cars.list:keep(c.trunk,hours/24.,pace(air))
	for c in life.wild.dead:c.day+=hours/24.*(1.-pace(air))
	for t in life.hunt.traps:
		if t.caught!=null:t.caught.day+=hours/24.*(1.-pace(air))
	for r in racks:dry(r,hours,air)
	# Old carcasses are gone in a few days.
	for c in life.wild.dead.duplicate():
		if life.time-c.day>5.:life.wild.dead.erase(c)

func dry(r:Dictionary,hours:float,air:float):
	var w=game.weather
	var roof=life.builds.cover_at(r.p)
	var wet=w.rain*(1.-roof)
	var smoke=0.
	for f in life.fires.list:
		if f.lit and f.p.distance_to(r.p)<3.6:smoke=1.
	var speed=(.35+.03*clampf(air,-5.,30.)+.3*minf(1.,w.gust+absf(w.wind.x))+.25*game.climate.sun*(1.-game.climate.cloud)+.9*smoke)*(1.-minf(1.,wet*3.))
	var before=look(r)
	for t in r.things:
		if not DRIED.has(t.item.id):continue
		t.done=snappedf(minf(1.,t.done+hours/DRY_HOURS*speed*(1.35 if t.item.id.begins_with("salted") else 1.)),.0001)
		# As it loses water it keeps better; salt and smoke help as well.
		var rate=pace(air)*(1.-.8*t.done)*(.45 if smoke>0. else .8)
		if t.item.has("born"):t.item.born+=hours/24.*(1.-rate)
		if Items.rot(t.item,life.time)>1:continue
		if t.done>=1.:
			var done=Items.make(DRIED[t.item.id],t.item.n)
			if t.item.has("size"):done.size=t.item.size
			if t.item.has("name"):done.name=t.item.name
			done.born=snappedf(life.time,.01)
			t.item=done
	if look(r)!=before:show_all()

# --- Work -------------------------------------------------------------------------------

func hangable()->Array:
	return life.bag.filter(func(i):return DRIED.has(i.id) and Items.rot(i,life.time)<2)

func offers(p:Vector2)->Array:
	var out=[]
	var r=rack_at(p)
	if r==null:return out
	var ready=r.things.filter(func(t):return not DRIED.has(t.item.id) or Items.rot(t.item,life.time)>1)
	if not ready.is_empty():out.append(life.offer("unhang","TOPLA","%d parça hazır"%ready.size(),r))
	if not hangable().is_empty() and load_of(r)<RACK-.3:out.append(life.offer("hang","AS","Kurutma sehpası",r))
	if ready.is_empty() and not r.things.is_empty():
		var least=1.
		for t in r.things:least=minf(least,t.done)
		out.append(life.offer("unhang","İNDİR","%%%d kuru"%roundi(least*100.),r))
	if r.things.is_empty():out.append(life.offer("unrack","SEHPAYI SÖK","",r))
	return out

static func load_of(r:Dictionary)->float:
	return Items.weight(r.things.map(func(t):return t.item))

func hang(r:Dictionary):
	var room=RACK-load_of(r)
	for i in hangable():
		var each=Items.weight([i])/i.n
		var n=mini(i.n,int((room+.05)/each))
		if n<=0:continue
		room-=n*each
		var part=i.duplicate()
		part.n=n
		for k in n:life.remove(i)
		if not part.has("born"):part.born=snappedf(life.time,.01)
		r.things.append({"item":part,"done":0.})
	life.say("Asıldı. Rüzgâr, güneş ve yandaki ateş kurutur, yağmur durdurur",7.)
	show_all()

func unhang(r:Dictionary):
	var fit=func(t):return not DRIED.has(t.item.id) or Items.rot(t.item,life.time)>1
	var some=r.things.any(fit)
	for t in r.things.duplicate():
		if some and not fit.call(t):continue
		if not life.gain(t.item):break
		r.things.erase(t)
	show_all()

func add(p:Vector2,turn:float):
	racks.append({"p":p.snappedf(.01),"turn":snappedf(turn,.01),"things":[]})
	show_all()

func remove(r:Dictionary):
	racks.erase(r)
	show_all()

# What a good cook makes keeps longer: as if it were made some days from now.
func fresh(id:String)->float:
	return snappedf(life.time+Items.DEF[id].get("days",0.)*.6*life.skills.share("cook"),.01)

# Everything raw he has, over the fire.
func roast()->int:
	var many=0
	for i in life.bag.duplicate():
		if not ROAST.has(i.id) or Items.rot(i,life.time)>1:continue
		var many_=mini(i.n,FEW.get(i.id,i.n))
		var made=Items.make(ROAST[i.id],many_,{"born":fresh(ROAST[i.id])})
		if i.id=="small_meat":made.size=.35
		if i.has("size"):made.size=i.size
		if i.has("name"):made.name=i.name
		for k in many_:life.remove(i)
		Items.put(life.bag,made)
		many+=made.n
	return many

# What goes into the pot: vegetables, meat, beans. Up to a kilo and a half, the oldest first.
const POT:={"potato":150.,"carrot":41.,"cabbage":300.,"onion":48.,"tomato":27.,"pumpkin":830.,"drybean":820.,"wheat":1300.,"mushroom":70.,"meat":1300.,"small_meat":480.,"fish":850.,"salted_meat":1200.,"salted_fish":850.,"jerky":950.,"dried_fish":740.,"egg":78.}
# Grams of protein in what is only eaten cooked.
const PULSE:={"drybean":54.,"wheat":48.}
func pot_full()->float:
	return Items.weight(life.bag.filter(func(i):return POT.has(i.id) and Items.rot(i,life.time)<2))

func stew()->int:
	var things=life.bag.filter(func(i):return POT.has(i.id) and Items.rot(i,life.time)<2)
	things.sort_custom(func(a,b):return a.get("born",0.)<b.get("born",0.))
	var kg=0.
	var kcal=0.
	var prot=0.
	var vit=0.
	var kinds={}
	# One of each in turn, so that it is not potatoes alone.
	while kg<1.5 and not things.is_empty():
		for i in things.duplicate():
			if kg>=1.5:break
			var most=Items.DEF[i.id].kg*i.get("size",1.)
			var part=minf(most,1.55-kg)
			kg+=part
			kcal+=POT[i.id]*i.get("size",1.)*part/most
			prot+=Items.DEF[i.id].get("prot",PULSE.get(i.id,0.))*i.get("size",1.)*part/most
			vit+=Items.DEF[i.id].get("vit",4.)*i.get("size",1.)*part/most
			kinds[i.id]=true
			if part>=most-.001 or i.n>1:
				if part<most-.001:
					var rest=i.duplicate()
					rest.n=1
					rest.size=snappedf(i.get("size",1.)*(1.-part/most),.01)
					life.bag.append(rest)
				life.remove(i)
			else:i.size=snappedf(i.get("size",1.)*(1.-part/most),.01)
			if not life.bag.any(func(o):return is_same(o,i)):things.erase(i)
	for id in ["clean_water","dirty_water"]:
		var w=life.find(id)
		if not w.is_empty():
			w.full=0.
			life.empty_bottles()
			break
	# Cooked it feeds better, and better still with several things in it.
	kcal*=1.05+.05*mini(4,kinds.size())+.15*life.skills.share("cook")
	var n=maxi(1,roundi(kg/.42))
	Items.put(life.bag,Items.make("stew",n,{"born":fresh("stew"),"size":snappedf(kcal/n/Items.DEF.stew.kcal,.01),"prot":roundi(prot/n),"vit":roundi(vit*.8/n)}))
	return n

func bake()->int:
	var n=mini(3,Items.count(life.bag,"flour"))
	Items.take(life.bag,"flour",n)
	for id in ["clean_water","dirty_water"]:
		var w=life.find(id)
		if not w.is_empty():
			w.full=maxf(0.,w.get("full",1.)-.25*n)
			life.empty_bottles()
			break
	Items.put(life.bag,Items.make("flatbread",n*2,{"born":fresh("flatbread")}))
	return n*2

static func salt_needed(i:Dictionary)->int:
	return maxi(1,ceili(Items.weight([i])/i.n*2.))

func salt():
	for i in life.bag.duplicate():
		if not SALTED.has(i.id) or Items.rot(i,life.time)>0:continue
		var need=salt_needed(i)
		while i.n>0:
			var s=life.find("salt")
			if s.is_empty() or s.left<need:break
			s.left-=need
			if s.left<=0:life.remove(s)
			var made=Items.make(SALTED[i.id],1,{"born":snappedf(life.time,.01)})
			if i.has("size"):made.size=i.size
			if i.has("name"):made.name=i.name
			life.remove(i)
			Items.put(life.bag,made)

# Sea water boiled down.
func boil_salt():
	var got=0
	for i in life.bag:
		if i.id=="sea_water":
			got+=maxi(1,roundi(i.full))
			i.full=0.
	life.empty_bottles()
	var s=life.find("salt")
	if s.is_empty():life.gain(Items.make("salt",1,{"left":got}))
	else:s.left+=got
	life.say("%d tutam tuz kaldı"%got)

# --- Drawing ----------------------------------------------------------------------------

static func look(r:Dictionary)->String:
	return "|".join(r.things.map(func(t):return "%s%d%d"%[t.item.id,t.item.n,int(t.done*3.)]))

func show_all():
	for k in nodes.keys():
		if not racks.any(func(r):return r.p==k and look(r)==nodes[k].get_meta("look")):
			nodes[k].queue_free()
			nodes.erase(k)
	for r in racks:
		if nodes.has(r.p):continue
		var node=Node3D.new()
		add_child(node)
		node.position=L.xyz(r.p)
		node.rotation.y=-r.turn
		node.set_meta("look",look(r))
		nodes[r.p]=node
		var b=Batch.new()
		b.chill=L.cold(r.p)
		build(b,r)
		b.put(node,game.scene.mat)

static func build(b,r:Dictionary):
	var wood=Color("6b4c33")
	b.tag=Vector2(5.,.2)
	for s in [-.85,.85]:
		for z in [-.34,.34]:b.rod(Vector3(s,0,z),Vector3(s*.97,1.62,-z*.12),.026,wood,5,.02)
	for y in [1.5,1.05]:
		for z in ([0.] if y>1.2 else [-.13,.13]):b.rod(Vector3(-1.,y,z),Vector3(1.,y+.02,z),.02,wood.lightened(.08),5,.017)
	var n=0
	for t in r.things:
		var fish=t.item.id.contains("fish")
		var col=(Color("a3423a") if not fish else Color("9fb0b4")).lerp(Color("54302a") if not fish else Color("8a7350"),clampf(t.done,0.,1.) if DRIED.has(t.item.id) else 1.)
		if t.item.id in ["mushroom","dried_mushroom"]:col=Color("b08a62")
		elif t.item.id in ["apple","dried_apple"]:col=Color("d9b878")
		for k in mini(4,ceili(t.item.n*t.item.get("size",1.)*1.4)):
			if n>=16:return
			var row=n%2
			var x=-.78+.21*(n/2)
			var y=1.5 if row==0 else 1.05
			var z=0. if row==0 else (.13 if n%4==1 else -.13)
			b.box(Vector3(x,y-.17,z),Vector3(.075 if not fish else .06,.34,.02),col*(.92+.05*(n%3)))
			n+=1
