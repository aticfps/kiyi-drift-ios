extends RefCounted
# Watches for what life/feats.gd names. Everything the achievements ask for is decided here:
# a look twice a second, and a call from the place where something happens. What takes more
# than a moment is kept with the life; what has to be done without dying starts anew with
# every morning after a death.
const L=preload("res://world/land.gd")
const Items=preload("res://life/items.gd")
const Beasts=preload("res://life/beasts.gd")
const Landmark=preload("res://world/landmark.gd")
const Cityplan=preload("res://world/cityplan.gd")
const Undead=preload("res://life/undead.gd")
const WINTER:=2
# Kilocalories and hours of fire that last ten days.
const LARDER:=17000.
const STACK:=40.
const TRAIN:=["engine","coach","wagon","tank_car"]
var life
var game
var feats
var state:={}
var wait:=0.
var slow:=0.
# Seconds he still has to stand after the bolt.
var bolt:=0.
# Seconds a live voice has been clear.
var voice:=0.

func setup(to):
	life=to
	game=to.game
	state=blank()

func blank()->Dictionary:
	return {"born":snappedf(life.time,.0001),"calm":snappedf(life.time,.0001),"towns":{},"trains":{},"oneeye":0.,"ice":0.}

func fresh():
	state=blank()
	bolt=0.
	voice=0.

func pack()->Dictionary:return state

func unpack(from:Dictionary):
	fresh()
	state.merge(from,true)

# He died: what had to be done in one breath begins again.
func died():
	for k in ["night","city","siege","ghost","wolves","march","icy","slept","pass"]:state.erase(k)
	state.towns={}
	bolt=0.

func revived():
	state.born=snappedf(life.time,.0001)
	state.calm=state.born

# A life from before this was kept: what stands in its books counts.
func remember():
	if life.creative.on:return
	if life.arrival.state.get("told",false):win("static")
	if life.story.state.get("fixed",false):win("relay")
	for id in life.saga.docs:some("papers",id)
	if life.depths.state.get("been",false):win("eden")
	if life.fate.state.get("end","")!="":win(life.fate.state.end)

func win(id:String):if feats!=null:feats.win(id)
func some(id:String,which:String):if feats!=null:feats.some(id,which)
func has(id:String)->bool:return feats==null or feats.has(id)
func on()->bool:return feats!=null and life.on and not life.creative.on and life.over==""

func dark()->bool:return game.night()>.6
func on_foot()->bool:return not life.driving() and not life.hidden()
func outside()->bool:return on_foot() and not life.house.inside and life.home.is_empty()

# --- Every half second ------------------------------------------------------------------

func tick(dt:float):
	if not on():return
	if bolt>0.:
		bolt-=dt
		if bolt<=0.:win("bolt")
	wait-=dt
	slow-=dt
	if wait>0.:return
	wait=.5
	var p=life.here()
	hours(p)
	dead(p)
	water()
	walked(p)
	if life.body.asleep:asleep(p)
	if not life.power.lit.is_empty():win("lamp")
	if slow>0.:return
	slow=2.
	places(p)
	seasons(p)
	warm(p)

# Nights, and how long it has gone well.
func hours(p:Vector2):
	var t:float=life.time
	var hour=game.climate.hour()
	# Seven in the morning after the first midnight.
	if t>=floorf(state.born)+1.+7./24.:win("night")
	some_of("peace",t-state.calm if life.person.k("dead")>0. else 0.)
	some_of("year",(t-state.born)/8.)
	if not has("dark"):
		var fine=outside() and not life.body.asleep and life.flare<=0. and not (game.lights.torch and game.has_lamp()) and not life.fires.list.any(func(f):return f.lit and f.p.distance_to(p)<14.) and not life.power.lamp_near(p,9.)
		if hour>=21. and hour<21.5 and not state.has("night"):state.night={"day":floorf(t),"fine":true}
		if state.has("night"):
			if not fine:state.night.fine=false
			var since=(t-state.night.day)*24.
			if since>=29.:
				if state.night.fine and since<31.:win("dark")
				state.erase("night")

# The whole steps of something that grows with the days, shown on the page as they come.
func some_of(id:String,by:float):
	if has(id):return
	var n=clampi(int(by),0,feats.ALL[feats.number(id)][6])
	if n==feats.steps(id):return
	if n<feats.steps(id):feats.lose(id)
	for k in n:some(id,str(k))

