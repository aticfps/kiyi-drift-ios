extends RefCounted
# Street walls share the town's 13 m lattice. Only straight streets can
# support party walls. Radial streets retain detached, freely rotated lots.
const L=preload("res://world/land.gd")
const Sign=preload("res://world/sign.gd")
const WIDTH=6.48
const DEPTH=4.25

static func zone(town,i,j,yaw):
	if town.size!=3 or absf(sin(2.*(yaw-town.angle)))>.001:return ""
	var across=absf(sin(yaw-town.angle))<.5
	var row=j if across else i
	var along=i if across else j
	if abs(row)>7 or abs(along)>7:return ""
	# Keep the old centre and the workshops on opposite sides of a town.
	var industrial_side=-1 if town.style in ["timber","plain"] else 1
	if row*industrial_side>=5 and abs(along)<=5:return "workshops"
	if abs(row)==2 or (abs(row)==4 and abs(along)<=4):return "apartments"
	return ""

static func fits(p,yaw):
	var h=L.y(p)
	for x in [-WIDTH,0.,WIDTH]:
		for z in [-DEPTH,DEPTH]:
			var q=p+Vector2(x,z).rotated(yaw)
			if L.dist(q)<4. or absf(L.y(q)-h)>.61 or absf(L.road_at(q)[0])<5.9:return false
	return true

static func signboard(b,x,y,z,label,size:=1.):
	Sign.board(b,x,y,z,label,size)

