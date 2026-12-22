extends Node3D
# Fishing with a rod. What bites follows from the water, the season and the hour. Cast,
# wait for the float to go under, strike, then give and take line until it tires.
const L=preload("res://world/land.gd")
const Items=preload("res://life/items.gd")
const Batch=preload("res://world/batch.gd")
# kg: least and most. season: summer, autumn, winter, spring. hours: dawn, day, dusk, night.
# cold: how much it wants mountain water. pull: how hard it fights for its weight.
const FISH:=[
	{"name":"Alabalık","water":"lake","kg":[.2,1.8],"season":[.5,.9,.6,1.],"hours":[1.,.4,1.,.2],"cold":1.,"pull":1.3},
	{"name":"Sazan","water":"lake","kg":[.6,7.],"season":[1.,.7,.12,.8],"hours":[.8,.4,1.,.9],"cold":-1.,"pull":.9},
	{"name":"Turna","water":"lake","kg":[.8,6.],"season":[.5,1.,.7,.8],"hours":[1.,.8,.7,.1],"cold":0.,"pull":1.1},
	{"name":"Tatlı su kefali","water":"lake","kg":[.15,1.2],"season":[1.,.6,.25,.8],"hours":[.7,1.,.7,.2],"cold":0.,"pull":.8},
	{"name":"Yayın","water":"lake","kg":[2.,16.],"season":[.3,.12,0.,.12],"hours":[.2,0.,.6,1.],"cold":-1.,"pull":.75},
	{"name":"Kızılkanat","water":"pool","kg":[.1,.7],"season":[1.,.6,.1,.8],"hours":[.6,1.,.8,.2],"cold":0.,"pull":.7},
	{"name":"İstavrit","water":"sea","kg":[.08,.3],"season":[.8,1.,.8,.6],"hours":[1.,.7,1.,.5],"cold":0.,"pull":.8},
	{"name":"Lüfer","water":"sea","kg":[.3,2.2],"season":[.2,1.,.3,.15],"hours":[.7,.4,1.,.5],"cold":0.,"pull":1.4},
	{"name":"Levrek","water":"sea","kg":[.4,4.5],"season":[.5,.7,.8,.9],"hours":[1.,.3,.7,1.],"cold":0.,"pull":1.1},
	{"name":"Mezgit","water":"sea","kg":[.12,.7],"season":[.1,.5,1.,.5],"hours":[.7,.9,.7,.6],"cold":0.,"pull":.6},
	{"name":"Kefal","water":"sea","kg":[.3,2.4],"season":[1.,.8,.2,.6],"hours":[.7,1.,.7,.2],"cold":0.,"pull":1.}]
# How fast the hours go while the line is out.
const PACE:=9.
const BAIT:=["worm","fat","small_meat","meat","berries"]

var life
var game
# "", "cast", "wait", "bite", "fight"
var stage:=""
var spot:=Vector2.ZERO
var fish={}
var left:=0.
# 0 slack .. 1 the line breaks; 0 at the shore .. 1 far out; what strength it still has.
var strain:=0.
var out:=0.
var stamina:=0.
var reeling:=false
var surge:=0.
var clock:=0.
var bob:MeshInstance3D
var line:MeshInstance3D
var baited:=""

func setup(to):
	life=to
	game=to.game
	var b=Batch.new()
	b.rod(Vector3(0,-.07,0),Vector3(0,.05,0),.05,Color("e6ddca"),7,.045)
	b.rod(Vector3(0,.05,0),Vector3(0,.13,0),.045,Color("d5402a"),7,.012)
	bob=b.put(self,game.scene.mat,false)
	b=Batch.new()
	b.box(Vector3(0,0,-.5),Vector3(.012,.012,1.),Color("d8d2bf"))
	line=b.put(self,game.scene.mat,false)
	hide()

func warm(aim:Vector3):
	show()
	for m in [bob,line]:
		m.position=aim
		m.scale=Vector3.ONE*.001

func cool():
	hide()
	for m in [bob,line]:m.scale=Vector3.ONE

func clear():
	stage=""
	fish={}
	reeling=false
	hide()

