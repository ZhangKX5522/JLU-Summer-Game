shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D lettering : filter_linear_mipmap_anisotropic, repeat_disable;
void fragment() {
	// A taut printed skin fixed to the aluminium frame, not a lightbox.
	vec2 p=UV*vec2(25.42,1.265);
	float ripple=sin(7.3*p.x+1.4*p.y)*.22+sin(15.8*p.x-.7*p.y)*.13;
	float edge=min(UV.y,1.-UV.y);
	float edge_fade=1.-smoothstep(.0,.17,edge);
	float seam=smoothstep(.009,.023,edge);
	float ink=texture(lettering,UV).r;
	vec3 base=mix(vec3(.525,.0125,.020),vec3(.981,.944,.835),ink);
	ALBEDO=base*(.89+.11*seam+.042*ripple);
	NORMAL=normalize(NORMAL+vec3(.048*ripple*(1.+2.*edge_fade),0.,0.));
	EMISSION=base*.082;
	ROUGHNESS=.75-.095*ink;
	SPECULAR=.23;
}
