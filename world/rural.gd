extends "res://world/plot.gd"
const Fleet=preload("res://world/fleet.gd")
# One walkable court per 13 m lot. A separate stream keeps the street layout
# and the shape of neighbouring houses independent of details here.
const Flora=preload("res://world/flora.gd")
const WOOD=Color("775038")
const BOARD=Color("b08859")
const IRON=Color("555956")
const RUST=Color("995334")
const LIME=Color("d4c3a2")
const HAY=Color("d0a555")
const DARK=Color("312e29")
var r=RandomNumberGenerator.new()

static func village(owner,town,at,angle,ring):
	if ring<.54 or town.size==3 or absf(sin(2.*(angle-town.angle)))>.001:return false
	var roll=L.hash2(roundi(at.x),roundi(at.y),941)
	if roll>=.48:return false
	var level=L.y(at)
	for x in [-5.,0.,5.]:
		for z in [-5.,0.,5.]:
			var q=at+Vector2(x,z).rotated(angle)
			if absf(L.road_at(q)[0])<5. or absf(L.y(q)-level)>.23:return false
	var kinds=["pen","coop","garage","vine"]
	if town.style=="highland":kinds=["pen","pen","garage","coop"]
	if town.style=="coast":kinds=["vine","coop","garage","vine"]
	new(owner,at,angle).court(kinds[int(roll*4./.48)])
	return true

func court(kind):
	r.seed=hash(Vector2i(p.round()))^L.SEED
	b.tag=Vector2(5.,r.randf_range(.36,.81))
	match kind:
		"pen":pen()
		"coop":coop()
		"garage":garage()
		"vine":arbour()
	finish()

func post(x,z,h):
	box(x,h*.5-.12,z,.16,h+.24,.16,WOOD)
	hit(x,z,.15)

# Each post goes with the rails that lead on from it.
func rail(a:Vector2,c:Vector2):
	var span=a.distance_to(c)
	var count=ceili(span/2.2)
	for i in count+1:
		var q=a.lerp(c,float(i)/count)
		var from=b.verts.size()
		var h=r.randf_range(1.08,1.31)
		box(q.x,h*.5-.12,q.y,.16,h+.24,.16,WOOD)
		var discs=[[q.x,q.y,.15]]
		var joints=[from]
		if i<count:
			var v=a.lerp(c,float(i+1)/count)
			for y in [.42,.92]:
				if y>.8 and r.randf()<.15:continue
				joints.append(b.verts.size())
				b.rod(Vector3(q.x,y,q.y),Vector3(v.x,y-.08,v.y),.075,BOARD,4)
			for j in range(1,4):
				var w=q.lerp(v,j*.25)
				discs.append([w.x,w.y,.18])
		loose(from,"rail",q.x,q.y,discs,1.1,joints)

# Ridged metal roof with mismatched salvaged panels.
func sheet(x,y,z,w,d,tilt,col):
	var rot=Basis(Vector3.RIGHT,tilt)
	var n=ceili(w/.74)
	for i in n:
		var u=x-w*.5+(i+.5)*w/n
		var c=col.lerp(RUST,r.randf()*.28)*r.randf_range(.86,1.05)
		box(u,y,z,w/n+.01,.085,d,c,rot)
		for s in [-1,0,1]:box(u+s*w/(3*n),y+.06,z,.046,.052,d,c.lightened(.13),rot)

func hay(x,z):
	var from=b.verts.size()
	box(x,.38,z,1.22,.85,.88,HAY)
	for dx in [-.37,.37]:box(x+dx,.42,z,.05,.82,.91,WOOD)
	loose(from,"hay",x,z,[[x,z,.58]],.85)

