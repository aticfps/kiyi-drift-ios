extends Node3D
# What grows and lies about outdoors: sticks, brambles, rosehips, mushrooms, nuts, dry grass
# springs, stones and flint. list() decides it with the chunk, from the seed alone; this node draws what
# is near the walker and remembers what was taken.
const L=preload("res://world/land.gd")
const Batch=preload("res://world/batch.gd")
const Flora=preload("res://world/flora.gd")
enum {STICK,BRAMBLE,HIPS,MUSHROOM,NUTS,GRASS,SPRING,STONE,FLINT,EARS,TUBERS,NETTLE,YARROW,WORT,THYME,REED}
# item, how many, seconds to pick, days until it is back, days of the year it can be had.
const WHAT:=[
	{"name":"Dal","item":"stick","n":1,"secs":.8,"back":10.,"from":0.,"to":32.},
	{"name":"Böğürtlen","item":"berries","n":2,"secs":2.6,"back":2.5,"from":4.,"to":11.5,"thorn":.14},
	{"name":"Kuşburnu","item":"rosehip","n":2,"secs":2.6,"back":4.,"from":9.5,"to":23.,"thorn":.12},
	{"name":"Mantar","item":"mushroom","n":2,"secs":1.,"back":4.,"from":8.5,"to":16.,"from2":25.5,"to2":31.},
	{"name":"Ceviz","item":"walnut","n":2,"secs":1.8,"back":6.,"from":10.,"to":18.},
	{"name":"Kuru ot","item":"grass","n":2,"secs":1.,"back":5.,"from":0.,"to":32.},
	{"name":"Pınar","item":"","n":0,"secs":2.,"back":0.,"from":0.,"to":32.},
	{"name":"Taş","item":"stone","n":1,"secs":.8,"back":32.,"from":0.,"to":32.},
	{"name":"Çakmaktaşı","item":"flint","n":1,"secs":1.,"back":32.,"from":0.,"to":32.},
	{"name":"Başak","item":"wheat","n":1,"secs":3.,"back":28.,"from":4.,"to":15.},
	{"name":"Tarlada kalmış patates","item":"potato","n":2,"secs":2.6,"back":28.,"from":5.,"to":17.},
	{"name":"Isırgan","item":"nettle","n":2,"secs":1.4,"back":4.,"from":0.,"to":13.,"from2":24.5,"to2":32.,"sting":1},
	{"name":"Civanperçemi","item":"yarrow","n":2,"secs":1.4,"back":5.,"from":0.,"to":12.,"from2":29.,"to2":32.},
	{"name":"Sarı kantaron","item":"wort","n":2,"secs":1.4,"back":5.,"from":0.,"to":8.,"from2":30.,"to2":32.},
	{"name":"Kekik","item":"thyme","n":2,"secs":1.4,"back":5.,"from":0.,"to":14.,"from2":26.5,"to2":32.},
	{"name":"Saz","item":"reed","n":3,"secs":1.6,"back":6.,"from":0.,"to":32.}]
const REACH:=27.
const MANY:=150

var world
var climate
# How burnt a place is (life/blaze.gd); null in free driving.
var burnt=null
var plants=[]
var fruits=[]
# chunk -> {number: day it was taken}
var taken={}
# What stands near: [kind, point, angle, size, chill, chunk, number].
var near=[]
var seen:=Vector2(1e9,1e9)
var seen_version:=-1
var seen_day:=-1.

# --- Deciding ---------------------------------------------------------------------------

