extends RefCounted
# His own hour on the air. Once the relay on the hill runs again he may speak there every
# evening from six to nine: one message for a night. Who hears it depends on how far the mast
# carries, on the weather and on how often he was there; what he says brings somebody:
# people, goods, a hint, or the dead. The answers come in the days after. All words are in
# life/tale_tr.gd ("air.").
const L=preload("res://world/land.gd")
const Items=preload("res://life/items.gd")
const Tale=preload("res://life/tale.gd")
const PALE:=Color("dcd6c6")
const FAINT:=Color("8b9794")
const AMBER:=Color("f2b45c")
const EMBER:=Color("d9483b")
const TEAL:=Color("7fd8c4")
const TONES:=[PALE,AMBER,TEAL,EMBER]
const FROM:=18.
const TILL:=21.
# Litres the generator beside the mast holds, and what an evening takes.
const TANK:=8.
const EVENING:=1.
const MOST:=24
# What he says, and how risky 0..3
const SAYINGS:=[["here",2],["road",0],["trade",1],["warn",0],["names",1],["song",3]]
# What he may ask for, the most needed first.
const ASKED:=["antibiotic","bandage","matches","salt","painkiller","rounds","batteries"]
var life
var chosen:=0
var state:={}
var look:=0.
# What he would give, worked out when the page is opened: {"id","n","want","m"}
var deal:={}

func setup(to):
	life=to
	state=blank()

# heard: who listens. nights: how often he spoke. last: the day of the last time.
# trust: how far his word counts, 0..1. herd: the last great one he saw {"at","way"}.
# due: what is still to come [{"at","kind",..}]. log: what came back [time,title,text,tone]
static func blank()->Dictionary:
	return {"heard":0,"nights":0,"last":-1.,"fuel":5.,"trust":0.,"due":[],"log":[]}

func clear():
	state=blank()
	deal={}
	chosen=0

func pack()->Dictionary:return state

func unpack(from:Dictionary):
	clear()
	state.merge(from,true)

func fixed()->bool:return life.story.state.get("fixed",false) and life.story.state.has("relay")
func mast()->Vector2:return life.story.state.relay
func live()->bool:return state.last==floorf(life.time) and hour()<TILL and hour()>=FROM
func hour()->float:return life.game.climate.hour_of(life.time)

# Kilometres: a high hill carries far, a storm swallows half of it.
func reach()->int:
	if not fixed():return 0
	return maxi(3,roundi(clampf(8.+L.y(mast())*.11,8.,22.)*(1.-.5*clampf(life.game.climate.severe,0.,1.))))

# A little of what he said on the air comes before him wherever he meets somebody new.
func fame()->float:return snappedf(state.trust*.2,.01)

# --- At the relay -----------------------------------------------------------------------

func offers()->Array:
	var out=[life.offer("onair","YAYIN",Tale.say("air.name"))]
	if state.fuel<TANK-.5 and can().size()>0:out.append(life.offer("airfuel","DOLDUR",Tale.say("air.fuel")))
	return out

func can()->Array:
	var b=life.cars.thing("canister",func(i):return i.get("petrol",0.))
	return b if not b.is_empty() and b[1].get("petrol",0.)>.1 else []

func fill():
	var b=can()
	if b.is_empty():return
	var by=minf(TANK-state.fuel,b[1].petrol)
	b[1].petrol=snappedf(b[1].petrol-by,.01)
	state.fuel=snappedf(state.fuel+by,.01)
	life.game.fx.play_sound("splash",.2,1.6)
	life.say(Tale.say("air.filled",[state.fuel,TANK]),4.)
	life.unsaved=life.SAVE_EVERY

func open():
	deal=bargain()
	var s=life.game.hud.life_screen
	s.open="onair"
	s.reset()

# Why he cannot say this now; "" when he can.
func bar(id:String)->String:
	if state.last==floorf(life.time):return Tale.say("air.no.said")
	if hour()<FROM or hour()>=TILL:return Tale.say("air.no.hour")
	if state.fuel<EVENING-.01:return Tale.say("air.no.fuel")
	return lack(id)

func lack(id:String)->String:
	match id:
		"trade":
			if deal.is_empty():return Tale.say("air.no.trade")
			if state.due.any(func(d):return d.kind=="trade"):return Tale.say("air.no.twice")
		"warn":if not herd_seen():return Tale.say("air.no.warn")
		"names":if life.lastday.names().is_empty():return Tale.say("air.no.names")
		"road":if town()=="":return Tale.say("air.no.road")
	return ""

