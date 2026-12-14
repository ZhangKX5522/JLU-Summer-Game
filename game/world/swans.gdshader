shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
varying vec2 facing;
void vertex() {
	facing=normalize((inverse(MODEL_MATRIX)*vec4(CAMERA_POSITION_WORLD,1.)).xz+vec2(0.,.56));
	vec2 w=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
	VERTEX.y+=.024+.012*sin(dot(w,vec2(2.17,3.58))+TIME*2.2)+.009*sin(dot(w,vec2(1.18,-2.49))+TIME*1.93);
}
void fragment() {
	vec2 p=(UV-.5)*vec2(1.76,2.8)+vec2(0.,.56);
	float dark=exp(-dot(p*vec2(4.6,2.6),p*vec2(4.6,2.6)));
	float track=length(vec2(p.x,.53*min(p.y,0.)))-.213-.31*max(p.y,0.);
	float current=track+.012*sin(p.y*17.-TIME*2.+p.x*4.);
	float crest=exp(-2600.*current*current)+.43*exp(-4200.*pow(abs(current-.083),2.));
	crest*=1.-smoothstep(.12,1.57,p.y);
	crest*=.71+.29*sin(14.*p.y-3.*TIME);
	ALBEDO=mix(vec3(.012,.047,.056),vec3(.79,.87,.94),crest);
	// A soft, broken patch of reflected plumage at grazing angles.
	float shimmer=sin(p.x*91.+TIME*2.)*.023+sin(p.y*73.-TIME*3.)*.015;
	vec2 echo=(p-.32*facing+shimmer)*vec2(3.45,2.18);
	float reflection=exp(-dot(echo,echo))*(.23+shimmer*2.7);
	reflection*=1.-smoothstep(.61,.82,length(p));
	ALBEDO=mix(ALBEDO,vec3(.69,.77,.83),smoothstep(.02,.14,reflection));
	ALPHA=dark*.5+crest*.32+reflection;
}
