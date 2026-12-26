shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,world_vertex_coords;
// Blood on the ground (life/stains.gd). INSTANCE_CUSTOM: shape, how much is left, how dry, a number
// of its own.
uniform vec3 daylight=vec3(1.);
uniform float snow=0.;
#include "res://world/beams.gdshaderinc"
varying vec3 at;
varying flat vec4 how;
float speckle(vec2 p){return fract(sin(dot(p,vec2(12.9898,78.233)))*43758.5453);}
float cloudy(vec2 p){
	vec2 i=floor(p);vec2 f=fract(p);f=f*f*(3.-2.*f);
	return mix(mix(speckle(i),speckle(i+vec2(1.,0.)),f.x),mix(speckle(i+vec2(0.,1.)),speckle(i+vec2(1.,1.)),f.x),f.y);
}
void vertex(){
	at=VERTEX;
	how=INSTANCE_CUSTOM;
	// Towards the eye, so that no unevenness of the ground comes through.
	VERTEX+=INV_VIEW_MATRIX[2].xyz*.07;
}
void fragment(){
	vec2 p=UV*2.-1.;
	float who=how.w*61.;
	float r=length(p);
	float turn=atan(p.x,p.y);
	float in_=0.;
	if(how.x<.5){
		// A drop, and what jumped off it.
		in_=.34+.12*(cloudy(p*3.+who)-.5)-length(p*vec2(1.,.8));
		for(int i=0;i<4;i++){
			float a=who*3.+float(i)*1.9;
			float far=.55+.35*speckle(vec2(a,who));
			in_=max(in_,.05+.08*speckle(vec2(who,a))-length(p-vec2(sin(a),cos(a))*far));
		}
	}else if(how.x<1.5){
		// Thrown: a blot where it left, drops that get finer and farther apart on their way.
		vec2 q=p-vec2(0.,.62);
		in_=.17+.1*(cloudy(p*5.+who)-.5)-length(q*vec2(1.,.75));
		for(int i=0;i<11;i++){
			float k=float(i);
			float far=pow(speckle(vec2(k,who)),1.3);
			float off=(speckle(vec2(who,k*1.7))-.5)*(.25+1.25*far);
			vec2 d=p-vec2(off,.5-1.35*far);
			// Longer than wide, along the way it flew.
			d*=vec2(1.,.52+.2*speckle(vec2(k,k+who)));
			in_=max(in_,mix(.115,.035,far)*(.6+.8*speckle(vec2(k+3.,who)))-length(d));
		}
		in_*=1.6;
	}else if(how.x<2.5){
		float edge=.62+.17*(cloudy(vec2(cos(turn),sin(turn))*1.7+who)-.5)*2.+.1*(cloudy(p*4.+who)-.5);
		in_=(edge-r)*1.2;
		float a=who*5.;
		in_=max(in_,.09-length(p-vec2(sin(a),cos(a))*.84));
	}else{
		// A streak: stripes along it that give out.
		float stripe=cloudy(vec2(p.x*5.5+who,p.y*.9+who));
		in_=stripe-.36-.55*abs(p.x)*abs(p.x)-.4*smoothstep(.45,1.,abs(p.y));
	}
	// Rain and time eat it from the edge.
	in_-=(1.-how.y)*.3+.22*(1.-how.y)*cloudy(at.xz*9.);
	if(in_<=0.)discard;
	float thick=smoothstep(0.,.16,in_);
	vec3 wet=mix(vec3(.30,.035,.028),vec3(.17,.012,.012),thick);
	vec3 dry=mix(vec3(.21,.085,.055),vec3(.115,.045,.034),thick);
	vec3 c=mix(wet,dry,how.z);
	// In snow it soaks in and shows bright.
	c=mix(c,mix(vec3(.62,.13,.11),vec3(.42,.03,.03),thick),snow*(1.-.5*how.z));
	// While it is fresh the sky lies in it.
	float glint=(1.-how.z)*(1.-snow)*step(1.5,how.x)*step(how.x,2.5)*step(.13,in_)*step(.66,cloudy(at.xz*5.+who));
	c+=vec3(.10,.10,.115)*glint;
	ALBEDO=c*(daylight+(dark>.001?beams(at,vec3(0.,1.,0.),1.):vec3(0.)));
	ALPHA=mix(.55,.9,thick)*mix(1.,.82,how.z)*smoothstep(0.,.25,how.y);
}
