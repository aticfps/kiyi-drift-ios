extends Node3D
# Growing food. A bed is one cell of the building grid, dug over; what stands in it grows by
# warmth, water, clean ground and good soil, dies of frost, thirst, weeds and of what comes
# to eat it at night. All beds go on by the hour, however far away he is.
# The troughs that catch rain and the chests stand on the same grid.
const L=preload("res://world/land.gd")
const Items=preload("res://life/items.gd")
const Builds=preload("res://life/builds.gd")
# seed: what is put into the ground and how much of it. days: to ripeness in good warmth.
# base, best: degrees at which it starts to grow and grows well. frost: it suffers below.
# gives: [what, how many from a bed of four square metres]. back: seed left over.
# takes: how much the soil is worn by it.
# A year is 32 days here: a hundred real days are nine.
const CROP:={
	"potato":{"name":"Patates","seed":["potato",4],"days":8.5,"base":5.,"best":17.,"frost":-1.,"gives":["potato",48],"takes":.3},
	"wheat":{"name":"Buğday","seed":["wheat",1],"days":10.,"base":2.,"best":17.,"frost":-13.,"gives":["wheat",4],"takes":.26},
	"carrot":{"name":"Havuç","seed":["seeds",1],"days":7.,"base":4.,"best":16.,"frost":-6.,"gives":["carrot",70],"takes":.22},
	"cabbage":{"name":"Lahana","seed":["seeds",1],"days":7.,"base":4.,"best":15.,"frost":-7.,"gives":["cabbage",9],"takes":.34},
	"onion":{"name":"Soğan","seed":["onion",4],"days":9.,"base":4.,"best":17.,"frost":-5.,"gives":["onion",55],"takes":.2},
	"drybean":{"name":"Fasulye","seed":["drybean",1],"days":6.,"base":9.,"best":20.,"frost":1.,"gives":["drybean",5],"takes":-.12},
	"tomato":{"name":"Domates","seed":["seeds",1],"days":7.5,"base":10.,"best":22.,"frost":1.5,"gives":["tomato",80],"takes":.34},
	"pumpkin":{"name":"Kabak","seed":["seeds",1],"days":9.,"base":10.,"best":21.,"frost":1.,"gives":["pumpkin",3],"takes":.3}}
# From packets.
const PACKETS:=["carrot","cabbage","tomato","pumpkin"]
# Seasons in which to sow, for the list. In days of the year.
const SOW:={"potato":[25.,36.],"wheat":[8.,14.,24.,30.],"carrot":[25.,37.],"cabbage":[25.,37.],"onion":[24.,33.],"drybean":[27.,37.],"tomato":[27.,34.],"pumpkin":[27.,33.]}
const TROUGH:=60.
# Litres a trough and a tank hold.
const HOLD:={"trough":60.,"tank":400.}
const BUCKET:=10.
# Ripe that long, then it starts to fall and rot.
const HOLDS:=3.
const HOURS:={"sow":.25,"weed":.3,"reap":.6,"manure":.2,"clear":.2}

var life
var game
var owed:=0.
var clock:=0.
# How much of the earth lies open: a tilled bed is seen as brown ground.
var told:=-9.

func setup(to):
	life=to
	game=to.game

func clear():
	owed=0.
	told=-9.

func beds()->Array:
	var out=[]
	for k in life.builds.pieces:
		if life.builds.pieces[k].kind=="bed" and life.builds.pieces[k].n>0:out.append(k)
	return out

static func fresh()->Dictionary:
	return {"crop":"","grow":0.,"water":.35,"weed":0.,"soil":.75,"health":1.,"ripe":0.}

# --- Growing ----------------------------------------------------------------------------

# How fast a crop grows here and now against the best, 0..1.
static func vigour(crop:String,q:Dictionary,air:float)->float:
	var c=CROP[crop]
	return smoothstep(c.base-1.,c.best,air)*smoothstep(.03,.3,q.water)*(1.-.65*q.weed)*lerpf(.45,1.,q.soil)

