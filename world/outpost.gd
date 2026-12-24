extends "res://world/sights.gd"
# Draws what world/landmark.gd found a place for. A place is a list of pieces in its own
# frame, z towards its gate; every chunk builds the pieces whose middle it holds.
const Landmark=preload("res://world/landmark.gd")
const Decor_=preload("res://world/decor.gd")
const OLIVE:=Color("5c6343")
const HULL:=Color("70402f")
const BOXES:=["8c3f33","3f6480","a9803a","4d6b4c","7d7f7a","8a5a3a"]
const CARRIERS:=[["b03a34","NORTHLINE"],["2f5f94","BLUEBIRD"],["c98f2e","MERIDIAN"]]

static func along(chunk):
	var area=Rect2(chunk.origin,Vector2.ONE*chunk.SIZE)
	for s in Landmark.near(area.grow(10.)):
		chunk.grounds.append(s.cover)
		for r in s.paved:pave(chunk,area,r)
		# Those with people have their own hand: world/haven.gd.
		if s.kind in Landmark.Safe.KINDS:continue
		for o in pieces(s):
			# No grass comes up through a floor, whichever chunk has the house.
			if o.has("build") and area.grow(o.w).has_point(o.p):pave(chunk,area,PackedFloat32Array([o.p.x,o.p.y,cos(s.yaw+o.way),sin(s.yaw+o.way),o.w*.5+1.,o.d*.5+1.]))
			if not area.has_point(o.p):continue
			if o.has("build"):raise_(chunk,s,o)
			elif o.kind=="tree":
				chunk.grow(o.p,o.h,Flora.BROAD,chunk.near(o.p)[2])
				chunk.solids.append(Vector3(o.p.x,o.p.y,.35))
			elif o.kind=="park":Fleet.park(chunk,o.p,s.yaw+o.way,o.what,.75)
			else:draw_(chunk,s,o)

# Cells of 4 m in which no grass is sown.
static func pave(chunk,area:Rect2,r:PackedFloat32Array):
	for i in 16:
		for j in 16:
			var q=area.position+Vector2(i+.5,j+.5)*4.
			if Landmark.outside(r,q)<1.:chunk.paved[Vector2i((q/4.).floor())]=true

static func raise_(chunk,s:Dictionary,o:Dictionary):
	var rng=RandomNumberGenerator.new()
	rng.seed=o.seed
	var spec=Building.hall(rng,o.build,o.w,o.d) if o.get("hall",false) else Building.civic(rng,o.build,o.w,o.d)
	if o.has("floor"):spec.floor_at=o.floor
	if o.has("wall"):spec.wall=o.wall
	if o.has("label"):spec.label=o.label
	chunk.props.append(Building.raise(spec,o.p,s.yaw+o.way,chunk.near(o.p)[2]))
	chunk.footprints.append([o.p,s.yaw+o.way,o.w*.5+.3,o.d*.5+.3])

static func pieces(s:Dictionary)->Array:
	Landmark.lock.lock()
	var had=s.get("list")
	Landmark.lock.unlock()
	if had!=null:return had
	var rng=RandomNumberGenerator.new()
	rng.seed=s.seed
	var g={"s":s,"rng":rng,"out":[]}
	match s.kind:
		"airport":airport(g)
		"base":camp_(g)
		"depot":depot(g)
		"port":port(g)
		"pier":
			var n=ceili(s.half.y*2./4.)
			for k in n:stand_(g,"deck",0.,-s.half.y+(k+.5)*s.half.y*2./n,0.,{"long":s.half.y*2./n,"last":k==0,"first":k==n-1})
			if rng.randf()<.7:stand_(g,"dinghy",3.1,-s.half.y*.4,PI*.5+rng.randf_range(-.2,.2))
		"tower":stand_(g,"tank",0.,0.,0.,{"high":true})
		"mill":
			for k in 3:stand_(g,"mill",-17.+k*17.,rng.randf_range(-3.,3.),rng.randf_range(-.3,.3),{"state":rng.randi_range(0,3)})
		"bunker":shelter_(g)
		"vault":vault_(g)
	if s.lane.size()>0:lane(g)
	more_(g)
	# No tree grows through a roof.
	var houses=g.out.filter(func(o):return o.has("build"))
	g.out=g.out.filter(func(o):return o.kind!="tree" or not houses.any(func(h):var d=(o.p-h.p).rotated(-g.s.yaw-h.way);return absf(d.x)<h.w*.5+1.2 and absf(d.y)<h.d*.5+1.2))
	Landmark.lock.lock()
	s.list=g.out
	Landmark.lock.unlock()
	return g.out

# What people worked and waited among, wherever there is room for it. Dice of its own.
const MORE_:={
	"airport":[["hall","diner",12.,9.5,1,Rect2(60.,62.,40.,40.)],["hall","garage",13.,10.,1,Rect2(-110.,66.,50.,40.)],["belt","",6.,2.4,3,Rect2(-60.,-14.,140.,52.)],["cones","",3.,3.,5,Rect2(-150.,-20.,260.,60.)],["radar","",4.,4.,1,Rect2(14.,-68.,70.,20.)],["tug","",5.,2.4,3,Rect2(-150.,-14.,230.,52.)],["flood2","",2.,2.,3,Rect2(-150.,34.,240.,14.)]],
	"port":[["hall","diner",12.,9.5,1,Rect2(-90.,8.,90.,24.)],["reels","",4.,2.4,4,Rect2(-90.,-24.,180.,40.)],["buoys","",3.,2.4,3,Rect2(-90.,-28.,180.,20.)],["lift2","",3.4,1.6,3,Rect2(-90.,-24.,180.,44.)],["pallets","",3.,2.6,6,Rect2(-90.,-24.,180.,50.)],["flood2","",2.,2.,4,Rect2(-90.,-26.,180.,50.)]],
	"base":[["hall","clubhouse",14.,10.,1,Rect2(-90.,-70.,180.,140.)],["pallets","",3.,2.6,5,Rect2(-80.,-60.,160.,110.)],["wash","",5.,2.,2,Rect2(-80.,0.,90.,56.)],["course","",12.,3.,1,Rect2(-80.,-64.,160.,100.)],["flood2","",2.,2.,4,Rect2(-80.,-60.,160.,116.)],["cones","",3.,3.,2,Rect2(-20.,20.,40.,40.)]],
	"depot":[["pallets","",3.,2.6,2,Rect2(-22.,-18.,44.,36.)],["reels","",4.,2.4,1,Rect2(-22.,-18.,44.,36.)]]}
# Half the ground each piece takes, as far as another must keep away.
const TAKES:={"plane":Vector2(20.,20.),"hangar":Vector2(20.,18.),"control":Vector2(5.,5.),"stack":Vector2(6.4,1.7),"crane":Vector2(9.,9.),"helipad":Vector2(9.,9.),"copter":Vector2(9.,9.),"panzer":Vector2(4.6,4.6),"army_truck":Vector2(4.4,4.4),"army_tent":Vector2(5.,5.),"wreck":Vector2(2.8,2.8),"park":Vector2(5.4,5.4),"light_plane":Vector2(6.,6.),
	"basin":Vector2(9.,9.),"tank":Vector2(4.,4.),"pumphouse":Vector2(5.,4.),"gatehouse":Vector2(6.,4.),"watch":Vector2(3.,3.),"mast":Vector2(3.,3.),"baggage":Vector2(3.,3.),"stairs":Vector2(5.,5.),"fuel":Vector2(4.,4.),"pipes":Vector2(4.,4.),"nets":Vector2(3.,3.)}
static func more_(g:Dictionary):
	if not MORE_.has(g.s.kind):return
	var rng=RandomNumberGenerator.new()
	rng.seed=hash(int(g.s.seed)*7+67)
	var had=[]
	for o in g.out:
		if o.kind in ["tarmac2","stripe","digits","strip","kerb","mesh"]:continue
		var at:Vector2=o.at if o.has("at") else (o.p-g.s.p).rotated(-g.s.yaw)
		var half:Vector2=TAKES.get(o.kind,Vector2(2.,2.))
		if o.has("build"):
			half=Vector2(o.w,o.d)*.5+Vector2(1.,1.)
			# Its door, and the way to it.
			had.append(Rect2(at.x-3.,at.y,6.,half.y+4.))
		had.append(Rect2(at-half,half*2.))
	# The way in.
	had.append(Rect2(-6.,0.,12.,g.s.half.y+4.))
	var edge:Vector2=g.s.half-Vector2(4.,4.)
	for q in MORE_[g.s.kind]:
		for i in q[4]:
			for n in 40:
				var half=Vector2(q[2],q[3])*.5
				if q[0]=="hall" and facing(g.s.yaw)%2==1:half=Vector2(half.y,half.x)
				var area:Rect2=q[5]
				var at=Vector2(rng.randf_range(area.position.x,area.end.x),rng.randf_range(area.position.y,area.end.y))
				if absf(at.x)+half.x>edge.x or absf(at.y)+half.y>edge.y:continue
				var r=Rect2(at-half,half*2.).grow(1.4)
				if had.any(func(o):return o.intersects(r)):continue
				had.append(Rect2(at-half,half*2.))
				var o={"kind":"house" if q[0]=="hall" else q[0],"p":g.s.p+at.rotated(g.s.yaw),"at":at,"way":0. if q[0]=="hall" else rng.randf_range(-.2,.2),"seed":rng.randi()}
				if q[0]=="hall":o.merge({"build":q[1],"w":q[2],"d":q[3],"hall":true,"way":facing(g.s.yaw)*PI*.5})
				g.out.append(o)
				break

# A loading belt on wheels, its end in the air.
func belt_(_o:Dictionary,rng:RandomNumberGenerator):
	box(0,.6,0,3.4,.5,1.5,Color("c98f2e"))
	box(-1.2,1.1,.3,.8,.6,.8,Color("c98f2e")*.9)
	b.box(Vector3(.4,1.5,0),Vector3(5.4,.16,.8),INK*1.2,Basis(Vector3.BACK,.26))
	for z in [-.44,.44]:b.box(Vector3(.4,1.6,z),Vector3(5.4,.22,.06),STEEL_,Basis(Vector3.BACK,.26))
	for x in [-1.1,1.1]:for z in [-.7,.7]:b.rod(Vector3(x,.34,z-.1),Vector3(x,.34,z+.1),.34,INK,9)
	if rng.randf()<.6:b.box(Vector3(.2,1.8,0),Vector3(.6,.36,.4),Color("7a3b34"),Basis(Vector3.BACK,.26))
	for x in [-1.4,0.,1.4]:hit(x,0,.8,1.6)
	return Vector2(2.6,1.)

func cones_(_o:Dictionary,rng:RandomNumberGenerator):
	for k in 5:
		var from=b.verts.size()
		var q=Vector3(rng.randf_range(-1.4,1.4),0,rng.randf_range(-1.4,1.4))
		box(q.x,.03,q.z,.4,.05,.4,INK)
		if rng.randf()<.7:
			b.rod(q,q+Vector3(0,.7,0),.15,Color("c9602c"),7,.03)
			b.rod(q+Vector3(0,.3,0),q+Vector3(0,.42,0),.1,IVORY_,7,.08)
		else:b.rod(q+Vector3(0,.15,0),q+Vector3(.7,.05,.1),.15,Color("c9602c"),7,.03)
		loose(from,"post",q.x,q.z,[[q.x,q.z,.2]],.6)

