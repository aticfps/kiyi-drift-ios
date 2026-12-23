extends Node3D
# Animals that belong to somebody. Hens, sheep, goats and cows that ran off from the villages can be
# caught; they eat, drink, lay, give wool and milk and have young, by the hour and however
# far away he is. What is not fenced in is lost to wolves and foxes at night, or walks off.
# They are bodies of life/beasts.gd, moved and drawn by life/wild.gd.
const L=preload("res://world/land.gd")
const Items=preload("res://life/items.gd")
const Beasts=preload("res://life/beasts.gd")
const Builds=preload("res://life/builds.gd")
const SHEEP:=Beasts.SHEEP
const HEN:=Beasts.HEN
const GOAT:=Beasts.GOAT
const COW:=Beasts.COW
# eats: kilograms of dry feed a day. drinks: litres. lasts, thirst: days it does without.
# grown: days until it is. grazes: how much of its food it finds itself in green summer.
# cells: of the building grid it needs for that. milk: litres a day, udder: how many it holds.
# carries, nurses: days. names: a young one, the male, the female; called: the same as
# somebody's own, and as what was taken from him; mother: for the news of a birth.
const WAY:={
	Beasts.SHEEP:{"eats":.9,"drinks":3.,"lasts":4.,"thirst":2.,"grown":9.,"grazes":1.25,"cells":9.,"young":"kuzu","milk":1.1,"udder":1.8,"carries":12.,"nurses":9.,"twins":.25,"voice":"bleat","pitch":1.,
		"names":["Kuzu","Koç","Koyun"],"called":[["Kuzun","Kuzunu"],["Koçun","Koçunu"],["Koyunun","Koyununu"]],"mother":"Koyunun"},
	Beasts.GOAT:{"eats":.9,"drinks":3.,"lasts":5.,"thirst":3.,"grown":9.,"grazes":1.4,"cells":8.,"young":"oğlak","milk":1.7,"udder":2.4,"carries":12.,"nurses":11.,"twins":.4,"voice":"bleat","pitch":.8,
		"names":["Oğlak","Teke","Keçi"],"called":[["Oğlağın","Oğlağını"],["Teken","Tekeni"],["Keçin","Keçini"]],"mother":"Keçinin"},
	Beasts.COW:{"eats":6.,"drinks":24.,"lasts":5.,"thirst":2.,"grown":20.,"grazes":1.25,"cells":25.,"young":"buzağı","milk":7.,"udder":8.,"carries":18.,"nurses":16.,"twins":.03,"voice":"moo","pitch":1.,
		"names":["Buzağı","Boğa","İnek"],"called":[["Buzağın","Buzağını"],["Boğan","Boğanı"],["İneğin","İneğini"]],"mother":"İneğin"},
	Beasts.HEN:{"eats":.13,"drinks":.25,"lasts":3.,"thirst":1.5,"grown":6.,"grazes":.65,"cells":1.,"young":"civciv","voice":"cluck","pitch":1.,"names":["Civciv","Horoz","Tavuk"],"called":[["Civcivin","Civcivini"],["Horozun","Horozunu"],["Tavuğun","Tavuğunu"]]}}
# What they take, and how much a kilogram of it is worth to them.
const FEED:={"grass":1.,"wheat":1.25,"carrot":.35,"cabbage":.3,"potato":.4,"pumpkin":.3,"apple":.35,"drybean":1.1,"flatbread":1.,"bread":1.}
const LURES:={Beasts.SHEEP:["grass","carrot","cabbage","apple","wheat","bread","flatbread"],Beasts.GOAT:["grass","carrot","cabbage","apple","wheat","bread","flatbread"],Beasts.COW:["grass","carrot","cabbage","pumpkin","apple","wheat","bread"],Beasts.HEN:["wheat","bread","flatbread","drybean","worm","biscuits"]}
const RACK:=30.
const PERCHES:=8
const EGGS:=24
const MOST:=40
const WOOL_DAYS:=14.
const BROODS:=2.
const FULL_WOOL:=5
# Eggs a day by season: laying follows the length of the day.
const LAYS:=[.85,.6,.2,.8]
const HOURS:={"shear":.5,"milk":.2,"mow":.35}

var life
var game
# {"kind","male","p","yaw","tone","build","grow","food","water","hp","egg","wool","milk",
# "fresh","carry"} and, never saved, what wild.gd keeps to move them.
var list=[]
# What happened while he was away: [text, where].
var news=[]
# Food held out to them: where, and seconds left.
var bait:=Vector2.ZERO
var luring:=0.
var owed:=0.
var look:=0.
var solids=[]
var seen:=Vector2(1e9,1e9)
var known=[-1,-1]
var chatter:=8.
var crowed:=-9.
# Cell of the building grid -> day it was mown.
var mown={}
const KEEP:=["kind","male","p","yaw","tone","build","grow","food","water","hp","egg","wool","milk","fresh","carry","led","home"]

