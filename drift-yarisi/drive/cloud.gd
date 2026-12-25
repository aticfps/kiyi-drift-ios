extends Node3D
# Oyundaki drive/cloud.gd: toz, lastik dumanı, savrulan kar, egzoz. Burada birkaç araba
# aynı bulutu paylaşır; yerde kalan izler drive/trail.gd içindedir.
const L=preload("res://world/land.gd")
const Flyover=preload("res://world/flyover.gd")
# Dört araba toprakta yan giderken bile yaşayan parça silinmesin.
const MAX_PUFF=720
const MAX_ICE=160
const POWDER=1.
# Dark engine smoke shares the puff draw call; see dust.gdshader.
const SMOKE=.62
# Breath in the cold, exhaust, rubber that burns on asphalt.
const VAPOUR=.7
# Yerdeki su, 0..1: ıslak yolda lastik dumanı çıkmaz, su kalkar.
var damp:=0.
var sent_sun:=Vector3.INF
var ice=MultiMesh.new()
var flakes=[]
var smoke:=MultiMesh.new()
var rng:=RandomNumberGenerator.new()
# Each: where, which way, when, for how long, size, thickness, random, what.
var clouds=[]
var shade:=ShaderMaterial.new()
# Where the next one goes in smoke_buf, how many places were used, the hour they count from.
var next_place:=0
var used:=0
var epoch:=0.
var fresh:=false
var elapsed=0.
# Son ilerlediği fizik adımı: duraklayınca saat kare arasına yumuşatılmaz.
var stepped:=0
var smoke_buf=PackedFloat32Array()
var ice_buf=PackedFloat32Array()
var ice_next:=0
var ice_used:=0
var ice_epoch:=0.
var ice_fresh:=false

func _ready():
	rng.seed=939
	var chips=MultiMeshInstance3D.new()
	var crystal=BoxMesh.new()
	var frost=ShaderMaterial.new()
	frost.shader=preload("res://drive/chip.gdshader")
	frost.set_shader_parameter("snow",Color("d6e9ff"))
	crystal.material=frost
	ice.transform_format=MultiMesh.TRANSFORM_3D
	ice.mesh=crystal
	ice.instance_count=MAX_ICE
	ice.visible_instance_count=0
	chips.multimesh=ice
	chips.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(chips)
	# Two pictures of the same puffs: their shade on the ground, and themselves.
	var quad=QuadMesh.new()
	quad.size=Vector2.ONE
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://drive/dust.gdshader")
	mat.set_shader_parameter("tex",preload("res://art/plume.png"))
	mat.set_shader_parameter("earth",1.)
	mat.set_shader_parameter("palette",preload("res://art/calm_lut.png"))
	quad.material=mat
	shade.shader=preload("res://drive/soft.gdshader")
	shade.render_priority=-1
	smoke.transform_format=MultiMesh.TRANSFORM_3D
	smoke.mesh=quad
	smoke.instance_count=MAX_PUFF
	smoke.visible_instance_count=0
	for m in [shade,null]:
		var node=MultiMeshInstance3D.new()
		node.multimesh=smoke
		node.material_override=m
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
	physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
	smoke_buf.resize(MAX_PUFF*12)
	ice_buf.resize(MAX_ICE*12)

# One speck of each instanced effect, so their shaders are ready before the first use.
func warm(parent:Node3D):
	for source in [[ice,null],[smoke,shade],[smoke,null]]:
		var one=MultiMesh.new()
		one.transform_format=MultiMesh.TRANSFORM_3D
		one.mesh=source[0].mesh
		one.custom_aabb=AABB(Vector3.ZERO,Vector3.ONE*.1)
		one.instance_count=1
		# This is one that has come and gone.
		one.set_instance_transform(0,Transform3D(Basis.from_scale(Vector3.ZERO),Vector3.ZERO))
		var node=MultiMeshInstance3D.new()
		node.multimesh=one
		node.material_override=source[1]
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(node)

