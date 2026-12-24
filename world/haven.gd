extends "res://world/outpost.gd"
# Draws the places of world/safe.gd: walls, a gate, towers, homes that can be entered, stores,
# gardens and a hearth to sit around, or what is left of them. lay() also says where people
# stand, work, sit and sleep there; life/haven.gd puts them there.
const Safe=preload("res://world/safe.gd")
const Plans_=preload("res://world/plans.gd")
const LOG_:=Color("6e4f35")
const TIN_:=Color("8b9694")
const EARTH_:=Color("5d4632")
const SACKING:=Color("a4966e")
const CLOTHS:=["b5543f","3f6f8f","d8d0c0","5c7a48","c49a3c","6d5a78"]
const WALLS:=["logs","sheet","concrete"]

static func along(chunk):
	var area=Rect2(chunk.origin,Vector2.ONE*chunk.SIZE)
	for s in Landmark.near(area.grow(10.)):
		if not s.kind in Safe.KINDS:continue
		for o in lay_out(s).out:
			if o.kind=="path" and area.grow(o.long).has_point(o.p):pave(chunk,area,PackedFloat32Array([o.p.x,o.p.y,cos(s.yaw+o.way),sin(s.yaw+o.way),o.long*.5,o.wide*.8]))
			if o.has("build") and area.grow(o.w).has_point(o.p):pave(chunk,area,PackedFloat32Array([o.p.x,o.p.y,cos(s.yaw+o.way),sin(s.yaw+o.way),o.w*.5+1.,o.d*.5+1.]))
			if not area.has_point(o.p):continue
			match o.kind:
				"house":home(chunk,s,o)
				"tree":
					chunk.grow(o.p,o.h,Flora.BROAD,chunk.near(o.p)[2])
					chunk.solids.append(Vector3(o.p.x,o.p.y,.35))
				"park":Fleet.park(chunk,o.p,s.yaw+o.way,o.what,.35 if s.alive else .8)
				_:piece(chunk,s,o)

static func home(chunk,s:Dictionary,o:Dictionary):
	var spec=spec_of(o)
	if s.alive:spec.lived=true
	chunk.props.append(Building.raise(spec,o.p,s.yaw+o.way,chunk.near(o.p)[2]))
	chunk.footprints.append([o.p,s.yaw+o.way,o.w*.5+.3,o.d*.5+.3])

static func spec_of(o:Dictionary)->Dictionary:
	var rng=RandomNumberGenerator.new()
	rng.seed=o.seed
	var spec
	if o.build=="home":spec=Building.house(rng,o.style,o.rich,o.w,o.d)
	elif o.build in ["barn","depot","mill","market","garage"]:spec=Building.hall(rng,o.build,o.w,o.d)
	else:spec=Building.civic(rng,o.build,o.w,o.d)
	if o.has("label"):spec.label=o.label
	if o.build!="home" and spec.floors>1:spec.floors=1
	return spec

static func piece(chunk,s:Dictionary,o:Dictionary):
	var rng=RandomNumberGenerator.new()
	rng.seed=o.seed
	var v=new(chunk,o.p,s.yaw+o.way,s.h if o.kind=="deck" else (0. if o.kind=="dinghy" else null))
	v.b.tag=Vector2(5.,.12 if s.alive else .55)
	var half=v.call(o.kind+"_",o,rng)
	v.finish()
	# What the living keep outside is theirs; where nobody is left it can be taken.
	var loot={"crates2":"army_box","army_tent":"army_tent","refuge":"tent","tank2":"water","well2":"water","shack":"tent"}.get(o.kind,"")
	if loot!="" and half is Vector2 and (not s.alive or loot=="water"):chunk.places.append([loot,o.p,flank(o.p,s.yaw+o.way,half)])

# --- Where everything stands ----------------------------------------------------------------

# {"out": the pieces, "spots": where people are, "lamps": where light hangs}.
static func lay_out(s:Dictionary)->Dictionary:
	Safe.lock.lock()
	var had=s.get("plan")
	Safe.lock.unlock()
	if had!=null:return had
	var rng=RandomNumberGenerator.new()
	rng.seed=s.seed
	var g={"s":s,"rng":rng,"out":[],"spots":{"home":[],"watch":[],"farm":[],"seat":[],"smith":[],"cook":[],"care":[],"trade":[],"wood":[],"stroll":[],"fish":[]},"lamps":[],"gate":Vector2.INF}
	match s.kind:
		"haven":walled(g)
		"post":checkpoint(g)
		"lookout":lonely(g)
		"isle":islet(g)
	var plan={"out":g.out,"spots":g.spots,"lamps":g.lamps,"gate":g.gate}
	Safe.lock.lock()
	s.plan=plan
	Safe.lock.unlock()
	return plan

# A place for somebody: where he stands and which way he looks.
static func spot(g:Dictionary,what:String,x:float,z:float,look:=0.,high:=0.):
	g.spots[what].append({"p":g.s.p+Vector2(x,z).rotated(g.s.yaw),"aim":g.s.yaw+look,"high":high})

static func lamp(g:Dictionary,x:float,z:float,high:=3.25):
	g.lamps.append([g.s.p+Vector2(x,z).rotated(g.s.yaw),high])

static func dwelling(g:Dictionary,x:float,z:float,way:float,build:="home",w:=9.,d:=8.,more:={}):
	var s=g.s
	var o={"build":build,"w":w,"d":d,"style":s.look,"rich":[.12,.45,.8][s.rank]+g.rng.randf()*.15}
	o.merge(more)
	stand_(g,"house",x,z,way,o)
	if build!="home":return
	var own=g.out[-1]
	var spec=spec_of(own)
	own.w=spec.w
	own.d=spec.d
	for q in Plans_.outs(spec):
		var at=Vector2(x,z)+(Vector2(q.x,q.z)+q.n*1.15).rotated(way)
		g.spots.home.append({"p":s.p+at.rotated(s.yaw),"aim":s.yaw+way+PI,"high":0.})
		# What stands along the front wall, on the side the door leaves free.
		var e=-1. if q.x>0. else 1.
		var u=Vector2(e*(spec.w*.5-1.35),spec.d*.5+.75).rotated(way)
		stand_(g,"doorside",x+u.x,z+u.y,way,{"live":s.alive,"sort":g.rng.randi_range(0,3)})
		break

# A trodden way through these points.
static func path(g:Dictionary,pts:Array,wide:=1.5):
	for k in pts.size()-1:
		var a:Vector2=pts[k]
		var c:Vector2=pts[k+1]
		var n=maxi(1,roundi(a.distance_to(c)/6.))
		for i in n:
			var m=a.lerp(c,(i+.5)/n)
			stand_(g,"path",m.x,m.y,(c-a).angle(),{"long":a.distance_to(c)/n,"wide":wide})

static func ring(g:Dictionary,half:Vector2,style:String,gate:=3.3,north:=true):
	var rng:RandomNumberGenerator=g.rng
	var live:bool=g.s.alive
	for turn in 4:
		if turn==2 and not north:continue
		var run=half.x if turn%2==0 else half.y
		var off=half.y if turn%2==0 else half.x
		# The front leaves room for the gate; the panels on either side of it end at its posts.
		var parts=[[-run,run]] if turn!=0 else [[-run,-gate],[gate,run]]
		for q in parts:
			var n=maxi(1,roundi((q[1]-q[0])/4.))
			var long=(q[1]-q[0])/n
			for k in n:
				var at=Vector2(q[0]+(k+.5)*long,off).rotated(turn*PI*.5)
				var state="whole" if live or rng.randf()>.2 else ("down" if rng.randf()<.6 else "")
				if state=="":continue
				stand_(g,"wall",at.x,at.y,turn*PI*.5,{"long":long,"style":style if style!="sheet" or rng.randf()>.14 else "bus","down":state=="down"})

