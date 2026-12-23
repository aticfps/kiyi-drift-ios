extends RefCounted
const L=preload("res://world/land.gd")
const Flyover=preload("res://world/flyover.gd")
var p:=Vector2.ZERO
var v:=Vector2.ZERO
var yaw:=0.
var turn:=0.
var steering:=0.
var slip:=0.
var wet:=0.
var forward_speed:=0.
var longitudinal:=0.
var side_acc:=0.
var hit:=0.
var point:=Vector2.ZERO
var inward:=Vector2.ZERO
var damage:=0.
var engine:=0.
var pull:=0.
# Bent suspension per corner: front left, front right, rear left, rear right.
var corners:=[0.,0.,0.,0.]
# True while a damaged engine misfires this step; read by sound and smoke.
var misfire:=false
var energy:=0.
# Life left in each headlight and tail light, left then right, how far a knocked
# headlight points off (radians), and the lamps that broke in this step.
var lamps:=[1.,1.]
var tails:=[1.,1.]
var lamp_bend:=[0.,0.]
var smashed:=[]
# What gives way when it is hit (world/breakage.gd): disc -> [speed needed by a car of a ton,
# mass, ..., all discs of the same thing]. Listed in `broke` as [disc, direction, speed].
var frail:={}
var broke:=[]
var passed:={}
var struck:=Vector3.ZERO
# Snow lying per band of cold, cm (world/climate.gd). Empty means none.
var snow:=PackedFloat32Array()
# The wind on the map, m/s. What it does to the car depends on its size and weight.
var gale:=Vector2.ZERO
# What rain, ice and hail leave of the grip of a dry road (world/exposure.gd).
var slick:=1.
var pack=preload("res://drive/snowpack.gd").new()
var powder:=0.
var frost:=0.
var spin:=0.
var surfaces=[]
var grid={}
var indexed=-1
# The world bumps this when chunks add or remove solids.
var solids_version:=0
var indexed_version:=-1
var elapsed:=0.
# Five-speed automatic with saloon gearing: tall gears, early shifts when cruising,
# so a steady run sits near 4000 rpm. Top road speed of each gear at the rev limit, in m/s.
const GEAR_TOP=[8.5,14.,20.,27.,36.]
# Force per gear relative to the old single-ratio drive (10.2), so average pull is unchanged.
const GEAR_PULL=[1.28,1.1,1.05,1.03,.97]
const IDLE=800.
const REDLINE=6200.
# Upshift points: hard acceleration, and gentle running or cruising.
const SHIFT_HARD=5200.
const SHIFT_EASY=3300.
# Time spent holding speed with the throttle open; early upshifts wait for it.
var cruise:=0.
var gear:=0
var rpm:=IDLE
# Engine speed the drivetrain actually sees; rpm above is smoothed for sound and gauges.
var drive_rpm:=IDLE
var shift_timer:=0.
# +1 after an upshift, -1 after a downshift, 0 otherwise. Read once per step by sound and HUD.
var shifted:=0
# Set when the throttle is lifted near the limiter, for an exhaust pop.
var lift_pop:=false
var last_gas:=0.
# Ground under the car for grip and sound (see land.gd).
var ground_kind:=0
var ground:=Vector3.ONE
# Up and down: drive/springs.gd. air: how far the lowest wheel is off the ground.
var springs=preload("res://drive/springs.gd").new()
var air:=0.
var contact:=1.
var airtime:=0.
var drop:=0.
var rolled:=0.
var before:=[0.,0.,0.,0.]
# Downward speed at touchdown in m/s, set for one step.
var landed:=0.
var flying:=false
# Half width and half length of the body for collisions, and the corner rounding.
const Makes=preload("res://drive/makes.gd")
var kind:="coupe"
var body:=Vector2(1.,2.4)
var fore:=1.46
var aft:=1.42
var track:=.862
# See drive/makes.gd.
var vigour:=1.
var top:=1.
var hold_on:=1.
var soft:=1.
var kg:=1050.
var flank:=3.3
var front_area:=.72
var lens:=[Vector2(-.62,-2.35),Vector2(.62,-2.35),Vector2(-.64,2.32),Vector2(.64,2.32)]
# What hangs on the rope: weight against its own, and how much it drags, m/s2.
var load_share:=0.
var load_drag:=0.
const CORNER:=.3

