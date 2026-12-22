extends "res://world/plot.gd"
# What belongs to a house of its own: a boundary around the plot with a gap for the gate, a
# trodden path to the door and the things of a household behind and beside it. Every place
# has its own way of fencing, so one village is all dry stone and the next all wattle.
const Street=preload("res://world/street.gd")
const Plans=preload("res://world/plans.gd")
const Parcels=preload("res://world/parcels.gd")
const Decay=preload("res://world/decay.gd")
const WAYS={"coast":["wash","reed","picket"],"highland":["stone","stone","rail"],"timber":["picket","rail","slab"],"plain":["wattle","mud","rail"]}
const WOOD:=Color("7b5a3f")
const PALE:=Color("a98f6b")
const RUN:=2.3

# The fence of this place, and now and then somebody who did it otherwise.
static func way_of(town:Dictionary,g:Vector2i)->String:
	var list=WAYS[town.style]
	var own=int(L.hash2(town.cell.x,town.cell.y,860)*list.size())
	return list[own] if L.hash2(town.cell.x*43+g.x,town.cell.y*43+g.y,861)<.8 else list[(own+1)%list.size()]

static func around(owner,town:Dictionary,g:Vector2i,lot:Dictionary,home:Dictionary,yaw:float,rich:float):
	var lots=Parcels.of(town)
	var rng=RandomNumberGenerator.new()
	rng.seed=hash(Vector4i(town.cell.x,town.cell.y,g.x,g.y))^L.SEED^34034
	var p:Vector2=lot.p
	var turn=Basis(Vector3.UP,-yaw)
	var narrow=L.road_at(p)[6]
	var wear=Decay.condition_at(p)
	var front=(lot.set-7.7)/maxf(1.,narrow)
	if front<home.d*.5+.5:return
	# How far the plot reaches to the sides and to the back.
	var sides=[-6.5,6.5]
	var beside=[false,false]
	var deep=-12.
	for dx in range(-2,3):
		for dy in range(-2,3):
			var o=lots.get(g+Vector2i(dx,dy))
			if o==null or (dx==0 and dy==0):continue
			var q=(o.p-p).rotated(-yaw)
			if absf(q.x)<8. and q.y<-8.:deep=maxf(deep,q.y*.5)
			for k in 2:
				if q.x*(k*2-1)>8. and q.x*(k*2-1)<19. and absf(q.y)<7.:
					beside[k]=true
					sides[k]=q.x*.5
	var kind=way_of(town,g)
	var door=0.
	var ways=Plans.outs(home)
	if not ways.is_empty():door=ways[0].x
	var others=[]
	for q in lots:
		if q!=g and lots[q].p.distance_squared_to(p)<400.:others.append(lots[q].p)
	var lines=[[Vector2(sides[0],front),Vector2(sides[1],front),0],[Vector2(sides[0],front),Vector2(sides[0],deep),1]]
	if not beside[1]:lines.append([Vector2(sides[1],front),Vector2(sides[1],deep),1])
	lines.append([Vector2(sides[0],deep),Vector2(sides[1],deep),2])
	for line in lines:
		# In a town the wall to the street comes with the street (world/street.gd).
		if line[2]==0 and town.size==3:continue
		var span=line[0].distance_to(line[1])
		var n=maxi(1,roundi(span/RUN))
		var dir=(line[1]-line[0])/span
		for k in n:
			var c=line[0]+dir*span*(k+.5)/n
			var roll=rng.randf()
			var tilt=rng.randf_range(-1.,1.)
			if line[2]==0 and absf(c.x-door)<span/n*.5+.35:continue
			if roll<.05+wear*.3:continue
			var at=p+c.rotated(yaw)
			if absf(L.road_at(at)[0])<7. or L.dist(at)<3. or others.any(func(o):return o.distance_squared_to(at)<30.):continue
			var from=owner.shadow.verts.size()
			panel(owner,rng,kind,span/n,wear,tilt)
			Street.place(owner,at,yaw+dir.angle(),from,span/n*.5,.2,-1)
	# The path: flat stones or bare earth between the gate and the step.
	var steps=int((front-home.d*.5)/.75)
	for k in steps:
		var at=p+Vector2(door+rng.randf_range(-.12,.12),home.d*.5+.5+k*.75).rotated(yaw)
		var from=owner.flat.verts.size()
		owner.flat.box(Vector3(0,.0,0),Vector3(rng.randf_range(.6,.85),.07,rng.randf_range(.45,.6)),Color("9c9484")*rng.randf_range(.85,1.08))
		owner.flat.place(from,Vector3.ZERO,turn*Basis(Vector3.UP,rng.randf_range(-.25,.25)),L.xyz(at))
	household(owner,rng,town,p,yaw,home,sides,front,deep,wear,rich,others)