func radar_(_o:Dictionary,rng:RandomNumberGenerator):
	for x in [-1.,1.]:for z in [-1.,1.]:b.rod(Vector3(x*1.5,0,z*1.5),Vector3(x*.8,5.6,z*.8),.1,Color("b8483c"),5)
	for y in [1.8,3.6]:
		for turn in 4:
			var d=Vector2(1.5-.7*y/5.6,1.5-.7*y/5.6)
			var a=d.rotated(turn*PI*.5)
			var c=d.rotated((turn+1)*PI*.5)
			b.rod(Vector3(a.x,y,a.y),Vector3(c.x,y,c.y),.05,IVORY_,4)
	box(0,5.7,0,2.2,.2,2.2,STEEL_)
	b.rod(Vector3(0,5.8,0),Vector3(0,6.6,0),.2,STEEL_,7)
	var turn=Basis(Vector3.UP,rng.randf()*TAU)
	for k in 7:b.box(Vector3(0,7.1,0)+turn*Vector3((k-3)*.62,0,absf(k-3)*.12),Vector3(.6,1.2,.06),Color("b8483c") if k%2 else IVORY_,turn*Basis(Vector3.UP,(k-3)*-.16))
	for x in [-1.,1.]:for z in [-1.,1.]:hit(x*1.4,z*1.4,.4,5.)
	return Vector2(2.,2.)

# The small tractor and what it pulled.
func tug_(_o:Dictionary,rng:RandomNumberGenerator):
	box(-1.5,.55,0,1.7,.55,1.2,Color("d9d5c6"))
	box(-1.9,.95,0,.7,.4,1.1,Color("c98f2e"))
	box(-1.2,1.,0,.5,.3,.5,INK)
	box(1.,.5,0,2.2,.12,1.3,STEEL_)
	for x in [-2.,-1.,.3,1.7]:for z in [-.6,.6]:b.rod(Vector3(x,.24,z-.08),Vector3(x,.24,z+.08),.24,INK,8)
	for k in 4:if rng.randf()<.8:box(.3+k*.45,.75,rng.randf_range(-.3,.3),.42,rng.randf_range(.3,.5),.6,[Color("6b4a34"),Color("35445a"),Color("7a3b34"),Color("4c5a48")][k],Basis(Vector3.UP,rng.randf_range(-.4,.4)))
	for x in [-1.6,0.,1.4]:hit(x,0,.7,1.1)
	return Vector2(2.4,.9)

func flood2_(_o:Dictionary,_rng:RandomNumberGenerator):
	b.rod(Vector3.ZERO,Vector3(0,9.,0),.16,STEEL_,7,.1)
	box(0,9.,0,2.2,.16,.2,STEEL_)
	for x in [-.8,0.,.8]:
		box(x,9.1,.2,.5,.4,.3,INK)
		box(x,9.05,.36,.42,.32,.02,Color("c9cbb8"))
	box(0,.3,0,.7,.6,.7,CONCRETE_)
	hit(0,0,.45,9.)

func reels_(_o:Dictionary,rng:RandomNumberGenerator):
	for k in 2:
		var x=-1.+k*2.
		for z in [-.55,.55]:b.rod(Vector3(x,.8,z-.05),Vector3(x,.8,z+.05),.8,WOOD,12)
		b.rod(Vector3(x,.8,-.5),Vector3(x,.8,.5),.52 if rng.randf()<.7 else .24,INK*1.2,10)
		hit(x,0,.8,1.6)
	return Vector2(1.8,.8)

func buoys_(_o:Dictionary,rng:RandomNumberGenerator):
	for k in 3:
		var q=Vector3(-.9+k*.9,0,rng.randf_range(-.4,.4))
		var c=[Color("b8483c"),Color("4f8a5b"),Color("d3a13e")][k]
		b.rod(q,q+Vector3(0,.7,0),.42,c,9,.36)
		b.rod(q+Vector3(0,.7,0),q+Vector3(0,1.9,0),.26,c,7,.06)
		b.rod(q+Vector3(0,.3,0),q+Vector3(0,.42,0),.44,IVORY_,9)
		hit(q.x,q.z,.45,1.8)
	return Vector2(1.4,.8)

func lift2_(_o:Dictionary,rng:RandomNumberGenerator):
	var from=b.verts.size()
	Decor_.thing(b,"forklift",Vector3(1.1,2.2,2.1),rng)
	b.place(from,Vector3.ZERO,Basis(Vector3.UP,PI*.5),Vector3.ZERO)
	for x in [-.7,.3]:hit(x,0,.65,2.)
	return Vector2(1.3,.7)

func pallets_(_o:Dictionary,rng:RandomNumberGenerator):
	for k in 2:
		var from=b.verts.size()
		Decor_.thing(b,"pallet",Vector3(1.2,1.,1.),rng)
		b.place(from,Vector3.ZERO,Basis(Vector3.UP,rng.randf_range(-.3,.3)),Vector3(-.7+k*1.4,0,rng.randf_range(-.4,.4)))
		hit(-.7+k*1.4,0,.62,1.)
	return Vector2(1.4,.8)

# Where they washed: a trough of taps under a roof.
func wash_(_o:Dictionary,rng:RandomNumberGenerator):
	box(0,.75,0,4.4,.2,.9,STEEL_)
	for x in [-2.,2.]:
		box(x,.35,0,.2,.7,.8,CONCRETE_)
		b.rod(Vector3(x,0,-.6),Vector3(x,2.4,-.6),.06,STEEL_,5)
	b.rod(Vector3(-2.,1.15,0),Vector3(2.,1.15,0),.04,STEEL_,5)
	for k in 6:b.rod(Vector3(-1.6+k*.64,1.15,0),Vector3(-1.6+k*.64,1.05,.16),.025,Color("a5633f"),4)
	box(0,2.45,-.2,4.8,.06,1.7,OLIVE,Basis(Vector3.RIGHT,.1))
	for x in [-1.4,0.,1.4]:hit(x,0,.62,1.1)
	return Vector2(2.2,.7)

# The run the recruits cursed: a wall, a beam, tyres.
func course_(_o:Dictionary,rng:RandomNumberGenerator):
	box(-4.4,1.,0,.2,2.,2.4,WOOD)
	for z in [-.8,.8]:hit(-4.4,z,.5,2.)
	for x in [-1.6,1.6]:b.rod(Vector3(x,0,0),Vector3(x,.9,0),.1,WOOD,5)
	b.rod(Vector3(-2.,.95,0),Vector3(2.,.95,0),.12,WOOD*1.1,6)
	hit(-1.6,0,.3,.9)
	hit(1.6,0,.3,.9)
	for k in 6:b.rod(Vector3(3.4+(k/2)*.9,.02,-.45+(k%2)*.9),Vector3(3.4+(k/2)*.9,.2,-.45+(k%2)*.9),.42,INK*(1.+.2*rng.randf()),9)

static func stand_(g:Dictionary,kind:String,x:float,z:float,way:=0.,more:={}):
	var o={"kind":kind,"p":g.s.p+Vector2(x,z).rotated(g.s.yaw),"at":Vector2(x,z),"way":way,"seed":g.rng.randi()}
	o.merge(more)
	g.out.append(o)

static func house2(g:Dictionary,kind:String,x:float,z:float,w:float,d:float,way:=0.,more:={}):
	stand_(g,"house",x,z,way,{"build":kind,"w":w,"d":d}.merged(more))

# The way from the gate to the road.
static func lane(g:Dictionary):
	var a:Vector2=g.s.lane[0]
	var b:Vector2=g.s.lane[1]
	var n=ceili(a.distance_to(b)/7.)
	for k in n:
		var p=a.lerp(b,(k+.5)/n)
		if absf(L.road_at(p)[0])<3.4:continue
		g.out.append({"kind":"strip","p":p,"way":(b-a).angle()-g.s.yaw,"seed":g.rng.randi(),"long":a.distance_to(b)/n,"wide":2.9})
	stand_(g,"notice",4.6,g.s.half.y+3.,0.,{"word":{"airport":"HAVAALANI","base":"ASKERİ BÖLGE","port":"LİMAN","depot":"SU İŞLERİ"}.get(g.s.kind,"")})

static func fence(g:Dictionary,wired:bool,gate:=6.,sides:=4):
	var half:Vector2=g.s.half-Vector2(1.,1.)
	for turn in sides:
		var run=half.x if turn%2==0 else half.y
		var off=half.y if turn%2==0 else half.x
		var n=ceili(run*2./5.)
		for k in n:
			var x=-run+(k+.5)*run*2./n
			if turn==0 and absf(x)<gate or g.rng.randf()<.09:continue
			var at=Vector2(x,off).rotated(turn*PI*.5)
			stand_(g,"mesh",at.x,at.y,turn*PI*.5,{"long":run*2./n,"wired":wired,"flat":g.rng.randf()<.09})

static func airport(g:Dictionary):
	var rng:RandomNumberGenerator=g.rng
	var club=rng.randi_range(0,2)
	# Runway in slabs, with its markings; then taxiway, links and apron.
	var hx:float=g.s.half.x-8.
	var slabs=roundi(hx*2./15.)
	var x0=-(slabs-1)*7.5
	for k in slabs:
		for j in 2:stand_(g,"tarmac2",x0+k*15.,-90.5+j*17.,0.,{"size":Vector2(15.,17.),"mark":"edge%d"%(1 if j else -1)})
		if k>2 and k<slabs-3 and k%2==0:stand_(g,"stripe",x0+k*15.,-82.,0.,{"size":Vector2(9.,.9)})
	for e in [-1.,1.]:
		for k in 8:stand_(g,"stripe",e*(hx-21.),-95.+k*3.7,0.,{"size":Vector2(16.,1.5)})
		stand_(g,"digits",e*(hx-46.),-82.,PI*.5*e,{"word":"09" if e<0. else "27"})
	for k in slabs-4:stand_(g,"tarmac2",x0+30.+k*15.,-36.,0.,{"size":Vector2(15.,16.),"mark":"mid"})
	for x in [45.-hx,0.,hx-45.]:for k in 2:stand_(g,"tarmac2",x,-65.5+k*14.5+.5,0.,{"size":Vector2(16.,14.6),"mark":""})
	for i in 20:for j in 4:stand_(g,"tarmac2",-182.5+i*15.,-19.75+j*16.5-1.,0.,{"size":Vector2(15.,16.5),"mark":"slab"})
	for i in 8:for j in 2:stand_(g,"tarmac2",-46.+i*16.,75.+j*18.,0.,{"size":Vector2(16.,18.),"mark":""})
	house2(g,"airport",10.,54.,39.,13.)
	stand_(g,"control",44.,56.)
	stand_(g,"hangar",-120.,56.,PI,{"open":true})
	stand_(g,"hangar",-164.,56.,PI,{"open":rng.randf()<.5})
	# Those that never left, and the one that tried.
	stand_(g,"plane",-46.,12.,-PI*.5+rng.randf_range(-.06,.06),{"part":"whole","club":club})
	stand_(g,"plane",12.,10.,-PI*.5+rng.randf_range(-.05,.05),{"part":"gear","club":(club+1)%3})
	var x=rng.randf_range(90.,minf(190.,hx-30.))*(1. if rng.randf()<.5 else -1.)
	stand_(g,"plane",x,-66.,rng.randf_range(-.5,-.2),{"part":"front","club":club})
	stand_(g,"plane",x-34.,-78.,rng.randf_range(-.1,.3),{"part":"tail","club":club})
	for k in 7:stand_(g,"scrap",x-20.+rng.randf_range(-16.,16.),-72.+rng.randf_range(-9.,9.))
	for k in 3:stand_(g,"light_plane",-140.+k*17.,20.+rng.randf_range(-4.,4.),rng.randf()*TAU)
	stand_(g,"stairs",-40.,3.,PI*.5)
	stand_(g,"park",70.,14.,.4,{"what":"fire"})
	stand_(g,"park",82.,24.,-.3,{"what":"water"})
	for k in 6:stand_(g,"baggage",-16.+k*7.+rng.randf_range(-2.,2.),30.+rng.randf_range(-3.,3.),rng.randf()*TAU)
	for k in 12:stand_(g,"wreck",-46.+k*9.,(74. if k%2 else 90.)+rng.randf_range(-2.,2.),PI*.5+rng.randf_range(-.2,.2))
	stand_(g,"park",-34.,68.,.1,{"what":"city"})
	for k in 3:stand_(g,"fuel",106.+k*8.,56.,PI*.5)
	stand_(g,"sock",60.,-52.)
	for k in 9:stand_(g,"refuge",150.+rng.randf_range(-22.,22.),60.+rng.randf_range(-20.,20.),rng.randf()*TAU)
	for k in 26:stand_(g,"tree",rng.randf_range(10.-hx,hx-10.),rng.randf_range(80.,106.) if rng.randf()<.6 else rng.randf_range(-108.,-102.),0.,{"h":rng.randf_range(3.,7.)})
	fence(g,true,34.)