static func walled(g:Dictionary):
	var s=g.s
	var rng:RandomNumberGenerator=g.rng
	var live:bool=s.alive
	var hx:float=s.half.x
	var hz:float=s.half.y
	s.look=["timber","highland","plain","timber"][rng.randi_range(0,3)]
	s.wall=["logs","sheet"][rng.randi_range(0,1)] if s.rank<2 else "concrete"
	if s.rank==1 and rng.randf()<.35:s.wall="concrete"
	ring(g,Vector2(hx-1.6,hz-1.6),s.wall)
	stand_(g,"gateway",0.,hz-1.6,0.,{"word":s.name,"live":live})
	g.gate=s.p+Vector2(0.,hz-1.6).rotated(s.yaw)
	# The track to the road.
	var gate:Vector2=s.lane[0]
	var road:Vector2=s.lane[1]
	var bits=ceili(gate.distance_to(road)/6.)
	for k in bits:
		var p=gate.lerp(road,(k+.5)/bits)
		if absf(L.road_at(p)[0])<3.2:continue
		g.out.append({"kind":"track","p":p,"at":p,"way":(road-gate).angle()-s.yaw,"seed":rng.randi(),"long":gate.distance_to(road)/bits})
	# --- Watch ---
	var towers=[[7.4,hz-5.2,PI]]
	# In the corners behind the last houses, clear of their walls.
	if s.rank>0:towers.append([-hx+4.4,-hz+4.4,0.])
	if s.rank>1:towers.append_array([[hx-4.4,-hz+4.4,0.],[-7.4,hz-5.2,PI]])
	for k in towers.size():
		var t=towers[k]
		var down=not live and rng.randf()<.45
		# One that has come down lies along the wall behind the houses, or away from the gate.
		stand_(g,"perch",t[0],t[1],0. if not down or k==0 else (PI if k==3 else PI*.5),{"down":down,"lamp":k==0})
		if k<2:spot(g,"watch",t[0],t[1]+.75,t[2],5.72)
	spot(g,"watch",2.4,hz-4.4,PI)
	for x in [-5.6,5.6]:stand_(g,"sandbags",x,hz+3.4,rng.randf_range(-.2,.2))
	# Light at the gate, to be found by in the dark.
	for e in [-1.,1.]:
		stand_(g,"lantern",e*4.5,hz+.5,PI if e>0. else 0.,{"live":live})
		lamp(g,e*3.8,hz+.5)
	var n=roundi(hx/7.)
	for k in n:
		for e in [-1.,1.]:
			var x=e*(9.+k*(hx-9.)/n)
			if rng.randf()<(.75 if live else .4):stand_(g,"stakes",x,hz+2.6,0.,{})
	# --- The middle: a hearth, the long table, the well ---
	stand_(g,"hearth",0.,0.,0.,{"live":live})
	for k in 8:
		var a=k*TAU/8.+.39
		spot(g,"seat",cos(a)*2.55,sin(a)*2.1,a-PI*.5)
	stand_(g,"mess",-8.4,1.2,0.,{"live":live})
	spot(g,"cook",-1.75,-.9,PI*.62)
	stand_(g,"well2",7.8,-.6,0.)
	stand_(g,"news",4.2,5.2,rng.randf_range(-.15,.15),{"live":live})
	for q in ([[-4.6,6.4],[4.8,-4.6]] if s.rank==0 else [[-4.6,8.4],[5.,-6.],[-hx*.55,-2.4],[hx*.5,3.2]]):
		stand_(g,"lantern",q[0],q[1],0.,{"live":live})
		lamp(g,q[0]+.7,q[1])
	# --- Homes: a row at the back, one or two down each side, a second row in a town ---
	var slots=[]
	var many=1+floori((hx*2.-20.8)/12.)
	var edge=10.4 if s.rank==0 else 11.9
	for k in many:slots.append([lerpf(-hx+edge,hx-edge,float(k)/(many-1)),-hz+9.+rng.randf_range(-.8,.8),rng.randf_range(-.06,.06)])
	var z=-hz+(22.5 if s.rank==0 else 22.)
	while z<5.:
		for e in [-1.,1.]:slots.append([e*(hx-8.2),z,e*PI*.5+rng.randf_range(-.05,.05)])
		z+=11.2
	if s.rank==2:for x in [-25.5,-12.5,12.5,25.5]:slots.append([x,-hz+25.,rng.randf_range(-.06,.06)])
	# What is not a home, by the number of its slot.
	var uses={}
	uses[many-1]="barn" if s.rank==0 else "depot"
	uses[many/2]="health" if s.rank>0 else ""
	uses[many+1]="forge"
	if s.rank==2:uses[many*2/3+1]="market"
	for k in slots.size():
		var q=slots[k]
		match uses.get(k,""):
			"barn","depot":
				dwelling(g,q[0],q[1],q[2],uses[k],10.4,8.6,{"label":"DEPO"})
				spot(g,"stroll",q[0],q[1]+6.4,PI)
			"health":
				dwelling(g,q[0],q[1],q[2],"health",10.8,8.8,{"label":"REVİR"})
				spot(g,"care",q[0]+1.6,q[1]+5.9,0.)
			"market":
				dwelling(g,q[0],q[1],q[2],"market",11.,8.6,{"label":"ERZAK"})
			"forge":
				stand_(g,"smithy",q[0],q[1],q[2],{"live":live})
				var at=Vector2(q[0],q[1])+Vector2(-.2,.9).rotated(q[2])
				spot(g,"smith",at.x,at.y,q[2])
			_:
				if k==many+(0 if s.rank==0 else 2):
					stand_(g,"shack",q[0],q[1],q[2],{"live":live})
					var at=Vector2(q[0],q[1])+Vector2(0.,3.1).rotated(q[2])
					g.spots.home.append({"p":s.p+at.rotated(s.yaw),"aim":s.yaw+q[2]+PI,"high":0.})
				else:dwelling(g,q[0],q[1],q[2])
	# --- Where they walk ---
	path(g,[Vector2(0.,hz+1.),Vector2(0.,3.)],2.1)
	path(g,[Vector2(0.,-3.),Vector2(0.,-hz+16.2)],1.8)
	path(g,[Vector2(-hx+10.,-hz+15.8),Vector2(hx-10.,-hz+15.8)],1.5)
	path(g,[Vector2(-hx+14.5,.6),Vector2(-4.,.4)],1.5)
	path(g,[Vector2(4.,.4),Vector2(hx-12.5,.6)],1.5)
	path(g,[Vector2(1.,7.4),Vector2(hx-6.5,7.)],1.)
	path(g,[Vector2(-1.,6.8),Vector2(-hx+8.,hz-11.6)],1.1)
	for q in g.spots.home:
		var door=(q.p-s.p).rotated(-s.yaw)
		var to=Vector2(clampf(door.x,-hx+10.,hx-10.),-hz+15.8)
		for w in [Vector2(clampf(door.x,-hx+14.5,hx-12.5),.6),Vector2(0.,clampf(door.y,-hz+16.,-3.))]:if w.distance_to(door)<to.distance_to(door):to=w
		if to.distance_to(door)>1.:path(g,[door,to],.75)
	# --- The front right: gardens, their water, what grows under plastic ---
	var x0=11.6
	var cols=maxi(1,floori((hx-5.-x0)/7.4))
	var rows=maxi(1,floori((hz-9.-8.)/4.6))
	for i in cols:
		for j in rows:
			var x=x0+3.4+i*7.4
			var w=9.6+j*4.6
			if i==cols-1 and j==0 and s.rank>0:
				stand_(g,"tunnel",x,w+.6,0.,{"live":live})
				continue
			stand_(g,"plot",x,w,0.,{"live":live,"crop":(i*2+j+s.seed)%5})
			spot(g,"farm",x+rng.randf_range(-1.5,1.5),w+2.15,PI)
	stand_(g,"tank2",x0-1.4,9.,0.,{"live":live})
	# --- The front left: wood, washing, a cart or a lorry, somebody's stall ---
	stand_(g,"stall2",-8.6,8.6,0.,{"live":live})
	spot(g,"trade",-8.6,7.3,0.)
	stand_(g,"woodpile",-hx+7.,hz-9.,.1)
	spot(g,"wood",-hx+9.4,hz-8.2,-PI*.5)
	stand_(g,"washing",-hx+8.6,hz-14.5 if s.rank>0 else 9.,.25,{"live":live})
	stand_(g,"coop2",-15.,hz-7.,-.1,{"live":live})
	spot(g,"farm",-15.,hz-5.,PI)
	if s.rank>0:stand_(g,"swing2",-15.2,6.6,.2)
	if s.rank>0:
		stand_(g,"park",-hx*.55,hz-12.,rng.randf_range(-.2,.2),{"what":"tow" if rng.randf()<.5 else "tractor"})
		stand_(g,"solar2",hx*.34,-4.2,0.,{"live":live})
		stand_(g,"crates2",-hx*.4,-hz+20.,.3)
	if s.rank==2:
		stand_(g,"mast2",hx*.62,-1.4,0.)
		stand_(g,"mess",-19.6,1.2,0.,{"live":live})
		for q in [[-13.,12.],[13.5,-6.6],[-20.,-6.4]]:stand_(g,"tree",q[0],q[1],0.,{"h":6.+rng.randf()*2.})
	for q in [[0.,hz*.45],[-hx*.5,0.],[hx*.5,0.],[0.,-hz*.42]]:spot(g,"stroll",q[0],q[1])
	# Those who did not live to see it.
	for k in (2+s.rank*2 if live else 7+s.rank*4):stand_(g,"mound",-hx*.75+k*1.7+rng.randf_range(-.2,.2),hz+8.5+(k%2)*.7,rng.randf_range(-.1,.1),{"old":k%3})
	if not live:ruin(g,hx,hz)

# Somewhere in this rectangle, but not in or against a house.
static func strew(g:Dictionary,kind:String,from:Vector2,to:Vector2):
	var at=from
	for k in 24:
		at=Vector2(g.rng.randf_range(from.x,to.x),g.rng.randf_range(from.y,to.y))
		if g.out.all(func(o):return o.kind!="house" or beside(at,o)>2.4):break
	stand_(g,kind,at.x,at.y,g.rng.randf()*TAU)

# Metres from a point of the yard to the walls of a house.
static func beside(at:Vector2,o:Dictionary)->float:
	var own=(at-o.at).rotated(-o.way).abs()-Vector2(o.w,o.d)*.5
	return Vector2(maxf(own.x,0.),maxf(own.y,0.)).length()

# What happened here: a fire, beds in the open, a last stand at the gate.
static func ruin(g:Dictionary,hx:float,hz:float):
	var rng:RandomNumberGenerator=g.rng
	stand_(g,"notice",6.4,hz+7.,rng.randf_range(-.2,.2),{"word":["HASTALIK VAR","GİRME","GERİ DÖN","KİMSE KALMADI"][rng.randi_range(0,3)]})
	for k in 3+g.s.rank*2:strew(g,"debris",Vector2(-hx+6.,-4.),Vector2(hx-6.,hz-4.))
	for k in 2:stand_(g,"refuge",rng.randf_range(-8.,8.)+k*4.,rng.randf_range(6.,hz-8.),rng.randf()*TAU)
	stand_(g,"crates2",rng.randf_range(-6.,6.),-7.,rng.randf()*3.)

static func checkpoint(g:Dictionary):
	var s=g.s
	var rng:RandomNumberGenerator=g.rng
	var live:bool=s.alive
	s.rank=0
	s.look="plain"
	# The road runs along x through the middle; the camp is on its far side.
	for e in [-1.,1.]:
		for k in 2:stand_(g,"block3",e*(9.6+k*3.4),(1.75 if k==0 else -1.75)*e,rng.randf_range(-.1,.1),{"live":live})
		stand_(g,"sandbags",e*6.2,-5.1,rng.randf_range(-.1,.1))
	stand_(g,"barrier2",-4.6,-4.1,0.,{"live":live})
	stand_(g,"perch",9.4,-9.4,0.,{"down":not live and rng.randf()<.5,"lamp":true})
	spot(g,"watch",9.4,-8.65,0.,5.72)
	stand_(g,"booth2",-7.6,-6.4,0.,{"live":live})
	spot(g,"watch",-4.9,-5.6,0.)
	if rng.randf()<.5:stand_(g,"army_tent",0.,-10.4,0.)
	else:stand_(g,"shack",.4,-10.4,0.,{"live":live})
	g.spots.home.append({"p":s.p+Vector2(.4,-7.2).rotated(s.yaw),"aim":s.yaw+PI,"high":0.})
	stand_(g,"hearth",4.4,-7.4,0.,{"live":live,"small":true})
	for k in 4:
		var a=k*TAU/4.+.4
		spot(g,"seat",4.4+cos(a)*1.9,-7.4+sin(a)*1.5,a-PI*.5)
	stand_(g,"crates2",-12.,-8.,.4)
	stand_(g,"notice",-13.4,5.4,0.,{"word":"DUR" if live else "YOL KAPALI"})
	stand_(g,"lantern",-2.9,-5.4,0.,{"live":live})
	lamp(g,-2.2,-5.4)
	spot(g,"stroll",3.,-4.8)
	spot(g,"stroll",-10.,-5.)
	if not live:
		stand_(g,"wreck",rng.randf_range(4.,8.),4.9,rng.randf_range(-.3,.3))
		for k in 3:stand_(g,"mound",-4.+k*1.7,-13.,0.,{"old":k})
		stand_(g,"debris",-1.,-6.,1.)

