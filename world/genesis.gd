extends RefCounted
# Worlds. Every one follows from a single number, its seed: the same number in the same
# version of the generator is the same world on every device, to the last tree.
# world/land.gd keeps the number (L.SEED); everything else asks it. use() goes to another
# world: it draws the fields anew and drops all that was found out about the old one.
const L=preload("res://world/land.gd")
const Cityplan=preload("res://world/cityplan.gd")
# Raised by one whenever roads, places, buildings or plants come out differently for the same
# number. A saved life keeps the version it was last played in (life/life.gd, settle_down).
const VERSION:=69
# The world everybody began in.
const HOME:=L.HOME
const MOST:=2147483647

# What the scripts remember of the world, by file. A test looks for any that is missing.
const REMEMBERED:={
	"res://world/ranks.gd":["costs","routes","known","worths","laid","surveyed"],"res://world/passes.gd":["climbs"],"res://world/motorway.gd":["links","ways"],"res://world/railway.gd":["ways","heads"],
	"res://world/aftermath.gd":["camps"],"res://world/station.gd":["cache"],"res://world/estate.gd":["cache"],
	"res://world/city.gd":["cache"],"res://world/parcels.gd":["cache"],"res://world/civic.gd":["cache"],
	"res://world/cemetery.gd":["cache"],"res://world/bridge.gd":["spans"],"res://world/identity.gd":["routes"],
	"res://world/cabin.gd":["raised"],"res://world/chronicle.gd":["boards"],"res://world/cityplan.gd":["shapes"],"res://world/roads.gd":["lengths"],"res://world/wayside.gd":["known"],
	"res://world/safe.gd":["found"],"res://world/landmark.gd":["cities","towns","squares","tiles"],"res://life/folk.gd":["sites"],
	"res://world/flyover.gd":["plans","found","decks","done","numbers"]}

# Only while no thread asks about the land (game.gd, inhabit). True if it is another one.
static func use(code:int)->bool:
	code=fit(code)
	if code==L.SEED:return false
	forget()
	load("res://life/creative.gd").meadow=Vector2.INF
	load("res://world/flyover.gd").level=-INF
	L.sow(code)
	return true

static func forget():
	for path in REMEMBERED:
		var script=load(path)
		for what in REMEMBERED[path]:script.get(what).clear()

# The same world before all of it (world/era.gd), or as it stands now. Under the same terms as use().
static func era(whole:float)->bool:
	var Era=load("res://world/era.gd")
	if Era.whole==whole:return false
	Era.whole=whole
	forget()
	return true

# --- Numbers ------------------------------------------------------------------------------

static func fit(code:int)->int:
	return clampi(code,1,MOST)

# Nine digits: easy to read out to somebody.
static func any()->int:
	return randi_range(100000000,999999999)

# What somebody typed or pasted: a number, with or without gaps, or any words. 0 for nothing.
static func read(text:String)->int:
	text=text.strip_edges()
	if text=="":return 0
	var bare=""
	for c in text:
		if not c in [" ",".","-","_","\t","\u00a0"]:bare+=c
	if bare!="" and bare.length()<=10 and bare.is_valid_int() and not bare.begins_with("+"):
		var n=int(bare)
		if n>=1 and n<=MOST:return n
	# Words: the same words are the same world, whatever the case.
	var h=2166136261
	for b in text.to_lower().to_utf8_buffer():h=((h^b)*16777619)&0xffffffff
	return fit(h&MOST)

# 482113907 -> 482 113 907
static func show(code:int)->String:
	var t=str(code)
	var out=""
	for i in t.length():
		if i>0 and (t.length()-i)%3==0:out+=" "
		out+=t[i]
	return out

# --- A look at a world without going there ----------------------------------------------

