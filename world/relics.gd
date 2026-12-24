extends "res://world/aftermath.gd"
# What stands along the roads between the towns: things that broke down, fell over or were
# left behind when everybody had gone, and what people had by the road long before that.
# A place follows from the road and the distance along it, so every chunk agrees on it.
# One lane always stays open.
const Street=preload("res://world/street.gd")
const Fleet=preload("res://world/fleet.gd")
const Lots=preload("res://world/lots.gd")
const Decay=preload("res://world/decay.gd")
const Flora=preload("res://world/flora.gd")
const Sign=preload("res://world/sign.gd")
const EVERY:=88.
const SHARE:=.5
# How much room each one takes, and how far from the middle of the road it stands.
const KINDS:={
	"ditch":[4.,8.2],"stall":[4.,3.4],"crash":[5.,4.6],"trunk":[5.5,4.6],"slide":[4.5,4.4],
	"camp":[7.,13.5],"bus":[6.5,5.2],"spring":[4.5,9.6],"ruin":[8.,17.],"tractor":[3.6,11.],
	"trail":[5.,5.6],"grave":[2.5,9.4],"board":[2.5,6.4],"block":[5.5,0.],"cart":[3.,7.],"works":[8.,1.75]}
const WORDS:=["GERİ DÖN","KÖYDE KİMSE YOK","SU ZEHİRLİ","YOL KAPALI","DURMAYIN","YARDIM EDİN","DOĞUYA GİTTİK","GECE YOLA ÇIKMA","YAKIT YOK"]

# All of them near a chunk: [middle, direction of the road, kind, seed, kind of road].
static func list(chunk)->Array:
	var out=[]
	var middle=chunk.origin+Vector2.ONE*32.
	for s in chunk.road_segments():
		if not L.plain(int(s[11])):continue
		var a=Vector2(s[0],s[1])
		var ab=Vector2(s[2],s[3])-a
		var length=ab.length()
		if length<.01:continue
		var dir=ab/length
		var t=ceilf(s[7]/EVERY)*EVERY
		while t<s[7]+length:
			var n=roundi(t/EVERY)
			var p=a+dir*(t-s[7])
			t+=EVERY
			if absf(p.x-middle.x)>52. or absf(p.y-middle.y)>52.:continue
			var o=choose(p,dir,int(s[6]),Vector4i(int(s[9]),int(s[10]),int(s[11]),n))
			if not o.is_empty():out.append(o)
	return out

static func choose(p:Vector2,dir:Vector2,road:int,id:Vector4i)->Array:
	var rng=RandomNumberGenerator.new()
	rng.seed=hash(id)^L.SEED^35035
	if rng.randf()>SHARE:return []
	if not L.Landmark.at(p).is_empty():return []
	var town=L.nearest_node(p)
	var near=INF
	if not town.is_empty():near=p.distance_to(town.p)-town.radius
	if near<34. or L.on_bridge(p):return []
	var s=L.sample(p)
	if s[1]<14. or s[10]<14.:return []
	var side=1. if rng.randf()<.5 else -1.
	var across=dir.orthogonal()*side
	var fall=L.slope(p+across*9.).dot(across)
	var many={"ditch":1.2,"stall":1.3 if road>1 else .45,"crash":.8 if road>1 else .2,"trunk":2.4*smoothstep(.3,.7,s[3])+.1,"slide":3. if fall>.32 else 0.,
		"camp":.7,"bus":.6 if road>1 else .15,"spring":.8,"ruin":1.1,"tractor":2.2 if s[5]>.5 else 0.,"trail":1.,"grave":.6,"board":.7,"block":1.6 if near<260. else .2,"cart":.8,"works":1.1 if road==3 and L.road_at(p)[10]>=1.99 else 0.}
	var sum=0.
	for k in many:sum+=many[k]
	var roll=rng.randf()*sum
	var kind=""
	for k in many:
		roll-=many[k]
		if roll<=0.:
			kind=k
			break
	if kind=="":return []
	var off:float=KINDS[kind][1]
	if road==1 and kind in ["stall","crash","bus","trunk","slide"]:off+=.9
	var c=p+across*off
	# No other road, no water and no steps in the ground where it stands.
	if off>0. and absf(absf(L.road_at(c)[0])-off)>1.2 or L.dist(c)<6. or L.sample(c)[10]<5.:return []
	var most=.34 if kind in ["slide","trunk","trail","ditch"] else .17
	if L.slope(c).length()>most:return []
	if kind in ["ruin","camp","block","bus","works"]:
		var h=L.y(c)
		var r:float=KINDS[kind][0]*.7
		for q in [Vector2(r,0),Vector2(-r,0),Vector2(0,r),Vector2(0,-r)]:
			if absf(L.y(c+q)-h)>.75:return []
	return [c,dir,kind,rng.randi(),road,side]

