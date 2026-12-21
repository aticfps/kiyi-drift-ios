shader_type spatial;
render_mode cull_disabled, specular_disabled, ambient_light_disabled;
#include "res://world/light.gdshaderinc"
// Crash dents are applied here so a hit only updates a few uniforms.
// CUSTOM0..2 hold the rest positions of the triangle's three corners, CUSTOM0.w its scorch factor.
const int MAX_DENTS=20;
uniform vec4 dent_at[MAX_DENTS];
uniform vec4 dent_dir[MAX_DENTS];
uniform int dents=0;
varying vec3 paint;

vec4 dent(vec3 p){
	vec3 shift=vec3(0.);
	float stain=0.;
	for(int k=0;k<MAX_DENTS;k++){
		if(k>=dents)break;
		vec3 delta=p-dent_at[k].xyz;
		delta.y*=1.34;
		float energy=dent_at[k].w;
		float radius=.75+.92*sqrt(energy);
		float len=length(delta);
		if(len>radius)continue;
		float w=energy*(1.-smoothstep(.12,radius,len));
		float fold=sin(dot(delta,dent_dir[k].xyz)*10.+delta.x*3.);
		shift+=dent_dir[k].xyz*w*(.56+.07*fold);
		shift.y+=w*(.11+.19*fold)*smoothstep(.46,1.,p.y);
		stain+=w*(.7+.26*fold);
	}
	float l=length(shift);
	if(l>.71)shift*=.71/l;
	return vec4(p+shift,stain);
}

void vertex(){
	paint=COLOR.rgb;
	if(dents>0){
		vec4 a=dent(CUSTOM0.xyz);
		vec4 b=dent(CUSTOM1.xyz);
		vec4 c=dent(CUSTOM2.xyz);
		VERTEX=dent(VERTEX).xyz;
		NORMAL=normalize(cross(b.xyz-a.xyz,c.xyz-a.xyz));
		float burn=max(a.w,max(b.w,c.w));
		paint=mix(COLOR.rgb,vec3(.18824,.17255,.16863),smoothstep(.08,.75,burn)*CUSTOM0.w);
	}
	pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	ALBEDO=paint;
}
