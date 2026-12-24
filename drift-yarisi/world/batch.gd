extends RefCounted
# Local geometry is combined into one indexed-free surface for each landscape tile.
var verts:=PackedVector3Array()
var normals:=PackedVector3Array()
var colors:=PackedColorArray()
var wear:=0.
var tint:=Color.WHITE
# Per-vertex tag read by objects.gdshader as UV: x is the surface kind
# (0 plain, 1 leaves, 2 needles, 3 rock, 4 grass), y a per-object random value.
var tag:=Vector2.ZERO
var uvs:=PackedVector2Array()
# Per-vertex UV2.x: how cold the place is (land.gd chill_at), for snow on objects.
var chill:=0.
var uv2s:=PackedVector2Array()

# Things in here that can be broken off (world/breakage.gd): first corner, how many, foot,
# how it is turned, what it is made of, the discs that stand for it and how high they are.
var parts:=[]
# Everything added since `from` is one such thing. discs: [x, z, radius] around the origin
# of the frame it is built in, foot likewise. joints: corners at which a new piece begins, if
# it is not all boxes.
func part(from:int,stuff:String,foot:Vector3,discs:Array,high:=1.2,joints:=[]):
	if verts.size()<=from:return
	parts.append({"from":from,"count":verts.size()-from,"at":foot,"basis":Basis.IDENTITY,"stuff":stuff,"high":high,"joints":joints.map(func(j):return j-from),"solids":discs.map(func(d):return [Vector3(d[0],foot.y,d[1]),d[2]])})

func tri(a:Vector3,b:Vector3,c:Vector3,col:Color):
	var n=(b-a).cross(c-a).normalized()
	var color=col*tint
	verts.append(a)
	verts.append(c)
	verts.append(b)
	for i in 3:
		normals.append(n)
		colors.append(color)
		uvs.append(tag)
		uv2s.append(Vector2(chill,0.))

func quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,col:Color):
	tri(a,b,c,col)
	tri(a,c,d,col)

func box(p:Vector3,s:Vector3,c:Color,rot:=Basis.IDENTITY):
	var a=rot.x*s.x*0.5
	var b=rot.y*s.y*0.5
	var d=rot.z*s.z*0.5
	quad(p-a+b+d,p+a+b+d,p+a+b-d,p-a+b-d,c)
	quad(p-a-b-d,p+a-b-d,p+a-b+d,p-a-b+d,c)
	quad(p-a-b+d,p+a-b+d,p+a+b+d,p-a+b+d,c)
	quad(p+a-b-d,p-a-b-d,p-a+b-d,p+a+b-d,c)
	quad(p+a-b+d,p+a-b-d,p+a+b-d,p+a+b+d,c)
	quad(p-a-b-d,p-a-b+d,p-a+b+d,p-a+b-d,c)

# A stretch of wall in courses, two stones each, so that a car leaves a heap of them.
func masonry(c:Vector3,run:float,h:float,thick:float,color:Color,turn:=Basis.IDENTITY):
	var rows=maxi(2,roundi(h/.45))
	for j in rows:
		var split=.12*run*(1. if j%2 else -1.)
		for s in [-1.,1.]:
			var w=run*.5+s*split
			box(c+Vector3(0,(j+.5)*h/rows,0)+turn*Vector3(s*(run-w)*.5,0,0),Vector3(w,h/rows,thick),color,turn)

func rod(a:Vector3,b:Vector3,r:float,c:Color,n:=8,r2:=-1.0,cap:=true):
	var u=(b-a).normalized()
	var v=u.cross(Vector3.FORWARD if abs(u.z)<0.9 else Vector3.UP).normalized()
	var w=u.cross(v)
	if r2<0:r2=r
	var f=v
	for i in n:
		var g=v*cos((i+1)*TAU/n)+w*sin((i+1)*TAU/n)
		quad(a+f*r,a+g*r,b+g*r2,b+f*r2,c)
		if cap:
			tri(b,b+f*r2,b+g*r2,c)
			tri(a,a+g*r,a+f*r,c)
		f=g

func arrays()->Array:
	var a=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=verts
	a[Mesh.ARRAY_NORMAL]=normals
	a[Mesh.ARRAY_COLOR]=colors
	a[Mesh.ARRAY_TEX_UV]=uvs
	a[Mesh.ARRAY_TEX_UV2]=uv2s
	return a

func mesh() -> ArrayMesh:
	var m=ArrayMesh.new()
	if verts.is_empty():return m
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays())
	return m

func put(parent:Node,mat:Material,shadow:=true) -> MeshInstance3D:
	var node=MeshInstance3D.new()
	node.mesh=mesh()
	node.material_override=mat
	if not shadow:node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node

# Everything in it as a mould that can be pressed many times: [verts, normals, colours,
# uvs, uv2s], made around the origin.
func mould()->Array:
	return [verts,normals,colors,uvs,uv2s]

# A mould set down here. `turned` is for the normals, which need no length of their own.
# Whole arrays are moved by the engine: a tree costs what a few triangles did.
func press(m:Array,at:Transform3D,turned:Basis):
	verts.append_array(at*m[0])
	normals.append_array(Transform3D(turned,Vector3.ZERO)*m[1])
	if tint==Color.WHITE:colors.append_array(m[2])
	else:
		for c in m[2]:colors.append(Color(c.r*tint.r,c.g*tint.g,c.b*tint.b,c.a))
	uvs.append_array(m[3])
	uv2s.append_array(Transform2D(Vector2.RIGHT,Vector2.DOWN,Vector2(chill,0.))*m[4])

# Drop everything added since `from`.
func cut(from:int):
	verts.resize(from)
	normals.resize(from)
	colors.resize(from)
	uvs.resize(from)
	uv2s.resize(from)
	while not parts.is_empty() and parts.back().from>=from:parts.pop_back()

# Rotate and move everything added since `from` about `pivot` (a local build frame).
func place(from:int,pivot:Vector3,basis:Basis,at:Vector3):
	for i in range(from,verts.size()):
		verts[i]=basis*(verts[i]-pivot)+at
		normals[i]=basis*normals[i]
	for k in range(parts.size()-1,-1,-1):
		var o=parts[k]
		if o.from<from:break
		o.at=basis*(o.at-pivot)+at
		o.basis=basis*o.basis
		for d in o.solids:d[0]=basis*(d[0]-pivot)+at
