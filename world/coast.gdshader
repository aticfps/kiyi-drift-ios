shader_type spatial;
render_mode cull_disabled, specular_disabled, ambient_light_disabled;
// Ground of every chunk. The world generator (world/land.gd sample) writes what each
// vertex is made of; this shader only paints it.
//   UV.x  distance to open water in metres (negative in the sea, lakes and pools)
//   UV.y  absolute distance across the nearest road
//   CUSTOM0.x the same with a sign per side, for paint near the centre line
//   CUSTOM0.yz which way a river runs, its length how much of a river it is
//   CUSTOM0.w 1 by lakes and rivers, 0 by the sea
//   UV2.x chill: how cold the place is; decides how much snow lies (world/climate.gd)
//   UV2.y road kind (1 dirt, 2 gravel, 3 paving)
//   COLOR forest, swamp, farmland, dryness
uniform sampler2D grains : repeat_enable, filter_linear_mipmap;
uniform sampler2D tracks : filter_linear, repeat_disable;
uniform vec2 track_corner=vec2(9999.);
varying vec3 pos;
varying vec3 norm;
uniform vec3 daylight=vec3(1.);
uniform float whole=0.;
#include "res://world/beams.gdshaderinc"
uniform vec4 flash=vec4(0.);
uniform float winter=0.;
uniform float fall=0.;
uniform float spring=0.;
uniform float parched=0.;
#include "res://world/snow.gdshaderinc"
#include "res://world/sight.gdshaderinc"
// Water is frozen where chill is above this.
uniform float ice_line=999.;
// See light.gdshaderinc.
uniform float soft=0.;
uniform float level=.692;
uniform float rain=0.;
uniform float wetness=0.;
// Lowers the glint threshold when 3D is drawn below panel resolution, so sparkles survive upscaling.
uniform float sparkle=0.;
#include "res://world/scorch.gdshaderinc"
varying float chill;
varying float pack;
varying float lane;
varying vec3 fresh;
// How hard the road is (1 earth, 2 gravel, 3 thin asphalt, 4 a main road; world/land.gd
// hard_of), how much of a pavement it has, how far gone it is, the metre on it.
varying vec4 made;

float hash(vec2 p){return fract(sin(dot(p,vec2(12.9898,78.233)))*43758.5453);}

// The holes in the roads, at the places world/surface.gd has them for the wheels.
float toss(ivec2 c,uint k){
	uint h=(uint(c.x)*374761393u)^(uint(c.y)*668265263u)^(k*2246822519u);
	h=(h^(h>>13u))*1274126177u;
	h=h^(h>>16u);
	return float(h&65535u)/65536.;
}
// Distance from the middle over the radius, and which way the middle lies.
vec3 pit_at(vec2 p){
	ivec2 c=ivec2(floor(p/8.));
	if(toss(c,1u)>.34)return vec3(9.,0.,0.);
	vec2 mid=(vec2(c)+.15+.7*vec2(toss(c,2u),toss(c,3u)))*8.;
	vec2 rel=p-mid;
	float r=length(rel);
	return vec3(r/(.34+.42*toss(c,4u)),rel/max(r,.01));
}

// Which field this is: kind, metres to its edge, the way its rows run. The same sum as
// plot() in world/land.gd, which also says what the numbers mean.
vec4 plot(vec2 p){
	ivec2 base=ivec2(floor(p/390.-.5));
	float best=1e12;
	float second=1e12;
	ivec2 c=ivec2(0);
	vec2 mid=vec2(0.);
	vec2 other=vec2(0.);
	for(int n=0;n<4;n++){
		ivec2 q=base+ivec2(n&1,n>>1);
		vec2 m=(vec2(q)+.3+.4*vec2(toss(q,1u),toss(q,2u)))*390.;
		float d=dot(p-m,p-m);
		if(d<best){second=best;other=mid;best=d;c=q;mid=m;}
		else if(d<second){second=d;other=m;}
	}
	float edge=(second-best)/(2.*distance(mid,other));
	float a=toss(c,3u)*3.14159265;
	vec2 way=vec2(cos(a),sin(a));
	vec2 q=vec2(dot(p-mid,way),dot(p-mid,vec2(-way.y,way.x)));
	q+=vec2(6.*sin(q.y*.017+a*7.),5.*sin(q.x*.013+a*5.));
	float wide=30.+30.*toss(c,4u);
	float long_=88.+86.*toss(c,5u);
	int row=int(floor(q.y/wide));
	float side=q.y-float(row)*wide;
	int own=c.x*31+c.y;
	q.x+=toss(ivec2(row,own),6u)*long_;
	int col=int(floor(q.x/long_));
	float end=q.x-float(col)*long_;
	edge=min(edge,min(min(side,wide-side),min(end,long_-end)));
	float die=toss(ivec2(col*57+row,own),10u);
	return vec4(die<.27?0.:(die<.47?1.:(die<.6?2.:(die<.83?3.:4.))),edge,way);
}

