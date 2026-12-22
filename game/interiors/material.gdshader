shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform int surface;
varying vec3 p;
varying vec3 axis;
varying float grain_seed;

void vertex(){
	p = VERTEX * vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	axis = abs(NORMAL);
	grain_seed = fract(dot(MODEL_MATRIX[3].xyz, vec3(0.324,0.563,0.887)));
}

float hash(vec2 q) {
	vec3 h = fract(q.xyx * vec3(0.1031,0.1030,0.0973));
	h += dot(h,h.yzx + 33.33);
	return fract((h.x+h.y)*h.z);
}
float noise(vec2 q) {
	vec2 i=floor(q), f=fract(q);
	f=f*f*(3.0-2.0*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.0),f.x),f.y);
}
void fragment(){
	vec2 uv = axis.y>.7 ? p.xz : (axis.x>.7 ? p.zy : p.xy);
	uv += grain_seed*12.0;
	float rough=.69;
	float value=1.0;
	if(surface==1){
		vec2 g=uv*vec2(1.4,21.);
		g.y+=.69*noise(g*.47);
		float band=noise(g)*.15 + noise(g*vec2(2.,5.))*.12;
		value=.85+band;
		rough=.48+band*.36;
	} else if(surface==2){
		METALLIC=.52;
		rough=.33;
	} else if(surface==3){
		float vein=noise(uv*3.)*.053+noise(uv*24.)*.045;
		value=.949+vein;
		rough=.125+vein;
	} else if(surface==4){
		EMISSION=COLOR.rgb*3.45;
	} else if(surface==5){
		rough=.88;
		value=.94+.12*noise(uv*142.);
	} else {
		value=.982+.036*noise(uv*35.);
	}
	ALBEDO=COLOR.rgb*value;
	ROUGHNESS=rough;
}
