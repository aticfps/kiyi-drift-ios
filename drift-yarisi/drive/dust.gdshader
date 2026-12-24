shader_type spatial;
render_mode cull_disabled, unshaded, depth_draw_never;
uniform sampler2D tex : filter_linear_mipmap;
uniform vec3 daylight=vec3(1.);
// 0 on the beach, 1 on dirt and gravel inland: what the wheels throw up has its colour.
uniform float earth=0.;
#include "res://world/beams.gdshaderinc"
#include "res://drive/puff.gdshaderinc"
varying vec4 data;
varying vec3 lit;
void vertex(){
	vec3 p;
	vec3 from;
	float size;
	float age;
	float power;
	bool there=puff_at(MODEL_MATRIX,p,from,size,age,power);
	data=vec4(age,MODEL_MATRIX[3].z,.28+.44*MODEL_MATRIX[2].z+.18*age,power);
	// Bright enough to read by day and dusk, black at night except in the lamps.
	lit=mix(daylight,vec3(1.),.3*smoothstep(.02,.3,daylight.g));
	if(!there)MODELVIEW_MATRIX=mat4(vec4(0.),vec4(0.),vec4(0.),vec4(0.,0.,0.,1.));
	else{
		if(dark>.001)lit+=beams(p,vec3(0.,1.,0.),1.)*.8;
		MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0]*size,INV_VIEW_MATRIX[1]*size*.82,INV_VIEW_MATRIX[2],vec4(p,1.));
	}
}
void fragment(){
	float a=(data.b-.5)*5.;
	vec2 uv=mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*(UV-.5)+.5;
	vec3 puff=texture(tex,uv).rgb;
	vec3 sand=mix(vec3( .737,.48,.247),vec3(1.27,1.047,.766),puff.r+.055+data.r*.078-.13*(UV.y-.5));
	sand=mix(sand,mix(vec3(.47,.375,.275),vec3(.86,.75,.6),puff.r+.055+data.r*.078-.13*(UV.y-.5)),earth);
	vec3 spray=mix(vec3(.71,.815,.76),vec3(1.09,1.085,1.01),puff.r);
	vec3 powder=mix(vec3(.53,.647,.78),vec3(1.03,1.065,1.14),puff.r);
	vec3 smoke=mix(vec3(.16,.155,.16),vec3(.47,.45,.44),puff.r);
	vec3 vapour=mix(vec3(.62,.66,.7),vec3(.98,1.,1.02),puff.r);
	// 0.7 is breath, steam and rubber smoke.
	// 0..0.5 blends sand and spray, 0.62 is engine smoke, 1 encodes powder, all in one draw call.
	ALBEDO=data.g>.75 ? powder*lit : (data.g>.66 ? vapour*lit : (data.g>.55 ? smoke*lit : mix(sand,spray,data.g*2.)*lit));
	ALPHA=clamp((puff.g+.21*puff.b)*data.a*1.28,0.,1.);
}
