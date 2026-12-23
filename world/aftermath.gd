extends "res://world/plot.gd"
# Local +X is forward. Keep all geometry in the owning chunk's static batch.
const Identity=preload("res://world/identity.gd")
const Parcels=preload("res://world/parcels.gd")
const IVORY=Color("eee7d6")
const INK=Color("262a31")
const GLASS=Color("385563")
const RED=Color("bb4438")
const GOLD=Color("edae3e")
const WOOD=Color("a27148")
const BLUE=Color("387fa6")
const MOSS=Color("687549")

func bag(x,z,color,y=0.):
	var from=b.verts.size()
	box(x,y+.27,z,.68,.54,.39,color)
	box(x,y+.55,z,.27,.11,.09,INK)
	box(x,y+.23,z,.41,.29,.46,color.lightened(.14))
	box(x,y+.32,z,.41,.04,.47,IVORY)
	for s in [-.21,.21]:box(x+s,y+.27,z,.055,.55,.41,INK)
	if y==0.:loose(from,"bag",x,z,[[x,z,.29]],.55)
	else:hit(x,z,.29)

func car(x,z,paint,kind="",angle=0.):
	var van=kind in ["bus","med"]
	var a=2.85 if van else 2.15
	var k=b.verts.size()
	box(0,.61,0,2*a,.66,1.8,paint)
	box(0,.32,0,2*a+.05,.14,1.83,INK)
	box(-.26,1.23,0,2*a-1.05,.63,1.64,GLASS)
	box(a,.63,0,.08,.31,.91,INK)
	box(a+.047,.63,0,.03,.055,.88,IVORY*.6)
	box(-a,.61,0,.05,.15,.53,IVORY)
	for side in [-1,1]:
		box(a-1.,1.14,side*.98,.18,.16,.23,INK)
		box(.16,.88,side*.91,.25,.06,.045,INK)
		box(-1.,.88,side*.91,.25,.06,.045,INK)
	box(-.26,1.57,0,2*a-.99,.11,1.69,paint)
	for s in [-1.,1.]:
		for end in [-1.,1.]:
			var c=Vector3(end*(a-.72),.33,s*.86)
			b.rod(c,c+Vector3(0,0,s*.13),.35,INK)
			b.rod(c+Vector3(0,0,s*.13),c+Vector3(0,0,s*.15),.17,IVORY*.65)
		box(a,.71,s*.62,.07,.19,.4,IVORY)
		box(-a,.71,s*.62,.07,.19,.4,RED)
		box(-.32,1.25,s*.83,.12,.6,.07,paint)
	if van:
		box(-.25,1.5,0,5.18,1.14,1.85,paint)
		box(-.25,1.64,0,5.22,.68,1.87,GLASS)
		box(-.25,2.13,0,5.26,.19,1.9,paint)
		var stripe=RED if kind=="med" else GOLD
		box(0,1.,0,5.71,.22,1.89,stripe)
		box(a+.015,.45,0,.08,.14,1.77,INK)
		box(a+.065,.44,0,.04,.12,.47,IVORY)
		box(2.43,1.23,0,.83,.16,1.78,paint)
		for side in [-1,1]:
			box(2.42,1.62,side*.99,.13,.33,.15,INK)
			box(2.23,1.91,side*.98,.48,.055,.055,INK)
			box(2.38,2.14,side*.68,.08,.12,.24,GOLD)
			box(-2.88,.78,side*.75,.09,.48,.2,RED)
			box(2.38,1.43,side*.41,.06,.046,.65,INK,Basis(Vector3.RIGHT,.18))
			box(.96,2.24,side*.56,1.75,.055,.05,paint*.73)
		for i in 5:box(i-2.43,1.61,0,.1,.76,1.9,paint)
		if kind=="med":
			box(1.74,2.3,0,.3,.16,1.53,BLUE)
			box(-.45,2.24,0,1.4,.04,.4,RED)
			box(-.45,2.24,0,.4,.04,1.4,RED)
		else:
			box(-1.,2.24,0,1.55,.09,1.2,IVORY*.68)
			for j in 7:box(-1.54+.18*j,2.3,0,.07,.045,.84,INK)
			box(.8,2.24,0,.92,.08,.77,IVORY*.8)
	if kind in ["open","bus"]:
		var turn=Basis(Vector3.UP,.93)
		var door=1.44 if van else .38
		box(door,.72,1.29,1.1,.75,.09,paint,turn)
		box(door,1.36,1.29,1.1,.55,.07,GLASS,turn)
		hit(x+door*cos(angle)-1.4*sin(angle),z+door*sin(angle)+1.4*cos(angle),.32)
	if kind=="boot":
		box(-1.96,.95,0,.44,.04,1.42,INK)
		box(-2.21,1.43,0,1.05,.1,1.57,paint,Basis(Vector3.BACK,-.87))
		for side in [-1,1]:
			b.rod(Vector3(-2.08,.99,side*.67),Vector3(-2.5,1.78,side*.67),.036,INK,5)
		box(-2.03,1.07,.25,.48,.3,.51,WOOD)
	if kind=="bride":
		for s in [-1,1]:box(1.6,.98,s*.41,1.19,.07,.12,RED,Basis(Vector3.UP,s*.64))
		for s in [-1,1]:box(-.35,1.64,s*.46,2.88,.06,.14,RED)
		for i in 7:box(1.7+cos(i)*.23,1.08,sin(i)*.28,.26,.26,.25,RED if i%2 else IVORY)
	b.place(k,Vector3.ZERO,Basis(Vector3.UP,-angle),Vector3(x,0,z))
	chunk.places.append(["car",p+Vector2(x,z).rotated(yaw),flank(p+Vector2(x,z).rotated(yaw),yaw+angle,Vector2(a,.95))])
	for i in 5:
		var t=(a-.78)*(i-2)*.5
		hit(x+cos(angle)*t,z+sin(angle)*t,.91)

