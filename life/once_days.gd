extends RefCounted
# The six days of life/once.gd and the walk afterwards: who is in the street, what stands
# there, and what happens one after another. Places are metres from the square
# (life/once_place.gd): x along the main street, minus y on the side of the square.
const L=preload("res://world/land.gd")
const Batch=preload("res://world/batch.gd")
const Tale=preload("res://life/tale.gd")
# Tables of the café in the lot of the square (world/lots.gd, main_square).
const TABLES:=[Vector2(1.6,1.4),Vector2(4.,.8),Vector2(1.2,4.),Vector2(4.2,3.8),Vector2(2.8,-3.6)]
# Season, hour, clouds, and how much falls for each day: like the forced weather of the climate.
const SKY:=[[9.,10.7,.2,0.],[11.,8.6,.95,0.],[11.,17.3,.6,0.],[13.,15.6,.6,0.],[18.,21.55,.75,.3],[18.,17.1,.8,.12],[41.,10.9,.5,0.]]
const WOMEN:=["Alice","Clara","Edith","Grace","Ingrid","Karen","Martha","Olive","Rose","Thea","Wilma","Ellen"]
var o
var g
var place
var c
var t
var surge
var start:=Vector2.ZERO
var face:=Vector2.ZERO
# Persons of the day by a name.
var who:={}
var a_look:=1
var b_look:=7
var each_:=Callable()
var glows:=[]

func setup(once):
	o=once
	g=o.game
	place=o.place
	c=o.people
	t=o.cars
	surge=o.life.surge
	who={}
	glows=[]
	each_=Callable()
	face=Vector2.ZERO
	var names=o.with()
	a_look=1 if names.a in WOMEN else 7
	b_look=3 if names.b in WOMEN else 2

# Nothing holds on to it any more.
func drop():
	for a in who.values():if a is Dictionary:a.erase("then")
	who={}
	glows=[]
	each_=Callable()

func v(x:float,y:float)->Vector2:return place.v(x,y)
func yaw(a:float)->float:return a+place.turn
func at_square()->Vector2:return o.room_for(v(-5.5,-6.9))

func make(day:int)->Array:
	var s=SKY[day]
	sky(s[0],s[1],s[2],s[3])
	current()
	if day<4:roads()
	return call("day_%d"%(day+1))

func each(dt:float):
	for q in glows:
		surge.extra.append(q[0])
		if surge.dark() and q.size()>1:surge.extra_pools.append(q[1])
	if each_.is_valid():each_.call(dt)

func sky(season:float,hour:float,cloud:float,falls:=0.):
	g.climate.forced=[]
	g.set_date(season+hour/24.)
	# [falling, clouds, storm, omen, kind, heat, cold, fog]
	g.climate.forced=[falls,cloud,0.,0.,g.climate.STORM,0.,0.,0.]
	g.climate.refresh()
	g.weather.reset(g.climate)

# Every lamp has what it needs; without it no window is lit.
func current(on:=true):
	surge.stop()
	if not on:return
	surge.steady=true
	surge.now={"why":"steady","p":place.o,"t":9.,"long":1e9,"runs":[]}
	for k in 6:surge.now.runs.append([[0.,1e9]])
	surge.heat.fill(9.)
	surge.level.fill(1.)

# --- Setting out ----------------------------------------------------------------------------

func roads():
	# As far as the main street runs straight, and on to where it goes.
	var far=[0.,0.]
	for k in 2:
		var s=[1.,-1.][k]
		for d in range(50,96,5):
			var road=L.road_at(v(s*d,0.))
			if absf(road[0])>.7 or L.dist(v(s*d,0.))<8.:break
			far[k]=float(d)
	var e:float=far[0]
	var w:float=far[1]
	var lights=surge_lights()
	t.route("w",[v(e,-2),v(-w,-2)],[[e-place.jx-8.9,false]] if lights else [])
	t.route("e",[v(-w,2),v(e,2)],[[w+place.jx-7.1,false]] if lights else [])
	var deep=44.
	if place.side==1:
		t.route("n",[place.off(deep,-2.),place.off(8,-2.),place.off(4.6,-2.8),place.off(2.6,-4.8),v(place.jx+8.4,2),v(e,2)],[[deep-9.,true]] if lights else [])
		t.route("s",[v(e,-2),v(place.jx+1.8,-2),v(place.jx-.6,-.8),v(place.jx-1.8,2.),place.off(6,2.),place.off(deep,2.)],[[e-place.jx-8.9,false]] if lights else [])
	else:
		t.route("n",[place.off(deep,-2.),place.off(8,-2.),place.off(4.6,-2.8),place.off(2.6,-4.8),v(place.jx-8.4,-2),v(-w,-2)],[[deep-9.,true]] if lights else [])
		t.route("s",[v(-w,2),v(place.jx-1.8,2),v(place.jx+.6,.8),v(place.jx+1.8,-2.),place.off(6,2.),place.off(deep,2.)],[[w+place.jx-7.1,false]] if lights else [])
	east=e
	west=w
var east:=60.
var west:=60.

func surge_lights()->bool:
	var p=v(place.jx,0.)
	return g.scene.settlement.structures.any(func(q):return q.kind=="pole" and q.has("heads") and Vector2(q.base.x,q.base.z).distance_to(p)<15.)

# Somebody who stands there, or as near as there is room.
func stand(look:int,p:Vector2,clip:="stand",turn:=0.,extra:={})->Dictionary:
	return c.add(look,o.room_for(p),clip,yaw(turn),extra)

func facing(look:int,p:Vector2,to:Vector2,clip:="stand",extra:={})->Dictionary:
	var a=stand(look,p,clip,0.,extra)
	a.yaw=Vector2.UP.angle_to(to-a.p)
	a.face=to
	return a

# On a chair of the café: which table, which side.
func seat(look:int,table:int,side:int,clip:="sit")->Dictionary:
	var turn=side*PI*.5
	var mid=place.on_lot(TABLES[table].x,TABLES[table].y)
	var at=place.on_lot(TABLES[table].x+sin(turn)*.56,TABLES[table].y+cos(turn)*.56)
	return c.add(look,at,clip,Vector2.UP.angle_to(mid-at),{"y":L.y(at)})