static func lonely(g:Dictionary):
	var s=g.s
	var rng:RandomNumberGenerator=g.rng
	var live:bool=s.alive
	s.rank=0
	s.look="timber"
	stand_(g,"perch",3.4,-2.6,0.,{"down":not live and rng.randf()<.25,"lamp":live})
	spot(g,"watch",3.4,-1.85,PI*rng.randf(),5.72)
	stand_(g,"shack",-3.8,-3.2,0.,{"live":live})
	g.spots.home.append({"p":s.p+Vector2(-3.8,-.1).rotated(s.yaw),"aim":s.yaw+PI,"high":0.})
	stand_(g,"hearth",-.6,2.6,0.,{"live":live,"small":true})
	for k in 3:
		var a=k*TAU/3.+.5
		spot(g,"seat",-.6+cos(a)*1.9,2.6+sin(a)*1.5,a-PI*.5)
	stand_(g,"woodpile",5.4,3.2,.2)
	spot(g,"wood",3.7,4.1,PI*.5)
	if rng.randf()<.6:stand_(g,"crates2",-6.6,1.4,.8)
	stand_(g,"stakes",0.,7.6,0.,{})
	stand_(g,"stakes",-5.,7.2,.2,{})
	spot(g,"stroll",0.,5.)
	if not live:stand_(g,"mound",-7.4,5.,.2,{"old":1})

static func islet(g:Dictionary):
	var s=g.s
	var rng:RandomNumberGenerator=g.rng
	var live:bool=s.alive
	s.look="coast"
	s.rank=1
	var a:Vector2=s.link[0]
	var c:Vector2=s.link[1]
	var dir=(c-a).normalized()
	var n=ceili(a.distance_to(c)/4.)
	for k in n:
		var p=a.lerp(c,(k+.5)/n)
		g.out.append({"kind":"deck","p":p,"at":p,"way":dir.angle()+PI*.5-s.yaw,"seed":rng.randi(),"long":a.distance_to(c)/n,"last":false,"first":k==0})
	# A palisade at the head of the planks is all the wall an island needs.
	var side=dir.orthogonal()
	for k in [-2,-1,1,2]:
		var p=a-dir*1.5+side*(k*3.4-signf(k)*.1)
		var at=(p-s.p).rotated(-s.yaw)
		stand_(g,"wall",at.x,at.y,dir.angle()-PI*.5-s.yaw,{"long":3.3,"style":"logs","down":not live and rng.randf()<.4})
	var door=(a-dir*1.5-s.p).rotated(-s.yaw)
	stand_(g,"gateway",door.x,door.y,dir.angle()-PI*.5-s.yaw,{"word":s.name,"live":live,"small":true})
	g.gate=a-dir*1.5
	var free=func(x,z,r):return Vector2(x,z).distance_to(door)>r+3.
	stand_(g,"hearth",0.,1.5,0.,{"live":live})
	for k in 8:
		var u=k*TAU/8.+.39
		spot(g,"seat",cos(u)*2.55,1.5+sin(u)*2.1,u-PI*.5)
	spot(g,"cook",-1.75,.6,PI*.62)
	var homes=0
	for q in [[-14.,-9.,0.],[-2.,-11.,0.],[10.,-10.,0.],[-20.,3.,-PI*.5],[19.,2.,PI*.5]]:
		if homes>=4 or not free.call(q[0],q[1],7.):continue
		dwelling(g,q[0],q[1],q[2]+rng.randf_range(-.08,.08),"home",8.8,7.8)
		homes+=1
	for q in [[9.,9.],[-9.,10.],[9.,13.4],[16.,11.]]:
		if not free.call(q[0],q[1],4.):continue
		stand_(g,"plot",q[0],q[1],0.,{"live":live,"crop":rng.randi_range(0,4)})
		spot(g,"farm",q[0],q[1]+2.15,PI)
	for q in [[-7.6,2.4,"mess"],[7.4,1.6,"well2"],[-12.,3.6,"washing"],[-4.6,-4.6,"lantern"],[12.4,-3.6,"nets2"]]:
		if free.call(q[0],q[1],2.):stand_(g,q[2],q[0],q[1],rng.randf_range(-.1,.1),{"live":live})
	lamp(g,-3.9,-4.6)
	# Boats drawn up where the water is.
	for k in 14:
		var u=Vector2.from_angle(k*TAU/14.+.2)
		if u.dot(dir.rotated(-s.yaw))>.55:continue
		var r=12.
		while r<48. and L.dist(s.p+(u*r).rotated(s.yaw))>1.2:r+=1.
		if r>=47.:continue
		if k%4==1:stand_(g,"skiff",u.x*(r-2.4),u.y*(r-2.4),u.angle())
		elif g.spots.fish.size()<2:spot(g,"fish",u.x*(r-1.2),u.y*(r-1.2),u.angle()+PI*.5)
	for q in [[0.,7.],[-9.,-3.],[8.,-4.]]:spot(g,"stroll",q[0],q[1])
	spot(g,"watch",door.x*.86+1.,door.y*.86,(dir.angle()+PI*.5)-s.yaw)
	if not live:
		for k in 2:strew(g,"debris",Vector2(-9.,-3.),Vector2(9.,8.))
		for k in 6:stand_(g,"mound",-6.+k*1.7,-17.,0.,{"old":k%3})

# --- Walls --------------------------------------------------------------------------------

func wall_(o:Dictionary,rng:RandomNumberGenerator):
	var w:float=o.long
	var from=b.verts.size()
	var high=2.7
	match o.style:
		"logs":
			b.tag.x=0.
			var n=roundi(w/.31)
			for k in n:
				var x=-w*.5+(k+.5)*w/n
				var h=high+rng.randf_range(-.16,.2)
				var c=LOG_*rng.randf_range(.8,1.12)
				b.rod(Vector3(x,-.5,rng.randf_range(-.03,.03)),Vector3(x,h-.32,0),.165,c,6,.15,false)
				b.rod(Vector3(x,h-.32,0),Vector3(x,h,0),.15,Color("b08a5c")*rng.randf_range(.85,1.05),6,.02,false)
			for y in [.7,1.9]:b.rod(Vector3(-w*.5,y,-.2),Vector3(w*.5,y,-.2),.075,LOG_*.8,5)
			b.rod(Vector3(0,.0,-1.35),Vector3(0,1.9,-.2),.09,LOG_*.75,5)
		"sheet":
			var x=-w*.5
			while x<w*.5-.05:
				var d=minf(rng.randf_range(.9,1.3),w*.5-x)
				var c=[TIN_,TIN_*.86,Color("6f7f86"),Color("8a5f45"),Color("5f7467"),Color("9a8f78")][rng.randi_range(0,5)]
				var h=high+rng.randf_range(-.25,.1)
				box(x+d*.5,h*.5,.02*rng.randi_range(-1,1),d+.05,h,.04,c)
				for k in 4:box(x+(k+.5)*d/4.,h*.5,.05,.05,h-.04,.03,c*.82)
				if rng.randf()<.5:box(x+d*.5,rng.randf_range(.3,1.4),.075,d*.7,rng.randf_range(.3,.8),.02,RUST_*rng.randf_range(.8,1.2))
				x+=d
			b.tag.x=0.
			for y in [.5,2.1]:box(0,y,-.1,w,.11,.09,LOG_)
			for e in [-1.,1.]:b.rod(Vector3(e*w*.32,-.3,-.16),Vector3(e*w*.32,high,-.16),.09,LOG_*.9,6)
			b.rod(Vector3(0,0,-1.3),Vector3(0,1.9,-.2),.08,LOG_*.75,5)
			b.tag.x=5.
			for k in 2:b.rod(Vector3(-w*.5,high+.12+k*.2,0),Vector3(w*.5,high+.1+k*.2,0),.014,RUST_,3,-1.,false)
		"concrete":
			var n=roundi(w/1.95)
			for k in n:
				var x=-w*.5+(k+.5)*w/n
				var c=CONCRETE_*rng.randf_range(.9,1.05)
				var lean=Basis(Vector3.RIGHT,rng.randf_range(-.02,.02))
				box(x,1.5,0,w/n-.05,2.9,.24,c,lean)
				box(x,.28,0,w/n-.05,.42,1.,c*.93)
				box(x,2.62,.125,w/n-.4,.07,.02,c*.75,lean)
				if rng.randf()<.3:box(x+.2,1.3,.13,.7,.9,.02,c*.82)
			for k in 3:b.rod(Vector3(-w*.5,3.05+k*.14,-.05+k*.05),Vector3(w*.5,3.05+k*.14,-.05+k*.05),.014,RUST_,3,-1.,false)
			b.tag.x=0.
			box(0,1.65,-.72,w,.08,.8,LOG_*1.1)
			for e in [-1.,1.]:b.rod(Vector3(e*w*.4,0,-1.),Vector3(e*w*.4,1.6,-1.),.06,LOG_*.8,5)
		"bus":
			# Half a bus stood on its side: nobody carries that away.
			box(0,1.25,0,w,2.3,1.1,Color(["b98a35","3f6480","8c4438"][rng.randi_range(0,2)])*rng.randf_range(.85,1.))
			box(0,2.44,0,w,.1,1.14,INK)
			for k in 3:box(-w*.33+k*w*.33,1.6,.56,w*.24,.8,.03,GLASS_*.8)
			box(0,.6,.565,w,.12,.02,IVORY_)
			b.tag.x=0.
			for k in 3:box(-w*.33+k*w*.33,1.6,.6,w*.3,.16,.03,Color("a5814f"),Basis(Vector3.BACK,.25-.25*k))
	b.tag.x=5.
	if o.down:
		b.place(from,Vector3.ZERO,Basis(Vector3.RIGHT,1.34 if o.seed%2 else -1.3),Vector3(0,.18,.4))
		for x in [-w*.3,w*.3]:hit(x,1.2,.6,.5)
		return
	for k in 4:hit(-w*.375+k*w*.25,0,w*.125+.12,2.7)

