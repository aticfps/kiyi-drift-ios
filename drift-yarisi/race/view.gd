extends Node3D
# Dört bakış. Klasik, yakın ve tepeden dik izdüşümdür, kuzey hep yukarıdadır (game.gd yerleştirir).
# Takip arabanın arkasında gider; ufuk, gök, uzak silüet ve havada asılı yağış yalnız onda vardır.
const L=preload("res://world/land.gd")
# ROOM: garaj; kamerasını race/garage.gd yürütür.
enum {CLASSIC,NEAR,CHASE,TOP,ROOM}
const NAMES:=["Klasik","Yakın","Takip","Tepeden"]
# Bu kadar uzağı görünür; ötesini pus örter. Yapıların görüşü zaten kestiği yerlerde daha kısa.
const REACH:=250.
const CLOSE:={"city":175.,"works":190.,"harbour":205.,"arena":205.,"deck":205.}
func reach()->float:return CLOSE.get(game.track_data().place,REACH)
const TILT:=[-.925,-.925,0.,-PI*.5,0.]
# Uzaktaki silüetin biçimi (race/sky.gdshader).
const EDGE:={"mountain":1,"snow":1,"forest":3,"city":2,"motorway":5,"deck":2,"harbour":6,"works":6,"desert":4,"coast":0,"airfield":5,"arena":5}
var game
var kind:=-1
var dome:=MeshInstance3D.new()
var paint_:=ShaderMaterial.new()
var air:=Environment.new()
var drops:=preload("res://race/drops.gd").new()
# Takip: bakış yönü, yeri, baktığı nokta; bir önceki adımdaki halleri kare arasında yumuşatılır.
var yaw:=0.
var swing:=0.
var tall:=0.
var push:=Vector2.ZERO
var drag:=Vector2.ZERO
var at:=[Vector3.ZERO,Vector3.ZERO]
var look:=[Vector3.ZERO,Vector3.ZERO]
var wide:=[54.,54.]
var sent:=[]

func setup(to):
	game=to
	var ball=SphereMesh.new()
	ball.radius=1.
	ball.height=2.
	ball.radial_segments=24
	ball.rings=12
	paint_.shader=preload("res://race/sky.gdshader")
	paint_.set_shader_parameter("grains",preload("res://art/grains.png"))
	dome.mesh=ball
	dome.material_override=paint_
	dome.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dome.extra_cull_margin=16.
	add_child(dome)
	add_child(drops)
	drops.game=game
	physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
	air.background_mode=Environment.BG_CLEAR_COLOR
	air.ambient_light_source=Environment.AMBIENT_SOURCE_DISABLED
	air.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
	air.fog_enabled=true
	air.fog_mode=Environment.FOG_MODE_DEPTH
	air.fog_light_energy=1.
	air.fog_sky_affect=0.
	air.fog_density=1.

func deep()->bool:return kind==CHASE

# Ölçüm turu kendi bakışını ister; -1 oyuncununki.
var forced:=-1
func wanted()->int:
	if game.garage.here:return ROOM
	if forced>=0 and game.mode in ["grid","drive","pause"]:return forced
	return clampi(int(game.store.d.view),0,3) if game.mode in ["grid","drive","pause","end"] else CLASSIC

# Kip ya da ayar değişince kamerayı kurar. Değiştiyse doğru döner.
func settle()->bool:
	if kind==wanted():return false
	kind=wanted()
	var c=game.camera
	c.projection=Camera3D.PROJECTION_PERSPECTIVE if deep() or kind==ROOM else Camera3D.PROJECTION_ORTHOGONAL
	c.near=.35 if deep() else (.1 if kind==ROOM else 20.)
	c.far=reach() if deep() else (60. if kind==ROOM else game.BACK+71.)
	c.h_offset=0.
	c.v_offset=0.
	c.environment=air if deep() else null
	c.rotation=Vector3(TILT[kind],0.,0.)
	game.light.directional_shadow_max_distance=62. if deep() else (30. if kind==ROOM else game.BACK+28.)
	visible=deep()
	if game.circuit!=null:game.circuit.wide(deep())
	# Uzaktaki ince çizgiler kıpırdamasın.
	game.fit_resolution()
	game.pixel.material.set_shader_parameter("deep",float(kind in [CHASE,TOP,ROOM]))
	return true

