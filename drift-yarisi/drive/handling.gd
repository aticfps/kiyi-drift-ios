extends RefCounted
# Oyunun arabası: motor, vites, lastik, zemin, kar ve hasar oyundaki drive/handling.gd ile
# aynıdır. Yarış için eklenenler: açısı gazla ve direksiyonla tutulan drift (slide), turbo,
# pistin duvarı (fence) ve arabaların birbirine çarpması (race/rivals.gd). Su, köprü,
# devrilme ve patlayan lastik burada yoktur.
const L=preload("res://world/land.gd")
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
var struck:=Vector3.ZERO
# Snow lying per band of cold, cm (world/climate.gd). Empty means none.
var snow:=PackedFloat32Array()
# What rain, ice and hail leave of the grip of a dry road (world/exposure.gd).
var slick:=1.
# Yolun derisi (race/skin.gd); boşsa yol her yerde aynıdır. felt: ön ve arka dingilin altı.
var skin=null
var felt:=[[1.,0.,0.,0.,0],[1.,0.,0.,0.,0]]
# Rüzgârın haritadaki hızı, m/s; arabaya etkisi boyuna ve ağırlığına bağlıdır.
var gale:=Vector2.ZERO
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
var GEAR_TOP:=[8.5,14.,20.,27.,36.]
# Force per gear relative to the old single-ratio drive (10.2), so average pull is unchanged.
var GEAR_PULL:=[1.28,1.1,1.05,1.03,.97]
# Motora göre değişir (cars/engines.gd).
var IDLE:=800.
var REDLINE:=6200.
# Upshift points: hard acceleration, and gentle running or cruising.
var SHIFT_HARD:=5200.
var SHIFT_EASY:=3300.
# Vites arası boşluk, saniye.
var clutch:=.13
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
const CORNER:=.3

# Only solids around the car are indexed: whole towns come and go in the distance, and
# indexing all of them stalled the frame each time. A lookup reaches 32 m at most, so the
# index holds until the car has moved INDEX_MOVE.
const INDEX_REACH:=64.
const INDEX_MOVE:=28.
var indexed_at:=Vector2.INF
# 0 with the engine off, 1 pulling as it should.
var power:=1.

# --- Yarış ayarları -----------------------------------------------------------------------
# Arabanın kendi huyu (cars/list.gd): ön ve arka lastiğin tutuşu, rahat tuttuğu açı, dönme
# isteği, toparlaması, çekişi yerden ne kadar alabildiği, ön dingildeki ağırlık payı.
var bite_front:=1.
var bite_rear:=1.
var angle_most:=.84
var snap:=1.
var save:=1.
var driven:="fr"
var arm_front:=1.46
var arm_rear:=1.42
# Tork eğrisi; boşsa oyunun eski motoru. Turbonun dolduğu oran ve payı.
var curve:=[]
var lag:=0.
var spool_time:=.4
var spool:=0.
var family:=""
# Parçalardan (cars/kit.gd): fren gücü, el freninin sertliği, zırh; lastiğin ıslakta, karda ve toprakta geri kazandığı.
var stop:=1.
var hand:=1.
var armour:=0.
var rain:=0.
var winter:=0.
var loose:=0.
# Garajdaki yükseltmeler: motor, lastik.
var engine_up:=1.
var grip_up:=1.
# Turbo basılı ve deposu dolu: 0..1.
var boost:=0.
# Bir çarpmanın zararından ne kadarı kalır; oyunda 1'dir.
const TENDER:=.17
# Hava direnci: açık dünyada .021; pistte araba daha hızlı gider.
const AIR:=.0125
# Drift: 0 yol tutuyor, 1 tam yan. angle: burnun gidişe göre açısı, sağa dönerken artı.
var slide:=0.
var angle:=0.
# Gidiş yönünün dönme hızı, rad/s.
var sweep:=0.
# Sürücünün istediği açı. Direksiyon onu yavaş yavaş açar kapar; bırakılınca olduğu yerde durur
# ve ağır ağır söner. Araba bu açıya ağırlığıyla, savrularak gelir.
var want:=0.
# Yolun ne kadar büküldüğü, -1..1: direksiyonu geriden izler.
var pull:=0.
# Kaymanın açılma hızı, 0..1: arka birden kopmaz, gittikçe açılır.
var ease:=0.
# Kaymanın yanı, 1 ya da -1: öbür yana ancak el freniyle geçilir.
var lean:=0.
# El freni kaymayı başlattı ama kayma daha oturmadı: parmak çekilse de sürer.
var kick:=false
# Duvara sürtünme hızı, bu adımda, m/s.
var scraped:=0.