func setup(to):
	life=to
	game=to.game

func clear():
	list=[]
	news=[]
	mown={}
	luring=0.
	owed=0.
	queue=[]
	known=[-1,-1]
	seen=Vector2(1e9,1e9)

func pack()->Dictionary:
	var out=[]
	for a in list:
		var q={}
		for k in KEEP:q[k]=a[k]
		out.append(q)
	return {"list":out,"news":news,"mown":mown}

func unpack(from:Dictionary):
	clear()
	for q in from.get("list",[]):list.append(alive(q))
	news=from.get("news",[])
	mown=from.get("mown",{})

# A full record out of what is known of it.
func alive(q:Dictionary)->Dictionary:
	var a=life.wild.beast(q.kind,q.p,hash(q.p))
	a.merge({"build":1.,"grow":1.,"food":.7,"water":.7,"egg":0.,"wool":.5,"milk":0.,"fresh":0.,"carry":0.,"led":false,"home":q.p,"hidden":false,"hard":[],"yard":{},"tame":true},true)
	a.hp=1.
	a.merge(q,true)
	a.size=span(a)
	a.goal=a.p
	return a

static func span(a:Dictionary)->float:
	return a.build*lerpf(.5,1.,a.grow)

# One that was wild until now.
func tame(b:Dictionary)->Dictionary:
	var young=b.size<.8
	return alive({"kind":b.kind,"male":b.male,"p":b.p,"yaw":b.yaw,"tone":b.tone,"build":b.size/.75 if young else b.size,"grow":.5 if young else 1.})

static func adult(a:Dictionary)->bool:
	return a.grow>=.999

func ring(p:Vector2)->Dictionary:
	return life.builds.yard_at(p)

# Same fenced ground, or close by where there is no fence.
func beside(a:Vector2,b:Vector2)->bool:
	var y=ring(a)
	if not y.is_empty():return y.has.has(Builds.cell_of(b))
	return a.distance_to(b)<16.

# The nearest finished piece of this kind it can walk to.
func piece(p:Vector2,kind:String,wanted:=Callable()):
	var best=null
	var d=24.
	for k in life.builds.pieces:
		var q=life.builds.pieces[k]
		if q.kind!=kind or q.n<Builds.steps(kind):continue
		var m=Builds.middle(k)
		if m.distance_to(p)<d and beside(p,m) and (wanted.is_null() or wanted.call(q)):
			d=m.distance_to(p)
			best=k
	return best

static func dark_hour(hour:float)->bool:
	return hour<5.5 or hour>=20.5

# --- By the hour ------------------------------------------------------------------------

# Every quarter of an hour each of them once, a few at a time: thirty at once are felt.
var queue=[]
var share_of:=0.
func hours(h:float):
	owed+=h
	if owed<.25:
		serve(maxi(1,ceili(list.size()*h/.2)))
		return
	serve(queue.size())
	h=owed
	owed=0.
	share_of=h
	queue=list.duplicate()
	# A long time in one go is not spread.
	serve(queue.size() if h>.3 else 2)
	for k in life.builds.pieces:
		if life.builds.pieces[k].kind=="coop":brood(k,life.builds.pieces[k],h)

func serve(n:int):
	var night=dark_hour(game.climate.hour_of(life.time))
	for i in mini(n,queue.size()):
		var a=queue.pop_back()
		if list.has(a):pass_time(a,share_of,night)

func green(chill:float)->float:
	var c=game.climate
	return smoothstep(3.,11.,c.mean_air(life.time)-(chill-c.MIDDLE)/c.DEGREE)*(1.-smoothstep(1.,5.,c.snow_over(chill)))

