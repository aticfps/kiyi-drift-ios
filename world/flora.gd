extends RefCounted
# Trees, bushes and rocks, built into a Batch. A crown is a dark core under many loose
# sprays of leaves, so that its edge is ragged like a real one; they are lit as one round
# body. Rocks are cut by flat planes. Snow, autumn colour, bare twigs and moss are not
# baked in: objects.gdshader adds them from the tag, the normal and the season.
const L=preload("res://world/land.gd")

const LEAVES:=1.
const NEEDLES:=2.
const ROCK:=3.
const GRASS:=4.
# Street furniture and stone; and lawns, weeds and hedges that follow the seasons but
# stand still, unlike GRASS. A stone tagged LEAVES would turn orange in autumn.
const STREET:=5.
const LAWN:=6.
# Leaves that are blossom for a few weeks of spring.
const BLOSSOM:=7.

const ICO_V:=[Vector3(-1,1.618,0),Vector3(1,1.618,0),Vector3(-1,-1.618,0),Vector3(1,-1.618,0),
	Vector3(0,-1,1.618),Vector3(0,1,1.618),Vector3(0,-1,-1.618),Vector3(0,1,-1.618),
	Vector3(1.618,0,-1),Vector3(1.618,0,1),Vector3(-1.618,0,-1),Vector3(-1.618,0,1)]
const ICO_F:=[[0,11,5],[0,5,1],[0,1,7],[0,7,10],[0,10,11],[1,5,9],[5,11,4],[11,10,2],[10,7,6],[7,1,8],
	[3,9,4],[3,4,2],[3,2,6],[3,6,8],[3,8,9],[4,9,5],[2,4,11],[6,2,10],[8,6,7],[9,8,1]]

# What a tree is good for: `kind`. What it looks like: `sort`, one of the names below.
enum {PINE,BROAD,DEAD}
enum {USUAL,RED_PINE,POPLAR,BIRCH,WILLOW,BEECH,OAK,PLANE,MAPLE,ALDER,OLIVE,FRUIT,CYPRESS,STONE_PINE,CEDAR,FIR,JUNIPER,ROWAN}
# Those with needles or scales: they stay green.
const EVERGREEN:=[RED_PINE,CYPRESS,STONE_PINE,CEDAR,FIR,JUNIPER]

# --- Moulds -----------------------------------------------------------------------------

# Trees, bushes, stones and grass are made once in a few shapes and then pressed into the
# land, turned and stretched. Building every one by itself made a wood slow to appear.
const Batch=preload("res://world/batch.gd")
static var moulds:={}
static var lock:=Mutex.new()
static func mould(key:Vector4i,make:Callable)->Array:
	lock.lock()
	var known=moulds.get(key)
	lock.unlock()
	if known!=null:return known
	var b=Batch.new()
	var rng=RandomNumberGenerator.new()
	rng.seed=hash(key)
	make.call(b,rng)
	var made=b.mould()
	lock.lock()
	moulds[key]=made
	lock.unlock()
	return made

const SHAPES:=9
# Heights the moulds of trees are made at: young ones are not small old ones.
const YOUNG:=3.6
const GROWN:=8.
enum {TREE,BUSH,STONE,BLADES}

static func tree(b,rng:RandomNumberGenerator,p:Vector2,height:float,kind:int,sort:=USUAL):
	var young=height<4.6
	var size=YOUNG if young else GROWN
	var look=sort if kind!=DEAD else -1
	if kind==PINE and sort==USUAL:look=-2
	var m=mould(Vector4i(TREE,look,int(young),rng.randi()%SHAPES),func(o,dice):shape(o,dice,size,kind,sort))
	var k=height/size
	var wide=k*rng.randf_range(.9,1.12)
	var turn=Basis(Vector3.UP,rng.randf()*TAU)
	b.press(m,Transform3D(turn*Basis.from_scale(Vector3(wide,k,wide)),L.xyz(p)),turn)

static func broadleaf(b,rng:RandomNumberGenerator,p:Vector2,height:float):
	tree(b,rng,p,height,BROAD)

static func pine(b,rng:RandomNumberGenerator,p:Vector2,height:float):
	tree(b,rng,p,height,PINE)

static func shape(b,rng:RandomNumberGenerator,height:float,kind:int,sort:int):
	var p=Vector3.ZERO
	if kind==DEAD:
		dead_tree(b,rng,p,height)
		return
	match sort:
		RED_PINE:red_pine(b,rng,p,height)
		POPLAR:poplar(b,rng,p,height)
		BIRCH:birch(b,rng,p,height)
		WILLOW:willow(b,rng,p,height)
		BEECH:beech(b,rng,p,height)
		OAK:oak(b,rng,p,height)
		PLANE:plane(b,rng,p,height)
		MAPLE:maple(b,rng,p,height)
		ALDER:alder(b,rng,p,height)
		OLIVE:olive(b,rng,p,height)
		FRUIT:fruit(b,rng,p,height)
		CYPRESS:cypress(b,rng,p,height)
		STONE_PINE:stone_pine(b,rng,p,height)
		CEDAR:cedar(b,rng,p,height)
		FIR:fir(b,rng,p,height)
		JUNIPER:juniper(b,rng,p,height)
		ROWAN:rowan(b,rng,p,height)
		_:
			if kind==PINE:spruce(b,rng,p,height)
			else:elm(b,rng,p,height)

# The last two triangles are a spray of leaves: the shader cuts its edge into lobes. Along
# it runs UV2.y from 1 to 2, across it the alpha of the colour from 0 to 1.
static func lobed(b):
	var k=b.verts.size()-6
	for i in 6:
		var part=LOBES[i]
		b.uv2s[k+i].y=1.+part.x
		b.colors[k+i].a=part.y
# Batch.tri stores a, c, b: root, tip, one side; root, other side, tip.
const LOBES:=[Vector2(0,0),Vector2(1,0),Vector2(.47,1),Vector2(0,0),Vector2(.47,1),Vector2(1,0)]

# One round part of a crown: `n` sprays over a dark core. `round` is its half size.
static func crown(b,rng:RandomNumberGenerator,c:Vector3,round:Vector3,leaf:Color,n:=30,droop:=.25,long:=1.):
	var from=b.normals.size()
	# Only the upper part of the core: from above nobody sees the rest.
	var core=sphere(0)
	var inner=0
	for f in core[1]:
		if core[0][f[0]].y+core[0][f[1]].y+core[0][f[2]].y<(-1.2 if n>12 else -.3):continue
		inner+=1
		var u=core[0][f[0]]*round*.84
		var v=core[0][f[1]]*round*.84
		var w=core[0][f[2]]*round*.84
		face(b,c+u,c+v,c+w,leaf*lerpf(.5,.92,clampf((u+v+w).normalized().y*.6+.4,0.,1.)),u+v+w)
	var spin=rng.randf()*TAU
	var span=(round.x+round.y+round.z)/3.*2.5/sqrt(n)*long
	for i in n:
		# Evenly round the ball, but none below where nobody looks.
		var y=1.-(i+.5)/n*1.62
		var w=sqrt(maxf(0.,1.-y*y))
		var a=spin+i*2.39996
		var out=Vector3(cos(a)*w,y,sin(a)*w)
		var at=c+out*round*rng.randf_range(.8,1.02)
		# It hangs over the one below it and points any way along the surface.
		var side=out.cross(Vector3.UP)
		side=side.normalized() if side.length()>.05 else Vector3.RIGHT
		var down=side.cross(out).normalized()
		if down.y>0.:down=-down
		var turn=rng.randf_range(-1.1,1.1)
		var way=(down*cos(turn)+side*sin(turn)+out*(.35-droop)).normalized()
		var wide=way.cross(out).normalized()*span*rng.randf_range(.5,.72)
		way*=span*rng.randf_range(.9,1.25)
		var tone=leaf*(lerpf(.74,1.3,y*.5+.5)*rng.randf_range(.86,1.14))
		var lift=out*span*.22
		var root=at-way*.55
		var tip=at+way*.62-out*span*.12
		b.tri(root,at+wide+lift*rng.randf(),tip,tone)
		b.tri(root,tip,at-wide+lift*rng.randf(),tone*.94)
		for k in range(b.normals.size()-6,b.normals.size()):b.normals[k]=out
		lobed(b)
	for k in range(from,from+inner*3):
		b.normals[k]=(b.verts[k]-c).normalized()
		b.uv2s[k].y=.3