static func along(chunk):
	var all=list(chunk)
	for o in all:
		chunk.forecourts.append(Vector3(o[0].x,o[0].y,KINDS[o[2]][0]))
		chunk.views.append([o[0],KINDS[o[2]][0]*.75])
	for o in all:
		if chunk.inside(o[0]):build(chunk,o)
	queue(chunk)

static func build(chunk,o:Array):
	var c:Vector2=o[0]
	var rng=RandomNumberGenerator.new()
	rng.seed=o[3]
	var wear=maxf(.6,Decay.condition_at(c))
	# +X runs along the road, +Z towards it.
	var yaw:float=o[1].angle() if o[5]>0. else o[1].angle()+PI
	# What finds its own place comes first: the scene moves everything made after it began.
	match o[2]:
		"ditch":car_at(chunk,rng,c,yaw+rng.randf_range(.5,1.1)*(1. if rng.randf()<.5 else -1.),wear,"nose")
		"stall":car_at(chunk,rng,c,yaw+rng.randf_range(-.12,.12),wear,"open")
		"crash":
			car_at(chunk,rng,c+Vector2(-2.1,-.5).rotated(yaw),yaw+.35,wear,"front")
			car_at(chunk,rng,c+Vector2(2.5,.3).rotated(yaw),yaw+PI-.5,wear,"front")
		"slide":
			for k in 9:
				var q=c+Vector2(rng.randf_range(-3.6,3.6),rng.randf_range(-2.2,2.6)).rotated(yaw)
				var r=rng.randf_range(.3,1.05)
				if absf(L.road_at(q)[0])<1.3+r:continue
				Flora.rock(chunk.shadow,chunk.dice(q),L.xyz(q),r,rng.randf_range(.5,.75),Flora.stone_at(q,.2,chunk.near(q)[2]))
				chunk.low(Vector3(q.x,q.y,r*.85),r*1.1)
		"bus":
			if not Fleet.park(chunk,c,yaw,"city" if rng.randf()<.6 else "camper",wear):car_at(chunk,rng,c,yaw,wear,"open")
		"tractor":
			if not Fleet.park(chunk,c,yaw+rng.randf_range(-.8,.8),"tractor" if rng.randf()<.75 else "combine",maxf(.9,wear)):car_at(chunk,rng,c,yaw+.4,wear,"front")
		"ruin":Lots.build(chunk,rng,c,yaw,"ruin",1.,.2)
	var s=new(chunk,c,yaw)
	s.b.tag.y=lerpf(.62,.95,wear)
	match o[2]:
		"stall":s.trail(rng,2.8,4)
		"crash":
			for k in 9:s.box(rng.randf_range(-1.6,2.2),.03,rng.randf_range(-1.4,1.9),rng.randf_range(.1,.4),.04,rng.randf_range(.08,.22),INK if k%2 else GLASS,Basis(Vector3.UP,rng.randf()*TAU))
		"trunk":s.windfall(rng)
		"camp":
			s.tent(-1.6,-1.,[MOSS,BLUE,GOLD][rng.randi_range(0,2)].lerp(Color("8a8472"),.4),rng.randf()<.6)
			for k in 7:
				var a=k*TAU/7.
				s.box(2.4+cos(a)*.62,.1,.8+sin(a)*.62,.32,.26,.3,Color("7d776c"),Basis(Vector3.UP,a))
			s.box(2.4,.05,.8,.9,.05,.9,Color("1d1a18"))
			s.chair(3.9,.6,BLUE.lerp(Color("8a8472"),.5))
			s.chair(2.2,2.5,RED.lerp(Color("8a8472"),.5))
			s.bag(.6,1.9,WOOD)
			s.litter(rng,4.5,9)
		"bus":s.trail(rng,0.,5,2.2)
		"spring":
			var from=s.b.verts.size()
			Lots.piece(s.b,"cesme",rng,Color("a89c86"),1.)
			s.b.place(from,Vector3.ZERO,Basis.IDENTITY,Vector3(0,0,-1.))
			s.hit(0,-1.,1.05,2.4)
			from=s.b.verts.size()
			Lots.bench(s.b,Vector3(2.6,0,-1.2))
			s.litter(rng,2.6,4)
			if not chunk.hides_view(c):chunk.street_tree(c+Vector2(-2.7,-1.6).rotated(yaw),rng.randf_range(7.,10.),chunk.near(c)[2])
		"ruin":
			# The chimney is what stands longest.
			s.box(-2.4,1.9,-2.6,.95,3.8,.8,Color("8c8274"))
			s.box(-2.4,3.85,-2.6,1.1,.2,.95,Color("6f675b"))
			s.hit(-2.4,-2.6,.6,3.8)
		"trail":s.trail(rng,-4.2,9)
		"grave":
			s.box(0,.16,0,2.1,.36,.95,Color("6d5a41"))
			for k in 12:
				var a=k*TAU/12.
				s.box(cos(a)*1.22,.1,sin(a)*.68,.3,.26,.26,Color("918a7c")*rng.randf_range(.85,1.08),Basis(Vector3.UP,a))
			var from=s.b.verts.size()
			s.box(-1.35,.55,0,.07,1.2,.5,WOOD,Basis(Vector3.BACK,.1))
			s.loose(from,"picket",-1.35,0,[[-1.35,0.,.2]],1.1)
			s.box(.5,.42,.1,.34,.16,.24,RED,Basis(Vector3.UP,.6))
			s.hit(0,0,.45,.35)
		"board":
			var word=WORDS[rng.randi_range(0,WORDS.size()-1)]
			var from=s.b.verts.size()
			var wide=maxf(1.5,(word.length()*4+3)*.075)
			var lean=Basis(Vector3.BACK,rng.randf_range(-.07,.07))
			for x in [-wide*.36,wide*.36]:s.box(x,.8,-.05,.1,1.7,.09,WOOD*.8,lean)
			for k in 3:s.box(0,1.12+k*.27,0,wide,.25,.06,Color("a38a66")*rng.randf_range(.8,1.02),lean)
			Sign.text(s.b,0.,1.39,.045,word,.075,Color("5a1c16") if rng.randf()<.6 else Color("22201e"))
			s.loose(from,"stall",0,0,[[-wide*.36,0.,.16],[wide*.36,0.,.16]],1.9)
		"block":s.barrier(rng,o[4])
		"works":s.works(rng)
		"cart":
			# A handcart, its load slid off.
			var from=s.b.verts.size()
			s.box(0,.62,0,1.9,.09,1.05,WOOD)
			for z in [-.5,.5]:s.box(0,.82,z,1.9,.3,.06,WOOD*.85)
			for z in [-.62,.62]:s.b.rod(Vector3(-.1,.42,z),Vector3(-.1,.42,z+.06),.42,INK,10)
			for z in [-.4,.4]:s.b.rod(Vector3(.9,.62,z),Vector3(2.1,.2,z),.04,WOOD,4)
			s.loose(from,"stall",0,0,[[-.5,0.,.5],[.5,0.,.5]],1.)
			s.bag(-1.7,.5,BLUE)
			s.bag(-1.3,-.9,GOLD)
			from=s.b.verts.size()
			s.box(1.2,.22,1.3,.7,.44,.5,WOOD,Basis(Vector3.UP,.5))
			s.loose(from,"crate",1.2,1.3,[[1.2,1.3,.4]],.5)
	s.finish()