# Becomes another kind of car. Where it stands and what is broken stays.
func make(what:String):
	kind=what
	var m=Makes.kind(what)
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
	bite_front=m.grip[0] if m.has("grip") else 1.
	bite_rear=m.grip[1] if m.has("grip") else 1.
	angle_most=m.get("angle",.84)
	snap=m.get("snap",1.)
	save=m.get("save",1.)
	driven=m.get("drive","fr")
	arm_front=(fore+aft)*(1.-m.front_share) if m.has("front_share") else fore
	arm_rear=(fore+aft)*m.front_share if m.has("front_share") else aft
	family=m.get("engine","")
	var e=Makes.Engines.FAMILIES.get(family,{})
	IDLE=e.get("idle",800.)
	REDLINE=e.get("red",6200.)
	SHIFT_HARD=5200. if e.is_empty() else REDLINE*.9
	SHIFT_EASY=3300. if e.is_empty() else REDLINE*.532
	GEAR_TOP=m.get("tops",[8.5,14.,20.,27.,36.])
	GEAR_PULL=m.get("pulls",[1.28,1.1,1.05,1.03,.97])
	clutch=.13 if GEAR_TOP.size()<6 else .09
	curve=e.get("curve",[])
	lag=e.get("lag",0.)
	spool_time=e.get("spool",.4)
	if m.has("fx"):
		lag+=m.lag
		spool_time=maxf(spool_time,.4)*m.spool
	stop=m.get("stop",1.)
	hand=m.get("hand",1.)
	armour=m.get("armour",0.)
	rain=m.get("rain",0.)
	winter=m.get("winter",0.)
	loose=m.get("loose",0.)
	spool=0.
	lens=[Vector2(-m.side,.02-m.nose),Vector2(m.side,.02-m.nose),Vector2(-m.side-.02,m.rear-.04),Vector2(m.side+.02,m.rear-.04)]

func stale()->bool:
	return indexed<0 or indexed_version!=solids_version or p.distance_squared_to(indexed_at)>INDEX_MOVE*INDEX_MOVE

func index_solids():
	grid.clear()
	indexed=surfaces.size()
	indexed_version=solids_version
	indexed_at=p
	for obj in surfaces:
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

func reset(start:Vector2,heading:float):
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
	corners=[0.,0.,0.,0.]
	misfire=false
	wet=0.
	energy=0.
	v=Vector2.ZERO
	yaw=heading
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
	springs.low=[0.,0.,0.,0.]
	springs.settle(start,heading)
	slide=0.
	want=0.
	pull=0.
	ease=0.
	lean=0.
	kick=false
	angle=0.
	sweep=0.
	boost=0.
	scraped=0.
	air=0.
	contact=1.
	airtime=0.
	landed=0.
	flying=false

# How much an axle ploughs: nothing on a dusting, 1 in ankle-deep powder, more above that.
func loose_depth(axle:Vector2,cover:float,road:=PackedFloat32Array(),depth:=18.)->float:
	if cover<=0.:return 0.
	cover*=lerpf(.25,1.,smoothstep(2.,16.,depth))+.4*smoothstep(24.,75.,depth)
	if road.is_empty():road=L.road_at(axle)
	var loose=lerpf(.14,1.,smoothstep(4.,6.4,absf(road[0])))
	var offset=Vector2.RIGHT.rotated(yaw)*track
	var packed=(pack.packed_at(axle-offset)+pack.packed_at(axle+offset))*.5
	return cover*loose*(1.-.82*packed)

