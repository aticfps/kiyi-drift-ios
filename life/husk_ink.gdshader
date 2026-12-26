shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
// One texel of dark round each of the dead: the same mesh once more, turned inside out, pushed out
// by a texel of the picture and set back, so that only what stands off gets a line.
// Rows are counted from here: life/husk.gd.
const float HALF=1536.;
uniform sampler2D film:filter_nearest,repeat_disable;
// Rows from here on are bodies that lie as they fell (life/limp.gd).
uniform sampler2D limp:filter_nearest,repeat_disable;
uniform int films=100000;
vec4 joint(ivec2 at){return at.y<films?texelFetch(film,at,0):texelFetch(limp,ivec2(at.x,at.y-films),0);}
uniform float thick=1.;
uniform vec3 daylight=vec3(1.);
vec3 bend(int b,vec4 v,int r){
	return vec3(dot(joint(ivec2(b*3,r)),v),dot(joint(ivec2(b*3+1,r)),v),dot(joint(ivec2(b*3+2,r)),v));
}
#include "res://world/sight.gdshaderinc"
#include "res://life/parts.gdshaderinc"
varying flat float shown;
void vertex(){
	shown=1.;
	if(sight.z>0.)shown=COLOR.a>0.?body_shown(MODEL_MATRIX[3].xz):sight_light(MODEL_MATRIX[3].xz);
	int ra=int(INSTANCE_CUSTOM.x+HALF+.5);
	int rb=int(INSTANCE_CUSTOM.y+HALF+.5);
	int a=int(UV.x+.5);
	int b=int(UV.y+.5);
	float share=UV2.x;
	vec3 here=VERTEX;
	float k=fract(abs(INSTANCE_CUSTOM.z));
	part_off(INSTANCE_CUSTOM.z,here,a,b,share);
	vec4 p=vec4(here,1.);
	vec4 n=vec4(NORMAL,0.);
	vec3 v=mix(bend(a,p,ra),bend(a,p,rb),k);
	vec3 m=bend(a,n,ra);
	if(share<.999&&a!=b){
		v=mix(mix(bend(b,p,ra),bend(b,p,rb),k),v,share);
		m=mix(bend(b,n,ra),m,share);
	}
	m=normalize(m);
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
	if(veiled(shown,FRAGCOORD.xy))discard;
	ALBEDO=vec3(.075,.06,.07)*daylight;
}