# Only solids around the car are indexed: whole towns come and go in the distance, and
# indexing all of them stalled the frame each time. A lookup reaches 32 m at most, so the
# index holds until the car has moved INDEX_MOVE.
const INDEX_REACH:=64.
const INDEX_MOVE:=28.
var indexed_at:=Vector2.INF
# The streamed world (world/world.gd). It hands out nearby solids by chunk and raises
# solids_version only for changes near the car. Without it `surfaces` is searched.
var world=null
# 0 with the engine off, 1 pulling as it should.
var power:=1.
# How flat each tyre is, 0 hard .. 1 flat, 7 with no wheel, in the order of the wheels of coupe.gd:
# front left, rear left, front right, rear right.
var flats:=[0.,0.,0.,0.]
# What each tyre has been through, 1 bursts it, and the one that burst in this step or -1.
var strain:=[0.,0.,0.,0.]
var burst:=-1
# Discs that come and go without the world, as for the walker.
var extra=[]

# Becomes another kind of car. Where it stands and what is broken stays.
func make(what:String):
	kind=what
	var m=Makes.KINDS[what]
	body=m.half
	fore=m.fore
	aft=m.aft
	track=m.track
	vigour=m.pull
	top=m.top
	hold_on=m.hold
	soft=m.soft
	kg=m.kg
	flank=m.flank
	front_area=m.front
	springs.fit(m)
	lens=[Vector2(-m.side,.02-m.nose),Vector2(m.side,.02-m.nose),Vector2(-m.side-.02,m.rear-.04),Vector2(m.side+.02,m.rear-.04)]
	load_share=0.
	load_drag=0.

func streamed()->bool:
	return world!=null and is_same(surfaces,world.obstacles)

func stale()->bool:
	if indexed_version!=solids_version or p.distance_squared_to(indexed_at)>INDEX_MOVE*INDEX_MOVE:return true
	return indexed<0 or (indexed!=surfaces.size() and not streamed())

func index_solids():
	grid.clear()
	indexed=surfaces.size()
	indexed_version=solids_version
	indexed_at=p
	for obj in (world.solids_near(p,INDEX_REACH) if streamed() else surfaces):
		if absf(obj.x-p.x)>INDEX_REACH or absf(obj.y-p.y)>INDEX_REACH:continue
		var cell=Vector2i(floori(obj.x/16.),floori(obj.y/16.))
		if not grid.has(cell):grid[cell]=[]
		grid[cell].append(obj)

# Solids in the car's own 16 m cell and the eight around it, collected as it enters one.
var around:=[]
var around_cell:=Vector2i(999999,999999)
func close_solids()->Array:
	var fresh=stale()
	if fresh:index_solids()
	var cell=Vector2i(floori(p.x/16.),floori(p.y/16.))
	if fresh or cell!=around_cell:
		around_cell=cell
		around=[]
		for dx in range(-1,2):
			for dz in range(-1,2):
				around.append_array(grid.get(cell+Vector2i(dx,dz),[]))
	return around


# Lamps sit in the corners: glass near the point of impact cracks first, a hard hit
# reaches across the whole front. A cracked headlight is also knocked out of line.
func knock_lamps():
	var force=2.1*sqrt(energy)
	var spread=1.05+1.1*energy
	for i in 2:
		var side=-1. if i==0 else 1.
		for set in [[lamps,lens[i]],[tails,lens[i+2]]]:
			var harm=force*(1.-smoothstep(.2,spread,point.distance_to(set[1])))
			if harm<=.02 or set[0][i]<=.25:continue
			set[0][i]=maxf(0.,set[0][i]-harm)
			if set[0][i]<=.25:smashed.append(set[1])
			elif set[0]==lamps:lamp_bend[i]=clampf(lamp_bend[i]+side*harm*.34,-.3,.3)

# high: how high it stood, if that was on a deck.
func reset(start:Vector2,angle:float,high:=-INF):
	pack.clear()
	powder=0.
	frost=0.
	spin=0.
	longitudinal=0.
	side_acc=0.
	p=start
	damage=0.
	lamps=[1.,1.]
	tails=[1.,1.]
	lamp_bend=[0.,0.]
	smashed=[]
	engine=0.
	pull=0.
	corners=[0.,0.,0.,0.]
	misfire=false
	wet=0.
	energy=0.
	v=Vector2.ZERO
	yaw=angle
	turn=0.
	steering=0.
	hit=0.
	forward_speed=0.
	slip=0.
	elapsed=0.
	gear=0
	rpm=IDLE
	shift_timer=0.
	shifted=0
	lift_pop=false
	last_gas=0.
	cruise=0.
	flats=[0.,0.,0.,0.]
	strain=[0.,0.,0.,0.]
	burst=-1
	springs.low=[0.,0.,0.,0.]
	springs.settle(start,angle,high+Flyover.STEP_UP)
	on_deck=Flyover.top(p,reach_up())>-INF
	Flyover.level=reach_up()
	sunk=0.
	aloft=false
	ashore=[start,angle]
	air=0.
	contact=1.
	airtime=0.
	landed=0.
	flying=false

