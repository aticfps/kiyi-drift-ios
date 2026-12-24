extends RefCounted
# Finds the nearest of anything the world is made of, for the free modes. What there is comes
# out of the tables of the world itself (groups), so whatever is added there can be gone to.
# May run on a worker. Points are "sort:kind".
const L=preload("res://world/land.gd")
const City=preload("res://world/city.gd")
const Building=preload("res://world/building.gd")
const Relics=preload("res://world/relics.gd")
const Flyover=preload("res://world/flyover.gd")
const Motorway=preload("res://world/motorway.gd")
const Railway=preload("res://world/railway.gd")
const Trackside=preload("res://world/trackside.gd")
const Station=preload("res://world/station.gd")
const Sights=preload("res://world/sights.gd")
const Chunk=preload("res://world/chunk.gd")
# Kinds of buildings that stand outside the blocks of a city.
const ELSEWHERE:=["airport","barracks","hq","bunker","vault","station_hall","otogar"]
const NAMES:={
	"school":"Okul","health":"Sağlık ocağı","police":"Karakol","townhall":"Belediye","fire":"İtfaiye","library":"Kütüphane","hotel":"Otel","office":"İş hanı","tower":"Gökdelen",
	"mall":"AVM","carpark":"Katlı otopark","court":"Adliye","theatre":"Tiyatro","cinema":"Sinema","hospital":"Hastane","university":"Üniversite","post":"Postane","bank":"Banka",
	"museum":"Müze","sports":"Spor salonu","market":"Market","arcade":"Oyun salonu","ghost":"Korku tüneli","reptile":"Sürüngen evi","vet":"Veteriner","diner":"Lokanta","clubhouse":"Kulüp binası","kiosk":"Büfe",
	"stadium":"Stadyum","fair":"Lunapark","zoo":"Hayvanat bahçesi","otogar":"Otogar","han":"Han","bazaar":"Çarşı","plant":"Fabrika",
	"ditch":"Hendekteki araç","stall":"Yolda kalmış araç","crash":"Kaza","trunk":"Devrilmiş ağaç","slide":"Heyelan","camp":"Terk edilmiş kamp","bus":"Otobüs","spring":"Çeşme","ruin":"Yıkıntı","tractor":"Traktör","trail":"Dökülmüş eşyalar","grave":"Mezar","board":"Uyarı yazısı","block":"Barikat","cart":"El arabası","works":"Yarım kalmış yol çalışması",
	"spiral":"Spiral kavşak","clover":"Yonca kavşak","diamond":"Üst geçitli kavşak","bridge":"Üst geçit",
	"motorway":"Otoyol","fuel":"Benzinlik","gar":"Tren garı","halt":"Köy durağı","train":"Tren"}

static func name_of(kind:String)->String:return NAMES.get(kind,kind.capitalize())

# [[heading, [[name, point]..]]..]
static func groups()->Array:
	var town=[]
	for k in Building.CIVIC:if not k in ELSEWHERE:town.append([name_of(k),"city:"+k])
	town.append([name_of("market"),"city:market"])
	var sights=[]
	for k in Sights.MORE:sights.append([name_of(k),"sight:"+k])
	for k in ["bazaar","plant"]:sights.append([name_of(k),"use:"+k])
	for k in Building.SHOWN:sights.append([name_of(k),"city:"+k])
	var road=[["Otoyol","line:motorway"]]
	for k in Flyover.KINDS:road.append([name_of(k),"over:"+k])
	road.append_array([["Benzinlik","fuel:fuel"],["Tren garı","rail:gar"],["Köy durağı","rail:halt"],["Tren","rail:train"]])
	var relics=[]
	for k in Relics.KINDS:relics.append([name_of(k),"relic:"+k])
	return [["ŞEHİRDE",town],["BÜYÜK YERLER",sights],["YOLLAR",road],["YOL KENARI",relics]]

static func find(me:Vector2,point:String)->Vector2:
	var sort=point.get_slice(":",0)
	var kind=point.get_slice(":",1)
	match sort:
		"city","sight":return in_city(me,kind)
		"use":return in_city(me,kind)
		"over","line":return junction(me,kind)
		"rail":return railway(me,kind)
		"fuel":return fuel(me)
		"relic":return relic(me,kind)
	return Vector2.INF