func hours(h:float):
	owed+=h
	if owed<.25:return
	h=owed
	owed=0.
	for k in life.builds.pieces.keys():
		var q=life.builds.pieces.get(k)
		if q==null or q.n<1:continue
		if q.kind=="bed":grow(k,q,h)
		elif HOLD.has(q.kind) and q.n>=Builds.steps(q.kind):
			var before=stage(q)
			# A tank is fed by its funnel, and far faster by the roofs next to it.
			var comes=7. if q.kind=="trough" else 11.+38.*Builds.NEXT.filter(func(s):return life.builds.cover_at((Vector2(k.x,k.y)+Vector2(s)+Vector2(.5,.5))*Builds.CELL)>.5).size()
			if game.climate.air_at(L.cold(Builds.middle(k)))>-1.:q.water=snappedf(clampf(q.get("water",0.)+h*(comes*game.weather.rain-(.05 if q.kind=="trough" else 0.)),0.,HOLD[q.kind]),.01)
			if stage(q)!=before:life.builds.touch(k)

func grow(k:Vector3i,q:Dictionary,h:float):
	var p=Builds.middle(k)
	var air=game.climate.air_at(L.cold(p))
	var warm=smoothstep(2.,24.,air)
	var before=stage(q)
	if life.builds.cover_at(p)<.5:q.water+=h*.13*game.weather.rain+h*.02*game.weather.snowfall
	q.water=clampf(q.water-h/24.*(.12+.42*warm),0.,1.)
	# Weeds come by themselves; under a full crop they come slower.
	q.weed=clampf(q.weed+h/24.*.16*smoothstep(4.,16.,air)*(1.-.5*q.grow),0.,1.)
	if q.crop=="":
		q.soil=minf(1.,q.soil+h/24.*.012)
		if stage(q)!=before:life.builds.touch(k)
		return
	var c=CROP[q.crop]
	if q.health>0.:
		if q.grow<1.:
			# By day it grows, by night it rests: twice the pace over half the hours.
			var day=2.*smoothstep(-.02,.08,game.climate.sun) if h<3. else 1.
			q.grow=minf(1.,q.grow+h/24./c.days*vigour(q.crop,q,air)*1.12*day)
			if q.grow>=1. and near(p,30.):life.say("%s olgunlaştı"%c.name,6.)
		else:
			q.ripe+=h/24.
			if q.ripe>HOLDS:q.health-=h/24.*.12
		if q.water<.04 and air>4.:q.health-=h/24.*.3
		if air<c.frost:
			q.health-=h*.05*clampf((c.frost-air)/3.,.1,1.6)
			if near(p,60.) and life.time-told>.4:
				told=life.time
				life.say("Don vurdu: %s yanıyor"%c.name.to_lower(),6.)
		elif q.health<1. and q.water>.1:q.health=minf(1.,q.health+h/24.*.06)
		var torn=game.exposure.on_crop(game.weather,h,life.builds.cover_at(p))
		if torn>0.:
			q.health-=torn
			if near(p,40.) and life.time-told>.4:
				told=life.time
				life.say("Dolu %s yapraklarını paralıyor"%c.name.to_lower(),6.)
		nibbled(k,q,p,h)
		q.health=maxf(0.,q.health)
	if stage(q)!=before:life.builds.touch(k)

func near(p:Vector2,reach:float)->bool:
	return life.here().distance_to(p)<reach and life.over==""

# Rabbits, deer and birds. A closed fence keeps them out, a scarecrow most of them.
func nibbled(k:Vector3i,q:Dictionary,p:Vector2,h:float):
	if q.grow<.12:return
	var hour=game.climate.hour_of(life.time)
	var chance=h*(.011 if hour<7. or hour>19. else .003)
	if life.dice.randf()>chance:return
	if near(p,14.) and not life.body.asleep:return
	if life.builds.yard_at(p).get("shut",false) and life.dice.randf()<.93:return
	if watched(p) and life.dice.randf()<.7:return
	q.health-=life.dice.randf_range(.12,.3)
	if near(p,60.):life.say("Tarlana hayvan girmiş: %s kemirilmiş"%CROP[q.crop].name.to_lower(),6.)

func watched(p:Vector2)->bool:
	for k in life.builds.pieces:
		var q=life.builds.pieces[k]
		if q.kind=="scarecrow" and q.n>0 and Builds.middle(k).distance_to(p)<9.:return true
	return false