# How much an axle ploughs: nothing on a dusting, 1 in ankle-deep powder, more above that.
func loose_depth(axle:Vector2,cover:float,road:=PackedFloat32Array(),depth:=18.)->float:
	if cover<=0.:return 0.
	cover*=lerpf(.25,1.,smoothstep(2.,16.,depth))+.4*smoothstep(24.,75.,depth)
	if road.is_empty():road=Flyover.road(axle,reach_up())
	var loose=lerpf(.14,1.,smoothstep(4.,6.4,absf(road[0])))
	var offset=Vector2.RIGHT.rotated(yaw)*track
	var packed=(pack.packed_at(axle-offset)+pack.packed_at(axle+offset))*.5
	return cover*loose*(1.-.82*packed)

# The body on its springs: loads for the grip, and flight where the ground falls away.
func ride(dt:float):
	var limp=0.
	for i in 4:
		limp=maxf(limp,minf(flats[i],1.))
		var sunk=(.2 if flats[i]>2. else .1*minf(1.,flats[i]/.8))+.088*powder
		springs.low[i]=move_toward(springs.low[i],sunk,.5*dt)
	# A flat tyre slaps round once a turn of the wheel.
	var slap=limp*(.5+.5*sin(rolled/.415))*smoothstep(1.,5.,absf(forward_speed))
	springs.step(dt,p,yaw,v.dot(Vector2.UP.rotated(yaw)),Vector2(longitudinal,side_acc)*contact,slap)
	air=springs.clear
	contact=clampf(springs.held()*1.12,0.,1.)
	if air>.03:
		flying=true
		drop=springs.rise
	if flying:
		airtime+=dt
		drop=minf(drop,springs.rise)
		if springs.held()>.05:
			var under=0.
			for i in 4:under+=minf((springs.ground[i]-before[i])/dt,springs.CLIMB*v.length()+springs.CLIMB_LEAST)*.25
			landed=maxf(0.,under-drop)
			flying=false
			airtime=0.
	for i in 4:before[i]=springs.ground[i]
	# A kerb or the rim of a hole at speed: the tyre is pinched, the arm takes a knock.
	if springs.kicked>=0:
		var blow=maxf(0.,springs.kick*absf(forward_speed)-.62)
		if blow>0.:wear(springs.kicked,blow*.62)

# Tells the tyre at wheel i what it had to take.
func wear(i:int,much:float):
	if flats[i]>=.8:return
	strain[i]+=much
	if strain[i]>=1.:
		strain[i]=0.
		burst=i

# Torque falls away at both ends of the rev range and peaks around 4.5-5.5k.
static func torque(r:float)->float:
	return .7+.3*smoothstep(1200.,3600.,r)-.14*smoothstep(4800.,REDLINE,r)

func gearbox(dt:float,gas:float,u:float):
	shifted=0
	shift_timer=maxf(0.,shift_timer-dt)
	var road=absf(u)
	if power<=0.:gas=0.
	var target=(IDLE if power>0. else 0.)+(REDLINE-IDLE)*clampf(road/GEAR_TOP[gear],0.,1.)
	# Wheelspin and a slipping clutch at low speed let the engine rev above road speed.
	var free=maxf(gas,0.)*(1.-smoothstep(.5,3.,road))*(1600.+600.*float(gear==0))
	target=minf(REDLINE,maxf(target,IDLE+free)+spin*1200.)
	if gas<=0. or shift_timer>0.:target=lerpf(target,IDLE+(REDLINE-IDLE)*clampf(road/GEAR_TOP[gear],0.,1.),.85)
	drive_rpm=target
	rpm=lerpf(rpm,target,1.-exp(-dt*(14. if gas>0. else 7.)))
	if power<=0. and rpm<60.:rpm=0.
	lift_pop=last_gas>.6 and gas<.1 and rpm>SHIFT_HARD
	last_gas=gas
	if u< -.5:
		gear=0
		return
	# Already past this gear's limit (respawn, long downhill): pick the right gear without a clutch gap.
	while gear<GEAR_TOP.size()-1 and road>GEAR_TOP[gear]*.92:gear+=1
	var road_rpm=IDLE+(REDLINE-IDLE)*clampf(road/GEAR_TOP[gear],0.,1.)
	# Hold the gear in corners and slides until the limiter, as a driver would mid-drift.
	var hold=(slip>.2 or absf(steering)>.45) and road_rpm<REDLINE-60.
	# Pulling hard it revs out; once the car stops gaining speed it changes up early.
	cruise=cruise+dt if longitudinal<1.2 and gas>.2 and slip<.2 else 0.
	var easy=cruise>.6 and road/GEAR_TOP[gear+1 if gear<GEAR_TOP.size()-1 else gear]*REDLINE>1900.
	var point=SHIFT_EASY if easy else SHIFT_HARD
	if gear<GEAR_TOP.size()-1 and road_rpm>point and gas>.2 and shift_timer<=0. and not hold:
		gear+=1
		shifted=1
		shift_timer=.13
	elif gear>0 and road<GEAR_TOP[gear-1]*(.5 if gas>.2 else .36):
		gear-=1
		shifted=-1
		shift_timer=.08

