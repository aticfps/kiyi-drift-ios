shader_type canvas_item;
render_mode unshaded;
// The paper of the map (drive/chart.gd), or with mist=1 the fog over what nobody has seen.
uniform sampler2D grains : repeat_enable, filter_linear_mipmap;
// Middle and radius of the small round map on the screen; radius 0 for the whole screen.
uniform vec3 disc;
uniform float mist=0.;
// Where the drawing's zero lies in the world, so that the fog stays with the land.
uniform vec2 origin;
// Metres to a point on the screen: the wisps keep their size when the map is zoomed.
uniform float spread=1.;
varying vec2 land;
varying vec2 screen;
void vertex(){
	land=VERTEX;
	screen=(MODEL_MATRIX*vec4(VERTEX,0.,1.)).xy;
}
void fragment(){
	vec4 c=texture(TEXTURE,UV);
	if(mist>.5){
		vec2 e=TEXTURE_PIXEL_SIZE*.95;
		c.r=c.r*.28+.12*(texture(TEXTURE,UV+vec2(e.x,0.)).r+texture(TEXTURE,UV-vec2(e.x,0.)).r+texture(TEXTURE,UV+vec2(0.,e.y)).r+texture(TEXTURE,UV-vec2(0.,e.y)).r)
			+.06*(texture(TEXTURE,UV+e).r+texture(TEXTURE,UV-e).r+texture(TEXTURE,UV+vec2(e.x,-e.y)).r+texture(TEXTURE,UV+vec2(-e.x,e.y)).r);
		vec2 p=(land+origin)/spread;
		float slow=texture(grains,p*.0011+vec2(TIME*.0021,TIME*.0008)).g;
		float quick=texture(grains,p*.0027-vec2(TIME*.0034,-TIME*.0013)).r;
		float w=slow*.62+quick*.38;
		float a=smoothstep(.22,.8,c.r+(w-.5)*.9*(1.-abs(c.r*2.-1.)));
		vec3 col=mix(vec3(.105,.155,.19),vec3(.42,.5,.54),smoothstep(.3,.74,w));
		c=vec4(col,a);
	}
	if(disc.z>0.){
		float d=distance(screen,disc.xy);
		c.rgb*=1.-.35*smoothstep(disc.z*.72,disc.z,d);
		c.a*=1.-smoothstep(disc.z-1.,disc.z,d);
	}
	COLOR=c;
}
