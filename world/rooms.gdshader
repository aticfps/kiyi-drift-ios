shader_type spatial;
render_mode cull_disabled, specular_disabled, ambient_light_disabled;
#define ROOM
#include "res://world/light.gdshaderinc"
#include "res://world/peek.gdshaderinc"
// The inside of a house one stands in (world/rooms.gd). Walls before what the walker sees
// are cut low, so the room lies open; the cut shows dark.
// Height of the floor in view, and how far up things are drawn.
uniform float ground=0.;
uniform float ceiling=3.;
// The stairs leading up from here (left, back, right, front in the house's frame) and how much
// of them is drawn: they lie right over those one goes down by, and before the landing.
uniform vec4 flight=vec4(0.);
uniform float flight_high=9.;
// Seen from outside, over walls sawn off at this height (world/cutaway.gd); 0 for inside.
uniform float stub=0.;
// 1 for boards and curtains of a house seen from outside: nothing gives way.
uniform float whole=0.;
// At least so much of a door is seen while he has his hand on it.
uniform float handy=0.;
// 1 for rooms: seen from outside, only those he knows show what is in them.
uniform float recalls=0.;
uniform sampler2D weathering : repeat_enable, filter_linear_mipmap;
// Seen through its open door from the street: middle of the house and half its size, which way it
// is turned, and the door the light falls in by (w: how much of it). The outer walls are drawn by
// the house itself (world/house.gdshader).
uniform vec4 shell=vec4(0.);
uniform vec2 shell_way=vec2(1.,0.);
// The sides of that opening stay: across, half as wide.
uniform vec2 shell_door=vec2(0.);
uniform vec4 door_light=vec4(0.);
// How much of the light of a room lies on a thing that may also stand in the street.
uniform float indoors=1.;
varying vec2 glow;
// How high the walls of this storey are.
uniform float head=2.5;
// How high each stretch of wall stands, 1 for all of it (life/sight.gd).
uniform sampler2D sight_high : filter_nearest, repeat_disable;
varying flat float tall;
void vertex(){
	pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	glow=UV2;
	tall=stub<=0.&&whole<=.5?texelFetch(sight_high,ivec2(int(COLOR.a*255.+.5),0),0).r:1.;
}
void fragment(){
	if(!IN_SHADOW_PASS && abs(NORMAL.z)<.004)discard;
	float finish=glow.y;
	bool wall=finish>9.5;
	bool rim=false;
	if(wall)finish-=10.;
	float up=pos.y-ground;
	if(up>ceiling || (stub>0. && up>stub))discard;
	if(shell.z>0. && wall){
		vec2 out_=pos.xz-shell.xy;
		out_=vec2(out_.x*shell_way.x+out_.y*shell_way.y,out_.y*shell_way.x-out_.x*shell_way.y);
		if(max(abs(out_.x)-shell.z,abs(out_.y)-shell.w)>-.2 && (up>2.07||out_.y<0.||abs(out_.x-shell_door.x)>shell_door.y))discard;
	}
	if(flight_high<4.&&!wall){
		vec2 own=sight_own(pos.xz-sight_house.xy);
		vec2 deep=min(own-flight.xy,flight.zw-own);
		// The rail round the opening stays.
		if(min(deep.x,deep.y)>-.05&&up>max(flight_high,deep.x>.04?.02:1.))discard;
	}
	vec3 c=clamp(COLOR.rgb,0.,1.);
	// What hangs on a wall goes with it.
	if(wall||tall<1.){
		// Sawn off for one who stands outside; they rise to the ceiling as he comes in.
		float keep=stub>0.?stub:whole>.5?99.:mix(1.1,mix(.34,head+.1,tall),sight.z);
		if(handy>0.)keep=max(keep,min(handy,head));
		if(up>keep)discard;
		rim=wall&&(up>min(keep,head)-.05||!FRONT_FACING);
		// Inside of the cut wall.
		if(wall&&!FRONT_FACING)c=vec3(.13,.12,.11);
		else if(rim)c=vec3(.2,.185,.165);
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
	float left=stub>0.?1.:recalls>.5?1.-sight.z:0.;
	c=mix(c,vec3(dot(c,vec3(.3,.56,.14))),.25*left)*(1.-.3*left);
	// Walls belong to the room they face.
	vec3 way=(INV_VIEW_MATRIX*vec4(NORMAL,0.)).xyz*(FRONT_FACING?1.:-1.);
	vec2 here=pos.xz+way.xz*(wall?.1:.03);
	float seen=1.;
	if(recalls>.5)seen=max(.035,recalled(here));
	float doorlit=door_light.w>0.?door_light.w*(1.-smoothstep(.4,door_light.z,length(pos.xz-door_light.xy))):0.;
	seen=max(seen,doorlit);
	if(sight.z>0.)seen=mix(seen,max(.035,mix(max(recalled(here),0.)*RECALLED,1.,in_sight(here))),sight.z);
	// Furniture he knows nothing of does not stand out black before a room he sees.
	if(!wall&&stub<=0.&&up>.3&&sight.z>.5&&seen<.06)discard;
	// The street side of a house is no secret.
	bool street=wall&&!rim&&sight.z>0.&&recalled(here)<0.;
	if(street)seen=mix(1.,.5,sight.z);
	if(rim){
		// The line itself is paler the less he knows of what lies beside it.
		seen=recalls>.5?recalled(here):1.;
		if(sight.z>0.)seen=mix(seen,max(max(recalled(here),0.)*RECALLED,in_sight(here)),sight.z);
		c=mix(vec3(.34,.355,.4),c,clamp(seen,0.,1.));
	}else c=mix(vec3(dot(c,vec3(.3,.56,.14)))*vec3(.9,.97,1.1),c,smoothstep(.2,.8,seen))*seen;
	ALBEDO=c;
	// Daylight from the windows, and the windows themselves.
	if(finish>2.5 && finish<3.5){
		ALBEDO=c*.25;
		EMISSION=street?vec3(0.):c*daylight*1.05;
	}else EMISSION=c*daylight*(clamp(glow.x,0.,2.)*indoors*vec3(.62,.6,.55)+.3*doorlit);
}
