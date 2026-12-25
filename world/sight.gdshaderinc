// What he sees from where he stands inside a house (life/sight.gd). With sight.z at 0 (he is
// outdoors) nothing here runs.
// His eye on the ground, how much of all this applies, and the turn of the house.
uniform vec4 sight=vec4(0.);
// Middle of the house and half its size.
uniform vec4 sight_house=vec4(0.,0.,1.,1.);
// How far he looks round yet: grows when he comes in or to another floor.
uniform float sight_reach=99.;
// One over the distance to the nearest wall, once around him. Between two directions this runs
// straight along a wall, so the wall never darkens itself.
uniform sampler2D sight_walls : filter_linear, repeat_enable;
// The rooms of this floor: how well he knows each.
uniform sampler2D sight_rooms : filter_nearest, repeat_disable;
const float RECALLED=.36;
const float ABROAD=.6;

vec2 sight_own(vec2 p){
	float c=cos(sight.w);
	float s=sin(sight.w);
	return vec2(p.x*c+p.y*s,p.y*c-p.x*s);
}
// 1 where nothing stands between here and his eye.
float in_sight(vec2 p){
	vec2 d=sight_own(p-sight.xy);
	float far=length(d);
	float wall=texture(sight_walls,vec2(atan(d.y,d.x)/6.2831853+.5/512.,.5)).r;
	float hid=smoothstep(.0,.13,far-1./max(wall,.001));
	return (1.-hid*smoothstep(.2,.5,far))*(1.-smoothstep(sight_reach-1.2,sight_reach,far));
}
float recalled(vec2 p){
	vec2 q=sight_own(p-sight_house.xy);
	// Beyond the walls the land goes on, and one knows it does.
	if(max(abs(q.x)-sight_house.z,abs(q.y)-sight_house.w)>-.2)return -1.;
	return texture(sight_rooms,q/sight_house.zw*.5+.5).r;
}
// What is left of the light on something at p.
float sight_light(vec2 p){
	if(sight.z<=0.)return 1.;
	float back=recalled(p);
	return mix(1.,mix(back<0.?ABROAD:back*RECALLED,1.,in_sight(p)),sight.z);
}
// How much of somebody who stands at p is to be seen, and which dots of him are not.
float body_shown(vec2 p){
	vec2 d=p-sight.xy;
	vec2 side=vec2(-d.y,d.x)/max(length(d),.01)*.22;
	float a=max(in_sight(p),.5*(in_sight(p+side)+in_sight(p-side)));
	// Whoever is in the house with him is hidden from the first moment.
	return mix(1.,smoothstep(.1,.75,a),recalled(p)<0.||sight.z<=0.?sight.z:1.);
}
const float VEIL[16]=float[16](0.,8.,2.,10.,12.,4.,14.,6.,3.,11.,1.,9.,15.,7.,13.,5.);
bool veiled(float shown,vec2 pixel){
	return shown<(VEIL[(int(pixel.y)&3)*4+(int(pixel.x)&3)]+.5)/16.;
}