static func camp_(g:Dictionary):
	var rng:RandomNumberGenerator=g.rng
	var hx:float=g.s.half.x
	var hz:float=g.s.half.y
	fence(g,true)
	for q in [[0.,34.,10.,60.],[0.,4.,148.,10.],[-52.,-26.,44.,44.]]:
		var nx=maxi(1,roundi(q[2]/12.))
		var nz=maxi(1,roundi(q[3]/12.))
		for i in nx:for j in nz:stand_(g,"tarmac2",q[0]+(i+.5-nx*.5)*q[2]/nx,q[1]+(j+.5-nz*.5)*q[3]/nz,0.,{"size":Vector2(q[2]/nx,q[3]/nz),"mark":"slab"})
	for x in [-1.,1.]:for z in [-1.,1.]:stand_(g,"watch",x*(hx-7.),z*(hz-7.),atan2(z,x),{"down":rng.randf()<.2})
	stand_(g,"gatehouse",0.,hz-3.)
	for k in 5:stand_(g,"sandbags",-9.+k*4.5+rng.randf_range(-.6,.6),hz+6.+rng.randf_range(-1.,1.),rng.randf_range(-.25,.25))
	house2(g,"barracks",-46.,40.,29.25,11.)
	house2(g,"barracks",-46.,20.,29.25,11.)
	house2(g,"hq",40.,24.,19.5,13.)
	house2(g,"depot",62.,-46.,22.,13.,0.,{"hall":true,"wall":OLIVE*1.15})
	stand_(g,"helipad",50.,-20.)
	stand_(g,"copter",50.,-20.,rng.randf()*TAU)
	stand_(g,"mast",22.,40.)
	for k in 5:
		if k!=2:stand_(g,"army_truck",-68.+k*8.,-36.,PI*.5+rng.randf_range(-.08,.08))
	stand_(g,"panzer",-52.,-12.,rng.randf_range(-.4,.4),{"burnt":rng.randf()<.5})
	stand_(g,"panzer",14.,52.,-.9,{"burnt":true})
	stand_(g,"park",-72.,-12.,.2,{"what":"water"})
	for k in 5:stand_(g,"army_tent",-8.+(k%3)*13.,-34.-(k/3)*13.,rng.randf_range(-.05,.05))
	for k in 6:stand_(g,"crates2",rng.randf_range(-20.,30.),rng.randf_range(-22.,-10.),rng.randf()*TAU)
	for k in 4:stand_(g,"sandbags",-20.+k*14.,12.+rng.randf_range(-1.,1.),rng.randf_range(-.6,.6))
	for k in 6:stand_(g,"target",-14.+k*5.,-hz+4.,0.)
	stand_(g,"flag",26.,14.)
	for k in 14:stand_(g,"tree",rng.randf_range(-hx+5.,hx-5.),rng.randf_range(-hz+5.,-hz+16.) if k%2 else rng.randf_range(44.,56.),0.,{"h":rng.randf_range(4.,9.)})

static func depot(g:Dictionary):
	fence(g,false,5.)
	stand_(g,"basin",-12.,-6.)
	stand_(g,"basin",9.,-6.)
	stand_(g,"tank",18.,10.,0.,{"high":true})
	stand_(g,"pumphouse",-14.,12.)
	stand_(g,"park",2.,10.,g.rng.randf_range(-.3,.3),{"what":"water"})
	if g.rng.randf()<.6:stand_(g,"park",0.,15.5,g.rng.randf_range(-.2,.2),{"what":"water"})
	for k in 3:stand_(g,"pipes",-2.+k*2.2,-6.,PI*.5)

static func port(g:Dictionary):
	var rng:RandomNumberGenerator=g.rng
	var hx:float=g.s.half.x
	var hz:float=g.s.half.y
	for i in 12:for j in 4:stand_(g,"tarmac2",(i-5.5)*hx/6.,(j-1.5)*hz*.5,0.,{"size":Vector2(hx/6.,hz*.5),"mark":"slab"})
	for i in 23:stand_(g,"kerb",(i-11.)*8.,-hz,0.,{"size":8.02})
	for e in [-1.,1.]:for j in 4:stand_(g,"kerb",e*hx,-hz+4.+j*8.,PI*.5*e,{"size":8.02})
	for x in [-46.,24.]:stand_(g,"crane",x,-hz+11.,0.,{"swing":rng.randf_range(-3.,8.)})
	# Stacks of containers, some of them come down.
	for i in 5:
		for j in 3:
			if rng.randf()<.84:stand_(g,"stack",-72.+i*13.4,-6.+j*6.4,rng.randf_range(-.02,.02),{"tall":rng.randi_range(1,3)})
	for k in 4:stand_(g,"stack",2.+rng.randf_range(-4.,4.)+k*6.,rng.randf_range(-6.,2.),rng.randf()*TAU,{"tall":1})
	house2(g,"depot",40.,12.,26.,14.,0.,{"hall":true})
	house2(g,"depot",70.,12.,26.,14.,0.,{"hall":true})
	house2(g,"police",18.,22.,13.,10.,0.,{"label":"GÜMRÜK"})
	stand_(g,"ship",-26.,-hz-9.5,0.,{"list":rng.randf_range(-.1,-.04)})
	stand_(g,"dinghy",66.,-hz-3.,.1)
	stand_(g,"nets",72.,-hz+5.)
	for k in 4:stand_(g,"park",-60.+k*16.,hz-7.,rng.randf_range(-.1,.1),{"what":["semi","truck","semi","loader"][k]})
	for k in 8:stand_(g,"crates2",rng.randf_range(-20.,85.),rng.randf_range(-24.,-10.),rng.randf()*TAU)
	stand_(g,"beacon",hx-4.,-hz+4.)
	fence(g,true,8.,1)

static func shelter_(g:Dictionary):
	var s=g.s
	house2(g,"bunker",0.,-6.,16.25,11.,0.,{"floor":s.h-2.})
	stand_(g,"ramp",0.,9.,0.)
	stand_(g,"vents",0.,-14.6,0.)
	for k in 3:stand_(g,"sandbags",-8.+k*2.4,14.5,g.rng.randf_range(-.2,.2))
	stand_(g,"mesh",9.,14.,.3,{"long":5.,"wired":true,"flat":true})
	stand_(g,"notice",5.4,17.,0.,{"word":"SIĞINAK"})

# An army command under the ground: a wide sunken way down to a blast door, all of it behind wire.
static func vault_(g:Dictionary):
	var s=g.s
	var rng:RandomNumberGenerator=g.rng
	house2(g,"vault",0.,-11.,24.,13.,0.,{"floor":s.h-Landmark.DEEP})
	for k in 6:stand_(g,"tarmac2",0.,-2.4+k*4.6,0.,{"size":Vector2(6.4,4.6),"mark":"slab"})
	stand_(g,"ruts",0.,25.,0.,{"room":Vector2(1.,1.)})
	for e in [-1.,1.]:
		stand_(g,"bank",e*10.,6.,0.,{"side":e})
		stand_(g,"watch",e*15.5,21.,atan2(1.,e),{"down":rng.randf()<.3})
		for k in 3:stand_(g,"block2",e*3.9,3.+k*6.+rng.randf_range(-.8,.8),PI*.5+rng.randf_range(-.12,.12))
	for k in 4:stand_(g,"sandbags",(-7.5 if k<2 else 7.5)+(k%2)*2.3-1.1,24.+rng.randf_range(-.5,.5),rng.randf_range(-.25,.25))
	stand_(g,"army_truck",-7.2,1.2,rng.randf_range(-.2,.2))
	if rng.randf()<.6:stand_(g,"panzer",13.4,14.,rng.randf_range(-.6,.6),{"burnt":rng.randf()<.7})
	else:stand_(g,"army_truck",13.4,14.,rng.randf_range(-.5,.5))
	for k in 3:stand_(g,"crates2",6.6+rng.randf_range(-1.4,1.4),-1.6+k*2.3,rng.randf()*TAU)
	stand_(g,"vents",0.,-20.,0.)
	stand_(g,"mast",-15.,-19.)
	fence(g,true,7.)
	stand_(g,"notice",9.4,28.4,0.,{"word":"ASKERİ BÖLGE"})

# --- Drawing one piece --------------------------------------------------------------------

static func draw_(chunk,s:Dictionary,o:Dictionary):
	var rng=RandomNumberGenerator.new()
	rng.seed=o.seed
	var level=s.h if s.kind in ["port","pier"] else null
	if o.kind in ["ship","dinghy"]:level=0.
	var v=new(chunk,o.p,s.yaw+o.way,level)
	v.b.tag=Vector2(5.,.3+.4*L.hash2(roundi(o.p.x),roundi(o.p.y),77))
	var half=v.call(o.kind+"_",o,rng)
	v.finish()
	var loot={"army_truck":"army_truck","army_tent":"army_tent","crates2":"army_box" if s.kind!="port" else "","plane":"plane","light_plane":"plane","hangar":"hangar","copter":"copter","control":"control",
		"stack":"container","ship":"ship","dinghy":"boat","mill":"mill_tower","tank":"water","basin":"water","refuge":"tent","wreck":"car","gatehouse":"gatehouse","panzer":"army_truck","baggage":"luggage","tug":"luggage","belt":"luggage","lift2":"container","pallets":"container"}.get(o.kind,"")
	if loot!="" and half is Vector2:chunk.places.append([loot,o.p,flank(o.p,s.yaw+o.way,half),o.kind])

func tarmac2_(o:Dictionary,rng:RandomNumberGenerator):
	var h:Vector2=o.size*.5
	var col=Color("63625f") if o.mark!="slab" else Color("85817a")
	var nx=maxi(1,roundi(o.size.x/7.5))
	var nz=maxi(1,roundi(o.size.y/7.5))
	for i in nx:
		for j in nz:
			patch(lerpf(-h.x,h.x,float(i)/nx),lerpf(-h.y,h.y,float(j)/nz),lerpf(-h.x,h.x,(i+1.)/nx),lerpf(-h.y,h.y,(j+1.)/nz),col*(1. if (i+j)%2 else .97),.05)
	# Cracks, and what grows out of them.
	for k in 3:
		var x=rng.randf_range(-h.x+1.,h.x-1.)
		var z=rng.randf_range(-h.y+1.,h.y-1.)
		var y=ground_at(x,z)
		box(x,y+.06,z,rng.randf_range(2.,5.),.02,.12,col*.6,Basis(Vector3.UP,rng.randf()*3.))
		if rng.randf()<.7:weed(x,y,z,rng,rng.randf_range(.7,1.5))
	if o.mark.begins_with("edge"):
		var z=float(o.mark.substr(4))*(h.y-1.)
		patch(-h.x,z-.3,h.x,z+.3,Color("d2cfc0"),.065)
		if rng.randf()<.5:
			var from=b.verts.size()
			b.rod(Vector3(0,ground_at(0,z),z+signf(z)*2.),Vector3(0,ground_at(0,z)+.35,z+signf(z)*2.),.12,INK,6)
			loose(from,"light",0,z+signf(z)*2.,[[0.,z+signf(z)*2.,.14]],.4)
	elif o.mark=="mid":patch(-h.x,-.12,h.x,.12,Color("c9a03c"),.065)