func dead(p:Vector2):
	var u=life.undead
	# A siege: who came beat on his walls, and nothing gave way.
	if state.has("siege"):
		var s=state.siege
		if s.broken or life.time-s.time>1. or p.distance_to(s.p)>70.:state.erase("siege")
		elif s.beaten:
			var about=u.list.any(func(z):return z.heat>0. and z.p.distance_to(p)<45.)
			s.still=0. if about else s.still+.5
			if s.still>=15.:
				win("siege")
				state.erase("siege")
	if state.has("march"):
		var near=u.list.filter(func(z):return z.has("march") and z.p.distance_to(p)<45.).size()
		state.march.near=maxi(state.march.near,near)
		if u.chasing>0 or life.driving():state.march.seen=true
	base(p)
	wolves(p)

# Into a military base on foot and out again, and none of them ever saw him.
func base(p:Vector2):
	if has("ghost"):return
	var s=Landmark.at(p)
	if state.has("ghost"):
		var g=state.ghost
		if life.undead.chasing>0 or life.driving():g.seen=true
		if life.undead.list.any(func(z):return z.p.distance_to(p)<32.):g.met=true
		if not s.is_empty() and s.kind=="base":
			g.time+=.5
			if p.distance_to(s.p)<s.half.length()*.5:g.deep=true
			return
		if p.distance_to(g.p)<g.far+12.:return
		if g.met and g.deep and not g.seen and g.time>=40.:win("ghost")
		state.erase("ghost")
	elif not s.is_empty() and s.kind=="base" and not life.driving():
		state.ghost={"p":s.p,"far":s.half.length(),"time":0.,"seen":life.undead.chasing>0,"met":false,"deep":false}

func wolves(p:Vector2):
	if has("wolves"):return
	var near=INF
	for h in life.wild.herds.values():
		if h.kind!=Beasts.WOLF:continue
		for a in h.list:
			var d=a.p.distance_to(p)
			near=minf(near,d)
			if d<24. and h.get("bold",0.)>=.4 and dark() and outside():state.wolves=0.
	if not state.has("wolves"):return
	state.wolves=state.wolves+.5 if near>50. else 0.
	if state.wolves>=8.:
		win("wolves")
		state.erase("wolves")

# Water that kills in minutes, and warm again afterwards.
func water():
	if has("cold"):return
	if life.swimming and life.water_warmth()<4.:state.icy=state.get("icy",0.)+.5
	elif state.get("icy",0.)>=4. and not life.swimming and life.body.core>=36.5 and life.body.cold<.2 and life.body.wetness()<.3:
		win("cold")
		state.erase("icy")

func own_roof(p:Vector2)->bool:
	return life.home.get("kind","") in ["hut"] or life.in_lean() and life.roof().get("cover",0.)>.9 or not life.house.inside and life.builds.cover_at(p)>.9

func asleep(p:Vector2):
	if life.fainted:return
	if not state.has("slept"):state.slept=snappedf(life.time,.0001)
	if own_roof(p) and life.time-state.slept>2./24.:win("roof")

func woke():
	if not on() or not state.has("slept"):return
	var long=life.time-state.slept>2./24.
	state.erase("slept")
	if long and life.house.inside:panes()

# Three panes put in with his own hands, and no broken one left in the house.
func panes():
	var h=life.house
	var all=h.fits.get(h.key_of(h.s),{}).get("gaps",{}).values()
	if all.filter(func(o):return o.get("glazed",false) and not o.get("broken",false)).size()>=3 and not all.any(func(o):return o.get("broken",false)):win("pane")

# --- Every two seconds ------------------------------------------------------------------

func places(p:Vector2):
	var town=L.nearest_node(p)
	var d=INF if town.is_empty() else p.distance_to(town.p)-town.radius
	if d<0.:
		win("edge")
		var key=str(town.p.round())
		if not has("seasons"):
			if not state.towns.has(key):state.towns[key]=0
			state.towns[key]=int(state.towns[key])|(1<<game.climate.season())
			var most=0
			for k in state.towns:most=maxi(most,bits(state.towns[k]))
			some_of("seasons",float(most))
	if life.house.inside and life.house.s.kind in ["bunker","vault"]:win("hatch")
	if not has("waters") and on_foot():shore(p)
	city(p,town,d)
	pass_(p)

