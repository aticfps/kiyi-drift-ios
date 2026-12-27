extends RefCounted
# Where the days before happen (life/once.gd): the middle of a town with a square beside a
# straight main street and a side street close by. Every town of the generator is drawn
# after the same pattern, so the scenes are laid out once, in metres from the square, and
# hold in any world. x runs along the main street, the square lies at y=-13.
const L=preload("res://world/land.gd")
const Lots=preload("res://world/lots.gd")
const Parcels=preload("res://world/parcels.gd")
const Identity=preload("res://world/identity.gd")
# In rings of L.CELL around the middle of the map.
const RINGS:=3
# So far the main street has to run straight to both sides of the square.
const STRAIGHT:=58.

# Beside the square, on the middle of the main street.
var o:=Vector2.ZERO
var turn:=0.
var town:={}
# Where the side street leaves, along x, and to which side: 1 across from the square.
var jx:=0.
var side:=1
# The lot of the square: its middle and how it is turned.
var lot:=Vector2.ZERO
var lot_yaw:=0.

# A place in the square, as world/lots.gd builds it.
func on_lot(x:float,y:float)->Vector2:return lot+Vector2(x,y).rotated(lot_yaw)
# A place in the side street: metres from the main one, and to the right of who walks in.
func off(deep:float,right:float)->Vector2:return v(jx-right*side,deep*side)

func v(x:float,y:float)->Vector2:return o+Vector2(x,y).rotated(turn)
func own(p:Vector2)->Vector2:return (p-o).rotated(-turn)
func yaw(a:float)->float:return a+turn

func pack()->Dictionary:
	return {"cell":town.cell,"o":o,"turn":turn,"jx":jx,"side":side,"lot":lot,"lot_yaw":lot_yaw}

static func from(d:Dictionary):
	var n=L.node(d.cell.x,d.cell.y)
	if n.is_empty():return null
	var out=new()
	out.town=n
	out.o=d.o
	out.turn=d.turn
	out.jx=d.jx
	out.side=d.side
	out.lot=d.lot
	out.lot_yaw=d.lot_yaw
	return out

# The first that will do, from the middle outwards; null if this world has none near.
static func find(rings:=RINGS):
	for r in rings+1:
		for x in range(-r,r+1):
			for y in range(-r,r+1):
				if maxi(absi(x),absi(y))!=r:continue
				var n=L.node(x,y)
				if n.is_empty() or n.size<2 or n.size>3 or Identity.of(n).square!="anatolian":continue
				var it=fit(n)
				if it!=null:return it
	return null

static func fit(n:Dictionary):
	var lot=Lots.square_lot(n)
	if absi(lot.x)!=1 or absi(lot.y)!=1:return null
	var here=Parcels.of(n)[lot]
	var middle:Vector2=here.p
	for k in 4:
		var it=new()
		it.town=n
		it.turn=wrapf(n.angle+k*PI*.5,-PI,PI)
		var q=(middle-n.p).rotated(-it.turn)
		if q.y>0.:continue
		# The square is at x=-5.5 of the scenes.
		it.o=n.p+Vector2(q.x+5.5,0.).rotated(it.turn)
		it.lot=middle
		it.lot_yaw=here.yaw
		if it.open_street() and it.find_side():return it
	return null

func open_street()->bool:
	var w=Vector2.from_angle(turn)
	var high=L.y(o)
	for d in range(-int(STRAIGHT),int(STRAIGHT)+1,6):
		var q=v(d,0.)
		var road=L.road_at(q)
		if absf(road[0])>.6 or absf(w.dot(Vector2(road[4],road[5])))<.995 or road[1]!=L.PAVING or L.drive_dist(q)<12. or L.on_bridge(q):return false
		if absf(d)<44 and absf(L.y(q)-high)>3.2:return false
	return true

# The nearest street that leaves the main one, for 34 m at least.
func find_side()->bool:
	var w=Vector2.from_angle(turn+PI*.5)
	for far in 10:
		for way in [-1,1]:
			var x=-5.5+way*far*6.5
			for s in [1,-1]:
				if s==-1 and absf(x+5.5)<13.:continue
				var good=true
				for d in [14.,22.,30.,38.]:
					var road=L.road_at(v(x,s*d))
					if absf(road[0])>1.2 or absf(w.dot(Vector2(road[4],road[5])))<.97:
						good=false
						break
				if good:
					jx=x
					side=s
					return true
	return false
