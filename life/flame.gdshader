shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Flames, sparks and smoke of one fire (life/fires.gd), each a card that faces the camera.
// COLOR.r: 0 flame, .5 sparks, 1 smoke. COLOR.g: a number of its own.
uniform float clock=0.;
// 0 embers to 1 a good blaze, and beyond.
uniform float heat=1.;
uniform float lean=0.;
uniform float smoke_amount=.5;
uniform vec3 daylight=vec3(1.);
varying vec4 data;
varying float tall;
void vertex(){
	data=COLOR;
	vec3 right=normalize(vec3(INV_VIEW_MATRIX[0].x,0.,INV_VIEW_MATRIX[0].z));
	float size=mix(.55,1.15,min(heat,1.3)/1.3);
	vec2 card=VERTEX.xy;
	if(data.r>.75)card*=vec2(1.,1.);
	else card*=size;
	tall=UV.y;
	vec3 base=vec3(0.,VERTEX.z,0.);
	vec3 bent=right*(card.x+lean*card.y*(data.r>.75?.75:.28));
	VERTEX=base+bent+vec3(0.,card.y,0.);
}
float grain(vec2 p){return fract(sin(dot(p,vec2(12.99,78.23)))*43758.55);}
float noise(vec2 p){
	vec2 i=floor(p);
	vec2 f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(grain(i),grain(i+vec2(1.,0.)),f.x),mix(grain(i+vec2(0.,1.)),grain(i+vec2(1.,1.)),f.x),f.y);
}
void fragment(){
	float up=1.-UV.y;
	float x=UV.x*2.-1.;
	if(data.r<.25){
		float t=clock*1.9+data.g*17.;
		float n=noise(vec2(UV.x*4.5+data.g*9.,up*3.6-t*1.7))*.62+noise(vec2(UV.x*9.+data.g*5.,up*7.-t*3.1))*.38;
		// A tongue that narrows upward and tears at its tip.
		float body=1.-smoothstep(.0,1.,abs(x+.32*sin(up*5.-t*3.)*up)/(1.04-up*.92));
		float f=body*1.25+n*.95-up*1.12-.42;
		if(f<.12)discard;
		vec3 c=mix(vec3(.72,.12,.03),vec3(1.05,.42,.06),smoothstep(.14,.42,f));
		c=mix(c,vec3(1.25,.86,.28),smoothstep(.42,.72,f));
		c=mix(c,vec3(1.3,1.18,.8),smoothstep(.78,1.02,f));
		ALBEDO=c;
	}else if(data.r<.75){
		vec2 cell=vec2(floor(UV.x*11.),0.);
		float id=grain(cell+data.g*31.);
		float rise=fract(clock*(.34+.4*id)+id*7.);
		float sway=.32*sin(clock*2.3+id*20.);
		float d=max(abs(fract(UV.x*11.)-.5-sway),abs(up-rise)*14.);
		if(d>.17||id>heat*.75||rise>.55+.4*id)discard;
		ALBEDO=mix(vec3(1.3,.75,.25),vec3(.75,.16,.04),rise);
	}else{
		float t=clock*.42+data.g*7.;
		float n=noise(vec2(UV.x*3.2+data.g*4.,up*4.-t*2.))*.65+noise(vec2(UV.x*7.,up*8.-t*3.4))*.35;
		float body=1.-smoothstep(.05,.9,abs(x)/(.25+.75*up));
		float a=body*n*smoothstep(0.,.18,up)*(1.-smoothstep(.45,1.,up))*smoke_amount*1.5;
		int k=(int(FRAGCOORD.y)&1)*2+(int(FRAGCOORD.x)&1);
		float gate=k==0?.12:(k==1?.62:(k==2?.87:.37));
		if(a<gate*.8+.05)discard;
		ALBEDO=(vec3(.42,.41,.4)+.16*n)*max(daylight,vec3(.03,.026,.024)+vec3(.35,.17,.06)*(1.-up)*min(heat,1.)*(1.-daylight.g));
	}
}
