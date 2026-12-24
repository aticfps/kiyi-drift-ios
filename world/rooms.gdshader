shader_type spatial;
render_mode cull_disabled, specular_disabled, ambient_light_disabled;
#include "res://world/light.gdshaderinc"
#include "res://world/peek.gdshaderinc"
// The inside of a house one stands in (world/rooms.gd). Walls between the eye and the walker
// are cut low, so the room lies open; the cut shows dark.
// Height of the floor in view, and how far up things are drawn.
uniform float ground=0.;
uniform float ceiling=3.;
// Seen from outside, over walls sawn off at this height (world/cutaway.gd); 0 for inside.
uniform float stub=0.;
// 1 for boards and curtains of a house seen from outside: nothing gives way.
uniform float whole=0.;
uniform sampler2D weathering : repeat_enable, filter_linear_mipmap;
varying vec2 glow;
void vertex(){
	pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	glow=UV2;
}
void fragment(){
	if(!IN_SHADOW_PASS && abs(NORMAL.z)<.004)discard;
	float finish=glow.y;
	bool wall=finish>9.5;
	if(wall)finish-=10.;
	float up=pos.y-ground;
	if(up>ceiling || (stub>0. && up>stub))discard;
	vec3 c=clamp(COLOR.rgb,0.,1.);
	if(wall){
		vec2 eye=normalize(toward.xz);
		float ahead=dot(pos.xz-seek.xz,eye);
		float keep=stub>0.?stub:whole>.5?99.:mix(2.6,.34,smoothstep(-1.5,.1,ahead));
		if(up>keep)discard;
		// Inside of the cut wall.
		if(!FRONT_FACING)c=vec3(.13,.12,.11);
		else if(up>keep-.05)c=vec3(.2,.185,.165);
	}
	float fade=1.-smoothstep(.1,.4,length(fwidth(UV)));
	if(finish>.5 && finish<1.5){
		vec2 board=UV*vec2(.55,7.);
		board.x+=.37*mod(floor(board.y),3.);
		float seam=smoothstep(.43,.5,abs(fract(board.y)-.5));
		float tone=fract(sin(dot(floor(board),vec2(12.99,78.23)))*43758.5);
		c*=.9+.18*tone-.22*seam*fade;
	}else if(finish>1.5 && finish<2.5){
		vec2 tile=abs(fract(UV*(wall?5.:2.6))-.5);
		float seam=smoothstep(.44,.5,max(tile.x,tile.y));
		if(!wall || up<1.35)c*=1.-.2*seam*fade;
		if(wall && up<1.35)c=mix(c,vec3(.83,.86,.85),.45);
	}else if(finish>4.5){
		vec2 slab=abs(fract(UV*1.25)-.5);
		c*=1.-.14*smoothstep(.46,.5,max(slab.x,slab.y))*fade;
	}
	vec3 stain=texture(weathering,(pos.xz+pos.yy)*.05).rgb;
	vec3 fleck=texture(weathering,(pos.xz+pos.yy*1.3)*.31).rgb;
	c*=.86+.2*stain.r+.1*(fleck.g-.5);
	if(wall && finish<.5)c*=1.-.24*smoothstep(.56,.75,stain.b);
	// Nobody is in there: dimmer than the street, so the eye stays with the walker.
	if(stub>0.)c=mix(c,vec3(dot(c,vec3(.3,.56,.14))),.25)*.7;
	ALBEDO=c;
	// Daylight from the windows, and the windows themselves.
	if(finish>2.5 && finish<3.5){
		ALBEDO=c*.25;
		EMISSION=c*daylight*1.05;
	}else EMISSION=c*daylight*clamp(glow.x,0.,2.)*vec3(.62,.6,.55);
}
