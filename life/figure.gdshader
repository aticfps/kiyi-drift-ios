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
// A person (life/figure.gd). Each vertex follows one or two of seventeen joints: UV holds
// their numbers and UV2.x how much of the first. Three rows per joint.
uniform vec4 bones[54];
// Wet through, and snow lying on hat and shoulders, 0..1.
uniform float soak=0.;
uniform float snow_on=0.;
// Blood of others on his clothes and hands, 0..1.
uniform float bloody=0.;
// Seen through glasses for warmth: living skin and clothes shine (life/kit.gd).
uniform float warm=0.;
uniform vec3 hair=vec3(.12,.085,.07);
// Beard, 0 shaved to 1 full.
uniform float beard=.5;
// Wounds in rest space, w the radius: above 0 blood, below 0 a bandage.
uniform vec4 marks[6];
varying vec3 rest;
varying vec3 facing;
varying flat float weave;
#include "res://life/cloth.gdshaderinc"

vec3 bend(int b,vec4 v){
	return vec3(dot(bones[b*3],v),dot(bones[b*3+1],v),dot(bones[b*3+2],v));
}
void vertex(){
	// The head is drawn a little over life; its face is painted at its own size.
	rest=abs(UV.x-2.)<.5?(VERTEX-vec3(0.,1.555,.004))/1.12+vec3(0.,1.555,.004):VERTEX;
	if(UV.x<12.5){
		// Where little sky comes: inside of arms and legs, under chin and arm, below a hem.
		float s=sign(rest.x);
		float in_=max(0.,-s*NORMAL.x);
		float limb=step(2.5,UV.x);
		float leg=step(6.5,UV.x);
		float ao=1.-limb*in_*mix(.26,.16,leg);
		ao*=1.-(1.-limb)*step(rest.y,1.44)*.3*smoothstep(.55,1.,abs(NORMAL.x))*smoothstep(1.05,1.2,rest.y);
		ao*=1.-.36*(1.-smoothstep(.0,.05,abs(rest.y-1.515)))*(1.-limb);
		ao*=1.-leg*.14*smoothstep(.72,.86,rest.y);
		ao*=mix(1.06,1.04,smoothstep(.1,1.5,rest.y));
		COLOR.rgb*=ao;
	}
	weave=UV2.y;
	int a=int(UV.x+.5);
	int b=int(UV.y+.5);
	vec4 p=vec4(VERTEX,1.);
	vec4 n=vec4(NORMAL,0.);
	VERTEX=mix(bend(b,p),bend(a,p),UV2.x);
	NORMAL=normalize(mix(bend(b,n),bend(a,n),UV2.x));
	pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
#ifdef CAST
	vec3 spot;
	POSITION=cast(pos,MODEL_MATRIX[3].xyz,spot);
	cast_at=spot;
#endif
	facing=normalize((MODEL_MATRIX*vec4(NORMAL,0.)).xyz);
}
void fragment(){
#ifdef CAST
	ALBEDO=cast_show(cast_at);
#else
	// Alpha tells what it is: 1 cloth, .8 gear, .6 skin, .4 the head.
	vec3 c=COLOR.rgb;
	float kind=COLOR.a;
	float cloth=step(.7,kind);
	if(kind<.5){
		float line=mix(1.742,1.618,smoothstep(-.075,.05,rest.z));
		float grown=smoothstep(line-.004,line+.004,rest.y)*step(weave,8.5);
		float chin=(1.-smoothstep(1.645,1.66,rest.y))*smoothstep(.03,-.02,rest.z);
		float across=abs(rest.x);
		c=mix(c,hair,chin*beard*.8);
		if(rest.z<-.045){
			// From afar an eye is a dark spot; close by it has its white.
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
		if(kind<.3){c=hair*mix(.72,1.5,smoothstep(1.66,1.81,rest.y+.25*rest.x))+.02;grown=1.;}
		c*=mix(1.,.7,soak*grown);
	}
	if(cloth>.5){
		c=woven(c,int(weave+.5),rest);
		// Folds, a little wear, and darker when wet.
		float fold=sin(rest.y*27.+3.4*sin(rest.x*9.+rest.y*5.)+rest.z*11.)*sin(rest.x*21.-rest.z*17.+rest.y*7.);
		c*=1.+.05*floor(fold*1.5+.5)*step(.9,kind);
		c*=mix(1.,.6,soak*step(.9,kind));
	}
	for(int i=0;i<6;i++){
		float r=abs(marks[i].w);
		if(r<.001)continue;
		vec3 d=rest-marks[i].xyz;
		if(marks[i].w>0.){
			float edge=length(d)+.012*sin(rest.y*170.+rest.x*90.)*sin(rest.z*130.);
			c=mix(c,vec3(.32,.03,.025),.88*(1.-smoothstep(r*.55,r,edge)));
		}else if(abs(d.y)<r&&length(d.xz)<.11){
			c=vec3(.86,.83,.75)*(.93+.07*sin(rest.y*320.));
		}
	}
	if(bloody>.02&&kind>.35){
		// Most of it in front, on the forearms and hands; it dries dark.
		vec2 p=rest.xy*vec2(1.,.8)+rest.z*.6;
		vec2 i=floor(p*26.);
		vec2 j=floor(p*9.);
		float n=.45*fract(sin(dot(i,vec2(12.99,78.23)))*43758.55)+.55*fract(sin(dot(j,vec2(39.35,11.13)))*24634.63);
		float where=mix(.35,1.,smoothstep(.02,-.06,rest.z))*mix(.55,1.,smoothstep(.12,.2,abs(rest.x)))*(kind<.5?.45:1.);
		float on=step(1.-.62*bloody*where,n);
		c=mix(c,mix(vec3(.30,.04,.03),vec3(.16,.035,.028),step(.5,fract(n*7.))),on*.88);
	}
	float cover=snow_on*smoothstep(.45,.8,facing.y)*step(.35,kind);
	// A face and bare hands keep a little light of their own.
	c*=kind<.7&&kind>.3?1.22:1.;
	c=mix(c,vec3(.88,.92,.98),cover);
	ALBEDO=c*(1.-warm);
	EMISSION=vec3(1.,1.,0.)*warm*(kind>.75&&kind<.9?.4:1.);
#endif
}
