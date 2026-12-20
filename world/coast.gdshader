shader_type spatial;
render_mode cull_disabled, specular_disabled, ambient_light_disabled;
uniform sampler2D grains : repeat_enable, filter_linear_mipmap;
varying vec3 pos;
varying vec3 norm;
void vertex(){
	pos=VERTEX;
	norm=NORMAL;
}
void fragment(){
	vec2 p=pos.xz;
	vec3 broad=texture(grains,p*0.018).rgb;
	vec3 fine=texture(grains,p*0.116).rgb;
	float d=UV.x;
	float t=TIME;
	float surge=0.58*sin(t*1.34+p.x*.31+0.7*sin(.75*p.x))+0.27*sin(t*2.34-p.x*0.76)+0.54*(broad.g-.5);
	float depth=surge-d;
	float wet=1.0-smoothstep(0.,2.3,d+0.25*surge+0.35*fine.r);
	float sandlight=clamp(.51+.34*(broad.r-.5)+.10*(fine.r-.5)+.17*(fine.b-.5)+.05*(broad.b-.5),0.,1.);
	vec3 sand=mix(vec3(.829,.616,.371),vec3(1.075,.865,.607),sandlight);
	float road=abs(p.x+.31*(p.y-64.)+0.6*(broad.r-0.5));
	float trail=abs(p.y-70.-0.28*p.x+.56*(broad.r-.5));
	float lane=min(road,trail);
	float path=(1.-smoothstep(3.2,6.8,lane+0.9*(fine.r-.5)))*smoothstep(43.,66.,p.y);
	float furrow=pow(abs(cos(lane*3.39)),24.)*.55+pow(abs(cos(lane*4.02)),32.)*.45;
	sand+=path*(.092+0.083*(broad.r-.5)-.062*furrow);
	float ridge=sin(p.x*15.+p.y*6.+15.*fine.r+6.*broad.r);
	sand+=.0026*ridge*(1.-path);
	sand=mix(sand,vec3(.83,.61,.38)+.09*(fine.g-.5),wet*.79);
	vec3 col=sand;
	if(d<1.45){
		vec2 flow=vec2(.005*t,-.013*t);
		vec3 a=texture(grains,p*vec2(.097,.178)+flow).rgb;
		vec3 b=texture(grains,p*vec2(.123,.198)-flow.yx).rgb;
		float n=a.r+b.r-1.;
		float k=depth+.84*n+1.4*(broad.r-.5);
		vec3 sea=mix(vec3(.835,.782,.55),vec3(.511,.719,.648),smoothstep(-1.,7.2,k));
		sea=mix(sea,vec3(.201,.355,.434),smoothstep(4.,21.,k+1.5*broad.r));
		sea=mix(sea,vec3(.063,.211,.315),smoothstep(19.,43.,k));
		sea+=.084*n+.05*(broad.g-.5)+.047*(a.g+b.g-1.);
		col=mix(sand,sea,smoothstep(-.15,1.55,depth+.18*n));
		float edge=abs(depth-.32+.41*n);
		float foam=(1.-smoothstep(.04,1.1,edge))*(.48+.6*a.r+.35*b.r);
		float lace=smoothstep(.924,1.17,foam+.74*(a.g+b.g-1.)+.38*(fine.g-.5));
		float back=(1.-smoothstep(.05,.19,abs(depth-1.35+n*1.1)))*smoothstep(.51,.83,b.g);
		col=mix(col,vec3(1.19,1.13,.98),clamp(lace+back*.54,0.,1.));
		vec2 rip=p*vec2(.27,.52);
		float shine=texture(grains,rip+flow*1.58).g*.73+texture(grains,rip*.82-flow.yx).g*.27+.083*n;
		float sx=(SCREEN_UV.x-.47)*2.;
		float glint=smoothstep(.637+sx*sx*.126,.786+sx*sx*.156,shine);
		col+=smoothstep(.3,3.,depth)*glint*vec3(.89,.85,.79);
	}
	ALBEDO=col;
}
void light(){
	float ndl=dot(NORMAL,LIGHT);
	float br=clamp(.987+(ndl-.692)*.77,.46,1.18);
	vec3 shadow=mix(vec3(.311,.271,.249),vec3(1.),ATTENUATION);
	DIFFUSE_LIGHT+=br*shadow;
}