func step(dt:float,gas:float,steer:float,brake:bool):
	elapsed+=dt
	Flyover.level=reach_up()
	energy=0.
	hit=0.
	landed=0.
	burst=-1
	if sunk>0.:
		sink(dt)
		return
	if springs.spill.over():
		tumble(dt,gas)
		return
	# What the springs press on the road, from the step before.
	var c=contact
	var on_front=clampf((springs.load[0]+springs.load[2])*.5,0.,1.7)
	var on_rear=clampf((springs.load[1]+springs.load[3])*.5,0.,1.7)
	var f=Vector2.UP.rotated(yaw)
	var r=Vector2.RIGHT.rotated(yaw)
	var old_v=v
	var u=v.dot(f)
	var side=v.dot(r)
	var speed=v.length()
	var water=water_at(p)
	aloft=water<-2. and stand()>.55
	wet=0. if aloft else 1.-smoothstep(-.93,1.68,water)
	if water>1.:ashore=[p,yaw,stand()]
	# Separate front and rear contacts so crossing the verge changes grip progressively.
	var front=p+f*fore
	var rear=p-f*aft
	var up=reach_up()
	var road_front=Flyover.road(front,up)
	var road_rear=Flyover.road(rear,up)
	var lying=0. if snow.is_empty() else snow[-1]
	var sf=0.
	var sr=0.
	var depth_front=0.
	var depth_rear=0.
	if lying>0.:
		depth_front=L.snow_depth(front,snow,road_front)
		depth_rear=L.snow_depth(rear,snow,road_rear)
		sf=L.covered(depth_front)
		sr=L.covered(depth_rear)
	frost=(sf+sr)*.5
	var df=loose_depth(front,sf,road_front,depth_front)
	var dr=loose_depth(rear,sr,road_rear,depth_rear)
	powder=(df+dr)*.5
	# Surface grip fades out under snow so winter handling is unchanged.
	var gf=L.ground(front,road_front).lerp(Vector3(1.,0.,1.),sf)
	var gr=L.ground(rear,road_rear).lerp(Vector3(1.,0.,1.),sr)
	ground=(gf+gr)*.5
	on_deck=Flyover.top(p,up)>-INF
	ground_kind=L.ground_kind(p) if not on_deck else L.PAVING
	var packed_grip=lerpf(1.,.62,frost)
	var front_bent=minf(1.6,(corners[0]+corners[1])*.5+(flats[0]+flats[2])*.8)
	var rear_bent=minf(1.6,(corners[2]+corners[3])*.5+(flats[1]+flats[3])*.8)
	var limp=flats[0]+flats[1]+flats[2]+flats[3]
	var fast=smoothstep(3.,15.,speed)
	var coasting=absf(gas)<.03
	var stopping=u*gas<0.
	var direction=-1. if u<-.5 else 1.
	var throttle=0. if stopping or brake else absf(gas)
	var catching=steer*side>0. and absf(side)>1.
	var response=6.7 if catching else (5.6 if absf(steer)<.08 else 4.2)
	steering=move_toward(steering,steer,dt*response)
	# A bent front axle limits how far the wheels turn.
	var angle=steering*lerpf(.49,.295,fast)*(1.-.22*front_bent)
	var front_scrub=side+fore*turn-u*tan(angle)
	var rear_scrub=side-aft*turn
	var front_cap=10.4*(1.-.44*sf-.085*df)*lerpf(1.,on_front,.6)*hold_on
	var rear_cap=10.1*(1.-.43*sr-.09*dr)*lerpf(1.,on_rear,.6)*hold_on
	var spin_target=throttle*clampf(.7*sr+.23*dr+.45*fast*absf(steering)+absf(rear_scrub)*.046,0.,1.)
	spin=lerpf(spin,spin_target,1.-exp(-dt*6.))
	var lock_factor=.12 if brake else 1.-.39*spin-.2*fast*absf(steering)*throttle
	front_cap*=gf.x*lerpf(slick,1.,sf)
	rear_cap*=gr.x*lerpf(slick,1.,sr)
	# A bent corner scrubs and holds less.
	front_cap*=1.-.24*front_bent
	rear_cap*=1.-.36*rear_bent
	front_cap*=1.-.19*fast*absf(steering)
	var front_force=clampf(-front_scrub*(2.68-sf*.95)*gf.x,-front_cap,front_cap)*c
	var rear_force=clampf(-rear_scrub*(2.64-1.01*sr)*gr.x*lock_factor,-rear_cap*lock_factor,rear_cap*lock_factor)*c
	# Blend tyre torque with speed-sensitive steering assist for digital controls.
	var rate=steering*lerpf(1.41,1.62,fast)*smoothstep(0.,5.,speed)*direction*c
	rate*=1.-frost*.28-.075*powder
	if brake:rate*=1.33
	var moment=(front_force*fore-rear_force*aft)*.145
	rate+=(pull+clampf(.16*(flats[2]+flats[3]-flats[0]-flats[1]),-.5,.5))*smoothstep(1.,15.,speed)
	if wet>.84 and speed<4.5:
		rate=steering*1.3*signf(gas if gas!=0. else u)
	if water<-1.25 and gas>0. and not aloft:
		var land=L.shore_normal(p)
		var tangent=land.orthogonal()
		if tangent.dot(f)<0.:tangent=-tangent
		var away=(tangent+land*.43).normalized()
		rate+=clampf(f.angle_to(away)*2.7,-2.2,2.2)*smoothstep(1.25,2.4,-water)
	var response_yaw=(5.75-1.95*frost)*(1.32 if catching else 1.)
	# In the air the body keeps the spin it left the ground with.
	turn=lerpf(turn,rate+moment/response_yaw,1.-exp(-dt*response_yaw*c))
	yaw=wrapf(yaw+turn*dt,-PI,PI)
	gearbox(dt,gas,u)
	var drive=gas*7.*(1.-engine*.34)
	if gas>0.:
		# The clutch is open for a moment while changing up.
		var cut=0. if shift_timer>.04 and shifted!=-1 and gear>0 and shift_timer>0. else 1.
		var limiter=1.-smoothstep(.985,1.,absf(u)/GEAR_TOP[gear]) if gear==GEAR_TOP.size()-1 else 1.
		drive=gas*10.2*GEAR_PULL[gear]*torque(drive_rpm)/.94*cut*limiter*(1.-engine*.34)
	drive*=(1.-.24*sr-.10*dr)*power*vigour/(1.+.6*load_share)
	# A hurt engine stumbles under load.
	misfire=engine>.3 and gas>.3 and sin(elapsed*17.3+sin(elapsed*2.9)*3.)*sin(elapsed*5.1)>.72-engine*.5
	if misfire:drive*=1.-.6*engine
	drive*=ground.z*c
	if stopping:drive=gas*15.*packed_grip*lerpf(1.,ground.x,.8)*c
	if u< -6.4 and gas<0:drive=0.
	if brake:drive*=.22
	var drag=(.48+speed*.064+powder*soft*(.44+.079*speed)+ground.y*soft*(1.+speed*.05)+load_drag)*c+.021*speed*speed
	if coasting:drag+=2.45*packed_grip*c
	if brake:drag+=5.2*packed_grip*ground.x*c
	if limp>0.:drag+=limp*(1.1+.12*speed)*c
	# In gear the dead engine holds it back a little.
	if power<=0. and speed>1.5:drag+=.5*c
	var friction=front_force+rear_force
	var slope=springs.fall
	# What pushes it up a hill pushes it back as well: the harder the wheels press, the more.
	var pulled=-slope*springs.G/(1.+slope.length_squared())*(minf(springs.held(),6.) if c>=1. else c)
	# Across the hill the tyres hold the car as long as they are not sliding anyway.
	var aslant=pulled.dot(r)
	pulled-=r*signf(aslant)*minf(absf(aslant),.55*(front_cap+rear_cap)*.5)*(1.-smoothstep(.6,2.5,absf(side)))
	v+=(f*drive+r*friction+pulled)*dt
	# The wind presses on the flank and on the nose, by the square of how fast the air goes
	# past; the still air's part is in the drag above. The tyres hold a car that stands.
	if gale!=Vector2.ZERO and speed>.6:
		var past=gale-v
		var press=.6*past.length()/kg
		var sideways=press*past.dot(r)*flank
		v+=(r*sideways+f*(press*past.dot(f)+.6*v.length()/kg*u)*front_area)*dt
		# It gets hold a little before the middle, so the nose is pushed away from it.
		turn+=sideways*.11*fast*dt
	v=v.move_toward(Vector2.ZERO,(drag+wet*(1.95+speed*.24)*c)*dt)
	if speed<.14 and abs(gas)<.01 and c>.9:v=Vector2.ZERO
	v=v.limit_length(21.*top*(1.-.22*engine))
	p+=v*dt
	rolled=fmod(rolled+v.dot(f)*dt,.415*TAU*64.)
	ride(dt)
	var depth=water_at(p)
	if depth< -2.45 and stand()>.55:pass
	elif depth< -DEEP and aloft:plunge()
	elif depth< -2.45:
		var n=L.shore_normal(p)
		# Fallen into a stream it is a way out; from the bank nothing gets in that far.
		var back=-2.44-depth
		p+=n*(back if back<.4 else dt*2.2)
		v-=n*minf(0.,v.dot(n))*1.08
	against(dt,gas,f,r)
	wounded()
	trip(r,side)
	if landed>7.:
		# Hard landings bend the suspension a little everywhere.
		var jolt=minf(.25,(landed-7.)*.04)
		damage=minf(1.,damage+jolt*.5)
		for i in 4:corners[i]=minf(1.,corners[i]+jolt)
	forward_speed=v.dot(f)
	slip=clampf((abs(side)+abs(turn)*1.26)/8.,0.,1.)
	longitudinal=clampf((v-old_v).dot(f)/dt,-15.,12.)
	side_acc=clampf((v-old_v).dot(r)/dt,-17.,17.)