# What it looks like, for when to draw it anew.
static func stage(q:Dictionary)->int:
	if HOLD.has(q.kind):return ceili(q.get("water",0.)/HOLD[q.kind]*(5. if q.kind=="trough" else 12.))
	return hash([q.crop,int(q.grow*7.),int(q.weed*3.9),q.water>.3,q.health<=0.,int(q.health*2.9)])

static func ready(q:Dictionary)->bool:
	return q.get("crop","")!="" and q.grow>=1. and q.health>0.

# --- What can be done here --------------------------------------------------------------

# What there is to put into the ground: [crop, the thing in the bag].
func seeds()->Array:
	var out=[]
	for id in CROP:
		var s=CROP[id].seed
		if s[0]!="seeds":
			if Items.count(life.bag,s[0])>=s[1]:out.append([id,life.find(s[0])])
			continue
		for i in life.bag:
			if i.id=="seeds" and i.about==id:
				out.append([id,i])
				break
	return out

static func in_season(crop:String,day:float)->bool:
	var y=fposmod(day,32.)
	var s=SOW[crop]
	for i in range(0,s.size(),2):
		if (y>=s[i] and y<s[i+1]) or y+32.<s[i+1]:return true
	return false

static func packet(r:RandomNumberGenerator)->Dictionary:
	return packet_of(PACKETS[r.randi_range(0,PACKETS.size()-1)])

static func packet_of(crop:String)->Dictionary:
	return {"id":"seeds","n":1,"about":crop,"name":"%s tohumu"%CROP[crop].name}

func bucket(least:=0.)->Dictionary:
	for i in life.bag:
		if i.id=="bucket" and i.get("water",0.)>=least:return i
	return {}

func can_water()->bool:
	return not bucket(1.).is_empty() or life.has("clean_water") or life.has("dirty_water")

func offers(p:Vector2)->Array:
	var out=[]
	var b=life.builds
	var found=b.at_hand(p,func(q):return q.kind=="bed" and q.n>0)
	if not found.is_empty():
		var k=found[0]
		var q=b.pieces[k]
		var name=CROP[q.crop].name if q.crop!="" else "Boş yatak"
		if q.crop=="":
			for s in seeds():out.append(life.offer("sow","EK","%s%s"%[CROP[s[0]].name,"" if in_season(s[0],life.time) else " (mevsimi değil)"],[k,s[0]]))
		elif q.health<=0.:out.append(life.offer("clear","TEMİZLE","%s kurumuş"%name,[k]))
		elif q.grow>=1.:out.append(life.offer("reap","HASAT ET",name,[k]))
		if q.water<.55 and can_water() and q.health>0.:out.append(life.offer("water","SULA","%s, nem %%%d"%[name,roundi(q.water*100.)],k))
		if q.weed>.25:out.append(life.offer("weed","OT YOL","%s, yabani ot %%%d"%[name,roundi(q.weed*100.)],[k]))
		if q.soil<.7 and life.has("manure"):out.append(life.offer("manure","GÜBRELE","Toprak %%%d verimli"%roundi(q.soil*100.),[k]))
		out.append(life.offer("tell","BAK",name,describe(q)))
	found=b.at_hand(p,func(q):return HOLD.has(q.kind) and q.n>=Builds.steps(q.kind))
	if not found.is_empty():
		var q=b.pieces[found[0]]
		var some=q.get("water",0.)
		if some>=1. and (life.vessel() or not bucket().is_empty() and bucket().get("water",0.)<BUCKET-.5):out.append(life.offer("fill","DOLDUR","%s, %d L"%[Builds.KIND[q.kind].name,int(some)],found[0]))
		if some<HOLD[q.kind]-5. and not bucket(1.).is_empty():out.append(life.offer("pour","BOŞALT","%s, %d L var"%["Yalağa" if q.kind=="trough" else "Depoya",int(some)],found[0]))
	found=b.at_hand(p,func(q):return Builds.STORES.has(q.kind) and q.n>=Builds.steps(q.kind))
	if not found.is_empty():out.append(life.offer("store","SANDIK" if b.pieces[found[0]].kind=="chest" else "RAF","%.0f kg içinde"%Items.weight(store(found[0])),found[0]))
	return out

