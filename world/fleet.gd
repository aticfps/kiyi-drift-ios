extends "res://world/plot.gd"
# Parked vehicles face +X. Their footprint follows the same pose as the mesh.
const Story=preload("res://world/aftermath.gd")
const Sign=preload("res://world/sign.gd")
const Identity=preload("res://world/identity.gd")
const RUBBER=Color("232627")
const METAL=Color("939895")
const GLASS=Color("304952")
const CREAM=Color("e6e1cd")
const RED=Color("b63928")
const GOLD=Color("d7982c")
const BLUE=Color("286393")
const MOSS=Color("617044")
const GREEN=Color("538147")
const IRON=Color("464947")
const RUST=Color("8c5233")
const LAMP=Color("efb64b")
# Half length, half width in metres.
const SIZE={
	"tractor":Vector2(2.04,1.04),"combine":Vector2(3.76,1.44),
	"loader":Vector2(3.22,1.17),"semi":Vector2(7.15,1.24),
	"truck":Vector2(3.65,1.15),"tow":Vector2(3.36,1.1),
	"fire":Vector2(3.82,1.16),"city":Vector2(5.1,1.16),
	"water":Vector2(3.65,1.15),"police":Vector2(2.19,.9),"camper":Vector2(2.92,1.05),
	"bike":Vector2(.97,.28),"moto":Vector2(1.08,.39),
	"fishing":Vector2(3.3,1.13),"launch":Vector2(2.68,1.02)
}

func build(kind,wear=.35):
	b.tag=Vector2(5.,wear)
	match kind:
		"tractor","combine","loader":machine(kind)
		"bike","moto":two_wheels(kind=="moto")
		"fishing","launch":boat(kind=="fishing")
		"city":bus()
		"police":patrol()
		"camper":camper()
		_:lorry(kind)
	var half=SIZE[kind]
	var reach=half.x-half.y*.76
	var steps=ceili(reach*2./half.y)
	for i in steps+1:
		var x=lerpf(-reach,reach,float(i)/steps)
		var taper=1.
		if kind in ["fishing","launch"] and x>half.x*.5:taper=.58
		hit(x,0,half.y*taper)
	finish()

func axle(x,radius,width,hub=METAL):
	for side in [-1,1]:
		var c=Vector3(x,radius,width*side)
		var step=Vector3(0,0,side)
		b.rod(c-step*radius*.68,c,radius,RUBBER,10)
		b.rod(c,c+step*.03,radius*.56,hub,9)
		b.rod(c+step*.03,c+step*.065,radius*.23,IRON,6)

func cab(x,y,w,d,h,color):
	box(x,y+h*.49,0,w,h,d,GLASS)
	for sx in [-1,1]:
		for sz in [-1,1]:box(x+sx*(w*.5-.04),y+h*.5,sz*d*.49,.095,h,.1,color)
	box(x,y+h,0,w+.16,.14,d+.16,color)
	for side in [-1,1]:
		box(x+w*.39,y+h*.72,side*(d*.5+.15),.12,.28,.12,IRON)
		box(x+w*.39,y+h*.84,side*(d*.5+.08),.07,.05,.23,IRON)

