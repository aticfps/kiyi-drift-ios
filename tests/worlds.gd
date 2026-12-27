extends RefCounted
# Checks of worlds from a seed, run by tests/check.gd (PART=worlds): the same number is the
# same world, another is another one, nothing of an old world is left behind in memory, a
# life can begin in any of them, and what a small map shows of one is really there. Playing
# in them: tests/shelf.gd.
const L=preload("res://world/land.gd")
const Genesis=preload("res://world/genesis.gd")
const Chunk=preload("res://world/chunk.gd")
var t

func _init(to):
	t=to

func run(_tree:SceneTree):
	var t0=Time.get_ticks_msec()
	numbers()
	memory()
	same()
	many()
	glimpse()
	Genesis.use(L.HOME)
	print("Made worlds ",Time.get_ticks_msec()-t0," ms")

# --- The number ---------------------------------------------------------------------------

func numbers():
	t.test(Genesis.read("482113907")==482113907 and Genesis.read(" 482 113 907\n")==482113907 and Genesis.read("1.453")==1453,"a seed is read with and without gaps")
	t.test(Genesis.read(Genesis.show(2147483647))==2147483647 and Genesis.show(482113907)=="482 113 907" and Genesis.show(7)=="7","and shown so that it can be read again")
	var words=Genesis.read("Kıyı Drift")
	t.test(words>0 and words<=Genesis.MOST and words==Genesis.read(" kıyı drift ") and words!=Genesis.read("Kıyı Drifd"),"words are a world too")
	t.test(Genesis.read("")==0 and Genesis.read("   ")==0 and Genesis.read("0")>0 and Genesis.read("99999999999")>0 and Genesis.read("-5")>0,"nothing else breaks it")
	var seen={}
	for i in 200:seen[Genesis.any()]=true
	t.test(seen.size()>195 and seen.keys().all(func(c):return str(c).length()==9),"the lot draws numbers of nine digits")

# Every script variable that could remember a place is either cleared for a new world or
# known not to depend on it. A new one has to be put into one of the two lists.
const ELSEWHERE:=["world/genesis.gd","life/sight.gd:cosines","life/sight.gd:sines","world/ledger.gd","world/flyover.gd:paved_","world/flyover.gd:level","world/meadow.gd:blades","world/land.gd","world/chunk.gd:yard","world/chunk.gd:beside","world/chunk.gd:winding",
	"world/flora.gd:moulds","world/flora.gd:spheres","life/husk.gd:starts","life/husk.gd:long_","life/husk.gd:gone","life/husk.gd:film","life/husk.gd:kept","life/husk.gd:meshes","life/throats.gd:bank","life/creative.gd:meadow","life/palette.gd:workers","life/tale.gd:tongue","drive/tread.gd:steps","drive/cloud.gd:weave",
	"world/era.gd:whole","life/citizens.gd:film","life/citizens.gd:starts","life/citizens.gd:meshes"]
func memory():
	var lost=[]
	for dir in ["world","life","drive"]:
		for f in DirAccess.get_files_at("res://"+dir):
			if not f.ends_with(".gd"):continue
			var path=dir+"/"+f
			for line in FileAccess.get_file_as_string("res://"+path).split("\n"):
				if not line.begins_with("static var "):continue
				var name=line.substr(11).split(":")[0].split("=")[0].strip_edges()
				if line.contains("Mutex.new()") or line.ends_with(":=1.") or line.ends_with("=true"):continue
				if ELSEWHERE.has(path) or ELSEWHERE.has(path+":"+name) or Genesis.REMEMBERED.get("res://"+path,[]).has(name):continue
				lost.append(path+":"+name)
	t.test(lost.is_empty(),"all that scripts remember of a world is forgotten with it "+str(lost))

func print_of(k:Vector2i)->int:
	var d=Chunk.new().build(k)
	return hash([d.ground.verts,d.shadow.verts,d.flat.verts,d.solids,d.places,d.finds,d.print])

