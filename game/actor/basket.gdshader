shader_type spatial;
varying vec3 ball;
void vertex() {ball = NORMAL;}
void fragment() {
	vec3 p = normalize(ball);
	float groove = min(min(abs(p.x),abs(p.y)),abs(abs(p.z)-.52+.29*p.y*p.y));
	float pebbles = sin(p.x*179.+p.z*71.)*sin(p.y*173.-p.z*121.);
	ALBEDO = mix(vec3(.019,.011,.007),vec3(.56,.121,.021)*(1.+.16*pebbles),
		smoothstep(.013,.029+fwidth(groove),groove));
	ROUGHNESS = .69;
}
