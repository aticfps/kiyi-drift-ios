extends MeshInstance3D
# The channel of a stroke that comes down within sight: a crooked line with side branches,
# made anew for every flash (world/lightning.gd). Seen from above only its foot is in view.
const HIGH:=52.
var fade:=0.
var flash=null

func _init():
	material_override=ShaderMaterial.new()
	material_override.shader=preload("res://world/bolt.gdshader")
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hide()
	physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF

# Points from a to b, each half pushed aside again.
static func crooked(dice:RandomNumberGenerator,a:Vector3,b:Vector3,steps:int,wild:float)->PackedVector3Array:
	var line=PackedVector3Array([a,b])
	var push=a.distance_to(b)*wild
	for k in steps:
		var finer=PackedVector3Array()
		for i in line.size()-1:
			finer.append(line[i])
			finer.append((line[i]+line[i+1])*.5+Vector3(dice.randfn(),dice.randfn()*.35,dice.randfn())*push)
		finer.append(line[line.size()-1])
		line=finer
		push*=.54
	return line

# [points, how strong] of the channel and its branches; the last point of the first is foot.
static func shape(foot:Vector3,seed_:int)->Array:
	var dice=RandomNumberGenerator.new()
	dice.seed=seed_
	var top=foot+Vector3(dice.randf_range(-20.,20.),HIGH,dice.randf_range(-20.,20.))
	var trunk=crooked(dice,top,foot,6,dice.randf_range(.055,.095))
	var out=[[trunk,1.]]
	for k in dice.randi_range(3,9):
		var i=dice.randi_range(8,trunk.size()-9)
		var from=trunk[i]
		var side=Vector2.from_angle(dice.randf()*TAU)*dice.randf_range(3.,11.)
		# Branches point down and never reach the ground.
		var down=minf(dice.randf_range(4.,14.),maxf(from.y-foot.y-2.,.5))
		var strong=dice.randf_range(.25,.6)
		var limb=crooked(dice,from,from+Vector3(side.x,-down,side.y),4,.1)
		out.append([limb,strong])
		if dice.randf()<.5:
			var j=dice.randi_range(4,10)
			var twig=limb[j]
			out.append([crooked(dice,twig,twig+Vector3(side.y*.4,-minf(3.,maxf(twig.y-foot.y-1.,.3)),-side.x*.4),3,.12),strong*.6])
	return out

func strike(f:Dictionary,foot:Vector3,toward:Vector3):
	flash=f
	position=foot
	var verts=PackedVector3Array()
	var uvs=PackedVector2Array()
	var cols=PackedColorArray()
	for q in shape(Vector3.ZERO,f.seed):
		var line=q[0]
		var wide=1.15*(.35+.65*q[1])
		for i in line.size()-1:
			var along=line[i+1]-line[i]
			var aside=along.cross(toward).normalized()*wide*.5
			# Pieces overlap a little, or bends would show gaps.
			var over=along.normalized()*.06
			var a=line[i]-over
			var b=line[i+1]+over
			var tail=1. if q[1]==1. else 1.-float(i)/line.size()
			for v in [[a-aside,0.],[a+aside,1.],[b+aside,1.],[a-aside,0.],[b+aside,1.],[b-aside,0.]]:
				verts.append(v[0])
				uvs.append(Vector2(v[1],0.))
				cols.append(Color(1.,1.,1.,q[1]*tail))
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=verts
	arrays[Mesh.ARRAY_TEX_UV]=uvs
	arrays[Mesh.ARRAY_COLOR]=cols
	var made=ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	mesh=made
	draw(f,1.)

func draw(now:Dictionary,light:float):
	visible=not now.is_empty() and is_same(now,flash) and light>.01
	if visible:material_override.set_shader_parameter("power",minf(1.6,light*1.6))
	elif flash!=null:
		flash=null
		mesh=null
