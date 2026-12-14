shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
instance uniform float foam = 1.;
instance uniform vec3 beak = vec3(0.,1.,0.);
varying vec2 facing;
varying float shore;
void vertex() {
	facing=normalize((inverse(MODEL_MATRIX)*vec4(CAMERA_POSITION_WORLD,1.)).xz+vec2(0.,.56));
	vec2 w=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
	shore=w.y;
	VERTEX.y+=.024+.012*sin(dot(w,vec2(2.17,3.58))+TIME*2.2)+.009*sin(dot(w,vec2(1.18,-2.49))+TIME*1.93);
}
void fragment() {
	vec2 p=(UV-.5)*vec2(2.62,3.8)+vec2(0.,.56);
	float dark=exp(-dot(p*vec2(3.48,2.34),p*vec2(3.48,2.34)));
	float track=length(vec2(p.x,.53*min(p.y,0.)))-.213-.31*max(p.y,0.);
	float current=track+.012*sin(p.y*17.-TIME*2.+p.x*4.);
	float crest=exp(-2600.*current*current)+.43*exp(-4200.*pow(abs(current-.083),2.));
	crest*=1.-smoothstep(.12,1.57,p.y);
	crest*=.71+.29*sin(14.*p.y-3.*TIME);
	ALBEDO=mix(vec3(.012,.047,.056),vec3(.79,.87,.94),crest);
	// A soft, broken patch of reflected plumage at grazing angles.
	float shimmer=sin(p.x*91.+TIME*2.)*.023+sin(p.y*73.-TIME*3.)*.015;
	vec2 echo=(p-.41*facing+shimmer)*vec2(3.45,2.18);
	float reflection=exp(-dot(echo,echo))*(.23+shimmer*2.7);
	// Small broken glints under the neck, displaced towards the observer.
	vec2 line=p-vec2(0.,-.29);
	float along=dot(line,facing);
	float width=dot(line,vec2(facing.y,-facing.x))+.51*shimmer+.022*sin(47.*along+TIME*2.);
	reflection+=.126*exp(-141.*width*width)*smoothstep(.12,.38,along)*(1.-smoothstep(.42,.9,along));
	reflection*=1.-smoothstep(.61,.82,length(p));
	ALBEDO=mix(ALBEDO,vec3(.54,.62,.73),smoothstep(.02,.14,reflection));
	float r=length(p-beak.xz);
	float drink=(1.-smoothstep(.01,.08,beak.y))*(1.-smoothstep(.08,.32,r));
	float ripple=drink*pow(abs(cos(r*32.-TIME*5.)),5.);
	ALBEDO=mix(ALBEDO,vec3(.69,.79,.91),ripple);
	ALPHA=min(.8,dark*.64+crest*.26+reflection+.29*ripple)*foam*smoothstep(-623.91,-623.71,shore);
}