# The body on its springs: loads for the grip, and flight where the ground falls away.
func ride(dt:float):
	for i in 4:springs.low[i]=move_toward(springs.low[i],.088*powder,.5*dt)
	springs.step(dt,p,yaw,v.dot(Vector2.UP.rotated(yaw)),Vector2(longitudinal,side_acc)*contact)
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

# Torque falls away at both ends of the rev range and peaks around 4.5-5.5k.
func torque(r:float)->float:
	if not curve.is_empty():
		var at=clampf((r-IDLE)/(REDLINE-IDLE),0.,1.)*(curve.size()-1)
		var i=mini(int(at),curve.size()-2)
		return .94*lerpf(curve[i],curve[i+1],at-i)*(1.-lag*(1.-spool))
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
		shift_timer=clutch
	elif gear>0 and road<GEAR_TOP[gear-1]*(.5 if gas>.2 else .36):
		gear-=1
		shifted=-1
		shift_timer=.08

func step(dt:float,gas:float,steer:float,brake:bool,turbo:=false):
	elapsed+=dt
	energy=0.
	hit=0.
	landed=0.
	scraped=0.
	smashed=[]
	struck=Vector3.ZERO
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
	# Separate front and rear contacts so crossing the verge changes grip progressively.
	var front=p+f*fore
	var rear=p-f*aft
	var road_front=L.road_at(front)
	var road_rear=L.road_at(rear)
	var sf=0.
	var sr=0.
	var depth=0.
	if not snow.is_empty():
		depth=snow[0]
		sf=L.covered(depth)
		sr=sf
	# Kar lastiği karın aldığının bir kısmını geri verir, yağmur lastiği suyun.
	if winter!=0.:
		sf*=1.-winter
		sr*=1.-winter
	var film=slick+(1.-slick)*rain
	var film_f=film
	var film_r=film
	var hf=sf
	var hr=sr
	if skin!=null:
		felt=[skin.feel(road_front,speed,rain,winter,loose),skin.feel(road_rear,speed,rain,winter,loose)]
		film_f=slick*felt[0][0]
		film_r=slick*felt[1][0]
		film=(film_f+film_r)*.5
		# Ezilmiş kar daha iyi tutar; altındaki buz karın altından da duyulur.
		sf*=1.-.38*felt[0][1]
		sr*=1.-.38*felt[1][1]
		hf=sf*.4
		hr=sr*.4
	frost=(sf+sr)*.5
	var df=loose_depth(front,sf,road_front,depth)
	var dr=loose_depth(rear,sr,road_rear,depth)
	powder=(df+dr)*.5
	# Surface grip fades out under snow so winter handling is unchanged.
	var gf=L.ground(front,road_front).lerp(Vector3(1.,0.,1.),sf)
	var gr=L.ground(rear,road_rear).lerp(Vector3(1.,0.,1.),sr)
	if loose!=0.:
		gf.x*=1.+loose*(1.-smoothstep(1.06,1.25,gf.x))
		gr.x*=1.+loose*(1.-smoothstep(1.06,1.25,gr.x))
	ground=(gf+gr)*.5
	ground_kind=L.ground_kind(p)
	var packed_grip=lerpf(1.,.62,frost)
	var front_bent=minf(.5,(corners[0]+corners[1])*.5)
	var rear_bent=minf(.5,(corners[2]+corners[3])*.5)
	var fast=smoothstep(3.,15.,speed)
	var coasting=absf(gas)<.03
	var stopping=u*gas<0.
	var direction=-1. if u<-.5 else 1.
	var throttle=0. if stopping or brake else absf(gas)
	var catching=steer*side>0. and absf(side)>1.
	var response=6.7 if catching else (5.6 if absf(steer)<.08 else 4.2)
	steering=move_toward(steering,steer,dt*response)
	# A bent front axle limits how far the wheels turn.
	var lock=steering*lerpf(.49,.295,fast)*(1.-.22*front_bent)
	var front_scrub=side+fore*turn-u*tan(lock)
	var rear_scrub=side-aft*turn
	var tyres=hold_on*grip_up
	var front_cap=10.4*(1.-.44*sf-.085*df)*lerpf(1.,on_front,.6)*tyres*bite_front
	var rear_cap=10.1*(1.-.43*sr-.09*dr)*lerpf(1.,on_rear,.6)*tyres*bite_rear
	var spin_target=throttle*clampf(.7*sr+.23*dr+.45*fast*absf(steering)+absf(rear_scrub)*.046+.35*slide,0.,1.)
	spin=lerpf(spin,spin_target,1.-exp(-dt*6.))
	var lock_factor=.55/hand if brake else 1.-.39*spin-.2*fast*absf(steering)*throttle
	front_cap*=gf.x*lerpf(film_f,1.,hf)
	rear_cap*=gr.x*lerpf(film_r,1.,hr)
	# A bent corner scrubs and holds less.
	front_cap*=1.-.24*front_bent
	rear_cap*=1.-.36*rear_bent
	front_cap*=1.-.19*fast*absf(steering)
	var front_force=clampf(-front_scrub*(2.68-sf*.95)*gf.x,-front_cap,front_cap)*c
	var rear_force=clampf(-rear_scrub*(2.64-1.01*sr)*gr.x*lock_factor,-rear_cap*lock_factor,rear_cap*lock_factor)*c
	# Blend tyre torque with speed-sensitive steering assist for digital controls.
	var rate=steering*lerpf(1.41,1.62,fast)*smoothstep(0.,5.,speed)*direction*c
	rate*=1.-frost*.28-.075*powder
	rate*=lerpf(1.,snap,.6)
	# El freni yokken araba yapışıktır: burun, yolun döndüğünden öteye geçmez.
	var glue=0. if brake else smoothstep(.05,.17,absf(angle))*(1.-slide)*c*float(steering*angle>0. and u>4.)
	rate=lerpf(rate,sweep-angle*1.5,glue)
	var moment=(1.-glue)*(front_force*arm_front-rear_force*arm_rear)*.145
	# Direksiyon ortadayken burun gidilen yöne döner, karda da.
	if u>2.:rate-=clampf(atan2(-side,u),-.4,.4)*2.4*(1.-smoothstep(.1,.35,absf(steering)))*c
	var response_yaw=(5.75-1.95*frost)*(1.32*save if catching else 1.)
	var friction=front_force+rear_force
	var scrub=0.
	drifting(dt,gas,steer,brake,u,side,speed)
	var bend=0.
	if slide>0.:
		var held=sweep+clampf((want-angle)*4.8*snap,-3.4*snap,3.4*snap)*(hand if brake else 1.)
		var assist=slide*c
		rate=lerpf(rate,held,assist)
		moment*=1.-assist
		# Yavaş cevap ağırlıktır: burun istenen açıyı biraz geçer, sonra oturur.
		response_yaw=lerpf(response_yaw,6.2,assist)
		var grip=(gf.x*lerpf(film_f,1.,hf)+gr.x*lerpf(film_r,1.,hr))*.5*tyres*(bite_front+bite_rear)*.5*(1.-.4*frost-.09*powder)*(1.-.15*rear_bent)
		# Yol ancak burnun baktığı yana bükülür; direksiyon boşsa araba kaydığı yöne gider.
		bend=(pull*11.6*smoothstep(-.1,.42,angle*signf(pull))+signf(angle)*.7*smoothstep(0.,.3,absf(angle)))*grip
		scrub=(1.2+7.*absf(sin(angle)))*grip*lerpf(1.3,.62,clampf(gas,0.,1.))
	# In the air the body keeps the spin it left the ground with.
	turn=lerpf(turn,rate+moment/response_yaw,1.-exp(-dt*response_yaw*c))
	yaw=wrapf(yaw+turn*dt,-PI,PI)
	gearbox(dt,gas,u)
	var drive=gas*7.*(1.-engine*.2)
	if gas>0.:
		# The clutch is open for a moment while changing up.
		var cut=0. if shift_timer>.04 and shifted!=-1 and gear>0 and shift_timer>0. else 1.
		if slide>.5:cut=1.
		var limiter=1.-smoothstep(.985,1.,absf(u)/GEAR_TOP[gear]) if gear==GEAR_TOP.size()-1 else 1.
		drive=gas*10.2*GEAR_PULL[gear]*torque(drive_rpm)/.94*cut*limiter*(1.-engine*.2)
	boost=move_toward(boost,1. if turbo and gas>0. and not brake else 0.,dt*5.)
	# Dört çeker karda ve toprakta gücün çoğunu yere verir; motoru arkada olan da biraz.
	var claw={"awd":.7,"rr":.25,"mr":.15}.get(driven,0.)
	drive*=lerpf(1.-.24*sr-.10*dr,1.,claw)*power*vigour*engine_up*(1.+.62*boost)
	# A hurt engine stumbles under load.
	misfire=engine>.5 and gas>.3 and sin(elapsed*17.3+sin(elapsed*2.9)*3.)*sin(elapsed*5.1)>.72-engine*.5
	if misfire:drive*=1.-.4*engine
	drive*=lerpf(ground.z,maxf(ground.z,1.),claw)*c
	if lag>0.:spool=move_toward(spool,smoothstep(.25,.62,drive_rpm/REDLINE)*clampf(gas,0.,1.) if gas>.1 else spool*.6,dt/spool_time)
	# Islakta ve buzda fren de o kadar tutar.
	var bite=lerpf(film,1.,frost)*(bite_front+bite_rear)*.5
	# Fren tutuştan daha çabuk biter.
	if skin!=null:bite*=pow(clampf((felt[0][0]+felt[1][0])*.5,.2,1.),.9)
	if stopping:drive=gas*15.*stop*bite*packed_grip*lerpf(1.,ground.x,.8)*c
	if u< -6.4 and gas<0:drive=0.
	if brake:drive*=.22
	var drag=(.48+speed*.064+powder*soft*(.44+.079*speed)+ground.y*soft*(1.+speed*.05))*c+AIR*(1.-.35*boost)*speed*speed
	if skin!=null:drag+=(felt[0][3]+felt[1][3])*.5*c
	if coasting:drag+=2.45*packed_grip*c
	if brake:drag+=4.*hand*bite*packed_grip*ground.x*c
	# In gear the dead engine holds it back a little.
	if power<=0. and speed>1.5:drag+=.5*c
	var slope=springs.fall
	# What pushes it up a hill pushes it back as well: the harder the wheels press, the more.
	var pulled=-slope*springs.G/(1.+slope.length_squared())*(minf(springs.held(),6.) if c>=1. else c)
	# Across the hill the tyres hold the car as long as they are not sliding anyway.
	var aslant=pulled.dot(r)
	pulled-=r*signf(aslant)*minf(absf(aslant),.55*(front_cap+rear_cap)*.5)*(1.-smoothstep(.6,2.5,absf(side)))
	var push=f*drive+r*friction
	if slide>0. and speed>1.:
		# Yan giderken kuvvet gidiş yönüne göredir: gaz arabayı kaydığı yönde sürer, viraja
		# yalnız direksiyon sokar. Böylece bırakılınca eski yana çekmez.
		var along=v/speed
		push=push.lerp(along*(drive*lerpf(1.,.8,minf(1.,absf(angle)))-scrub)+Vector2(-along.y,along.x)*bend*c,slide)
	v+=(push+pulled)*dt
	# Yan rüzgâr gövdeye hızın karesiyle basar; burnu kendinden uzağa iter.
	if gale!=Vector2.ZERO and speed>.6:
		var past=gale-v
		var press=.6*past.length()/kg
		var sideways=press*past.dot(r)*flank
		v+=(r*sideways+f*press*(past.dot(f)+u)*front_area)*dt
		turn+=sideways*.11*fast*dt
	v=v.move_toward(Vector2.ZERO,drag*dt)
	if speed<.14 and abs(gas)<.01 and c>.9:v=Vector2.ZERO
	v=v.limit_length(TOP*top*(1.+.16*boost)*(1.-.1*engine))
	if speed>2. and v.length()>2.:sweep=lerpf(sweep,old_v.angle_to(v)/dt,1.-exp(-dt*14.))
	else:sweep=0.
	p+=v*dt
	rolled=fmod(rolled+v.dot(f)*dt,.415*TAU*64.)
	ride(dt)
	against()
	fence()
	wounded()
	forward_speed=v.dot(f)
	slip=clampf((abs(side)+abs(turn)*1.26)/8.,0.,1.)
	longitudinal=clampf((v-old_v).dot(f)/dt,-15.,12.)
	side_acc=clampf((v-old_v).dot(r)/dt,-17.,17.)