func pass_time(a:Dictionary,h:float,night:bool):
	var w=WAY[a.kind]
	var day=h/24.
	var yard=ring(a.p)
	var chill=L.cold(a.p)
	var air=game.climate.air_at(chill)
	# What it finds itself, shared with the others on the same ground.
	var share=1.
	if not yard.is_empty():
		var mouths=0.
		for b in list:
			if yard.has.has(Builds.cell_of(b.p)):mouths+=WAY[b.kind].cells
		share=clampf(yard.cells.size()/maxf(1.,mouths),0.,1.)
	a.food+=day/w.lasts*(w.grazes*share*green(chill)-1.)
	var bulk=lerpf(.4,1.,a.grow)
	if a.food<.9:
		var k=piece(a.p,"feeder",func(q):return q.get("feed",0.)>.01)
		if k!=null:
			var q=life.builds.pieces[k]
			var want=minf(q.feed,(1.-maxf(0.,a.food))*w.lasts*w.eats*bulk)
			q.feed=snappedf(q.feed-want,.001)
			a.food=maxf(0.,a.food)+want/(w.lasts*w.eats*bulk)
			life.builds.redraw(k)
	a.water-=day/w.thirst*(.6+.6*smoothstep(5.,28.,air))
	if game.climate.snow_over(chill)>2.:a.water=maxf(a.water,.6)
	elif yard.is_empty() and L.dist(a.p)<40.:a.water=1.
	else:a.water+=day/w.thirst*game.weather.rain*2.
	if a.water<.8:
		var k=piece(a.p,"trough",func(q):return q.get("water",0.)>.05)
		if k!=null:
			var q=life.builds.pieces[k]
			var want=minf(q.water,(1.-maxf(0.,a.water))*w.thirst*w.drinks*bulk)
			q.water=snappedf(q.water-want,.01)
			a.water=maxf(0.,a.water)+want/(w.thirst*w.drinks*bulk)
			life.builds.redraw(k)
	var coop=roost(a) if a.kind==HEN else null
	var harm=0.
	if a.food<=0.:harm+=.35
	if a.water<=0.:harm+=.6
	if a.kind==HEN and coop==null and air<-6.:harm+=.25
	if a.kind==SHEEP and a.wool<.25 and air<0.:harm+=.18
	a.hp=minf(1.,a.hp+day*(.15 if harm<=0. else -harm))
	a.food=clampf(a.food,0.,1.)
	a.water=clampf(a.water,0.,1.)
	if a.hp<=0.:
		lose(a,"%s öldü: %s"%[title(a),"aç kaldı" if a.food<=0. else ("susuz kaldı" if a.water<=0. else "üşüdü")],true)
		return
	var well=smoothstep(0.,.35,a.food)*smoothstep(0.,.3,a.water)
	if a.grow<1.:
		a.grow=minf(1.,a.grow+day/w.grown*well)
		a.size=span(a)
	var land=k_dung(a.p)
	if land!=null:
		var q=life.builds.pieces[land]
		q.dung=minf(6.,q.get("dung",0.)+day*{HEN:.07,COW:2.5}.get(a.kind,.5)*bulk)
	if a.kind!=HEN:flock_hours(a,day,well)
	elif adult(a) and not a.male:
		a.egg+=day*LAYS[game.climate.season_of(life.time)]*well*(1. if coop!=null else .5)
		if a.egg>=1.:
			a.egg-=1.
			if coop!=null:
				var q=life.builds.pieces[coop]
				if q.get("eggs",0)<EGGS:
					q.eggs=q.get("eggs",0)+1
					life.builds.redraw(coop)
	perils(a,h,night,yard,coop)

func k_dung(p:Vector2):
	var k=piece(p,"feeder")
	return k if k!=null else piece(p,"coop")

func flock_hours(a:Dictionary,day:float,well:float):
	var w=WAY[a.kind]
	if a.kind==SHEEP:a.wool=minf(1.,a.wool+day/WOOL_DAYS*well*a.grow)
	if a.male or not adult(a):return
	if a.fresh>0.:
		a.fresh=maxf(0.,a.fresh-day)
		a.milk=minf(w.udder,a.milk+day*w.milk*well)
	else:a.milk=0.
	if a.carry<=0.:
		if a.fresh<=0. and list.size()<MOST and list.any(func(b):return b.kind==a.kind and b.male and adult(b) and beside(a.p,b.p)):a.carry=.001
		return
	a.carry+=day/w.carries*lerpf(.4,1.,well)
	if a.carry<1.:return
	a.carry=0.
	a.fresh=w.nurses
	a.milk=w.udder*.22
	var twins=life.dice.randf()<w.twins
	for i in (2 if twins else 1):newborn(a.kind,a.p+Vector2.from_angle(life.dice.randf()*TAU)*.7,a.tone)
	tell("%s %s doğurdu"%[w.mother,"ikiz" if twins else w.young],a.p)

func newborn(kind:int,p:Vector2,tone:float):
	if list.size()>=MOST:return
	list.append(alive({"kind":kind,"male":life.dice.randf()<.45,"p":p,"yaw":life.dice.randf()*TAU,"tone":tone,"build":life.dice.randf_range(.93,1.07),"grow":0.,"wool":.1}))

# Eggs that are left under a hen where there is a cock.
func brood(k:Vector3i,q:Dictionary,h:float):
	if q.n<Builds.steps("coop"):return
	var p=Builds.middle(k)
	var season=game.climate.season_of(life.time)
	var some=q.get("eggs",0)
	var pair=[false,false]
	for a in list:
		if a.kind==HEN and adult(a) and beside(p,a.p):pair[1 if a.male else 0]=true
	if some<3 or not pair[0] or not pair[1] or not season in [0,3] or list.size()>=MOST:
		q.brood=0.
		return
	q.brood=q.get("brood",0.)+h/24./BROODS
	if q.brood<1.:return
	q.brood=0.
	var n=life.dice.randi_range(2,3)
	q.eggs=some-n
	for i in n:newborn(HEN,p+Vector2.from_angle(i*2.4)*.9,life.dice.randf_range(.88,1.1))
	life.builds.redraw(k)
	tell("%d civciv çıktı"%n,p)

