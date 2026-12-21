shader_type spatial;
render_mode cull_disabled, specular_disabled, ambient_light_disabled;
#include "res://world/light.gdshaderinc"
// UV.x tags the surface (see world/batch.gd): 1 leaves, 2 needles, 3 rock, 4 grass.
// UV.y is a random value per object.
varying vec3 up_normal;
void vertex(){
	pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	up_normal=normalize((MODEL_MATRIX*vec4(NORMAL,0.)).xyz);
}
void fragment(){
	vec3 c=COLOR.rgb;
	float kind=UV.x;
	if(kind>.5){
		float lum=dot(c,vec3(.3,.59,.11));
		// Same snow line as the ground in world/coast.gdshader, with a ragged edge.
		float line=smoothstep(264.,322.,pos.z+9.*sin(pos.x*.07)+winter*117.+smoothstep(-150.,-215.,pos.x)*max(0.,pos.y-20.)*3.2+fresh*75.+7.*sin(pos.x*.37+pos.z*.29)+4.*sin(pos.x*1.3-pos.z*.9));
		if(kind<1.5){
			vec3 autumn=mix(vec3(.86,.46,.13),vec3(.72,.2,.11),UV.y);
			autumn=mix(autumn,vec3(.88,.7,.2),step(.78,UV.y));
			c=mix(c,autumn*lum*2.3,fall);
			// In winter the crown becomes a grey-brown mesh of bare twigs.
			c=mix(c,vec3(.4,.35,.31)*(.75+.5*UV.y),winter);
			float h=fract(sin(dot(floor(pos*3.3),vec3(12.99,78.23,37.71)))*43758.55);
			if(h<winter*.5)discard;
		}else if(kind>3.5){
			c=mix(c,vec3(.74,.55,.3)*lum*1.7,fall*.6);
		}else if(kind>2.5){
			// Moss on the tops of shaded rocks away from the coast.
			float moss=smoothstep(.45,.9,up_normal.y)*smoothstep(125.,150.,pos.z)*(1.-line);
			c=mix(c,vec3(.36,.42,.26)*(lum*2.4),moss*.3);
		}
		float facing=up_normal.y+.18*sin(pos.x*3.1+pos.z*2.3);
		float cover=line*smoothstep(.18,.5,facing);
		// Needles hold snow in clumps; the drooping tips stay green.
		if(kind>1.5 && kind<2.5)cover=line*smoothstep(.42,.72,facing+.28*sin(pos.x*5.3+pos.y*7.1)*sin(pos.z*4.7-pos.y*3.3));
		if(kind>3.5)cover=line*.85;
		c=mix(c,vec3(.86,.91,.98)*(.9+.1*up_normal.y),cover);
	}
	ALBEDO=c;
}