# The fields of another seed, for a small map. Follows L.natural() and L.find_city(); a test
# holds it against them. Safe on a worker: it touches nothing of the world in use.
class Glimpse:
	const L=preload("res://world/land.gd")
	const Cityplan=preload("res://world/cityplan.gd")
	var code:int
	var cont
	var lake
	var lift
	var mtn
	var moist
	var temp
	var river
	func _init(seed_:int):
		code=seed_
		cont=field(1,1./2600.,3)
		lake=field(2,1./650.,2)
		lift=field(3,1./1900.,2)
		mtn=field(5,1./2300.,2)
		temp=field(7,1./3400.,2)
		moist=field(8,1./1500.,3)
		river=field(11,1./1500.,2,.3)
	func field(k:int,f:float,octaves:int,gain:=.5)->FastNoiseLite:
		var n=FastNoiseLite.new()
		n.seed=code*31+k
		n.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		n.frequency=f
		n.fractal_type=FastNoiseLite.FRACTAL_FBM
		n.fractal_octaves=octaves
		n.fractal_gain=gain
		return n
	func dice(i:int,j:int,k:int)->float:return L.hash_of(i,j,k,code)
	# [to the sea or a lake, mountain, marsh]
	func ground(p:Vector2)->Array:
		var d=minf((cont.get_noise_2dv(p)+.2)*1500.,(.62-lake.get_noise_2dv(p))*700.+maxf(0.,mtn.get_noise_2dv(p))*400.)
		var high=smoothstep(.1,.45,mtn.get_noise_2dv(p))
		var up=(lift.get_noise_2dv(p)+1.)*14.
		return [d,high,smoothstep(.18,.42,moist.get_noise_2dv(p))*(1.-high)*(1.-smoothstep(12.,20.,up))*smoothstep(25.,90.,d)]
	# Where the city of these 7 x 7 squares stands, INF without one.
	func city(m:Vector2i)->Vector2:
		for k in 16:
			var c=m*L.CITY_GRID+Vector2i(1+int(dice(m.x,m.y,700+k)*5.),1+int(dice(m.x,m.y,720+k)*5.))
			var p=(Vector2(c)+Vector2(.4+.2*dice(m.x,m.y,740+k),.4+.2*dice(m.x,m.y,760+k)))*L.CELL
			var f=ground(p)
			if f[0]<150. or f[1]>.2 or f[2]>.3:continue
			var wet=0
			var steep=0
			for a in 8:
				for r in [.35,.7,1.]:
					var g=ground(p+Vector2.from_angle(a*TAU/8.+r)*Cityplan.RADIUS*r)
					if g[0]<20. or g[2]>.6:wet+=1
					if g[1]>.4:steep+=1
			if wet>3 or steep>2:continue
			return p
		return Vector2.INF
	func colour(p:Vector2)->Color:
		var d=minf((cont.get_noise_2dv(p)+.2)*1500.,(.62-lake.get_noise_2dv(p))*700.+maxf(0.,mtn.get_noise_2dv(p))*400.)
		if d<0.:return Color("2d5a6b").lerp(Color("173a4b"),smoothstep(0.,-500.,d))
		if d<55.:return Color("cdb88a")
		var high=mtn.get_noise_2dv(p)
		var damp=moist.get_noise_2dv(p)
		var out=Color("8d8a55").lerp(Color("3f6b45"),smoothstep(-.12,.14,damp))
		out=out.lerp(Color("b99f63"),smoothstep(-.29,-.43,damp))
		out=out.lerp(Color("5a6b4c"),ground(p)[2]*.6)
		out=out.lerp(Color("7d7468"),smoothstep(.06,.3,high))
		var cold=205.-temp.get_noise_2dv(p)*135.+90.*smoothstep(.1,.6,high)
		out=out.lerp(Color("e6eef0"),smoothstep(262.,300.,cold))
		if absf(river.get_noise_2dv(p))<.011 and high<.25:out=Color("3b7486")
		return out
	# {"img", "cities": [[place on it 0..1, name]]}. wide: metres across, the origin in the middle.
	func picture(px:int,wide:float)->Dictionary:
		var img=Image.create_empty(px,px,false,Image.FORMAT_RGB8)
		var step=wide/px
		for y in px:
			for x in px:img.set_pixel(x,y,colour((Vector2(x,y)+Vector2(.5,.5))*step-Vector2(wide,wide)*.5))
		var list=[]
		var span=L.CELL*L.CITY_GRID
		var most=ceili(wide*.5/span)
		for i in range(-most,most):
			for j in range(-most,most):
				var p=city(Vector2i(i,j))
				if p==Vector2.INF:continue
				var at=p/wide+Vector2(.5,.5)
				if at.x<.02 or at.y<.02 or at.x>.98 or at.y>.98:continue
				var c=Vector2i((p/L.CELL).floor())
				list.append([at,L.PREFIX[int(dice(c.x,c.y,41)*L.PREFIX.size())]+L.CITY[int(dice(c.x,c.y,42)*3.)]])
		return {"img":img,"cities":list}