# --- Dik izdüşümlü bakışlar: görünen boy ve gidilen yönde ne kadar ileriye bakıldığı ------------
func size_at(speed:float)->float:
	match kind:
		NEAR:return 15.5+minf(speed,34.)*.17
		TOP:return 36.+minf(speed,34.)*.3
	return 27.5+minf(speed,34.)*.2

func ahead(v:Vector2)->Vector3:
	match kind:
		NEAR:return Vector3(v.x*.19,0.,v.y*(.21 if v.y<0. else .18))
		TOP:return Vector3(v.x*.34,0.,v.y*.3)
	return Vector3(v.x*.3,0.,v.y*(.36 if v.y<0. else .3))

# --- Takip --------------------------------------------------------------------------------
func chase(dt:float,now:bool,shake:Vector3):
	var me=game.me
	var sim=me.sim
	var f=Vector2.UP.rotated(sim.yaw)
	var speed=sim.v.length()
	# Yan giderken burnun değil gidilen yolun arkasında durur: arabanın yanı görünür.
	var way=f
	if sim.forward_speed>0.:way=f.slerp(sim.v.normalized(),.62*smoothstep(3.,9.,speed)) if speed>.5 else f
	var to=way.angle()+PI*.5
	if now:
		yaw=to
		swing=0.
	else:
		# Dönüş hızı da yumuşar: çarpınca ya da araba savrulunca görüntü birden dönmez.
		var rate=clampf(angle_difference(yaw,to)*lerpf(3.6,6.6,smoothstep(2.,14.,speed)),-2.9,2.9)
		swing=lerpf(swing,rate,1.-exp(-dt*13.))
		yaw=wrapf(yaw+swing*dt,-PI,PI)
	tall=sim.springs.y if now else lerpf(tall,sim.springs.y,1.-exp(-dt*9.))
	var out=Vector2.UP.rotated(yaw)
	var fast=smoothstep(4.,42.,speed)
	var back=7.4+1.5*fast+1.2*sim.boost
	var p=sim.p-out*back
	# Duvarın dışına, yapıların içine girmez.
	L.track.deck=me.up
	var road=L.road_at(p)
	var want=Vector2.ZERO
	var room=road[11]+.25
	if absf(road[7])>room and road[9]<90.:want=L.track.place(road[3],clampf(road[7],-room,room))-p
	drag=Vector2.ZERO if now else drag.lerp((want-push)*7.,1.-exp(-dt*14.))
	push=want if now else push+drag*dt
	p+=push
	var high=maxf(tall+3.05+.35*fast,L.y(p)+1.7)
	# Köprünün altından geçerken başını eğer.
	var over=-1
	if not me.up and not L.track.bridges.is_empty():
		for q in [p,sim.p-out*back*.5]:
			var k=L.track.overhead(q)
			if k>=0:high=minf(high,maxf(L.track.tall[k]-1.75,tall+1.5))
	var front=sim.p+out*7.
	var slope=clampf(L.y(front)-sim.springs.y,-2.2,2.2) if not me.up else 0.
	L.track.deck=false
	var eye=Vector3(p.x,high if now else lerpf(at[1].y,high,1.-exp(-dt*10.)),p.y)
	at=[at[1],eye+shake]
	var see=Vector3(front.x,tall+.75+slope*.5,front.y)
	look=[look[1],see if now else look[1].lerp(see,1.-exp(-dt*26.))]
	wide=[wide[1],(54. if now else lerpf(wide[1],52.+9.*fast+4.*sim.boost,1.-exp(-dt*3.)))]
	if now or Engine.get_physics_frames()%20==0:game.circuit.sift(p)
	if now:
		at[0]=at[1]
		look[0]=look[1]
		wide[0]=wide[1]

