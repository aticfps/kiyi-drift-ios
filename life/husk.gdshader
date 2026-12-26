shader_type spatial;
#ifdef CAST
// Drawn once more as a lamp sees it: drive/casts.gd.
render_mode unshaded, cull_disabled;
varying vec3 pos;
uniform float dark=0.;
#include "res://world/cast.gdshaderinc"
#else
render_mode specular_disabled, ambient_light_disabled;
#define PLANES
#include "res://world/light.gdshaderinc"
#endif
// Many of the dead at once (life/husk.gd). film holds the joints of every moment, one row
// each; an instance says which two rows it is between, how far, and who it is.
// Rows are counted from here: life/husk.gd.
const float HALF=1536.;
uniform sampler2D film:filter_nearest,repeat_disable;
// Rows from here on are bodies that lie as they fell (life/limp.gd).
uniform sampler2D limp:filter_nearest,repeat_disable;
uniform int films=100000;
vec4 joint(ivec2 at){return at.y<films?texelFetch(film,at,0):texelFetch(limp,ivec2(at.x,at.y-films),0);}
uniform float snow_on=0.;
varying vec3 rest;
varying vec3 facing;
varying flat float weave;
#include "res://life/cloth.gdshaderinc"
#include "res://life/parts.gdshaderinc"
varying flat float who;
varying flat float gore;
#ifndef CAST
varying flat float shown;
#endif

