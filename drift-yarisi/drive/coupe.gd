extends Node3D
const Batch=preload("res://world/batch.gd")
const L=preload("res://world/land.gd")
const Flyover=preload("res://world/flyover.gd")
const PAINT=Color("fff8e9")
const TYRE=Color("201d21")
const GLASS=Color("26303b")
const BLACK=Color("272328")
const TRIM=Color("a89c91")
const STRIPE=Color("35617b")
# Glass of the turn signals; car.gdshader knows it by this colour.
const SIGNAL=Color(.925,.51,.11)
# The wheel arches: how round, and how far in their dark wall stands. car.gdshader cuts the
# body open outside of it.
const ARCH:=.485
const INNER:=.6
const HOLE=Color("0f0e10")
const SEAT=Color("5a4a40")
const Drift=preload("res://drive/drift.gd")
const Makes=preload("res://drive/makes.gd")
const Smith=preload("res://cars/smith.gd")
const Kit=preload("res://cars/kit.gd")
var panels=preload("res://drive/panels.gd").new()
var contact=MeshInstance3D.new()
var body:Node3D
var wheels=[]
var spin:=0.
var tilt:=0.
var rear_spin:=0.
var roll:=0.
var marks:Array[Vector2]=[]
var axles:Array[Vector2]=[]
# How far each corner has sunk on a flat tyre, in metres.
var sag:=[0.,0.,0.,0.]
# The wipers, only made for the car somebody drives, and where they are in their sweep.
var wipers=[]
var sweep:=0.
# The car in life/cars.gd a copy stands for.
var stands_for=null

func loft(b,rings,col):
	for j in range(1,rings.size()):
		var a=rings[j-1]
		var d=rings[j]
		for i in a.size():
			var k=(i+1)%a.size()
			b.quad(a[i],d[i],d[k],a[k],col)
	var top=rings.back()
	for i in range(1,top.size()-1):b.tri(top[0],top[i+1],top[i],col)

func ring(y:float,w:float,f:float,r:float,k:float):
	return [Vector3(-w+k,y,-f),Vector3(w-k,y,-f),Vector3(w,y,-f+k),Vector3(w,y,r-k),Vector3(w-k,y,r),Vector3(-w+k,y,r),Vector3(-w,y,r-k),Vector3(-w,y,-f+k)]

# The meshes of each kind, made when it is first seen: "skin", "wheels", "axles", "contact".
# Bütün arabalar aynı depoyu kullanır; en son kullanılan on altısı durur.
static var shapes:={}
static var recent:=[]
var kind:=""
var mat:Material
# What lies in the open bed of a pickup.
var cargo:MeshInstance3D
var cargo_look:=""

func build(with):
	mat=with
	var occlusion=ShaderMaterial.new()
	occlusion.shader=preload("res://drive/contact.gdshader")
	occlusion.render_priority=-1
	contact.material_override=occlusion
	frame()
	ready_shape("coupe")
	panels.setup(shapes.coupe.skin,body)
	become("coupe")

# The nodes, still without their meshes.
func frame():
	contact.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(contact)
	body=Node3D.new()
	add_child(body)
	for i in 4:
		var wheel=Node3D.new()
		add_child(wheel)
		var disc=MeshInstance3D.new()
		disc.material_override=mat
		wheel.add_child(disc)
		wheels.append([wheel,disc])
		axles.append(Vector2.ZERO)
		marks.append(Vector2.ZERO)
	cargo=MeshInstance3D.new()
	cargo.material_override=mat
	body.add_child(cargo)
	cargo.hide()

# The order of the wheels everywhere: front left, rear left, front right, rear right.
func finish(what:String):
	var m=Makes.kind(what)
	var shape=shapes[Kit.shape(what)]
	var plane=PlaneMesh.new()
	plane.size=Vector2(2.*m.half.x+1.01,2.*m.half.y+1.03)
	shape.contact=plane
	shape.axles=[]
	shape.wheels=[]
	for s in [-1,1]:
		var mesh=rim(s,Kit.base(what)) if not m.has("spec") and not m.get("wheels",false) else null
		var wheel=m.spec.wheel if m.has("spec") else (m.proxy.wheel if m.has("proxy") else {})
		for z in [-m.fore,m.aft]:
			shape.axles.append(Vector2(s*(m.stance[int(z>0.)] if m.has("stance") else m.track),z))
			shape.wheels.append(mesh if mesh!=null else Smith.wheel(s,wheel,z>0.).mesh())
	shape.r=m.get("r",.415)