func pen():
	# Open feeding shelter against a stone back wall, split fence at the gate.
	for x in [-4.,0.,4.]:post(x,-1.52,2.52)
	for side in [-1,1]:
		rail(Vector2(side*4.,-1.52),Vector2(side*4.,4.35))
		rail(Vector2(side*4.,4.35),Vector2(side*1.38,4.35))
		box(side*4.,1.05,-3.,.24,2.68,3.14,LIME)
		for i in 4:hit(side*4.,-4.36+i*.82,.42)
	box(0,1.07,-4.45,8.1,2.8,.28,LIME)
	for i in 10:hit(-3.68+i*.82,-4.45,.43)
	sheet(0,2.6,-3.,8.92,3.94,.11,RUST)
	for i in 3:hay(-3.+1.33*i,-3.38)
	trough(2.9,1.56)
	for i in 27:
		box(r.randf_range(-3.,2.),.037,r.randf_range(-1.3,3.5),.44,.04,.06,HAY,Basis(Vector3.UP,r.randf()*PI))

func trough(x,z):
	box(x,.24,z,.98,.7,2.65,Color("999382"))
	box(x,.61,z,.73,.05,2.4,Color("455e58"))
	for i in 3:hit(x,z+i*.85-.85,.49)
	box(x,.95,z-1.22,.12,.78,.12,IRON)
	box(x,1.31,z-1.02,.12,.1,.48,IRON)

func coop():
	for dx in [-1.,1.]:
		for dz in [-.9,.9]:post(-1.8+dx,-2.6+dz,.8)
	for i in 12:
		box(-3.45+i*.3,1.32,-2.6,.295,1.76,2.53,BOARD*r.randf_range(.78,1.11))
	box(-1.36,1.,-1.31,.73,.85,.06,DARK)
	box(-2.74,1.52,-1.31,.72,.48,.08,IRON)
	for i in 3:box(-2.98+i*.24,1.52,-1.24,.055,.51,.06,WOOD)
	sheet(-1.8,2.31,-2.6,4.18,3.17,.14,Color("6c8c97"))
	for i in 3:
		for j in 2:hit(-3.+i*1.2,-3.2+j*1.2,.77)
	box(-1.36,.31,-.45,.72,.08,1.92,WOOD,Basis(Vector3.RIGHT,.31))
	for i in 6:box(-1.36,.59-i*.085,-1.14+i*.27,.76,.06,.09,BOARD)
	hit(-1.36,-.39,.4)
	rail(Vector2(-3.6,-1.48),Vector2(-3.6,2.96))
	rail(Vector2(-3.6,2.96),Vector2(-.42,2.96))
	rail(Vector2(.12,-1.55),Vector2(.12,1.12))
	for i in 3:
		var x=1.4+i*1.21
		box(x,.12,.74,.92,.32,6.71,Color("684a31"))
		for j in 7:
			if r.randf()<.2:continue
			b.rod(Vector3(x,.24,-2.+j*.89),Vector3(x,.64,-2.+j*.89),.37,Color("718044")*r.randf_range(.72,1.2),6,.13)
	# Enamel feeder left behind.
	b.rod(Vector3(-2.6,.03,1.56),Vector3(-2.6,.56,1.56),.29,LIME,8,.17)
	b.rod(Vector3(-2.6,.06,1.56),Vector3(-2.6,.15,1.56),.4,RUST)
	hit(-2.6,1.56,.33)