# One length of the fence, along x, 0 at the ground.
static func panel(owner,rng:RandomNumberGenerator,kind:String,run:float,wear:float,tilt:float):
	var b=owner.shadow
	var old=b.tag
	b.tag=Vector2(5.,.16)
	var from=b.verts.size()
	var half=run*.5
	var lean=Basis(Vector3.RIGHT,tilt*(.04+.2*wear*wear))
	var discs=[[-half*.6,0.,.2],[0.,0.,.2],[half*.6,0.,.2]]
	match kind:
		"stone":
			var grey=Color("8f887b")*rng.randf_range(.9,1.06)
			var n=4
			for k in n:
				var x=(k+.5)/n*run-half
				var high=rng.randf_range(.62,.9)*(1.-wear*.3*rng.randf())
				b.box(Vector3(x,high*.5-.1,0),Vector3(run/n*1.05,high+.2,rng.randf_range(.38,.5)),grey*rng.randf_range(.86,1.08),Basis(Vector3.UP,rng.randf_range(-.08,.08)))
			b.part(from,"stone",Vector3.ZERO,[[-half*.6,0.,.27],[0.,0.,.27],[half*.6,0.,.27]],.85)
		"mud","wash":
			var tint=Color("b08d63") if kind=="mud" else Color("ded6c4")
			tint*=rng.randf_range(.93,1.04)
			b.box(Vector3(0,.5,0),Vector3(run,1.3,.32),tint)
			b.box(Vector3(0,1.19,0),Vector3(run+.02,.1,.5),Color("9a5a3c") if kind=="wash" else Color("8a7450"))
			b.part(from,"block",Vector3.ZERO,[[-half*.6,0.,.24],[0.,0.,.24],[half*.6,0.,.24]],1.25)
		"wattle","reed":
			var tint=Color("8a6b45") if kind=="wattle" else Color("b7a068")
			for x in [-half,-half*.33,half*.33]:b.box(Vector3(x,.5,0),Vector3(.09,1.3,.09),WOOD,lean)
			if kind=="wattle":
				for k in 5:b.box(Vector3(0,.14+k*.2,.05*(1 if k%2==0 else -1)),Vector3(run,.17,.06),tint*rng.randf_range(.84,1.1),lean)
			else:
				for k in 6:b.box(Vector3((k+.5)/6.*run-half,.62+rng.randf_range(-.06,.06),0),Vector3(run/6.*.94,1.35,.05),tint*rng.randf_range(.86,1.1),lean)
				b.box(Vector3(0,.95,.05),Vector3(run,.06,.05),WOOD,lean)
			b.part(from,"rail",Vector3.ZERO,discs,1.1)
		"picket":
			var tint=[Color("cfc8b8"),Color("8e9b8d"),PALE][int(fposmod(owner.origin.x*.013+owner.origin.y*.007,1.)*3.)].lerp(PALE,wear*.6)
			b.box(Vector3(-half,.5,0),Vector3(.1,1.2,.1),WOOD,lean)
			for y in [.34,.78]:b.box(Vector3(0,y,0),Vector3(run,.07,.04),tint*.9,lean)
			for k in 6:
				if rng.randf()<wear*.35:continue
				b.box(Vector3((k+.5)/6.*run-half,.52,.04),Vector3(.13,.96,.03),tint*rng.randf_range(.9,1.05),lean)
			b.part(from,"picket",Vector3.ZERO,discs,1.)
		"slab":
			b.box(Vector3(-half,.6,0),Vector3(.13,1.5,.13),WOOD,lean)
			for k in 4:b.box(Vector3(0,.2+k*.29,.02*(k%2)),Vector3(run,.26,.045),PALE*rng.randf_range(.72,.95),lean*Basis(Vector3.BACK,rng.randf_range(-.02,.02)))
			b.part(from,"rail",Vector3.ZERO,discs,1.25)
		_:
			b.box(Vector3(-half,.45,0),Vector3(.13,1.2,.13),WOOD,lean)
			for y in [.4,.86]:
				if rng.randf()<wear*.3:continue
				b.rod(Vector3(-half,y,0),Vector3(half,y+rng.randf_range(-.07,.07),0),.055,PALE*rng.randf_range(.8,1.),4,-1,false)
			b.part(from,"rail",Vector3.ZERO,discs,.95)
	b.tag=old

