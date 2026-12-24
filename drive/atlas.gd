extends RefCounted
# What somebody has seen of the world, and how a piece of it looks on paper. The land is
# never stored: a sheet of the map is made from the seed when it is looked at. Stored are
# only the squares he has seen, the houses there and one pin.
const L=preload("res://world/land.gd")
# A sheet is SHEET metres wide, N x N squares of CELL metres, drawn with 2 m to a pixel.
const CELL:=16.
const N:=32
const SHEET:=CELL*N
const PX:=256
# Squares of the neighbours round a mask: the fog thins out over them.
const RIM:=2
const STEP:=8.

# Sheet -> one bit for each square.
var seen:={}
# Special places he has come upon: middle, rounded -> word.
var found:={}
# Sheet -> houses on it, one number each (see note()).
var houses:={}
var pin:=Vector2.INF
# Squares seen so far.
var count:=0
# Sheet -> grows when its squares, or those along its edge, change.
var turns:={}
# Houses of the chunks around that he has not seen yet.
var hidden:={}

func clear():
	seen={}
	found={}
	houses={}
	pin=Vector2.INF
	count=0
	turns={}
	hidden={}

func pack()->Dictionary:
	return {"seen":seen,"houses":houses,"pin":pin,"found":found}

func unpack(from:Dictionary):
	clear()
	for t in from.get("seen",{}):
		var bits=from.seen[t]
		if not bits is PackedByteArray or bits.size()!=N*N/8:continue
		seen[t]=bits
		for b in bits:
			while b>0:
				count+=b&1
				b>>=1
	houses=from.get("houses",{})
	pin=from.get("pin",Vector2.INF)
	found=from.get("found",{})
	# A walled place is called as its gate calls it today, whatever an old save says.
	for k in found:
		if found[k] in L.Landmark.WORD.values():continue
		var s=L.Landmark.at(Vector2(k))
		if not s.is_empty():found[k]=L.Landmark.called(s)

static func sheet_of(p:Vector2)->Vector2i:
	return Vector2i(floori(p.x/SHEET),floori(p.y/SHEET))

func has_cell(c:Vector2i)->bool:
	var bits=seen.get(Vector2i(floori(c.x/float(N)),floori(c.y/float(N))))
	if bits==null:return false
	var i=posmod(c.x,N)+posmod(c.y,N)*N
	return bits[i>>3]>>(i&7)&1==1

func knows(p:Vector2)->bool:
	return has_cell(Vector2i(floori(p.x/CELL),floori(p.y/CELL)))

# All squares within r metres become known. True when one of them is new.
func reveal(p:Vector2,r:float)->bool:
	var fresh={}
	for x in range(floori((p.x-r)/CELL),floori((p.x+r)/CELL)+1):
		for y in range(floori((p.y-r)/CELL),floori((p.y+r)/CELL)+1):
			if (Vector2(x+.5,y+.5)*CELL).distance_squared_to(p)>r*r and Vector2i(x,y)!=Vector2i(floori(p.x/CELL),floori(p.y/CELL)):continue
			if has_cell(Vector2i(x,y)):continue
			var t=Vector2i(floori(x/float(N)),floori(y/float(N)))
			if not fresh.has(t):fresh[t]=[]
			fresh[t].append(Vector2i(posmod(x,N),posmod(y,N)))
	for t in fresh:
		var bits:PackedByteArray=seen.get(t,PackedByteArray())
		if bits.is_empty():bits.resize(N*N/8)
		var turned={t:true}
		for c in fresh[t]:
			var i=c.x+c.y*N
			bits[i>>3]|=1<<(i&7)
			count+=1
			var side=Vector2i(int(c.x>=N-RIM)-int(c.x<RIM),int(c.y>=N-RIM)-int(c.y<RIM))
			if side!=Vector2i.ZERO:
				for q in [Vector2i(side.x,0),Vector2i(0,side.y),side]:turned[t+q]=true
		seen[t]=bits
		for q in turned:turns[q]=turns.get(q,0)+1
	return not fresh.is_empty()

# How far he sees well enough to remember the place.
static func sight(game)->float:
	var life=game.life
	if life.on and life.hidden():return 14.
	var r=62. if game.walker.active else 90.
	# From a tower he looks over the trees.
	var tower=life.on and life.home.get("kind","")=="tower"
	if tower:r=260.
	if life.on:r*=life.person.k("sight")
	r*=1.-.45*maxf(game.climate.severe,game.weather.snowfall)
	if life.on and game.walker.active and not tower:r*=1.-.4*life.canopy
	# At night the lamps show the road and little else.
	return maxf(22.,r*(1.-.55*game.night()))

