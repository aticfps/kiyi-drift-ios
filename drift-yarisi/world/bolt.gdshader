shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// A channel of lightning (world/bolt.gd): white hot inside, blue around it.
uniform float power=0.;
varying float strong;
void vertex(){strong=COLOR.a;}
void fragment(){
	float x=abs(UV.x*2.-1.);
	float core=1.-smoothstep(.1,.24,x);
	float halo=(1.-x)*(1.-x);
	ALBEDO=(vec3(1.,1.,1.)*core*1.6+vec3(.42,.5,1.)*halo*.5)*strong*power;
}
