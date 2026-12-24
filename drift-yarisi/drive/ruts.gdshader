shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never;
uniform vec3 daylight=vec3(1.);
#include "res://world/beams.gdshaderinc"
varying vec3 at;
void vertex(){at=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
	float x=UV.x*2.-1.;
	float ridge=smoothstep(-.20,.68,x);
	float rim=(1.-smoothstep(.48,.97,abs(x)));
	float tread=.88+.12*sin(UV.y*35.);
	// COLOR.r 0: asfaltta kalan lastik.
	float soil=COLOR.r;
	ALBEDO=mix(vec3(.395,.235,.123),vec3(1.15,.98,.721),ridge);
	ALBEDO=mix(vec3(.055,.053,.058),ALBEDO,soil);
	ALBEDO*=daylight+(dark>.001?beams(at,vec3(0.,1.,0.),1.):vec3(0.));
	ALPHA=COLOR.a*rim*mix(.8*(.86+.14*sin(UV.x*22.)),(.19+.38*abs(ridge-.5))*tread,soil);
}