func look(game):
	var p=game.here()
	reveal(p,sight(game))
	note(game.scene,p)
	come_upon(p)

# An airfield, a camp, a harbour, a stadium: on the map once he has been close.
func come_upon(p:Vector2):
	for s in L.Landmark.near(Rect2(p,Vector2.ZERO).grow(24.)):found[Vector2i(s.p.round())]=L.Landmark.called(s)
	var town=L.nearest_node(p)
	if town.is_empty() or town.size<4 or p.distance_to(town.p)>town.radius:return
	var big=L.Cityplan.grand_at(town,p)
	if not big.is_empty():found[Vector2i(big[1].round())]=big[0]

# Houses of the loaded chunks go on the map as soon as their square is seen.
func note(scene,p:Vector2):
	if hidden.size()>150:
		for k in hidden.keys():
			if not scene.chunks.has(k):hidden.erase(k)
	for k in scene.chunks:
		if scene.distance_to(k,p)>100.:continue
		if not hidden.has(k):
			if not scene.chunks[k].done:continue
			hidden[k]=scene.chunks[k].items.filter(func(i):return i.get("build")!=null).map(func(i):return [i.build.p,i.build.w,i.build.d,i.build.yaw])
		if hidden[k].is_empty():continue
		hidden[k]=hidden[k].filter(func(h):
			if not knows(h[0]):return true
			add_house(h)
			return false)

# On every sheet it touches: place, width and depth in half metres, and the turn.
func add_house(h:Array):
	var r=Vector2(h[1],h[2]).length()*.5
	var from=sheet_of(h[0]-Vector2(r,r))
	var to=sheet_of(h[0]+Vector2(r,r))
	for x in range(from.x,to.x+1):
		for y in range(from.y,to.y+1):
			var t=Vector2i(x,y)
			var q=((h[0]-Vector2(t)*SHEET+Vector2(64,64))*2.).round()
			if q.x<0. or q.y<0. or q.x>2047. or q.y>2047.:continue
			var code=int(q.x)|int(q.y)<<11|clampi(roundi(h[1]*2.),2,127)<<22|clampi(roundi(h[2]*2.),2,127)<<29|posmod(roundi(h[3]*128./TAU),128)<<36
			var list:PackedInt64Array=houses.get(t,PackedInt64Array())
			if list.has(code):continue
			list.append(code)
			houses[t]=list

static func house_from(code:int)->Array:
	return [Vector2(code&2047,code>>11&2047)*.5-Vector2(64,64),(code>>22&127)*.5,(code>>29&127)*.5,(code>>36&127)*TAU/128.]

# --- Paper ------------------------------------------------------------------------------

# 255 where nothing is known, with RIM squares of the neighbours all round.
func mask(t:Vector2i)->Image:
	var bytes=PackedByteArray()
	var wide=N+RIM*2
	bytes.resize(wide*wide)
	bytes.fill(255)
	for dx in range(-1,2):
		for dy in range(-1,2):
			var bits=seen.get(t+Vector2i(dx,dy))
			if bits==null:continue
			for x in (range(N-RIM,N) if dx<0 else (range(RIM) if dx>0 else range(N))):
				for y in (range(N-RIM,N) if dy<0 else (range(RIM) if dy>0 else range(N))):
					var i=x+y*N
					if bits[i>>3]>>(i&7)&1:bytes[x+dx*N+RIM+(y+dy*N+RIM)*wide]=0
	return Image.create_from_data(wide,wide,false,Image.FORMAT_L8,bytes)

const DEEP:=Color("2c6379")
const SHALLOW:=Color("5b9ca3")
const SAND:=Color("d8c08a")
const GRASS:=Color("93a064")
const WOOD:=Color("71864f")
const TREE:=Color("4c6741")
const FIELD:=Color("c4aa62")
const STEPPE:=Color("bda06f")
const BOG:=Color("6f7c55")
const ROCK:=Color("958f83")
const PALE:=Color("dde3e3")
const TOWN:=Color("b3a78f")
const ROOF:=Color("8e4a3a")
const EDGE:=Color("4a2f2a")
# Fill and rim of each road surface (land.gd): sand, dirt, gravel, paving.
const WAY:=[Color("cfae78"),Color("cdae7c"),Color("dccaa0"),Color("f0e6cf")]
const KERB:=Color("7d6a4e")

