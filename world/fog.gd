extends MeshInstance3D
# Where fog lies and how it is drawn (world/fog.gdshader). The land around whoever is looked at
# is kept as a small wrapped map: how high the ground is on the whole, so that hollows fill up
# before slopes do, and how much gathers there: over water and marsh, among trees, less in streets.
const L=preload("res://world/land.gd")
const CELL:=16.
const N:=32
# So many places a frame: a quarter of a millisecond.
const SOME:=10
# How many cells around count for the level.
const WIDE:=2
var material:=ShaderMaterial.new()
var image:=Image.create(N,N,false,Image.FORMAT_RGBAH)
var texture_:ImageTexture
# What is known of each cell: [height, how damp, how much wood]; and which cell stands in which place.
var known:={}
var held:={}
var middle:=Vector2i(1<<20,0)
var base:=0.
var seed_:=0
var queue:Array[Vector2i]=[]

func _init():
	var quad=QuadMesh.new()
	quad.size=Vector2(2,2)
	mesh=quad
	extra_cull_margin=16384.
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	material.shader=preload("res://world/fog.gdshader")
	material.render_priority=8
	material_override=material
	texture_=ImageTexture.create_from_image(image)
	material.set_shader_parameter("grains",preload("res://art/grains.png"))
	material.set_shader_parameter("lie",texture_)
	material.set_shader_parameter("lie_span",N*CELL)
	hide()

func place(c:Vector2i)->Array:
	var k=known.get(c)
	if k==null:
		var p=(Vector2(c)+Vector2(.5,.5))*CELL
		var f=L.sample(p)
		# Water within a stone's throw, marsh, wood; streets are warmer and drier.
		var wet=1.-smoothstep(4.,75.,f[1])
		k=[maxf(f[0],0.),clampf(.62+.55*wet+.6*f[4]+.3*f[3]-.28*L.urban(p),.3,1.5),clampf(f[3],0.,1.)]
		known[c]=k
	return k

func work(c:Vector2i):
	var sum=0.
	var all=0.
	for x in range(-WIDE,WIDE+1):for y in range(-WIDE,WIDE+1):
		var w=1./(1.+x*x+y*y)
		sum+=place(c+Vector2i(x*2,y*2))[0]*w
		all+=w
	var here=place(c)
	# Never far over the ground: fog lies in a valley, it does not fill a gorge to the brim.
	# Trees hold it, on a hillside too.
	var level=clampf(sum/all,here[0]-lerpf(3.5,.3,smoothstep(.15,.7,here[2])),here[0]+1.1)
	image.set_pixel(posmod(c.x,N),posmod(c.y,N),Color(level-base,here[1],0.,1.))
	held[Vector2i(posmod(c.x,N),posmod(c.y,N))]=c

# at_once: when nothing of the land shown is known yet.
func look(p:Vector2):
	var c=Vector2i((p/CELL).floor())
	if seed_!=L.SEED or (c-middle).length_squared()>N*N/4:
		seed_=L.SEED
		known.clear()
		held.clear()
		base=roundf(maxf(L.base_height(p),0.))
		material.set_shader_parameter("base",base)
		middle=Vector2i(1<<20,0)
	if c!=middle:
		middle=c
		queue=[]
		for x in range(-N/2,N/2):for y in range(-N/2,N/2):
			var q=c+Vector2i(x,y)
			if held.get(Vector2i(posmod(q.x,N),posmod(q.y,N)))!=q:queue.append(q)
		queue.sort_custom(func(a,b):return (a-c).length_squared()>(b-c).length_squared())
		if known.size()>4000:known.clear()
	if queue.is_empty():return
	for k in (queue.size() if held.is_empty() else mini(SOME,queue.size())):work(queue.pop_back())
	texture_.update(image)

func set_(what:StringName,value):material.set_shader_parameter(what,value)

# Everything it shows comes from the weather; sun: the light of the hour, black: how dark.
func tick(game,sun:Vector3,black:float,indoors:Array):
	var w=game.weather
	var on_foot=game.walker.active
	look(Vector2(game.aim.x,game.aim.z))
	var p=game.here()
	set_(&"eye",Vector3(p.x,game.aim.y,p.y))
	var view=game.camera.size
	set_(&"free_",view*(.2 if on_foot else .24))
	# How far one sees is told by the picture: at the thickest its rim is all but gone.
	var thick=maxf(w.mist*(1.-.4*w.blind),maxf(.5*w.dust,.18*w.swelter))
	set_(&"haze",1.75*pow(thick,1.6)/view)
	set_(&"low",w.low*1.5+thick*.5*(1.-w.dust)*(1.-.8*w.swelter))
	set_(&"high",lerpf(1.1,3.2,smoothstep(.15,.85,w.mist))*(1.+.35*w.steam))
	set_(&"banks",clampf(.95-.55*w.mist*(1.-w.steam),.3,.95))
	set_(&"blind",w.blind)
	set_(&"drift",w.flow)
	var grey=Vector3.ONE*(sun.x*.3+sun.y*.5+sun.z*.2)
	var pale=sun.lerp(grey,.45)*Vector3(.76,.85,.93)*(1.+.42*game.climate.severe*minf(1.,w.snowfall))
	pale=pale.lerp(sun*Vector3(.86,.71,.47),smoothstep(0.,.5,w.dust))
	pale=pale.lerp(sun*Vector3(1.02,.95,.8),smoothstep(0.,.6,w.swelter)*(1.-w.mist))
	set_(&"tint",pale+Vector3(.035,.047,.055)*(1.-.85*black))
	# A low sun shines into it.
	var from=game.sun_from
	var rise=smoothstep(-.02,.1,game.climate.sun)*(1.-smoothstep(.22,.6,game.climate.sun))*(1.-game.climate.cloud*.85)
	set_(&"glow",Vector3(.15,.11,.06)*rise)
	set_(&"sun_way",Vector2(from.x,from.z).normalized())
	# Fog lamps shine in under it, a high beam lights the fog itself.
	var lights=game.lights
	var nose=game.sim.p+Vector2.UP.rotated(game.sim.yaw)*2.4
	set_(&"nose",nose)
	set_(&"way",Vector2.UP.rotated(game.sim.yaw))
	set_(&"low_lamp",0. if on_foot else lights.fog_power)
	set_(&"glare",0. if on_foot else clampf(maxf(lights.at[0].w,lights.at[1].w),0.,1.)*lights.dark*(1. if lights.state==lights.HIGH_BEAM else .3))
	set_(&"lamps",1.1 if not on_foot and game.lights.state==game.lights.HIGH_BEAM else .65)
	set_(&"rooms",indoors[0].size())
	if not indoors[0].is_empty():
		set_(&"room",indoors[0])
		set_(&"room_at",indoors[1])
	game.lights.feed(material)