static func bits(n:int)->int:
	return (n&1)+(n>>1&1)+(n>>2&1)+(n>>3&1)

func shore(p:Vector2):
	if L.dist(p)<7.:
		if L.sample(p)[4]>.5 and L.shore_distance(p)>12.:some("waters","swamp")
		elif L.salty(p):some("waters","sea")
		elif L.river(p)<9.:some("waters","river")
		else:some("waters","lake")

# Into a great city by night; in the morning he is still there, and still alive.
func city(p:Vector2,town:Dictionary,d:float):
	if has("city"):return
	var there=not town.is_empty() and town.size==4 and Cityplan.metro(town) and d<-60.
	if not state.has("city"):
		if there and dark():state.city={"p":town.p,"time":snappedf(life.time,.001)}
		return
	if not there and d>40.:state.erase("city")
	elif game.night()<.1:
		if life.time-state.city.time>1./24.:win("city")
		state.erase("city")

# On foot over the highest point of a mountain road, a hundred and twenty metres on each side.
func pass_(p:Vector2):
	if has("pass") or game.climate.season()!=WINTER:return
	if life.driving():
		state.erase("pass")
		return
	var road=L.road_at(p)
	if absf(road[0])>30.:return
	for s in L.segments_near(p):
		if Geometry2D.get_closest_point_to_segment(p,Vector2(s[0],s[1]),Vector2(s[2],s[3])).distance_to(p)>30.:continue
		var id=Vector3i(int(s[9]),int(s[10]),int(s[11]))
		var w=L.road_of(id)
		if not w.get("pass",false):continue
		var at=road[3]-crest(w)
		if state.has("pass") and state.pass.id==id:
			if at*state.pass.side<-120.:
				win("pass")
				state.erase("pass")
		elif absf(at)>=120.:state.pass={"id":id,"side":signf(at)}
		return

# Metres along the road to its highest point, not at its very ends.
static func crest(w:Dictionary)->float:
	var arc=0.
	var all=0.
	for k in w.pts.size()-1:all+=w.pts[k].distance_to(w.pts[k+1])
	var best=-INF
	var at=all*.5
	for k in w.pts.size():
		if k>0:arc+=w.pts[k-1].distance_to(w.pts[k])
		if arc<all*.25 or arc>all*.75:continue
		if w.hs[k]>best:
			best=w.hs[k]
			at=arc
	return at

func seasons(p:Vector2):
	var t:float=life.time
	var now=game.climate.season_of(t)
	var began=floorf(t/8.)*8.
	if now==(WINTER+1)%4 and state.born<=began-8.:win("winter")
	if now==WINTER and t-began<1. and not has("store"):
		var food=0.
		var wood=0.
		for things in stores(p):
			for i in things:
				var def=Items.DEF[i.id]
				if def.has("kcal") and Items.rot(i,t)<2:food+=def.kcal*i.get("size",1.)*i.n
				wood+=def.get("burn",0.)*i.n
		if food>=LARDER:some("store","food")
		if wood>=STACK:some("store","wood")

func stores(p:Vector2)->Array:
	var out=[life.bag]
	for q in life.piles:if not q.has("who") and q.p.distance_to(p)<25.:out.append(q.things)
	for k in life.builds.pieces:
		if life.builds.pieces[k].has("store") and life.builds.middle(k).distance_to(p)<25.:out.append(life.builds.pieces[k].store)
	return out

func warm(p:Vector2):
	if has("smoke") or game.climate.air_at(game.felt_chill)>-10.:return
	var r=life.builds.room_at(p)
	var own=life.house.inside and life.builds.warmth(p)>0. or not r.is_empty() and r.closed*r.roofed>.8
	if own and life.around().air>=14.:win("smoke")

# --- At the wheel -----------------------------------------------------------------------