func clear():
	clouds.clear()
	flakes.clear()
	ice.visible_instance_count=0
	ice_used=0
	next_place=0
	used=0
	smoke.visible_instance_count=0

func born(c:Array):
	if clouds.is_empty():
		epoch=elapsed
		next_place=0
		used=0
	clouds.append(c)
	if clouds.size()>MAX_PUFF:clouds.pop_front()
	# See drive/puff.gdshaderinc.
	var at=next_place*12
	smoke_buf[at]=c[0].x;smoke_buf[at+1]=c[0].y;smoke_buf[at+2]=c[0].z;smoke_buf[at+3]=c[2]-epoch
	smoke_buf[at+4]=c[1].x;smoke_buf[at+5]=c[1].y;smoke_buf[at+6]=c[1].z;smoke_buf[at+7]=c[3]
	smoke_buf[at+8]=c[4];smoke_buf[at+9]=c[5];smoke_buf[at+10]=c[6];smoke_buf[at+11]=c[7]
	used=maxi(used,next_place+1)
	next_place=(next_place+1)%MAX_PUFF
	fresh=true

func puff(at:Vector3,way:Vector3,life:float,size:float,power:float,what:=VAPOUR,when:=-1.):
	born([at,way,elapsed if when<0. else when,life,size,power,rng.randf(),what])

# Something heavy comes down.
func settle(p:Vector2):
	for i in 7:
		var way=Vector2.from_angle(TAU*i/7.+rng.randf()*.6)
		var at=p+way*rng.randf_range(.7,1.6)
		born([Flyover.xyz(at,.2),Vector3(way.x,.2,way.y)*rng.randf_range(.7,1.5),elapsed,rng.randf_range(.8,1.4),rng.randf_range(.5,.9),.45,rng.randf(),0.])

# Arkadan çıkan duman kopuk toplar değil, kesintisiz bir şerittir: parçalar arabanın aldığı yola
# göre eşit aralıkla çıkar, dururken zamana göre. Yoksa her karede başka yerde görünür, titrer.
# Bu adımda çıkacak parçaların anları (0: adımın başı, 1: sonu).
func stream(state:Dictionary,key:String,dt:float,sim,gap:float)->Array:
	var had=state.get(key,[0.,-1.])
	var gone=maxf(sim.v.length()*dt,dt*2.4)
	# Yeni başladıysa bir önceki yerin borcu olmaz.
	var owes=had[0] if elapsed-had[1]<dt*1.5 else 0.
	var out=[]
	var at=gap-owes
	while at<=gone:
		out.append(clampf(at/gone,0.,1.))
		at+=gap
	state[key]=[fmod(owes+gone,gap),elapsed]
	return out

# From the pipe at the back: steam in the cold, a grey breath of oil when he steps on it.
# Hız artınca havaya karışır, görünmez.
func exhaust(dt:float,car,sim,gas:float,degrees:float,state:Dictionary):
	if sim.power<=0. or sim.flying:return
	var cold=smoothstep(12.,-4.,degrees)
	var much=((.62+.38*gas)*cold+gas*.7*(1.-cold))*(1.-smoothstep(5.,14.,sim.v.length()))
	if much<.04:return
	var back=Vector2.DOWN.rotated(sim.yaw)
	var way=back*(1.2+1.8*gas)+sim.v*.35
	for part in stream(state,"pipe",dt,sim,.17):
		var at=sim.p-sim.v*dt*(1.-part)+back*(sim.body.y+.05)+back.orthogonal()*-.55
		puff(Flyover.xyz(at,.32),Vector3(way.x,0.,way.y),lerpf(.6,1.4,cold),rng.randf_range(.15,.18)*(.7+.6*cold),lerpf(.09,.2,cold)*much,VAPOUR if cold>.25 else SMOKE,elapsed-(1.-part)*dt)

