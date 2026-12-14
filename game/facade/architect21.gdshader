shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

#include "res://world/horizon.gdshaderinc"
uniform sampler2D reflected_campus : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D granite : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D granite_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 world;
varying vec3 local;
varying vec3 up_normal;

void vertex() {
	local = VERTEX;
	world = (MODEL_MATRIX * vec4(local, 1.)).xyz;
	up_normal = MODEL_NORMAL_MATRIX * NORMAL;
	if (COLOR.a > .576) {
		// Reeds stay rooted at the actual shoreline. Shallow tips move most.
		float wind = sin(world.x * .74 + world.z * .68 + TIME * 1.52);
		float flex = smoothstep(.14, .77, world.y);
		VERTEX.xz += vec2(.061, -.037) * wind * flex * (.38 + campus_air.w);
	}
}

float hash(vec3 p) {
	vec3 q = fract(p * vec3(.139, .161, .197));
	q += dot(q, q.yzx + 24.64);
	return fract((q.x + q.z) * q.y);
}

// A continuous vestibule runs behind each complete set of doors, including
// the upper panes. Intersect a room with the camera ray, in facade metres.
vec3 entrance_reflection(vec3 ray) {
	// Local campus atlas. Use the central library, north flag court and
	// south lawn captures. The HDR sky lobe is supplied by the renderer.
	float row = world.x < -500. ? 9. : (world.z < -213. ? 4. : 1.);
	bool z_face = abs(ray.z) > abs(ray.x);
	float side = z_face ? (ray.z>0. ? 0. : 2.) : (ray.x>0. ? 1. : 3.);
	float horizontal = z_face ? -ray.x/(ray.z+.00001) : ray.z/(ray.x+.00001);
	float vertical = -ray.y / max(.001,max(abs(ray.x),abs(ray.z)));
	vec2 tile = clamp(.5 + .5*vec2(horizontal,vertical),vec2(.015),vec2(.985));
	vec3 photo = textureLod(reflected_campus,(tile+vec2(side,row))/vec2(4.,16.),1.4).rgb;
	float zenith = smoothstep(.088,.41,ray.y);
	vec3 sky = min(evening(ray,4.), vec3(1.9));
	// Keep the canopy and architectural silhouette. Correct the strong
	// sunset colours baked into the bright areas of the daytime sky.
	float clear = smoothstep(.115,.56,dot(photo,vec3(.27,.61,.12)));
	return mix(adapt_probe(photo),sky*.49,zenith*clear)*(1.-smoothstep(.69,.96,abs(vertical)));
}