# A car that will not go again. what: "open" doors, "front" caved in, "nose" down in the ditch.
static func car_at(chunk,rng:RandomNumberGenerator,p:Vector2,yaw:float,wear:float,what:String):
	var b=chunk.shadow
	var old=b.tag
	b.tag=Vector2(5.,maxf(.7,wear))
	var from=b.verts.size()
	Street.vehicle(b,rng,rng.randf()<.25,rng.randf())
	if what=="front":Street.flatten(b,from)
	if what=="open":
		for z in [-1.,1.]:b.box(Vector3(.75,.84,z*1.28),Vector3(1.,.62,.07),Color("5f5a52"),Basis(Vector3.UP,z*.95))
	Street.place(chunk,p,yaw,from,1.39,.87,4,1.4)
	if what=="nose":b.place(from,L.xyz(p),Basis(Vector3(-sin(yaw),0,cos(yaw)),-.09),L.xyz(p)-Vector3.UP*.06)
	chunk.places.append(["car",p,Fleet.flank(p,yaw,Vector2(2.2,.9))])
	b.tag=old

# What was too heavy to carry on: bags, a chair, a pram, shoes.
func trail(rng:RandomNumberGenerator,from_x:float,n:int,z:=0.):
	for k in n:
		var x=from_x+k*1.15+rng.randf_range(-.3,.3)
		var at=z+rng.randf_range(-1.1,.7)
		match rng.randi_range(0,5):
			0,1:bag(x,at,[RED,BLUE,WOOD,GOLD,MOSS][rng.randi_range(0,4)].lerp(Color("7d776c"),.35))
			2:
				# A pram on its side.
				var from=b.verts.size()
				box(x,.34,at,.72,.36,.46,BLUE.lerp(INK,.5),Basis(Vector3.BACK,.5))
				box(x-.25,.58,at,.36,.3,.44,BLUE.lerp(INK,.35),Basis(Vector3.BACK,.9))
				for s in [-1.,1.]:b.rod(Vector3(x+.1,.13,at+s*.24),Vector3(x+.1,.13,at+s*.28),.14,INK,8)
				loose(from,"seat",x,at,[[x,at,.36]],.7)
			3:chair(x,at,WOOD)
			4:
				var from=b.verts.size()
				box(x,.2,at,.62,.4,.46,Color("a08a64"),Basis(Vector3.UP,rng.randf()*TAU))
				loose(from,"crate",x,at,[[x,at,.34]],.45)
			_:
				for m in 3:box(x+rng.randf_range(-.4,.4),.06,at+rng.randf_range(-.3,.3),.26,.1,.1,INK if m else RED,Basis(Vector3.UP,rng.randf()*TAU))
	litter(rng,2.8,5)