# A trunk that is not quite straight, with roots: returns the points along it.
static func trunk(b,rng:RandomNumberGenerator,base:Vector3,top:Vector3,thick:float,bark:Color,bend:=.04,sides:=6,parts:=3)->Array:
	var pts=[base]
	var h=base.distance_to(top)
	for i in range(1,parts):pts.append(base.lerp(top,float(i)/parts)+Vector3(rng.randf_range(-1,1),0,rng.randf_range(-1,1))*h*bend)
	pts.append(top)
	for i in parts:
		var r0=thick*lerpf(1.,.52,float(i)/parts)
		var r1=thick*lerpf(1.,.52,float(i+1)/parts)
		b.rod(pts[i],pts[i+1],r0,bark*rng.randf_range(.92,1.06),sides,r1,false)
	# Buttresses where it leaves the ground.
	var spin=rng.randf()*TAU
	for i in 4:
		var d=Vector3(cos(spin+i*TAU/4.),0,sin(spin+i*TAU/4.))
		var s=Vector3(-d.z,0,d.x)*thick*.5
		var foot=base+Vector3.UP*.3+d*thick*rng.randf_range(1.9,2.6)
		var up=base+Vector3.UP*(.35+thick*2.6)+d*thick*.7
		b.tri(up,foot,base+Vector3.UP*.3+s,bark*.86)
		b.tri(up,base+Vector3.UP*.3-s,foot,bark*.74)
	return pts

# Limbs that leave the trunk between two heights and what they end in.
static func limbs(b,rng:RandomNumberGenerator,pts:Array,n:int,low:float,high:float,reach:float,rise:float,thick:float,bark:Color)->Array:
	var out=[]
	var spin=rng.randf()*TAU
	for i in n:
		var t=lerpf(low,high,(i+.5)/n)*(pts.size()-1)
		var k=mini(int(t),pts.size()-2)
		var from=pts[k].lerp(pts[k+1],t-k)
		var a=spin+i*2.4+rng.randf_range(-.35,.35)
		var long=reach*lerpf(1.,.62,(i+.5)/n)*rng.randf_range(.82,1.16)
		var end=from+Vector3(cos(a)*long,rise*long*rng.randf_range(.75,1.3),sin(a)*long)
		b.rod(from,end,thick,bark*.96,3 if thick<.11 else 4,thick*.4,false)
		out.append(end)
	return out

# The common broadleaf of hedges and gardens: elm, hornbeam, linden.
static func elm(b,rng:RandomNumberGenerator,p:Vector3,height:float):
	var base=p-Vector3.UP*.25
	b.tag=Vector2(0.,rng.randf())
	var bark=Color("5a4636").lerp(Color("6b5847"),rng.randf())
	var top=base+Vector3(rng.randf_range(-.05,.05)*height,height*.62,rng.randf_range(-.05,.05)*height)
	var pts=trunk(b,rng,base,top,.13+height*.016,bark)
	var ends=limbs(b,rng,pts,4,.5,.95,height*.24,.5,.05+height*.006,bark)
	b.tag=Vector2(LEAVES,rng.randf())
	var leaf=Color("4c6b34").lerp(Color("668239"),rng.randf())
	for c in ends:crown(b,rng,c+Vector3.UP*height*.03,Vector3(1.,.8,1.)*height*rng.randf_range(.16,.2),leaf*rng.randf_range(.92,1.06),19)
	crown(b,rng,top+Vector3.UP*height*.16,Vector3(1.,.92,1.)*height*rng.randf_range(.2,.24),leaf,24)

# Oak: a short, thick trunk and heavy limbs that reach out far, open between them.
static func oak(b,rng:RandomNumberGenerator,p:Vector3,height:float):
	var base=p-Vector3.UP*.3
	b.tag=Vector2(0.,rng.randf())
	var bark=Color("4a3d31").lerp(Color("5c4d3d"),rng.randf())
	var top=base+Vector3(rng.randf_range(-.08,.08)*height,height*.5,rng.randf_range(-.08,.08)*height)
	var pts=trunk(b,rng,base,top,.2+height*.026,bark,.06,7)
	var ends=limbs(b,rng,pts,6,.55,1.,height*.36,.42,.08+height*.009,bark)
	b.tag=Vector2(LEAVES,rng.randf_range(0.,.45))
	var leaf=Color("4a5f2e").lerp(Color("5f7234"),rng.randf())
	for c in ends:crown(b,rng,c+Vector3.UP*height*.04,Vector3(1.1,.66,1.1)*height*rng.randf_range(.15,.19),leaf*rng.randf_range(.88,1.08),17)
	crown(b,rng,top+Vector3.UP*height*.2,Vector3(1.15,.7,1.15)*height*.21,leaf,22)

# Oriental plane of streams and squares: pale, flaking bark and a wide, light crown.
static func plane(b,rng:RandomNumberGenerator,p:Vector3,height:float):
	var base=p-Vector3.UP*.3
	b.tag=Vector2(0.,rng.randf())
	var bark=Color("a39d86").lerp(Color("b8b29a"),rng.randf())
	var top=base+Vector3(rng.randf_range(-.05,.05)*height,height*.6,rng.randf_range(-.05,.05)*height)
	var thick=.2+height*.022
	var pts=trunk(b,rng,base,top,thick,bark,.03,7)
	for i in 6:
		var at=base.lerp(top,rng.randf_range(.1,.85))
		var a=rng.randf()*TAU
		var d=Vector3(cos(a),0,sin(a))
		b.box(at+d*thick*.78,Vector3(thick*.7,rng.randf_range(.2,.5),thick*.4),Color("7c7a5e") if i%2==0 else Color("cbc6b0"),Basis(Vector3.UP,-a+PI*.5))
	var ends=limbs(b,rng,pts,5,.5,1.,height*.33,.62,.07+height*.008,bark*.95)
	b.tag=Vector2(LEAVES,rng.randf_range(.2,.6))
	var leaf=Color("6a8638").lerp(Color("7b9444"),rng.randf())
	for c in ends:crown(b,rng,c+Vector3.UP*height*.03,Vector3(1.,.74,1.)*height*rng.randf_range(.17,.21),leaf*rng.randf_range(.92,1.08),19,.4,1.1)
	crown(b,rng,top+Vector3.UP*height*.24,Vector3(1.,.8,1.)*height*.21,leaf,22,.4,1.1)

# Maple: an even, dense dome that burns red in autumn.
static func maple(b,rng:RandomNumberGenerator,p:Vector3,height:float):
	var base=p-Vector3.UP*.25
	b.tag=Vector2(0.,rng.randf())
	var bark=Color("6a5c50")
	var top=base+Vector3(0,height*.5,0)+Vector3(rng.randf_range(-.03,.03),0,rng.randf_range(-.03,.03))*height
	var pts=trunk(b,rng,base,top,.13+height*.015,bark,.02)
	var ends=limbs(b,rng,pts,5,.6,1.,height*.2,.9,.05+height*.005,bark)
	b.tag=Vector2(LEAVES,rng.randf_range(.55,.77))
	var leaf=Color("52762f").lerp(Color("6b8c3b"),rng.randf())
	for c in ends:crown(b,rng,c,Vector3(1.,.95,1.)*height*rng.randf_range(.17,.2),leaf*rng.randf_range(.95,1.05),19)
	crown(b,rng,top+Vector3.UP*height*.27,Vector3(1.,1.05,1.)*height*.21,leaf*1.03,24)