func machine(kind):
	if kind=="tractor":
		axle(-1.05,.82,1.06,CREAM)
		axle(1.31,.49,.87,CREAM)
		box(0,.72,0,3.55,.43,.92,IRON)
		box(.95,1.21,0,1.94,.76,1.03,RED)
		cab(-.91,1.42,1.58,1.34,1.31,CREAM)
		for side in [-1,1]:
			box(-1.,1.68,.88*side,1.81,.12,.62,RED)
			box(1.94,1.29,.38*side,.09,.23,.23,CREAM)
			box(-.09,.62,.72*side,.54,.09,.36,IRON)
		for i in 5:box(1.94,.96+i*.12,0,.06,.064,.56,IRON)
		box(.48,2.06,-.37,.13,1.44,.13,IRON)
		box(-.91,2.87,0,.86,.08,.76,METAL)
		box(-1.48,2.94,.55,.17,.24,.17,LAMP)
	elif kind=="combine":
		axle(.52,.94,1.42,GOLD)
		axle(-2.51,.6,1.26,GOLD)
		box(-.92,1.54,0,4.85,1.55,2.3,GREEN)
		cab(1.14,1.88,1.68,2.28,1.44,CREAM)
		box(-1.,2.66,0,2.44,1.25,2.68,GREEN)
		box(-1.,3.31,0,2.11,.06,2.37,IRON)
		for i in 6:box(-3.38,1.45+i*.13,0,.07,.07,1.94,IRON)
		b.rod(Vector3(-.35,2.57,1.29),Vector3(-3.48,2.93,1.51),.18,GREEN)
		box(-3.49,2.77,1.51,.32,.56,.36,IRON)
		# Cutter bar is wider than the chassis.
		box(2.84,.46,0,1.74,.32,5.84,GREEN)
		box(2.18,.79,0,1.02,.79,2.04,IRON)
		for i in 6:
			var u=Vector3(3.09+.52*cos(i*PI/3),1.+.52*sin(i*PI/3),0)
			b.rod(u-Vector3.BACK*2.84,u+Vector3.BACK*2.84,.056,GOLD,5)
		for side in [-1,1]:
			for j in [1.53,2.54]:hit(2.93,j*side,.66)
			box(2.94,.81,side*2.86,1.54,.78,.13,GOLD)
		for i in 18:box(3.69,.45,-2.72+i*.32,.43,.08,.11,METAL)
	else:
		for x in [-1.59,1.23]:axle(x,.76,1.15,GOLD)
		box(-.61,1.11,0,4.39,.89,1.89,GOLD)
		cab(-.52,1.55,1.77,1.69,1.39,GOLD)
		for i in 5:box(-2.84,1.+i*.11,0,.06,.055,1.42,IRON)
		for side in [-1,1]:
			var z=side*.62
			b.rod(Vector3(.18,1.43,z),Vector3(2.5,.45,z),.17,GOLD,5)
			b.rod(Vector3(.59,1.66,z),Vector3(2.3,.81,z),.083,METAL,6)
			box(2.8,.49,side*1.23,.84,.86,.13,GOLD)
		box(2.55,.65,0,.15,1.28,2.55,GOLD,Basis(Vector3.BACK,.32))
		box(2.93,.12,0,1.05,.19,2.53,IRON)
		for i in 8:box(3.53,.1,-1.06+i*.3,.34,.14,.14,METAL)