func stroller(look:int,pts:Array,go:="walk",pace:=1.3,extra:={})->Dictionary:
	var a=c.add(look,o.room_for(pts[0]),"stand",0.,{"go":go,"pace":pace}.merged(extra))
	for q in pts.slice(1):a.way.append(clear_of(q))
	a.v=pace
	if not a.way.is_empty():a.yaw=Vector2.UP.angle_to(a.way[0]-a.p)
	return a

# On a way between houses and lamps nobody may be led into one.
func clear_of(p:Vector2)->Vector2:
	var near=g.scene.solids_near(p,3.)+o.solids
	for i in 8:
		var hit=null
		for s in near:if p.distance_to(Vector2(s.x,s.y))<s.z+.36:hit=s
		if hit==null:return p
		var d=p-Vector2(hit.x,hit.y)
		p=Vector2(hit.x,hit.y)+(d.normalized() if d.length()>.05 else Vector2.from_angle(place.turn+PI*.5))*(hit.z+.42)
	return p

# He goes to and fro between these places for as long as the day lasts.
func patrol(look:int,pts:Array,go:="walk",pace:=1.25)->Dictionary:
	var a=stroller(look,pts,go,pace)
	a.beat=pts.duplicate()
	a["then"]=turn_back
	return a

func turn_back(a:Dictionary):
	a.beat.reverse()
	a["wait_"]=1.5+2.*L.hash2(a.who,a.beat.size(),5)
	for q in a.beat.slice(1):a.way.append(clear_of(q))

func parked(route:String,x:float,kind:String,col:int,off:=0.,skew:=0.,lit:=false)->Dictionary:
	# x: where in the street; the route decides which way it looks.
	var s=(east-x) if route=="w" else ((x+west) if route=="e" else x)
	var k=t.car(route,s,kind,col,0.)
	k.parked=true
	k.v=0.
	k.off=off
	k.skew=skew
	k.lit=lit
	t.put(k,0.,true)
	return k

func drives(route:String,x:float,kind:String,col:int,speed:=7.5)->Dictionary:
	return t.car(route,clampf((east-x) if route=="w" else ((x+west) if route=="e" else x),0.,t.length(route)),kind,col,speed)

func in_street(name:String,p:Vector2,lines:String,text:=Tale.say("once.look"),title:=""):
	o.spots.append({"p":p,"text":text,"name":title,"say":[name,o.words(lines)]})

func speaks(a:Dictionary,name:String,lines:String):
	o.spots.append({"p":a.p,"a":a,"text":Tale.say("once.talk"),"name":name,"say":[name,o.words(lines)]})

func goal(day:int,i:int)->String:return o.words("once.%d.goal"%day)[i]
func question(day:int)->Array:return o.words("once.%d.ask"%day)

func tell_did(day:int,i:int):o.talk("",o.words("once.%d.did"%day)[i])

# To his own door; what it leads to is the next beat.
func home(day:int,i:int,extra:={})->Dictionary:
	return {"goal":goal(day,i),"at":o.before("mine"),"use":[Tale.say("once.in"),Tale.say("once.home")]}.merged(extra)

# --- Things ----------------------------------------------------------------------------------

func bags(p:Vector2,a:float):
	var block=t.Block.new()
	t.Story.scene(block,Vector2.ZERO,0.,"siege",.3)
	var node=o.thing(block.shadow,p,yaw(a))
	node.position-=Vector3.UP*L.y(Vector2.ZERO)
	for x in [-1.2,-.4,.4,1.2]:
		var q=p+Vector2(x,0.).rotated(yaw(a))
		o.solids.append(Vector3(q.x,q.y,.5))

func barrier(p:Vector2,a:float):
	var b=Batch.new()
	b.tag=Vector2(5.,.05)
	for i in 5:
		b.box(Vector3(-1.+i*.5,.95,0),Vector3(.5,.22,.05),Color("c8412f") if i%2==0 else Color("e8e2d2"))
		b.box(Vector3(-1.+i*.5,.55,0),Vector3(.5,.16,.05),Color("e8e2d2") if i%2==0 else Color("c8412f"))
	for x in [-1.,1.]:
		b.box(Vector3(x,.5,0),Vector3(.07,1.05,.07),Color("6a6d6e"))
		b.box(Vector3(x,.04,0),Vector3(.08,.08,.7),Color("4a4c4d"))
	o.thing(b,p,yaw(a),[[-1.,0.,.3],[-.4,0.,.3],[.2,0.,.3],[.9,0.,.3]])

func tent(p:Vector2,a:float,torn:=false):
	var b=Batch.new()
	b.tag=Vector2(5.,.05 if not torn else .5)
	var cloth=Color("dcd9cc") if not torn else Color("b9b7ab")
	for x in [-1.8,1.8]:for z in [-1.5,1.5]:b.box(Vector3(x,1.05,z),Vector3(.08,2.1,.08),Color("8b8e8e"))
	for s in ([-1.,1.] if not torn else [-1.]):
		b.quad(Vector3(-2.1,2.1,s*1.75),Vector3(2.1,2.1,s*1.75),Vector3(2.1,3.,0),Vector3(-2.1,3.,0),cloth)
		b.quad(Vector3(2.1,2.1,s*1.75),Vector3(-2.1,2.1,s*1.75),Vector3(-2.1,3.,0),Vector3(2.1,3.,0),cloth)
		b.box(Vector3(0,2.02,s*1.75),Vector3(4.2,.24,.03),cloth*.9)
	if not torn:b.box(Vector3(0,2.05,1.78),Vector3(.5,.14,.03),Color("b8352b"))
	b.box(Vector3(0,.4,-.4),Vector3(2.2,.8,.7),Color("7d8a86"))
	if not torn:
		b.box(Vector3(.4,.83,-.4),Vector3(.42,.04,.3),Color("e6e2d4"))
		b.box(Vector3(-.4,.83,-.4),Vector3(.3,.03,.4),Color("f0ede2"))
	o.thing(b,p,yaw(a),[[-1.8,-1.5,.12],[1.8,-1.5,.12],[-1.8,1.5,.12],[1.8,1.5,.12],[-.7,-.4,.45],[0.,-.4,.45],[.7,-.4,.45]])

