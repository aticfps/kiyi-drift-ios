shader_type spatial;
render_mode cull_disabled, specular_disabled, ambient_light_disabled;
#include "res://world/light.gdshaderinc"
#include "res://world/peek.gdshaderinc"
// Wall damage from up to ten hits. Each triangle moves rigidly by the pull of
// the hits near its centre (CUSTOM0.xyz). Wall panels hit hard enough collapse
// to a point and leave a hole, as settlement.gd used to do on the CPU.
const int MAX_MARKS=10;
uniform vec4 mark_at[MAX_MARKS];
uniform vec4 mark_dir[MAX_MARKS];
uniform int marks=0;
uniform sampler2D weathering : repeat_enable, filter_linear_mipmap;
// Somebody is inside: everything from this height up is left out.
uniform float cut=1e6;
// One bit for every door that stands open.
uniform int ajar=0;
varying vec3 paint;
varying vec2 exposure;
varying float wear;
varying float roof_snow;
varying float height_m;
void vertex(){
	wear=CUSTOM0.w;
	height_m=VERTEX.y;
	vec3 n=abs(NORMAL);
	vec2 plane=n.y>.55?VERTEX.xz:vec2(n.x>n.z?VERTEX.z:VERTEX.x,VERTEX.y);
	exposure=plane+mod(MODEL_MATRIX[3].xz,vec2(191.,157.));
	vec3 centre=CUSTOM0.xyz;
	vec3 offset=vec3(0.);
	float amount=0.;
	for(int k=0;k<MAX_MARKS;k++){
		if(k>=marks)break;
		float w=mark_at[k].w*(1.-smoothstep(.32,2.62,distance(centre,mark_at[k].xyz)));
		amount+=w;
		offset+=mark_dir[k].xyz*w;
	}
	if(amount>.56 && centre.y>.45 && centre.y<2.7){
		VERTEX=centre;
	}else{
		float l=length(offset);
		if(l>.74)offset*=.74/l;
		VERTEX+=offset-vec3(0.,min(.28,amount*.35),0.);
	}
	paint=mix(COLOR.rgb,vec3(.19608,.13725,.11765),min(amount,.85));
	float snow=snow_cover(snow_at(UV2.x),0.);
	roof_snow=snow*smoothstep(.34,.66,NORMAL.y);
	pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
float grain(vec2 cell){
	vec3 v=fract(cell.xyx*vec3(.1031,.103,.0973));
	v+=dot(v,v.yzx+33.33);
	return fract((v.x+v.y)*v.z);
}
void fragment(){
	if(!IN_SHADOW_PASS && opened(pos,FRAGCOORD.xy,.9))discard;
	if(!IN_SHADOW_PASS && pos.y>cut)discard;
	vec3 col=paint;
	float finish=UV2.y;
	if(finish>19.5){
		if((ajar>>int(finish-19.5))%2==1)discard;
		finish=0.;
	}
	float fade=1.-smoothstep(.105,.34,length(fwidth(UV)));
	if(finish>.5 && finish<1.5){
		vec2 block=UV*vec2(1.77,3.45);
		block.x+=mod(floor(block.y),2.)*.5;
		vec2 edge=abs(fract(block)-.5);
		float lime=smoothstep(.425,.49,max(edge.x,edge.y));
		col*=.92+.16*grain(floor(block))+.13*lime*fade;
		col*=.75+.25*smoothstep(.15,1.4,UV.y);
	}else if(finish>1.5 && finish<2.5){
		vec2 tile=UV*vec2(5.35,3.7);
		vec2 curve=fract(tile);
		float crest=cos(curve.x*6.283);
		float ledge=smoothstep(.32,.5,abs(curve.y-.5));
		float patina=grain(floor(tile));
		col*=1.+fade*(.158*crest-.23*ledge+.24*(patina-.5));
	}else if(finish>2.5 && finish<3.5){
		col*=.77+.43*fract((UV.y+.21*UV.x)*.52);
	}else if(finish>3.5 && finish<4.5){
		col*=1.+fade*.16*cos(UV.y*63.);
	}else if(finish>5.5 && finish<6.5){
		col*=1.+.13*cos(UV.y*27.)*(1.-smoothstep(.1,.22,fwidth(UV.y)));
	}else if(finish>4.5 && finish<5.5){
		col*=.84+.16*smoothstep(.0,.42,mod(UV.y-.22,2.8));
	}
	// Local projections stay attached to deformed triangles. Layer damp
	// foundations, runoff streaks, broken render and patches of roof moss.
	vec3 stain=texture(weathering,exposure*.014).rgb;
	vec3 fleck=texture(weathering,exposure*.094).rgb;
	float blotch=stain.r+.47*(fleck.g-.5)+.14*(fleck.b-.5);
	float wet_base=1.-smoothstep(.12,2.4,height_m);
	float streak=texture(weathering,exposure*vec2(.061,.004)).b;
	float wet=wear*(.66+wet_base*.31+.21*streak);
	float grey=dot(col,vec3(.3,.56,.14));
	col=mix(col,grey*vec3(.86,.827,.74),wear*.46);
	col*=1.-wear*(.11+.34*smoothstep(.54,.75,streak)+.27*wet_base);
	if(finish<6.5 && (finish<2.5 || finish>3.5)){
		float peel=smoothstep(.845,.893,stain.g+.5*(fleck.r-.5)+wear*.31);
		vec3 substrate=mix(vec3(.37,.315,.25),vec3(.22,.196,.157),fleck.b);
		if(finish>5.5 || (finish>3.5 && finish<4.5)){
			substrate=vec3(.424,.211,.106)*(.65+.57*fleck.b);
		}
		col=mix(col,substrate,peel*wear);
		if(finish>4.5 && finish<5.5 && peel>.35){
			vec2 brick=UV*vec2(2.24,4.8);
			brick.x+=.5*mod(floor(brick.y),2.);
			vec2 seam=abs(fract(brick)-.5);
			substrate=mix(vec3(.50,.26,.17),vec3(.55,.49,.41),smoothstep(.395,.49,max(seam.x,seam.y)));
			col=mix(col,substrate,peel*wear*.74);
		}
		float moss=smoothstep(.79,.889,blotch+wet*.41+.09*wet_base)*smoothstep(.27,.8,wear);
		vec3 green=mix(vec3(.133,.181,.081),vec3(.394,.442,.189),fleck.r);
		col=mix(col,green*(.68+.52*stain.b),moss*.96);
	}
	if(finish>7.5)col*=.7+.54*fleck.g;
	ALBEDO=mix(col,vec3(.86,.91,.98),roof_snow);
}