# The cities around, the nearest first.
static func cities(me:Vector2,far:=3)->Array:
	var c=Vector2i((me/L.CELL/L.CITY_GRID).floor())
	var out=[]
	for x in range(-far,far+1):
		for y in range(-far,far+1):
			var town=L.city_of((c.x+x)*L.CITY_GRID,(c.y+y)*L.CITY_GRID)
			if not town.is_empty():out.append(town)
	out.sort_custom(func(a,b):return a.p.distance_squared_to(me)<b.p.distance_squared_to(me))
	return out

# A building, before its door; of a large place without one the middle.
static func in_city(me:Vector2,kind:String)->Vector2:
	var plan=L.Cityplan
	# Those that only stand within one of the large places are looked for there alone.
	var within=kind in Building.SHOWN
	for town in cities(me).slice(0,40 if within or Sights.MORE.has(kind) and kind!="han" else 6):
		var best=Vector2.INF
		var quarters=[]
		var g=plan.grand(town)
		if within:
			for q in g:if g[q].any(func(use):return Sights.MORE.has(use) and Sights.MORE[use].any(func(m):return m[1]==kind)):quarters.append(q)
		elif Sights.MORE.has(kind) and kind!="han":
			for q in g:if kind in g[q]:quarters.append(q)
		else:
			for x in range(-plan.REACH-1,plan.REACH+1):
				for y in range(-plan.REACH-1,plan.REACH+1):
					if not plan.quarter(town,x,y).is_empty():quarters.append(Vector2i(x,y))
			var middle=plan.plan(town,me)/plan.PITCH-Vector2(.5,.5)
			quarters.sort_custom(func(a,b):return Vector2(a).distance_squared_to(middle)<Vector2(b).distance_squared_to(middle))
		for q in quarters:
			for o in City.pieces(town,q.x,q.y):
				var fits=o.k in ["civic","hall"] and o.get("kind","")==kind
				if kind=="bazaar":fits=o.k=="gear" and o.get("kind","")=="stall"
				if kind=="plant":fits=o.k=="hall" and o.get("kind","")=="mill"
				# A han lies between ordinary blocks: known by its well.
				if kind=="han":fits=o.k=="sight" and o.kind=="well"
				elif Sights.MORE.has(kind):fits=o.k=="sight"
				if not fits:continue
				# Where it really is, turned with its street (City.settle, City.build).
				var own:Vector2=o.p
				if o.has("d"):own+=Vector2(City.FACE[o.turn]).rotated(o.get("skew",0.))*(o.d*.5+3.5)
				elif o.has("hub"):own=plan.bent(town,o.hub)
				var p=town.p+own.rotated(town.angle)
				# On a slope or a road from outside it was never built.
				if o.has("w") and not City.stands(o,town.p+o.p.rotated(town.angle),town.angle+o.turn*PI*.5+o.get("skew",0.)):continue
				if p.distance_to(me)<45. or p.distance_to(me)>=best.distance_to(me):continue
				best=p
			# Quarters come nearest first: one more ring would not be nearer.
			if best!=Vector2.INF:return best
	return Vector2.INF

# Motorways that leave the cities of one ring around his own.
static func ways(me:Vector2,ring:int)->Array:
	var c=Vector2i((me/L.CELL/L.CITY_GRID).floor())
	var out=[]
	for x in range(-ring,ring+1):
		for y in range(-ring,ring+1):
			if maxi(absi(x),absi(y))!=ring:continue
			var a=Motorway.city(c+Vector2i(x,y))
			if a.is_empty():continue
			for k in Motorway.from(c+Vector2i(x,y)).size():
				var w=Motorway.way(Vector3i(a.cell.x,a.cell.y,Motorway.FIRST+k))
				if not w.is_empty():out.append(w)
	out.sort_custom(func(a,b):return L.polyline_distance(a.pts,me)<L.polyline_distance(b.pts,me))
	return out