# Alder beside the water: several stems from one stool, dark and narrow.
static func alder(b,rng:RandomNumberGenerator,p:Vector3,height:float):
	var base=p-Vector3.UP*.25
	var tag=Vector2(LEAVES,rng.randf_range(0.,.3))
	var leaf=Color("3f5c33").lerp(Color("4d6c39"),rng.randf())
	var spin=rng.randf()*TAU
	var stems=rng.randi_range(2,3)
	for k in stems:
		var a=spin+k*TAU/stems
		var lean=Vector3(cos(a),0,sin(a))*height*rng.randf_range(.08,.15)
		var tall=height*rng.randf_range(.8,1.)
		var top=base+lean+Vector3.UP*tall
		b.tag=Vector2(0.,.5)
		b.rod(base+lean*.12,top,.07+height*.008,Color("51463c")*rng.randf_range(.9,1.1),5,.04,false)
		b.tag=tag
		for i in 3:
			var t=[.48,.68,.88][i]
			crown(b,rng,(base+lean*.12).lerp(top,t),Vector3(1.,1.15,1.)*height*[.13,.12,.085][i]*rng.randf_range(.9,1.12),leaf*rng.randf_range(.92,1.08),16)

# Olive: a thick, twisted, often split trunk and small silvery crowns.
static func olive(b,rng:RandomNumberGenerator,p:Vector3,height:float):
	var base=p-Vector3.UP*.25
	b.tag=Vector2(0.,rng.randf())
	var bark=Color("756c5e").lerp(Color("877c6a"),rng.randf())
	var spin=rng.randf()*TAU
	var ends=[]
	for k in 2:
		var a=spin+k*PI
		var d=Vector3(cos(a),0,sin(a))
		var knee=base+d*height*.07+Vector3(d.z,0,-d.x)*height*.06+Vector3.UP*height*.24
		var top=knee+d*height*.12-Vector3(d.z,0,-d.x)*height*.08+Vector3.UP*height*.26
		b.rod(base+d*.06,knee,.13+height*.022,bark*.9,6,.1+height*.014,false)
		b.rod(knee,top,.1+height*.014,bark,5,.07,false)
		ends.append_array(limbs(b,rng,[knee,top],3,.4,1.,height*.26,.75,.055,bark))
	b.tag=Vector2(NEEDLES,rng.randf())
	var leaf=Color("7a8664").lerp(Color("8d9874"),rng.randf())
	for c in ends:crown(b,rng,c,Vector3(1.05,.78,1.05)*height*rng.randf_range(.14,.19),leaf*rng.randf_range(.88,1.08),13,.1,.95)

# Wild apple, plum and almond: small, round, low; in blossom before its leaves.
static func fruit(b,rng:RandomNumberGenerator,p:Vector3,height:float):
	var base=p-Vector3.UP*.25
	b.tag=Vector2(0.,rng.randf())
	var bark=Color("4e4038")
	var top=base+Vector3(rng.randf_range(-.08,.08)*height,height*.42,rng.randf_range(-.08,.08)*height)
	var pts=trunk(b,rng,base,top,.09+height*.017,bark,.05,5,2)
	var ends=limbs(b,rng,pts,5,.55,1.,height*.3,.8,.045+height*.004,bark)
	b.tag=Vector2(BLOSSOM,rng.randf())
	var leaf=Color("5f7d38").lerp(Color("728c44"),rng.randf())
	for c in ends:crown(b,rng,c,Vector3(1.,.84,1.)*height*rng.randf_range(.17,.21),leaf*rng.randf_range(.94,1.06),15,.2,.95)
	# What is left on it.
	b.tag=Vector2(0.,.5)
	var ripe=[Color("a83a2a"),Color("c98a2e"),Color("6a2f4c")][rng.randi()%3]
	for i in 9:
		var c=ends[i%ends.size()]
		var a=rng.randf()*TAU
		var q=c+Vector3(cos(a),rng.randf_range(-.3,.6),sin(a))*height*.19
		b.box(q,Vector3.ONE*.11,ripe,Basis(Vector3.UP,a))

# Rowan of the cold slopes: a slim small tree with bunches of red berries.
static func rowan(b,rng:RandomNumberGenerator,p:Vector3,height:float):
	var base=p-Vector3.UP*.25
	b.tag=Vector2(0.,rng.randf())
	var bark=Color("7d7468")
	var top=base+Vector3(rng.randf_range(-.06,.06)*height,height*.78,rng.randf_range(-.06,.06)*height)
	var pts=trunk(b,rng,base,top,.07+height*.01,bark,.03,5)
	var ends=limbs(b,rng,pts,5,.4,.95,height*.2,.8,.035+height*.003,bark)
	ends.append(top)
	b.tag=Vector2(LEAVES,rng.randf_range(.4,.7))
	var leaf=Color("5f8040").lerp(Color("6f8c46"),rng.randf())
	for c in ends:crown(b,rng,c,Vector3(1.,.9,1.)*height*rng.randf_range(.11,.15),leaf*rng.randf_range(.92,1.08),12,.3,1.1)
	b.tag=Vector2(0.,.5)
	for c in ends:
		var a=rng.randf()*TAU
		b.box(c+Vector3(cos(a),.35,sin(a))*height*.12,Vector3(.2,.13,.2),Color("c23f26"),Basis(Vector3.UP,a))

# Poplar: a tall narrow column.
static func poplar(b,rng:RandomNumberGenerator,p:Vector3,height:float):
	var base=p-Vector3.UP*.25
	b.tag=Vector2(0.,rng.randf())
	b.rod(base,base+Vector3(0,height*.85,0),.13+height*.012,Color("8d8672"),6,.05,false)
	b.tag=Vector2(LEAVES,rng.randf_range(.7,1.))
	var leaf=Color("5d7c3a").lerp(Color("6f8a42"),rng.randf())
	for i in 5:
		var y=height*[.24,.4,.56,.72,.88][i]
		var r=height*[.075,.1,.105,.088,.055][i]*rng.randf_range(.9,1.1)
		crown(b,rng,base+Vector3(rng.randf_range(-.1,.1),y,rng.randf_range(-.1,.1)),Vector3(r,height*.125,r),leaf*rng.randf_range(.94,1.06),20,-.1,.95)

# Birch of the cold edge: thin white stems with dark marks and a light, loose crown.
static func birch(b,rng:RandomNumberGenerator,p:Vector3,height:float):
	var base=p-Vector3.UP*.25
	var stems=2 if rng.randf()<.35 else 1
	var ends=[]
	b.tag=Vector2(0.,rng.randf())
	for k in stems:
		var a=rng.randf_range(0.,TAU)
		var top=base+Vector3(cos(a)*height*.09,height*.92,sin(a)*height*.09)
		b.rod(base,top,.08+height*.008,Color("d9d3c4"),6,.03,false)
		for i in 6:
			var y=rng.randf_range(.05,.7)
			var at=base.lerp(top,y)
			var r=(.08+height*.008)*lerpf(1.,.4,y)+.008
			b.rod(at,at+Vector3(0,rng.randf_range(.05,.13),0),r,Color("3f3a35"),5,-1.,false)
		for i in 7 if stems==1 else 4:
			var from=base.lerp(top,.4+i*(.08 if stems==1 else .13))
			var turn=a+i*2.4+rng.randf_range(-.5,.5)
			var end=from+Vector3(cos(turn),.35,sin(turn))*height*rng.randf_range(.09,.15)*(1.15-i*.1)
			b.rod(from,end,.03,Color("8a7f74"),3,.012,false)
			ends.append(end)
		ends.append(top)
	b.tag=Vector2(LEAVES,rng.randf_range(.78,1.))
	var leaf=Color("7d9a48").lerp(Color("8fa652"),rng.randf())
	for c in ends:crown(b,rng,c-Vector3.UP*height*.02,Vector3(1.,1.3,1.)*height*rng.randf_range(.07,.1),leaf*rng.randf_range(.9,1.08),13,.75,1.05)

