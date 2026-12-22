extends Node3D
# Work that goes on by itself: hides in the tanning trough, wood that chars under turf, clay
# in the kiln. They stand on the building grid (life/builds.gd); what lies in one is kept in
# its piece as "load": {"in": [things], "left": hours, "all": hours}, and "out" when it is
# done. The smith's fire has no load of its own, it burns while he works at it.
const L=preload("res://world/land.gd")
const Items=preload("res://life/items.gd")
const Builds=preload("res://life/builds.gd")
const Fires=preload("res://life/fires.gd")
const Batch=preload("res://world/batch.gd")
# word: on the button. most: how many of the first thing at once. each: goes in with every
# one of it. with: whatever the number. spark: needs a flame. hours: until it is done. gives:
# what one of them becomes; the kiln fires what is put into it.
# Hides lie for weeks in bark liquor and a mound smoulders for a day or two: a year here is
# eleven times as short, so a hide takes two days.
const WORK:={
	"vat":{"word":"SEPİLE","text":"Deri sepile","takes":"scraped","most":3,"each":[["bark",4]],"with":[["water",6]],"hours":46.,"gives":["leather",2],"done":"Kösele hazır","runs":"Sepide","icon":"leather","skill":"craft","note":"Ağaç kabuğundaki tanen deriyi çürümez yapar. Donunca durur"},
	"pit":{"word":"KÖMÜR YAK","text":"Odun kömürü yak","takes":"log","most":3,"each":[["thatch",3]],"with":[],"spark":true,"hours":12.,"gives":["coal",8],"done":"Kömür hazır","runs":"Kömürleşiyor","icon":"coal","skill":"wood","note":"Hava almadan için için yanar; zift ve demirci ocağı ister"},
	"kiln":{"word":"FIRINLA","text":"Çömlek fırınla","takes":"raw","most":6,"each":[],"with":[["stick",8]],"spark":true,"hours":7.,"gives":[],"done":"Fırın soğudu","runs":"Fırında","icon":"clay_pot","skill":"craft","note":"Yalnız kurumuş olanı koy: ıslak çömlek patlar"}}
const FUEL:=["stick","log"]

var life
var game
var owed:=0.
var flames={}
# Places that glow: [point, height, strength], for drive/lights.gd.
var lit=[]
var clock:=0.

func setup(to):
	life=to
	game=to.game

func clear():
	owed=0.
	lit=[]
	for k in flames:flames[k].queue_free()
	flames={}

static func loaded(q:Dictionary)->bool:
	return not q.get("load",{}).is_empty()
static func running(q:Dictionary)->bool:
	return loaded(q) and not q.load.has("out")
static func raw(i:Dictionary)->bool:
	return Items.DEF[i.id].has("fired")

# --- Filling and emptying ---------------------------------------------------------------

func at_hand(kind:String)->Dictionary:
	return life.builds.piece_near(kind,life.here())

# So many of the first thing are there.
func ready(kind:String,p:Vector2)->int:
	var w=WORK[kind]
	if w.takes!="raw":return life.builds.stock(w.takes,p)
	var n=0
	for things in life.builds.around(p):
		for i in things:
			if raw(i):n+=i.n
	return n

# Rows for the screen of things to make.
func needs(kind:String)->Array:
	var w=WORK[kind]
	var p=life.here()
	var q=at_hand(kind)
	var out=[]
	var n=ready(kind,p)
	var name="Çiğ çömlek ya da tuğla" if w.takes=="raw" else Items.DEF[w.takes].name
	out.append([name,n>0,{"id":"raw_pot" if w.takes=="raw" else w.takes,"have":n,"want":1}])
	for f in w.each+w.with:
		var have=life.works.held(life.builds.around(p),f[0])
		out.append([life.works.name_of(f[0]),have>=f[1],{"id":f[0],"have":have,"want":f[1]}])
	if w.has("spark"):out.append(["Kibrit, çakmak ya da ateş yayı",life.has_spark(),{"id":"fire_drill"}])
	out.append([Builds.KIND[kind].name,not q.is_empty(),{"piece":kind}])
	if not q.is_empty() and loaded(q):out.append(["Boş olmalı",false])
	return out

