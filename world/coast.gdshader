shader_type spatial;
render_mode cull_disabled, specular_disabled, ambient_light_disabled;
uniform sampler2D grains : repeat_enable, filter_linear_mipmap;
uniform sampler2D tracks : filter_linear, repeat_disable;
uniform vec2 track_corner=vec2(9999.);
varying vec3 pos;
varying vec3 norm;
uniform vec3 daylight=vec3(1.);
uniform vec3 lamp=vec3(0.);
uniform vec2 heading=vec2(0.,-1.);
uniform vec2 street=vec2(1.);
uniform vec4 flash=vec4(0.);
uniform float winter=0.;
uniform float fresh=0.;
uniform float fall=0.;
// Lowers the glint threshold when 3D is drawn below panel resolution, so sparkles survive upscaling.
uniform float sparkle=0.;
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
		float glint=smoothstep(.637+sx*sx*.126-sparkle,.786+sx*sx*.156-sparkle,shine);
		col+=smoothstep(.3,3.,depth)*glint*vec3(.89,.85,.79);
	}
	if(p.y>94.){
		float curve=-9.-28.*sin((p.y-94.)*.022)+.10*(p.y-94.);
		float dist=abs(p.x-curve+.55*(broad.b-.5));
		// Same alpine term as world/land.gd alpine(): high western ground holds snow.
		float wild=smoothstep(-150.,-215.,p.x);
		float frost=smoothstep(264.,322.,p.y+9.*sin(p.x*.07)+winter*117.+wild*max(0.,pos.y-20.)*3.2+fresh*75.+21.*(broad.g-.5)+6.*(fine.r-.5));
		vec3 pasture=mix(vec3(.31,.435,.243),vec3(.63,.41,.18),fall)+.24*(broad.r-.5)+.16*(fine.g-.5);
		// Needle litter and moss under the Karaçam forest, bare rock on steep mountain faces.
		float woods=smoothstep(22.,40.,curve-p.x)*smoothstep(184.,200.,p.y);
		vec3 litter=mix(vec3(.25,.31,.17),vec3(.42,.29,.15),.35+.4*fall)+.2*(broad.g-.5)+.14*(fine.r-.5);
		pasture=mix(pasture,litter,woods*smoothstep(.35,.6,broad.r+.3*fine.g));
		vec3 stone=vec3(.47,.46,.44)+.16*(broad.r-.5)+.1*(fine.b-.5);
		pasture=mix(pasture,stone,wild*smoothstep(.9,.74,norm.y+.1*(fine.g-.5)));
		vec3 snow=vec3(.87,.92,.98)+.145*(broad.b-.5)+.072*(fine.g-.5);
		vec3 verge=mix(pasture,snow,frost);
		vec3 road=mix(vec3(.47,.402,.324),vec3(.65,.742,.806),frost)+.075*(fine.b-.5);
		road-=.073*(1.-smoothstep(.11,.32,abs(abs(dist-2.)-.94)));
		road+=.07*(1.-smoothstep(.035,.13,dist))*step(.43,fract(p.y*.21));
		if(abs(p.y-159.)<20. && dist<5.85){
			float w=(1.-smoothstep(12.,19.,abs(p.y-159.)))*(1.-frost);
			vec2 tile=floor(p*6.);
			float cracks=texture(grains,tile*.017).g+.22*(fine.g-.5);
			vec3 paving=vec3(.262,.269,.302)+.108*(fine.r-.5)+.08*(broad.g-.5);
			paving=mix(paving,road*.82,smoothstep(.56,.65,cracks));
			float stripe=step(.48,fract(p.y*.21))*(1.-smoothstep(.05,.11,dist))+.57*(1.-smoothstep(.048,.09,abs(dist-4.)));
			paving+=vec3(.59,.45,.204)*stripe*(1.-smoothstep(.48,.68,cracks));
			road=mix(road,paving,w);
		}
		verge=mix(road,verge,smoothstep(4.2,5.7,dist+fine.r-.5));
		// Forest track: UV.y is the signed distance across it (world/land.gd trail_offset).
		float beyond=max(0.,p.x-curve-1.)+max(0.,-366.-p.x);
		float clearing=max(0.,distance(p,vec2(-374.,226.+22.*sin(-374.*.021)+.38*374.))-15.);
		float track=abs(UV.y)+beyond*2.;
		float gap=min(track,clearing)+.6*(broad.b-.5);
		if(gap<4.5){
			float on_track=step(track,clearing);
			vec3 dirt=mix(vec3(.43,.335,.235),vec3(.6,.665,.74),frost)+.08*(fine.r-.5)+.05*(broad.g-.5);
			float rut=1.-smoothstep(.1,.34,abs(abs(UV.y)-.95)+.12*(fine.g-.5));
			dirt-=.07*rut*on_track;
			dirt=mix(dirt,verge,(1.-smoothstep(.2,.5,abs(UV.y)))*.35*on_track);
			float edge=smoothstep(2.5,3.9,gap+.6*(fine.r-.5));
			// Ploughed snow banks on both sides, like the main road.
			float bank=(1.-smoothstep(.1,1.,abs(gap-3.5)))*on_track;
			vec3 side=verge+frost*bank*(.07+.05*sin(.9*p.x+4.*broad.g));
			verge=mix(side,mix(dirt,side,edge),smoothstep(4.,6.,dist));
		}
		if(frost>.001){
			float bank=1.-smoothstep(.05,1.32,abs(dist-5.85+.5*(broad.r-.5)));
			float crest=sin(.9*p.y+.19*p.x+4.*broad.g);
			verge+=frost*(bank*(.068+.082*crest)+.034*crest*(broad.g+.22)-.046);
			vec2 crumbs=texture(grains,p*.37).rb-.5;
			vec2 uv=(p-track_corner+.126*crumbs)/96.;
			if(min(uv.x,uv.y)>0. && max(uv.x,uv.y)<1.){
				vec2 offset=vec2(-.52,1.)/768.;
				float cut=texture(tracks,uv).r;
				float near_side=texture(tracks,uv+offset).r;
				float far_side=texture(tracks,uv-offset).r;
				float print_depth=smoothstep(.05,.92,cut+.19*crumbs.x*cut);
				float lip=max(near_side,far_side)*(1.-print_depth);
				vec3 compressed=verge*vec3(.704,.747,.823)+.103*(fine.g-.5);
				verge=mix(verge,compressed,print_depth*frost);
				verge+=frost*(.16*(near_side-far_side)+lip*(.105+.27*crumbs.y));
			}
		}
		col=mix(col,verge,smoothstep(94.,124.,p.y));
	}
	ALBEDO=col;
}
void light(){
	vec2 rel=pos.xz-lamp.xz;
	float ahead=dot(heading,rel);
	float width=abs(dot(vec2(-heading.y,heading.x),rel));
	float beam=(1.-smoothstep(7.,20.,ahead))*smoothstep(.2,2.,ahead)*(1.-smoothstep(.95+.18*ahead,2.+.38*ahead,width));
	vec3 lighting=daylight+vec3(1.,.87,.62)*(beam+.23*(1.-smoothstep(1.,6.,length(rel))))*(1.-daylight.r);
	if(flash.w>0.)lighting+=vec3(1.45,.69,.22)*flash.w*(1.-smoothstep(.28,3.1,distance(pos,flash.xyz)));
	if(abs(pos.z-159.)<14. && daylight.r<.9){
		vec2 lamp_a=pos.xz-vec2(-35.5,154.);
		vec2 lamp_b=pos.xz-vec2(-25.7,164.);
		lighting+=vec3(1.07,.64,.22)*(1.-daylight.r)*(1.-smoothstep(.7,6.1,min(length(lamp_a)+10.*(1.-street.x),length(lamp_b)+10.*(1.-street.y))));
	}
	float ndl=dot(NORMAL,LIGHT);
	float br=clamp(.987+(ndl-.692)*.77,.46,1.18);
	vec3 shade=mix(vec3(.252,.258,.336),vec3(.37,.485,.68),smoothstep(264.,322.,pos.z+winter*117.+smoothstep(-150.,-215.,pos.x)*max(0.,pos.y-20.)*3.2+fresh*75.));
	vec3 shadow=mix(shade,vec3(1.025,1.,.955),ATTENUATION);
	DIFFUSE_LIGHT+=br*shadow*lighting;
}
