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
	return RS.viewport_get_render_info((g.coarse if g.coarse.on else root).get_viewport_rid(),kind,what)

func spin(n:int)->float:
	if quick:n=1
	var from=Time.get_ticks_usec()
	for i in n:
		# Physics stands still here, and that is what has the instruments drawn anew.
		if g!=null and g.hud.visible:g.hud.refresh()
		await process_frame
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

# Something laid over the view: `kind` of thing, a hundred times, drawn anew every frame or once.
class Probe extends Control:
	var kind:=""
	var fresh:=true
	var box:=StyleBoxFlat.new()
	var shower:=PackedVector2Array()
	func _process(_d):
		if fresh:queue_redraw()
	func _draw():
		box.set_corner_radius_all(12)
		if shower.is_empty():
			for i in 104:shower.append_array([Vector2(i*83%896,i*47%414),Vector2(i*83%896+4,i*47%414+14)])
		var f=ThemeDB.fallback_font
		for i in 100:
			var p=Vector2(20+(i%20)*42,60+(i/20)*60)
			match kind:
				"box":draw_style_box(box,Rect2(p,Vector2(36,30)))
				"circle":draw_circle(p,9.,Color.WHITE,true,-1,true)
				"line":draw_polyline(PackedVector2Array([p,p+Vector2(9,4),p+Vector2(3,12)]),Color.WHITE,3.,true)
				"rect":draw_rect(Rect2(p,Vector2(30,20)),Color.WHITE)
				"word":draw_string(f,p,"Kıyı",HORIZONTAL_ALIGNMENT_LEFT,-1,12)
				"rain":
					if i%50==0:draw_multiline(shower,Color(1.,1.,1.,.2),1.4)

func probe(kind:String,fresh:bool):
	var c=Probe.new()
	c.kind=kind
	c.fresh=fresh
	g.hud.get_parent().add_child(c)
	await measure("100 %s %s"%[kind,"anew" if fresh else "once"])
	c.free()

# The instruments: what drawing them anew costs, and what having them on the screen costs.
func instruments():
	print("== instruments ",root.size)
	for i in 3:
		g.hud.visible=true
		g.hud.pen.direct=true
		await measure("hud, every shape drawn")
		g.hud.pen.direct=false
		await measure("hud from the sheet")
		g.hud.visible=false
		await measure("no hud")
	print("SHEET shapes ",g.hud.pen.known.size()," restarts ",g.hud.pen.restarts)
	# What the wheels throw up on dry earth.
	for k in 90:g.dust.puff(g.aim+Vector3(k%10-5.,.3,k/10-4.),Vector3.ZERO,600.,.5,.8,0.)
	await measure("90 puffs of dust")
	g.dust.clear()
	g.pixel.hide()
	await measure("no pixel layer")
	g.pixel.show()
	await measure("no hud")

# The wood without the instruments, at `fine` times the dots of the game: the more of them,
# the more the colouring of each counts against the triangles.
func forest(fine:float):
	print("== forest, dots x",fine)
	g.hud.visible=false
	g.fit_resolution()
	g.coarse.size=Vector2i(Vector2(g.coarse.size)*fine)
	g.pixel.material.set_shader_parameter("grid",Vector2(g.coarse.size))
	g.coarse.sheet.material.set_shader_parameter("grid",Vector2(g.coarse.size))
	for i in 2:
		await measure("all")
		g.light.shadow_enabled=false
		await measure("no shadows")
		g.light.shadow_enabled=true
		RS.directional_shadow_atlas_set_size(1024,true)
		await measure("shadow map 1024")
		RS.directional_shadow_atlas_set_size(2048,true)
		RS.directional_soft_shadow_filter_set_quality(0)
		await measure("shadow filter 0")
		RS.directional_soft_shadow_filter_set_quality(2)
		await without("no trees",g.scene.mat)
		await without("no tree shadows",g.scene.shade)
		await without("no grass",g.scene.sward)
		await without("no ground",g.scene.coast)
	await swap("trees never cut out",g.scene.mat,func(code):return code.replace("discard;","{}"))
	await swap("trees plain",g.scene.mat,func(_code):return "shader_type spatial;render_mode unshaded,cull_disabled;void fragment(){ALBEDO=COLOR.rgb;}")
	await swap("grass plain",g.scene.sward,func(code):return code.replace("ambient_light_disabled,","ambient_light_disabled, unshaded,"))
	await measure("all")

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
	print("CHIP ",RS.get_video_adapter_name()," / ",RS.get_video_adapter_api_version()," / ",DisplayServer.screen_get_size())
	await spot("wood",wood())
	await instruments()
	g.set_process(false)
	await measure("nothing sent to materials")
	g.set_process(true)
	await forest(1.)
	# The lamps, which half of the day once had worked out for nothing, and a night.
	g.set_process(false)
	for m in g.lit():m.set_shader_parameter("dark",.02)
	await measure("lamps nobody sees")
	g.lights.by_day.clear()
	g.set_process(true)
	await measure("no lamps")
	g.set_date(4.)
	g.lights.state=g.lights.HIGH_BEAM
	await spin(20)
	await measure("night, high beam")
	g.set_date(4.5)
	root.size=Vector2i(1792,828)
	g.fit_resolution()
	await measure("large window, no hud")
	g.pixel.hide()
	await measure("large, no pixel layer")
	g.pixel.show()
	g.hud.visible=true
	await measure("large window, hud")
	root.size=Vector2i(896,414)
	g.fit_resolution()
	await spot("city",L.city_of(0,0).p)
	await spot("open",L.nearest_node(Vector2.ZERO).p*.5)
	quit()