# Posts, the beam over them and the name of the place; the leaves are life/haven.gd's.
func gateway_(o:Dictionary,rng:RandomNumberGenerator):
	var wide=1.75 if o.get("small",false) else 3.3
	b.tag.x=0.
	for e in [-1.,1.]:
		b.rod(Vector3(e*wide,-.6,0),Vector3(e*wide,4.5,0),.24,LOG_*.95,8,.2)
		b.rod(Vector3(e*wide,0.,-1.7),Vector3(e*wide,3.1,-.1),.13,LOG_*.8,6)
		hit(e*wide,0,.34,4.5)
		b.tag.x=5.
		for y in [.5,1.7,3.6]:b.rod(Vector3(e*wide,y,0),Vector3(e*wide,y+.1,0),.265,INK,8)
		b.tag.x=0.
	b.rod(Vector3(-wide-.5,4.25,0),Vector3(wide+.5,4.25,0),.17,LOG_,7)
	b.rod(Vector3(-wide-.3,3.5,0),Vector3(wide+.3,3.5,0),.12,LOG_*.9,6)
	var scale=minf(.13,(wide*2.-.9)/(o.word.length()*4+1))
	var w=(o.word.length()*4+3)*scale
	box(0,3.88,.17,w,.98,.07,Color("8a6a48"))
	for y in [3.62,3.9,4.16]:box(0,y,.21,w-.08,.02,.012,Color("6b4f34"))
	b.tag.x=5.
	Sign.text(b,0,3.88,.225,o.word,scale,IVORY_)
	if o.live:return
	# Broken in: one leaf on the ground, the other hanging.
	b.tag.x=0.
	for k in 7:box(-wide+.3+k*.42,.12+k*.02,1.6,.38,.07,2.6,LOG_*rng.randf_range(.8,1.1),Basis(Vector3.UP,.2))
	for k in 5:box(wide-.25-k*.16,1.3,-.5-k*.36,.07,2.3,.36,LOG_*rng.randf_range(.8,1.1),Basis(Vector3.UP,.42))
	hit(wide-.7,-1.2,.7,2.3)

func stakes_(_o,rng:RandomNumberGenerator):
	b.tag.x=0.
	b.rod(Vector3(-1.7,.42,0),Vector3(1.7,.42,0),.1,LOG_*.85,6)
	for k in 7:
		var x=-1.5+k*.5
		var e=1. if k%2 else -1.
		b.rod(Vector3(x,-.1,-.45*e),Vector3(x+rng.randf_range(-.05,.05),1.05,.55*e),.06,LOG_*rng.randf_range(.9,1.15),5,.012)
	for x in [-1.1,0.,1.1]:hit(x,0,.45,.9)

# Two ruts with grass between them.
func track_(o:Dictionary,rng:RandomNumberGenerator):
	for e in [-1.,1.]:
		for k in 2:patch(-o.long*.5+k*o.long*.5-.05,e*.95-.5,-o.long*.5+(k+1)*o.long*.5+.05,e*.95+.5,EARTH_*rng.randf_range(1.25,1.4),.045)
	for k in 2:weed(rng.randf_range(-o.long*.5,o.long*.5),.04,rng.randf_range(-.25,.25),rng,.9)

# --- The watch ----------------------------------------------------------------------------

func path_(o:Dictionary,rng:RandomNumberGenerator):
	var n=ceili(o.long/1.35)
	for k in n:
		var x=-o.long*.5+(k+.5)*o.long/n
		var z=rng.randf_range(-.14,.14)*o.wide
		var c=EARTH_*rng.randf_range(1.12,1.34)
		var last=Vector3.ZERO
		var first=Vector3.ZERO
		var y=.034+.003*(k%4)
		var mid=Vector3(x,ground_at(x,z)+y,z)
		for j in 9:
			var a=j*TAU/8.
			var r=o.wide*rng.randf_range(.8,1.1)
			var q=Vector3(x+cos(a)*maxf(r,.95),0,z+sin(a)*r)
			q.y=ground_at(q.x,q.z)+y
			if j==0:first=q
			elif j<8:b.tri(mid,q,last,c)
			else:b.tri(mid,first,last,c)
			last=q
	for k in 3:
		var e=1. if k%2 else -1.
		box(rng.randf_range(-o.long*.5,o.long*.5),.04,e*o.wide*rng.randf_range(.5,1.),rng.randf_range(.12,.26),.09,.16,Color("7f7c73")*rng.randf_range(.8,1.1),Basis(Vector3.UP,rng.randf()*3.))

# Beside a door: a bench, a barrel under the gutter, flowers in tins, firewood.
func doorside_(o:Dictionary,rng:RandomNumberGenerator):
	b.tag.x=0.
	match int(o.sort):
		0:
			box(0,.45,0,1.5,.07,.4,Color("a07c52"))
			box(0,.85,-.24,1.5,.24,.05,Color("a07c52")*.9)
			for x in [-.6,.6]:box(x,.22,0,.08,.44,.36,LOG_)
			hit(-.35,0,.4,.6)
			hit(.35,0,.4,.6)
		1:
			for r in 3:for k in 6-r%2:b.rod(Vector3(-.72+k*.28+(r%2)*.14,.14+r*.24,-.32),Vector3(-.72+k*.28+(r%2)*.14,.14+r*.24,.3),.125,LOG_*rng.randf_range(.85,1.15),6)
			hit(-.35,0,.42,.8)
			hit(.35,0,.42,.8)
		2:
			b.tag.x=5.
			b.rod(Vector3(-.4,0,-.05),Vector3(-.4,.85,-.05),.29,Color(["3f6480","5c6343","8a4a34"][rng.randi_range(0,2)]),11)
			for y in [.28,.58]:b.rod(Vector3(-.4,y,-.05),Vector3(-.4,y+.04,-.05),.305,INK*1.3,11)
			b.rod(Vector3(-.4,.86,-.05),Vector3(-.4,.88,-.05),.25,Color("28404c"),11)
			b.rod(Vector3(.35,0,0),Vector3(.35,.32,0),.14,TIN_*.75,9,.18)
			hit(-.4,0,.34,.9)
		3:
			b.tag.x=0.
			box(0,.3,-.1,1.4,.05,.4,Color("a07c52"))
			for x in [-.6,.6]:box(x,.15,-.1,.06,.3,.34,LOG_)
			hit(0,-.1,.5,.5)
	for k in 4:
		b.tag.x=5.
		var x=-.6+k*.4
		var z=.34
		var y=.0 if o.sort!=3 else .32
		if o.sort==3:z=-.1
		b.rod(Vector3(x,y,z),Vector3(x,y+.2,z),.085,[Color("a5643f"),TIN_*.8,Color("b5543f")][k%3],7,.105)
		if not o.live:continue
		b.tag.x=1.
		box(x,y+.29,z,.2,.18,.2,Color("5d8a42")*rng.randf_range(.85,1.1),Basis(Vector3.UP,k*.8))
		b.tag.x=5.
		box(x+.03,y+.4,z,.1,.07,.1,[Color("c2452f"),Color("e0c04a"),IVORY_,Color("b0608a")][k],Basis(Vector3.UP,k*.9))

# A tower with a roof and a ladder. Whoever stands up there stands at 5.7 m.
func perch_(o:Dictionary,rng:RandomNumberGenerator):
	b.tag.x=0.
	if o.down:
		for k in 4:b.rod(Vector3(-1.+k*.5,.2+k*.1,-1.2),Vector3(5.,.4+k*.3,-1.+k*.7),.13,LOG_*.8,5)
		for k in 6:box(5.6+k*.3,.3+.1*k,rng.randf_range(-.4,.4),.24,.06,2.4,LOG_*rng.randf_range(.8,1.1),Basis(Vector3.BACK,rng.randf_range(-.5,.5)))
		for x in [0.,2.,4.,6.]:hit(x,0,1.,1.)
		return
	for x in [-1.1,1.1]:
		for z in [-1.1,1.1]:
			b.rod(Vector3(x*1.32,-.4,z*1.32),Vector3(x*1.02,5.6,z*1.02),.14,LOG_,7,.12)
			b.rod(Vector3(x*1.02,5.6,z*1.02),Vector3(x,7.75,z),.075,LOG_*.95,6)
			hit(x*1.3,z*1.3,.26,4.)
	for y in [.5,2.9]:
		var r=lerpf(1.45,1.12,y/5.6)
		var q=lerpf(1.45,1.12,(y+2.2)/5.6)
		for e in [-1.,1.]:
			b.rod(Vector3(-r,y,e*r),Vector3(q,y+2.2,e*q),.055,LOG_*.8,5)
			b.rod(Vector3(e*r,y,r),Vector3(e*q,y+2.2,-q),.055,LOG_*.8,5)
			b.rod(Vector3(-r,y,e*r),Vector3(r,y,e*r),.06,LOG_*.85,5)
	for k in 9:box(-1.36+k*.34,5.62,0,.31,.08,3.,Color("a07c52")*rng.randf_range(.85,1.08))
	for e in [-1.,1.]:
		for k in 3:
			box(0,5.95+k*.3,e*1.44,2.95,.2,.05,Color("8d6c49")*rng.randf_range(.85,1.08))
			if e<0. or k<1:box(e*1.44,5.95+k*.3,0,.05,.2,2.95,Color("8d6c49")*rng.randf_range(.85,1.08))
	box(1.44,6.55,.55,.05,.2,1.8,Color("8d6c49"))
	b.tag.x=5.
	# Sheets of a roof, ribbed, with a ridge.
	for e in [-1.,1.]:
		var tilt=Basis(Vector3.RIGHT,e*.34)
		box(0,7.92,e*.84,3.5,.05,1.85,TIN_*rng.randf_range(.85,1.),tilt)
		for k in 9:box(-1.6+k*.4,7.96,e*.84,.05,.04,1.83,TIN_*.75,tilt)
	b.rod(Vector3(-1.78,8.22,0),Vector3(1.78,8.22,0),.06,TIN_*.7,5)
	b.tag.x=0.
	for e in [-.24,.24]:b.rod(Vector3(e,0,1.95),Vector3(e,6.3,1.5),.045,LOG_*1.1,5)
	for k in 14:b.rod(Vector3(-.24,.4+k*.4,1.93-k*.029),Vector3(.24,.4+k*.4,1.93-k*.029),.028,LOG_*1.2,4)
	b.tag.x=5.
	box(-1.05,5.85,1.05,.5,.4,.4,OLIVE)
	if o.lamp:
		b.rod(Vector3(1.4,6.72,1.4),Vector3(1.4,7.,1.4),.04,INK,5)
		b.rod(Vector3(1.4,7.05,1.3),Vector3(1.62,6.95,1.62),.2,INK,8,.26)
		b.rod(Vector3(1.61,6.955,1.6),Vector3(1.64,6.94,1.64),.22,IVORY_,8)

