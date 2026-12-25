shader_type canvas_item;
render_mode unshaded,blend_disabled;
// The finished coarse picture on the screen, moved by what the camera is off its grid.
uniform vec2 shift=vec2(0.);
uniform vec2 grid=vec2(664.,307.);
void fragment(){
	ivec2 at=clamp(ivec2(floor(UV*grid+vec2(shift.x,-shift.y))),ivec2(0),ivec2(grid)-1);
	COLOR=vec4(texelFetch(TEXTURE,at,0).rgb,1.);
}
