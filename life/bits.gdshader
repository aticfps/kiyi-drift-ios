shader_type spatial;
render_mode unshaded;
// Cases, splinters and lumps (life/blast.gd).
uniform vec3 daylight=vec3(1.);
#include "res://world/beams.gdshaderinc"
varying vec3 lit;
void vertex(){
	vec3 at=MODEL_MATRIX[3].xyz;
	vec3 n=normalize(mat3(MODEL_MATRIX)*NORMAL);
	lit=COLOR.rgb*(daylight*(.62+.5*max(0.,n.y)));
	if(dark>.001)lit+=COLOR.rgb*beams(at,vec3(0.,1.,0.),1.)*.8;
}
void fragment(){ALBEDO=lit;}
