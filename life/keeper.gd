extends RefCounted
# A saved life outlasts the generator (world/genesis.gd). When a newer version lays the
# same land out differently, what he built stays where it is and as it is: no new house,
# rock or tree comes to stand in it, it goes up or down with the ground, the houses it was
# built against stay, and nobody wakes inside a wall or in a river. What is known by its
# number in a chunk (felled trees, broken fences, gathered sticks) is dropped there alone
# where the chunk really came out differently: every chunk has a print for that.
const L=preload("res://world/land.gd")
const Genesis=preload("res://world/genesis.gd")
const Builds=preload("res://life/builds.gd")
# A save from before prints: which houses stood beside his things is not known.
const UNSURE:=preload("res://world/chunk.gd").UNSURE

var life
# Houses beside what he built, by life/indoors.gd key_of(): they stay.
var beside:={}
# Chunk -> print of all that is counted in it.
var prints:={}
# The version this life was last played in is an older one: look where he stands.
var shaken:=false
# Squares of 8 m where the houses are known.
var noted:={}

func setup(to):life=to

func clear():
	beside={}
	prints={}
	noted={}
	shaken=false

func pack()->Dictionary:
	var kept={}
	for list in [life.felled,life.wrecked,life.forage.taken,life.works.stripped,life.works.chipped]:
		for k in list:
			if prints.has(k):kept[k]=prints[k]
	return {"made":Genesis.VERSION,"seed":L.SEED,"beside":beside,"prints":kept}

# After everything else has been unpacked.
func unpack(from:Dictionary):
	beside=from.get("beside",{}).duplicate()
	prints=from.get("prints",{}).duplicate()
	var made=from.get("made",0)
	shaken=made!=Genesis.VERSION
	if not shaken:return
	if made==0:
		beside[UNSURE]=true
		# Nothing says what changed: in the cities everything did.
		for list in [life.felled,life.wrecked,life.forage.taken,life.works.stripped,life.works.chipped]:
			for k in list.keys():
				var p=(Vector2(k)+Vector2(.5,.5))*64.
				var c=L.city_of(floori(p.x/L.CELL),floori(p.y/L.CELL))
				if not c.is_empty() and c.p.distance_to(p)<c.radius+240.:list.erase(k)
	life.at=ashore(life.at)
	claim()
	settle()

# The 4 m squares under and around all that is his, where nothing else may stand.
func claim():
	var spots=[]
	for k in life.builds.pieces:spots.append(Builds.middle(k))
	for s in life.shelters.list:spots.append(s.p)
	for c in life.cars.list:spots.append(c.p)
	if life.home.is_empty() and life.upstairs<0:spots.append(life.at)
	for p in spots:
		for x in [-2.6,0.,2.6]:
			for y in [-2.6,0.,2.6]:life.yard[Vector2i(((p+Vector2(x,y))/4.).floor())]=true

# The ground under it lies higher or lower now: everything built together moves together.
func settle():
	var all=life.builds.pieces
	var rise={}
	for k in all:
		if k.z>=Builds.HOUSED:continue
		var p=Builds.middle(k)
		var now=L.y(p)
		if all[k].has("soil"):
			var c=Vector2i((p/12.).floor())
			if not rise.has(c):rise[c]=[]
			rise[c].append(now-all[k].soil)
		all[k].soil=snappedf(now,.01)
	for k in all:
		if k.z>=Builds.HOUSED:continue
		var c=Vector2i((Builds.middle(k)/12.).floor())
		var list=[]
		for x in [-1,0,1]:
			for y in [-1,0,1]:list.append_array(rise.get(c+Vector2i(x,y),[]))
		if list.is_empty():continue
		list.sort()
		# Half of it above a step and half below: the middle of the two.
		all[k].level=snappedf(all[k].level+(list[list.size()/2]+list[(list.size()-1)/2])*.5,.01)
		life.builds.touch(k)

static func ashore(p:Vector2)->Vector2:
	if L.dist(p)>2.5:return p
	var bank=L.find(p,4.,60,func(q):return L.dist(q)>6. and L.slope(q).length()<.5)
	return p if bank==Vector2.INF else bank

# --- While it is played -----------------------------------------------------------------

# The ground and the houses around his things, remembered for a later version.
func note(p:Vector2):
	var square=Vector2i((p/8.).floor())
	if noted.has(square):return
	var all=true
	for k in life.game.scene.wanted(p,24.):
		var entry=life.game.scene.chunks.get(k)
		if entry==null or not entry.done:
			all=false
			continue
		for item in entry.items:
			if item.build!=null and item.build.p.distance_to(p)<Vector2(item.build.w,item.build.d).length()*.5+7.:beside[life.house.key_of(item.build)]=true
	if all:noted[square]=true

func look_around():
	var all=life.builds.pieces
	for p in life.shelters.list.map(func(s):return s.p)+life.cars.list.map(func(c):return c.p)+[life.here()]:note(p)
	for k in all:
		if not all[k].has("soil"):all[k].soil=snappedf(L.y(Builds.middle(k)),.01)
		note(Builds.middle(k))

# The chunk came out otherwise than when he was here: what is known by number is void.
func outdated(k:Vector2i):
	for list in [life.felled,life.wrecked,life.forage.taken,life.works.stripped,life.works.chipped]:list.erase(k)

# Nobody wakes inside something that was not there before. True if he was put aside.
func set_free()->bool:
	if not shaken:return false
	shaken=false
	if life.house.inside or life.hidden():return false
	var solids=life.game.scene.solids_near(life.at,40.)
	var open=func(q):return solids.all(func(o):return q.distance_to(Vector2(o.x,o.y))>o.z+.55) and L.dist(q)>1.5
	if open.call(life.at):return false
	for i in range(1,900):
		var q=life.at+Vector2.from_angle(i*2.4)*sqrt(i)*1.2
		if open.call(q):
			life.at=q
			return true
	return false
