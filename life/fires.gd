extends Node3D
# Camp fires: wood, heat, rain, light and warmth. drive/lights.gd lights the ground around
# the two nearest ones and lets trunks and people throw shadows.
const L=preload("res://world/land.gd")
const Batch=preload("res://world/batch.gd")
const Items=preload("res://life/items.gd")
const GLOW:=Vector3(1.,.55,.2)
# Each: p, wood (hours left), heat 0..1.4, lit, ash (hours burnt), damp.
var list=[]
var nodes=[]
var mat
var clock:=0.
# For each fire, what drive/lights.gd shows this frame.
var bright=PackedFloat32Array()

func setup(game):
	mat=game.scene.mat

func clear():
	for n in nodes:n.queue_free()
	nodes.clear()
	list.clear()

func load_from(saved:Array):
	clear()
	for f in saved:add(f.duplicate())

# extra: "stove", the piece it burns in, with "y" its floor, "mouth" its door and "room" its house.
func start(p:Vector2,wood:float,extra:={})->Dictionary:
	var f={"p":p,"wood":wood,"heat":.25,"lit":true,"ash":0.,"damp":0.}
	f.merge(extra)
	add(f)
	return f

func remove(f:Dictionary):
	for k in list.size():
		if not is_same(list[k],f):continue
		nodes[k].queue_free()
		nodes.remove_at(k)
		list.remove_at(k)
		return

func add(f:Dictionary):
	list.append(f)
	var root=Node3D.new()
	add_child(root)
	if f.has("stove"):
		# Behind the grate of an iron stove: a small flame and nothing else.
		root.position=Vector3(f.mouth.x,f.y+.36,f.mouth.y)
		root.set_meta("wood",Node3D.new())
		root.add_child(root.get_meta("wood"))
		root.set_meta("flame",flame())
		root.get_meta("flame").scale=Vector3(.26,.24,.26)
		root.add_child(root.get_meta("flame"))
		nodes.append(root)
		return
	root.position=L.xyz(f.p)
	var b=Batch.new()
	b.chill=0.
	b.tag=Vector2(3.,.4)
	var dice=RandomNumberGenerator.new()
	dice.seed=hash(Vector2i(roundi(f.p.x*8.),roundi(f.p.y*8.)))
	# A ring of stones, charred sticks leaning together, ash underneath.
	for i in 9:
		var a=i*TAU/9.+dice.randf_range(-.12,.12)
		var r=dice.randf_range(.1,.16)
		b.box(Vector3(cos(a)*.52,r*.5,sin(a)*.52),Vector3(r*1.7,r*1.3,r*1.4),Color("7d7d78")*dice.randf_range(.75,1.1),Basis(Vector3(.3,1.,.2).normalized(),a*2.))
	b.tag=Vector2.ZERO
	b.rod(Vector3(0,-.02,0),Vector3(0,.035,0),.44,Color("3b3733"),11,.4)
	b.put(root,mat)
	b=Batch.new()
	b.chill=0.
	for i in 7:
		var a=i*TAU/7.+.3
		var out=Vector3(cos(a),0,sin(a))
		b.rod(out*.4+Vector3.UP*.04,out*-.06+Vector3.UP*(.3+.05*(i%3)),.045,Color("4a3425") if i%2 else Color("2a201b"),5,.035)
	var wood=b.put(root,mat)
	var fire=flame()
	root.add_child(fire)
	root.set_meta("wood",wood)
	root.set_meta("flame",fire)
	nodes.append(root)

# Flames, sparks and smoke as cards that face the camera.
static func flame()->MeshInstance3D:
	var mesh=ArrayMesh.new()
	var v=PackedVector3Array()
	var c=PackedColorArray()
	var uv=PackedVector2Array()
	var card=func(w:float,h:float,y:float,kind:float,id:float):
		for q in [[0,0],[1,0],[1,1],[0,0],[1,1],[0,1]]:
			v.append(Vector3((q[0]-.5)*w,q[1]*h,y))
			c.append(Color(kind,id,0.))
			uv.append(Vector2(q[0],1.-q[1]))
	card.call(.98,1.25,.04,0.,.1)
	card.call(.72,.95,.02,0.,.55)
	card.call(1.3,2.6,.2,.5,.3)
	card.call(1.9,4.2,.55,1.,.7)
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=v
	arrays[Mesh.ARRAY_COLOR]=c
	arrays[Mesh.ARRAY_TEX_UV]=uv
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	mesh.custom_aabb=AABB(Vector3(-2.5,-.2,-2.5),Vector3(5,5.6,5))
	var node=MeshInstance3D.new()
	node.mesh=mesh
	node.material_override=ShaderMaterial.new()
	node.material_override.shader=preload("res://life/flame.gdshader")
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node