# km: since the last time, a fifth of a second ago.
func drove(c:Dictionary,km:float):
	if not on():return
	c.km=c.get("km",0.)+km
	if c.km>=100.:win("miles")
	if game.drift_length>=60.:win("slide")
	var lamps=int(c.lamps[0]>.25)+int(c.lamps[1]>.25)
	if lamps==1 and dark() and game.lights.state>0 and life.cars.current()>0.:
		state.oneeye+=km
		if state.oneeye>=10.:win("oneeye")
	if km>0. and L.snow_depth(game.sim.p,game.climate.depth)>1.:
		state.ice+=km
		if state.ice>=5.:win("ice")
	if not has("patch") and c.on and km>0.:
		var from={}
		var own=c.get("tag","")
		for part in c.tyres+[c.battery,c]:
			if part!=null:
				var one=(part.get("belt_from","") if c.belt>0. else "") if is_same(part,c) else part.get("from","")
				if one!="" and one!=own:from[one]=true
		some_of("patch",float(from.size()))

func crashed(energy:float):
	if energy>.02:state.ice=0.

func ran_dry(c:Dictionary):
	if on():c.empty={"p":c.p if life.cars.driving==null else game.sim.p,"far":0.}

# How far he went for it, on his own feet.
func walked(p:Vector2):
	for c in life.cars.list:
		if not c.has("empty"):continue
		if life.driving():c.erase("empty")
		else:c.empty.far=maxf(c.empty.far,p.distance_to(c.empty.p))

func filled(c:Dictionary):
	if c.has("empty") and c.fuel>.3:
		if on() and c.empty.far>=120. and c.p.distance_to(c.empty.p)<25.:win("drop")
		c.erase("empty")

# --- What happens -----------------------------------------------------------------------

# One of the dead was struck by him. how: what wound() said. with: hand, gun, shot, blast, car.
func struck(z:Dictionary,how:String,with:String,quiet:=false):
	if feats==null or z.has("folk"):return
	state.calm=snappedf(life.time,.0001)
	if with in ["gun","blast"]:z.shot=true
	if how!="dead" or not on():return
	if quiet:win("unheard")
	if z.kind==Undead.RUNNER and with in ["hand","shot"] and not z.has("shot"):win("runner")

func last_round(z:Dictionary,p:Vector2):
	if on() and z.p.distance_to(p)<2.6:win("shell")

func besieged(n:int):
	if n>0:state.siege={"time":snappedf(life.time,.001),"p":life.here(),"beaten":false,"broken":false,"still":0.}

func beaten(gave_way:bool):
	if not state.has("siege"):return
	state.siege.beaten=true
	if gave_way:state.siege.broken=true

func marching():state.march={"near":0,"seen":false}

func marched():
	if on() and state.has("march") and state.march.near>=6 and not state.march.seen:win("horde")
	state.erase("march")

func crate(c:Dictionary):
	if on() and life.time-c.day<.25 and not life.undead.list.any(func(z):return z.p.distance_to(c.p)<9.):win("crate")

func lightning(p:Vector2):
	if on() and outside() and p.distance_to(life.here())<20.:bolt=3.

func lit_fire(with:String):
	if on() and with=="fire_drill" and game.weather.rain+game.weather.snowfall>.12 and life.overhead()<.5:win("wetfire")

func healed(w:Dictionary):
	if on() and w.kind=="bite" and w.get("washed",99.)<5. and not w.has("bad"):win("bite")

func made(what:String):
	if not on():return
	if what=="flour":some("bread","flour")
	if what.begins_with("fix_"):win("solder")

# Something on wheels, on rails or on a runway was gone through.
func searched(place:Array):
	if not on():return
	if place[0]=="plane" and place.size()>3 and place[3]=="plane":win("plane")
	if not place[0] in TRAIN or has("train"):return
	# The cars beside this one. When all that hang together have been searched he is through.
	var beside=[]
	for k in game.scene.chunks:
		for q in game.scene.chunks[k].places:
			if q[0] in TRAIN and q[1]!=place[1] and q[1].distance_to(place[1])<17.:beside.append(life.key_of(q))
	state.trains[life.key_of(place)]=beside
	var seen={}
	var next=[life.key_of(place)]
	while not next.is_empty():
		var key=next.pop_back()
		if seen.has(key):continue
		if not state.trains.has(key):return
		seen[key]=true
		next.append_array(state.trains[key])
	if seen.size()>=3:win("train")
	if state.trains.size()>60:state.trains={}

func heard(dt:float,kind:String,clear:float):
	if kind!="live" or clear<life.Saga.CLEAR:
		voice=0.
		return
	voice+=dt
	if voice>=3. and on():win("voice")
