shader_type spatial;
render_mode cull_disabled, specular_disabled, ambient_light_disabled;
// Pistin yüzeyi ve iki yanındaki şerit. Asfaltın, toprağın, karın ve tekerlek izlerinin
// boyası oyundaki world/coast.gdshader ile aynı kökten gelir.
//   UV.x  yolun ortasına metre, sağa artı      UV.y  başlangıçtan metre
//   UV2.x eğrilik (bordür nerede), UV2.y ne kadar soğuk
uniform sampler2D grains : repeat_enable, filter_linear_mipmap;
uniform sampler2D tracks : filter_linear, repeat_disable;
uniform vec2 track_corner=vec2(9999.);
// Yolun yarı genişliği noktadan noktaya değişir: CUSTOM0.x.
varying float half_;
#include "res://world/desert.gdshaderinc"
// 1 toprak, 2 çakıl, 3 asfalt.
uniform float kind=3.;
uniform float total=800.;
// Ucu açık yolda bitiş çizgisinin metresi.
uniform float goal=-1.;
// Yolun dışı da sert mi, ve neyle kaplı: 0 rıhtım betonu, 1 şehir kaldırımı, 2 asfalt saha,
// 3 yağlı fabrika sahası, 4 otopark.
uniform float yard=0.;
uniform float lot=0.;
// Aşağıdaki şehrin sokak lambaları: ışıkları boyadır, gerçek lamba harcamaz.
uniform float pools=0.;
// Yoldaki boya: 0 yarış, 1 şehir, 2 otoyol, 3 otopark, 4 pist ve taksi yolu, 5 drift, 6 dağ yolu, 7 Arnavut kaldırımı.
uniform float marks=0.;
uniform vec3 daylight=vec3(1.);
#include "res://world/beams.gdshaderinc"
#include "res://world/snow.gdshaderinc"
uniform float muddy=0.;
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
// Yolun derisi (race/skin.gd): r çukur, g aşınma, b leke, a buza yatkınlık.
uniform sampler2D skin : repeat_enable, filter_linear, hint_default_black;
uniform float skin_from=0.;
uniform float skin_long=1000.;
uniform float stain=0.;
uniform vec3 above=vec3(.5,.58,.66);
uniform vec3 horizon=vec3(.7,.76,.8);
varying vec3 pos;
varying vec3 norm;
void vertex(){
	pos=VERTEX;
	norm=NORMAL;
	half_=CUSTOM0.x;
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
	// Göl kıyısı kumsal değil çamurdur.
	sand=mix(sand,vec3(.36,.305,.215)+.1*(fine.g-.5),muddy);
	grass=mix(sand,grass,smoothstep(14.,26.,shore+4.*(broad.r-.5)));
	if(rocky>.01)grass=mix(grass,quarry(pos,norm,broad,fine),rocky);
	else if(sands>.01)grass=mix(grass,desert(pos,norm,broad,fine),sands);
	else if(norm.y<.95 || UV2.y>290.)grass=heights(grass,pos,norm,UV2.y,broad,fine,max(max(fall,winter),parched*.4));
	vec3 slab=vec3(.34,.345,.36)+.09*(fine.g-.5)+.1*(broad.r-.5);
	vec2 joint=abs(fract(p*.22)-.5);
	float seam=smoothstep(.482,.497,max(joint.x,joint.y));
	if(lot<.5)slab*=1.-.22*seam;
	else if(lot<1.5){
		// Kaldırım: küçük taşlar, yolun kenarında açık renkli bordür taşı.
		vec2 cell=abs(fract(p*.82)-.5);
		slab=vec3(.50,.475,.445)+.085*(fine.g-.5)+.09*(broad.r-.5)-.075*smoothstep(.442,.498,max(cell.x,cell.y));
		slab=mix(slab,vec3(.40,.385,.38)+.06*(fine.g-.5),step(.8,hash(floor(p*.205)))*.6);
		slab=mix(slab,vec3(.68,.66,.61)-.16*step(.46,abs(fract(s*.9)-.5)),band(off,half_,half_+.34));
	}else if(lot<2.5){
		slab=vec3(.30,.305,.33)+.09*(fine.r-.5)+.1*(broad.g-.5);
		slab*=1.-.16*smoothstep(.488,.497,max(joint.x,joint.y));
	}else if(lot<3.5){
		slab=mix(vec3(.37,.355,.335),vec3(.30,.265,.23),smoothstep(.4,.66,broad.g))+.12*(fine.g-.5);
		slab*=1.-.2*seam;
		slab=mix(slab,vec3(.15,.145,.15),smoothstep(.63,.72,broad.b+.16*(fine.r-.5))*.7);
		slab=mix(slab,vec3(.45,.27,.16),smoothstep(.62,.7,texture(grains,p*.047+.17).g)*.4);
	}else if(lot>11.5){
		// Film platosu: açık sarımsı beton, geniş derzler, yere yapıştırılmış renkli işaret bantları.
		vec2 cell=floor(p*.11);
		vec2 in_=abs(fract(p*.11)-.5);
		slab=vec3(.58,.54,.47)+.05*(fine.g-.5)+.1*(broad.r-.5)+.035*(hash(cell)-.5);
		slab*=1.-.2*smoothstep(.489,.496,max(in_.x,in_.y));
		vec2 at=floor(p/9.);
		vec2 q_=p-(at+.5)*9.-3.*(vec2(hash(at+2.),hash(at+9.))-.5);
		float cross_=step(min(abs(q_.x-q_.y),abs(q_.x+q_.y)),.2)*step(max(abs(q_.x),abs(q_.y)),.75);
		float h=hash(at+31.);
		slab=mix(slab,h<.1?vec3(.82,.22,.2):(h<.2?vec3(.9,.72,.2):vec3(.2,.5,.8)),cross_*step(h,.3)*.85);
		slab=mix(slab,slab*.72,smoothstep(.62,.7,texture(grains,p*.031+.2).g)*.5);
	}else if(lot>10.5){
		// Zafer meydanı: lacivert cilalı plakalar, altın derzler, yer yer dama kuşak.
		vec2 cell=floor(p*.14);
		vec2 in_=abs(fract(p*.14)-.5);
		slab=mix(vec3(.17,.21,.36),vec3(.21,.26,.43),step(.5,fract((cell.x+cell.y)*.5)))+.03*(fine.g-.5)+.05*(broad.r-.5);
		slab=mix(slab,vec3(.66,.52,.24),step(.486,max(in_.x,in_.y)));
		float band_=step(.9,fract((p.x+p.y)*.0125));
		vec2 dice=floor(p*.72);
		slab=mix(slab,mix(vec3(.15,.16,.22),vec3(.72,.72,.70),step(.25,fract((dice.x+dice.y)*.5))),band_);
	}else if(lot>9.5){
		// Karnaval meydanı: kiremit rengi ve krem taşlardan dalgalar, üstünde konfeti.
		float wave=step(.5,fract(p.y*.13+.18*sin(p.x*.42)));
		vec2 cell=abs(fract(p*.9)-.5);
		slab=mix(vec3(.62,.53,.43),vec3(.43,.27,.24),wave)+.08*(fine.g-.5)+.08*(broad.r-.5);
		slab*=1.-.16*smoothstep(.44,.498,max(cell.x,cell.y));
		vec2 bit=floor(p*3.4);
		float h=hash(bit);
		vec3 ink=h<.25?vec3(.92,.24,.38):(h<.5?vec3(.98,.76,.2):(h<.75?vec3(.2,.7,.75):vec3(.6,.36,.86)));
		slab=mix(slab,ink,step(.945,hash(bit+5.))*step(.44,broad.b));
	}else if(lot>8.5){
		// Kaykay parkı: perdahlı beton, üstünde boyalı geniş yaylar, tekerlek izleri.
		slab=vec3(.55,.545,.53)+.05*(fine.r-.5)+.1*(broad.g-.5);
		slab*=1.-.18*smoothstep(.487,.498,max(joint.x,joint.y));
		// Seyrek boya: kimi hücrede yay, kiminde çapraz şerit, kiminde halka; çoğu boş beton.
		vec2 cell=floor(p/26.);
		vec2 in_=p-(cell+.5)*26.-8.*(vec2(hash(cell+2.),hash(cell+9.))-.5);
		float h=hash(cell);
		float pick_=hash(cell+17.);
		vec2 q_=vec2(in_.x*cos(h*6.28)+in_.y*sin(h*6.28),in_.y*cos(h*6.28)-in_.x*sin(h*6.28));
		float d=length(in_);
		float arc=step(4.6,d)*step(d,7.6)*step(-1.,q_.x)*step(pick_,.2);
		float at=floor((d-4.6)/1.);
		float bars=step(abs(q_.x),6.5-abs(q_.y))*step(fract(q_.x*.42),.5)*step(abs(q_.y),2.4)*step(.2,pick_)*step(pick_,.36);
		float ring=step(abs(d-3.6),.45)*step(.36,pick_)*step(pick_,.46);
		vec3 ink=at<.5?vec3(.86,.45,.30):(at<1.5?vec3(.88,.70,.32):vec3(.24,.56,.58));
		if(pick_>.2)ink=mix(vec3(.24,.56,.58),vec3(.88,.70,.32),step(.5,h));
		slab=mix(slab,ink,clamp(arc+bars+ring,0.,1.)*(.5+.25*smoothstep(.3,.5,fine.g)));
		slab*=1.-.09*smoothstep(.62,.7,texture(grains,vec2(p.x*.02+p.y*.05,p.y*.3)).r);
	}else if(lot>7.5){
		// Beyaz şehir: iri açık plakalar, aralarında turkuaz derzler, yer yer çim kareler.
		vec2 cell=floor(p*.18);
		vec2 in_=abs(fract(p*.18)-.5);
		float edge_=max(in_.x,in_.y);
		slab=mix(vec3(.66,.68,.70),vec3(.73,.74,.74),hash(cell))+.04*(fine.g-.5)+.05*(broad.r-.5);
		slab=mix(slab,green+.1*(fine.r-.5),step(.88,hash(cell+4.))*step(edge_,.43));
		slab=mix(slab,vec3(.46,.50,.53),step(.484,edge_));
		slab=mix(slab,vec3(.20,.62,.66),step(.955,hash(vec2(cell.y,7.)))*step(in_.y,.07));
	}else if(lot>6.5){
		// Platform güvertesi: gri yeşil boyalı baklavalı sac, kaynak dikişleri, pas akıntıları.
		vec2 plate=floor(p*vec2(.25,.4));
		vec2 in_=abs(fract(p*vec2(.25,.4))-.5);
		slab=mix(vec3(.27,.345,.335),vec3(.33,.40,.38),hash(plate))+.05*(fine.g-.5)+.07*(broad.r-.5);
		vec2 d=p*2.6;
		float side=mod(floor(d.x)+floor(d.y),2.);
		vec2 q=fract(d)-.5;
		slab*=1.+.13*step(abs(side>.5?q.x+q.y:q.x-q.y),.16)*step(length(q),.4);
		slab*=1.-.34*step(.485,max(in_.x,in_.y));
		slab=mix(slab,vec3(.42,.25,.15),smoothstep(.64,.74,broad.b+.2*(fine.r-.5))*.45);
		slab=mix(slab,vec3(.78,.60,.16),step(.93,hash(plate+19.))*step(.42,max(in_.x,in_.y))*.6);
	}else if(lot>5.5){
		// Atari salonu halısı: koyu mor zemin, ışıldayan halkalar, çizgiler, yıldız tozu.
		slab=vec3(.115,.09,.20)+.05*(fine.r-.5)+.03*(broad.g-.5);
		vec2 cell=floor(p/5.);
		vec2 in_=fract(p/5.)-.5;
		float h=hash(cell);
		vec2 at=in_-(vec2(hash(cell+7.),hash(cell+13.))-.5)*.4;
		float turn=h*6.28;
		at=mat2(vec2(cos(turn),sin(turn)),vec2(-sin(turn),cos(turn)))*at;
		float ring=step(abs(length(at)-.19),.022);
		float bar=step(abs(at.y-.07*sign(sin(at.x*36.))),.02)*step(abs(at.x),.27);
		float tri=step(abs(max(abs(at.x)*.87+at.y*.5,-at.y)-.13),.018);
		float mark=h<.34?ring:(h<.68?bar:tri);
		float tint=hash(cell+3.);
		vec3 ink=tint<.25?vec3(.85,.16,.46):(tint<.5?vec3(.12,.62,.76):(tint<.75?vec3(.80,.66,.14):vec3(.42,.24,.85)));
		slab=mix(slab,ink,mark*.8);
		slab=mix(slab,ink.gbr,step(.985,hash(floor(p*2.5)))*.7);
	}else if(lot>4.5){
		// Gemi güvertesi: boydan boya ince tahtalar, aralarında zift.
		float row=floor(p.y*2.4);
		float end=fract(p.x*.17+hash(vec2(row,3.))*7.);
		slab=mix(vec3(.60,.45,.30),vec3(.70,.55,.39),hash(vec2(row,floor(p.x*.17+hash(vec2(row,3.))*7.))))+.08*(fine.g-.5)+.07*(broad.r-.5);
		slab*=1.-.45*step(.82,fract(p.y*2.4));
		slab*=1.-.35*step(.985,end);
	}else{
		slab=vec3(.39,.39,.41)+.07*(fine.r-.5)+.11*(broad.g-.5);
		slab*=1.-.2*step(.49,abs(fract(p.x/8.1)-.5));
		// Park yerleri: iki sıra araba, aralarında yol.
		float row=fract(p.y/17.)*17.;
		float side=abs(row-5.2);
		if(off>half_+3.6){
			float line=step(side,5.)*step(abs(fract(p.x/2.7)-.5)*2.7,.07);
			line=max(line,step(side,.07));
			slab=mix(slab,vec3(.86,.85,.8),line*.8*smoothstep(.2,.5,fine.g+.3*broad.r));
		}
		slab=mix(slab,vec3(.2,.2,.21),smoothstep(.66,.74,broad.b+.16*(fine.r-.5))*.5);
	}
	vec3 land=mix(grass,slab,yard);
	if(COLOR.b>.3){
		// Köprü döşemesi: beton plakalar ya da enine tahtalar.
		float wide=COLOR.b>.75?.21:1.5;
		vec3 deck=COLOR.b>.75?vec3(.46,.45,.435):mix(vec3(.36,.285,.21),vec3(.47,.38,.285),hash(vec2(floor(s*wide),3.)));
		deck+=.1*(fine.g-.5)+.08*(broad.r-.5);
		land=deck*(1.-.34*smoothstep(COLOR.b>.75?.475:.4,.495,abs(fract(s*wide)-.5)));
	}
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
		vec3 chalk=vec3(.8,.79,.75);
		vec3 amber=vec3(.88,.62,.16);
		float old=.55+.35*worn;
		if(marks<.5 || marks>4.5)road=mix(road,chalk,band(off,half_-.62,half_-.42)*old);
		if(marks>.5 && marks<1.5){
			// Şehir: kesik orta çizgi, düzlüklerde yaya geçidi, oluk ızgaraları.
			road=mix(road,amber,(band(off,.08,.2)+.0)*old*.9);
			road=mix(road,chalk,band(off,half_-1.75,half_-1.6)*step(.5,fract(s*.125))*old*.8);
			float part=total/floor(total/88.);
			float to=mod(s+30.,part);
			float straight=1.-smoothstep(.002,.006,abs(UV2.x));
			road=mix(road,chalk,band(to,0.,3.)*step(.5,fract(UV.x*.72))*step(off,half_-.3)*straight*old);
			road=mix(road,chalk,band(to,4.2,4.6)*step(off,half_-.3)*straight*old);
			road=mix(road,vec3(.1),step(half_-.42,off)*step(fract(s/17.)*17.,.8)*step(.4,fract(s*5.)));
		}else if(marks>1.5 && marks<2.5){
			road=mix(road,chalk,band(abs(off-(half_-1.9)*.333),-1.,.09)*step(fract(s/9.),.42)*old);
			road=mix(road,chalk,band(off,half_-2.,half_-1.76)*old);
			road*=1.-.09*step(half_-1.8,off);
			road=mix(road,vec3(.13),band(mod(s,38.),0.,.22)*.5);
		}else if(marks>2.5 && marks<3.5){
			road=mix(road,vec3(.33,.33,.35)+.07*(fine.r-.5)+.08*(broad.g-.5),.6);
			road=mix(road,amber,band(off,half_-.42,half_-.2)*old);
			vec2 a=vec2(UV.x,mod(s,24.)-8.);
			float arrow=max(step(abs(a.x),.16)*band(a.y,0.,2.6),step(abs(a.x)+(a.y-2.4)*.62,.95)*step(2.4,a.y));
			road=mix(road,chalk,arrow*old*.85);
		}else if(marks>3.5 && marks<4.5){
			float runway=smoothstep(9.,10.2,half_);
			road=mix(road,vec3(.235,.24,.26)+.09*(fine.r-.5),runway*.6);
			road=mix(road,chalk,runway*(band(off,-1.,.34)*step(fract(s/22.),.55)+band(off,half_-1.,half_-.5))*old);
			road=mix(road,chalk,runway*band(abs(off-half_*.5),.3,.95)*band(mod(s,66.),40.,47.)*old);
			road=mix(road,amber,(1.-runway)*(band(off,-1.,.11)+band(off,half_-.5,half_-.36)+band(off,half_-.24,half_-.1))*old);
		}else if(marks>4.5 && marks<5.5){
			// Virajın dışında boyalı kayma bölgesi, içinde vuruş noktası.
			float curve=smoothstep(.016,.024,abs(UV2.x));
			float outer=-UV.x*sign(UV2.x);
			float zone=band(outer,half_-3.4,half_-.8)*curve;
			road=mix(road,mix(vec3(.10,.52,.52),vec3(.86,.40,.16),step(.5,fract((s+outer)*.21))),zone*(.5+.3*worn));
			road=mix(road,vec3(.88,.24,.2),band(-outer,half_-1.7,half_-.8)*smoothstep(.024,.03,abs(UV2.x))*step(.5,fract(s*.3))*.75);
		}else if(marks>5.5 && marks<6.5){
			road=mix(road,amber,(band(off,.07,.17))*old);
		}else if(marks>6.5){
			// Yontma taşlar yolu enine sıralar hâlinde kaplar; tekerlek yolunda parlak, kenarda yosunlu.
			vec2 set=vec2(UV.x*1.9,s*2.6);
			set.x+=.5*mod(floor(set.y),2.)+.25*(broad.r-.5);
			vec2 gap=abs(fract(set)-.5);
			float grout=smoothstep(.36,.49,max(gap.x,gap.y));
			float tone=hash(floor(set));
			road=mix(vec3(.37,.355,.36),vec3(.50,.465,.43),tone)+.07*(fine.g-.5)+.08*(broad.g-.5);
			road*=1.+.07*(1.-smoothstep(.3,1.,abs(abs(UV.x-clamp(UV2.x*40.,-2.,2.))-1.)));
			road=mix(road,mix(vec3(.21,.2,.2),vec3(.27,.31,.19),smoothstep(half_-2.2,half_-.6,off+1.4*(broad.b-.5))),grout*.8);
			road=mix(road,vec3(.6,.57,.52)-.14*step(.44,abs(fract(s*1.1)-.5)),band(off,half_-.5,half_-.12));
		}
	}else{
		road=kind<1.5?vec3(.47,.37,.26):vec3(.47,.402,.324);
		road=mix(road,vec3(.70,.50,.33),sands*.85);
		road=mix(road,vec3(.56,.525,.47),rocky*.8);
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
		if(marks<1.5 || marks>4.5 && marks<6.5)land=mix(land,stripe,curb);
		else land=mix(land,mix(vec3(.17),vec3(.9,.68,.14),step(.5,fract(s*.42)))*(.86+.2*fine.g),curb);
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
	if(goal>0. && off<half_-.1 && abs(s-goal)<1.24){
		vec2 sq=floor(vec2(UV.x,s-goal)/.62);
		land=mix(land,mix(vec3(.08),vec3(.86,.85,.82),mod(sq.x+sq.y,2.)),.95);
	}
	// Kar: yolun ortası ezilmiş, kenarı yumuşak; tekerlekler iz açar.
	float pack=snow_at(UV2.y);
	float frost=snow_cover(pack,.55*(broad.g-.5)+.2*(fine.r-.5));
	// Su: yol koyulaşır, çukurlarda ve tekerlek yollarında birikir; damlalar halka açar, farlar
	// yansır. Oyundaki world/coast.gdshader ile aynı sayılar.
	float hard=max(yard,1.-smoothstep(half_+.6,half_+1.6,off));
	vec4 cell=vec4(0.);
	float mirror=0.;
	vec3 look_=normalize((INV_VIEW_MATRIX*vec4(VIEW,0.)).xyz);
	float flat_=pow(1.-clamp(look_.y,0.,1.),3.);
	if(off<half_*1.12+.2){
		// Izgaranın gözleri belli olmasın: okunan yer taneyle oynar.
		vec2 jit=vec2(.5*(fine.r-.5)+.5*(broad.b-.5),1.7*(fine.g-.5)+1.4*(broad.r-.5));
		cell=texture(skin,vec2(clamp((UV.x+jit.x)/half_/1.12,-1.,1.)*.46875+.5,(s+jit.y-skin_from)/skin_long));
		float grain=.5*fine.b+.3*broad.g+.2*texture(grains,p*.31).r-.5;
		// Leke: yağ gökkuşağı gibi parlar, kum yolu örter.
		float blot=smoothstep(.3,.5,cell.b+.35*grain)*(1.-frost);
		if(stain<.5){}
		else if(stain<1.5){
			float film=broad.r*5.+fine.g*1.5+look_.x*2.+look_.z*1.4;
			vec3 rainbow=.5+.5*cos(6.28*(film+vec3(0.,.33,.67)));
			land=mix(land,mix(vec3(.075,.07,.085),rainbow*vec3(.5,.42,.6),.12+.42*flat_*smoothstep(.4,.62,broad.g+.2*fine.r)),blot*.86);
			mirror=max(mirror,blot*.35);
		}else if(stain<2.5)land=mix(land,sand*(.94+.1*fine.r),blot*.92);
		// Su: önce koyulaşır, sonra parlar, çukurda gök yansır. Kuruyan çizgi açık renk kalır.
		float water=max(0.,wetness*(.36+1.58*cell.r*cell.r)-.8*cell.g*(1.-.75*rain)*(1.-.4*wetness))*(1.-frost);
		water+=.22*grain*smoothstep(.03,.3,water);
		float damp=smoothstep(.06,.3,water);
		float pool=smoothstep(.62,.74,water)*smoothstep(.95,.99,norm.y);
		if(kind>2.5){
			land*=mix(1.+.16*smoothstep(.1,.5,wetness),.46,damp);
			mirror=max(mirror,damp*.4);
			mirror=max(mirror,pool);
			land=mix(land,vec3(.1,.115,.135),pool*.6);
			// Kıyısında ince parlak bir çizgi.
			land+=.13*smoothstep(.56,.62,water)*(1.-smoothstep(.62,.7,water));
		}else{
			float mud=smoothstep(.26,.46,water);
			land=mix(land*(1.-.25*damp),vec3(.2,.135,.085)+.09*(fine.g-.5)+.05*(broad.r-.5),mud*.85);
			mirror=max(mirror,max(mud*.18,smoothstep(.7,.82,water)*.85));
			// Tekerleklerin açtığı oluklar.
			land*=1.-.3*mud*smoothstep(.55,.62,fract(UV.x*.9+.25*(broad.r-.5)))*(1.-smoothstep(.8,.9,fract(UV.x*.9+.25*(broad.r-.5))));
		}
		vec3 sky_=mix(above,horizon,flat_);
		float bright=mirror*mix(.16+.84*flat_,.62+.38*flat_,smoothstep(.55,.7,mirror));
		if(rain>.1 && pool>.2){
			vec2 at_=p*1.62;
			float age=fract(TIME*1.93+hash(floor(at_)));
			float ring=abs(length(fract(at_)-.5)-age*.45);
			sky_+=vec3(.3)*(1.-smoothstep(.018,.054,ring))*(1.-age)*rain;
		}
		land=mix(land,sky_/max(daylight,vec3(.2)),clamp(bright*.8,0.,.85));
		for(int i=0;i<2;i++){
			vec2 delta=p-beam_at[i].xz;
			float along=dot(delta,beam_to[i].xy);
			float lateral=abs(dot(delta,vec2(-beam_to[i].y,beam_to[i].x)));
			float streak=(1.-smoothstep(.1,.8,lateral))*smoothstep(.2,1.4,along)*(1.-smoothstep(3.,12.,along));
			land+=vec3(1.,.81,.51)*streak*min(beam_at[i].w,1.)*.5*dark*mirror;
		}
		// Buz: gizli olan asfalttan az koyu, camsı ve soğuk; yakından ve ışıkta seçilir.
		float ice=smoothstep(0.,.1,cell.a+.16*grain-(.84-.62*glaze))*min(1.,glaze*6.)*(1.-.8*frost);
		vec3 rink=mix(vec3(.30,.37,.44),vec3(.62,.72,.79),smoothstep(.5,.72,fine.r+.35*(broad.b-.5)));
		float vein=1.-smoothstep(.0,.03,abs(texture(grains,p*.21).g-.5));
		rink=mix(rink,vec3(.8,.88,.94),vein*.5);
		land=mix(land,rink,ice*mix(.42,.72,smoothstep(.2,.7,glaze)));
		land=mix(land,sky_/max(daylight,vec3(.2))*vec3(.95,1.03,1.1),ice*flat_*.5);
	}else{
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
	}
	vec3 col=land;
	if(frost>.001){
		vec3 grit=texture(grains,p*.37).rgb;
		float deep=smoothstep(5.,38.,pack);
		float on_road=1.-smoothstep(half_-1.4,half_+.8,off);
		vec3 white=vec3(.885,.93,.985)+.09*(broad.b-.5)+.05*(fine.g-.5)+.035*(grit.b-.5);
		white-=vec3(.13,.105,.06)*on_road;
		white-=vec3(.05,.045,.03)*on_road*smoothstep(.4,.7,texture(grains,vec2(UV.x*.31,s*.021)).g);
		float trod=smoothstep(.12,.7,cell.g+.3*(fine.g-.5));
		white=mix(white,vec3(.70,.755,.83)+.07*(fine.r-.5)+.05*(broad.g-.5),trod*.85);
		white=mix(white,land*.5+vec3(.30,.33,.38),trod*smoothstep(.62,.95,cell.g+.35*(broad.r-.5))*(1.-smoothstep(9.,18.,pack))*.8);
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
	if(pools>.5){
		vec2 q=pos.xz/vec2(15.,14.);
		vec2 cell=floor(q);
		float on=step(.22,hash(cell+3.));
		float far=length((fract(q)-.5)*vec2(1.07,1.));
		DIFFUSE_LIGHT+=dark*on*vec3(1.,.66,.32)*1.7*pow(clamp(1.-far*1.75,0.,1.),1.6);
	}
}
