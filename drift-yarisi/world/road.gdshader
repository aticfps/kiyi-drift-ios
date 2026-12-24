shader_type spatial;
render_mode cull_disabled, specular_disabled, ambient_light_disabled;
// Pistin yüzeyi ve iki yanındaki şerit. Asfaltın, toprağın, karın ve tekerlek izlerinin
// boyası oyundaki world/coast.gdshader ile aynı kökten gelir.
//   UV.x  yolun ortasına metre, sağa artı      UV.y  başlangıçtan metre
//   UV2.x eğrilik (bordür nerede), UV2.y ne kadar soğuk
uniform sampler2D grains : repeat_enable, filter_linear_mipmap;
uniform sampler2D tracks : filter_linear, repeat_disable;
uniform vec2 track_corner=vec2(9999.);
uniform float half_=5.5;
uniform float wall=9.;
// 1 toprak, 2 çakıl, 3 asfalt.
uniform float kind=3.;
uniform float total=800.;
// Yolun dışı da beton mu (liman).
uniform float yard=0.;
uniform vec3 daylight=vec3(1.);
#include "res://world/beams.gdshaderinc"
#include "res://world/snow.gdshaderinc"
uniform float soft=0.;
uniform float level=.692;
uniform float winter=0.;
uniform float fall=0.;
uniform float spring=0.;
uniform float parched=0.;
// Hava: yağan, yerdeki su ve yolun buzu, 0..1.
uniform float rain=0.;
uniform float wetness=0.;
uniform float glaze=0.;
varying vec3 pos;
varying vec3 norm;
void vertex(){
	pos=VERTEX;
	norm=NORMAL;
}
float hash(vec2 p){return fract(sin(dot(p,vec2(12.9898,78.233)))*43758.5453);}
float band(float x,float a,float b){return smoothstep(a-.035,a+.035,x)*(1.-smoothstep(b-.035,b+.035,x));}
void fragment(){
	vec2 p=pos.xz;
	vec3 broad=texture(grains,p*.018).rgb;
	vec3 fine=texture(grains,p*.116).rgb;
	float off=abs(UV.x);
	float s=UV.y;
	// Yolun dışındaki yer.
	// Çim ve kum world/coast.gdshader ile aynı sayılardan: şeridin kenarı belli olmaz.
	float forest=COLOR.r;
	float shore=COLOR.g*40.;
	float dry=COLOR.a;
	vec3 green=mix(vec3(.31,.435,.243),vec3(.345,.51,.205),spring);
	green=mix(green,vec3(.5,.475,.27),parched*.5);
	vec3 grass=mix(mix(green,vec3(.53,.42,.215),fall),vec3(.47,.42,.3),winter)+.24*(broad.r-.5)+.16*(fine.g-.5);
	vec3 steppe=vec3(.57,.55,.34)+.18*(broad.r-.5)+.12*(fine.g-.5);
	steppe=mix(steppe,vec3(.47,.52,.27),spring*.6);
	float bald=smoothstep(.53,.68,texture(grains,p*vec2(.021,.0083)+.31).g+.16*(fine.r-.5));
	steppe=mix(steppe,vec3(.59,.51,.37)+.1*(fine.b-.5),bald*.6);
	grass=mix(grass,steppe,dry*(1.-fall*.5));
	vec3 clod=texture(grains,p*.047+.17).rgb;
	grass*=.9+.34*smoothstep(.3,.7,clod.b)-.1*smoothstep(.56,.7,clod.r);
	grass=mix(grass,vec3(.47,.4,.27)+.1*(fine.b-.5),smoothstep(.6,.74,clod.g+.18*(fine.r-.5))*.42*(1.-forest));
	vec3 litter=mix(vec3(.25,.31,.17),vec3(.42,.29,.15),.35+.4*max(fall,winter))+.2*(broad.g-.5)+.14*(fine.r-.5);
	grass=mix(grass,litter,forest*smoothstep(.3,.6,broad.r+.3*fine.g));
	float sandlight=clamp(.51+.34*(broad.r-.5)+.10*(fine.r-.5)+.17*(fine.b-.5)+.05*(broad.b-.5),0.,1.);
	vec3 sand=mix(vec3(.829,.616,.371),vec3(1.075,.865,.607),sandlight);
	grass=mix(sand,grass,smoothstep(14.,26.,shore+4.*(broad.r-.5)));
	vec3 slab=vec3(.34,.345,.36)+.09*(fine.g-.5)+.1*(broad.r-.5);
	vec2 joint=abs(fract(p*.22)-.5);
	slab*=1.-.22*smoothstep(.482,.497,max(joint.x,joint.y));
	vec3 land=mix(grass,slab,yard);
	vec3 road;
	float edge=off+.35*(1.-step(2.5,kind))*(fine.r-.5+1.6*(broad.b-.5));
	if(kind>2.5){
		road=vec3(.262,.269,.302)+.108*(fine.r-.5)+.08*(broad.g-.5);
		// Yarış çizgisi lastikten koyulaşır, eski yamalar.
		float groove=1.-smoothstep(.6,2.6,abs(UV.x-clamp(UV2.x*52.,-2.6,2.6)));
		road*=1.-.17*groove*(.7+.6*broad.b);
		vec2 block=p*vec2(.087,.118);
		vec3 wear=texture(grains,(floor(block)+.5)*.071).rgb;
		vec2 patch=fract(block)+.48*(wear.rg-.5)+.035*(fine.rg-.5);
		float inset=max(abs(patch.x-.52)*(3.+wear.b*3.),abs(patch.y-.45)*(5.+wear.g*4.));
		road=mix(road,vec3(.184,.19,.208)+.06*(fine.b-.5),(1.-smoothstep(.91,1.,inset))*smoothstep(.5,.64,wear.b)*.6);
		float split=abs(broad.b-.5+.065*(fine.g-.5));
		road*=1.-.3*(1.-smoothstep(.002,.014,split))*smoothstep(.55,.68,broad.g);
		// Kenar çizgileri ve virajlarda bordür.
		float worn=smoothstep(.25,.5,fine.g+.3*broad.r);
		road=mix(road,vec3(.8,.79,.75),band(off,half_-.62,half_-.42)*(.55+.35*worn));
	}else{
		road=kind<1.5?vec3(.47,.37,.26):vec3(.47,.402,.324);
		road+=.075*(fine.b-.5)+.08*(broad.r-.5);
		float rut=1.-smoothstep(.2,.7,abs(abs(UV.x-clamp(UV2.x*40.,-2.,2.))-.9)+.3*(fine.g-.5));
		road-=.075*rut;
		road=mix(road,vec3(.36,.27,.18),.35*smoothstep(.55,.7,clod.r));
	}
	float inside=1.-smoothstep(half_-.02-.35*(1.-step(2.5,kind)),half_+.02+.5*(1.-step(2.5,kind)),edge);
	land=mix(land,road,inside);
	if(kind>2.5){
		// Bordür virajın iki yanında; dişleri world/surface.gd ile aynı aralıkta.
		float curb=band(off,half_,half_+.72)*smoothstep(.014,.02,abs(UV2.x));
		vec3 stripe=mix(vec3(.74,.19,.13),vec3(.86,.85,.8),step(.5,fract(s*.42)));
		stripe*=.86+.14*sin(s*7.)+.2*(fine.g-.5);
		land=mix(land,stripe,curb);
		land=mix(land,vec3(.45,.42,.36)+.1*(fine.b-.5),(1.-yard)*band(off,half_+.72,half_+1.5)*.7*smoothstep(.014,.02,abs(UV2.x)));
	}
	// Başlangıç çizgisi ve yer kutuları.
	float from=s>total*.5?s-total:s;
	if(off<half_-.1 && from>-40. && from<2.){
		vec2 sq=floor(vec2(UV.x,from)/.62);
		float board=mod(sq.x+sq.y,2.);
		float on=band(from,-.62,.62);
		vec3 white=vec3(.86,.85,.82);
		land=mix(land,mix(vec3(.08),white,board),on*.95);
		for(int k=0;k<4;k++){
			float at=-3.4-6.5*float(k);
			float side=k%2==0?-2.1:2.1;
			float x=UV.x-side;
			float box=max(band(abs(x),1.35,1.5)*band(from,at-1.4,at+.15),band(from,at,at+.15)*step(abs(x),1.5));
			land=mix(land,white,box*.85);
		}
	}
	// Kar: yolun ortası ezilmiş, kenarı yumuşak; tekerlekler iz açar.
	float pack=snow_at(UV2.y);
	float frost=snow_cover(pack,.55*(broad.g-.5)+.2*(fine.r-.5));
	// Su: yol koyulaşır, çukurlarda ve tekerlek yollarında birikir; damlalar halka açar, farlar
	// yansır. Oyundaki world/coast.gdshader ile aynı sayılar.
	float hard=max(yard,1.-smoothstep(half_+.6,half_+1.6,off));
	if(wetness>.005){
		float damp=wetness*(1.-frost);
		land*=1.-damp*mix(.14,.36,hard);
		if(hard>.01 && norm.y>.97){
			float basin=.61*texture(grains,p*vec2(.094,.14)).r+.39*broad.g;
			basin+=.06*(1.-smoothstep(.1,.6,abs(abs(UV.x-clamp(UV2.x*40.,-2.,2.))-.95)))*(1.-yard);
			float pool=smoothstep(.74-.14*damp,.84-.14*damp,basin)*smoothstep(.97,.998,norm.y)*hard*damp;
			vec3 sheen=mix(vec3(.19,.25,.29),vec3(.49,.57,.64),broad.b);
			if(rain>.1 && pool>.06){
				vec2 cell=p*1.62;
				float age=fract(TIME*1.93+hash(floor(cell)));
				float ring=abs(length(fract(cell)-.5)-age*.45);
				sheen+=vec3(.35)*(1.-smoothstep(.018,.054,ring))*(1.-age)*rain;
			}
			for(int i=0;i<2;i++){
				vec2 delta=p-beam_at[i].xz;
				float along=dot(delta,beam_to[i].xy);
				float lateral=abs(dot(delta,vec2(-beam_to[i].y,beam_to[i].x)));
				float streak=(1.-smoothstep(.1,.8,lateral))*smoothstep(.2,1.4,along)*(1.-smoothstep(3.,12.,along));
				sheen+=vec3(1.,.81,.51)*streak*min(beam_at[i].w,1.)*.8*dark;
			}
			land=mix(land,sheen,.72*pool);
		}
	}
	// Buz: solgun mavi, camsı yamalar; sürücü görüp ona göre davransın.
	if(glaze>.01){
		float sheet=texture(grains,p*vec2(.061,.083)+.23).b+.35*(broad.r-.5)+.2*(fine.g-.5);
		float ice=smoothstep(.62-.34*glaze,.72-.34*glaze,sheet)*hard*(1.-frost)*min(1.,glaze*1.6);
		vec3 rink=mix(vec3(.47,.57,.66),vec3(.74,.83,.89),smoothstep(.45,.7,fine.r+.3*(broad.b-.5)));
		land=mix(land,rink,.62*ice);
	}
	vec3 col=land;
	if(frost>.001){
		vec3 grit=texture(grains,p*.37).rgb;
		float deep=smoothstep(5.,38.,pack);
		float on_road=1.-smoothstep(half_-1.4,half_+.8,off);
		vec3 white=vec3(.885,.93,.985)+.09*(broad.b-.5)+.05*(fine.g-.5)+.035*(grit.b-.5);
		white-=vec3(.13,.105,.06)*on_road;
		white-=vec3(.05,.045,.03)*on_road*smoothstep(.4,.7,texture(grains,vec2(UV.x*.31,s*.021)).g);
		col=mix(land,white,smoothstep(.24,.6,frost+.5*(grit.g-.5)));
		vec2 uv=(p-track_corner+.126*(grit.rb-.5))/96.;
		if(min(uv.x,uv.y)>0. && max(uv.x,uv.y)<1.){
			vec2 shift=vec2(-.52,1.)/768.*(1.+.7*deep);
			float cut=texture(tracks,uv).r;
			float near_side=texture(tracks,uv+shift).r;
			float far_side=texture(tracks,uv-shift).r;
			float print_=smoothstep(.05,.92,cut+.19*(grit.r-.5)*cut);
			float lip=max(near_side,far_side)*(1.-print_);
			vec3 floor_=mix(white*vec3(.74,.785,.85),white*vec3(.5,.59,.76),deep+.25);
			col=mix(col,floor_,print_*frost);
			col+=frost*((near_side-far_side)*vec3(1.,.95,.85)*mix(.14,.42,deep)+lip*(.08+.1*deep+.27*(grit.b-.5)));
		}
	}
	ALBEDO=clamp(col,0.,1.2);
}
void light(){
	float ndl=dot(NORMAL,LIGHT);
	float br=clamp(.987+(ndl-level)*.77,.46,1.18);
	vec3 shade=mix(vec3(.252,.258,.336),vec3(.37,.485,.68),snow_cover(snow_at(UV2.y),0.));
	vec3 shadow=mix(shade,vec3(1.025,1.,.955),mix(ATTENUATION,.8,soft));
	DIFFUSE_LIGHT+=br*shadow*daylight;
	if(dark>.001)DIFFUSE_LIGHT+=beams(pos,norm,1.);
}
