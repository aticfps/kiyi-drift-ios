shader_type spatial;
#ifdef CAST
// Drawn once more as a lamp sees it: drive/casts.gd.
render_mode unshaded, cull_disabled;
varying vec3 pos;
uniform float dark=0.;
#include "res://world/cast.gdshaderinc"
#else
render_mode specular_disabled, ambient_light_disabled;
#include "res://world/light.gdshaderinc"
#endif
// Many of the dead at once (life/husk.gd). film holds the joints of every moment, one row
// each; an instance says which two rows it is between, how far, and who it is.
uniform sampler2D film:filter_nearest,repeat_disable;
uniform float snow_on=0.;
varying vec3 rest;
varying vec3 facing;
varying flat float weave;
#include "res://life/cloth.gdshaderinc"
varying flat float who;
varying flat float gore;

vec3 bend(int b,vec4 v,int ra,int rb,float k){
	vec3 a=vec3(dot(texelFetch(film,ivec2(b*3,ra),0),v),dot(texelFetch(film,ivec2(b*3+1,ra),0),v),dot(texelFetch(film,ivec2(b*3+2,ra),0),v));
	vec3 c=vec3(dot(texelFetch(film,ivec2(b*3,rb),0),v),dot(texelFetch(film,ivec2(b*3+1,rb),0),v),dot(texelFetch(film,ivec2(b*3+2,rb),0),v));
	return mix(a,c,k);
}
float noise(vec3 p){
	return fract(sin(dot(floor(p),vec3(12.9898,78.233,37.719)))*43758.5453);
}
void vertex(){
	rest=VERTEX;
	weave=UV2.y;
	int ra=int(INSTANCE_CUSTOM.x+.5);
	int rb=int(INSTANCE_CUSTOM.y+.5);
	float k=INSTANCE_CUSTOM.z;
	who=floor(INSTANCE_CUSTOM.w);
	gore=fract(INSTANCE_CUSTOM.w);
	int a=int(UV.x+.5);
	int b=int(UV.y+.5);
	vec4 p=vec4(VERTEX,1.);
	vec4 n=vec4(NORMAL,0.);
	vec3 v=bend(a,p,ra,rb,k);
	vec3 m=bend(a,n,ra,rb,k);
	if(UV2.x<.999&&a!=b){
		v=mix(bend(b,p,ra,rb,k),v,UV2.x);
		m=mix(bend(b,n,ra,rb,k),m,UV2.x);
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
}
void fragment(){
#ifdef CAST
	ALBEDO=cast_show(cast_at);
#else
	// Alpha tells what it is: 1 cloth, .8 gear, .6 skin, .4 the head, .2 loose hair.
	vec3 c=COLOR.rgb;
	float kind=COLOR.a;
	float r1=fract(who*.617);
	float r2=fract(who*.371+.2);
	float r3=fract(who*.139+.6);
	vec3 hair=mix(vec3(.1,.08,.065),mix(vec3(.3,.21,.13),vec3(.5,.49,.46),step(.6,r3)),step(.45,r2));
	float rag=noise(rest*24.+who);
	if(kind<.7){
		vec3 skin=mix(vec3(.62,.7,.52),vec3(.72,.7,.6),r1);
		skin=mix(skin,vec3(.47,.5,.42),step(.72,r2)*.7);
		// Blotches under the skin.
		skin*=1.-.24*step(.62,noise(rest*13.+who*3.))-.12*rag;
		c=skin;
	}
	if(kind<.3)c=hair*(.8+.35*rag);
	else if(kind<.5){
		float line=mix(1.742,1.618,smoothstep(-.075,.05,rest.z));
		float grown=smoothstep(line-.004,line+.004,rest.y)*step(.24*r3,noise(rest*30.+who))*step(weave,8.5);
		float across=abs(rest.x);
		if(rest.z<-.045){
			// Sunken eyes without a colour, and a torn mouth.
			float hole=step(length(vec2(across-.029,(rest.y-1.7)*1.2)),.0185);
			float eye=step(abs(rest.y-1.698),.0062)*step(.018,across)*step(across,.04);
			float mouth=step(abs(rest.y-1.63),.0085+.004*rag)*step(across,.03);
			c=mix(c,vec3(.2,.15,.13),hole*.85);
			c=mix(c,vec3(.8,.8,.68),eye);
			c=mix(c,vec3(.17,.035,.03),mouth);
			float smear=step(rest.y,1.632)*step(across,.034+.02*rag)*step(r1,.62+.38*gore);
			c=mix(c,vec3(.29,.04,.03),smear*.85*step(.3,rag));
		}
		c=mix(c,hair*(.8+.35*rag),grown);
	}
	if(kind>.7){
		c=woven(c,int(weave+.5),rest);
		float fold=sin(rest.y*27.+3.4*sin(rest.x*9.+rest.y*5.)+rest.z*11.)*sin(rest.x*21.-rest.z*17.+rest.y*7.);
		c*=.98+.06*fold-.18*rag;
		// Earth up the legs, holes where the skin shows.
		c=mix(c,vec3(.27,.22,.16),(1.-smoothstep(.1,.75,rest.y+.2*rag))*.6);
		float hole=step(.93-.05*r3,noise(rest*vec3(9.,7.,9.)+who*5.))*step(.95,kind);
		c=mix(c,vec3(.42,.36,.3),hole*.8);
	}
	// Old blood where it was bitten, fresh where it was struck.
	vec3 w1=vec3(.17*sign(r1-.5),1.42-.3*r2,-.05);
	vec3 w2=vec3(.1*sign(r3-.5),.55+.5*r1,-.07);
	float stain=1.-smoothstep(.07,.2,length(rest-w1)+.05*rag);
	stain=max(stain,1.-smoothstep(.04,.11,length(rest-w2)+.05*rag));
	c=mix(c,vec3(.3,.05,.04),stain*.9);
	float cut=1.-smoothstep(.1+.16*gore,.16+.2*gore,length((rest-vec3(.05,1.45,-.08))*vec3(1.,.8,1.))+.1*rag);
	c=mix(c,vec3(.34,.03,.025),cut*step(.05,gore));
	float cover=snow_on*smoothstep(.45,.8,facing.y);
	c=mix(c,vec3(.88,.92,.98),cover);
	ALBEDO=c;
#endif
}
