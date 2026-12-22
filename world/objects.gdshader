shader_type spatial;
render_mode cull_disabled, specular_disabled, ambient_light_disabled;
#include "res://world/light.gdshaderinc"
#include "res://world/peek.gdshaderinc"
// UV.x tags the surface (see world/flora.gd): 1 leaves, 2 needles, 3 rock, 4 grass, 5 street
// objects, 6 lawns, weeds and hedges.
// UV.y is a random value per object.
varying vec3 up_normal;
varying float pack;
uniform vec2 breeze=vec2(0.);
// How far in front of a walker's chest things start to open up. Less for what survivors build.
uniform float open_from=.9;
// Ground that was dug over or roofed, one texel to a cell of 2 m: no grass there.
// cleared_at: where the texture begins in cells, how many it is wide, 0 while there is none.
uniform sampler2D cleared : filter_nearest, repeat_disable;
uniform vec3 cleared_at=vec3(0.);
#include "res://world/scorch.gdshaderinc"
void vertex(){
	// Leaves and grass only. Trunks, buildings and collision shapes stay fixed.
	if(UV.x==1. || UV.x==2. || UV.x==4.){
		float phase=VERTEX.x*.48+VERTEX.z*.32-breeze.x*2.2;
		float sway=.75+.36*sin(phase)+.22*sin(phase*1.81);
		VERTEX.x+=breeze.y*sway*(UV.x==1.?.147:.067);
	}
	// Plants drawn many at a time carry the cold of their place themselves.
	pack=snow_at(UV2.x<0.?INSTANCE_CUSTOM.x:UV2.x);
	pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	up_normal=normalize((MODEL_MATRIX*vec4(NORMAL,0.)).xyz);
}
void fragment(){
	if(!IN_SHADOW_PASS && opened(pos,FRAGCOORD.xy,UV.x==1.||UV.x==2.?-1.7:open_from))discard;
	if(!IN_SHADOW_PASS && open_from>.5 && UV.x!=4. && close_by(pos,FRAGCOORD.xy))discard;
	vec3 c=COLOR.rgb;
	float kind=UV.x;
	if(cleared_at.z>0. && kind>3.5 && kind<4.5){
		vec2 cell=(floor(pos.xz*.5)-cleared_at.xy+.5)/cleared_at.z;
		if(all(greaterThan(cell,vec2(0.))) && all(lessThan(cell,vec2(1.))) && texture(cleared,cell).r>.5)discard;
	}
	vec2 scorched=burnt_at(pos.xz);
	if(scorched.x>.05){
		float bit=fract(sin(dot(floor(pos*4.1),vec3(12.99,78.23,37.71)))*43758.55);
		// Grass is gone, of crowns a few brown rags are left, wood is black.
		if(kind>3.5 && kind<4.5 && scorched.x>.3+.3*bit)discard;
		if(kind>.5 && kind<2.5){
			if(bit<scorched.x*1.5-.35)discard;
			c=mix(c,vec3(.27,.17,.1),smoothstep(.1,.5,scorched.x));
		}else c=mix(c,vec3(.085,.078,.075)+.05*bit,smoothstep(.15,.55,scorched.x)*(kind>2.5&&kind<3.5?.55:.88));
	}
	if(kind>.5){
		float lum=dot(c,vec3(.3,.59,.11));
		// The same snow as on the ground around it, with a ragged edge.
		float line=snow_cover(pack,.13*sin(pos.x*.37+pos.z*.29)+.1*sin(pos.x*1.3-pos.z*.9));
		if(kind<1.5){
			vec3 autumn=mix(vec3(.86,.46,.13),vec3(.72,.2,.11),UV.y);
			autumn=mix(autumn,vec3(.88,.7,.2),step(.78,UV.y));
			c=mix(c,vec3(.56,.72,.31)*lum*2.3,spring*.6);
			c=mix(c,autumn*lum*2.3,fall);
			// In winter the crown becomes a grey-brown mesh of bare twigs.
			c=mix(c,vec3(.4,.35,.31)*(.75+.5*UV.y),winter);
			float h=fract(sin(dot(floor(pos*3.3),vec3(12.99,78.23,37.71)))*43758.55);
			if(h<winter*.5)discard;
		}else if((kind>3.5 && kind<4.5) || kind>5.5){
			c=mix(c,vec3(.5,.72,.3)*lum*1.9,spring*.5);
			c=mix(c,vec3(.74,.55,.3)*lum*1.7,max(fall*.6,winter*.8));
		}else if(kind>2.5 && kind<3.5){
			// Moss on the tops of shaded rocks away from the coast.
			float moss=smoothstep(.45,.9,up_normal.y)*(1.-line);
			c=mix(c,vec3(.36,.42,.26)*(lum*2.4),moss*.3*(1.-smoothstep(310.,360.,UV2.x)));
		}
		if(kind>4.5 && kind<5.5 && UV.y>.45){
			vec3 cell=floor(pos*9.);
			float chip=fract(sin(dot(cell,vec3(12.99,78.23,37.71)))*43758.55);
			float bloom=sin(pos.x*3.7+pos.z*2.4)+sin(pos.z*6.5+pos.y*2.1)+chip;
			float rust=smoothstep(1.32,1.94,bloom)*smoothstep(.5,.92,UV.y);
			c=mix(c,vec3(lum)*vec3(.70,.66,.56),UV.y*.64);
			c=mix(c,vec3(.44,.23,.12)*(.61+.52*chip),rust*.84);
		}
		float facing=up_normal.y+.18*sin(pos.x*3.1+pos.z*2.3);
		float cover=line*smoothstep(.18,.5,facing);
		// Needles hold snow in clumps; the drooping tips stay green.
		if(kind>1.5 && kind<2.5)cover=line*smoothstep(.42,.72,facing+.28*sin(pos.x*5.3+pos.y*7.1)*sin(pos.z*4.7-pos.y*3.3));
		if(kind>3.5 && kind<4.5)cover=line*.85;
		c=mix(c,vec3(.86,.91,.98)*(.9+.1*up_normal.y),cover);
	}
	ALBEDO=c;
}
