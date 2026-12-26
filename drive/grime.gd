extends RefCounted
# What sticks to a car: mud thrown up by its wheels, dust of dry roads, and blood where somebody was
# hit. Told on the car itself (in the shape it had when new), so it moves and bends with the metal.
# Rain washes it off bit by bit, a ford does the lower half at once. car.gdshader draws it.
const MOST:=12
var mud:=0.
var dust:=0.
# Each: [where on the car, how wide, how much 0..1, how dry 0..1].
var blood:=[]
var told:=[]
# The windscreen: where it was struck (across, height), and how badly 0..1. It stays until it is mended.
var screen:=Vector3.ZERO

func clear():
	mud=0.
	dust=0.
	blood=[]
	told=[]
	screen=Vector3.ZERO

func pack()->Array:
	return [snappedf(mud,.01),snappedf(dust,.01),blood.map(func(b):return [b[0].snappedf(.01),snappedf(b[1],.01),snappedf(b[2],.01),snappedf(b[3],.01)]),screen.snappedf(.01)]
func unpack(from:Array):
	clear()
	if from.size()<3:return
	mud=clampf(from[0],0.,1.)
	dust=clampf(from[1],0.,1.)
	blood=from[2].map(func(b):return b.duplicate())
	if from.size()>3:screen=from[3]

func splash(at:Vector3,wide:float,much:float):
	for b in blood:
		if b[0].distance_to(at)<.34:
			b[1]=minf(.5,b[1]+wide*.14)
			b[2]=minf(.95,b[2]+much*.4)
			b[3]*=.3
			return
	blood.append([at,wide,minf(1.,much),0.])
	if blood.size()>MOST:
		var least=0
		for i in blood.size():if blood[i][2]*blood[i][1]<blood[least][2]*blood[least][1]:least=i
		blood.remove_at(least)

# around: "rain" 0..1, "wet" 0..1 how wet the ground is, "ford" metres of water it stands in, "soft"
# whether it is off the road; speed in m/s; hours by the clock of the game.
func step(dt:float,hours:float,around:Dictionary,speed:=0.):
	var going=smoothstep(3.,16.,speed)
	if around.soft and speed>2.:
		mud=minf(1.,mud+dt*going*around.wet*.030)
		dust=minf(1.,dust+dt*going*(1.-around.wet)*.012)
	elif speed>2.:
		# A wet road throws some up as well, a dry one hardly any.
		mud=minf(maxf(mud,.35),mud+dt*going*around.wet*.0035)
		dust=minf(maxf(dust,.4),dust+dt*going*(1.-around.wet)*.0012)
	var runs=around.rain*hours
	mud=maxf(0.,mud-runs*(.35 if speed<2. or not around.soft else 0.))
	dust=maxf(0.,dust-runs*1.6)
	if around.ford>.35:
		mud=maxf(0.,mud-dt*.25*minf(1.,around.ford))
		dust=maxf(0.,dust-dt*.2)
	for i in range(blood.size()-1,-1,-1):
		var b=blood[i]
		b[3]=minf(1.,b[3]+hours*.55)
		# Dried on it holds longer; what the air drives against it takes some along.
		b[2]-=runs*lerpf(1.1,.5,b[3])*(1.+.5*going)
		if around.ford>b[0].y+.1:b[2]-=dt*.3
		if b[2]<=.03:blood.remove_at(i)

func show(m:ShaderMaterial,much:=2):
	var now=[snappedf(mud,.01),snappedf(dust,.01),blood.size() if much>0 else 0,screen]
	for b in blood:now.append_array([b[0],snappedf(b[1],.01),snappedf(b[2],.02),snappedf(b[3],.05)])
	if now==told:return
	told=now
	var at=PackedVector4Array()
	var how=PackedVector2Array()
	at.resize(MOST)
	how.resize(MOST)
	for i in blood.size():
		at[i]=Vector4(blood[i][0].x,blood[i][0].y,blood[i][0].z,blood[i][1])
		how[i]=Vector2(blood[i][2],blood[i][3])
	m.set_shader_parameter("mud",now[0])
	m.set_shader_parameter("crazed",screen)
	m.set_shader_parameter("road_dust",now[1])
	m.set_shader_parameter("bloods",now[2])
	m.set_shader_parameter("blood_at",at)
	m.set_shader_parameter("blood_how",how)
