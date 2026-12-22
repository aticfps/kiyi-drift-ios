shader_type canvas_item;
render_mode unshaded;
uniform sampler2D frame : hint_screen_texture, filter_linear, repeat_disable;
uniform float lines=286.;
uniform float hurt=0.;
// Lift of the shadows toward blue; let go of on a pitch dark night.
uniform float lift=1.;
uniform vec3 haze=vec3(.8,.84,.9);
// Fixed 80-colour palette as a 32x32x32 lookup (blue slices side by side, green down).
uniform sampler2D palette:filter_nearest,repeat_disable;
// Camera position in whole texels, so the dither pattern stays on the ground.
uniform vec2 origin=vec2(0.);
const float BAYER[16]=float[16](0.,8.,2.,10.,12.,4.,14.,6.,3.,11.,1.,9.,15.,7.,13.,5.);
// Sub-texel part of the camera position, removed from the render and restored here.
uniform vec2 shift=vec2(0.);
// Size of the 3D buffer; one texel per render pixel.
uniform vec2 grid=vec2(640.,307.);
void fragment(){
	vec2 step_uv=1./grid;
	vec2 rendered=SCREEN_UV+vec2(shift.x,-shift.y)*step_uv;
	vec2 uv=(floor(rendered/step_uv)+.5)*step_uv;
	vec2 p=uv*2.-1.;
	float edge=smoothstep(.45,1.06,abs(p.y));
	vec3 col=texture(frame,uv).rgb;
	if(edge>.01){
		vec2 d=step_uv*edge*1.85;
		vec3 soft=texture(frame,uv+d).rgb+texture(frame,uv-d).rgb+texture(frame,uv+vec2(-d.x,d.y)).rgb+texture(frame,uv+vec2(d.x,-d.y)).rgb;
		col=mix(col,soft*.25,edge*.86);
	}
	float l=dot(col,vec3(.24,.66,.1));
	col=mix(vec3(l),col,1.09);
	col=col*vec3(1.05,1.,.96)+vec3(.024,.034,.081)*lift*(1.-smoothstep(.04,.53,l));
	// Far edge of the view fades into a thin haze for depth.
	col=mix(col,haze,.16*smoothstep(-.15,-1.,p.y));
	col*=1.-.162*dot(p,p);
	col+=vec3(.48,.025,.018)*hurt*dot(p,p);
	ivec2 cell=ivec2(floor(rendered/step_uv))+ivec2(int(origin.x),-int(origin.y));
	cell=ivec2(cell.x&3,cell.y&3);
	col+=(BAYER[cell.y*4+cell.x]/16.-.47)/24.;
	vec3 q=clamp(floor(col*32.),0.,31.);
	COLOR=vec4(texture(palette,vec2((q.b*32.+q.r+.5)/1024.,(q.g+.5)/32.)).rgb,1.);
}