# Wolves, foxes and open gates.
func perils(a:Dictionary,h:float,night:bool,yard:Dictionary,coop):
	if a.led:return
	var shut=yard.get("shut",false)
	var with_him=life.here().distance_to(a.p)<25.
	if night and not (a.kind==HEN and coop!=null):
		var risk={HEN:.03,COW:.004}.get(a.kind,.014)
		if shut:risk*=.2 if a.kind==HEN else .04
		if with_him:risk*=.15
		for f in life.fires.list:
			if f.lit and f.p.distance_to(a.p)<14.:risk*=.2
		if life.dice.randf()<risk*h:
			lose(a,"%s %s kaptı"%[title(a,true),"tilki" if a.kind==HEN else "kurt"],a.kind!=HEN)
			return
	if not shut and not with_him and life.dice.randf()<h*.004:lose(a,"%s kaçmış, yeri açıktı"%title(a),false)

static func title(a:Dictionary,taken:=false)->String:
	var young=a.grow<.6
	return WAY[a.kind].called[0 if young else (1 if a.male else 2)][1 if taken else 0]

func lose(a:Dictionary,text:String,there:bool):
	a.gone=true
	list.erase(a)
	if there:life.wild.lay(a.kind,a.male,a.p,a.yaw,a.size).tone=a.tone
	tell(text,a.p)

func tell(text:String,p:Vector2):
	if life.over=="" and life.here().distance_to(p)<70. and not life.body.asleep:life.say(text,7.)
	else:
		news.append([text,p])
		if news.size()>6:news.pop_front()

# --- Close by ---------------------------------------------------------------------------

func roost(a:Dictionary):
	return piece(a.p,"coop",func(q):return q.get("birds",0)<PERCHES or a.hidden)

func step(dt:float):
	luring=maxf(0.,luring-dt)
	if list.is_empty():return
	var p=life.here()
	look-=dt
	if look<=0.:
		look=.4
		notice(p)
	if life.haste>30.:return
	for a in list:
		if a.p.distance_squared_to(p)>8100.:continue
		a.think-=dt
		if a.think<=0.:
			a.think+=.25
			mind(a,p)
		if a.hidden:continue
		var from=a.p
		life.wild.go({"solids":a.hard,"list":[a],"kind":a.kind,"bold":0.},a,dt)
		# No gap in a fence is meant for them.
		if not a.yard.is_empty() and a.yard.shut and not a.led and not a.yard.has.has(Builds.cell_of(a.p)):
			a.p=from
			a.goal=from
			a.speed=0.
	chatter-=dt
	if chatter<=0.:speak(p)

func notice(p:Vector2):
	var now=[life.builds.version,game.scene.version]
	if now!=known or seen.distance_to(p)>5.:
		known=now
		seen=p
		solids=game.scene.solids_near(p,34.)+life.builds.discs(p)
	for k in life.builds.pieces:
		var q=life.builds.pieces[k]
		if q.kind=="coop":q.birds=list.filter(func(a):return a.hidden and a.p.distance_to(Builds.middle(k))<1.2).size()
	for i in range(news.size()-1,-1,-1):
		if news[i][1].distance_to(p)<45. and not life.body.asleep:
			life.say(news[i][0],8.)
			news.remove_at(i)

