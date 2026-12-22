shader_type spatial;
render_mode cull_disabled, specular_disabled, ambient_light_disabled;
#include "res://world/light.gdshaderinc"
#include "res://world/peek.gdshaderinc"
// Damage from up to ten hits. A wall is masonry: it cracks, loses its render and has bricks
// knocked out of it, down to a hole with a dark room behind (breach). The sheets of open
// roofs bend instead: each triangle moves rigidly by the pull of the hits near its centre
// (CUSTOM0.xyz).
const int MAX_MARKS=10;
uniform vec4 mark_at[MAX_MARKS];
uniform vec4 mark_dir[MAX_MARKS];
uniform int marks=0;
uniform bool sheet=false;
varying vec3 local;
varying vec3 facing;
uniform sampler2D weathering : repeat_enable, filter_linear_mipmap;
// Somebody is inside: everything from this height up is left out.
uniform float cut=1e6;
// Buildings brought down to a stub because they hide the player (world/cutaway.gd):
// centre, height of the cut and turn, and half their size.
const int MOST=6;
uniform int veils=0;
uniform vec4 veil[MOST];
uniform vec2 veil_half[MOST];
// 1 while the cut is solid, 0 once the rooms below are drawn.
uniform float veil_fill[MOST];
varying flat int lowered;
// Where the line of sight meets the cut, in the building's own frame.
varying vec2 spot;
// One bit for every door that stands open.
uniform int ajar=0;
varying vec3 paint;
varying vec2 exposure;
varying float wear;
varying float roof_snow;
varying float amount_off;
varying float up_n;
varying float height_m;
// Snow lying on it, cm, and how thick the slab is here (world/building.gd snow_slab).
varying float roof_cm;
void vertex(){
	wear=CUSTOM0.w;
	height_m=VERTEX.y;
	up_n=NORMAL.y;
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
	local=VERTEX;
	facing=NORMAL;
	if(!sheet)amount*=.4;
	else if(amount>.56 && centre.y>.45 && centre.y<2.7){
		VERTEX=centre;
	}else{
		float l=length(offset);
		if(l>.74)offset*=.74/l;
		VERTEX+=offset-vec3(0.,min(.28,amount*.35),0.);
	}
	paint=mix(COLOR.rgb,vec3(.19608,.13725,.11765),min(amount,.85));
	amount_off=amount;
	roof_cm=snow_at(UV2.x);
	float snow=snow_cover(roof_cm,0.);
	if(UV2.y>9.25 && UV2.y<9.75)VERTEX.y+=.0085*roof_cm*(1.+.18*sin(VERTEX.x*1.7+VERTEX.z*1.1));
	roof_snow=snow*smoothstep(.34,.66,NORMAL.y);
	pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	lowered=-1;
	spot=vec2(0.);
	for(int k=0;k<MOST;k++){
		if(k>=veils)break;
		if(distance(MODEL_MATRIX[3].xz,veil[k].xy)>.3)continue;
		lowered=k;
		vec3 q=pos-toward*((pos.y-veil[k].z)/toward.y);
		vec2 o=q.xz-veil[k].xy;
		float c=cos(veil[k].w);
		float s=sin(veil[k].w);
		spot=vec2(o.x*c+o.y*s,o.y*c-o.x*s);
	}
}
float grain(vec2 cell){
	vec3 v=fract(cell.xyx*vec3(.1031,.103,.0973));
	v+=dot(v,v.yzx+33.33);
	return fract((v.x+v.y)*v.z);
}
// What the hits have left of this bit of wall.
vec3 breach(vec3 col,vec2 uv,float made){
	// Boards of a timber wall, ribs of a sheet one, else bricks.
	bool wood=made>3.5 && made<4.5;
	bool iron=made>5.5 && made<6.5;
	vec2 at=uv*(wood?vec2(1.1,7.):(iron?vec2(4.6,.9):vec2(3.8,7.6)));
	at.x+=.5*mod(floor(at.y),2.);
	vec2 cell=floor(at);
	vec2 seam=abs(fract(at)-.5);
	float jag=grain(cell+3.);
	float mortar=smoothstep(.36,.47,max(seam.x,seam.y));
	vec3 brick=mix(mix(vec3(.47,.25,.17),vec3(.6,.35,.24),grain(cell+17.)),vec3(.58,.53,.46),mortar);
	if(wood)brick=mix(vec3(.62,.46,.3),vec3(.42,.29,.18),grain(cell+17.))*(1.-.5*mortar);
	if(iron)brick=mix(vec3(.42,.4,.38),vec3(.4,.23,.14),grain(cell+17.));
	for(int k=0;k<MAX_MARKS;k++){
		if(k>=marks)break;
		vec3 d=local-mark_at[k].xyz;
		float e=mark_at[k].w;
		if(dot(d,d)>16. || abs(dot(d,facing))>1.7)continue;
		vec2 q=vec2(dot(d.xz,vec2(facing.z,-facing.x)),d.y*1.1-.1);
		float len=length(q);
		float a=atan(q.y,q.x);
		float wide=1.45*smoothstep(.14,.8,e);
		float r=len+.3*(jag-.5)+.17*sin(a*3.+e*40.);
		if(r<wide){
			col=vec3(.055,.05,.045);
			// The broken edge: brick seen from below at the top, from above at the foot.
			if(length(q+vec2(.06,.17))+.17*sin(a*3.+e*40.)>wide)col=brick*.42;
			else if(length(q-vec2(.0,.13))+.17*sin(a*3.+e*40.)>wide)col=brick*1.15;
			// What fell inwards.
			if(local.y<.16+.5*grain(cell*vec2(.5,1.)+7.)*(1.-smoothstep(.3,1.3,abs(q.x))))col=brick*(.55+.5*grain(cell+31.));
		}else{
			if(r<wide+.12+.5*grain(floor(uv*2.3)+float(k))*min(1.,e*2.))col=brick;
			float arc=abs(fract(a*1.11+e*7.+.07*sin(len*8.)+.03*sin(len*23.))-.5)*len;
			if(arc<.02 && len<wide+.35+1.5*min(e,1.)*grain(vec2(floor(a*1.11+e*7.+.5),e*50.)))col*=.3;
			col*=1.-.35*smoothstep(1.1,.2,len-wide*.6)*min(1.,e*3.);
		}
	}
	return col;
}
void fragment(){
	if(!IN_SHADOW_PASS && opened(pos,FRAGCOORD.xy,.9))discard;
	if(!IN_SHADOW_PASS && pos.y>cut)discard;
	bool section=false;
	float rim=0.;
	if(!IN_SHADOW_PASS && lowered>=0 && pos.y>veil[lowered].z){
		// The cut is filled where the building stands and see-through beside it.
		vec2 e=veil_half[lowered]-abs(spot);
		rim=min(e.x,e.y);
		if(rim<0.)discard;
		int cell=(int(FRAGCOORD.y)&3)*4+(int(FRAGCOORD.x)&3);
		if(rim>=.26 && (SCREEN[cell]+.5)/16.>veil_fill[lowered])discard;
		section=true;
	}
	vec3 col=paint;
	float finish=UV2.y;
	bool slab=finish>8.5 && finish<10.;
	if(slab && (roof_cm<2.5 || amount_off>.3))discard;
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
		float peel=smoothstep(.875,.93,stain.g+.5*(fleck.r-.5)+wear*.31);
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
		// Algae creep up from the ground and hang under the eaves in streaks; only a roof
		// or a wet foot of a wall grows real cushions of moss.
		float level_top=smoothstep(.3,.7,up_n);
		float foot=1.-smoothstep(.05,.95,height_m+.55*(fleck.g-.5));
		float moss=smoothstep(.86,.97,blotch+wet*.3+.26*foot+.07*level_top)*smoothstep(.27,.8,wear);
		vec3 green=mix(vec3(.17,.19,.1),vec3(.37,.4,.2),fleck.r)*(.7+.5*stain.b);
		col=mix(col,green,moss*mix(.62,.82,level_top));
		col=mix(col,col*vec3(.8,.86,.7),wear*(1.-level_top)*.55*smoothstep(.5,.82,streak+.25*foot));
	}
	if(finish>7.5)col*=.7+.54*fleck.g;
	if(marks>0 && !sheet && abs(up_n)<.5)col=breach(col,UV,finish);
	if(slab){
		// Layers of one fall upon the other show where it breaks off.
		vec3 soft_=texture(weathering,exposure*.05).rgb;
		col=vec3(.96,1.01,1.07)+.07*(soft_.g-.5)+.05*(fleck.r-.5);
		if(up_n<.3)col*=.9+.05*step(.5,fract(finish*7.));
	}
	ALBEDO=mix(col,vec3(.95,1.,1.06),slab?0.:roof_snow);
	if(section){
		// Sawn walls round a dark inside.
		vec3 shown=rim<.26?vec3(.43,.4,.35):vec3(.17,.16,.145);
		ALBEDO=vec3(0.);
		EMISSION=shown*daylight;
	}
}