# Son hız, coupe için, m/s.
const TOP:=29.
const EASE:=2.4
const OPEN:=1.
const DRIFT_OUT:=.1

# Ne zaman yan gidiyor sayılır ve hangi açı isteniyor. Kaymayı yalnız el freni başlatır; onsuz
# araba yola yapışıktır. Direksiyon içe basılı kaldıkça orta bir açıda kayar, bırakılınca açı
# yumuşakça söner, ters kırmak hemen toplar. Öbür yana ancak yeniden el freniyle geçilir.
func drifting(dt:float,gas:float,steer:float,brake:bool,u:float,side:float,speed:float):
	angle=atan2(-side,u) if speed>1.5 and u>-1. else 0.
	var on=slide>.5 or slide>0. and kick
	if on:on=speed>4.2 and absf(angle)<2. and (absf(angle)>DRIFT_OUT or absf(want)>.2 or kick)
	else:on=brake and absf(steering)>.3 and speed>6. and steer*angle>-.03
	kick=on and (kick or slide<.5) and (slide<1. or steer*lean>.25 and angle*lean<.12)
	ease=move_toward(maxf(ease,.45*hand),1.,dt*EASE*hand) if on else 0.
	if slide<=0.:
		want=angle
		pull=steering
		lean=signf(angle)
	# Açılırken istenen açı gerçeğinin gerisinde kalmaz: duraksamadan sürer.
	elif kick and angle*lean>want*lean:want=angle
	if brake and absf(steer)>.25:
		kick=kick or on and lean*steer<0.
		lean=signf(steer)
	if on or slide>0.:
		var most=angle_most*(.62+.04*hand if brake else .62)
		if steer*lean<0. and not brake:want=move_toward(want,0.,dt*2.4*absf(steer)*save)
		elif absf(steer)>.12:want=move_toward(want,most*clampf(steer*1.4,-1.,1.),dt*(2.4 if steer*want<0. else OPEN*ease*(hand if brake else 1.))*lerpf(.6,1.,absf(steer))*snap)
		# Büyük açı çabuk, küçüğü yavaş kapanır: araba birden düzelmez.
		else:want=move_toward(want,0.,dt*(.3+1.15*absf(want))*lerpf(1.5,1.,clampf(gas,0.,1.))*save)
	pull=move_toward(pull,steer,dt*(6. if steer*pull>=0. and absf(steer)>absf(pull) or steer*pull<0. else 3.2))
	slide=move_toward(slide,1. if on else 0.,dt*(3.5*hand if on else 3.*save))

