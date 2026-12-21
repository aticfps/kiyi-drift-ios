extends Node3D
const L=preload("res://world/land.gd")
const MAX_PUFF=496
const WIDTH=.235
var shadow:=MultiMesh.new()
var smoke:=MultiMesh.new()
var rng:=RandomNumberGenerator.new()
var clouds=[]
var trail=MeshInstance3D.new()
var ruts=ShaderMaterial.new()
var retired=[]
var strip=[]
var last:Vector2
var last_wheels=[]
var last_yaw=0.
var meter=0.


var elapsed=0.
var made=0
var mark_count=0

func _ready():
	rng.seed=939
	var base=MultiMeshInstance3D.new()
	var disk=PlaneMesh.new()
	disk.size=Vector2.ONE
	var shade=ShaderMaterial.new()
	shade.shader=preload("res://drive/soft.gdshader")
	shade.render_priority=-1
	disk.material=shade
	shadow.transform_format=MultiMesh.TRANSFORM_3D
	shadow.use_colors=true
	shadow.mesh=disk
	shadow.instance_count=MAX_PUFF
	shadow.visible_instance_count=0
	base.multimesh=shadow
	base.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(base)
	var node=MultiMeshInstance3D.new()
	var quad=QuadMesh.new()
	quad.size=Vector2.ONE
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://drive/dust.gdshader")
	mat.set_shader_parameter("tex",preload("res://art/plume.png"))
	quad.material=mat
	smoke.transform_format=MultiMesh.TRANSFORM_3D
	smoke.use_colors=true
	smoke.mesh=quad
	smoke.instance_count=MAX_PUFF
	smoke.visible_instance_count=0
	node.multimesh=smoke
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	ruts.shader=preload("res://drive/ruts.gdshader")
	ruts.render_priority=-2
	trail.material_override=ruts
	trail.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(trail)
	physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF

func clear():
	for o in retired:o.queue_free()
	retired.clear()
	trail.mesh=null
	strip.clear()
	last_wheels.clear()
	clouds.clear()
	smoke.visible_instance_count=0

func stamp(wheels:Array,angle:float):
	var row=[]
	for i in 4:
		var pt=wheels[i]
		var dir=Vector2.RIGHT.rotated(angle)
		if not strip.is_empty():
			var line:Vector2=pt-last_wheels[i]
			if line.length()>.02:
				dir=line.normalized().orthogonal()
				if dir.dot(strip.back()[i][2])<0:dir=-dir
				dir=(dir+strip.back()[i][2]).normalized()
		row.append([L.xyz(pt-dir*WIDTH,.043),L.xyz(pt+dir*WIDTH,.043),dir,meter])
	strip.append(row)
	mark_count+=1
	if strip.size()<2:return
	var mesh=ImmediateMesh.new()
	for i in 4:
		mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for seg in strip:
			for k in 2:
				mesh.surface_set_uv(Vector2(k,seg[i][3]))
				mesh.surface_add_vertex(seg[i][k])
		mesh.surface_end()
	trail.mesh=mesh
	if strip.size()>=33:seal()

func seal():
	if trail.mesh:
		var m=MeshInstance3D.new()
		m.mesh=trail.mesh
		m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.material_override=ruts
		add_child(m)
		retired.append(m)
		if retired.size()>54:retired.pop_front().queue_free()
		trail.mesh=null
	if not strip.is_empty():strip=[strip.back()]

func tick(dt:float,car,sim,gas:float):
	elapsed+=dt
	var speed=sim.v.length()
	var length=last.distance_to(sim.p)
	if last_wheels.is_empty():
		last=sim.p
		last_wheels=car.marks.duplicate()
		return
	if length<.22 and abs(angle_difference(last_yaw,sim.yaw))<.107:return
	meter+=length
	if L.dist(sim.p)>.82:
		stamp(car.marks,sim.yaw)
	elif not strip.is_empty():
		seal()
		strip.clear()
	var wet=sim.wet
	var k=clampf(.24+speed*.023+sim.slip*.71+maxf(gas,0)*.12,.2,1.)
	if speed>1.05:
		for i in [1,3]:
			var pt=car.marks[i]
			var out=Vector2.RIGHT.rotated(sim.yaw)*(1 if i==3 else -1)
			var back=Vector2.DOWN.rotated(sim.yaw)*sign(sim.forward_speed)
			var fly:Vector2=back*rng.randf_range(1.8,4.5)+out*rng.randf_range(.12,1.35)-out*sim.v.dot(out)*.36
			var start=L.xyz(pt+back*.24,.22)
			wet=maxf(1.-smoothstep(-.12,1.,L.dist(pt)),L.snow(pt,sim.winter))
			var life=rng.randf_range(1.15,1.85)*(.83+k*.74)*(1.-.67*wet)
			var size=rng.randf_range(.84,1.3)*k
			var a=smoothstep(.6,7.,speed)*(.52+.56*k)
			clouds.append([start,Vector3(fly.x,0,fly.y),elapsed,life,size,a,rng.randf(),wet])
			made+=1
			if clouds.size()>MAX_PUFF:clouds.pop_front()
	last=sim.p
	last_yaw=sim.yaw
	last_wheels=car.marks.duplicate()

func draw_puffs():
	var i=0
	while not clouds.is_empty() and elapsed-clouds[0][2]>clouds[0][3]:clouds.pop_front()
	for c in clouds:
		var t:float=elapsed-c[2]
		var age:float=t/c[3]
		if age>=1.:continue
		var size:float=(.74+3.74*sqrt(age)+2.86*age)*c[4]
		var p:Vector3=c[0]+c[1]*(1.-exp(-t*2.9))*.34+Vector3(.61,0,-.16)*t*age
		p.y+=.156*size+.45*age+c[7]*sin(age*PI)*.45
		var power:float=c[5]*pow(1.-age,1.18)
		var low:Vector3=c[0].lerp(p,.36)+Vector3(-.25,.0,.75)*(.45+age)
		low.y=c[0].y-.08
		shadow.set_instance_transform(i,Transform3D(Basis.from_scale(Vector3(size*1.31,1.,size*1.48)),low))
		shadow.set_instance_color(i,Color(1.,1.,1.,.105*power*(1.-c[7])))
		smoke.set_instance_transform(i,Transform3D(Basis.from_scale(Vector3(size,size*.82,1.)),p))
		smoke.set_instance_color(i,Color(age,c[7],.28+.44*c[6]+.18*age,power))
		i+=1
	shadow.visible_instance_count=i
	smoke.visible_instance_count=i