# A set in the window of a shop: it stands on a table before the wall.
func television(p:Vector2,a:float):
	var b=Batch.new()
	b.tag=Vector2(5.,.05)
	b.box(Vector3(0,.4,0),Vector3(1.5,.8,.6),Color("7a5b3c"))
	b.box(Vector3(-.25,1.12,0),Vector3(.9,.64,.4),Color("26282b"))
	b.box(Vector3(-.25,1.12,.21),Vector3(.8,.54,.02),Color("9fc3dc"))
	b.box(Vector3(-.38,1.06,.225),Vector3(.2,.34,.01),Color("4a5563"))
	b.box(Vector3(-.38,1.28,.225),Vector3(.13,.13,.01),Color("d9b08c"))
	b.box(Vector3(.05,1.18,.225),Vector3(.22,.16,.01),Color("b8463a"))
	b.box(Vector3(.52,.98,0),Vector3(.4,.36,.34),Color("5c4634"))
	b.box(Vector3(.52,.98,.18),Vector3(.3,.2,.02),Color("d8c89a"))
	o.thing(b,p,yaw(a),[[-.45,0.,.36],[.1,0.,.36],[.55,0.,.36]])
	var q=p+Vector2(-.25,.35).rotated(yaw(a))
	glows.append([[Vector3(q.x,L.y(q)+1.12,q.y),.85,Color(.36,.5,.72)*.5,.05],[q+Vector2(0.,1.2).rotated(yaw(a)),4.2,Color(.34,.46,.7)*.6]])

func booth(p:Vector2,a:float,dead:=false):
	var b=Batch.new()
	b.tag=Vector2(5.,.05 if not dead else .4)
	var blue=Color("2f5a78")
	b.box(Vector3(0,.05,0),Vector3(1.,.1,1.),Color("9a978e"))
	b.box(Vector3(0,2.3,0),Vector3(1.04,.24,1.04),blue)
	for x in [-.46,.46]:for z in [-.46,.46]:b.box(Vector3(x,1.15,z),Vector3(.08,2.2,.08),blue)
	b.box(Vector3(0,1.15,-.46),Vector3(.9,2.1,.03),blue*.8)
	for x in [-.46,.46]:b.box(Vector3(x,.45,0),Vector3(.03,.8,.86),blue*.9)
	b.box(Vector3(0,1.35,-.36),Vector3(.36,.52,.16),Color("33373a"))
	b.box(Vector3(.0,1.42,-.27),Vector3(.2,.22,.02),Color("b9bcb6"))
	if dead:
		b.box(Vector3(-.22,.86,-.26),Vector3(.05,.2,.06),Color("1c1d1f"))
		b.box(Vector3(-.2,1.1,-.27),Vector3(.02,.34,.02),Color("1c1d1f"))
	else:b.box(Vector3(-.24,1.4,-.28),Vector3(.06,.3,.08),Color("1c1d1f"))
	o.thing(b,p,yaw(a),[[0.,-.4,.2],[-.44,-.1,.12],[.44,-.1,.12],[-.44,.4,.1],[.44,.4,.1]])
	if not dead:glows.append([[Vector3(p.x,L.y(p)+2.1,p.y),.9,Color(.7,.85,.9)*.4,.1],[p,3.4,Color(.7,.82,.86)*.5]])

func cases(p:Vector2,n:int,salt:int):
	var b=Batch.new()
	b.tag=Vector2(5.,.15)
	var discs=[]
	for i in n:
		var r=func(k):return L.hash2(salt,i*7+k,911)
		var at=Vector2(r.call(0)*2.-1.,r.call(1)*2.-1.)*(.5+.32*n)
		var turn=Basis(Vector3.UP,r.call(2)*TAU)
		var col=Color(["7a4a33","3c5068","5d6b45","8a3f3a","4b4a48","a08250"][int(r.call(3)*6.)])
		var flat=r.call(4)<.4
		var s=Vector3(.62,.2,.44) if flat else Vector3(.62,.44,.2)
		b.box(Vector3(at.x,s.y*.5,at.y),s,col,turn)
		b.box(Vector3(at.x,s.y+.03,at.y),Vector3(.18,.05,.05),col.darkened(.4),turn)
		if i%2==0:discs.append([at.x,at.y,.3])
	o.thing(b,p,yaw(0.),discs)

# A man on the ground becomes no obstacle, blood is under him.
func fallen(a:Dictionary,gore:=.75):
	a.way=[]
	a.rest="down"
	a.go="down"
	a.erase("y")
	a.gore=gore

# Everybody runs from there, each by the way that leads away from it.
func scatter(from:Vector2,but:Array):
	var out=[v(-54,-5.4),v(54,-5.4),v(50,5.6),v(-52,5.6),place.off(42.,-5.4),place.off(42.,5.4)]
	var i=0
	for q in c.all:
		if but.any(func(z):return is_same(z,q)):continue
		var away=(q.p-from).normalized()
		var best=out[0]
		var rate=func(e):return (e-q.p).normalized().dot(away)-.004*e.distance_to(q.p)
		for e in out:if rate.call(e)>rate.call(best):best=e
		q.way=[]
		q.erase("face")
		q.erase("y")
		q.erase("then")
		q.wait_=.08*(i%7)+q.p.distance_to(from)*.05
		q.rest="look"
		if place.own(q.p).y<-8.5:q.way.append(clear_of(v(place.own(q.p).x+(1.6 if place.own(q.p).x>place.own(from).x else -1.6),-6.4)))
		q.way.append(best)
		q.go="flee" if i%3==0 else "run"
		q.pace=3.7+.25*(i%4)
		q["then"]=func(z):z.gone=true
		i+=1

# The police come, and it is over quickly.
func shots(ill:Dictionary,from:Vector2,secs:float):
	var cop=who.cop
	cop.way=[clear_of(from)]
	cop.go="run"
	cop.pace=4.4
	cop.rest="halt"
	cop.erase("face")
	cop["then"]=func(z):z.face=ill.p
	o.later(secs,func():
		cop.p=cop.p if cop.p.distance_to(from)<9. else from
		cop.way=[]
		cop.face=ill.p
		g.fx.play_sound("shot_revolver",.7)
		o.later(.55,func():
			g.fx.play_sound("shot_revolver",.7)
			fallen(ill,.9)))