# --- What swims here --------------------------------------------------------------------

static func water_of(p:Vector2)->String:
	if L.salty(p):return "sea"
	return "lake" if L.shore_distance(p)<L.dist(p)+1. else "pool"

static func part_of_day(hour:float)->int:
	return 0 if hour>=4.5 and hour<8.5 else (1 if hour>=8.5 and hour<17. else (2 if hour>=17. and hour<21.5 else 3))

# How likely each kind is: [weight per row of FISH].
static func odds(p:Vector2,time:float)->Array:
	var water=water_of(p)
	var season=fposmod(time,32.)/8.
	var hour=part_of_day(fposmod(time,1.)*24.)
	var cold=smoothstep(215.,275.,L.cold(p))
	var row=[]
	for f in FISH:
		if f.water!=water:
			row.append(0.)
			continue
		# Seasons run into each other.
		var a=f.season[int(season)%4]
		var b=f.season[(int(season)+1)%4]
		var w=lerpf(a,b,smoothstep(.6,1.,fposmod(season,1.)))*f.hours[hour]
		if f.cold!=0.:w*=lerpf(.06,1.,cold if f.cold>0. else 1.-cold)
		row.append(w)
	return row

# How much moves at all, about 0..1.
func lively(p:Vector2)->float:
	var sum=0.
	for w in odds(p,life.time):sum+=w
	return minf(1.,sum*.45)*(1.25 if game.weather.rain>.1 and game.weather.rain<.7 else 1.)*(1.-.6*game.climate.severe)

func one(p:Vector2)->Dictionary:
	var row=odds(p,life.time)
	var sum=0.
	for w in row:sum+=w
	if sum<=0.:return {}
	var roll=life.dice.randf()*sum
	for k in row.size():
		roll-=row[k]
		if roll<0.:
			var f=FISH[k]
			# Most are small.
			return {"k":k,"size":snappedf(lerpf(f.kg[0],f.kg[1],pow(life.dice.randf(),2.6)),.01)}
	return {}

static func item_of(f:Dictionary)->Dictionary:
	return Items.make("fish",1,{"size":f.size,"name":FISH[f.k].name})

func bait()->String:
	for id in BAIT:
		if life.has(id):return id
	return ""

# --- Casting to landing -----------------------------------------------------------------

func cast():
	if not life.has("rod"):return
	if bait()=="":
		life.say("Yem yok. YAP: solucan ara")
		return
	var p=life.here()
	var water=life.water_at_hand(p)
	if water=="ice":
		if life.works.power("axe")<=0.:
			life.say("Buzu kırmak için balta gerek")
			return
		game.fx.play_sound("knap",.6,.7)
	var way=-L.shore_normal(p)
	spot=p+way*(1.4 if water=="ice" else 1.)
	if water!="ice":
		for k in 12:
			if L.drive_dist(spot+way*.5)<-.2 or k<3:spot+=way*.5
	if L.drive_dist(spot)>-.1:
		life.say("Su çok sığ, kıyı boyunca biraz yürü")
		return
	life.stop()
	game.walker.face(way)
	stage="cast"
	left=.9
	reeling=false
	fish={}
	show()
	game.fx.play_sound("reel",.4)
	life.hunt.arm=""

func stop(text:=""):
	if stage=="":return
	clear()
	if text!="":life.say(text,5.)

# The button: strike when it bites, wind in while it is held.
func press():
	match stage:
		"wait":
			stop("Oltayı topladın")
		"bite":
			stage="fight"
			strain=.42
			out=clampf(.45+.08*fish.size,.45,1.)
			stamina=clampf(.35+.11*fish.size*FISH[fish.k].pull,.4,2.6)
			surge=0.
			reeling=true
			game.fx.play_sound("reel",.4,1.2)
		"fight":reeling=true

func release():
	reeling=false

# Seconds until something bites, in game time at this pace.
func patience()->float:
	var often=lively(spot)*({"worm":1.,"fat":.7,"small_meat":.8,"meat":.75,"berries":.45}.get(bait(),.5))
	return life.skills.ease("fish")*-log(maxf(.02,1.-life.dice.randf()*.96))*life.HOUR*.42/maxf(.05,often)