# Turbonun arkada bıraktığı.
func rush(dt:float,sim,state:Dictionary):
	var back=Vector2.DOWN.rotated(sim.yaw)
	for part in stream(state,"rush",dt,sim,.27):
		# Belirmesi sürer; o kadar önde başlar ki tam arabanın ucunda görünsün.
		var at=sim.p+sim.v*(.06-dt*(1.-part))+back*(sim.body.y+.2)
		puff(L.xyz(at,.4),Vector3(back.x,.2,back.y)*4.,.4,rng.randf_range(.3,.34),.3*smoothstep(.2,.7,sim.boost),VAPOUR,elapsed-(1.-part)*dt)

func advance(dt:float):
	elapsed+=dt
	stepped=Engine.get_physics_frames()

# state: arabanın kendi defteri {"last","yaw"}; much: rakiplerde daha az duman.
func tick(dt:float,car,sim,gas:float,state:Dictionary,much:=1.):
	if sim.engine>.4 and rng.randf()<dt*(6.+(10. if sim.misfire else 0.))*sim.engine:
		var hood=sim.p+Vector2.UP.rotated(sim.yaw)*1.5
		born([Flyover.xyz(hood,1.),Vector3(sim.v.x,0.,sim.v.y)*.5,elapsed,rng.randf_range(1.3,2.1),rng.randf_range(.6,.95),.8*sim.engine,rng.randf(),SMOKE])
	var speed=sim.v.length()
	var had=state.get("marks",[])
	var yaw_was=state.get("yaw",sim.yaw)
	state.marks=car.marks.duplicate()
	state.yaw=sim.yaw
	if had.is_empty():return
	# Parçalar fizik adımına değil yola göre çıkar: aralıkları eşit, iki yan sırayla.
	var moved=state.get("last",sim.p).distance_to(sim.p)
	state.last=sim.p
	# Lastik dumanı bir başladı mı kayma iyice bitene kadar sürer; sınırda yanıp sönmez.
	var burn=clampf(sim.slip*1.1+sim.spin*.8-.35+.5*sim.slide,0.,1.4)
	state.burn=burn>(.07 if state.get("burn",false) else .2)
	var step=0.
	for i in 4:step=maxf(step,had[i].distance_to(car.marks[i]))
	if step>3. or speed<1.05 or sim.flying:
		state.owed=0.
		return
	# Havuz dolmaya yaklaşınca seyrelir; yaşayan parçanın üstüne yazılırsa duman bir anda kesilir.
	var gap=maxf(.15,speed*.009)/much*(1.+3.*smoothstep(.5,.95,clouds.size()/float(MAX_PUFF)))
	var owed_=state.get("owed",0.)
	state.owed=owed_+maxf(moved,absf(angle_difference(yaw_was,sim.yaw))*2.8)
	if state.owed<gap:return
	var gone=maxf(state.owed-owed_,.0001)
	var ground=L.ground_weights(sim.p)
	var paving=ground[L.PAVING]*(1.-sim.frost)
	var k=clampf(.24+speed*.023+sim.slip*.71+maxf(gas,0)*.12,.2,1.)
	var at=gap-owed_
	while at<=gone:
		var part=clampf(at/gone,0.,1.)
		state.side=2-state.get("side",0)
		for i in [state.side,state.side+1]:wheel_puff(i,had[i].lerp(car.marks[i],part),elapsed-(1.-part)*dt,sim,speed,paving,k,much,burn if state.burn else 0.)
		at+=gap
	state.owed=fmod(state.owed,gap)

