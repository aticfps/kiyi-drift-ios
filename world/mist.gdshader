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
// The car's lamps in the mist: where the nose is (UV), which way it points, how strongly the
// fog lamps burn and how much a high beam blinds.
uniform vec2 nose=vec2(.5);
uniform vec2 way=vec2(0.,-1.);
uniform float low_lamp=0.;
uniform float glare=0.;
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
	float thick=clamp(density*opacity+blind*wall,0.,.93);
	vec3 col=tint;
	if(low_lamp+glare>.01){
		vec2 rel=(UV-nose)*span;
		float ahead=dot(rel,way);
		float side=abs(dot(rel,vec2(-way.y,way.x)))/(max(ahead,0.)+1.2);
		// Fog lamps shine in under the mist; a high beam lights the mist itself.
		float cone=(1.-smoothstep(.5,1.35,side))*smoothstep(-.6,.6,ahead);
		thick*=1.-.5*low_lamp*cone*(1.-smoothstep(5.,15.,ahead));
		col+=vec3(.1,.07,.02)*low_lamp*cone*(1.-smoothstep(2.,9.,ahead));
		float white=(1.-smoothstep(.2,.7,side))*smoothstep(-.3,.8,ahead)*(1.-smoothstep(8.,22.,ahead))*glare;
		thick=min(.95,thick*(1.+.5*white));
		col=mix(col,vec3(.9,.87,.78),.45*white);
	}
	COLOR=vec4(col,thick);
}