func store(k:Vector3i)->Array:
	var q=life.builds.pieces[k]
	if not q.has("store"):q.store=[]
	return q.store

# In plain words how it does and what it wants.
func describe(q:Dictionary)->String:
	if q.crop=="":return "Boş yatak. Toprak %%%d verimli, nem %%%d"%[roundi(q.soil*100.),roundi(q.water*100.)]
	var c=CROP[q.crop]
	if q.health<=0.:return "%s ölmüş. Temizleyip yeniden ek"%c.name
	if q.grow>=1.:return "%s hasada hazır, %d gün daha bekler"%[c.name,maxi(0,ceili(HOLDS-q.ripe))]
	var air=game.climate.air_at(game.felt_chill)
	var want=[]
	if q.water<.2:want.append("susuz")
	if q.weed>.45:want.append("otlar boğuyor")
	if q.soil<.35:want.append("toprak yorgun")
	if game.climate.mean_air(life.time)<c.base:want.append("hava soğuk")
	var v=vigour(q.crop,q,maxf(air,game.climate.mean_air(life.time)))
	var left=(1.-q.grow)*c.days/maxf(.05,v)
	return "%s %%%d büyüdü%s. %s"%[c.name,roundi(q.grow*100.),"" if want.is_empty() else ", "+", ".join(want),"Yaklaşık %d gün"%maxi(1,roundi(left)) if left<40. else "Bu hâlde büyümez"]

# --- Work -------------------------------------------------------------------------------

func finish(what:String,arg):
	var k=arg[0]
	var q=life.builds.pieces.get(k)
	if q==null:return
	match what:
		"sow":
			var c=CROP[arg[1]]
			if c.seed[0]=="seeds":
				for i in life.bag:
					if i.id=="seeds" and i.about==arg[1]:
						life.remove(i)
						break
			elif not Items.take(life.bag,c.seed[0],c.seed[1]):return
			if arg[1]=="wheat":life.deeds.some("bread","sow")
			q.merge({"crop":arg[1],"grow":0.,"health":1.,"ripe":0.},true)
			life.say("%s ekildi. %s"%[c.name,"Sulamayı unutma" if q.water<.5 else "Toprak nemli"],6.)
		"weed":q.weed=0.
		"manure":
			if Items.take(life.bag,"manure"):q.soil=minf(1.,q.soil+.4)
		"clear":q.merge({"crop":"","grow":0.,"health":1.,"ripe":0.,"weed":q.weed*.5},true)
		"reap":reap(k,q)
	life.builds.touch(k)
	life.sense=0.

func harvest_of(q:Dictionary)->int:
	var c=CROP[q.crop]
	return maxi(1,roundi(c.gives[1]*q.health*lerpf(.55,1.,q.soil)*(1.-.35*q.weed)*(.8+.45*life.skills.share("farm"))))

func reap(k:Vector3i,q:Dictionary):
	var c=CROP[q.crop]
	var n=harvest_of(q)
	var got=[Items.make(c.gives[0],n,{"born":snappedf(life.time,.01)})]
	if q.crop in PACKETS:
		var s=packet_of(q.crop)
		s.n=2
		got.append(s)
	if q.crop=="wheat":
		got.append(Items.make("grass",30))
		life.deeds.some("bread","reap")
	var kg=Items.weight([got[0]])
	q.soil=clampf(q.soil-c.takes,.1,1.)
	q.merge({"crop":"","grow":0.,"health":1.,"ripe":0.},true)
	var rest=[]
	for i in got:
		if i.id=="grass":
			rest.append(i)
			continue
		# As much as goes into the bag; the rest waits beside the bed.
		var each=Items.weight([i])/i.n
		var m=clampi(int((life.room()-Items.stowed(life.bag))/each),0,i.n)
		if m>0:
			var part=i.duplicate()
			part.n=m
			Items.put(life.bag,part)
		if m<i.n:
			i.n-=m
			rest.append(i)
	if not rest.is_empty():life.leave_at(Builds.middle(k)+Vector2(.3,1.25),rest)
	life.say("%.1f kilo %s"%[kg,c.name.to_lower()],7.)
	game.fx.play_sound("rustle",.5,.8)

