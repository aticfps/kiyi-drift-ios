extends "res://world/relics.gd"
# The way into a town: a board with the last word its people had for a stranger, and what
# lies around it (world/chronicle.gd). +Z faces who comes in, +X leads away from the road.
const Chronicle=preload("res://world/chronicle.gd")
const Tale=preload("res://life/tale.gd")
const PAINT:={"evacuation":"2f5d80","spread":"7a2420","quarantine":"8d2a20","scarcity":"3b3a35","conflict":"6e1f1a","disaster":"3a4a4c","defence":"5a1c16","migration":"3d4a2c"}
const ROOM:=5.2

static func along(chunk):
	var middle=chunk.origin+Vector2.ONE*32.
	var town=L.nearest_node(middle)
	if town.is_empty() or middle.distance_to(town.p)>town.radius+175.:return
	var o=Chronicle.board(town)
	if o.is_empty() or not Rect2(chunk.origin,Vector2.ONE*64.).grow(ROOM+3.).has_point(o.p):return
	chunk.forecourts.append(Vector3(o.p.x,o.p.y,ROOM))
	chunk.views.append([o.p,3.4])
	if chunk.inside(o.p):put_up(chunk,o)

static func put_up(chunk,o:Dictionary):
	var town=o.town
	var tale=Chronicle.of(town).tale
	var rng=RandomNumberGenerator.new()
	rng.seed=hash(Vector3i(town.cell.x,town.cell.y,L.SEED+7420))
	var s=new(chunk,o.p,o.yaw)
	s.b.tag.y=.8
	s.painted(rng,Tale.get_("notice")[tale][0],Color(PAINT[tale]),tale=="disaster")
	s.call("of_"+tale,rng)
	# All of it follows the slope.
	var lean=Chronicle.lean_at(o.p,o.yaw)
	for i in range(s.start,s.b.verts.size()):
		var v=s.b.verts[i]
		s.b.verts[i].y+=v.x*lean.x+v.z*lean.y
	s.finish()

# Planks on two posts, painted on both sides: it is read coming and going.
func painted(rng:RandomNumberGenerator,word:String,ink:Color,leans:bool):
	var from=b.verts.size()
	var wide=maxf(1.7,(word.length()*4+4)*.075)
	var rot=Basis(Vector3.BACK,-.13 if leans else rng.randf_range(-.03,.03))
	for x in [-wide*.46,wide*.46]:box(x,.95,0,.11,1.9,.1,WOOD*.75,rot)
	for k in 4:box(0,1.02+k*.25,0,wide,.23,.05,Color("a8957a")*rng.randf_range(.8,1.02),rot)
	for side in 2:
		var at=b.verts.size()
		# Whitewash under the word, so that it can be read from the road.
		Sign.panel(b,0.,1.42,.056,wide*.94,.56,Color("cfc6ae"))
		Sign.text(b,0.,1.42,.065,word,.075,ink)
		# What is older has faded: hours, names, a tally under the word.
		for k in 3:Sign.panel(b,-wide*.36+k*.17,1.08,.06,.05,.13,Color(ink.lightened(.25),1.))
		Sign.panel(b,wide*.16,1.08,.06,wide*.42,.045,ink.lightened(.3))
		b.place(at,Vector3.ZERO,Basis(Vector3.UP,PI*side)*(rot if side==0 else rot.inverse()),Vector3.ZERO)
	loose(from,"stall",0,0,[[-wide*.46,0.,.16],[wide*.46,0.,.16]],1.9)

func sacks(x,z,n:int,rng:RandomNumberGenerator,col:=Color("9a8a68")):
	var from=b.verts.size()
	for j in 2:
		for m in n-j:box(x+rng.randf_range(-.05,.05),.17+j*.32,z+(m-(n-j-1)*.5)*.78,.6,.31,.75,col*rng.randf_range(.86,1.08))
	var discs=[]
	for m in n:discs.append([x,z+(m-(n-1)*.5)*.78,.4])
	loose(from,"sandbags",x,z,discs,.8)

func crate(x,z,turn:float,open:=false):
	var from=b.verts.size()
	var rot=Basis(Vector3.UP,turn)*(Basis(Vector3.BACK,1.4) if open else Basis.IDENTITY)
	box(x,.27,z,.74,.5,.54,Color("9b8058"),rot)
	box(x,.27,z,.76,.07,.56,Color("6f5a3c"),rot)
	if open:box(x-.3,.27,z,.16,.38,.4,Color("2b2620"),Basis(Vector3.UP,turn))
	loose(from,"crate",x,z,[[x,z,.42]],.5)

