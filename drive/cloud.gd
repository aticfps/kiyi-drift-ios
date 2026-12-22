extends Node3D
const L=preload("res://world/land.gd")
const MAX_PUFF=352
const WIDTH=.235
const MAX_ICE=160
const POWDER=1.
# Dark engine smoke shares the puff draw call; see dust.gdshader.
const SMOKE=.62
# Breath in the cold, exhaust, rubber that burns on asphalt.
const VAPOUR=.7
var next_breath:=0.
# How wet the road is, 0..1.
var damp:=0.
var owed:=0.
var earth:=0.
var ice=MultiMesh.new()
var flakes=[]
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
var pending=false
var smoke_buf=PackedFloat32Array()
var shadow_buf=PackedFloat32Array()
var ice_buf=PackedFloat32Array()

func _ready():
	rng.seed=939
	var chips=MultiMeshInstance3D.new()
	var crystal=BoxMesh.new()
	var frost=StandardMaterial3D.new()
	frost.albedo_color=Color("d6e9ff")
	frost.roughness=1.
	crystal.material=frost
	ice.transform_format=MultiMesh.TRANSFORM_3D
	ice.mesh=crystal
	ice.instance_count=MAX_ICE
	ice.visible_instance_count=0
	chips.multimesh=ice
	chips.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(chips)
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
	smoke_buf.resize(MAX_PUFF*16)
	shadow_buf.resize(MAX_PUFF*16)
	ice_buf.resize(MAX_ICE*12)

# One speck of each instanced effect, so their shaders are ready before the first use.
func warm(parent:Node3D):
	for source in [ice,shadow,smoke]:
		var one=MultiMesh.new()
		one.transform_format=MultiMesh.TRANSFORM_3D
		one.use_colors=source.use_colors
		one.mesh=source.mesh
		one.instance_count=1
		one.set_instance_transform(0,Transform3D(Basis.from_scale(Vector3.ONE*.0005),Vector3.ZERO))
		var node=MultiMeshInstance3D.new()
		node.multimesh=one
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(node)

func clear():
	for o in retired:o.queue_free()
	retired.clear()
	trail.mesh=null
	pending=false
	strip.clear()
	last_wheels.clear()
	clouds.clear()
	flakes.clear()
	ice.visible_instance_count=0
	shadow.visible_instance_count=0
	smoke.visible_instance_count=0

func stamp(wheels:Array,angle:float,amount:float):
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
		row.append([L.xyz(pt-dir*WIDTH,.043),L.xyz(pt+dir*WIDTH,.043),dir,meter,amount])
	strip.append(row)
	mark_count+=1
	if strip.size()<2:return
	pending=true
	if strip.size()>=33:seal()

# All four wheel ribbons share one surface, so each sealed stretch is one draw call.
# The open ribbon is rebuilt at most once per rendered frame.
func flush():
	if not pending:return
	pending=false
	var verts=PackedVector3Array()
	var colors=PackedColorArray()
	var uvs=PackedVector2Array()
	var index=PackedInt32Array()
	var rows=strip.size()
	for i in 4:
		var first=verts.size()
		for seg in strip:
			for k in 2:
				verts.append(seg[i][k])
				colors.append(Color(1.,1.,1.,seg[i][4]))
				uvs.append(Vector2(k,seg[i][3]))
		for j in range(1,rows):
			var a=first+(j-1)*2
			index.append_array([a,a+1,a+2,a+1,a+3,a+2])
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=verts
	arrays[Mesh.ARRAY_COLOR]=colors
	arrays[Mesh.ARRAY_TEX_UV]=uvs
	arrays[Mesh.ARRAY_INDEX]=index
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	trail.mesh=mesh

func seal():
	flush()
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

func puff(at:Vector3,way:Vector3,life:float,size:float,power:float,what:=VAPOUR):
	clouds.append([at,way,elapsed,life,size,power,rng.randf(),what])
	if clouds.size()>MAX_PUFF:clouds.pop_front()