# Makes the meshes of a kind ahead of time.
func ready_shape(what:String):
	var key=Kit.shape(what)
	recent.erase(key)
	recent.append(key)
	if shapes.has(key):return
	while recent.size()>16:shapes.erase(recent.pop_front())
	var raw=body_of(what)
	shapes[key]={"skin":panels.fine(raw),"raw":raw.verts}
	finish(what)

# Üstündeki kar. Kar örtüsü ancak gerekince kurulur.
func snowy():
	var shape=shapes[Kit.shape(kind)]
	if not shape.has("cover"):shape.cover=Drift.over(shape.raw)
	panels.cover.mesh=shape.cover
func snow(coat):
	panels.snow(coat)
	if panels.cover.visible and panels.cover.mesh==null:snowy()

# Tekerlek yuvasının iç duvarı: dar arabada daha içeride.
static func inner(m:Dictionary)->float:
	return minf(m.stance[0]-m.spec.wheel.w[0]*.5,m.stance[1]-m.spec.wheel.w[1]*.5)-.02 if m.has("spec") else INNER

var high_wheel:=.415
# Süspansiyon: gövde ne kadar alçakta (cars/kit.gd), ön tekerler ne kadar yatık.
var drop:=0.
var camber:=0.
func become(what:String):
	if kind==what:return
	ready_shape(what)
	kind=what
	var m=Makes.kind(what)
	springs.fit(m)
	var shape=shapes[Kit.shape(what)]
	panels.wear(shape.skin)
	panels.cover.mesh=shape.get("cover")
	var z=m.seams
	panels.material.set_shader_parameter("seams",Vector4(z[0],z[1],z[2],z[3]))
	var d=m.door
	panels.material.set_shader_parameter("door",Vector4(d[0],d[1],d[2],d[3]))
	panels.material.set_shader_parameter("pillar",d[4])
	panels.material.set_shader_parameter("arch",Vector4(m.fore,m.aft,inner(m)+.03,0. if m.has("spec") and m.spec.get("bare",false) else (m.r+.05 if m.has("r") else ARCH)))
	panels.material.set_shader_parameter("axle",(m.r+.02 if m.has("r") else .47)+m.get("drop",0.))
	panels.material.set_shader_parameter("brow",m.get("brow",9.))
	var two=m.get("second",Color(m.spec.second) if m.has("spec") else (Color(m.proxy.second) if m.has("proxy") else BLACK))
	panels.material.set_shader_parameter("finish",m.get("finish",0))
	drop=m.get("drop",0.)
	camber=m.get("camber",0.)
	panels.material.set_shader_parameter("coat2",Vector3(two.r,two.g,two.b))
	high_wheel=shape.r
	contact.mesh=shape.contact
	for i in 4:
		wheels[i][1].mesh=shape.wheels[i]
		axles[i]=shape.axles[i]
	carry([])