# Somebody lies under a sheet, a stone on each corner.
func sheet(x,z,turn:float):
	var rot=Basis(Vector3.UP,turn)
	box(x,.13,z,1.78,.24,.62,Color("b9b3a3"),rot)
	var head=rot*Vector3(.62,0,0)
	box(x+head.x,.24,z+head.z,.3,.14,.36,Color("c4beae"),rot)
	for q in [Vector3(.86,.06,.34),Vector3(-.86,.06,.34),Vector3(.86,.06,-.34),Vector3(-.86,.06,-.34)]:
		var c=rot*q
		box(x+c.x,.07,z+c.z,.16,.13,.14,Color("7d776c"),rot)

func of_evacuation(rng:RandomNumberGenerator):
	# The queue is still there, in bags.
	for k in 7:bag(1.5+rng.randf_range(-.15,.15),-1.-k*.72,[RED,BLUE,WOOD,GOLD,MOSS][rng.randi_range(0,4)].lerp(Color("7d776c"),.35))
	chair(2.7,-2.2,BLUE.lerp(Color("8a8472"),.5))
	chair(2.8,-3.4,WOOD)
	litter(rng,3.2,14)

func of_spread(rng:RandomNumberGenerator):
	for k in 3:sheet(2.5,-1.2-k*1.15,rng.randf_range(-.12,.12))
	# Clothes and bedding, burnt.
	box(1.2,.03,1.9,1.7,.05,1.4,Color("1d1a18"))
	for k in 6:box(1.2+rng.randf_range(-.6,.6),.1,1.9+rng.randf_range(-.5,.5),.4,.14,.3,Color("2b2725").lightened(rng.randf()*.12),Basis(Vector3.UP,rng.randf()*TAU))
	litter(rng,2.8,6)

func of_quarantine(rng:RandomNumberGenerator):
	tent(3.,-2.6,Color("c8c6bb"),rng.randf()<.4)
	# The line: posts and wire, and what was left before it.
	for k in 4:
		b.rod(Vector3(1.4+k*1.1,0,1.5),Vector3(1.4+k*1.1,1.15,1.5),.05,Color("6b6258"),5)
		if k<3:for h in [.45,.8,1.1]:b.rod(Vector3(1.4+k*1.1,h,1.5),Vector3(2.5+k*1.1,h-.05,1.5),.016,Color("4a4642"),3)
		hit(1.4+k*1.1,1.5,.2,1.1)
	for k in 3:hit(1.95+k*1.1,1.5,.2,1.1)
	for k in 3:crate(1.7+k*.95,2.5+rng.randf_range(-.2,.2),rng.randf()*.6,k==1)
	litter(rng,3.,6)

func of_scarcity(rng:RandomNumberGenerator):
	box(2.3,.76,-1.7,2.1,.08,.85,WOOD)
	for x in [1.4,3.2]:
		box(x,.37,-1.7,.09,.74,.7,WOOD*.8)
		hit(x,-1.7,.42,.8)
	hit(2.3,-1.7,.42,.8)
	# A pair of scales with nothing in them.
	b.rod(Vector3(2.3,.8,-1.7),Vector3(2.3,1.2,-1.7),.03,INK,5)
	b.rod(Vector3(2.,1.18,-1.7),Vector3(2.6,1.22,-1.7),.025,INK,4)
	for x in [2.,2.6]:b.rod(Vector3(x,.98,-1.7),Vector3(x,1.,-1.7),.14,Color("8a8f8c"),9)
	for k in 3:crate(1.5+k*1.,-.5+rng.randf_range(-.2,.2),rng.randf()*TAU,true)
	for k in 4:box(1.6+k*.6,.04,.9+rng.randf_range(-.3,.3),.62,.05,.44,Color("a99a78")*rng.randf_range(.85,1.05),Basis(Vector3.UP,rng.randf()*TAU))
	litter(rng,2.8,5)