# --- 1 -----------------------------------------------------------------------------------------

func day_1()->Array:
	surge.round_=1.
	start=o.room_for(v(12.5,-6.4))
	face=Vector2.LEFT.rotated(place.turn)
	who.a=seat(a_look,0,2,"sitlook")
	for q in [[0,1,1,"sit"],[5,1,3,"sitlook"],[2,2,0,"sit"],[6,3,1,"sit"],[8,3,3,"sitlook"]]:seat(q[0],q[1],q[2],q[3])
	who.waiter=stand(9,place.on_lot(-.6,1.6),"stand",.6)
	speaks(who.waiter,Tale.say("once.waiter"),"once.1.waiter")
	var tv=o.room_for(v(7.5,-7.6),.8)
	television(tv,0.)
	var see=tv+Vector2(-.25,1.7).rotated(place.turn)
	var shop=facing(9,tv+Vector2(2.1,.5).rotated(place.turn),see)
	for q in [[7,-1.5,1.6,"stand"],[1,1.2,1.9,"look"]]:facing(q[0],tv+Vector2(q[1],q[2]).rotated(place.turn),tv,q[3])
	who.cop=stand(10,v(-14.5,-6.3),"stand",PI*.9)
	speaks(who.cop,Tale.say("once.officer"),"once.1.officer")
	stand(0,v(-17.4,-7.),"phone",PI)
	patrol(3,[v(26,-6.1),v(-38,-6.1)])
	patrol(0,[v(-24,-5.7),v(40,-5.9)],"hurry",1.9)
	patrol(4,[v(21,5.9),v(-38,5.9)],"phonewalk",1.2)
	patrol(5,[v(29,6.3),v(-36,6.2)],"walk",1.35)
	patrol(1,[v(-32,5.6),v(32,5.9)])
	patrol(2,[v(-9,-5.5),v(34,-6.3)],"walk",1.4)
	var kid=facing(16,v(3.4,5.8),v(3.4,0.),"stand")
	speaks(kid,Tale.say("once.child"),"once.1.child")
	facing(8,kid.p+Vector2(.9,.1).rotated(place.turn),kid.p,"talk")
	for q in [["w",24.,"sedan",1],["w",11.,"pickup",4],["w",-22.,"sedan",2],["e",-30.,"sedan",3],["e",-12.,"city",0],["e",26.,"sedan",6],["n",26.,"sedan",8],["s",4.,"van",0],["w",49.,"sedan",9]]:drives(q[0],q[1],q[2],q[3])
	var chair=place.on_lot(TABLES[0].x,TABLES[0].y)
	return [
		{"goal":goal(1,0),"at":chair,"reach":2.6,"use":[Tale.say("once.sit"),o.with().a],"say":[o.with().a,o.words("once.1.sit")],
			"end":func():
				who.a.face=g.walker.hero.p
				o.later(9.,func():
					var m=drives("e",-minf(west,44.),"med",0,12.)
					m.flash=true
					m.once=true)},
		{"goal":goal(1,1),"at":see,"near":2.6,"say":[Tale.say("once.tv"),o.words("once.1.tv")]},
		{"goal":goal(1,5),"at":shop.p,"use":[Tale.say("once.talk"),Tale.say("once.shop")],"say":[Tale.say("once.shop"),o.words("once.1.shop")]},
		{"goal":goal(1,6),"at":chair,"reach":2.6,"use":[Tale.say("once.talk"),o.with().a],"say":[o.with().a,o.words("once.1.a")]},
		home(1,2),
		{"cut":evening,"head":Tale.say("once.same")},
		{"goal":goal(1,3),"at":who_at_square(),"near":7.5,"end":func():o.talk(Tale.say("once.waiter"),o.words("once.1.ill"))},
		{"goal":goal(1,3),"at":who_at_square(),"secs":3.4,"end":attack},
		{"goal":"","secs":2.6},
		{"ask":question(1),"secs":9.,"else":2,"chosen":first_choice},
		{"goal":"","secs":7.},
		home(1,4)]

func who_at_square()->Vector2:return place.on_lot(TABLES[0].x-.4,TABLES[0].y+2.6)

func evening():
	c.clear()
	who={}
	o.spots=[]
	sky(9.,20.25,.45)
	surge.round_=6.
	for q in [[a_look,0,0,"sit"],[5,1,1,"sitlook"],[2,1,3,"sit"],[8,3,0,"sitlook"],[3,3,2,"sit"]]:
		var z=seat(q[0],q[1],q[2],q[3])
		if q[0]==a_look:who.a=z
	who.waiter=stand(9,place.on_lot(-.4,3.4),"stand",.6)
	who.cop=stand(10,v(-16.5,-5.6),"stand",PI*.4)
	stand(4,v(-19.,-6.2),"phone",PI)
	patrol(3,[v(17,-6.1),v(-36,-6.)])
	patrol(6,[v(14,5.9),v(-34,5.9)],"walk",1.1)
	patrol(5,[v(6,6.2),v(32,6.2)])
	for k in t.cars.slice(4):k.node.queue_free()
	t.cars=t.cars.slice(0,4)
	# A string of bulbs over the tables, and what falls out of the shops.
	var from=place.on_lot(-1.5,-1.)
	var to=place.on_lot(6.,5.)
	for k in 9:
		var p=from.lerp(to,k/8.)
		glows.append([[Vector3(p.x,L.y(p)+2.9-.35*sin(PI*k/8.),p.y),.5,Color(1.,.74,.4),.24]])
	for p in [from.lerp(to,.3),from.lerp(to,.75)]:glows.append([[Vector3(p.x,L.y(p)+3.,p.y),.05,Color.BLACK,.1],[p,6.6,Color(1.,.7,.38)*.62]])
	who.ill=stand(2,v(-13.5,-7.2),"stand",0.,{"gore":.12,"who":205,"go":"sick","pace":.95})
	o.talk(Tale.say("once.on_air"),o.words("once.1.evening"))

