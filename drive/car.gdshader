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
uniform float dust=0.;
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
// What sticks to it (drive/grime.gd): mud, dust of the road, and blood where somebody was hit: the
// place and how wide, how much and how dry. The windscreen: where it was struck, how badly.
uniform float mud=0.;
uniform float road_dust=0.;
uniform int bloods=0;
uniform vec4 blood_at[12];
uniform vec2 blood_how[12];
uniform vec3 crazed=vec3(0.);
uniform vec4 pane=vec4(1.02,-1.13,1.53,-.54);
float speck(vec3 p){return fract(sin(dot(floor(p),vec3(12.99,78.23,37.71)))*43758.55);}
float smooth_noise(vec3 p){
	vec3 i=floor(p);vec3 f=fract(p);f=f*f*(3.-2.*f);
	return mix(mix(mix(speck(i),speck(i+vec3(1.,0.,0.)),f.x),mix(speck(i+vec3(0.,1.,0.)),speck(i+vec3(1.,1.,0.)),f.x),f.y),
		mix(mix(speck(i+vec3(0.,0.,1.)),speck(i+vec3(1.,0.,1.)),f.x),mix(speck(i+vec3(0.,1.,1.)),speck(i+vec3(1.)),f.x),f.y),f.z);
}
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
	else if(distance(paint,vec3(.863,.212,.137))<.03 && VERTEX.z>2.)glass=VERTEX.x<0.?3.:4.;
	if(distance(paint,vec3(.949,.824,.478))<.03)glass=5.;
	if(distance(paint,vec3(.925,.51,.11))<.03)glass=(VERTEX.x<0.?6.:7.)+(VERTEX.z>0.?2.:0.);
	body=distance(paint,vec3(1.,.973,.914))<.03?1.:0.;
	if(body>.5)paint=coat;
	else if(distance(paint,vec3(.149,.188,.231))<.03)body=2.;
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
	bool open=ajar.x+ajar.y>.001;
	if(open){
		bool cut=in_door(plain);
		if(leaf!=0.){if(!cut || plain.x*leaf<0.)discard;}
		else if(cut && (plain.x<0.?ajar.x:ajar.y)>.001)discard;
	}
	if(arch.w>0. && abs(plain.x)>arch.z){
		float round_=min(length(vec2(plain.z+arch.x,plain.y-.47)),length(vec2(plain.z-arch.y,plain.y-.47)));
		if(round_<arch.w)discard;
	}
	vec3 c=paint;
	if(cover_of>.5){
		float bit=fract(sin(dot(floor(rest*11.),vec3(12.99,78.23,37.71)))*43758.55);
		if(lies<.5+1.6*bit)discard;
		ALBEDO=vec3(.98,1.02,1.08)*(.95+.05*bit);
	}else{
	if(dust>.001 && glass<.5){
		vec3 patch=floor(rest*7.);
		float grain=fract(sin(dot(patch,vec3(12.99,78.23,37.71)))*43758.55);
		float low=smoothstep(1.1,.35,rest.y);
		c=mix(c,vec3(.52,.47,.39),dust*(.18+.42*low));
		// Rust comes through along the sills and in spots.
		c=mix(c,vec3(.42,.24,.15)*(.8+.4*grain),step(body,1.5)*body*step(1.-dust*(.05+.42*low),grain));
	}
	if(crazed.z>.01 && body>1.5 && plain.z<pane.w+.12 && plain.z>pane.y-.12 && abs(plain.y-mix(pane.x,pane.z,(plain.z-pane.y)/(pane.w-pane.y)))<.07){
		// Cracks from where a body struck it: a web, white where it is thickest.
		vec2 d=vec2(plain.x-crazed.x,(plain.y-crazed.y)*1.15);
		float r=length(d);
		float reach=.16+.75*crazed.z;
		float a=atan(d.y,d.x)*2.23;
		float ray=abs(fract(a+.35*sin(r*9.))-.5);
		float ring=abs(fract(r*(9.-3.*crazed.z)+.25*sin(a*3.))-.5);
		float web=max(step(ray,.055+.02/max(r,.05)*.25),step(ring,.09)*step(r,reach*.6));
		c=mix(c,vec3(.62,.68,.70),web*(1.-smoothstep(reach*.55,reach,r))*.85);
		c=mix(c,vec3(.72,.77,.78),(1.-smoothstep(.03,.11,r))*crazed.z);
	}
	if(road_dust>.01 || mud>.01){
		float n=.6*smooth_noise(rest*vec3(6.,7.,5.))+.4*smooth_noise(rest*17.);
		float up=max(0.,facing);
		// Dust lies on all of it, most on what faces up and at the tail.
		c=mix(c,vec3(.56,.49,.38),road_dust*(.16+.28*up+.22*smoothstep(1.2,2.5,plain.z))*(.55+.9*n)*(glass>.5?.4:1.));
		// Mud flies off the wheels: fans behind each of them, along the sills, up the tail.
		float wheel=max(exp(-3.2*abs(plain.z+arch.x-.42)),exp(-3.2*abs(plain.z-arch.y-.42)));
		float height=.30+mud*(.24+.52*wheel)+.38*mud*smoothstep(1.9,2.4,plain.z);
		float in_=smoothstep(height+.12,height-.08,rest.y+.5*(n-.5));
		float flecks=step(1.-.22*mud*wheel*smoothstep(height+.55,height,rest.y),speck(rest*22.));
		float wet_mud=clamp(max(in_*smoothstep(.02,.3,mud),flecks),0.,1.)*(glass>.5?.6:1.);
		c=mix(c,mix(vec3(.40,.295,.19),vec3(.28,.20,.13),smooth_noise(rest*9.)),wet_mud*.94);
	}
	for(int k=0;k<12;k++){
		if(k>=bloods)break;
		vec3 d=plain-blood_at[k].xyz;
		float wide=blood_at[k].w;
		// It runs down where the sheet stands upright, and is drawn out backwards by the wind.
		float steep=1.-smoothstep(.35,.8,facing);
		float run=max(0.,-d.y)*steep;
		float lane=smooth_noise(vec3(plain.x*15.,plain.z*15.,float(k)*3.));
		vec3 e=vec3(d.x,d.y>0.?d.y*1.25:d.y*mix(1.2,.42+.5*(1.-lane),steep),d.z*(d.z>0.?.62:1.1));
		float far=length(e)/wide;
		if(far>1.6)continue;
		float n=.55*smooth_noise(plain*8.+float(k)*7.)+.45*smooth_noise(plain*21.);
		float much=blood_how[k].x;
		float in_=much*(1.35-far)+.75*(n-.55)-.18-.2*step(.0001,run)*step(lane,.42);
		float drops=step(1.-.09*much*(1.-smoothstep(.7,1.6,far)),speck(plain*30.+float(k)));
		float on=max(smoothstep(.0,.06,in_),drops);
		vec3 red=mix(mix(vec3(.34,.04,.03),vec3(.20,.015,.014),smoothstep(.05,.45,in_)),mix(vec3(.24,.10,.065),vec3(.13,.05,.038),smoothstep(.05,.45,in_)),blood_how[k].y);
		c=mix(c,red,on*mix(.72,.95,smoothstep(0.,.3,in_)));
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