# The things of a household. Each keeps to a free corner of the plot.
static func household(owner,rng:RandomNumberGenerator,town:Dictionary,p:Vector2,yaw:float,home:Dictionary,sides:Array,front:float,deep:float,wear:float,rich:float,others:Array):
	var w:float=home.w*.5
	var d:float=home.d*.5
	var free=func(c:Vector2)->bool:
		var q=p+c.rotated(yaw)
		return absf(L.road_at(q)[0])>7.6 and L.dist(q)>4. and not others.any(func(o):return o.distance_squared_to(q)<45.)
	var room=-d-deep
	# Vegetable beds or fruit trees behind the house.
	if room>4. and rng.randf()<.85:
		var trees=rng.randf()<.45
		for k in (3 if trees else 1):
			var c=Vector2(lerpf(sides[0]+2.,sides[1]-2.,(k+.5)/3.),lerpf(-d-2.4,deep+1.8,rng.randf())) if trees else Vector2((sides[0]+sides[1])*.5,(-d-1.2+deep+.6)*.5)
			if not free.call(c):continue
			if trees:owner.street_tree(p+c.rotated(yaw),rng.randf_range(3.2,5.2),owner.near(p)[2])
			else:new(owner,p+c.rotated(yaw),yaw).beds(rng,minf(sides[1]-sides[0]-2.4,9.),minf(room-2.4,6.),wear)
	var kinds=["stack","line","stack","tub","bench"]
	if town.size==1:kinds.append_array(["privy","block","well"])
	var spots=[Vector2(sides[0]+.95,-d*.4),Vector2(sides[1]-.95,-d*.2),Vector2(w*.55,front-1.1),Vector2(-w*.6,front-1.1)]
	if room>1.9:spots.append(Vector2(-w*.5,-d-1.1))
	var used={}
	for k in spots.size():
		if rng.randf()>.62:continue
		var kind=kinds[rng.randi()%kinds.size()]
		if used.has(kind) or not free.call(spots[k]):continue
		# Between house and fence there is a passage, no more.
		var tight=k<2 and absf(spots[k].x)-w<1.
		if tight or (k in [2,3] and front-d<2.6 and kind!="bench"):continue
		used[kind]=true
		new(owner,p+spots[k].rotated(yaw),yaw+(PI*.5 if k<2 else 0.)).thing(rng,kind,wear)

# Beds somebody once dug, with what still comes up in them.
func beds(rng:RandomNumberGenerator,w:float,d:float,wear:float):
	var n=maxi(2,int(w/1.5))
	for k in n:
		var x=((k+.5)/n-.5)*w
		box(x,.03,0,.95,.2,d,Color("63482f")*rng.randf_range(.88,1.06))
		var z=-d*.5+.4
		while z<d*.5-.2:
			if rng.randf()>.2+wear*.35:
				var from=b.verts.size()
				b.tag=Vector2(4.,rng.randf())
				var high=rng.randf_range(.25,.7)
				b.rod(Vector3(x,.1,z),Vector3(x,.1+high,z),rng.randf_range(.2,.34),Color("667b39").lerp(Color("9a8a4a"),wear*rng.randf())*rng.randf_range(.8,1.15),5,.08)
				b.tag=Vector2(5.,.16)
			z+=rng.randf_range(.6,1.)
	finish()