func stripe_(o:Dictionary,_rng):
	var h:Vector2=o.size*.5
	patch(-h.x,-h.y,0.,h.y,Color("d2cfc0"),.066)
	patch(0.,-h.y,h.x,h.y,Color("d2cfc0"),.066)

# Large figures painted on the ground.
func digits_(o:Dictionary,_rng):
	for k in o.word.length():
		for j in 5:
			for i in 3:
				if Sign.FONT[o.word[k]][j]&(4>>i):
					var x=(k*4+i-3.)*1.3
					var z=(j-2.)*1.8
					patch(x-.65,z-.9,x+.65,z+.9,Color("d2cfc0"),.066)

func strip_(o:Dictionary,rng:RandomNumberGenerator):
	var n=2
	for k in n:patch(-o.long*.5+k*o.long/n-.05,-o.wide,-o.long*.5+(k+1)*o.long/n+.05,o.wide,Color("6d6a63"),.05)
	for k in 2:
		var x=rng.randf_range(-3.,3.)
		var z=rng.randf_range(-o.wide,o.wide)
		weed(x,ground_at(x,z),z,rng,rng.randf_range(.7,1.3))

func notice_(o:Dictionary,_rng):
	if o.word=="":return
	var from=b.verts.size()
	var y=ground_at(0,0)
	for x in [-1.3,1.3]:box(x,y+1.1,0,.12,2.4,.12,STEEL_)
	Sign.panel(b,0,y+1.9,.08,3.3,.95,Color("8e2f28") if o.word in ["ASKERİ BÖLGE","SIĞINAK"] else Color("2f4a6b"))
	Sign.panel(b,0,y+1.9,-.08,3.3,.95,STEEL_)
	Sign.text(b,0,y+1.9,.1,o.word,minf(.11,3./(o.word.length()*4)),IVORY_)
	loose(from,"post",0,0,[[-1.3,0.,.16],[1.3,0.,.16]],2.)

# A panel of wire mesh on concrete posts, barbed wire on top of it where it matters.
func mesh_(o:Dictionary,rng:RandomNumberGenerator):
	var w:float=o.long
	var from=b.verts.size()
	var h=2.2
	box(-w*.5,h*.5,0,.16,h+.2,.16,CONCRETE_)
	if o.wired:b.rod(Vector3(-w*.5,h,0),Vector3(-w*.5,h+.45,-.35),.05,CONCRETE_,4)
	for y in [.1,1.1,2.1]:box(0,y,0,w,.03,.03,STEEL_)
	for k in 9:
		var x=-w*.5+(k+.5)*w/9.
		for d in [-1.,1.]:b.rod(Vector3(x-d*.5,.1,0),Vector3(x+d*.5,2.1,0),.012,STEEL_,3,-1.,false)
	if o.wired:for k in 3:b.rod(Vector3(-w*.5,h+k*.15,-k*.12),Vector3(w*.5,h+k*.15,-k*.12),.014,RUST_,3,-1.,false)
	if rng.randf()<.35:for k in 4:box(rng.randf_range(-w*.4,w*.4),.5+k*.3,0,.8,.7,.2,PLANT*rng.randf_range(.75,1.1))
	b.place(from,Vector3.ZERO,Basis(Vector3.RIGHT,1.35 if o.flat else rng.randf_range(-.04,.04)),Vector3(0,.05,0))
	if not o.flat:loose(from,"railing",0,0,[[-w*.33,0.,.5],[0.,0.,.5],[w*.33,0.,.5]],2.2)

# --- Water ---

# Its hoops, its ladder and the word on it; high ones stand on legs.
func tank_(o:Dictionary,rng:RandomNumberGenerator):
	var foot=11. if o.high else 0.
	var c=Color("c9ccc6").lerp(Color("8f6b52"),rng.randf()*.4)
	for k in 6:
		var a=Vector3(cos(k*TAU/6.),0,sin(k*TAU/6.))
		b.rod(a*3.3,a*2.5+Vector3(0,foot,0),.2,CONCRETE_,6)
		var n=Vector3(cos((k+1)*TAU/6.),0,sin((k+1)*TAU/6.))
		for y in [3.5,7.2]:b.rod(a*lerpf(3.3,2.5,y/foot)+Vector3(0,y,0),n*lerpf(3.3,2.5,y/foot)+Vector3(0,y,0),.1,CONCRETE_*.9,4)
		hit(a.x*3.3,a.z*3.3,.36,4.)
	b.rod(Vector3(0,0,0),Vector3(0,foot,0),.35,RUST_,7)
	b.rod(Vector3(0,foot-.2,0),Vector3(0,foot+.9,0),2.7,c*.85,14,3.4)
	b.rod(Vector3(0,foot+.9,0),Vector3(0,foot+4.4,0),3.4,c,14)
	b.rod(Vector3(0,foot+4.4,0),Vector3(0,foot+5.5,0),3.5,c*.9,14,.3)
	for y in [1.4,2.6,3.8]:b.rod(Vector3(0,foot+y,0),Vector3(0,foot+y+.1,0),3.46,RUST_,14)
	for k in 14:box(.0,.6+k*.95,2.95+(-.045*k),.5,.05,.05,STEEL_)
	Sign.text(b,0,foot+2.6,3.5,"SU",.34,Color("2f5f86"))
	for k in 6:
		var a=rng.randf()*TAU
		box(sin(a)*3.4,foot+rng.randf_range(1.,3.),cos(a)*3.4,.3,rng.randf_range(.7,2.),.3,RUST_*rng.randf_range(.8,1.2),Basis(Vector3.UP,a))
	# The tap below still runs.
	box(0,.5,1.4,.7,1.,.5,CONCRETE_)
	b.rod(Vector3(0,.8,1.6),Vector3(0,.8,2.),.05,Color("b5862f"),5)
	hit(0,0.4,1.3,3.)
	return Vector2(1.4,1.4)

func basin_(_o,rng:RandomNumberGenerator):
	var c=Color("a7a89f")
	b.rod(Vector3(0,-.5,0),Vector3(0,3.6,0),8.6,c,22)
	b.rod(Vector3(0,3.6,0),Vector3(0,4.4,0),8.8,c*.9,22,1.)
	for y in [.9,2.2,3.4]:b.rod(Vector3(0,y,0),Vector3(0,y+.08,0),8.66,c*.8,22)
	for k in 11:
		var a=rng.randf()*TAU
		box(sin(a)*8.6,rng.randf_range(.6,2.8),cos(a)*8.6,rng.randf_range(.3,1.4),rng.randf_range(.8,2.4),.16,(PLANT if k%3 else RUST_)*rng.randf_range(.75,1.1),Basis(Vector3.UP,a))
	box(0,.7,8.9,.8,1.4,.6,CONCRETE_)
	b.rod(Vector3(0,1.,9.2),Vector3(0,1.,9.6),.07,Color("b5862f"),5)
	for k in 16:hit(cos(k*TAU/16.)*7.2,sin(k*TAU/16.)*7.2,1.6,4.)
	return Vector2(8.8,8.8)

func pumphouse_(_o,rng:RandomNumberGenerator):
	var wall=Color("cbbf9f")
	box(0,1.5,0,5.6,3.,4.2,wall)
	box(0,3.1,0,6.1,.24,4.7,CONCRETE_)
	box(-1.2,1.1,2.12,1.,2.1,.06,Color("3f5f7a"))
	box(1.3,1.7,2.12,1.3,.9,.06,GLASS_)
	Sign.text(b,.2,2.6,2.14,"POMPA",.08,INK)
	for k in 4:box(rng.randf_range(-2.5,2.5),rng.randf_range(.6,2.),-2.14,1.1,1.8,.16,PLANT*rng.randf_range(.8,1.1))
	for x in [-1.7,0.,1.7]:for z in [-1.1,1.1]:hit(x,z,1.15,3.)

func pipes_(_o,_rng):
	b.rod(Vector3(-5.,.5,0),Vector3(5.,.5,0),.32,Color("4f7f94"),8)
	for x in [-3.,3.]:box(x,.15,0,.4,.4,.9,CONCRETE_)
	b.rod(Vector3(0,.5,0),Vector3(0,1.3,0),.08,RUST_,5)
	b.rod(Vector3(-.0,1.3,-.4),Vector3(0,1.3,.4),.06,Color("b03a34"),5)
	for x in [-4.,-2.,0.,2.,4.]:hit(x,0,.4,1.)

# --- Mills ---

func mill_(o:Dictionary,rng:RandomNumberGenerator):
	var stone=Color("d9d2c0") if rng.randf()<.6 else Color("a3977f")
	b.rod(Vector3(0,-.6,0),Vector3(0,6.6,0),3.1,stone,14,2.6)
	# Plaster gone in places, the stones show.
	for k in 14:
		var a=rng.randf()*TAU
		var y=rng.randf_range(.4,6.)
		var r=lerpf(3.05,2.62,y/6.6)
		box(sin(a)*r,y,cos(a)*r,rng.randf_range(.5,1.1),rng.randf_range(.3,.9),.12,Color("8f8470")*rng.randf_range(.85,1.1),Basis(Vector3.UP,a))
	box(0,1.05,3.02,1.1,2.1,.12,WOOD*.7 if rng.randf()<.5 else INK)
	for a in [1.3,-1.3]:box(sin(a)*2.86,3.9,cos(a)*2.86,.7,.8,.12,INK,Basis(Vector3.UP,a))
	if o.state==3:
		# Its cap fell in long ago; a crown of broken wall is left.
		for k in 9:
			var a=k*TAU/9.
			box(sin(a)*2.5,6.6+rng.randf()*.5,cos(a)*2.5,1.2,rng.randf_range(.5,1.6),.5,stone*.95,Basis(Vector3.UP,a))
		for k in 4:b.rod(Vector3(rng.randf_range(-4.5,4.5),.2,rng.randf_range(3.6,5.2)),Vector3(rng.randf_range(-3.,3.),rng.randf_range(.3,1.6),3.4),.09,WOOD*.6,4)
	else:
		b.rod(Vector3(0,6.6,0),Vector3(0,9.4,0),3.,WOOD*.62,14,.2)
		var hub=Vector3(0,7.2,3.1)
		b.rod(Vector3(0,7.2,1.),hub+Vector3(0,0,.4),.22,WOOD*.6,7)
		var turn=rng.randf()*TAU
		for k in 8:
			if rng.randf()<[.05,.25,.5][o.state]:continue
			var a=turn+k*TAU/8.
			var u=Vector3(cos(a),sin(a),0)
			b.rod(hub,hub+u*5.6,.09,WOOD*.7,4,.05)
			if rng.randf()<[.8,.5,.3][o.state]:
				var side=Vector3(-sin(a),cos(a),0)*1.5
				b.tri(hub+u*1.2,hub+u*5.2,hub+u*4.9+side,Color("d5ccb4")*rng.randf_range(.8,1.))
	for k in 5:
		var a=rng.randf()*TAU
		weed(sin(a)*3.7,ground_at(sin(a)*3.7,cos(a)*3.7),cos(a)*3.7,rng,1.6)
	for k in 9:hit(cos(k*TAU/9.)*1.9,sin(k*TAU/9.)*1.9,1.2,7.)
	return Vector2(3.1,3.1)

# --- Airfield ---

