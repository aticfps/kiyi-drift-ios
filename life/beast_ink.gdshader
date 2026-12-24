shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
// One texel of dark round each animal: life/husk_ink.gdshader says how.
uniform sampler2D film:filter_linear,repeat_disable;
uniform float rows=462.;
uniform float thick=1.;
uniform float warm=0.;
// How far a part must stand off to get a line of its own, and how much of the coat is in the
// line: a small animal would be nothing but line.
uniform float off=.1;
uniform float soft=.4;
uniform vec3 daylight=vec3(1.);
vec3 bend(float b,vec4 v,float y){
	float x=b*3.+.5;
	return vec3(dot(textureLod(film,vec2(x/81.,y),0.),v),dot(textureLod(film,vec2((x+1.)/81.,y),0.),v),dot(textureLod(film,vec2((x+2.)/81.,y),0.),v));
}
void vertex(){
	float ya=(INSTANCE_CUSTOM.x+.5)/rows;
	float yb=(INSTANCE_CUSTOM.y+.5)/rows;
	float k=INSTANCE_CUSTOM.z;
	vec4 p=vec4(VERTEX,1.);
	vec4 n=vec4(NORMAL,0.);
	vec3 v=mix(bend(UV.x,p,ya),bend(UV.x,p,yb),k);
	vec3 m=bend(UV.x,n,ya);
	if(UV2.x<.999){
		v=mix(mix(bend(UV.y,p,ya),bend(UV.y,p,yb),k),v,UV2.x);
		m=mix(bend(UV.y,n,ya),m,UV2.x);
	}
	m=normalize(m+vec3(0.,1e-5,0.));
	vec4 at=MODELVIEW_MATRIX*vec4(v,1.);
	vec2 out_=normalize((PROJECTION_MATRIX*vec4((MODELVIEW_MATRIX*vec4(m,0.)).xy,0.,0.)).xy*vec2(VIEWPORT_SIZE.x/VIEWPORT_SIZE.y,1.)+vec2(1e-6));
	at.z-=off;
	vec4 c=PROJECTION_MATRIX*at;
	c.xy+=out_*2.*thick/VIEWPORT_SIZE;
	// It throws no shadow: without this Godot would draw the unbent mesh into the shadow map.
	VERTEX=v;
	// Horns are lines themselves.
	POSITION=IN_SHADOW_PASS||abs(UV2.y-.4)<.05?vec4(2.,2.,2.,1.):c;
}
void fragment(){
	ALBEDO=mix(mix(vec3(.075,.06,.07),COLOR.rgb*.34,soft)*daylight,vec3(0.),warm);
}
