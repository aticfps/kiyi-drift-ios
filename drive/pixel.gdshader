shader_type canvas_item;
render_mode unshaded;
uniform sampler2D frame : hint_screen_texture, filter_linear, repeat_disable;
uniform float lines=286.;
uniform float hurt=0.;
// Lift of the shadows toward blue; let go of on a pitch dark night.
uniform float lift=1.;
// 1 through night glasses, 2 through glasses that see warmth (life/kit.gd).
uniform int sight=0;
uniform float clock=0.;
uniform vec3 haze=vec3(.8,.84,.9);
// Fixed 80-colour palette as a 32x32x32 lookup (blue slices side by side, green down).
uniform sampler2D palette:filter_nearest,repeat_disable;
// Camera position in whole texels, so the dither pattern stays on the ground.
uniform vec2 origin=vec2(0.);
const float BAYER[16]=float[16](0.,8.,2.,10.,12.,4.,14.,6.,3.,11.,1.,9.,15.,7.,13.,5.);
// Size of the 3D buffer; one texel per render pixel.
uniform vec2 grid=vec2(640.,307.);
// How pitch dark it is, 0..1: then no dot may shine on its own.
uniform float still=0.;
const float NIGHT_TOP=.15;
bool unlit(vec2 at){return dot(texture(frame,at).rgb,vec3(.24,.66,.1))<NIGHT_TOP;}
// On an iPhone the slivers of walls seen from their edge shine at night, as bright as at dusk,
// one or two dots at a time (Build 24 and 25). Whatever makes them: a dot that is lit while
// it is dark within two dots of it on all four sides belongs to nothing. Eyes and lamps are
// yellow or amber and stay.
bool speck(vec2 uv,vec2 d,vec3 c){
	float top=max(max(c.r,c.g),c.b);
	if(dot(c,vec3(.24,.66,.1))<NIGHT_TOP+.04 && top<.3)return false;
	if(min(c.r,c.g)>.5*top && c.b<.72*top)return false;
	vec2 x=vec2(d.x,0.);
	vec2 y=vec2(0.,d.y);
	return (unlit(uv+x)||unlit(uv+2.*x))&&(unlit(uv-x)||unlit(uv-2.*x))&&(unlit(uv+y)||unlit(uv+2.*y))&&(unlit(uv-y)||unlit(uv-2.*y));
}
void fragment(){
	vec2 step_uv=1./grid;
	// It is drawn dot by dot (drive/coarse.gd); what the camera is off its grid comes later.
	vec2 rendered=SCREEN_UV;
	vec2 uv=(floor(rendered/step_uv)+.5)*step_uv;
	vec2 p=uv*2.-1.;
	// In the dark the far and near edge stay sharp: blurred, one dot would become five.
	float edge=smoothstep(.45,1.06,abs(p.y))*(1.-still);
	vec3 col=texture(frame,uv).rgb;
	if(still>.5 && speck(uv,step_uv,col)){
		vec3 a=texture(frame,uv+vec2(step_uv.x*2.,0.)).rgb;
		vec3 b=texture(frame,uv-vec2(step_uv.x*2.,0.)).rgb;
		col=min(a,b);
	}
	if(edge>.01){
		vec2 d=step_uv*edge*1.85;
		vec3 soft=texture(frame,uv+d).rgb+texture(frame,uv-d).rgb+texture(frame,uv+vec2(-d.x,d.y)).rgb+texture(frame,uv+vec2(d.x,-d.y)).rgb;
		col=mix(col,soft*.25,edge*.86);
	}
	float l=dot(col,vec3(.24,.66,.1));
	ivec2 cell=ivec2(floor(rendered/step_uv))+ivec2(int(origin.x),-int(origin.y));
	cell=ivec2(cell.x&3,cell.y&3);
	float grid4=BAYER[cell.y*4+cell.x]/16.-.47;
	if(sight>0){
		float speck=fract(sin(dot(floor(rendered/step_uv)+floor(clock*14.)*7.,vec2(12.9898,78.233)))*43758.5453);
		float rim=1.-smoothstep(.8,1.25,length(p*vec2(.86,.95)));
		if(sight==1){
			float v=clamp(l*1.5+(speck-.5)*.09+grid4*.07,0.,1.)*mix(.12,1.,rim);
			v=floor(v*12.+.5)/12.;
			col=mix(mix(vec3(.012,.05,.028),vec3(.11,.52,.24),smoothstep(0.,.55,v)),vec3(.78,1.,.8),smoothstep(.5,1.,v));
		}else{
			// What is warm shines by itself; all the rest lies in the cold end.
			float v=clamp(l*.5+max(col.r-col.b*1.15,0.)*.5+(speck-.5)*.03+grid4*.05,0.,1.);
			float heat=smoothstep(.82,.99,col.r)*smoothstep(.82,.99,col.g)*step(col.b,.5);
			v=mix(min(v,.4),1.-.22*speck,heat);
			v=floor(v*14.+.5)/14.*mix(.3,1.,rim);
			col=mix(vec3(.02,.015,.07),vec3(.21,.06,.4),smoothstep(0.,.22,v));
			col=mix(col,vec3(.62,.12,.38),smoothstep(.2,.42,v));
			col=mix(col,vec3(.98,.52,.12),smoothstep(.45,.72,v));
			col=mix(col,vec3(1.,.95,.72),smoothstep(.72,.98,v));
		}
		COLOR=vec4(col,1.);
	}else{
	col=mix(vec3(l),col,1.09);
	col=col*vec3(1.05,1.,.96)+vec3(.024,.034,.081)*lift*(1.-smoothstep(.04,.53,l));
	// Far edge of the view fades into a thin haze for depth.
	col=mix(col,haze,.16*smoothstep(-.15,-1.,p.y));
	col*=1.-.162*dot(p,p);
	col+=vec3(.48,.025,.018)*hurt*dot(p,p);
	col+=grid4/24.;
	vec3 q=clamp(floor(col*32.),0.,31.);
	COLOR=vec4(texture(palette,vec2((q.b*32.+q.r+.5)/1024.,(q.g+.5)/32.)).rgb,1.);
	}
}