# Willow of the wet ground: short, wide, with leaves hanging down like a curtain.
static func willow(b,rng:RandomNumberGenerator,p:Vector3,height:float):
	var base=p-Vector3.UP*.25
	b.tag=Vector2(0.,rng.randf())
	var bark=Color("5b4a38")
	var fork=base+Vector3(rng.randf_range(-.3,.3),height*.42,rng.randf_range(-.3,.3))
	var pts=trunk(b,rng,base,fork,.2+height*.024,bark,.05,7,2)
	var ends=limbs(b,rng,pts,5,.7,1.,height*.3,.85,.1,bark)
	b.tag=Vector2(LEAVES,rng.randf_range(.78,1.))
	var leaf=Color("6d8342").lerp(Color("7f9250"),rng.randf())
	for c in ends:crown(b,rng,c,Vector3(1.,.66,1.)*height*.19,leaf*rng.randf_range(.92,1.06),14,.8,1.1)
	crown(b,rng,fork+Vector3.UP*height*.4,Vector3(1.,.7,1.)*height*.22,leaf,18,.8,1.1)
	# Long switches, in tiers, reach almost to the ground.
	var spin=rng.randf()*TAU
	for i in 48:
		var a=spin+i*2.39996
		var out=Vector3(cos(a),0,sin(a))
		var side=Vector3(-out.z,0,out.x)*height*rng.randf_range(.01,.018)
		var r=rng.randf_range(.3,.5)
		var from=fork+out*height*r+Vector3.UP*height*lerpf(.4,.22,(r-.3)*5.)
		var to=from+out*height*.05-Vector3.UP*height*rng.randf_range(.22,.5)
		var mid=from.lerp(to,.5)+out*height*.03
		var tone=leaf*rng.randf_range(.72,1.08)
		var k=b.normals.size()
		b.tri(from-side,from+side,mid+side,tone)
		b.tri(from-side,mid+side,mid-side,tone)
		b.tri(mid-side,mid+side,to,tone*.9)
		for m in range(k,b.normals.size()):b.normals[m]=(out+Vector3.UP*.5).normalized()

# Beech of the deep, damp woods: a tall grey trunk that only branches high up.
static func beech(b,rng:RandomNumberGenerator,p:Vector3,height:float):
	var base=p-Vector3.UP*.3
	b.tag=Vector2(0.,rng.randf())
	var bark=Color("756f66").lerp(Color("86796a"),rng.randf())
	var top=base+Vector3(rng.randf_range(-.3,.3),height*.68,rng.randf_range(-.3,.3))
	var pts=trunk(b,rng,base,top,.15+height*.017,bark,.012,7)
	var ends=limbs(b,rng,pts,5,.68,1.,height*.2,.7,.05+height*.005,bark)
	b.tag=Vector2(LEAVES,rng.randf_range(.0,.5))
	var leaf=Color("40602f").lerp(Color("527236"),rng.randf())
	for c in ends:crown(b,rng,c,Vector3(1.1,.62,1.1)*height*rng.randf_range(.15,.18),leaf*rng.randf_range(.88,1.04),16)
	crown(b,rng,top+Vector3.UP*height*.14,Vector3(1.,.95,1.)*height*.18,leaf*1.03,22)

# --- Needles ----------------------------------------------------------------------------

# Whorls of branches round a straight stem, each a drooping spray; `shape` says how far
# they reach by height, 0 at the lowest one and 1 at the tip.
static func whorls(b,rng:RandomNumberGenerator,base:Vector3,lean:Vector3,height:float,low:float,tiers:int,arms:int,reach:float,droop:float,shape:Callable,green:Color,full:=1.):
	var from=b.normals.size()
	var spin=rng.randf()*TAU
	# What is dark behind them.
	var foot=base+lean*height*low
	for i in 6:
		var a=spin+i*TAU/6.
		var c=spin+(i+1)*TAU/6.
		var r=reach*.45*shape.call(0.)
		b.tri(base+lean*height*.96,foot+Vector3(cos(c),0,sin(c))*r,foot+Vector3(cos(a),0,sin(a))*r,green*.42)
	for t in tiers:
		var k=float(t)/(tiers-1)
		var at=base+lean*height*lerpf(low,.93,k)
		var far=reach*shape.call(k)
		var n=maxi(5,roundi(arms*lerpf(1.,.62,k)))
		for i in n:
			var a=spin+t*.77+i*TAU/n+rng.randf_range(-.14,.14)
			var out=Vector3(cos(a),0,sin(a))
			var side=Vector3(-out.z,0,out.x)
			var long=far*rng.randf_range(.78,1.12)
			var wide=side*minf(long*.34,far*PI/n*.95)*full
			var root=at+Vector3.UP*long*.16
			var mid=at+out*long*.58-Vector3.UP*long*droop*.35
			var tip=at+out*long-Vector3.UP*long*droop*(1. if droop<.2 else rng.randf_range(.8,1.15))
			var tone=green*(lerpf(.9,1.24,k)*rng.randf_range(.86,1.14))
			b.tri(root,mid+wide,tip,tone)
			b.tri(root,tip,mid-wide,tone*.92)
			var up=(out*.55+Vector3.UP*.8).normalized()
			for m in range(b.normals.size()-6,b.normals.size()):b.normals[m]=up
			lobed(b)
			# New growth at the tips is lighter.
			b.colors[b.colors.size()-5]=b.colors[b.colors.size()-5]*1.18
			b.colors[b.colors.size()-1]=b.colors[b.colors.size()-1]*1.18
	for m in range(from,from+18):b.normals[m]=Vector3.UP*.4

# Spruce of the cold woods.
static func spruce(b,rng:RandomNumberGenerator,p:Vector3,height:float):
	var base=p-Vector3.UP*.3
	var lean=Vector3(rng.randf_range(-.04,.04),1.,rng.randf_range(-.04,.04)).normalized()
	b.tag=Vector2(0.,rng.randf())
	b.rod(base,base+lean*height*.9,.1+height*.016,Color("4d3a2c"),5,.03,false)
	b.tag=Vector2(NEEDLES,rng.randf())
	var green=Color("2d5444").lerp(Color("3f6340"),rng.randf())*rng.randf_range(.92,1.1)
	whorls(b,rng,base,lean,height,rng.randf_range(.1,.17),7 if height<5.5 else 10,10,height*rng.randf_range(.25,.29),.34,func(k):return lerpf(1.,.13,pow(k,.86)),green)

# Fir: darker, narrower and denser, its branches level.
static func fir(b,rng:RandomNumberGenerator,p:Vector3,height:float):
	var base=p-Vector3.UP*.3
	b.tag=Vector2(0.,rng.randf())
	b.rod(base,base+Vector3.UP*height*.92,.1+height*.017,Color("6a6258"),5,.03,false)
	b.tag=Vector2(NEEDLES,rng.randf())
	var green=Color("2a4a42").lerp(Color("355a4c"),rng.randf())
	whorls(b,rng,base,Vector3.UP,height,.08,8 if height<5.5 else 12,9,height*rng.randf_range(.18,.21),.06,func(k):return lerpf(1.,.16,pow(k,1.25)),green,1.15)

# Cedar of the southern heights: wide level shelves with sky between them, a flat top.
static func cedar(b,rng:RandomNumberGenerator,p:Vector3,height:float):
	var base=p-Vector3.UP*.3
	b.tag=Vector2(0.,rng.randf())
	var bark=Color("5b4f44")
	var top=base+Vector3(rng.randf_range(-.05,.05)*height,height*.92,rng.randf_range(-.05,.05)*height)
	var pts=trunk(b,rng,base,top,.15+height*.022,bark,.015,7)
	var ends=limbs(b,rng,pts,8,.26,.98,height*.42,.1,.05+height*.006,bark)
	b.tag=Vector2(NEEDLES,rng.randf())
	var green=Color("41604f").lerp(Color("567463"),rng.randf())
	for i in ends.size():
		var k=float(i)/ends.size()
		var stem=pts[0].lerp(pts[-1],lerpf(.26,.98,k))
		var tone=green*rng.randf_range(.9,1.1)
		crown(b,rng,ends[i],Vector3(1.2,.22,1.2)*height*lerpf(.15,.1,k),tone,12,-.2,1.15)
		crown(b,rng,stem.lerp(ends[i],.52),Vector3(1.1,.2,1.1)*height*lerpf(.13,.08,k),tone*.94,8,-.2,1.2)
	crown(b,rng,top+Vector3.UP*height*.03,Vector3(1.2,.3,1.2)*height*.12,green*1.06,16,-.2,1.1)

