shader_type spatial;
render_mode cull_disabled, specular_disabled, ambient_light_disabled;
#include "res://world/light.gdshaderinc"
// Wall damage from up to ten hits. Each triangle moves rigidly by the pull of
// the hits near its centre (CUSTOM0.xyz). Wall panels hit hard enough collapse
// to a point and leave a hole, as settlement.gd used to do on the CPU.
const int MAX_MARKS=10;
uniform vec4 mark_at[MAX_MARKS];
uniform vec4 mark_dir[MAX_MARKS];
uniform int marks=0;
varying vec3 paint;
void vertex(){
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
	float snow=smoothstep(264.,322.,UV2.x+winter*117.+fresh*75.);
	paint=mix(paint,vec3(.86,.91,.98),snow*smoothstep(.34,.66,NORMAL.y));
	pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
float grain(vec2 cell){
	vec3 v=fract(cell.xyx*vec3(.1031,.103,.0973));
	v+=dot(v,v.yzx+33.33);
	return fract((v.x+v.y)*v.z);
}
void fragment(){
	vec3 col=paint;
	float finish=UV2.y;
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
	}else if(finish>5.5){
		col*=1.+.13*cos(UV.y*27.)*(1.-smoothstep(.1,.22,fwidth(UV.y)));
	}else if(finish>4.5){
		col*=.84+.16*smoothstep(.0,.42,mod(UV.y-.22,2.8));
	}
	ALBEDO=col;
}