func litter(rng:RandomNumberGenerator,r:float,n:int):
	for k in n:
		var q=Vector2.from_angle(rng.randf()*TAU)*rng.randf()*r
		box(q.x,.045,q.y,rng.randf_range(.14,.36),.03,rng.randf_range(.1,.26),Color(["cfc8b5","a9a292","6f7f8a","8b5a44"][rng.randi_range(0,3)]),Basis(Vector3.UP,rng.randf()*TAU))

# A tree that came down across one lane years ago.
func windfall(rng:RandomNumberGenerator):
	var from=b.verts.size()
	var bark=Color("5f5041")
	var a=Vector3(rng.randf_range(-1.,1.),.42,-4.4)
	var c=Vector3(rng.randf_range(-.8,.8),.3,4.4)
	b.rod(a,c,.36,bark,7,.13)
	b.rod(a+Vector3(0,-.3,-.1),a+Vector3(0,.35,-.4),.66,Color("4b3d30"),7,.5)
	for k in 6:
		var f=a+Vector3(cos(k*1.05),sin(k*1.05),-.35)*Vector3(.4,.4,1.)
		b.rod(f,f+Vector3(cos(k*1.05)*.7,sin(k*1.05)*.7,-.4),.07,Color("4b3d30"),4,.02)
	for k in 11:
		var t=.3+.06*k+rng.randf()*.05
		var foot=a.lerp(c,t)
		var dir=Vector3(rng.randf_range(.5,1.)*(1. if k%2 else -1.),rng.randf_range(.05,.8),rng.randf_range(.3,.9)).normalized()
		var tip=foot+dir*rng.randf_range(1.,2.1)
		tip.y=maxf(tip.y,.1)
		b.rod(foot,tip,.085,bark*.9,4,.03)
		for m in 2:
			var fork=foot.lerp(tip,.45+.25*m)
			b.rod(fork,fork+Vector3(rng.randf_range(-.5,.5),rng.randf_range(0.,.5),rng.randf_range(.1,.7)),.04,bark*.85,3,.012)
	var discs=[]
	for k in 9:
		var q=a.lerp(c,k/8.)
		discs.append([q.x,q.z,.42])
	loose(from,"trunk",0,0,discs,.8)