# Red pine of the warm coasts and dry hills: a bare, bent, reddish trunk and loose crowns.
static func red_pine(b,rng:RandomNumberGenerator,p:Vector3,height:float):
	var base=p-Vector3.UP*.3
	b.tag=Vector2(0.,rng.randf())
	var bark=Color("7d4c30").lerp(Color("96603c"),rng.randf())
	var a=rng.randf_range(0.,TAU)
	var knee=base+Vector3(cos(a)*height*.06,height*.45,sin(a)*height*.06)
	var top=knee+Vector3(cos(a+2.)*height*.07,height*.43,sin(a+2.)*height*.07)
	var thick=.13+height*.016
	b.rod(base,knee,thick,bark*.8,6,thick*.75,false)
	b.rod(knee,top,thick*.75,bark,5,thick*.35,false)
	var ends=limbs(b,rng,[knee,top],6,.05,.95,height*.27,.35,thick*.34,bark*.9)
	ends.append(top)
	b.tag=Vector2(NEEDLES,rng.randf())
	var green=Color("4a6a3c").lerp(Color("5d7842"),rng.randf())
	for i in ends.size():
		var r=height*rng.randf_range(.1,.135)*(1.25 if i==ends.size()-1 else 1.)
		crown(b,rng,ends[i]+Vector3.UP*r*.2,Vector3(1.2,.62,1.2)*r,green*rng.randf_range(.9,1.1),13,-.25,1.1)
		if i<3:
			var turn=rng.randf_range(0.,TAU)
			crown(b,rng,ends[i]+Vector3(cos(turn)*r*1.1,r*rng.randf_range(-.2,.5),sin(turn)*r*1.1),Vector3(1.2,.6,1.2)*r*.7,green*rng.randf_range(.86,1.04),8,-.25,1.15)

# Stone pine: the umbrella of the southern shores.
static func stone_pine(b,rng:RandomNumberGenerator,p:Vector3,height:float):
	var base=p-Vector3.UP*.3
	b.tag=Vector2(0.,rng.randf())
	var bark=Color("7a5842").lerp(Color("8c6a4e"),rng.randf())
	var top=base+Vector3(rng.randf_range(-.1,.1)*height,height*.66,rng.randf_range(-.1,.1)*height)
	var pts=trunk(b,rng,base,top,.14+height*.018,bark,.02)
	var ends=limbs(b,rng,pts,7,.86,1.,height*.34,.55,.05+height*.005,bark*.9)
	b.tag=Vector2(NEEDLES,rng.randf())
	var green=Color("44643a").lerp(Color("537342"),rng.randf())
	for c in ends:crown(b,rng,c+Vector3.UP*height*.03,Vector3(1.15,.5,1.15)*height*rng.randf_range(.14,.17),green*rng.randf_range(.9,1.08),14,-.25)
	crown(b,rng,top+Vector3.UP*height*.24,Vector3(1.25,.42,1.25)*height*.2,green*1.05,20,-.25)

# Cypress: a dark flame.
static func cypress(b,rng:RandomNumberGenerator,p:Vector3,height:float):
	var base=p-Vector3.UP*.25
	b.tag=Vector2(0.,rng.randf())
	b.rod(base,base+Vector3.UP*height*.5,.1+height*.01,Color("6a5a4a"),5,.06,false)
	b.tag=Vector2(NEEDLES,rng.randf())
	var green=Color("2f4a32").lerp(Color("3d5a3a"),rng.randf())
	for i in 5:
		var r=height*[.066,.084,.082,.064,.036][i]
		crown(b,rng,base+Vector3(rng.randf_range(-.03,.03),height*[.17,.35,.54,.72,.89][i],rng.randf_range(-.03,.03)),Vector3(r,height*.13,r),green*rng.randf_range(.92,1.08),17,-.6,1.)

# Juniper of the steppe and the bare slopes: a dense, crooked, grey-green heap.
static func juniper(b,rng:RandomNumberGenerator,p:Vector3,height:float):
	var base=p-Vector3.UP*.25
	b.tag=Vector2(0.,rng.randf())
	var bark=Color("7a6452")
	var top=base+Vector3(rng.randf_range(-.12,.12)*height,height*.55,rng.randf_range(-.12,.12)*height)
	var pts=trunk(b,rng,base,top,.12+height*.024,bark,.08,6,2)
	var ends=limbs(b,rng,pts,5,.25,.95,height*.24,.5,.05,bark)
	b.tag=Vector2(NEEDLES,rng.randf())
	var green=Color("4a6250").lerp(Color("5f7458"),rng.randf())
	for c in ends:crown(b,rng,c,Vector3(1.,.92,1.)*height*rng.randf_range(.17,.22),green*rng.randf_range(.88,1.08),13,-.4,.95)
	crown(b,rng,top+Vector3.UP*height*.2,Vector3(.9,1.2,.9)*height*.2,green,20,-.4,.85)

# Standing dead wood: grey, its top often gone, no two alike.
static func dead_tree(b,rng:RandomNumberGenerator,p:Vector3,height:float):
	var base=p-Vector3.UP*.2
	b.tag=Vector2(0.,rng.randf())
	var bark=Color("4a4038").lerp(Color("857b6e"),rng.randf())
	var broken=rng.randf()<.45
	var tall=height*(rng.randf_range(.45,.7) if broken else 1.)
	var top=base+Vector3(rng.randf_range(-.07,.07)*height,tall,rng.randf_range(-.07,.07)*height)
	var pts=trunk(b,rng,base,top,.12+height*.016,bark,.03,6)
	if broken:
		# Splinters where it snapped.
		for i in 4:
			var a=i*TAU/4.+rng.randf()
			b.rod(top+Vector3(cos(a),0,sin(a))*.05,top+Vector3(cos(a)*.14,rng.randf_range(.25,.7),sin(a)*.14),.06,Color("a58a5e"),3,.01,false)
	for i in rng.randi_range(5,8):
		var t=rng.randf_range(.3,.95)*(pts.size()-1)
		var k=mini(int(t),pts.size()-2)
		var from=pts[k].lerp(pts[k+1],t-k)
		var a=rng.randf_range(0,TAU)
		var long=height*rng.randf_range(.12,.28)
		var end=from+Vector3(cos(a)*long,rng.randf_range(.1,.6)*long,sin(a)*long)
		b.rod(from,end,.07,bark,4,.03,false)
		b.rod(from.lerp(end,.55),end+Vector3(sin(a),.7,-cos(a))*long*.4,.035,bark*1.1,3,.012,false)
		b.rod(from.lerp(end,.75),end+Vector3(-sin(a),.5,cos(a))*long*.35,.028,bark*1.1,3,.01,false)

# A faceted clump of leaves, lighter on top.
static func clump(b,rng:RandomNumberGenerator,c:Vector3,r:float,tall:float,leaf:Color,level:=1):
	var s=sphere(level)
	var pts=[]
	for v in s[0]:pts.append(c+v*Vector3(1.,tall,1.)*r*rng.randf_range(.86,1.14))
	for f in s[1]:
		var a=pts[f[0]]
		var d=pts[f[2]]
		var e=pts[f[1]]
		var out=(a+d+e)/3.-c
		face(b,a,d,e,leaf*lerpf(.7,1.12,out.normalized().y*.5+.5)*rng.randf_range(.92,1.07),out)

# Small green things, one bunch at a time. dry: how much of it is straw, in four steps.
enum {TUFT,FERN,SEDGE,PLUME,REED,COTTON}
static func blades(b,rng:RandomNumberGenerator,at:Vector3,size:float,sort:int,dry:=0.):
	var straw=clampi(roundi(dry*3.),0,3)
	var m=mould(Vector4i(BLADES,sort,straw,rng.randi()%SHAPES),func(o,dice):bunch(o,dice,sort,straw/3.))
	var turn=Basis(Vector3.UP,rng.randf()*TAU)
	b.press(m,Transform3D(turn*size,at),turn)