# Roads, places and whole chunks at the same spots of the map.
func look()->Array:
	var h_=0
	for i in range(-2,3):
		for j in range(-2,3):
			for e in L.edges_of(i,j):h_=hash([h_,e.id,e.pts,e.hs])
			h_=hash([h_,L.node(i,j)])
	var c=L.city_of(0,0)
	var out=[h_,hash(c),hash(L.camps)]
	for k in [Vector2i(3,-5),Vector2i(-20,14)]:out.append(print_of(k))
	return out

func same():
	Genesis.use(L.HOME)
	var home=look()
	var t0=Time.get_ticks_usec()
	Genesis.use(777000111)
	var took=(Time.get_ticks_usec()-t0)*.001
	var a=look()
	t.test(L.SEED==777000111 and range(home.size()).all(func(i):return a[i]!=home[i]),"another seed is another world, in all of it")
	Genesis.use(777000112)
	var b=look()
	t.test(range(home.size()).all(func(i):return a[i]!=b[i] or i==1 and L.city_of(0,0).is_empty()),"even the next number")
	Genesis.use(L.HOME)
	t.test(look()==home,"and the first world is the same as ever when he comes back")
	Genesis.use(777000111)
	t.test(look()==a,"so is the other one")
	print("Another world in ",roundi(took)," ms")
	t.test(took<1500.,"going there does not take long")

# In whatever world: somewhere to begin, a road, a city, and all of it apart.
func many():
	var fine=true
	var least=9999.
	var few=99
	for code in [1,Genesis.MOST,482113907,2145921005,20261223]:
		Genesis.use(code)
		few=mini(few,L.camps.size())
		for p in L.camps:
			fine=fine and L.dist(p)>20. and L.sample(p)[3]>.2
			least=minf(least,far_from_people(p))
		fine=fine and L.road_spot(Vector2.ZERO,-1,14)[0]!=Vector2.ZERO
		var some=0
		for i in range(-1,2):
			for j in range(-1,2):if not L.city_of(i*L.CITY_GRID,j*L.CITY_GRID).is_empty():some+=1
		fine=fine and some>0
	print("In other worlds a life begins ",roundi(least)," m from any road, in one of at least ",few," places")
	t.test(fine and few>=5 and least>480.,"every world has woods to begin in, roads and cities")

func far_from_people(p:Vector2)->float:
	var c=Vector2i(floori(p.x/L.CELL),floori(p.y/L.CELL))
	var best=9999.
	for dx in range(-1,2):
		for dy in range(-1,2):
			var n=L.node(c.x+dx,c.y+dy)
			if not n.is_empty():best=minf(best,p.distance_to(n.p)-(n.radius if n.size>0 else 0.))
			for e in L.edges_of(c.x+dx,c.y+dy):best=minf(best,L.polyline_distance(e.pts,p))
	return best

# The small map shows what is really there, without going there.
func glimpse():
	Genesis.use(L.HOME)
	var look_=Genesis.Glimpse.new(482113907)
	var t0=Time.get_ticks_msec()
	var shown=look_.picture(60,26000.)
	print("A small map takes ",(Time.get_ticks_msec()-t0)*4," ms at full size")
	t.test(L.SEED==L.HOME and shown.img.get_width()==60 and shown.cities.size()>=2,"a world can be looked at from another")
	Genesis.use(482113907)
	var right=true
	for i in range(-2,2):
		for j in range(-2,2):
			var c=L.city_of(i*L.CITY_GRID,j*L.CITY_GRID)
			var q=look_.city(Vector2i(i,j))
			right=right and c.is_empty()==(q==Vector2.INF) and (c.is_empty() or c.p.distance_to(q)<.01)
			for k in shown.cities:
				if not c.is_empty() and ((k[0]-Vector2(.5,.5))*26000.).distance_to(c.p)<1.:right=right and k[1]==c.name
	for i in 60:
		var p=Vector2.from_angle(i*2.4)*sqrt(i)*900.
		var f=L.natural(p,false)
		var q=look_.ground(p)
		right=right and absf(f[1]-q[0])<.5 and absf(f[2]-q[1])<.01 and absf(f[3]-q[2])<.01
	t.test(right,"and its sea, mountains, marshes and cities are the real ones")
