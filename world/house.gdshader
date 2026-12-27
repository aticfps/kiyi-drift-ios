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
// Few and full: a phone gives a shader some fifteen of these, the engine takes six, and one
// too many draws nothing at all, without a word (tests/check.gd counts them).
// Place in the building's own frame; w: which veil lowers it, or -1.
varying vec4 local;
varying vec3 facing;
// Position on the surface for stains; then where the line of sight meets the cut.
varying vec4 spots;
// Wear, snow on it, dents, snow on the roof in cm.
varying vec4 state;
// Colour; w: how cold the place is, or whether an icicle hangs here.
varying vec4 coat;
// What this corner has of the snow (world/roofsnow.gd); w: how much has slid off.
varying vec4 part;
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
// One bit for every door that stands open.
uniform int ajar=0;
// Openings in the front whose door has gone over to life/leaves.gd: across, half as wide, from,
// to; and where the front is.
uniform int holes=0;
uniform vec4 hole[3];
uniform float hole_z=0.;
// Current in each of the town's circuits (life/surge.gd), and the clock its lamps flicker by.
uniform float mains[6];
uniform float mains_clock=0.;
// The roof over the door he stands at comes down to a stub like a house that hides him: across,
// half as wide, height of the cut, and how high the porch reaches (0: none).
uniform vec4 porch=vec4(0.);
// What the roofs have let go of, and the length of the ice at their eaves, by cold.
uniform float roof_shed[13];
uniform float ice_hang[13];
uniform float damp=0.;
uniform float parched=0.;
float shed_at(float chill){
	float x=clamp((chill-75.)/50.,0.,12.);
	int i=int(min(x,11.));
	return mix(roof_shed[i],roof_shed[i+1],x-float(i));
}
float ice_at(float chill){
	float x=clamp((chill-75.)/50.,0.,12.);
	int i=int(min(x,11.));
	return mix(ice_hang[i],ice_hang[i+1],x-float(i));
}
void vertex(){
	vec3 n=abs(NORMAL);
	vec2 plane=n.y>.55?VERTEX.xz:vec2(n.x>n.z?VERTEX.z:VERTEX.x,VERTEX.y);
	vec2 exposure=plane+mod(MODEL_MATRIX[3].xz,vec2(191.,157.));
	vec3 centre=CUSTOM0.xyz;
	vec3 offset=vec3(0.);
	float amount=0.;
	for(int k=0;k<MAX_MARKS;k++){
		if(k>=marks)break;
		float w=mark_at[k].w*(1.-smoothstep(.32,2.62,distance(centre,mark_at[k].xyz)));
		amount+=w;
		offset+=mark_dir[k].xyz*w;
	}
	local=vec4(VERTEX,-1.);
	facing=NORMAL;
	if(!sheet)amount*=.4;
	else if(amount>.56 && centre.y>.45 && centre.y<2.7){
		VERTEX=centre;
	}else{
		float l=length(offset);
		if(l>.74)offset*=.74/l;
		VERTEX+=offset-vec3(0.,min(.28,amount*.35),0.);
	}
	vec3 paint=mix(COLOR.rgb,vec3(.19608,.13725,.11765),min(amount,.85));
	float roof_cm=snow_at(UV2.x);
	float snow=snow_cover(roof_cm,0.);
	vec3 share=COLOR.rgb;
	float cold=UV2.x;
	float gone=roof_cm>.4?shed_at(cold):0.;
	if(UV2.y>8.5 && UV2.y<9.5){
		// The bank at the foot of the wall grows by what slid down.
		float lies=share.b>.5?roof_cm*(.45+.9*gone):roof_cm*(1.-.25*gone);
		VERTEX.y+=.0095*2.5*share.r*min(lies,64.);
	}else if(UV2.y>13.5 && UV2.y<15.5){
		float ice=ice_at(cold);
		float long_=1.3*share.r*smoothstep(share.g*.8,share.g*.8+.45,ice);
		if(UV2.y<14.5){
			VERTEX.y-=long_;
			cold=long_>.0?1.:0.;
			cold=ice>share.g*.8+.02?1.:0.;
		}else{
			// Drops run off the tip, faster in a strong thaw.
			float thaw=thawing(UV2.x)*step(.6,roof_cm);
			float t=fract(TIME*(.35+.4*thaw)+share.b);
			float y0=VERTEX.y;
			VERTEX.y=max(y0-1.3*share.r*smoothstep(share.g*.8,share.g*.8+.45,ice)-5.5*t*t,.03);
			cold=share.g<thaw?1.:0.;
		}
	}
	state=vec4(CUSTOM0.w,snow*smoothstep(.34,.66,NORMAL.y),amount,roof_cm);
	coat=vec4(paint,cold);
	part=vec4(share,gone);
	pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	spots=vec4(exposure,0.,0.);
	for(int k=0;k<MOST;k++){
		if(k>=veils)break;
		if(distance(MODEL_MATRIX[3].xz,veil[k].xy)>.3)continue;
		local.w=float(k);
		vec3 q=pos-toward*((pos.y-veil[k].z)/toward.y);
		vec2 o=q.xz-veil[k].xy;
		float c=cos(veil[k].w);
		float s=sin(veil[k].w);
		spots.zw=vec2(o.x*c+o.y*s,o.y*c-o.x*s);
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
		vec3 d=local.xyz-mark_at[k].xyz;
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
	// A wall seen exactly from its edge covers nothing and need not be drawn. On an iPhone
	// bright dots flashed along such corners at night (24 December 2026). Other machines do not
	// show them, so that this is where they came from is likely, not proven: ci/night/dark.gd.
	if(!IN_SHADOW_PASS && abs(NORMAL.z)<.004)discard;
	int lowered=int(round(local.w));
	float wear=state.x;
	float roof_snow=state.y;
	float amount_off=state.z;
	float roof_cm=state.w;
	vec2 exposure=spots.xy;
	vec3 share=part.rgb;
	float gone=part.w;
	float cold=coat.w;
	float up_n=facing.y;
	float height_m=local.y;
	if(!IN_SHADOW_PASS && opened(pos,FRAGCOORD.xy,.9))discard;
	if(!IN_SHADOW_PASS && pos.y>cut)discard;
	if(porch.w>0. && !IN_SHADOW_PASS && local.z>hole_z+.12 && local.y>porch.z && local.y<porch.w && abs(local.x-porch.x)<porch.y)discard;
	if(holes>0 && abs(local.z-hole_z)<.09){
		for(int k=0;k<3;k++){
			if(k<holes && abs(local.x-hole[k].x)<hole[k].y && local.y>hole[k].z && local.y<hole[k].w)discard;
		}
	}
	bool section=false;
	float rim=0.;
	if(!IN_SHADOW_PASS && lowered>=0 && pos.y>veil[lowered].z){
		// The cut is filled where the building stands and see-through beside it.
		vec2 e=veil_half[lowered]-abs(spots.zw);
		rim=min(e.x,e.y);
		if(rim<0.)discard;
		int cell=(int(FRAGCOORD.y)&3)*4+(int(FRAGCOORD.x)&3);
		if(rim>=.26 && (SCREEN[cell]+.5)/16.>veil_fill[lowered])discard;
		section=true;
	}
	vec3 col=clamp(coat.rgb,0.,1.);
	float finish=UV2.y;
	bool slab=finish>8.5 && finish<10.;
	if(slab && (roof_cm<2.5 || amount_off>.3))discard;
	bool bared=false;
	if(gone>.02){
		vec3 melt=texture(weathering,exposure*.041).rgb;
		// Where it still lies: a thaw opens it in patches, on steep roofs in whole sheets.
		float ragged=melt.r*.75+melt.g*.25+.12*(texture(weathering,exposure*.21).g-.5);
		float lying=roof_cm*(slab?.35+1.1*share.g:.95);
		float loose=gone*(1.+.8*smoothstep(.97,.86,up_n)*(slab?1.-share.b:1.));
		float open_=(ragged-.34)*3.*loose*11.+loose*2.;
		bared=lying<open_;
	}
	if(slab && bared)discard;
	if(finish>13.5 && finish<15.5){
		if(cold<.5 || amount_off>.3)discard;
		finish=14.;
	}
	if(finish>19.5){
		if((ajar>>int(finish-19.5))%2==1 && local.y<hole[0].w)discard;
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
	if(finish<13.5 && !slab){
		// Rain and melting snow darken what they run over.
		float top_=smoothstep(.3,.7,up_n);
		float run=damp<.01&&roof_cm<.1?0.:max(damp*mix(.45+.55*smoothstep(.4,.7,streak),1.,top_),min(1.,roof_cm*.4)*thawing(cold)*mix(smoothstep(.5,.72,streak),1.,top_));
		col*=1.-.27*run;
		// Dust of a dry summer; leaves of autumn on every ledge and flat roof; rime in a hard frost.
		col=mix(col,vec3(.62,.55,.42)*(.6+.8*fleck.r),.13*parched*(1.-run));
		vec2 lie=floor(exposure*7.);
		if(fall>.01 && top_>.5 && grain(lie+3.)<.2*fall*smoothstep(.35,.62,stain.g+.25*(fleck.g-.5)))col=mix(vec3(.55,.28,.1),vec3(.72,.5,.16),grain(lie+31.));
		if(winter>.01){
			float rime=winter*(1.-smoothstep(-40.,-4.,thaw_line-cold))*(1.-min(1.,roof_cm*.5)*.4);
			col=mix(col,vec3(.8,.87,.93),.2*rime*smoothstep(.45,.7,fleck.r*.6+fleck.g*.4+.2*top_));
		}
	}
	if(marks>0 && !sheet && abs(up_n)<.5)col=breach(col,UV,finish);
	if(slab){
		// Layers of one fall upon the other show where it breaks off.
		vec3 soft_=texture(weathering,exposure*.05).rgb;
		col=vec3(.96,1.01,1.07)+.07*(soft_.g-.5)+.05*(fleck.r-.5);
		if(up_n<.3)col*=.88+.07*step(.5,fract(share.r*7.));
		// Old snow sinks together, wet and grey, and soot and needles come to its surface.
		col=mix(col,vec3(.8,.85,.9)+.08*(fleck.g-.5),gone*.55);
		col*=1.-.16*gone*step(.66,fleck.b)*step(.3,up_n);
	}else if(finish>13.5 && finish<14.5){
		col=mix(vec3(.62,.77,.88),vec3(.93,.99,1.04),smoothstep(.2,.8,fract(share.r*3.+fleck.b*.4)));
	}
	// Nothing is brighter than snow, whatever the numbers at the rim of a wall say.
	ALBEDO=clamp(mix(col,vec3(.95,1.,1.06),slab||finish>13.5||bared?0.:roof_snow),0.,1.2);
	if(finish>2.5 && finish<3.5 && dark>.001){
		float circuit=mod(floor(MODEL_MATRIX[3].x/52.)*2.+floor(MODEL_MATRIX[3].z/52.)*3.,6.);
		float on=mains[int(circuit+.5)];
		// Two more than it is: the grid as it was, that nobody doubts.
		float calm=step(1.5,on);
		on-=2.*calm;
		// Few of them: somebody left a light on, seven years ago.
		float pick=fract(share.r*13.7+share.g*5.3+circuit*.17);
		if(on>.001 && pick<mix(.42,local.y<2.9?.95:.68,calm)){
			// Curtains hang in folds before it; it is brightest under the lamp.
			float drape=.8+.2*cos(UV.x*19.+3.*sin(UV.x*4.3));
			float under=.55+.45*smoothstep(0.,1.,fract(UV.y*.6));
			vec3 warm=mix(vec3(1.,.63,.3),vec3(1.,.8,.52),fract(share.b*7.1));
			float beat=1.;
			if(pick<.06){
				// A television nobody watches.
				warm=vec3(.42,.58,.95);
				beat=.55+.45*fract(sin(floor(mains_clock*7.+pick*900.))*437.5);
			}
			EMISSION=warm*(on*beat*drape*under*.78*dark);
		}
	}
	// Door steps are of the same finish, and nothing but stone.
	if(finish>6.5 && finish<7.5 && dark>.001 && local.y>1.7){
		// The signs of the shops: a tube behind each, and few of them still hold.
		float on=mains[int(mod(floor(MODEL_MATRIX[3].x/52.)*2.+floor(MODEL_MATRIX[3].z/52.)*3.,6.)+.5)];
		float tube=fract(MODEL_MATRIX[3].x*.731+MODEL_MATRIX[3].z*.417);
		float calm=step(1.5,on);
		on-=2.*calm;
		if(calm>.5&&on>.001)EMISSION=ALBEDO*ALBEDO*(2.2*on*dark);
		else if(on>.001 && tube<.62){
			float beat=tube<.3?step(.3,fract(sin(floor(mains_clock*(8.+tube*20.)))*437.5+tube*9.)):.9+.1*sin(mains_clock*40.);
			EMISSION=ALBEDO*ALBEDO*(1.9*on*beat*dark);
		}
	}
	if(section){
		// Sawn walls round a dark inside.
		vec3 shown=rim<.26?vec3(.43,.4,.35):vec3(.17,.16,.145);
		ALBEDO=vec3(0.);
		EMISSION=clamp(shown,0.,1.2)*daylight;
	}
}