# Ön tekerlerin görünen yönü, direksiyon cinsinden: yan giderken gidişe, yani ters bakarlar.
func toe()->float:
	return lerpf(steering,clampf(-angle*2.4+steering*.35,-1.5,1.5),slide)

# What stands in the way of the body.
func against():
	for obj in close_solids():
		var reach=obj.z+body.y+CORNER
		if abs(obj.x-p.x)>reach or abs(obj.y-p.y)>reach:continue
		var f=Vector2.UP.rotated(yaw)
		var r=Vector2.RIGHT.rotated(yaw)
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
		if sep>=obj.z+CORNER:continue
		var normal=offset/maxf(.0001,sep)
		if sep<.0001:
			# Centre of the obstacle is inside the body: leave by the nearest side.
			var gap=inner-Vector2(absf(across),absf(along))
			normal=-r*signf(across) if gap.x<gap.y else -f*signf(along)
			if across==0. and gap.x<gap.y:normal=r
			sep=-minf(gap.x,gap.y)
		struck=obj
		push_off(core-p-normal*CORNER,normal,obj.z+CORNER-sep,1.23)

# Bir engelin itmesi. arm: ortadan değdiği yere, normal: engelden arabaya, deep: ne kadar içeride.
func push_off(arm:Vector2,normal:Vector2,deep:float,bounce:float):
	var lever=arm.cross(normal)
	var impact=maxf(-v.dot(normal)-turn*lever,0.)
	if impact>hit:
		point=arm.rotated(-yaw)
		inward=normal.rotated(-yaw)
		hit=impact
	p+=normal*deep
	var impulse=impact*bounce/(1.+lever*lever*.52)
	v+=normal*impulse
	turn=clampf(turn+lever*impulse*.52,-4.,4.)