func water(k:Vector3i):
	var q=life.builds.pieces.get(k)
	if q==null:return
	var b=bucket(1.)
	if not b.is_empty():
		var some=minf(b.water,(1.-q.water)*BUCKET)
		b.water=snappedf(b.water-some,.01)
		q.water=minf(1.,q.water+some/BUCKET)
	else:
		for id in ["dirty_water","clean_water"]:
			for i in life.bag:
				if i.id!=id or q.water>.95:continue
				var some=minf(i.get("full",1.),(1.-q.water)*BUCKET)
				i.full=i.get("full",1.)-some
				q.water+=some/BUCKET
		life.empty_bottles()
	life.builds.touch(k)
	life.sense=0.
	game.fx.play_sound("splash",.3,1.5)

# Everything that holds water, from a trough or straight from the shore.
func fill(from=null)->int:
	var some=1e9 if from==null else life.builds.pieces[from].get("water",0.)
	var had=some
	for i in life.bag:
		if i.id=="bucket" and some>.5:
			var n=minf(some,BUCKET-i.get("water",0.))
			i.water=snappedf(i.get("water",0.)+n,.01)
			some-=n
	if from!=null:
		while some>=1. and life.vessel():
			var into={"id":"dirty_water","n":1,"full":1.}
			into.merge(Items.take_vessel(life.bag))
			life.bag.append(into)
			some-=1.
		life.builds.pieces[from].water=snappedf(some,.01)
		life.builds.touch(from)
	return roundi(had-some)

func pour(k:Vector3i):
	var q=life.builds.pieces[k]
	var b=bucket(.1)
	if b.is_empty():return
	var n=minf(b.water,HOLD[q.kind]-q.get("water",0.))
	b.water=snappedf(b.water-n,.01)
	q.water=snappedf(q.get("water",0.)+n,.01)
	life.builds.touch(k)
	life.sense=0.
	game.fx.play_sound("splash",.35,1.2)

# --- Drawing ----------------------------------------------------------------------------

const EARTH:=Color("7a5a3a")
const WEED:=Color("71803f")
# Dead stalks, and the dry straw of ripe wheat.
const DRY:=Color("8f7a4e")