func of_conflict(rng:RandomNumberGenerator):
	# Doors, a table and tyres piled up; what was fired at it is in the wood.
	for k in 3:
		var from=b.verts.size()
		var z=-1.3-k*1.05
		box(1.7,.55,z,.12,1.1,1.,[WOOD,Color("6d7a72"),Color("8a7a66")][k],Basis(Vector3.BACK,rng.randf_range(-.25,.25)))
		for m in 3:box(1.62,.4+m*.22,z-.3+m*.27,.06,.05,.05,INK)
		loose(from,"barrier",1.7,z,[[1.7,z,.46]],1.1)
	for k in 4:
		var q=Vector2(2.6+(k%2)*.72,-1.4-(k/2)*.8)
		for j in 2:b.rod(Vector3(q.x,.02+j*.22,q.y),Vector3(q.x,.22+j*.22,q.y),.34,INK,10)
		hit(q.x,q.y,.34,.5)
	for k in 9:box(rng.randf_range(.6,3.4),.03,rng.randf_range(.4,2.),.07,.03,.03,GOLD,Basis(Vector3.UP,rng.randf()*TAU))
	litter(rng,2.8,4)

func of_disaster(rng:RandomNumberGenerator):
	# Whatever the water laid down here when it was tired of carrying it.
	box(1.8,.05,-1.2,3.6,.1,3.8,Color("6a5a44"),Basis(Vector3.UP,.2))
	for k in 9:
		var a=Vector3(rng.randf_range(.6,2.2),.12+k*.05,rng.randf_range(-2.8,.2))
		b.rod(a,a+Vector3(rng.randf_range(.8,1.7),rng.randf_range(-.05,.3),rng.randf_range(-.9,.9)),.05+rng.randf()*.05,Color("6f6252")*rng.randf_range(.8,1.1),5)
	hit(1.9,-1.3,1.1,.5)
	box(3.1,.5,.7,.62,1.,.6,Color("b8b6ac"),Basis(Vector3.BACK,.5))
	hit(3.1,.7,.5,.9)
	chair(1.,1.7,WOOD*.8)

func of_defence(rng:RandomNumberGenerator):
	sacks(1.6,-1.9,3,rng)
	for k in 4:
		var x=2.3+k*.55
		b.rod(Vector3(x,0,-.3),Vector3(x+.1,1.25,1.),.07,Color("7a6547")*rng.randf_range(.85,1.1),5,.015)
		hit(x,.3,.32,1.)
	# The bell that was to call them.
	var from=b.verts.size()
	b.rod(Vector3(3.3,0,-2.4),Vector3(3.3,2.3,-2.4),.08,WOOD*.8,6)
	b.rod(Vector3(3.3,2.25,-2.4),Vector3(2.7,2.25,-2.4),.05,WOOD*.8,5)
	b.rod(Vector3(2.75,1.82,-2.4),Vector3(2.75,2.12,-2.4),.19,Color("a5823c"),9,.08)
	loose(from,"stall",3.3,-2.4,[[3.3,-2.4,.16]],2.3)
	for k in 7:box(rng.randf_range(.8,3.4),.03,rng.randf_range(1.2,2.4),.07,.03,.03,GOLD,Basis(Vector3.UP,rng.randf()*TAU))

func of_migration(rng:RandomNumberGenerator):
	# A cairn, a ribbon for every family that passed it.
	for k in 14:
		var h=k/14.
		var r=(1.-h)*.62
		var a=k*2.4
		box(1.9+cos(a)*r,.14+h*.95,-1.6+sin(a)*r,.4,.28,.34,Color("8f897c")*rng.randf_range(.85,1.08),Basis(Vector3.UP,a))
	hit(1.9,-1.6,.75,1.1)
	b.rod(Vector3(1.9,.8,-1.6),Vector3(1.95,2.1,-1.6),.035,WOOD,4)
	for k in 6:box(1.95+.16*(1. if k%2 else -1.),1.3+k*.13,-1.6,.32,.07,.03,[RED,BLUE,GOLD,IVORY,MOSS][k%5],Basis(Vector3.BACK,.3 if k%2 else -.3))
	var from=b.verts.size()
	box(3.2,.5,1.,1.5,.09,.9,WOOD)
	for z in [.55,1.45]:b.rod(Vector3(3.1,.36,z),Vector3(3.1,.36,z+.06),.36,INK,10)
	for z in [.7,1.3]:b.rod(Vector3(2.5,.5,z),Vector3(1.6,.15,z),.035,WOOD,4)
	loose(from,"stall",3.2,1.,[[2.8,1.,.42],[3.6,1.,.42]],.9)
	bag(1.4,.2,BLUE.lerp(Color("7d776c"),.35))