# Shows the load in the bed: trunks lengthwise, tyres, and boxes and sacks for the rest.
func carry(things:Array):
	var logs=0
	var tyres=0
	var rest=0
	if Kit.base(kind)=="pickup":
		for i in things:
			if i.id=="log":logs+=i.n
			elif i.id=="tyre":tyres+=i.n
			else:rest+=1
	var look="" if logs+tyres+rest==0 else "%d %d %d"%[mini(logs,14),mini(tyres,3),mini(6,ceili(rest/2.))]
	if look==cargo_look:return
	cargo_look=look
	cargo.visible=look!=""
	if look=="":return
	var b=Batch.new()
	b.tag=Vector2(0.,.3)
	# Five, four, five: the rows lie in the gaps of the ones below.
	var top=0.
	for i in mini(logs,14):
		var row=0 if i<5 else (1 if i<9 else 2)
		var x=[(i-2)*.31,(i-6.5)*.31,(i-11)*.29][row]
		var c=Vector3(x,.99+.235*row,1.5+.05*sin(i*2.4))
		b.rod(c-Vector3(0,0,.98),c+Vector3(0,0,.98),.142,Color("80593c")*(.9+.05*(i%4)),8,.13)
		for e in [-1.,1.]:b.rod(c+Vector3(0,0,e*.97),c+Vector3(0,0,e*.99),.115,Color("d3a86f"),8,.115)
		top=.14+.235*(row+1)
	b.tag=Vector2(5.,.2)
	for i in mini(tyres,3):
		var c=Vector3(-.42,.92+top+.19*i,2.)
		b.rod(c+Vector3(0,-.09,0),c+Vector3(0,.09,0),.36,Color("2b2a2e"),14,.36)
		b.rod(c+Vector3(0,.085,0),c+Vector3(0,.1,0),.19,Color("a9a59d"),10,.19)
	for i in mini(6,ceili(rest/2.)):
		var c=Vector3([.42,-.36,.4,-.4,.04,.45][i],1.02+top,[.95,.98,1.55,1.5,1.25,2.12][i])
		if i%2==0:
			b.box(c,Vector3(.5,.38,.42),Color("a5804f"),Basis(Vector3.UP,.12*i-.1))
			b.box(c+Vector3(0,.2,0),Vector3(.52,.03,.12),Color("d8c79c"),Basis(Vector3.UP,.12*i-.1))
		else:
			b.rod(c-Vector3(0,.2,0),c+Vector3(0,.12,0),.25,Color("8d8a62"),8,.17)
			b.rod(c+Vector3(0,.1,0),c+Vector3(.02,.22,0),.06,Color("6f6a48"),6,.1)
	cargo.mesh=b.mesh()

# Two blades on the windscreen, going to and fro while it rains or snows and the engine runs.
# They always finish their stroke.
func wipe(dt:float,on:bool):
	if sweep<=0. and not on:
		for w in wipers:w.visible=false
		return
	if wipers.is_empty():
		var b=Batch.new()
		b.rod(Vector3.ZERO,Vector3(0,0,-.36),.018,TRIM.darkened(.35),4)
		b.box(Vector3(0,.012,-.34),Vector3(.04,.02,.46),TRIM.darkened(.2))
		var mesh=b.mesh()
		for i in 2:
			var w=MeshInstance3D.new()
			w.mesh=mesh
			w.material_override=mat
			w.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			body.add_child(w)
			wipers.append(w)
	sweep+=dt/1.15
	if sweep>=1.:sweep=sweep-1. if on else 0.
	var m=Makes.kind(kind)
	# The glass, from its lower edge to the roof.
	var low=Vector3(0,m.glass[0],m.glass[1])
	var up=Vector3(0,m.glass[2],m.glass[3])-low
	var n=Vector3.RIGHT.cross(up).normalized()
	if n.y<0.:n=-n
	var lay=Basis(Vector3.RIGHT,n,-up.normalized())
	if lay.determinant()<0.:lay=Basis(-Vector3.RIGHT,n,-up.normalized())
	var turn=1.38-1.5*(.5-.5*cos(sweep*TAU))
	for i in 2:
		wipers[i].visible=true
		wipers[i].transform=Transform3D(lay*Basis(Vector3.UP,turn),low+n*.03+up*.05+Vector3(-.62+.68*i,0,0)*(m.half.x-.12))

func rim(s:int,what:String)->ArrayMesh:
	var b=Batch.new()
	var w=.115 if what!="pickup" else .125
	b.rod(Vector3(-w,0,0),Vector3(w,0,0),.415,TYRE,20)
	b.rod(Vector3(s*w,0,0),Vector3(s*(w+.008),0,0),.27,TRIM,16)
	b.rod(Vector3(s*(w+.008),0,0),Vector3(s*(w+.013),0,0),.195,BLACK if what=="coupe" else TRIM.darkened(.25),14)
	if what=="coupe":
		for j in 5:
			var angle=TAU*j/5
			b.rod(Vector3(s*(w+.016),0,0),Vector3(s*(w+.016),.22*cos(angle),.22*sin(angle)),.024,TRIM,4)
	else:
		# Pressed steel with round holes, and nubs on the tread of the pickup.
		for j in 8:
			var angle=TAU*j/8
			b.rod(Vector3(s*(w+.01),.19*cos(angle),.19*sin(angle)),Vector3(s*(w+.017),.19*cos(angle),.19*sin(angle)),.032,BLACK,6)
		if what=="pickup":
			for j in 14:
				var angle=TAU*j/14
				b.box(Vector3(0,.413*cos(angle),.413*sin(angle)),Vector3(w*2.+.005,.03,.075),TYRE.lightened(.05),Basis(Vector3.RIGHT,angle))
	b.rod(Vector3(s*(w+.012),0,0),Vector3(s*(w+.03),0,0),.08,TRIM,8)
	return b.mesh()