# Runs on the chunk's worker thread. Uses its own dice: the world itself does not change.
static func list(chunk)->Array:
	var out=[]
	var dice=RandomNumberGenerator.new()
	dice.seed=hash(Vector3i(chunk.key.x,chunk.key.y,L.SEED^7919))
	var add=func(kind:int,p:Vector2,size:float):
		# The height is worked out here too: asked on the main thread it would be felt.
		if out.size()<90 and chunk.inside(p):out.append([kind,p,dice.randf()*TAU,size,chunk.near(p)[2],L.y(p)])
	for t in chunk.trees:
		var roll=dice.randf()
		var away=Vector2.from_angle(dice.randf()*TAU)
		if roll<.2:add.call(STICK,t[0]+away*dice.randf_range(.8,2.3),dice.randf_range(.85,1.2))
		elif t[5]==Flora.BROAD and t[7] in [Flora.USUAL,Flora.BEECH,Flora.PLANE,Flora.MAPLE] and roll<.3:add.call(NUTS,t[0]+away*dice.randf_range(.7,1.5),1.)
	# Dry branches lie around a trunk that came down.
	for o in chunk.logs:
		for k in 2:add.call(STICK,o[0]+o[1]*o[2]*dice.randf()+Vector2(-o[1].y,o[1].x)*(.75 if k==0 else -.75)*dice.randf_range(.9,1.5),dice.randf_range(.9,1.25))
	for i in 26:
		var p=chunk.origin+Vector2(dice.randf(),dice.randf())*chunk.SIZE
		var roll=dice.randf()
		var size=dice.randf_range(.8,1.2)
		var s=chunk.near(p)
		if minf(s[1],s[10])<4. or absf(s[7])<7. or chunk.on_forecourt(p):continue
		var town=L.nearest_node(p)
		if not town.is_empty() and p.distance_to(town.p)<town.radius:continue
		var blocked=false
		for o in chunk.solids:
			if absf(o.x-p.x)<o.z+.8 and absf(o.y-p.y)<o.z+.8:
				blocked=true
				break
		if blocked:continue
		var woods=s[3]
		if roll<.05:
			# One spring to a few chunks, on gentle ground.
			if absf(L.y(p+Vector2(.8,0))-L.y(p-Vector2(.8,0)))<.3 and dice.randf()<.24 and s[2]<330.:add.call(SPRING,p,1.)
		elif roll<.3:
			if woods>.15 and woods<.8 and s[2]<285.:add.call(BRAMBLE,p,size)
		elif roll<.42:
			if woods<.6 and s[2]>170. and s[2]<310.:add.call(HIPS,p,size)
		elif roll<.66:
			if woods>.45 and s[2]<300.:
				for k in dice.randi_range(1,3):add.call(MUSHROOM,p+Vector2.from_angle(k*2.1)*dice.randf_range(.4,1.6),size)
		elif s[4]<.4 and s[2]<310.:add.call(GRASS,p,size)
	# Fields nobody harvested sow themselves again.
	if chunk.crops.size()>2 and chunk.crops[2]!="orchard":
		var wheat=chunk.crops[2]=="wheat"
		for i in (9 if wheat else 6):
			var p=chunk.crops[0]+Vector2(dice.randf_range(chunk.crops[3]+1.,13.),dice.randf_range(-7.5,8.)).rotated(chunk.crops[1])
			if not chunk.solids.any(func(o):return Vector2(o.x,o.y).distance_to(p)<o.z+.5):add.call(EARS if wheat else TUBERS,p,dice.randf_range(.9,1.15))
	# Stones lie anywhere; flint is rarer and likes slopes, where the ground has slipped.
	for i in 9:
		var p=chunk.origin+Vector2(dice.randf(),dice.randf())*chunk.SIZE
		var flint=i>5
		var chance=dice.randf()
		var size=dice.randf_range(.85,1.2)
		var s=chunk.near(p)
		if minf(s[1],s[10])<3. or absf(s[7])<5. or chunk.on_forecourt(p):continue
		if flint and chance>.2+.9*L.slope(p).length():continue
		if not flint and chance>.72:continue
		var town=L.nearest_node(p)
		if not town.is_empty() and p.distance_to(town.p)<town.radius:continue
		var blocked=false
		for o in chunk.solids:
			if absf(o.x-p.x)<o.z+.5 and absf(o.y-p.y)<o.z+.5:
				blocked=true
				break
		if not blocked:add.call(FLINT if flint else STONE,p,size)
	herbs(chunk,out)
	return out