# A liner of thirty metres, nose along +x. part: whole, gear (one leg gave way), front, tail.
func plane_(o:Dictionary,rng:RandomNumberGenerator):
	var stripe=Color(CARRIERS[o.club][0])
	var white=Color("d8d8d0")
	var r=1.9
	var y=3.1 if o.part in ["whole","gear"] else 1.75
	var from=b.verts.size()
	var a=-15. if o.part!="front" else -3.
	var c=13. if o.part!="tail" else -5.
	b.rod(Vector3(a,y,0),Vector3(c,y,0),r,white,14)
	if o.part!="tail":
		b.rod(Vector3(13.,y,0),Vector3(15.2,y-.15,0),r,white,14,1.2)
		b.rod(Vector3(15.2,y-.15,0),Vector3(16.6,y-.35,0),1.2,white*.95,14,.25)
		box(14.6,y+.85,0,1.1,.55,2.1,GLASS_)
	else:
		# Torn open: ribs, wires and rows of seats.
		b.rod(Vector3(c,y,0),Vector3(c+.05,y,0),r*.97,INK,14)
		for k in 7:box(c+.5,y+sin(k*.9)*1.5,cos(k*.9)*1.5,rng.randf_range(.6,1.8),.1,.25,STEEL_,Basis(Vector3.UP,rng.randf_range(-.4,.4)))
	if o.part=="front":
		b.rod(Vector3(a-.05,y,0),Vector3(a,y,0),r*.97,INK,14)
		for k in 7:box(a-.5,y+sin(k*.9)*1.5,cos(k*.9)*1.5,rng.randf_range(.6,1.8),.1,.25,STEEL_,Basis(Vector3.UP,rng.randf_range(-.4,.4)))
	else:
		b.rod(Vector3(-15.,y,0),Vector3(-20.,y+.8,0),r,white,14,.4)
		b.quad(Vector3(-15.2,y+1.5,.16),Vector3(-19.6,y+1.2,.16),Vector3(-21.,y+6.6,.16),Vector3(-18.6,y+6.6,.16),stripe)
		b.quad(Vector3(-19.6,y+1.2,-.16),Vector3(-15.2,y+1.5,-.16),Vector3(-18.6,y+6.6,-.16),Vector3(-21.,y+6.6,-.16),stripe)
		box(-17.,y+3.9,0,.3,5.6,.34,stripe*.9,Basis(Vector3.BACK,.55))
		for s in [-1.,1.]:wing(Vector3(-16.6,y+.9,s*1.),Vector3(-19.,y+1.1,s*6.6),3.,1.5,.16,white*.93)
	# The line along its side, and its windows.
	for s in [-1.,1.]:
		box((a+c)*.5,y+.05,s*(r+.0),c-a,.42,.08,stripe)
		var x=a+1.2
		while x<c-1.:
			box(x,y+.72,s*(r-.12),.36,.42,.1,GLASS_ if rng.randf()<.85 else INK)
			x+=1.15
	if o.part!="tail":
		box(11.4,y+.25,r-.05,1.,1.9,.12,INK if rng.randf()<.7 else white*.9)
		Sign.text(b,4.,y+1.28,r*.79,CARRIERS[o.club][1],.13,stripe)
		for s in [-1.,1.]:
			if o.part=="front" and s<0.:continue
			wing(Vector3(1.4,y-1.,s*1.5),Vector3(-5.2,y-.3,s*15.2),6.4,2.2,.34,white*.9)
			b.rod(Vector3(.4,y-1.9,s*5.6),Vector3(4.2,y-1.9,s*5.6),.85,white*.85,10,.95)
			b.rod(Vector3(4.2,y-1.9,s*5.6),Vector3(4.25,y-1.9,s*5.6),.8,INK,10)
	if o.part in ["whole","gear"]:
		for q in [[11.,0.],[-1.6,2.4],[-1.6,-2.4]]:
			if o.part=="gear" and q[1]>0.:continue
			b.rod(Vector3(q[0],.5,q[1]),Vector3(q[0],y-1.2,q[1]),.12,STEEL_,5)
			for s in [-.28,.28]:b.rod(Vector3(q[0],.5,q[1]+s-.12),Vector3(q[0],.5,q[1]+s+.12),.5,INK,9)
	for k in 9:
		var x=rng.randf_range(a,c)
		box(x,y+r-.12,rng.randf_range(-.6,.6),rng.randf_range(.7,2.2),.16,rng.randf_range(.4,.9),(PLANT if k%2 else RUST_)*rng.randf_range(.8,1.1))
	if o.part=="gear":b.place(from,Vector3.ZERO,Basis(Vector3.RIGHT,.13),Vector3(0,-.35,0))
	elif o.part=="front":b.place(from,Vector3.ZERO,Basis(Vector3.RIGHT,-.1),Vector3.ZERO)
	var x=a+1.5
	while x<c+3.:
		hit(x,0,1.9,3.)
		x+=2.6
	if o.part!="tail":
		for s in [-1.,1.]:
			if o.part!="front" or s>0.:hit(2.2,s*5.6,1.,2.)
	if o.part!="front":for k in 2:hit(-16.-k*2.4,0,1.4,4.)
	return Vector2((c-a)*.5,2.2) if o.part!="tail" else Vector2(8.,2.2)

# A flat plank from root to tip.
func wing(root:Vector3,tip:Vector3,w0:float,w1:float,thick:float,col:Color):
	var up=Vector3(0,thick*.5,0)
	var a=[root+Vector3(w0*.5,0,0),root-Vector3(w0*.5,0,0),tip-Vector3(w1*.5,0,0),tip+Vector3(w1*.5,0,0)]
	if tip.z<root.z:a=[a[1],a[0],a[3],a[2]]
	b.quad(a[0]+up,a[1]+up,a[2]+up,a[3]+up,col)
	b.quad(a[3]-up,a[2]-up,a[1]-up,a[0]-up,col*.7)
	for k in 4:
		var m=a[k]
		var n=a[(k+1)%4]
		b.quad(n-up,m-up,m+up,n+up,col*.85)

func light_plane_(_o,rng:RandomNumberGenerator):
	var c=[Color("c9a13b"),Color("b0483c"),Color("4f7f94")][rng.randi_range(0,2)]
	b.rod(Vector3(-3.6,1.1,0),Vector3(1.6,1.15,0),.25,c,8,.62)
	b.rod(Vector3(1.6,1.15,0),Vector3(2.5,1.1,0),.62,c*.9,8,.35)
	box(.4,1.75,0,1.7,.6,1.,GLASS_)
	for s in [-1.,1.]:
		if rng.randf()<.8:wing(Vector3(.7,2.1,s*.2),Vector3(.7,2.15,s*5.),1.5,1.2,.14,Color("d8d4c6"))
		b.rod(Vector3(.6,.4,s*.9),Vector3(.6,1.,s*.3),.06,STEEL_,4)
		b.rod(Vector3(.6,.32,s*.85),Vector3(.6,.32,s*1.05),.32,INK,8)
	wing(Vector3(-3.4,1.25,0),Vector3(-3.6,1.25,1.7),1.,.7,.08,c)
	wing(Vector3(-3.4,1.25,0),Vector3(-3.6,1.25,-1.7),1.,.7,.08,c)
	box(-3.5,1.75,0,.9,1.1,.08,c)
	box(2.58,1.1,0,.06,1.9,.16,INK,Basis(Vector3.RIGHT,rng.randf()*3.))
	for x in [-2.4,-.8,.8,2.]:hit(x,0,.8,2.)
	return Vector2(3.,1.)

func scrap_(_o,rng:RandomNumberGenerator):
	var from=b.verts.size()
	for k in 3:box(rng.randf_range(-1.,1.),.2+k*.12,rng.randf_range(-1.,1.),rng.randf_range(.5,1.8),.08,rng.randf_range(.4,1.2),Color("c9c9c0")*rng.randf_range(.5,1.),Basis(Vector3(rng.randf(),1.,.2).normalized(),rng.randf_range(-.8,.8)))
	loose(from,"light",0,0,[[0.,0.,.8]],.5)

func stairs_(_o,_rng):
	for s in [-.7,.7]:b.rod(Vector3(-2.4,.4,s),Vector3(2.2,3.2,s),.09,STEEL_,4)
	for k in 9:box(-2.2+k*.5,.5+k*.31,0,.45,.06,1.4,STEEL_)
	for s in [-.7,.7]:b.rod(Vector3(-2.2,1.5,s),Vector3(2.2,4.2,s),.04,Color("c9a13b"),4)
	box(2.6,3.2,0,1.,.1,1.5,STEEL_)
	for x in [-1.8,2.2]:for s in [-.8,.8]:b.rod(Vector3(x,.3,s-.1),Vector3(x,.3,s+.1),.3,INK,7)
	b.rod(Vector3(2.2,.3,0),Vector3(2.4,3.1,0),.12,STEEL_,5)
	for x in [-1.8,-.4,1.,2.2]:hit(x,0,.8,2.5)

func baggage_(_o,rng:RandomNumberGenerator):
	var from=b.verts.size()
	box(0,.45,0,2.6,.12,1.4,STEEL_)
	for x in [-.9,.9]:for s in [-.6,.6]:b.rod(Vector3(x,.2,s-.06),Vector3(x,.2,s+.06),.2,INK,6)
	for k in 5:box(rng.randf_range(-1.,1.),.72+(k/3)*.4,rng.randf_range(-.4,.4),.7,.42,.5,[Color("5a4a7a"),Color("8b3f3a"),Color("3f5f7a"),Color("4a4a42"),WOOD][k],Basis(Vector3.UP,rng.randf()*.8))
	loose(from,"stall",0,0,[[-.6,0.,.75],[.6,0.,.75]],1.2)
	return Vector2(1.3,.8)

func hangar_(o:Dictionary,rng:RandomNumberGenerator):
	# A vault of sheet iron, its front towards local +z.
	var hx=14.
	var hz=13.
	var n=12
	var tin=Color("7f8a86")
	for k in n:
		var a=PI*k/n
		var c=PI*(k+1.)/n
		var p0=Vector3(cos(a)*hx,sin(a)*9.,0)
		var p1=Vector3(cos(c)*hx,sin(c)*9.,0)
		for j in 5:
			# Sheets the wind has taken.
			if rng.randf()<.1 and k>1 and k<n-2:continue
			var z0=-hz+j*hz*.4
			var z1=z0+hz*.4
			var col=tin.lerp(RUST_,.1+rng.randf()*.2)
			b.quad(p0+Vector3(0,0,z1),p0+Vector3(0,0,z0),p1+Vector3(0,0,z0),p1+Vector3(0,0,z1),col)
	for z in [-hz,-hz*.33,hz*.33,hz]:
		for k in n:
			var a=PI*k/n
			var c=PI*(k+1.)/n
			b.rod(Vector3(cos(a)*(hx-.2),sin(a)*8.8,z),Vector3(cos(c)*(hx-.2),sin(c)*8.8,z),.14,STEEL_*.8,4,-1.,false)
	# The back is closed, the doors pushed aside or shut.
	for k in 9:
		var x=-12.+k*3.
		var h=9.*sqrt(maxf(0.,1.-x*x/(hx*hx)))
		box(x,h*.5,-hz,3.,h,.14,tin*.85)
	for k in (4 if o.open else 9):
		var i=k if k<2 or not o.open else 9-(4-k)
		var x=-12.+i*3.
		var h=9.*sqrt(maxf(0.,1.-x*x/(hx*hx)))-.3
		box(x,h*.5,hz-.1,2.95,h,.14,(tin*.95).lerp(RUST_,rng.randf()*.3))
		hit(x,hz,1.5,5.)
	for z in range(-6,7):for s in [-1.,1.]:hit(s*(hx-.6),z*2.1,1.2,3.)
	for k in 12:hit(-13.+k*2.36,-hz+.4,1.3,5.)
	if o.open:
		box(-9.,.5,-6.,3.,1.,1.,WOOD*.8)
		for k in 4:b.rod(Vector3(8.+k*.7,0,-9.+(k%2)*.7),Vector3(8.+k*.7,.9,-9.+(k%2)*.7),.3,[RUST_,Color("3f6480"),OLIVE,RUST_][k],8)
		hit(-9.,-6.,1.2,1.)
		hit(9.,-8.7,1.3,1.)
	return Vector2(14.4,13.6)