func tent(x,z,color,fallen=false):
	var at=p+Vector2(x,z).rotated(yaw)
	chunk.places.append(["tent",at,[Vector3(at.x,at.y,1.2)]])
	for dx in [-1.6,1.6]:
		var h=.42 if fallen and dx>0 else 2.28
		for dz in [-1.15,1.15]:
			box(x+dx,h*.5,z+dz,.09,h,.09,INK)
			hit(x+dx,z+dz,.15)
	for side in [-1,1]:
		for i in 8:
			var u=x-1.8+i*.45
			var y=2.34-(i*.245 if fallen else 0.)
			var drop=.245 if fallen else 0.
			var a=Vector3(u,y,z+side*1.38)
			var c=Vector3(u+.45,y-drop,z+side*1.38)
			var d=Vector3(u,y+.65,z)
			var e=Vector3(u+.45,y+.65-drop,z)
			var col=color if i%2 else color.lerp(IVORY,.54)
			if side>0:b.quad(a,c,e,d,col)
			else:b.quad(d,e,c,a,col)
			box(u+.22,y-.19,z+side*1.38,.46,.2,.05,col)
	if fallen:hit(x+1.3,z,.7)

func chair(x,z,color):
	var from=b.verts.size()
	box(x,.26,z,.55,.54,.075,color)
	box(x+.28,.09,z,.08,.14,.68,color)
	for s in [-.25,.25]:box(x-.28,.06,z+s,.62,.07,.07,INK)
	loose(from,"bag",x,z,[[x,z,.28]],.5)

