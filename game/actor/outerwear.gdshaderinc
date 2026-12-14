// Reuse the skinned arm and neck lofts from tools/actor/model.py.
// UV + UV2.x hold the bind position, independent of grip and pose.
global uniform vec4 campus_season;
global uniform vec4 campus_air;
varying vec4 jacket;
vec4 dress_student(vec3 bind_pos, vec4 dye, vec3 tint, vec3 normal, inout vec3 vertex) {
	vec4 coat=vec4(0.);
	float winter=campus_season.w;
	float cover=smoothstep(.015,.95,max(winter,campus_air.x));
	if (cover>0.) {
		float y=bind_pos.y;
		float x=abs(bind_pos.x);
		float z=bind_pos.z;
		bool skin=abs(dye.a-.125)<.02;
		bool arm=skin && x>.125 && abs(z)<.075 && y>.89 && y<1.33;
		bool neck=skin && x<.08 && abs(z)<.08 && (abs(y-1.492)<.001 || abs(y-1.555)<.0002);
		bool tee=dye.a<.04 && y>.92 && y<1.52 && z<.155 &&
			dye.g>.86*dye.r && dye.b>.61*dye.r && dye.b<dye.r && dye.g>.12;
		if (arm || neck || tee) {
			// Keep the pack straps and wrist pivots in their original positions.
			float lift=0.;
			float occlusion=min(1.,dye.g*1.64);

			if (arm) {
				occlusion=min(1.,dye.r*1.93);
				lift=(.017+.004*winter)*smoothstep(.88,.954,y)*(1.-smoothstep(1.235,1.30,y));
				lift+=.004*smoothstep(1.13,1.21,y);
			}
			vec3 cloth=tint*mix(vec3(.16,.32,.34),vec3(.56,.50,.37),winter);
			vec3 trim=tint*vec3(.045,.092,.135);

			if (neck) {
				lift=(.011+.013*winter)*smoothstep(1.44,1.49,y);
				cloth=mix(trim,vec3(.46,.11,.043),winter);
				occlusion=.9;
			}
			vertex+=normal*lift*cover;
			coat=vec4(cloth*occlusion,cover);
		}
	}
	return coat;
}

// A curved shoulder seam and knitted collar stay attached as the elbows bend.
vec3 shell_color(vec3 cloth, vec3 p, float material) {
	bool collar=material>.08 && p.y>1.44;
	if (collar) {
		float knit=sin(p.x*410.+p.z*370.);
		return cloth*(.89+.075*knit+.065*sin(p.y*295.));
	}
	float seam=p.y+.047*abs(p.x)+.018*abs(p.z)-1.343;
	float yoke=max(smoothstep(-.002,.002,seam),1.-smoothstep(.936,.940,p.y));
	vec3 coat=mix(cloth,cloth*vec3(.093,.2,.34),yoke);
	float piping=1.-smoothstep(.001,.003,abs(seam-.004));
	return mix(coat,vec3(.81,.66,.42),.34*piping);
}