static func bunch(b,rng:RandomNumberGenerator,sort:int,dry:float):
	b.tag=Vector2(GRASS,rng.randf())
	match sort:
		TUFT:
			var rich=rng.randf_range(.69,1.1)
			for i in 9:
				var a=rng.randf_range(0,TAU)
				var v=Vector3(cos(a),0,sin(a))
				var start=v*rng.randf_range(.01,.19)
				var k=rng.randf_range(.21,.91)
				var tip=start+v*k*.6+Vector3.UP*(1.-k*.55)
				var side=v.cross(Vector3.UP)*rng.randf_range(.023,.077)
				var mid=start.lerp(tip,.6)+Vector3.UP*.13
				var c=Color("7f9a4f").lerp(Color("c7b062"),dry*.8+rng.randf()*.3)*rich
				b.quad(start-side,start+side,mid+side*.52,mid-side*.52,c*.79)
				b.tri(mid-side*.52,mid+side*.52,tip,c)
			return
		FERN:
			var green=Color("4f6a37").lerp(Color("6b7d3a"),rng.randf())
			for j in 8:
				var a=j*TAU/8.+rng.randf_range(-.2,.2)
				var dir=Vector3(cos(a),0,sin(a))
				var side=dir.cross(Vector3.UP)*.1
				var long=rng.randf_range(.75,1.1)
				var mid=(dir*.45+Vector3.UP*.44)*long
				var tip=(dir+Vector3.UP*.16)*long
				b.tri(-side*.3,side*.3,mid,green*.76)
				# Leaflets on both sides of the frond.
				for k in 3:
					var at=mid.lerp(tip,k*.3)
					var w=side*(1.9-.5*k)
					b.tri(at-dir*.06,at+dir*.12,at+w+dir*.1,green*rng.randf_range(.88,1.1))
					b.tri(at-dir*.06,at-w+dir*.1,at+dir*.12,green*rng.randf_range(.8,1.))
				b.tri(mid-side*.3,mid+side*.3,tip,green)
			return
		SEDGE:
			# A dense dome of narrow blades on its own little mound.
			var green=Color("66763a").lerp(Color("9a944f"),rng.randf())
			for j in 13:
				var a=j*TAU/13.+rng.randf_range(-.2,.2)
				var dir=Vector3(cos(a),0,sin(a))
				var side=Vector3(-dir.z,0,dir.x)*.075
				var out=rng.randf_range(.3,1.)
				b.tri(-side,side,dir*out+Vector3.UP*(1.15-out*.75),green*rng.randf_range(.7,1.12))
		PLUME:
			# Feather grass: thin stalks whose pale plumes lean over.
			var straw=Color("cdb878").lerp(Color("a39b5c"),rng.randf())
			for j in 8:
				var a=rng.randf_range(0.,TAU)
				var out=Vector3(cos(a),0,sin(a))
				var root=out*rng.randf_range(0.,.22)
				var side=Vector3(-out.z,0,out.x)*.05
				var tip=root+out*rng.randf_range(.2,.75)+Vector3.UP*rng.randf_range(.7,1.05)
				b.tri(root-side*1.5,root+side*1.5,tip,(Color("e6d9b0") if j%4==0 else straw)*rng.randf_range(.74,1.08))
		REED:
			# Common reed: stiff stems of a man's height and more, long leaves, brown plumes.
			var green=Color("748442").lerp(Color("a99a5c"),rng.randf()*.6+dry)
			for j in 9:
				var a=rng.randf()*TAU
				var root=Vector3(cos(a),0,sin(a))*rng.randf_range(0.,.34)
				var h=rng.randf_range(1.5,2.5)
				var lean=Vector3(rng.randf_range(-.22,.22),h,rng.randf_range(-.22,.22))
				var side=Vector3(cos(a*3.),0,sin(a*3.))*.035
				var col=green*rng.randf_range(.72,1.12)
				b.tri(root-side,root+side,root+lean,col)
				for k in 2:
					var at=root+lean*rng.randf_range(.35,.75)
					var way=Vector3(cos(a*5.+k*2.6),0,sin(a*5.+k*2.6))
					b.tri(at,at+Vector3.UP*.07,at+way*rng.randf_range(.3,.55)+Vector3.UP*rng.randf_range(.05,.3),col*1.06)
				if j%3!=0:
					var top=root+lean
					var brown=Color("6b4a34").lerp(Color("9a7650"),rng.randf())
					b.tri(top-Vector3.UP*.12-side*1.6,top-Vector3.UP*.12+side*1.6,top+Vector3(lean.x*.6,.3,lean.z*.6),brown)
		COTTON:
			# Cotton grass: thin stalks, white tufts that nod.
			var green=Color("6d7a42").lerp(Color("8f8c50"),rng.randf())
			for j in 9:
				var a=rng.randf()*TAU
				var out=Vector3(cos(a),0,sin(a))
				var root=out*rng.randf_range(0.,.4)
				var top=root+out*rng.randf_range(.05,.25)+Vector3.UP*rng.randf_range(.6,1.)
				var side=Vector3(-out.z,0,out.x)*.03
				b.tri(root-side,root+side,top,green*rng.randf_range(.8,1.1))
				if j%2==0:
					var r=rng.randf_range(.08,.13)
					b.tri(top+Vector3(-r,-.03,0),top+Vector3(r,-.03,0),top+Vector3(0,r*1.3,0),Color("f1ede0"))
					b.tri(top+Vector3(0,-.03,-r),top+Vector3(0,-.03,r),top+Vector3(0,r*1.2,0),Color("dcd6c6"))
	# Thin blades are lit like the ground they grow from, not each by its own side.
	for i in b.normals.size():b.normals[i]=Vector3.UP

# A bush, about `size` metres high.
enum {HAZEL,MAQUIS,LOW_JUNIPER,THORN,ROSEBAY,BROOM,HEATHER,BRAMBLE}
static func bush(b,rng:RandomNumberGenerator,p:Vector2,size:float,sort:int):
	var m=mould(Vector4i(BUSH,sort,0,rng.randi()%SHAPES),func(o,dice):thicket(o,dice,sort))
	var turn=Basis(Vector3.UP,rng.randf()*TAU)
	b.press(m,Transform3D(turn*Basis.from_scale(Vector3(size,size*rng.randf_range(.85,1.15),size)),L.xyz(p,-.1)),turn)

