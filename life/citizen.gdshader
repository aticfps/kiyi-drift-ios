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
// Many of the living at once (life/citizens.gd). film holds the joints of every moment, one row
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
	float girl=step(19.5,weave);
	float cloth=mod(weave,20.);
	vec3 skin=r1<.42?vec3(.88,.69,.54):(r1<.74?vec3(.79,.56,.41):(r1<.88?vec3(.69,.48,.32):vec3(.46,.31,.21)));
	vec3 hair=r2<.35?vec3(.12,.085,.07):(r2<.62?vec3(.29,.19,.125):(r2<.78?vec3(.54,.35,.19):(r2<.9?vec3(.75,.6,.35):vec3(.56,.54,.51))));
	if(kind<.7)c*=skin;
	if(kind<.3)c=hair*mix(.72,1.5,smoothstep(1.66,1.81,rest.y+.25*rest.x))+.02;
	else if(kind<.5){
		float line=mix(1.742,1.618,smoothstep(-.075,.05,rest.z));
		float grown=smoothstep(line-.004,line+.004,rest.y)*step(cloth,8.5);
		float chin=(1.-smoothstep(1.645,1.66,rest.y))*smoothstep(.03,-.02,rest.z);
		float across=abs(rest.x);
		c=mix(c,hair,chin*step(.62,r3)*.55*(1.-girl));
		if(rest.z<-.045){
			float near=1.-smoothstep(.003,.008,fwidth(rest.y));
			float brow=step(abs(rest.y-mix(1.715,1.7225,near)),mix(.0045,.0032,near))*step(.012,across)*step(across,.044);
			float eye=step(abs(rest.y-1.698),mix(.011,.0065,near))*step(mix(.012,.017,near),across)*step(across,mix(.047,.041,near));
			float iris=step(abs(across-.029),.0065);
			float mouth=step(abs(rest.y-1.634),.0035)*step(across,.024);
			c=mix(c,vec3(.56,.25,.2),mouth*.8);
			c=mix(c,mix(vec3(.13,.09,.08),mix(vec3(.8,.77,.73),vec3(.1,.075,.06),iris),near),eye);
			c=mix(c,hair,brow);
		}
		c=mix(c,hair,grown);
	}
	if(kind>.7){
		c=woven(c,int(cloth+.5),rest);
		// The same cut in another colour.
		if(rest.y>.98)c=mix(c,c*mix(vec3(1.2,.92,.8),vec3(.82,1.,1.2),r3),.7*step(.95,kind));
		float fold=sin(rest.y*27.+3.4*sin(rest.x*9.+rest.y*5.)+rest.z*11.)*sin(rest.x*21.-rest.z*17.+rest.y*7.);
		c*=1.+.05*floor(fold*1.5+.5)*step(.9,kind);
	}
	c*=kind<.7&&kind>.3?1.22:1.;
	// Bitten: at the throat and down the front.
	float rag=noise(rest*24.+who);
	float cut=1.-smoothstep(.1+.2*gore,.16+.24*gore,length((rest-vec3(.05,1.45,-.08))*vec3(1.,.7,1.))+.1*rag);
	c=mix(c,vec3(.34,.03,.025),cut*step(.05,gore));
	float cover=snow_on*smoothstep(.45,.8,facing.y);
	c=mix(c,vec3(.88,.92,.98),cover);
	ALBEDO=c;
#endif
}
