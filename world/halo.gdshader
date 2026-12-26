shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled, cull_disabled;
// The bulb of a lamp and the air about it. One card each that faces the camera; COLOR is its
// light, INSTANCE_CUSTOM.x how large the hot middle is.
varying vec2 at;
varying float core;
void vertex(){
	at=UV*2.-1.;
	core=INSTANCE_CUSTOM.x;
	float size=length(MODEL_MATRIX[0].xyz);
	vec3 mid=MODEL_MATRIX[3].xyz;
	vec3 side=INV_VIEW_MATRIX[0].xyz;
	vec3 up=INV_VIEW_MATRIX[1].xyz;
	// A little towards the eye, or half of it would be inside its own housing.
	vec3 p=mid+(side*VERTEX.x+up*VERTEX.y)*size+INV_VIEW_MATRIX[2].xyz*.35;
	POSITION=PROJECTION_MATRIX*(VIEW_MATRIX*vec4(p,1.));
}
void fragment(){
	float r=length(at);
	float air=1.-smoothstep(0.,1.,r);
	float hot=1.-smoothstep(core*.6,core,r);
	ALBEDO=COLOR.rgb*(air*air*.38+hot);
}