func lorry(kind):
	var a=SIZE[kind].x
	var color={"semi":BLUE,"truck":GREEN,"fire":RED,"tow":GOLD,"water":BLUE}[kind]
	var rear=-a+1.21
	var front=a-1.08
	axle(front,.52,1.12)
	axle(rear,.52,1.12)
	if kind=="semi":
		axle(rear+1.13,.52,1.12)
		axle(a-3.66,.52,1.12)
	box(0,.78,0,a*2.,.41,2.11,IRON)
	box(front,1.32,0,2.1,.79,2.17,color)
	cab(front,1.66,2.03,2.12,1.16,color)
	box(a,.85,0,.08,.69,1.38,RUBBER)
	for i in 4:box(a+.05,.62+i*.16,0,.07,.065,1.29,METAL)
	for s in [-1,1]:
		box(a,.82,s*.88,.08,.24,.41,CREAM)
		box(-a,.74,s*.87,.08,.23,.31,RED)
		box(front,1.37,s*1.1,.31,.075,.04,IRON)
	if kind=="tow":
		box(-1.,1.04,0,4.69,.18,2.2,METAL,Basis(Vector3.BACK,.1))
		for s in [-1,1]:
			box(-1.,1.08,s*.89,4.67,.14,.24,IRON,Basis(Vector3.BACK,.1))
			b.rod(Vector3(.92,1.15,s*.69),Vector3(-1.89,2.24,s*.17),.14,GOLD,5)
		box(-1.86,1.9,0,.09,.72,.08,RUBBER)
		box(-1.86,1.51,0,.11,.12,.41,IRON)
		box(front,2.98,0,.41,.18,1.64,LAMP)
	elif kind=="fire":
		box(-1.13,1.87,0,5.28,1.82,2.24,RED)
		box(0,1.31,0,2*a,.2,2.29,CREAM)
		for j in 3:
			box(-2.87+j*1.57,2.,0,1.38,1.18,2.31,METAL)
			for i in 5:box(-2.87+j*1.57,1.54+i*.2,0,1.4,.044,2.34,IRON)
		for s in [-1,1]:
			box(-.59,3.05,s*.41,6.06,.15,.09,CREAM)
			box(front,3.,s*.83,.31,.23,.32,BLUE)
		for i in 16:box(-3.49+i*.38,3.05,0,.07,.07,.81,METAL)
		for x in [-2.82,1.]:box(x,2.89,0,.21,.23,1.21,IRON)
	elif kind=="water":
		b.rod(Vector3(-3.4,1.98,0),Vector3(1.05,1.98,0),1.08,CREAM,14)
		for x in [-3.3,-1.8,-.3,1.]:b.rod(Vector3(x,1.98,0),Vector3(x+.08,1.98,0),1.11,RUST,14)
		box(-1.2,3.08,0,.8,.18,.8,IRON)
		box(-3.5,1.05,0,.3,.5,1.2,IRON)
		b.rod(Vector3(-3.5,1.1,.4),Vector3(-3.8,1.,.4),.08,GOLD,5)
		Sign.text(b,-1.2,2.05,1.1,"SU",.24,BLUE)
	else:
		var length=2*a-2.55
		var h=2.62 if kind=="semi" else 1.2
		box(-1.22,1.+h*.5,0,length,h,2.39,CREAM if kind=="semi" else color)
		if kind=="truck":
			box(-1.22,2.23,0,length-.23,.09,2.13,WOOD)
			for j in 3:box(-2.66+j*1.33,2.62,.25*sin(j),1.15,.77,1.64,BOARD)
		else:
			box(front,3.21,0,1.91,.69,2.17,color)
			box(-1.22,1.37,0,length,.29,2.42,color)
		for i in ceili(length):box(-a+.23+i,1.+h*.51,0,.059,h,2.43,METAL)
		for s in [-1,1]:box(-a+.07,1.+h*.5,.49*s,.11,h,.094,IRON)
const WOOD=Color("624d3a")
const BOARD=Color("ad8960")

func bus():
	for x in [-3.1,3.26]:axle(x,.5,1.17)
	box(0,1.56,0,10.11,2.34,2.31,CREAM)
	box(0,1.,0,10.16,.6,2.35,BLUE)
	box(0,2.08,0,10.16,1.12,2.35,GLASS)
	for i in 9:box(-4.94+i*1.23,2.1,0,.11,1.16,2.38,IRON)
	for x in [-.67,4.12]:
		box(x,1.5,0,1.24,2.25,2.39,GLASS)
		box(x,1.52,0,.06,2.23,2.41,METAL)
	for x in [-2.43,1.82]:
		box(x,2.86,0,1.89,.34,1.46,METAL)
		for i in 7:box(x-.65+.21*i,3.04,0,.086,.04,1.,IRON)
	for s in [-1,1]:box(5.1,.79,s*.82,.1,.23,.37,CREAM)
	box(5.11,2.48,0,.05,.21,1.65,RUBBER)

func patrol():
	for x in [-1.42,1.42]:axle(x,.34,.94)
	box(0,.65,0,4.36,.71,1.81,CREAM)
	box(0,.72,0,4.38,.22,1.85,BLUE)
	box(-.16,1.21,0,2.55,.55,1.71,GLASS)
	box(-.16,1.52,0,2.38,.14,1.75,CREAM)
	box(-.31,1.25,0,.13,.57,1.75,CREAM)
	for s in [-1,1]:
		box(.27,1.7,s*.38,.33,.19,.71,RED if s<0 else BLUE)
		box(2.21,.84,s*.63,.07,.22,.43,CREAM)
		box(-2.21,.84,s*.63,.07,.22,.43,RED)
		box(-.16+1.46*s,1.27,0,.74,.08,1.68,GLASS,Basis(Vector3.BACK,-s*.78))

