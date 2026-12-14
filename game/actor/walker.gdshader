shader_type spatial;
render_mode diffuse_burley;
uniform vec3 shirt : source_color;
uniform vec3 jeans : source_color;
uniform vec3 pack : source_color;
uniform float tone = 1.;
instance uniform float coverage = 1.;
instance uniform bool athlete = false;
instance uniform bool straps = true;
instance uniform float fit = .55;
varying float jersey;
#include "res://actor/outerwear.gdshaderinc"
void vertex() {
	vec3 bind = vec3(UV,UV2.x);
	vec3 rest = VERTEX;
	jacket=dress_student(bind, COLOR, vec3(.218,.297,.45)+shirt*1.32, NORMAL, VERTEX);
	// Taper the thicker winter cuff just before it meets the short
	// sleeve loft. This keeps the two shells apart at the elbow.
	if (abs(COLOR.a-.125)<.025 && abs(bind.x)>.125 && bind.y<1.33) {
		VERTEX = mix(VERTEX,rest,.86*smoothstep(1.169,1.212,bind.y));
	}
	// UV.y is bind-space height. Preserve baked shadows and piping.
	vec3 c = COLOR.rgb;
	jersey = 0.;
	if (UV.y>1.538) {
		VERTEX.x *= .944+.106*fit;
	} else if (UV.y>.99 && UV.y<1.48 && UV2.x<.132 && abs(UV.x)<.277) {
		VERTEX += NORMAL * ((fit-.47)*.016);
	}
	if (COLOR.a < .04) {
		if (UV.y > .94 && UV.y < 1.51 && c.b > .085 && c.r > .127 && c.b>.6*c.r && c.g>.85*c.r && c.r>c.b) {
			jersey = 1.;
			float ambient = straps ? c.g*1.55 : mix(c.g*1.55,1.,.81);
			c = shirt*ambient;
		} else if (UV.y > .153 && UV.y < .97 && c.b > c.r*1.75) {
			c = (athlete ? vec3(.037,.061,.083) : jeans)*c.b*10.4;
		} else if (UV.y > 1. && UV.y < 1.45 && c.r > .12 && c.r > 2.5*c.g) {
			c = pack*c.r*2.38;
		} else if (UV.y>1.676 && c.b>c.r*1.5) {
			c = mix(c,pack,.65);
		}
	} else if (abs(COLOR.a-.125)<.025) {
		c *= vec3(tone,mix(1.,tone,1.16),mix(1.,tone,1.32));
	}
	COLOR.rgb = c;
}
void fragment() {
	// Keep the depth and shadow passes opaque when a route is not fading.
	if (coverage<.9999) {
		float noise = fract(52.982*fract(dot(floor(FRAGCOORD.xy),vec2(.06711056,.00583715))));
		if (noise>coverage) discard;
	}
	ALBEDO = COLOR.rgb;
	vec3 p = vec3(UV,UV2.x);
	if (jersey>.55) {
		float stripe = 1.-smoothstep(.003,.006,abs(p.y-1.343-.024*abs(p.x)));
		float hem = 1.-smoothstep(.002,.005,abs(p.y-1.225-.129*(abs(p.x)-.195)));
		float mark = smoothstep(.193,.199,abs(p.x))*hem;
		if (athlete) {
			mark = max(mark,stripe);
			mark = max(mark,1.-smoothstep(.003,.006,abs(p.y-1.329-.024*abs(p.x))));
		}
		ALBEDO = mix(ALBEDO,vec3(.88,.77,.62),.89*mark);
	}
	if (jacket.a>0.) {
		ALBEDO = mix(COLOR.rgb,shell_color(jacket.rgb,vec3(UV,UV2.x),COLOR.a),jacket.a);
	}
	ROUGHNESS = .77-.14*campus_air.x;
	SPECULAR = .26;
	if (abs(COLOR.a-.625)<.015) EMISSION=COLOR.rgb*1.74;
}
