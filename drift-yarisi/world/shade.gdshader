shader_type spatial;
render_mode unshaded, cull_disabled;
// Trees, rocks and things as the sun sees them. The shadow map has twenty times as many
// points as the picture, and what objects.gdshader works out for each of its own costs more
// there than all the rest of a frame in the woods. Here everything is decided at the corners:
// no point is ever thrown away, so what lies behind something is never drawn.
#include "res://world/scorch.gdshaderinc"
uniform vec2 breeze=vec2(0.);
uniform float winter=0.;
void vertex(){
	bool leaves=UV.x==1. || UV.x==7.;
	if(leaves || UV.x==2.){
		// The same sway as in objects.gdshader, or shadows would leave their trees.
		float phase=VERTEX.x*.48+VERTEX.z*.32-breeze.x*2.2;
		VERTEX.x+=breeze.y*(.75+.36*sin(phase)+.22*sin(phase*1.81))*(leaves?.147:.067);
		// One number for the three corners of a triangle: the batches share none.
		float which=fract(float(VERTEX_ID/3)*.61803);
		float gone=leaves?winter*(UV2.y<.2?.5:(UV2.y<.5?1.1:.8)):0.;
		if(scorch_at.z>0.)gone=max(gone,burnt_at((MODEL_MATRIX*vec4(VERTEX,1.)).xz).x*1.5-.35);
		if(which<gone)VERTEX=vec3(0.,-1000.,0.);
	}
}
void fragment(){ALBEDO=vec3(1.);}