func yard(kind):
	b.tag.y=.58
	match kind:
		"school":
			box(0,-.14,0,11.9,.35,11.9,Color("64635d"))
			for i in 3:
				var z=-3.8+i*3.42
				box(0,.042,z-1.41,8.,.02,.08,IVORY)
				car(-.4,z,IVORY,"bus")
				bag(2.8-i*.46,z+1.48,[RED,GOLD,BLUE][i])
		"health":
			for i in 2:
				tent(-3.6,3.2-i*6.,IVORY)
				car(1.75,3.4-i*6.3,IVORY,"med",.25-i*.58)
				var x=-1.6+i*2.4
				box(x,.74,0,1.98,.15,.75,IVORY)
				box(x-.68,.88,0,.51,.14,.68,BLUE)
				for dx in [-.78,.78]:
					box(x+dx,.36,0,.1,.72,.68,INK)
					hit(x+dx,0,.38)
		"market":
			for i in 3:
				var x=-3.9+i*3.9
				tent(x,-1.6,[RED,BLUE,GOLD][i],i==1)
				box(x,.48,-1.6,2.8,.96,.88,WOOD,Basis(Vector3.RIGHT,1.57 if i==1 else 0.))
				for dx in [-1,0,1]:hit(x+dx,-1.6,.5)
			for i in 9:
				var x=sin(i*7.2)*3.9
				var z=.26+i*.52
				var from=b.verts.size()
				box(x,.22,z,.86,.44,.65,WOOD,Basis(Vector3.UP,i))
				box(x,.46,z,.65,.09,.49,[RED,MOSS,GOLD][i%3],Basis(Vector3.UP,i))
				loose(from,"crate",x,z,[[x,z,.4]],.5)
		"wedding":
			car(0,4.38,IVORY,"bride")
			for i in 7:
				var x=cos(i*TAU/7.)*3.94
				var z=sin(i*TAU/7.)*3.36-1.38
				var from=b.verts.size()
				# Some were knocked over when everybody ran.
				if i in [1,4]:
					b.rod(Vector3(x-.4,.8,z),Vector3(x+.4,.86,z),.86,IVORY*.9,12,.84)
					for j in 5:box(x+.7+.3*sin(j*2.),.03,z+cos(j*2.6)*.8,.25,.04,.25,IVORY*.69,Basis(Vector3.UP,j))
				else:
					b.rod(Vector3(x,0,z),Vector3(x,.8,z),.86,IVORY,12)
					box(x,.94,z,.35,.29,.35,RED)
					for j in 4:box(x+cos(j*PI*.5)*.56,.83,z+sin(j*PI*.5)*.56,.25,.05,.25,IVORY*.69)
				loose(from,"seat",x,z,[[x,z,.8]],.9)
				chair(x+1.14,z+.43,IVORY)
				chair(x-.64,z-.97,IVORY)
		"picnic":
			car(2.1,3.,BLUE,"boot")
			box(-1,.04,-1,3.6,.07,2.65,RED)
			for i in 5:box(i*.74-2.5,.083,-1,.15,.02,2.65,IVORY)
			chair(1.45,-1.,GOLD)
			chair(-2.,1.,BLUE)
			var from=b.verts.size()
			box(-3.8,.42,-1.,.82,.84,.59,INK)
			box(-3.8,.86,-1.,.75,.05,.5,IVORY*.54)
			loose(from,"crate",-3.8,-1.,[[-3.8,-1.,.4]],.9)
		"train":train()
		"camp":
			for i in 2:
				car(2.,-3.63+i*3.47,IVORY,"bus")
				tent(-3.28,-3.52+i*3.73,MOSS,i==1)
				var x=-3.+i*6
				# Plastic barriers, empty: they slide.
				for k in 2:
					var from=b.verts.size()
					var at=x-.9+k*1.8
					box(at,.58,4.63,1.78,1.16,.58,IVORY)
					for j in 2:box(at-.44+j*.88,.86,4.63,.34,.38,.62,RED)
					loose(from,"barrier",at,4.63,[[at-.6,4.63,.32],[at,4.63,.32],[at+.6,4.63,.32]],1.16)
			box(-2.,.51,2.69,1.55,1.02,.82,GOLD)
			box(-2.,.55,2.69,.96,.64,.85,INK)
			hit(-2.,2.69,.65)
			b.rod(Vector3(-2,.12,2.69),Vector3(-4,.09,1.24),.046,INK)
			for i in 3:bag(.17+i*.84,2.45,BLUE)
		"frame":
			for i in 3:
				box(0,i*3.,0,9.,.35,7.,Color("928d80"))
				for x in [-4.,0.,4.]:
					for z in [-3.,3.]:
						box(x,i*3.+1.48,z,.46,3.,.46,Color("aba798"))
						if i==0:hit(x,z,.36)
						box(x,9.4,z,.09,1.1,.09,WOOD)
			box(5.,6.,4.,.6,12.,.6,GOLD)
			hit(5.,4.,.5)
			box(.55,11.8,4.,10.8,.52,.52,GOLD)
			box(-3.,9.8,4.,.06,4.,.06,INK)
	finish()

