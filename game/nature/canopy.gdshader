shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_schlick_ggx;
global uniform vec4 campus_season;
global uniform vec4 campus_air;
global uniform vec4 campus_sun;
global uniform vec4 campus_local;
uniform sampler2D branches : source_color, filter_linear_mipmap, repeat_disable;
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
varying float chalk_height;
varying flat float form;
varying float sky_facing;
varying float sunward;
varying flat float crossing;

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
	// Guard-band meshes may still be resident. Elide all per-leaf work when
	// no fragment in the visible or shadow pass could survive the mask.
	if(screen_mask.x>=screen_mask.y){
		VERTEX=vec3(0.);
	}else{
		float branch = COLOR.a;
		form = floor(INSTANCE_CUSTOM.r*.5);
		vec3 world_normal=normalize(MODEL_NORMAL_MATRIX*NORMAL);
		sky_facing = world_normal.y;
		crossing=0.;
		if(stage>1.5){
			// Suppress the dark sliver from the second cutout at grazing angles.
			vec3 normal_side=abs(VERTEX.x)>abs(VERTEX.z)?MODEL_MATRIX[2].xyz:MODEL_MATRIX[0].xyz;
			float facing=abs(dot(normalize(normal_side.xz),normalize(origin.xz-lod_eye.xz)));
			crossing=.72*(1.-smoothstep(.08,.39,facing));
		}
		if(form==7.){
			// North gate pines have a narrower leader and layered branches.
			VERTEX.xz*=.94-.34*smoothstep(5.,11.,VERTEX.y);
			VERTEX.y-=.22*sin(VERTEX.y*3.1)*smoothstep(1.,3.,length(VERTEX.xz));
		}
		// Individual growth habit, continuous in both mesh levels. Anchor
		// the bole while letting the leader lean and the outer tips fan out.
		float avenue = floor(INSTANCE_CUSTOM.b*.5);
		chalk_height = 4.;
		float habit = smoothstep(1.75,9.6,VERTEX.y);
		if(avenue>.5){
			// Grow towards the light over the lane. Keep roots, first branches
			// and collision aligned, also on the intermediate and distant models.
			vec2 compass=vec2(mod(avenue-1.,3.),floor((avenue-1.)/3.))-1.;
			vec3 direction=vec3(compass.x,0.,compass.y)/max(1.,length(compass));
			VERTEX.xz+=(direction*mat3(MODEL_MATRIX)).xz*(habit*(.79+.081*seed));
			// Keep the flare of the root plate in its bed when the mature
			// crown spreads. Leave the bole inside the trunk collider unchanged.
			float root=1.-smoothstep(.12,.66,VERTEX.y);
			VERTEX.xz*=1.-.45*root*smoothstep(.24,.70,length(VERTEX.xz));
			// Measure whitewash from grade, independent of the tree's scale.
			chalk_height=VERTEX.y*length(MODEL_MATRIX[1].xyz)-1.09-.067*seed;
		}
		float fan = sin(seed*4.71 + VERTEX.y*.63);
		float lean = cos(seed*3.95+origin.z*.133);
		VERTEX.xz *= 1.+vec2(fan,lean)*(.067+.032*habit);
		VERTEX.xz += vec2(lean,fan)*habit*.59;
		VERTEX.y += smoothstep(.8,3.9,length(VERTEX.xz))*fan*.24*habit;
		lower_bark=1.-smoothstep(.02,.84,VERTEX.y);
		vec3 sunlight=normalize(campus_sun.xyz);
		vec3 view_dir=normalize(origin+vec3(.0,5.,.0)-lod_eye);
		float backlit=smoothstep(.03,.96,dot(view_dir,sunlight));
		float flank=.5+.5*dot(world_normal,sunlight);
		transmission=(.28+.72*backlit)*(.66+.34*flank)*campus_sun.w;
		// Fixed exposure aspect controls seasonal leaf loss. Keep it stable
		// at sunrise and sunset while transmitted light follows the sun.
		sunward=dot(world_normal,vec3(-.18,.71,-.68));
		float phase = TIME*1.36 + dot(origin.xz, vec2(.115,.163)) + seed;
		float bend = min(VERTEX.y*VERTEX.y*.010,1.4);
		float cap = smoothstep(.6,1.8,VERTEX.y);
		float gust=wind_strength*(.74+1.28*campus_air.w);
		float sway = (sin(phase)+.28*sin(phase*2.032+2.)) * bend * .127;
		blade = 0.;
		if(branch > .1 && branch < .93){
			float flutter = sin(phase*2.9 + dot(VERTEX,vec3(.81,1.17,.51)));
			float tip = smoothstep(.26,.73,branch);
			sway += tip * flutter * .041;
			VERTEX.y += cap * tip * flutter * gust * .029;
			blade = clamp(.52+flutter*.065+.34*tip,0.,1.);
		}
		VERTEX += (vec3(-.84,0.,.39) * mat3(MODEL_MATRIX)) * (gust * cap * sway);
		COLOR.rgb *= INSTANCE_CUSTOM.rgb-vec3(form*2.,0.,avenue*2.);
		tint = smoothstep(1.2,10.,VERTEX.y);
	}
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
		// Broken lime coating on the roadside trunks observed in the May
		// panoramas. Let it recede before the crossed crown images blend in.
		float wash=(1.-smoothstep(-.03,.026,chalk_height+.14*(bark.g-.17)))
			*(1.-smoothstep(55.,84.,shade_distance));
		vec3 lime=vec3(.58,.56,.52)*clamp(.61+1.42*bark.g,.62,1.20);
		ALBEDO=mix(ALBEDO,lime*(1.-.47*lower_bark),.84*wash);
		float frost=campus_season.w*smoothstep(.32,.82,sky_facing+.56*bark.g);
		ALBEDO=mix(ALBEDO*vec3(1.-.24*campus_air.x),vec3(.64,.71,.82),frost*.92);
		ROUGHNESS=.86-.29*campus_air.x;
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
		vec3 collar=mix(vec3(.66,.73,.61),vec3(1.18,1.08,.97),tint);
		vec3 c=leaf.rgb*COLOR.rgb*mix(collar,vec3(.91),remote);
		float vein=smoothstep(.17,.43,leaf.g);
		float sun_edge=transmission*(.31+.51*blade+.28*vein);
		c*=mix(vec3(.89,.96,.95),vec3(1.17,1.05,.86),sun_edge);
		float autumn=campus_season.z;
		float seed=screen_mask.z;
		float canopy_light=clamp(leaf.g*(.93+COLOR.r)*(1.39+.91*tint),.066,1.09);
		float scattering=1.-.27*autumn;
		float alpha=leaf.a-threshold;
		if(form==7.){
			// Dark needles through autumn, snow lodged on the upper sprays.
			if(remote<.5){
				vec4 pine=texture(branches,(fract(UV*4.)+vec2(3.,1.))*.25,-.36);
				c=pine.rgb*COLOR.rgb*(.7+.75*tint);
				alpha=pine.a-.36;
				vein=pine.g;
			}else c*=vec3(.48,.57,.82);
			float settled=smoothstep(.36,.79,sky_facing*.6+vein*1.6+tint*.32);
			c=mix(c,vec3(.61,.68,.8),settled*campus_season.w);
			scattering=.42;
		}else{
			bool floral=form==4. || form==6.;
			float flowers=floral?campus_season.x:0.;
			// Spring ash, elm, poplar and willow keep their original shape.
			c*=mix(vec3(1.),vec3(1.09,1.17,1.13),campus_season.x);
			if(autumn>.001){
				// The same canopy changes first at the exposed tips. Retain
				// yellow-green willow ribbons and copper maple margins.
				float age=.44+.17*seed+.26*tint+.15*sunward+.26*vein;
				if(form==3. || form==4.)age+=.37;
				if(form==2. || form==5.)age-=.24;
				vec3 pigment=mix(vec3(.39,.455,.055),vec3(1.,.609,.044),smoothstep(.06,.59,age));
				pigment=mix(pigment,vec3(.93,.228,.017),smoothstep(.61,1.04,age));
				pigment=mix(pigment,vec3(.534,.066,.018),smoothstep(1.01,1.38,age));
				c=mix(c,pigment*canopy_light*(.927-.16*remote),autumn);
				alpha-=autumn*(.044+.091*(1.-tint));
			}
			if(campus_season.w>.001 || flowers>.001){
				// Rendering the actual woody structure separately lets the
				// entire leafy surface recede, including the distant proxies.
				vec2 cell=floor(UV*4.);
				vec2 sprig=vec2(mod(cell.x,2.),1.);
				if(form==5. && cell.y==1. && cell.x<3.)sprig.x=2.;
				if(remote>.5)sprig=cell;
				vec4 twig=texture(branches,(fract(UV*4.)+sprig)*.25,-.57);
				float cold=campus_season.w;
				// Different exposure and species shift the loss of foliage.
				float shed=clamp(.41+.076*seed+.13*sunward,.25,.67);
				float bare=smoothstep(shed-.24,shed+.31,cold);
				if(flowers>.001){
					float warm=clamp(.56+.19*seed+.28*sunward,.0,1.);
					vec3 rose=mix(vec3(.99,.39,.51),vec3(1.,.796,.78),warm);
					if(remote<.5){
						vec4 petals=texture(branches,(fract(UV*4.)+vec2(mod(cell.x+floor(seed+2.),4.),0.))*.25,-.41);
						float bloom=clamp(.58+COLOR.r*.49+.2*tint,.0,1.);
						vec3 pink=petals.rgb*mix(vec3(1.),rose,.54)*bloom;
						c=mix(c,pink,flowers);
						alpha=mix(alpha,petals.a-.224,flowers);
					}else{
						c=mix(c,rose*clamp(.1+leaf.g*2.61,.08,.94),flowers);
						alpha+=flowers*.08;
					}
					scattering-=.52*flowers;
				}
				float frost=smoothstep(.31,.95,sky_facing+.12*tint);
				vec3 bare_color=mix(twig.rgb*.61,vec3(.641,.692,.73),.33*frost);
				c=mix(c,bare_color,bare);
				float edge=mix(.24,.14,smoothstep(18.,74.,shade_distance));
				if(remote>.5){
					// Distant twigs are smaller than a pixel. Use a coverage
					// test so the mip chain cannot turn them into solid clumps.
					float strand=fract(52.9829*fract(dot(floor(FRAGCOORD.xy),vec2(.06711,.005837)))+seed*.67);
					edge=.174+.44*strand;
					if(form==5.)edge+=.06;
					// A distant trunk is often less than a pixel wide. Preserve
					// its vertical connection to the ground through the mips.
					vec2 st=fract(UV*4.);
					float trunk=(1.-smoothstep(.031,.075,abs(st.x-.5)))*smoothstep(.54,.77,st.y);
					edge=mix(edge,.074,trunk);
				}
				alpha=mix(alpha,twig.a-edge,bare);
				scattering*=1.-.93*bare;
			}
		}
		ALPHA=clamp(alpha-.61*(1.-rim)-crossing+.5,0.,1.)*coverage;
		// Thin leaves pick up diffuse sky and adjacent foliage even in
		// self-shadow. Suppress this fill on twigs and at night.
		float diffuse=scattering*(.39+.61*vein)*(.7+.3*sky_facing);
		float spring_summer=campus_season.x+campus_season.y;
		c*=mix(vec3(1.),vec3(1.28,1.08,1.23),spring_summer);
		EMISSION=sqrt(max(c,vec3(0.)))*vec3(.055,.076,.038)*diffuse*campus_local.y;
		ALBEDO=c*(1.-.18*campus_air.x);
		BACKLIGHT=c*vec3(.86,.74,.41)*(.65+blade*.41+vein*.31+sun_edge*.67)*scattering;
		ROUGHNESS=.78+.12*(1.-vein)-.37*campus_air.x;
		SPECULAR=(.18+.23*campus_air.x)*blade;
	}
	ALPHA_SCISSOR_THRESHOLD=.5;
}
