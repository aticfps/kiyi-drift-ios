shader_type spatial;
render_mode cull_disabled, specular_disabled, ambient_light_disabled, world_vertex_coords;
// Grass drawn in bunches (world/meadow.gd).
//   COLOR            tone of the blade times that of the bunch
//   UV2              foot of the blade in the bunch
//   INSTANCE_CUSTOM  chill, how green a plant it is (0 ripe corn), its die
#include "res://world/light.gdshaderinc"
#include "res://world/scorch.gdshaderinc"
uniform vec2 breeze=vec2(0.);
uniform float parched=0.;
// The same tracks as in the ground (drive/snowpack.gd).
uniform sampler2D tracks : filter_linear, repeat_disable;
uniform vec2 track_corner=vec2(9999.);
// Who stands in it now: x, z, reach.
const int BODIES=8;
uniform vec4 bodies[BODIES];
uniform sampler2D cleared : filter_nearest, repeat_disable;
uniform vec3 cleared_at=vec3(0.);
varying float line;
varying float up;
varying float green;
varying float flat_;
varying float die;

void vertex(){
	vec3 foot=(MODEL_MATRIX*vec4(UV2.x,0.,UV2.y,1.)).xyz;
	float h=max(VERTEX.y-foot.y,0.);
	up=UV.x;
	green=INSTANCE_CUSTOM.y;
	die=INSTANCE_CUSTOM.z;
	float pack=snow_at(INSTANCE_CUSTOM.x);
	// Gusts run over the field in waves.
	float phase=foot.x*.33+foot.z*.21-breeze.x*2.1;
	float sway=.55+.5*sin(phase)+.28*sin(phase*2.3+die*5.)+.2*sin(foot.x*.071-foot.z*.05-breeze.x*.7);
	VERTEX.x+=breeze.y*sway*h*.34;
	// Trodden down, or pushed aside by somebody who is in it.
	float down=0.;
	vec2 away=vec2(0.);
	vec2 uv=(foot.xz-track_corner)/96.;
	if(min(uv.x,uv.y)>.002 && max(uv.x,uv.y)<.998){
		down=textureLod(tracks,uv,0.).r;
		vec2 e=vec2(1.7/768.,0.);
		if(down>.02)away=vec2(textureLod(tracks,uv-e,0.).r-textureLod(tracks,uv+e,0.).r,textureLod(tracks,uv-e.yx,0.).r-textureLod(tracks,uv+e.yx,0.).r);
		down=smoothstep(.04,.6,down);
	}
	for(int i=0;i<BODIES;i++){
		if(bodies[i].z<=0.)continue;
		vec2 from=foot.xz-bodies[i].xy;
		float near=1.-smoothstep(bodies[i].z*.6,bodies[i].z*1.25,length(from));
		if(near>down){
			down=near;
			away=from/max(length(from),.05)*.8;
		}
	}
	vec2 lie=away+.55*vec2(sin(die*40.+foot.x*3.),cos(die*31.+foot.z*3.));
	VERTEX.xz+=lie*h*.95*down;
	VERTEX.y-=h*.86*down;
	flat_=down;
	// It stands in the snow, not on it.
	VERTEX.y-=min(pack*.0095,.55);
	if(cleared_at.z>0.){
		vec2 cell=(floor(foot.xz*.5)-cleared_at.xy+.5)/cleared_at.z;
		if(all(greaterThan(cell,vec2(0.))) && all(lessThan(cell,vec2(1.))) && textureLod(cleared,cell,0.).r>.5)VERTEX=foot-vec3(0.,3.,0.);
	}
	vec2 burnt=burnt_at(foot.xz);
	if(burnt.x>.25+.3*die)VERTEX=foot-vec3(0.,3.,0.);
	pos=VERTEX;
	line=snow_cover(pack,.13*sin(pos.x*.37+pos.z*.29)+.1*sin(pos.x*1.3-pos.z*.9));
	up=clamp(h*1.5,0.,1.);
}
void fragment(){
	// Lit like the ground it grows from, whichever side of a blade is seen.
	NORMAL=normalize((VIEW_MATRIX*vec4(0.,1.,0.,0.)).xyz);
	vec3 c=COLOR.rgb;
	float lum=dot(c,vec3(.3,.59,.11));
	c=mix(c,vec3(.5,.72,.3)*lum*1.95,spring*.55*green);
	c=mix(c,vec3(.74,.62,.36)*lum*1.7,parched*.5*green);
	c=mix(c,vec3(.74,.55,.3)*lum*1.7,max(fall*.62,winter*.85)*green);
	// Ripe corn greys when it has stood through the autumn.
	c=mix(c,vec3(.62,.55,.42)*lum*1.5,max(fall*.4,winter*.8)*(1.-green));
	// Dark at the foot, light at the tips; pale and flat where it was trodden down.
	c*=mix(.72,1.3,up);
	c=mix(c,vec3(.66,.64,.4)*(.45+.8*lum),flat_*.45);
	c=mix(c,vec3(.94,.99,1.05),line*(.5+.35*up));
	ALBEDO=clamp(c,0.,1.2);
}