# A bed with what grows in it, seen from its middle. at: what gives the height of the ground.
static func model(b,dice:RandomNumberGenerator,c:Vector3,q:Dictionary,ground:Callable):
	var tone=EARTH.lerp(Color("553f2b"),.75 if q.water>.3 else .1)
	b.tag=Vector2(5.,.12)
	# Four ridges with furrows between, draped over the ground.
	const N:=5
	for r in 4:
		var x=-.72+r*.48
		for i in N:
			var z=-.92+1.84*i/N
			var e=-.92+1.84*(i+1)/N
			var v=[]
			for t in [[x-.23,.035,z],[x-.1,.13,z],[x+.1,.13,z],[x+.23,.035,z],[x-.23,.035,e],[x-.1,.13,e],[x+.1,.13,e],[x+.23,.035,e]]:v.append(c+Vector3(t[0],t[1]+ground.call(Vector2(t[0],t[2])),t[2]))
			var col=tone*dice.randf_range(.9,1.1)
			for s in 3:b.quad(v[s],v[s+4],v[s+5],v[s+1],col*(1.12 if s==1 else .88))
	var place=func(x:float,z:float):return c+Vector3(x,.11+ground.call(Vector2(x,z)),z)
	for i in int(q.weed*22.):
		var at=place.call(dice.randf_range(-.95,.95),dice.randf_range(-.95,.95))-Vector3(0,.07,0)
		tuft(b,dice,at,dice.randf_range(.12,.3),4,WEED*dice.randf_range(.85,1.15),.02)
	if q.crop=="":return
	var g=clampf(q.grow,0.,1.)
	var dead=q.health<=0.
	var sick=1.-clampf(q.health,0.,1.)
	var leaf=func(col:Color):return (DRY if dead else col.lerp(DRY,sick*.6))*dice.randf_range(.87,1.13)
	b.tag=Vector2(5.,.2)
	var size=smoothstep(-.08,.85,g)
	match q.crop:
		"wheat":
			var straw=smoothstep(.72,1.,g)
			for r in 4:
				for i in 13:
					var at=place.call(-.72+r*.48+dice.randf_range(-.09,.09),-.9+i*.15)
					var tall=lerpf(.1,.95,size)*dice.randf_range(.88,1.1)
					for k in 3:
						var a=dice.randf()*TAU
						var top=at+Vector3(cos(a)*.07,tall*dice.randf_range(.9,1.05),sin(a)*.07)
						var side=Vector3(-sin(a),0,cos(a))*.017
						var col=leaf.call(Color("6f9440").lerp(Color("d9b25a"),straw))
						b.tri(at-side,at+side,top,col*.9)
						b.tri(at+side,at-side,top,col)
						if g>.6 and not dead:
							var ear=Color("8fa64c").lerp(Color("e6c26a"),straw)*dice.randf_range(.92,1.08)
							b.box(top+Vector3(cos(a)*.015,.05,sin(a)*.015),Vector3(.03,.13,.03),ear)
		"potato","drybean":
			var high=.34 if q.crop=="potato" else .5
			for r in 4:
				for i in 5:
					var at=place.call(-.72+r*.48,-.78+i*.39)
					bush(b,dice,at,lerpf(.05,.23,size),lerpf(.07,high,size),leaf,Color("4f7a36") if q.crop=="potato" else Color("5d8c3e"),7 if g>.3 else 4)
					if dead or g<.55:continue
					if q.crop=="potato" and g<.85:
						for k in 2:b.box(at+Vector3(dice.randf_range(-.13,.13),high*.98,dice.randf_range(-.13,.13)),Vector3.ONE*.045,Color("e9e0ef"))
					elif q.crop=="drybean":
						for k in 4:b.box(at+Vector3(dice.randf_range(-.2,.2),dice.randf_range(.1,.36),dice.randf_range(-.2,.2)),Vector3(.02,.13,.02),Color("8fae4a").lerp(Color("d8c38a"),smoothstep(.8,1.,g)))
		"carrot","onion":
			for r in 4:
				for i in 9:
					var at=place.call(-.72+r*.48+dice.randf_range(-.03,.03),-.84+i*.21)
					var tall=lerpf(.06,.36 if q.crop=="carrot" else .5,size)
					tuft(b,dice,at,tall,9 if q.crop=="carrot" else 6,leaf.call(Color("5f9a3f") if q.crop=="carrot" else Color("6b9a5a")),.026 if q.crop=="carrot" else .03,.55 if q.crop=="carrot" else .22)
					if g>.7:
						if q.crop=="carrot":b.box(at+Vector3(0,.0,0),Vector3(.05,.05,.05),Color("e07b2c"))
						else:b.rod(at-Vector3(0,.03,0),at+Vector3(0,.05,0),.04,Color("d9a860"),6,.02)
		"cabbage":
			for r in 3:
				for i in 3:
					var at=place.call(-.62+r*.62,-.62+i*.62)
					var wide=lerpf(.05,.27,size)
					for k in 7:
						var a=k*TAU/7.+dice.randf_range(-.15,.15)
						var out=Vector3(cos(a),0,sin(a))
						var side=Vector3(-sin(a),0,cos(a))*wide*.55
						var col=leaf.call(Color("6f9f72"))
						b.quad(at-side*.4,at+out*wide*.75-side+Vector3(0,wide*.3,0),at+out*wide*1.1+Vector3(0,wide*.62,0),at+side*.4,col)
						b.quad(at-side*.4,at+side*.4,at+out*wide*.75+side+Vector3(0,wide*.3,0),at+out*wide*1.1+Vector3(0,wide*.62,0),col*1.08)
					if g>.45 and not dead:head(b,at+Vector3(0,wide*.55,0),wide*.62*smoothstep(.4,1.,g),Color("a9c88a"))
		"tomato":
			for r in 3:
				for i in 3:
					var at=place.call(-.62+r*.62,-.62+i*.62)
					b.rod(at-Vector3(0,.1,0),at+Vector3(0,1.12,0),.016,Color("8a6238"),4,.013)
					var tall=lerpf(.08,1.,size)
					for y in 3:
						if tall>.2+y*.28:bush(b,dice,at+Vector3(0,y*.31*size,0),lerpf(.06,.2,size)*(1.-.15*y),.36*size,leaf,Color("4c7a35"),5)
					if g<.6 or dead:continue
					for k in 6:
						var a=dice.randf()*TAU
						b.box(at+Vector3(cos(a)*.19,dice.randf_range(.2,.9),sin(a)*.19),Vector3.ONE*.075,Color("86a53f").lerp(Color("d23a26"),smoothstep(.72,1.,g+dice.randf_range(-.08,.05))))
		"pumpkin":
			for i in 2:
				var from=place.call(-.35+i*.7,0.)
				for k in 9:
					var a=k*2.4+i
					var out=lerpf(.08,.62,size)*sqrt((k+1.)/9.)
					var at=place.call(clampf(-.35+i*.7+cos(a)*out,-.95,.95),clampf(sin(a)*out*1.3,-.95,.95))
					b.rod(from,at+Vector3(0,.04,0),.012,Color("6d8a42"),4,.01,false)
					var w=lerpf(.05,.17,size)*dice.randf_range(.85,1.15)
					var up=at+Vector3(0,.1+.1*size,0)
					var col=leaf.call(Color("5a8a3c"))
					for t in 5:
						var u=t*TAU/5.
						var v=(t+1)*TAU/5.
						b.tri(up+Vector3(0,.02,0),up+Vector3(cos(v)*w,0,sin(v)*w),up+Vector3(cos(u)*w,0,sin(u)*w),col*(1.+.06*(t%2)))
			if g>.5 and not dead:
				var big=smoothstep(.45,1.,g)
				for s in [Vector2(-.55,.45),Vector2(.2,-.5),Vector2(.6,.4)]:
					gourd(b,place.call(s.x,s.y),lerpf(.05,.21,big),Color("8fa04a").lerp(Color("e0862b"),smoothstep(.75,1.,g)))