func attack():
	var ill=who.ill
	var prey=who.waiter
	ill.go="chase"
	ill.pace=4.2
	ill.way=[prey.p+Vector2(-.5,.25)]
	ill["then"]=func(z):
		fallen(prey)
		prey.p+=Vector2(.25,.35)
		z.rest="feed"
		z.gore=.4
		z.face=prey.p
	# From wherever he has got to, he is there in two seconds.
	if ill.p.distance_to(prey.p)>8.:ill.p=clear_of(prey.p+(ill.p-prey.p).normalized()*8.)
	o.sounds.growl("rasp_see0",.6)
	o.later(1.4,func():
		o.sounds.cry()
		scatter(prey.p,[ill,prey,who.cop]))

func first_choice(i:int):
	var ill=who.ill
	var from=ill.p+(who.cop.p-ill.p).normalized()*5.
	match i:
		0:
			o.later(.1,func():
				g.walker.stumble(1.1)
				ill.rest="look"
				ill.face=g.walker.hero.p)
			g.fx.play_sound("blow_fist",.5)
			who.waiter.gore=.5
			shots(ill,from,2.6)
			o.later(5.,func():who.waiter.rest="cower")
		1:shots(ill,from,1.9)
		2:shots(ill,from,4.4)
	o.later(3.,func():
		var m=drives("e",-minf(west,40.),"police",0,12.)
		m.flash=true
		m.once=true
		m.stop=west-9.)
	o.later(4.6,func():tell_did(1,i))

# --- 12 ----------------------------------------------------------------------------------------

func day_2()->Array:
	surge.round_=1.
	start=o.room_for(o.before("mine"))
	# Closed towards the west.
	for y in [-3.2,3.3]:bags(v(-13.5,y),PI*.5)
	barrier(v(-13.4,-.5),PI*.5)
	barrier(v(-13.2,1.3),PI*.5+.12)
	parked("e",-20.,"truck",0,1.,.3)
	parked("w",-26.,"police",0,-1.,-.3).flash=true
	for q in [[-15.8,.2,"guard",1.6],[-15.4,-2.6,"guard",1.4],[-14.2,-6.6,"guard",2.2],[-14.,6.4,"guard",1.6]]:stand(11,v(q[0],q[1]),q[2],q[3])
	who.guard=facing(11,v(-11.9,.8),v(0,0),"halt")
	who.cop=stand(10,v(-10.4,-4.6),"tell",2.2)
	patrol(11,[v(-9.,5.2),v(16.,5.2)],"guardwalk",1.05)
	# The tent on the pavement before the square, and who waits there.
	var mid=o.room_for(v(6.5,-8.4),2.1)
	tent(mid,0.)
	var line=func(k:float)->Vector2:return mid+Vector2(2.6+k*1.1,1.7+.16*sin(k*2.)).rotated(place.turn)
	who.nurse=facing(12,mid+Vector2(1.,.7).rotated(place.turn),line.call(0.),"tell")
	speaks(who.nurse,Tale.say("once.nurse"),"once.2.queue")
	facing(12,mid+Vector2(-1.2,.5).rotated(place.turn),mid,"cup")
	who.mother=facing(3,line.call(0.),who.nurse.p,"wait")
	who.kid=facing(16,line.call(.55),who.nurse.p,"stand")
	var mine=line.call(1.6)
	var kinds=[7,13,1,8,6,14,0]
	for i in kinds.size():facing(kinds[i],line.call(2.7+i),line.call(1.6+i),["wait","look","stand","phone","stand","wait"][i%6])
	for q in [[-6.,"sedan",1],[.2,"van",0],[6.2,"sedan",3],[12.4,"pickup",4],[19.,"sedan",6],[25.,"sedan",2]]:parked("w",q[0],q[1],q[2],0.,0.,true)
	speaks(facing(4,v(-7.6,-4.3),v(-14,-4.),"tell"),Tale.say("once.man"),"once.2.driver")
	stand(5,v(3.4,.2),"look",-PI*.5)
	stand(9,v(15.4,-4.2),"wait",-PI*.5)
	who.a=stand(a_look,v(1.6,5.8),"wait",0.)
	patrol(15,[v(28,6.1),v(6,6.3)],"carry",1.25)
	patrol(13,[v(-6,6.8),v(24,6.6)],"carry",1.15)
	in_street("",mid+Vector2(0.,-.4).rotated(place.turn),"once.2.tent")
	return [
		{"goal":goal(2,0),"at":v(-9.6,.9),"near":7.,"end":func():o.air("gates","once.loud")},
		{"goal":goal(2,1),"at":who.guard.p,"reach":2.2,"use":[Tale.say("once.talk"),Tale.say("once.soldier")],"say":[Tale.say("once.soldier"),o.words("once.2.gate")],"end":func():
			o.tape={}
			o.line={}},
		{"goal":goal(2,4),"at":who.a.p,"use":[Tale.say("once.talk"),o.with().a],"say":[o.with().a,o.words("once.2.a")]},
		{"goal":goal(2,2),"at":mine,"use":[Tale.say("once.wait"),Tale.say("once.nurse")],"say":[Tale.say("once.mother"),o.words("once.2.mother")],"end":func():
			who.check=facing(11,mine+Vector2(.3,3.2).rotated(place.turn),mine,"guard")},
		{"goal":"","secs":6.4},
		{"ask":question(2),"secs":11.,"else":1,"chosen":second_choice},
		{"goal":"","secs":6.},
		home(2,3)]

func second_choice(i:int):
	tell_did(2,i)
	match i:
		0:
			for q in [who.mother,who.kid,who.check]:
				q.erase("face")
				q.way=[clear_of(v(2.,-5.2)),clear_of(v(-9.,-5.)),clear_of(v(-17.,-4.6))]
				q.go="walk" if not is_same(q,who.check) else "guardwalk"
				q.pace=1.35
				q["then"]=func(z):z.gone=true
			who.check.wait_=.8
		1:
			for q in [who.mother,who.kid]:
				q.erase("face")
				q.way=[clear_of(v(6.,-5.)),clear_of(v(18,-5.4)),clear_of(v(44.,-6.))]
				q.pace=1.3
				q["then"]=func(z):z.gone=true
		2:
			who.check.face=g.walker.hero.p
			who.check.rest="halt"
			for q in [who.mother,who.kid]:
				q.erase("face")
				q.way=[clear_of(v(8.,5.8)),clear_of(place.off(9.,5.6)),place.off(38.,5.6)]
				q.go="hurry" if is_same(q,who.mother) else "walk"
				q.pace=1.9
				q["then"]=func(z):z.gone=true