func wheel_puff(i:int,pt:Vector2,when:float,sim,speed:float,paving:float,k:float,much:float,slid:float):
	var out=Vector2.RIGHT.rotated(sim.yaw)*(1 if i>=2 else -1)
	var back=Vector2.DOWN.rotated(sim.yaw)*signf(sim.forward_speed)
	if sim.frost>.04:emit_snow(pt,out,back,sim,i%2==0,when)
	if i%2==0 or sim.frost>.6:return
	# Lastik dumanı: yan gidildikçe koyulaşır, patinajda da çıkar.
	var show=paving*(1.-smoothstep(.1,.5,damp))
	var burn=maxf(slid,.3)*show
	if slid>0. and show>.08:puff(Flyover.xyz(pt+back*.2,.12),Vector3(back.x+out.x*.4,0.,back.y+out.y*.4)*1.5+Vector3(sim.v.x,0.,sim.v.y)*.12,rng.randf_range(1.2,1.6),rng.randf_range(.45,.51)*(.6+burn),.52*minf(burn,1.)*(.6+.4*much),VAPOUR,when)
	if damp>.25 and speed>7. and sim.frost<.3:
		var mist=smoothstep(7.,20.,speed)*damp*(.55+.6*sim.slip)*(.45+.55*minf(paving,1.))
		puff(Flyover.xyz(pt+back*.5,.25),Vector3(sim.v.x,0.,sim.v.y)*.34+Vector3(back.x+out.x*.7,.5,back.y+out.y*.7)*(1.+1.6*mist),rng.randf_range(.6,.75),rng.randf_range(.38,.43)*(.7+mist),.4*mist*much,VAPOUR,when)
	if paving>.97:return
	var fly:Vector2=back*rng.randf_range(1.8,4.5)+out*rng.randf_range(.17,1.53)-out*sim.v.dot(out)*.63
	var start=Flyover.xyz(pt+back*.24,.22)
	var life=rng.randf_range(1.15,1.85)*(.83+k*.74)
	var size=rng.randf_range(.94,1.2)*k
	var a=smoothstep(.6,7.,speed)*(.4+.5*k)*(.45+.55*sim.slip)*much
	born([start,Vector3(fly.x,0,fly.y),when,life,size,a*(1.-smoothstep(.05,.6,sim.frost))*(1.-paving*.985)*(1.-.92*smoothstep(.05,.4,damp)),rng.randf(),0.])

# part: fizik adımının ne kadarı ekranda; kamera ve arabalar da böyle yumuşatılır.
func draw_puffs(part:=1.):
	var now=elapsed
	if Engine.get_physics_frames()-stepped<=1:now-=(1.-part)/Engine.physics_ticks_per_second
	draw_ice(now)
	while not clouds.is_empty() and elapsed-clouds[0][2]>clouds[0][3]:clouds.pop_front()
	if clouds.is_empty():
		if smoke.visible_instance_count>0:smoke.visible_instance_count=0
		return
	if fresh:
		fresh=false
		smoke.custom_aabb=AABB(clouds.back()[0]-Vector3.ONE*90.,Vector3.ONE*180.)
		smoke.buffer=smoke_buf
		smoke.visible_instance_count=used
	smoke.mesh.material.set_shader_parameter("now",now-epoch)
	shade.set_shader_parameter("now",now-epoch)

# Piksel filtresinin nokta deseni (drive/pixel.gdshader) yere bağlıdır; duman arabayla gelirken
# altından kayar ve titretir. Duman kendi payını geri alır: koyu olduğu yerde desen kalmaz.
func set_dots(origin:Vector2,lift,grid:Vector2,haze,plain:bool,deep:bool):
	var m=smoke.mesh.material
	m.set_shader_parameter("dots",Vector4(origin.x,origin.y,float(plain),float(deep)))
	m.set_shader_parameter("lift",1. if lift==null else lift)
	m.set_shader_parameter("grid",grid)
	if haze!=null:m.set_shader_parameter("haze",haze)

func set_light(sun:Vector3,lights):
	if smoke.mesh:
		lights.feed(smoke.mesh.material)
		if sun==sent_sun:return
		sent_sun=sun
		smoke.mesh.material.set_shader_parameter("daylight",sun)

