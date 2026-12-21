shader_type spatial;
render_mode cull_disabled, specular_disabled, ambient_light_disabled;
#include "res://world/light.gdshaderinc"
// Wall damage from up to ten hits. Each triangle moves rigidly by the pull of
// the hits near its centre (CUSTOM0.xyz). Wall panels hit hard enough collapse
// to a point and leave a hole, as settlement.gd used to do on the CPU.
const int MAX_MARKS=10;
uniform vec4 mark_at[MAX_MARKS];
uniform vec4 mark_dir[MAX_MARKS];
uniform int marks=0;
varying vec3 paint;
void vertex(){
	vec3 centre=CUSTOM0.xyz;
	vec3 offset=vec3(0.);
	float amount=0.;
	for(int k=0;k<MAX_MARKS;k++){
		if(k>=marks)break;
		float w=mark_at[k].w*(1.-smoothstep(.32,2.62,distance(centre,mark_at[k].xyz)));
		amount+=w;
		offset+=mark_dir[k].xyz*w;
	}
	if(amount>.56 && centre.y>.45 && centre.y<2.7){
		VERTEX=centre;
	}else{
		float l=length(offset);
		if(l>.74)offset*=.74/l;
		VERTEX+=offset-vec3(0.,min(.28,amount*.35),0.);
	}
	paint=mix(COLOR.rgb,vec3(.19608,.13725,.11765),min(amount,.85));
	float snow=smoothstep(264.,322.,UV2.x+winter*117.+fresh*75.);
	paint=mix(paint,vec3(.86,.91,.98),snow*smoothstep(.34,.66,NORMAL.y));
	pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	ALBEDO=paint;
}
