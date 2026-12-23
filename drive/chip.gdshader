shader_type spatial;
render_mode skip_vertex_transform;
// A lump of snow in flight. Written down once, when it breaks loose (drive/cloud.gd): where,
// when; which way, how large; its turn, and when it meets the ground.
uniform float now=0.;
uniform vec3 snow:source_color=vec3(1.);
void vertex(){
	mat4 m=MODEL_MATRIX;
	float t=now-m[3].x;
	float size=m[3].y;
	if(size<=0. || t<0. || t>=m[1].z){
		VERTEX=vec3(0.);
		NORMAL=vec3(0.,0.,1.);
	}else{
		float a=t*15.+m[0].z;
		mat3 turn=mat3(vec3(1.,0.,0.),vec3(0.,cos(a),sin(a)),vec3(0.,-sin(a),cos(a)));
		vec3 stretch=vec3(1.4,.83,1.)*size;
		vec3 at=vec3(m[0].x,m[1].x,m[2].x)+vec3(m[0].y,m[1].y,m[2].y)*t-vec3(0.,4.905*t*t,0.);
		VERTEX=(VIEW_MATRIX*vec4(at+stretch*(turn*VERTEX),1.)).xyz;
		NORMAL=normalize(mat3(VIEW_MATRIX)*(stretch*(turn*NORMAL)));
	}
}
void fragment(){
	ALBEDO=snow;
	ROUGHNESS=1.;
}
