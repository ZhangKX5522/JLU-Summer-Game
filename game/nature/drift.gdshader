shader_type spatial;
render_mode diffuse_burley;
varying vec3 local;
float fleck(vec3 p) {
	vec3 a=fract(p*vec3(.11369,.11718,.1031));
	a+=dot(a,a.zxy+19.19);
	return fract((a.x+a.y)*a.z);
}
void vertex() {
	local=VERTEX;
	if(COLOR.b>.75){
		float amount=dot(sin(VERTEX*29.+cos(VERTEX.yzx*14.)),vec3(.0046));
		amount+=dot(cos(VERTEX*59.+sin(VERTEX.yzx*41.)),vec3(.003));
		VERTEX+=NORMAL*amount;
	}
}
void fragment() {
	float grain=fleck(floor(local*620.));
	ALBEDO=pow(COLOR.rgb,vec3(1.7));
	ROUGHNESS=.68;
	if(COLOR.b>.75){
		float collar=1.-smoothstep(.018,.082,abs(local.y-.675));
		float cavity=1.-smoothstep(.02,.14,local.y);
		float crust=.5+.5*cos(local.x*52.+cos(local.y*84.)+sin(local.z*71.));
		ALBEDO*=mix(vec3(.788,.811,.87),vec3(.893,.923,1.),grain*.56+crust*.44);
		ALBEDO*=1.-.23*collar-.19*cavity;
		ROUGHNESS=.82-.25*grain;
		NORMAL=normalize(NORMAL+.028*(vec3(grain,fleck(floor(local*498.)),fleck(floor(local*369.)))-.5));
	}
}
