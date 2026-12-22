extends SceneTree
# Draws art/builds.png, a small picture of every piece that can be built, from the game's own
# models. Needs a screen:
# godot --rendering-driver opengl3 --path . --script res://tests/icons.gd
const Builds=preload("res://life/builds.gd")
const SIDE:=128
const COLS:=6
func _init():go()
func go():
	var g=load("res://coast.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.life.file=""
	g.on_action("life")
	g.set_physics_process(false)
	g.set_process(false)
	var b=g.life.builds
	var view=SubViewport.new()
	view.size=Vector2i(SIDE,SIDE)
	view.own_world_3d=true
	view.transparent_bg=true
	view.msaa_3d=Viewport.MSAA_4X
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var eye=Camera3D.new()
	eye.projection=Camera3D.PROJECTION_ORTHOGONAL
	view.add_child(eye)
	eye.basis=Basis.from_euler(Vector3(-.62,.62,0))
	for l in [[Vector3(-.9,-.5,0),1.5,Color("fff0d8")],[Vector3(-.4,2.2,0),.55,Color("a9c4e6")]]:
		var sun=DirectionalLight3D.new()
		sun.rotation=l[0]
		sun.light_energy=l[1]
		sun.light_color=l[2]
		view.add_child(sun)
	var around=WorldEnvironment.new()
	around.environment=Environment.new()
	around.environment.background_mode=Environment.BG_COLOR
	around.environment.background_color=Color(0,0,0,0)
	around.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	around.environment.ambient_light_color=Color.WHITE
	around.environment.ambient_light_energy=.35
	view.add_child(around)
	var mat=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.vertex_color_is_srgb=true
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.roughness=1.
	var body=MeshInstance3D.new()
	body.material_override=mat
	view.add_child(body)
	var all=Builds.KIND.keys()
	var sheet=Image.create_empty(COLS*SIDE,ceili(all.size()/float(COLS))*SIDE,false,Image.FORMAT_RGBA8)
	for i in all.size():
		b.placing=all[i]
		b.turned=0
		b.spot=Vector3i(0,0,Builds.ALONG if Builds.on_edge(all[i]) else (Builds.ROOF if all[i] in ["roof","tower"] else Builds.STAND))
		b.show_ghost()
		body.mesh=b.ghost.mesh
		var box=Transform3D(eye.basis.inverse(),Vector3.ZERO)*body.mesh.get_aabb()
		eye.size=maxf(box.size.x,box.size.y)*1.06
		eye.position=eye.basis*(box.get_center()+Vector3(0,0,30))
		for k in 4:await process_frame
		var pic=view.get_texture().get_image()
		pic.convert(Image.FORMAT_RGBA8)
		sheet.blit_rect(pic,Rect2i(0,0,SIDE,SIDE),Vector2i(i%COLS,i/COLS)*SIDE)
	sheet.save_png("res://art/builds.png")
	quit()