# Added after everything else, with dice of their own: what was taken is kept by number.
static func herbs(chunk,out:Array):
	var dice=RandomNumberGenerator.new()
	dice.seed=hash(Vector3i(chunk.key.x,chunk.key.y,L.SEED^4127))
	var free=func(p:Vector2)->bool:
		if not chunk.inside(p) or chunk.on_forecourt(p) or chunk.solids.any(func(o):return absf(o.x-p.x)<o.z+.6 and absf(o.y-p.y)<o.z+.6):return false
		var town=L.nearest_node(p)
		return town.is_empty() or p.distance_to(town.p)>=town.radius
	for i in 14:
		var p=chunk.origin+Vector2(dice.randf(),dice.randf())*chunk.SIZE
		var roll=dice.randf()
		var many=dice.randi_range(2,4)
		var s=chunk.near(p)
		if minf(s[1],s[10])<3. or absf(s[7])<4.5:continue
		# Nettle where the ground is rich and damp, thyme and wort on dry sunny slopes.
		var kind=-1
		if roll<.3:
			if s[2]<240. and (s[3]>.2 or minf(s[1],s[10])<30.) and s[4]<.35:kind=NETTLE
		elif roll<.52:
			if s[3]<.55 and s[4]<.35 and s[2]<300.:kind=YARROW
		elif roll<.7:
			if s[3]<.4 and s[4]<.45 and s[2]<280.:kind=WORT
		elif roll<.88:
			if s[3]<.4 and (s[2]>60. or s[4]>.15):kind=THYME
		if kind<0:continue
		for k in many:
			var q=p+Vector2.from_angle(k*2.4+roll*9.)*(0. if k==0 else dice.randf_range(.5,1.5))
			if free.call(q):out.append([kind,q,dice.randf()*TAU,dice.randf_range(.8,1.2),chunk.near(q)[2],L.y(q)])
	# Reeds along still fresh water.
	var beds=0
	for i in chunk.N:
		for j in chunk.N:
			var s=chunk.at(i,j)
			var wet=minf(s[1],s[10])
			if wet<.15 or wet>2.6 or absf(s[7])<5. or dice.randf()>.34 or beds>15:continue
			var p=chunk.origin+Vector2(i+dice.randf_range(-.4,.4),j+dice.randf_range(-.4,.4))*chunk.STEP
			var away=L.dist(p)
			if away<.1 or away>2.8 or L.salty(p) or not free.call(p):continue
			beds+=1
			out.append([REED,p,dice.randf()*TAU,dice.randf_range(.85,1.2),chunk.near(p)[2],L.y(p)])

static func ripe(kind:int,day:float)->bool:
	var w=WHAT[kind]
	var y=fposmod(day,32.)
	return (y>=w.from and y<w.to) or (w.has("from2") and y>=w.from2 and y<w.to2)

# Lying low under the snow: a third of the sticks still stick out.
static func buried(kind:int,number:int,snow:float)->bool:
	if kind in [BRAMBLE,HIPS,SPRING,REED]:return false
	if kind==STICK:return snow>12. and number%3!=0
	if kind in [STONE,FLINT]:return snow>7. and number%4!=0
	return snow>4.

func gone(chunk:Vector2i,number:int,kind:int,day:float)->bool:
	var list_of=taken.get(chunk)
	if list_of==null or not list_of.has(number):return false
	return day-list_of[number]<WHAT[kind].back

# --- Drawing ----------------------------------------------------------------------------

func setup(game):
	world=game.scene
	climate=game.climate
	for kind in WHAT.size():
		plants.append(sheet(plant(kind),game.scene.mat,kind in [BRAMBLE,HIPS]))
		fruits.append(sheet(fruit(kind),game.scene.mat,false) if kind in [BRAMBLE,HIPS] else null)
	hide()