func camper():
	axle(-.4,.41,1.06)
	box(-.44,1.49,0,4.82,2.21,2.09,CREAM)
	box(-.44,1.,0,4.87,.22,2.13,RUST)
	for x in [-2.,.72]:box(x,1.86,0,1.14,.76,2.14,GLASS)
	box(-.62,1.41,1.06,1.,1.99,.1,METAL)
	box(-.62,1.88,1.13,.65,.67,.06,GLASS)
	box(-1.,2.7,0,.95,.21,.93,METAL)
	for s in [-1,1]:
		b.rod(Vector3(1.87,.45,.88*s),Vector3(2.99,.4,0),.07,IRON)
		box(-2.39,.24,s*.81,.09,.54,.1,IRON)
	box(2.82,.22,0,.11,.43,.11,IRON)

func two_wheels(motor):
	var color=RED if motor else BLUE
	var span=.71 if motor else .62
	for s in [-1,1]:
		var c=Vector3(s*span,.34,0)
		for j in 10:
			var t=j*TAU/10.
			var a=c+Vector3(cos(t),sin(t),0)*.31
			var d=c+Vector3(cos(t+TAU/10.),sin(t+TAU/10.),0)*.31
			b.rod(a,d,.077 if motor else .039,RUBBER,5,-1.,false)
			if j%2==0:b.rod(c,a,.016,METAL,3,-1.,false)
		b.rod(c,Vector3(.45*s,.94,0),.048,color,5)
		b.rod(c,Vector3(0,.41,0),.038,IRON,5)
		b.rod(Vector3(.45*s,.94,0),Vector3(0,.41,0),.045,color,5)
	box(0,.89,0,.94,.084,.08,color)
	box(-.36,1.,0,.42,.12,.23,RUBBER)
	box(.45,1.09,0,.08,.08,.68,IRON)
	box(.45,.99,0,.07,.21,.07,IRON)
	b.rod(Vector3(-.2,.51,0),Vector3(-.34,0,.23),.023,IRON,5)
	if motor:
		box(.12,.83,0,.63,.44,.53,RED)
		box(0,.53,0,.45,.37,.44,IRON)
		box(.58,1.,0,.21,.22,.28,CREAM)
		box(-.66,.43,.25,.66,.13,.12,METAL)

func boat(fishing):
	var len=SIZE["fishing" if fishing else "launch"].x
	var paint=BLUE if fishing else RED
	var prev=[]
	for i in 13:
		var t=i/6.-1.
		var w=1.09*(1.-.97*pow(maxf(0.,t),2.))
		var x=t*len
		var top=.83+.23*maxf(0.,t)
		var line=[Vector3(x,.14,-w*.64),Vector3(x,top,-w),Vector3(x,.56,-w*.89),Vector3(x,.56,w*.89),Vector3(x,top,w),Vector3(x,.14,w*.64)]
		if i>0:
			for j in 5:b.quad(prev[j],line[j],line[j+1],prev[j+1],paint if j in [0,4] else CREAM)
			for j in [1,4]:b.rod(prev[j],line[j],.06,CREAM,5,-1.,false)
		else:box(x,.48,0,.09,.72,w*1.92,paint)
		prev=line
	for i in 3:box(-len+.51+i*.63,.61,0,.1,.11,1.9,BOARD)
	if fishing:
		cab(.06,.63,1.66,1.49,1.33,CREAM)
		box(.11,2.63,0,.075,1.46,.075,IRON)
		box(.11,3.24,0,.08,.08,1.32,IRON)
		for x in [-2.48,-1.64]:box(x,.85,.29,.73,.49,.94,BOARD)
		b.rod(Vector3(-1.92,.66,-.66),Vector3(-1.92,1.1,-.66),.34,MOSS)
	else:
		box(.49,1.,0,.12,.78,1.63,GLASS,Basis(Vector3.BACK,.34))
		for x in [-1.57,-.28]:box(x,.82,0,.47,.43,1.66,CREAM)
		box(-2.76,.77,0,.47,.98,.64,IRON)

