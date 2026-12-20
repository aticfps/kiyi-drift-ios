shader_type spatial;
render_mode cull_disabled, unshaded, depth_draw_never;
void fragment(){
	vec2 p=UV*2.-1.;
	ALBEDO=vec3(.34,.185,.08);
	ALPHA=COLOR.a*pow(max(0.,1.-dot(p,p)),2.);
}