# Something heavy comes down.
func settle(p:Vector2):
	for i in 7:
		var way=Vector2.from_angle(TAU*i/7.+rng.randf()*.6)
		var at=p+way*rng.randf_range(.7,1.6)
		clouds.append([L.xyz(at,.2),Vector3(way.x,.2,way.y)*rng.randf_range(.7,1.5),elapsed,rng.randf_range(.8,1.4),rng.randf_range(.5,.9),.45,rng.randf(),0.])
		if clouds.size()>MAX_PUFF:clouds.pop_front()

# The tracks stay where they are when he leaves the car.
func leave():
	seal()
	strip.clear()
	last_wheels.clear()

# Who breathes in the cold. degrees: the air right here.
func breathe(dt:float,game,degrees:float):
	if not game.walker.active:return
	elapsed+=dt
	var cold=smoothstep(8.,-5.,degrees)
	next_breath-=dt
	if cold<=0. or next_breath>0.:return
	var walker=game.walker
	var hard=clampf(walker.motion.winded+(.5 if walker.going>3. else 0.),0.,1.)
	next_breath=lerpf(3.3,1.1,hard)*rng.randf_range(.9,1.1)
	if not (game.life.hidden() or walker.swims and walker.lift<-.5):exhale(walker.hero.p,walker.hero.aim,(1.6 if walker.motion.stance=="" else 1.)+walker.lift,cold*(.6+.4*hard))
	# The living breathe; the dead do not.
	if game.life.on:
		for z in game.life.folk.list:
			if z.p.distance_squared_to(walker.hero.p)<400. and z.mood!="dead":exhale(z.p,Vector2.UP.rotated(-z.yaw),1.6,cold*.6)

func exhale(p:Vector2,aim:Vector2,high:float,power:float):
	for k in 2:puff(L.xyz(p+aim*(.2+.08*k),high),Vector3(aim.x,-.1,aim.y)*(1.1+.5*k),1.2+.3*k,.11,.85*power)

# From the pipe at the back: steam in the cold, a grey breath of oil when he steps on it.
func exhaust(dt:float,car,sim,gas:float,degrees:float):
	if sim.power<=0. or sim.flying:return
	var cold=smoothstep(12.,-4.,degrees)
	var rate=(4.5+3.*gas)*cold+gas*1.6*(1.-cold)+3.*sim.engine*gas
	owed+=dt*rate
	if owed<1.:return
	owed=fmod(owed,1.)
	var back=Vector2.DOWN.rotated(sim.yaw)
	var at=sim.p+back*(sim.body.y+.05)+back.orthogonal()*-.55
	var way=back*(1.2+1.8*gas)+sim.v*.35
	puff(L.xyz(at,.32),Vector3(way.x,0.,way.y),lerpf(.6,1.5,cold),rng.randf_range(.13,.2)*(.7+.6*cold),lerpf(.16,.42,cold)*(1.-.5*smoothstep(4.,16.,sim.v.length())),VAPOUR if cold>.25 else SMOKE)

