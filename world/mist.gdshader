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
	COLOR=vec4(tint,min(.88,density*opacity));
}