func herd_seen()->bool:
	return state.has("herd") and life.time-state.herd.at<1.5 and not state.herd.get("told",false)

# A great many of the dead went by, way: where to.
func saw(way:Vector2):
	state.herd={"at":snappedf(life.time,.01),"way":way.normalized().snappedf(.01)}

func town()->String:
	var n=L.nearest_node(mast())
	return n.name if not n.is_empty() else ""

# What he has too much of for what he has none of.
func bargain()->Dictionary:
	var want=""
	for id in ASKED:
		if want=="" and Items.count(life.bag,id)==0:want=id
	if want=="":return {}
	var m={"rounds":8,"bandage":3,"painkiller":2,"batteries":2}.get(want,1)
	# Strangers ask more than a thing is worth, as at any trader.
	var worth=life.folk.value(Items.make(want,m))*1.6
	var best={}
	for i in life.bag:
		var d=Items.DEF[i.id]
		if i.n<3 or d.has("tool") or d.has("slot") or i.id in ASKED:continue
		var each=life.folk.value({"id":i.id,"n":1},0.)
		if each<=0.:continue
		var n=ceili(worth/each)
		# No more than two thirds of it, and not a cartload.
		if n>i.n*2/3 or Items.DEF[i.id].kg*n>9.:continue
		if best.is_empty() or n/float(i.n)<best.share:best={"id":i.id,"n":n,"want":want,"m":m,"share":n/float(i.n)}
	return best

func quote(id:String)->String:
	match id:
		"road":return Tale.say("air.road.said",[town()]) if town()!="" else Tale.say("air.quiet")
		"trade":return Tale.say("air.trade.said",[named(deal.id,deal.n),named(deal.want,deal.m)]) if not deal.is_empty() else Tale.say("air.quiet")
		"warn":return Tale.say("air.warn.said",[toward(state.herd.way)]) if herd_seen() else Tale.say("air.quiet")
		"names":
			var all=life.lastday.names().slice(0,4).map(func(h):return h.name)
			return Tale.say("air.names.said",[". ".join(all)]) if not all.is_empty() else Tale.say("air.quiet")
	return Tale.say("air.%s.said"%id)

static func named(id:String,n:int)->String:return ("%d "%n if n>1 else "")+Items.DEF[id].name.to_lower()

static func toward(way:Vector2)->String:
	return Tale.get_("air.ways")[posmod(roundi(Vector2(way.x,-way.y).angle()/(PI*.25)),8)]

# --- He speaks --------------------------------------------------------------------------

func speak(id:String):
	if bar(id)!="":return
	var r=RandomNumberGenerator.new()
	r.seed=hash([L.SEED,"air",state.nights,int(life.time)])
	state.fuel=snappedf(maxf(0.,state.fuel-EVENING),.01)
	state.last=floorf(life.time)
	state.nights+=1
	var far=reach()
	var most=mini(MOST,roundi(far*.8+state.trust*6.))
	state.heard=clampi(state.heard+{"here":1,"road":2,"trade":1,"warn":2,"names":1,"song":2}[id]+(1 if r.randf()<.4 else 0),state.heard,maxi(state.heard,most))
	# Out of ten who might hear it, so many do.
	var chance=clampf(.4+state.heard*.05,.4,.92)
	var after=func(a:float,b:float)->float:return snappedf(life.time+r.randf_range(a,b),.01)
	match id:
		"here":
			trust(.02)
			var roll=r.randf()
			var who="robbers" if roll<.24*life.person.k("rob") and life.time-life.began>3. else ("trader" if roll<.5 else "needy")
			if r.randf()<chance and life.folk.share>0.:wait_for({"kind":"guest","who":who,"at":after.call(.6,1.7)})
			else:wait_for({"kind":"static","at":after.call(.8,1.1)})
		"road":
			trust(.06)
			wait_for({"kind":"tip" if r.randf()<chance else "thanks","at":after.call(.8,1.6)})
		"trade":
			var part=life.folk.cut(life.bag,life.bag.filter(func(i):return i.id==deal.id and i.n>=deal.n).front(),deal.n)
			var p=life.game.walker.safe(mast()+Vector2(1.9,2.2)).snappedf(.01)
			life.leave_at(p,[part])
			wait_for({"kind":"trade","at":after.call(.8,1.9),"p":p,"id":deal.id,"n":deal.n,"want":deal.want,"m":deal.m,"fair":r.randf()<.8+state.trust*.15})
			deal={}
		"warn":
			state.herd.told=true
			trust(.15)
			wait_for({"kind":"spared","at":after.call(.8,1.5)})
		"names":
			life.mind.lift(.05)
			for h in life.lastday.names().slice(0,4):
				h.called=true
				if r.randf()<chance*.42 and life.folk.share>0. and not state.due.any(func(d):return d.kind=="kin"):wait_for({"kind":"kin","name":h.name,"at":after.call(.7,2.2)})
			trust(.04)
			if not state.due.any(func(d):return d.kind=="kin"):wait_for({"kind":"nobody","at":after.call(.8,1.2)})
		"song":
			life.mind.lift(.16)
			life.mind.bored=maxf(0.,life.mind.bored-.4)
			if life.person.k("dead")>0.:
				var n=r.randi_range(5,9)
				life.undead.send(n,mast()+Vector2.from_angle(r.randf()*TAU)*170.,mast(),r.randf_range(70.,120.))
			wait_for({"kind":"song","at":after.call(.8,1.3)})
	life.game.fx.play_sound("radio",.4)
	# The generator beside the mast is heard over the plain, music farther still.
	life.sound(mast(),220. if id=="song" else 95.)
	life.unsaved=life.SAVE_EVERY