func control_(_o,rng:RandomNumberGenerator):
	var c=Color("cfc8b8")
	box(0,6.,0,5.,12.,5.,c)
	for y in [3.,6.,9.]:box(0,y,2.53,1.4,1.3,.06,GLASS_)
	box(-1.2,1.1,2.53,1.1,2.2,.08,INK)
	box(0,12.1,0,7.4,.3,7.4,CONCRETE_)
	box(0,13.5,0,6.2,2.5,6.2,GLASS_)
	for x in [-3.1,-1.05,1.05,3.1]:for s in [-3.12,3.12]:
		box(x,13.5,s,.16,2.5,.12,c*.8)
		box(s,13.5,x,.12,2.5,.16,c*.8)
	box(0,14.9,0,7.2,.35,7.2,c)
	b.rod(Vector3(1.6,15.,0),Vector3(1.6,19.,0),.07,STEEL_,4)
	b.rod(Vector3(-1.4,15.,0),Vector3(-1.4,16.4,0),.5,Color("b03a34"),7,.4)
	for k in 7:box(rng.randf_range(-2.4,2.4),rng.randf_range(.8,6.),2.6,rng.randf_range(.5,1.2),rng.randf_range(1.,3.),.16,PLANT*rng.randf_range(.75,1.1))
	for x in [-1.4,0.,1.4]:for z in [-1.4,0.,1.4]:hit(x,z,1.15,12.)
	return Vector2(2.6,2.6)

func fuel_(_o,_rng):
	b.rod(Vector3(-4.,2.1,0),Vector3(4.,2.1,0),1.5,Color("cdc9bb"),14)
	for x in [-2.6,2.6]:box(x,.5,0,.6,1.1,2.6,CONCRETE_)
	Sign.text(b,0,2.2,1.52,"JET A1",.14,Color("8e2f28"))
	for x in [-3.2,-1.1,1.1,3.2]:hit(x,0,1.5,3.)

func sock_(_o,_rng):
	b.rod(Vector3.ZERO,Vector3(0,7.,0),.09,IVORY_,6)
	b.rod(Vector3(0,6.8,0),Vector3(1.9,5.6,.3),.4,Color("c8662e"),7,.2,false)
	hit(0,0,.2,6.)

func refuge_(_o,rng:RandomNumberGenerator):
	refuge(rng)
	return Vector2(2.,1.6)

func wreck_(_o,rng:RandomNumberGenerator):
	var paint=[Color("a9a69a"),Color("7d3f35"),Color("46606e"),Color("6f7352"),Color("8f7b52")][rng.randi_range(0,4)]
	car(0.,0.,paint.lerp(RUST_,rng.randf()*.5))
	return Vector2(2.15,.9)

# --- Army ---

func watch_(o:Dictionary,rng:RandomNumberGenerator):
	if o.down:
		for k in 4:b.rod(Vector3(-1.+k*.5,.2+k*.1,-1.2),Vector3(6.,.4+k*.3,-1.+k*.7),.13,WOOD*.7,4)
		box(7.4,.9,0,2.6,1.7,2.6,OLIVE*.9,Basis(Vector3.BACK,1.2))
		for x in [0.,2.,4.,6.6,8.]:hit(x,0,1.1,1.2)
		return
	for x in [-1.1,1.1]:for z in [-1.1,1.1]:
		b.rod(Vector3(x*1.3,0,z*1.3),Vector3(x,5.6,z),.14,WOOD*.75,5)
		hit(x*1.3,z*1.3,.3,4.)
	for s in [-1.,1.]:
		b.rod(Vector3(-1.4,.4,s*1.4),Vector3(1.2,5.2,s*1.1),.07,WOOD*.65,4)
		b.rod(Vector3(s*1.4,.4,1.4),Vector3(s*1.1,5.2,-1.2),.07,WOOD*.65,4)
	box(0,5.6,0,3.,.16,3.,WOOD*.7)
	for s in [-1.42,1.42]:
		box(s,6.1,0,.1,.9,2.9,OLIVE)
		box(0,6.1,s,2.9,.9,.1,OLIVE)
		for t in [-1.35,1.35]:box(s,7.,t,.1,1.9,.1,WOOD*.65)
	box(0,8.05,0,3.5,.14,3.5,Color("6f7a78").lerp(RUST_,rng.randf()*.5))
	for k in 12:box(-1.55,.4+k*.45,0,.06,.06,.6,WOOD*.6)
	b.rod(Vector3(1.4,6.9,0),Vector3(1.9,6.8,0),.24,IVORY_,7)

func gatehouse_(_o,rng:RandomNumberGenerator):
	box(-5.6,1.4,0,2.6,2.8,2.6,Color("b9b294"))
	box(-5.6,2.9,0,3.1,.2,3.1,CONCRETE_)
	box(-4.28,1.7,0,.05,1.,1.5,GLASS_)
	box(-5.6,1.7,1.32,1.4,1.,.05,GLASS_)
	hit(-5.6,0,1.6,2.8)
	# The barrier snapped when somebody drove through it.
	b.rod(Vector3(-3.9,0,0),Vector3(-3.9,1.1,0),.14,STEEL_,6)
	b.rod(Vector3(-3.9,1.,0),Vector3(-1.4,1.1,.2),.07,Color("b03a34"),5)
	b.rod(Vector3(.4,.1,1.4),Vector3(3.2,.1,2.4),.07,IVORY_,5)
	hit(-3.9,0,.2,1.)
	Sign.panel(b,-5.6,2.45,1.36,2.2,.5,Color("8e2f28"))
	Sign.text(b,-5.6,2.45,1.38,"DUR",.09,IVORY_)
	for k in 5:
		var a=b.verts.size()
		for t in 3:b.rod(Vector3(5.+(k%2)*1.6,.0,-1.+k*.9)+[Vector3(-.6,0,-.6),Vector3(.6,0,-.6),Vector3(-.6,0,.6)][t],Vector3(5.+(k%2)*1.6,1.1,-1.+k*.9)+[Vector3(.6,0,.6),Vector3(-.6,0,.6),Vector3(.6,0,-.6)][t],.08,RUST_,4)
	hit(5.8,.8,1.8,1.)
	return Vector2(6.4,1.6)

func sandbags_(_o,rng:RandomNumberGenerator):
	var from=b.verts.size()
	for r in 3:
		for k in 5-r%2:box(-1.6+k*.8+(r%2)*.4,.16+r*.28,0,.78,.3,.5,Color("a4966e")*rng.randf_range(.85,1.05),Basis(Vector3.UP,rng.randf_range(-.1,.1)))
	loose(from,"sandbags",0,0,[[-1.3,0.,.4],[-.4,0.,.4],[.5,0.,.4],[1.4,0.,.4]],1.)

func helipad_(_o,rng:RandomNumberGenerator):
	b.rod(Vector3(0,-.4,0),Vector3(0,.07,0),9.,Color("6b6a66"),24)
	b.rod(Vector3(0,.06,0),Vector3(0,.085,0),7.6,Color("c9a03c"),24)
	b.rod(Vector3(0,.07,0),Vector3(0,.1,0),7.1,Color("6b6a66"),24)
	for x in [-1.6,1.6]:box(x,.11,0,.7,.02,5.,IVORY_)
	box(0,.11,0,2.6,.02,.7,IVORY_)
	for k in 6:weed(rng.randf_range(-7.,7.),.05,rng.randf_range(-5.,5.),rng,.9)

func copter_(_o,rng:RandomNumberGenerator):
	var from=b.verts.size()
	box(0,1.7,0,5.,1.8,2.1,OLIVE)
	box(2.9,1.5,0,1.4,1.3,1.8,GLASS_,Basis(Vector3.BACK,-.25))
	box(.2,2.8,0,3.,.5,1.2,OLIVE*.9)
	box(.4,1.8,1.07,1.8,1.4,.06,INK)
	b.rod(Vector3(-2.4,2.1,0),Vector3(-8.,2.5,0),.55,OLIVE,8,.22)
	box(-8.,3.2,0,1.,1.7,.14,OLIVE)
	for a in [0.,1.6]:box(-8.,3.3,.16,.12,2.,.05,INK,Basis(Vector3.BACK,a))
	for k in 4:
		if k==2:continue
		var u=Vector3(cos(k*PI*.5+.4),-.06,sin(k*PI*.5+.4))
		b.rod(Vector3(.2,3.2,0),Vector3(.2,3.2,0)+u*6.4,.11,INK,4,.08)
	for s in [-1.,1.]:
		b.rod(Vector3(-1.8,.2,s*1.2),Vector3(2.2,.2,s*1.2),.08,STEEL_,5)
		for x in [-1.,1.4]:b.rod(Vector3(x,.2,s*1.2),Vector3(x,1.,s*.8),.06,STEEL_,4)
	for k in 5:box(rng.randf_range(-2.,2.),2.66,rng.randf_range(-.7,.7),rng.randf_range(.5,1.3),.12,.5,PLANT*rng.randf_range(.8,1.1))
	b.place(from,Vector3.ZERO,Basis(Vector3.RIGHT,.06),Vector3(0,.08,0))
	for x in [-6.6,-4.4,-2.,0.,2.2]:hit(x,0,1.2 if x>-3. else .6,3.)
	return Vector2(2.6,1.2)

func mast_(_o,_rng):
	for k in 3:
		var a=Vector3(cos(k*TAU/3.),0,sin(k*TAU/3.))
		b.rod(a*.9,a*.2+Vector3(0,22.,0),.09,Color("b0483c"),4)
		b.rod(a*8.,Vector3(0,15.,0),.02,STEEL_,3)
		hit(a.x*8.,a.z*8.,.2,1.)
	for k in 11:
		var y=1.+k*1.9
		var r=lerpf(.9,.2,y/22.)
		for j in 3:b.rod(Vector3(cos(j*TAU/3.)*r,y,sin(j*TAU/3.)*r),Vector3(cos((j+1)*TAU/3.)*r,y+.9,sin((j+1)*TAU/3.)*r),.04,IVORY_ if k%2 else Color("b0483c"),3)
	b.rod(Vector3(.3,17.,0),Vector3(1.,17.,0),.9,IVORY_,10,.3)
	hit(0,0,1.1,15.)

func army_truck_(_o,rng:RandomNumberGenerator):
	var c=OLIVE.lerp(RUST_,rng.randf()*.25)
	box(0,.75,0,6.6,.35,2.,INK)
	for x in [-2.2,-1.,2.3]:for s in [-1.,1.]:b.rod(Vector3(x,.55,s*.8),Vector3(x,.55,s*1.14),.55,INK,9)
	box(2.7,1.3,0,1.5,.9,2.,c)
	box(1.5,1.7,0,1.3,1.7,2.2,c)
	box(1.95,2.1,0,.5,.7,1.9,GLASS_)
	box(-1.2,1.3,0,4.2,.8,2.3,c*.95)
	if rng.randf()<.65:
		for k in 5:
			var a=PI*k/5.
			var d=PI*(k+1)/5.
			for t in 3:
				if rng.randf()<.13:continue
				var x0=-3.3+t*1.4
				b.quad(Vector3(x0,1.7+sin(a)*1.35,cos(a)*1.15),Vector3(x0+1.4,1.7+sin(a)*1.35,cos(a)*1.15),Vector3(x0+1.4,1.7+sin(d)*1.35,cos(d)*1.15),Vector3(x0,1.7+sin(d)*1.35,cos(d)*1.15),Color("6e7050")*rng.randf_range(.85,1.05))
	else:for t in 4:b.rod(Vector3(-3.2+t*1.35,1.7,-1.1),Vector3(-3.2+t*1.35,3.,0),.04,STEEL_,4)
	for x in [-2.4,-.8,.8,2.5]:hit(x,0,1.2,2.6)
	return Vector2(3.4,1.15)

