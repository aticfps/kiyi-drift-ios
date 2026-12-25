shader_type spatial;
render_mode cull_disabled, unshaded, depth_draw_never;
// Fire, smoke, dust and sparks of a shot (life/blast.gd). The matrix of an instance holds the
// way it goes, its size, how wide against how long, and where it is.
uniform sampler2D tex : filter_linear_mipmap;
uniform vec3 daylight=vec3(1.);
#include "res://world/beams.gdshaderinc"
varying vec4 what;
varying vec4 tint;
varying float wide;
void vertex(){
	what=INSTANCE_CUSTOM;
	tint=COLOR;
	vec3 way=MODEL_MATRIX[0].xyz;
	float size=MODEL_MATRIX[1].x;
	wide=MODEL_MATRIX[1].y;
	vec3 at=MODEL_MATRIX[3].xyz;
	vec3 right=INV_VIEW_MATRIX[0].xyz;
	vec3 up=INV_VIEW_MATRIX[1].xyz;
	vec3 p;
	if(what.x<.95 || what.x>2.5){
		// Along where it goes, as the eye sees it.
		vec2 d=vec2(dot(way,right),dot(way,up));
		float seen=length(d)/max(length(way),.001);
		d=normalize(d+vec2(1e-5));
		vec3 along=right*d.x+up*d.y;
		vec3 across=up*d.x-right*d.y;
		if(what.x>2.5)p=at+along*VERTEX.x*size*3.+across*VERTEX.y*size;
		else p=at+along*(VERTEX.x+.5)*size*mix(.55,1.,seen)+across*VERTEX.y*size*wide*2.;
	}else{
		float a=what.z*6.28;
		vec2 q=mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*VERTEX.xy;
		p=at+(right*q.x+up*q.y)*size;
		vec3 lit=mix(daylight,vec3(1.),.12*smoothstep(.02,.3,daylight.g));
		if(dark>.001)lit+=beams(at,vec3(0.,1.,0.),1.)*.8;
		tint.rgb*=lit;
	}
	MODELVIEW_MATRIX=VIEW_MATRIX;
	VERTEX=p;
}
float n2(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float soft(vec2 p){
	vec2 i=floor(p);
	vec2 f=smoothstep(0.,1.,fract(p));
	return mix(mix(n2(i),n2(i+vec2(1.,0.)),f.x),mix(n2(i+vec2(0.,1.)),n2(i+vec2(1.,1.)),f.x),f.y);
}
void fragment(){
	if(what.x>2.5){
		ALBEDO=tint.rgb;
		ALPHA=1.-what.y*what.y;
	}else if(what.x>=.95){
		vec3 puff=texture(tex,UV).rgb;
		ALBEDO=tint.rgb*(.72+.5*puff.r);
		// Eaten away from its rim, so that it goes in rags and not as one pale disc.
		float body=clamp((puff.g+.2*puff.b)*1.25,0.,1.);
		float eaten=smoothstep(.62*what.y,.62*what.y+.34,body*(.55+.6*puff.r));
		ALPHA=eaten*body*tint.a*(1.-what.y*what.y);
	}else{
		// x from the muzzle outwards, y across. Torn at its rim, gone from the muzzle first.
		float x=UV.x;
		float y=abs(UV.y-.5)*2.;
		int shape=int(what.x*10.+.5);
		float w;
		if(shape==1)w=mix(.16,.95,pow(x,.8))*smoothstep(1.02,.62,x);
		else if(shape==2)w=(.30+.42*exp(-pow((x-.16)*7.,2.)))*(1.-x*x);
		else if(shape==3)w=(.55*exp(-pow((x-.25)*4.2,2.))+.2)*(1.-x);
		else w=.92*sqrt(max(0.,x*(1.-x)))*1.9*(1.-.45*x);
		w*=mix(.25,1.,smoothstep(0.,.30,x));
		// Hot gas: torn by its own whirls, brightest near the muzzle, thin and dull at the rim.
		vec2 g=vec2(x*5.,UV.y*4.)+floor(what.z*91.)*vec2(3.,7.);
		float whirl=soft(g)*.65+soft(g*2.3+4.)*.35;
		if(shape==3 && abs(y-.62)<.2 && x>.18 && x<.62)w=max(w,.72);
		float in_=w*(1.25-1.05*whirl*(.45+x))-y;
		in_-=smoothstep(.35,1.,what.y)*(.3+.6*(1.-x));
		if(in_<=0.)discard;
		float heat=clamp(in_*1.9*(1.15-x)-.4*what.y+.12,0.,1.);
		vec3 c=mix(vec3(.42,.17,.07),vec3(.93,.53,.20),smoothstep(.04,.42,heat));
		ALBEDO=mix(c,vec3(1.,.92,.72),smoothstep(.42,.78,heat));
		ALPHA=smoothstep(0.,.22,heat+.35*in_);
	}
}
