// A puff of dust, smoke, spray or powder is written down once, when it comes into being
// (drive/cloud.gd), in place of the matrix of its instance: where, which way, when, for how
// long, how large, how thick, a random value and what it is made of. All that it does later
// follows from the time and is worked out here.
uniform float now=0.;
// Its middle, size, age from 0 to 1 and thickness. False once it is gone.
bool puff_at(mat4 m,out vec3 p,out vec3 from,out float size,out float age,out float power){
	float t=now-m[3].x;
	age=t/max(m[3].y,.001);
	from=vec3(m[0].x,m[1].x,m[2].x);
	p=from;
	size=0.;
	power=0.;
	if(age>=1. || age<0. || m[0].z<=0.)return false;
	size=(.74+3.74*sqrt(age)+2.86*age)*m[0].z;
	float what=m[3].z;
	p+=vec3(m[0].y,m[1].y,m[2].y)*(1.-exp(-t*2.9))*.34+vec3(.61,0.,-.16)*t*age;
	float up=sin(age*3.14159265);
	p.y+=.156*size+.45*age+(what>.99?.21:what*.9)*up;
	if(what>.66 && what<.75)p.y-=.5*up;
	// Bir anda belirmez; yoksa tekerin dibi titrer.
	power=m[1].z*pow(1.-age,1.18)*smoothstep(0.,.09,t);
	return true;
}
