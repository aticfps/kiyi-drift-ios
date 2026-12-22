// Shared by objects.gdshader and drive/car.gdshader.
#include "res://world/beams.gdshaderinc"
varying vec3 pos;
uniform vec3 daylight=vec3(1.);
uniform vec4 flash=vec4(0.);
uniform float winter=0.;
// Storm snow lying on top (world/weather.gd); moves the snow line down by fresh*75.
uniform float fresh=0.;
uniform float fall=0.;
void light(){
	vec3 lighting=daylight;
	if(flash.w>0.)lighting+=vec3(1.45,.69,.22)*flash.w*(1.-smoothstep(.28,3.1,distance(pos,flash.xyz)));
	float ndl=dot(NORMAL,LIGHT);
	// Warm sun against a cooler sky fill: same total light, more separation in shade.
	vec3 sh=vec3(.33,.33,.39);
	vec3 sun=vec3(.875,.79,.665)*max(ndl,0.)*ATTENUATION;
	DIFFUSE_LIGHT+=(sh+sun)*lighting;
	// Lamps do not care where the sun's shadow falls.
	if(dark>.001)DIFFUSE_LIGHT+=beams(pos,(INV_VIEW_MATRIX*vec4(NORMAL,0.)).xyz,0.);
}
