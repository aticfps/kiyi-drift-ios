shader_type spatial;
render_mode cull_disabled, unshaded, depth_draw_never, fog_disabled;
uniform sampler2D tex : filter_linear_mipmap;
uniform vec3 daylight=vec3(1.);
// 0 on the beach, 1 on dirt and gravel inland: what the wheels throw up has its colour.
uniform float earth=0.;
#include "res://world/beams.gdshaderinc"
#include "res://drive/puff.gdshaderinc"
// Piksel filtresinin nokta deseni: başlangıcı; z: üst kenarda pus yok, w: takip kamerası.
uniform vec4 dots=vec4(0.);
const float BAYER[16]=float[16](0.,8.,2.,10.,12.,4.,14.,6.,3.,11.,1.,9.,15.,7.,13.,5.);
// Filtrenin paleti ve gölgeyi maviye çekmesi (drive/pixel.gdshader).
uniform sampler2D palette:filter_nearest,repeat_disable;
uniform float lift=1.;
varying vec4 data;
varying vec3 tone;
// Yakından bakılan dumanın gölgeli altı.
varying vec3 under;
// Resmin boyu; VIEWPORT_SIZE küçültülmemiş ekranı verebilir.
uniform vec2 grid=vec2(620.,286.);
uniform vec3 haze=vec3(.8,.84,.9);
const vec3 BRIGHT=vec3(.24,.66,.1);
const vec3 TINT=vec3(1.05,1.,.96);
vec3 lifted(float l){return vec3(.024,.034,.081)*lift*(1.-smoothstep(.04,.53,l));}
// Dumanın filtreden sonraki rengi. Palet iki rengin sınırında kalan dumanı nokta nokta birinden
// ötekine atlatır; duman o yüzden baştan paletin bir rengidir.
vec3 settled(vec3 c){
	float l=dot(c,BRIGHT);
	c=clamp(mix(vec3(l),c,1.09)*TINT+lifted(l),0.,1.);
	vec3 q=clamp(floor(c*32.),0.,31.);
	return textureLod(palette,vec2((q.b*32.+q.r+.5)/1024.,(q.g+.5)/32.),0.).rgb;
}
// Filtrenin tersi: ekranın bu yerinde (p, -1..1) süzülünce c çıkaracak renk. Kenar karartması ve
// uzaktaki pus da geri alınır; yoksa duman ekranın ortasından uzaklaştıkça noktalanır.
vec3 unfiltered(vec3 c,vec2 p){
	float far=.16*(1.-dots.z)*smoothstep(-.15,-1.,p.y);
	c=(c/(1.-.162*dot(p,p))-haze*far)/(1.-far);
	vec3 x=c;
	for(int i=0;i<3;i++)x=(c-lifted(dot(x,BRIGHT)))/TINT;
	return mix(vec3(dot(x,BRIGHT)),x,1./1.09);
}
// g: rengin açığı koyusu. what: 0..0.5 kum ve serpinti, 0.62 motor dumanı, 0.7 buhar ve lastik, 1 kar.
vec3 hue(float g,float what,float old){
	vec3 sand=mix(mix(vec3(.737,.48,.247),vec3(1.27,1.047,.766),g+.055+old),mix(vec3(.47,.375,.275),vec3(.86,.75,.6),g+.055+old),earth);
	vec3 spray=mix(vec3(.71,.815,.76),vec3(1.09,1.085,1.01),g);
	vec3 powder=mix(vec3(.53,.647,.78),vec3(1.03,1.065,1.14),g);
	vec3 smoke=mix(vec3(.16,.155,.16),vec3(.47,.45,.44),g);
	vec3 vapour=mix(vec3(.62,.66,.7),vec3(.98,1.,1.02),g);
	return what>.75?powder:(what>.66?vapour:(what>.55?smoke:mix(sand,spray,what*2.)));
}
varying vec3 lit;
// Takip kamerasının burnunun dibinden geçen duman görüntüyü kapatmaz.
varying float fade;
void vertex(){
	vec3 p;
	vec3 from;
	float size;
	float age;
	float power;
	bool there=puff_at(MODEL_MATRIX,p,from,size,age,power);
	fade=mix(1.,smoothstep(1.2,5.,length((VIEW_MATRIX*vec4(p,1.)).xyz)),dots.w);
	data=vec4(age,MODEL_MATRIX[3].z,.28+.44*MODEL_MATRIX[2].z+.18*age,power);
	// Bright enough to read by day and dusk, black at night except in the lamps.
	lit=mix(daylight,vec3(1.),.3*smoothstep(.02,.3,daylight.g));
	if(!there)MODELVIEW_MATRIX=mat4(vec4(0.),vec4(0.),vec4(0.),vec4(0.,0.,0.,1.));
	else{
		// Piksel görünümde bütün duman tek renktir. Lambaya göre ayrı ayrı boyansaydı parçalar lambanın
		// yanından geçerken paletin bir renginden ötekine atlar, duman kırmızı yeşil kaynardı.
		lit+=vec3(.31,.29,.29)*dark;
		tone=settled((hue(MODEL_MATRIX[3].z>.66 && MODEL_MATRIX[3].z<.75?.25:.35,MODEL_MATRIX[3].z,0.)*lit));
		under=settled(hue(.0,MODEL_MATRIX[3].z,-.1)*lit*.82);
		MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0]*size,INV_VIEW_MATRIX[1]*size*.82,INV_VIEW_MATRIX[2],vec4(p,1.));
	}
}
void fragment(){
	float a=(data.b-.5)*5.;
	vec2 uv=mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*(UV-.5)+.5;
	vec3 puff=texture(tex,uv).rgb;
	// Filtre sonradan ekleyeceği kadarını burada geri alır; saydamlık payı kendiliğinden ayarlar.
	ivec2 cell=ivec2(FRAGCOORD.xy)+ivec2(int(dots.x),-int(dots.y));
	cell=ivec2(cell.x&3,cell.y&3);
	float dot4=(BAYER[cell.y*4+cell.x]/16.-.47)/24.;
	float thick=clamp((puff.g+.21*puff.b)*data.a*1.8,0.,.95);
	vec3 body=tone;
	if(dots.w>.5){
		// Yakından: yarı saydam bulut yerine paletin iki renginde, nokta nokta dağılan parçalar. Araya
		// üçüncü bir renk karışmadığı için titreyecek bir sınır da kalmaz.
		float speck=dot4*24.+.5;
		if(thick*fade<.2+.56*speck)discard;
		if(UV.y+(puff.r-.5)*.9+.3*speck>.74)body=under;
	}
	vec3 seen=unfiltered(body-dot4,FRAGCOORD.xy*2./grid-1.);
	// Oyunun renkleri ekrana olduğu gibi yazılır; araya sRGB çevrimi girmez.
	ALBEDO=max(seen,vec3(0.));
	// En ince kenar paletin kahverengisine denk gelir ve nokta nokta yanıp söner; orası hiç çizilmez.
	ALPHA=dots.w>.5?1.:thick*smoothstep(.04,.16,thick);
}