func garage():
	var paint=Color(["75878a","62796c","94604a"][r.randi_range(0,2)])
	box(-1.,1.24,-.8,5.42,3.04,6.,paint)
	for i in 16:
		var x=-3.56+i*.34
		box(x,1.35,2.24,.33,2.62,.12,paint*r.randf_range(.77,1.12))
		box(x,1.35,2.33,.055,2.62,.09,paint.lightened(.22))
	for h in [.36,2.44]:box(-1.,h,2.38,5.39,.11,.1,IRON)
	box(-1.,1.39,2.43,.08,2.52,.13,DARK)
	box(-1.,1.28,2.51,.41,.13,.09,BOARD)
	for side in [-1,1]:
		for j in 13:box(-1.+side*2.73,1.26,-3.53+j*.46,.09,2.97,.07,paint.lightened(.2))
	sheet(-1.,3.,-.8,5.94,6.47,.067,paint)
	for x in range(-3,2):
		for i in 5:hit(x,-3.21+i*1.21,.75)
	# Coal store, open at the front. A few sacks still lie by the door.
	for x in [2.05,4.56]:
		box(x,.72,-1.4,.14,1.84,3.93,WOOD)
		for z in [-3.,.23]:post(x,z,1.95)
	box(3.3,.79,-3.3,2.48,1.93,.15,BOARD)
	sheet(3.3,2.03,-1.4,2.95,4.25,.1,RUST)
	for i in 26:
		var x=r.randf_range(2.42,4.19)
		var z=r.randf_range(-2.92,-.18)
		box(x,.45-z*.17,z,.61,.92,.66,DARK*r.randf_range(.58,1.32),Basis(Vector3.UP,i))
	for x in [2.61,3.98]:
		for z in [-2.72,-1.43,-.18]:hit(x,z,.76)
	for i in 3:
		box(3.5+i*.29,.27+i*.21,1.61,.81,.57,.56,Color("aa9372"),Basis(Vector3.UP,i))
	hit(3.83,1.61,.64)

func arbour():
	for x in [-3.8,-.9,2.]:
		for z in [-3.,1.]:post(x,z,2.7)
		box(x,2.65,-1.,.18,.19,4.63,BOARD)
	for i in 10:
		box(-.9,2.78,-3.1+i*.46,6.54,.13,.13,WOOD)
	for i in 26:
		var x=r.randf_range(-3.81,2.)
		var z=r.randf_range(-3.,1.)
		if x+z>1.1:continue
		b.tag=Vector2(Flora.LEAVES,r.randf())
		b.rod(Vector3(x,2.73,z),Vector3(x,3.14,z),.86,Color("617834")*r.randf_range(.73,1.13),6,.45)
		if i%3==0:b.rod(Vector3(x,2.67,z),Vector3(x,2.17,z),.16,Color("5d394c"),6,.05)
	b.tag=Vector2(5.,.41)
	for z in [-2.,-1.,0.]:
		var h=.85 if z==-1. else .45
		box(-1.,h,z,3.2,.14,.86 if z==-1. else .38,BOARD)
		for x in [-2.35,.35]:box(x,h*.5,z,.15,h,.29,WOOD)
		for i in 4:hit(-2.2+i*.81,z,.44)
	trough(3.86,-1.21)
	for i in 4:
		var c=Vector3(-3.75+i*1.24,0,3.73)
		b.rod(c,c+Vector3.UP*.72,.29,RUST,7,.44)
		b.rod(c+Vector3.UP*.7,c+Vector3.UP*1.2,.47,Color("779240"),7,.19)
		hit(c.x,c.z,.38)

# Plot boundaries stay inside the owner chunk, including the tree crowns.
# Reject slopes on the court only. Row crops can follow a hillside.
static func field(owner):
	var k=owner.key
	if L.hash2(k.x,k.y,960)>.64:return []
	var center=owner.origin+Vector2(25.+14.*L.hash2(k.x,k.y,961),25.+14.*L.hash2(k.x,k.y,962))
	var s=owner.near(center)
	if s[5]<.23 or s[2]>295. or s[9]>.38:return []
	var town=L.nearest_node(center)
	if not town.is_empty() and center.distance_to(town.p)<town.radius+33.:return []
	for area in owner.forecourts:
		if center.distance_to(Vector2(area.x,area.y))<area.z+20.:return []
	var road=L.road_at(center)
	var a=atan2(road[5],road[4]) if absf(road[0])<62. else floorf(L.n_hill.get_noise_2dv(center)*8.)*.24
	if road[0]>0:a+=PI
	var low=INF
	var high=-INF
	for i in range(-3,4):
		for j in range(-2,3):
			var q=center+Vector2(i*5.,j*5.).rotated(a)
			var t=owner.near(q)
			if absf(t[7])<14. or minf(t[1],t[10])<7. or t[9]>.45:return []
			low=minf(low,t[0])
			high=maxf(high,t[0])
	if high-low>5.:return []
	var roll=L.hash2(k.x,k.y,963)
	var kind="wheat" if roll<.45 else ("orchard" if roll<.74 and s[6]<.48 else "harvest")
	var court_kind=""
	var yard=center+Vector2(-9.,0).rotated(a)
	if absf(road[0])<105. and L.hash2(k.x,k.y,964)<.69:
		var ok=true
		for x in [-5.,0.,5.]:
			for z in [-5.,0.,5.]:
				if absf(owner.near(yard+Vector2(x,z).rotated(a))[0]-owner.near(yard)[0])>.3:ok=false
		if ok:court_kind=["garage","coop","pen","vine"][int(L.hash2(k.x,k.y,965)*4.)]
	return [center,a,kind,court_kind,high-low]

