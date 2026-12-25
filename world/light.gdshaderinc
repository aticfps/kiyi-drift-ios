// Shared by objects.gdshader and drive/car.gdshader.
#include "res://world/beams.gdshaderinc"
varying vec3 pos;
uniform vec3 daylight=vec3(1.);
uniform vec4 flash=vec4(0.);
// Bare branches, autumn colour and spring green, each 0..1 (world/climate.gd).
uniform float winter=0.;
uniform float fall=0.;
uniform float spring=0.;
#include "res://world/snow.gdshaderinc"
#include "res://world/sight.gdshaderinc"
// Clouds and night take the sun's shadows away.
uniform float soft=0.;
// Light on level ground for this height of the sun, and what makes up for a low one.
uniform float level=.692;
uniform float gain=1.;
void light(){
	vec3 lighting=daylight;
	if(flash.w>0.)lighting+=vec3(1.45,.69,.22)*flash.w*(1.-smoothstep(.28,3.1,distance(pos,flash.xyz)));
	// No more than all of it, whatever a driver makes of a wall that is no dot wide.
	float ndl=clamp(dot(NORMAL,LIGHT),-1.,1.);
#ifdef PLANES
	// Light in three steps: planes instead of a slope that the palette breaks into grain.
	ndl=mix(ndl,floor(clamp(ndl,0.,1.)*3.+.5)/3.,.75);
#endif
	// Warm sun against a cooler sky fill: same total light, more separation in shade.
	vec3 sh=vec3(.33,.33,.39);
	vec3 sun=vec3(.875,.79,.665)*max(ndl,0.)*gain*mix(ATTENUATION,.62,soft);
	vec3 all=min((sh+sun)*lighting,lighting*1.8);
	// Lamps do not care where the sun's shadow falls.
	if(dark>.001)all+=beams(pos,(INV_VIEW_MATRIX*vec4(NORMAL,0.)).xyz,0.);
#ifndef ROOM
	all*=sight_light(pos.xz);
#endif
	DIFFUSE_LIGHT+=all;
}