static func tuft(b,dice,at:Vector3,tall:float,n:int,col:Color,wide:=.018,spread:=.4):
	for i in n:
		var a=i*2.4+dice.randf()
		var out=Vector3(cos(a),0,sin(a))
		var side=Vector3(-sin(a),0,cos(a))*wide
		var tip=at+out*tall*spread*dice.randf_range(.6,1.1)+Vector3(0,tall*dice.randf_range(.75,1.05),0)
		var c=col*dice.randf_range(.88,1.12)
		b.tri(at-side,at+side,tip,c)
		b.tri(at+side,at-side,tip,c*.92)

static func bush(b,dice,at:Vector3,wide:float,tall:float,leaf:Callable,col:Color,n:int):
	b.rod(at-Vector3(0,.04,0),at+Vector3(0,tall*.7,0),.012,Color("6d8a42"),4,.008,false)
	for i in n*2:
		var a=i*2.399+dice.randf()*.5
		var out=Vector3(cos(a),0,sin(a))
		var y=tall*(.25+.75*(i+.5)/(n*2.))
		var r=wide*(1.15-.5*(i+.5)/(n*2.))
		var m=at+out*r*.55+Vector3(0,y,0)
		var side=Vector3(-sin(a),0,cos(a))*wide*.42
		var tip=at+out*r*1.25+Vector3(0,y-wide*.22,0)
		var back=at+out*r*.12+Vector3(0,y+wide*.08,0)
		var c=leaf.call(col)
		b.quad(back,m+side,tip,m-side,c)
		b.quad(back,m-side,tip,m+side,c*.85)

static func head(b,c:Vector3,r:float,col:Color):
	for i in 3:
		var y=r*(-.9+.55*i)
		b.rod(c+Vector3(0,y,0),c+Vector3(0,y+r*.55,0),r*[.72,1.,.82][i],col*(.86+.07*i),7,r*[1.,.82,.32][i],i==2)

static func gourd(b,c:Vector3,r:float,col:Color):
	b.rod(c-Vector3(0,.02,0),c+Vector3(0,r*.62,0),r*.8,col*.9,9,r,false)
	b.rod(c+Vector3(0,r*.62,0),c+Vector3(0,r*1.3,0),r,col,9,r*.5)
	b.rod(c+Vector3(0,r*1.28,0),c+Vector3(r*.12,r*1.62,0),r*.13,Color("6b7a3a"),5,r*.09)