func offers(p:Vector2)->Array:
	var out=[]
	for kind in WORK:
		var q=life.builds.piece_near(kind,p)
		if q.is_empty():continue
		var w=WORK[kind]
		if not loaded(q):
			var miss=needs(kind).filter(func(n):return not n[1])
			if miss.is_empty():out.append(life.offer("charge",w.word,"%d parça"%fits_in(kind,p),q.at))
			else:out.append(life.offer("tell",w.word,"Eksik: %s"%miss[0][0].to_lower(),"%s için gereken: %s"%[w.text,", ".join(miss.map(func(n):return ("%d "%n[2].want if n.size()>2 and n[2].has("want") else "")+n[0].to_lower()))]))
		elif running(q):
			var h=ceili(q.load.left)
			out.append(life.offer("tell","BAK","%s: %d saat"%[w.runs,h],"%s, %d saat kaldı"%[w.runs,h]))
		else:out.append(life.offer("uncharge","ÇIKAR",w.done,q.at))
	return out

func fits_in(kind:String,p:Vector2)->int:
	var w=WORK[kind]
	var n=mini(w.most,ready(kind,p))
	for f in w.each:n=mini(n,life.works.held(life.builds.around(p),f[0])/f[1])
	return n

func charge(k:Vector3i):
	var q=life.builds.pieces.get(k)
	if q==null or loaded(q):return
	var w=WORK[q.kind]
	var p=life.here()
	if needs(q.kind).any(func(n):return not n[1]):return
	var n=fits_in(q.kind,p)
	if n<1:return
	if w.has("spark"):
		var with=life.spark()
		if with in ["lighter","matches"]:life.use_up(life.find(with))
	var all=life.builds.around(p)
	var things=[]
	if w.takes=="raw":
		var rest=n
		for heap in all:
			for i in heap.duplicate():
				if rest<=0 or not raw(i):continue
				var part=mini(rest,i.n)
				things.append({"id":i.id,"n":part,"dry":snappedf(Items.dry(i,life.time),.01)})
				i.n-=part
				rest-=part
				if i.n<=0:heap.erase(i)
	else:
		life.works.use_up(all,w.takes,n)
		things=[{"id":w.takes,"n":n}]
	for f in w.each:life.works.use_up(all,f[0],f[1]*n)
	for f in w.with:life.works.use_up(all,f[0],f[1])
	life.empty_bottles()
	life.tidy_piles()
	q.load={"in":things,"left":w.hours,"all":w.hours}
	life.builds.touch(k)
	game.fx.play_sound("splash" if q.kind=="vat" else "wood",.35,.9)
	life.say("%s, %d saat sürer"%[w.runs,roundi(w.hours)],7.)
	life.sense=0.

func uncharge(k:Vector3i):
	var q=life.builds.pieces.get(k)
	if q==null or not loaded(q) or running(q):return
	for i in q.load.out:life.leave_or_gain(i)
	q.load={}
	life.builds.touch(k)
	life.sense=0.
	game.fx.play_sound("rustle",.4,.8)

# --- Time -------------------------------------------------------------------------------

func hours(h:float):
	owed+=h
	if owed<.25:return
	h=owed
	owed=0.
	for k in life.builds.pieces:
		var q=life.builds.pieces[k]
		if not WORK.has(q.kind) or not running(q):continue
		# Frozen liquor tans nothing.
		if q.kind=="vat" and game.climate.air_at(L.cold(Builds.middle(k)))<0.:continue
		q.load.left=snappedf(q.load.left-h,.001)
		if q.load.left<=0.:end(k,q)

func end(k:Vector3i,q:Dictionary):
	var w=WORK[q.kind]
	var out=[]
	var broken=0
	for i in q.load.in:
		if i.has("dry"):
			var whole=0
			for n in i.n:
				if life.dice.randf()<breaks(i.dry,life.skills.share(w.skill)):broken+=1
				else:whole+=1
			if whole>0:out.append(Items.make(Items.DEF[i.id].fired,whole))
		else:out.append(Items.make(w.gives[0],roundi(i.n*w.gives[1]*(1.+.25*life.skills.share(w.skill)))))
	if q.kind=="pit" or q.kind=="kiln":out.append(Items.make("ash",3))
	q.load={"in":q.load.in,"left":0.,"all":q.load.all,"out":out}
	life.skills.practise(w.skill,1.)
	life.builds.touch(k)
	if life.here().distance_to(Builds.middle(k))<40. and life.over=="":life.say(w.done+("" if broken==0 else ", %d parça çatladı"%broken),7.)

# Chance that a piece breaks in the kiln: water left in the clay turns to steam.
static func breaks(dry:float,skill:float)->float:
	return clampf(.12*(1.-.7*skill)+.8*smoothstep(1.,.6,dry),0.,.95)

# --- Drawing ----------------------------------------------------------------------------

