extends RefCounted
# Snow lying on a car, in cm for each part of it from the nose to the tail. It comes down
# with the weather and goes for reasons: a warm engine under the bonnet, the heater behind
# the glass, wipers, sun, rain and thaw, and the wind of driving, which carries powder off
# and leaves wet snow lying. A slab on a warmed roof comes down when the car is braked.
# car.gdshader draws it, on the body and as a cover of its own (drive/drift.gd).
const BONNET=0
const SCREEN=1
const ROOF=2
const PANE=3
const BACK=4
const MOST:=45.
var cm:=PackedFloat32Array([0.,0.,0.,0.,0.])
# Thrown up by the wheels against sills and bumpers, 0..1.
var sides:=0.
# How warm the engine is and the cabin, 0..1.
var heat:=0.
var cabin:=0.
# How long the snow has lain: it bonds, and the wind gets less hold of it.
var age:=0.
# What blows off just now, cm a second, and slabs that came down: [part, cm, 1 forward or -1].
var blown:=0.
var slid:=[]

# Settles where it falls: steep glass keeps less.
const CATCH:=[.95,.7,1.,.75,.95]
# How much of the wind of driving each part gets.
const DRAUGHT:=[.85,1.2,.8,.45,.3]

func clear():
	cm.fill(0.)
	sides=0.
	heat=0.
	cabin=0.
	age=0.
	blown=0.
	slid.clear()

func lay(depth:float):
	for i in 5:cm[i]=clampf(depth*CATCH[i],0.,MOST)
	age=6.

func total()->float:
	return (cm[0]+cm[2]+cm[4])/3.

# around: "fall" cm of snow an hour, "air" degrees, "rain" 0..1, "sun" 0..1, "gale" m/s.
# hours: by the clock of the game, for what the weather and warmth do. dt: seconds of
# driving. speed: m/s through the air, push: acceleration forwards, m/s2.
func step(dt:float,hours:float,around:Dictionary,speed:=0.,push:=0.,runs:=false,powder:=0.):
	slid.clear()
	blown=0.
	if runs:
		heat=lerpf(heat,1.,1.-exp(-hours/.9))
		cabin=lerpf(cabin,1.,1.-exp(-hours/1.6))
	else:
		heat*=exp(-hours/2.2)
		cabin*=exp(-hours/1.2)
	var air:float=around.air
	var still=1.-.8*smoothstep(4.,16.,speed)
	var fresh=around.fall*hours*still
	var lying=total()
	if fresh>0.:age*=maxf(0.,1.-fresh/maxf(.5,lying+fresh))
	age=minf(age+hours,48.)
	# Snow near thawing point is sticky, and old snow has bonded.
	var wet=smoothstep(-5.,.5,air)
	var hold=8.+9.*wet+5.*smoothstep(3.,20.,age)
	var thaw=maxf(0.,air)*.35+around.rain*(.6+.25*maxf(0.,air))+(.22*around.sun*smoothstep(-9.,1.,air))
	# In hard frost the same warmth melts less.
	var warm=clampf(1.+air/24.,.25,1.2)
	var draught=maxf(speed,around.gale*.55)
	for i in 5:
		cm[i]+=fresh*CATCH[i]
		if cm[i]<=0.:continue
		var melts=thaw
		match i:
			BONNET:melts+=7.*heat*warm
			SCREEN,PANE:melts+=5.*cabin*warm
			ROOF:melts+=.9*cabin*warm
		cm[i]*=1.-minf(.5,.012*hours)
		cm[i]-=melts*hours
		var over=maxf(0.,draught*DRAUGHT[i]-hold)/10.
		if over>0. and cm[i]>0.:
			var off=minf(cm[i],over*over*.09*minf(1.,.25+cm[i]*.25)*dt)
			cm[i]-=off
			blown+=off/maxf(dt,.0001)
		cm[i]=clampf(cm[i],0.,MOST)
	if runs:cm[SCREEN]=move_toward(cm[SCREEN],0.,dt*(1.4 if cm[SCREEN]<5. else .45))
	# Water under the slab on the roof lets it go.
	var loose=smoothstep(.45,.9,cabin)*smoothstep(-16.,-4.,air)+smoothstep(.5,3.,air)
	if cm[ROOF]>3. and loose>.5 and absf(push)>lerpf(6.5,3.6,minf(1.,loose-.5)):
		var goes=cm[ROOF]*.8
		cm[ROOF]-=goes
		if push<0.:
			cm[SCREEN]=minf(MOST,cm[SCREEN]+goes*.45)
			cm[BONNET]=minf(MOST,cm[BONNET]+goes*.2)
		else:cm[BACK]=minf(MOST,cm[BACK]+goes*.35)
		slid.append([ROOF,goes,1. if push<0. else -1.])
	sides=clampf(sides+dt*powder*smoothstep(3.,14.,speed)*.03*(1.-.7*smoothstep(-1.,2.,air))-hours*(.05+.5*maxf(0.,air)+around.rain),0.,1.)

# A hard landing or a crash shakes it.
func jolt(force:float):
	if force<=0.:return
	for i in 5:
		var goes=cm[i]*clampf(force,0.,.7)
		if goes<.4:continue
		cm[i]-=goes
		slid.append([i,goes,0.])

# A car that stood by: it has gained and lost what the ground did since it was left.
func catch_up(ground_then:float,ground_now:float,hours:float,roofed:bool):
	heat*=exp(-hours/2.2)
	cabin*=exp(-hours/1.2)
	for i in 5:cm[i]=0. if roofed else clampf(cm[i]+(ground_now-ground_then)*CATCH[i],0.,minf(MOST,ground_now*CATCH[i]+1.))
	sides=minf(sides,ground_now*.2)
	if ground_now>ground_then:age=0.
	else:age=minf(48.,age+hours)

func pack()->Array:
	return [snappedf(cm[0],.1),snappedf(cm[1],.1),snappedf(cm[2],.1),snappedf(cm[3],.1),snappedf(cm[4],.1),snappedf(sides,.01)]

func unpack(from:Array):
	clear()
	if from.size()<6:return
	for i in 5:cm[i]=clampf(float(from[i]),0.,MOST)
	sides=clampf(float(from[5]),0.,1.)
	age=12.

func show(material:ShaderMaterial):
	material.set_shader_parameter("snow_cm",cm)
	material.set_shader_parameter("sprayed",sides)
