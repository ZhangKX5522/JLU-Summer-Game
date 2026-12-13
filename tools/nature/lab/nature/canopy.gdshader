shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_schlick_ggx;
uniform sampler2D leaf_atlas : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D trunk_image : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float wind_strength : hint_range(0.0,2.0) = 0.85;
uniform vec3 lod_eye;
uniform vec4 bands = vec4(24.,38.,87.,117.);
varying flat float shade_distance;
varying flat vec3 screen_mask;
varying float tint;
varying float blade;
varying float transmission;
varying float lower_bark;

void vertex(){
	vec3 origin = MODEL_MATRIX[3].xyz;
	shade_distance = length(lod_eye.xz-origin.xz);
	float stage = floor(INSTANCE_CUSTOM.w*.25);
	float seed = INSTANCE_CUSTOM.w - (stage*4.+2.);
	float f = smoothstep(bands.x,bands.y,shade_distance);
	float g = smoothstep(bands.z,bands.w,shade_distance);
	float h = smoothstep(393.,456.,shade_distance);
	// Identical screen samples choose exactly one geometry level in an overlap.
	// Ranges are half-open, with the incoming mesh owning the lower samples.
	if(stage < .5) screen_mask = vec3(f, 1., seed);
	else if(stage < 1.5) screen_mask = vec3(g,f,seed);
	else screen_mask = vec3(h,g,seed);
	float branch = COLOR.a;
	// Individual growth habit, continuous in both mesh levels. Anchor
	// the bole while letting the leader lean and the outer tips fan out.
	float habit = smoothstep(1.75,9.6,VERTEX.y);
	float fan = sin(seed*4.71 + VERTEX.y*.63);
	float lean = cos(seed*3.95+origin.z*.133);
	VERTEX.xz *= 1.+vec2(fan,lean)*(.067+.032*habit);
	VERTEX.xz += vec2(lean,fan)*habit*.59;
	VERTEX.y += smoothstep(.8,3.9,length(VERTEX.xz))*fan*.24*habit;
	lower_bark=1.-smoothstep(.02,.84,VERTEX.y);
	vec3 sunlight=normalize(vec3(.82,.179,.523));
	vec3 view_dir=normalize(origin+vec3(.0,5.,.0)-lod_eye);
	float backlit=smoothstep(.03,.96,dot(view_dir,sunlight));
	float flank=.5+.5*dot(normalize(MODEL_NORMAL_MATRIX*NORMAL),sunlight);
	transmission=(.22+.78*backlit)*(.61+.39*flank);
	float phase = TIME*1.36 + dot(origin.xz, vec2(.115,.163)) + seed;
	float bend = min(VERTEX.y*VERTEX.y*.010,1.4);
	float cap = smoothstep(.6,1.8,VERTEX.y);
	float sway = (sin(phase)+.28*sin(phase*2.032+2.)) * bend * .127;
	blade = 0.;
	if(branch > .1 && branch < .93){
		float flutter = sin(phase*2.9 + dot(VERTEX,vec3(.81,1.17,.51)));
		float tip = smoothstep(.26,.73,branch);
		sway += tip * flutter * .041;
		VERTEX.y += cap * tip * flutter * wind_strength * .029;
		blade = clamp(.52+flutter*.065+.34*tip,0.,1.);
	}
	VERTEX += (vec3(-.84,0.,.39) * mat3(MODEL_MATRIX)) * (wind_strength * cap * sway);
	COLOR.rgb *= INSTANCE_CUSTOM.rgb;
	tint = smoothstep(1.2,10.,VERTEX.y);
	// A small loading margin is intentional. Collapse invisible batches here
	// so that they consume no fill rate while waiting for CPU grid refresh.
	if (screen_mask.x >= screen_mask.y) VERTEX = vec3(0.);
}

void fragment(){
	float coverage = 1.;
	if(screen_mask.x > .0 || screen_mask.y < 1.){
		vec2 pixel = floor(FRAGCOORD.xy);
		float pattern = fract(52.9829189 * fract(dot(pixel,vec2(.06711056,.00583715))) + screen_mask.z);
		coverage = step(screen_mask.x,pattern)*(1.-step(screen_mask.y,pattern));
	}
	if(COLOR.a<.1){
		vec3 bark = texture(trunk_image,UV).rgb;
		float detail = 1.-smoothstep(3.,14.,shade_distance);
		if(detail>.0){
			vec3 fine = texture(trunk_image, UV*vec2(2.83,2.11)+vec2(.24,.57)).rgb;
			bark *= mix(vec3(1.),clamp(.82+fine*1.31,vec3(.85),vec3(1.22)),detail);
			// Derivative bump mapping gives even the small twigs a ridged surface
			// without a second 2K texture or tangent streams.
			float depth = dot(bark,vec3(.23,.64,.13));
			vec3 px = dFdx(VERTEX);
			vec3 py = dFdy(VERTEX);
			vec3 r1 = cross(py,NORMAL);
			vec3 r2 = cross(NORMAL,px);
			float det = dot(px,r1);
			vec3 grad = dFdx(depth)*r1+dFdy(depth)*r2;
			NORMAL = normalize(NORMAL - sign(det)*grad * (.0045 * detail/max(abs(det),1e-8)));
		}
		ALBEDO = (bark*.89+vec3(.019,.015,.012))*COLOR.rgb*(1.-tint*.2);
		// Dark green moisture and moss settle in the hollows at ground level.
		ALBEDO *= mix(vec3(1.),vec3(.52,.68,.39),lower_bark*(.69+clamp(bark.g,0.,.30)));
		ROUGHNESS=.86;
		SPECULAR=.21;
		ALPHA=coverage;
	} else {
		vec4 leaf=texture(leaf_atlas,UV,-.29);
		float remote=step(.93,COLOR.a);
		float threshold=mix(.37,.30,remote);
		// Limit alpha near atlas seams. Wide mips at a grazing angle can
		// otherwise pick up a false twig from the neighbouring tile.
		vec2 inset=.5-abs(fract(UV*4.)-.5);
		float rim=smoothstep(.0,.018,min(inset.x,inset.y));
		ALPHA=clamp(leaf.a*rim-threshold+.5,0.,1.)*coverage;
		vec3 collar=mix(vec3(.66,.73,.61),vec3(1.18,1.08,.97),tint);
		vec3 c=leaf.rgb*COLOR.rgb*mix(collar,vec3(.91),remote);
		float vein=smoothstep(.17,.43,leaf.g);
		float sun_edge=transmission*(.31+.51*blade+.28*vein);
		c*=mix(vec3(.89,.96,.95),vec3(1.17,1.05,.86),sun_edge);
		ALBEDO=c;
		BACKLIGHT=c*vec3(.86,.74,.37)*(.65+blade*.41+vein*.31+sun_edge*.67);
		ROUGHNESS=.78+.12*(1.-vein);
		SPECULAR=.18*blade;
	}
	ALPHA_SCISSOR_THRESHOLD=.5;
}
