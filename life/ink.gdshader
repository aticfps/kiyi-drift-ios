shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
// One texel of dark round a person: the same mesh once more, turned inside out, pushed out
// by a texel of the picture and set back, so that only what stands off gets a line.
uniform vec4 bones[42];
uniform float thick=1.;
uniform vec3 daylight=vec3(1.);
vec3 bend(int b,vec4 v){
	return vec3(dot(bones[b*3],v),dot(bones[b*3+1],v),dot(bones[b*3+2],v));
}
void vertex(){
	int a=int(UV.x+.5);
	int b=int(UV.y+.5);
	vec4 p=vec4(VERTEX,1.);
	vec4 n=vec4(NORMAL,0.);
	vec3 v=mix(bend(b,p),bend(a,p),UV2.x);
	vec3 m=normalize(mix(bend(b,n),bend(a,n),UV2.x));
	vec4 at=MODELVIEW_MATRIX*vec4(v,1.);
	vec2 out_=normalize((PROJECTION_MATRIX*vec4((MODELVIEW_MATRIX*vec4(m,0.)).xy,0.,0.)).xy*vec2(VIEWPORT_SIZE.x/VIEWPORT_SIZE.y,1.)+vec2(1e-6));
	at.z-=.1;
	vec4 c=PROJECTION_MATRIX*at;
	c.xy+=out_*2.*thick/VIEWPORT_SIZE;
	// It throws no shadow. VERTEX has to be written as well, or Godot takes the unbent mesh for the
	// shadow map, and somebody lying down has the shadow of one who stands.
	VERTEX=v;
	POSITION=IN_SHADOW_PASS?vec4(2.,2.,2.,1.):c;
}
void fragment(){
	ALBEDO=mix(COLOR.rgb*.34,vec3(.06,.05,.07),.3)*daylight;
}