# --- 19 ----------------------------------------------------------------------------------------

func day_3()->Array:
	surge.round_=1.
	start=o.room_for(o.before("mine"))
	var box=o.room_for(v(-11.5,-7.2),.8)
	booth(box,0.)
	who.booth=box
	var line=func(k:float)->Vector2:return box+Vector2(.4+k*1.1,1.5+.14*sin(k*2.3)).rotated(place.turn)
	who.caller=facing(6,box+Vector2(0.,.3).rotated(place.turn),box+Vector2(0.,-1.).rotated(place.turn),"phone")
	who.line=[]
	for q in [[0,1.],[14,2.],[8,3.],[4,4.]]:who.line.append(facing(q[0],line.call(q[1]),line.call(q[1]-1.),["wait","look","stand","wait"][int(q[1])%4]))
	var mine=line.call(5.2)
	who.a=facing(a_look,line.call(6.3),mine,"wait")
	who.clerk=facing(0,box+Vector2(-1.2,.6).rotated(place.turn),line.call(2.),"stand")
	who.b=stand(b_look,v(5.,6.),"phone",0.)
	who.cop=stand(10,v(-19.,-5.6),"stand",PI*.5)
	speaks(who.cop,Tale.say("once.officer"),"once.3.officer")
	var tv=o.room_for(v(7.5,-7.6),.8)
	television(tv,0.)
	# What is left of the shops is carried home.
	who.shop=facing(7,v(13.,-6.7),v(10,-3),"tell")
	cases(o.room_for(v(14.6,-7.4),1.),3,31)
	for q in [[13,26.,-6.],[15,-30.,-6.2],[14,30.,5.9],[13,-26.,6.3]]:patrol(q[0],[v(q[1],q[2]),v(-q[1],q[2])],"carry",1.25)
	patrol(5,[v(20,6.4),v(-30,5.7)],"hurry",1.9)
	for q in [["w",30.,"sedan",1],["e",-26.,"pickup",4],["n",22.,"sedan",8]]:drives(q[0],q[1],q[2],q[3],8.5)
	parked("e",16.,"sedan",3,1.5,.12)
	parked("e",30.,"van",4,1.5,-.1)
	return [
		{"goal":goal(3,3),"at":tv+Vector2(-.25,1.7).rotated(place.turn),"near":2.6,"say":[Tale.say("once.tv"),o.words("once.3.tv")]},
		{"goal":goal(3,4),"at":who.shop.p,"use":[Tale.say("once.talk"),Tale.say("once.shop")],"say":[Tale.say("once.shop"),o.words("once.3.carry")]},
		{"goal":goal(3,5),"at":who.b.p,"use":[Tale.say("once.talk"),o.with().b],"say":[o.with().b,o.words("once.3.b")]},
		{"goal":goal(3,0),"at":mine,"near":6.},
		{"goal":goal(3,1),"at":mine,"use":[Tale.say("once.wait"),Tale.say("once.phone")]},
		{"cut":func():
			sky(11.,18.55,.6)
			for q in who.line+[who.caller]:q.gone=true
			who.a.p=line.call(1.2)
			who.a.face=box
			ready(o.room_for(line.call(.1)))
			o.talk(o.with().a,o.words("once.3.a")),"head":"18.33"},
		{"goal":"","secs":6.},
		{"ask":question(3),"secs":11.,"else":1,"chosen":third_choice},
		{"goal":"","secs":9.5},
		{"goal":"","secs":4.,"go":func():
			o.sounds.want.line=0.
			o.talk("",o.words("once.3.dead"))
			for q in c.all:
				if q.get("gone",false):continue
				if q.clip in ["phone","phonewalk"]:q.rest="look"
				if q.go=="phonewalk":q.go="walk"},
		home(3,2)]

# Puts him somewhere while it is dark.
func ready(p:Vector2):
	g.walker.extra=[]
	g.walker.start(g,p)
	g.view_on_foot(0.,true)

func third_choice(i:int):
	o.sounds.want.line=.7
	tell_did(3,i)
	if i==1:
		who.a.erase("face")
		who.a.way=[who.booth+Vector2(.1,.5).rotated(place.turn)]
		who.a.go="walk"
		who.a.rest="phone"
	else:g.walker.face((who.booth-g.walker.hero.p).normalized())

# --- 28 ----------------------------------------------------------------------------------------

