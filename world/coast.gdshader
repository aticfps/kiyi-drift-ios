shader_type spatial;
render_mode cull_disabled, specular_disabled, ambient_light_disabled;
// Ground of every chunk. The world generator (world/land.gd sample) writes what each
// vertex is made of; this shader only paints it.
//   UV.x  distance to open water in metres (negative in the sea, lakes and pools)
//   UV.y  distance to the nearest road (unsigned: a signed value flips between two roads
//         and would draw a false road where it crosses zero)
//   UV2.x chill: how cold the place is; snow lies above 264..322 with season and storms
//   UV2.y road kind (1 dirt, 2 gravel, 3 paving)
//   COLOR forest, swamp, farmland, dryness
//   CUSTOM0.x how far inside a city or town (0..1): sidewalks, curbs and concrete
uniform sampler2D grains : repeat_enable, filter_linear_mipmap;
uniform sampler2D tracks : filter_linear, repeat_disable;
uniform vec2 track_corner=vec2(9999.);
varying vec3 pos;
varying vec3 norm;
uniform vec3 daylight=vec3(1.);
uniform vec3 lamp=vec3(0.);
uniform vec2 heading=vec2(0.,-1.);
uniform vec4 flash=vec4(0.);
uniform float winter=0.;
uniform float fresh=0.;
uniform float fall=0.;
// Lowers the glint threshold when 3D is drawn below panel resolution, so sparkles survive upscaling.
uniform float sparkle=0.;
varying float chill;
varying float urban;

float hash(vec2 p){return fract(sin(dot(p,vec2(12.9898,78.233)))*43758.5453);}

void vertex(){
	pos=VERTEX;
	norm=NORMAL;
	chill=UV2.x;
	urban=CUSTOM0.x;
}

