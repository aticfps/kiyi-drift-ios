shader_type canvas_item;
render_mode unshaded,blend_disabled;
// Empties the sheet of drive/pen.gd: white that cannot be seen, so that edges stay white.
void fragment(){
	COLOR=vec4(1.,1.,1.,0.);
}
