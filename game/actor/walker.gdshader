shader_type spatial;
render_mode diffuse_burley;
uniform vec3 shirt : source_color;
uniform vec3 jeans : source_color;
uniform vec3 pack : source_color;
#include "res://actor/outerwear.gdshaderinc"
void vertex() {
	jacket=dress_student(vec3(UV,UV2.x), COLOR, vec3(.48,.60,.84)+shirt*.58, NORMAL, VERTEX);
	// UV.y is bind-space height. Preserve baked shadows and piping.
	vec3 c = COLOR.rgb;
	if (COLOR.a < .04) {
		if (UV.y > .94 && UV.y < 1.51 && c.b > .18 && c.r > .27) {
			c = shirt*c.g*1.55;
		} else if (UV.y > .153 && UV.y < .97 && c.b > c.r*1.75) {
			c = jeans*c.b*10.4;
		} else if (UV.y > 1. && UV.y < 1.45 && c.r > .12 && c.r > 2.5*c.g) {
			c = pack*c.r*2.38;
		}
	}
	COLOR.rgb = c;
}
void fragment() {
	ALBEDO = COLOR.rgb;
	if (jacket.a>0.) {
		ALBEDO = mix(COLOR.rgb,shell_color(jacket.rgb,vec3(UV,UV2.x),COLOR.a),jacket.a);
	}
	ROUGHNESS = .77;
	SPECULAR = .26;
}