# made: ölçüler önceden hazırsa; başka iş parçacığında ortak sözlüğe dokunulmaz.
func body_of(what:String,made=null):
	var b=Batch.new()
	var m=Makes.kind(what) if made==null else made
	var up=m.r+.02 if m.has("r") else .47
	var round_=m.r+.05 if m.has("r") else ARCH
	var deep=inner(m)
	# Tekerlekleri açıkta duran arabada çamurluk boşluğu yoktur.
	for s in ([] if m.has("spec") and m.spec.get("bare",false) else [-1,1]):
		for z in [-m.fore,m.aft]:b.rod(Vector3(s*(deep-.04),up,z),Vector3(s*deep,up,z),round_+(.03 if up+round_+.03<m.get("brow",9.) else 0.),HOLE,18)
	if m.has("spec"):
		Smith.new().build(b,m.spec)
		belly(b,m)
		return b
	var car=Kit.base(what)
	match car:
		"pickup":pickup(b,Kit.read(what))
		"van":van(b,Kit.read(what))
		_:coupe(b,Kit.read(what))
	if m.has("proxy"):Smith.new().add(b,m.proxy,ARCH,.47)
	cabin(b,m.door,m.half.x)
	belly(b,m)
	return b

# What it shows lying on its side or roof: the floor pan with its beams, sump and gearbox,
# the shaft to the rear axle, the exhaust and the tank.
const UNDER=Color("35302c")
const RUST=Color("5b4335")
func belly(b,m:Dictionary):
	var f:float=m.fore
	var a:float=m.aft
	var y=.335
	# Gövdesi tekerleklerin arasında kalan arabada dar bir taban: [yarı genişlik, ön, arka].
	if m.has("spec") and m.spec.has("pan"):
		var p=m.spec.pan
		y=Smith.on(m.spec.sill,0.)
		b.box(Vector3(0,y,(p[1]+p[2])*.5),Vector3(p[0]*2.,.03,p[2]-p[1]),UNDER)
		b.rod(Vector3(0,y-.02,p[1]+.2),Vector3(0,y-.02,p[2]-.2),.035,RUST,6)
		for z in [-f,a]:b.rod(Vector3(-m.stance[0]+.1,m.r,z),Vector3(m.stance[0]-.1,m.r,z),.03,RUST.darkened(.15),6)
		return
	# Dar gövdede taban da dardır.
	var slim=minf(1.,m.half.x*.96)
	b.box(Vector3(0,y,(m.rear-m.nose)*.5),Vector3(1.16,.03,m.rear+m.nose-.3),UNDER)
	b.box(Vector3(0,y,(a-f)*.5),Vector3(1.72*slim,.032,a+f-1.02),UNDER)
	for s in [-1,1]:
		b.box(Vector3(s*.47,y-.035,(a-f)*.5),Vector3(.08,.06,a+f+.7),RUST.darkened(.25))
		b.box(Vector3(s*.83*slim,y-.02,(a-f)*.5),Vector3(.07,.05,a+f-1.06),RUST.darkened(.1))
		b.rod(Vector3(s*.72*slim,.4,-f),Vector3(s*.2,.33,-f+.12),.032,RUST,5)
	for k in 3:b.box(Vector3(0,y-.03,lerpf(-f+.72,a-.72,k*.5)),Vector3(1.6*slim,.045,.09),RUST.darkened(.25))
	b.box(Vector3(0,y-.05,-f-.05),Vector3(.44,.13,.62),TRIM.darkened(.45))
	b.box(Vector3(0,y-.03,-f+.62),Vector3(.3,.12,.6),TRIM.darkened(.3))
	b.rod(Vector3(0,y-.02,-f+.9),Vector3(0,.38,a-.16),.042,TRIM.darkened(.35),6)
	b.rod(Vector3(-.74*slim,.4,a),Vector3(.74*slim,.4,a),.055,RUST.darkened(.15),6)
	b.box(Vector3(0,.39,a),Vector3(.3,.24,.3),RUST.darkened(.2))
	b.rod(Vector3(.29,y-.05,-f+.3),Vector3(.29,y-.05,a-.75),.033,RUST.lightened(.12),6)
	b.rod(Vector3(.29,y-.055,a-.95),Vector3(.29,y-.055,a-.35),.085,RUST.lightened(.05),8)
	b.rod(Vector3(.36,y-.03,a+.2),Vector3(.44,y-.02,m.rear-(.0 if m.has("spec") else -.05)),.033,RUST.lightened(.12),6)
	b.box(Vector3(-.22,y-.045,minf(a+.5,m.rear-.34)),Vector3(.62,.12,.42),UNDER.lightened(.12))

