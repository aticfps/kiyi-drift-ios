// What is woven into a cloth or printed on it, for the living and the dead (life/figure.gd
// WEAVE). Everything is wide enough to be seen from above: a hand's breadth at least.
vec3 woven(vec3 c,int w,vec3 p){
	float bright=dot(c,vec3(.33));
	vec3 other=bright>.42?c*.5:mix(c,vec3(.9,.87,.8),.7);
	if(w==1)return mix(c,other,step(.55,fract(p.y*7.5)));
	if(w==2){
		// Lumberjack's check.
		float a=step(.5,fract(p.y*7.));
		float b=step(.5,fract((p.x+p.z)*7.));
		return c*(1.18-.36*a-.36*b);
	}
	if(w==3){
		// Woodland: earth and dark green in blots.
		float a=sin(p.x*29.+2.*sin(p.y*17.))+sin(p.y*25.+2.*sin(p.z*21.+p.x*9.));
		return a>.75?c*.52:(a<-.8?mix(c,vec3(.55,.47,.33),.75):c);
	}
	if(w==4){
		// A knitted band across the chest.
		float in_=step(1.2,p.y)*step(p.y,1.34);
		float zig=step(abs(fract((p.x+p.z)*8.)-.5)*.1,abs(p.y-1.27)*.8-.004);
		return mix(c,other,in_*zig);
	}
	if(w==5){
		// Bands that throw the light back.
		float band=step(abs(p.y-1.05),.03)+step(abs(p.y-1.2),.03)+step(1.23,p.y)*step(abs(abs(p.x)-.1),.024);
		return mix(c,vec3(.95,.95,.88),min(1.,band));
	}
	// Blue cloth gone pale over the thighs.
	if(w==6)return mix(c,c*1.45+.05,(1.-smoothstep(.06,.2,abs(p.y-.66)))*smoothstep(.03,-.05,p.z));
	if(w==7)return mix(c,vec3(.9,.88,.82),step(abs(p.z),.026)*step(.12,abs(p.x)));
	return c;
}