func place(part:float):
	var c=game.camera
	c.fov=lerpf(wide[0],wide[1],part)
	c.position=(at[0] as Vector3).lerp(at[1],part)
	c.look_at((look[0] as Vector3).lerp(look[1],part))
	dome.position=c.position
	if c.far!=reach():c.far=reach()
	dome.scale=Vector3.ONE*c.far*.97

# Yerdeki bir nokta görünüyor mu; tüten bacalar için.
func seen(p:Vector3,edge:float)->bool:
	var c=game.camera
	var to=p-c.global_position
	return to.length()<90. and to.dot(-c.basis.z)>-edge and absf(to.dot(c.basis.x))<to.length()*.85+edge

# --- Hava ---------------------------------------------------------------------------------
# sun: günün ışığı (race/day.gd).
func paint(sun:Vector3):
	if not deep():
		drops.hide()
		return
	var sky=game.sky
	var c=sky.climate
	var w=sky.weather
	var data=game.track_data()
	var grey=Vector3.ONE*(sun.x*.3+sun.y*.5+sun.z*.2)
	var shut=maxf(c.cloud,w.storm)
	# Ufuktaki pus: uzaktaki her şey bu renge karışır.
	var haze=sun*Vector3(.74,.8,.85)
	haze=haze.lerp(grey*Vector3(.68,.72,.76),shut*.8)
	haze=haze.lerp(sun*Vector3(.86,.71,.47),smoothstep(0.,.5,w.dust))
	haze=haze.lerp(grey*Vector3(.8,.84,.88),clampf(w.snowfall+w.mist,0.,1.)*.7)
	var low=smoothstep(.3,.02,absf(c.sun-.03))*(1.-shut*.8)
	haze+=Vector3(.2,.05,.0)*low
	var top=sun*Vector3(.3,.5,.74)
	top+=Vector3(.03,.0,.2)*low
	top=top.lerp(grey*Vector3(.52,.56,.62),shut*.85)
	var thick=maxf(maxf(w.mist,w.dust),maxf(w.snowfall*.75,w.rain*.45))
	var end=lerpf(reach()*.93,62.,clampf(maxf(thick,w.blind),0.,1.))
	var begin=lerpf(55.,3.,clampf(maxf(thick,w.blind)*1.1,0.,1.))
	haze=(haze*512.).round()/512.
	var now=[haze,top,snappedf(end,1.),snappedf(begin,.5),snappedf(shut,.01),snappedf(c.sun,.002),game.day.night(),snappedf(sky.lying,.5),data.id]
	paint_.set_shader_parameter("drift",w.drift*.004)
	if now==sent:return
	sent=now
	air.fog_light_color=Color(haze.x,haze.y,haze.z)
	air.fog_depth_begin=begin
	air.fog_depth_end=end
	air.fog_depth_curve=.85
	var turn=game.day.sun_from
	var up=asin(clampf(c.sun,-1.,1.))
	var flat_=Vector3(turn.x,0.,turn.z).normalized()
	paint_.set_shader_parameter("sun_at",(flat_*cos(up)+Vector3.UP*sin(up)).normalized())
	paint_.set_shader_parameter("haze",haze)
	paint_.set_shader_parameter("zenith",top)
	paint_.set_shader_parameter("light",sun)
	# Birikintide yansıyan gök.
	game.circuit.road.set_shader_parameter("above",top.lerp(haze,.35))
	game.circuit.road.set_shader_parameter("horizon",haze)
	paint_.set_shader_parameter("cloud",shut)
	paint_.set_shader_parameter("night",game.day.night())
	paint_.set_shader_parameter("shut",clampf(thick*1.4,0.,1.))
	paint_.set_shader_parameter("edge",EDGE.get(data.place,5))
	paint_.set_shader_parameter("white",smoothstep(1.,6.,sky.lying))
	paint_.set_shader_parameter("seed_",float(data.seed%97))
	paint_.set_shader_parameter("sea",1. if data.sea>-9000. else 0.)