# Floor, front seats and wheel: seen while a door stands open.
func cabin(b,door:Array,half:float):
	var back=door[1]-.12
	b.box(Vector3(0,.44,(door[0]+back)*.5),Vector3(half*1.7,.04,back-door[0]+.3),HOLE)
	for s in [-1,1]:
		b.box(Vector3(s*.4,.6,back-.28),Vector3(.5,.18,.52),SEAT)
		b.box(Vector3(s*.4,.92,back+.02),Vector3(.48,.66,.13),SEAT,Basis(Vector3.RIGHT,.16))
	b.rod(Vector3(-.4,1.1,door[0]+.28),Vector3(-.4,1.12,door[0]+.31),.17,BLACK,10)

func coupe(b,build:={}):
	loft(b,[ring(.35,.87,2.23,2.22,.19),ring(.56,.982,2.36,2.31,.12),ring(.89,.99,2.32,2.29,.1),ring(1.02,.91,2.18,2.19,.12)],PAINT)
	loft(b,[ring(1.019,.902,1.13,1.52,.06),ring(1.535,.742,.54,1.03,.089)],GLASS)
	loft(b,[ring(1.515,.774,.57,1.07,.094),ring(1.59,.708,.506,1.004,.13)],PAINT)
	for s in [-1,1]:
		b.rod(Vector3(s*.88,1.025,-1.106),Vector3(s*.732,1.54,-.53),.042,PAINT,5)
		b.rod(Vector3(s*.86,1.04,1.455),Vector3(s*.736,1.54,.99),.097,PAINT,6)
		b.rod(Vector3(s*.91,1.016,.41),Vector3(s*.749,1.529,.39),.038,BLACK,5)
		b.box(Vector3(s*1.004,.64,.02),Vector3(.025,.076,4.32),BLACK)
		b.box(Vector3(s*1.003,.85,.32),Vector3(.03,.052,.234),BLACK)
		b.box(Vector3(s*1.006,1.09,-.792),Vector3(.245,.122,.115),BLACK)
		b.box(Vector3(s*.62,.772,-2.355),Vector3(.55,.211,.06),Color("fff5ce"))
		b.box(Vector3(s*.643,.785,2.323),Vector3(.502,.196,.056),Color("dc3623"))
		b.box(Vector3(s*.612,1.026,-1.68),Vector3(.057,.01,.95),Color("56382a"))
		for j in 4:b.box(Vector3(s*.291,1.038,-1.49-.088*j),Vector3(.35,.025,.055),BLACK)
		if not build.has("number"):b.rod(Vector3(s*1.02,.79,-.21),Vector3(s*1.035,.79,-.21),.226,Color("cb421e"),18)
	b.box(Vector3(0,.743,-2.357),Vector3(.785,.248,.059),BLACK)
	b.box(Vector3(0,.539,-2.361),Vector3(1.94,.138,.106),BLACK)
	for s in [-1,1]:lamp(b,Vector3(s*.42,.47,-2.42))
	signals(b,[Vector3(.92,.772,-2.29),Vector3(.17,.2,.2)],[Vector3(.93,.785,2.255),Vector3(.15,.2,.19)],Vector3(.998,.77,-1.98))
	b.box(Vector3(0,.557,2.34),Vector3(1.931,.139,.11),BLACK)
	if not build.has("text"):b.box(Vector3(0,.785,2.329),Vector3(.475,.16,.027),Color("edad45"))
	if not build.has("wing"):b.box(Vector3(0,1.074,2.132),Vector3(1.818,.093,.168),BLACK)
	b.box(Vector3(0,1.035,-1.634),Vector3(.14,.02,1.057),Color("bf3b20"))
	b.box(Vector3(0,1.602,.685),Vector3(.46,.055,.219),PAINT)
	b.box(Vector3(0,1.609,.57),Vector3(.358,.042,.045),BLACK)