static func plant(owner,site):
	if site.is_empty():return
	var center=site[0]
	var angle=site[1]
	var left=-14. if site[3]=="" else -1.
	if site[3]=="" and site[4]<3.6 and L.hash2(owner.key.x,owner.key.y,1210)<.54:
		var kind="combine" if site[2]=="harvest" else "tractor"
		var at=center+Vector2(-11.,3.).rotated(angle)
		if Fleet.park(owner,at,angle-PI*.5,kind,.56):left=-7.
	# Open the crop batch only after the machine has its world transform.
	var plot=new(owner,center,angle)
	plot.r.seed=hash(owner.key)^9314
	if site[2]=="orchard":plot.orchard(left)
	else:plot.rows(left,site[2]=="wheat")
	if site[4]<1.1:plot.channel(left)
	plot.boundary(left)
	plot.finish()
	if site[3]!="":new(owner,center+Vector2(-9.,0).rotated(angle),angle).court(site[3])
	# Scatter excludes only the planted footprint, keeping the field edges wild.
	owner.crops=[center,angle,site[2],left]

# Interpolate the very same two triangles as the ground mesh (diagonal B-C).
func point(x,z,lift=0.):
	var uv=(p+Vector2(x,z).rotated(yaw)-chunk.origin)/chunk.STEP
	var i=floori(uv.x)
	var j=floori(uv.y)
	var u=uv.x-i
	var v=uv.y-j
	var east=chunk.at(i+1,j)[0]
	var south=chunk.at(i,j+1)[0]
	var h=0.
	if u+v<=1.:
		h=chunk.at(i,j)[0]*(1.-u-v)+east*u+south*v
	else:
		h=chunk.at(i+1,j+1)[0]*(u+v-1.)+east*(1.-v)+south*(1.-u)
	return Vector3(x,h-base+lift,z)

