extends Node3D
# What stands behind the menu: a wireless mast by a road through the woods, somewhere in the
# world he will play in. Rain, wind and mist are the weather of the game, and the hours pass.
const L=preload("res://world/land.gd")
const Batch=preload("res://world/batch.gd")
const Story=preload("res://life/story.gd")
# An evening at the beginning of autumn, in no year of his.
const DUSK:=9.+18.1/24.
# How much faster than in the game the hours go by.
const PACE:=5.
const SIZE:=28.
const PITCH:=-.83
var game
var on:=false
var seed_:=0
var at:=Vector2.ZERO
var tower:Node3D
var clock:=0.
# For drive/lights.gd: [place, height, power, reach].
var lit:=[]
var top:=Vector3.ZERO

func setup(to):game=to

# Where the road runs through half open woods, on level ground away from the villages.
static func road()->Array:
	var best=[]
	var most=-1e9
	for ring in 5:
		for i in range(-ring,ring+1):
			for j in range(-ring,ring+1):
				if maxi(absi(i),absi(j))!=ring:continue
				for e in L.edges_of(i,j):
					var pts:PackedVector2Array=e.pts
					for k in range(4,pts.size()-4,5):
						var p=pts[k]
						var dir=(pts[k+1]-pts[k-1]).normalized()
						# Across the picture rather than up it.
						if absf(dir.x)<.55:continue
						var s=L.sample(p+Vector2(0,-12))
						if s[1]<40. or L.alpine(p)>.02 or L.slope(p+Vector2(0,-12)).length()>.16:continue
						var town=L.nearest_node(p)
						if not town.is_empty() and p.distance_to(town.p)<town.radius+90.:continue
						var good=-3.*absf(s[3]-.62)-5.*L.slope(p).length()+.6*absf(dir.x)-.0002*p.length()
						if good>most:
							most=good
							best=[p,dir]
				# Good enough: the land further off costs time to be made.
				if most>(-.5 if ring<2 else -1.6):return best
		if most>-1.3 or ring>1 and most>-9.:break
	return best

# The car stands where no crown hides it from the eye.
func park():
	var g=game
	var way=L.road_at(g.sim.p)
	var dir=Vector2(way[4],way[5]).normalized()
	if dir==Vector2.ZERO:return
	var tall=[]
	for c in g.scene.chunks.values():
		for q in c.trees:tall.append(q[0])
	for k in 13:
		var q=g.sim.p+dir*(ceilf(k*.5)*2.5*(1. if k%2==0 else -1.))
		if tall.any(func(o):return absf(o.x-q.x)<4.6 and o.y>q.y-1. and o.y<q.y+9.):continue
		var there=L.road_at(q)
		if absf(there[0])>30. or L.dist(q)<2.:continue
		g.sim.reset(q,Vector2.UP.angle_to(dir))
		g.car.pose(g.sim.p,g.sim.yaw,0.,0.,0.,0.,.01,true)
		return

func open():
	var g=game
	clock=0.
	var c=g.climate
	c.forced=sky()
	c.jump(DUSK)
	if seed_!=L.SEED or tower==null:raise()
	park()
	tower.show()
	on=true
	g.weather.reset(c)
	g.weather.wetness=.8
	g.weather.mist=.34
	view()
	g.jump_camera()
	g.advance_sky(.01)

# Back to the hour of the free drive, as if nothing had been here.
func close():
	if not on:return
	on=false
	lit=[]
	if tower!=null:tower.hide()
	game.climate.forced=[]
	game.set_date(game.kept_time)
	game.weather.reset(game.climate)

func sky()->Array:
	# Showers come and go, and never quite stop.
	return [.40+.16*sin(clock*.045+1.2),.9,0.,0.]

func raise():
	if tower!=null:tower.queue_free()
	seed_=L.SEED
	at=site(game.sim.p)
	var b=Batch.new()
	b.chill=L.cold(at)
	b.tag=Vector2(5.,.2)
	var y=L.y(at)
	var ground=func(q:Vector2):return L.y(at+q)-y
	Story.mast(b,Vector3(0,ground.call(Vector2.ZERO),0))
	Story.hut(b,Vector3(3.6,ground.call(Vector2(3.6,1.8)),1.8))
	tower=b.put(self,game.scene.mat)
	tower.position=L.xyz(at,0.)
	top=L.xyz(at,18.7)

# Beyond the road, clear of trunks and rocks.
func site(p:Vector2)->Vector2:
	var goal=p+Vector2(1.,-14.)
	var solids=game.scene.solids_near(goal,30.)
	for k in 90:
		var q=goal+Vector2.from_angle(k*2.4)*sqrt(k)*1.3
		if absf(L.road_at(q)[0])<9.:continue
		if solids.any(func(o):return Vector2(o.x,o.y).distance_to(q)<o.z+2.4 or Vector2(o.x,o.y).distance_to(q+Vector2(3.6,1.8))<o.z+2.1):continue
		return q
	return goal

func view():
	var cam=game.camera
	cam.rotation=Vector3(PITCH,0.,0.)
	cam.size=SIZE
	# He hangs a little to the right, the words stand on the left. The eye drifts, hardly seen.
	var sway=Vector3(1.6*sin(clock*.05),0.,.7*sin(clock*.031))
	var middle=L.xyz(at,5.)+Vector3(-10.,0.,5.)+sway
	cam.position=middle+cam.basis.z*game.back
	game.aim=middle

func tick(dt:float):
	if not on:return
	clock+=dt
	var c=game.climate
	c.forced=sky()
	c.advance(dt*PACE)
	game.advance_sky(dt)
	view()
	# The lamp in the hut burns unevenly: whatever feeds it is about to run out.
	var weak=.78+.22*sin(clock*1.9)*sin(clock*.67)
	if sin(clock*.41)>.93:weak*=.35+.4*absf(sin(clock*23.))
	lit=[[at+Vector2(3.4,4.),1.5,1.15*weak,9.]]

# The red lamp at the top: a slow breath.
func beacon()->float:
	return smoothstep(.1,.9,.5+.5*sin(clock*1.55))
