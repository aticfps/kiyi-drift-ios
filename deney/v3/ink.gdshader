shader_type spatial;
render_mode unshaded, cull_front;
uniform vec4 bones[39];
uniform float grow=.022;
uniform float dead=0.;
uniform vec3 ink=vec3(.07,.06,.085);
vec3 bend(int b,vec4 v){
	return vec3(dot(bones[b*3],v),dot(bones[b*3+1],v),dot(bones[b*3+2],v));
}
void vertex(){
	int a=int(UV.x+.5);
	int b=int(UV.y+.5);
	vec3 r=VERTEX;
	{
		float head=smoothstep(1.53,1.6,r.y);
		vec3 c=vec3(0.,1.55,.0);
		r=mix(r,(r-c)*vec3(1.2,1.12,1.16)+c,head);
		float neck=smoothstep(1.44,1.5,r.y)*(1.-head);
		r.xz*=1.+.18*neck;
		// Broader in the shoulder, deeper in the chest, arms with it.
		float up=smoothstep(1.12,1.4,r.y)*(1.-smoothstep(1.46,1.53,r.y));
		float arm=step(2.5,UV.x)*step(UV.x,6.5);
		r.x*=1.+.07*up*(1.-arm);
		r.z*=1.+.1*up*(1.-arm);
		if(arm>.5){
			float side=sign(r.x);
			float axis=side*mix(.225,.186,clamp((r.y-.86)/.6,0.,1.));
			r.x=axis+(r.x-axis)*1.16+side*.014;
			r.z*=1.14;
			// Hands that can be seen.
			float hand=1.-smoothstep(.84,.9,r.y);
			vec3 h=vec3(side*.24,.86,-.012);
			r=mix(r,(r-h)*vec3(1.45,1.12,1.22)+h,hand);
		}
		// Calves and shoes.
		if(UV.x>6.5&&r.y<.5){
			float side=sign(r.x);
			r.x=side*.1+(r.x-side*.1)*1.12;
			r.z*=mix(1.1,1.04,smoothstep(.0,.2,r.y));
		}
	}
	if(dead>.5){
		float arm=step(2.5,UV.x)*step(UV.x,6.5);
		float side=sign(r.x);
		if(dead>1.5){
			// Nothing but sinew: wasted belly, thin long arms and claws, a stretched jaw.
			float waist=smoothstep(.96,1.08,r.y)*(1.-smoothstep(1.16,1.3,r.y))*(1.-arm);
			r.xz*=1.-.24*waist;
			if(arm>.5){
				float axis=side*mix(.24,.2,clamp((r.y-.86)/.6,0.,1.));
				r.x=axis+(r.x-axis)*.74;r.z*=.8;
				r.y=1.42-(1.42-r.y)*1.16;
				if(r.y<.72)r.y-=(.72-r.y)*.55;
			}
			if(UV.x>6.5&&r.y<.8){r.x=side*.1+(r.x-side*.1)*.82;r.z*=.86;}
			float jaw=smoothstep(1.66,1.58,r.y)*smoothstep(1.52,1.56,r.y)*step(r.z,.02);
			r.y-=.035*jaw;r.z-=.02*jaw;
		}else{
			// Swollen on one side, one shoulder hanging.
			float belly=smoothstep(.92,1.04,r.y)*(1.-smoothstep(1.14,1.28,r.y))*(1.-arm);
			r.xz*=1.+.13*belly;
			r.y-=.05*smoothstep(.06,.2,r.x)*smoothstep(1.1,1.4,r.y)*(1.-smoothstep(1.5,1.56,r.y));
		}
	}
	r+=NORMAL*grow;
	vec4 p=vec4(r,1.);
	vec4 n=vec4(NORMAL,0.);
	VERTEX=mix(bend(b,p),bend(a,p),UV2.x);
	NORMAL=normalize(mix(bend(b,n),bend(a,n),UV2.x));
}
void fragment(){
	ALBEDO=ink;
}