func day_4()->Array:
	surge.round_=1.
	start=o.room_for(o.before("mine"))
	who.bus=parked("w",-7.6,"city",0,-1.3,0.,true)
	who.bus.runs=true
	who.second=drives("w",35.,"city",0,5.)
	who.second.stop=east-7.5
	who.second.off=-1.1
	who.second.runs=true
	parked("e",-2.,"truck",0,.9)
	parked("e",40.,"sedan",3,1.7,.5)
	parked("e",30.,"van",4,1.3,-.35)
	bags(v(-17.5,2.8),PI*.5)
	# At the front door of the first bus.
	var door=v(-3.4,-5.4)
	for q in [[-1.6,-4.7,"halt",1.7],[-14.6,-6.4,"guard",1.2],[-9.4,1.6,"guard",1.5],[4.8,3.7,"halt",1.2]]:stand(11,v(q[0],q[1]),q[2],q[3])
	who.gate=facing(11,v(1.4,-7.7),v(6,-6),"tell")
	speaks(who.gate,Tale.say("once.soldier"),"once.4.gate")
	stand(10,v(3.2,-5.1),"wave",PI*.45)
	speaks(facing(12,v(-10.6,-6.8),v(-6,-8),"tell"),Tale.say("once.nurse"),"once.4.nurse")
	var wait=[[13,-3.,-8.6],[14,-5.1,-8.3],[6,-6.4,-9.1],[1,-8.,-7.8],[15,-9.,-8.6],[8,-5.8,-10.6],[0,-7.6,-10.4],[7,2.6,-8.7]]
	for k in wait.size():
		var q=wait[k]
		var z=stand(q[0],v(q[1],q[2]),"look" if q[0] in c.BAGS else ["wait","look","stand","talk"][k%4],PI*.9+.5*sin(k*2.))
		if k<4:
			o.later(8.+k*5.,func():
				z.go="carry" if z.look in c.BAGS else "walk"
				z.pace=1.15
				z.way=[clear_of(v(-3.4,-6.6)),door]
				z["then"]=func(y):y.gone=true)
	who.kid=facing(16,v(-1.9,-7.4),door,"stand")
	speaks(who.kid,Tale.say("once.child"),"once.4.child")
	who.a=facing(a_look,v(7.4,-7.6),v(0,-6),"wait")
	var old=stand(6,o.before("next"),"wait",0.)
	var kinds=[13,14,3,15,2,16,14,13,8,4,15,5,14,13,16,15]
	for i in kinds.size():
		var row_=i%4
		var x=10.+i*1.9+.7*sin(i*3.)
		var y=[-6.9,-5.6,-6.3,-4.9][row_]
		var bag=kinds[i] in c.BAGS
		var goes=stroller(kinds[i],[v(minf(x,46.),y),v(6.+.5*row_,y),v(-1.2-1.3*row_-1.1*floorf(i/4.),-8.4-.5*row_)],"carry" if bag else ("hurry" if i%5==1 else "walk"),(1.35 if bag else 1.5)+.12*(i%3))
		goes.rest="look"
	cases(o.room_for(v(-11.,-9.6),1.2),5,77)
	var step_in=o.room_for(v(-2.6,-6.3))
	return [
		{"goal":goal(4,3),"at":old.p,"use":[Tale.say("once.talk"),Tale.say("once.old")],"say":[Tale.say("once.old"),o.words("once.4.old")]},
		{"goal":goal(4,0),"at":v(0.,-6.),"near":13.,"end":func():o.air("official","once.loud")},
		{"goal":goal(4,4),"at":who.a.p,"use":[Tale.say("once.talk"),o.with().a],"say":[o.with().a,o.words("once.4.a")]},
		{"goal":goal(4,1),"at":step_in,"use":[Tale.say("once.wait"),Tale.say("once.soldier")],"end":func():
			o.tape={}
			o.line={}
			who.kid.face=g.walker.hero.p
			o.talk(Tale.say("once.child"),o.words("once.4.child"))},
		{"goal":"","secs":4.6},
		{"ask":question(4),"secs":10.,"else":2,"chosen":fourth_choice},
		{"goal":"","secs":6.5},
		{"cut":night_of_the_buses,"head":Tale.say("once.4.back")},
		{"goal":"","secs":2.5,"end":func():o.air("list")},
		home(4,2)]

func fourth_choice(i:int):
	match i:
		0:g.walker.hide()
		1:
			who.kid.erase("face")
			who.kid.way=[v(-3.4,-5.2)]
			who.kid["then"]=func(z):z.gone=true
	g.fx.play_sound("door_slide",.4,.8)
	o.later(1.2,func():
		who.bus.parked=false
		who.bus.top=6.
		who.bus.v=.1
		who.bus.once=true)
	o.later(1.8,func():tell_did(4,i))

# The square when the last bus has gone.
func night_of_the_buses():
	c.clear()
	t.clear()
	roads()
	o.spots=[]
	who={}
	g.walker.show()
	sky(13.,21.4,.7)
	for q in [[-3.,-8.2,5,3],[2.4,-7.2,4,9],[-8.6,-7.,6,14],[7.4,-6.2,3,21]]:cases(o.room_for(v(q[0],q[1]),1.),q[2],q[3])
	parked("e",40.,"sedan",3,1.7,.5)
	parked("e",30.,"van",4,1.3,-.35)
	bags(v(-17.5,2.8),PI*.5)
	stand(6,v(-6.,-9.),"wait",.4)
	facing(14,v(3.6,-8.6),v(-20,-3.),"look")
	patrol(4,[v(26,5.9),v(-30,6.)],"walk",1.1)
	ready(o.room_for(v(-14.,-5.9)))

# --- 46 ----------------------------------------------------------------------------------------

func wreckage():
	parked("w",14.,"bus",0,1.2,-.1)
	parked("e",40.,"sedan",3,1.6,.5)
	parked("e",-8.,"van",4,1.2,-.35)
	parked("w",27.,"pickup",2,.5,.3)
	parked("w",-19.,"sedan",6,-.6,.35)
	bags(v(-17.5,-3.2),PI*.5)
	barrier(v(-14.6,2.2),1.1)
	cases(o.room_for(v(-3.,-8.2),1.),5,3)

func snow():
	for k in g.climate.depth.size():
		g.climate.depth[k]=maxf(g.climate.depth[k],7.)
		g.climate.crown[k]=.5

func day_5()->Array:
	roads()
	snow()
	wreckage()
	var door=o.before("mine")
	start=o.room_for(door+o.state.homes.mine.n*.8)
	var far=o.before("next")
	var by_bus=o.room_for(v(14.,-5.2))
	return [
		{"goal":goal(5,0),"at":door,"use":[Tale.say("once.radio"),Tale.say("once.radio.sub")],"end":func():
			o.air("plant")
			# The lights go when he says so, one block after another, his own last.
			var now=surge.now.t
			for k in 6:surge.now.runs[k]=[[0.,now+18.4+1.1*posmod(k*2+1,5)]]
			surge.now.runs[surge.circuit(place.o)]=[[0.,now+24.2]]},
		{"goal":goal(5,0),"until":func():return o.tape.is_empty() and o.beat_time>22.},
		{"goal":"","secs":3.5,"end":func():g.lights.torch=true},
		{"goal":goal(5,1),"at":far,"near":2.4,"say":["",o.words("once.5.note")]},
		{"goal":"","secs":4.,"end":func():
			# Shapes that cross the street far off, and do not look round.
			for q in [[1.5,212,2],[-1.,341,4]]:
				var z=stroller(q[2],[place.off(17.+q[0],-4.6),place.off(19.+q[0],6.),place.off(40.,6.4)],"sick",.55,{"gore":.6,"who":q[1]})
				z["then"]=func(y):y.gone=true
			o.sounds.growl("deep_calm0",.16)},
		{"goal":goal(5,3),"at":by_bus,"use":[Tale.say("once.look"),Tale.say("once.bus")],"say":["",o.words("once.5.bus")]},
		{"goal":"","secs":3.5,"end":func():
			o.sounds.growl("scream0",.28,.9)
			pursued()},
		{"goal":goal(5,2),"at":door,"near":3.2,"end":func():come(door)},
		{"goal":"","secs":2.4},
		{"ask":question(5),"secs":8.,"else":2,"chosen":fifth_choice},
		{"goal":"","secs":9.}]