func mind(a:Dictionary,p:Vector2):
	a.fear=0.
	a.yard=ring(a.p)
	a.hard=solids.filter(func(o):return absf(o.x-a.p.x)<4. and absf(o.y-a.p.y)<4.)
	var hour=game.climate.hour_of(life.time)
	if a.led:
		if life.home.is_empty() and not life.driving() and not life.house.inside:
			var d=a.p.distance_to(p)
			if d>14.:
				a.led=false
				life.say("İp elinden kaydı",5.)
			a.mood="follow"
			a.goal=p
			return
	# One of the dead or a wolf: as far off as the fence lets it.
	var foe=life.wild.ties.dread(a)
	if foe==null:foe=life.wild.ties.hunter(a)
	if foe!=null:
		if a.mood!="flee" and a.p.distance_to(p)<40. and life.dice.randf()<.6:call_of(a,.4,1.25)
		a.mood="flee"
		a.off=foe.p
		return
	a.off=null
	a.mood="calm"
	if a.kind==HEN:
		if a.hidden:
			if dark_hour(hour):return
			a.hidden=false
			a.p+=Vector2.from_angle(life.dice.randf()*TAU)*.95
			a.was=a.p
		if hour>=19.7 or hour<5.5:
			var k=roost(a)
			if k!=null:
				a.goal=Builds.middle(k)
				if a.p.distance_to(a.goal)<1.15:
					a.hidden=true
					a.p=a.goal
					a.was=a.p
				return
	if luring>0. and a.p.distance_to(bait)<18.:
		a.goal=bait+Vector2.from_angle(a.phase*7.)*.9
		return
	a.wait-=.25
	if a.wait>0.:return
	a.wait=life.dice.randf_range(3.,9.)
	if life.dice.randf()<.4:return
	# To the trough or the rack now and then, else about the yard.
	var to=null
	if a.water<.8:to=piece(a.p,"trough")
	elif a.food<.8:to=piece(a.p,"feeder")
	if to!=null:a.goal=Builds.middle(to)+Vector2.from_angle(life.dice.randf()*TAU)*.9
	elif a.yard.is_empty():a.goal=a.home+Vector2.from_angle(life.dice.randf()*TAU)*life.dice.randf()*7.
	else:
		var c=a.yard.cells[life.dice.randi()%a.yard.cells.size()]
		var at=(Vector2(c)+Vector2(.5,.5))*Builds.CELL
		a.goal=a.p.move_toward(at,5.)
	if L.dist(a.goal)<1.:a.goal=a.p

# Noises of the yard, and the cock at first light.
func speak(p:Vector2):
	chatter=life.dice.randf_range(7.,22.)
	var near=[]
	for a in list:
		if not a.hidden and a.p.distance_to(p)<22.:near.append(a)
	for c in life.wild.herds.values():
		if Beasts.tame(c.kind):
			for a in c.list:
				if a.p.distance_to(p)<26.:near.append(a)
	var cock=list.filter(func(a):return a.kind==HEN and a.male and adult(a) and a.p.distance_to(p)<90.)
	var hour=game.climate.hour_of(life.time)
	if not cock.is_empty() and hour>4.6 and hour<6.6 and life.time-crowed>.6:
		crowed=life.time
		game.fx.play_sound("crow",.5*(1.-cock[0].p.distance_to(p)/110.))
		# It carries: the dead hear it as well.
		life.sound(cock[0].p,55.)
		return
	if near.is_empty() or dark_hour(hour):return
	var a=near[life.dice.randi()%near.size()]
	var gain=.32*(1.-a.p.distance_to(p)/30.)
	call_of(a,gain,1.5 if a.get("grow",1.)<.6 else (.82 if a.male else 1.))

func call_of(a:Dictionary,gain:float,rate:float):
	game.fx.play_sound(WAY[a.kind].voice,gain,rate*WAY[a.kind].pitch)

# --- What can be done with them ---------------------------------------------------------

func lure_for(kind:int)->String:
	for id in LURES[kind]:
		if life.has(id):return id
	return ""

# The nearest stray in reach: [herd, animal], or empty.
func stray(p:Vector2,reach:float)->Array:
	var out=[]
	for h in life.wild.herds.values():
		if not Beasts.tame(h.kind):continue
		for a in h.list:
			if a.p.distance_to(p)<reach:
				reach=a.p.distance_to(p)
				out=[h,a]
	return out

func offers(p:Vector2)->Array:
	var out=[]
	var got=stray(p,1.75)
	if not got.is_empty():
		var a=got[1]
		if a.kind==HEN:out.append(life.offer("grab","YAKALA",name_of(a),got))
		elif life.has("cord"):out.append(life.offer("noose","İP TAK",name_of(a),got))
		else:out.append(life.offer("tell","BAK",name_of(a),"Götürmek için ot ipi gerek"))
	got=stray(p,15.)
	if not got.is_empty() and lure_for(got[1].kind)!="" and luring<=0.:out.append(life.offer("lure","YEM AT",Items.DEF[lure_for(got[1].kind)].name,got[1].kind))
	var mine=null
	var reach=1.7
	for a in list:
		if not a.hidden and a.p.distance_to(p)<reach:
			reach=a.p.distance_to(p)
			mine=a
	if mine!=null:
		var a=mine
		if a.kind!=HEN:
			if a.led:out.push_front(life.offer("untie","İPİ ÇÖZ",name_of(a),a))
			if a.milk>=.3 and life.vessel():out.append(life.offer("milk","SAĞ","%.1f L süt"%a.milk,a))
			if a.kind==SHEEP and a.wool>=.4 and life.works.power("knife")>0.:out.append(life.offer("shear","KIRK","Yün %%%d"%roundi(a.wool*100.),a))
			if not a.led and life.has("cord"):out.append(life.offer("leash","İP TAK",name_of(a),a))
		else:out.append(life.offer("grab","AL",name_of(a),[null,a]))
		out.append(life.offer("tell","BAK",name_of(a),describe(a)))
		if life.works.power("knife")>0.:out.append(life.offer("slay","KES",name_of(a),a))
	var b=life.builds
	var found=b.at_hand(p,func(q):return q.kind=="feeder" and q.n>=2)
	if not found.is_empty():
		var q=b.pieces[found[0]]
		var id=feed_at_hand()
		if id!="" and q.get("feed",0.)<RACK-.5:out.append(life.offer("fodder","YEM KOY","%s, %.0f kg var"%[Items.DEF[id].name,q.get("feed",0.)],found[0]))
		if q.get("dung",0.)>=1.:out.append(life.offer("muck","GÜBRE AL","%d kürek"%int(q.dung),found[0]))
	found=b.at_hand(p,func(q):return q.kind=="coop" and q.n>=Builds.steps("coop"))
	if not found.is_empty():
		var q=b.pieces[found[0]]
		if q.get("eggs",0)>0:out.push_front(life.offer("eggs","YUMURTA AL","%d yumurta"%q.eggs,found[0]))
		if q.get("dung",0.)>=1.:out.append(life.offer("muck","GÜBRE AL","%d kürek"%int(q.dung),found[0]))
	return out

