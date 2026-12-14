shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// Four baked channels: yarn structure, dye variation, scuff mask, fine grain.
// Coordinates are interpolated from the original bind surface after skinning.
uniform sampler2D threadmap : filter_linear_mipmap,repeat_enable;
#include "res://actor/outerwear.gdshaderinc"
void vertex() {
	jacket=dress_student(vec3(UV,UV2.x), COLOR, vec3(1.), NORMAL, VERTEX);
}
void fragment() {
	float channel = floor(COLOR.a*8.+.5);
	vec3 base = COLOR.rgb;
	vec3 p = vec3(UV,UV2.x);
	vec3 w = abs(cross(dFdx(p),dFdy(p)));
	w = w/max(dot(w,vec3(1.)),1.e-14);
	vec3 q = p*3.47;
	vec4 texture_bands = w.x*texture(threadmap,q.zy)+w.y*texture(threadmap,q.xz)+w.z*texture(threadmap,q.xy)-.5;
	float grain = texture_bands.a;
	float tissue = texture_bands.r;
	float dye = texture_bands.g;
	float streak = texture_bands.b;
	float height = .00016*(grain+tissue);
	vec3 n = normalize(NORMAL);
	vec3 dx = dFdx(VERTEX);
	vec3 dy = dFdy(VERTEX);
	vec3 du = cross(dy,n);
	vec3 dv = cross(n,dx);
	float area = dot(dx,du);
	vec3 relief = dFdx(height)*du+dFdy(height)*dv;
	NORMAL = normalize(n-sign(area)*relief/max(abs(area),.00000005));
	float grazing = pow(1.-max(dot(n,VIEW),0.),3.);
	if (channel < .5) {
		bool canvas = base.r>base.g*2.6 && p.z>.1 && p.y>1. && p.y<1.46;
		bool denim = p.y<.954 && base.b>1.6*base.r;
		float wear = smoothstep(.04,.56,streak*.6+dye+.19*grazing);
		float texture_amount = denim ? .163 : .111;
		base *= 1.+texture_amount*tissue+.13*dye+.034*streak;
		if (canvas) {
			// Abrasion follows the pocket rim and side gussets.
			float edge=1.-smoothstep(.001,.016,abs(abs(p.x)-.119));
			edge=max(edge,1.-smoothstep(.002,.012,abs(p.y-1.208)));
			base=mix(base,vec3(.79,.466,.24),(.04+.122*edge)*wear);
			base*=.95+.154*dye+.067*grain;
		} else if (denim) {
			float knees = smoothstep(.0,.9,1.-abs(p.y-.497)*7.);
			base=mix(base,vec3(.244,.301,.37),(.035+.087*knees)*wear);
		}
		ALBEDO = base*(1.+.108*grazing);
		ROUGHNESS = .811+.088*tissue;
		SPECULAR=.24;
		RIM=.062;
		RIM_TINT=.75;
	} else if (channel < 1.5) {
		float tint = .037*dye+.053*grain;
		ALBEDO = base * (1.+tint);
		ROUGHNESS = .564+.087*streak;
		SPECULAR = .325;
		BACKLIGHT = base*vec3(.26,.086,.041);
		RIM=.084;
		RIM_TINT=.76;
	} else if (channel < 2.5) {
		float leather = step(1.,p.y);
		float abrasion = smoothstep(.21,.58,streak*.7+dye*.7+grain*.53+grazing*.31);
		ALBEDO=mix(base*(1.+.118*dye+.057*grain),vec3(.477,.257,.125),leather*abrasion*.4);
		ROUGHNESS=.565+.18*streak+.074*grain;
		SPECULAR=.36;
	} else if (channel < 3.5) {
		ALBEDO=base;
		ROUGHNESS=.265;
		METALLIC=.65;
	} else if (channel < 4.5) {
		ALBEDO=base;
		ROUGHNESS=.41;
	} else if (channel < 5.5) {
		ALBEDO=base;
		EMISSION=base*1.85;
		ROUGHNESS=.19;
	} else if (channel < 6.5) {
		ALBEDO=base*(.984+.15*dye+.15*tissue);
		ROUGHNESS=.498+.1*grain;
		SPECULAR=.38;
		RIM=.18;
		RIM_TINT=.8;
	} else {
		// Gradient coated lenses, blue sky at their upper edge.
		float grad = smoothstep(1.625,1.663,p.y);
		ALBEDO = mix(vec3(.009,.007,.005),vec3(.042,.073,.088),grad);
		ROUGHNESS=.112;
		SPECULAR=.64;
		METALLIC=.27;
		NORMAL=n;
	}
	if (jacket.a>0.) {
		float zip=p.z<-.065 ? 1.-smoothstep(.003,.006,abs(p.x)) : 0.;
		float cuff=1.-smoothstep(.001,.003,abs(p.y-.941));
		vec3 cloth=shell_color(jacket.rgb,p,COLOR.a)*(1.+.15*tissue+.1*dye+.08*grain);
		cloth=mix(cloth,vec3(.042,.051,.064),zip*.76);
		cloth=mix(cloth,vec3(.77,.55,.25),cuff*.65);
		ALBEDO=mix(ALBEDO,cloth,jacket.a);
		BACKLIGHT*=1.-jacket.a;
		ROUGHNESS=mix(ROUGHNESS,.82-.25*campus_air.x,jacket.a);
	}
}