func booth2_(o:Dictionary,rng:RandomNumberGenerator):
	# A hut of sheet and planks with a window to the road.
	b.tag.x=0.
	for x in [-1.1,1.1]:for z in [-.95,.95]:b.rod(Vector3(x,-.2,z),Vector3(x,2.35,z),.07,LOG_,6)
	for k in 8:
		var y=.18+k*.27
		box(0,y,-.98,2.2,.24,.05,Color("8a6a48")*rng.randf_range(.8,1.1))
		for e in [-1.,1.]:if k<4 or k>6:box(e*1.12,y,0,.05,.24,1.9,Color("8a6a48")*rng.randf_range(.8,1.1))
		if k<4 or k>6:box(0,y,.98,2.2,.24,.05,Color("8a6a48")*rng.randf_range(.8,1.1))
	box(0,1.2,1.12,2.,.06,.36,Color("a5814f"))
	b.tag.x=5.
	box(0,2.44,.12,2.8,.06,2.7,TIN_*.9,Basis(Vector3.RIGHT,.1))
	for k in 7:box(-1.2+k*.4,2.49,.12,.05,.04,2.68,TIN_*.7,Basis(Vector3.RIGHT,.1))
	Sign.panel(b,0,.72,1.02,1.5,.46,Color("8e2f28"))
	Sign.text(b,0,.72,1.04,"DUR",.085,IVORY_)
	box(.6,1.3,1.12,.16,.16,.12,INK)
	b.rod(Vector3(-.5,1.23,1.15),Vector3(-.5,1.36,1.15),.05,Color("b5543f"),7)
	if not o.live:for k in 3:weed(rng.randf_range(-1.6,1.6),.05,1.6,rng,1.2)
	for x in [-.7,.7]:for z in [-.5,.5]:hit(x,z,.75,2.4)

func block3_(o:Dictionary,rng:RandomNumberGenerator):
	# Concrete across half the road: whoever comes has to slow down.
	for k in 2:
		var x=0.
		var z=-.75+k*1.5
		box(x,.22,z,.62,.44,1.4,CONCRETE_*rng.randf_range(.9,1.05))
		box(x,.62,z,.34,.5,1.4,CONCRETE_*rng.randf_range(.9,1.05))
		for e in [-1.,1.]:box(x+e*.175,.68,z,.012,.2,1.36,Color("c2a23f") if o.live else RUST_*1.2)
		hit(x,z-.35,.42,.85)
		hit(x,z+.35,.42,.85)
	b.rod(Vector3(0,.85,-1.2),Vector3(0,1.25,-1.2),.04,INK,5)
	box(0,1.32,-1.2,.2,.2,.06,Color("b03a34"))

func barrier2_(o:Dictionary,_rng):
	# The bar stands up while somebody friendly keeps it.
	box(0,.5,0,.4,1.,.4,INK)
	hit(0,0,.3,1.)
	var up=Basis(Vector3.BACK,1.15 if o.live else -.12)
	for k in 6:b.box(Vector3(0,.95,0)+up*Vector3(.5+k*.8,0,0),Vector3(.8,.12,.1),Color("b03a34") if k%2 else IVORY_,up)
	b.box(Vector3(0,.95,0)+up*Vector3(-.45,0,0),Vector3(.5,.3,.3),CONCRETE_*.8,up)

# --- Living -------------------------------------------------------------------------------

func hearth_(o:Dictionary,rng:RandomNumberGenerator):
	var small:bool=o.get("small",false)
	if not small:
		# Trodden earth, then flat stones.
		for k in 16:
			var a=k*TAU/16.
			var c=a+TAU/16.
			b.tri(Vector3(0,.035,0),Vector3(cos(c)*4.2,.03,sin(c)*3.6),Vector3(cos(a)*4.2,.03,sin(a)*3.6),EARTH_*(1.05+.04*(k%3)))
	b.tag.x=3.
	for k in 11:
		var a=k*TAU/11.
		box(cos(a)*.72,.12,sin(a)*.72,.36,.28,.26,Color("7f7c73")*rng.randf_range(.8,1.1),Basis(Vector3.UP,-a+rng.randf_range(-.2,.2)))
	b.tag.x=0.
	var seats=3 if small else 5
	for k in seats:
		var a=(k+.5)*TAU/seats
		var r=Vector2(1.95,1.55) if small else Vector2(2.65,2.2)
		var c=Vector3(cos(a)*r.x,.24,sin(a)*r.y)
		var d=Vector3(-sin(a),0,cos(a))*(.62 if small else .8)
		b.rod(c-d,c+d,.2,LOG_*rng.randf_range(.85,1.1),8)
		for e in [-1.,1.]:b.rod(c+d*e,c+d*e*1.02,.17,Color("b08a5c"),8)
	b.tag.x=5.
	# A tripod with a pot, left where it is when nobody cooks.
	for k in 3:
		var a=k*TAU/3.+.3
		b.rod(Vector3(cos(a)*.78,0,sin(a)*.78),Vector3(cos(a)*.03,1.62,sin(a)*.03),.028,INK,5)
	b.rod(Vector3(0,1.6,0),Vector3(0,1.05,0),.012,INK,4)
	b.rod(Vector3(0,.72,0),Vector3(0,1.02,0),.24,INK*1.2,10,.27)
	b.rod(Vector3(0,1.,0),Vector3(0,1.03,0),.235,Color("7a5a34") if o.live else INK,10)
	if not o.live:for k in 4:weed(rng.randf_range(-1.,1.),.05,rng.randf_range(-.8,.8),rng,1.1)

func mess_(o:Dictionary,rng:RandomNumberGenerator):
	# A long table under a tarpaulin.
	b.tag.x=0.
	for x in [-2.6,2.6]:for z in [-1.7,1.7]:b.rod(Vector3(x,-.2,z),Vector3(x,2.5 if z<0. else 2.15,z),.065,LOG_,6)
	for e in [-1.,1.]:
		for x in [-1.8,1.8]:
			b.rod(Vector3(x-.2,0,e*.35),Vector3(x+.2,.72,-e*.35),.045,LOG_,5)
		box(0,.44,e*.86,4.3,.06,.32,Color("a07c52")*rng.randf_range(.9,1.05))
		for x in [-1.7,1.7]:box(x,.21,e*.86,.08,.42,.26,LOG_)
	for k in 4:box(0,.76,-.36+k*.24,4.4,.06,.22,Color("ab875b")*rng.randf_range(.88,1.06))
	b.tag.x=5.
	var c=Color(CLOTHS[rng.randi_range(0,5)]).lerp(Color("8a8a78"),.35)
	var gone=-1 if o.live else rng.randi_range(0,5)
	for k in 6:
		if k==gone:continue
		var x=-2.9+k*.966
		var sag=.1*sin(PI*(k+.5)/6.)
		b.quad(Vector3(x,2.12-sag,1.95),Vector3(x+.966,2.12-sag,1.95),Vector3(x+.966,2.56-sag,-1.95),Vector3(x,2.56-sag,-1.95),c*(1. if k%2 else .92))
		b.quad(Vector3(x,1.95,2.),Vector3(x+.966,1.95,2.),Vector3(x+.966,2.12-sag,1.95),Vector3(x,2.12-sag,1.95),c*.8)
	for k in 7:
		var x=-1.8+k*.6
		var z=-.2+.36*(k%2)
		if k%3==0:b.rod(Vector3(x,.79,z),Vector3(x,.93,z),.06,Color(CLOTHS[k%6]),7)
		else:b.rod(Vector3(x,.79,z),Vector3(x,.82,z),.13,IVORY_*.9,9)
	b.rod(Vector3(.9,.79,.05),Vector3(.9,1.02,.05),.14,TIN_*.7,9)
	for x in [-1.7,-.6,.6,1.7]:hit(x,0,.95,.9)
	for x in [-2.6,2.6]:for z in [-1.7,1.7]:hit(x,z,.12,2.4)

func well2_(_o,rng:RandomNumberGenerator):
	b.tag.x=3.
	for r in 3:
		for k in 12:
			var a=(k+.5*(r%2))*TAU/12.
			box(cos(a)*.95,.16+r*.29,sin(a)*.95,.5,.28,.3,Color("8c8575")*rng.randf_range(.82,1.1),Basis(Vector3.UP,-a+PI*.5))
	b.rod(Vector3(0,.5,0),Vector3(0,.62,0),.82,Color("20303a"),12)
	b.tag.x=0.
	for e in [-1.,1.]:b.rod(Vector3(e*1.15,-.2,0),Vector3(e*1.15,2.4,0),.09,LOG_,6)
	b.rod(Vector3(-1.3,1.75,0),Vector3(1.3,1.75,0),.1,LOG_*1.1,8)
	for e in [-1.,1.]:
		for k in 5:box(-1.2+k*.6,2.55,e*.42,.57,.05,1.,Color("8a6a48")*rng.randf_range(.8,1.1),Basis(Vector3.RIGHT,e*.6))
	b.tag.x=5.
	b.rod(Vector3(0,1.75,0),Vector3(0,1.15,0),.014,SACKING,4)
	b.rod(Vector3(0,.88,0),Vector3(0,1.14,0),.12,TIN_*.8,9,.15)
	b.rod(Vector3(1.32,1.75,0),Vector3(1.32,1.4,.12),.025,INK,5)
	b.rod(Vector3(1.5,0,.8),Vector3(1.5,.3,.8),.15,TIN_*.7,9,.19)
	hit(0,0,1.25,1.1)
	return Vector2(1.2,1.2)