func train():
	# A buffer stop on a short, overgrown siding.
	for i in 16:box(-5.85+i*.78,.08,-2.4,.25,.16,2.95,WOOD)
	for z in [-3.22,-1.58]:box(0,.19,z,12.48,.17,.14,INK)
	box(-5.56,.72,-2.4,.38,1.16,2.68,RED)
	hit(-5.56,-2.4,.86)
	box(0,.42,.94,11.6,.84,3.58,Color("99968b"))
	box(0,.87,-.56,11.58,.06,.18,GOLD)
	for i in 11:
		hit(i-5,-2.4,1.28)
		for z in [-.46,.58,1.62,2.22]:hit(i-5,z,.6)
	for x in [-3.3,3.85]:box(x,.61,-2.4,1.62,.84,2.36,INK)
	box(.56,1.54,-2.4,9.48,1.32,2.57,RED)
	box(.56,2.65,-2.4,9.48,1.24,2.61,IVORY)
	box(.56,3.39,-2.4,9.62,.34,2.74,Color("898e8e"))
	for i in 3:
		box(i*2.7-2.,3.62,-2.4,1.4,.19,1.22,IVORY*.64)
		for j in 5:box(i*2.7-2.4+j*.2,3.73,-2.4,.08,.04,.82,INK)
	for i in 7:box(i*1.34-3.4,2.65,-2.4,1.12,.9,2.65,GLASS)
	for x in [-2.,3.3]:
		box(x,2.04,-2.4,1.2,2.28,2.69,INK)
		bag(x,.15,GOLD,.85)
	box(.5,1.15,1.62,1.54,.15,.86,BLUE)
	box(-.24,1.6,1.62,.09,1.,.86,INK)
	for x in [-.1,1.1]:
		box(x,1.,1.62,.23,.3,.73,INK)
		hit(x,1.62,.4)

static func forward(angle,escape):
	return angle if cos(angle-escape)>=0 else angle+PI

# Reserve only after public buildings have taken their lots. A geographic focus
# ties ruined blocks together, leaving the other side of town intact.
static func reserve(town,spots,out):
	var id=Identity.of(town)
	var axis=Vector2.from_angle(id.escape-town.angle)
	var jobs=[]
	if id.fate=="unfinished":jobs.append("frame")
	if town.size>1 and id.fate in ["panic","fire","siege","flood"]:
		var staged={}
		for g in out.keys():
			var k=out[g][0]
			if out[g][1]=="yard" and not staged.has(k):
				staged[k]=true
				out[g]=[k,"scene"]
		for g in out.keys():
			if out[g]==["health","main"]:
				for q in Parcels.of(town)[g].next:
					if spots.has(q) and not out.has(q):
						out[q]=["health","scene"]
						break
				if out.values().has(["health","scene"]):break
	if id.fate in ["silent","orderly"]:return
	if town.size>=2 and id.founding in ["mining","market","pass","farming"]:jobs.append("train")
	if town.size>1 or not out.values().any(func(o):return o[1]=="scene"):jobs.append("picnic" if id.fate=="reclaimed" or L.hash2(town.cell.x,town.cell.y,803)<.48 else "wedding")
	for job in jobs:
		var pick=null
		var best=-INF
		for g in spots:
			if out.has(g):continue
			var v=Vector2(g)*13./town.radius
			var score=L.hash2(g.x,g.y,835)*.14
			if job=="wedding":score-=absf(v.length()-.41)
			else:score+=v.length()+.26*v.dot(axis)
			if score>best:
				pick=g
				best=score
		if pick!=null:out[pick]=[job,"scene"]

