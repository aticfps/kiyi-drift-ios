shader_type spatial;
render_mode cull_disabled, specular_disabled, ambient_light_disabled;
#include "res://world/light.gdshaderinc"
#include "res://world/peek.gdshaderinc"
// UV.x tags the surface (see world/flora.gd): 1 leaves, 2 needles, 3 rock, 4 grass, 5 street
// objects, 6 lawns, weeds and hedges.
// UV.y is a random value per object.
varying vec3 up_normal;
varying float pack;
// Snow held by leaves and needles, cm.
varying float load_;
// Where the point is when no wind blows: what is drawn on leaves moves with them.
varying vec3 rest;
uniform vec2 breeze=vec2(0.);
// How far in front of a walker's chest things start to open up. Less for what survivors build.
uniform float open_from=.9;
// Ground that was dug over or roofed, one texel to a cell of 2 m: no grass there.
// cleared_at: where the texture begins in cells, how many it is wide, 0 while there is none.
uniform sampler2D cleared : filter_nearest, repeat_disable;
uniform vec3 cleared_at=vec3(0.);
#include "res://world/scorch.gdshaderinc"
void vertex(){
	rest=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	// Leaves and grass only. Trunks, buildings and collision shapes stay fixed.
	if(UV.x==1. || UV.x==2. || UV.x==4. || UV.x==7.){
		float phase=VERTEX.x*.48+VERTEX.z*.32-breeze.x*2.2;
		float sway=.75+.36*sin(phase)+.22*sin(phase*1.81);
		VERTEX.x+=breeze.y*sway*(UV.x==1.||UV.x==7.?.147:.067);
	}
	// Plants drawn many at a time carry the cold of their place themselves.
	float cold=UV2.x<0.?INSTANCE_CUSTOM.x:UV2.x;
	pack=snow_at(cold);
	load_=crown_at(cold);
	// They stand in the snow, not on it.
	if(UV2.x<0. && pack>1.)VERTEX.y-=min(pack*.009,.42)/max(length(MODEL_MATRIX[1].xyz),.01);
	pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	up_normal=normalize((MODEL_MATRIX*vec4(NORMAL,0.)).xyz);
}
void fragment(){
	// As in house.gdshader: what is seen from its edge does not glitter.
	if(!IN_SHADOW_PASS && abs(NORMAL.z)<.004)discard;
	if(!IN_SHADOW_PASS && opened(pos,FRAGCOORD.xy,UV.x==1.||UV.x==2.||UV.x==7.?-1.7:open_from))discard;
	if(!IN_SHADOW_PASS && open_from>.5 && UV.x!=4. && close_by(pos,FRAGCOORD.xy))discard;
	vec3 c=clamp(COLOR.rgb,0.,1.);
	float kind=UV.x;
	// Trees that blossom are trees with leaves in every other respect.
	bool blossoms=kind>6.5;
	if(blossoms)kind=1.;
	if(UV2.y>.5){
		float along=UV2.y-1.;
		float across=COLOR.a;
		float shade=fract(UV.y*31.+floor(COLOR.g*97.)*.37);
		if(kind>1.5){
			// Needles: a rib with fine teeth.
			float row=along*6.5-across*1.3;
			float tooth=abs(fract(row)*2.-1.);
			if(across>min(along/.47,(1.-along)/.53)*(.3+.76*tooth))discard;
			c*=(.76+.26*tooth)*(.88+.24*fract(sin(floor(row)*7.13+shade*43.)*43.7));
		}else{
			// Single leaves in rows on both sides of a twig, dark between them.
			vec2 q=vec2(along*4.6,across*2.3);
			q.x+=.5*mod(floor(q.y),2.)+shade;
			vec2 leaf=floor(q);
			vec2 off=q-leaf-.5;
			vec2 mid=vec2((leaf.x+.5-shade-.5*mod(leaf.y,2.))/4.6,(leaf.y+.5)/2.3);
			float edge=min(mid.x/.47,(1.-mid.x)/.53);
			float round_=length(off*vec2(1.,1.12)+vec2(.12*off.y,0.));
			if(winter>.15+.7*fract(shade*5.3)){
				// Bare: the twig that carried them and its side shoots.
				if(across>.09 && abs(fract(along*4.6-across*1.1)-.5)>.085+.05*(1.-across))discard;
				if(across>min(along/.47,(1.-along)/.53)*.92)discard;
			}else if(mid.y>edge+.12 || (round_>.54 && across>edge*.4))discard;
			c*=(1.06-.3*round_*round_)*(.8+.36*fract(sin(dot(leaf,vec2(7.13,3.71))+shade*43.)*43.7));
		}
	}
	if(kind>.5 && kind<1.5){
		// The mass behind the outer leaves is leaves as well, in light and shade.
		vec3 bit=floor(rest*vec3(4.3,5.1,4.3)+.35*sin(rest.zxy*5.7));
		c*=.8+.42*fract(sin(dot(bit,vec3(12.99,78.23,37.71)))*43758.55);
	}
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
			if(blossoms)c=mix(c,mix(vec3(.97,.92,.9),vec3(.95,.66,.74),step(.5,UV.y))*(.45+lum*1.7),smoothstep(.25,.7,spring)*.92);
			c=mix(c,autumn*lum*2.3,fall);
			// In winter the crown becomes a grey-brown mesh of bare twigs.
			c=mix(c,vec3(.4,.35,.31)*(.75+.5*UV.y),winter);
			float h=fract(sin(dot(floor(rest*3.3),vec3(12.99,78.23,37.71)))*43758.55);
			// Nothing is left of the mass inside; hedges and orchards only thin out.
			if(UV2.y<.5 && h<winter*(UV2.y>.2?1.1:.5))discard;
		}else if((kind>3.5 && kind<4.5) || kind>5.5){
			c=mix(c,vec3(.5,.72,.3)*lum*1.9,spring*.5);
			c=mix(c,vec3(.74,.55,.3)*lum*1.7,max(fall*.6,winter*.8));
		}else if(kind>2.5 && kind<3.5){
			// UV.y tells the stone: grey granite with lichen, limestone and sandstone in beds,
			// slate with rusty seams.
			vec3 cell=floor(pos*7.);
			float speck=fract(sin(dot(cell,vec3(12.99,78.23,37.71)))*43758.55);
			float cloud=sin(pos.x*1.9+pos.y*1.3)+sin(pos.z*2.3-pos.y*1.7)+sin((pos.x-pos.z)*3.7);
			c*=.95+.1*speck;
			if(UV.y<.25){
				c*=1.+.045*cloud;
				c=mix(c,vec3(.72,.73,.6)*(lum*1.9),step(1.45,cloud+speck*.55)*.55);
			}else if(UV.y<.5||UV.y>.75){
				float bed=sin(pos.y*(UV.y<.5?11.:17.)+cloud*.55);
				c*=1.+(UV.y<.5?.075:.11)*bed;
				c*=1.-.16*step(.93,bed);
			}else{
				c*=1.+.05*cloud;
				c=mix(c,vec3(.46,.33,.24)*(.55+lum),step(1.7,cloud+speck*.5)*.4);
			}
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
		if(kind>4.5 && kind<5.5 && UV.y>.205 && UV.y<.215 && line>.45)discard;
		float facing=up_normal.y+.18*sin(pos.x*3.1+pos.z*2.3);
		float cover=line*smoothstep(.18,.5,facing);
		// Crowns are only as white as the snow they still hold.
		float held=smoothstep(.3,7.,load_);
		if(kind<1.5)cover=min(1.,load_*.6)*smoothstep(.62-.44*held,.94-.44*held,facing);
		// Needles hold snow in clumps; the drooping tips stay green.
		if(kind>1.5 && kind<2.5)cover=min(1.,load_*.7)*smoothstep(.8-.45*held,1.02-.4*held,facing+.28*sin(rest.x*5.3+rest.y*7.1)*sin(rest.z*4.7-rest.y*3.3));
		if(kind<1.5 && UV2.y>.2)cover*=1.-.55*winter;
		if(kind>3.5 && kind<4.5)cover=line*.85;
		c=mix(c,vec3(.94,.99,1.05)*(.9+.1*up_normal.y),cover);
	}
	else if(pack>.5 && UV2.x>1.){
		// Tops of walls, fences, benches and the like.
		float line=snow_cover(pack,.12*sin(pos.x*2.1+pos.z*3.3));
		c=mix(c,vec3(.94,.99,1.05),line*smoothstep(.5,.8,up_normal.y));
	}
	ALBEDO=clamp(c,0.,1.2);
}