func trust(by:float):state.trust=snappedf(clampf(state.trust+by,0.,1.),.01)
func wait_for(what:Dictionary):state.due.append(what)

# --- What comes back --------------------------------------------------------------------

func step(dt:float):
	look-=dt
	if look>0.:return
	look=1.
	if state.nights==0:return
	# Who hears nothing for three days turns the dial on.
	if state.last>=0. and life.time-state.last>4. and state.heard>1:
		if not state.has("fade"):state.fade=snappedf(life.time+1.,.01)
		elif life.time>=state.fade:
			state.heard-=1
			state.fade+=1.
	else:state.erase("fade")
	for d in state.due.duplicate():
		if life.time>=d.at and happen(d):state.due.erase(d)

# true when it is over with.
func happen(d:Dictionary)->bool:
	var late=life.time-d.at
	match d.kind:
		"guest":
			# He asks his way to the light under the mast; far from there nobody finds him.
			if near(1600.):
				if late>3.:pass
				elif not life.folk.may_come():return false
				elif life.folk.visit(d.who,Tale.say("air.hello.guest") if d.who!="robbers" else ""):
					note("air.guest" if d.who!="robbers" else "air.bad",1 if d.who!="robbers" else 3)
					return true
				else:return false
			elif late<.6:return false
			note("air.missed",0)
		"kin":
			if near(1600.) and late<=3.:
				if not life.folk.may_come():return false
				if not life.folk.visit("needy",Tale.say("air.hello.kin",[d.name]),[Items.make("honey"),Items.make("chocolate",2),Items.make("bandage",2),Items.make("tea_bag",3)]):return false
				note("air.kin",2,[d.name])
				life.mind.lift(.15)
				return true
			if late<.6:return false
			note("air.kin.far",2,[d.name])
			life.mind.lift(.1)
		"tip":
			var q=life.folk.rumour()
			if q.is_empty():note("air.thanks",2)
			else:
				life.folk.learn_of(q)
				note("air.tip",2,[q[2]])
			trust(.03)
		"trade":return traded(d)
		"spared":
			note("air.spared",2)
			trust(.05)
			state.heard=mini(MOST,state.heard+1)
		"thanks":note("air.thanks",2)
		"song":note("air.tune",1)
		"nobody":note("air.nobody",0)
		"static":note("air.static",0)
	return true

# Whoever comes for it waits until he is out of sight.
func traded(d:Dictionary)->bool:
	if near(90.,d.p):return false
	var pile=life.piles.filter(func(q):return q.p.distance_to(d.p)<.4).front() if life.piles.any(func(q):return q.p.distance_to(d.p)<.4) else null
	if pile==null or Items.count(pile.things,d.id)<d.n:
		note("air.trade.none",3)
		trust(-.12)
		state.heard=maxi(0,state.heard-2)
		return true
	Items.take(pile.things,d.id,d.n)
	if d.fair:
		Items.put(pile.things,Items.make(d.want,d.m))
		note("air.trade.done",0,[named(d.id,d.n),named(d.want,d.m)])
		trust(.05)
	else:note("air.trade.robbed",3)
	if pile.things.is_empty():life.piles.erase(pile)
	life.redraw_heaps()
	return true

func near(far:float,p:=Vector2.INF)->bool:return fixed() and life.here().distance_to(p if p!=Vector2.INF else mast())<far

