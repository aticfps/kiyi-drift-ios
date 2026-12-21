extends RefCounted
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
var pull:=0.
var energy:=0.
var struck:=Vector3.ZERO
var winter:=0.
var pack=preload("res://drive/snowpack.gd").new()
var powder:=0.
var frost:=0.
var spin:=0.
var surfaces=[]
var grid={}
var indexed=-1
var elapsed:=0.
# Ground under the car for grip and sound (see land.gd).
var ground_kind:=0
var ground:=Vector3.ONE

func index_solids():
	grid.clear()
	indexed=surfaces.size()
	for obj in surfaces:
		var cell=Vector2i(floori(obj.x/16.),floori(obj.y/16.))
		for dx in range(-1,2):
			for dz in range(-1,2):
				var key=cell+Vector2i(dx,dz)
				if not grid.has(key):grid[key]=[]
				grid[key].append(obj)


func reset(start:Vector2,angle:float):
	pack.clear()
	powder=0.
	frost=0.
	spin=0.
	longitudinal=0.
	side_acc=0.
	p=start
	damage=0.
	engine=0.
	pull=0.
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

func loose_depth(axle:Vector2,cover:float)->float:
	if cover<=0.:return 0.
	var loose=lerpf(.14,1.,smoothstep(4.,6.4,absf(axle.x-L.road(axle.y))))
	var offset=Vector2.RIGHT.rotated(yaw)*.953
	var packed=(pack.packed_at(axle-offset)+pack.packed_at(axle+offset))*.5
	return cover*loose*(1.-.82*packed)