# The cheapest feed first: hay, then what is left over.
func feed_at_hand()->String:
	for id in FEED:
		if life.has(id):return id
	return ""

static func name_of(a:Dictionary)->String:
	return WAY[a.kind].names[0 if a.get("grow",1.)<.6 else (1 if a.male else 2)]

func describe(a:Dictionary)->String:
	var out=[]
	out.append("tok" if a.food>.6 else ("acıkmış" if a.food>.2 else "aç"))
	out.append("suyu var" if a.water>.5 else "susuz")
	if a.hp<.6:out.append("zayıf")
	if a.grow<1.:out.append("%d günde büyür"%ceili((1.-a.grow)*WAY[a.kind].grown))
	if a.carry>.05:out.append("gebe, %d gün"%ceili((1.-a.carry)*WAY[a.kind].carries))
	if a.kind==SHEEP:out.append("yünü %%%d"%roundi(a.wool*100.))
	elif a.kind==HEN and roost(a)==null and not a.hidden:out.append("kümesi yok")
	if not ring(a.p).get("shut",false):out.append("yeri açık, gece kurt kapabilir")
	return "%s: %s"%[name_of(a),", ".join(out)]

func herd_off(got:Array):
	got[0].list.erase(got[1])
	life.wild.thin(got[0].cell)

func grab(got:Array):
	var a=got[1]
	if a.p.distance_to(life.here())>2.3:
		life.say("Elinden kaçtı")
		return
	if got[0]!=null:
		var luck=.42+.4*life.skills.share("farm")+(.4 if luring>0. or a.lie>.3 else 0.)
		if life.dice.randf()>luck:
			life.wild.alarm(got[0],a,life.here())
			game.fx.play_sound("cluck",.5,1.3)
			life.say("Kaçtı! Yem atarsan yaklaşır",5.)
			return
	var b=tame(a) if got[0]!=null else a
	var item=under_arm(b)
	if not life.gain(item):return
	if got[0]!=null:herd_off(got)
	else:list.erase(a)
	game.fx.play_sound("cluck",.5,1.1)
	life.skills.practise("farm",.3)
	life.say("%s kucağında. Çitli bir yerde SAL"%name_of(b),6.)

# A hen as a thing to carry.
func under_arm(b:Dictionary)->Dictionary:
	var item={"id":"hen","n":1,"name":name_of(b),"since":snappedf(life.time,.001),"bird":{}}
	for k in KEEP:item.bird[k]=b[k]
	item.bird.led=false
	return item

func release(item:Dictionary):
	if not life.home.is_empty() or life.house.inside:
		life.say("Bunu dışarıda yap")
		return
	if list.size()>=MOST:
		life.say("Daha fazlasına bakamazsın")
		return
	var q=item.bird
	q.p=life.here()+Vector2.UP.rotated(game.walker.heading)*.9
	q.home=q.p
	var days=life.time-item.since
	q.food=maxf(.0,q.food-days/3.)
	q.water=maxf(.0,q.water-days/1.5)
	life.remove(item)
	list.append(alive(q))
	game.fx.play_sound("cluck",.4)
	life.say(describe(list[-1]),6.)

