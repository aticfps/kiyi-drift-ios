shader_type canvas_item;
render_mode unshaded;
// One view of the opening: a still of the game's own world, laid on whole pixels, with rain,
// mist and lamps that blink, fail and go out.
uniform sampler2D scene:filter_nearest,repeat_disable;
// Colour of what shines; in the alpha when it does: 1 always, less for the others.
uniform sampler2D lamps:filter_nearest,repeat_disable;
uniform float clock=0.;
// 0..1 through this view.
uniform float through=0.;
uniform float light=1.;
// How much of the picture is seen, and where its left edge lies, in its own pixels.
uniform vec2 span=vec2(620.,286.);
uniform float left=0.;
uniform float flash=0.;
uniform float rain=1.;
uniform float mist=1.;
const vec2 SIZE=vec2(850.,286.);
float hash(vec2 p){
	p=fract(p*vec2(.1031,.1030));
	p+=dot(p,p.yx+33.33);
	return fract((p.x+p.y)*p.x);
}
float noise(vec2 p){
	vec2 i=floor(p);
	vec2 f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),mix(hash(i+vec2(0.,1.)),hash(i+vec2(1.,1.)),f.x),f.y);
}
// Streaks in columns that slant a little; every column has its own pace.
float drops(vec2 cell,float wide,float pace,float share,float len){
	cell.x+=floor(cell.y*.16);
	float column=floor(cell.x/wide);
	float h=hash(vec2(column,wide));
	if(mod(cell.x,wide)>=1.||h>share)return 0.;
	float y=fract((cell.y/SIZE.y)-clock*pace*(.85+.3*h)+h*37.);
	return smoothstep(1.-len,1.,y);
}
void fragment(){
	vec2 cell=floor(vec2(UV.x*span.x+floor(left),UV.y*span.y+(SIZE.y-span.y)*.5));
	vec2 uv=(cell+.5)/SIZE;
	vec3 col=texture(scene,uv).rgb;
	vec4 lamp=texture(lamps,uv);
	float kind=(1.-lamp.a)*255./160.;
	float power=1.;
	if(kind>.45){
		// Goes out in its turn, with a last flicker.
		float end=(kind-.5)*1.35+.12;
		power=1.-smoothstep(end,end+.015,through);
		if(abs(through-end)<.05)power*=step(.45,hash(vec2(floor(clock*17.),floor(kind*50.))));
	}else if(kind>.05){
		float beat=fract(clock*.82+kind*2.7);
		power=.12+.88*smoothstep(0.,.08,beat)*(1.-smoothstep(.42,.56,beat));
	}
	col+=lamp.rgb*power*(1.-col*.4);
	// Banks of mist go by.
	float bank=noise(cell*vec2(.011,.021)+vec2(clock*.16,clock*.02))*.65+noise(cell*vec2(.03,.05)+vec2(clock*.3,0.))*.35;
	col=mix(col,vec3(.17,.2,.215),.42*mist*smoothstep(.42,.95,bank));
	float wet=drops(cell,7.,1.9,.62,.055)*.17+drops(cell+vec2(3.,0.),11.,2.7,.7,.09)*.2;
	col+=vec3(.62,.72,.8)*wet*rain*(.55+.45*dot(lamp.rgb,vec3(1.)));
	col*=1.+flash*2.6;
	col+=vec3(.05,.065,.09)*flash;
	// Old film: a breath of grain on whole pixels.
	col+=(hash(cell+floor(clock*12.)*7.3)-.5)*.022;
	COLOR=vec4(col*light,1.);
}