# key: [title, text] in life/tale_tr.gd. He hears of it at once with a set on him.
func note(key:String,tone:int,with:=[]):
	var words:Array=Tale.get_(key)
	var text=words[1]%with if "%" in words[1] else words[1]
	state.log.push_front([snappedf(life.time,.001),words[0],text,tone])
	if state.log.size()>6:state.log.resize(6)
	if life.has("radio") or life.has("field_radio"):life.say(Tale.say("air.came",[words[0]]),6.)
	life.unsaved=life.SAVE_EVERY

func day_of(t:float)->String:
	var n=int(floorf(life.time)-floorf(t))
	return Tale.say("air.today") if n==0 else (Tale.say("air.yesterday") if n==1 else Tale.say("air.ago",[n]))

# --- The page ---------------------------------------------------------------------------

func box(hud)->Rect2:return Rect2(hud.size.x*.5-372.,12.,744.,hud.size.y-24.)
func card(hud,i:int)->Rect2:
	var r=box(hud)
	return Rect2(r.position.x+16.+(i%2)*176.,r.position.y+76.+(i/2)*50.,170.,44.)
func go_box(hud)->Rect2:
	var r=box(hud)
	return Rect2(r.position.x+16.,r.end.y-50.,346.,36.)

func touch(p:Vector2)->bool:
	var hud=life.game.hud
	var r=box(hud)
	if not r.has_point(p):return false
	if p.x>r.end.x-46. and p.y<r.position.y+42.:hud.life_screen.close()
	for i in SAYINGS.size():if card(hud,i).has_point(p):chosen=i
	if go_box(hud).has_point(p):speak(SAYINGS[chosen][0])
	return true