# One lane was to be mended. The people who began it never came back.
func works(rng:RandomNumberGenerator):
	var orange=Color("c8622c")
	for x in [-7.2,7.2]:
		var from=b.verts.size()
		var lean=Basis(Vector3.BACK,rng.randf_range(-.06,.06)) if x<0. or rng.randf()<.5 else Basis(Vector3.BACK,1.45)
		var down=lean.y.y<.5
		for z in [-.95,.95]:box(x,.5 if not down else .1,z,.07,1.,.07,INK,lean)
		for h in [.55,.92]:
			for k in 6:box(x+(h if down else 0.),h if not down else .12,-1.1+k*.44,.05,.2,.44,RED if k%2 else IVORY,lean)
		loose(from,"stall",x,0,[[x,-.9,.2],[x,0.,.2],[x,.9,.2]],1.05)
	# Cones along the middle of the road, some rolled away.
	for k in 6:
		if rng.randf()<.2:continue
		var x=-6.+k*2.4+rng.randf_range(-.2,.2)
		var z=1.5+rng.randf_range(-.12,.12)
		var from=b.verts.size()
		if rng.randf()<.3:
			z+=rng.randf_range(-.9,.2)
			b.rod(Vector3(x,.17,z),Vector3(x+.62,.07,z+.2),.17,orange,8,.05)
		else:
			box(x,.03,z,.4,.06,.4,INK)
			b.rod(Vector3(x,.05,z),Vector3(x,.36,z),.16,orange,8,.1)
			b.rod(Vector3(x,.36,z),Vector3(x,.5,z),.1,IVORY,8,.075)
			b.rod(Vector3(x,.5,z),Vector3(x,.68,z),.075,orange,8,.04)
		loose(from,"stall",x,z,[[x,z,.18]],.6)
	# The heap of grit nobody spread, with grass in it by now, and what they worked with.
	var heap=Color("8d877a")
	for q in [[3.1,-.5,1.3,.62,.42],[3.9,-.3,.95,.4,.3],[2.4,-.7,.85,.34,.28],[3.3,.2,.9,.3,.35]]:
		b.rod(Vector3(q[0],-.1,q[1]),Vector3(q[0]+rng.randf_range(-.12,.12),q[3],q[1]),q[2],heap*rng.randf_range(.92,1.06),9,q[4])
	hit(3.2,-.5,1.35,.8)
	var from=b.verts.size()
	b.rod(Vector3(4.1,.1,.5),Vector3(3.5,1.45,-.1),.025,WOOD,4)
	box(3.45,1.55,-.15,.26,.34,.05,INK,Basis(Vector3.UP,.7))
	for k in 3:b.rod(Vector3(-4.6,.21+(.36 if k==2 else 0.),-.75+k*.42-(.63 if k==2 else 0.)),Vector3(-1.4,.21+(.36 if k==2 else 0.),-.75+k*.42-(.63 if k==2 else 0.)),.2,Color("8f8a80")*(1.-.06*k),9)
	hit(-3.,-.5,.7,.6)
	hit(-3.9,-.5,.6,.6)
	hit(-2.1,-.5,.6,.6)
	box(.4,.2,.1,.9,.4,.6,Color("b0863a"),Basis(Vector3.UP,.3))
	box(.4,.42,.1,.8,.06,.5,INK,Basis(Vector3.UP,.3))
	hit(.4,.1,.5,.5)
	litter(rng,5.,7)

