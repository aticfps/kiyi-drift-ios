shader_type spatial;
render_mode cull_disabled, specular_disabled, ambient_light_disabled;
#include "res://world/light.gdshaderinc"
// Crash dents are applied here so a hit only updates a few uniforms.
// CUSTOM0..2 hold the rest positions of the triangle's three corners, CUSTOM0.w its scorch factor.
const int MAX_DENTS=20;
uniform vec4 dent_at[MAX_DENTS];
uniform vec4 dent_dir[MAX_DENTS];
uniform int dents=0;
// Snow lying on it, cm: bonnet, windscreen, roof, rear window, boot or bed (drive/coat.gd),
// and where one gives way to the next along the car.
uniform float snow_cm[5];
uniform vec4 seams=vec4(-1.13,-.54,1.03,1.52);
// Snow the wheels threw against its sides, 0..1.
uniform float sprayed=0.;
// 1 on the cover of snow over it (drive/drift.gd), which this shader lifts.
varying float cover_of;
varying float lies;
float snow_here(float z){
	float s=mix(snow_cm[0],snow_cm[1],smoothstep(-.09,.09,z-seams.x));
	s=mix(s,snow_cm[2],smoothstep(-.09,.09,z-seams.y));
	s=mix(s,snow_cm[3],smoothstep(-.09,.09,z-seams.z));
	return mix(s,snow_cm[4],smoothstep(-.09,.09,z-seams.w));
}
// The colour it was sprayed in, and how far years outdoors have dulled it.
uniform vec3 coat=vec3(1.,.973,.914);
uniform vec3 coat2=vec3(.15,.14,.16);
// Tekerlek yuvasının ortasının yüksekliği.
uniform float axle=.47;
// Yuva bundan yukarısını kesmez: kaput ve çamurluk üstü bütün kalır.
uniform float brow=9.;
uniform float dust=0.;
// Boyanın yüzeyi (cars/kit.gd FINISH): 0 parlak, 1 mat, 2 metalik, 3 sedef, 4 krom, 5 karbon.
uniform int finish=0;
// Garajda önce/sonra çizgisi: x ekranın payı, y hangi yanın çizildiği.
uniform vec2 split=vec2(0.);
varying float coated;
varying vec3 paint;
varying float facing;
varying vec3 rest;
// Lamp glass: 1 and 2 front left and right, 3 and 4 at the back, 5 fog lamps, 6 to 9 the
// turn signals in the order of blink; 0 is bodywork.
varying float glass;
varying float body;
uniform vec4 lens=vec4(0.);
uniform float fog_lens=0.;
// Turn signals: front left and right, rear left and right; -1 a broken one.
uniform vec4 blink=vec4(0.);
// The axles before and behind the middle, where the arches end inside, how round they are.
uniform vec4 arch=vec4(0.);
varying vec3 plain;
// The front doors: hinge and lock along the car, how far out they begin, their top; how wide
// the left and the right one stand open, 0..1.
uniform vec4 door=vec4(0.);
uniform vec2 ajar=vec2(0.);
// How the pillar at the hinge leans back above the bonnet, and which door this mesh is, if any.
uniform float pillar=0.;
uniform float leaf=0.;
bool in_door(vec3 p){
	return abs(p.x)>door.z && p.y>.42 && p.y<door.w && p.z<door.y && p.z>door.x+max(0.,p.y-1.04)*pillar;
}
varying vec3 outward;

vec4 dent(vec3 p){
	vec3 shift=vec3(0.);
	float stain=0.;
	for(int k=0;k<MAX_DENTS;k++){
		if(k>=dents)break;
		vec3 delta=p-dent_at[k].xyz;
		delta.y*=1.34;
		float energy=dent_at[k].w;
		float radius=.75+.92*sqrt(energy);
		float len=length(delta);
		if(len>radius)continue;
		float w=energy*(1.-smoothstep(.12,radius,len));
		float fold=sin(dot(delta,dent_dir[k].xyz)*10.+delta.x*3.);
		shift+=dent_dir[k].xyz*w*(.56+.07*fold);
		shift.y+=w*(.11+.19*fold)*smoothstep(.46,1.,p.y);
		stain+=w*(.7+.26*fold);
	}
	float l=length(shift);
	if(l>.71)shift*=.71/l;
	return vec4(p+shift,stain);
}

