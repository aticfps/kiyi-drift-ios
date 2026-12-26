shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
// A set that was never switched off: snow without a station, a band that rolls through it.
// tick changes a dozen times a second, power falls with the current.
uniform float tick=0.;
uniform float power=0.;
varying vec2 at;
void vertex(){at=UV;}
void fragment(){
	vec2 cell=floor(at*vec2(24.,14.));
	float n=fract(sin(dot(cell+vec2(tick*1.7,tick*.9),vec2(12.9898,78.233)))*4375.85);
	float band=1.-.45*smoothstep(.16,.0,abs(at.y-fract(tick*.037)));
	vec2 off=abs(at-.5)*2.;
	float edge=1.-smoothstep(.82,1.05,max(off.x,off.y));
	ALBEDO=mix(vec3(.02,.022,.025),mix(vec3(.10,.16,.27),vec3(.72,.86,1.),n*n)*band,power*(.35+.65*edge));
}
