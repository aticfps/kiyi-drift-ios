shader_type spatial;
render_mode cull_disabled, specular_disabled, ambient_light_disabled;
void fragment(){
	ALBEDO=COLOR.rgb;
}
void light(){
	float ndl=dot(NORMAL,LIGHT);
	vec3 sh=vec3(.39,.335,.30);
	vec3 sun=vec3(.81,.78,.74)*max(ndl,0.)*ATTENUATION;
	DIFFUSE_LIGHT+=(sh+sun);
}