func draw(hud):
	if not fixed():return
	var on_air=live()
	var clock=Time.get_ticks_msec()*.001
	var id:String=SAYINGS[chosen][0]
	var r=box(hud)
	hud.frame(r,Color(.022,.04,.048,.97),Color(1.,.75,.35,.24),14)
	var x=r.position.x+16.
	hud.label(Vector2(x,r.position.y+26.),Tale.say("air.title"),16,PALE)
	hud.label(Vector2(x,r.position.y+43.),Tale.say("air.sub",[state.nights+(0 if on_air else 1)]),11,FAINT)
	hud.label(Vector2(x,r.position.y+66.),Tale.say("air.ask"),10,AMBER)
	var c=Vector2(r.end.x-24.,r.position.y+22.)
	hud.pen.line(c-Vector2(6,6),c+Vector2(6,6),PALE,2.,true)
	hud.pen.line(c+Vector2(-6,6),c+Vector2(6,-6),PALE,2.,true)
	for i in SAYINGS.size():
		var b=card(hud,i)
		var on=i==chosen
		hud.frame(b,Color(.13,.105,.06,.95) if on else Color(.05,.08,.092,.9),Color(AMBER,.75) if on else Color(1.,1.,1.,.09),8)
		hud.label(b.position+Vector2(12,18),Tale.get_("air.%s"%SAYINGS[i][0])[0],13,AMBER if on else (PALE if lack(SAYINGS[i][0])=="" else FAINT))
		hud.label(b.position+Vector2(12,33),Tale.say("air.risk"),10,FAINT)
		for k in 3:hud.draw_rect(Rect2(b.position.x+38.+k*10.,b.position.y+26.,7.,6.),(EMBER if SAYINGS[i][1]==3 else AMBER) if k<SAYINGS[i][1] else Color(1.,1.,1.,.13))
	var y=card(hud,5).end.y+18.
	for row in split(hud,quote(id) if not on_air else Tale.say("air.over"),340.,12):
		hud.label(Vector2(x,y),row,12,PALE)
		y+=16.
	y+=2.
	for row in split(hud,Tale.get_("air.%s"%id)[1],340.,11):
		hud.label(Vector2(x,y),row,11,FAINT)
		y+=14.
	var g=go_box(hud)
	var no="" if on_air else bar(id)
	if no!="":
		hud.frame(g,Color(.05,.08,.092,.9),Color(1.,1.,1.,.1),10)
		hud.label(g.get_center()+Vector2(0,4),no,hud.fit(no,12,g.size.x-20.),FAINT,true)
	else:
		hud.box(g,EMBER if on_air else AMBER,10)
		hud.label(g.get_center()+Vector2(0,5),Tale.say("air.live") if on_air else Tale.say("air.go"),14,Color("fff3e4") if on_air else hud.INK,true)
	# --- The night outside: the mast, how far it carries, and who listens.
	var m=Rect2(r.position.x+378.,r.position.y+48.,r.size.x-394.,166.)
	hud.box(m,Color("070d11"),8)
	var mid=Vector2(m.get_center().x,m.end.y-34.)
	for k in 5:
		var far=26.+k*26.
		var wave=fposmod(clock*.35+k*.2,1.)
		var pts=PackedVector2Array()
		for i in 41:
			var a=PI+PI*i/40.
			var q=mid+Vector2(cos(a)*far*1.28,sin(a)*far*.9)
			if m.grow(-3.).has_point(q):pts.append(q)
		if pts.size()>1:hud.pen.path(pts,Color(AMBER,(.34 if on_air else .16)*(1.-k*.13)*(1. if not on_air else .5+wave)),1.2)
	var land=PackedVector2Array([Vector2(m.position.x,m.end.y)])
	for i in 53:
		var u=i/52.
		var hill=22.+7.*sin(u*7.+.6)+5.*sin(u*17.)+16.*exp(-pow((u-.5)*7.,2.))
		land.append(Vector2(m.position.x+u*m.size.x,m.end.y-hill))
	land.append(m.end)
	hud.pen.face(land,Color("10191d"))
	var top=Vector2(mid.x,m.end.y-78.)
	var foot=Vector2(mid.x,m.end.y-40.)
	hud.draw_line(foot+Vector2(-6,0),top,Color("3d4a50"),1.5)
	hud.draw_line(foot+Vector2(6,0),top,Color("3d4a50"),1.5)
	for k in 4:hud.draw_line(foot.lerp(top,k*.22)+Vector2(-6.*(1.-k*.22),0),foot.lerp(top,k*.22+.2)+Vector2(6.*(.8-k*.22),0),Color("3d4a50"),1.)
	hud.pen.circle(top,2.6,EMBER if on_air or fmod(clock,1.6)<.8 else Color(EMBER,.3),true,-1,true)
	# A light for each who listens.
	for k in state.heard:
		var u=.05+.9*fposmod(k*.61803+.02,1.)
		if absf(u-.5)<.06:u+=.12
		var q=Vector2(m.position.x+u*m.size.x,m.end.y-12.-4.*float((k*5)%3))
		hud.draw_rect(Rect2(q-Vector2(4,4),Vector2(9,9)),Color(1.,.72,.3,.13))
		hud.draw_rect(Rect2(q-Vector2(1,1),Vector2(3,3)),Color("ffcf7a"))
	hud.label(m.position+Vector2(10,18),Tale.say("air.heard",[state.heard]) if state.heard>0 else Tale.say("air.unheard"),12,PALE)
	hud.label(m.position+Vector2(10,33),Tale.say("air.reach",[reach()]),10,FAINT)
	var tank=Rect2(m.end.x-74.,m.position.y+11.,62.,8.)
	hud.frame(tank,Color(0,0,0,0),FAINT,2)
	hud.draw_rect(Rect2(tank.position+Vector2(2,2),Vector2((tank.size.x-4.)*state.fuel/TANK,4)),AMBER)
	hud.label(Vector2(tank.position.x,tank.end.y+14.),Tale.say("air.tank",[state.fuel]),10,FAINT)
	# --- What came back
	var v=m.end.y+20.
	hud.label(Vector2(m.position.x,v),Tale.say("air.answers"),10,AMBER)
	v+=16.
	if state.log.is_empty():
		for row in split(hud,Tale.say("air.none"),m.size.x-12.,11):
			hud.label(Vector2(m.position.x+10.,v+2.),row,11,FAINT)
			v+=15.
	for a in state.log.slice(0,3):
		var ago=day_of(a[0])
		hud.draw_rect(Rect2(m.position.x,v-9.,2.,34.),Color(TONES[int(a[3])],.8))
		hud.label(Vector2(m.position.x+10.,v+2.),a[1],12,PALE)
		var day=hud.font.get_string_size(ago,HORIZONTAL_ALIGNMENT_LEFT,-1,10).x
		hud.label(Vector2(m.end.x-day,v+2.),ago,10,FAINT)
		hud.label(Vector2(m.position.x+10.,v+19.),a[2],hud.fit(a[2],11,m.size.x-14.),Color(PALE,.75))
		v+=47.

func split(hud,text:String,wide:float,size:int)->Array:
	var out=[]
	var row=""
	for w in text.split(" "):
		var longer=w if row=="" else row+" "+w
		if row!="" and hud.font.get_string_size(longer,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>wide:
			out.append(row);row=w
		else:row=longer
	out.append(row)
	return out
