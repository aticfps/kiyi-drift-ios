shader_type spatial;
render_mode unshaded, cull_front, depth_draw_never, shadows_disabled, fog_disabled;
// Takip kamerasının göğü: güneş, ay, yıldızlar, bulut ve ufuktaki silüet. Hepsi yöne bakılarak
// tek çizimde boyanır; uzakta hiçbir ağ yoktur.
uniform sampler2D grains : repeat_enable, filter_linear;
uniform vec3 haze=vec3(.7,.76,.8);
uniform vec3 zenith=vec3(.3,.5,.74);
uniform vec3 light=vec3(1.);
uniform vec3 sun_at=vec3(0.,.7,-.7);
uniform float cloud=0.;
uniform float night=0.;
// Yağış ve sis: silüeti ve bulutu siler.
uniform float shut=0.;
uniform float drift=0.;
uniform float white=0.;
uniform float seed_=0.;
uniform float sea=0.;
// 0 deniz, 1 dağ, 2 şehir, 3 orman, 4 çöl, 5 alçak tepeler, 6 liman ve fabrika.
uniform int edge=5;
varying vec3 way;
float dice(float n){return fract(sin(n*12.9898+seed_*3.17)*43758.5453);}
void vertex(){way=VERTEX;}
// Yönün çevresinde n parça; aralarda yumuşak.
float roll(float turn,float n){
	float x=turn*n;
	float i=floor(x);
	float t=fract(x);
	return mix(dice(mod(i,n)+n*7.),dice(mod(i+1.,n)+n*7.),t*t*(3.-2.*t));
}
float sharp(float turn,float n){
	float x=turn*n;
	float i=floor(x);
	return mix(dice(mod(i,n)+n*5.),dice(mod(i+1.,n)+n*5.),fract(x));
}
// Silüetin bu yöndeki yüksekliği; k: 0 arkadaki, 1 öndeki kat.
float high(float turn,float k,out float lit){
	lit=0.;
	turn=fract(turn+k*.37);
	if(edge==1)return (.035+.17*pow(sharp(turn,17.),1.4)+.06*sharp(turn,53.)+.02*sharp(turn,161.))*mix(1.,.42,k);
	if(edge==2){
		float n=mix(150.,96.,k);
		float i=floor(turn*n);
		float h=.02+.13*pow(dice(i+k*31.),2.2)*(.35+roll(turn,9.));
		lit=dice(i*3.+k*17.);
		return h*mix(1.,.7,k);
	}
	if(edge==3)return .018+.03*roll(turn,13.)*mix(1.6,.8,k)+.014*sharp(turn,mix(420.,260.,k));
	if(edge==4){
		float m=roll(turn,mix(14.,9.,k));
		return .008+(.055*smoothstep(.5,.6,m)+.03*smoothstep(.72,.78,m))*mix(1.,.6,k)+.006*sharp(turn,90.);
	}
	if(edge==6){
		float n=mix(110.,70.,k);
		float i=floor(turn*n);
		float t=fract(turn*n);
		float a=dice(i+k*13.);
		float h=.016+.03*a*a;
		// Bacalar ve vinçler.
		if(a>.86 && t<.22)h=.1+.05*dice(i+5.);
		lit=step(.86,a);
		return h;
	}
	if(edge==0)return .002+.016*smoothstep(.62,.8,roll(turn,8.))*k;
	return .012+.034*roll(turn,mix(19.,11.,k))+.005*sharp(turn,130.);
}
void fragment(){
	vec3 d=normalize(way);
	float up=d.y;
	float turn=atan(d.z,d.x)/6.2831853+.5;
	vec3 col=mix(haze,zenith,smoothstep(-.01,.5,up));
	float near_sun=max(dot(d,sun_at),0.);
	float low=1.-smoothstep(.0,.35,abs(sun_at.y));
	col+=vec3(.34,.13,.02)*light*pow(near_sun,6.)*(.35+.9*low)*(1.-night)*(1.-cloud*.85);
	if(up>.0){
		// Yıldızlar: gök karelere bölünür, bazısında bir nokta yanar.
		if(night>.05){
			vec2 q=vec2(turn*620.,up*98.);
			vec2 c=floor(q);
			float s=fract(sin(dot(c,vec2(12.9898,78.233)))*43758.5453);
			vec2 off=abs(fract(q)-.5);
			col+=vec3(.85,.9,1.)*step(.988,s)*step(max(off.x,off.y),.2)*(.35+.65*fract(s*91.))*night*(1.-cloud)*smoothstep(.02,.16,up);
			vec3 moon=normalize(vec3(-.55,.42,-.72));
			float m=dot(d,moon);
			float disc=smoothstep(.99885,.99895,m)*(1.-smoothstep(.9990,.9992,dot(d,normalize(moon+vec3(.018,.012,0.)))));
			col+=(vec3(.95,.93,.82)*disc+vec3(.10,.13,.2)*pow(max(m,0.),60.))*night*(1.-cloud);
		}
		float disc=smoothstep(.9982,.9985,near_sun);
		col=mix(col,vec3(1.25,1.12,.82)*mix(vec3(1.),vec3(1.,.72,.45),low),disc*(1.-smoothstep(.45,.8,cloud))*(1.-night)*step(-.02,sun_at.y));
		// Bulutlar düz bir tavana serilir; altı koyu, üstü açık iki ton.
		vec2 p=d.xz/(up+.16);
		float a=texture(grains,p*.045+vec2(drift,0.)).g*.65+texture(grains,p*.12+vec2(drift*1.6,.3)).r*.35;
		float b=texture(grains,(p+sun_at.xz*.5)*.045+vec2(drift,0.)).g*.65+texture(grains,p*.12+vec2(drift*1.6,.3)).r*.35;
		float line=mix(.62,.3,cloud);
		float there=smoothstep(line,line+.06,a)*smoothstep(.03,.16,up);
		vec3 puff=mix(light*vec3(.98,.98,1.),light*vec3(.55,.58,.64),clamp(cloud*.9+step(line+.1,b)*.28,0.,1.));
		puff=mix(puff,haze*1.12,.35);
		puff+=vec3(.3,.1,-.02)*low*pow(near_sun,3.)*(1.-cloud)*(1.-night);
		col=mix(col,puff,there*(.8-.2*cloud)*(1.-.5*night));
	}else col=haze;
	col=mix(col,haze,shut*.95);
	// Silüet: arkadaki kat ufka daha çok karışır.
	for(int i=0;i<2;i++){
		float k=float(i);
		float lit;
		float h=high(turn,k,lit);
		if(up>h || up<-.03)continue;
		vec3 body=edge==1?vec3(.33,.4,.44):(edge==2?vec3(.3,.34,.4):(edge==3?vec3(.2,.31,.22):(edge==4?vec3(.62,.42,.28):(edge==6?vec3(.33,.35,.38):vec3(.34,.42,.33)))));
		body*=light*.95;
		if(edge==1)body=mix(body,light*vec3(.92,.95,1.),smoothstep(.55,.62,up/h+.12*(sharp(turn,90.)-.5))*smoothstep(.09,.13,h)*.85);
		body=mix(body,light*vec3(.86,.9,.95),white*(edge==2||edge==6?.25:.7));
		float far=mix(.68,.46,k);
		// Dibi pusun içindedir.
		far=mix(1.,far,smoothstep(-.02,.045,up));
		vec3 c=mix(body,haze,far);
		if(edge==2 || edge==6){
			vec2 q=vec2(turn*mix(150.,96.,k)*5.,up*210.);
			float w=fract(sin(dot(floor(q),vec2(41.3,17.7))+lit*9.)*43758.5453);
			vec2 g=abs(fract(q)-.5);
			float on=step(.62,w)*step(max(g.x,g.y),.32)*step(up,h-.006);
			c+=mix(vec3(1.,.72,.36),vec3(.6,.85,1.),step(.93,w))*on*night*.62*(edge==6?.6:1.);
			if(edge==6)c+=vec3(1.,.15,.08)*lit*step(h-.006,up)*night;
		}
		col=mix(c,haze,shut*.95);
	}
	ALBEDO=max(col,vec3(0.));
}
