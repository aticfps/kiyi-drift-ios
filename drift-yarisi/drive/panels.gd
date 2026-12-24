extends RefCounted
const Batch=preload("res://world/batch.gd")
const MAX_DENTS=20
const Drift=preload("res://drive/drift.gd")
# The snow over it, hidden while there is none.
var cover:MeshInstance3D
var skin
var original
var material=ShaderMaterial.new()
var rest=Batch.new()
var dents=[]
var toe=[0.,0.,0.,0.]

# Split long panel edges so the hood can fold between its four corners.
func split(a:Vector3,b:Vector3,c:Vector3,color:Color):
	var ab=a.distance_squared_to(b)
	var bc=b.distance_squared_to(c)
	var ca=c.distance_squared_to(a)
	if maxf(ab,maxf(bc,ca))<.24:
		rest.tri(a,b,c,color)
	elif ab>=bc and ab>=ca:
		split(a,(a+b)*.5,c,color)
		split((a+b)*.5,b,c,color)
	elif bc>=ca:split(b,c,a,color)
	else:split(c,a,b,color)

# The fine mesh is built once. car.gdshader bends it from the dent uniforms,
# so a crash no longer rebuilds 13k vertices on the CPU.
func setup(mesh:ArrayMesh,body):
	material.shader=preload("res://drive/car.gdshader")
	skin=MeshInstance3D.new()
	skin.material_override=material
	body.add_child(skin)
	blanket(body)
	wear(mesh)
	upload()

# A door that swings: the same body, of which the shader leaves only the door.
var leaf:MeshInstance3D
func swing(left:float,right:float):
	material.set_shader_parameter("ajar",Vector2(left,right))
	var open=left+right>.001
	if open and leaf==null:
		leaf=MeshInstance3D.new()
		leaf.mesh=skin.mesh
		leaf.material_override=material.duplicate()
		leaf.material_override.set_shader_parameter("leaf",-1. if left>0. else 1.)
		skin.get_parent().add_child(leaf)
	if leaf!=null:
		if open:leaf.material_override.set_shader_parameter("ajar",Vector2(left,right))
		else:
			leaf.queue_free()
			leaf=null

func blanket(body):
	cover=MeshInstance3D.new()
	cover.material_override=material
	cover.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(cover)
	cover.hide()

# Shows the snow of drive/coat.gd.
var lying:=[]
func snow(coat):
	var now=[coat.cm.duplicate(),coat.sides]
	if now==lying:return
	lying=now
	coat.show(material)
	cover.visible=coat.total()+coat.cm[1]*.3+coat.cm[3]*.3>.35

# Puts on the skin of another kind of car.
func wear(mesh:ArrayMesh):
	original=mesh
	skin.mesh=mesh

func fine(b)->ArrayMesh:
	rest=Batch.new()
	for i in range(0,b.verts.size(),3):
		split(b.verts[i],b.verts[i+2],b.verts[i+1],b.colors[i])
	var corners=[PackedFloat32Array(),PackedFloat32Array(),PackedFloat32Array()]
	for list in corners:list.resize(rest.verts.size()*4)
	var v=rest.verts
	for i in range(0,v.size(),3):
		var scorch=.56+.43*absf(sin(float(i)))
		var tri=[v[i],v[i+2],v[i+1]]
		for k in 3:
			for c in 3:
				var at=(i+k)*4
				corners[c][at]=tri[c].x
				corners[c][at+1]=tri[c].y
				corners[c][at+2]=tri[c].z
				corners[c][at+3]=scorch
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=rest.verts
	arrays[Mesh.ARRAY_NORMAL]=rest.normals
	arrays[Mesh.ARRAY_COLOR]=rest.colors
	arrays[Mesh.ARRAY_CUSTOM0]=corners[0]
	arrays[Mesh.ARRAY_CUSTOM1]=corners[1]
	arrays[Mesh.ARRAY_CUSTOM2]=corners[2]
	var flags=(Mesh.ARRAY_CUSTOM_RGBA_FLOAT<<Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)|(Mesh.ARRAY_CUSTOM_RGBA_FLOAT<<Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)|(Mesh.ARRAY_CUSTOM_RGBA_FLOAT<<Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT)
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{},flags)
	mesh.custom_aabb=mesh.get_aabb().grow(.75)
	return mesh

# The meshes of another car, with dents of its own.
func share(of,body):
	material.shader=of.material.shader
	skin=MeshInstance3D.new()
	skin.mesh=of.original
	skin.material_override=material
	body.add_child(skin)
	blanket(body)
	original=of.original
	upload()

func repair():
	dents.clear()
	toe.fill(0.)
	upload()

func upload():
	var at=PackedVector4Array()
	var dir=PackedVector4Array()
	at.resize(MAX_DENTS)
	dir.resize(MAX_DENTS)
	for i in dents.size():
		var d=dents[i]
		at[i]=Vector4(d[0].x,d[0].y,d[0].z,d[2])
		dir[i]=Vector4(d[1].x,d[1].y,d[1].z,0.)
	material.set_shader_parameter("dent_at",at)
	material.set_shader_parameter("dent_dir",dir)
	material.set_shader_parameter("dents",dents.size())

# A blow from the ground on whatever is down: the roof, a pillar, a flank. at: on the body.
func bash(at:Vector3,energy:float):
	var center=at*Vector3(.92,1.,1.)
	var direction=-Vector3(at.x*.55,at.y-.55,0.).normalized()
	for d in dents:
		if d[0].distance_to(center)<.8:
			d[2]=minf(.8,d[2]+energy)
			upload()
			return
	if dents.size()<MAX_DENTS:dents.append([center,direction,energy])
	upload()

func deformed()->bool:
	return not dents.is_empty()

func crush(point:Vector2,inward:Vector2,energy:float,axles):
	for i in 4:
		var proximity=1.-smoothstep(.25,1.42,point.distance_to(axles[i]))
		toe[i]=clampf(toe[i]+signf(axles[i].x)*energy*proximity*.36,-.29,.29)
	var center=Vector3(point.x,.78,point.y)
	var direction=Vector3(inward.x,0,inward.y)
	# Merge repeat hits on the same panel.
	var merged=false
	for d in dents:
		if d[0].distance_to(center)<.62:
			d[2]=minf(1.15,d[2]+energy)
			merged=true
			break
	if not merged and dents.size()<MAX_DENTS:dents.append([center,direction,energy])
	upload()
