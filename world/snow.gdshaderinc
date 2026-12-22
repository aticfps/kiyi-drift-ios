// Snow lying on the ground in cm, for thirteen bands of cold (world/climate.gd). The same
// steps as banded() and covered() in world/land.gd, which the tyres and the walker use.
uniform float snow_depth[13];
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