// Cracks: distance to the nearest border between random cells (F2-F1).
vec2 cell_rand(vec2 i){return fract(sin(vec2(dot(i,vec2(127.1,311.7)),dot(i,vec2(269.5,183.3))))*43758.55);}
float crack(vec2 x){
	vec2 i=floor(x);
	vec2 f=fract(x);
	float d1=8.;
	float d2=8.;
	for(int a=-1;a<=1;a++)for(int b=-1;b<=1;b++){
		vec2 o=vec2(float(a),float(b));
		vec2 r=o+cell_rand(i+o)-f;
		float d=dot(r,r);
		if(d<d1){d2=d1;d1=d;}else if(d<d2){d2=d;}
	}
	return sqrt(d2)-sqrt(d1);
}
void fragment(){
	vec2 p=pos.xz;
	vec3 broad=texture(grains,p*0.018).rgb;
	vec3 fine=texture(grains,p*0.116).rgb;
	float d=UV.x;
	float t=TIME;
	float forest=COLOR.r;
	float swamp=COLOR.g;
	float farm=COLOR.b;
	float dry=COLOR.a;
	float frost=smoothstep(264.,322.,chill+winter*117.+fresh*75.+21.*(broad.g-.5)+6.*(fine.r-.5));

	// Sand near the water.
	float sandlight=clamp(.51+.34*(broad.r-.5)+.10*(fine.r-.5)+.17*(fine.b-.5)+.05*(broad.b-.5),0.,1.);
	vec3 sand=mix(vec3(.829,.616,.371),vec3(1.075,.865,.607),sandlight);
	sand+=.0026*sin(p.x*15.+p.y*6.+15.*fine.r+6.*broad.r);
	float wet=1.0-smoothstep(0.,2.3,d+0.35*fine.r);
	sand=mix(sand,vec3(.83,.61,.38)+.09*(fine.g-.5),wet*.79*(1.-swamp));

	// Grass, steppe, farmland and forest floor.
	vec3 pasture=mix(vec3(.31,.435,.243),vec3(.63,.41,.18),fall)+.24*(broad.r-.5)+.16*(fine.g-.5);
	vec3 steppe=vec3(.62,.56,.33)+.18*(broad.r-.5)+.12*(fine.g-.5);
	pasture=mix(pasture,steppe,dry*(1.-fall*.5));
	if(farm>.02){
		// Fields: 40-90 m plots with their own crop and furrow direction.
		vec2 cell=floor(p/64.+vec2(.37*sin(p.y*.011),.31*sin(p.x*.013)));
		float h=hash(cell);
		vec2 dir=vec2(cos(h*6.28),sin(h*6.28));
		float rows=sin(dot(p,dir)*3.3);
		vec3 crop=h<.33?vec3(.71,.6,.3):(h<.66?vec3(.38,.5,.23):vec3(.45,.33,.22));
		crop=mix(crop,vec3(.6,.45,.25),fall*.6);
		crop*=1.+.09*rows+.1*(fine.r-.5);
		// Keep crops close to the grass around them so fields do not read as holes.
		crop=mix(crop,pasture,.35);
		vec2 edge=abs(fract(p/64.+vec2(.37*sin(p.y*.011),.31*sin(p.x*.013)))-.5);
		float margin=smoothstep(.47,.49,max(edge.x,edge.y));
		pasture=mix(pasture,mix(crop,pasture,margin),smoothstep(.25,.8,farm));
	}
	vec3 litter=mix(vec3(.25,.31,.17),vec3(.42,.29,.15),.35+.4*fall)+.2*(broad.g-.5)+.14*(fine.r-.5);
	pasture=mix(pasture,litter,forest*smoothstep(.3,.6,broad.r+.3*fine.g));
	vec3 mud=vec3(.29,.27,.17)+.12*(broad.r-.5)+.08*(fine.g-.5);
	pasture=mix(pasture,mud,swamp*smoothstep(.35,.7,broad.g+.4*fine.r));
	vec3 stone=vec3(.47,.46,.44)+.16*(broad.r-.5)+.1*(fine.b-.5);
	pasture=mix(pasture,stone,smoothstep(.88,.72,norm.y+.1*(fine.g-.5)));
	// Swamp pools have muddy banks, not beaches.
	sand=mix(sand,mud*.85,smoothstep(.15,.5,swamp));
	vec3 land=mix(sand,pasture,smoothstep(14.,26.,d+4.*(broad.r-.5))*(1.-wet*(1.-swamp)));

	// Town ground between the houses is worn grass and gravel paths.
	land=mix(land,mix(land,vec3(.5,.47,.41)+.06*(fine.r-.5),.35*smoothstep(.55,.8,broad.g)),urban);

	// Roads.
	float across=UV.y+.35*(broad.b-.5)*(1.-urban);
	float kind=UV2.y;
	if(across<7.){
		vec3 road=kind<1.5?vec3(.47,.37,.26):vec3(.47,.402,.324);
		road+=.075*(fine.b-.5);
		if(kind<1.5){
			float rut=1.-smoothstep(.1,.34,abs(across-.95)+.12*(fine.g-.5));
			road-=.07*rut;
			road=mix(road,land,(1.-smoothstep(.2,.5,across))*.35);
		}else{
			road-=.073*(1.-smoothstep(.11,.32,abs(abs(across-2.)-.94)));
		}
		if(kind>2.5){
			// Asphalt: even dark grey with faint wear, a thin centre line and edge lines.
			vec3 asphalt=vec3(.255,.262,.282)+.035*(fine.r-.5)+.025*(broad.g-.5);
			asphalt+=.03*(1.-smoothstep(.15,.45,abs(across-1.9)))*(1.-urban*.5);
			// Paint left from before the fall: faded, flaked off in places.
			float paint=.45*smoothstep(.35,.6,fine.g+.3*(broad.r-.5));
			asphalt=mix(asphalt,vec3(.72,.67,.5),(1.-smoothstep(.06,.12,across))*paint);
			asphalt=mix(asphalt,vec3(.7,.7,.66),(1.-smoothstep(.06,.11,abs(across-4.)))*(1.-urban)*paint);
			// Nobody has mended the road for years: a web of cracks, wider and greener
			// towards the edges, with grass and weeds pushing up through them.
			float worn=smoothstep(.35,.7,broad.g+.25*(fine.r-.5)+.12*smoothstep(1.5,4.6,across));
			float c1=crack(p*.55+.35*(fine.rg-.5));
			float c2=crack(p*1.9+.5*(fine.gb-.5));
			float split=(1.-smoothstep(.03,.07+.08*worn,c1))+(1.-smoothstep(.02,.05,c2))*worn;
			split=clamp(split,0.,1.);
			asphalt=mix(asphalt,asphalt*.55,split);
			vec3 weed=mix(vec3(.27,.34,.19),vec3(.42,.43,.26),fine.b)+.12*(fine.r-.5);
			weed=mix(weed,vec3(.5,.4,.24),fall*.6);
			float green=split*smoothstep(.45,.75,worn+.3*(fine.g-.5));
			// Grass reclaims the shoulders and whole patches of broken surface.
			green=max(green,smoothstep(.74,.9,worn+.2*(fine.b-.5)+.22*smoothstep(3.,4.6,across))*.85);
			asphalt=mix(asphalt,weed,green*(1.-frost));
			road=asphalt;
		}
		float width=kind<1.5?3.:4.6;
		land=mix(road,land,smoothstep(width,width+(kind>2.5?.12:1.4),across+(kind>2.5?0.:fine.r-.5)));
		if(kind>2.5 && urban>.01){
			// Curb and sidewalk slabs in towns and cities.
			vec3 slab=vec3(.6,.585,.55)+.04*(fine.g-.5);
			vec2 joint=abs(fract(p*.7)-.5);
			float seam=smoothstep(.42,.5,max(joint.x,joint.y));
			slab*=1.-.06*seam;
			// Weeds in the joints; some slabs gone, leaving earth and grass.
			vec2 tile=floor(p*.7);
			float gone=step(.82,fract(sin(dot(tile,vec2(41.3,17.9)))*4375.5));
			slab=mix(slab,vec3(.33,.42,.22)+.08*(fine.r-.5),clamp(seam*smoothstep(.4,.7,broad.g+fine.g*.4)+gone*.85,0.,1.)*(1.-frost));
			float walk=smoothstep(4.6,4.7,across)*(1.-smoothstep(6.6,6.8,across));
			land=mix(land,slab,walk*urban);
			land=mix(land,vec3(.74,.73,.7),(1.-smoothstep(.06,.14,abs(across-4.68)))*urban);
		}
	}

	// Snow over everything that is cold enough, with banks along the roads.
	vec3 snow=vec3(.87,.92,.98)+.145*(broad.b-.5)+.072*(fine.g-.5);
	vec3 packed=vec3(.65,.742,.806)+.075*(fine.b-.5);
	float on_road=1.-smoothstep(3.8,5.,across);
	vec3 white=mix(snow,packed,on_road);
	float bank=1.-smoothstep(.05,1.32,abs(across-5.2+.5*(broad.r-.5)));
	float crest=sin(.9*p.y+.19*p.x+4.*broad.g);
	white+=bank*(.068+.082*crest)+.034*crest*(broad.g+.22)-.046;
	vec3 col=mix(land,white,frost);
	if(frost>.001){
		vec2 crumbs=texture(grains,p*.37).rb-.5;
		vec2 uv=(p-track_corner+.126*crumbs)/96.;
		if(min(uv.x,uv.y)>0. && max(uv.x,uv.y)<1.){
			vec2 offset=vec2(-.52,1.)/768.;
			float cut=texture(tracks,uv).r;
			float near_side=texture(tracks,uv+offset).r;
			float far_side=texture(tracks,uv-offset).r;
			float print_depth=smoothstep(.05,.92,cut+.19*crumbs.x*cut);
			float lip=max(near_side,far_side)*(1.-print_depth);
			vec3 compressed=col*vec3(.704,.747,.823)+.103*(fine.g-.5);
			col=mix(col,compressed,print_depth*frost);
			col+=frost*(.16*(near_side-far_side)+lip*(.105+.27*crumbs.y));
		}
	}

	// Water: the sea and lakes, and murky shallow pools in swamps.
	if(d<1.45){
		float surge=(0.58*sin(t*1.34+p.x*.31+0.7*sin(.75*p.x))+0.27*sin(t*2.34-p.x*0.76)+0.54*(broad.g-.5))*(1.-swamp*.85);
		float depth=surge-d;
		vec2 flow=vec2(.005*t,-.013*t);
		vec3 a=texture(grains,p*vec2(.097,.178)+flow).rgb;
		vec3 b=texture(grains,p*vec2(.123,.198)-flow.yx).rgb;
		float n=a.r+b.r-1.;
		float k=depth+.84*n+1.4*(broad.r-.5);
		vec3 sea=mix(vec3(.835,.782,.55),vec3(.511,.719,.648),smoothstep(-1.,7.2,k));
		sea=mix(sea,vec3(.201,.355,.434),smoothstep(4.,21.,k+1.5*broad.r));
		sea=mix(sea,vec3(.063,.211,.315),smoothstep(19.,43.,k));
		sea+=.084*n+.05*(broad.g-.5)+.047*(a.g+b.g-1.);
		vec3 murk=mix(vec3(.31,.33,.2),vec3(.16,.22,.17),smoothstep(-.3,1.5,depth))+.05*n;
		sea=mix(sea,murk,swamp);
		// Cold water freezes over.
		vec3 ice=vec3(.72,.82,.88)+.08*(broad.b-.5)+.06*n;
		sea=mix(sea,ice,smoothstep(300.,330.,chill+winter*117.)*smoothstep(-.5,1.5,depth));
		col=mix(col,sea,smoothstep(-.15,1.55,depth+.18*n));
		float edge=abs(depth-.32+.41*n);
		float foam=(1.-smoothstep(.04,1.1,edge))*(.48+.6*a.r+.35*b.r)*(1.-swamp);
		float lace=smoothstep(.924,1.17,foam+.74*(a.g+b.g-1.)+.38*(fine.g-.5));
		float back=(1.-smoothstep(.05,.19,abs(depth-1.35+n*1.1)))*smoothstep(.51,.83,b.g)*(1.-swamp);
		col=mix(col,vec3(1.19,1.13,.98),clamp(lace+back*.54,0.,1.)*(1.-frost));
		vec2 rip=p*vec2(.27,.52);
		float shine=texture(grains,rip+flow*1.58).g*.73+texture(grains,rip*.82-flow.yx).g*.27+.083*n;
		float sx=(SCREEN_UV.x-.47)*2.;
		float glint=smoothstep(.637+sx*sx*.126-sparkle,.786+sx*sx*.156-sparkle,shine);
		col+=smoothstep(.3,3.,depth)*glint*vec3(.89,.85,.79)*(1.-swamp*.7);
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
	float ndl=dot(NORMAL,LIGHT);
	float br=clamp(.987+(ndl-.692)*.77,.46,1.18);
	vec3 shade=mix(vec3(.252,.258,.336),vec3(.37,.485,.68),smoothstep(264.,322.,chill+winter*117.+fresh*75.));
	vec3 shadow=mix(shade,vec3(1.025,1.,.955),ATTENUATION);
	DIFFUSE_LIGHT+=br*shadow*lighting;
}