func noose(got:Array):
	var a=got[1]
	if a.p.distance_to(life.here())>2.6:
		life.say("Uzaklaştı")
		return
	if list.size()>=MOST:return
	var luck=.5+.4*life.skills.share("farm")+(.45 if luring>0. or a.lie>.3 else 0.)
	if life.dice.randf()>luck:
		life.wild.alarm(got[0],a,life.here())
		call_of(a,.4,1.1)
		life.say("Ürktü! Yem atarsan yaklaşır",5.)
		return
	var b=tame(a)
	herd_off(got)
	list.append(b)
	leash(b)
	life.skills.practise("farm",.4)
	life.say(name_of(b)+" peşinde. Koşma, ip elinden kayar",6.)

func leash(a:Dictionary):
	if not Items.take(life.bag,"cord"):return
	for b in list:
		if b.led:untie(b)
	a.led=true
	call_of(a,.35,1.)

func untie(a:Dictionary):
	a.led=false
	a.home=a.p
	a.goal=a.p
	life.gain(Items.make("cord"))

func lure(kind:int):
	var id=lure_for(kind)
	if id=="" or not Items.take(life.bag,id):return
	bait=life.here()+Vector2.UP.rotated(game.walker.heading)*1.1
	luring=40.
	game.fx.play_sound("rustle",.3,1.3)

func slay(a:Dictionary):
	if not list.has(a):return
	a.gone=true
	list.erase(a)
	if a.led:life.gain(Items.make("cord"))
	life.wild.lay(a.kind,a.male,a.p,a.yaw,a.size).tone=a.tone
	life.wild.spill(a.p,1.4)
	life.works.wear_out("knife",1)
	game.fx.play_sound("hack",.3,1.2)

func fodder(k:Vector3i):
	var q=life.builds.pieces[k]
	var id=feed_at_hand()
	if id=="":return
	var each=Items.DEF[id].kg*FEED[id]
	var n=clampi(ceili((RACK-q.get("feed",0.))/each),0,Items.count(life.bag,id))
	if n<1:return
	Items.take(life.bag,id,n)
	q.feed=snappedf(minf(RACK,q.get("feed",0.)+n*each),.01)
	life.builds.touch(k)
	life.say("Yemlikte %.1f kilo yem"%q.feed)
	game.fx.play_sound("rustle",.35,.8)

func eggs(k:Vector3i):
	var q=life.builds.pieces[k]
	var n=clampi(int((life.room()*1.2-Items.stowed(life.bag))/Items.DEF.egg.kg),0,q.get("eggs",0))
	if n<1:
		life.say("Çantan dolu")
		return
	q.eggs-=n
	Items.put(life.bag,Items.make("egg",n,{"born":snappedf(life.time,.01)}))
	life.builds.touch(k)
	life.say("%d yumurta. Birkaçını bırakırsan civciv çıkabilir"%n if list.any(func(a):return a.kind==HEN and a.male) else "%d yumurta"%n,5.)

func muck(k:Vector3i):
	var q=life.builds.pieces[k]
	var n=int(q.get("dung",0.))
	q.dung-=n
	life.leave_at(life.here()+Vector2(.4,.3),[Items.make("manure",n)])

func finish(what:String,arg):
	match what:
		"milk":
			var some=arg.milk
			while some>=.25 and life.vessel():
				var into=Items.take_vessel(life.bag)
				var full=minf(1.,some)
				into.merge({"id":"milk","n":1,"full":snappedf(full,.01),"born":snappedf(life.time,.01)})
				life.bag.append(into)
				some-=full
			arg.milk=maxf(0.,some)
			life.say("Sütü sağdın")
		"shear":
			var n=maxi(1,roundi(FULL_WOOL*arg.wool*arg.size))
			arg.wool=0.
			life.works.wear_out("knife",4)
			life.leave_or_gain(Items.make("wool",n))
			life.say("%d yumak yün%s"%[n,"" if game.climate.season_of(life.time)!=2 else ". Kışın çıplak koyun üşür"],6.)
		"mow":
			var c=Builds.cell_of(life.here())
			for x in 2:
				for y in 2:mown[c+Vector2i(x,y)]=snappedf(life.time,.01)
			life.works.wear_out("sickle" if life.works.power("sickle")>0. else "knife",2)
			life.leave_or_gain(Items.make("grass",30))
			game.fx.play_sound("rustle",.4,.9)
	life.sense=0.

# Whether there is grass to cut here: "" or what is wrong.
func no_grass(p:Vector2)->String:
	if not life.home.is_empty() or life.house.inside or L.dist(p)<1.5:return "Otluk yer"
	if green(L.cold(p))<.25:return "Ot yok, mevsimi değil"
	var c=Builds.cell_of(p)
	if mown.has(c) and life.time-mown[c]<6.:return "Burası biçildi"
	var s=L.sample(p)
	if s[2]>310. or s[4]>.7 or absf(s[7])<9.:return "Otluk yer"
	return ""

# --- Drawing ----------------------------------------------------------------------------