func emit_snow(pt:Vector2,out:Vector2,back:Vector2,sim,front:bool,when:float):
	var speed=sim.v.length()
	var power=clampf(speed*.028+sim.slip*.56+sim.spin*.23,.0,1.)
	var loose=sim.powder
	var force=power*(.24+.76*loose)
	var push=out*(.6+force*2.8)-out*sim.v.dot(out)*.59
	var launch=push+back*(.43 if front else 1.1+3.7*sim.spin)
	var origin=Flyover.xyz(pt+out*.14+back*.11,.13)
	var intensity=force*.71*sim.frost*(.43 if front else .97)*smoothstep(.7,4.,speed)
	if intensity<.025:return
	var size=rng.randf_range(.29,.58)*(.51+force)
	born([origin,Vector3(launch.x,.0,launch.y),when,rng.randf_range(.51,1.12),size,intensity,rng.randf(),POWDER])
	if rng.randf()>intensity*2.6:return
	var velocity=launch*rng.randf_range(.56,1.45)+sim.v*.19
	var lift=rng.randf_range(.48,1.9)+1.46*force
	var radius=rng.randf_range(.028,.091)*(.55+.74*force)
	chip(origin,Vector3(velocity.x,lift,velocity.y),radius)

# Snow that comes off a car: a slab as lumps, powder as a veil behind it.
func cast_off(at:Vector3,way:Vector3,cm:float,lumps:int):
	born([at,way*.8,elapsed,rng.randf_range(.5,.95),rng.randf_range(.22,.4)*(.6+minf(1.,cm*.12)),clampf(.12+cm*.05,0.,.6),rng.randf(),POWDER])
	for i in lumps:
		chip(at+Vector3(rng.randf_range(-.6,.6),rng.randf_range(0.,.15),rng.randf_range(-.6,.6)),way*rng.randf_range(.5,1.1)+Vector3(rng.randf_range(-.8,.8),rng.randf_range(.2,1.1),rng.randf_range(-.8,.8)),rng.randf_range(.05,.13))

# How long a lump flies before it meets the ground, which is taken to slope evenly from
# where it starts to where it would land on the level.
func fall_time(at:Vector3,way:Vector3)->float:
	var ground=Flyover.y(Vector2(at.x,at.z),at.y+.3)
	var t=drop_time(at.y-ground,way.y)
	if t<=.01:return t
	var slope=(Flyover.y(Vector2(at.x+way.x*t,at.z+way.z*t),at.y+.3)-ground)/t
	return drop_time(at.y-ground,way.y-slope)

func drop_time(high:float,up:float)->float:
	return clampf((up+sqrt(maxf(0.,up*up+19.62*high)))/9.81,0.,AIRTIME)

const AIRTIME=.78
func chip(at:Vector3,way:Vector3,radius:float):
	if flakes.is_empty():
		ice_epoch=elapsed
		ice_next=0
		ice_used=0
	flakes.append([at,way,elapsed,radius])
	if flakes.size()>MAX_ICE:flakes.pop_front()
	# See drive/chip.gdshader.
	var k=ice_next*12
	ice_buf[k]=at.x;ice_buf[k+1]=at.y;ice_buf[k+2]=at.z;ice_buf[k+3]=elapsed-ice_epoch
	ice_buf[k+4]=way.x;ice_buf[k+5]=way.y;ice_buf[k+6]=way.z;ice_buf[k+7]=radius
	ice_buf[k+8]=float(ice_next);ice_buf[k+9]=fall_time(at,way)
	ice_used=maxi(ice_used,ice_next+1)
	ice_next=(ice_next+1)%MAX_ICE
	ice_fresh=true

func draw_ice(now:float):
	while not flakes.is_empty() and elapsed-flakes[0][2]>AIRTIME:flakes.pop_front()
	if flakes.is_empty():
		if ice.visible_instance_count>0:ice.visible_instance_count=0
		return
	if ice_fresh:
		ice_fresh=false
		ice.custom_aabb=AABB(flakes.back()[0]-Vector3.ONE*90.,Vector3.ONE*180.)
		ice.buffer=ice_buf
		ice.visible_instance_count=ice_used
	ice.mesh.material.set_shader_parameter("now",now-ice_epoch)