# One sheet without its houses. Runs on a worker; reads nothing but the seed.
static func draw(t:Vector2i)->Image:
	var from=Vector2(t)*SHEET
	var n=int(SHEET/STEP)+3
	var shore=PackedFloat32Array()
	var high=PackedFloat32Array()
	var woods=PackedFloat32Array()
	var base=PackedColorArray()
	for y in n:
		for x in n:
			# The middle of a sample is the middle of four pixels; one row more all round.
			var p=from+Vector2(x-.5,y-.5)*STEP
			var f=L.natural(p)
			var m=f[4]
			var dry=smoothstep(-.29,-.43,m)
			var wood=smoothstep(-.12,.14,m)*(1.-.75*f[3])
			var farm=smoothstep(-.08,-.24,m)*(1.-f[2])*smoothstep(50.,120.,f[5])*smoothstep(14.,40.,f[1])*(1.-dry)
			var town=L.urban(p)
			wood*=1.-.85*town
			farm*=1.-town
			var c=GRASS.lerp(FIELD,farm*.8).lerp(STEPPE,dry).lerp(WOOD,wood*.85).lerp(BOG,f[3]*.8).lerp(ROCK,smoothstep(.3,.8,f[2])*.75)
			c=c.lerp(PALE,smoothstep(262.,330.,L.chill_at(p,f[0],f[5]))*.8).lerp(TOWN,town*.7).lerp(SAND,1.-smoothstep(12.,28.,f[5]))
			# A river is drawn a little wider than it is, or it would break into dashes.
			shore.append(minf(f[5],L.river(p)-3.5))
			high.append(f[0])
			woods.append(wood if f[1]>16. else 0.)
			base.append(c)
	var land=PackedByteArray()
	land.resize(n*n*3)
	for y in n:
		for x in n:
			var i=x+y*n
			var c=base[i]
			if shore[i]<0.:c=SHALLOW.lerp(DEEP,smoothstep(0.,-60.,shore[i]))
			else:
				# Light from the upper left, as on every map.
				var a=high[maxi(0,x-1)+maxi(0,y-1)*n]
				var b=high[mini(n-1,x+1)+mini(n-1,y+1)*n]
				var s=clampf(1.+(b-a)*-.035,.7,1.22)
				c=Color(c.r*s,c.g*s,c.b*s)
			land[i*3]=clampi(int(c.r*255.),0,255)
			land[i*3+1]=clampi(int(c.g*255.),0,255)
			land[i*3+2]=clampi(int(c.b*255.),0,255)
	var img=Image.create_from_data(n,n,false,Image.FORMAT_RGB8,land)
	img.resize(n*4,n*4,Image.INTERPOLATE_BILINEAR)
	img=img.get_region(Rect2i(4,4,PX,PX))
	coastline(img,shore,base,n)
	# Single trees, thicker where the wood is thick.
	for y in range(1,n-1):
		for x in range(1,n-1):
			var wood=woods[x+y*n]
			if wood<.2:continue
			for k in 2:
				if L.hash2(t.x*N*2+x,t.y*N*2+y,900+k)>wood*.8:continue
				var at=Vector2i((x-1)*4+int(L.hash2(t.x*N*2+x,t.y*N*2+y,902+k)*4.),(y-1)*4+int(L.hash2(t.x*N*2+x,t.y*N*2+y,904+k)*4.))
				img.fill_rect(Rect2i(at,Vector2i(2,2)),TREE)
				img.fill_rect(Rect2i(at,Vector2i(1,1)),TREE.lightened(.18))
	roads(img,from)
	return img

# Pixel-sharp water's edge where a square of samples holds both.
static func coastline(img:Image,shore:PackedFloat32Array,base:PackedColorArray,n:int):
	for y in n-1:
		for x in n-1:
			var i=x+y*n
			var a=shore[i]
			var b=shore[i+1]
			var c=shore[i+n]
			var d=shore[i+n+1]
			var least=minf(minf(a,b),minf(c,d))
			if least>=0. or maxf(maxf(a,b),maxf(c,d))<0.:continue
			for v in 4:
				for u in 4:
					var q=Vector2i(x*4+u-2,y*4+v-2)
					if q.x<0 or q.y<0 or q.x>=PX or q.y>=PX:continue
					var w=lerpf(lerpf(a,b,(u+.5)*.25),lerpf(c,d,(u+.5)*.25),(v+.5)*.25)
					img.set_pixel(q.x,q.y,SAND if w>1.6 else (SAND.lerp(KERB,.45) if w>0. else SHALLOW))

