extends RefCounted
# Pistteki bir araba: gövdesi, fiziği, izi, turbosu, turu; rakipse sürücüsü de.
const Coupe=preload("res://drive/coupe.gd")
const Handling=preload("res://drive/handling.gd")
const Brain=preload("res://race/brain.gd")
const Trail=preload("res://drive/trail.gd")
const L=preload("res://world/land.gd")
# Yarış ayarı: çekiş, son hız, tutuş. Ağır araçların sürmesi zor, drift puanı çoktur.
const TRIM:={"coupe":[1.,1.,1.,1.],"pickup":[1.02,.97,.93,1.2],"van":[.96,.95,.9,1.4]}
# Turbo deposu kaç saniyede boşalır.
const BURN:=2.6
var sim=Handling.new()
var car=Coupe.new()
var trail=Trail.new()
var brain=null
var name:=""
var paint:=Color.WHITE
var kind:="coupe"
var gas:=0.
var steer:=0.
var brake:=false
var turbo:=false
var tank:=.35
var tank_size:=1.
# Pistte alınan yol, metre; başlangıç çizgisinde 0.
var travel:=0.
var along:=0.
# Üst üste geçen yolda köprünün üstünde mi.
var up:=false
var lap:=0
var laps:=[]
var lap_time:=0.
var clock:=0.
var done:=false
var finish:=0.
var place:=1
var puffs:={}
var prints:=[]
var drifted:=0.
var tick_:=0
# Altındaki suyun boyu: birikintiye giriş buradan anlaşılır.
var pool:=0.
# Arabanın üstündeki kar.
var coat=preload("res://drive/coat.gd").new()
var was:=Vector2.ZERO
var hail_in:=1.5
# Çok oyunculu (race/net.gd): kimin arabası, başka telefonda sürülüyorsa race/far.gd, drift puanı.
var id:=0
var far=null
var points:=0
var jumped:=false

func enter(parent:Node3D,first,mat:Material):
	if first==null:car.build(mat)
	else:car.copy(first.car)
	parent.add_child(car)
	parent.add_child(trail)

func leave():
	car.queue_free()
	trail.queue_free()

func dress(what:String,col:Color):
	kind=what
	paint=col
	car.become(what)
	car.dress(col,.0,[0.,0.,0.,0.])
	sim.make(what)
	var t=trim(what)
	sim.vigour=t[0]
	sim.top=t[1]
	sim.hold_on=t[2]

# Çekiş, son hız, tutuş; ilk üç arabada yarış ayarı ve üstüne takılan parçalar.
static func trim(what:String)->Array:
	var car=what.get_slice("#",0)
	var m=Handling.Makes.kind(what)
	if not TRIM.has(car):return [m.pull,m.top,1.]
	var from=Handling.Makes.KINDS[car]
	var t=TRIM[car]
	return [t[0]*m.pull/from.pull,t[1]*m.top/from.top,t[2]]

# Güçsüz arabayla kazanılan drift puanı biraz daha çoktur.
func bonus()->float:return TRIM[kind.get_slice("#",0)][3] if TRIM.has(kind.get_slice("#",0)) else snappedf(clampf(1.+(1.15-sim.Makes.kind(kind.get_slice("#",0)).pull)*.6,.9,1.2),.05)

func put(at:float,off:float):
	var d=L.track.heading(at)
	along=L.track.norm(at)
	level()
	sim.reset(L.track.place(at,off),Vector2.UP.angle_to(d))
	car.panels.repair()
	car.springs.spill.clear()
	trail.lift()
	puffs.clear()
	prints=[]
	travel=at
	pose(.01,true)

# Yer hangi kattan sorulsun: arabanın adımından, izinden, dumanından önce çağrılır.
func level():
	up=not L.track.bridges.is_empty() and L.track.on_deck(along,L.track.EARLY)
	L.track.deck=up

func start(at:float,off:float):
	put(at,off)
	trail.clear()
	tank=.35
	lap=0
	laps=[]
	lap_time=0.
	clock=0.
	done=false
	finish=0.
	drifted=0.
	gas=0.
	steer=0.
	brake=false
	turbo=false
	coat.clear()
	was=sim.v
	hail_in=randf_range(1.,3.)

