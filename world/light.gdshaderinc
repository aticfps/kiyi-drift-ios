// Shared by objects.gdshader and drive/car.gdshader.
varying vec3 pos;
uniform vec3 daylight=vec3(1.);
uniform vec3 lamp=vec3(0.);
uniform vec2 heading=vec2(0.,-1.);
uniform vec2 street=vec2(1.);
uniform vec4 flash=vec4(0.);
uniform float winter=0.;
// Storm snow lying on top (world/weather.gd); moves the snow line down by fresh*75.
uniform float fresh=0.;
uniform float fall=0.;
void light(){
	vec2 rel=pos.xz-lamp.xz;
	float ahead=dot(heading,rel);
	float width=abs(dot(vec2(-heading.y,heading.x),rel));
	float beam=(1.-smoothstep(7.,20.,ahead))*smoothstep(.2,2.,ahead)*(1.-smoothstep(.95+.18*ahead,2.+.38*ahead,width));
	vec3 lighting=daylight+vec3(1.,.87,.62)*(beam+.23*(1.-smoothstep(1.,6.,length(rel))))*(1.-daylight.r);
	if(flash.w>0.)lighting+=vec3(1.45,.69,.22)*flash.w*(1.-smoothstep(.28,3.1,distance(pos,flash.xyz)));
	if(abs(pos.z-159.)<14. && daylight.r<.9){
		vec2 lamp_a=pos.xz-vec2(-35.5,154.);
		vec2 lamp_b=pos.xz-vec2(-25.7,164.);
		lighting+=vec3(1.07,.64,.22)*(1.-daylight.r)*(1.-smoothstep(.7,6.1,min(length(lamp_a)+10.*(1.-street.x),length(lamp_b)+10.*(1.-street.y))));
	}
	float ndl=dot(NORMAL,LIGHT);
	// Warm sun against a cooler sky fill: same total light, more separation in shade.
	vec3 sh=vec3(.33,.33,.39);
	vec3 sun=vec3(.875,.79,.665)*max(ndl,0.)*ATTENUATION;
	DIFFUSE_LIGHT+=(sh+sun)*lighting;
}
