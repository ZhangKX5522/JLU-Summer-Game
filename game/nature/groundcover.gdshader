shader_type spatial;
global uniform vec4 campus_season;
global uniform vec4 campus_air;
render_mode cull_disabled, diffuse_lambert_wrap, specular_schlick_ggx;
uniform sampler2D sprays : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D blossom : source_color, filter_linear_mipmap, repeat_disable;
varying flat float fade;
varying float foot;
varying float tip_snow;

void vertex(){
	vec3 p = MODEL_MATRIX[3].xyz;
	float d = length(MAIN_CAM_INV_VIEW_MATRIX[3].xyz-p);
	bool tuft = UV.x >= .5 && UV.y >= .75 && COLOR.a > .1 && COLOR.a < .78;
	fade = tuft ? smoothstep(24.,45.,d) : (COLOR.a > .78 ? smoothstep(64.,83.,d) : smoothstep(90.,124.,d));
	if(fade>=1.){
		VERTEX=vec3(0.);
		foot=0.;tip_snow=0.;
	}else{
		float whorl = dot(vec2(-.33,.58),p.xz) + TIME*2.6;
		float wind = sin(whorl) + .31*sin(whorl*1.42+INSTANCE_CUSTOM.w);
		foot = 1.-smoothstep(.0,.34,VERTEX.y);
		float tip = smoothstep(.12,1., VERTEX.y);
		wind += .21*sin(TIME*4.6+dot(VERTEX,vec3(.64,2.2,1.93))+INSTANCE_CUSTOM.w);
		wind*=.72+1.27*campus_air.w;
		tip_snow=smoothstep(.38,.91,VERTEX.y+.29*NORMAL.y);
		float s = tuft ? .32*VERTEX.y : .048*tip;
		VERTEX += (vec3(-.87,0,.36)*mat3(MODEL_MATRIX)) * (tip*s*wind);
		VERTEX.y *= 1.-.81*fade;
		if(tuft || COLOR.a>.78){
			float retreat=smoothstep(.14,.9,campus_season.w);
			VERTEX*=1.-retreat;
		}
		if (COLOR.a < .78 || COLOR.a > .93) COLOR.rgb *= INSTANCE_CUSTOM.rgb;
	}
}

void fragment(){
	SPECULAR = .12;
	if (COLOR.a > .93) {
		vec4 m = texture(blossom,UV,-.46);
		vec3 col = mix(vec3(1.),COLOR.rgb,smoothstep(.099,.142,length(UV-.5)));
		vec3 spring=mix(vec3(.996,.46,.597),vec3(.972,.827,.778),COLOR.g);
		col=mix(col,spring,campus_season.x*smoothstep(.09,.16,length(UV-.5)));
		ALBEDO = m.rgb * col;
		ALPHA = m.a+.13;
		BACKLIGHT = ALBEDO * vec3(.54,.29,.19);
	} else if (COLOR.a > .78 && COLOR.a < .84) {
		ALBEDO = vec3(.064,.139,.024);
		ALPHA = 1.;
	} else if (COLOR.a<.1) {
		ALBEDO = vec3(.086,.045,.018);
		ALPHA = 1.;
	} else {
		vec4 m = texture(sprays,UV,-.37);
		vec3 c = COLOR.rgb*m.rgb*mix(vec3(1.),vec3(.59,.67,.48),foot);
		ALBEDO = c;
		vec2 inset=.5-abs(fract(UV*4.)-.5);
		float rim=smoothstep(.0,.015,min(inset.x,inset.y));
		ALPHA = m.a*rim+.164;
		float rib = smoothstep(.17,.52,m.g);
		BACKLIGHT = c * vec3(1.01,.84,.42)*(.67+.61*rib);
		SPECULAR = .12+rib*.14;
	}
	float coat=campus_season.w*tip_snow;
	ALBEDO*=1.+campus_season.z*vec3(.68,-.16,-.32);
	ALBEDO=mix(ALBEDO*(1.-.2*campus_air.x),vec3(.69,.748,.81),coat);
	BACKLIGHT*=1.-coat;
	SPECULAR+=.12*campus_air.x;
	ROUGHNESS=.82-.28*campus_air.x;
	if(fade>0.){
		float pattern=fract(52.9829189*fract(dot(floor(FRAGCOORD.xy),vec2(.06711056,.00583715))));
		ALPHA*=step(fade,pattern);
	}
	ALPHA_SCISSOR_THRESHOLD = .5;
}
