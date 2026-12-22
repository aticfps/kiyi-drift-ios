// Lamps at night, shared by every lit shader. drive/lights.gd fills the uniforms.
// Beams 0 and 1 are the left and right headlight, 2 is the walker's torch.
// Glows from FIRES on are camp fires: they shine all round and throw shadows.
const int BEAMS=3;
const int GLOWS=6;
const int FIRES=4;
// How dark it is; at 0 (day) nothing here runs.
uniform float dark=0.;
// Lens position, strength.
uniform vec4 beam_at[BEAMS];
// Direction on the ground, reach, half width per metre.
uniform vec4 beam_to[BEAMS];
// Rise of the beam per metre, height it still lights above that line.
uniform vec4 beam_lift[BEAMS];
uniform vec3 beam_tint[BEAMS];
// Distance to the first thing in the way, per direction (columns) and beam (rows). The
// rows after the beams belong to the fires, once around from +X towards +Z.
uniform sampler2D beam_stop : filter_nearest, repeat_disable;
// Small lamps: position, strength / colour, radius / direction (0 shines all round).
uniform vec4 glow_at[GLOWS];
uniform vec4 glow_tint[GLOWS];
uniform vec4 glow_to[GLOWS];

float beam_clear(int i,float t,float ahead){
	float n=float(textureSize(beam_stop,0).x);
	float x=(t*.5+.5)*n-.5;
	int a=int(clamp(floor(x),0.,n-1.));
	int b=min(a+1,int(n)-1);
	float near_edge=1.-smoothstep(.05,.45,ahead-texelFetch(beam_stop,ivec2(a,i),0).r);
	float next_edge=1.-smoothstep(.05,.45,ahead-texelFetch(beam_stop,ivec2(b,i),0).r);
	return mix(near_edge,next_edge,clamp(x-float(a),0.,1.));
}

float ring_clear(int row,vec2 rel,float len){
	int n=textureSize(beam_stop,0).x;
	float x=(atan(rel.y,rel.x)/TAU+.5)*float(n)-.5;
	float at=floor(x);
	int a=int(at+float(n))%n;
	int b=(a+1)%n;
	float near_edge=1.-smoothstep(.1,.7,len-texelFetch(beam_stop,ivec2(a,row),0).r);
	float next_edge=1.-smoothstep(.1,.7,len-texelFetch(beam_stop,ivec2(b,row),0).r);
	return mix(near_edge,next_edge,x-at);
}

// p and n in world space. flat_ground 1 for terrain: always reached by the lower beam.
vec3 beams(vec3 p,vec3 n,float flat_ground){
	vec3 sum=vec3(0.);
	for(int i=0;i<BEAMS;i++){
		float power=beam_at[i].w;
		if(power<=.001)continue;
		vec2 rel=p.xz-beam_at[i].xz;
		vec2 dir=beam_to[i].xy;
		float ahead=dot(rel,dir);
		float reach=beam_to[i].z;
		if(ahead<.02||ahead>reach)continue;
		float t=dot(rel,vec2(-dir.y,dir.x))/(ahead*beam_to[i].w+.12);
		if(abs(t)>=1.)continue;
		// A bright core inside a softer cone.
		float f=(1.-smoothstep(.3,1.,abs(t)))*(.62+.75*(1.-smoothstep(0.,.42,abs(t))));
		f*=1.-smoothstep(.12*reach,reach,ahead);
		if(flat_ground>.5){
			// The lens is above the road: the pool starts a little way out.
			f*=smoothstep(.1,2.4,ahead);
		}else{
			float over=p.y-beam_at[i].y-beam_lift[i].x*ahead-beam_lift[i].y;
			// Above the cut-off only light thrown back by the ground is left.
			f*=.34+.66*(1.-smoothstep(0.,.7+.07*ahead,over));
			vec3 to=normalize(beam_at[i].xyz-p);
			f*=.42+.8*max(dot(n,to),0.);
		}
		if(f<=.002)continue;
		sum+=beam_tint[i]*(power*f*beam_clear(i,t,ahead));
	}
	for(int i=0;i<GLOWS;i++){
		float power=glow_at[i].w;
		if(power<=.001)continue;
		vec3 rel=p-glow_at[i].xyz;
		float len=length(rel);
		if(len>=glow_tint[i].w)continue;
		float f=1.-len/glow_tint[i].w;
		f*=f;
		if(i>=FIRES){
			// Low and wide: it lights the sides that face it, and the ground beyond.
			f=f*1.25+.06*(1.-len/glow_tint[i].w);
			f*=ring_clear(BEAMS+i-FIRES,rel.xz,length(rel.xz));
			if(flat_ground<.5)f*=.35+.9*max(dot(n,-rel/max(len,.01)),0.);
		}
		if(glow_to[i].z>.5)f*=smoothstep(-.1,.55,dot(rel.xz,glow_to[i].xy)/max(len,.01));
		sum+=glow_tint[i].rgb*(power*f);
	}
	return sum*dark;
}