# Hot ones near him, once per drawn frame.
func draw(dt:float):
	clock+=dt
	lit=[]
	var here=life.here()
	var hot={}
	var work=life.doing.get("do","")=="craft" and life.works.RECIPES[life.doing.arg].has("forge")
	var forge=life.builds.piece_near("forge",here) if work else {}
	if not life.builds.pieces.is_empty():
		for k in life.builds.pieces:
			var q=life.builds.pieces[k]
			if not q.kind in ["pit","kiln"] or not running(q) or Builds.middle(k).distance_squared_to(here)>2500.:continue
			hot[k]=[.55,.55,.5] if q.kind=="kiln" else [.05,.3,.85]
	if not forge.is_empty():hot[forge.at]=[.75,.82,.25]
	for k in flames.keys():
		if not hot.has(k):
			flames[k].queue_free()
			flames.erase(k)
	for k in hot:
		var q=life.builds.pieces[k]
		var p=mouth(q)
		if not flames.has(k):
			flames[k]=Fires.flame()
			add_child(flames[k])
			flames[k].scale=Vector3.ONE*(.55 if q.kind!="pit" else .8)
			flames[k].position=L.xyz(p,hot[k][1])
		var sun=Vector3.ONE*(1.-game.lights.dark)
		life.fires.show_flame(flames[k],hot[k][0],hot[k][2],sun,game)
		lit.append([p,hot[k][1],hot[k][0]*(.9+.08*sin(clock*12.+k.x))])

# Where the fire is seen.
static func mouth(q:Dictionary)->Vector2:
	var out=Vector2(Builds.NEXT[q.get("turn",0)])
	return Builds.middle(q.at)+(-out*.62 if q.kind=="kiln" else (out*.18+out.orthogonal()*.32 if q.kind=="forge" else Vector2.ZERO))

const STONE:=Color("85847c")
const CLAY:=Color("9a7458")
const LOG:=Color("5a3d28")
const WOOD:=Color("b98f5c")

