extends RefCounted
# Build in metres around a local origin. Geometry and collision discs share
# the same rotation and owner. Restore the caller's batch state on finish.
const L=preload("res://world/land.gd")
var chunk
var b
var p:Vector2
var yaw:float
var base:float
var start:int
var saved:Vector2
var cold:float

func _init(owner,at:Vector2,angle:float,height=null):
	chunk=owner
	b=chunk.shadow
	p=at
	yaw=angle
	base=L.y(p) if height==null else height
	start=b.verts.size()
	saved=b.tag
	cold=b.chill
	b.chill=owner.near(p)[2]
	b.tag=Vector2(5.,.16)

func finish():
	b.place(start,Vector3.ZERO,Basis(Vector3.UP,-yaw),Vector3(p.x,base,p.y))
	chunk.take()
	b.tag=saved
	b.chill=cold

func hit(x,z,r,high:=1.3):
	var q=p+Vector2(x,z).rotated(yaw)
	chunk.low(Vector3(q.x,q.y,r),high)

# What was built since `from` gives way when a car hits it (world/breakage.gd). discs: [x, z, radius].
func loose(from:int,stuff:String,x,z,discs:Array,high:=1.2,joints:=[]):
	b.part(from,stuff,Vector3(x,0,z),discs,high,joints)

func box(x,y,z,w,h,d,color,rot=Basis.IDENTITY):
	b.box(Vector3(x,y,z),Vector3(w,h,d),color,rot)

# The sides of a vehicle as three discs, for who stands beside it.
static func flank(at:Vector2,angle:float,half:Vector2)->Array:
	var out=[]
	var dir=Vector2.from_angle(angle)
	for k in [-1.,0.,1.]:
		var q=at+dir*k*maxf(0.,half.x-half.y)
		out.append(Vector3(q.x,q.y,half.y))
	return out
