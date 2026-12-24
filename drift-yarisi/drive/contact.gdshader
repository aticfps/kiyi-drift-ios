shader_type spatial;
render_mode cull_disabled, unshaded, depth_draw_never;
void fragment(){
	vec2 p=abs(UV*2.-1.);
	ALBEDO=vec3(.205,.102,.049);
	ALPHA=.68*(1.-smoothstep(.43,1.,length(pow(p,vec2(1.7)))));
}
