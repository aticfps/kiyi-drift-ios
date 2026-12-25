shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://world/beams.gdshaderinc"
// VERTEX tanenin kutudaki yeri 0..1; UV.x yanı ve numarası, UV.y boyunca.
uniform float share=0.;
uniform float long_=.6;
uniform float thick=.01;
uniform vec4 tint=vec4(1.);
uniform float clock=0.;
// Şimdiki hızları ve aldıkları yol.
uniform vec3 run=vec3(0.,-15.,0.);
uniform vec3 gone=vec3(0.);
uniform vec3 daylight=vec3(1.);
const vec3 BOX=vec3(30.,13.,30.);
varying vec4 col;
void vertex(){
	float id=floor((UV.x+1.5)/3.);
	float side=UV.x-id*3.;
	float dice=fract(id*.6180339);
	vec3 eye=INV_VIEW_MATRIX[3].xyz;
	vec3 p=VERTEX*BOX+gone*vec3(1.,.8+.4*dice,1.);
	if(long_<=0.)p.xz+=vec2(sin(clock*(1.1+dice)+id),cos(clock*(.9+dice)+id*1.7))*.35;
	// Kutu kamerayla gider, taneler yerinde kalır.
	p=eye+mod(p-eye+BOX*.5,BOX)-BOX*.5-INV_VIEW_MATRIX[2].xyz*9.;
	vec3 along=long_>0.?normalize(run)*long_:INV_VIEW_MATRIX[1].xyz*thick*2.;
	vec3 to=p-eye;
	float far=length(to);
	vec3 across=long_>0.?normalize(cross(along,to)):INV_VIEW_MATRIX[0].xyz;
	// Uzakta da en az bir kare kalın.
	float w=max(thick,far*.0016);
	if(long_<=0.)along=INV_VIEW_MATRIX[1].xyz*w*2.;
	float hide=step(share,fract(id*.7548777))+step(far,1.4);
	if(hide>.5)VERTEX=vec3(0.);
	else VERTEX=p+across*side*w+along*UV.y;
	col=vec4(tint.rgb*daylight,tint.a*(1.-smoothstep(9.,16.,far)*.7));
	if(dark>.001)col.rgb+=beams(p,vec3(0.,1.,0.),1.)*.7;
	POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(VERTEX,1.);
	if(hide>.5)POSITION=vec4(2.,2.,2.,1.);
}
void fragment(){
	ALBEDO=col.rgb;
	ALPHA=col.a;
}