# Pistin iki yanındaki duvar: disklerden değil, yolun ortasına uzaklıktan. Böylece araba
# boyunca pürüzsüz kayar.
func fence():
	var road=L.road_at(p)
	if road[9]>90.:return
	var limit=road[11]
	if L.track.open_:fence_end()
	if road[9]<limit-3.:return
	for i in 4:
		var f=Vector2.UP.rotated(yaw)
		var r=Vector2.RIGHT.rotated(yaw)
		var arm=r*(body.x-.08)*(-1. if i%2==0 else 1.)+f*(body.y-.1)*(-1. if i<2 else 1.)
		var at=L.track.seek(p+arm)
		var deep=at[9]-at[11]
		if deep<=0. or at[9]>90.:continue
		var normal=Vector2(-at[5],at[4])*-signf(at[7])
		push_off(arm,normal,minf(deep,.6),1.12)
		var along=v.dot(normal.orthogonal())
		scraped=maxf(scraped,absf(along))
		# Sac duvara sürtünür.
		v-=v.normalized()*minf(v.length(),.035)

# Başı ve sonu ayrı yolun iki ucundaki engel.
func fence_end():
	if L.track.beyond_end(p)<-4.:return
	var road=L.road_at(p)
	var normal=Vector2(road[4],road[5])*(1. if road[3]<L.track.lap*.5 else -1.)
	for i in 4:
		var arm=Vector2.RIGHT.rotated(yaw)*(body.x-.08)*(-1. if i%2==0 else 1.)+Vector2.UP.rotated(yaw)*(body.y-.1)*(-1. if i<2 else 1.)
		var deep=L.track.beyond_end(p+arm)
		if deep>0.:push_off(arm,normal,minf(deep,.6),1.12)

# What a blow does to it.
func wounded():
	# Oyundaki gibi direksiyonu bir yana çekmez: yarışta rahatsız eder.
	if hit<=3.:return
	energy=clampf((hit*hit-9.)/338.,0.,1.)
	var harm=energy*TENDER*(1.-armour)
	damage=minf(1.,damage+harm)
	engine=minf(.4,engine+harm*smoothstep(.8,2.,-point.y))
	var corner=(0 if point.y<0. else 2)+(1 if point.x>0. else 0)
	corners[corner]=minf(.6,corners[corner]+harm*.7)
	knock_lamps()