func panzer_(o:Dictionary,rng:RandomNumberGenerator):
	var c=(OLIVE if not o.burnt else Color("4a3f36")).lerp(RUST_,.2)
	for s in [-1.,1.]:
		box(0,.55,s*1.35,6.2,.9,.62,INK)
		for k in 6:b.rod(Vector3(-2.4+k*.96,.45,s*1.36),Vector3(-2.4+k*.96,.45,s*1.7),.4,c*.7,8)
	box(0,1.15,0,6.4,.7,2.4,c)
	box(2.9,1.,0,1.4,.5,3.2,c*.95,Basis(Vector3.BACK,-.35))
	box(0,1.5,0,5.4,.12,3.5,c*.9)
	var turn=Basis(Vector3.UP,rng.randf_range(-.9,.9))
	b.box(Vector3(-.2,1.95,0),Vector3(2.9,.8,2.3),c*1.05,turn)
	b.rod(Vector3(-.2,2.,0)+turn*Vector3(1.3,0,0),Vector3(-.2,1.9 if o.burnt else 2.15,0)+turn*Vector3(5.4,0,0),.11,c*.8,7)
	b.rod(Vector3(-.6,2.3,.4),Vector3(-.6,2.5,.4),.42,INK if o.burnt else c,9)
	for k in 7:box(rng.randf_range(-2.4,2.4),1.62,rng.randf_range(-1.5,1.5),rng.randf_range(.5,1.2),.16,.6,PLANT*rng.randf_range(.7,1.1))
	for x in [-2.3,-.8,.8,2.3]:hit(x,0,1.7,2.4)
	return Vector2(3.3,1.7)

func army_tent_(_o,rng:RandomNumberGenerator):
	var c=Color("6e7050")*rng.randf_range(.9,1.05)
	var fallen=rng.randf()<.25
	var h=.9 if fallen else 3.
	var side=.25 if fallen else 1.7
	for s in [-1.,1.]:
		b.quad(Vector3(-4.,.03,s*2.7),Vector3(4.,.03,s*2.7),Vector3(4.,side,s*2.6),Vector3(-4.,side,s*2.6),c*.85)
		b.quad(Vector3(-4.,side,s*2.7),Vector3(4.,side,s*2.7),Vector3(4.,h,0),Vector3(-4.,h,0),c)
	for x in [-4.,4.]:
		b.quad(Vector3(x,.03,-2.7),Vector3(x,.03,2.7),Vector3(x,side,2.6),Vector3(x,side,-2.6),c*.8 if x<0. else INK)
		b.tri(Vector3(x,side,-2.6),Vector3(x,side,2.6),Vector3(x,h,0),c*.8)
	if rng.randf()<.5:
		box(-.4,h*.72,1.35,1.1,.06,1.1,IVORY_,Basis(Vector3.RIGHT,.45))
		box(-.4,h*.72+.05,1.38,.9,.06,.26,Color("b03a34"),Basis(Vector3.RIGHT,.45))
		box(-.4,h*.72+.05,1.38,.26,.06,.9,Color("b03a34"),Basis(Vector3.RIGHT,.45))
	for x in [-2.7,-.9,.9,2.7]:for z in [-1.4,1.4]:hit(x,z,1.25,1.7)
	return Vector2(4.,2.7)

func crates2_(_o,rng:RandomNumberGenerator):
	var from=b.verts.size()
	for k in 3:
		var c=[OLIVE,WOOD*.85,OLIVE*.85][k]
		var y=.3 if k<2 else .9
		box(-.55+k*1.05 if k<2 else 0.,y,0,1.,.6,.7,c,Basis(Vector3.UP,rng.randf_range(-.15,.15)))
		box(-.55+k*1.05 if k<2 else 0.,y+.02,.36,.3,.12,.04,INK)
	loose(from,"crate",0,0,[[-.5,0.,.5],[.5,0.,.5]],1.2)
	return Vector2(1.1,.5)

func target_(_o,rng:RandomNumberGenerator):
	var from=b.verts.size()
	box(0,.7,0,.08,1.4,.08,WOOD*.7)
	box(0,1.3,.05,.6,.9,.05,IVORY_*.85)
	box(0,1.35,.09,.26,.34,.02,INK)
	b.place(from,Vector3.ZERO,Basis(Vector3.BACK,rng.randf_range(-.3,.3)),Vector3.ZERO)
	loose(from,"post",0,0,[[0.,0.,.2]],1.4)

func flag_(_o,_rng):
	b.rod(Vector3.ZERO,Vector3(0,10.,0),.07,IVORY_,6)
	box(.7,9.1,0,1.3,.8,.04,Color("a92d28"),Basis(Vector3.BACK,-.25))
	b.rod(Vector3(0,-.2,0),Vector3(0,.4,0),.8,CONCRETE_,8)
	hit(0,0,.85,.5)

# --- Under the ground ---

# The banks beside the way down, held by concrete.
func ramp_(_o,rng:RandomNumberGenerator):
	for s in [-1.,1.]:
		for k in 4:
			var z=-7.+k*4.5
			var y=ground_at(0.,clampf(z,-9.,8.6))
			box(s*1.95,.35+(y-.0)*.5-.2,z,.3,absf(y)+1.6,4.5,CONCRETE_*rng.randf_range(.9,1.02))
			hit(s*2.6,z-1.1,.8,1.5)
			hit(s*2.6,z+1.1,.8,1.5)
			# Earth filled in behind the wall.
			var top=ground_at(s*7.,0.)
			var a=Vector3(s*2.05,top+.24,z)
			var c=Vector3(s*6.4,top-.12,z)
			var h=Vector3(0,0,2.26)
			if s>0.:b.quad(a+h,c+h,c-h,a-h,Color("6f7a45")*rng.randf_range(.92,1.06))
			else:b.quad(c+h,a+h,a-h,c-h,Color("6f7a45")*rng.randf_range(.92,1.06))
			for n in 2:weed(s*rng.randf_range(2.6,5.),top+.15,z+rng.randf_range(-2.,2.),rng,1.3)
	for k in 4:hit(4.+k*0.,-7.+k*4.5,1.7,1.5)
	for k in 4:hit(-4.,-7.+k*4.5,1.7,1.5)

# The slope beside the way down, held by a low wall of concrete posts and boards.
func bank_(o:Dictionary,rng:RandomNumberGenerator):
	for k in 7:
		var z=-9.+k*3.
		var y=ground_at(0.,z)
		box(o.side*.2,y+.45,z,.22,1.3,.3,CONCRETE_*rng.randf_range(.88,1.02))
		if k==6:break
		var to=ground_at(0.,z+3.)
		for j in 2:
			if rng.randf()<.14:continue
			b.box(Vector3(o.side*.34,(y+to)*.5+.28+j*.42,z+1.5),Vector3(.09,.38,3.05),CONCRETE_*rng.randf_range(.76,.9),Basis(Vector3.RIGHT,-atan2(to-y,3.)))
		hit(o.side*.3,z+.7,.75,.9)
		hit(o.side*.3,z+2.2,.75,.9)
		for n in 2:weed(-o.side*rng.randf_range(.5,2.4),ground_at(-o.side*1.4,z+1.5),z+rng.randf_range(0.,3.),rng,1.1)

# Where the slabs end: broken edges, gravel, and two ruts that the grass takes back.
func ruts_(_o:Dictionary,rng:RandomNumberGenerator):
	var spot=func(x:float,z:float,rx:float,rz:float,col:Color,lift:float):
		var line=[]
		for k in 9:
			var q=Vector2(x,z)+Vector2.from_angle(k*TAU/9.)*Vector2(rx,rz)*rng.randf_range(.72,1.12)
			line.append(Vector3(q.x,ground_at(q.x,q.y)+lift,q.y))
		var mid=Vector3(x,ground_at(x,z)+lift,z)
		for k in 9:b.tri(mid,line[(k+1)%9],line[k],col)
	var earth=Color("6d5b41")
	for k in 7:spot.call(-3.+k+rng.randf_range(-.2,.2),-1.9+rng.randf_range(-.3,.5),1.,1.1,earth*rng.randf_range(.92,1.06),.03)
	for side in [-1.05,1.05]:
		for k in 6:
			var thin=1.-k*.13
			spot.call(side+rng.randf_range(-.12,.12)+k*k*.03,-1.+k*1.15,.62*thin,.95*thin,earth*rng.randf_range(.86,1.04),.034+k*.001)
	for k in 9:box(rng.randf_range(-3.2,3.2),ground_at(0.,-2.)+.05,rng.randf_range(-2.4,-1.),rng.randf_range(.3,.9),.12,rng.randf_range(.3,.8),Color("85817a")*rng.randf_range(.8,1.),Basis(Vector3.UP,rng.randf()*3.))
	for k in 7:weed(rng.randf_range(-3.2,3.2),ground_at(0.,0.),rng.randf_range(-2.4,4.),rng,rng.randf_range(.7,1.3))

# A concrete barrier that closed half the way.
func block2_(_o,rng:RandomNumberGenerator):
	var from=b.verts.size()
	var y=ground_at(0,0)
	box(0,y+.16,0,2.2,.4,.62,CONCRETE_*.92)
	box(0,y+.62,0,2.1,.56,.3,CONCRETE_)
	for k in 3:box(-.7+k*.7,y+.62,.155,.34,.3,.01,Color("c9a03c") if k%2==0 else INK)
	loose(from,"barrier",0,0,[[-.7,0.,.36],[0.,0.,.36],[.7,0.,.36]],1.)
	if rng.randf()<.5:weed(.9,y,.4,rng)

func vents_(_o,_rng):
	for x in [-4.,3.]:
		b.rod(Vector3(x,-.4,-1.8),Vector3(x,1.5,-1.8),.22,STEEL_,7)
		b.rod(Vector3(x,1.5,-1.8),Vector3(x,1.75,-1.8),.5,RUST_,8,.1)
		hit(x,-1.8,.3,1.5)
	b.rod(Vector3(6.,0,-1.8),Vector3(6.,6.,-1.8),.04,STEEL_,4)
	hit(6.,-1.8,.15,4.)

# --- By the sea ---

# Edge of the quay with its bollards and old tyres.
func kerb_(o:Dictionary,rng:RandomNumberGenerator):
	var w:float=o.size
	box(0,-1.9,0,w,4.2,1.1,CONCRETE_*rng.randf_range(.85,.95))
	box(0,.26,.1,w,.16,1.3,Color("c9a03c")*.85)
	b.rod(Vector3(-w*.3,.2,.9),Vector3(-w*.3,.85,.9),.22,INK,7,.3)
	hit(-w*.3,.9,.3,.9)
	for k in 2:
		var x=w*(-.1+k*.36)
		b.rod(Vector3(x,-.8,-.6),Vector3(x,-.8,-.85),.5,INK,9)
	for k in 3:box(rng.randf_range(-w*.4,w*.4),-1.3,-.58,rng.randf_range(.5,1.4),rng.randf_range(.4,1.),.06,Color("49603c"))