# A board with papers on it: names, rules, who is looked for.
func news_(o:Dictionary,rng:RandomNumberGenerator):
	b.tag.x=0.
	for e in [-.85,.85]:b.rod(Vector3(e,-.2,0),Vector3(e,2.,0),.055,LOG_,6)
	for k in 4:box(0,.95+k*.26,0,1.8,.25,.05,Color("8a6a48")*rng.randf_range(.85,1.08))
	b.tag.x=5.
	box(0,2.08,.06,2.1,.05,.5,TIN_*.8,Basis(Vector3.RIGHT,.3))
	for k in 9:
		if not o.live and rng.randf()<.5:continue
		box(-.7+(k%5)*.35+rng.randf_range(-.04,.04),1.62-.34*(k/5)+rng.randf_range(-.05,.05),.035,.2,.26,.01,Color("d9d3bf")*rng.randf_range(.85,1.03),Basis(Vector3.BACK,rng.randf_range(-.15,.15)))
	for e in [-.8,.8]:hit(e,0,.18,2.)

func lantern_(o:Dictionary,_rng):
	b.tag.x=0.
	b.rod(Vector3(0,-.3,0),Vector3(0,3.6,0),.075,LOG_,6,.06)
	b.rod(Vector3(0,3.4,0),Vector3(.75,3.45,0),.035,LOG_*.9,5)
	b.rod(Vector3(0,2.95,0),Vector3(.4,3.42,0),.025,LOG_*.9,4)
	b.tag.x=5.
	b.rod(Vector3(.7,3.42,0),Vector3(.7,3.32,0),.012,INK,4)
	b.rod(Vector3(.7,3.32,0),Vector3(.7,3.22,0),.05,INK,8,.21)
	b.rod(Vector3(.7,3.21,0),Vector3(.7,3.12,0),.07,IVORY_ if o.live else INK,7,.05)
	hit(0,0,.13,3.)

func stall2_(o:Dictionary,rng:RandomNumberGenerator):
	b.tag.x=0.
	box(0,.8,0,2.7,.07,.95,Color("a07c52"))
	for k in 5:box(-1.08+k*.54,.42,.4,.5,.72,.04,Color("8a6a48")*rng.randf_range(.85,1.1))
	for x in [-1.25,1.25]:
		b.rod(Vector3(x,-.1,-.5),Vector3(x,2.4,-.5),.05,LOG_,5)
		b.rod(Vector3(x,-.1,.5),Vector3(x,2.05,.5),.05,LOG_,5)
	b.tag.x=5.
	for k in 8:
		var x=-1.5+k*.375
		if not o.live and k in [2,3,6]:continue
		var c=Color("b5543f") if k%2 else Color("e2d9c2")
		b.quad(Vector3(x,1.98,.95),Vector3(x+.375,1.98,.95),Vector3(x+.375,2.42,-.65),Vector3(x,2.42,-.65),c)
		b.quad(Vector3(x,1.8,.97),Vector3(x+.375,1.8,.97),Vector3(x+.375,1.98,.95),Vector3(x,1.98,.95),c*.85)
	if o.live:
		for k in 14:
			var x=-1.15+.177*k
			var c=Color(CLOTHS[(k*5)%6])
			if k%3==0:b.rod(Vector3(x,.84,-.1+.22*(k%2)),Vector3(x,1.02,-.1+.22*(k%2)),.062,c,8)
			else:box(x,.92,-.12+.24*(k%2),.14,.15,.2,c,Basis(Vector3.UP,k*.7))
		for k in 3:b.rod(Vector3(-.9+k*.9,2.12,-.3),Vector3(-.9+k*.9,1.72,-.3),.05,[Color("8a4a34"),Color("c2b48c"),Color("5c7a48")][k],6,.03)
	box(1.8,.3,-.2,.6,.6,.6,Color("8d6842"))
	b.rod(Vector3(1.8,.6,-.2),Vector3(1.8,.72,-.2),.24,Color("b04a34"),9)
	for x in [-.9,0.,.9]:hit(x,0,.55,1.1)
	hit(1.8,-.2,.4,.8)

func smithy_(o:Dictionary,rng:RandomNumberGenerator):
	# A lean-to over a hearth of brick, an anvil and a bench full of tools.
	b.tag.x=0.
	for x in [-3.2,0.,3.2]:
		b.rod(Vector3(x,-.2,-2.6),Vector3(x,3.3,-2.6),.09,LOG_,6)
		b.rod(Vector3(x,-.2,2.),Vector3(x,2.7,2.),.09,LOG_,6)
	for k in 8:box(0,.2+k*.36,-2.7,6.5,.33,.05,Color("7d6042")*rng.randf_range(.8,1.1))
	b.tag.x=5.
	for k in 7:
		if not o.live and k in [1,5]:continue
		box(-3.05+k*1.02,3.12,-.3,1.04,.05,5.2,[TIN_,TIN_*.85,Color("8a6248")][rng.randi_range(0,2)],Basis(Vector3.RIGHT,.13))
		for j in 3:box(-3.35+k*1.02+j*.34,3.17,-.3,.05,.04,5.18,TIN_*.7,Basis(Vector3.RIGHT,.13))
	# The fire
	b.tag.x=1.
	box(-2.,.5,-1.7,1.6,1.,1.3,Color("8a5240"))
	b.tag.x=5.
	box(-2.,1.02,-1.6,1.1,.06,.8,INK)
	for k in 5:box(-2.3+k*.15,1.07,-1.6+.1*(k%3),.12,.1,.12,Color("e0702c") if o.live and k%2 else INK)
	b.rod(Vector3(-2.,2.2,-1.9),Vector3(-2.,4.2,-1.9),.2,TIN_*.6,8)
	box(-2.,1.95,-1.75,1.5,.5,1.1,TIN_*.6)
	# The anvil on its block
	b.tag.x=0.
	b.rod(Vector3(-.2,0,-.3),Vector3(-.2,.55,-.3),.28,LOG_,9)
	b.tag.x=5.
	box(-.2,.72,-.3,.62,.16,.22,INK*1.3)
	box(-.2,.6,-.3,.3,.14,.18,INK*1.2)
	b.rod(Vector3(.1,.72,-.3),Vector3(.42,.76,-.3),.09,INK*1.3,7,.02)
	# The bench
	b.tag.x=0.
	box(1.9,.84,-2.1,2.4,.08,.8,Color("9a7850"))
	for x in [.8,3.]:box(x,.42,-2.1,.12,.84,.7,LOG_)
	b.tag.x=5.
	box(2.6,1.,-1.95,.2,.26,.3,Color("4b6a78"))
	for k in 7:
		b.rod(Vector3(.9+k*.32,1.55,-2.64),Vector3(.9+k*.32,2.05,-2.64),.025,LOG_*1.2,4)
		box(.9+k*.32,2.07,-2.62,.16,.09,.06,TIN_*.7)
	for k in 3:b.rod(Vector3(2.6,.1+k*.22,.9),Vector3(2.6,.3+k*.22,.9),.36,INK,10)
	box(1.2,.22,.8,.7,.44,.5,Color("6e7a55"))
	for k in 4:b.rod(Vector3(.9+k*.14,.3,.8),Vector3(1.+k*.16,1.1,.7),.02,RUST_,4)
	for q in [[-2.5,-1.7,.75],[-1.6,-1.7,.75],[1.3,-2.1,.5],[2.4,-2.1,.5],[2.6,.9,.42],[1.2,.8,.4],[-.2,-.3,.3]]:hit(q[0],q[1],q[2],1.1)
	for x in [-3.2,0.,3.2]:
		hit(x,2.,.13,2.7)
		hit(x,-2.65,.5,3.)
	for x in [-1.6,1.6]:hit(x,-2.75,.4,3.)

# One room of planks and sheet with a stove pipe.
func shack_(o:Dictionary,rng:RandomNumberGenerator):
	b.tag.x=0.
	var w=4.4
	var d=3.6
	for k in 8:
		var y=.16+k*.3
		box(0,y,-d*.5,w,.28,.06,Color("7d6042")*rng.randf_range(.78,1.1))
		for e in [-1.,1.]:box(e*w*.5,y,0,.06,.28,d,Color("7d6042")*rng.randf_range(.78,1.1))
		for q in [[-1.5,1.4],[1.35,1.7]]:box(q[0],y,d*.5,q[1],.28,.06,Color("7d6042")*rng.randf_range(.78,1.1))
	for x in [-w*.5,w*.5]:for z in [-d*.5,d*.5]:b.rod(Vector3(x,-.2,z),Vector3(x,2.55,z),.08,LOG_,6)
	# A blanket for a door, a window with a cross
	b.tag.x=5.
	b.quad(Vector3(-.78,.08,d*.5-.02),Vector3(.48,.08,d*.5-.02),Vector3(.48,2.2,d*.5-.02),Vector3(-.78,2.2,d*.5-.02),Color(CLOTHS[rng.randi_range(0,5)])*.7 if o.live else INK)
	box(1.4,1.45,d*.5+.04,.8,.7,.03,GLASS_)
	box(1.4,1.45,d*.5+.06,.05,.74,.02,IVORY_*.8)
	box(1.4,1.45,d*.5+.06,.84,.05,.02,IVORY_*.8)
	for k in 5:
		box(-2.05+k*1.02,2.62,.1,1.05,.05,d+.9,[TIN_,TIN_*.86,Color("8a6248"),Color("66757b")][rng.randi_range(0,3)],Basis(Vector3.RIGHT,.13))
		for j in 3:box(-2.35+k*1.02+j*.34,2.67,.1,.05,.04,d+.88,TIN_*.72,Basis(Vector3.RIGHT,.13))
	for k in 3:b.rod(Vector3(-1.4+k*1.3,2.75-.02*k,.4),Vector3(-1.4+k*1.3,2.93-.02*k,.4),.3,INK,9)
	b.rod(Vector3(1.6,2.3,-1.),Vector3(1.6,3.9,-1.),.08,INK*1.4,7)
	b.rod(Vector3(1.6,3.9,-1.),Vector3(1.6,3.97,-1.),.15,INK*1.4,7)
	# What somebody keeps by his door
	box(-1.9,.2,d*.5+.5,.6,.4,.4,Color("8d6842"))
	for k in 3:
		b.rod(Vector3(-2.05+k*.17,.42,d*.5+.5),Vector3(-2.05+k*.17,.62,d*.5+.5),.07,Color("a5643f"),7,.09)
		if o.live:box(-2.05+k*.17,.72,d*.5+.5,.16,.18,.16,PLANT*(.9+.1*k))
	b.rod(Vector3(2.,0,d*.5+.45),Vector3(2.,.75,d*.5+.45),.27,Color("3f6480"),10)
	if not o.live:for k in 4:weed(rng.randf_range(-2.,2.),.05,d*.5+rng.randf_range(.4,1.2),rng,1.4)
	for x in [-1.5,-.5,.5,1.5]:for z in [-1.1,0.,1.1]:hit(x,z,.72,2.6)
	return Vector2(2.3,1.9)

