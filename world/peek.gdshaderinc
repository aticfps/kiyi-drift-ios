// Whatever stands between the walker and the camera opens up around him in a screen of
// single pixels. seek: his chest and the radius, 0 for off; toward: the way to the camera.
uniform vec4 seek=vec4(0.);
uniform vec3 toward=vec3(0.,1.,0.);
const float SCREEN[16]=float[16](0.,8.,2.,10.,12.,4.,14.,6.,3.,11.,1.,9.,15.,7.,13.,5.);
// from: how near to him it starts. Below 0 also takes the crown he is standing in.
bool opened(vec3 p,vec2 pixel,float from){
	if(seek.w<=0.)return false;
	vec3 d=p-seek.xyz;
	float ahead=dot(d,toward);
	if(ahead<from)return false;
	float r=length(d-toward*ahead)/seek.w;
	if(r>=1.)return false;
	int cell=(int(pixel.y)&3)*4+(int(pixel.x)&3);
	return smoothstep(.45,1.,r)<=(SCREEN[cell]+.5)/16.;
}
// A trunk or a rock right before him: closer than the above, and only as wide as he is.
bool close_by(vec3 p,vec2 pixel){
	if(seek.w<=0.)return false;
	vec3 d=p-seek.xyz;
	float ahead=dot(d,toward);
	if(ahead<.22)return false;
	float r=length(d-toward*ahead);
	if(r>=1.05)return false;
	int cell=(int(pixel.y)&3)*4+(int(pixel.x)&3);
	return smoothstep(.5,1.05,r)<=(SCREEN[cell]+.5)/16.;
}