func rows(left,standing):
	# Use the unshadowed ground batch for stalks and soil. A cluster of
	# tapered blades per clump keeps gaps between the ears from every angle.
	var ground=chunk.flat
	var first=ground.verts.size()
	var old=ground.tag
	var cold=ground.chill
	ground.chill=b.chill
	for i in range(int(left),15):
		var track=i in [4,6]
		var x=i*.98
		var prev=[]
		var soil=Color("89653c")*r.randf_range(.84,1.08)
		var tone=HAY.lerp(Color("918741"),r.randf()*.53)
		for j in 13:
			var z=j*1.5-9.
			var ridge=.055 if track else r.randf_range(.09,.17)
			var line=[point(x-.49,z,.038),point(x,z,ridge),point(x+.49,z,.038)]
			if j>0:
				ground.tag=Vector2(5.,.12)
				for f in 2:
					ground.quad(prev[f],line[f],line[f+1],prev[f+1],soil*r.randf_range(.87,1.09))
				if not track and r.randf()>.047:
					ground.tag=Vector2(Flora.GRASS,.26)
					for w in (11 if standing else 4):
						var t=prev[1].lerp(line[1],(w+r.randf())/(11. if standing else 4.))
						t.x+=r.randf_range(-.29,.29)
						t.y-=.075
						var h=r.randf_range(.51,.87) if standing else r.randf_range(.13,.27)
						var head=t+Vector3(r.randf_range(.01,.18),h,r.randf_range(-.13,.12))
						var side=Vector3(cos(w*2.4),0,sin(w*2.4))*.113
						var col=tone*r.randf_range(.79,1.23)
						ground.tri(t-side,t+side,head,col*.84)
						if standing:
							ground.tri(t-Vector3(0,0,.15),head+side,t+Vector3(0,0,.15),col)
							ground.tri(head-side*.47,head+side*.47,head+Vector3(.08,.17,.06),col.lightened(.26))
			prev=line
	ground.place(first,Vector3.ZERO,Basis(Vector3.UP,-yaw),Vector3(p.x,base,p.y))
	ground.chill=cold
	ground.tag=old
	b.tag=Vector2(5.,.28)
	if not standing:
		for i in 4:
			var x=left+1.6+(13.-left)*i*.26
			var z=r.randf_range(-6.,5.)
			var c=point(x,z,.74)
			var a=Vector3.RIGHT*.78
			var from=b.verts.size()
			b.rod(c-a,c+a,.82,HAY,12)
			for s in [-1,1]:
				b.rod(c+a*s,c+a*s*1.03,.61,Color("be934b"),10)
				b.rod(c+a*s*.58,c+a*s*.66,.84,WOOD,12,.84,false)
			b.part(from,"hay",Vector3(x,c.y-.8,z),[[x,z,.8]],1.55)

func orchard(left):
	for i in range(int(left)+2,15,5):
		for j in range(-7,9,5):
			if r.randf()<.12:continue
			var x=i+r.randf_range(-.28,.28)
			var z=j+r.randf_range(-.25,.25)
			var c=point(x,z,-.12)
			b.tag=Vector2(5.,.26)
			var from=b.verts.size()
			b.rod(c,c+Vector3.UP*2.12,.19,WOOD,6,.11)
			var tone=Color("648135")*r.randf_range(.84,1.08)
			b.tag=Vector2(Flora.LEAVES,r.randf())
			for m in 4:
				var q=c+Vector3(cos(m*2.1)*.61,1.6+m*.24,sin(m*2.1)*.65)
				b.rod(q,q+Vector3.UP*.92,1.02,tone*(.79+m*.08),7,.54)
				if m<3:
					var t=q+Vector3(cos(m*2.1)*.85,.37,sin(m*2.1)*.85)
					b.box(t,Vector3.ONE*.24,Color("d88731"))
			b.part(from,"fruit",c,[[x,z,.24]],99.)
			for m in 4:
				var fruit=point(x+r.randf_range(-1.,1.),z+r.randf_range(-1.,1.),.1)
				b.box(fruit,Vector3.ONE*.19,Color("c86c2b"))

func channel(left):
	# Segmented concrete flume. Retain shallow pools only in nearly level
	# sections. Dry segments expose the silt, the low banks remain driveable.
	b.tag=Vector2(5.,.27)
	var ends=[]
	for i in range(int(left),16):
		var q=point(i,9.76)
		if not ends.is_empty():
			var prev=ends.back()
			var wet=absf(prev.y-q.y)<.03
			var h=minf(prev.y,q.y)+.095
			var l=Vector3(0,0,.36)
			b.quad(Vector3(prev.x,h,prev.z)-l,Vector3(prev.x,h,prev.z)+l,Vector3(q.x,h,q.z)+l,Vector3(q.x,h,q.z)-l,Color("548481") if wet else Color("775337"))
			for side in [-1,1]:
				var c=(prev+q)*.5+l*side
				b.box(c,Vector3(1.02,.37,.12),Color("a9a28d"),Basis(Vector3.BACK,atan(q.y-prev.y)))
		ends.append(q)
	var end=ends[0] if ends[0].y>ends[-1].y else ends[-1]
	b.box(end+Vector3.UP*.41,Vector3(1.15,.91,1.22),IRON)
	b.box(end+Vector3.UP*.92,Vector3(.95,.16,1.),RUST)
	b.rod(end+Vector3.UP*.89,end+Vector3.UP*1.42,.075,DARK)
	b.rod(end+Vector3.UP*1.4,end+Vector3.UP*1.48,.38,RUST)
	hit(end.x,end.z,.63)

