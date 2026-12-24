// Ground a wildfire went over (life/blaze.gd): x how black it still is, y how it glows.
uniform sampler2D scorch : filter_linear, repeat_disable;
// Corner on the map and width in metres, width 0 while nothing near has burnt.
uniform vec3 scorch_at=vec3(0.);
vec2 burnt_at(vec2 p){
	if(scorch_at.z<=0.)return vec2(0.);
	vec2 uv=(p-scorch_at.xy)/scorch_at.z;
	if(min(uv.x,uv.y)<=0.||max(uv.x,uv.y)>=1.)return vec2(0.);
	return textureLod(scorch,uv,0.).rg;
}