static func roads(img:Image,from:Vector2):
	var found={}
	for x in range(-1,int(SHEET/L.BUCKET)+1):
		for y in range(-1,int(SHEET/L.BUCKET)+1):
			for s in L.segments_near(from+Vector2(x+.5,y+.5)*L.BUCKET):found[Vector4(s[0],s[1],s[2],s[3])]=s
	# All rims first, so that crossings stay open. Alleys are thinner.
	for rim in [true,false]:
		for s in found.values():
			var alley=s[12]>1. or s[8]>0. and s[6]!=L.PAVING
			var wide=(4 if s[8]==0. else 3) if not alley else 2
			# The main roads from town to town stand out from those of the villages.
			if s[8]==0. and (s[13]+s[14])*.5>2.5:wide=5
			if L.fast(int(s[11])):wide=8
			# Railways: a thin dark line with a gap every few metres.
			if L.rail(int(s[11])):
				if rim:continue
				var p0=(Vector2(s[0],s[1])-from)*.5
				var p1=(Vector2(s[2],s[3])-from)*.5
				var many=maxi(1,ceili(p0.distance_to(p1)))
				for k in many+1:
					var on=fmod(s[7]*.5+k,6.)<4.
					var q=p0.lerp(p1,k/float(many))
					img.fill_rect(Rect2i(roundi(q.x),roundi(q.y),2 if on else 1,2 if on else 1),EDGE)
				continue
			if rim and alley:continue
			if not rim:wide=maxi(1,wide-2)
			var a=(Vector2(s[0],s[1])-from)*.5
			var b=(Vector2(s[2],s[3])-from)*.5
			var steps=maxi(1,ceili(a.distance_to(b)))
			for k in steps+1:
				var q=a.lerp(b,k/float(steps))-Vector2(wide,wide)*.5
				img.fill_rect(Rect2i(roundi(q.x),roundi(q.y),wide,wide),KERB if rim else WAY[clampi(int(s[6]),0,3)])
	decks(img,from)

# Roads above roads, the lowest first, each with a dark rim over what it crosses.
static func decks(img:Image,from:Vector2):
	var F=L.flyovers()
	var by={}
	for o in F.within(Rect2(from,Vector2.ONE*SHEET).grow(12.),F.decks):
		var line=o[0]
		if not by.has(line.id):by[line.id]=[line,0.,[]]
		by[line.id][1]=maxf(by[line.id][1],line.hs[o[1]])
		by[line.id][2].append(o[1])
	var order=by.values()
	order.sort_custom(func(a,b):return a[1]<b[1] if a[1]!=b[1] else a[0].id<b[0].id)
	for q in order:
		var wide=8 if q[0].way=="fast" else 5
		for rim in [true,false]:
			var w=wide if rim else wide-2
			for k in q[2]:
				for i in 3:
					var p=(q[0].pts[k].lerp(q[0].pts[k+1],i*.5)-from)*.5-Vector2(w,w)*.5
					img.fill_rect(Rect2i(roundi(p.x),roundi(p.y),w,w),KERB if rim else WAY[3])

# One roof with a dark rim to the lower right.
static func stamp(img:Image,h:Array):
	var mid=h[0]*.5
	var half=Vector2(maxf(h[1]*.25,1.),maxf(h[2]*.25,1.))
	var r=half.length()+1.5
	var axis=Vector2.from_angle(-h[3])
	for y in range(maxi(0,floori(mid.y-r)),mini(PX,ceili(mid.y+r)+1)):
		for x in range(maxi(0,floori(mid.x-r)),mini(PX,ceili(mid.x+r)+1)):
			var q=(Vector2(x+.5,y+.5)-mid).rotated(-h[3])
			if absf(q.x)<half.x and absf(q.y)<half.y:img.set_pixel(x,y,ROOF if (q.y<0.)==(axis.x>0.) else ROOF.lightened(.14))
			elif absf((q-Vector2(.8,.8).rotated(-h[3])).x)<half.x and absf((q-Vector2(.8,.8).rotated(-h[3])).y)<half.y:img.set_pixel(x,y,EDGE)
