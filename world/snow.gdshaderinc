// Snow lying on the ground in cm, for thirteen bands of cold (world/climate.gd). The same
// steps as banded() and covered() in world/land.gd, which the tyres and the walker use.
uniform float snow_depth[13];
// The same for what trees hold, and the cold at which it freezes just now: below that it thaws.
uniform float snow_crown[13];
uniform float thaw_line=-999.;
float crown_at(float chill){
	float x=clamp((chill-75.)/50.,0.,12.);
	int i=int(min(x,11.));
	return mix(snow_crown[i],snow_crown[i+1],x-float(i));
}
// 0 in frost, 1 when it melts fast.
float thawing(float chill){return smoothstep(-6.,70.,thaw_line-chill);}
float snow_at(float chill){
	float x=clamp((chill-75.)/50.,0.,12.);
	int i=int(min(x,11.));
	return mix(snow_depth[i],snow_depth[i+1],x-float(i));
}
// Thin snow lies in patches: `ragged` is noise around 0, at most a quarter either way.
float snow_cover(float depth,float ragged){
	float k=min(depth*.25,1.);
	return smoothstep(.25,.75,k+ragged*min(1.,k*2.));
}
