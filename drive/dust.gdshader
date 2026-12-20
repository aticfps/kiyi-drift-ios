shader_type spatial;
render_mode cull_disabled, unshaded, depth_draw_never;
uniform sampler2D tex : filter_linear_mipmap;
varying vec4 data;
void vertex(){
	data=COLOR;
	MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0]*length(MODEL_MATRIX[0].xyz),INV_VIEW_MATRIX[1]*length(MODEL_MATRIX[1].xyz),INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
}
void fragment(){
	float a=(data.b-.5)*5.;
	vec2 uv=mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*(UV-.5)+.5;
	vec3 puff=texture(tex,uv).rgb;
	vec3 sand=mix(vec3( .737,.48,.247),vec3(1.27,1.047,.766),puff.r+.055+data.r*.078-.13*(UV.y-.5));
	vec3 spray=mix(vec3(.71,.815,.76),vec3(1.09,1.085,1.01),puff.r);
	ALBEDO=mix(sand,spray,data.g);
	ALPHA=clamp((puff.g+.21*puff.b)*data.a*1.28,0.,1.);
}
