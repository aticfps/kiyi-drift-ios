extends SubViewport
# The land, drawn and turned into the coarse picture at the very size of that picture, some
# 664 by 307 dots; the screen then gets each dot as a square (drive/dots.gdshader). Before, the
# small picture was first blown up to the whole screen, copied, and the filter then worked for
# each of the screen's 2.7 million points, sixty times a second: heat for nothing.
var game
var sheet:=TextureRect.new()
# Not while something else covers the whole view.
var wanted:=true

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
	# The screen itself draws none of it.
	game.get_viewport().disable_3d=true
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

func use(dots:Vector2):
	if size!=Vector2i(dots):size=Vector2i(dots)
	sheet.material.set_shader_parameter("grid",dots)
	sheet.show()
	show_land(wanted)

func show_land(yes:bool):
	wanted=yes
	render_target_update_mode=SubViewport.UPDATE_ALWAYS if wanted and not hidden else SubViewport.UPDATE_DISABLED

# A page that lies over all of it: the last picture is kept, so it comes back without a gap.
var hidden:=false
func hide_land(yes:bool):
	if yes==hidden:return
	hidden=yes
	show_land(wanted)
