shader_type spatial;
render_mode cull_disabled, unshaded, depth_draw_never;
// The shade a puff throws on the ground.
#include "res://drive/puff.gdshaderinc"
varying float dim;
void vertex(){
	vec3 p;
	vec3 from;
	float size;
	float age;
	float power;
	bool there=puff_at(MODEL_MATRIX,p,from,size,age,power);
	// It fades out on spray and powder.
	dim=.081*power*max(0.,1.-2.*MODEL_MATRIX[3].z);
	if(!there || dim<=.002)MODELVIEW_MATRIX=mat4(vec4(0.),vec4(0.),vec4(0.),vec4(0.,0.,0.,1.));
	else{
		vec3 low=mix(from,p,.36)+vec3(-.25,0.,.75)*(.45+age);
		low.y=from.y-.08;
		MODELVIEW_MATRIX=VIEW_MATRIX*mat4(vec4(size*1.31,0.,0.,0.),vec4(0.,0.,size*1.48,0.),vec4(0.,1.,0.,0.),vec4(low,1.));
	}
}
void fragment(){
	vec2 p=UV*2.-1.;
	ALBEDO=vec3(.34,.185,.08);
	ALPHA=dim*pow(max(0.,1.-dot(p,p)),2.);
}