static func thicket(b,rng:RandomNumberGenerator,sort:int):
	var base=Vector3.ZERO
	var size=1.
	b.tag=Vector2([LEAVES,NEEDLES,NEEDLES,LAWN,BLOSSOM,BLOSSOM,LAWN,LEAVES][sort],rng.randf())
	var col=[Color("5a7636"),Color("4f6338"),Color("3f5a48"),Color("8b8a58"),Color("3f5c33"),Color("6a7a3a"),Color("6b5a5e"),Color("41602f")][sort].lerp([Color("6f8a3e"),Color("66743f"),Color("4d6a50"),Color("a09a68"),Color("4b6a3a"),Color("7d8a42"),Color("86667a"),Color("587536")][sort],rng.randf())
	var tall=[1.05,.8,.55,.62,.95,1.,.5,.58][sort]
	var n=rng.randi_range(2,3)
	var a=rng.randf_range(0.,TAU)
	for i in n:
		var r=size*rng.randf_range(.46,.62)
		var off=Vector3(cos(a+i*TAU/n),0,sin(a+i*TAU/n))*size*rng.randf_range(.36,.55)
		crown(b,rng,base+off+Vector3.UP*r*tall*.72,Vector3(r,r*tall,r),col*rng.randf_range(.9,1.1),12,[.3,-.2,-.5,-.3,.1,-.6,-.5,.35][sort],[1.05,.95,.95,.8,1.05,.85,.75,.85][sort])
	if sort==BRAMBLE:
		# Long arched shoots that root again where they touch the ground.
		b.tag=Vector2(0.,rng.randf())
		for i in 5:
			var w=i*TAU/5.+rng.randf_range(-.4,.4)
			var out=Vector3(cos(w),0,sin(w))
			var high_=out*.7+Vector3.UP*rng.randf_range(.6,.85)
			b.rod(out*.3+Vector3.UP*.25,high_,.022,Color("6b4438"),3,.016,false)
			b.rod(high_,out*rng.randf_range(1.15,1.45),.016,Color("7a5040"),3,.008,false)
	if sort==ROSEBAY or sort==BROOM:
		# Its own flowers, of whatever month: some always hang on.
		b.tag=Vector2(LAWN,rng.randf())
		var bloom=Color("c2688f").lerp(Color("a85a9c"),rng.randf()) if sort==ROSEBAY else Color("e0c040")
		for i in 9:
			var w=rng.randf()*TAU
			var q=base+Vector3(cos(w),0,sin(w))*size*rng.randf_range(.1,.85)+Vector3.UP*size*tall*rng.randf_range(.55,1.02)
			var r=size*.085
			face(b,q+Vector3(-r,0,-r),q+Vector3(r,0,-r),q+Vector3(0,r*.8,r),bloom*rng.randf_range(.85,1.15),Vector3.UP)
			face(b,q+Vector3(-r,0,r),q+Vector3(r,0,r),q+Vector3(0,r*.9,-r),bloom*rng.randf_range(.85,1.15),Vector3.UP)

# What a feller or a storm left: a stump, its cut face pale or already grey.
static func stump(b,rng:RandomNumberGenerator,p:Vector2,r:float):
	var old=b.tag
	b.tag=Vector2(0.,rng.randf())
	var base=L.xyz(p,-.1)
	var h=rng.randf_range(.3,.6)
	var bark=Color("57462f").lerp(Color("6b5a43"),rng.randf())
	trunk(b,rng,base-Vector3.UP*.2,base+Vector3.UP*h,r*1.2,bark,0.,7,1)
	b.tag=Vector2(LAWN if rng.randf()<.5 else 0.,rng.randf())
	var top=base+Vector3.UP*(h+.01)
	var face_col=Color("a58a5e").lerp(Color("8a8272"),rng.randf())
	for i in 7:
		var a=i*TAU/7.
		var c=(i+1)*TAU/7.
		face(b,top,top+Vector3(cos(a),0,sin(a))*r*.66,top+Vector3(cos(c),0,sin(c))*r*.66,face_col*(1. if i%2==0 else .92),Vector3.UP)
	b.tag=old

# A trunk that fell long ago, mossy, along the slope: [far end, half thickness].
static func fallen(b,rng:RandomNumberGenerator,p:Vector2,dir:Vector2,length:float,r:float):
	var old=b.tag
	var bark=Color("57462f").lerp(Color("6b5a43"),rng.randf())
	var a=L.xyz(p,r*.62)
	var c=L.xyz(p+dir*length,r*.45)
	b.tag=Vector2(0.,rng.randf())
	b.rod(a,c,r,bark,7,r*.7)
	# Broken end and stubs of branches.
	b.rod(a-(c-a).normalized()*.01,a-(c-a).normalized()*.05,r*.72,Color("a58a5e"),6)
	var side=Vector3(-dir.y,0,dir.x)
	for i in 3:
		var from=a.lerp(c,.3+.22*i)
		b.rod(from,from+(side*(1. if i%2==0 else -1.)*rng.randf_range(.3,.8)+Vector3.UP*rng.randf_range(.25,.7)),r*.3,bark*.9,4,r*.12,false)
	# Moss on its back.
	b.tag=Vector2(LAWN,rng.randf())
	for i in 3:
		var from=a.lerp(c,.12+i*.28)
		var to=a.lerp(c,.12+i*.28+rng.randf_range(.12,.24))
		var up=Vector3.UP*r*1.02
		var w=side*r*.62
		var drop=Vector3.UP*r*.28
		var moss=Color("5d7437").lerp(Color("496035"),rng.randf())
		face(b,from+up,to+up,to+up+w-drop,moss,Vector3.UP+side)
		face(b,from+up,to+up+w-drop,from+up+w-drop,moss,Vector3.UP+side)
		face(b,from+up,to+up,to+up-w-drop,moss*.94,Vector3.UP-side)
		face(b,from+up,to+up-w-drop,from+up-w-drop,moss*.94,Vector3.UP-side)
	b.tag=old

# Thrown by a storm: the same trunk with its branches and the plate of earth and roots that
# came up with it, standing on edge.
static func uprooted(b,rng:RandomNumberGenerator,p:Vector2,dir:Vector2,length:float,r:float):
	fallen(b,rng,p,dir,length,r)
	var old=b.tag
	var a=L.xyz(p,r*.62)
	var c=L.xyz(p+dir*length,r*.45)
	var along=(c-a).normalized()
	var side=Vector3(-dir.y,0,dir.x)
	var up=side.cross(along).normalized()
	if up.y<0.:up=-up
	b.tag=Vector2(0.,rng.randf())
	var bark=Color("5a4933").lerp(Color("75644c"),rng.randf())
	# Dead branches along the upper half.
	for i in 6:
		var at=a.lerp(c,rng.randf_range(.45,.98))
		var way=(side*(1. if i%2==0 else -1.)*rng.randf_range(.4,1.)+up*rng.randf_range(.3,1.)+along*rng.randf_range(.1,.7)).normalized()
		var long=rng.randf_range(.7,1.7)
		var tip=at+way*long
		b.rod(at,tip,r*.26,bark,4,.03,false)
		b.rod(at.lerp(tip,.5),tip+along*long*.45,.035,bark*1.1,3,.01,false)
	# The plate.
	var wide=r*rng.randf_range(4.,5.4)
	var mid=a-along*.12+up*wide*.25
	var earth=Color("4d3b2a").lerp(Color("66503a"),rng.randf())
	var rim=[]
	for i in 11:
		var w=i*TAU/11.
		rim.append(mid+(side*cos(w)+up*sin(w))*wide*rng.randf_range(.72,1.1)-along*rng.randf_range(-.05,.12))
	for i in 11:
		var q=rim[i]
		var n=rim[(i+1)%11]
		face(b,mid-along*.34,q,n,earth*rng.randf_range(.85,1.12),-along)
		face(b,mid+along*.22,q,n,earth*rng.randf_range(.7,.9),along)
	for i in 9:
		var w=i*TAU/9.+rng.randf_range(-.3,.3)
		var out=side*cos(w)+up*sin(w)
		var from=mid+out*wide*rng.randf_range(.2,.7)-along*.2
		b.rod(from,from+out*wide*rng.randf_range(.3,.75)-along*rng.randf_range(.15,.6),.05,Color("6b553d"),4,.012,false)
	b.tag=old

static var spheres:={}

# Batch.tri lights a face by (b-a)x(c-a). Order the corners so it faces along dir.
static func face(b,a:Vector3,c:Vector3,d:Vector3,col:Color,dir:Vector3):
	if (c-a).cross(d-a).dot(dir)<0.:b.tri(a,d,c,col)
	else:b.tri(a,c,d,col)

# Unit sphere as shared vertices and faces; one subdivision gives 80 faces.
static func sphere(level:int)->Array:
	if spheres.has(level):return spheres[level]
	var verts:Array=[]
	for v in ICO_V:verts.append(v.normalized())
	var faces:Array=ICO_F.duplicate(true)
	for l in level:
		var mids={}
		var next=[]
		for f in faces:
			var m=[]
			for e in 3:
				var a=f[e]
				var b=f[(e+1)%3]
				var key=Vector2i(mini(a,b),maxi(a,b))
				if not mids.has(key):
					mids[key]=verts.size()
					verts.append((verts[a]+verts[b]).normalized())
				m.append(mids[key])
			next.append([f[0],m[0],m[2]])
			next.append([f[1],m[1],m[0]])
			next.append([f[2],m[2],m[1]])
			next.append([m[0],m[1],m[2]])
		faces=next
	spheres[level]=[verts,faces]
	return spheres[level]

