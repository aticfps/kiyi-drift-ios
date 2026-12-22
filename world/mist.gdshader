shader_type canvas_item;
render_mode unshaded;
// World-anchored wisps with a clear window around the driver. The orthographic
// projection makes ordinary depth fog nearly uniform across the road.
uniform sampler2D grains : repeat_enable, filter_linear_mipmap;
uniform vec2 anchor;
uniform vec2 span;
uniform vec3 tint;
uniform float density;
uniform float drift;
// A severe storm: the clear window around the driver closes.
uniform float blind=0.;
void fragment(){
	vec2 screen=UV-.5;
	vec2 p=anchor+screen*span;
	vec2 flow=vec2(drift*.061,drift*.009);
	float w=texture(grains,p*vec2(.012,.031)-flow).g;
	float v=texture(grains,p*vec2(.026,.067)-flow*1.43).r;
	float veil=smoothstep(.25,.74,w*.74+v*.26);
	float far_side=1.-smoothstep(.04,.69,UV.y);
	float fringe=smoothstep(.15,.58,length(screen*vec2(1.16,1.)));
	float opacity=.06+.33*far_side+.25*fringe+veil*(.15+.24*fringe);
	float shut=smoothstep(.05,.42,length(screen*vec2(1.3,1.)));
	float wall=.16+.5*shut+(.12+.3*shut)*(veil-.3);
	COLOR=vec4(tint,clamp(density*opacity+blind*wall,0.,.93));
}
