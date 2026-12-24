extends RefCounted
# Farlar, stoplar ve pist lambaları. Işığın kendisini world/beams.gdshaderinc hesaplar;
# ölçüler oyundaki drive/lights.gd ile aynıdır.
const Makes=preload("res://drive/makes.gd")
const LOW=[30.,.46,.0,.25]
const HALOGEN=Vector3(1.,.83,.56)
const RED=Vector3(1.,.1,.06)
const SODIUM=Vector3(1.,.72,.38)
const GLOWS:=20
var dark:=0.
# Yağmurda ve siste gündüz de yanarlar.
var dim:=false
var at=PackedVector4Array()
var to=PackedVector4Array()
var lift=PackedVector4Array()
var tint=PackedVector3Array([HALOGEN,HALOGEN,HALOGEN])
var glow_at=PackedVector4Array()
var glow_tint=PackedVector4Array()
var glow_to=PackedVector4Array()
var box=PackedVector4Array()
var clear_:ImageTexture
var nothing:ImageTexture
var clock:=0.

func _init():
	for l in [at,to,lift,box]:l.resize(3)
	for l in [glow_at,glow_tint,glow_to]:l.resize(GLOWS)
	var far=PackedFloat32Array()
	far.resize(4*3*4)
	far.fill(99.)
	clear_=ImageTexture.create_from_image(Image.create_from_data(4,3,false,Image.FORMAT_RGBAF,far.to_byte_array()))
	nothing=ImageTexture.create_from_image(Image.create(4,4,false,Image.FORMAT_RGB8))

func glow(i:int,p:Vector3,power:float,col:Vector3,radius:float,dir:=Vector2.ZERO):
	glow_at[i]=Vector4(p.x,p.y,p.z,power)
	glow_tint[i]=Vector4(col.x,col.y,col.z,radius)
	glow_to[i]=Vector4(dir.x,dir.y,0. if dir==Vector2.ZERO else 1.,p.y+2.)

static func output(health:float,time:float,seed_:float)->float:
	if health<=.25:return .3
	if health>=.75:return 1.
	return .7 if sin(time*23.+seed_*9.)*sin(time*7.3+seed_*4.)<.8 else .3

# Yer ne kadar karla örtülü, 0..1: kar ışığı geri atar, farlar bembeyaz patlamasın.
var white:=0.

# me, others: race/racer.gd. posts: pist lambaları. eye: görüntünün ortası.
func tick(dt:float,me,others:Array,posts:Array,eye:Vector2):
	clock+=dt
	var on=1. if dark>.15 or dim else 0.
	for i in GLOWS:glow_at[i].w=0.
	var sim=me.sim
	var make=Makes.kind(sim.kind)
	var ahead=Vector2.UP.rotated(sim.yaw)
	var slope=tan(me.car.tilt)
	var y=me.car.position.y+make.lens
	for i in 2:
		var side=-1. if i==0 else 1.
		var p=sim.p+Vector2(make.side*side,-make.nose).rotated(sim.yaw)
		var dir=ahead.rotated(.075*side+sim.lamp_bend[i])
		at[i]=Vector4(p.x,y+slope*make.nose,p.y,on*output(sim.lamps[i],clock,i*3.1)*1.5*(1.-.42*white))
		to[i]=Vector4(dir.x,dir.y,LOW[0],LOW[1])
		lift[i]=Vector4(slope+LOW[2],LOW[3],y+2.6,0.)
	var stopping=me.brake or me.gas<0.
	for i in 2:
		var p=sim.p+Vector2((make.side+.02)*(-1. if i==0 else 1.),make.rear+.12).rotated(sim.yaw)
		glow(i,Vector3(p.x,y,p.y),(1. if stopping else .36*on)*2.6,RED,6.5 if stopping else 5.,-ahead)
	glow(3,Vector3(sim.p.x,sim.springs.y+1.1,sim.p.y),.12,Vector3(.8,.87,1.),3.6)
	me.lens(on,stopping)
	var k=4
	for o in others:
		var s=o.sim
		var f=Vector2.UP.rotated(s.yaw)
		var nose=s.p+f*3.1
		var tail=s.p-f*2.5
		var hold=o.brake or o.gas<0.
		if k<10:
			glow(k,Vector3(nose.x,s.springs.y+.8,nose.y),on*2.1*(1.-.3*white),HALOGEN,10.,f)
			glow(k+1,Vector3(tail.x,s.springs.y+.8,tail.y),(1. if hold else .36*on)*2.4,RED,5.5,-f)
			k+=2
		o.lens(on,hold)
	if on>0.:
		var near=posts.duplicate()
		near.sort_custom(func(a,b):return a[1].distance_squared_to(eye)<b[1].distance_squared_to(eye))
		for i in mini(10,near.size()):glow(10+i,near[i][0],1.9,near[i][2] if near[i].size()>2 else SODIUM,19.)

# Yerdeki bir nokta ne kadar aydınlık, 0..1: gece yağan yağmur ve kar ışıkta görünür.
func lit(x:float,z:float)->float:
	var best=0.
	for i in 2:
		var power=at[i].w
		if power<=.001:continue
		var dx=x-at[i].x
		var dz=z-at[i].z
		var ahead=dx*to[i].x+dz*to[i].y
		if ahead<.2 or ahead>to[i].z:continue
		var t=absf(-dx*to[i].y+dz*to[i].x)/(ahead*to[i].w+.12)
		if t<1.:best=maxf(best,power*(1.-t)*(1.-ahead/to[i].z)*1.6)
	for i in GLOWS:
		if glow_at[i].w>.001:best=maxf(best,glow_at[i].w*.6*(1.-Vector2(x-glow_at[i].x,z-glow_at[i].z).length()/glow_tint[i].w))
	return minf(best,1.)

var fed:={}
func feed(m:ShaderMaterial):
	if dark<=.001:
		if fed.get(m,false)==true:return
		fed[m]=true
		m.set_shader_parameter("dark",0.)
		return
	fed.erase(m)
	m.set_shader_parameter("dark",dark)
	m.set_shader_parameter("beam_at",at)
	m.set_shader_parameter("beam_to",to)
	m.set_shader_parameter("beam_lift",lift)
	m.set_shader_parameter("beam_tint",tint)
	m.set_shader_parameter("beam_stop",clear_)
	m.set_shader_parameter("glow_at",glow_at)
	m.set_shader_parameter("glow_tint",glow_tint)
	m.set_shader_parameter("glow_to",glow_to)
	m.set_shader_parameter("cast_map",nothing)
	m.set_shader_parameter("cast_box",box)
