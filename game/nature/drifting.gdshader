shader_type spatial;
render_mode cull_disabled,diffuse_lambert_wrap,specular_disabled;
global uniform vec4 campus_season;
global uniform vec4 campus_air;
varying vec3 dye;
mat2 turn(float a){return mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));}
void vertex(){
	vec3 root=MODEL_MATRIX[3].xyz;
	float seed=dot(root.xz,vec2(.52,.183))+INSTANCE_CUSTOM.w*1.193;
	vec3 h=fract(sin(seed*vec3(1.,2.437,4.23))*127.19);
	float species=INSTANCE_CUSTOM.z;
	float spring=campus_season.x*float(species==4. || species==6.);
	float wind=campus_air.w;
	float radius=INSTANCE_CUSTOM.x*(species==2.?1.52:2.83);
	float near=1.-smoothstep(19.,35.,distance(root.xz,MAIN_CAM_INV_VIEW_MATRIX[3].xz));
	// Sparse, asynchronous groups lift off at regular local gusts. A gust
	// influences the cut point, never the clock, to avoid teleporting leaves.
	float period=mix(10.,14.,h.y);
	float t=TIME/period+fract(dot(root.xz,vec2(.33,.47)))+.21*h.z;
	float cycle=floor(t);
	float f=fract(t)*1.93;
	float rate=.19+.76*smoothstep(-.57,.9,sin(cycle*3.67+seed*.3));
	float scale=near*clamp(spring+campus_season.z,0.,1.)*smoothstep(.0,.093,f)
		*(1.-smoothstep(.88,1.,f))*smoothstep(h.x-.07,h.x+.09,rate);
	float phase=TIME*(3.18+2.85*h.y)+seed;
	vec3 p=VERTEX;
	p.xz*=mix(vec2(.83,1.),vec2(.56,.31),spring);
	p.yz=turn(phase*.86+.58*sin(phase))*p.yz;
	p.xz=turn(phase*.64+1.42*cos(phase*.63))*p.xz;
	p*=scale*(.86+.6*h.z);
	p.xz+=turn(TAU*h.x)*vec2(radius*(.4+.73*h.y),0.);
	p.y+=(1.-f)*INSTANCE_CUSTOM.y*(4.7+3.6*h.x)+.13*sin(phase*1.9);
	p.xz+=vec2(sin(phase),cos(phase*.83))*.35+vec2(-.82,.38)*f*(2.32+wind*3.);
	VERTEX=scale<.001?vec3(0.):p;
	NORMAL=normalize(vec3(cos(phase),.9,sin(phase)));
	dye=mix(mix(vec3(.62,.117,.01),vec3(.94,.64,.067),h.z),vec3(1.,.53,.65),spring);
}
void fragment(){
	ALBEDO=dye*(.88+.21*UV.x+.2*(1.-smoothstep(.006,.04,abs(UV.x-.5))));
	BACKLIGHT=ALBEDO*.96;
	ROUGHNESS=.77;
}
