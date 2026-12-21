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
var surfaces=[]
var grid={}
var indexed=-1
var elapsed:=0.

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

func step(dt:float,gas:float,steer:float,brake:bool):
	elapsed+=dt
	energy=0.
	hit=0.
	var f=Vector2.UP.rotated(yaw)
	var r=f.orthogonal()
	var old_v=v
	var u=v.dot(f)
	var side=v.dot(r)
	var speed=v.length()
	wet=1.-smoothstep(-.93,1.68,L.dist(p))
	steering=move_toward(steering,steer,dt*(6.3 if abs(steer)<.08 else 4.8))
	# Yaw follows steering with finite response, while tyres shed lateral speed
	# independently. Fast countersteer can catch the slide before the rear grips.
	var grip=lerpf(4.35,2.12,smoothstep(3.,15.,speed)*abs(steering))
	grip*=1.-.42*L.snow(p,winter)
	if brake:grip*=.33
	var rate=steering*lerpf(1.42,1.83,smoothstep(1.,11.,speed))*smoothstep(0.,5.,speed)
	rate+=pull*smoothstep(1.,15.,speed)
	if brake:rate*=1.24
	if u<-.5:rate*=-1
	if wet>.84 and speed<4.5:
		rate=steering*1.3*signf(gas if gas!=0. else u)
	if L.dist(p)<-1.25 and gas>0.:
		var tangent=Vector2(1.,(L.shore(p.x+.25)-L.shore(p.x-.25))*2.).normalized()
		if tangent.dot(f)<0.:tangent=-tangent
		var away=(tangent+Vector2.DOWN*.43).normalized()
		rate+=clampf(f.angle_to(away)*2.7,-2.2,2.2)*smoothstep(1.25,2.4,-L.dist(p))
	turn=lerpf(turn,rate,1.-exp(-dt*(6.8 if brake else 8.9)))
	yaw=wrapf(yaw+turn*dt,-PI,PI)
	var drive=gas*(10.2 if gas>0 else 7.)
	drive*=1.-engine*.34
	if u*gas<0:drive=gas*15.
	if u< -6.4 and gas<0:drive=0.
	if brake:drive*=.27
	var drag=.48+speed*.064+.021*speed*speed
	if abs(gas)<.03:drag+=2.65
	if brake:drag+=4.4
	var friction=clampf(-side*grip,-18.,18.)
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