static func curb(owner,town,spec,at,angle,roll):
	var id=Identity.of(town)
	var a=forward(angle,id.escape)
	var local=(spec.p-town.p)/town.radius
	var focus=Vector2.from_angle(id.escape)*.28
	var near=local.distance_to(focus)<.49
	if id.fate=="silent":return true
	if id.fate=="orderly":return roll<.88
	if id.fate=="flood":near=L.y(at)<town.h+.65
	if id.fate=="panic" and roll<.24 and spec.plan in ["apartments","flats","terrace","villa","lodge","chalet"]:
		var s=new(owner,at,a)
		s.car(.88,0,[BLUE,RED,IVORY,MOSS,Color("7f8a90"),GOLD,Color("5a4a3f"),Color("d8d0be")][int(roll*977.)%8]*(.8+.2*fmod(roll*131.,1.)),"boot")
		s.bag(-2.84,-.42,RED)
		var from=s.b.verts.size()
		s.box(-1.91,.36,.43,.74,.72,.76,WOOD)
		s.loose(from,"crate",-1.91,.43,[[-1.91,.43,.39]],.7)
		s.finish()
		return true
	return near and roll<=.66 and scene(owner,at,a,id.fate,roll)

# What the fate of the town left at this kerb.
static func scene(owner,at:Vector2,a:float,fate:String,roll:float)->bool:
	if fate=="reclaimed":
		var chill=owner.near(at)[2]
		owner.street_tree(at+Vector2(-3.4,.5).rotated(a),4.6+1.8*roll,chill)
		for i in 7:
			var k=i*2.4+roll*9.
			owner.shrub(at+Vector2(cos(k)*2.5,1.25*signf(sin(k))+.2*sin(k*3.)).rotated(a),.6+.35*absf(sin(k*1.7)),[0,3,0][i%3],chill)
	var s=new(owner,at,a)
	match fate:
		"fire":
			s.car(0,0,Color("383430"),"open")
			for i in 4:s.box(i-1.5,.05,0,1.54,.09,2.21,INK,Basis(Vector3.UP,i))
		"siege":
			for i in 6:
				var x=i*.84-2.1
				var from=s.b.verts.size()
				# Filled bags in courses, each lying over the joint below; the ends have slid off.
				var courses=3 if i in [0,5] else 4
				for j in courses:
					for k in 2:
						var c=Vector3(x+(k-.5)*.42+(.2 if j%2 else 0.)-.1,.13+j*.23,.09*sin(i*2.1+j*1.7+k)+(.2 if j==0 and k==0 else 0.))
						var u=Vector3(.2,.02*sin(i+j*3.),.05*sin(i*3.+j+k))
						var cloth=Color("a89a6c").lerp(Color("85835c"),.5+.5*sin(i*5.+j*2.+k*3.))
						s.b.rod(c-u,c,.13,cloth,6,.16)
						s.b.rod(c,c+u,.16,cloth,6,.12)
						if j<2:s.b.rod(c+Vector3(0,0,.3)-u,c+Vector3(0,0,.3)+u,.14,cloth*.93,6,.13)
				s.loose(from,"sandbags",x,0,[[x,0.,.4]],1.05)
			var plank=s.b.verts.size()
			s.box(.2,.06,.95,2.7,.05,.24,WOOD.darkened(.2),Basis(Vector3.UP,.22))
			s.loose(plank,"rail",.2,.95,[],.12)
		"flood":
			s.box(0,.03,0,6.,.07,2.8,Color("80644a"))
			s.car(.24,0,IVORY,"",.29)
			for i in 4:s.box(-2.49,.11+i*.084,0,.17,.16,2.,WOOD,Basis(Vector3.UP,i*.64))
			s.hit(-2.49,0,.46)
		"reclaimed":
			# A car that never left; the thicket came up round it.
			s.car(0,0,Color("6d6a5c"),"open")
		_:return false
	s.finish()
	return true