# --- Gardens ------------------------------------------------------------------------------

func plot_(o:Dictionary,rng:RandomNumberGenerator):
	b.tag.x=0.
	for e in [-1.,1.]:
		box(0,.1,e*1.75,6.5,.22,.08,Color("8a6a48")*rng.randf_range(.85,1.05))
		box(e*3.25,.1,0,.08,.22,3.5,Color("8a6a48")*rng.randf_range(.85,1.05))
	b.tag.x=5.
	patch(-3.2,-1.7,3.2,1.7,EARTH_,.06)
	for r in 4:box(0,.12,-1.27+r*.85,6.3,.16,.42,EARTH_*(1.12 if r%2 else 1.2))
	if not o.live:
		for k in 12:weed(rng.randf_range(-3.,3.),.1,rng.randf_range(-1.5,1.5),rng,rng.randf_range(1.,1.9))
		return
	for r in 4:
		var z=-1.27+r*.85
		for k in 9:
			var x=-2.9+k*.72+rng.randf_range(-.05,.05)
			b.tag.x=1.
			match int(o.crop):
				0:
					# Cabbages: a head between open leaves
					b.rod(Vector3(x,.18,z),Vector3(x,.4,z),.12,Color("8fae6a"),6,.16)
					for a in 5:box(x+cos(a*1.257)*.17,.26,z+sin(a*1.257)*.17,.24,.03,.18,Color("6d9152")*rng.randf_range(.9,1.1),Basis(Vector3.UP,-a*1.257)*Basis(Vector3.BACK,.5))
				1:
					# Maize
					b.rod(Vector3(x,.1,z),Vector3(x,1.55,z),.022,Color("7f9a4a"),4)
					for a in 4:box(x+cos(a*2.4)*.2,.5+a*.28,z+sin(a*2.4)*.2,.44,.02,.07,Color("6f9444"),Basis(Vector3.UP,-a*2.4)*Basis(Vector3.BACK,.55))
					if k%2:b.rod(Vector3(x+.05,.85,z),Vector3(x+.1,1.1,z),.045,Color("d9b04a"),5)
				2:
					# Beans up their poles
					b.rod(Vector3(x,.1,z),Vector3(x+(.2 if r%2 else -.2)*.2,1.7,z+(.4 if r%2==0 else -.4)),.018,LOG_*1.2,4)
					for a in 5:box(x+rng.randf_range(-.09,.09),.35+a*.27,z+(.4 if r%2==0 else -.4)*(.35+a*.27)/1.7,.24,.2,.22,Color("5f8a3e")*rng.randf_range(.85,1.12),Basis(Vector3.UP,a*1.1))
				3:
					# Potatoes
					for a in 3:box(x+rng.randf_range(-.12,.12),.28+a*.06,z+rng.randf_range(-.1,.1),.3,.16,.28,Color("55793c")*rng.randf_range(.85,1.12),Basis(Vector3.UP,a*1.3+k))
				_:
					# Tomatoes on sticks
					b.rod(Vector3(x,.1,z),Vector3(x,1.05,z),.018,LOG_*1.2,4)
					for a in 3:box(x,.35+a*.25,z,.34-.05*a,.22,.32-.05*a,Color("4f7a3a")*rng.randf_range(.88,1.1),Basis(Vector3.UP,a*.9+k))
					b.tag.x=5.
					for a in 2:box(x+.15,.4+a*.26,z+.14,.09,.09,.09,Color("c2452f"))
	b.tag.x=5.

func tunnel_(o:Dictionary,rng:RandomNumberGenerator):
	# Hoops with plastic over them, warm and wet inside.
	var n=7
	for k in n:
		var x=-3.2+k*6.4/(n-1)
		for j in 6:
			var a=PI*j/6.
			var c=PI*(j+1)/6.
			b.rod(Vector3(x,sin(a)*1.75,cos(a)*1.8),Vector3(x,sin(c)*1.75,cos(c)*1.8),.025,IVORY_*.9,4,-1.,false)
			if k==n-1 or not o.live and rng.randf()<.4:continue
			var e=x+6.4/(n-1)
			b.quad(Vector3(x,sin(a)*1.77,cos(a)*1.82),Vector3(e,sin(a)*1.77,cos(a)*1.82),Vector3(e,sin(c)*1.77,cos(c)*1.82),Vector3(x,sin(c)*1.77,cos(c)*1.82),Color("c3d0c6").lerp(Color("7f9c74"),.15+.4*rng.randf()))
	for k in 3:box(-3.22,.5+k*.4,0,.03,.4,2.9-k*.7,Color("a9bfae"))
	for x in [-2.4,-.8,.8,2.4]:for z in [-.9,.9]:hit(x,z,.95,1.8)

func tank2_(o:Dictionary,rng:RandomNumberGenerator):
	# A tank from a lorry on a stand of sleepers.
	b.tag.x=0.
	for e in [-.45,.45]:for k in 2:box(e,.15+k*.28,0,.24,.26,1.3,LOG_*rng.randf_range(.8,1.05))
	b.tag.x=5.
	box(0,1.2,0,1.15,1.,1.05,Color("d5dcd8"))
	for k in 4:
		box(-.48+k*.32,1.2,.55,.035,1.04,.03,STEEL_)
		box(-.48+k*.32,1.2,-.55,.035,1.04,.03,STEEL_)
	for y in [.75,1.2,1.68]:
		box(0,y,.56,1.2,.035,.03,STEEL_)
		for e in [-1.,1.]:box(e*.6,y,0,.03,.035,1.12,STEEL_)
	b.rod(Vector3(0,1.7,0),Vector3(0,1.78,0),.16,INK,9)
	b.rod(Vector3(.2,.72,.56),Vector3(.2,.62,.72),.04,Color("3f6480"),6)
	b.rod(Vector3(.2,0,.85),Vector3(.2,.32,.85),.16,TIN_*.75,9,.2)
	if not o.live:weed(.9,.05,.6,rng,1.5)
	hit(0,0,.78,1.8)
	return Vector2(.8,.7)

# --- Things in the yard -------------------------------------------------------------------

func woodpile_(_o,rng:RandomNumberGenerator):
	b.tag.x=0.
	for r in 4:
		for k in 7-r%2:
			var z=-.93+k*.31+(r%2)*.155
			b.rod(Vector3(-.95+rng.randf_range(-.06,.06),.16+r*.27,z),Vector3(.95,.16+r*.27,z),.15,LOG_*rng.randf_range(.8,1.15),6)
			b.rod(Vector3(.95,.16+r*.27,z),Vector3(.965,.16+r*.27,z),.13,Color("c19a68"),6)
	for z in [-1.15,1.15]:b.rod(Vector3(.4,-.1,z),Vector3(.4,1.3,z),.05,LOG_,5)
	b.rod(Vector3(2.2,0,.5),Vector3(2.2,.5,.5),.3,LOG_*1.1,9)
	b.rod(Vector3(2.2,.5,.5),Vector3(2.2,.52,.5),.26,Color("c19a68"),9)
	b.rod(Vector3(2.1,.5,.5),Vector3(1.75,1.05,.6),.025,Color("b08a5c"),5)
	for k in 6:box(2.+rng.randf_range(-.7,.9),.07,.9+rng.randf_range(-.6,.7),.4,.12,.13,Color("b08a5c")*rng.randf_range(.8,1.05),Basis(Vector3.UP,rng.randf()*3.))
	b.tag.x=5.
	box(2.13,.6,.49,.22,.12,.05,TIN_*.7)
	for z in [-.7,0.,.7]:for x in [-.5,.5]:hit(x,z,.6,1.2)
	hit(2.2,.5,.34,.6)

func washing_(o:Dictionary,rng:RandomNumberGenerator):
	b.tag.x=0.
	for e in [-2.6,2.6]:
		b.rod(Vector3(e,-.2,0),Vector3(e,2.1,0),.055,LOG_,6)
		b.rod(Vector3(e,2.05,-.4),Vector3(e,2.05,.4),.035,LOG_,5)
		hit(e,0,.13,2.)
	b.tag.x=5.
	for z in [-.35,.35]:b.rod(Vector3(-2.6,2.05,z),Vector3(2.6,1.98,z),.01,SACKING,3)
	if not o.live:return
	for k in 9:
		var x=-2.2+(k%5)*1.+rng.randf_range(-.1,.1)
		var z=-.35 if k<5 else .35
		var c=Color(CLOTHS[rng.randi_range(0,5)]).lerp(IVORY_,.3)
		var h=rng.randf_range(.5,1.05)
		var w=rng.randf_range(.4,.75)
		b.quad(Vector3(x-w*.5,2.-h,z+.06),Vector3(x+w*.5,2.-h,z+.03),Vector3(x+w*.5,2.,z),Vector3(x-w*.5,2.,z),c)
		b.quad(Vector3(x+w*.5,2.-h,z+.03),Vector3(x-w*.5,2.-h,z+.06),Vector3(x-w*.5,2.,z),Vector3(x+w*.5,2.,z),c*.75)