func crane_(o:Dictionary,rng:RandomNumberGenerator):
	var c=Color("c9782e").lerp(RUST_,.35)
	for x in [-5.,5.]:
		for z in [-5.5,5.5]:
			b.rod(Vector3(x,0,z),Vector3(x*.8,17.,z*.7),.34,c,6)
			hit(x,z,.7,8.)
			box(x,.5,z,1.8,1.,.9,INK)
		b.rod(Vector3(x,6.,-5.),Vector3(x*.85,13.,4.4),.14,c,4)
	for z in [-4.6,4.6]:b.rod(Vector3(-4.4,12.,z),Vector3(4.4,12.,z),.2,c,5)
	# The arm reaches out over the water.
	for x in [-1.5,1.5]:Roads_.beam(b,Vector3(x,17.6,11.),Vector3(x,17.6,-26.),.2,.7,c)
	for k in 13:box(0,17.4,10.-k*2.9,3.,.14,.14,c)
	b.rod(Vector3(0,17.6,2.),Vector3(0,24.,0),.3,c,5)
	for z in [-22.,10.]:b.rod(Vector3(0,24.,0),Vector3(0,17.8,z),.06,INK,4)
	box(0,16.4,-2.5,2.6,2.2,2.6,GLASS_)
	box(0,18.6,8.,4.,2.2,4.,c*.9)
	var z=-16.+o.swing
	for x in [-.8,.8]:b.rod(Vector3(x,17.2,z),Vector3(x*.6,6.,z),.04,INK,3)
	box(0,5.7,z,2.6,.5,6.2,c*.8)
	for k in 5:box(rng.randf_range(-4.,4.),rng.randf_range(1.,5.),5.4,.5,rng.randf_range(1.,2.4),.3,PLANT*rng.randf_range(.7,1.))

func stack_(o:Dictionary,rng:RandomNumberGenerator):
	for k in o.tall:
		var c=Color(BOXES[rng.randi_range(0,BOXES.size()-1)]).lerp(RUST_,rng.randf()*.4)
		var turn=Basis(Vector3.UP,rng.randf_range(-.03,.03))
		var y=1.3+k*2.62
		box(0,y,0,12.1,2.56,2.44,c,turn)
		for i in 15:
			for s in [-1.23,1.23]:b.box(turn*Vector3(-5.6+i*.8,0,s)+Vector3(0,y,0),Vector3(.3,2.3,.06),c*.86,turn)
		b.box(turn*Vector3(6.07,0,0)+Vector3(0,y,0),Vector3(.06,2.4,2.3),c*.9 if rng.randf()<.7 else INK,turn)
		for z in [-.6,.6]:b.box(turn*Vector3(6.12,0,z)+Vector3(0,y,0),Vector3(.05,2.3,.06),STEEL_,turn)
		if k==o.tall-1:for n in 3:box(rng.randf_range(-5.,5.),y+1.34,rng.randf_range(-.8,.8),rng.randf_range(.6,1.8),.1,.7,(RUST_ if n%2 else PLANT)*rng.randf_range(.8,1.1))
	for k in 6:hit(-5.+k*2.,0,1.3,2.6*o.tall)
	return Vector2(6.1,1.3)

# A coaster that never sailed again, down by the stern and leaning on the quay.
func ship_(o:Dictionary,rng:RandomNumberGenerator):
	var from=b.verts.size()
	var rust=HULL
	# Sections along the hull: x, half width at the deck, at the water, height of the deck.
	var line=[[-27.,4.4,3.4,3.6],[-22.,5.6,5.2,3.4],[-8.,5.8,5.6,3.2],[10.,5.8,5.6,3.3],[20.,4.6,3.8,3.8],[27.,2.2,1.2,4.7],[31.,.15,.05,5.4]]
	for k in line.size()-1:
		var a=line[k]
		var c=line[k+1]
		for s in [-1.,1.]:
			var deck=[Vector3(a[0],a[3],s*a[1]),Vector3(c[0],c[3],s*c[1])]
			var mid=[Vector3(a[0]-(1. if k>4 else 0.),1.,s*lerpf(a[2],a[1],.4)),Vector3(c[0]-(1.6 if k>3 else 0.),1.,s*lerpf(c[2],c[1],.4))]
			var low=[Vector3(a[0]-(2. if k>4 else 0.),-2.4,s*a[2]),Vector3(c[0]-(3.4 if k>3 else 0.),-2.4,s*c[2])]
			if s>0.:
				b.quad(mid[0],mid[1],deck[1],deck[0],Color("35424c").lerp(rust,rng.randf()*.4))
				b.quad(low[0],low[1],mid[1],mid[0],rust)
			else:
				b.quad(mid[1],mid[0],deck[0],deck[1],Color("35424c").lerp(rust,rng.randf()*.4))
				b.quad(low[1],low[0],mid[0],mid[1],rust)
			b.rod(deck[0]+Vector3(0,.9,-s*.15),deck[1]+Vector3(0,.9,-s*.15),.05,IVORY_*.8,4)
			for n in 4:
				var q=deck[0].lerp(deck[1],n/4.)
				b.rod(q+Vector3(0,0,-s*.15),q+Vector3(0,.9,-s*.15),.04,IVORY_*.8,4)
		b.quad(Vector3(a[0],a[3]-.02,a[1]),Vector3(c[0],c[3]-.02,c[1]),Vector3(c[0],c[3]-.02,-c[1]),Vector3(a[0],a[3]-.02,-a[1]),Color("7a5244").lerp(Color("6f6a5c"),rng.randf()*.6))
	b.quad(Vector3(-27.,-2.4,-3.4),Vector3(-27.,-2.4,3.4),Vector3(-27.,3.6,4.4),Vector3(-27.,3.6,-4.4),Color("35424c").lerp(rust,.4))
	# Bridge aft, two holds, a derrick, what is left of the cargo.
	box(-21.,5.4,0,7.,3.8,8.,IVORY_*.92)
	box(-20.4,8.4,0,5.,2.4,6.6,IVORY_*.9)
	box(-17.85,8.7,0,.08,1.,5.8,GLASS_)
	for s in [-1.,1.]:for k in 4:b.rod(Vector3(-23.4+k*1.6,5.8,s*4.),Vector3(-23.4+k*1.6,5.8,s*4.06),.3,GLASS_,8)
	b.rod(Vector3(-23.,9.6,0),Vector3(-23.4,13.2,0),1.,Color("b03a34"),9)
	b.rod(Vector3(-23.4,13.2,0),Vector3(-23.45,13.7,0),1.02,INK,9)
	for x in [-8.,7.]:
		box(x,3.9,0,10.5,1.2,7.4,Color("5f665f"))
		if rng.randf()<.7:box(x+rng.randf_range(-1.,1.),4.7,0,9.,.3,7.,Color("7f7f6c")*.9,Basis(Vector3.UP,rng.randf_range(-.12,.12)))
	b.rod(Vector3(-.4,3.2,0),Vector3(-.4,14.,0),.3,Color("c9a03c"),7)
	b.rod(Vector3(-.4,5.,0),Vector3(8.6,11.6,1.6),.14,Color("c9a03c"),5)
	for k in 2:box(5.+k*1.5,5.9,1.-k*2.,6.1,2.4,2.4,Color(BOXES[k*2]),Basis(Vector3.UP,.1-k*.2))
	b.rod(Vector3(26.,4.6,0),Vector3(26.,8.4,0),.1,IVORY_,5)
	Sign.text(b,21.,3.,4.35,["MOONLIGHT","NORTHWIND","MERMAID"][rng.randi_range(0,2)],.13,IVORY_*.85)
	b.place(from,Vector3.ZERO,Basis(Vector3.RIGHT,o.list)*Basis(Vector3.BACK,.022),Vector3(0,.1,0))
	for k in 20:hit(-26.+k*2.9,0,5.4 if k<16 else 5.4-(k-15)*1.2,6.)
	# The gangway.
	box(-14.,2.6,7.6,1.3,.12,5.4,WOOD,Basis(Vector3.RIGHT,.18))
	return Vector2(27.,6.4)

func dinghy_(_o,rng:RandomNumberGenerator):
	var c=[Color("3f79a0"),Color("d8d2c0"),Color("b8483c")][rng.randi_range(0,2)]
	for s in [-1.,1.]:
		wing_side(Vector3(-2.2,.55,s*.8),Vector3(1.2,.55,s*.85),Vector3(1.2,-.3,s*.5),Vector3(-2.2,-.3,s*.5),c,s)
		wing_side(Vector3(1.2,.55,s*.85),Vector3(2.7,.75,0),Vector3(2.4,-.2,0),Vector3(1.2,-.3,s*.5),c*.95,s)
	b.quad(Vector3(-2.2,-.3,-.5),Vector3(-2.2,-.3,.5),Vector3(-2.2,.55,.8),Vector3(-2.2,.55,-.8),c*.8)
	b.quad(Vector3(-2.2,.1,.65),Vector3(1.2,.1,.65),Vector3(1.2,.1,-.65),Vector3(-2.2,.1,-.65),WOOD*.7)
	for x in [-1.3,.3]:box(x,.4,0,.32,.06,1.5,WOOD)
	for x in [-1.2,0.,1.2]:hit(x,0,.85,.8)
	return Vector2(2.4,.8)

func wing_side(a:Vector3,c:Vector3,d:Vector3,e:Vector3,col:Color,s:float):
	b.quad(e,d,c,a,col if s>0. else col*.6)

func nets_(_o,rng:RandomNumberGenerator):
	for k in 7:box(rng.randf_range(-1.6,1.6),.25,rng.randf_range(-1.2,1.2),1.6,.4,1.2,Color("5f7f78")*rng.randf_range(.7,1.),Basis(Vector3.UP,rng.randf()*3.))
	for k in 5:b.rod(Vector3(rng.randf_range(-2.,2.),.5,rng.randf_range(-1.4,1.4)),Vector3(rng.randf_range(-2.,2.),.62,rng.randf_range(-1.4,1.4)),.16,Color("c8662e"),6)
	hit(0,0,1.7,.7)

func beacon_(_o,_rng):
	b.rod(Vector3(0,0,0),Vector3(0,5.4,0),1.,IVORY_,10,.7)
	b.rod(Vector3(0,2.,0),Vector3(0,3.4,0),.95,Color("b03a34"),10,.86)
	b.rod(Vector3(0,5.4,0),Vector3(0,6.5,0),.6,GLASS_,8)
	b.rod(Vector3(0,6.5,0),Vector3(0,7.1,0),.8,Color("b03a34"),8,.1)
	hit(0,0,1.1,5.)

# One length of a jetty: piles, beams and boards, some of them gone.
func deck_(o:Dictionary,rng:RandomNumberGenerator):
	var w:float=o.long
	for s in [-1.25,1.25]:
		b.rod(Vector3(s,-3.4,0),Vector3(s,.75 if rng.randf()<.5 else 0.,0),.15,WOOD*.6,6)
		box(s,-.16,0,.16,.18,w+.04,WOOD*.62)
	var n=roundi(w/.34)
	for k in n:
		if rng.randf()<.08:continue
		box(rng.randf_range(-.06,.06),-.03,-w*.5+(k+.5)*w/n,3.,.07,w/n-.05,Color("8d8371")*rng.randf_range(.8,1.08),Basis(Vector3.UP,rng.randf_range(-.02,.02)))
	if o.last:
		b.rod(Vector3(-1.2,0,-w*.5+.3),Vector3(-1.2,2.6,-w*.5+.3),.08,WOOD*.6,5)
		box(-1.2,2.5,-w*.5+.3,.4,.4,.4,Color("c9a03c"))
		hit(-1.2,-w*.5+.3,.15,2.)
		for k in 3:b.rod(Vector3(1.55,.1-k*.4,-w*.5+.7),Vector3(1.55,.1-k*.4,-w*.5+1.3),.04,STEEL_,4)
	if o.first:box(0,-.3,w*.5+.3,3.2,.5,.9,CONCRETE_)
	if rng.randf()<.25:
		b.rod(Vector3(.9,0,0),Vector3(.9,.5,0),.3,WOOD*.8,7)
		hit(.9,0,.35,.6)