vec3 lobby(vec3 n, vec3 view) {
	vec3 edge = vec3(n.z, 0., -n.x);
	vec2 p = vec2(dot(edge, local), local.y);
	vec3 d = vec3(-dot(edge, view), -view.y, max(.01, dot(view, n)));
	bool library = world.x < -500.;
	float ceiling = library ? 3.61 : 3.16;
	vec3 room = vec3(6.47, ceiling, 6.65);
	vec3 travel = vec3(6.47 - sign(d.x)*p.x, d.y > 0. ? ceiling-p.y : p.y, room.z) / max(abs(d), vec3(.001));
	float t = min(travel.x, min(travel.y, travel.z));
	vec3 hit = vec3(p, 0.) + t*d;
	float softness = clamp(length(fwidth(hit)), .009, .49);
	vec2 repeat = abs(fract(hit.xz / vec2(2.15,1.57))-.5);
	vec2 strip = 1.-smoothstep(vec2(.321,.065)-softness, vec2(.321,.065)+softness,repeat);
	float overhead = smoothstep(ceiling-.05,ceiling-.005,hit.y);
	float floor_shine = 1.-smoothstep(.0,.16,hit.y);
	float rim = smoothstep(.035,.22,min(hit.y,ceiling-hit.y));
	float column = smoothstep(.423-softness,.469+softness,abs(fract(hit.x*.58)-.5));
	// The library repair photographs show square stone piers, dark inner
	// glazing and linear ceiling lights. Preserve parallax between those
	// three depths, including their dim reflection on the polished floor.
	vec2 inner = p + 3.74*d.xy/d.z;
	vec2 projected = abs(fract(inner / vec2(1.51, 1.98))-.5);
	vec2 aa = clamp(fwidth(inner)*.47,vec2(.004),vec2(.165));
	float rail = smoothstep(.471-aa.x,.48+aa.x,projected.x);
	float head = smoothstep(.471-aa.y,.48+aa.y,projected.y);
	float pane = smoothstep(.04,.18,inner.y)*(1.-smoothstep(ceiling-.21,ceiling-.05,inner.y));
	float behind = .97 - pane*(.34+.35*max(rail,head));
	float tile = abs(fract(hit.x*.81)-.5);
	float joints = smoothstep(.48-softness,.49+softness,tile);
	float baseboard = 1.-smoothstep(.076,.145,hit.y);
	float pier = abs((p.x + 2.11*d.x/d.z));
	float silhouette = 1.-smoothstep(.282,.34,abs(pier-3.75));
	silhouette *= smoothstep(2.06,2.11,t);
	float columns = silhouette*(.128+.12*smoothstep(3.68,3.74,pier));
	float shell = (.064 + .081*overhead + .132*floor_shine + .042*rim)*(1.-.61*column-.124*joints);
	float light = (overhead + floor_shine*.061)*strip.x*strip.y;
	vec3 lamps = library ? vec3(1.,.838,.624) : vec3(1.,.686,.372);
	vec3 ambient = mix(vec3(.124,.144,.155),lamps,campus_air.z);
	vec3 interior = ambient * mix(shell*behind, columns, silhouette);
	interior += lamps * light*(.083 + 1.04*campus_air.z)*(1.-silhouette);
	return interior * smoothstep(.05,.57,d.z)*(1.-.35*baseboard*(1.-floor_shine));
}

void fragment() {
	if (!FRONT_FACING) NORMAL = -NORMAL;
	vec3 n = normalize(up_normal);
	int kind = int(round(COLOR.a*8.));
	vec3 tint = pow(COLOR.rgb,vec3(2.2));
	float wet = campus_air.x*(.37+.59*max(0.,n.y));
	float snow = campus_season.w*smoothstep(.55,.945,n.y);
	float grain = (hash(floor(world*198.))-.5)*(1.-smoothstep(.001,.014,length(fwidth(world))));
	if (kind==1) {
		vec3 eye = normalize((INV_VIEW_MATRIX*vec4(VIEW,0.)).xyz);
		vec3 ray = reflect(-eye, n);
		float rim = pow(1.-clamp(dot(eye,n),0.,1.),3.);
		EMISSION = lobby(n,eye) + entrance_reflection(ray)*(.246+.52*rim);
		tint *= .19;
	} else if (kind==2) {
		EMISSION = vec3(1.,.73,.401)*(.2+3.88*campus_air.z);
	} else if (kind==3) {
		tint *= .71+.061*cos(local.y*29.31);
		EMISSION = tint*vec3(.75,.47,.29)*campus_air.z;
	} else if (kind==4) {
		float stain=1.-smoothstep(.149,.318,world.y+.028*sin(world.x*9.)+.012*sin(world.z*16.));
		wet = max(wet,stain*.87);
		vec3 dominant = abs(n);
		vec2 plane = dominant.y > max(dominant.x,dominant.z) ? world.xz :
			(dominant.x > dominant.z ? world.zy : world.xy);
		vec2 p = plane*.81;
		float mineral = dot(texture(granite,p).rgb,vec3(.22,.66,.12));
		vec2 relief = texture(granite_n,p).rg*2.-1.;
		tint *= .59 + .77*min(1.,mineral*1.66) + .058*sin(world.x*13.9+world.z*7.) + .034*cos(world.y*83.);
		vec3 perturb = vec3(relief.x, relief.y, .52*relief.x-.82*relief.y);
		NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*perturb*.47);
	} else if (kind==5) {
		tint = mix(tint,vec3(.328,.206,.076),campus_season.z*.75+campus_season.w);
		snow *= .27;
	}
	ALBEDO = mix(tint*(1.+.17*grain-.27*wet), vec3(.735,.803,.895),snow);
	METALLIC = UV.y*(1.-snow);
	ROUGHNESS = mix(max(.113,UV.x+.081*grain-.235*wet),.816,snow);
}
