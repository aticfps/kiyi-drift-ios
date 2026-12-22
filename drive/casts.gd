extends SubViewport
# Silhouettes for the lamps at night. People, the dead and animals are drawn once more, as
# each lamp sees them, into one small sheet of distances; the ground and walls behind look
# up there whether the light reached them (world/beams.gdshaderinc). So a shadow has the
# shape, the size and the stride of who throws it. Only at night, and only who stands in a
# beam or near a fire.
const LAMPS:=5
# At most this many bodies for one lamp, the nearest first.
const MOST:=14
const SHEET:=Vector2i(512,896)

# This frame: [sheet or figure, transform, custom data, radius, whether he holds the torch]
var bodies=[]
var sheets=[]
var figures=[]
var shaders={}
var from=PackedVector4Array()
var way=PackedVector4Array()
# For the lit shaders: whether anything stands in a lamp, and between which directions.
var box=PackedVector4Array()
var drawn:=0
var dark:=0.

func _init():
	size=SHEET
	own_world_3d=true
	render_target_update_mode=SubViewport.UPDATE_DISABLED
	render_target_clear_mode=SubViewport.CLEAR_MODE_ALWAYS
	gui_disable_input=true
	msaa_3d=Viewport.MSAA_DISABLED
	positional_shadow_atlas_size=0
	for list in [from,way,box]:list.resize(LAMPS)

func _ready():
	var world=WorldEnvironment.new()
	world.environment=Environment.new()
	world.environment.background_mode=Environment.BG_COLOR
	world.environment.background_color=Color.WHITE
	add_child(world)
	var camera=Camera3D.new()
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(camera)
	camera.current=true

# The same shader, but it draws distances. Its vertex part knows CAST.
func shade(of:ShaderMaterial)->ShaderMaterial:
	var out=ShaderMaterial.new()
	var s=shaders.get(of.shader)
	if s==null:
		s=Shader.new()
		s.code="#define CAST\n"+of.shader.code
		shaders[of.shader]=s
	out.shader=s
	for u in of.shader.get_shader_uniform_list():
		var v=of.get_shader_parameter(u.name)
		if v!=null:out.set_shader_parameter(u.name,v)
	return out

func plant(node:Node3D):
	node.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb=AABB(Vector3(-1e5,-1e4,-1e5),Vector3(2e5,2e4,2e5))
	add_child(node)

# A kind of body drawn many at a time. Returns its number.
func register(mesh:Mesh,material:ShaderMaterial)->int:
	var m=MultiMesh.new()
	m.transform_format=MultiMesh.TRANSFORM_3D
	m.use_colors=true
	m.use_custom_data=true
	m.mesh=mesh
	m.instance_count=MOST*LAMPS
	m.visible_instance_count=0
	for i in m.instance_count:m.set_instance_color(i,Color.WHITE)
	var node=MultiMeshInstance3D.new()
	node.multimesh=m
	node.material_override=shade(material)
	plant(node)
	sheets.append([m,node.material_override])
	return sheets.size()-1

# Every kind of body drawn once, too small to see, so no lamp waits for its shader later.
func warm(figure):
	var speck=Transform3D(Basis.from_scale(Vector3.ONE*.001),Vector3.ZERO)
	for s in sheets:
		s[0].set_instance_transform(0,speck)
		s[0].visible_instance_count=1
	model(0,figure,speck)
	for n in 2:figures[0][n].show()
	render_target_update_mode=SubViewport.UPDATE_ONCE

# --- Every frame ------------------------------------------------------------------------

func begin():
	bodies.clear()

func put(sheet:int,at:Transform3D,how:Color,radius:float):
	if dark>.02:bodies.append([sheet,at,how,radius,false])

func person(fig,at:Transform3D,holds:=false):
	if dark>.02:bodies.append([fig,at,Color(),.75,holds])

# Which of them stand in which light, and the sheet drawn anew if any does.
func flush(lights):
	dark=lights.dark
	for i in LAMPS:box[i]=Vector4.ZERO
	var counts={}
	var people=0
	if dark>.02 and not bodies.is_empty():
		for i in LAMPS:
			var beam=i<3
			var g=i-3+lights.FIRES
			var a=lights.at[i] if beam else lights.glow_at[g]
			if a.w<=.001:continue
			var t=lights.to[i] if beam else Vector4()
			var reach=t.z if beam else lights.glow_tint[g].w
			from[i]=Vector4(a.x,lights.lift[i].z if beam else lights.glow_to[g].w,a.z,reach)
			way[i]=Vector4(t.x,t.y,t.w,0.)
			var near=[]
			for b in bodies:
				var dx=b[1].origin.x-a.x
				var dz=b[1].origin.z-a.z
				if beam:
					if i==2 and b[4]:continue
					var ahead=dx*t.x+dz*t.y
					if ahead<.05 or ahead>reach:continue
					var across=-dx*t.y+dz*t.x
					if absf(across)>ahead*t.w+.12+b[3]:continue
					near.append([ahead,b,across])
				else:
					var d=sqrt(dx*dx+dz*dz)
					if d<.75 or d>reach:continue
					near.append([d,b,atan2(dz,dx)])
			if near.is_empty():continue
			if near.size()>MOST:
				near.sort_custom(func(p,q):return p[0]<q[0])
				near.resize(MOST)
			var lo=1.
			var hi=-1.
			for n in near:
				var b=n[1]
				var slots=[i]
				if beam:
					var wide=ahead_width(n[0],b[3],t.w)
					lo=minf(lo,(n[2]-b[3])/wide)
					hi=maxf(hi,(n[2]+b[3])/wide)
				else:
					lo=-1.
					hi=1.
					if absf(n[2])>PI-asin(minf(1.,b[3]/n[0]))-.05:slots.append(i+2)
				for slot in slots:
					var at=b[1]
					at.origin.y+=1000.*slot
					if b[0] is int:
						var k=counts.get(b[0],0)
						if k>=MOST*LAMPS:continue
						sheets[b[0]][0].set_instance_transform(k,at)
						sheets[b[0]][0].set_instance_custom_data(k,b[2])
						counts[b[0]]=k+1
					else:
						model(people,b[0],at)
						people+=1
			box[i]=Vector4(maxf(lo,-1.),minf(hi,1.),1.,0.)
	drawn=people
	for k in sheets.size():
		var n=counts.get(k,0)
		drawn+=n
		sheets[k][0].visible_instance_count=n
		if n>0:aim(sheets[k][1])
	for k in figures.size():
		figures[k][0].visible=k<people
		figures[k][1].visible=k<people
	render_target_update_mode=SubViewport.UPDATE_ONCE if drawn>0 else SubViewport.UPDATE_DISABLED

# The narrowest the beam is along a body: errs to the wide side.
static func ahead_width(ahead:float,radius:float,spread:float)->float:
	return maxf(ahead-radius,0.)*spread+.12

func aim(material:ShaderMaterial):
	material.set_shader_parameter("cast_from",from)
	material.set_shader_parameter("cast_way",way)

# A person: a mesh of their own and what is in their hand.
func model(k:int,fig,at:Transform3D):
	if k>=figures.size():
		var row=[MeshInstance3D.new(),MeshInstance3D.new(),shade(fig.material)]
		for n in 2:
			row[n].material_override=row[2]
			plant(row[n])
		figures.append(row)
	var f=figures[k]
	f[0].mesh=fig.node.mesh
	f[1].mesh=fig.tool.mesh
	f[0].transform=at
	f[1].transform=at
	f[2].set_shader_parameter("bones",fig.rows)
	aim(f[2])
