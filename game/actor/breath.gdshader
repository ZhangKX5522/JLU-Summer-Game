shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
global uniform vec4 campus_season;
global uniform vec4 campus_air;
instance uniform float elapsed = 0.;
instance uniform float seed = 0.;
instance uniform float pace = 1.;
varying float age;
varying float puff;

void vertex() {
	// A staggered train of three soft wisps per expiration. The origin
	// follows the mouth bone. Camera-facing quads stay small at birth.
	puff = COLOR.r;
	age = mod((elapsed + seed)*pace - puff*.49, 3.14)/1.08;
	float t = min(1., age);
	vec3 drift = vec3(.12*t*t*campus_air.w,.104*t*t,-.038-.28*t);
	vec3 p = (MODEL_MATRIX * vec4(drift,1.)).xyz;
	p.x += .029*sin(t*5.+puff*4.)*t;
	p.y += .052*puff*t;
	VERTEX = (VIEW_MATRIX*vec4(p,1.)).xyz + VERTEX * (.058 + .31*t);
	POSITION = PROJECTION_MATRIX * vec4(VERTEX,1.);
}
void fragment() {
	vec2 p = 2.*UV-1.;
	float curl = sin(10.*p.y+4.*age+8.*puff) * sin(7.*p.x-2.*age);
	float mask = pow(max(0.,1.-dot(p,p)),1.65) * (.84+.16*curl);
	ALBEDO = vec3(.71,.79,.89);
	ROUGHNESS = 1.;
	EMISSION = vec3(.17,.205,.245);
	ALPHA = campus_season.w * .27 * mask * smoothstep(0.,.08,age) * (1.-smoothstep(.08,1.,age));
}
