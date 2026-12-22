// Bodies drawn as the lamps at night see them (drive/casts.gd). A shader that includes this
// under CAST puts each vertex into the field of one lamp; what comes out is how far away
// the body is. world/beams.gdshaderinc looks it up to shape the shadow behind it.
// Which lamp: 1000 m of height for each, added to where the body stands. 5 and 6 are the
// fires once more, for a body on the seam behind them.
const vec2 CAST_SHEET=vec2(512.,896.);
const vec2 CAST_RISE=vec2(-5.,.4);
// Lamp on the ground, height it casts from, reach / direction, half width per metre.
uniform vec4 cast_from[5];
uniform vec4 cast_way[5];
varying vec3 cast_at;

vec4 cast_cell(int i){
	return i<3?vec4(i==1?256.:0.,i==2?256.:0.,256.,256.):vec4(0.,512.+192.*float(i-3),512.,192.);
}
// middle: where the body stands, so that one across the seam stays in one piece.
vec4 cast(vec3 p,vec3 middle,out vec3 spot){
	float slot=floor((p.y+500.)/1000.);
	int i=int(slot+.5);
	p.y-=1000.*slot;
	float side=0.;
	if(i>4){
		i-=2;
		side=1.;
	}
	vec2 rel=p.xz-cast_from[i].xz;
	float x;
	float far;
	float wide;
	if(i<3){
		vec2 dir=cast_way[i].xy;
		far=dot(rel,dir);
		wide=max(far*cast_way[i].z+.12,.02);
		x=dot(rel,vec2(-dir.y,dir.x))/wide;
	}else{
		far=length(rel);
		wide=max(far,.02);
		vec2 c=middle.xz-cast_from[i].xz;
		float a=atan(c.y,c.x);
		x=(a+atan(c.x*rel.y-c.y*rel.x,dot(c,rel)))/PI;
		x-=side*2.*sign(a);
	}
	float v=((p.y-cast_from[i].y)/wide-CAST_RISE.x)/(CAST_RISE.y-CAST_RISE.x);
	spot=vec3(x,v,far/cast_from[i].w);
	vec4 cell=cast_cell(i);
	vec2 px=cell.xy+vec2(x*.5+.5,v)*cell.zw;
	return vec4(px/CAST_SHEET*2.-1.,1.-clamp(spot.z,0.,1.),1.);
}
vec3 cast_show(vec3 spot){
	if(abs(spot.x)>1.||spot.y<0.||spot.y>1.||spot.z<.002||spot.z>1.)discard;
	// Two bytes; written so that they are left as they are after the way to the screen.
	float d=spot.z*254.;
	vec3 c=vec3(floor(d)/255.,fract(d),0.);
	return mix(c/12.92,pow((c+.055)/1.055,vec3(2.4)),step(.04045,c));
}