# What stands in the way of the body.
func against(dt:float,gas:float,f:Vector2,r:Vector2):
	struck=Vector3.ZERO
	smashed=[]
	broke.clear()
	passed.clear()
	var levels=world.levels if world!=null else {}
	var feet=stand()
	for obj in (close_solids() if extra.is_empty() else close_solids()+extra):
		var reach=obj.z+body.y+CORNER
		if abs(obj.x-p.x)>reach or abs(obj.y-p.y)>reach:continue
		var obstacle=Vector2(obj.x,obj.y)
		# Closest point on the body: a rectangle with slightly rounded corners.
		var rel=obstacle-p
		var across=rel.dot(r)
		var along=rel.dot(f)
		var inner=body-Vector2(CORNER,CORNER)
		var clamped=Vector2(clampf(across,-inner.x,inner.x),clampf(along,-inner.y,inner.y))
		var core=p+r*clamped.x+f*clamped.y
		var offset=core-obstacle
		var sep=offset.length()
		if sep>=obj.z+CORNER or Flyover.misses(obj,levels,feet,1.5,on_deck):continue
		var normal=offset/maxf(.0001,sep)
		if sep<.0001:
			# Centre of the obstacle is inside the body: leave by the nearest side.
			var gap=inner-Vector2(absf(across),absf(along))
			normal=-r*signf(across) if gap.x<gap.y else -f*signf(along)
			if across==0. and gap.x<gap.y:normal=r
			sep=-minf(gap.x,gap.y)
		var arm=core-p-normal*CORNER
		var lever=arm.cross(normal)
		var impact=maxf(-v.dot(normal)-turn*lever,0.)
		var weak=frail.get(obj)
		if weak!=null:
			if passed.has(obj):continue
			var held=weak[0]*sqrt(1000./kg)
			if impact>held or (weak[0]<=.12 and gas>.2):
				# It breaks: that costs the work of breaking it, and it is carried along.
				var left=sqrt(maxf(0.,impact*impact-held*held))*kg/(kg+weak[1])
				var lost=(impact-left)/(1.+lever*lever*.52)
				for s in weak[5]:passed[s]=true
				broke.append([obj,(v.normalized()*.7-normal*.5).normalized(),impact])
				if lost+impact*.05>hit:
					hit=lost+impact*.05
					struck=obj
					point=arm.rotated(-yaw)
					inward=normal.rotated(-yaw)
				v+=normal*lost
				turn=clampf(turn+lever*lost*.52,-4.,4.)
				continue
			# It holds, but the next knock finds it weaker; leaning on it does the rest.
			if impact>.8:weak[0]*=1.-.55*pow(impact/held,2.)
			elif gas>.2 and weak[0]<4.4:weak[0]=maxf(.1,weak[0]-dt*9.*gas)
		if impact>hit:
			struck=obj
			point=arm.rotated(-yaw)
			inward=normal.rotated(-yaw)
			hit=impact
		p+=normal*(obj.z+CORNER-sep)
		var impulse=impact*1.23/(1.+lever*lever*.52)
		v+=normal*impulse
		turn=clampf(turn+lever*impulse*.52,-4.,4.)