# A road block, given up: barriers and sandbags to both sides of a gap, a board, a brazier.
func barrier(rng:RandomNumberGenerator,road:int):
	for s in [-1.,1.]:
		for k in 2:
			var z=s*(2.7+k*1.75)
			var from=b.verts.size()
			if road==3 and k==0:
				box(0,.42,z,.55,.84,1.6,Color("b8b2a4"))
				for h in [.3,.62]:box(.285,h,z,.02,.16,1.6,RED if h<.5 else IVORY)
				loose(from,"barrier",0,z,[[0.,z-.45,.42],[0.,z+.45,.42]],.9)
			else:
				for j in 3:
					for m in 2:box(rng.randf_range(-.06,.06),.17+j*.33,z-.4+m*.8,.62,.32,.78,Color("9a8a68")*rng.randf_range(.86,1.08))
				loose(from,"sandbags",0,z,[[0.,z-.4,.42],[0.,z+.4,.42]],1.)
	var from=b.verts.size()
	for x in [-.45,.45]:box(2.1+x,.75,-5.4,.08,1.5,.08,INK)
	box(2.1,1.35,-5.4,1.9,.62,.06,Color("b3372c"))
	Sign.text(b,2.1,1.35,-5.35,"DUR",.09,IVORY)
	loose(from,"stall",2.1,-5.4,[[1.7,-5.4,.16],[2.5,-5.4,.16]],1.6)
	from=b.verts.size()
	b.rod(Vector3(-1.8,0,5.7),Vector3(-1.8,.85,5.7),.3,Color("5a4033"),9)
	loose(from,"drum",-1.8,5.7,[[-1.8,5.7,.33]],.9)
	litter(rng,5.,10)

# The way out of a town that everybody took at once: a line of cars that ended there.
static func queue(chunk):
	var town=L.nearest_node(chunk.origin+Vector2.ONE*32.)
	if town.is_empty() or town.size>3 or town.p.distance_to(chunk.origin+Vector2.ONE*32.)>town.radius+170.:return
	var id=Identity.of(town)
	if id.edge.z==0 or not id.fate in ["panic","siege","flood","fire"]:return
	for e in L.trunks_of(id.edge.x,id.edge.y):
		if e.id!=id.edge:continue
		var pts=e.pts.duplicate()
		if pts[0].distance_to(town.p)>pts[-1].distance_to(town.p):pts.reverse()
		var n=[0,4,6,9][town.size]
		var run=0.
		var k=0
		var next=6.
		for i in pts.size()-1:
			var d=pts[i].distance_to(pts[i+1])
			while next<run+d and k<n:
				var dir=(pts[i+1]-pts[i])/d
				var q=pts[i]+dir*(next-run)
				var rng=RandomNumberGenerator.new()
				rng.seed=hash(Vector4i(e.id.x,e.id.y,e.id.z,k))^L.SEED^777
				next+=rng.randf_range(5.8,10.5)
				k+=1
				# On the right, half on the verge where the road is narrow.
				var p=q+Vector2(-dir.y,dir.x)*(3.3 if e.kind>1 else 4.4)
				if not chunk.inside(p) or L.on_bridge(q) or L.dist(p)<5. or L.slope(p).length()>.25 or chunk.on_forecourt(p):continue
				var road=L.road_at(p)
				if absf(road[0])<2.9 or absf(road[0])>5.2:continue
				if Street.runner(chunk,p,dir.angle(),.06):continue
				car_at(chunk,rng,p,dir.angle()+rng.randf_range(-.09,.09),maxf(.66,Decay.condition_at(p)),["open","","","front"][rng.randi_range(0,3)])
				chunk.forecourts.append(Vector3(p.x,p.y,2.6))
				if rng.randf()<.5:
					var s=new(chunk,p+Vector2(-dir.y,dir.x)*2.7,dir.angle())
					s.b.tag.y=.7
					s.trail(rng,-1.5,3)
					s.finish()
			run+=d
