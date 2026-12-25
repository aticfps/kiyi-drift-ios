shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled, cull_disabled;
// Fog that lies in the land. One sheet over the finished picture, dot by dot: from the depth of
// each dot follows where in the world it is, and the line of sight above it is followed down
// through the layers of the fog. What rises above them stays clear, what lies low drowns.
#include "res://world/beams.gdshaderinc"
uniform sampler2D depth_ : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D grains : repeat_enable, filter_linear_mipmap;
// The land around, one texel to CELL metres, wrapped (world/fog.gd): height that fog fills up
// to, how much gathers there.
uniform sampler2D lie : repeat_enable, filter_linear;
uniform float lie_span=512.;
// Heights in it are told from this one.
uniform float base=0.;
// Whoever is looked at.
uniform vec3 eye;
// How far he sees before it starts, and how much a metre takes after that.
uniform float free_=5.;
uniform float haze=0.;
// The layer on the ground: how much, how high.
uniform float low=0.;
uniform float high=2.;
// Share of it that comes in banks with gaps between them.
uniform float banks=.7;
uniform vec2 drift=vec2(0.);
// Snow or dust driven by a storm.
uniform float blind=0.;
uniform vec3 tint=vec3(.8);
// Towards the sun it is brighter.
uniform vec3 glow=vec3(0.);
uniform vec2 sun_way=vec2(1.,0.);
uniform float lamps=1.;
// The car in it: where its nose is and which way it points, how strongly the fog lamps burn
// and how much a high beam blinds.
uniform vec2 nose=vec2(0.);
uniform vec2 way=vec2(0.,-1.);
uniform float low_lamp=0.;
uniform float glare=0.;
// Houses one looks into: middle and half their size, then turn and between which heights.
const int ROOMS=4;
uniform int rooms=0;
uniform vec4 room[ROOMS];
uniform vec3 room_at[ROOMS];
// The line of sight of a dot in the world, from where the camera begins to see to where it ends.
varying vec3 from_;
varying vec3 to_;
void vertex(){
	POSITION=vec4(VERTEX.xy,1.,1.);
	vec4 a=INV_PROJECTION_MATRIX*vec4(VERTEX.xy,-1.,1.);
	vec4 b=INV_PROJECTION_MATRIX*vec4(VERTEX.xy,1.,1.);
	from_=(INV_VIEW_MATRIX*vec4(a.xyz/a.w,1.)).xyz;
	to_=(INV_VIEW_MATRIX*vec4(b.xyz/b.w,1.)).xyz;
}
// Five pictures are read for a dot, not more: its depth, the lie of the land, the grain on the
// ground and one sheet each low and high in the fog. The phone draws this over all it shows.
void fragment(){
	// The camera sees without perspective, so depth runs evenly along the line.
	vec3 p=mix(from_,to_,texture(depth_,SCREEN_UV).r);
	// The way back up to the camera, for one metre of height.
	vec3 up=INV_VIEW_MATRIX[2].xyz;
	up/=max(up.y,.2);
	vec4 here=texture(lie,p.xz/lie_span);
	vec3 fine=texture(grains,p.xz*vec2(.0275,.0310)-drift*.021).rgb;
	// Its upper edge is ragged where it meets a slope.
	float level=here.r+base+(fine.r-.5)*high;
	float thin=1.;
	for(int i=0;i<rooms;i++){
		if(p.y<room_at[i].y-.4||p.y>room_at[i].z)continue;
		vec2 d=p.xz-room[i].xy;
		float c=cos(room_at[i].x);
		float s=sin(room_at[i].x);
		vec2 q=abs(vec2(d.x*c+d.y*s,d.y*c-d.x*s))-room[i].zw;
		if(max(q.x,q.y)<.05)thin=0.;
	}
	vec2 rel=p.xz-eye.xz;
	float far=length(rel);
	// Four layers from the ground up, each where the line of sight meets it. What lies under the
	// level of a valley floor lies on the ground itself.
	const vec4 STEP=vec4(.225,.675,1.125,1.575);
	const vec4 LESS=vec4(.772,.460,.274,.163);
	vec4 over=level+STEP*high-p.y;
	vec2 lower=p.xz+up.xz*max(over.x,0.);
	vec2 upper=p.xz+up.xz*max(over.w,0.);
	vec3 one=texture(grains,lower*vec2(.0105,.0121)-drift*.0105).rgb;
	vec3 two=texture(grains,upper*vec2(.0105,.0121)-drift*.0170+.37).rgb;
	// Near him he sees through all of it. Uneven, so that no ring is seen around him.
	float seen=far*mix(.52,1.5,.3*fine.g+.7*one.g);
	float close_=mix(.3,1.,smoothstep(0.,free_*3.2,seen));
	vec4 n=.68*mix(vec4(one.g),vec4(two.g),vec4(0.,.35,.65,1.))+.32*vec4(fine.b,fine.b,two.r,two.r);
	n=mix(vec4(1.),smoothstep(.36,.66,n)*1.45,banks);
	float sum=dot(n*LESS,clamp(over/(.6*high),0.,1.));
	// In a hollow the line runs further through it.
	sum*=1.+clamp((level-p.y)/high,0.,2.5)*.6;
	// It never closes altogether: what stands in it can still be made out.
	float tau=low*here.g*sum;
	tau=1.3*(1.-exp(-tau/1.3))*close_;
	float wide=mix(.5,1.5,two.g);
	// High up the air is clearer.
	float air=exp(-max(p.y-level-2.,0.)/9.);
	float past=max(seen-free_*.3,0.);
	tau+=haze*past*past/(past+free_*1.1)*wide*(.35+.65*air);
	if(blind>.001){
		float gust=texture(grains,p.xz*vec2(.021,.063)-drift*.23).g;
		tau+=blind*(.18+.13*max(far-free_*.7,0.))*(.45+1.1*gust);
	}
	// At night it takes less than it does by day: what a lamp lights must stay to be seen.
	tau*=thin*mix(1.,.5,dark);
	vec3 col=tint+glow*(.35+.65*clamp(dot(rel,sun_way)/max(far,.01),0.,1.)*smoothstep(0.,14.,far));
	if(low_lamp+glare>.01){
		vec2 from_nose=p.xz-nose;
		float ahead=dot(from_nose,way);
		float side=abs(dot(from_nose,vec2(-way.y,way.x)))/(max(ahead,0.)+1.2);
		// Fog lamps shine in under it; a high beam lights the fog itself.
		float cone=(1.-smoothstep(.5,1.35,side))*smoothstep(-.6,.6,ahead)*low_lamp;
		tau*=1.-.5*cone*(1.-smoothstep(5.,15.,ahead));
		col+=vec3(.1,.07,.02)*cone*(1.-smoothstep(2.,9.,ahead));
		float white=(1.-smoothstep(.2,.7,side))*smoothstep(-.3,.8,ahead)*(1.-smoothstep(8.,22.,ahead))*glare;
		tau*=1.+.6*white;
		col=mix(col,vec3(.9,.87,.78),.45*white);
	}
	float a=1.-exp(-tau);
	vec3 lit=vec3(0.);
	if(dark>.001&&thin>0.){
		// Lamps show in it as a body of light, a little above the ground.
		float wet=1.-exp(-(low*here.g*1.2+haze*9.+blind*.5));
		vec3 q=p+up*max(here.r+base+.55-p.y,.12);
		lit=beams(q,vec3(0.,1.,0.),0.)*wet*lamps*(.55+.75*fine.b);
		// Never brighter than what it comes from, and red only faintly so.
		lit=mix(lit,vec3(dot(lit,vec3(.3,.5,.2))),.4*step(lit.r,lit.g*2.5));
		lit=lit/(1.+1.6*max(lit.r,max(lit.g,lit.b)))*mix(.26,1.,clamp(lit.g/max(lit.r,.001)*1.4,0.,1.));
	}
	ALBEDO=col*a+lit;
	ALPHA=min(a*.985,.96);
}