# Turn signals: one round each front corner, one beside each tail lamp, a small one on the
# wing. front, rear: middle and size on the right hand side.
func signals(b,front:Array,rear:Array,wing:Vector3):
	for s in [-1,1]:
		var side=Vector3(s,1,1)
		b.box(front[0]*side,front[1],SIGNAL)
		b.box(rear[0]*side,rear[1],SIGNAL)
		b.box(wing*side,Vector3(.03,.05,.13),SIGNAL)

# A round fog lamp under the bumper. car.gdshader knows its glass by the colour.
func lamp(b,at:Vector3):
	b.rod(at+Vector3(0,0,.06),at,.088,BLACK,10,.1)
	b.rod(at,at-Vector3(0,0,.015),.078,Color("f2d27a"),10)

# A single cab with an open bed. FRONT is towards -Z.
func pickup(b,build:={}):
	var m_aft:float=Makes.KINDS.pickup.aft
	loft(b,[ring(.42,.9,2.44,.52,.15),ring(.62,1.,2.54,.52,.1),ring(1.02,1.005,2.52,.52,.08),ring(1.16,.94,2.4,.52,.12)],PAINT)
	loft(b,[ring(1.155,.93,1.24,.44,.06),ring(1.72,.78,.72,.34,.08)],GLASS)
	loft(b,[ring(1.705,.81,.76,.38,.09),ring(1.79,.74,.67,.31,.13)],PAINT)
	# The bed: floor, sides with ribs, tail gate.
	b.box(Vector3(0,.66,1.5),Vector3(1.78,.3,2.06),BLACK)
	b.box(Vector3(0,.815,1.5),Vector3(1.76,.03,2.02),Color("5b5650"))
	for i in 6:b.box(Vector3(-.7+.28*i,.835,1.5),Vector3(.09,.02,2.),Color("6d675f"))
	b.box(Vector3(0,1.02,.5),Vector3(1.9,.42,.07),PAINT)
	b.box(Vector3(0,.92,2.5),Vector3(1.9,.52,.08),PAINT)
	b.box(Vector3(0,1.0,2.545),Vector3(1.1,.2,.02),PAINT)
	for s in [-1,1]:
		b.box(Vector3(s*.965,.92,1.5),Vector3(.1,.56,2.08),PAINT)
		b.box(Vector3(s*.965,1.215,1.5),Vector3(.13,.04,2.1),BLACK)
		for i in 4:b.box(Vector3(s*.905,1.,.8+.45*i),Vector3(.03,.36,.06),PAINT)
		b.rod(Vector3(s*.91,1.16,-1.2),Vector3(s*.77,1.72,-.7),.045,PAINT,5)
		b.rod(Vector3(s*.91,1.16,.4),Vector3(s*.77,1.72,.31),.07,PAINT,6)
		b.box(Vector3(s*1.008,.9,.14),Vector3(.03,.05,.2),BLACK)
		b.box(Vector3(s*1.06,1.24,-.95),Vector3(.24,.2,.1),BLACK)
		b.box(Vector3(s*1.012,.62,-.5),Vector3(.03,.09,2.),BLACK)
		b.box(Vector3(s*.7,.95,-2.525),Vector3(.38,.24,.06),Color("fff5ce"))
		b.box(Vector3(s*.72,.93,2.535),Vector3(.22,.4,.06),Color("dc3623"))
		# The wheel housings in the bed.
		b.box(Vector3(s*.74,.91,m_aft),Vector3(.38,.2,.84),PAINT.darkened(.12))
		# Roll bar behind the cab.
		b.rod(Vector3(s*.82,1.2,.62),Vector3(s*.72,1.78,.62),.045,BLACK,6)
	b.rod(Vector3(-.72,1.78,.62),Vector3(.72,1.78,.62),.045,BLACK,6)
	b.box(Vector3(0,.95,-2.53),Vector3(.98,.24,.05),BLACK)
	for i in 3:b.box(Vector3(0,.88+.07*i,-2.56),Vector3(.94,.02,.02),TRIM)
	b.box(Vector3(0,.6,-2.55),Vector3(1.98,.19,.14),TRIM.darkened(.3))
	for s in [-1,1]:lamp(b,Vector3(s*.5,.63,-2.63))
	signals(b,[Vector3(.95,.95,-2.47),Vector3(.13,.23,.17)],[Vector3(.92,.93,2.52),Vector3(.15,.26,.1)],Vector3(1.01,.93,-2.2))
	b.box(Vector3(0,.56,2.56),Vector3(1.8,.14,.12),TRIM.darkened(.3))
	if not build.has("text"):b.box(Vector3(0,.74,2.55),Vector3(.44,.13,.02),Color("edad45"))
	b.box(Vector3(0,1.185,-1.86),Vector3(1.1,.05,.8),PAINT)

