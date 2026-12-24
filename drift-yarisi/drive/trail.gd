extends Node3D
# Bir arabanın yerde bıraktığı iz: asfaltta kayarken lastik karası, toprakta oluk. Şeritler
# oyundaki drive/cloud.gd stamp() gibi örülür; eski parçalar sırayla silinir.
const Flyover=preload("res://world/flyover.gd")
const L=preload("res://world/land.gd")
const WIDTH:=.21
const ROWS:=33
static var ruts:ShaderMaterial
static var weave:=woven()
var most:=60
var open:=MeshInstance3D.new()
var retired:=[]
var strip:=[]
var last:=[]
var where:=Vector2.INF
var meter:=0.
var pending:=false
var edge:=PackedVector3Array()
var tint:=PackedColorArray()
var uv:=PackedVector2Array()

static func woven()->PackedInt32Array:
	var out=PackedInt32Array()
	for j in range(1,ROWS):
		for i in 4:
			var a=(j-1)*8+i*2
			out.append_array([a,a+1,a+8,a+1,a+9,a+8])
	return out

static func paint()->ShaderMaterial:
	if ruts==null:
		ruts=ShaderMaterial.new()
		ruts.shader=preload("res://drive/ruts.gdshader")
		ruts.render_priority=-2
	return ruts

func _ready():
	physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
	open.material_override=paint()
	open.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(open)

func clear():
	for m in retired:m.queue_free()
	retired.clear()
	open.mesh=null
	lift()

func lift():
	strip.clear()
	last.clear()
	fray()
	pending=false

func fray():
	edge.clear()
	tint.clear()
	uv.clear()

func tick(car,sim):
	if where.distance_to(sim.p)<.34 and not last.is_empty():return
	where=sim.p
	var road=L.road_at(sim.p)
	var hard=L.ground_kind(sim.p)==L.PAVING
	# Ne kadar bastığı: asfaltta yalnız kayan lastik iz bırakır.
	var skid=smoothstep(.3,.62,sim.slip+.5*sim.slide+.25*sim.spin) if hard else .85
	if sim.frost>.4 or sim.flying or skid<.04 or road[9]>60.:
		if not strip.is_empty():
			seal()
			lift()
		return
	if not last.is_empty():meter+=last[0].distance_to(car.marks[0])
	var row=[]
	for i in 4:
		var pt=car.marks[i]
		var dir=Vector2.RIGHT.rotated(sim.yaw)
		if not strip.is_empty():
			var line:Vector2=pt-last[i]
			if line.length()>.02:
				dir=line.normalized().orthogonal()
				if dir.dot(strip.back()[i][2])<0.:dir=-dir
				dir=(dir+strip.back()[i][2]).normalized()
		# Arka lastikler daha çok yakar.
		row.append([Flyover.xyz(pt-dir*WIDTH,.05),Flyover.xyz(pt+dir*WIDTH,.05),dir,meter,skid*(.5 if hard and i%2==0 else 1.),0. if hard else 1.])
	strip.append(row)
	last=car.marks.duplicate()
	extend(row)
	pending=strip.size()>1
	if strip.size()>=ROWS:seal()

func extend(row:Array):
	for seg in row:
		for k in 2:
			edge.append(seg[k])
			tint.append(Color(seg[5],1.,1.,seg[4]))
			uv.append(Vector2(k,seg[3]))

func flush():
	if not pending:return
	pending=false
	var a=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=edge
	a[Mesh.ARRAY_COLOR]=tint
	a[Mesh.ARRAY_TEX_UV]=uv
	a[Mesh.ARRAY_INDEX]=weave.slice(0,(strip.size()-1)*24)
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	open.mesh=mesh

func seal():
	flush()
	if open.mesh:
		var m=MeshInstance3D.new()
		m.mesh=open.mesh
		m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.material_override=ruts
		add_child(m)
		retired.append(m)
		if retired.size()>most:retired.pop_front().queue_free()
		open.mesh=null
	if strip.is_empty():return
	strip=[strip.back()]
	fray()
	extend(strip[0])