static func fuel(owner,town,site,h):
	var id=Identity.of(town)
	if site[2] in ["burned","village"] or id.fate in ["silent","orderly"]:return
	if site[3]!=id.edge:return
	var a=forward(site[1],id.escape)
	var s=new(owner,site[0]+Vector2(0,8.05).rotated(site[1]),a,h)
	s.car(-3.,0,RED,"open")
	s.car(2.12,0,IVORY,"open")
	for i in 2:
		var from=s.b.verts.size()
		s.box(-.58+i*.57,.18,-1.1,.41,.36,.61,GOLD,Basis(Vector3.UP,i))
		s.loose(from,"bag",-.58+i*.57,-1.1,[[-.58+i*.57,-1.1,.26]],.4)
	s.finish()

static func jam(owner,at,dir,edge):
	var town=L.nearest_node(at)
	if town.is_empty():return
	var id=Identity.of(town)
	if id.fate not in ["panic","siege","flood","fire"]:return
	if edge!=id.edge:return
	var axis=Vector2.from_angle(id.escape)
	if axis.dot((at-town.p).normalized())<.8:return
	if dir.dot(axis)<0:dir=-dir
	if dir.dot(axis)<.78:return
	# One pile-up at the outbound approach, never a repeating line down the span.
	if L.on_bridge(at-dir*31.5):return
	for i in [-1,1]:
		var q=at+dir*i*7.5
		if not L.on_bridge(q) or absf(L.road_at(q)[0])>.24:return
	for i in 3:
		var q=at+dir*(i-1)*5.35
		var s=new(owner,q+Vector2(-dir.y,dir.x)*(2.61 if i==2 else 1.96),dir.angle(),L.y(q)+.06)
		s.car(0,0,[BLUE,IVORY,RED][i],["boot","",""][i],.43 if i==2 else 0.)
		s.finish()

static var camps={}
static var lock=Mutex.new()

static func camp(town,estate,burial,stations):
	lock.lock()
	var cached=camps.get(town.cell)
	lock.unlock()
	if cached!=null:return cached
	var result=find_camp(town,estate,burial,stations)
	lock.lock()
	if camps.size()>400:camps.clear()
	camps[town.cell]=result
	lock.unlock()
	return result

static func find_camp(town,estate,burial,stations):
	var id=Identity.of(town)
	if id.fate not in ["panic","siege","fire","flood"] or id.edge.z==0:return []
	for edge in L.trunks_of(id.edge.x,id.edge.y):
		if edge.id!=id.edge:continue
		var pts=edge.pts.duplicate()
		if pts[0].distance_to(town.p)>pts[-1].distance_to(town.p):pts.reverse()
		for i in range(1,pts.size()):
			var q=pts[i]
			var distance=q.distance_to(town.p)-town.radius
			if distance<85. or distance>145.:continue
			var axis=(q-pts[i-1]).normalized()
			for side in [-1,1]:
				var center=q+axis.orthogonal()*side*14.
				if L.nearest_node(center).get("cell")!=town.cell:continue
				if not estate.is_empty() and center.distance_to(estate[0])<32.:continue
				if not burial.is_empty() and center.distance_to(burial[0])<28.:continue
				if stations.any(func(site):return center.distance_to(site[0])<26.):continue
				var valid=true
				var h=L.y(center)
				for x in [-6.,0.,6.]:
					for z in [-6.,0.,6.]:
						var w=center+Vector2(x,z).rotated(axis.angle())
						if L.dist(w)<5. or absf(L.road_at(w)[0])<6. or absf(L.y(w)-h)>.3:valid=false
				if valid:return [center,axis.angle()]
	return []