# A small bus: high, with a short nose and windows all round.
func van(b,build:={}):
	loft(b,[ring(.36,.92,2.6,2.64,.17),ring(.58,1.03,2.7,2.7,.12),ring(1.1,1.03,2.66,2.7,.12),ring(1.24,1.,2.42,2.68,.12)],PAINT)
	loft(b,[ring(1.235,.985,2.3,2.64,.1),ring(1.86,.92,1.72,2.56,.1)],GLASS)
	loft(b,[ring(1.85,.94,1.76,2.6,.12),ring(2.12,.88,1.5,2.54,.16),ring(2.2,.76,1.34,2.4,.2)],PAINT)
	for s in [-1,1]:
		b.rod(Vector3(s*.95,1.24,-2.24),Vector3(s*.9,1.88,-1.7),.055,PAINT,5)
		for z in [-1.3,-.36,.62,1.6]:b.rod(Vector3(s*.985,1.22,z),Vector3(s*.925,1.88,z),.05,PAINT,5)
		b.rod(Vector3(s*.93,1.24,2.6),Vector3(s*.87,1.88,2.52),.1,PAINT,6)
		b.box(Vector3(s*1.037,.84,.2),Vector3(.02,.17,4.5),STRIPE)
		b.box(Vector3(s*1.04,.6,.05),Vector3(.02,.07,2.5),BLACK)
		b.box(Vector3(s*1.045,1.05,-1.2),Vector3(.03,.05,.2),BLACK)
		b.box(Vector3(s*1.12,1.36,-1.98),Vector3(.16,.32,.1),BLACK)
		b.box(Vector3(s*.72,.86,-2.69),Vector3(.4,.26,.06),Color("fff5ce"))
		b.box(Vector3(s*.86,1.0,2.69),Vector3(.2,.46,.06),Color("dc3623"))
		b.rod(Vector3(s*.7,2.24,-1.),Vector3(s*.7,2.24,2.),.03,TRIM,5)
	# The sliding door on the right.
	for z in [-1.3,-.36]:b.box(Vector3(1.036,.9,z),Vector3(.02,.7,.025),BLACK)
	b.box(Vector3(1.036,1.16,.5),Vector3(.02,.04,1.7),BLACK)
	for z in [-.9,.4,1.7]:b.box(Vector3(0,2.25,z),Vector3(1.5,.03,.07),TRIM)
	b.box(Vector3(0,.86,-2.69),Vector3(.98,.2,.05),BLACK)
	b.box(Vector3(0,.55,-2.7),Vector3(2.,.2,.12),BLACK)
	b.box(Vector3(0,.55,2.7),Vector3(1.98,.18,.12),BLACK)
	if not build.has("text"):b.box(Vector3(0,.8,2.71),Vector3(.44,.13,.02),Color("edad45"))
	b.box(Vector3(0,1.5,2.63),Vector3(.05,.62,.03),PAINT)
	signals(b,[Vector3(.975,.86,-2.61),Vector3(.13,.25,.17)],[Vector3(.86,1.32,2.69),Vector3(.2,.16,.06)],Vector3(1.035,1.,-2.3))