func pursued():
	var s=place.side
	who.a=stroller(a_look,[place.off(30.,1.)],"run",4.1)
	who.dead=[]
	for q in [[2,34.,-.6,305],[4,36.,1.6,411],[0,37.5,.2,217]]:
		var z=stroller(q[0],[place.off(q[1],q[2])],"chase",3.7,{"gore":.6,"who":q[3]})
		who.dead.append(z)
	for z in [who.a]+who.dead:z.held=true

func come(door:Vector2):
	# From the dark end of the street, however far that is, she is here in about four seconds.
	var from=(place.o-door).normalized()
	var way=v(signf(place.own(door).x)*2.,0.)
	var dir=(way-door).normalized()
	who.a.p=clear_of(door+dir*15.)
	who.a.held=false
	who.a.way=[clear_of(door+dir*2.4)]
	for i in 3:
		var z=who.dead[i]
		z.held=false
		z.p=clear_of(door+dir*(20.+i*1.6)+dir.orthogonal()*(i-1)*1.2)
		z.way=[clear_of(door+dir*(4.4+i*.8)+dir.orthogonal()*(i-1)*.9)]
	o.sounds.growl("rasp_hunt0",.5)

func fifth_choice(i:int):
	var door=o.before("mine")
	var away=(place.o-door).normalized()
	match i:
		0:
			g.fx.play_sound("door_open0",.6)
			who.a.way=[door]
			who.a["then"]=func(z):z.gone=true
			o.later(1.5,func():
				g.walker.hide()
				g.fx.play_sound("door_slam",.8))
			hunt(door,1.2)
			for k in 3:o.later(3.+k*1.3,func():g.fx.play_sound("pound",.5))
		1:
			g.fx.play_sound("land_metal",.9)
			o.later(.4,func():g.fx.play_sound("land_metal",.6,1.3))
			who.a.way=[clear_of(door+away.orthogonal()*9.),clear_of(door+away.orthogonal()*30.)]
			who.a["then"]=func(z):z.gone=true
			for q in who.dead:q.wait_=.7
			o.later(1.7,func():
				g.walker.hide()
				g.fx.play_sound("door_slam",.8))
			hunt(door,1.4)
		2:
			g.fx.play_sound("door_slam",.7)
			g.walker.hide()
			who.a.way=[door]
			who.a.rest="look"
			for k in 3:o.later(1.4+k*.5,func():g.fx.play_sound("knap",.6,.9))
			o.later(3.4,func():
				who.a.way=[clear_of(door-away.orthogonal()*28.)])
			hunt(door,1.2)
			o.later(4.,func():
				for q in who.dead:q.way=[clear_of(door-away.orthogonal()*30.)])
	o.later(2.2,func():tell_did(5,i))

func hunt(door:Vector2,wait:float):
	for i in 3:
		var z=who.dead[i]
		o.later(wait+i*.2,func():
			z.rest="look"
			z.way=[clear_of(door+Vector2(.5*(i-1),.3))])

# --- 47 ----------------------------------------------------------------------------------------

func day_6()->Array:
	g.walker.show()
	roads()
	snow()
	current(false)
	wreckage()
	start=o.room_for(o.before("mine"))
	var mid=o.room_for(v(6.5,-8.4),2.1)
	tent(mid,0.,true)
	var box=o.room_for(v(-11.5,-7.2),.8)
	booth(box,0.,true)
	cases(o.room_for(v(-7.4,-7.6),1.),4,14)
	in_street("",place.on_lot(TABLES[0].x,TABLES[0].y),"once.6.cafe")
	in_street("",mid+Vector2(0.,-.4).rotated(place.turn),"once.6.tent")
	in_street("",box+Vector2(0.,.5).rotated(place.turn),"once.6.booth",Tale.say("once.look"),Tale.say("once.phone"))
	in_street("",o.room_for(v(-7.4,-7.6),1.),"once.6.bus")
	var out=signf(place.own(o.before("mine")).x)
	return [
		{"goal":goal(6,0),"at":at_square(),"near":6.},
		{"goal":goal(6,0),"until":func():return o.beat_time>18. or o.spots.filter(func(s):return s.get("seen",false)).size()>=2 and o.quiet()},
		{"goal":goal(6,1),"at":o.before("mine"),"use":[Tale.say("once.radio"),Tale.say("once.radio.sub")],"end":func():o.air("last")},
		{"goal":"","until":func():return o.tape.is_empty()},
		{"goal":"","secs":2.},
		{"ask":question(6),"secs":16.,"else":0,"chosen":func(i):
			tell_did(6,i)
			g.fx.play_sound(["rustle","door_handle","door_open1"][i],.5)},
		{"goal":goal(6,2),"at":v(out*52.,0.),"near":9.}]

# --- Seven years after ---------------------------------------------------------------------------

func day_7()->Array:
	g.walker.show()
	current(false)
	var door=o.before("mine")
	var out=signf(place.own(door).x)
	start=o.room_for(v(out*44.,-5.6))
	face=Vector2(-out,0.).rotated(place.turn)
	# They are still there, and see nobody.
	for q in [[2,-24.,3.,31],[7,-30.,-5.,77],[3,-12.,6.,140]]:
		stroller(q[0],[v(q[1],q[2]),v(q[1]-9.,q[2]*.5),v(q[1]-22.,q[2])],"sick",.45,{"gore":.8,"who":q[3]})
	var i=o.state.choices[5] if o.state.choices.size()>5 else 0
	return [
		{"goal":goal(7,0),"at":door,"use":[Tale.say("once.look"),Tale.say("once.home")]},
		{"goal":"","secs":4.,"go":func():o.talk("",[o.words("once.7.did")[i][0]])},
		{"goal":"","secs":9.,"go":func():o.talk("",o.words("once.7.say"))}]