# --- Stone ------------------------------------------------------------------------------

# What the bones of the land are here: 0 grey granite, 1 pale limestone in beds,
# 2 dark slate in splinters, 3 warm sandstone.
enum {GRANITE,LIME,SLATE,SAND}
static func stone_at(p:Vector2,dry:float,chill:float)->int:
	var n=L.n_wiggle.get_noise_2dv(p*.32+Vector2(-811.,377.))
	if dry>.45:return SAND if n>-.12 else LIME
	if chill<205.:return LIME if n>-.1 else SAND
	return SLATE if n>.16 else (LIME if n<-.24 else GRANITE)
const STONES:=[[Color("6f747a"),Color("827f7a")],[Color("a39e8e"),Color("b5ae9a")],[Color("50565f"),Color("63666b")],[Color("a07b58"),Color("b4936b")]]

# A convex stone: what is left of space behind a set of planes, so its faces are flat and
# its edges sharp. `cuts` are [normal, distance], in units of `size`, turned by `basis`.
static func hewn(b,cuts:Array,at:Vector3,size:Vector3,basis:Basis,col:Color,rng:RandomNumberGenerator,ground:float,tall:float):
	var planes=[]
	for c in cuts:planes.append(Plane(c[0],c[1]))
	for i in planes.size():
		var n=planes[i].normal
		var u=n.cross(Vector3.UP if absf(n.y)<.9 else Vector3.RIGHT).normalized()
		var v=n.cross(u)
		var mid=n*planes[i].d
		var poly=PackedVector3Array([mid-u*3.-v*3.,mid+u*3.-v*3.,mid+u*3.+v*3.,mid-u*3.+v*3.])
		for j in planes.size():
			if j==i:continue
			poly=Geometry3D.clip_polygon(poly,planes[j])
			if poly.size()<3:break
		if poly.size()<3:continue
		var out=(basis*(n/size)).normalized()
		var tone=col*rng.randf_range(.92,1.08)
		var pts=[]
		for q in poly:pts.append(at+basis*(q*size))
		for k in range(1,pts.size()-1):
			var from=b.colors.size()
			face(b,pts[0],pts[k],pts[k+1],tone,out)
			# Darker low down, where it stands in the ground.
			for m in range(from,b.colors.size()):
				var shade=lerpf(.58,1.05,clampf((b.verts[m].y-ground)/tall+.12,0.,1.))
				b.colors[m]=Color(tone.r*shade,tone.g*shade,tone.b*shade)

# Planes spread evenly over a ball, none two alike.
static func planes_of(rng:RandomNumberGenerator,n:int,low:float,high:float)->Array:
	var out=[]
	var spin=rng.randf()*TAU
	for i in n:
		var y=clampf(1.-(i+.5)/n*1.75+rng.randf_range(-.12,.12),-1.,1.)
		var w=sqrt(maxf(0.,1.-y*y))
		var a=spin+i*2.39996+rng.randf_range(-.35,.35)
		out.append([Vector3(cos(a)*w,y,sin(a)*w).normalized(),rng.randf_range(low,high)])
	out.append([Vector3.DOWN,.9])
	return out

# A stone of about `r` metres at a point of the ground. squash: how tall it is for its width.
static func rock(b,rng:RandomNumberGenerator,at:Vector3,r:float,squash:=.68,sort:=GRANITE):
	var size=0 if r<=.45 else (1 if r<=.9 else 2)
	var m=mould(Vector4i(STONE,sort,size,rng.randi()%SHAPES),func(o,dice):hew(o,dice,size,sort))
	var turn=Basis(Vector3.UP,rng.randf()*TAU)
	var big=Vector3(rng.randf_range(.88,1.14),squash/.7,rng.randf_range(.88,1.14))
	b.press(m,Transform3D(turn*Basis.from_scale(big*r),at),turn*Basis.from_scale(Vector3.ONE/big))

# size: 0 a pebble, 1 a stone, 2 a boulder.
static func hew(b,rng:RandomNumberGenerator,size:int,sort:int):
	var base=Vector3.ZERO
	var r=1.
	var squash=.7
	var level=mini(size,1)
	var col=STONES[sort][0].lerp(STONES[sort][1],rng.randf())*rng.randf_range(.86,1.1)
	var yaw=rng.randf_range(0.,TAU)
	var turn=Basis(Vector3.UP,yaw)
	var wide=Vector3(rng.randf_range(.85,1.25),squash*rng.randf_range(.85,1.15),rng.randf_range(.85,1.25))*r
	b.tag=Vector2(ROCK,(sort+rng.randf_range(.1,.9))*.25)
	var at=base+Vector3.UP*wide.y*.5
	if level==0:
		hewn(b,planes_of(rng,7,.7,.95),at,wide,turn,col,rng,base.y-wide.y*.3,wide.y*1.4)
		return
	match sort:
		LIME,SAND:
			# Beds lying on each other, each a little smaller and turned, the lowest in the ground.
			var beds=2 if size<2 else 3
			var y=-.35*wide.y
			for i in beds:
				var h=wide.y*[.8,.55,.42][i]*rng.randf_range(.85,1.15)*(1.25 if beds==2 else 1.)
				var k=1.-.2*i
				var cuts=[[Vector3(rng.randf_range(-.07,.07),1.,rng.randf_range(-.07,.07)).normalized(),1.],[Vector3.DOWN,1.]]
				var n=6
				for j in n:
					var a=j*TAU/n+rng.randf_range(-.3,.3)
					cuts.append([Vector3(cos(a),rng.randf_range(-.12,.2),sin(a)).normalized(),rng.randf_range(.78,1.)])
					if j%2==i%2:cuts.append([Vector3(cos(a+.4),1.3,sin(a+.4)).normalized(),rng.randf_range(.98,1.15)])
				var off=Vector3(rng.randf_range(-.16,.16),0,rng.randf_range(-.16,.16))*r*i
				hewn(b,cuts,base+off+Vector3.UP*(y+h*.5),Vector3(wide.x*k,h*.5,wide.z*k),Basis(Vector3.UP,yaw+rng.randf_range(-.25,.25)*i),col*rng.randf_range(.92,1.06),rng,base.y-.1*wide.y,wide.y*1.3)
				y+=h*.97
		SLATE:
			# Leaves of stone standing on edge, side by side.
			var tilt=Basis(turn.z,rng.randf_range(.18,.5)*(1. if rng.randf()<.5 else -1.))
			var n=3 if size<2 else 4
			for i in n:
				var x=(i-(n-1)*.5)/n*1.7
				var tall=wide.y*rng.randf_range(.75,1.45)*(1.-.35*absf(x))
				var cuts=planes_of(rng,8,.78,1.)
				cuts.append([Vector3.RIGHT,.8])
				cuts.append([Vector3.LEFT,.8])
				hewn(b,cuts,base+turn.x*x*r*.8+Vector3.UP*tall*.42,Vector3(r*1.05/n,tall,wide.z*rng.randf_range(.6,.95)),tilt*turn*Basis(Vector3.UP,rng.randf_range(-.12,.12)),col*rng.randf_range(.88,1.08),rng,base.y-.1*wide.y,wide.y*1.5)
		_:
			hewn(b,planes_of(rng,15,.74,.97),at,wide,Basis(Vector3.RIGHT.rotated(Vector3.UP,yaw),rng.randf_range(-.2,.2))*turn,col,rng,base.y-wide.y*.2,wide.y*1.4)
			# A piece that came off it.
			if size==2:
				var q=base+Vector3(cos(yaw*3.),0,sin(yaw*3.))*r*rng.randf_range(.85,1.05)
				var s=r*rng.randf_range(.26,.42)
				hewn(b,planes_of(rng,9,.72,.96),q+Vector3.UP*s*.25,Vector3(s,s*.8,s*1.1),Basis(Vector3.UP,yaw*2.),col*.96,rng,q.y-s*.3,s*1.4)