func step(dt:float):
	if stage=="":return
	clock+=dt
	if not life.home.is_empty() or life.over!="" or life.body.asleep or not life.has("rod"):
		stop()
		return
	left-=dt*(life.haste if stage=="wait" else 1.)
	match stage:
		"cast":
			if left<=0.:
				stage="wait"
				left=patience()
				game.fx.play_sound("splash",.45,1.3)
		"wait":
			if left<=0.:
				fish=one(spot)
				if fish.is_empty():
					left=life.HOUR
					return
				stage="bite"
				left=1.5
				# Whatever took it has the bait.
				Items.take(life.bag,bait())
				game.fx.play_sound("splash",.6,.9)
				life.say("Vurdu! ÇEK",1.6)
		"bite":
			if left<=0.:
				stage="wait"
				if bait()=="":
					stop("Yemi alıp gitti, yemin kalmadı")
					return
				left=patience()
				life.say("Yemi alıp gitti")
		"fight":fight(dt)

func fight(dt:float):
	var f=FISH[fish.k]
	# It pulls in bursts, weaker as it tires.
	surge-=dt
	if surge<-.9-life.dice.randf():surge=life.dice.randf_range(.5,1.3)
	var force=f.pull*(.35+.13*sqrt(fish.size))*(1.25 if surge>0. else .45)*smoothstep(-.1,.6,stamina)
	if reeling:
		strain+=dt*(.34+force*.95)*(1.-.3*life.skills.share("fish"))
		out-=dt*(.16-.1*minf(1.,force))
		if fposmod(clock,2.4)<dt:game.fx.play_sound("reel",.25,1.1)
	else:
		strain-=dt*(.85-.35*force)
		out=minf(1.25,out+dt*.11*force)
	stamina=maxf(0.,stamina-dt*(.05+.16*clampf(strain,0.,1.)))
	strain=maxf(0.,strain)
	life.body.breath=maxf(.05,life.body.breath-dt*.004*fish.size)
	if strain>=1.:
		game.fx.play_sound("snap",.6,1.3)
		wear(12)
		stop("Misina koptu, balık gitti")
	elif strain<=0. and life.dice.randf()<dt*.45 or out>=1.24:stop("Kancadan kurtuldu")
	elif out<=0.:
		var item=item_of(fish)
		item.born=snappedf(life.time,.01)
		game.fx.play_sound("splash",.7,.8)
		life.skills.practise("fish",.4+.2*minf(4.,fish.size))
		wear(3)
		var text="%s, %.2f kilo"%[f.name,fish.size]
		clear()
		if not life.gain(item):life.leave_at(life.here(),[item])
		life.say(text,7.)

func wear(by:int):
	var rod=life.find("rod")
	if rod.is_empty():return
	rod.left-=by
	if rod.left<=0:
		life.remove(rod)
		life.say("Oltan kırıldı",5.)

# --- Drawing ----------------------------------------------------------------------------

func draw():
	visible=stage!=""
	if not visible:return
	var p=life.here()
	var at=spot
	if stage=="cast":at=p.lerp(spot,clampf(1.-left/.9,0.,1.))
	elif stage=="fight":at=p.lerp(spot,clampf(out,.12,1.2))+L.shore_normal(p).orthogonal()*.7*sin(clock*1.7)*minf(1.,stamina+.2)
	var y=.02+.025*sin(clock*2.1)
	if stage=="cast":y+=1.8*sin(PI*clampf(left/.9,0.,1.))
	elif stage in ["bite","fight"]:y=-.06+.05*sin(clock*17.)
	bob.position=Vector3(at.x,L.y(at)+y,at.y)
	var tip=game.walker.hero.body.transform*game.walker.figure.place(game.walker.figure.FORE_R,Vector3(.222,.775,-1.95))
	line.position=tip
	var to=bob.position+Vector3(0,.1,0)-tip
	line.basis=Basis.looking_at(to.normalized(),Vector3.UP).scaled_local(Vector3(1,1,to.length()))
