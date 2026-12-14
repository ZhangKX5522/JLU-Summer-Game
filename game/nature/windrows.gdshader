shader_type spatial;
render_mode cull_disabled;
global uniform vec4 campus_season;
global uniform vec4 campus_air;
void vertex(){
	float growth=1.+.43*campus_season.z-.23*campus_season.x;
	VERTEX*=growth*(1.-smoothstep(.13,.82,campus_season.w));
}
void fragment(){
	vec3 base=mix(COLOR.rgb*.73,vec3(.64,.236,.029),campus_season.z*.59);
	ALBEDO=base*(1.-campus_air.x*.33);
	ROUGHNESS=.93-.28*campus_air.x;
}
