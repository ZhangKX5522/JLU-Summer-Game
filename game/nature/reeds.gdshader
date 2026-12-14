shader_type spatial;
global uniform vec4 campus_season;
global uniform vec4 campus_air;
render_mode cull_disabled, diffuse_lambert_wrap, specular_schlick_ggx;
uniform sampler2D spires : source_color, filter_linear_mipmap, repeat_disable;
varying flat float dissolve;
varying float glow;

void vertex(){
	vec3 origin=MODEL_MATRIX[3].xyz;
	vec3 eye=MAIN_CAM_INV_VIEW_MATRIX[3].xyz;
	dissolve=smoothstep(70.,104.,length(eye-origin));
	float phase=dot(origin.xz,vec2(.62,.28))+TIME*1.91;
	float gust=sin(phase)+.37*sin(phase*1.73+INSTANCE_CUSTOM.w);
	gust*=.74+1.38*campus_air.w;
	float bend=clamp(VERTEX.y,0.,1.34);
	VERTEX+=(vec3(-.83,.0,.46)*mat3(MODEL_MATRIX))*(.064*bend*bend*gust);
	VERTEX.y*=(1.-dissolve*.78)*(1.-campus_season.w*.32);
	glow=smoothstep(.16,1.05,bend);
	COLOR.rgb*=INSTANCE_CUSTOM.rgb;
}

void fragment(){
	vec3 c=COLOR.rgb;
	float alpha=1.;
	if(COLOR.a>.2){
		vec2 uv=vec2((step(.5,COLOR.a)+UV.x)*.5,1.-UV.y);
		vec4 m=texture(spires,uv,-.37);
		alpha=m.a+.205;
		c*=m.rgb;
		if(COLOR.a<.5)c*=vec3(.83,.78,.71);
	}else{
		// A pale midrib and a dark folded half on each tapering leaf.
		c*=.89+.17*UV.x+.22*(1.-smoothstep(.01,.11,abs(UV.x-.52)));
	}
	float light=clamp(1.16*c.g+.35*glow,.13,1.1);
	float dry=campus_season.z*.81+campus_season.w;
	c=mix(c,vec3(.53,.376,.199)*light,dry);
	c=mix(c,vec3(.72,.74,.8),campus_season.w*smoothstep(.58,.84,light));
	ALBEDO=c*(1.-campus_air.x*.24);
	BACKLIGHT=c*vec3(1.06,.91,.57)*(.6+.61*glow);
	float pattern=fract(52.9829189*fract(dot(floor(FRAGCOORD.xy),vec2(.06711056,.00583715))));
	ALPHA=alpha*step(dissolve,pattern);
	ALPHA_SCISSOR_THRESHOLD=.5;
	ROUGHNESS=.67-.18*campus_air.x;
	SPECULAR=.16;
}
