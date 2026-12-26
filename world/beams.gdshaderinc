// Lamps at night, shared by every lit shader. drive/lights.gd fills the uniforms.
// Beams 0 and 1 are the left and right headlight, 2 is the walker's torch.
// Glows from FIRES on are camp fires: they shine all round and throw shadows.
const int BEAMS=3;
const int GLOWS=8;
const int FIRES=6;
// How dark it is; at 0 (day) nothing here runs.
uniform float dark=0.;
// Lens position, strength.
uniform vec4 beam_at[BEAMS];
// Direction on the ground, reach, half width per metre.
uniform vec4 beam_to[BEAMS];
// Rise of the beam per metre, height it still lights above that line, height in the world
// that shadows are thrown from: above the lens, or they would never end.
uniform vec4 beam_lift[BEAMS];
uniform vec3 beam_tint[BEAMS];
// What stands in the way, per direction (columns) and lamp (rows): distance and rise of the
// top of the nearest thing, then of the tallest. The rows after the beams belong to the
// fires, once around from +X towards +Z.
uniform sampler2D beam_stop : filter_nearest, repeat_disable;
// Small lamps (tails, reverse, the walker, front signals, then fires): position, strength / colour, radius / direction (0 shines all round), and for
// fires the height they throw shadows from.
uniform vec4 glow_at[GLOWS];
uniform vec4 glow_tint[GLOWS];
uniform vec4 glow_to[GLOWS];

// The lamps of a town while it has current, seen from above (world/glimmer.gd): corner of the
// sheet, one over its span, how bright; w is 0 while everything is dark. And the height of the
// street under them.
uniform sampler2D town_light : filter_linear, repeat_disable;
uniform vec4 town_box=vec4(0.);
uniform float town_floor=0.;
// People, the dead and animals as each lamp sees them (drive/casts.gd): distances. And
// between which directions there are any at all; z is 0 where there are none.
uniform sampler2D cast_map : filter_nearest, repeat_disable;
uniform vec4 cast_box[BEAMS+GLOWS-FIRES];
// The house he is upstairs in: middle and half its size, then the floor under him and the turn.
// His torch does not reach the storeys below through that floor.
uniform vec4 floor_box=vec4(0.);
uniform vec2 floor_at=vec2(-1e5,0.);
bool under_floor(vec3 p){
	if(p.y>floor_at.x)return false;
	vec2 d=p.xz-floor_box.xy;
	float c=cos(floor_at.y);
	float s=sin(floor_at.y);
	return all(lessThan(abs(vec2(d.x*c+d.y*s,d.y*c-d.x*s)),floor_box.zw+.45));
}

// One direction: whether the light passes over what stands there.
float stop_clear(ivec2 at,float ahead,float rise,float soft){
	vec4 s=texelFetch(beam_stop,at,0);
	float a=smoothstep(.05,soft,ahead-s.x)*(1.-smoothstep(s.y-.03,s.y+.03,rise));
	float b=smoothstep(.05,soft,ahead-s.z)*(1.-smoothstep(s.w-.03,s.w+.03,rise));
	return 1.-max(a,b);
}

float beam_clear(int i,float t,float ahead,float rise){
	float n=float(textureSize(beam_stop,0).x);
	float x=(t*.5+.5)*n-.5;
	int a=int(clamp(floor(x),0.,n-1.));
	int b=min(a+1,int(n)-1);
	return mix(stop_clear(ivec2(a,i),ahead,rise,.45),stop_clear(ivec2(b,i),ahead,rise,.45),clamp(x-float(a),0.,1.));
}

float ring_clear(int row,float turn,float len,float rise){
	int n=textureSize(beam_stop,0).x;
	float x=(turn*.5+.5)*float(n)-.5;
	float at=floor(x);
	int a=int(at+float(n))%n;
	int b=(a+1)%n;
	return mix(stop_clear(ivec2(a,row),len,rise,.7),stop_clear(ivec2(b,row),len,rise,.7),x-at);
}

float cast_hit(ivec2 at,float far,float reach){
	vec2 c=texelFetch(cast_map,at,0).rg;
	return step((c.r*255.+c.g)/254.*reach,far);
}
// The outline of a body between the lamp and here. x -1..1 across the lamp's field.
float cast_clear(int i,float x,float rise,float far,float reach){
	if(cast_box[i].z<.5||x<cast_box[i].x||x>cast_box[i].y)return 1.;
	// The cells of world/cast.gdshaderinc.
	vec4 cell=i<BEAMS?vec4(i==1?256.:0.,i==2?256.:0.,256.,256.):vec4(0.,512.+192.*float(i-BEAMS),512.,192.);
	float v=(rise+5.)/5.4;
	if(v<=0.||v>=1.)return 1.;
	vec2 px=vec2(x*.5+.5,v)*cell.zw-.5;
	ivec2 at=ivec2(cell.xy+clamp(floor(px),vec2(0.),cell.zw-2.));
	vec2 k=fract(px);
	float low=mix(cast_hit(at,far,reach),cast_hit(at+ivec2(1,0),far,reach),k.x);
	float up=mix(cast_hit(at+ivec2(0,1),far,reach),cast_hit(at+ivec2(1,1),far,reach),k.x);
	return 1.-smoothstep(.25,.75,mix(low,up,k.y));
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
		if(i==2&&under_floor(p))continue;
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
		float rise=(p.y-beam_lift[i].z)/(ahead*beam_to[i].w+.12);
		f*=beam_clear(i,t,ahead,rise);
		// A body does not lie in its own shadow; the ground at its feet does.
		if(f>.002)f*=cast_clear(i,t,rise,ahead-(flat_ground>.5?.06:.5),reach);
		sum+=beam_tint[i]*(power*f);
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
			float way=length(rel.xz);
			float turn=atan(rel.z,rel.x)/PI;
			float rise=(p.y-glow_to[i].w)/max(way,.02);
			int row=BEAMS+i-FIRES;
			f*=ring_clear(row,turn,way,rise);
			if(f>.002)f*=cast_clear(row,turn,rise,way-(flat_ground>.5?.06:.5),glow_tint[i].w);
			if(flat_ground<.5)f*=.35+.9*max(dot(n,-rel/max(len,.01)),0.);
		}
		if(glow_to[i].z>.5)f*=smoothstep(-.1,.55,dot(rel.xz,glow_to[i].xy)/max(len,.01));
		sum+=glow_tint[i].rgb*(power*f);
	}
	if(town_box.w>0.){
		vec2 uv=(p.xz-town_box.xy)*town_box.z;
		if(all(greaterThan(uv,vec2(0.)))&&all(lessThan(uv,vec2(1.)))){
			float f=town_box.w;
			// From above: a wall gets less than the street, and over the lamps only what the street
			// throws back up at it.
			if(flat_ground<.5)f*=(.62+.42*max(n.y,0.))*mix(1.,.24*(1.-.8*max(n.y,0.)),smoothstep(3.4,7.5,p.y-town_floor));
			sum+=textureLod(town_light,uv,0.).rgb*f;
		}
	}
	return sum*dark;
}