func sheet(b,mat,shadow:bool)->MultiMesh:
	var m=MultiMesh.new()
	m.transform_format=MultiMesh.TRANSFORM_3D
	# The compatibility renderer reads nonsense for the colour unless it is there.
	m.use_colors=true
	m.use_custom_data=true
	m.mesh=b.mesh()
	m.instance_count=MANY
	m.visible_instance_count=0
	for i in MANY:m.set_instance_color(i,Color.WHITE)
	var node=MultiMeshInstance3D.new()
	node.multimesh=m
	node.material_override=mat
	if not shadow:node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return m

# Built around the origin. Chill below 0 tells the shader to take the instance's own.
static func plant(kind:int):
	var b=Batch.new()
	b.chill=-1.
	var dice=RandomNumberGenerator.new()
	dice.seed=31+kind
	match kind:
		STICK:
			b.tag=Vector2(5.,.2)
			var bark=Color("6b4c33")
			b.rod(Vector3(-.52,.05,.04),Vector3(.5,.07,-.05),.034,bark,5,.022)
			b.rod(Vector3(.12,.06,-.02),Vector3(.38,.16,.2),.018,bark*1.1,4,.01)
			b.rod(Vector3(-.3,.04,.22),Vector3(.28,.05,-.24),.026,bark*.85,5,.016)
		BRAMBLE,HIPS:
			var leaf=Color("4f6b38") if kind==BRAMBLE else Color("6f7b45")
			b.tag=Vector2(0.,.4)
			for i in 9:
				var out=Vector2.from_angle(i*TAU/9.+dice.randf_range(-.3,.3))
				var reach=dice.randf_range(.4,.75)
				var top=Vector3(out.x*reach*.6,dice.randf_range(.55,1.) if kind==HIPS else dice.randf_range(.4,.72),out.y*reach*.6)
				b.rod(Vector3(out.x*.06,-.05,out.y*.06),top,.018,Color("5a3b2c"),4,.012,false)
				b.rod(top,Vector3(out.x*reach,top.y*.55,out.y*reach),.012,Color("6d4836"),4,.006,false)
			b.tag=Vector2(Flora.LEAVES,.35 if kind==BRAMBLE else .7)
			for i in (30 if kind==BRAMBLE else 20):
				var a=dice.randf()*TAU
				var r=sqrt(dice.randf())*.72
				var y=(dice.randf_range(.12,.75) if kind==BRAMBLE else dice.randf_range(.35,1.05))*(1.-.35*r)
				var c=Vector3(cos(a)*r,y,sin(a)*r)
				var x=Vector3(cos(a+1.3),dice.randf_range(-.2,.3),sin(a+1.3))*.15
				var z=Vector3(cos(a),dice.randf_range(-.4,.1),sin(a))*.17
				var tone=leaf*dice.randf_range(.8,1.2)
				Flora.face(b,c-x-z,c+x-z,c+z,tone,Vector3.UP)
				Flora.face(b,c-x,c+z*1.2,c+x*1.3,tone*.92,Vector3.UP)
		MUSHROOM:
			for q in [[0.,0.,1.],[.17,.09,.72],[-.12,.15,.55]]:
				var c=Vector3(q[0],0,q[1])
				b.rod(c,c+Vector3.UP*.13*q[2],.03*q[2],Color("e6dcc6"),6,.024*q[2],false)
				b.rod(c+Vector3.UP*.12*q[2],c+Vector3.UP*.2*q[2],.095*q[2],Color("b06a3c"),8,.03*q[2])
		NUTS:
			for i in 7:
				var a=i*2.4
				var c=Vector3(cos(a),0,sin(a))*(.07+.055*i)+Vector3.UP*.03
				b.rod(c-Vector3.UP*.035,c+Vector3.UP*.035,.045,Color("8a6238") if i%3 else Color("6c7a3a"),6,.03)
		GRASS:
			b.tag=Vector2(Flora.GRASS,.5)
			for i in 15:
				var a=i*2.399
				var out=Vector3(cos(a),0,sin(a))
				var side=out.cross(Vector3.UP)*.03
				var foot=out*.1*sqrt(i/4.)
				var tip=foot+out*dice.randf_range(.1,.34)+Vector3.UP*dice.randf_range(.45,.78)
				b.tri(foot-side,foot+side,tip,Color("cdb877")*dice.randf_range(.82,1.08))
		EARS:
			b.tag=Vector2(5.,.2)
			for i in 14:
				var a=i*2.399
				var foot=Vector3(cos(a),0,sin(a))*.05*sqrt(i)
				var top=foot*1.7+Vector3.UP*dice.randf_range(.8,1.05)
				var side=Vector3(-sin(a),0,cos(a))*.016
				b.tri(foot-side,foot+side,top,Color("dcb65f"))
				b.tri(foot+side,foot-side,top,Color("c9a24f"))
				b.box(top+Vector3(0,.05,0),Vector3(.035,.14,.035),Color("ecc76c")*dice.randf_range(.9,1.05))
		TUBERS:
			b.tag=Vector2(5.,.2)
			for i in 12:
				var a=i*2.399
				var out=Vector3(cos(a),0,sin(a))
				var side=Vector3(-sin(a),0,cos(a))*.07
				var y=dice.randf_range(.12,.34)
				b.quad(out*.05+Vector3.UP*(y+.03),out*.17+side+Vector3.UP*y,out*.31+Vector3.UP*(y-.07),out*.17-side+Vector3.UP*y,Color("55803a")*dice.randf_range(.85,1.12))
				b.quad(out*.05+Vector3.UP*(y+.03),out*.17-side+Vector3.UP*y,out*.31+Vector3.UP*(y-.07),out*.17+side+Vector3.UP*y,Color("476d31"))
			for i in 3:b.box(Vector3(cos(i*2.1)*.2,.04,sin(i*2.1)*.2),Vector3(.1,.07,.08),Color("b98f5c"),Basis(Vector3.UP,i*1.3))
		NETTLE:
			for i in 7:
				var a=i*2.399
				var foot=Vector3(cos(a),0,sin(a))*.07*sqrt(i)
				var h=dice.randf_range(.45,.75)
				b.tag=Vector2(Flora.GRASS,.5)
				b.rod(foot,foot*1.3+Vector3.UP*h,.012,Color("5a7a3c"),4,.008,false)
				for k in 4:
					for s in 2:
						var out=Vector3(cos(a+k*1.57+s*PI),0,sin(a+k*1.57+s*PI))
						var y=h*(.35+.2*k)
						var side=out.cross(Vector3.UP)*(.055-.008*k)
						var c=foot*1.2+Vector3.UP*y
						b.tri(c-side+out*.05,c+side+out*.05,c+out*(.19-.025*k)-Vector3.UP*.03,Color("46753a")*dice.randf_range(.85,1.15))
						b.tri(c+side+out*.05,c-side+out*.05,c+out*.01,Color("3d6833"))
		YARROW,WORT,THYME:
			b.tag=Vector2(Flora.GRASS,.4)
			var low=kind==THYME
			for i in (16 if low else 8):
				var a=i*2.399
				var foot=Vector3(cos(a),0,sin(a))*(.06 if low else .05)*sqrt(i)
				var h=dice.randf_range(.1,.17) if low else dice.randf_range(.38,.62)
				var top=foot*1.5+Vector3.UP*h
				b.rod(foot,top,.01,Color("63744a") if not low else Color("6f6a4a"),3,.007,false)
				var side=Vector3(-sin(a),0,cos(a))
				for k in (2 if low else 3):
					var y=h*(.3+.22*k)
					var c=foot*1.2+Vector3.UP*y
					b.tri(c-side*.02,c+side*.02,c+(side if k%2 else -side)*.11+Vector3.UP*.05,Color("5f7d48") if not low else Color("6c8a5c"))
				if kind==YARROW:b.rod(top,top+Vector3.UP*.025,.03,Color("d9d6c0"),7,.075)
				elif kind==WORT:
					for k in 3:b.box(top+Vector3(cos(k*2.1+a)*.04,.01+.02*k,sin(k*2.1+a)*.04),Vector3(.05,.03,.05),Color("f0c62e")*dice.randf_range(.9,1.05),Basis(Vector3.UP,k*1.1))
				else:b.box(top+Vector3.UP*.015,Vector3(.045,.05,.045),Color("b98ac4")*dice.randf_range(.85,1.1),Basis(Vector3.UP,a))
		REED:
			b.tag=Vector2(Flora.GRASS,.6)
			for i in 17:
				var a=i*2.399
				var foot=Vector3(cos(a),0,sin(a))*.085*sqrt(i)
				var h=dice.randf_range(1.05,1.75)
				var tip=foot*1.35+Vector3(dice.randf_range(-.08,.08),h,dice.randf_range(-.08,.08))
				var tone=Color("9aa055").lerp(Color("c9b36f"),dice.randf())
				b.rod(foot-Vector3.UP*.1,tip,.014,tone,3,.008,false)
				var side=Vector3(-sin(a),0,cos(a))*.022
				var mid=foot.lerp(tip,.45)
				b.tri(mid-side,mid+side,mid+Vector3(cos(a),0,sin(a))*.26+Vector3.UP*.42,tone*.92)
				if i%2==0:b.rod(tip-Vector3.UP*.02,tip+Vector3.UP*.17,.026,Color("7a5638")*dice.randf_range(.9,1.15),5,.018)
		STONE:
			lump(b,dice,Vector3(.0,.07,.0),.17,Color("8f8d84"))
			lump(b,dice,Vector3(.2,.03,.1),.08,Color("83817a"))
		FLINT:
			# Dark glassy pieces with a chalky rind.
			for q in [[-.02,.06,0.,.13,"3d4650"],[.17,.04,.08,.09,"4b545c"],[-.15,.03,.12,.07,"d8d2bf"]]:
				lump(b,dice,Vector3(q[0],q[1],q[2]),q[3],Color(q[4]))
		SPRING:
			for i in 9:
				var a=i*TAU/9.
				var r=dice.randf_range(.15,.27)
				lump(b,dice,Vector3(cos(a)*.78,.05,sin(a)*.78),r,Color("8b8d86")*dice.randf_range(.85,1.1))
			lump(b,dice,Vector3(-.2,.3,-.85),.42,Color("83857e"))
			b.tag=Vector2(0.,0.)
			for i in 12:
				var a=i*TAU/12.
				var c=(i+1)*TAU/12.
				var u=Vector3(cos(a),0,sin(a))
				var v=Vector3(cos(c),0,sin(c))
				var y=Vector3.UP*.09
				b.tri(y,v*.46+y,u*.46+y,Color("2c6076"))
				b.quad(u*.46+y,v*.46+y,v*.74+y,u*.74+y,Color("437f92"))
			for q in [[-.12,-.2,.2],[.22,.1,.14],[-.3,.24,.12]]:
				b.quad(Vector3(q[0]-q[2],.1,q[1]),Vector3(q[0]-q[2]*.6,.1,q[1]+.03),Vector3(q[0]+q[2],.1,q[1]+.02),Vector3(q[0]+q[2]*.5,.1,q[1]-.02),Color("9fcbd3"))
			b.quad(Vector3(-.26,.1,-.42),Vector3(-.12,.1,-.42),Vector3(-.13,.36,-.6),Vector3(-.25,.36,-.6),Color("a9d6dc"))
	return b

