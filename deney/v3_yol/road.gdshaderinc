// Roads without pavements, for coast.gdshader: earth, gravel, thin asphalt and main roads are
// one scale (hard), so that one frays out into the next. What wheels and frost have done
// follows the road: off is metres from its middle, arc the metre along it.

float road_half(float hard){
	return hard<1.?mix(2.3,3.25,hard):(hard<2.?mix(3.25,2.9,hard-1.):mix(2.9,3.8,min(hard-2.,1.)));
}

vec3 country(vec3 land,vec2 p,float off,float hard,float age,float lost,float arc,vec3 broad,vec3 fine){
	float x=abs(off);
	vec3 mid=texture(grains,p*.047+.4).rgb;
	vec3 rough=texture(grains,p*.31).rgb;
	// Where two roads meet the metre jumps from one to the other: nothing is drawn along it there.
	float calm=1.-smoothstep(1.7,2.6,fwidth(arc)/max(fwidth(p.x)+fwidth(p.y),.0001));
	vec3 streak=texture(grains,mix(p*.04,vec2(off*.21,arc*.013),calm)).rgb;
	float wear=clamp(.12+.55*age+.5*(lost-.35),0.,1.);
	float wide=road_half(hard);

	// Earth: two ruts, packed and damp, with what fell between them.
	vec3 earth=mix(vec3(.41,.325,.225),vec3(.525,.43,.31),smoothstep(.3,.7,streak.r*.6+mid.b*.4))+.11*(fine.g-.5);
	float rut=1.-smoothstep(.14,.46,abs(x-.86)+.32*(mid.r-.5)+.12*(fine.r-.5));
	earth*=1.-.15*rut;
	earth=mix(earth,vec3(.31,.245,.175)+.05*(fine.b-.5),rut*smoothstep(.5,.68,mid.g)*.75);
	earth=mix(earth,vec3(.6,.555,.48)+.1*(fine.r-.5),smoothstep(.64,.72,rough.b)*(1.-.7*rut)*.65);
	// Gravel: pressed down where the wheels run, loose beside them.
	vec3 grit=mix(vec3(.435,.415,.38),vec3(.615,.595,.55),smoothstep(.34,.66,rough.g*.65+fine.b*.35))+.1*(fine.r-.5);
	float path=1.-smoothstep(.2,.62,abs(x-1.15)+.3*(mid.r-.5));
	grit=mix(grit,vec3(.45,.425,.385)+.07*(fine.g-.5),path*.6);
	grit*=1.-.2*smoothstep(.6,.72,rough.r)*(1.-path);
	float stones=smoothstep(.34,.66,hard+.7*(mid.g-.5)+.5*(rough.r-.5));
	vec3 bed=mix(earth,grit,stones);
	float body=1.-smoothstep(wide-.45,wide+.55,x+1.1*(mid.r-.5)+.7*(fine.r-.5)+.5*lost*(mid.b-.3));
	// Nobody drives here: green comes up the middle first.
	float middle=(1.-smoothstep(.12,.42+.34*lost,x+.4*(fine.r-.5)+.4*(mid.b-.5)))*(1.-smoothstep(.7,1.4,hard))*(.45+.5*lost);
	float tufts=smoothstep(.62,.72,fine.r*.5+mid.g*.5+.17*lost)*(1.-.75*max(rut,path))*(.3+.6*lost);
	vec3 col=mix(land,mix(bed,land,max(middle,tufts*(1.-smoothstep(1.6,2.,hard)))),body);
	if(hard<1.12)return col;

	// Asphalt lies on a bed of gravel that shows at its sides.
	float bench=1.-smoothstep(wide+.25,wide+1.25,x+1.3*(mid.r-.5)+.7*(fine.r-.5)+.9*lost*(mid.b-.25));
	vec3 shoulder=mix(earth,grit,.35+.5*smoothstep(.35,.65,mid.g));
	shoulder=mix(shoulder,land,smoothstep(.5,.64,fine.r*.45+mid.b*.55+.2*lost)*.8);
	col=mix(col,mix(land,shoulder,bench),smoothstep(1.35,1.8,hard));
	// Metres inside what is left of it. It breaks in plates, at the sides and where it ends.
	vec2 plate=floor(p*2.7+1.9*(mid.rg-.5));
	float chip=hash(plate)-.5;
	float ends=(hard-1.5)*3.4+1.5*(mid.g-.5)+.5*(rough.r-.5)+.55*chip;
	float inside=min(wide-x+(.1+.55*wear)*(.6*(rough.g-.62)+.55*chip-.9*max(mid.r-.52,0.)),ends);
	if(inside>-.16){
		float main_=clamp(hard-2.,0.,1.);
		vec3 tar=mix(vec3(.335,.34,.352),vec3(.288,.294,.318),main_)+.1*(fine.r-.5)+.09*(broad.g-.5)+.05*(rough.b-.5);
		tar=mix(tar,tar*1.09+vec3(.012,.012,.011),wear*.6);
		// Two wheels to a lane, polished; oil between them.
		float lane_=mix(1.42,1.86,main_);
		float wheel=1.-smoothstep(.12,.42,abs(abs(x-lane_)-.74)+.1*(streak.g-.5));
		float oil=1.-smoothstep(.1,.5,abs(x-lane_));
		tar+=.036*wheel-.03*oil*smoothstep(.35,.6,streak.b);
		tar-=.03*smoothstep(.55,.75,streak.r);
		if(calm>.4){
			// Mended with a machine: a dark sheet as wide as a lane, a tar line round it.
			float cell=floor(arc/17.);
			float a=hash(vec2(cell,floor(age*511.)));
			float b=hash(vec2(cell+.5,floor(age*377.)));
			if(a<.2+.35*(1.-wear)){
				float from=2.+b*8.;
				float long_=1.6+a*22.;
				float along=min(arc-cell*17.-from,from+long_-(arc-cell*17.));
				float side=b<.45?off:(b<.86?-off:x);
				float in_=min(along,min(side-.12+(b<.86?0.:9.),wide-.35-side))+.05*(fine.b-.5);
				tar=mix(tar,vec3(.205,.21,.226)+.05*(fine.b-.5)+.04*(rough.g-.5),smoothstep(0.,.04,in_)*.85);
				tar*=1.-.42*(1.-smoothstep(.03,.07,abs(in_)));
			}
			// Frost opens it across, every few metres; the older ones were sealed with tar.
			float gap=6.3;
			float at_=arc+.55*(texture(grains,vec2(off*.09,floor(arc/gap)*.37)).g-.5)*2.;
			float n=floor(at_/gap);
			float h=hash(vec2(n,7.+floor(age*97.)));
			float line=abs(at_-(n+.5)*gap-(h-.5)*3.);
			float reach=step(h,.35+.6*wear)*step(hash(vec2(n,3.)),.75+step(0.,off*(h-.4)));
			tar=mix(tar,vec3(.135,.137,.145),(1.-smoothstep(.025,.05+.05*step(.5,fract(h*7.)),line))*reach*.85);
			// The seam down the middle and the cracks beside the wheels.
			float seam=abs(off+.22*(streak.g-.5));
			tar=mix(tar,vec3(.15,.15,.155),(1.-smoothstep(.02,.055,seam))*smoothstep(.42,.55,mid.b+.3*wear-.05)*.8);
			float edge_=abs(wide-.62-x+.5*(streak.r-.5));
			tar=mix(tar,vec3(.16,.158,.155),(1.-smoothstep(.02,.05,edge_))*smoothstep(.5,.62,mid.g+.25*wear)*.8);
		}
		// Where the ground under it gave way it lies in small plates.
		vec2 warp=p*2.3+.9*(rough.rg-.5);
		vec2 q=abs(fract(warp+vec2(.5*mod(floor(warp.y),2.),0.))-.5);
		float net=smoothstep(.41,.47,max(q.x,q.y))*smoothstep(.61,.69,mid.r+.15*wear+.05*wheel);
		tar=mix(tar,mix(vec3(.15,.148,.145),vec3(.25,.29,.15)+.08*(fine.g-.5),smoothstep(.45,.8,lost)),net*.8);
		// Earth washed in from the sides, and what grows in it.
		float dust=smoothstep(wide-.75-1.1*lost,wide+.1,x+1.3*(mid.b-.5)+.5*(fine.r-.5));
		tar=mix(tar,vec3(.4,.345,.26)+.12*(fine.g-.5),dust*(.22+.5*lost));
		float moss=smoothstep(.6,.72,fine.b*.4+mid.b*.6+.22*lost*dust+.13*(lost-.5)-.05*wheel);
		tar=mix(tar,mix(vec3(.27,.335,.165)+.1*(fine.r-.5),land,.4),moss*(.2+.7*lost));
		// Its broken rim: pale stone above, its own shade on the gravel below.
		tar=mix(tar,vec3(.47,.455,.43)+.12*(fine.b-.5),(1.-smoothstep(.02,.1,inside))*.7);
		col*=1.-.42*smoothstep(-.15,-.02,inside)*(1.-.5*moss);
		col=mix(col,tar,step(0.,inside));
	}
	return col;
}
