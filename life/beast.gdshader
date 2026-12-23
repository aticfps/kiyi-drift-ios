shader_type spatial;
#ifdef CAST
// Drawn once more as a lamp sees it: drive/casts.gd.
render_mode unshaded, cull_disabled;
varying vec3 pos;
uniform float dark=0.;
#include "res://world/cast.gdshaderinc"
#else
render_mode cull_disabled, specular_disabled, ambient_light_disabled;
#include "res://world/light.gdshaderinc"
#endif
// Animals, many at a time (life/beasts.gd). UV.x says which part a vertex belongs to:
// 0 trunk, 1 neck and head, 2..5 legs (left fore, right fore, left hind, right hind),
// 6 and 7 wings, 8 tail. UV.y: 1 below the knee, 2 an eye.
// INSTANCE_CUSTOM: x where in a stride, y how fast (1 a full walk, 2 a gallop),
// z the neck (-1 down to the ground .. 1 stretched up), w 1 lying, -1 dead.
// Height of hip, knee and neck, and where fore legs, hind legs and neck join along the body.
uniform vec3 high=vec3(1.,.5,1.1);
uniform vec3 along=vec3(-.4,.5,-.5);
// How far the neck bends to graze, and how the legs swing.
uniform float graze=1.7;
// Seen through glasses for warmth (life/kit.gd).
uniform float warm=0.;
// To each side, at a walk, a trot and a run.
uniform vec3 reach=vec3(.35,.5,.8);
// Where the ears turn (height, along), how far the tail swings, how the back bends at a run.
uniform vec2 ears=vec2(1.6,-.8);
uniform float wag=.1;
uniform float supple=.04;
varying float eye;
varying float gore;
varying vec3 rest;