# Forest margins. Ground litter has no collision. The fallen trunk does.
static func margin(owner,q,chill,roll):
	var rng=RandomNumberGenerator.new()
	rng.seed=hash(Vector2i((q*10.).round()))^177
	var b=owner.flat
	b.chill=chill
	if roll<.11 and absf(L.road_at(q)[0])>10.:
		var v=Vector2.from_angle(rng.randf()*PI)
		var a=L.xyz(q-v*1.71,.19)
		var c=L.xyz(q+v*1.71,.21)
		b.tag=Vector2(5.,.32)
		b.rod(a,c,.27,WOOD,7,.14)
		b.rod(a,a-(c-a)*.009,.21,BOARD,7)
		b.rod(a.lerp(c,.4),a.lerp(c,.6)+Vector3.UP*.57,.09,WOOD,5,.04)
		for i in 7:
			var w=q+v*(i-3)*.54
			owner.low(Vector3(w.x,w.y,.28),.5)
	else:
		b.tag=Vector2(Flora.GRASS,.32)
		var tone=Color("e8c253") if roll<.6 else Color("dfddc7")
		for i in 10:
			var u=q+Vector2(rng.randf_range(-1.,1.),rng.randf_range(-1.,1.))
			var root=L.xyz(u,.04)
			var tip=root+Vector3(.07,rng.randf_range(.21,.57),.04)
			b.tri(root-Vector3.RIGHT*.06,root+Vector3.RIGHT*.06,tip,Color("67933b"))
			b.tri(tip+Vector3(-.12,.04,-.09),tip+Vector3(0,0,.13),tip+Vector3(.12,.06,-.07),tone)
			b.tri(root,root+Vector3(.18,.02,.15),root+Vector3(.26,.02,.03),BOARD)
	b.tag=Vector2.ZERO

# A short, weathered line of posts along the back, never across the wheel tracks.
# Each post follows the mesh, even where a field climbs a hillside.
func boundary(left):
	b.tag=Vector2(5.,.64)
	var last=null
	for i in range(int(left),15,3):
		if (i>=3 and i<=7) or r.randf()<.14:
			last=null
			continue
		var c=point(i,-9.7)
		var tip=c+Vector3(r.randf_range(-.14,.14),r.randf_range(.81,1.25),.04)
		var from=b.verts.size()
		b.rod(c-Vector3.UP*.14,tip,.11,WOOD,5,.083)
		var discs=[[c.x,c.z,.16]]
		var joints=[from,b.verts.size()]
		if last!=null:
			b.rod(last-Vector3.UP*.16,tip-Vector3.UP*.16,.068,BOARD,4)
			for j in range(1,8):
				var w=last.lerp(tip,j/8.)
				discs.append([w.x,w.z,.18])
		b.part(from,"rail",c,discs,1.1,joints)
		last=tip
	b.tag=Vector2(Flora.GRASS,.42)
	for i in 92:
		var x=r.randf_range(left-.4,14.42)
		var z=r.randf_range(-10.4,-8.88)
		if i%2==0:
			x=(left-.61 if i%4==0 else 14.49)+r.randf_range(-.57,.57)
			z=r.randf_range(-8.8,8.8)
		if x>=3 and x<=7:continue
		var c=point(x,z,-.02)
		var hue=Color("697536").lerp(HAY,r.randf()*.71)
		for j in 7:
			var u=Vector3(cos(j),0,sin(j))
			var side=u.cross(Vector3.UP)*.073
			b.tri(c-side,c+side,c+u*r.randf_range(.21,.53)+Vector3.UP*r.randf_range(.25,.78),hue)
