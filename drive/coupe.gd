extends Node3D
const Batch=preload("res://world/batch.gd")
const L=preload("res://world/land.gd")
const PAINT=Color("fff8e9")
const TYRE=Color("201d21")
const GLASS=Color("26303b")
const BLACK=Color("272328")
const TRIM=Color("a89c91")
var panels=preload("res://drive/panels.gd").new()
var contact=MeshInstance3D.new()
var body:Node3D
var wheels=[]
var spin:=0.
var compression:=0.
var tilt:=0.
var rear_spin:=0.
var tilt_rate:=0.
var roll_rate:=0.
var roll:=0.
var marks:Array[Vector2]=[]
var axles:Array[Vector2]=[]
var heights=[]
# How far each corner has sunk on a flat tyre, in metres.
var sag:=[0.,0.,0.,0.]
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

func build(mat):
	var plane=PlaneMesh.new()
	plane.size=Vector2(3.01,5.83)
	var occlusion=ShaderMaterial.new()
	occlusion.shader=preload("res://drive/contact.gdshader")
	occlusion.render_priority=-1
	contact.mesh=plane
	contact.material_override=occlusion
	contact.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(contact)
	body=Node3D.new()
	add_child(body)
	var b=Batch.new()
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
		b.rod(Vector3(s*1.02,.79,-.21),Vector3(s*1.035,.79,-.21),.226,Color("cb421e"),18)
		for z in [-1.46,1.42]:
			b.rod(Vector3(s*.94,.47,z),Vector3(s*1.008,.47,z),.469,TYRE,18)
			var wheel=Node3D.new()
			add_child(wheel)
			var rim=Batch.new()
			rim.rod(Vector3(-.16,0,0),Vector3(.16,0,0),.415,TYRE,20)
			rim.rod(Vector3(s*.16,0,0),Vector3(s*.173,0,0),.256,TRIM,16)
			rim.rod(Vector3(s*.173,0,0),Vector3(s*.181,0,0),.185,BLACK,14)
			for j in 5:
				var angle=TAU*j/5
				rim.rod(Vector3(s*.19,0,0),Vector3(s*.19,.217*cos(angle),.217*sin(angle)),.027,TRIM,4)
			rim.rod(Vector3(s*.18,0,0),Vector3(s*.205,0,0),.086,TRIM,8)
			var disc=rim.put(wheel,mat)
			wheels.append([wheel,disc])
			axles.append(Vector2(s*.953,z))
			marks.append(Vector2.ZERO)
			heights.append(0.)
	b.box(Vector3(0,.743,-2.357),Vector3(.785,.248,.059),BLACK)
	b.box(Vector3(0,.539,-2.361),Vector3(1.94,.138,.106),BLACK)
	b.box(Vector3(0,.557,2.34),Vector3(1.931,.139,.11),BLACK)
	b.box(Vector3(0,.785,2.329),Vector3(.475,.16,.027),Color("edad45"))
	b.box(Vector3(0,1.074,2.132),Vector3(1.818,.093,.168),BLACK)
	b.box(Vector3(0,1.035,-1.634),Vector3(.14,.02,1.057),Color("bf3b20"))
	b.box(Vector3(0,1.602,.685),Vector3(.46,.055,.219),PAINT)
	b.box(Vector3(0,1.609,.57),Vector3(.358,.042,.045),BLACK)
	panels.setup(b,body,mat)

# Another one like it for a car standing by: the same meshes, its own dents and paint.
func copy(of):
	contact.mesh=of.contact.mesh
	contact.material_override=of.contact.material_override
	contact.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(contact)
	body=Node3D.new()
	add_child(body)
	panels.share(of.panels,body)
	for w in of.wheels:
		var wheel=Node3D.new()
		add_child(wheel)
		var disc=MeshInstance3D.new()
		disc.mesh=w[1].mesh
		disc.material_override=w[1].material_override
		wheel.add_child(disc)
		wheels.append([wheel,disc])
	axles=of.axles.duplicate()
	marks=of.marks.duplicate()
	heights=of.heights.duplicate()

# Its colour, how dull and rusty it has become 0..1, sunken corners and missing wheels.
func dress(col:Color,dust:float,low:Array,bare:=[]):
	panels.material.set_shader_parameter("coat",Vector3(col.r,col.g,col.b))
	panels.material.set_shader_parameter("dust",dust)
	sag=low
	for i in 4:wheels[i][0].visible=bare.is_empty() or not bare[i]

func pose(p:Vector2,yaw:float,steer:float,v:float,acc:float,lateral:float,dt:float,instant:=false,powder:=0.,wheelspin:=0.,locked:=false,air:=0.,landed:=0.):
	var mean=0.
	for i in 4:
		marks[i]=p+axles[i].rotated(yaw)
		heights[i]=L.y(marks[i])-.088*powder-sag[i]
		mean+=heights[i]*.25
	var pitch=atan((heights[0]+heights[2]-heights[1]-heights[3])/5.76)
	var bank=atan((heights[2]+heights[3]-heights[0]-heights[1])/3.812)
	# Off the ground the body keeps its attitude instead of following the terrain.
	var aloft=smoothstep(.04,.3,air)
	pitch=lerpf(pitch,tilt,aloft)
	bank=lerpf(bank,roll,aloft)
	var k=1. if instant else 1.-exp(-dt*10.)
	if instant:
		tilt_rate=0.
		roll_rate=0.
		tilt=pitch
		roll=bank
	else:
		tilt_rate-=landed*.5
		tilt_rate+=((pitch+acc*.0048-tilt)*164.-tilt_rate*18.)*dt
		roll_rate+=((bank+lateral*.0065-roll)*123.-roll_rate*14.)*dt
		tilt+=dt*tilt_rate
		roll+=dt*roll_rate
	compression=mean if instant else move_toward(lerpf(compression,mean,k),mean,dt*1.45)
	if landed>0.:compression-=minf(.06,landed*.015)
	compression=clampf(compression,mean-.064,mean+.14)
	position=Vector3(p.x,compression+air,p.y)
	rotation.y=-yaw
	body.rotation=Vector3(tilt,0,roll)
	contact.rotation=Vector3(pitch,0,bank)
	contact.position.y=L.y(p)-compression-air+.075
	spin=fmod(spin-v*dt/.415,TAU)
	if not locked:rear_spin=fmod(rear_spin-(v+signf(v)*wheelspin*4.)*dt/.415,TAU)
	for i in 4:
		wheels[i][0].position=Vector3(axles[i].x,maxf(heights[i]-compression-air,-.16)+.417,axles[i].y)
		wheels[i][0].rotation.y=-steer*lerpf(.49,.295,smoothstep(3.,15.,absf(v))) if i%2==0 else 0.
		wheels[i][0].rotation.y+=panels.toe[i]
		wheels[i][0].rotation.z=panels.toe[i]*.75
		wheels[i][1].rotation.x=spin if i%2==0 else rear_spin
