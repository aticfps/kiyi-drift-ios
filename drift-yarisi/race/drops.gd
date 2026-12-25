extends MeshInstance3D
# Takip kamerasında yağan: kameranın çevresinde dönüp duran bir kutunun içinde yağmur, kar, dolu ya
# da savrulan toz. Taneler ekrana değil dünyaya bağlıdır; yerlerini gölgelendirici bulur
# (race/drops.gdshader), işlemciye düşen yalnız birkaç sayıdır.
const MOST:=1100
var game
var paint_:=ShaderMaterial.new()
# Şimdiye kadar aldıkları yol.
var gone:=Vector3.ZERO

func _init():
	var verts=PackedVector3Array()
	var uvs=PackedVector2Array()
	var dice=RandomNumberGenerator.new()
	dice.seed=41
	for i in MOST:
		var p=Vector3(dice.randf(),dice.randf(),dice.randf())
		for q in [Vector2(-1.,0.),Vector2(1.,0.),Vector2(1.,1.),Vector2(-1.,0.),Vector2(1.,1.),Vector2(-1.,1.)]:
			verts.append(p)
			uvs.append(Vector2(q.x+3.*float(i),q.y))
	var a=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=verts
	a[Mesh.ARRAY_TEX_UV]=uvs
	mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	mesh.custom_aabb=AABB(Vector3.ONE*-400.,Vector3.ONE*800.)
	paint_.shader=preload("res://race/drops.gdshader")
	material_override=paint_
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	top_level=true
	hide()

func paint(sun:Vector3,dt:float):
	if not game.view.deep():return
	var w=game.sky.weather
	var c=game.sky.climate
	var gale=c.severe*float(c.kind==c.GALE)
	# [pay, düşme hızı, rüzgâr payı, uzunluk, kalınlık, renk]
	var now=[]
	if w.hail>.05:now=[w.hail*.6,17.,.1,.05,.028,Color(.95,.98,1.,.95)]
	elif w.snowfall>.02:now=[w.snowfall*(.75+.25*c.severe),1.5+1.2*c.severe,.55+.5*c.severe,.0,.03,Color(1.,1.,1.02,.95)]
	elif w.rain>.02:now=[w.rain*(.7+.3*c.severe),15.,.35,.62,.011,Color(.76,.87,1.,.42)]
	elif gale>.05:now=[gale*.5,.5,.9,.0,.028,Color(.72,.52,.3,.9)]
	visible=not now.is_empty()
	if not visible:return
	for k in [0,3,4,5]:paint_.set_shader_parameter(["share","","","long_","thick","tint"][k],now[k])
	var run=Vector3(game.sky.gale.x*now[2],-now[1],game.sky.gale.y*now[2])
	gone+=run*dt
	paint_.set_shader_parameter("clock",fposmod(w.clock,600.))
	paint_.set_shader_parameter("run",run)
	paint_.set_shader_parameter("gone",gone)
	paint_.set_shader_parameter("daylight",sun.max(Vector3.ONE*.3))
	game.lamps.feed(paint_)
