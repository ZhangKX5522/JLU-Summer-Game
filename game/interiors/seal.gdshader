shader_type spatial;
render_mode blend_mix, depth_draw_never;

uniform sampler2D emblem : filter_linear_mipmap_anisotropic, repeat_disable;

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.48;
	ALPHA = texture(emblem, UV).a;
}