func tick(dt:float,car,sim,gas:float):
	elapsed+=dt
	# A badly hit engine smokes from under the bonnet, more when it misfires.
	if sim.engine>.4 and rng.randf()<dt*(6.+(10. if sim.misfire else 0.))*sim.engine:
		var hood=sim.p+Vector2.UP.rotated(sim.yaw)*1.5
		clouds.append([L.xyz(hood,1.),Vector3(sim.v.x,0.,sim.v.y)*.5,elapsed,rng.randf_range(1.3,2.1),rng.randf_range(.6,.95),.95*sim.engine,rng.randf(),SMOKE])
		if clouds.size()>MAX_PUFF:clouds.pop_front()
	var ground=L.ground_weights(sim.p)
	earth=lerpf(earth,1.-ground[L.SAND],1.-exp(-dt*2.))
	smoke.mesh.material.set_shader_parameter("earth",earth)
	var speed=sim.v.length()
	var length=last.distance_to(sim.p)
	if last_wheels.is_empty():
		last=sim.p
		last_wheels=car.marks.duplicate()
		return
	if length<.22 and abs(angle_difference(last_yaw,sim.yaw))<.107:return
	meter+=length
	# The deck of a bridge holds no sand, whatever road leads to it.
	var paving=(1. if L.on_bridge(sim.p) else ground[L.PAVING])*(1.-sim.frost)
	if L.drive_dist(sim.p)>.82 and sim.frost<.96 and not sim.flying:
		stamp(car.marks,sim.yaw,(1.-smoothstep(.03,.3,sim.frost))*(1.-paving))
	elif not strip.is_empty():
		seal()
		strip.clear()
	var wet=sim.wet
	var k=clampf(.24+speed*.023+sim.slip*.71+maxf(gas,0)*.12,.2,1.)
	if speed>1.05 and not sim.flying:
		for i in 4:
			var pt=car.marks[i]
			var out=Vector2.RIGHT.rotated(sim.yaw)*(1 if i>=2 else -1)
			var back=Vector2.DOWN.rotated(sim.yaw)*sign(sim.forward_speed)
			if sim.frost>.04:emit_snow(pt,out,back,sim,i%2==0)
			if i%2==0 or sim.frost>.6:continue
			# Rubber smokes on dry asphalt when the wheels slide or spin.
			var burn=clampf(sim.slip*1.1+sim.spin*.8-.35,0.,1.)*paving*(1.-minf(1.,sim.wet*2.))*(1.-smoothstep(.1,.5,damp))
			if burn>.08:puff(L.xyz(pt+back*.2,.12),Vector3(back.x+out.x*.4,0.,back.y+out.y*.4)*1.3,rng.randf_range(.9,1.5),rng.randf_range(.3,.5)*(.6+burn),.5*burn)
			var fly:Vector2=back*rng.randf_range(1.8,4.5)+out*rng.randf_range(.17,1.53)-out*sim.v.dot(out)*.63
			var start=L.xyz(pt+back*.24,.22)
			wet=1.-smoothstep(-.12,1.,L.drive_dist(pt))
			var life=rng.randf_range(1.15,1.85)*(.83+k*.74)*(1.-.67*wet)
			var size=rng.randf_range(.76,1.36)*k
			var a=smoothstep(.6,7.,speed)*(.52+.56*k)
			clouds.append([start,Vector3(fly.x,0,fly.y),elapsed,life,size,a*(1.-smoothstep(.05,.6,sim.frost))*(1.-paving*.985),rng.randf(),wet*.5])
			made+=1
			if clouds.size()>MAX_PUFF:clouds.pop_front()
	last=sim.p
	last_yaw=sim.yaw
	last_wheels=car.marks.duplicate()

# Instances are written into flat buffers and sent once per frame.
# Layout per instance: 3x4 transform rows, then RGBA when colours are used.
func write(buf:PackedFloat32Array,at:int,basis:Basis,origin:Vector3):
	buf[at]=basis.x.x;buf[at+1]=basis.y.x;buf[at+2]=basis.z.x;buf[at+3]=origin.x
	buf[at+4]=basis.x.y;buf[at+5]=basis.y.y;buf[at+6]=basis.z.y;buf[at+7]=origin.y
	buf[at+8]=basis.x.z;buf[at+9]=basis.y.z;buf[at+10]=basis.z.z;buf[at+11]=origin.z

func draw_puffs():
	flush()
	draw_ice()
	var i=0
	var shade=0
	while not clouds.is_empty() and elapsed-clouds[0][2]>clouds[0][3]:clouds.pop_front()
	for c in clouds:
		var t:float=elapsed-c[2]
		var age:float=t/c[3]
		if age>=1.:continue
		var size:float=(.74+3.74*sqrt(age)+2.86*age)*c[4]
		var p:Vector3=c[0]+c[1]*(1.-exp(-t*2.9))*.34+Vector3(.61,0,-.16)*t*age
		var snow=c[7]==POWDER
		p.y+=.156*size+.45*age+(.21 if snow else c[7]*.9)*sin(age*PI)
		if c[7]==VAPOUR:p.y-=.5*sin(age*PI)
		var power:float=c[5]*pow(1.-age,1.18)
		# Ground shade fades out on spray and powder, so those disks are skipped.
		var shade_alpha=.081*power*maxf(0.,1.-2.*c[7])
		if shade_alpha>.002:
			var low:Vector3=c[0].lerp(p,.36)+Vector3(-.25,.0,.75)*(.45+age)
			low.y=c[0].y-.08
			var at=shade*16
			write(shadow_buf,at,Basis.from_scale(Vector3(size*1.31,1.,size*1.48)),low)
			shadow_buf[at+12]=1.;shadow_buf[at+13]=1.;shadow_buf[at+14]=1.;shadow_buf[at+15]=shade_alpha
			shade+=1
		var at=i*16
		write(smoke_buf,at,Basis.from_scale(Vector3(size,size*.82,1.)),p)
		smoke_buf[at+12]=age;smoke_buf[at+13]=c[7];smoke_buf[at+14]=.28+.44*c[6]+.18*age;smoke_buf[at+15]=power
		i+=1
	if i>0:smoke.buffer=smoke_buf
	if shade>0:shadow.buffer=shadow_buf
	shadow.visible_instance_count=shade
	smoke.visible_instance_count=i