func coop2_(o:Dictionary,rng:RandomNumberGenerator):
	b.tag.x=0.
	for k in 4:
		box(-1.3,.75+k*.24,-.6,1.5,.23,.05,Color("8a6a48")*rng.randf_range(.85,1.1))
		box(-1.3,.75+k*.24,.6,1.5,.23,.05,Color("8a6a48")*rng.randf_range(.85,1.1))
		for e in [-2.05,-.55]:box(e,.75+k*.24,0,.05,.23,1.2,Color("8a6a48")*rng.randf_range(.85,1.1))
	for x in [-2.,-.6]:for z in [-.55,.55]:b.rod(Vector3(x,0,z),Vector3(x,.7,z),.05,LOG_,5)
	b.tag.x=5.
	for e in [-1.,1.]:box(-1.3,1.78,e*.36,1.8,.05,.95,TIN_*.85,Basis(Vector3.RIGHT,e*.45))
	box(-1.,.9,.63,.34,.4,.02,INK)
	box(-1.,.4,.95,.3,.04,.9,Color("a07c52"),Basis(Vector3.RIGHT,.85))
	# The run
	for k in 5:for z in [-1.4,1.4]:b.rod(Vector3(-.5+k*.7,0,z),Vector3(-.5+k*.7,1.05,z),.03,LOG_*1.1,5)
	for y in [.35,.7,1.02]:
		for z in [-1.4,1.4]:b.rod(Vector3(-.5,y,z),Vector3(2.3,y,z),.012,STEEL_,3)
		b.rod(Vector3(2.3,y,-1.4),Vector3(2.3,y,1.4),.012,STEEL_,3)
	if o.live:
		for k in 4:
			var x=rng.randf_range(.1,1.9)
			var z=rng.randf_range(-1.,1.)
			var turn=Basis(Vector3.UP,rng.randf()*TAU)
			var c=[Color("d8d0c0"),Color("8a4f2f"),Color("3a3431")][k%3]
			b.box(Vector3(x,.2,z),Vector3(.26,.18,.16),c,turn)
			b.box(Vector3(x,.31,z)+turn*Vector3(.12,0,0),Vector3(.09,.14,.08),c,turn)
			b.box(Vector3(x,.4,z)+turn*Vector3(.12,0,0),Vector3(.08,.05,.03),Color("b03a34"),turn)
			b.box(Vector3(x,.28,z)+turn*Vector3(-.15,0,0),Vector3(.1,.14,.06),c*.8,turn)
	hit(-1.3,0,.9,1.8)
	for x in [.2,1.2,2.2]:for z in [-1.4,1.4]:hit(x,z,.5,1.)
	hit(2.3,0,.6,1.)

func swing2_(_o,rng:RandomNumberGenerator):
	# Somebody hung a tyre from a beam.
	b.tag.x=0.
	for x in [-1.3,1.3]:for e in [-1.,1.]:b.rod(Vector3(x,-.1,e*.9),Vector3(x,2.7,0),.07,LOG_,6)
	b.rod(Vector3(-1.5,2.7,0),Vector3(1.5,2.7,0),.08,LOG_*1.1,6)
	b.tag.x=5.
	b.rod(Vector3(0,2.65,0),Vector3(0,1.05,.1),.018,SACKING,4)
	for k in 10:
		var a=k*TAU/10.
		var c=a+TAU/10.
		b.rod(Vector3(cos(a)*.3,.72+sin(a)*.3,.1),Vector3(cos(c)*.3,.72+sin(c)*.3,.1),.1,INK,6,-1.,false)
	for x in [-1.3,1.3]:hit(x,0,.5,2.)
	patch(-.5,-.5,.5,.6,EARTH_*1.1,.045)

func solar2_(o:Dictionary,rng:RandomNumberGenerator):
	for k in 3:
		var x=-2.1+k*2.1
		b.tag.x=0.
		for e in [-.8,.8]:b.rod(Vector3(x+e,-.1,-.55),Vector3(x+e,1.3,-.5),.045,LOG_,5)
		b.tag.x=5.
		var tilt=Basis(Vector3.RIGHT,.55)
		var c=Color("24384f") if o.live or rng.randf()<.5 else Color("4a4f52")
		box(x,.92,.05,1.94,.05,1.3,STEEL_*1.1,tilt)
		box(x,.955,.065,1.86,.03,1.22,c,tilt)
		for j in 4:b.box(Vector3(x,.92,.05)+tilt*Vector3(-.7+j*.47,.055,0),Vector3(.02,.01,1.2),STEEL_,tilt)
		b.box(Vector3(x,.92,.05)+tilt*Vector3(0,.055,0),Vector3(1.84,.01,.02),STEEL_,tilt)
		hit(x-.45,0,.55,1.2)
		hit(x+.45,0,.55,1.2)
	box(3.6,.4,-.2,.5,.8,.4,Color("6f7f86"))
	hit(3.6,-.2,.35,.8)

func mast2_(_o,_rng):
	for k in 3:
		var a=Vector3(cos(k*TAU/3.),0,sin(k*TAU/3.))
		b.rod(a*.55,a*.16+Vector3(0,12.,0),.06,STEEL_,4)
		b.rod(a*5.,Vector3(0,9.,0),.016,STEEL_,3)
		hit(a.x*5.,a.z*5.,.15,.8)
	for k in 8:
		var y=.8+k*1.4
		var r=lerpf(.55,.16,y/12.)
		for j in 3:b.rod(Vector3(cos(j*TAU/3.)*r,y,sin(j*TAU/3.)*r),Vector3(cos((j+1)*TAU/3.)*r,y+.7,sin((j+1)*TAU/3.)*r),.025,STEEL_,3)
	for k in 4:b.rod(Vector3(-.8+k*.12,10.2+k*.4,0),Vector3(.8-k*.12,10.2+k*.4,0),.022,IVORY_,4)
	hit(0,0,.7,9.)

func mound_(o:Dictionary,rng:RandomNumberGenerator):
	# Earth, stones around it and a board; flowers while somebody comes.
	b.tag.x=5.
	b.rod(Vector3(0,.0,-.75),Vector3(0,.0,.75),.42,EARTH_*(1.15 if o.old==0 else .95),8)
	for k in 9:
		var a=k*TAU/9.
		box(cos(a)*.52,.06,sin(a)*.95,.18,.14,.16,Color("7f7c73")*rng.randf_range(.8,1.1),Basis(Vector3.UP,a))
	b.tag.x=0.
	box(0,.5,-.95,.46,.72,.07,Color("8a6a48")*rng.randf_range(.8,1.05),Basis(Vector3.BACK,rng.randf_range(-.08,.08)))
	b.tag.x=5.
	if o.old==0:for k in 3:box(-.12+k*.12,.45,.2,.1,.1,.1,[Color("c2452f"),Color("e0c04a"),IVORY_][k])

func debris_(_o,rng:RandomNumberGenerator):
	# Burnt beams, a cot, what people drop when they run.
	b.tag.x=0.
	for k in 5:b.rod(Vector3(rng.randf_range(-1.4,1.4),.1,rng.randf_range(-1.,1.)),Vector3(rng.randf_range(-1.4,1.4),.35,rng.randf_range(-1.,1.)),.08,INK*rng.randf_range(.9,1.5),5)
	b.tag.x=5.
	patch(-1.5,-1.2,1.5,1.2,Color("2f2b28"),.045)
	box(.6,.16,.5,.62,.1,1.7,Color("6f7a70"),Basis(Vector3.UP,rng.randf()*2.))
	for k in 4:box(rng.randf_range(-1.6,1.6),.13,rng.randf_range(-1.3,1.3),.36,.26,.24,Color(CLOTHS[rng.randi_range(0,5)])*.8,Basis(Vector3.UP,rng.randf()*3.))
	for k in 3:weed(rng.randf_range(-1.6,1.6),.05,rng.randf_range(-1.3,1.3),rng,1.3)

func skiff_(_o,rng:RandomNumberGenerator):
	# A rowing boat pulled up on the beach, its bow to the water.
	var c=Color(["3f6f8f","b5543f","5c7a48"][rng.randi_range(0,2)])
	b.tag.x=0.
	var rib=[[-1.7,.5],[-.8,.72],[.3,.74],[1.3,.5],[2.1,.04]]
	for k in 4:
		var u=rib[k]
		var v=rib[k+1]
		for e in [-1.,1.]:
			var q=[Vector3(u[0],.12,e*u[1]*.55),Vector3(v[0],.12+.1*(k/3),e*v[1]*.55),Vector3(v[0],.62+.12*(k/3),e*v[1]),Vector3(u[0],.6,e*u[1])]
			b.quad(q[0],q[1],q[2],q[3],c)
			b.quad(q[3],q[2],q[1],q[0],c*.7)
			b.rod(q[3],q[2],.035,IVORY_*.85,4)
		b.quad(Vector3(u[0],.13,u[1]*.55),Vector3(v[0],.13,v[1]*.55),Vector3(v[0],.13,-v[1]*.55),Vector3(u[0],.13,-u[1]*.55),Color("8a6a48"))
	box(-1.7,.36,0,.05,.5,.95,c*.9)
	for x in [-1.,.4]:box(x,.45,0,.28,.05,1.35,Color("a07c52"))
	b.rod(Vector3(-1.2,.55,.3),Vector3(1.2,.6,.45),.03,Color("a07c52"),5)
	for x in [-1.,0.,1.]:hit(x,0,.7,.7)

func nets2_(_o,rng:RandomNumberGenerator):
	# Nets drying over a rail, baskets, floats.
	b.tag.x=0.
	for x in [-1.8,0.,1.8]:b.rod(Vector3(x,-.2,0),Vector3(x,1.5,0),.055,LOG_,5)
	b.rod(Vector3(-2.,1.45,0),Vector3(2.,1.45,0),.045,LOG_*1.1,5)
	b.tag.x=5.
	for k in 11:
		var x=-1.8+k*.36
		b.rod(Vector3(x,1.47,0),Vector3(x+rng.randf_range(-.1,.1),.35,.35),.014,Color("6f8a7a"),3,-1.,false)
		b.rod(Vector3(x,1.47,0),Vector3(x+rng.randf_range(-.1,.1),.45,-.3),.014,Color("6f8a7a"),3,-1.,false)
	for k in 4:b.rod(Vector3(-1.8,1.25-k*.24,.07+k*.075),Vector3(1.8,1.25-k*.24,.07+k*.075),.014,Color("6f8a7a"),3,-1.,false)
	for k in 5:box(-1.5+k*.7,.42,.38,.14,.12,.12,Color("c98f2e"))
	b.rod(Vector3(2.5,0,.4),Vector3(2.5,.4,.4),.24,Color("a5814f"),9,.3)
	b.rod(Vector3(2.5,.38,.4),Vector3(2.5,.44,.4),.26,Color("8fa3ab"),9)
	for x in [-1.5,-.5,.5,1.5]:hit(x,0,.4,1.4)
	hit(2.5,.4,.3,.5)