# Face vehicles along the actual ground slope. The narrow axis is checked too.
static func park(owner,at,angle,kind,wear=.35,lift=0.):
	var dir=Vector2.from_angle(angle)
	var size=SIZE[kind]
	var reach=dir*size.x
	var cross=dir.orthogonal()*size.y
	var h=L.y(at)
	var front=L.y(at+reach)
	var back=L.y(at-reach)
	if absf((front+back)*.5-h)>.22 or absf(front-back)>size.x*.35:return false
	if absf(L.y(at+cross)-L.y(at-cross))>.32:return false
	var k=owner.shadow.verts.size()
	var v=new(owner,at,angle,h+lift)
	v.build(kind,wear)
	var slope=atan2(front-back,2.*size.x)
	var pivot=Vector3(at.x,h+lift,at.y)
	owner.shadow.place(k,pivot,Basis(Vector3(-dir.y,0,dir.x),slope),pivot)
	owner.places.append(["bin" if kind=="bike" else ("boat" if kind in ["fishing","launch"] else ("water" if kind=="water" else "car")),at,flank(at,angle,size)])
	# Reserve the footprint for lamps, bollards and signs generated later.
	if kind in ["city","police","fire","bike","moto","loader","tow"]:
		for dx in range(-floori(size.x),floori(size.x)+1):
			var q=at+dir*dx
			owner.forecourts.append(Vector3(q.x,q.y,size.y+.61))
	return true

static func shore(owner):
	var k=owner.key
	var roll=L.hash2(k.x,k.y,1201)
	if roll>.38:return
	var kind="fishing" if roll<.16 else ("launch" if roll<.27 else "camper")
	var target=8. if kind=="camper" else .5
	var best=3. if kind=="camper" else 1.65
	var at=null
	for j in range(4,29,2):
		for i in range(4,29,2):
			var s=owner.at(i,j)
			var diff=absf(s[1]-target)
			# Rivers are too narrow for boats.
			if kind!="camper" and s[1]<L.still_distance(owner.origin+Vector2(i,j)*owner.STEP)-.5:continue
			if diff>=best or absf(s[7])<14. or s[10]<6.:continue
			var q=owner.origin+Vector2(i,j)*owner.STEP
			var town=L.nearest_node(q)
			if not town.is_empty() and q.distance_to(town.p)<town.radius+10.:continue
			if owner.on_forecourt(q):continue
			best=diff
			at=q
	if at==null:return
	var angle=L.shore_normal(at).angle()+PI*.5+roll*.88
	if park(owner,at,angle,kind,.63):
		owner.forecourts.append(Vector3(at.x,at.y,4.6))

# Only the selected evacuation road gets a queue. Keep the opposing lane
# clear and leave the rest of the network, bridges and junctions alone.
static func queue(owner,at,dir,edge):
	var town=L.nearest_node(at)
	if town.is_empty() or town.size<2:return
	var id=Identity.of(town)
	if id.edge!=edge or id.fate not in ["panic","siege"]:return
	if dir.dot(Vector2.from_angle(id.escape))<0:dir=-dir
	if (at-town.p).dot(dir)<town.radius+176.:return
	var side=Vector2(-dir.y,dir.x)
	var slots=[]
	for offset in [-13.,-6.27,0.,5.32,11.66]:
		var center=at+dir*offset
		var road=L.road_at(center)
		if absf(road[0])>.24 or absf(Vector2(road[4],road[5]).dot(dir))<.997 or L.dist(center)<14.:return
		for s in [-1,1]:
			if absf(L.road_at(center+side*s*4.)[0])<3.6:return
		slots.append(center+side*1.83)
	for i in slots.size():
		if i==2:
			var car=Story.new(owner,slots[i],dir.angle())
			car.car(0,0,RED,"boot")
			car.finish()
		else:
			park(owner,slots[i],dir.angle(),["truck","camper","","police","tow"][i],.7)