#include "res://world/road.gdshaderinc"

void vertex(){
	pos=VERTEX;
	norm=NORMAL;
	chill=UV2.x;
	pack=snow_at(chill);
	lane=CUSTOM0.x;
	fresh=CUSTOM0.yzw;
	made=CUSTOM1;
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
	float frost=snow_cover(pack,.55*(broad.g-.5)+.2*(fine.r-.5));

	// Sand near the water.
	float sandlight=clamp(.51+.34*(broad.r-.5)+.10*(fine.r-.5)+.17*(fine.b-.5)+.05*(broad.b-.5),0.,1.);
	vec3 sand=mix(vec3(.829,.616,.371),vec3(1.075,.865,.607),sandlight);
	sand+=.0026*sin(p.x*15.+p.y*6.+15.*fine.r+6.*broad.r);
	float wet=1.0-smoothstep(0.,2.3,d+0.35*fine.r);
	// Lakes and rivers lie in gravel and dark earth instead.
	float sweet=fresh.z*step(d,30.);
	float river=min(length(fresh.xy),1.);
	if(sweet>.01){
		vec3 stones=texture(grains,p*.43).rgb;
		vec3 gravel=mix(vec3(.4,.375,.32),vec3(.58,.56,.51),smoothstep(.35,.68,stones.g))+.1*(fine.r-.5);
		gravel=mix(gravel,vec3(.33,.3,.2),smoothstep(.45,.65,broad.g)*.6);
		sand=mix(sand,gravel,sweet);
	}
	sand=mix(sand,vec3(.83,.61,.38)+.09*(fine.g-.5),wet*.79*(1.-swamp)*(1.-.75*sweet));

	// Grass, steppe, farmland and forest floor.
	vec3 green=mix(vec3(.31,.435,.243),vec3(.345,.51,.205),spring);
	green=mix(green,vec3(.5,.475,.27),parched*.5);
	green=mix(green,vec3(.53,.42,.215),fall);
	// Dead grass until spring.
	vec3 pasture=mix(green,vec3(.47,.42,.3),winter)+.24*(broad.r-.5)+.16*(fine.g-.5);
	if(spring>.02){
		vec2 bed=floor(p*4.7);
		float bloom=hash(bed);
		if(bloom>.95){
			vec3 petal=bloom<.968?vec3(.96,.85,.34):(bloom<.986?vec3(.95,.94,.9):vec3(.84,.36,.42));
			pasture=mix(pasture,petal,spring*smoothstep(.47,.6,broad.g)*(1.-forest)*(1.-dry));
		}
	}
	vec3 steppe=vec3(.57,.55,.34)+.18*(broad.r-.5)+.12*(fine.g-.5);
	steppe=mix(steppe,vec3(.47,.52,.27),spring*.6);
	// Bare, cracked earth between the grass, in long streaks.
	float bald=smoothstep(.53,.68,texture(grains,p*vec2(.021,.0083)+.31).g+.16*(fine.r-.5));
	steppe=mix(steppe,vec3(.59,.51,.37)+.1*(fine.b-.5),bald*.6);
	pasture=mix(pasture,steppe,dry*(1.-fall*.5));
	// Worn turf: thin, pale patches with soil in them, never quite the same green twice.
	vec3 clod=texture(grains,p*.047+.17).rgb;
	pasture*=.9+.34*smoothstep(.3,.7,clod.b)-.1*smoothstep(.56,.7,clod.r);
	pasture=mix(pasture,vec3(.47,.4,.27)+.1*(fine.b-.5),smoothstep(.6,.74,clod.g+.18*(fine.r-.5))*.42*(1.-forest));
	// The edge of the farmed land frays out into the meadows.
	float tilled=smoothstep(.4,.56,farm+.45*(clod.r-.5)+.2*(fine.g-.5));
	if(tilled>.01){
		vec4 field=plot(p);
		// Along the rows the soil keeps its colour, across them it changes: drawn from the
		// same grain as everything else, so that no two furrows are alike.
		vec2 q=vec2(dot(p,field.zw),dot(p,vec2(-field.w,field.z)));
		vec3 furrow=texture(grains,vec2(q.x*.017,q.y*.153)+field.x*.37).rgb;
		float rows=sin(q.y*5.98+1.6*(broad.r-.5))*smoothstep(.36,.6,texture(grains,vec2(q.x*.011,q.y*.023)).b);
		float weeds=smoothstep(.5,.66,clod.r+.24*(fine.g-.5));
		vec3 soil=mix(vec3(.43,.34,.235),vec3(.51,.41,.29),furrow.r)+.09*(fine.b-.5);
		vec3 crop=soil;
		float grown=weeds;
		if(field.x<.5){crop=mix(soil,vec3(.68,.57,.31)+.1*(furrow.g-.5),.72);grown*=.55;}
		else if(field.x<1.5){crop=mix(soil,vec3(.34,.44,.2)+.1*(furrow.g-.5),.8);grown*=.5;}
		else if(field.x<2.5){crop=soil*(1.+.09*rows);grown*=.75;}
		else if(field.x<3.5){crop=mix(soil,pasture,.72);grown=max(grown,.5);}
		else{crop=mix(soil,vec3(.66,.57,.37)+.12*(furrow.b-.5),.6)*(1.+.05*rows);grown*=.6;}
		crop=mix(crop,vec3(.36,.49,.21)+.1*(furrow.g-.5),spring*.45);
		crop=mix(crop,vec3(.5,.41,.28)+.08*(furrow.r-.5),max(fall*.5,winter*.8));
		crop=mix(crop,pasture,grown);
		// Between the fields the grass has never been turned over.
		float strip=smoothstep(.7,1.9,field.y+1.1*(fine.r-.5)+.9*(clod.g-.5));
		pasture=mix(pasture,crop,tilled*strip);
	}
	vec3 litter=mix(vec3(.25,.31,.17),vec3(.42,.29,.15),.35+.4*max(fall,winter))+.2*(broad.g-.5)+.14*(fine.r-.5);
	pasture=mix(pasture,litter,forest*smoothstep(.3,.6,broad.r+.3*fine.g));
	vec3 mud=vec3(.29,.27,.17)+.12*(broad.r-.5)+.08*(fine.g-.5);
	// Wet moss and sedge in patches, black mud between them.
	vec3 moss=mix(vec3(.33,.355,.17),vec3(.41,.35,.21),max(fall,winter))+.24*(broad.b-.5)+.12*(fine.g-.5);
	pasture=mix(pasture,moss,swamp*.94);
	pasture=mix(pasture,mud,swamp*smoothstep(.36,.6,broad.g+.4*(fine.r-.5)));
	vec3 stone=vec3(.44,.45,.465)+.16*(broad.r-.5)+.1*(fine.b-.5);
	// Short alpine grass above the trees, then scree and bare rock.
	float high=smoothstep(302.,345.,chill+34.*(broad.g-.5));
	vec3 alpine=mix(vec3(.42,.47,.27),vec3(.52,.47,.31),max(max(fall,winter),parched*.4))+.17*(broad.b-.5)+.12*(fine.g-.5);
	pasture=mix(pasture,alpine,high);
	vec3 rubble=texture(grains,p*.31).rgb;
	vec3 scree=vec3(.43,.45,.475)+.14*(broad.r-.5)+.2*(rubble.g-.5)+.1*(fine.b-.5);
	pasture=mix(pasture,scree,smoothstep(365.,455.,chill+150.*(broad.r-.5)+30.*(fine.g-.5)));
	// Steep ground: rain keeps it bare. Earth and soft stone in beds that follow the height,
	// washed out in runnels, with grass holding on where it can; grey rock in the cold.
	float steep=smoothstep(.9,.7,norm.y+.3*(clod.g-.5)+.16*(fine.g-.5)+.12*(broad.b-.5));
	if(steep>.01){
		float beds=texture(grains,p*.037+pos.y*vec2(.031,.079)).g;
		vec3 bare=mix(vec3(.45,.37,.265),vec3(.54,.46,.345),smoothstep(.34,.66,beds+.25*(rubble.r-.5)));
		bare=mix(bare,stone*(.82+.4*beds),smoothstep(250.,300.,chill+40.*(broad.g-.5)));
		bare+=.16*(rubble.g-.5)+.1*(fine.b-.5);
		pasture=mix(pasture,bare,steep);
	}
	// Swamp pools have muddy banks, not beaches.
	sand=mix(sand,mud*.85,smoothstep(.15,.5,swamp));
	vec3 land=mix(sand,pasture,smoothstep(mix(14.,1.6,sweet),mix(26.,4.6,sweet),d+mix(4.,3.2,sweet)*(broad.r-.5)+sweet*1.6*(fine.g-.5))*(1.-wet*(1.-swamp)));

	// Roads.
	// Between two roads that part the signs are opposite too; only trust them where the middle
	// of a road can lie between two vertices.
	float across=UV.y<2.15?abs(lane+.55*(broad.b-.5)):abs(UV.y+.55*(broad.b-.5));
	float kind=UV2.y;
	// A motorway is told from a street by .45; its distances across are halved.
	bool fast=kind>3.2;
	if(kind>2.5 && !fast && across<16. && (made.x<.5 || made.y>.02)){
		vec2 blocks=p*vec2(1.52,2.62);
		blocks.x+=.5*mod(floor(blocks.y),2.);
		vec2 edge=abs(fract(blocks)-.5);
		float grout=smoothstep(.413,.5,max(edge.x,edge.y));
		vec3 court=vec3(.545,.494,.418)+.1*(fine.g-.5)+.12*(broad.r-.5)-.068*grout;
		// Slabs between the pavement and the houses; behind them grass has always been.
		land=mix(land,mix(court,land,smoothstep(8.6,11.4,across+2.6*(fine.r-.5)+1.6*(broad.b-.5))),made.x<.5?1.:smoothstep(.3,.62,made.y+.5*(broad.r-.5)));
	}
	// How far nature has taken the roads back here: the same sum as Land.forsaken.
	float lost=(1.-1.6*whole)*smoothstep(-.7,1.5,sin(p.x*.021+1.7*sin(p.y*.0131))+sin(p.y*.0243-1.3*sin(p.x*.0117)+2.1));
	// The bed of a railway: grey stone, rusty between the rails, weeds from the sides.
	bool track=made.x>.5?made.y<-.5:kind>2.12 && kind<2.38;
	if(track && across<5.){
		vec3 stone=vec3(.40,.375,.35)+.2*(fine.b-.5)+.1*(fine.g-.5);
		stone=mix(stone,vec3(.36,.25,.18)+.12*(fine.g-.5),(1.-smoothstep(.9,1.5,across))*.55);
		float weeds=smoothstep(.62-.3*lost,.8-.25*lost,broad.g*.6+fine.r*.4);
		stone=mix(stone,land,weeds*(.35+.6*lost));
		land=mix(stone,land,smoothstep(1.9,3.1,across+.8*(fine.r-.5)));
	}
	// Streets with pavements are painted here, all other roads in road.gdshaderinc.
	float half_way=4.55;
	bool street=true;
	if(made.x>.5 && !fast && !track){
		street=made.y+.1*(broad.g-.5)>.5;
		half_way=mix(road_half(made.x-1.),4.55,clamp(made.y,0.,1.));
		if(!street && across<8.){
			float side_=UV.y<2.15?lane:sign(lane)*UV.y;
			land=country(land,p,side_+.3*(broad.b-.5),made.x-1.,made.z,lost,made.w,broad,fine);
		}
	}
	if(across<7. && !track && street){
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
			vec2 tile=floor(p*6.);
			float cracks=texture(grains,tile*.017).g+.22*(fine.g-.5);
			vec3 paving=vec3(.262,.269,.302)+.108*(fine.r-.5)+.08*(broad.g-.5);
			// Faded wheel paths, utility cuts and hairline fractures in world space.
			float rut=fast?1.-smoothstep(.06,.3,abs(abs(abs(across-2.17)-.78)-.4)):1.-smoothstep(.12,.54,abs(abs(across-2.)-.86));
			paving+=rut*.034-.026*smoothstep(3.55,4.35,across);
			vec2 block=p*vec2(.087,.118);
			vec3 wear=texture(grains,(floor(block)+.5)*.071).rgb;
			vec2 patch=fract(block)+.48*(wear.rg-.5)+.035*(fine.rg-.5);
			float inset=max(abs(patch.x-.52)*(3.+wear.b*3.),abs(patch.y-.45)*(5.+wear.g*4.));
			float repaired=(1.-smoothstep(.91,1.,inset))*smoothstep(.5,.64,wear.b);
			paving=mix(paving,vec3(.184,.19,.208)+.06*(fine.b-.5),repaired*.65);
			float split=abs(broad.b-.5+.065*(fine.g-.5));
			float fracture=(1.-smoothstep(.002,.014,split))*smoothstep(.55,.68,broad.g);
			paving*=1.-.32*fracture*(1.-whole);
			paving=mix(paving,vec3(.225,.23,.25)+.05*(fine.r-.5)+.03*(broad.g-.5)+rut*.02,.75*whole);
			road=mix(paving,road*.64,smoothstep(.66,.82,cracks)*(1.-whole));
			// Long cracks the frost opened, in plates; dark at first, then full of moss.
			vec2 warp=p*.31+.9*(broad.rg-.5);
			vec2 gap=abs(fract(warp+vec2(.5*mod(floor(warp.y),2.),0.))-.5);
			float plates=smoothstep(.5-.022-.03*lost,.5-.006,max(gap.x,gap.y)+.05*(fine.b-.5))*smoothstep(.36,.6,broad.r+.5*lost-.1);
			road=mix(road,mix(vec3(.13,.13,.135),vec3(.24,.29,.15)+.08*(fine.g-.5),smoothstep(.25,.7,lost)),plates*.85*(1.-whole));
			road+=vec3(.16,.14,.116)*smoothstep(3.58,4.6,across);
			// Earth and old leaves washed against the kerb, and what grows in them.
			float edge_=smoothstep(4.35-1.5*lost,4.5,across+1.3*(broad.g-.5)+.7*(fine.r-.5));
			road=mix(road,vec3(.33,.27,.185)+.12*(fine.g-.5),edge_*(.3+.6*lost)*(1.-.9*whole));
			float green_=smoothstep(.62,.8,fine.b*.5+broad.r*.5+.42*lost*edge_+.12*(lost-.5));
			road=mix(road,vec3(.27,.34,.17)+.1*(fine.r-.5),green_*(.25+.6*lost)*(1.-whole));
		}else{
			// Nobody drives here: green comes in from the sides and up the middle.
			float half_=kind<1.5?2.7:4.1;
			float in_=smoothstep(half_-1.7*lost-.2,half_+.3,across+1.1*(fine.g-.5)+.9*(broad.r-.5));
			float mid_=(1.-smoothstep(.22+.32*lost,.5+.42*lost,across+.3*(fine.r-.5)))*(kind<1.5?1.:.45);
			road=mix(road,land,max(in_,mid_)*(.25+.65*lost)*(1.-whole));
		}
		float width=kind<1.5?3.:4.6;
		if(fast){
			// The strip in the middle has gone wild; at the sides the asphalt crumbles into gravel.
			float mid=.5+.16*lost+.12*(fine.r-.5);
			vec3 strip=mix(vec3(.4,.34,.24)+.1*(fine.g-.5),land,.35+.6*smoothstep(.3,.6,broad.g+.4*lost-.1));
			road=mix(road,vec3(.5,.49,.45)+.07*(fine.b-.5),smoothstep(.44,.48,UV.y)*(1.-smoothstep(.54,.58,UV.y))*(1.-.6*lost));
			road=mix(strip,road,smoothstep(mid-.05,mid+.03,across));
			vec3 gravel=vec3(.47,.43,.36)+.12*(fine.b-.5);
			road=mix(road,gravel,smoothstep(4.35,4.6,across+.3*(fine.r-.5)));
			land=mix(road,land,smoothstep(4.95,5.7,across+.7*(fine.r-.5)));
		}else if(kind>2.5){
			vec2 joints=abs(fract(p*.82)-.5);
			float seam=smoothstep(.442,.498,max(joints.x,joints.y));
			vec3 walk=vec3(.56,.535,.493)+.085*(fine.g-.5)-.074*seam;
			// Moss in the joints, some slabs gone.
			walk=mix(walk,vec3(.3,.35,.19)+.1*(fine.r-.5),seam*(.2+.7*lost)*(1.-whole)*smoothstep(.35,.6,broad.g+.25*lost));
			float slab=hash(floor(p*.82-.5));
			walk=mix(walk,vec3(.36,.31,.225)+.12*(fine.b-.5),step(.985-.09*lost,slab)*(1.-whole));
			// The kerb: a row of pale stones a hand high, and the gutter they shade.
			float stones=1.-smoothstep(.12,.17,abs(UV.y-4.74));
			float joint=smoothstep(.46,.49,abs(fract((p.x*.71+p.y*.71)*.9)-.5));
			walk=mix(walk,vec3(.66,.64,.59)+.07*(fine.r-.5)-.16*joint,stones);
			walk*=1.-.2*(1.-smoothstep(.03,.12,abs(UV.y-4.96)));
			road*=1.-.34*smoothstep(4.24,4.5,UV.y);
			land=mix(mix(road,walk,smoothstep(4.52,4.63,UV.y)),land,smoothstep(6.38,6.74,UV.y));
		}else{
			land=mix(road,land,smoothstep(width,width+1.4,across+fine.r-.5));
		}
	}

	// Holes: broken edge, bare grit inside, the far wall lit and the near one in shade.
	float hole=0.;
	if(whole<.5 && across<half_way-.1){
		vec3 pit=pit_at(p);
		float rim=pit.x+.62*(texture(grains,p*.31).r-.5)+.4*(fine.r-.5);
		if(rim<1.25){
			hole=(1.-smoothstep(.72,.95,rim))*(1.-smoothstep(half_way-.95,half_way-.15,across));
			vec3 grit=mix(vec3(.36,.31,.25),vec3(.22,.2,.185),step(street?2.5:1.75,street?kind:made.x-1.))+.12*(fine.g-.5);
			land=mix(land,land*.8,(1.-smoothstep(.95,1.22,rim))*(1.-smoothstep(half_way-.95,half_way-.15,across)));
			land=mix(land,grit*(.86-.42*dot(pit.yz,normalize(vec2(.5,.85)))*smoothstep(.25,.8,rim)),hole);
		}
	}

	// In a marsh water stands between the tussocks whatever the weather.
	if(swamp>.35 && d>1.45 && across>5. && norm.y>.9){
		float seep=.7*texture(grains,p*.041+.31).g+.3*fine.r;
		float stand=smoothstep(.545,.575,seep)*smoothstep(.35,.75,swamp)*smoothstep(5.,7.,across);
		land*=1.-.34*smoothstep(.48,.55,seep)*smoothstep(.35,.75,swamp);
		vec3 brown=mix(vec3(.13,.155,.115),vec3(.25,.315,.29),smoothstep(.35,.7,broad.g+.3*(fine.g-.5)));
		brown=mix(brown,vec3(.66,.74,.78),smoothstep(-14.,14.,chill-ice_line));
		land=mix(land,brown,.86*stand*(1.-frost));
	}

	// Water collects in irregular depressions and tyre grooves. Do not
	// paint standing water on steep slopes, shore foam or the snow pack.
	if(wetness>.005 && d>1.45){
		float damp=wetness*(1.-frost)*smoothstep(1.45,4.,d);
		land*=1.-damp*(.14+.24*(1.-smoothstep(4.,8.,across)));
		if(across<6. && norm.y>.97){
			float basin=.61*texture(grains,p*vec2(.094,.14)).r+.39*broad.g;
			basin+=.077*(1.-smoothstep(.08,.55,abs(abs(across-2.)-.91)));
			float pool=smoothstep(.74-.14*damp,.84-.14*damp,basin);
			pool=max(pool,hole*smoothstep(.1,.4,damp));
			pool*=smoothstep(.97,.998,norm.y)*(1.-smoothstep(4.1,5.7,across))*damp;
			vec3 sheen=mix(vec3(.19,.25,.29),vec3(.49,.57,.64),broad.b);
			if(rain>.1 && pool>.06){
				vec2 cell=p*1.62;
				float age=fract(t*1.93+hash(floor(cell)));
				float ring=abs(length(fract(cell)-.5)-age*.45);
				sheen+=vec3(.35)*(1.-smoothstep(.018,.054,ring))*(1.-age)*rain;
			}
			// Each working headlight leaves its own streak on standing water.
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

	// Where a wildfire went: soot with pale ash in it, embers while it glows.
	float ember=0.;
	vec2 scorched=burnt_at(p);
	if(scorched.x>.01){
		float soot=smoothstep(.24,.52,scorched.x+.34*(fine.g-.5)+.4*(broad.r-.5));
		vec3 ash=mix(vec3(.105,.096,.09),vec3(.31,.3,.29),smoothstep(.56,.76,broad.b+.35*(fine.r-.5)))+.07*(fine.b-.5);
		land=mix(land,ash,soot*.95);
		ember=soot*scorched.y*smoothstep(.6,.84,fine.r+.14*sin(t*2.1+p.x*1.7+p.y*2.3))*.85;
	}

	// Grass that wheels and feet have pressed down, and the soil that shows through it.
	vec2 trod=(p-track_corner)/96.;
	if(frost<.4 && across>half_way-1.1 && d>3. && min(trod.x,trod.y)>0. && max(trod.x,trod.y)<1.){
		float laid=smoothstep(.05,.55,texture(tracks,trod).r+.1*(fine.r-.5));
		if(laid>.01){
			vec3 bed=mix(land*1.12+vec3(.085,.07,.03),vec3(.42,.345,.235)+.1*(fine.b-.5),laid*laid*smoothstep(.36,.66,clod.g+.3*(fine.g-.5)));
			land=mix(land,bed,laid*.85);
		}
	}

	// Snow over everything that is cold enough. A dusting lies in patches with grass and
	// stones through it; from a hand deep on it is a surface of its own, with drifts.
	vec3 col=land;
	if(frost>.001){
		vec3 grit=texture(grains,p*.37).rgb;
		float thaw=thawing(chill);
		float deep=smoothstep(5.,38.,pack);
		float on_road=1.-smoothstep(half_way-.95,half_way+.85,across);
		float cover=smoothstep(.24,.6,frost+.5*(grit.g-.5)-.3*thaw*(1.-deep));
		// Tufts and clods stick out until they are buried.
		float tuft=smoothstep(.57,.66,mix(fine.b,grit.r,.45)+.55*(broad.r-.5))*(1.-smoothstep(3.,17.,pack))*(1.-on_road);
		cover*=1.-.8*tuft;
		vec3 white=vec3(.885,.93,.985)+.09*(broad.b-.5)+.05*(fine.g-.5)+.035*(grit.b-.5);
		// Drifts lie across the wind: the side towards the sun is bright, the lee is blue.
		vec2 q=vec2(dot(p,vec2(.83,.56))*.071,dot(p,vec2(-.56,.83))*.027);
		float rise=texture(grains,q).g-texture(grains,q+vec2(.026,.004)).g;
		vec2 q2=vec2(dot(p,vec2(.55,.835))*.183,dot(p,vec2(-.835,.55))*.069)+.11*broad.rg;
		float ripple=texture(grains,q2).r-texture(grains,q2+vec2(.034,.006)).r;
		float relief=(rise*.5+ripple*.24*smoothstep(.35,.62,broad.b+.3*(fine.b-.5)))*(.2+.65*deep)*(1.-.65*on_road);
		white+=relief*vec3(1.,.92,.78);
		// A road shows as a smooth, shallow hollow between its verges.
		white-=vec3(.105,.085,.05)*on_road*(1.-.4*deep);
		float verge=smoothstep(half_way-1.15,half_way,across)*(1.-smoothstep(half_way,half_way+1.9,across+1.2*(broad.r-.5)));
		white+=.055*verge*deep;
		// Thaw: grey, wet and heavy, slush on the roads.
		white=mix(white,white*vec3(.8,.83,.86),thaw*(.45+.3*on_road));
		col=mix(land*(1.-.22*thaw),white,cover);
		vec2 uv=(p-track_corner+.126*(grit.rb-.5))/96.;
		if(min(uv.x,uv.y)>0. && max(uv.x,uv.y)<1.){
			vec2 offset=vec2(-.52,1.)/768.*(1.+.7*deep);
			float cut=texture(tracks,uv).r;
			float near_side=texture(tracks,uv+offset).r;
			float far_side=texture(tracks,uv-offset).r;
			if(cut+near_side+far_side>.01){
				float print_depth=smoothstep(.05,.92,cut+.19*(grit.r-.5)*cut);
				float lip=max(near_side,far_side)*(1.-print_depth);
				// Little snow is pressed away to the wet ground, more is packed into a floor,
				// and a deep trench lies in its own blue shade.
				float through=1.-smoothstep(3.,9.,pack-4.*thaw);
				vec3 floor_=mix(white*vec3(.74,.785,.85)+.05*(fine.g-.5),white*vec3(.5,.59,.76),deep);
				floor_=mix(floor_,land*.62+.04*(fine.r-.5),through*(.55+.45*smoothstep(.4,.6,grit.g+.3*print_depth)));
				col=mix(col,floor_,print_depth*frost);
				float wall=near_side-far_side;
				col+=frost*(wall*vec3(1.,.95,.85)*mix(.1,.42,deep)+lip*(.08+.1*deep+.27*(grit.b-.5)));
			}
		}
	}

	// Water: the sea and lakes, and murky shallow pools in swamps.
	if(d<1.45){
		float surge=(0.58*sin(t*1.34+p.x*.31+0.7*sin(.75*p.x))+0.27*sin(t*2.34-p.x*0.76)+0.54*(broad.g-.5))*(1.-swamp*.85)*(1.-.72*sweet)*(1.-.7*river);
		float depth=surge-d;
		vec2 flow=vec2(.005*t,-.013*t);
		vec3 a=texture(grains,p*vec2(.097,.178)+flow).rgb;
		vec3 b=texture(grains,p*vec2(.123,.198)-flow.yx).rgb;
		float rapid=0.;
		if(river>.02){
			// The pattern is carried along in two turns that take over from each other.
			vec2 way=fresh.xy/max(length(fresh.xy),.001);
			float ta=fract(t*.31);
			float tb=fract(t*.31+.5);
			vec3 ra=texture(grains,p*.21-way*ta*.62).rgb;
			vec3 rb=texture(grains,p*.21+.37-way*tb*.62).rgb;
			vec3 run=mix(ra,rb,abs(ta*2.-1.));
			// Streaks lie along the current.
			vec3 long_=texture(grains,vec2(dot(p,way)*.05-t*.11,dot(p,vec2(-way.y,way.x))*.34)).rgb;
			a=mix(a,run,river);
			b=mix(b,run.gbr,river);
			rapid=river*smoothstep(.56,.74,run.g*.62+long_.r*.42+.12*smoothstep(-2.6,-.2,d));
		}
		float n=a.r+b.r-1.;
		float k=depth+.84*n+1.4*(broad.r-.5);
		vec3 sea=mix(vec3(.835,.782,.55),vec3(.511,.719,.648),smoothstep(-1.,7.2,k));
		sea=mix(sea,vec3(.201,.355,.434),smoothstep(4.,21.,k+1.5*broad.r));
		sea=mix(sea,vec3(.063,.211,.315),smoothstep(19.,43.,k));
		sea+=.084*n+.05*(broad.g-.5)+.047*(a.g+b.g-1.);
		if(sweet>.01){
			// Fresh water is darker and greener than the sea, clear over the stones near the bank.
			vec3 inland=mix(vec3(.47,.47,.36),vec3(.3,.42,.37),smoothstep(-.8,2.2,k));
			inland=mix(inland,vec3(.155,.29,.31),smoothstep(1.6,8.,k+.8*broad.r));
			inland=mix(inland,vec3(.07,.185,.245),smoothstep(14.,40.,k));
			inland+=.1*n+.05*(broad.g-.5);
			sea=mix(sea,inland,sweet);
			sea=mix(sea,vec3(.8,.87,.86),rapid*.42);
		}
		vec3 murk=mix(vec3(.31,.33,.2),vec3(.16,.22,.17),smoothstep(-.3,1.5,depth))+.05*n;
		sea=mix(sea,murk,swamp);
		// Cold water freezes over.
		vec3 ice=vec3(.72,.82,.88)+.08*(broad.b-.5)+.06*n;
		sea=mix(sea,ice,smoothstep(-14.,14.,chill-ice_line)*smoothstep(-.5,1.5,depth));
		col=mix(col,sea,smoothstep(-.15,1.55,depth+.18*n));
		float edge=abs(depth-.32+.41*n);
		float foam=(1.-smoothstep(.04,1.1,edge))*(.48+.6*a.r+.35*b.r)*(1.-swamp)*(1.-.45*sweet);
		float lace=smoothstep(.924,1.17,foam+.74*(a.g+b.g-1.)+.38*(fine.g-.5));
		float back=(1.-smoothstep(.05,.19,abs(depth-1.35+n*1.1)))*smoothstep(.51,.83,b.g)*(1.-swamp);
		col=mix(col,vec3(1.19,1.13,.98),clamp(lace+back*.54,0.,1.)*(1.-frost));
		vec2 rip=p*vec2(.27,.52);
		float shine=texture(grains,rip+flow*1.58).g*.73+texture(grains,rip*.82-flow.yx).g*.27+.083*n;
		float sx=(SCREEN_UV.x-.47)*2.;
		float glint=smoothstep(.637+sx*sx*.126-sparkle,.786+sx*sx*.156-sparkle,shine);
		col+=smoothstep(.3,3.,depth)*glint*vec3(.89,.85,.79)*(1.-swamp*.7)*(1.-.75*river);
	}
	// As in house.gdshader: nothing is brighter than snow.
	ALBEDO=clamp(col,0.,1.2);
	EMISSION=vec3(1.15,.36,.06)*ember;
}
void light(){
	vec3 lighting=daylight;
	if(flash.w>0.)lighting+=vec3(1.45,.69,.22)*flash.w*(1.-smoothstep(.28,3.1,distance(pos,flash.xyz)));
	float ndl=clamp(dot(NORMAL,LIGHT),-1.,1.);
	float br=clamp(.987+(ndl-level)*.77,.46,1.18);
	vec3 shade=mix(vec3(.252,.258,.336),vec3(.37,.485,.68),snow_cover(pack,0.));
	vec3 shadow=mix(shade,vec3(1.025,1.,.955),mix(ATTENUATION,.8,soft));
	vec3 all=br*shadow*lighting;
	if(dark>.001)all+=beams(pos,norm,1.);
	DIFFUSE_LIGHT+=all*sight_light(pos.xz);
}
