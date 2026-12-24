extends RefCounted
# What a wheel feels of the ground and the mesh is too coarse to show: grain, washboard,
# holes in the road, the kerb of a pavement. Metres on top of L.y(). The holes and the
# kerb are painted at the same places by world/coast.gdshader (pit there is pit here).
const L=preload("res://world/land.gd")
const KERB:=.1
const PIT_CELL:=8.
const PIT_SHARE:=.34

# The same number in the shader: 32 bit whole numbers only.
static func toss(x:int,z:int,k:int)->float:
	var h=((x*374761393)&0xffffffff)^((z*668265263)&0xffffffff)^((k*2246822519)&0xffffffff)
	h=((h^(h>>13))*1274126177)&0xffffffff
	h=h^(h>>16)
	return float(h&0xffff)/65536.

# The hole of a square of road: middle, radius, depth; radius 0 for none.
static func pit_of(cell:Vector2i)->Vector4:
	if toss(cell.x,cell.y,1)>PIT_SHARE:return Vector4.ZERO
	return Vector4((cell.x+.15+.7*toss(cell.x,cell.y,2))*PIT_CELL,(cell.y+.15+.7*toss(cell.x,cell.y,3))*PIT_CELL,.34+.42*toss(cell.x,cell.y,4),.045+.045*toss(cell.x,cell.y,5))

static func pit(p:Vector2)->float:
	var q=pit_of(Vector2i(floori(p.x/PIT_CELL),floori(p.y/PIT_CELL)))
	if q.z<=0.:return 0.
	return q.w*(1.-smoothstep(.5,1.,p.distance_to(Vector2(q.x,q.y))/q.z))

static func grain(p:Vector2)->float:
	return (sin(p.x*2.31+p.y*1.13)+sin(p.y*2.87-p.x*1.71+1.3)+.6*sin(p.x*5.1+p.y*4.3))*.385

static func bump(p:Vector2,road:PackedFloat32Array)->float:
	var off=absf(road[0])
	var kind=int(road[1])
	var on=1.-smoothstep(3.6,4.7,off)
	var rough=.021
	var out=0.
	if on>0.:
		rough=lerpf(rough,[.014,.013,.009,.003,.02,.02][clampi(kind,0,5)],on)
		# Washboard across dirt and gravel, where wheels have hopped before.
		if kind==L.GRAVEL or kind==L.DIRT:out+=on*.0045*sin(road[3]*7.4)*smoothstep(-.2,.7,sin(road[3]*.043))
		if kind!=L.SAND:out-=on*pit(p)
	if kind==L.PAVING and off>4.5 and off<9. and (road.size()<11 or road[11]>.5):
		out+=KERB*smoothstep(4.54,4.62,off)*(1.-smoothstep(6.5,8.6,off))
		rough=lerpf(rough,.003,1.-smoothstep(6.5,8.6,off))
	return out+rough*grain(p)
