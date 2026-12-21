shader_type spatial;
render_mode cull_disabled, specular_disabled, ambient_light_disabled;
#include "res://world/light.gdshaderinc"
void vertex(){
	pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	ALBEDO=COLOR.rgb;
}
