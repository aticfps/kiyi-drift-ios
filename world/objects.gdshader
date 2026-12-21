shader_type spatial;
render_mode cull_disabled, specular_disabled, ambient_light_disabled;
#include "res://world/light.gdshaderinc"
// UV.x tags the surface (see world/batch.gd): 1 leaves, 2 needles, 3 rock, 4 grass,
// 5 building (snow on top), 6 window (lit at night).
// UV.y is a random value per object.
varying vec3 up_normal;
void vertex(){
	pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	up_normal=normalize((MODEL_MATRIX*vec4(NORMAL,0.)).xyz);
}
// Camera target; tall city buildings in front of it dissolve so the car stays visible.
uniform vec3 focus=vec3(0.,-999.,0.);
void fragment(){
	vec3 c=COLOR.rgb;
	float kind=UV.x;
	if(kind>4.5){
		vec3 ahead=-INV_VIEW_MATRIX[2].xyz;
		if(pos.y>focus.y+2. && ahead.y<-.01){
			vec3 q=pos+ahead*((focus.y+1.-pos.y)/ahead.y);
			float gone=smoothstep(8.,4.5,length(q.xz-focus.xz));
			float n=fract(52.98*fract(dot(FRAGCOORD.xy,vec2(.06711,.00584))));
			if(n<gone*.8)discard;
		}
		float line=smoothstep(264.,322.,UV2.x+winter*117.+fresh*75.);
		if(kind<5.5){
			c=mix(c,vec3(.86,.91,.98)*(.9+.1*up_normal.y),line*smoothstep(.5,.8,up_normal.y));
		}else{
			// Windows: some light up after dark.
			float dark=1.-smoothstep(.3,.75,daylight.g);
			float on=step(.45,UV.y)*dark;
			c=mix(c,vec3(1.,.8,.48)*1.4,on);
			EMISSION=vec3(1.,.78,.45)*on*.55;
		}
	}else if(kind>.5){
		float lum=dot(c,vec3(.3,.59,.11));
		// Same snow line as the ground in world/coast.gdshader, with a ragged edge.
		float line=smoothstep(264.,322.,UV2.x+winter*117.+fresh*75.+7.*sin(pos.x*.37+pos.z*.29)+4.*sin(pos.x*1.3-pos.z*.9));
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
			float moss=smoothstep(.45,.9,up_normal.y)*(1.-line);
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