# Burns for this many game hours. rain 0..1, wind 0..1.
func burn(hours:float,rain:float,wind:float):
	for k in range(list.size()-1,-1,-1):
		var f=list[k]
		# A roof keeps the rain off, walls the wind (life/builds.gd).
		f.damp=clampf(f.damp+hours*(rain*(1.-f.get("roof",0.))*2.6-.3-(.9*f.heat if f.lit else 0.)),0.,1.)
		if not f.lit:
			f.heat=maxf(0.,f.heat-hours*1.5)
			f.ash+=hours
			# Cold ashes are gone after some days.
			if f.wood<=0. and f.ash>96.:
				nodes[k].queue_free()
				nodes.remove_at(k)
				list.remove_at(k)
			continue
		var goal=clampf(.3+f.wood*.32,.3,1.3)*(1.-.85*f.damp)
		f.heat=move_toward(f.heat,goal,hours*(5. if goal>f.heat else 2.2))
		var burns=hours*(.55+.5*f.heat+.35*wind*(1.-f.get("calm",0.)))*(.5 if f.has("stove") else 1.)
		f.wood-=burns
		f.burnt=snappedf(minf(24.,f.get("burnt",0.)+burns),.01)
		if f.wood<=0. or f.heat<.14:
			f.lit=false
			f.wood=maxf(0.,f.wood)
			f.ash=0.

# What can be raked out of a cold one: ash, and now and then a piece of charcoal.
static func leavings(f:Dictionary)->Array:
	var out=[]
	var n=int(f.get("burnt",0.)/1.4)
	if n>0:out.append(Items.make("ash",mini(8,n)))
	if n>2:out.append(Items.make("coal",mini(4,n/3)))
	return out

# Degrees a person feels from the fires around.
func warmth(p:Vector2)->float:
	var sum=0.
	for f in list:
		if f.heat<.05:continue
		var d=f.p.distance_to(p)
		if d>9.:continue
		sum+=f.heat*36./(1.+pow(d/1.15,2.))
	return minf(sum,40.)

func nearest(p:Vector2,reach:float,lit_only:=false)->int:
	var best=-1
	for k in list.size():
		if lit_only and not list[k].lit:continue
		var d=list[k].p.distance_to(p)
		if d<reach:
			reach=d
			best=k
	return best

# Once per drawn frame.
func draw(dt:float,game):
	clock+=dt
	bright.resize(list.size())
	var sun=Vector3.ONE*(1.-game.lights.dark)
	for k in list.size():
		var f=list[k]
		var flicker=.86+.09*sin(clock*11.3+k)+.06*sin(clock*17.9+k*2.)+.05*sin(clock*5.1)
		bright[k]=f.heat*flicker if f.lit else f.heat*.25
		var root=nodes[k]
		root.visible=f.p.distance_squared_to(Vector2(game.aim.x,game.aim.z))<2500.
		if not root.visible:continue
		root.get_meta("wood").visible=f.wood>.05 or f.lit
		var flame=root.get_meta("flame")
		flame.visible=f.lit or f.heat>.08
		if not flame.visible:continue
		show_flame(flame,f.heat if f.lit else 0.,(0. if f.has("stove") else clampf(.35+.7*f.damp+.5*(1.-f.heat),0.,1.)*(1. if f.lit else .6)),sun,game)

func show_flame(node:GeometryInstance3D,heat:float,smoke:float,daylight:Vector3,game):
	var m=node.material_override
	m.set_shader_parameter("clock",clock)
	m.set_shader_parameter("heat",heat)
	m.set_shader_parameter("lean",clampf(game.weather.wind.x*(.12+game.weather.gust*.6),-1.1,1.1))
	m.set_shader_parameter("smoke_amount",smoke)
	m.set_shader_parameter("daylight",daylight)