func thing(rng:RandomNumberGenerator,kind:String,wear:float):
	var from=b.verts.size()
	match kind:
		"stack":
			for x in [-.95,.95]:box(x,.6,0,.08,1.3,.5,WOOD)
			for y in 4:
				for k in 5:
					if y==3 and rng.randf()<.3+wear*.4:continue
					b.rod(Vector3(-.72+k*.36,.17+y*.27,-.3),Vector3(-.72+k*.36+rng.randf_range(-.03,.03),.17+y*.27,.3),.14,Color("8a6b4a")*rng.randf_range(.75,1.12),5)
			loose(from,"log",0,0,[[-.6,0.,.36],[0.,0.,.36],[.6,0.,.36]],1.1)
		"line":
			for x in [-1.7,1.7]:box(x,.95,0,.09,1.95,.09,WOOD)
			b.rod(Vector3(-1.7,1.8,0),Vector3(1.7,1.74,0),.018,Color("4a4a48"),3,-1,false)
			for k in 3:
				if rng.randf()<.35+wear*.4:continue
				var cloth=Color(["c9c2b2","9d5648","5c7587","b79a4f"][rng.randi()%4])*(1.-wear*.25)
				box(-1.05+k*1.02,1.38,0,rng.randf_range(.5,.85),rng.randf_range(.55,.85),.03,cloth,Basis(Vector3.RIGHT,rng.randf_range(-.16,.16)))
			loose(from,"frame",0,0,[[-1.7,0.,.12],[1.7,0.,.12]],1.8)
		"tub":
			b.rod(Vector3(0,0,0),Vector3(0,.62,0),.42,Color("7c8486")*rng.randf_range(.85,1.05),9,.46)
			b.rod(Vector3(0,.55,0),Vector3(0,.57,0),.38,Color("3e4d4a"),9)
			b.rod(Vector3(.8,0,.2),Vector3(.8,.38,.2),.17,Color("8a5a3a"),7,.2)
			loose(from,"drum",0,0,[[0.,0.,.48],[.8,.2,.2]],.62)
		"bench":
			box(0,.42,0,1.5,.07,.4,PALE*rng.randf_range(.8,1.))
			for x in [-.6,.6]:box(x,.2,0,.09,.42,.34,WOOD)
			loose(from,"seat",0,0,[[-.45,0.,.26],[.45,0.,.26]],.5)
		"block":
			b.rod(Vector3(0,-.1,0),Vector3(0,.48,0),.34,Color("8a6b4a"),8)
			b.rod(Vector3(0,.48,0),Vector3(0,.5,0),.31,Color("c0a076"),8)
			for k in 5:
				var a=k*1.3+rng.randf()
				b.rod(Vector3(cos(a)*.8,.08,sin(a)*.7),Vector3(cos(a)*.8+.35*cos(a*3.),.1,sin(a)*.7+.35*sin(a*3.)),.075,Color("b5946a")*rng.randf_range(.8,1.1),4)
			loose(from,"log",0,0,[[0.,0.,.36]],.5)
		"privy":
			box(0,1.05,0,1.15,2.1,1.15,Color("86674a")*rng.randf_range(.8,1.05))
			box(0,.98,.59,.7,1.75,.05,Color("5f4632"))
			box(0,2.18,0,1.5,.08,1.5,Color("6f7678"),Basis(Vector3.RIGHT,.14))
			loose(from,"shed",0,0,[[0.,0.,.75]],2.2)
		"well":
			for k in 8:
				var a=Basis(Vector3.UP,k*TAU/8.)
				b.box(a*Vector3(0,.38,.72),Vector3(.62,.8,.24),Color("99917f")*rng.randf_range(.88,1.06),a)
			box(0,.3,0,1.2,.04,1.2,Color("1c2322"))
			for x in [-.85,.85]:box(x,1.1,0,.11,2.2,.11,WOOD)
			b.rod(Vector3(-.95,1.75,0),Vector3(.95,1.75,0),.08,WOOD,6)
			for s in [-1.,1.]:box(0,2.32,s*.42,2.2,.06,.98,Color("7d4a36"),Basis(Vector3.RIGHT,s*.5))
			hit(0,0,.95,2.3)
	finish()

# What stands on a village green besides the square itself: old trees, a bench, the well.
static func green(owner,rng:RandomNumberGenerator,p:Vector2,yaw:float,wear:float):
	var chill=owner.near(p)[2]
	for k in rng.randi_range(1,2):
		var q=p+Vector2(rng.randf_range(-4.5,4.5),rng.randf_range(-4.,4.)).rotated(yaw)
		if absf(L.road_at(q)[0])>7.4:owner.street_tree(q,rng.randf_range(6.5,10.5),chill)
	var kinds=["bench","bench","well","tub","stack"]
	for k in 2:
		var q=p+Vector2(-3.+k*6.,rng.randf_range(-3.,3.)).rotated(yaw)
		if absf(L.road_at(q)[0])>7.2 and not owner.solids.any(func(s):return Vector2(s.x,s.y).distance_to(q)<s.z+1.5):new(owner,q,yaw+rng.randf_range(-.3,.3)).thing(rng,kinds[rng.randi()%kinds.size()],wear)