func set_light(sun:Vector3,lights):
	if smoke.mesh:
		lights.feed(smoke.mesh.material)
		lights.feed(ruts)
		smoke.mesh.material.set_shader_parameter("daylight",sun)
		ruts.set_shader_parameter("daylight",sun)

func emit_snow(pt:Vector2,out:Vector2,back:Vector2,sim,front:bool):
	var speed=sim.v.length()
	var power=clampf(speed*.028+sim.slip*.56+sim.spin*.23,.0,1.)
	var loose=sim.powder
	var force=power*(.24+.76*loose)
	var push=out*(.6+force*2.8)-out*sim.v.dot(out)*.59
	var launch=push+back*(.43 if front else 1.1+3.7*sim.spin)
	var origin=L.xyz(pt+out*.14+back*.11,.13)
	var intensity=force*.71*sim.frost*(.43 if front else .97)*smoothstep(.7,4.,speed)
	if intensity<.025:return
	var size=rng.randf_range(.29,.58)*(.51+force)
	clouds.append([origin,Vector3(launch.x,.0,launch.y),elapsed,rng.randf_range(.51,1.12),size,intensity,rng.randf(),POWDER])
	made+=1
	if clouds.size()>MAX_PUFF:clouds.pop_front()
	if rng.randf()>intensity*2.6:return
	var velocity=launch*rng.randf_range(.56,1.45)+sim.v*.19
	var lift=rng.randf_range(.48,1.9)+1.46*force
	var radius=rng.randf_range(.028,.091)*(.55+.74*force)
	flakes.append([origin,Vector3(velocity.x,lift,velocity.y),elapsed,radius])
	if flakes.size()>MAX_ICE:flakes.pop_front()

# Snow that comes off a car: a slab as lumps, powder as a veil behind it.
func cast_off(at:Vector3,way:Vector3,cm:float,lumps:int):
	clouds.append([at,way*.8,elapsed,rng.randf_range(.5,.95),rng.randf_range(.22,.4)*(.6+minf(1.,cm*.12)),clampf(.12+cm*.05,0.,.6),rng.randf(),POWDER])
	made+=1
	if clouds.size()>MAX_PUFF:clouds.pop_front()
	for i in lumps:
		flakes.append([at+Vector3(rng.randf_range(-.6,.6),rng.randf_range(0.,.15),rng.randf_range(-.6,.6)),way*rng.randf_range(.5,1.1)+Vector3(rng.randf_range(-.8,.8),rng.randf_range(.2,1.1),rng.randf_range(-.8,.8)),elapsed,rng.randf_range(.05,.13)])
		if flakes.size()>MAX_ICE:flakes.pop_front()

func draw_ice():
	var count=0
	while not flakes.is_empty() and elapsed-flakes[0][2]>.78:flakes.pop_front()
	for chip in flakes:
		var t:float=elapsed-chip[2]
		var at:Vector3=chip[0]+chip[1]*t
		at.y-=4.905*t*t
		if at.y<L.y(Vector2(at.x,at.z)):continue
		var basis=Basis(Vector3.RIGHT,t*15.+count).scaled(Vector3(1.4,.83,1.)*chip[3])
		write(ice_buf,count*12,basis,at)
		count+=1
	if count>0:ice.buffer=ice_buf
	ice.visible_instance_count=count
