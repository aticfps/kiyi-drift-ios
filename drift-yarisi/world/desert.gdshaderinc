// Çöl: rüzgârın dizdiği kum, çatlamış düzlükler, taş; dik yerde kızıl, katmanlı kaya.
// coast ve road aynı boyayı kullanır: yolun kıyısında dikiş görünmez.
uniform float sands=0.;
// Kızıl gezegen: kumun rengi pasa döner.
uniform float rust=0.;
vec3 desert(vec3 pos,vec3 norm,vec3 broad,vec3 fine){
	vec2 p=pos.xz;
	vec3 clod=texture(grains,p*.047+.17).rgb;
	vec3 c=mix(vec3(.77,.53,.33),vec3(.92,.70,.46),clamp(.5+1.1*(broad.r-.5)+.5*(clod.g-.5),0.,1.));
	vec2 q=vec2(dot(p,vec2(.88,.47)),dot(p,vec2(-.47,.88)));
	float wave=texture(grains,vec2(q.x*.21,q.y*.043)+.1*broad.rg).r;
	c*=1.+.3*(wave-.5)*smoothstep(.35,.6,broad.b);
	c+=.07*(fine.b-.5);
	// Kurumuş göl tabanı.
	vec2 warp=p*.23+1.1*(broad.rg-.5);
	vec2 gap=abs(fract(warp+vec2(.5*mod(floor(warp.y),2.),0.))-.5);
	float pan=smoothstep(.55,.66,broad.g+.12*(fine.r-.5));
	c=mix(c,vec3(.80,.68,.52)*(1.-.28*smoothstep(.455,.49,max(gap.x,gap.y))),pan*.7);
	c=mix(c,vec3(.55,.37,.25)+.1*(fine.g-.5),smoothstep(.62,.72,clod.b+.2*(fine.g-.5))*.55);
	float steep=smoothstep(.93,.74,norm.y+.2*(clod.g-.5)+.1*(fine.g-.5));
	float bed=texture(grains,vec2(p.x*.013+p.y*.011,pos.y*.17)).g;
	vec3 rock=mix(vec3(.58,.29,.18),vec3(.83,.52,.33),smoothstep(.36,.62,bed))+.12*(fine.r-.5);
	c=mix(c,rock,steep);
	return mix(c,vec3(dot(c,vec3(.34,.5,.16)))*vec3(1.46,.66,.43),rust*.9);
}
// Taş ocağı: kırma taş, tekerlek tozu, ince molozun aktığı izler; dik yerde kesilmiş boz kaya.
uniform float rocky=0.;
// 1: kara lav tarlası.
uniform float basalt=0.;
vec3 quarry(vec3 pos,vec3 norm,vec3 broad,vec3 fine){
	vec2 p=pos.xz;
	vec3 clod=texture(grains,p*.047+.17).rgb;
	vec3 rubble=texture(grains,p*.31).rgb;
	vec3 c=mix(vec3(.50,.475,.44),vec3(.66,.625,.565),clamp(.5+1.2*(broad.r-.5)+.5*(clod.g-.5),0.,1.));
	c+=.2*(rubble.g-.5)+.08*(fine.b-.5);
	c=mix(c,vec3(.41,.40,.40)+.2*(rubble.r-.5),smoothstep(.56,.66,clod.b+.2*(fine.g-.5))*.75);
	c=mix(c,vec3(.60,.50,.37)+.1*(fine.g-.5),smoothstep(.58,.7,broad.g+.16*(fine.r-.5))*.5);
	c=mix(c,vec3(.42,.45,.27)+.14*(fine.g-.5),smoothstep(.64,.72,broad.b+.2*(fine.r-.5))*.6);
	float steep=smoothstep(.95,.78,norm.y+.18*(clod.g-.5)+.1*(fine.g-.5));
	float bed=texture(grains,vec2(p.x*.017+p.y*.013,pos.y*.13)).g;
	vec3 rock=mix(vec3(.36,.355,.365),vec3(.58,.555,.52),smoothstep(.34,.64,bed))+.14*(fine.r-.5);
	rock*=1.-.26*step(.8,fract(pos.y*.55+.2*(clod.g-.5)));
	c=mix(c,rock,steep);
	if(basalt>.01){
		// Soğumuş lav: kara, kabuk kabuk; yarıklarında köz.
		float crust=abs(clod.r-.5+.5*(rubble.b-.5));
		vec3 lava=mix(vec3(.235,.215,.235),vec3(.42,.385,.39),clamp(.5+1.4*(broad.r-.5)+.7*(clod.g-.5),0.,1.))+.13*(rubble.g-.5);
		lava=mix(lava,vec3(.50,.34,.27)+.12*(rubble.r-.5),smoothstep(.57,.68,broad.b+.2*(fine.g-.5))*.6);
		lava=mix(lava,vec3(.95,.36,.1),(1.-smoothstep(.0,.022,crust))*smoothstep(.55,.66,broad.g)*.85);
		c=mix(c,lava*(1.-.2*steep),basalt);
	}
	return c;
}
// Ormanın üstündeki kısa otlar, taşlık ve dik yerin kayası: coast.gdshader ile aynı sayılar.
vec3 heights(vec3 land,vec3 pos,vec3 norm,float chill,vec3 broad,vec3 fine,float tired){
	vec2 p=pos.xz;
	vec3 clod=texture(grains,p*.047+.17).rgb;
	vec3 rubble=texture(grains,p*.31).rgb;
	float high=smoothstep(302.,345.,chill+34.*(broad.g-.5));
	land=mix(land,mix(vec3(.42,.47,.27),vec3(.52,.47,.31),tired)+.17*(broad.b-.5)+.12*(fine.g-.5),high);
	vec3 scree=vec3(.43,.45,.475)+.14*(broad.r-.5)+.2*(rubble.g-.5)+.1*(fine.b-.5);
	land=mix(land,scree,smoothstep(365.,455.,chill+150.*(broad.r-.5)+30.*(fine.g-.5)));
	float steep=smoothstep(.9,.7,norm.y+.3*(clod.g-.5)+.16*(fine.g-.5)+.12*(broad.b-.5));
	float beds=texture(grains,p*.037+pos.y*vec2(.031,.079)).g;
	vec3 stone=vec3(.44,.45,.465)+.16*(broad.r-.5)+.1*(fine.b-.5);
	vec3 bare=mix(vec3(.45,.37,.265),vec3(.54,.46,.345),smoothstep(.34,.66,beds+.25*(rubble.r-.5)));
	bare=mix(bare,stone*(.82+.4*beds),smoothstep(250.,300.,chill+40.*(broad.g-.5)));
	return mix(land,bare+.16*(rubble.g-.5)+.1*(fine.b-.5),steep);
}