# Another one for a car standing by: the same meshes, its own dents and paint.
func copy(of):
	mat=of.mat
	contact.material_override=of.contact.material_override
	frame()
	panels.share(of.panels,body)
	become("coupe")

# Its colour, how dull and rusty it has become 0..1, sunken corners and missing wheels.
func dress(col:Color,dust:float,low:Array,bare:=[]):
	panels.material.set_shader_parameter("coat",Vector3(col.r,col.g,col.b))
	panels.material.set_shader_parameter("dust",dust)
	sag=low
	for i in 4:wheels[i][0].visible=bare.is_empty() or not bare[i]

# Stands there lying on its side or roof.
func lay(p:Vector2,yaw:float,angle:float):
	pose(p,yaw,0.,0.,0.,0.,.01,true)
	springs.spill.lay(p,yaw,angle,high+Flyover.STEP_UP)
	pose(p,yaw,0.,0.,0.,0.,.001,false,0.,0.,false,springs)

# from: the springs of the sim; without them the car stands or rolls on its own.
var springs=preload("res://drive/springs.gd").new()
# How high the deck is that it stands on; -INF on the ground.
var high:=-INF
func pose(p:Vector2,yaw:float,steer:float,v:float,acc:float,lateral:float,dt:float,instant:=false,powder:=0.,wheelspin:=0.,locked:=false,from=null):
	var s=springs if from==null else from
	if from==null:
		for i in 4:s.low[i]=sag[i]+.088*powder
		if instant:s.settle(p,yaw,high+Flyover.STEP_UP)
		else:s.step(dt,p,yaw,v,Vector2(acc,lateral))
	for i in 4:marks[i]=p+axles[i].rotated(yaw)
	tilt=s.tilt
	roll=s.roll
	var stand=s.y
	body.position=Vector3.ZERO
	var spilt=s.spill.over()
	if spilt:
		# It turns round its weight, which is where the sim has it.
		tilt=s.spill.tilt
		roll=s.spill.roll
		stand=Flyover.y(p,s.spill.high+.6)
		body.position=Vector3(sin(roll)*s.spill.tall,s.spill.high-cos(roll)*s.spill.tall-stand,0.)
	if drop!=0. and not spilt:body.position.y-=drop
	position=Vector3(p.x,stand,p.y)
	rotation.y=-yaw
	body.rotation=Vector3(tilt,0,roll)
	# The shadow under it lies on the ground, whatever the body does.
	var ground=(s.ground[0]+s.ground[1]+s.ground[2]+s.ground[3])*.25
	contact.rotation=Vector3(atan((s.ground[0]+s.ground[2]-s.ground[1]-s.ground[3])/(2.*(axles[1].y-axles[0].y))),0,atan((s.ground[2]+s.ground[3]-s.ground[0]-s.ground[1])/(4.*axles[2].x)))
	contact.position.y=ground-s.y+.075
	contact.visible=(not spilt or cos(roll)>.88) and s.y-ground<1.1 and s.y-ground>-.3
	spin=fmod(spin-v*dt/.415,TAU)
	if not locked:rear_spin=fmod(rear_spin-(v+signf(v)*wheelspin*4.)*dt/.415,TAU)
	for i in 4:
		# A wheel moves in its arch and nowhere else.
		wheels[i][0].position=body.position+body.basis*Vector3(axles[i].x,(-s.DOWN*.8 if spilt else s.travel[i])+high_wheel+.002+(0. if spilt else drop),axles[i].y)
		wheels[i][0].rotation.y=-steer*lerpf(.49,.295,smoothstep(3.,15.,absf(v))) if i%2==0 else 0.
		wheels[i][0].rotation.y+=panels.toe[i]
		wheels[i][0].rotation.z=roll+panels.toe[i]*.75+(camber*(1. if i%2==0 else .6)*(-1. if i<2 else 1.) if camber!=0. else 0.)
		wheels[i][1].rotation.x=spin if i%2==0 else rear_spin
