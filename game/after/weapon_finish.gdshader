shader_type spatial;

// Both the display copy and the carried prop use the same local grain.
// Fade the fine finish as the whole prop approaches a few pixels in size.
uniform bool hardwood = false;
uniform bool blade = false;
varying vec3 local;

float hash21(vec2 p) {
	vec3 q = fract(p.xyx * vec3(.1031, .1030, .0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float grain(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = smoothstep(vec2(0.), vec2(1.), fract(p));
	return mix(mix(hash21(cell), hash21(cell + vec2(1., 0.)), f.x),
		mix(hash21(cell + vec2(0., 1.)), hash21(cell + vec2(1.)), f.x), f.y);
}

void vertex() {
	local = VERTEX;
}

void fragment() {
	vec3 base = COLOR.rgb;
	float detail = 1. - smoothstep(.001, .005, length(fwidth(local)));
	if (hardwood && base.r > .17) {
		// Slice through a set of gently curving growth rings. The radial
		// coordinate wraps from the side onto the top of the stock.
		vec2 p = local.zy;
		float curl = grain(p * vec2(14., 26.)) + .24 * grain(p * vec2(23., 64.));
		float r = length(vec2(local.x + .024, p.y + .024 - .075 * p.x)) + .013 * curl;
		float ring = sin(1270. * r + 1.7 * sin(301. * r));
		float line = grain(vec2(p.x * 44., r * 880.));
		float shade = .80 + .24 * curl + detail * (.12 * ring + .32 * (line - .5));
		ALBEDO = base * vec3(.76, .64, .57) * shade;
		ROUGHNESS = .45 + .07 * curl + .05 * ring * detail;
		METALLIC = .015;
	} else {
		vec2 p = blade ? local.yz : local.zy;
		p.y += local.x * .41;
		float mill = grain(p * vec2(75., 1480.)) - .5;
		float polish = grain(p * vec2(28., 77.)) - .5;
		float speck = grain(p * 1160.) - .5;
		float finish = .24 * polish + detail * (.22 * mill + .16 * speck);
		if (blade) finish *= .60;
		float sheen = pow(1. - clamp(dot(NORMAL, VIEW), 0., 1.), 3.);
		ALBEDO = base * (1. + finish) + vec3(.035, .042, .046) * sheen;
		ROUGHNESS = clamp((blade ? .24 : .38) + finish * .56, .17, .59);
		METALLIC = blade ? .7 : .46;
	}
}
