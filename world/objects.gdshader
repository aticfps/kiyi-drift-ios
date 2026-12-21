shader_type spatial;
render_mode cull_disabled, specular_disabled, ambient_light_disabled;
varying vec3 pos;
void vertex(){
	pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	ALBEDO=COLOR.rgb;
}
uniform vec3 daylight=vec3(1.);
uniform vec3 lamp=vec3(0.);
uniform vec2 heading=vec2(0.,-1.);
uniform float winter=0.;
uniform float fall=0.;
void light(){
	vec2 rel=pos.xz-lamp.xz;
	float ahead=dot(heading,rel);
	float width=abs(dot(vec2(-heading.y,heading.x),rel));
	float beam=(1.-smoothstep(7.,20.,ahead))*smoothstep(.2,2.,ahead)*(1.-smoothstep(.95+.18*ahead,2.+.38*ahead,width));
	vec3 lighting=daylight+vec3(1.,.87,.62)*(beam+.23*(1.-smoothstep(1.,6.,length(rel))))*(1.-daylight.r);
	float ndl=dot(NORMAL,LIGHT);
	vec3 sh=vec3(.39,.335,.30);
	vec3 sun=vec3(.81,.78,.74)*max(ndl,0.)*ATTENUATION;
	DIFFUSE_LIGHT+=(sh+sun)*lighting;
}