# out: away from him who built it; he works from the other side.
static func model(b,dice,c:Vector3,out:Vector3,q:Dictionary):
	var along=Vector3(-out.z,0,out.x)
	var n=q.n
	var way=Basis(along,Vector3.UP,along.cross(Vector3.UP))
	b.tag=Vector2(5.,.2)
	var full=loaded(q)
	match q.kind:
		"vat":
			# A hollowed trunk on two billets.
			for s in [-.55,.55]:b.rod(c+along*s-out*.42+Vector3(0,.09,0),c+along*s+out*.42+Vector3(0,.09,0),.1,LOG,6)
			if n<2:
				b.rod(c-along*.85+Vector3(0,.42,0),c+along*.85+Vector3(0,.42,0),.27,LOG*1.05,9,.25)
				return
			for s in [-1.,1.]:
				b.box(c+out*.3*s+Vector3(0,.42,0),Vector3(1.75,.5,.1),LOG*dice.randf_range(1.,1.2),way)
				b.box(c+along*.85*s+Vector3(0,.42,0),Vector3(.12,.5,.68),WOOD*.75,way)
			b.box(c+Vector3(0,.24,0),Vector3(1.7,.12,.6),LOG*.8,way)
			b.box(c+Vector3(0,.58,0),Vector3(1.6,.02,.52),Color("5a2f1c") if full else Color("4a3626"),way)
			if full:
				for s in [-.4,.05,.45]:b.box(c+along*s+Vector3(0,.6,0),Vector3(.38,.025,.46),Color("8a5a38")*dice.randf_range(.85,1.1),way*Basis(Vector3.UP,s*.3))
				for i in 7:b.box(c+along*dice.randf_range(-.7,.7)+out*dice.randf_range(-.2,.2)+Vector3(0,.61,0),Vector3(.12,.02,.05),Color("6b4c33"),Basis(Vector3.UP,dice.randf()*3.))
		"pit":
			for i in 14:
				var a=i*TAU/14.
				b.box(c+Vector3(cos(a),.05,sin(a))*Vector3(.82,1.,.82),Vector3(.38,.16,.24),Color("6b4c33")*dice.randf_range(.8,1.1),Basis(Vector3.UP,-a+PI*.5))
			b.rod(c+Vector3(0,-.05,0),c+Vector3(0,.03,0),.74,Color("2f2824"),12,.7)
			if running(q):
				# A mound of turf over the wood.
				b.rod(c,c+Vector3(0,.34,0),.78,Color("5c5233"),11,.52)
				b.rod(c+Vector3(0,.34,0),c+Vector3(0,.55,0),.52,Color("665a38"),11,.12)
				for i in 5:b.rod(c+Vector3(cos(i*1.26),0,sin(i*1.26))*.8,c+Vector3(cos(i*1.26)*.3,.5,sin(i*1.26)*.3),.05,LOG,5)
			elif full:
				for i in 22:b.box(c+Vector3(dice.randf_range(-.5,.5),dice.randf_range(.04,.16),dice.randf_range(-.5,.5)),Vector3(.14,.09,.08),Color("201d1c")*dice.randf_range(.8,1.5),Basis(Vector3(.3,1,.2).normalized(),dice.randf()*3.))
		"kiln":
			for r in mini(n*2,3):
				for i in 10:
					var a=i*TAU/10.+r*.3
					var to=Vector3(cos(a),0,sin(a))
					if r<2 and to.dot(-out)>.86:continue
					b.box(c+to*(.6-.03*r)+Vector3(0,.13+r*.22,0),Vector3(.36,.24,.26)*dice.randf_range(.92,1.08),STONE*dice.randf_range(.75,1.1),Basis(Vector3.UP,-a+PI*.5))
			if n<2:return
			if n>2:
				# The clay dome, a mouth in front, a hole on top.
				var ring=[[.5,.62],[.78,.6],[1.,.46],[1.18,.26],[1.26,.13]]
				for i in ring.size()-1:b.rod(c+Vector3(0,ring[i][0],0),c+Vector3(0,ring[i+1][0],0),ring[i][1],CLAY*dice.randf_range(.94,1.06),12,ring[i+1][1],false)
				b.rod(c+Vector3(0,1.24,0),c+Vector3(0,1.28,0),.12,Color("2a201b"),8,.12)
			b.box(c-out*.6+Vector3(0,.24,0),Vector3(.36,.42,.12),Color("201815") if not running(q) else Color("d8662a"),way)
			b.box(c-out*.62+Vector3(0,.5,0),Vector3(.6,.13,.2),STONE*.9,way)
			if full and not running(q):
				for s in [-.55,.6]:pot(b,c-out*.85+along*s,.8)
		"forge":
			for r in 3:
				for i in 4:b.box(c+out*.22+along*(-.12+(i-1)*.31+(.1 if r%2 else 0.))+Vector3(0,.12+r*.23,0),Vector3(.33,.24,.72)*dice.randf_range(.95,1.05),STONE*dice.randf_range(.7,1.08),way)
			if n>1:
				b.box(c+out*.22+along*.2+Vector3(0,.72,0),Vector3(1.3,.09,.8),CLAY,way)
				b.rod(c+out*.18+along*.32+Vector3(0,.74,0),c+out*.18+along*.32+Vector3(0,.79,0),.25,Color("231f1e"),9,.22)
				b.box(c+out*.56+along*.3+Vector3(0,.95,0),Vector3(.8,.42,.14),STONE*.85,way)
			if n>2:
				# A stump with a flat stone for an anvil.
				b.rod(c-along*.72-out*.28+Vector3(0,-.05,0),c-along*.72-out*.28+Vector3(0,.5,0),.21,LOG*1.1,9,.2)
				b.box(c-along*.72-out*.28+Vector3(0,.55,0),Vector3(.4,.12,.26),Color("5d646b"),way)
			if n>3:
				# Bellows of hide between two boards.
				var at=c+along*.98+out*.2
				b.box(at+Vector3(0,.62,0),Vector3(.42,.04,.36),WOOD*.8,way)
				b.box(at+Vector3(0,.74,0),Vector3(.36,.2,.3),Color("6d4a30"),way)
				b.box(at+Vector3(0,.86,0),Vector3(.46,.04,.36),WOOD*.85,way*Basis(Vector3.BACK,.14))
				b.rod(at+Vector3(0,.88,0),at+along*.42+Vector3(0,.98,0),.02,LOG,5)
				for s in [-.14,.14]:b.rod(at+out*s+Vector3(0,-.05,0),at+out*s+Vector3(0,.62,0),.035,LOG,5)
	b.tag=Vector2(0.,.3)

static func pot(b,p:Vector3,size:float):
	var ring=[[0.,.1],[.08,.17],[.18,.18],[.27,.11],[.31,.13]]
	for i in ring.size()-1:b.rod(p+Vector3(0,ring[i][0]*size,0),p+Vector3(0,ring[i+1][0]*size,0),ring[i][1]*size,Color("a85f3c"),9,ring[i+1][1]*size,i==0)