# Yola geri: hız gider, tur sürer.
func back():
	var keep=travel
	var hurt=[sim.damage,sim.engine]
	put(along,0.)
	travel=keep
	sim.damage=hurt[0]
	sim.engine=hurt[1]*.5

func pose(dt:float,instant:=false):
	car.pose(sim.p,sim.yaw,sim.toe(),sim.forward_speed,sim.longitudinal,sim.side_acc,dt,false,sim.powder,sim.spin,brake,sim.springs)
	if instant:
		car.reset_physics_interpolation()
		for c in car.get_children():c.reset_physics_interpolation()

# now: ortak saat, yalnız başka telefondaki araba için.
func move(dt:float,racing:bool,now:=0.):
	tick_+=1
	level()
	if far!=null:
		far.step(self,dt,now)
		pose(dt,jumped)
		jumped=false
		along=L.track.norm(travel)
		level()
		if sim.slide>.5:drifted+=sim.v.length()*dt
		if racing and not done:clock+=dt
		return false
	if brain!=null and tick_%2==0:
		brain.think(dt*2.,sim)
		gas=brain.gas
		steer=brain.steer
		brake=brain.brake
		turbo=brain.turbo and (tank>.5 or turbo)
	if tank<=0.:turbo=false
	sim.step(dt,gas,steer,brake,turbo)
	if sim.boost>.1 and turbo:tank=maxf(0.,tank-dt/(BURN*tank_size))
	if sim.slide>.5:
		var speed=sim.v.length()
		tank=minf(1.,tank+dt*.018*speed*minf(absf(sim.angle),1.)/tank_size)
		drifted+=speed*dt
	pose(dt)
	var road=L.road_at(sim.p)
	if road[9]<90.:
		travel+=wrapf(road[3]-along,-L.track.length*.5,L.track.length*.5)
		along=road[3]
		level()
	if racing and not done:
		clock+=dt
		lap_time+=dt
		if travel>=(lap+1)*L.track.lap:
			lap+=1
			laps.append(lap_time)
			lap_time=0.
			return true
	return false

# Farların ve stopların camı.
func lens(on:float,stopping:bool):
	var front=[]
	var rear=[]
	for i in 2:
		front.append(-1. if sim.lamps[i]<=.25 else on)
		rear.append(-1. if sim.tails[i]<=.25 else (1. if stopping else .36*on))
	car.panels.material.set_shader_parameter("lens",Vector4(front[0],front[1],rear[0],rear[1]))

# İki araba değerse. Her biri boyu boyunca üç çemberdir. Çarpma hızı döner.
static func touch(a,b)->float:
	var s=a.sim
	var o=b.sim
	if s.p.distance_squared_to(o.p)>34. or absf(s.springs.y-o.springs.y)>2.4:return 0.
	var deep=0.
	var n=Vector2.ZERO
	var at=Vector2.ZERO
	for i in 3:
		var p=s.p+Vector2.UP.rotated(s.yaw)*(i-1)*(s.body.y-.98)
		for j in 3:
			var q=o.p+Vector2.UP.rotated(o.yaw)*(j-1)*(o.body.y-.98)
			var d=p-q
			var over=1.96-d.length()
			if over>deep:
				deep=over
				n=d.normalized() if d.length_squared()>.0001 else Vector2.RIGHT
				at=(p+q)*.5
	if deep<=0.:return 0.
	var share=o.kg/(s.kg+o.kg)
	s.p+=n*deep*share
	o.p-=n*deep*(1.-share)
	var la=(at-s.p).cross(n)
	var lb=(at-o.p).cross(n)
	var close=-(s.v-o.v).dot(n)-(s.turn*la-o.turn*lb)
	if close<=0.:return 0.
	var ia=1./s.kg
	var ib=1./o.kg
	var j=close*1.18/(ia*(1.+la*la*.5)+ib*(1.+lb*lb*.5))
	for c in [[s,n,la,ia,share],[o,-n,-lb,ib,1.-share]]:
		var m=c[0]
		m.v+=c[1]*j*c[3]
		m.turn=clampf(m.turn+c[2]*j*c[3]*.42,-3.,3.)
		var blow=close*c[4]
		if blow>m.hit:
			m.hit=blow
			m.point=(at-m.p).rotated(-m.yaw)
			m.inward=c[1].rotated(-m.yaw)
			if blow>3.:m.wounded()
	return close