void vertex(){
	paint=COLOR.rgb;
	glass=0.;
	if(distance(paint,vec3(1.,.961,.808))<.03)glass=VERTEX.x<0.?1.:2.;
	else if(distance(paint,vec3(.863,.212,.137))<.03 && VERTEX.z>1.2)glass=VERTEX.x<0.?3.:4.;
	if(distance(paint,vec3(.949,.824,.478))<.03)glass=5.;
	if(distance(paint,vec3(.925,.51,.11))<.03)glass=(VERTEX.x<0.?6.:7.)+(VERTEX.z>0.?2.:0.);
	body=distance(paint,vec3(1.,.973,.914))<.03?1.:0.;
	coated=body;
	if(body>.5)paint=coat;
	else if(distance(paint,vec3(.1,.9,.5))<.03)paint=coat2;
	vec3 own=paint;
	plain=VERTEX;
	cover_of=COLOR.a<.5?1.:0.;
	lies=snow_here(VERTEX.z);
	if(cover_of>.5){
		// Lifted off the metal, rounded towards the edges, a little uneven.
		glass=0.;
		float up=.01*lies*COLOR.r*(1.+.16*sin(plain.x*5.3+plain.z*3.1)*sin(plain.z*4.3-plain.x*2.));
		if(dents>0)VERTEX=dent(VERTEX).xyz;
		VERTEX.y+=(COLOR.g-.5)*.25*smoothstep(1.5,9.,lies)+up-.012*(1.-COLOR.r)+.004;
		NORMAL=normalize(NORMAL-vec3(UV.x,0.,UV.y)*.01*lies);
		lies*=COLOR.r;
	}else if(dents>0){
		vec4 a=dent(CUSTOM0.xyz);
		vec4 b=dent(CUSTOM1.xyz);
		vec4 c=dent(CUSTOM2.xyz);
		VERTEX=dent(VERTEX).xyz;
		NORMAL=normalize(cross(b.xyz-a.xyz,c.xyz-a.xyz));
		float burn=max(a.w,max(b.w,c.w));
		paint=mix(own,vec3(.18824,.17255,.16863),smoothstep(.08,.75,burn)*CUSTOM0.w);
	}
	if(leaf!=0.){
		// This is the door itself, turned about its hinge.
		float a=(leaf<0.?ajar.x:ajar.y)*1.15;
		vec2 d=vec2(VERTEX.x-leaf*.97,VERTEX.z-door.x);
		VERTEX.x=leaf*.97+cos(a)*d.x+leaf*sin(a)*d.y;
		VERTEX.z=door.x+cos(a)*d.y-leaf*sin(a)*d.x;
		vec2 n=NORMAL.xz;
		NORMAL.x=cos(a)*n.x+leaf*sin(a)*n.y;
		NORMAL.z=cos(a)*n.y-leaf*sin(a)*n.x;
	}
	outward=(MODEL_MATRIX*vec4(NORMAL,0.)).xyz;
	pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	facing=normalize((MODEL_MATRIX*vec4(NORMAL,0.)).xyz).y;
	rest=VERTEX;
}
void fragment(){
	if(!IN_SHADOW_PASS && abs(NORMAL.z)<.004)discard;
	if(split.y!=0. && !IN_SHADOW_PASS && (SCREEN_UV.x-split.x)*split.y<0.)discard;
	bool open=ajar.x+ajar.y>.001;
	if(open){
		bool cut=in_door(plain);
		if(leaf!=0.){if(!cut || plain.x*leaf<0.)discard;}
		else if(cut && (plain.x<0.?ajar.x:ajar.y)>.001)discard;
	}
	if(arch.w>0. && abs(plain.x)>arch.z && plain.y<brow){
		float round_=min(length(vec2(plain.z+arch.x,plain.y-axle)),length(vec2(plain.z-arch.y,plain.y-axle)));
		if(round_<arch.w)discard;
	}
	vec3 c=paint;
	if(cover_of>.5){
		float bit=fract(sin(dot(floor(rest*11.),vec3(12.99,78.23,37.71)))*43758.55);
		if(lies<.5+1.6*bit)discard;
		ALBEDO=vec3(.98,1.02,1.08)*(.95+.05*bit);
	}else{
	if(finish>0 && coated>.5){
		vec3 n=normalize(outward);
		vec3 see=normalize(INV_VIEW_MATRIX[2].xyz);
		if(dot(n,see)<0.)n=-n;
		float rim=1.-clamp(dot(n,see),0.,1.);
		vec3 back=reflect(-see,n);
		vec3 bit=floor(plain*34.);
		float speck=fract(sin(dot(bit,vec3(12.99,78.23,37.71)))*43758.55);
		float grey=dot(c,vec3(.3,.55,.15));
		if(finish==1)c=mix(c,vec3(grey),.3)*.66+vec3(.075);
		else if(finish==2)c=c*(.7+.42*smoothstep(-.2,.9,back.y)+.4*step(.82,speck))+vec3(.3)*pow(max(back.y,0.),4.);
		else if(finish==3)c=mix(c,c.brg*.7+vec3(.36),.1+.5*smoothstep(.2,.85,rim))+vec3(.12)*step(.86,speck);
		else if(finish==4){
			// Yansıyan oda: koyu ufuk, parlak tavan.
			float h=back.y+.16*sin(back.x*6.+plain.z*2.1+plain.y*3.);
			vec3 room=h<0.?mix(vec3(.12,.12,.14),vec3(.62,.58,.55),smoothstep(-.7,-.02,h)):mix(vec3(.08,.09,.13),vec3(1.22,1.24,1.27),smoothstep(.02,.4,h)*(1.-.55*smoothstep(.62,.95,h)));
			c=room*mix(vec3(1.),c/max(max(c.r,c.g),max(c.b,.12)),.38);
		}else{
			vec2 w=abs(outward.y)>.6?plain.xz:(abs(outward.x)>.6?plain.zy:plain.xy);
			ivec2 k=ivec2(floor(w*20.));
			float weave=((k.x+k.y)&1)==0?1.:.62;
			c=mix(vec3(.13,.135,.155),c,.2)*weave+vec3(.12)*pow(max(back.y,0.),4.);
		}
	}
	if(dust>.001 && glass<.5){
		vec3 patch=floor(rest*7.);
		float grain=fract(sin(dot(patch,vec3(12.99,78.23,37.71)))*43758.55);
		float low=smoothstep(1.1,.35,rest.y);
		c=mix(c,vec3(.52,.47,.39),dust*(.18+.42*low));
		// Rust comes through along the sills and in spots.
		c=mix(c,vec3(.42,.24,.15)*(.8+.4*grain),body*step(1.-dust*(.05+.42*low),grain));
	}
	if(lies>.02 || sprayed>.01){
		vec3 cell=floor(rest*9.);
		float grain=fract(sin(dot(cell,vec3(12.99,78.23,37.71)))*43758.55);
		float drift=.5+.5*sin(rest.x*3.1+rest.z*2.3);
		float thin=min(lies*.55,1.);
		float cover=smoothstep(.48,.78,facing+.2*thin+.15*drift)*smoothstep(grain*.85,grain*.85+.15,thin*1.25);
		// Caked on from the road, thickest behind the wheels and at the tail.
		float low=smoothstep(.95,.35,rest.y+.22*(grain-.5)-.12*smoothstep(1.2,2.4,rest.z));
		cover=max(cover,glass>.5?0.:smoothstep(.35,.75,low*sprayed+.35*(grain-.5)*sprayed));
		c=mix(c,vec3(.97,1.01,1.07)*(.94+.06*grain),cover);
	}
	if(glass>5.5){
		float on=blink[int(glass+.5)-6];
		if(on<-.5){
			vec3 chip=floor(rest*26.);
			c=vec3(.085,.08,.085)+vec3(.42,.25,.08)*step(.86,fract(sin(dot(chip,vec3(12.99,78.23,37.71)))*43758.55));
		}else{
			c*=.8;
			EMISSION=vec3(1.,.53,.08)*max(on,0.)*(.75+.5*dark);
		}
	}else if(glass>4.5)EMISSION=vec3(1.,.72,.26)*fog_lens*(.4+.65*dark);
	else if(glass>.5){
		int which=int(glass+.5)-1;
		float on=lens[which];
		// Broken glass is a dark socket with a few bright splinters.
		if(on<-.5){
			vec3 chip=floor(rest*26.);
			c=vec3(.085,.08,.085)+vec3(.42)*step(.86,fract(sin(dot(chip,vec3(12.99,78.23,37.71)))*43758.55));
		}else{
			c*=which<2?1.:.72;
			EMISSION=(which<2?vec3(1.,.9,.68):vec3(1.,.09,.05))*max(on,0.)*(.35+.65*dark);
		}
	}
	// Through an open door the inside is seen: lining, dashboard, dark.
	if(open && (dot(outward,INV_VIEW_MATRIX[2].xyz)<-.02 || leaf==0. && plain.y>1. && plain.y<1.03 && abs(plain.x)<.93 && plain.z>door.x-.2 && plain.z<door.y+.8))c=glass>.5?c:mix(vec3(.13,.12,.12),vec3(.24,.21,.19),step(.6,plain.y));
	ALBEDO=c;
	}
}