# What a blow does to it.
func wounded():
	if hit<=3.:return
	energy=clampf((hit*hit-9.)/338.,0.,1.)
	damage=minf(1.,damage+energy*.64)
	engine=minf(1.,engine+energy*smoothstep(.8,2.,-point.y))
	pull=clampf(pull+energy*point.x*.21,-.18,.18)
	var corner=(0 if point.y<0. else 2)+(1 if point.x>0. else 0)
	corners[corner]=minf(1.,corners[corner]+energy*.9)
	knock_lamps()
	# The wheel nearest to a hard blow may lose its tyre on the edge.
	var near=(0 if point.x<0. else 2)+(1 if point.y>0. else 0)
	if point.distance_to(springs.wheels[near])<1.05:wear(near,maxf(0.,energy-.12)*1.7)

# --- Over ---------------------------------------------------------------------------------

# Sideways at speed the wheels may be caught: by a kerb, by something low, by a hummock in
# soft ground, by coming down across the way it flies. Slow, or with the weight low, it
# only heaves.
func trip(r:Vector2,side:float):
	if frost>.35 or absf(side)<3. and hit<3.:return
	var caught=0.
	if springs.kicked>=0 and springs.kick>.055 and springs.wheels[springs.kicked].x*side>0.:caught=side*.64
	if landed>1.6 and absf(side)>4.:caught=signf(side)*maxf(absf(caught),minf(absf(side),landed*1.1))
	if absf(side)>8.5 and contact>.7 and clod(p+r*signf(side)*track):caught=signf(side)*maxf(absf(caught),absf(side)*.9)
	var twist=-signf(caught)*springs.spill.caught(caught)
	# Something low in the flank takes the sill away under the weight.
	if hit>3. and absf(inward.x)>.7 and world!=null:
		var top=world.tops.get(struck,9.)*.5
		if top<springs.tall:
			var under=signf(inward.x)*hit*1.1*(springs.tall-top+.18)/(springs.roll_mass+track*track*.6)
			if absf(under)>absf(twist):twist=under
	if twist!=0. and springs.tip(twist):go_over(r,twist)