static func trough(b,c:Vector3,out:Vector3,q:Dictionary):
	var side=out.cross(Vector3.UP)
	var log=Color("7a5636")
	b.tag=Vector2(5.,.2)
	# A trunk hollowed with the axe, on two stones.
	for s in [-.55,.55]:b.box(c+side*s+Vector3(0,.07,0),Vector3(.3,.16,.3),Color("85847c"),Basis(Vector3.UP,s*2.))
	var way=Basis(side,Vector3.UP,out)
	b.box(c+Vector3(0,.2,0),Vector3(1.6,.1,.42),log*.8,way)
	for s in [-1.,1.]:
		b.box(c+out*.21*s+Vector3(0,.34,0),Vector3(1.6,.32,.08),log*(1.+.08*s),way)
		b.box(c+side*.78*s+Vector3(0,.34,0),Vector3(.1,.32,.42),log*.9,way)
	var full=q.get("water",0.)/TROUGH
	if full>.02:b.box(c+Vector3(0,.25+.2*full,0),Vector3(1.48,.02,.35),Color("4f8296"),way)

static func chest(b,c:Vector3,out:Vector3,n:int):
	var side=out.cross(Vector3.UP)
	var way=Basis(side,Vector3.UP,out)
	var plank=Color("9a7647")
	b.tag=Vector2(5.,.2)
	for i in 3:
		for s in [-1.,1.]:
			b.box(c+out*.27*s+Vector3(0,.12+i*.15,0),Vector3(1.05,.14,.05),plank*(.86+.08*((i+int(s))%2)),way)
			b.box(c+side*.51*s+Vector3(0,.12+i*.15,0),Vector3(.05,.14,.5),plank*.84,way)
	b.box(c+Vector3(0,.06,0),Vector3(1.,.05,.5),plank*.7,way)
	if n<2:return
	for i in 3:b.box(c+out*(-.2+.2*i)+Vector3(0,.54+.01*(1-absi(i-1)),0),Vector3(1.12,.05,.195),plank*(1.02+.07*(i%2)),way)
	for s in [-.36,.36]:b.box(c+side*s+Vector3(0,.57,0),Vector3(.09,.03,.6),plank*.7,way)
	b.box(c+out*.31+Vector3(0,.47,0),Vector3(.1,.13,.03),Color("6d7a85"),way)

static func scarecrow(b,c:Vector3,out:Vector3):
	var side=out.cross(Vector3.UP)
	b.tag=Vector2(5.,.2)
	var wood=Color("6b4c33")
	var cloth=Color("8c3f33")
	b.rod(c-Vector3(0,.3,0),c+Vector3(0,1.55,0),.045,wood,5,.04)
	b.rod(c-side*.72+Vector3(0,1.28,0),c+side*.72+Vector3(0,1.31,0),.035,wood,5,.03)
	var way=Basis(side,Vector3.UP,out)
	b.box(c+Vector3(0,1.08,0),Vector3(.44,.62,.2),cloth,way)
	for s in [-1.,1.]:
		b.box(c+side*.42*s+Vector3(0,1.27,0),Vector3(.44,.17,.15),cloth*.9,way)
		for k in 4:b.rod(c+side*(.62+.02*k)*s+Vector3(0,1.28,0),c+side*(.8+.03*k)*s+out*(k-1.5)*.05+Vector3(0,1.2-.02*k,0),.012,Color("d3c07c"),4,.006)
	for k in 7:b.rod(c+side*(-.18+.06*k)+Vector3(0,.8,0),c+side*(-.2+.067*k)+Vector3(0,.58,0),.014,Color("d3c07c"),4,.007)
	b.rod(c+Vector3(0,1.42,0),c+Vector3(0,1.7,0),.13,Color("d8c290"),8,.11)
	b.rod(c+Vector3(0,1.68,0),c+Vector3(0,1.71,0),.27,Color("5b4636"),10,.25)
	b.rod(c+Vector3(0,1.7,0),c+Vector3(0,1.87,0),.14,Color("5b4636")*1.1,8,.1)