mat2 turn(float a){
	return mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));
}
void vertex(){
	int part=int(UV.x+.5);
	float low=step(.5,UV.y)*step(UV.y,1.5);
	eye=step(1.5,UV.y);
	// Its own small movements: none of them is there when it is dead, and each has its own time.
	float self_=fract(MODEL_MATRIX[3].x*.37+MODEL_MATRIX[3].z*.23)*40.;
	gore=COLOR.a;
	rest=VERTEX;
	vec4 k=INSTANCE_CUSTOM;
	float run=smoothstep(1.25,1.85,k.y);
	float trot=smoothstep(1.,1.2,k.y)*(1.-run);
	// The length of a step is the same however slowly it walks.
	float swing=smoothstep(0.,.3,k.y)*mix(mix(reach.x,reach.y,smoothstep(1.,1.25,k.y)),reach.z,run);
	float lying=max(k.w,0.);
	float limp=max(-k.w,0.);
	vec3 v=VERTEX;
	vec3 n=NORMAL;
	float still=(1.-smoothstep(0.,.4,k.y))*(1.-limp);
	if(part==9){
		// An ear turns by itself now and then, and lies back at a run.
		float beat=TIME*.9+self_+sign(v.x)*1.7;
		float flick=smoothstep(.93,1.,sin(beat))*sin(TIME*26.)*.5*still-run*.55;
		mat2 e=turn(flick);
		vec2 at_=vec2(ears.x,ears.y);
		v.yz=e*(v.yz-at_)+at_;
		n.yz=e*n.yz;
		part=1;
	}
	if(part==0)v.x*=1.+.02*sin(TIME*1.9+self_)*still;
	if(part==1){
		// Looking about while it stands with its head up; working at the grass when it is down.
		float side=still*smoothstep(.45,.75,k.z)*.55*sin(TIME*.8+self_)+still*step(-.3,k.z)*.12*sin(TIME*.5+self_);
		mat2 y=turn(side);
		v.xz=y*(v.xz-vec2(0.,along.z))+vec2(0.,along.z);
		n.xz=y*n.xz;
		vec2 c=vec2(high.z,along.z);
		float a=k.z<0.?-k.z*graze:-k.z*.22;
		a+=run*.35+limp*.5;
		a+=smoothstep(-.55,-.85,k.z)*still*(.05*sin(TIME*6.5+self_)+.07*sin(TIME*1.1+self_));
		// The head goes with the step.
		a+=.05*sin(12.5664*k.x)*smoothstep(0.,.3,k.y)*(1.-run)*(1.-limp);
		mat2 m=turn(-a);
		v.yz=m*(v.yz-c)+c;
		n.yz=m*n.yz;
	}else if(part>=2&&part<=5){
		bool hind=part>=4;
		float side=(part==2||part==5)?0.:.5;
		// Walking, the legs go crosswise; galloping, fore and hind pairs go together.
		float at=mix(side+(hind?.12:0.),hind?.45:.0+(part==3?.09:0.),run);
		float s=sin(6.28318*(k.x+at));
		float lift=max(0.,cos(6.28318*(k.x+at)));
		float root=hind?along.y:along.x;
		float a=swing*s;
		float knee=(hind?-1.:1.)*lift*swing*1.5;
		a=mix(a,hind?-1.1:1.25,lying);
		knee=mix(knee,hind?2.1:-2.5,lying);
		a=mix(a,hind?.35:-.35,limp);
		knee=mix(knee,hind?-.3:.4,limp);
		if(low>.5){
			vec2 c=vec2(high.y,root);
			mat2 m=turn(knee);
			v.yz=m*(v.yz-c)+c;
			n.yz=m*n.yz;
		}
		vec2 c=vec2(high.x,root);
		mat2 m=turn(a);
		v.yz=m*(v.yz-c)+c;
		n.yz=m*n.yz;
	}else if(part==6||part==7){
		// Folded away on the ground, beating in the air.
		float open=smoothstep(1.,1.6,k.y);
		float side=part==6?-1.:1.;
		float flap=sin(6.28318*k.x)*.9*open;
		vec2 c=vec2(side*.05,high.z);
		v.x=mix(side*.07,v.x,open);
		mat2 m=turn(side*flap);
		v.xy=m*(v.xy-c)+c;
		n.xy=m*n.xy;
	}else if(part==8){
		vec2 c=vec2(high.z,along.y+.2);
		mat2 m=turn(run*.6+.12*sin(6.28318*k.x)*(1.-limp));
		v.yz=m*(v.yz-c)+c;
		// From side to side against the flies.
		float far=clamp((v.z-c.y)*1.5+(c.x-v.y)*.8,0.,1.);
		v.x+=far*wag*high.x*(sin(TIME*3.1+self_)*smoothstep(-.2,.7,sin(TIME*.37+self_))*still+.35*sin(6.28318*k.x)*(1.-limp)*smoothstep(0.,.3,k.y));
	}
	// The back arches and stretches with every leap.
	float along_=(v.z-(along.x+along.y)*.5)/max(.05,along.y-along.x);
	v.y+=run*(1.-lying)*(1.-limp)*supple*high.x*(.5-along_*along_)*cos(6.28318*(k.x+.2));
	// A gallop rocks the whole body.
	float rock=run*(1.-lying)*(1.-limp);
	mat2 sway=turn(.13*rock*sin(6.28318*(k.x+.2)));
	v.yz=sway*(v.yz-vec2(high.x,0.))+vec2(high.x,0.);
	v.y+=trot*high.x*.045*abs(sin(6.28318*(k.x+.1)));
	v.y+=rock*high.x*.12*(.5+.5*sin(6.28318*(k.x+.45)));
	v.y-=lying*high.x*.62;
	VERTEX=v;
	NORMAL=normalize(n);
	pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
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
	float grain=fract(sin(dot(floor(rest*26.),vec3(12.99,78.23,37.71)))*43758.55);
	c*=.93+.14*grain;
	// Blood around the wound behind the shoulder.
	float span=along.y-along.x;
	vec3 off=(rest-vec3(0.,high.x*1.04,along.x*.35))/span;
	float edge=length(off.yz)+.1*grain;
	c=mix(c,vec3(.3,.03,.025),(1.-smoothstep(gore*.24,gore*.3+.01,edge))*step(.01,gore)*.9);
	ALBEDO=c*(1.-warm);
	EMISSION=vec3(1.,1.,0.)*warm;
	// Eyes throw lamp light back.
	if(eye>.5&&dark>.4&&warm<.5)EMISSION=vec3(.62,.75,.3)*(dark-.4);
#endif
}