func go_over(r:Vector2,twist:float):
	p+=r*springs.spill.start(springs,twist)
	# What turned it is gone from its way.
	var now=v.dot(r)
	v+=r*(-twist*springs.tall-now)*.55
	flying=false
	airtime=0.

# Soft ground is not even: now and then a clod or a root stands up in it.
static func clod(at:Vector2)->bool:
	if Flyover.covered(at,0.):return false
	var road=L.road_at(at)
	if absf(road[0])<4.8 or L.ground_kind(at)!=L.GRASS:return false
	return preload("res://world/surface.gd").toss(floori(at.x/2.5),floori(at.y/2.5),9)<.07

func tumble(dt:float,gas:float):
	var over=springs.spill
	turn*=exp(-dt*(1.4 if over.on else 9.))
	yaw=wrapf(yaw+turn*dt,-PI,PI)
	var f=Vector2.UP.rotated(yaw)
	var r=Vector2.RIGHT.rotated(yaw)
	v=over.step(dt,p,yaw,v)
	p+=v*dt
	gearbox(dt,gas if over.on else 0.,0.)
	springs.load=[0.,0.,0.,0.]
	springs.kicked=-1
	contact=0.
	air=0.
	steering=move_toward(steering,0.,dt*3.)
	spin=0.
	against(dt,0.,f,r)
	wounded()
	# Sheet metal, lamps and the engine under it all get their share.
	if over.blow>1.4:
		var much=clampf((over.blow*over.blow-2.)/70.,0.,.5)
		damage=minf(1.,damage+much*.5)
		engine=minf(1.,engine+much*.22)
		var at=0 if over.spot.x<0. else 1
		for i in [at,at+2]:corners[i]=minf(1.,corners[i]+much*.4)
		if much>.12 and lamps[at]>.25:lamps[at]=maxf(.26,lamps[at]-much)
	forward_speed=v.dot(f)
	slip=0.
	longitudinal=0.
	side_acc=0.
	var depth=water_at(p)
	if depth>1.:ashore=[p,yaw,stand()]
	if depth< -DEEP and stand()<.55:
		plunge()
		return
	if over.upright():
		p+=r*sin(wrapf(over.roll,-PI,PI))*springs.tall
		springs.land(p,yaw)
		contact=1.

