shader_type canvas_item;
render_mode unshaded;
uniform sampler2D frame : hint_screen_texture, filter_linear, repeat_disable;
uniform float lines=286.;
uniform float hurt=0.;
void fragment(){
	vec2 step_uv=vec2(SCREEN_PIXEL_SIZE.x/SCREEN_PIXEL_SIZE.y,1.)/lines;
	vec2 uv=(floor(SCREEN_UV/step_uv)+.5)*step_uv;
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
	col=col*vec3(1.05,1.,.96)+vec3(.024,.034,.081)*(1.-smoothstep(.04,.53,l));
	col*=1.-.162*dot(p,p);
	col+=vec3(.48,.025,.018)*hurt*dot(p,p);
	COLOR=vec4(floor(max(col,vec3(0.))*47.+.5)/47.,1.);
}
