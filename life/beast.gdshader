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
// Animals, many at a time. film holds the joints of every moment (life/limbs.gd), one row
// each. INSTANCE_CUSTOM: two places between the rows, how much of the second, and who it is.
// UV: the two joints a corner hangs on, UV2.x the share of the first, UV2.y what it is:
// 1 fur, .8 wool, .6 skin, .4 horn, .2 feathers. COLOR.a: wounds.
uniform sampler2D film:filter_linear,repeat_disable;
uniform float rows=602.;
uniform int pattern=0;
// Height, distance ahead, distance from the middle and size of the eyes.
uniform vec4 eye=vec4(1.6,.9,.06,.02);
// Middle of the trunk and its length, for wounds and for the grain of the coat.
uniform vec3 trunk=vec3(1.,.1,1.);
uniform float snow_on=0.;
// Seen through glasses for warmth (life/kit.gd).
uniform float warm=0.;
varying vec3 rest;
varying vec3 facing;
varying flat float kind;
varying flat float who;
varying flat float gore;

vec3 bend(float b,vec4 v,float y){
	float x=b*3.+.5;
	return vec3(dot(textureLod(film,vec2(x/81.,y),0.),v),dot(textureLod(film,vec2((x+1.)/81.,y),0.),v),dot(textureLod(film,vec2((x+2.)/81.,y),0.),v));
}
float noise(vec3 p){
	return fract(sin(dot(floor(p),vec3(12.9898,78.233,37.719)))*43758.5453);
}
float cloud(vec3 p){
	vec3 i=floor(p);
	vec3 f=fract(p);
	f=f*f*(3.-2.*f);
	vec2 o=vec2(0.,1.);
	return mix(mix(mix(noise(i),noise(i+o.yxx),f.x),mix(noise(i+o.xyx),noise(i+o.yyx),f.x),f.y),mix(mix(noise(i+o.xxy),noise(i+o.yxy),f.x),mix(noise(i+o.xyy),noise(i+o.yyy),f.x),f.y),f.z);
}
void vertex(){
	rest=VERTEX;
	kind=UV2.y;
	who=INSTANCE_CUSTOM.w;
	gore=COLOR.a;
	float ya=(INSTANCE_CUSTOM.x+.5)/rows;
	float yb=(INSTANCE_CUSTOM.y+.5)/rows;
	float k=INSTANCE_CUSTOM.z;
	vec4 p=vec4(VERTEX,1.);
	vec4 n=vec4(NORMAL,0.);
	vec3 v=bend(UV.x,p,ya);
	vec3 m=bend(UV.x,n,ya);
	if(k>.004){
		v=mix(v,bend(UV.x,p,yb),k);
		m=mix(m,bend(UV.x,n,yb),k);
	}
	if(UV2.x<.999){
		vec3 a=bend(UV.y,p,ya);
		vec3 c=bend(UV.y,n,ya);
		if(k>.004){
			a=mix(a,bend(UV.y,p,yb),k);
			c=mix(c,bend(UV.y,n,yb),k);
		}
		v=mix(a,v,UV2.x);
		m=mix(c,m,UV2.x);
	}
	VERTEX=v;
	NORMAL=normalize(m+vec3(0.,1e-5,0.));
	pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	facing=normalize((MODEL_MATRIX*vec4(NORMAL,0.)).xyz);
#ifdef CAST
	vec3 spot;
	POSITION=cast(pos,MODEL_MATRIX[3].xyz,spot);
	cast_at=spot;
#endif
}
void fragment(){
#ifdef CAST
	ALBEDO=cast_show(cast_at);
#else
	vec3 c=COLOR.rgb;
	float long_=trunk.z;
	vec3 r=rest/long_;
	float ahead=-r.z;
	float fine=noise(vec3(r.x*60.,r.y*60.,r.z*26.)+who);
	if(kind>.9){
		c*=.93+.13*fine;
		if(pattern==1){
			// Patches of a cow, others on each.
			float n=cloud(vec3(r.x*2.6,r.y*3.,r.z*3.2)+who*7.3)+.35*cloud(r*9.+who);
			float leg=smoothstep(.36,.44,r.y);
			float spot=step(.7,n)*leg;
			c=mix(c,vec3(.2,.155,.14)*(.9+.2*fine),spot*step(.35,c.b));
		}else if(pattern==2){
			// Bands of a tabby.
			float band=sin(rest.z*155.+3.*cloud(rest*30.+who)+abs(rest.x)*30.);
			c*=1.-.42*smoothstep(.15,.5,band)*step(.4,1.-smoothstep(.93,.97,c.g));
		}else if(pattern==3){
			c*=.72+.5*noise(vec3(r.x*30.,r.y*20.-ahead*8.,r.z*70.));
		}else if(pattern==4){
			// Hair with dark tips along the back.
			float top=smoothstep(.0,.8,facing.y*.5+.35);
			c*=1.-.3*top*step(.55,noise(vec3(r.x*46.,r.y*46.,r.z*20.)+3.));
		}else if(pattern==7){
			c*=.82+.26*noise(vec3(r.x*70.,r.y*9.,r.z*70.));
		}else if(pattern==8){
			// Faded spots in rows on the flank.
			vec2 q=vec2(ahead*13.,(r.y-.0)*15.);
			q.x+=.5*mod(floor(q.y),2.);
			float spot=1.-smoothstep(.2,.3,length(fract(q)-.5));
			c=mix(c,c*1.3+.03,spot*.45*smoothstep(.68,.74,r.y)*(1.-smoothstep(.9,.95,r.y))*step(abs(ahead),.38));
		}
	}else if(kind>.7){
		// Curls of a fleece.
		float curl=cloud(rest*26.);
		c*=.74+.42*curl+.1*fine;
	}else if(kind<.3){
		c*=.92+.14*fine;
		if(pattern==6){
			float bar=sin(rest.z*190.+rest.y*60.);
			c*=1.-.3*smoothstep(.2,.7,bar)*step(rest.y,trunk.x*1.25);
		}
	}
	c*=1.42;
	// The eyes: never less than a texel, whatever the distance.
	float spot=0.;
	if(rest.y>eye.x-.2*long_&&kind>.1){
		vec2 d=vec2(rest.y-eye.x,-rest.z-eye.y);
		float s=max(eye.w,.55*max(fwidth(rest.y),fwidth(rest.z)));
		spot=step(abs(d.x),s)*step(abs(d.y),s)*step(eye.z*.55,abs(rest.x));
		c=mix(c,vec3(.05,.035,.03),spot);
	}
	// Blood round the wound behind the shoulder.
	vec3 off=(rest-vec3(0.,trunk.x*1.02,-trunk.y-.2*long_))/long_;
	float edge=length(off.yz)+.07*fine;
	c=mix(c,vec3(.36,.035,.03),(1.-smoothstep(gore*.17,gore*.22+.01,edge))*step(.01,gore)*.9);
	c=mix(c,vec3(.88,.92,.98),snow_on*smoothstep(.55,.85,facing.y)*.8);
	ALBEDO=c*(1.-warm);
	EMISSION=vec3(1.,1.,0.)*warm;
	// Eyes throw lamp light back.
	if(spot>.5&&dark>.4&&warm<.5)EMISSION=vec3(.62,.75,.3)*(dark-.4);
#endif
}