# --- Into the water -------------------------------------------------------------------------

# This far from the bank a car no longer finds the bottom; a man swims there too.
const DEEP:=8.
# Seconds since it went into deep water from above, from a bridge that is; 0 when it has not.
var sunk:=0.
# Over deep water and not in it yet.
var aloft:=false
# Where it last stood on dry ground, and how it was turned.
var ashore:=[Vector2.ZERO,0.]
# How fast it hit the water, m/s.
var plunged:=0.

# On a road above the ground (world/flyover.gd).
var on_deck:=false

# Up to which height a deck still counts as under its wheels.
func reach_up()->float:return stand()+Flyover.STEP_UP

# Metres to the shore; on a deck there is none.
func water_at(q:Vector2)->float:
	return L.drive_dist(q) if Flyover.top(q,reach_up())==-INF else 99.

# Height of its floor over the sea.
func stand()->float:
	var over=springs.spill
	return over.high-cos(over.roll)*springs.tall if over.over() else springs.y

func plunge():
	sunk=.001
	aloft=false
	plunged=absf(springs.spill.rise if springs.spill.over() else springs.rise)
	springs.rise=0.
	flying=false
	airtime=0.
	air=0.
	turn*=.4

# A closed car swims for a few seconds, nose down for its engine, then the water is in and it
# goes under.
func sink(dt:float):
	sunk+=dt
	wet=1.
	contact=0.
	air=0.
	spin=0.
	slip=0.
	springs.load=[0.,0.,0.,0.]
	springs.kicked=-1
	steering=move_toward(steering,0.,dt*2.)
	turn*=exp(-dt*1.6)
	yaw=wrapf(yaw+turn*dt,-PI,PI)
	v*=exp(-dt*1.9)
	# Out from under the bridge.
	var road=L.road_at(p)
	if absf(road[0])<7.6 and road[6]<=1.:v+=Vector2(-road[5],road[4])*(1. if road[0]>0. else -1.)*dt*4.
	var to=p+v*dt
	if L.drive_dist(to)<-DEEP*.8:p=to
	else:v=Vector2.ZERO
	var full=smoothstep(2.4,7.5,sunk)
	var float_=-.72+.07*sin(sunk*3.1)*(1.-full)-.5*exp(-sunk*2.6)*sin(sunk*5.)*minf(1.,plunged*.16)
	var aim=float_-2.6*full
	springs.y=lerpf(springs.y,aim,1.-exp(-dt*5.))
	springs.tilt=lerpf(springs.tilt,-.1-.42*smoothstep(.6,5.,sunk),1.-exp(-dt*1.5))
	springs.roll=lerpf(springs.roll,.09*sin(sunk*1.3),1.-exp(-dt*1.8))
	var over=springs.spill
	if over.over():
		over.on=true
		over.lies=false
		over.blow=0.
		over.rub=0.
		over.high=lerpf(over.high,aim+.35,1.-exp(-dt*5.))
		over.tilt=springs.tilt
	forward_speed=v.dot(Vector2.UP.rotated(yaw))
	longitudinal=0.
	side_acc=0.
	gearbox(dt,0.,0.)

# On dry ground again: the way out of the water where nobody has to swim.
func haul():
	p=ashore[0]
	yaw=ashore[1]
	# Off a bridge the last dry spot is its very edge: back in a lane, not half over the side.
	var road=L.road_at(p)
	if absf(road[0])>2.2 and L.on_bridge(L.on_axis(p,road)):
		p=L.on_axis(p,road)+Vector2(-road[5],road[4])*signf(road[0])*2.
	v=Vector2.ZERO
	turn=0.
	sunk=0.
	aloft=false
	springs.settle(p,yaw,(ashore[2]+Flyover.STEP_UP) if ashore.size()>2 else -INF)

# Puts it on its wheels again, by hand or with a lever.
func set_right():springs.spill.turn_back()
