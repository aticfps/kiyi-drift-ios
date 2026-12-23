extends SceneTree
# What each part of the picture costs, in the thick of a wood and in the middle of a city.
# Needs a real graphics chip: .github/workflows/apple-gl.yml runs it on a Mac, whose chip works
# like that of a phone. The ratios count, the times are not those of a phone.
#   godot --path . --disable-vsync --script res://tests/cost.gd
const L=preload("res://world/land.gd")
const Chunk=preload("res://world/chunk.gd")
var g
# COST_QUICK=1 only tries out whether every step runs.
var quick:=OS.get_environment("COST_QUICK")!=""
var RS=RenderingServer
func _initialize():run.call_deferred()

func info(kind:int,what:int)->int:
	return RS.viewport_get_render_info(root.get_viewport_rid(),kind,what)

func spin(n:int)->float:
	if quick:n=1
	var from=Time.get_ticks_usec()
	for i in n:await process_frame
	return (Time.get_ticks_usec()-from)/1000./n

# The middle one of several short runs, so that a hiccup of the machine does not count.
func measure(label:String)->float:
	await spin(12)
	var all=[]
	for i in (1 if quick else 7):all.append(await spin(30))
	all.sort()
	print("COST %-22s %7.3f ms  best %7.3f | seen %6d in %3d | shadow %6d in %3d"%[label,all[all.size()/2],all[0],info(0,1),info(0,2),info(1,1),info(1,2)])
	return all[all.size()/2]

func wood()->Vector2:
	var r=RandomNumberGenerator.new()
	r.seed=5
	var best=Vector2.ZERO
	var most=-1.
	for k in 6000:
		var q=Vector2(r.randf_range(-4000.,4000.),r.randf_range(-4000.,4000.))
		var s=L.sample(q)
		if s[3]<.9 or s[4]>.1 or s[9]>.1 or absf(s[7])<40. or s[1]<100.:continue
		var v=0.
		for a in 8:v+=Chunk.thicket(q+Vector2(30.,0.).rotated(a*PI/4.))
		if v>most:
			most=v
			best=q
	return best

func everything()->Array:
	return root.find_children("*","GeometryInstance3D",true,false)

func without(label:String,mat):
	var hid=[]
	for x in everything():
		if x.visible and x.material_override==mat:
			x.visible=false
			hid.append(x)
	await measure(label)
	for x in hid:x.visible=true

func swap(label:String,mat,change:Callable):
	var other=mat.duplicate()
	other.shader=Shader.new()
	other.shader.code=change.call(mat.shader.code)
	for x in everything():
		if x.material_override==mat:x.material_override=other
	g.scene.mat=other if mat==g.scene.mat else g.scene.mat
	await spin(20)
	await measure(label)
	for x in everything():
		if x.material_override==other:x.material_override=mat
	if g.scene.mat==other:g.scene.mat=mat

func spot(label:String,p:Vector2):
	g.scene.update(p,200.)
	g.sim.reset(p,0.)
	g.aim=L.xyz(p)
	g.scene.finish()
	g.car.pose(p,0.,0.,0.,0.,0.,.01,true)
	g.camera.size=24.
	g.stand_off(0.,true)
	g.camera.position=g.aim+g.camera.basis.z*g.back
	g.jump_camera()
	print("== %s %s"%[label,p])
	await spin(30)
	await measure("all")
	if label!="wood":return
	g.hud.visible=false
	await measure("no hud")
	g.hud.visible=true
	g.light.shadow_enabled=false
	await spin(20)
	await measure("no shadows")
	g.light.shadow_enabled=true
	await spin(20)
	g.light.shadow_caster_mask=0
	g.set_process(false)
	await measure("empty shadow map")
	g.light.shadow_caster_mask=0xffffffff
	await measure("game stands still")
	g.set_process(true)
	for size in [1536,1024]:
		RS.directional_shadow_atlas_set_size(size,true)
		await measure("shadow map %d"%size)
	RS.directional_shadow_atlas_set_size(2048,true)
	for q in [1,0]:
		RS.directional_soft_shadow_filter_set_quality(q)
		await spin(20)
		await measure("shadow filter %d"%q)
	RS.directional_soft_shadow_filter_set_quality(2)
	await spin(20)
	await without("no trees",g.scene.mat)
	await without("no tree shadows",g.scene.shade)
	await without("no grass",g.scene.sward)
	await without("no ground",g.scene.coast)
	await swap("trees never cut out",g.scene.mat,func(code):return code.replace("discard;","{}"))
	await swap("trees unlit",g.scene.mat,func(code):return code.replace("ambient_light_disabled;","ambient_light_disabled, unshaded;"))
	await swap("trees plain",g.scene.mat,func(_code):return "shader_type spatial;render_mode unshaded,cull_disabled;void fragment(){ALBEDO=COLOR.rgb;}")
	await swap("grass unlit",g.scene.sward,func(code):return code.replace("ambient_light_disabled,","ambient_light_disabled, unshaded,"))
	for lines in [220.,150.]:
		g.pixel.material.set_shader_parameter("lines",lines)
		g.fit_resolution()
		await measure("%d rows"%int(lines))
	g.pixel.material.set_shader_parameter("lines",307.)
	g.fit_resolution()
	await measure("all again")

func run():
	root.size=Vector2i(896,414)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps=0
	g=load("res://coast.tscn").instantiate()
	root.add_child(g)
	for i in 10:await process_frame
	g.on_action("free")
	g.set_date(4.5)
	g.climate.forced=[0.,0.,0.,0.]
	g.climate.refresh()
	g.weather.reset(g.climate)
	g.set_physics_process(false)
	print("CHIP ",RS.get_video_adapter_name()," / ",RS.get_video_adapter_api_version()," / ",root.size)
	await spot("wood",wood())
	await spot("city",L.city_of(0,0).p)
	await spot("open",Vector2(0.,0.)+L.nearest_node(Vector2.ZERO).p*.5)
	quit()