# Some kinds are rare and may be several cities away.
static func junction(me:Vector2,kind:String)->Vector2:
	var best=Vector2.INF
	var last=5
	for ring in 6:
		# Of the next ring one may pass closer than what the first one gave.
		if ring>last:break
		for w in ways(me,ring):
			# The land is asked no longer once nothing nearer can come.
			if L.polyline_distance(w.pts,me)>best.distance_to(me):break
			if kind=="motorway":
				for k in range(20,w.pts.size()-20,4):
					var p=w.pts[k]+(w.pts[k+1]-w.pts[k]).normalized().orthogonal()*4.
					if p.distance_to(me)>150. and p.distance_to(me)<best.distance_to(me):best=p
				continue
			for k in range(0,w.pts.size()-1,Flyover.PIECE):
				for j in Flyover.plan(w,k):
					if j.kind==kind and j.p.distance_to(me)>150. and j.p.distance_to(me)<best.distance_to(me):best=j.p
		if best!=Vector2.INF:last=mini(last,ring+1)
	return best

static func railway(me:Vector2,kind:String)->Vector2:
	var c=Vector2i((me/L.CELL/L.CITY_GRID).floor())
	var best=Vector2.INF
	for ring in 4:
		for x in range(-ring,ring+1):
			for y in range(-ring,ring+1):
				if maxi(absi(x),absi(y))!=ring:continue
				var m=c+Vector2i(x,y)
				var a=Motorway.city(m)
				if a.is_empty():continue
				for k in Motorway.from(m).size():
					if not Railway.has_line(m,k):continue
					var w=Railway.way(Vector3i(a.cell.x,a.cell.y,-1-k))
					if w.is_empty():continue
					for p in stops(w,kind,me):if p.distance_to(me)>80. and p.distance_to(me)<best.distance_to(me):best=p
		if best!=Vector2.INF:break
	return best

static func stops(w:Dictionary,kind:String,me:Vector2)->Array:
	var out=[]
	match kind:
		"gar":
			for arc in [0.,w.length]:
				var at=Trackside.spot(w,arc)
				out.append(at[0]+at[1]*(26. if arc==0. else -26.)+at[1].orthogonal()*9.)
		"halt":
			# Looking for one takes long: from the nearest on, until there is one.
			var legs=range(ceili(w.length/2600.))
			var far={}
			for leg in legs:far[leg]=Trackside.spot(w,minf(leg*2600.+1600.,w.length))[0].distance_to(me)
			legs.sort_custom(func(a,b):return far[a]<far[b])
			for leg in legs:
				var h=Trackside.halts(w,leg)
				if h.is_empty():continue
				var at=Trackside.spot(w,h[0])
				var p=at[0]+Trackside.right(at[1])*h[1]*13.
				if p.distance_to(me)<80.:continue
				out.append(p)
				break
		"train":
			for k in ceili(w.length/Trackside.STRETCH):
				var t=Trackside.train_of(w,k)
				if t.is_empty():continue
				var at=Trackside.spot(w,t.at)
				out.append(at[0]+at[1].orthogonal()*6.)
	return out

static func fuel(me:Vector2)->Vector2:
	var c=Vector2i((me/L.CELL).floor())
	var best=Vector2.INF
	for ring in 8:
		for x in range(-ring,ring+1):
			for y in range(-ring,ring+1):
				if maxi(absi(x),absi(y))!=ring:continue
				for s in Station.sites(L.node(c.x+x,c.y+y)):
					var p=s[0]+Vector2(0.,8.).rotated(s[1])
					if p.distance_to(me)>60. and p.distance_to(me)<best.distance_to(me):best=p
		if best!=Vector2.INF and ring>0:break
	return best

# Along the roads, piece by piece of the land around.
static func relic(me:Vector2,kind:String)->Vector2:
	var c=Vector2i((me/64.).floor())
	for ring in range(1,150):
		var best=Vector2.INF
		for x in range(-ring,ring+1):
			for y in range(-ring,ring+1):
				if maxi(absi(x),absi(y))!=ring:continue
				var at=c+Vector2i(x,y)
				if L.road_at((Vector2(at)+Vector2(.5,.5))*64.)[0]>60.:continue
				var chunk=Chunk.new()
				chunk.origin=Vector2(at)*64.
				for o in Relics.list(chunk):
					if o[2]!=kind or o[0].distance_to(me)<40. or o[0].distance_to(me)>=best.distance_to(me):continue
					best=o[0]
		if best!=Vector2.INF:return best
	return Vector2.INF