vec3 bend(int b,vec4 v,int ra,int rb,float k){
	vec3 a=vec3(dot(joint(ivec2(b*3,ra)),v),dot(joint(ivec2(b*3+1,ra)),v),dot(joint(ivec2(b*3+2,ra)),v));
	vec3 c=vec3(dot(joint(ivec2(b*3,rb)),v),dot(joint(ivec2(b*3+1,rb)),v),dot(joint(ivec2(b*3+2,rb)),v));
	return mix(a,c,k);
}
float noise(vec3 p){
	return fract(sin(dot(floor(p),vec3(12.9898,78.233,37.719)))*43758.5453);
}
void vertex(){
	rest=abs(UV.x-2.)<.5?(VERTEX+vec3(0.,.0,0.)-vec3(0.,1.555,.004))/1.12+vec3(0.,1.555,.004):VERTEX;
	{
		float s=sign(rest.x);
		float in_=max(0.,-s*NORMAL.x);
		float limb=step(2.5,UV.x);
		float leg=step(6.5,UV.x);
		float ao=1.-limb*in_*mix(.28,.18,leg);
		ao*=1.-(1.-limb)*step(rest.y,1.44)*.32*smoothstep(.55,1.,abs(NORMAL.x))*smoothstep(1.05,1.2,rest.y);
		ao*=1.-.4*(1.-smoothstep(.0,.06,abs(rest.y-1.5)))*(1.-limb);
		ao*=1.-leg*.16*smoothstep(.72,.86,rest.y);
		COLOR.rgb*=ao;
	}
	weave=UV2.y;
	int ra=int(INSTANCE_CUSTOM.x+HALF+.5);
	int rb=int(INSTANCE_CUSTOM.y+HALF+.5);
	float k=fract(abs(INSTANCE_CUSTOM.z));
	who=floor(INSTANCE_CUSTOM.w);
	gore=fract(INSTANCE_CUSTOM.w);
	int a=int(UV.x+.5);
	int b=int(UV.y+.5);
	float share=UV2.x;
	vec3 here=VERTEX;
	if(part_off(INSTANCE_CUSTOM.z,here,a,b,share))rest.y-=9.;
	vec4 p=vec4(here,1.);
	vec4 n=vec4(NORMAL,0.);
	vec3 v=bend(a,p,ra,rb,k);
	vec3 m=bend(a,n,ra,rb,k);
	if(share<.999&&a!=b){
		v=mix(bend(b,p,ra,rb,k),v,share);
		m=mix(bend(b,n,ra,rb,k),m,share);
	}
	VERTEX=v;
	NORMAL=normalize(m);
	pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
#ifdef CAST
	vec3 spot;
	POSITION=cast(pos,MODEL_MATRIX[3].xyz,spot);
	cast_at=spot;
#endif
	facing=normalize((MODEL_MATRIX*vec4(NORMAL,0.)).xyz);
#ifndef CAST
	// Behind a wall nobody shows; who lies there only lies in the dark.
	shown=1.;
	if(sight.z>0.&&COLOR.a>0.)shown=body_shown(MODEL_MATRIX[3].xz);
#endif
}
void fragment(){
#ifdef CAST
	ALBEDO=cast_show(cast_at);
#else
	if(veiled(shown,FRAGCOORD.xy))discard;
	// Alpha tells what it is: 1 cloth, .8 gear, .6 skin, .4 the head, .2 loose hair.
	vec3 c=COLOR.rgb;
	float kind=abs(COLOR.a);
	float r1=fract(who*.617);
	float r2=fract(who*.371+.2);
	float r3=fract(who*.139+.6);
	vec3 hair=mix(vec3(.1,.08,.065),mix(vec3(.3,.21,.13),vec3(.5,.49,.46),step(.6,r3)),step(.45,r2));
	float rag=noise(rest*24.+who);
	float runs=step(19.5,weave);
	float cloth=mod(weave,20.);
	float shine=0.;
	if(kind<.7){
		vec3 skin=mix(vec3(.56,.62,.47),vec3(.68,.66,.55),r1);
		skin=mix(skin,vec3(.4,.43,.38),step(.72,r2)*.75);
		// Blood sunk to hands and feet, blotches under the skin.
		skin*=1.-.3*step(.62,noise(rest*13.+who*3.))-.12*rag;
		skin=mix(skin,vec3(.24,.17,.17),.65*(1.-smoothstep(.78,.98,rest.y)));
		// Those that run are bruised dark all over, raw where the skin has split.
		vec3 raw=mix(vec3(.56,.5,.5),vec3(.6,.5,.42),r2);
		raw*=1.-.22*rag;
		raw=mix(raw,vec3(.25,.105,.09),step(.72,noise(rest*vec3(17.,8.,17.)+who)));
		raw=mix(raw,vec3(.2,.085,.075),(1.-smoothstep(.84,1.02,rest.y-.05*rag))*.85);
		if(rest.y>1.08&&rest.y<1.4&&kind>.5){
			float rib=sin((rest.y+abs(rest.x)*.45)*84.);
			raw*=1.+.34*floor(rib+.5)*smoothstep(1.08,1.14,rest.y)*step(rest.z,.02);
		}
		c=mix(skin,raw,runs);
	}
	if(kind<.3)c=hair*(.95+.6*smoothstep(1.62,1.8,rest.y));
	else if(kind<.5){
		float line=mix(1.742,1.618,smoothstep(-.075,.05,rest.z));
		// Hair has come out in tufts.
		float grown=smoothstep(line-.004,line+.004,rest.y)*step(.3*r3,noise(rest*30.+who))*step(cloth,8.5);
		float across=abs(rest.x);
		// Cheeks fallen in.
		c*=1.-.32*smoothstep(.045,.07,across)*(1.-smoothstep(1.66,1.69,rest.y))*step(rest.z,.0);
		c=mix(c,hair*(.8+.35*rag),grown);
		if(rest.z<-.04){
			// Sunken eyes without a colour, and a torn mouth.
			float size=fwidth(rest.y);
			float hole=1.-step(.024,length(vec2(across-.031,(rest.y-1.697)*1.05)));
			float eye=step(abs(rest.y-1.697),.0065)*step(.021,across)*step(across,.042)*(1.-smoothstep(.006,.014,size));
			float mouth=step(length(vec2(rest.x*.62,rest.y-1.622)),.0195+.006*runs+.005*rag);
			float smear=step(rest.y,1.64)*step(across,.046+.02*rag);
			c=mix(c,vec3(.27,.035,.028),smear*(r1<.7||runs>.5?.85:.0));
			c=mix(c,vec3(.1,.07,.07),hole*.9);
			c=mix(c,vec3(.78,.76,.62),eye*(1.-runs*.6));
			c=mix(c,vec3(.09,.02,.02),mouth);
			c=mix(c,vec3(.6,.55,.4),step(abs(rest.y-1.633),.003)*step(across,.02)*step(.4,fract(rest.x*90.))*(1.-smoothstep(.003,.008,size)));
			// Those that run: something behind the eye throws back what light there is. Never
			// less than a texel wide, whatever the distance; nothing of it by day.
			if(runs>.5&&dark>.02){
				float r=max(.0125,.62*size);
				float spot=step(abs(rest.y-1.697),r)*step(abs(across-.031),max(r,.55*fwidth(rest.x)));
				float lit=min(1.,dot(beams(pos,normalize(vec3(0.,1.,0.)-INV_VIEW_MATRIX[2].xyz*0.),0.),vec3(.4)));
				shine=spot*smoothstep(.12,.9,dark)*(.95+.35*lit);
			}
		}
	}
	if(kind>.7){
		c=woven(c,int(cloth+.5),rest);
		// Seven years outside: washed out, and grown over where it stays damp.
		c=mix(c,vec3(dot(c,vec3(.34,.42,.24)))*vec3(.98,.97,.88),.34)*step(.95,kind)+c*(1.-step(.95,kind));
		c=mix(c,vec3(.29,.33,.19),.7*step(.62,r3)*step(.58,noise(rest*vec3(11.,9.,11.)+who))*smoothstep(1.05,1.4,rest.y));
		float fold=sin(rest.y*27.+3.4*sin(rest.x*9.+rest.y*5.)+rest.z*11.)*sin(rest.x*21.-rest.z*17.+rest.y*7.);
		c*=.98+.06*fold-.18*rag;
		// Earth up the legs, holes where the skin shows.
		c=mix(c,vec3(.27,.22,.16),(1.-smoothstep(.1,.85,rest.y+.25*rag))*.72);
		float hole=step(.93-.05*r3,noise(rest*vec3(9.,7.,9.)+who*5.))*step(.95,kind);
		c=mix(c,vec3(.42,.36,.3),hole*.8);
	}
	c*=kind<.7&&kind>.3?1.38:1.24;
	// Old blood where it was bitten, fresh where it was struck.
	vec3 w1=vec3(.17*sign(r1-.5),1.42-.3*r2,-.05);
	vec3 w2=vec3(.1*sign(r3-.5),.55+.5*r1,-.07);
	float stain=1.-smoothstep(.07,.2,length(rest-w1)+.05*rag);
	stain=max(stain,1.-smoothstep(.04,.11,length(rest-w2)+.05*rag));
	c=mix(c,vec3(.3,.05,.04),stain*.9);
	float cut=1.-smoothstep(.1+.16*gore,.16+.2*gore,length((rest-vec3(.05,1.45,-.08))*vec3(1.,.8,1.))+.1*rag);
	c=mix(c,vec3(.34,.03,.025),cut*step(.05,gore));
	// Where something came off: raw, the bone in the middle.
	if(rest.y<-.05){
		c=mix(vec3(.36,.035,.03),vec3(.17,.02,.022),step(.5,noise(pos*70.)));
		c=mix(c,vec3(.72,.62,.5),step(rest.y,-6.4));
	}
	float cover=snow_on*smoothstep(.45,.8,facing.y);
	c=mix(c,vec3(.88,.92,.98),cover);
	ALBEDO=mix(c,vec3(0.),step(.01,shine));
	EMISSION=vec3(1.,.74,.4)*shine;
#endif
}
