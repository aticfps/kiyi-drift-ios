shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Falling snow. Every flake's position is a function of time and its index, wrapped
// in a box that follows the view, so the CPU only feeds a few uniforms per frame.
uniform vec3 center=vec3(0.);
uniform vec3 box=vec3(78.,24.,70.);
uniform float clock=0.;
uniform vec2 drift=vec2(0.);
uniform vec3 daylight=vec3(1.);
uniform vec3 lamp=vec3(0.);
uniform vec2 heading=vec2(0.,-1.);
varying float glow;
varying vec2 corner;

vec3 hash3(float n){
	return fract(sin(vec3(n,n+17.31,n+41.77)*vec3(12.9898,78.233,37.719))*43758.5453);
}

void vertex(){
	float id=float(INSTANCE_ID);
	vec3 seed=hash3(id);
	vec3 extra=hash3(id+.5);
	// Near-camera flakes fall a little faster and are larger, which reads as depth.
	float size=mix(.1,.21,seed.z*seed.z*seed.z);
	float fall=mix(1.15,2.1,extra.x)+size*6.;
	float t=clock;
	vec3 p=seed*box+vec3(drift.x+.55*sin(t*(.9+extra.y)+id),-fall*t,drift.y+.45*sin(t*(.7+extra.z)+id*1.7));
	// The camera looks along -z from above, so the box reaches further toward -z.
	vec3 origin=center-vec3(box.x*.5,5.,box.z*.62);
	p=origin+mod(p-origin,box);
	vec3 right=INV_VIEW_MATRIX[0].xyz;
	vec3 up=INV_VIEW_MATRIX[1].xyz;
	corner=VERTEX.xy;
	VERTEX=p+(right*VERTEX.x+up*VERTEX.y)*size;
	vec2 rel=p.xz-lamp.xz;
	float ahead=dot(heading,rel);
	float width=abs(dot(vec2(-heading.y,heading.x),rel));
	glow=(1.-smoothstep(8.,22.,ahead))*smoothstep(.5,2.,ahead)*(1.-smoothstep(1.2+.2*ahead,2.4+.42*ahead,width));
}

void fragment(){
	if(dot(corner,corner)>1.)discard;
	float night=1.-daylight.r;
	// A cool lower edge keeps white flakes readable against white ground.
	vec3 tone=corner.y<-.25?vec3(.6,.67,.8):vec3(.97,.98,1.);
	ALBEDO=tone*(.38+.62*daylight)+vec3(1.,.9,.7)*glow*night*.9;
}