func step(dt:float,gas:float,steer:float,brake:bool):
	elapsed+=dt
	energy=0.
	hit=0.
	var f=Vector2.UP.rotated(yaw)
	var r=Vector2.RIGHT.rotated(yaw)
	var old_v=v
	var u=v.dot(f)
	var side=v.dot(r)
	var speed=v.length()
	wet=1.-smoothstep(-.93,1.68,L.dist(p))
	# Separate front and rear contacts so crossing the verge changes grip progressively.
	var front=p+f*1.46
	var rear=p-f*1.42
	var sf=L.snow(front,winter)
	var sr=L.snow(rear,winter)
	frost=(sf+sr)*.5
	var df=loose_depth(front,sf)
	var dr=loose_depth(rear,sr)
	powder=(df+dr)*.5
	# Surface grip fades out under snow so winter handling is unchanged.
	var gf=L.ground(front).lerp(Vector3(1.,0.,1.),sf)
	var gr=L.ground(rear).lerp(Vector3(1.,0.,1.),sr)
	ground=(gf+gr)*.5
	ground_kind=L.ground_kind(p)
	var packed_grip=lerpf(1.,.62,frost)
	var fast=smoothstep(3.,15.,speed)
	var coasting=absf(gas)<.03
	var stopping=u*gas<0.
	var direction=-1. if u<-.5 else 1.
	var throttle=0. if stopping or brake else absf(gas)
	var load_shift=clampf(longitudinal*.013,-.15,.12)
	var catching=steer*side>0. and absf(side)>1.
	var response=6.7 if catching else (5.6 if absf(steer)<.08 else 4.2)
	steering=move_toward(steering,steer,dt*response)
	var angle=steering*lerpf(.49,.295,fast)
	var front_scrub=side+1.46*turn-u*tan(angle)
	var rear_scrub=side-1.42*turn
	var front_cap=10.4*(1.-.44*sf-.085*df)*(1.-load_shift)
	var rear_cap=10.1*(1.-.43*sr-.09*dr)*(1.+load_shift)
	var spin_target=throttle*clampf(.7*sr+.23*dr+.45*fast*absf(steering)+absf(rear_scrub)*.046,0.,1.)
	spin=lerpf(spin,spin_target,1.-exp(-dt*6.))
	var lock_factor=.12 if brake else 1.-.39*spin-.2*fast*absf(steering)*throttle
	front_cap*=gf.x
	rear_cap*=gr.x
	front_cap*=1.-.19*fast*absf(steering)
	var front_force=clampf(-front_scrub*(2.68-sf*.95)*gf.x,-front_cap,front_cap)
	var rear_force=clampf(-rear_scrub*(2.64-1.01*sr)*gr.x*lock_factor,-rear_cap*lock_factor,rear_cap*lock_factor)
	# Blend tyre torque with speed-sensitive steering assist for digital controls.
	var rate=steering*lerpf(1.41,1.62,fast)*smoothstep(0.,5.,speed)*direction
	rate*=1.-frost*.28-.075*powder
	if brake:rate*=1.33
	var moment=(front_force*1.46-rear_force*1.42)*.145
	rate+=pull*smoothstep(1.,15.,speed)
	if wet>.84 and speed<4.5:
		rate=steering*1.3*signf(gas if gas!=0. else u)
	if L.dist(p)<-1.25 and gas>0.:
		var tangent=Vector2(1.,(L.shore(p.x+.25)-L.shore(p.x-.25))*2.).normalized()
		if tangent.dot(f)<0.:tangent=-tangent
		var away=(tangent+Vector2.DOWN*.43).normalized()
		rate+=clampf(f.angle_to(away)*2.7,-2.2,2.2)*smoothstep(1.25,2.4,-L.dist(p))
	var response_yaw=(5.75-1.95*frost)*(1.32 if catching else 1.)
	turn=lerpf(turn,rate+moment/response_yaw,1.-exp(-dt*response_yaw))
	yaw=wrapf(yaw+turn*dt,-PI,PI)
	var drive=gas*(10.2 if gas>0 else 7.)*(1.-engine*.34)
	drive*=1.-.24*sr-.10*dr
	drive*=ground.z
	if stopping:drive=gas*15.*packed_grip*lerpf(1.,ground.x,.8)
	if u< -6.4 and gas<0:drive=0.
	if brake:drive*=.22
	var drag=.48+speed*.064+.021*speed*speed+powder*(.44+.079*speed)+ground.y*(1.+speed*.05)
	if coasting:drag+=2.45*packed_grip
	if brake:drag+=5.2*packed_grip*ground.x
	var friction=front_force+rear_force
	var slope=L.slope(p)
	v+=(f*drive+r*friction-slope*5.6)*dt
	v=v.move_toward(Vector2.ZERO,(drag+wet*(1.95+speed*.24))*dt)
	if speed<.14 and abs(gas)<.01:v=Vector2.ZERO
	v=v.limit_length(21.)
	p+=v*dt
	var depth=L.dist(p)
	if depth< -2.45:
		var n=Vector2((L.shore(p.x-.1)-L.shore(p.x+.1))*5.,1.).normalized()
		p.y=L.shore(p.x)-2.44
		v-=n*minf(0.,v.dot(n))*1.08
	for i in 2:
		var bound=179. if i==0 else 462.
		if abs(p[i])>bound:
			p[i]=sign(p[i])*bound
			v[i]*=-.29
	struck=Vector3.ZERO
	if indexed!=surfaces.size():index_solids()
	for obj in grid.get(Vector2i(floori(p.x/16.),floori(p.y/16.)),[]):
		if abs(obj.x-p.x)>6. or abs(obj.y-p.y)>6.:continue
		var obstacle=Vector2(obj.x,obj.y)
		var contact=p+f*clampf((obstacle-p).dot(f),-1.28,1.29)
		var offset=contact-obstacle
		var sep=offset.length()
		if sep>=obj.z+1.:continue
		var normal=offset/maxf(.0001,sep)
		if sep<.0001:normal=r
		var arm=contact-p-normal
		var lever=arm.cross(normal)
		var impact=maxf(-v.dot(normal)-turn*lever,0.)
		if impact>hit:
			struck=obj
			point=arm.rotated(-yaw)
			inward=normal.rotated(-yaw)
			hit=impact
		p+=normal*(obj.z+1.-sep)
		var impulse=impact*1.23/(1.+lever*lever*.52)
		v+=normal*impulse
		turn=clampf(turn+lever*impulse*.52,-4.,4.)
	if hit>3.:
		energy=clampf((hit*hit-9.)/338.,0.,1.)
		damage=minf(1.,damage+energy*.64)
		engine=minf(1.,engine+energy*smoothstep(.8,2.,-point.y))
		pull=clampf(pull+energy*point.x*.21,-.18,.18)
	forward_speed=v.dot(f)
	slip=clampf((abs(side)+abs(turn)*1.26)/8.,0.,1.)
	longitudinal=clampf((v-old_v).dot(f)/dt,-15.,12.)
	side_acc=clampf((v-old_v).dot(r)/dt,-17.,17.)