static func coop(b,c:Vector3,out:Vector3,q:Dictionary):
	var side=out.cross(Vector3.UP)
	var way=Basis(side,Vector3.UP,out)
	var plank=Color("8f6d44")
	b.tag=Vector2(5.,.2)
	for x in [-.62,.62]:
		for z in [-.48,.48]:b.rod(c+side*x+out*z-Vector3(0,.1,0),c+side*x+out*z+Vector3(0,.95 if z<0. else 1.1,0),.045,Color("6b4c33"),5,.04)
	if q.n<2:return
	b.box(c+Vector3(0,.34,0),Vector3(1.3,.06,1.),plank*.75,way)
	for i in 3:
		for s in [-1.,1.]:b.box(c+side*.63*s+Vector3(0,.46+i*.19,0),Vector3(.05,.18,1.),plank*(.86+.09*((i+int(s))%2)),way)
		b.box(c-out*.49+Vector3(0,.46+i*.19,0),Vector3(1.26,.18,.05),plank*(.82+.06*(i%2)),way)
		# The front leaves a hole to slip through.
		for s in [-1.,1.]:b.box(c+out*.49+side*.41*s+Vector3(0,.46+i*.19,0),Vector3(.44,.18,.05),plank*(.94+.06*(i%2)),way)
	b.box(c+out*.47+Vector3(0,.93,0),Vector3(.4,.2,.05),plank*.9,way)
	b.box(c+out*.44+Vector3(0,.6,0),Vector3(.38,.46,.02),Color("241c18"),way)
	if q.n<3:return
	# A roof that slopes to the back, and a plank with rungs.
	var tilt=way*Basis(Vector3.RIGHT,-.16)
	for i in 4:b.box(c+side*(-.57+.38*i)+Vector3(0,1.12,0),Vector3(.37,.05,1.36),Color("6d5138")*(.92+.1*(i%2)),tilt)
	b.rod(c+out*.52+Vector3(0,.34,0),c+out*1.02+Vector3(0,.03,0),.06,plank*.8,4,.06)
	for i in 3:b.rod(c+out*(.62+.13*i)-side*.1+Vector3(0,.3-.08*i,0),c+out*(.62+.13*i)+side*.1+Vector3(0,.3-.08*i,0),.016,plank*.65,4,.016)
	for i in mini(4,q.get("eggs",0)):b.box(c+out*.53+side*(-.13+.085*i)+Vector3(0,.41,0),Vector3(.05,.06,.05),Color("efe4d0"),way)

static func feeder(b,c:Vector3,out:Vector3,q:Dictionary):
	var side=out.cross(Vector3.UP)
	var wood=Color("7a5a3a")
	b.tag=Vector2(5.,.2)
	# Two crossed trestles with slats between: hay lies in the fork.
	for s in [-.7,.7]:
		b.rod(c+side*s-out*.38-Vector3(0,.05,0),c+side*s+out*.4+Vector3(0,.92,0),.04,wood,5,.035)
		b.rod(c+side*s+out*.38-Vector3(0,.05,0),c+side*s-out*.4+Vector3(0,.92,0),.04,wood*.92,5,.035)
	b.rod(c-side*.72+Vector3(0,.44,0),c+side*.72+Vector3(0,.44,0),.035,wood*.85,5,.035)
	if q.n<2:return
	for s in [-1.,1.]:
		b.rod(c-side*.74+out*.38*s+Vector3(0,.9,0),c+side*.74+out*.38*s+Vector3(0,.9,0),.032,wood*1.08,5,.032)
		for i in 7:b.rod(c+side*(-.6+.2*i)+Vector3(0,.46,0),c+side*(-.6+.2*i)+out*.38*s+Vector3(0,.9,0),.016,wood,4,.016)
	var full=clampf(q.get("feed",0.)/RACK,0.,1.)
	if full<.01:return
	var hay=Color("c3a75c")
	var high=lerpf(.12,.44,sqrt(full))
	for i in 9:
		var x=-.62+.155*i
		var wide=.36*high/.44
		var y=.5+high*(.92+.12*sin(i*2.3))
		for s in [-1.,1.]:
			b.quad(c+side*(x-.09)+Vector3(0,.5,0),c+side*(x+.09)+Vector3(0,.5,0),c+side*(x+.08)+out*wide*s+Vector3(0,y,0),c+side*(x-.08)+out*wide*s+Vector3(0,y,0),hay*(.88+.12*fposmod(i*.37,1.)))
			b.quad(c+side*(x-.08)+out*wide*s+Vector3(0,y,0),c+side*(x+.08)+out*wide*s+Vector3(0,y,0),c+side*(x+.07)+Vector3(0,y+.1,0),c+side*(x-.07)+Vector3(0,y+.1,0),hay*(1.02+.1*fposmod(i*.53,1.)))
