extends SubViewport
# The land, drawn and turned into the coarse picture at the very size of that picture, some
# 664 by 307 dots; the screen then gets each dot as a square (drive/dots.gdshader). Before, the
# small picture was first blown up to the whole screen, copied, and the filter then worked for
# each of the screen's 2.7 million points, sixty times a second: heat for nothing.
var game
var sheet:=TextureRect.new()
# Not while something else covers the whole view.
var wanted:=true
var on:=false

func setup(to):
	game=to
	msaa_3d=Viewport.MSAA_DISABLED
	msaa_2d=Viewport.MSAA_DISABLED
	positional_shadow_atlas_size=0
	gui_disable_input=true
	handle_input_locally=false
	render_target_clear_mode=SubViewport.CLEAR_MODE_ALWAYS
	render_target_update_mode=SubViewport.UPDATE_DISABLED
	game.add_child(self)
	# The same eye for both: nothing has to be told twice.
	RenderingServer.viewport_attach_camera(get_viewport_rid(),game.camera.get_camera_rid())
	sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sheet.mouse_filter=Control.MOUSE_FILTER_IGNORE
	sheet.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	sheet.stretch_mode=TextureRect.STRETCH_SCALE
	sheet.texture=get_texture()
	sheet.material=ShaderMaterial.new()
	sheet.material.shader=preload("res://drive/dots.gdshader")
	sheet.hide()

# Which of the two draws the land: this one, or the screen itself in all its points.
func use(yes:bool,dots:Vector2):
	on=yes
	if yes:
		if size!=Vector2i(dots):size=Vector2i(dots)
		sheet.material.set_shader_parameter("grid",dots)
	sheet.visible=yes
	show_land(wanted)

func show_land(yes:bool):
	wanted=yes
	game.get_viewport().disable_3d=on or not yes
	render_target_update_mode=SubViewport.UPDATE_ALWAYS if on and yes else SubViewport.UPDATE_DISABLED