static func lump(b,dice:RandomNumberGenerator,c:Vector3,r:float,col:Color):
	var s=Flora.sphere(0)
	b.tag=Vector2(Flora.ROCK,dice.randf())
	var pts=[]
	for v in s[0]:pts.append(c+v*r*Vector3(1.15,.8,1.)*dice.randf_range(.82,1.15))
	for f in s[1]:
		var m=(pts[f[0]]+pts[f[1]]+pts[f[2]])/3.
		Flora.face(b,pts[f[0]],pts[f[1]],pts[f[2]],col*dice.randf_range(.9,1.1),m-c)

static func fruit(kind:int):
	var b=Batch.new()
	b.chill=-1.
	var dice=RandomNumberGenerator.new()
	dice.seed=77+kind
	for i in 16:
		var a=dice.randf()*TAU
		var r=.2+.5*dice.randf()
		var y=(dice.randf_range(.3,.8) if kind==BRAMBLE else dice.randf_range(.45,1.1))*(1.-.25*r)
		b.box(Vector3(cos(a)*r,y,sin(a)*r),Vector3.ONE*(.07 if kind==BRAMBLE else .06),(Color("3a1f3f") if i%4 else Color("8e2f3a")) if kind==BRAMBLE else Color("d5402a"))
	return b

# Once in a while: what is near, and what of it is still there.
func refresh(p:Vector2,force:=false):
	var day=climate.time
	if not force and seen.distance_squared_to(p)<36. and seen_version==world.version and absf(day-seen_day)<.02:return
	seen=p
	seen_version=world.version
	seen_day=day
	near.clear()
	var counts=[]
	var loaded=[]
	counts.resize(WHAT.size())
	loaded.resize(WHAT.size())
	counts.fill(0)
	loaded.fill(0)
	for k in world.chunks:
		if world.distance_to(k,p)>REACH or not world.chunks[k].has("finds"):continue
		var finds=world.chunks[k].finds
		for n in finds.size():
			var f=finds[n]
			if absf(f[1].x-p.x)>REACH or absf(f[1].y-p.y)>REACH:continue
			var kind=f[0]
			var left=ripe(kind,day) and not gone(k,n,kind,day)
			var bush=kind in [BRAMBLE,HIPS,SPRING]
			if not left and not bush:continue
			if burnt!=null and not kind in [SPRING,STONE,FLINT] and burnt.call(f[1])>.3:continue
			if buried(kind,n,climate.snow_over(f[4])):continue
			if counts[kind]>=MANY:continue
			var at=Transform3D(Basis(Vector3.UP,f[2]).scaled(Vector3.ONE*f[3]),Vector3(f[1].x,f[5],f[1].y))
			var tint=Color(f[4],0,0,0)
			plants[kind].set_instance_transform(counts[kind],at)
			plants[kind].set_instance_custom_data(counts[kind],tint)
			counts[kind]+=1
			if left and fruits[kind]!=null:
				fruits[kind].set_instance_transform(loaded[kind],at)
				fruits[kind].set_instance_custom_data(loaded[kind],tint)
				loaded[kind]+=1
			if left:near.append([kind,f[1],f[2],f[3],f[4],k,n])
	for kind in WHAT.size():
		plants[kind].visible_instance_count=counts[kind]
		if fruits[kind]!=null:fruits[kind].visible_instance_count=loaded[kind]

# The nearest thing within an arm's length, or empty.
func at_hand(p:Vector2,reach:=1.35)->Array:
	var best=[]
	var least=reach
	for f in near:
		var d=f[1].distance_to(p)-(.5 if f[0] in [BRAMBLE,HIPS,SPRING] else (.2 if f[0]==REED else 0.))
		if d<least:
			least=d
			best=f
	return best

func take(f:Array):
	if not taken.has(f[5]):taken[f[5]]={}
	taken[f[5]][f[6]]=snappedf(climate.time,.001)
	refresh(seen,true)

# Forget what has long grown back, so the save stays small.
func prune():
	for k in taken.keys():
		for n in taken[k].keys():
			if climate.time-taken[k][n]>33.:taken[k].erase(n)
		if taken[k].is_empty():taken.erase(k)
